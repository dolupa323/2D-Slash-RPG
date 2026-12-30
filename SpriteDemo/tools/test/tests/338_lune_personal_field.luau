-- 「달의 계승자」 — 사냥터 개인화(2026-12-28 S877 — 사용자 「사냥터 개인화작업을해볼래? / 매이플처럼?」). 서버 world.luau(fieldFor · fieldTick · inField) · sim/channel.luau personal · 공방 design/world.js FIELD
--  보는 것: ① 어느 맵이 사람마다 따로인가 ② 파티가 아닌 두 사람은 서로 보이지만 몬스터 · 숫자 · 떨어진 것은 따로 ③ 나갔다 들어와도 · 캐릭터 고르기 · 채널을 오가도 새로 채워지지 않는다
--   ④ 파티를 맺으면 1초 안에 합쳐져 같이 잡고, 나가면 갈라진다 ⑤ 셋째 사람 · 보스의 문이 있는 맵 · 마을 ⑥ 끄면 예전처럼
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Channel = req("ReplicatedStorage/shared/lune/sim/channel")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local TICK = 1 / 20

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
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end

-- 화면이 열린 것으로(첫 자리 보고) — 진짜 화면은 막이 걷히면 바로 보낸다
local function open(...)
	for _, s in { ... } do
		handlers.Move(s.player, s.hero.x, s.hero.y, 1)
		s.loading = nil
	end
end
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	local s = World.session(p)
	s.hero.tut.done = true
	s.hero.level, s.hero.job = 60, 2
	s.hero.maxHp = math.max(s.hero.maxHp, 5000)
	s.hero.hp = s.hero.maxHp
	return p, s, made.id
end
local function got(name, p)
	local out = {}
	for _, e in sent do
		if e.name == name and (not p or e.player == p) then
			table.insert(out, e)
		end
	end
	return out
end
local function goneN(room)
	local n = 0
	for _, m in room.mobs do
		if m.state == "gone" or m.state == "dead" then
			n += 1
		end
	end
	return n
end
-- 문으로 걸어 들어간다(진짜 길 — Net "Travel")
local function walk(p, s, to)
	open(s)
	for _, q in SCENES.scenes[s.scene].portals do
		if q.to == to then
			s.trust, s.stale = true, nil
			s.hero.x, s.hero.y = q.x, q.y
			local r = handlers.Travel(p, to)
			open(s)
			return r
		end
	end
	return nil
end
-- 앞의 적 하나를 잡는다 → 그 적
local function kill(p, s)
	local room = World.room(s.field)
	for _ = 1, 40 do
		local foe = nil
		for _, m in room.mobs do
			if m.state ~= "gone" and m.state ~= "dead" and m.state ~= "spawn" and not m.fieldElite then
				foe = m
				break
			end
		end
		if foe then
			s.trust, s.stale, s.hero.dmgBoost, s.hero.invuln = true, nil, 1000, 30
			handlers.Move(p, foe.x - 16, foe.y, 1)
			s.hero.x, s.hero.y, s.hero.dir = foe.x - 16, foe.y, 1
			handlers.Skill(p, "ax_combo", 1, s.hero.x, s.hero.y, 1)
			run(0.25)
			handlers.Skill(p, "ax_combo", 2, s.hero.x, s.hero.y, 1)
			run(0.8)
			if foe.state == "dead" or foe.state == "gone" then
				return foe
			end
		else
			run(1)
		end
	end
	return nil
end

