-- 바람(scene.winds — 10지역 구름 군도부터 · 2026-12-09 S698 사용자: "마을에서 바람타고 다니는 재미있는 요소들도 만들고"):
--  lift = 바람 기둥 · cloud = 튀는 구름 · pad = 날개 발판. 숫자 = 공방 combat.js의 wind(rules.wind — 제가 정한 것).
--  공방 「횡스크롤 시험」 탭(dino-workshop/js/lune/wind.js)과 같은 셈이다 — physics.luau의 P.step이 걸음 앞(Wind.pre) · 뒤(Wind.post)에 부른다.
--  장면의 바람(도트 — 공방 tools/build_lune_maps.mjs가 maps.js의 winds 칸을 도트로 바꾼다):
--   { k = "lift", x1, x2, top, bottom }   바람 기둥: 가로 x1 ~ x2 · 바닥(풍구가 놓인 땅의 윗면) bottom에서 꼭대기 top까지
--   { k = "cloud", x1, x2, y }             튀는 구름: 그 칸들은 얇은 발판(=)이다 · 윗면 y
--   { k = "pad", x1, x2, y, vx, vy }       날개 발판: 땅 위(윗면 y)의 x1 ~ x2 · 날아가는 첫 빠르기(점/초 — 그다음은 보통의 중력)
--   zone = { x1, y1, x2, y2 }               (게임 export가 붙인다) 그 바람이 몸을 옮길 수 있는 넓이 — 서버가 자리 보고를 받을 때 본다(world.luau)
--  조사(LUNE_PLAN S698): 메이플 츄츄 아일랜드의 기류(「내려가려고 뛰어내렸는데 다시 올라오는」 불만 → 위에서 떨어지는 사람은 잡지 않는다) · Celeste의 흰 구름 · 동키콩의 발사 통
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local G = require(script.Parent.Parent.config.game)

local W = COMBAT.rules.wind
local HALF = G.BOX_W / 2

local Wind = {}
Wind.W = W

-- 그 자리가 바람 기둥 안인가(꼭대기는 빼고 바닥은 넣는다 — 풍구 위에 선 사람)
function Wind.inLift(l, x: number, y: number): boolean
	return x >= l.x1 and x <= l.x2 and y > l.top + 0.5 and y <= l.bottom + 0.5
end

-- 그 자리에 선 사람이 딛고 있는 튀는 구름 · 날개 발판(몸 상자가 그 칸들에 걸치면)
local function standOn(w, body): boolean
	return math.abs(body.y - w.y) < 0.5 and body.x + HALF > w.x1 and body.x - HALF < w.x2
end

function Wind.padAt(scene, body)
	if not scene.winds or not body.ground then
		return nil, nil
	end
	for i, w in scene.winds do
		if w.k == "pad" and standOn(w, body) then
			return i, w
		end
	end
	return nil, nil
end

-- 날개 발판 위에서 ↑(폰 = 상호작용 단추): 정해진 곳으로 날아간다. 날았으면 그 발판
--  발판의 어디에서 뛰든 같은 길로 난다: 처음 얼마 동안 발판의 가운데에서 난 길로 옮겨 붙는다(CENTER점/초 — 2026-12-13 S741. 전에는 선 자리만큼 어긋난 길로 날아,
--   4층 발판의 왼쪽 끝 10점에서 날면 1층까지 가지 못하고 4층의 오른쪽 끝에 도로 내려섰다)
--  나는 동안은 방향을 바꾸지 못하고 공중 뛰기도 없다(body.air = 다 쓴 것으로) · 땅에 닿거나 기술로 움직이면 끝난다
local CENTER = 120
function Wind.launch(scene, body)
	local _, w = Wind.padAt(scene, body)
	if not w then
		return nil
	end
	body.fly = { vx = w.vx, t = 0, off = (w.x1 + w.x2) / 2 - body.x, now = w.vx } -- now = 이 걸음의 옆 빠르기(physics가 쓴다)
	body.vy, body.ground, body.lift, body.climb = w.vy, false, nil, nil
	body.air = G.AIR_JUMPS
	body.launched = (body.launched or 0) + 1 -- 화면이 소리 · 바람 자국을 낸다(바뀐 것을 본다)
	return w
end

-- 뛰기를 조금 늦게 · 조금 일찍 눌러도 높이 튄다(초 — 2026-12-13 S741 · 제가 정한 것)
--  전에는 내려서는 그 걸음에 뛰기를 누르고 있을 때만 높이 튀었다: 튄 바로 뒤에 누르면 공중 뛰기가 되어 382로 오르던 것이 229로 깎였다(114점 → 42점 — 눌렀더니 더 낮게 뛴다)
local LATE, EARLY = 0.25, 0.12

