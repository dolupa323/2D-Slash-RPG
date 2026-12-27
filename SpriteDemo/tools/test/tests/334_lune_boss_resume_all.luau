-- 모든 주간 보스: 쓰러졌다가 그 방에서 일어나면, 보스가 놓아둔 것과 도는 중인 기믹이 화면에 이어진다(2026-12-27 S870 — 사용자 "지금 보스 다 이런식인거아니야?")
--  ① 보스마다 · 「자리」나 「물결」이 있는 패턴마다: 쓰러져 있는 동안 그 패턴을 쓴다 → 일어난 화면의 자리 · 박힌 것 · 물결의 수 = 서버의 수
--  ② 기믹마다의 지금 모습: 화면을 잊게 한 뒤(되살아날 때와 같다) 서버가 다시 보낸 것으로 되살아나나
local g = SCREEN_GAME({ seed = 334, who = "riven", levels = { riven = 195 } })
local rig, state, World, Weekly = g.rig, g.state, g.World, g.Weekly
local ME = rig.player
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
rig.run(3)
World.jump(ME, "town")
rig.run(4)
local function s()
	return World.session(ME)
end
local function boss(room)
	for _, m in room.bosses do
		if not m.away and m.state ~= "gone" and m.state ~= "dead" then
			return m
		end
	end
	return nil
end
local function calm(room)
	for _, m in room.bosses do
		if m.state ~= "gone" and m.state ~= "dead" and m.state ~= "spawn" then
			m.state, m.rest, m.pat, m.chain = "idle", 99, 0, nil
		end
	end
