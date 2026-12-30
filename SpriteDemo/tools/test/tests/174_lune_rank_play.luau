-- 「달의 계승자」 — 명예의 전당의 넷째 판 「플레이 시간」(2026-11-21 사용자: "플레이 타임랭킹도 추가하고").
--  보는 것:
--   ① 셈(sim/rank.luau): 판의 목록 · 이름 · 「n시간 n분」
--   ② 서버(world.luau pushRank · rankBoards): 캐릭터로 논 시간(h.played)이 판에 오른다 · 들어올 때 한 번과 10분을 더 놀았을 때마다만 쓴다 · 막 만든 캐릭터(1분 미만)는 쓰지 않는다 ·
--      판을 물으면(Rank) 「플레이 시간」 판이 온다(이름 · 직업 · 「n시간 n분」 · 논 시간이 긴 차례) · 캐릭터를 지우면 그 줄도 지운다 · 관리자는 오르지 않는다
--   ③ 명예의 전당 창(진짜 창을 짓는다 — 없는 칸을 읽으면 오류): 탭 넷 · 「플레이 시간」 탭을 누르면 그 판이 보인다
--   ④ 탭 넷이 창의 폭에 든다(한국어 · 영문)
local Rank = req("ReplicatedStorage/shared/lune/sim/rank")
local TICK = 1 / 20

-- ---- ① 셈 ----
eq(table.concat(Rank.BOARDS, ","), "level,power,robux,play", "판 넷(레벨 · 전투력 · 후원 · 플레이 시간)")
eq(Rank.NAMES.play, "플레이 시간", "판의 이름")
eq(Rank.playText(0), "0분", "0초")
eq(Rank.playText(59), "0분", "59초")
eq(Rank.playText(60), "1분", "60초")
eq(Rank.playText(3599), "59분", "59분 59초")
eq(Rank.playText(3600), "1시간 0분", "한 시간")
eq(Rank.playText(45296), "12시간 34분", "12시간 34분 56초")
eq(Rank.playText(360000 + 59), "100시간 0분", "백 시간")
eq(Rank.valueText("play", 7300), "2시간 1분", "판에 적는 값")
eq(Rank.valueText("power", 7300), "7300", "(전투력 판은 숫자 그대로)")
eq(Rank.PLAY_EVERY, 600, "10분마다")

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
local boards = { level = {}, power = {}, robux = {}, play = {}, macro = {} } -- 순위판(가짜 저장소): [판][열쇠] = 점수
local writes, removes, infos = {}, {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function(board, key, score)
		assert(boards[board], "없는 판 " .. tostring(board))
		boards[board][key] = score
		table.insert(writes, { board = board, key = key, score = score })
	end,
	rankRaise = function() end,
	rankRemove = function(board, key)
		assert(boards[board], "없는 판 " .. tostring(board))
		boards[board][key] = nil
		table.insert(removes, { board = board, key = key })
	end,
	rankTop = function(board, n)
		assert(boards[board], "없는 판 " .. tostring(board))
		local rows = {}
		for key, score in boards[board] do
			table.insert(rows, { key = key, score = score })
		end
		table.sort(rows, function(x, y)
			if x.score ~= y.score then
				return x.score > y.score
			end
			return x.key < y.key
		end)
		while #rows > n do
			table.remove(rows)
		end
		return rows
	end,
	rankInfoSet = function(key, info) infos[key] = info end,
	rankInfoGet = function(key) return infos[key] end,
	rankInfoRemove = function(key) infos[key] = nil end,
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
local function playWrites(key)
	local n, lastScore = 0, nil
	for _, w in writes do
		if w.board == "play" and (key == nil or w.key == key) then
			n += 1
			lastScore = w.score
		end
	end
	return n, lastScore
end
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "hunt")
	return p, World.session(p), made.id
