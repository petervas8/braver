#!/usr/bin/env bash
# Run a Brave test suite. Usage: scripts/test.sh brave_unit_tests --filter='GroupTab*'
# The container has no display, so the run gets a virtual X server; browser
# tests need one.
set -euo pipefail
source "$(dirname "$0")/env.sh"
braver_exec_batch "xvfb-run -a -s '-screen 0 1920x1080x24' pnpm run test $*"
