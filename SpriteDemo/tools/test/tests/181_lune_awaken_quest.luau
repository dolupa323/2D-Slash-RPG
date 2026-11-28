-- 「달의 계승자」 — 각성 퀘스트를 처음부터 끝까지(2026-11-21 — 이번 판에 각성기를 여는데, 받아서 배우기까지를 서버에서 실제로 해 보는 검사가 없었다).
--  다섯 직업마다: 4편까지 끝낸 Lv.160 → 물별 마을의 한결(lakeelder)에게 「끝 소절」을 받는다 → 등롱 사당의 이슬 할멈(shrinekeeper)에게 돌려준다 → 「계승의 시련」을 받는다 →
--   용의 무덤의 「기억 속으로」(퀘스트를 받아야 열리는 문) → 기억 속 싸움터(혼자 · 파티마다 따로 된 방): 갑옷 병사 16 · 궁병 8을 모두 잡는다(방에 그 수만큼 서 있다 — 기다리지 않는다) →
--   옛 용사의 자리에 선다 → 한결에게 돌려준다 → 각성기를 배운다(스킬 창의 「각성」) → 사냥터에서 각성기를 쓴다(관리자가 아니어도 서버가 받는다).
--  그리고: 퀘스트를 받지 않은 사람은 그 문으로 들어가지 못한다 · 다음 메인 「해가 지지 않는 도성」(6지역의 떡밥 — 닫아 둠)은 받지 못한다.
-- 「달의 계승자」 — 파티마다 따로 들어가는 장면(scenes의 inst — 스토리 보스의 방 · 이야기의 방 · 꿈 · 서버 world.luau roomKeyFor).
--  사용자 2026-10-21: "파티마다 따로 되어야합니다. 지금 왜냐면 지금 어떤사람은 성벽거인 퀘스트고 어떤사람은 망루 꼭대기 퀘스트인데 공간을 같이써버리면
--   만약에 한서버에 100명 있으면 차례를 엄청나게 기다려야하는겁니다. 설계부터가 잘못됬어요 솔로게임처럼되어있습니다."
--  보는 것: ① 자료 — 망루 꼭대기 · 사당 지하 · 꿈에 inst ② 파티가 아닌 사람은 저마다 다른 방 · 같은 파티는 같은 방 ③ 여럿이 같은 보스 퀘스트를 해도 방마다 보스가 서 있다(기다리지 않는다)
--   ④ 문으로 들어가고 나오기(나오면 그 장면의 문 앞) ⑤ 빈 방은 닫힌다 ⑥ 방 이름으로도 퀘스트 · 길 · 장면을 그 장면으로 본다 ⑦ 새 캐릭터의 꿈도 사람마다 따로
req("ReplicatedStorage/shared/lune/sim/channel").DATA.fill = 1e9 -- (이 시험은 채널을 보지 않는다 — 사람이 많아도 모두 채널 1: 채널은 시험 156 · 2026-11-12)
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Tutorial = req("ReplicatedStorage/shared/lune/sim/tutorial")
local WM = req("ReplicatedStorage/shared/lune/ui/worldmap")
local Cine = req("ReplicatedStorage/shared/lune/cine")

-- ① 자료
for _, key in { "r1c4", "in_cellar", Tutorial.SCENE } do
	eq(SCENES.scenes[key].inst, "party", key .. ": 파티마다 따로 들어가는 장면")
end
for _, key in { "town", "hunt", "r1c3", "in_shrine" } do
	eq(SCENES.scenes[key].inst, nil, key .. ": 여느 장면(모두가 같이 쓴다)")
end
eq(SCENES.base("r1c4#12"), "r1c4", "방 이름 → 장면")
eq(SCENES.base("r1c4"), "r1c4", "장면은 그대로")
expect(Tutorial.isDream(Tutorial.SCENE .. "#3") and Tutorial.isDream(Tutorial.SCENE) and not Tutorial.isDream("town"), "꿈의 방도 꿈이다")

