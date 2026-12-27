-- 궁수(활 — 가제 · 2026-12-23 S845)의 직업 묶음 — 공방 시험 탭의 dino-workshop/js/lune/bowKit.js를 줄마다 옮긴 것(고치면 같이 고친다).
--  ★ 숨김 직업이다(사용자 2026-12-23 "게임에 넣고 생성은 불가능하게 / 먹록에 뜨지도 않아야함 / 나만 생성할수있음"): 캐릭터 고르기에 나오지 않고(CLASSES.order에 없다),
--    만드는 것은 관리자만(server modules/charsOps.luau). 스킬의 이름 · 숫자는 모두 가제.
--  짜임(사용자 2026-12-23): 게이지 · 핵심 장치가 없다 · 평타 「마법 화살」 하나를 사냥 · 보스에서 계속 쓰고 2 ~ 4차는 새 스킬이 아니라 그 평타를 강화한다 ·
--    사출기(가시 화살 — 켜고 끈다) · 극딜 버프(집중) · 극딜기(폭풍 속사 — 누르고 있는 스킬) · 광역기(화살 비) · 전체기(검은 달) · 각성기(사슴).
--  공방의 묶음과 다른 것:
--   · 평타는 bw_arrow 하나다. 차수(1 ~ 4)는 배운 평타 강화 패시브(bw_arrow2 · 3 · 4)로 정해진다(아래 tierOf). 다른 사람의 화면에는 서버가 그 차수를 알린다(actLv — server skillOps의 Act).
--   · 화살의 몫은 차수와 상관없이 한 번 쏠 때의 합이 같다(SUM = 6 — 서버가 빈 방에서 재는 것은 1차의 모습이다: sim/caster.luau Caster.profile). 데미지는 패시브의 boost가 올린다.
--   · 따라가는 가시 화살은 서버가 정한다(sim/room.luau kitAfter의 bow) — 여기서는 그 타를 그리기만 한다(procs.thorn).
--   · 그림은 색 번호로 줄인 점 자료(data/fxartIdx.generated.luau)를 처음 그릴 때에야 푼다(client/lune/fxart.luau).
--  옮기며 바뀐 이름: 날아가는 것의 end → finish. 서버에서는 g.hero가 자리를 갖지 않는다(sim/caster.luau의 a.body) — 판정이 도는 길에서는 g.x · g.y · g.dir만 읽는다.
local Fx = require(script.Parent.Parent.fx)
local Common = require(script.Parent.common)
local Origin = require(script.Parent.origin)
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local dash, buff = Common.dash, Common.buff
local floor, sin, cos, min, max, abs, ceil, sqrt, atan2, PI = math.floor, math.sin, math.cos, math.min, math.max, math.abs, math.ceil, math.sqrt, math.atan2, math.pi
local R = Fx.R -- 반올림(그림의 점 자리)

-- 그림의 장: { x, y, 너비, 높이, 기준점 x, 기준점 y } — 공방 assetpack/lune/fx/bow_*.json(도구가 적은 것)과 같다
local CREST = { sig1 = { 0, 0, 7, 6, 3, 3 }, sig2 = { 8, 0, 11, 6, 6, 3 }, sig3 = { 20, 0, 17, 10, 8, 4 } }
local DART = { flash = { 67, 0, 14, 14, 7, 7 }, burst = { 82, 0, 25, 29, 13, 15 }, fade = { 108, 0, 24, 29, 12, 14 } }
local UP = { boom1 = { 59, 0, 15, 15, 8, 7 }, boom2 = { 75, 0, 31, 31, 16, 16 }, boom3 = { 107, 0, 31, 31, 15, 16 }, boom4 = { 139, 0, 31, 31, 16, 16 } } -- 3차 터지는 촉의 폭발 넷
-- 장 하나를 기준점 (x, y)에 찍는다 · flip = 기준점에서 좌우로 뒤집는다 · 그림이 없으면(서버 · 아직 싣지 않은 그림) 그리지 않는다
local function blitF(ctx, img, f, x: number, y: number, flip: boolean?, alpha: number?)
	if img then
		ctx:blit(img, f[1], f[2], f[3], f[4], R(x), R(y), -f[5], -f[6], flip == true, 1, alpha or 1)
	end
end
-- 장 하나를 찍되 x0(게임 세계의 가로 자리)보다 뒤쪽(쏜 사람 쪽)의 점은 그리지 않는다 — 화살이 문장 · 고리에서부터 나오는 것처럼 보인다(dir = 날아가는 쪽).
--  화살의 판정은 몸 앞에서 시작한다(붙어 선 적도 맞는다) · 그림만 문장의 자리에서 시작한다
local function blitCut(ctx, img, f, x: number, y: number, dir: number, x0: number)
	if not img then
		return
	end
	local cut = max(0, f[5] - dir * (R(x) - R(x0)))
	if cut <= 0 then
		ctx:blit(img, f[1], f[2], f[3], f[4], R(x), R(y), -f[5], -f[6], dir < 0, 1, 1)
		return
	end
	-- 2026-12-25 S859(사용자 "동작이나 화살모양등 이상한부분없는지 정확하게 파악하고 문제있으면 고쳐볼래"): 문장이 사라진 뒤에도 뒤따르는 화살이 그 자리에서 칼로 자른 듯한 세로 줄로 잘려 보였다
	--  → 가운데 줄에서 멀수록 더 앞에서 보이기 시작한다(한 점에서 가시처럼 벌어져 나온다). 다 나와 갈수록(cut이 0에 가까울수록) 덜 자른다
	local soft = min(1, cut / 12)
	for j = 0, f[4] - 1 do
		local d = abs(j - f[6])
		local c = min(f[3], cut + R((d * 1.6 + (d % 2) * 2) * soft))
		if c < f[3] then
			ctx:blit(img, f[1] + c, f[2] + j, f[3] - c, 1, R(x), R(y), -f[5] + c, -f[6] + j, dir < 0, 1, 1)
		end
	end
end
local function lerp(a: number, b: number, k: number): number
	return a + (b - a) * max(0, min(1, k))
end
local function alive(m): boolean
	return (m.dead or -1) < 0 -- (서버의 살아 있는 몬스터에는 dead가 없다)
end
local function mxOf(m): number
	return m.aimX or m.x
end

-- ---- 화살의 맞는 높이(평타 · 폭풍 속사 — 2026-12-25 S860 사용자: "아르테 평타기 공격들 y축 판정이 너무 안좋아") ----
--  전에는 화살이 발에서 12점 위로 날며 위아래 6점(폭풍 속사는 5점)만 맞았다: 한 칸 아래 · 두 칸 위의 적 · 뛰어서 쏠 때 발밑의 적을 놓쳤다
--  (사냥터 173곳에서 두 칸 안의 적 가운데 83% — 다른 직업의 1차는 95%). 이제 쏜 사람의 발에서 위로 up · 아래로 down까지 맞는다. 피해 · 앞으로 닿는 거리 · 꿰뚫는 수는 그대로.
--   air = 뛰어서 쏘면 발밑의 땅까지 더 아래로(한 번 뛴 높이 57점 — 그 위는 60점까지) · step = 그 높이 안에 맞을 적이 앞에 있으면 넘어가는 단의 높이(칸 — 없으면 전처럼 한 칸)
--  숫자는 제가 정한 것.
local BAND = { up = 48, down = 20, air = 60, step = 3, slope = 0.6 } -- slope = 그림이 오르내리는 가장 큰 기울기
local function bandOf(g): (number, number) -- 맞는 높이의 맨 위 · 맨 아래(게임 세계의 y)
	return g.y - BAND.up, g.y + BAND.down + math.clamp(g.floorY - g.y, 0, BAND.air)
end
local function spanOf(m): (number, number) -- 그 적의 몸의 맨 위 · 맨 아래(부위가 있는 보스는 그 부위)
	local pb = m.hitBox or m.partBox
	if pb then
		return m.y - pb[4], m.y - pb[3]
	end
	local def = m.def
	local b, foot = def and def.body, m.y - ((def and def.lift or 0) + (m.alt or 0))
	return foot - (if b then b[2] elseif def and def.boss then 26 else 12), foot
end
-- 화살 p의 앞에서 가장 가까운, 아직 이 화살에 맞지 않은 적(맞는 높이 y0 ~ y1 안 · 남은 거리 안)
local function nextOf(g, p, y0: number, y1: number)
	local best, bd = nil, (p.life - p.t) * abs(p.vx) + 10
	for _, m in g.mobs() do
		if p.hitSet[m] == nil and m.hitBox ~= false then
			local d = (mxOf(m) - p.x) * p.dir
			if d >= -6 and d <= bd then
				local top, bottom = spanOf(m)
				if bottom >= y0 and top <= y1 then
					best, bd = m, d
				end
			end
		end
	end
	return best
end
-- 화살의 그림(높이 y)이 그 적의 몸 안쪽(위아래 끝에서 10점)으로 들어가려면 옮겨야 하는 만큼. foot = 쏜 사람의 발: 같은 땅의 적은 6점까지는 옮기지 않는다(그림이 전과 같다)
local function needOf(m, y: number, foot: number): number
	local top, bottom = spanOf(m)
	local k = min(10, (bottom - top) / 2)
	local need = math.clamp(y, top + k, bottom - k) - y
	return if abs(m.y - foot) <= 6 and abs(need) <= 6 then 0 else need
end
-- 판정은 곧게(p.y) 날고, 그림만 다음에 맞을 적의 높이로 조금씩 옮겨 간다(p.mid = 그림의 높이) — 화면만
local function steer(g, p, y0: number, y1: number, dt: number)
	local m = nextOf(g, p, y0, y1)
	local need = if m then needOf(m, p.mid, y0 + BAND.up) else 0
	if need ~= 0 then
		local d = max(0, (mxOf(m) - p.x) * p.dir - g.bodyHalf(m) - p.w / 2)
		local v = abs(p.vx)
		p.mid += math.clamp(need / max(dt, d / v), -v * BAND.slope, v * BAND.slope) * dt
	end
