--!strict
-- 스토리 보스의 패턴에서 서버(sim/room.luau의 stepBoss)와 화면(client/lune/bossView.luau · mobsView.luau)이 똑같이 세야 하는 것 — 자리와 시간.
--  서버는 「지금 무슨 패턴의 어느 때인가」(상태 · 패턴의 차례 · 흐른 시간 · 겨눈 자리 · 연속기)만 보낸다. 표시된 자리들이 어디인지, 뛰어오른 몸이 지금 얼마나 떠 있는지는 양쪽이 여기서 같은 식으로 센다.
--  자료 = data/combat.generated.luau의 mobs[보스].story.patterns(공방 design/bosses.js의 STORYBOSS_NEXT) · 시험 탭 luneTab.js의 stepStory · beginPattern과 같은 셈이다.
local BossPat = {}

local WALL = 32 -- 방의 양 끝(벽 두 칸)

-- 방의 안쪽(가로): 표시된 자리들이 놓이는 범위
function BossPat.bounds(scene): (number, number)
	return WALL, scene.w * 16 - WALL
end

-- 예고 · 굳어 있는 시간: 연속기(chain) 안에서는 quick배로 줄어든다(굳는 시간은 0.25초 아래로 줄지 않는다 · 내달리기는 굳는 시간이 없다)
function BossPat.tell(p, quick: number?): number
	return p.tell * (quick or 1)
end
function BossPat.act(p, quick: number?): number
	return if p.dash then 0 else math.max(0.25, p.act * (quick or 1))
end