end
local kinds, tried, only = 0, 0, {}
for _, b in Weekly.DATA.bosses do
	local id = b.id
	s().hero.level = 195
	World.enterWeekly({ s() }, b, "normal", true)
	rig.run(7)
	local room = World.room(s().scene)
	local m = boss(room)
	expect(m ~= nil, id .. ": 보스가 섰다")
	if not m then
		continue
	end
	kinds += 1
	local list = {}
	for i, p in m.def.story.patterns do
		if (p.spots and p.spots.aim ~= "perch") or p.wave then
			if not p.ph or p.ph == m.ph then
				table.insert(list, i)
			end
		end
	end
	for _, i in list do
		local p = m.def.story.patterns[i]
		if #list > 4 and i % 2 == 0 and not (p.spots and p.spots.stay) then
			continue -- (많은 보스는 하나 걸러)
		end
		tried += 1
		room.blasts, room.stays, room.waves = {}, {}, {}
		calm(room)
		s().hero.god = nil
		s().hero.invuln = 0
		Hero.hurt(s().hero, 1e12, true)
		rig.run(3.4)
		calm(room)
		room.blasts, room.stays, room.waves = {}, {}, {}
		m = boss(room)
		s().hero.alive = true -- (사람마다의 자리는 살아 있는 사람을 겨눈다 — 함께 싸우는 사람이 있는 셈)
		room:bossBegin(m, i, nil, s().hero)
		s().hero.alive = false
		if p.wave and not p.spots then
			m.state, m.rest = "idle", 99
			for _, w in { -1, 1 } do
				table.insert(room.waves, { mob = m, x = m.x + w * 60, y = m.y, dir = w, wait = 0, left = p.wave.range * 0.9, def = { speed = 1, range = p.wave.range, w = 0, up = 0 }, mul = 0, hit = {}, pat = p.id })
			end
		end
		for _, bl in room.blasts do
			bl.t = 5
		end
		m.t = -4
		rig.from(ME, "Return")
		rig.run(1.2)
		s().hero.god = true
		if not (s().hero.alive and string.find(s().scene, "#w", 1, true)) then
			expect(false, id .. " " .. p.id .. ": 그 방에서 일어나지 못했다 " .. tostring(s().scene))
			break
		end
		local live = 0
		for _, sp in state.boss.spots do
			if sp.live then
				live += 1
			end
		end
		eq(live, #room.blasts, id .. " 「" .. p.name .. "」: 곧 터질 자리가 이어진다")
		if p.spots then
			expect(#room.blasts > 0, id .. " 「" .. p.name .. "」: (서버에 자리가 있다)")
		end
		if p.wave and not p.spots then
			local waves = 0
			for _, sp in state.boss.effects.sprites do
				if sp.clip == p.wave.fx then
					waves += 1
				end
			end
			if p.wave.fx then
				expect(waves >= 2, id .. " 「" .. p.name .. "」: 날아가는 물결이 이어진다 " .. waves)
			end
		end
		room.blasts, room.waves = {}, {}
		calm(room)
		rig.run(0.6)
	end
	-- ② 기믹의 지금 모습
	calm(room)
	s().hero.god = true
	m = boss(room)
	local me = state.myId
	local G = m.def.story.gimmick
	local function again()
		for _, k in { "lava", "twin", "clockView", "heads", "frost", "sand", "root", "wing", "whale", "cartView", "seal", "thief" } do
			state[k] = nil -- (방을 새로 그린 것과 같다)
		end
		World.sendGim(s())
		rig.run(0.1)
	end
	if m.lava then
		m.lava.ventT = 0
		rig.run(0.3)
		expect(m.lava.vents ~= nil, "용암 거인: 대분화가 시작됐다")
		again()
		expect(state.lava and state.lava.vents and #state.lava.vents.list == #m.lava.vents.adds and math.abs(state.lava.vents.t - (clock.now - state.lava.vents.at) - m.lava.vents.t) < 0.4, "용암 거인: 「대분화까지」와 혹이 이어진다")
		m.lava.vents.t = 60
		m.lava.flood = 4
		again()
		expect(state.lava.floodTill > clock.now + 2, "용암 거인: 끓는 바닥이 이어진다")
		m.lava.flood = 0
		table.insert(only, "lava")
	elseif m.gim then
		table.insert(room.embers, { id = 777, x = m.x, y = m.y, t = 20 })
		again()
		expect(state.thief and state.thief.embers[777] ~= nil and state.thief.jars == m.gim.jars, "도둑 두목: 바닥의 불씨 · 남은 단지")
		m.gim.smoke = { t = 0.5, hits = 0, home = m.x, goal = m.x }
		again()
		expect(state.thief.smoke ~= nil and state.thief.hide, "도둑 두목: 연막 속 진짜의 불티")
		m.gim.smoke = nil
		table.insert(only, "thief")
	elseif m.twin then
		local a, c = room.bosses[1], room.bosses[2]
		room.clash.st, room.clash.t = "tell", 2
		a.clashing, c.clashing = true, true
		again()
		expect(state.twin and state.twin.clash ~= nil, "쌍둥이: 맞부딪히는 물막이의 자리")
		room.clash.st, room.clash.t = "wait", 60
		a.clashing, c.clashing = nil, nil
		c.hp, c.state, c.t = 0, "dead", -1e3
		a.alone, a.aloneOf, c.lock, c.locked = 12, c, 1, false
		again()
		expect(state.twin.alone == a.id and math.abs(state.twin.till - clock.now - a.alone) < 0.4 and state.twin.lock and state.twin.lock.p > 0, "쌍둥이: 홀로 남은 쪽의 시계 · 잠그는 몫")
		a.alone, a.aloneOf, a.solo, c.locked = nil, nil, true, true
		again()
		expect(state.twin.locked == c.id, "쌍둥이: 잠긴 수문장")
		table.insert(only, "twin")
	elseif m.sand then
		m.sand.mark = { id = me, t = 3 }
		again()
		expect(state.sand and state.sand.mark and state.sand.mark.hero == me and state.sand.mark.till - clock.now < 3.1, "검은 꼬리: 검은 모래 표식")
		table.insert(only, "sand")
	elseif m.root then
		m.root.brand = { id = me, t = 3 }
		again()
		expect(state.root and state.root.brand and state.root.brand.hero == me, "검은 뿔: 붉은 낙인")
		table.insert(only, "root")
	elseif m.seal then
		m.seal.moonT, m.seal.pulseT = 60, 0
		m.state, m.rest = "idle", 99
		rig.run(4)
		local p = m.seal.pulse
		expect(p ~= nil and #p.beams > 0, "잔재: 검은 맥박과 달빛 줄기")
		again()
		expect(state.seal.pulse ~= nil and state.seal.pulse.who[me] and #state.seal.beams >= 1, "잔재: 핏줄 · 달빛 줄기가 이어진다")
		local near = math.abs(state.seal.pulse.till - clock.now - (G.pulse.time - p.age))
		expect(near < 0.4, "잔재: 맥박의 남은 초 " .. near)
		m.seal.pulse = nil
		m.seal.choke = 5
		again()
		expect(state.seal.chokeTill > clock.now + 4, "잔재: 멎은 심장의 남은 초")
		expect(math.abs(state.seal.nextMoon - clock.now - m.seal.moonT - m.seal.choke) < 0.4, "잔재: 만월까지의 초(멈춘 만큼 미룬다)")
		m.seal.choke, m.seal.pulseT = nil, 99
		m.seal.moon = 2.5
		again()
		expect(state.seal.safe ~= nil and state.seal.moonAt + state.seal.moonT - clock.now > 1.8 and state.seal.moonAt + state.seal.moonT - clock.now < 2.6, "잔재: 만월의 그림자와 남은 초")
		table.insert(only, "seal")
	else
		again()
	end
	s().hero.god = nil
	World.jump(ME, "town")
	rig.run(3)
end
expect(kinds >= 14 and tried >= 25, "보스 " .. kinds .. "종 · 패턴 " .. tried)
eq(#only, 6, "기믹 여섯을 봤다 " .. table.concat(only, " "))
eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
print(("[334] 보스 %d종 · 패턴 %d개"):format(kinds, tried))
g.close()
