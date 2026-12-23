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
	if cut < f[3] then
		ctx:blit(img, f[1] + cut, f[2], f[3] - cut, f[4], R(x), R(y), -f[5] + cut, -f[6], dir < 0, 1, 1)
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

-- ---- 평타 「마법 화살」 ----
-- 때(초 — 쏘기 동작 20장/초 · 6번째 장(0.25초)에 쏜다)
local SHOT = {
	fps = 20, fire = 5, -- 쏘기 동작의 빠르기 · 쏘는 장
	side = { -11, 15 }, front = { 15, 12 }, -- 문양이 뜨는 자리(몸 옆 — 등 쪽 · 가슴 높이) → 큰 문장이 펼쳐지는 자리(앞 · 가슴 높이): { 앞으로, 발에서 위로 }
	speed = 430, life = 0.55, -- 빛살: 1초에 430점 · 0.55초(= 236점) — 가제
	from = 4, -- 화살(판정)이 나가는 자리(몸에서 앞으로 — 붙어 선 적도 맞는다 · 그림은 문장의 자리 front + 8에서부터 보인다: 아래 fireArrow)
	gap = 0.07, drop = 3, -- 다음 발: 0.07초 뒤 · 3점씩 벌려서(가운데가 가슴 높이)
	w = 20, h = 12, -- 빛살의 맞는 크기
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
-- 패시브의 그 값 x 배운 세기(레벨 1에서 0.7 · 마스터에서 1 — sim/hero.luau Hero.skillScale과 같은 셈)
local function passK(g, id: string, key: string): number
	local def, lv = COMBAT.passive[id], g.sk(id)
	if not def or lv <= 0 then
		return 0
	end
	return (def.fx[key] or 0) * (0.7 + 0.3 * (if def.max > 1 then (lv - 1) / (def.max - 1) else 1))
end

local function blastFx(g, m, y: number, big: boolean, w: number)
	local x = mxOf(m)
	local B = if big then BLAST_BIG else BLAST
	local L, D = B.life + 0.1, if big then DARKB.k4 else DARKB.k3
	g.fx.add(L, function(ctx, q)
		local t = q * L
		local k = t / B.life
		blitF(ctx, g.art.bw_dark_boom, D, x, y, false, if t < 0.03 then 0.5 elseif k < 1 then 1 else max(0, 1 - (t - B.life) / 0.1))
		if k >= 1 then
			return
		end
		if big then
			if k < 0.14 then
				blitF(ctx, g.art.bw_up, UP.boom1, x, y, false)
			else
				blitF(ctx, g.art.bw_boom_top, if k < 0.6 then BOOMT.big1 else BOOMT.big2, x, y, false)
			end
		else
			blitF(ctx, g.art.bw_up, if k < 0.15 then UP.boom1 elseif k < 0.5 then UP.boom2 elseif k < 0.78 then UP.boom3 else UP.boom4, x, y, false)
		end
	end)
	g.fx.shards(x, y, if big then 7 else 4, g.tone, { kind = "tri", speed = if big then 120 else 90, up = 40, life = 0.35 })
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
local function crestFx(g, tier: number)
	local S, hero = SEQ[tier], g.hero
	local T = SEQEND / (if g.has("bw_haste") then 1.25 else 1)
	g.fx.add(T, function(ctx, k)
		local t, dir = k * SEQEND, hero.dir
		if t < SEQ0 then
			local m = (t - 0.04) / 0.08
			blitF(ctx, g.art.bw_crest, if t < 0.04 then CREST.sig1 elseif t < 0.08 then CREST.sig2 else CREST.sig3, hero.x + dir * lerp(SHOT.side[1], SHOT.front[1], m), hero.y - lerp(SHOT.side[2], SHOT.front[2], m), dir < 0)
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
		blitF(ctx, g.art[S.art], S.f[i + 1], x, y, dir < 0)
	end)
end
-- 맞은 자리의 터짐(반짝 → 터짐 → 흩어짐 · 0.2초) + 속 빈 세모 파편
local function burstFx(g, x: number, y: number, dir: number)
	g.fx.add(0.2, function(ctx, k)
		blitF(ctx, g.art.bw_dart, if k < 0.22 then DART.flash elseif k < 0.66 then DART.burst else DART.fade, x, y, dir < 0)
	end)
	g.fx.shards(x, y, 3, g.tone, { kind = "tri", speed = 70, up = 30, life = 0.3, dir = dir, spread = 0.7 })
end
-- 투사체(사용자 2026-12-23 "투사체들 좀더 얇고 날카로운느낌으로"): 가늘고 곧은 화살. 기준점 = 촉 가까이(판정 상자의 앞끝과 촉이 맞는다)
local SHOTF = { dart1 = { 0, 0, 51, 8, 41, 4 }, dart2 = { 52, 0, 48, 8, 38, 4 }, light1 = { 101, 0, 75, 12, 63, 8 }, light2 = { 177, 0, 72, 12, 60, 8 } }
-- 화살 뒤의 검은 기운(2차 47 x 9 · 3차 64 x 18 · 4차 82 x 25점 · 두 장씩 깜빡임). 기준점 = 화살의 기준점과 같은 자리
local DARKS = { [2] = { { 0, 0, 47, 9, 34, 4 }, { 48, 0, 47, 9, 34, 4 } }, [3] = { { 96, 0, 64, 18, 51, 8 }, { 161, 0, 65, 18, 52, 8 } }, [4] = { { 227, 0, 82, 25, 67, 14 }, { 310, 0, 82, 25, 67, 13 } } }
local function fireArrow(g, tier: number, k: number)
	local T, dir = TIER[tier], g.dir
	local y = g.y - SHOT.front[2] + R((k - (T.n - 1) / 2) * SHOT.drop)
	local lead = SHOT.front[1] + 8 - SHOT.from -- 판정이 문장의 자리보다 이만큼 먼저 나간다(그만큼 더 날아 닿는 거리는 그대로)
	local life = SHOT.life * (1 + passK(g, "bw_far", "arrowFar")) + lead / SHOT.speed -- 먼 화살(2차 패시브): 화살이 더 멀리 간다
	local x0 = g.fwd(CORE[1]) -- 문장의 가운데 줄: 화살의 그림은 여기서부터 보인다
	g.shot({ x = g.fwd(SHOT.from), y = y, vx = dir * SHOT.speed, life = life, w = SHOT.w, h = SHOT.h, dmg = T.w, n = 0,
		draw = function(ctx, p)
			local f2 = floor(p.t * 16) % 2 == 1
			if DARKS[tier] then
				blitCut(ctx, g.art.bw_dark_shot, DARKS[tier][if f2 then 2 else 1], p.x, p.y, dir, x0)
			end
			if T.light then
				blitCut(ctx, g.art.bw_shot, if f2 then SHOTF.light2 else SHOTF.light1, p.x, p.y, dir, x0)
			else
				blitCut(ctx, g.art.bw_shot, if f2 then SHOTF.dart2 else SHOTF.dart1, p.x, p.y, dir, x0)
			end
		end,
		onHit = function(p, m)
			if T.blast and p.n == 0 then
				blastFx(g, m, p.y, T.light == true, T.bw)
			else
				burstFx(g, mxOf(m) - dir * 3, p.y, dir)
			end
			p.n += 1
			if p.n >= T.pierce then
				p.dead = true
			end
		end,
		finish = function(p, wall)
			if wall then
				burstFx(g, p.x, p.y, dir)
			elseif not p.dead then
				g.fx.add(0.08, function(ctx)
					blitF(ctx, g.art.bw_dart, DART.flash, p.x, p.y, dir < 0)
				end)
			end
		end,
	})
end
local function shootArrow(g)
	local tier = tierOf(g)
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
			blitF(ctx, g.art.bw_thorn, if big then THORN.gsprout else THORN.sprout, x0, y0 + 2, false, if k < 0.7 then 1 else 0.6)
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
								blitF(ctx, g.art.bw_thorn, if k < 0.45 then HIT[1] else HIT[2], tx, ty, false, if k > 0.75 then 0.6 else 1)
							end)
							g.fx.shards(tx, ty, if big then 4 else 2, g.tone, { kind = "tri", speed = 60, up = 24, life = 0.28 })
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
						ctx:style(if j > #tr - 2 then THORN_TIP else THORN_DARK)
						ctx:alpha(if j < 4 then 0.45 else 1)
						for q = 0, n - 1 do
							ctx:rect(R(ax + (bx - ax) * q / n), R(ay + (by - ay) * q / n), 1, 1)
						end
					end
					ctx:alpha(1)
					blitDir(ctx, g.art.bw_thorn, F3, p.x, p.y, p.vx, p.vy)
				end,
				finish = function(p)
					if not p.struck then
						g.fx.add(0.1, function(ctx)
							blitF(ctx, g.art.bw_thorn, THORN.hit[2], p.x, p.y, false, 0.5)
						end)
					end
					land() -- (닿기 전에 끝났어도 숫자는 띄운다 — 피해는 서버가 이미 넣었다)
				end,
			})
		end)
	end)
