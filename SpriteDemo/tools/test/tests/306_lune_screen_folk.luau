-- 「설날 대축제」를 진짜 게임 전체에서(2026-12-23 S846 — 진짜 화면 코드 + 진짜 서버 코드: tools/test/screen_game.luau)
--  관리자의 이벤트 미리 보기 날짜(이벤트 창 맨 아래의 「01-10」 같은 단추)로 그날을 연 뒤:
--  ① 이벤트 창 → 「설날 대축제」 창이 열리고 「놀이」 탭이 맨 앞 · 「시작」을 누르면 놀이의 판이 화면을 덮는다(창은 그 뒤에 남아, 나오면 「놀이」 탭으로 돌아온다)
--  ② 판이 덮은 동안 캐릭터는 걷지 않고 기술을 쓰지 않는다 · 놀이의 곡 · 끝나면 엽전이 가방에 들어온다 · 「나가기」 뒤 걷고 곡이 돌아온다
--  ③ 세 놀이 모두 · 마을 밖에서는 까닭을 적는다 · 「윷판 열기」 → 윷놀이 창 · 윷 한 판을 끝까지(컴퓨터와) → 엽전
--  ④ 설 연휴(2월 7일): 선물 창의 「받기」 → 엽전 · 펫 · 칭호 · 화면 위 큰 알림
--  ⑤ 날짜를 끄면 놀이가 열리지 않는다
local g = SCREEN_GAME({ seed = 306, who = "riven", admin = true, levels = { riven = 60 } })
local rig, state, World, SCENES, Windows, Input = g.rig, g.state, g.World, g.SCENES, g.Windows, g.Input
local session = g.session
local ME = rig.player
local FV = g.creq("Client/lune/folkView")
local FT = g.creq("Client/lune/ui/folkTab")
local WW = g.creq("Client/lune/ui/winterWindow")
local Folk = g.sreq("ReplicatedStorage/shared/lune/sim/folk")
local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
local Yut = g.sreq("ReplicatedStorage/shared/lune/sim/yut")
local FG = g.sreq("ServerScriptService/server/lune/modules/folkGame")
local Music = g.creq("Client/lune/music")
local Guide = g.creq("Client/lune/guide")
local FIELD = "r3d2"
local played = {}
local play0 = Music.play
Music.play = function(key, ...)
	table.insert(played, key)
	return play0(key, ...)
end
local banners = {}
local banner0 = Guide.banner
Guide.banner = function(head, ...)
	table.insert(banners, head)
	return banner0(head, ...)
end
local function coins(): number
	return Bag.count(session().hero, Folk.COIN)
