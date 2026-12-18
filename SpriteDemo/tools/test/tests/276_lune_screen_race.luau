-- 「달의 계승자」 — 2026-12-12 S735에서 고친 것들을 하나씩 일부러 일으킨다(진짜 화면 코드 + 진짜 서버 코드 — tools/test/screen_game.luau)
--  ① 잇달아 두 번 옮겨져도 화면과 서버가 같은 맵에 있다(두 번째가 언제 오든)
--  ② 달빛 상점에 들어가려는 사이 · 안에 있는 동안 옮겨져도 상점과 맵이 겹치지 않는다(상점 안이면 서버도 상점 안 · 아니면 걷는다)
--  ③ 맵을 옮겨도 무니의 달의 위상 · 가호의 버블이 화면에서 사라지지 않는다
--  ④ 보스의 방에 들어서면 파티 찾기 창이 닫힌다
--  ⑤ 막이 닫히는 사이에 먼저 온 명단의 사람이 새 맵에 보인다
--  ⑥ 간이 포탈로 옮기는 사이에 맵이 바뀌어도 화면이 새 맵이다
--  ⑦ 쓰러진 동안 길드 초대에 답하면 초대 상자가 남는다
--  ⑧ 길드 보스를 치다 캐릭터 고르기로 나가도 기록이 남는다 · 캐릭터를 바꾸면 앞 캐릭터의 것이 남지 않는다
--  ⑨ 눈싸움 판 도중에 다시 들어온 사람도 점수 소식을 받는다
--  ⑩ 루나로 사는 중에는 재화를 쓰는 물약 요청을 받지 않는다
--  ⑪ 바람개비 마을에서 길찾기를 켜고 화면의 화살표대로만 키를 눌러 가면 문에 닿는다(바람 기둥 · 날개 발판 — 2026-12-13 S740)
--  ⑫ 튀는 구름에서 40초를 튀어도 서버가 몸을 끌어내리지 않는다 · ↓를 누르고 있어도 튄다 · 꺼내 둔 펫은 튀지 않는다 · 다른 맵에 들어서면 구름 소리가 나지 않는다(2026-12-13 S741)
--  ⑬ 걷다가 보스에게 끌려가면 끌려간 자리에 있다(도로 튕겨 나오지 않는다 — 2026-12-13 S743)
--  ⑭ 주울 수 없는 것(남이 떨군 것 · 파티원의 퀘스트 물건 · 가득 찬 가방에 못 넣는 장비)에 펫이 달려가지 않는다 · Z 키는 그 뒤의 달돈을 줍는다 · 폰의 단추는 곁의 문 · 주민이 먼저다(2026-12-13 S743)
--  ⑮ 퀘스트를 받는 마지막 장에서 ↑를 쉬지 않고 눌러도 같은 퀘스트를 다시 권하지 않는다(서버의 답이 오기 전 — 2026-12-13 S744 디버그 AI가 찾음)
--  ⑯ 들를 맵에 선 채로 받은 퀘스트는 받자마자 「들르기」가 된다(백석 대광장의 가람이 주는 「수문 너머」 — 2026-12-13 S745 디버그 AI가 찾음)
--  ⑰ 맵을 옮기는 막이 닫히는 사이에 탈것에 타도 새 맵에서 화면 · 서버 둘 다 탄 채다(2026-12-14 S749 — 길게 마구 누르는 시험 275가 찾음)
--  ⑱ 스킬 창의 「초기화」를 한 번 누르고 3초 안에 창을 닫아도 부서진 창의 틀에 단추를 붙이지 않는다(2026-12-14 S749 — 같은 시험이 찾음)
--  ⑲ PC 최대화 창 1916x1010을 5배로 키우고 둘레를 잘라도 화면 틀은 보이는 판 안 · 내 이름표는 영웅에 붙는다(2026-12-18 S798h 「(다)」)
local g = SCREEN_GAME({ seed = 276, who = "mooni", levels = { mooni = 120, riven = 150 } })
local rig, state, World, SCENES, Weekly, Windows, Stage, Input = g.rig, g.state, g.World, g.SCENES, g.Weekly, g.Windows, g.Stage, g.Input
local session = g.session
local CashShop = g.creq("Client/lune/cashShop")
local Curtain = g.creq("Client/lune/curtain")
local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
local ME = rig.player
local FIELD = "r3d2" -- 사냥터
expect(SCENES.scenes[FIELD] ~= nil and SCENES.scenes.town ~= nil, "옮겨 다닐 맵이 있다")

local function base(key): string
	return (string.gsub(tostring(key), "#.*$", ""))
end
local function walks(): boolean
	rig.upAll()
	rig.run(0.3)
	for _, dir in { "right", "left" } do
		local x0 = state.body.x
		rig.key(Input.BIND[dir].Name, true)
		rig.run(0.7)
		rig.key(Input.BIND[dir].Name, false)
		if math.abs(state.body.x - x0) > 8 then
			return true
		end
	end
	return false
end
local function settle()
	rig.run(5)
end
local function same(label: string)
	local s = session()
	expect(base(state.sceneKey) == base(s.scene), ("%s: 같은 맵(화면 %s · 서버 %s)"):format(label, tostring(state.sceneKey), tostring(s.scene)))
	expect(CashShop.isOpen() == (s.shop ~= nil and s.shop ~= false), ("%s: 상점 안이 같다(화면 %s · 서버 %s)"):format(label, tostring(CashShop.isOpen()), tostring(s.shop)))
	expect(not Curtain.covered(), label .. ": 막이 걷혔다")
	if CashShop.isOpen() then
		expect(state.busy == true and Stage.view.Visible == false, label .. ": 상점 안에서는 게임 화면이 숨고 캐릭터가 멈춰 있다")
	else
		expect(Stage.view.Visible == true, label .. ": 게임 화면이 보인다")
		expect(walks(), label .. ": 걷는다")
	end
