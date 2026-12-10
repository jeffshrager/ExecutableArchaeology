; Every atom's VALUE is an IPL-V push-down cell. LAMBDA binds a variable
; by preserving the cell (P=4) and storing the argument; it unbinds by
; restoring the cell (P=3). That is Lisp 1.5's dynamic binding, with no
; association list.
(SETQ N 100)
(DEFINE ((SHOWN (LAMBDA () N))
         (WITHN (LAMBDA (N) (SHOWN)))))
(SHOWN)
(WITHN 5)
(SHOWN)
; A SETQ inside a binding changes only the top of the push-down cell.
(DEFINE ((SETN (LAMBDA (N)
  (PROG () (SETQ N 'INSIDE) (RETURN (SHOWN)))))))
(SETN 1)
N
; The funarg problem: the function passed to MAPCAR sees whatever N is
; bound when it runs.
(DEFINE ((ADDN (LAMBDA (L N) (MAPCAR L '(LAMBDA (X) (PLUS X N)))))))
(ADDN '(1 2 3) 10)
; It goes wrong when the free variable has the same name as one of
; MAPCAR's own parameters (X* and F*): MAPCAR's binding hides it.
(DEFINE ((ADDN2 (LAMBDA (L X*) (MAPCAR L '(LAMBDA (Y) (PLUS Y X*)))))))
(ADDN2 '(1 2 3) 10)
