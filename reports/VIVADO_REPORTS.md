# Vivado reports

Selected excerpts from the December 22, 2026 Vivado 2023.2 runs. Host headers and machine paths are omitted. Report cells and timestamps come from the original runs.

## xc7s15ftgb196-1-board-20ns-Default

```text
synth_utilization.rpt and synth_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:15:38 2026
| Design       : edge_bms_demo
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Synthesized
| Slice LUTs*                |  600 |     0 |          0 |      8000 |  7.50 |
| Slice Registers            |  363 |     0 |          0 |     16000 |  2.27 |
| DSPs           |    8 |     0 |          0 |        20 | 40.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
     11.338        0.000                      0                 1486        0.007        0.000                      0                 1486        8.750        0.000                       0                   411

route_utilization.rpt and route_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:16:34 2026
| Design       : edge_bms_demo
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Routed
| Slice LUTs                 |  562 |     0 |          0 |      8000 |  7.03 |
| Slice Registers            |  363 |     0 |          0 |     16000 |  2.27 |
| DSPs           |    8 |     0 |          0 |        20 | 40.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      9.488        0.000                      0                 1486        0.037        0.000                      0                 1486        8.750        0.000                       0                   411

       # of nets with routing errors.......... :           0 :
| CFGBVS-1 | Warning  | Missing CFGBVS and CONFIG_VOLTAGE Design Properties | 1          |
| DPIP-1   | Warning  | Input pipelining                                    | 5          |
INFO: [Vivado 12-3199] DRC finished with 0 Errors, 6 Warnings
write_bitstream completed successfully
Bitstream SHA-256  4df2f8f8eaeec65dc79a601e55796faa54c6a0b7ac13302cdb045fffa29aa170
```

## xc7s15ftgb196-1-parallel-10ns-Default

```text
synth_utilization.rpt and synth_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:16:05 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Synthesized
| Slice LUTs*             | 4833 |     0 |          0 |      8000 | 60.41 |
| Slice Registers         | 2334 |     0 |          0 |     16000 | 14.59 |
| DSPs           |   18 |     0 |          0 |        20 | 90.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      0.651        0.000                      0                 5738       -0.106      -15.266                    243                 5738        4.500        0.000                       0                  2345

route_utilization.rpt and route_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:17:47 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Routed
| Slice LUTs              | 4200 |     0 |          0 |      8000 | 52.50 |
| Slice Registers         | 2288 |     0 |          0 |     16000 | 14.30 |
| DSPs           |   18 |     0 |          0 |        20 | 90.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      0.484        0.000                      0                 5683       -0.302      -17.683                    236                 5683        4.500        0.000                       0                  2299

       # of nets with routing errors.......... :           0 :
```

## xc7s15ftgb196-1-parallel-10ns-Default-internal

```text
synth_utilization.rpt and synth_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:20:31 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Synthesized
| Slice LUTs*             | 4833 |     0 |          0 |      8000 | 60.41 |
| Slice Registers         | 2334 |     0 |          0 |     16000 | 14.59 |
| DSPs           |   18 |     0 |          0 |        20 | 90.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      0.525        0.000                      0                 5405        0.275        0.000                      0                 5405        4.500        0.000                       0                  2345

route_utilization.rpt and route_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:22:12 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Routed
| Slice LUTs              | 4202 |     0 |          0 |      8000 | 52.53 |
| Slice Registers         | 2288 |     0 |          0 |     16000 | 14.30 |
| DSPs           |   18 |     0 |          0 |        20 | 90.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      0.478        0.000                      0                 5350        0.127        0.000                      0                 5350        4.500        0.000                       0                  2299

       # of nets with routing errors.......... :           0 :
```

## xc7s15ftgb196-1-serial-10ns-Default

```text
synth_utilization.rpt and synth_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:15:35 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Synthesized
| Slice LUTs*                |  544 |     0 |          0 |      8000 |  6.80 |
| Slice Registers            |  380 |     0 |          0 |     16000 |  2.38 |
| DSPs           |    8 |     0 |          0 |        20 | 40.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      1.057        0.000                      0                 1605       -0.106      -13.000                    188                 1605        3.750        0.000                       0                   427

route_utilization.rpt and route_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:16:33 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Routed
| Slice LUTs                 |  508 |     0 |          0 |      8000 |  6.35 |
| Slice Registers            |  380 |     0 |          0 |     16000 |  2.38 |
| DSPs           |    8 |     0 |          0 |        20 | 40.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      1.038        0.000                      0                 1605       -0.302      -14.126                    186                 1605        3.750        0.000                       0                   427

       # of nets with routing errors.......... :           0 :
```

## xc7s15ftgb196-1-serial-10ns-Default-internal

```text
synth_utilization.rpt and synth_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:20:03 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Synthesized
| Slice LUTs*                |  544 |     0 |          0 |      8000 |  6.80 |
| Slice Registers            |  380 |     0 |          0 |     16000 |  2.38 |
| DSPs           |    8 |     0 |          0 |        20 | 40.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      1.213        0.000                      0                 1318        0.201        0.000                      0                 1318        3.750        0.000                       0                   427

route_utilization.rpt and route_timing.rpt
| Tool Version : Vivado v.2023.2 (win64) Build 4029153 Fri Oct 13 20:14:34 MDT 2023
| Date         : Tue Dec 22 21:20:55 2026
| Design       : bms_estimator
| Device       : 7s15-ftgb196
| Speed File   : -1  PRODUCTION 1.23 2018-06-13
| Design State : Routed
| Slice LUTs                 |  510 |     0 |          0 |      8000 |  6.38 |
| Slice Registers            |  380 |     0 |          0 |     16000 |  2.38 |
| DSPs           |    8 |     0 |          0 |        20 | 40.00 |
| Block RAM Tile |    0 |     0 |          0 |        10 |  0.00 |
    WNS(ns)      TNS(ns)  TNS Failing Endpoints  TNS Total Endpoints      WHS(ns)      THS(ns)  THS Failing Endpoints  THS Total Endpoints     WPWS(ns)     TPWS(ns)  TPWS Failing Endpoints  TPWS Total Endpoints
    -------      -------  ---------------------  -------------------      -------      -------  ---------------------  -------------------     --------     --------  ----------------------  --------------------
      1.613        0.000                      0                 1318        0.133        0.000                      0                 1318        3.750        0.000                       0                   427

       # of nets with routing errors.......... :           0 :
```