end
local function leaveShop()
	if CashShop.isOpen() then
		rig.ctask.spawn(CashShop.leave, state.shopCtx)
		settle()
	end
end
settle()
World.jump(ME, FIELD)
settle()
expect(base(session().scene) == FIELD and base(state.sceneKey) == FIELD, "사냥터로 옮긴다")

-- ① 잇달아 두 번 옮긴다
for _, ping in { 0.033, 0.2 } do
	rig.ping = ping
	for _, gap in { 0.05, 0.35, 0.45, 0.7 } do
		World.jump(ME, FIELD)
		rig.run(gap)
		World.jump(ME, "town")
		settle()
		same(("두 번 옮기기 %.2f초 뒤(오가는 데 %.2f초)"):format(gap, ping))
	end
end

-- ② 달빛 상점과 맵 옮기기
World.jump(ME, "town")
settle()
for _, ping in { 0.033, 0.2 } do
	rig.ping = ping
	for _, to in { "town", FIELD } do
		for _, gap in { -0.2, -0.05, 0.1, 0.3, 0.6, 2.5 } do -- (빼기 = 옮기는 것이 먼저)
			World.jump(ME, "town")
			settle()
			if gap < 0 then
				World.jump(ME, to)
				rig.run(-gap)
				rig.ctask.spawn(state.openWin, "cash")
			else
				rig.ctask.spawn(state.openWin, "cash")
				rig.run(gap)
				World.jump(ME, to)
			end
			settle()
			same(("상점 · %s로 %.2f초(오가는 데 %.2f초)"):format(to, gap, ping))
			leaveShop()
			same("나온 뒤")
		end
	end
end
rig.ping = 0.033
-- (들어가는 것 자체는 그대로 된다)
World.jump(ME, "town")
settle()
rig.ctask.spawn(state.openWin, "cash")
settle()
expect(CashShop.isOpen() and session().shop ~= nil, "달빛 상점에 들어간다")
leaveShop()
expect(not CashShop.isOpen() and session().shop == nil, "달빛 상점에서 나온다")
same("상점에서 나온 뒤")

-- ③ 무니의 달의 위상 · 가호의 버블
do
	local h = session().hero
	h.kit.phase, h.kit.phaseT = 2, -60 -- (찬 달은 얼마 뒤 저절로 빈다 — 재는 동안 비지 않게)
	World.jump(ME, FIELD)
	settle()
	expect(state.me.kit and state.me.kit.phase == 2, "서버가 달의 위상 2를 보낸다(지금 " .. tostring(state.me.kit and state.me.kit.phase) .. ")")
	expect(state.actor.g.s.orbs == 2, "맵을 옮긴 뒤에도 화면의 달의 위상이 2다(지금 " .. tostring(state.actor.g.s.orbs) .. ")")
end

-- ④ 보스의 방 — 파티 찾기 창
do
	World.jump(ME, "town")
	settle()
	rig.ctask.spawn(Windows.open, "finder", nil, true)
	rig.run(0.6)
	expect(Windows.isOpen("finder"), "파티 찾기 창이 열려 있다")
	World.enterWeekly({ session() }, Weekly.DATA.bosses[1], "normal", true)
	settle()
	expect(World.room(session().scene).weekly ~= nil, "보스의 방에 들어왔다")
	expect(not Windows.isOpen("finder"), "보스의 방에 들어서면 파티 찾기 창이 닫힌다")
	World.jump(ME, "town")
	settle()
end

-- ⑤ 막이 닫히는 사이에 먼저 온 명단
do
	local o = g.addOther(900201, "reaper", "짝")
	World.jump(o.p, FIELD)
	World.jump(ME, "town")
	settle()
	World.jump(ME, FIELD)
	settle()
	local oid = World.session(o.p).hero.id
	expect(state.others.list[oid] ~= nil, "같은 맵의 사람이 보인다")
	World.jump(o.p, "town")
	World.jump(ME, "town")
	settle()
	World.jump(o.p, "town") -- (다른 사람은 이미 마을에)
	World.jump(ME, FIELD)
	rig.run(0.06) -- 화면은 막을 치는 중이다
	World.jump(o.p, FIELD) -- 그 사이에 그 사람이 들어왔다
	settle()
	expect(base(state.sceneKey) == FIELD and state.others.list[oid] ~= nil, "막이 닫히는 사이에 들어온 사람도 보인다")
	World.jump(o.p, "town")
	rig.run(1)
end

