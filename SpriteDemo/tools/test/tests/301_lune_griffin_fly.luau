-- 「달의 계승자」 — 나는 탈것 「달빛 그리폰」(2026-12-19 S804p — 사용자 "그리핀 현재처럼 걷고,대시가아니라 아예 자유롭게 날아다니는 탈것으로 만들어야하고, 공중에서 대시도되고,
--  대시 이펙트,모션도 아예다르게해야해"). 보는 것:
--  ① 자료: 그리폰 금 · 은 · 동에만 fly(rise · sink · top) · 오르는 빠르기가 서버의 몫(위로 1초 240점) 안 · 그림에 날기 · 대시 동작(+ 앞 그림)이 있다
--  ② 움직임(shared/lune/sim/physics.luau P.flyStep): 땅에서는 전처럼 뛴다 · 공중에서 뛰기 = 날기 · 아무것도 누르지 않으면 그 높이에 떠 있다 · ↑ 오름(top까지) · ↓ 내림 ·
--     ←→ 탄 빠르기 · 막힌 칸에 막힌다 · 땅 · 발판에 내려서면 끝 · 사다리를 잡지 않는다 · 나는 탈것이 아니면 · 바닷속 · 떠서 쓰는 기술 중에는 날지 않는다 ·
--     내리면 떨어진다 · 날며 탄 채 대쉬는 비스듬히도
--  ③ 서버(world.luau World.flyRider · hoverStep): 나는 탈것을 탄 동안은 공중에 오래 있어도 땅으로 옮기지 않는다 · 다른 탈것 · 내린 뒤에는 전처럼
--  ④ 화면(client/lune/rideView.luau RideView.aloft): 날기 그림은 땅 · 발판이 FLY_CLEAR점 아래에 없을 때만(날개 끝이 땅에 박히지 않게)
local G = req("ReplicatedStorage/shared/lune/config/game")
local P = req("ReplicatedStorage/shared/lune/sim/physics")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local DT = 1 / 60
local T = G.TILE

-- ① 자료
local GRIFFIN = { mount_top200_griffin = true, mount_top200_griffin_s = true, mount_top200_griffin_b = true, mount_top200_griffin_r = true, mount_top200_griffin_p = true, mount_remnant = true } -- (mount_remnant = 하드 잔재의 탈것 「되살아난 잔재」 — 2026-12-30 S910)
local FM = nil
local seen = 0
for _, m in RIDE.mounts do
	if GRIFFIN[m.id] then
		seen += 1
		local f = m.fly
		expect(typeof(f) == "table" and f.rise > 0 and f.sink > 0 and typeof(f.top) == "number", m.id .. ": 나는 탈것(fly)")
		if f then
			FM = FM or f
			expect(f.rise <= 240, m.id .. ": 오르는 빠르기가 서버의 몫(위로 1초 240점) 안 — " .. f.rise)
			expect(f.top >= 40, m.id .. ": 가장 높은 곳에서도 탄 영웅의 머리가 화면 안 — top " .. f.top)
		end
		expect(typeof(m.dash) == "table", m.id .. ": 날며 쓰는 탄 채 대쉬가 있다")
		local c = CHARS.chars[m.id]
		expect(c ~= nil, m.id .. ": 그림")
		if c then
			for _, k in { "fly", "dash" } do
				local a, b = c.clips[k], c.clips[k .. "_front"]
				local n = a and #a.frames or 0
				expect(n > 0 and b ~= nil and #b.frames == n, m.id .. ": " .. k .. " 동작과 앞 그림의 장 수가 같다 — " .. n)
				expect(m.bob[k] ~= nil and #m.bob[k] == n, m.id .. ": " .. k .. " 장마다 영웅의 자리(bob)")
			end
		end
	else
		expect(m.fly == nil, m.id .. ": 나는 탈것이 아니다")
	end
end
eq(seen, 6, "그리폰 금 · 은 · 동 · 루비 · 사파이어 · 되살아난 잔재")
expect(typeof(RIDE.mountFly) == "table", "나는 탈것의 기본값(mountFly)")
FM = FM or { rise = 110, sink = 140, top = 64 }

-- ② 움직임: 시험 맵(12 x 12칸 · 바닥 맨 아래 줄 · 2줄째 천장 덩어리(6 ~ 9칸) · 6줄째 발판(8 ~ 10칸) · 발판 아래 사다리)
local rows = {
	"............",
	"............",
	"......####..",
	"............",
	"............",
	"............",
	"........===.",
	"............",
	"............",
	"............",
	"............",
	"############",
}
local FLOOR, PLAT = 11 * T, 6 * T
local sc = { w = 12, h = 12, spawn = { x = 24, y = FLOOR }, rows = rows, ladders = { { x = 9.5 * T, top = PLAT, bottom = FLOOR } } }
local function step(body, input, seconds)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		P.step(sc, body, input, DT)
		input.jump = false
	end
end
local SPEED = RIDE.mountSpeed or 1
local b = P.newBody(sc)
step(b, { mx = 0, flyMount = FM, speed = SPEED }, 0.5)
expect(b.ground and b.y == FLOOR and not b.flying, "땅에 선다")
step(b, { mx = 0, jump = true, flyMount = FM, speed = SPEED }, DT)
expect(not b.flying and b.vy < 0 and not b.ground, "땅에서 뛰기 = 전처럼 뛴다(날지 않는다)")
step(b, { mx = 0, flyMount = FM, speed = SPEED }, 0.1)
step(b, { mx = 0, jump = true, flyMount = FM, speed = SPEED }, DT)
expect(b.flying == true, "공중에서 뛰기 = 날기 시작")
local y0 = b.y
step(b, { mx = 0, flyMount = FM, speed = SPEED }, 1)
expect(b.flying and b.y == y0 and not b.ground, "아무것도 누르지 않으면 그 높이에 떠 있다(1초)")
step(b, { mx = 0, up = true, flyMount = FM, speed = SPEED }, 0.5)
expect(math.abs((y0 - b.y) - FM.rise * 0.5) <= 2, ("↑ = 1초에 rise점 오른다 — 0.5초에 %.1f점"):format(y0 - b.y))
step(b, { mx = 0, up = true, flyMount = FM, speed = SPEED }, 3)
expect(b.flying and math.abs(b.y - FM.top) < 0.01, "↑를 계속 눌러도 top보다 위로는 가지 않는다 — " .. b.y)
local x0 = b.x
step(b, { mx = -1, flyMount = FM, speed = SPEED }, 0.05)
step(b, { mx = 1, flyMount = FM, speed = SPEED }, 0.25)
expect(b.x > x0 and math.abs(b.y - FM.top) < 0.01, "→ = 날며 옆으로 · 높이는 그대로")
-- 천장 덩어리(2줄째 · x 6 ~ 9칸) 밑에서 ↑: 막힌 칸에 들어가지 않는다
b.x, b.y = 7.5 * T, 6 * T
step(b, { mx = 0, up = true, flyMount = FM, speed = SPEED }, 1)
expect(b.flying and not P.solidBox(sc, b.x, b.y) and b.y < 6 * T and b.y > 3 * T, "막힌 칸 밑에서 오르면 머리가 닿는 곳에서 멈춘다 — " .. b.y)
-- 옆의 벽: 천장 덩어리 왼쪽에서 → 로 가도 막힌 칸에 들어가지 않는다
b.x, b.y = 4 * T, 3.5 * T
step(b, { mx = 1, flyMount = FM, speed = SPEED }, 1)
expect(not P.solidBox(sc, b.x, b.y) and b.x < 6 * T and b.x > 5 * T, "날며 옆의 막힌 칸에 들어가지 않는다 — x " .. b.x)
-- ↓ = 내려가 땅에 내려서면 날기 끝
b.x, b.y = 24, 8 * T
step(b, { mx = 0, down = true, flyMount = FM, speed = SPEED }, 2)
expect(not b.flying and b.ground and b.y == FLOOR, "↓ = 내려가 땅에 내려서면 날기가 끝난다")
-- 발판 위로 내려가면 발판에 선다
step(b, { mx = 0, jump = true, flyMount = FM, speed = SPEED }, DT)
step(b, { mx = 0, flyMount = FM, speed = SPEED }, 0.1)
step(b, { mx = 0, jump = true, flyMount = FM, speed = SPEED }, DT)
b.x, b.y = 9 * T, 5 * T
step(b, { mx = 0, down = true, flyMount = FM, speed = SPEED }, 1)
expect(not b.flying and b.ground and b.y == PLAT, "발판 위로 내려가면 발판에 선다 — " .. b.y)
-- 사다리 곁에서 ↑: 날고 있으면 잡지 않는다
b.flying, b.ground, b.x, b.y, b.vy = true, false, 9.5 * T, 9 * T, 0
step(b, { mx = 0, up = true, flyMount = FM, speed = SPEED }, 0.2)
expect(b.climb == nil and b.flying and b.y < 9 * T, "날고 있으면 사다리를 잡지 않고 그대로 오른다")
-- 내리면(flyMount 없음) 날기가 끝나고 떨어진다
local yd = b.y
step(b, { mx = 0 }, 0.8) -- (오르던 중이면 잠깐 더 오르다 떨어진다)
expect(not b.flying and b.y > yd, ("탈것에서 내리면 떨어진다 — y %s → %s · flying %s · climb %s · ground %s"):format(tostring(yd), tostring(b.y), tostring(b.flying), tostring(b.climb), tostring(b.ground)))
-- 나는 탈것이 아니면 공중에서 뛰어도 날지 않는다
local w = P.newBody(sc)
step(w, { mx = 0 }, 0.5)
step(w, { mx = 0, jump = true }, DT)
step(w, { mx = 0 }, 0.1)
step(w, { mx = 0, jump = true }, DT)
expect(not w.flying, "나는 탈것이 아니면 날지 않는다")
-- 떠서 쓰는 기술 중(float)에는 날기 시작하지 않는다
local f = P.newBody(sc)
step(f, { mx = 0 }, 0.5)
step(f, { mx = 0, jump = true, flyMount = FM }, DT)
step(f, { mx = 0, flyMount = FM }, 0.1)
step(f, { mx = 0, jump = true, float = true, flyMount = FM }, DT)
expect(not f.flying, "떠서 쓰는 기술 중에는 날기 시작하지 않는다")
-- 바닷속 맵에서는 날지 않는다
local sea = { w = 12, h = 12, spawn = { x = 24, y = FLOOR }, rows = rows, ladders = {}, sea = true }
local s = P.newBody(sea)
for _ = 1, 30 do
	P.step(sea, s, { mx = 0, flyMount = FM }, DT)
end
s.y, s.ground = 8 * T, false
P.step(sea, s, { mx = 0, jump = true, flyMount = FM }, DT)
P.step(sea, s, { mx = 0, jump = true, flyMount = FM }, DT)
expect(not s.flying, "바닷속 맵에서는 날지 않는다")
-- 날며 탄 채 대쉬(boot의 rideDashTry — vx · vy를 준다): 비스듬히 위로
local d = P.newBody(sc)
d.flying, d.ground, d.x, d.y = true, false, 24, 9 * T
local dx0, dy0 = d.x, d.y
step(d, { mx = 0, vx = 360 * 0.7071, vy = -360 * 0.7071, float = true, down = false, flyMount = FM, speed = SPEED }, 0.1)
expect(d.flying and d.x - dx0 > 20 and dy0 - d.y > 20, ("날며 대쉬 = 비스듬히 위로 — 가로 %.1f · 세로 %.1f"):format(d.x - dx0, dy0 - d.y))

-- ③ 서버
local function json(v)
	if typeof(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = json(x)
	end
	return out
end
local disk = {}
local handlers, fired = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(fired, { name = name, player = player, args = { ... } })
	end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local names = {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return json(disk[id]) end,
	saveAccount = function(id, value)
		disk[id] = json(value)
		return true
	end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id)
		if names[key] ~= nil and names[key] ~= id then
			return false
		end
		names[key] = id
		return true
	end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end,
	rankRemove = function() end,
	rankTop = function() return {} end,
	rankInfoSet = function() end,
	rankInfoGet = function() return nil end,
	rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, json(fn(nil)) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local p1 = { UserId = 7501, Name = "u7501", DisplayName = "u7501", attrs = {} }
p1.SetAttribute = function(self, k, v) self.attrs[k] = v end
p1.Kick = function() end
handlers.Ready(p1)
local made = handlers.Chars(p1, "create", "그리폰손님", "riven")
handlers.Chars(p1, "enter", made.id)
local s1 = World.session(p1)
s1.scene = "town"
local bm = s1.acct.bm
expect(not World.flyRider(s1), "탄 것이 없으면 나는 탈것을 탄 사람이 아니다")
bm.mounts.mount_top200_griffin, bm.mount, s1.riding = true, "mount_top200_griffin", true
expect(World.flyRider(s1), "그리폰을 타면 나는 탈것을 탄 사람")
bm.mount = "mount_top200_griffin_s"
expect(World.flyRider(s1), "실버 그리폰도")
bm.mount = "mount_top200_griffin_b"
expect(World.flyRider(s1), "동색 그리폰도")
for _, id in { "mount_top200_griffin_r", "mount_top200_griffin_p" } do -- (4 · 5등 — 2026-12-29 S883)
	bm.mount = id
	expect(World.flyRider(s1), id .. "도")
end
s1.riding = false
expect(not World.flyRider(s1), "내리면 아니다")
bm.mount, s1.riding = "mount_wolf", true
expect(not World.flyRider(s1), "달빛 늑대는 나는 탈것이 아니다")
-- 공중에 오래 떠 있기: 마을의 하늘(발밑에 땅이 없는 곳)
local SC = req("ReplicatedStorage/shared/lune/data/scenes.generated").scenes.town
local hx, hy = nil, nil
for x = 40, SC.w * T - 40, 16 do
	local y = 24
	if not World.grounded(SC, x, y) and not P.solidBox(SC, x, y) and select(2, World.grounded(SC, x, y)) ~= nil then
		hx, hy = x, y
		break
	end
end
expect(hx ~= nil, "마을에 발밑이 뚫리지 않은 하늘이 있다(시험 자리)")
hx, hy = hx or 300, hy or 24
World.now += 20 -- (들어온 직후의 10초를 넘긴다)
s1.loading = nil
local function hover(seconds: number): boolean
	local warped = false
	for _ = 1, seconds do
		World.now += 1
		s1.hero.x, s1.hero.y = hx, hy
		table.clear(fired)
		World.hoverStep(s1)
		for _, e in fired do
			if e.name == "Warp" then
				warped = true
			end
		end
	end
	return warped
end
bm.mount, s1.riding = "mount_top200_griffin", true
s1.air = nil
expect(not hover(8), "그리폰을 타고 8초 떠 있어도 땅으로 옮기지 않는다")
s1.riding = false
expect(hover(5), "내린 뒤 공중에 3초 넘게 떠 있으면 전처럼 땅으로 옮긴다")
bm.mount, s1.riding = "mount_wolf", true
s1.air = nil
expect(hover(5), "달빛 늑대를 타고 떠 있으면 전처럼 땅으로 옮긴다")

-- ④ 화면: 날기 그림을 고르는 높이
MOCK("Client/lune/sprite", {
	new = function(_, id)
		local o = { char = { id = id }, label = { Visible = true } }
		function o.set() end
		function o.destroy() end
		return o
	end,
	frameAt = function()
		return 1
	end,
	sizeOn = function(v)
		return v
	end,
})
local RideView = req("Client/lune/rideView")
local CLEAR = RideView.FLY_CLEAR
expect(typeof(CLEAR) == "number" and CLEAR >= 20, "날기 그림은 땅이 FLY_CLEAR점 넘게 아래일 때만")
expect(not RideView.aloft(sc, 24, FLOOR, CLEAR), "땅에 서 있으면 날기 그림이 아니다")
expect(not RideView.aloft(sc, 24, FLOOR - CLEAR + 4, CLEAR), "땅 바로 위(FLY_CLEAR점 안)도 아니다 — 날개 끝이 땅에 박힌다")
expect(RideView.aloft(sc, 24, FLOOR - CLEAR - 8, CLEAR), "땅에서 FLY_CLEAR점 넘게 위면 날기 그림")
expect(not RideView.aloft(sc, 9 * T, PLAT - 8, CLEAR), "발판 바로 위도 아니다")
expect(RideView.aloft(sc, 9.5 * T, PLAT + 8, CLEAR) == false, "사다리에 있으면 아니다")
expect(RideView.aloft(sc, 24, FLOOR - 8), "깊이를 말하지 않으면 3점(서버와 같은 땅)")
