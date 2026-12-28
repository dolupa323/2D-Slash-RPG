-- 이벤트 창(메뉴 「소식」의 「이벤트」 — 2026-11-24 · 공방 js/lune/design/winter.js의 EVENT_TAB).
--  사용자: "이벤트 탭도 만들고 이벤트 탭에서 이벤트 기간이랑 이런거 좀 볼수있게 배너형식으로도 만들어서 넣고 , 누르면 이벤트 ui 로 연결되게 하고 ,
--   카운트 다운이랑 , 겨울이벤트 다 만들어서 넣으면된다. 공개만 각각 일시가 되면 공개되게 하면되는거야"
--  지금 열린 이벤트마다 배너 하나: 왼쪽 그림 · 이름 · 한 줄 설명 · 기간들(지금의 기간은 밝게) · 오른쪽 위에 「출석 · 3일 남음」 같은 지금 · 오른쪽 아래 「열기」.
--  배너나 「열기」를 누르면 그 이벤트의 창이 열린다(ctx.eventOpen). 받을 것이 있으면(ctx.eventReady) 배너의 오른쪽 위에 노란 점.
--  배너의 그림(2026-11-28 다시 그림 — 사용자 "이벤트 ui 너무 구려 지금 이벤트같지가 않아"): 「눈꽃 달밤」 창의 머리 띠와 같은 그림 판(ui/winterScene.luau) —
--   밤하늘(tone의 sky) · 별 · 달 · 내리는 눈 · 눈 덮인 땅 / 큰 제목 · 오른쪽 그림 칸(art): 카운트다운 = 도장 판 여덟 칸(찍힌 칸 · 받은 칸) · 눈꽃 달밤 = 땅 위에 서서 움직이는 펫.
--  셈은 sim/eventTab.luau(화면을 모른다). 눈 · 펫의 장은 BindToRenderStep 하나(창이 닫히면 view.destroy가 푼다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local EventTab = require(lune.sim.eventTab)
local Countdown = require(lune.sim.countdown)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene)

local EventWindow = {}
local C = Ui.COLOR
local D = EventTab.DATA
local W = EventTab.WORDS
local S = D.layout
local LOOK = require(lune.data["winter.generated"]).event.look -- (제목 · 금빛 — 「눈꽃 달밤」 창의 머리 띠와 같은 빛깔)
local BIND = "LuneEventWindow"

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 창의 속(폭 · 높이): 지금 보이는 배너의 수만큼(없으면 한 칸의 높이에 「열린 이벤트가 없습니다」)
-- 관리자인가(boot가 내 상태를 받을 때 정한다): 관리자에게만 창 맨 아래에 「관리자 미리 보기」 줄(2026-11-24 밤 — 날짜와 상관없이 이벤트를 열어 본다 · 이 계정만)
EventWindow.admin = false
-- 배너 칸의 높이(n개) · 보이는 칸의 높이(S.maxN개까지 — 그보다 많으면 배너 칸이 세로로 스크롤한다: 2026-12-08 S680 루돌프 레이싱이 늘어 폰의 높이를 넘었다)
function EventWindow.listH(n: number): number
	return n * S.h + math.max(0, n - 1) * S.gap
end
-- 관리자 줄의 날짜 단추: 한 줄에 몇 개(단추 하나가 34점보다 좁아지면 두 줄 — 2026-12-08 S680: 레이스의 첫날 12-08이 더해져 열 개가 되자 「12-24」가 단추에 들지 않았다)
function EventWindow.datesPerRow(n: number): number
	if n > 1 and (S.w - (n - 1) * 4) / n < 34 then
		return math.ceil(n / 2)
	end
	return math.max(1, n)
end
-- 관리자 줄의 높이(날짜 단추가 두 줄이면 한 줄만큼 높다)
function EventWindow.adminH(): number
	local n = #EventTab.keyDates()
	return S.adminH + (if EventWindow.datesPerRow(n) < n then S.adminBtnH + 4 else 0)
