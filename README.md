# Simple Auth App

A simple Flutter app with two screens, all in English:

- **Login** — email and password with validation and a show/hide password toggle.
- **Create Account** — full name, email, password, and confirm password with validation.

Authentication is real, powered by **Supabase Auth**, with a `profiles`
table in the Supabase Postgres database (one row per user, created by a
trigger on sign-up, protected by Row Level Security).

## Design

NEONPLAY neon theme (dark navy, neon blue + pink) with real
[Uiverse.io](https://uiverse.io) components adapted to Flutter, the same
ones used on the NEONPLAY website:

- Neo Tokyo Grid letter background — by
  [solowzrd](https://uiverse.io/solowzrd/wet-lionfish-63)
- Brutalism auth form (card, inputs, gradient button) — by
  [mi-series](https://uiverse.io/mi-series/spotty-goose-56)

Icons are [Lucide](https://lucide.dev) (`lucide_icons_flutter`), not
Material icons.

## Architecture

Clean Architecture, state management with **Cubit** (`flutter_bloc`):

```
lib/
  main.dart                 Supabase init + dependency wiring
  app.dart
  core/
    config/supabase_config.dart
    errors/auth_failure.dart
    theme/app_theme.dart
    utils/validators.dart
  features/auth/
    domain/
      entities/app_user.dart
      repositories/auth_repository.dart
      usecases/auth_usecases.dart
    data/
      models/app_user_model.dart
      datasources/supabase_auth_data_source.dart
      repositories/auth_repository_impl.dart
    presentation/
      cubit/auth_cubit.dart, auth_state.dart
      pages/login_page.dart, sign_up_page.dart
      widgets/neo_tokyo_background.dart, auth_card.dart,
              brutalist_text_field.dart, gradient_auth_button.dart
supabase/migrations/        SQL for the profiles table + RLS + trigger
```

## Admin panel (no code needed)

After signing in, an **admin** account sees an **Admin Panel** button.
From there, every user is a card with:

- **Role** dropdown — `Admin` can manage everyone, `User` is a normal account.
- **Active** switch — turning it off blocks that account from signing in.

Permissions are enforced by Row Level Security in Supabase, not just by
hiding buttons: a normal user cannot read other profiles or change any
role, even with the app's API key.

Adding or fully deleting accounts is done in the Supabase dashboard
under **Authentication -> Users** (free, no code). To make your own
account an admin, run once in the SQL Editor:

```sql
update public.profiles set role = 'admin' where email = 'you@example.com';
```

## Supabase setup (free tier is enough)

1. Create a free project at [supabase.com](https://supabase.com)
   (Free plan: 500 MB database, 50,000 monthly active auth users).
2. In the dashboard, open **SQL Editor** and run both files in
   `supabase/migrations/` in order (profiles table, then admin roles).
3. Open **Project Settings -> API** and copy the Project URL and the
   anon/publishable key.
4. Copy `env.example.json` to `env.json` and fill in your values.
   `env.json` is git-ignored; never commit real keys.
5. Optional, for testing without email confirmation: **Authentication ->
   Providers -> Email** and turn off "Confirm email". With it on, new
   users must click the confirmation link before signing in (the free
   built-in mailer only sends to your team addresses, so use custom
   SMTP for real users).

## Run

```bash
flutter pub get
flutter run --dart-define-from-file=env.json
```

## Test

```bash
flutter analyze
flutter test
```

## IT Tickets (internal SAWATA ticketing)

Primary entry is now the IT ticket login (Emp ID + password) against the
internal SAWATA IT Ticketing System at `http://192.168.21.231/ticketing/`.
It only works on the company network; off-network it fails with a friendly
message. The app keeps a real session on the site (manual cookie jar),
discovers the site's forms/fields at runtime from the live HTML (form
attribute names are not hard-coded), lists pending tickets with
status/factory filters + search, auto-refreshes every 60 seconds, and
posts Action/Status updates and new tickets back to the site. Credentials
are stored in secure storage for silent session restore. Android cleartext
HTTP is allowed only to 192.168.21.231 (network security config).
Network Tracker / Supabase sign-in remains available from the login screen
under "Network tools".