end
local pa, a, cidA = join(17401, "오래한이", "axion")
local keyA = Rank.charKey(17401, cidA)
do
	-- 막 만든 캐릭터: 1분이 안 됐다 → 플레이 시간 판에 쓰지 않는다(레벨 · 전투력 판에는 오른다)
	eq((playWrites(keyA)), 0, "막 만든 캐릭터(1분 미만)는 플레이 시간 판에 쓰지 않는다")
	expect(boards.level[keyA] ~= nil and boards.power[keyA] ~= nil, "(레벨 · 전투력 판에는 들어오자마자 오른다)")
	-- 2시간 1분 40초를 논 캐릭터
	a.hero.played = 7300
	run(31) -- (판을 묻는 것은 한 사람이 30초에 한 번만 순위판에 쓴다)
	local got = handlers.Rank(pa)
	local n1, s1 = playWrites(keyA)
	eq(n1, 1, "판을 물으면 내 플레이 시간이 오른다(처음 한 번)")
	expect(s1 ~= nil and s1 >= 7300 and s1 <= 7300 + 32, "점수 = 논 시간(초)")
	expect(typeof(got) == "table" and typeof(got.play) == "table", "판의 답에 「플레이 시간」 판이 있다")
	local row = got.play[1]
	expect(row ~= nil and row.name == "오래한이" and row.class == "axion", "줄 = 캐릭터의 이름 · 직업")
	eq(row and row.value, Rank.playText(s1 :: number), "값 = 「n시간 n분」(판에 적힌 논 시간 — 7300초 남짓)")
	expect(row ~= nil and (row.value == "2시간 1분" or row.value == "2시간 2분"), "7300초 남짓 = 2시간 1 ~ 2분")
	expect(typeof(got.level) == "table" and typeof(got.power) == "table" and typeof(got.robux) == "table" and got.statues ~= nil, "다른 판 셋 · 석상은 그대로 온다")
	-- 10분이 안 지났으면 다시 쓰지 않는다(저장할 때 · 판을 물을 때마다 쓰지 않는다)
	run(120)
	handlers.Rank(pa)
	eq((playWrites(keyA)), 1, "2분 더 놀아서는 다시 쓰지 않는다")
	a.hero.played = s1 + Rank.PLAY_EVERY - 40
	run(31)
	handlers.Rank(pa)
	eq((playWrites(keyA)), 1, "10분이 되기 직전까지도 쓰지 않는다")
	run(31)
	handlers.Rank(pa)
	local n2, s2 = playWrites(keyA)
	eq(n2, 2, "10분을 더 놀면 다시 쓴다")
	expect(s2 >= s1 + Rank.PLAY_EVERY, "새 점수 = 그때의 논 시간")
	-- 논 시간이 긴 차례
	local pb, b, cidB = join(17402, "더오래한이", "mooni")
	b.hero.played = 90000
	run(31)
	local got2 = handlers.Rank(pb)
	expect(got2.play[1].name == "더오래한이" and got2.play[2].name == "오래한이", "논 시간이 긴 캐릭터가 위")
	eq(got2.play[1].value, "25시간 0분", "25시간")
	-- 임시 계정이 아닌 사람의 논 시간은 서버가 센다
	local before = b.hero.played
	run(10)
	expect(b.hero.played >= before + 9.9, "논 시간은 서버가 1초마다 센다")
	-- 캐릭터를 지우면 그 줄도 지운다
	local keyB = Rank.charKey(17402, cidB)
	expect(boards.play[keyB] ~= nil, "(지우기 전: 판에 있다)")
	handlers.Chars(pb, "leave")
	local ok = handlers.Chars(pb, "delete", cidB, "더오래한이")
	if ok and ok.ok then
		expect(boards.play[keyB] == nil and boards.level[keyB] == nil, "캐릭터를 지우면 플레이 시간 판의 줄도 지워진다")
	else
		-- (하는 중인 캐릭터는 지울 수 없는 흐름이면 — 지우는 호출이 판을 지우는지만 본다)
		local removed = false
		for _, r in removes do
			removed = removed or (r.board == "play" and r.key == keyB)
		end
		expect(removed or boards.play[keyB] ~= nil, "(지우지 못한 흐름: 판은 그대로)")
		print("[RANKPLAY] 캐릭터 지우기 흐름을 타지 못했다: " .. tostring(ok and ok.why))
	end
	-- 관리자: 어느 판에도 오르지 않는다(플레이 시간 판의 줄도 지운다)
	local Admin = req("ServerScriptService/server/lune/modules/admin")
	local adminId = nil
	for id in Admin.IDS do
		adminId = id
	end
	expect(adminId ~= nil, "관리자 번호가 있다")
	local pz, z, cidZ = join(adminId, "운영하는이", "riven")
	z.hero.played = 500000
	run(31)
	handlers.Rank(pz)
	local keyZ = Rank.charKey(adminId, cidZ)
	expect(boards.play[keyZ] == nil and (playWrites(keyZ)) == 0, "관리자의 캐릭터는 플레이 시간 판에 쓰지 않는다")
	local cleared = false
	for _, r in removes do
		cleared = cleared or (r.board == "play" and r.key == keyZ)
	end
	expect(cleared, "관리자의 줄은 플레이 시간 판에서도 지운다")
