; IPLisp prelude: functions written in IPLisp itself, read at start-up.
; Text must stay in columns 1-72 (the rest of a card is ignored).
; Parameter names end in * where a function takes a functional
; argument: binding is dynamic (as in Lisp 1.5), so a parameter named
; L would capture a free L in the function passed in.
(DEFINE (
 (CAAR (LAMBDA (X) (CAR (CAR X))))
 (CADR (LAMBDA (X) (CAR (CDR X))))
 (CDAR (LAMBDA (X) (CDR (CAR X))))
 (CDDR (LAMBDA (X) (CDR (CDR X))))
 (CADDR (LAMBDA (X) (CAR (CDR (CDR X)))))
 (EQUAL (LAMBDA (X Y) (COND
   ((ATOM X) (EQ X Y))
   ((ATOM Y) NIL)
   ((EQUAL (CAR X) (CAR Y)) (EQUAL (CDR X) (CDR Y))))))
 (APPEND (LAMBDA (X Y) (COND ((NULL X) Y)
   (T (CONS (CAR X) (APPEND (CDR X) Y))))))
 (REVERSE (LAMBDA (L) (PROG (R)
   A (COND ((NULL L) (RETURN R)))
     (SETQ R (CONS (CAR L) R))
     (SETQ L (CDR L))
     (GO A))))
 (MEMBER (LAMBDA (X L) (COND ((NULL L) NIL)
   ((EQUAL X (CAR L)) T)
   (T (MEMBER X (CDR L))))))
 (ASSOC (LAMBDA (X A) (COND ((NULL A) NIL)
   ((EQUAL X (CAAR A)) (CAR A))
   (T (ASSOC X (CDR A))))))
 (LAST (LAMBDA (L) (COND ((NULL (CDR L)) (CAR L))
   (T (LAST (CDR L))))))
 (MAPCAR (LAMBDA (X* F*) (COND ((NULL X*) NIL)
   (T (CONS (F* (CAR X*)) (MAPCAR (CDR X*) F*))))))
 (MAPLIST (LAMBDA (X* F*) (COND ((NULL X*) NIL)
   (T (CONS (F* X*) (MAPLIST (CDR X*) F*))))))
))
'END-OF-PRELUDE
