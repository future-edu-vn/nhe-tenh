#!/usr/bin/env bash
# Cài và bấm thử trong máy ảo; thất bại nếu ứng dụng văng, treo hoặc thiếu nút.
mkdir -p anh
adb root; sleep 4; adb wait-for-device
adb install -r NheTenh.apk || exit 1
adb install -r shizuku.apk || exit 1
adb logcat -c
timeout 1300 python3 -u tools/thu_nut.py; kq=$?
timeout 20 adb exec-out screencap -p > anh/cuoi.png
timeout 30 adb logcat -d > anh/logcat.txt
grep -A25 "FATAL EXCEPTION" anh/logcat.txt | grep -A25 "vn.nhetenh" && exit 1
grep "ANR in vn.nhetenh" anh/logcat.txt && exit 1
exit $kq