end

-- ---- 극딜기 「폭풍 속사」(4차 · 누르고 있는 스킬): 「폭풍의 고리」 ----
--  누르면 손 앞에 큰 고리(톱니 달린 세 겹 고리 + 날개 여섯 + 가운데 빛줄기 — 다 펼치면 94 x 124점)가 맺혀 누르는 동안 버틴다 → 굵은 빛의 화살이 그 고리의 가운데를 지나 1초에 8발,
--  세 줄로 번갈아 나간다 · 화살이 나갈 때마다 고리가 번쩍인다 · 바람 줄이 앞으로 쓸려 간다 → 떼면(또는 5초) 고리가 갈라져 흩어진다. 화면은 흔들지 않는다.
local STORMF = { arrow = { { 0, 0, 91, 10, 78, 5 }, { 92, 0, 90, 10, 77, 5 } }, lines = { { 368, 0, 89, 21, 44, 11 }, { 458, 0, 90, 21, 45, 11 } } } -- 화살의 기준점 = 촉 가까이
local RING = { form = { "bw_ring_b", { 0, 0, 34, 92, 15, 46 } }, unfurl = { "bw_ring_b", { 35, 0, 70, 103, 15, 51 } }, a = { "bw_ring_a", { 0, 0, 94, 124, 15, 62 } }, b = { "bw_ring_c", { 0, 0, 93, 124, 15, 62 } }, fire = { "bw_ring_a", { 95, 0, 94, 125, 15, 62 } }, breaking = { "bw_ring_c", { 94, 0, 92, 118, 15, 59 } } } -- 기준점 = 큰 고리의 한가운데(빛줄기의 높이)
local RAPID = { every = 0.125, max = 5, min = 0.4, gate = 22, from = 4, up = 14, lanes = { -3, 2, -1, 3, -2, 1 }, speed = 640, life = 0.42, w = 30, h = 10, dmg = 2, pierce = 3 }
local function rapidShot(g)
	local dir = g.dir
	local n = (g.s.rapidN or 0) + 1
	g.s.rapidN, g.s.rapidAt = n, g.clock
	local y, x0 = g.y - RAPID.up + RAPID.lanes[n % #RAPID.lanes + 1], g.fwd(RAPID.gate)
	if n % 2 == 1 then -- 바람 줄(두 발에 한 번 · 몸 뒤 층)
		local ly = g.y - RAPID.up + (g.rnd() - 0.5) * 16
		g.fx.add(0.14, function(ctx, k)
			blitF(ctx, g.art.bw_storm, STORMF.lines[floor(n / 2) % 2 + 1], x0 + dir * (96 + k * 70), ly, dir < 0, if k > 0.5 then 2 - k * 2 else 1)
		end, { back = true })
	end
	-- 판정은 몸 앞(from)에서 나간다(붙어 선 적도 맞는다 — 고리의 자리보다 먼저 나가는 만큼 더 난다) · 그림은 고리에서부터 보인다
	g.shot({ x = g.fwd(RAPID.from), y = y, vx = dir * RAPID.speed, life = RAPID.life + (RAPID.gate + 12 - RAPID.from) / RAPID.speed, w = RAPID.w, h = RAPID.h, dmg = RAPID.dmg, n = 0,
		draw = function(ctx, p) -- 긴 화살이 고리에서부터 나오게: 고리 뒤쪽의 점은 그리지 않는다
			blitCut(ctx, g.art.bw_storm, STORMF.arrow[floor(p.t * 20 + n) % 2 + 1], p.x, p.y, dir, x0)
		end,
		onHit = function(p, m)
			local hx = mxOf(m) - dir * 3
			g.fx.add(0.09, function(ctx)
				blitF(ctx, g.art.bw_dart, DART.flash, hx, p.y, dir < 0)
			end)
			if n % 2 == 1 then
				g.fx.shards(mxOf(m), p.y, 1, g.tone, { kind = "tri", speed = 60, up = 24, life = 0.25, dir = dir, spread = 0.6 })
			end
			p.n += 1
			if p.n >= RAPID.pierce then
				p.dead = true
			end
		end,
	})
end
-- 폭풍의 고리(누르는 동안 — 캐릭터의 손 앞을 따라다닌다 · 몸 앞 층): 고리가 맺힘 0.07초 → 날개가 반쯤 0.07초 → 다 펼친 두 장이 1초에 6번 번갈아 · 화살이 나가는 순간 0.05초는 쏘는 순간의 장
local function ringF(ctx, g, e, x: number, y: number, flip: boolean, a: number?)
	blitF(ctx, g.art[e[1]], e[2], x, y, flip, a)
end
local function drawGate(ctx, g)
	local hero = g.hero
	local sk = hero.skill
	if not sk or sk.def.id ~= "bw_rapid" or sk.i ~= 1 then
		return
	end
	local f = if sk.t < 0.07 then RING.form elseif sk.t < 0.14 then RING.unfurl elseif g.clock - (g.s.rapidAt or -1) < 0.05 then RING.fire elseif floor(sk.t * 6) % 2 == 1 then RING.b else RING.a
	ringF(ctx, g, f, hero.x + hero.dir * RAPID.gate, hero.y - RAPID.up, hero.dir < 0)
end
local function stormEnd(g) -- 뗐다: 고리가 갈라지고 깃이 풀려 앞으로 흩어진다
	local x, y, dir = g.fwd(RAPID.gate), g.y - RAPID.up, g.dir
	g.fx.add(0.34, function(ctx, k)
		ringF(ctx, g, RING.breaking, x + dir * k * 8, y, dir < 0, if k < 0.45 then 1 else (1 - k) / 0.55)
	end)
end

-- ---- 광역기 「화살 비」(3차): 머리 위 하늘에 넓은 문장이 열리고, 가는 빛의 화살이 곧게 떨어진다 ----
--  화면에 보이는 대부분(좌우 180 · 위 140 · 아래 80 — 다른 직업의 광역기와 같은 넓이) · 위층 · 아래층의 적까지 · 피해는 약하다
local RAINF = { sky1 = { 0, 0, 29, 9, 15, 3 }, sky2 = { 30, 0, 29, 13, 14, 5 }, drop1 = { 60, 0, 5, 26, 3, 26 }, drop2 = { 66, 0, 4, 25, 2, 25 }, splash1 = { 71, 0, 27, 15, 13, 15 }, splash2 = { 99, 0, 26, 18, 13, 18 } } -- 떨어지는 화살 · 땅의 튐의 기준점 = 그림의 맨 아래(촉 끝 · 땅)
local RAIN = { x = 180, up = 140, down = 80, sky = 74, fall = 520, dmg = 3, extra = 9 }
local function rainDrop(g, x: number, y1: number, delay: number, hit) -- 하늘에서 y1까지 곧게 떨어지는 화살 하나 → 땅의 튐
	local y0, T = y1 - 110, 110 / RAIN.fall
	g.after(delay, function()
		g.fx.add(T, function(ctx, k)
			blitF(ctx, g.art.bw_rain, if floor(k * 6) % 2 == 1 then RAINF.drop2 else RAINF.drop1, x, y0 + (y1 - y0) * k, false)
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
	local skyY = y - RAIN.sky
	g.fx.add(0.62, function(ctx, k)
		blitF(ctx, g.art.bw_rain, if k < 0.14 or k > 0.84 then RAINF.sky1 else RAINF.sky2, x, skyY, false)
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
	local floorY = g.floorY
	for i = 0, RAIN.extra - 1 do -- 빈 땅에 떨어지는 화살(그림만)
		rainDrop(g, x + ((i + 0.5) / RAIN.extra - 0.5) * 2 * RAIN.x + (g.rnd() - 0.5) * 14, floorY, 0.08 + g.rnd() * 0.3)
	end
	g.fx.shards(x, skyY + 6, 5, tone, { kind = "tri", speed = 70, up = -10, life = 0.4 })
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
			g.fx.shards(x, y1 - 6, 3, g.tone, { kind = "tri", speed = 100, up = 80, life = 0.45 })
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
	return m.y0 + 29 - (MOON.up + 29) * (1 - (1 - k) * (1 - k))
end
local function moonRise(g) -- 스킬을 누른 순간: 달이 땅 뒤에서 떠오른다(몸 뒤 층 · 땅 아래 부분은 그리지 않는다)
	local x, y0 = g.fwd(MOON.fwd), g.floorY
	local m = { x = x, y0 = y0, at = g.clock, go = nil, y = y0 }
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
		if f then
			blitF(ctx, img, f, x, m.y, false)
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
	local x, skyY, floorY = m.x, m.y, g.floorY
	g.after(MOON.crack, function()
		g.shake(3, 0.25)
		g.fx.shards(x, skyY, 10, g.tone, { kind = "tri", speed = 120, up = 20, life = 0.5 })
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
		for i = 0, DEL.extra - 1 do -- 빈 땅에 떨어지는 큰 화살(그림만 — 화면 가로를 채운다)
			local ex = x + ((i + 0.5) / DEL.extra - 0.5) * 380 + (g.rnd() - 0.5) * 18
			greatFall(g, ex, floorY, min(DEL.wave, abs(ex - x) / 700) + g.rnd() * 0.3)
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
local MISCF = { shock1 = { 0, 0, 24, 29, 11, 14 }, shock2 = { 25, 0, 24, 29, 11, 14 }, shove = { 50, 0, 17, 29, 7, 14 }, scat1 = { 68, 0, 16, 27, 8, 14 }, scat2 = { 85, 0, 27, 30, 13, 15 }, wind = { 113, 0, 29, 6, 15, 3 } }
local PUSH = { speed = 300, life = 0.45, w = 16, h = 40, dmg = 4, kb = 220, stun = 1.5 } -- 135점을 쓸고 간다 · 보통 적을 밀고 1.5초 멈칫
local function push(g)
	local dir = g.dir
	g.shot({ x = g.fwd(12), y = g.y - CHEST, vx = dir * PUSH.speed, life = PUSH.life, w = PUSH.w, h = PUSH.h, dmg = PUSH.dmg, ghost = true, o = { kb = PUSH.kb, stun = PUSH.stun },
		draw = function(ctx, p)
			blitF(ctx, g.art.bw_misc, if floor(p.t * 14) % 2 == 1 then MISCF.shock2 else MISCF.shock1, p.x, p.y, dir < 0, if p.t > p.life - 0.1 then (p.life - p.t) / 0.1 else 1)
		end,
		onHit = function(p, m)
			local hx = mxOf(m) + dir * 4
			g.fx.add(0.16, function(ctx, k)
				blitF(ctx, g.art.bw_misc, MISCF.shove, hx, p.y, dir < 0, 1 - k * 0.4)
			end)
			g.fx.shards(hx, p.y, 2, g.tone, { kind = "tri", speed = 90, up = 30, life = 0.3, dir = dir, spread = 0.5 })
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
	g.fx.shards(x, y, 6, g.tone, { kind = "tri", speed = 80, up = 40, life = 0.4 })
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
		blitF(ctx, g.art.bw_misc, MISCF.wind, hero.x - dir * 16, hero.y - CHEST, dir < 0, if k > 0.6 then (1 - k) / 0.4 else 1)
	end, { back = true })
	for i = 0, steps - 1 do
		g.after(i * 0.03, function()
			if i % 2 == 0 then
				g.ghost(g.tone.n)
			end
			g.teleport(g.fwd(total / steps))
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
	g.fx.shards(bowX, y, 10, g.tone, { kind = "tri", speed = 150, up = 30, life = 0.5, dir = dir, spread = 1.2 })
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
				g.fx.shards(x + dir * 30, sy, 20, g.tone, { kind = "tri", speed = 190, up = 60, life = 0.75 })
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
	toggle = "bw_seek",
	icons = { c_hero = "moon", bw_seek = "star", bw_haste = "haste", bw_eyes = "up", bw_focus = "disc", bw_fade = "shield" }, -- 오른쪽 위 버프 표시의 그림(가제 — 있는 것 가운데서)
	init = function(g)
		g.s = {}
	end,
	-- 다른 사람의 화면에 알리는 평타의 차수(server modules/skillOps.luau의 Act — 스킬의 lv 자리에 실린다): 그 사람의 화살 수 · 문장 · 검은 기운이 차수대로 보인다
	actLv = function(skills, id: string): number?
		if id ~= "bw_arrow" then
			return nil
		end
		return if (skills.bw_arrow4 or 0) > 0 then 4 elseif (skills.bw_arrow3 or 0) > 0 then 3 elseif (skills.bw_arrow2 or 0) > 0 then 2 else 1
	end,
	drawBack = drawBackCrest,
	draw = drawGate,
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
			g.fx.shards(g.x, g.y - CHEST, 8, g.tone, { kind = "tri", speed = 90, up = 50, life = 0.5 })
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
