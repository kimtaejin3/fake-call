#!/usr/bin/env python3
"""App Store 스크린샷(6.9인치, 1320x2868)을 만든다.

원본은 iPhone 17 Pro Max 시뮬레이터에서 찍은 raw/*.png (1320x2868).
카피와 배경은 Play 용(store/play/src/build.py)과 같게 맞췄다.

사용법:  python3 build.py
"""

import subprocess
import sys
from pathlib import Path

SRC = Path(__file__).resolve().parent
OUT = SRC.parent
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

W, H = 1320, 2868

SCREENS = [
    ("i_incoming.png", "01-incoming", "가짜 전화를<br>걸어줄 수 있어요"),
    ("i_home.png", "02-home", "이름과 시간만<br>정하면 돼요"),
    ("i_active.png", "03-active", "통화 화면까지<br>똑같이 만들었어요"),
]


def html(raw: str, big: str) -> str:
    return f"""<!doctype html><html><head><meta charset="utf-8">
<link rel="stylesheet" href="_base.css">
<style>
  html,body {{ width:{W}px; height:{H}px; }}
  .blob.a {{ width:760px; height:760px; top:-230px; left:-210px;
             background:radial-gradient(circle,rgba(139,124,246,.30),transparent 70%); }}
  .blob.b {{ width:640px; height:640px; top:-110px; right:-230px;
             background:radial-gradient(circle,rgba(124,155,248,.26),transparent 70%); }}
  .blob.c {{ width:700px; height:700px; bottom:-260px; left:-170px;
             background:radial-gradient(circle,rgba(196,181,253,.28),transparent 70%); }}
  .wrap {{ position:relative; height:100%;
           display:flex; flex-direction:column; align-items:center; }}
  h1 {{ margin:190px 0 0; font-size:100px; line-height:1.24; font-weight:700;
        color:#332E52; text-align:center; letter-spacing:-2.2px;
        word-break:keep-all; }}
  .device {{ margin-top:120px; width:930px; padding:14px; background:#fff;
             border-radius:96px; box-shadow:0 36px 90px rgba(74,58,140,.22); }}
  .device img {{ display:block; width:100%; border-radius:82px; }}
</style></head><body>
<div class="bg"></div>
<div class="blob a"></div><div class="blob b"></div><div class="blob c"></div>
<div class="wrap">
  <h1>{big}</h1>
  <div class="device"><img src="raw/{raw}"></div>
</div></body></html>"""


def render(page_html: str, name: str) -> Path:
    page = SRC / f"_{name}.html"
    page.write_text(page_html, encoding="utf-8")
    out = OUT / f"{name}.png"
    subprocess.run(
        [CHROME, "--headless", "--disable-gpu", "--hide-scrollbars",
         "--force-device-scale-factor=1", "--allow-file-access-from-files",
         "--virtual-time-budget=4000",
         f"--screenshot={out}", f"--window-size={W},{H}", f"file://{page}"],
        capture_output=True, check=False,
    )
    if not out.exists():
        sys.exit(f"렌더 실패: {name}")
    return out


def main() -> None:
    for raw, name, big in SCREENS:
        print(" ", render(html(raw, big), name).name)


if __name__ == "__main__":
    main()
