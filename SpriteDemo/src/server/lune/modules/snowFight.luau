-- 마을 눈싸움의 서버(2026-11-28 사용자: "마을에서 눈 주워서 던저서 플레이어끼리 맞추고 데미지 1 입고 눈싸움하는 그런 재미있는 요소도 만들어줘 눈집어서 던지는 눈싸움").
--  world.luau의 Net.OnServer("Snow")가 부른다. 셈 = shared/lune/sim/snowball.luau(포물선 · 맞음) · 수 = 공방 design/winter.js WINTER.event.snowball.
--  "scoop" = 눈덩이 하나(max까지 · scoop초에 하나) · "throw" = 보는 쪽으로 하나(gap초에 하나).
--   던지면 같은 맵의 모두에게 SnowFly(던진 사람의 화면은 제가 먼저 그렸다 — 받으면 건너뛴다) · 맞는 사람은 서버가 던지는 순간의 자리로 셈하고, 눈덩이가 닿는 때에
--   그 사람이 아직 그 자리 가까이(slack)에 있으면 맞는다: 체력 dmg(1 아래로는 내려가지 않는다 — 쓰러지지 않는다) · 그 사람에게 Hurt(붉은 숫자 · 깜박임) · 같은 맵의 모두에게 SnowHit(흰 눈가루).
--   맞힌 수 = 던진 사람의 계정(acct.wn.snow) — titleAt번째에 칭호 「눈싸움 대장」.
--  든 눈덩이는 저장하지 않는다(맵을 옮기면 0 — 다른 마을로 가져가지 않는다). 때 · 곳(겨울 이벤트 동안의 마을)은 서버의 시계로 다시 본다(관리자의 미리 보기면 그 날짜).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Snow = require(lune.sim.snowball)
local Winter = require(lune.sim.winter)

local SnowFight = {}
SnowFight.SLACK = 16 -- 눈덩이가 닿을 때 맞는 사람이 처음 자리에서 이만큼(도트)까지 움직였어도 맞는다

-- 그 사람이 지금 든 눈덩이의 수(다른 맵에서 든 것은 버린다)
local function have(s): number
	if s.snowScene ~= s.scene then
		s.snowScene, s.snowBalls = s.scene, 0
	end
	return s.snowBalls or 0
end
SnowFight.have = have

-- deps = { sessions = { [player] = 세션 }, toRoom(장면, 이름, …), fire(이름, player, …), title(세션, 칭호 이름표), clock() = os.clock 대신(시험) }
function SnowFight.on(s, what: any, dir: any, deps)
	local h = s.hero
	if not h or not h.alive then
		return
	end
	local at = Winter.clock() + (s.evShift or 0)
	if not Snow.on(s.scene, at) then
		return
	end
	local D = Snow.DATA
	local now = if deps.clock then deps.clock() else os.clock()
	local n = have(s)
	if what == "scoop" then
		-- (화면은 scoop초마다 보낸다 — 서버는 조금 너그럽게: 0.8배)
		if n < D.max and now - (s.snowScoopAt or -99) >= D.scoop * 0.8 then
			s.snowScoopAt = now
			s.snowBalls = n + 1
		end
		deps.fire("SnowHave", s.player, s.snowBalls or 0)
		return
	elseif what ~= "throw" then
		return
	end
	if n <= 0 or now - (s.snowThrowAt or -99) < D.gap * 0.8 then
		deps.fire("SnowHave", s.player, n)
		return
	end
	local d = if dir == -1 then -1 else 1
	s.snowThrowAt = now
	s.snowBalls = n - 1
	local hx, hy = Snow.hand(h.x, h.y, d)
	local targets, byId = {}, {}
	for _, t in deps.sessions do
		if t ~= s and t.scene == s.scene and t.hero and t.hero.alive and t.player then
			local id = t.player.UserId
			table.insert(targets, { id = id, x = t.hero.x, y = t.hero.y })
			byId[id] = { s = t, x = t.hero.x, y = t.hero.y }
		end
	end
	deps.toRoom(s.scene, "SnowFly", s.scene, s.player.UserId, hx, hy, d)
	deps.fire("SnowHave", s.player, s.snowBalls)
	local id, tt, bx, by = Snow.hit(hx, hy, d, targets)
	if not id then
		return
	end
	local scene = s.scene
	local function land()
		local e = byId[id]
		local t = e and e.s
		if not t or t.scene ~= scene or not t.hero or not t.hero.alive then
			return
		end
		if math.abs(t.hero.x - e.x) > SnowFight.SLACK or math.abs(t.hero.y - e.y) > SnowFight.SLACK * 2 then
			return -- 그새 비켰다
		end
		local hp = t.hero.hp or 1
		t.hero.hp = math.max(1, hp - D.dmg) -- (쓰러지지 않는다)
		t.dirty = true
		deps.fire("Hurt", t.player, { dmg = D.dmg, hp = t.hero.hp, from = "snow", dead = false })
		if deps.sendSelf then
			deps.sendSelf(t) -- (체력 띠 — 몬스터에게 맞은 때와 같은 길)
		end
		deps.toRoom(scene, "SnowHit", scene, id, bx, by, D.dmg, s.player.UserId)
		if s.acct then
			s.acct.wn = s.acct.wn or Winter.new()
			local count, reached = Snow.count(s.acct.wn)
			s.dirty = true
			deps.fire("SnowHave", s.player, have(s), count)
			if reached then
				deps.title(s, D.title)
			end
		end
	end
	if deps.now then
		land() -- (시험: 기다리지 않는다)
	else
		task.delay(tt, land)
	end
end

return SnowFight
