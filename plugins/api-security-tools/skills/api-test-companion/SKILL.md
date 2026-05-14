---
name: api-test-companion
description: Companion for testing and verifying the Supabase Edge Function APIs in this project (api-keys, me, onboard, recipients, plans, subscriptions, payments, ledger). Use whenever the user asks to test the API, smoke-test the backend, run a regression suite, verify the deployed functions are healthy, check if "everything is working", investigate why an endpoint is failing, or sanity-check the API before/after a deploy. Trigger this even when the user phrases it loosely — "is the API up?", "did my last deploy break anything?", "run the tests", "ping the backend", "check auth", "make sure subscriptions still work" — anything that maps to exercising the live Edge Functions belongs here.
---

# API Test Companion

A workflow + bundled scripts for exercising this project's Supabase Edge Functions end-to-end. Wraps the existing `supabase/tests/*.sh` suite and adds health checks, a structured report, and per-phase entry points so you can answer "is the API healthy?" in seconds and "what exactly broke?" in a minute.

## When to use which script

The skill ships four entry-points under `scripts/`. Pick based on what the user actually asked:

| User intent | Script | Time | What it does |
|---|---|---|---|
| "Is the API up?" / "quick check" | `health_check.sh` | ~2s | Hits `/me` with the configured API key. Confirms reachability + auth. No side effects. |
| "Test auth" / "API keys working?" | `auth_flow.sh` | ~5s | Issues a temp API key, calls `/me` with it, revokes, confirms revoked key 401s. |
| "Smoke test" / "ping every endpoint" | `smoke.sh` | ~10s | One read-only call per endpoint surface. Creates no persistent data beyond what the underlying tests do. |
| "Run the full regression" / "make sure nothing broke" | `regression.sh` | ~30-60s | Delegates to `supabase/tests/run_all.sh` — the full bash suite. |

All scripts emit machine-readable lines (`PASS [name] N assertions` / `FAIL [name] ...`) and exit non-zero on failure.

Run from the repo root or from inside `scripts/` — they resolve paths relative to themselves.

## Default workflow

When the user's request is vague ("test the API", "is everything working?"):

1. Run `scripts/health_check.sh` first. If it fails, **stop and surface the error** — every other test will fail the same way and running them wastes time. The likely causes are: missing `supabase/tests/.env.test`, expired API key, function not deployed, or Supabase project paused.
2. If health passes, run `scripts/smoke.sh`. This catches the common "one endpoint regressed" case fast.
3. Only run `scripts/regression.sh` if the user explicitly asks for the full suite, or if smoke flagged something that needs the deeper coverage to diagnose.

When the user is specific ("test the payment split", "check API key revocation"), jump directly to the matching script or to the underlying file in `supabase/tests/` — don't run the whole suite to answer a narrow question.

## Reporting results back

After running scripts, summarize for the user with these elements in this order:

1. **Verdict on one line.** "All 8 suites passing" or "1 failure: 40_payment_split".
2. **Per-suite results** (only the ones that ran), one line each: name, pass/fail, assertion count or failure message.
3. **For any failure**: the last `STATUS=` and response body the test dumped (the bash helpers print these automatically — copy them into your reply rather than re-running).
4. **What to do next**, if there's a failure. Prefer pointing at the function source (e.g. `supabase/functions/payments/index.ts`) over guessing the fix.

Don't dump entire script output unless the user asks — be a synthesizer, not a tail.

## Environment

All scripts read `supabase/tests/.env.test`. Required keys:

- `SUPABASE_URL` — e.g. `https://<project-ref>.supabase.co`
- `SUPABASE_ANON_KEY` — anon publishable key (sent as `apikey` header)
- `TEST_API_KEY` — a real `sk_live_...` key for the tenant under test

If the file is missing, `lib.sh` exits 2 with a clear message — surface that to the user and offer to help populate it (the URL and anon key are in the Supabase dashboard; the API key comes from calling `/onboard` or `/api-keys` once).

If only `TEST_API_KEY` is missing and you have the Supabase MCP available, you can mint one in-session by calling `POST /onboard` (idempotent on email) or `POST /api-keys` against an existing tenant — don't fall back to running probes with just the anon key and calling 401s "the API is up." A 401 only proves the auth middleware boots; an authenticated 200 on `/me` is what actually validates the deploy.

If the user wants to point the suite at a different environment (staging vs prod), they can `SUPABASE_URL=... TEST_API_KEY=... bash scripts/health_check.sh` and the override wins — the env file just provides defaults.

## API surface this skill knows about

See `references/endpoints.md` for the full list with request/response shapes. The short version:

- `GET /me` — auth probe; returns tenant + stats
- `POST /onboard` — create tenant + first API key (idempotent on email)
- `GET|POST /api-keys`, `POST /api-keys/:id/revoke`
- `GET|POST /recipients`
- `GET|POST /plans`
- `GET|POST /subscriptions`, `GET /subscriptions/:id`, `POST /subscriptions/:id/cancel`
- `GET|POST /payments`
- `GET /ledger`

Error envelope is `{"error":{"code":"...","message":"..."}}` with codes `unauthorized`, `bad_request`, `not_found`, `conflict`, `method_not_allowed`.

## Why these particular scripts

- **Health check is separate from smoke** because the failure modes are different — "the project is unreachable" and "an endpoint regressed" call for different responses, and health is cheap enough to always run first.
- **Auth-flow runs end-to-end through the API-key lifecycle** because the API-key path is the entry point for every other call; if revocation doesn't work the whole tenant-isolation model is compromised.
- **Regression delegates to the existing suite** rather than re-implementing it. The bash tests in `supabase/tests/` are the source of truth — duplicating them here would invite drift.
- **Latency is intentionally not bundled.** Edge Function cold starts make casual latency measurements misleading; if the user wants real perf numbers, point them at Supabase's logs dashboard.

## Extending the skill

If the user adds a new endpoint:

1. Add a new `NN_<endpoint>.sh` under `supabase/tests/` following the pattern of the existing files (source `lib.sh`, use `req` / `assert_status` / `assert_jq`, end with `pass`).
2. Add the endpoint to `references/endpoints.md`.
3. If the endpoint warrants its own smoke probe, add a line to `scripts/smoke.sh`.

The numbered file convention (`00_`, `10_`, `20_`...) controls run order — keep cheap probes early so failures surface fast.
