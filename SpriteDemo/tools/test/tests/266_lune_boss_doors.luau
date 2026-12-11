-- 「달의 계승자」 — 모든 주간 보스: 문으로 실제로 들어간다 · 관리 창에 단추가 있다(2026-12-12)
--  사용자: "지금 그 바람쪽 보스 들어갈수가없는데? 관리탭에도없고? 지금 똑바로 개발한게 맞아? 오늘한거?" —
--   S719에 「풀려난 검은 날개」를 지으며 관리 창 「성장 → 보스전」 줄(손으로 적은 단추)에 넣지 않았다(S611 발톱 · 꼬리와 같은 실수).
--   시험 261은 「들어갈 수 있는가」의 셈(Weekly.canEnter)만 보고, 서버로 문을 눌러 방에 들어가 보지는 않았다.
--  보는 것(보스 자료의 모든 보스 — 새 보스가 생기면 저절로 들어온다):
--   ① 관리 창의 보스 단추(AdminWindow.bossPicks) = 보스 자료의 모든 보스 · 하나씩 · 폭이 글에 맞다
--   ② 자료: 문의 맵에 그 보스의 문(portal weekly · done = 보스 퀘스트 · 자리 = door.x) · 보스 퀘스트를 주는 주민이 어느 맵에 서 있다 · 앞 퀘스트가 있다
--   ③ 플레이어처럼: 보스 퀘스트를 끝낸 하드 레벨의 캐릭터가 문 앞에서 노말 · 하드로 들어가 그 보스의 방에 선다(관리자만인 보스는 관리자가 아니면 막힌다)
--   ④ 관리 창의 「보스전」(Admin week): 아무것도 안 한 Lv.1 캐릭터 → 보스 퀘스트를 끝낸 것으로 · 문 앞으로 → 그대로 노말로 들어간다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local TICK = 1 / 20

local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function() end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	logAdd = function() return true end,
	logGet = function() return nil end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Admin = req("ServerScriptService/server/lune/modules/admin")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end

