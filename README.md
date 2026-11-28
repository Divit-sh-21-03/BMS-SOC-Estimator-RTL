# Hybrid BMS State-of-Charge Estimator

A single-cell FPGA prototype that estimates state of charge (SOC) by integrating measured current and optionally applying a trained neural-network correction. Two bit-exact Verilog implementations compare a parallel inference pipeline with a shared multiply-accumulate (MAC) lane.

```mermaid
flowchart LR
    A["Voltage, current, temperature, elapsed time"] --> B["Trapezoidal Coulomb counter"]
    A --> C["Sensor snapshot"]
    B --> D["Clipped baseline SOC"]
    C --> E["TinyMLP residual"]
    D --> E
    E --> F["Add, floor and clip"]
    D --> F
    D --> G["Ordered output"]
    F --> G
```

## Model and RTL

The [training notebook](training/ADI_BMS_SOC_Hybrid_Training.ipynb) trains Ridge and a 4→8→1 ReLU TinyMLP on Panasonic 18650PF drive data. It splits recorded profiles into 29 training, five validation, and ten evaluation runs. Validation selects the TinyMLP with a clean-sample weight of 6 and a residual gain of 0.75 from 72 configurations. The exported integer coefficients fold in the input scaler and output gain.

The Coulomb counter integrates signed current using the elapsed time of each accepted sample and stores SOC in signed Q40. The MLP adds a signed Q24 residual to the clipped UQ1.16 baseline. A requested inference holds later samples until its result retires. The parallel implementation pipelines the 40 products; the shared implementation reuses one arithmetic lane over three FSM steps per product. Both use the same coefficients and rounding rules. [RTL interface and fixed-point formats](docs/RTL_INTERFACE.md)

## Verification

The Python integer and rational reference checks the exported model, bounds arithmetic, and generates deterministic fixtures. Icarus and Vivado XSim both checked each architecture against 512 MLP vectors exported from the Panasonic-based Colab evaluation, 554 generated MLP test vectors, 10,073 generated hybrid test samples, and 2,048 consecutive recorded LA92 samples with zero mismatches. The 50 MHz EDGE board demo also passed a routed functional XSim test on startup and after reset. [Verification results](reports/VERIFICATION.md)

## FPGA comparison

Post-route results from Vivado 2023.2 on XC7S15-1FTGB196C, at the same 100 MHz internal clock constraint.

| Metric | Parallel | Shared MAC |
| --- | ---: | ---: |
| LUTs | 4,202 | 510 |
| Flip-flops | 2,288 | 380 |
| DSP48s | 18 | 8 |
| BRAM36 tiles | 0 | 0 |
| Setup / hold slack | +0.478 / +0.127 ns | +1.613 / +0.133 ns |
| Standalone MLP latency / initiation interval | 7 / 1 cycles | 120 / 121 cycles |
| Hybrid inference latency / initiation interval | 12 / 13 cycles | 125 / 126 cycles |

The shared MAC uses 87.86% fewer LUTs and takes 1.25 µs per hybrid inference at 100 MHz. Both cores pass internal timing. The 50 MHz board wrapper routed with +9.488 ns setup slack and +0.037 ns hold slack and produced a bitstream. [Benchmark breakdown and timing scope](reports/BENCHMARK_SUMMARY.md)

## Reproduce

From the repository root in PowerShell, use Python 3.8 or later and put Icarus Verilog on PATH. Checked-in fixtures allow simulation without running the training notebook or downloading the dataset.

```powershell
python scripts/prepare.py
& ./scripts/run_sim.ps1 -Engine Icarus
```

For Vivado 2023.2, pass your installation path through `-VivadoBin` or `-Vivado` when it differs from the scripts' defaults.

```powershell
& ./scripts/run_sim.ps1 -Engine XSim
& ./scripts/run_vivado.ps1 -Architecture parallel -ClockNs 10 -Stage route
& ./scripts/run_vivado.ps1 -Architecture serial -ClockNs 10 -Stage route
& ./scripts/run_vivado.ps1 -Architecture board -ClockNs 20 -Stage bit
& ./scripts/run_board_netlist.ps1
python scripts/collect_benchmarks.py
```

Generated files and fresh logs go under `build/`, and the collector writes fresh CSV and JSON to `build/reports/`. Add `-Scope io_model` to the core Vivado commands to repeat the boundary-delay trial. To create the GUI project, source `scripts/create_gui_project.tcl` in Vivado. Then open the generated project and choose **Run Behavioral Simulation** and **Run All**.

The notebook documents training and export. Native LA92 fixture regeneration additionally uses NumPy and SciPy. The [fixture provenance](data/native_reference.json) records the exact MATLAB download URL and hash. Pass the downloaded file to `python scripts/prepare_native.py <la92.mat>`.

Project-owned software is MIT-licensed. [Dataset, model, and board attribution](ATTRIBUTION.md)

The commit history organizes an existing project into eight import commits. The November timestamps are import labels.
