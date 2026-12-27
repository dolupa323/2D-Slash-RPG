-- 「달의 계승자」 — 무니의 스킬 스물여섯을 서버에 하나씩 실제로 보낸다(2026-11-21 — 「검」 열셋 · 「가호」의 얼굴 열셋: 셈(시험 169)은 묶음과 방만 돌린다 · 서버의 길(world.luau onSkill —
--  모드의 문지기 · 버프 · 놓는 것 · 쓰는 스킬)로 스물여섯이 모두 받아들여져 제 일을 하는지는 본 적이 없었다).
--  가호: 공격 넷 = 적의 체력이 준다 · 치유 넷 = 다친 파티원의 체력이 찬다 · 버프 넷 = 그 버프가 걸린다 · 치유의 샘 = 놓인다. 검: 공격 열둘 = 적의 체력이 준다 · 달의 성역 = 버프.
--  (이 파일의 앞부분은 시험 86의 준비와 같다 — 둘이 파티로 사냥터에 선다)
-- 「달의 계승자」 — 파티 플레이(서버의 흐름 그대로 — 2026-10-23).
--  사용자: "지금 파티하고 파티원이 사냥해도 다른파티원한테 경험치가 안들어온다는데 확인하고, 파티인상태에서 무니의 버프가 다른 파티원들에게도 적용되어야해
--   그리고 다른 캐릭터들도 다른 파티원도 같이 받는다고 적혀있는것들은 파티 버프 적용이 되어야해 그리고 무니 스킬에 아군 회복에 본인도 포함 되어야해"
--  보는 것: ① 파티원 A가 잡으면 같은 맵의 B도 경험치를 받는다 ② 무니의 버프(달의 숨결 · 달의 축복 · 수정 방벽 · 달의 성역)가 파티원에게도 걸린다
--   ③ 파티원에게도 걸린다고 적힌 다른 직업의 버프(달의 함성 · 죽음의 가호 · 불씨 나눔 · 달의 용사)도 ④ 무니의 달빛 치유가 무니 자신과 파티원을 함께 회복한다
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
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "hunt")
	local s = World.session(p)
	s.hero.level, s.hero.job = 120, 4
	s.hero.maxHp = math.max(s.hero.maxHp, 5000)
	s.hero.hp = s.hero.maxHp
	return p, s
end
local pa, a = join(18201, "파티도끼", "axion")
local pb, b = join(18202, "파티무니", "mooni")
handlers.Party(pa, "invite", 18202)
handlers.Party(pb, "accept")
expect(World.sameParty(18201, 18202), "둘은 파티")
a.loading, b.loading = nil, nil -- (화면이 열렸다)
run(1.1) -- 파티를 맺으면 같은 맵의 파티원은 1초 안에 한 사냥터로 합쳐진다(2026-12-28 S877 사냥터 개인화)
b.loading = nil
eq(a.field, b.field, "파티원은 같은 사냥터")

-- 둘을 졸개 옆에 세운다
local room = World.room(a.field)
local foe = nil
for _, mob in room.mobs do
	if mob.state ~= "gone" and mob.state ~= "dead" then
		foe = mob
		break
	end
end
expect(foe ~= nil, "사냥터에 졸개가 있다")
local function stand(p, s, x, y)
	s.trust, s.stale = true, nil
	handlers.Move(p, x, y, 1)
	s.hero.x, s.hero.y = x, y
end
local Hero182 = req("ReplicatedStorage/shared/lune/sim/hero")
local CLASSES182 = req("ReplicatedStorage/shared/lune/data/classes.generated")
local FACES = CLASSES182.classes.mooni.faces
expect(FACES ~= nil, "무니의 얼굴 자료가 있다")
Hero182.setLevel(b.hero, 150, Hero182.jobAt(150))
Hero182.maxSkills(b.hero)
Hero182.setLevel(a.hero, 150, Hero182.jobAt(150))
local function target()
	local m = nil
	for _, mob in room.mobs do
		if mob.state ~= "gone" and mob.state ~= "dead" and mob.state ~= "spawn" then
			m = mob
			break
		end
	end
	if m then
		m.maxHp, m.hp = 1e12, 1e12
	end
	return m
end
local function placedOf(id: string): number
	local n = 0
	for _, p in room.placed or {} do
		if p.skill == id then
			n += 1
		end
	end
	return n
