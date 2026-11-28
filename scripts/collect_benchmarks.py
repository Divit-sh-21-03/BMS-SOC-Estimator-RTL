"""Collect machine-readable measurements from simulator and Vivado reports."""
import csv
import hashlib
import json
from pathlib import Path
import re
import shutil

ROOT = Path(__file__).resolve().parents[1]
REPORTS = ROOT / "build" / "reports"
BUILD = ROOT / "build" / "vivado"
NUMBER = r"[-+]?\d+(?:\.\d+)?"
RESOURCE_NAMES = {"luts": "Slice LUTs", "ffs": "Slice Registers",
                  "dsp48": "DSPs", "bram36_tiles": "Block RAM Tile"}


def contents(path):
    if not path.is_file():
        return ""
    data = path.read_bytes()
    # Windows PowerShell 5.1 Tee-Object writes UTF-16; Vivado reports are UTF-8.
    encoding = "utf-16" if data.startswith((b"\xff\xfe", b"\xfe\xff")) else "utf-8-sig"
    return data.decode(encoding, errors="replace")


def utilization(path):
    if not path.is_file():
        return {}
    rows = {}
    for name, label in RESOURCE_NAMES.items():
        pattern = rf"^\|\s*{label}\*?\s*\|\s*({NUMBER})\s*\|(?:[^|]*\|){{2}}\s*({NUMBER})\s*\|"
        used, available = re.search(pattern, contents(path), re.M).groups()
        rows[name] = {"used": float(used), "available": float(available),
                      "percent": round(100 * float(used) / float(available), 3)}
    return rows


def timing(path):
    if not path.is_file():
        return {}
    match = re.search(r"^\s+WNS\(ns\).*?\n[^\n]*\n([^\n]+)", contents(path), re.M)
    fields = match[1].split()
    keys = ("wns_ns", "tns_ns", "setup_failing_endpoints", "setup_endpoints",
            "whs_ns", "ths_ns", "hold_failing_endpoints", "hold_endpoints",
            "wpws_ns", "tpws_ns", "pulse_failing_endpoints", "pulse_endpoints")
    return {k: float(v) if v != "NA" else None for k, v in zip(keys, fields)}


def sim_stats():
    result = {}
    for engine in ("icarus", "xsim"):
        result[engine] = {}
        for top, marker in (("mlp", "ML "), ("estimator", "HYBRID "), ("edge_demo", "BOARD ")):
            log = contents(REPORTS / f"tb_{top}_{engine}.txt")
            result[engine][top] = {
                "pass": f"PASS tb_{top}" in log,
                "measurements": [
                    dict((k, int(v)) for k, v in re.findall(r"(\w+)=(-?\d+)", line))
                    for line in log.splitlines() if line.startswith(marker)
                ],
            }
    gate_log = contents(REPORTS / "tb_edge_netlist_xsim.txt")
    result["xsim"]["board_post_route_functional"] = {
        "pass": "PASS tb_edge_netlist" in gate_log,
        "log": (REPORTS / "tb_edge_netlist_xsim.txt").relative_to(ROOT).as_posix(),
    }
    return result


