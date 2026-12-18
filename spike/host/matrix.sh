#!/bin/zsh
# T9 matrix, one run per case, 20 s measured each
for br in chrome firefox; do for st in wrtc s0m; do for co in h264 vp8; do for np in direct udp tcp; do
  n=$(/tmp/spike/runner/one.sh $st $co $br $np 20)
  echo "$st $co $br $np $n" >> /tmp/spike/t9/matrix_index.txt
done; done; done; done
echo MATRIX_DONE >> /tmp/spike/t9/matrix_index.txt
