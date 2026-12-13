-- 길찾기가 맵을 아는 법 — 그 맵의 발판들과, 발판에서 발판으로 실제로 건너갈 수 있는 길(셈만 한다. 쓰는 곳: shared/lune/ui/navi.luau).
--  사용자 2026-10-13(게임 화면을 보이며): "지금 맵 이해가 없는상태로 길찾기를 구현하니까 이런일이 생기는데 지금 스크린샷을보면  올라가는 발판은 왼쪽에있는데
--   위에 있는 포탈은 오른쪽에 있으니까 오른쪽으로 가라고 화살표가 방향을 안내하잖아요 이거 말이 안되는거에요"
--  처음 것은 갈 곳의 가로 자리만 보고 왼쪽 · 오른쪽을 가리켰다(층이 다르면 가로를 먼저 맞춘 뒤 위 · 아래). 이제는:
--   ① 발판(surface): 맵의 칸(rows)에서 설 수 있는 칸이 가로로 이어진 것 하나하나(땅 · 얇은 발판 · 벽돌 위)
--   ② 건너가는 길(edge): 발판의 자리마다(여덟 점 간격) 캐릭터의 움직임(sim/physics.luau의 P.step — 게임과 같은 식)으로 실제로 뛰어 본다:
--        제자리 뛰기 · 옆으로 뛰기(방향을 누르는 시간을 달리하여) · 2단 점프 · 하단 점프 · 끝에서 걸어 떨어지기 → 다른 발판에 내려서면 그 길을 적는다
--   ③ 가는 길(route): 내가 선 발판에서 갈 곳의 발판까지 가장 빨리 가는 길(걷는 시간 + 뛰는 시간). 화살표는 그 길의 첫 걸음을 가리킨다:
--        뛸 자리까지 왼쪽 · 오른쪽 → 그 자리에 서면 위(뛴다) · 아래(하단 점프) · 옆(끝에서 내려선다 · 건너뛴다)
--  맵 하나를 다 재는 데 시간이 걸려 조금씩 나눠 잰다(Mesh.work — 다 잴 때까지는 navi가 예전의 셈으로 가리킨다).
--  바람(scene.winds — 10지역 구름 군도 · 2026-12-13 S740 사용자 "지금 바람지역 바람기구에서 길찾기 아예고장나버리는데 방향 반대로나오고 걍 개지랄을 해버리잖아"):
--   전에는 바람을 몰랐다 — 옆을 누른 채 뛰어 바람 기둥을 스쳐 가는 길이 가장 빠르다고 골라, 기둥을 지나쳐 가게 한 뒤 기둥 밖에서 「위」를 띄웠다(맵 열둘 · 길 7,395개 중 3,622개를 화살표만 보고는 못 갔다).
--   이제: 바람 기둥 = 그 안에서 제자리로 뛰어 꼭대기까지 실려 가는 길만(스쳐 가는 뜀은 길로 치지 않는다) · 튀는 구름 = 따로 된 발판(내려서면 튕긴다 — 거기서 나가는 길은 hop) ·
--   날개 발판 = ↑로 나는 길(pad — 화살표는 「들어가기」와 같은 빠른 위쪽)
local lune = script.Parent.Parent
local G = require(lune.config.game)
local SCENES = require(lune.data["scenes.generated"])
local P = require(lune.sim.physics)
local Wind = require(lune.sim.wind)

local T = G.TILE
local HALF = G.BOX_W / 2

local Mesh = {}
Mesh.DT = 1 / 60 -- 뛰어 볼 때의 한 걸음(게임과 같은 잘기)
Mesh.SPACING = 8 -- 발판 위에서 뛰어 보는 자리의 간격(도트)
Mesh.HOLDS = { 0.1, 0.2, 0.32, 0.46, 9 } -- 옆으로 뛸 때 방향을 누르고 있는 시간(초 — 9 = 내려설 때까지)
Mesh.MAX_AIR = 3 -- 이보다 오래 떠 있으면 버린다(초)
Mesh.MAX_FLY = 6 -- 날개 발판으로 나는 길은 이만큼까지(초)
Mesh.TAKE = 8 -- 뛸 자리에서 이만큼 안이면 「다 왔다 — 뛴다」(그 길의 움직임 그대로 거기서도 닿을 때 — 재는 간격과 같다: 되는 두 자리 사이는 어디서든 뛴다. 좁게 잡으면 걸어가는 동안 화살표가 옆 · 위 · 옆 · 위로 번갈아 바뀐다)
Mesh.TAKE_EDGE = 0.75 -- 뛸 수 있는 구간을 잴 때 처음 뛰어 보는 어긋남(점) — 여기서도 안 되면 그쪽은 0(뛸 자리 그 점부터) · 구간 밖에 서서 뛰라고 하지 않는다(2026-12-07 재어서 정함)
Mesh.NUDGE = 2 -- 뛸 수 있는 구간을 잴 때 이만큼씩 옆으로 옮겨 가며 그 길의 움직임 그대로 다시 뛰어 본다(TAKE까지 — 2026-12-07)
Mesh.NARROW = 3 -- 뛸 수 있는 구간이 이보다 좁은 뜀은 안내하지 않는다(걷는 한 걸음이 1.5점이다 — 그 자리에 설 수가 없다)
Mesh.NEAR_FIRST = 0.05 -- 값이 같은 길이 여럿이면(아래층 어디로든 하단 점프를 해도 걸리는 시간이 같다) 지금 선 자리에서 가까운 뜀을 고른다: 첫 걸음까지 걷는 시간에 이만큼 덤
Mesh.COST = { hop = 0.25, double = 0.2, side = 0.1, solo = 0.8, cloud = 3, tall = 0.3, steer = 2, brink = 2 } -- 길을 고를 때의 덤(초): 건너갈 때마다 · 2단 점프 · 옆으로 뛰기 · 딱 한 자리에서만 되는 뜀(조금만 어긋나도 못 간다) — 같은 값이면 쉬운 길을 고른다
--  cloud = 튀는 구름에 오르는 길(튕기는 채로 방향을 잡아야 해 어렵다 — 바람 기둥이 있으면 그쪽을 먼저) · tall = 뛰기를 누르고 있어야 하는 높은 튕김
--  steer = (바람 맵에서만) 화살표는 「위」 · 「아래」인데 옆을 누르고 있어야 닿는 길 — 제자리로 뛰거나 내려서는 길이 있으면 그쪽을 먼저
--  brink = (바람 맵에서만) 가던 쪽의 발판 끝에서 BRINK점 안에 내려서는 길 — 손을 떼기 전에 그대로 걸어 떨어진다
Mesh.BRINK = 28

