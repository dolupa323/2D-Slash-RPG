-- 루돌프 레이싱의 화면 — 혼자 달리는 미니게임(2026-12-09 S686 client/lune/raceView.luau · 사용자 "그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어").
--  진짜 Ui(ui.luau · 도트 글씨) · 진짜 Sprite · 진짜 서버(raceGame.luau)로 짓고 키 · 손가락을 눌러 본다(Stage · 키 서비스만 가짜).
--  ① 판 열기: 창을 닫고 화면을 덮는다 · 「준비」 → 「출발!」 · 준비 동안의 누름은 받지 않는다
--  ② 키로 달린다(시험 252의 손과 같은 때에 누름) → 「그만」 → 서버가 같은 기록으로 다시 달린 점수 = 화면의 점수 → 결과판
--  ③ 「한 번 더」 = 새 판 ④ 준비 중 「그만」 = 서버에 보내지 않고 닫는다 ⑤ 누르지 않으면 첫 틈에 떨어진다(짧은 판 — 세지 않는다)
--  ⑥ 폰: 화면을 누르면 점프 · 떼면 뗌(판 밖에서 떼도) ⑦ 화면 크기가 바뀌어도 판이 이어진다 ⑧ 다섯 직업 · 소품의 그림에 쓰는 동작이 있다
--  한국어 · 영문: 글이 칸에서 잘리지 않는다(pixelText.OnCut) · 영문 화면에 한글이 없다
local Race = req("ReplicatedStorage/shared/lune/sim/race")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local D = Race.DATA
local W = D.words
local HZ = Race.HZ