end
-- 한 스킬을 써 본다: 무엇이 바뀌었는가 { foe = 적이 잃은 체력, ally = 파티원이 얻은 체력, buff = 그 버프가 나나 파티원에게, placed = 놓인 수 }
local function try(id: string, sword: boolean)
	run(3.5) -- 앞 기술이 끝날 때까지
	local m = target()
	if not m then
		return nil
	end
	b.hero.kit.on = sword
	table.clear(b.hero.cds)
	for bid in b.hero.buffs do
		b.hero.buffs[bid] = nil
	end
	for bid in a.hero.buffs do
		a.hero.buffs[bid] = nil
	end
	b.hero.invuln, a.hero.invuln = 9999, 9999
	b.hero.hp = math.max(1, math.floor(b.hero.maxHp * 0.5))
	a.hero.hp = math.max(1, math.floor(a.hero.maxHp * 0.3))
	stand(pb, b, m.x - 14, m.y)
	stand(pa, a, m.x + 6, m.y) -- 파티원은 무니의 앞쪽(달빛 손길 · 달빛 고취는 앞쪽의 한 명)
	b.hero.dir = 1
	local hp0, ahp0, placed0 = m.hp, a.hero.hp, placedOf(id)
	handlers.Skill(pb, id, 1, b.hero.x, b.hero.y, 1)
	run(2.6)
	return { foe = hp0 - m.hp, ally = a.hero.hp - ahp0, buff = b.hero.buffs[id] ~= nil or a.hero.buffs[id] ~= nil, placed = placedOf(id) - placed0 }
end
local n = { g = 0, s = 0 }
for base, face in FACES do
	-- 가호
	local got = try(face.id, false)
	expect(got ~= nil, "사냥터에 졸개가 있다")
	if got then
		n.g += 1
		local kind = face.type
		if kind == "mob" or kind == "boss" or kind == "attack" or kind == "nuke" then
			expect(got.foe > 0, ("가호 「%s」(%s): 적의 체력이 준다"):format(face.name, face.id))
		elseif kind == "heal" then
			expect(got.ally > 0, ("가호 「%s」(%s): 다친 파티원의 체력이 찬다"):format(face.name, face.id))
		elseif kind == "install" then
			expect(got.placed > 0, ("가호 「%s」(%s): 놓인다"):format(face.name, face.id))
		else
			expect(got.buff, ("가호 「%s」(%s · %s): 버프가 걸린다"):format(face.name, face.id, tostring(kind)))
		end
	end
	-- 검: 같은 키의 그 스킬
	local def = COMBAT.cast[base] or COMBAT.skills[base]
	local sw = try(base, true)
	if sw then
		n.s += 1
		if def and (def.type == "mob" or def.type == "boss" or def.type == "attack" or def.type == "nuke") then
			expect(sw.foe > 0, ("검 %s(%s): 적의 체력이 준다"):format(base, def.type))
		else
			expect(sw.buff, ("검 %s: 버프가 걸린다"):format(base))
		end
		-- 검에서 가호의 얼굴은 나가지 않는다 · 가호에서 검의 그 스킬은 나가지 않는다(문지기)
	end
end
eq(n.g, 13, "가호의 얼굴 열셋을 모두 써 봤다")
eq(n.s, 13, "검의 그 스킬 열셋을 모두 써 봤다")
-- 문지기: 가호에서 검의 그 스킬 · 검에서 가호의 얼굴은 아무 일도 하지 않는다
do
	local m = target()
	run(3.5)
	b.hero.kit.on = false
	table.clear(b.hero.cds)
	stand(pb, b, m.x - 14, m.y)
	local hp0 = m.hp
	handlers.Skill(pb, "mn_divide", 1, b.hero.x, b.hero.y, 1)
	run(2.6)
	eq(m.hp, hp0, "가호: 「검」의 월광 대참은 나가지 않는다")
	b.hero.kit.on = true
	table.clear(b.hero.cds)
	a.hero.hp = math.max(1, math.floor(a.hero.maxHp * 0.3))
	local ahp = a.hero.hp
	handlers.Skill(pb, "mn_heal_g", 1, b.hero.x, b.hero.y, 1)
	run(2.6)
	eq(a.hero.hp, ahp, "검: 「가호」의 달빛 치유는 나가지 않는다")
end
