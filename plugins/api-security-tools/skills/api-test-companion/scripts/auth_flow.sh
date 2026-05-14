#!/usr/bin/env bash
# Full API-key lifecycle: issue -> use -> list -> revoke -> confirm revoked.
# Side effect: leaves one revoked key in the tenant (harmless — revoked keys can't be used).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
TESTS_DIR="$PROJECT_ROOT/supabase/tests"

if [ ! -f "$TESTS_DIR/lib.sh" ]; then
  echo "FAIL [auth_flow] cannot find $TESTS_DIR/lib.sh" >&2
  exit 2
fi

TEST_NAME="auth_flow"
# shellcheck disable=SC1090
. "$TESTS_DIR/lib.sh"

# 1. Issue
req POST /api-keys '{"name":"auth-flow-probe"}'
assert_status 201
NEW_KEY=$(jq_get '.api_key')
NEW_ID=$(jq_get '.id')
assert_jq_matches '.api_key' '^sk_live_[A-Za-z0-9]+$'

# 2. Use
req_with_auth "Bearer $NEW_KEY" GET /me
assert_status 200

# 3. List shows it
req GET /api-keys
assert_status 200
assert_jq --arg id "$NEW_ID" '[.api_keys[].id] | index($id) != null' 'true'

# 4. Revoke
req POST "/api-keys/$NEW_ID/revoke"
assert_status 200

# 5. Revoked key denied
req_with_auth "Bearer $NEW_KEY" GET /me
assert_status 401
assert_jq '.error.code' '"unauthorized"'

pass
