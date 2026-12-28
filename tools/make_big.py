N = 1000
code = [l for l in open("kernels/32bits/matadd.asm") if not l.startswith(".")]   

A = [1000 + i for i in range(N)]
B = [70000 + i for i in range(N)]

with open("kernels/32bits/matadd_1000.asm", "w") as f:
    f.write(f".threads {N}\n.params 0 {N} {2 * N}\n")
    f.write(".data " + " ".join(map(str, A)) + "\n")
    f.write(".data " + " ".join(map(str, B)) + "\n")
    f.writelines(code)