end
-- 화살 하나를 쏜다: o = g.shot의 것(y = 판정이 나는 높이) · mid = 그림이 나는 높이(이어 쏘는 화살이 모두 같은 값 — 발마다 벌어지는 것은 그릴 때 더한다: 따로 셈하면 두 화살이 한 줄에 겹쳤다)
--  · x0 = 화살이 보이기 시작하는 자리(문장 · 톱니 원의 가운데): 그 앞에서는 높이를 옮기지 않는다 · lane = 처음부터 그 적의 높이에서 나갈 수 있는 폭(문장이 큰 만큼 — 없으면 0)
local function arrowShot(g, o, mid: number, x0: number, lane: number)
	local y0, y1 = bandOf(g)
	local p
	o.up, o.down = o.y - y0, y1 - o.y
	o.step = function(): number -- 화살이 단에 닿았다: 몇 칸 높이까지 넘어가나
		return if nextOf(g, p, y0, y1) then BAND.step else 1
	end
	if not g.authority then
		o.mid = mid
		o.update = function(q, dt)
			if (q.x - x0) * q.dir > 0 then
				steer(g, q, y0, y1, dt)
			end
		end
	end
	p = g.shot(o)
	if p.mid and lane > 0 then
		local m = nextOf(g, p, y0, y1)
		if m then
			p.mid += math.clamp(needOf(m, p.mid, g.y), -lane, lane)
		end
	end
	return p
end
-- 맞은 자리의 높이: 화살이 온 높이에서 가장 가까운 몸의 자리
local function hitY(p, m, off: number): number
	local top, bottom = spanOf(m)
	return math.clamp((p.mid or p.y) + off, top - 6, max(top - 6, bottom - 1))
end

local SHOT_OLD = 0.5 -- 옛 나무 활을 들고 있는 시간(아래 oldBowFx)
-- ---- 평타 「마법 화살」 ----
-- 때(초 — 쏘기 동작 20장/초 · 6번째 장(0.25초)에 쏜다)
local SHOT = {
	fps = 20, fire = 5, -- 쏘기 동작의 빠르기 · 쏘는 장
	side = { -11, 15 }, front = { 15, 12 }, -- 문양이 뜨는 자리(몸 옆 — 등 쪽 · 가슴 높이) → 큰 문장이 펼쳐지는 자리(앞 · 가슴 높이): { 앞으로, 발에서 위로 }
	speed = 430, life = 0.55, -- 빛살: 1초에 430점 · 0.55초(= 236점) — 가제
	from = 4, -- 화살(판정)이 나가는 자리(몸에서 앞으로 — 붙어 선 적도 맞는다 · 그림은 문장의 자리 front + 8에서부터 보인다: 아래 fireArrow)
	gap = 0.07, drop = 3, -- 다음 발: 0.07초 뒤 · 3점씩 벌려서(가운데가 가슴 높이)
	lane = { 6, 5, 5, 4 }, -- 그림만의 벌어짐(차수마다 — 판정은 drop 그대로): 3점이면 앞 화살의 꼬리와 뒤 화살의 촉이 맞닿아 한 대가 꺾인 것처럼 보였다(2026-12-25 S859)
	w = 20, h = 12, -- 빛살의 맞는 크기(앞뒤 · 두께 — 맞는 높이는 위 BAND)
	open = { 14, 18, 22, 30 }, -- 큰 문장에서 화살이 나갈 수 있는 폭(가운데에서 위아래로 · 차수마다 — 문장의 높이 46 · 53 · 63 · 83점 안): 높이가 다른 적에게는 그 높이의 자리에서 곧게 나간다
}
-- 차수마다 같은 평타가 세진다(2차 겹쳐 쏘기 · 3차 터지는 촉 · 4차 빛의 화살): n = 화살 수 · pierce = 꿰뚫는 적의 수 · blast = 화살마다 처음 맞은 자리에서 둥글게 터진다 · light = 빛의 화살
--  w = 화살 한 발의 몫 · bw = 터지는 촉의 몫 — 한 번 쏠 때의 합은 언제나 SUM(1차 2 x 3 = 2차 3 x 2 = 3차 3 x (1.4 + 0.6) = 4차 4 x (1.05 + 0.45) = 6).
--  (공방 시험 탭의 시험 단위는 차수마다 6 → 9 → 15 → 20으로 늘었다 — 게임에서는 그 몫을 패시브(평타 강화)의 데미지 +가 맡는다: 설계 combat.js PASSIVE.bw_arrow2 · 3 · 4)
local TIER = {
	{ n = 2, pierce = 3, w = 3 },
	{ n = 3, pierce = 5, w = 2 },
	{ n = 3, pierce = 5, blast = true, w = 1.4, bw = 0.6 },
	{ n = 4, pierce = 8, blast = true, light = true, w = 1.05, bw = 0.45 },
}
local BLAST = { hw = 18, h = 34, life = 0.26 }
-- 4차 「빛의 화살」의 폭발은 더 크다(47 x 47점 · 3차 것은 31 x 31). 판정도 그림만큼 넓다(가제)
local BOOMT = { big1 = { 0, 0, 47, 47, 24, 23 }, big2 = { 48, 0, 47, 47, 23, 23 } }
local BLAST_BIG = { hw = 27, h = 46, life = 0.3 }
-- 폭발 뒤의 검은 기운(3차 37 x 35 · 4차 47 x 46점): 밝은 폭발보다 0.1초 더 남아, 밝은 심이 꺼진 뒤 검은 불꽃이 드러난다
local DARKB = { k3 = { 0, 0, 37, 35, 18, 17 }, k4 = { 38, 0, 47, 46, 23, 23 } }

-- 지금의 평타 차수: 내 것 · 서버 = 배운 평타 강화 패시브 · 다른 사람의 것 = 서버가 알린 차수(스킬의 lv 자리 — 아래 actLv)
local function tierOf(g): number
	if g.authority or g.own then
		return if g.sk("bw_arrow4") > 0 then 4 elseif g.sk("bw_arrow3") > 0 then 3 elseif g.sk("bw_arrow2") > 0 then 2 else 1
	end
	return math.clamp(floor(g.lv or 1), 1, 4)
end
-- 하얀 화살(2026-12-24 S851 — 사용자 "원래 마법화살 처음배울때는 / 백색이었다가 검은용 봉인하면서 / 여파가 나타나서 검은이펙트되는걸로 / 약간 루미너스느낌"):
--  1차 동안은 같은 그림을 흰 계열로 찍는다(이름 뒤의 「~w」 — client/lune/fxart.luau) → 2차 전직(Lv.30 — 검은 용의 힘이 깨어난 뒤)부터 지금의 그림 그대로. 색은 제가 정한 것.
local WHITE_TONE = { n = 0xd4ddee, l = 0xf0f4fc, w = 0xffffff, d = 0xaab7d2 }
local THORN_WHITE = 0x7886a4
local function artT(g, name: string, tier: number?)
	return if tier == 1 then g.art[name .. "~w"] else g.art[name]
end
local function toneT(g, tier: number?)
	return if tier == 1 then WHITE_TONE else g.tone
end
-- 패시브의 그 값 x 배운 세기(레벨 1에서 0.7 · 마스터에서 1 — sim/hero.luau Hero.skillScale과 같은 셈)
local function passK(g, id: string, key: string): number
	local def, lv = COMBAT.passive[id], g.sk(id)
	if not def or lv <= 0 then
		return 0
	end
	return (def.fx[key] or 0) * (0.7 + 0.3 * (if def.max > 1 then (lv - 1) / (def.max - 1) else 1))
end

-- 터짐의 그림. 화살이 0.07초 사이로 같은 적에 이어 맞는다 — 전에는 발마다 검은 기운 + 밝은 터짐을 새로 겹쳐 찍어, 뒤 발의 검은 기운이 앞 발의 밝은 터짐을 덮고(검정 · 보라가 번갈아 번쩍였다)
--  자리도 3점씩 어긋나 뭉개진 덩어리로 보였다. 이제 같은 적의 터짐은 하나다: 이어 맞으면 그 자리에서 다시 활짝 타오른다(2026-12-25 S859)
local BOOM_KEEP = 0.5 -- 한 터짐이 이어지는 가장 긴 시간(초 — 그다음 발은 새 터짐)
local function boomShow(g, m, x: number, y: number, big: boolean, B)
	local S = g.s.booms
	if not S then
		S = setmetatable({}, { __mode = "k" })
		g.s.booms = S
	end
	local L = B.life + 0.1
	local b = S[m]
	if b and b.big == big and g.clock - b.at < L and g.clock - b.born < BOOM_KEEP then
		b.at, b.n = g.clock, b.n + 1
		g.fx.shards(b.x, b.y, 1, g.tone, { kind = "tri", speed = 110, up = 40, life = 0.35, r = if big then 20 else 13 })
		return
	end
	b = { x = x, y = y, at = g.clock, born = g.clock, big = big, n = 1 }
	S[m] = b
	local D = if big then DARKB.k4 else DARKB.k3
	g.fx.add(BOOM_KEEP + L, function(ctx)
		local t = g.clock - b.at
		if t > L then
			return
		end
		local k = t / B.life
		blitF(ctx, g.art.bw_dark_boom, D, b.x, b.y, false, if t < 0.03 and b.n == 1 then 0.5 elseif k < 1 then 1 else max(0, 1 - (t - B.life) / 0.1))
		if k >= 1 then
			return
		end
		if b.n > 1 then -- 이어 맞은 터짐: 처음의 반짝임 없이 활짝 핀 장부터
			k = max(k, 0.16)
		end
		if big then
			if k < 0.14 then
				blitF(ctx, g.art.bw_up, UP.boom1, b.x, b.y, false)
			else
				blitF(ctx, g.art.bw_boom_top, if k < 0.6 then BOOMT.big1 else BOOMT.big2, b.x, b.y, false)
			end
		else
			blitF(ctx, g.art.bw_up, if k < 0.15 then UP.boom1 elseif k < 0.5 then UP.boom2 elseif k < 0.78 then UP.boom3 else UP.boom4, b.x, b.y, false)
		end
	end)
	g.fx.shards(x, y, if big then 5 else 3, g.tone, { kind = "tri", speed = if big then 120 else 90, up = 40, life = 0.35, r = if big then 20 else 13 })
end
local function blastFx(g, m, y: number, big: boolean, w: number)
	local x = mxOf(m)
	local B = if big then BLAST_BIG else BLAST
	if not g.authority then
		boomShow(g, m, x, y, big, B)
	end
	g.hitAt(x, m.y, B.hw, B.h, w, { proc = true })
end

