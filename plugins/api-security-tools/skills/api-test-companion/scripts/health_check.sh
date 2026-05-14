#!/usr/bin/env bash
# Fastest possible "is the API alive?" probe.
# Sources the project's existing test helpers so it picks up the same .env.test.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# scripts/ -> skill root -> .claude/ -> project root
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
TESTS_DIR="$PROJECT_ROOT/supabase/tests"

if [ ! -f "$TESTS_DIR/lib.sh" ]; then
  echo "FAIL [health_check] cannot find $TESTS_DIR/lib.sh" >&2
  echo "  (this skill expects to live at <project>/.claude/skills/api-test-companion/)" >&2
  exit 2
fi

TEST_NAME="health_check"
# shellcheck disable=SC1090
. "$TESTS_DIR/lib.sh"

started_ms=$(python3 -c 'import time; print(int(time.time()*1000))' 2>/dev/null || echo 0)
req GET /me
elapsed_ms=0
if [ "$started_ms" != 0 ]; then
  now_ms=$(python3 -c 'import time; print(int(time.time()*1000))')
  elapsed_ms=$((now_ms - started_ms))
fi

assert_status 200
assert_jq_matches '.tenant.id' '^[0-9a-f-]{36}$'

printf 'PASS [health_check] reachable, /me 200 in %dms\n' "$elapsed_ms"