local BOSSES = Weekly.DATA.bosses
expect(#BOSSES >= 14, ("주간 보스 %d마리"):format(#BOSSES))

-- ① 관리 창의 보스 단추
do
	MOCK("Client/modules/ui/pixelText", { RefreshAll = function() end }) -- (창을 그리지 않는다 — bossPicks만 부른다: 시험 30처럼)
	MOCK("Client/lune/ui/ui", { COLOR = setmetatable({}, { __index = function() return "c" end }) })
	local AdminWindow = req("Client/lune/ui/adminWindow")
	local picks = AdminWindow.bossPicks()
	eq(#picks, #BOSSES, "관리 창의 보스 단추 수 = 보스 자료의 수")
	local seen = {}
	for _, bp in picks do
		expect(not seen[bp.id], "단추는 보스마다 하나: " .. bp.id)
		seen[bp.id] = true
		expect(bp.w >= 16 + 12 * utf8.len(bp.text), ("%s: 단추 폭 %d이 글에 맞다"):format(bp.text, bp.w))
	end
	for _, b in BOSSES do
		expect(seen[b.id] == true, ("관리 창에 「%s」 단추가 있다"):format(b.name))
	end
	expect(seen.blackwing == true, "풀려난 검은 날개(사용자 \"관리탭에도없고\")")
end

-- ② 자료
local giverAt = {}
for key, sc in SCENES.scenes do
	for _, n in sc.npcs or {} do
		if n.id then
			giverAt[n.id] = giverAt[n.id] or key
		end
	end
end
for _, b in BOSSES do
	local door
	for _, p in (SCENES.scenes[b.door.scene] or { portals = {} }).portals or {} do
		if p.weekly == b.id then
			door = p
		end
	end
	expect(door ~= nil, ("%s: 문의 맵 %s에 보스의 문"):format(b.name, b.door.scene))
	if door then
		eq(door.done, b.quest, b.name .. ": 문이 여는 퀘스트 = 보스 퀘스트")
		expect(math.abs(door.x - b.door.x) <= 8, ("%s: 문의 자리 %d = door.x %d"):format(b.name, door.x, b.door.x))
	end
	expect(SCENES.scenes[b.room] ~= nil, b.name .. ": 보스의 방 " .. tostring(b.room))
	local q = Quests.def(b.quest)
	expect(q ~= nil, b.name .. ": 보스 퀘스트 " .. tostring(b.quest))
	if q then
		expect(q.giver == false or giverAt[q.giver] ~= nil or q.auto, ("%s: 보스 퀘스트를 주는 주민 %s이 맵에 서 있다"):format(b.name, tostring(q.giver)))
		expect(not q.after or Quests.def(q.after) ~= nil, b.name .. ": 앞 퀘스트가 있다")
		expect(q.playable ~= false or b.dev, b.name .. ": 공개한 보스의 퀘스트는 받을 수 있다")
		expect(q.lv <= b.normal.need, ("%s: 퀘스트 Lv.%d ≤ 노말 입장 Lv.%d"):format(b.name, q.lv, b.normal.need))
	end
end

-- ③ 플레이어처럼 문으로
local uid = 26600
local function join(class: string, level: number, admin: boolean?)
	uid += 1
	if admin then
		Admin.IDS[uid] = true -- (시험만의 관리자 번호)
	end
	local name = "보스문" .. uid
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, class)
	handlers.Chars(p, "enter", made.id)
	World.wake(p)
	local s = World.session(p)
	if level > 1 then
		Hero.setLevel(s.hero, level, Hero.jobAt(level))
	end
	s.hero.hp = s.hero.maxHp
	s.trust, s.stale = true, nil
	return p, s
end
local function roomOf(b): { [string]: boolean }
	local rooms = { [b.room] = true }
	for _, r in b.rooms or {} do
		rooms[r] = true
	end
	return rooms
end
-- 출현을 기다리는 보스(검은 심장의 잔재 …)는 출현한 뒤로 본다 — 출현 시각은 서버 기록에서 오고, 시험의 시계와는 다르다
local Reveal = req("ReplicatedStorage/shared/lune/sim/reveal")
for _, b in BOSSES do
	if Reveal.def(b.id) then
		Reveal.at[b.id] = Reveal.clock() - 1
	end
end
for _, b in BOSSES do
	for _, mode in Weekly.MODES do
		if not b[mode] then
			continue -- (노말만 있는 보스 — 사막의 고래 · 거상)
		end
		local p, s = join("riven", b[mode].need)
		s.hero.quests[b.quest] = { done = true, c = {} }
		World.jump(p, b.door.scene)
		s.trust, s.stale = true, nil
		s.hero.x = b.door.x
		local r = handlers.Week(p, "enter", b.id, mode, false)
		if b.dev then
			expect(not (r and r.ok), ("%s %s: 관리자만인 보스 — 관리자가 아니면 막힌다"):format(b.name, mode))
		else
			expect(r and r.ok, ("%s %s: 문 앞에서 들어갔다 (%s)"):format(b.name, mode, tostring(r and r.why)))
			expect(roomOf(b)[SCENES.base(s.scene)] == true, ("%s %s: 보스의 방에 섰다 (%s)"):format(b.name, mode, tostring(s.scene)))
		end
		run(0.3)
		World.removePlayer(p)
	end
end

-- ④ 관리 창의 「보스전」
for _, b in BOSSES do
	local p, s = join("axion", 1, true)
	local r = handlers.Admin(p, "week", b.id)
	expect(r and r.ok, ("관리 「보스전」 %s: %s"):format(b.name, tostring(r and r.msg)))
	eq(SCENES.base(s.scene), b.door.scene, b.name .. ": 문의 맵으로 옮겼다")
	expect(s.hero.level >= b.normal.need, b.name .. ": 노말 입장 레벨까지 올렸다")
	s.trust, s.stale = true, nil
	s.hero.x = b.door.x
	local e = handlers.Week(p, "enter", b.id, "normal", false)
	expect(e and e.ok, ("%s: 관리 「보스전」 뒤 문으로 들어갔다 (%s)"):format(b.name, tostring(e and e.why)))
	expect(roomOf(b)[SCENES.base(s.scene)] == true, b.name .. ": 보스의 방")
	run(0.3)
	World.removePlayer(p)
	Admin.IDS[p.UserId] = nil
end

finish()
