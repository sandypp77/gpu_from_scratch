import random
import cocotb
from cocotb.triggers import Timer

ADD, SUB, MUL, DIV = 0, 1, 2, 3          # must match localparams in alu.sv

def model(op, a, b):                      # same rules as emu.py
    if op == ADD: return (a + b) & 0xFF
    if op == SUB: return (a - b) & 0xFF
    if op == MUL: return (a * b) & 0xFF
    if op == DIV: return 0 if b == 0 else a // b

async def check(dut, op, a, b):
    dut.alu_op.value = op
    dut.rs_val.value = a
    dut.rt_val.value = b
    await Timer(1, "ns")                  # no clock: just let the gates settle
    got, want = int(dut.result.value), model(op, a, b)
    assert got == want, f"op={op} a={a} b={b}: got {got}, want {want}"

@cocotb.test()
async def test_edges(dut):                # hand-picked corner cases
    await check(dut, ADD, 200, 100)       # wrap → 44
    await check(dut, SUB, 3, 5)           # wrap → 254
    await check(dut, MUL, 20, 20)         # wrap → 144
    await check(dut, DIV, 7, 0)           # ÷0 → 0
    await check(dut, DIV, 7, 2)           # → 3

@cocotb.test()
async def test_random(dut):               # constrained random: 2000 cases
    random.seed(1)
    for _ in range(2000):
        await check(dut, random.randint(0, 3),
                         random.randint(0, 255),
                         random.randint(0, 255))