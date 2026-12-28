#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
export PYTHONPATH=tools
python3 tools/build.py
python3 -m unittest discover -s tests -v
find build/AddOns -name '*.lua' -exec luac5.1 -p {} +
tests/client.sh
sha256sum dist/ForeverNexus-*.zip
