-- 「달의 계승자」 — 4차 공용 스킬 「용사의 의지」(c_will · 2026-12-01 밤 — 공방 design/combat.js BUFFS.c_will · jobs.js COMMON · 게임 sim/buffs.luau).
--  사용자 2026-12-01: "의지 스킬추가해서 쓸수있도록 상태이상해제" — 그 전: 준비 중인 스킬이라 Lv.150에 4차 스킬 포인트 5가 남았다.
--  하는 일: 누르는 순간 걸려 있는 상태 이상을 모두 풀고 3초 동안 걸리지 않는다 · 다시 쓰기 = Lv.1 420 → 2 390 → 3 360 → 4 330 → 마스터 300초.
--   지금 게임에 있는 캐릭터의 상태 이상 = 「회복 금지」 하나(검은 심장의 잔재 「검은 맥박」의 핏줄 — sim/sealgim.luau). 풀지 않는 것: 쓰러진 뒤의 약해짐 · 룬의 저주 · 보상 멈춤 같은 벌칙 · 운영의 것.
--  보는 것: ① 자료(게임에 들어왔다 · 수 · 레벨마다의 글 = 자료) ② 다섯 직업 모두 Lv.150에서 마스터하고 남는 포인트 0 ③ 진짜 보스 기믹(검은 맥박)으로 걸린 회복 금지를 푼다 · 3초 동안 다시 걸리지 않는다 ·
--   끝나면 핏줄이 남아 있는 한 다시 걸린다 · 맥박이 시작될 때 걸려 있었으면 처음부터 안 걸린다 ④ 진짜 서버의 Skill 처리로: 풀린다 · 버프 3초 · 다시 쓰기 · 벌칙은 그대로 · 화면에 알린다 ⑤ 버프 시퀀스에는 들지 않는다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local DT = 1 / 20
local ID = "c_will"

local handlers, fired = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(fired, { name = name, p = player, args = { ... } })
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
	logAdd = function() return 0 end, logGet = function() return 0 end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Seal = req("ReplicatedStorage/shared/lune/sim/sealgim")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Seq = req("ReplicatedStorage/shared/lune/sim/sequence")
World.start()

-- ① 자료
local def = COMBAT.buffs[ID]
expect(COMBAT.ready[ID] == true, "용사의 의지가 게임에 들어왔다(COMBAT.ready)")
expect(def ~= nil and def.who == "all" and def.job == 4 and def.cast == "instant", "4차 공용 · 누르면 바로")
eq(def.max, 5, "마스터 5")
eq(def.dur, 3, "걸리지 않는 시간 3초")
eq(def.cd, 300, "마스터의 다시 쓰기 300초")
expect(def.fx.cleanse == true and def.fx.cdStep == 30, "상태 이상을 푼다 · 한 레벨 낮을 때마다 다시 쓰기 +30초")
local CDS = { 420, 390, 360, 330, 300 }
for lv = 1, 5 do
	eq(Buffs.cdOf({ skills = { [ID] = lv } }, ID), CDS[lv], ("Lv.%d의 다시 쓰기"):format(lv))
	local text = COMBAT.kitEffects[ID] and COMBAT.kitEffects[ID][lv]
	expect(typeof(text) == "string" and string.find(text, ("다시 쓰기 %d초"):format(CDS[lv]), 1, true) ~= nil and string.find(text, ("— %d초"):format(def.dur), 1, true) ~= nil, ("Lv.%d의 글 = 자료(%s)"):format(lv, tostring(text)))
end
eq(Buffs.cdOf({ skills = {} }, "c_hero"), COMBAT.buffs.c_hero.cd, "다른 버프의 다시 쓰기는 설계 그대로")
expect(Buffs.AILS.healBan ~= nil, "상태 이상의 칸: 회복 금지")
expect(Buffs.AILS.weak == nil and Buffs.AILS.curse == nil and Buffs.AILS.inCheck == nil and Buffs.AILS.rewardStop == nil, "벌칙 · 운영의 것은 상태 이상이 아니다")

-- ② 다섯 직업: Lv.150에서 「추천대로 찍기」 → 마스터 · 남는 포인트 0
for class in CLASSES.classes do
	local h = Hero.new(22300, class)
	Hero.setLevel(h, 150, Hero.jobAt(150))
	Hero.autoSkill(h)
	eq(h.skills[ID], 5, class .. ": 용사의 의지를 마스터한다")
	eq(h.sp, 0, class .. ": Lv.150에 남는 스킬 포인트 0(그 전 5)")
	expect(Buffs.learned(h, ID), class .. ": 걸 수 있다")
	-- 4차가 되자마자(Lv.100)도 배울 수 있다
	local y = Hero.new(22301, class)
	Hero.setLevel(y, 101, Hero.jobAt(101))
	y.skills[ID] = nil
	expect(Hero.skillUp(y, ID) and y.skills[ID] == 1, class .. ": 4차가 되면 포인트로 배운다")
	-- 3차는 못 배운다
	local z = Hero.new(22302, class)
	Hero.setLevel(z, 99, Hero.jobAt(99))
	expect(not Hero.skillUp(z, ID), class .. ": 3차는 배우지 못한다")
