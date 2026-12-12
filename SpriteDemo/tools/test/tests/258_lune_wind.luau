-- 「달의 계승자」 — 바람(shared/lune/sim/wind.luau · physics.luau · 10지역 바람개비 마을 r10t — 2026-12-10 S700):
--  사용자: "마을에서 바람타고 다니는 재미있는 요소들도 만들고" · "위로 높은 새로운 방식의 마을(날개 · 날기)".
--  바람개비 마을 = 네 층(1층 36줄 · 2층 28줄 · 3층 20줄 · 4층 10줄 — 공방 design/maps.js의 r10t · 2026-12-10 S706: 42 · 32 · 22 · 10에서 좁혔다) · 바람 기둥 셋 · 튀는 구름 둘 · 날개 발판 둘.
--  여기서 보는 것: ① 장면의 바람 ② 바람 기둥(풍구 위에서 뛰면 탄다 · 서기만 해서는 · 지나가기만 해서는 · 위에서 내려와서는 타지 않는다)
--   ③ 튀는 구름(뛰기를 누르고 있으면 더 높이) ④ 날개 발판(정해진 곳에 내려선다) ⑤ 화살표만 따라가도 모든 문 · 주민에 닿고 돌아온다 ⑥ 서버의 이동 몫
--   ⑦ 10지역 세로 사냥터 열하나(2026-12-10 S701 — 공방 maps.js skyVert: 네 층 26 · 19 · 12 · 5줄(2026-12-10 S706 — 전에는 32 · 23 · 14 · 5) · 바람 기둥 셋 · 튀는 구름 하나):
--     기둥마다 서기만 해서는 안 타고 뛰면 꼭대기에 선다 · 구름이 튄다 · 화살표만 따라가도 모든 문과 몬스터의 자리에 닿고 돌아온다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local G = req("ReplicatedStorage/shared/lune/config/game")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local Wind = req("ReplicatedStorage/shared/lune/sim/wind")
local Mesh = req("ReplicatedStorage/shared/lune/ui/naviMesh")
local Navi = req("ReplicatedStorage/shared/lune/ui/navi")
local T = G.TILE
local W = COMBAT.rules.wind
local DT = 1 / 60

local sc = SCENES.scenes.r10t
local mapId = "r10t" -- ⑦에서 10지역 세로 사냥터로 바꿔 끼운다(아래 함수들이 이 둘을 쓴다)
expect(sc ~= nil and sc.tall == true and sc.h == 40, "바람개비 마을은 높은 맵이다(40줄 — 2026-12-10 S706: 46에서 층 사이를 좁혔다)")