-- ⑪ 막이 닫히는 사이에 먼저 온 새 맵의 소식: 떨어진 것이 생기고 사라진 것
do
	local Room = g.sreq("ReplicatedStorage/shared/lune/sim/room")
	World.jump(ME, "town")
	settle()
	World.jump(ME, FIELD)
	local room = World.room(session().scene)
	settle()
	World.jump(ME, "town")
	settle()
	local function coin(id: number)
		return { id = id, kind = "coin", amount = 5, x = 120, y = 100, owner = g.UID, born = room.time }
	end
	local old, new = coin(990001), coin(990002)
	table.insert(room.drops, old) -- 들어갈 때 이미 있던 것
	World.jump(ME, FIELD)
	expect(World.room(session().scene) == room, "같은 방으로 들어갔다")
	rig.run(0.05)
	table.remove(room.drops, table.find(room.drops, old))
	Net.FireClient("DropGone", ME, old.id, nil, 0) -- 그 사이에 사라졌다
	table.insert(room.drops, new)
	Net.FireClient("DropAdd", ME, Room.dropView(new)) -- 그 사이에 떨어졌다
	settle()
	expect(state.fx.drops[old.id] == nil, "막이 닫히는 사이에 사라진 것이 바닥에 남지 않는다")
	expect(state.fx.drops[new.id] ~= nil, "막이 닫히는 사이에 떨어진 것이 보인다")
	table.remove(room.drops, table.find(room.drops, new))
end

-- ⑥ 간이 포탈 · 맵 옮기기
for _, gap in { 0.03, 0.08, 0.15, 0.3 } do
	World.jump(ME, "town")
	settle()
	Net.FireClient("Warp", ME, session().hero.x + 60, session().hero.y, true)
	rig.run(gap)
	World.jump(ME, FIELD)
	settle()
	same(("간이 포탈 %.2f초 뒤에 맵이 바뀌었다"):format(gap))
end

-- ⑦ 쓰러진 동안의 길드 초대
do
	World.jump(ME, "town")
	settle()
	local Ask = g.creq("Client/lune/guildAsk")
	Net.FireClient("GuildAsk", ME, { name = "짝1", guild = "달빛모임" })
	rig.run(0.5)
	expect(Ask.prompt ~= nil, "길드 초대 상자가 떴다")
	state.dead = true
	local b = g.findButton("GuildAsk") and g.findButton("Accept")
	if b then
		rig.press(b.x, b.y)
		rig.run(0.5)
	end
	expect(b ~= nil and Ask.prompt ~= nil, "쓰러진 동안 누르면 상자가 남는다")
	state.dead = false
	b = g.findButton("GuildAsk") and g.findButton("Decline")
	if b then
		rig.press(b.x, b.y)
		rig.run(0.5)
	end
	expect(b ~= nil and Ask.prompt == nil, "일어나서 누르면 답하고 걷힌다")
end

-- ⑨ 눈싸움: 판 도중에 다시 들어온 사람
do
	local Snow = g.sreq("ReplicatedStorage/shared/lune/sim/snowball")
	local Winter = g.sreq("ReplicatedStorage/shared/lune/sim/winter")
	local Fight = g.sreq("ServerScriptService/server/lune/modules/snowFight")
	local at, scene = nil, nil
	for k = 0, 4 * 3600, 20 do
		local t = Winter.clock() + k
		if Winter.on(t) and Snow.matchAt(t) then
			at = at or t
		end
	end
	for key in SCENES.scenes do
		if Snow.matchScene(key) and (scene == nil or key < scene) then
			scene = key
		end
	end
	expect(at ~= nil and scene ~= nil, "눈싸움 한 판의 때와 마을")
	local told = {}
	local deps = { fire = function(_name, p)
		told[p] = (told[p] or 0) + 1
	end }
	local function person(uid: number)
		return { scene = scene, player = { UserId = uid } }
	end
	local a, b = person(1), person(2)
	Fight.matchHit(a, b, at, deps)
	local back = person(2) -- 나갔다 다시 들어왔다: 세션도 플레이어도 새것
	Fight.matchHit(back, a, at, deps)
	told = {}
	Fight.matchHit(a, back, at, deps)
	expect((told[back.player] or 0) == 1 and told[b.player] == nil, "다시 들어온 사람이 점수 소식을 받는다(앞 접속이 아니라)")
	Fight.matches[scene] = nil
end

-- ⑩ 루나로 사는 중
do
	local s = session()
	s.lunaBusy, s.lunaSeen = true, os.clock()
	local money = s.hero.money
	local Items = g.sreq("ReplicatedStorage/shared/lune/sim/items")
	local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
	local paid = nil
	for _, it in Items.data.GOODS do
		if it.paid and it.kind == "bmMoney" then
			paid = paid or it
		end
	end
	expect(paid ~= nil, "달빛 주머니가 있다")
	-- (2026-12-18 S799: 앞의 화면 시험이 캐시 물건을 종류마다 넣어 소비 40칸이 찼다 — 의자 상자 · 선택 상자 · 의자 4종이 더해진 뒤. 넣을 한 칸을 비운다)
	if Bag.room(s.hero, paid.id) < 1 then
		s.hero.use[Bag.size(s.hero)] = nil
	end
	expect(Bag.give(s.hero, paid.id, 1) == true, "달빛 주머니를 가방에 넣었다")
	rig.from(ME, "Potion", paid.id)
	rig.run(0.5)
	expect(s.hero.money == money and Bag.count(s.hero, paid.id) >= 1, "루나로 사는 중(보관함을 저장하는 사이)에는 달빛 주머니가 열리지 않는다")
	s.lunaBusy, s.lunaSeen = nil, nil
	rig.from(ME, "Potion", paid.id)
	rig.run(0.5)
	expect(s.hero.money > money, "끝나면 열린다")
end

