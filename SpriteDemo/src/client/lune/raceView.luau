-- 루돌프 레이싱의 화면 — 혼자 달리는 미니게임(2026-12-09 S686 사용자: "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어").
--  (2026-12-08 S680의 여럿이 달리는 레이스 화면 — 줄 · 등수 목록 · 아이템 칸 · 맵 위의 깃발 — 은 모두 뺐다)
--  셈 = shared/lune/sim/race.luau(서버와 같은 셈 — 화면은 누른 때를 적어 끝에 보낸다) · 서버 = server/lune/modules/raceGame.luau(「Race」 요청: "start" · "end")
--  수 · 말 · 치수 = 공방 design/winter.js WINTER.xmas.race(art · look · hud · words).
--  화면을 통째로 덮는 판(게임 화면 · 화면 틀 위 — 그 동안 캐릭터는 마을에 서 있고 키는 이 판만 받는다: boot.luau의 step이 RaceView.active()면 쉰다):
--   게임 그림(보이는 판 192 x 108점을 zoom배로 — 쿠키런처럼 캐릭터가 크게): 하늘 · 먼 산 · 가까운 숲(얼음 산맥의 배경 층이 천천히 흐른다) ·
--    발판(레이스 코스 땅 그림의 눈 덮인 돌 띠를 잘라 잇는다) · 눈사람 · 얼음 결정 · 고드름 천장(돌 기둥 + 소품 판의 고드름 띠) · 눈송이(점 여섯) · 당근 · 방울 · 선물 상자 · 자기 캐릭터
--   화면 틀: 왼쪽 위 = 체력 줄(+ 방울의 남은 때) · 가운데 위 = 점수 · 그 아래 거리 · 눈송이 · 오른쪽 위 = 「그만」 · 가운데 큰 글(준비 · 출발! · 떨어졌다!) · 끝 = 결과판(「한 번 더」 · 「나가기」)
--  누름: PC = 점프 키 · ↑ · 스페이스(누르고 있는 동안 높이) / 폰 · 마우스 = 화면 아무 데나(누르고 있는 동안 높이)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local Race = require(lune.sim.race)
local Format = require(lune.ui.format)
local ASSETS = require(lune.data["assets.generated"])
local Stage = require(script.Parent.stage)
local Sprite = require(script.Parent.sprite)
local Ui = require(script.Parent.ui.ui)

local RaceView = {}
local D = Race.DATA
local W = D.words
local A = D.art
local LK = D.look
local H = D.hud
local C = Ui.COLOR
local M = Ui.M
local CO = D.course
local VW, VH = D.view[1], D.view[2]
local ZOOM = D.zoom
local HX = D.heroX
local CAM0 = D.camTop or 0 -- camera rest: world y at the top of the play view (S687 wider view: the platforms sit in the lower ~3/4)
local DT = Race.DT
local TITLE_H = 22 -- 큰 글씨(title)의 한 줄 높이
RaceView.Z = 40 -- 화면 틀(Holder) 안의 차례: 게임 화면 View · 화면 틀 Ui(10) 위
RaceView.pilot = nil :: ((any) -> { number })? -- 디버그 AI의 손(Studio에서만 · debugBot.luau가 단다 — sim/race.luau Race.pilot): 셈마다 넣을 누름

local function hex(h: string): Color3
	return Color3.fromHex(h)
end
local EDGE = hex(LK.edge)
local FLAKE = hex(LK.flake)
local CORE = hex(LK.flakeCore)

local opts = nil -- init이 받은 것: { invoke(action, a) → 서버의 대답, hero() → { who, look }, touch() → 폰인가, keyName() → 점프 키의 이름, closeWins(), sfx(key), after(view) }
local R = nil -- 지금 판(아래 RaceView.open)
local ui = nil -- 그려 둔 것(판이 열린 동안)
local conns = {} -- 키 · 손가락의 연결

-- 소리(2026-12-09 S693 사용자 "지금 질주게임 소리들 더 넣어야해 에테르 통해서 만들어서 넣고" — Aether로 만든 rc_* · 곡 bgm_snowdash는 boot가 판이 열린 동안 튼다)
local function sfx(key: string)
	if opts and opts.sfx then
		opts.sfx(key)
	end
end
local LAND_AIR = 0.15 -- 이만큼(초) 공중에 있다가 내려서야 「내려섬」 소리(낮은 발판으로 걸어 내려가는 작은 턱에는 내지 않는다 — 제가 정한 것)
local LOW_HP, LOW_HP_AGAIN = 0.25, 0.3 -- 체력이 25% 밑으로 내려가면 경고 한 번 · 당근으로 30% 넘게 오르면 다음에 또

-- ---------- 셈 ----------
function RaceView.active(): boolean
	return ui ~= nil
