-- 「달의 계승자」 — 풀려난 검은 날개: 10지역 구름 군도의 주간 보스(2026-12-11 S719 · 10지역이 열려 있어 바로 공개)
--  사용자 2026-12-11: "그리고 보스들 다 땅에박혀있고 다 잔재랑똑같아 보스들 다르게만들어야해 바람지역보스랑, 단풍지역보스" — 구름 군도에 없던 보스를 새로 지었다(떠 있는 · 날아다니는 보스)
--  보는 것: ① 자료(문 = 날개가 잠든 곳(r10d4) · 방 창이 뽑힌 제단 · 보스 퀘스트 = 촌장의 「풀려나는 날개」(첫 메인 뒤 Lv.180) · 공개 · 동작(Aether) · 보상 · 칭호 · 주화 · 흑풍 장비)
--   ② 폭풍의 눈: 솟은 동안 맞지 않는다 · 눈 안은 안전 · 눈 밖은 1.5초마다 최대 체력의 22%(트루) · 끝나면 눈의 자리로 떨어져 휘청(받는 피해 1.3배) → 다시 선다
--   ③ 검은 깃 바람길: 깃이 꽂힌 사람 쪽으로 벽까지 — 그쪽에 선 사람만 맞는다(깃 30% · 동료 70%) · 높이 뜬 사람은 지나간다 · 혼자면 깃이 없다
--   ④ 하드: 눈이 좁고 빠르다 · 깃이 더 자주
--   ⑤ 화면(client/lune/wingView.luau): 신호를 모두 받아 그려도 오류가 없고 · 조각의 색 묶음에 n · l이 있다(S712의 실수를 되풀이하지 않게)
--   ⑥ 떠 있는 몸: 날아서 다가온다 · 급강하는 겨눈 사람의 자리에 내리꽂힌다 · 솟는 높이(BossPat.soarAlt) · 솟음 · 추락의 그림(되풀이 구간)
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ITEMS = req("ReplicatedStorage/shared/lune/data/items.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
local Wing = req("ReplicatedStorage/shared/lune/sim/winggim")
local BossPat = req("ReplicatedStorage/shared/lune/sim/bosspat")
local BossFx = req("ReplicatedStorage/shared/lune/bossfx")
local DT = 1 / 20

-- ---- ① 자료 ----
local b = Weekly.boss("blackwing")
expect(b ~= nil and b.room == "r10fd" and b.quest == "wq17" and b.door.scene == "r10d4" and b.boxRoom == "wkbox_wing", "검은 날개: 방 창이 뽑힌 제단 · 보스 퀘스트 · 문은 날개가 잠든 곳 · 보상의 방")
expect(b ~= nil and b.dev ~= true, "공개한 보스(10지역은 2026-12-09에 열렸다 — 8 · 9지역처럼 보스도 바로 공개)")
expect(b ~= nil and b.normal.need == 180 and b.hard.need == 185, "노말 Lv.180 · 하드 Lv.185")
local door
for _, p in SCENES.scenes.r10d4.portals do
	if p.weekly == "blackwing" then
		door = p
	end
end
expect(door ~= nil and door.done == "wq17", "날개가 잠든 곳의 보스 문")
local def = COMBAT.mobs.blackwing
local G = def.story.gimmick
expect(G ~= nil and G.mod == "wing" and G.eye ~= nil and G.lane ~= nil, "기믹: 폭풍의 눈 · 검은 깃 바람길")
expect(def.speed > 0 and def.story.keep < 999, "날아서 다가온다 — 땅에 박혀 서 있지 않다(사용자 \"보스들 다 땅에박혀있고 다 잔재랑똑같아\")")
do
	local kinds = {}
	for _, p in def.story.patterns do
		if p.leap then kinds.leap = true end
		if p.wave and (p.wave.lift or 0) > 0 then kinds.high = true end
		if p.wave and (p.wave.lift or 0) == 0 then kinds.low = true end
		expect(not p.spots, "서서 바닥에 표시를 뿌리는 패턴(잔재의 꼴)이 없다 — " .. p.id)
	end
	expect(kinds.leap and kinds.high and kinds.low, "솟구쳐 내리꽂고(급강하) · 높은 칼날(서 있으면 지나간다) · 바닥 바람(뛰어넘는다)")
end
local char = CHARS.chars[def.sprite]
for _, clip in { "idle", "run", "slash", "dive", "blade", "gust", "soar", "crash", "roar", "death" } do
	expect(char and char.clips[clip] ~= nil, "동작 그림 " .. clip)
end
for _, p in def.story.patterns do
	if p.clip then
		expect(char and char.clips[p.clip] ~= nil, ("패턴 %s의 동작 %s"):format(p.id, p.clip))
	end
end
local A = def.story.anim
expect(A.loops and A.loops.soar and A.loops.crash, "솟음 · 추락의 되풀이 구간(날갯짓 · 늘어진 장)")
local q = Quests.def("wq17")
expect(q ~= nil and q.after == "r10m1" and q.giver == "skyelder" and q.lv == 180, "보스 퀘스트: 촌장의 「풀려나는 날개」 — 첫 메인(r10m1) 뒤 Lv.180부터")
expect(q ~= nil and q.playable ~= false, "공개한 보스의 퀘스트는 받을 수 있다")
do
	local hero = { alive = true, level = 180, quests = { r10m1 = { done = true, c = {} }, wq17 = { done = true, c = {} } }, rift = {} }
	eq(Weekly.canEnter(hero, b, "normal", os.time()), nil, "보스 퀘스트를 끝낸 Lv.180은 노말에 들어간다")
	expect(Weekly.canEnter(hero, b, "hard", os.time()) ~= nil, "Lv.180은 하드에 못 들어간다(하드 Lv.185)")
	hero.level = 185
	eq(Weekly.canEnter(hero, b, "hard", os.time()), nil, "Lv.185는 하드에 들어간다")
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
local medal = findId(ITEMS, "wing_medal", {})
expect(medal ~= nil and medal.slot == "medal" and medal.stage == 180, "바람 깃 훈장(Lv.180 훈장)")
for _, id in { "etc_bw_plume", "etc_bw_gust", "etc_bw_coin" } do
	expect(findId(ITEMS, id, {}) ~= nil, "보스 주화의 아이템 " .. id)
end

-- ---- 방 ----
local scene = SCENES.scenes.r10fd
local FLOOR = scene.spawn.y
local function open(seed: number, xs, mode: string?)
	local room = Room.new("r10fd#wn" .. seed, scene, Random.new(seed))
	room.weeklyMode = mode
	local heroes = {}
	for i, x in xs do
		local p = Hero.new(seed * 10 + i, "riven")
		Hero.setLevel(p, 185)
		p.x, p.y = x, FLOOR
		heroes[p.id] = p
	end
	for _ = 1, 5 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == "blackwing" then
			boss = m
		end
	end
	if boss then
		boss.state, boss.t = "idle", 0 -- (나타나는 동안(spawn)은 기믹이 돌지 않는다 — 다 나타난 뒤부터 본다)
	end
	return room, heroes, boss
end
-- 패턴이 끼어들지 않게(쉬는 틈만 늘린다) · keep = 사람의 자리 { x, y } · bossX = 보스를 그 자리에 둔다(걷지 않게) · full = 맞아도 체력을 채운다(눈 밖에 내내 있어도 죽지 않게 — 맞은 양은 신호로 센다)
local function run(room, heroes, seconds: number, events, keep, boss, bossX: number?, full: boolean?)
	for _ = 1, math.floor(seconds / DT + 0.5) do
		for _, p in heroes do
			if keep and keep[p.id] then
				p.x, p.y = keep[p.id][1], keep[p.id][2] or FLOOR
			end
			p.hp = if full then p.maxHp elseif p.alive then math.max(p.hp, 1) else p.hp
			p.invuln = math.max(0, p.invuln - DT) -- (영웅의 걸음(Hero.step)이 하는 일 — 맞은 뒤 무적 0.6초가 풀린다)
		end
		if boss then
			boss.rest = 99
			if bossX and (boss.state == "idle" or boss.state == "run") then
				boss.x = bossX
			end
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
local function pair(heroes, xa: number)
	local a, c
	for _, h in heroes do
		if h.x == xa then
			a = h
		else
			c = h
		end
	end
	return a, c
end

-- ---- ② 폭풍의 눈 ----
do
	local room, heroes, m = open(1, { 400, 700 })
	expect(m ~= nil and m.wing ~= nil, "검은 날개가 선다(기믹의 셈이 붙었다)")
	local inside, outside = pair(heroes, 400)
	m.wing.laneT = 999
	m.wing.eyeT = 0.05
	local keep = { [inside.id] = { 400 }, [outside.id] = { 700 } }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m, 500, true)
	local eye = find(ev, "eye")
	expect(eye ~= nil and m.state == "soar" and m.wing.eye ~= nil, "날개가 하늘로 솟는다 — 폭풍의 눈")
	expect(eye ~= nil and eye.r == G.eye.r and eye.t == G.eye.time, "눈의 반폭 · 시간이 화면에 간다")
	expect(Wing.immune(room, m), "솟은 동안은 맞지 않는다")
	eq(Wing.dmgIn(room, m, 100), 0, "솟은 동안 받는 피해 0")
	-- 눈을 400에 멈춰 둔다(떠도는 것은 아래에서 따로 본다)
	m.wing.eye.x, m.wing.eye.v = 400, 0
	ev = {}
	run(room, heroes, G.eye.time + 0.1, ev, keep, m, nil, true)
	local ticks = count(ev, "storm")
	local want = math.floor(G.eye.time / G.eye.tick + 1e-6)
	expect(ticks == want or ticks == want - 1, ("폭풍이 tick마다 친다(%d번 — 끝의 한 번은 걷히는 순간과 겹친다)"):format(ticks))
	eq(hurtOf(ev, inside.id), 0, "눈 안의 사람은 맞지 않는다")
	local per = math.floor(outside.maxHp * G.eye.dmg)
	expect(math.abs(hurtOf(ev, outside.id) - per * ticks) <= ticks * 2, ("눈 밖의 사람은 tick마다 최대 체력의 22%% — %d / %d x %d"):format(hurtOf(ev, outside.id), per, ticks))
	local cr = find(ev, "crash")
	expect(cr ~= nil and m.state == "crash" and math.abs(m.x - 400) <= 1, "폭풍이 걷히면 날개가 눈의 자리(400)로 떨어진다")
	local at = find(ev, "eyeAt")
	expect(at ~= nil and at.r == G.eye.r and at.lo ~= nil and at.hi ~= nil, "눈의 자리 신호에 반폭 · 방의 끝도 간다(다시 들어온 사람의 화면이 눈을 새로 그린다 — S719 점검)")
	-- 떨어지는 fall초는 화면 위에서 내려오는 중 — 맞지 않는다(S719 점검: 하늘에 그려진 날개가 맞았다)
	expect(Wing.immune(room, m), "떨어지는 동안(화면 위에서 내려오는 중)은 맞지 않는다")
	eq(Wing.dmgIn(room, m, 100), 0, "떨어지는 동안 받는 피해 0")
	run(room, heroes, G.eye.fall, nil, keep, m, nil, true)
	expect(m.state == "crash" and not Wing.immune(room, m), "바닥에 닿은 날개는 맞는다")
	eq(Wing.dmgIn(room, m, 100), math.floor(100 * G.eye.stagger.mul + 0.5), "휘청이는 동안 받는 피해 1.3배")
	ev = {}
	run(room, heroes, G.eye.fall + G.eye.stagger.time + 0.3, ev, keep, m, nil, true)
	expect(find(ev, "back") ~= nil and (m.state == "idle" or m.state == "run"), "휘청이 끝나면 다시 선다")
	expect(m.wing.eyeT > G.eye.every - 2, "다음 폭풍은 every초 뒤")
