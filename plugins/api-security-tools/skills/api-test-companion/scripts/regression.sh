#!/usr/bin/env bash
# Delegates to the canonical suite at supabase/tests/run_all.sh.
# Exists as a thin wrapper so the skill has a single "run everything" entry point
# that does not need to know where the underlying suite lives.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../../../.." && pwd)"
RUNNER="$PROJECT_ROOT/supabase/tests/run_all.sh"

if [ ! -x "$RUNNER" ]; then
  if [ -f "$RUNNER" ]; then
    chmod +x "$RUNNER" 2>/dev/null || true
  fi
fi
if [ ! -f "$RUNNER" ]; then
  echo "FAIL [regression] cannot find $RUNNER" >&2
  exit 2
fi

exec bash "$RUNNER" "$@"
