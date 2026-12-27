-- 「달의 계승자」 — 스킬을 쓰는 도중에 쓰러지면 그 자리에 쓰러진다(2026-12-13 S743 — 진짜 화면 코드 + 진짜 서버 코드):
--  여러 번에 나눠 몸을 옮기는 스킬(리븐 「무영 섬」 — 50점씩 여섯 번)은 시작할 때 뒤의 것까지 걸어 두어, 도중에 쓰러지면 쓰러진 몸이 화면에서만 200점쯤 더 날아갔다
--  → 제자리 소생을 받으면 서버가 아는 자리(쓰러진 자리)로 도로 튕겨 갔다. 모든 맵을 아무 키로 도는 검사에서 나왔다.
--  뛰어 있다가 쓰러지면 비석이 땅에 선다: 전에는 서버가 뛰어 있던 높이를 그대로 알아 다른 사람 화면에서 비석이 공중에 떠 있었고, 높은 데서 떨어져 쓰러진 사람은 소생을 받으면 그 높이로 튕겨 올라갔다.
--  네 직업의 배운 스킬을 모두, 쓰고 나서 0.05 ~ 0.35초 뒤에 쓰러뜨려 본다.
local FIELD = "r3d2"
for _, class in { "riven", "axion", "reaper", "salamander" } do
	local g = SCREEN_GAME({ seed = 284, who = class, levels = { axion = 200, riven = 200, reaper = 200, salamander = 200, mooni = 88 } })
	local rig, state, World, Input = g.rig, g.state, g.World, g.Input
	local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
	local ME = rig.player
	World.jump(ME, FIELD)
	rig.run(4)
	local s = g.session()
	local h, room = s.hero, World.room(s.field)
	for _, m in room.mobs do
		m.away, m.state, m.respawn = true, "gone", math.huge
	end
	local mob = { lv = 100, x = h.x, y = h.y, def = {}, kind = "slime", state = "idle", id = 0 }
	local back = 0
	local fire0 = Net.FireClient
	Net.FireClient = function(name, p, ...)
		if name == "Warp" and p == ME then
			back += 1
		end
		return fire0(name, p, ...)
	end
	local key = Input.BIND["slot:1"].Name
	local ids = {}
	for id, lv in h.skills do
		if lv > 0 then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	local W = g.SCENES.scenes[FIELD].w * 16
	local cast, falls, worst, worstId, far = 0, 0, 0, "", 0
	for _, skill in ids do
		state.slots[1] = skill
		for _, after in { 0.05, 0.15, 0.25, 0.35 } do
			-- 살아서 · 맵 가운데에서 · 다시 쓰기 없이
			rig.upAll()
			h.hp, h.alive, h.invuln = h.maxHp, true, 0
			table.clear(h.cds)
			table.clear(state.cds)
			s.trust = true
			state.body.x, state.body.vx, state.dir = W / 2, 0, 1
			rig.run(0.3)
			rig.key(key, true)
			rig.run(0.034)
			if not state.skill then
				rig.key(key, false)
				rig.run(0.2)
				break -- 걸어 두는 버프 · 패시브 · 바로 나가는 것
			end
			local id = state.skill.id
			cast += 1
			rig.run(after)
			h.invuln = 0
			local step = room.step
			room.step = function(self, ...)
				self.step = nil
				local ev = step(self, ...)
				h.invuln = 0
				self:hurtHero(ev, h, mob, 1, true)
				return ev
			end
			for _ = 1, 12 do
				rig.run(1 / 30)
				if state.dead then
					break
				end
			end
			rig.upAll()
			if not state.dead then
				room.step = nil
				rig.run(1.5) -- (맞지 않는 기술 — 각성기)
				continue
			end
			falls += 1
			local x0, sx = state.body.x, h.x
			rig.run(1.2)
			local drift = math.max(math.abs(state.body.x - x0), math.abs(h.x - sx))
			if drift > 12 then
				print(("  [밀림] %s %.2f초 뒤: 화면 %.0f → %.0f · 서버 %.0f → %.0f"):format(id, after, x0, state.body.x, sx, h.x))
			end
			if drift > worst then
				worst, worstId = drift, id
			end
			-- 제자리 소생
			local b0 = back
			h.alive, h.hp = true, h.maxHp
			Net.FireClient("Raise", ME, {})
			rig.run(0.8)
			if back > b0 or math.abs(state.body.x - h.x) > 40 then
				far += 1
			end
			rig.run(0.6)
		end
	end
	Net.FireClient = fire0
	print(("  %s: 쓴 기술 %d · 쓰러짐 %d · 가장 많이 %.0f점(%s)"):format(class, cast, falls, worst, worstId))
	expect(cast >= 40 and falls >= 30, ("%s: 기술 %d번을 쓰고 %d번 쓰러졌다"):format(class, cast, falls))
	expect(worst < 12, ("%s: 쓰러진 몸이 더 움직이지 않는다(가장 많이 %.0f점 · %s)"):format(class, worst, worstId))
	eq(far, 0, class .. ": 제자리 소생 뒤 자리가 튕기지 않는다")
	g.close()