def collect_run(folder):
    match = re.fullmatch(r"(.+)-(parallel|serial|board)-([\d.]+)ns-(\w+)(-internal)?", folder.name)
    if not match:
        return None
    part, architecture, period, directive, internal = match.groups()
    log = contents(folder / "vivado.log")
    if not log:
        return None
    archive = REPORTS / "vivado" / folder.name
    archive.mkdir(parents=True, exist_ok=True)
    for path in list(folder.glob("*.rpt")) + list(folder.glob("*.xdc")):
        shutil.copyfile(path, archive / path.name)
    shutil.copyfile(folder / "vivado.log", archive / "vivado_transcript.txt")
    route_status = contents(folder / "route_status.rpt")
    drc = contents(folder / "route_drc.rpt")
    synthesized = "synth_design completed successfully" in log
    routed = bool(re.search(r"^BMS_RESULT part=", log, re.M) and (folder / "route.dcp").exists()
                  and re.search(r"# of nets with routing errors\.*\s*:\s*0\s*:", route_status, re.I))
    route_timing = timing(folder / "route_timing.rpt")
    timing_pass = bool(routed and all(route_timing.get(name) is not None and route_timing[name] >= 0
                                      for name in ("wns_ns", "whs_ns", "wpws_ns")))
    bit = folder / "edge_bms_demo.bit"
    bit_pass = bit.is_file() and "write_bitstream completed successfully" in log
    drc_counts = {}
    for severity, count in re.findall(
            r"^\|\s*\S+\s*\|\s*(Error|Critical Warning|Warning|Advisory)\s*\|[^|]+\|\s*(\d+)\s*\|",
            drc, re.M):
        drc_counts[severity] = drc_counts.get(severity, 0) + int(count)
    return {
        "part": part, "architecture": architecture, "period_ns": float(period),
        "target_mhz": 1000 / float(period), "directive": directive,
        "scope": "board" if architecture == "board" else ("internal" if internal else "io_model"),
        "top": "edge_bms_demo" if architecture == "board" else "bms_estimator",
        "core_only": architecture != "board",
        "tool_version": next((line.strip("* ") for line in log.splitlines()
                              if "Vivado v" in line), None),
        "synthesis": utilization(folder / "synth_utilization.rpt") if synthesized else {},
        "synthesis_timing": timing(folder / "synth_timing.rpt") if synthesized else {},
        "route": utilization(folder / "route_utilization.rpt") if routed else {},
        "route_timing": route_timing, "routed": routed, "timing_met": timing_pass,
        "drc_violations_by_severity": drc_counts,
        "errors": [line for line in log.splitlines() if line.startswith("ERROR:")],
        "critical_warnings": list(dict.fromkeys(line for line in log.splitlines()
                                               if line.startswith("CRITICAL WARNING:"))),
        "evidence_dir": archive.relative_to(ROOT).as_posix(),
        "artifact_dir": folder.relative_to(ROOT).as_posix(),
        "synth_checkpoint": (folder / "synth.dcp").relative_to(ROOT).as_posix()
        if (folder / "synth.dcp").is_file() else None,
        "route_checkpoint": (folder / "route.dcp").relative_to(ROOT).as_posix()
        if (folder / "route.dcp").is_file() else None,
        "bitstream": {"bytes": bit.stat().st_size, "path": bit.relative_to(ROOT).as_posix(),
                      "sha256": hashlib.sha256(bit.read_bytes()).hexdigest()} if bit_pass else None,
    }


def main():
    REPORTS.mkdir(parents=True, exist_ok=True)
    runs = [result for folder in sorted(BUILD.glob("*")) if folder.is_dir()
            for result in [collect_run(folder)] if result]
    simulations = sim_stats()
    verification = simulations["xsim"]
    for run in runs:
        if run["architecture"] == "board":
            continue
        arch = int(run["architecture"] == "serial")
        performance = {}
        for suite, operations in (("mlp", ("standalone",)), ("estimator", ("bypass", "infer"))):
            data = next((r for r in verification[suite]["measurements"] if r["arch"] == arch), {})
            for operation in operations:
                prefix = "" if operation == "standalone" else operation + "_"
                latency = data.get(prefix + "latency")
                interval = data.get(prefix + "ii")
                if latency is not None and interval and verification[suite]["pass"]:
                    performance[operation] = {
                        "latency_cycles": latency, "ii_cycles": interval,
                        "latency_at_constraint_ns": latency * run["period_ns"],
                        "throughput_at_constraint_per_s": 1e9 / (run["period_ns"] * interval),
                    }
        run["simulated_performance"] = performance

    output = {"simulations": simulations, "vivado_runs": runs}
    (REPORTS / "benchmarks.json").write_text(json.dumps(output, indent=2) + "\n", encoding="utf-8")
    columns = ["architecture", "stage", "part", "top", "period_ns", "target_mhz", "scope", "directive",
               *RESOURCE_NAMES, "wns_ns", "tns_ns", "whs_ns", "ths_ns", "timing_met", "evidence_dir"]
    with (REPORTS / "benchmarks.csv").open("w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=columns, extrasaction="ignore")
        writer.writeheader()
        for run in runs:
            for stage in ("synthesis", "route"):
                if not run[stage]:
                    continue
                writer.writerow({**run, "stage": stage, **run[stage + "_timing"],
                                 **{k: v["used"] for k, v in run[stage].items()},
                                 "timing_met": run["timing_met"] if stage == "route" else ""})
    print(f"Collected {len(runs)} Vivado runs. Wrote build/reports/benchmarks.json and build/reports/benchmarks.csv.")


if __name__ == "__main__":
    main()
