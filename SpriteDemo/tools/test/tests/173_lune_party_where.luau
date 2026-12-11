-- 「달의 계승자」 — 파티: 초대는 이 서버의 누구에게나 · 파티원이 어디에 있는지(2026-11-21).
--  플레이어의 의견(사용자 "스크린샷에 파티의견 반영해주고"): 「파티 초대를 같은 서버에 있는 사람이면 다 보낼 수 있게 바꿔 주셨으면 좋겠어요! 그리고 파티원 위치도 표시해 주셨으면
--   좋을 것 같아요. 같은 맵에 있고 없고로만 파티원 찾아 다니기는 빡세네요」
--  보는 것:
--   ① 맵 이름의 셈(shared/lune/ui/partyPlace.luau): 글 · 채널 · 따로 된 방 · 길찾기 이름표 · 목록의 차례
--   ② 서버(world.luau onParty): 이 서버의 사람 목록(Party "who" → PartyWho) · 다른 맵의 사람에게도 초대가 간다 · 답이 없던 초대는 45초 뒤에 다시 · 꿈 · 감옥은 주고받지 못한다 ·
--      파티원이 맵을 옮기면 파티의 소식(PartyInfo)에 새 맵이 온다
--   ③ 파티 창(진짜 창을 짓는다 — 가짜 부품은 진짜와 같은 모양: 없는 칸을 읽으면 오류): 「이 서버의 사람」 · 줄마다 맵 이름 · 같은 맵의 사람이 먼저 · 파티원의 맵 이름과 「길찾기」
--   ④ 왼쪽 위 파티원 칸: 다른 맵의 파티원 = 체력 줄 대신 맵 이름
--   ⑤ 글이 칸에 든다(한국어 · 영문)
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Channel = req("ReplicatedStorage/shared/lune/sim/channel")
local Place = req("ReplicatedStorage/shared/lune/ui/partyPlace")
local Tutorial = req("ReplicatedStorage/shared/lune/sim/tutorial")
local TOWN = SCENES.start
local TICK = 1 / 20

-- ---- ① 맵 이름의 셈 ----
do
	local townName = SCENES.scenes[TOWN].name
	local huntName = SCENES.scenes.hunt.name
	expect(typeof(townName) == "string" and townName ~= "" and typeof(huntName) == "string", "맵에 이름이 있다")
	eq(Place.name(TOWN), townName, "마을 = 맵 이름 그대로(채널로 나뉘지 않는다)")
	expect(Channel.splits("hunt") and Channel.COUNT > 1, "사냥 맵은 채널로 나뉜다")
	eq(Place.name("hunt"), huntName .. " · 채널 1", "사냥 맵 = 맵 이름 · 채널 1")
	eq(Place.name("hunt#c3"), huntName .. " · 채널 3", "채널 3의 방")
	eq(Place.name("없는맵"), "", "모르는 방 = 빈 글")
	eq(Place.name(nil), "", "방이 없으면 빈 글")
	eq(Place.text("hunt#c2", "hunt#c2"), Place.SAME, "나와 같은 방 = 「같은 맵」")
	eq(Place.text("hunt#c2", "hunt"), huntName .. " · 채널 2", "같은 맵이라도 채널이 다르면 그 채널")
	-- 길찾기 이름표
	eq(Place.naviKey("hunt#c2", TOWN, nil), "map:hunt", "다른 맵의 파티원 = 그 맵까지(채널을 뗀 맵의 이름표)")
	eq(Place.naviKey("hunt#c2", "hunt", nil), nil, "같은 맵(채널만 다르다) = 길찾기 없음")
	eq(Place.naviKey("hunt", TOWN, function() return false end), nil, "길이 없으면 없음")
	eq(Place.naviKey("hunt", TOWN, function(from, to) return from == TOWN and to == "hunt" end), "map:hunt", "길을 묻는 함수에는 맵의 이름표가 간다")
	local private = nil
	for key, sc in SCENES.scenes do
		if sc.inst == "party" and not Tutorial.isDream(key) then
			private = key
			break
		end
	end
	expect(private ~= nil, "파티마다 따로 들어가는 방이 있다")
	if private then
		eq(Place.naviKey(private .. "#4", TOWN, nil), nil, "따로 들어가는 방 = 길찾기 없음")
		eq(Place.name(private .. "#4"), SCENES.scenes[private].name, "따로 들어가는 방도 맵 이름은 적는다")
		expect(not Place.open(private .. "#4") and Place.open("hunt#c2") and Place.open(TOWN), "걸어갈 수 있는 맵을 가린다")
	end
	-- 목록의 차례: 같은 방 → 같은 맵(다른 채널) → 그 밖
	local list = Place.sort({
		{ id = 1, name = "가", level = 10, scene = TOWN },
		{ id = 2, name = "나", level = 20, scene = "hunt#c2" },
		{ id = 3, name = "다", level = 30, scene = "hunt" },
		{ id = 4, name = "라", level = 99, scene = "hunt" },
	}, "hunt")
	eq(table.concat({ list[1].id, list[2].id, list[3].id, list[4].id }, ","), "4,3,2,1", "같은 방(레벨 높은 사람 먼저) → 같은 맵의 다른 채널 → 다른 맵")
