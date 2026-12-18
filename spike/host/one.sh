#!/bin/zsh
# one.sh <stack> <codec> <browser chrome|firefox> <path direct|udp|tcp> <secs> [extra query]
stack=$1 codec=$2 br=$3 np=$4 secs=$5 extra=$6
IP=192.168.100.146; SIG=http://$IP:8088
name="t9_${stack}_${codec}_${br}_${np}_$(date +%H%M%S)"; room=$name
ext=h264; [ $codec = vp8 ] && ext=ivf
q="room=$room&name=$name&secs=$secs&codec=$codec$extra"
case $np in udp) q="$q&policy=relay&turn=turn:$IP:3478?transport=udp";; tcp) q="$q&policy=relay&turn=turn:$IP:3478?transport=tcp";; esac
url="$SIG/receiver.html?$(python3 -c 'import sys,urllib.parse;print(sys.argv[1].replace("?transport","%3Ftransport"))' "$q")"
SND=/Users/chrischeng/orca/workspaces/appassist/porgy/spike/native/target/release/sender
mkdir -p /tmp/spike/t9/logs
$SND $stack $codec /tmp/spike/media/testsrc_576x1280_10fps.$ext $SIG $room $IP 10 $((secs+15)) > /tmp/spike/t9/logs/$name.sender.log 2>&1 &
spid=$!
prof=/tmp/spike/prof_${br}_$name; mkdir -p $prof
if [ $br = chrome ]; then
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --user-data-dir=$prof --no-first-run --no-default-browser-check --autoplay-policy=no-user-gesture-required "$url" > /tmp/spike/t9/logs/$name.browser.log 2>&1 &
else
  cp /tmp/spike/runner/user.js $prof/ 2>/dev/null
  /Applications/Firefox.app/Contents/MacOS/firefox --headless --no-remote --profile $prof "$url" > /tmp/spike/t9/logs/$name.browser.log 2>&1 &
fi
bpid=$!
sleep $((secs+12))
kill $bpid $spid 2>/dev/null; sleep 1; kill -9 $bpid $spid 2>/dev/null
rm -rf $prof
echo $name
