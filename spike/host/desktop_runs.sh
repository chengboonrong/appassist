#!/bin/zsh
# Runs the macOS-desktop spike batches. Usage: desktop_runs.sh perf|mask|control
APP=${APP:-/Users/chrischeng/orca/workspaces/appassist/porgy/spike/app/build/macos/Build/Products/Profile/spike_app.app/Contents/MacOS/spike_app}
export SPIKE_LIB=${SPIKE_LIB:-/Users/chrischeng/orca/workspaces/appassist/porgy/spike/native/target/release/libaaspike.dylib}
export SPIKE_OUT=${SPIKE_OUT:-/tmp/spike/runs}
run() { # run <name> <query>
  [ -f $SPIKE_OUT/$1/DONE ] && return
  SPIKE_ROUTE="/run?run=$1&$2" $APP > $SPIKE_OUT/$1.stdout 2>&1
  echo "$(date +%H:%M:%S) $1 rc=$?" >> $SPIKE_OUT/index.txt
}
mkdir -p $SPIKE_OUT
case $1 in
perf)  # S1/S2/T1-T3: 10 s warm-up, 60 s measured, 3 runs
  for r in 1 2 3; do for scr in static_form scroll_list; do
    run s1_${scr}_none_r$r "screen=$scr&mode=none&warm=10&secs=60"
    for m in A B; do for f in 10 15; do
      run s2_${scr}_${m}_${f}_r$r "screen=$scr&mode=$m&fps=$f&warm=10&secs=60"
    done; done
  done; done;;
mask)  # S3/T4/T13: 10,000+ dumped frames per scenario and mode at 15 fps
  for scr in secret_canary nav_race overlay; do for m in A B; do
    run s3_${scr}_${m} "screen=$scr&mode=$m&fps=15&warm=5&secs=${MASK_SECS:-690}&dump=1"
  done; done;;
control)  # positive controls: masks disabled, detector must fire
  for scr in secret_canary nav_race overlay; do for m in A B; do
    run ctl_${scr}_${m} "screen=$scr&mode=$m&fps=15&warm=2&secs=20&dump=1&nomask=1"
  done; done;;
esac
echo "$(date +%H:%M:%S) batch $1 done" >> $SPIKE_OUT/index.txt
