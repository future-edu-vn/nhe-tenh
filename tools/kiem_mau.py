"""Độ tương phản của 5 giao diện, cả bản PC và Mobile: chữ từ 4,5:1, nút và viền từ 3:1 (WCAG AA)."""
import pathlib, re, sys
R = pathlib.Path(__file__).parent.parent


def sang(h):
    v = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    v = [x / 12.92 if x <= .03928 else ((x + .055) / 1.055) ** 2.4 for x in v]
    return .2126 * v[0] + .7152 * v[1] + .0722 * v[2]


def ti_le(a, b):
    a, b = sorted((sang(a), sang(b)), reverse=True)
    return (a + .05) / (b + .05)


pc = [dict(re.findall(r'(\w+) = "#(\w{6})"', m)) for m in re.findall(r'@\{ font = .*?\}', (R / "pc/NheTenhPC.ps1").read_text(encoding="utf-8-sig"))]
ten = "nen the chu phu chinh trenChinh nhat tot canh bao".split()
mb = [dict(zip(ten, re.findall(r'"#(\w{6})"', m))) for m in re.findall(r"new Skin\([A-Z_]+,.*", (R / "mobile/app/src/main/java/vn/nhetenh/Skin.java").read_text(encoding="utf-8"))]
CAP = [("chu", "nen", 4.5), ("chu", "the", 4.5), ("chu", "nhat", 4.5), ("phu", "nen", 4.5), ("phu", "the", 4.5), ("phu", "nhat", 4.5), ("trenChinh", "chinh", 4.5), ("nen", "chu", 4.5), ("bao", "the", 4.5), ("tot", "the", 4.5), ("chinh", "nen", 3), ("chinh", "the", 3)]
loi = []
for app, ds in (("PC", pc), ("Mobile", mb)):
    if len(ds) != 5: loi.append(f"{app}: đọc được {len(ds)} giao diện")
    for i, d in enumerate(ds):
        # Bản Mobile không đặt chữ phụ trên nền nhạt
        loi += [f"{app} giao diện {i + 1}: {a} trên {b} = {ti_le(d[a], d[b]):.2f}, cần {c}" for a, b, c in CAP if ti_le(d[a], d[b]) < c and not (app == "Mobile" and (a, b) == ("phu", "nhat"))]
print("\n".join(loi) or "Độ tương phản: đạt cả 10 giao diện"); sys.exit(bool(loi))