end
function EventWindow.size()
	local n = math.max(1, #EventTab.list())
	return S.w, EventWindow.listH(math.min(n, S.maxN or n)) + S.foot + (if EventWindow.admin then EventWindow.adminH() else 0)
end

-- 날짜 단추의 글 「12-03」 · 서버에 보내는 글 「2026-12-03」
function EventWindow.dateLabel(day): string
	return ("%02d-%02d"):format(day[2], day[3])
end
function EventWindow.dateText(day): string
	return ("%04d-%02d-%02d"):format(day[1], day[2], day[3])
end

-- 기간 한 줄 「출석  11월 25일 ~ 12월 2일」
function EventWindow.spanText(sp): string
	return Format.fill(W.span, { name = sp.name, ma = sp.from[2], da = sp.from[3], mb = sp.to[2], db = sp.to[3] })
end

-- 오른쪽 위의 지금: 「출석 · 3일 남음」 · 「출석 · 오늘까지」 · (기간 사이의 빈 날) 「보상 받기까지 D-2」
function EventWindow.stateText(st): string
	local e = st.def
	if st.personal then
		return st.personal.text or "" -- 그 계정의 배너(병아리 지원 — 2026-12-05): 「Lv.12 · 졸업 Lv.100」
	end
	if st.span then
		local name = e.spans[st.span].name
		return if st.left <= 0 then Format.fill(W.last, { name = name }) else Format.fill(W.left, { name = name, n = st.left })
	end
	return Format.fill(W.next, { name = e.spans[st.next].name, n = st.wait })
end

function EventWindow.build(body: Frame, ctx, w: number, h: number)
	local view = {}
	local holder: Frame? = nil
	local armed = -99 -- 「이벤트 기록 지우기」를 처음 누른 때(6초 안에 한 번 더)
	local drawn = nil -- 마지막으로 지은 것의 지문(같으면 다시 짓지 않는다 — 누르는 도중에 단추가 사라지지 않게)
	local scenes = {} -- 지금 배너들의 그림 판(장마다 눈 · 펫)
	local t0 = os.clock()

	-- 카운트다운의 도장 판(오른쪽 그림 칸): 「출석 n/8」 · 칸 여덟(찍힌 칸 = 금빛 · 받은 칸 = 초록 · 큰 칸 = 금빛 테)
	local function stamps(f: Frame)
		local cd = ctx.countdown and ctx.countdown()
		local CDD = Countdown.DATA
		local n, got, days = (cd and cd.n) or 0, (cd and cd.got) or 0, (cd and cd.days) or CDD.days
		local card = Ui.box(f, S.art, S.spanY, S.artW, 30, hex(LOOK.titleShade))
		card.BackgroundTransparency = 0.35
		card.Name = "Stamps"
		Ui.text(f, Format.fill(Countdown.WORDS.count, { n = n, days = days }), S.art + 5, S.spanY + 3, S.artW - 10, { color = hex(LOOK.purse) })
		local cell, gap = 9, 2
		local x0 = S.art + math.floor((S.artW - (days * cell + (days - 1) * gap)) / 2)
		for k = 1, days do
			local big = table.find(CDD.big, k) ~= nil
			local edge = Ui.box(f, x0 + (k - 1) * (cell + gap), S.spanY + 18, cell, cell, if big then hex(LOOK.gold) else hex("#41557f"))
			edge.Name = "Stamp" .. k
			Ui.box(edge, 1, 1, cell - 2, cell - 2, if k <= got then C.green elseif k <= n then hex(LOOK.gold) else hex(LOOK.chip))
		end
	end

	local function banner(parent: Frame, st, y: number)
		local e = st.def
		local face = EventTab.face(st) -- (지금 기간의 이름 · 설명 · 하늘 · 펫 — 2026-12-01 밤 2)
		local tone = D.tones[face.tone] or D.tones.night
		local f = Ui.group(parent, 0, y, w, S.h, "Banner_" .. e.id)
		-- 판: 테두리 한 점 · 그림 판(밤하늘 · 별 · 달 · 내리는 눈 · 눈 덮인 땅)
		Ui.box(f, 0, 0, w, S.h, hex(tone.edge))
		-- (land · sun · petals · stars = 봄의 판 — 병아리 지원 2026-12-05: 풀밭 · 해 · 날리는 꽃잎 · 별 없음)
		local scene = WinterScene.new(f, 1, 1, w - 2, S.h - 2, { ground = S.h - 2 - S.ground, sky = tone.sky, aurora = tone.aurora, moon = S.moon, flakes = if tone.petals then tone.petals.n else D.flakes, dot = S.dot, name = "Scene",
			land = tone.land, sun = tone.sun, flakeColor = tone.petals and tone.petals.color, stars = tone.stars })
		table.insert(scenes, scene)
		-- 오른쪽 그림 칸: 펫 · 도장 판
		if e.art == "pets" and face.pets then
			local gap = 4
			scene.row(face.pets, S.art - 1 + math.floor((S.artW - scene.rowWidth(face.pets, gap)) / 2), gap)
		elseif e.art == "stamps" then
			stamps(f)
		end
		-- 그림 · 글(이름 = 큰 글씨에 그림자 — 「눈꽃 달밤」 창의 제목과 같은 꼴)
		if face.icon and Ui.hasPic(face.icon) then
			Ui.pic(f, face.icon, S.pic[1], S.pic[2]) -- (그 축제의 그림 — 설날 대축제 = 엽전: 2026-12-23 S846)
		end
		local stateText = EventWindow.stateText(st)
		local nameW = S.art - S.tx - 4 -- (오른쪽 그림 칸의 왼쪽까지)
		Ui.text(f, face.name, S.tx + 1, S.nameY + 1, nameW, { font = "title", color = hex(LOOK.titleShade) })
		Ui.text(f, face.name, S.tx, S.nameY, nameW, { font = "title", color = hex(LOOK.title) })
		Ui.text(f, stateText, w - S.stateW - 12, S.nameY + 3, S.stateW, { align = "right", color = C.accent, outline = true }) -- (오른쪽 끝 12점 = 노란 점의 자리)
		Ui.text(f, face.line, S.tx, S.lineY, w - S.tx - 8, { color = hex(LOOK.sub), outline = true })
		-- 기간: 지금의 것과 그다음 하나만(2026-12-01 밤 2 — 겨울 이벤트의 기간이 셋(첫눈 축제 · 오로라 새해 · 눈꽃 상점만)이 되어 셋째 줄이 눈 덮인 땅에 닿았다 · 지난 기간은 뺀다)
		if st.personal then
			-- 그 계정의 배너: 기간 대신 그 계정의 줄 둘까지(병아리 지원 — 「사냥 경험치 +100% · Lv.29까지」 · 「Lv.10에 펫 「아기 병아리」」)
			for k, line in st.personal.lines or {} do
				if k <= 2 then
					Ui.text(f, line, S.tx, S.spanY + (k - 1) * S.spanLine, S.art - S.tx - 4, { color = if k == 1 then C.text else C.dim, outline = true })
				end
			end
		else
			local k0 = math.max(1, st.span or st.next or 1)
			for k = k0, math.min(#e.spans, k0 + 1) do
				Ui.text(f, EventWindow.spanText(e.spans[k]), S.tx, S.spanY + (k - k0) * S.spanLine, S.art - S.tx - 4, { color = if st.span == k then C.text else C.dim, outline = true })
			end
		end
		local function open()
			if ctx.eventOpen then
				ctx.eventOpen(e)
			end
		end
		Ui.hit(f).Activated:Connect(open)
		local btn = Ui.button(f, W.open, w - S.btnW - 6, S.h - S.ground - S.btnH - 5, S.btnW, open, { h = S.btnH, main = true })
		btn.frame.Name = "Open"
		btn.frame.ZIndex = 10 -- (배너 전체를 덮는 누름 칸보다 위)
		if ctx.eventReady and ctx.eventReady(e.id) then
			local dot = Ui.box(f, w - 9, 2, 7, 7, C.ink)
			dot.Name = "Ready"
			Ui.box(dot, 1, 1, 5, 5, C.gold)
		end
	end

	-- 관리자 줄: 제목 · 지금 보는 날짜 / 날짜 단추들 / 「끔」 「이벤트 기록 지우기」
	local function adminRow(parent: Frame, y: number)
		local shift = ctx.eventShift and ctx.eventShift() or nil
		local nowDay = EventTab.dayOf(EventTab.clock())
		Ui.text(parent, W.adminHead, 0, y, 130, { color = C.accent })
		local on = typeof(shift) == "number"
		local today = nil
		local days = EventTab.keyDates()
		for _, day in days do
			if on and EventTab.dayAt(day) == nowDay then
				today = day
			end
		end
		-- (단추에 없는 날짜로 보는 중이면 — Studio의 LuneDate — 날짜 대신 「…」)
		local label = if on and today then Format.fill(W.adminOn, { ma = today[2], da = today[3] }) elseif on then "…" else W.adminNone
		Ui.text(parent, label, 134, y, w - 134, { align = "right", color = if on then C.gold else C.dim })
		local n = #days
		local per = EventWindow.datesPerRow(n)
		local bw = math.floor((w - (per - 1) * 4) / per)
		for i, day in days do
			local col, row = (i - 1) % per, math.floor((i - 1) / per)
			local b = Ui.button(parent, EventWindow.dateLabel(day), col * (bw + 4), y + 14 + row * (S.adminBtnH + 4), bw, function()
				if ctx.eventPreview then
					ctx.eventPreview(EventWindow.dateText(day))
				end
			end, { h = S.adminBtnH, font = "small", main = today == day })
			b.frame.Name = "Date_" .. EventWindow.dateLabel(day)
		end
		y += math.floor((n - 1) / per) * (S.adminBtnH + 4) -- (두 줄이면 「끔」 · 「기록 지우기」가 한 줄 아래로)
		local off = Ui.button(parent, W.adminOff, 0, y + 14 + S.adminBtnH + 4, 60, function()
			if ctx.eventPreview then
				ctx.eventPreview("")
			end
		end, { h = S.adminBtnH, font = "small", main = not on })
		off.frame.Name = "DateOff"
		local sure = os.clock() - armed < 6
		Ui.button(parent, if sure then W.adminSure else W.adminReset, 64, y + 14 + S.adminBtnH + 4, 130, function()
			if os.clock() - armed < 6 then
				armed = -99
				if ctx.eventReset then
					ctx.eventReset()
				end
			else
				armed = os.clock()
				task.delay(6.1, function()
					pcall(view.refresh)
				end)
			end
			view.refresh()
		end, { h = S.adminBtnH, font = "small" }).frame.Name = "DateReset"
	end

	-- 지은 것의 지문: 보이는 이벤트와 그 지금 · 노란 점 · 관리자 줄의 날짜
	local function mark(): string
		local parts = {}
		for _, st in EventTab.list() do
			table.insert(parts, ("%s:%s:%s:%s:%s"):format(st.def.id, tostring(st.span), tostring(st.left), tostring(st.wait), tostring(ctx.eventReady ~= nil and ctx.eventReady(st.def.id))))
			if st.personal then -- (그 계정의 배너 — 글이 바뀌면 다시 짓는다)
				table.insert(parts, tostring(st.personal.text) .. "/" .. table.concat(st.personal.lines or {}, "/"))
			end
		end
		table.insert(parts, tostring(EventWindow.admin) .. tostring(ctx.eventShift and ctx.eventShift() or nil) .. tostring(os.clock() - armed < 6))
		local cd = ctx.countdown and ctx.countdown() -- (도장 판 — 서버의 판이 오면 다시 짓는다)
		table.insert(parts, ("cd%s/%s"):format(tostring(cd and cd.n), tostring(cd and cd.got)))
		return table.concat(parts, "|")
	end

	-- 장마다: 배너들의 내리는 눈 · 펫
	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		local t = os.clock() - t0
		for _, sc in scenes do
			sc.step(t)
		end
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	local rebuild
	-- me가 오면(창 틀 — 서버가 내 상태를 보낼 때마다) 보이는 것이 바뀌었을 때만 다시 짓는다 · me 없이 부르면 늘 다시 짓는다
	function view.refresh(me: any)
		local m = mark()
		if me ~= nil and drawn == m then
			return
		end
		drawn = m
		Ui.holdScroll(body, "events", rebuild) -- (배너 목록의 보던 자리 — 2026-12-29 S884)
	end
	rebuild = function()
		table.clear(scenes)
		if holder then
			holder:Destroy() -- (펫의 그림도 함께 — 배너 안에 있다)
		end
		holder = Ui.group(body, 0, 0, w, h, "Events")
		local list = EventTab.list()
		if #list == 0 then
			Ui.text(holder :: Frame, W.empty, 0, math.floor((S.h - Ui.M.small) / 2), w, { align = "center", color = C.dim })
		end
		-- 배너가 S.maxN개보다 많으면 배너 칸만 스크롤(아래 안내 줄 · 관리자 줄은 그대로 · 오른쪽 끝 3점 = 민트 막대)
		local into: Instance = holder :: Frame
		if S.maxN and #list > S.maxN then
			into = Ui.scroll(holder :: Frame, 0, 0, w, EventWindow.listH(S.maxN), EventWindow.listH(#list))
		end
		for i, st in list do
			banner(into :: any, st, (i - 1) * (S.h + S.gap))
		end
		local adminH = if EventWindow.admin then EventWindow.adminH() else 0
		Ui.text(holder :: Frame, W.foot, 0, h - adminH - Ui.M.small - 1, w, { color = C.dim })
		if EventWindow.admin then
			adminRow(holder :: Frame, h - adminH + 4)
		end
	end
	view.refresh()
	return view
end

return EventWindow
