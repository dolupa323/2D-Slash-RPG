-- 리틀 무니 — 대검 · 달 수정. 공격이 느리고 한 대 한 대가 무겁다(누르고 있는 기술 · 빠른 연타는 쓰지 않는다 — 사용자 지시 2026-10-05).
--   핵심 장치(2026-11-23 사용자 "무니 소생 삭제하고 직업 개념을 수정을 셀프로 설치해서 만약에 가호모드이면 내가쓰는 스킬이 수정에서 똑같이 나가는거지 검모드이면 그 수정에서 공격스킬이 똑같이 나가고 , 각성기, 전체기는 예외이고"):
--    달 수정(mn_crystal): 내가 발밑에 세우는 수정 하나(서버 sim/room.luau Room:addCrystal — 60초 · 다시 쓰면 옮긴다). 수정 가까이에서 쓴 스킬이 수정의 자리에서도 한 번 더 나간다 —
--    아래 echo가 수정을 내주면 서버(sim/caster.luau Caster:runKit) · 화면(client/lune/cast.luau)이 그 스킬의 일을 수정의 자리를 기준으로 한 번 더 돌린다(그동안 g.echo = 그 자리).
--    나가는 스킬 = 공방 design/combat.js KIT1.mooni.crystal의 sword(「검」의 공격) · grace(「가호」의 공격 · 치유 · 만월의 기도).
--   (그 전의 「수정 공명」 — 대검이 맞으면 수정이 맺히고 곁에서 쓴 기술이 또 나간다 — 은 2026-11-20에 없앴다. 그 갈래의 코드(reson · 옛 crystals)는 돌지 않는다)
--  공방 시험 탭의 dino-workshop/js/lune/kits/mooni.js를 줄마다 옮긴 것. 시험판은 4차까지 다 배운 모습이라 스킬 레벨로 갈리는 곳에만 g.sk(스킬)을 덧붙였다(설계 jobs.js의 글대로):
--   수정 둘까지(1차) → 넷까지(수정 군락)
--   수정 조각: 1.5초에 한 번 · 수정마다 하나(1차) → 둘씩(쌍조각) → 꿰뚫고 지나간다(꿰뚫는 조각) → 검 모양으로 커지고 1초에 한 번(수정 검)
--   달빛 칼날(3차 패시브): 다섯 번째 타마다 한 번 더 번진다 · 수호령 하나 → 둘(수호령 각성 — 시험판에는 하나만 있다. 둘째는 아직 없다)
--  Aseprite로 그린 수정(성역 · 방벽 · 감옥 · 수호령)은 점 자료(data/fxart.generated.luau)를 그림판에 그대로 찍는다 — g.art.mn_cr(앞) · g.art.mn_crb(뒤).
--  옮기며 바뀐 것: end → finish · until → till · 캔버스의 옮기고 뒤집어 그리기(translate · scale · drawImage) → ctx:blit · 오려 그리기(clip) → Fx.polyIn.
local Fx = require(script.Parent.Parent.fx)
local Common = require(script.Parent.common)
local Origin = require(script.Parent.origin) -- 각성기의 뼈대(2026-11-14)
local crescentPts, starPts, poly, line, disc, drawCrystal, polyIn = Fx.crescentPts, Fx.starPts, Fx.poly, Fx.line, Fx.disc, Fx.drawCrystal, Fx.polyIn
local dash, buff, distSeg = Common.dash, Common.buff, Common.distSeg
local floor, sin, cos, min, max, abs, sqrt, atan2, PI = math.floor, math.sin, math.cos, math.min, math.max, math.abs, math.sqrt, math.atan2, math.pi
local SIDES = { -1, 1 } -- 왼쪽 · 오른쪽(공명 폭발의 수정 가시)
-- ===== 무니의 두 얼굴(2026-11-20 — 사용자: "좋다 무니 이렇게 픽스하고" · 공방 js/lune/kits/mooni.js · design/jobs.js의 faces) =====
--  「검」(대검 딜러)과 「가호」(힐러)는 따로 논다(바꿀 수만 있다). 「가호」의 얼굴은 따로 된 이름표(<이름표>_g — 아래 스킬 목록의 끝) · 몸의 동작은 모두 기도하는 동작(heal).
--  「검」의 정체성 = 달의 위상: 대검 기술(사냥기 · 보스기)이 맞을 때마다 달이 한 칸(서버 sim/kit.luau Kit.phaseHit — 화면에는 g.s.orbs) → 세 번째 대검 기술 = 월광 일격(g.s.enh — 서버가 그 판의 세기를 올린다 · 여기서는 달이 떨어지는 그림).
--  땅의 수정(수정 공명 — 곁에서 쓴 기술이 한 번 더)은 없앴다: 아래의 crystals(g)는 늘 비어 있다 — 그 갈래의 코드는 돌지 않는다. (g.s.cr = 2026-11-23부터 내가 세운 달 수정 — 아래 moonCrystal)
local PHASE = require(script.Parent.Parent.data["combat.generated"]).kit.mooni.core
-- 달무리(「가호」의 정체성 — 2026-11-21 사용자 "달무리 컨셉 확정하고 적용하고" · 서버 sim/kit.luau Kit.haloHit · haloSpend — 화면에는 g.s.halo): 머리 위의 작은 마름모 셋
--  (빈 칸 = 어두운 테 · 찬 칸 = 밝은 빛 · 가득 차면 숨 쉬듯 커졌다 작아진다) — 「가호」에서만 보인다. 가득 차면 달빛 치유 · 달빛 고취의 칸이 빛난다(아래 haloReady · glowOf)
local COMBAT_DATA = require(script.Parent.Parent.data["combat.generated"])
local HALO = COMBAT_DATA.kit.mooni.halo
local COMBAT_ECHO = COMBAT_DATA.kit.mooni.crystal -- 달 수정(2026-11-23 — 공방 design/combat.js KIT1.mooni.crystal: echo · reach · up · sword · grace)
-- 2026-11-23 버블(사용자 "로아 바드 처럼 … 게이지를 쌓아서 버블이 생성이 되고 … 많이 소모할수록 성능이 좋게"): g.s.halo = 게이지의 점수(서버 sim/kit.luau — 0 ~ need x cell).
--  머리 위에 버블 셋(빈 것 = 어두운 테 · 찬 것 = 밝은 구슬 + 흰 반짝임 · 셋이 다 차면 흰 구슬이 숨 쉬듯 오르내린다) + 그 아래 가는 게이지 줄(다음 버블까지 찬 만큼). 「가호」에서 게이지가 0보다 클 때만 보인다
local function haloCount(g): number
	return if HALO then min(HALO.need, floor((g.s.halo or 0) / HALO.cell)) else 0
end
local function drawHalo(ctx, g)
	local p = g.s.halo or 0
	if p <= 0 or g.toggle or not HALO or g.riding or g.sitting == true then -- (g.sitting = 의자에 앉은 동안 — 2026-12-22 S839 사용자 "게이지직업들 의자앉을때 게이지안보이개해라") -- (탈것을 탄 동안은 그리지 않는다 — 2026-11-30 · 리퍼 · 살라맨더의 게이지와 같다)
		return
	end
	local n = haloCount(g)
	local tone, full = g.tone, n >= HALO.need
	local by = floor(g.y - 42 + (if full then sin(g.clock * 6) else 0) + 0.5)
	local cx = floor(g.x + 0.5)
	for i = 0, HALO.need - 1 do
		local px, py = cx + (i - 1) * 10, by - (if i == 1 then 2 else 0)
		disc(ctx, px, py, 4, 0x12161c)
		if i < n then
			disc(ctx, px, py, 3, if full then tone.w else tone.l)
			ctx:style(tone.w)
			ctx:rect(px - 1, py - 2, 1, 2)
		else
			disc(ctx, px, py, 3, 0x3b4250)
			disc(ctx, px, py, 2, 0x12161c)
		end
	end
	if not full then -- 다음 버블까지의 게이지(가는 줄 — 폭 25점)
		local part = (p - n * HALO.cell) / HALO.cell
		ctx:style(0x12161c)
		ctx:rect(cx - 13, by + 6, 27, 3)
		ctx:style(0x3b4250)
		ctx:rect(cx - 12, by + 7, 25, 1)
		ctx:style(tone.l)
		ctx:rect(cx - 12, by + 7, floor(25 * part + 0.5), 1)
	end
end
local function praySeg(at, fps: number?) -- 기도하는 동작(18장 가운데 4장부터 — 10장에 빛이 나간다)
	return { clip = "heal", from = 4, fps = fps or 22.4, moveOut = true, ev = { [10] = at } } -- 20 → 22.4(2026-12-22 S834 — 「가호」의 기도 동작도 같이 빠르게: 0.7초 → 0.63초) · moveOut = 빛이 나간 뒤에는 움직여 끊는다
end
-- 월광 일격의 그림(한 판에 한 번): 처음 맞은 적(없으면 앞의 가까운 적)의 자리에 큰 초승달이 떨어져 박힌다 · 한 박자 멈춤
local function moon(g, list)
	if not g.s.enh or g.s.moonDone then
		return
	end
	local m = (list and list[1]) or g.nearest(170, { front = true })
	if not m then
		return
	end
	g.s.moonDone = true
	g.play("ms_moon", "play", (m.aimX or m.x), m.y, g.dir, {})
	g.stop(0.12)
	g.shake(1, 0.12)
end
-- 달의 위상의 찬 칸: 몸 둘레를 도는 수정(하나 · 둘) — 「검」에서만 보인다
local function drawOrbs(ctx, g, front: boolean)
	local n = g.s.orbs or 0
	if n <= 0 or not g.toggle or g.riding or g.sitting == true then -- (탈것을 탄 동안은 그리지 않는다 — 2026-11-30)
		return
	end
	local tone = g.tone
	for i = 0, n - 1 do
		local a = g.clock * 1.7 + (i * 6.2832) / n
		local sn = sin(a)
		if (sn > 0) == front then
			local px, py = floor(g.x + cos(a) * 16 + 0.5), floor(g.y - 13 + sn * 5 + 0.5)
			poly(ctx, { { px, py - 7 }, { px + 5, py }, { px, py + 7 }, { px - 5, py } }, 0x12161c)
			poly(ctx, { { px, py - 5 }, { px + 3, py }, { px, py + 5 }, { px - 3, py } }, if front then tone.l else tone.n)
			ctx:style(tone.w)
			ctx:rect(px - 1, py - 3, 1, 4)
		end
	end
end
local function R(v: number): number
	return floor(v + 0.5)
end

local NONE = table.freeze({})
local function crystals(_g) -- (옛 수정 공명의 수정 — 늘 비어 있다. 아래 reson · 파도의 둘째 물결 · 꺾이는 빛줄기는 돌지 않는다)
	return NONE
end
-- ===== 달 수정(2026-11-23) =====
local ECHO = COMBAT_ECHO
local ECHO_SWORD, ECHO_GRACE = {}, {}
for _, id in if ECHO then ECHO.sword else {} do
	ECHO_SWORD[id] = true
end
for _, id in if ECHO then ECHO.grace else {} do
	ECHO_GRACE[id] = true
end
-- 서 있는 내 달 수정(하나 — 없으면 nil). 서버에서는 방의 수정(sim/caster.luau의 bridge가 g.s.cr로 내준다) · 화면에서는 아래 addCrystal이 세운 것
local function moonCrystal(g)
	for _, c in g.s.cr do
		if not c.dead and c.t < c.life then
			return c
		end
	end
	return nil
end
-- 이 스킬이 달 수정에서도 나가는가: 수정이 서 있고 · 내가 가까이 있고 · 나가는 스킬일 때 그 수정({ x, y })을 내준다(「가호」의 얼굴 = <이름표>_g)
local function echo(g, id: string)
	if not ECHO or g.echo then
		return nil
	end
	local base, grace = id, false
	if string.sub(id, -2) == "_g" then
		base, grace = string.sub(id, 1, -3), true
	end
	if not (if grace then ECHO_GRACE else ECHO_SWORD)[base] then
		return nil
	end
	local c = moonCrystal(g)
	if not c or abs(c.x - g.x) > ECHO.reach or abs(c.y - g.y) > ECHO.up then
		return nil
	end
	c.flash = g.clock -- (화면: 스킬이 나가는 순간 수정이 번쩍인다)
	return c