-- 문양 → 큰 문장(캐릭터를 따라다닌다 — 걸으며 쏘아도 몸 옆에 붙어 있다). 차수가 오르면 문장도 커지고, 검은 기운이 밝은 그림 뒤에 짙어진다(1차 없음 → 4차 가장 크게)
--  큰 문장은 여덟 장의 흐름: 펼쳐짐 셋 → 다 펴짐 → 발사(화살이 나가는 때와 같다) → 마무리 셋. 장의 기준점 = 문장의 가운데 줄과 심의 별 — 여덟 장이 같은 자리에 선다.
--  때(초): 문양이 몸 옆에 떠서 앞으로 온다 0 → 0.12 · 펼쳐짐 0.12 → 0.25 · 발사 0.25 → 0.31 · 마무리 0.31 → 0.50. 가벼운 활이 걸리면 이 흐름도 같이 빨라진다.
local DARKC = { [2] = { 0, 0, 21, 46, 8, 23, -9 }, [3] = { 22, 0, 36, 68, 17, 34, -8 }, [4] = { 59, 0, 52, 90, 27, 45, -6 } } -- 일곱째 수 = 검은 기운을 놓는 자리(가운데 줄에서 뒤로)
local SEQ = {
	{ art = "bw_seq1", f = { { 0, 0, 7, 19, 5, 9 }, { 8, 0, 13, 26, 9, 12 }, { 22, 0, 16, 36, 11, 17 }, { 39, 0, 21, 42, 15, 20 }, { 61, 0, 36, 46, 17, 22 }, { 98, 0, 15, 41, 13, 20 }, { 114, 0, 18, 46, 14, 22 }, { 133, 0, 20, 43, 14, 20 } } },
	{ art = "bw_seq2", f = { { 0, 0, 7, 19, 4, 9 }, { 8, 0, 13, 34, 9, 16 }, { 22, 0, 21, 47, 14, 23 }, { 44, 0, 33, 51, 19, 25 }, { 78, 0, 41, 53, 20, 26 }, { 120, 0, 19, 50, 14, 25 }, { 140, 0, 25, 52, 13, 26 }, { 166, 0, 23, 51, 13, 26 } } },
	{ art = "bw_seq3", f = { { 0, 0, 8, 25, 5, 12 }, { 9, 0, 18, 39, 10, 19 }, { 28, 0, 26, 53, 14, 26 }, { 55, 0, 40, 63, 20, 31 }, { 96, 0, 52, 63, 21, 31 }, { 149, 0, 24, 62, 16, 30 }, { 174, 0, 26, 61, 15, 30 }, { 201, 0, 21, 58, 13, 28 } } },
	{ art = "bw_seq4", f = { { 0, 0, 15, 23, 9, 11 }, { 16, 0, 24, 45, 14, 22 }, { 41, 0, 36, 59, 18, 29 }, { 78, 0, 50, 72, 26, 35 }, { 129, 0, 59, 83, 30, 40 }, { 189, 0, 29, 72, 21, 36 }, { 219, 0, 30, 80, 26, 39 }, { 250, 0, 16, 78, 23, 38 } } },
}
local SEQT, SEQ0, SEQEND, CORE = { 0.155, 0.19, 0.22, 0.25, 0.31, 0.37, 0.43 }, 0.12, 0.5, { 21, 12 } -- 장이 바뀌는 때 · 문장의 가운데 줄이 서는 자리(앞으로 21 · 발에서 위로 12)
-- 옛 나무 활(2026-12-26 S864 — 「마지막 싸움」: 오천 년 전의 아르테는 나무 활에 시위를 걸고 쏘았다): 큰 문장 대신 손에 든 활 — 메기고 · 당기고 · 놓는다. 판정 · 화살 수는 1차 그대로(그림만)
--  장 = 당기지 않음 · 반 · 다 당김 · 놓음(기준점 = 활의 손잡이) · 화살 두 장(깃이 떤다) — 공방 assetpack/lune/fx/bow_old.png
local OLD = { bow = { { 0, 0, 14, 26, 6, 13 }, { 15, 0, 15, 26, 9, 13 }, { 31, 0, 14, 24, 10, 12 }, { 46, 0, 8, 26, 6, 13 } }, arrow = { { 55, 0, 21, 5, 15, 2 }, { 77, 0, 21, 5, 15, 2 } }, at = { 12, 13 } }
local function oldOf(g): boolean
	return not g.authority and g.hero ~= nil and g.hero.oldBow == true
end
local function oldBowFx(g)
	local hero = g.hero
	g.fx.add(SHOT_OLD, function(ctx, k)
		local t = k * SHOT_OLD
		local i = if t < 0.07 then 1 elseif t < 0.14 then 2 elseif t < 0.25 then 3 else 4
		blitF(ctx, g.art.bw_old, OLD.bow[i], hero.x + hero.dir * OLD.at[1], hero.y - OLD.at[2], hero.dir < 0)
	end)
end
local function crestFx(g, tier: number)
	if oldOf(g) then
		return oldBowFx(g)
	end
	local S, hero = SEQ[tier], g.hero
	local T = SEQEND / (if g.has("bw_haste") then 1.25 else 1)
	g.fx.add(T, function(ctx, k)
		local t, dir = k * SEQEND, hero.dir
		if t < SEQ0 then
			local m = (t - 0.04) / 0.08
			blitF(ctx, artT(g, "bw_crest", tier), if t < 0.04 then CREST.sig1 elseif t < 0.08 then CREST.sig2 else CREST.sig3, hero.x + dir * lerp(SHOT.side[1], SHOT.front[1], m), hero.y - lerp(SHOT.side[2], SHOT.front[2], m), dir < 0)
			return
		end
		local i = 0
		while i < #SEQT and t >= SEQT[i + 1] do
			i += 1
		end
		local x, y, D = hero.x + dir * CORE[1], hero.y - CORE[2], DARKC[tier]
		if D and i >= 2 and i <= 6 then -- 검은 기운이 먼저(뒤에): 다 펴지기 직전에 피어나 마무리 때 옅어진다
			blitF(ctx, g.art.bw_dark_crest, D, x + dir * D[7], y, dir < 0, if i == 2 then 0.6 elseif i <= 4 then 1 elseif i == 5 then 0.8 else 0.45)
		end
		blitF(ctx, artT(g, S.art, tier), S.f[i + 1], x, y, dir < 0)
	end)
end
-- 맞은 자리의 터짐(반짝 → 터짐 → 흩어짐 · 0.2초) + 속 빈 세모 파편
local function burstFx(g, x: number, y: number, dir: number, tier: number?)
	g.fx.add(0.2, function(ctx, k)
		blitF(ctx, artT(g, "bw_dart", tier), if k < 0.22 then DART.flash elseif k < 0.66 then DART.burst else DART.fade, x, y, dir < 0)
	end)
	g.fx.shards(x, y, 2, toneT(g, tier), { kind = "tri", speed = 80, up = 30, life = 0.3, dir = dir, spread = 0.9, r = 11 })
end
-- 투사체(사용자 2026-12-23 "투사체들 좀더 얇고 날카로운느낌으로"): 가늘고 곧은 화살. 기준점 = 촉 가까이(판정 상자의 앞끝과 촉이 맞는다)
local SHOTF = { dart1 = { 0, 0, 51, 8, 41, 4 }, dart2 = { 52, 0, 48, 8, 38, 4 }, light1 = { 101, 0, 75, 12, 63, 8 }, light2 = { 177, 0, 72, 12, 60, 8 } }
-- 화살 뒤의 검은 기운(2차 47 x 9 · 3차 64 x 18 · 4차 82 x 25점 · 두 장씩 깜빡임). 기준점 = 화살의 기준점과 같은 자리
local DARKS = { [2] = { { 0, 0, 47, 9, 34, 4 }, { 48, 0, 47, 9, 34, 4 } }, [3] = { { 96, 0, 64, 18, 51, 8 }, { 161, 0, 65, 18, 52, 8 } }, [4] = { { 227, 0, 82, 25, 67, 14 }, { 310, 0, 82, 25, 67, 13 } } }
local function fireArrow(g, tier: number, k: number)
	local T, dir = TIER[tier], g.dir
	local y = g.y - SHOT.front[2] + R((k - (T.n - 1) / 2) * SHOT.drop)
	local mid = k - (T.n - 1) / 2
	local vy = R(mid * SHOT.lane[tier]) -- 그림이 벌어지는 만큼(p.mid에서 — 판정의 drop보다 넓다)
	local lead = SHOT.front[1] + 8 - SHOT.from -- 판정이 문장의 자리보다 이만큼 먼저 나간다(그만큼 더 날아 닿는 거리는 그대로)
	local life = SHOT.life * (1 + passK(g, "bw_far", "arrowFar")) + lead / SHOT.speed -- 먼 화살(2차 패시브): 화살이 더 멀리 간다
	local x0 = g.fwd(CORE[1]) -- 문장의 가운데 줄: 화살의 그림은 여기서부터 보인다
	local old = oldOf(g)
	arrowShot(g, { x = g.fwd(SHOT.from), y = y, vx = dir * SHOT.speed, life = life, w = SHOT.w, h = SHOT.h, dmg = T.w, n = 0, -- (한 칸 높이의 단은 언제나 넘어간다: 화살은 발에서 12점 위로 날아 한 칸짜리 단마다 막혔다 — 층진 언덕이 많은 「사슴신의 숲」 · 2026-12-24 S851)
		draw = function(ctx, p)
			local f2 = floor(p.t * 16) % 2 == 1
			if old then
				blitCut(ctx, g.art.bw_old, OLD.arrow[if f2 then 2 else 1], p.x, p.mid + vy, dir, x0 - dir * 8)
				return
			end
			if DARKS[tier] then
				blitCut(ctx, g.art.bw_dark_shot, DARKS[tier][if f2 then 2 else 1], p.x, p.mid + vy, dir, x0)
			end
			if T.light then
				blitCut(ctx, g.art.bw_shot, if f2 then SHOTF.light2 else SHOTF.light1, p.x, p.mid + vy, dir, x0)
			else
				blitCut(ctx, artT(g, "bw_shot", tier), if f2 then SHOTF.dart2 else SHOTF.dart1, p.x, p.mid + vy, dir, x0)
			end
		end,
		onHit = function(p, m)
			if T.blast and p.n == 0 then
				blastFx(g, m, hitY(p, m, vy), T.light == true, T.bw)
			else
				burstFx(g, mxOf(m) - dir * 3, hitY(p, m, vy), dir, tier)
			end
			p.n += 1
			if p.n >= T.pierce then
				p.dead = true
			end
		end,
		finish = function(p, wall)
			if wall then
				burstFx(g, p.x, (p.mid or p.y) + vy, dir, tier)
			elseif not p.dead then
				g.fx.add(0.08, function(ctx)
					blitF(ctx, artT(g, "bw_dart", tier), DART.flash, p.x, p.mid + vy, dir < 0)
				end)
			end
		end,
	}, g.y - SHOT.front[2], x0, SHOT.open[tier])
