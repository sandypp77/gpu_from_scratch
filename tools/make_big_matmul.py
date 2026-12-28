N = 16
T = N * N                                # threads = N x N answers
code = [l for l in open("kernels/32bits/matmul.asm") if not l.startswith(".")]

A = [1000 + i for i in range(T)]
B = [2000 + i for i in range(T)]

with open(f"kernels/32bits/matmul_{N}.asm", "w") as f:
    f.write(f".threads {T}\n.params 0 {T} {2 * T} {N}\n")
    f.write(".data " + " ".join(map(str, A)) + "\n")
    f.write(".data " + " ".join(map(str, B)) + "\n")
    f.writelines(code)