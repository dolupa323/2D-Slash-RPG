-- 리틀 리퍼 — 낫. 핵심 장치: 영혼(쓰러뜨리거나 수확 기술을 맞히면 구슬이 몸 둘레를 돈다 · 일부 기술이 태워 쓴다).
--  공방 시험 탭의 dino-workshop/js/lune/kits/reaper.js를 줄마다 옮긴 것. 시험판은 4차까지 다 배운 모습이라 스킬 레벨로 갈리는 곳에만 g.sk(스킬)을 덧붙였다(설계 jobs.js의 글대로):
--   영혼 다섯까지(1차) → 여덟까지(영혼 주머니)
--   혼불(그 전 이름 도깨비불): 2초에 한 번 하나(1차) → 영혼이 많을수록 여러 발 · 넷까지(떼혼불) → 맞은 적에게 3초 동안 붙어 태운다(붙는 불) → 1초에 한 번(원혼)
--  2026-10-31 리퍼 리마스터(그림자 속의 사신 — 끌어모아 베어 쓰러뜨리고 → 넋과 피를 거두고 → 영혼이 가득 차면 사신의 일격): 처치 = 넋 거두기(harvestFx — 넋 · 피가 빨려 든다 ·
--   생기 흡수는 서버가 처치 때만) · 사신의 일격(procs.reap — 서버 room.luau Room:reaperKill) · 이중 낫질 둘째 타 = 끌어당김 · 회전 낫 → 망령 낫 · 단죄 · 대수확에 사신 그림자
--  시험판은 영혼 셋을 갖고 시작한다(보여 주려고) — 게임은 0에서 시작한다.
--  옮기며 바뀐 이름: end → finish · until → till.
local Fx = require(script.Parent.Parent.fx)
local Common = require(script.Parent.common)
local Origin = require(script.Parent.origin) -- 각성기의 뼈대(2026-11-14)
local crescentPts, starPts, poly, disc, oval, line = Fx.crescentPts, Fx.starPts, Fx.poly, Fx.disc, Fx.oval, Fx.line
local dash, buff, coilBind, bindCast = Common.dash, Common.buff, Common.coilBind, Common.bindCast
local floor, sin, cos, min, max, abs, ceil, PI = math.floor, math.sin, math.cos, math.min, math.max, math.abs, math.ceil, math.pi
local COMBAT = require(script.Parent.Parent.data["combat.generated"]) -- 망령 돌진의 레벨마다의 거리(moveCast — 2026-10-25)
local hands, ghostRush, harvestFx, reaperShade, formSlash, drawSoul, summonGhost, sumCount -- (아래 도우미 — 스킬 표보다 먼저 이름만)
-- 2026-12-01 소환 리퍼(사용자 "사신화 자체를 삭제하고 … 소환수를 소환" · "소환수는 … 각각 각자의 공격이 있고 각자의 dps 가 있는거야 … 훨씬 넓은영역을 커버 … 레테라는 직업과 같아" · "소환수 50퍼" ·
--  "그냥 게이지 자체를 없애자 그냥 소환하고 공격하고 그러는 컨셉으로 가자"): 사신 게이지 · 사신화 · 혼불이 없다. 소환수 넷(아래 「소환수 넷」) · 사출기 = 「지목」. 공격 스킬은 그대로.
--  아래의 옛 설명(게이지 · 사신화 · 혼불)은 그 전의 것이다 — 그 코드는 걷었다(formSlash는 늘 아무것도 하지 않는다)
--  2026-10-31 게이지 직업(사용자: "메이플 루미너스 처럼 사신화가 1차부터 있고 사신 게이지가 있어 … 일반스킬이 사신스킬로 바뀌고 성능이 우수해지는거지 … 4차에서 변신하면 광역기 난사하는수준으로"):
--   g.s.gauge = 사신 게이지(서버 sim/kit.luau Kit.gainGauge가 채운다 — 화면은 받아 그린다) · 사신화(rp_form 버프) 동안 등 뒤에 사신 그림자(2026-11-01 몸이 커지던 것을 뺐다) ·
--   기술마다 칠흑의 큰 낫(formSlash) · 맞힐 때마다 그림자 낫(서버 room.luau → procs.shade). 영혼(souls) · 사신의 일격은 뺐다
local function R(v: number): number
	return floor(v + 0.5)
end


local DARK = { w = 0x232931, l = 0x12161c, n = 0x7a1650, d = 0x12161c } -- (n 0xb11fa5 → 0x7a1650 — 2026-12-01 밤 소환수의 색에 맞춰 한 단계 어둡게)

-- (2026-12-01 혼불 wisp · wisps는 걷었다 — 사출기의 자리는 「지목」)
local function advent(g)
	local nSum = sumCount(g)
	local x, y, dir, tone, formed = g.x, g.y - 16, g.dir, g.tone, nSum >= 4 -- 나와 있는 소환수 하나마다 +25%(넷이면 두 배 — 그때 큰 그림 · 2026-12-01 · 그 전: 사신화 중 두 배)
	g.invert(0.1)
	g.shake(8, 0.45)
	g.fx.slash(x, y, dir, 120, -28, 208, tone, { thick = 22, life = 0.42 })
	g.fx.slash(x, y, dir, 84, -20, 200, tone, { thick = 10, life = 0.5 })
	g.fx.shards(x, y, 26, tone, { speed = 200, up = 60, kind = "mix", life = 0.8 })
	if formed then
		reaperShade(g, x - dir * 14, g.y, dir, 0.5, 2)
		g.fx.slash(x, y, dir, 150, -28, 208, DARK, { thick = 26, life = 0.45 })
	end
	for _, m in g.hitAt(x, g.y, 126, 70, 14 * (1 + 0.25 * nSum), { lift = 220 }) do
		g.fx.rise((m.aimX or m.x), m.y - 6, 9, tone, { life = 1.2 })
	end
end

-- 저승문: 허공에 뚫린 검은 구멍(블랙홀) — 둘레가 어두워지고, 칠흑 같은 속을 빛의 테가 두르고, 굵은 소용돌이 팔이 감겨 들며, 사방의 빛줄기와 땅의 돌 부스러기가 휘어 빨려 든다
local function drawGate(ctx, p, tone)
	local t = p.t
	local open, shut = min(1, t * 3), min(1, (p.life - t) * 4)
	local s = (1 - (1 - open) * (1 - open)) * shut
	local x, gy = R(p.x), R(p.y)
	local cy, RR, beat = gy - 31 + R(sin(t * 2.4) * 1.5), R(12 * s), max(0, 1 - (t % 0.5) / 0.22)
	if open < 1 then -- 허공이 세로로 찢기며 열린다
		local h = R(26 * (1 - open))
		ctx:style(tone.w)
		ctx:rect(x - 1, cy - h, 2, h * 2)
		ctx:style(tone.l)
		ctx:rect(x - 2, cy - floor(h / 2), 4, h)
	end
	if s < 0.05 then
		return
	end
	local function put(px, py, w, c)
		if py + w / 2 > gy then
			return
		end
		ctx:style(c)
		ctx:rect(R(px - w / 2), R(py - w / 2), w, w)
	end
	-- 둘레가 어두워지고 자줏빛이 번진다
	ctx:alpha(0.34 * s)
	disc(ctx, x, cy, RR + 17, 0x0b0e13)
	ctx:alpha(0.3 * s)
	disc(ctx, x, cy, RR + 9, tone.d)
	ctx:alpha(0.34 * s)
	disc(ctx, x, cy, RR + 5, tone.n)
	ctx:alpha(1)
	-- 땅에 진 그늘
	ctx:alpha(0.4 * s)
	ctx:style(0x0b0e13)
	ctx:rect(x - 22, gy, 44, 1)
	ctx:rect(x - 15, gy + 1, 30, 1)
	ctx:alpha(1)
	for arm = 0, 5 do -- 소용돌이: 굵은 팔 셋 + 사이의 어두운 팔 셋(끊기지 않게 한 점씩 이어 찍는다)
		local main = arm % 2 == 0
		local n = if main then 60 else 40
		local r, a = RR + 1, -t * (if main then 3.6 else 2.7) + arm * 1.0472
		for j = 0, n - 1 do
			local u = j / n
			local w = if main then (if u < 0.4 then 3 else 2) else (if u < 0.65 then 2 else 1)
			local c = if main then (if u < 0.16 then tone.w elseif u < 0.42 then tone.l elseif u < 0.75 then tone.n else tone.d) else (if u < 0.3 then tone.n else tone.d)
			put(x + cos(a) * r, cy + sin(a) * r, w, c)
			a += 1.05 / r
			r += 0.3 * s
		end
	end
	for i = 0, 13 do -- 빨려 드는 빛줄기: 중심을 향해 곧게, 가까울수록 굵고 밝다(둘레를 따라 늘어서지 않게 한다)
		local raw = t * 0.9 + i * 0.0714 + (i % 3) * 0.13
		local u, a0 = raw % 1, i * 2.4 + floor(raw) * 1.7
		local function pos(v)
			local r, a = RR + 3 + (1 - v) * (1 - v) * 44, a0 + v * 0.7
			return x + cos(a) * r, cy + sin(a) * r
		end
		local x0, y0 = pos(u)
		local x1, y1 = pos(min(1, u + 0.05))
		if u < 0.2 or y0 > gy - 1 or y1 > gy - 1 then
			continue
		end
		line(ctx, x0, y0, x1, y1, if u < 0.45 then tone.n elseif u < 0.75 then tone.l else tone.w, 2)
	end
	for i = 0, 6 do -- 땅에서 떠올라 빨려 드는 돌 부스러기
		local u, sx = (t * 0.55 + i / 7) % 1, x + (((i * 37) % 61) - 30)
		local w = if u < 0.6 then 2 else 1
		ctx:style(if i % 2 == 1 then 0x2f3742 else 0x56657a)
		ctx:rect(R(sx + (x - sx) * u * u), R(gy - 2 - u * u * (gy - cy - RR)), w, w)
	end
	-- 빛의 테와 칠흑 같은 속
	disc(ctx, x, cy, RR + 2, tone.n)
	disc(ctx, x, cy, RR + 1, tone.w)
	disc(ctx, x, cy, RR, 0x07090d)
	if beat > 0 then -- 맥박(0.5초마다 끌어당기며 친다): 테가 한 번 부푼다
		local r = RR + 3 + (1 - beat) * 6
		ctx:alpha(beat)
		local a = 0
		while a < 6.2832 do
			put(x + cos(a) * r, cy + sin(a) * r, 2, if beat > 0.5 then tone.w else tone.l)
			a += 0.9 / r
		end
		ctx:alpha(1)
	end
end

