"""Bấm thật các nút trong máy ảo và kiểm tra chữ hiện ra ở từng màn hình, cho cả 5 giao diện, 13 ngôn ngữ và 2 chế độ."""
import pathlib, re, subprocess, sys, time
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


LANG_DIR = pathlib.Path(__file__).parent.parent / "mobile/app/src/main/assets/lang"


def words(l):
    return dict(x.split("=", 1) for x in (LANG_DIR / f"{l}.txt").read_text(encoding="utf-8").splitlines() if "=" in x)


def back():
    sh("input keyevent 4"); time.sleep(2)


def pref(key, val, kind="string"):
    """Sửa một thiết lập đã lưu khi ứng dụng đang tắt."""
    f = f"{PREF}/nhetenh.xml"
    if kind == "string":
        sh(f"sed -i 's#<string name=\"{key}\">[^<]*</string>##' {f}; sed -i 's#</map>#<string name=\"{key}\">{val}</string></map>#' {f}")
    else:
        sh(f"sed -i 's/name=\"{key}\" value=\"[0-9]*\"/name=\"{key}\" value=\"{val}\"/' {f}")


V, E = words("vi"), words("en")
part = lambda t: re.split(r"\{\d\}", t)[0].strip()   # phần chữ trước chỗ điền số

for k in ("window_animation_scale", "transition_animation_scale", "animator_duration_scale"):
    sh(f"settings put global {k} 1")   # để có việc 'Giảm hiệu ứng' trong danh sách
sh(f"pm clear {P}"); start()
expect(E["pick_skin"]); tap("Language:"); tap("Tiếng Việt")   # máy ảo dùng tiếng Anh
expect(V["pick_skin"]); tap(V["choose"])
expect(V["pick_mode"]); tap(V["mode_guided"])
expect(V["consent"]); tap(V["decline"])
print("Lần mở đầu, đổi ngôn ngữ: đạt")

GO = [V["view"], V["lighter"], V["lighter"], V["start"], "việc nên làm"]
for i, go in enumerate(GO):
    sh(f"am force-stop {P}"); pref("skin", i, "int"); start()
    print(f"\nGiao diện {i + 1}:", expect("Nhẹ Tênh"))
    tap(go)
    print("  Tối ưu:", expect(V["stepwise"], V["rescan"])[:8])
    tap(V["rescan"]); expect(V["done"]); tap(V["done"])
    tap(V["stepwise"] + " ("); expect(V["open_set"]); tap(V["stop"])
    back(); expect(V["settings"])
    tap(V["settings"]); expect(V["usage_find"]); tap(part(V["mode_now"])); expect(V["pick_mode"])
    back(); tap(V["about"]); print("  Giới thiệu:", expect(V["dev"])[:6])
    print("  Các nút: đạt")

print("\nNgôn ngữ:")
for f in sorted(LANG_DIR.glob("*.txt")):
    l, w = f.stem, words(f.stem)
    sh(f"am force-stop {P}"); pref("lang", l); pref("skin", 0, "int"); start()
    t = expect(w["result"], w["settings"]); tap(w["settings"]); expect(w["look"])
    print(f"  {l}: đạt |", " | ".join(t[:7]))
sh(f"am force-stop {P}"); pref("lang", "vi")

print("\nChế độ Tự động với Shizuku:")
sh("am start -W -n moe.shizuku.privileged.api/moe.shizuku.manager.MainActivity"); time.sleep(5)
so = sh("ls /data/app/moe.shizuku*/lib/*/libshizuku.so").split()[0]
print(sh(f"su shell {so}", 60)[-300:]); time.sleep(4)
start(); tap(V["settings"]); tap(part(V["mode_now"])); tap(V["mode_auto"])
expect(V["setup"]); tap(V["allow"]); time.sleep(2)
print("  Hỏi quyền:", texts(nodes())[:6]); tap("Allow all the time"); time.sleep(5)
start(); tap(V["settings"]); tap(V["t_ram"])
print("  RAM:", expect(part(V["ram_sum"]), "Nhẹ Tênh", " MB")[:20])
tap(V["t_stop"]); time.sleep(8); expect(part(V["ram_sum"])); back()
tap(V["t_stop"]); print("  Dừng app nền:", expect(V["done"], part(V["r_ram"]))[:3]); tap(V["done"])
tap(V["t_cache"]); print("  Dọn cache:", expect(V["done"])[:3]); tap(V["done"])
tap(V["upd_check"]); print("  Cập nhật:", expect(V["done"])[:3]); tap(V["done"])
get = lambda: sh("settings get global window_animation_scale").strip()
back(); tap(V["view"]); tap(V["apply"] + " ("); expect(V["confirm"]); tap(V["apply"])
print("  Áp dụng:", expect(V["done"], part(V["r_ok"]))[:3], "hiệu ứng =", get())
if get() != "0.5": raise SystemExit("Áp dụng không có tác dụng")
tap(V["done"]); tap(V["undo"]); tap(part(V["undo_all"]))
print("  Hoàn tác:", expect(V["done"], part(V["r_ok"]))[:3], "hiệu ứng =", get())
if float(get()) != 1: raise SystemExit("Hoàn tác không có tác dụng")
print("\nTẤT CẢ ĐẠT")
