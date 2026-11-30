-- 출석 창 — 메뉴 → 「출석」 · 그날 처음 들어오면 한 번 뜬다(2026-10-15 · 사용자: "출석보상, 업적 만들어야합니다" — 판 · 보상은 제 제안).
--  모양은 공방 시험 탭의 js/lune/ui/paint.js(paintAttend)와 같다: 머리글(「10월 출석 12/28」 · 「자정에 하루」) · 칸 7 x 4(날 · 보상 그림 · 수 · 큰 칸 ★ · 받은 칸 「받음」) ·
--   받을 것 한 줄(받을 칸들을 더한 것 — 받을 칸이 아닌 칸을 누르면 그 칸의 것) · 안내 한 줄.
--  골라 받기(2026-11-30 사용자: "출석체크나, 패스나 아이템을 한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해"): 받을 칸(찼고 아직 받지 않은 칸)은 빛나고 날 대신 「받기」가 적힌다 —
--   그 칸을 누르면 그 칸만 받는다. 한꺼번에 받는 「받기」 단추는 없앴다. 가방이 차서 못 받은 칸은 그대로 남는다(그 달 안에 다시 누른다).
--  받는 것은 서버가 한다(ctx.attendDo → Attend "claim", 칸). 셈은 shared/lune/sim/attend.luau. 화면 오른쪽의 옆 판(ui/windows.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Attend = require(lune.sim.attend)
local Gift = require(lune.sim.gift)
local Items = require(lune.sim.items)
local Format = require(lune.ui.format)
local Layout = require(lune.ui.layout)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local S = Layout.ATTEND
local D = Attend.DATA
local W = Attend.WORDS

local AttendWindow = {}

function AttendWindow.size(): (number, number)
	return S.w, S.top + S.rows * S.cell + (S.rows - 1) * S.gap + S.lineY + S.rowH + Ui.M.button
end

-- 칸의 그림 · 수(물약은 그 캐릭터의 레벨의 것)
function AttendWindow.cell(r, level: number): (string, string)
	local icon, n = Gift.icon(r)
	if icon == "potion_s" then
		local g = Items.goods(Items.potionFor(level).id)
		icon = if g and g.icon then g.icon else icon
	end
	return icon, Format.short(n)
end

-- 받은 칸의 모음 { [칸] = true } · 받을 칸들(찼고 아직 받지 않은 칸 — 작은 것부터). v.p = 서버가 준 받은 칸의 목록
function AttendWindow.taken(v): { [number]: boolean }
	local set = {}
	for _, k in v.p or {} do
		set[k] = true
	end
	return set
end
function AttendWindow.open(v): { number }
	local set, out = AttendWindow.taken(v), {}
	for k = 1, v.n do
		if not set[k] then
			table.insert(out, k)
		end
	end
	return out
end

-- 받을 것 한 줄: 이름표 · 보여 줄 칸 · 받을 칸들을 말하는가(공방의 attendLabel과 같다)
function AttendWindow.label(v, sel: number?): (string, number, boolean)
	local open = AttendWindow.open(v)
	local ready = #open
	local show = sel or (if ready > 0 then open[1] else math.min(v.days, v.n + 1))
	local label = if sel then Format.fill(W.day, { n = show }) elseif ready > 0 then Format.fill(W.ready, { n = ready }) elseif v.n < v.days then W.next else W.none
	return label, show, ready > 0 and sel == nil
end

-- 받을 칸들을 더한 꾸러미
function AttendWindow.sum(v)
	local out = {}
	for _, k in AttendWindow.open(v) do
		for key, n in D.rewards[k] do
			out[key] = (out[key] or 0) + n
		end
	end
	return out
end

function AttendWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local sel: number? = nil
	local note, noteTone = nil, nil
	local waiting = false -- 서버의 답을 기다리는 중(그동안의 누름은 버린다)
	-- 그 칸을 받는다(받을 칸을 눌렀다)
	local function take(k: number)
		if waiting then
			return
		end
		waiting = true
		local res = ctx.attendDo("claim", k)
		waiting = false
		if res and res.view then
			if (res.got or 0) > 0 then
				note, noteTone = W.got, C.green
			elseif res.why and res.why ~= "none" then
				note, noteTone = W.full, C.red -- 가방이 찼다: 그 칸은 그대로 남는다
			end
			sel = nil
		end
		view.refresh()
	end
	local head = Ui.text(body, "", 0, 2, w, { color = C.gold })
	Ui.text(body, W.reset, 0, 2, w, { align = "right", color = C.dim })
	local cells = {}
	for k = 1, D.days do
		local col, row = (k - 1) % S.cols, math.floor((k - 1) / S.cols)
		local c = {}
		c.slot = Ui.slot(body, col * (S.cell + S.gap), S.top + row * (S.cell + S.gap), S.cell)
		c.slot.frame.Name = "Day" .. k
		c.day = Ui.text(c.slot.frame, tostring(k), 3, 2, S.cell - 6, { color = C.dim }) -- 날 · 받을 칸이면 「받기」
		if table.find(D.big, k) then
			c.star = Ui.smallIcon(c.slot.frame, "star", S.cell - 14, 1) -- (받을 칸인 동안은 숨긴다 — 「받기」 글이 그 자리까지 쓴다)
		end
		c.pic = Ui.pic(c.slot.frame, nil, math.floor((S.cell - 24) / 2), 11)
		c.num = Ui.text(c.slot.frame, "", 3, S.cell - 12, S.cell - 6, { align = "right", outline = true })
		c.taken = Ui.text(c.slot.frame, W.taken, 0, math.floor((S.cell - Ui.M.small) / 2) + 3, S.cell, { align = "center", color = C.green })
		Ui.hit(c.slot.frame).Activated:Connect(function()
			if c.ready then
				take(k) -- 받을 칸: 누르면 그 칸만 받는다(2026-11-30 골라 받기)
				return
			end
			sel = if sel == k then nil else k -- 그 밖의 칸을 누르면 그 칸의 보상이 아래에(한 번 더 누르면 받을 것으로)
			view.refresh()
		end)
		cells[k] = c
	end
	local y = S.top + S.rows * S.cell + (S.rows - 1) * S.gap + S.lineY
	Ui.line(body, 0, y - 4, w)
	local label = Ui.text(body, "", 0, y + 2, w, { color = C.dim })
	local gift = Ui.text(body, "", 0, y + 2, w, { color = C.gold })
	local by = y + S.rowH
	local noteText = Ui.text(body, W.note, 0, by + math.floor((Ui.M.button - Ui.M.small) / 2), w, { color = C.dim }) -- (그 전 이 줄의 오른쪽: 한꺼번에 받는 「받기」 단추)

	function view.refresh()
		local v = ctx.attend()
		local me = ctx.me and ctx.me()
		local level = if me then me.level else 1
		if not v then
			head:set("")
			for _, c in cells do
				c.ready = false
			end
			return
		end
		head:set(Format.fill(W.head, { month = v.month, n = v.n, days = v.days }))
		local set = AttendWindow.taken(v)
		local readyN = 0
		for k, c in cells do
			local taken = set[k] == true
			local ready = not taken and k <= v.n
			c.ready = ready
			readyN += if ready then 1 else 0
			c.slot:setOn(ready or sel == k)
			c.day:set(if ready then W.take else tostring(k))
			c.day:color(if ready then C.accent else C.dim)
			if c.star then
				c.star.Visible = not ready
			end
			c.taken:show(taken)
			c.pic.Visible = not taken
			c.num:show(not taken)
			if not taken then
				local icon, num = AttendWindow.cell(D.rewards[k], level)
				Ui.setPic(c.pic, icon)
				c.num:set(num)
			end
		end
		local text, show, hot = AttendWindow.label(v, sel)
		label:set(text)
		label:color(if hot then C.accent else C.dim)
		local lw = Ui.measure(text)
		gift.label:SetMaxWidth(math.max(10, w - lw - 8), 1) -- 한 줄로(둘째 인자를 빼면 줄 수가 풀려 아래 줄로 넘쳤다 — 2026-10-18 검토)
		gift:move(lw + 8, y + 2)
		gift:set(if hot then Gift.text(AttendWindow.sum(v), W) else Gift.text(D.rewards[show] or {}, W))
		noteText:set(note or (if readyN > 0 then W.pick else W.note))
		noteText:color(noteTone or (if readyN > 0 then C.accent else C.dim))
	end
	if ctx.attendFetch then
		ctx.attendFetch() -- 열 때 서버의 지금 판을 받아 온다(받으면 다시 그린다)
	end
	view.refresh()
	return view
end

return AttendWindow
