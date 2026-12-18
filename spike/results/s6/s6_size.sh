#!/bin/zsh
# S6: release APK and per-ABI .so sizes for: empty Flutter app, + Rust core with webrtc-rs,
# + Rust core with str0m, + flutter_webrtc (reference). Needs /tmp/spike/s6/empty (flutter create)
# and the cross-compiled .so files in /tmp/spike/so.
set -e
cd /tmp/spike/s6
out=/tmp/spike/s6/results; mkdir -p $out
for v in empty core wrtc s0m fwebrtc; do
  if [ $v != empty ]; then rm -rf $v; rsync -a --exclude build --exclude .dart_tool empty/ $v/; fi
  case $v in core|wrtc|s0m)
    feat=$v; [ $v = core ] && feat=none
    mkdir -p $v/android/app/src/main/jniLibs/arm64-v8a $v/android/app/src/main/jniLibs/armeabi-v7a
    cp /tmp/spike/so/libaaspike_${feat}_aarch64-linux-android.so $v/android/app/src/main/jniLibs/arm64-v8a/libaaspike.so
    cp /tmp/spike/so/libaaspike_${feat}_armv7-linux-androideabi.so $v/android/app/src/main/jniLibs/armeabi-v7a/libaaspike.so;;
  fwebrtc) (cd $v && flutter pub add flutter_webrtc:1.8.0 > /dev/null);;
  esac
  (cd $v && flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64 > $out/build_$v.log 2>&1)
  for apk in $v/build/app/outputs/flutter-apk/app-*-release.apk; do
    abi=$(basename $apk | sed 's/app-\(.*\)-release.apk/\1/')
    echo "$v,$abi,apk,$(stat -f %z $apk)" >> $out/sizes.csv
    unzip -lv $apk | awk -v v=$v -v a=$abi '/lib\/.*\.so$/ {print v "," a "," $8 "," $1 "," $3}' >> $out/so_sizes.csv
  done
done
echo done
