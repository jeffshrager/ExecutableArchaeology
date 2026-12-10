; McCarthy's universal function (1960), with association lists of
; two-element lists. Lisp in Lisp in IPL-V (in Common Lisp).
(DEFINE (
 (MEVAL (LAMBDA (E A) (COND
   ((NUMBERP E) E)
   ((ATOM E) (COND ((EQ E 'T) T) ((EQ E 'NIL) NIL)
                   (T (CADR (ASSOC E A)))))
   ((EQ (CAR E) 'QUOTE) (CADR E))
   ((EQ (CAR E) 'COND) (MEVCON (CDR E) A))
   (T (MAPPLY (CAR E) (MEVLIS (CDR E) A) A)))))
 (MAPPLY (LAMBDA (F ARGS A) (COND
   ((ATOM F) (COND
     ((EQ F 'CAR) (CAAR ARGS))
     ((EQ F 'CDR) (CDAR ARGS))
     ((EQ F 'CONS) (CONS (CAR ARGS) (CADR ARGS)))
     ((EQ F 'ATOM) (ATOM (CAR ARGS)))
     ((EQ F 'EQ) (EQ (CAR ARGS) (CADR ARGS)))
     (T (MAPPLY (MEVAL F A) ARGS A))))
   ((EQ (CAR F) 'LAMBDA)
     (MEVAL (CADDR F) (PAIRUP (CADR F) ARGS A)))
   ((EQ (CAR F) 'LABEL)
     (MAPPLY (CADDR F) ARGS (CONS (LIST (CADR F) (CADDR F)) A))))))
 (MEVCON (LAMBDA (C A) (COND
   ((MEVAL (CAAR C) A) (MEVAL (CADR (CAR C)) A))
   (T (MEVCON (CDR C) A)))))
 (MEVLIS (LAMBDA (M A) (COND ((NULL M) NIL)
   (T (CONS (MEVAL (CAR M) A) (MEVLIS (CDR M) A))))))
 (PAIRUP (LAMBDA (X Y A) (COND ((NULL X) A)
   (T (CONS (LIST (CAR X) (CAR Y)) (PAIRUP (CDR X) (CDR Y) A))))))
))
(MEVAL '(CAR (QUOTE (A B))) NIL)
(MEVAL '(CONS X Y) '((X 1) (Y (2 3))))
(MEVAL '((LAMBDA (X) (CONS X (QUOTE (B)))) (QUOTE A)) NIL)
(MEVAL '((LABEL APP (LAMBDA (X Y) (COND ((ATOM X) Y)
   (T (CONS (CAR X) (APP (CDR X) Y))))))
  (QUOTE (A B)) (QUOTE (C D))) NIL)