-- ⑧ 길드 보스를 치다 캐릭터 고르기로 나갔다 다른 캐릭터로
do
	expect(g.makeGuild("시험길드"), "길드를 만들었다")
	rig.from(ME, "GuildWar", "enter")
	settle()
	local s = session()
	expect(s.gbRun ~= nil and base(s.scene) == "in_gboss", "길드 보스의 방에 들어왔다 " .. tostring(s.scene))
	local War = g.sreq("ServerScriptService/server/lune/modules/guildWar")
	local finish, wrote = War.finish, nil
	War.finish = function(who, sum)
		if who == s then
			wrote = sum
		end
		return finish(who, sum)
	end
	local room = World.room(s.scene)
	if room.gb then
		room.gb.sum = 123456
	end
	state.bossSeen, state.seqRun, state.skillBuf = { x = true }, { list = {}, i = 1, t = 0 }, { id = "x", at = 0 }
	rig.ctask.spawn(state.toSelect)
	rig.run(3)
	War.finish = finish
	expect(g.atTitle(), "캐릭터 고르기 화면")
	expect(wrote ~= nil and wrote >= 123456, "치던 길드 보스의 기록이 남는다(" .. tostring(wrote) .. ")")
	expect(g.enterAs("riven"), "리븐으로 들어왔다")
	settle()
	expect(session().hero.class == "riven" and (state.bossSeen == nil or state.bossSeen.x == nil) and state.seqRun == nil and state.skillBuf == nil, "앞 캐릭터의 시퀀스 · 눌러 둔 기술 · 보스 알림 기억이 남지 않는다")
	same("캐릭터를 바꾼 뒤")
end

-- ⑪ 바람개비 마을의 길찾기: 화면(boot)이 띄운 화살표대로만 키를 누른다
do
	rig.ping = 0.033
	leaveShop()
	for _, go in { "r10_fame", "r10b1", "r10c0", "r10a1" } do
		World.jump(ME, "r10t")
		settle()
		expect(base(state.sceneKey) == "r10t", "바람개비 마을로 옮긴다")
		local door = nil
		for _, p in SCENES.scenes.r10t.portals do
			door = if p.to == go then p else door
		end
		rig.upAll()
		state.navi, state.naviDir = "map:" .. go, nil
		local held, reached, seen, wait = nil, false, {}, 0
		local K = Input.BIND
		local t = 0
		while t < 40 and not reached and base(state.sceneKey) == "r10t" do
			local dir = state.naviDir
			seen[tostring(dir)] = true
			local want = if dir == "left" or dir == "right" then dir else nil
			if want ~= held then
				if held then
					rig.key(K[held].Name, false)
				end
				if want then
					rig.key(K[want].Name, true)
				end
				held = want
			end
			wait = if state.body.ground then wait + 1 else 0
			if not want and wait >= 5 then
				wait = 0
				if dir == "up" then
					rig.key(K.jump.Name, true)
					rig.run(0.03)
					rig.key(K.jump.Name, false)
				elseif dir == "down" then
					rig.key(K.down.Name, true)
					rig.key(K.jump.Name, true)
					rig.run(0.05)
					rig.key(K.jump.Name, false)
					rig.key(K.down.Name, false)
				elseif dir == "enter" then
					if math.abs(state.body.x - door.x) <= 20 and math.abs(state.body.y - door.y) < 2 then
						reached = true
					else
						rig.key(K.up.Name, true)
						rig.run(0.05)
						rig.key(K.up.Name, false)
					end
				end
			end
			rig.run(0.05)
			t += 0.05
		end
		rig.upAll()
		local list = {}
		for d in seen do
			table.insert(list, d)
		end
		table.sort(list)
		expect(reached, ("바람개비 마을 → 문 %s: 화살표대로 가면 닿는다(%.1f초 · 지금 (%d, %d) · 본 화살표 %s)"):format(go, t, state.body.x, state.body.y, table.concat(list, " ")))
		print(("[화면의 길찾기] 바람개비 마을 → %s: %.1f초 · 본 화살표 %s"):format(go, t, table.concat(list, " ")))
		state.navi = nil
	end
end

-- ⑫ 튀는 구름에서 오래 튄다
--  (전에는 밟는 그 걸음에 다시 떠서 「땅을 디뎠다」는 보고가 가지 않아, 8초가 지나면 서버가 「공중에 떠 있다」로 읽고 구름으로 끌어내렸다 — 800초에 다섯 번)
do
	World.jump(ME, "r10t")
	settle()
	local pulled = 0
	local fire0 = Net.FireClient
	Net.FireClient = function(name, player, ...)
		pulled += if name == "Warp" and player == ME then 1 else 0
		return fire0(name, player, ...)
	end
	local Music = g.creq("Client/lune/music")
	local rang, sfx0 = 0, Music.sfx
	Music.sfx = function(key, ...)
		rang += if key == "wind_bounce" then 1 else 0
		return sfx0(key, ...)
	end
	local pets = {}
	for _, p in g.creq("ReplicatedStorage/shared/lune/data/ride.generated").pets do
		table.insert(pets, p.id)
	end
	state.ride:setPets({ pets[1], pets[2], pets[3] })
	for n, w in SCENES.scenes.r10t.winds do
		if w.k == "cloud" then
			for label, key in { ["그냥"] = false, ["↓를 누른 채"] = "down", ["뛰기를 누른 채"] = "jump" } do
				local s, x, y = session(), (w.x1 + w.x2) / 2, w.y - 2
				s.hero.x, s.hero.y, s.trust = x, y, true
				fire0("Warp", ME, x, y)
				rig.run(0.2)
				pulled = 0
				local b0, r0 = state.body.bounced or 0, rang
				if key then
					rig.key(Input.BIND[key].Name, true)
				end
				rig.run(40)
				rig.upAll()
				local hops = (state.body.bounced or 0) - b0
				expect(hops >= 20, ("구름 %d · %s: 40초 내내 튄다(%d번)"):format(n, label, hops))
				expect(rang - r0 >= hops - 1, ("구름 %d · %s: 튈 때마다 소리가 난다(%d번)"):format(n, label, rang - r0))
				eq(pulled, 0, ("구름 %d · %s: 서버가 끌어내리지 않는다"):format(n, label))
				local h = session().hero
				expect(math.abs(h.x - state.body.x) < 20 and math.abs(h.y - state.body.y) < 80, ("구름 %d · %s: 서버가 아는 자리가 화면 곁이다"):format(n, label))
				for i, p in { state.ride, state.ride.extra[2], state.ride.extra[3] } do
					eq(p.body and p.body.bounced or 0, 0, ("구름 %d · %s: 펫 %d은 튀지 않는다"):format(n, label, i))
				end
			end
		end
	end
	expect((state.body.bounced or 0) > 0, "튄 채로 다른 맵에 들어선다")
	rang = 0
	World.jump(ME, "town")
	settle()
	eq(rang, 0, "다른 맵에 들어설 때 구름 소리가 나지 않는다")
	Net.FireClient, Music.sfx = fire0, sfx0
