-- 「설날 대축제」의 화면(2026-12-23 S846 — client/lune/folkView.luau · ui/folkTab.luau · ui/seolWindow.luau · ui/winterWindow.luau의 둘째 축제)
--  진짜 Ui · 진짜 도트 글씨 · 진짜 Sprite · 진짜 서버(folkGame.luau)로 짓고 키 · 손가락을 눌러 본다(시험 254와 같은 가짜 환경).
--  ① 놀이마다: 판 열기(창을 닫고 화면을 덮는다) · 준비 동안의 누름은 받지 않는다 · 키로 끝까지 · 서버가 다시 센 점수 = 화면의 점수 · 결과판 · 「한 번 더」 · 「나가기」
--  ② 폰: 화면의 왼쪽 반 · 오른쪽 반(제기차기) · 아무 데나(연날리기 · 투호) · 누른 채 판 밖에서 떼도 뗀 것으로
--  ③ 화면 크기가 바뀌어도 이어진다 · 여섯 직업(궁수까지)의 동작 · 소품의 그림
--  ④ 창: 둘째 축제는 「놀이」가 맨 앞 · 놀이를 고르고 「시작」 · 「윷판 열기」 · 상점 두 칸 · 여섯 장의 여정 · 달집 · 설 연휴 선물 창
--  ⑤ 한국어 · 영문 · 스페인어 · 태국어 · 일본어: 새 글이 잘리지 않는다 · 한글이 남지 않는다
local Folk = req("ReplicatedStorage/shared/lune/sim/folk")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Seolday = req("ReplicatedStorage/shared/lune/sim/seolday")
local Days = req("ReplicatedStorage/shared/lune/sim/days")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local D, W, HZ, DT = Folk.DATA, Folk.DATA.words, Folk.HZ, Folk.DT
do
	local G = req("ReplicatedStorage/shared/lune/config/game")
	eq(D.view[1] * D.zoom, G.VIEW_W, "보이는 판의 폭 x 배율 = 게임 화면의 폭")
	eq(D.view[2] * D.zoom, G.VIEW_H, "보이는 판의 높이 x 배율 = 게임 화면의 높이")
	-- 놀이마다 제 배경 · 그림 조각(2026-12-30 S916)
	local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
	local KIT = req("ReplicatedStorage/shared/lune/data/seol.generated").kit
	for _, g in D.games do
		expect(ASSETS[D.art.back[g.id]] ~= nil and ASSETS[D.art.back[g.id]] ~= "", g.name .. ": 배경 그림이 올라가 있다 " .. tostring(D.art.back[g.id]))
		expect(KIT.parts[D.hud.life[g.id]] ~= nil, g.name .. ": 남은 목숨의 그림")
		expect((g.ground or D.ground) >= 140 and (g.ground or D.ground) <= 170, g.name .. ": 땅의 윗줄")
	end
	for _, img in { KIT.img, "yut_bg2.png", "yut_bg4.png", "yut_kit.png", "yut_tok.png" } do
		expect(ASSETS[img] ~= nil and ASSETS[img] ~= "", "그림이 올라가 있다 " .. img)
	end
	for _, id in D.art.town.list do
		expect(KIT.parts[id] ~= nil, "지나가는 마을의 조각 " .. id)
	end
	for _, p in { "jegi0", "jegi1", "jegi2", "spot0", "spot1", "ring0", "ring11", "key_l", "key_r", "mark", "hand", "warn", "field", "hit0", "hit1", "hit2" } do
		expect(KIT.parts[p] ~= nil, "그림 조각 " .. p)
	end
	for _, a in { "pig", "dog", "sheep", "cow", "horse" } do
		expect((KIT.runs[a] or 0) >= 12, "달리는 짐승은 열두 장 — " .. a)
	end
end