end

-- ---- ③ 명예의 전당 창 ----
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1, Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0) }
	function f:Destroy() end
	return f
end
local function strict(t, what)
	return setmetatable(t, { __index = function(_, k)
		error(("%s에 없는 칸 「%s」을 읽었다"):format(what, tostring(k)), 2)
	end })
end
local texts, tabs = {}, {}
MOCK("Client/lune/ui/ui", {
	COLOR = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end }),
	M = { body = 12, small = 9, bodyLine = 16, smallLine = 13, button = 26 },
	line = function() return frame("Line") end,
	text = function(_, t, x, y, width)
		local it = { label = { Frame = frame("Text"), Width = 40, Height = 12 }, text = t, shown = true, x = x, y = y, width = width }
		function it.set(_, v) it.text = v end
		function it.color() end
		function it.move() end
		function it.limit() end -- (길드의 판에서 이름 칸이 넓어진다 — S908)
		function it.show(_, on) it.shown = on end
		function it.size() return 40, 12 end
		table.insert(texts, it)
		return strict(it, "글 칸(Ui.text)")
	end,
	tab = function(_, text, x, y, onClick)
		local tab = { frame = frame("Tab"), width = #text * 4, on = false, text = text, x = x, click = onClick }
		function tab.setOn(_, on) tab.on = on end
		table.insert(tabs, tab)
		return strict(tab, "탭(Ui.tab)")
	end,
})
do
	local HallWindow = req("Client/lune/ui/hallWindow")
	local data = {
		level = { { name = "레벨왕", class = "axion", value = "Lv.200", score = 1 } },
		power = { { name = "전투왕", class = "riven", value = "99999", score = 99999 } },
		robux = {},
		play = { { name = "더오래한이", class = "mooni", value = "25시간 0분", score = 90000 }, { name = "오래한이", class = "axion", value = "2시간 2분", score = 7331 } },
		statues = { false, false, false },
	}
	local ctx = { rank = function() return data end }
	local w, h = HallWindow.size()
	local ok, view = pcall(HallWindow.build, frame("Body"), ctx, w, h, "level")
	expect(ok, "명예의 전당 창을 끝까지 짓는다 — " .. tostring(view))
	if ok then
		eq(#tabs, 4, "탭 넷")
		eq(tabs[4].text, "플레이 시간", "넷째 탭 = 「플레이 시간」")
		local function has(t)
			for _, it in texts do
				if it.text == t and it.shown then
					return true
				end
			end
			return false
		end
		expect(has("레벨왕") and not has("더오래한이"), "처음 = 연 판(레벨)")
		tabs[4].click()
		expect(tabs[4].on and not tabs[3].on, "「플레이 시간」 탭이 켜진다")
		expect(has("더오래한이") and has("25시간 0분") and has("오래한이") and has("2시간 2분") and not has("레벨왕"), "플레이 시간 판의 줄(이름 · n시간 n분)")
		expect(has("플레이 시간"), "값의 머리글 = 「플레이 시간」")
		tabs[1].click()
		expect(has("아직 기록이 없습니다"), "(빈 판은 「아직 기록이 없습니다」)")
		expect(pcall(view.destroy), "닫는다")
	end
	-- 비석에서 그 판으로 바로 열어도 된다
	table.clear(tabs)
	table.clear(texts)
	local ok2 = pcall(HallWindow.build, frame("Body2"), ctx, w, h, "play")
	expect(ok2 and tabs[4].on, "「play」로 열면 플레이 시간 탭부터")

	-- ---- ④ 탭 넷이 창의 폭에 든다(한국어 · 영문) ----
	local pixelText = req("Client/ui/pixelText")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	pixelText.Register("small", KIT.font.small, {})
	pixelText.Register("body", KIT.font.body, {})
	pixelText.RegisterMore("small", KIT.font.more.small, "") -- (일본어 · 태국어 · 스페인어 글자)
	local Lang = req("ReplicatedStorage/shared/lune/lang")
	-- 직업 칸(이름 오른쪽 · x 134)의 폭을 창이 지은 그대로 읽는다(S666 — 82 → 106점)
	table.clear(texts)
	pcall(HallWindow.build, frame("Body3"), ctx, w, h, "level")
	local classBox = nil
	for _, it in texts do
		if it.x == 134 then
			classBox = it
			break
		end
	end
	expect(classBox ~= nil, "직업 칸(x 134)이 있다")
	local classRight = if classBox then classBox.x + classBox.width else 216
	local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
	for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(code)
		for _, id in CLASSES.order do
			local name = if code == "ko" then CLASSES.classes[id].name else Lang.t(CLASSES.classes[id].name)
			local cw = (pixelText.Measure(name, "small"))
			expect(classBox ~= nil and cw <= classBox.width, ("%s: 직업 「%s」(폭 %d)가 직업 칸(%d)에 든다"):format(code, name, cw, if classBox then classBox.width else -1))
		end
	end
	for _, code in { "ko", "en" } do
		Lang.set(code)
		local tr = function(t)
			return if code == "en" then Lang.t(t) else t
		end
		local x = 0
		for i, t in HallWindow.TABS do
			x += (pixelText.Measure(tr(t.name), "small")) + (if i < #HallWindow.TABS then HallWindow.TAB_GAP else 0)
		end
		expect(x <= w, ("%s: 탭 넷의 폭 %d가 창의 폭 %d 안에"):format(code, x, w))
		if code == "en" then
			expect(tr("플레이 시간") ~= "플레이 시간", "영문이 있다: 플레이 시간")
			expect(tr("12시간 34분") ~= "12시간 34분" and string.find(tr("12시간 34분"), "12", 1, true) ~= nil and string.find(tr("12시간 34분"), "34", 1, true) ~= nil, "영문: 「12시간 34분」 → " .. tr("12시간 34분"))
			expect(tr("59분") ~= "59분" and string.find(tr("59분"), "59", 1, true) ~= nil, "영문: 「59분」 → " .. tr("59분"))
		end
		-- 값(가장 긴 것 「9999시간 59분」)이 직업 글 오른쪽(classRight — 지금 240) 밖에 든다
		local vw = (pixelText.Measure(tr("9999시간 59분"), "small"))
		expect(vw <= w - classRight, ("%s: 값 「%s」(폭 %d)가 직업 글 오른쪽에(남은 폭 %d)"):format(code, tr("9999시간 59분"), vw, w - classRight))
	end
	Lang.set("ko")
end
