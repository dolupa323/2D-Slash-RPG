-- 「달의 계승자」 — 사냥터 개인화를 진짜 화면으로(2026-12-28 S877): 화면의 사람(리븐)과 다른 사람(무니) 하나가 같은 사냥터에 선다
--  보는 것: ① 키를 눌러 문으로 걸어 들어간다 → 내 몬스터가 화면에 선다 · 다른 사람도 보인다 ② 다른 사람의 바인드 · 공격이 내 화면의 몬스터를 묶거나 맞힌 것처럼 그리지 않는다
--   ③ 파티를 맺으면 1초쯤 뒤 막을 치고 같은 사냥터로 · 알림 한 줄 · 그 뒤로는 바인드도 보인다 ④ 나가면 갈라진다 · 오류가 없다
local g = SCREEN_GAME({ seed = 339, who = "riven", levels = { riven = 120, mooni = 120 } })
local rig, state, World, SCENES, Input = g.rig, g.state, g.World, g.SCENES, g.Input
local Channel = g.sreq("ReplicatedStorage/shared/lune/sim/channel")
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local ME = rig.player
rig.run(3)
local o = g.addOther(900339, "mooni", "곁")
local A, B = g.session(), World.session(o.p)
for _, s in { A, B } do
	while s.hero.level < 120 do
		Hero.gainXp(s.hero, 1e12)
	end
	Hero.advanceAll(s.hero)
	s.hero.god = true
end
-- ① 문까지 키로 걸어간다: r2a1의 오른쪽 문 → r2a2
World.jump(ME, "r2a1")
rig.run(4)
eq(state.sceneKey, "r2a1", "수정 숲의 첫 사냥터")
local door = nil
for _, p in SCENES.scenes.r2a1.portals do
	if p.to == "r2a2" then
		door = p
	end
end
state.body.x, state.body.y = door.x - 70, door.y - 2
A.hero.x, A.hero.y = door.x - 70, door.y - 2
A.trust = true
rig.run(0.6)
local RIGHT, UP = Input.BIND.right.Name, Input.BIND.up.Name
rig.key(RIGHT, true)
for _ = 1, 60 do
	rig.run(0.05)
	if state.body.x >= door.x - 6 then
		break
	end
end
rig.key(RIGHT, false)
rig.run(0.2)
rig.key(UP, true)
rig.run(0.1)
rig.key(UP, false)
rig.run(5)
eq(state.sceneKey, "r2a2", "문을 지나 다음 사냥터로 걸어 들어갔다")
eq(A.scene, "r2a2", "서버도 같은 맵")
expect(A.field ~= "r2a2" and World.room(A.field).own == true, "내 사냥터(" .. tostring(A.field) .. ")")
World.jump(o.p, "r2a2")
rig.from(o.p, "Ready")
rig.run(2)
expect(B.scene == A.scene and B.field ~= A.field, "다른 사람은 같은 맵 · 다른 사냥터")
local function other()
	return state.others and state.others.list[900339]
end
expect(other() ~= nil and other().sprite ~= nil, "다른 사람이 내 화면에 보인다")
expect(state.others.apart[900339] == true and state.cast.apart == state.others.apart, "화면이 다른 사냥터의 사람인 것을 안다")
-- 내 화면의 몬스터 = 내 사냥터의 것
local function same(): (number, number)
	local n, bad = 0, 0
	for _, m in World.room(A.field).mobs do
		local c = state.mobs:get(m.id)
		if m.state ~= "gone" and m.state ~= "dead" and m.state ~= "spawn" then
			n += 1
			if not c or math.abs(c.x - m.x) > 24 then
				bad += 1
			end
		end
	end
	return n, bad
end
local n, bad = same()
expect(n > 3 and bad == 0, ("내 화면의 몬스터 %d마리가 모두 내 사냥터의 자리에 있다(어긋난 것 %d)"):format(n, bad))
-- ② 다른 사람이 내 몬스터가 있는 자리에서 바인드 · 공격을 쓴다
local function near() -- 그 사람을 내 화면의 몬스터 곁에
	local best = nil
	for _, c in state.mobs.mobs do
		if c.state ~= "gone" and c.state ~= "dead" and c.state ~= "spawn" then
			best = c
			break
		end
	end
	B.trust, B.stale, B.loading = true, nil, nil
	B.hero.x, B.hero.y, B.hero.dir = best.x - 20, best.info.y, 1
	rig.run(0.3)
	return best