-- 표시된 자리들(spots): { { x, wait } … } — wait = 예고가 끝난 뒤 그 자리가 터지기까지 더 기다리는 시간(초)
--  aim = 'grid': 방 전체에 gap 간격 — 짝수 자리는 바로, 홀수 자리는 lag초 뒤(두 번에 나눠 터진다. 자리를 바꿔 서서 피한다)
--  aim = 'hero': 겨눈 사람의 발밑(aim — 방 안으로 당긴다)과 그 좌우 spread 간격으로 n곳 — 하나씩 0.07초 간격으로 떨어진다
--  aim = 'perch': 'hero'와 같은 자리들 — 다만 바닥이 아니라 겨눈 사람이 선 발판의 높이에서 터진다(높이는 서버가 정해 보낸다 — 2026-12-02 성벽 거인 · 쇠사슬 간수)
--  aim = 'row': 보스(from)의 앞(dir)으로 start에서 gap 간격으로 n곳 — 가까운 것부터 lag초씩 늦게 터진다(폭탄 깔기 — 불씨 도둑 두목 2026-10-28 · 터진 자리로 건너간다)
function BossPat.spots(p, aim: number, lo: number, hi: number, from: number?, dir: number?): { { number } }
	local sp = p.spots
	local list = {}
	if sp.aim == "each" or sp.aim == "far" or sp.aim == "rand" then
		return list -- 사람마다 · 가장 먼 사람 · 방 곳곳(용암 거인 — 2026-11-04): 서버의 sim/lavagim.luau가 고르고 화면에 Gim "spots"로 보낸다
	end
	if sp.aim == "row" then
		for i = 0, sp.n - 1 do
			local x = (from or aim) + (dir or 1) * (sp.start + i * sp.gap)
			if x > lo + sp.r and x < hi - sp.r then
				table.insert(list, { x, i * sp.lag })
			end
		end
	elseif sp.aim == "grid" then
		local x, n = lo + sp.gap / 2, 0
		while x <= hi - sp.r do
			table.insert(list, { x, if n % 2 == 1 then sp.lag else 0 })
			x += sp.gap
			n += 1
		end
	else
		local base = math.clamp(aim, lo + sp.r, hi - sp.r)
		table.insert(list, { base, 0 })
		local n = 1
		while #list < sp.n and n < 12 do
			local sx = base + (if n % 2 == 1 then 1 else -1) * math.ceil(n / 2) * sp.spread
			if sx > lo + sp.r and sx < hi - sp.r then
				table.insert(list, { sx, 0.07 * #list })
			end
			n += 1
		end
	end
	return list
end

-- 사람마다 · 가장 먼 사람 · 방 곳곳의 자리(spots.aim each · far · rand)를 고른다: { { x, 기다림, 그 사람의 발 높이? } } — 화면에도 그대로 보낸다(방 Room:bossBegin의 gimQ "spots")
--  (2026-12-02 사용자 "보스 공격들 실제판정이랑 보이는경고장판이랑 일치안할텐데" → 점검: 그 전에는 용암 거인(sim/lavagim.luau Gim.spots)만 이 자리를 골랐다 —
--   종지기 「자명종」 · 묵은 세머리 「뒤 머리의 불덩이」 · 「하늘의 숨」 · 잠든 첫 용 「수정 비」 · 「물기둥」은 몸짓 · 이펙트만 나오고 장판도 판정도 없었다. 셈은 용암 거인의 것과 같다)
function BossPat.pick(p, mob, heroes, rng, lo: number, hi: number): { { number } }?
	local sp = p.spots
	local list = {}
	if sp.aim == "each" then
		local n = 0
		for _, h in heroes or {} do
			if h.alive then
				table.insert(list, { math.clamp(h.x, lo + sp.r, hi - sp.r), n * (sp.lag or 0), h.y })
				n += 1
			end
		end
	elseif sp.aim == "far" then
		local best, bd = nil, -1
		for _, h in heroes or {} do
			if h.alive and math.abs(h.x - mob.x) > bd then
				best, bd = h, math.abs(h.x - mob.x)
			end
		end
		if best then
			table.insert(list, { math.clamp(best.x, lo + sp.r, hi - sp.r), 0, best.y })
		end
	elseif sp.aim == "rand" then
		-- mine = n개 가운데 하나씩은 살아 있는 사람마다 그 발밑에(먼저 떨어진다 — 기다림 0) · 남은 것은 방 곳곳(2026-12-11 S712 얼어붙은 검은 발톱 「고드름 비」 —
		--  얼음 가시밭을 몸 둘레 200으로 줄이자 보스 등 뒤의 벽 곁(859)이 120초 동안 패턴이 하나도 닿지 않는 자리가 되었다(시험 238): 그 자리에도 예고를 보고 비키면 되는 고드름 하나)
		local mine = 0
		if sp.mine then
			for _, h in heroes or {} do
				if h.alive and mine < sp.n then
					table.insert(list, { math.clamp(h.x, lo + sp.r, hi - sp.r), 0, h.y })
					mine += 1
				end
			end
		end
		for i = mine + 1, sp.n do
			table.insert(list, { rng:NextNumber(lo + sp.r, hi - sp.r), if i > sp.n / 2 then (sp.lag or 0) else 0 })
		end
	else
		return nil
	end
	return list
end

-- (x, y) 아래에서 처음 만나는 발판 · 땅의 윗면(도트 — 칸 16점: "=" 발판 · "#" 막힌 칸). 겨눈 사람이 뛰어오른 중이어도 그 사람이 내려설 발판의 높이에서 터지게(spots.aim perch — 2026-12-02)
--  몸 너비(가운데 ±5점 — physics.luau가 발밑을 보는 너비 그대로)의 칸을 모두 본다: 발판 끝에 몸 가운데가 허공에 걸쳐 서 있어도 그 발판(2026-12-02 전면 점검)
BossPat.BODY_HALF = 5
function BossPat.floorBelow(scene, x: number, y: number): number
	local h = BossPat.BODY_HALF
	local tx0, tx1 = math.floor((x - h) / 16), math.floor((x + h - 1) / 16)
	for ty = math.max(0, math.floor(y / 16)), scene.h - 1 do
		local row = scene.rows[ty + 1]
		for tx = tx0, tx1 do
			local c = if row and tx >= 0 and tx < scene.w then string.sub(row, tx + 1, tx + 1) else "#"
			if c == "#" or c == "=" then
				return ty * 16
			end
		end
	end
	return scene.h * 16
end

-- 땅에 놓는 것(달 수정 · 치유의 샘)이 설 높이(2026-12-13 S743): 뛰는 동안 놓아도 발밑의 땅 · 발판 위에 선다 — 전에는 뛰어 있던 그 높이에 뜬 채 60초(샘 20초)를 있었다.
--  발밑이 뚫렸거나 땅이 SETTLE점보다 아래면(바람 기둥 · 높은 맵) 그 높이 그대로
BossPat.SETTLE = 240
function BossPat.settleY(scene, x: number, y: number): number
	if not scene or not scene.rows then
		return y
	end
	local f = BossPat.floorBelow(scene, x, y)
	return if f - y <= BossPat.SETTLE and f < scene.h * 16 then f else y
end

-- 도약(leap): 뛰어오른 뒤 t초째에 몸이 바닥에서 떠 있는 높이(포물선 — time초에 내려앉는다)
-- 하늘로 솟은 보스의 높이(풀려난 검은 날개의 「폭풍의 눈」 — 2026-12-11 S719 · sim/winggim.luau): soar = rise초에 걸쳐 SOAR_UP까지(점점 빠르게 — 화면 위 150 밖으로 나간다) ·
--  crash = 눈의 자리에서 fall초에 걸쳐 떨어진다(점점 빠르게) · 그 밖은 0. 화면(mobsView)만 쓴다 — 서버는 솟은 동안 맞지 않게만 한다
BossPat.SOAR_UP = 240
function BossPat.soarAlt(state: string, t: number, rise: number, fall: number): number
	if state == "soar" then
		local k = math.clamp(t / math.max(0.05, rise), 0, 1)
		return BossPat.SOAR_UP * k * k
	elseif state == "crash" and t < fall then
		local k = math.clamp(t / math.max(0.05, fall), 0, 1)
		return BossPat.SOAR_UP * (1 - k * k)
	end
	return 0
end

function BossPat.leapAlt(p, t: number): number
	local L = p.leap
	if not L or t >= L.time then
		return 0
	end
	local k = math.clamp(t / L.time, 0, 1)
	return L.peak * 4 * k * (1 - k)
end

-- 도약이 내려앉는 자리(몸의 가운데): 겨눈 자리 aim에서 돌망치가 떨어지는 거리(leap.aim)만큼 못 미친 데 — 보스가 움직이는 범위 [a, b] 안. 보는 쪽도 돌려준다
--  leap.back(2026-10-27 그림자 사수 「물러서기」): 겨눈 자리에서 멀어지는 쪽으로 back만큼(보는 쪽은 겨눈 쪽 그대로 — 내려앉아 곧바로 쏜다)
function BossPat.leapTo(p, x: number, dir: number, aim: number, a: number, b: number): (number, number)
	local d = if aim > x then 1 elseif aim < x then -1 else dir
	if p.leap.back then
		return math.clamp(x - d * p.leap.back, a, b), d
	end
	return math.clamp(aim - d * p.leap.aim, a, b), d
end

-- 물결(wave)이 떠나는 쪽들과 차례: { { dir, wait } … } — dir = 'front'면 보는 쪽으로만 · n개를 gap초 간격으로
function BossPat.waves(p, dir: number): { { number } }
	local W = p.wave
	local list = {}
	for n = 0, (W.n or 1) - 1 do
		if W.dir == "front" then
			table.insert(list, { dir, n * (W.gap or 0) })
		else
			table.insert(list, { -1, n * (W.gap or 0) })
			table.insert(list, { 1, n * (W.gap or 0) })
		end
	end
	return list
end

return BossPat
