# Add => C[i] = A[i] + B[i]
i = my thread number
C[i] = A[i] + B[i]

Thing	Example choice	Why
Registers	16 per thread: R0–R15	Workspace for each thread
Special registers	R13 = blockIdx, R14 = blockDim, R15 = threadIdx (read-only)	“Who am I” without an extra instruction
Data memory	256 slots, 8 bits each	Where A, B and C live
Program memory	256 slots, 16 bits each	Where the kernel lives
Memory layout	A at 0–7, B at 8–15, C at 16–23	So the kernel knows where to look

# Add
i = blockIdx * blockDim
i = i + threadIdx
put 0 in a register,  address = 0 + i,  a = memory[address]
put 8 in a register,  address = 8 + i,  b = memory[address]
sum = a + b
put 16 in a register, address = 16 + i
memory[address] = sum
stop

# Multiplication
i = blockIdx * blockDim
i = i + threadIdx
put 0 in a register, address = 0 + i
a = memory[address]
put 8 in a register, address = 8 + i
b = memory[address]
mul = a * b
put 16 in a register, address = 16 + i
memory[address] = mul
stop

# Dot Product
c = 0
k = 0
loop:
    address = 0 + k, a = memory[address]
    address = 8 + k, b = memory[address]
    c = c + a * b
    k = k + 1
    if k < 8, go back to loop
put 16 in a register, memory[16] = c
stop

# Dot Product => Parallel Version
i = blockIdx * blockDim
row = i / 2
col = i - row * 2
c = 0
k = 0
loop:
    address = 0 + row * 2 + k, a = memory[address]
    address = 4 + k * 2 + col, b = memory[address]
    c = c + a * b
    k = k + 1
    if k < 2, go back to loop
address = 8 + i, memory[address] = c
stop


Mnemonic
ADD => Rd = Rs + Rt
SUB => Rd = Rs - Rt
MUL => Rd = Rs * Rt
DIV => Rd = Rs / Rt
CONST => Rd = IMM8
STP

# (Upgrade) Add LDP in kernel with row: opcode, format, meaning, edge case