end
-- 달 수정을 세운다(화면 — 서버가 알려 온 자리에. 하나만: 앞의 것은 사라진다). life = 남은 시간(초)
--  그림: Aseprite로 그린 수정 무리(가운데 기둥 · 키 29점 + 양옆의 작은 것 둘)가 솟는다 · 머리 위에서 도는 빛 조각 둘 · 스킬이 나갈 때 흰 별이 번쩍 · 끝나기 3초 전부터 깜빡인다
local crystalArt -- (아래의 crystal — 그림판의 수정 한 개)
local function addCrystal(g, x: number, y: number, life: number?)
	for _, c in g.s.cr do
		c.dead = true
	end
	local tone = g.tone
	-- top = 맨 위 그림판(2026-12-07 S665 사용자 "무니 수정이 제일 먼저보여야해 지금 다른요소에 가려져서 안보이는경우가있어" — 전에는 back = 캐릭터 · 졸개 · 주민 · 이펙트 뒤)
	local c = g.shot({ x = x, y = y, life = life or 60, summon = "mn_crystal", top = true, flash = -9, draw = function(ctx, p)
		local left = p.life - p.t
		if left < 3 and floor(p.t * 8) % 2 == 1 then
			return
		end
		local grow = min(1, p.t * 6) * min(1, left * 4)
		crystalArt(ctx, g.art.mn_cr, "small", p.x - 8, p.y + 1, { flip = true, grow = grow * 0.75 })
		crystalArt(ctx, g.art.mn_cr, "tall", p.x, p.y + 1, { grow = grow * 0.72 })
		crystalArt(ctx, g.art.mn_cr, "small", p.x + 8, p.y + 1, { grow = grow })
		if grow < 1 then
			return
		end
		for i = 0, 1 do
			local a = p.t * 2.2 + i * 3.1416
			local px, py = R(p.x + cos(a) * 9), R(p.y - 35 + sin(a) * 2)
			poly(ctx, { { px, py - 3 }, { px + 2, py }, { px, py + 3 }, { px - 2, py } }, if sin(a) > 0 then tone.w else tone.l)
		end
		local f = g.clock - p.flash
		if f >= 0 and f < 0.16 then
			poly(ctx, starPts(p.x, p.y - 16, 15 * (1 - f / 0.16 * 0.5), f * 9), tone.w)
		end
	end })
	g.s.cr = { c }
	g.fx.hex(x, y - 4, 2, 20, tone, { squash = 0.5 })
	return c
end
-- 공명: 가까운 수정마다
local function reson(g, fn, range: number?)
	for _, c in crystals(g) do
		if abs(c.x - g.x) < (range or 140) and abs(c.y - g.y) < 50 then
			fn(c)
		end
	end
end

-- 수정 조각 하나(사출기 — 1차에 배우고 2~4차 패시브가 강화한다): (x, y)에서 t에게 곧게 날아간다. 꿰뚫는 조각부터는 지나가며 길 위의 적을 모두 치고, 수정 검부터는 검 모양으로 크다.
--  o.land = 처음 닿은 순간에 부를 것
local function shard(g, x: number, y: number, t, o)
	if not t or t.dead >= 0 then
		return
	end
	local tone = g.tone
	local a = atan2(t.y - t.h - 8 - y, (t.aimX or t.x) - x)
	local c, s = cos(a), sin(a)
	local sword, pierce = g.sk("mn_shard4") > 0, g.sk("mn_shard3") > 0
	g.shot({
		x = x,
		y = y,
		vx = c * 280,
		vy = s * 280,
		life = 0.6,
		w = 10,
		h = 10,
		dmg = 4,
		ghost = true,
		o = { proc = true },
		draw = function(ctx, p)
			if sword then
				poly(ctx, { { p.x + c * 9, p.y + s * 9 }, { p.x - s * 2.5, p.y + c * 2.5 }, { p.x - c * 7, p.y - s * 7 }, { p.x + s * 2.5, p.y - c * 2.5 } }, tone.l)
				line(ctx, p.x - c * 5, p.y - s * 5, p.x + c * 6, p.y + s * 6, tone.w)
			else -- 수정에서 떨어져 나와 곧게 날아가는 작은 마름모
				poly(ctx, { { p.x + c * 5, p.y + s * 5 }, { p.x - s * 2, p.y + c * 2 }, { p.x - c * 4, p.y - s * 4 }, { p.x + s * 2, p.y - c * 2 } }, tone.l)
				ctx:style(tone.w)
				ctx:rect(R(p.x), R(p.y), 1, 1)
			end
		end,
		onHit = function(p, m)
			g.fx.pop((m.aimX or m.x), m.y - m.h - 8, tone, { r = 4 })
			if o and o.land then
				o.land()
				o.land = nil
			end
			if not pierce then
				p.dead = true
			end
		end,
	})