end
do
	-- 눈은 떠돈다(벽 안쪽에서 되돌아온다)
	local eye = { x = 100, v = -36, lo = 90, hi = 800 }
	Wing.drift(eye, 1)
	expect(eye.x > 90 and eye.v > 0, ("벽 앞에서 되돌아온다(%.1f · %d)"):format(eye.x, eye.v))
	local e2 = { x = 400, v = 36, lo = 90, hi = 800 }
	Wing.drift(e2, 2)
	expect(math.abs(e2.x - 472) < 0.01, "초당 36점으로 떠돈다")
end

-- ---- ③ 검은 깃 바람길 ----
do
	-- 깃이 꽂힌 사람(왼쪽)과 동료(오른쪽)가 갈라 섰다: 깃이 꽂힌 사람만 30%
	local room, heroes, m = open(2, { 300, 600 })
	local a, c = pair(heroes, 300)
	m.wing.eyeT = 999
	m.wing.laneT = 0.05
	local keep = { [a.id] = { 300 }, [c.id] = { 600 } }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m, 450, true)
	local ln = find(ev, "lane")
	expect(ln ~= nil and m.wing.lane ~= nil and ln.t == G.lane.time, "한 사람에게 검은 깃(5초)")
	m.wing.lane.id = a.id
	ev = {}
	run(room, heroes, G.lane.time + 0.2, ev, keep, m, 450, true)
	local gu = find(ev, "gust")
	expect(gu ~= nil and gu.side == -1 and gu.n == 1, "바람이 깃이 꽂힌 사람 쪽(왼쪽)으로 — 한 사람만 휩쓸렸다")
	local la = find(ev, "laneAt")
	expect(count(ev, "laneAt") >= 8 and la.hero == a.id and la.T == G.lane.time and la.t > 0 and la.t < G.lane.time, ("깃의 남은 초를 0.5초마다 다시 알린다(%d번 — 다시 들어온 사람의 화면이 깃을 새로 그린다 · S719 점검)"):format(count(ev, "laneAt")))
	expect(math.abs(hurtOf(ev, a.id) - math.floor(a.maxHp * G.lane.self)) <= 2, "깃이 꽂힌 사람은 최대 체력의 30%")
	eq(hurtOf(ev, c.id), 0, "반대쪽의 동료는 맞지 않는다")
	expect(m.wing.lane == nil and m.wing.laneT > G.lane.every - 1, "깃이 끝나고 다음 깃을 기다린다")
