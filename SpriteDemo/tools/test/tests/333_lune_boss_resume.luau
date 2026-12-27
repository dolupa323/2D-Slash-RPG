-- 보스전에서 쓰러졌다가 되살아난 사람의 화면 · 「만월까지 n초」(2026-12-27 S870)
--  사용자 "잔재 보스 지금 보라색 돌 설치되는거있잖아 데미지 입히는거 플레이어가 사망하고 다시 부활하면 안보인다는데?" ·
--         "만월까지 남은시간 표시도 갑자기 5초였다가 10초로 늘어난다는데 바인드 하면 만월도 막히는거야?"
--  ① 박힌 수정 · 곧 터질 자리 · 날아가는 물결 = 모든 보스 ② 기믹의 지금 모습(sim/gimNow.luau) ③ 만월 초가 거꾸로 늘지 않는다 · 묶여도 흐른다
local g = SCREEN_GAME({ seed = 333, who = "riven", levels = { riven = 195 } })
local rig, state, World, Weekly = g.rig, g.state, g.World, g.Weekly
local ME = rig.player
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
rig.run(3)
World.jump(ME, "town")
rig.run(4)
local function s()
	return World.session(ME)
end
local function enter(id: string, part: string)
	s().hero.level = 195
	World.enterWeekly({ s() }, Weekly.boss(id), "normal", true)
	rig.run(5)
	local room = World.room(s().scene)
	s().hero.god = true
	rig.run(3)
	for _, m in room.bosses do
		if m[part] and not m.away then
			return m, room
		end
	end
	return nil, room
end
local function idx(m, id: string): number
	for i, p in m.def.story.patterns do
		if p.id == id then
			return i
		end
	end
	return 0
end
-- 쓰러졌다가 그 방에서 다시 일어난다 · keep = 기다리는 동안 붙들어 둘 것
local function dieAndRise(keep)
	s().hero.god = nil
	s().hero.invuln = 0
	Hero.hurt(s().hero, 1e12, true)
	expect(not s().hero.alive, "쓰러졌다")
	rig.run(0.3)
	keep()
	rig.run(3.2)
	keep()
	rig.from(ME, "Return")
	rig.run(1.5)
	s().hero.god = true
	expect(s().hero.alive and string.find(s().scene, "#w", 1, true) ~= nil, "그 방에서 다시 일어났다")
end
local function leave()
	s().hero.god = nil
	World.jump(ME, "town")
	rig.run(3)
end
local function near(a, b, tol, label)
	expect(math.abs(a - b) <= tol, label .. " " .. tostring(a))
end
local function crystals()
	local n, low = 0, 0
	for _, sp in state.boss.effects.sprites do
		if sp.hold then
			n += 1
			if sp.t < sp.hold[1] / sp.fps then
				low += 1
			end
		end
	end
	return n, low
end

