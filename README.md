# GPU from Scratch

A small GPU written in SystemVerilog: 2 cores, 4 warps per core, an instruction cache and a pipelined scheduler. It runs its own kernels in simulation and goes through a full RTL-to-GDS flow with OpenROAD.

**16×16 matrix multiply: 190,826 → 18,478 cycles. 10.3× faster with the same 4 ALUs per core, for 2.4× the area.**

I started learning chip design in November 2026, and this is my first GPU. Feedback is very welcome.

## Results

Cycles in simulation, with a fixed memory latency of 10 cycles. Every version is compared with my own first 32-bit version.

| Version | matadd, 1,000 elements | matmul 16×16 |
|---|---|---|
| First 32-bit GPU | 44,135 | 190,826 |
| + instruction cache | 19,715 | 77,457 |
| + 4 warps per core | 12,765 | 52,280 |
| + overlapped fetch and start | 9,389 | 36,972 |
| **+ 2-cycle fetch** | **6,339 (7.0×)** | **18,478 (10.3×)** |

After place and route on ASAP7, a 7 nm **predictive** PDK:

| | First 32-bit GPU | Cache + 4 warps | + pipelining |
|---|---|---|---|
| Area | 10,985 µm² | 26,044 µm² | 26,233 µm² |
| Estimated max clock | ~91 MHz | ~71 MHz | ~72 MHz |
| Estimated energy, matmul 16×16 | 3,297 nJ | 3,480 nJ | 1,520 nJ |

Pipelining made matmul 2.8× faster than the warp version and added only 0.7% area.

Power comes from the tool's default switching activity, so the energy numbers are estimates. Full reports: [`results/`](results/).

### Where it started: the 8-bit version

The first version used 8-bit data and addresses, 4 data channels, and had no cache and no warps. It was too small to run the tests above, so it was tested with 16 threads and a 2×2 matmul.

| | 8-bit GPU | First 32-bit GPU | Now |
|---|---|---|---|
| Largest value | 255 | 4,294,967,295 | 4,294,967,295 |
| Largest matadd | 84 elements | 21,845 elements | 21,845 elements |
| Area, ASAP7 | 1,770 µm² | 10,985 µm² | 26,233 µm² |
| Estimated max clock, ASAP7 | ~526 MHz | ~91 MHz | ~72 MHz |
| Area, SKY130 | 118,738 µm² | 760,867 µm² | not run |
| Estimated max clock, SKY130 | ~57 MHz | ~9 MHz | not run |

| 8-bit test, memory latency 10 | Cycles |
|---|---|
| matadd, 16 threads | 716 |
| matmul 2×2 | 843 |

Going to 32 bits made the clock much slower, mostly because `DIV` still has to finish in a single cycle. A multi-cycle divider is on the list.

## Architecture

```
                 ┌────────────── GPU ──────────────┐
 thread count ──►│ DCR ──► dispatcher              │
 parameters      │          │ blocks of 16 threads │
                 │    ┌─────┴─────┐                │
                 │  core 0      core 1             │
                 │    │  └─ icache │  └─ icache ───┼──► program memory (1 channel)
                 │    └─────┬─────┘                │
                 │   memory controller ────────────┼──► data memory (8 channels)
                 └─────────────────────────────────┘

 one core:  scheduler ─► fetcher ─► decoder ─► 4 warps ─► 4 shared ALUs
                                               each warp: PC, state, 4 register files, 4 LSUs
```

| | |
|---|---|
| Cores | 2 |
| Warps per core | 4 |
| Threads per warp | 4 |
| Data width | 32 bits |
| Data address | 16 bits |
| Instruction width | 16 bits |
| Instruction cache | direct-mapped, 32 lines per core |

### How the scheduler works

Each instruction goes through two halves:

| Half | Steps |
|---|---|
| Prepare (frontend) | fetch, decode, start |
| Run (backend) | wait for memory, execute, update |

While one warp is starting or running, the scheduler already fetches for the next ready warp. On a cache hit, a new warp can start every 2 cycles:

```
cycle     1      2      3      4      5      6      7      8      9      10
warp 0    fetch  fetch  start  wait   exec   update
warp 1                  fetch  fetch  start  wait   exec   update
warp 2                                fetch  fetch  start  wait   exec   update
```

The 4 ALUs are shared. They always belong to the warp that is in its update step.

## Instruction set

| Opcode | Instruction | What it does |
|---|---|---|
| 0 | `NOP` | nothing |
| 1 | `BR` | jump if the N/Z/P condition matches |
| 2 | `CMP` | compare two registers and set N/Z/P |
| 3–6 | `ADD` `SUB` `MUL` `DIV` | 32-bit unsigned math |
| 7 | `LDR` | load from data memory |
| 8 | `STR` | store to data memory |
| 9 | `CONST` | load an 8-bit constant |
| A | `LDP` | load a kernel parameter |
| F | `RET` | end of the kernel |

Each thread has 16 registers. `R13` is the block ID, `R14` the number of threads per block and `R15` the thread's number inside its block.

## Run it

Tested with Icarus Verilog 12.0, cocotb 2.1.0 and Verilator 5.032 on Ubuntu.

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install cocotb==2.1.0

cd tests
make clean && make COCOTB_TOPLEVEL=gpu COCOTB_TEST_MODULES=32bits.test_matadd
make clean && make COCOTB_TOPLEVEL=gpu COCOTB_TEST_MODULES=32bits.test_matmul
```

Both tests compare the data memory with the expected result and print the number of cycles.

## Project layout

| Folder | Content |
|---|---|
| `gpu/` | the SystemVerilog design |
| `kernels/` | kernels in assembly, and their hex files |
| `tools/` | the assembler |
| `tests/` | cocotb tests |
| `results/` | performance and chip reports |

## Known limits

- **Threads in one warp can't take different branches yet.** Only thread 0 decides.
- The thread count is rounded up to a multiple of 16, so extra threads can write past the end of the result.
- `DIV` runs in a single cycle, which limits the clock.
- The ASAP7 layout meets setup and hold, but still has 357 max-slew violations. DRC results aren't recorded yet.
- Memory is modeled with a fixed latency. There is no data cache.
- Simulated and laid out only. This chip has not been manufactured.

## Next

- Shared memory and barriers
- Branch divergence
- Multi-cycle divider

## Credits

Inspired by [tiny-gpu](https://github.com/adam-maj/tiny-gpu) by Adam Majmudar, whose project showed me where to start. Built with Yosys, OpenROAD, OpenSTA, KLayout, Icarus Verilog, Verilator and cocotb.