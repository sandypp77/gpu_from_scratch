import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, ClockCycles
from pathlib import Path

THREADS = 4
LATENCY = 2                     # ticks memory takes to answer (try 1 and 10 too)

KERNEL = Path(__file__).parent.parent / "kernels" / "matadd.hex"   # the kernel folder
BASE_A, BASE_B, BASE_C = 0, 4, 8                                   # <- your CONSTs


def load_hex(path, size=256):
    words = [int(w, 16) for w in path.read_text().split()]
    return words + [0] * (size - len(words))


def lane(value, i, width):
    """Cut lane i's field out of a packed vector (lane 0 = lowest bits)."""
    return (value >> (i * width)) & ((1 << width) - 1)


async def program_memory(dut, program):
    wait = 0
    while True:
        await FallingEdge(dut.clk)
        wait = wait + 1 if int(dut.prog_mem_valid.value) else 0
        if wait >= LATENCY:
            dut.prog_mem_data.value = program[int(dut.prog_mem_addr.value)]
            dut.prog_mem_ready.value = 1
        else:
            dut.prog_mem_ready.value = 0


async def data_memory(dut, data):
    wait = [0] * THREADS
    while True:
        await FallingEdge(dut.clk)
        rv    = int(dut.data_mem_read_valid.value)
        wv    = int(dut.data_mem_write_valid.value)
        addrs = int(dut.data_mem_addr.value)
        wdata = int(dut.data_mem_wdata.value)

        ready, rdata = 0, 0
        for i in range(THREADS):
            asking = lane(rv, i, 1) or lane(wv, i, 1)
            wait[i] = wait[i] + 1 if asking else 0
            if wait[i] >= LATENCY:
                addr = lane(addrs, i, 8)
                if lane(wv, i, 1):
                    data[addr] = lane(wdata, i, 8)        # STR: store
                else:
                    rdata |= data[addr] << (i * 8)        # LDR: answer
                ready |= 1 << i

        dut.data_mem_ready.value = ready
        dut.data_mem_rdata.value = rdata


async def run_block(dut, block_id, max_ticks=5000):
    dut.start.value = 0
    dut.reset.value = 1
    await ClockCycles(dut.clk, 2)
    dut.reset.value = 0
    dut.block_id.value = block_id
    dut.start.value = 1

    for tick in range(max_ticks):
        await RisingEdge(dut.clk)
        if int(dut.done.value):
            dut.start.value = 0
            return tick

    raise AssertionError(
        f"block {block_id} stuck: core_state={int(dut.core_state.value)} pc={int(dut.pc.value)}"
    )


@cocotb.test()
async def test_matadd_core(dut):
    program = load_hex(KERNEL / "program.hex")
    data    = load_hex(KERNEL / "data_in.hex")
    before = list(data)
    threads = int((KERNEL / "threads.txt").read_text().split()[0])
    blocks  = (threads + THREADS - 1) // THREADS

    # expected result, computed from the starting data (before the GPU touches it)
    expected = [(data[BASE_A + i] + data[BASE_B + i]) & 0xFF for i in range(threads)]

    # every input gets a known value before the first tick (no X)
    dut.start.value = 0
    dut.block_id.value = 0
    dut.prog_mem_ready.value = 0
    dut.prog_mem_data.value = 0
    dut.data_mem_ready.value = 0
    dut.data_mem_rdata.value = 0
    dut.reset.value = 1

    Clock(dut.clk, 10, unit="ns").start()
    await ClockCycles(dut.clk, 2)                 # reset clears every flip-flop

    cocotb.start_soon(program_memory(dut, program))
    cocotb.start_soon(data_memory(dut, data))

    for block in range(blocks):
        ticks = await run_block(dut, block)
        dut._log.info(f"block {block} done in {ticks} ticks")

    got = data[BASE_C:BASE_C + threads]
    dut._log.info(f"C = {got}")
    changed = {a: (before[a], data[a]) for a in range(256) if before[a] != data[a]}
    dut._log.info(f"written: {changed}")
    assert got == expected, f"C = {got}, expected {expected}"