end
-- 화면을 덮은 놀이의 판이 있는가(눈길 질주 · 「설날 대축제」의 민속놀이 folkView.luau — 2026-12-23 S846): 그 동안 게임의 키 · 기술 · 상호작용을 받지 않는다(boot.luau)
function RaceView.covering(): boolean
	return RaceView.active() or require(script.Parent.folkView).active()
end
function RaceView.state()
	return R
end

-- 누름(한 손가락 · 한 키라도 누르고 있으면 「누르는 중」 — 처음 누를 때 1 · 모두 뗄 때 2)
local function hold(src: any, on: boolean)
	if not R then
		return
	end
	if R.phase ~= "run" then
		R.holds[src] = nil -- (달리기 전 · 끝난 뒤의 누름은 받지 않는다 — 뗌만 지운다)
		return
	end
	local had = next(R.holds) ~= nil
	R.holds[src] = if on then true else nil
	local has = next(R.holds) ~= nil
	if has and not had then
		table.insert(R.pending, 1)
	elseif had and not has then
		table.insert(R.pending, 2)
	end
end

local function jumpKey(key: Enum.KeyCode): boolean
	local bind = if opts and opts.keys then opts.keys() else {}
	for _, k in bind do
		if k == key then
			return true
		end
	end
	return key == Enum.KeyCode.Space or key == Enum.KeyCode.Up
end

-- ---------- 그리기: 게임 그림 ----------
local function piece(parent: Instance, name: string, img: string, rect, x: number, y: number, w: number?, h: number?): ImageLabel
	local label = Stage.image(parent, name, ASSETS[img] or "", w or rect[3], h or rect[4])
	label.ImageRectOffset = Vector2.new(rect[1], rect[2])
	label.ImageRectSize = Vector2.new(w or rect[3], h or rect[4])
	label.Position = UDim2.fromOffset(x, y)
	return label
end

-- 발판 하나(눈 덮인 돌 띠를 가로로 잇고 · 아래를 돌로 메운다 · 양 끝에 어두운 한 점)
local GT, GF = A.ground.top, A.ground.fill
local LIP = A.ground.lip
local BOTTOM = CAM0 + VH + 90 -- 발판 · 천장이 내려가는 끝(카메라가 위로 가도 비지 않게)
local function drawPlat(parent: Instance, p)
	local w = p.x1 - p.x0
	local top = p.top - LIP
	local h = BOTTOM - top
	local f = Instance.new("Frame")
	f.Name = "Plat"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ClipsDescendants = true
	f.Position = UDim2.fromOffset(p.x0, top)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = 2
	f.Parent = parent
	for col = 0, math.ceil(w / GT[3]) - 1 do
		local x = col * GT[3]
		piece(f, "Top", A.ground.img, GT, x, 0).ZIndex = 2
		local y = GT[4]
		while y < h do
			piece(f, "Fill", A.ground.img, GF, x, y).ZIndex = 2
			y += GF[4]
		end
	end
	for _, ex in { 0, w - 1 } do
		local e = Ui.box(f, ex, LIP + 2, 1, h, EDGE)
		e.ZIndex = 3
	end
	return f
end

-- 고드름 천장(위에서 내려오는 돌 기둥 + 아래의 고드름 띠 — 띠의 끝 = 부딪히는 선)
local SH = A.shelf
local function drawRoof(parent: Instance, o)
	local top = -BOTTOM
	local h = o.bottom - top
	local f = Instance.new("Frame")
	f.Name = "Roof"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ClipsDescendants = true
	f.Position = UDim2.fromOffset(o.x, top)
	f.Size = UDim2.fromOffset(o.w, h)
	f.ZIndex = 3
	f.Parent = parent
	local stoneH = h - SH[4] + 6
	for col = 0, math.ceil(o.w / GF[3]) - 1 do
		local y = 0
		while y < stoneH do
			local ph = math.min(GF[4], stoneH - y)
			local lab = piece(f, "Stone", A.ground.img, GF, col * GF[3], y, nil, ph)
			lab.Size = UDim2.fromOffset(GF[3], ph)
			lab.ZIndex = 3
			y += GF[4]
		end
	end
	for _, ex in { 0, o.w - 1 } do
		local e = Ui.box(f, ex, 0, 1, stoneH, EDGE)
		e.ZIndex = 4
	end
	for sx = 0, o.w - 1, SH[3] do
		piece(f, "Shelf", A.props, SH, sx, h - SH[4]).ZIndex = 5
	end
	return f
end

