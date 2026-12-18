#!/bin/zsh
# scan each finished S3 run once (low priority, single thread)
H=$HOME/orca/workspaces/appassist/porgy/spike/host
for base in /tmp/spike/runs /tmp/spike/runs_impeller; do
  for r in $base/s3_* $base/ctl_*; do
    [ -d $r ] && [ -f $r/DONE ] || continue
    out=$base/scan_$(basename $r).csv
    [ -f $out ] && continue
    CV_THREADS=0 nice -n 19 /tmp/spike/venv/bin/python $H/detect.py scan /tmp/spike/templates $r/frames $out >> $base/scan_index.txt
  done
done
