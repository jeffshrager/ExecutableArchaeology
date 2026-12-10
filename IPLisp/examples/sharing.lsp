; CONS copies the head of the old list, so the new list shares its tail
; cells: a change to the tail shows in both lists.
(SETQ TAIL '(B C))
(SETQ L1 (CONS 'A TAIL))
(SETQ L2 (CONS 'X TAIL))
(RPLACA TAIL 'BEE)
L1
L2
; But CDR names the cell that held A, not TAIL's head, so the tail is
; EQUAL to TAIL but not EQ to it (in Lisp 1.5 it would be EQ).
(EQ (CDR L1) TAIL)
(EQUAL (CDR L1) TAIL)
(RPLACD L1 '(Y Z))
L1
