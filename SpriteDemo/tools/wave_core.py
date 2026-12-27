# 보스의 물결 · 화살 그림의 「또렷한 몸」을 잰다 → 시험 230(tests/230_lune_boss_wave_fit.luau)의 CORE 표
#  (2026-12-02 사용자 "맞춰": 물결 · 화살의 판정 = 그림. 그림을 바꾸면 이것을 다시 돌려 230의 CORE와 공방 design/weekboss.js · bosses.js의 wave(w · cx · up · lift · fly)를 고친다)
#  또렷한 몸 = 불투명(alpha > 128)하고 밝은(가장 센 빛 > 90 — 옅은 연기 · 그늘은 뺀다) 점들의 5 ~ 95% 범위(흩날리는 몇 점은 뺀다) · 장마다 재어 가장 넓은 것
#  가로 = 그림의 발(ox)에서 가는 쪽(+) · 세로 = 그림의 발(oy)에서 위로(+) — fly는 더하지 않는다
#  seq(되풀이하는 장 — 공방 design/weekboss.js의 wave.seq · 0부터)가 있는 그림은 그 장만 잰다: 날아가는 동안 화면에 보이는 것은 그 장뿐이다
#   (2026-12-20 S812 — Discord 버그 제보 「얼어붙은 검은발톱」 "눈사태와 같은 장판기의 판정이 너무 좋다": 그 전 = 6장을 0.5초마다 되풀이해 3분의 2의 때는 판정(가장 큰 장)보다 작게 보였다)
#  장마다의 높이(위 끝)도 적는다 → 시험 230의 TALL(되풀이하는 장이 모두 판정 높이만큼 큰가)
#  쓰기: python tools/wave_core.py
import os, re, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
CHARS = os.path.join(ROOT, "src", "shared", "lune", "data", "chars.generated.luau")
PAGES = os.path.join(ROOT, "assets", "lune")
# (보스, 그림) — combat.generated의 story.patterns[].wave.fx
WANT = [("oldbear", "fx_wave"), ("rotstag", "fx_root"), ("fallenknight", "fx_shock"), ("fallenknight", "fx_blade"), ("fallenknight", "fx_bladeHigh"), ("shadowarcher", "fx_bolt"), ("shadowarcher", "fx_pierce"),
        ("sluicekeeper", "fx_wave"), ("towerlieutenant", "fx_wave"), ("lavagiant", "fx_wave"), ("scoutcaptain", "fx_shock"), ("olddragon", "fx_breath"), ("blackclaw", "fx_avalanche"), ("blacktail", "fx_storm"), ("sandwhale", "fx_swell"), ("blackhorn", "fx_gale"), ("blackwing", "fx_blade"), ("blackwing", "fx_gust")]  # (sandwhale — 2026-12-04 S625 늙은 모래고래의 모래 너울 · 고래의 노래)  # (blacktail — 2026-12-03 모래에 묻힌 검은 꼬리의 모래 폭풍)  # (blackclaw — 2026-12-03 얼어붙은 검은 발톱의 눈사태)
SEQ = {}  # 2026-12-28 S874: 눈사태를 pixelcore로 새로 뽑아 모든 장을 되풀이한다(그 전 = {("blackclaw", "fx_avalanche"): [2, 3]})  # (= 공방 weekboss.js 눈사태 wave.seq — 시험 230이 둘이 같은지 본다)
# pixelcore로 뽑은 물결(2026-12-28 S874): 열몇 장이 모두 되풀이되고 장마다 조금씩 출렁인다 → 가장 넓은 장이 아니라 장마다 잰 값의 가운데 값(어느 장에서도 판정이 그림보다 3점 넘게 크지 않게 — 시험 230의 TALL)
MID = set(WANT)  # (2026-12-28 S876: 보스 열여덟의 물결이 모두 pixelcore 그림이 되었다. 그 전 = {("blackclaw", "fx_avalanche")})
src = open(CHARS, encoding="utf-8").read()
pages = {}
def page(n):
    if n not in pages:
        pages[n] = Image.open(os.path.join(PAGES, f"chars_{n}.png")).convert("RGBA")
    return pages[n]
def clip(kind, fx):
    i = src.index(f"\n\t\t{kind} = {{")
    j = src.index(f"\n\t\t\t\t{fx} = {{", i)
    k = src.index("\n\t\t\t\t},", j)
    block = src[j:k]
    num = lambda key: int(re.search(rf"\b{key} = (-?\d+)", block).group(1))
    frames = [list(map(int, m.group(1).split(", "))) for m in re.finditer(r"\{ (\d+(?:, -?\d+)+) \}", block)]
    return num("ox"), num("oy"), frames
def pct(v, q):
    v = sorted(v)
    return v[min(len(v) - 1, int(q * len(v)))]
for kind, fx in WANT:
    ox, oy, frames = clip(kind, fx)
    x0 = x1 = h0 = h1 = None
    tall, each = [], []
    for fi, f in enumerate(frames):
        pg, sx, sy, sw, sh, dx, dy = f[:7]
        px = page(pg).crop((sx, sy, sx + sw, sy + sh)).load()
        xs, hs = [], []
        for yy in range(sh):
            for xx in range(sw):
                r, g, b, a = px[xx, yy]
                if a > 128 and max(r, g, b) > 90:
                    xs.append(dx + xx - ox)
                    hs.append(oy - (dy + yy))
        tall.append(pct(hs, .95) if hs else 0)
        if (kind, fx) in SEQ and fi not in SEQ[(kind, fx)]:
            continue
        if xs:
            a0, a1, b0, b1 = pct(xs, .05), pct(xs, .95), pct(hs, .05), pct(hs, .95)
            if (kind, fx) in MID:  # 뒤로 끌리는 가는 꼬리(화살의 빛줄 · 바람 · 거품)는 몸이 아니다: 세로로 가장 두꺼운 칸의 3할 5푼보다 얇은 칸은 뺀다(2026-12-28 S876)
                cnt = {}
                for x in xs:
                    cnt[x] = cnt.get(x, 0) + 1
                sm = {x: (cnt.get(x - 1, 0) + cnt[x] * 2 + cnt.get(x + 1, 0)) / 4 for x in cnt}
                thick = [x for x in sm if sm[x] >= max(sm.values()) * .35]
                a0, a1 = min(thick), max(thick)
            each.append((a0, a1, b0, b1))
            x0 = a0 if x0 is None else min(x0, a0)
            x1 = a1 if x1 is None else max(x1, a1)
            h0 = b0 if h0 is None else min(h0, b0)
            h1 = b1 if h1 is None else max(h1, b1)
    if (kind, fx) in MID:
        x0, x1, h0, h1 = [sorted(e[i] for e in each)[len(each) // 2] for i in range(4)]
    print(f'\t["{kind}/{fx}"] = {{ {x0}, {x1}, {h0}, {h1} }},' + (f'  -- seq {SEQ[(kind, fx)]}' if (kind, fx) in SEQ else ''))
    print(f'\t--   TALL ["{kind}/{fx}"] = {{ {", ".join(map(str, tall))} }}')
