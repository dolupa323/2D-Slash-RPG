-- 기믹은 각성기의 무적으로도 · 맞은 직후의 무적으로도 막히지 않는다(2026-12-27 S872 — 사용자 "각성기 무적으로 대분화나 기믹 사망을 막는경우가 있다는데?")
--  규칙 = 2026-11-05 사용자 "유틸들로 보스 기믹을 씹는경우는 없어야한다 트루데미지로 들어와야해"
--  · 보통 공격은 각성기를 쓰는 동안 그대로 막힌다 · 막 들어선(되살아난) 사람의 보호는 그대로
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local DT = 1 / 20
local RULES = COMBAT.rules
local function open(id: string, seed: number)
	local b = Weekly.boss(id)
	local key = Weekly.key(b, "normal", seed, true)
	local scene = SCENES.scenes[key]
	local room = Room.new(key, scene, Random.new(seed))
	local h = Hero.new(seed, "riven")
	Hero.setLevel(h, 195)
	h.x, h.y = scene.spawn.x, scene.spawn.y
	local heroes = { [h.id] = h }
	h.god = true -- (보스가 서는 동안은 맞지 않게)
	for _ = 1, 160 do
		room:step(heroes, DT)
	end
	h.god, h.invuln, h.hp = nil, 0, h.maxHp
	local boss
	for _, m in room.bosses do
		boss = boss or m
	end
	return room, heroes, h, boss
end
-- how(h) = 그 무적을 건다 · step까지 돌린 뒤 잃은 체력의 몫
local AWAKE = function(h)
	h.awakeT = 4
end
local AFTER = function(h)
	h.invuln = RULES.invuln
end
local FRESH = function(h)
	h.invuln = RULES.arrive
end
-- 기믹마다: 실패가 터지기 바로 앞까지 만들어 두고 한 걸음 돌린다
local CASES = {
	{ id = "lavagiant", name = "대분화", kill = true, make = function(room, m, h, heroes)
		m.state, m.rest = "idle", 99
		m.lava.ventT = 0
		room:step(heroes, DT)
		expect(m.lava.vents ~= nil, "대분화가 시작됐다")
		m.lava.vents.t = DT / 2
	end },
	{ id = "firstdragon", name = "만월", make = function(room, m, h)
		m.state, m.rest = "idle", 99
		m.seal.moon = DT / 2
		h.x = 200
	end },
	{ id = "blacktail", name = "마르는 샘", make = function(room, m, h, heroes)
		m.state, m.rest = "idle", 99
		m.sand.springT = 0
		room:step(heroes, DT)
		expect(m.sand.dry ~= nil, "샘이 마른다")
		m.sand.dry.t, m.sand.dry.on = DT / 2, 0
	end },
	{ id = "blackhorn", name = "뿌리 다시 감기", make = function(room, m, h, heroes)
		m.state, m.rest = "idle", 99
		m.root.bindT = 0
		room:step(heroes, DT)
		expect(m.root.bind ~= nil, "울부짖는다")
		m.root.bind.t = DT / 2
	end },
	{ id = "sandwhale", name = "막힌 숨구멍", make = function(room, m, h, heroes)
		m.state, m.rest = "idle", 99
		m.whale.chokeT = 0
		for _ = 1, 40 do
			if m.whale.choke then
				break
			end
			m.whale.chokeT = 0
			m.state = "idle"
			room:step(heroes, DT)
		end
		expect(m.whale.choke ~= nil, "숨구멍이 막혔다")
		m.whale.choke.t = DT / 2
	end },
	{ id = "shadowarcher", name = "검은 가시밭(즉사)", kill = true, make = function(room, m, h)
		for i, p in m.def.story.patterns do
			if p.id == "thorns" then
				room:bossBegin(m, i, nil, h)
				m.t = p.tell
				h.x, h.y = m.x + 20, m.y
			end
		end
	end },
}
for n, c in CASES do
	for k, how in { ["각성기"] = AWAKE, ["맞은 직후"] = AFTER } do
		local room, heroes, h, m = open(c.id, 40 + n)
		expect(m ~= nil, c.name .. ": 보스가 섰다")
		c.make(room, m, h, heroes)
		h.hp = h.maxHp
		h.invuln, h.awakeT = 0, nil
		how(h)
		for _ = 1, 4 do
			room:step(heroes, DT)
		end
		if c.kill then
			expect(not h.alive, ("%s: %s의 무적으로 살아남지 못한다"):format(c.name, k))
		else
			expect(h.hp <= h.maxHp * 0.7, ("%s: %s의 무적으로 막지 못한다 — 남은 체력 %.0f%%"):format(c.name, k, h.hp / h.maxHp * 100))
		end
	end