end

-- ③ 진짜 보스 기믹: 검은 심장의 잔재의 「검은 맥박」(sim/sealgim.luau — 방이 걸음마다 회복 금지를 다시 건다)
do
	local scene = SCENES.scenes.r5fd
	local FLOOR = scene.spawn.y
	local G = COMBAT.mobs.firstdragon.story.gimmick
	local P = G.pulse
	local function open(seed: number)
		local room = Room.new("r5fd#will" .. seed, scene, Random.new(seed))
		local heroes, list = {}, {}
		for i, x in { 200, 600 } do
			local p = Hero.new(seed * 10 + i, "riven")
			Hero.setLevel(p, 165, Hero.jobAt(165))
			Hero.autoSkill(p)
			p.x, p.y = x, FLOOR
			heroes[p.id] = p
			table.insert(list, p)
		end
		for _ = 1, 30 do
			room:step(heroes, DT)
		end
		local boss
		for _, m in room.bosses do
			if m.kind == "firstdragon" then
				boss = m
			end
		end
		return room, heroes, boss, list[1], list[2]
	end
	local function run(room, heroes, seconds: number, a, c)
		for _ = 1, math.floor(seconds / DT + 0.5) do
			a.x, a.y, c.x, c.y = 200, FLOOR, 600, FLOOR
			a.invuln, c.invuln = 0, 0
			room:step(heroes, DT)
			Buffs.tick(a, DT) -- (버프의 시간은 서버 world.luau가 걸음마다 흘린다 — 방만 돌리는 여기서는 손으로)
			Buffs.tick(c, DT)
		end
	end
	local function begin(room, heroes, m, a, c)
		m.state, m.rest = "idle", 99
		m.seal.moonT, m.seal.pulseT = 999, 0
		run(room, heroes, 0.1, a, c)
		expect(m.seal.pulse ~= nil, "검은 맥박이 시작됐다")
		m.seal.pulse.nextBeam = 999 -- (달빛 줄기는 놓지 않는다 — 핏줄이 남아 있게)
	end
	-- 걸린 뒤에 푼다
	local room, heroes, m, a, c = open(7)
	begin(room, heroes, m, a, c)
	expect(Seal.latched(m, a) and not Hero.canHeal(a) and not Hero.canHeal(c), "핏줄이 붙어 둘 다 회복 금지")
	expect(Buffs.ailing(a), "상태 이상에 걸려 있다")
	a.hp = math.floor(a.maxHp * 0.5)
	Bag.give(a, "potion4", 3)
	a.potionWait = 0
	local healed, why = Hero.drink(a, "potion4")
	expect(healed == nil and why == G.words.banned, "풀기 전: 물약을 마시지 못한다")
	local castAt = room.time
	local pow = Buffs.cast(a, ID, castAt)
	expect(pow ~= nil, "용사의 의지를 쓴다")
	expect(Hero.canHeal(a) and a.healBanWhy == nil and not Buffs.ailing(a), "회복 금지가 풀렸다")
	expect(not Hero.canHeal(c), "다른 사람은 그대로 회복 금지")
	expect(Buffs.immune(a) and not Buffs.immune(c), "쓴 사람만 걸리지 않는 상태")
	a.potionWait = 0
	healed = Hero.drink(a, "potion4")
	expect(healed ~= nil and Bag.count(a, "potion4") == 2, "물약을 마신다")
	run(room, heroes, 2, a, c)
	expect(Seal.latched(m, a), "핏줄은 그대로 붙어 있다(기믹 자체를 없애지는 않는다)")
	expect(Hero.canHeal(a), "걸린 동안(2초 뒤)에는 방이 다시 걸지 못한다")
	run(room, heroes, 1.3, a, c)
	expect(not Buffs.immune(a), "3초 뒤에는 끝난다")
	expect(not Hero.canHeal(a) and a.healBanWhy == G.words.banned, "끝나면 핏줄이 남아 있는 한 다시 회복 금지(까닭의 글도)")
	expect(Buffs.cast(a, ID, room.time) == nil, "다시 쓰기 동안에는 못 쓴다")
	expect(Buffs.cast(a, ID, castAt + 299) == nil and Buffs.cast(a, ID, castAt + 301) ~= nil, "마스터 = 쓴 때에서 300초 뒤에 다시")
	-- 맥박이 시작될 때 걸려 있었으면 처음부터 안 걸린다
	local room2, heroes2, m2, a2, c2 = open(8)
	expect(Buffs.cast(a2, ID, room2.time) ~= nil, "(먼저 써 둔다)")
	begin(room2, heroes2, m2, a2, c2)
	expect(Seal.latched(m2, a2) and Hero.canHeal(a2) and not Hero.canHeal(c2), "걸려 있는 동안 시작된 맥박: 핏줄은 붙지만 회복은 된다")
	run(room2, heroes2, 3.2, a2, c2)
	expect(not Hero.canHeal(a2), "끝나면 걸린다")