-- 백귀야행(4차 광역기 · 다시 쓰기 12초 · 맵 전체 — 2026-10-24 사용자 "무니, 리븐 광역기 만든것처럼 엑시온, 리퍼, 살라맨더 4차 스킬포인트 조정해서 그 빈포인트로 투자하는 완전 멋진 광역기만들자"):
--  낫을 치켜들면(skill 동작) 망령 열여섯이 몸에서 쏟아져 양쪽 화면 끝까지 물결치며 날아간다(둥근 머리 · 꼬리 셋 · 검은 눈 — 하나씩 높이 · 빠르기 · 너울이 다르다).
--  망령이 지나가는 차례로 적마다 할퀸 자국 셋이 나고 흰 영혼이 뽑혀 나와 리퍼에게 휘어 날아와 스민다. 판정은 쓰는 순간 한 번: 맵의 모든 적.
--  이름 · 모양 · 숫자는 제가 정한 것(사신 강림의 겹 초승달 · 단죄의 떨어지는 낫과 겹치지 않게 「망령 떼」로)
local PARADE_N, PARADE_SPEED, PARADE_LIFE = 16, 760, 0.8
local EYE = 0x141a26
local function ghostAt(gh, t: number)
	return gh.x0 + gh.side * gh.speed * t, gh.y0 - gh.alt + sin(t * gh.freq + gh.ph) * gh.amp
end
local function drawGhost(ctx, gh, t: number, tone)
	local x, y = ghostAt(gh, t)
	for j = 3, 1, -1 do -- 꼬리(뒤로 갈수록 작고 어둡다)
		local tx, ty = ghostAt(gh, max(0, t - j * 0.025))
		disc(ctx, tx, ty + 1, max(1, gh.r - j), if j == 3 then tone.d else tone.n)
	end
	disc(ctx, x, y, gh.r + 1, tone.n)
	disc(ctx, x, y, gh.r, tone.w)
	ctx:style(EYE)
	ctx:rect(R(x) - 2, R(y) - 1, 1, 2)
	ctx:rect(R(x) + 1, R(y) - 1, 1, 2)
end
local function parade(g)
	local x0, y0, tone = g.x, g.y - 18, g.tone
	g.shake(3, 0.3)
	local ghosts = {}
	for i = 1, PARADE_N do
		ghosts[i] = { x0 = x0, y0 = y0, side = if i % 2 == 0 then 1 else -1, delay = (i - 1) * 0.022, speed = PARADE_SPEED * (0.8 + g.rnd() * 0.4), alt = g.rnd() * 50 - 10, amp = 4 + g.rnd() * 8, freq = 12 + g.rnd() * 8, ph = g.rnd() * 6.28, r = 3 + floor(g.rnd() * 3) }
	end
	local life = PARADE_LIFE + 0.4
	g.fx.add(life, function(ctx, k)
		local t = k * life
		for _, gh in ghosts do
			local lt = t - gh.delay
			if lt > 0 and lt < PARADE_LIFE then
				ctx:alpha(if lt < PARADE_LIFE - 0.15 then 1 else (PARADE_LIFE - lt) / 0.15)
				drawGhost(ctx, gh, lt, tone)
			end
		end
		ctx:alpha(1)
	end)
	-- 판정은 여기 한 번: 맵의 모든 적 — 할퀸 자국 · 뽑혀 나오는 영혼은 망령이 지나가는 차례로
	for _, m in g.mobs() do
		g.hurt(m, 12, { stop = 0.08 })
		local mx, my = (m.aimX or m.x), m.y - (m.h or 16) / 2 - 2
		g.after(min(0.6, abs(mx - x0) / PARADE_SPEED + 0.05), function()
			for i = -1, 1 do
				g.fx.cut(mx + i * 4, my, 20, 65, tone, { th = 2, life = 0.2, delay = (i + 1) * 0.03 })
			end
			local hx, hy = g.x, g.y - 20
			g.fx.add(0.55, function(ctx, k) -- 영혼: 적에게서 흰 구슬이 솟았다가 리퍼에게로 휘어 날아온다
				local e = k * k
				local px, py = mx + (hx - mx) * e, my - 30 * sin(k * PI) + (hy - my) * e
				disc(ctx, px, py, 3, tone.n)
				disc(ctx, px, py, 2, tone.w)
			end)
		end)
	end
	g.after(0.7, function()
		g.fx.ring(g.x, g.y, 4, 40, tone, { squash = 0.35, back = true, life = 0.4 })
		g.fx.aura(g.x, g.y, tone, { r = 14, h = 30 })
	end)
end

-- 그림자 흡혈(3차 사냥기 — 2026-11-03 사용자 "그냥 큰 낫의 날이 좌우로 하나씩 해서 플레이어 중간으로 쓸어오는식으로" · 그 전 S312 ~ S314: 사슬낫(던져 붙잡아 끌어오기)):
--  양옆(176도트)에 큰 낫날이 하나씩 솟아(0 ~ 0.1) → 리퍼 쪽 가운데로 쓸어 온다(0.1 ~ 0.34 · 갈수록 빠르게 · 빠르기 줄을 끄는 장) → 가운데에서 만나 번쩍(0.34) → 부서진다.
--  그림 = Codex가 그린 장면을 점으로 옮긴 것(공방 assetpack/lune/fx/raw_rp_reap.png → fx/reaper_reap.png · tools/build_lune_reaper_sickle.py reap 8 — 한 점 = 받은 그림 8화소 · 낫날 42도트) ·
--  코드로 그리는 것은 없다 — 받은 장면을 자리 · 때에 맞춰 찍기만 한다(오른쪽 날은 그린 그대로 왼쪽으로 · 왼쪽 날은 뒤집는다). 맞은 적의 번쩍임 = 사슬낫 때 받은 그림(fx/reaper_sickle.png의 bite).
--  판정: 한 번(단타 — 쓸어 오는 도중 0.18초) · 양옆 196 · 위 64 · 아래 32 · 12마리까지 · 끌어 모으기(gather — 제 발판 안에서 리퍼 쪽으로(2026-11-05 — 그 전: 지형과 상관없이) · 보스는 빼고 · 서버 Room:pullMob —
--   2026-11-03 사용자 "일반몬스터는 지형상관없이 쫙 끌려와야"). 때 · 크기는 제가 정한 것
--  공방 kits/reaper.js와 줄마다 같다. 장(공방 fx/reaper_reap.json · reaper_sickle.json): { x, y, w, h, 기준 x, 기준 y } — 기준 = 칸 가운데
local RP = {
	rise = { 0, 0, 33, 45, 15, 24 },
	blade = { 34, 0, 35, 42, 16, 22 },
	rush = { 70, 0, 41, 43, 20, 24 },
	shatter = { 112, 0, 33, 30, 16, 19 },
	clash = { 146, 0, 31, 47, 15, 26 },
}
local BITE = { { 218, 0, 13, 14, 6, 8 }, { 232, 0, 34, 32, 18, 18 }, { 267, 0, 29, 24, 15, 14 } }
local REAP = { from = 176, to = 16, life = 0.5, rise = 0.1, sweep = 0.34, hitAt = 0.18, high = 21, reach = 196, up = 64, down = 32, pull = 800, targets = 12 }
-- 피 줄기(넋 거두기 — 처치): 리퍼의 색 한 벌
local BLOOD = { w = 0xffffff, l = 0xff3e9f, n = 0xb11fa5, d = 0x7a1650 } -- (2026-12-01 밤 소환수의 색에 맞춰 한 단계 어둡게 — 그 전 ff7ea2 · ff3e9f · b11fa5)
-- 장 하나를 기준점 (x, y)에 찍는다 · flip = 기준점에서 좌우로 뒤집는다(왼쪽의 날)
local function blitF(ctx, img, f, x: number, y: number, flip: boolean, alpha: number?)
	if img then
		ctx:blit(img, f[1], f[2], f[3], f[4], R(x), R(y), -f[5], -f[6], flip, 1, alpha or 1)
	end
end
-- 그때 t(초)의 날: d = 리퍼에게서의 거리 · f = 장 · a = 보이는 정도
local function reapAt(t: number)
	if t < REAP.rise then
		return { d = REAP.from, f = RP.rise, a = t / REAP.rise }
	elseif t < REAP.sweep then
		local u = (t - REAP.rise) / (REAP.sweep - REAP.rise)
		return { d = REAP.from - (REAP.from - REAP.to) * u * u, f = if u < 0.2 then RP.blade else RP.rush, a = 1 }
	end
	return { d = REAP.to, f = RP.shatter, a = max(0, 1 - (t - REAP.sweep) / (REAP.life - REAP.sweep)) }
end
-- 참수의 그림(2026-12-02 사용자 "지금 리퍼 4차 보스기 왜 옛날버전이야?" → "맞는데 등뒤사신은없애고 적용하면된다" — 공방 kits/reaper.js의 참수와 같다):
--  타마다 적의 머리 위에서 발밑으로 가늘게 내려긋는 세 줄(모음의 rq_behead — 10장 · 1초에 15장) · 자리는 앞 18 · 96 · 56(판정 앞 160 안) · 셋째 타에 아주 약한 흔들림(주력기 — 1).
--  그 전(11-10 ~ 12-02): 처음 대수확의 납작한 초승달(fx.slash) — 그 코드는 git 4ab3687의 이 자리. 공방의 「둘째 타 뒤 등 뒤의 큰 사신 그림자」는 사용자가 뺐다
local BEHEAD = { at = { 18, 96, 56 }, n = 10, fps = 15 }
local function beheadFx(g, i: number)
	local x, y, dir = g.fwd(BEHEAD.at[i + 1]), g.y, g.dir
	g.shot({ x = x, y = y, life = BEHEAD.n / BEHEAD.fps, draw = function(_ctx, q)
		if g.spriteOf then
			g.spriteOf("rq_behead", "play", min(BEHEAD.n - 1, floor(q.t * BEHEAD.fps)), R(q.x), R(q.y), dir)
		end
	end })
	if i == 2 then
		g.shake(1, 0.14)
	end
end
-- 맞은 적의 번쩍임(3장 — 0.05초씩)
local function bite(g, x: number, y: number, flip: boolean)
	g.fx.add(0.15, function(ctx, k)
		blitF(ctx, g.art.rp_sickle, BITE[min(3, floor(k * 3) + 1)], x, y, flip)
	end)
