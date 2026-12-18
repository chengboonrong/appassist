#!/usr/bin/env python3
"""Canary leak detector for S3 (dumped frames) and the decoded-frame repeat.

  detect.py templates <positive_control_png> <out_dir>      # crop the two canary templates
  detect.py scan <templates_dir> <frames_dir> <out_csv>     # NCC on every frame + colour count

A frame is a LEAK if normalised cross-correlation (cv2.TM_CCOEFF_NORMED) with either template
is >= 0.8 (design threshold). Independently, a frame is SUSPECT if it has >= 30 magenta and
>= 30 green canary-coloured pixels (catches scaled canaries the fixed-scale template misses).
"""
import csv
import os
import sys

import cv2
import numpy as np

NCC = 0.8
if os.environ.get("CV_THREADS"):
    cv2.setNumThreads(int(os.environ["CV_THREADS"]))  # 0 = sequential; keeps scans from disturbing live runs
MIN_PX = 30


def colour_masks(bgr):
    b, g, r = [bgr[:, :, i].astype(np.int16) for i in range(3)]
    magenta = (r > 180) & (b > 180) & (g < 90)
    green = (g > 180) & (r < 90) & (b < 90)
    return magenta, green


def templates(png, out):
    img = cv2.imread(png)
    m, g = colour_masks(img)
    # dilate so anti-aliased cell borders do not split one canary into fragments
    blob = cv2.dilate((m | g).astype(np.uint8), np.ones((5, 5), np.uint8))
    n, lab, stats, _ = cv2.connectedComponentsWithStats(blob, connectivity=8)
    comps = sorted(stats[1:], key=lambda s: -s[cv2.CC_STAT_AREA])[:2]
    os.makedirs(out, exist_ok=True)
    for s in comps:
        x, y, w, h = s[0] + 2, s[1] + 2, s[2] - 4, s[3] - 4  # undo dilation margin
        name = "checker" if 0.8 < w / h < 1.25 else "field"
        cv2.imwrite(os.path.join(out, name + ".png"), img[y:y + h, x:x + w])
        print(name, x, y, w, h)


def scan(tdir, frames, out_csv):
    tpls = {n[:-4]: cv2.imread(os.path.join(tdir, n)) for n in sorted(os.listdir(tdir)) if n.endswith(".png")}
    files = sorted(f for f in os.listdir(frames) if f.endswith(".png"))
    leaks = suspects = 0
    with open(out_csv, "w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["frame"] + [f"ncc_{k}" for k in tpls] + ["magenta_px", "green_px", "leak", "suspect"])
        for name in files:
            img = cv2.imread(os.path.join(frames, name))
            if img is None:
                continue
            scores = []
            for t in tpls.values():
                if img.shape[0] < t.shape[0] or img.shape[1] < t.shape[1]:
                    scores.append(-1.0)
                    continue
                scores.append(float(cv2.matchTemplate(img, t, cv2.TM_CCOEFF_NORMED).max()))
            m, g = colour_masks(img)
            mp, gp = int(m.sum()), int(g.sum())
            leak = int(max(scores) >= NCC)
            sus = int(mp >= MIN_PX and gp >= MIN_PX)
            leaks += leak
            suspects += sus
            w.writerow([name] + [f"{s:.3f}" for s in scores] + [mp, gp, leak, sus])
    print(f"frames={len(files)} leaks_ncc>={NCC}={leaks} suspects_colour={suspects} -> {out_csv}")


if __name__ == "__main__":
    {"templates": templates, "scan": scan}[sys.argv[1]](*sys.argv[2:])
