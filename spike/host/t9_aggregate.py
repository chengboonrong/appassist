#!/usr/bin/env python3
"""Aggregate summary_t9.csv (from analyze.py t9). usage: t9_aggregate.py <summary_t9.csv>"""
import csv, math, sys
rows = list(csv.DictReader(open(sys.argv[1])))
pct = lambda x, p: sorted(x)[max(0, math.ceil(p / 100 * len(x)) - 1)]
print("runs", len(rows), "pass", sum(r["pass"] == "True" for r in rows))
for k in ["stack", "browser", "path", "codec"]:
    for v in sorted({r[k] for r in rows}):
        t = [int(r["ttff_ms"]) for r in rows if r[k] == v]
        print(k, v, "n", len(t), "ttff_from_answer_ms median", pct(t, 50), "max", max(t))
dec = [int(r["framesDecoded"]) for r in rows]
print("framesDecoded min/max", min(dec), max(dec))
print("framesDropped values", sorted({r["framesDropped"] for r in rows}), "packetsLost values", sorted({r["packetsLost"] for r in rows}))
k = [float(r["kbps"]) for r in rows]
print("received kbps min/median/max", min(k), pct(k, 50), max(k))