end
-- 피 줄기: 적의 몸 → 리퍼의 가슴으로 휘어 드는 핏방울 셋(지나온 길이 이어진 띠) — 넋 거두기(처치)가 쓴다
local function drawSiphon(ctx, x0: number, y0: number, x1: number, y1: number, k: number)
	local cx, cy = (x0 + x1) / 2, min(y0, y1) - 26
	local function at(u: number): (number, number)
		return (1 - u) * (1 - u) * x0 + 2 * (1 - u) * u * cx + u * u * x1, (1 - u) * (1 - u) * y0 + 2 * (1 - u) * u * cy + u * u * y1
	end
	for i = 0, 2 do
		local u = max(0, min(1, (k - i * 0.12) / 0.62))
		if u > 0 and u < 1 then
			for j = 8, 1, -1 do -- 이어진 띠
				local ax, ay = at(max(0, u - j * 0.035))
				local bx, by = at(max(0, u - (j - 1) * 0.035))
				line(ctx, ax, ay, bx, by, if j > 4 then BLOOD.d else BLOOD.n, 1)
			end
			local px, py = at(u)
			disc(ctx, px, py, 2, BLOOD.n)
			ctx:style(BLOOD.l)
			ctx:rect(R(px), R(py) - 1, 1, 1)
		end
	end
