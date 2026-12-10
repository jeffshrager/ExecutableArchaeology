# Changes to `iplv.lisp` relative to upstream (jeffshrager/IPL-V @ 792cb15)

This interpreter began as a forward copy of jeffshrager/IPL-V @ 792cb15, made for the Heuristic Coder (`../HeuristicCoder/`), and was then fixed further to run Stefferud's Logic Theorist (`../LogicTheorist/`). The sections below were written in that order. For the full patch, run `diff <(git -C ~/Desktop/AIHistory/IPL-V/repo show 792cb15:iplv.lisp) iplv.lisp`. Nearly every change carries a `[Fixed: …]` / `[Added: …]` / `[Changed: …]` comment in the source.

**Tested (Heuristic Coder stage):**
- Ackermann: card deck `tests/Acker.Ipl` → 125, and `tests/Ackermann.liplv` → 61.
- J-probe deck `tests/jprobe.card`.
- The Heuristic Coder: `../HeuristicCoder/run.sh`, whose output is `../HeuristicCoder/run/t1*.txt`.
- The annexer: `../HeuristicCoder/annexer/run.sh`.

**Not tested at that stage: LT, EPAM, F1, R3, T123.** (LT was run later; see the last section.) Changes marked ⚠ alter behavior that these programs may depend on.

## Loader
1. **Reads 80-column card decks directly.** `load-ipl` looks at the first line: `(:` means `.liplv`, anything else means cards. New functions: `liplv-file?`, `card-cols`, `card-field`, `read-card`, `next-card-row`, `normalize-local`.
   - **Columns:** comment 1-40, type 41, name 43-47, sign 48, PQ 49-50, SYMB 51-55, LINK 57-61, comment 62-70, **id 71-80**.
   - **PQ:** blank means `00`; one blank column counts as 0.
   - **Integer terms (PQ 01):** the value comes from cols 51-61 with blanks removed, signed by col 48.
   - **Alphanumeric terms (PQ 21):** leading blanks are kept, and an all-blank term becomes `" "`.
   - **Skipped cards:** types 1 and 9, and blank cards.
2. **Old-style locals** `9n` → `9-n` (on cards only). ⚠ **A lone `9` is no longer local** (`local-symbol-by-name?`), so it is the internal symbol 9.
3. **Blank SYMB and LINK on the same card** both mean the next card. Previously this was a `break`.
4. **Blanks on a list's last card mean `0`.**
5. **Header Q parity:** even Q → routines, odd Q → data (Q=5 is data). P is ignored. ⚠ Before, only exact `00`/`01` switched mode.
6. **`convert-local-symbols`** skips non-string (numeric) fields.
7. **`create-undefined-regionals`** runs before execution starts. It creates empty `(0,0)` cells for used-but-undefined regional symbols (letter+digits, not H/W/J). ⚠ LT may reference symbols it never defines.
8. The auto-run `simple.liplv` block at the end of the file is quoted out.

## Executor and helpers
9. ⚠ **`numset`**: `(cell-q data-cell) 1` was outside the `setf`, so computed integers were never marked Q=1 (J157 printed them as 0). Now P=0, Q=1 are set.
10. ⚠ **J155** prints the line literally. `hack-output!!` (which dropped a `0` after `(` or `)`) is no longer called; LT may have relied on it. **J156** now enters region-0 symbols compactly (`A0` → `A`), per manual 16.2.
11. ⚠ **J62** now searches from the cell *after* (1) through the last cell. The old helper tested cell (1) itself and never tested the last cell.
12. ⚠ **J68** on the last cell now unlinks it from the previous cell (it emulates a private termination cell; it does a symtab scan). The old code did nothing (H5−).
13. ⚠ **J114** compares alphanumeric terms (P=2, Q=1) as text. Before, it was numeric only.
14. **J60** of a symbol with no cell (the termination symbol `0`) returns H5−. Before, it crashed.
15. ⚠ **J180** clears the line buffer before reading, and reads at most 80 columns.
16. ⚠ **J181** no longer overwrites an existing cell when it inputs a regional symbol.
17. ⚠ **J183/J184 scanner**: (0) gains (found − 1W25), per the manual. Before, (0) was set to the column. This is identical when (0) *is* 1W25, the usual J184 use.

