#!/bin/sh
# Every case is its own client session. They run side by side and leave two cores free.
# tests/client.sh            all cases
# tests/client.sh gear map   only these
set -eu
cd "$(dirname "$0")/.."
LUA=${LUA:-lua5.1}
JOBS=$(($(nproc)>9 ? 8 : $(nproc)>3 ? $(nproc)-2 : 2))
if [ $# -gt 0 ]; then printf '%s\n' "$@"
else grep -o '^function cases\.[a-z]*' tests/client.lua | cut -d. -f2
fi | xargs -P "$JOBS" -n 1 "$LUA" tests/client.lua
