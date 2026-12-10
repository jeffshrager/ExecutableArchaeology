#!/bin/sh
# test.sh: rerun every example and rewrite examples/*.out. Run by
# ../IPL-V/tests/regress.py, which compares the new transcripts with the
# committed ones (git diff examples/ shows any change when run by hand).
set -e
cd "$(dirname "$0")"
for f in examples/*.lsp; do
  ./run.sh "$f" > "${f%.lsp}.out" 2>/dev/null
done
