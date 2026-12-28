; --- Kernel 5 ---
; C[i] = A[i] + B[i]

.threads 16
.params 0 32 64                                                ; newly added for parameter bases
.data 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32                  ; A, boxes 0–15
.data 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32                  ; B, boxes 16–31

MUL   R0, %blockIdx, %blockDim
ADD   R0, R0, %threadIdx        ; i
LDP   R1, #0                    ; R1 = base A   (was CONST R1, #0)
LDP   R2, #1                    ; R2 = base B   (was CONST R2, #16)
LDP   R3, #2                    ; R3 = base C   (was CONST R3, #32)
ADD   R4, R1, R0                ; box of A[i]
LDR   R4, R4                    ; A[i]
ADD   R5, R2, R0                ; box of B[i]
LDR   R5, R5                    ; B[i]
ADD   R6, R4, R5                ; A[i] + B[i]
ADD   R7, R3, R0                ; box of C[i]
STR   R7, R6
RET