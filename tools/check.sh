#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export PYTHONPATH=tools
python3 tools/build.py
# The archive test builds again, so the client sessions read their own copy meanwhile.
ADDONS=$(mktemp -d)
export ADDONS
trap 'rm -rf "$ADDONS"' EXIT
cp -R build/AddOns/. "$ADDONS"
python3 -m unittest discover -s tests -v & units=$!
find "$ADDONS" -name '*.lua' -exec luac5.1 -p {} + & syntax=$!
tests/client.sh
wait "$units"
wait "$syntax"
sha256sum dist/ForeverNexus-*.zip
