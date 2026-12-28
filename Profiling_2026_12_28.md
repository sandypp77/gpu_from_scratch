# 32-bit GPU: results, 2026-12-28

2 cores × 4 lanes · 32-bit data · 16-bit data addresses · 16-bit ISA + `LDP` · 1 program channel, 8 data channels · Icarus 12.0 + cocotb 2.1.0 · 10 ns per tick

## 1. Simulation and testing

| Test | Threads | Blocks | Waves | LATENCY | Ticks | Result | C |
|---|---|---|---|---|---|---|---|
| matadd | 1,000 | 250 | 125 | 10 | 44,135 | PASS | 71000 … 72998 |
| matadd | 10,000 | 2,500 | 1,250 | 10 | 441,260 | PASS | 71000 … 90998 |
| matmul 16×16 | 256 | 64 | 32 | 10 | 190,826 | PASS | 34179840 … 42620040 |

## 2. Profiling (LATENCY 10)

| Kernel | Ticks | Instructions per block | Fetches | Reads | Writes | Fetch time (fetches × 10) |
|---|---|---|---|---|---|---|
| matadd, 1,000 threads | 44,135 | 13 | 3,250 | 2,000 | 1,000 | 32,500 (74%) |
| matadd, 10,000 threads | 441,260 | 13 | 32,500 | 20,000 | 10,000 | 325,000 (74%) |
| matmul 16×16 | 190,826 | 223 | 14,272 | 8,192 | 256 | 142,720 (75%) |

## 3. EDA

### asap7 (period 16000 ps)

| Run | Worst slack | Shortest period (est.) | Clock (est.) | Area | Power | Slew violations |
|---|---|---|---|---|---|---|
| `base` | +4,950 ps | ~11,050 ps | ~90 MHz | 10,965 µm² | 1.08 mW | 376 |
| **`32bit_slew`** (`SLEW_MARGIN = 30`) | **+5,007 ps** | **~10,993 ps** | **~91 MHz** | **10,985 µm²** | **1.08 mW** | **36** |

### sky130hd (period 160 ns, to confirm in `constraint.sdc`)

| Run | Worst slack | Shortest period (est.) | Clock (est.) | Area | Power | Slew violations | Cap violations |
|---|---|---|---|---|---|---|---|
| `base` | +49.61 ns | ~110.4 ns | ~9 MHz | 760,867 µm² | 3.19 mW | 166 | 48 |

### matadd, 1,000 threads (1,000 ops, 44,135 ticks)

| | Period | Latency | Throughput | Energy | Energy / op | EDP | Energy / tick |
|---|---|---|---|---|---|---|---|
| asap7, as run | 16 ns | 706 µs | 1.42 MOPS | 763 nJ | 763 pJ | 5.4e-10 J·s | ~17.3 pJ |
| asap7, shortest period (est.) | 10.99 ns | 485 µs | 2.06 MOPS | 763 nJ | 763 pJ | 3.7e-10 J·s | ~17.3 pJ |
| sky130hd, as run | 160 ns | 7,062 µs | 0.142 MOPS | 22,534 nJ | 22,534 pJ | 1.6e-07 J·s | ~511 pJ |
| sky130hd, shortest period (est.) | 110.4 ns | 4,872 µs | 0.205 MOPS | 22,534 nJ | 22,534 pJ | 1.1e-07 J·s | ~511 pJ |

*Power uses the tool's guessed activity. Energy at the shortest period assumes the same energy per tick.*

### sky130hd vs asap7

| | sky130hd | asap7 | Ratio |
|---|---|---|---|
| Clock (est.) | ~9 MHz | ~91 MHz | ~10× |
| Area | 760,867 µm² | 10,985 µm² | ~69× smaller |
| matadd energy | 22,534 nJ | 763 nJ | ~30× less |

### 8-bit baseline vs 32-bit

| | asap7 8-bit | asap7 32-bit | Change | sky130hd 8-bit | sky130hd 32-bit | Change |
|---|---|---|---|---|---|---|
| Shortest period | 1,900 ps | ~10,993 ps | 5.8× longer | ~17.5 ns | ~110.4 ns | 6.3× longer |
| Area | 1,770 µm² | 10,985 µm² | 6.2× | 118,738 µm² | 760,867 µm² | 6.4× |
| Energy / tick | 4.7 pJ | ~17.3 pJ | 3.7× | 139 pJ | ~511 pJ | 3.7× |
| Largest value | 255 | 4,294,967,295 | | | | |
| Largest matadd | 84 elements | 21,845 elements | 260× | | | |

*The 8-bit baseline had 4 data channels and no `LDP`; the 32-bit GPU has 8 and `LDP`.*

### Checks

| | RTL sim | Setup | Hold | Fanout | Slew | Capacitance |
|---|---|---|---|---|---|---|
| asap7 `32bit_slew` | PASS | 0 | 0 | 0 | 36 (worst 360 / 320 ps) | 0 |
| sky130hd `base` | PASS | 0 | 0 | 0 | 166 (worst 2.17 / 1.50 ns) | 48 (worst 0.21 / 0.14) |

DRC and LVS: not recorded yet.

## 4. Conclusion

- All tests pass with 32-bit values, up to 10,000 elements and address 29,999.
- 32-bit "before" result, asap7: ~10,993 ps (~91 MHz), 10,985 µm², 1.08 mW, 763 pJ/op.
- Against 8-bit: about 6× the area, 6× slower and 3.7× the energy per tick, on both platforms.
- Instruction fetches take 74–75% of the run time at LATENCY 10.
- Power is dominated by flip-flops plus the clock (97%).
- Still open: 36 slew violations on asap7, 166 slew and 48 capacitance on sky130hd.