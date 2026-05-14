#!/usr/bin/env bash
# Read-only smoke test: one GET per endpoint surface. No data is mutated.
# Useful right after a deploy to confirm every function is reachable and returns the expected shape.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
TESTS_DIR="$PROJECT_ROOT/supabase/tests"

if [ ! -f "$TESTS_DIR/lib.sh" ]; then
  echo "FAIL [smoke] cannot find $TESTS_DIR/lib.sh" >&2
  exit 2
fi

TEST_NAME="smoke"
# shellcheck disable=SC1090
. "$TESTS_DIR/lib.sh"

probe() {
  local label="$1" method="$2" path="$3" want_status="$4" shape_filter="$5" shape_expect="$6"
  req "$method" "$path"
  if [ "$STATUS" != "$want_status" ]; then
    fail "$label: expected $want_status, got $STATUS"
  fi
  if [ -n "$shape_filter" ]; then
    local got
    got=$(printf '%s' "$BODY" | jq -c "$shape_filter" 2>/dev/null || true)
    if [ "$got" != "$shape_expect" ]; then
      fail "$label: shape check '$shape_filter' expected $shape_expect, got ${got:-<empty>}"
    fi
  fi
  ASSERTION_COUNT=$((ASSERTION_COUNT+1))
}

probe "GET /me"            GET /me            200 'has("tenant")'        'true'
probe "GET /api-keys"      GET /api-keys      200 'has("api_keys")'      'true'
probe "GET /recipients"    GET /recipients    200 'has("recipients")'    'true'
probe "GET /plans"         GET /plans         200 'has("plans")'         'true'
probe "GET /payments"      GET /payments      200 'has("payments")'      'true'
probe "GET /ledger"        GET /ledger        200 'has("entries")'       'true'

# Method-not-allowed sanity (write-only verb on read endpoint)
probe "POST /me -> 405"    POST /me           405 '.error.code'          '"method_not_allowed"'

# Unknown subscription id -> 404 (validates the not_found envelope without creating data)
probe "GET /subscriptions/missing -> 404" \
  GET /subscriptions/00000000-0000-0000-0000-000000000000 404 '.error.code' '"not_found"'

pass
