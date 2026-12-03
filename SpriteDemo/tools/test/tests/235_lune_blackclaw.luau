-- 「달의 계승자」 — 얼어붙은 검은 발톱: 8지역 얼음 산맥의 보스(잔재와 같은 급 · 2026-12-03 · 닫아 둔다 = 관리자만)
--  사용자: "추가지역, 보스,스토리 개발해 … 잔재랑 동급 보스 추가"
--  보는 것: ① 자료(문 = 얼음 금고 앞 · 메인의 「금고 살피기」 자리와 떨어짐 · 방 · 보스 퀘스트 = 억새의 「얼어붙은 산맥」(메인 끝 뒤) · 관리자만 · 동작 · 보상 · 칭호 · 주화)
--   ② 꺼져 가는 화톳불: 추위가 쌓이고 · 켜진 화톳불 곁에서 녹고 · 다섯 칸이면 얼어붙어 최대 체력의 60% · 켜진 쪽이 바뀐다
--   ③ 얼음 감옥: 갇히면 iced · 동료가 곁에 1.5초 서면 풀린다 · 못 풀면 깨지며 80% · 혼자면 가두지 않는다 · 시간이 지나면 저절로 풀린다(방을 떠나도 묶이지 않는다)
--   ④ 얼어붙음: 서리 숨에 맞으면 걸린다 · 용사의 의지(Buffs.cleanse)로 풀리고 화면에 「풀림」 · 시간이 지나면 풀린다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ITEMS = req("ReplicatedStorage/shared/lune/data/items.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Frost = req("ReplicatedStorage/shared/lune/sim/frostgim")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local DT = 1 / 20

-- ---- ① 자료 ----
local b = Weekly.boss("blackclaw")
expect(b ~= nil and b.room == "r8fd" and b.quest == "wq12" and b.door.scene == "r8d4" and b.boxRoom == "wkbox_claw", "검은 발톱: 방 얼음 금고 · 보스 퀘스트 · 문은 얼음 금고 앞 · 보상의 방")
expect(b ~= nil and not b.dev, "공개된 보스(2026-12-03 S606 사용자 \"8,9지역, 보스도 바로 공개여\" — 그 전: release false · 관리자만)")
expect(b ~= nil and b.normal.need == 170 and b.hard.need == 175, "노말 Lv.170 · 하드 Lv.175")
-- 윤슬 조각(2026-12-03 S612 사용자 "175보스는 보상을 윤슬조각을 좀 더주자"): 확률은 다른 보스와 같고 수만 노말 2~6 · 하드 3~7(다른 보스는 1~5 그대로)
do
	local function rollOf(bb, mode)
		for _, g in (bb and bb.pay and bb.pay[mode] and bb.pay[mode].goods) or {} do
			if g.id == "yunseul" then
				return g.roll
			end
		end
		return nil
	end
	local function avg(roll)
		local rng, sum = Random.new(1203), 0
		for _ = 1, 20000 do
			sum += Weekly.rollCount(roll, rng)
		end
		return sum / 20000
	end
	for _, row in { { "normal", 2, 6, 3.2 }, { "hard", 3, 7, 4.2 } } do
		local r = rollOf(b, row[1])
		local w = 0
		for _, e in r or {} do
			w += e[2]
		end
		expect(r ~= nil and r[1][1] == row[2] and r[#r][1] == row[3] and w == 100, ("윤슬 조각 %s: %d~%d개(확률의 합 100) — %s"):format(row[1], row[2], row[3], tostring(r and (r[1][1] .. "~" .. r[#r][1]))))
		if r then
			local a = avg(r)
			expect(math.abs(a - row[4]) < 0.1, ("윤슬 조각 %s: 평균 %.1f개(굴려 본 것 %.2f)"):format(row[1], row[4], a))
		end
	end
	local lava = Weekly.boss("lavagiant")
	local lr = rollOf(lava, "normal")
	expect(lr ~= nil and lr[1][1] == 1 and lr[#lr][1] == 5, "다른 보스(용암 거인)는 1~5개 그대로")
end
local fd = Weekly.boss("firstdragon")
expect(fd ~= nil and b ~= nil and b.normal.hp == fd.normal.hp and b.hard.hp == fd.hard.hp and b.normal.hit == fd.normal.hit and b.hard.hit == fd.hard.hit, "체력 · 세기 배수 = 잔재와 같다(잔재와 같은 급)")
local door
for _, p in SCENES.scenes.r8d4.portals do
	if p.weekly == "blackclaw" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq12", "얼음 금고 앞의 보스 문")
do
	local spot = nil
	for _, d in req("ReplicatedStorage/shared/lune/data/quests.generated").list do
		if d.id == "r8m10" then
			for _, st in d.steps do
				if st.type == "use" then
					spot = st
				end
			end
		end
	end
	expect(spot ~= nil and door ~= nil and math.abs(spot.x - door.x) >= 48, ("보스 문과 메인 「금고 살피기」 자리는 3칸 넘게 떨어져 있다(↑가 가장 가까운 것을 잡는다) — %s · %s"):format(tostring(spot and spot.x), tostring(door and door.x)))
end
local def = COMBAT.mobs.blackclaw
local G = def.story.gimmick
expect(G ~= nil and G.mod == "frost" and #G.cold.fires == 2 and G.prison.min == 2, "기믹: 화톳불 둘 · 얼음 감옥(둘부터)")
expect(def.speed == 0, "걷지 않고 돌아보기만 한다")
local scene = SCENES.scenes.r8fd
for _, fx in G.cold.fires do
	expect(fx > 32 and fx < scene.w * 16 - 32, "화톳불은 방 안 — " .. fx)
end
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "swipe", "breath", "cast", "slam", "roar", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
for _, p in def.story.patterns do
	if p.clip then
		expect(char and char.clips[p.clip] ~= nil, ("패턴 %s의 동작 %s"):format(p.id, p.clip))
	end
end
local chill = 0
for _, p in def.story.patterns do
	if (p.chill or 0) > 0 then
		chill += 1
	end
end
expect(chill >= 1, "얼어붙음을 거는 패턴(서리 숨)이 있다")
local q = Quests.def("wq12")
expect(q ~= nil and q.after == "r8m1" and q.giver == "snowelder" and q.lv == 170 and q.playable == true, "보스 퀘스트: 촌장 백운의 「얼어붙은 산맥」 — 산맥에 닿은 뒤(r8m1) Lv.170부터 = 노말 입장 레벨(2026-12-03 S609 — 그 전: 억새 · 메인 끝 r8m10 Lv.180 뒤라 실제 입장이 Lv.180)")
-- 실제 입장 레벨 = 표의 입장 레벨(2026-12-03 S609 사용자 "보스퀘스트를 따로빼서 입장컷을 맞춰야지"): 첫 메인(r8m1)만 끝낸 책으로 Lv.170에 보스 퀘스트를 받고 노말에 들어간다 · Lv.169은 못 받는다 · 하드는 Lv.175부터
do
	local book = { r8m1 = { done = true, c = {} } }
	eq(Quests.state(book, 169, "wq12"), Quests.state({}, 169, "wq12"), "Lv.169: 보스 퀘스트를 아직 받지 못한다(첫 메인을 끝냈어도)")
	expect(Quests.state(book, 169, "wq12") ~= "open", "Lv.169에는 「받을 수 있음」이 아니다")
	eq(Quests.state(book, 170, "wq12"), "open", "Lv.170 · 첫 메인만 끝냄: 보스 퀘스트를 받을 수 있다")
	local hero = { alive = true, level = 170, quests = { r8m1 = { done = true, c = {} }, wq12 = { done = true, c = {} } }, rift = {} }
	local bb = Weekly.boss("blackclaw")
	eq(Weekly.canEnter(hero, bb, "normal", os.time()), nil, "얼어붙은 검은 발톱: 보스 퀘스트를 끝낸 Lv.170은 노말에 들어간다")
	expect(Weekly.canEnter(hero, bb, "hard", os.time()) ~= nil, "Lv.170은 하드에 못 들어간다(하드 Lv.175)")
	hero.level = 175
	eq(Weekly.canEnter(hero, bb, "hard", os.time()), nil, "Lv.175은 하드에 들어간다")
end
local function findId(t, id: string, seen)
	if typeof(t) ~= "table" or seen[t] then
		return nil
	end
	seen[t] = true
	if t.id == id then
		return t
	end
	for _, v in t do
		local hit = findId(v, id, seen)
		if hit then
			return hit
		end
	end
	return nil
end
local medal = findId(ITEMS, "claw_medal", {})
expect(medal ~= nil and medal.slot == "medal" and medal.stage == 170, "서리 발톱 훈장(Lv.170 훈장)")

-- ---- 방 ----
local FLOOR = scene.spawn.y
local function open(seed: number, xs, hard: boolean?)
	local room = Room.new((if hard then "r8fd#wh" else "r8fd#wn") .. seed, scene, Random.new(seed))
	local heroes = {}
	for i, x in xs do
		local p = Hero.new(seed * 10 + i, "riven")
		Hero.setLevel(p, 175)
		p.x, p.y = x, FLOOR
		heroes[p.id] = p
	end
	for _ = 1, 5 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == "blackclaw" then
			boss = m
		end
	end
	return room, heroes, boss
end
local function run(room, heroes, seconds: number, events, keep, boss)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		for _, p in heroes do
			if keep and keep[p.id] then
				p.x, p.y = keep[p.id], FLOOR
			end
			p.hp = if p.alive then math.max(p.hp, 1) else p.hp
		end
		if boss then
			boss.state, boss.rest = "idle", 99 -- (패턴이 끼어들지 않게 — 기믹만 본다)
		end
		for _, e in room:step(heroes, DT) do
			if events then
				table.insert(events, e)
			end
		end
	end
end
local function find(ev, k: string, hero)
	for _, e in ev do
		if e.type == "gim" and e.k == k and (hero == nil or e.hero == hero) then
			return e
		end
	end
	return nil
end

-- ---- ② 꺼져 가는 화톳불 ----
do
	local room, heroes, m = open(1, { 448 })
	expect(m ~= nil and m.frost ~= nil, "검은 발톱이 선다(기믹의 셈이 붙었다)")
	local p
	for _, h in heroes do
		p = h
	end
	m.frost.prisonT = 999
	local ev = {}
	run(room, heroes, 0.2, ev, { [p.id] = 448 }, m)
	local fire = find(ev, "fire")
	expect(fire ~= nil and fire.lit == 1 and fire.x == G.cold.fires[1], "처음 켜진 화톳불 = 왼쪽")
	ev = {}
	run(room, heroes, G.cold.every + 0.2, ev, { [p.id] = 448 }, m)
	local cold = find(ev, "cold")
	expect(cold ~= nil and cold.n[tostring(p.id)] == 1, "불에서 먼 사람은 추위 한 칸")
	-- 켜진 화톳불 곁에 warm초 → 녹는다
	ev = {}
	run(room, heroes, G.cold.warm + 0.3, ev, { [p.id] = G.cold.fires[1] }, m)
	expect(find(ev, "warm", p.id) ~= nil and (m.frost.cold[p.id] or 0) == 0, "켜진 화톳불 곁에 2초 — 녹았다")
	-- 꺼진 쪽(오른쪽)에서는 녹지 않는다
	m.frost.cold[p.id] = 2
	ev = {}
	run(room, heroes, G.cold.warm + 0.3, ev, { [p.id] = G.cold.fires[2] }, m)
	expect(find(ev, "warm", p.id) == nil and (m.frost.cold[p.id] or 0) >= 2, "꺼진 화톳불 곁에서는 녹지 않는다")
	-- 다섯 칸이면 얼어붙는다(최대 체력의 60% — 트루 데미지)
	m.frost.cold[p.id] = G.cold.max - 1
	m.frost.coldT = 0.05
	p.hp = p.maxHp
	ev = {}
	run(room, heroes, 0.2, ev, { [p.id] = 448 }, m)
	local hurt = 0
	for _, e in ev do
		if e.type == "hurt" and e.hero == p.id then
			hurt += e.dmg
		end
	end
	expect(find(ev, "freeze", p.id) ~= nil, "다섯 칸 — 얼어붙었다")
	expect(math.abs(hurt - math.floor(p.maxHp * G.cold.dmg)) <= 2, ("얼어붙으면 최대 체력의 60%% — %d / %d"):format(hurt, p.maxHp))
	-- 켜진 쪽이 바뀐다
	m.frost.swapT = 0.05
	ev = {}
	run(room, heroes, 0.2, ev, { [p.id] = 448 }, m)
	local f2 = find(ev, "fire")
	expect(f2 ~= nil and f2.lit == 2 and f2.x == G.cold.fires[2], "켜진 화톳불이 오른쪽으로 바뀐다")
	expect(Frost.nearFire(G, 2, { x = G.cold.fires[2] + G.cold.r }) and not Frost.nearFire(G, 2, { x = G.cold.fires[2] + G.cold.r + 1 }), "화톳불 곁 = 반폭 r 안")
end

-- ---- ③ 얼음 감옥 ----
do
	-- 풀어 준다
	local room, heroes, m = open(2, { 300, 600 })
	local a, c
	for _, h in heroes do
		if h.x == 300 then
			a = h
		else
			c = h
		end
	end
	m.frost.coldT, m.frost.prisonT = 999, 0.05
	local keep = { [a.id] = 300, [c.id] = 600 }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local pr = find(ev, "prison")
	expect(pr ~= nil and pr.t == G.prison.time, "한 사람이 얼음 감옥에 갇힌다")
	local who = pr and heroes[pr.hero]
	local other = if who == a then c else a
	expect(who ~= nil and (who.iced or 0) > 0, "갇힌 사람은 iced(서버는 기술을 받지 않는다)")
	-- 곁에 서서 녹인다(need초)
	keep[other.id] = who.x + 10
	keep[who.id] = who.x
	ev = {}
	run(room, heroes, G.prison.need + 0.3, ev, keep, m)
	expect(find(ev, "free", who.id) ~= nil and (who.iced or 0) == 0, "동료가 곁에 1.5초 — 얼음이 녹았다")
	expect(find(ev, "rescue", who.id) ~= nil, "녹는 몫이 화면에 간다")
	-- 못 풀면 깨진다(80%)
	m.frost.prisonT = 0.05
	keep[a.id], keep[c.id] = 300, 700
	ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local pr2 = find(ev, "prison")
	local who2 = pr2 and heroes[pr2.hero]
	expect(who2 ~= nil, "다시 갇힌다")
	if who2 then
		who2.hp = who2.maxHp
		ev = {}
		run(room, heroes, G.prison.time + 0.3, ev, keep, m)
		local hurt = 0
		for _, e in ev do
			if e.type == "hurt" and e.hero == who2.id then
				hurt += e.dmg
			end
		end
		expect(find(ev, "shatter", who2.id) ~= nil and (who2.iced or 0) == 0, "아무도 오지 않으면 깨진다(풀린다)")
		expect(math.abs(hurt - math.floor(who2.maxHp * G.prison.dmg)) <= 2, ("깨지면 최대 체력의 80%% — %d / %d"):format(hurt, who2.maxHp))
	end
end
do
	-- 혼자면 가두지 않는다
	local room, heroes, m = open(3, { 400 })
	m.frost.coldT, m.frost.prisonT = 999, 0.05
	local ev = {}
	run(room, heroes, 1, ev, nil, m)
	expect(find(ev, "prison") == nil, "혼자면 얼음 감옥이 없다(풀어 줄 사람이 없다)")
	-- 방이 다시 걸지 않으면 저절로 풀린다(방을 떠난 사람)
	local p = Hero.new(99, "riven")
	p.iced = 3
	Hero.tick(p, 3.1)
	eq(p.iced, 0, "얼음 감옥은 방이 다시 걸지 않으면 저절로 풀린다")
end

-- ---- ④ 얼어붙음 ----
do
	local room, heroes, m = open(4, { 500 })
	local p
	for _, h in heroes do
		p = h
	end
	m.frost.coldT, m.frost.prisonT = 999, 999
	local ev = {}
	Frost.chill(room, m, p, "breath", ev)
	local ch = find(ev, "chill", p.id)
	expect(ch ~= nil and (p.frost or 0) > 0, "서리 숨에 맞으면 얼어붙음")
	expect(Buffs.ailing(p), "얼어붙음은 상태 이상이다(용사의 의지로 푼다)")
	ev = {}
	Frost.chill(room, m, p, "swipe", ev)
	expect(find(ev, "chill", p.id) == nil, "chill이 없는 패턴은 얼리지 않는다")
	Buffs.cleanse(p)
	ev = {}
	run(room, heroes, 0.1, ev, nil, m)
	expect((p.frost or 0) == 0 and find(ev, "thaw", p.id) ~= nil, "용사의 의지로 풀면 화면에도 「풀림」이 간다")
	local q2 = Hero.new(98, "riven")
	q2.frost = 3
	Hero.tick(q2, 3.1)
	eq(q2.frost, 0, "얼어붙음은 시간이 지나면 풀린다")
end

-- ---- ⑤ 서리 낙인(하드만 — 2026-12-04 S619 — 사용자 "175보스는 힐금지 패턴같은거 엄청 살벌하게 넣어라 계속 무니 끼고 패턴다맞으면서 그냥 보스가 깨지잖아") ----
do
	local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
	local B = G.brand
	expect(B ~= nil and B.hard == true and B.time > 0 and B.add > 0 and B.max >= B.time and B.drain > 0, "서리 낙인: 하드만 · 시간 · 맞으면 길어짐 · 최대 · 빼앗는 몫")
	local roomN, heroesN, mN = open(6, { 400, 500 })
	run(roomN, heroesN, 0.1, nil, nil, mN) -- (하드인지는 기믹의 첫 걸음에서 본다)
	expect(mN ~= nil and mN.frost.brandT == nil, "노말(Lv.170)에는 서리 낙인이 없다")
	local room, heroes, m = open(7, { 300, 600 }, true)
	local a, c
	for _, h in heroes do
		if h.x == 300 then a = h else c = h end
	end
	m.frost.coldT, m.frost.prisonT = 999, 999
	local keep = { [a.id] = 300, [c.id] = 600 }
	run(room, heroes, 0.1, nil, keep, m)
	expect(m ~= nil and m.frost.brandT ~= nil and m.frost.brandT <= B.first and m.frost.brandT > B.first - 1, ("하드: 싸움 %d초 뒤 첫 낙인"):format(B.first))
	m.frost.brandT = 0.05
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local tell = find(ev, "brandTell")
	expect(tell ~= nil and tell.t == B.tell, "발톱이 울부짖는다(예고)")
	expect(next(m.frost.branded) == nil and Hero.canHeal(a), "예고 동안은 아직 낙인이 없다")
	ev = {}
	run(room, heroes, B.tell + 0.1, ev, keep, m)
	local br = find(ev, "brand")
	expect(br ~= nil and #br.heroes == 2 and br.t == B.time, "살아 있는 사람마다 낙인(둘)")
	expect(not Hero.canHeal(a) and not Hero.canHeal(c), "낙인 = 회복을 받지 못한다(Hero.canHeal)")
	-- 물약도 막힌다(까닭 = 서리 낙인)
	Bag.give(a, "potion3", 3)
	a.hp = math.floor(a.maxHp / 2)
	a.potionWait = 0
	local got, why = Hero.drink(a, "potion3")
	expect(got == nil and why == G.words.brandWhy, "물약도 막힌다 — " .. tostring(why))
	-- 용사의 의지로 지워도 방이 다시 건다
	Buffs.cleanse(a)
	run(room, heroes, 0.1, nil, keep, m)
	expect(not Hero.canHeal(a), "용사의 의지로도 풀리지 않는다(방이 다시 건다)")
	-- 얼음이 체온을 빼앗는다: beat초마다 최대 체력의 drain몫 · 쓰러뜨리지 않는다
	a.hp = a.maxHp
	m.frost.beatT = 0.05
	ev = {}
	run(room, heroes, 0.1, ev, keep, m)
	local took = 0
	for _, e in ev do
		if e.type == "hurt" and e.hero == a.id then
			took += e.dmg
		end
	end
	expect(math.abs(took - math.floor(a.maxHp * B.drain + 0.5)) <= 1, ("beat마다 최대 체력의 %d%% — %d / %d"):format(B.drain * 100, took, a.maxHp))
	a.hp = 2
	m.frost.beatT = 0.05
	-- (run은 체력을 1 아래로 두지 않으니 직접 걸음을 돌린다)
	for _ = 1, 3 do
		room:step(heroes, DT)
	end
	expect(a.alive and a.hp == 1, "빼앗아도 쓰러뜨리지는 않는다(1이 남는다)")
	-- 맞으면 길어진다(최대 max)
	local left = m.frost.branded[a.id]
	ev = {}
	Frost.brandHit(room, m, a, false, ev)
	expect(m.frost.branded[a.id] == left and find(ev, "brandAdd") == nil, "맞지 않았으면(피했다) 그대로")
	Frost.brandHit(room, m, a, true, ev)
	local add = find(ev, "brandAdd", a.id)
	expect(add ~= nil and math.abs(m.frost.branded[a.id] - math.min(B.max, left + B.add)) < 1e-6, ("맞으면 +%d초"):format(B.add))
	for _ = 1, 20 do
		Frost.brandHit(room, m, a, true, ev)
	end
	expect(math.abs(m.frost.branded[a.id] - B.max) < 1e-6, ("길어져도 최대 %d초"):format(B.max))
	-- 보스의 패턴이 정말 맞으면(Room:hurtHero) 길어진다
	c.hp, c.hurtT, c.inv = c.maxHp, 0, 0
	local before = m.frost.branded[c.id]
	ev = {}
	room:hurtHero(ev, c, m, 1, false, false, "swipe")
	expect(c.hp < c.maxHp and m.frost.branded[c.id] > before, "패턴에 맞은 사람의 낙인이 길어진다(Room:hurtHero)")
	-- 끝나면 풀린다 · 다음 낙인까지 every초
	m.frost.branded[a.id], m.frost.branded[c.id] = 0.05, 0.05
	ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	expect(find(ev, "brandOff", a.id) ~= nil and find(ev, "brandOff", c.id) ~= nil and Hero.canHeal(a) and Hero.canHeal(c), "낙인이 끝나면 다시 회복을 받는다")
	expect(m.frost.brandT ~= nil and math.abs(m.frost.brandT - B.every) < 0.5, ("다음 낙인까지 %d초"):format(B.every))
	-- 싸움이 끝나면 바로 거둔다
	m.frost.brandT = 0.05
	run(room, heroes, B.tell + 0.3, nil, keep, m)
	expect(not Hero.canHeal(a), "다시 낙인")
	ev = {}
	Frost.stop(room, m, ev)
	expect(Hero.canHeal(a) and Hero.canHeal(c) and next(m.frost.branded) == nil and find(ev, "brandOff") ~= nil, "싸움이 끝나면 낙인을 거둔다")
end