-- 눈송이(점 여섯 — 흰 십자 + 하늘빛 네 귀)
local function drawFlake(parent: Instance)
	local f = Instance.new("Frame")
	f.Name = "Flake"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.fromOffset(5, 5)
	f.ZIndex = 6
	f.Parent = parent
	for _, b in { { 0, 2, 5, 1, FLAKE }, { 2, 0, 1, 5, FLAKE }, { 1, 1, 1, 1, CORE }, { 3, 1, 1, 1, CORE }, { 1, 3, 1, 1, CORE }, { 3, 3, 1, 1, CORE } } do
		local px = Ui.box(f, b[1], b[2], b[3], b[4], b[5])
		px.ZIndex = 6
	end
	return f
end

-- 지금 보이는 구간(달린 거리 기준 — 왼쪽 · 오른쪽 끝)
local function viewRange(): (number, number)
	local camX = R.camX
	return camX - HX - 24, camX - HX + VW + 24
end

-- 발판 · 장애물 · 아이템: 보이는 것만 짓고 지나간 것은 지운다
local function syncWorld(now: number)
	local st = R.st
	local c = st.c
	local x0, x1 = viewRange()
	local world = ui.world
	-- 발판(지금 발판의 조금 앞부터 — 지나간 것은 이미 지웠다)
	for i = math.max(1, st.pi - 3), #c.plats do
		local p = c.plats[i]
		local on = p.x1 >= x0 and p.x0 <= x1
		local f = ui.plats[i]
		if on and not f then
			ui.plats[i] = drawPlat(world, p)
		elseif not on and f then
			f:Destroy()
			ui.plats[i] = nil
		end
		if p.x0 > x1 then
			break
		end
	end
	-- 장애물
	for i = math.max(1, st.oi - 6), #c.obs do
		local o = c.obs[i]
		if o.x > x1 then
			break
		end
		local on = o.x + o.w >= x0
		local v = ui.obs[i]
		if on and not v then
			if o.k == "roof" then
				v = { frame = drawRoof(world, o) }
			else
				local sp = Sprite.new(world, CO.obs[o.k].art, 5)
				v = { sp = sp }
			end
			ui.obs[i] = v
		elseif not on and v then
			if v.frame then
				v.frame:Destroy()
			else
				v.sp:destroy()
			end
			ui.obs[i] = nil
			v = nil
		end
		if v and v.sp then
			local cx = o.x + o.w / 2
			if o.k == "snowman" then
				v.sp:set("idle", Sprite.frameAt(v.sp.char, "idle", now + i * 0.37), cx, o.bottom, 1)
			else
				v.sp:set("idle", 1, cx, o.bottom - 12, 1)
			end
		end
	end
	-- 아이템
	for i = math.max(1, st.ii - 40), #c.items do
		local it = c.items[i]
		if it.x > x1 then
			break
		end
		local on = it.x >= x0 and not it.got
		local v = ui.items[i]
		if on and not v then
			if it.k == "flake" then
				v = { frame = drawFlake(world) }
			else
				v = { sp = Sprite.new(world, A[it.k], 6) }
			end
			ui.items[i] = v
		elseif not on and v then
			if v.frame then
				v.frame:Destroy()
			else
				v.sp:destroy()
			end
			ui.items[i] = nil
			v = nil
		end
		if v then
			local bob = math.floor(math.sin(now * 5 + i * 0.6) * 1.5 + 0.5)
			if v.frame then
				v.frame.Position = UDim2.fromOffset(math.floor(it.x - 2), math.floor(it.y - 2 + bob))
			else
				local dy = if it.k == "box" then 4 else 0 -- (선물 상자의 기준점 = 발밑 · 당근 · 방울 = 가운데)
				v.sp:set("idle", 1, it.x, it.y + dy + bob, 1, A.itemScale)
			end
		end
	end
end

-- 주운 것이 몸으로 날아온다(방울의 자석 · 0.15초 — 그림만)
local function flyTo(it)
	if not ui then
		return
	end
	local f = drawFlake(ui.world)
	table.insert(ui.fly, { f = f, x = it.x, y = it.y, t = 0 })
end

-- ---------- 그리기: 화면 틀 ----------
local function bigText(text: string, sub: string?, color: Color3?, secs: number?)
	if not ui then
		return
	end
	ui.msg:set(text)
	ui.msgShade:set(text)
	ui.msg:color(color or C.text)
	ui.msgSub:set(sub or "")
	ui.msgUntil = if secs then os.clock() + secs else math.huge
	ui.msgBox.Visible = true
end

