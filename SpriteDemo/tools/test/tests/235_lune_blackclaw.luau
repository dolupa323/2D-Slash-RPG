-- 「달의 계승자」 — 얼어붙은 검은 발톱: 8지역 얼음 산맥의 보스(잔재와 같은 급 · 2026-12-03 · 닫아 둔다 = 관리자만)
--  사용자: "추가지역, 보스,스토리 개발해 … 잔재랑 동급 보스 추가"
--  보는 것: ① 자료(문 = 얼음 금고 앞 · 메인의 「금고 살피기」 자리와 떨어짐 · 방 · 보스 퀘스트 = 억새의 「얼어붙은 산맥」(메인 끝 뒤) · 관리자만 · 동작 · 보상 · 칭호 · 주화)
--   ② 꺼져 가는 화톳불: 추위가 쌓이고 · 켜진 화톳불 곁에서 녹고 · 다섯 칸이면 얼어붙어 최대 체력의 60% · 켜진 쪽이 바뀐다
--   ③ 얼음 감옥: 갇히면 iced · 동료가 곁에 1.5초 서면 풀린다 · 못 풀면 깨지며 80% · 혼자면 가두지 않는다 · 시간이 지나면 저절로 풀린다(방을 떠나도 묶이지 않는다)
--   ④ 얼어붙음: 서리 숨에 맞으면 걸린다 · 용사의 의지(Buffs.cleanse)로 풀리고 화면에 「풀림」 · 시간이 지나면 풀린다
--   ⑦ 화톳불이 바뀌는 때 = 쌓이는 두 때의 한가운데 · 얼음 감옥에 갇힌 동안은 추위가 쌓이지 않는다(2026-12-20 S812 — Discord 제보)
--   ⑥ 패턴 점검(2026-12-11 S712): 얼음 가시밭은 몸에서 200까지 — 어디에 서 있어도 달려서 피할 길이 있고 화톳불 곁은 안전 · 가시 그림은 판정 안 · 얼음 감옥 안의 사람은 패턴에 맞지 않는다 · 고드름 비는 사람마다 발밑에 하나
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

