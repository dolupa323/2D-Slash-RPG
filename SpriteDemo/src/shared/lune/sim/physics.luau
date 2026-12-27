-- 횡스크롤 움직임 — 달리기 · 뛰기 · 떨어지기 · 발판. 화면과 상관없는 셈만 한다(클라이언트가 제 캐릭터를 움직이고, 서버가 같은 식으로 따져 본다).
--  공방 「횡스크롤 시험」 탭(dino-workshop/js/lune/luneTab.js)의 step()을 그대로 옮겼다.
--  장면의 칸(rows): "#" 막힌 칸 · "=" 아래에서 올라탈 수 있는 얇은 발판(↓를 누른 채 뛰기를 누르면 내려간다 — 하단 점프) · "^" 가시 · "." 빈 칸.
--  body = { x, y, vx, vy, ground, air = 땅을 떠난 뒤 공중에서 뛴 수(2단 점프 — 땅에 닿으면 0) } — (x, y)는 발밑 가운데.  input = { mx = -1 | 0 | 1, jump = 이번 걸음에 뛰기를 눌렀나, down = ↓를 누르고 있나, speed = 빠르기 배수(없으면 1),
--          vx = 가로 빠르기를 직접 준다(대쉬 · 기술 중의 이동), float = 떨어지지 않는다(대쉬), up = ↑를 누르고 있나(사다리),
--          hold = 뛰기를 누르고 있나(튀는 구름을 더 높이), calm = 바람이 몸을 잡지 않는다(쓰러짐 · 대화 · 장면 — wind.luau) }
--  바람(2026-12-09 S698): body.lift = 타고 있는 바람 기둥 · body.fly = 날개 발판으로 나는 중({ vx, t }) — wind.luau가 걸음 앞뒤에 센다
--  사다리(scene.ladders = { { x, top, bottom } } — 도트, 2026-10-16 밤): ↑를 누르면 잡고 곧게 오르고, ↓로 내린다. 처음에는 "올라가는 모션없이" 서 있는 모습이었고,
--   같은 밤 사용자: "사다리 올라가는 모션 만들어서 적용해줘" → 오르기 동작(climb — 등을 보이고 팔다리를 번갈아, tools/build_lune_climb.py). 꼭대기의 발판 위에서 ↓(뛰기 없이)를 누르면
--   잡고 내려간다(메이플처럼 — ↓ + 뛰기는 그대로 하단 점프). 뛰기 = 놓고 뛰어내린다
local G = require(script.Parent.Parent.config.game)
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
-- 바닷속(scene.sea): 걷기는 조금 느리고, 뛰면 느리게 높이 떴다가 천천히 가라앉는다(공방 combat.js의 sea — 시험 탭과 같은 숫자)
local SEA = COMBAT.rules.sea
-- 바람(scene.winds — 바람 기둥 · 튀는 구름 · 날개 발판: wind.luau · 2026-12-09 S698)
local Wind = require(script.Parent.wind)
local WIND = COMBAT.rules.wind

local T = G.TILE
local HALF = G.BOX_W / 2
local CLIMB = 80 -- 사다리를 오르내리는 빠르기(점/초 — 달리기 92보다 조금 느리게 · 제가 정한 것)
local GRAB = 7 -- 사다리 가운데에서 이만큼 안이면 잡는다(점)

local P = {}

