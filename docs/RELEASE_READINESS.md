# Release readiness

**Статус: приложение пока не готово к публичному production-запуску.** Для
реального запуска ещё нужны рабочий облачный проект, подтверждённая Kaspi-
интеграция, юридические данные оператора и проверки на физических устройствах.

## Current state

With Supabase configured, accounts, restaurants, tables, menu items,
reservations, orders, reviews, service journal entries, checklists, favorites,
and in-app notifications use shared database storage. Reservation conflicts
are checked transactionally by PostgreSQL. Without Supabase configuration, the
app uses device-local `SharedPreferences` for demo mode.

Demo data is enabled in debug builds. Release builds do not seed demo accounts
unless `SERVICE_BOOK_DEMO=true` is explicitly supplied at build time.

## Implemented usability updates

- Visitors can browse the restaurant catalog, menus, and reviews before
  creating an account. Booking and favorites require sign-in.
- The public Supabase catalog uses column-level grants. It does not expose
  guest profiles, review author identities, or live table occupancy.
- Phone-based password recovery now requests an SMS code, verifies it, and
  updates the password before starting a session.
- Catalog loading failures show a retry action. A successful retry restores an
  existing Supabase session.
- Reservation creation validates the guest role, table, quantities, and live
  dish availability before saving.

Apply `supabase/migrations/202612010001_public_catalog.sql` with the other
migrations before releasing builds that allow visitors to browse without an
account.

## Cloud setup still required

The selected backend is Supabase. A project must be created and configured
before the app can use shared accounts and data. Phone verification requires
enabling the phone provider and configuring an SMS provider in Supabase Auth.
The public app key may be passed at build time; never include a service-role key
in the Flutter app.

For local cloud development, create a Supabase project, configure Phone auth
and an SMS provider, then apply all SQL migrations in `supabase/migrations/`
in filename order with `supabase db push`. The payment-method and 2GIS-link migrations are
required for the current app version. Run the app with:

```sh
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

Leave both values unset to use the local demo mode. Only the Supabase
publishable key belongs in a client app; database access is restricted with
row-level security and authenticated server procedures.

The app includes a notification inbox backed by Supabase. It refreshes when
opened or pulled down; native push delivery is not implemented yet. That needs
a Firebase project, Android/iOS app registrations, a server-side push sender,
and APNs credentials for iOS.

The language picker saves Russian or Kazakh, and platform controls, dates,
privacy copy, and the notification inbox follow that locale. Most existing
application labels are still Russian and need a full translation pass before
the app should be advertised as fully bilingual.

The in-app privacy notice explains the current data flows. It is not a final
legal privacy policy: the operator's legal name, contact information, retention
period, and data request process still need to be supplied and published.

Deploy the protected account-management functions after applying the database
migration:

```sh
supabase functions deploy delete-account
supabase functions deploy manage-staff
```

The functions use Supabase's server-side `SUPABASE_SERVICE_ROLE_KEY`; never add
that key to Flutter build defines. Restaurant staff accounts are created by a
restaurant administrator with an initial password. The administrator must
share that password with the employee through a secure channel. Guest accounts
can be deleted in-app; deleting restaurant owner accounts needs an ownership
transfer and is deliberately rejected by the function.

Restaurant photos selected in the app are uploaded to the `restaurant-photos`
bucket when the restaurant profile is saved in cloud mode. The bucket is public
because restaurant listing photos are public content; only restaurant managers
can upload or replace objects in their restaurant folder.

## Before publishing

- Confirm `kz.stolik.booking` is available for registration in Play Console.
- Create and back up a private Android upload key, copy
  `android/key.properties.example` to `android/key.properties`, and never commit
  the populated properties file or the keystore.
- Build a signed Android App Bundle with the production Supabase URL and
  publishable key. Verify its merged manifest targets API 36 and its version
  code is greater than the last uploaded build.
- Configure the Supabase project URL, Auth phone provider, SMS sender, SQL
  migrations, Storage bucket, and required Edge Functions in production.
- Confirm the SMS provider permits password-recovery codes, apply the public
  catalog migration, and verify guest browsing and recovery against the live
  Supabase project.
- Keep `SERVICE_BOOK_DEMO` unset in production builds; the demo catalog is
  fictional and a release without backend configuration displays a setup notice.
- Publish a public account-deletion request page and provide its URL in Play
  Console. The current in-app delete action covers guest accounts; restaurant
  owners need a documented ownership-transfer or closure process. Web page
  setup is documented in `docs/WEB_LEGAL_SETUP.md`.
- Replace and publish the legal-page configuration template, including the
  operator name, support contact, SMS provider, and retention period.
- Apply and review all Supabase database migrations and row-level security rules.
- Add and verify each restaurant's address and optional 2GIS listing link.
- Complete the real Kaspi Pay integration only after receiving merchant API
  documentation and credentials; current Kaspi QR payments are staff-confirmed.
- Test guest registration, restaurant registration, booking conflicts, staff
  permissions, cancellations, account deletion, and payment recording on
  separate devices. Check payment recording, full refunds, and saved shift
  reconciliation. Cash, POS-terminal, and Kaspi QR operations are staff
  confirmed; the app does not acquire, return, or independently verify money.
- Publish a privacy policy with the operator's legal name and contact details.
- Configure release signing and unique store listing metadata.
- Test photo selection and notifications on physical Android and iOS devices.
- Upload test photos and check object cleanup/retention for replaced images.
- Decide how to transfer or close a restaurant before deleting its owner account.
