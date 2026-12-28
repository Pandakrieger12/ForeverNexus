#!/bin/sh
# Every case is its own client session. They run side by side on up to four cores.
set -eu
cd "$(dirname "$0")/.."
LUA=${LUA:-lua5.1}
grep -o '^function cases\.[a-z]*' tests/client.lua | cut -d. -f2 | xargs -P 4 -n 1 "$LUA" tests/client.lua
