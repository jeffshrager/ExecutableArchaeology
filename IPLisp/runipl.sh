#!/bin/sh
# runipl.sh DECK.card [ADV-LIMIT]: run one card deck on ../IPL-V/iplv.lisp,
# printing only what the program prints (print lines have no prefix).
# Used by run.sh and for the probe decks in probes/.
DIR="$(cd "$(dirname "$0")" && pwd)"
DECK="$1"; LIMIT="${2:-200000000}"
FASL="${TMPDIR:-/tmp}/iplisp-iplv.fasl"
if [ ! -f "$FASL" ] || [ "$DIR/../IPL-V/iplv.lisp" -nt "$FASL" ]; then
  # iplv.lisp needs more than SBCL's default 1 GB dynamic space to compile.
  sbcl --dynamic-space-size 3072 --noinform --non-interactive --no-userinit \
    --eval "(let* ((real-error *error-output*)) (handler-bind ((error (lambda (e) (format real-error \"~&runipl.sh: compiling ../IPL-V/iplv.lisp failed: ~a~%\" e) (sb-ext:exit :code 1 :abort t)))) (let ((*standard-output* (make-broadcast-stream)) (*error-output* (make-broadcast-stream))) (compile-file \"$DIR/../IPL-V/iplv.lisp\" :output-file \"$FASL\"))))" || exit 1
  test -s "$FASL" || { echo "runipl.sh: compile produced no fasl at $FASL" >&2; exit 1; }
fi
exec sbcl --dynamic-space-size 3072 --noinform --non-interactive --no-userinit \
  --eval "(let ((*standard-output* (make-broadcast-stream)) (*error-output* (make-broadcast-stream))) (load \"$FASL\"))" \
  --eval '(setf *ipl-print-prefix* "")' \
  --eval "(handler-bind ((error (lambda (e) (format t \"~%*** IPL-V INTERPRETER ERROR at cycle ~a: ~a~%\" (ignore-errors (h3-cycles)) e) (sb-ext:exit :code 2 :abort t)))) (set-trace-mode :none) (handler-case (load-ipl \"$DECK\" :adv-limit $LIMIT) (ipl-halt () (format t \"~&*** HALT (J7)\"))) (format t \"~&*** END (~a cycles)~%\" (h3-cycles)))"
