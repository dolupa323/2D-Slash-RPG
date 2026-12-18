-- 루돌프 레이싱 — 혼자 달리는 미니게임(2026-12-09 S686 사용자: "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어").
--  (2026-12-08 S680에는 여럿이 고리 코스를 세 바퀴 도는 레이스였다 — 그 셈은 이 파일에서 뺐다)
--  셈만 한다(화면을 모른다 — 서버 server/lune/modules/raceGame.luau · 화면 client/lune/raceView.luau · 시험 252 · 253이 같이 쓴다).
--  수 = 공방 design/winter.js의 WINTER.xmas.race(winter.generated의 xmas.race).
--  길: 판마다 서버가 준 씨앗(seed)으로 발판 · 틈 · 장애물 · 아이템을 앞으로 지어 나간다(Race.course · Race.grow — 같은 씨앗이면 어디서나 같은 길).
--   틈과 장애물은 지을 때 「잘 뛴 사람」(ghost — 진짜 셈과 같은 몸놀림)으로 한 번 뛰어 보고, 넘지 못하면 틈을 줄인다 — 넘을 수 없는 길은 없다.
--   눈송이는 그 뛴 줄을 따라 놓인다(쿠키런의 젤리처럼 — 어디서 뛰면 되는지 보인다).
--  달리기: 1초에 hz번 셈한다(Race.tick). 누름 = 1(누름) · 2(뗌) — 화면은 몇 번째 셈에 눌렀는지 적어 두었다가 끝에 서버로 보내고(Race.encode),
--   서버는 같은 씨앗 · 같은 기록으로 처음부터 다시 달려(Race.run) 점수를 정한다. 셈은 + - * / 와 floor만 쓴다(어디서나 같은 수).
--  좌표 = 화면의 점(보이는 판 192 x 108 — 아래로 갈수록 y가 크다) · x = 달린 거리(점). 몸 = 발밑 가운데(x, y)
local WN = require(script.Parent.Parent.data["winter.generated"])
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local Race = {}
local D = WN.xmas.race
local C = D.course
Race.DATA = D
Race.WORDS = D.words
local HZ = D.hz
local DT = 1 / HZ
Race.HZ = HZ
Race.DT = DT
local HW = D.body.w / 2 -- 몸의 반 폭
local BH = D.body.h -- 몸의 키
local FOOT = 3 -- 발판에 서는 폭(가운데에서 좌우 — 발판 끝에 발끝만 걸쳐도 선다)
local HOLD = math.floor(D.hold.t * HZ + 0.5) -- 길게 누를 수 있는 셈 수
local COYOTE = math.floor(D.coyote * HZ + 0.5)
Race.AHEAD = 420 -- 몸 앞으로 이만큼은 길을 지어 둔다(보이는 판 192 + 넉넉히)

-- ---------- 씨앗의 수(MINSTD — 정수만: 48271 x 2147483646 < 2^53) ----------
local MOD = 2147483647
local function rnd(c): number -- 0 이상 1 미만
	c.s = (c.s * 48271) % MOD
	return (c.s - 1) / (MOD - 1)
end
function Race.seed(n: number): number -- 서버가 뽑은 아무 수 → 씨앗(1 ~ MOD-1)
	local s = math.floor(math.abs(n)) % (MOD - 1)
	return s + 1
end
local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end
local function clamp(v: number, lo: number, hi: number): number
	return if v < lo then lo elseif v > hi then hi else v
end

-- 그 자리(달린 거리)의 빠르기(점/초)
function Race.speedAt(x: number): number
	local S = D.speed
	return S.start + (S.max - S.start) * clamp(x / S.ramp, 0, 1)
end
-- 그 자리의 어려움(0 ~ 1)
local function hardAt(x: number): number
	return clamp(x / C.hard, 0, 1)
end

-- ---------- 몸놀림(진짜 달리기 · 길을 지을 때의 ghost가 같이 쓴다) ----------
-- 누름: 땅(또는 발판 끝을 막 지난 coyote 동안)이면 뛰고, 공중이면 한 번 더(두 번까지)
--  돌려주는 것 = 정말 뛰었는가(두 번 뛴 뒤의 누름은 뛰지 않는다 — 화면의 뛰는 소리만 쓴다: 2026-12-09 S693)
local function press(st): boolean
	local jumped = true
	if st.ground or st.coyote > 0 then
		st.vy = -D.jump
		st.ground = false
		st.air = 1
		st.hold = HOLD
		st.coyote = 0
	elseif st.air < 2 then
		st.vy = -D.jump2
		st.air = 2
		st.hold = 0
	else
		jumped = false
	end
	st.holding = true
	return jumped
