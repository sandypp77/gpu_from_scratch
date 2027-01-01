# 32-bit GPU + cache + 4 warps + pipelining: results, 2026-12-31

2 cores × 4 warps × 4 threads (16 threads per block, 4 ALUs per core) · 32-bit data · 16-bit data addresses · instruction cache per core (direct-mapped, 32 lines) · 1 program channel, 8 data channels · Icarus 12.0 + cocotb 2.1.0 · 10 ns per tick

| Version | What it is |
|---|---|
| Before | first 32-bit GPU, no cache, no warps (2026-12-28) |
| Warps | + instruction cache + 4 warps (2026-12-30) |
| **Pipeline** | + overlapped fetch and start, 2-tick fetch on a cache hit, ALU given to the warp in UPDATE |

## 1. Simulation and testing

| Test | Threads | Blocks | LATENCY | Ticks | Result |
|---|---|---|---|---|---|
| matadd | 1,000 | 63 | 10 | 6,339 | PASS |
| matadd | 10,000 | 625 | 10 | 61,054 | PASS |
| matmul 16×16 | 256 | 16 | 10 | 18,478 | PASS |

## 2. Profiling (ticks, LATENCY 10)

| Kernel | Before | + cache | + 4 warps | + overlap | + 2-tick fetch | Total |
|---|---|---|---|---|---|---|
| matadd, 1,000 threads | 44,135 | 19,715 | 12,765 | 9,389 | **6,339** | **6.96×** |
| matadd, 10,000 threads | 441,260 | not run | 123,479 | 90,036 | **61,054** | **7.23×** |
| matmul 16×16 | 190,826 | 77,457 | 52,280 | 36,972 | **18,478** | **10.33×** |

### Gain of each step

| Step | matadd 1,000 | matmul 16×16 |
|---|---|---|
| Instruction cache | 2.24× | 2.46× |
| 4 warps | 1.54× | 1.48× |
| Overlap | 1.36× | 1.41× |
| 2-tick fetch | 1.48× | 2.00× |

## 3. EDA: asap7 (period 16000 ps)

| | Before (`32bit_slew`) | Warps (`32bit_warps`) | Pipeline (`32bit_pipeline`) | Before → Pipeline |
|---|---|---|---|---|
| Worst slack | +5,007 ps | +1,830 ps | +2,194 ps | |
| Shortest period (est.) | ~10,993 ps | ~14,170 ps | ~13,806 ps | 1.26× longer |
| Clock (est.) | ~91 MHz | ~71 MHz | ~72 MHz | |
| Area | 10,985 µm² | 26,044 µm² | 26,233 µm² | 2.39× |
| Power | 1.08 mW | 4.16 mW | 5.14 mW | 4.76× |
| Energy per tick | ~17.3 pJ | ~66.6 pJ | ~82.2 pJ | 4.76× |

### Power by group

| | Flip-flops | Clock | Gates | Total |
|---|---|---|---|---|
| Warps | 1.96 mW (47%) | 2.08 mW (50%) | 0.12 mW (3%) | 4.16 mW |
| Pipeline | 1.96 mW (38%) | 2.08 mW (41%) | 1.10 mW (21%) | 5.14 mW |

### Speed and energy

| Kernel | | Latency at 16 ns | Latency at shortest period (est.) | Energy | EDP |
|---|---|---|---|---|---|
| matadd, 1,000 | Before | 706 µs | 485 µs | 763 nJ | 5.4e-10 J·s |
| | Warps | 204 µs | 181 µs | 850 nJ | 1.7e-10 J·s |
| | **Pipeline** | **101 µs** | **88 µs** | **521 nJ** | **5.3e-11 J·s** |
| matadd, 10,000 | Before | 7,060 µs | 4,851 µs | 7,625 nJ | 5.4e-08 J·s |
| | Warps | 1,976 µs | 1,750 µs | 8,219 nJ | 1.6e-08 J·s |
| | **Pipeline** | **977 µs** | **843 µs** | **5,021 nJ** | **4.9e-09 J·s** |
| matmul 16×16 | Before | 3,053 µs | 2,098 µs | 3,297 nJ | 1.0e-08 J·s |
| | Warps | 836 µs | 741 µs | 3,480 nJ | 2.9e-09 J·s |
| | **Pipeline** | **296 µs** | **255 µs** | **1,520 nJ** | **4.5e-10 J·s** |

*Power uses the tool's guessed activity. Energy is at the 16 ns period.*

### Checks

| | RTL sim | Setup | Hold | Fanout | Slew | Capacitance |
|---|---|---|---|---|---|---|
| asap7 `32bit_pipeline` | PASS | 0 | 0 | 0 | 357 | 0 |

DRC: not recorded yet. sky130hd: not run for this version.

## 4. Conclusion

- All tests pass with pipelining, up to 10,000 threads.
- Against the first 32-bit GPU at the same clock: matadd is 7.0× faster and matmul 10.3× faster, with the same 4 ALUs per core.
- The area is 2.4× larger, so the speed per area is 2.9× better for matadd and 4.3× better for matmul.
- Pipelining itself added only 0.7% area and did not slow the clock (~71 → ~72 MHz), while matadd got 2.0× and matmul 2.8× faster than with warps only.
- Energy per kernel is now lower than before: 32% less for matadd 1,000 and 54% less for matmul.
- With each version at its own shortest period, the gain is 5.5× for matadd 1,000 and 8.2× for matmul.
- Still open: 357 slew violations, matadd 1,000 runs 8 extra threads because 1,000 does not divide by 16, and threads in one warp cannot take different branches yet.