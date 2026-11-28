# RTL interface and numerical formats

`bms_estimator` samples inputs on the rising edge of `clk`. Reset is synchronous and active high. Configure the estimator before sending measurements. Hold a request stable until valid and ready are both high at a rising edge. The consumer accepts each result while `output_valid` is asserted.

| Signal | Format and behavior |
| --- | --- |
| `config_valid/config_ready` | Initialize after all previously accepted samples retire. Configuration takes priority over new samples. |
| `initial_soc` | Signed 18-bit Q16, where 65,536 means full. |
| `capacity_select` | 0 and 3 select 2,900 mAh, 1 selects 2,755 mAh, and 2 selects 3,045 mAh. Configuration starts a new current history. |
| `sample_valid/sample_ready` | Handshake for one native measurement. |
| `voltage` | Unsigned 16-bit code, 0.1 mV per LSB, 0 through 55,000. |
| `current` | Signed 16-bit mA, −32,000 through +32,000. Positive current discharges. |
| `temperature` | Signed 15-bit centi-degrees Celsius, −4,000 through +10,000. |
| `delta_us` | Unsigned 24-bit microseconds since the prior accepted measurement. The first sample has no integration interval. |
| `infer` | Request correction using this sample's inputs and CC result. |
| `baseline_soc/output_soc` | Unsigned 17-bit UQ1.16, from 0 through 65,536. Both are the baseline on bypass. |
| `residual` | Signed Q24 fraction, zero on bypass. |
| `output_inferred` | The result used the MLP. |
| `cc_overflow` | Sticky internal saturation flag, cleared by reset or reconfiguration. |

The pipeline accepts back-to-back bypass samples and produces each valid result four cycles after acceptance. An accepted inference captures its sensor features and holds later requests until the corrected result, at 12 cycles in the parallel estimator or 125 cycles in the shared estimator. Reset cancels in-flight work and invalidates the configuration.

## Coulomb counter

For each accepted interval, `A = -(Iprev + Inew) × delta_us` and `D = 7,200,000,000 × capacity_mAh`. The exact increment is `A/D`. The RTL uses the signed area in 41 bits and the reciprocal `R = round(2^65/D)`. It adds `2^24` to the product and shifts right arithmetically by 25 to obtain a Q40 increment, rounding a tie toward positive infinity. The largest legal area magnitude is 1,073,741,760,000. The error bound per update before internal saturation is `|A| / 2^66 + 2^-41` SOC fraction.

The state saturates at the signed 48-bit Q40 limits. The displayed baseline rounds to Q16 with ties to even and clips to [0, 65,536]. For example, from full charge, two 2,900 mA samples one second apart at 2,900 mAh decrement the exact SOC by 1/3600 and produce baseline code 65,518.

## Inference datapaths

The first layer sums four signed input-code products and a Q24 bias per neuron, then applies ReLU. It uses 31-bit products and a 32-bit reduction. Eight output products and the shifted bias accumulate in a 51-bit Q48 value. An arithmetic shift by 24 floors it to the Q24 residual. The fuse adds `soc_cc << 8` and the residual in Q24, floors to Q16 and clips the result. The correction is applied only to the reported result. [Reference bounds](../data/reference_results.json)

The parallel core captures features, computes the 32 first-layer products, reduces and activates them, then computes and reduces eight output-layer products. The shared core executes **IDLE → LOAD → MULTIPLY → ACCUMULATE**, repeating the arithmetic states for each term. After the 32nd term it switches to the output weights. The same Q24 residual reaches the same output fuse in both cores.

## EDGE demonstrator

The XC7S15 wrapper uses the documented 50 MHz oscillator at H11, the top push button at J13 for reset, and D2–D5 for status. With J4 in the vendor's E position, D2 indicates reset release, D3 toggles at each result, D4 latches failure, and D5 latches success. The demo checks eight ROM samples against their baseline, result, and residual. [EDGE pin assignments](../constraints/edge_spartan7.xdc) · [Vendor board manual](https://allaboutfpga.com/edge-spartan-7-fpga-development-board-user-manual/)
