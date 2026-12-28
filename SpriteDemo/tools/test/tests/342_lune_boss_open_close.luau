-- 「달의 계승자」 — 모든 주간 보스: 싸움의 처음과 끝(2026-12-28 S881)
--  ① 처음: 첫 공격은 들어온 사람의 보호(2.5초)가 끝난 뒤에 닿는다 — 디스코드 제보 「검은뿔 피격」: "검은뿔 레이드 들어간직후나오는 들이받기의 피해가 들어오지않습니다"
--  ② 끝: 이긴 뒤(쓰러뜨린 뒤 · 용암 거인의 팔을 다 깎은 뒤)에는 돌던 기믹이 아무도 쓰러뜨리지 않는다 — 제보 「용암거인 대분화」: "용암거인 팔을 깬직후 대분화가 터지며죽은후 맵이 넘어갔습니다"
local g = SCREEN_GAME({ seed = 342, who = "riven", levels = { riven = 195 } })
local rig, World, Weekly = g.rig, g.World, g.Weekly
local ME = rig.player
local Room = g.sreq("ReplicatedStorage/shared/lune/sim/room")
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local BossFx = g.creq("ReplicatedStorage/shared/lune/bossfx")
local COMBAT = g.sreq("ReplicatedStorage/shared/lune/data/combat.generated")
rig.run(3)
World.jump(ME, "town")
rig.run(4)
local function s()
	return World.session(ME)
end
local function bossOf(room)
	for _, m in room.bosses do
		if not m.away and m.state ~= "gone" and m.state ~= "dead" then
			return m
		end
	end
	return nil
end
-- 보스가 친 것이 들어온 사람의 보호에 막힌 수(맞은 뒤의 짧은 무적은 빼고)
local eaten, landed, firstAt = 0, 0, nil
local hurt0 = Room.hurtHero
Room.hurtHero = function(self, events, h, mob, ...)
	if self.weekly and h.alive and mob.boss ~= false then
		if h.invuln > COMBAT.rules.invuln + 0.001 then
			eaten += 1
		else
			landed += 1
			firstAt = firstAt or World.now
		end
	end
	return hurt0(self, events, h, mob, ...)
end
local kinds, hits = 0, 0
for _, b in Weekly.DATA.bosses do
	for try = 1, 3 do
		eaten, landed, firstAt = 0, 0, nil
		s().hero.level = 195
		World.jump(ME, "town")
		rig.run(1.5)
		World.enterWeekly({ s() }, b, if try == 3 then "hard" else "normal", true)
		s().hero.god = nil
		-- 방의 그림을 불러오는 시간(실제 게임 — 막이 걷힐 때까지 서버는 「불러오는 중」으로 두고 보스는 벌써 움직인다)
		for _ = 1, ({ 0, 15, 30 })[try] do
			s().loading, s().hero.invuln = World.now, 12
			rig.run(0.1)
		end
		s().loading, s().hero.invuln = nil, COMBAT.rules.arrive -- (world.luau arrived)
		for _ = 1, 24 do -- 12초: 보스 곁에 서서 첫 공격들을 맞는다
			rig.run(0.5)
			local room = World.room(s().scene)
			local m = room and room.bosses and bossOf(room)
			s().hero.hp = s().hero.maxHp
			if m and s().hero.alive then
				local x = math.clamp(m.x + (if try == 2 then -60 else 60), m.a, m.b)
				s().hero.x = x
				g.state.body.x = x
			end
		end
		if eaten > 0 then
			print(("[342] %s %d번째: 보호에 막힌 공격 %d · 들어간 공격 %d"):format(b.id, try, eaten, landed))
		end
		eq(eaten, 0, ("%s %d번째: 들어온 사람의 보호에 막힌 보스의 공격이 없다"):format(b.id, try))
		hits += landed
		if not s().hero.alive then
			rig.from(ME, "Return")
			rig.run(4)
		end
	end
	kinds += 1
end
expect(kinds >= 12, "보스를 모두 보았다 " .. kinds)
expect(hits >= kinds * 2, "그 뒤의 공격은 제대로 맞았다 " .. hits)

