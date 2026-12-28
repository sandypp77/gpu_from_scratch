import os
import sys

from isa import INSTRUCTIONS, SHIFT, ALIASES, READ_ONLY, PROGRAM_SIZE, DATA_SIZE


class AsmError(Exception):
    pass


def error(lineno, msg):
    raise AsmError(f"line {lineno}: {msg}")


def parse_reg(tok, lineno):
    if tok in ALIASES:
        return ALIASES[tok]
    if tok[0] in "Rr" and tok[1:].isdigit() and int(tok[1:]) <= 15:
        return int(tok[1:])
    error(lineno, f"'{tok}' is not a register (R0-R15 or %blockIdx/%blockDim/%threadIdx)")


def parse_num(tok, lineno):
    if not (tok.startswith("#") and tok[1:].isdigit()):
        error(lineno, f"expected a number like #12, got '{tok}'")
    n = int(tok[1:])
    if n > 255:
        error(lineno, f"{n} does not fit in 8 bits (0-255)")
    return n


def encode(text, labels, lineno):
    parts = text.replace(",", " ").split()
    name, args = parts[0], parts[1:]

    if name.upper().startswith("BR"):
        base, flags = "BR", name[2:].lower()
    else:
        base, flags = name.upper(), ""

    if base not in INSTRUCTIONS:
        error(lineno, f"'{name}' is not in the ISA")
    opcode, fields = INSTRUCTIONS[base]
    if len(args) != len(fields):
        error(lineno, f"{base} takes {len(fields)} operand(s), got {len(args)}")

    word = opcode << 12
    for field, tok in zip(fields, args):
        if field == "imm":
            word |= parse_num(tok, lineno)
        elif field == "target":
            if not flags or set(flags) - set("nzp"):
                error(lineno, f"'{name}': branch flags must come from n, z, p")
            nzp = (("n" in flags) << 2) | (("z" in flags) << 1) | ("p" in flags)
            if tok in labels:
                target = labels[tok]
            elif tok.startswith("#"):
                target = parse_num(tok, lineno)
            else:
                error(lineno, f"unknown label '{tok}'")
            word |= (nzp << 9) | target
        else:  # rd, rs or rt
            reg = parse_reg(tok, lineno)
            if field == "rd" and reg in READ_ONLY:
                error(lineno, f"R{reg} is read-only, it can't be a destination")
            word |= reg << SHIFT[field]
    return word


def assemble(lines):
    threads, params, data, labels, program = 1, [], [], {}, []

    for lineno, raw in enumerate(lines, start=1):
        line = raw.split(";")[0].strip()          # drop comments
        if not line:
            continue
        if line.startswith(".threads"):
            threads = int(line.split()[1])
            continue
        if line.startswith(".params"):
            for tok in line.split()[1:]:
                if not tok.isdigit() or int(tok) > 0xFFFFFFFF:
                    error(lineno, f"param '{tok}' must fit in 32 bits")
                params.append(int(tok))
            continue
        if line.startswith(".data"):
            for tok in line.split()[1:]:
                if not tok.isdigit() or int(tok) > 0xFFFFFFFF:
                    error(lineno, f"data value '{tok}' must fit in 32 bits")
                data.append(int(tok))
            continue
        if ":" in line:                           
            label, line = line.split(":", 1)
            label, line = label.strip(), line.strip()
            if label in labels:
                error(lineno, f"label '{label}' defined twice")
            labels[label] = len(program)          
            if not line:
                continue
        program.append((lineno, line))

    words = [encode(text, labels, lineno) for lineno, text in program]

    if len(words) > PROGRAM_SIZE:
        raise AsmError(f"program has {len(words)} lines, max {PROGRAM_SIZE}")
    if len(data) > DATA_SIZE:
        raise AsmError(f".data has {len(data)} values, max {DATA_SIZE}")
    return words, data, threads, program, params


def write_outputs(out_dir, words, data, threads, params):
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "program.hex"), "w") as f:
        f.writelines(f"{w:04X}\n" for w in words)
    memory = data + [0] * (DATA_SIZE - len(data))
    with open(os.path.join(out_dir, "data_in.hex"), "w") as f:
        f.writelines(f"{v:08X}\n" for v in memory)
    with open(os.path.join(out_dir, "threads.txt"), "w") as f:
        f.write(f"{threads}\n")
    with open(os.path.join(out_dir, "params.txt"), "w") as f:
        f.writelines(f"{p}\n" for p in params)


def main():
    if len(sys.argv) != 3:
        sys.exit("usage: python tools/asm.py kernels/<name>.asm vectors/<name>")
    src, out_dir = sys.argv[1], sys.argv[2]
    with open(src) as f:
        lines = f.readlines()
    try:
        words, data, threads, program, params = assemble(lines)
    except AsmError as e:
        sys.exit(f"{src}: {e}")
    write_outputs(out_dir, words, data, threads, params)

    for addr, (w, (_, text)) in enumerate(zip(words, program)):
        print(f"{addr:3}  {w:04X}  {text}")
    print(f"{len(words)} instructions, {len(data)} data values, {threads} threads -> {out_dir}/")


if __name__ == "__main__":
    main()