-- ⑥ 방 이름으로도 그 장면으로 본다
do
	local book = { r1m7 = { done = false, c = {} } }
	expect(Quests.wantsKill(book, "towerlieutenant", "r1c4#7"), "방에서도 그 퀘스트의 보스가 필요하다")
	eq(#Quests.onKill(book, "towerlieutenant", "r1c4#7"), 1, "방에서 잡아도 센다")
	local path = WM.path("r1c4#7", "r1c4")
	expect(path ~= nil and #path == 1, "방에서 그 장면으로 가는 길 = 제자리")
	local _ = Cine
end

-- ②~⑤ 서버
local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(sent, { name = name, player = player, args = { ... } })
	end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end,
	rankRemove = function() end,
	rankTop = function() return {} end,
	rankInfoSet = function() end,
	rankInfoGet = function() return nil end,
	rankInfoRemove = function() end,
	isOffline = function() return false end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
World.start()
local DT = 1 / 20
local function tick(seconds: number)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		World.tick(DT)
	end
end
local people = {}
local function person(id: number, class: string?)
	local p = { UserId = id, Name = "방" .. id, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local c = handlers.Chars(p, "create", "방" .. id, class or "riven")
	handlers.Chars(p, "enter", c.id)
	table.insert(people, p)
	return p, World.session(p)
end

local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Awaken = req("ReplicatedStorage/shared/lune/sim/awaken")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local function npcAt(id: string)
	for key, sc in SCENES.scenes do
		for _, n in sc.npcs or {} do
			if n.id == id then
				return key, n
			end
		end
	end
	return nil, nil
end
local function goNpc(p, s, id: string)
	local key, n = npcAt(id)
	expect(key ~= nil, "그 사람이 선 맵이 있다: " .. id)
	World.jump(p, key)
	s.trust, s.stale = true, nil
	s.hero.x, s.hero.y = n.x, n.y
	tick(0.1)
end
expect(Awaken.OPEN == true, "각성기가 열려 있다")
eq(Awaken.QUEST, "r5m14", "각성 퀘스트 = 계승의 시련")
-- 방의 수 = 잡을 수(기다리지 않는다)
do
	local need = {}
	for _, st in Quests.def("r5m14").steps do
		if st.type == "kill" then
			need[st.mob] = st.n
		end
	end
	local have = {}
	for _, m in SCENES.scenes.r5c2.mobs do
		have[m.kind] = (have[m.kind] or 0) + 1
	end
	for kind, n in need do
		expect((have[kind] or 0) >= n, ("기억 속 싸움터에 %s가 %d마리 넘게 서 있다(%d)"):format(kind, n, have[kind] or 0))
	end
end
-- 퀘스트를 받지 않은 사람은 문으로 들어가지 못한다
do
	local p, s = person(18190, "riven")
	World.wake(p)
	Hero.setLevel(s.hero, 160, Hero.jobAt(160))
	World.jump(p, "r5c1")
	local door
	for _, pt in SCENES.scenes.r5c1.portals do
		if pt.to == "r5c2" then
			door = pt
		end
	end
	expect(door ~= nil and door.need == "r5m14", "용의 무덤에 「기억 속으로」(퀘스트가 있어야 열리는 문)")
	s.trust, s.stale = true, nil
	s.hero.x, s.hero.y = door.x, door.y
	eq(handlers.Travel(p, "r5c2"), nil, "퀘스트를 받지 않은 사람은 들어가지 못한다")
	eq(s.scene, "r5c1", "그대로 용의 무덤")
end
for i, class in CLASSES.order do
	local p, s = person(18100 + i, class)
	local h = s.hero
	World.wake(p)
	Hero.setLevel(h, 160, Hero.jobAt(160))
	Hero.maxSkills(h)
	Quests.finishBefore(h.quests, "r5m13")
	local awk = Awaken.idOf(class)
	expect(awk ~= nil and (h.skills[awk] or 0) == 0, class .. ": 아직 각성기를 배우지 않았다")
	-- 끝 소절
	goNpc(p, s, "lakeelder")
	handlers.Quest(p, "accept", "r5m13")
	expect(h.quests.r5m13 ~= nil and not h.quests.r5m13.done, class .. ": 「끝 소절」을 받는다")
	goNpc(p, s, "shrinekeeper")
	handlers.Quest(p, "complete", "r5m13")
	expect(h.quests.r5m13 ~= nil and h.quests.r5m13.done == true, class .. ": 이슬 할멈에게 돌려준다")
	-- 계승의 시련
	handlers.Quest(p, "accept", "r5m14")
	expect(h.quests.r5m14 ~= nil and not h.quests.r5m14.done, class .. ": 「계승의 시련」을 받는다")
	World.jump(p, "r5c1")
	local door
	for _, pt in SCENES.scenes.r5c1.portals do
		if pt.to == "r5c2" then
			door = pt
		end
	end
	s.trust, s.stale = true, nil
	h.x, h.y = door.x, door.y
	local trip = handlers.Travel(p, "r5c2")
	expect(trip ~= nil and SCENES.base(s.scene) == "r5c2" and s.scene ~= "r5c2", class .. ": 문으로 들어가면 따로 된 기억 속 싸움터 — " .. tostring(s.scene))
	-- 병사는 하나씩 나타난다(이야기의 방 — 그 퀘스트를 하는 사람이 있을 때만) → 조금 뒤에는 스물넷이 모두 서 있다(기다리지 않고 잡을 수 있다)
	tick(0.3)
	local room = World.room(s.scene)
	local function standing(): number
		local n = 0
		for _, m in room.mobs do
			if m.state ~= "gone" and m.state ~= "dead" then
				n += 1
			end
		end
		return n
	end
	h.invuln, h.hp = 9999, h.maxHp
	tick(10)
	eq(standing(), 24, class .. ": 조금 뒤에는 병사 스물넷이 모두 나와 있다")
	-- 모두 잡는다(1차 사냥기 · 검사용으로 피해를 키우고 맞지 않게) — 할 일의 수가 찰 때까지
	local skill = COMBAT.kit[class].skills[1]
	if class == "mooni" then
		h.kit.on = true -- 「검」(가호에서는 대검 기술이 나가지 않는다)
	end
	h.dmgBoost = 1e7
	local function counts(): (number, number)
		local c = h.quests.r5m14 and h.quests.r5m14.c or {}
		return c[1] or 0, c[2] or 0
	end
	for _ = 1, 400 do
		local a, b = counts()
		if a >= 16 and b >= 8 then
			break
		end
		local target = nil
		for _, m in room.mobs do
			if m.state ~= "dead" and m.state ~= "gone" and m.state ~= "spawn" and ((m.kind == "ghostguard" and a < 16) or (m.kind == "ghostarcher" and b < 8)) then
				target = m
				break
			end
		end
		h.invuln, h.hp = 9999, h.maxHp
		if target then
			s.trust, s.stale = true, nil
			h.x, h.y, h.dir = target.x - 10, target.y, 1
			handlers.Move(p, h.x, h.y, 1)
			handlers.Skill(p, skill, 1, h.x, h.y, 1)
			if class == "axion" then
				tick(0.4) -- 액시온: 힘을 모으는 구간 → 내려치는 구간
				handlers.Skill(p, skill, 2, h.x, h.y, 1)
			end
		end
		tick(1.3)
	end
	local ca, cb = counts()
	expect(ca >= 16 and cb >= 8, (class .. ": 병사 16 · 궁병 8을 잡아 퀘스트의 수가 찬다(%d · %d)"):format(ca, cb))
	tick(1)
	eq(standing(), 0, class .. ": 다 잡으면 남은 병사는 사라진다(더 나오지 않는다)")
	-- 옛 용사의 자리
	local seat = Quests.def("r5m14").steps[3]
	s.trust, s.stale = true, nil
	h.x, h.y = seat.x, seat.y
	handlers.Move(p, h.x, h.y, 1)
	handlers.Quest(p, "use", "r5m14")
	expect(Quests.isReady(h.quests, "r5m14"), class .. ": 자리에 서면 할 일이 끝난다")
	-- 돌려준다 → 각성기
	h.dmgBoost = nil
	goNpc(p, s, "lakeelder")
	handlers.Quest(p, "complete", "r5m14")
	expect(h.quests.r5m14.done == true, class .. ": 한결에게 돌려준다")
	eq(h.skills[awk], 1, class .. ": 각성기를 배웠다")
	-- 다음 메인 「해가 지지 않는 도성」(6지역으로 가는 길): 2026-11-21에는 닫아 두었다 — 2026-11-27 6지역을 열며 받을 수 있다(받지는 않고 「받을 수 있음」만 본다)
	eq(Quests.state(h.quests, h.level, "r5m15"), "open", class .. ": 「해가 지지 않는 도성」을 받을 수 있다(6지역을 열었다)")
	-- 사냥터에서 쓴다(관리자가 아니어도)
	World.jump(p, "r5a1")
	s.trust, s.stale = true, nil
	tick(0.3)
	h.invuln = 0
	handlers.Skill(p, awk, 1, h.x, h.y, 1)
	tick(0.3)
	expect(Awaken.guarding(h), class .. ": 각성기를 쓰면 그동안 무적(서버가 받았다)")
	tick(6)
	expect((h.cds[awk] or 0) > 0, class .. ": 다시 쓰기가 돈다")
end