-- ① 장면의 바람
local lifts, clouds, pads = {}, {}, {}
for _, w in sc.winds or {} do
	if w.k == "lift" then
		table.insert(lifts, w)
	elseif w.k == "cloud" then
		table.insert(clouds, w)
	elseif w.k == "pad" then
		table.insert(pads, w)
	end
	expect(w.zone ~= nil and #w.zone == 4, "바람마다 서버가 보는 넓이가 있다 " .. w.k)
end
eq(#lifts, 3, "바람 기둥 셋(1 → 2층 · 2 → 3층 · 3 → 4층)")
eq(#clouds, 2, "튀는 구름 둘")
eq(#pads, 2, "날개 발판 둘(1층 ↔ 4층)")

local function body(x: number, y: number)
	return { x = x, y = y, vx = 0, vy = 0, ground = true, air = 0 }
end
-- n걸음 걷는다(input 그대로) · 땅에 닿을 때까지가 아니라 정해진 걸음 수
local function run(b, input, steps: number)
	for _ = 1, steps do
		P.step(sc, b, input, DT)
		input.jump = false
	end
end
-- 땅에 닿을 때까지(최대 secs초): 닿았으면 true · 그동안 바람 기둥을 탔는지 · 가장 높이 간 y
local function untilGround(b, input, secs: number): (boolean, boolean, number)
	local rode, top = false, b.y
	for _ = 1, math.floor(secs * 60) do
		P.step(sc, b, input, DT)
		input.jump = false
		rode = rode or b.lift ~= nil
		top = math.min(top, b.y)
		if b.ground then
			return true, rode, top
		end
	end
	return false, rode, top
end

-- ② 바람 기둥
for i, l in lifts do
	local cx = (l.x1 + l.x2) / 2
	local b = body(cx, l.bottom)
	run(b, { mx = 0 }, 60)
	expect(b.ground and b.lift == nil and b.y == l.bottom, ("기둥 %d: 풍구 위에 서 있기만 하면 타지 않는다"):format(i))
	local landed, rode = untilGround(b, { mx = 0, jump = true }, 1)
	-- (뛰어 올라 기둥에 잡힌 뒤 꼭대기에서 튕겨 나와 얇은 발판에 내려선다 — 첫 1초 안에는 아직 안 닿을 수 있다)
	if not landed then
		landed = untilGround(b, { mx = 0 }, 4)
	end
	expect(rode, ("기둥 %d: 풍구 위에서 뛰면 탄다"):format(i))
	expect(landed and math.abs(b.y - l.top) < 0.5, ("기둥 %d: 꼭대기(%d)의 발판에 내려선다 — 선 곳 %d"):format(i, l.top, b.y))
	-- 위에서 하단 점프로 내려오면: 풍구 위에 내려서고, 다시 끌려 올라가지 않는다
	local d = body(cx, l.top)
	local dl, drode = untilGround(d, { mx = 0, jump = true, down = true }, 4)
	expect(dl and not drode and math.abs(d.y - l.bottom) < 0.5, ("기둥 %d: 꼭대기에서 하단 점프 → 바닥으로 내려온다(끌려 올라가지 않는다)"):format(i))
	run(d, { mx = 0 }, 60)
	expect(d.ground and d.lift == nil and math.abs(d.y - l.bottom) < 0.5, ("기둥 %d: 내려와 선 뒤에도 그대로 서 있다"):format(i))
	-- 걸어서 지나가기만 하면 타지 않는다(풍구를 길에 둔다)
	local walk = body(l.x1 - 24, l.bottom)
	local caught = false
	for _ = 1, 60 do
		P.step(sc, walk, { mx = 1 }, DT)
		caught = caught or walk.lift ~= nil
	end
	expect(not caught and walk.ground and walk.x > l.x2, ("기둥 %d: 걸어서 지나가면 타지 않는다"):format(i))
	-- 쓰러짐 · 대화 · 장면 동안(calm)은 바람이 잡지 않는다
	local c = body(cx, l.bottom)
	P.step(sc, c, { mx = 0, jump = true }, DT)
	for _ = 1, 30 do
		P.step(sc, c, { mx = 0, calm = true }, DT)
	end
	expect(c.lift == nil, ("기둥 %d: 대화 · 장면 동안은 타고 있던 기둥도 놓는다"):format(i))
end

-- ③ 튀는 구름
for i, w in clouds do
	local cx = (w.x1 + w.x2) / 2
	local b = body(cx, w.y - 40)
	b.ground = false
	local was = b.bounced or 0
	for _ = 1, 120 do
		P.step(sc, b, { mx = 0 }, DT)
		if (b.bounced or 0) ~= was then
			break
		end
	end
	expect((b.bounced or 0) == was + 1, ("구름 %d: 내려서면 튕긴다"):format(i))
	local top = b.y
	for _ = 1, 90 do
		P.step(sc, b, { mx = 0 }, DT)
		top = math.min(top, b.y)
	end
	local rise = w.y - top
	expect(rise > 100 and rise < 130, ("구름 %d: 그냥 튀면 %d점 오른다(기대 114쯤)"):format(i, rise))
	local h = body(cx, w.y - 40)
	h.ground = false
	local hw = h.bounced or 0
	for _ = 1, 120 do
		P.step(sc, h, { mx = 0, hold = true }, DT)
		if (h.bounced or 0) ~= hw then
			break
		end
	end
	local htop = h.y
	for _ = 1, 90 do
		P.step(sc, h, { mx = 0, hold = true }, DT)
		htop = math.min(htop, h.y)
	end
	expect(w.y - htop > 150, ("구름 %d: 뛰기를 누르고 있으면 더 높이(%d점 — 기대 171쯤)"):format(i, w.y - htop))
	-- ↓를 누르고 있어도 튄다(2026-12-13 S741 — 사용자 "구름에서 아래키누르면 안튀고" · 전에는 그 위에 섰다). 대화 · 장면 · 쓰러진 동안(calm)은 선다 · 지나 내려가기는 시험 280
	local s = body(cx, w.y)
	run(s, { mx = 0, down = true }, 30)
	expect((s.bounced or 0) >= 1 and not s.ground, ("구름 %d: ↓를 누르고 있어도 튄다"):format(i))
	local c = body(cx, w.y)
	run(c, { mx = 0, calm = true }, 30)
	expect(c.ground and math.abs(c.y - w.y) < 0.5, ("구름 %d: 대화 · 장면 동안은 그 위에 선다"):format(i))
end

-- ④ 날개 발판: 그 위에서 ↑ → 정해진 곳에 내려선다 · 발판 밖에서는 날지 않는다
for i, w in pads do
	local b = body((w.x1 + w.x2) / 2, w.y)
	expect(Wind.padAt(sc, b) ~= nil, ("발판 %d: 그 위에 서면 날개 발판이다(폰의 단추 「날아가기」)"):format(i))
	expect(Wind.launch(sc, b) ~= nil, ("발판 %d: ↑ = 난다"):format(i))
	local landed = untilGround(b, { mx = 0 }, 5)
	expect(landed and math.abs(b.x - w.tx) <= 8 and math.abs(b.y - w.ty) < 0.5, ("발판 %d: (%d, %d)에 내려선다 — 선 곳 (%d, %d)"):format(i, w.tx, w.ty, b.x, b.y))
	expect(b.fly == nil, ("발판 %d: 내려서면 날기가 끝난다"):format(i))
	local off = body(w.x1 - 20, w.y)
	expect(Wind.padAt(sc, off) == nil, ("발판 %d: 발판 밖에서는 아니다"):format(i))
end
-- 날개 발판 둘은 1층과 4층을 잇는다
do
	local rows = {}
	for _, w in pads do
		rows[math.floor(w.y / T + 0.5)] = w.ty
	end
	expect(rows[35] ~= nil and rows[9] ~= nil, "날개 발판: 1층(35줄 — 땅 위 한 칸) · 4층(9줄)")
end

-- ⑤ 화살표만 따라가도 모든 문 · 주민에 닿는다(시작 자리에서 가고 · 거기서 시작 자리로 돌아온다 — 시험 39의 follow와 같은 식)
local function follow(x: number, y: number, tx: number, ty: number): (boolean, string?)
	local b = body(x, y)
	local input = { mx = 0 }
	for _ = 1, 60 * 90 do
		if b.ground then
			local edge = Mesh.route(mapId, b.x, b.y, tx, ty)
			if edge == nil then
				return false, ("길이 없다(%d, %d)"):format(b.x, b.y)
			elseif edge == "same" then
				if math.abs(tx - b.x) <= Navi.NEAR_X then
					return true, nil
				end
				input.mx = if tx < b.x then -1 else 1
			elseif edge.kind == "walk" then
				input.mx = edge.dir
			elseif not Mesh.at(edge, b.x) then
				input.mx = if edge.x < b.x then -1 else 1
			else
				local lx, ly = Mesh.try(sc, b.x, b.y, { kind = edge.kind, jump = edge.kind == "jump", down = edge.kind == "drop", double = edge.double, dir = edge.dir, hold = edge.hold })
				if not lx then
					return false, ("뛸 자리(%d, %d)에서 그 움직임이 안 된다(%s)"):format(b.x, b.y, edge.kind)
				end
				b.x, b.y, b.vx, b.vy, b.ground, b.lift, b.fly = lx, ly, 0, 0, true, nil, nil
				continue
			end
		end
		P.step(sc, b, input, DT)
	end
	return false, "시간이 다 됐다"
end
expect(Mesh.work("r10t"), "바람개비 마을을 다 쟀다")
local sx, sy = sc.spawn.x, sc.spawn.y
local goals = {}
for _, p in sc.portals or {} do
	table.insert(goals, { "문 " .. p.to, p.x, p.y })
end
for _, n in sc.npcs or {} do
	table.insert(goals, { "주민 " .. n.id, n.x, n.y })
end
expect(#goals >= 8, "문 넷 · 주민 넷 넘게")
for _, g in goals do
	local ok, why = follow(sx, sy, g[2], g[3])
	expect(ok, ("시작 자리 → %s (%d, %d) — %s"):format(g[1], g[2], g[3], why or ""))
	local back, why2 = follow(g[2], g[3], sx, sy)
	expect(back, ("%s → 시작 자리 — %s"):format(g[1], why2 or ""))
end

-- ⑥ 서버의 이동 몫: 바람의 넓이 안에서 옮긴 것은 세지 않는다(world.luau onMove) · 넓이 밖은 센다
for i, l in lifts do
	local cx = (l.x1 + l.x2) / 2
	expect(Wind.within(sc, cx, l.bottom, cx, l.top + 20), ("기둥 %d: 바닥 → 꼭대기 곁은 바람의 넓이 안"):format(i))
	expect(not Wind.within(sc, cx, l.bottom, cx + 200, l.bottom), ("기둥 %d: 옆으로 200점은 넓이 밖"):format(i))
end
for i, w in pads do
	local x0 = (w.x1 + w.x2) / 2
	expect(Wind.within(sc, x0, w.y, w.tx, w.ty), ("발판 %d: 날아가는 길 전체가 넓이 안"):format(i))
end
eq(W.rise, 150, "기둥의 오르는 빠르기(공방 combat.js의 wind)")

-- ⑧ 하단 점프(2026-12-10 S706 — 사용자 "구름군도 사냥터 … 하단점프 가능하게하기 / 마을도 마찬가지, 지금 아래에 땅이있는데도 하단점프가 안되는현상이 있음"):
--  섬(2 · 3 · 4층)의 윗줄은 얇은 발판(=) · 그 밑은 빈 칸 — 윗줄(열 칸 넘게 이어진 = )의 가운데에서 ↓ + 점프를 누르면 섬을 지나 아래층(또는 1층)에 내려선다
local function dropAll(label: string)
	local n = 0
	for y, row in sc.rows do
		local x = 1
		while x <= #row do
			if string.sub(row, x, x) == "=" then
				local x0 = x
				while x <= #row and string.sub(row, x, x) == "=" do
					x += 1
				end
				if x - x0 >= 10 then
					n += 1
					local cx = ((x0 - 1) + (x - x0) / 2) * T
					local b = body(cx, (y - 1) * T)
					local landed = untilGround(b, { mx = 0, down = true, jump = true }, 3)
					local under = sc.rows[math.floor(b.y / T) + 1]
					local k = under and string.sub(under, math.floor(cx / T) + 1, math.floor(cx / T) + 1)
					expect(landed and b.y > (y - 1) * T + T and (k == "#" or k == "="), ("%s: %d줄 섬(%d ~ %d칸)에서 ↓ + 점프 → 아래층에 내려선다(선 곳 %d줄)"):format(label, y - 1, x0 - 1, x - 2, math.floor(b.y / T)))
				end
			else
				x += 1
			end
		end
	end
	return n
end
expect(dropAll("바람개비 마을") == 3, "바람개비 마을: 하단 점프로 내려갈 섬 셋(2 · 3 · 4층)")

-- ⑦ 10지역 세로 사냥터(2026-12-10 S701)
local HUNTS = { "r10a1", "r10a2", "r10a3", "r10b1", "r10b2", "r10b3", "r10c1", "r10c2", "r10d1", "r10d2", "r10d3" }
for _, id in HUNTS do
	sc, mapId = SCENES.scenes[id], id
	expect(sc ~= nil and sc.tall == true and sc.h == 30, id .. ": 세로 맵(30줄 — 2026-12-10 S706: 36에서 층 사이를 좁혔다)")
	if not sc then
		continue
	end
	local ls, cs = {}, {}
	for _, w in sc.winds or {} do
		if w.k == "lift" then
			table.insert(ls, w)
		elseif w.k == "cloud" then
			table.insert(cs, w)
		end
	end
	eq(#ls, 3, id .. ": 바람 기둥 셋(1 → 2층 · 2 → 3층 · 3 → 4층)")
	eq(#cs, 1, id .. ": 튀는 구름 하나(2 → 3층)")
	for i, l in ls do
		local cx = (l.x1 + l.x2) / 2
		local b = body(cx, l.bottom)
		run(b, { mx = 0 }, 60)
		expect(b.ground and b.lift == nil and b.y == l.bottom, ("%s 기둥 %d: 서 있기만 하면 타지 않는다"):format(id, i))
		local landed, rode = untilGround(b, { mx = 0, jump = true }, 1)
		if not landed then
			landed = untilGround(b, { mx = 0 }, 4)
		end
		expect(rode and landed and math.abs(b.y - l.top) < 0.5, ("%s 기둥 %d: 뛰면 타고 꼭대기(%d)에 선다 — 선 곳 %d"):format(id, i, l.top, b.y))
	end
	for i, w in cs do
		local b = body((w.x1 + w.x2) / 2, w.y - 40)
		b.ground = false
		local top = b.y
		for _ = 1, 200 do
			P.step(sc, b, { mx = 0 }, DT)
			top = math.min(top, b.y)
		end
		expect((b.bounced or 0) >= 1 and w.y - top > 100, ("%s 구름 %d: 튄다(%d점)"):format(id, i, w.y - top))
	end
	expect(dropAll(id) == 3, id .. ": 하단 점프로 내려갈 섬 셋(2 · 3 · 4층)")
	expect(Mesh.work(id), id .. ": 다 쟀다")
	local x0, y0 = sc.spawn.x, sc.spawn.y
	local gs = {}
	for _, p in sc.portals or {} do
		table.insert(gs, { "문 " .. p.to, p.x, p.y })
	end
	for k, m in sc.mobs or {} do
		table.insert(gs, { ("몬스터 %d"):format(k), m.x, m.y })
	end
	expect(#gs >= 9, id .. ": 문 · 몬스터 자리 아홉 넘게")
	for _, g in gs do
		local ok, why = follow(x0, y0, g[2], g[3])
		expect(ok, ("%s: 시작 자리 → %s (%d, %d) — %s"):format(id, g[1], g[2], g[3], why or ""))
		local back, why2 = follow(g[2], g[3], x0, y0)
		expect(back, ("%s: %s → 시작 자리 — %s"):format(id, g[1], why2 or ""))
	end
end
