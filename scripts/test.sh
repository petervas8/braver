#!/usr/bin/env bash
# Run a Brave test suite. Usage: scripts/test.sh brave_unit_tests --filter='GroupTab*'
set -euo pipefail
source "$(dirname "$0")/env.sh"
braver_exec_batch "pnpm run test $*"
