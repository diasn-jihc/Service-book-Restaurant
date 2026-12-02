import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const respond = (body: unknown, status = 200) =>
  Response.json(body, { status, headers: corsHeaders });

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (request.method !== "POST") return respond({ error: "Method not allowed" }, 405);

  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) return respond({ error: "Authentication required" }, 401);

  const url = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !anonKey || !serviceRoleKey) return respond({ error: "Server configuration is incomplete" }, 500);

  const callerClient = createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: { user: caller }, error: authError } = await callerClient.auth.getUser();
  if (authError || !caller) return respond({ error: "Invalid session" }, 401);

  const admin = createClient(url, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: callerProfile, error: callerProfileError } = await admin
    .from("profiles")
    .select("role, restaurant_id")
    .eq("id", caller.id)
    .maybeSingle();
  if (callerProfileError) return respond({ error: "Could not verify manager" }, 500);
  if (!callerProfile || callerProfile.role !== "admin" || !callerProfile.restaurant_id) {
    return respond({ error: "Restaurant administrator role required" }, 403);
  }

  let body: Record<string, unknown>;
  try {
    body = await request.json();
  } catch {
    return respond({ error: "Invalid request body" }, 400);
  }

  if (body.action === "create") {
    const name = typeof body.name === "string" ? body.name.trim() : "";
    const phone = typeof body.phone === "string" ? body.phone : "";
    const password = typeof body.password === "string" ? body.password : "";
    const role = typeof body.role === "string" ? body.role : "";
    if (body.restaurantId !== callerProfile.restaurant_id) return respond({ error: "Restaurant mismatch" }, 403);
    if (name.length < 2 || !/^\+[1-9]\d{9,14}$/.test(phone) || password.length < 6) {
      return respond({ error: "Name, valid phone number, and a 6 character password are required" }, 400);
    }
    if (!["admin", "chef", "waiter", "cook", "bartender"].includes(role)) {
      return respond({ error: "Invalid staff role" }, 400);
    }

    const { data, error } = await admin.auth.admin.createUser({
      phone,
      password,
      phone_confirm: true,
      user_metadata: { display_name: name },
    });
    if (error || !data.user) return respond({ error: error?.message ?? "Could not create staff account" }, 400);
    const { error: updateError } = await admin.from("profiles").update({
      display_name: name,
      role,
      restaurant_id: callerProfile.restaurant_id,
    }).eq("id", data.user.id);
    if (updateError) {
      await admin.auth.admin.deleteUser(data.user.id);
      return respond({ error: "Could not assign restaurant role" }, 500);
    }
    return respond({ created: true });
  }

  if (body.action === "remove") {
    const userId = typeof body.userId === "string" ? body.userId : "";
    if (!userId || userId === caller.id) return respond({ error: "Invalid staff account" }, 400);
    const { data: target, error: targetError } = await admin
      .from("profiles")
      .select("role, restaurant_id, display_name")
      .eq("id", userId)
      .maybeSingle();
    if (targetError) return respond({ error: "Could not verify staff account" }, 500);
    if (!target || target.restaurant_id !== callerProfile.restaurant_id || target.role === "guest") {
      return respond({ error: "Staff account does not belong to this restaurant" }, 404);
    }
    const { data: restaurant, error: restaurantError } = await admin
      .from("restaurants")
      .select("owner_id")
      .eq("id", callerProfile.restaurant_id)
      .single();
    if (restaurantError) return respond({ error: "Could not verify restaurant owner" }, 500);
    if (restaurant.owner_id === userId) return respond({ error: "Transfer restaurant ownership first" }, 409);

    const { error: ordersError } = await admin.from("orders")
      .update({ created_by_id: caller.id, created_by_name: "Former staff" })
      .eq("created_by_id", userId);
    if (ordersError) return respond({ error: "Could not preserve staff order history" }, 500);
    const { error: deleteError } = await admin.auth.admin.deleteUser(userId);
    if (deleteError) return respond({ error: "Could not remove staff account" }, 500);
    return respond({ removed: true });
  }

  return respond({ error: "Unknown action" }, 400);
});
