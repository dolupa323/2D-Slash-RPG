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
--  나는 동안은 방향을 바꾸지 못하고 공중 뛰기도 없다(body.air = 다 쓴 것으로) · 땅에 닿거나 기술로 움직이면 끝난다
function Wind.launch(scene, body)
	local _, w = Wind.padAt(scene, body)
	if not w then
		return nil
	end
	body.fly = { vx = w.vx, t = 0 }
	body.vy, body.ground, body.lift, body.climb = w.vy, false, nil, nil
	body.air = G.AIR_JUMPS
	body.launched = (body.launched or 0) + 1 -- 화면이 소리 · 바람 자국을 낸다(바뀐 것을 본다)
	return w
end

-- 걸음 앞: 날기를 세고, 바람 기둥을 잡고 놓는다.
--  input.calm = 쓰러짐 · 대화 · 장면이 도는 동안(boot) — 바람이 몸을 잡지 않는다(타던 기둥도 놓는다)
function Wind.pre(scene, body, input, dt: number)
	local list = scene.winds
	if not list then
		body.lift, body.fly = nil, nil
		return
	end
	if (body.windLock or 0) > 0 then
		body.windLock = math.max(0, body.windLock - dt)
	end
	if input.float or input.calm or body.climb then
		body.lift, body.fly = nil, nil -- 대쉬(떨어지지 않는 기술) · 사다리
		return
	end
	if body.fly then
		body.fly.t += dt
		if input.vx ~= nil or body.fly.t > W.flyMax then
			body.fly = nil -- 기술로 움직였다 · 너무 오래(벽에 걸렸다)
		end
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
				body.lift, body.fly, body.cloud = i, nil, nil
				body.ground, body.air = false, 0
				break
			end
		end
	end
end

-- 걸음 뒤: 튀는 구름에 내려섰으면 튕긴다(뛰기를 누르고 있으면 더 높이 · ↓를 누르고 있으면 그 위에 선다) · 땅에 닿으면 날기가 끝난다
function Wind.post(scene, body, input)
	if not scene.winds or not body.ground then
		return
	end
	body.fly, body.cloud = nil, nil
	if input.down or input.calm or input.float then
		return
	end
	for i, w in scene.winds do
		if w.k == "cloud" and standOn(w, body) then
			body.vy = -(if input.hold then W.bounceHi else W.bounce)
			body.ground, body.air = false, 0
			body.bounced = (body.bounced or 0) + 1 -- 화면이 구름을 누르고 소리를 낸다(바뀐 것을 본다)
			body.cloud, body.cloudX = i, body.x -- 튕겨 떠 있는 동안 길찾기가 본다(어느 구름의 어디서 튕겼나 — ui/navi.luau Navi.footing · 2026-12-13 S740). 다른 데 내려서면 지운다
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
