"""Cuts the Noto Sans TC font down to the characters the game uses.

Run after changing any Chinese text:  python3 tools/pipeline/subset_font.py
Needs fonttools (pip install fonttools). Characters not in the subset fall
back to the phone's system font.
"""
import glob, os, subprocess

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
chars = set(chr(c) for c in range(0x20, 0x7F))
chars |= set("，。、！？：；「」（）【】《》…—·×／％＋－～　０１２３４５６７８９")
for pat in ("scripts/*.gd", "tools/*.gd", "scenes/*.tscn", "*.tscn"):
    for f in glob.glob(os.path.join(ROOT, pat)):
        chars |= set(open(f, encoding="utf-8").read())
chars = "".join(sorted(c for c in chars if c.isprintable() or c == "　"))
txt = os.path.join(ROOT, "tools/pipeline/fonts/chars.txt")
open(txt, "w", encoding="utf-8").write(chars)
subprocess.check_call([
    "pyftsubset", os.path.join(ROOT, "tools/pipeline/fonts/NotoSansTC-Bold.otf"),
    "--text-file=" + txt, "--layout-features=*",
    "--output-file=" + os.path.join(ROOT, "assets/fonts/NotoSansTC-Bold.otf"),
])
