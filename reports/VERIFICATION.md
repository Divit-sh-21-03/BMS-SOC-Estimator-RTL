# Verification

On December 23, 2026 the publication tree passed the Icarus Verilog 12.0 and Vivado XSim 2023.2 regressions. The test counts, mismatch totals, and timing matched the December 22 regression. The output below uses the current test labels. The GUI project was rebuilt and its integrated XSim test also passed.

The Python generator and native exporter reproduced all ten generated artifacts byte-for-byte, and all twelve handoff files matched their original SHA-256 values. The Verilog token comparison confirmed that the cleanup changed only comments and whitespace. Synthesis and routing results are the archived December 22 runs. The board netlist test used a hash-verified copy of the routed checkpoint.

| Per architecture | Cases | Mismatches |
| --- | ---: | ---: |
| Colab-exported Panasonic MLP vectors | 512 | 0 |
| Generated MLP test inputs | 554 | 0 |
| Generated hybrid test inputs | 10,073 | 0 |
| Recorded Panasonic LA92 hybrid | 2,048 | 0 |

The same trained TinyMLP ran on the generated and Panasonic inputs. In the hybrid logs, `generated_ml` and `native_ml` count the inputs that triggered correction within their respective groups.

## tb_edge_demo_icarus

```text
BOARD expected_outputs=16 rom_passes=2
PASS tb_edge_demo
```

## tb_edge_demo_xsim

```text
BOARD expected_outputs=16 rom_passes=2
PASS tb_edge_demo
```

## tb_edge_netlist_xsim

```text
BOARD post_route_functional expected_outputs=16 rom_passes=2
PASS tb_edge_netlist
```

## tb_estimator_icarus

```text
HYBRID arch=0 generated=10073 generated_ml=181 native=2048 native_ml=207 configs=12 mismatch=0 max_output_difference=0 max_cc_state_difference=0 bypass_latency=4 bypass_ii=1 infer_latency=12 infer_ii=13 stalled=4569 cycles=19619
HYBRID arch=1 generated=10073 generated_ml=181 native=2048 native_ml=207 configs=12 mismatch=0 max_output_difference=0 max_cc_state_difference=0 bypass_latency=4 bypass_ii=1 infer_latency=125 infer_ii=126 stalled=48300 cycles=63802
PASS tb_estimator
```

## tb_estimator_xsim

```text
HYBRID arch=0 generated=10073 generated_ml=181 native=2048 native_ml=207 configs=12 mismatch=0 max_output_difference=0 max_cc_state_difference=0 bypass_latency=4 bypass_ii=1 infer_latency=12 infer_ii=13 stalled=4569 cycles=19619
HYBRID arch=1 generated=10073 generated_ml=181 native=2048 native_ml=207 configs=12 mismatch=0 max_output_difference=0 max_cc_state_difference=0 bypass_latency=4 bypass_ii=1 infer_latency=125 infer_ii=126 stalled=48300 cycles=63802
PASS tb_estimator
```

## tb_mlp_icarus

```text
ML arch=0 real=512 generated=554 mismatch=0 max_residual_difference=0 max_soc_difference=0 latency=7 ii=1 stalled=0 cycles=1269
ML arch=1 real=512 generated=554 mismatch=0 max_residual_difference=0 max_soc_difference=0 latency=120 ii=121 stalled=127515 cycles=129236
PASS tb_mlp
```

## tb_mlp_xsim

```text
ML arch=0 real=512 generated=554 mismatch=0 max_residual_difference=0 max_soc_difference=0 latency=7 ii=1 stalled=0 cycles=1269
ML arch=1 real=512 generated=554 mismatch=0 max_residual_difference=0 max_soc_difference=0 latency=120 ii=121 stalled=127515 cycles=129236
PASS tb_mlp
```

## Vivado GUI project

```text
HYBRID arch=0 generated=10073 generated_ml=181 native=2048 native_ml=207 configs=12 mismatch=0 max_output_difference=0 max_cc_state_difference=0 bypass_latency=4 bypass_ii=1 infer_latency=12 infer_ii=13 stalled=4569 cycles=19619
HYBRID arch=1 generated=10073 generated_ml=181 native=2048 native_ml=207 configs=12 mismatch=0 max_output_difference=0 max_cc_state_difference=0 bypass_latency=4 bypass_ii=1 infer_latency=125 infer_ii=126 stalled=48300 cycles=63802
PASS tb_estimator
```
