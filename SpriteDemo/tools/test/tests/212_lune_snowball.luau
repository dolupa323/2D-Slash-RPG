-- 「달의 계승자」 — 마을 눈싸움(2026-11-28 사용자: "마을에서 눈 주워서 던저서 플레이어끼리 맞추고 데미지 1 입고 눈싸움하는 그런 재미있는 요소도 만들어줘 눈집어서 던지는 눈싸움").
--  보는 것:
--   ① 자료 · 곳(마을 집 밖만) · 때(겨울 이벤트 동안)
--   ② 포물선 · 맞음(앞의 사람은 맞고 · 뒤 · 멀리 위의 사람은 맞지 않는다)
--   ③ 서버(modules/snowFight.luau): 뭉치기(max · 사이) · 던지기(든 것이 없으면 안 된다 · 사이) · 맞으면 1의 피해(1 아래로는 안 내려간다) · Hurt · SnowHit · 맞힌 수 · 100번째에 칭호 ·
--      사냥터 · 이벤트 밖에서는 아무 일도 없다 · 맵을 옮기면 든 것이 없다 · 그새 비키면 맞지 않는다
--   ④ 저장(acct.wn.snow) ⑤ 화면: 던지기로 바뀌는 기술의 갈래
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local Snow = req("ReplicatedStorage/shared/lune/sim/snowball")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local D = Snow.DATA
local TOWN = SCENES.start
local IN = Winter.FROM + 2 * 86400 -- 겨울 이벤트 사흘째

-- ① 자료 · 곳 · 때
do
	expect(D.max >= 1 and D.scoop > 0 and D.gap > 0 and D.life > 0 and D.dmg == 1, "눈덩이의 수 · 사이 · 날아가는 때 · 피해 1(사용자)")
	expect(Titles.def(D.title) ~= nil, "칭호 「눈싸움 대장」이 있다")
	expect(Snow.place(TOWN), "첫 마을은 눈싸움을 하는 곳")
	local indoor, hunt = nil, nil
	for key, sc in SCENES.scenes do
		if sc.indoor and not indoor then
			indoor = key
		end
		if not SCENES.homes[key] and #(sc.mobs or {}) > 0 and not hunt then
			hunt = key
		end
	end
	expect(indoor ~= nil and not Snow.place(indoor), "집 안은 아니다 " .. tostring(indoor))
	expect(hunt ~= nil and not Snow.place(hunt), "사냥터는 아니다 " .. tostring(hunt))
	expect(Snow.place(TOWN .. "#3"), "파티마다의 방도 그 장면으로 본다")
	expect(Snow.on(TOWN, IN) and not Snow.on(TOWN, Winter.FROM - 60) and not Snow.on(TOWN, Winter.END + 60), "겨울 이벤트 동안만")
end

-- ② 포물선 · 맞음
do
	local x0, y0 = Snow.hand(100, 200, 1)
	expect(x0 > 100 and y0 < 200, "손은 앞 · 위")
	local x1, y1 = Snow.at(x0, y0, 1, 0.1)
	expect(x1 > x0 and y1 < y0, "처음에는 앞 · 위로")
	local _, y2 = Snow.at(x0, y0, 1, D.life)
	expect(y2 > y0, "끝에는 떨어진다")
	local id, t, bx = Snow.hit(x0, y0, 1, { { id = "front", x = 160, y = 200 } })
	expect(id == "front" and t > 0 and t < D.life and math.abs(bx - 160) <= D.hitW, "앞(60도트)의 사람이 맞는다")
	eq(Snow.hit(x0, y0, 1, { { id = "back", x = 40, y = 200 } }), nil, "뒤의 사람은 맞지 않는다")
	eq(Snow.hit(x0, y0, 1, { { id = "up", x = 160, y = 60 } }), nil, "멀리 위의 사람은 맞지 않는다")
	local idL = Snow.hit(Snow.hand(100, 200, -1), select(2, Snow.hand(100, 200, -1)), -1, { { id = "left", x = 40, y = 200 } })
	eq(idL, "left", "왼쪽을 보면 왼쪽으로")
	local near = Snow.hit(x0, y0, 1, { { id = "far", x = 200, y = 200 }, { id = "near", x = 150, y = 200 } })
	eq(near, "near", "가까운 사람이 먼저 맞는다")
