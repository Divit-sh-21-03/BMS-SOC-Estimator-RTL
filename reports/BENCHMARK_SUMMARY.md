# Benchmark summary

Vivado 2023.2 build 4029153, Windows, XC7S15-1FTGB196C. The parallel and shared core runs used the same `bms_estimator` top, V2 coefficients, arithmetic, and 10 ns clock constraint. The out-of-context internal run modeled the upstream BUFGCTRL_X0Y0 site observed in the routed board wrapper.

| Architecture | Stage | LUTs | FFs | DSP48s | BRAM36 | Setup WNS | Hold WHS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Parallel | Synthesis | 4,833 | 2,334 | 18 | 0 | +0.525 ns | +0.275 ns |
| Shared | Synthesis | 544 | 380 | 8 | 0 | +1.213 ns | +0.201 ns |
| Parallel | Route | 4,202 | 2,288 | 18 | 0 | +0.478 ns | +0.127 ns |
| Shared | Route | 510 | 380 | 8 | 0 | +1.613 ns | +0.133 ns |
| 50 MHz EDGE wrapper | Synthesis | 600 | 363 | 8 | 0 | +11.338 ns | +0.007 ns |
| 50 MHz EDGE wrapper | Route | 562 | 363 | 8 | 0 | +9.488 ns | +0.037 ns |

Setup TNS and total hold slack were zero in every row. Both core implementations met the 100 MHz internal timing constraint. The earlier 100 MHz boundary-delay runs missed hold by 0.302 ns in both versions. Parallel setup WNS was +0.484 ns and shared setup WNS was +1.038 ns for those runs. The boundary ports had no assigned partition pins. [Vivado reports](VIVADO_REPORTS.md) · [CSV](benchmarks.csv) · [JSON](benchmarks.json)

| Operation | Parallel latency / interval | Shared latency / interval |
| --- | --- | --- |
| Standalone MLP | 7 / 1 cycles | 120 / 121 cycles |
| Hybrid inference | 12 / 13 cycles | 125 / 126 cycles |
| CC-only bypass | 4 / 1 cycles | 4 / 1 cycles |

At 100 MHz, the shared hybrid latency is 1,250 ns and the minimum consecutive-inference interval is 1,260 ns. The 50 MHz wrapper doubles those time intervals. Computed throughput uses the minimum measured initiation interval. [Simulation results](VERIFICATION.md)

The EDGE wrapper routed with zero routing errors. Vivado generated a bitstream with zero DRC errors and six warnings. One warning covered unspecified configuration bank properties, and five concerned DSP input pipelining. The routed functional netlist passed XSim. Board testing remains pending.

## Notebook evaluation

SOC errors are percentage points. These are evaluation outputs for the supplied one-cell experiment with simulated offsets and a floating-point CC baseline before fixed-point inference.

| Test measurement | Coulomb counting | Fixed TinyMLP |
| --- | ---: | ---: |
| Corrupted RMSE | 3.100379 | 2.658052 |
| Clean MAE | 0.030097 | 0.468307 |
| Overall MAE | 2.577831 | 2.217186 |
| Worst absolute error | 5.893429 | 9.428924 |

V2 reused the prior evaluation drives. The fixed model lowered corrupted RMSE by 14.27% while increasing clean-condition MAE. The measured model quantization change was 0.001634 pp mean absolute and 0.008294 pp maximum. The TinyMLP reached its training iteration cap. [Fixed metrics](../data/test_fixed_metrics.csv) · [Validation](../data/validation_fixed_metrics.csv) · [Quantization](../data/fixed_point_metrics.csv)
