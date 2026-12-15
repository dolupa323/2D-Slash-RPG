-- 손가락 — 디버그 AI가 화면의 단추를 사람처럼 찾아 누른다(2026-12-14 S746).
--  사용자 2026-12-14: "기믹도하게 설계해야지 보스뿐만아니라 모든요소에서 실제 유저처럼 플레이하고 디버깅가능해야해"
--  찾기: 지금 화면에 보이는 단추(보이고 · 화면 안이고 · 다른 것에 덮이지 않은 것) 가운데 그 글이 적힌 것 — 사람이 보는 그대로.
--   글은 그림 글씨의 원래 글(modules/ui/pixelText.luau Texts — 한국어 · 영문 화면이어도 같은 글로 찾는다)
--  누르기: 시험 틀 = 진짜 마우스 누름(rig.press — 그 점의 맨 위 것이 받는다: 덮인 단추는 눌리지 않는다) ·
--   Studio = 그 단추가 누르면 하는 일(ui/ui.luau Ui.taps — Ui.button · 탭 · 닫기 ×). Studio에서 거기 없는 단추는 「누를 수 없음」으로 돌려준다
--  못 찾거나 못 누르면 까닭을 돌려준다(없음 · 흐림 · 누를 수 없음) — AI가 그것을 「이상한 것」으로 적을지 정한다
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Ui = require(script.Parent.ui.ui)
local pixelText = require(script.Parent.Parent.modules.ui.pixelText)

local Finger = {}
-- 시험 틀이 단다: { buttons = rig.buttons, press = rig.press } (진짜 마우스 누름의 길)
Finger.rig = nil :: any

local function playerGui(): Instance?
	local p = Players.LocalPlayer
	return p and p:FindFirstChildOfClass("PlayerGui")
end

-- 보이는가(자신과 위의 것이 모두 Visible · 화면 틀이 켜짐)
local function shown(g: Instance): boolean
	local p: Instance? = g
	while p do
		if p:IsA("GuiObject") then
			if not p.Visible then
				return false
			end
		elseif p:IsA("LayerCollector") then
			return (p :: any).Enabled
		end
		p = p.Parent
	end
	return false
end

-- 화면에 그려지는 사각형(위의 것이 ClipsDescendants면 그 안으로 자른다)
local function rect(g: GuiObject): (number, number, number, number)
	local x0, y0 = g.AbsolutePosition.X, g.AbsolutePosition.Y
	local x1, y1 = x0 + g.AbsoluteSize.X, y0 + g.AbsoluteSize.Y
	local p = g.Parent
	while p and p:IsA("GuiObject") do
		if p.ClipsDescendants then
			x0, y0 = math.max(x0, p.AbsolutePosition.X), math.max(y0, p.AbsolutePosition.Y)
			x1, y1 = math.min(x1, p.AbsolutePosition.X + p.AbsoluteSize.X), math.min(y1, p.AbsolutePosition.Y + p.AbsoluteSize.Y)
		end
		p = p.Parent
	end
	return x0, y0, x1, y1
end

-- 그 점의 맨 위에서 입력을 받는 것이 그 단추인가(모르면 true — Studio의 GetGuiObjectsAtPosition)
local function onTop(pg: Instance, g: GuiObject, x: number, y: number): boolean
	local ok, list = pcall(function()
		local inset = GuiService:GetGuiInset()
		local a = (pg :: any):GetGuiObjectsAtPosition(x, y)
		local found = false
		for _, o in a do
			if o == g then
				found = true
			end
		end
		if not found then
			a = (pg :: any):GetGuiObjectsAtPosition(x, y + inset.Y)
		end
		return a
	end)
	if not ok or not list then
		return true
	end
	for _, o in list do
		if o == g then
			return true
		end
		if o:IsA("GuiButton") or o:IsA("TextBox") then
			return false
		end
	end
	return true
end

-- 단추의 글: 단추를 품은 틀(Ui.button의 바깥 틀 · 탭) 안의 그림 글씨 · 닫기 ×는 「닫기」
local function textOf(t: Instance, texts): string
	local holder = t.Parent
	if not holder then
		return ""
	end
	if holder.Name == "Close" then
		return "닫기"
	end
	local parts = {}
	for _, c in holder:GetChildren() do
		local s = texts[c]
		if s and s ~= "" then
			table.insert(parts, s)
		end
	end
	if #parts == 0 then
		for _, c in t:GetChildren() do
			local s = texts[c]
			if s and s ~= "" then
				table.insert(parts, s)
			end
		end
	end
	return table.concat(parts, " ")
end
Finger.textOf = textOf

