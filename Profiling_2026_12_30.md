# 32-bit GPU + instruction cache + 4 warps: results, 2026-12-30

2 cores × 4 warps × 4 threads (16 threads per block, 4 ALUs per core) · 32-bit data · 16-bit data addresses · instruction cache per core (direct-mapped, 32 lines) · 1 program channel, 8 data channels · Icarus 12.0 + cocotb 2.1.0 · 10 ns per tick

"Before" is the 32-bit GPU without cache and warps (2026-12-28).

## 1. Simulation and testing

| Test | Threads | Blocks | LATENCY | Ticks | Result |
|---|---|---|---|---|---|
| matadd | 1,000 | 63 | 10 | 12,765 | PASS |
| matadd | 10,000 | 625 | 10 | 123,479 | PASS |
| matmul 16×16 | 256 | 16 | 10 | 52,280 | PASS |

## 2. Profiling (LATENCY 10)

| Kernel | Before | + cache | + cache + 4 warps | Warps alone | Total |
|---|---|---|---|---|---|
| matadd, 1,000 threads | 44,135 | 19,715 | **12,765** | 1.54× | **3.46×** |
| matadd, 10,000 threads | 441,260 | not run | **123,479** | | **3.57×** |
| matmul 16×16 | 190,826 | 77,457 | **52,280** | 1.48× | **3.65×** |

| Kernel | Instructions per warp | Fetches by the warps | Fetches from program memory | Cache hits |
|---|---|---|---|---|
| matadd, 1,000 threads | 13 | 3,276 | 26 (13 × 2 cores) | 99.2% |
| matadd, 10,000 threads | 13 | 32,500 | 26 (13 × 2 cores) | 99.9% |
| matmul 16×16 | 223 | 14,272 | 56 (28 × 2 cores) | 99.6% |

## 3. EDA: asap7 (period 16000 ps)

| | Before (`32bit_slew`) | Cache + 4 warps (`32bit_warps`) | Change |
|---|---|---|---|
| Worst slack | +5,007 ps | +1,830 ps | |
| Shortest period (est.) | ~10,993 ps | ~14,170 ps | 1.29× longer |
| Clock (est.) | ~91 MHz | ~71 MHz | |
| Area | 10,985 µm² | 26,044 µm² | 2.37× |
| Power | 1.08 mW | 4.16 mW | 3.85× |
| Energy per tick | ~17.3 pJ | ~66.6 pJ | 3.85× |

### Power by group

| | Flip-flops | Clock | Gates | Total |
|---|---|---|---|---|
| Cache + 4 warps | 1.96 mW (47%) | 2.08 mW (50%) | 0.12 mW (3%) | 4.16 mW |

### Speed and energy

| Kernel | | Latency at 16 ns | Latency at shortest period (est.) | Energy | EDP |
|---|---|---|---|---|---|
| matadd, 1,000 | Before | 706 µs | 485 µs | 763 nJ | 5.4e-10 J·s |
| | **Cache + 4 warps** | **204 µs** | **181 µs** | **850 nJ** | **1.7e-10 J·s** |
| matadd, 10,000 | Before | 7,060 µs | 4,851 µs | 7,625 nJ | 5.4e-08 J·s |
| | **Cache + 4 warps** | **1,976 µs** | **1,750 µs** | **8,219 nJ** | **1.6e-08 J·s** |
| matmul 16×16 | Before | 3,053 µs | 2,098 µs | 3,297 nJ | 1.0e-08 J·s |
| | **Cache + 4 warps** | **836 µs** | **741 µs** | **3,480 nJ** | **2.9e-09 J·s** |

*Power uses the tool's guessed activity. Energy is at the 16 ns period.*

### Checks

| | RTL sim | Setup | Hold | Fanout | Slew | Capacitance |
|---|---|---|---|---|---|---|
| asap7 `32bit_warps` | PASS | 0 | 0 | 0 | 283 | 1 |

DRC: not recorded yet. sky130hd: not finished.

## 4. Conclusion

- All tests pass with the cache and 4 warps, up to 10,000 threads.
- At the same clock, matadd is 3.5× faster and matmul 3.7× faster, with the same 4 ALUs per core.
- The cost is 2.4× the area and 3.9× the power, so the speed per area is about 1.5× better.
- Energy per kernel is almost the same: +11% for matadd 1,000 and +6% for matmul. EDP is 3.1–3.5× better.
- The fastest possible clock dropped from ~91 to ~71 MHz. With each version at its own shortest period, the gain is 2.7× for matadd 1,000 and 2.8× for matmul.
- 97% of the power is flip-flops plus the clock.
- Still open: 283 slew and 1 capacitance violation, and matadd 1,000 runs 8 extra threads because 1,000 does not divide by 16.