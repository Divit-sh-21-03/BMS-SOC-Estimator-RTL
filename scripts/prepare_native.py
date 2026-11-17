"""Export 2048 consecutive measured LA92 samples at the onset of the drive."""
import argparse
import csv
import hashlib
import json
import math
from pathlib import Path

import numpy as np
from scipy.io import loadmat

from prepare import DATA, DOMAIN, ESTIMATOR_FIELDS, MAX_DT, estimator_rows, read_csv, require, write_memory

TRACE_ID = "la92_001"
SOURCE = ("https://raw.githubusercontent.com/fededc88/Panasonic-18650PF-Data/master/"
          "-10degC/Drive%20Cycles/06-07-17_08.39%20n10degC_LA92_Pan18650PF.mat")
DIGEST = "360f05f5919e5e1b4a83fe293df9e340eb1b1a3649e966aec64aebcbf10857e6"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mat", type=Path)
    args = parser.parse_args()
    require(hashlib.sha256(args.mat.read_bytes()).hexdigest() == DIGEST, "native source hash changed")
    audit, = (r for r in read_csv("dataset_audit.csv") if r["trace_id"] == TRACE_ID)
    measurement = loadmat(args.mat, simplify_cells=True)["meas"]
    columns = ["Time", "Voltage", "Current", "Battery_Temp_degC", "Ah"]
    data = np.column_stack([measurement[key].reshape(-1) for key in columns])
    data = data[np.isfinite(data).all(axis=1)]
    require(np.all(np.diff(data[:, 0]) >= 0), "native trace timestamp reset")
    data = data[np.r_[True, np.diff(data[:, 0]) > 0]]
    require(len(data) == int(audit["raw_points"]) and
            math.isclose(data[-1, 0] - data[0, 0], float(audit["duration_s"]), abs_tol=1e-8),
            "trace chronology differs from notebook audit")
    sample_count = 2048
    # The logger records its initial zero-current rest at 60-second intervals.
    # Start at the last rest sample; the omitted trapezoids contribute exactly zero.
    start = int(np.flatnonzero(data[:, 2])[0]) - 1
    require(start >= 0 and not np.any(data[:start + 1, 2]), "rest prefix is not all zero")
    t, v, i, temp, _ = data[start:start + sample_count].T
    t = t - data[0, 0]
    i = i * int(audit["current_sign_multiplier"])
    us = np.rint(t * 1e6).astype(np.int64)
    delta = np.diff(us, prepend=us[0])
    cadence = set(np.searchsorted(t, np.arange(math.ceil(t[0]), t[-1], 1.0)))
    cadence.add(0)  # Notebook selects the last rest sample for an earlier 1 s threshold.
    samples = []
    weights = json.loads((DATA / "rtl_model_weights.json").read_text(encoding="utf-8"))
    weights = weights["models"]["TinyMLP"]["fixed_candidate"]
    with (DATA / "native_la92_001.csv").open("w", encoding="ascii", newline="") as handle:
        writer = csv.writer(handle)
        writer.writerow(["time_us", "voltage_code", "current_code", "temperature_code", "delta_us", "infer"])
        for n in range(sample_count):
            code = (round(v[n] / .0001), round(i[n] / .001), round(temp[n] / .01))
            require(all(lo <= x <= hi for x, (lo, hi) in zip(code, DOMAIN)),
                    f"native feature outside legal domain at {n}")
            require(0 <= delta[n] <= MAX_DT, "native delta time outside legal domain")
            sample = (*code, int(delta[n]), int(n in cadence))
            samples.append(sample)
            writer.writerow((us[n], *sample))
    rows = list(estimator_rows(weights, [(65536, 0, samples)]))
    write_memory("estimator_native.mem", rows, ESTIMATOR_FIELDS)
    # Also compare CC against full-precision trapezoids on these same sensor readings.
    area = np.r_[0, np.cumsum((i[:-1] + i[1:]) * np.diff(t) / 2)]
    analytic = np.clip(1 - area / (3600 * 2.9), 0, 1)
    codes = np.array([r[6] for r in rows[1:]])
    unrounded = np.clip(np.array([r[9] for r in rows[1:]]) / 2**40, 0, 1)
    report = {"trace_id": TRACE_ID, "source_url": SOURCE, "source_sha256": DIGEST,
              "initial_soc": 1, "capacity_mAh": 2900, "raw_points_total": len(data),
              "source_start_row_zero_based": start, "start_time_us": int(us[0]),
              "samples": sample_count, "inferences": len(cadence), "duration_us": int(us[-1] - us[0]),
              "min_delta_us_after_first": int(min(delta[1:])), "max_delta_us": int(max(delta)),
              "max_delta_vs_analog_cc_soc_fraction": float(max(abs(codes / 65536 - analytic))),
              "max_unrounded_delta_vs_analog_cc_soc_fraction": float(max(abs(unrounded - analytic)))}
    (DATA / "native_reference.json").write_text(json.dumps(report, indent=2) + "\n", encoding="ascii")
    print(json.dumps(report, indent=2))


if __name__ == "__main__":
    main()