end

-- ---- ② 서버 ----
local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(sent, { name = name, player = player, args = { ... } })
	end,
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
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end
local function last(name, player)
	for i = #sent, 1, -1 do
		if sent[i].name == name and sent[i].player == player then
			return sent[i].args
		end
	end
	return nil
end
local function join(uid, name, cls, where)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	if where then
		World.jump(p, where)
	end
	return p, World.session(p)
end
local pa, a = join(17301, "마을사람", "axion", TOWN)
local pb, b = join(17302, "사냥꾼", "riven", "hunt")
local pc, c = join(17303, "셋째", "mooni", "hunt")
local pd, d = join(17304, "꿈꾸는이", "reaper", nil) -- 막 만든 캐릭터 = 튜토리얼의 꿈
expect(Tutorial.isDream(d.scene), "막 만든 캐릭터는 꿈에 있다")
expect(a.scene == TOWN and SCENES.base(b.scene) == "hunt", "한 사람은 마을 · 둘은 사냥터")
do
	-- 이 서버의 사람 목록
	table.clear(sent)
	handlers.Party(pa, "who")
	local who = last("PartyWho", pa)
	expect(who ~= nil and typeof(who[1]) == "table", "「who」에 이 서버의 사람 목록이 온다")
	local seen = {}
	for _, o in (who and who[1]) or {} do
		seen[o.id] = o
	end
	expect(seen[17301] ~= nil and seen[17302] ~= nil and seen[17303] ~= nil, "맵이 달라도 이 서버의 사람이 모두 든다(나도 — 화면이 뺀다)")
	expect(seen[17304] == nil, "꿈(튜토리얼)에 있는 사람은 목록에 없다")
	local ob = seen[17302]
	expect(ob and ob.name == "사냥꾼" and ob.class == "riven" and ob.level == b.hero.level and ob.scene == b.scene, "줄 = 이름 · 직업 · 레벨 · 있는 방")
	-- 다른 맵의 사람에게도 초대가 간다(그 전: 「같은 맵에 있는 사람만 초대한다」)
	table.clear(sent)
	handlers.Party(pa, "invite", 17302)
	local ask = last("PartyAsk", pb)
	expect(ask ~= nil and ask[1].from == 17301 and ask[1].name == "마을사람", "다른 맵의 사람에게 초대가 간다")
	expect(last("ItemDone", pa) == nil, "거절되지 않는다")
	handlers.Party(pb, "accept")
	expect(World.sameParty(17301, 17302), "맵이 달라도 파티가 된다")
	local info = last("PartyInfo", pa)
	local where = {}
	for _, m in (info and info[1].members) or {} do
		where[m.id] = m.scene
	end
	expect(where[17301] == a.scene and where[17302] == b.scene, "파티의 소식에 파티원마다 있는 방이 온다")
	-- 파티원이 맵을 옮기면 새 맵이 온다
	table.clear(sent)
	World.jump(pb, TOWN)
	info = last("PartyInfo", pa)
	local moved = nil
	for _, m in (info and info[1].members) or {} do
		if m.id == 17302 then
			moved = m.scene
		end
	end
	eq(moved, TOWN, "파티원이 맵을 옮기면 파티의 소식이 다시 온다(새 맵)")
	World.jump(pb, "hunt")
	-- 꿈에 있는 사람 · 없는 사람
	table.clear(sent)
	handlers.Party(pa, "invite", 17304)
	expect(last("PartyAsk", pd) == nil and last("ItemDone", pa)[1].why == "지금은 초대할 수 없는 곳에 있다", "꿈에 있는 사람은 초대하지 못한다")
	table.clear(sent)
	handlers.Party(pd, "invite", 17303)
	expect(last("PartyAsk", pc) == nil and last("ItemDone", pd)[1].why == "지금은 초대할 수 없는 곳에 있다", "꿈에서는 초대를 보내지도 못한다")
	table.clear(sent)
	handlers.Party(pa, "invite", 999)
	eq(last("ItemDone", pa)[1].why, "이 서버에 없는 사람이다", "이 서버에 없는 사람")
	handlers.Party(pa, "invite", "x")
	eq(last("ItemDone", pa)[1].why, "이 서버에 없는 사람이다", "꼴이 틀린 번호")
	-- 답이 없던 초대: 30초 뒤에 사라지고 · 보낸 지 45초가 지나야 같은 사람에게 다시
	table.clear(sent)
	handlers.Party(pa, "invite", 17303)
	expect(last("PartyAsk", pc) ~= nil, "셋째에게 초대")
	table.clear(sent)
	handlers.Party(pa, "invite", 17303)
	eq(last("ItemDone", pa)[1].why, "이미 초대를 받고 있는 사람이다", "초대가 살아 있는 동안은 그대로(셈의 규칙)")
	run(31)
	table.clear(sent)
	handlers.Party(pa, "invite", 17303)
	expect(last("PartyAsk", pc) == nil and last("ItemDone", pa)[1].why == "방금 초대한 사람이다 — 잠시 뒤에 다시 초대한다", "답이 없던 초대는 곧바로 다시 띄우지 못한다")
	run(World.PARTY_RESEND - 31 + 0.5)
	table.clear(sent)
	handlers.Party(pa, "invite", 17303)
	expect(last("PartyAsk", pc) ~= nil, ("%d초가 지나면 다시 보낸다"):format(World.PARTY_RESEND))
	-- 거절하면 거절 뒤의 기다림(10초)만
	handlers.Party(pc, "decline")
	table.clear(sent)
	handlers.Party(pa, "invite", 17303)
	expect(string.find(last("ItemDone", pa)[1].why, "거절", 1, true) ~= nil, "거절 뒤 10초 안에는 다시 초대하지 못한다")
	run(World.PARTY_AGAIN + 0.5)
	table.clear(sent)
	handlers.Party(pa, "invite", 17303)
	expect(last("PartyAsk", pc) ~= nil, "10초 뒤에는 다시 보낸다(45초를 기다리지 않는다)")
	-- 받고 → 나가고 → 다시 초대: 기다리지 않는다
	handlers.Party(pc, "accept")
	expect(World.sameParty(17301, 17303), "셋째도 파티")
	handlers.Party(pc, "leave")
	table.clear(sent)
	handlers.Party(pa, "invite", 17303)
	expect(last("PartyAsk", pc) ~= nil, "받았던 사람은 나간 뒤 바로 다시 초대한다")
	handlers.Party(pc, "decline")
	-- 감옥
	local jail = req("ReplicatedStorage/shared/lune/data/macro.generated").jail.scene
	expect(typeof(jail) == "string" and SCENES.scenes[jail] ~= nil and SCENES.scenes[jail].jail == true, "감옥의 장면이 있다")
	local pe, e = join(17305, "갇힌이", "salamander", jail)
	expect(e.scene ~= nil and SCENES.base(e.scene) == jail, "다섯째는 감옥에")
	table.clear(sent)
	handlers.Party(pa, "invite", 17305)
	expect(last("PartyAsk", pe) == nil and last("ItemDone", pa)[1].why == "지금은 초대할 수 없는 곳에 있다", "감옥에 있는 사람은 초대하지 못한다")
	handlers.Party(pa, "who")
	local jailed = false
	for _, o in last("PartyWho", pa)[1] do
		jailed = jailed or o.id == 17305
	end
	expect(not jailed, "감옥에 있는 사람은 목록에 없다")
	-- 나간 사람은 목록에서 빠진다
	World.removePlayer(pc)
	handlers.Party(pa, "who")
	local gone = true
	for _, o in last("PartyWho", pa)[1] do
		gone = gone and o.id ~= 17303
	end
	expect(gone, "나간 사람은 목록에 없다")
