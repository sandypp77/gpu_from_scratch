; --- Kernel 4 ---
;row = i // N
;col = i - row * N
;sum = 0
;for k in range(N):
;    a = A[row*N + k]
;    b = B[k*N + col]
;    sum = sum + a * b
;C[i] = sum

.threads 4
.params 0 4 8 2
.data 1 2 3 4
.data 5 6 7 8

MUL R0, %blockIdx, %blockDim
ADD R0, R0, %threadIdx

CONST R1, #1    ; increment
LDP R2, #0    ; Base A
LDP R3, #1    ; Base B
LDP R4, #2    ; Base C
CONST R5, #0    ; sum = 0
CONST R6, #0    ; k = 0
LDP R7, #3    ; N

DIV R8, R0, R7  ; row = i // N
MUL R9, R8, R7  ; row * N
SUB R9, R0, R9  ; col = i - row * N

LOOP:
MUL R10, R8, R7 ; row * N
ADD R10, R10, R6; row * N + k
ADD R10, R10, R2; box = base A + row * N + k
LDR R10, R10    ; a

MUL R11, R6, R7 ; k * N
ADD R11, R11, R9; k * N + col
ADD R11, R11, R3; box = base B + k * N + col
LDR R11, R11    ; b

MUL R12, R11, R10   ; a * b
ADD R5, R5, R12     ; sum = sum + a * b

ADD R6, R6, R1      ; k += 1
CMP R6, R7          ; k vs N
BRn LOOP

ADD R10, R0, R4     ; box of C[i]
STR R10, R5         ; memory[R10] = R5
RET 