end
do
	-- 같은 쪽에 함께 서면: 깃 30% · 동료 70% / 높이 뜬 사람은 지나간다
	local room, heroes, m = open(3, { 300, 350, 380 })
	local a, mate, high
	for _, h in heroes do
		if h.x == 300 then
			a = h
		elseif h.x == 350 then
			mate = h
		else
			high = h
		end
	end
	m.wing.eyeT = 999
	m.wing.laneT = 0.05
	local keep = { [a.id] = { 300 }, [mate.id] = { 350 }, [high.id] = { 380, FLOOR - G.lane.up - 10 } }
	local ev = {}
	run(room, heroes, 0.2, ev, keep, m, 450, true)
	m.wing.lane.id = a.id
	ev = {}
	run(room, heroes, G.lane.time + 0.2, ev, keep, m, 450, true)
	local gu = find(ev, "gust")
	expect(gu ~= nil and gu.n == 2, "같은 쪽의 두 사람이 휩쓸렸다(높이 뜬 사람은 빼고)")
	expect(math.abs(hurtOf(ev, mate.id) - math.floor(mate.maxHp * G.lane.hit)) <= 2, "같은 쪽에 선 동료는 최대 체력의 70%")
	eq(hurtOf(ev, high.id), 0, "바람길 위(80점 넘게) 뜬 사람은 지나간다")
