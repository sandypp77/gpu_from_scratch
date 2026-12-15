# GPU baseline: results, 2026-12-15

2 cores × 4 lanes · 8-bit data · 16-bit ISA · 1 program channel, 4 data channels · Icarus 12.0 + cocotb 2.1.0 · 10 ns per tick

## 1. Simulation and testing

| Test | Threads | Blocks | Waves | LATENCY | Ticks | Result | C |
|---|---|---|---|---|---|---|---|
| matadd | 4 | 1 | 1 | 2 | 159 | PASS | 6, 8, 10, 12 |
| matadd | 16 | 4 | 2 | 2 | 322 | PASS | 2, 4, …, 32 |
| matadd | 16 | 4 | 2 | 10 | 716 | PASS | 2, 4, …, 32 |
| matmul 2×2 | 4 | 1 | 1 | 2 | 475 | PASS | 19, 22, 43, 50 |
| matmul 2×2 | 4 | 1 | 1 | 10 | 843 | PASS | 19, 22, 43, 50 |

### Waveform (matadd, 16 threads)

| Time | core_start | core_block_id (core 1, core 0) |
|---|---|---|
| 0 – ~3.5 µs | 11 | 01, 00 |
| ~3.5 µs | changes | 01+ |
| ~3.6 – 7.1 µs | 11 | 03, 02 |
| ~7.1 µs | 10 | — |

## 2. Profiling (LATENCY 2 → 10)

| Kernel | Ticks | Extra ticks | Memory waits in series (extra ÷ 8) | Fetches | Data accesses |
|---|---|---|---|---|---|
| matadd, 16 threads | 322 → 716 | 394 | ~49 | — | — |
| matmul 2×2 | 475 → 843 | 368 | 46 | 41 | 5 |

## 3. EDA

### sky130hd

| Period | Worst slack | f_max | Area | Power | matadd energy |
|---|---|---|---|---|---|
| 20 ns | +2.54 ns | ~57 MHz | 118,738 µm² | 6.94 mW | ~22 nJ |

### asap7: f_max search

| Period | Worst slack | Slowest path | Clock | Power |
|---|---|---|---|---|
| 20000 ps | +18046 ps | ~1954 ps | 50 MHz | 0.23 mW |
| 2500 ps | +512 ps | ~1988 ps | 400 MHz | 1.91 mW |
| 2000 ps | +102 ps | ~1898 ps | 500 MHz | 2.35 mW |
| **1900 ps** | **+36 ps** | **~1864 ps** | **~526 MHz** | **2.48 mW** |

### asap7 baseline (1900 ps, matadd 4 threads)

| ops | cycles | period | power | area |
|---|---|---|---|---|
| 4 | 159 | 1.9 ns | 2.48 mW | 1,770 µm² |

| Latency | Throughput | Energy | Energy / op | TOPS/W | GOPS/mm² | EDP | Energy / tick |
|---|---|---|---|---|---|---|---|
| 302 ns | 0.0132 GOPS | 0.748 nJ | 187 pJ | 0.0053 | 7.5 | 2.26e-16 J·s | ~4.7 pJ |

### sky130hd vs asap7

| | sky130hd | asap7 | Ratio |
|---|---|---|---|
| f_max | ~57 MHz | ~526 MHz | ~9× |
| Area | 118,738 µm² | 1,770 µm² | ~67× smaller |
| matadd energy | ~22 nJ | ~0.75 nJ | ~29× less |

### Checks

| RTL sim | LEC | STA |
|---|---|---|
| PASS | passed (in flow) | slack ≥ 0, TNS = 0 |

## 4. Conclusion

- All tests pass: both cores, 2 waves, branches and loops, and LATENCY 2 and 10.
- Baseline (`asap7-baseline`): 1900 ps (~526 MHz), 1,770 µm², 2.48 mW, 159 ticks, 187 pJ/op.
- Memory waits dominate the run time: 41 of matmul's 46 waits are instruction fetches.
- Power is dominated by flip-flops plus the clock (97%).