-- 보이는 판(S687 사용자 "지금 너무 확대되어있어 조금더 넓은시야로": zoom 2 · 192 x 108 → 1.2 · 320 x 180)
do
	local G = req("ReplicatedStorage/shared/lune/config/game")
	eq(D.view[1] * D.zoom, G.VIEW_W, "보이는 판의 폭 x 배율 = 게임 화면의 폭(판이 화면을 꽉 채운다)")
	eq(D.view[2] * D.zoom, G.VIEW_H, "보이는 판의 높이 x 배율 = 게임 화면의 높이")
	expect(D.zoom < 2 and D.view[1] >= 300, "S687: 전(2배 · 192점)보다 넓게 본다")
	local cam0 = D.camTop or 0
	for _, top in { D.course.start.top, D.course.top[1], D.course.top[2] } do
		local k = (top - cam0) / D.view[2]
		expect(k >= 0.6 and k <= 0.85, ("발판의 윗면(y %d)이 화면의 아래쪽에 있다(위에서 %.2f)"):format(top, k))
	end
	expect(D.view[1] - D.heroX >= 240, "캐릭터 앞으로 240점 이상 보인다(가장 빠를 때 1.4초)")
	-- 배경의 층이 화면을 덮는다: 하늘은 위 끝부터 아래 끝까지 · 숲(마지막 층)은 발판의 가장 낮은 윗면보다 아래까지
	local sky, near = D.art.layers[1], D.art.layers[#D.art.layers]
	expect(sky.y <= 0 and sky.y + sky.h >= D.view[2], "하늘 층이 보이는 판의 위 · 아래를 덮는다")
	expect(near.y + near.h >= D.course.top[2] - cam0 + 20, "숲 층이 발판 아래까지 내려온다")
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

-- 진짜 서버(raceGame.luau)
local RG = req("ServerScriptService/server/lune/modules/raceGame")
local DAY0 = Race.dayAt(D.from)
local AT = (DAY0 + 2) * 86400 + 3 * 3600
local me = { player = { UserId = 7 }, name = "Garam", acct = { wn = Winter.new() } }
local rv = 0.2
local deps = {
	open = function()
		return Race.on(AT)
	end,
	canRun = function()
		return true
	end,
	at = function()
		return AT
	end,
	clock = function()
		return clock.now
	end,
	rng = function()
		rv = (rv * 7.3 + 0.11) % 1
		return rv
	end,
	give = function()
		return true
	end,
	title = function() end,
	saveSoon = function() end,
	name = function(s)
		return s.name
	end,
}

local RV = req("Client/lune/raceView")
local calls, sfx = {}, {}
local closedN, winsN, afterV = 0, 0, nil
local touch = false
local lastEnd = nil
RV.init(nil, {
	invoke = function(action, a)
		table.insert(calls, action)
		local r = RG.on(me, action, a, deps)
		if action == "end" then
			lastEnd = r
		end
		return r
	end,
	hero = function()
		return { who = "riven", look = nil }
	end,
	keys = function()
		return { Enum.KeyCode.Space, Enum.KeyCode.Up }
	end,
	keyName = function()
		return "Space"
	end,
	touch = function()
		return touch
	end,
	closeWins = function()
		winsN += 1
	end,
	sfx = function(k)
		sfx[k] = (sfx[k] or 0) + 1
	end,
	closed = function()
		closedN += 1
	end,
	after = function(v)
		afterV = v
	end,
})

local function rootF()
	for _, i in CREATED do
		if rawget(i, "Name") == "LuneRace" and rawget(i, "Parent") ~= nil then
			return i
		end
	end
	return nil
end
local function named(name: string, under: any?)
	for i = #CREATED, 1, -1 do
		local x = CREATED[i]
		if rawget(x, "Name") == name and rawget(x, "Parent") ~= nil then
			local p = x
			local alive = true
			while p do
				if rawget(p, "destroyed") then
					alive = false
					break
				end
				if under and p == under then
					break
				end
				p = rawget(p, "Parent")
			end
			if alive then
				return x
			end
		end
	end
	return nil
end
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
	for _, v in shownTexts() do
		if v == want then
			return true
		end
	end
	return false
end
local function button(word: string)
	for i = #buttons, 1, -1 do
		local b = buttons[i]
		if b.text == word and alive(b.item.frame) then
			return b
		end
	end
	return nil
end
local KEY = { UserInputType = Enum.UserInputType.Keyboard, KeyCode = Enum.KeyCode.Space }
local function key(on: boolean)
	if on then
		UIS.InputBegan:Fire(KEY, false)
	else
		UIS.InputEnded:Fire(KEY, false)
	end
end
local function frame(dt: number?)
	clock.now += dt or Race.DT
	RV.update(dt or Race.DT)
end
local function pass(secs: number)
	local n = math.floor(secs / Race.DT + 0.5)
	for _ = 1, n do
		frame()
	end
end

-- ⑧ 그림의 동작
for _, who in { "riven", "axion", "reaper", "salamander", "mooni" } do
	local c = CHARS.chars[who]
	expect(c ~= nil, who .. ": 캐릭터 그림이 있다")
	if c then
		for _, clip in { "idle", "run", "jump", "fall", "hurt" } do
			expect(c.clips[clip] ~= nil and #c.clips[clip].frames > 0, who .. ": 달리는 판이 쓰는 동작 " .. clip)
		end
	end
end
for k, o in D.course.obs do
	if o.art then
		expect(CHARS.chars[o.art] and CHARS.chars[o.art].clips.idle, "장애물 " .. k .. "의 그림 " .. o.art)
	end
end
for _, k in { "carrot", "bell", "box" } do
	expect(CHARS.chars[D.art[k]] and CHARS.chars[D.art[k]].clips.idle, "아이템 " .. k .. "의 그림 " .. tostring(D.art[k]))
end

for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
	Lang.set(code)
	Race.rec(me.acct.wn).n = 0 -- (눈꽃은 하루 5판까지 — 언어가 여섯이라 판 수를 되돌린다: 2026-12-30 S918)
	pixelText.SetTranslator(Lang.t)
	table.clear(cuts)
	table.clear(calls)
	local tag = code .. ": "

	-- ① 판 열기
	local snd0 = table.clone(sfx) -- (2026-12-09 S693 질주의 소리: 이 판에서 난 소리 = 지금 수 - snd0)
	local function more(k: string): number
		return (sfx[k] or 0) - (snd0[k] or 0)
	end
	local wins0 = winsN
	local res = RV.begin()
	expect(res and res.ok and RV.active(), tag .. "「달리기」 → 서버가 판을 열고 화면이 뜬다")
	eq(winsN, wins0 + 1, tag .. "열린 창을 모두 닫는다")
	local root = rootF()
	expect(root ~= nil and rawget(root, "Parent") == holder and root.ZIndex == RV.Z and root.Active == true, tag .. "화면 틀(게임 화면 · 화면 틀 위)을 통째로 덮는다")
	local R = RV.state()
	expect(R.phase == "ready" and hasText(W.ready), tag .. "「" .. W.ready .. "」")
	eq(more("rc_ready"), 1, tag .. "「" .. W.ready .. "」 소리 한 번(rc_ready)")
	expect(hasText(Format.fill(W.tipKey, { key = "Space" })), tag .. "도움말: 키 · 길게 · 두 번")
	local play = named("Play")
	local scaleOk = false
	for _, i in CREATED do
		if rawget(i, "Parent") == play and i.ClassName == "UIScale" then
			scaleOk = i.Scale == 2.5 * D.zoom
		end
	end
	expect(scaleOk, tag .. "게임 그림 = 보이는 판 " .. D.view[1] .. "x" .. D.view[2] .. " · 배율 = 화면 배율 x " .. D.zoom)
	key(true)
	key(false)
	frame()
	expect(#R.pending == 0 and #R.log == 0, tag .. "준비 동안의 누름은 받지 않는다")
	pass(D.ready)
	expect(R.phase == "run" and hasText(W.go), tag .. "「" .. W.go .. "」")
	eq(more("rc_go"), 1, tag .. "「" .. W.go .. "」 소리 한 번(rc_go)")
	eq(more("rc_jump") + more("rc_jump2"), 0, tag .. "준비 동안 누른 키는 뛰는 소리도 없다")

	-- ② 키로 달린다: 시험 252의 손(다음 발판의 jumpAt · 넓은 틈 = 오래 · 아니면 내려올 때 한 번 더 · 땅의 장애물)
	local st = R.st
	local holding, twice = false, false
	local doneObs = {}
	local runFor = 25 * HZ
	while not st.over and st.t < runFor do
		local c = st.c
		if st.ground and holding then
			key(false)
			holding, twice = false, false
		end
		if st.ground then
			local np = c.plats[st.pi + 1]
			local want = np ~= nil and st.x >= np.jumpAt
			for i = st.oi, math.min(#c.obs, st.oi + 3) do
				local o = c.obs[i]
				if o.k ~= "roof" and not doneObs[i] and st.x >= o.jumpAt and st.x < o.x + o.w then
					doneObs[i] = true
					want = true
				end
			end
			if want then
				key(true)
				holding = true
				twice = not (np ~= nil and np.wide and st.x >= np.jumpAt)
			end
		elseif holding and not twice and st.vy >= 0 then
			key(false)
			key(true)
			twice = true
		end
		frame()
	end
	if holding then
		key(false)
	end
	expect(not st.over, tag .. ("25초를 떨어지지 않고 달렸다(%dm · 눈송이 %d · 맞음 %d)"):format(Race.meters(st), st.flakes, st.hits))
	expect(#R.log > 10, tag .. "누른 때를 적었다(" .. #R.log .. ")")
	-- 질주의 소리(2026-12-09 S693): 뛰기 · 한 번 더 · 내려섬 · 주움 · 맞음
	local presses = 0
	for _, e in R.log do
		presses += if e % 4 == 1 then 1 else 0 -- (Race.encode = 셈 x 4 + 누름의 종류 — 1 누름 · 2 뗌)
	end
	expect(more("rc_jump") > 0, tag .. ("뛰는 소리 %d · 한 번 더 뛰는 소리 %d"):format(more("rc_jump"), more("rc_jump2")))
	expect(more("rc_jump") + more("rc_jump2") <= presses, tag .. ("뛰는 소리(%d)는 누른 수(%d)보다 많지 않다"):format(more("rc_jump") + more("rc_jump2"), presses))
	expect(more("rc_land") > 0 and more("rc_land") <= more("rc_jump"), tag .. ("내려서는 소리 %d(뛴 수 %d 이하)"):format(more("rc_land"), more("rc_jump")))
	eq(more("rc_flake"), st.flakes, tag .. "눈송이 소리 = 주운 눈송이 수")
	eq(more("rc_box"), st.boxes, tag .. "선물 상자 소리 = 주운 상자 수")
	eq(more("rc_carrot"), st.carrots, tag .. "당근 소리 = 주운 당근 수")
	eq(more("rc_hit"), st.hits, tag .. "부딪힘 소리 = 맞은 수")
	eq((sfx.coin or 0) - (snd0.coin or 0) + (sfx.pick or 0) - (snd0.pick or 0) + (sfx.damage or 0) - (snd0.damage or 0), 0, tag .. "옛 소리(달돈 줍기 · 물건 줍기 · 데미지)는 내지 않는다")
	do -- 한 번 더 뛴 일(air 2) → rc_jump2 (씨앗에 따라 위 25초에 한 번 더 뛰지 않는 판도 있다 — 일을 하나 넣어 본다)
		local j2 = more("rc_jump2")
		table.insert(st.ev, { k = "jump", air = 2 })
		frame()
		eq(more("rc_jump2"), j2 + 1, tag .. "공중에서 한 번 더 뛰면 rc_jump2")
	end
	local score = Race.score(st)
	expect(hasText(Format.fill(W.score, { n = score })), tag .. "화면 위 가운데에 점수 " .. score)
	local subLine = Format.fill(W.dist, { m = Race.meters(st) }) .. " · " .. Format.fill(W.flakes, { n = st.flakes })
	expect(hasText(subLine), tag .. "그 아래 거리 · 눈송이")
	if code ~= "ko" then
		local flakesT = Lang.t(Format.fill(W.flakes, { n = st.flakes }))
		local shown = Lang.t(subLine)
		eq(shown, Lang.t(Format.fill(W.dist, { m = Race.meters(st) })) .. " · " .. flakesT, tag .. "거리 · 눈송이 줄이 제 번역으로")
		expect(code ~= "en" or string.find(flakesT, "Flakes", 1, true) ~= nil, tag .. "눈송이 칸은 화폐(Snowflake)가 아니라 「Flakes」 — " .. flakesT)
	end
	local nPlats = 0
	for _, i in CREATED do
		if rawget(i, "Name") == "Plat" and alive(i) then
			nPlats += 1
		end
	end
	expect(nPlats >= 1 and nPlats <= 6, tag .. "발판은 보이는 것만 지어 둔다(" .. nPlats .. ")")
	-- 「그만」 → 서버
	local best0 = Race.rec(me.acct.wn).s
	local quit = button(W.quit)
	expect(quit ~= nil, tag .. "「" .. W.quit .. "」 단추")
	quit.click()
	expect(lastEnd and lastEnd.ok, tag .. "서버가 기록을 받았다")
	eq(lastEnd and lastEnd.res.score, score, tag .. "서버가 같은 씨앗 · 같은 기록으로 다시 달린 점수 = 화면의 점수")
	eq(lastEnd and lastEnd.res.why, "quit", tag .. "그만둔 판")
	expect(hasText(W.quitDone), tag .. "「" .. W.quitDone .. "」")
	expect(afterV ~= nil and afterV.best == math.max(best0, score), tag .. "창의 판(내 최고)이 바뀐다")
	pass(1.0)
	expect(named("Result") ~= nil, tag .. "결과판")
	for _, want in { W.result, Format.fill(W.score, { n = score }), W.rScore, W.rDist, W.rFlakes, W.rCoin, W.rBest, W.rToday } do
		expect(hasText(want), tag .. "결과판에 「" .. want .. "」")
	end
	expect(hasText("+" .. Race.coin(score)), tag .. "결과판의 눈꽃 +" .. Race.coin(score))
	if lastEnd and lastEnd.res.newBest then
		expect(hasText(W.newBest), tag .. "「" .. W.newBest .. "」")
	end
	expect(button(W.again) and button(W.out), tag .. "「" .. W.again .. "」 · 「" .. W.out .. "」")
	expect(named("Result") and not alive(quit.item.frame), tag .. "결과판에서는 「그만」이 숨는다")
	-- ⑦ 화면 크기: 결과판이 다시 그려진다
	for _, fn in resizeFns do
		fn(true)
	end
	expect(named("Result") ~= nil and button(W.again) ~= nil, tag .. "화면 크기가 바뀌어도 결과판이 남는다")

	-- ③ 「한 번 더」 = 새 판
	local id1 = R.id
	button(W.again).click()
	local R2 = RV.state()
	expect(RV.active() and R2 ~= R and R2.id ~= id1 and R2.phase == "ready" and named("Result") == nil, tag .. "「" .. W.again .. "」 = 새 판(준비부터)")
	-- ④ 준비 중 「그만」: 보내지 않고 닫는다
	local ends = 0
	for _, a in calls do
		ends += if a == "end" then 1 else 0
	end
	local closed0 = closedN
	button(W.quit).click()
	local ends2 = 0
	for _, a in calls do
		ends2 += if a == "end" then 1 else 0
	end
	expect(not RV.active() and ends2 == ends and closedN == closed0 + 1 and rootF() == nil, tag .. "준비 중 「그만」: 서버에 보내지 않고 화면을 닫는다")
	frame() -- (닫힌 뒤의 update는 아무것도 하지 않는다)

	-- ⑤ 누르지 않으면 첫 틈에 떨어진다
	RV.begin()
	local R3 = RV.state()
	pass(D.ready + 0.1)
	local guard = 0
	while not R3.st.over and guard < 60 * HZ do
		frame()
		guard += 1
	end
	eq(R3.st.over, "fall", tag .. "누르지 않으면 첫 틈에 떨어진다")
	local fall0 = snd0.rc_fall or 0
	expect(hasText(W.fell) and (sfx.rc_fall or 0) > fall0, tag .. "「" .. W.fell .. "」 · 떨어지는 소리(rc_fall — 2026-12-09 S693, 그 앞: gameover)")
	pass(1.5)
	local short = lastEnd and lastEnd.res.cut == "short"
	if short then
		expect(hasText(Format.fill(W.short, { m = D.reward.minM })), tag .. "짧은 판: 「" .. Format.fill(W.short, { m = D.reward.minM }) .. "」")
	end
	button(W.out).click()
	expect(not RV.active() and rootF() == nil, tag .. "「" .. W.out .. "」 = 화면을 닫는다")

	-- ⑥ 폰: 화면 누르기
	touch = true
	RV.begin()
	local R4 = RV.state()
	expect(hasText(W.tipTouch), tag .. "폰의 도움말")
	pass(D.ready + 0.1)
	local tap = named("Tap")
	expect(tap ~= nil and tap.ClassName == "TextButton", tag .. "누르는 판(화면 가득)")
	local finger = { UserInputType = Enum.UserInputType.Touch }
	tap.InputBegan:Fire(finger)
	local t1 = R4.st.t
	frame()
	expect(R4.st.vy < 0 and not R4.st.ground, tag .. "손가락을 대면 뛴다")
	pass(0.1)
	UIS.InputEnded:Fire(finger, false) -- (판 밖에서 떼도)
	frame()
	local codes = {}
	for _, e in R4.log do
		table.insert(codes, e % 4)
	end
	expect(#R4.log == 2 and codes[1] == 1 and codes[2] == 2 and math.floor(R4.log[1] / 4) == t1, tag .. "기록: 누름 → 뗌")
	-- 두 손가락: 하나를 떼도 아직 누르는 중
	local f1, f2 = { UserInputType = Enum.UserInputType.Touch }, { UserInputType = Enum.UserInputType.Touch }
	tap.InputBegan:Fire(f1)
	tap.InputBegan:Fire(f2)
	UIS.InputEnded:Fire(f1, false)
	frame()
	eq(#R4.log, 3, tag .. "두 손가락 — 하나를 떼도 뗌이 아니다")
	UIS.InputEnded:Fire(f2, false)
	frame()
	eq(#R4.log, 4, tag .. "둘 다 떼면 뗌")
	touch = false
	button(W.quit).click()
	pass(1.5)
	button(W.out).click()

	-- 글이 칸에 든다 · 영문 화면에 한글이 없다
	eq(#cuts, 0, tag .. "글이 칸에서 잘리지 않았다 " .. table.concat(cuts, " / "))
	if code == "en" then
		local left = {}
		for _, t in texts do
			if type(t.value) == "string" and t.value ~= "" and Lang.hasHangul(Lang.t(t.value)) then
				left[t.value] = true
			end
		end
		local list = {}
		for k in left do
			table.insert(list, k)
		end
		eq(#list, 0, tag .. "영문 화면에 한글이 남지 않는다 " .. table.concat(list, " / "))
	end
	table.clear(texts)
	table.clear(buttons)
end
Lang.set("ko")
Instance.new = new0
