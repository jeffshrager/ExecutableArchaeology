; An atom's property list is its IPL-V description list:
; GET is J10, PUT is J11, REMPROP is J14.
(PUT 'APPLE 'COLOR 'RED)
(PUT 'APPLE 'TASTE 'SWEET)
(GET 'APPLE 'COLOR)
(GET 'APPLE 'SIZE)
(REMPROP 'APPLE 'COLOR)
(GET 'APPLE 'COLOR)
(GET 'APPLE 'TASTE)
; Built-in functions are IPL routines named on their property lists.
(GET 'CAR 'SUBR)
(GET 'COND 'FSUBR)
(GET 'LENGTH 'SUBR)
(GET 'APPEND 'EXPR)
; A function can be stored under EXPR by PUT as well as by DEFINE.
(PUT 'TWICE 'EXPR '(LAMBDA (X) (LIST X X)))
(TWICE 'HI)
