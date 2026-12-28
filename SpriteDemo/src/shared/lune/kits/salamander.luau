-- 살라맨더 — 불주먹. 핵심 장치: 열기(주먹이 맞으면 오르고 쉬면 식는다 · 달아오르면 기술마다 불꽃이 한 번 더 · 폭주면 가득 찬 채 고정).
--  리마스터 둘째 판(2026-11-04): 터뜨리는 스킬(11-03의 큰 한 방 셋 — 열 방출 · 용광로 주먹 · 작은 태양)을 뺐다. 열기가 가득 차면 머리 위에 불꽃 갓이 넘실댄다(drawBack — 캐시 무기의 색).
--   뺀 셋의 이름표는 강화판을 키우는 패시브(폭열 · 용광로 심장 · 백열)가 되었다(퀵슬롯에서는 빠지고 찍은 포인트는 남는다)
--  셋째 판(같은 날 사용자 "열기가 가득차서 공격하면 열기폭발이 터지는게 아니라 강화된 공격이 나가는거라고 게이지를 가득채우면 불길에 휩싸이면서 사냥기, 보스기 가 강화되고
--   강화된 스킬들은 퀵슬롯에서 빛나는거야 그리고 그 스킬을 사용하면 열기가 모두 소모되면서 원래스킬이아니라 더 강력한 스킬이 나가는거라고"): 둘째 판의 열기 폭발을 뺐다 →
--   가득 찬 채 사냥기 · 보스기를 쓰면 열기를 모두 써서 그 판이 「강화판」(g.s.enh — 기술마다 더 큰 모습 · 넓은 범위)으로 나간다. 서버 sim/kit.luau의 Kit.empower가 정하고 그 판의 모든 타에 배수를 곱한다
--   (화면은 cast.luau의 start가 그 판의 첫 구간에서 g.s.enh를 놓는다 — 내 것은 아래 ready로 정해 서버에 함께 보내고, 남의 것은 서버가 알린다). 사냥기 · 보스기의 퀵슬롯 칸이 빛난다(hud.luau)
--  공방 시험 탭의 dino-workshop/js/lune/kits/salamander.js를 줄마다 옮긴 것. 시험판은 4차까지 다 배운 모습이라 스킬 레벨로 갈리는 곳에만 g.sk(스킬)을 덧붙였다(설계 jobs.js의 글대로):
--   달아오름 50부터(1차) → 40부터 · 더 빨리 오르고 천천히 식는다(끓는 피)
--   불티: 맞을 때마다 하나(1차) → 달아오름 동안 둘(겹불티) → 옆의 적으로 한 번 옮겨붙는다(옮겨붙는 불티) → 세모 날개의 불새(불새)
--  열기의 수치(오르는 양 · 식는 빠르기 · 달아오름의 기준)는 설계 자료(COMBAT.kit.salamander.core — design/combat.js의 KIT1)를 쓴다.
--  옮기며 바뀐 것: end → finish · until → till · { ...flame, … } → flameWith · 함수 선언의 끌어올림 → 아래 도우미의 이름을 먼저(tongue · pillar).
--  화염 광선의 광선(시트의 그림 waveproj)은 sprite를 단 날아가는 것 — 화면은 cast.luau의 g.shot이 그 그림을 띄운다(2026-11-04 4차로 옮기며: 그 전 1차일 때는 COMBAT.skills의 shots가 그렸다).
--  리마스터 1단계(2026-11-30 사용자 "이제 게임에옮기자" — 공방 kits/salamander.js의 11-29 ~ 11-30 판 가운데 「모습」만): 직업 색 분홍 → 불색(fire) · 그리는 크기 0.9(size) ·
--   기술의 그림(용 머리 · 바다뱀 · 발톱 · 불주먹 연타 · 화면의 주먹 자국 — 공방 pixelfx 그림 pfx_sl_* → g.play) · 화산권 = 불주먹 연타 · 화룡 승천 → 파공권 ·
--   열기 막대 → 연환 칸 다섯(열기 20마다 한 칸) + 몸을 감는 불의 용(coil).
--  리마스터 2단계(같은 날 — 연환 · 잇기 · 용권): 규칙은 서버가 센다(sim/kit.luau Kit.gainHeat · Kit.tick · Kit.empower — 「직전에 센 기술과 다른」 연환 기술을 맞힐 때만 한 단 · 3초 못 맞히면 0단 ·
--   단마다 데미지 +3% · 다섯 단이면 사냥기 · 보스기가 용권). 화면이 하는 것: 받은 열기를 칸 · 불의 용으로 그린다 · 잇기(boot.luau chainCut — 타가 다 나간 뒤 다른 연환 기술을 누르면 거두기를 건너뛴다 ·
--   onCancel = 손에서 불티) · 용권의 첫 타의 장에서 주먹에서 불의 용(enhStrike = dragonFist — cast.luau가 부른다)
local Fx = require(script.Parent.Parent.fx)
local Common = require(script.Parent.common)
local Origin = require(script.Parent.origin) -- 각성기의 뼈대(2026-11-14)
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local poly, disc, starPts, drawFist, drawBird = Fx.poly, Fx.disc, Fx.starPts, Fx.drawFist, Fx.drawBird
local line = Fx.line -- 난타의 발톱 자국 · 파공권의 금(2026-11-30 — 그 전: 화룡 승천의 뿔 2026-10-24)
local dash, buff, flame = Common.dash, Common.buff, Common.flame
local floor, sin, cos, min, max, abs, sqrt = math.floor, math.sin, math.cos, math.min, math.max, math.abs, math.sqrt
local function R(v: number): number
	return floor(v + 0.5)
end
local HEAT = COMBAT.kit.salamander.core -- gain · tier · max · hot · cool · decay · enh(강화판 — x)
local tongue, pillar -- (아래 도우미 — 불덩이 던지기가 먼저 부른다)

local function flameWith(o)
	local out = table.clone(flame)
	for k, v in o do
		out[k] = v
	end
	return out
end
local function sign(v: number, zero: number): number
	return if v > 0 then 1 elseif v < 0 then -1 else zero
end

-- 달아오름의 기준 = 연환 3단(2026-12-01 밤 S574 — 끓는 피가 기준을 낮추던 것을 뺐다)
local function hotAt(_g): number
	return HEAT.hot
end
local function hot(g): boolean
	return g.s.heat >= hotAt(g) or g.s.hotOn == true or g.has("sl_overheat") -- (hotOn = 서버의 달아오름 — 열기를 써도 이어진다 · 2026-11-07)
end
-- 가득 찼는가(사냥기 · 보스기가 강화판으로 나간다 — 폭주 동안은 늘 가득)
local function full(g): boolean
	return g.s.heat >= HEAT.max or g.has("sl_overheat")
end
-- 그리는 크기(2026-11-30 사용자 "샐래맨더 캐릭터크기가 좀 커 좀줄이자" · "같은디자인, 같은비율로 줄여야지 지금처럼 새로그리는게아니라"): 그림은 그대로 두고 0.9배로 그린다
--  (client/lune/cast.luau의 Cast:look이 묶음의 size를 곱한다 — 불꽃 갓 · 몸을 감는 불띠도 같은 배)
local SIZE = 0.9
-- 연환의 단(0 ~ 5): 열기 step(20)마다 한 단(설계 자료의 core.chain.step — 서버 sim/kit.luau Kit.chainSteps와 같다)
local function steps(g): number
	return min(5, floor((g.s.heat or 0) / HEAT.chain.step))
end
-- 용권: 강화판의 첫 타의 장에서 주먹에서 불의 용이 뛰쳐나가 앞으로 쏟아진다(그림 pfx_sl_dragon — 그림만 · 피해는 강화판의 곱이 맡는다 · 공방 kits/salamander.js의 dragonFist)
local function dragonFist(g)
	g.play("pfx_sl_dragon", "play", g.fwd(14), g.y - 11, g.dir, {})
	g.shake(2, 0.14)
end
-- 별 모양 섬광(강화판의 큰 타 — 흰 심이 잦아들며 분홍으로)
local function flash(g, x: number, y: number, r: number, life: number?)
	local tone = g.tone
	g.fx.add(life or 0.22, function(ctx, k)
		poly(ctx, starPts(x, y, r * (1 - k * 0.6), k), if k < 0.4 then tone.w else tone.l)
	end)
end

-- 불티(사출기 — 1차에 배우고 2~4차 패시브가 강화한다): 휘어 날아가 닿는 곳에서 톡 터진다. hop = 맞힌 뒤 옆의 적으로 한 번 옮겨붙는다. 불새를 배우면 세모 날개의 새
--  o.land = 닿은 순간에 부를 것
local function ember(g, x: number, y: number, t, hop: boolean?, side: number?, o)
	if not t then
		return
	end
	local tone, sd, bird = g.tone, side or 1, g.sk("sl_ember4") > 0
	g.shot({
		x = x,
		y = y,
		target = t,
		speed = 220,
		curl = 150 * sd,
		draw = function(ctx, p)
			if bird then
				drawBird(ctx, p.x, p.y, 4, sign((t.aimX or t.x) - p.x, 1), tone, p.t * 30)
			else -- 작은 불티: 밝은 점과 짧은 꼬리
				ctx:style(tone.n)
				ctx:rect(R(p.x) - 1, R(p.y) - 1, 3, 3)
				ctx:style(tone.w)
				ctx:rect(R(p.x), R(p.y), 1, 1)
			end
		end,
		onReach = function(p)
			g.hurt(t, 3, { proc = true })
			g.fx.pop(p.x, p.y, tone, { r = 4 })
			g.fx.shards(p.x, p.y, 2, tone, flame)
			if o and o.land then
				o.land()
			end
			if hop then
				ember(g, p.x, p.y, g.nearest(110, { from = (t.aimX or t.x), ["not"] = t }), false, -sd)
			end
		end,
	})
end

-- 주먹을 내지르는 순간 손앞에 휘는 초승달 자국(0.09초 — 빠르기를 보여 준다 · 2026-11-29 리마스터): 밝은 테 + 흰 안쪽
local function smear(g, x: number, y: number, dir: number, r: number?)
	local tone, r0 = g.tone, r or 10
	g.fx.add(0.09, function(ctx, k)
		local rr, th = r0 * (0.8 + 0.4 * k), max(1, R(3 * (1 - k)))
		local out, inn = {}, {}
		for i = 0, 8 do
			local a = (-70 + i * 17.5) * 0.01745
			table.insert(out, { x + dir * cos(a) * rr, y + sin(a) * rr })
			table.insert(inn, 1, { x + dir * cos(a) * (rr - th - 1), y + sin(a) * (rr - th - 1) * 0.8 })
		end
		for _, q in inn do
			table.insert(out, q)
		end
		poly(ctx, out, if k < 0.5 then tone.w else tone.l)
	end)
end
-- 난타의 주먹마다 찍히는 용의 발톱 자국(2026-11-30): 위 뒤에서 아래 앞으로 그은 짧은 줄 셋(흰 → 밝은 색 → 사라짐 · 0.14초) · k = 크기 배수
local function clawMark(g, x: number, y: number, dir: number, k: number?)
	local tone, s = g.tone, k or 1
	g.fx.add(0.14, function(ctx, q)
		local len = 9 * s * min(1, q / 0.3 + 0.4)
		for i = -1, 1 do
			local ox, oy = i * 3 * s, -i
			line(ctx, x + dir * (ox - len * 0.4), y + oy - len * 0.5, x + dir * (ox + len * 0.4), y + oy + len * 0.5, if q < 0.4 then tone.w elseif q < 0.7 then tone.l else tone.n, if s > 1.2 then 2 else 1)
		end
	end)
end
-- 염왕권의 주먹(2026-11-30 — 공방 kits/salamander.js의 열셋째 ~ 열여섯째 판을 옮긴 것):
--  사용자 "훨씬 용머리가 연하게 출력되고 지금처럼 순차적으로 용머리가 나오는게아니라 작열권처럼 주먹치는모션끝에 연한 용이펙트 나오는식이야 개별입력으로 1타, 2타 , 3타 가 있는형식인거지" ·
--  "조금더 찐하게 만들고 3타만 용이 깨무는걸로" · "깨무는게 너무 빨라서 깨무는게 안보여 조금더 이펙트 찐하게하고 3타 깨무는게 잘보이게 조금조절해" · "크기좀 줄여 염왕권이펙트크기":
--  누를 때마다 주먹 하나 — 손앞의 초승달 자국(smear) + 주먹이 뻗는 끝(내 앞 KING.at점)에 옅은(KING.alpha) 용 머리 하나. 1 · 2타 = 물지 않는 작은 머리(pfx_sl_headroar_s · 1타는 조금 위 · 2타는 조금 아래) ·
--  3타 = 느리게 무는 가운데 머리(pfx_sl_headbite_m — 판정도 무는 때 KING.bite초에) · 강화판은 한 단계씩 큰 머리(pfx_sl_headroar · pfx_sl_headbite). at · at3 = { 보통, 강화판 }의 내 앞 자리.
--  1 · 2타의 판정 = 그 머리가 그려진 곳까지(KING.reach = { 보통, 강화판 } — 내 앞 0 ~ 30점 · 강화판 0 ~ 49점 · 높이 = 머리의 위 끝까지 up).
--   2026-12-08 제보 "염왕권 사거리가 이상해용(아마도 리매전 사거리 같아용)": 그 전에는 그림 없이 앞으로 날아가는 상자(420점/초 x 0.35초 — 내 앞 7 ~ 168점)가 맞아,
--   머리가 그려진 곳(30점)보다 다섯 배 넘게 먼 허수아비가 맞았다(11-29 날아가는 용 머리 판의 판정을 11-30 머리를 주먹 끝에 두며 그대로 둔 것). 머리 끝 = 그림 pfx_sl_headroar_s · pfx_sl_headroar의 모든 장의 앞 끝 · 위 끝(chars.generated에서 잰 것 — 보통 앞 30 · 위 32 · 강화판 앞 49 · 위 40)
--   2026-12-22 S838(사용자 "염왕권 보이는것보다 지금 사거리가 짧아 좀더 보이는거랑 동일하게 고쳐"): 판정이 머리 끝(30 · 49점)과 점 하나까지 같아, 머리 끝에서 앞으로 튀는 불티
--   (머리 끝 4점 안쪽에서 40점/초 x 0.3초 = 12점 — 38 · 57점까지 보인다)가 닿은 적은 맞지 않았다 → reach = 불티가 닿는 곳까지(40 · 60점 — 보이는 끝을 올림 · 제가 정한 것) ·
--   tip = 머리 끝(불티가 나오는 자리 — 그림은 그대로). 셋째 타(무는 머리 · 앞 8 ~ 132점)는 그대로
local KING = { at = { 18, 26 }, at3 = { 30, 40 }, alpha = 0.85, bite = 0.23, reach = { 40, 60 }, tip = { 30, 49 }, up = { 32, 40 } }
local function kingHead(g, enh: boolean, dy: number?, bite: boolean?)
	local at = if bite then KING.at3 else KING.at
	g.play(if bite then (if enh then "pfx_sl_headbite" else "pfx_sl_headbite_m") else (if enh then "pfx_sl_headroar" else "pfx_sl_headroar_s"), "play", g.fwd(at[if enh then 2 else 1]), g.y - 9 + (dy or 0), g.dir, { alpha = KING.alpha })
end
local function fist(g, dmg: number, alt: boolean?)
	local dir, tone, enh = g.dir, g.tone, g.s.enh == true
	local y = g.y - 9
	smear(g, g.fwd(10), y, dir, if enh then 13 else 10)
	kingHead(g, enh, if alt then 1 else -1)
	local i = if enh then 2 else 1
	g.hit(0, KING.reach[i], KING.up[i], 4, dmg, { kb = 60 })
	g.fx.shards(g.fwd(KING.tip[i] - 4), y, 3, tone, flameWith({ dir = dir, speed = 40, life = 0.3 })) -- (머리 앞 끝의 불티 — 그 전: 날아간 상자가 끝난 168점에 · 자리는 tip: S838에 판정만 늘렸다)
end

-- 불덩이 던지기의 불덩이 하나(2026-10-27 — 공방 kits/salamander.js의 meteorOrb를 줄마다 옮긴 것): 손 높이로 곧게 140점 날아갔다가 0.6초 만에 손으로 돌아온다
--  (그사이 영웅이 움직이면 그 손으로) · 불덩이마다 한 번 꿰뚫어 태운다(2026-11-04 1차로 옮기며 — 그 전 3차에서는 가는 길 · 오는 길에 한 번씩) · dmg = 그 불덩이의 몫(셋째는 4).
--  1차의 피해는 서버가 design/combat.js의 SKILLS.sl_meteor 상자로 정한다(world.luau) — 여기 dmg는 공방과 같게 둔 것
local ORB = { reach = 140, life = 0.6, up = 12, enh = 200 } -- enh = 강화판이 날아가는 거리(2026-11-04 — 강화된 사냥기는 범위가 엄청나게)
-- 화염 해일의 파도(2026-11-04 — 2차 사냥기 · 사용자 "4차 레이저 두께가 두꺼워져야하고 왜 뒤로도 불꽃이 터지냐 2차 사냥기 화염해일의 범위가 너무 넓잖아 밸류를 조절하라고 이전에 조정전 4차사냥기일때보다 훨씬좋잖아 평균 2차 사냥기 밸류에 맞춰야지"):
--  다른 직업의 2차 사냥기(초승달 가르기 · 질풍 일섬 · 회전 낫 · 달빛 파도 — 한쪽으로 120 ~ 260점 · 높이 22 ~ 34)에 맞춰 양쪽 90점씩(모두 180) · 위 30 · 아래 10으로 줄였다(그 전 같은 날: 한쪽 180 · 위 72 · 아래 32 — 조정 전 4차 때의 180 · 위아래 17보다 넓었다).
--  up · down = 파도가 지나는 자리의 위 · 아래로 맞는 높이 · speed x life = 한쪽으로 가는 거리 · tri = 맨 앞 불 세모의 높이 · n = 세모 수 · gap = 세모 사이 · hw = 세모 밑변의 반
--  pillar = 강화판에서 지나는 자리마다 솟는 불기둥의 높이. 값은 제가 정한 것(공방 kits/salamander.js의 TIDE와 같다)
local TIDE = {
	base = { up = 30, down = 10, speed = 180, life = 0.5, w = 28, tri = 26, n = 5, gap = 10, hw = 7, pillar = 0 },
	enh = { up = 50, down = 20, speed = 250, life = 0.6, w = 36, tri = 36, n = 6, gap = 12, hw = 9, pillar = 40 },
}
-- 굵은 광선(4차 화염 광선 — 2026-11-04 사용자 "4차 레이저 두께가 두꺼워져야하고" · 공방 kits/salamander.js의 thickBeam과 같다): 시트의 광선(waveproj · 16점)을 이 직업의 네 겹으로 두께 th까지 감싼다 —
--  손에서 끝까지 0.06초에 뻗고 · 위아래 가장자리가 일렁이다가 · 끝 무렵 가늘어지며 사라진다
--  2026-11-30(사용자 "화염 광선도 마찬가지 광선디자인은그대로여야해 색감이랑 불꽃형태만 넣는거야" · "화염광선에 레이져 옆으로 뾰족한효과 제거하고"): 색 = 불색 네 겹 · 가장자리를 두 물결로 거칠게(그 전: 고른 물결 하나 · 마디 14 → 22) ·
--   뻗는 동안 앞 끝에 곧은 불꽃 하나(흰 심). 옆으로 눕는 불꽃 혀는 없다
local BEAM_LAYERS = { { 1, "d" }, { 0.74, "n" }, { 0.46, "l" }, { 0.18, "w" } }
local function thickBeam(g, x: number, y: number, dir: number, len: number, th: number, life: number?)
	local tone, N, life0 = g.tone, 22, life or 0.42
	g.fx.add(life0, function(ctx, k)
		local reach, thin, t = len * min(1, k / 0.15), if k < 0.6 then 1 else 1 - (k - 0.6) / 0.4, k * life0
		local H = th * thin
		for _, layer in BEAM_LAYERS do
			local h = th * layer[1] * thin
			if h >= 1 then
				local top, bot = {}, {}
				for i = 0, N do
					local u = i / N
					local taper = if u < 0.08 then 0.4 + 0.6 * u / 0.08 else 1
					local w1 = 0.78 + 0.12 * sin(t * 40 + i * 1.7) + 0.1 * sin(t * 63 + i * 3.9)
					local w2 = 0.78 + 0.12 * sin(t * 36 + i * 2.3) + 0.1 * sin(t * 57 + i * 4.4)
					table.insert(top, { x + dir * reach * u, y - (h / 2) * taper * w1 })
					table.insert(bot, 1, { x + dir * reach * u, y + (h / 2) * taper * w2 })
				end
				for _, q in bot do
					table.insert(top, q)
				end
				poly(ctx, top, tone[layer[2]])
			end
		end
		if k < 0.3 and H >= 2 then -- 앞 끝의 불꽃 머리(뻗는 동안)
			local fx, fl = x + dir * reach, 1 - k / 0.3
			tongue(ctx, fx - dir * 2, y, H * 0.55, H * fl, tone, { ang = if dir > 0 then 0 else 180, sway = sin(t * 40) * 2, core = true })
			disc(ctx, fx, y, max(1, R(H * 0.3 * fl)), tone.w)
		end
	end)
end
-- 불덩이의 뒤로 찢기는 불꽃 혀 셋: { 기운 각(도), 길이의 몫 }
local ORB_TONGUES = { { -28, 0.6 }, { 28, 0.6 }, { 0, 1 } }
local function meteorOrb(g, dmg: number?)
	local dir, tone, enh = g.dir, g.tone, g.s.enh == true -- 강화판: 큰 불덩이 · 꼬리 불꽃 · 140 → 200점 · 맞는 크기 16 x 16 → 30 x 60 · 돌아서는 끝에서 불기둥
	local r, reach = if enh then 7 else 5, if enh then ORB.enh else ORB.reach
	local function hand(): number
		return g.fwd(8)
	end
	g.fx.ring(hand(), g.y - ORB.up, 1, 8, tone, { squash = 1, back = false, life = 0.14 })
	g.shot({
		x = hand(),
		y = g.y - ORB.up,
		life = ORB.life,
		w = if enh then 30 else 16,
		h = if enh then 60 else 16,
		dmg = dmg or 3,
		o = {},
		every = { 0.03, function(p)
			g.fx.shards(p.x, p.y, if enh then 2 else 1, tone, flameWith({ speed = 12, up = 0, life = 0.22 }))
		end },
		update = function(p)
			local k = min(1, p.t / p.life)
			p.k = k
			p.x = hand() + dir * reach * sin(math.pi * k)
			p.y = g.y - ORB.up
			if k > 0.5 and not p.turned then
				p.turned = true
				if enh then
					pillar(g, p.x, g.y, 14, 54, { life = 0.45, seed = p.x })
				end
			end
		end,
		-- 2026-11-30(사용자 "불덩이 던지기는 원래 디자인에서 불화염구를 던지는기술에서 색감만 다르게 불꽃처럼하는거고"): 둥근 불덩이 그대로 — 검붉은 테 · 뒤(나아가는 반대쪽)로 찢기는 불꽃 혀 셋
		--  (가운데가 길고 일렁인다 · 강화판은 더 길다) · 심이 앞으로 조금 쏠린다. 공방 kits/salamander.js의 meteorOrb와 같다
		draw = function(ctx, p)
			local face = dir * (if (p.k or 0) < 0.5 then 1 else -1)
			local fl, back = 0.75 + 0.25 * sin(p.t * 40), if face > 0 then 180 else 0
			for _, q in ORB_TONGUES do
				local da, m = q[1], q[2]
				tongue(ctx, p.x - face * (r - 2), p.y, r * (if da ~= 0 then 1.2 else 1.6), r * (if enh then 3.4 else 2.6) * m * (if da ~= 0 then 1 - 0.3 * fl else fl), tone, { ang = back + da, sway = sin(p.t * 34 + da) * 1.5, core = false })
			end
			disc(ctx, p.x, p.y, r + 1, tone.d)
			disc(ctx, p.x, p.y, r, tone.n)
			disc(ctx, p.x + face, p.y - 1, r - 2, tone.l)
			ctx:style(tone.w)
			ctx:rect(R(p.x + face) - 1, R(p.y) - 1, if enh then 3 else 2, if enh then 3 else 2)
		end,
		finish = function(_p) -- 받기: 손에서 작게 번쩍
			g.fx.ring(hand(), g.y - ORB.up, 1, 7, tone, { squash = 1, back = false, life = 0.12 })
			g.fx.shards(hand(), g.y - ORB.up, 4, tone, flameWith({ speed = 50, life = 0.25 }))
		end,
	})
end

local function fireZone(g, x: number, y: number, w: number, life: number) -- 바닥에서 일렁이는 낮은 불길 줄(계속 태운다)
	local tone = g.tone
	return g.shot({ x = x, y = y, life = life, back = true, tick = 0.5, w = w, h = 22, dmg = 2, o = { proc = true }, draw = function(ctx, p)
		local k = min(1, (p.life - p.t) * 2)
		for i = -floor(w / 16), floor(w / 16) do
			local h, fx = (4 + 6 * abs(sin(p.t * 7 + i * 1.7))) * k, p.x + i * 8
			poly(ctx, { { fx - 4, p.y }, { fx + sin(p.t * 5 + i) * 2, p.y - h }, { fx + 4, p.y } }, if i % 2 ~= 0 then tone.n else tone.l)
		end
	end })
end

-- 불꽃 한 가닥: 밑동 (x, y)에서 ang(도, 90 = 위) 쪽으로 높이 h — 어두운 자주 · 네온 · 밝은 속 · 흰 심 네 겹, 끝이 sway만큼 휜다
local TONGUE = { { 1, "d" }, { 0.78, "n" }, { 0.52, "l" }, { 0.26, "w" } }
function tongue(ctx, x: number, y: number, w: number, h: number, tone, o)
	if h < 2 then
		return
	end
	local ang, sway, core = (o and o.ang) or 90, (o and o.sway) or 0, not (o and o.core == false)
	local a = ang * 0.01745
	local dx, dy, px, py = cos(a), -sin(a), sin(a), cos(a)
	for _, layer in TONGUE do
		local k, key = layer[1], layer[2]
		if key == "w" and not core then
			continue
		end
		local ww, hh, sw = w * k, h * (0.55 + 0.45 * k), sway * k
		local pts = { { -ww / 2, 0 }, { -ww * 0.56 + sw * 0.2, hh * 0.36 }, { -ww * 0.2 + sw * 0.6, hh * 0.72 }, { sw, hh }, { ww * 0.26 + sw * 0.5, hh * 0.6 }, { ww * 0.56 + sw * 0.15, hh * 0.3 }, { ww / 2, 0 } }
		for i, p in pts do
			pts[i] = { x + px * p[1] + dx * p[2], y + py * p[1] + dy * p[2] }
		end
		poly(ctx, pts, tone[key])
	end
end
-- 불기둥: 솟구쳤다가 흔들리며 잦아드는 불꽃 + 양옆의 작은 불꽃 둘
function pillar(g, x: number, y: number, w: number, h: number, o)
	local delay, life, seed = (o and o.delay) or 0, (o and o.life) or 0.55, (o and o.seed) or 0
	local tone = g.tone
	g.fx.add(life, function(ctx, k)
		local grow, t = if k < 0.16 then k / 0.16 else (1 - (k - 0.16) / 0.84) ^ 0.7, k * life
		if k < 0.6 then
			tongue(ctx, x - w * 0.45, y, w * 0.55, h * grow * 0.5, tone, { sway = -2 + sin(t * 30 + seed), core = false })
			tongue(ctx, x + w * 0.45, y, w * 0.55, h * grow * 0.42, tone, { sway = 2 + sin(t * 26 + seed), core = false })
		end
		tongue(ctx, x, y, w * (0.7 + 0.3 * grow), h * grow, tone, { sway = sin(t * 22 + seed) * w * 0.3, core = k < 0.55 })
	end, { delay = delay })
end
-- 화염 강타 — 모으기: 머리 위에서 불티가 모여들며 불덩이가 자란다(불덩이 둘레로 불꽃 혀가 돈다)
local function gather(g, dur: number)
	local tone, grow = g.tone, if g.s.enh then 11 else 7 -- 강화판: 불덩이가 더 크게 자란다
	g.shot({ x = g.x, y = g.y - 33, life = dur, update = function(p)
		p.x, p.y = g.x, g.y - 33
	end, draw = function(ctx, p)
		local k = p.t / p.life
		local r = R(3 + grow * k)
		for i = 0, 5 do
			local a = i * 60 + p.t * 260
			tongue(ctx, p.x + cos(a * 0.01745) * r * 0.6, p.y - sin(a * 0.01745) * r * 0.6, 5, r * 0.9 + 3, tone, { ang = a, core = false })
		end
		disc(ctx, p.x, p.y, r, tone.n)
		disc(ctx, p.x, p.y, R(r * 0.7), tone.l)
		disc(ctx, p.x, p.y, max(1, R(r * 0.35)), tone.w)
		for i = 0, 5 do
			local u, a = (p.t * 3 + i * 0.17) % 1, i * 1.9 + 0.4
			local d = 28 * (1 - u) + r
			ctx:style(if u > 0.5 then tone.l else tone.n)
			ctx:rect(R(p.x + cos(a) * d), R(p.y - abs(sin(a)) * d * 0.8), 2, 2)
		end
	end })
end
-- 화염 강타 — 내리침(3차 사냥기 — 2026-11-04 사용자 "… 3차 사냥기를 화염강타"): 양옆 130(달아오름 151 · 강화판 190) · 위 56(강화판 96) — 범위 · 몫은 그대로.
--  2026-11-30 리마스터(사용자 "화염강타는 이대로 합격"): 부채꼴 불꽃 혀 · 별 섬광 · 땅을 훑는 쐐기 · 양옆 불기둥 · 연기 → 땅을 휘감는 바다뱀 그림 하나(pfx_sl_coilslam — 내려친 자리에서 튀어나와
--   양옆의 납작한 타원을 한 바퀴 넘게 돌고 앞에서 문다 · 강화판은 큰 것 pfx_sl_coilslam2) + 불티 + 그을린 자국. 공방 kits/salamander.js의 slam과 같다
local SCORCH = { -17, -6, 4, 13, 22 }
local function slam(g)
	local x, y, tone, enh = g.x, g.floorY, g.tone, g.s.enh == true -- (y = 발밑의 땅: 공중에서 써도 그 땅을 내리쳐 터뜨린다 — 2026-12-02)
	local big = hot(g) or enh
	local n = if enh or big then 7 else 6
	local step = if enh then 27 else 21
	local reach = if enh then 190 else n * step + 4
	g.play(if enh then "pfx_sl_coilslam2" else "pfx_sl_coilslam", "play", x, y, g.dir, {})
	g.fx.shards(x, y - 6, if enh then 14 else 10, tone, flameWith({ speed = if enh then 200 else 160, up = 100 }))
	g.fx.add(1.2, function(ctx, k)
		ctx:alpha(0.45 * (1 - k))
		ctx:style(0x12161c)
		ctx:rect(R(x - 30), R(y), 60, 1)
		ctx:rect(R(x - 20), R(y) + 1, 40, 1)
		ctx:alpha(1 - k)
		ctx:style(tone.n)
		for _, dx in SCORCH do
			if floor(k * 12 + dx + 40) % 3 ~= 0 then
				ctx:rect(R(x + dx), R(y), 1, 1)
			end
		end
		ctx:alpha(1)
	end, { back = true })
	g.hitAt(x, y, reach, if enh then 96 else 56, 8, { lift = 230, stop = 0.08 })
	g.shake(1, 0.12)
end
-- 화산권(4차 극딜기 sl_dragon · 다시 쓰기 60초) — 2026-10-26 다시 지음(사용자 "살라맨더 4차 60초쿨 극딜기 … 돌진하는 매커니즘을 좀 빼고 스킬설계를 다시해봐"):
--  전에는 「화염 질주」(310도트 돌진) → 10-26 제자리: 앞의 땅이 갈라지고 거대한 불주먹이 솟구쳐 띄운다(8) → 꼭대기에서 터진다(14) → 4초 불탄다.
--  2026-11-30(사용자 "화산권 좀 연타형식으로 불꽃주먹이 나와서 다다다다 치는 메이플 은월의 파쇄연권 스킬처럼"): 내 앞 VOLCANO_AT점의 한 자리를 큰 불주먹 아홉이 여러 각도에서 0.095초마다 친다
--   (punch를 빠르게 되풀이하는 동안) → 두 주먹이 위에서 내리꽂혀(slam) 터진다 → 4초 불탄다. 그림 = 공방 pixelfx lune/sl-firebarrage 하나(pfx_sl_firebarrage — 51장 1.7초 · 때는 그 그림의 것과 같다).
--   몫: 그 전의 8 + 14 = 22를 주먹 아홉 x 1 + 마지막 13으로 나눴다(합이 같다). 공방 kits/salamander.js의 barrage와 같다 — 다른 점 하나: 게임은 멈칫(stop) 동안 내 화면의 때만 서고 그림(g.play)은 흐른다 →
--   아홉 주먹의 멈칫(공방 0.03초씩)을 빼 그림과 타가 어긋나지 않게 했다(마지막 내리꽂기의 멈칫은 그대로 · 제가 정한 것)
local VOLCANO_AT, VOLCANO_W = 70, 150 -- 치는 자리(내 앞 몇 도트) · 맞고 불타는 너비(그 전과 같다)
local BARRAGE = { t0 = 0.15, gap = 0.095, fly = 0.05, n = 9, slam = 1.16, w = 1, last = 13 }
local function barrage(g)
	local cx, y, tone = g.fwd(VOLCANO_AT), g.floorY, g.tone -- (y = 발밑의 땅: 공중에서 써도 그 땅을 두들기고 불태운다 — 2026-12-02)
	g.dim(0.4, 1.9)
	g.play("pfx_sl_firebarrage", "play", cx, y, g.dir, {})
	for i = 0, BARRAGE.n - 1 do -- 다다다다
		g.after(BARRAGE.t0 + i * BARRAGE.gap + BARRAGE.fly, function()
			g.hitAt(cx, y, VOLCANO_W / 2 - 5, 100, BARRAGE.w, { kb = 8 })
			g.shake(1, 0.05)
		end)
	end
	g.after(BARRAGE.slam, function() -- 두 주먹이 내리꽂힌다: 터짐 · 4초 불타는 땅
		g.invert(0.06)
		g.shake(7, 0.35)
		g.fx.shards(cx, y - 10, 10, tone, flameWith({ speed = 140, up = 200 }))
		g.hitAt(cx, y, VOLCANO_W / 2, 90, BARRAGE.last, { kb = 120, lift = 180, stop = 0.1 })
		fireZone(g, cx, y, VOLCANO_W, 4)
	end)
end

-- 파공권(그 전 「화룡 승천」 · sl_wyrm — 4차 광역기 · 다시 쓰기 9초(2026-12-21 S824 — S814 10초 · 그 전 12초) · 맵 전체 — 2026-10-24 사용자 "무니, 리븐 광역기 만든것처럼 엑시온, 리퍼, 살라맨더 4차 스킬포인트 조정해서 그 빈포인트로 투자하는 완전 멋진 광역기만들자"):
--  그 전(10-24 ~): 주먹에서 불꽃 용이 뛰쳐나와 화면을 휘감아 날다 하늘로 솟구쳤다(코드로 그린 용 · 판정은 쓰는 순간).
--  2026-11-30(사용자 "화룡승천은 좀더 화려하게 스킬이름도 다르게하고 화면에 주먹자국 팡 나면서 화면깨지고 광역기 이런느낌으로" ·
--   "파공권깨지는게 왜 네모로 갈려서 깨지는거야 깨지는 자국이랑 동일해야지 그리고 주먹 자국 퀄리티도 너무낮고"): 이름 「파공권」 — 주먹을 내지르면 큰 불주먹이 화면 가운데(보는 쪽으로 PAGONG.dx)에 「팡」
--   (그림 pfx_sl_fistprint) · PAGONG.hit초에 맵의 모든 적이 맞는다(멈칫) → 자국에서 화면 끝까지 금이 번지고 → PAGONG.brk초에 금의 그물 그대로 조각나 바깥으로 튀고 · 돌고 · 떨어진다 ·
--   적마다 불기둥 · 화면이 주황으로 한 번 달아오른다. 금이 곧 조각의 가장자리다: 그물 = 자국 둘레에서 화면 밖까지 뻗는 꺾인 줄 PAGONG.n개 + 그 줄들을 잇는 둘레 금 둘 →
--   그물의 칸(줄 사이 x 띠 셋 + 가운데)이 그대로 조각 = 어둡게 물든 유리(금이 번지는 동안 화면 전체를 덮던 어둠)의 조각. 화면 그림 자체를 오려 옮기지는 않는다(로블록스는 네모로만 오릴 수 있다).
--  공방 kits/salamander.js의 pagong · pagongNet을 줄마다 옮긴 것. 판정의 몫(12)은 그 전과 같고 때만 쓰는 순간 → 0.1초 뒤. 옮기며 더한 것: 화면 밖으로 뻗는 금 · 조각은 화면 안의 부분만 찍는다(lineIn · clipPoly —
--   점을 하나씩 찍는 그림판이 화면 밖을 헛돌지 않게) · 그물은 처음 그릴 때 만든다(서버는 그리지 않으니 만들지 않는다)
--  띠의 번호: 공방은 0부터(가운데 -1) · 여기는 1부터(가운데 0)
local PAGONG = { hit = 0.1, brk = 0.56, dx = 36, dy = -14, n = 10, rings = { { 46, 34 }, { 92, 70 }, { 176, 136 } }, far = 520, tint = 0.5, glass = 0x10131a, life = 0.95 }
local VW, VH = Origin.VW, Origin.VH
local function hyp(x: number, y: number): number
	return sqrt(x * x + y * y)
end
-- 선의 화면 안 부분(t0 ~ t1)을 한 변씩 좁힌다
local function clipT(p: number, q: number, t0: number, t1: number): (boolean, number, number)
	if p == 0 then
		return q >= 0, t0, t1
	end
	local r = q / p
	if p < 0 then
		if r > t1 then
			return false, t0, t1
		end
		return true, max(t0, r), t1
	end
	if r < t0 then
		return false, t0, t1
	end
	return true, t0, min(t1, r)
end
-- 선을 네모(box = { 왼쪽, 위, 오른쪽, 아래 }) 안의 부분만 긋는다
local function lineIn(ctx, ax: number, ay: number, bx: number, by: number, c: number, th: number, box)
	local dx, dy = bx - ax, by - ay
	local ok, t0, t1 = clipT(-dx, ax - box[1], 0, 1)
	if ok then
		ok, t0, t1 = clipT(dx, box[3] - ax, t0, t1)
	end
	if ok then
		ok, t0, t1 = clipT(-dy, ay - box[2], t0, t1)
	end
	if ok then
		ok, t0, t1 = clipT(dy, box[4] - ay, t0, t1)
	end
	if ok then
		line(ctx, ax + dx * t0, ay + dy * t0, ax + dx * t1, ay + dy * t1, c, th)
	end
end
-- 다각형을 네모 안의 부분만 남긴다(한 변씩 잘라 낸다): { 축(1 가로 · 2 세로), box의 몇째, 안쪽의 부호 }
local CLIP = { { 1, 1, 1 }, { 1, 3, -1 }, { 2, 2, 1 }, { 2, 4, -1 } }
local function clipPoly(pts, box)
	local out = pts
	for _, e in CLIP do
		local inp, ax, bound, sg = out, e[1], box[e[2]], e[3]
		out = {}
		local n = #inp
		for i = 1, n do
			local a, b = inp[i], inp[i % n + 1]
			local da, db = sg * (a[ax] - bound), sg * (b[ax] - bound)
			if da >= 0 then
				table.insert(out, a)
			end
			if (da >= 0) ~= (db >= 0) then
				local t = da / (da - db)
				table.insert(out, { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t })
			end
		end
	end
	return out
end
-- 금의 그물: node[i][b] = 줄 i의 마디(b 1 자국 둘레 · 2 · 3 둘레 금 · 4 화면 밖) · mid[i][b] = 마디 사이의 꺾인 점 · rmid[i][b] = 둘레 금(b 1 ~ 3)에서 줄 i와 i + 1 사이의 꺾인 점
--  cells = 조각: 가운데(자국 · b 0) + 줄 사이 x 띠 셋(b 1 ~ 3). pts = 꼭짓점(금을 따라) · cx, cy = 도는 가운데 · dx, dy = 튀는 쪽 · v 빠르기 · w 도는 빠르기 · dly 늦게 · glint 빛 줄
local function pagongNet(g, px: number, py: number)
	local n = PAGONG.n
	local node, mid, rmid, ang = {}, {}, {}, {}
	for i = 1, n do
		ang[i] = ((i - 1) / n) * math.pi * 2 + 0.25 + (g.rnd() - 0.5) * 0.3
	end
	for i = 1, n do
		local a, row = ang[i], {}
		for b, ring in PAGONG.rings do
			local k = if b > 1 then 0.85 + g.rnd() * 0.3 else 1
			local da = if b > 1 then (g.rnd() - 0.5) * 0.12 else 0
			row[b] = { px + cos(a + da) * ring[1] * k, py + sin(a + da) * ring[2] * k }
		end
		row[4] = { px + cos(a) * PAGONG.far, py + sin(a) * PAGONG.far }
		node[i] = row
		local ms = {}
		for b = 1, 3 do
			local p0, p1 = row[b], row[b + 1]
			local len = hyp(p1[1] - p0[1], p1[2] - p0[2])
			if len == 0 then
				len = 1
			end
			local off = (g.rnd() - 0.5) * min(22, len * 0.22)
			local u = 0.35 + g.rnd() * 0.3
			ms[b] = { p0[1] + (p1[1] - p0[1]) * u - (p1[2] - p0[2]) / len * off, p0[2] + (p1[2] - p0[2]) * u + (p1[1] - p0[1]) / len * off }
		end
		mid[i] = ms
	end
	for i = 1, n do
		local j = i % n + 1
		local rs = {}
		for b = 1, 3 do
			local p0, p1 = node[i][b], node[j][b]
			local mx, my = (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2
			local k = if b > 1 then 0.86 + g.rnd() * 0.22 else 1.04
			rs[b] = { px + (mx - px) * k, py + (my - py) * k }
		end
		rmid[i] = rs
	end
	local centre = {}
	for i = 1, n do
		table.insert(centre, node[i][1])
		table.insert(centre, rmid[i][1])
	end
	local cells = { { b = 0, pts = centre } }
	for i = 1, n do
		local j = i % n + 1
		for b = 1, 3 do
			local pts = { node[i][b], mid[i][b], node[i][b + 1] }
			if b < 3 then
				table.insert(pts, rmid[i][b + 1])
			end
			table.insert(pts, node[j][b + 1])
			table.insert(pts, mid[j][b])
			table.insert(pts, node[j][b])
			table.insert(pts, rmid[i][b])
			table.insert(cells, { b = b, pts = pts })
		end
	end
	for _, c in cells do
		local sx, sy = 0, 0
		for _, p in c.pts do
			sx += p[1]
			sy += p[2]
		end
		local cx, cy = sx / #c.pts, sy / #c.pts
		if c.b == 3 then -- (맨 바깥 띠는 화면 밖까지 뻗어 있다 — 보이는 쪽에서 돈다)
			local d = hyp(cx - px, cy - py)
			if d == 0 then
				d = 1
			end
			cx, cy = px + (cx - px) / d * 230, py + (cy - py) / d * 230
		end
		c.cx, c.cy = cx, cy
		local dx, dy = cx - px, cy - py
		local r = hyp(dx, dy)
		if r == 0 then
			r = 1
		end
		local band = c.b - 1 -- (공방의 띠 번호 — 가운데 -1 · 띠 0 ~ 2)
		c.dx = if band < 0 then 0 else dx / r
		c.dy = if band < 0 then 0 else dy / r
		c.v = if band < 0 then 0 else (150 + g.rnd() * 90) * (1.15 - 0.22 * band)
		c.w = (g.rnd() - 0.5) * (if band < 0 then 1.2 else 5.5 - 1.3 * band)
		c.dly = if band < 0 then 0 else 0.02 + 0.035 * band
		c.glint = g.rnd()
	end
	return { node = node, mid = mid, rmid = rmid, cells = cells }
end
local function pagong(g)
	local cam, dir, tone, n = Origin.camOf(g), g.dir, g.tone, PAGONG.n
	local px, py = cam.x + VW / 2 + dir * PAGONG.dx, cam.y + VH / 2 + PAGONG.dy
	-- 화면을 깨는 그림(어두워지는 유리 · 금 · 화면 가운데의 주먹 자국 · 조각 · 주황 빛)은 내가 쓴 것에만(2026-12-08 사용자 "자기한테만 보여야하는데 맵에있는 모두에게 보여버려" —
	--  그 전에는 같은 맵의 다른 사람 화면 가운데에도 주먹 자국이 찍히고 화면이 깨졌다). 남에게는 몸의 동작 · 맞은 적마다의 불기둥만 보인다.
	local mine = g.own == true
	local net
	local function netOf()
		if not net then
			net = pagongNet(g, px, py)
		end
		return net
	end
	local function viewBox() -- 지금의 화면(조금 넉넉히)
		local c = Origin.camOf(g)
		return { c.x - 4, c.y - 4, c.x + VW + 4, c.y + VH + 4 }
	end
	local function seg(ctx, box, a, b, hotNow: boolean, far: boolean) -- 금 한 토막: 검은 틈(3점) 위에 달아오른 속(1점)
		lineIn(ctx, a[1], a[2], b[1], b[2], 0x2a0d0a, 3, box)
		lineIn(ctx, a[1], a[2], b[1], b[2], if hotNow then tone.w elseif far then tone.n else tone.l, 1, box)
	end
	-- ① 어둡게 물드는 유리(쓰는 순간부터 깨질 때까지 화면 전체) + 금의 그물(팡 뒤 0.2초에 화면 끝까지 번진다 — 줄이 둘레 금에 닿으면 그 둘레 금이 켜진다)
	if mine then g.fx.add(PAGONG.brk, function(ctx, k)
		local t, c0 = k * PAGONG.brk, Origin.camOf(g)
		ctx:alpha(PAGONG.tint * min(1, t / PAGONG.hit))
		ctx:style(PAGONG.glass)
		ctx:rect(R(c0.x) - 8, R(c0.y) - 8, VW + 16, VH + 16)
		ctx:alpha(1)
		if t >= PAGONG.hit then
			local web, box = netOf(), viewBox()
			local grow, hotNow = min(1, (t - PAGONG.hit) / 0.2) * 3, t - PAGONG.hit < 0.07 -- grow = 금의 앞 끝이 지난 띠(0 ~ 3)
			for i = 1, n do
				for b = 1, 3 do
					local u = math.clamp(grow - (b - 1), 0, 1)
					if u <= 0 then
						break
					end
					local A, M, B = web.node[i][b], web.mid[i][b], web.node[i][b + 1]
					if u < 0.5 then
						seg(ctx, box, A, { A[1] + (M[1] - A[1]) * u * 2, A[2] + (M[2] - A[2]) * u * 2 }, hotNow, b > 1)
					else
						seg(ctx, box, A, M, hotNow, b > 1)
						seg(ctx, box, M, { M[1] + (B[1] - M[1]) * (u * 2 - 1), M[2] + (B[2] - M[2]) * (u * 2 - 1) }, hotNow, b > 1)
					end
				end
				for b = 2, 3 do
					if grow >= b - 1 then
						local j = i % n + 1
						seg(ctx, box, web.node[i][b], web.rmid[i][b], hotNow, true)
						seg(ctx, box, web.rmid[i][b], web.node[j][b], hotNow, true)
					end
				end
			end
		end
	end) end
	if mine then
		g.play("pfx_sl_fistprint", "play", px, py, dir, {})
	end
	g.after(PAGONG.hit, function() -- 팡: 맵의 모든 적이 한꺼번에 맞는다(멈칫 · 흔들림)
		g.stop(0.07)
		g.shake(5, 0.25)
		for _, m in g.mobs() do
			g.hurt(m, 12, { stop = 0.08 })
		end
	end)
	g.after(PAGONG.brk, function() -- 깨진다: 그물의 칸이 그대로 조각 — 자국에서 바깥으로 튀며 돌고 떨어진다(가까운 띠부터) · 적마다 불기둥 · 화면이 주황으로 한 번 달아오른다
		g.shake(8, 0.4)
		g.invert(0.04)
		if mine then g.fx.add(PAGONG.life, function(ctx, k)
			local t, web, box = k * PAGONG.life, netOf(), viewBox()
			for _, c in web.cells do
				local u = max(0, t - c.dly)
				local a = max(0, 1 - max(0, u - 0.35) / 0.5)
				if a > 0 then
					local ox, oy, rot = c.dx * c.v * u, c.dy * c.v * u + 0.5 * 560 * u * u, c.w * u
					local cs, sn, sc = cos(rot), sin(rot), 1 - 0.3 * min(1, u / 0.7)
					local pts = {}
					for i, p in c.pts do
						local lx, ly = (p[1] - c.cx) * sc, (p[2] - c.cy) * sc
						pts[i] = { c.cx + ox + lx * cs - ly * sn, c.cy + oy + lx * sn + ly * cs }
					end
					local shown = clipPoly(pts, box)
					if #shown >= 3 then -- 어두운 유리 조각
						ctx:alpha(min(1, PAGONG.tint * 1.5) * a)
						poly(ctx, shown, PAGONG.glass)
					end
					ctx:alpha(a)
					local edge = if u < 0.08 then tone.w elseif u < 0.3 then tone.l else tone.n
					for i = 1, #pts do -- 달아오른 가장자리(= 금)
						local p0, p1 = pts[i], pts[i % #pts + 1]
						if not (c.b == 3 and hyp(p0[1] - p1[1], p0[2] - p1[2]) > 300) then
							lineIn(ctx, p0[1], p0[2], p1[1], p1[2], edge, 1, box)
						end
					end
					if c.glint > 0.45 and #pts > 4 then -- 유리의 빛 줄
						local p0, p1 = pts[2], pts[#pts - 1]
						lineIn(ctx, p0[1] * 0.7 + p1[1] * 0.3, p0[2] * 0.7 + p1[2] * 0.3, p0[1] * 0.3 + p1[1] * 0.7, p0[2] * 0.3 + p1[2] * 0.7, 0xffffff, 1, box)
					end
				end
			end
			ctx:alpha(1)
		end)
		local c2 = Origin.camOf(g)
		g.fx.add(0.3, function(ctx, k)
			ctx:alpha(0.25 * (1 - k))
			ctx:style(tone.n)
			ctx:rect(R(c2.x), R(c2.y), VW, VH)
			ctx:alpha(1)
		end, { back = true })
		g.fx.shards(px, py, 14, tone, flameWith({ speed = 220, up = 60 }))
		end
		for _, m in g.mobs() do
			local mx, my = (m.aimX or m.x), m.y
			pillar(g, mx, my, 16, 40 + (if m.boss then 30 else 0), { life = 0.5, seed = mx })
			g.fx.shards(mx, my - (m.h or 16) / 2, 6, tone, flame)
		end
	end)
end

-- ---------- 각성기 천붕권(2026-11-20 — 공방 js/lune/kits/salamander.js의 11-19 새 것 + 11-20의 큰 폭풍과 같다 · 그림 = 공방 tools/build_lune_origin3_salamander.mjs → fx/origin3 → 캐릭터 판 or3_sl_blast · or3_sl_sky) ----------
--  사용자 2026-11-20: "각성기들 새로운 디자인들도 적용하고 샛래맨더는 마지막에 작은폭풍 여러개가아니라 큰폭풍한개로해줘" — 11-15의 것(날아드는 불꽃 주먹 · 하늘까지 솟는 주먹 · 하늘이 덩어리로 무너짐)을 걷어 냈다. 컷신 없음 · 화면 깨짐 없음.
--  정체성 = 주먹 세 번으로 열기를 가득 채우고 넷째가 강화된 한 방: ① 큰 주먹 셋 — 칠 때마다 주먹이 지나간 불줄기와 터지는 불덩이(or3_sl_blast) · 열기가 34% → 68% → 가득으로 찬다
--   ② 넷째(slam 11장): 내 앞에서 큰 불 폭풍 하나가 소용돌이치며 화면 높이까지 솟는다(or3_sl_sky — 밑동의 큰 폭발 · 땅을 따라 번지는 낮은 불길 · 한 박자 멈춤 · 가장 큰 숫자) — 열기를 모두 쓴다(폭주 중이면 그대로)
--  몫: 세 번 x 8 + 한 방 72 = 96(그 전의 8 x 4.5 + 20 + 4 x 10과 합이 같다). 열기는 서버가 정한다(서버의 묶음에서 g.s.heat에 쓰면 캐릭터의 열기가 바뀐다 — sim/caster.luau의 bridge)
local SLO = { w = 8, last = 72, heat = { 0.34, 0.68, 1 }, beat = 0.28, fps = 20 }
local function slFist(i: number)
	return function(g)
		g.s.heat = math.round(HEAT.max * SLO.heat[i + 1]) -- 열기가 찬다(세 번이면 가득)
		g.s.lastHit = g.clock
		g.play("or3_sl_blast", "play", g.x + g.dir * i * 14, g.y - (if i == 1 then 10 else 0), g.dir, {}) -- (셋이 조금씩 다른 자리에서 터진다)
		Origin.hitAll(g, SLO.w, { stop = 0.04 })
		g.shake(if i == 2 then 2 else 1, 0.08)
	end
end
local function slOriginStart(g)
	g.dim(0.5, 2.6)
end
local function slOriginErupt(g)
	g.play("or3_sl_sky", "play", g.x, g.y, g.dir, { back = true })
	g.stop(SLO.beat)
	g.invert(0.06)
	g.shake(8, 0.5)
	Origin.hitAll(g, SLO.last, { lift = 240, stop = 0.08 })
	if not g.has("sl_overheat") then
		g.s.heat = 0 -- 열기를 모두 썼다(강화판과 같다 — 폭주 중이면 그대로)
	end
end

local skills = {
	{ id = "sl_beam", key = "R", shot = 0.46, segs = { { clip = "wave", fps = 18, ev = { [7] = function(g)
		local x, y, gy, dir, tone = g.fwd(12), g.y - 9, g.y, g.dir, g.tone -- 시트의 광선(182x16)을 주먹 높이에 그대로 깐다(그림 = cast.luau의 sprite)
		-- 4차 사냥기(2026-11-04 사용자 "… 4차 사냥기를 화염 광선으로" — 그 전 1차): 광선이 화면 끝까지(182 → 364 — 시트의 광선을 둘 잇는다) · 굵게(위 thickBeam — 두께 22 · 강화판 32) · 위로 22 → 34.
		--  강화판(사용자 "강화공격 사냥기 적용될때 사냥범위가 엄청나야하고"): 위로 66 · 광선을 따라 끝까지 차례로 불기둥 · 손에 별 모양 섬광. 앞으로만(같은 날 "왜 뒤로도 불꽃이 터지냐" — 뒤로도 쏘던 것을 뺐다)
		local enh, L = g.s.enh == true, 182
		thickBeam(g, x, y, dir, L * 2, if enh then 32 else 22)
		g.shot({ x = x, y = y, life = 0.42, sprite = "waveproj", dir = dir, fps = 14 })
		g.after(0.03, function()
			g.shot({ x = x + dir * 182, y = y, life = 0.39, sprite = "waveproj", dir = dir, fps = 14 })
		end)
		g.fx.streaks(x + dir * (L - 1), gy, 14, -dir, tone, { w = L * 2 - 12, h = 16 })
		local D = if enh then 40 else 28 -- 아래로 더(2026-11-04 사용자 "화염광선 하단판정이 더 후하게 들어가야해"): 발밑 6 → 34(강화판 46)까지 — hitAt의 상자는 y - h ~ y + 6이라 y를 D만큼 내리고 h에 D를 더한다
		for i = 0, 2 do
			g.after(i * 0.07, function()
				g.hitAt(x + dir * L, gy + D, L, (if enh then 66 else 34) + D, 3, if i == 2 then { kb = 120, dir = dir } else { dir = dir })
			end)
		end
		g.after(0.2, function()
			for i = 0, 17 do
				g.fx.shards(x + dir * (10 + i * 20), y, 2, tone, flame)
			end
		end)
		if enh then
			flash(g, x, y, 22)
			for i = 1, 14 do
				pillar(g, x + dir * i * 26, gy, 12, 62 - (i % 2) * 12, { delay = i * 0.025, life = 0.45, seed = i })
			end
		end
	end } } } },
	-- cutEv = 6: 잇기(연환)는 첫 주먹(6째 장) 뒤부터 — 그때 끊으면 둘째 주먹은 나가지 않는다(2026-12-04 사용자 "연타형식 스킬들이 … 캔슬에서 문제" · sim/caster.luau Caster.cutOpen)
	{ id = "sl_punch", key = "A", shot = 0.6, segs = { { clip = "punch", fps = 22, cutEv = 6, ev = {
		[6] = function(g)
			g.fx.shards(g.fwd(22), g.y - 8, 6, g.tone, flameWith({ dir = g.dir, spread = 0.8 }))
			g.hit(0, 38, 24, 4, 3, { kb = 50 })
			if g.s.enh then -- 강화판: 주먹 앞에 큰 불주먹
				local x, y, dir, tone = g.fwd(22), g.y - 9, g.dir, g.tone
				g.fx.add(0.16, function(ctx, k)
					ctx:alpha(1 - k)
					drawFist(ctx, x + dir * 8 * k, y, 8, dir, tone)
					ctx:alpha(1)
				end)
			end
		end,
		[12] = function(g)
			g.fx.ring(g.fwd(24), g.y - 8, 3, 16, g.tone, { squash = 1, back = false, life = 0.2 })
			g.fx.shards(g.fwd(24), g.y - 8, 9, g.tone, flameWith({ dir = g.dir, spread = 0.9, speed = 130 }))
			g.hit(0, 42, 26, 4, 5, { kb = 150, stop = 0.05 })
			if g.s.enh then -- 강화판: 둘째 타에 별 모양 섬광 · 앞으로 부채꼴 불꽃 혀
				local x, y, dir, tone = g.fwd(26), g.y - 8, g.dir, g.tone
				flash(g, x, y, 28)
				g.fx.add(0.3, function(ctx, k)
					local len = 26 * (if k < 0.3 then k / 0.3 else 1 - (k - 0.3) / 0.7)
					for i = -2, 2 do
						tongue(ctx, x, y, 10, len * (if i % 2 ~= 0 then 0.75 else 1), tone, { ang = (if dir > 0 then 0 else 180) + i * 22, core = k < 0.5 })
					end
				end)
				g.fx.shards(x, y, 12, tone, flameWith({ dir = dir, spread = 0.9, speed = 170 }))
			end
		end,
	} } } },
	-- 화염 강타: 선딜을 줄였다(2026-10-26 사용자 "샐러맨더 2차 사냥기 선딜좀줄이자") — 팔을 든 5째 장부터 초당 20장(전에는 0째 장부터 16장): 내리치기까지 0.69 → 0.30초 · 한 번 0.70초(전 1.19초).
	--  불덩이를 모으는 그림은 첫 장에서 바로(내리칠 때까지 0.3초). 장 · 빠르기는 제가 정한 것(3차 불덩이 던지기와 같은 법 — S218)
	{ id = "sl_slam", key = "E", shot = 0.45, segs = { { clip = "slam", from = 5, fps = 20, ev = { [5] = function(g)
		gather(g, 6 / 20)
	end, [11] = slam } } } },
}

-- 불꽃 돌진(2차 이동기 — 2026-10-25 사용자 "샐래맨더도 불꽃돌진 일반이동기로 쿨타임달고 보스기 추가 … 액시온도 도약강타 일반 이동기로 바꾸고 앞으로 돌진하는스킬로 바꾸고 쿨타임달고 보스기 새로 만들어"): 피해는 없다(리븐 · 리퍼와 같게 — 마스터 5 · 다시 쓰기 5초 · 공중에서도).
--  아주 짧은 순간이동을 steps번(0.03초마다 · 잔상) · 바닥에 남는 불티 줄 · 끝에서 작은 불꽃. 거리(모두 합친 것)는 스킬 레벨마다(공방 combat.js의 MOVECAST → moveCast.dist)
local function fireRush(g)
	local mc = COMBAT.moveCast and COMBAT.moveCast.sl_rush
	local steps = if mc then mc.steps else 6
	local total = if mc then mc.dist[math.clamp(g.sk("sl_rush"), 1, #mc.dist)] else 90
	local tone = g.tone
	local from, to = g.blink(total, steps, 0.03) -- 몸은 여기서 한 번에(텔레포트 — 사이의 것에 맞지 않는다: 2026-12-27 S869) · 아래는 지나는 자리의 그림
	for i = 0, steps - 1 do
		g.after(i * 0.03, function()
			g.ghost(nil, from + (to - from) * i / steps)
			g.fx.shards(from + (to - from) * (i + 0.5) / steps, g.y - 2, 2, tone, flameWith({ speed = 12, up = 30, life = 0.35 }))
		end)
	end
	g.after(steps * 0.03, function()
		g.fx.pop(to + g.dir * 6, g.y - 8, tone, { r = 6, life = 0.16 })
		g.fx.shards(to, g.y - 8, 6, tone, flame)
	end)
end
-- 작열권(2차 보스기 — 2026-10-25 사용자 "샐래맨더도 불꽃돌진 일반이동기로 쿨타임달고 보스기 추가 … 액시온도 도약강타 일반 이동기로 바꾸고 앞으로 돌진하는스킬로 바꾸고 쿨타임달고 보스기 새로 만들어"): 주먹을 크게 내질러(punch 6장) 앞의 적에 박고(한 번) · 0.12초 뒤 그 자리에서 한 번 더.
--  2026-11-30 리마스터(사용자 "작열권,난타 합격"): 코드의 불주먹 · X자(十자) 불꽃 · 고리 · 별 섬광 → 맞는 자리에서 튀어나와 무는 용 머리 그림 하나(pfx_sl_headburst — 박혀 드는 불줄기 → 용 머리가 튀어나와 물고 번쩍 →
--   덩이로 부서진다 · 강화판은 큰 머리 pfx_sl_headburst2). 판정 · 몫 · 강화판의 범위(터지는 둘레 24 → 34)는 그대로. 공방 kits/salamander.js의 blast와 같다
local function blast(g)
	local enh = g.s.enh == true
	local x, y, dir, tone = g.fwd(if enh then 30 else 26), g.y - 9, g.dir, g.tone
	g.play(if enh then "pfx_sl_headburst2" else "pfx_sl_headburst", "play", x, y, dir, {})
	g.hit(0, if enh then 52 else 44, if enh then 34 else 28, 4, 4, { kb = 20, stop = 0.05 })
	g.after(0.12, function()
		g.fx.shards(x, y, if enh then 8 else 5, tone, flameWith({ speed = if enh then 160 else 120 }))
		g.hitAt(x, g.y, if enh then 34 else 24, if enh then 40 else 30, 6, { kb = 80, stop = 0.06 })
		g.shake(1, 0.1)
	end)
end
table.insert(skills, { id = "sl_blast", key = "S", shot = 0.6, segs = { { clip = "punch", fps = 22, ev = { [6] = blast } } } })
table.insert(skills, { id = "sl_rush", key = "V", air = true, shot = 0.3, segs = { -- 불꽃 돌진(이동기 — 위 fireRush)
	{ clip = "dash", loop = true, dur = 0.2, fps = 20, float = true, start = fireRush },
} })

local more = {
	buff("sl_tempo", "1"),
	-- 불덩이 던지기(2026-10-27 다시 — 사용자: "곡사로 던지는게아니라 메이플스토리에 플레임 위자드처럼 직사로 던지고 던지고 던지고 받고받고받고 …"):
	--  팔을 내뻗는 장(wave 10~13)을 세 번 — 장마다 불덩이 하나를 곧게(meteorOrb) → 셋이 차례로 손에 돌아오는 동안 자세를 거둔다(wave 14~17). 그 앞의 포물선 · 불바다는 뺐다
	{ id = "sl_meteor", key = "Q", shot = 0.7, segs = {
		{ clip = "wave", from = 10, to = 13, fps = 24, ev = { [12] = function(g)
			meteorOrb(g, 3)
		end } },
		{ clip = "wave", from = 10, to = 13, fps = 24, ev = { [12] = function(g)
			meteorOrb(g, 3)
		end } },
		{ clip = "wave", from = 10, to = 13, fps = 24, ev = { [12] = function(g)
			meteorOrb(g, 4) -- 셋째(마무리)가 조금 세다
		end } },
		{ clip = "wave", from = 14, to = 17, fps = 48 }, -- 자세를 곧 거둔다 — 불덩이는 그 뒤에 돌아와 손에 잡힌다. 후딜(셋째를 던진 뒤) 0.58 → 0.17초(2026-10-27 사용자 "3차 불덩이 날릴때 날리고 후 경직이 너무심해")
	} },
	{ id = "sl_barrage", key = "D", shot = 0.8, holdFor = 2, segs = {
		-- cut = 0.16: 잇기(연환)는 첫 발톱(누른 지 0.16초 — 아래 g.held < 0.16이면 치지 않는다) 뒤부터. 그 전: 가장 짧게 누르는 0.4초가 지나야 이어져 1타에서 끊기지 않았다
		--  (2026-12-04 사용자 "지금 살라 난타가 1타에서 캔슬이 안되는데?" · sim/caster.luau Caster.cutOpen) — 그때 끊으면 나머지 발톱 · 마무리는 나가지 않는다
		{ clip = "punch", from = 0, to = 12, loopFrom = 6, fps = 36, hold = true, max = 3, min = 0.4, cut = 0.16, every = { 0.08, function(g) -- 앞에 겹쳐 찍히는 용의 발톱 자국들(2026-11-30 — 그 전: 작은 고리 · 강화판 불주먹)
			if g.held < 0.16 then
				return false
			end
			local x, y, dir, tone = g.fwd(20 + g.rnd() * 18), g.y - 4 - g.rnd() * 15, g.dir, g.tone
			clawMark(g, x, y, dir, if g.s.enh then 1.4 else 1)
			if g.s.enh then
				g.fx.shards(x, y, 2, tone, flameWith({ dir = dir, spread = 0.6 }))
			end
			g.hit(0, 44, 26, 4, 2, {})
			return true -- 발톱이 나갔다: 용권이면 첫 발톱에서 불의 용(client/lune/cast.luau Cast:update — 2026-12-08 · 그 전: 마무리에서만)
		end } },
		{ clip = "punch", from = 11, fps = 18, ev = { [12] = function(g) -- 마무리: 용의 발톱 세 줄 + 불꽃 결정 가시(pfx_sl_claw · 강화판 pfx_sl_claw2 — 2026-11-30 · 그 전: 꽃 모양 불꽃 갈래 · 고리 · 별 섬광) — 그때의 열기만큼 세다(강화판은 열기 가득의 세기 · 더 넓게)
			local enh = g.s.enh == true
			local h, x, y = if enh then 100 else g.s.heat, g.fwd(if enh then 34 else 28), g.y - 9
			g.play(if enh then "pfx_sl_claw2" else "pfx_sl_claw", "play", x, y, g.dir, {})
			g.fx.shards(x, y, if enh then 10 else 6, g.tone, flameWith({ speed = 160 }))
			g.hit(0, if enh then 74 else 60, if enh then 54 else 44, 4, R(10 + h / 8), { kb = 160, stop = 0.08 }) -- 열기만큼: h / 5 → h / 8(2026-10-27 사용자 "살라 난타 조금 너프하자" — 열기 100이면 30 → 22.5)
			g.shake(1, 0.12)
		end } },
	} },
	buff("sl_warm", "2"),
	{ id = "sl_cross", key = "5", instant = true, shot = 0.3, cast = function(g)
		g.buff("sl_cross")
		g.fx.ring(g.x, g.y - 9, 4, 20, g.tone, { squash = 0.9, back = false })
		g.fx.shards(g.x, g.y - 9, 10, g.tone, flameWith({ speed = 90 }))
	end },
	{ id = "sl_tide", key = "W", air = true, shot = 0.62, segs = { { clip = "wave", from = 3, to = 8, fps = 18, float = true, ev = { [7] = function(g) -- 선딜 0.39 → 0.18 → 0.22초(2026-10-27 사용자 "샐래맨더 4차 화염해일 선딜 좀 줄이자" — 불을 모아 웅크린 3째 장부터 · 10-28 "공속이 너무 빨라졌어 … 지금은 너무빨라" → 초당 22 → 18장) -- 계단처럼 솟았다 꺼지는 불 세모들이 양쪽으로 달려간다
		-- 뛰는 중에도 쓴다 — 쓰는 동안 그 자리에 떠 있고 불길은 그 높이에서 나간다(2026-10-25 사용자 "점프해서 쓰면 그 점프한 위치에서 해일이 나가야지 다 떨어지고나서 나가면어떻게하라는거야" —
		--  처음엔 떨어지며 쓰고 불길은 발밑 땅을 따라 굴렀다)
		--  강화판(2026-11-04): 해일이 1.5배 높고(세모 다섯) · 지나는 자리마다 불기둥이 솟는다 · 맞는 크기 28 x 34 → 34 x 44
		--  큰 파도(위 TIDE — 맞는 상자는 파도 밑동에서 위 up · 아래 down: 날아가는 것의 y를 그 가운데에 놓고 밑동은 off만큼 아래에 그린다) · 강화판은 더 크고 멀리 · 지나는 자리마다 불기둥
		local tone, gy, enh = g.tone, g.y, g.s.enh == true
		local T = if enh then TIDE.enh else TIDE.base
		local off = (T.up - T.down) / 2
		g.shake(1, 0.1)
		g.fx.ring(g.x, gy, 4, 30, tone)
		local hit = {} -- 한 번 쓴 해일의 두 갈래가 같은 적을 두 번 맞히지 않는다(맞힌 적의 목록을 함께 쓴다 — 2026-12-04 S621: 큰 보스 몸에 붙어 쓰면 왼쪽 · 오른쪽 둘 다 맞아 한 번에 설계 %의 2배가 들었다 → 그것을 real 0.7로 덮어 두었던 것을 걷어냈다)
		for _, s in { -1, 1 } do
			g.shot({
				hitSet = hit,
				x = g.x + s * 10,
				y = gy - off,
				vx = s * T.speed,
				life = T.life,
				w = T.w,
				h = T.up + T.down,
				dmg = 10,
				ghost = true,
				dir = s,
				o = { lift = 140 },
				every = { 0.05, function(p)
					local by = p.y + off
					g.fx.shards(p.x, by - T.tri * 0.4, if enh then 3 else 2, tone, flameWith({ speed = 30, up = 70 }))
					if enh then
						p.n = (p.n or 0) + 1
						if p.n % 2 == 0 then
							pillar(g, p.x - s * 20, by, 16, T.pillar, { life = 0.45, seed = p.n })
						end
					end
				end },
				-- 2026-11-30(사용자 "화염해일도 마찬가지 색감, 불꽃형태만 들어가는거야"): 계단처럼 솟았다 꺼지는 세모 T.n개(높이 · 사이 · 밑변 · 앞으로 기운 끝 그대로)를
				--  하나하나 같은 자리 · 같은 높이의 불꽃 혀(검붉은 테 · 주홍 · 금빛 · 짝수는 흰 심 — 끝이 일렁인다)로 그린다 · 끝 0.12초에 잦아든다. 판정 · 범위는 그대로
				draw = function(ctx, p)
					local by, fade = p.y + off, min(1, (p.life - p.t) / 0.12)
					for i = T.n - 1, 0, -1 do
						local h, x = (T.tri - i * T.tri / (T.n + 1)) * (0.7 + 0.3 * sin(p.t * 22 + i)) * fade, p.x - s * i * T.gap
						tongue(ctx, x, by, T.hw * 2.1, h, tone, { ang = 90 - s * 10, sway = s * (2 + sin(p.t * 30 + i * 1.7) * 1.5), core = i % 2 == 0 })
					end
				end,
			})
		end
	end } }, { clip = "wave", from = 9, to = 17, fps = 32, float = true } } }, -- 해일을 보낸 뒤 자세를 거둔다 — 선딜 0.22초 · 후딜 0.39초 · 한 번 0.61초(10-27 0.45초 → 10-28 사용자 "공속이 너무 빨라졌어 원래 이전보다는 빨라야하는게 맞는데 지금은 너무빨라" — 처음 1.0초보다는 빠르게 · 공방 kits/salamander.js와 같다)
	{ id = "sl_king", key = "F", shot = 0.95, segs = { -- 누를 때마다 좌우 주먹: 첫 주먹 → 둘째 주먹 → 셋째에 용이 문다(위 fist · kingHead — 2026-11-30)
		{ clip = "punch", from = 0, to = 9, fps = 26, ev = { [6] = function(g)
			fist(g, 9)
		end } },
		{ clip = "punch", from = 10, fps = 24, needPress = true, ev = { [12] = function(g)
			fist(g, 9, true)
		end } },
		{ clip = "punch", from = 0, to = 9, fps = 22, needPress = true, ev = { [6] = function(g)
			-- 셋째: 주먹 끝에 느리게 무는 용 머리 하나(앞 KING.at3점 — 무는 때 KING.bite초에 판정 · 그 전: 큰 불주먹이 날아가고 0.16초 뒤 겹 고리 폭발)
			--  판정: 앞 70 · 둘레 62(강화판 76) — 앞 8 ~ 132점(2026-11-10 사용자 "살라 4차 보스기 가로 사거리 조금더 길어져야한다" 그대로 · 붙어 선 적도 맞는다)
			local x, y, gy, enh, dir = g.fwd(70), g.y - 9, g.y, g.s.enh == true, g.dir
			smear(g, g.fwd(10), y, dir, 14)
			kingHead(g, enh, 0, true)
			g.after(KING.bite, function()
				if enh then -- 강화판: 양옆 72까지 불기둥(터지는 둘레 62 → 76)
					for i = -3, 3 do
						pillar(g, x + i * 24, gy, 14 - abs(i), 52 - abs(i) * 8, { delay = 0.03 * abs(i), life = 0.5, seed = i })
					end
				end
				g.fx.shards(x, y, if enh then 10 else 6, g.tone, flameWith({ speed = 210 }))
				g.hitAt(x, gy, if enh then 76 else 62, if enh then 60 else 50, 16, { kb = 150, stop = 0.08 })
				g.shake(2, 0.14)
			end)
		end } },
	} },
	{ id = "sl_overheat", key = "3", instant = true, shot = 0.5, cast = function(g)
		g.buff("sl_overheat")
		g.shake(3, 0.25)
		g.fx.ring(g.x, g.y, 6, 44, g.tone)
		g.fx.aura(g.x, g.y, g.tone, { r = 22, h = 40 })
		g.fx.shards(g.x, g.y - 8, 20, g.tone, flameWith({ speed = 130, up = 100 }))
	end },
	{ id = "sl_wyrm", key = "B", air = true, shot = 0.9, segs = { { clip = "punch", fps = 16, ev = { [4] = pagong } } } }, -- 파공권(그 전 화룡 승천 — 위 pagong · 어둠은 pagong이 유리로 그린다)
	{ id = "sl_dragon", key = "G", air = true, shot = 0.75, segs = { -- 화산권(위 barrage — 제자리에서 주먹을 빠르게 되풀이하다(BARRAGE.slam - 0.2초) 내리친다(slam 7 → 11장 = 0.2초 — 두 주먹이 꽂히는 때))
		{ clip = "punch", from = 0, to = 12, loopFrom = 6, fps = 30, loop = true, dur = BARRAGE.slam - 0.2, fixed = true, start = barrage }, -- fixed = 공격 속도를 타지 않는다: 타격의 때(g.after)와 그림(pfx_sl_firebarrage)이 제 빠르기로 흐르므로 몸도 그 길이만큼 묶인다(공속이 높아도 내리꽂기 전에 다른 기술로 넘어가지 못한다 — 2026-11-30 제가 정한 것)
		{ clip = "slam", from = 7, fps = 20, fixed = true },
	} },
	{ id = "sl_ember", key = "T" }, -- 사출기: 켜고 끈다(판정은 아래 onHit)
	dash("sl_roll", "dash", 3, 430, 73),
	-- 각성기 천붕권(위 slFist · slOriginErupt — 2026-11-20): 주먹 셋(punch 3 → 7장 · 9 → 13장 · 3 → 7장 — 6 · 12 · 6장에 큰 주먹) → 넷째(slam 7장부터 — 11장에 큰 불 폭풍) · 떠 있는 채로
	{ id = "sl_origin", key = "L", air = true, shot = 2.4, segs = {
		{ clip = "punch", fps = SLO.fps, from = 3, to = 7, float = true, start = slOriginStart, ev = { [6] = slFist(0) } },
		{ clip = "punch", fps = SLO.fps, from = 9, to = 13, float = true, ev = { [12] = slFist(1) } },
		{ clip = "punch", fps = SLO.fps, from = 3, to = 7, float = true, ev = { [6] = slFist(2) } },
		{ clip = "slam", fps = 12, from = 7, float = true, ev = { [11] = slOriginErupt } },
	} },
}
for _, s in more do
	table.insert(skills, s)
end
for _, s in Common.commons do
	table.insert(skills, s)
end

-- 가득 찬 열기 — 불꽃 갓(2026-11-04 사용자 "열기 가득차서 불타오르는 이펙트상태 있잖아 좀더 멋지고 간략하게 수정하고 캐쉬 무기의 색깔에 영향받게해줘"):
--  머리 위로 불꽃 셋이 솟아 뒤(왼쪽)로 기울며 넘실댄다 — 1초에 fps장 · 네 장. 몸 뒤에 그려 머리 덩어리 · 뿔이 앞에 온다. 장마다 머리 자리(data/salaHeads.generated — 가면의 왼쪽 위 · 발밑에서)를 따라간다.
--  o 테 · m 가운데 · l 밝은 · c 심 = 색 넷(어두운 것부터): 캐시 무기를 장착했으면 그 재질의 네 색(dye.generated의 skins[].ramp) · 아니면 이 직업의 분홍.
--  그 전(같은 날): pixelfx로 만든 휘날리는 불(fxart의 sl_fullheat — 35 x 37 · 18장) — 크고 어수선했다. 공방 kits/salamander.js와 같다(모양 · 크기 · 빠르기는 제가 정한 것)
local HEADS = require(script.Parent.Parent.data["salaHeads.generated"])
local DYE = require(script.Parent.Parent.data["dye.generated"])
local CREST = { dx = -2, dy = -9, fps = 10, pink = { 0xc9281f, 0xf2561d, 0xffc23d, 0xfff3a6 }, frames = { -- (기본 = 불색 — 2026-11-30 분홍에서 바꿈 · 이름 pink는 그대로)
	{ ".o.........", ".mo....o...", ".mlo...mo..", "omlmo.oml.o", "mllmmomllom", "mlcllmlclml", "mlccllcccll", ".lcccccccl." },
	{ "......o....", ".o....mo...", ".mo...mlo..", "omlo.omll.o", "mlmmomllmom", "mlclmllclml", "mlccllcccll", ".lcccccccl." },
	{ "..o........", ".om.....o..", ".mlo...om..", "omll.omlo.o", "mllmomlmmom", "mlclmllclml", "mlccllcccll", ".lcccccccl." },
	{ "........o..", ".o.....om..", "omo...oml..", "mlmo.omllo.", "mllmomlmmom", "mlclmllclml", "mlccllcccll", ".lcccccccl." },
} }
local CREST_IDX = { o = 1, m = 2, l = 3, c = 4 }
local function crestRamp(g)
	local id = g.wskin
	if id then
		for _, q in DYE.skins do
			if q.id == id and q.ramp then
				return if q.who and q.who.salamander then q.who.salamander.ramp else q.ramp -- (이 직업만 다른 색 — 용암: 본디 불색과 같아 보이던 것 · 2026-12-29 S889)
			end
		end
	end
	return CREST.pink
end
-- 캐시 무기의 색을 따르는 것(2026-11-30 사용자 "캐시무기에따라 주먹 불색깔, 게이지 찼을때 머리위불꽃, 둘레띠, 용표시가 캐시무기에 따라 변동되게하자"):
--  주먹의 불(캐릭터 그림의 무기 점) · 머리 위 불꽃 갓 · 몸을 감는 띠 · 연환 칸(위 crestRamp)에 더해 띠 끝의 용 머리 — 게임은 그림을 화면에서 칠할 수 없어 캐시 무기마다 미리 칠한 그림 pfx_sl_minihead_<무기>를 쓴다
local function headOf(g): string
	local id = g.wskin
	if id then
		for _, q in DYE.skins do
			if q.id == id then
				return "pfx_sl_minihead_" .. string.sub(id, 7) -- (wskin_gold → gold)
			end
		end
	end
	return "pfx_sl_minihead"
end
-- 몸을 휘감는 불의 용(연환 — 2026-11-29 ~ 11-30 리마스터 · 공방 kits/salamander.js의 coil): 꼬리는 발밑 뒤쪽에서 시작해 몸을 감아 오르고, 다섯 단의 끝(머리)은 늘 가슴 높이의 「앞」.
--  rx · ry = 감는 둘레(옆 · 앞뒤) · h = 발밑에서 머리까지(얼굴 · 머리 위 칸을 가리지 않게 가슴까지) · turns = 감긴 바퀴 · n = 마디 수 · wob = 꿈틀거림(라디안).
--  단(steps — 열기 20마다)만큼 길어진다 · 몸 뒤로 도는 반은 drawBack · 앞의 반은 draw · 5단이면 끝에 작은 용 머리 그림(g.spriteOf — 턱을 딱딱 문다) · 그 전에는 앞 끝이 하얗게 탄다.
--  탈것 위 · 쓰러지는 동안은 없다. 1단계: 내 화면의 내 열기로만 그린다(남의 열기는 서버가 알리지 않는다)
local COIL = { rx = 11, ry = 3, h = 9, turns = 1.25, n = 36, wob = 0.18 }
local function coilAt(g, u: number): (number, number, number) -- u = 1(머리)이 보는 쪽 앞에 온다 · 셋째 = 앞(0 이상) · 뒤
	local k = ((g.hero and g.hero.scale) or 1) * SIZE
	local a = (if g.dir > 0 then 0 else math.pi) - (1 - u) * COIL.turns * 6.2832 + COIL.wob * sin(g.clock * 5 - u * 7)
	return g.x + cos(a) * COIL.rx * k, g.y - 3 - u * COIL.h * k + sin(a) * COIL.ry, sin(a)
end
local function coil(ctx, g, front: boolean)
	local n, pose = steps(g), g.pose
	if n <= 0 or g.riding or g.sitting == true or (pose and pose.clip == "death") then -- (g.sitting = 의자에 앉은 동안 — 2026-12-22 S839 사용자 "게이지직업들 의자앉을때 게이지안보이개해라")
		return
	end
	local r, top = crestRamp(g), R(COIL.n * n / 5)
	for i = 0, top do
		local x, y, depth = coilAt(g, i / COIL.n)
		if (depth >= 0) == front then
			local w = 1 + R(i / max(1, top)) -- 꼬리(발밑)는 가늘고 머리 쪽으로 굵다
			local px, py = R(x - w / 2), R(y - w / 2)
			ctx:style(if front then r[2] else r[1])
			ctx:rect(px, py, w, w)
			if w > 1 then
				ctx:style(if front then r[3] else r[2])
				ctx:rect(px, py, w - 1, 1)
			end
			if i % 6 == 3 and w > 1 then -- 등의 불꽃 가시
				ctx:style(if front then r[3] else r[2])
				ctx:rect(R(x), py - 2, 1, 2)
			end
		end
	end
	local hx, hy = coilAt(g, top / COIL.n)
	if n < 5 then -- 아직 머리가 없다: 앞 끝이 하얗게 탄다
		if front then
			ctx:style(r[4])
			ctx:rect(R(hx) - 1, R(hy) - 1, 2, 2)
		end
		return
	end
	if front and g.spriteOf then -- 5단: 머리(늘 앞에) — 보는 쪽으로 턱을 벌린다
		g.spriteOf(headOf(g), "play", floor(g.clock * 12) % 6, R(hx), R(hy) - 2, g.dir)
	end
end
-- 한 단 올랐다: 용의 앞 끝에서 불티가 튄다 · 5단이 되는 순간: 머리가 포효한다(흰 섬광 · 살짝 흔들림)
local function linkUp(g)
	local n = steps(g)
	local x, y = coilAt(g, n / 5)
	local r, dir = crestRamp(g), g.dir
	local tone = { d = r[1], n = r[2], l = r[3], w = r[4] }
	g.fx.shards(x, y, if n >= 5 then 12 else 4, tone, flameWith({ speed = if n >= 5 then 90 else 50, up = 70, life = 0.45 }))
	if n >= 5 then
		g.fx.add(0.18, function(ctx, k)
			poly(ctx, starPts(x + dir * 4, y - 2, 14 * (1 - k * 0.6), k), if k < 0.4 then tone.w else tone.l)
		end)
		g.shake(1, 0.1)
	end
end

local salamander = {
	size = SIZE, -- 그리는 크기(위 SIZE)
	tone = "fire", -- 2026-11-30 분홍 → 불색(사용자 "샐래맨더의 색을 전체적으로 불색으로바꿔")
	toggle = "sl_ember",
	icons = { c_hero = "moon", sl_ember = "star", sl_tempo = "haste", sl_warm = "up", sl_cross = "shield", sl_overheat = "flame" },
	init = function(g)
		g.s = { heat = 0, lastHit = -9, emberAt = -9, aura = 0, step = 0, fullOn = false, enh = false, enhAt = -9, links = 0 } -- links = 지난번의 연환 단(화면 — 오르는 순간을 안다)
	end,
	haste = function(g)
		return 1 + (if g.has("sl_tempo") then 0.25 else 0) + (if g.has("sl_warm") then 0.1 else 0)
	end,
	speed = function(g)
		return if hot(g) then 1.15 else 1
	end,
	heroTint = function(g) -- 강화판을 쓴 순간: 몸이 잠깐 하얗게 달아오른다
		return if g.clock - g.s.enhAt < 0.12 then { 0xffffff, 0.85 } else nil
	end,
	mult = function(g)
		return 1 + (if hot(g) then 0.15 else 0) + (if g.has("sl_overheat") then 0.3 else 0) + (if g.has("c_hero") then 0.05 else 0)
	end,
	hot = hot,
	enhStrike = dragonFist, -- 용권의 첫 타의 장(cast.luau가 그 판에 한 번 부른다)
	-- 잇는 순간(boot.luau doCut — 잔상은 그쪽이 남긴다): 손에서 불티 셋
	onCancel = function(g)
		g.fx.shards(g.fwd(8), g.y - 10, 3, g.tone, flameWith({ dir = g.dir, spread = 0.5, speed = 60, life = 0.3 }))
	end,
	-- 강화판을 쓸 수 있는가(열기를 배웠고 가득 · 폭주 — 화면의 미리 셈: 진짜는 서버 sim/kit.luau Kit.empower) — 사냥기 · 보스기의 퀵슬롯 칸이 빛난다(boot.luau → hud.luau · touch.luau)
	ready = function(g)
		return g.sk("sl_heat") > 0 and full(g)
	end,
	-- 강화판으로 쓴다(cast.luau의 start가 그 판의 첫 구간에서 부른다): 몸이 하얗게 번쩍 · 휘날리던 불이 걷혀 사방으로 흩어진다.
	--  내 화면의 열기는 서버가 알려 줄 때까지 비운다(용광로 심장이면 서버가 enhAfter를 알려 준다 · 폭주는 그대로 — boot.luau의 syncKit은 그사이 늦게 온 가득을 받지 않는다)
	empower = function(g)
		g.s.enhAt = g.clock
		if not g.has("sl_overheat") then
			g.s.heat = 0
		end
		g.fx.shards(g.x, g.y - 12, 14, g.tone, flameWith({ speed = 110, up = 90 }))
	end,
	onHit = function(g, m, dmg, o)
		if not dmg or dmg == 0 or o.proc then
			return
		end
		if g.sk("sl_heat") > 0 and not g.s.enh then -- (강화판의 타는 열기를 채우지 않는다 — 서버 sim/room.luau kitAfter의 opts.enh)
			g.s.heat = min(HEAT.max, g.s.heat + HEAT.gain * (if g.sk("sl_heat2") > 0 then 1.3 else 1)) -- (화면의 미리 셈 — 진짜는 서버 sim/kit.luau Kit.gainHeat: 한 판에 한 번)
			g.s.lastHit = g.clock
		end
		if hot(g) then
			g.call("flame", m) -- 달아오름: 불꽃이 한 번 더 터진다
		end
		if g.toggle and g.clock - g.s.emberAt > 0.25 then
			g.s.emberAt = g.clock
			for i = 0, if hot(g) and g.sk("sl_ember2") > 0 then 1 else 0 do
				g.call("ember", (m.aimX or m.x), m.y - m.h - 10, g.nearest(130, { from = (m.aimX or m.x), ["not"] = m }) or m, if i ~= 0 then -1 else 1)
			end
		end
	end,
	tick = function(g, dt)
		if g.has("sl_overheat") then
			g.s.heat = HEAT.max
		elseif g.authority and g.clock - g.s.lastHit > HEAT.cool then -- 식는 것은 서버가 셈한다(화면은 받은 값을 그린다)
			g.s.heat = max(0, g.s.heat - HEAT.decay * (if g.sk("sl_heat2") > 0 then 0.6 else 1) * dt)
		end
		-- 가득 찼다(사냥기 · 보스기가 강화판으로 나간다): 그 뒤로는 drawBack의 불꽃 갓(머리에서 확 튀던 불티는 아래 5단의 포효가 맡는다 — 2026-11-30)
		if full(g) and not g.s.fullOn and g.sk("sl_heat") > 0 then
			g.s.fullOn = true
		elseif not full(g) then
			g.s.fullOn = false
		end
		-- 연환의 단이 올랐다(화면만 — 위 linkUp): 열기를 배운 사람만 · 서버는 그리지 않는다
		local links = if g.sk("sl_heat") > 0 then steps(g) else 0
		if links > (g.s.links or 0) and not g.authority then
			linkUp(g)
		end
		g.s.links = links
		if g.has("sl_overheat") then -- 폭주: 몸 둘레에 계속 타오르는 불, 발자국마다 불
			g.s.aura += dt
			if g.s.aura > 0.06 then
				g.s.aura = 0
				g.fx.shards(g.x + (g.rnd() - 0.5) * 12, g.y - 2 - g.rnd() * 16, 1, g.tone, flameWith({ speed = 8, up = 50, life = 0.5 }))
			end
			if g.ground and abs(g.hero.vx) > 1 then
				g.s.step += dt
				if g.s.step > 0.12 then
					g.s.step = 0
					g.fx.spike(g.x - g.dir * 4, g.y, 6, 7 + g.rnd() * 5, g.tone, { life = 0.5 })
				end
			end
		end
	end,
	drawBack = function(ctx, g) -- 가득 찬 열기: 머리 위의 불꽃 갓(위 CREST) · 연환의 불의 용 — 몸 뒤로 도는 반(앞의 반은 draw) · 맞불: 몸을 두른 불꽃 고리
		local pose = g.pose
		local head = g.s.fullOn and pose and pose.clip ~= "death" and not g.riding and g.sitting ~= true and HEADS[pose.clip] and HEADS[pose.clip][(pose.f or 0) + 1] -- (쓰러지는 동안 · 탈것 위에서는 없다)
		if head then
			local F = CREST.frames[floor(g.clock * CREST.fps) % #CREST.frames + 1]
			local r, k, x0, y0, flip = crestRamp(g), ((g.hero and g.hero.scale) or 1) * SIZE, R(g.x), R(g.y), g.dir < 0 -- k = 몸의 크기(거신 — 몸처럼 발밑에서 커진다 · 이 직업은 0.9배로 그린다)
			local sz = math.max(1, R(k))
			for j, row in F do
				for i = 1, #row do
					local c = CREST_IDX[string.sub(row, i, i)]
					if c then
						local dx, dy = R((head[1] + CREST.dx + i - 1) * k), R((head[2] + CREST.dy + j - 1) * k) -- (먼저 반올림한다 — 줄여 그려도 왼쪽을 볼 때 점 그대로 뒤집힌다)
						ctx:style(r[c])
						ctx:rect(if flip then x0 - dx - sz else x0 + dx, y0 + dy, sz, sz)
					end
				end
			end
		end
		coil(ctx, g, false)
		if g.has("sl_cross") then
			for i = 0, 11 do
				local a = g.clock * 5 + i * 0.5236
				local x, y = g.x + cos(a) * 15, g.y - 9 + sin(a) * 12
				ctx:style(if i % 2 == 1 then g.tone.n else g.tone.l)
				ctx:rect(R(x) - 1, R(y) - 1, 2 + (if i % 3 == 0 then 1 else 0), 2)
			end
		end
	end,
	-- 연환의 불의 용(앞의 반) + 머리 위의 연환 칸 다섯(3점씩 · 사이 1점 — 열기 20마다 한 칸): 다섯 칸이 차면 하얗게 깜빡인다(사냥기 · 보스기가 강화판으로 나간다). 열기를 배운 내 캐릭터에만 보인다
	--  2026-11-30 리마스터(공방 kits/salamander.js의 draw): 그 전의 열기 막대(18점 · 달아오름 눈금)를 칸 다섯으로 · 색은 캐시 무기를 따른다(crestRamp — 없으면 불색).
	--  달아오름(1단계에 남아 있는 규칙)은 찬 칸이 밝은 색으로 깜빡여 보인다(그 전: 막대가 깜빡 + 눈금 · 제가 정한 것)
	--  자리 = 머리 위(2026-11-25 사용자 "리퍼 사신화나, 살라맨더 게이지들 머리 위로 올리자 무니처럼" — Common.GAUGE_UP)
	draw = function(ctx, g)
		coil(ctx, g, true)
		if g.sk("sl_heat") <= 0 or g.riding or g.sitting == true then -- (탈것을 탄 동안은 그리지 않는다 — 2026-11-30 사용자 "머리위에 게이지 있는직업들 라이딩타면 왜 게이지만 그대로있냐": 몸은 안장 위로 올라가 작아지는데 게이지만 서 있을 때의 자리에 남았다)
			return
		end
		local x, y, n = R(g.x) - 9, R(g.y) - Common.GAUGE_UP, steps(g)
		local blink, cr, warm = floor(g.clock * 10) % 2 == 1, crestRamp(g), hot(g)
		ctx:style(0x12161c)
		ctx:rect(x - 1, y - 1, 21, 4)
		for i = 0, 4 do
			ctx:style(if i >= n then 0x393e46 elseif n >= 5 then (if blink then 0xffffff else cr[3]) elseif warm and blink then cr[3] else cr[2])
			ctx:rect(x + i * 4, y, 3, 2)
		end
	end,
	-- 서버가 정해 화면에 알리는 것(g.call)
	calls = {
		-- 불티 하나: (x, y)에서 t에게. 옮겨붙는 것은 옮겨붙는 불티를 배웠을 때
		ember = function(g, x, y, t, side)
			ember(g, x, y, t, g.sk("sl_ember3") > 0, side)
		end,
		flame = function(g, m)
			g.fx.shards((m.aimX or m.x), m.y - m.h - 8, 3, g.tone, flame)
			g.hurt(m, 1, { proc = true, quiet = true })
		end,
	},
	-- 지금의 서버(1차 — sim/kit.luau)가 알리는 따로 나가는 타. o = { sx, sy(날아오는 자리) · land(닿은 순간에 부를 것) }
	procs = {
		-- o.i = 몇째 불티(겹불티의 둘째는 반대로 휜다) · o.hop = 앞의 불티가 맞힌 뒤 옮겨붙은 것(조금 늦게 떠난다)
		ember = function(g, m, o)
			local function go()
				ember(g, o.sx, o.sy, m, false, if o.i == 1 then -1 else 1, o)
			end
			if o.hop then
				g.after(0.3, go)
			else
				go()
			end
		end,
		flame = function(g, m, o)
			g.fx.shards((m.aimX or m.x), m.y - m.h - 8, 3, g.tone, flame)
			o.land()
		end,
	},
	skills = skills,
}

return salamander
