-- 칭호의 줄 — 가방 · 창고의 「칭호」 탭(2026-12-05 사용자: "칭호를 가방에 칭호탭을 만들고 거기에 칭호를 아이템처럼 장착하는식으로 하고 계정내에서 캐릭터들 자유롭게 이동할수있게하자").
--  칭호는 그림이 없어 이름(그 칭호의 색)을 한 줄씩 놓는다(제가 정한 것). 단 칭호 = 왼쪽의 민트 줄 + 오른쪽 「장착 중」(이름과 함께 줄에 들어갈 때만) · 고른 줄 = 밝은 바탕.
--  누르면 onClick(id, false) · 같은 줄을 두 번 누르면 onClick(id, true)(가방 = 장착 · 해제, 창고 = 찾기).
--  줄은 한 번 지으면 다시 짓지 않고 글만 바꾼다(2026-11-24 — 「나」가 올 때마다 다시 지으면 누르는 것이 사라졌다: 메모리 ui-no-rebuild-on-self).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Titles = require(ReplicatedStorage.shared.lune.sim.titles)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local TitleList = {}
TitleList.ROW = 22 -- 한 줄의 높이(점)
TitleList.GAP = 2 -- 줄 사이
TitleList.PAD = 8 -- 줄 안의 글의 옆 여백
TitleList.DOUBLE = 0.4 -- 이 안에 같은 줄을 다시 누르면 두 번 누른 것(초 — 가방의 칸과 같다)
local BAR = 3 -- 스크롤 막대(가방 창과 같다)

-- 단 칭호의 「장착 중」을 이름과 함께 줄에 놓을 수 있는가(셈만 — 시험이 본다)
function TitleList.tagFits(name: string, tag: string, w: number): boolean
	return TitleList.PAD + Ui.measure(name) + 8 + Ui.measure(tag) + TitleList.PAD <= w - BAR - 3
end

-- (줄의 틀은 칭호 탭을 처음 열 때 짓는다 — 가방 · 창고 창을 지을 때는 아무것도 만들지 않는다)
function TitleList.new(parent: Instance, x: number, y: number, w: number, h: number, onClick: (string, boolean) -> (), name: string?)
	local root: ScrollingFrame? = nil
	local empty = nil
	local rowW = w - BAR - 3 -- (스크롤 막대와 겹치지 않게)
	local K = TitleList
	local rows = {}
	local last = { id = nil :: string?, t = 0 }
	local list = { frame = nil :: ScrollingFrame?, rows = rows, count = 0 }
	local function build(): ScrollingFrame
		if root then
			return root
		end
		local r = Ui.scroll(parent, x, y, w, h, h, BAR)
		r.Name = name or "TitleList"
		root = r
		list.frame = r
		empty = Ui.text(r, "", 0, 8, rowW, { color = C.dim, align = "center" })
		return r
	end
	-- 칭호 탭일 때만 보인다
	function list.show(_, on: boolean)
		if on then
			build().Visible = true
		elseif root then
			root.Visible = false
		end
	end

	local function rowAt(i: number)
		if rows[i] then
			return rows[i]
		end
		local textY = math.floor((K.ROW - Ui.M.small) / 2)
		local g = Ui.group(build(), 0, (i - 1) * (K.ROW + K.GAP), rowW, K.ROW, "Title" .. i)
		local back = Ui.box(g, 0, 0, rowW, K.ROW, C.panel2)
		back.Name = "Back"
		local edge = Ui.box(g, 0, 0, 2, K.ROW, C.accent)
		edge.Name = "Worn"
		edge.Visible = false
		local label = Ui.text(g, "", K.PAD, textY, rowW - K.PAD * 2)
		local tag = Ui.text(g, "", K.PAD, textY, rowW - K.PAD * 2, { align = "right", color = C.accent })
		local hit = Ui.hit(g)
		local r = { frame = g, back = back, edge = edge, label = label, tag = tag, hit = hit, id = nil :: string? }
		hit.Activated:Connect(function()
			local id = r.id
			if not id then
				return
			end
			local now = os.clock()
			local twice = last.id == id and now - last.t < K.DOUBLE
			last = { id = if twice then nil else id, t = now }
			onClick(id, twice)
		end)
		rows[i] = r
		return r
	end

	-- ids = 놓을 칭호(높은 차례) · worn = 단 칭호(가방만) · picked = 고른 칭호 · emptyText = 없을 때의 글
	function list.set(_, ids: { string }, worn: string?, picked: string?, emptyText: string)
		local frame = build()
		local n = 0
		for _, id in ids do
			local t = Titles.def(id)
			if t then
				n += 1
				local r = rowAt(n)
				r.id = id
				r.frame.Visible = true
				r.label:set(t.name)
				r.label:color(Titles.tint(t, C))
				local on = worn ~= nil and worn == id
				r.edge.Visible = on
				local tagText = Titles.WORDS.worn
				r.tag:set(if on and TitleList.tagFits(t.name, tagText, w) then tagText else "")
				r.back.BackgroundColor3 = if picked ~= nil and picked == id then C.panelHot else C.panel2
			end
		end
		for i = n + 1, #rows do
			rows[i].id = nil
			rows[i].frame.Visible = false
		end
		empty:set(if n == 0 then emptyText else "")
		local inner = math.max(h, n * (K.ROW + K.GAP))
		frame.CanvasSize = UDim2.fromOffset(0, inner)
		-- (2026-12-05 사용자 "가방 칭호탭 스크롤이 안되는데?": 틀은 속 = 칸의 높이로 지어 ScrollingEnabled가 꺼진 채였고 여기서 켜지 않았다 — 속이 길면 켠다)
		frame.ScrollingEnabled = inner > h
		frame.ScrollBarThickness = if inner > h then BAR else 0
		list.count = n
	end
	return list
end

return TitleList