end
local bind = nil
for id, def in g.sreq("ReplicatedStorage/shared/lune/data/combat.generated").cast do
	if def.who == "mooni" and def.type == "bind" and not string.find(id, "_g$") then
		bind = id
	end
end
expect(bind ~= nil, "무니의 바인드(" .. tostring(bind) .. ")")
local function bound(): number
	local k = 0
	for _, c in state.mobs.mobs do
		if (c.bind or 0) > 0 then
			k += 1
		end
	end
	return k
end
local function castBind(): number
	near()
	B.hero.cds[bind], B.skill = nil, nil
	B.hero.skills[bind] = math.max(1, B.hero.skills[bind] or 0)
	for _, m in World.room(B.field).mobs do
		m.bindImm, m.maxHp, m.hp = 0, 1e12, 1e12 -- (묶는 순간의 한 타로 쓰러지면 묶임도 풀린다)
	end
	for _, c in state.mobs.mobs do
		c.bindImm, c.bind = 0, 0
	end
	rig.from(o.p, "Skill", bind, 1, B.hero.x, B.hero.y, 1)
	local most = 0
	for _ = 1, 30 do
		rig.run(0.1)
		most = math.max(most, bound())
	end
	return most
end
local acts = 0
local start0 = state.cast.start
state.cast.start = function(self, a, id, ...)
	if a.id == 900339 then
		acts += 1
	end
	return start0(self, a, id, ...)
end
eq(castBind(), 0, "다른 사냥터의 사람의 바인드는 내 몬스터를 묶은 것처럼 그리지 않는다")
expect(acts >= 1, "그 사람이 기술을 쓰는 모습은 보인다")
local hp0 = {}
for _, m in World.room(A.field).mobs do
	hp0[m.id] = m.hp
end
near()
for id, def in g.sreq("ReplicatedStorage/shared/lune/data/combat.generated").cast do
	if def.who == "mooni" and (def.type == "mob" or def.type == "boss" or def.type == "attack" or def.type == "nuke") and not string.find(id, "_g$") then
		B.hero.cds[id], B.skill = nil, nil
		B.hero.skills[id] = math.max(1, B.hero.skills[id] or 0)
		rig.from(o.p, "Skill", id, 1, B.hero.x, B.hero.y, 1)
		rig.run(1.2)
	end
end
local hurt = 0
for _, m in World.room(A.field).mobs do
	if m.hp < hp0[m.id] then
		hurt += 1
	end
end
eq(hurt, 0, "다른 사람의 공격은 내 몬스터를 다치게 하지 않는다")
-- ③ 파티
local floats = {}
local float0 = state.fx.float
local function watch()
	local fx = state.fx
	if fx.watched then
		return
	end
	fx.watched = true
	fx.float = function(self, text, ...)
		table.insert(floats, text)
		return float0(self, text, ...)
	end
end
rig.from(o.p, "Party", "invite", ME.UserId)
rig.run(0.3)
rig.from(ME, "Party", "accept")
local t = 0
while A.field ~= B.field and t < 3 do
	rig.run(0.1)
	t += 0.1
end
expect(A.field == B.field and t <= 1.3, ("파티를 맺은 지 %.1f초 만에 같은 사냥터로"):format(t))
for _ = 1, 60 do
	rig.run(0.1)
	watch()
end
eq(state.sceneKey, "r2a2", "같은 맵 그대로")
expect(not state.busy and not state.sceneRunning, "막이 걷혔다")
local told = false
for _, text in floats do
	told = told or text == Channel.FIELD.words.joined
end
expect(told, "머리 위에 한 줄: " .. Channel.FIELD.words.joined)
expect(state.others.apart[900339] == nil, "이제 같은 사냥터의 사람")
n, bad = same()
expect(n > 0 and bad == 0, ("내 화면의 몬스터 = 합쳐진 사냥터의 몬스터(%d마리 · 어긋난 것 %d)"):format(n, bad))
expect(castBind() >= 1, "파티원의 바인드는 내 화면의 몬스터에도 보인다")
-- ④ 나간다
rig.from(ME, "Party", "leave")
rig.run(6)
expect(A.field ~= B.field, "파티에서 나오면 갈라진다")
expect(state.others.apart[900339] == true, "화면도 안다")
n, bad = same()
expect(n > 3 and bad == 0, ("새 사냥터의 몬스터가 화면에 선다(%d마리 · 어긋난 것 %d)"):format(n, bad))
eq(#(rig.errors or {}), 0, "화면 · 서버의 오류 없음")
g.close()