end
-- 대수확(4차 사냥기 — 2026-11-03 사용자 "4차 사냥기도 플레이어 중심 사거리로 사신이 멋지게 세로로 베어내는 스킬로 바뀌어야해 그래서 3차사냥이고 모아서 4차사냥기로 한번에 처리하는 구조로" →
--  "사신이펙트도 조금만더 연하게 그리고 크기가 크고 베어내는 이펙트도 있으면서 연기는 좀 불규칙하게 전면으로 휘날리는느낌 그리고 스킬 이펙트 크기로 범위를 어림잡을수있어야함" →
--  "아니 이런게아니고 사신이뒤에서 베는모션을하고 사라지고 베이는 모션이 나오면서 다다다다 이런식이야" → "사신형태 이거아니야 원래 다른스킬들이랑 사신이펙트 다르잖아 그리고 4차 베어내는 이펙트 둥근거 쓰지마" → "pixelfx써보자" →
--  "손톱효과 만 남기고 다른 이상한 베어내는것처럼 넣은효과는 빼고 손톱효과를 조금 얇게 만들수있나? 그리고 손톱효과를 블랙+핑크 색깔로"):
--  그림자 흡혈이 리퍼 코앞에 모은 적을 한 번에 벤다.
--  ① 사신 그림자 — 다른 스킬(사신의 일격 · 단죄 · 사신화)과 같은 모습: 리퍼의 베는 동작(dslash)을 칠흑으로(reaperShade와 같다) · 세 배 크기로 리퍼 등 뒤(18)에 ·
--     0 ~ 6째 장을 0.05초씩(젖힘 → 3째 장에 벤다 → 거둠 — 9째 장의 둥근 큰 휘두름은 쓰지 않는다) · 진하기 0.7(다른 스킬의 0.85보다 연하게) · 0.25초부터 사라진다 · 캐릭터 뒤(그림자 층).
--  ② 베이는 자국(캐릭터 앞): 사신이 베는 순간(0.15 — 한 번 친다)부터 0.045초마다 여덟 번(4차 피해 숫자 줄 여덟과 같은 박자) — 판정(양옆 120 · 위 80)을 여덟 칸으로 나눈 자리를
--     뒤섞은 차례로 하나씩(칸 안에서 조금씩 · 높이 12 ~ 72) — 터지는 자리로 범위를 어림잡는다. 자국 = 손톱 할퀴기 하나(pixelfx github.com/patch-gg/pixelfx · MIT의 melee/claw-swipe를
--     고친 우리 것 lune/reaper-claw — 굵기 0.6배 · 검정 + 분홍 · 빛무리 없이 · 아홉 장 · 1초에 15장 = 0.6초 — 분홍으로 그어져 → 검게 식어 → 점선 흉터로 사라진다) · 아무렇게나 뒤집는다.
--     (그 전 같은 날: X 베기(melee/double-slash)도 섞었다 — "이상한 베어내는것처럼 넣은효과는 빼고")
--  ③ 날리는 연기(캐릭터 앞 · 옅게 0.55): 사신이 사라지기 시작할 때(0.25) 사신의 몸 둘레(앞뒤 40 · 높이 10 ~ 60)에서 다섯 자락이 저마다 늦게(0 ~ 0.15초) 앞쪽 위로 날아간다.
--  그림: 사신 = 리퍼의 동작 그림 그대로(따로 그린 것이 없다) · 자국 = pixelfx(공방 vendor/pixelfx — tools/build_lune_pfx.py harvest5 → fx/reaper_harvest5.png · 1초에 15장) ·
--  연기 = Codex(raw_rp_harvest2b.png 아래 칸 — fx/reaper_harvest4.png에서 그대로). 그 전(같은 날 · 쓰지 않는다): Codex로 그린 큰 사신(fx/reaper_harvest.png · 2 · 3) · Codex 자국(fx/reaper_harvest4.png).
--  판정: 한 번(0.15초) · 리퍼를 가운데로 양옆 120 · 위 80 · 아래 8 · 15마리까지(그림자 흡혈이 모은 12마리를 한 번에). 크기 · 때 · 진하기 · 자국과 연기의 수 · 자리 · 빠르기는 제가 정한 것
--  공방 kits/reaper.js와 줄마다 같다. 장(공방 fx/reaper_harvest5.json): { x, y, w, h, 기준 x, 기준 y } — 자국 = 그 효과의 장들을 덮는 네모의 가운데 · 연기 자락 = 칸 가운데
local CUT = { { { 358, 39, 1, 1, 0, 0 }, { 213, 0, 21, 35, 4, 18 }, { 0, 0, 36, 38, 10, 18 }, { 90, 0, 40, 37, 14, 18 }, { 131, 0, 46, 37, 20, 20 }, { 37, 0, 52, 38, 26, 20 }, { 178, 0, 34, 37, 8, 20 }, { 235, 0, 25, 31, 0, 20 }, { 261, 0, 24, 31, -2, 20 } } } -- 베이는 자국(우리 할퀴기 — pixelfx lune/reaper-claw) x 아홉 장
local WISP = { { { 66, 39, 30, 14, 14, 7 }, { 320, 0, 58, 16, 28, 8 }, { 190, 39, 46, 9, 24, 4 } }, { { 286, 0, 33, 19, 15, 10 }, { 0, 39, 65, 15, 32, 7 }, { 237, 39, 63, 8, 32, 3 } }, { { 156, 39, 33, 12, 17, 6 }, { 97, 39, 58, 13, 30, 6 }, { 301, 39, 56, 8, 28, 3 } } } -- 연기 자락 셋 x 세 걸음(뭉침 → 늘어나 말림 → 흩어짐)
local HARV = {
	shade = 3, back = 18, frames = 7, step = 0.05, alpha = 0.7, fade = 0.25, hit = 0.15, reach = 170, up = 90, down = 8, targets = 15, -- (2026-12-01 밤 사용자 "대수확 범위가 좀더 넓었으면" — 좌우 120 → 170 · 위 80 → 90)
	cuts = 8, every = 0.045, fps = 15, cutSpread = 115, cutLow = 12, cutHigh = 72, wisps = 5, wispBack = 40, wispLow = 10, wispHigh = 60, late = 0.15,
	drift = { 25, 50 }, climb = { 8, 20 }, wispLife = { 0.5, 0.7 }, haze = 0.55,
}
-- 대수확 = 중력장(2026-12-01 밤 S567 — 사용자 "4차 사냥스킬 대수확좀 어떻게 바꾸자" → "중력장으로" → "중력장만쓸것"):
--  그림 = 공방 VFX 모음의 rq_gravity(Codixel · tools/build_lune_reaper_vfx.mjs — 238x91 · 열두 장 · 1초에 16장 · 리퍼의 색): 판정의 테두리에서 세모들이 소용돌이쳐 빨려 들고
--  칠흑의 핵이 자라 → 다섯째 장(0.31초)에 짓눌러 터지며 납작한 고리가 판정 끝까지 퍼진다. 그 전의 사신 그림자 · 베이는 자국 여덟 · 날리는 연기는 뺐다.
--  판정: 좌우 170 · 위 90 · 아래 8 · 15마리 · 한 번(같은 날 넓힘 — 그 전 120 · 80) · 때 0.15 → 0.31초(짓누르는 장). 공방 js/lune/kits/reaper.js harvest와 같다.
local GRAV = { at = 0.31, n = 12, fps = 16 }
local function harvest(g)
	local x, gy, dir = g.x, g.y, g.dir
	g.shot({ x = x, y = gy, life = GRAV.n / GRAV.fps, draw = function(_ctx, q) -- 중력장(리퍼를 가운데로 — 소환수의 공격 그림과 같은 틀 g.spriteOf)
		if g.spriteOf then
			g.spriteOf("rq_gravity", "play", min(GRAV.n - 1, floor(q.t * GRAV.fps)), R(q.x), R(q.y), dir)
		end
	end })
	g.after(GRAV.at, function() -- 짓누르는 순간 한 번 친다 — 리퍼 둘레의 적을 한 번에
		local hs = g.hit(-HARV.reach, HARV.reach, HARV.up, HARV.down, 18, { stop = 0.08, targets = HARV.targets })
		g.shake(2, 0.15)
		for k = 1, min(3, #hs) do
			harvestFx(g, hs[k], false) -- 맞은 적의 넋이 빨려 든다(셋까지)
		end
	end)
end
function hands(g)
	-- 2026-11-23 사용자 "스킬스펙은 그대로인데 이제 이펙트 퀄리티좀 올리자" → "우리 도구들 … 이용해서 다듬으라는거야" → "원래 슬래시모양이 양쪽에서 쾅쾅 가운데로 모이는건데" → "가루튀는거 없애" → "좋다 이거 이펙트 바로 게임에 반영하고":
	--  구성은 그대로 — 세로로 선 초승달 낫날이 양옆(176)에 서고(0 ~ 0.10초) → 가운데로 쓸어 와(~ 0.34초 · 잔상 둘) → 가운데에서 부딪혀(세로 번쩍임) 세모 조각으로 부서진다(~ 0.62초).
	--  그림 = pixelfx로 뽑은 우리 효과(공방 vendor/pixelfx/src/fx/lune/rp-reap.js → tools/build_lune_pfx.py char rp_reap → 그림판의 동작 pfx_rp_reap · 1초에 30장 · 20장) — 한쪽 그림을 좌우로 한 번씩 튼다.
	--  그 전의 Codex 낫날(g.art.rp_reap) · 맞은 적의 별 번쩍임(bite)은 여기서 쓰지 않는다. 공방 js/lune/kits/reaper.js의 hands와 같다.
	local x, gy = g.x, g.y
	g.play("pfx_rp_reap", "play", x, gy, 1, {})
	g.play("pfx_rp_reap", "play", x, gy, -1, {})
	g.after(REAP.hitAt, function() -- 한 번 친다(단타) — 쓸어 오며 리퍼 코앞으로 끌어당긴다
		local hit = g.hit(-REAP.reach, REAP.reach, REAP.up, REAP.down, 12, { pull = REAP.pull, gather = true, stop = 0.06, targets = REAP.targets })
		g.shake(2, 0.12)
		local _ = hit -- (맞은 적마다의 별 번쩍임은 뺐다 — 공통의 맞는 표시는 그대로)
	end)
end

-- 망령 돌진(3차 이동기 — 2026-10-25 사용자 "리퍼도 망령돌진 일반 이동기로 변경하고 사냥기 추가하자 리븐작업한것처럼"): 피해는 없다(리븐 연쇄 순보와 같게 — 마스터 5 · 다시 쓰기 5초 · 공중에서도).
--  유령처럼 몸이 비치며 앞으로 미끄러진다 — 한 번의 텔레포트(2026-12-27 S869: g.blink — 그 전에는 아주 짧은 순간이동 steps번이라 사이의 것에 맞았다)를 steps번에 나눠 그린다(0.03초마다 · 지나는 자리마다 잔상) · 바닥을 긁는 자국 · 끝에서 작은 영혼 불씨. 거리(모두 합친 것)는 스킬 레벨마다(공방 combat.js의 MOVECAST → moveCast.dist)
function ghostRush(g)
	local mc = COMBAT.moveCast and COMBAT.moveCast.rp_drag
	local steps = if mc then mc.steps else 6
	local total = if mc then mc.dist[math.clamp(g.sk("rp_drag"), 1, #mc.dist)] else 90
	local tone = g.tone
	local from, to = g.blink(total, steps, 0.03) -- 몸은 여기서 한 번에(텔레포트 — 사이의 것에 맞지 않는다: S869) · 아래는 지나는 자리의 그림
	for i = 0, steps - 1 do
		g.after(i * 0.03, function()
			local x0, x1, y = from + (to - from) * i / steps, from + (to - from) * (i + 1) / steps, R(g.y) - 1
			g.ghost(nil, x0)
			g.fx.add(0.4, function(ctx, k) -- 바닥을 긁는 자국
				ctx:style(if k < 0.4 then tone.l else tone.n)
				ctx:rect(R(min(x0, x1)), y, max(1, R(abs(x1 - x0))), 1)
			end, { back = true })
		end)
	end
	g.after(steps * 0.03, function()
		g.fx.shards(to, g.y - 10, 5, tone, { kind = "dot", up = 40, speed = 30, life = 0.35 })
	end)
end
-- ---------- 2026-10-31 리퍼 리마스터의 그림(공방 kits/reaper.js와 같다) ----------
-- 넋: 꼬리 긴 분홍 불꽃 — 머리(분홍 · 가운데 흰 점 · 위로 밝은 끝) · 지나온 자리(어두운 분홍 → 분홍 → 밝은 분홍)
function drawSoul(ctx, x: number, y: number, trail, tone)
	for i, p in trail do
		ctx:style(if i <= 2 then tone.d elseif i <= 4 then tone.n else tone.l)
		local sz = if i <= 3 then 1 else 2
		ctx:rect(R(p[1]) - floor(sz / 2), R(p[2]) - floor(sz / 2), sz, sz)
	end
	disc(ctx, x, y, 2, tone.n)
	ctx:style(tone.w)
	ctx:rect(R(x), R(y), 1, 1)
	ctx:style(tone.l)
	ctx:rect(R(x), R(y) - 2, 1, 1)
end
-- 넋 거두기(사용자: "피흡도 처치시 흡혈로 해서 … 이펙트도 멋지게 기존 이펙트랑 잘어우러지고"): 쓰러진 적의 몸에서 넋이 빠져나와 위로 떠올랐다가(0.3) 리퍼의 가슴으로 휘어 들고,
--  blood면 그 곁으로 핏방울 셋이 그림자 흡혈과 같은 핏빛 줄기로 따라 든다 → 닿는 순간 가슴에 핏빛 고리 · 분홍 알갱이(되찾은 체력 · 영혼 하나). 대수확은 넋만(blood = false)
function harvestFx(g, m, blood: boolean)
	local tone = g.tone
	local mx, my = (m.aimX or m.x), m.y - m.h - 10
	local trail = {}
	g.fx.ring(mx, my, 2, 9, if blood then BLOOD else tone, { life = 0.2 })
	if blood then
		g.fx.shards(mx, my, 4, BLOOD, { kind = "dot", speed = 50, up = 40, life = 0.3 })
	end
	g.fx.add(0.6, function(ctx, k)
		local px, py, sy = g.x, g.y - 14, my - 16
		local x, y
		if k < 0.3 then
			local u = k / 0.3
			x, y = mx + sin(u * 6) * 1.5, my - 16 * u
		else
			local u = (k - 0.3) / 0.7
			local cx, cy = (mx + px) / 2, min(sy, py) - 24
			x = (1 - u) * (1 - u) * mx + 2 * (1 - u) * u * cx + u * u * px
			y = (1 - u) * (1 - u) * sy + 2 * (1 - u) * u * cy + u * u * py
		end
		table.insert(trail, { x, y })
		if #trail > 6 then
			table.remove(trail, 1)
		end
		drawSoul(ctx, x, y, trail, tone)
	end)
	if blood then
		local px0, py0 = g.x, g.y - 14
		g.fx.add(0.45, function(ctx, k)
			drawSiphon(ctx, mx, my, px0, py0, k)
		end, { delay = 0.1 })
	end
	g.after(0.58, function()
		if blood then
			g.fx.pop(g.x, g.y - 14, BLOOD, { r = 5 })
		end
		g.fx.shards(g.x, g.y - 14, 4, tone, { kind = "dot", up = 30, speed = 30, life = 0.3 })
	end)
end
-- 사신 그림자: 리퍼의 베는 동작(dslash)을 칠흑으로 — (x, y)에 face쪽을 보고 life초 동안 프레임 from부터(사신의 일격 · 단죄 · 대수확)
function reaperShade(g, x: number, y: number, face: number, life: number, from: number)
	g.shot({ x = x, y = y, life = life, draw = function(_ctx, p)
		local f = min(9, from + floor(p.t / 0.05))
		g.sprite("dslash", f, p.x, p.y, face, { color = 0x12161c, alpha = 0.85 * min(1, (p.life - p.t) * 5, p.t * 12 + 0.3) })
	end })
end
-- 사신 기술(사신화 동안 — 2026-10-31 게이지 직업): 그 기술의 앞에 칠흑의 큰 낫(굵은 초승달 · 가운데 분홍 날) — len = 그 기술이 닿는 길이(도트)
function formSlash(g, len: number)
	if not g.has("rp_form") then
		return
	end
	g.fx.slash(g.fwd(2), g.y - 12, g.dir, len * 0.6, -45, 75, DARK, { thick = 16, life = 0.3 })
	g.fx.slash(g.fwd(2), g.y - 12, g.dir, len * 0.5, -35, 65, g.tone, { thick = 4, life = 0.32 })
	g.fx.shards(g.fwd(len * 0.4), g.y - 14, 6, g.tone, { kind = "mix", speed = 90, life = 0.35 })
end
local RIM = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
-- 망령의 몸(소환 망령): 그 동작의 장을 분홍 테두리(사방 한 점) 위에 칠흑으로 — 어두운 땅 · 몬스터 위에서도 보이게
local function rimSprite(g, clip: string, f: number, x: number, y: number, face: number, a: number)
	for _, o in RIM do
		g.sprite(clip, f, x + o[1], y + o[2], face, { color = 0xff3e9f, alpha = a * 0.75 })
	end
	g.sprite(clip, f, x, y, face, { color = 0x12161c, alpha = a })
end

-- ---------- 소환수 넷(2026-12-01 소환 리퍼 — 공방 js/lune/kits/reaper.js의 SUMMON · roamGhost와 같다 · 수는 공방 combat.js의 PLACED) ----------
--  두건 쓴 눈 rp_form(눈빛 탄) · 외눈 까마귀 rp_wisp2(관통 찌르기) · 망령 기사 rp_ghost(초승달 베기) · 망령 군주 rp_ghost2(쌍고리 파동) — 이름표는 그대로 두고 뜻만 바꿨다(저장된 스킬 포인트).
--  저마다 스스로 넓게 흩어져 싸운다: sight 안의 적을 찾아 날아가(높이를 가리지 않는다) range 안에서 제 공격 · 서로 다른 적을 맡는다 · 「지목」(사출기)을 켜 두면 리퍼가 마지막으로 친 적을 모두가 먼저 ·
--  적이 없으면 리퍼 둘레 ±wander를 떠돈다 · leash보다 멀어지면 돌아온다. 치는 것은 서버가 정한다(sim/room.luau stepPlaced) — 서버가 친 때(procs.summon의 o.sum = 어느 소환수) 그 소환수가 그 적에게 제 공격을 그린다.
--  어느 소환수가 나와 있는가도 서버가 알린다(Sums → 아래 syncSums): 맵을 옮겨도 · 쓰러졌다 일어나도 · 남의 화면에서도 그 표에 맞춘다.
--  그림 = 공방 fx/reaper_eye(Codex 시안 → 점 → 동작: rs_eye · rs_raven · rs_knight · rs_lord · 서 있기와 치기 = Aether로 온몸을 새로 그린 장 2026-12-12 S731) · 공격 = 사용자가 고른 VFX(rq_eyeshot · rq_pierce · rq_crescent · rq_twinring)
local SUM_IDS = { "rp_form", "rp_wisp2", "rp_ghost", "rp_ghost2" }
local SUM = {}
for _, id in SUM_IDS do
	SUM[id] = COMBAT.placed[id]
end
-- 치는 동작의 길이 = 장 수 ÷ 1초의 장 수(설계 PLACED의 atkN · atkFps — 0.57 ~ 0.79초 · 2026-12-12 S731). 치는 순간 멈추는 것은 전과 같이 SUM_HOLD초 — 남은 동작은 다음 적에게 떠가면서 잇는다(서버의 소환수는 멈추지 않는다: 오래 멈추면 자리가 어긋난다)
local SUM_HOLD = 0.34
local function sumSw(S): number
	return S.atkN / S.atkFps + 0.007
end
-- 패시브의 그 값 x 배운 세기(화면의 어림 — 진짜는 서버 sim/kit.luau · 레벨 1에서 0.7 · 마스터에서 1)
local function passK(g, id: string, key: string): number
	local def, lv = COMBAT.passive[id], g.sk(id)
	if not def or lv <= 0 then
		return 0
	end
	return (def.fx[key] or 0) * (0.7 + 0.3 * (if def.max > 1 then (lv - 1) / (def.max - 1) else 1))
end
local function sumOf(g, id: string)
	for _, p in g.s.ghosts or {} do
		if p.kind == id and p.t < p.life then
			return p
		end
	end
	return nil
end
-- ---------- 소환수 합체(사신의 시간 — 2026-12-21 S833 사용자 "그냥 데미지 올라가는게 아니라 소환되어있던 모든 소환수가 합체해서 가장강한 소환수를 극딜시간동안 소환해서 딜하는걸로") ----------
--  「사신의 시간」이 걸려 있는 동안 나와 있는 소환수가 한 몸이 된다: 하나(lead)만 움직이고 나머지는 그 자리로 날아들어 사라진다 · 그 자리에 합쳐진 몸(설계 BUFFS.rp_hour.body)을 그린다 ·
--  저마다의 공격은 제 사이대로 그 몸에서 나간다(서버 sim/room.luau stepPlaced의 fuse가 친다 — 까마귀는 꿰뚫고 지나가지 않는다). 버프가 끝나면 그 자리에서 다시 넷으로 흩어진다.
--  합쳐진 몸의 모습 = 사자 같은 검은 짐승(그림판 rs_beast · 102 x 99점 · 1배 — 사용자가 후보 6번을 고름 "사자같은 검은짐승으로하자" · "거대하고 멋지게": 넷을 이어 붙인 것이 아니라 전혀 다른 소환수 하나 · 공방 fx/reaper_fuse/). lead는 한 번 정하면 그 소환수가 사라질 때까지 그대로(서버와 같은 셈)
local FUSE = COMBAT.buffs.rp_hour.fx.body
local FUSE_IN = 0.25 -- 날아들어 합쳐지는 초(제가 정한 것)
local function fuseSw(): number
	return FUSE.atkN / FUSE.atkFps + 0.007
end
local function fuseOf(g)
	local st = g.s
	if st.fuseAt == g.clock then
		return st.fuse
	end
	st.fuseAt = g.clock
	local was = st.fuse
	local lead, first, reach = nil, nil, math.huge
	if g.has("rp_hour") then
		for _, p in st.ghosts or {} do
			if p.t < p.life then
				local S = SUM[p.kind]
				if S.range < reach then
					reach, first = S.range, p
				end
				if was and p == was.lead then
					lead = p
				end
			end
		end
	end
	if not first then
		if was and was.lead then -- 합체가 풀렸다: 그 자리에서 기운이 터지고 다시 흩어진다(리퍼의 소환과 같은 부품)
			g.fx.aura(was.lead.x, was.lead.y, g.tone, { r = 16, h = 34 })
			for _, p in st.ghosts or {} do
				p.fz = 0
			end
		end
		st.fuse = nil
		return nil
	end
	local f = was
	if not f then
		f = { at = g.clock, sw = 0 }
		st.fuse = f
		local at = first
		g.fx.aura(at.x, at.y, g.tone, { r = 22, h = 44 }) -- 합쳐지는 순간(리퍼의 소환과 같은 부품: 기운 + 솟는 넋)
		g.fx.rise(at.x, at.y, 14, g.tone, { w = 26 })
	end
	f.lead, f.reach = lead or first, reach
	return f
end
-- 나와 있는 소환수의 수(서버 = sim/caster.luau가 g.s.sumN으로 준다 · 화면 = 제 소환수를 센다)
function sumCount(g): number
	if g.s.sumN ~= nil then
		return g.s.sumN
	end
	local n = 0
	for _, p in g.s.ghosts or {} do
		if p.t < p.life then
			n += 1
		end
	end
	return n
end
local function roamSummon(g, p, dt: number, f: any?)
	local S = SUM[p.kind]
	p.sw = max(0, p.sw - dt)
	local speed, reach = S.speed, S.range
	if f then -- (합쳐진 몸 — S833: 서버 Room:roam의 fuse와 같은 셈)
		speed, reach, p.dashT = FUSE.speed, f.reach, 0
		f.sw = max(0, f.sw - dt)
	end
	if (p.dashT or 0) > 0 then -- (까마귀: 꿰뚫고 지나가는 중)
		p.x += p.dashV * dt
		p.dashT -= dt
		return
	end
	local k = 1 + passK(g, "rp_pact", "roam") -- 넓은 사냥터(빠르기만 — S752)
	local function near(q) -- (S752 2026-12-14 사용자 S751 「A좋다」 — 소환수는 리퍼 둘레에서만 사냥: 리퍼에게서 leash(240) 밖의 적은 맡지 않는다 · 넓은 사냥터는 빠르기만)
		return abs(q.x - g.x) <= S.leash and abs(q.y - g.y) <= S.leash
	end
	local tx, ty
	if abs(p.x - g.x) > S.leash or abs(p.y - g.y) > S.leash then -- 너무 멀어졌다: 리퍼에게 돌아온다
		tx, ty, p.tg = g.x - g.dir * S.back, g.y, nil
	else
		local m, mark = p.tg, g.s.mark
		if g.toggle and mark and mark.dead < 0 and near(mark) then
			m = mark -- 지목(켜 둠): 리퍼가 마지막으로 친 적을 모두가 먼저
		elseif not (m and m.dead < 0 and abs((m.aimX or m.x) - p.x) <= S.sight * 1.2 and near(m)) then
			m = nil
			local taken = {}
			for _, q in g.s.ghosts or {} do
				if q ~= p and q.t < q.life and q.tg and not f then -- (합쳐진 동안은 한 몸 — 나머지는 이 소환수의 적을 따라 든다)
					taken[q.tg] = true
				end
			end
			local bd = S.sight * 2.5
			for _, q in g.mobs() do
				local d0 = abs(q.x - p.x) + abs(q.y - p.y) * 0.5
				if d0 <= S.sight and near(q) then
					local d = d0 + (if taken[q] then S.sight else 0) -- (다른 소환수가 맡은 적은 뒤로 미룬다)
					if d < bd then
						m, bd = q, d
					end
				end
			end
		end
		p.tg = m
		if m then
			tx, ty = (m.aimX or m.x) - (if (m.aimX or m.x) >= p.x then 1 else -1) * reach * 0.7, m.y
		else -- 떠돈다
			if p.wx == nil or g.clock >= p.wanderAt then
				p.wx, p.wanderAt = g.x + (g.rnd() * 2 - 1) * S.wander, g.clock + S.roamEvery
			end
			tx, ty = p.wx, g.y
		end
	end
	local dx, dy = tx - p.x, ty - p.y
	local d = math.sqrt(dx * dx + dy * dy)
	if d > 1 and (f ~= nil or p.sw <= 0 or sumSw(S) - p.sw >= SUM_HOLD) then -- (합쳐진 몸은 치는 동안에도 멈추지 않는다 — 넷의 공격이 이어져 멈춰 있기만 하게 된다)
		local step = min(1, speed * k * dt / d)
		p.x += dx * step
		p.y += dy * step
		if (if f then f.sw <= 0 else p.sw <= 0) and abs(dx) > 2 then
			p.face = if dx > 0 then 1 else -1
		end
	end
end
-- 소환수의 한 걸음: 합쳐져 있으면 lead만 움직이고 나머지는 그 자리로 날아든다(p.fz = 날아든 정도 0 → 1)
local function stepSummon(g, p, dt: number)
	local f = fuseOf(g)
	if not f then
		p.fz = 0
		roamSummon(g, p, dt, nil)
		return
	end
	p.fz = min(1, (p.fz or 0) + dt / FUSE_IN)
	if f.lead == p then
		roamSummon(g, p, dt, f)
		return
	end
	local lead = f.lead
	p.sw, p.dashT, p.tg, p.face = max(0, p.sw - dt), 0, lead.tg, lead.face
	if p.fz >= 1 then
		p.x, p.y = lead.x, lead.y
	else
		local k = min(1, dt * 14)
		p.x += (lead.x - p.x) * k
		p.y += (lead.y - p.y) * k
	end
end
-- 소환수를 그린다: 합쳐져 있으면 lead의 자리에 합쳐진 몸 하나 · 나머지는 날아드는 동안만(흐려지며)
local function drawSummon(g, p)
	if not g.spriteOf then
		return
	end
	local S = SUM[p.kind]
	local k = min(1, p.t * 3, (p.life - p.t) * 3) -- (비치는 정도 S.alpha = 설계 PLACED의 것 — 2026-12-01 사용자 "소환수들 투명도 살짝 높여서 플레이하는데 안거슬리게": 0.95 → 0.7)
	local f = fuseOf(g)
	local fz = if f then (p.fz or 0) else 0
	if f and f.lead == p then -- 합쳐진 몸(사자 같은 검은 짐승 rs_beast — 설계 BUFFS.rp_hour.body)
		local a = (FUSE.alpha or 0.7) * min(1, (g.clock - f.at) / FUSE_IN)
		if f.sw > 0 then
			g.spriteOf(FUSE.look, "atk", min(FUSE.atkN - 1, floor((fuseSw() - f.sw) * FUSE.atkFps)), R(p.x), R(p.y) - FUSE.hy, p.face, { scale = FUSE.scale, alpha = a, back = true, summon = true })
		else
			g.spriteOf(FUSE.look, "idle", floor(g.clock * FUSE.idleFps) % FUSE.idleN, R(p.x), R(p.y) - FUSE.hy + R(sin(g.clock * 2.4) * 2), p.face, { scale = FUSE.scale, alpha = a, back = true, summon = true })
		end
	end
	if fz >= 1 then
		return
	end
	k *= 1 - fz
	local bob = if p.sw > 0 then 0 else R(sin(g.clock * 2.4 + p.ph) * 1.5) -- (둥실 떠 있다)
	if p.sw > 0 then
		g.spriteOf(S.look, "atk", min(S.atkN - 1, floor((sumSw(S) - p.sw) * S.atkFps)), R(p.x), R(p.y) - S.hy, p.face, { scale = S.scale, alpha = (S.alpha or 0.95) * k, back = true, summon = true })
	else
		g.spriteOf(S.look, "idle", floor(p.t * S.idleFps) % S.idleN, R(p.x), R(p.y) - S.hy + bob, p.face, { scale = S.scale, alpha = (S.alpha or 0.95) * k, back = true, summon = true }) -- (back = 리퍼의 탈것 뒤 — 2026-12-04 S613: 전에는 영웅 바로 앞이었다)
	end
end
-- 그 소환수를 부른다(left = 서버가 알린 남은 초 — 없으면 방금 쓴 것: 지속 x 넋의 그릇). 이미 나와 있으면 지속만 새로
function summonGhost(g, id: string, left: number?)
	local S, tone = SUM[id], g.tone
	local life = left or S.life * (1 + passK(g, "rp_soul2", "sumLife"))
	local old = sumOf(g, id)
	if old then
		old.life = old.t + life
		if not left then
			g.fx.rise(old.x, old.y - S.hy + 10, 6, tone, { w = 12 })
		end
		return
	end
	local x0 = g.x - g.dir * S.back
	g.fx.aura(x0, g.y, tone, { r = 12, h = 30 })
	g.fx.rise(x0, g.y, 10, tone, { w = 14 })
	local list = {}
	for _, q in g.s.ghosts or {} do
		if q.t < q.life then
			table.insert(list, q)
		end
	end
	g.s.ghosts = list
	table.insert(list, g.shot({ x = x0, y = g.y, life = life, sw = 0, face = g.dir, kind = id, summon = id, ph = g.rnd() * 6.28, update = function(p, dt)
		stepSummon(g, p, dt)
	end, draw = function(_ctx, p)
		drawSummon(g, p)
	end }))
end
-- 서버가 알린 표(Sums — { [스킬] = 남은 초 })에 맞춘다: 없는 것은 세우고 · 표에 없는 것은 거둔다(화면 boot.luau)
local function syncSums(g, view)
	for _, id in SUM_IDS do
		local left, p = view[id], sumOf(g, id)
		if left and left > 0 then
			if p then
				p.life = p.t + left
			else
				summonGhost(g, id, left)
			end
		elseif p then
			p.life = p.t
		end
	end
end
-- 그 그림판의 한 번 트는 그림(n장 · 1초에 fps장)을 (x, y)에 — 크기를 줄여 틀 수 있다(초승달 0.5배)
local function playOf(g, who: string, n: number, fps: number, x: number, y: number, face: number, scale: number?)
	g.shot({ x = x, y = y, life = n / fps, draw = function(_ctx, q)
		if g.spriteOf then
			g.spriteOf(who, "play", min(n - 1, floor(q.t * fps)), R(q.x), R(q.y), face, { scale = scale })
		end
	end })
end
-- 서버가 그 소환수의 타를 알렸다(o.sum = 어느 소환수 · o.main = 겨눈 적 · o.face = 보는 쪽 · o.sx · o.sy = 서버의 자리): 겨눈 적의 타에서 그 공격을 한 번 그린다 → 숫자(o.land)
local function sumStrike(g, m, o)
	local S, p = SUM[o.sum], sumOf(g, o.sum)
	if not S or not p or not o.main then
		if o.land then
			o.land()
		end
		return
	end
	local f = fuseOf(g)
	local hy = S.hy
	if f then -- (S833 합쳐져 있다: 그 공격은 합쳐진 몸(lead)에서 나간다 — 치는 동작도 그 몸이 한다)
		p, hy = f.lead, FUSE.hy
		f.sw = fuseSw()
	end
	p.x += (o.sx - p.x) * 0.6 -- (서버의 자리 쪽으로 — 화면의 소환수가 조금 어긋나 있어도 그 적에게 붙는다)
	p.y += (o.sy + 12 - p.y) * 0.6
	p.tg = m
	if not f then
		p.sw = sumSw(S)
	end
	p.face = o.face or (if (m.aimX or m.x) >= p.x then 1 else -1)
	local face = p.face
	if S.atk == "shot" then -- 눈빛 탄: 눈에서 그 적에게 날아가(초당 320점) 닿을 때 숫자
		local land = o.land
		g.shot({ x = p.x + face * 6, y = p.y - hy + 2, life = 1.2, f = face, update = function(q, dt)
			local dx, dy = (m.aimX or m.x) - q.x, m.y - 12 - q.y
			local d, st = math.sqrt(dx * dx + dy * dy), 320 * dt
			if m.dead >= 0 or d <= st + 4 then
				q.life = q.t
				if land then
					land()
					land = nil
				end
				return
			end
			q.x += dx / d * st
			q.y += dy / d * st
			q.f = if dx >= 0 then 1 else -1
		end, finish = function()
			if land then
				land()
				land = nil
			end
		end, draw = function(_ctx, q)
			if g.spriteOf then
				g.spriteOf(S.fx, "play", floor(q.t * S.fxFps) % S.fxN, R(q.x), R(q.y), q.f)
			end
		end })
		return
	elseif S.atk == "dive" then -- 관통 찌르기: 190점의 곧은 줄 · 그 줄을 따라 지나간다
		playOf(g, S.fx, S.fxN, S.fxFps, p.x, m.y - 12, face)
		if not f then
			p.dashV, p.dashT = face * S.line / S.dash, S.dash
		end
	elseif S.atk == "slash" then -- 십자 베기(fxScale배 — 0.5 → 0.75: 2026-12-01 사용자 "십자베기 크기 좀더 커야" · 십자의 가운데가 그 적에 온다 · 판정 = 이 그림의 네모: 서버 sim/room.luau · 2026-12-01 사용자 "기사 이펙트 십자 로 바꾸자" — 그 전: 초승달 베기)
		playOf(g, S.fx, S.fxN, S.fxFps, p.x + face * 2, m.y - 12, face, S.fxScale)
	else -- 달빛 기둥(리퍼의 색 · 그 적의 발밑에서 선다 — 2026-12-01 사용자 "군주 … 달빛기둥 vfx 를 리퍼색으로" · 그 전: 쌍고리 파동)
		playOf(g, S.fx, S.fxN, S.fxFps, (m.aimX or m.x), m.y, 1)
	end
	if o.land then
		o.land()
	end
end

-- ---------- 각성기 종언의 낫(2026-11-20 — 공방 js/lune/kits/reaper.js의 11-19 새 것과 같다 · 그림 = 공방 tools/build_lune_origin3_reaper.mjs → fx/origin3 → 캐릭터 판 or3_rp_reap) ----------
--  사용자 2026-11-20: "각성기들 새로운 디자인들도 적용하고" — 11-15의 것(곧은 베기 열 번 · 찢어진 틈 그림 · 화면이 계단처럼 벌어짐)을 걷어 냈다. 컷신 없음 · 화면 깨짐 없음.
--  정체성 = 사신 그림자 · 한 번의 낫질 · 넋 거두기: ① 등 뒤에 사신 그림자(리퍼의 dslash를 칠흑으로 세 배 — 대수확과 같은 그림자)가 낫을 젖힌 채 선다(0.8초) · 화면의 적마다 분홍 넋이 솟는다
--   ② 리퍼와 사신이 함께 긋는 순간, 화면을 비스듬히 가르는 곧은 낫 자국 셋이 한 장씩 그어지고(칠흑 심 · 분홍 테) 한꺼번에 분홍으로 달아오른다(or3_rp_reap) — 피해는 달아오르는 순간 한 번 · 숫자 하나
--   ③ 맞은 적에게서 넋이 빠져나와 리퍼에게 든다(넋 거두기 — harvestFx · 그림)
--  몫: 한 번 96(그 전의 10 x 3.6 + 20 + 40과 합이 같다)
local RPO = { rise = 0.8, at = 3, fps = 14, dmg = 96, beat = 0.26, reap = 0.34, flash = 3 / 12, shade = 3, back = 18 }
local function rpOriginStart(g)
	local tone = g.tone
	local st = { done = false, X = g.x, Y = g.y, dir = g.dir }
	g.s.rpo = st
	g.dim(0.6, RPO.rise + 2.0)
	do -- 사신 그림자: 젖힌 채 기다렸다가(RPO.rise) 리퍼와 함께 긋는다
		local life, sx, d = RPO.rise + 0.9, st.X - st.dir * RPO.back, st.dir
		g.shot({ x = sx, y = st.Y, life = life, draw = function(_ctx, p)
			local f = if p.t < RPO.rise then min(2, floor(p.t / 0.12)) else min(9, 2 + floor((p.t - RPO.rise) * RPO.fps))
			g.sprite("dslash", f, p.x, p.y, d, { color = 0x12161c, scale = RPO.shade, alpha = 0.85 * max(0, min(1, p.t * 6, (life - p.t) * 4)) })
		end })
	end
	for _, m in g.mobs() do
		if math.abs((m.aimX or m.x) - g.x) <= 200 then
			g.fx.rise((m.aimX or m.x), m.y, 5, tone, { w = 14, speed = 45, life = 1.2 })
		end
	end
	g.after(RPO.rise, function()
		st.done = true
	end)
end
local function rpOriginSweep(g)
	local st = g.s.rpo or { X = g.x, Y = g.y, dir = g.dir }
	g.play("or3_rp_reap", "play", st.X, st.Y, st.dir, {}) -- 낫 자국 셋이 한 장씩 그어진다 → RPO.flash초 뒤에 한꺼번에 달아오른다
	g.after(RPO.flash, function()
		g.stop(RPO.beat)
		g.invert(0.06)
		g.shake(7, 0.45)
		local list = Origin.hitAll(g, RPO.dmg, { lift = 200, stop = 0.08 }) -- 단 한 번 — 숫자 하나
		g.after(RPO.reap, function()
			for _, m in list or {} do
				harvestFx(g, m, false) -- 넋을 거둔다(그림)
			end
		end)
	end)
end

-- 저승문이 열려 있는 동안(life초 — 처음 열 때 10 · 방을 새로 그린 사람에게는 남은 만큼: 아래 reaper.resume)
local function openGate(g, x: number, y: number, life: number)
	local tone = g.tone
	g.s.gate = g.shot({
		summon = "rp_gate", -- (버프 줄이 남은 초를 적는다 — 2026-12-29 S884)
		x = x,
		y = y,
		life = life,
		back = true,
		tick = 0.5,
		w = 70,
		h = 40,
		dmg = 2,
		o = { proc = true },
		update = function(p, dt)
			for _, m in g.mobs() do
				if not m.boss and m.bind <= 0 and abs((m.aimX or m.x) - p.x) < 120 and abs((m.aimX or m.x) - p.x) > 4 then
					g.drag(m, (m.aimX or m.x) + (if p.x > (m.aimX or m.x) then 1 else -1) * 46 * dt)
				end
			end
		end,
		finish = function(p) -- 닫힐 때: 한 점으로 오므라들었다가 별빛으로 터진다
			local cy = p.y - 31
			g.fx.add(0.22, function(ctx, k)
				poly(ctx, starPts(p.x, cy, 22 * (1 - k), k * 1.2), if k < 0.4 then tone.w else tone.l)
			end)
			g.fx.shards(p.x, cy, 14, tone, { kind = "mix", speed = 120, up = 30 })
		end,
		draw = function(ctx, p)
			drawGate(ctx, p, tone)
		end,
	})
end
local skills = {
	{ id = "rp_double", key = "Q", shot = 0.5, segs = { { clip = "dslash", fps = 20, ev = {
		[3] = function(g)
			g.fx.slash(g.fwd(2), g.y - 10, g.dir, 32, -30, 70, g.tone, { thick = 6 })
			g.hit(-6, 44, 30, 4, 3, {})
			formSlash(g, 60)
		end,
		[9] = function(g) -- 둘째 타는 안쪽으로 감기며 끌어당긴다(2026-10-31 — 그 전: 멀리 밀었다): 낫 끝에서 리퍼 쪽으로 빨려 드는 줄 둘
			g.fx.slash(g.fwd(2), g.y - 10, g.dir, 36, 80, -35, g.tone, { thick = 7 })
			for i = 0, 1 do
				g.fx.cut(g.fwd(30), g.y - 6 - i * 7, 34, 0, g.tone, { th = 1, life = 0.16, delay = i * 0.03 })
			end
			g.hit(-6, 48, 30, 4, 4, { pull = 120, stop = 0.04 })
			formSlash(g, 66)
		end,
	} } } },
	{ id = "rp_hook", key = "A", shot = 0.42, segs = { { clip = "slash", fps = 16, ev = { -- 갈고리 모양의 짧은 호 + 당기는 가는 줄
		[4] = function(g)
			local m = g.nearest(64, { front = true })
			local tx = if m then (m.aimX or m.x) else g.fwd(50)
			g.fx.cut((g.x + tx) / 2, g.y - 9, abs(tx - g.x), 0, g.tone, { th = 1, life = 0.18 })
			g.fx.slash(tx + g.dir * 6, g.y - 10, -g.dir, 10, -70, 100, g.tone, { thick = 4, life = 0.2 })
			g.hit(8, 64, 26, 4, 3, { pull = 170 })
		end,
		[6] = function(g)
			g.fx.slash(g.fwd(2), g.y - 10, g.dir, 24, 70, -30, g.tone, { thick = 5 })
			g.hit(-4, 44, 26, 4, 4, { stop = 0.04 })
			formSlash(g, 60)
		end,
	} } } },
	{ id = "rp_throw", key = "W", shot = 0.62, segs = { { clip = "slash", fps = 16, ev = { [5] = function(g) -- 회전 낫: 도는 낫이 그리는 둥근 자국이 오가며 남는다(2026-11-01 사용자 "원래 리퍼 2차 사냥기 반달같은거 날리는스킬은? 그게 더좋은데 … 리마스터 이전을 말하는거야" — 10-31 리마스터의 망령 낫을 빼고 리마스터 전의 회전 낫으로 되돌렸다)
		local x0, dir, tone = g.fwd(12), g.dir, g.tone
		g.shot({
			x = x0,
			y = g.y - 10,
			life = 0.9,
			w = 22,
			h = 22,
			dmg = 5,
			o = {},
			every = { 0.07, function(p)
				g.fx.add(0.2, function(ctx, k)
					oval(ctx, p.lx, p.ly, 10, 10, if k < 0.5 then tone.n else tone.d, 1, 2)
				end)
			end },
			update = function(p)
				local k = p.t / p.life
				p.lx, p.ly = p.x, p.y
				p.x = x0 + dir * 135 * sin(PI * k)
				if k > 0.5 and not p.turned then
					p.turned = true
					table.clear(p.hitSet)
				end
			end,
			draw = function(ctx, p)
				local a = p.t * 900
				poly(ctx, crescentPts(p.x, p.y, 10, 6, a, a + 200, 1, 6), tone.l)
				poly(ctx, crescentPts(p.x, p.y, 10, 2.5, a + 20, a + 180, 1, 5), tone.w)
			end,
		})
	end } } } },
	{ id = "rp_ambush", key = "S", ground = true, shot = 0.78, segs = {
		{ clip = "sink", from = 0, to = 13, fps = 28, float = true },
		{ clip = "drop", from = 9, to = 22, fps = 20, float = true, start = function(g)
			local m = g.nearest(140)
			g.teleport(if m then (m.aimX or m.x) - g.dir * 4 else g.fwd(70))
		end, ev = { [14] = function(g)
			g.fx.ring(g.x, g.y, 6, 44, g.tone)
			g.fx.slash(g.x - g.dir * 6, g.y - 4, g.dir, 34, 170, -10, g.tone, { thick = 8, life = 0.28 })
			g.fx.shards(g.x, g.y - 4, 14, g.tone, { up = 130, kind = "mix" })
			g.hit(-34, 38, 40, 4, 7, { lift = 180, stop = 0.08 })
			formSlash(g, 70)
			g.shake(1, 0.1)
		end } },
	} },
	{ id = "rp_reap", key = "Z", shot = 0.44, segs = { { clip = "slash", fps = 13, ev = {
		[1] = function(g) -- 앞쪽의 적을 끌어당긴다: 빨려 드는 줄
			local x0, d0, tone = g.x, g.dir, g.tone
			for i = 0, 8 do
				local d, yy = 40 + i * 11, R(g.y - 3 - (i % 4) * 5)
				g.fx.add(0.3, function(ctx, k)
					ctx:style(if k < 0.5 then tone.l else tone.n)
					local x, l = x0 + d0 * d * (1 - k), max(1, R(12 * (1 - k)))
					ctx:rect(R(if d0 > 0 then x else x - l), yy, l, 1)
				end, { delay = i * 0.02 })
			end
			g.hit(16, 130, 34, 8, 0, { pull = 330 })
		end,
		[5] = function(g)
			g.fx.slash(g.fwd(0), g.y - 10, g.dir, 38, -35, 120, g.tone, { thick = 9, life = 0.3 })
			local hs = g.hit(-8, 50, 34, 4, 5, { kb = 30, stop = 0.06 })
			for i = 1, min(4, #hs) do
				harvestFx(g, hs[i], false) -- 넋이 빨려 든다(사신 게이지가 크게 찬다 — 서버의 kitAfter)
			end
			formSlash(g, 70)
		end,
	} } } },
	buff("rp_chill", "1"),
	{ id = "rp_hands", key = "E", shot = 0.5, segs = { { clip = "slash", fps = 20, ev = { [4] = function(g) -- 그림자 흡혈(위 hands — 처음 「망자의 손」)
		hands(g)
	end } } } },
	{ id = "rp_drag", key = "V", air = true, shot = 0.3, segs = { -- 망령 돌진(이동기 — 위 ghostRush): 몸이 비치며 앞으로 미끄러진다
		{ clip = "dash", loop = true, dur = 0.2, fps = 26, float = true, start = ghostRush },
	} },
	{ id = "rp_judge", key = "D", shot = 0.62, segs = { { clip = "slash", fps = 12, ev = { [2] = function(g) -- 적 머리 위 표시점 → 세로로 떨어지는 낫 모양 셋
		local m = g.boss() or g.nearest(260)
		if not m then
			return
		end
		-- 겨눌 자리(g.spot — 용암 거인의 팔은 손: 2026-11-10 사용자 "용암거인 팔의 히트박스 문제야 … 손에있어야해" — 전에는 보스의 자리(벽 = 겨드랑이)에 그렸고 거리도 거기서 쟀다)
		local mx, head = g.spot(m, if m.boss then 44 else 28)
		local base = if m.aimTop then head + 40 else m.y - m.h -- (낫이 떨어지는 바닥: 손이면 주먹 위 40점 아래 · 아니면 몸의 자리)
		g.fx.pop(mx, head, g.tone, { r = 6, life = 0.3 })
		reaperShade(g, mx + (if mx >= g.x then 1 else -1) * (if m.boss then 26 else 14), m.y, if mx >= g.x then -1 else 1, 0.6, 3) -- 적 등 뒤에 선 사신 그림자(2026-10-31)
		for i = 0, 2 do
			g.after(0.14 + i * 0.16, function()
				if m.dead >= 0 then
					return
				end
				local x = mx + (i - 1) * 5
				g.fx.cut(x, base - 46, 76, 90, g.tone, { th = 3, life = 0.18 })
				g.fx.slash(x - 6, base - 6, 1, 12, 200, 340, g.tone, { thick = 5, life = 0.2 })
				g.fx.ring(mx, m.y, 2, 14, g.tone, { life = 0.2 })
				g.hurt(m, 9, { stop = if i == 2 then 0.05 else 0 })
			end)
		end
	end } } } },
	{ id = "rp_ghost", key = "X", instant = true, shot = 0.6, cast = function(g) -- 망령 기사(3차 — 위 「소환수 넷」 · 2026-12-01 · 그 전: 망령 소환)
		summonGhost(g, "rp_ghost")
	end },
	{ id = "rp_wisp2", key = "4", instant = true, shot = 0.6, cast = function(g) -- 외눈 까마귀(2차 — 2026-12-01 · 그 전 이 이름표: 떼혼불)
		summonGhost(g, "rp_wisp2")
	end },
	{ id = "rp_ghost2", key = "6", instant = true, shot = 0.6, cast = function(g) -- 망령 군주(4차 — 2026-12-01 · 그 전 이 이름표: 망령 군단)
		summonGhost(g, "rp_ghost2")
	end },
	{ id = "rp_fade", key = "5", instant = true, shot = 0.3, cast = function(g)
		g.buff("rp_fade")
		g.fx.ring(g.x, g.y, 22, 6, g.tone, { life = 0.3 })
		g.fx.shards(g.x, g.y - 8, 8, g.tone, { kind = "dot", up = 40, speed = 30 })
	end },
	-- 사신의 시간(2026-12-12 S730 — 리퍼의 2분 극딜 버프 · 사용자 "120초 극딜버프를 만들던가해야지") · 2026-12-21 S833부터 소환수 합체(그 전: 20초 동안 리퍼와 소환수가 주는 데미지 +) — 위 fuseOf
	--  시전의 모습은 리퍼의 소환과 같은 부품: 기운 + 솟는 넋(버프 동안의 모습은 후보를 골라 정한다 — LUNE_PLAN S730)
	{ id = "rp_hour", key = "2", instant = true, shot = 0.6, cast = function(g)
		g.buff("rp_hour")
		g.fx.aura(g.x, g.y, g.tone, { r = 20, h = 34 })
		g.fx.rise(g.x, g.y, 12, g.tone, { w = 22 })
	end },
	{ id = "rp_harvest", key = "R", shot = 0.34, segs = { { clip = "dslash", fps = 18, ev = { [1] = function(g) -- 큰 사신의 세로 베기(위 harvest — 2026-11-03)
		harvest(g)
	end } } } },
}

-- 참수: 세로로 긴 낫날 자국 + 한 박자 늦는 어두운 낫 그림자(영혼 하나를 태운다)
do
	local ev = {}
	for i, f in { 3, 6, 9 } do
		local n = i - 1
		ev[f] = function(g)
			local x = g.fwd(24) + (n - 1) * 3
			beheadFx(g, n) -- 내려긋는 세 줄(rq_behead — 위 beheadFx · 2026-12-02)
			local hs = g.hit(-10, 160, 64, 4, 8, { stop = 0.03 }) -- 판정 = 처음 대수확처럼 뒤 10 ~ 앞 160 · 위 64(2026-11-10 사용자 "범위 너무작잖아 엄청 커도된다 원래 사냥기 쓰는것처럼" — 그 전 앞 46 → 60)
			if #hs > 0 and g.has("rp_form") then -- 사신화 중이면 타마다 그림자 낫이 한 번 더(2026-10-31 — 그 전: 영혼을 하나씩 태워)
				g.after(0.12, function()
					g.fx.cut(x + 4, g.y - 26, 72, 96, DARK, { th = 5, life = 0.22 })
					for _, m in hs do
						g.hurt(m, 8, { proc = true })
					end
				end)
			end
		end
	end
	-- 2026-11-05 사용자 "보스기 퍼뎀 3차가 4차보다 쎈경우는 없어야한다": 22 → 13장/초 · 0.44 → 0.74초 — 가장 빠른 보스기라 한 번에 넣는 %가 3차 단죄 만렙보다 작았다(Lv.1 510% < 722%). 초당 세기(rate)는 그대로(공방 kits/reaper.js와 같다)
	-- 2026-11-10 사용자 "공속 살짝빠르게": 13 → 14장/초(0.74 → 0.69초 — 제가 정한 것)
	table.insert(skills, { id = "rp_behead", key = "F", shot = 0.69, segs = { { clip = "dslash", fps = 14, ev = ev } } })
end

local more = {
	{ id = "rp_form", key = "3", instant = true, shot = 0.6, cast = function(g) -- 두건 쓴 눈(1차 — 2026-12-01 · 그 전 이 이름표: 사신화)
		summonGhost(g, "rp_form")
	end },
	{ id = "rp_parade", key = "N", shot = 1.0, segs = { { clip = "skill", fps = 13, float = true, start = function(g) -- 백귀야행(위 parade)
		g.dim(0.65, 1.6)
	end, ev = { [4] = parade } } } },
	{ id = "rp_advent", key = "G", shot = 1.14, segs = { { clip = "skill", fps = 13, float = true, start = function(g)
		g.dim(0.62, 2.1)
		g.fx.rise(g.x, g.y, 18, g.tone, { w = 60, life = 1.3 })
	end, ev = { [14] = advent, [16] = function(g)
		g.fx.ring(g.x, g.y, 20, 130, g.tone, { life = 0.5 })
		g.hitAt(g.x, g.y, 126, 70, 4, {})
	end } } } },
	{ id = "rp_chains", key = "B", shot = 1.0, segs = { { clip = "slash", fps = 14, ev = { [5] = function(g) -- 저승의 기운이 사슬처럼 휘감아 묶는다
		g.shake(3, 0.15)
		g.fx.ring(g.x, g.y, 6, 150, g.tone, { squash = 0.12, life = 0.45 })
		-- 휘감는 순간 한 타(2026-12-22 S837 사용자: "기댓값상 바인드도 들어가는게 맞잖아 그럼 빼는게아니라 바인드스킬에 데미지를넣어" — 세기는 설계의 묶기 몫 · 묶이지 않는 적도 맞는다)
		g.hitAt(g.x, g.y + 34, 150, 74, 10, { stop = 0.06 }) -- (묶는 범위와 같은 상자: 양옆 150 · 위아래 40 — 몸이 큰 우두머리 · 맞는 곳이 따로 있는 보스(용암 거인의 팔)는 그 상자로 잰다)
		for _, m in g.mobs() do
			if abs((m.aimX or m.x) - g.x) < 150 and abs(m.y - g.y) < 40 and g.bind(m, 10, "coil") then
				bindCast(g, m)
			end
		end
	end } } } },
	{ id = "rp_gate", key = "C", shot = 1.5, segs = { { clip = "slash", fps = 14, ev = { [5] = function(g)
		local tone, x, y = g.tone, g.fwd(52), g.y
		g.fx.cut(x, y - 31, 56, 90, tone, { th = 4, life = 0.3 }) -- 낫으로 허공을 가른다
		g.fx.shards(x, y - 31, 10, tone, { kind = "tri", speed = 90, up = 20 })
		g.shake(2, 0.15)
		openGate(g, x, y, 10)
	end } } } },
	{ id = "rp_wisp", key = "T" }, -- 사출기 = 「지목」(2026-12-01): 켜면 소환수 모두가 리퍼가 마지막으로 친 적을 먼저 · 끄면 산개(서버 sim/room.luau Room:roamPick)
	dash("rp_dash", "dash", 11, 250, 125),
	-- 각성기 종언의 낫(위 rpOriginStart · rpOriginSweep — 2026-11-20): 사신이 설 때까지(skill 0 → 3장 · 2 ~ 3장 되풀이) → 낫질(dslash — RPO.at장에 낫 자국) · 떠 있는 채로
	{ id = "rp_origin", key = "L", shot = 2.7, segs = {
		{ clip = "skill", from = 0, to = 3, loopFrom = 2, fps = 12, float = true, till = function(g)
			return g.s.rpo ~= nil and g.s.rpo.done == true
		end, max = 1.6, start = rpOriginStart },
		{ clip = "dslash", fps = RPO.fps, float = true, ev = { [RPO.at] = rpOriginSweep } },
	} },
}
for _, s in more do
	table.insert(skills, s)
end
for _, s in Common.commons do
	table.insert(skills, s)
end

local HOUR = { dur = COMBAT.buffs.rp_hour.dur, n = 12, fps = 12 } -- 사신의 시간의 넋 소용돌이(장 수 · 빠르기 = 공방 VFX 모음 rq_soulswirl)
local reaper = {
	tone = "reaper", -- (2026-12-01 밤 pink → reaper: 소환수의 공격 그림과 같은 한 벌 — 공방 fx.js TONE.reaper · 직업의 색은 pink 그대로)
	toggle = "rp_wisp",
	icons = { c_hero = "moon", rp_wisp = "flame", rp_chill = "haste", rp_fade = "shield", rp_hour = "scythe" },
	init = function(g)
		g.s = { gate = nil, ghosts = {} }
	end,
	syncSums = syncSums, -- 서버가 알린 소환수의 표에 맞춘다(화면 boot.luau의 Sums)
	haste = function(g)
		return if g.has("rp_chill") then 1.25 else 1
	end,
	mult = function(g)
		return 1 + (if g.has("c_hero") then 0.05 else 0) -- (2026-12-01 사신화가 없다 — 망령의 맹세 · 군단 각성은 서버의 패시브 셈 sim/passives.luau)
	end,
	onHit = function(g, m, dmg, o)
		if not dmg or dmg == 0 or o.proc then
			return
		end
		g.s.mark = m -- 지목(2026-12-01): 리퍼가 마지막으로 친 적 — 「지목」을 켜 두면 소환수 모두가 이 적을 먼저 노린다(roamSummon · 서버 Room:roamPick)
	end,
	onKill = function(g, m)
		local gate = g.s.gate
		local near = gate ~= nil and gate.t < gate.life and abs(gate.x - (m.aimX or m.x)) < 70
		g.call("soul", m, near)
	end,
	-- 화면: 이 리퍼가 적을 쓰러뜨렸다(boot.luau의 Hits → Cast:killed — 서버가 쓰러뜨린 사람을 알려 준다) → 넋 · 피가 빨려 든다(되찾는 체력은 서버가 처치 때)
	onKillFx = function(g, m)
		harvestFx(g, m, true)
	end,
	tick = function(g)
		g.hero.alpha = if g.has("rp_fade") then 0.4 else 1
	end,
	drawBack = function(ctx, g)
		-- 사신의 시간(2026-12-12 S731 사용자 "사신의 시간 이펙트는 3번으로 하면된다" — 넋 소용돌이 rq_soulswirl): 켜져 있는 동안 등 뒤에서 돈다 · 0.25초에 나타나고 끝나기 0.5초 전부터 흐려진다
		if g.has("rp_hour") and g.spriteOf then
			local left = g.left("rp_hour")
			local a = max(0, min(1, (HOUR.dur - left) * 4, left * 2))
			g.spriteOf("rq_soulswirl", "play", floor(g.clock * HOUR.fps) % HOUR.n, R(g.x), R(g.y), g.dir, { alpha = a, back = true })
		end
		if g.has("rp_fade") then -- 저승 걸음: 발밑의 어두운 웅덩이
			ctx:alpha(0.6)
			ctx:style(0x12161c)
			for dy = -2, 2 do
				ctx:rect(R(g.x) - 14 + abs(dy) * 3, R(g.y) + dy, 28 - abs(dy) * 6, 1)
			end
			ctx:alpha(1)
		end
	end,
	-- 지목된 적의 머리 위의 작은 분홍 표(2026-12-01 — 「지목」을 켜 두었고 소환수가 나와 있을 때 · 그 전 이 자리: 사신 게이지 막대)
	draw = function(ctx, g)
		local m = if g.toggle then g.s.mark else nil
		if not m or m.dead >= 0 or sumCount(g) <= 0 then
			return
		end
		local x, y = R((m.aimX or m.x)), R(m.y - (m.h or 0) - 16) + floor(g.clock * 3) % 2
		ctx:style(g.tone.n)
		ctx:rect(x - 2, y, 5, 1)
		ctx:rect(x - 1, y + 1, 3, 1)
		ctx:rect(x, y + 2, 1, 1)
	end,
	drawBind = coilBind,
	-- 서버가 정해 화면에 알리는 것(g.call)
	calls = {
		soul = function(g, m, near)
			harvestFx(g, m, true)
			if near then
				g.fx.rise((m.aimX or m.x), m.y - 6, 6, g.tone, { life = 0.9 }) -- (저승문 곁 — 영혼 둘)
			end
		end,
	},
	-- 지금의 서버(1차 — sim/kit.luau)가 알리는 따로 나가는 타. o = { sx, sy(날아오는 자리) · land(닿은 순간에 부를 것) }
	procs = {
		-- 소환수가 쳤다(서버 sim/room.luau stepPlaced — 2026-12-01 · 위 sumStrike)
		summon = sumStrike,
		-- 그림자 낫(사신화 — 서버 room.luau kitAfter): 맞은 적에게 한 박자 늦게 칠흑의 낫 자국 → 숫자
		shade = function(g, m, o)
			g.after(0.1, function()
				local y = m.y - m.h - 12
				g.fx.cut((m.aimX or m.x) + 3, y, 36, 70, DARK, { th = 4, life = 0.2 })
				g.fx.cut((m.aimX or m.x) - 2, y, 24, -50, g.tone, { th = 2, life = 0.16, delay = 0.02 })
				if o.land then
					o.land()
				end
			end)
		end,
	},
	skills = skills,
}

reaper.resume = { rp_gate = openGate } -- (2026-12-27 S871 — kits/mooni.luau의 resume와 같다)
return reaper