local function buildHud()
	if ui.hud then
		ui.hud:Destroy()
	end
	local uw, uh = Stage.uiW, Stage.uiH
	local hud = Instance.new("Frame")
	hud.Name = "Hud"
	hud.BackgroundTransparency = 1
	hud.BorderSizePixel = 0
	hud.Size = UDim2.fromOffset(uw, uh)
	hud.ZIndex = 5
	hud.Parent = ui.root
	local sc = Instance.new("UIScale")
	sc.Scale = Stage.uiScale
	sc.Parent = hud
	ui.hud = hud
	-- 누르는 판(화면 가득 — 단추보다 아래)
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.fromScale(1, 1)
	tap.ZIndex = 1
	tap.Parent = hud
	tap.InputBegan:Connect(function(input)
		local t = input.UserInputType
		if t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1 then
			hold(input, true)
		end
	end)
	local pad = H.pad
	local left = math.max(pad, Stage.insetLeft + 6)
	local top = pad + Stage.insetTop
	-- 체력 줄 · 방울
	local hpLabelW = math.max(Ui.measure(W.hp), 24) + 6
	ui.hpLabel = Ui.text(hud, W.hp, left, top + math.floor((H.hp.h - M.small) / 2), hpLabelW, { outline = true })
	ui.hpBar = Ui.bar(hud, left + hpLabelW, top, H.hp.w, H.hp.h, hex(LK.hp[1]))
	ui.hpBar.frame.ZIndex = 3
	ui.magBar = Ui.bar(hud, left + hpLabelW, top + H.hp.h + 3, H.hp.w, 4, hex(LK.gold))
	ui.magBar.frame.Visible = false
	-- 점수 · 거리 · 눈송이
	ui.scoreShade = Ui.text(hud, "", 1, pad + 1, uw, { font = "title", align = "center", color = Color3.fromRGB(20, 16, 30) })
	ui.score = Ui.text(hud, "", 0, pad, uw, { font = "title", align = "center", color = hex(LK.gold) })
	ui.sub = Ui.text(hud, "", 0, pad + TITLE_H + 4, uw, { align = "center", outline = true })
	ui.shown = {}
	-- 「그만」
	local qw = H.quit
	ui.quit = Ui.button(hud, W.quit, uw - pad - qw, top, qw, function()
		RaceView.quit()
	end, { h = M.button })
	ui.quit.frame.ZIndex = 4
	-- 도움말(처음 몇 초)
	local tip = if opts and opts.touch and opts.touch() then W.tipTouch else Format.fill(W.tipKey, { key = if opts and opts.keyName then opts.keyName() else "Space" })
	ui.tip = Ui.text(hud, tip, 0, uh - pad - M.small - 6, uw, { align = "center", outline = true })
	-- 가운데 큰 글
	local mw = math.min(uw - 20, 420)
	local msgBox = Ui.group(hud, math.floor((uw - mw) / 2), math.floor(uh * 0.34), mw, 60, "Msg")
	msgBox.ZIndex = 4
	msgBox.Visible = false
	ui.msgBox = msgBox
	ui.msgShade = Ui.text(msgBox, "", 1, 1, mw, { font = "title", align = "center", color = Color3.fromRGB(20, 16, 30) })
	ui.msg = Ui.text(msgBox, "", 0, 0, mw, { font = "title", align = "center" })
	ui.msgSub = Ui.text(msgBox, "", 0, TITLE_H + 8, mw, { font = "body", align = "center", outline = true })
	ui.msgUntil = 0
	-- 결과판(끝에 채운다)
	ui.result = nil
	if R and R.res and R.phase == "result" then
		RaceView.drawResult()
	end
end

