# ParentGuard

Child digital wellbeing and parental supervision platform. A parent app and a child
companion app are linked through a Supabase backend. The product is transparent and
consent-based: it never watches a screen secretly, reads private messages, or hides
its purpose.

## Technology

| Layer | Technology |
|---|---|
| Apps | Flutter and Dart |
| Android native code | Kotlin |
| Database and authentication | Supabase (PostgreSQL, Row Level Security, Supabase Auth) |
| Server logic | Supabase Edge Functions in JavaScript |
| Push notifications | Firebase Cloud Messaging |
| Continuous integration | GitHub Actions |

## Repository structure

```
apps/
  parent_app/          Flutter parent app
  child_app/           Flutter child companion app
packages/
  shared_ui/           theme, widgets, design tokens
  api_client/          typed client for Supabase and Edge Functions
  device_platform/     Flutter plugin containing the Kotlin code
supabase/
  migrations/          every schema change, as ordered SQL files
  functions/           Edge Functions
  tests/               pgTAP database and policy tests
docs/
  architecture/
  api-contracts/
  privacy/
  adr/                 architecture decision records
```

## Prerequisites

- Flutter SDK and Android Studio
- Docker (required by the Supabase local stack)
- Supabase CLI
- Node.js (for ESLint and Prettier)
- At least one physical Android device (Android 10 or later)

## Getting started

```
git clone https://github.com/localHostOrgs/parentguard.git
cd parentguard
dart pub global activate melos
melos bootstrap
supabase start
supabase db reset
```

Copy each `.env.example` file to `.env` and fill in the local values printed by
`supabase start`. Never commit `.env` files.

## Working on the project

Read the contributing guide in the organisation `.github` repository before opening
your first pull request. In short: short-lived branches, pull requests only, one
approval plus code owner approval, and all checks green before merging.

## Documentation

The final project documentation, API contracts, privacy notes and architecture
decision records are in the `docs` folder.

## Teams

| Team | Area |
|---|---|
| Frontend (Flutter and Dart) | `apps/`, `packages/shared_ui/` |
| Backend (JavaScript and Supabase) | `supabase/`, `packages/api_client/` |
| Android Systems (Kotlin) | `packages/device_platform/` |
| Location and Data (Kotlin and Google Maps) | location features in `packages/device_platform/` |
| Security and Privacy (RLS and pgTAP) | access rules, consent, `docs/privacy/` |
| QA and Coordination (GitHub Actions and Testing) | `.github/`, test plans, releases |
