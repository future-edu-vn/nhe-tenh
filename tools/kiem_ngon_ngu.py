"""Mọi ngôn ngữ phải đủ khóa như tiếng Việt và giữ đúng các chỗ {0}, {1}. Kiểm cả bản Mobile và bản PC."""
import pathlib, re, sys
R = pathlib.Path(__file__).parent.parent
rd = lambda p: dict(l.split("=", 1) for l in p.read_text(encoding="utf-8").splitlines() if "=" in l)
bad = []


def soat(ten, d, dau, ma, mau):
    g, fs = rd(d / f"{dau}vi.txt"), sorted(d.glob(f"{dau}*.txt"))
    for f in fs:
        t = rd(f)
        bad.extend([f"{ten} {f.name}: thiếu {k}" for k in g.keys() - t.keys()] + [f"{ten} {f.name}: thừa {k}" for k in t.keys() - g.keys()])
        for k in g.keys() & t.keys():
            if sorted(re.findall(r"\{\d\}", g[k])) != sorted(re.findall(r"\{\d\}", t[k])): bad.append(f"{ten} {f.name}: sai chỗ điền ở {k}")
            if not t[k].strip(): bad.append(f"{ten} {f.name}: trống {k}")
    if len(fs) != 13: bad.append(f"{ten}: có {len(fs)} ngôn ngữ")
    bad.extend(f"{ten}: mã dùng khóa chưa có: {k}" for k in set(re.findall(mau, ma)) if k not in g and k not in ("k", "kd"))
    print(f"{ten}: {len(g)} câu, {len(fs)} ngôn ngữ")


M = R / "mobile/app/src/main"
soat("Mobile", M / "assets/lang", "", "".join(p.read_text(encoding="utf-8") for p in (M / "java").rglob("*.java")), r'L\.s\("([a-z0-9_]+)"')
soat("PC", R / "pc/lib", "nn-", "".join(p.read_text(encoding="utf-8-sig") for p in (R / "pc").rglob("*.ps1")), r'(?:\bL |(?<!\$)\b(?:ma|nhom|mota) = )"([a-z0-9_]+)"')
print("\n".join(bad)); sys.exit(bool(bad))
