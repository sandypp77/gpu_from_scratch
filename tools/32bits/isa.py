INSTRUCTIONS = {
    "NOP":  (0b0000, []),
    "BR":   (0b0001, ["target"]),
    "CMP":  (0b0010, ["rs", "rt"]),
    "ADD":  (0b0011, ["rd", "rs", "rt"]),
    "SUB":  (0b0100, ["rd", "rs", "rt"]),
    "MUL":  (0b0101, ["rd", "rs", "rt"]),
    "DIV":  (0b0110, ["rd", "rs", "rt"]),
    "LDR":  (0b0111, ["rd", "rs"]),
    "STR":  (0b1000, ["rs", "rt"]),
    "CONST":(0b1001, ["rd", "imm"]),
    "LDP":  (0b1010, ["rd", "imm"]),
    "RET":  (0b1111, []),                             
}

SHIFT = {
    "rd": 8,
    "rs": 4,
    "rt": 0,
}

ALIASES = {
    "%blockIdx": 13,
    "%blockDim": 14,
    "%threadIdx": 15,
}
READ_ONLY = {13,14,15}

PROGRAM_SIZE = 256
DATA_SIZE = 65536