end
-- 대검이 맞았다: 수정마다(없으면 대검에서) 조각을 보낸다
local function shards(g, from)
	local src = {}
	for _, c in crystals(g) do
		src[#src + 1] = { c.x, c.y - 12 }
	end
	if #src == 0 then
		src[1] = { g.x, g.y - 14 }
	end
	local n = if g.sk("mn_shard2") > 0 then 2 else 1
	for i, q in src do
		for j = 0, n - 1 do
			g.after((i - 1) * 0.06 + j * 0.09, function()
				local t = g.nearest(190, { from = q[1] }) or from
				if not t or t.dead >= 0 then
					return
				end
				g.call("shard", q[1], q[2], t)
			end)
		end
	end
end

-- y = 파도가 구르는 높이(없으면 무니의 높이 — 첫 파도). 수정을 지날 때 이는 둘째 파도는 그 수정의 높이에서 — 같은 층(높이 차 WAVE_FLOOR 안)의 수정만 지난 것으로 친다
--  (2026-11-03 제보 「파도 스킬이 점프하면서 쓰면 위 아래 y좌표를 따라오면서 여러개 나오듯이 보이는 버그」: 전에는 둘째 파도를 그때의 무니 높이(g.y)에서 일으켜, 첫 파도가 구르는 동안
--   무니가 뛰면 공중 여러 높이에 파도가 생겼다 · 다른 층의 수정도 가로만 맞으면 지난 것으로 쳤다) · 공방 kits/mooni.js와 같다
local WAVE_FLOOR = 20
-- 달빛 파도의 새 그림(2026-11-19 무니 리마스터 「이펙트 개선」 — tools/build_lune_mooni_fx2.mjs → assetpack/lune/fx/mooni_wave.png: 일어서는 물마루 → 말려 드는 마루 → 부서지는 물보라 · pixelfx water/wave-crash를 무니의 색으로). 장마다 [x, y, w, h, 기준 x, 기준 y] — 기준 = 물마루의 밑 가운데
local WAVE = { rise = { 0, 0, 49, 40, 38, 37 }, curl1 = { 50, 0, 70, 49, 52, 50 }, curl2 = { 121, 0, 60, 49, 46, 50 }, crash1 = { 182, 0, 65, 49, 49, 50 }, crash2 = { 248, 0, 59, 60, 36, 61 }, crash3 = { 308, 0, 56, 65, 23, 66 } } -- 2026-11-23 새 그림(달빛 초승달 물결 — 공방 tools/build_lune_mooni_wave3.py가 찍는 수)
local function blitW(ctx, img, f, x: number, y: number, flip: boolean, alpha: number?)
	if img then
		ctx:blit(img, f[1], f[2], f[3], f[4], R(x), R(y), -f[5], -f[6], flip, 1, alpha or 1)
	end
end
local function wave(g, x: number, dir: number, first: boolean, y: number?) -- 달빛 파도: 바닥을 따라 굴러가는 물결 — 수정을 지나면 한 번 더 인다
	local tone = g.tone
	g.shot({
		x = x,
		y = y or g.y,
		vx = dir * 170,
		life = 0.9,
		w = if first then 36 else 18, -- (뒤의 작은 파도는 전과 같은 18 — 22로 넓혔더니 앞에 붙은 보스가 뒤 파도까지 맞아 보스 한 마리의 피해가 44% 올랐다 · 2026-12-12 S733)
		up = if first then 48 else 37, -- 맞는 자리 = 그림의 크기(2026-12-12 S732 — 플레이어 제보 「달빛 파도의 판정이 이펙트보다 작다」: 그림은 땅에서 49점까지 서고 앞으로 18점 나오는데 h = 40이 땅을 가운데로 위 20 · 땅 밑 20으로 갈려 위쪽 절반이 빗나갔다)
		down = 20, -- (아래는 전과 같다)
		dmg = if first then 7 else 4,
		ghost = true,
		o = { lift = 90 },
		passed = {},
		update = function(p)
			for _, c in crystals(g) do
				if not p.passed[c] and abs(c.x - p.x) < 8 and abs(c.y - p.y) <= WAVE_FLOOR then
					p.passed[c] = true
					g.fx.hex(c.x, c.y - 6, 3, 14, tone, { squash = 1, back = false })
					if first then
						wave(g, c.x + dir * 6, dir, false, c.y)
					end
				end
			end
		end,
		-- 그림: 첫 파도 = 일어서고(rise) → 말려 들며 구르고(curl 둘을 번갈아) → 끝에서 부서진다(crash1 · 사라진 자리에 crash2 → crash3) · 둘째 파도 = 낮은 물마루(rise)가 구르다 부서진다
		finish = function(p)
			if first then
				local fx0, fy0 = p.x + dir * 6, p.y
				g.fx.add(0.26, function(ctx, k)
					blitW(ctx, g.art.mn_wave, if k < 0.5 then WAVE.crash2 else WAVE.crash3, fx0, fy0, dir < 0, if k < 0.6 then 1 else 1 - (k - 0.6) / 0.4)
				end)
			end
		end,
		draw = function(ctx, p)
			if g.art.mn_wave then
				local u = p.t / p.life
				local f = if first then (if u < 0.1 then WAVE.rise elseif u > 0.88 then WAVE.crash1 elseif floor(p.t / 0.09) % 2 == 1 then WAVE.curl2 else WAVE.curl1) elseif u > 0.82 then WAVE.crash1 else WAVE.rise
				blitW(ctx, g.art.mn_wave, f, p.x, p.y, dir < 0)
				return
			end
			for i = 0, 2 do
				poly(ctx, crescentPts(p.x - dir * i * 8, p.y, (if first then 12 else 8) - i * 2, 4, 15, 165, dir, 6), if i ~= 0 then tone.n else tone.l)
			end
		end,
	})
end

local function ray(g) -- 월광선: 한 번 내지르면 굵은 빛줄기가 뻗어 수정에서 꺾인다 — 마디를 지나는 적을 세 번 태운다
	local dir, pts, used, cs = g.dir, { { g.fwd(16), g.y - 11 } }, {}, crystals(g)
	local function pick(from, test)
		local best = nil
		for _, k in cs do
			if not used[k] and test(k) and (not best or abs(k.x - from) < abs(best.x - from)) then
				best = k
			end
		end
		return best
	end
	local c = pick(g.x, function(k)
		return (k.x - g.x) * dir > 10 and (k.x - g.x) * dir < 170 and abs(k.y - g.y) < 40
	end)
	while c and #pts < 5 do
		used[c] = true
		pts[#pts + 1] = { c.x, c.y - 10 }
		local from = c
		c = pick(from.x, function(k)
			return sqrt((k.x - from.x) ^ 2 + (k.y - from.y) ^ 2) < 150
		end)
	end
	local last = pts[#pts]
	pts[#pts + 1] = { last[1] + dir * (if #pts == 1 then 180 else 90), last[2] }
	if g.echo then
		g.s.ray2, g.s.ray2At = pts, g.clock -- (달 수정에서 나간 줄기 — 2026-11-23)
	else
		g.s.ray, g.s.rayAt = pts, g.clock
	end
	for _, t in { 0, 0.12, 0.24 } do
		g.after(t, function()
			for _, m in g.mobs() do
				for i = 1, #pts - 1 do
					if distSeg((m.aimX or m.x), m.y - m.h - 8, pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]) < (if m.boss then 20 else 13) then
						g.hurt(m, 6, if t ~= 0 then {} else { stop = 0.05 })
						break
					end
				end
			end
		end)
	end
	for i = 2, #pts - 1 do
		g.fx.hex(pts[i][1], pts[i][2], 3, 20, g.tone, { squash = 1, back = false })
	end
	for i = 1, #pts - 1 do
		g.fx.shards((pts[i][1] + pts[i + 1][1]) / 2, (pts[i][2] + pts[i + 1][2]) / 2, 5, g.tone, { kind = "bar", speed = 80, up = 20, life = 0.35 })
	end
end
local RAY_LIFE = 0.5
local function drawRay(ctx, g, second: boolean?) -- 굵은 빛줄기: 바깥 번짐 · 네온 · 밝은 속 · 흰 심 네 겹. 태울 때마다(세 번) 부풀고, 끝은 뾰족하며, 칼끝과 마디에서 섬광이 돈다. 가늘어지면 바로 꺼진다
	local p = if second then g.s.ray2 else g.s.ray
	if not p then
		return
	end
	local k = (g.clock - (if second then g.s.ray2At else g.s.rayAt)) / RAY_LIFE
	if k < 0 or k >= 1 then
		return
	end
	local tone, el = g.tone, k * RAY_LIFE
	local pulse = if el < 0.3 then max(0, 1 - (el % 0.12) / 0.08) else 0
	local th = if k < 0.06 then 17 * (k / 0.06) elseif k < 0.62 then 13 + 5 * pulse else 13 * (1 - (k - 0.62) / 0.38)
	if th < 3 then
		return
	end
	local function seg(a, b, w, c)
		local dx, dy = b[1] - a[1], b[2] - a[2]
		local l = sqrt(dx * dx + dy * dy)
		if l == 0 then
			l = 1
		end
		local nx, ny = ((-dy / l) * w) / 2, ((dx / l) * w) / 2
		poly(ctx, { { a[1] + nx, a[2] + ny }, { b[1] + nx, b[2] + ny }, { b[1] - nx, b[2] - ny }, { a[1] - nx, a[2] - ny } }, c)
	end
	for _, layer in { { th + 8, tone.n, 0.3 }, { th, tone.n, 1 }, { th * 0.62, tone.l, 1 }, { th * 0.3, tone.w, 1 } } do
		local w, c = layer[1], layer[2]
		ctx:alpha(layer[3])
		for i = 1, #p - 1 do
			local a, b = p[i], p[i + 1]
			if i + 2 <= #p then
				seg(a, b, w, c)
				continue
			end
			-- 끝은 뾰족하게
			local dx, dy = b[1] - a[1], b[2] - a[2]
			local l = sqrt(dx * dx + dy * dy)
			if l == 0 then
				l = 1
			end
			local m = { b[1] - (dx / l) * 28, b[2] - (dy / l) * 28 }
			local nx, ny = ((-dy / l) * w) / 2, ((dx / l) * w) / 2
			seg(a, m, w, c)
			poly(ctx, { { m[1] + nx, m[2] + ny }, b, { m[1] - nx, m[2] - ny } }, c)
		end
		for i = 2, #p - 1 do -- 꺾이는 마디는 둥글게 잇는다
			disc(ctx, p[i][1], p[i][2], max(1, R(w * 0.5)), c)
		end
	end
	ctx:alpha(1)
	for i = 1, #p - 1 do -- 칼끝과 마디의 섬광
		poly(ctx, starPts(p[i][1], p[i][2], th * (if i > 1 then 1.15 else 0.95), g.clock * 9 + (i - 1)), tone.w)
	end
end

-- 만월 베기: 화면 끝까지 뻗는 아주 굵은 빛줄기 — 가장자리가 일렁이고, 밝은 마디가 줄기를 타고 달리며, 끝은 뾰족하다. 가늘어지면 바로 꺼진다
local function moonLaser(g)
	local dir, tone, x0, y, LEN = g.dir, g.tone, g.fwd(14), g.y - 13, 300
	g.fx.add(0.5, function(ctx, k)
		local th = if k < 0.08 then 30 * (k / 0.08) elseif k < 0.5 then 30 - 6 * ((k - 0.08) / 0.42) else 24 * (1 - (k - 0.5) / 0.5)
		local t = k * 0.5
		if th < 3 then
			return
		end
		for i = 0, LEN - 1, 2 do
			local w = th * min(1, 0.55 + i / 22) * min(1, (LEN - i) / 36) * (1 + 0.18 * max(0, sin(i * 0.06 - t * 60))) + sin(i * 1.3 + t * 90)
			local px = R(if dir > 0 then x0 + i else x0 - i - 2)
			if w < 1 then
				continue
			end
			ctx:alpha(0.3)
			ctx:style(tone.n)
			ctx:rect(px, R(y - w / 2 - 4), 2, R(w + 8))
			ctx:alpha(1)
			ctx:rect(px, R(y - w / 2), 2, R(w))
			ctx:style(tone.l)
			ctx:rect(px, R(y - w * 0.32), 2, R(w * 0.64))
			ctx:style(tone.w)
			ctx:rect(px, R(y - w * 0.16), 2, max(1, R(w * 0.32)))
		end
		ctx:alpha(1)
		disc(ctx, x0, y, R(th * 0.6), tone.l)
		poly(ctx, starPts(x0, y, th * 1.05, t * 10), tone.w) -- 칼끝의 섬광
	end)
	for i = 0, 9 do
		g.fx.shards(x0 + dir * (24 + i * 28), y, 2, tone, { kind = "bar", speed = 80, up = 10, life = 0.35 })
	end
	g.fx.streaks(g.fwd(150), g.y, 10, -dir, tone, { w = 280, h = 26 })
end

local function range(g)
	local x, y, tone = g.x, g.y, g.tone
	g.invert(0.07)
	g.shake(7, 0.4)
	g.fx.beam(x, y, 22, 230, tone, { life = 0.6 })
	g.fx.ring(x, y, 8, 60, tone)
	for i = 1, 8 do
		for _, s in { -1, 1 } do
			local sx, h = x + s * (48 + i * 15), 22 + ((i * 7) % 3) * 12 - i
			g.fx.spike(sx, y, 14, h, tone, { delay = 0.1 + i * 0.05, life = 0.8, lean = s * 5 })
			g.after(0.1 + i * 0.05, function()
				g.hitAt(sx, y, 10, 44, 4, { lift = 220 })
				g.fx.shards(sx, y - h, 2, tone, { up = 60 })
			end)
		end
	end
	g.hitAt(x, y, 62, 60, 6, { lift = 240 })
end

-- 달빛 낙하(4차 — 2026-10-24 사용자 "하늘이 어둡게물들고 빛줄기가 순차적으로 쾅쾅쾅 떨어지는 광역기 … 스킬 이펙트만 순차적으로 떨어지는거고 데미지는 스킬 실행하는시점에 동시판정들어가야한다"
--   → "전혀 광역기가 아니잖아 쿨타임 12초고 전맵에 닿아야하는거야 그리고 레이저는 에셋 레이저 똑같이 써도되는데 그게 달에서 순차적으로 발사되는식으로"):
--  판정: 쓰는 순간 그 맵의 모든 적(층 · 거리와 상관없이)이 한꺼번에 맞는다(한 번). 그 뒤는 그림만 — 피해는 없다.
--  ① 하늘이 물든다: 화면 전체(카메라 기준 · 뒤 그림판이라 사람 · 몬스터는 그 앞에 밝다)에 위가 짙고 아래로 옅어지는 남색 밤하늘 · 반짝이는 별 · 화면 위 가운데로 내려와 뜨는 큰 초승달
--  ② 초승달에서 맞은 적에게(가까운 차례로 FALL_N까지 — 적이 적으면 앞쪽 빈자리로) 레이저가 0.1초 간격으로 한 줄씩 발사된다 — 월광선과 같은 레이저(바깥 번짐 · 네온 · 밝은 속 · 흰 심, 끝은 뾰족)
--  ③ 닿은 자리마다 쾅 — 초승달 모양 충격파(반원) · 흰 섬광 · 별 반짝임 · 수정 파편
--  (처음 것은 액시온 「달기둥」과 같은 빛기둥 · 고리를 썼다 — 빛기둥(fx.beam) · 고리(fx.ring)는 쓰지 않는다)
local FALL_N, FALL_GAP = 8, 0.1 -- 레이저 수 · 사이(초)
local FALL_SPOTS = { 40, 100, 160, 70, 130 } -- 적이 다섯보다 적을 때 채우는 자리(내 앞 몇 도트)
local NIGHT = 0x10173a -- 물든 하늘의 빛깔(짙은 남색)
local FALL_LIFE = 1.9 -- 하늘이 물들어 있는 시간(초)
-- 초승달이 뜨는 자리: 내가 쓴 것 = 내 화면 위 가운데 · 남이 쓴 것 = 그 사람의 머리 위(x, y = 쓴 자리 — 그 사람의 화면에서 보이는 높이쯤)
--  2027-01-02 S945(디스코드 제보 「다른 무니가 쓴 달빛낙하도 제가 쓴 것처럼 제 화면 중앙에 나타나요」): 전에는 남의 것도 내 카메라에 붙여 그려, 내 화면에 밤하늘이 덮이고 달이 떴다
local MOON_UP = 104
local function moonAt(g, x: number, y: number): (number, number)
	if g.own ~= true then
		return x, y - MOON_UP
	end
	local cam = g.cam
	return cam.x + 192, cam.y + 34
end
-- 레이저 한 줄 a → b(굵기 th): 월광선(drawRay)과 같은 네 겹 · 끝은 뾰족
local function laser(ctx, tone, ax: number, ay: number, bx: number, by: number, th: number)
	local dx, dy = bx - ax, by - ay
	local l = max(1, sqrt(dx * dx + dy * dy))
	local ux, uy = dx / l, dy / l
	local mx, my = bx - ux * min(28, l * 0.3), by - uy * min(28, l * 0.3)
	for _, layer in { { th + 8, tone.n, 0.3 }, { th, tone.n, 1 }, { th * 0.62, tone.l, 1 }, { th * 0.3, tone.w, 1 } } do
		local w = layer[1]
		local nx, ny = -uy * w / 2, ux * w / 2
		ctx:alpha(layer[3])
		poly(ctx, { { ax + nx, ay + ny }, { mx + nx, my + ny }, { mx - nx, my - ny }, { ax - nx, ay - ny } }, layer[2])
		poly(ctx, { { mx + nx, my + ny }, { bx, by }, { mx - nx, my - ny } }, layer[2])
	end
	ctx:alpha(1)
end
local function fall(g)
	local x, y, dir, tone = g.x, g.y, g.dir, g.tone
	-- (「가호」의 달빛 세례는 따로 된 스킬 mn_fall_g — 2026-11-20)
	local spots = {}
	for _, m in g.mobs() do -- 판정은 여기 한 번: 맵의 모든 적
		g.hurt(m, 10, { stop = 0.06 })
		spots[#spots + 1] = { (m.aimX or m.x), m.y - 6, abs((m.aimX or m.x) - x) + abs(m.y - y) }
	end
	table.sort(spots, function(p, q)
		return p[3] < q[3]
	end)
	for i = #spots + 1, #FALL_SPOTS do
		spots[i] = { x + dir * FALL_SPOTS[i], y, 0 }
	end
	g.fx.add(FALL_LIFE, function(ctx, k)
		local cam, t = g.cam, k * FALL_LIFE
		local a = if k < 0.12 then k / 0.12 elseif k > 0.82 then (1 - k) / 0.18 else 1
		local mine = g.own == true -- (화면을 덮는 밤하늘 · 별은 쓴 사람의 화면에만 — 살라맨더 파공권과 같다)
		for b = 0, if mine then 5 else -1 do -- 위가 짙고 아래로 옅어지는 남색
			ctx:alpha(a * (0.78 - b * 0.1))
			ctx:style(NIGHT)
			ctx:rect(R(cam.x) - 8, R(cam.y) - 8 + b * 40, 400, 40)
		end
		for i = 1, if mine then 18 else 0 do -- 반짝이는 별
			if (floor(t * 9) + i) % 4 ~= 0 then
				local sx, sy = R(cam.x + (i * 67) % 384), R(cam.y + 8 + (i * 37) % 100)
				ctx:alpha(a * (if i % 3 == 0 then 1 else 0.7))
				ctx:style(if i % 3 == 0 then tone.w else tone.l)
				ctx:rect(sx, sy, 1, 1)
				if i % 5 == 0 then
					ctx:rect(sx - 1, sy, 3, 1)
					ctx:rect(sx, sy - 1, 1, 3)
				end
			end
		end
		local mx, my = moonAt(g, x, y)
		my -= 30 * max(0, 1 - t / 0.3) -- 위에서 내려와 뜬다
		ctx:alpha(a * 0.25)
		disc(ctx, mx, my, 22, tone.l)
		ctx:alpha(a)
		poly(ctx, crescentPts(mx, my, 15, 9, 95, 265, 1, 10), tone.w)
		poly(ctx, crescentPts(mx, my, 15, 3, 110, 250, 1, 8), tone.l)
		ctx:alpha(1)
	end, { back = true })
	for i = 1, min(FALL_N, #spots) do
		local bx, by = spots[i][1], spots[i][2]
		g.after(0.3 + (i - 1) * FALL_GAP, function() -- ② 달에서 레이저 발사
			g.fx.add(0.32, function(ctx, k)
				local sx, sy = moonAt(g, x, y)
				local th = if k < 0.12 then 12 * (k / 0.12) elseif k < 0.55 then 12 else 12 * (1 - (k - 0.55) / 0.45)
				if th >= 2 then
					laser(ctx, tone, sx, sy + 6, bx, by, th)
				end
			end)
			g.fx.add(0.32, function(ctx, k) -- ③ 쾅: 초승달 모양 충격파
				ctx:alpha(1 - k)
				poly(ctx, crescentPts(bx, by + 6, 10 + 34 * k, max(1, 7 * (1 - k)), 8, 172, 1, 9), tone.l)
				ctx:alpha(1)
			end, { back = true })
			g.fx.add(0.08, function(ctx)
				disc(ctx, bx, by, 9, tone.w)
			end)
			for j = 0, 2 do
				local ox = (j - 1) * 9
				g.fx.add(0.4, function(ctx, k)
					poly(ctx, starPts(bx + ox, by - 2 - j * 4 - 26 * k, max(1, 7 * (1 - k)), k * 3), if j == 1 then tone.w else tone.l)
				end)
			end
			g.fx.shards(bx, by + 3, 8, tone, { up = 130, kind = "tri" })
			g.shake(3, 0.08)
		end)
	end
end

-- ---- Aseprite로 그린 수정(assetpack/lune/fx/mooni_crystals.aseprite → 앞 · 뒤 두 장). { x, y, w, h } ----
local CR = { tall = { 0, 8, 15, 40 }, mid = { 18, 20, 14, 28 }, small = { 34, 32, 9, 16 }, prison = { 46, 8, 32, 40 }, spirit = { 82, 4, 11, 19 } }
-- 수정 한 개: 밑동 가운데가 (x, y). grow < 1이면 땅에서 솟는 중(윗부분부터 드러난다). o = { flip, sc, alpha, grow }
local function crystal(ctx, img, name: string, x: number, y: number, o)
	if not img then
		return
	end
	local r = CR[name]
	local w, h = r[3], r[4]
	local hh = max(1, R(h * min(1, (o and o.grow) or 1)))
	ctx:blit(img, r[1], r[2], w, hh, R(x), R(y), -floor(w / 2), -hh, o ~= nil and o.flip == true, (o and o.sc) or 1, (o and o.alpha) or 1)
end
crystalArt = crystal
local function ell(ctx, x: number, y: number, rx: number, ry: number, c: number)
	ctx:style(c)
	local n = R(ry)
	for dy = -n, n do
		local w = sqrt(max(0, 1 - (dy * dy) / (if ry * ry == 0 then 1 else ry * ry))) * rx
		if w >= 0.5 then
			ctx:rect(R(x - w), R(y + dy), R(w * 2), 1)
		end
	end
end
local function band(ctx, x: number, y: number, rx: number, ry: number, th: number, c: number) -- 속이 찬 띠(점선이 아니다)
	local pts, N = {}, 40
	for i = 0, N do
		local a = (6.2832 * i) / N
		pts[#pts + 1] = { x + cos(a) * rx, y + sin(a) * ry }
	end
	for i = N, 0, -1 do
		local a = (6.2832 * i) / N
		pts[#pts + 1] = { x + cos(a) * (rx - th), y + sin(a) * max(0.5, ry - th * 0.5) }
	end
	poly(ctx, pts, c)
end

-- 달의 성역: 하늘에서 내리는 달빛 · 바닥의 빛과 도는 별 문양 · 초승달 문장 · 둘레에 솟은 수정과 그 위의 빛기둥 · 둘레를 따라 일렁이는 빛의 장막(뒤쪽 반은 몸 뒤, 앞쪽 반은 몸 앞)
local SANCT = { { 180, "tall", false }, { 0, "tall", true }, { 212, "mid", true }, { 328, "mid", false }, { 245, "small", false }, { 295, "small", true }, { 148, "mid", true }, { 32, "mid", false }, { 115, "small", false }, { 65, "small", true } } -- { 각도, 그림, 뒤집기 } — sin > 0 = 앞
local PILLAR = { { 0, 22, 0.34, 5 }, { 22, 46, 0.2, 5 }, { 46, 74, 0.1, 3 } }
local function drawSanct(ctx, g, front: boolean)
	local x, y = g.s.sanct.x, g.s.sanct.y
	local tone, t, left = g.tone, g.clock, g.left("mn_sanct")
	local age = 20 - left
	local k, RX, RY, img = min(1, age * 2.5, left * 2), 92, 15, g.art.mn_cr
	local function flat(list)
		local out = {}
		for i, p in list do
			out[i] = { p[1], y + (p[2] - y) * (RY / RX) }
		end
		return out
	end
	if not front then
		local sway = sin(t * 0.7) * 6
		ctx:alpha(0.08 * k) -- 하늘에서 내리는 달빛(두 겹)
		poly(ctx, { { x - 30 + sway, y - 180 }, { x + 30 + sway, y - 180 }, { x + RX * 0.86, y }, { x - RX * 0.86, y } }, tone.l)
		ctx:alpha(0.08 * k)
		poly(ctx, { { x - 12 + sway, y - 180 }, { x + 12 + sway, y - 180 }, { x + RX * 0.5, y }, { x - RX * 0.5, y } }, tone.w)
		ctx:alpha(0.2 * k) -- 바닥의 빛(안쪽은 숨 쉬듯 밝아진다)
		ell(ctx, x, y, RX * k, RY * k, tone.l)
		ctx:alpha((0.12 + 0.06 * sin(t * 2.4)) * k)
		ell(ctx, x, y, RX * 0.6 * k, RY * 0.6 * k, tone.w)
		ctx:alpha(0.26 * k) -- 바닥에 누워 도는 별 문양 둘
		poly(ctx, flat(starPts(x, y, RX * 0.8 * k, t * 0.3)), tone.w)
		ctx:alpha(0.24 * k)
		poly(ctx, flat(starPts(x, y, RX * 0.5 * k, -t * 0.45 + 0.39)), tone.l)
		ctx:alpha(0.95 * k)
		band(ctx, x, y, RX * k, RY * k, 2, tone.l)
		ctx:alpha(0.8 * k)
		band(ctx, x, y, (RX - 6) * k, (RY - 1.5) * k, 1, tone.n)
		band(ctx, x, y, RX * 0.56 * k, RY * 0.56 * k, 1.5, tone.l)
		ctx:alpha(0.9 * k) -- 가운데 초승달 문장
		local moon = crescentPts(x - 5 * k, y, 30 * k, 12 * k, 55, 305, 1, 14)
		for _, p in moon do
			p[2] = y + (p[2] - y) * 0.163
		end
		poly(ctx, moon, tone.w)
		ctx:alpha(1)
	end
	local dx = -RX + 1
	while dx < RX do -- 빛의 장막: 둘레를 따라 이어진 한 장이 물결처럼 일렁인다
		local yy = RY * sqrt(1 - (dx * dx) / (RX * RX)) * (if front then 1 else -1)
		local h = R(max(0, 14 + 9 * sin(t * 1.6 + dx * 0.09) + 5 * sin(t * 2.7 - dx * 0.21)) * k)
		local px, py, h1 = R(x + dx), R(y + yy), R(h * 0.45)
		ctx:alpha((if front then 0.2 else 0.3) * k)
		ctx:style(tone.l)
		ctx:rect(px, py - h1, 2, h1)
		ctx:alpha((if front then 0.1 else 0.16) * k)
		ctx:style(tone.n)
		ctx:rect(px, py - h, 2, h - h1)
		ctx:alpha((if front then 0.35 else 0.5) * k)
		ctx:style(tone.w)
		ctx:rect(px, py - h - 1, 2, 1)
		dx += 2
	end
	ctx:alpha(1)
	for i, e in SANCT do
		local deg, name, flip = e[1], e[2], e[3]
		local a = deg * 0.01745
		local sn = sin(a)
		if (sn > 0.01) ~= front then
			continue
		end
		local grow = max(0, min(1, (age - 0.1 - abs(cos(a)) * 0.25) * 5)) * min(1, left * 2)
		if grow <= 0 then
			continue
		end
		local px, py = R(x + cos(a) * RX), R(y + sn * RY) + 1
		local top = py - CR[name][4] + 2
		if name ~= "small" and grow >= 1 then -- 수정 위로 서는 빛기둥(위로 갈수록 옅고 가늘다)
			local fl = 0.75 + 0.25 * sin(t * 3 + (i - 1) * 1.7)
			for _, q in PILLAR do
				ctx:alpha(q[3] * fl * (if front then 0.8 else 1))
				ctx:style(tone.l)
				ctx:rect(px - floor(q[4] / 2), top - q[2], q[4], q[2] - q[1])
			end
			ctx:alpha(0.55 * fl)
			ctx:style(tone.w)
			ctx:rect(px, top - 30, 1, 30)
			ctx:alpha(1)
		end
		crystal(ctx, img, name, px, py, { flip = flip, grow = grow })
	end
end

-- 수정 방벽: 둘레에 솟은 수정 일곱 + 그 위로 닫히는 깎인 면의 수정 돔(면마다 밝기가 다르고, 번갈아 번쩍이며, 반짝임이 훑고 지나간다)
local WALL = { { 150, "tall", false }, { 30, "tall", true }, { 118, "small", false }, { 62, "small", true }, { 205, "mid", true }, { 335, "mid", false }, { 270, "tall", false } }
local WALL_RX, WALL_RY = 50, 46
local FACE = { 0.1, 0.18, 0.12, 0.21, 0.11, 0.17 }
local function drawWall(ctx, g, front: boolean)
	local x, y = g.s.wall.x, g.s.wall.y
	local tone, t, left = g.tone, g.clock, g.left("mn_wall")
	local age, out, img = 8 - left, min(1, left * 3), g.art.mn_cr
	local dk = max(0, min(1, (age - 0.3) * 4)) * out
	if dk > 0 then
		local V = {}
		for i = 0, 6 do
			local a = (PI * i) / 6
			V[i + 1] = { x + cos(a) * WALL_RX, y - sin(a) * WALL_RY * dk }
		end
		local H = { x - 7, y - WALL_RY * 0.42 * dk }
		if not front then
			for i = 0, 5 do -- 깎인 면 여섯
				local flash = floor(t * 5) % 9 == i
				ctx:alpha((if flash then 0.36 else FACE[i + 1]) * dk)
				poly(ctx, { V[i + 1], V[i + 2], H }, if flash then tone.w elseif i % 2 == 1 then tone.l else tone.n)
			end
			ctx:alpha(0.32 * dk) -- 면 사이의 모서리
			for i = 1, 5 do
				line(ctx, V[i + 1][1], V[i + 1][2], H[1], H[2], tone.w)
			end
		else
			local V2 = {}
			for i, p in V do
				V2[i] = { x + (p[1] - x) * 0.95, y + (p[2] - y) * 0.95 }
			end
			ctx:alpha(0.92 * dk) -- 돔의 테두리(굵은 띠)
			for i = 1, 6 do
				poly(ctx, { V[i], V[i + 1], V2[i + 1], V2[i] }, if (i - 1) % 2 == 1 then tone.l else tone.w)
			end
			ctx:alpha(0.07 * dk) -- 안에 있는 것 위로 얇게 덮인 빛
			poly(ctx, V, tone.l)
			local u = (t * 0.7) % 1.7
			if u < 1 then -- 훑고 지나가는 반짝임(돔 안쪽만)
				local gx = x - WALL_RX - 20 + u * (WALL_RX * 2 + 20)
				ctx:alpha(0.45 * dk)
				polyIn(ctx, { { gx, y }, { gx + 6, y }, { gx + 24, y - WALL_RY }, { gx + 18, y - WALL_RY } }, tone.w, V)
				polyIn(ctx, { { gx + 10, y }, { gx + 12, y }, { gx + 30, y - WALL_RY }, { gx + 28, y - WALL_RY } }, tone.w, V)
			end
		end
		ctx:alpha(1)
	end
	for i, e in WALL do
		local a = e[1] * 0.01745
		local sn = sin(a)
		if (sn > 0.01) ~= front then
			continue
		end
		local grow = max(0, min(1, (age - (i - 1) * 0.04) * 6)) * out
		if grow > 0 then
			crystal(ctx, img, e[2], x + cos(a) * (WALL_RX - 4), y + sn * 7 + 1, { flip = e[3], grow = grow })
		end
	end
end

-- 수정 감옥(바인드): 적이 수정 속에 갇힌다 — 뒤쪽 수정 덩이(몸 뒤) → 몸 → 반투명한 앞면과 또렷한 모서리(몸 앞). 풀리기 직전에는 떨리며 금이 가고, 풀리면 깨져 흩어진다
local SPARK = { { -8, -21 }, { 6, -31 }, { 9, -12 }, { -3, -36 } }
local CRACK = { { 3, 6 }, { -2, 5 }, { 4, 6 }, { -1, 6 }, { 3, 7 } }
local function drawPrison(ctx, g, m, sc: number, front: boolean)
	local age = 10 - m.bind
	local grow, x, y, tone = min(1, age * 4), (m.aimX or m.x) + (if m.bind < 1.2 then R(sin(g.clock * 46)) else 0), m.y - m.h + 2, g.tone
	if not front then
		crystal(ctx, g.art.mn_crb, "prison", x, y, { sc = sc, grow = grow })
		return
	end
	crystal(ctx, g.art.mn_cr, "prison", x, y, { sc = sc, grow = grow, alpha = 0.5 })
	crystal(ctx, g.art.mn_cr and g.art.mn_cr.hi, "prison", x, y, { sc = sc, grow = grow })
	if grow < 1 then
		return
	end
	for i, d in SPARK do -- 반짝임
		if floor(g.clock * 3 + (i - 1) * 1.3) % 4 ~= 0 then
			continue
		end
		local px, py = R(x + d[1] * sc), R(y + d[2] * sc)
		ctx:style(tone.w)
		ctx:rect(px - 2, py, 5, 1)
		ctx:rect(px, py - 2, 1, 5)
	end
	if m.bind < 1.5 then -- 풀리기 직전: 금이 간다
		local px, py = x - 5 * sc, y - 34 * sc
		for _, d in CRACK do
			line(ctx, px, py, px + d[1] * sc, py + d[2] * sc, 0xffffff, sc)
			px += d[1] * sc
			py += d[2] * sc
		end
	end
end

local MNO = { plant = 5, to = 8, at = 11, fps = 12, w = 20, last = 76, beat = 0.28 }
-- 각성기 수정 성검(2026-11-19 새 그림 — 공방 tools/build_lune_origin3_mooni.mjs · js/lune/kits/mooni.js의 mnOrigin* 그대로 · 2026-11-20 사용자 "각성기들 새로운 디자인들도 적용하고"):
--  ① 대검을 땅에 꽂는다(special 0 → 8장 · 5장에 꽂힌다): 내 둘레 네 자리에 수정 무리가 자라 오른다(or3_mn_grow — Pixelbolt의 수정 자람) — 첫 한 대(몫 20 · 화면의 적을 띄운다)
--  ② 무겁게 내려친다(smash — MNO.at장): 하늘에서 빛의 대검이 내 앞에 내리꽂히고 수정 넷이 저마다 하늘로 빛기둥을 쏜다(or3_mn_strike) · 한 박자 멈춤 · 가장 큰 숫자(몫 76) ③ 수정이 깨진다
--  컷신 · 화면 깨짐은 없다. 몫 20 + 76 = 96(그 전의 8 x 4.5 + 20 + 40과 합이 같다). 위의 옛 설명(11-15의 성검 · 수정 산맥 · 화면 깨짐)은 지난 것이다
local function mnOriginStart(g)
	g.s.mno = { X = g.x, Y = g.y, dir = g.dir }
	g.dim(0.5, 2.8)
end
local function mnOriginPlant(g)
	local st = g.s.mno or { X = g.x, Y = g.y, dir = g.dir }
	local wait = (MNO.to - MNO.plant + 1 + MNO.at) / MNO.fps -- 꽂은 뒤 내려치기까지(초)
	g.play("or3_mn_grow", "play", st.X, st.Y, st.dir, { back = true, hold = { 8, wait - 9 / 12 - 1 / 12 + 0.03 } })
	g.shake(3, 0.3)
	Origin.hitAll(g, MNO.w, { lift = 170, stop = 0.06 })
end
local function mnOriginFall(g) -- 빛의 대검이 떨어지기 시작한다(한 장 뒤에 꽂힌다)
	local st = g.s.mno or { X = g.x, Y = g.y, dir = g.dir }
	g.play("or3_mn_strike", "play", st.X, st.Y, st.dir, { back = true })
end
local function mnOriginSmash(g)
	g.stop(MNO.beat)
	g.invert(0.06)
	g.shake(8, 0.5)
	Origin.hitAll(g, MNO.last, { lift = 220, stop = 0.08 })
end

-- 수정 수호령 하나를 세운다 — 수호령: 떠 있는 수정이 따라다니며 빛을 쏜다. 하나만 둔다 — 다시 쓰면 가장 오래된 것을 거두고 새로 깨운다
local function guardOn(g, life: number?)
	-- 수호령 각성(4차 mn_guard2 — 2026-11-05 사용자 "무니 수호령스킬을 진화시키는데 수호령 외형은 계속 그대로라서 구분이안된다"): 둘까지(서버 room.luau의 guards와 같다 — 그 전 화면은 늘 하나만 그렸다) ·
	--  각성한 수호령은 1.3배 · 둘레에 흰 빛 고리 · 도는 조각 넷(보통은 둘) · 둘째는 무니의 앞쪽 위에. 크기 · 고리 · 자리는 제가 정한 것
	local tone = g.tone
	local woke = g.sk("mn_guard2") > 0
	local keep = if woke then 2 else 1
	g.s.guards = g.s.guards or {}
	local list = {}
	for _, q in g.s.guards do
		if not q.dead and q.t < q.life then
			table.insert(list, q)
		end
	end
	while #list >= keep do
		table.remove(list, 1).dead = true
	end
	local slot = #list + 1 -- 1 = 등 뒤 · 2 = 앞쪽 위
	g.fx.aura(g.x, g.y, tone, { r = if woke then 18 else 12, h = if woke then 40 else 30, rings = woke })
	g.fx.hex(g.x - g.dir * 14, g.y - 26, if woke then 24 else 18, 5, tone, { squash = 1, back = false, life = 0.3 })
	local guard = g.shot({
		x = g.x,
		y = g.y - 30,
		life = life or 60, -- (life = 남은 초: 방을 새로 그린 사람에게 다시 그릴 때 — mooni.resume)
		at = 1,
		summon = "mn_guard",
		near = true, -- (따라다닌다 — 그 사람을 흐리게 보면 같이 흐려진다: 2026-12-29 S885)
		update = function(p, dt)
			local ox, oy = if slot == 2 then g.dir * 12 else -g.dir * 14, if slot == 2 then -44 else -31
			p.x += (g.x + ox - p.x) * min(1, dt * 3)
			p.y = g.y + oy + sin(p.t * 3 + slot) * 2
			p.at += dt
			if p.at > 2 then
				local m = g.nearest(150, { from = p.x })
				if m then
					p.at = 0
					g.fx.bolt(p.x, p.y, (m.aimX or m.x), m.y - m.h - 8, tone, { jag = 2, th = if woke then 3 else 2 })
					g.fx.pop((m.aimX or m.x), m.y - m.h - 8, tone, { r = if woke then 7 else 5 })
					g.hurt(m, 4, { proc = true })
				end
			end
		end,
		finish = function(p)
			g.fx.shards(p.x, p.y, 6, tone, { kind = "tri", speed = 60, up = 30 })
		end,
		draw = function(ctx, p) -- Aseprite로 그린 수정 + 둘레를 도는 작은 조각(뒤쪽은 수정 뒤, 앞쪽은 수정 앞) · 각성 = 크게 · 흰 빛 고리 · 조각 넷
			local by, grow = R(p.y), min(1, p.t * 5)
			local sc = if woke then 1.3 else 1
			local n = if woke then 4 else 2
			if woke then -- 흰 빛 고리(수정 뒤 — 숨 쉬듯 밝아졌다 어두워진다)
				local rr = 13 + sin(p.t * 4) * 1
				ctx:style(tone.l)
				for a = 0, 15 do
					local an = a * 0.3927 + p.t * 0.8
					ctx:rect(R(p.x + cos(an) * rr), by + 1 + R(sin(an) * rr * 0.6), 1, 1)
				end
			end
			for _, front in { false, true } do
				if front then
					crystal(ctx, g.art.mn_cr, "spirit", p.x, by + R(10 * sc), { grow = grow, sc = sc })
					if p.at > 1.7 then -- 쏘기 직전에 번쩍
						ctx:style(tone.w)
						ctx:rect(R(p.x) - 3, by, 7, 1)
						ctx:rect(R(p.x), by - 3, 1, 7)
					end
				end
				for i = 0, n - 1 do
					local a = p.t * 3 + i * (6.2832 / n)
					local sn = sin(a)
					if (sn > 0) ~= front then
						continue
					end
					local ox, oy = R(p.x + cos(a) * 9 * sc), by + 2 + R(sn * 3 * sc)
					poly(ctx, { { ox, oy - 3 }, { ox + 2, oy }, { ox, oy + 3 }, { ox - 2, oy } }, if front then (if woke then tone.w else tone.l) else tone.d)
				end
			end
		end,
	})
	table.insert(list, guard)
	g.s.guards = list
	g.s.guard = guard
end
local skills = {
	{ id = "mn_spin", key = "Q", air = true, shot = 0.5, segs = { { clip = "spin", fps = 15, walk = 0.6, ev = { [6] = function(g) -- 한 번 크게 돈다: 몸 둘레의 겹 고리 · 수정 둘레에서도
		g.fx.ring(g.x, g.y - 7, 8, 46, g.tone, { squash = 0.28, back = false, life = 0.28 })
		g.fx.ring(g.x, g.y - 7, 6, 34, g.tone, { squash = 0.28, back = false, life = 0.24, delay = 0.05 })
		g.fx.shards(g.x, g.y - 7, 8, g.tone, { kind = "mix", up = 20 })
		moon(g, g.hit(-46, 46, 22, 4, 6, { kb = 90, stop = 0.05 }))
		reson(g, function(c)
			g.fx.ring(c.x, c.y - 7, 4, 30, g.tone, { squash = 0.28, back = false, life = 0.22 })
			g.hitAt(c.x, c.y, 32, 22, 3, { proc = true })
		end)
	end } } } },
	{ id = "mn_thrust", key = "A", shot = 0.46, segs = { { clip = "thrust", fps = 16, ev = { [6] = function(g) -- 한 번 깊게 찌른다: 앞으로 뻗는 굵은 마름모 빛 · 수정에서도 한 줄
		g.fx.cut(g.fwd(42), g.y - 6, 80, 0, g.tone, { th = 4, life = 0.24 })
		g.fx.streaks(g.fwd(30), g.y - 1, 5, -g.dir, g.tone, { h = 10 })
		g.fx.shards(g.fwd(72), g.y - 6, 6, g.tone, { dir = g.dir, spread = 0.6, kind = "mix" })
		moon(g, g.hit(4, 80, 16, 4, 7, { kb = 110, stop = 0.06 }))
		reson(g, function(c)
			g.fx.cut(c.x + g.dir * 30, c.y - 9, 56, 0, g.tone, { th = 2 })
			g.hitAt(c.x + g.dir * 30, c.y, 30, 18, 3, { proc = true })
		end)
	end } } } },
	{ id = "mn_wave", key = "W", ground = true, shot = 0.75, segs = { { clip = "spin", fps = 18, moveOut = true, ev = { [6] = function(g)
		g.fx.slash(g.fwd(4), g.y - 6, g.dir, 30, 100, -10, g.tone, { thick = 7 })
		wave(g, g.fwd(14), g.dir, true)
		moon(g, nil)
		wave(g, g.fwd(-14), -g.dir, false) -- 뒤로도 작은 파도(2026-11-19 사용자 "2,3차 라인 사냥기 개선을 해서 조금 사냥을 편하게" — 등 뒤의 적을 놓치지 않는다 · 몫은 수정을 지난 둘째 파도와 같다)
	end } } } },
	-- moveOut(보스기 셋 — 내려찍기 · 월광선 · 월광 대참 · 2026-12-16 S791 디스코드 제보 "보스기 사용이후 딜레이땜에 검모드에서 보스기는 쓰지도못하는상황이라 월광대참이후 이동가능까지의 딜레이만 줄여주실수있나요"):
	--  그 구간의 마지막 타의 장을 지나면 ←→ · 뛰기로 남은 거두는 동작을 끊고 바로 움직인다(화면 client/lune/boot.luau kitMoveOut). 다음 기술은 원래 동작이 끝나는 때까지 기다린다 — 딜은 그대로
	{ id = "mn_smash", key = "S", ground = true, shot = 0.72, segs = { { clip = "smash", fps = 20, moveOut = true, ev = { [11] = function(g)
		local x, y, tone, dir = g.fwd(30), g.y, g.tone, g.dir
		g.fx.slash(g.fwd(6), g.y - 4, dir, 46, 120, -10, tone, { thick = 8, life = 0.26 })
		g.fx.ring(x, y, 4, 34, tone)
		g.fx.shards(x, y - 4, 10, tone, { up = 130, kind = "mix" })
		moon(g, g.hit(0, 56, 48, 4, 10, { lift = 200, stop = 0.08 }))
		g.shake(1, 0.1)
		for i = 1, 3 do
			local sx = x + dir * i * 15
			g.fx.spike(sx, y, 11, 26 - i * 5, tone, { delay = i * 0.05, lean = dir * 3 })
			g.after(i * 0.05, function()
				g.hitAt(sx, y, 9, 28, 2, { lift = 140 })
			end)
		end
	end } } } },
	-- 수정 가시(「검」 — 2026-11-20: 수정을 심어 두는 것을 없앴다 → 그냥 공격): 대검을 박으면 앞쪽 땅에서 수정 가시 일곱이 차례로 솟아 띄운다 · 판정은 박는 순간 한 번(앞 8 ~ 150점)
	{ id = "mn_plant", key = "Z", ground = true, shot = 0.8, segs = { { clip = "smash", fps = 22, moveOut = true, ev = { [11] = function(g)
		local tone, dir, y = g.tone, g.dir, g.y
		g.fx.hex(g.fwd(14), y, 4, 26, tone, { squash = 0.35 })
		for i = 0, 6 do
			local sx, h = g.fwd(22 + i * 20), 18 + ((i * 5) % 3) * 6
			g.fx.spike(sx, y, 10, h, tone, { delay = i * 0.04, life = 0.6, lean = dir * 3 })
			g.after(i * 0.04, function()
				g.fx.shards(sx, y - h, 2, tone, { up = 50, kind = "tri" })
			end)
		end
		g.hit(8, 150, 40, 4, 5, { lift = 190, stop = 0.05 })
	end } } } },
	buff("mn_tide", "1"),
	-- 달빛 치유: 동작을 6번째 장부터 초당 24장으로 — 회복이 드는 때 0.5초 → 0.17초 · 동작 0.9초 → 0.5초(2026-10-24 사용자 "무니 달빛치유 스킬 선딜 짧게 줄여")
	-- 달빛 응징(「검」 — 2026-11-20: 맨 위 = 「검」의 얼굴 · 치유는 아래 mn_heal_g): 달빛을 터뜨려 내 둘레의 적을 친다(범위 앞뒤 72 · 위 56 — 그림 mn2_burst가 그 크기)
	{ id = "mn_heal", key = "X", shot = 0.75, segs = { { clip = "heal", from = 6, fps = 24, moveOut = true, ev = { [10] = function(g)
		local tone = g.tone
		g.fx.hex(g.x, g.y, 5, 72, tone, { squash = 0.25, delay = 0.03 })
		g.fx.beam(g.x, g.y, 12, 70, tone, { life = 0.3 })
		g.fx.shards(g.x, g.y - 8, 10, tone, { kind = "tri", speed = 120, up = 60 })
		g.play("mn2_burst", "play", g.x, g.y - 22, 1, {})
		g.hitAt(g.x, g.y, 72, 56, 10, { lift = 120, stop = 0.05 })
	end } } } },
	-- 공명 폭발(3차 사냥기) — 2026-10-26 고침(사용자 "무니 3차 만들어봐" · 플레이어 의견 "3차 사냥기가 수정을 파괴하는 방식이라 수정에 기대는 무니 특성과 역시너지"):
	--  전에는 수정 자리에서만 터지고(그 타는 수정에서 나간 타라 수정을 맺지 못했다) 두 번 터지면 수정이 사라져, 30초 이어 쓰면 2차 달빛 파도의 1/3이었다.
	--  이제는 대검으로 내 둘레(앞뒤 64도트)를 직접 친다 — 이 타가 맞으면 수정이 맺힌다. 맺혀 있는 수정도 모두 함께 터지고(수정마다 6), 수정은 깨지지 않는다(달빛 파도와 같은 고리 — 쓸수록 수정이 쌓인다)
	{ id = "mn_burst", key = "E", shot = 0.56, segs = { { clip = "spin", fps = 18, moveOut = true, ev = { [6] = function(g) -- 발밑의 육각 섬광 · 땅을 따라 번지는 납작한 육각 · 바깥으로 차례로 솟는 수정 가시 · 수정마다 육각 파편 고리
		local tone = g.tone
		g.fx.hex(g.x, g.y - 8, 4, 34, tone, { squash = 1, back = false })
		g.fx.hex(g.x, g.y, 5, 90, tone, { squash = 0.25, delay = 0.03 }) -- (64 → 90: 범위가 넓어졌다 — 2026-11-19 「2,3차 라인 사냥기 개선」)
		for i = 1, 5 do
			for _, side in SIDES do
				g.fx.spike(g.x + side * i * 17, g.y, 8, 26 - i * 3, tone, { delay = i * 0.035, lean = side * 2 })
			end
		end
		g.fx.shards(g.x, g.y - 8, 10, tone, { kind = "tri", speed = 120, up = 60 })
		moon(g, g.hitAt(g.x, g.y, 90, 64, 10, { lift = 120 })) -- 직접 타(맞으면 수정이 맺힌다) · 앞뒤 64 → 90 · 위 50 → 64(2026-11-19)
		for _, c in crystals(g) do
			g.fx.hex(c.x, c.y - 8, 4, 46, tone, { squash = 1, back = false })
			g.fx.hex(c.x, c.y, 4, 40, tone, { squash = 0.3, delay = 0.05 })
			g.fx.shards(c.x, c.y - 8, 10, tone, { kind = "tri", speed = 130, up = 50 })
			g.hitAt(c.x, c.y, 56, 60, 6, { lift = 160, proc = true }) -- (46 → 56 · 54 → 60 — 2026-11-19)
		end
		g.shake(1, 0.1)
	end } } } },
	{ id = "mn_ray", key = "D", shot = 0.52, segs = { { clip = "thrust", fps = 16, moveOut = true, ev = { [6] = function(g)
		ray(g)
		moon(g, nil)
	end } } } },
	{ id = "mn_guard", key = "C", instant = true, shot = 2.4, cast = function(g)
		guardOn(g)
	end },
	buff("mn_bless", "2"),
	{ id = "mn_wall", key = "5", instant = true, shot = 0.9, cast = function(g) -- 수정이 차례로 솟고 돔이 닫힌다
		g.buff("mn_wall")
		g.s.wall = { x = g.x, y = g.y }
		g.fx.hex(g.x, g.y, 6, 50, g.tone, { squash = 0.3 })
		g.fx.aura(g.x, g.y, g.tone, { r = 30, h = 30, rings = false })
		g.shake(1, 0.12)
		for _, e in WALL do
			local a = e[1] * 0.01745
			g.fx.shards(g.x + cos(a) * 46, g.y + sin(a) * 7, 3, g.tone, { kind = "tri", up = 110, speed = 40 })
		end
	end },
	{ id = "mn_arc", key = "R", shot = 0.5, segs = { { clip = "thrust", fps = 18, moveOut = true, ev = { [6] = function(g) -- 화면을 가로지르는 긴 검기 + 수정 자리마다 솟는 가시
		local dir = g.dir
		moonLaser(g)
		moon(g, g.hit(0, 300, 34, 6, 14, { kb = 60 }))
		g.shake(1, 0.1)
		for _, c in crystals(g) do
			if (c.x - g.x) * dir > 0 and (c.x - g.x) * dir < 300 then
				for i = -1, 1 do
					g.fx.spike(c.x + i * 12, c.y, 10, 24 - abs(i) * 7, g.tone, { delay = 0.05 + abs(i) * 0.04, lean = i * 3 })
				end
				g.hitAt(c.x, c.y, 24, 38, 5, { lift = 150, proc = true })
			end
		end
	end } } } },
	{ id = "mn_divide", key = "F", ground = true, shot = 0.7, segs = { -- 무거운 2연격: 크게 내려베고, 이어 누르면 크게 휩쓴다
		{ clip = "smash", fps = 20, moveOut = true, ev = { [11] = function(g) -- 내려베기: 세로로 큰 초승달 + 앞으로 갈라지는 땅 · 수정에서도 세로 검기 (moveOut: 이어 누르지 않았으면 — 위 mn_smash)
			local tone, x = g.tone, g.fwd(26)
			g.fx.slash(g.fwd(4), g.y - 6, g.dir, 56, 125, -18, tone, { thick = 15, life = 0.3 })
			g.fx.cut(g.fwd(50), g.y - 1, 70, 0, tone, { th = 3, life = 0.4 })
			g.fx.shards(x, g.y - 6, 12, tone, { up = 140, kind = "mix" })
			moon(g, g.hit(0, 60, 60, 4, 22, { stop = 0.1 }))
			g.shake(1, 0.12)
			reson(g, function(c)
				g.fx.cut(c.x, c.y - 20, 44, 90, tone, { th = 3, life = 0.22 })
				g.hitAt(c.x, c.y, 16, 44, 6, { proc = true })
			end)
		end } },
		{ clip = "spin", fps = 17, needPress = true, moveOut = true, ev = { [6] = function(g) -- 휩쓸기: 좌우로 뻗는 큰 초승달 둘 · 수정 둘레에 고리
			local tone = g.tone
			g.fx.slash(g.x, g.y - 9, g.dir, 54, -40, 60, tone, { thick = 13, life = 0.28 })
			g.fx.slash(g.x, g.y - 9, -g.dir, 54, -40, 60, tone, { thick = 13, life = 0.28 })
			g.fx.ring(g.x, g.y, 8, 56, tone)
			g.hit(-58, 58, 44, 4, 18, { stop = 0.1, kb = 80 })
			g.shake(1, 0.12)
			reson(g, function(c)
				g.fx.ring(c.x, c.y - 7, 4, 30, tone, { squash = 0.28, back = false, life = 0.22 })
				g.hitAt(c.x, c.y, 32, 24, 5, { proc = true })
			end)
		end } },
	} },
	{ id = "mn_sanct", key = "3", instant = true, shot = 1.2, cast = function(g) -- 달빛이 내리꽂히고, 가운데에서 바깥으로 수정이 차례로 솟는다
		g.buff("mn_sanct")
		g.s.sanct = { x = g.x, y = g.y }
		g.dim(0.4, 0.9)
		g.fx.beam(g.x, g.y, 26, 180, g.tone, { life = 0.5 })
		g.fx.aura(g.x, g.y, g.tone, { r = 40, h = 50, life = 0.7, rings = false })
		g.shake(2, 0.2)
		local sx, sy, tone = g.x, g.y, g.tone
		g.fx.add(0.25, function(ctx, k)
			poly(ctx, starPts(sx, sy - 14, 40 * (1 - k * 0.6), k * 0.8), if k < 0.5 then tone.w else tone.l)
		end)
		for _, e in SANCT do
			local a = e[1] * 0.01745
			local px, py = g.x + cos(a) * 92, g.y + sin(a) * 15
			g.after(0.1 + abs(cos(a)) * 0.25, function()
				g.fx.shards(px, py, 4, tone, { kind = "tri", up = 120, speed = 40 })
			end)
		end
	end },
	{ id = "mn_range", key = "G", shot = 0.75, segs = { { clip = "special", fps = 14, start = function(g)
		g.dim(0.55, 1.6)
		g.fx.rise(g.x, g.y, 14, g.tone, { w = 30 })
	end, ev = { [5] = range, [9] = function(g)
		g.hitAt(g.x, g.y, 62, 50, 4, {})
	end, [12] = function(g)
		g.fx.rise(g.x, g.y, 20, g.tone, { w = 200, life = 1.1 })
	end } } } },
	{ id = "mn_fall", key = "N", shot = 0.6, segs = { { clip = "heal", fps = 20, start = fall } } }, -- 달빛 낙하: 판정은 쓰는 순간 한 번(위 fall)
	{ id = "mn_prison", key = "B", shot = 1.2, segs = { { clip = "heal", fps = 20, ev = { [10] = function(g) -- 적을 수정 속에 가둔다: 육각 테가 조여 들고 → 발밑에서 수정이 솟아 몸을 삼키고 → 다 닫히면 별빛이 튄다
		local tone = g.tone
		g.shake(3, 0.15)
		-- 가두는 순간 한 타(2026-12-22 S837 사용자: "기댓값상 바인드도 들어가는게 맞잖아 그럼 빼는게아니라 바인드스킬에 데미지를넣어"):
		--  세기는 설계의 묶기 몫(공방 design/combat.js CASTRULE.share.bind — combat.generated의 rate · cdTime)이 그대로 정한다. 묶이지 않는 적(다시 묶이지 않는 동안의 우두머리)도 맞는다
		g.hitAt(g.x, g.y + 34, 150, 74, 10, { stop = 0.06 }) -- (묶는 범위와 같은 상자: 양옆 150 · 위아래 40 — 몸이 큰 우두머리 · 맞는 곳이 따로 있는 보스(용암 거인의 팔)는 그 상자로 잰다)
		for _, m in g.mobs() do
			if abs((m.aimX or m.x) - g.x) < 150 and abs(m.y - g.y) < 40 and g.bind(m, 10, "crystal") then
				m.prison = true
				local sc, my = if m.boss then 2 else 1, m.y - m.h
				g.fx.hex((m.aimX or m.x), my - 14 * sc, 36 * sc, 12 * sc, tone, { squash = 1, back = false, life = 0.25 })
				for _, sd in { -1, 1 } do
					for i = 1, 2 do
						g.fx.spike((m.aimX or m.x) + sd * (10 + i * 7) * sc, my, 8 * sc, (18 - i * 5) * sc, tone, { delay = 0.04 * i, life = 0.55, lean = sd * 3 })
					end
				end
				g.after(0.25, function()
					g.fx.add(0.18, function(ctx, k)
						poly(ctx, starPts((m.aimX or m.x), my - 24 * sc, 18 * sc * (1 - k * 0.7), k), tone.w)
					end)
					g.fx.shards((m.aimX or m.x), my - 18 * sc, 10, tone, { kind = "tri", speed = 80, up = 60 })
				end)
			end
		end
	end } } } },
	-- 달 수정(2026-11-23 — 위 addCrystal · echo): 누르면 바로 발밑에 선다(동작 없음 · 하나만 — 다시 쓰면 옮긴다). 수정은 서버가 세워 알린다(아래 procs.crystalAdd) — 여기는 세우는 순간의 빛만.
	--  (그 전 이 키: 소생 — 뺐다)
	{ id = "mn_crystal", key = "V", instant = true, shot = 1.6, cast = function(g)
		local tone = g.tone
		g.fx.rise(g.x, g.y, 10, tone, { w = 22, life = 0.7 })
		g.fx.ring(g.x, g.y, 4, 30, tone, { life = 0.3 })
		g.fx.shards(g.x, g.y - 10, 8, tone, { kind = "tri", speed = 70, up = 90 })
	end },
	{ id = "mn_shard", key = "T" }, -- 사출기: 켜고 끈다(판정은 아래 onHit)
	dash("mn_dash", "run", 7, 320, 80),
}
-- 각성기 수정 성검(위 mnOriginStart · mnOriginPlant — 2026-11-15 다시): 무니의 special(수정밭 · 성검이 나타남) → smash(MNO.at장에 성검이 꽂힌다) — 떠 있는 채로
table.insert(skills, { id = "mn_origin", key = "L", shot = 2.6, segs = { { clip = "special", fps = MNO.fps, from = 0, to = MNO.to, float = true, start = mnOriginStart, ev = { [MNO.plant] = mnOriginPlant } }, { clip = "smash", fps = MNO.fps, float = true, ev = { [MNO.at - 1] = mnOriginFall, [MNO.at] = mnOriginSmash } } } })
-- ===== 「가호」(힐러)의 얼굴(2026-11-20 — 공방 js/lune/kits/mooni.js의 A · design/jobs.js의 faces.grace) =====
--  같은 키 · 따로 된 이름표(<이름표>_g): 공격 넷(사냥기 — 빛의 공격 · 「검」 사냥기의 60%) · 치유 넷(손길 · 달빛 치유 · 빛줄기 · 세례) · 버프 넷(고취 · 기도 · 요람 · 장막) · 설치 하나(치유의 샘).
--  세기 · 누가 차는가는 서버가 정한다(g.heal — 설계 CASTRULE.heal의 그 이름표 · 버프는 BUFFS). 그림 = VFX 모음의 것을 무니의 색으로(공방 tools/build_lune_mooni_grace_fx.mjs → mg_*)
-- 오래 서 있는 것(치유의 샘 · 달의 요람): 처음 놓을 때(life = 20초)와, 방을 새로 그린 사람에게 남은 만큼 다시 그릴 때(아래 mooni.resume) 같은 그림
local function springAt(g, x: number, y: number, life: number)
	local tone = g.tone
	g.shot({ x = x, y = y, life = life, summon = "mn_plant_g", back = true, acc = 0, update = function(p, dt)
		p.acc += dt or 0
		if p.acc >= 2 then
			p.acc -= 2
			g.fx.rise(p.x, p.y, 5, tone, { w = 20, life = 0.8 })
		end
	end, draw = function(ctx, p)
		local h = min(15, p.t * 80) * min(1, (p.life - p.t) * 3)
		drawCrystal(ctx, p.x, p.y, 8, h, tone, false)
	end })
end
local function cradleAt(g, x: number, y: number, life: number)
	g.play("mg_cradle", "play", x, y, 1, { loop = life, back = true, fade = math.min(1, 1 / life) }) -- (사라지는 1초 — 20초면 0.05)
end
local GRACE = {
	-- 달빛 구슬(1차 사냥기): 빛 구슬 하나가 천천히 날아가며 적을 꿰뚫어 친다
	{ id = "mn_spin_g", key = "Q", air = true, shot = 0.55, segs = { { clip = "heal", from = 4, fps = 22, walk = 0.6, moveOut = true, ev = { [10] = function(g)
		local dir, x0, y0, tone = g.dir, g.fwd(16), g.y - 12, g.tone
		g.play("mg_orb", "play", x0, y0, dir, { loop = 0.85, vx = dir * 160, fade = 0.15 })
		g.shot({ x = x0, y = y0, vx = dir * 160, life = 0.85, w = 16, h = 24, dmg = 4, ghost = true, o = { stop = 0.04 }, finish = function(p)
			g.fx.pop(p.x, p.y, tone, { r = 6 })
		end })
	end } } } },
	-- 달빛 손길(1차 보스기 — 치유): 앞쪽에서 가장 다친 아군 하나(없으면 나) · 다시 쓰기 4초. 치유받은 사람의 화면에 달꽃(mg_touch — 서버의 Healed가 알린다)
	{ id = "mn_thrust_g", key = "A", shot = 0.6, segs = { praySeg(function(g)
		g.fx.rise(g.x, g.y, 5, g.tone, { w = 14, life = 0.7 })
		g.heal(1)
	end) } },
	-- 별빛 소나기(2차 사냥기): 앞쪽 넓은 자리에 별 일곱이 비스듬히 쏟아진다 — 판정은 쓰는 순간 한 번(자리 안의 적 모두 · 위아래까지)
	{ id = "mn_wave_g", key = "W", shot = 1.1, segs = { praySeg(function(g)
		local cx = g.fwd(96)
		g.play("mg_shower", "play", cx, g.y, g.dir, {})
		g.hitAt(cx, g.y, 110, 120, 4, { stop = 0.04 })
	end) } },
	-- 달빛 고취(2차 보스기 — 버프): 나와 같은 맵의 파티원 모두에게 크리티컬 확률 +(2026-11-29 — 그 전: 앞쪽의 파티원 한 명에게 옮겨 걸었다 · 거는 것은 서버 world.luau의 파티 버프 길)
	{ id = "mn_smash_g", key = "S", instant = true, shot = 0.8, cast = function(g)
		g.play("mg_cheer", "play", g.x, g.y, 1, {})
		g.fx.rise(g.x, g.y, 6, g.tone, { w = 16, life = 0.8 })
	end },
	-- 치유의 샘(수정 심기의 가호 쪽 — 설치): 발 앞에 치유의 수정이 선다(20초) — 곁의 아군이 2초마다 조금 찬다(서버 sim/room.luau의 spring)
	{ id = "mn_plant_g", key = "Z", instant = true, shot = 0.8, cast = function(g)
		local x, tone = g.fwd(14), g.tone
		local y = g.settleY(x, g.y) -- 뛰는 동안 놓아도 발밑의 땅에 선다(2026-12-13 S743 — 전에는 그 높이에 20초 떠 있었다)
		g.fx.hex(x, y, 4, 26, tone, { squash = 0.35 })
		g.fx.rise(x, y, 8, tone, { w = 24, life = 0.9 })
		springAt(g, x, y, 20)
	end },
	-- 달빛 치유(2차 — 치유): 나와 가까운 파티원 모두 · 다시 쓰기 8초
	{ id = "mn_heal_g", key = "X", shot = 0.75, segs = { { clip = "heal", from = 6, fps = 24, moveOut = true, ev = { [10] = function(g)
		g.fx.rise(g.x, g.y, 12, g.tone, { w = 26 })
		g.play("mn2_heal", "play", g.x, g.y, 1, {})
		g.heal(1)
	end } } } },
	-- 달꽃 개화(3차 사냥기): 내 둘레에 달꽃이 크게 핀다(위아래까지)
	{ id = "mn_burst_g", key = "E", shot = 0.75, segs = { praySeg(function(g)
		g.play("mg_petal", "play", g.x, g.y - 26, 1, {})
		g.hitAt(g.x, g.y, 76, 76, 6, { lift = 100 })
	end) } },
	-- 치유의 빛줄기(3차 보스기 — 치유): 앞으로 곧게 나가 끝에서 세 갈래로 갈라지는 빛 — 나와 줄기 위의 아군 모두 · 다시 쓰기 10초
	{ id = "mn_ray_g", key = "D", shot = 0.7, segs = { praySeg(function(g)
		g.play("mg_prism", "play", g.fwd(8), g.y - 12, g.dir, {})
		g.heal(1)
	end) } },
	-- 빛의 심판(4차 사냥기): 앞쪽 아주 넓은 자리에 빛줄기가 차례로 내리꽂힌다(다섯씩 두 번 — 화면 끝까지) — 판정은 쓰는 순간 한 번
	{ id = "mn_arc_g", key = "R", shot = 1, segs = { praySeg(function(g)
		g.play("mg_rays", "play", g.fwd(96), g.y, g.dir, {})
		g.play("mg_rays", "play", g.fwd(288), g.y, g.dir, { delay = 0.12 })
		g.hit(0, 384, 150, 6, 8, { stop = 0.05 })
	end) } },
	-- 만월의 기도(4차 보스기 — 버프): 가까운 파티원 모두에게 8초 동안 1초마다 조금씩 차는 회복 · 다시 쓰기 30초(발밑의 연꽃)
	{ id = "mn_divide_g", key = "F", instant = true, shot = 0.7, cast = function(g)
		g.play("mg_lotus", "play", g.x, g.y + 26, 1, { back = true })
		g.fx.rise(g.x, g.y, 10, g.tone, { w = 26, life = 0.9 })
	end },
	-- 달의 요람(달의 성역의 가호 쪽 — 버프): 같은 원 — 원 안에서 받는 피해 − · 1초마다 회복(땅의 밝은 띠와 솟는 빛 기둥이 20초 동안)
	{ id = "mn_sanct_g", key = "3", instant = true, shot = 1.2, cast = function(g)
		cradleAt(g, g.x, g.y, 20)
		g.fx.rise(g.x, g.y, 18, g.tone, { w = 180, life = 1.1 })
		g.fx.beam(g.x, g.y, 18, 150, g.tone, { life = 0.4 })
	end },
	-- 달빛 장막(수정 산맥의 가호 쪽 — 버프): 같은 맵의 파티원 모두 5초 동안 받는 피해 −(몸 앞에 서는 육각 방패)
	{ id = "mn_range_g", key = "G", instant = true, shot = 0.9, cast = function(g)
		g.play("mg_cleanse", "play", g.x, g.y - 30, 1, {})
		g.fx.rise(g.x, g.y, 6, g.tone, { w = 16, life = 0.8 })
	end },
	-- 달빛 세례(4차 — 치유): 달빛이 같은 맵의 파티원 모두에게 내린다 · 다시 쓰기 9초(2026-12-21 S824 — S814 10초 · 그 전 12초)(넓게 떨어지는 빛의 방울 셋)
	{ id = "mn_fall_g", key = "N", shot = 0.6, segs = { { clip = "heal", fps = 18, start = function(g)
		local x, y, tone = g.x, g.y, g.tone
		g.fx.beam(x, y, 16, 170, tone, { life = 0.5 })
		g.fx.rise(x, y, 18, tone, { w = 70, life = 1.2 })
		g.play("mn2_rain", "play", x, y, 1, {})
		g.play("mn2_rain", "play", x - 96, y, -1, { delay = 0.12 })
		g.play("mn2_rain", "play", x + 96, y, 1, { delay = 0.2 })
		g.heal(1)
	end } } },
}
for _, f in GRACE do
	table.insert(skills, f)
end
for _, s in Common.commons do
	table.insert(skills, s)
end

local mooni = {
	tone = "mint",
	toggle = "mn_shard",
	echo = echo, -- 달 수정(2026-11-23): 이 스킬이 수정에서도 나가는가(서버 sim/caster.luau Caster:runKit · 화면 cast.luau가 묻는다)
	icons = { c_hero = "moon", mn_crystal = "crystal", mn_shard = "crystal", mn_tide = "haste", mn_bless = "up", mn_wall = "shield", mn_sanct = "disc", mn_sanct_g = "disc", mn_range_g = "shield", mn_smash_g = "up", mn_divide_g = "up" },
	init = function(g)
		g.s = { cr = {}, ray2 = nil, ray2At = -9, n = 0, growAt = -9, shardAt = -9, ray = nil, rayAt = -9, wall = nil, sanct = nil, riseT = 0, guard = nil, orbs = 0, moonDone = false, halo = 0 }
	end,
	haste = function(g)
		return if g.has("mn_tide") then 1.25 else 1
	end,
	-- 월광 일격(달의 위상 — 2026-11-20): 달이 다 찬 채(PHASE.need - 1칸) 「검」에서 쓰는 대검 기술. 화면이 이 판을 월광 일격으로 그리는가(boot의 enhOf → 서버 Kit.empower와 같은 조건)
	ready = function(g)
		return g.toggle and (g.s.orbs or 0) >= PHASE.need - 1
	end,
	-- 달무리가 가득(「가호」): 터뜨릴 수 있는 두 칸(달빛 치유 · 달빛 고취 — 스킬 칸에는 그 스킬의 이름표로 놓여 있다)이 빛난다 — boot의 Hud.setGlow · Hud.glowable
	haloReady = function(g)
		return HALO ~= nil and not g.toggle and haloCount(g) >= 1 -- (버블이 하나라도 있으면 터뜨릴 수 있다 — 2026-11-23)
	end,
	glowOf = function(id, g)
		if g and not g.toggle then
			return HALO ~= nil and (id == HALO.outHeal or id == HALO.outCheer)
		end
		local def = COMBAT_DATA.skills[id] or COMBAT_DATA.cast[id]
		return def ~= nil and (def.type == "mob" or def.type == "boss")
	end,
	empower = function(g) -- 그 판이 월광 일격으로 시작됐다: 쓰는 순간의 별 번쩍(달이 떨어지는 그림은 처음 맞는 순간 — 위 moon)
		g.s.moonDone = false
		local x, y, tone = g.x, g.y, g.tone
		g.fx.add(0.22, function(ctx, k)
			poly(ctx, starPts(x, y - 16, 16 * (1 - k * 0.5), k * 2), tone.w)
		end)
		g.fx.rise(x, y, 10, tone, { w = 22, life = 0.6 })
	end,
	mult = function(g)
		return 1 + (if g.has("mn_sanct") and g.s.sanct and abs(g.s.sanct.x - g.x) < 96 then 0.3 else 0) + (if g.has("mn_bless") then 0.05 else 0) + (if g.has("c_hero") then 0.05 else 0)
	end,
	onHit = function(g, m, dmg, o)
		if not dmg or dmg == 0 or o.proc then
			return
		end
		-- (맞은 자리에 수정이 맺히던 것은 없앴다 — 2026-11-20: 달의 위상은 서버가 센다)
		g.s.n += 1
		if g.sk("mn_edge") > 0 and g.s.n % 5 == 0 then
			g.call("edge", m) -- 달빛 칼날: 다섯 번째 타마다 한 번 더 번진다
		end
		if g.toggle and g.clock - g.s.shardAt > (if g.sk("mn_shard4") > 0 then 1 else 1.5) then
			g.s.shardAt = g.clock
			shards(g, m)
		elseif not g.toggle and g.sk("mn_shard") > 0 and g.clock - g.s.shardAt > 1.5 then -- 「가호」: 달빛 방울(그림 — 누가 얼마나 차는지는 서버 room.luau kitAfter) — 맞은 자리에서 방울이 떠올라 내 쪽으로 든다
			g.s.shardAt = g.clock
			g.fx.rise((m.aimX or m.x), m.y - 10, 4, g.tone, { w = 10, speed = 46, life = 0.6 })
			g.fx.rise(g.x, g.y, 5, g.tone, { w = 14, life = 0.8 })
			g.fx.ring(g.x, g.y, 2, 16, g.tone, { life = 0.3 })
		end
	end,
	tick = function(g, dt)
		if g.has("mn_sanct") and g.s.sanct then -- 떠오르는 빛 · 내려앉는 빛 조각
			g.s.riseT += dt
			if g.s.riseT > 0.08 then
				g.s.riseT = 0
				local sx = g.s.sanct.x + (g.rnd() - 0.5) * 170
				g.fx.rise(sx, g.s.sanct.y, 1, g.tone, { w = 4, life = 1.2 })
				if g.rnd() < 0.3 then
					g.fx.shards(sx, g.s.sanct.y - 70 - g.rnd() * 40, 1, g.tone, { kind = "petal", speed = 10, up = -10, grav = 30, life = 1.4 })
				end
			end
		end
		for _, m in g.mobs() do -- 수정 감옥이 풀리면 깨져 흩어진다
			if m.prison and m.bind <= 0 then
				m.prison = false
				local sc, y, tone = if m.boss then 2 else 1, m.y - m.h, g.tone
				local mx = (m.aimX or m.x)
				g.fx.shards(mx, y - 18 * sc, 18, tone, { kind = "tri", speed = 130, up = 50 })
				g.fx.shards(mx, y - 8 * sc, 8, tone, { kind = "mix", speed = 80, up = 90 })
				g.fx.add(0.16, function(ctx, k)
					poly(ctx, starPts(mx, y - 18 * sc, 18 * sc * (1 - k * 0.7), k), tone.w)
				end)
			end
		end
	end,
	onBuffEnd = function(g, id) -- 방벽이 풀리면 돔이 깨져 흩어진다
		if id == "mn_wall" and g.s.wall then
			local x, y = g.s.wall.x, g.s.wall.y
			for i = 0, 6 do
				local a = (PI * i) / 6
				g.fx.shards(x + cos(a) * WALL_RX, y - sin(a) * WALL_RY, 4, g.tone, { kind = "tri", speed = 70, up = 20 })
			end
		end
	end,
	drawBack = function(ctx, g)
		drawOrbs(ctx, g, false)
		if g.has("mn_sanct") and g.s.sanct then
			drawSanct(ctx, g, false)
		end
		if g.has("mn_wall") and g.s.wall then
			drawWall(ctx, g, false)
		end
	end,
	draw = function(ctx, g)
		drawRay(ctx, g)
		drawRay(ctx, g, true)
		drawOrbs(ctx, g, true)
		drawHalo(ctx, g)
		if g.has("mn_sanct") and g.s.sanct then
			drawSanct(ctx, g, true)
		end
		if g.has("mn_wall") and g.s.wall then
			drawWall(ctx, g, true)
		end
	end,
	drawBind = drawPrison,
	-- 서버가 정해 화면에 알리는 것(g.call)
	calls = {
		edge = function(g, m)
			g.fx.ring((m.aimX or m.x), m.y - m.h - 8, 4, 26, g.tone, { squash = 0.6, back = false, life = 0.25 })
			g.hitAt((m.aimX or m.x), m.y, 26, 28, 3, { proc = true })
		end,
		shard = shard,
	},
	-- 지금의 서버(1차 — sim/kit.luau)가 알리는 것. o = { sx, sy(날아오는 자리) · land(닿은 순간에 부를 것) }
	procs = {
		-- o.i = 몇째 조각(쌍조각의 둘째는 조금 늦게 떠난다)
		shard = function(g, m, o)
			if (o.i or 0) > 0 then
				g.after(0.09 * o.i, function()
					shard(g, o.sx, o.sy, m, o)
				end)
			else
				shard(g, o.sx, o.sy, m, o)
			end
		end,
		reson = function(_g, _m, o) -- 수정에서 같이 나가는 타: 그림은 기술 쪽(reson)이 수정마다 그린다
			o.land()
		end,
		-- 서버의 달 수정이 섰다 · 사라졌다. c = { id, x, y }
		crystalAdd = function(g, c)
			local p = addCrystal(g, c.x, c.y, c.life)
			p.id = c.id
		end,
		crystalGone = function(g, id)
			for _, c in g.s.cr do
				if c.id == id then
					c.dead = true
				end
			end
		end,
	},
	skills = skills,
}

-- 오래 남는 것을 남은 초만큼 다시 그린다(2026-12-27 S871 — 사용자 "또이런거 없어? 화면은안그려주고 서버만보내는"): 되살아나거나 늦게 들어와 방을 새로 그린 사람에게
--  서버가 알려 준다(world.luau World.sendPlaced → roomLink의 "Placed"). 그 전에는 파티원의 샘 · 요람이 그 사람 화면에만 없어, 서 있으면 차는 자리를 몰랐다
mooni.resume = {
	mn_plant_g = springAt,
	mn_sanct_g = cradleAt,
	mn_sanct = function(g, x: number, y: number)
		g.s.sanct = { x = x, y = y } -- (그리는 것은 걸린 버프를 본다 — drawBack · draw)
	end,
	mn_guard = function(g, _x: number, _y: number, left: number)
		guardOn(g, left)
	end,
}
return mooni
