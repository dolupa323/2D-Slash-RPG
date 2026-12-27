-- 「달의 계승자」 — 9지역 은모래 사막의 보스 둘 더(2026-12-04 S625 노말 · 2026-12-27 S866 하드): 늙은 모래고래 · 발굴단의 모래 거상
--  사용자: "160레벨에도 컨텐츠좀 더 쌓자 스토리에 어울리는 보스 만들고 160대에 보스 2마리정도 만들고 노말만 만들고 악세서리같은거 주고 낮은확률로 이쁜 코디아이템같은거주고 귀여운 일반펫이나" → "진행해"
--  보는 것: ① 자료(방 · 문 · 보스 퀘스트 · 노말만 · 입장 레벨 · 보상 = 장신구 · 펫 · 꾸밈의 쿠폰 · 동작 그림 · 기믹의 자세)
--   ② 막히는 숨구멍(고래): 숨이 막힌다(패턴을 쓰지 않는다) · 바닥의 사람만 검은 모래에 아프다(발판 위는 괜찮다) · 게이지를 다 깎으면 휘청(받는 피해 1.3배) ·
--      못 깎으면 검은 물보라(최대 체력의 80%) + 고래가 체력 3%를 되찾는다
--   ③ 모래 수레꾼(거상): 양쪽 끝에서 꼭두각시 둘이 나와 거상에게 걸어간다 · 닿으면 몸을 고친다(체력 · 모래 갑옷 — 받는 피해 0.7배씩 · 둘까지) · 둘 다 쓰러뜨리면 금(받는 피해 1.2배)
--   ④ 보상의 쿠폰은 확률로(pct x 드롭률 배율) — Weekly.goodsN
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ITEMS = req("ReplicatedStorage/shared/lune/data/items.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Gacha = req("ReplicatedStorage/shared/lune/sim/gacha")
local Whale = req("ReplicatedStorage/shared/lune/sim/whalegim")
local Cart = req("ReplicatedStorage/shared/lune/sim/cartgim")
local DT = 1 / 20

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

-- ---- ① 자료 ----
local SPEC = {
	{ id = "sandwhale", room = "r9wh", box = "wkbox_whale", quest = "wq14", door = "r9av", need = 162, lv = 164, after = "r9m3", giver = "wellkeeper", acc = "whale_eye", slot = "eye",
		hneed = 172, hlv = 174, hacc = "whale_belt", hslot = "belt", hpat = { twinswell = 2, jaws = 2, geyser = 2 },
		pet = "pet_whalecalf", look = "bub_sandsea", lookKind = "bubble", mod = "whale",
		clips = { "idle", "slam", "spout", "dive", "bite", "breach", "roar", "death" } },
	{ id = "sandcolossus", room = "r9cp", box = "wkbox_colossus", quest = "wq15", door = "r9c2", need = 166, lv = 168, after = "r9m7", giver = "digworker", acc = "sigil_pauldron", slot = "shoulder",
		hneed = 176, hlv = 178, hacc = "sigil_ring", hslot = "ring", hpat = { shovel = 2, bury = 2, brand = 2 },
		pet = "pet_puppet", look = "ntag_sigil", lookKind = "ntag", mod = "cart",
		clips = { "idle", "run", "slam", "sweep", "cast", "dig", "dash", "roar", "death" } },
}
for _, s in SPEC do
	local b = Weekly.boss(s.id)
	expect(b ~= nil and b.room == s.room and b.boxRoom == s.box and b.quest == s.quest and b.door.scene == s.door, s.id .. ": 방 · 보상의 방 · 보스 퀘스트 · 문")
	expect(b ~= nil and not b.dev, s.id .. ": 공개된 보스")
	expect(b ~= nil and b.normal ~= nil and b.hard ~= nil, s.id .. ": 노말 · 하드(2026-12-27 사용자 「고래 ,거상하드 만들고」)")
	expect(b.hard.need == s.hneed and b.hard.lv == s.hlv and b.hard.hp > b.normal.hp * 10 and b.hard.hit > b.normal.hit, s.id .. ": 하드 입장 Lv." .. s.hneed .. " · 노말보다 훨씬 단단하고 세다")
	expect(b ~= nil and b.normal.need == s.need and b.normal.lv == s.lv, ("%s: 노말 입장 Lv.%d · 보스 Lv.%d"):format(s.id, s.need, s.lv))
	local door
	for _, p in SCENES.scenes[s.door].portals do
		if p.weekly == s.id then
			door = p
		end
	end
	expect(door ~= nil and door.done == s.quest, s.id .. ": 보스의 문(" .. s.door .. ")")
	local q = Quests.def(s.quest)
	expect(q ~= nil and q.after == s.after and q.giver == s.giver and q.lv == s.need and q.playable == true, s.id .. ": 보스 퀘스트 — 그 메인 뒤 · 입장 레벨에(늦게 열리지 않는다)")
	do
		local book = { [s.after] = { done = true, c = {} } }
		eq(Quests.state(book, s.need, s.quest), "open", s.id .. ": 그 메인을 끝낸 입장 레벨에 보스 퀘스트를 받는다")
		local hero = { alive = true, level = s.need, quests = { [s.after] = { done = true, c = {} }, [s.quest] = { done = true, c = {} } }, rift = {} }
		eq(Weekly.canEnter(hero, b, "normal", os.time()), nil, s.id .. ": 보스 퀘스트를 끝낸 입장 레벨은 노말에 들어간다")
		expect(Weekly.canEnter(hero, b, "hard", os.time()) ~= nil, s.id .. ": 노말의 입장 레벨로는 하드에 들어가지 못한다")
		hero.level = s.hneed
		eq(Weekly.canEnter(hero, b, "hard", os.time()), nil, s.id .. ": 하드의 입장 레벨이면 같은 보스 퀘스트로 하드에 들어간다")
	end
	-- 보상: 장신구(10%) · 펫 · 꾸밈의 쿠폰(확률) — 쿠폰을 쓰면 계정에 들어간다(상자 결과물과 같은 길 — 갈래를 읽는 상자가 있다)
	local p = b and b.pay and b.pay.normal
	local acc = findId(ITEMS, s.acc, {})
	expect(acc ~= nil and acc.slot == s.slot and acc.stage == 160 and p and p.drop and p.drop.u == s.acc and p.drop.pct == 10, s.id .. ": 장신구 " .. s.acc .. "(Lv.160) 10%")
	-- 하드의 보상(S866): 하드에서만 나오는 장신구(Lv.170) + 노말의 장신구도 같이 · 보상은 노말보다 많다
	do
		local ph = b.pay.hard
		local ha = findId(ITEMS, s.hacc, {})
		expect(ha ~= nil and ha.slot == s.hslot and ha.stage == 170 and ha.icon ~= nil and ph.drop.u == s.hacc, s.id .. ": 하드의 장신구 " .. s.hacc .. "(Lv.170 · 제 그림)")
		expect(p.drop.u ~= s.hacc and (p.more == nil or #p.more == 0), s.id .. ": 노말에서는 하드의 장신구가 나오지 않는다")
		expect(ph.dust > p.dust and ph.money > p.money, s.id .. ": 하드의 달가루 · 달돈이 더 많다")
		local got = { [s.hacc] = 0, [s.acc] = 0 }
		local rng = Random.new(11)
		for _ = 1, 4000 do
			local one = Weekly.roll(b, "hard", rng, nil, 1)
			if one then
				got[one.u] += 1
			end
			for _, it in Weekly.rollMore(b, "hard", rng, 1, { "riven" }) do
				got[it.u] += 1
			end
		end
		expect(math.abs(got[s.hacc] / 40 - ph.drop.pct) < 1.5 and math.abs(got[s.acc] / 40 - ph.more[1].pct) < 2.5, ("%s: 하드 상자 4,000번 — %s %.1f%% · %s %.1f%%"):format(s.id, s.hacc, got[s.hacc] / 40, s.acc, got[s.acc] / 40))
		local lines = Weekly.payLines(b, "hard")
		expect(string.find(table.concat(lines, "|"), Items.unique(s.hacc).name, 1, true) ~= nil and string.find(table.concat(lines, "|"), Items.unique(s.acc).name, 1, true) ~= nil, s.id .. ": 보스 창의 하드 보상 줄에 두 장신구 — " .. table.concat(lines, " | "))
	end
	local pets, looks = 0, 0
	for _, g in (p and p.goods) or {} do
		local def = Items.goods(g.id)
		if g.pct then
			expect(def ~= nil and def.kind == "bmCos" and Gacha.box(def.box) ~= nil, s.id .. ": 쿠폰 " .. g.id .. "은 쓰면 계정에 들어간다")
			if def and def.cos == s.pet then
				pets += 1
				expect(Gacha.box(def.box).kind == "pet" and g.pct == 3, s.id .. ": 펫 쿠폰 3%")
			elseif def and def.cos == s.look then
				looks += 1
				expect(Gacha.box(def.box).kind == s.lookKind and g.pct == 5, s.id .. ": 꾸밈 쿠폰 5%(2026-12-09 S688 — 전에는 2%)")
			end
		end
	end
	expect(pets == 1 and looks == 1, s.id .. ": 펫 하나 · 꾸밈 하나")
	-- 늘 받는 것 줄에는 확률의 쿠폰을 적지 않는다(보스 창)
	local line = Weekly.goodsText(p.goods)
	expect(not string.find(line, "쿠폰", 1, true) and not string.find(line, Items.goods("bm_cos_" .. s.pet).name, 1, true), s.id .. ": 보스 창의 「늘 받는 것」 줄에 펫 · 꾸밈이 없다 — " .. line)
	-- 그림
	local def = COMBAT.mobs[s.id]
	expect(def ~= nil and def.story.gimmick and def.story.gimmick.mod == s.mod, s.id .. ": 기믹 " .. s.mod)
	local char = def and CHARS.chars[def.sprite]
	for _, clip in s.clips do
		expect(char and char.clips[clip] ~= nil, s.id .. ": 동작 그림 " .. clip)
	end
	-- 하드의 연속기(S866): 하드에서만 · 원래 패턴을 잇는다
	do
		local seen = 0
		for _, pt in def.story.patterns do
			if s.hpat[pt.id] then
				seen += 1
				expect(pt.mode == "hard" and pt.chain ~= nil and #pt.chain == s.hpat[pt.id], s.id .. ": 하드 전용 연속기 " .. pt.id)
			else
				expect(pt.mode == nil, s.id .. ": 원래 패턴 " .. pt.id .. "은 두 난이도 모두")
			end
		end
		expect(seen == 3, s.id .. ": 하드의 연속기 셋")
	end
	expect(char and char.clips.idle and #char.clips.idle.frames >= 4, s.id .. ": 대기 = 통째로 그린 네 자세(조각내 옮기지 않는다)")
	for _, pt in (def and def.story.patterns) or {} do
		if pt.clip then
			expect(char and char.clips[pt.clip] ~= nil, ("%s: 패턴 %s의 동작 %s"):format(s.id, pt.id, pt.clip))
		end
	end
end
local WA = COMBAT.mobs.sandwhale.story.anim
expect(WA.poses and WA.poses.choke and WA.poses.stagger, "고래: 숨이 막힘 · 휘청의 자세")
expect(COMBAT.mobs.sandwhale.speed == 0, "고래는 걷지 않는다(솟구쳐 덮치기로만 자리를 옮긴다)")

-- ---- 방 ----
local function open(roomId: string, kind: string, seed: number, spots, hard: boolean?)
	local scene = SCENES.scenes[roomId]
	local room = Room.new(roomId .. (if hard then "#wh" else "#wn") .. seed, scene, Random.new(seed))
	eq(room.weeklyMode, if hard then "hard" else "normal", roomId .. ": 방 이름의 난이도")
	local heroes = {}
	for i, at in spots do
		local p = Hero.new(seed * 10 + i, "riven")
		Hero.setLevel(p, 168)
		p.x, p.y = at[1], at[2] or scene.spawn.y
		heroes[p.id] = p
	end
	for _ = 1, 5 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == kind then
			boss = m
		end
	end
	if boss then
		boss.state, boss.t = "idle", 0
	end
	return room, heroes, boss, scene
end
local function run(room, heroes, seconds: number, events, keep, boss)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		for _, p in heroes do
			if keep and keep[p.id] then
				p.x, p.y = keep[p.id][1], keep[p.id][2]
			end
			p.hp = if p.alive then math.max(p.hp, p.maxHp * 0.95) else p.hp
		end
		if boss then
			boss.rest = 99
		end
		for _, e in room:step(heroes, DT) do
			if events then
				table.insert(events, e)
			end
		end
	end
end
local function find(ev, k: string)
	for _, e in ev do
		if e.type == "gim" and e.k == k then
			return e
		end
	end
	return nil
end
local function count(ev, k: string): number
	local n = 0
	for _, e in ev do
		if e.type == "gim" and e.k == k then
			n += 1
		end
	end
	return n
end
local function hurtOf(ev, id): number
	local n = 0
	for _, e in ev do
		if e.type == "hurt" and e.hero == id then
			n += e.dmg
		end
	end
	return n
end

-- ---- ② 막히는 숨구멍 ----
do
	local sc = SCENES.scenes.r9wh
	local FLOOR = sc.spawn.y
	-- 발판(모래 턱 — 12칸 8줄)의 윗면
	local slabX, slabY = 12 * 16 + 8, 8 * 16
	local room, heroes, m = open("r9wh", "sandwhale", 1, { { 600 }, { slabX, slabY } })
	expect(m ~= nil and m.whale ~= nil, "고래가 선다(기믹의 셈이 붙었다)")
	local floorH, slabH
	for _, h in heroes do
		if h.y == slabY then
			slabH = h
		else
			floorH = h
		end
	end
	local C = COMBAT.mobs.sandwhale.story.gimmick.choke
	m.whale.chokeT = 0.05
	local keep = { [floorH.id] = { 600, FLOOR }, [slabH.id] = { slabX, slabY } }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local ch = find(ev, "choke")
	expect(ch ~= nil and m.state == "choke" and m.whale.choke ~= nil, "숨이 막힌다(패턴을 쓰지 않는다)")
	expect(ch ~= nil and ch.need == math.floor(m.maxHp * C.gauge + 0.5), "막힌 숨구멍의 게이지 = 최대 체력의 " .. C.gauge)
	ev = {}
	run(room, heroes, 2.0, ev, keep, m)
	expect(hurtOf(ev, floorH.id) > 0, "바닥의 사람은 검은 모래에 아프다 — " .. hurtOf(ev, floorH.id))
	eq(hurtOf(ev, slabH.id), 0, "발판(모래 턱) 위의 사람은 괜찮다")
	expect(find(ev, "gauge") ~= nil, "남은 게이지를 화면에 알린다")
	-- 게이지를 다 깎는다 → 휘청
	room:damageMob(m, m.whale.choke.left + 10, slabH.x, slabH.id)
	ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	expect(find(ev, "clear") ~= nil and m.state == "stagger", "게이지를 다 깎으면 숨을 토하며 휘청")
	local hp0 = m.hp
	room:damageMob(m, 1000, slabH.x, slabH.id)
	eq(hp0 - m.hp, math.floor(1000 * C.stagger.mul + 0.5), "휘청 동안 받는 피해 x" .. C.stagger.mul)
	ev = {}
	run(room, heroes, C.stagger.time + 0.3, ev, keep, m)
	expect(find(ev, "back") ~= nil and m.state == "idle", "휘청이 끝나면 다시 싸운다")
end
do
	-- 못 깎는다 → 검은 물보라 + 체력을 되찾는다
	local room, heroes, m = open("r9wh", "sandwhale", 2, { { 600 } })
	local C = COMBAT.mobs.sandwhale.story.gimmick.choke
	local h
	for _, x in heroes do
		h = x
	end
	m.hp = math.floor(m.maxHp * 0.5)
	m.whale.chokeT = 0.05
	local ev = {}
	run(room, heroes, 0.2, ev, nil, m)
	expect(m.whale.choke ~= nil, "숨이 막힌다")
	local before = m.hp
	ev = {}
	run(room, heroes, C.time + 0.3, ev, nil, m)
	local burst = find(ev, "burst")
	expect(burst ~= nil, "검은 물보라(실패)")
	local big = 0
	for _, e in ev do
		if e.type == "hurt" and e.hero == h.id and e.dmg > big then
			big = e.dmg
		end
	end
	expect(math.abs(big - h.maxHp * C.fail) <= 2, ("최대 체력의 %d%%(트루) — %d / %d"):format(C.fail * 100, big, h.maxHp))
	expect(m.hp - before >= math.floor(m.maxHp * C.regain + 0.5) - 1, "고래가 체력 " .. C.regain * 100 .. "%를 되찾는다")
end

-- ---- ③ 모래 수레꾼 ----
do
	local sc = SCENES.scenes.r9cp
	local FLOOR = sc.spawn.y
	local room, heroes, m = open("r9cp", "sandcolossus", 3, { { 448 } })
	expect(m ~= nil and m.cart ~= nil and #m.cart.adds == 2, "거상이 선다 · 꼭두각시 자리 둘")
	local C = COMBAT.mobs.sandcolossus.story.gimmick.carts
	-- (2026-12-11 S722) 나오기 전부터 최대 체력이 내보낼 때의 값 — 화면은 방에 들어올 때 받은 최대 체력으로 체력 띠를 그린다(전에는 1이라 띠가 뜨지 않았다)
	local want = math.max(1, math.floor(m.maxHp * C.hp + 0.5))
	expect(m.cart.adds[1].maxHp == want and m.cart.adds[2].maxHp == want and want > 1, "나오기 전의 수레꾼도 최대 체력 = 거상 x " .. C.hp)
	local h
	for _, x in heroes do
		h = x
	end
	m.cart.t = 0.05
	local keep = { [h.id] = { m.x, FLOOR } }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m)
	local cs = find(ev, "carts")
	expect(cs ~= nil and #cs.adds == 2, "모래 수레꾼 둘이 나온다")
	local a1, a2 = m.cart.adds[1], m.cart.adds[2]
	expect(math.abs(a1.x - C.from[1]) < 20 and math.abs(a2.x - C.from[2]) < 20 and a1.state == "run", "양쪽 끝에서 걸어온다")
	-- 닿을 때까지
	local hp0 = math.floor(m.maxHp * 0.5)
	m.hp = hp0
	ev = {}
	keep[h.id] = { m.x, FLOOR }
	run(room, heroes, 20, ev, keep, m)
	eq(count(ev, "fix"), 2, "둘 다 닿아 몸을 고쳤다")
	expect(#m.cart.armor == 2, "모래 갑옷 두 겹")
	expect(m.hp > hp0, "체력을 고쳤다")
	eq(Cart.dmgIn(room, m, 1000), math.floor(1000 * C.armor.mul * C.armor.mul + 0.5), "모래 갑옷 두 겹 = 받는 피해 x" .. C.armor.mul .. " x" .. C.armor.mul)
end
do
	-- 둘 다 쓰러뜨린다 → 금
	local sc = SCENES.scenes.r9cp
	local room, heroes, m = open("r9cp", "sandcolossus", 4, { { 448 } })
	local C = COMBAT.mobs.sandcolossus.story.gimmick.carts
	local h
	for _, x in heroes do
		h = x
	end
	m.cart.t = 0.05
	local keep = { [h.id] = { m.x, sc.spawn.y } }
	run(room, heroes, 0.2, nil, keep, m)
	for _, add in m.cart.adds do
		room:damageMob(add, add.maxHp + 5, add.x, h.id)
	end
	local ev = {}
	run(room, heroes, 1.2, ev, keep, m)
	expect(find(ev, "crack") ~= nil and m.cart.crack > 0, "모래 수레꾼을 모두 쓰러뜨리면 거상의 몸에 금이 간다")
	eq(Cart.dmgIn(room, m, 1000), math.floor(1000 * C.crack.mul + 0.5), "금 = 받는 피해 x" .. C.crack.mul)
	eq(count(ev, "fix"), 0, "쓰러진 꼭두각시는 몸을 고치지 않는다")
end

-- ---- ③-2 하드(S866): 기믹의 수가 하드의 것으로 · 하드의 방에서만 연속기를 쓴다 ----
do
	for _, q in { { "r9wh", "sandwhale", "choke" }, { "r9cp", "sandcolossus", "carts" } } do
		local room, _, m = open(q[1], q[2], 21, { { 448 } }, true)
		local nroom, _, nm = open(q[1], q[2], 22, { { 448 } })
		local G = COMBAT.mobs[q[2]].story.gimmick
		local C, N = (m.whale or m.cart).C, (nm.whale or nm.cart).C
		expect(C.every == G.hard[q[3]].every and C.first == G[q[3]].first and N.every == G[q[3]].every, q[2] .. ": 하드의 기믹이 덮은 수만 바뀐다 · 노말은 그대로")
		expect(m.maxHp > nm.maxHp * 10 and room.weeklyHit > nroom.weeklyHit, q[2] .. (": 하드 체력 %.0f · 노말 %.0f"):format(m.maxHp, nm.maxHp))
		m.hp, nm.hp = m.maxHp * 0.4, nm.maxHp * 0.4
		local used, nused = {}, {}
		local leaps, short = 0, 0
		local function watch(r, bs, into, foe)
			local fine = 1 / 60 -- (서버 걸음 1/20초보다 잘게 — 1/20초로는 0.765초와 0.8초가 같은 걸음에 들어 모자란 것이 보이지 않는다)
			for _ = 1, 260 * 60 do
				foe.hp, foe.alive = foe.maxHp, true
				bs.hp = bs.maxHp * 0.4
				if bs.whale then
					bs.whale.chokeT = 99
				else
					bs.cart.t = 99
				end
				local was = bs.state == "act" and bs.def.story.patterns[bs.pat] or nil
				r:step({ [foe.id] = foe }, fine)
				-- 뛰어 덮치는 공격은 내려앉아야 맞는다(2026-12-27 S867: 하드의 「물줄기 뒤의 덮치기」는 굳는 시간 0.765초 < 뛰는 시간 0.8초 — 서버 걸음 0.05초에서는 같은 걸음이라 맞았지만 여유가 없었다)
				if was and was.leap and bs.state ~= "act" then
					leaps += 1
					if not bs.landed then
						short += 1
					end
				end
				local cp = bs.chainPat or 0
				if bs.pat and bs.pat > 0 then
					into[bs.def.story.patterns[bs.pat].id] = true
				end
				if cp > 0 then
					into[bs.def.story.patterns[cp].id] = true
				end
			end
		end
		local a = Hero.new(901, "riven")
		Hero.setLevel(a, 178)
		a.x, a.y = 560, SCENES.scenes[q[1]].spawn.y
		watch(room, m, used, a)
		local b2 = Hero.new(902, "riven")
		Hero.setLevel(b2, 178)
		b2.x, b2.y = 560, SCENES.scenes[q[1]].spawn.y
		watch(nroom, nm, nused, b2)
		local nh, nn = 0, 0
		for _, pt in COMBAT.mobs[q[2]].story.patterns do
			if pt.mode == "hard" then
				nh += if used[pt.id] then 1 else 0
				nn += if nused[pt.id] then 1 else 0
			end
		end
		expect(nh >= 2, q[2] .. ": 하드의 방에서 연속기를 쓴다 — " .. nh .. "가지")
		eq(nn, 0, q[2] .. ": 노말의 방에서는 쓰지 않는다")
		expect(q[2] ~= "sandwhale" or leaps > 0, q[2] .. ": 뛰어 덮친 수 " .. leaps)
		eq(short, 0, q[2] .. ": 뛰어 덮치다 내려앉기 전에 끝난 수(뛴 수 " .. leaps .. ")")
	end
end

-- ---- ④ 쿠폰의 확률 ----
do
	local g = { id = "bm_cos_pet_whalecalf", n = 1, pile = 1, pct = 3 }
	local rng, hit = Random.new(7), 0
	for _ = 1, 20000 do
		if Weekly.goodsN(g, rng, 1) > 0 then
			hit += 1
		end
	end
	expect(hit > 20000 * 0.025 and hit < 20000 * 0.035, "펫 쿠폰 3% — " .. hit .. " / 20000")
	local hit2 = 0
	for _ = 1, 20000 do
		if Weekly.goodsN(g, rng, 2) > 0 then
			hit2 += 1
		end
	end
	expect(hit2 > 20000 * 0.055 and hit2 < 20000 * 0.065, "드롭률 2배면 6% — " .. hit2 .. " / 20000")
	eq(Weekly.goodsN({ id = "potion4", n = 30 }, rng, 1), 30, "확률이 없는 것은 늘 그 수")
end

-- 2026-12-04 사용자 "너무 120제, 140제가 너무 빨리 대체되잖아" · "렙제 제일낮은 부위부터 대체되야지":
--  새 Lv.160 장신구 둘은 귀걸이 · 목걸이가 아니라, 보스 장신구 가운데 착용 레벨이 가장 낮은 두 부위(눈장식 Lv.70 · 견장 Lv.80)를 바꾼다
do
	local best = {}
	for _, u in ITEMS.UNIQUES do
		if u.slot ~= "weapon" and u.id ~= "whale_eye" and u.id ~= "sigil_pauldron" and u.id ~= "whale_ear" and u.id ~= "sigil_neck" and not u.roll then
			best[u.slot] = math.max(best[u.slot] or 0, u.stage)
		end
	end
	local slots = {}
	for slot, lv in best do
		table.insert(slots, { slot, lv })
	end
	table.sort(slots, function(a, b)
		return a[2] < b[2]
	end)
	local low = {}
	low[slots[1][1]], low[slots[2][1]] = true, true
	expect(low.eye and low.shoulder, ("가장 낮은 두 부위 = 눈장식 · 견장(%s %d · %s %d)"):format(slots[1][1], slots[1][2], slots[2][1], slots[2][2]))
	eq(best.ear, 120, "귀걸이는 수문의 물방울 귀걸이(Lv.120)가 그대로 가장 좋다")
	eq(best.neck, 140, "목걸이는 세 머리의 송곳니 목걸이(Lv.140)가 그대로 가장 좋다")
	-- 처음의 귀걸이 · 목걸이는 남아 있지만(이미 받은 것) 어느 보스도 주지 않는다
	for _, b in Weekly.DATA.bosses do
		for _, m in { "normal", "hard" } do
			local p = b.pay and b.pay[m]
			expect(not (p and p.drop and (p.drop.u == "whale_ear" or p.drop.u == "sigil_neck")), b.id .. " " .. m .. ": 처음의 귀걸이 · 목걸이는 더 나오지 않는다")
		end
	end
end

-- 드문 것의 금빛 기둥(2026-12-04 사용자 "확률낮은 아이템 나올때 이펙트 화려하게 나와야하고" → 후보판에서 "2번" = pixelfx holy/holy-pillar):
--  보스 상자에서 확률(pct ≤ Weekly.RARE_PCT)로 나온 물건 · 보스 장신구만 rare — 확률 없는 물약 · 귀환 주문서 · 달가루 · 달돈은 아니다 · 화면에 보내는 꼴(Room.dropBase)에 실린다 · 그림 pfx_rare_drop
do
	local Room = req("ReplicatedStorage/shared/lune/sim/room")
	expect(Weekly.isRare({ pct = 3 }) and Weekly.isRare({ pct = Weekly.RARE_PCT }), "확률 3% · 10%는 드문 것")
	expect(not Weekly.isRare({ pct = 30 }) and not Weekly.isRare({ n = 30 }) and not Weekly.isRare(nil), "30% · 확률 없음은 드문 것이 아니다")
	local lucky = setmetatable({}, { __index = function(_, k)
		if k == "NextNumber" then
			return function(_, a)
				return a or 0 -- (늘 가장 작은 값 — 확률은 모두 붙는다)
			end
		end
		return function(_, a)
			return a or 0
		end
	end })
	local got = {}
	local fake = {
		scene = SCENES.scenes[Weekly.boxScene("sandwhale")],
		box = { boss = "sandwhale", mode = "normal", who = { [1] = true }, mul = 1, test = nil },
		addDrop = function(_, d, x, y)
			table.insert(got, d)
			return d
		end,
	}
	Weekly.openBox(fake, lucky)
	local rare, plain = {}, {}
	for _, d in got do
		local key = d.goods or (d.item and d.item.u) or d.kind
		if d.rare then
			rare[key] = true
		else
			plain[key] = true
		end
		eq(Room.dropBase(d).rare, d.rare, "화면에 보내는 꼴에 rare가 실린다 " .. tostring(key))
	end
	expect(rare.bm_cos_pet_whalecalf and rare.bm_cos_bub_sandsea and rare.whale_eye, "늙은 모래고래: 펫 쿠폰 · 말풍선 쿠폰 · 눈장식은 드문 것")
	expect(plain.potion4 and plain.scroll_return and plain.dust and plain.money and not rare.potion4, "물약 · 귀환 주문서 · 달가루 · 달돈은 드문 것이 아니다")
	local char = CHARS.chars.pfx_rare_drop
	expect(char ~= nil and char.clips.play ~= nil and #char.clips.play.frames == 40, "금빛 「성스러운 기둥」 그림(40장)")
end