end
-- 장면(퀘스트 연출)의 화살 한 대: 판정 없이 그림만 — 공방 bowKit.js sceneArrow와 같은 셈. from = { x, y, dir } · toX = 꽂히는 곳 ·
--  o.black = 깨어난 검은 화살(3차의 그림) · o.hand = 손으로 쏘는 숲의 화살(문장 없이) · o.toY = 꽂힐 것의 발밑. 꽂힐 때까지의 초를 돌려준다
local function sceneArrow(g, from, toX: number, o): number
	local black, hand = o.black == true, o.hand == true
	local tier, dir = if black then 3 else 1, if toX >= from.x then 1 else -1
	local y, y1 = from.y - SHOT.front[2], (o.toY or from.y) - SHOT.front[2]
	local x0, T0 = from.x + dir * (if hand then 8 else SHOT.front[1] + 8), if hand then 0.05 else 0.25
	local hitT = T0 + abs(toX - x0) / SHOT.speed
	if not hand then
		crestFx({ fx = g.fx, art = g.art, tone = g.tone, hero = from, has = function()
			return false
		end }, tier)
	end
	g.fx.add(hitT + 0.2, function(ctx, q)
		local t = q * (hitT + 0.2)
		if t < T0 then
			return
		elseif t < hitT then
			local x, f2 = x0 + dir * (t - T0) * SHOT.speed, floor(t * 16) % 2 == 1
			local yy = y + (y1 - y) * min(1, (t - T0) / max(0.01, hitT - T0))
			if black then
				blitF(ctx, g.art.bw_dark_shot, DARKS[3][if f2 then 2 else 1], x, yy, dir < 0)
			end
			blitF(ctx, artT(g, "bw_shot", tier), if f2 then SHOTF.dart2 else SHOTF.dart1, x, yy, dir < 0)
			return
		end
		local k = (t - hitT) / 0.2
		if black then
			blitF(ctx, g.art.bw_dark_boom, DARKB.k3, toX, y1, false, if k < 0.7 then 1 else (1 - k) / 0.3)
		end
		blitF(ctx, artT(g, "bw_dart", tier), if k < 0.22 then DART.flash elseif k < 0.66 then DART.burst else DART.fade, toX, y1, dir < 0)
	end)
	return hitT
end
local function shootArrow(g)
	local tier = tierOf(g)
	if not g.authority and g.hero then
		g.hero.bwTier = tier -- (따라가는 가시도 그 차수의 색으로 — 아래 thorn: 다른 사람의 화면에는 가시의 차수가 따로 오지 않는다)
	end
	fireArrow(g, tier, 0)
	for k = 1, TIER[tier].n - 1 do
		g.after(SHOT.gap * k, function()
			fireArrow(g, tier, k)
		end)
	end
end

-- ---- 사출기 「따라가는 화살」: 검은 가시(사용자 2026-12-23 "사출기도 좀더 가시같은느낌으로 … 자동으로 적을 탐지해서 날아가는 유도미사일같은 느낌으로") ----
--  서버가 정한다(sim/room.luau kitAfter — 확률 · 누구에게 · 피해). 여기서는 그 타를 그린다: 몸 뒤쪽에서 가시가 돋아 위 · 뒤로 튀어 오른 뒤 그 적에게 휘어 날아가 박힌다(닿은 순간에 숫자).
--  날아가는 방향의 그림: 세 방향(0 · 22.5 · 45도)의 그림을 좌우 · 상하로 뒤집고 x · y를 맞바꿔(점을 그대로 옮긴다 — 돌리거나 기울이지 않는다) 열여섯 방향을 낸다.
local THORN = {
	s = { { 0, 0, 22, 6, 12, 3 }, { 23, 0, 23, 12, 11, 6 }, { 47, 0, 19, 20, 9, 10 } }, sprout = { 67, 0, 16, 15, 8, 8 },
	g = { { 84, 0, 37, 10, 19, 6 }, { 122, 0, 37, 16, 18, 8 }, { 160, 0, 29, 29, 15, 14 } }, gsprout = { 190, 0, 25, 26, 13, 15 },
	hit = { { 216, 0, 18, 17, 9, 10 }, { 235, 0, 30, 28, 15, 15 } }, ghit = { { 266, 0, 32, 30, 17, 17 }, { 299, 0, 36, 34, 18, 18 } },
}
local SEEK = { v0 = 150, acc = 1000, top = 470, turn0 = 3.5, turn1 = 26, life = 1.5, tip = 9 } -- v0 → top: 튀어 오를 때는 느리고 점점 빨라진다 · turn0 + turn1 x 시간: 처음에는 크게 돌고 갈수록 날카롭게 꺾는다(초당 라디안) — 가제
local THORN_DARK, THORN_TIP = 0x232931, 0x7a4fb8 -- 지나온 길의 색(검은 가시 줄기 · 끝은 짙은 보라)
local function blitDir(ctx, img, F3, x: number, y: number, vx: number, vy: number) -- 날아가는 방향(vx, vy — 화면의 아래가 +)에 가장 가까운 열여섯 방향의 그림
	if not img then
		return
	end
	local a = atan2(abs(vy), abs(vx))
	local swap = a > PI / 4
	if swap then
		a = PI / 2 - a
	end
	local f = F3[min(2, R(a / (PI / 8))) + 1]
	local sx, sy = if vx < 0 then -1 else 1, if vy > 0 then -1 else 1
	if swap then
		ctx:blitMap(img, f[1], f[2], f[3], f[4], x, y, f[5], f[6], 0, -sy, -sx, 0)
	else
		ctx:blitMap(img, f[1], f[2], f[3], f[4], x, y, f[5], f[6], sx, 0, 0, sy)
	end
