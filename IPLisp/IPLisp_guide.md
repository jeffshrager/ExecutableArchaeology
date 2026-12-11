# IPLisp: a Hacker's Guide

IPLisp is a small Lisp 1.5 written in IPL-V. It runs on the Common Lisp IPL-V
interpreter, `../IPL-V/iplv.lisp`. It was written in December 2026 as an
argument in executable form: **IPL-V is, in effect, the machine language of
an early list-processing machine, and a Lisp falls out of it with very little
code.**

## Background: IPL, Lisp, and the pun

### IPL

IPL, the *Information Processing Language*, was created by Allen Newell,
J. C. (Cliff) Shaw and Herbert Simon at the RAND Corporation and Carnegie
Institute of Technology, starting in 1956. They needed it for the Logic
Theorist, the first program written to do something that looked like
thinking: it proved theorems from *Principia Mathematica*. IPL-I was a
design on paper. IPL-II ran the Logic Theorist on RAND's JOHNNIAC in 1956.
IPL-III and IPL-IV followed. IPL-V, designed around 1958, was the first
version meant to be portable. It was implemented on the IBM 650, 704,
709/7090 and 1620 and on several other machines. Its manual (Newell, ed.)
appeared in 1961, with a second edition in 1964. IPL-V carried most of the
early symbolic AI work at RAND and Carnegie: GPS, EPAM, the NSS chess
program, Simon's Heuristic Coder, and others.

IPL introduced most of the ideas that we now think of as list processing:

- memory as **linked lists** of cells, not fixed arrays;
- an **available-space list** that cells are taken from and returned to;
- **push-down stacks**, including one per storage cell;
- **recursive subroutines**, which those stacks make possible;
- **description lists**, attribute/value pairs attached to a list (the
  ancestor of the property list);
- **generators**, routines that apply a subprocess to each element of a
  structure.

What IPL did not have was a notation. An IPL-V program is a column of
`PQ SYMB LINK` instructions on punched cards. In effect it is an assembly
language for an imaginary list-processing computer that the interpreter
simulates.

### Lisp

John McCarthy saw the Logic Theorist and IPL at the 1956 Dartmouth summer
research project on artificial intelligence. He took up list processing
but did not want to write it in an assembly-like language. He first tried
embedding list operations in FORTRAN: FLPL, the FORTRAN List Processing
Language, written by Herbert Gelernter and Carl Gerberich at IBM for
Gelernter's geometry theorem prover, with McCarthy advising. FORTRAN had no
recursion and no conditional expressions, so in 1958 at MIT McCarthy began
Lisp. He described it in 1960 in "Recursive Functions of Symbolic
Expressions and Their Computation by Machine, Part I" (CACM). Steve Russell
noticed that the paper's universal function `eval` could be hand-compiled
into IBM 704 code, and that gave the first Lisp interpreter. The *LISP 1.5
Programmer's Manual* (McCarthy, Abrahams, Edwards, Hart and Levin, 1962)
fixed the language that IPLisp follows.

Lisp kept IPL's central idea, symbolic data held in linked lists, and put
on top of it things IPL lacked: an algebraic notation (S-expressions),
conditional expressions, Church's lambda notation, `eval` as a function in
the language itself, and garbage collection in place of IPL's explicit
erasure. McCarthy's own account is "History of Lisp" (1978). Even the names
`CAR` and `CDR` come from the IBM 704's address and decrement fields, not
from IPL. By the mid-1960s Lisp had largely replaced IPL-V, even for most
AI work, and IPL-V survived mainly in the Carnegie group's programs.

### Why IPLisp is a pun

The name is just IPL + Lisp, but the project runs history backwards. Lisp
was invented in large part to get *away* from writing list processing in
IPL. IPLisp writes a Lisp *in* IPL: the parent language hosts its own
child. And the IPL-V interpreter it runs on, `../IPL-V/iplv.lisp`, is
itself written in Common Lisp, the descendant of Lisp 1.5. So a session of
IPLisp is

```
Lisp 1.5  (IPLisp, 1962 language)
  running in IPL-V  (Newell, Shaw & Simon, 1958-64)
    running in Common Lisp  (iplv.lisp)
```

That is a Lisp inside its own ancestor inside its own descendant.