end
-- 한 셈의 몸놀림(가로 · 세로 · 발판에 서기 · 벽): plats = 지은 발판들(st.pi = 지금 발판의 번호)
local function move(st, plats)
	local v = Race.speedAt(st.x)
	local x0 = st.x
	local nx = x0 + v * DT
	-- 다음 발판의 벽: 발이 그 윗면보다 아래에 있으면 지나가지 못한다(틈에 빠졌다 — 그대로 떨어진다).
	--  서는 폭(FOOT)과 같은 자리에서 본다 — 벽을 지난 몸은 늘 그 발판 위에 내려설 수 있다(조금 아래로 걸쳐 지나도 윗면으로 올려 세운다)
	local np = plats[st.pi + 1]
	if np and st.y > np.top + 2 and x0 + FOOT <= np.x0 and nx + FOOT > np.x0 then
		nx = np.x0 - FOOT
		st.wall = true
	end
	st.x = nx
	while plats[st.pi + 1] and plats[st.pi + 1].x0 <= st.x + FOOT do
		st.pi += 1
	end
	-- 세로: 누르고 있는 동안(hold 셈까지 · 오르는 동안)은 중력이 약하다 — 길게 누르면 높이 뛴다
	local g = D.gravity
	if st.holding and st.hold > 0 and st.vy < 0 then
		g = D.gravity * D.hold.g
	end
	if st.hold > 0 then
		st.hold -= 1
	end
	local yPrev = st.y
	if not st.ground then
		st.vy += g * DT
		st.y += st.vy * DT
	end
	local p = plats[st.pi]
	local on = p ~= nil and st.x + FOOT > p.x0 and st.x - FOOT < p.x1
	if st.ground then
		if not on then
			st.ground = false -- 발판 끝을 지났다(뛰지 않고) — coyote 셈 동안은 아직 땅에서 뛴다
			st.air = 1
			st.coyote = COYOTE
		end
	elseif on and st.vy >= 0 and yPrev <= p.top + 2 and st.y >= p.top then
		st.y = p.top
		st.vy = 0
		st.ground = true
		st.air = 0
		st.hold = 0
	end
	if st.coyote > 0 and not st.ground then
		st.coyote -= 1
	end
end

-- ---------- 길 ----------
-- 발판 p = { x0, x1, top, land(틈을 뛰어 내려서는 자리) } · 장애물 o = { k("snowman" · "ice" · "roof"), x(왼쪽), w, top(맨 위 y), bottom(맨 아래 y), hit } ·
-- 아이템 i = { k("flake" · "box" · "carrot" · "bell"), x, y(가운데), got }
local function obsBox(k: string): (number, number)
	local o = C.obs[k]
	return o.w, o.h
end

-- 잘 뛴 사람(ghost): from = 뛰는 발판의 번호에서 x에서 눌러(길게) · wide면 꼭대기에서 한 번 더 → 지나간 자리들 { {x, y} … } · 내려선 발판의 번호(못 내려서면 nil)
local function ghost(plats, from: number, x: number, wide: boolean, stopAt: number?)
	local g = { x = x, y = plats[from].top, vy = 0, ground = true, air = 0, hold = 0, holding = false, coyote = 0, pi = from }
	press(g)
	local path = {}
	local twice = false
	for _ = 1, HZ * 3 do
		move(g, plats)
		table.insert(path, { g.x, g.y })
		if wide and not twice and g.vy >= 0 then
			twice = true
			g.holding = false
			press(g)
		end
		if g.ground then
			return path, g.pi
		end
		if g.y > D.fall or (stopAt and g.x > stopAt) then
			break
		end
	end
	return path, nil
end

-- 뛴 줄을 따라 눈송이(flake점마다 — 몸의 가운데 높이 · 이미 있는 것과 너무 가까우면 건너뛴다)
local function arcFlakes(list, path, x0: number, x1: number)
	local nextX = x0
	for _, pt in path do
		if pt[1] >= nextX and pt[1] <= x1 then
			table.insert(list, { k = "flake", x = pt[1], y = pt[2] - BH / 2 })
			nextX = pt[1] + C.flake
		end
	end
end

