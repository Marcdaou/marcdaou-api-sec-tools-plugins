# Endpoint reference

Quick reference for the Supabase Edge Functions this skill tests. Source of truth is `supabase/functions/<name>/index.ts`.

## Auth

All endpoints require two headers:

- `apikey: <SUPABASE_ANON_KEY>` — Supabase project anon key
- `Authorization: Bearer <sk_live_...>` — tenant API key (or a JWT for some paths)

Base URL: `<SUPABASE_URL>/functions/v1`.

## Error envelope

```json
{"error": {"code": "bad_request", "message": "..."}}
```

Codes seen in the wild: `unauthorized`, `bad_request`, `not_found`, `conflict`, `method_not_allowed`.

## Endpoints

### `GET /me`
Returns `{tenant: {id, slug}, stats: {recipients, plans, subscriptions, total_paid_cents}}`. The cheapest auth probe.

### `POST /onboard`
Creates a tenant + first API key. Idempotent on the email. Returns the `sk_live_...` key in plaintext (only chance to see it).

### `GET /api-keys`
Lists keys for the tenant. Returns `{api_keys: [{id, name, prefix, revoked_at, ...}]}`. The full key is never returned again.

### `POST /api-keys`
Body: `{name: string}`. Returns `{id, api_key, name, ...}`. Status 201.

### `POST /api-keys/:id/revoke`
Revokes a key. Returns `{api_key: {revoked_at, ...}}`. Already-revoked → 404.

### `GET /recipients`
Returns `{recipients: [...]}`.

### `POST /recipients`
Body: `{external_id, name, email?}`. Duplicate `external_id` → 409. Missing `external_id` → 400.

### `GET /plans`
Returns `{plans: [...]}`.

### `POST /plans`
Body: `{name, amount_cents, interval}` where interval ∈ `{month, year, ...}` (see source). Invalid interval or negative amount → 400.

### `POST /subscriptions`
Body: `{plan_id, customer_external_id, customer_email?, splits: [{recipient_id, percentage}]}`. Splits must sum to 100, else 400. Status 201.

### `GET /subscriptions/:id`
Returns `{subscription: {...}}` or 404.

### `POST /subscriptions/:id/cancel`
Returns `{subscription: {status: "canceled", canceled_at, ...}}`.

### `POST /payments`
Body: `{subscription_id, amount_cents?}`. Amount defaults to plan amount. Charges against a canceled subscription → 400. Returns `{payment: {amount_cents, status, mock: true, ledger: [...]}}`.

### `GET /payments?subscription_id=...`
Returns `{payments: [...]}`.

### `GET /ledger?recipient_id=&payment_id=`
Returns `{entries: [...], total_cents}`. Bad UUID → 400.