end

-- ---- ②-2 비공개 자리(2026-11-21 사용자: "윤슬이후 중세느낌 신지역이랑 묵은용,첫용,종지기등 출시되지않은 보스들 비공개 잘되어있는지?") ----
--  닫힌 지역(7지역 태엽 고원 — 6지역 백석 도성은 2026-11-27에 열었다)의 맵 · 공개하지 않는 보스(dev)의 방에 있는 사람(관리자뿐이다)의 자리는 관리자가 아닌 사람에게 가지 않는다 — 맵의 이름이 파티 창 · 파티원 칸으로 새지 않게
do
	local Place2 = req("ReplicatedStorage/shared/lune/ui/partyPlace")
	local CITY2 = req("ReplicatedStorage/shared/lune/data/city.generated")
	expect(not Place2.hidden("r7t") and not Place2.hidden("r7t#c2"), "7지역 태엽 고원을 열었다(2026-12-01 밤 S573): 그 맵도 알린다 — 닫힌 지역이 다시 생기면 world.js CLOSED_REGIONS가 숨긴다")
	expect(not Place2.hidden("r8t") and not Place2.hidden("r9t#c2") and not Place2.hidden("r8fd") and not Place2.hidden("r9fd"), "8 · 9지역 · 두 보스의 방을 열었다(2026-12-03 S606): 그 맵도 알린다")
	expect(not Place2.hidden(TOWN) and not Place2.hidden("r5t") and not Place2.hidden("r5c1") and not Place2.hidden("r6t"), "열린 지역의 맵은 알린다(물별 마을 · 용의 무덤 · 백석 대광장)")
	local devN = 0
	for _, wb in CITY2.weekly.bosses do
		if wb.dev then
			devN += 1
			expect(Place2.hidden(wb.room) and Place2.hidden(wb.room .. "#wn3"), "공개하지 않는 보스의 방은 알리지 않는 자리: " .. wb.id)
		else
			expect(not Place2.hidden(wb.room), "공개한 보스의 방은 알린다: " .. wb.id)
		end
	end
	eq(devN, 0, "공개하지 않는 보스는 없다(2026-12-11 S720 사용자 \"단풍도 바로열리는거야\" — 깨어난 검은 뿔을 지역과 함께 열었다 · 그 전 S710 ~ S719 = 검은 뿔 하나) · 그 전에도 없었다(2026-12-03 S606 사용자 \"8,9지역, 보스도 바로 공개여\" — 그 전: 얼어붙은 검은 발톱 · 모래에 묻힌 검은 꼬리 둘 · 2026-11-26 사용자: 수문장 · 종지기 · 세머리는 퍼블리시하면 바로)")
	-- 여느 사람이 보는 목록 · 파티의 모습: 그 자리는 false / 관리자가 보는 목록: 그대로
	local ADMIN = 10311679477
	local pz, z = join(ADMIN, "운영자", "axion", TOWN)
	World.jump(pb, "r7t") -- (검사만: 그 맵에 세워 본다 — 게임에서는 관리자만 간다)
	expect(SCENES.base(b.scene) == "r7t", "사냥꾼을 7지역의 맵에 세웠다")
	table.clear(sent)
	handlers.Party(pa, "who")
	handlers.Party(pz, "who")
	local forA, forZ
	for _, o in last("PartyWho", pa)[1] do
		if o.id == 17302 then
			forA = o
		end
	end
	for _, o in last("PartyWho", pz)[1] do
		if o.id == 17302 then
			forZ = o
		end
	end
	expect(forA ~= nil and typeof(forA.scene) == "string" and SCENES.base(forA.scene) == "r7t", "여느 사람에게도: 열린 7지역에 있는 사람의 자리가 간다(2026-12-01 밤 — 그 전: 닫힌 지역이라 false)")
	expect(forZ ~= nil and typeof(forZ.scene) == "string" and SCENES.base(forZ.scene) == "r7t", "관리자에게: 그대로 간다")
	eq(Place2.name(false), "", "자리를 모르면 빈 글")
	eq(Place2.naviKey(false, TOWN, nil), nil, "자리를 모르면 길찾기 단추가 없다")
	-- 파티의 모습(PartyInfo)도 같다
	local info = last("PartyInfo", pa)
	table.clear(sent)
	World.jump(pb, "r7t")
	handlers.Party(pa, "invite", 17302)
	handlers.Party(pb, "accept")
	info = last("PartyInfo", pa)
	if info then
		for _, m in info[1].members do
			if m.id == 17302 then
				expect(typeof(m.scene) == "string", "파티의 모습: 열린 7지역에 있는 파티원의 자리가 간다(2026-12-01 밤)")
			end
		end
	end
	World.jump(pb, "hunt")
	World.removePlayer(pz)
