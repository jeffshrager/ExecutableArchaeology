# IPLisp: a Lisp 1.5 written in IPL-V

See [`IPLisp_guide.md`](IPLisp_guide.md) for the full hacker's guide.

## Background, and why the name is a pun

**IPL** (Information Processing Language) was created by Allen Newell,
Cliff Shaw and Herbert Simon at RAND and Carnegie Tech in 1956 to run the
Logic Theorist. It introduced linked lists, the available-space list,
push-down stacks, recursive subroutines, description lists and generators.
**IPL-V** (about 1958; manuals 1961 and 1964) was the portable version. It ran
on the IBM 650, 704, 7090, 1620 and other machines, and carried GPS, EPAM
and most early symbolic AI at RAND and Carnegie. An IPL-V program is an
assembly-like column of `PQ SYMB LINK` instructions for an imaginary
list-processing computer.

**Lisp** came out of it. John McCarthy saw IPL at the 1956 Dartmouth AI
summer project. He wanted list processing in a mathematical notation, not
in assembly code. After trying list processing inside FORTRAN (FLPL, at
IBM), he began Lisp at MIT in 1958 (CACM paper 1960; *LISP 1.5
Programmer's Manual* 1962). Lisp kept IPL's lists and added S-expressions,
conditional expressions, lambda, `eval` and garbage collection. By the
mid-1960s it had largely displaced IPL-V.

**The pun.** IPLisp runs that history backwards. Lisp was invented partly
to escape writing in IPL, and here IPL hosts a Lisp. The IPL-V interpreter
is itself written in Common Lisp, a descendant of Lisp 1.5, so an IPLisp
session is *Lisp 1.5 in IPL-V in Common Lisp*: a Lisp inside its ancestor
inside its descendant. The serious point is that the layer is thin. Most of
Lisp 1.5 maps directly onto IPL-V facilities that were there before Lisp
existed, and where the mapping breaks (dotted pairs, garbage collection) is
mostly where McCarthy changed the design. The guide's
[Background](IPLisp_guide.md#background-ipl-lisp-and-the-pun) section has more.

## How it works

IPLisp is a small Lisp 1.5 written in IPL-V. It runs on the Common Lisp
IPL-V interpreter in `../IPL-V/iplv.lisp`. The point is that IPL-V
(Newell, Shaw and Simon, 1956-64) is in effect the machine language of a
list-processing machine. So the Lisp is not built on an emulated
conventional machine: each Lisp idea is carried by the IPL-V facility that
already does that job.

| Lisp 1.5 | IPL-V |
|---|---|
| list | an IPL list. CAR = J81. CDR = J60: the cell holding the CAR serves as the head of the rest |
| CONS | J120 copies the old list's head (keeping its LINK, so the tail is shared), J64 inserts the new CAR |
| atom | a regional symbol (region A); new atoms come from a free list of unused symbols |
| property list | the atom's description list: GET = J10, PUT = J11, REMPROP = J14 |
| print name | a list of 5-character alphanumeric data terms, read by J182, printed by J157 |
| number | an integer data term; PLUS etc. = J110-J113, LESSP = J115 |
| variable binding | the atom's value cell is an IPL push-down cell: bind = preserve (P=4) + store, unbind = restore (P=3). This is Lisp 1.5's dynamic binding with no association list |
| argument passing | H0, as for J-functions. LENGTH's SUBR is J126 itself |
| COND, predicates | H5 |
| EVLIS, SUBR calls | J100 generators |
| READ | J180 (read card), J186 (input a character), J182 (field → data term), on its own line via W24 |
| PRINT | J154-J157, J161, on a second line |

## Running

```
./run.sh examples/arith.lsp           # a file (several may be given)
echo "(CONS 'A '(B))" | ./run.sh      # standard input
./run.sh -a examples/arith.lsp        # also show the prelude being read
```

`run.sh` rebuilds `iplisp.card` from `iplisp.ipl` (with `mkdeck.py`) when the
source is newer. It appends `prelude.lsp` and the program after the deck's
start card, then runs the deck with `runipl.sh`. Lisp text is read from
columns 1-72 of each line. `;` comments are stripped and letters are
uppercased first. The output is a transcript: `* form`, then its value.
`examples/*.out` are the current transcripts.

## Files

- `iplisp.ipl`: the IPL-V source, free-format, with comments.
- `iplisp.card`: the 80-column deck made from it (the artifact). Its first
  cards list the regional names given to the mnemonic routine names.
- `mkdeck.py`: source → deck. Also generates the built-in atoms (`.atom`),
  the free atom list and the object list.
- `prelude.lsp`: APPEND, REVERSE, MAPCAR, EQUAL, ASSOC, ... written in IPLisp.
- `run.sh`, `runipl.sh`: run a Lisp program / any card deck.
- `test.sh`: rerun the examples, rewriting `examples/*.out` (part of
  `../IPL-V/tests/regress.py`).
- `examples/`: programs and their transcripts.
- `probes/`: small decks that pinned down IPL-V behavior the design relies on.

## The language

Special forms (FSUBRs): QUOTE FUNCTION COND AND OR LIST SETQ DEFINE PROG GO.
Built-ins (SUBRs): CAR CDR CONS ATOM EQ NULL NOT NUMBERP RPLACA RPLACD PLUS
DIFFERENCE TIMES QUOTIENT REMAINDER ADD1 SUB1 LESSP GREATERP ZEROP MINUSP
LENGTH GET PUT REMPROP PRINT PRIN1 TERPRI READ EVAL APPLY SET RETURN. LAMBDA
and LABEL expressions; FEXPRs via `(PUT 'F 'FEXPR '(LAMBDA (ARGS) ...))`.
`(DEFINE ((NAME (LAMBDA ...)) ...))` as in Lisp 1.5. MAPCAR and MAPLIST
take the list first, as in Lisp 1.5.

## Where IPL-V and Lisp differ (limitations)

- **No dotted pairs.** IPL-V has no instruction that sets a LINK. Lists
  change only by insertion and deletion, so every list ends in the
  termination symbol. `(CONS 'A 'B)` is an error, and association lists
  hold two-element lists.
- **Tails are shared but not EQ.** `(CDR (CONS X L))` names the cell that
  holds X, not L's head, so it is EQUAL to L but not EQ.
- **Errors** print a message and return to the top level without
  unwinding: variables bound at the time stay bound.
- **No garbage collection.** The Lisp IPL-V never reuses cells.
- EQ compares two numbers by value (J114).

**The full guide is [`IPLisp_guide.md`](IPLisp_guide.md)**: every mechanism with its IPL-V code, a
walk-through of an evaluation, the reader and printer, how much dotted pairs
would take, costs, the interpreter fixes, and how to extend IPLisp.
