; PROG, SETQ, GO, RETURN. GO and RETURN set a flag that PROG tests
; after each statement; J62 finds the label on the PROG's own list.
(DEFINE ((SUMTO (LAMBDA (N) (PROG (I S)
   (SETQ I 0) (SETQ S 0)
   LOOP (COND ((GREATERP I N) (RETURN S)))
   (SETQ S (PLUS S I))
   (SETQ I (ADD1 I))
   (GO LOOP))))))
(SUMTO 100)
(DEFINE ((IOTA (LAMBDA (N) (PROG (L)
   A (COND ((ZEROP N) (RETURN L)))
   (SETQ L (CONS N L))
   (SETQ N (SUB1 N))
   (GO A))))))
(IOTA 12)
(PROG (X) (SETQ X 'DONE))
I
