-- 「달의 계승자」 — 살라맨더의 잇기(캔슬)를 서버의 흐름 그대로(2026-12-02 제보 「지금 살라 매우 심각한 버그!!」:
--  "살라 불덩이 한발만 쏘고 해일로 캔슬하면 게이지 안차용 · 스킬을 끝가지 안쏘고 캔슬하면 게이지가 안차서 캔슬이 오히려 딜로스가 되어버림").
--  까닭: 1차 기술(불덩이 던지기 — 세 번 던진다)은 서버가 세 구간을 한꺼번에 예약하고 「모든 구간의 마지막 타」(셋째 불덩이) 뒤에야 잇기를 받았다.
--   화면(boot.luau chainCut)은 「지금 구간」의 타(첫 불덩이)가 나가면 잇는다 → 첫 불덩이 뒤에 누른 화염 해일은 화면에만 나가고 서버가 버렸다(피해 · 연환 없음).
--  지금: 서버도 지금 구간으로 본다(world.luau World.cutReady) · 이어 받으면 화면이 그리지 않는 뒤 구간(둘째 · 셋째 불덩이)의 타를 버린다(World.cutRest).
local TICK = 1 / 30
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")

local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function() end,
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
	lock = function() return true end, unlock = function() end,
	loadAccount = function(id) return disk[id] end, saveAccount = function(id, data) disk[id] = data; return true end, loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end, claimName = function(key, id) names[key] = id; return true end, freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end, marketRead = function() return true, nil end, marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function step(n: number)
	for _ = 1, n do
		World.tick(TICK)
	end