-- 결과판: 제목 · 점수 · 거리 · 눈송이 · 눈꽃 · 내 최고 · 오늘 · 한 줄(최고 기록 · 받지 못한 까닭 · 칭호) · 「한 번 더」 · 「나가기」
function RaceView.drawResult()
	if not ui or not R then
		return
	end
	if ui.result then
		ui.result:Destroy()
	end
	local E = H.result
	local res = R.res
	local rows = {}
	if res then
		table.insert(rows, { W.rScore, Format.fill(W.score, { n = res.score }), hex(LK.gold) })
		table.insert(rows, { W.rDist, Format.fill(W.dist, { m = res.m }), C.text })
		table.insert(rows, { W.rFlakes, tostring(res.flakes), C.text })
		table.insert(rows, { W.rCoin, if (res.coin or 0) > 0 then "+" .. res.coin else "-", if (res.coin or 0) > 0 then hex(LK.green) else C.dim })
		table.insert(rows, { W.rBest, Format.fill(W.score, { n = res.best or 0 }), C.text })
		table.insert(rows, { W.rToday, ("%d/%d"):format(res.today or 0, res.daily or D.reward.daily), C.text }) -- (이름 칸이 「오늘」이라 값은 수만 — 「오늘 | 오늘 1/5판」이 겹쳤다)
	end
	local notes = {}
	if res then
		if res.newBest then
			table.insert(notes, { W.newBest, hex(LK.gold) })
		end
		if res.cut == "short" then
			table.insert(notes, { Format.fill(W.short, { m = D.reward.minM }), C.dim })
		elseif res.cut == "capped" then
			table.insert(notes, { Format.fill(W.capped, { n = res.daily or D.reward.daily }), C.dim })
		elseif res.cut == "full" then
			table.insert(notes, { W.full, hex(LK.red) })
		end
		if res.board then
			table.insert(notes, { Format.fill(W.boardAt, { n = res.board }), hex(LK.gold) })
		end
	elseif R.err then
		table.insert(notes, { R.err, hex(LK.red) })
	end
	local uw, uh = Stage.uiW, Stage.uiH
	local w = E.w
	local h = E.pad * 2 + M.body + 8 + #rows * E.row + 4 + #notes * (M.small + 4) + 6 + M.button
	local panel = Ui.panel(ui.hud, math.floor((uw - w) / 2), math.max(4, math.floor((uh - h) / 2)), w, h)
	panel.ZIndex = 6
	panel.Name = "Result"
	ui.result = panel
	local y = E.pad
	Ui.text(panel, W.result, 0, y, w, { font = "body", align = "center", color = hex(LK.gold) })
	y += M.body + 8
	for _, r in rows do
		Ui.text(panel, r[1], E.pad, y, 120, { color = C.dim })
		Ui.text(panel, r[2], w - E.pad - 150, y, 150, { align = "right", color = r[3] })
		y += E.row
	end
	y += 4
	for _, n in notes do
		Ui.text(panel, n[1], E.pad, y, w - E.pad * 2, { align = "center", color = n[2] })
		y += M.small + 4
	end
	y += 6
	local bw = math.floor((w - E.pad * 2 - 8) / 2)
	local again
	again = Ui.button(panel, W.again, E.pad, y, bw, function()
		again:setEnabled(false) -- (대답이 올 때까지 — 두 번 누르지 않게: 2027-01-02 S945)
		RaceView.again()
		if again.frame.Parent then
			again:setEnabled(true)
		end
	end, { main = true })
	again.frame.Name = "RaceAgain"
	Ui.button(panel, W.out, E.pad + bw + 8, y, bw, function()
		RaceView.close()
	end)
	ui.quit.frame.Visible = false
	ui.tip:show(false)
end

-- ---------- 판 열기 · 닫기 ----------
local function disconnect()
	for _, c in conns do
		c:Disconnect()
	end
	table.clear(conns)
end

local WAIT, asked = 10, nil :: number? -- 판을 여는 중이면 물은 때(아래 RaceView.begin)
function RaceView.close()
	asked = nil -- (여는 중에 닫았다 — 창의 「시작」을 바로 받는다. 서버는 같은 판을 준다: 2027-01-02 S946)
	disconnect()
	if ui then
		ui.root:Destroy()
		if ui.hero then
			ui.hero:destroy()
		end
	end
	ui = nil
	R = nil
	if opts and opts.closed then
		opts.closed()
	end
end