end
-- 보통 공격은 각성기가 그대로 막는다
do
	local room, heroes, h, m = open("firstdragon", 90)
	m.state, m.rest = "idle", 99
	AWAKE(h)
	local ev = {}
	room:hurtHero(ev, h, m, 7)
	eq(h.hp, h.maxHp, "보통 공격은 각성기를 쓰는 동안 막힌다")
	h.awakeT = nil
	-- 막 들어선 · 되살아난 보호는 만월도 막는다(화면이 아직 열리지 않았을 수 있다)
	m.seal.moon = DT / 2
	h.x = 200
	FRESH(h)
	room:step(heroes, DT)
	eq(h.hp, h.maxHp, "막 되살아난 사람의 보호는 그대로")
	-- 관리자의 시험용 무적은 그대로
	h.invuln, h.god = 0, true
	m.seal.moon = DT / 2
	room:step(heroes, DT)
	eq(h.hp, h.maxHp, "시험용 무적은 그대로")
end
-- 화면까지: 각성기를 쓰는 도중 대분화에 쓰러져도 멀쩡히 다시 일어난다(검은 띠 · 잠긴 조작이 남지 않는다)
do
	local g = SCREEN_GAME({ seed = 337, who = "riven", levels = { riven = 195 } })
	local rig, state, World = g.rig, g.state, g.World
	local ME = rig.player
	rig.run(3)
	World.jump(ME, "town")
	rig.run(3)
	local s = World.session(ME)
	while s.hero.level < 195 do
		Hero.gainXp(s.hero, 1e12)
	end
	local SHero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
	SHero.advanceAll(s.hero)
	local aw = g.sreq("ReplicatedStorage/shared/lune/sim/awaken").idOf("riven")
	s.hero.skills[aw] = 1
	World.enterWeekly({ s }, g.Weekly.boss("lavagiant"), "normal", true)
	rig.run(9)
	s.hero.god = nil
	local room = World.room(s.scene)
	local m = room.bosses[1]
	m.state, m.rest = "idle", 99
	m.lava.ventT = 0
	rig.run(0.3)
	s.hero.invuln, s.hero.hp = 0, s.hero.maxHp
	s.hero.slots[2], state.slots[2] = aw, aw
	state.me.skills[aw] = 1
	rig.run(0.2)
	rig.key(g.Input.BIND["slot:2"].Name, true)
	rig.run(0.6)
	rig.key(g.Input.BIND["slot:2"].Name, false)
	expect((s.hero.awakeT or 0) > 0, "각성기를 쓰는 중이다")
	m.lava.vents.t = 0.02
	rig.run(0.4)
	expect(not s.hero.alive, "대분화: 각성기를 쓰는 중이어도 쓰러진다")
	rig.run(4)
	expect(state.dead == true and state.skill == nil, "화면도 쓰러졌다 · 쓰던 기술이 끊겼다")
	rig.from(ME, "Return")
	rig.run(3)
	expect(s.hero.alive and not state.dead and not state.busy and state.skill == nil, "다시 일어나 움직일 수 있다")
	local x0 = state.body.x
	rig.key(g.Input.BIND.right.Name, true)
	rig.run(0.6)
	rig.key(g.Input.BIND.right.Name, false)
	expect(state.body.x > x0 + 20, "걷는다 " .. (state.body.x - x0))
	eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
	g.close()
end
