; --- Kernel 2 ---
; sum = 0
; for k in range(4):
;    sum = sum + A[i*4 + k]
; C[i] = sum

.threads 4
.data 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16    ; A, boxes 0 - 15

MUL R0, %blockIdx, %blockDim
ADD R0, R0, %threadIdx

CONST R1, #1    ; increment
CONST R2, #4    ; N
CONST R3, #16   ; Base C
CONST R4, #0    ; sum = 0
CONST R5, #0    ; k = 0

MUL R6, R0, R2  ; i * 4
LOOP:
ADD R7, R6, R5  ; i * 4 + k
LDR R7, R7      ; A[i*4+k]
ADD R4, R4, R7  ; sum = sum  + A[i*4+k]
ADD R5, R5, R1  ; k += 1
CMP R5, R2      ; k vs N
BRn LOOP
ADD R9, R0, R3  ; R9 = 16 + i (box of C[i])
STR R9, R4
RET