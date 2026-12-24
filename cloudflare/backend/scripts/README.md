# Backend scripts

## import_appwrite_user_data.mjs

One-shot copy of learners' per-user data from the Appwrite database
(`olitun_db`) into D1 (`olitun-db`). Run it once the Appwrite database read
quota has reset (until then every read returns 402
`limit_databases_reads_exceeded` and the script aborts with exit code 2).

```sh
cd cloudflare/backend
# 1. Look first: reads + maps, writes nothing, prints counts and 3 redacted samples per collection.
node scripts/import_appwrite_user_data.mjs ~/.appwrite/olitun_server_key \
  --deletion-secret-file ~/.appwrite/deletion_hmac_secret --dry-run
# 2. Import (resumable; re-run the same command after a failure).
node scripts/import_appwrite_user_data.mjs ~/.appwrite/olitun_server_key \
  --deletion-secret-file ~/.appwrite/deletion_hmac_secret --state ./.appwrite-import-state.json
```

- The key file holds an Appwrite server key with database read and
  `users.read` scopes. It is never printed.
- `--deletion-secret-file` holds the old delete-account `DELETION_HMAC_SECRET`
  (older secrets on further lines). Without it, the script refuses to run
  if Appwrite has open deletion requests it cannot attribute.
- Other options: `--collections a,b`, `--since <iso>`, `--batch <n>`,
  `--d1 <name>`, `--endpoint`, `--project`, `--local [--persist-to dir]`.
  `--help` prints the full header.

| Appwrite collection | D1 table(s) | id |
| --- | --- | --- |
| `review_states` | `review_states` | `r_` + sha256 (legacy `user__item` rows rewritten; newest kept) |
| `user_mistakes` | `user_mistakes` | stableId(`user:quiz:question`) |
| `mistake_review_sessions` | `mistake_review_sessions` | `sessionId` |
| `bakhed_listening_progress` | `bakhed_listening_progress` | stableId(`user:bakhed`) |
| `user_badges` | `user_badges` | stableId(`user:badge`) |
| `reward_events` | `reward_events` | `rewardEventId` |
| `learning_analytics_events` | `learning_analytics_events` + `_details` | stableId(`analytics:user:eventId`), last 90 days only |
| `binti_guru_waitlist` | `binti_waitlist` | Appwrite `$id` |
| `course_purchases` (status `verified`, with order + payment id, not fully refunded) | `course_purchases` (`completed`) (+ `purchase_refunds` for partial refunds) | stableId(`purch:user:category`) |

Learners who signed in to the Worker by email or Google before it could look
up their Appwrite account (the server key reads 402 until the quota resets)
got a new Worker id. The script matches them by verified email and imports
their Appwrite data under that Worker id instead, so it shows up in their
account; deletion and account checks still use the Appwrite id. Accounts
that kept the Appwrite id (moved device sessions) are untouched.
`--no-remap` turns this off. The dry run prints `remappedUsers`.

Conflict policy: data already in D1 wins. Append-only tables and purchases
use `ON CONFLICT DO NOTHING`; `review_states` and `user_mistakes` only take
the imported row when it is strictly newer; Bakhed progress and badges merge
monotonically (highest percent/progress, completion sticks). Users with any
D1 `deletion_requests` row, an Appwrite deletion request, or no (or a
blocked) Appwrite account are skipped.

Tests: `node --test scripts/import_appwrite_user_data.test.mjs` (needs
`npm ci`; the end-to-end test uses a mock Appwrite server and a temporary
local D1).

## enable_worker_auth.sh

Turns on Worker-owned sign-in (`/api/v1/auth/*`, `src/routes/auth_sessions.ts`)
in production: creates the D1 auth tables, sets `AUTH_SECRET` once (random,
never printed), deploys, and prints `/api/v1/auth/config`. Safe to re-run.

```sh
cd cloudflare/backend && bash scripts/enable_worker_auth.sh
```

Then, when ready:

- Email codes: `npx wrangler email sending enable olitun.in` (adds the
  sending DNS records; the account's zones include Email Sending).
- Google: create an OAuth **Web application** client in Google Cloud
  (project `ol-itun`) with the authorized redirect URI
  `https://olitun.in/api/v1/auth/google/callback` (release builds call the
  Worker at olitun.in; add
  `https://olitun-api.dulalkisku0.workers.dev/api/v1/auth/google/callback`
  too for development builds), then `npx wrangler secret put GOOGLE_CLIENT_ID` and
  `npx wrangler secret put GOOGLE_CLIENT_SECRET`.

- Old Appwrite accounts: with `APPWRITE_API_KEY` set, a first email or
  Google sign-in reuses the user's Appwrite id (so their progress follows
  them), and members of the Appwrite admins team stay admins. The key needs
  `users.read` and `teams.read` for this (plus `users.write` for account
  deletion). Without it, those users get a fresh account and admins need
  `ADMIN_EMAILS`.

`GET /api/v1/auth/config` reports which methods are live; the app hides the
others.

## compress_audio_in_r2.mjs

Converts the public WAV lesson audio in R2 to MP3 under the same keys, so no
URL, D1 row or installed app changes. Measured December 2026: 1,567 clips,
122 MB to 16 MB. Originals are kept at `audio_wav_originals/<fileId>`. Needs
ffmpeg, ffprobe and an R2 token with Object Read & Write (`R2_ACCOUNT_ID`,
`R2_ACCESS_KEY_ID`, `R2_SECRET_ACCESS_KEY`).

```sh
cd cloudflare/backend
node scripts/compress_audio_in_r2.mjs --dry-run
node scripts/compress_audio_in_r2.mjs --limit 5   # listen to these in the app
node scripts/compress_audio_in_r2.mjs
node scripts/compress_audio_in_r2.mjs --restore   # undo
```

Devices that already cached a WAV keep it; new downloads get the MP3.

Tests: `node --test scripts/compress_audio_in_r2.test.mjs`.