-- 판을 연다(서버가 준 판 번호 · 씨앗)
function RaceView.open(id: number, seed: number)
	if ui then
		RaceView.close()
	end
	if opts and opts.closeWins then
		opts.closeWins()
	end
	R = {
		id = id,
		seed = seed,
		st = Race.new(seed),
		phase = "ready",
		readyT = D.ready,
		acc = 0,
		log = {},
		pending = {},
		holds = {},
		camX = 0,
		camY = CAM0,
		runT = 0,
		hitT = 0,
		endT = 0,
		airN = 0, -- 공중에 있던 셈 수(내려섬 소리)
		low = false, -- 체력 경고를 냈는가
	}
	R.st.ev = {}
	local holder = Stage.view and Stage.view.Parent
	local root = Instance.new("Frame")
	root.Name = "LuneRace"
	root.BackgroundColor3 = hex(LK.sky)
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = RaceView.Z
	root.Active = true
	root.Parent = holder
	ui = { root = root, plats = {}, obs = {}, items = {}, fly = {} }
	-- 게임 그림(보이는 판 VW x VH를 zoom배)
	local play = Instance.new("Frame")
	play.Name = "Play"
	play.BackgroundColor3 = hex(LK.sky)
	play.BorderSizePixel = 0
	play.ClipsDescendants = true
	play.Size = UDim2.fromOffset(VW, VH)
	play.Position = UDim2.fromOffset(-(Stage.cutPxX or 0), -(Stage.cutPxY or 0)) -- (게임 세계를 키워 둘레를 잘랐으면 잘린 만큼 왼쪽 · 위로 — stage.luau 「(다)」 · 2026-12-18 S798h)
	play.ZIndex = 1
	play.Parent = root
	local ps = Instance.new("UIScale")
	ps.Scale = Stage.scale * ZOOM
	ps.Parent = play
	ui.play, ui.playScale = play, ps
	ui.layers = {}
	for i, l in A.layers do
		local g = Instance.new("Frame")
		g.Name = "Layer" .. i
		g.BackgroundTransparency = 1
		g.BorderSizePixel = 0
		g.Size = UDim2.fromOffset(VW, VH)
		g.ZIndex = 1
		g.Parent = play
		local tiles = {}
		for k = 1, math.ceil(VW / l.w) + 1 do
			local t = Stage.image(g, "Tile" .. k, ASSETS[l.img] or "", l.w, l.h)
			t.ZIndex = 1
			tiles[k] = t
		end
		ui.layers[i] = { def = l, tiles = tiles }
	end
	local world = Instance.new("Frame")
	world.Name = "World"
	world.BackgroundTransparency = 1
	world.BorderSizePixel = 0
	world.Size = UDim2.fromOffset(1, 1)
	world.ZIndex = 2
	world.Parent = play
	ui.world = world
	-- 맞으면 붉게 번쩍(화면 가득)
	local flash = Instance.new("Frame")
	flash.Name = "Flash"
	flash.BackgroundColor3 = hex(LK.red)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Size = UDim2.fromOffset(VW, VH)
	flash.ZIndex = 9
	flash.Parent = play
	ui.flash = flash
	-- 캐릭터
	local hero = if opts and opts.hero then opts.hero() else nil
	if hero and hero.who then
		ui.hero = Sprite.new(world, hero.who, 8)
		if hero.look then
			ui.hero:setLook(hero.look)
		end
	end
	buildHud()
	bigText(W.ready, nil, C.text, nil)
	sfx("rc_ready")
	-- 키(PC) · 손가락을 뗌(판 밖으로 미끄러져 나가도)
	table.insert(conns, UserInputService.InputBegan:Connect(function(input)
		if UserInputService:GetFocusedTextBox() then -- (글자를 치는 중에만 받지 않는다 — folkView.luau와 같게: 2026-12-30 S921)
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and jumpKey(input.KeyCode) then
			hold(input.KeyCode, true)
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Keyboard then
			hold(input.KeyCode, false)
		elseif R then
			hold(input, false)
		end
	end))
end

-- 서버에 판을 연다 → 열면 판을 띄운다. 돌려주는 것 = 서버의 대답(창이 글을 적는다)
--  from = 「한 번 더」를 누른 판: 대답이 오기 전에 그 판을 닫았으면 새 판을 띄우지 않는다(2026-12-30 S921)
--  여는 중에 또 누른 것은 모르는 체한다(2027-01-02 S945 — 디스코드 제보 「투호 278점 · 기록을 보내지 못했다」): 대답이 오기 전에 「한 번 더」를 두 번 누르면 서버는 판을 둘 열어 뒤의 것만 기억하고
--   화면은 먼저 온 판을 놀아, 끝낸 기록이 반드시 버려졌다. (WAIT초 넘게 대답이 없으면 다시 누를 수 있다)
function RaceView.begin(from: any?)
	if not opts or not opts.invoke then
		return nil
	end
	if asked and os.clock() - asked < WAIT then
		return { ok = true, busy = true }
	end
	local mine = os.clock()
	asked = mine
	local res = opts.invoke("start")
	if asked == mine then
		asked = nil
	end
	if from and R ~= from then
		return nil
	end
	if res and res.ok and typeof(res.seed) == "number" then
		RaceView.open(res.id, res.seed)
	end
	return res
end
function RaceView.again()
	local res = RaceView.begin(R)
	if res and not res.ok and res.msg and ui and R then
		R.err = res.msg
		RaceView.drawResult()
	end
end

-- 끝(떨어짐 · 체력 · 시간 · 「그만」): 서버에 기록을 보낸다 → 결과판
local function send()
	if not R or R.phase == "send" or R.phase == "result" then
		return
	end
	R.phase = "send"
	R.holds = {}
	local mine = R
	task.spawn(function()
		local res = opts and opts.invoke and opts.invoke("end", { id = mine.id, n = mine.st.t, log = mine.log })
		if R ~= mine then
			return
		end
		if res and res.ok and res.res then
			mine.res = res.res
			if res.res.newBest then
				sfx("rc_newbest")
			end
		else
			mine.err = (res and res.msg) or W.lost
		end
		mine.phase = "result"
		if opts and opts.after and res and res.view then
			opts.after(res.view)
		end
		-- (끝을 알리는 큰 글이 다 보인 뒤에 결과판 — update가 띄운다)
	end)
end