-- 칸 하나. 맵 위는 빈 칸, 맵 아래와 좌우 밖은 막힌 칸이다.
--  맨 윗줄이 막힌 칸(천장 · 벽)이면 그 위도 막힌 칸이다(2026-12-12 S732 — 디스코드 🐛버그・제보 「영자님」: 리븐이 「추의 방」 벽 옆에서 뛰어올라 무영 섬을 쓰면
--   천장 위의 「빈 칸」에 내려 맵 지붕 위에 섰다 — 몬스터에게 맞지 않고 스킬은 아래에 다 맞았다. 천장이 있는 맵은 30장)
--  좌우 밖은 맵 위의 하늘에서도 막힌 칸이다(2026-12-13 S743): 전에는 맵 위(ty < 0)만은 좌우가 열려 있어, 맨 위 발판의 끝에서 두 번 뛰면 맵 밖에 섰다 —
--   화면에서 사라지고 서버는 그 자리를 받지 않아 어긋났다(그렇게 나갈 수 있던 맵 23곳: 구름 군도의 세로 사냥터 열하나 · 바닷속 여섯 · 그 밖 여섯)
function P.cell(scene, tx: number, ty: number): string
	if tx < 0 or tx >= scene.w or ty >= scene.h then
		return "#"
	end
	if ty < 0 then
		return if string.sub(scene.rows[1], tx + 1, tx + 1) == "#" then "#" else "."
	end
	return string.sub(scene.rows[ty + 1], tx + 1, tx + 1)
end

-- 발밑 가운데가 (x, y)인 몸 상자가 막힌 칸에 걸리는가.
function P.solidBox(scene, x: number, y: number): boolean
	for ty = math.floor((y - G.BOX_H) / T), math.floor((y - 1) / T) do
		for tx = math.floor((x - HALF) / T), math.floor((x + HALF - 1) / T) do
			if P.cell(scene, tx, ty) == "#" then
				return true
			end
		end
	end
	return false
end

-- 텔레포트(3차 이동기 다섯 — 2026-12-27 S869 사용자 "순수 이동기 … 리퍼로 치면 3차 망령돌진 이런거 텔포판정 들어가야해 … 중간에 데미지입는 기물이있으면 뛰어넘는개념 그 기물데미지가안들어오는거지"):
--  (x, y)에서 가로로 dx만큼 한 번에 옮긴 자리. 사이는 지나지 않는다 — 가시 · 장판 · 탄 · 보스의 패턴은 모두 몸이 서 있는 자리만 보므로, 사이에 있는 것에는 맞지 않는다.
--  막힌 칸(벽 · 턱)은 넘지 못하고 그 바로 앞에 선다(닫힌 길 · 맵의 순서를 건너뛰지 않게 — 제가 정한 것) · 맵의 좌우 밖으로는 나가지 않는다. 화면(boot.luau)과 서버(caster.luau)가 같은 셈을 쓴다
P.BLINK = 2 -- 막힌 칸을 이 간격(점)으로 찾는다
function P.blink(scene, x: number, y: number, dx: number): number
	local dir = if dx < 0 then -1 else 1
	local left, at = math.abs(dx), x
	while left > 0 do
		local step = math.min(P.BLINK, left)
		local nx = math.clamp(at + dir * step, 8, scene.w * T - 8)
		if nx == at or P.solidBox(scene, nx, y) then
			break
		end
		at, left = nx, left - step
	end
	return at
end

-- 몸이 막힌 칸 안에 끼었으면 가장 가까운 빈 자리를 돌려준다(끼지 않았으면 그대로). 위가 먼저다: 칸의 윗면마다 올려 보고(그 땅 위에 선다),
--  옆으로 가는 것은 두 배 먼 것으로 친다. 맵의 좌우 밖으로는 꺼내지 않는다.
--  사용자 2026-10-21(폰): "대쉬하다가 맵을뚫고 낑기는 현상 발생합니다" — 끼면 걷기 · 뛰기 · 대쉬가 모두 막혀 그 자리에서 움직이지 못했다.
--   어떤 길로 들어갔든(서버가 되돌려 준 자리 · 들어선 자리 …) 화면과 서버가 같은 셈으로 꺼낸다(boot.luau의 step · Warp · 서버 world.luau의 place · onMove)
P.FREE_SIDE = 6 -- 옆으로는 이 칸 수까지 찾는다
function P.freeSpot(scene, x: number, y: number): (number, number)
	if not P.solidBox(scene, x, y) then
		return x, y
	end
	local base = math.floor(y / T) * T
	local best, bx, by = math.huge, x, y
	for k = 0, scene.h + 2 do
		local cy = base - k * T
		local up = y - cy
		if up >= best then
			break
		end
		for d = 0, P.FREE_SIDE * T, 2 do
			if up + d * 2 >= best then
				break
			end
			local found = false
			for _, side in { 1, -1 } do
				local cx = x + side * d
				if cx >= HALF and cx <= scene.w * T - HALF and not P.solidBox(scene, cx, cy) then
					best, bx, by, found = up + d * 2, cx, cy, true
					break
				end
			end
			if found then
				break
			end
		end
	end
	if best == math.huge then
		-- 위 · 옆에 빈 자리가 없다(지붕 위 · 천장 속 — 2026-12-12 S732): 아래로 내려가며 찾는다
		for cy = base + T, scene.h * T, T do
			for d = 0, P.FREE_SIDE * T, 2 do
				for _, side in { 1, -1 } do
					local cx = x + side * d
					if cx >= HALF and cx <= scene.w * T - HALF and not P.solidBox(scene, cx, cy) then
						return cx, cy
					end
				end
			end
		end
	end
	return bx, by
