#!/bin/sh
# run.sh [-a] [FILE.lsp ...]
#   Run Lisp programs on IPLisp: the deck iplisp.card (rebuilt from
#   iplisp.ipl if that is newer), then prelude.lsp, then the files (or
#   standard input), all on the Lisp IPL-V, ../IPL-V/iplv.lisp.
#   The Lisp text is put on cards after the deck's start card. On the way
#   ; comments are removed and letters are made upper case. Only columns
#   1-72 of a card are read; longer lines get a warning.
#   Prints the transcript after the prelude (-a: all of it). The cycle
#   count goes to standard error.
set -e
DIR="$(cd "$(dirname "$0")" && pwd)"
ALL=
if [ "$1" = -a ]; then ALL=1; shift; fi
if [ "$DIR/iplisp.ipl" -nt "$DIR/iplisp.card" ] || [ "$DIR/mkdeck.py" -nt "$DIR/iplisp.card" ]; then
  python3 "$DIR/mkdeck.py" "$DIR/iplisp.ipl" "$DIR/iplisp.card"
fi
TMP="${TMPDIR:-/tmp}/iplisp.$$"
mkdir -p "$TMP"
trap 'rm -rf "$TMP"' EXIT
if [ $# -eq 0 ]; then set -- -; fi
cat "$DIR/prelude.lsp" "$@" | sed 's/;.*$//' | tr 'a-z' 'A-Z' > "$TMP/lisp.txt"
awk 'length($0) > 72 { printf "run.sh: warning: line %d is longer than 72 columns: %s\n", NR, $0 > "/dev/stderr" }' "$TMP/lisp.txt"
cat "$DIR/iplisp.card" "$TMP/lisp.txt" > "$TMP/run.card"
if ! "$DIR/runipl.sh" "$TMP/run.card" > "$TMP/out.txt" 2>&1; then
  cat "$TMP/out.txt" >&2
  exit 1
fi
sed 's/ *$//' "$TMP/out.txt" | grep -v '^\*\*\* END (' > "$TMP/clean.txt" || true
grep '^\*\*\* END (' "$TMP/out.txt" >&2 || true
if [ -n "$ALL" ]; then cat "$TMP/clean.txt"
else sed -n '/^END-OF-PRELUDE$/,$p' "$TMP/clean.txt" | sed 1d
fi
