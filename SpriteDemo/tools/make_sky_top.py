# 배경 겹 그림의 맨 윗줄 색 → src/client/lune/skyTop.luau (2026-12-14 S747)
#  층이 없는 맵에서 영웅이 화면 위로 나가려 하면 카메라가 위로 따라간다(사용자 "따라가는게맞아").
#  그때 가장 위 배경 그림의 윗변 위가 드러나는데, 그 자리를 그 그림 맨 윗줄의 색(가장 많은 색)으로 채운다.
#  맵의 하늘 색(scene.sky)은 대부분 기본값 #5a6a82라 그림과 다르다(255맵 가운데 215맵).
#  공방에서 배경 그림을 바꾸거나 새 맵을 내보낸 뒤 다시 돌린다: python tools/make_sky_top.py (SpriteDemo에서)
#  시험 288이 「층이 없는 맵의 가장 위 겹에 색이 있다」를 본다(없으면 이 파일을 다시 돌리라고 알린다).
import re
import sys
from collections import Counter
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SCENES = ROOT / "src/shared/lune/data/scenes.generated.luau"
ASSETS = ROOT / "assets/lune"
OUT = ROOT / "src/client/lune/skyTop.luau"

LAYER = re.compile(r'\{ img = "([^"]+)", w = \d+, h = \d+, f = [-\d.]+')


def top_color(path: Path):
	im = Image.open(path).convert("RGBA")
	row = [im.getpixel((x, 0)) for x in range(im.width)]
	solid = [p[:3] for p in row if p[3] >= 200]
	if len(solid) < len(row) / 2:
		return None  # 윗줄의 절반 넘게 비었다 — 뒤의 겹이 보인다(채우지 않는다)
	(r, g, b), _ = Counter(solid).most_common(1)[0]
	return "#%02x%02x%02x" % (r, g, b)


def main():
	names = sorted(set(LAYER.findall(SCENES.read_text(encoding="utf-8"))))
	lines, missing = [], []
	for n in names:
		p = ASSETS / n
		if not p.exists():
			missing.append(n)
			continue
		c = top_color(p)
		lines.append(f'\t["{n}"] = "{c}",' if c else f'\t["{n}"] = false,')
	body = (
		"-- 배경 겹 그림의 맨 윗줄 색(가장 많은 색) — tools/make_sky_top.py가 만든다. 손으로 고치지 않는다.\n"
		"--  층이 없는 맵에서 카메라가 위로 따라갈 때(sceneView.luau) 가장 위 겹의 윗변 위를 이 색으로 채운다.\n"
		"--  false = 윗줄의 절반 넘게 빈 그림(뒤의 겹이 보인다 — 같은 높이의 뒤 겹이나 하늘 색 scene.sky로).\n"
		"return {\n" + "\n".join(lines) + "\n}\n"
	)
	OUT.write_text(body, encoding="utf-8", newline="\n")
	print(f"겹 그림 {len(names)}개 · 색 {sum(1 for l in lines if not l.endswith('false,'))}개 · 그림 없음 {len(missing)}개 → {OUT}")
	for n in missing:
		print("  그림 없음:", n)
	return 1 if missing else 0


if __name__ == "__main__":
	sys.exit(main())
