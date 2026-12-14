-- 다른 사람을 눌러 「캐릭터 정보」 창을 연다(2026-12-14 S755 — 사용자 "인게임내에서도 그 캐릭터 눌러서 그캐릭터가 끼고있는 장비창이랑 전투력 이런거 볼수있게못하나? 메이플처럼?").
--  같은 맵의 다른 사람의 몸 그림이나 발밑 이름표를 한 번 누르면(PC 왼쪽 클릭 · 폰 톡) 그 사람의 창(ui/inspectWindow.luau)이 뜬다. 나 자신은 장비 창(U)이 있어 열지 않는다.
--  메이플은 두 번 누르기다 — 이 게임은 게임 화면을 누르는 다른 일이 없어 한 번으로 했다(제가 정한 것).
--  누른 것으로 치는 것: 게임이 받지 않은 입력(창 · 단추 · 손가락 단추 위가 아님 — gameProcessed)이고, HOLD초 안에 떼고, MOVE점보다 덜 움직였다(끌기 · 길게 누르기와 가른다).
--   누른 자리에 단추 · 글 칸이 있거나 채팅 창(이름 "Chat") 안이면 넘긴다 — PC의 채팅 창은 바닥이 누름을 막지 않아 그 뒤의 사람이 눌렸다(제가 정한 것).
--  누르는 곳: 몸 그림의 네모(지금 그린 장 — sprite.luau의 box)와 이름표의 네모를 PAD점 넓혀서(손가락은 더 넓게). 겹치면 네모의 가운데가 가장 가까운 사람.
--  셈(spots · pick · isTap)은 화면 없이 돌아 시험(tools/test/tests/290_lune_inspect.luau)이 본다. init이 입력에 잇는다(boot.luau).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Stage = require(script.Parent.stage)
local Overlay = require(script.Parent.overlay)
local Ui = require(script.Parent.ui.ui)

local Tap = {}
Tap.HOLD = 0.45 -- 이 초 안에 떼야 누른 것
Tap.MOVE = 8 -- 화면 틀의 점: 이만큼 넘게 움직이면 끌기
Tap.PAD = { mouse = 2, touch = 8 } -- 네모를 이만큼 넓혀 받는다(화면 틀의 점)
Tap.BLOCK = { Chat = true } -- 이 이름의 판 안을 누른 것은 넘긴다

-- 다른 사람들의 누르는 곳(화면 틀의 점): { id, x, y, w, h }의 목록. others = othersView의 것(list[id] = 한 사람)
function Tap.spots(others): { any }
	local out = {}
	if not others or not others.list then
		return out
	end
	for id, o in others.list do
		if not o.placed then
			continue
		end
		local sp = o.sprite
		local box = sp and sp.box
		if box and box.f and sp.label.Visible then
			local s = box.s or 1
			local x0, y0 = Overlay.x(box.x), Overlay.y(box.y)
			local x1, y1 = Overlay.x(box.x + box.f[4] * s), Overlay.y(box.y + box.f[5] * s)
			table.insert(out, { id = id, x = x0, y = y0, w = x1 - x0, h = y1 - y0 })
		end
		local tag = o.tag
		if tag and tag.Frame.Visible then
			local p = tag.Frame.Position
			table.insert(out, { id = id, x = p.X.Offset, y = p.Y.Offset, w = tag.Width, h = Ui.TAG_H })
		end
	end
	return out
end

-- 그 점(화면 틀의 점)을 누른 사람의 번호 — 없으면 nil. 겹치면 네모의 가운데가 가장 가까운 사람(같으면 번호가 작은 사람)
function Tap.pick(spots, ux: number, uy: number, pad: number): any
	local best, bestD = nil, math.huge
	for _, r in spots do
		if ux >= r.x - pad and ux <= r.x + r.w + pad and uy >= r.y - pad and uy <= r.y + r.h + pad then
			local dx, dy = ux - (r.x + r.w / 2), uy - (r.y + r.h / 2)
			local d = dx * dx + dy * dy
			if d < bestD or (d == bestD and best ~= nil and r.id < best) then
				best, bestD = r.id, d
			end
		end
	end
	return best
end

-- 누른 것인가: 누른 동안(초) · 움직인 거리(화면 틀의 점)
function Tap.isTap(held: number, moved: number): boolean
	return held >= 0 and held <= Tap.HOLD and moved <= Tap.MOVE
end

-- 화면의 화소(입력의 Position) → 화면 틀의 점
function Tap.toUi(px: number, py: number): (number, number)
	local origin = Stage.ui.AbsolutePosition
	local k = math.max(Stage.uiScale or 1, 0.01)
	return (px - origin.X) / k, (py - origin.Y) / k
end

-- 그 화소에 단추 · 글 칸 · 막는 판(Tap.BLOCK)이 있는가(모르면 false — 시험의 가짜 화면)
local function covered(px: number, py: number): boolean
	local ok, hit = pcall(function()
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if not pg then
			return false
		end
		for _, g in (pg :: any):GetGuiObjectsAtPosition(px, py) do
			if g:IsA("GuiButton") or g:IsA("TextBox") then
				return true
			end
			local p: Instance? = g
			while p and p ~= Stage.ui do
				if Tap.BLOCK[p.Name] and p:IsA("GuiObject") then
					return true
				end
				p = p.Parent
			end
		end
		return false
	end)
	return ok and hit == true
end
Tap.covered = covered

-- 입력에 잇는다. o = { others = () → othersView?, open = (id) → (), blocked = () → boolean? }
function Tap.init(o)
	if Tap.on then
		return
	end
	Tap.on = true
	local down = nil -- { input, x, y, t, touch }
	local ok = pcall(function()
		UserInputService.InputBegan:Connect(function(input, gameProcessed)
			local ty = input.UserInputType
			if ty ~= Enum.UserInputType.MouseButton1 and ty ~= Enum.UserInputType.Touch then
				return
			end
			if gameProcessed or GuiService.MenuIsOpen then
				down = nil
				return
			end
			down = { input = input, x = input.Position.X, y = input.Position.Y, t = os.clock(), touch = ty == Enum.UserInputType.Touch }
		end)
		UserInputService.InputEnded:Connect(function(input)
			local d = down
			if not d then
				return
			end
			local ty = input.UserInputType
			if not (input == d.input or (not d.touch and ty == Enum.UserInputType.MouseButton1)) then
				return
			end
			down = nil
			local k = math.max(Stage.uiScale or 1, 0.01)
			local moved = math.max(math.abs(input.Position.X - d.x), math.abs(input.Position.Y - d.y)) / k
			if not Tap.isTap(os.clock() - d.t, moved) then
				return
			end
			if o.blocked and o.blocked() then
				return
			end
			if covered(input.Position.X, input.Position.Y) then
				return
			end
			local ux, uy = Tap.toUi(input.Position.X, input.Position.Y)
			local id = Tap.pick(Tap.spots(o.others()), ux, uy, if d.touch then Tap.PAD.touch else Tap.PAD.mouse)
			if id ~= nil then
				o.open(id)
			end
		end)
	end)
	if not ok then
		Tap.on = false -- (입력 신호가 없는 곳 — 시험의 가짜 화면)
	end
end

return Tap