end
local function thorn(g, m, o)
	local big = g.sk("bw_seek4") > 0 -- 별빛 화살(4차): 가시가 커진다
	local tier = if g.own then tierOf(g) else (g.hero and g.hero.bwTier) or 2 -- 1차 = 하얀 가시
	local F3, HIT = if big then THORN.g else THORN.s, if big then THORN.ghit else THORN.hit
	local i, dir = o.i or 0, g.dir
	local x0, y0 = o.sx or (g.x - dir * 9), o.sy or (g.y - 24)
	local landed = false
	local function land()
		if not landed then
			landed = true
			o.land()
		end
	end
	g.after(i * 0.08, function()
		g.fx.add(0.12, function(ctx, k) -- 몸 뒤에서 가시가 돋는다
			blitF(ctx, artT(g, "bw_thorn", tier), if big then THORN.gsprout else THORN.sprout, x0, y0 + 2, false, if k < 0.7 then 1 else 0.6)
		end)
		g.after(0.06, function()
			local off = 0.35 + i * 0.55 + (g.rnd() - 0.5) * 0.3
			local a0 = -PI / 2 - dir * off -- 위 + 조금 뒤로 튀어 오른다(둘째는 더 뒤로 — 부채꼴)
			g.shot({ x = x0, y = y0, vx = cos(a0) * SEEK.v0, vy = sin(a0) * SEEK.v0, a = a0, sp = SEEK.v0, m = m, life = SEEK.life, ghost = true, trail = {},
				update = function(p, dt)
					table.insert(p.trail, { p.x, p.y })
					if #p.trail > 7 then
						table.remove(p.trail, 1)
					end
					p.sp = min(SEEK.top, p.sp + SEEK.acc * dt)
					if p.m and alive(p.m) then
						local tx, ty = g.spot(p.m, 7)
						local d = atan2(ty - p.y, tx - p.x) - p.a
						d = atan2(sin(d), cos(d))
						local turn = (SEEK.turn0 + SEEK.turn1 * p.t) * dt
						p.a += max(-turn, min(turn, d))
						if sqrt((tx - p.x) ^ 2 + (ty - p.y) ^ 2) < SEEK.tip + p.sp * dt then
							p.dead, p.struck = true, true
							g.fx.add(0.16, function(ctx, k)
								blitF(ctx, artT(g, "bw_thorn", tier), if k < 0.45 then HIT[1] else HIT[2], tx, ty, false, if k > 0.75 then 0.6 else 1)
							end)
							if i % 2 == 0 then -- (가시는 둘씩 · 화살마다 나가 한 적에 여덟까지 박힌다 — 세모 파편은 둘에 하나만)
								g.fx.shards(tx, ty, 1, toneT(g, tier), { kind = "tri", speed = 70, up = 24, life = 0.28, r = if big then 13 else 9 })
							end
							land()
						end
					else
						p.dead = true -- 노리던 적이 먼저 쓰러졌다
					end
					p.vx, p.vy = cos(p.a) * p.sp, sin(p.a) * p.sp
				end,
				draw = function(ctx, p) -- 지나온 길(검은 가시 줄기 — 휘는 길이 보인다) → 가시
					local tr = p.trail
					for j = 2, #tr do
						local ax, ay, bx, by = tr[j - 1][1], tr[j - 1][2], tr[j][1], tr[j][2]
						local n = max(1, ceil(sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)))
						ctx:style(if tier == 1 then (if j > #tr - 2 then WHITE_TONE.d else THORN_WHITE) elseif j > #tr - 2 then THORN_TIP else THORN_DARK)
						ctx:alpha(if j < 4 then 0.45 else 1)
						for q = 0, n - 1 do
							ctx:rect(R(ax + (bx - ax) * q / n), R(ay + (by - ay) * q / n), 1, 1)
						end
					end
					ctx:alpha(1)
					blitDir(ctx, artT(g, "bw_thorn", tier), F3, p.x, p.y, p.vx, p.vy)
				end,
				finish = function(p)
					if not p.struck then
						g.fx.add(0.1, function(ctx)
							blitF(ctx, artT(g, "bw_thorn", tier), THORN.hit[2], p.x, p.y, false, 0.5)
						end)
					end
					land() -- (닿기 전에 끝났어도 숫자는 띄운다 — 피해는 서버가 이미 넣었다)
				end,
			})
		end)
	end)
end

-- ---- 극딜기 「폭풍 속사」(4차 · 누르고 있는 스킬): 「폭풍 기관」 ----
--  2026-12-23 S848 사용자: "폭풍속사 이펙트 더 작아야하고 방향이 반대잖아지금 / 그리고 톱니같은거 계속돌아가야하고 화살은 그 톱니 원 안에서 나가는거야" — 공방 js/lune/bowKit.js ENG와 같은 표 · 같은 박자(까닭과 분석은 그 파일).
--  누르면 깃 봉오리 → 하얗게 번쩍이며 빛줄기가 한 번 지나감 → 깃 여섯이 등 뒤로 쫙(0.2초) → 누르는 동안 맨 앞의 톱니 원이 계속 돌고 · 뒤의 큰 원 안에서 빛이 0.3초마다 커졌다 흩어지고 · 깃이 떨린다 →
--  화살은 톱니 원의 구멍 한가운데에서 1초에 8발 → 떼면(또는 5초) 원이 갈라지고 깃이 풀려 뒤로 흩어진다. 다 펼치면 약 56 x 78점(그 전 94 x 124). 층: 깃 · 큰 원 = 몸 뒤 / 톱니 원 · 화살 = 몸 앞. 화면은 흔들지 않는다.
--  표의 줄 = { 그림, { x, y, w, h, 기준점 x, y } } — 기준점 = 톱니 원의 한가운데
local ENG = { sprout = {"bw_eng_o", {0, 0, 26, 60, 30, 30}}, half = {"bw_eng_o", {27, 0, 40, 76, 44, 38}}, burst = {"bw_eng_o", {68, 0, 46, 114, 50, 57}}, wing = {{"bw_eng_w", {0, 0, 44, 76, 45, 37}}, {"bw_eng_w", {45, 0, 44, 78, 45, 38}}, {"bw_eng_w", {45, 0, 44, 78, 45, 38}}, {"bw_eng_w", {0, 0, 44, 76, 45, 37}}, {"bw_eng_w", {90, 0, 44, 74, 45, 37}}}, gear = {{"bw_eng_r", {0, 0, 15, 33, 8, 17}}, {"bw_eng_r", {16, 0, 15, 35, 8, 18}}, {"bw_eng_r", {32, 0, 15, 32, 8, 16}}, {"bw_eng_r", {48, 0, 15, 32, 8, 16}}, {"bw_eng_r", {64, 0, 15, 35, 8, 18}}}, disc = {{"bw_eng_r", {80, 0, 17, 47, 26, 24}}, {"bw_eng_r", {98, 0, 17, 47, 26, 24}}, {"bw_eng_r", {116, 0, 17, 47, 26, 24}}, {"bw_eng_r", {134, 0, 17, 47, 26, 24}}, {"bw_eng_r", {152, 0, 17, 47, 26, 24}}}, lance = {"bw_eng_e", {116, 0, 60, 8, 44, 3}}, apart = {"bw_eng_e", {0, 0, 60, 82, 49, 40}}, scatter = {"bw_eng_e", {61, 0, 54, 92, 50, 45}}, arrow = {{"bw_eng_s", {0, 0, 51, 8, 41, 4}}, {"bw_eng_s", {52, 0, 51, 9, 41, 4}}, {"bw_eng_s", {104, 0, 51, 9, 41, 4}}}, flash = {{"bw_eng_s", {156, 0, 15, 18, 8, 9}}, {"bw_eng_s", {172, 0, 28, 31, 14, 12}}} }
local RAPID = { every = 0.125, max = 5, min = 0.4, gate = 24, from = 4, up = 14, lanes = { 0, -2, 1, 2, -1, 0 }, speed = 640, life = 0.42, w = 30, h = 10, dmg = 2, pierce = 3, beat = 0.06, open = { 0.06, 0.12, 0.2 } }
local function engF(ctx, g, e, x: number, y: number, flip: boolean, a: number?)
	blitF(ctx, g.art[e[1]], e[2], x, y, flip, a)
end
local ringF = engF -- (각성기의 사슴도 같은 꼴의 표를 쓴다)
local function rapidShot(g)
	local dir = g.dir
	local n = (g.s.rapidN or 0) + 1
	g.s.rapidN, g.s.rapidAt = n, g.clock
	local y, x0 = g.y - RAPID.up + RAPID.lanes[n % #RAPID.lanes + 1], g.fwd(RAPID.gate)
	-- 빛 조각이 톱니 원의 가장자리에서 뒤로 흘러간다
	g.fx.shards(x0 - dir * 6, g.y - RAPID.up + (if n % 2 == 1 then -13 else 13), 1, g.tone, { kind = if n % 4 < 2 then "tri" else "dot", speed = 120, up = 4, grav = 0, life = 0.32, dir = -dir, spread = 0.35 })
	-- 판정은 몸 앞(from)에서 나간다(붙어 선 적도 맞는다 — 원의 자리보다 먼저 나가는 만큼 더 난다) · 그림은 톱니 원의 구멍에서부터 보인다
	arrowShot(g, { x = g.fwd(RAPID.from), y = y, vx = dir * RAPID.speed, life = RAPID.life + (RAPID.gate + 12 - RAPID.from) / RAPID.speed, w = RAPID.w, h = RAPID.h, dmg = RAPID.dmg, n = 0,
		draw = function(ctx, p)
			local e = ENG.arrow[floor(p.t * 24 + n) % 3 + 1]
			blitCut(ctx, g.art[e[1]], e[2], p.x, p.mid, dir, x0)
		end,
		onHit = function(p, m)
			local hx, hy = mxOf(m) - dir * 3, hitY(p, m, 0)
			g.fx.add(0.09, function(ctx)
				blitF(ctx, g.art.bw_dart, DART.flash, hx, hy, dir < 0)
			end)
			if n % 2 == 1 then
				g.fx.shards(mxOf(m), hy, 1, g.tone, { kind = "tri", speed = 70, up = 24, life = 0.25, dir = dir, spread = 1, r = 9 })
			end
			p.n += 1
			if p.n >= RAPID.pierce then
				p.dead = true
			end
		end,
	}, y, x0, 0) -- (0 = 화살은 언제나 톱니 원의 구멍 한가운데에서 나간다)
end
-- 폭풍 속사를 누르고 있는 동안의 때(초 — 아니면 nil)
local function engOn(g): number?
	local sk = g.hero.skill
	return if sk and sk.def.id == "bw_rapid" and sk.i == 1 then sk.t else nil
end
-- 몸 뒤: 깃 · 큰 원(깃은 0.09초마다 보통 · 펼침 · 펼침 · 보통 · 오므림 / 큰 원은 0.06초마다 다섯 장 — 눈금이 돌고 빛이 커졌다 흩어진다)
local function engineBack(ctx, g)
	local t = engOn(g)
	if not t then
		return
	end
	local hero = g.hero
	local x, y, flip = hero.x + hero.dir * RAPID.gate, hero.y - RAPID.up, hero.dir < 0
	local a, b, c = RAPID.open[1], RAPID.open[2], RAPID.open[3]
	engF(ctx, g, if t < a then ENG.sprout elseif t < b then ENG.half elseif t < c then ENG.burst else ENG.wing[floor((t - c) / 0.09) % 5 + 1], x, y, flip)
	if t >= a then
		engF(ctx, g, if t < b then ENG.disc[3] elseif t < c then ENG.disc[4] else ENG.disc[floor((t - c) / RAPID.beat) % 5 + 1], x, y, flip)
	end
end
-- 몸 앞: 톱니 원(계속 돈다) · 펼쳐질 때 빛줄기 한 번 · 화살이 나가는 순간 구멍의 섬광
local function engineFront(ctx, g)
	local t = engOn(g)
	if not t then
		return
	end
	local hero = g.hero
	local x, y, flip = hero.x + hero.dir * RAPID.gate, hero.y - RAPID.up, hero.dir < 0
	local a, b, c = RAPID.open[1], RAPID.open[2], RAPID.open[3]
	if t >= a and t < b + 0.04 then
		engF(ctx, g, ENG.lance, x, y, flip)
	end
	if t >= a then
		engF(ctx, g, ENG.gear[floor(t / RAPID.beat) % 5 + 1], x, y, flip)
	end
	if t >= b and t < c then
		engF(ctx, g, ENG.flash[2], x, y, flip)
	elseif g.clock - (g.s.rapidAt or -1) < 0.05 then
		engF(ctx, g, ENG.flash[1], x, y, flip)
	end
end
local function stormEnd(g) -- 뗐다: 두 원이 갈라지고 깃이 풀려 뒤로 흩어진다
	local x, y, dir = g.fwd(RAPID.gate), g.y - RAPID.up, g.dir
	g.fx.add(0.3, function(ctx, k)
		engF(ctx, g, if k < 0.3 then ENG.apart else ENG.scatter, x - dir * k * 10, y, dir < 0, if k < 0.55 then 1 else (1 - k) / 0.45)
	end)
end

-- ---- 광역기 「화살 비」(3차): 머리 위 하늘에 넓은 문장이 열리고, 가는 빛의 화살이 곧게 떨어진다 ----
--  화면에 보이는 대부분(좌우 180 · 위 140 · 아래 80 — 다른 직업의 광역기와 같은 넓이) · 위층 · 아래층의 적까지 · 피해는 약하다
local RAINF = { splash1 = { 71, 0, 27, 15, 13, 15 }, splash2 = { 99, 0, 26, 18, 13, 18 } } -- 땅의 튐의 기준점 = 그림의 맨 아래(땅) · (이 그림판의 옛 하늘 문장 · 옛 화살은 쓰지 않는다)
local RAIN = { x = 180, up = 140, down = 80, sky = 74, fall = 520, dmg = 3, extra = 9 }
-- 2026-12-25 S859(사용자 "스킬이펙트도 종합점검해봐"): 하늘의 문장이 29 x 13점으로 너무 작고, 떨어지는 화살이 뭉툭한 흰 막대였다 → 새로 그림(raw_bow85 · 86.png → fx/bow_drop.png · bow_sky2.png)
--  하늘이 실눈처럼 갈라지고 → 열리고 → 활짝(83 x 32점 — 안에 화살 다섯이 매달려 있다) → 닫히며 흩어진다. 화살은 가는 흰 심의 바늘(오른쪽을 보게 그린 것을 직각으로 세운다)
local GATE = { { 0, 0, 23, 6, 11, 4 }, { 24, 0, 55, 16, 27, 13 }, { 80, 0, 83, 32, 41, 21 }, { 164, 0, 73, 22, 36, 13 } }
local GATET = { 0.05, 0.12, 0.52, 0.66 } -- 장이 바뀌는 때(초)
local DROP = { { 0, 0, 38, 7, 38, 3 }, { 39, 0, 38, 7, 38, 3 } } -- 기준점 = 촉 끝
-- 하늘에서 x로 곧게 떨어지는 것이 닿는 땅: 화면 위에서부터 처음 만나는 발판의 윗면(없으면 nil — 그 화살은 그리지 않는다). 천장이 있는 맵이면 내 머리 위에서부터 찾는다
--  (2026-12-25 S859: 전에는 빈 땅의 화살이 모두 내 발 높이에서 터져, 높은 발판에서 쓰면 땅이 없는 허공에서 터졌다)
local function landAt(g, x: number): number?
	local top = g.cam.y
	for _, y0 in { top + 12, g.floorY - 60, g.floorY - 20 } do
		local y = g.settleY(x, y0)
		if y > y0 + 4 and y < top + 216 then
			return y
		end
	end
	return nil
end
local function rainDrop(g, x: number, y1: number, delay: number, hit) -- 하늘에서 y1까지 곧게 떨어지는 화살 하나 → 땅의 튐
	local y0, T = y1 - 110, 110 / RAIN.fall
	g.after(delay, function()
		g.fx.add(T, function(ctx, k)
			local img = g.art.bw_drop
			if img then
				local f = DROP[floor(k * 6) % 2 + 1]
				ctx:blitMap(img, f[1], f[2], f[3], f[4], x, y0 + (y1 - y0) * k, f[5], f[6], 0, 1, -1, 0)
			end
		end)
		g.after(T, function()
			g.fx.add(0.16, function(ctx, k)
				blitF(ctx, g.art.bw_rain, if k < 0.5 then RAINF.splash1 else RAINF.splash2, x, y1, false)
			end)
			if hit then
				hit()
			end
		end)
	end)
end
local function rain(g)
	local x, y, tone = g.x, g.y, g.tone
	local skyY = y - math.clamp(y - g.cam.y - 30, 42, RAIN.sky) -- (높은 발판에서는 화면 안에 보이는 높이까지만 — 위 「검은 달」과 같다)
	g.fx.add(GATET[4], function(ctx, k)
		local t = k * GATET[4]
		local i = if t < GATET[1] then 1 elseif t < GATET[2] then 2 elseif t < GATET[3] then 3 else 4
		blitF(ctx, g.art.bw_sky2, GATE[i], x, skyY, false, if i == 4 then max(0.2, 1 - (t - GATET[3]) / (GATET[4] - GATET[3]) * 0.8) else 1)
	end)
	for _, m in g.mobs() do
		local dx, dy = mxOf(m) - x, m.y - (m.h or 0) - y
		if alive(m) and abs(dx) <= RAIN.x and dy >= -RAIN.up and dy <= RAIN.down then
			rainDrop(g, mxOf(m), m.y, 0.1 + abs(dx) / RAIN.x * 0.22, function()
				if alive(m) then
					g.hurt(m, RAIN.dmg, {})
				end
			end)
		end
	end
	if not g.authority then
		for i = 0, RAIN.extra - 1 do -- 빈 땅에 떨어지는 화살(그림만 — 화면에서만)
			local ex = x + ((i + 0.5) / RAIN.extra - 0.5) * 2 * RAIN.x + (g.rnd() - 0.5) * 14
			local ey = landAt(g, ex)
			if ey then
				rainDrop(g, ex, ey, 0.08 + g.rnd() * 0.3)
			end
		end
	end
	g.fx.shards(x, skyY + 4, 5, tone, { kind = "tri", speed = 80, up = -10, life = 0.4, r = 20 })
end

-- ---- 전체기(4차): 「검은 달」(사용자 2026-12-23 "2.전체기 검은달") ----
--  스킬을 누르면 캐릭터 뒤 땅에서 검은 달(지름 58점)이 떠오른다 → 내려찍는 동작과 함께 달에 금이 가고 → 크게 갈라져(두 장이 번갈아 뛴다) 그 아래로
--  검은 기운에 싸인 큰 화살이 모든 적과 빈 땅에 쏟아진다 → 달이 이지러져 가는 초승달이 되고 → 조각나 흩어진다.
--  큰 화살은 오른쪽을 보게 그린 것을 아래로 세워 그린다(점을 그대로 옮기는 직각 돌리기 — 기울이지 않는다).
local DEL2 = { great = { { 88, 0, 43, 15, 42, 7 }, { 132, 0, 43, 15, 42, 7 } }, burst = { { 176, 0, 42, 19, 21, 19 }, { 219, 0, 44, 54, 22, 54 }, { 264, 0, 41, 59, 20, 59 } } } -- 큰 화살의 기준점 = 촉 끝 · 땅의 터짐 = 땅(그림의 맨 아래 가운데)
local DEL = { wave = 0.22, fall = 0.2, from = 150, dmg = 12, extra = 9 }
local function greatFall(g, x: number, y1: number, delay: number, hit) -- 큰 화살 하나가 y1(땅 · 적의 발)까지 곧게 떨어진다 → 땅이 솟구쳐 터진다
	g.after(delay, function()
		g.fx.add(DEL.fall, function(ctx, k)
			local img = g.art.bw_del2
			if img then
				local f = DEL2.great[floor(k * 4) % 2 + 1]
				ctx:blitMap(img, f[1], f[2], f[3], f[4], x, y1 - DEL.from * (1 - k), f[5], f[6], 0, 1, -1, 0)
			end
		end)
		g.after(DEL.fall, function()
			g.fx.add(0.3, function(ctx, k)
				blitF(ctx, g.art.bw_del2, if k < 0.16 then DEL2.burst[1] elseif k < 0.62 then DEL2.burst[2] else DEL2.burst[3], x, y1, false, if k > 0.82 then (1 - k) / 0.18 else 1)
			end)
			g.fx.shards(x, y1 - 10, 3, g.tone, { kind = "tri", speed = 100, up = 80, life = 0.45, r = 14 })
			if hit then
				hit()
			end
		end)
	end)
end
local MOONF = { whole = { 0, 0, 58, 58, 29, 29 }, crack = { 59, 0, 58, 58, 29, 29 }, a = { 118, 0, 58, 58, 29, 29 }, b = { 177, 0, 58, 59, 29, 29 }, wane = { 236, 0, 37, 58, 29, 29 }, sliver = { 274, 0, 19, 52, 29, 26 } } -- 기준점 = 달의 한가운데
local MOONP = { { 0, 0, 15, 55, 30, 27 }, { 16, 0, 16, 55, 30, 27 }, { 33, 0, 14, 52, 30, 26 }, { 48, 0, 4, 44, 27, 22 } } -- 부서지는 장(bw_moon_end)
local MOON = { up = 104, fwd = 6, rise = 0.42, crack = 0.1, hold = 0.62, wane = 0.1, piece = 0.075, max = 0.9 }
local function moonY(m, t: number): number -- 떠오르는 달의 높이(달의 한가운데)
	local k = min(1, t / MOON.rise)
	return m.y0 + 29 - (m.up + 29) * (1 - (1 - k) * (1 - k))
end
local function moonRise(g) -- 스킬을 누른 순간: 달이 땅 뒤에서 떠오른다(몸 뒤 층 · 땅 아래 부분은 그리지 않는다)
	local x, y0 = g.fwd(MOON.fwd), g.floorY
	-- 높은 발판에서는 달이 화면 위로 잘리지 않는 높이까지만 뜬다(달의 반지름 29 + 화면 끝에서 9 · 적어도 24는 뜬다 — 가장 높은 발판에서도 위로 5점쯤만 잘린다 — 2026-12-25 S859: 발에서 104점 위라, 화면의 위쪽 절반에 선 사람의 달은 잘리거나 아예 보이지 않았다)
	local up = math.clamp(y0 - g.cam.y - 38, 24, MOON.up)
	local m = { x = x, y0 = y0, up = up, at = g.clock, go = nil, y = y0 }
	g.s.moon = m
	local life = MOON.max + MOON.crack + MOON.hold + MOON.wane * 2 + MOON.piece * 4 + 0.05
	g.fx.add(life, function(ctx)
		if g.s.moon ~= m and m.go == nil then
			return -- 다시 눌러 새 달이 떴다 — 금 가지 않은 옛 달은 지운다
		end
		local t = g.clock - m.at
		if m.go == nil then
			local img = g.art.bw_moon
			if t > MOON.max or not img then
				return -- 내려찍기 전에 끊기면 달은 그대로 사라진다
			end
			local f, y = MOONF.whole, moonY(m, t)
			local rows = math.clamp(R(y0) - R(y) + f[6], 0, f[4]) -- 땅 위로 나온 줄만
			if rows > 0 then
				ctx:blit(img, f[1], f[2], f[3], rows, R(x), R(y), -f[5], -f[6], false, 1, if t > MOON.max - 0.15 then (MOON.max - t) / 0.15 else 1)
			end
			return
		end
		local u = g.clock - m.go
		local f, img = nil, g.art.bw_moon
		if u < MOON.crack then
			f = MOONF.crack
		elseif u < MOON.crack + MOON.hold then
			f = if floor((u - MOON.crack) * 9) % 2 == 1 then MOONF.b else MOONF.a
		elseif u < MOON.crack + MOON.hold + MOON.wane then
			f = MOONF.wane
		elseif u < MOON.crack + MOON.hold + MOON.wane * 2 then
			f = MOONF.sliver
		else
			f, img = MOONP[floor((u - MOON.crack - MOON.hold - MOON.wane * 2) / MOON.piece) + 1], g.art.bw_moon_end
		end
		if f and img then
			local rows = math.clamp(R(y0) - R(m.y) + f[6], 0, f[4]) -- (낮게 뜬 달 — 높은 발판: 땅 아래로 내려온 줄은 그리지 않는다)
			if rows > 0 then
				ctx:blit(img, f[1], f[2], f[3], rows, R(x), R(m.y), -f[5], -f[6], false, 1, 1)
			end
		end
	end, { back = true })
end
local function deluge(g) -- 내려찍는 순간: 달에 금이 가고 갈라져 화살이 쏟아진다
	local m = g.s.moon
	if not m or m.go ~= nil or g.clock - m.at > MOON.max then -- 달 없이 불렸으면 뜬 달부터
		moonRise(g)
		m = g.s.moon
		m.at = g.clock - MOON.rise
	end
	m.y = moonY(m, g.clock - m.at)
	m.go = g.clock
	local x, skyY = m.x, m.y
	g.after(MOON.crack, function()
		g.shake(3, 0.25)
		g.fx.shards(x, skyY, 10, g.tone, { kind = "tri", speed = 120, up = 20, life = 0.5, r = 26 })
		for _, mob in g.mobs() do
			if alive(mob) then
				local mx = mxOf(mob)
				greatFall(g, mx, mob.y, min(DEL.wave, abs(mx - x) / 700), function()
					if alive(mob) then
						g.hurt(mob, DEL.dmg, { lift = 120, stop = 0.06 })
					end
				end)
			end
		end
		if g.authority then
			return
		end
		for i = 0, DEL.extra - 1 do -- 빈 땅에 떨어지는 큰 화살(그림만 — 화면 가로를 채운다)
			local ex = x + ((i + 0.5) / DEL.extra - 0.5) * 380 + (g.rnd() - 0.5) * 18
			local ey = landAt(g, ex)
			if ey then
				greatFall(g, ex, ey, min(DEL.wave, abs(ex - x) / 700) + g.rnd() * 0.3)
			end
		end
	end)
end

-- ---- 버프 셋: 가벼운 활(2차) · 꿰뚫는 눈(3차 · 파티) · 집중(4차 극딜 버프) ----
--  걸 때: 발밑 고리와 솟는 빛줄(다른 직업과 같은 것 — common.luau buff) + 몸 뒤에서 잠깐 펼쳐지는 그 버프의 문장 + 발밑의 반짝임. 머리 위에는 아무것도 띄우지 않는다.
--  집중이 걸린 동안: 등 뒤에 가는 문장이 떠 있다(천천히 숨 쉰다 · 몸 뒤에 그린다)
local BUFFF = { haste = { 0, 0, 25, 12, 12, 6 }, eyes = { 26, 0, 24, 17, 12, 9 }, focus = { 51, 0, 27, 27, 13, 14 }, back1 = { 79, 0, 19, 20, 10, 10 }, back2 = { 99, 0, 25, 26, 12, 14 }, spark = { 125, 0, 21, 13, 10, 7 } }
local CHEST = 12 -- 몸의 가운데(발에서 위로)
local function emblem(name: string, life: number)
	return function(g)
		local hero = g.hero
		g.fx.add(life, function(ctx, k)
			blitF(ctx, g.art.bw_buff, BUFFF[name], hero.x, hero.y - CHEST, false, if k < 0.12 then k / 0.12 elseif k > 0.7 then (1 - k) / 0.3 else 1)
		end, { back = true })
		g.fx.add(0.18, function(ctx, k)
			blitF(ctx, g.art.bw_buff, BUFFF.spark, hero.x, hero.y - 2, false, 1 - k * 0.5)
		end)
	end
end
local function drawBackCrest(ctx, g)
	if not g.has("bw_focus") then
		return
	end
	local hero = g.hero
	blitF(ctx, g.art.bw_buff, if floor(g.clock * 1.6) % 2 == 1 then BUFFF.back2 else BUFFF.back1, hero.x - hero.dir * 2, hero.y - CHEST, false, min(1, g.left("bw_focus") * 2))
end

-- ---- 밀어내는 화살(4차) · 흩어지기(3차 생존기) · 바람 타기(3차 이동기) ----
local MISCF = { shock1 = { 0, 0, 24, 29, 11, 14 }, shock2 = { 25, 0, 24, 29, 11, 14 }, scat1 = { 68, 0, 16, 27, 8, 14 }, scat2 = { 85, 0, 27, 30, 13, 15 } }
-- 바람 셋(일 때 · 펴짐 · 흩어짐 — 기준점 = 바람이 모이는 오른쪽 끝) · 밀려 부딪힌 자리 둘(기준점 = 휜 날의 한가운데): 2026-12-25 S859 새로 그림(raw_bow85.png → fx/bow_wind.png).
--  전의 바람은 오른쪽 끝이 칼로 자른 듯한 네모 띠였고, 부딪힌 자리는 곧은 흰 막대였다
local WINDF = { { 0, 0, 23, 13, 22, 2 }, { 24, 0, 26, 15, 26, 3 }, { 51, 0, 22, 13, 24, 2 } }
local SHOVEF = { { 74, 0, 30, 26, 13, 12 }, { 105, 0, 28, 25, 14, 12 } }
local PUSH = { speed = 300, life = 0.45, w = 16, h = 40, dmg = 4, kb = 220, stun = 1.5 } -- 135점을 쓸고 간다 · 보통 적을 밀고 1.5초 멈칫
local function push(g)
	local dir = g.dir
	g.shot({ x = g.fwd(12), y = g.y - CHEST, vx = dir * PUSH.speed, life = PUSH.life, w = PUSH.w, h = PUSH.h, dmg = PUSH.dmg, ghost = true, o = { kb = PUSH.kb, stun = PUSH.stun },
		draw = function(ctx, p)
			blitF(ctx, g.art.bw_misc, if floor(p.t * 14) % 2 == 1 then MISCF.shock2 else MISCF.shock1, p.x, p.y, dir < 0, if p.t > p.life - 0.1 then (p.life - p.t) / 0.1 else 1)
		end,
		onHit = function(p, m)
			local hx = mxOf(m) + dir * 4
			g.fx.add(0.2, function(ctx, k)
				blitF(ctx, g.art.bw_wind, SHOVEF[if k < 0.55 then 1 else 2], hx, p.y, dir < 0, if k > 0.75 then (1 - k) / 0.25 else 1)
			end)
			g.fx.shards(hx, p.y, 2, g.tone, { kind = "tri", speed = 90, up = 30, life = 0.3, dir = dir, spread = 0.9, r = 12 })
		end,
	})
end
local FADE_SIL = 0xdcc8f5
local function fade(g)
	local x, y = g.x, g.y - CHEST
	g.buff("bw_fade")
	g.fx.add(0.3, function(ctx, k)
		blitF(ctx, g.art.bw_misc, if k < 0.4 then MISCF.scat1 else MISCF.scat2, x, y, false, if k > 0.7 then (1 - k) / 0.3 else 1)
	end)
	g.fx.shards(x, y, 6, g.tone, { kind = "tri", speed = 80, up = 40, life = 0.4, r = 14 })
end
-- 바람 타기(3차 이동기): 아주 짧은 순간이동을 steps번(0.03초마다 · 지나는 자리마다 잔상) — 서버가 그 자리를 그대로 받아 적는 길(리퍼의 망령 돌진과 같은 방식 · 거리 = 설계 combat.js MOVECAST.bw_glide)
--  (공방 시험 탭에서는 밀려 가는 이동(g.move)이었다 — 게임에서는 순간이동으로 옮겨야 서버의 자리와 어긋나지 않는다)
local function glide(g)
	local mc = COMBAT.moveCast and COMBAT.moveCast.bw_glide
	local steps = if mc then mc.steps else 6
	local total = if mc then mc.dist[math.clamp(g.sk("bw_glide"), 1, #mc.dist)] else 90
	local hero, dir = g.hero, g.dir
	local T = steps * 0.03
	g.fx.add(T + 0.12, function(ctx, k)
		-- (몸을 그린 자리에 붙인다 — 순간이동으로 한 걸음 앞서 간 자리에 그리면 바람이 얼굴 앞에 나왔다 · S859)
		blitF(ctx, g.art.bw_wind, WINDF[if k < 0.15 then 1 elseif k < 0.62 then 2 else 3], (hero.drawX or hero.x) - dir * 2, (hero.drawY or hero.y) - CHEST - 2, dir < 0, if k > 0.75 then (1 - k) / 0.25 else 1)
	end, { back = true })
	local from, to = g.blink(total, steps, 0.03) -- 몸은 여기서 한 번에(텔레포트 — 사이의 것에 맞지 않는다: 2026-12-27 S869) · 아래는 지나는 자리의 잔상
	for i = 0, steps - 1, 2 do
		g.after(i * 0.03, function()
			g.ghost((g.dashTone or g.tone).n, from + (to - from) * i / steps)
		end)
	end
end

-- ---- 각성기: 「사슴」(사용자 2026-12-23 "각성기 사슴" — 후보 7번) ----
--  ① 화면이 어두워지고, 모으는 동안 등 뒤(목덜미)에서 검은 가시 뿔 한 쌍이 싹 → 자람 → 다 자람(60 x 71점)으로 솟는다  ② 쏘는 순간 화살이 빛줄기로 굵어지며 사슴의 머리와 뿔 → 가슴과 앞다리까지 나온다
--  ③ 흰 · 보라 빛의 큰 사슴(길이 120점 · 검은 가시 뿔)이 활에서 뛰어올라 네 장의 달리기로 앞을 가로지르며 지나는 적을 다섯 번 친다  ④ 끝에서 뒤쪽부터 날 조각으로 풀리고 → 금 간 뿔 조각만 남아 흩어지며 화면의 적을 모두 친다.
--  판정 = 다른 직업의 각성기와 같은 둘레(origin.luau hitAll — 앞뒤 200 · 위 150 · 아래 60) · 몫도 리븐과 같은 꼴(작은 것 다섯 x 6 + 마지막 66 = 96 — 가제)
local STAG = {
	run = { { "bw_stag_a", { 0, 0, 120, 69, 60, 37 } }, { "bw_stag_a", { 121, 0, 119, 77, 59, 36 } }, { "bw_stag_b", { 0, 0, 123, 84, 59, 54 } }, { "bw_stag_b", { 124, 0, 121, 93, 65, 36 } } }, -- 달리기 네 장의 기준점 = 눈의 자리
	head = { "bw_stag_c", { 0, 0, 85, 59, 0, 37 } }, half = { "bw_stag_c", { 86, 0, 110, 79, 0, 43 } }, -- 기준점 = 빛줄기가 시작하는 왼쪽 끝(활 손)
	breaking = { "bw_stag_d", { 0, 0, 120, 81, 60, 37 } }, last = { "bw_stag_d", { 121, 0, 119, 79, 59, 37 } },
}
local ANTLER = { { 0, 0, 29, 26, 14, 26 }, { 30, 0, 47, 54, 23, 54 }, { 78, 0, 60, 71, 29, 71 } } -- 기준점 = 두 뿔이 만나는 밑동
local ORI = { dim = 0.6, speed = 230, reach = 96, n = 5, w = 6, last = 66, beat = 0.2, bow = 16, charge = 1.15, born = 0.16, lift = 22, fps = 12 } -- reach ÷ speed = 0.42초 동안 달린다 · lift: 활에서 뛰어오르는 높이 · born: 화살에서 나오는 두 장의 시간 · charge: 모으는 시간(첫 구간 15장 ÷ 13장/초)
local function originStart(g)
	local hero = g.hero
	g.dim(ORI.dim, 2.6)
	local T = ORI.charge + ORI.born + 0.25
	g.fx.add(T, function(ctx, k) -- 등 뒤의 뿔: 싹 → 자람 → 다 자람(사슴이 나갈 때까지 남는다)
		local t = k * T
		blitF(ctx, g.art.bw_stag_e, if t < 0.3 then ANTLER[1] elseif t < 0.62 then ANTLER[2] else ANTLER[3], hero.x - hero.dir * 2, hero.y - 19, hero.dir < 0, if t > T - 0.2 then (T - t) / 0.2 else 1)
	end, { back = true })
	g.fx.aura(g.x, g.y, g.tone, { r = 24, h = 46 })
	for i = 0, 7 do -- 둘레의 빛이 활로 모인다
		g.after(0.15 + i * 0.11, function()
			local a, r = g.rnd() * 6.283, 50 + g.rnd() * 24
			g.fx.streaks(g.x + g.dir * ORI.bow + cos(a) * r, g.y - CHEST + sin(a) * r * 0.6, 2, if cos(a) > 0 then -1 else 1, g.tone, { len = 14 })
		end)
	end
end
local function originRelease(g)
	local dir, y, life, bowX = g.dir, g.y - CHEST - 2, ORI.reach / ORI.speed, g.fwd(ORI.bow)
	g.shake(4, 0.25)
	g.fx.add(ORI.born, function(ctx, k) -- 화살이 사슴으로: 머리와 뿔 → 가슴과 앞다리
		ringF(ctx, g, if k < 0.5 then STAG.head else STAG.half, bowX, y, dir < 0)
	end)
	g.fx.shards(bowX, y, 10, g.tone, { kind = "tri", speed = 150, up = 30, life = 0.5, dir = dir, spread = 1.2, r = 16 })
	g.after(ORI.born, function()
		g.shot({ x = bowX + dir * 51, y = y - 4, vx = dir * ORI.speed, life = life, ghost = true, n = 0, y0 = y - 4,
			update = function(p) -- 활에서 뛰어오른다
				local k = min(1, p.t / (life * 0.45))
				p.y = p.y0 - ORI.lift * (1 - (1 - k) * (1 - k))
			end,
			every = { life / ORI.n, function(p)
				if p.n < ORI.n then
					Origin.hitAll(g, ORI.w, { stop = 0.02 })
				end
				p.n += 1
			end },
			draw = function(ctx, p)
				ringF(ctx, g, STAG.run[floor(p.t * ORI.fps) % 4 + 1], p.x, p.y, dir < 0)
			end,
			finish = function(p)
				local x, sy, T = p.x, p.y, 0.5
				g.stop(ORI.beat)
				g.invert(0.06)
				g.shake(7, 0.45)
				g.fx.add(T, function(ctx, k) -- 뒤쪽부터 풀림 → 금 간 뿔 조각만 남아 흩어짐
					local t = k * T
					if t < 0.16 then
						ringF(ctx, g, STAG.breaking, x + dir * t * 40, sy, dir < 0)
					else
						ringF(ctx, g, STAG.last, x + dir * (6.4 + (t - 0.16) * 24), sy, dir < 0, if t > 0.32 then (T - t) / (T - 0.32) else 1)
					end
				end)
				g.fx.shards(x + dir * 30, sy, 20, g.tone, { kind = "tri", speed = 190, up = 60, life = 0.75, r = 30 })
				for _, m in Origin.hitAll(g, ORI.last, { lift = 220, stop = 0.08 }) or {} do
					local mx, my = g.spot(m, 7)
					g.fx.add(0.2, function(ctx, k)
						blitF(ctx, g.art.bw_dart, if k < 0.3 then DART.flash else DART.burst, mx, my, mx < x)
					end)
				end
			end,
		})
	end)
end

local bow = {
	tone = "violet",
	dashTone = "bowdash", -- (대쉬 · 바람 타기의 잔상만 — 2026-12-25 S855)
	toggle = "bw_seek",
	-- 맞은 자리의 공통 파편(client/lune/cast.luau Cast:hurt — 다른 직업은 타마다 셋): 궁수는 제 터짐 그림이 있고 한 번에 여덟 타까지 겹친다 → 하나씩, 몸 밖에서 · 1차의 흰 화살은 흰 파편(2026-12-25 S859)
	hurtFx = function(g)
		local tier = if g.own then tierOf(g) else (g.hero and g.hero.bwTier) or 2
		return { tone = if tier == 1 then WHITE_TONE else nil, n = 1, r = 10 }
	end,
	icons = { c_hero = "moon", bw_seek = "star", bw_haste = "haste", bw_eyes = "up", bw_focus = "disc", bw_fade = "shield" }, -- 오른쪽 위 버프 표시의 그림(가제 — 있는 것 가운데서)
	init = function(g)
		g.s = {}
	end,
	sceneArrow = sceneArrow, -- 장면(퀘스트 연출)의 화살(client/lune/cast.luau Cast:sceneArrow)
	-- 다른 사람의 화면에 알리는 평타의 차수(server modules/skillOps.luau의 Act — 스킬의 lv 자리에 실린다): 그 사람의 화살 수 · 문장 · 검은 기운이 차수대로 보인다
	actLv = function(skills, id: string): number?
		if id ~= "bw_arrow" then
			return nil
		end
		return if (skills.bw_arrow4 or 0) > 0 then 4 elseif (skills.bw_arrow3 or 0) > 0 then 3 elseif (skills.bw_arrow2 or 0) > 0 then 2 else 1
	end,
	drawBack = function(ctx, g)
		drawBackCrest(ctx, g)
		engineBack(ctx, g)
	end,
	draw = engineFront,
	tick = function(g, dt) -- 흩어지기: 걸린 동안 몸이 옅은 빛의 실루엣이 되고 조각이 떠오른다
		local on = g.has("bw_fade")
		g.hero.sil = if on then FADE_SIL else nil
		g.hero.alpha = if on then 0.45 else 1
		if on then
			g.s.fadeT = (g.s.fadeT or 0) + dt
			if g.s.fadeT > 0.12 then
				g.s.fadeT = 0
				g.fx.shards(g.x + (g.rnd() - 0.5) * 10, g.y - 4 - g.rnd() * 16, 1, g.tone, { kind = "tri", speed = 14, up = 34, grav = -20, life = 0.5 })
			end
		end
	end,
	onBuffEnd = function(g, id) -- 풀릴 때: 흩어졌던 조각이 다시 모인다
		if id == "bw_fade" then
			local x, y = g.x, g.y - CHEST
			g.fx.add(0.2, function(ctx, k)
				blitF(ctx, g.art.bw_misc, if k < 0.5 then MISCF.scat2 else MISCF.scat1, x, y, false, if k < 0.3 then k / 0.3 else 1)
			end)
		end
	end,
	-- 서버가 알리는 따로 나가는 타: 가시 화살(위 thorn)
	procs = { thorn = thorn },
	skills = {
		-- 평타 「마법 화살」: 다시 쓰기 없이 계속 쏜다. 화면을 흔들지 않는다(자주 누르는 주력기). 뛰면서도 쏜다(air)
		{ id = "bw_arrow", key = "Q", air = true, shot = 0.34, segs = { { clip = "shoot", fps = SHOT.fps, start = function(g)
			crestFx(g, tierOf(g))
		end, ev = { [SHOT.fire] = shootArrow } } } },
		{ id = "bw_seek", key = "T" }, -- 사출기: 켜고 끈다(판정은 서버 sim/room.luau kitAfter)
		-- 극딜기 「폭풍 속사」: 연속 쏘기 동작의 6 ~ 12번째 장을 되풀이하며 누르는 동안 쏜다 → 떼면 나머지 장으로 마무리
		{ id = "bw_rapid", key = "G", shot = 0.9, holdFor = 2, segs = {
			{ clip = "shoot2", from = 0, to = 11, loopFrom = 5, fps = 30, hold = true, max = RAPID.max, min = RAPID.min, start = function(g)
				g.s.rapidN = 0
			end, every = { RAPID.every, rapidShot } },
			{ clip = "shoot2", from = 12, fps = 24, start = stormEnd },
		} },
		-- 광역기 「화살 비」: 시전 동작(6장)의 넷째 장에 하늘 문장이 열린다
		{ id = "bw_rain", key = "Z", shot = 0.6, segs = { { clip = "cast", fps = 14, ev = { [3] = rain } } } },
		-- 전체기 「검은 달」: 내려찍기 동작(15장)의 여덟째 장에 달이 갈라진다(몸 동작은 가제)
		{ id = "bw_deluge", key = "B", shot = 1.0, segs = { { clip = "ax_smash", fps = 16, start = function(g)
			g.dim(0.45, 2.0)
			moonRise(g)
		end, ev = { [7] = deluge } } } },
		buff("bw_haste", "1", emblem("haste", 0.45)),
		buff("bw_eyes", "2", emblem("eyes", 0.5)),
		{ id = "bw_focus", key = "3", instant = true, shot = 0.5, cast = function(g)
			g.buff("bw_focus")
			g.fx.aura(g.x, g.y, g.tone, { r = 20, h = 40 })
			emblem("focus", 0.7)(g)
			g.fx.shards(g.x, g.y - CHEST, 6, g.tone, { kind = "tri", speed = 90, up = 50, life = 0.5, r = 18 })
		end },
		-- 밀어내는 화살: 공격 1 동작(10장)의 넷째 장에 나간다(몸 동작은 가제)
		{ id = "bw_push", key = "X", shot = 0.5, segs = { { clip = "ax_attack_1", fps = 16, ev = { [3] = push } } } },
		{ id = "bw_fade", key = "5", instant = true, shot = 0.3, cast = fade },
		{ id = "bw_glide", key = "V", air = true, shot = 0.2, segs = { { clip = "dash", loop = true, dur = 0.22, fps = 20, float = true, start = glide } } },
		dash("bw_dash", "dash", 4, 380, 90),
		-- 각성기: 공격 3 동작(23장) — 1 ~ 15번째 장으로 힘을 모으고 16번째 장부터 쏜다(몸 동작은 가제 · 쓰는 동안 떠 있다)
		{ id = "bw_origin", key = "L", shot = 1.9, segs = {
			{ clip = "ax_attack_3", from = 0, to = 14, fps = 13, float = true, start = originStart },
			{ clip = "ax_attack_3", from = 15, fps = 14, float = true, start = originRelease },
		} },
	},
}
for _, s in Common.commons do
	table.insert(bow.skills, s)
end

return bow