end

-- ⑬ 걷다가 보스에게 끌려가면(도둑 두목의 갈고리 · 용암 거인의 손 — 2026-12-13 S743) 끌려간 자리에 있다: 그 전에는 끌려가기 직전에 보낸 자리를 서버가 받아 버리고
--  끌려간 새 자리는 「너무 멀다」며 되돌려, 화면이 끌려갔다가 도로 튕겨 나왔다(보스방을 쓸어 찾았다)
do
	World.enterWeekly({ session() }, Weekly.boss("thiefboss"), "normal", true)
	settle()
	local room = World.room(session().scene)
	expect(room ~= nil and room.weekly ~= nil, "도둑 두목의 방에 들어왔다")
	local fire0, back = Net.FireClient, 0
	Net.FireClient = function(name, p, ...)
		if name == "Warp" and p == ME then
			back += 1
		end
		return fire0(name, p, ...)
	end
	local W = SCENES.scenes[base(session().scene)].w * 16
	for n = 1, 8 do
		local h = session().hero
		h.alive, h.hp, h.god = true, h.maxHp, true
		rig.upAll()
		rig.run(0.6)
		h.hp = h.maxHp
		local left = state.body.x > W / 2
		rig.key(Input.BIND[if left then "left" else "right"].Name, true)
		rig.run(0.5 + n * 0.033) -- (자리 보고와 어긋나는 때를 바꿔 가며)
		local goal = state.body.x + (if left then -180 else 180)
		local step = room.step
		room.step = function(self, ...)
			self.step = nil
			local ev = step(self, ...)
			h.x = goal
			table.insert(ev, { type = "pull", hero = h.id, x = goal })
			return ev
		end
		rig.run(0.4)
		local moved = (state.body.x - goal) * (if left then -1 else 1)
		expect(moved > -8 and moved < 90, ("끌려감 %d: 끌려간 자리에서 이어 걷는다(끌려간 곳 %.0f · 화면 %.0f)"):format(n, goal, state.body.x))
		expect(math.abs(h.x - state.body.x) < 40, ("끌려감 %d: 서버가 아는 자리도 곁이다(서버 %.0f · 화면 %.0f)"):format(n, h.x, state.body.x))
	end
	eq(back, 0, "서버가 자리를 되돌리지 않는다")
	rig.upAll()
	session().hero.god = nil
	Net.FireClient = fire0
	World.jump(ME, "town")
	settle()
end