end
local function press(name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(0.6)
	return true
end
local function date(text: string)
	rig.from(ME, "Admin", "evdate", text)
	rig.run(1.5)
end
local function openWinter(sel: string?)
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	WW.tab, FT.sel = nil, sel or "jegi"
	rig.ctask.spawn(Windows.open, "winter", nil, true)
	rig.run(1)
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
rig.run(3)
World.jump(ME, "town")
rig.run(5)

-- ⑤ 먼저: 오늘(12월 — 첫눈 축제)에는 열리지 않는다
date("2026-12-20")
do
	local r = FG.on(session(), "start", "jegi", World.folkDeps())
	expect(r and not r.ok, "첫눈 축제에는 민속놀이가 열리지 않는다")
	openWinter()
	expect(g.findButton("FolkStart") == nil, "첫눈 축제의 창에는 「놀이」 탭이 없다")
end

-- ① · ② · ③
date("2027-01-10")
for _, def in Folk.DATA.games do
	local id = def.id
	openWinter(id)
	expect(Windows.isOpen("winter"), id .. ": 창이 열린다")
	expect(g.findButton("FolkStart") ~= nil, id .. ": 「놀이」 탭이 맨 앞 — 「시작」이 보인다")
	table.clear(played)
	local c0 = coins()
	FV.pilot = function(st, mem)
		return Folk.pilot(st, mem)
	end
	expect(press("FolkStart"), id .. ": 「시작」을 누른다")
	rig.run(0.5)
	expect(FV.active(), id .. ": 놀이의 판이 뜬다")
	-- 덮은 동안: 걷지 않는다 · 기술이 나가지 않는다
	local x0 = state.body.x
	rig.key(Input.BIND.right.Name, true)
	rig.run(1)
	rig.key(Input.BIND.right.Name, false)
	expect(math.abs(state.body.x - x0) < 2, id .. ": 판이 덮은 동안 캐릭터는 서 있다")
	expect(state.skill == nil, id .. ": 기술이 나가지 않는다")
	expect(table.find(played, Folk.DATA.music) ~= nil, id .. ": 놀이의 곡이 난다")
	local t = 0
	while FV.state() and FV.state().phase ~= "result" and t < 420 do
		rig.run(2)
		t += 2
	end
	rig.run(2)
	expect(FV.state() and FV.state().phase == "result" and FV.state().res ~= nil, id .. ": 끝까지 논다(" .. t .. "초) " .. tostring(FV.state() and FV.state().err))
	expect(coins() > c0, ("%s: 엽전이 가방에 들어온다(%d → %d)"):format(id, c0, coins()))
	expect(g.findButton("FolkOut") ~= nil, id .. ": 결과판의 「나가기」")
	press("FolkOut")
	expect(not FV.active(), id .. ": 닫힌다")
	expect(Windows.isOpen("winter") and g.findButton("FolkStart") ~= nil, id .. ": 나오면 「놀이」 탭으로 돌아온다")
	eq(state.fk and state.fk.games[id].today, 1, id .. ": 탭의 「오늘 1/2판」")
	Windows.close("winter")
	rig.run(0.3)
	expect(walks(), id .. ": 닫은 뒤 걷는다")
	expect(played[#played] ~= Folk.DATA.music, id .. ": 그 장면의 곡으로 돌아온다(" .. tostring(played[#played]) .. ")")
end
FV.pilot = nil
do -- 마을 밖
	World.jump(ME, FIELD)
	rig.run(5)
	openWinter("tuho")
	press("FolkStart")
	rig.run(0.5)
	expect(not FV.active(), "사냥터에서는 놀이가 뜨지 않는다")
	Windows.close("winter")
	World.jump(ME, "town")
	rig.run(5)
end
do -- 윷놀이: 창을 열고 컴퓨터와 끝까지
	openWinter("yut")
	expect(press("FolkYut"), "「윷판 열기」를 누른다")
	rig.run(0.5)
	expect(Windows.isOpen("yut"), "윷놀이 창이 열린다")
	local c0 = coins()
	rig.from(ME, "Yut", "make")
	rig.run(0.5)
	rig.from(ME, "Yut", "bot")
	rig.run(0.5)
	rig.from(ME, "Yut", "start")
	local YG = g.sreq("ServerScriptService/server/lune/modules/yutGame")
	local t = 0
	while coins() == c0 and t < 2400 do -- (내 차례를 놓치면 컴퓨터가 대신 둔다 — 시간만 흘려도 끝난다)
		rig.run(5)
		t += 5
	end
	eq(coins() - c0, Folk.DATA.yut.bots, ("윷놀이를 컴퓨터와 끝까지 두면 엽전 %d(%d초)"):format(Folk.DATA.yut.bots, t))
	expect(YG ~= nil and Yut ~= nil, "(윷놀이의 판)")
	Windows.close("yut")
end

-- ④ 설 연휴
table.clear(banners)
date("2027-02-07")
rig.run(2)
do
	local SW = g.creq("ReplicatedStorage/shared/lune/sim/seolday").WORDS
	expect(table.find(banners, SW.banner) ~= nil, "설날의 큰 알림 「" .. SW.banner .. "」")
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	rig.ctask.spawn(Windows.open, "seolday", nil, true)
	rig.run(1)
	local c0 = coins()
	expect(press("Take"), "「받기」를 누른다")
	rig.run(1)
	eq(coins() - c0, 1500, "까치 설날 500 + 설날 1000 = 엽전 1500")
	expect(session().acct.bm.pets.pet_sl_lamb ~= nil, "펫 「복양이」")
	expect(session().hero.titles.seolbok == true, "칭호 「새해 복 많이」")
	local c1 = coins()
	press("Take")
	eq(coins(), c1, "두 번 받지 못한다")
end

-- ⑤ 날짜를 끄면(진짜 오늘) 그대로 돌아간다
date("")
expect(state.evShift == nil, "미리 보기가 꺼졌다")
Music.play, Guide.banner = play0, banner0
