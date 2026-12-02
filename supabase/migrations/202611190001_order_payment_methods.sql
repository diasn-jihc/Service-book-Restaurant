-- Record staff-confirmed payments and full refunds for restaurant orders.
-- These records do not process money through a payment service provider.

alter table public.orders
  add column if not exists payment_method text;
alter table public.orders
  add column if not exists paid_by uuid references public.profiles(id) on delete set null;
alter table public.orders
  add column if not exists refunded_at timestamptz;
alter table public.orders
  add column if not exists refunded_by uuid references public.profiles(id) on delete set null;

create table if not exists public.shift_reconciliations (
  restaurant_id text not null references public.restaurants(id) on delete cascade,
  service_date date not null,
  actual_amounts jsonb not null check (jsonb_typeof(actual_amounts) = 'object'),
  closed_by uuid references public.profiles(id) on delete set null,
  closed_at timestamptz not null default now(),
  primary key (restaurant_id, service_date)
);
alter table public.shift_reconciliations enable row level security;
drop policy if exists shift_reconciliations_read_manager
  on public.shift_reconciliations;
create policy shift_reconciliations_read_manager
  on public.shift_reconciliations for select to authenticated
  using (public.can_manage_restaurant(restaurant_id));
grant select on public.shift_reconciliations to authenticated;
alter table public.orders
  add column if not exists refund_method text;

-- All order mutations must go through server-validated RPCs.
revoke update on public.orders from authenticated;
drop policy if exists orders_update_service_team on public.orders;

alter table public.orders drop constraint if exists orders_status_check;
alter table public.orders
  add constraint orders_status_check
  check (status in ('fresh', 'cooking', 'ready', 'served', 'paid', 'refunded', 'cancelled'));

do $$
begin
  alter table public.orders
    add constraint orders_payment_method_check
    check (
      payment_method is null
      or payment_method in ('cash', 'card_terminal', 'kaspi_qr')
    );
exception when duplicate_object then null;
end;
$$;

do $$
begin
  alter table public.orders
    add constraint orders_refund_method_check
    check (
      refund_method is null
      or refund_method in ('cash', 'card_terminal', 'kaspi_qr')
    );
exception when duplicate_object then null;
end;
$$;

create or replace function public.advance_order(p_id text)
returns void language plpgsql security definer set search_path = public
as $$
declare v_order public.orders%rowtype; v_next text;
begin
  select * into v_order from public.orders where id = p_id for update;
  if not found then raise exception 'Order not found'; end if;
  if not public.can_serve_restaurant(v_order.restaurant_id) then
    raise exception 'Not allowed to update this order';
  end if;
  v_next := case v_order.status
    when 'fresh' then 'cooking' when 'cooking' then 'ready'
    when 'ready' then 'served' else null end;
  if v_next is null then raise exception 'Order has no next status'; end if;
  update public.orders set status = v_next where id = p_id;
end;
$$;

create or replace function public.record_order_payment(p_id text, p_method text)
returns void language plpgsql security definer set search_path = public
as $$
declare v_order public.orders%rowtype; v_total numeric;
begin
  if p_method is null or p_method not in ('cash', 'card_terminal', 'kaspi_qr') then
    raise exception 'Unsupported payment method';
  end if;
  select * into v_order from public.orders where id = p_id for update;
  if not found then raise exception 'Order not found'; end if;
  if not public.can_serve_restaurant(v_order.restaurant_id) then
    raise exception 'Not allowed to record this payment';
  end if;
  if v_order.status <> 'served' then
    raise exception 'Only served orders can be paid';
  end if;
  if jsonb_array_length(v_order.items) = 0 then
    raise exception 'Cannot pay an empty order';
  end if;
  select coalesce(sum((item ->> 'price')::numeric * (item ->> 'qty')::numeric), 0)
    into v_total
    from jsonb_array_elements(v_order.items) as item;
  if v_total <= 0 then raise exception 'Order total must be positive'; end if;
  update public.orders
    set status = 'paid', paid_at = now(), paid_by = auth.uid(),
        payment_method = p_method
    where id = p_id;
end;
$$;

create or replace function public.record_order_refund(p_id text, p_method text)
returns void language plpgsql security definer set search_path = public
as $$
declare v_order public.orders%rowtype;
begin
  if p_method is null or p_method not in ('cash', 'card_terminal', 'kaspi_qr') then
    raise exception 'Unsupported refund method';
  end if;
  select * into v_order from public.orders where id = p_id for update;
  if not found then raise exception 'Order not found'; end if;
  if not public.can_serve_restaurant(v_order.restaurant_id) then
    raise exception 'Not allowed to record this refund';
  end if;
  if v_order.status <> 'paid' then
    raise exception 'Only paid orders can be refunded';
  end if;
  if v_order.payment_method is null or v_order.paid_at is null then
    raise exception 'Payment record is incomplete';
  end if;
  update public.orders
    set status = 'refunded', refunded_at = now(), refunded_by = auth.uid(),
        refund_method = p_method
    where id = p_id;
end;
$$;

create or replace function public.cancel_order(p_id text)
returns void language plpgsql security definer set search_path = public
as $$
declare v_order public.orders%rowtype;
begin
  select * into v_order from public.orders where id = p_id for update;
  if not found then return; end if;
  if not public.can_serve_restaurant(v_order.restaurant_id) then
    raise exception 'Not allowed to cancel this order';
  end if;
  if v_order.status in ('paid', 'refunded', 'cancelled') then
    raise exception 'This order can no longer be cancelled';
  end if;
  update public.orders set status = 'cancelled' where id = p_id;
end;
$$;

create or replace function public.save_shift_reconciliation(
  p_restaurant_id text,
  p_service_date date,
  p_actual_amounts jsonb
)
returns void language plpgsql security definer set search_path = public
as $$
declare v_item record;
begin
  if not public.can_manage_restaurant(p_restaurant_id) then
    raise exception 'Not allowed to close this restaurant shift';
  end if;
  if p_actual_amounts is null or jsonb_typeof(p_actual_amounts) <> 'object'
     or not (p_actual_amounts ?& array['cash', 'card_terminal', 'kaspi_qr']) then
    raise exception 'Provide actual amounts for every payment method';
  end if;
  for v_item in select key, value from jsonb_each(p_actual_amounts)
  loop
    if v_item.key not in ('cash', 'card_terminal', 'kaspi_qr')
       or jsonb_typeof(v_item.value) <> 'number'
       or (v_item.value::text)::numeric < 0 then
      raise exception 'Invalid actual payment amount';
    end if;
  end loop;
  insert into public.shift_reconciliations(
    restaurant_id, service_date, actual_amounts, closed_by, closed_at
  ) values (
    p_restaurant_id, p_service_date, p_actual_amounts, auth.uid(), now()
  )
  on conflict (restaurant_id, service_date) do update set
    actual_amounts = excluded.actual_amounts,
    closed_by = excluded.closed_by,
    closed_at = excluded.closed_at;
end;
$$;

revoke execute on function public.advance_order(text) from public, anon;
grant execute on function public.advance_order(text) to authenticated;
revoke execute on function public.cancel_order(text) from public, anon;
grant execute on function public.cancel_order(text) to authenticated;
revoke execute on function public.record_order_payment(text, text) from public, anon;
grant execute on function public.record_order_payment(text, text) to authenticated;
revoke execute on function public.record_order_refund(text, text) from public, anon;
grant execute on function public.record_order_refund(text, text) to authenticated;
revoke execute on function public.save_shift_reconciliation(text, date, jsonb) from public, anon;
grant execute on function public.save_shift_reconciliation(text, date, jsonb) to authenticated;