function RaceView.quit()
	if not R then
		RaceView.close()
		return
	end
	if R.phase == "ready" then
		RaceView.close() -- (아직 달리지 않았다 — 판을 버린다)
		return
	end
	if R.phase == "run" then
		R.quitAsk = true
		bigText(W.quitDone, nil, C.text, 1.0)
		R.endT = 0.6
		send()
	end
end

-- ---------- 매 장면 ----------
local OVER_TEXT = { fall = "fell", hp = "tired", limit = "limit" }
function RaceView.update(dt: number)
	if not ui or not R then
		return
	end
	-- 뗀 소식이 오지 않은 손가락(누른 채 Roblox 메뉴를 열었다)은 놓은 것으로 — 그대로 두면 그 판 내내 누름이 먹지 않는다(2026-12-31 S922)
	for src in table.clone(R.holds) do
		if typeof(src) == "Instance" and (src.UserInputState == Enum.UserInputState.End or src.UserInputState == Enum.UserInputState.Cancel) then
			hold(src, false)
		end
	end
	local now = os.clock()
	local st = R.st
	-- 준비 → 출발
	if R.phase == "ready" then
		R.readyT -= dt
		if R.readyT <= 0 then
			R.phase = "run"
			R.acc = 0
			bigText(W.go, nil, hex(LK.gold), 0.7)
			sfx("rc_go")
		end
	elseif R.phase == "run" then
		R.acc += dt
		local steps = 0
		local landed = false
		while R.acc >= DT and steps < 6 and not st.over do
			if RaceView.pilot then -- (디버그 AI의 손 — Studio에서만 · 셈마다 사람의 누름과 같은 줄에 넣는다: 기록 · 서버 셈이 사람과 같다 — 2026-12-18 S799)
				for _, code in RaceView.pilot(st) do
					table.insert(R.pending, code)
				end
			end
			local codes = R.pending
			R.pending = {}
			for _, code in codes do
				table.insert(R.log, Race.encode(st.t, code))
			end
			Race.tick(st, codes)
			-- 내려섬(공중에 LAND_AIR초 넘게 있다가 발판에 섰다)
			if not st.ground then
				R.airN += 1
			else
				if R.airN * DT >= LAND_AIR and not st.over then
					landed = true
				end
				R.airN = 0
			end
			R.acc -= DT
			steps += 1
		end
		if landed then
			sfx("rc_land")
		end
		-- 체력 경고(25% 밑으로 처음 내려갈 때 한 번)
		local hpK = st.hp / D.hp.max
		if not R.low and hpK < LOW_HP and not st.over then
			R.low = true
			sfx("rc_lowhp")
		elseif R.low and hpK >= LOW_HP_AGAIN then
			R.low = false
		end
		if steps >= 6 then
			R.acc = 0 -- (화면이 많이 밀렸다 — 그만큼은 늦게 달린다. 서버는 진짜 시간보다 긴 판만 막는다)
		end
		R.runT += dt
		if st.over then
			R.overAt = now
			local key = OVER_TEXT[st.over]
			bigText(if key then W[key] else W.quitDone, nil, hex(LK.red), 1.2)
			-- 떨어짐 · 지침은 질주의 소리(2026-12-09 S693) · 시간이 다 됨은 전처럼 쓰러짐 소리
			sfx(if st.over == "fall" then "rc_fall" elseif st.over == "hp" then "rc_tired" else "gameover")
			R.endT = 1.1
			send()
		end
	end
	if R.phase == "send" or R.phase == "result" then
		R.endT -= dt
		if R.phase == "result" and R.endT <= 0 and not ui.result then
			ui.msgBox.Visible = false
			RaceView.drawResult()
		elseif R.phase == "send" and R.endT <= -0.3 then
			bigText(W.saving, nil, C.dim, nil)
		end
	end
	-- 일(뛰기 · 주움 · 맞음) — 소리는 2026-12-09 S693 Aether로 만든 질주의 소리(그 앞: 상자 = 달돈 줍기 · 당근 · 방울 = 물건 줍기 · 맞음 = 데미지 · 뛰기 · 눈송이는 소리 없음)
	for _, e in st.ev do
		if e.k == "jump" then
			sfx(if e.air == 2 then "rc_jump2" else "rc_jump")
		elseif e.k == "got" then
			local it = st.c.items[e.i]
			if it then
				if it.k == "flake" then
					if math.abs(it.x - st.x) > 10 or math.abs(it.y - (st.y - D.body.h / 2)) > 12 then
						flyTo(it)
					end
					sfx("rc_flake")
				else
					sfx(if it.k == "box" then "rc_box" elseif it.k == "carrot" then "rc_carrot" else "rc_bell")
				end
			end
		elseif e.k == "hit" then
			R.hitT = 0.25
			sfx("rc_hit")
		end
	end
	table.clear(st.ev)
	-- 카메라: 몸이 화면의 HX에 · 머리가 위 끝에 닿으면 따라 올라간다
	R.camX = st.x
	local want = math.min(CAM0, (st.y - D.body.h) - 12)
	if st.y > CAM0 + VH then
		want = R.camY -- (떨어지는 몸은 따라가지 않는다)
	end
	R.camY += (want - R.camY) * math.min(1, dt * 8)
	local ox, oy = math.floor(HX - R.camX + 0.5), math.floor(-R.camY + 0.5)
	ui.world.Position = UDim2.fromOffset(ox, oy)
	for _, L in ui.layers do
		local l = L.def
		local shift = (R.camX * l.f) % l.w
		local ly = l.y + math.floor(-(R.camY - CAM0) * l.f + 0.5)
		for k, t in L.tiles do
			t.Position = UDim2.fromOffset(math.floor((k - 1) * l.w - shift + 0.5), ly)
		end
	end
	syncWorld(now)
	-- 날아오는 눈송이
	for i = #ui.fly, 1, -1 do
		local f = ui.fly[i]
		f.t += dt
		local k = math.min(1, f.t / 0.15)
		local tx, ty = st.x, st.y - D.body.h / 2
		f.f.Position = UDim2.fromOffset(math.floor(f.x + (tx - f.x) * k - 2), math.floor(f.y + (ty - f.y) * k - 2))
		if k >= 1 then
			f.f:Destroy()
			table.remove(ui.fly, i)
		end
	end
	-- 캐릭터
	if ui.hero then
		local char = ui.hero.char
		local clip, frame
		if st.over == "hp" then
			clip = "hurt"
			frame = Sprite.frameAt(char, "hurt", now - (R.overAt or now), true)
		elseif st.ground then
			clip = "run"
			frame = Sprite.frameAt(char, "run", R.runT * (Race.speedAt(st.x) / D.speed.start))
		elseif st.vy < 0 then
			clip = "jump"
			frame = Sprite.frameAt(char, "jump", 0.05, true)
		else
			clip = "fall"
			frame = Sprite.frameAt(char, "fall", 0.05, true)
		end
		if R.phase == "ready" then
			clip, frame = "idle", Sprite.frameAt(char, "idle", now)
		end
		ui.hero:set(clip, frame, st.x, st.y, 1)
		ui.hero.label.Visible = not (st.inv > 0 and math.floor(now * 12) % 2 == 0)
	end
	-- 맞음의 번쩍
	if R.hitT > 0 then
		R.hitT -= dt
		ui.flash.BackgroundTransparency = 1 - math.max(0, R.hitT / 0.25) * 0.45
	else
		ui.flash.BackgroundTransparency = 1
	end
	-- 화면 틀
	local hpR = math.clamp(st.hp / D.hp.max, 0, 1)
	ui.hpBar:set(hpR)
	ui.hpBar:setColor(hex(if hpR > 0.5 then LK.hp[1] elseif hpR > 0.25 then LK.hp[2] else LK.hp[3]))
	local mag = st.magnet / (D.items.bell * Race.HZ)
	ui.magBar.frame.Visible = st.magnet > 0
	if st.magnet > 0 then
		ui.magBar:set(mag)
	end
	local score = Race.score(st)
	if ui.shown.score ~= score then
		ui.shown.score = score
		ui.score:set(Format.fill(W.score, { n = score }))
		ui.scoreShade:set(Format.fill(W.score, { n = score }))
	end
	local sub = Format.fill(W.dist, { m = Race.meters(st) }) .. " · " .. Format.fill(W.flakes, { n = st.flakes }) -- (가운데 점의 앞뒤는 한 칸 — 번역이 「 · 」로 글을 나눠 「눈송이 {n}」의 틀을 찾는다. 두 칸이면 영문이 「Snowflake 14」(화폐 이름)로 나왔다: 2026-12-09 오프라인 그림)
	if ui.shown.sub ~= sub then
		ui.shown.sub = sub
		ui.sub:set(sub)
	end
	ui.tip:show(R.phase == "ready" or (R.phase == "run" and R.runT < H.tip))
	if ui.msgBox.Visible and now > ui.msgUntil then
		ui.msgBox.Visible = false
	end
end

-- ---------- 처음 ----------
function RaceView.init(_root: Frame?, options)
	opts = options
	Stage.onResize(function()
		if ui then
			ui.playScale.Scale = Stage.scale * ZOOM
			ui.play.Position = UDim2.fromOffset(-(Stage.cutPxX or 0), -(Stage.cutPxY or 0))
			buildHud()
		end
	end)
end

return RaceView
