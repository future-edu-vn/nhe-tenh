"""Mọi ngôn ngữ phải đủ khóa như tiếng Việt và giữ đúng các chỗ {0}, {1}."""
import pathlib, re, sys
d = pathlib.Path(__file__).parent.parent / "mobile/app/src/main/assets/lang"
rd = lambda p: dict(l.split("=", 1) for l in p.read_text(encoding="utf-8").splitlines() if "=" in l)
g, bad = rd(d / "vi.txt"), []
for f in sorted(d.glob("*.txt")):
    t = rd(f)
    bad += [f"{f.name}: thiếu {k}" for k in g.keys() - t.keys()] + [f"{f.name}: thừa {k}" for k in t.keys() - g.keys()]
    for k in g.keys() & t.keys():
        if sorted(re.findall(r"\{\d\}", g[k])) != sorted(re.findall(r"\{\d\}", t[k])): bad.append(f"{f.name}: sai chỗ điền ở {k}")
        if not t[k].strip(): bad.append(f"{f.name}: trống {k}")
code = "".join(p.read_text(encoding="utf-8") for p in (d.parent.parent / "java").rglob("*.java"))
bad += [f"mã dùng khóa chưa có: {k}" for k in set(re.findall(r'L\.s\("([a-z0-9_]+)"', code)) if k not in g and k not in ("k", "kd")]
print("\n".join(bad) or f"Đủ {len(g)} câu cho {len(list(d.glob('*.txt')))} ngôn ngữ"); sys.exit(bool(bad))