end

-- ③ 서버
do
	local SF = req("ServerScriptService/server/lune/modules/snowFight")
	local clock = 0
	Winter.clock = function() return IN end
	local function player(id)
		return { UserId = id }
	end
	local function session(id, x, y, scene)
		local h = Hero.new(id, "axion")
		h.alive, h.x, h.y, h.hp = true, x, y, 50
		return { player = player(id), scene = scene or TOWN, hero = h, acct = { wn = Winter.new() } }
	end
	local a, b = session(1, 100, 200), session(2, 160, 200)
	local sessions = { [a.player] = a, [b.player] = b }
	local fired, room, titled = {}, {}, {}
	local deps = {
		sessions = sessions,
		now = true, -- (기다리지 않고 바로 맞는다)
		clock = function() return clock end,
		fire = function(name, p, ...) table.insert(fired, { name = name, p = p, args = { ... } }) end,
		toRoom = function(scene, name, ...) table.insert(room, { scene = scene, name = name, args = { ... } }) end,
		title = function(s, id) table.insert(titled, id); Titles.give(s.hero, id) end,
	}
	local function lastHave(p)
		local n = nil
		for _, f in fired do
			if f.name == "SnowHave" and f.p == p then
				n = f.args[1]
			end
		end
		return n
	end
	-- 든 것이 없으면 던지지 못한다
	SF.on(a, "throw", 1, deps)
	expect(#room == 0, "든 눈덩이가 없으면 날아가지 않는다")
	-- 뭉치기: 사이가 지나야 하나 더 · max까지
	SF.on(a, "scoop", 1, deps)
	eq(lastHave(a.player), 1, "뭉치면 하나")
	SF.on(a, "scoop", 1, deps)
	eq(lastHave(a.player), 1, "사이가 지나지 않으면 더 뭉쳐지지 않는다")
	for _ = 1, D.max + 3 do
		clock += D.scoop
		SF.on(a, "scoop", 1, deps)
	end
	eq(lastHave(a.player), D.max, "max까지만")
	-- 던지기: 앞의 사람이 맞는다
	clock += 1
	table.clear(fired)
	SF.on(a, "throw", 1, deps)
	local fly, hit = nil, nil
	for _, r in room do
		if r.name == "SnowFly" then
			fly = r
		elseif r.name == "SnowHit" then
			hit = r
		end
	end
	expect(fly ~= nil and fly.args[1] == TOWN and fly.args[2] == 1 and fly.args[5] == 1, "같은 맵의 모두에게 SnowFly(장면 · 던진 사람 · 보는 쪽)")
	expect(hit ~= nil and hit.args[2] == 2 and hit.args[5] == 1 and hit.args[6] == 1, "SnowHit(맞은 사람 · 피해 1 · 던진 사람)")
	eq(b.hero.hp, 49, "맞은 사람의 체력 -1")
	local hurt = nil
	for _, f in fired do
		if f.name == "Hurt" and f.p == b.player then
			hurt = f.args[1]
		end
	end
	expect(hurt ~= nil and hurt.dmg == 1 and hurt.hp == 49 and hurt.dead == false, "맞은 사람에게 Hurt(붉은 1 · 깜박임)")
	eq(a.acct.wn.snow, 1, "맞힌 수를 계정이 센다")
	eq(lastHave(a.player), D.max - 1, "하나 줄었다")
	-- 사이가 지나지 않으면 또 던지지 못한다
	local nRoom = #room
	SF.on(a, "throw", 1, deps)
	eq(#room, nRoom, "gap 안에는 또 던지지 못한다")
	-- 체력 1은 1 그대로(쓰러지지 않는다)
	b.hero.hp = 1
	clock += 1
	SF.on(a, "throw", 1, deps)
	eq(b.hero.hp, 1, "체력이 1이면 그대로 — 쓰러지지 않는다")
	-- 뒤로 던지면 맞지 않는다
	clock += 1
	local hits = a.acct.wn.snow
	SF.on(a, "throw", -1, deps)
	eq(a.acct.wn.snow, hits, "뒤로 던지면 맞지 않는다")
	-- 100번째에 칭호
	a.acct.wn.snow = D.titleAt - 1
	clock += 1
	SF.on(a, "throw", 1, deps)
	expect(#titled == 1 and titled[1] == D.title and a.hero.titles and a.hero.titles[D.title], "100번째에 칭호 「눈싸움 대장」")
	-- 100번을 넘긴 계정의 다른 캐릭터(2026-12-12 S732 — 제보 「본캐에선 안얻어지네요」): 그 캐릭터로 한 번 맞히면 받는다 · 받은 캐릭터는 다시 받지 않는다
	local main, oldTitles = a.hero, a.hero.titles
	titled = {}
	a.hero.titles = {}
	a.acct.wn.snow = D.titleAt + 30
	clock += 1
	SF.on(a, "throw", 1, deps)
	expect(a.hero.titles[D.title] ~= nil, "100번을 채운 계정의 다른 캐릭터도 한 번 맞히면 칭호를 받는다")
	eq(Titles.give(a.hero, D.title), false, "가진 캐릭터는 다시 받지 않는다")
	main.titles = oldTitles
	-- 그새 비키면 맞지 않는다(늦게 닿는 셈 — deps.now 없이 task.delay를 바로 부른다)
	local depsLate = table.clone(deps)
	depsLate.now = nil
	local wasDelay = task.delay
	local pending = nil
	task.delay = function(_, fn) pending = fn end
	clock += 1
	b.hero.hp = 30
	SF.on(a, "throw", 1, depsLate)
	b.hero.x = 400 -- 비켰다
	if pending then
		pending()
	end
	task.delay = wasDelay
	eq(b.hero.hp, 30, "눈덩이가 닿기 전에 비키면 맞지 않는다")
	b.hero.x = 160
	-- 맵을 옮기면 든 것이 없다
	a.scene = TOWN .. "#2"
	clock += 1
	local before = #room
	SF.on(a, "throw", 1, deps)
	eq(#room, before, "다른 맵으로 옮기면 든 눈덩이가 없다")
	a.scene = TOWN
	-- 사냥터 · 이벤트 밖
	local h2 = session(3, 100, 200, "hunt")
	SF.on(h2, "scoop", 1, deps)
	eq(lastHave(h2.player), nil, "사냥터에서는 뭉쳐지지 않는다")
	Winter.clock = function() return Winter.END + 3600 end
	clock += 1
	SF.on(a, "scoop", 1, deps)
	local after = lastHave(a.player)
	Winter.clock = os.time
	expect(after ~= nil, "(앞에서 받은 수)")
	local h3 = session(4, 100, 200)
	Winter.clock = function() return Winter.END + 3600 end
	SF.on(h3, "scoop", 1, deps)
	eq(lastHave(h3.player), nil, "이벤트가 끝나면 뭉쳐지지 않는다")
	Winter.clock = os.time
end

-- ④ 저장
do
	local t = Winter.new()
	t.snow = 37
	eq(Winter.unpack(Winter.pack(t)).snow, 37, "맞힌 수를 저장한다")
	eq(Winter.unpack({ id = Winter.DATA.id, snow = -5 }).snow, 0, "이상한 수는 0")
end

-- ⑤ 화면: 던지기로 바뀌는 기술의 갈래
do
	local SFC = req("Client/lune/snowFight")
	local attack, move, buff = nil, nil, nil
	for _, list in { COMBAT.skills, COMBAT.cast } do
		for id, def in list do
			if def.type == "mob" and not attack then
				attack = id
			elseif def.type == "move" and not move then
				move = id
			elseif (def.type == "buff" or def.type == "party") and not buff then
				buff = id
			end
		end
	end
	expect(attack ~= nil and SFC.isAttack(attack), "사냥기는 던지기로 바뀐다 " .. tostring(attack))
	expect(move ~= nil and not SFC.isAttack(move), "이동기는 그대로 " .. tostring(move))
	expect(buff == nil or not SFC.isAttack(buff), "버프는 그대로 " .. tostring(buff))
	for _, kind in { "move", "buff", "party", "heal", "guard", "install", "summon", "form", "burst" } do
		expect(SFC.ATTACK[kind] == nil, "던지기로 바뀌지 않는 갈래 " .. kind)
	end
	local _ = Hero
end
