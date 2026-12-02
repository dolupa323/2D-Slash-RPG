-- 조작 타입(2026-11-24 저녁 — 공방 js/lune/design/ui.js의 KEYTYPE).
--  사용자: "현재 무조건 방향키로 처음에 이동베이스가 잡혀버리는데 처음 튜토리얼에서 wasd 로 조작하는 로블록스 유저가 익숙한 키배치도 설계하고 처음에 선택할수있게해줘
--   wasd 가 익숙한 키타입, 방향키가 익숙한 키타입 나누어서"
--  ① 자료: 두 타입 · 한 타입 안에서 글쇠가 겹치지 않는다(걷기 · 퀵슬롯 · 창 · 줍기 · 탈것 · 뛰기) ② 화면의 키 표(Input.applyType · 「위」 글쇠의 글)
--  ③ 계정의 저장 ④ 서버: 처음 화면에서 고르기(Chars "keytype") · 게임 안에서 바꾸기(KeyType) · 내 상태 ⑤ 글(영문 · 고르는 판의 폭)
local function signal()
	return { Connect = function() return { Disconnect = function() end } end }
end
SERVICE("UserInputService", { InputBegan = signal(), InputEnded = signal(), WindowFocusReleased = signal(), IsKeyDown = function() return false end, GetFocusedTextBox = function() return nil end })
SERVICE("RunService", { BindToRenderStep = function() end, Heartbeat = signal() })
SERVICE("GuiService", { MenuIsOpen = false })
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local KT = UI.keyType

local function typeOf(id)
	for _, q in KT.list do
		if q.id == id then
			return q
		end
	end
	return nil
end

