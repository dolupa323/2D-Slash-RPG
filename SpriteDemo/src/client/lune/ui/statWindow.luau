-- 능력치 창 — 남은 점수, 다섯 능력치와 + 단추, 「자동으로 찍기」, 아래에 전투력과 체력.
--  찍는 것은 서버에 부탁한다(StatAdd · StatAuto). 서버가 내 상태를 다시 보내면 고쳐 그린다. 화면 오른쪽의 옆 판(ui/windows.luau).
--  능력치에 마우스를 올리면(터치는 그 줄을 누르면) 창 옆에 설명 판이 뜬다 — 그 직업에게 무엇을 해 주는지와 지금 레벨에서 1점에 얼마가 오르는지.
--   사용자 2026-10-07: "능력치에 각각 스텟별로 마우스 올리면 호버로 스텟 효과를 보여줘야합니다. 뭔지알고 스텟을찍으라는건지"
--   글과 숫자는 shared/lune/ui/format.luau의 statTip(공방의 횡스크롤 시험 탭 — js/lune/ui/paint.js의 paintStat · tipPanel과 같은 그림). 이 직업이 안 쓰는 능력치는 이름이 흐리다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local N = require(ReplicatedStorage.shared.lune.config.numbers)
local Format = require(ReplicatedStorage.shared.lune.ui.format)
local Layout = require(ReplicatedStorage.shared.lune.ui.layout)
local UI = require(ReplicatedStorage.shared.lune.data["ui.generated"])
local Titles = require(ReplicatedStorage.shared.lune.sim.titles) -- 칭호(2026-10-26)
local Stage = require(script.Parent.Parent.stage)
local Ui = require(script.Parent.ui)

local STATS = N.data.STATS
local C = Ui.COLOR
local S = Layout.STAT
local TIP = S.tip
local MARK = UI.statTip.marks
local TIPCOLOR = { main = C.gold, sub = C.accent, none = C.dim, hp = C.text }

local StatWindow = {}
StatWindow.TITLE_PICK = { row = 20, rows = 7 }
StatWindow.per = 1 -- 「한 번에」 찍는 점수(창을 닫았다 열어도 그대로 — 2026-11-10)