end

-- 끼었으면 꺼낸다(빠르기를 멈춘다). 꺼냈으면 true
function P.unstick(scene, body): boolean
	if not P.solidBox(scene, body.x, body.y) then
		return false
	end
	body.x, body.y = P.freeSpot(scene, body.x, body.y)
	body.vx, body.vy, body.ground = 0, 0, false
	return true
end

-- 가시(^)에 닿아 있는가: 발이 놓인 칸이 가시일 때(몸 폭에서 양옆 두 점씩 뺀 안쪽 — 스치기만 한 것은 치지 않는다). 가시 위로 뛰어넘는 동안에는 닿지 않는다.
--  닿으면 약한 피해를 입는다(서버 — sim/room.luau의 step. 사용자 2026-10-08: "맵에 가시 있잖아요 그거 닿으면 데미지 입게 약한데미지 입게하세요")
function P.onSpike(scene, x: number, y: number): boolean
	local ty = math.floor((y - 1) / T)
	for tx = math.floor((x - HALF + 2) / T), math.floor((x + HALF - 3) / T) do
		if P.cell(scene, tx, ty) == "^" then
			return true
		end
	end
	return false
end

-- 발밑이 얇은 발판(=)뿐인가 — 하단 점프를 할 수 있는 자리. 몸 폭 안의 발밑 칸에 막힌 칸(#)이 하나라도 있으면 아니다(그 칸이 받친다)
function P.onPlatform(scene, body): boolean
	local ty = math.floor(body.y / T)
	local found = false
	if body.y == ty * T then
		for tx = math.floor((body.x - HALF) / T), math.floor((body.x + HALF - 1) / T) do
			local k = P.cell(scene, tx, ty)
			if k == "#" then
				return false
			elseif k == "=" then
				found = true
			end
		end
	end
	if not found and scene.stairs then
		found = P.stairAt(scene, body.x, body.y, P.STAIR_ON) ~= nil -- 계단 위(막힌 칸이 받치지 않는 자리): 얇은 발판처럼 ↓ + 뛰기로 내려간다
	end
	return found
end

-- 계단(scene.stairs = { { x0, y0, x1, y1 } … } — (x0, y0) = 위 끝 · (x1, y1) = 아래 끝, 맵의 점. 2026-12-22 S842 사용자 "지금 길드하우스 계단도 못올라가고 막혀있고"):
--  비탈진 얇은 발판이다 — 칸(16점)으로는 걸어서 오르는 계단을 만들 수 없어 따로 둔다(계단이 있는 장면 = 길드 하우스뿐 · 다른 장면은 scene.stairs가 없어 아무것도 달라지지 않는다).
--   · 위에서 내려서면 선다(얇은 발판 「=」와 같다) · 아래에서는 그냥 지나간다(계단 그림 앞을 걷는다) · 뛰어서 밑에서 올라설 수 있다 · ↓ + 뛰기 = 계단을 지나 내려간다
--   · 계단 위에서 걸으면 비탈을 따라 오르내린다(중력 없이 윗면에 붙는다 — 대쉬도 비탈을 따라간다)
--   · 올라타기: 바닥을 걷다가 계단의 윗면이 발보다 STAIR_UP점 안으로 높은 자리(= 발치)에서 오르는 쪽으로 걸으면 올라선다(↓를 누르고 있으면 오르지 않고 계단 밑을 지나간다)
--   · 내려서기: 위층 바닥을 걷다가 계단의 윗면이 발보다 STAIR_DOWN점 안으로 낮은 자리(= 계단의 위 끝)에 오면 윗면에 붙는다(떨어지는 동작 없이 걸어 내려간다)
--  서버: 계단 위에 선 자리는 「땅 위」다(world.luau World.grounded가 P.stairAt을 본다 — 공중에 떠 있다고 치지 않는다)
P.STAIR_ON = 0.5 -- 윗면에서 이만큼 안이면 그 계단 위에 서 있는 것
P.STAIR_UP = 12 -- 발치에서 올라서는 턱(점 — 한 단 16점보다 조금 낮게: 제가 정한 것)
P.STAIR_DOWN = 8 -- 위 끝에서 내려서며 붙는 턱(점 — 제가 정한 것)
-- 계단의 그 가로 자리의 윗면(계단의 가로 밖이면 nil)
-- 계단을 걸어 내려와 아래 끝으로 나서면(S843 — 2026-12-22 사용자 "계단 한번올라타면 계단밖에 못타 왼쪽으로 걸어갈수가 없잖아"): 발치를 벗어날 때까지 그 계단에 다시 올라서지 않는다
--  (body.stairOff = 그 계단의 번호). 전에는 내려온 뒤 방 쪽으로 걸으면 발치에서 곧바로 다시 올라섰다 — 1층을 걸으려면 ↓를 눌러야 했다(화면 어디에도 적혀 있지 않았다).
--  「걸어 내려왔다」 = 계단 위에서 아래 끝보다 STAIR_OFF점 넘게 높은 데 있었다(body.stairTop — 바닥을 걷다 아래 끝을 0.5점 스친 것은 아니다).
--  다시 오르려면: 발치를 벗어났다가(윗면이 발에서 STAIR_UP점 넘게 높은 자리 — 12점) 돌아와 오르는 쪽으로 걷는다 · 발치에서 뛰어도 계단 위에 내려선다 · ↑를 누른 채 걸어도 올라선다
P.STAIR_OFF = 2 -- [제가 정한 것]
function P.stairY(st, x: number): number?
	if x < math.min(st.x0, st.x1) or x > math.max(st.x0, st.x1) then
		return nil
	end
	return st.y0 + (x - st.x0) * (st.y1 - st.y0) / (st.x1 - st.x0)
end
-- 그 자리가 계단 위인가(윗면에서 위아래 tol점 안) → 번호 · 계단 · 그 가로의 윗면
function P.stairAt(scene, x: number, y: number, tol: number): (number?, any, number?)
	for i, st in scene.stairs or {} do
		local sy = P.stairY(st, x)
		if sy and math.abs(y - sy) <= tol then
			return i, st, sy
		end
	end
	return nil, nil, nil
end

-- 그 자리에서 잡을 수 있는 사다리(번호 · 사다리) — 가로가 사다리 가운데에서 GRAB 안 · 세로가 꼭대기와 바닥 사이(양 끝 포함)
function P.ladderAt(scene, x: number, y: number): (number?, any)
	for i, l in scene.ladders or {} do
		if math.abs(x - l.x) <= GRAB and y >= l.top - 0.5 and y <= l.bottom + 0.5 then
			return i, l
		end
	end
	return nil, nil
end

function P.newBody(scene)
	return { x = scene.spawn.x, y = scene.spawn.y, vx = 0, vy = 0, ground = false }
end

function P.respawn(scene, body)
	body.x, body.y, body.vx, body.vy, body.ground = scene.spawn.x, scene.spawn.y, 0, 0, false
	body.air = 0
	body.lift, body.fly, body.cloud, body.through, body.early = nil, nil, nil, nil, nil
	body.flying = nil -- (나는 탈것 — 아래 P.flyStep)
end

-- 나는 탈것(2026-12-19 S804p — 사용자 「그리핀 현재처럼 걷고,대시가아니라 아예 자유롭게 날아다니는 탈것으로 만들어야하고, 공중에서 대시도되고」):
--  input.flyMount = 탄 탈것의 날기(ride.generated의 fly { rise, sink, top } — 달빛 그리폰 금 · 은 · 동) · 바닷속 장면에서는 날지 않는다.
--  땅에서는 전처럼 걷고 뛴다. 공중에서 뛰기를 누르면(2단 점프 대신) 날기 시작 → 중력이 없다 · ←→ = 탄 빠르기 · ↑ = rise점/초로 오른다 · ↓ = sink점/초로 내려간다 ·
--  아무것도 누르지 않으면 그 높이에 떠 있다. 내려가다 땅 · 발판에 닿으면 내려서 걷는다(날기 끝) · 탈것에서 내리면(기술 · N 키) 날기 끝 — 그대로 떨어진다.
--  막힌 칸은 옆 · 위 · 아래 모두 막는다 · 발이 top점보다 위로는 가지 않는다(탄 영웅의 머리가 화면 밖으로 나가지 않게) · 날고 있으면 사다리를 잡지 않는다.
--  날며 탄 채 대쉬 = input.vx · input.vy(boot의 rideDash — 누른 쪽 여덟 방향 · float). 날고 있으면 true(이 걸음은 여기서 끝). 조작 · 값은 제가 정한 것
function P.flyStep(scene, body, input, dt: number, mx: number, sea: any): boolean
	local fm = if sea then nil else input.flyMount
	if not fm then
		body.flying = nil
		return false
	end
	if not body.flying then
		if not (input.jump and not body.ground and not input.float and input.vx == nil and not body.climb) then
			return false
		end
		body.flying = true -- (공중에서 누른 뛰기 = 날기 시작 — 2단 점프 대신)
		body.lift, body.fly = nil, nil
	end
	body.vx = if input.vx ~= nil then input.vx else mx * G.RUN * (input.speed or 1) * (body.run or 1)
	body.vy = if input.vy ~= nil then input.vy elseif input.up and not input.down then -fm.rise elseif input.down and not input.up then fm.sink else 0
	body.air = G.AIR_JUMPS
	local nx = body.x + body.vx * dt
	if not P.solidBox(scene, nx, body.y) then
		body.x = nx
	end
	local ny = body.y + body.vy * dt
	if body.vy < 0 then
		ny = math.max(ny, math.min(body.y, fm.top))
		if not P.solidBox(scene, body.x, ny) then
			body.y = ny -- (머리가 닿으면 그 높이에 선다)
		end
		body.ground = false
	elseif body.vy > 0 then
		-- 내려가는 중: 막힌 칸이나 발판 윗면에 내려선다(걷기와 같은 땅) → 날기 끝
		local land: number? = nil
		local ty = math.floor(body.y / T)
		while ty <= math.floor(ny / T) and land == nil do
			for tx = math.floor((body.x - HALF) / T), math.floor((body.x + HALF - 1) / T) do
				local k = P.cell(scene, tx, ty)
				if k == "#" or (k == "=" and body.y <= ty * T) then
					land = ty * T
					break
				end
			end
			ty += 1
		end
		if land ~= nil and ny >= land then
			body.y, body.vy, body.ground, body.air, body.flying = land, 0, true, 0, nil
		else
			body.y, body.ground = ny, false
		end
	else
		body.ground = false
	end
	return true
end

-- 한 걸음(dt초). 맵 아래로 떨어져 시작 자리로 돌아갔으면 "respawn"을 돌려준다.
--  가시("^")는 닿아도 시작 자리로 돌려보내지 않는다 — 사용자 2026-10-07: "가시맞고 돌아가는거 없애세요 가시맞고 돌아간다음에 몬스터랑 전투도안되고 고장나네요"
--   (2026-10-08부터는 닿으면 약한 피해를 입는다 — 위의 onSpike. 움직임은 그대로다)
--   (고장난 까닭: 화면에서만 시작 자리로 옮겨지고 서버는 그 순간이동을 믿지 않아, 그 뒤로 서버가 아는 자리와 어긋났다. 맵 아래로 떨어진 때를 위해 서버는 시작 자리로 온 보고는 받는다 — world.luau의 onMove)
P.GRAB_LOCK = 0.3 -- 사다리에서 뛰어 놓은 뒤 다시 잡지 않는 시간(초)
function P.step(scene, body, input, dt: number): string?
	local mx = input.mx or 0
	local sea = if scene.sea then SEA else nil
	-- 사다리: 잡기(↑ — 꼭대기 아래에서 · ↓ — 꼭대기의 발판 위에서, 뛰기 없이)
	--  뛰어 놓은 뒤 GRAB_LOCK초 동안은 다시 잡지 않는다 — ↑를 누른 채(폰은 막대를 비스듬히) 뛰면 바로 다시 잡혀 뛰어내릴 수 없었다(2026-10-18 검토)
	if (body.grabLock or 0) > 0 then
		body.grabLock = math.max(0, body.grabLock - dt)
	end
	if not body.climb and not body.flying and (body.grabLock or 0) <= 0 and not input.float and input.vx == nil and (input.up or (input.down and not input.jump and body.ground)) then -- (날고 있으면 잡지 않는다 — 아래 나는 탈것)
		local i, l = P.ladderAt(scene, body.x, body.y)
		if l and input.up and body.y > l.top + 0.5 then
			body.climb = i
		elseif l and input.down and math.abs(body.y - l.top) < 1 then
			body.climb, body.y = i, l.top + 1
		end
	end
	if body.climb then
		local l = (scene.ladders or {})[body.climb]
		if not l or input.float or input.vx ~= nil then
			body.climb = nil -- 사다리가 없는 장면으로 옮겼다 · 기술(대쉬)로 떨어져 나갔다
		elseif input.jump then
			body.climb = nil -- 뛰기: 놓는다(옆으로 누르고 있으면 그쪽으로 조금 뛰어내린다)
			body.grabLock = P.GRAB_LOCK
			body.vy = if mx ~= 0 then -G.JUMP * 0.5 else 0
			body.ground = false
			input = table.clone(input)
			input.jump = false
		else
			body.vx, body.vy, body.air = 0, 0, 0
			body.x = l.x
			local ny = body.y + ((if input.down then 1 else 0) - (if input.up then 1 else 0)) * CLIMB * dt
			if ny <= l.top then
				body.y, body.climb, body.ground = l.top, nil, true -- 꼭대기: 위의 발판에 선다
			elseif ny >= l.bottom then
				body.y, body.climb, body.ground = l.bottom, nil, true -- 바닥에 닿았다
			else
				body.y, body.ground = ny, false
			end
			return nil
		end
	end
	input = Wind.pre(scene, body, input, dt) -- 바람 기둥을 잡고 놓는다 · 날기를 센다(2026-12-09 S698) · 튀는 구름에서 누른 뛰기를 읽는다(2026-12-13 S741)
	if P.flyStep(scene, body, input, dt, mx, sea) then
		if body.y > scene.h * T + G.FALL_OUT then
			P.respawn(scene, body)
			return "respawn"
		end
		return nil
	end
	-- body.run · body.jump = 걸음 · 뛰는 힘의 배수(패시브 — 리븐의 날랜 몸 · 살라맨더의 뜨거운 피. 없으면 1)
	--  날개 발판으로 나는 동안(body.fly)은 그 빠르기 그대로 간다(방향을 바꾸지 못한다)
	body.vx = if input.vx ~= nil then input.vx elseif body.fly then (body.fly.now or body.fly.vx) else mx * G.RUN * (input.speed or 1) * (body.run or 1) * (if sea then sea.run else 1)
	if input.jump and not body.ground and not input.float and (body.air or 0) < G.AIR_JUMPS then
		-- 2단 점프: 공중에서 뛰기를 한 번 더 누르면 그 자리에서 다시 뛰어오른다(전 직업 — 사용자 2026-10-11). 발판에서 걸어 떨어진 뒤에도 한 번 된다.
		--  땅에 닿으면 다시 센다. 바닷속에서도 같다(뛰는 힘만 바닷속의 것)
		body.air = (body.air or 0) + 1
		body.vy = -G.JUMP * G.JUMP2 * (body.jump or 1) * (if sea then sea.jump else 1)
	elseif input.jump and body.ground and not input.float then
		body.air = 0
		if input.down and P.onPlatform(scene, body) then
			-- 하단 점프: 발판 위에서 ↓ 를 누른 채 뛰기를 누르면 그 발판을 지나 내려간다(↓ 만으로는 내려가지 않는다).
			--  사용자 2026-10-08: "하단점프가 지금 그냥 아래키만 누르면 지금 하단점프인데 아래방향+점프키 여야 하단점프되어야합니다."
			--  발을 발판의 윗면 바로 아래로 옮긴다 — 그 발판은 더 받치지 않고, 그 아래의 발판 · 땅에는 평소처럼 선다
			body.y += 1
			body.vy = 0
			body.ground = false
		else
			body.vy = -G.JUMP * (body.jump or 1) * (if sea then sea.jump else 1)
			body.ground = false
		end
	end

	local nx = body.x + body.vx * dt
	local px, py = body.x, body.y -- (이 걸음 앞의 자리 — 아래 계단에 내려서기가 본다)
	-- 계단(scene.stairs — 위 P.stairY의 머리말): 계단 위에 서 있으면 비탈을 따라 걷는다 · 끝을 벗어나면 그 끝의 높이에서 보통 걸음으로(그 층의 바닥이 받는다)
	local onStair = false -- 이 걸음을 계단 위에서 마쳤다(중력을 세지 않는다)
	if scene.stairs and body.ground and not body.lift and not body.fly then
		local si, st = P.stairAt(scene, body.x, body.y, P.STAIR_ON)
		if st and body.stairOff ~= si then
			local sy = P.stairY(st, nx)
			body.stairTop = math.min(body.stairTop or body.y, body.y) -- (이 계단 위에서 가장 높이 있던 자리)
			if sy then
				if not P.solidBox(scene, nx, sy) then
					body.x, body.y = nx, sy
				end
				onStair = true
			else
				local top = (nx < st.x0) == (st.x0 < st.x1)
				body.y = if top then st.y0 else st.y1
				if not top and st.y1 - body.stairTop >= P.STAIR_OFF then
					body.stairOff = si -- 걸어 내려와 아래 끝으로 나섰다: 발치를 벗어날 때까지 다시 올라서지 않는다
				end
			end
		end
	end
	if not onStair then
		local x0 = body.x
		if not P.solidBox(scene, nx, body.y) then
			body.x = nx
		end
		-- 바닥을 걷다가 계단에: 발치에서 오르는 쪽으로 걸으면 올라선다(↓를 누르면 지나간다) · 위 끝에서는 윗면에 붙어 걸어 내려간다
		body.stairTop = nil
		if scene.stairs and body.stairOff then
			-- 내려온 계단의 발치(윗면이 발에서 STAIR_UP점 안 · 아래 끝과 벽 사이)를 벗어났으면 잊는다 — 뛰어도 잊는다(발치에서 뛰면 계단 위에 내려선다)
			local st = scene.stairs[body.stairOff]
			local sy = if st then P.stairY(st, body.x) else nil
			local atFoot = st ~= nil and body.ground == true
				and ((sy ~= nil and body.y - sy >= 0 and body.y - sy <= P.STAIR_UP) or (sy == nil and math.abs(body.x - st.x1) <= P.STAIR_UP and math.abs(body.y - st.y1) < P.STAIR_ON))
			if not atFoot then
				body.stairOff = nil
			end
		end
		if scene.stairs and body.ground and not body.lift and not body.fly then
			for si, st in scene.stairs do
				local sy = P.stairY(st, body.x)
				if sy then
					local gap = body.y - sy -- (+ = 윗면이 발보다 높다)
					local uphill = (body.x - x0) * (st.x0 - st.x1) > 0
					if body.stairOff == si and not (input.up and uphill) then
						-- 방금 걸어 내려온 계단: 올라서지 않는다(1층 바닥을 걷는다) — ↑를 누른 채 오르는 쪽으로 걸으면 올라선다
					elseif gap == 0 then
						onStair = true
					elseif ((gap > 0 and gap <= P.STAIR_UP and uphill and not input.down) or (gap < 0 and -gap <= P.STAIR_DOWN)) and not P.solidBox(scene, body.x, sy) then
						body.y = sy
						onStair = true
					end
					if onStair then
						body.stairOff = nil
						break
					end
				end
			end
		end
	end

	body.vy = if input.float or onStair then 0 elseif body.lift then -WIND.rise else math.min(body.vy + G.GRAVITY * (if sea then sea.grav else 1) * dt, if sea then sea.fall else G.MAX_FALL) -- 대쉬 중에는 높이를 지킨다
	local ny = body.y + body.vy * dt
	if onStair then
		body.ground, body.air = true, 0 -- 계단 위: 윗면에 붙어 있다(떨어지지 않는다 · 2단 점프를 다시 쓴다)
	elseif input.float then
		-- 떨어지지 않는다
	elseif body.vy >= 0 then
		-- 내려가는 중: 막힌 칸이나 발판 윗면에 선다
		local land: number? = nil
		local ty = math.floor(body.y / T)
		while ty <= math.floor(ny / T) and land == nil do
			for tx = math.floor((body.x - HALF) / T), math.floor((body.x + HALF - 1) / T) do
				local k = P.cell(scene, tx, ty)
				if k == "#" or (k == "=" and body.y <= ty * T) then
					land = ty * T
					break
				end
			end
			ty += 1
		end
		-- 계단의 윗면(얇은 발판처럼 — 이 걸음 앞에 발이 윗면보다 위에 있었을 때만 · 칸의 땅보다 먼저 닿으면 거기에).
		--  「위에 있었다」는 걸음 앞의 가로 자리(px)의 윗면에 견준다: 오르는 쪽으로 가며 내려서면 가로로 옮긴 만큼 윗면이 높아져, 옮긴 뒤의 자리로 견주면 비탈을 뚫고 떨어졌다
		for _, st in scene.stairs or {} do
			local sy = P.stairY(st, body.x)
			if sy and py <= (P.stairY(st, px) or sy) and ny >= sy and (land == nil or sy < land) then
				land = sy
				body.stairOff = nil -- (뛰어서 계단 위에 내려선다 — 그 계단을 걷는다)
			end
		end
		if land ~= nil and ny >= land then
			body.y, body.vy, body.ground = land, 0, true
			body.air = 0 -- 땅에 닿았다: 2단 점프를 다시 쓴다
		else
			body.y, body.ground = ny, false
		end
	elseif P.solidBox(scene, body.x, ny) then
		body.vy = 0 -- 머리가 닿았다
	else
		body.y, body.ground = ny, false
	end

	Wind.post(scene, body, input) -- 튀는 구름에 내려섰으면 튕긴다 · 땅에 닿으면 날기가 끝난다
	if body.y > scene.h * T + G.FALL_OUT then
		P.respawn(scene, body)
		return "respawn"
	end
	return nil
end

-- 지금 보일 동작 이름(서 있기 · 달리기 · 뛰기 · 떨어지기)
function P.clipOf(body, mx: number): string
	if body.climb then
		return "climb" -- 사다리: 오르기 동작(사용자 2026-10-16 밤 — 오르내릴 때만 장이 넘어간다: boot)
	end
	if not body.ground then
		return if body.vy < 0 then "jump" else "fall"
	end
	return if mx ~= 0 then "run" else "idle"
end

return P
