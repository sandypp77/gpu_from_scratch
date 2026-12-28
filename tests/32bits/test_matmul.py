import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, FallingEdge, ClockCycles
from pathlib import Path

PROG_CHANNELS = 1
DATA_CHANNELS = 8
LATENCY = 10                     # ticks memory takes to answer (try 1 and 10 too)

KERNEL = Path(__file__).parent.parent.parent / "kernels" / "32bits" / "matmul_16.hex"   # the kernel folder

def load_hex(path, size=65536):
    words = [int(w, 16) for w in path.read_text().split()]
    return words + [0] * (size - len(words))


def field(value, k, width):
    """Cut channel k's field out of a packed vector (channel 0 = lowest bits)."""
    return (value >> (k * width)) & ((1 << width) - 1)

async def program_memory(dut, program):
    """Plays program memory: PROG_CHANNELS channels, 16-bit words, read only."""
    wait = [0] * PROG_CHANNELS
    while True:
        await FallingEdge(dut.clk)
        rv    = int(dut.prog_mem_read_valid.value)
        addrs = int(dut.prog_mem_addr.value)

        ready, rdata = 0, 0
        for k in range(PROG_CHANNELS):
            wait[k] = wait[k] + 1 if field(rv, k, 1) else 0
            if wait[k] >= LATENCY:
                rdata |= program[field(addrs, k, 8)] << (k * 16)
                ready |= 1 << k

        dut.prog_mem_ready.value = ready
        dut.prog_mem_rdata.value = rdata


async def data_memory(dut, data):
    """Plays data memory: DATA_CHANNELS channels, 32-bit values, read and write."""
    wait = [0] * DATA_CHANNELS
    while True:
        await FallingEdge(dut.clk)
        rv    = int(dut.data_mem_read_valid.value)
        wv    = int(dut.data_mem_write_valid.value)
        addrs = int(dut.data_mem_addr.value)
        wdata = int(dut.data_mem_wdata.value)

        ready, rdata = 0, 0
        for k in range(DATA_CHANNELS):
            asking = field(rv, k, 1) or field(wv, k, 1)
            wait[k] = wait[k] + 1 if asking else 0
            if wait[k] >= LATENCY:
                addr = field(addrs, k, 16)
                if field(wv, k, 1):
                    data[addr] = field(wdata, k, 32)       # STR: store
                else:
                    rdata |= data[addr] << (k * 32)        # LDR: answer
                ready |= 1 << k

        dut.data_mem_ready.value = ready
        dut.data_mem_rdata.value = rdata

@cocotb.test()
async def test_matmul(dut):
    program = load_hex(KERNEL / "program.hex")
    data    = load_hex(KERNEL / "data_in.hex")
    before  = list(data)
    threads = int((KERNEL / "threads.txt").read_text().split()[0])
    params = [int(v) for v in (KERNEL / "params.txt").read_text().split()]
    BASE_A, BASE_B, BASE_C, SIDE = params

    # the right answer, worked out before the GPU can touch the data
    A = data[BASE_A:BASE_A + SIDE * SIDE]
    B = data[BASE_B:BASE_B + SIDE * SIDE]
    expected = []
    for i in range(threads):
        row, col = i // SIDE, i % SIDE
        s = sum(A[row * SIDE + k] * B[k * SIDE + col] for k in range(SIDE))
        expected.append(s & 0xFFFFFFFF)

    # every input gets a known value before the first tick (no X)
    dut.reset.value = 1
    dut.start.value = 0
    dut.dcr_we.value = 0
    dut.dcr_data.value = 0
    dut.dcr_addr.value = 0
    dut.prog_mem_ready.value = 0
    dut.prog_mem_rdata.value = 0
    dut.data_mem_ready.value = 0
    dut.data_mem_rdata.value = 0

    Clock(dut.clk, 10, unit="ns").start()
    await ClockCycles(dut.clk, 2)                 # reset clears every flip-flop
    dut.reset.value = 0

    cocotb.start_soon(program_memory(dut, program))
    cocotb.start_soon(data_memory(dut, data))

    # ---- the host ----
    # 1. thread count, then the params, into the DCR
    dut.dcr_addr.value = 0
    dut.dcr_data.value = threads
    dut.dcr_we.value = 1
    await RisingEdge(dut.clk)
    for k, value in enumerate(params):
        dut.dcr_addr.value = k + 1
        dut.dcr_data.value = value
        await RisingEdge(dut.clk)
    dut.dcr_we.value = 0

    # 2. launch, then wait for done
    dut.start.value = 1
    for tick in range(1_000_000):
        await RisingEdge(dut.clk)
        if int(dut.gpu_done.value):
            break
    else:
        raise AssertionError(
            f"kernel stuck: dispatcher state={int(dut.u_dispatcher.state.value)} "
            f"blocks_done={int(dut.u_dispatcher.blocks_done.value)}"
        )
    dut._log.info(f"kernel ({threads} threads) done in {tick} ticks")

    changed = {a: (before[a], data[a]) for a in range(65536) if before[a] != data[a]}
    dut._log.info(f"written: {len(changed)} boxes")

    got = data[BASE_C:BASE_C + threads]
    assert got == expected, f"C = {got}, expected {expected}"