-- ---- ① 검은 심장의 잔재: 박힌 수정 ----
do
	local m, room = enter("firstdragon", "seal")
	m.seal.moonT, m.seal.pulseT = 80, 80
	local me = s().hero
	m.state, m.rest = "idle", 0
	room:bossBegin(m, idx(m, "rain"), nil, me)
	rig.run(2.2)
	m.rest = 99
	expect(#room.stays >= 7, "수정이 박혔다 " .. #room.stays)
	expect((crystals()) >= 7, "(쓰러지기 전에는 화면에도 보인다)")
	dieAndRise(function()
		m.state, m.rest = "idle", 99
		for _, st in room.stays do
			st.t = 60
		end
	end)
	local n, low = crystals()
	eq(n, #room.stays, "되살아난 화면에도 서버에 박혀 있는 수정이 모두 보인다")
	eq(low, 0, "떨어지는 장면부터가 아니라 박힌 모습으로")
	for _, sp in state.boss.effects.sprites do
		if sp.hold then
			local near = math.huge
			for _, st in room.stays do
				near = math.min(near, math.abs(st.x - sp.x))
			end
			expect(near < 0.6, "그 자리에 " .. near)
			break
		end
	end
	-- 사라지는 것도 서버와 같이(남은 초)
	for _, st in room.stays do
		st.t = 0.05
	end
	rig.run(0.3)
	-- 되살아난 뒤 새로 쓰는 수정 비도 보인다
	for i = #state.boss.effects.sprites, 1, -1 do
		state.boss.effects.sprites[i].t = 1e6
	end
	rig.run(0.2)
	room.stays = {}
	m.state, m.rest = "idle", 0
	room:bossBegin(m, idx(m, "rain"), nil, me)
	rig.run(2.2)
	m.rest = 99
	eq((crystals()), #room.stays, "되살아난 뒤의 수정 비도 모두 보인다")

	-- 곧 터질 자리(예고 중에 되살아났다): 장판이 이어지고 그 때에 박힌다
	room.stays, room.blasts = {}, {}
	rig.run(7)
	m.state, m.rest = "idle", 0
	dieAndRise(function()
		m.state, m.rest = "idle", 99
		room.stays, room.blasts = {}, {}
		if s().hero.alive == false then
			room:bossBegin(m, idx(m, "rain"), nil, s().hero)
			for _, b in room.blasts do
				b.t = 6
			end
			m.t = -4
		end
	end)
	local own = 0
	for _, sp in state.boss.spots do
		if sp.live then
			own += 1
		end
	end
	expect(#room.blasts >= 7 and own == #room.blasts, "떨어질 자리의 장판이 이어진다 " .. own .. "/" .. #room.blasts)

	-- 검은 맥박: 남은 초 · 빛기둥
	room.stays, room.blasts = {}, {}
	m.state, m.rest = "idle", 0.1
	m.seal.moonT, m.seal.pulseT = 70, 0
	rig.run(1)
	expect(m.seal.pulse ~= nil, "검은 맥박이 뛴다")
	local other = { id = 999, alive = true, hp = 1, maxHp = 1, x = 0, y = 0 }
	local P = m.def.story.gimmick.pulse
	dieAndRise(function()
		if m.seal.pulse then
			m.seal.pulse.veins[other.id] = other -- (함께 싸우는 사람 하나가 아직 핏줄에 묶여 있다)
		else
			m.seal.pulse = { age = 4, beat = 99, veins = { [other.id] = other }, beams = { { x = 300, lit = 60, till = 70 } }, nextBeam = 99, made = 9, freed = 0, released = true }
		end
	end)
	leave()
end

-- ---- ② 만월까지 n초 ----
do
	local m, room = enter("firstdragon", "seal")
	local function shown(): number?
		local t = state.boss.note and string.match(state.boss.note, "^만월까지 (%d+)초")
		return tonumber(t)
	end
	-- 묶여도 만월은 흐르고 온다
	m.state, m.rest, m.seal.pulseT = "idle", 99, 500
	m.seal.moonT, m.seal.told = 8, false
	m.bind = 12
	rig.run(3)
	near(m.seal.moonT, 5, 0.2, "묶인 3초 동안 만월 시계도 3초 흐른다")
	rig.run(5.5)
	expect(m.bind > 0 and m.seal.moon ~= nil, "묶인 채로도 만월을 부른다")
	rig.run(6)
	m.bind = 0
	-- 검은 맥박 → 핏줄을 끊음 → 심장이 멎음: 그동안 서버의 만월 시계는 멈춘다 → 화면의 초가 거꾸로 늘지 않는다
	for round = 1, 3 do
		m.state, m.rest = "idle", 0.1
		m.seal.moonT, m.seal.told, m.seal.pulseT = 28 + round * 3.3, false, 1
		rig.run(0.5) -- (손으로 바꾼 초가 화면에 닿게)
		local last, worst, stopped, seen = nil, 0, 0, 0
		for _ = 1, 1100 do
			rig.run(0.05)
			m.rest = 99
			local p = m.seal.pulse
			if p and p.age > 5 then
				for id in p.veins do
					p.veins[id] = nil
				end
				p.freed = 1
			end
			if m.seal.choke then
				stopped += 0.05
			end
			local n = shown()
			if n then
				seen += 1
				if last and n > last then
					worst = math.max(worst, n - last)
				end
				last = n
				if math.abs(n - math.ceil(m.seal.moonT)) > 1 then
					expect(false, ("화면 %d초 · 서버 %.1f초"):format(n, m.seal.moonT))
					break
				end
			end
			if m.seal.moon then
				break
			end
		end
		expect(stopped > 4 and seen > 100, "심장이 멎었다 " .. stopped .. " · 초를 보았다 " .. seen)
		eq(worst, 0, "「만월까지 n초」가 거꾸로 늘지 않는다")
		rig.run(6)
	end
	leave()
end
eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
g.close()
