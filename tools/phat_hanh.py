"""Phát hành khi số trong VERSION cao hơn version.json. version.json chỉ đổi sau khi tệp đã lên Releases."""
import hashlib, json, os, pathlib, subprocess, sys

REPO = os.environ["GITHUB_REPOSITORY"]
info = json.loads(pathlib.Path("version.json").read_text(encoding="utf-8"))
key = lambda v: tuple(int(x) for x in v.split("."))
run = lambda *a: subprocess.run(a, check=True)
done = []

# GitHub từ chối tạo bản phát hành (lỗi 403) nếu tệp quy trình trên main đã đổi trong lúc đang chạy
run("git", "fetch", "-q", "--depth", "1", "origin", "main")
if subprocess.run(["git", "diff", "--quiet", "HEAD", "FETCH_HEAD", "--", ".github/workflows"]).returncode:
    sys.exit("main vừa có quy trình mới trong lúc phát hành. Hãy bấm Run workflow lại, chưa có gì bị phát hành.")

for name, art in (("mobile", "ra/NheTenh.apk"), ("pc", "ra/NheTenhPC.zip")):
    ver = pathlib.Path(name, "VERSION").read_text().strip()
    if key(ver) <= key(info[name]["version"]):
        continue
    f = pathlib.Path(art)
    notes = pathlib.Path(name, "GHI-CHU.txt").read_text(encoding="utf-8").strip()
    sha = hashlib.sha256(f.read_bytes()).hexdigest()
    tag = f"{name}-v{ver}"
    run("gh", "release", "create", tag, str(f), "--title", f"Nhẹ Tênh {'PC' if name == 'pc' else 'Mobile'} {ver}", "--notes", f"{notes}\n\nSHA-256 `{f.name}`: `{sha}`", "--target", os.environ["GITHUB_SHA"])
    info[name].update(version=ver, url=f"https://github.com/{REPO}/releases/download/{tag}/{f.name}",
                      sha256=sha, notes=notes)
    if name == "mobile":
        a, b, c = key(ver)
        info[name]["code"] = a * 10000 + b * 100 + c
    if name == "pc":
        info[name]["sig"] = pathlib.Path("ra/NheTenhPC.zip.sig").read_text().strip()
    done.append(tag)

if not done:
    sys.exit(print("Không có bản mới"))
pathlib.Path("version.json").write_text(json.dumps(info, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
run("git", "config", "user.name", "github-actions[bot]")
run("git", "config", "user.email", "41898282+github-actions[bot]@users.noreply.github.com")
run("git", "commit", "-am", "Phát hành " + ", ".join(done))
run("git", "pull", "--rebase", "origin", "main")
run("git", "push", "origin", "HEAD:main")
