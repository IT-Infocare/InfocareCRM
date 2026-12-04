# InfocareCRM (Flutter Web)

## Architecture
- Flutter Web, GetX (state, routing, DI), Dio. Flow: screens -> controllers -> services -> `ApiService` -> backend REST API (`API_BASE_URL`) -> Supabase Postgres.
- Flutter must NOT call Supabase/PostgREST directly and must hold no Supabase keys. The backend API is not in this repo.
- Config is non-secret and passed via `--dart-define` (see `.env.example`); `.env` is not bundled as an asset.

## Database
- Source of truth: `CRM Library/infocare-crm-db/supabase/migrations/` (additive migrations only). `supabase_schema.sql` is a pointer, not a schema.
- Tables: `profiles` (not users), `quotation_lines` (not quotation_items). RLS is enabled with role-based policies; never disable it.
- Never apply migrations to production without explicit approval.

## Roles and permissions
- Roles: admin, management, branch_sales, kerala_back_office, viewer. Logic in `lib/utils/permission_utils.dart`; null user = deny. Lead deletion is by user id, not name.
- Client checks are UX only; the API and RLS enforce authorization.

## Commands
- `dart format <files>`, `flutter analyze`, `flutter test`
- Run: `flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:3000/api`

## Conventions
- Each feature has controller + service (+ model) + screen. Keep changes minimal and additive; do not revert uncommitted user edits.
- Use sub-agents: flutter-frontend-developer (lib/test), backend-api-developer, supabase-database-specialist (migrations/SQL).
