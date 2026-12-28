; --- Kernel 1 ---
; --- C[i] = 3 * A[i] + B[i]
.threads 8
.data 1 2 3 4 5 6 7 8
.data 8 7 6 5 4 3 2 1

; --- i = blockIdx * blockDim + threadIdx ---
MUL R0, %blockIdx, %blockDim
ADD R0, R0, %threadIdx

; --- INITIALIZE NUMBERS WE NEED ---
CONST R1, #0    ; Base A
CONST R2, #8    ; Base B
CONST R3, #16   ; Base C
CONST R4, #3    ; the 3 in 3 x A[i]

; --- READ A[i] & B[i] ---
ADD R5, R0, R1  ; R5 = 0 + i (box of A[i])
LDR R5, R5      ; R5 = A[i]

ADD R6, R0, R2  ; R6 = 8 + i (box of B[i])
LDR R6, R6      ; R6 = B[i]

; --- Math ---
MUL R7, R5, R4  ; 3 x A[i]
ADD R8, R7, R6  ; 3 x A[i] + B[i]

; --- WRITE C[i] ---
ADD R9, R0, R3  ; R9 = 16 + i (box of C[i])
STR R9, R8      ; memory[R9] = R8

RET