end

-- ---- ③ 파티 창 · ④ 파티원 칸(가짜 부품 — 없는 칸을 읽으면 오류) ----
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1, Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0), BackgroundTransparency = 0,
		CanvasSize = UDim2.fromOffset(0, 0), ScrollingEnabled = false, ScrollBarThickness = 0 }
	function f:Destroy() f.gone = true end
	return f
end
local function strict(t, what)
	return setmetatable(t, { __index = function(_, k)
		error(("%s에 없는 칸 「%s」을 읽었다"):format(what, tostring(k)), 2)
	end })
end
local texts, buttons, scrolls, bars = {}, {}, {}, {}
local UiMock = {
	COLOR = setmetatable({}, { __index = function(_, k) return k end }), -- (색 = 그 이름 — 어느 색으로 칠했는지 본다)
	M = { body = 12, small = 9, bodyLine = 16, smallLine = 13, button = 26 },
	group = function(_, x, y, w, h, name) return frame(name or "Group") end,
	box = function() return frame("Box") end,
	line = function() return frame("Line") end,
	text = function(parent, t, x, y, width, opts)
		local it = { label = { Frame = frame("Text"), Width = 40, Height = 12 }, text = t, shown = true, parent = parent, x = x, y = y, width = width, opts = opts or {}, c = (opts or {}).color }
		function it.set(_, v) it.text = v end
		function it.color(_, col) it.c = col end
		function it.move() end
		function it.show(_, on) it.shown = on end
		function it.size() return 40, 12 end
		function it.destroy() end
		table.insert(texts, it)
		return strict(it, "글 칸(Ui.text)")
	end,
	scroll = function(_, x, y, w, h, contentH)
		local f = frame("Scroll")
		table.insert(scrolls, f)
		return f
	end,
	button = function(parent, text, x, y, w, onClick)
		local b = { frame = frame("Button"), click = onClick, text = text, enabled = true, parent = parent, x = x, y = y, w = w }
		function b.setText(_, v) b.text = v end
		function b.setEnabled(_, on) b.enabled = on end
		function b.setMain() end
		table.insert(buttons, b)
		return strict(b, "단추(Ui.button)")
	end,
	bar = function(parent)
		local bar = { parent = parent, value = nil }
		function bar.set(_, v) bar.value = v end
		table.insert(bars, bar)
		return strict(bar, "막대(Ui.bar)")
	end,
	measure = function(t) return #t * 4 end,
}
MOCK("Client/lune/ui/ui", UiMock)
MOCK("Client/lune/stage", {
	REF_W = 960, REF_H = 540, uiW = 960, uiH = 540, ui = frame("Ui"),
	placeRect = function(_, name) return frame(name) end,
	place = function(_, name) return frame(name) end,
	move = function() end,
})
local PartyWindow = req("Client/lune/ui/partyWindow")
local Party = req("ReplicatedStorage/shared/lune/sim/party")
do
	local townName, huntName = SCENES.scenes[TOWN].name, SCENES.scenes.hunt.name
	local privateKey = nil
	for key, sc in SCENES.scenes do
		if sc.inst == "party" and not Tutorial.isDream(key) then
			privateKey = key
			break
		end
	end
	local sentOut, naviSet, naviNow, pathAsked = {}, {}, nil, 0
	local who = {
		{ id = 1, name = "나", class = "axion", level = 30, scene = "hunt" },
		{ id = 11, name = "먼사람", class = "riven", level = 80, scene = TOWN },
		{ id = 12, name = "곁사람", class = "mooni", level = 12, scene = "hunt" },
		{ id = 13, name = "옆채널", class = "reaper", level = 50, scene = "hunt#c2" },
		{ id = 14, name = "파티원마을", class = "riven", level = 40, scene = TOWN },
		{ id = 15, name = "곁고수", class = "axion", level = 99, scene = "hunt" },
		{ id = 16, name = "파티원보스방", class = "mooni", level = 41, scene = privateKey .. "#2" },
	}
	local party = { leader = 1, members = {
		{ id = 1, level = 30, name = "나", scene = "hunt" },
		{ id = 14, level = 40, name = "파티원마을", scene = TOWN },
		{ id = 16, level = 41, name = "파티원보스방", scene = privateKey .. "#2" },
	} }
	local pathOk = true
	local ctx = {
		send = function(...) table.insert(sentOut, { ... }) end,
		me = function() return { level = 30 } end,
		party = function() return party end,
		myId = function() return 1 end,
		others = function() return {} end,
		who = function() return who end,
		scene = function() return "hunt" end,
		navi = function() return naviNow end,
		setNavi = function(key) table.insert(naviSet, key); naviNow = if naviNow == key then nil else key end,
		pathTo = function(from, to) pathAsked += 1; return pathOk and from == "hunt" and to == TOWN end,
	}
	local w, h = PartyWindow.size()
	eq(h, 20 + Party.MAX * PartyWindow.LINE + 8 + 26 + 12 + 22 + PartyWindow.NEAR * PartyWindow.ROW, "창의 높이 = 파티원 넷(두 줄씩) + 나가기 + 목록 네 줄")
	expect(h + 60 <= 432, "창이 화면(높이 432)에 든다")
	local ok, view = pcall(PartyWindow.build, frame("Body"), ctx, w, h)
	expect(ok, "파티 창을 끝까지 짓는다 — " .. tostring(view))
	if ok then
		local ok2, err = pcall(view.refresh)
		expect(ok2, "채운다 — " .. tostring(err))
		local function has(t)
			for _, it in texts do
				if it.text == t then
					return it
				end
			end
			return nil
		end
		expect(has(PartyWindow.TITLE) ~= nil and PartyWindow.TITLE == "이 서버의 사람" and has("같은 맵의 사람") == nil, "아래 목록의 제목 = 「이 서버의 사람」")
		-- 목록: 나 · 파티원을 뺀 넷 — 같은 방의 둘(레벨 높은 사람 먼저) → 같은 맵의 다른 채널 → 다른 맵
		local invites = {}
		for _, b2 in buttons do
			if b2.text == "초대" and b2.frame.Visible then
				table.insert(invites, b2)
			end
		end
		eq(#invites, 4, "이 서버의 사람 넷(나 · 파티원 둘은 뺀다)에 「초대」")
		table.sort(invites, function(x, y2) return x.y < y2.y end)
		local order = {}
		for i, b2 in invites do
			b2.click()
			order[i] = sentOut[#sentOut][3]
		end
		eq(table.concat(order, ","), "15,12,13,11", "차례 = 같은 방(곁고수 Lv.99 → 곁사람) → 같은 맵의 채널 2 → 마을의 사람")
		expect(sentOut[1][1] == "Party" and sentOut[1][2] == "invite", "누르면 그 사람을 초대한다(맵이 달라도)")
		expect(has(Place.SAME) ~= nil, "같은 방의 사람 = 「같은 맵」")
		expect(has(huntName .. " · 채널 2") ~= nil, "다른 채널의 사람 = 맵 이름 · 채널 2")
		local townText = 0
		for _, it in texts do
			if it.text == townName then
				townText += 1
			end
		end
		eq(townText, 2, "마을에 있는 두 사람(목록의 먼사람 · 파티원마을) 아래에 마을의 이름")
		expect(has(SCENES.scenes[privateKey].name) ~= nil, "따로 들어가는 방의 파티원도 맵 이름이 적힌다")
		-- 길찾기: 마을의 파티원에게만(따로 들어가는 방은 없다)
		local navis = {}
		for _, b2 in buttons do
			if (b2.text == PartyWindow.NAVI_ON or b2.text == PartyWindow.NAVI_OFF) and b2.frame.Visible then
				table.insert(navis, b2)
			end
		end
		eq(#navis, 1, "「길찾기」 단추는 걸어갈 수 있는 다른 맵의 파티원 하나에만")
		if navis[1] then
			eq(navis[1].text, PartyWindow.NAVI_ON, "켜기 전 = 「길찾기」")
			navis[1].click()
			eq(naviSet[1], "map:" .. TOWN, "누르면 그 맵까지 길찾기(지도 창과 같은 이름표)")
			eq(navis[1].text, PartyWindow.NAVI_OFF, "켜면 「길찾기 끄기」")
			navis[1].click()
			eq(navis[1].text, PartyWindow.NAVI_ON, "다시 누르면 끈다")
			local asked = pathAsked
			view.refresh()
			view.refresh()
			eq(pathAsked, asked, "길이 있는지는 잠깐(3초) 적어 둔 것을 쓴다(그릴 때마다 다시 찾지 않는다)")
		end
		-- 길이 없는 맵이면 단추가 없다(새 창으로 — 적어 둔 것이 없다)
		pathOk = false
		table.clear(buttons)
		table.clear(texts)
		local ok3, view3 = pcall(PartyWindow.build, frame("Body2"), ctx, w, h)
		expect(ok3 and pcall(view3.refresh), "창을 다시 짓는다")
		local shown = 0
		for _, b2 in buttons do
			if b2.text == PartyWindow.NAVI_ON and b2.frame.Visible then
				shown += 1
			end
		end
		eq(shown, 0, "문을 따라 갈 길이 없으면 「길찾기」가 없다")
		-- 서버의 목록을 아직 못 받았으면 같은 맵의 사람들로(그 전과 같다)
		who = nil
		ctx.others = function() return { { id = 21, level = 5, name = "이웃" } } end
		table.clear(buttons)
		table.clear(texts)
		local ok4, view4 = pcall(PartyWindow.build, frame("Body3"), ctx, w, h)
		expect(ok4 and pcall(view4.refresh), "목록이 없을 때도 짓는다")
		local neighbour = false
		for _, it in texts do
			neighbour = neighbour or it.text == PartyWindow.line(5, "이웃")
		end
		expect(neighbour and has(Place.SAME) ~= nil, "목록을 받기 전: 같은 맵의 사람이 「같은 맵」으로 보인다")
	end
end

-- ④ 왼쪽 위 파티원 칸
do
	local PartyHud = req("Client/lune/partyHud")
	local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
	table.clear(texts)
	table.clear(bars)
	PartyHud.init(frame("Root"), function() end)
	local info = { leader = 1, members = {
		{ id = 1, name = "나", class = "axion", level = 30, hp = 100, maxHp = 100, scene = "hunt" },
		{ id = 2, name = "곁파티원", class = "riven", level = 30, hp = 40, maxHp = 80, scene = "hunt" },
		{ id = 3, name = "먼파티원", class = "mooni", level = 30, hp = 70, maxHp = 80, scene = "hunt#c2" },
	} }
	local okH, errH = pcall(PartyHud.set, info, 1, "hunt")
	expect(okH, "파티원 칸을 그린다 — " .. tostring(errH))
	eq(#bars, 1, "같은 방의 파티원에게만 체력 줄")
	expect(bars[1] and bars[1].value == 0.5, "체력 줄 = 그 사람의 체력")
	local placeText = nil
	for _, it in texts do
		if it.text == SCENES.scenes.hunt.name .. " · 채널 2" then
			placeText = it
		end
	end
	expect(placeText ~= nil, "다른 방의 파티원 = 체력 줄 자리에 맵 이름 · 채널")
	if placeText then
		eq(placeText.width, UI.hud.party.w, "맵 이름은 칸의 폭 안에")
		eq(placeText.opts.lines, 1, "한 줄(넘으면 줄인다)")
		expect(placeText.y + 9 <= PartyHud.ROW, "줄의 높이 안에")
	end
end

-- ---- ⑤ 글이 칸에 든다(한국어 · 영문) ----
do
	local pixelText = req("Client/ui/pixelText")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	pixelText.Register("small", KIT.font.small, {})
	pixelText.Register("body", KIT.font.body, {})
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	local longest = 0
	for code_i, code in { "ko", "en" } do
		Lang.set(code)
		local tr = function(t)
			return if code == "en" then Lang.t(t) else t
		end
		for _, word in { PartyWindow.NAVI_ON, PartyWindow.NAVI_OFF } do
			local bw = (pixelText.Measure(tr(word), "small"))
			expect(bw <= PartyWindow.NAVI_W - 6, ("%s: 단추 「%s」(폭 %d)가 %d 안에"):format(code, tr(word), bw, PartyWindow.NAVI_W - 6))
		end
		local tw = (pixelText.Measure(tr(PartyWindow.TITLE), "small"))
		expect(tw <= 160, ("%s: 제목 「%s」(폭 %d)"):format(code, tr(PartyWindow.TITLE), tw))
		local mw = (pixelText.Measure(tr("파티장"), "small"))
		expect(mw <= PartyWindow.MARK_W, ("%s: 「%s」(폭 %d)"):format(code, tr("파티장"), mw))
		local sw = (pixelText.Measure(tr(Place.SAME), "small"))
		expect(sw <= PartyWindow.PLACE_W, ("%s: 「%s」(폭 %d)"):format(code, tr(Place.SAME), sw))
		if code == "en" then
			expect(tr(PartyWindow.TITLE) ~= PartyWindow.TITLE and tr(Place.SAME) ~= Place.SAME, "영문이 있다(이 서버의 사람 · 같은 맵)")
			for _, why in { "지금은 초대할 수 없는 곳에 있다", "방금 초대한 사람이다 — 잠시 뒤에 다시 초대한다", "이 서버에 없는 사람이다" } do
				expect(tr(why) ~= why, "영문이 있다: " .. why)
			end
		end
		-- 가장 긴 맵 이름(+ 채널)이 한 줄을 넘는 곳은 …로 줄인다(lines = 1) — 여기서는 얼마나 긴지만 적어 둔다
		for key in SCENES.scenes do
			local pw = (pixelText.Measure(tr(Place.name(key)), "small"))
			longest = math.max(longest, pw)
		end
		expect(code_i >= 1, "")
	end
	Lang.set("ko")
	print(("[PARTY] 가장 긴 맵 이름의 폭 %d점(파티원 줄 %d · 목록 %d · 왼쪽 위 칸 130 — 넘으면 한 줄에서 줄여 적는다)"):format(longest, PartyWindow.PLACE_W, PartyWindow.NEAR_PLACE_W))
end
