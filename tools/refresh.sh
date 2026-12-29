#!/bin/sh
# Data update for CI: download, compare, protect, build and test. Publishes and commits nothing.
# Results: build/update/report.md, build/update/data.patch and the test package in dist/.
set -eu
cd "$(dirname "$0")/.."
python3 tools/fetch.py
code=0
python3 tools/update.py --accept || code=$?
if [ "$code" -ne 0 ]; then
  echo "The data stays as it is. See build/update/report.md"
  exit "$code"
fi
tools/check.sh
git add -N data
git diff --binary -- data docs/datenbestand.md > build/update/data.patch
echo "Review the report, then apply with: git apply build/update/data.patch"
