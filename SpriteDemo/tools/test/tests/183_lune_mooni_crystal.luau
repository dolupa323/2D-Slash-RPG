-- 「달의 계승자」 — 무니의 달 수정(2026-11-23 사용자 "무니 소생 삭제하고 직업 개념을 수정을 셀프로 설치해서 만약에 가호모드이면 내가쓰는 스킬이 수정에서 똑같이 나가는거지
--   검모드이면 그 수정에서 공격스킬이 똑같이 나가고 , 각성기, 전체기는 예외이고 그걸 감안해서 dps 가 나와야한다"). 서버의 흐름 그대로(둘이 파티로 사냥터에 선다 — 준비는 시험 182와 같다).
--  보는 것: ① 달 수정은 처음부터 배운 스킬 · 퀵슬롯에 놓여 있다 · 소생은 없다 ② 누르면 발밑에 하나 서고 방에 알린다 · 다시 누르면 옮긴다(하나만)
--   ③ 「검」: 2~4차의 공격 스킬이 수정에서도 나간다(수정 곁의 적 = 내 것 + 수정의 것 · 나는 멀고 수정만 닿으면 수정의 것만 · 수정이 닿는 거리 밖이면 나가지 않는다) ④ 1차의 보스기도
--   ⑤ 맵 전체에 닿는 달빛 낙하는 나가지 않는다 ⑥ 「가호」: 달빛 치유가 수정 둘레의 파티원에게도 · 나와 수정이 함께 닿아도 한 번만 찬다 ⑦ 수정에서 나간 타는 달의 위상을 채우지 않는다
--   ⑧ 방을 떠나면 수정이 사라지고 남은 사람에게 알린다 ⑨ 옛 저장(달 수정이 없던 때)의 캐릭터는 퀵슬롯의 빈 칸에 달 수정이 놓인다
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
local pa, a = join(18301, "파티도끼", "axion")
local pb, b = join(18302, "파티무니", "mooni")
handlers.Party(pa, "invite", 18302)
handlers.Party(pb, "accept")
expect(World.sameParty(18301, 18302), "둘은 파티")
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
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Quick = req("ReplicatedStorage/shared/lune/ui/quick")
local ECHO = COMBAT.kit.mooni.crystal
local KitT = req("ReplicatedStorage/shared/lune/sim/kit")
local function got(name, player)
	local out = {}
	for _, m in sent do
		if m.name == name and m.player == player then
			table.insert(out, m)
		end
	end
	return out
end
-- ① 처음부터 배운 스킬 · 퀵슬롯 · 소생은 없다
expect(ECHO ~= nil and typeof(ECHO.echo) == "table" and #ECHO.echo == 4 and ECHO.reach > 0, "달 수정의 수치가 게임에 있다(세기는 차수마다 넷)")
for j = 2, 4 do
	expect(ECHO.echo[j] >= ECHO.echo[j - 1], ("차수가 오를수록 수정의 세기가 줄지 않는다(%d차)"):format(j))
end
expect(Hero.ready("mn_crystal"), "달 수정이 게임에 들어와 있다")
eq(b.hero.skills.mn_crystal, 1, "달 수정은 처음부터 레벨 1")
expect(Quick.find(b.hero.slots, "mn_crystal") ~= nil, "새 무니의 퀵슬롯에 달 수정이 놓여 있다")
expect(Quick.find(a.hero.slots, "mn_crystal") == nil, "다른 직업의 퀵슬롯에는 없다")
expect(not Hero.ready("mn_revive") and COMBAT.cast.mn_revive == nil, "소생은 없다")
eq(COMBAT.placed.mn_crystal.kind, "crystal", "달 수정 = 놓는 것(수정)")
Hero.setLevel(b.hero, 150, Hero.jobAt(150))
Hero.maxSkills(b.hero)
eq(b.hero.skills.mn_crystal, 1, "모두 찍어도 레벨 1(포인트를 쓰지 않는다)")
Hero.setLevel(a.hero, 150, Hero.jobAt(150))
b.hero.skills.mn_edge, b.hero.skills.mn_shard2, b.hero.skills.mn_shard3, b.hero.skills.mn_shard4 = 0, 0, 0, 0 -- (hit-count procs off: the measured damage is the skill itself)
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
		m.bind, m.bindImm = 9999, 0 -- (held still: a walking mob leaves the box before a late hit lands)
	end
	return m
end
local function mine()
	local out = {}
	for _, c in room.crystals do
		if c.owner == b.hero.id then
			table.insert(out, c)
		end
	end
	return out
end
local function clearCrystals()
	table.clear(room.crystals)
end
local function fresh(sword: boolean)
	run(3.5) -- 앞 기술이 끝날 때까지
	b.hero.kit.on = sword
	b.hero.kit.phase, b.hero.kit.halo = 0, 0
	table.clear(b.hero.cds)
	for bid in b.hero.buffs do
		b.hero.buffs[bid] = nil
	end
	for bid in a.hero.buffs do
		a.hero.buffs[bid] = nil
	end
	b.hero.invuln, a.hero.invuln = 9999, 9999
	b.hero.hp, a.hero.hp = b.hero.maxHp, a.hero.maxHp
	return target()
end
local function plant(x: number, y: number)
	b.hero.cds.mn_crystal = nil
	stand(pb, b, x, y)
	handlers.Skill(pb, "mn_crystal", 1, x, y, 1)
end
-- 무니가 (x, y)에서 그 스킬을 쓴다 → 그 적이 잃은 체력
local function cast(m, id: string, x: number, y: number): number
	stand(pb, b, x, y)
	b.hero.dir = 1
	local hp0 = m.hp
	handlers.Skill(pb, id, 1, x, y, 1)
	run(2.6)
	return hp0 - m.hp
end

-- ② 누르면 발밑에 하나 · 방에 알린다 · 다시 누르면 옮긴다
do
	local m = fresh(true)
	stand(pa, a, m.x + 300, m.y)
	table.clear(sent)
	plant(m.x - 20, m.y)
	local list = mine()
	eq(#list, 1, "달 수정이 하나 섰다")
	eq(list[1].x, math.floor(m.x - 20 + 0.5), "무니의 발밑에")
	expect(math.abs((list[1].till - room.time) - COMBAT.placed.mn_crystal.life) < 0.5, "지속 = 설계의 60초")
	expect((b.hero.cds.mn_crystal or 0) > World.now, "다시 쓰기가 돈다")
	eq(#got("Crystal", pb), 1, "세운 사람에게 알린다")
	eq(#got("Crystal", pa), 1, "같은 방의 파티원에게도 알린다")
	local first = list[1].id
	handlers.Skill(pb, "mn_crystal", 1, b.hero.x, b.hero.y, 1)
	eq(mine()[1].id, first, "다시 쓰기 동안에는 다시 서지 않는다")
	table.clear(sent)
	plant(m.x - 60, m.y)
	list = mine()
	eq(#list, 1, "다시 쓰면 하나만 — 옮겨진다")
	expect(list[1].id ~= first and list[1].x == math.floor(m.x - 60 + 0.5), "새 자리에")
	local note = got("Crystal", pa)[1]
	expect(note ~= nil and note.args[1].gone[1] == first and #note.args[1].add == 1, "앞의 것이 사라지고 새것이 섰다고 알린다")
end

-- ③ 「검」: 2~4차의 공격 스킬(달빛 응징 — 내 둘레 72점)이 수정에서도 나간다
do
	local m = fresh(true)
	clearCrystals()
	local plain = cast(m, "mn_heal", m.x - 14, m.y)
	expect(plain > 0, "수정 없이: 달빛 응징이 적을 친다")
	-- 수정이 내 발밑(적의 곁): 내 것 + 수정의 것
	m = fresh(true)
	plant(m.x - 14, m.y)
	local both = cast(m, "mn_heal", m.x - 14, m.y)
	local E = KitT.echoShare(b.hero) -- (Lv.150 = 4차의 세기)
	eq(E, ECHO.echo[4], "Lv.150의 무니 = 4차의 세기")
	local want = plain * (1 + E)
	expect(both > want * 0.8 and both < want * 1.2, ("수정 곁의 적 = 내 것 + 수정의 것(%d — 기대 %d 안팎)"):format(both, want))
	-- 나는 멀리(적에게 닿지 않는다) · 수정만 적의 곁: 수정의 것만
	m = fresh(true)
	plant(m.x - 14, m.y)
	local only = cast(m, "mn_heal", m.x - 200, m.y)
	local wantE = plain * E
	expect(only > wantE * 0.8 and only < wantE * 1.23, ("나는 멀고 수정만 닿으면 수정의 것만(%d — 기대 %d 안팎)"):format(only, wantE))
	-- 수정이 닿는 거리 밖(가로 reach를 넘는다): 나가지 않는다
	m = fresh(true)
	plant(m.x - 14, m.y)
	local far = cast(m, "mn_heal", m.x - 14 - ECHO.reach - 40, m.y)
	eq(far, 0, "수정에서 멀리 떨어지면 수정에서 나가지 않는다")
	-- 수정은 적에게 닿지 않고 나만 닿는다: 내 것만
	m = fresh(true)
	plant(m.x - 220, m.y)
	local self1 = cast(m, "mn_heal", m.x - 14, m.y)
	expect(self1 > plain * 0.8 and self1 < plain * 1.2, ("수정이 적에게 닿지 않으면 내 것만(%d — 기대 %d 안팎)"):format(self1, plain))
	-- ⑦ 수정에서 나간 타는 달의 위상을 채우지 않는다(보스기 — 내 타는 닿지 않고 수정의 것만 닿는다)
	m = fresh(true)
	plant(m.x - 14, m.y)
	local hit = cast(m, "mn_divide", m.x - 200, m.y)
	expect(hit > 0, "월광 대참이 수정에서 나가 적을 쳤다")
	eq(b.hero.kit.phase, 0, "수정에서 나간 타는 달의 위상을 채우지 않는다")
end

-- ④ 1차의 보스기(달빛 찌르기 — 앞 80점)도 수정에서 나간다
do
	local m = fresh(true)
	clearCrystals()
	local none = cast(m, "mn_thrust", m.x - 200, m.y)
	eq(none, 0, "수정 없이 멀리서: 닿지 않는다")
	m = fresh(true)
	plant(m.x - 14, m.y)
	local only = cast(m, "mn_thrust", m.x - 200, m.y)
	expect(only > 0, "달빛 찌르기가 수정에서 나가 적을 친다")
end

-- ⑤ 맵 전체에 닿는 달빛 낙하는 수정에서 나가지 않는다
do
	local m = fresh(true)
	clearCrystals()
	local plain = cast(m, "mn_fall", m.x - 14, m.y)
	m = fresh(true)
	plant(m.x - 14, m.y)
	local with = cast(m, "mn_fall", m.x - 14, m.y)
	expect(plain > 0 and with > plain * 0.8 and with < plain * 1.2, ("달빛 낙하는 수정이 있어도 한 번(%d · %d)"):format(plain, with))
end

-- ⑥ 「가호」: 달빛 치유(닿는 거리 160)가 수정 둘레의 파티원에게도 · 함께 닿아도 한 번만
do
	local m = fresh(false)
	clearCrystals()
	local y = m.y
	local bx = m.x - 14
	-- 파티원은 멀리(250점) — 수정 없이는 닿지 않는다
	stand(pa, a, bx + 250, y)
	a.hero.hp = math.floor(a.hero.maxHp * 0.3)
	local hp0 = a.hero.hp
	stand(pb, b, bx, y)
	handlers.Skill(pb, "mn_heal_g", 1, bx, y, 1)
	run(2.6)
	eq(a.hero.hp, hp0, "수정 없이: 멀리 있는 파티원은 차지 않는다")
	-- 파티원 곁에 수정을 세우고 돌아와서 쓴다
	fresh(false)
	plant(bx + 240, y)
	stand(pa, a, bx + 250, y)
	a.hero.hp = math.floor(a.hero.maxHp * 0.3)
	hp0 = a.hero.hp
	stand(pb, b, bx, y)
	handlers.Skill(pb, "mn_heal_g", 1, bx, y, 1)
	run(2.6)
	local far = a.hero.hp - hp0
	expect(far > 0, "달빛 치유가 수정 둘레의 파티원에게도 닿는다")
	-- 파티원이 나와 수정 둘 다의 곁: 한 번만 찬다(수정 둘레의 것과 같은 양)
	fresh(false)
	plant(bx + 20, y)
	stand(pa, a, bx + 30, y)
	a.hero.hp = math.floor(a.hero.maxHp * 0.3)
	hp0 = a.hero.hp
	stand(pb, b, bx, y)
	handlers.Skill(pb, "mn_heal_g", 1, bx, y, 1)
	run(2.6)
	eq(a.hero.hp - hp0, far, "나와 수정이 함께 닿아도 한 번만 찬다")
end

-- ⑧ 방을 떠나면 수정이 사라지고 남은 사람에게 알린다
do
	local m = fresh(true)
	plant(m.x - 14, m.y)
	local id = mine()[1].id
	table.clear(sent)
	World.jump(pb, "town")
	eq(#mine(), 0, "떠나면 수정이 사라진다")
	local note = got("Crystal", pa)[1]
	expect(note ~= nil and note.args[1].gone[1] == id, "남은 사람에게 수정이 사라졌다고 알린다")
end

-- ⑨ 옛 저장(달 수정이 없던 때)의 캐릭터: 퀵슬롯의 빈 칸에 달 수정이 놓인다 · 뺀 뒤의 저장은 그대로
do
	local data = Hero.pack(b.hero)
	data.skills.mn_crystal = nil
	for _, key in { "slots", "tslots" } do
		for i, v in data[key] do
			if v == "mn_crystal" then
				data[key][i] = false
			end
		end
	end
	local h2 = Hero.unpack(b.hero.id, data)
	expect(h2 ~= nil and h2.skills.mn_crystal == 1, "옛 저장의 무니도 달 수정을 배운 모습")
	expect(Quick.find(h2.slots, "mn_crystal") ~= nil, "퀵슬롯(PC)의 빈 칸에 놓였다")
	expect(Quick.find(h2.tslots, "mn_crystal") ~= nil, "폰의 단추 배치에도")
	local d2 = Hero.pack(h2)
	for _, key in { "slots", "tslots" } do
		for i, v in d2[key] do
			if v == "mn_crystal" then
				d2[key][i] = false
			end
		end
	end
	local h3 = Hero.unpack(b.hero.id, d2)
	expect(Quick.find(h3.slots, "mn_crystal") == nil, "스스로 뺀 뒤의 저장에는 다시 놓지 않는다")
end

-- ⑩ 화면: 달 수정은 맨 위 그림판에 그린다(2026-12-07 S665 사용자 "무니 수정이 제일 먼저보여야해 지금 다른요소에 가려져서 안보이는경우가있어" —
--  전에는 back = 캐릭터 · 졸개 · 주민 · 다른 이펙트 뒤의 그림판. client/lune/cast.luau가 p.top을 맨 끝에 fxTop(이름표 · 피해 숫자 층보다 위)에 그린다)
do
	local Mooni = req("ReplicatedStorage/shared/lune/kits/mooni")
	local shot = nil
	local g = { s = { cr = {} }, tone = {}, fx = { hex = function() end }, shot = function(o)
		shot = o
		return o
	end }
	Mooni.procs.crystalAdd(g, { id = 7, x = 100, y = 200, life = 60 })
	expect(shot ~= nil and shot.top == true and not shot.back, "달 수정 = 맨 위 그림판(top) — 뒤의 그림판(back)이 아니다")
	expect(g.s.cr[1] == shot and shot.id == 7, "세운 수정이 그 수정(id)으로 남는다")
end