end
do
	-- 시간이 다 돼(또는 사라져) 보스를 치우면 폭풍 · 깃을 거두고 화면에 알린다(S719 점검: 폭풍 그림이 9초까지 남았다)
	local room, heroes, m = open(7, { 300, 600 })
	m.wing.laneT = 999
	m.wing.eyeT = 0.05
	run(room, heroes, 0.3, nil, nil, m, 450, true)
	expect(m.wing.eye ~= nil, "(폭풍이 일었다)")
	room:bossAway(m)
	local ev = room:step(heroes, DT)
	expect(find(ev, "calm") ~= nil and m.wing.eye == nil, "보스를 치우면 폭풍이 걷혔다고 알린다")
end
do
	-- 혼자면 깃이 없다
	local room, heroes, m = open(4, { 300 })
	m.wing.eyeT = 999
	m.wing.laneT = 0.05
	local ev = {}
	run(room, heroes, 1, ev, nil, m, 450, true)
	eq(find(ev, "lane"), nil, "혼자면 검은 깃이 없다")
end
do
	-- 깃의 쪽: 바로 밑이면 날개가 보는 쪽
	eq(Wing.sideOf(450, 450, -1), -1, "바로 밑이면 날개가 보는 쪽(왼쪽)")
	eq(Wing.sideOf(450, 451.5, -1), 1, "오른쪽")
	expect(Wing.inLane(450, FLOOR, -1, 80, { x = 455, y = FLOOR }) and not Wing.inLane(450, FLOOR, -1, 80, { x = 470, y = FLOOR }), "바람길은 가운데에서 그쪽으로 -10점부터")