end
local p = { UserId = 23101, Name = "c23101", DisplayName = "c", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
handlers.Ready(p)
local made = handlers.Chars(p, "create", "c23101", "salamander")
handlers.Chars(p, "enter", made.id)
World.wake(p)
local s = World.session(p)
Hero.setLevel(s.hero, 150, Hero.jobAt(150))
Hero.autoSkill(s.hero)
World.jump(p, "hunt")
s.trust, s.stale = true, nil
step(45)
local room = World.room(s.scene)
local target = nil
for _, m in room.mobs do
	if not m.away and not m.def.boss and not m.afk then
		target = m
		break
	end
end
expect(target ~= nil and (s.hero.skills.sl_meteor or 0) > 0 and (s.hero.skills.sl_tide or 0) > 0 and Kit.level(s.hero, "core") > 0, "사냥터의 졸개 · 불덩이 던지기 · 화염 해일 · 연환을 배웠다")
for _, m in room.mobs do
	if m ~= target then
		m.x = 99999 -- (다른 졸개는 멀리)
	end
end
local function hold()
	target.state, target.t, target.hp, target.maxHp = "idle", 0, 1e12, 1e12
	target.x, target.y = s.hero.x + 36, s.hero.y
end
hold()
handlers.Move(p, s.hero.x, s.hero.y, 1)
step(6)
-- 불덩이 한 발(첫 구간의 타가 나갈 때까지) → 해일로 잇는다 → 해일의 타가 나가면 → 불덩이 → 해일
local steps = {}
for round = 1, 2 do
	hold()
	handlers.Skill(p, "sl_meteor", 1, s.hero.x, s.hero.y, 1)
	local sk = s.skill
	expect(sk ~= nil and sk.id == "sl_meteor" and sk.parts and sk.parts[1] and sk.parts[1].cutAt ~= nil, round .. "판: 불덩이의 구간마다 이을 수 있는 때를 적는다(parts · 던지는 장)")
	local firstOut = sk.parts[1].cutAt -- (첫 불덩이를 던진 장 — 화면이 해일로 잇게 해 주는 때)
	expect(sk.out > firstOut + 0.1, ("불덩이의 마지막 타(%.2f초)는 첫 불덩이를 던진 때(%.2f초)보다 늦다"):format(sk.out - World.now, firstOut - World.now))
	local guard = 0
	while World.now < firstOut + 0.02 and guard < 60 do
		step(1)
		guard += 1
	end
	hold()
	handlers.Skill(p, "sl_tide", 1, s.hero.x, s.hero.y, 1)
	expect(room.caster:busy(s.hero), round .. "판: 첫 불덩이 뒤에 누른 화염 해일을 서버가 받는다(그 전: 셋째 불덩이까지 버렸다)")
	-- 버린 뒤 구간: 둘째 · 셋째 불덩이는 더 나가지 않는다(화면이 그리지 않는다)
	local before = target.hp
	guard = 0
	while not room.caster:canCut(s.hero, "sl_meteor") and guard < 120 do
		step(1)
		guard += 1
	end
	expect(guard < 120, round .. "판: 화염 해일의 타가 나가 불덩이로 이을 수 있다")
	table.insert(steps, Kit.chainSteps(s.hero))
	expect(target.hp < before, round .. "판: 화염 해일이 피해를 넣는다")
end
step(15) -- (해일의 파도 · 불덩이는 날아가 닿는 때에 친다 — 이을 수 있는 때보다 늦다)
eq(Kit.chainSteps(s.hero), 4, ("불덩이 한 발 · 해일을 두 번 번갈아 이으면 연환 4단(그 전: 1에 머물렀다 — 해일을 서버가 버렸다 · 이을 때마다 읽은 단 %s)"):format(table.concat(steps, ",")))

-- 이어 받은 불덩이의 뒤 구간은 버린다: 끝까지 쓰면 세 번 · 첫 불덩이 뒤에 이으면 한 번
do
	local function meteorHits(cutAfterFirst: boolean): number
		World.removePlayer(p)
		handlers.Ready(p)
		handlers.Chars(p, "enter", made.id)
		World.wake(p)
		s = World.session(p)
		World.jump(p, "hunt")
		s.trust, s.stale = true, nil
		step(45)
		room = World.room(s.scene)
		target = nil
		for _, m in room.mobs do
			if not m.away and not m.def.boss and not m.afk then
				target = m
				break
			end
		end
		for _, m in room.mobs do
			if m ~= target then
				m.x = 99999
			end
		end
		hold()
		s.hero.kit.heat, s.hero.kit.chainLast = 0, nil
		local n = 0
		local was = room.strike
		room.strike = function(self, hero, mob, dmg, ...)
			if mob == target and self.noteSkill == "sl_meteor" then
				n += 1
			end
			return was(self, hero, mob, dmg, ...)
		end
		handlers.Skill(p, "sl_meteor", 1, s.hero.x, s.hero.y, 1)
		if cutAfterFirst then
			local firstOut = s.skill.parts[1].cutAt
			while World.now < firstOut + 0.02 do
				step(1)
			end
			hold()
			handlers.Skill(p, "sl_tide", 1, s.hero.x, s.hero.y, 1)
		end
		step(60)
		room.strike = was
		return n
	end
	eq(meteorHits(false), 3, "불덩이를 끝까지 쓰면 세 번 맞는다")
	eq(meteorHits(true), 1, "첫 불덩이 뒤에 해일로 이으면 불덩이는 한 번만 맞는다(화면이 그린 만큼)")
end

-- 맵을 옮기면 캐릭터에 적힌 방의 시각(Hero.CLOCK_PASS)이 새 방의 시계로 「한 번」 옮겨진다(2026-12-02 점검):
--  화상(burnAt)이 목록에 없어 방을 옮기면 화상이 멈췄고, 그날 낮의 첫 고침(Room:step이 한 번 더 옮김)은 world.luau의 place와 겹쳐 두 번 옮겼다(재점화의 다시 쓰기가 맵 이동으로 풀렸다)
do
	local Hero2 = req("ReplicatedStorage/shared/lune/sim/hero")
	World.removePlayer(p)
	handlers.Ready(p)
	handlers.Chars(p, "enter", made.id)
	World.wake(p)
	s = World.session(p)
	World.jump(p, "hunt")
	s.trust, s.stale = true, nil
	step(10)
	local old = World.room(s.scene)
	old.time = 1000 -- (오래 돈 사냥터)
	for _, k in Hero2.CLOCK_PASS do
		s.hero.pass[k] = old.time + 5
	end
	expect(table.find(Hero2.CLOCK_PASS, "burnAt") ~= nil, "화상의 다음 타(burnAt)가 옮기는 목록에 있다")
	World.jump(p, "r1a1")
	local fresh = World.room(s.scene)
	expect(fresh ~= old, "다른 방으로 옮겼다")
	local bad = {}
	for _, k in Hero2.CLOCK_PASS do
		local left = s.hero.pass[k] - fresh.time
		if math.abs(left - 5) > 0.05 then
			table.insert(bad, ("%s %.1f"):format(k, left))
		end
	end
	eq(table.concat(bad, " · "), "", "맵을 옮겨도 남은 때가 그대로다(5초 — 두 번 옮기거나 빠진 것이 없다)")
	step(3)
	bad = {}
	for _, k in Hero2.CLOCK_PASS do
		local left = s.hero.pass[k] - fresh.time
		if left > 5.01 or left < 4.5 then
			table.insert(bad, ("%s %.2f"):format(k, left))
		end
	end
	eq(table.concat(bad, " · "), "", "새 방에서 몇 걸음 돌아도 한 번 더 옮기지 않는다")
end

-- 연타형 구간의 잇기(2026-12-04 사용자 "지금 살라 난타가 1타에서 캔슬이 안되는데? 지금 살라 연타형식 스킬들이나 몇몇 스킬들이 계속 캔슬에서 문제가 생겨"):
--  그 전: 잇기는 그 구간의 「모든」 타가 나간 뒤(Caster.hitsOut) — 난타는 누르는 구간의 가장 짧은 시간 0.4초 · 불주먹 연타는 둘째 주먹(0.55초) 뒤에야 이어졌다.
--  이제(Caster.cutOpen): 난타 = 첫 발톱(0.16초) 뒤 · 불주먹 연타 = 첫 주먹(6째 장 0.27초) 뒤. 그때 끊으면 그 구간의 남은 타는 나가지 않는다(화면 · 서버 모두).
--  DPS 시험(104 · 131)이 쓰는 hitsOut은 그대로다(타를 다 친 뒤에 잇는 것 — 가장 센 쓰는 법)
do
	local Kitset = req("ReplicatedStorage/shared/lune/kitset")
	local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
	local punch, barrage = Kitset.skill("sl_punch").segs[1], Kitset.skill("sl_barrage").segs[1]
	eq(Caster.cutOpen(punch, 1, 0.2), false, "불주먹 연타: 첫 주먹 전에는 잇지 못한다")
	eq(Caster.cutOpen(punch, 1, 0.3), true, "불주먹 연타: 첫 주먹(0.27초) 뒤에 잇는다")
	eq(Caster.hitsOut(punch, 1, 0.3), false, "(DPS 시험의 셈 hitsOut은 그대로 — 둘째 주먹 전)")
	eq(Caster.cutOpen(barrage, 1, 0.15), false, "난타: 첫 발톱 전에는 잇지 못한다")
	eq(Caster.cutOpen(barrage, 1, 0.17), true, "난타: 첫 발톱(0.16초) 뒤에 잇는다(그 전: 0.4초)")
	eq(Caster.hitsOut(barrage, 1, 0.17), false, "(hitsOut은 그대로 — 가장 짧게 누르는 0.4초)")
	eq(Caster.cutOpen(Kitset.skill("sl_slam").segs[1], 1, 0.05), false, "화염 강타: 불을 모으는 장(5째)은 타가 아니다 — 내리치기(11째) 전에는 잇지 못한다(그대로)")

	local function fresh()
		World.removePlayer(p)
		handlers.Ready(p)
		handlers.Chars(p, "enter", made.id)
		World.wake(p)
		s = World.session(p)
		World.jump(p, "hunt")
		s.trust, s.stale = true, nil
		step(45)
		room = World.room(s.scene)
		target = nil
		for _, m in room.mobs do
			if not m.away and not m.def.boss and not m.afk then
				target = m
				break
			end
		end
		for _, m in room.mobs do
			if m ~= target then
				m.x = 99999
			end
		end
		hold()
		s.hero.kit.heat, s.hero.kit.chainLast = 0, nil
	end
	local function counting(id: string)
		local n = { v = 0 }
		local was = room.strike
		room.strike = function(self, hero, mob, dmg, ...)
			if mob == target and self.noteSkill == id then
				n.v += 1
			end
			return was(self, hero, mob, dmg, ...)
		end
		return n, function()
			room.strike = was
		end
	end
	-- 불주먹 연타(1차 — 서버가 타를 예약한다): 끝까지 = 두 번 · 첫 주먹 뒤에 해일로 이으면 한 번(둘째 주먹을 World.cutRest가 버린다)
	local function punchHits(cut: boolean): (number, boolean)
		fresh()
		local n, undo = counting("sl_punch")
		handlers.Skill(p, "sl_punch", 1, s.hero.x, s.hero.y, 1)
		local took = false
		if cut then
			local at = s.skill.parts[1].cutAt
			while World.now < at + 0.02 do
				step(1)
			end
			hold()
			handlers.Skill(p, "sl_tide", 1, s.hero.x, s.hero.y, 1)
			took = room.caster:busy(s.hero)
		end
		step(40)
		undo()
		return n.v, took
	end
	eq((punchHits(false)), 2, "불주먹 연타를 끝까지 쓰면 두 번 맞는다")
	local one, took = punchHits(true)
	expect(took, "첫 주먹 뒤에 누른 화염 해일을 서버가 받는다(그 전: 둘째 주먹 뒤에야)")
	eq(one, 1, "첫 주먹 뒤에 이으면 불주먹은 한 번만 맞는다(화면이 그린 만큼 — 둘째 주먹은 버린다)")
	-- 난타(3차 — 누르고 있는 구간 · 서버의 Caster): 첫 발톱 뒤에 화염 광선으로 이으면 받고, 발톱은 더 나가지 않는다
	local function barrageCut(ticks: number): (number, string?, number)
		fresh()
		local n, undo = counting("sl_barrage")
		handlers.Skill(p, "sl_barrage", 1, s.hero.x, s.hero.y, 1)
		step(ticks)
		local a = room.caster.actors[s.hero]
		local t = if a and a.skill then a.skill.t else -1
		hold()
		handlers.Skill(p, "sl_beam", 1, s.hero.x, s.hero.y, 1)
		local now = room.caster.actors[s.hero]
		local id = now and now.skill and now.skill.id
		local at = n.v
		step(30)
		undo()
		return at, id, n.v - at + (if id == "sl_beam" then 0 else 99), t
	end
	local hits, id, more, t = barrageCut(7)
	expect(t >= 0.16, ("(난타를 %.2f초 눌렀다 — 첫 발톱 뒤)"):format(t))
	eq(id, "sl_beam", "난타의 첫 발톱 뒤에 누른 화염 광선을 서버가 받는다(그 전: 0.4초 전에는 버렸다)")
	expect(hits >= 1, ("끊기 전에 발톱이 들어갔다(%d)"):format(hits))
	eq(more, 0, "끊은 뒤에는 발톱 · 마무리가 더 나가지 않는다")
	-- 서버의 시계가 화면보다 늦다(EARLY 0.15초 안): 서버에서는 아직 첫 발톱 전이어도 화면이 그린 첫 발톱은 친다(cutTrim)
	local early, id2, _, t2 = barrageCut(2)
	expect(t2 < 0.16, ("(서버의 시계 %.2f초 — 첫 발톱 전)"):format(t2))
	eq(id2, "sl_beam", "서버의 시계가 조금 늦어도(0.15초 안) 잇기를 받는다")
	eq(early, 1, "그때 화면이 그린 첫 발톱 한 번은 들어간다(빠지지도 · 더 들어가지도 않는다)")
	-- (2026-12-08 디스코드 제보 「살라 버그」: "불주먹연타로 난타 캔슬 안됨(난타로 불주먹 캔슬도 안되는듯 해용)") — 서버가 두 방향을 받는가.
	--  서버는 그때도 두 방향을 받았다 — 막힌 곳은 화면이었다(client/lune/boot.luau trySkill: 2~4차 기술을 쓰는 중에 누른 1차 기술의 키를 기억해 두지 않아,
	--  난타를 누르고 0.07초 뒤 누른 불주먹 연타가 버려졌다 — 영상 2.80 · 2.87초). 화면은 시험이 돌리지 못해 여기서는 서버 쪽만 본다
	do
		fresh()
		handlers.Skill(p, "sl_punch", 1, s.hero.x, s.hero.y, 1)
		local at = s.skill.parts[1].cutAt
		while World.now < at + 0.02 do
			step(1)
		end
		hold()
		handlers.Skill(p, "sl_barrage", 1, s.hero.x, s.hero.y, 1)
		local a = room.caster.actors[s.hero]
		eq(a and a.skill and a.skill.id, "sl_barrage", "불주먹 연타의 첫 주먹 뒤에 누른 난타를 서버가 받는다")
		step(40)
	end
	do
		fresh()
		handlers.Skill(p, "sl_barrage", 1, s.hero.x, s.hero.y, 1)
		step(7)
		hold()
		handlers.Skill(p, "sl_punch", 1, s.hero.x, s.hero.y, 1)
		eq(s.skill and s.skill.id, "sl_punch", "난타의 첫 발톱 뒤에 누른 불주먹 연타를 서버가 받는다")
		eq(room.caster:busy(s.hero), false, "... 그때 난타는 닫힌다")
		step(40)
	end
end
World.removePlayer(p)
