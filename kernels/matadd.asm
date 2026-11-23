; --- Kernel 5 ---
; C[i] = A[i] + B[i]

.threads 4
.data 1 2 3 4                   ; A, boxes 0–3
.data 5 6 7 8                   ; B, boxes 4–7

MUL   R0, %blockIdx, %blockDim
ADD   R0, R0, %threadIdx        ; i
CONST R1, #0                    ; baseA
CONST R2, #4                    ; baseB
CONST R3, #8                    ; baseC
ADD   R4, R1, R0                ; box of A[i]
LDR   R4, R4                    ; A[i]
ADD   R5, R2, R0                ; box of B[i]
LDR   R5, R5                    ; B[i]
ADD   R6, R4, R5                ; A[i] + B[i]
ADD   R7, R3, R0                ; box of C[i]
STR   R7, R6
RET