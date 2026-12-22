"""Bấm thật các nút trong máy ảo và kiểm tra chữ hiện ra ở từng màn hình, cho cả 5 giao diện."""
import re, subprocess, sys, time
import xml.etree.ElementTree as ET

P = "vn.nhetenh"
PREF = f"/data/data/{P}/shared_prefs"


def sh(c, t=60):
    return subprocess.run(["adb", "shell", c], capture_output=True, text=True, timeout=t).stdout


def nodes():
    for _ in range(5):
        sh("rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml")
        x = sh("cat /sdcard/u.xml")
        if "<hierarchy" in x:
            return list(ET.fromstring(x[x.index("<"):]).iter("node"))
        time.sleep(2)
    raise SystemExit("Không đọc được màn hình")


def texts(ns):
    return [n.get("text") for n in ns if n.get("text")]


def tap(label):
    for _ in range(12):
        ns = nodes()
        # Chữ ngắn nhất chứa nhãn là nút, không phải câu mô tả
        for n in sorted(ns, key=lambda n: len(n.get("text") or "")):
            if label.lower() in (n.get("text") or "").lower():
                a, b, c, d = map(int, re.findall(r"\d+", n.get("bounds")))
                if d - b > 16:
                    sh(f"input tap {(a + c) // 2} {(b + d) // 2}")
                    time.sleep(2.5)
                    return
        w, h = map(int, re.search(r"(\d+)x(\d+)", sh("wm size")).groups())
        sh(f"input swipe {w // 2} {h * 7 // 10} {w // 2} {h * 4 // 10} 300")
        time.sleep(1)
    print("Đang thấy:", texts(ns)); raise SystemExit(f"Không tìm thấy nút: {label}")


def expect(*need):
    for _ in range(6):
        t = texts(nodes())
        if all(any(w in x for x in t) for w in need):
            return t
        time.sleep(2)
    print("Đang thấy:", t); raise SystemExit(f"Thiếu chữ: {need}")


def start():
    sh(f"am start -W -n {P}/.MainActivity"); time.sleep(4)


for k in ("window_animation_scale", "transition_animation_scale", "animator_duration_scale"):
    sh(f"settings put global {k} 1")   # để có việc 'Giảm hiệu ứng' trong danh sách
sh(f"pm clear {P}"); start()
expect("Chọn giao diện bạn thích"); tap("Chọn giao diện này")
expect("Bạn muốn làm theo cách nào?"); tap("Có hướng dẫn")
expect("Tự động gửi báo lỗi?"); tap("Không gửi")
print("Lần mở đầu: đạt")

GO = ["Xem và xử lý", "Làm máy nhẹ hơn", "Giảm tải ngay", "Ừ, xem", "Làm nhẹ máy"]
for i, go in enumerate(GO):
    sh(f"am force-stop {P}")
    sh(f"sed -i 's/name=\"skin\" value=\"[0-9]*\"/name=\"skin\" value=\"{i}\"/' {PREF}/nhetenh.xml")
    start()
    print(f"\nGiao diện {i + 1}:", expect("Nhẹ Tênh"))
    tap(go)
    print("  Tối ưu:", expect("Làm từng bước", "Quét lại")[:8])
    tap("Làm từng bước ("); expect("Mục 1/"); tap("Dừng")
    sh("input keyevent 4"); time.sleep(2); expect("Nhẹ Tênh")
    tap("Cài đặt"); expect("Tìm app lâu không dùng"); tap("Đổi chế độ"); expect("Bạn muốn làm theo cách nào?")
    sh("input keyevent 4"); time.sleep(2); tap("Giới thiệu"); expect("Nhà phát triển"); print("  Giới thiệu:", texts(nodes())[:6])
    print("  Các nút: đạt")
print("\nTẤT CẢ ĐẠT")
