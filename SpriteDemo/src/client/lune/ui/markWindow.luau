-- 「길드 마크」 창(2026-12-30 S908 — 사용자 "길드마크 만들어서 …" · "마크 크기가 너무 큰데?  달돈 받자 처음 만들때랑 바꿀때 5000만달돈").
--  여는 곳: 길드 창 위의 「마크」 단추(길드장 · 부길드장에게만 — ui/guildWindow.luau).
--  위: 크게 본 마크 · 이름표에 붙은 실제 크기의 모습(내 이름 · 내 길드 — Ui.tag 그대로)
--  탭 셋: 「바탕」(모양 19 + 없음 · 나누기 12) · 「색」(바탕 색 · 둘째 색 · 무늬 색 — 스무 색씩) · 「무늬」(72 — 넘치면 굴린다 · 무늬 테두리 있음 / 없음). 고를 때마다 위의 모습이 바로 바뀐다
--  아래: 값(처음 만들 때도 바꿀 때도 달돈 5,000만) · 내 달돈 · 「이 마크로 만들기 / 바꾸기」(한 번 더 눌러야 산다)
--  서버: Net "Guild" "mark"(마크의 글) — modules/guild.luau markSet(문서에 적혔을 때만 달돈이 빠진다). 고르던 것은 창을 닫았다 열어도 남는다
--  [창의 꼴 · 치수는 제가 정한 것]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local GuildMark = require(lune.sim.guildMark)
local UI = require(lune.data["ui.generated"])
local Format = require(lune.ui.format)
local MarkView = require(script.Parent.markView)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local D = GuildMark.DATA
local W = D.words
local WIDTH = 272
local TOP_H, TAB_Y, AREA_Y, AREA_H = 66, 74, 94, 190
local FOOT_Y = AREA_Y + AREA_H + 6
local SURE = 6 -- 「한 번 더」가 살아 있는 시간(초 — 길드 창과 같다)
local CELL_W, CELL_H, PER = 38, 31, 7 -- 모양 · 나누기의 칸(가장 넓은 리본 28점이 칸 안에 드는 폭)
local SYM_W, SYM_H, SYM_PER = 29, 27, 9 -- 무늬의 칸
local SW_W, SW_H, SW_PER = 27, 20, 10 -- 색의 칸

local GROUND = Color3.fromRGB(70, 80, 104) -- 마크를 놓아 보는 바탕(게임의 밤하늘 색 — 창의 어두운 판에서는 남색 · 검정 마크가 묻힌다)

local MarkWindow = {}
MarkWindow.tab = "plate"
MarkWindow.draft = nil :: any -- 고르던 마크(표) — 사고 나면 비운다

function MarkWindow.size(): (number, number)
	return WIDTH, FOOT_Y + 42 + Ui.M.button
end

-- 누르는 칸 하나(테두리 한 점 — 고른 것은 민트). fill = 속의 색
local function pickCell(parent: Instance, x: number, y: number, w: number, h: number, fill: Color3?, onPick: () -> ())
	local group = Ui.group(parent, x, y, w, h, "Pick")
	local edge = Ui.box(group, 0, 0, w, h, C.line)
	local inner = Ui.box(group, 1, 1, w - 2, h - 2, fill or GROUND)
	inner.ZIndex = 2
	local item = { frame = group, on = false, inner = inner }
	function item.set(_, on: boolean)
		item.on = on
		edge.BackgroundColor3 = if on then C.accent else C.line
		local pad = if on then 2 else 1
		inner.Position = UDim2.fromOffset(pad, pad)
		inner.Size = UDim2.fromOffset(w - pad * 2, h - pad * 2)
	end
	function item.dim(_, off: boolean)
		inner.BackgroundTransparency = if off then 0.75 else 0
	end
	Ui.onTap(Ui.hit(group), onPick)
	return item
end

function MarkWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local alive, busy = true, false
	local msg, msgColor = nil :: string?, C.dim
	local armedAt = -99
	local me: any = nil

	local function guildNow(): any
		local got = ctx.guild and ctx.guild() or nil
		return if typeof(got) == "table" and typeof(got.guild) == "table" then got.guild else nil
	end
	local function have(): number
		if me and typeof(me.money) == "number" then
			return me.money
		end
		local got = ctx.guild and ctx.guild() or nil
		return if typeof(got) == "table" and typeof(got.money) == "number" then got.money else 0
	end
	-- 고르는 것: 고르던 것 → 지금 길드의 마크 → 처음 마크
	local pick = MarkWindow.draft
	if not pick then
		local g = guildNow()
		pick = (g and GuildMark.parse(g.mark)) or GuildMark.parse(D.first)
		pick = table.clone(pick)
		if pick.c1 == 0 then
			pick.c1, pick.d = 13, 1
		end
		if pick.c2 == 0 then
			pick.c2 = 18
		end
	end
	local function code(): string
		return GuildMark.pack(pick) :: string
	end
	local function codeWith(change: { [string]: number }): string
		local t = table.clone(pick)
		for k, v in change do
			t[k] = v
		end
		return GuildMark.pack(t) :: string
	end

	-- 위: 크게 · 이름표의 모습
	local bigBox = Ui.box(body, 0, 0, TOP_H, TOP_H, GROUND)
	bigBox.Name = "Big"
	local big = MarkView.new(bigBox, nil, 0, 0, 2)
	Ui.text(body, W.look, TOP_H + 8, 0, w - TOP_H - 8, { color = C.dim })
	local stand = Ui.box(body, TOP_H + 8, 15, w - TOP_H - 8, TOP_H - 15, GROUND)
	stand.Name = "Look"
	local tag = Ui.tag(stand, "", C.text, w - TOP_H - 70, true, "")
	view.big, view.tag = big, tag
	local function placeTag()
		tag.Frame.Position = UDim2.fromOffset(math.floor((w - TOP_H - 8 - tag.Width) / 2) + 10, 10)
	end

	-- 탭
	local tabs, tx = {}, 0
	local area: Frame? = nil
	local paint: (() -> ())? = nil
	local rebuild: () -> ()
	for _, id in { "plate", "color", "sym" } do
		local t = Ui.tab(body, W.tabs[id], tx, TAB_Y, function()
			if MarkWindow.tab ~= id then
				MarkWindow.tab = id
				rebuild()
			end
		end)
		t.frame.Name = "Tab_" .. id
		tabs[id] = t
		tx += t.width + 18
	end

	-- 아래
	local cost = Ui.text(body, Format.fill(W.cost, { n = Format.comma(D.cost) }), 0, FOOT_Y, w, { color = C.gold })
	local coin = Ui.text(body, "", 0, FOOT_Y + 13, w, { color = C.dim })
	local status = Ui.text(body, "", 0, FOOT_Y + 26, w, { color = C.dim })
	local buy: any = nil
	view.cost, view.coin, view.status = cost, coin, status

	local function changed(k: string, v: number)
		if busy then
			return
		end
		pick[k] = v
		MarkWindow.draft = pick
		msg = nil
		armedAt = -99
		if paint then
			paint()
		end
		view.refresh()
	end

	local function plateTab(p: Frame)
		Ui.text(p, W.shape, 0, 0, w, { color = C.accent })
		local shapes, divs = {}, {}
		for i = 0, #D.plates do
			local cell = pickCell(p, (i % PER) * CELL_W, 13 + math.floor(i / PER) * CELL_H, CELL_W - 2, CELL_H - 1, nil, function()
				changed("b", i)
			end)
			cell.frame.Name = "Shape" .. i
			if i == 0 then
				local x = Ui.part(cell.frame, "uClose", 0, 0) -- (바탕 없음 = × 표 — 글은 스페인어가 칸을 넘친다)
				x.Position = UDim2.fromOffset(math.floor((CELL_W - 2 - x.Size.X.Offset) / 2), math.floor((CELL_H - 1 - x.Size.Y.Offset) / 2))
				x.ZIndex = 4
			else
				cell.mark = MarkView.new(cell.frame, nil, 0, 0, 1, 4, true)
			end
			shapes[i] = cell
		end
		local dy = 13 + 3 * CELL_H + 6
		Ui.text(p, W.div, 0, dy, w, { color = C.accent })
		for i = 1, D.divs do
			local cell = pickCell(p, ((i - 1) % PER) * CELL_W, dy + 13 + math.floor((i - 1) / PER) * CELL_H, CELL_W - 2, CELL_H - 1, nil, function()
				if pick.b ~= 0 then
					changed("d", i)
				end
			end)
			cell.frame.Name = "Div" .. i
			cell.mark = MarkView.new(cell.frame, nil, 0, 0, 1, 4, true)
			divs[i] = cell
		end
		paint = function()
			local mx, my = (CELL_W - 2) / 2, (CELL_H - 1) / 2
			for i, cell in shapes do
				cell:set(pick.b == i)
				if cell.mark then
					cell.mark:set(codeWith({ b = i }))
					cell.mark:center(mx, my)
				end
			end
			for i, cell in divs do
				cell:set(pick.b ~= 0 and pick.d == i)
				cell:dim(pick.b == 0)
				cell.mark:set(if pick.b ~= 0 then codeWith({ d = i }) else nil)
				cell.mark:center(mx, my)
			end
		end
	end

	local function colorTab(p: Frame)
		local lists = {}
		for k, q in { { "c1", W.c1, W.noC1 }, { "c2", W.c2, W.noC2 }, { "sc", W.sc, false } } do
			local y = (k - 1) * 62
			Ui.text(p, q[2], 0, y, 90, { color = C.accent })
			local note = if q[3] then Ui.text(p, q[3], 92, y, w - 92, { color = C.dim, align = "right" }) else nil
			local cells = {}
			for i, tint in MarkView.COLORS do
				local cell = pickCell(p, ((i - 1) % SW_PER) * SW_W, y + 13 + math.floor((i - 1) / SW_PER) * (SW_H + 1), SW_W - 2, SW_H, tint, function()
					if q[1] == "sc" or (pick.b ~= 0 and (q[1] == "c1" or pick.d > 1)) then
						changed(q[1], i)
					end
				end)
				cell.frame.Name = "Color_" .. q[1] .. "_" .. i
				cells[i] = cell
			end
			lists[q[1]] = { cells = cells, note = note }
		end
		paint = function()
			for id, l in lists do
				local off = id ~= "sc" and (pick.b == 0 or (id == "c2" and pick.d <= 1))
				if l.note then
					l.note:show(off)
					if id == "c2" then
						l.note:set(if pick.b == 0 then "" else W.noC2)
					end
				end
				for i, cell in l.cells do
					cell:set(not off and pick[id] == i)
					cell:dim(off)
				end
			end
		end
	end

	local function symTab(p: Frame)
		Ui.text(p, W.line, 0, 5, 110, { color = C.accent })
		local on = Ui.button(p, W.lineOn, w - 122, 0, 60, function()
			changed("line", 1)
		end, { h = 20 })
		local off = Ui.button(p, W.lineOff, w - 60, 0, 60, function()
			if pick.b ~= 0 then
				changed("line", 0)
			end
		end, { h = 20 })
		on.frame.Name, off.frame.Name = "LineOn", "LineOff"
		local rows = math.ceil(#D.symbols / SYM_PER)
		local scroll = Ui.scroll(p, 0, 24, w, AREA_H - 24, rows * SYM_H, 4)
		scroll.Name = "Symbols"
		local cells = {}
		for i = 1, #D.symbols do
			local cell = pickCell(scroll, ((i - 1) % SYM_PER) * SYM_W, math.floor((i - 1) / SYM_PER) * SYM_H, SYM_W - 2, SYM_H - 2, nil, function()
				changed("s", i)
			end)
			cell.frame.Name = "Sym" .. i
			cell.mark = MarkView.new(cell.frame, nil, 0, 0, 1, 4)
			cells[i] = cell
		end
		pcall(function() -- (고른 무늬가 아래쪽이면 보이게)
			local y = math.floor((pick.s - 1) / SYM_PER) * SYM_H
			scroll.CanvasPosition = Vector2.new(0, math.clamp(y - SYM_H * 2, 0, math.max(0, rows * SYM_H - (AREA_H - 24))))
		end)
		paint = function()
			for i, cell in cells do
				cell:set(pick.s == i)
				cell.mark:set(GuildMark.pack({ b = 0, s = i, sc = pick.sc, line = 1 }))
				cell.mark:center((SYM_W - 2) / 2, (SYM_H - 2) / 2)
			end
			on:setMain(pick.line == 1 or pick.b == 0)
			off:setMain(pick.line == 0 and pick.b ~= 0)
			off:setEnabled(pick.b ~= 0)
		end
	end

	rebuild = function()
		if area then
			area:Destroy()
		end
		local p = Ui.group(body, 0, AREA_Y, w, AREA_H, "Area")
		area = p
		for id, t in tabs do
			t:setOn(id == MarkWindow.tab)
		end
		if MarkWindow.tab == "color" then
			colorTab(p)
		elseif MarkWindow.tab == "sym" then
			symTab(p)
		else
			plateTab(p)
		end
		if paint then
			paint()
		end
	end

	buy = Ui.button(body, W.make, 0, FOOT_Y + 42, w, function()
		if busy or not ctx.decorDo then
			return
		end
		if os.clock() - armedAt >= SURE then -- 처음 누르면 「한 번 더 — 50,000,000 달돈」
			armedAt = os.clock()
			local mine = armedAt
			task.delay(SURE + 0.1, function()
				if alive and armedAt == mine then
					armedAt = -99
					view.refresh()
				end
			end)
			view.refresh()
			return
		end
		armedAt = -99
		busy = true
		view.refresh()
		ctx.decorDo("mark", code(), function(ok: boolean, why: string?)
			busy = false
			if ok then
				MarkWindow.draft = nil
			end
			if not alive then
				return
			end
			msg, msgColor = why, if ok then C.accent else C.red
			view.refresh()
		end)
	end, { main = true })
	buy.frame.Name = "MarkBuy"
	view.buy = buy

	function view.refresh(newMe: any)
		if not alive then
			return
		end
		me = newMe or me or (ctx.me and ctx.me()) or nil
		local g = guildNow()
		local now = code()
		big:set(now)
		big:center(TOP_H / 2, TOP_H / 2)
		tag:SetText(if ctx.myName then tostring(ctx.myName()) else "")
		Ui.tagLead(tag, ("Lv.%d"):format(if me and typeof(me.level) == "number" then me.level else 1))
		Ui.tagGuild(tag, if g then g.name else "", now)
		placeTag()
		local first = not g or not g.mark
		local same = g ~= nil and g.mark == now
		local can = g ~= nil and g.can.mark == true
		local poor = have() < D.cost
		buy:setText(if os.clock() - armedAt < SURE then Format.fill(W.sure, { n = Format.comma(D.cost) }) elseif first then W.make else W.change)
		buy:setEnabled(can and not same and not poor and not busy)
		coin:set(Format.fill(W.have, { n = Format.comma(have()) }))
		coin:color(if poor then C.red else C.dim)
		if msg then
			status:set(msg)
			status:color(msgColor)
		elseif not can then
			status:set(if g then W.who else UI.guild.why.none)
			status:color(C.red)
		elseif same then
			status:set(W.same)
			status:color(C.dim)
		else
			status:set(if poor then UI.guild.why.money else "")
			status:color(C.red)
		end
	end
	function view.destroy()
		alive = false
	end
	rebuild()
	if ctx.guildFetch then
		ctx.guildFetch()
	end
	view.refresh()
	return view
end

return MarkWindow