-- ② 이긴 뒤
-- 용암 거인: 방마다(왼팔 · 오른팔) 대분화가 1초 남았을 때 팔을 다 깎는다
local lava = Weekly.boss("lavagiant")
for part = 1, 2 do
	World.jump(ME, "town")
	rig.run(1.5)
	World.enterWeekly({ s() }, lava, "normal", true)
	rig.run(8)
	for p = 1, part do
		local room = World.room(s().scene)
		local m = bossOf(room)
		expect(m ~= nil and m.ph == p, ("용암 거인 %d번째 방에 섰다"):format(p))
		eq(BossFx.phaseOf(m.hp, m.maxHp, m.def.story.gimmick.parts), p, ("용암 거인 %d번째 방: 체력이 그 부위의 것이다(화면이 앞 방의 그림을 그리지 않는다)"):format(p))
		s().hero.god = nil
		s().hero.hp, s().hero.invuln = s().hero.maxHp, 0
		if p == part then
			-- 대분화를 부른다
			m.lava.ventT = 0
			for _ = 1, 40 do
				rig.run(0.1)
				if m.lava.vents then
					break
				end
			end
			expect(m.lava.vents ~= nil, "대분화가 돈다")
			m.lava.vents.t = 1
			m.lava.flood = 0
		end
		room:damageMob(m, 1e15, m.x, s().hero.id)
		expect(m.lava.toShift or m.state == "shift", "팔을 다 깎았다")
		local scene0 = s().scene
		for _ = 1, 30 do
			rig.run(0.2)
			if p == part then
				expect(s().hero.alive, ("팔을 깬 뒤 %d번째 방: 쓰러지지 않는다"):format(p))
			end
			s().hero.hp = s().hero.maxHp
			if s().scene ~= scene0 then
				break
			end
		end
		expect(s().scene ~= scene0, ("용암 거인 %d번째 방: 다음 방으로 넘어간다"):format(p))
		rig.run(6)
		local m2 = bossOf(World.room(s().scene))
		eq(BossFx.phaseOf(m2.hp, m2.maxHp, m2.def.story.gimmick.parts), p + 1, ("넘어간 %d번째 방: 체력이 그 부위의 것이다"):format(p + 1))
	end
end
-- 모든 보스: 기믹이 곧 터질 때 보스를 쓰러뜨린다 → 그 뒤 12초 동안 아무도 쓰러지지 않는다
local function soon(v, depth: number) -- 기믹의 남은 시간들을 1초로
	for k, x in v do
		if typeof(x) == "number" and typeof(k) == "string" and (k == "t" or string.match(k, "T$")) and x > 1 then
			v[k] = 1
		elseif typeof(x) == "table" and depth < 2 and k ~= "def" and k ~= "h" and k ~= "blisters" and k ~= "heartAdd" and k ~= "heroes" then
			soon(x, depth + 1)
		end
	end
end
local died = {}
for _, b in Weekly.DATA.bosses do
	World.jump(ME, "town")
	rig.run(1.5)
	World.enterWeekly({ s() }, b, "normal", true)
	rig.run(8)
	local room = World.room(s().scene)
	local m = room and bossOf(room)
	if not m then
		continue
	end
	s().hero.god = true
	for _, key in { "root", "wing", "frost", "sand", "whale", "cart", "twin", "heads", "seal", "clock", "gim", "lava" } do
		if typeof(m[key]) == "table" then
			soon(m[key], 0)
		end
	end
	rig.run(2.5) -- 기믹이 시작된다
	for _, key in { "root", "wing", "frost", "sand", "whale", "cart", "twin", "heads", "seal", "clock", "gim", "lava" } do
		if typeof(m[key]) == "table" then
			soon(m[key], 0)
		end
	end
	for _, q in room.bosses do
		if q.state ~= "gone" then
			q.hp, q.state, q.t = 0, "dead", 0
		end
	end
	if room.weekly then
		room.weekly.state = "won"
	end
	room.blasts, room.waves, room.stays, room.shots = {}, {}, {}, {}
	s().hero.god, s().hero.invuln, s().hero.hp = nil, 0, s().hero.maxHp
	for _ = 1, 24 do
		if World.room(s().scene) ~= room then
			break
		end
		s().hero.invuln = 0
		rig.run(0.5)
		if not s().hero.alive then
			table.insert(died, b.id)
			break
		end
	end
	if not s().hero.alive then
		rig.from(ME, "Return")
		rig.run(4)
	end
end
eq(#died, 0, "보스를 쓰러뜨린 뒤에는 돌던 기믹이 쓰러뜨리지 않는다: " .. table.concat(died, " "))
