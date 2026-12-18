#!/bin/zsh
# S3 repeat on browser-decoded frames: dumped (masked) frames -> libx264 300 kbps -> webrtc-rs -> Chrome,
# Chrome draws every decoded frame to a canvas and posts it as PNG; detect.py then scans those.
# usage: decoded_run.sh <runs_dir/run_name> [max_frames]
run=$1; max=${2:-10000}; name=dec_$(basename $run)
IP=192.168.100.146; SIG=http://$IP:8088
H=/Users/chrischeng/orca/workspaces/appassist/porgy/spike
mkdir -p /tmp/spike/dec
ls $run/frames/*.png | head -$max > /tmp/spike/dec/$name.list
n=$(wc -l < /tmp/spike/dec/$name.list | tr -d ' ')
sed 's/^/file /' /tmp/spike/dec/$name.list > /tmp/spike/dec/$name.ffconcat
ffmpeg -hide_banner -loglevel error -y -f concat -safe 0 -r 15 -i /tmp/spike/dec/$name.ffconcat \
  -vf "pad=ceil(iw/2)*2:ceil(ih/2)*2" -c:v libx264 -profile:v baseline -pix_fmt yuv420p \
  -b:v 300k -maxrate 300k -bufsize 300k -g 30 -bf 0 -tune zerolatency -bsf:v h264_metadata=aud=insert \
  -f h264 /tmp/spike/dec/$name.h264
secs=$(( n / 15 + 1 ))
$H/native/target/release/sender wrtc h264 /tmp/spike/dec/$name.h264 $SIG $name $IP 15 $((secs + 5)) > /tmp/spike/dec/$name.sender.log 2>&1 &
spid=$!
prof=/tmp/spike/prof_$name; mkdir -p $prof
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --user-data-dir=$prof --no-first-run \
  --autoplay-policy=no-user-gesture-required "$SIG/receiver.html?room=$name&name=$name&secs=$((secs + 3))&codec=h264&dump=1" \
  > /tmp/spike/dec/$name.browser.log 2>&1 &
bpid=$!
sleep $((secs + 15)); kill $bpid $spid 2>/dev/null; sleep 1; kill -9 $bpid $spid 2>/dev/null; rm -rf $prof
echo "$name source_frames=$n decoded_png=$(ls /tmp/spike/t9/decoded/$name 2>/dev/null | wc -l | tr -d ' ')"