end

-- ④ 진짜 서버의 Skill 처리
do
	local uid = 22310
	local function make(class: string, lv: number)
		uid += 1
		local name = "의지" .. uid
		local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
		handlers.Ready(p)
		local made = handlers.Chars(p, "create", name, class)
		handlers.Chars(p, "enter", made.id)
		local s = World.session(p)
		local h = s.hero
		Hero.setLevel(h, 150, Hero.jobAt(150))
		Hero.autoSkill(h)
		if lv < 5 then
			h.skills[ID] = lv
		end
		h.hp = h.maxHp
		return p, s, h
	end
	for class, cdef in CLASSES.classes do
		if cdef.hidden then
			continue -- 숨김 직업(궁수 — 가제 · 관리자만 만든다: 2026-12-23 S845 · 그 직업의 것은 tests/302_lune_bow.luau가 본다) — 여기의 make는 보통 사람의 만들기라 거절된다
		end
		local p, s, h = make(class, 5)
		h.inCheck, h.inCine = nil, false
		-- 걸려 있는 것: 상태 이상(회복 금지) + 벌칙 · 운영의 것
		h.healBan, h.healBanWhy = 20, "회복 금지"
		h.weak, h.curse, h.rewardStop = 100, 0.5, true
		table.clear(fired)
		handlers.Skill(p, ID, 1, h.x, h.y, 1)
		expect((h.healBan or 0) == 0 and h.healBanWhy == nil and Hero.canHeal(h), class .. ": 서버의 Skill 처리로 회복 금지가 풀린다")
		expect(h.buffs[ID] ~= nil and math.abs(h.buffs[ID].t - 3) < 0.2, class .. ": 3초 동안 걸리지 않는 버프")
		expect(Buffs.immune(h), class .. ": 걸리지 않는 상태")
		expect(math.abs((h.cds[ID] or 0) - (World.now + 300)) < 0.5, class .. ": 다시 쓰기 300초(마스터)")
		expect(h.weak == 100 and h.curse == 0.5 and h.rewardStop == true, class .. ": 약해짐 · 룬의 저주 · 보상 멈춤은 풀지 않는다")
		local told = false
		for _, f in fired do
			told = told or (f.p == p and f.name == "Self")
		end
		expect(told, class .. ": 쓴 사람의 화면에 알린다(Self — 걸린 버프가 실려 간다 · 방의 다른 사람에게는 Buffs)")
		-- 3초 뒤: 버프가 끝난다 · 다시 눌러도 다시 쓰기 동안에는 걸리지 않는다
		h.rewardStop, h.curse = nil, nil
		for _ = 1, 70 do
			World.tick(DT)
		end
		expect(h.buffs[ID] == nil and not Buffs.immune(h), class .. ": 3초 뒤에 끝난다")
		h.healBan = 20
		handlers.Skill(p, ID, 1, h.x, h.y, 1)
		expect(h.healBan > 0 and h.buffs[ID] == nil, class .. ": 다시 쓰기 동안에는 풀지 못한다")
		World.removePlayer(p)
	end
	-- 레벨 1 = 420초
	local p, s, h = make("axion", 1)
	h.healBan = 20
	handlers.Skill(p, ID, 1, h.x, h.y, 1)
	expect((h.healBan or 0) == 0, "Lv.1도 푼다")
	expect(math.abs((h.cds[ID] or 0) - (World.now + 420)) < 0.5, "Lv.1의 다시 쓰기 420초")
	-- 매크로 확인이 떠 있는 동안에는 어느 스킬도 받지 않는다(그대로)
	h.cds[ID] = nil
	h.buffs[ID] = nil
	h.healBan, h.inCheck = 20, true
	handlers.Skill(p, ID, 1, h.x, h.y, 1)
	expect(h.healBan > 0, "매크로 확인 중에는 쓰지 못한다(다른 스킬과 같다)")
	h.inCheck = nil
	-- 배우지 않았으면 못 쓴다
	h.skills[ID] = nil
	handlers.Skill(p, ID, 1, h.x, h.y, 1)
	expect(h.healBan > 0, "배우지 않았으면 쓰지 못한다")
	local _ = s
	World.removePlayer(p)
end

-- ⑤ 버프 시퀀스(한 키로 버프 여럿)에는 들지 않는다 — 필요한 순간에 쓰는 것이다
do
	local h = Hero.new(22399, "axion")
	Hero.setLevel(h, 150, Hero.jobAt(150))
	Hero.autoSkill(h)
	expect(Seq.can(h, "buff", "c_hero"), "달의 용사는 버프 시퀀스에 넣을 수 있다")
	expect(not Seq.can(h, "buff", ID), "용사의 의지는 버프 시퀀스에 넣지 못한다")
end
