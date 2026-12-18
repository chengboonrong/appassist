#!/usr/bin/env python3
"""Summarise desktop spike runs (T1, T2, T3, T13) and T9 browser logs. Stdlib only.

  analyze.py desktop <runs_dir>     -> prints a table, writes <runs_dir>/summary_desktop.csv
  analyze.py t9 <t9_dir>            -> prints a table, writes <t9_dir>/summary_t9.csv

Percentiles use the nearest-rank method over all measured frames (or 1-s buckets) of all runs.
"""
import collections
import csv
import glob
import json
import math
import os
import re
import sys


def pct(xs, p):
    if not xs:
        return float("nan")
    s = sorted(xs)
    return s[max(0, math.ceil(p / 100 * len(s)) - 1)]


def med(xs):
    return pct(xs, 50)


def read_csv(p):
    with open(p) as f:
        return list(csv.DictReader(f))


def desktop(d):
    groups = collections.defaultdict(list)
    for run in sorted(glob.glob(os.path.join(d, "s[123]_*"))):
        if not os.path.isdir(run) or not os.path.exists(os.path.join(run, "DONE")):
            continue
        name = os.path.basename(run)
        groups[re.sub(r"_r\d+$", "", name)].append(run)
    rows = []
    for g, runs in sorted(groups.items()):
        cap_ms, buckets, holds, frames = [], [], 0, 0
        jank = tot = 0
        for run in runs:
            cfg = json.load(open(os.path.join(run, "config.json")))
            warm, secs = int(cfg.get("warm", 5)), int(cfg.get("secs", 60))
            cap = [r for r in read_csv(os.path.join(run, "capture.csv")) if r["measuring"] == "1"]
            cap_ms += [float(r["total_ms"]) for r in cap]
            frames += len(cap)
            holds += sum(1 for r in cap if r["hold"])
            if cap:
                t0 = int(cap[0]["t_ms"])
                per_s = collections.Counter((int(r["t_ms"]) - t0) // 1000 for r in cap if not r["hold"])
                n_b = (int(cap[-1]["t_ms"]) - t0) // 1000  # full 1-s buckets only
                buckets += [per_s.get(i, 0) for i in range(n_b)]
            tim = read_csv(os.path.join(run, "timing.csv"))
            if tim:
                v0 = int(tim[0]["vsync_us"])
                lo, hi = v0 + warm * 1_000_000, v0 + (warm + secs) * 1_000_000
                for r in tim:
                    if lo <= int(r["vsync_us"]) <= hi:
                        tot += 1
                        jank += (int(r["build_us"]) + int(r["raster_us"])) > 16_700
        rows.append({
            "group": g, "runs": len(runs), "frames": frames,
            "cap_med_ms": round(med(cap_ms), 2), "cap_p95_ms": round(pct(cap_ms, 95), 2),
            "fps_med": med(buckets), "fps_p10": pct(buckets, 10), "fps_buckets": len(buckets),
            "holds": holds, "hold_pct": round(100 * holds / frames, 2) if frames else "",
            "ui_frames": tot, "jank_pct": round(100 * jank / tot, 2) if tot else "",
        })
    out = os.path.join(d, "summary_desktop.csv")
    with open(out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    for r in rows:
        print(r)
    print("->", out)


def t9(d):
    rows = []
    for line in open(os.path.join(d, "matrix_index.txt")):
        p = line.split()
        if len(p) != 5:
            continue
        st, co, br, np_, name = p
        recs = [json.loads(l) for l in open(os.path.join(d, name + ".jsonl"))]
        stats = [r for r in recs if r.get("ev") == "stats"]
        done = [r for r in recs if r.get("ev") == "done"]
        s = stats[-1] if stats else {}
        # bitrate over the run: bytesReceived delta / time delta between first and last stats sample
        br_kbps = ""
        if len(stats) > 1 and stats[0].get("bytesReceived") is not None:
            dt = (stats[-1]["t"] - stats[0]["t"]) / 1000
            br_kbps = round((stats[-1]["bytesReceived"] - stats[0]["bytesReceived"]) * 8 / dt / 1000, 1)
        dec = s.get("framesDecoded") or 0
        rows.append({
            "stack": st, "codec": co, "browser": br, "path": np_, "run": name,
            "connected": bool(done and done[0].get("connected")),
            "framesDecoded": dec, "framesDropped": s.get("framesDropped"), "packetsLost": s.get("packetsLost"),
            "mime": s.get("mimeType"), "decoder": s.get("decoderImplementation"),
            "local_type": s.get("local_type"), "relay_proto": s.get("relay_proto"),
            "ttff_ms": done[0].get("ttff_from_answer_ms") if done else None, "kbps": br_kbps,
            "pass": bool(done and done[0].get("connected")) and dec > 0
            and (np_ == "direct" or (s.get("local_type") == "relay" and s.get("relay_proto") == np_)),
        })
    out = os.path.join(d, "summary_t9.csv")
    with open(out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    for r in rows:
        print(",".join(str(v) for v in r.values()))
    print("->", out)


def stages(d):
    """Per-stage capture time (toImage, toByteData, copy+mask, total) for static_form groups."""
    out = os.path.join(d, "stage_breakdown.txt")
    with open(out, "w") as f:
        for g in sorted({re.sub(r"_r\d+$", "", os.path.basename(p)) for p in glob.glob(os.path.join(d, "s2_*_r*")) if os.path.isdir(p)}):
            rows = [r for p in glob.glob(os.path.join(d, g + "_r*", "capture.csv")) for r in read_csv(p) if r["measuring"] == "1"]
            parts = [g, f"n={len(rows)}"]
            for k in ("toimage_ms", "bytes_ms", "copy_mask_ms", "total_ms"):
                x = [float(r[k]) for r in rows]
                parts.append(f"{k} med {med(x):.2f} p95 {pct(x, 95):.2f} max {max(x):.2f}")
            parts.append(f"{rows[0]['w']}x{rows[0]['h']}")
            f.write(" | ".join(parts) + "\n")
    print(open(out).read(), "->", out)


def mask(d):
    """T4/T13 summary over results/desktop_mask/<renderer>/<run>/ and results/decoded/<run>/."""
    rows = []
    for run in sorted(glob.glob(os.path.join(d, "desktop_mask", "*", "*")) + glob.glob(os.path.join(d, "decoded", "dec_*"))):
        scan = os.path.join(run, "scan.csv")
        if not os.path.exists(scan):
            continue
        sc = read_csv(scan)
        r = {"set": os.path.basename(os.path.dirname(run)), "run": os.path.basename(run), "scanned_frames": len(sc),
             "leaks_ncc": sum(int(x["leak"]) for x in sc), "suspects_colour": sum(int(x["suspect"]) for x in sc),
             "measured": "", "holds": "", "hold_pct": "", "hold_reasons": "", "sink_replaced": ""}
        cap = os.path.join(run, "capture.csv")
        if os.path.exists(cap):
            m = [x for x in read_csv(cap) if x["measuring"] == "1"]
            h = collections.Counter(x["hold"] for x in m if x["hold"])
            r.update(measured=len(m), holds=sum(h.values()), hold_pct=round(100 * sum(h.values()) / len(m), 2),
                     hold_reasons=" ".join(f"{k}={v}" for k, v in sorted(h.items())))
            last = open(os.path.join(run, "sink.csv")).read().strip().splitlines()[-1]
            r["sink_replaced"] = last.split("=")[-1] if last.startswith("# replaced") else ""
        rows.append(r)
    out = os.path.join(d, "mask_summary.csv")
    with open(out, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
    for r in rows:
        print(",".join(str(v) for v in r.values()))
    print("->", out)


if __name__ == "__main__":
    {"desktop": desktop, "t9": t9, "stages": stages, "mask": mask}[sys.argv[1]](sys.argv[2])