function StatWindow.size(): (number, number)
	return Layout.statBody(#STATS.order)
end

StatWindow.PLUS_PAD = { 6, 6, 2, 2 } -- 「+」의 눌리는 영역을 넓히는 폭 { 왼 · 오른 · 위 · 아래 } — 줄 30점 안(단추 26)
function StatWindow.build(body: Frame, ctx, w: number, _h: number)
	local points = Ui.text(body, "", 0, 0, w, { color = C.gold })
	-- 노란 점(2026-10-31 사용자 "메뉴에 노란점 떠있어서 눌러서 들어가면 세부ui에서는 노란점 표시가 없어서 가시성이 안좋아"): 찍을 점수가 남았다 — 「남은 점수 n」 바로 뒤 · 메뉴 단추의 점과 같은 그림
	local pointsDot = Ui.box(body, 0, 2, 6, 6, C.ink)
	Ui.box(pointsDot, 1, 1, 4, 4, C.gold)
	pointsDot.ZIndex = 9
	pointsDot.Visible = false
	-- 한 번에 찍는 점수(2026-11-10 사용자 "스텟 찍기 숫자 입력해서 몇씩 찍을수 있게 해줘 지금 스텟 초기화하고나서 +버튼을 엄청많이 눌러서 찍어야하는 불편함이 있어"):
	--  맨 윗줄 오른쪽 「한 번에 [n]」 — +를 누르면 n점(남은 점수보다 크면 남은 만큼 · 서버 Hero.addStat이 n점을 한 번에). 자리는 공방 design/ui.js UILAYOUT.stat.per(제가 정한 것)
	local PER = S.per
	Ui.text(body, UI.skillWords.per, w - PER.w - 4 - PER.label, 2, PER.label, { align = "right", color = C.dim })
	local per = Ui.numberField(body, w - PER.w, -3, PER.w, PER.h, StatWindow.per, function(n)
		StatWindow.per = n
	end)
	per.box.Parent.Name = "Per"
	StatWindow.perField = per
	local rows = {}
	local last = nil -- 마지막으로 받은 내 상태
	local tip = nil -- 떠 있는 설명 판 { frame, id }

	local function hideTip()
		if tip then
			tip.frame:Destroy()
			rows[tip.id].back.Visible = false
			tip = nil
		end
	end

	-- 설명 판: 칸과 같은 판에 제목(주 노랑 · 부 민트 · 안 쓰는 것 흐림) · 그 옆의 꼬리표 · 글 줄들. 창의 왼쪽에 붙인다(창이 화면 왼쪽에 있으면 오른쪽에)
	local function showTip(id: string)
		if not last or (tip and tip.id == id) then
			return
		end
		hideTip()
		local sh = last.sheet
		local t = Format.statTip(last.class, id, last.level, if sh then sh.attack * (1 + sh.dmg / 100) * (1 + sh.final / 100) else nil) -- 1점의 값 = 스탯 공격력이 오르는 만큼(지금 낀 무기로 — 2026-10-15)
		local color = TIPCOLOR[t.kind]
		local inner = TIP.w - TIP.pad * 2
		local frame = Ui.group(body, 0, 0, TIP.w, 10, "Tip")
		frame.ZIndex = 20
		local back = Ui.part(frame, "uTip", 0, 0, TIP.w, 10)
		local title = Ui.text(frame, t.title, TIP.pad, TIP.pad, inner, { font = "body", color = color })
		if t.tag ~= "" then
			local tw = title:size()
			Ui.text(frame, t.tag, TIP.pad + tw + 8, TIP.pad + 2, inner - tw - 8, { color = color })
		end
		local y = TIP.pad + TIP.title
		for i, line in t.lines do
			local tint = if i > 1 then (if t.kind == "none" then C.dim else C.accent) elseif t.kind == "none" then C.red else C.text
			local label = Ui.text(frame, line, TIP.pad, y, inner, { lines = TIP.lines, line = TIP.line, color = tint })
			local _, lh = label:size()
			y += math.max(1, math.floor(lh / TIP.line + 0.5)) * TIP.line
		end
		local h = y - (TIP.line - Ui.M.small) + TIP.pad
		frame.Size = UDim2.fromOffset(TIP.w, h)
		back.Size = UDim2.fromOffset(TIP.w, h)
		local left = -Ui.WIN.pad - TIP.gap - TIP.w
		-- 기준 격자 안의 자리로 잰다(화면이 넓으면 기준 격자 양옆에 검은 띠가 있다 — 2026-10-18 검토: 띠의 폭까지 더해 설명이 띠 속으로 나가 안 보였다)
		if (body.AbsolutePosition.X - Stage.ui.AbsolutePosition.X) / Stage.uiScale + left < 4 then
			left = w + Ui.WIN.pad + TIP.gap -- 왼쪽에 자리가 없다(창이 화면 왼쪽에 있다)
		end
		frame.Position = UDim2.fromOffset(left, rows[id].y - 2)
		rows[id].back.Visible = true
		tip = { frame = frame, id = id }
	end

	local y = S.top
	for _, id in STATS.order do
		local ty = y + math.floor((Ui.M.button - Ui.M.body) / 2)
		local back = Ui.box(body, -6, y - 2, w - S.plusW, S.row, C.panel2)
		back.Name = "Hot"
		back.Visible = false
		local name = Ui.text(body, STATS.names[id], 0, ty, S.tagX - 4, { font = "body" })
		local tag = Ui.text(body, "", S.tagX, ty + 1, 30, { color = C.accent })
		local value = Ui.text(body, "", S.tagX + 32, ty, w - S.tagX - 32 - S.valueRight, { font = "body", align = "right" })
		local plus = Ui.button(body, "+", w - S.plusW, y, S.plusW, function()
			local n = per.get()
			StatWindow.per = n
			ctx.send("StatAdd", id, math.clamp(n, 1, math.max(1, if last then last.ap else n))) -- (「한 번에」의 점수 — 남은 것보다 크면 남은 만큼)
		end, { pad = StatWindow.PLUS_PAD }) -- (눌리는 영역을 넓힌다 — 2026-11-19 폰 검토: 30x26)
		-- 줄에 마우스를 올리면 설명이 뜨고, 벗어나면 사라진다. 터치는 줄을 누르면 뜨고 한 번 더 누르면 사라진다
		local over = Instance.new("TextButton")
		over.Name = "Over_" .. id
		over.Text = ""
		over.BackgroundTransparency = 1
		over.Position = UDim2.fromOffset(-6, y - 2)
		over.Size = UDim2.fromOffset(w - S.plusW, S.row)
		over.ZIndex = 8
		over.Parent = body
		over.MouseEnter:Connect(function()
			showTip(id)
		end)
		over.MouseLeave:Connect(function()
			if tip and tip.id == id then
				hideTip()
			end
		end)
		over.Activated:Connect(function(input)
			if input and input.UserInputType == Enum.UserInputType.Touch and tip and tip.id == id then
				hideTip()
			else
				showTip(id)
			end
		end)
		rows[id] = { name = name, tag = tag, value = value, plus = plus, back = back, y = y }
		y += S.row
	end
	y += 4
	-- 「자동으로 찍기」 옆에 「초기화」(공짜 · 몇 번이든 — 2026-10-21 사용자: "스텟, 스킬 초기화 완전무료로 풀겠습니다"). 잘못 누르지 않게 두 번 눌러야 한다(「정말 초기화?」 — 3초 안에 · 스킬 창과 같다)
	local resetW = S.resetW
	local auto = Ui.button(body, "자동으로 찍기", 0, y, w - resetW - 6, function()
		ctx.send("StatAuto")
	end, { main = true })
	StatWindow.autoFrame = auto.frame -- 튜토리얼(꿈)의 「능력치 찍기」 미션에서 반짝인다(2026-10-14)
	local resetArmed = 0
	local reset
	reset = Ui.button(body, "초기화", w - resetW, y, resetW, function()
		if os.clock() - resetArmed < 3 then
			resetArmed = 0
			reset:setText("초기화")
			ctx.send("StatReset")
		else
			resetArmed = os.clock()
			reset:setText("정말 초기화?")
			task.delay(3.1, function()
				if os.clock() - resetArmed >= 3 then
					reset:setText("초기화")
				end
			end)
		end
	end)
	reset.frame.Name = "Do_statReset"
	y += Ui.M.button + 10
	Ui.line(body, 0, y, w)
	-- 전투력(왼쪽)과 체력(오른쪽)을 한 줄에
	local power = Ui.text(body, "", 0, y + 10, math.floor(w / 2), { color = C.gold })
	local hp = Ui.text(body, "", math.floor(w / 2), y + 10, w - math.floor(w / 2), { align = "right" })
	-- 칭호(2026-10-26 — sim/titles.luau): 「칭호」 · 단 칭호의 이름(그 색 · 없으면 「없음」) · 「바꾸기」 = 없음 → 가진 칭호를 높은 차례로 → 없음. 가진 칭호가 없으면 단추가 꺼진다
	local TW = Titles.WORDS
	local ty = y + 10 + S.titleTop
	local titleLabel = Ui.text(body, TW.label, 0, ty + math.floor((Ui.M.button - Ui.M.body) / 2), S.tagX - 4, { font = "body", color = C.dim })
	local titleName = Ui.text(body, "", S.tagX, ty + math.floor((Ui.M.button - Ui.M.body) / 2), w - S.tagX - S.resetW - 6, { font = "body" })
	-- (2026-11-24 English) a title that does not fit the name box (82 dots from tagX) is written right after the label instead (130 dots):
	--  "Heir Beyond the Full Moon" · "Heir of the Full Moon" · "Pumpkin Harvester" were cut with "…" even in the small font. A title that fits stays where it was.
	local titleNarrow = w - S.tagX - S.resetW - 6
	local titleWideX = Ui.measure(TW.label, "body") + 6
	local titleWide = Ui.text(body, "", titleWideX, ty + math.floor((Ui.M.button - Ui.M.body) / 2), w - titleWideX - S.resetW - 6, { font = "body" })
	-- (2026-11-19 검토: 「바꾸기」가 누를 때마다 다음 칭호로 돌아갔다 — 칭호가 여섯이면 원하는 것까지 여러 번 눌러야 하고 무엇이 있는지도 보이지 않았다.
	--  이제 누르면 이름 줄 위에 목록(「없음」 + 가진 칭호 모두 · 지금 단 것에 민트 줄 · PICK.rows줄을 넘으면 스크롤)이 뜨고 고르면 닫힌다. 다시 누르면 닫는다)
	local PICK = StatWindow.TITLE_PICK
	local picker: Frame? = nil
	local function closePicker()
		if picker then
			picker:Destroy()
			picker = nil
		end
	end
	local change = Ui.button(body, TW.change, w - S.resetW, ty, S.resetW, function()
		if not last then
			return
		end
		if picker then
			closePicker()
			return
		end
		local list = last.titles or {}
		local n = #list + 1
		local pw, ph = w - S.tagX, math.min(n, PICK.rows) * PICK.row + 2
		local holder = Ui.group(body, S.tagX, ty - ph - 2, pw, ph, "TitlePick")
		holder.ZIndex = 30
		Ui.box(holder, 0, 0, pw, ph, C.lineHot)
		Ui.box(holder, 1, 1, pw - 2, ph - 2, C.ink)
		local sc = Ui.scroll(holder, 1, 1, pw - 2, ph - 2, n * PICK.row, 3)
		for i = 0, #list do
			local id = list[i] -- (0번째 = 없음)
			local def = if id then Titles.def(id) else nil
			local row = Ui.group(sc, 0, i * PICK.row, pw - 6, PICK.row, "Pick" .. i)
			if (id == nil and not last.title) or (id ~= nil and last.title == id) then
				Ui.box(row, 0, 1, 2, PICK.row - 2, C.accent)
			end
			Ui.text(row, if def then def.name else TW.none, 8, math.floor((PICK.row - Ui.M.small) / 2), pw - 20, { color = if def then Titles.tint(def, C) else C.off })
			Ui.hit(row).Activated:Connect(function()
				ctx.send("Title", id or "")
				closePicker()
			end)
		end
		picker = holder
	end)
	change.frame.Name = "Do_title"
	titleLabel.label.Frame.Name = "TitleLabel" -- (글 칸은 frame이 없다 — label.Frame. 2026-10-26: titleLabel.frame으로 적어 창을 짓다 멈춰 능력치 창이 비었다)

	local view = {}
	function view.refresh(me)
		last = me
		local pair = STATS.classes[me.class]
		points:set(("남은 점수 %d"):format(me.ap))
		pointsDot.Visible = me.ap > 0
		pointsDot.Position = UDim2.fromOffset((points:size()) + 4, 2)
		for _, id in STATS.order do
			local row = rows[id]
			local used = id == "hp" or id == pair[1] or id == pair[2]
			row.tag:set(if id == pair[1] then MARK.main elseif id == pair[2] then MARK.sub else "")
			row.value:set(tostring(if me.sheet and me.sheet.stats then me.sheet.stats[id] else STATS.base + me.stats[id])) -- 처음 4 + 찍은 점수 + 장비의 올스탯(2026-10-15)
			row.name:color(if used then C.text else C.off)
			row.value:color(if used then C.text else C.off)
			row.plus:setEnabled(me.ap > 0)
		end
		auto:setEnabled(me.ap > 0)
		local spent = false
		for _, n in me.stats do
			spent = spent or n > 0
		end
		reset:setEnabled(spent) -- 찍은 능력치가 있을 때만
		power:set(("전투력 %s"):format(Format.short(me.power)))
		hp:set(("최대 체력 %s"):format(Format.short(me.maxHp))) -- 「체력」은 능력치의 이름이라 「최대 체력」(2026-10-15)
		local worn = Titles.def(me.title)
		local titleText = if worn then worn.name else TW.none
		local titleLong = titleWideX < S.tagX and Ui.measure(titleText, "body") > titleNarrow
		titleName:set(if titleLong then "" else titleText)
		titleWide:set(if titleLong then titleText else "")
		titleName:color(if worn then Titles.tint(worn, C) else C.off)
		titleWide:color(if worn then Titles.tint(worn, C) else C.off)
		change:setEnabled(me.titles ~= nil and #me.titles > 0)
		-- 떠 있는 설명은 새 값으로(레벨이 오르면 1점의 값이 달라진다)
		if tip then
			local id = tip.id
			hideTip()
			showTip(id)
		end
	end
	-- 설명 판을 띄운다 · 지운다(시험 · 화면 확인용)
	view.showTip, view.hideTip = showTip, hideTip
	return view
end

return StatWindow