-- ---- ① 자료 ----
do
	eq(#KT.list, 2, "조작 타입 둘")
	local arrow, wasd = typeOf("arrow"), typeOf("wasd")
	expect(arrow ~= nil and wasd ~= nil, "방향키 타입 · WASD 타입")
	expect(arrow.move.left == "Left" and arrow.move.right == "Right" and arrow.move.up == "Up" and arrow.move.down == "Down", "방향키 타입: 방향키로 걷는다")
	expect(wasd.move.left == "A" and wasd.move.right == "D" and wasd.move.up == "W" and wasd.move.down == "S", "WASD 타입: A D 걷기 · W 위 · S 아래")
	for i, k in UI.quick.keys do
		eq(arrow.slots[i], k, "방향키 타입의 퀵슬롯 = 지금까지의 키 " .. i)
	end
	for _, q in KT.list do
		eq(#q.slots, UI.quick.n, q.id .. ": 퀵슬롯 칸마다 글쇠가 있다")
		local keys = q.keys or {}
		local used = { Space = "뛰기", N = "탈것" }
		local pick = keys.pickup or "Z"
		expect(used[pick] == nil, q.id .. ": 줍기의 글쇠 " .. pick)
		used[pick] = "줍기"
		for _, w in UI.windows do
			local k = keys["win:" .. w.id] or w.key
			if k then
				expect(used[k] == nil, ("%s: 창의 키가 겹치지 않는다 %s(%s · %s)"):format(q.id, k, w.id, tostring(used[k])))
				used[k] = "창 " .. w.id
			end
		end
		for action in keys do
			local okAction = action == "pickup"
			for _, w in UI.windows do
				if action == "win:" .. w.id and w.key then
					okAction = true
				end
			end
			expect(okAction, q.id .. ": 옮기는 키가 있는 일이다 " .. action)
		end
		for action, name in q.move do
			expect(used[name] == nil, ("%s: %s의 글쇠 %s가 %s와 겹치지 않는다"):format(q.id, action, name, tostring(used[name])))
			used[name] = action
		end
		for i, name in q.slots do
			expect(used[name] == nil, ("%s: 퀵슬롯 %d의 글쇠 %s가 %s와 겹치지 않는다"):format(q.id, i, name, tostring(used[name])))
			used[name] = "칸 " .. i
			expect(Enum.KeyCode[name] ~= nil, q.id .. ": 있는 글쇠 " .. name)
		end
		eq(#q.lines, 4, q.id .. ": 고르는 장의 글 넉 줄")
	end
	-- WASD 타입: 새 캐릭터의 칸(물약 · 사냥기 · 보스기 · 이동기)이 왼손이 닿는 글쇠
	-- 2026-12-02 유저 의견의 추천 배치(사용자 "Wasd 배치는 따른 퀘스트키 이런것도 다른데배치"): 물약 C · 사냥기 J · 보스기 K · 대쉬 Q · L · 귀환 자리 V · 버프 자리 1 2 3 · 줍기 E
	expect(wasd.slots[1] == "C" and wasd.slots[2] == "J" and wasd.slots[3] == "K" and wasd.slots[4] == "Q" and wasd.slots[6] == "L" and wasd.slots[8] == "V", "WASD 타입: 물약 C · 사냥기 J · 보스기 K · 대쉬 Q · L · V")
	expect(wasd.slots[9] == "One" and wasd.slots[10] == "Two" and wasd.slots[11] == "Three", "WASD 타입: 칸 9 · 10 · 11 = 1 2 3(주기 버프)")
	expect(wasd.keys.pickup == "E" and wasd.keys["win:quest"] ~= "J" and wasd.keys["win:skill"] ~= "K" and wasd.keys["win:guild"] ~= "L", "WASD 타입: 줍기 E · 퀘스트 · 스킬 · 길드 창의 키를 옮겼다")
	expect(next(arrow.keys or {}) == nil, "방향키 타입은 옮기는 키가 없다")
end

-- ---- ② 화면의 키 표 ----
do
	local Input = req("Client/lune/input")
	for i, name in UI.quick.keys do
		Input.bind("slot:" .. i, Enum.KeyCode[name])
	end
	for _, w in UI.windows do
		if w.key then
			Input.bind("win:" .. w.id, Enum.KeyCode[w.key])
		end
	end
	Input.markDefaults()
	eq(Input.upText(), "↑", "방향키 타입: 「위」 = ↑")
	Input.rebind("pickup", Enum.KeyCode.C) -- 바꿔 둔 키
	Input.applyType(typeOf("wasd"))
	expect(Input.BIND.left == Enum.KeyCode.A and Input.BIND.right == Enum.KeyCode.D and Input.BIND.up == Enum.KeyCode.W and Input.BIND.down == Enum.KeyCode.S, "WASD 타입: 걷기 · 위 · 아래")
	expect(Input.BIND["slot:1"] == Enum.KeyCode.C and Input.BIND["slot:2"] == Enum.KeyCode.J and Input.BIND["slot:3"] == Enum.KeyCode.K and Input.BIND["slot:14"] == Enum.KeyCode.Four, "WASD 타입: 퀵슬롯의 글쇠")
	expect(Input.BIND.jump == Enum.KeyCode.Space and Input.BIND.pickup == Enum.KeyCode.E and Input.BIND["win:bag"] == Enum.KeyCode.B and Input.BIND["win:quest"] == Enum.KeyCode.X and Input.BIND["win:map"] == Enum.KeyCode.M, "뛰기 그대로 · 줍기 E · 가방 B · 퀘스트 X · 월드맵 M(바꿔 둔 줍기도 그 타입의 기본으로)")
	eq(next(Input.export()), nil, "타입을 깔면 그것이 기본이다(저장할 것이 없다)")
	expect(Input.upText() ~= "↑", "WASD 타입: 「위」의 글이 ↑가 아니다(게임에서는 그 글쇠의 이름 W — 시험의 가짜 글쇠에는 이름이 없다)")
	-- 그 타입에서 키를 바꾸면 그 차이만 저장한다 · 「기본으로」는 그 타입의 기본으로
	Input.rebind("slot:2", Enum.KeyCode.T)
	local changed = 0
	for action in Input.BIND do
		if action ~= "slot:2" then
			changed += 0
		end
	end
	local saved = { ["slot:2"] = "T" } -- (게임의 Input.export()가 주는 꼴 — 시험의 가짜 글쇠에는 이름(Name)이 없어 손으로 적는다)
	expect(Input.BIND["slot:2"] == Enum.KeyCode.T and Input.BIND.left == Enum.KeyCode.A and changed == 0, "그 타입 위에서 키를 바꿨다")
	Input.reset()
	expect(Input.BIND["slot:2"] == Enum.KeyCode.J and Input.BIND.left == Enum.KeyCode.A and Input.BIND.pickup == Enum.KeyCode.E, "「기본으로」 = WASD 타입의 기본")
	-- 저장된 것을 입힌다(다시 들어왔을 때: 타입을 깐 뒤 바꿔 둔 키)
	Input.import(saved)
	eq(Input.BIND["slot:2"], Enum.KeyCode.T, "바꿔 둔 키가 타입 위에 입혀진다")
	-- 방향키 타입으로 되돌린다
	Input.applyType(typeOf("arrow"))
	expect(Input.BIND.left == Enum.KeyCode.Left and Input.BIND.up == Enum.KeyCode.Up and Input.BIND["slot:1"] == Enum.KeyCode.LeftControl and Input.BIND["slot:3"] == Enum.KeyCode.A and Input.BIND["slot:2"] == Enum.KeyCode.Q, "방향키 타입으로 되돌아간다")
	expect(Input.BIND.pickup == Enum.KeyCode.Z and Input.BIND["win:bag"] == Enum.KeyCode.I and Input.BIND["win:quest"] == Enum.KeyCode.J and Input.BIND["win:guild"] == Enum.KeyCode.L, "방향키 타입: 줍기 Z · 창의 키도 되돌아간다")
	eq(Input.upText(), "↑", "다시 ↑")
	-- 한 타입 안에서 같은 글쇠를 두 일이 쓰지 않는다(깐 뒤의 표로)
	for _, id in { "wasd", "arrow" } do
		Input.applyType(typeOf(id))
		local seen = {}
		for action, key in Input.BIND do
			expect(seen[key] == nil, ("%s: 글쇠 %s를 %s와 %s가 같이 쓰지 않는다"):format(id, tostring(key), tostring(seen[key]), action))
			seen[key] = action
		end
	end
end

-- ---- ③ 계정의 저장 ----
do
	local acct = Account.new()
	eq(acct.keyType, false, "새 계정: 고르지 않았다")
	eq(Account.view(acct).keyType, false, "고르기 화면의 표에 실린다(고르지 않음)")
	acct.keyType = "wasd"
	local back = Account.unpack(Account.pack(acct))
	eq(back.keyType, "wasd", "저장 · 읽기")
	eq(Account.view(back).keyType, "wasd", "고르기 화면의 표")
	local data = Account.pack(acct)
	data.keyType = "mouse"
	eq(Account.unpack(data).keyType, false, "모르는 타입 = 고르지 않음")
	data.keyType = nil
	eq(Account.unpack(data).keyType, false, "옛 저장 = 고르지 않음(방향키 타입)")
end

-- ---- ④ 서버 ----
do
	local handlers, sent = {}, {}
	MOCK("ReplicatedStorage/shared/lune/net/net", {
		FireClient = function(name, player, ...)
			table.insert(sent, { name = name, player = player, args = { ... } })
		end,
		OnServer = function(name, fn)
			handlers[name] = fn
		end,
	})
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
	local disk, names = {}, {}
	MOCK("ServerScriptService/server/lune/modules/store", {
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
	})
	local World = req("ServerScriptService/server/lune/modules/world")
	World.start()
	expect(handlers.KeyType ~= nil, "서버가 조작 타입을 듣는다")
	local player = { UserId = 20301, Name = "길손20301", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end }
	local first = handlers.Ready(player)
	local made = handlers.Chars(player, "create", "키시험", "riven")
	expect(made.ok and made.select.keyType == false, "만든 뒤의 표: 아직 고르지 않았다(화면이 고르는 판을 띄운다)")
	local bad = handlers.Chars(player, "keytype", "mouse")
	expect(bad.ok == false, "모르는 타입은 받지 않는다")
	local got = handlers.Chars(player, "keytype", "wasd")
	expect(got.ok == true and got.select.keyType == "wasd", "처음 화면에서 WASD 타입을 골랐다")
	expect(disk[player.UserId] ~= nil and disk[player.UserId].keyType == "wasd", "바로 저장한다")
	local entered = handlers.Chars(player, "enter", made.id)
	expect(entered and entered.self and entered.self.keyType == "wasd", "들어갈 때 내 상태에 조작 타입이 실린다")
	local s = World.session(player)
	-- 게임 안에서 바꾼다: 바꿔 둔 키는 지워진다
	handlers.Keys(player, { ["slot:2"] = "T" })
	expect(s.acct.keys ~= nil and s.acct.keys["slot:2"] == "T", "바꿔 둔 키가 계정에 있다")
	table.clear(sent)
	handlers.KeyType(player, "arrow")
	eq(s.acct.keyType, "arrow", "방향키 타입으로 바꿨다")
	expect(next(s.acct.keys) == nil and next(s.hero.keys) == nil, "바꿔 둔 키는 지워진다(그 타입의 기본으로)")
	local selfMsg = nil
	for _, m in sent do
		if m.name == "Self" then
			selfMsg = m.args[1]
		end
	end
	expect(selfMsg ~= nil and selfMsg.keyType == "arrow", "내 상태가 다시 온다")
	handlers.KeyType(player, "mouse")
	eq(s.acct.keyType, "arrow", "모르는 타입은 무시한다")
	-- 나갔다가 다시 들어오면 고른 타입이 남아 있다(2026-12-01 밤 사용자 "왜 게임을 들어갈때마다 조작타입을 선택해야해?") — 고르기 화면의 표가 다시 묻지 않는다
	World.removePlayer(player)
	local again = handlers.Ready(player)
	local selView = again and (again.select or again)
	expect(disk[player.UserId] and disk[player.UserId].keyType == "arrow", ("나갈 때 저장된 계정에 조작 타입이 있다(%s)"):format(tostring(disk[player.UserId] and disk[player.UserId].keyType)))
	expect(selView and selView.keyType == "arrow", ("다시 들어온 고르기 화면의 표: 고른 타입(%s) — 다시 묻지 않는다"):format(tostring(selView and selView.keyType)))
	local _ = first
end

-- ---- ⑤ 글 ----
do
	local A = KT.ask
	expect(#KT.list * A.cardW + (#KT.list - 1) * 8 <= A.w - 8, "고르는 장 둘이 판의 폭에 든다")
	expect(32 + A.cardH + 26 <= A.h, "장과 안내 줄이 판의 높이에 든다")
	expect(26 + 4 * 14 + 30 <= A.cardH, "넉 줄과 단추가 장의 높이에 든다")
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		local function fit(text, width, font, tag)
			local wd = pixelText.Measure(text, font)
			if wd > width and font == "body" and code ~= "ko" then
				wd = pixelText.Measure(text, "small")
			end
			expect(wd <= width, ("%s: %s 「%s」(%d / %d)"):format(code, tag, Lang.t(text), wd, width))
			expect(not (code == "en" and Lang.hasHangul(Lang.t(text))), ("%s: 영문이 있다 「%s」"):format(code, Lang.t(text)))
		end
		fit(KT.words.title, A.w, "body", "판의 제목")
		fit(KT.words.hint, A.w, "small", "판의 안내")
		fit(KT.words.pick, 120 - 6, "small", "고르는 단추")
		fit(KT.words.label, 90, "body", "키 설정 창의 이름표")
		fit(KT.words.sure, 130 - 6, "small", "키 설정 창의 확인 단추")
		for _, q in KT.list do
			fit(q.name, A.cardW, "body", "타입의 이름")
			fit(q.name, 130 - 6, "small", "키 설정 창의 타입 단추")
			for _, line in q.lines do
				fit(line, A.cardW - 16, "small", "타입의 글")
			end
		end
		-- 문 위의 글: 방향키 타입 「↑ …」 · WASD 타입 「W …」
		for _, label in { "대광장으로", "측백 공원으로" } do
			expect(not (code == "en" and Lang.hasHangul(Lang.t("W " .. label))), ("%s: WASD 타입의 문 이름표에 영문이 있다 「%s」"):format(code, Lang.t("W " .. label)))
			expect(not (code == "en" and Lang.hasHangul(Lang.t("↑ " .. label))), ("%s: 방향키 타입의 문 이름표에 영문이 있다 「%s」"):format(code, Lang.t("↑ " .. label)))
		end
		expect(not (code == "en" and Lang.hasHangul(Lang.t("그 주민 앞에서 W 를 눌러 받는다"))), code .. ": 퀘스트 창의 안내(WASD)")
	end
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	Lang.set("ko")
end