-- ---- ⑥ 패턴 점검(2026-12-11 S712 — 사용자 "지금 검은발톱 하드 깰수있게 만든거맞아?" → "패턴이 합리적인지 점검하라는거야" → "발톱패턴은 개선하고") ----
--  그 전: 얼음 가시밭이 등 뒤 · 앞 절반을 방 끝까지(±999) 쳐서, 두 판 사이에 달려 건널 수 있는 사람(보스에서 약 110도트 안) 말고는 반드시 맞았다 —
--   화톳불(보스에서 376도트)에 녹이러 간 사람 · 멀리서 치는 사람. 얼음 감옥에 갇힌 사람(움직이지도 뛰지도 못한다)도 패턴을 그대로 맞았다.
do
	local GAME = req("ReplicatedStorage/shared/lune/config/game")
	local P = {}
	for _, p in def.story.patterns do
		P[p.id] = p
	end
	local HW = 5 -- (room.luau HERO_W — 판정은 몸 반폭만큼 넓다)
	local room, heroes, m = open(31, { 300, 600 }, true)
	local boss = m.x
	for _, id in { "spikeBack", "spikeFront" } do
		local z = P[id].zone
		local edge = math.max(math.abs(z.from), math.abs(z.to))
		expect(edge <= 200, ("%s: 몸에서 200까지(%d)"):format(id, edge))
		for _, fx in P[id].fx or {} do
			expect(math.abs(fx.dx) - 21 >= -1 and math.abs(fx.dx) + 21 <= edge + HW + 2, ("%s: 가시 그림(%d)이 판정 안"):format(id, fx.dx))
		end
		for _, fire in G.cold.fires do
			expect(math.abs(fire - boss) - G.cold.r > edge + HW, ("%s: 화톳불(%d) 곁은 가시밭 밖"):format(id, fire))
		end
	end
	-- 첫 판(등 뒤)은 예고 동안에만 움직일 수 있다: 보스에서 d도트 등 뒤에 선 사람이 앞으로 건너거나(d + 몸) 200 밖으로(200 + 몸 - d) 달아날 수 있는가 — 모든 d에서
	local back = P.spikeBack
	local reach = GAME.RUN * back.tell
	local stuck = {}
	for d = 0, 400, 5 do
		local cross = d + HW + 1 <= reach
		local away = (math.abs(back.zone.from) + HW + 1) - d <= reach
		if not cross and not away then
			table.insert(stuck, d)
		end
	end
	expect(#stuck == 0, ("가시밭(등 뒤): 어디에 서 있어도 %.1f초에 %.0f도트 — 피할 수 없는 자리 %s"):format(back.tell, reach, table.concat(stuck, " · ")))
	-- 둘째 판(앞)은 첫 판의 예고부터 셋째까지 시간이 있다: 첫 판 동안 밖으로(물러나기) · 첫 판이 친 뒤 건너기(굳는 시간 + 둘째 예고)
	local chain = P.spikes
	local front = P.spikeFront
	local after = math.max(0.25, back.act) + front.tell * chain.quick
	local stuckF = {}
	for d = 0, 400, 5 do
		local cross = d + HW + 1 <= GAME.RUN * after
		local away = (front.zone.to + HW + 1) - d <= GAME.RUN * (back.tell + after)
		if not cross and not away then
			table.insert(stuckF, d)
		end
	end
	expect(#stuckF == 0, "가시밭(앞): 어디에 서 있어도 피할 길이 있다 — " .. table.concat(stuckF, " · "))
	-- 얼음 감옥 안의 사람은 패턴에 맞지 않는다 · 풀리면 다시 맞는다 · 감옥의 벌(깨지면 80%)은 그대로(③)
	local a
	for _, h in heroes do
		a = a or h
	end
	a.hp, a.hurtT, a.inv, a.iced = a.maxHp, 0, 0, 5
	local ev = {}
	room:hurtHero(ev, a, m, P.stomp.mul, false, false, "stomp")
	eq(a.hp, a.maxHp, "얼음 감옥에 갇힌 사람은 패턴에 맞지 않는다")
	a.iced = 0
	a.hp, a.hurtT, a.inv = a.maxHp, 0, 0
	ev = {}
	room:hurtHero(ev, a, m, P.stomp.mul, false, false, "stomp")
	expect(a.hp < a.maxHp, "감옥에서 풀리면 다시 맞는다")
	-- 고드름 비: 일곱 가운데 하나씩은 사람마다 그 발밑에(가시밭을 줄이자 등 뒤 벽 곁이 패턴이 닿지 않는 자리가 되어 — 시험 238) · 남은 것은 방 곳곳
	local BossPat = req("ReplicatedStorage/shared/lune/sim/bosspat")
	local lo, hi = BossPat.bounds(scene)
	local who = { { alive = true, x = 859, y = FLOOR }, { alive = true, x = 200, y = FLOOR }, { alive = false, x = 400, y = FLOOR } }
	local list = BossPat.pick(P.icicle, m, who, Random.new(7), lo, hi)
	expect(P.icicle.spots.mine == true and list ~= nil and #list == P.icicle.spots.n, "고드름 비: 자리 일곱")
	local onWall, onB = false, false
	for _, sp in list or {} do
		onWall = onWall or (math.abs(sp[1] - 859) <= P.icicle.spots.r + HW and sp[2] == 0)
		onB = onB or (math.abs(sp[1] - 200) < 1 and sp[2] == 0)
	end
	expect(onWall and onB, "고드름 비: 살아 있는 사람마다 발밑에 하나(벽 곁 859에도 닿는다 · 먼저 떨어진다)")
end

-- ---- ⑦ 화톳불이 바뀌는 때 · 얼음 감옥과 추위(2026-12-20 S812 — Discord 버그 제보 「얼어붙은 검은발톱」 · 의견 「검은발톱」) ----
--  그 전: 30초마다 불이 바뀌는 바로 그 걸음에 추위가 쌓여, 켜진 불 곁에 서 있던 사람도 한 칸을 받았다(4칸이면 몸짓 없이 얼어붙어 60%) ·
--         얼음 감옥에 갇힌 채로도 칸이 쌓여 4칸에서 갇히면 얼어붙음(60%) + 깨짐(80%)으로 쓰러졌다
do
	-- 10분 동안: 불이 바뀌는 때는 쌓이는 두 때의 한가운데(늘 4.9초 넘게 떨어져 있다 — 시계가 밀리지 않는다)
	local room, heroes, m = open(7, { 448 })
	m.frost.prisonT = 1e9
	local swaps, ticks = {}, {}
	local t = 0
	for _ = 1, math.floor(600 / DT + 0.5) do
		for _, p in heroes do
			p.x, p.y = 448, FLOOR
			p.hp = math.max(p.hp, 1)
		end
		m.state, m.rest = "idle", 99
		t += DT
		for _, e in room:step(heroes, DT) do
			if e.type == "gim" and e.k == "fire" then
				table.insert(swaps, t)
			elseif e.type == "gim" and e.k == "cold" then
				table.insert(ticks, t)
			end
		end
	end
	local near = 1e9
	for i, sw in swaps do
		if sw > 1 then -- (싸움이 열릴 때 켜진 쪽을 알리는 「fire」는 open 안에서 지나갔다 — 여기 것은 모두 바뀐 것)
			for _, tk in ticks do
				near = math.min(near, math.abs(sw - tk))
			end
		end
	end
	expect(#swaps >= 19 and #ticks >= 59, ("10분: 불이 %d번 바뀌고 추위가 %d번 쌓인다"):format(#swaps, #ticks))
	expect(near >= G.cold.every / 2 - 0.1, ("불이 바뀌는 때와 쌓이는 때가 늘 %.1f초 넘게 떨어져 있다 — 가장 가까운 것 %.2f초"):format(G.cold.every / 2 - 0.1, near))
end
do
	-- 켜진 불 곁에 서 있던 사람: 불이 바뀐 뒤 4초까지 칸을 받지 않는다(그 전 = 바뀌는 바로 그 걸음에 「꺼진 불 곁」으로 한 칸)
	local room, heroes, m = open(8, { 72 })
	local p
	for _, h in heroes do
		p = h
	end
	m.frost.prisonT = 1e9
	local L = G.cold.fires[1]
	local ev = {}
	run(room, heroes, m.frost.swapT + 4, ev, { [p.id] = L }, m)
	local sw
	for _, e in ev do
		if e.type == "gim" and e.k == "fire" and e.lit == 2 then
			sw = e
		end
	end
	expect(sw ~= nil and m.frost.lit == 2, "불이 오른쪽으로 바뀌었다")
	expect(find(ev, "cold") ~= nil and (m.frost.cold[p.id] or 0) == 0, ("켜진 불 곁에 서 있던 사람: 불이 바뀐 뒤 4초까지 칸이 없다 — %d칸"):format(m.frost.cold[p.id] or 0))
	-- 4칸인 사람이 쌓이기 1초 전에 켜진 불로 들어간다(의견 글 그대로) — 쌓이는 때 네 번(그 전 코드라면 불이 바뀌는 60초와 겹쳐 얼어붙는다)
	local bad = {}
	for k = 1, 4 do
		m.frost.cold[p.id] = G.cold.max - 1
		ev = {}
		run(room, heroes, math.max(0, m.frost.coldT - 1), ev, { [p.id] = 448 }, m)
		ev = {}
		run(room, heroes, 1 + G.cold.warm + 0.3, ev, { [p.id] = Frost.fireX(G, m.frost.lit) }, m)
		if find(ev, "freeze", p.id) ~= nil or find(ev, "warm", p.id) == nil or (m.frost.cold[p.id] or 0) ~= 0 then
			table.insert(bad, ("%d번째(%s칸)"):format(k, tostring(m.frost.cold[p.id])))
		end
	end
	expect(#bad == 0, "4칸인 사람이 쌓이기 1초 전에 켜진 불로 들어가면 얼어붙지 않고 2초 뒤 녹는다 — 틀린 때: " .. table.concat(bad, " · "))
end
do
	-- 얼음 감옥에 갇힌 동안은 칸이 쌓이지 않는다(4칸에서 갇혀도 갇힌 채 얼어붙지 않는다)
	local room, heroes, m = open(9, { 448, 600 })
	m.frost.coldT, m.frost.prisonT = 999, 0.05
	local keep = {}
	for id, h in heroes do
		keep[id] = h.x
	end
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local pr = find(ev, "prison")
	local who = pr and heroes[pr.hero]
	expect(who ~= nil, "한 사람이 갇힌다")
	if who then
		for id, h in heroes do
			if h ~= who then
				keep[id] = if who.x < 500 then 760 else 150 -- (아무도 풀어 주지 않는다 · 어느 불 곁도 아니다)
			end
		end
		m.frost.cold[who.id] = G.cold.max - 1
		m.frost.coldT = 1
		who.hp = who.maxHp
		ev = {}
		run(room, heroes, 2, ev, keep, m)
		expect(find(ev, "cold") ~= nil, "갇힌 동안 추위가 쌓이는 때가 왔다")
		expect(find(ev, "freeze", who.id) == nil and (m.frost.cold[who.id] or 0) == G.cold.max - 1, "갇힌 사람은 칸이 쌓이지 않는다 — 갇힌 채 얼어붙지 않는다")
		local other
		for _, h in heroes do
			if h ~= who then
				other = h
			end
		end
		expect(other ~= nil and (m.frost.cold[other.id] or 0) >= 1, "갇히지 않은 사람은 그대로 쌓인다")
	end
end