-- 지금 누를 수 있는 단추들 { t, x, y, text }
function Finger.buttons()
	local texts = pixelText.Texts()
	local list = {}
	if Finger.rig then
		for _, e in Finger.rig.buttons() do
			table.insert(list, { t = e.t, x = e.x, y = e.y })
		end
	else
		local pg = playerGui()
		if not pg then
			return list
		end
		local cam = workspace.CurrentCamera
		local vw, vh = if cam then cam.ViewportSize.X else 1920, if cam then cam.ViewportSize.Y else 1080
		for _, d in pg:GetDescendants() do
			if d:IsA("GuiButton") and Ui.taps[d] and shown(d) then
				local x0, y0, x1, y1 = rect(d)
				if x1 - x0 >= 1 and y1 - y0 >= 1 then
					local cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
					if cx >= 0 and cy >= 0 and cx < vw and cy < vh and onTop(pg, d, cx, cy) then
						table.insert(list, { t = d, x = cx, y = cy })
					end
				end
			end
		end
	end
	for _, e in list do
		e.text = textOf(e.t, texts)
	end
	return list
end

-- 그 글이 적힌 단추(같은 글이 여럿이면 under 안의 것 · 그래도 여럿이면 위의 것부터). plain = 글이 그것과 같아야(아니면 그 글을 품은 것).
--  text = nil이면 글은 보지 않는다 · name = 단추의 이름(스킬 창의 「Pick」 · 탭과 퀵슬롯 칸의 「Hit」) · parent = 단추를 품은 틀의 이름(「Skill3」 · 「Tier2」 · 「Slot5」) ·
--  notParent = 그 틀의 것은 빼고(가방의 「분해」 여러 개 고르기 단추 = 「Bulk」) · attr = { 속성, 값 } 틀의 속성(가방의 칸 = bagSlot) · win = 그 창 안의 것만 —
--  글이 없는 단추(스킬 창의 칸 · 퀵슬롯 칸: 그림만 있다)를 사람이 자리로 찾듯이
function Finger.find(text: string?, opts: any?)
	opts = opts or {}
	local best = nil
	for _, e in Finger.buttons() do
		local hit = text == nil or (if opts.plain == false then string.find(e.text, text, 1, true) ~= nil else e.text == text)
		hit = hit and (opts.name == nil or e.t.Name == opts.name) and (opts.parent == nil or (e.t.Parent ~= nil and e.t.Parent.Name == opts.parent))
		hit = hit and (opts.attr == nil or (e.t.Parent ~= nil and e.t.Parent:GetAttribute(opts.attr[1]) == opts.attr[2]))
		hit = hit and (opts.notParent == nil or e.t.Parent == nil or e.t.Parent.Name ~= opts.notParent)
		if hit and opts.win then
			-- 그 창 안의 것만(창의 틀 = 「Window_<창>」 — ui/windows.luau)
			local p = e.t.Parent
			while p and p.Name ~= "Window_" .. opts.win do
				p = p.Parent
			end
			hit = p ~= nil
		end
		if hit and (opts.under == nil or e.t:IsDescendantOf(opts.under)) then
			if best == nil or e.y < best.y or (e.y == best.y and e.x < best.x) then
				best = e
			end
		end
	end
	return best
end

-- 스크롤 틀 안에 가려진 것을 보이게 굴린다(사람의 마우스 휠처럼): pred(틀) = 찾는 그것인가. 굴렸으면 true
function Finger.reveal(pred: (Instance) -> boolean): boolean
	local pg = playerGui()
	if not pg then
		return false
	end
	for _, d in pg:GetDescendants() do
		if d:IsA("GuiObject") and pred(d) then
			local p = d.Parent
			while p and not p:IsA("ScrollingFrame") do
				p = p.Parent
			end
			if p then
				local sf = p :: ScrollingFrame
				-- 화면의 점(배율이 곱해진 것)을 스크롤 틀의 점(CanvasPosition — 배율 전)으로 나눠 바꾸고, 끝을 넘지 않게(2026-12-16 S789:
				--  전에는 배율을 곱한 채 넣어 가방의 다섯째 줄을 지나쳐 내렸다 — 디버그 AI가 25째 칸을 찾지 못함)
				local k = if sf.Size.Y.Offset > 0 then sf.AbsoluteSize.Y / sf.Size.Y.Offset else 1
				k = if k > 0 then k else 1
				local top = (d.AbsolutePosition.Y - sf.AbsolutePosition.Y) / k + sf.CanvasPosition.Y
				local most = math.max(0, sf.CanvasSize.Y.Offset - sf.Size.Y.Offset)
				sf.CanvasPosition = Vector2.new(sf.CanvasPosition.X, math.clamp(top - 4, 0, most))
				return true
			end
			return false
		end
	end
	return false
end

-- 누른다. 돌려주는 것: 눌렀나, 못 눌렀으면 까닭
function Finger.tap(e): (boolean, string?)
	if not e then
		return false, "없음"
	end
	if e.t:GetAttribute("off") then
		return false, "흐린 단추"
	end
	if Finger.rig then
		Finger.rig.press(e.x, e.y, { hold = 0 }) -- (장을 흘리지 않는다 — AI의 한 장 안에서 누른다)
		return true
	end
	local fn = Ui.taps[e.t]
	if not fn then
		return false, "누를 수 없음(Studio)"
	end
	task.spawn(fn)
	return true
end

-- 그 글의 단추를 찾아 누른다: 눌렀나, 까닭
function Finger.press(text: string?, opts: any?): (boolean, string?)
	local e = Finger.find(text, opts)
	if not e then
		return false, "없음"
	end
	return Finger.tap(e)
end

return Finger