-- ⑭ 주울 수 없는 것(2026-12-13 S743): 그 전에는 펫이 남이 떨군 것 · 가득 찬 가방에 못 넣는 장비 앞으로 3초마다 다시 달려가 뛰었고, Z 키 · 폰의 「줍기」는 가장 가까운 그것에만 걸렸다
do
	local Room = g.sreq("ReplicatedStorage/shared/lune/sim/room")
	local Items = g.sreq("ReplicatedStorage/shared/lune/sim/items")
	World.jump(ME, FIELD)
	settle()
	local s = session()
	local h, room = s.hero, World.room(s.scene)
	for _, m in room.mobs do
		m.away, m.state, m.respawn = true, "gone", math.huge
	end
	local PET1 = g.sreq("ReplicatedStorage/shared/lune/data/ride.generated").pets[1].id
	s.acct.bm.petsOut, s.acct.bm.petOut = { PET1 }, PET1
	state.ride:setPets({ PET1 })
	rig.upAll()
	rig.run(3)
	local x0, y0 = state.body.x, state.body.y
	local function put(drop, dx: number, owner: any)
		local d = room:addDrop(drop, x0 + dx, y0, owner)
		Net.FireClient("DropAdd", ME, Room.dropView(d, room.time))
		return d
	end
	-- 펫이 그것을 고르거나 줍기를 청한 횟수
	local function watch(sec: number): number
		local chosen = 0
		for _ = 1, math.floor(sec * 30) do
			rig.run(1 / 30)
			if state.ride.goal then
				chosen += 1
			end
		end
		return chosen
	end
	-- 남이 떨군 달돈(30초 동안 그 사람만) · 남의 퀘스트 물건(파티원도 줍지 못한다)
	local theirs = put({ kind = "money", amount = 5 }, 70, 999001)
	local quest = put({ kind = "quest", goods = "dust", name = "x", icon = "gem", amount = 1, friends = { [h.id] = true, [999001] = true } }, 90, 999001)
	eq(watch(6), 0, "펫이 남이 떨군 것으로 달려가지 않는다")
	expect(room.drops[theirs.id] ~= nil and room.drops[quest.id] ~= nil, "그것은 그대로 있다")
	room.drops[theirs.id], room.drops[quest.id] = nil, nil
	Net.FireClient("DropGone", ME, theirs.id, 999001)
	Net.FireClient("DropGone", ME, quest.id, 999001)
	-- 내 것이면 달려가 줍는다
	local mine = put({ kind = "money", amount = 7 }, 80, h.id)
	watch(5)
	eq(room.drops[mine.id], nil, "내 달돈은 펫이 줍는다")
	-- 장비 탭이 가득 찼다
	local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
	local gear0 = table.clone(h.gear)
	for i = 1, Bag.size(h) do
		h.gear[i] = h.gear[i] or Items.make("hat", 1, 1)
	end
	Net.FireClient("Bag", ME, Bag.view(h))
	rig.run(0.3)
	local hat = put({ kind = "gear", item = Items.make("hat", 1, 4), amount = 1 }, 60, h.id)
	eq(watch(6), 0, "가방이 가득 차면 펫이 장비로 달려가지 않는다")
	-- Z 키: 바로 곁의 장비 대신 조금 먼 달돈을 줍는다
	s.acct.bm.petsOut, s.acct.bm.petOut = {}, false
	state.ride:setPets({})
	room.drops[hat.id] = nil
	Net.FireClient("DropGone", ME, hat.id, 999001)
	hat = put({ kind = "gear", item = Items.make("hat", 1, 4), amount = 1 }, 2, h.id)
	local coin = put({ kind = "money", amount = 9 }, -16, h.id)
	rig.run(0.3)
	rig.key(Input.BIND.pickup.Name, true)
	rig.run(1)
	rig.key(Input.BIND.pickup.Name, false)
	eq(room.drops[coin.id], nil, "가방이 가득 찬 채 Z를 누르면 장비 뒤의 달돈을 줍는다")
	expect(room.drops[hat.id] ~= nil, "장비는 그대로 있다")
	-- 자리가 나면 그 장비를 줍는다
	for i = 1, Bag.size(h) do
		h.gear[i] = gear0[i]
	end
	Net.FireClient("Bag", ME, Bag.view(h))
	rig.run(0.3)
	rig.key(Input.BIND.pickup.Name, true)
	rig.run(1)
	rig.key(Input.BIND.pickup.Name, false)
	eq(room.drops[hat.id], nil, "자리가 나면 장비를 줍는다")
	-- 문 앞에 못 넣는 장비가 놓여 있어도 폰의 단추는 문이다
	local gate = nil
	for _, p in SCENES.scenes[FIELD].portals or {} do
		if p.to and not p.hidden then
			gate = gate or p
		end
	end
	expect(gate ~= nil, "사냥터에 문이 있다")
	local Touch = g.creq("Client/lune/touch")
	local setAct0, act = Touch.setAct, nil
	Touch.setAct = function(kind)
		act = kind
		return setAct0(kind)
	end
	rig.touchMode(true)
	for i = 1, Bag.size(h) do
		h.gear[i] = h.gear[i] or Items.make("hat", 1, 1)
	end
	Net.FireClient("Bag", ME, Bag.view(h))
	x0 = gate.x
	s.trust = true
	state.body.x, state.body.vx = x0, 0
	rig.run(0.5)
	local label = act
	hat = put({ kind = "gear", item = Items.make("hat", 1, 4), amount = 1 }, 0, h.id)
	rig.run(0.5)
	eq(label, "portal", "폰: 문 앞의 단추는 「들어가기」")
	eq(act, "portal", "폰: 가방에 못 넣는 장비가 문 앞에 놓여도 「들어가기」")
	for i = 1, Bag.size(h) do
		h.gear[i] = gear0[i]
	end
	Net.FireClient("Bag", ME, Bag.view(h))
	rig.run(0.5)
	eq(act, "pickup", "폰: 넣을 수 있으면 「줍기」가 먼저")
	Touch.setAct = setAct0
	rig.touchMode(false)
	World.jump(ME, "town")
	settle()
end

