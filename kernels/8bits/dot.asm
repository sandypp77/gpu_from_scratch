; --- Kernel 3 ---
; sum = 0
; for k in range(4):
;    a = A[k]
;    b = B[k]
;    sum = sum + a * b
; out = sum

.threads 1
.data 1 2 3 4   ; A, boxes 0 - 3
.data 5 6 7 8   ; B, boxes 4 - 7

MUL R0, %blockIdx, %blockDim
ADD R0, R0, %threadIdx

CONST R1, #1    ; increment
CONST R2, #4    ; N
CONST R3, #0    ; Base A
CONST R4, #4    ; Base B
CONST R11, #8   ; Base C
CONST R5, #0    ; sum = 0
CONST R6, #0    ; k = 0

LOOP:
ADD R7, R3, R6  ; box = base A + k
LDR R7, R7      ; a
ADD R8, R4, R6  ; box = base B + k
LDR R8, R8      ; B
MUL R9, R8, R7  ; a * b
ADD R5, R5, R9; sum = sum + a * b
ADD R6, R6, R1  ; k += 1
CMP R6, R2      ; k vs N
BRn LOOP

STR R11, R5    ; memory[8] = sum
RET