-- ---------- 가짜 환경(진짜 Ui가 쓰는 것) ----------
Rect = { new = function(a, b, c, d) return { Min = { X = a, Y = b }, Max = { X = c, Y = d } } end }
local new0 = Instance.new
Instance.new = function(c)
	local i = new0(c)
	rawset(i, "Destroy", function(self)
		rawset(self, "Parent", nil)
		rawset(self, "destroyed", true)
	end)
	rawset(i, "GetPropertyChangedSignal", function() return { Connect = function() return { Disconnect = function() end } end } end)
	rawset(i, "FindFirstChild", function() return nil end)
	rawset(i, "ClearAllChildren", function(self)
		for _, q in CREATED do
			if rawget(q, "Parent") == self then
				rawset(q, "Parent", nil)
			end
		end
	end)
	local attrs = {}
	rawset(i, "GetAttribute", function(_, k)
		return attrs[k]
	end)
	rawset(i, "SetAttribute", function(_, k, v)
		attrs[k] = v
	end)
	return i
end
local function signal()
	local s = { fns = {} }
	function s:Connect(fn)
		table.insert(self.fns, fn)
		return {
			Disconnect = function()
				for i, f in s.fns do
					if f == fn then
						table.remove(s.fns, i)
						break
					end
				end
			end,
		}
	end
	function s:Fire(...)
		for _, f in table.clone(self.fns) do
			f(...)
		end
	end
	return s
