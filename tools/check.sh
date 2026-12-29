#!/bin/sh
# Complete check: package, Python tests, Lua syntax and simulated client sessions. Independent parts run side by side.
set -eu
cd "$(dirname "$0")/.."
export PYTHONPATH=tools
python3 tools/build.py
# The archive test builds again, so the client sessions read their own copy meanwhile.
ADDONS=$(mktemp -d)
export ADDONS
trap 'rm -rf "$ADDONS"' EXIT
cp -R build/AddOns/. "$ADDONS"
find "$ADDONS" -name '*.lua' -exec luac5.1 -p {} + & syntax=$!
units=
for name in tests/test_*.py; do
  python3 -m unittest "tests.$(basename "$name" .py)" & units="$units $!"
done
tests/client.sh
for job in $units $syntax; do wait "$job"; done
sha256sum dist/ForeverNexus-*.zip