end

-- ---- ④ 하드 ----
do
	local room, heroes, m = open(5, { 300, 320 }, "hard")
	m.wing.laneT = 999
	m.wing.eyeT = 0.05
	local ev = {}
	run(room, heroes, 0.2, ev, nil, m, 450, true)
	local eye = find(ev, "eye")
	expect(eye ~= nil and eye.r == G.hard.eye.r and m.wing.eye ~= nil and math.abs(m.wing.eye.v) == G.hard.eye.speed, ("하드: 눈이 좁고(%d) 빠르다(%d)"):format(G.hard.eye.r, G.hard.eye.speed))
	eq(Wing.part(room, m, "lane").every, G.hard.lane.every, "하드: 깃이 더 자주")
end

-- ---- ⑦ 어디에 서 있었든 피할 수 있다(2026-12-11 사용자 "피할수있게 패턴만들어야해") ----
--  폭풍의 눈: 사람들이 눈을 보고 곧장 달려간다(0.6초 뒤부터 · 달리기 92점/초 · 눈 안이면 눈의 가운데를 따라간다) → 폭풍 내내 한 번도 맞지 않는다
do
	local GAME = req("ReplicatedStorage/shared/lune/config/game")
	local cases = { { 37 }, { 859 }, { 37, 859 }, { 37, 120, 859 }, { 300, 859 }, { 37, 448 } }
	local worst = 0
	for _, mode in { "normal", "hard" } do
		for ci, xs in cases do
			for seed = 1, 6 do
				local room, heroes, m = open(100 + ci * 10 + seed, xs, if mode == "hard" then "hard" else nil)
				m.wing.laneT = 999
				m.wing.eyeT = 0.01
				local hurt, seen, wait = 0, false, 0
				for _ = 1, math.floor((G.eye.time + 1) / DT) do
					local e = m.wing.eye
					if e then
						seen = true
						wait += DT
					end
					for _, p in heroes do
						p.hp = p.maxHp
						p.invuln = math.max(0, p.invuln - DT)
						if e and wait > 0.6 then
							local d = e.x - p.x
							local step = GAME.RUN * DT
							p.x += if math.abs(d) <= step then d else (if d > 0 then step else -step)
						end
					end
					m.rest = 99
					for _, ev in room:step(heroes, DT) do
						if ev.type == "hurt" then
							hurt += ev.dmg
						end
					end
				end
				expect(seen, "(폭풍이 일었다)")
				if hurt > 0 then
					worst += 1
					expect(false, ("%s · 처음 자리 %s · 씨앗 %d: 눈으로 곧장 달려갔는데 %d 맞았다"):format(mode, table.concat(xs, ","), seed, hurt))
				end
			end
		end
	end
	eq(worst, 0, "방 끝 · 양 끝에 갈라 서 있어도 눈으로 곧장 달려가면 한 번도 맞지 않는다(노말 · 하드 · 여섯 가지 자리 · 씨앗 여섯)")
end
--  바람길 + 급강하: 급강하(예고 · 날아오는 중)에는 깃이 터지지 않고, 내려앉은 뒤 1.2초는 남는다
do
	local room, heroes, m = open(8, { 120, 700 })
	local a = pair(heroes, 120)
	m.wing.eyeT = 999
	m.wing.lane = { id = a.id, t = 0.2, sayT = 0.5 }
	local dive
	for i, p in def.story.patterns do
		if p.id == "dive" then
			dive = i
		end
	end
	room:bossBegin(m, dive, nil, a)
	expect(Wing.leapBusy(m), "(급강하 예고 중)")
	local gust, minT = nil, 99
	for _ = 1, math.floor(3 / DT) do
		for _, p in heroes do
			p.hp = p.maxHp
			p.invuln = 99 -- (급강하에 맞아 쓰러지면 깃이 걷힌다 — 여기서는 깃의 초만 본다)
		end
		for _, ev in room:step(heroes, DT) do
			if ev.type == "gim" and ev.k == "gust" then
				gust = ev
			end
		end
		if Wing.leapBusy(m) and m.wing.lane then
			minT = math.min(minT, m.wing.lane.t)
		end
		if not Wing.leapBusy(m) then
			break
		end
	end
	expect(gust == nil and m.wing.lane ~= nil and m.wing.lane.t >= 1.2 - 1e-6 and minT >= 1.2 - 1e-6, ("급강하가 끝날 때까지 깃이 터지지 않고 1.2초가 남는다(남은 %.2f초 · 바람길 %s · 가장 적게 남은 %.2f초)"):format(m.wing.lane and m.wing.lane.t or -1, tostring(gust ~= nil), minT))