-- 걸음 앞에서 입력을 고친다(받은 표는 그대로 둔다)
local function with(input, key: string, value: any)
	local t = table.clone(input)
	t[key] = value
	return t
end

-- 곧(EARLY초 안에) 내려설 튀는 구름의 번호
local function cloudSoon(scene, body): number?
	if (body.vy or 0) <= 0 then
		return nil
	end
	local x, fall = body.x + (body.vx or 0) * EARLY, (body.vy + G.GRAVITY * EARLY / 2) * EARLY
	for i, w in scene.winds do
		if w.k == "cloud" and body.y <= w.y and w.y - body.y <= fall and x + HALF > w.x1 and x - HALF < w.x2 then
			return i
		end
	end
	return nil
end

-- 걸음 앞: 날기를 세고, 바람 기둥을 잡고 놓고, 튀는 구름에서 누른 뛰기를 읽는다. 이 걸음에 쓸 입력을 돌려준다(고칠 것이 없으면 받은 그대로)
--  input.calm = 쓰러짐 · 대화 · 장면이 도는 동안(boot) · 펫(rideView) — 바람이 몸을 잡지 않는다(타던 기둥도 놓는다 · 튀는 구름은 그냥 발판이다)
--  input.cast = 제자리에서 쓰는 기술(몸을 밀고 나가지 않는다 — boot): 날개 발판으로 날던 길을 그대로 잇는다(2026-12-13 S741 — 전에는 나는 동안 공격하면 그 자리에서 떨어졌다)
function Wind.pre(scene, body, input, dt: number): any
	local list = scene.winds
	if not list then
		body.lift, body.fly, body.cloud, body.through, body.early = nil, nil, nil, nil, nil
		return input
	end
	if (body.windLock or 0) > 0 then
		body.windLock = math.max(0, body.windLock - dt)
	end
	if input.calm or body.climb then
		body.lift, body.fly, body.through, body.early = nil, nil, nil, nil
		return input
	end
	if body.fly then
		if input.cast then
			input = with(input, "float", false)
			input.vx = nil
		end
		body.fly.t += dt
		local near = math.clamp(body.fly.off or 0, -CENTER * dt, CENTER * dt)
		body.fly.off, body.fly.now = (body.fly.off or 0) - near, body.fly.vx + near / dt
		if input.vx ~= nil or input.float or body.fly.t > W.flyMax then
			body.fly = nil -- 기술로 움직였다(대쉬) · 너무 오래(벽에 걸렸다)
		end
	end
	if input.float then
		return input -- 떨어지지 않는 기술(대쉬 · 떠서 쓰는 스킬): 바람 기둥은 그 높이에 멈췄다가 끝나면 이어 오른다(2026-12-13 S741 — 전에는 기둥을 놓아 바닥까지 떨어졌다). 옆으로 나갔으면 다음 걸음에 놓는다
	end
	if body.lift then
		local l = list[body.lift]
		if not l or l.k ~= "lift" then
			body.lift = nil
		elseif body.y <= l.top + 0.5 then
			body.lift, body.vy, body.air = nil, -W.pop, 0 -- 꼭대기: 튕겨 나온다(위에 깔린 얇은 발판을 지나 그 위에 내려선다)
		elseif not Wind.inLift(l, body.x, body.y) then
			body.lift = nil -- 옆으로 걸어 나갔다(그때의 빠르기 그대로 떨어진다)
		elseif input.jump or input.down then
			body.lift, body.windLock = nil, W.lock -- 뛰기 = 내린다(뛰기는 그대로 공중 뛰기가 된다) · ↓ = 놓고 떨어진다
		end
	end
	if not body.lift and not body.fly and (body.windLock or 0) <= 0 then
		for i, l in list do
			-- 잡는 때: 올라가는 중에 들어왔다(풍구 위에서 뛰었다 · 뛰어 들어왔다). 위에서 떨어지는 사람 · 날개 발판으로 나는 사람은 잡지 않는다
			--  (2026-12-10 S700 — 전에는 풍구 위에 서기만 해도 잡았다: 풍구를 길에 두면 지나가는 사람이 끌려 올라가고 위층에서 내려온 사람이 다시 끌려 올라갔다. 공방 js/lune/wind.js와 같다)
			if l.k == "lift" and Wind.inLift(l, body.x, body.y) and not body.ground and (body.vy or 0) < 0 then
				body.lift, body.fly, body.cloud, body.through, body.early = i, nil, nil, nil, nil
				body.ground, body.air = false, 0
				break
			end
		end
	end
	if body.cloud then
		body.cloudT = (body.cloudT or 0) + dt
	end
	if input.jump and not body.ground and not body.lift and not body.fly then
		local soon = cloudSoon(scene, body)
		if input.down and (body.cloud or soon) then
			-- 구름에서 튀는 동안 ↓ + 뛰기 = 하단 점프: 오르던 것을 멈추고 이 구름을 지나 내려간다(2026-12-13 S741 — 구름에 서지 않으므로 튀는 동안 누른다)
			body.through, body.vy = body.cloud or soon, math.max(body.vy, 0)
			input = with(input, "jump", false)
		elseif body.cloud and not body.cloudHi and body.cloudT <= LATE then
			body.cloudHi = true
			body.vy = math.min(body.vy, -(W.bounceHi - G.GRAVITY * body.cloudT)) -- 처음부터 높이 튄 것처럼
			input = with(input, "jump", false)
		elseif soon then
			body.early, body.through = true, nil -- 내려서면 높이 튄다(공중 뛰기를 쓰지 않는다)
			input = with(input, "jump", false)
		elseif body.cloud and body.vy < -G.JUMP * G.JUMP2 * (body.jump or 1) then
			input = with(input, "jump", false) -- 공중 뛰기보다 빠르게 오르는 중: 쓰지 않고 남겨 둔다(뛰기가 오르던 것을 깎지 않는다)
		end
	end
	if body.through then
		body.throughV = body.vy
	end
	return input