-- 무게 표에서 하나(차례를 고정 — 표의 열쇠 차례는 정해져 있지 않다)
local KINDS = { "snowman", "ice", "roof", "none" }
local function pick(c): string
	local total = 0
	for _, k in KINDS do
		total += C.kinds[k] or 0
	end
	local r = rnd(c) * total
	for _, k in KINDS do
		r -= C.kinds[k] or 0
		if r < 0 then
			return k
		end
	end
	return "none"
end

-- 아이템(당근 · 방울 · 선물 상자)을 놓을 자리: want 뒤의 이 발판 위 · 장애물의 구간(busy)을 피해서 → x(없으면 nil)
local function freeX(p, busy, want: number): number?
	local x = math.max(want, p.x0 + 20)
	for _ = 1, 8 do
		local moved = false
		for _, b in busy do
			if x >= b[1] - 8 and x <= b[2] + 8 then
				x = b[2] + 10
				moved = true
			end
		end
		if not moved then
			break
		end
	end
	if x > p.x1 - 20 then
		return nil
	end
	return x
end

-- 다음 발판 하나(앞의 발판 뒤에 틈 · 높이 · 길이 → 그 위의 장애물 · 눈송이 · 아이템)
local function addPlat(c)
	local plats = c.plats
	local li = #plats
	local last = plats[li]
	local d = hardAt(last.x1)
	local v = Race.speedAt(last.x1)
	local wide = rnd(c) < lerp(C.wideOdds[1], C.wideOdds[2], d)
	local gt = if wide then lerp(C.wide[1], C.wide[2], rnd(c)) else lerp(C.gap[1], C.gap[2], rnd(c))
	local step = C.steps[1 + math.floor(rnd(c) * #C.steps)]
	local top = clamp(last.top + step, C.top[1], C.top[2])
	local len = math.floor(v * lerp(C.len[1], C.len[2], rnd(c)))
	local gap = math.floor(v * gt)
	-- 잘 뛴 사람이 넘을 수 있을 때까지 틈을 줄인다(누르는 자리 = 발판 끝에서 lead초 앞)
	local takeoff = last.x1 - math.floor(v * C.lead)
	local path, landed = nil, nil
	local p = nil
	for _ = 1, 12 do
		p = { x0 = last.x1 + gap, x1 = last.x1 + gap + len, top = top }
		plats[li + 1] = p
		path, landed = ghost(plats, li, takeoff, wide, p.x1)
		if landed == li + 1 then
			break
		end
		gap = math.floor(gap * 0.85)
		top = math.max(top, last.top) -- (높아서 못 올랐을 수도 — 앞의 발판보다 높지 않게)
	end
	assert(p and landed == li + 1, "race: gap cannot be crossed") -- (gap이 줄면 언제나 넘는다 — 시험 252)
	local landX = path[#path][1]
	p.land = landX
	p.jumpAt = takeoff -- (잘 뛴 사람이 누른 자리 · 넓은 틈이면 꼭대기에서 한 번 더 — 시험 252의 달리는 사람이 따라 한다)
	p.wide = wide
	local items = {}
	arcFlakes(items, path, takeoff, p.x0 + 200)
	-- 장애물: 내려선 뒤 land초 · 발판 앞 끝 edge[1]초 뒤부터 · 뒤 끝 edge[2]초 앞까지 · 사이 = beat초(어려울수록 좁게)
	local busy = { { takeoff, landX } } -- 눈송이를 바닥에 깔지 않는 구간(뛰는 줄이 있는 곳)
	local roofs = {} -- 고드름 천장의 구간(공중의 선물 상자를 그 안에 두지 않는다)
	local x = math.max(p.x0 + v * C.edge[1], landX + v * C.land)
	local xEnd = p.x1 - v * C.edge[2]
	while true do
		local kind = pick(c)
		local w = 0
		if kind == "roof" then
			w = if rnd(c) < 0.5 then C.roof.w[1] else C.roof.w[2]
		elseif kind ~= "none" then
			w = (obsBox(kind))
		else
			w = math.floor(v * 0.4)
		end
		if x + w > xEnd then
			break
		end
		local ox = math.floor(x)
		if kind == "roof" then
			table.insert(c.obs, { k = "roof", x = ox, w = w, top = -1000, bottom = top - C.roof.gap })
			table.insert(roofs, { ox, ox + w })
		elseif kind ~= "none" then
			local ow, oh = obsBox(kind)
			-- 넘는 줄(꼭대기가 장애물 위에 오게 누른다 — 꼭대기까지 걸리는 초 ≈ 길게 누른 뛰기)
			local apexT = D.hold.t + (D.jump - (D.gravity * D.hold.g) * D.hold.t) / D.gravity
			local tx = ox + ow / 2 - v * apexT
			table.insert(c.obs, { k = kind, x = ox, w = ow, top = top - oh, bottom = top, jumpAt = tx })
			local jumpPath = ghost(plats, li + 1, tx, false, nil)
			arcFlakes(items, jumpPath, tx, p.x1)
			table.insert(busy, { tx, jumpPath[#jumpPath][1] })
		end
		x += w + v * lerp(C.beat[1], C.beat[2], rnd(c)) * (1 - C.tight * d)
	end
	-- 바닥의 눈송이(뛰는 줄이 없는 곳 — 고드름 천장 밑에도: 뛰지 않고 지나가는 길)
	local fx = landX + C.flake
	while fx < p.x1 - 16 do
		local free = true
		for _, b in busy do
			if fx >= b[1] - 4 and fx <= b[2] + 4 then
				free = false
				break
			end
		end
		if free then
			table.insert(items, { k = "flake", x = fx, y = top - BH / 2 })
		end
		fx += C.flake
	end
	-- 아이템(정해진 사이마다 — 그 자리가 틈이면 다음 발판으로 미룬다)
	for _, k in { "carrot", "bell", "box" } do
		local want = c.next[k]
		if want <= p.x1 - 20 then
			local at = freeX(p, if k == "box" then table.move(roofs, 1, #roofs, #busy + 1, table.clone(busy)) else busy, want)
			if at then
				local y = if k == "box" then top - BH - 22 else top - 8 -- (선물 상자 = 뛰어야 닿는 높이)
				-- 그 자리의 눈송이는 뺀다(겹쳐 보이지 않게)
				for i = #items, 1, -1 do
					local it = items[i]
					if it.k == "flake" and math.abs(it.x - at) < 8 then
						table.remove(items, i)
					end
				end
				table.insert(items, { k = k, x = at, y = y })
				local r = C[k]
				c.next[k] = at + lerp(r[1], r[2], rnd(c))
			end
		end
	end
	table.sort(items, function(a, b)
		return a.x < b.x
	end)
	for _, it in items do
		table.insert(c.items, it)
	end
	c.endX = p.x1
end

-- 한 판의 길(seed = Race.seed의 씨앗)
function Race.course(seed: number)
	local S = C.start
	local c = { s = seed, plats = {}, obs = {}, items = {}, endX = 0, next = {} }
	local p = { x0 = S.x0, x1 = S.x0 + S.len, top = S.top, land = S.x0 }
	table.insert(c.plats, p)
	for x = 40, p.x1 - 16, C.flake do
		table.insert(c.items, { k = "flake", x = x, y = S.top - BH / 2 })
	end
	c.endX = p.x1
	for _, k in { "carrot", "bell", "box" } do
		c.next[k] = p.x1 + lerp(C[k][1], C[k][2], rnd(c))
	end
	return c
end
-- 지어 둔 길이 upto에 닿을 때까지 발판을 더 짓는다
function Race.grow(c, upto: number)
	while c.endX < upto do
		addPlat(c)
	end
end

-- ---------- 한 판 ----------
-- st = { c(길), t(셈 수), x, y, vy, ground, air(뛴 수), hold, holding, coyote, pi, hp, inv(안 맞는 셈), magnet(셈), pts(아이템 점수), flakes, boxes, carrots, hits, over(끝난 까닭), oi · ii(지나간 장애물 · 아이템의 번호), ev(화면만 — 줍기 · 맞음) }
function Race.new(seed: number)
	local c = Race.course(seed)
	local st = {
		c = c,
		t = 0,
		x = 0,
		y = C.start.top,
		vy = 0,
		ground = true,
		air = 0,
		hold = 0,
		holding = false,
		coyote = 0,
		pi = 1,
		hp = D.hp.max,
		inv = 0,
		magnet = 0,
		pts = 0,
		flakes = 0,
		boxes = 0,
		carrots = 0,
		hits = 0,
		over = nil :: string?,
		oi = 1,
		ii = 1,
		ev = nil :: any,
	}
	Race.grow(c, st.x + Race.AHEAD)
	return st
end

local function note(st, e)
	if st.ev then
		table.insert(st.ev, e)
	end
end

-- 한 셈(codes = 이 셈에 들어온 누름들 — 1 누름 · 2 뗌)
function Race.tick(st, codes: { number }?)
	if st.over then
		return
	end
	local c = st.c
	Race.grow(c, st.x + Race.AHEAD)
	if codes then
		for _, code in codes do
			if code == 1 then
				if press(st) then
					note(st, { k = "jump", air = st.air })
				end
			elseif code == 2 then
				st.holding = false
			end
		end
	end
	move(st, c.plats)
	st.t += 1
	local x, y = st.x, st.y
	-- 체력: 달린 초만큼 더 빨리 준다
	local secs = st.t * DT
	st.hp -= (D.hp.drain + D.hp.more * secs) * DT
	if st.inv > 0 then
		st.inv -= 1
	end
	if st.magnet > 0 then
		st.magnet -= 1
	end
	-- 장애물(몸 상자 ↔ 장애물 상자 — 장애물을 1점씩 좁혀 너그럽게): 한 장애물에는 한 번만 · 안 맞는 동안은 지나간다
	local l, r, t, b = x - HW, x + HW, y - BH, y
	while c.obs[st.oi] and c.obs[st.oi].x + c.obs[st.oi].w < l - 2 do
		st.oi += 1
	end
	local k = st.oi
	while c.obs[k] and c.obs[k].x <= r + 2 do
		local o = c.obs[k]
		if not o.hit and r > o.x + 1 and l < o.x + o.w - 1 and b > o.top + 1 and t < o.bottom - 1 then
			o.hit = true
			if st.inv <= 0 then
				st.hp -= D.hp.hit
				st.hits += 1
				st.inv = math.floor(D.hp.guard * HZ + 0.5)
				note(st, { k = "hit", o = k })
			end
		end
		k += 1
	end
	-- 아이템(방울 동안은 눈송이를 magnet점 안에서 끌어온다)
	local I = D.items
	local reach = I.reach
	local pull = if st.magnet > 0 then I.magnet else 0
	local far = math.max(reach, pull) + 8
	while c.items[st.ii] and (c.items[st.ii].got or c.items[st.ii].x < x - far - 24) do
		st.ii += 1
	end
	local cy = y - BH / 2
	k = st.ii
	while c.items[k] and c.items[k].x <= x + far + 24 do
		local it = c.items[k]
		if not it.got then
			local dx, dy = it.x - x, it.y - cy
			local near = math.abs(dx) <= HW + reach and math.abs(dy) <= BH / 2 + reach
			if not near and pull > 0 and it.k == "flake" then
				near = dx * dx + dy * dy <= pull * pull
			end
			if near then
				it.got = true
				if it.k == "flake" then
					st.pts += I.flake
					st.flakes += 1
				elseif it.k == "box" then
					st.pts += I.box
					st.boxes += 1
				elseif it.k == "carrot" then
					st.hp = math.min(D.hp.max, st.hp + I.carrot)
					st.carrots += 1
				elseif it.k == "bell" then
					st.magnet = math.floor(I.bell * HZ + 0.5)
				end
				note(st, { k = "got", i = k })
			end
		end
		k += 1
	end
	-- 끝
	if st.y > D.fall then
		st.over = "fall"
	elseif st.hp <= 0 then
		st.hp = 0
		st.over = "hp"
	elseif st.t >= D.limit * HZ then
		st.over = "limit"
	end
end

-- 잘 뛰는 사람의 손(2026-12-18 S799 — 시험 252의 달리는 사람을 여기로 옮김 · 디버그 AI도 같은 손으로 달린다): 길을 지을 때 쓴 자리
--  (발판의 jumpAt · 장애물의 jumpAt)에서 길게 누르고, 넓은 틈이면 꼭대기에서 한 번 더 · 땅에 서면 뗀다. mem = 한 판 동안의 기억({} 로 시작) ·
--  press(st) = 더 누를 때(시험). 돌려주는 것 = 이 셈에 넣을 누름(1 누름 · 2 뗌 — Race.tick의 codes)
function Race.pilot(st, mem, press: ((any) -> boolean)?): { number }
	local codes = {}
	local c = st.c
	mem.done = mem.done or {}
	if st.ground and mem.holding then
		table.insert(codes, 2)
		mem.holding, mem.twice = false, false
	end
	if st.ground then
		local np = c.plats[st.pi + 1]
		local want = np ~= nil and np.jumpAt ~= nil and st.x >= np.jumpAt
		for i = st.oi, math.min(#c.obs, st.oi + 3) do
			local o = c.obs[i]
			if o.k ~= "roof" and not mem.done[i] and o.jumpAt and st.x >= o.jumpAt and st.x < o.x + o.w then
				mem.done[i] = true
				want = true
			end
		end
		if press and press(st) then
			want = true
		end
		if want then
			table.insert(codes, 1)
			mem.holding = true
			mem.twice = not (np ~= nil and np.wide and np.jumpAt ~= nil and st.x >= np.jumpAt)
		end
	elseif mem.holding and not mem.twice and st.vy >= 0 then
		table.insert(codes, 2)
		table.insert(codes, 1)
		mem.twice = true
	end
	return codes
end

-- 달린 거리(m) · 점수
function Race.meters(st): number
	return math.floor(math.max(0, st.x) / D.meter)
end
function Race.score(st): number
	return Race.meters(st) + st.pts
end
-- 결과(서버가 정한 것 — 화면 · 보상이 쓴다)
function Race.result(st)
	return { score = Race.score(st), m = Race.meters(st), flakes = st.flakes, boxes = st.boxes, carrots = st.carrots, hits = st.hits, why = st.over or "quit", t = st.t }
end

-- ---------- 누른 기록 ----------
-- 기록 = { 셈 x 4 + 누름 } … (셈의 차례대로). 화면이 끝에 서버로 보낸다
function Race.encode(t: number, code: number): number
	return t * 4 + code
end
-- 받은 기록이 바른가(수 · 차례 · 누름의 종류 · 길이) → 바르면 true
Race.MAX_LOG = 8000
function Race.valid(log: any, n: any): boolean
	if typeof(n) ~= "number" or n ~= math.floor(n) or n < 0 or n > D.limit * HZ then
		return false
	end
	if typeof(log) ~= "table" or #log > Race.MAX_LOG then
		return false
	end
	local last = -1
	for i, e in log do
		if typeof(i) ~= "number" or typeof(e) ~= "number" or e ~= math.floor(e) or e < 0 then
			return false
		end
		local code = e % 4
		local t = (e - code) / 4
		if code < 1 or code > 2 or t < last or t > n then
			return false
		end
		last = t
	end
	return true
end
-- 처음부터 다시 달린다(서버): 기록대로 누르며 n셈까지(그 전에 끝나면 거기까지) → st
function Race.run(seed: number, log: { number }, n: number)
	local st = Race.new(seed)
	local i = 1
	local codes = {}
	while not st.over and st.t < n do
		table.clear(codes)
		while log[i] and math.floor(log[i] / 4) == st.t do
			table.insert(codes, log[i] % 4)
			i += 1
		end
		Race.tick(st, codes)
	end
	return st
end

-- ---------- 날 ----------
function Race.day(at: number): number
	return Days.dayOf(at, WN.xmas.tz)
end
-- [연, 월, 일]의 날 번호(한국 시간 — Race.day와 같은 셈)
function Race.dayAt(ymd): number
	return Days.civil(ymd[1], ymd[2], ymd[3])
end
-- 열렸나(2026-12-08 사용자 "그냥 바로열리는 추가이벤트개념으로" — D.from 0시 ~ D.to 끝 · 한국 시간)
--  at = 그 계정의 지금(관리자의 이벤트 미리 보기면 옮긴 시계 — 서버 world.luau가 준다)
function Race.on(at: number): boolean
	local day = Race.day(at)
	return day >= Race.dayAt(D.from) and day <= Race.dayAt(D.to)
end

-- ---------- 기록 · 보상 ----------
-- 계정의 기록(겨울 기록 t = acct.wn 안의 rc = { d = 한국 시간의 날 번호, n = 그날 보상을 받은 판, f = 달린 판, s = 가장 높은 점수 })
--  (2026-12-08 S680의 w(1등 수) · b(가장 빠른 기록 0.01초)는 여럿이 달리던 레이스의 것 — 읽을 때 버린다. 달린 판 f · 오늘의 판 n은 그대로 이어 센다)
local function whole(x: any, lo: number, hi: number): boolean
	return typeof(x) == "number" and x == math.floor(x) and x >= lo and x <= hi
end
function Race.rec(t)
	local r = if typeof(t.rc) == "table" then t.rc else {}
	r.d = if whole(r.d, -1, 1e7) then r.d else -1
	r.n = if whole(r.n, 0, 1000) then r.n else 0
	r.f = if whole(r.f, 0, 1e6) then r.f else 0
	r.s = if whole(r.s, 0, 1e7) then r.s else 0
	r.w, r.b = nil, nil
	t.rc = r
	return r
end
function Race.pack(r)
	if typeof(r) ~= "table" then
		return nil
	end
	return { d = r.d, n = r.n, f = r.f, s = r.s }
end
function Race.unpack(v: any)
	local r = { d = -1, n = 0, f = 0, s = 0 }
	if typeof(v) == "table" then
		r.d = if whole(v.d, -1, 1e7) then v.d else -1
		r.n = if whole(v.n, 0, 1000) then v.n else 0
		r.f = if whole(v.f, 0, 1e6) then v.f else 0
		r.s = if whole(v.s, 0, 1e7) then v.s else 0
	end
	return r
end
-- 오늘 보상을 받은 판 수(날이 바뀌었으면 0)
function Race.today(t, at: number): number
	local rc = Race.rec(t)
	return if rc.d == Race.day(at) then rc.n else 0
end
-- 한 판의 눈꽃(점수 / per · min ~ max)
function Race.coin(score: number): number
	local R = D.reward
	return clamp(math.floor(score / R.per), R.min, R.max)
end
-- 한 판의 보상: res = Race.result → (눈꽃, 새로 받을 칭호들, 까닭 "short" | "capped" | nil)
--  minM m를 못 간 판은 세지 않는다(바로 그만두기를 되풀이해 눈꽃을 받지 못하게 — 제가 정한 것).
--  달린 판 · 가장 높은 점수는 보상의 수와 상관없이 센다(칭호). 눈꽃은 하루 daily판까지
function Race.reward(t, res, at: number): (number, { string }, string?)
	local R, T = D.reward, D.titles
	if res.m < R.minM then
		return 0, {}, "short"
	end
	local rc = Race.rec(t)
	local titles = {}
	rc.f += 1
	if res.score > rc.s then
		rc.s = res.score
	end
	if rc.f >= T.runs.n then
		table.insert(titles, T.runs.id) -- (이미 가진 칭호면 서버가 건너뛴다)
	end
	if res.score >= T.score.n then
		table.insert(titles, T.score.id)
	end
	local d = Race.day(at)
	if rc.d ~= d then
		rc.d, rc.n = d, 0
	end
	if rc.n >= R.daily then
		return 0, titles, "capped"
	end
	rc.n += 1
	return Race.coin(res.score), titles, nil
end
-- 눈꽃을 주지 못했다(가방이 찼다): 그날의 판 수만 되돌린다(달린 판 · 기록은 그대로)
function Race.undo(t)
	local rc = Race.rec(t)
	rc.n = math.max(0, rc.n - 1)
end

-- ---------- 전체 순위(모든 서버 — 2026-12-09 S695 사용자 "지금 눈길질주 기록 순위 왜 서버안에서만 돌아가? 전체여야지 모든게임에서 순위를해야지") ----------
--  (전에는 서버마다의 오늘 기록 Race.boardAdd — 서버의 메모리에만 있어 서버마다 달랐고 서버가 닫히면 사라졌다)
--  순위판 = 이벤트 동안 계정(UserId)마다 가장 높은 점수(서버 raceGame.luau가 저장소의 순위판에 올리고 위에서 rank.top줄을 읽어 둔다)
--  rows = { { uid, score } … }(높은 차례 · 읽어 둔 것) — 내 새 최고를 넣는다(내 줄은 하나 · 낮아지지 않는다) → 내 자리(1부터 · top줄 밖이면 nil)
function Race.rankPut(rows, uid: number, score: number): number?
	local top = D.rank.top
	for i = #rows, 1, -1 do
		if rows[i].uid == uid then
			if rows[i].score >= score then
				score = rows[i].score
			end
			table.remove(rows, i)
		end
	end
	local at = #rows + 1
	for i, e in rows do
		if score > e.score then
			at = i
			break
		end
	end
	table.insert(rows, at, { uid = uid, score = score })
	while #rows > top do
		table.remove(rows)
	end
	return if at <= top then at else nil
end
-- 읽어 둔 줄에서 내 자리(없으면 nil)
function Race.rankOf(rows, uid: number): number?
	for i, e in rows do
		if e.uid == uid then
			return i
		end
	end
	return nil
end

return Race