end

-- ---- ⑤ 화면(client/lune/wingView.luau) ----
do
	local WingView = req("Client/lune/wingView")
	for name, t in WingView.TONES do
		expect(typeof(t.n) == "number" and typeof(t.l) == "number", "조각에 넘기는 색 묶음 " .. name .. "에 n · l이 있다")
	end
	local bad = {}
	local function strictStyle(_, c)
		if typeof(c) ~= "number" then
			table.insert(bad, tostring(c))
		end
	end
	local canvas = setmetatable({ style = strictStyle }, { __index = function() return function() end end })
	local adds, shards = {}, 0
	local function checkTone(tone, what: string)
		if typeof(tone) ~= "table" or typeof(tone.n) ~= "number" or typeof(tone.l) ~= "number" then
			table.insert(bad, what .. "의 색 묶음에 n · l이 없다")
		end
	end
	local fx = {
		add = function(life, fn) table.insert(adds, fn) end,
		shards = function(_, _, _, tone) shards += 1 checkTone(tone, "fx.shards") end,
		rise = function(_, _, _, tone) checkTone(tone, "fx.rise") end,
	}
	local boss = { id = 1, x = 450, dir = -1, info = { y = FLOOR }, def = def }
	local bv = { list = { { m = boss } }, fx = fx, sound = function() end }
	local floats = 0
	local sv = WingView.new(bv, {
		me = 7,
		words = G.words,
		span = function() return 40, 860 end,
		float = function() floats += 1 end,
		people = function() return { { id = 7, x = 300, y = FLOOR, me = true }, { id = 8, x = 600, y = FLOOR } } end,
	})
	local ok, err = pcall(function()
		local function drawAll()
			for _, fn in adds do
				fn(canvas, 0.5)
			end
		end
		WingView.event(sv, { k = "eye", mob = 1, t = 9, x = 400, v = 36, r = 40, lo = 80, hi = 820, rise = 1 })
		drawAll()
		WingView.event(sv, { k = "eyeAt", mob = 1, x = 410, v = 36, t = 8 })
		WingView.event(sv, { k = "storm", mob = 1, hit = { 7 }, x = 410 })
		drawAll()
		WingView.event(sv, { k = "crash", mob = 1, x = 410, t = 6.4, fall = 0.4 })
		WingView.event(sv, { k = "back", mob = 1 })
		WingView.event(sv, { k = "lane", mob = 1, hero = 7, t = 5, up = 80 })
		drawAll()
		WingView.event(sv, { k = "gust", mob = 1, hero = 7, side = -1, x = 450, n = 1 })
		WingView.event(sv, { k = "lane", mob = 1, hero = 8, t = 5, up = 80 })
		drawAll()
		WingView.event(sv, { k = "unlane", mob = 1 })
		drawAll()
	end)
	expect(ok, "신호를 모두 받아 그려도 오류가 없다 — " .. tostring(err))
	-- 폭풍 · 깃 중에 「일어나기」로 다시 들어왔다(화면이 새로 생겼다 — S719 점검): 다음 eyeAt · laneAt으로 눈 · 깃을 새로 그린다 · calm이면 지운다
	local sv2 = WingView.new(bv, { me = 7, words = G.words, span = function() return 40, 860 end, float = function() end, people = function() return {} end })
	local ok2, err2 = pcall(function()
		WingView.event(sv2, { k = "eyeAt", mob = 1, x = 410, v = 36, t = 5, r = 40, lo = 72, hi = 824 })
		expect(sv2.eye ~= nil and sv2.eye.r == 40 and sv2.eye.x == 410, "다시 들어온 화면: 눈의 자리 신호로 눈을 새로 그린다")
		WingView.event(sv2, { k = "calm", mob = 1 })
		expect(sv2.eye == nil, "폭풍이 걷혔다는 신호에 눈을 지운다")
		WingView.event(sv2, { k = "laneAt", mob = 1, hero = 8, t = 3, T = 5, up = 80 })
		expect(sv2.lane ~= nil and sv2.lane.hero == 8 and sv2.lane.t == 5, "다시 들어온 화면: 깃의 남은 초 신호로 깃 · 바람길을 새로 그린다")
		WingView.event(sv2, { k = "laneAt", mob = 1, hero = 8, t = 2.5, T = 5, up = 80 })
		expect(sv2.lane ~= nil and sv2.lane.t == 5, "같은 깃이면 남은 초만 맞춘다")
		for _, fn in adds do
			fn(canvas, 0.5)
		end
	end)
	expect(ok2, "다시 들어온 화면도 오류가 없다 — " .. tostring(err2))
	expect(#bad == 0, "빈 색이 그림판이나 조각에 가지 않는다 — " .. table.concat(bad, " · "))
	expect(shards >= 4 and floats >= 4, ("폭풍 · 추락 · 바람길의 조각이 튀고(%d) · 말이 뜬다(%d)"):format(shards, floats))
end

-- ---- ⑥ 떠 있는 몸 ----
do
	local function patIdx(id: string): number
		for i, p in def.story.patterns do
			if p.id == id then
				return i
			end
		end
		error("없는 패턴 " .. id)
	end
	-- 날아서 다가온다(서는 거리 keep 앞에서 멈춘다)
	local room, heroes, m = open(6, { 760 })
	m.wing.eyeT, m.wing.laneT = 999, 999
	local hero = heroes[next(heroes)]
	local x0 = m.x
	run(room, heroes, 2, nil, { [hero.id] = { 760 } }, m)
	expect(m.x > x0 + 40, ("쉬는 동안 날아 다가온다(%d → %d)"):format(x0, m.x))
	-- 급강하: 겨눈 사람의 자리에 내리꽂힌다
	room, heroes, m = open(7, { 300 })
	m.wing.eyeT, m.wing.laneT = 999, 999
	hero = heroes[next(heroes)]
	m.x, m.rest = 650, 0
	room:bossStart(m, patIdx("dive"), hero)
	local landed = nil
	for _ = 1, math.floor(3.5 / DT) do
		hero.x, hero.y = 300, FLOOR
		hero.hp = hero.maxHp
		room:step(heroes, DT)
		if m.landed and landed == nil then
			landed = m.x
		end
	end
	expect(landed ~= nil and math.abs(landed - 300) <= 2, ("급강하는 겨눈 사람의 자리(300)에 내리꽂힌다 — %s"):format(tostring(landed)))
	-- 솟는 높이: 솟음 = rise초에 SOAR_UP까지 · 추락 = fall초에 바닥까지
	eq(BossPat.soarAlt("soar", 0, G.eye.rise, G.eye.fall), 0, "솟기 시작 = 바닥")
	eq(BossPat.soarAlt("soar", G.eye.rise, G.eye.rise, G.eye.fall), BossPat.SOAR_UP, "rise초 뒤 = 화면 위(240)")
	eq(BossPat.soarAlt("crash", 0, G.eye.rise, G.eye.fall), BossPat.SOAR_UP, "떨어지기 시작 = 화면 위")
	eq(BossPat.soarAlt("crash", G.eye.fall, G.eye.rise, G.eye.fall), 0, "fall초 뒤 = 바닥(휘청)")
	-- 그림: 솟음 = 박차고 오르는 장 한 번 → 날갯짓을 되풀이 · 추락 = 떨어지는 장 한 번 → 늘어진 장을 되풀이
	local clips = char.clips
	local function frameAt(state: string, t: number): (string, number)
		local clip, f = BossFx.body(state, nil, t, t, clips, A, nil, nil)
		return clip, f
	end
	local c1, f1 = frameAt("soar", 0)
	local c2, f2 = frameAt("soar", 30)
	expect(c1 == "soar" and f1 == 1, "솟음은 첫 장부터")
	expect(c2 == "soar" and f2 >= A.loops.soar[1] and f2 <= A.loops.soar[2], ("오래 솟아 있으면 날갯짓 구간을 되풀이(%d — %d ~ %d)"):format(f2, A.loops.soar[1], A.loops.soar[2]))
	local c3, f3 = frameAt("crash", 30)
	expect(c3 == "crash" and f3 >= A.loops.crash[1] and f3 <= A.loops.crash[2], ("오래 휘청이면 늘어진 구간을 되풀이(%d)"):format(f3))
end