-- ---- ① 어느 맵이 사람마다 따로인가 ----
local nP, nDoor = 0, 0
for key, sc in SCENES.scenes do
	local personal = Channel.personal(key)
	if Channel.splits(key) then
		expect(personal, "채널로 나뉘던 사냥터는 모두 사람마다: " .. key)
	end
	local door = false
	for _, q in sc.portals or {} do
		door = door or q.weekly ~= nil or q.dungeon ~= nil
	end
	if personal then
		nP += 1
		expect(not SCENES.homes[key] and not sc.inst and not sc.rift and not sc.dungeon and not (sc.bosses and #sc.bosses > 0), "여느 사냥터만: " .. key)
		if door then
			nDoor += 1
		end
	end
	if SCENES.homes[key] or sc.inst or sc.rift or sc.dungeon or sc.dojo or sc.tut or sc.jail then
		expect(not personal, "마을 · 따로 들어가는 방 · 던전 · 꿈은 그대로: " .. key)
	end
end
expect(nP > 50 and nDoor >= 3, ("사람마다 따로인 사냥터 %d장(그 가운데 보스 · 던전의 문이 있는 맵 %d장)"):format(nP, nDoor))
print(("    사람마다 따로인 사냥터 %d장 · 문이 있는 맵 %d장"):format(nP, nDoor))

-- ---- ② 파티가 아닌 두 사람이 문으로 걸어 들어간다 ----
local pa, a, acid = join(33801, "혼자하나", "axion")
local pb, b = join(33802, "혼자둘", "axion")
World.jump(pa, "r1af")
World.jump(pb, "r1af")
expect(walk(pa, a, "hunt") ~= nil and walk(pb, b, "hunt") ~= nil, "두 사람이 문으로 사냥터에 들어갔다")
eq(a.scene, "hunt", "A가 선 맵")
eq(b.scene, "hunt", "B가 선 맵(같은 이름 — 서로 보인다)")
expect(a.field ~= b.field and a.field ~= "hunt" and SCENES.base(a.field) == "hunt", ("몬스터는 따로(%s · %s)"):format(a.field, b.field))
local ra, rb = World.room(a.field), World.room(b.field)
expect(ra ~= rb and #ra.mobs == #rb.mobs and #ra.mobs > 3, ("둘 다 온전한 몬스터를 받는다(%d · %d마리)"):format(#ra.mobs, #rb.mobs))
expect(not World.hasRoom("hunt"), "모두가 같이 쓰는 방은 만들지 않는다")
-- 서로 보인다: 이름표 · 자리
table.clear(sent)
run(0.5)
local heroes = got("Heroes", pa)
expect(#heroes >= 3 and heroes[#heroes].args[1] == "hunt" and #heroes[#heroes].args[2] == 2, "A의 화면에 두 사람의 자리가 온다(맵 이름으로)")
expect(#got("Heroes", pb) >= 3, "B의 화면에도")
table.clear(sent)
handlers.Ready(pb)
run(0.1)
local who = got("Who", pa)
local row = nil
for _, w in who[#who] and who[#who].args[2] or {} do
	if w.id == 33802 then
		row = w
	end
end
expect(row ~= nil and row.field == b.field, "A가 받은 이름표에 B가 있고, 다른 사냥터라고 적혀 있다")
-- A가 잡는다: B의 몬스터는 그대로 · B에게는 피해 숫자 · 떨어진 것이 가지 않는다 · 기술의 모습은 간다
table.clear(sent)
local bg0 = goneN(rb)
local foe = kill(pa, a)
expect(foe ~= nil, "A가 몬스터를 잡았다")
eq(goneN(rb), bg0, "B의 몬스터는 그대로")
expect(#got("Hits", pa) >= 1 and #got("Hits", pb) == 0, "맞은 숫자는 A에게만")
expect(#got("DropAdd", pb) == 0, "떨어진 것도 B에게는 보이지 않는다")
expect(#got("Act", pb) >= 1, "A가 기술을 쓰는 모습은 B에게도 보인다")
expect(#got("Gain", pa) >= 1 and #got("Gain", pb) == 0, "경험치는 A에게만")
for _, e in got("Snap") do
	expect(e.args[1] == "hunt", "몬스터의 모습은 화면이 아는 맵 이름으로 간다")
	break
end
-- 떨어진 것: B가 그 번호로 주우려 해도 안 된다
do
	local d = ra:addDrop({ kind = "money", amount = 77 }, b.hero.x, b.hero.y, nil)
	local m0 = b.hero.money
	handlers.Pickup(pb, d.id)
	eq(b.hero.money, m0, "남의 사냥터에 떨어진 것은 줍지 못한다")
	expect(ra.drops[d.id] ~= nil, "그대로 있다")
	ra.drops[d.id] = nil
end
-- 둘레 채팅 · 살펴보기: 같은 맵이다
eq(World.sceneOf(33801), World.sceneOf(33802), "둘레 채팅은 같은 맵으로 친다")

-- ---- ③ 나갔다 들어와도 새로 채워지지 않는다(11-14 사용자 「나갔다 들어오면 몹이 바로 리젠」) ----
for _, m in ra.mobs do
	m.state, m.respawn = "gone", 50
end
local fa = a.field
expect(walk(pa, a, "r1af") ~= nil, "문으로 나갔다")
run(3)
expect(World.hasRoom(fa), "비어도 바로 닫지 않는다")
expect(walk(pa, a, "hunt") ~= nil, "다시 들어왔다")
eq(a.field, fa, "두고 간 그 사냥터로")
eq(goneN(ra), #ra.mobs, "잡은 몬스터는 그대로 없다")
-- 캐릭터 고르기를 오가도
handlers.Chars(pa, "leave")
run(1)
handlers.Chars(pa, "enter", acid)
a = World.session(pa)
if a.scene ~= "hunt" then
	World.jump(pa, "hunt")
end
open(a)
eq(a.field, fa, "캐릭터 고르기를 오가도 그 사냥터로")
-- 채널을 바꿔도 몬스터는 그대로(채널은 누가 보이나만 가른다)
run(11)
open(a)
local r = handlers.Channel(pa, "go", 3)
expect(r and r.ok and a.scene == "hunt#c3" and a.field == fa, "채널 3으로 — 몬스터는 내 것 그대로")
open(a)
table.clear(sent)
run(0.5)
eq(#got("Heroes", pa), 0, "채널이 다르면 B가 보이지 않는다")
run(11)
open(a)
handlers.Channel(pa, "go", 1)
open(a)
eq(a.scene, "hunt", "채널 1로 돌아왔다")
-- 오래 비우면 닫는다
walk(pa, a, "r1af")
run(Channel.FIELD.keep + 2)
expect(not World.hasRoom(fa), Channel.FIELD.keep .. "초 비어 있으면 닫는다")
expect(World.hasRoom(b.field), "사람이 있는 사냥터는 닫지 않는다")
walk(pa, a, "hunt")
expect(a.field ~= fa and #World.room(a.field).mobs == #ra.mobs, "다시 들어가면 새 사냥터")

-- ---- ④ 파티를 맺으면 합쳐지고 · 같이 잡고 · 나가면 갈라진다 ----
run(1)
b.hero.x, b.hero.y = 300, a.hero.y
local bx = b.hero.x
local own = b.field
handlers.Party(pa, "invite", 33802)
handlers.Party(pb, "accept")
table.clear(sent)
run(1.1)
eq(b.field, a.field, "1초 안에 파티장의 사냥터로 합쳐진다")
expect(#got("Revive", pb) == 1 and #got("Revive", pa) == 0, "받아들인 사람만 옮겨진다")
expect(got("Revive", pb)[1].args[1].scene == "hunt" and math.abs(b.hero.x - bx) <= 16, "선 자리 그대로")
eq(#got("ItemDone", pb), 0, "막이 닫힌 동안은 알리지 않는다")
open(b)
run(0.1)
local note = got("ItemDone", pb)[1]
expect(note and note.args[1].ok and note.args[1].why == Channel.FIELD.words.joined, "화면이 열리면 한 줄로 알린다")
run(2.2)
eq(#got("Revive", pb), 1, "한 번만 옮긴다")
table.clear(sent)
local xb0, lb0 = b.hero.xp, b.hero.level
expect(kill(pa, a) ~= nil, "A가 잡았다")
expect(#got("Hits", pb) >= 1, "파티원의 피해 숫자는 보인다")
expect(b.hero.xp > xb0 or b.hero.level > lb0, "경험치를 나눈다")
-- 파티원은 문으로 드나들어도 같은 사냥터
walk(pb, b, "r1af")
walk(pb, b, "hunt")
eq(b.field, a.field, "나갔다 들어와도 파티원의 사냥터로")
local shared = a.field
walk(pa, a, "r1af")
walk(pb, b, "r1af")
walk(pb, b, "hunt")
eq(b.field, shared, "둘 다 나갔다 와도 쓰던 사냥터(새로 채워지지 않는다)")
walk(pa, a, "hunt")
eq(a.field, shared, "뒤에 온 파티원도")
-- 파티원이 놓아 둔 것 · 남의 사냥터에 놓인 것은 늦게 온 사람에게도
-- 나간다
table.clear(sent)
handlers.Party(pb, "leave")
run(1.1)
expect(b.field ~= a.field and a.field == shared, "나간 사람이 따로 된 사냥터로 옮겨진다")
eq(b.field, own, "파티에 들어가기 전의 자기 사냥터로(맺고 나가기를 되풀이해도 새로 채워지지 않는다)")
open(b)
run(0.1)
note = got("ItemDone", pb)[1]
expect(note and note.args[1].why == Channel.FIELD.words.left, "따로 잡는다고 알린다")
run(3)
expect(b.field ~= a.field, "다시 합쳐지지 않는다")
-- 쓰러져 있으면 기다렸다가
handlers.Party(pb, "invite", 33801)
handlers.Party(pa, "accept")
a.hero.alive, a.hero.hp = false, 0
run(2.2)
expect(a.field ~= b.field, "쓰러진 동안은 옮기지 않는다")
a.hero.alive, a.hero.hp = true, a.hero.maxHp
for _ = 1, 12 do -- (바닥에 제 물건이 있으면 10초까지 기다렸다 옮긴다 — 2026-12-31 S922)
	run(1.1)
	if a.field == b.field then
		break
	end
end
eq(a.field, b.field, "일어나면 파티장(이번에는 B)의 사냥터로")
open(a)

-- ---- ⑤ 셋째 사람 · 보스의 문이 있는 맵 ----
local pc, c = join(33803, "혼자셋", "axion")
World.jump(pc, "hunt")
open(c)
expect(c.field ~= a.field, "파티가 아닌 셋째는 따로")
table.clear(sent)
run(0.3)
local h3 = got("Heroes", pc)
expect(#h3 > 0 and #h3[#h3].args[2] == 3, "셋이 서로 보인다")
local doorKey = nil
for key, sc in SCENES.scenes do
	for _, q in sc.portals or {} do
		if q.weekly and Channel.personal(key) then
			doorKey = key
		end
	end
end
if doorKey then
	b.channel, c.channel = 2, 4
	World.jump(pb, doorKey)
	World.jump(pc, doorKey)
	open(b, c)
	eq(b.scene, c.scene, "보스의 문이 있는 맵은 채널이 달라도 서로 보인다(" .. doorKey .. ")")
	expect(b.field ~= c.field, "몬스터는 따로")
end
-- 마을은 예전 그대로
World.jump(pa, "town")
World.jump(pc, "town")
eq(a.field, "town", "마을은 한 방")
eq(c.field, "town", "모두 같이")

-- ---- ⑥ 끄면 예전처럼 ----
Channel.FIELD.on = false
World.jump(pa, "r1af")
World.jump(pc, "r1af")
open(a, c)
a.channel, c.channel = 1, 1
walk(pa, a, "hunt")
walk(pc, c, "hunt")
expect(a.field == "hunt" and c.field == "hunt", "끄면 채널의 모두가 한 몬스터를 나눠 잡는다")
Channel.FIELD.on = true
World.removePlayer(pa)
World.removePlayer(pb)
World.removePlayer(pc)