The joke also has a serious point, which is the thesis of this guide. If
IPL-V is the assembly language of a list-processing machine, then Lisp 1.5
should be a *thin* layer over it, and it is. That is why the Lisp is not
built on an emulated conventional machine: a Lisp running on a simulated
PDP-1 would show nothing about IPL-V. Instead, each Lisp 1.5 concept is
carried by the IPL-V facility that already does that job. Lisp lists are
IPL lists. Property lists are description lists. Variables are push-down
storage cells. The pushdown list is H0, and truth values are H5. Most of
IPLisp is a direct use of J-functions that Newell, Shaw and Simon defined
in the 1950s for quite different programs (the Logic Theorist, GPS, EPAM),
before Lisp existed. The places where the mapping breaks (no dotted pairs,
no garbage collection) are just as informative, and they are mostly the
places where McCarthy changed the design. They are collected in
[Where IPL-V and Lisp part company](#where-ipl-v-and-lisp-part-company).

---

Contents:

1. [Quick start](#quick-start)
2. [IPL-V in one page](#ipl-v-in-one-page)
3. [The mapping](#the-mapping)
4. [Data representation in detail](#data-representation-in-detail)
5. [Calling conventions](#calling-conventions)
6. [EVAL and APPLY](#eval-and-apply)
7. [Special forms](#special-forms)
8. [The reader](#the-reader)
9. [The printer](#the-printer)
10. [Top level and errors](#top-level-and-errors)
11. [Dotted pairs: how much is missing?](#dotted-pairs-how-much-is-missing)
12. [Where IPL-V and Lisp part company](#where-ipl-v-and-lisp-part-company)
13. [The deck and its tools](#the-deck-and-its-tools)
14. [Costs](#costs)
15. [Interpreter changes this project needed](#interpreter-changes-this-project-needed)
16. [Extending IPLisp](#extending-iplisp)
17. [Language reference](#language-reference)

---

## Quick start

```
cd IPLisp
./run.sh examples/arith.lsp             # one or more files
echo "(CONS 'A '(B C))" | ./run.sh      # standard input
./run.sh -a examples/arith.lsp          # include the prelude's transcript
```

The output is a transcript: each form is echoed after `* `, followed by its
value.

```
* (DEFINE ((FACT (LAMBDA (N) (COND ((ZEROP N) 1) (T (TIMES N (FACT (SUB1 N))))))
)))
(FACT)
* (FACT 30)
265252859812191058636308480000000
```

The lines are 80 columns wide because they are IPL-V print lines (J155), and
a long form breaks at column 80. The IPL-V cycle count goes to standard
error. A run ends with `*** HALT (J7)`: IPLisp halts the machine when it runs
out of cards.

`run.sh`:

1. rebuilds `iplisp.card` from `iplisp.ipl` with `mkdeck.py` if the source is newer,
2. strips `;` comments from `prelude.lsp` and the programs, and converts letters to upper case,
3. puts them after the deck's start card (the Lisp text is read *as cards*
   by the running IPL-V program),
4. runs the whole deck with `runipl.sh` (SBCL + `iplv.lisp`),
5. drops the prelude's part of the transcript, up to the line `END-OF-PRELUDE`.

Only columns 1-72 of a line are read, following the Lisp 1.5 card
convention. `run.sh` warns about longer lines. Their text past column 72 is
silently lost, and usually the form then never closes.

## IPL-V in one page

This section covers just enough IPL-V to read the code below. The 1964
manual is `../IPL-V/manual/`.

- **Cells.** A cell has a SYMB and a LINK. A **list** is a head cell whose
  LINK leads through cells to the termination symbol `0`. The head's SYMB
  may name a **description list** of attribute/value pairs.
- **Symbols.** *Regional* symbols are a letter plus digits (`A12`, `R30`,
  `J81`). *Local* symbols (`9-3`) are private to one routine or data
  structure. *Internal* symbols are made by the machine. In this interpreter
  they are written `9-nnnn`.
- **Instructions.** An instruction is `PQ SYMB LINK`. Q chooses the operand
  S: 0 means S = SYMB, 1 means S = the symbol *in* cell SYMB, 2 goes one
  level further. P chooses the operation:

  | P | Operation |
  |---|---|
  | 0 | execute S |
  | 1 | push S onto H0 |
  | 2 | pop H0 into cell S |
  | 3 | restore (pop) cell S |
  | 4 | preserve (push down) cell S |
  | 5 | replace (0) by S |
  | 6 | copy (0) into cell S |
  | 7 | branch to S if H5 is − |

  A blank LINK means the next card. LINK `0` means return. A routine's name
  in the LINK is a jump (a tail call).
- **H0** is the operand stack; "(0)" is its top and "(1)" the item below.
  **H5** holds the result of the last test, + or −. **W0-W9** are working
  registers. J4n preserves W0..Wn, J3n restores them, J2n moves
  (0)..(n) into them, and J5n preserves and then moves.
- **Every cell is a push-down stack.** P=4 pushes a copy of a cell's symbol
  down; P=3 pops it back. This is how H0 and the W registers work, and it
  works for *any* cell. IPLisp's variable binding is built on it.
- **J-functions** are the library. The ones IPLisp uses most:

  | J | Meaning |
  |---|---|
  | J2 | (0) = (1)? |
  | J6 | swap (0) and (1) |
  | J8 | pop H0 |
  | J10 | value of attribute (0) of list (1) |
  | J11 | assign a value to an attribute |
  | J14 | erase an attribute |
  | J60 | next cell |
  | J62 | locate (0) on list (1) |
  | J64 | insert (0) after cell (1) |
  | J65 | insert (0) at the end of list (1) |
  | J69 | delete (0) from list (1) |
  | J77 | is (0) on list (1)? |
  | J81 / J82 / J83 | 1st / 2nd / 3rd symbol of a list |
  | J90 | new empty list |
  | J91 / J92 | lists of 1 / 2 symbols |
  | J100 | generator: run a subprocess on each symbol of a list |
  | J110-J117 | arithmetic and numeric tests |
  | J120 | copy a cell |
  | J121 | make (0) identical to (1) |
  | J125 | add 1 |
  | J126 | count a list |
  | J130 | regional symbol? |
  | J131 | data term? |
  | J154-J161 | print line |
  | J180-J186 | read line |

## The mapping

| Lisp 1.5 | IPL-V | Where |
|---|---|---|
| list `(A B C)` | an IPL list: head → cells holding A, B, C | everywhere |
| CAR | **J81** (first symbol of a list) | `CAR` (R11) |
| CDR | **J60** (locate the next cell). The cell holding the CAR serves as the head of the rest | `CDR` (R12) |
| NIL | atom A1. The empty list read as `()` is NIL, and CDR of a one-element list is NIL | `CDR`, `NORM` |
| CONS | **J120** copies the old list's head, which keeps its LINK, so the tail is shared. **J64** inserts the new CAR after it | `CONS` (R13) |
| RPLACA | store (P=2) into the cell holding the CAR | `S.RPLACA` |
| RPLACD | **J121**: the first cell takes the LINK of a copy of the new tail's head | `S.RPLACD` |
| atom | a regional symbol of region A, `A1`-`A2999` | `.atom`, `INTERN` |
| object list | an IPL list of atoms, `S.OBL` | `INTERN` |
| new atoms | taken from `S.FREE`, a list of unused regional symbols made on data cards | `INTERN` |
| property list | the atom's **description list** | |
| GET / PUT / REMPROP | **J10** / **J11** / **J14** | `S.GET`, `S.PUT`, `S.REMPROP` |
| print name | the PNAME attribute: a list of 5-character alphanumeric data terms | reader, printer |
| function definitions | attributes EXPR, FEXPR (lambda expressions), SUBR, FSUBR (names of IPL routines) | `EVAL`, `APPLY` |
| number | an integer data term (Q=1) | |
| PLUS DIFFERENCE TIMES QUOTIENT REMAINDER | **J110 J111 J112 J113** (remainder in W11) | `S.PLUS` ... |
| LESSP / GREATERP / ZEROP / NUMBERP | **J115 / J116 / J117 / J131** | |
| LENGTH | **J126** (count list). The SUBR property of LENGTH *is* `J126` | |
| variable | the cell named by the atom's VALUE attribute, an IPL storage cell | `EVAL` |
| binding | **preserve (P=4) the value cell, then store**; unbinding is **restore (P=3)** | `BIND`, `UNBIND` |
| the pushdown list | **H0** | everywhere |
| argument passing to built-ins | arguments on H0, first one deepest, as for J-functions | `APPLY` |
| truth of a predicate | **H5**, turned into T or NIL by `TRUTH` | |
| EVLIS | a **J100 generator** whose subprocess evaluates and appends | `EVLIS`, `EVL1` |
| spreading arguments | **J100** with a subprocess that does nothing, leaving each argument on H0 | `APPLY`, `PUSHIT` |
| calling a SUBR / FSUBR | execute indirectly, **`01W2`**: execute the routine named in W2 | `EVAL`, `APPLY` |
| GO | **J62** locates the label on the PROG's own list | `F.PROG` |
| READ | **J180** reads a card. **J186** inputs a character as a symbol. **J182** turns a field into a data term. Reading happens on its own line, selected with W24 | reader |
| PRINT | **J156 / J157** enter a symbol / data term, **J161** spaces, **J155** prints, **J154** clears. Printing happens on a second line | printer |
| registers | W0-W3, saved with J4n/J5n and restored with J3n | everywhere |

## Data representation in detail

### Atoms

Every atom is a regional symbol of region A. The built-in atoms are made by
`mkdeck.py` from the `.atom` lines at the end of `iplisp.ipl`. Here are
the data cards for CAR:

```
     ATOM CAR                             A34   009-0       0    head: SYMB = description list 9-0
                                          9-0   000              description list head
                                                00A5             attribute PNAME
                                                009-1              value: print-name list 9-1
                                                00A18            attribute SUBR
                                                00R11              value: routine R11
                                                00A11            attribute VALUE
                                                009-2       0      value: value cell 9-2
                                          9-1   000              print-name list
                                                009-10      0      one term: 9-10
                                          9-2   00A13       0    value cell, holding UNBOUND (A13)
                                          9-10  21CAR       0    alphanumeric data term "CAR"
```

(The comments on the right are added here; the deck's own legend cards list
A5 = PNAME, A18 = SUBR, A11 = VALUE, A13 = UNBOUND, R11 = CAR.)

The head of an atom is an IPL list head with no list cells (LINK 0). Its
SYMB names its description list, the IPL-V structure for "attributes of
this object", which serves unchanged as a Lisp property list. The attribute
names are themselves atoms (PNAME, VALUE, SUBR, ...), so `(GET 'CAR 'SUBR)`
works and returns `R11`.

**Interning.** New atoms are made by the reader (`INTERN`, R25). It searches
the object list `S.OBL`, comparing print names term by term with J114
(`PNEQ`). If the name is new, it takes the first symbol from `S.FREE`, which
is a data-card list of the unused symbols A1000-A2999, and deletes it there
with J69. It gives the atom a PNAME (J11) and a value cell (a J120 copy of
the model cell `V.UNB`, which holds UNBOUND, assigned with J11). Then it puts
the atom at the front of `S.OBL` with J64. The free list is the program's
symbol space, reserved in advance like an IPL-V region: `.region A0 3000`.

Why regional symbols? IPLisp has to tell atoms from lists at run time, and
IPL-V has a test for exactly this, J130 ("is (0) regional?"). Every cell
made at run time (list cells, copies, data terms) gets an internal name,
which in this interpreter contains a `-`. So **J131 (data term?) → number;
J130 (regional?) → atom; otherwise → list**. This is the whole type
dispatch: `ATOMP` (R4) is five instructions.

### Lists

A Lisp list is an IPL list. The reader builds `(A B C)` as:

```
H ──► [A] ──► [B] ──► [C] ──► 0
```

`H` is a head cell whose SYMB is 0 (no description list). Each `[x]` is a
cell whose SYMB is x.

- **CAR** is J81 ("find the 1st symbol of list (0)").
- **CDR** is J60 ("locate the next cell after cell (0)"). CDR of H is the
  cell holding A. That cell can *serve as the head* of the list (B C):
  J81 of it gives B, J60 of it gives the cell holding B, and so on. Nothing
  reads a head's SYMB except J10/J11, and those are used only on atoms. So
  any cell of a list names the rest of the list after it. This is what lets
  CDR be a single J with no copying.
- **NIL.** If the cell holding the CAR is the last cell, CDR returns NIL
  (A1), not the cell, because that cell names an empty rest:

  ```
  CDR    40H0                ; (0) list -> the rest; NIL at the end
         ATOMP
         709-1
         J8
         10@NIL 0
  9-1    J60                 ; the cell holding the CAR is the rest,
         709-2               ; unless it is the last cell
         40H0
         J60
         J8
         709-2  0
  9-2    J8
         10@NIL 0
  ```
- **CONS** x L makes a new head that shares L's cells:

  ```
  before:   L ──► [B] ──► [C] ──► 0
  J120:     L' = copy of L's head, so L' ──► [B]   (same LINK)
  J64 x:    L' ──► [x] ──► [B] ──► [C] ──► 0
  clear the SYMB of L' (P=2 of the symbol 0 into it)
  ```

  L may itself be a cell from the middle of another list. Its SYMB is
  then an element, so it is cleared in the copy. CONS onto NIL uses J90 (a
  new empty list) instead of J120. The code is `CONS` (R13). So the two
  lists share their tail cells, and `examples/sharing.lsp` shows that an
  RPLACA of the tail is seen in both.
- **RPLACA** stores into the cell holding the CAR. **RPLACD** uses J121
  ("set (0) identical to (1)"): it copies the new tail's head (or makes an
  empty one for NIL), puts the old CAR into the copy, and makes the first
  cell identical to it. The first cell thereby gets the new tail's LINK.

### Numbers

Numbers are IPL integer data terms (PQ 01, value in the LINK). The reader
makes them with J182 from the digits of the token. Arithmetic routines copy
the constant K0 (J120) to get a fresh term for the result and then apply
J110-J113, which set the term (0) from (1) and (2). Numbers can be any size,
because the interpreter's integers are Common Lisp integers. `(FACT 30)` is
exact. The 1964 machines kept only the low-order digits.

### Variables: push-down binding

Each atom's VALUE attribute names a **value cell**, an ordinary IPL storage
cell like W0. EVAL of an atom fetches the symbol in it in one instruction,
`52H0` ("replace (0) by the symbol in the cell named by (0)"). Binding is
done in `BIND`:

```
9-4    12W1                ; preserve the variable's value cell,
       10@VALUE            ; then store the value in it
       J10
       20W2
       41W2                ; P=4: push the cell down
       21W2   9-1          ; P=2: store the argument in it
```

and unbinding is done in `UNBIND`, `31W1` (P=3, restore). There is no
association list. While a function runs, the current value of each variable
is on top of its own push-down cell, and the older values are below it. This
is **shallow dynamic binding**, the binding discipline of Lisp 1.5 (whose
association list gave the same dynamic scoping more slowly). Here it costs
two IPL instructions per variable, because IPL-V cells already push down.

`SETQ` (`F.SETQ`) stores into the top of the cell (`61W1`, P=6: copy (0)
into it), so it changes the innermost binding. `examples/dynamic.lsp`
shows all of this, including the "funarg problem": a function passed to
MAPCAR sees the bindings of MAPCAR's caller, and is captured by MAPCAR's own
parameters if it uses the same names. The prelude names those parameters
`X*` and `F*` to make that unlikely. A top-level SETQ changes the base value.

## Calling conventions

- **Values travel on H0.** EVAL takes a form from (0) and leaves its value
  there. Every routine's header comment says what it takes and leaves.
- **Registers.** A routine that uses W registers saves them first (J40-J43,
  or J50/J51, which also move inputs into them) and restores them on its way
  out, usually by naming J3n as the LINK of its last instruction. Because
  every routine does this, EVAL can recurse freely. W24, W25 and W30 belong
  to the I/O system, and W11 receives J113's remainder.
- **H5.** Tests set H5, as IPL tests do. `ATOMP`, `ISNIL`, `DIGITP`,
  `DELIMP` and `PENDING` all leave a + or − and pop their input. A Lisp
  predicate is such a test followed by `TRUTH`, which turns H5 into T or NIL:

  ```
  S.NULL ISNIL  TRUTH
  TRUTH  709-1               ; H5+ -> T, H5- -> NIL, in H0
         10@T   0
  9-1    10@NIL 0
  ```
- **SUBRs** (built-in functions) receive their evaluated arguments spread
  on H0, first argument deepest, exactly as a J-function receives its
  inputs. So `LENGTH`'s SUBR property is simply `J126`. Most SUBRs are a
  few instructions wrapped around one J (`S.PLUS` is `NUM2 10K0 J120 J110`).
  No argument count is checked. A SUBR given the wrong number of arguments
  unbalances H0.
- **FSUBRs** (special forms) receive the *unevaluated* argument list in (0).

## EVAL and APPLY

`EVAL` (R27):

1. **Number** (J131): its own value.
2. **Atom** (J130): the symbol in its value cell (`J10` for VALUE, then
   `52H0`). If that is UNBOUND, the error UNBOUND-VARIABLE.
3. **Form** `(F . ARGS)` with F an atom:
   - if F has an **FSUBR** property: execute that routine on the
     unevaluated ARGS with `01W2`, an IPL indirect execute;
   - if F has an **FEXPR** property: apply its lambda expression to the
     one-element list `(ARGS)` (made with J91);
   - otherwise: `EVLIS` the arguments, then `APPLY`.
4. **Form with a list in function position** (a LAMBDA or LABEL
   expression): EVLIS, then APPLY.

`EVLIS` (R28) is an IPL generator:

```
EVLIS  J41                 ; list (0) -> list of the values
       J90                 ; W0 = new list, W1 = its last cell
       60W0
       60W1
       J8
       10EVL1
       J100                ; run EVL1 on each form of the list
       11W0
       NORM   J31
EVL1   EVAL                ; the J100 subprocess: evaluate one form
       11W1                ; and put the value at the end
       J6
       J64
       11W1
       J60
       20W1
       J4     0            ; H5+: go on generating
```

The subprocess runs in EVLIS's context, so it can use EVLIS's W1. That is
how IPL-V generators were meant to be used.

`APPLY` (R30) takes the function in (1) and the argument list in (0):

- an atom with a **SUBR**: spread the arguments onto H0 with `10PUSHIT
  J100` (the subprocess `PUSHIT` is just `J4`, so each generated symbol
  stays on H0), then execute the routine with `01W2`;
- an atom with an **EXPR**: apply its lambda expression;
- any other atom: apply its *value* (a functional argument such as `F*` in
  MAPCAR). If the value is UNBOUND or the atom itself, the error is
  UNDEFINED-FUNCTION;
- `(LAMBDA PARAMS . BODY)`: `BIND` PARAMS to the arguments, `EVBODY` the
  body (the forms in the cells after PARAMS' cell; the value is the last
  one's), then `UNBIND`. Missing arguments are bound to NIL, and extra
  arguments are ignored;
- `(LABEL NAME LAMBDA)`: preserve NAME's value cell, store the lambda in
  it, apply the lambda, then restore the cell. A recursive call of NAME then
  finds the lambda as NAME's value, by the "any other atom" rule.

### Walk-through: `(FACT 2)`

1. TOP reads the form, echoes it, and calls EVAL.
2. EVAL sees a form whose CAR, FACT, has no FSUBR or FEXPR. EVLIS evaluates
   `(2)` to a new list holding the integer term 2.
3. APPLY finds FACT's EXPR, `(LAMBDA (N) (COND ...))`. BIND preserves N's
   value cell (holding UNBOUND) and stores 2 in it.
4. EVBODY evaluates the COND. `F.COND` evaluates `(ZEROP N)`: EVLIS gets 2
   from N's cell, APPLY spreads it onto H0 and executes `S.ZEROP`, which is
   `NUM1 J117 TRUTH`, giving NIL. The next clause's test is T, so EVBODY
   evaluates `(TIMES N (FACT (SUB1 N)))`.
5. The inner `(FACT 1)` preserves N's cell again: its stack now holds 1 over
   2 over UNBOUND. At the bottom, `(FACT 0)` returns 1. Each UNBIND restores
   one level, so when TIMES finally fetches N it gets 1 and then 2.
6. TOP prints the value 2.

## Special forms

Each FSUBR is an IPL routine that gets the unevaluated argument list:

| Form | Routine | How |
|---|---|---|
| `(QUOTE X)`, `(FUNCTION X)` | `F.QUOTE` | `J81`: the whole routine is one instruction |
| `(COND (P E...) ...)` | `F.COND` | evaluate each P; on the first non-NIL, EVBODY the rest of that clause (or return P's value if there is no rest) |
| `(AND ...)`, `(OR ...)` | `F.AND`, `F.OR` | left to right, stop at NIL / non-NIL |
| `(LIST ...)` | `F.LIST` | `EVLIS` |
| `(SETQ V FORM)` | `F.SETQ` | store into V's value cell (P=6) |
| `(DEFINE ((NAME LAMBDA) ...))` | `F.DEFINE` | J11 puts each lambda under EXPR; the value is the list of names |
| `(PROG VARS STATEMENT...)` | `F.PROG` | below |
| `(GO LABEL)` | `F.GO` | sets the flag cell `S.GO` to LABEL |
| `(RETURN X)` | `S.RETURN` (a SUBR) | stores X in `S.RVAL` and T in `S.RET` |

**PROG, GO and RETURN without non-local exits.** IPL-V has no way for a
routine to abandon its callers. Lisp 1.5, however, allowed GO and RETURN
only at the top level of a PROG or inside a COND there. So `F.PROG` binds its
variables to NIL (`BINDNIL`, using the same push-down cells) and evaluates
the statements one by one, skipping atoms (labels). After each statement it
looks at two flag cells:

- `S.RET` is set: the PROG's value is `S.RVAL`.
- `S.GO` is set: **J62** ("locate (0) on list (1)") searches the PROG's
  own list for the label, starting at the variable list's cell. Execution
  continues after the cell found. This is the IPL list search doing a
  jump.

EVBODY (COND clauses, lambda bodies) also stops early when a flag is set
(`PENDING`), so `(COND (P (SETQ ...) (GO A)))` works. `examples/prog.lsp`
has two loops.

## The reader

The reader is the largest part of IPLisp, because 1964 IPL-V's line input
works field by field (J181-J186), not by token.

**Two lines.** The manual's J180 reads a card "to line 1W24", and J155
prints "line 1W24". The column in use is 1W25. The reader and printer each
have their own line and column:

```
IN     10L.IN              ; select the input line
       20W24
       10C.IN
       20W25  0
```

and `OUT` does the same with `L.OUT` and `C.OUT`. Without this, printing a
value would wipe out the card being read, and a card holding two forms would
lose the second. (The interpreter had a single buffer for both lines, which
had to be fixed; see [below](#interpreter-changes-this-project-needed).)

**Characters.** J186 inputs the character at column 1W25 as an IPL symbol:
a digit as itself (`7`), anything else as the zeroth symbol of the region
it names (`A` → `A0`, `(` → `(0`), and a blank as nothing, with H5−. The
reader compares these with J2 against symbols written in the code (`10(`,
`10'`), and with J77 against the lists `DIGITS` and `DELIMS`. Characters are
never assembled into strings by hand.

**Routines:**

- `SKIPWS` moves to the next non-blank column. Past column 72 it reads the
  next card (J180, which resets 1W25 to 1). At the end of the cards it
  returns H5−.
- `READ1` dispatches on the character:
  - `(` reads a list with `READL`;
  - `'` reads the next form and wraps it as `(QUOTE x)` with J92;
  - `)` and `.` are errors;
  - anything else is an atom or number, read by `READAT`.
- `READL` reads forms until `)`, appending each one after the last cell with
  J64. An empty list becomes NIL (`NORM`).
- `READAT` scans the token's columns, counting its length and noting whether
  every character is a digit (an optional leading `-` is allowed). The
  scan ends at a blank, a delimiter `( ) ' .`, or column 73. It then goes
  back to the first column and lets **J182** do the conversion. J182 inputs
  "the field starting in column 1W25, of size 1W30" as a data term, "of the
  same type as input (0)". For a number, the field is the whole token and
  (0) is a fresh integer term. For an atom, the field is taken 5 columns at
  a time, each into a fresh alphanumeric term, and the terms make the print
  name list. That list goes to `INTERN`.

## The printer

`PRIN` (R19) prints:

- a number with J157 (enter data term);
- an atom by generating its print-name terms with **J100**, using the
  subprocess `PUTT` (J157 with line wrap). The pieces join up because J157
  advances 1W25 past each piece;
- a symbol with no print name (a routine name such as `R11` or `J126`, as
  returned by `(GET 'CAR 'SUBR)`) with J156, so you see the IPL symbol itself;
- a list recursively, between `(` and `)`, with J161 (increment column)
  for the spaces.

`PUTT` and `PUTS` handle the end of the line. J156/J157 give H5− if the item
does not fit, and they print the line (J155), clear it (J154) and try again.

## Top level and errors

```
TOP    RD                  ; read a form (H5- at the end of the cards)
       709-9
       OUT
       10K.STAR
       PUTT                ; "* "
       SPACE
       40H0
       PRIN                ; echo the form
       TERPRI
       EVAL
       PRIN                ; print its value
       TERPRI TOP
9-9    FLUSH
       J7     0            ; halt
```

**Errors.** `ERR` takes a culprit and a message atom
(UNBOUND-VARIABLE, UNDEFINED-FUNCTION, CAR-OF-ATOM, DOTTED-PAIR,
NOT-A-NUMBER, UNEXPECTED-), DOT-NOT-SUPPORTED, END-OF-INPUT,
LABEL-NOT-FOUND, ATOM-SPACE-FULL). It prints `*** ERROR message culprit`,
clears the GO/RETURN flags, and **jumps to TOP**. IPL-V has no way to unwind
the routines that were running, so they stay on the control stack (H1) under
the new top level and are never resumed. The variables they had bound stay
bound: after an error inside `(FACT 5)`, N still holds its value at the time
of the error, and a later top-level SETQ of N changes that binding. When the
cards run out, TOP halts the machine with J7, which ends the run however
deep the error levels are.

`examples/errors.lsp` shows several errors in a row. An error in the middle
of a form (a `.`) leaves the rest of the form to be read as further forms,
which can cause follow-on errors.

## Dotted pairs: how much is missing?

IPLisp has no dotted pairs. `(CONS 'A 'B)` is the error DOTTED-PAIR, and
the reader rejects `.`. How much does this matter, and how hard would it be
to add them?

**Why they don't fall out of the mapping.** An IPL-V cell is
structurally a cons: SYMB is the CAR and LINK is the CDR. But IPL-V gives the
programmer **no operation that sets a LINK**. The instruction codes P=0-7
all read or write a SYMB (of H0's top or of cell S). LINKs change only inside
the list-processing J's: insert (J63-J66), delete (J68-J70), divide (J75)
and copy (J120, J121). Each of these keeps a list a list, a chain of cells
ending in the termination symbol. That is deliberate. IPL-V's lists are
*sequences*, and its system (erasure, J72's local/regional rules, generators)
relies on their being well formed. Lisp's lists are made of *pairs*, and a
pair whose second half is an atom is simply a different object.

**Could the cells hold them anyway?** Yes. Nothing stops a LINK from naming
an atom (a regional symbol), and IPLisp could recognise the end of such a
chain with J130, as it already recognises atoms. The difficulty is only in
*making* such a cell. Since no instruction writes a LINK, a cell whose LINK
is atom B can only be made by copying (J120, J121) a cell whose LINK is
already B. Lists get around this by copying their own heads, which is the
CONS above. For atoms there is no such cell, but one could be provided:

1. `mkdeck.py` gives every atom, built-in and free, a **companion cell**
   whose LINK is that atom: one more card per atom, about 2,000 cards, with
   its name kept under a new attribute. Every atom comes from the cards, so
   every atom can have one.
2. `CONS x B` (B a non-NIL atom): copy B's companion (J120), store x in its
   SYMB, make a new head with J90 and insert any cell after it with J64,
   then make that cell identical to the copy (J121). The result is
   `H → [x] → B`. `RPLACD L B` works the same way.
3. `CDR` looks at the LINK of the cell holding the CAR (J60 pushes it). If
   it is an atom (J130), it returns the atom instead of the cell.
4. The printer prints ` . B` before `)`, and the reader accepts `. atom )`.
5. Anything that walks a list with an IPL generator (J100) or count (J126)
   must not be given a dotted list. J100 would step into the atom's head
   cell and generate one bogus element (the atom's description list). In
   IPLisp that means LENGTH and the argument spreading, both of which only
   ever see proper lists.

That is perhaps 40 instructions and a bigger deck: **not hard, but not
native.** It would be the one place where IPLisp builds a Lisp structure
that IPL-V's own J's do not understand.

**Does it matter?** Less than one might think, because the main uses of
dotted pairs in Lisp 1.5 are already covered by IPL-V facilities:

- **Association lists for variable bindings** (Lisp 1.5's EVAL used
  `((X . 1) ...)`): replaced by push-down value cells.
- **Property lists**: Lisp 1.5's were flat lists, and here they are
  description lists.
- **User data**: an a-list of two-element lists (`((A 1) (B 2))`) does the
  same job at the cost of one extra cell per entry. The prelude's ASSOC
  works on these, and `examples/meval.lsp` runs McCarthy's universal
  function that way (with CADR where the paper has CDR).

What it costs is **fidelity**. Lisp 1.5 programs that build or print dotted
pairs, or that use `(CDR (ASSOC ...))`, need small changes before they run.

**A deeper consequence of the same missing operation** is that
`(EQ (CDR (CONS X L)) L)` is NIL in IPLisp but T in Lisp. CDR returns the
cell that held X, not L's head. For CDR to give back L itself, CONS would
have to make a cell whose LINK is L. Doing that by copying needs a cell
whose LINK is already L, that is, L's predecessor, which in general does not
exist. So the headed-list representation (a list is named by a head that
precedes its first cell) is forced, and with it the loss of EQ on shared
tails. Unlike dotted pairs, this one cannot be fixed with companion cells;
only an operation that writes LINKs would fix it. Tails *are* shared
(RPLACA through one list is seen in the other); only their identity
differs. Programs that test tails with EQ (rare) must use EQUAL.

## Where IPL-V and Lisp part company

| Lisp 1.5 | IPLisp | Why |
|---|---|---|
| dotted pairs | not supported | no instruction sets a LINK; see above |
| EQ on shared tails | NIL; use EQUAL | same reason |
| errors unwind to the top level | the failed computation is abandoned but not unwound; its bindings stay | no non-local exit in IPL-V |
| garbage collector | none | the Lisp IPL-V never reuses cells (its J9/J71 don't free anything); a long run just grows |
| EQ on numbers: unreliable | compares values (J114) | convenient, and costs nothing |
| MAPCAR (list first) | the same, `(MAPCAR '(1 2) 'ADD1)` | as in Lisp 1.5, not later Lisps |
| floating point, strings, arrays | none | |
| arity checking | none for SUBRs | SUBRs take H0 like J's |
| 2,000 new atoms at most | `.free A1000 A2999` | the region reserved on the cards; change `.free` and `.region` for more |
| deep recursion | limited by SBCL's stack | J100 runs its subprocess with a recursive call of the interpreter, so each EVLIS level nests Common Lisp frames. Depths of a few hundred are fine |
| text | upper case, columns 1-72, no `;` (stripped by `run.sh`) | card conventions; J186 inputs `a` as `a0`, not `A0` |

## The deck and its tools

**`iplisp.ipl`** is ordinary IPL-V in a column-free notation:

```
NAME   PQSYMB LINK         ; comment          (NAME from column 1)
       PQSYMB LINK         ; comment          (no NAME)
```

PQ and SYMB are written together as in the old listings (`10@T`, `52H0`,
`709-2`). A token that doesn't start with two digits has PQ 00 (`J8`,
`EVAL`). Mnemonic names (`EVAL`, `S.PLUS`, `K.STAR`) are given regional names
by `mkdeck.py`: routines in order become R1, R2, ... and data become D1,
D2, .... `@NAME` is the regional symbol of a Lisp atom. Directives:

- `.title`, `.region`, `.code`, `.data`, `.start`: the IPL-V header cards;
- `.atom NAME IND=VAL ...`: a built-in atom, as shown above;
- `.free A1000 A2999`: the free list;
- `.oblist`: the object list.

**`iplisp.card`** is the deck: 3,988 cards. About 160 are the title,
the legend and the region cards. About 910 are the 74 routines, and about
35 are constants and flag cells. About 810 are the 65 built-in atoms, 2,001
are the free list, and 67 are the object list. The first cards list every mnemonic's regional name, so the deck
can be read on its own. Its column layout is that of Beyer's IBM 1620 loader
and the Lisp IPL-V: comment 1-40, type 41, name 43-47, PQ 49-50, SYMB
51-55, LINK 57-61. `mkdeck.py` checks field widths and the card character
set. The deck is meant for the Lisp IPL-V. It uses its print-line J's and
W24 lines, which Beyer's 1620 system does not have.

**`runipl.sh DECK`** runs any card deck on the Lisp IPL-V with plain print
lines, and reports interpreter errors and J7 halts. `run.sh` is built on it.

**`probes/`** holds the decks that settled what the design relies on, each a
few dozen cards:

- `p1-lists`: CAR/CDR/CONS with J81/J60/J120/J64, and RPLACA through a shared tail;
- `p2-smash`: the push-down bug below;
- `p3-read`: J180/J186/J182 reading on one line while printing on another.

To run one: `../mkdeck.py p1-lists.ipl && ../runipl.sh p1-lists.card`.

## Costs

Measured in IPL-V interpreter cycles (instructions plus J calls) on this
interpreter:

| Run | Cycles |
|---|---|
| reading and evaluating the prelude (13 definitions) | 188,000 |
| `(FACT 10)` | about 7,200 |
| each example in `examples/` | 210,000-610,000 in all |

A whole run (SBCL start-up, loading the interpreter, the prelude and a
program) takes about half a second. Most of the cost is J10, a linear search
of a description list. EVAL looks up FSUBR, FEXPR, SUBR, EXPR and VALUE that
way, and PNAME comes first on every list. Reading is also costly, because it
goes character by character through J186. For scale, the Logic Theorist runs
about 650,000 cycles on the same interpreter.

## Interpreter changes this project needed

Writing IPLisp exercised parts of `iplv.lisp` that no earlier program had.
All changes are listed in `../IPL-V/CHANGES_FROM_UPSTREAM.md` (section
"IPLisp, 2026-12-10"), and the regression suite (`../IPL-V/tests/regress.py`)
passes. In brief:

- **Push-down of the symbol 0.** Pushing onto a cell whose top symbol was
  0 *overwrote* the 0, because the interpreter took the cell to be an empty
  stack. A preserve (P=4) of a cell holding 0 was therefore lost, and the
  matching restore popped one level too far. The Logic Theorist had been
  doing this to W registers in M062 and M110 all along. Its proofs and its
  1963 comparison table are unchanged by the fix; only the absolute cycle
  stamps of rejected problems moved.
- **Lines.** The interpreter had a single 80-column buffer for reading and
  printing. Now the line is the one W24 names, as in the manual.
- **J182** makes integer terms, as the manual specifies (it always made
  alphanumeric ones). **J112** and **J113** were added.
- **J7** signals a condition before breaking, so `runipl.sh` can end
  cleanly.
- **J10/J131** no longer crash when given a J's name. **J2/J77** may be
  given the symbol H0, which J186 inputs for the character H.

## Extending IPLisp

**Adding a SUBR**, for example `(MAX A B)`:

1. Write the routine in the SUBR section of `iplisp.ipl`. It finds A
   and B on H0 (B on top) and leaves the result:

   ```
   S.MAX  NUM2
          J51                 ; W0 = B, W1 = A
          11W1
          11W0
          J115                ; (0) > (1), i.e. B > A ?
          709-1
          11W0   J31
   9-1    11W1   J31
   ```
2. Declare the atom at the end: `.atom MAX SUBR=S.MAX`.
3. `./run.sh` rebuilds the deck. Try `(MAX 3 7)`. (This example was checked: 7, and
   `(MAX -1 -5)` gives -1.)

**A special form** is the same, with `FSUBR=` and a routine that takes the
unevaluated argument list. **A function in Lisp** goes in `prelude.lsp`.
Keep its lines within 72 columns, and avoid parameter names that a
functional argument might use (dynamic binding).

To **debug**, run the deck the way `runipl.sh` does, but switch on the
interpreter's tracing (see `../IPL-V/README.md`) before `load-ipl`. For
example, `(setf *!!* (list :jcalls))` prints every J call and its inputs.
A run deck is `iplisp.card` followed by the Lisp text. Routine names in
traces are the R-numbers listed at the top of `iplisp.card`.

## Language reference

**Special forms (FSUBR):**

- `QUOTE`, `FUNCTION` (same as QUOTE; no closures)
- `COND`, `AND`, `OR`
- `LIST`
- `SETQ`
- `DEFINE`
- `PROG`, `GO`

**Built-in functions (SUBR):**

| Group | Functions |
|---|---|
| lists | `CAR CDR CONS RPLACA RPLACD LENGTH` |
| predicates | `ATOM EQ NULL NOT NUMBERP` |
| arithmetic | `PLUS DIFFERENCE TIMES QUOTIENT REMAINDER ADD1 SUB1` |
| numeric tests | `LESSP GREATERP ZEROP MINUSP` (all two-argument or one-argument) |
| properties | `GET PUT REMPROP`; `(PUT atom indicator value)` returns value |
| I/O | `PRINT PRIN1 TERPRI READ` (READ takes the next form from the cards) |
| evaluation | `EVAL APPLY SET RETURN` |

**Prelude (EXPR, in `prelude.lsp`):** `CAAR CADR CDAR CDDR CADDR EQUAL
APPEND REVERSE MEMBER ASSOC LAST MAPCAR MAPLIST`.

**Functions** are `(LAMBDA (params) body...)` (several body forms are
allowed) and `(LABEL name (LAMBDA ...))`. Define them with
`(DEFINE ((name (LAMBDA ...)) ...))`, or with `(PUT 'name 'EXPR '(LAMBDA ...))`.
An FEXPR, `(PUT 'name 'FEXPR '(LAMBDA (args) ...))`, receives its unevaluated
argument list.

**Constants:** `NIL`, `T`, integers (with an optional `-`).

**Examples** (`examples/*.lsp`, with transcripts in `*.out`):

| File | Shows |
|---|---|
| `basics` | lists and predicates |
| `arith` | FACT, FIB, Ackermann, GCD |
| `prog` | PROG loops |
| `plist` | property lists, and SUBRs as IPL routines |
| `dynamic` | push-down binding and the funarg problem |
| `sharing` | shared tails, RPLACA/RPLACD, EQ versus EQUAL |
| `errors` | errors and recovery |
| `meval` | McCarthy's universal function, interpreting LABEL and LAMBDA |
