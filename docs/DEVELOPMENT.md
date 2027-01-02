# Developing Olitun

## Architecture Overview

```mermaid
graph TB
    subgraph "Flutter app (Android / Web)"
        UI[Material 3 UI + GoRouter]
        NP[Riverpod providers]
        Repo[Repositories]
        Hive[Hive offline cache + outbox]
    end

    subgraph "Cloudflare"
        Worker[Worker: olitun-api]
        D1[(D1: content, progress, purchases)]
        R2[(R2: media, backups)]
        AI[Workers AI]
        Pages[Pages: web app]
    end

    Appwrite[Appwrite: sign-in only]

    UI --> NP --> Repo
    Repo --> Hive
    Repo -- "HTTPS + Appwrite JWT" --> Worker
    Repo -- "account, session, OAuth, JWT" --> Appwrite
    Worker -- "verify JWT (GET /account, /teams)" --> Appwrite
    Worker --> D1
    Worker --> R2
    Worker --> AI
```

- **Cloudflare Worker** (`cloudflare/backend`, Hono, D1 + R2) is the whole
  backend: learner content, progress, reviews, mistakes, gamification,
  payments (Razorpay), translation, voice, AI Studio, account deletion and the
  admin CMS. See [ARCHITECTURE.md](../ARCHITECTURE.md#backend-cloudflare-worker).
- **Appwrite** is used only for login: account, sessions, OAuth, JWTs, and the
  Teams membership that marks admins. The app sends its Appwrite JWT to the
  Worker, which verifies it with Appwrite and never trusts a client-supplied
  user id.
- **Live updates:** admin edits append to a D1 change feed; the app polls
  `GET /api/v1/content/changes?since=<seq>` and refreshes only what changed.
- **Media** (audio, images, video, avatars, lesson HTML) lives in R2 and is
  served by the Worker; paid media only through short-lived signed URLs.

### Data and error contract

Repositories return `Either<Failure, T>` from `fpdart` at feature boundaries.
HTTP and auth errors are translated into the sealed `Failure` hierarchy
(`NetworkFailure`, `ServerFailure`, `CacheFailure`, `AuthFailure`, and
`ValidationFailure`) before reaching UI code.

Learning product analytics live in
`lib/core/analytics/analytics_service.dart`. Events such as
`lesson_started`, `lesson_completed`, `quiz_attempted`,
`quiz_question_answered`, `daily_mission_completed`, and `streak_milestone`
are sent to the Worker (`/api/v1/analytics/*`, stored in D1) when online and
queued locally when offline.

## Quick Start

### Prerequisites
- Flutter SDK with Dart `^3.9.0` support
- Node.js 22 (Worker and repo scripts)
- An [Appwrite](https://appwrite.io/) project for sign-in (or the production
  one, `sgp.cloud.appwrite.io`)

### Setup
```bash
# Clone the repository
git clone https://github.com/Kh3rwa1/olitunapp.git
cd olitunapp

# Install dependencies
flutter pub get
```

### Quality checks

The tests are part of this repository:

- `test/core/` covers config, storage, auth helpers, API clients, motion
  tokens, logging, and error/failure types.
- `test/features/` covers auth, lessons, quiz logic, quiz screens, profile,
  home, onboarding, admin auth, categories, rhymes, and accessibility widgets.
- `test/goldens/` protects high-value learning UI surfaces.
- `test/web/` and `test/scripts/` (Node) cover the Cloudflare Pages headers
  and the build/release scripts; run them with `npm run test:backend`.
- `integration_test/` keeps end-to-end auth, legal, and quiz flows visible.

Run the same checks locally before release:

```bash
flutter analyze
flutter test
dart format .
npm run test:backend
```

### Run the app
```bash
flutter run \
  --dart-define=APP_ENV=development \
  --dart-define=APPWRITE_ENDPOINT=https://sgp.cloud.appwrite.io/v1 \
  --dart-define=APPWRITE_PROJECT_ID=<your-project-id> \
  --dart-define=CLOUDFLARE_API_URL=https://olitun.in \
  --dart-define=ADMIN_TEAM_ID=admins \
  --dart-define=SENTRY_DSN=<your-sentry-dsn>
```

`CLOUDFLARE_API_URL` selects the Worker (default
`https://olitun-api.dulalkisku0.workers.dev`; use `http://localhost:8787` for
a local Worker). Release builds must set `APP_ENV=production` (or `staging`)
and real Appwrite values; `AppwriteConfig.validate()` refuses to boot
otherwise. Admin access is membership in the Appwrite Team named by
`ADMIN_TEAM_ID` (default `admins`); see [SECURITY.md](../SECURITY.md).

### Local backend (Worker)

```bash
cd cloudflare/backend
npm ci
npx wrangler d1 execute olitun-db --local --file=schema.sql   # local D1
npm run db:seed && npx wrangler d1 execute olitun-db --local --file=seed.sql
npx wrangler dev                                             # http://localhost:8787
```

`wrangler dev` runs the Worker with local D1 and R2 (Miniflare). Secrets go in
`cloudflare/backend/.dev.vars` (git-ignored): `RAZORPAY_*`, `BODHAN_API_KEYS`,
`SARVAM_API_KEY`, `MEDIA_SIGNING_SECRET`, `CRON_SECRET`, `APPWRITE_API_KEY`.
Every authenticated route verifies the caller's JWT against
`APPWRITE_ENDPOINT` (`GET /account`, plus `GET /teams` for admin routes), so
sign in to a real Appwrite project, or point `APPWRITE_ENDPOINT` in
`.dev.vars` at a mock that answers those two calls. The Worker test suite
(Worker CI) mocks Appwrite the same way and never reaches the network.

### Deploying

| Target | How |
| --- | --- |
| Worker | `deploy-worker.yml` on push to `main` (paths `cloudflare/backend/**`): runs Worker CI (`worker-ci.yml`), applies `schema.sql` to D1, uploads a new version, smoke-tests it, then promotes it. |
| Web | `deploy-web.yml` on push to `main`: `scripts/build_web.sh` then `wrangler pages deploy build/web` (Cloudflare Pages project `olitunapp`). Headers, including the CSP, come from `web/_headers`. |
| Android | `scripts/build_playstore_bundle.sh` builds the signed Play Store `.aab` (Worker-only defines; needs `android/key.properties`). `build-apk.yml` runs it for every Release Please release (or by hand) and uploads the signed `.aab` and a matching test APK as the `android-release` artifact. |

See [RELEASE_CHECKLIST.md](../RELEASE_CHECKLIST.md) for the full release flow.

### Managing admins

Admin access is purely Appwrite Team membership — there is no client-side
secret. The app's route guard and the Worker's `requireAdmin` both check it.

1. Open the **Appwrite Console** → **Auth** → **Teams** → select the team whose
   ID matches `ADMIN_TEAM_ID` (default `admins`).
2. **Add an admin:** click **Add member**, enter the user's email. They must
   already have an Appwrite account; once accepted they can sign in at
   `/admin/login` in the Flutter app. (Adding admins from the in-app access
   screen needs a server key, so it points to the Console.)
3. **Remove an admin:** open the team, find the member, click **Remove**. The
   Worker re-checks team membership at most every 5 minutes per token.
4. **Rotating the admin team:** create a new team, set `ADMIN_TEAM_ID` in both
   the app build and `cloudflare/backend/wrangler.json`, then delete the old
   team. The match is on the immutable team ID, never the name.

## Project Structure

```bash
lib/
├── core/              # Theme, Auth, API, Layout, Config
├── features/          # Feature-first modules (Admin, Home, Lessons, Profile)
├── shared/            # Reusable Models, Providers, and Widgets
└── main.dart          # App Entry & Router
cloudflare/
├── backend/           # The Worker (src/index.ts + src/routes/*), schema.sql, wrangler.json
└── ai-gateway/        # Separate AI gateway Worker
web/                   # Web shell, _headers (CSP) and _redirects for Cloudflare Pages
scripts/               # Build scripts and CI gates (scripts/oneoff/: historical one-off tools)
```

## Quality Gates

Pull requests must pass automated gates (see `.github/workflows/flutter-ci.yml`):

- **Format + analyze** — `dart format`, `flutter analyze --fatal-infos`
- **Localization parity** — all five ARB locales share keys and placeholders
- **Hardcoded strings** — user-facing copy goes through `AppLocalizations`
- **File length** — hand-written Dart files stay ≤ 600 lines
- **Architecture boundaries** — presentation layers never import `package:appwrite`
- **Appwrite auth-only** — `lib/` may use Appwrite only for account/session/JWT/OAuth/Teams
- **Pinned actions** — every GitHub Action is pinned to a commit SHA
- **Node tests** — `npm run test:backend` (gate scripts, web headers/CSP, build scripts)
- **Worker CI** — typecheck, Worker tests, and a dry-run deploy for `cloudflare/backend`

```bash
node scripts/check_hardcoded_strings.mjs
node scripts/check_l10n_parity.mjs
node scripts/check_file_length.mjs
node scripts/check_architecture_boundaries.mjs
node scripts/check_appwrite_auth_only.mjs
node scripts/verify_pinned_actions.mjs
```

Details live in [ARCHITECTURE.md](../ARCHITECTURE.md#quality-gates).

## Managing avatars without a release

The picker reads the Worker's avatar catalogue (`GET /api/v1/avatars`,
every object under `avatars/` in R2) first: upload a valid `.json` Lottie to
the `avatars` bucket from the admin media screen and it appears as a choice
on next launch — no app update needed. Deleting a file removes that choice (stored picks migrate
to the default). The bundled `assets/animations/avatars/` set is the
offline fallback and is never deleted.