end

-- 걸음 뒤: 튀는 구름에 내려섰으면 튕긴다(뛰기를 누르고 있으면 더 높이) · 땅에 닿으면 날기가 끝난다
--  2026-12-13 S741 사용자 "구름에서 아래키누르면 안튀고": 전에는 ↓를 누르고 있으면 그 위에 섰다(S698 — 제가 정한 것) → 늘 튄다. 내려가려면 튀는 동안 ↓ + 뛰기(위 pre의 through)
function Wind.post(scene, body, input)
	if not scene.winds or not body.ground then
		return
	end
	local through, early = body.through, body.early
	body.fly, body.cloud, body.through, body.early = nil, nil, nil, nil
	if input.calm or input.float then
		return
	end
	for i, w in scene.winds do
		if w.k == "cloud" and standOn(w, body) then
			if through == i then
				body.y += 1 -- 발을 윗면 바로 아래로(physics의 하단 점프와 같다) · 떨어지던 빠르기 그대로
				body.vy, body.ground = body.throughV or 0, false
				return
			end
			local hi = (input.hold or early) == true
			body.vy = -(if hi then W.bounceHi else W.bounce)
			body.ground, body.air = false, 0
			body.bounced = (body.bounced or 0) + 1 -- 화면이 구름을 누르고 소리를 낸다(바뀐 것을 본다)
			body.cloud, body.cloudX = i, body.x -- 튕겨 떠 있는 동안 길찾기가 본다(어느 구름의 어디서 튕겼나 — ui/navi.luau Navi.footing · 2026-12-13 S740). 다른 데 내려서면 지운다
			body.cloudT, body.cloudHi = 0, hi
			return
		end
	end
end

-- 그 자리를 품은 바람의 번호(서버 — 자리 보고 · 떠 있는 검사가 본다: world.luau). zone이 없으면(공방 장면) 보지 않는다
function Wind.zoneAt(scene, x: number, y: number): number?
	for i, w in scene.winds or {} do
		local z = w.zone
		if z and x >= z[1] and x <= z[3] and y >= z[2] and y <= z[4] then
			return i
		end
	end
	return nil
end

-- 두 자리를 함께 품은 바람이 있는가(서버 — 앞 자리 · 새 자리가 같은 바람의 넓이 안이면 이동 몫을 세지 않는다: world.luau onMove)
function Wind.within(scene, ax: number, ay: number, bx: number, by: number): boolean
	for _, w in scene.winds or {} do
		local z = w.zone
		if z and ax >= z[1] and ax <= z[3] and ay >= z[2] and ay <= z[4] and bx >= z[1] and bx <= z[3] and by >= z[2] and by <= z[4] then
			return true
		end
	end
	return false
end

return Wind
