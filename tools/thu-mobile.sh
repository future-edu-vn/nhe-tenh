#!/usr/bin/env bash
# Cài, mở và bấm ngẫu nhiên trong máy ảo; thất bại nếu ứng dụng văng.
set -e
mkdir -p anh
adb install -r NheTenh.apk
adb logcat -c
adb shell am start -W -n vn.nhetenh/.MainActivity
sleep 6; adb exec-out screencap -p > anh/lan-dau.png
for i in 0 1 2 3 4; do
  adb root >/dev/null 2>&1 || true; sleep 2
  adb shell am force-stop vn.nhetenh
  adb shell "mkdir -p /data/data/vn.nhetenh/shared_prefs && echo '<map><int name=\"skin\" value=\"$i\"/><int name=\"mode\" value=\"1\"/><int name=\"report\" value=\"2\"/></map>' > /data/data/vn.nhetenh/shared_prefs/nhetenh.xml && chmod 777 /data/data/vn.nhetenh/shared_prefs /data/data/vn.nhetenh/shared_prefs/nhetenh.xml && restorecon -R /data/data/vn.nhetenh"
  adb shell am start -W -n vn.nhetenh/.MainActivity
  sleep 6; adb exec-out screencap -p > "anh/giao-dien-$((i+1)).png"
done
# Bấm ngẫu nhiên có thể lạc vào Cài đặt và làm mất kết nối máy ảo, nên giới hạn thời gian
timeout 60 adb shell monkey -p vn.nhetenh -c android.intent.category.LAUNCHER --pct-syskeys 0 --pct-appswitch 0 --throttle 120 -s 7 250 > anh/monkey.txt 2>&1 || true
timeout 30 adb logcat -d > anh/logcat.txt
test -s anh/logcat.txt
if grep -A20 "FATAL EXCEPTION" anh/logcat.txt | grep -q "vn.nhetenh"; then grep -A30 "FATAL EXCEPTION" anh/logcat.txt; exit 1; fi
echo "--- Cuối phần bấm ngẫu nhiên"; tail -8 anh/monkey.txt
if grep -E "ANR in vn.nhetenh|NOT RESPONDING: vn.nhetenh" anh/logcat.txt anh/monkey.txt; then exit 1; fi
echo "Mo duoc 5 giao dien, khong vang"