-- ---------- ① 발판 ----------
-- 그 칸 위에 설 수 있는가: 막힌 칸이거나 얇은 발판이고, 그 위에 몸이 들어간다
local function standable(scene, tx: number, ty: number): boolean
	if ty < 1 or ty >= scene.h or tx < 0 or tx >= scene.w then
		return false
	end
	local k = P.cell(scene, tx, ty)
	if k ~= "#" and k ~= "=" then
		return false
	end
	-- 가시가 놓인 칸은 발판으로 치지 않는다(가시밭으로 내려서거나 가시밭을 걸어 지나는 길을 안내하지 않는다)
	if P.cell(scene, tx, ty - 1) == "^" then
		return false
	end
	return not P.solidBox(scene, tx * T + T / 2, ty * T)
end

-- 그 칸이 튀는 구름인가(그 구름의 번호)
local function cloudAt(scene, tx: number, ty: number): number?
	for i, w in scene.winds or {} do
		if w.k == "cloud" and w.y == ty * T and tx * T + T / 2 > w.x1 and tx * T + T / 2 < w.x2 then
			return i
		end
	end
	return nil
end

-- 발판들: { id, ty, y(윗면), x0, x1(가운데가 설 수 있는 가로 구간), edges = {}, cloud = 튀는 구름의 번호 }
local function surfacesOf(scene)
	local list, at = {}, {}
	for ty = 1, scene.h - 1 do
		local tx = 0
		while tx < scene.w do
			if standable(scene, tx, ty) then
				local from, cloud = tx, cloudAt(scene, tx, ty)
				while tx + 1 < scene.w and standable(scene, tx + 1, ty) and cloudAt(scene, tx + 1, ty) == cloud do
					tx += 1
				end
				local s = { id = #list + 1, ty = ty, y = ty * T, x0 = from * T, x1 = (tx + 1) * T, edges = {}, cloud = cloud }
				table.insert(list, s)
				for k = from, tx do
					at[ty * 4096 + k] = s
				end
			end
			tx += 1
		end
	end
	return list, at
end

-- 발밑 가운데가 (x, y)일 때 선 발판(몸의 폭만큼 걸쳐 설 수 있다 — 가운데 · 왼쪽 끝 · 오른쪽 끝의 차례로 본다). 없으면 nil
local function standingOn(mesh, x: number, y: number)
	local ty = math.floor(y / T + 0.5)
	if math.abs(y - ty * T) > 0.01 then
		return nil
	end
	return mesh.at[ty * 4096 + math.floor(x / T)] or mesh.at[ty * 4096 + math.floor((x - HALF) / T)] or mesh.at[ty * 4096 + math.floor((x + HALF - 1) / T)]
end

-- (x, y)의 발밑에 있는 발판(공중에 떠 있는 것 · 조금 묻힌 것) — 주민 · 문 · 날아다니는 몬스터의 자리에 쓴다
local function below(mesh, x: number, y: number)
	local hit = standingOn(mesh, x, y)
	if hit then
		return hit
	end
	for ty = math.max(1, math.floor(y / T)), mesh.scene.h - 1 do
		local s = mesh.at[ty * 4096 + math.floor(x / T)]
		if s then
			return s
		end
	end
	return nil
end

-- ---------- ② 건너가는 길 ----------
-- 한 번 움직여 본다. move = { kind, jump, double, down, dir, hold, tall } → 내려선 자리 x, y, 걸린 시간(못 내려서면 nil), 바람 기둥에 실려 갔는가
--  kind = "pad"(날개 발판에서 ↑) · "hop"(튀는 구름에서 튕기며 dir쪽으로 · tall = 뛰기를 누르고 있어 더 높이)
local function try(scene, x: number, y: number, move)
	local body = { x = x, y = y, vx = 0, vy = 0, ground = true, air = 0 } :: any
	local input = { mx = 0, jump = false, down = false, hold = move.tall or false }
	local t, left, doubled, rode, bounced = 0, false, false, false, 0
	local limit = Mesh.MAX_AIR
	if move.kind == "pad" then
		if not Wind.launch(scene, body) then
			return nil
		end
		left, limit = true, Mesh.MAX_FLY
	end
	for step = 1, math.ceil(limit / Mesh.DT) do
		input.mx = if t < move.hold then move.dir else 0
		input.jump, input.down = false, false
		if step == 1 then
			input.jump = move.jump or move.down or false
			input.down = move.down or false
		elseif move.double and left and not doubled and not body.ground and body.vy >= 0 then
			input.jump, doubled = true, true -- 가장 높이 떴을 때 한 번 더
		end
		local px = body.x
		if P.step(scene, body, input, Mesh.DT) == "respawn" then
			return nil
		end
		t += Mesh.DT
		if body.lift then
			if move.kind == "jump" and (move.dir ~= 0 or move.double) then
				return nil -- 옆으로 · 2단으로 뛰어 바람 기둥을 스쳐 가는 길은 안내하지 않는다(사람은 「위」를 보면 그 자리에서 뛴다 — 기둥은 안에서 제자리로 뛰어 탄다)
			end
			rode = true
		end
		if (body.bounced or 0) ~= bounced then
			if left then
				return body.x, body.y, t, rode -- 튀는 구름에 내려섰다(튕긴다 — 거기서부터는 구름에서 나가는 길)
			end
			bounced = body.bounced
		end
		if not body.ground then
			left = true
		elseif left then
			return body.x, body.y, t, rode
		elseif not move.jump and not move.down and body.x == px then
			return nil -- 걸어서 끝까지 갔는데 벽에 막혔다
		elseif step > 1 and (move.jump or move.down) then
			return nil -- 뛰지 못했다(머리가 막혔다)
		end
	end
	return nil
end

-- 그 자리에서 해 볼 움직임들
local MOVES = {}
do
	for _, double in { false, true } do
		table.insert(MOVES, { kind = "jump", jump = true, double = double, dir = 0, hold = 0 })
		for _, dir in { -1, 1 } do
			for _, hold in Mesh.HOLDS do
				table.insert(MOVES, { kind = "jump", jump = true, double = double, dir = dir, hold = hold })
			end
		end
	end
	Mesh.MOVES = MOVES
end
local DROP = { kind = "drop", down = true, dir = 0, hold = 0 }
local DROPS = { DROP, { kind = "drop", down = true, dir = -1, hold = 9 }, { kind = "drop", down = true, dir = 1, hold = 9 } }
-- 튀는 구름 위(서 있지 못하고 튕긴다): 옆으로 나간다 · 그대로 튕겨 위의 발판에 오른다 · 뛰기를 누르고 있어 더 높이
local HOPS = { { kind = "hop", dir = -1, hold = 9 }, { kind = "hop", dir = 1, hold = 9 }, { kind = "hop", dir = 0, hold = 0 }, { kind = "hop", dir = 0, hold = 0, tall = true } }
local PAD = { kind = "pad", dir = 0, hold = 0 }

-- 그 길의 움직임(길을 적을 때의 것 그대로 — 자동 검사도 쓴다)
local function moveOf(edge)
	return { kind = edge.kind, jump = edge.kind == "jump", down = edge.kind == "drop", double = edge.double, dir = edge.dir, hold = edge.hold, tall = edge.tall }
end
Mesh.moveOf = moveOf

-- 길 하나를 적는다(같은 자리 · 같은 발판 · 같은 갈래의 길은 빠른 것 하나만)
local function note(mesh, s, x: number, move, lx: number?, ly: number?, t: number?, rode: boolean?)
	if not lx or not ly or not t then
		return
	end
	local to = standingOn(mesh, lx, ly)
	if not to or to == s then
		return
	end
	local cost = t + Mesh.COST.hop + (if move.double then Mesh.COST.double else 0) + (if move.dir ~= 0 and move.kind == "jump" then Mesh.COST.side else 0) + (if to.cloud then Mesh.COST.cloud else 0) + (if move.tall then Mesh.COST.tall else 0)
	if mesh.scene.winds and move.dir ~= 0 and (move.kind == "drop" or (move.kind == "jump" and not (if move.dir > 0 then to.x0 >= s.x1 - T / 2 else to.x1 <= s.x0 + T / 2))) then
		cost += Mesh.COST.steer
	end
	if mesh.scene.winds and move.dir ~= 0 and (if move.dir > 0 then to.x1 - lx else lx - to.x0) < Mesh.BRINK then
		cost += Mesh.COST.brink
	end
	local key = to.id * 100000 + math.floor(x) * 4 + (if move.kind == "jump" then 0 elseif move.kind == "drop" then 1 elseif move.kind == "walk" then 2 else 3)
	local old = s.byKey[key]
	if old and old.cost <= cost then
		return
	end
	local e = old or {}
	e.to, e.x, e.lx, e.kind, e.dir, e.double, e.hold, e.cost = to.id, x, lx, move.kind, move.dir, move.double or false, move.hold, cost
	e.tall, e.lift = move.tall or nil, rode or nil
	if not old then
		s.byKey[key] = e
		table.insert(s.edges, e)
	end
end

-- 발판의 한 자리(x)에서 해 볼 것을 다 해 본다
local function sample(mesh, s, x: number)
	local scene = mesh.scene
	if P.solidBox(scene, x, s.y) then
		return
	elseif s.cloud then
		for _, move in HOPS do
			note(mesh, s, x, move, try(scene, x, s.y, move))
		end
		return
	end
	for _, move in MOVES do
		note(mesh, s, x, move, try(scene, x, s.y, move))
	end
	-- 하단 점프: 발밑이 얇은 발판뿐일 때
	if P.onPlatform(scene, { x = x, y = s.y }) then
		for _, move in DROPS do
			note(mesh, s, x, move, try(scene, x, s.y, move))
		end
	end
end

-- 맵 하나의 틀을 만든다(발판까지 — 길은 Mesh.work가 조금씩 잰다)
local cache = {}
-- 토벌의 방(rf1#3)은 그 장면(rf1)의 틀을 같이 쓴다 — 들어갈 때마다 새 틀이 쌓이지 않게(2026-10-16)
local function baseKey(k: string): string
	return string.match(k, "^(.-)#c?w?p?[nh]?%d+$") or k
end
function Mesh.of(sceneKey: string)
	sceneKey = baseKey(sceneKey)
	local mesh = cache[sceneKey]
	if mesh then
		return mesh
	end
	local scene = SCENES.scenes[sceneKey]
	if not scene or not scene.rows then
		return nil
	end
	mesh = { key = sceneKey, scene = scene, ready = false, phase = "sample", todo = {}, at = {}, surfaces = {} }
	mesh.surfaces, mesh.at = surfacesOf(scene)
	for _, s in mesh.surfaces do
		s.byKey = {}
		local x, free = s.x0 + Mesh.SPACING / 2, false
		while x < s.x1 do
			table.insert(mesh.todo, { s, x })
			free = free or not P.solidBox(scene, x, s.y)
			x += Mesh.SPACING
		end
		-- 폭 한 칸의 구덩이: 여덟 점 간격의 자리가 모두 벽에 걸리면(몸이 설 수 있는 가운데를 비켜 간다) 가운데에서도 뛰어 본다
		--  (2026-12-07 r2c1 (184, 176) · r3b3 (472, 176): 뛰어 볼 자리가 하나도 없어 거기서는 길이 없었다)
		if not free and not P.solidBox(scene, (s.x0 + s.x1) / 2, s.y) then
			table.insert(mesh.todo, { s, (s.x0 + s.x1) / 2 })
		end
		-- 끝에서 걸어 떨어진다(왼쪽 · 오른쪽) — 튀는 구름은 걷지 못한다(튕겨 나가는 길이 따로 있다)
		if not s.cloud then
			table.insert(mesh.todo, { s, s.x0 + Mesh.SPACING / 2, -1 })
			table.insert(mesh.todo, { s, s.x1 - Mesh.SPACING / 2, 1 })
		end
	end
	-- 날개 발판: 그 가운데에서 ↑
	for _, w in scene.winds or {} do
		local s = if w.k == "pad" then standingOn(mesh, (w.x1 + w.x2) / 2, w.y) else nil
		if s then
			table.insert(mesh.todo, { s, (w.x1 + w.x2) / 2, 0 })
		end
	end
	mesh.total = #mesh.todo
	cache[sceneKey] = mesh
	return mesh
end

-- 길을 잰다: budget자리만큼(안 주면 끝까지). 다 쟀으면 true
function Mesh.work(sceneKey: string, budget: number?): boolean
	local mesh = Mesh.of(sceneKey)
	if not mesh then
		return false
	elseif mesh.ready then
		return true
	end
	local n = budget or math.huge
	while n > 0 and not mesh.ready do
		local job = table.remove(mesh.todo)
		if job == nil then
			if mesh.phase == "sample" then
				-- 뛸 자리는 구간이다: lo · hi = 뛸 자리에서 왼쪽 · 오른쪽으로 얼마나 어긋나도 「이 길의 그 움직임 그대로」 같은 발판에 닿는가(다음 단계에서 잰다 — 두 점씩 TAKE까지).
				--  2026-12-07 사용자 "길찾기 화살표 정확하게 고치고": 전에는 옆 자리(여덟 점 옆)에 같은 발판으로 가는 「어떤」 뜀이 있으면 그쪽을 통째로 넉넉히(TAKE) 쳤다 —
				--   옆 자리의 뜀은 다른 움직임(옆으로 뛰기 · 2단)일 때가 많아, 화살표가 「위」인 자리에서 제자리로 뛰면 닿지 않았다(r2b3 (424, 160): 제자리 뜀은 420까지만 된다).
				mesh.phase = "refine"
				for _, s in mesh.surfaces do
					for _, e in s.byKey do
						if e.kind ~= "walk" then
							e.lo, e.hi = 0, 0
							table.insert(mesh.todo, { s, e.x, nil, e })
						end
					end
					s.byKey = nil
				end
			else
				-- 다 쟀다: 뛸 수 있는 구간이 너무 좁은 뜀(한두 점만 어긋나도 못 간다)은 안내하지 않는다 — 걷다가 그 자리를 지나쳐 화살표가 좌우로 오가게 된다
				for _, s in mesh.surfaces do
					for k = #s.edges, 1, -1 do
						local e = s.edges[k]
						if e.kind ~= "walk" and e.lo + e.hi < Mesh.NARROW then
							table.remove(s.edges, k)
						end
					end
				end
				mesh.ready = true
			end
			continue
		end
		local s, x, walk, edge = job[1], job[2], job[3], job[4]
		if edge then
			-- 구간을 잰다: TAKE_EDGE(0.75점) · 두 점(NUDGE)씩 옆으로 옮겨 가며 「이 길의 움직임 그대로」 뛰어 보고, 같은 발판에 닿는 데까지(TAKE까지 — 끊기면 거기서 멈춘다)
			--  (0.75점도 뛰어 보고 정한다 — 2026-12-07 r2a2: 156에서만 되는 제자리 뜀을 155.25부터 된다고 쳐서 155.5에서 「위」를 띄웠다)
			local move = moveOf(edge)
			for _, side in { -1, 1 } do
				local d = Mesh.TAKE_EDGE
				while d <= Mesh.TAKE do
					local nx = x + side * d
					if standingOn(mesh, nx, s.y) ~= s or P.solidBox(mesh.scene, nx, s.y) then
						break
					end
					local lx, ly = try(mesh.scene, nx, s.y, move)
					local to = if lx then standingOn(mesh, lx, ly) else nil
					if not to or to.id ~= edge.to then
						break
					end
					if side < 0 then
						edge.lo = d
					else
						edge.hi = d
					end
					d = if d < Mesh.NUDGE then Mesh.NUDGE else d + Mesh.NUDGE
				end
			end
			if edge.lo < Mesh.NUDGE and edge.hi < Mesh.NUDGE then -- (어긋나도 되는 폭이 양쪽 다 두 점이 안 된다)
				edge.solo = true -- 딱 한 자리에서만 되는 뜀: 값을 올린다(넉넉한 자리에서 뛰는 길을 먼저 고른다)
				edge.cost += Mesh.COST.solo
			end
		elseif walk then
			local move = if walk == 0 then PAD else { kind = "walk", dir = walk, hold = 9 }
			note(mesh, s, x, move, try(mesh.scene, x, s.y, move))
		else
			sample(mesh, s, x)
		end
		-- 구간 재기는 한 자리 재기의 반으로 센다(뛰어 보는 수: 한 자리 22번 넘게 · 구간 많아야 10번 — 2026-12-07 구간을 그 길의 움직임으로 재게 되며 일이 늘었다)
		n -= if edge then 0.5 else 1
	end
	return mesh.ready
end

function Mesh.ready(sceneKey: string): boolean
	local mesh = cache[baseKey(sceneKey)]
	return mesh ~= nil and mesh.ready
end

-- 그 자리의 발판(선 자리 — 공중이면 nil) · 그 자리 발밑의 발판
function Mesh.standing(sceneKey: string, x: number, y: number)
	local mesh = Mesh.of(sceneKey)
	return if mesh then standingOn(mesh, x, y) else nil
end
function Mesh.below(sceneKey: string, x: number, y: number)
	local mesh = Mesh.of(sceneKey)
	return if mesh then below(mesh, x, y) else nil
end

-- ---------- ③ 가는 길 ----------
local memo = { key = nil :: string?, edge = nil :: any, cost = nil :: number? }
-- 걸어가는 동안 고른 길(첫 걸음이 오르는 발판)은 다른 길이 이만큼(초) 넘게 빠르지 않으면 그대로 간다 — (선 발판 · 갈 발판)마다 · 그 자리에서 KEEP_X점 안을 걷는 동안만.
--  (2026-12-13 S745 디버그 AI가 찾음 — 고갯길 초입(r1b1)의 구덩이(176 ~ 240, 192)에서 머리 위 발판(176 ~ 224, 96)으로: 왼쪽 턱으로 올라 가는 길과 오른쪽 턱으로 올라 가는 길의 값이
--   내려설 자리에 따라 몇 점마다 엎치락뒤치락해 화살표가 두 점마다 좌우로 바뀌었다)
Mesh.KEEP = 0.25
Mesh.KEEP_X = 24
local kept: { [string]: { to: number, x: number } } = {}
local keptN = 0
-- (x, y)에 서서 (tx, ty)로 가는 가장 빠른 길의 첫 걸음.
--  돌려주는 것: "same"(같은 발판이다) | 길의 첫 걸음(edge — { to, x(뛸 자리), lx(내려설 자리), kind = "jump" | "drop" | "walk", dir, double, hold }), 걸리는 시간 | nil(길이 없다 · 아직 다 못 쟀다 · 공중이다)
function Mesh.route(sceneKey: string, x: number, y: number, tx: number, ty: number)
	local mesh = Mesh.of(sceneKey)
	if not mesh or not mesh.ready then
		return nil
	end
	local from, goal = standingOn(mesh, x, y), below(mesh, tx, ty)
	if not from or not goal then
		return nil
	elseif from == goal then
		return "same", math.abs(tx - x) / G.RUN
	end
	-- 방금 셈한 것과 같은 물음이면(서 있을 때 · 두 점 안쪽으로 움직였을 때) 그 답을 그대로 — 장마다 부른다
	local memoKey = ("%s|%d|%d|%d|%d"):format(sceneKey, from.id, math.floor(x / 2), goal.id, math.floor(tx / 4))
	local keepKey = ("%s|%d|%d"):format(sceneKey, from.id, goal.id)
	local was = kept[keepKey]
	if was and math.abs(x - was.x) > Mesh.KEEP_X then
		was = nil -- (멀리서 다시 물었다 — 걸어온 것이 아니다)
	end
	if memo.key == memoKey then
		if was then
			was.x = x
		end
		return memo.edge, memo.cost
	end
	-- 가장 빠른 길(다익스트라): 상태 = 발판 + 그 발판에 내려선 자리(여덟 점 단위)
	local dist, first, where, open = {}, {}, {}, {}
	local function push(sid: number, px: number, cost: number, edge)
		local key = sid * 4096 + math.floor(px / 8)
		if dist[key] == nil or cost < dist[key] then
			dist[key], first[key], where[key] = cost, edge, { sid, px }
			open[key] = true
		end
	end
	push(from.id, x, 0, nil)
	local best, bestEdge = math.huge, nil
	local slack = if was then Mesh.KEEP else 0
	local keepCost, keepEdge = math.huge, nil -- (지난번에 고른 발판으로 오르는 길 가운데 가장 빠른 것)
	while true do
		local key, low = nil, math.huge
		for k in open do
			if dist[k] < low then
				key, low = k, dist[k]
			end
		end
		if not key or low >= best + slack then
			break
		end
		open[key] = nil
		local sid, px = where[key][1], where[key][2]
		if sid == goal.id then
			local total = low + math.abs(tx - px) / G.RUN
			if total < best then
				best, bestEdge = total, first[key]
			end
			if was and first[key].to == was.to and total < keepCost then
				keepCost, keepEdge = total, first[key]
			end
		else
			local head = first[key] == nil -- 첫 걸음을 고르는 중인가
			for _, e in mesh.surfaces[sid].edges do
				-- 걷는 거리 = 뛸 수 있는 구간의 가장 가까운 자리까지(구간 안이면 0 — 내려서는 자리도 그만큼 옮겨 셈한다).
				--  구간 가운데까지로 셈하면 구간 안에서 한 걸음마다 값이 바뀌어, 값이 거의 같은 두 길(왼쪽 턱으로 올라 넘기 · 오른쪽으로 가서 달려 뛰어넘기)이
				--  번갈아 뽑혀 좌우로 오갔다(2026-12-07 r2a1 (334 ~ 336, 176))
				local take = math.clamp(px, e.x - (e.lo or 0), e.x + (e.hi or 0))
				local walk = math.abs(take - px) / G.RUN
				push(e.to, e.lx + (take - e.x), low + walk * (if head then 1 + Mesh.NEAR_FIRST else 1) + e.cost, first[key] or e)
			end
		end
	end
	if keepEdge and keepCost <= best + Mesh.KEEP then
		bestEdge, best = keepEdge, keepCost
	end
	memo.key, memo.edge, memo.cost = memoKey, bestEdge, if bestEdge then best else nil
	if not bestEdge then
		return nil
	end
	if not kept[keepKey] then
		keptN += 1
		if keptN > 64 then
			table.clear(kept)
			keptN = 1
		end
	end
	kept[keepKey] = { to = bestEdge.to, x = x }
	return bestEdge, best
end

-- 그 자리에서 맵의 여러 곳까지 걸리는 시간(초)을 한 번에: 돌려준 함수에 (tx, ty)를 주면 그 시간(길이 없으면 nil). 아직 다 못 쟀거나 공중이면 nil
--  (2026-12-13 S740 — 바람 맵에서 가까운 몬스터를 고를 때: 층 사이가 112점이라 「가로 + 세로 × 2」로 고르면 기둥까지 멀리 돌아가야 하는 위층의 몬스터를 같은 층의 몬스터보다 먼저 겨눴다)
local reach = { key = nil :: string?, at = nil :: any }
function Mesh.costs(sceneKey: string, x: number, y: number): ((number, number) -> number?)?
	local mesh = Mesh.of(sceneKey)
	local from = if mesh and mesh.ready then standingOn(mesh, x, y) else nil
	if not from then
		return nil
	end
	local key = ("%s|%d|%d"):format(mesh.key, from.id, math.floor(x / 8))
	if reach.key ~= key then
		local seen, open, at = {}, {}, {}
		local function push(sid: number, px: number, cost: number)
			local k = sid * 4096 + math.floor(px / 8)
			local old = seen[k]
			if old == nil or cost < old[3] then
				seen[k] = { sid, px, cost }
				open[k] = true
			end
		end
		push(from.id, x, 0)
		while true do
			local k, low = nil, math.huge
			for o in open do
				if seen[o][3] < low then
					k, low = o, seen[o][3]
				end
			end
			if not k then
				break
			end
			open[k] = nil
			local sid, px = seen[k][1], seen[k][2]
			at[sid] = at[sid] or {}
			table.insert(at[sid], seen[k])
			for _, e in mesh.surfaces[sid].edges do
				local take = math.clamp(px, e.x - (e.lo or 0), e.x + (e.hi or 0))
				push(e.to, e.lx + (take - e.x), low + math.abs(take - px) / G.RUN + e.cost)
			end
		end
		reach.key, reach.at = key, at
	end
	local at = reach.at
	return function(tx: number, ty: number): number?
		local goal = below(mesh, tx, ty)
		local best = nil
		for _, n in goal and at[goal.id] or {} do
			local c = n[3] + math.abs(tx - n[2]) / G.RUN
			if best == nil or c < best then
				best = c
			end
		end
		return best
	end
end

-- 바람 기둥에 실려 올라가는 중이다((x, y) = 그 기둥의 바닥): 그대로 꼭대기까지 타고 가는 것이 맞는가
--  (내려서 다른 쪽으로 가는 것이 1초 넘게 빠르면 아니다 — 그때는 내려서 갈 쪽을 가리킨다)
function Mesh.rideOn(sceneKey: string, x: number, y: number, tx: number, ty: number): boolean
	local mesh = Mesh.of(sceneKey)
	local s = if mesh and mesh.ready then standingOn(mesh, x, y) else nil
	if not s then
		return false
	end
	local ride = nil
	for _, e in s.edges do
		if e.lift and math.abs(e.x - x) <= 2 * T and (ride == nil or math.abs(e.x - x) < math.abs(ride.x - x)) then
			ride = e
		end
	end
	if not ride then
		return false
	end
	local _, up = Mesh.route(sceneKey, ride.lx, mesh.surfaces[ride.to].y, tx, ty)
	local _, stay = Mesh.route(sceneKey, x, y, tx, ty)
	return up ~= nil and (stay == nil or ride.cost + up <= stay + 1)
end

-- 그 길을 뛸 자리에 서 있는가(뛸 수 있는 구간 안)
function Mesh.at(edge, x: number): boolean
	return edge.kind ~= "walk" and x >= edge.x - (edge.lo or Mesh.TAKE_EDGE) and x <= edge.x + (edge.hi or Mesh.TAKE_EDGE)
end

-- 옆 화살표를 보고 걸어가다 벽에 막히거나 발판 끝 · 가시 앞에 오면 해 보는 뜀(사람이 하는 그대로 — 자동 검사의 사람도 이것을 쓴다):
--  그 길의 움직임(같은 쪽으로 뛰는 것이면) · 그쪽을 누른 채 뛰기 · 공중에서 방향을 떼기(HOLDS) · 2단도 같이.
--  (2026-12-07: 누른 채 뛰기만 해 보니 언덕의 폭 두 칸 계단(r3a2 (283, 176))을 넘어가 버려 「위」가 나왔다 — 계단 위에서 방향을 떼면 선다)
function Mesh.takeoffs(edge, side: number)
	local list = {}
	if edge.kind == "jump" and edge.dir == side then
		table.insert(list, { kind = "jump", jump = true, double = edge.double, dir = side, hold = edge.hold })
	end
	for _, double in { false, true } do
		for i = #Mesh.HOLDS, 1, -1 do
			table.insert(list, { kind = "jump", jump = true, double = double, dir = side, hold = Mesh.HOLDS[i] })
		end
	end
	return list
end

-- 그 길의 가는 쪽: 옆으로 뛰는 길이면 그쪽, 제자리 뜀이면 내려설 발판의 가운데 쪽
local function travelOf(mesh, edge): number
	if edge.dir ~= 0 then
		return edge.dir
	end
	local to = mesh.surfaces[edge.to]
	return if to.x0 + to.x1 < 2 * edge.x then -1 else 1
end

-- 선 발판(s)에서 side쪽으로 걸어가면 그 길이 가는 발판(edge.to)에 닿는가 — 벽에 막히거나 끝 · 가시 앞에 온 자리(stop)에서 takeoffs로 뛰어(끝이면 걸어 떨어져도) 본다.
--  벽에서 뛰어 그쪽의 더 높은 발판(언덕 · 계단의 다음 칸)에 오르면 그것도 된다 — 오를 발판이 선 발판의 그쪽 끝 너머에 있을 때만(머리 위의 발판으로 가는데 옆 계단에 오르면 다시 돌아온다 — r2b3 (380, 176)).
--  밑이 빈 턱 · 떠 있는 발판은 벽이 아니라 끝이다: 끝에서 뛰어 그 발판에 닿아야 한다(hunt (445, 144): 턱 밑으로 걸어가 끝에서 떨어졌다).
--  돌려주는 것: 되는가, 멈춘 자리. 길마다 · 쪽마다 한 번만 잰다(뛸 자리 곁의 네 자리에서 걸어가 본다 — 아래 walkJump)
local function walkOnce(mesh, s, side: number, edge, x: number): (boolean, number?)
	local scene = mesh.scene
	local body = { x = x, y = s.y, vx = 0, vy = 0, ground = true, air = 0 }
	local input = { mx = side, jump = false, down = false }
	local stop, wall = nil, false
	for _ = 1, 60 * 40 do
		local bx = body.x
		if P.step(scene, body, input, Mesh.DT) == "respawn" then
			break
		end
		if body.ground and body.x == bx then
			stop, wall = bx, true
			break
		elseif not body.ground or standingOn(mesh, body.x, body.y) ~= s then
			stop = bx
			break
		end
	end
	if not stop then
		return false, nil
	end
	local to = mesh.surfaces[edge.to]
	local ahead = if side > 0 then to.x0 >= s.x1 - T / 2 else to.x1 <= s.x0 + T / 2
	for _, mv in Mesh.takeoffs(edge, side) do
		local lx, ly = try(scene, stop, s.y, mv)
		local w = if lx then standingOn(mesh, lx, ly) else nil
		if w and (w == to or (wall and ahead and w.y < s.y and w.y >= to.y and (if side > 0 then w.x0 >= s.x1 - T / 2 else w.x1 <= s.x0 + T / 2))) then
			return true, stop
		end
	end
	if not wall then
		local lx, ly = try(scene, stop, s.y, { kind = "walk", dir = side, hold = 9 })
		return lx ~= nil and standingOn(mesh, lx, ly) == to, stop
	end
	return false, stop
end
-- 걸음은 한 장에 1.5점쯤이라, 어디서 걸어오느냐에 따라 끝에서 멈추는 자리가 1점 남짓 다르다 — 그 차이로 닿고 못 닿는 아슬아슬한 끝이 있다(2026-12-07 r2a1 (334, 176):
--  처음 잰 자리의 답을 기억해 두었다가, 다른 자리에서 걸어온 사람에게는 맞지 않아 좌우로 오갔다). 뛸 자리에서 걸음 한 칸 안의 네 자리에서 걸어가 보고, 넷 다 닿을 때만 된다고 친다.
local PHASES = { 0, 0.4, 0.8, 1.2 }
local function walkJump(mesh, s, side: number, edge, x: number): (boolean, number)
	edge.walks = edge.walks or {}
	local hit = edge.walks[side]
	if hit then
		return hit[1], hit[2]
	end
	local ok, first, tried = true, nil, 0
	for _, d in PHASES do
		local sx = edge.x - side * d
		if standingOn(mesh, sx, s.y) == s and not P.solidBox(mesh.scene, sx, s.y) then
			tried += 1
			local good, stop = walkOnce(mesh, s, side, edge, sx)
			first = first or stop
			if not good then
				ok = false
				break
			end
		end
	end
	ok = ok and tried > 0
	edge.walks[side] = { ok, first or x }
	return ok, first or x
end

-- 뛸 자리(또는 코앞)에 선 내가 그 길을 어떻게 가는가: "left" | "right"(그쪽으로 걸어가 벽 · 끝에서 뛰면 닿는다) | "up"(여기서 뛴다) | "down"(하단 점프)
--  옆은 오를 발판이 선 발판의 그쪽 끝 너머(언덕 · 계단 · 틈 건너)일 때만 — 그 발판 어디서든 옆(걸어가 벽 · 끝에서 뛴다 · 어디서 재도 같은 답이라 걷는 동안 바뀌지 않는다).
--   머리 위에 걸친 발판은 「위」(그 자리에서 뛴다).
--  2026-12-07 사용자 "길찾기 화살표 정확하게 고치고":
--   전에는 같은 높이 · 아래로 건너뛰는 길이면 늘 옆, 높은 발판이면 붙은 계단(세 칸 높이 안)이 있을 때 옆이었다 — 걸어가 끝에서 뛰면 닿는지는 보지 않았다.
--   바다 sea4 (316, 64): 가운데(356)에서 달려 뛰어야만 닿는 틈인데 「왼쪽」 → 걸어가 끝에서 뛰면 넘어가 떨어졌고, 뛸 자리에서 몇 점 벗어나면 「오른쪽」 — 좌우로 오갔다.
--   이제 그쪽으로 걸어가 벽 · 끝에서 뛰어 정말 닿을 때만 옆, 아니면 「위」(여기서 뛴다).
--  2026-12-07 S669 사용자 "아주 얕은언덕만있어도 위로떴다가 엄청 이상하게나오는거알아?": 언덕 · 계단은 그대로 옆(벽에 닿아 뛰면 다음 칸에 오른다)
local function sideAt(mesh, x: number, y: number, edge): string?
	if edge.kind ~= "jump" then
		return nil
	end
	local s = standingOn(mesh, x, y)
	if not s then
		return nil
	end
	local side = travelOf(mesh, edge)
	local to = mesh.surfaces[edge.to]
	if not (if side > 0 then to.x0 >= s.x1 - T / 2 else to.x1 <= s.x0 + T / 2) then
		return nil -- 오를 발판이 머리 위에 걸쳐 있다: 「위」(뛸 자리마다 가는 쪽이 갈려 좌우로 오갔다 — r2b3 (380, 176) · r3b3 (212, 176))
	end
	return if walkJump(mesh, s, side, edge, x) then (if side < 0 then "left" else "right") else nil
end
function Mesh.actAt(sceneKey: string, x: number, y: number, edge): string
	if edge.kind == "walk" or (edge.kind == "hop" and edge.dir ~= 0) then
		return if edge.dir < 0 then "left" else "right"
	elseif edge.kind == "drop" then
		return "down"
	elseif edge.kind == "pad" then
		return "enter" -- 날개 발판: ↑를 누른다
	end
	return sideAt(Mesh.of(sceneKey), x, y, edge) or "up"
end

-- 화살표의 방향: 그 길의 첫 걸음을 (x)에 선 내가 어떻게 가는가 — 뛸 자리 밖이면 그 자리 쪽, 뛸 자리면 Mesh.actAt
function Mesh.dirOf(sceneKey: string, x: number, y: number, edge): string
	if edge.kind == "walk" then
		return if edge.dir < 0 then "left" else "right"
	elseif not Mesh.at(edge, x) then
		return if edge.x < x then "left" else "right"
	end
	return Mesh.actAt(sceneKey, x, y, edge)
end

-- 화면에 띄우는 방향(navi.arrow · 자동 검사가 같이 쓴다): 그 길의 첫 걸음을 (x)에 선 내가 어떻게 가는가 + 뛸 자리가 코앞(near점 안)일 때.
--  뛸 자리가 코앞이면 그 자리로 가는 몇 걸음이 아니라 뛰는 방향을 가리킨다(사용자 2026-10-13 — 왼쪽 포탈로 가는 길인데 열두 점 오른쪽의 뛸 자리 때문에 「오른쪽」).
--  2026-12-07 사용자 "길찾기 화살표 정확하게 고치고": 단 그대로 해서 정말 닿을 때만 —
--   옆: 그쪽으로 걸어가 벽 · 끝에서 뛰면 닿는다(Mesh.actAt과 같은 셈) · 위 · 아래: 여기서 뛰어(내려)서 그 발판에 닿는다.
--   전에는 뛸 자리 40점 안이면 어디서든 그 방향이라, 그 자리에서 뛰면 닿지 않아 제자리에서 뛰기만 했다(r2b3 (410, 112) · (303, 128)). 닿지 않으면 뛸 자리 쪽을 가리킨다.
function Mesh.arrowDir(sceneKey: string, x: number, y: number, edge, near: number): string
	if edge.kind == "walk" then
		return if edge.dir < 0 then "left" else "right"
	end
	local mesh = Mesh.of(sceneKey)
	local toward = if edge.x < x then "left" else "right"
	-- 옆: 뛸 자리와의 거리와 상관없이 같은 셈(Mesh.actAt) — 뛸 자리 40점 안에서만 옆이면 그 밖으로 한 걸음 나가자마자 「뛸 자리 쪽」으로 바뀌어 좌우로 오갔다(sea4 (67, 176) · sea5 (84, 176))
	local side = sideAt(mesh, x, y, edge)
	if side then
		return side
	elseif not Mesh.at(edge, x) and math.abs(edge.x - x) > near then
		return toward
	end
	-- 위 · 아래: 여기서 그 길의 움직임으로 정말 닿을 때만(뛸 자리 안에서도 — 구간은 두 점 간격으로 재서 그 사이의 자리는 재지 않았다: sea4 (263, 112))
	local act = if edge.kind == "drop" then "down" elseif edge.kind == "pad" then "enter" elseif edge.kind == "hop" and edge.dir ~= 0 then (if edge.dir < 0 then "left" else "right") else "up"
	-- 그 자리 그대로 기억한다(묶지 않는다 — 1점 단위로 묶으면 333.9에서 된 것을 333.2에서도 된다고 쳤고, 8분의 1점으로 묶어도 sea4 (263.82, 112)는 안 되는데 263.9에서 된 것을 썼다).
	--  서 있으면 같은 자리라 다시 뛰어 보지 않는다 · 너무 쌓이면 비운다
	if edge.worksAt == nil or (edge.worksN or 0) > 256 then
		edge.worksAt, edge.worksN = {}, 0
	end
	local ok = edge.worksAt[x]
	if ok == nil then
		local lx, ly = try(mesh.scene, x, y, moveOf(edge))
		local to = if lx then standingOn(mesh, lx, ly) else nil
		ok = to ~= nil and to.id == edge.to
		edge.worksAt[x], edge.worksN = ok, edge.worksN + 1
	end
	return if ok then act else toward
end

-- 자동 검사용: 캐시를 비운다 · 발판과 길을 그대로 내준다
function Mesh.reset()
	table.clear(cache)
	table.clear(kept)
	keptN = 0
	memo.key, reach.key = nil, nil
end
Mesh.try = try

return Mesh