end
local UIS = { InputBegan = signal(), InputEnded = signal(), TouchEnabled = false, KeyboardEnabled = true, GetFocusedTextBox = function() return nil end }
SERVICE("UserInputService", UIS)
SERVICE("RunService", { BindToRenderStep = function() end, UnbindFromRenderStep = function() end, IsStudio = function() return false end, RenderStepped = signal(), Heartbeat = signal() })
SERVICE("Players", { LocalPlayer = { UserId = 1 } })
local holder = Instance.new("Frame")
holder.Name = "Holder"
local viewF = Instance.new("Frame")
viewF.Name = "View"
viewF.Parent = holder
local resizeFns = {}
MOCK("Client/lune/stage", {
	uiW = 960,
	uiH = 540,
	uiScale = 1,
	ratio = 2,
	scale = 2.5,
	cutPxX = 0, -- (게임 세계를 키워 둘레를 자르지 않았다 — stage.luau 「(다)」 · S798h)
	cutPxY = 0,
	insetLeft = 0,
	insetTop = 0,
	view = viewF,
	onResize = function(fn)
		table.insert(resizeFns, fn)
		return function() end
	end,
	touchLike = function()
		return false
	end,
	image = function(parent, name, image, w, h)
		local l = Instance.new("ImageLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.ScaleType = "ScaleType.Stretch"
		l.Size = UDim2.fromOffset(w, h)
		l.Image = image
		l.Parent = parent
		return l
	end,
})
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
MOCK("Client/modules/ui/pixelText", pixelText)
local Ui = req("Client/lune/ui/ui")
-- 글 · 단추를 적어 둔다(진짜 Ui를 그대로 부르고 값만 따라간다)
local texts, buttons = {}, {}
local text0, button0 = Ui.text, Ui.button
Ui.text = function(parent, value, x, y, width, o)
	local it = text0(parent, value, x, y, width, o)
	local rec = { parent = parent, value = value, item = it, width = width, opts = o or {}, on = true }
	local set0, show0 = it.set, it.show
	it.set = function(self, v)
		rec.value = v
		return set0(self, v)
	end
	it.show = function(self, on)
		rec.on = on
		return show0(self, on)
	end
	table.insert(texts, rec)
	return it
end
Ui.button = function(parent, text, x, y, w, onClick, o)
	local b = button0(parent, text, x, y, w, onClick, o)
	table.insert(buttons, { text = text, click = onClick, item = b, parent = parent })
	return b
end
local cuts = {}
pixelText.OnCut = function(kind, text, w)
	table.insert(cuts, ("%s %s (%s)"):format(kind, text, tostring(w)))
end

local FG = req("ServerScriptService/server/lune/modules/folkGame")
local NOW = Days.at({ 2027, 1, 10 }, 9) + 12 * 3600
Winter.clock = function() return NOW end
req("ReplicatedStorage/shared/lune/sim/eventTab").clock = function() return NOW end
local acct = Account.new()
acct.wn = Winter.new()
local me = { player = { UserId = 7 }, name = "Garam", acct = acct }
local rv, gave = 0.2, 0
local deps = {
	at = function() return NOW end,
	canRun = function() return true end,
	clock = function() return clock.now end,
	rng = function() rv = (rv * 7.3 + 0.11) % 1 return rv end,
	give = function(_s, n) gave += n return true end,
	title = function() end,
	saveSoon = function() end,
	name = function(s) return s.name end,
	rankTop = function() return true, { { key = "9", score = 1204 }, { key = "8", score = 88 } } end,
	rankName = function(uid) return "Player" .. uid end,
}
local FV = req("Client/lune/folkView")
local who, touch, lastEnd, sfx = "riven", false, nil, {}
local closedN, winsN = 0, 0
FV.init({
	invoke = function(action, a)
		local r = FG.on(me, action, a, deps)
		if action == "end" then
			lastEnd = r
		end
		return r
	end,
	hero = function() return { who = who, look = nil } end,
	keys = function() return { side = { Enum.KeyCode.A, Enum.KeyCode.D }, mid = { Enum.KeyCode.Space, Enum.KeyCode.W } } end,
	keyName = function() return "Space" end,
	touch = function() return touch end,
	closeWins = function() winsN += 1 end,
	sfx = function(k) sfx[k] = (sfx[k] or 0) + 1 end,
	closed = function() closedN += 1 end,
})
local function alive(inst): boolean
	local p = inst
	while p do
		if rawget(p, "destroyed") or (p ~= holder and rawget(p, "Parent") == nil) then
			return false
		end
		if rawget(p, "Visible") == false then
			return false
		end
		p = rawget(p, "Parent")
	end
	return true
end
local function named(name: string)
	for i = #CREATED, 1, -1 do
		local x = CREATED[i]
		if rawget(x, "Name") == name and alive(x) then
			return x
		end
	end
	return nil
end
local function shownTexts()
	local out = {}
	for _, t in texts do
		if t.on and type(t.value) == "string" and t.value ~= "" and alive(t.parent) then
			table.insert(out, t.value)
		end
	end
	return out
end
local function hasText(want: string): boolean
	return table.find(shownTexts(), want) ~= nil
end
local function press(name: string): boolean -- 이름 붙은 단추를 누른다
	for i = #buttons, 1, -1 do
		local b = buttons[i]
		if rawget(b.item.frame, "Name") == name and alive(b.item.frame) then
			b.click()
			return true
		end
	end
	return false
end
local function key(code, on: boolean)
	local input = { UserInputType = Enum.UserInputType.Keyboard, KeyCode = code }
	if on then
		UIS.InputBegan:Fire(input, code == Enum.KeyCode.Left or code == Enum.KeyCode.Right) -- (← →는 진짜 로블록스에서 늘 「처리됨」으로 온다 — 2026-12-30 S921)
	else
		UIS.InputEnded:Fire(input, false)
	end
end
local function frame()
	clock.now += DT
	FV.update(DT)
end
-- 누름 번호 → 키(1 · 2 = 가운데 · 3 · 5 = 왼쪽 · 4 · 6 = 오른쪽)
local CODE = { [1] = { Enum.KeyCode.Space, true }, [2] = { Enum.KeyCode.Space, false }, [3] = { Enum.KeyCode.Left, true }, [5] = { Enum.KeyCode.Left, false }, [4] = { Enum.KeyCode.Right, true }, [6] = { Enum.KeyCode.Right, false } }
local FINGER = {}
local function tap(side: string, on: boolean)
	local btn = named("Tap")
	rawset(btn, "AbsolutePosition", { X = 0, Y = 0 })
	rawset(btn, "AbsoluteSize", { X = 960, Y = 540 })
	if on then
		local x = if side == "left" then 100 else 700
		FINGER[side] = { UserInputType = Enum.UserInputType.Touch, Position = { X = x, Y = 200 } }
		btn.InputBegan:Fire(FINGER[side])
	elseif FINGER[side] then
		UIS.InputEnded:Fire(FINGER[side], true) -- (판 밖에서 떼도)
		FINGER[side] = nil
	end
end
local function open(id: string)
	local r = FV.begin(id)
	expect(r.ok and FV.active(), id .. ": 판이 열린다")
	return FV.state()
end
local function ready()
	local R = FV.state()
	local n = 0
	while R.phase == "ready" and n < 600 do
		frame()
		n += 1
	end
	expect(R.phase == "run", R.game .. ": 준비가 끝나면 시작한다")
end
-- 잘하는 손의 누름을 키(손가락)로 넣으며 끝까지(또는 secs초까지)
local function run(id: string, byTouch: boolean?, secs: number?)
	local R = FV.state()
	local mem, n = {}, 0
	while R.phase == "run" and n < (secs or 400) * HZ do
		for _, c in Folk.pilot(R.st, mem) do
			if byTouch then
				local side = if c == 4 or c == 6 then "right" else "left"
				if id == "kite" or id == "tuho" then
					side = "right"
				end
				tap(side, c == 1 or c == 3 or c == 4)
				if (id == "jegi") and (c == 3 or c == 4) then
					tap(side, false)
				end
			else
				key(CODE[c][1], CODE[c][2])
				if c == 3 or c == 4 then
					if id == "jegi" then
						key(CODE[c][1], false)
					end
				end
			end
		end
		frame()
		n += 1
	end
	return R
end
local function settle()
	for _ = 1, 3 * HZ do
		frame()
	end
end

-- ③ 동작 · 그림
for _, w in { "riven", "axion", "reaper", "salamander", "mooni", "bow" } do
	local c = CHARS.chars[w]
	for _, clip in { "idle", "run", "jump", "fall" } do
		expect(c and c.clips[clip] and #c.clips[clip].frames > 0, w .. ": 민속놀이가 쓰는 동작 " .. clip)
	end
end
for _, a in { "kite", "jegi", "jar", "arrow", "arrow_u", "arrow_d", "arrow_dd", "arrow_v", "coin", "pouch", "cloud", "flag", "silk", "bird" } do
	expect(CHARS.chars["amb_fk_" .. a] and CHARS.chars["amb_fk_" .. a].clips.idle, "소품의 그림 " .. a)
end

-- ① 놀이마다 키로 끝까지
for _, g in D.games do
	local id = g.id
	who = if id == "kite" then "bow" else "riven"
	local wins0 = winsN
	local R = open(id)
	expect(winsN == wins0 + 1, id .. ": 열린 창을 닫는다")
	expect(hasText(W.ready), id .. ": 「준비」")
	key(Enum.KeyCode.Space, true)
	key(Enum.KeyCode.Space, false)
	key(Enum.KeyCode.A, true)
	key(Enum.KeyCode.A, false)
	frame()
	eq(#R.log + #R.pending, 0, id .. ": 준비 동안의 누름은 받지 않는다")
	ready()
	run(id)
	expect(R.st.over ~= nil, id .. ": 끝까지 논다 — " .. tostring(R.st.over))
	settle()
	expect(lastEnd and lastEnd.ok, id .. ": 서버가 판을 받는다 " .. tostring(lastEnd and lastEnd.msg))
	eq(lastEnd.res.score, Folk.score(R.st), id .. ": 서버의 점수 = 화면의 점수")
	eq(R.phase, "result", id .. ": 결과")
	expect(named("Result") ~= nil, id .. ": 결과판이 보인다")
	expect(hasText(Format.fill(W.result, { name = g.name })), id .. ": 결과판의 이름")
	expect(hasText(Format.fill(W.score, { n = lastEnd.res.score })), id .. ": 결과판의 점수")
	-- 한 번 더 → 바로 새 판 · 준비 중 「그만」 = 서버에 보내지 않고 닫는다
	expect(press("FolkAgain"), id .. ": 「한 번 더」")
	expect(FV.active() and FV.state() ~= R and FV.state().phase == "ready", id .. ": 새 판")
	lastEnd = nil
	expect(press("FolkQuit"), id .. ": 「그만」")
	expect(not FV.active() and lastEnd == nil, id .. ": 준비 중에 그만두면 그냥 닫힌다")
end
expect((sfx.fk_perf or 0) > 0 and (sfx.fk_kick or 0) + (sfx.fk_coin or 0) > 0 and (sfx.fk_in or 0) > 0 and (sfx.fk_throw or 0) > 0, "놀이의 소리가 난다")
do
	local MUSIC = req("ReplicatedStorage/shared/lune/data/music.generated")
	for k in sfx do
		expect(MUSIC.sfx[k] ~= nil and MUSIC.sfx[k].id ~= "", "소리 " .. k .. "가 올라가 있다")
	end
	for _, k in { "yt_throw", "yt_move", "yt_catch", "fk_pouch", "fk_cut", "fk_miss", "fk_drop" } do
		expect(MUSIC.sfx[k] ~= nil and MUSIC.sfx[k].id ~= "", "소리 " .. k .. "가 올라가 있다")
	end
	expect(MUSIC.tracks[D.music] ~= nil and MUSIC.tracks[D.music].id ~= "", "놀이의 곡이 올라가 있다")
end

-- ② 폰의 손가락
touch = true
for _, g in D.games do
	local R = open(g.id)
	ready()
	run(g.id, true, 25)
	local st = R.st
	expect(Folk.score(st) > 0, g.id .. ": 손가락으로 논다 — " .. Folk.score(st) .. "점")
	if g.id == "jegi" then
		expect(st.lives == 3 and st.n ~= nil and st.pts > 60, "제기차기: 화면의 왼쪽 · 오른쪽 반으로 이어 찬다")
	elseif g.id == "tuho" then
		expect(st.hits > 0, "투호: 화면을 눌렀다 떼어 넣는다")
	end
	-- 도는 중 「그만」 → 결과까지
	if R.phase == "run" then
		expect(press("FolkQuit"), g.id .. ": 도는 중 「그만」")
	end
	settle()
	eq(R.phase, "result", g.id .. ": 그만둔 판도 결과가 나온다")
	eq(lastEnd.res.score, Folk.score(R.st), g.id .. ": 그만둔 판의 점수도 같다")
	expect(press("FolkOut"), g.id .. ": 「나가기」")
	expect(not FV.active(), g.id .. ": 닫힌다")
end
touch = false
expect(closedN >= 6, "닫을 때마다 게임에 알린다(스킬 칸을 되돌린다)")

-- ③ 화면 크기가 바뀌어도
do
	local R = open("tuho")
	ready()
	run("tuho", false, 6)
	local before = Folk.score(R.st)
	for _, fn in resizeFns do
		fn()
	end
	run("tuho", false, 6)
	expect(FV.active() and R.phase ~= "ready" and Folk.score(R.st) >= before, "화면 크기가 바뀌어도 판이 이어진다")
	FV.close()
end

-- 기록이 서버가 받는 길이에 닿으면 그 뒤의 누름만 받지 않는다(판은 산다 — 시험 306이 찾은 것)
do
	local R = open("kite")
	ready()
	R.log = table.create(Folk.MAX_LOG, Folk.encode(0, 1))
	key(Enum.KeyCode.Space, true)
	frame()
	eq(#R.log, Folk.MAX_LOG, "기록은 서버가 받는 길이를 넘지 않는다")
	eq(R.st.hold, false, "넘은 누름은 화면의 셈에도 들어가지 않는다(서버의 셈과 같게)")
	key(Enum.KeyCode.Space, false)
	FV.close()
end

-- ④ · ⑤ 창
local bag2 = {}
req("ReplicatedStorage/shared/lune/sim/bag").countIn = function(_, id)
	return if id == Folk.COIN then 5000 else 1280
end
local FT = req("Client/lune/ui/folkTab")
local WW = req("Client/lune/ui/winterWindow")
local SW = req("Client/lune/ui/seolWindow")
local did, started, yut = {}, nil, 0
local cashV = { luna = 1200, pets = {}, mounts = {}, dskins = {}, bubbles = {}, ntags = {} }
local vnow = nil
local function winterView()
	vnow = vnow or Winter.view(acct.wn, acct, 1, NOW)
	return vnow
end
local folkV = nil
local ctx = {
	winter = winterView,
	me = function() return { level = 60, name = "Garam", titles = {} } end,
	bag = function() return bag2 end,
	cash = function() return cashV end,
	winterDo = function(action, a) table.insert(did, { action, a }) vnow = nil return { ok = true } end,
	folk = function() return folkV end,
	folkFetch = function(game) folkV = FG.view(me, game, deps) end,
	folkStart = function(game) started = game return { ok = false, msg = W.town } end,
	yutOpen = function() yut += 1 end,
	seolday = function() return Seolday.view(acct.wn, NOW) end,
	seoldayDo = function(action) table.insert(did, { "day", action }) return { ok = true, msg = Seolday.WORDS.done } end,
}
local function body(w: number, h: number)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(w, h)
	f.Parent = holder
	return f
end
local function hitIn(name: string): boolean -- 이름 붙은 칸의 누름 단추
	local box = named(name)
	if not box then
		return false
	end
	for i = #CREATED, 1, -1 do
		local x = CREATED[i]
		if rawget(x, "Name") == "Hit" and rawget(x, "Parent") == box then
			x.Activated:Fire()
			return true
		end
	end
	return false
end
eq(WW.tabsOf(1)[1], "journey", "첫눈 축제의 탭 줄 = 그대로(여정이 맨 앞)")
eq(WW.tabsOf(2)[1], "folk", "설날 대축제의 탭 줄 = 「놀이」가 맨 앞")
eq(#WW.tabsOf(1), 6, "첫눈 축제 = 여섯 탭")
eq(#WW.tabsOf(2), 7, "설날 대축제 = 일곱 탭")
local LANGS = { "ko", "en", "es", "th", "ja", "zh" }
-- 전부터 넘치던 다른 말의 글(이 시험이 보는 것은 새 글이다)
local OLD = { "Raids de la Grieta", "Aventurero de la Nieve", "Sellos, rango", "Una casilla", "Siguiente recompensa", "Coleccionista", "Fiesta Año Nuevo · quedan", "Reclamar", "ส่ง" }
for _, code in LANGS do
	Lang.set(code)
	pixelText.SetTranslator(Lang.t)
	pixelText.ShrinkWhen = function() return code ~= "ko" end
	table.clear(cuts)
	NOW = Days.at({ 2027, 1, 10 }, 9) + 12 * 3600
	vnow, WW.tab, WW.shopSec, WW.chapter, folkV = nil, nil, nil, nil, nil
	expect(code ~= "ko" or WW.title() == "설날 대축제", "창의 제목 = 그 축제의 이름")
	local w, h = WW.size()
	local f = body(w, h)
	local view = WW.build(f, ctx, w, h)
	expect(named("Page_folk") ~= nil, code .. ": 처음 열면 「놀이」 탭")
	for _, g in FT.LIST do
		if g.id ~= FT.sel then
			expect(hitIn("Folk_" .. g.id), code .. ": 놀이를 고른다 " .. g.id)
		end
		eq(FT.sel, g.id, code .. ": 고른 놀이")
		if g.id == "yut" then
			local y0 = yut
			expect(press("FolkYut") and yut == y0 + 1, code .. ": 「윷판 열기」")
		else
			started = nil
			expect(press("FolkStart") and started == g.id, code .. ": 「시작」 " .. g.id)
			if code == "ko" then
				expect(hasText(W.town), "열지 못하면 까닭을 적는다")
				expect(hasText("Player9"), "전체 순위의 이름 " .. g.id)
			end
		end
	end
	FT.sel = "jegi"
	-- 다른 탭들
	for _, t in WW.tabsOf(2) do
		WW.tab = t
		view.refresh()
		expect(named("Page_" .. t) ~= nil, code .. ": 탭 " .. t)
		if t == "shop" then
			local seolId, snowId = nil, nil
			for _, item in Winter.DATA.shop do
				if item.cur == "coin2" then
					seolId = seolId or item.id
				else
					snowId = snowId or item.id
				end
			end
			expect(named("Item_" .. seolId) ~= nil and named("Item_" .. snowId) == nil, code .. ": 처음 = 설날 장터")
			table.clear(did)
			expect(press("Buy_" .. seolId) and did[1] and did[1][1] == "buy" and did[1][2] == seolId, code .. ": 엽전으로 산다")
			expect(press("Shop_snow"), code .. ": 「눈꽃 상점」으로")
			expect(named("Item_" .. snowId) ~= nil and named("Item_" .. seolId) == nil, code .. ": 눈꽃 상점의 물건")
			press("Shop_seol")
		elseif t == "journey" then
			local n = 0
			for _, c in Winter.JOURNEY.chapters do
				n += if named("Chapter_" .. c.id) then 1 else 0
			end
			-- (2026-12-30 S916: 설날 여정 다섯 장으로 새로 시작 · 「지난 여정」 = 눈꽃 여정 다섯 장)
			eq(n, 5, code .. ": 설날 여정 다섯 장")
			expect(named("Chapter_s1") ~= nil and named("Chapter_c1") == nil, code .. ": 처음에는 설날 여정")
			local k = 0
			for _, c in Winter.JOURNEY.chapters do
				if c.phase == 2 then
					k += 1
					WW.chapter = k
					view.refresh()
					for _, m in c.missions do
						expect(named("Mission_" .. m.id) ~= nil, code .. ": 미션 " .. m.id)
					end
				end
			end
			expect(press("JourneyOld"), code .. ": 「지난 여정」")
			expect(named("Chapter_c1") ~= nil and named("Chapter_s1") == nil, code .. ": 눈꽃 여정이 그대로 있다")
			expect(press("JourneyOld"), code .. ": 「설날 여정으로」")
			expect(named("Chapter_s1") ~= nil, code .. ": 설날 여정으로 돌아온다")
			WW.chapter = nil
		elseif t == "snow" then
			local P2 = Winter.DATA.hunt.p2
			for _, b in P2.buffs do
				expect(named("Buff_" .. b.at) ~= nil, code .. ": 설날의 새 버프 " .. b.at)
			end
			acct.wn.hunt.all2, acct.wn.hunt.all = 11, 30
			vnow = nil
			view.refresh()
			acct.wn.hunt.all2, acct.wn.hunt.all = 0, 0
			vnow = nil
		elseif t == "pass" then
			for _, k in { 1, 10, 20 } do -- (아직 받을 수 없는 칸을 누르면 그 보상의 글)
				local cell = named("PassCell_paid_" .. k)
				expect(cell ~= nil, code .. ": 패스 칸 " .. k)
				for i = #CREATED, 1, -1 do
					local x = CREATED[i]
					if rawget(x, "Name") == "Look" and rawget(x, "Parent") == cell then
						x.Activated:Fire()
						break
					end
				end
				if code == "ko" then
					expect(hasText(Format.fill(Winter.WORDS.passCell, { n = k, line = Winter.WORDS.paid, what = Winter.giftText(Winter.DATA.pass.phases[2].paid[k]) })), "누른 칸의 보상을 글로 — " .. k)
				end
			end
		elseif t == "more" then
			expect(named("MoreSnow_1") ~= nil, code .. ": 달집의 단계 단추")
		end
	end
	view.destroy()
	f:Destroy()
	-- 설 연휴 선물 · 이벤트 창
	NOW = Days.at({ 2027, 2, 7 }, 9) + 12 * 3600
	local sw, sh = SW.size()
	local g = body(sw, sh)
	local sv = SW.build(g, ctx, sw, sh)
	for _, gift in Seolday.DATA.gifts do
		expect(named("Gift_" .. gift.id) ~= nil, code .. ": 선물 칸 " .. gift.id)
	end
	table.clear(did)
	expect(press("Take") and did[1] and did[1][2] == "dayTake", code .. ": 「받기」")
	sv.destroy()
	g:Destroy()
	-- 놀이의 화면 글(세 놀이의 안내 · 결과)
	for _, gm in D.games do
		for _, tch in { false, true } do
			touch = tch
			local R = open(gm.id)
			ready()
			run(gm.id, tch, 7)
			if R.phase == "run" then
				press("FolkQuit")
			end
			settle()
			if code ~= "ko" then
				for _, v in shownTexts() do
					local s = Lang.t(v)
					expect(not Lang.hasHangul(s), code .. ": 놀이 화면에 한글이 남지 않는다 「" .. s .. "」")
				end
			end
			FV.close()
		end
	end
	touch = false
	for _, c in cuts do
		local skip = false
		for _, o in OLD do
			skip = skip or string.find(c, o, 1, true) ~= nil
		end
		if code == "ja" or code == "th" then -- (전부터 넘치던 줄: 내 레벨의 몬스터 · 프리미엄 · 버닝의 안내)
			skip = skip or string.find(c, "×", 1, true) ~= nil or not string.find(c, "葉", 1, true) and code == "ja" and not string.find(c, "旧正月", 1, true)
		end
		expect(skip, code .. ": 글이 칸에서 잘리지 않는다 — " .. c)
	end
end
Lang.set("ko")
pixelText.SetTranslator(Lang.t)
