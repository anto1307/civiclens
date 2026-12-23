# CivicLens – Supabase Backend

> **Independent Platform Notice:** CivicLens is a community-powered civic issue reporting and tracking platform for India. It is **not** an official government application and does not claim to automatically forward reports to government departments.

## Local Development Workflow

1. Install the Supabase CLI locally (requires Docker for local Postgres + PostGIS).
2. Start local services and apply migrations + bilingual seed data:
   ```bash
   supabase start
   supabase db reset
   ```
3. Run database tests:
   ```bash
   supabase test db
   ```
4. Never commit real keys. Copy `mobile/.env.example` to `mobile/.env.json` (gitignored) and run Flutter with:
   ```bash
   flutter run --dart-define-from-file=.env.json
   ```

## Staging / Production Rollout

- Recommended Supabase region: **Mumbai (`ap-south-1`)** for low India latency.
- Keep separate Supabase projects for `development`/`staging` and `production`.
- Apply migrations with:
  ```bash
  supabase link --project-ref <your-project-ref>
  supabase db push
  supabase functions deploy get-evidence-signed-urls
  supabase functions deploy admin-manage-user-role
  supabase functions deploy delete-my-account
  ```
- `SUPABASE_SERVICE_ROLE_KEY` must **never** be placed in the Flutter app; it is available exclusively inside Supabase Edge Functions runtime secrets.