end

-- 공중에서 쓰러진다: 내 자리(높은 맵) · 같은 맵의 다른 사람
do
	local g = SCREEN_GAME({ seed = 285, who = "riven", levels = { axion = 100, riven = 100, reaper = 100, salamander = 100, mooni = 88 } })
	local rig, state, World, SCENES = g.rig, g.state, g.World, g.SCENES
	local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
	local BossPat = g.sreq("ReplicatedStorage/shared/lune/sim/bosspat")
	local Physics = g.sreq("ReplicatedStorage/shared/lune/sim/physics")
	local ME = rig.player
	local other = g.addOther(900284, "mooni", "곁")
	local TALL = FIELD -- 20칸(320점)까지 떨어지는 사냥터
	local sc = SCENES.scenes[TALL]
	World.jump(ME, TALL)
	World.jump(other.p, TALL)
	rig.run(4)
	rig.from(other.p, "Ready")
	rig.run(1)
	local s = g.session()
	local room = World.room(s.field)
	for _, m in room.mobs do
		m.away, m.state, m.respawn = true, "gone", math.huge
	end
	local mob = { lv = 100, x = 0, y = 0, def = {}, kind = "slime", state = "idle", id = 0 }
	-- 맵에서 발밑이 200점 넘게 빈 자리
	local hx, hy, hf = nil, nil, nil
	for tx = 2, sc.w - 3 do
		for ty = 2, sc.h - 2 do
			local x, y = tx * 16 + 8, ty * 16
			local f = BossPat.floorBelow(sc, x, y)
			if not hx and f - y >= 200 and f < sc.h * 16 and not Physics.solidBox(sc, x, y) then
				hx, hy, hf = x, y, f
			end
		end
	end
	expect(hx ~= nil, "높이 뜬 자리를 찾았다")
	local function fell(h, at)
		h.invuln, h.god = 0, nil
		local room = at or room -- (다른 사람은 제 사냥터에서 쓰러진다 — 2026-12-28 S877)
		local step = room.step
		room.step = function(self, ...)
			self.step = nil
			local ev = step(self, ...)
			h.invuln = 0
			self:hurtHero(ev, h, mob, 1, true)
			return ev
		end
	end
	local back, fire0 = 0, Net.FireClient
	Net.FireClient = function(name, p, ...)
		if name == "Warp" and p == ME then
			back += 1
		end
		return fire0(name, p, ...)
	end
	local h = s.hero
	s.trust = true
	state.body.x, state.body.y, state.body.vx, state.body.vy, state.body.ground = hx, hy, 0, 0, false
	h.x, h.y = hx, hy
	fell(h)
	rig.run(0.3)
	expect(state.dead and not h.alive, "떨어지는 도중에 쓰러졌다")
	rig.run(3)
	eq(state.body.y, hf, "내 화면의 몸은 땅에 있다")
	eq(h.y, hf, "서버가 아는 자리도 그 땅이다")
	back = 0
	h.alive, h.hp = true, h.maxHp
	Net.FireClient("Raise", ME, {})
	rig.run(1.5)
	eq(back, 0, "소생을 받아도 튕겨 올라가지 않는다")
	eq(state.body.y, hf, "그 자리에서 일어난다")
	-- 다른 사람이 60점 위에서 쓰러진다
	local os = World.session(other.p)
	local ohero = os.hero
	ohero.x, ohero.y, ohero.hp = hx + 30, BossPat.floorBelow(sc, hx + 30, hf - 20) - 60, ohero.maxHp
	local floor = BossPat.floorBelow(sc, ohero.x, ohero.y)
	rig.run(0.5)
	fell(ohero, World.room(os.field))
	rig.run(3)
	expect(not ohero.alive, "다른 사람이 쓰러졌다")
	local o = state.others.list[900284]
	expect(o ~= nil and o.fallen == true and o.grave ~= nil and o.grave.Visible, "비석이 보인다")
	expect(o ~= nil and math.abs(o.y - floor) < 1, ("비석이 땅에 선다(땅 %d · 비석 %.0f)"):format(floor, o and o.y or -1))
	Net.FireClient = fire0
	g.close()
end