-- ⑮ 퀘스트를 받는 마지막 장에서 ↑를 쉬지 않고 누른다(2026-12-13 S744 디버그 AI가 찾음): 그 전에는 서버의 답이 오기 전이라 같은 퀘스트의 말이 다시 열렸고,
--  그것도 넘기면 서버가 「이미 받은 퀘스트다」로 거절했다(빨간 알림)
do
	local Quests = g.sreq("ReplicatedStorage/shared/lune/sim/quests")
	local CNet = g.creq("ReplicatedStorage/shared/lune/net/net")
	local Talk = g.creq("Client/lune/ui/talk")
	-- 이 캐릭터가 받을 수 있는 퀘스트를 주는 주민(문 곁이 아닌)이 선 맵
	local pick, want, where = nil, nil, nil
	local keys = {}
	for key in SCENES.scenes do
		if typeof(key) == "string" and not string.find(key, "#", 1, true) then
			table.insert(keys, key)
		end
	end
	table.sort(keys)
	for _, key in keys do
		local sc = SCENES.scenes[key]
		for _, n in sc.npcs or {} do
			local at = Quests.atNpc(state.quests or {}, state.me.level, n.id, sc.region, sc.also)
			local nearDoor = false
			for _, p in sc.portals or {} do
				if math.abs(p.x - n.x) < 48 then
					nearDoor = true
				end
			end
			if not pick and #at.offer >= 1 and #at.ready == 0 and #at.wait == 0 and not nearDoor and typeof(n.x) == "number" then
				pick, want, where = n, at.offer[1], key
			end
		end
	end
	expect(pick ~= nil, "받을 수 있는 퀘스트를 주는 주민이 있다")
	if where then
		World.jump(ME, where)
		settle()
	end
	local s = session()
	if pick then
		local refused = {}
		local conn = CNet.OnClient("ItemDone", function(r)
			if typeof(r) == "table" and r.action == "quest" and r.ok == false then
				table.insert(refused, tostring(r.why))
			end
		end)
		local ping0 = rig.ping
		rig.ping = 0.2
		s.trust = true
		state.body.x, state.body.y, state.body.vx, state.body.vy = pick.x, (pick.y or state.body.y) - 4, 0, 0
		rig.run(1)
		expect(state.view:npcNear(state.body.x, state.body.y) ~= nil, "그 주민 앞에 섰다")
		for _ = 1, 50 do -- 5초 동안 0.1초마다 ↑
			rig.key(Input.BIND.up.Name, true)
			rig.run(0.05)
			rig.key(Input.BIND.up.Name, false)
			rig.run(0.05)
		end
		rig.run(1)
		expect(state.quests[want] ~= nil, ("↑를 누르고 있으면 퀘스트를 받는다(%s)"):format(tostring(want)))
		eq(#refused, 0, "받은 바로 뒤의 ↑로 같은 퀘스트를 또 받으려 하지 않는다: " .. table.concat(refused, " · "))
		if conn then
			conn:Disconnect()
		end
		rig.ping = ping0
		if Talk.npc then
			Talk.close()
		end
		settle()
	end
end

-- ⑯ 들를 맵에 선 채로 받는다(2026-12-13 S745 디버그 AI가 찾음): 「수문 너머」(백석 대광장에 가기)를 주는 가람은 백석 대광장에 서 있다(윤슬 호수의 가람은
--  「주민은 제 지역의 퀘스트만」이라 주지 않는다 — 배로 먼저 건너온다). 그 전에는 받은 뒤 0/1 그대로라 맵을 나갔다 다시 들어와야 했다
do
	local Quests = g.sreq("ReplicatedStorage/shared/lune/sim/quests")
	local s = session()
	local h = s.hero
	local lv0, q0 = h.level, table.clone(h.quests)
	h.level = 160
	for _, d in g.sreq("ReplicatedStorage/shared/lune/data/quests.generated").list do
		if d.lv < 160 and d.kind == "main" then
			h.quests[d.id] = h.quests[d.id] or { done = true, c = {} }
		end
	end
	h.quests.r6m1 = nil
	World.jump(ME, "r6t")
	settle()
	expect(Quests.state(h.quests, h.level, "r6m1") == "open", "「수문 너머」를 받을 수 있다")
	local guard = nil
	for _, n in SCENES.scenes.r6t.npcs do
		guard = if n.id == "lakeguard" then n else guard
	end
	expect(guard ~= nil, "백석 대광장에 가람이 있다")
	if guard then
		s.trust = true
		h.x, h.y = guard.x + 4, guard.y
		state.body.x, state.body.y, state.body.vx, state.body.vy = guard.x + 4, guard.y, 0, 0
		rig.run(0.5)
		rig.from(ME, "Quest", "accept", "r6m1")
		rig.run(1)
		eq(Quests.state(h.quests, h.level, "r6m1"), "ready", "백석 대광장에서 받자마자 「백석 대광장에 가기」가 되어 돌려줄 수 있다")
		expect(state.quests.r6m1 ~= nil and state.quests.r6m1.c[1] == 1, "화면의 퀘스트도 1/1")
	end
	h.level, h.quests = lv0, q0
	World.jump(ME, "town")
	settle()
end

-- ⑰ 막이 닫히는 사이에 탔다(2026-12-14 S749): 그 전에는 옮겨 질 때 실려 온 옛 이름표(room.who — 안 탐)로 화면의 탈것을 덮어,
--  막 사이에 탄 것이 화면에서만 내려졌다(서버는 탄 채 — 다음 Who가 올 때까지 둘이 달랐다: 275 씨앗 7481 리븐, 창고 방으로 옮겨지는 사이에 N)
do
	local s = session()
	s.acct.bm.mounts.mount_wolf = true
	World.jump(ME, "town")
	settle()
	rig.from(ME, "Cash", "ride", false)
	settle()
	expect(session().riding ~= true and state.myRide == nil, "내린 채로 시작한다")
	for _, gap in { 0.05, 0.08 } do -- (0.15초면 화면이 이미 새 맵을 그렸다 — 그 사이만)
		World.jump(ME, if base(state.sceneKey) == FIELD then "town" else FIELD)
		rig.run(gap) -- 화면은 막을 치는 중이다
		expect(base(state.sceneKey) ~= base(session().scene), ("%.2f초: 화면은 아직 앞의 맵이다(막을 치는 중)"):format(gap))
		rig.from(ME, "Cash", "ride", "mount_wolf") -- 그 사이에 탔다(서버가 새 맵의 Who를 보낸다)
		settle()
		expect(session().riding == true, ("%.2f초: 새 맵에서 서버는 탄 채다"):format(gap))
		expect(state.myRide == "mount_wolf", ("%.2f초: 화면도 탄 채다(지금 %s)"):format(gap, tostring(state.myRide)))
		rig.from(ME, "Cash", "ride", false)
		settle()
		expect(session().riding ~= true and state.myRide == nil, ("%.2f초: 내리면 둘 다 내린다"):format(gap))
	end
	World.jump(ME, "town")
	settle()
end

-- ⑱ 스킬 창의 「초기화」를 한 번 누르고(「정말 초기화?」) 3초 안에 창을 닫는다(2026-12-14 S749): 그 전에는 3.1초 뒤 단추를 다시 그리며
--  부서진 창의 틀에 새 단추를 붙였다(Roblox에서는 오류 없이 보이지 않는 단추가 남는다 — 이 틀은 「붙이기」로 적는다)
do
	rig.ctask.spawn(Windows.open, "skill", nil, true)
	rig.run(0.6)
	local reset = nil
	for _, b in rig.buttons() do
		if string.find(rig.fullName(b.t), "Do_reset", 1, true) then
			reset = b
		end
	end
	expect(reset ~= nil, "스킬 창에 「초기화」 단추가 보인다")
	if reset then
		local before = {}
		for key, e in rig.errors do
			before[key] = e.n
		end
		rig.press(reset.x, reset.y) -- 한 번 = 「정말 초기화?」(3초 안에 또 눌러야 초기화된다)
		rig.run(0.3)
		local again = nil
		for _, b in rig.buttons() do
			if string.find(rig.fullName(b.t), "Do_reset", 1, true) then
				again = b
			end
		end
		expect(again ~= nil and again.t ~= reset.t, "한 번 누르면 단추가 「정말 초기화?」로 다시 그려진다")
		Windows.close("skill")
		rig.run(3.5) -- (3.1초 뒤의 다시 그리기가 지나간다)
		local bad = {}
		for key, e in rig.errors do
			if string.find(key, "부순 것에 붙였다", 1, true) and string.find(key, "→ Reset", 1, true) and e.n > (before[key] or 0) then -- (「초기화」 단추의 틀 이름 = Reset)
				table.insert(bad, string.sub(key, 1, 200))
			end
		end
		expect(#bad == 0, "창을 닫은 뒤 스킬 창이 부서진 틀에 단추를 붙이지 않는다: " .. table.concat(bad, " | "))
		expect(not Windows.isOpen("skill"), "스킬 창이 닫혀 있다")
	end
end

-- ⑲ PC 최대화 창 1916x1010(2026-12-18 S798h 「(다)」 — 사용자 "그럼 다 로 진행해봐"): 전에는 4.68배로 꽉 채워 게임의 점 하나가 4 · 5화소로 섞였다.
--  이제 5배(1920x1080)로 키우고 위아래 35화소(게임 세계 7점) · 좌우 2화소를 자른다 — 보이는 판 = 창 · 화면 틀(글씨 · 창)은 보이는 판 안 ·
--  내 이름표는 자르지 않은 1920x1080에서와 같이 영웅의 발밑에 붙는다(잘린 만큼을 빼지 않으면 위로 35화소 어긋난다)
do
	local Overlay = g.creq("Client/lune/overlay")
	local function tagOff(): (number, number)
		local f = state.tag.Frame
		local hx = Stage.view.AbsolutePosition.X + (state.body.x - Overlay.camX) * Stage.scale
		local hy = Stage.view.AbsolutePosition.Y + (state.body.y - Overlay.camY) * Stage.scale
		return f.AbsolutePosition.X + f.AbsoluteSize.X / 2 - hx, f.AbsolutePosition.Y - hy
	end
	rig.resize(1920, 1080)
	rig.run(0.5)
	local ax, ay = tagOff()
	expect(Stage.scale == 5 and Stage.cutPxX == 0 and Stage.cutPxY == 0, "1920x1080 전체 화면: 5배 · 자르지 않는다")
	rig.resize(1916, 1010)
	rig.run(0.5)
	expect(Stage.scale == 5 and Stage.cutPxX == 2 and Stage.cutPxY == 35, ("최대화 창 1916x1010: 5배로 키우고 좌우 2 · 위아래 35화소를 자른다 — %s배 · %d · %d"):format(tostring(Stage.scale), Stage.cutPxX, Stage.cutPxY))
	local holder = rig.playerGui.LuneStage.Holder
	expect(holder.AbsoluteSize.X == 1916 and holder.AbsoluteSize.Y == 1010 and holder.AbsolutePosition.X == 0 and holder.AbsolutePosition.Y == 0, ("보이는 판 = 창 전체 — %s @ %s"):format(tostring(holder.AbsoluteSize), tostring(holder.AbsolutePosition)))
	local ui = holder.Ui
	expect(ui.AbsoluteSize.X <= 1916 and ui.AbsoluteSize.Y <= 1010 and ui.AbsoluteSize.Y >= 1005, ("화면 틀이 보이는 판 안에 든다 — %s"):format(tostring(ui.AbsoluteSize)))
	local bx, by = tagOff()
	expect(math.abs(bx - ax) <= 2 and math.abs(by - ay) <= 2, ("내 이름표가 영웅에 붙는 자리가 자르기 전과 같다 — 전 (%.1f, %.1f) · 이제 (%.1f, %.1f)"):format(ax, ay, bx, by))
	rig.resize(1920, 1080)
	rig.run(0.5)
end

-- 오류가 하나도 없다
local bad = {}
for _, e in rig.order do
	if not string.find(e, "^붙이기") then
		table.insert(bad, string.sub(e, 1, 300))
	end
end
expect(#bad == 0, "오류가 없다: " .. table.concat(bad, "\n      "))
g.close()