## J-functions added
J12, J13, J61, J69, J70, J77, J83, J101 (emulates head marking), J118, J131, J149 (no-op), J150 (calls `pl`), J165 (no-op). Helpers: `last-cell-of-list`, `value-list-of-attribute`.

## Suggested procedure (for the IPL-V session; done 2026-10-03)
The plan is to **adopt this file wholesale**: copy it over `iplv.lisp` in the IPL-V repo. It is a drop-in replacement. `lt.lisp` only does `(load (compile-file "iplv.lisp"))` and then `(load-ipl "LTFixed.liplv" ...)`, and `.liplv` files still load as before (they are detected by their `(:` header).

1. Save a baseline first, using the old interpreter: `lt.out` and `ltresults/`, plus the Ackermann and EPAM results.
2. Copy this `iplv.lisp` over the old one and rerun LT, EPAM and the misccode tests.
3. If the output differs, use the ⚠ items above as a checklist. The likeliest causes are J62's search start, J68's last-cell deletion, J155 no longer calling `hack-output!!` (LT's `(0`-style symbols), a lone `9` no longer being local, header Q parity, and `create-undefined-regionals`. For each one, decide whether to keep the manual-correct behavior and adjust LTFixed, or to make the change conditional.
4. The auto-run `progn` at the end of the file is quoted out, so loading the file no longer runs `misccode/simple.liplv`. Re-enable it if the IPL-V repo wants that.

## Stefferud LT (dmoews deck), 2026-10-03

This file was copied into the IPL-V repo and then fixed until dmoews's unmodified Stefferud deck (now `../LogicTheorist/`) reproduced the 1963 output (see `../LogicTheorist/README.md`). The old `LTFixed.liplv` / `lt.lisp` run was **not** rechecked.

Loader:
- A type-5 header with **P=4** (restart mode: "reload from tape") is a no-op, because memory is already in place in a single run. It used to be taken as a start card for symbol `2`.
- **PQ 01 is an integer data term only in data sections.** In routines it means "execute the routine named in SYMB" (LT's `01W5`). The reader used to squeeze cols 51-61 into LINK for every 01 card. `read-card`/`next-card-row` now take the load mode.
- **A lone regional character `A` is read as `A0`**, the same symbol (and what J186 inputs). LT spells it both ways.
- **Non-digits after the region character are dropped**: `YES` → `Y0`. LT's run data has `K31 YES`, which is tested against `Y`.
- An all-blank alphanumeric term is kept as **five** blanks, not one. LT's /16 'DEFINITIONS' has a blank external name, which J157 enters 5 columns wide.

Line I/O (columns are 1-based throughout, per manual §16):
- J180 sets 1W25 = 1 (was 0); J154 sets 1W25 = 1 (was 0).
- J182 reads from column 1W25 (it used to drop the first character), takes the rightmost 5 columns of a longer field, and now sets H5.
- J156/J157 enter at column 1W25.
- J160: 1W25 = 1W21 + (0), with left margin 1, per the manual. It used to be (0).
- J156 prints an internal name `9-nnn` as `nnn`.

J-functions:
- **J68** (non-last cell): the cell it removes is returned to available space (symb/link cleared), and H5+ is set. The stale link used to fool J68's last-cell symtab scan into unlinking the wrong predecessor, which left a stray `0` in LT's theorem lists (M62).
- **J136** no longer overwrites Q of a data term (Q=1 is its type code), so J157 prints J120+J136 copies of integers correctly (LT's subproblem numbers printed as `0.`).

## Simon/Yngve sentence generator, 2026-10-04

Added so that the faithful deck `../SimonYngve2/ysimon.card` runs unmodified. With seed 53 its 20 sentences and derivations are identical to the 1620 run (`../SimonYngveSentenceGenerator/retro1620/sentences.txt`). Rerun afterwards with unchanged output: LT (24/24), the Heuristic Coder (`run/t1*.txt`), the annexer, and `tests/Acker.Ipl` (125) / `tests/Ackermann.liplv` (61).

- ⚠ **`numget`** returns negative numbers. It used to `break` on them. A program that ran before never reached that `break`, so its behavior is unchanged.
- **J123** negate (0) in place, no pop. The manual's "zero into minus zero" is not represented, since Lisp integers have no −0.
- **J129** random number in [0, (0)), integers only, as in Beyer's 1620 JJ129 (`MM D5,9013` / `SF 90` / `TF D5,99` / `M D5,D6`): the seed s, in the cell named by W10, becomes s × 9013 mod 10^10, and the output is a new integer ⌊s × (0) / 10^10⌋.
- **J153** print data term (0) without name or type: prints the value alone on a line.

## Print-line prefix, 2026-10-18

- **`*ipl-print-prefix*`** (new variable): the string J155 prints before each line. The default is the old hard-coded row of 32 colons and a space, so output is unchanged (`tests/regress.py`: 7/7 pass). Set it to `""` for bare lines, as `../SimonYngve2/run.sh clean` does. The colons stay the default because they mark print lines among traces and other output, which helps debugging.

## Exact symbol equality, 2026-10-18 (improvement plan Step 2.1)

- ⚠ **`ipl-string-equal`** compares symbols exactly, after `canonical-symbol` gives each its one spelling: `""` and `"0"` are the termination symbol `0`, and a lone region character `X` is `X0` (manual: "the character A by the IPL-V symbol A0"). It used to strip all trailing `0`s and blanks, so `Q1` = `Q10`, `K2` = `K20` and locals `9-12` = `9-120`. It is used by J2, J10, the J11/J12/J13 helpers, J62, J69 and J77. Trimming blanks from data-term contents stays with J114.
- Measured first: in about 94,000 calls in LT, the Heuristic Coder, the annexer and Yngve, the old and exact comparisons never differed. So the four programs never relied on the trimming, and their outputs are unchanged (`tests/regress.py`: all pass).
- New probe deck `tests/symprobe.card` (`regress.py symbols`). Before the fix it gave `Q1` = `Q10`, `K2` = `K20` and `9-12` = `9-120`, and J10 found `Q10`'s value when asked for `Q1`'s (Q10 first on the description list). `A01` and `A1` are different symbols, both before and after (probe R6).
- Not changed yet: the plain `string-equal` comparisons (J66 and one J11 path), which are exact except for case.

## Simple bugs and efficiency, 2026-10-18 (improvement plan Steps 2.2-2.9 and parts of 3)

All outputs are unchanged (`tests/regress.py`, all pass). The new `tests/fixprobe.card` (`regress.py fixes`) shows the fixes to J166 and J66.

- **J137**: the first of two definitions was dead code (the second, which follows the manual, replaced it). It is deleted, and the live one's argument is named `[0]`, per the file's convention.
- **J17**: reads every digit of Wn. `W10`-`W42` were read as `W1`-`W4`.
- ⚠ **J166** pops its unit and sets H5+ (manual: "J166 sets H5+, and restarting causes H5 to be set −"). It popped nothing, so LT's X9 (`10N2 J166 J165`, run at the start card) left N2 on H0 for the whole run.
- **J183/J184 scanner** examines column 80 (the loop stopped before it, at the `WWW OBIWON` comment).
- **J126's count and 1W25** are created as integer data terms, P=0 Q=1 (were P=1 Q=2).
- ⚠ **J66** searches from the cell after (1) with the symbol comparison. It also tested (1)'s own SYMB (a head's description list) and used `string-equal`. **J14**'s attribute search uses the symbol comparison too.
- **H5 in J63-J66 is deliberately not set.** The plan proposed setting it, but the manual specifies no H5 for these, and Beyer's library J65 (`40H5 J6 J61 J6 30H5 J64`) preserves H5 around its work. (J64 still sets H5+, as before.)
- **J arguments**: `defj` records each J's argument list in `*jfn-plists*`, and the executor fetches exactly that many H0 entries. It used to get them from `function-lambda-expression`, which needs `(debug 3)`, and it walked the whole H0 stack on every J call. Built at `(debug 1)`, the old executor crashes and the new one runs LT 24/24 and Yngve identically. But 83 LT effort figures differ by a constant 28 cycles within one theorem, so something else still depends on `(debug 3)`, which stays.
- **Execution history** (`*card-cycles.ids-executed*`, for `trace!`/`backtrace!`) keeps the last 10,000 entries and is cleared by `reset!`. It grew without limit (952,340 entries for LT).
- **`load-ipl`'s default `:adv-limit`** is 10^8 (was 100); `run`'s is too (was 1000).

Profile of LT (2.6 s, 650,000 cycles): about 25% is J68's last-cell case, which scans the whole symbol table, and about 24% is symbol-table inserts (cells are never reclaimed). Both belong to the memory model (plan Steps 4-5). The changes above save about 2% of time and bound the history's memory.

## J153 for alphanumeric terms, 2026-10-18 (EPAM II)

- **J153** prints SYMB for an alphanumeric data term (P=2, Q=1), and LINK only for an integer (P=0, Q=1). It printed LINK for any Q=1 term, so EPAM II's E4 printed the letter A as `0`. The Simon/Yngve deck only prints integers with J153, so its output is unchanged (`tests/regress.py`).

## IPLisp, 2026-12-10

Found while writing `../IPLisp/` (a Lisp 1.5 written in IPL-V). Probe decks are in `../IPLisp/probes/`.

- ⚠ **`ipush` (P=1, P=4, every push-down)**: a stack whose top symbol was `0` was treated as empty, and the next push *overwrote* the 0 instead of pushing it down. So `10X1 100 10X2 J8` left X1 on top, not 0, and preserving (P=4) a W register holding 0 was silently lost, so its later restore popped one level too far. Now a push overwrites only a truly empty stack (head 0 with no pushed-down cells) and never when the symbol pushed is itself 0 (`probes/p2-smash.ipl`). Effects: **LT**: same proofs, same 1963 comparison table (24/24, same per-theorem subproblem counts and effort). The old behavior lost W-register preserves in M062 and M110. Only the absolute cycle stamps on "rejected problem" lines moved (`lt-stefferud-lisp.out` updated). **Annexer**: same annexed structure; only generated cell names (`9-468` → `9-471`, ...) changed (`output.txt`, `memory.txt` updated). Heuristic Coder and Yngve: unchanged.
- **Line 1W24**: J180 reads, J155 prints, and J154/J156/J157/J160/J161/J181-J186 work in the line named by W24, one 80-column buffer per symbol, as in the manual. There was a single buffer for everything, so printing destroyed the card being read. With W24 = 0 (every older program) nothing changes.
- **J182** makes an integer term when its input (0) is an integer term (manual: "the data type of input (0) determines the data type of the output"). Non-digits are ignored, and a `-` makes it negative. Otherwise it makes an alphanumeric term and now also sets its P=2, Q=1. (OPEN_ISSUES #2.)
- **J112** (multiply) and **J113** (divide; remainder in the data term W11, as the manual says) added.
- **J7** signals the condition `ipl-halt` before breaking, so a script can end cleanly when a program halts.
- **J10** and **J131** give H5− when (1) or (0) names a J (a function here, not a cell), instead of crashing.
- **H0 as an argument**: the debugging guard that refuses the symbol `H0` as a J's input now allows it for J2 and J77, which only compare symbols. J186 inputs the character H as H0.
