-- 길드 마크를 그린다(2026-12-30 S908) — 이름표의 길드 이름 왼쪽 · 길드 창 · 추천 길드 · 길드 랭킹 · 캐릭터 정보 · 「길드 마크」 창이 모두 이것을 쓴다.
--  마크 = 회색 톤의 칸 두세 장을 겹쳐 색을 곱한 것(바탕 · 둘째 색의 겹 · 무늬 — 셈 = shared/lune/sim/guildMark.luau의 layout). 그림판 = guild_marks.png 한 장.
--  크기: 그림의 점 하나를 화면 픽셀의 정수로 그린다(뭉개지지 않게) — 1080p에서 글 옆(dot 0.6)은 점 하나 = 1픽셀(길드 이름 글씨와 같은 높이 — 사용자 "마크 크기가 너무 큰데?").
--   폰 · 작은 창처럼 점 하나가 1픽셀보다 작아지면 부드럽게 줄인다(점을 건너뛰면 무늬가 깨진다). 창 크기가 바뀌면 다시 맞춘다.
--  틀(Frame)의 자리는 화면 틀의 정수 점 — 속은 그림의 점 단위이고 UIScale로 줄인다(UDim2의 offset은 정수라 크기를 소수로 적지 못한다)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local ASSETS = require(lune.data["assets.generated"])
local GuildMark = require(lune.sim.guildMark)
local Stage = require(script.Parent.Parent.stage)

local D = GuildMark.DATA
local MarkView = {}
MarkView.IMAGE = ASSETS[D.image] or ""
MarkView.TEXT = D.dot -- 글 옆의 크기(점 하나 = 화면 틀의 0.6점)
local COLORS = {}
for i, c in D.colors do
	COLORS[i] = Color3.fromRGB(c[1], c[2], c[3])
end
MarkView.COLORS = COLORS

-- 바라는 크기 k(점 하나 = 화면 틀의 몇 점)를 지금 화면에 맞춘 크기로 → 크기, 부드럽게 줄이는가
function MarkView.dotFor(k: number): (number, boolean)
	local us = Stage.uiScale
	local px = k * us
	if px < 0.9 then
		return k, true
	end
	return math.max(1, math.floor(px + 0.35)) / us, false
end

local all = setmetatable({}, { __mode = "k" }) -- 지금 있는 마크들(창 크기가 바뀌면 다시 맞춘다)

-- 마크 하나: code = 마크의 글(nil · 틀린 글이면 숨긴다) · (x, y) = 왼쪽 위 · k = 점의 크기(없으면 글 옆의 크기)
--  돌려주는 것 { Frame, Width, Height(지금 그려진 크기 — 화면 틀의 점), set(code), move(x, y), place(왼쪽 x, 가운데 y), center(가운데 x, 가운데 y), show(on), destroy() }
--  plain = 바탕만 그린다(「길드 마크」 창의 칸)
function MarkView.new(parent: Instance, code: any, x: number, y: number, k: number?, z: number?, plain: boolean?)
	local want = k or MarkView.TEXT
	local frame = Instance.new("Frame")
	frame.Name = "Mark"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromOffset(1, 1)
	frame.Position = UDim2.fromOffset(x, y)
	frame.ZIndex = z or 5
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local pieces = {}
	local item = { Frame = frame, Width = 0, Height = 0, code = nil :: string? }
	local w, h, shown = 0, 0, true
	local anchor = { "tl", x, y }
	local function put()
		local ax, ay = anchor[2], anchor[3]
		if anchor[1] == "lc" then
			ay -= item.Height / 2
		elseif anchor[1] == "cc" then
			ax, ay = ax - item.Width / 2, ay - item.Height / 2
		end
		frame.Position = UDim2.fromOffset(math.floor(ax + 0.5), math.floor(ay + 0.5))
	end
	local function fit()
		local dot, smooth = MarkView.dotFor(want)
		scale.Scale = dot
		item.Width, item.Height = w * dot, h * dot
		for _, p in pieces do
			p.ResampleMode = if smooth then Enum.ResamplerMode.Default else Enum.ResamplerMode.Pixelated
		end
		put()
	end
	function item.set(_, value: any)
		local t = GuildMark.parse(value)
		local text = if t then GuildMark.pack(t) else nil
		if text == item.code and (text ~= nil or w == 0) then
			frame.Visible = shown and text ~= nil
			return
		end
		item.code = text
		if not t then
			w, h = 0, 0
			frame.Visible = false
			fit()
			return
		end
		local lay = GuildMark.layout(t, plain)
		w, h = lay.w, lay.h
		frame.Size = UDim2.fromOffset(w, h)
		for i, layer in lay.layers do
			local p = pieces[i]
			if not p then
				p = Instance.new("ImageLabel")
				p.Name = "Layer" .. i
				p.BackgroundTransparency = 1
				p.BorderSizePixel = 0
				p.Image = MarkView.IMAGE
				p.Size = UDim2.fromOffset(D.cell, D.cell)
				p.ImageRectSize = Vector2.new(D.cell, D.cell)
				p.ZIndex = i
				p.Parent = frame
				pieces[i] = p
			end
			local cx, cy = GuildMark.cellAt(layer.cell)
			p.ImageRectOffset = Vector2.new(cx, cy)
			p.ImageColor3 = COLORS[layer.color]
			p.Position = UDim2.fromOffset(layer.x, layer.y)
			p.Visible = true
		end
		for i = #lay.layers + 1, #pieces do
			pieces[i].Visible = false
		end
		frame.Visible = shown
		fit()
	end
	function item.move(_, nx: number, ny: number)
		anchor = { "tl", nx, ny }
		put()
	end
	function item.place(_, left: number, midY: number)
		anchor = { "lc", left, midY }
		put()
	end
	function item.center(_, midX: number, midY: number)
		anchor = { "cc", midX, midY }
		put()
	end
	function item.show(_, on: boolean)
		shown = on
		frame.Visible = on and item.code ~= nil
	end
	function item.destroy()
		all[item] = nil
		frame:Destroy()
	end
	item.fit = fit
	item.onFit = nil :: any -- (이름표: 창 크기가 바뀌어 마크의 폭이 바뀌면 글의 가운데를 다시 맞춘다)
	frame.Visible = false
	item:set(code)
	frame.Parent = parent
	all[item] = true
	return item
end
-- 글 왼쪽에 마크를 놓는다: (x, 가운데 y) → 글이 비켜야 할 폭(마크가 없으면 0)
function MarkView.at(parent: Instance, code: any, x: number, midY: number): number
	if not code then
		return 0
	end
	local m = MarkView.new(parent, code, x, midY)
	m:place(x, midY)
	return if m.code then math.ceil(m.Width) + 3 else 0
end
-- 목록의 마크 칸: 마크가 있는 줄이 하나라도 있으면 모든 줄의 이름이 같은 자리에서 시작한다(마크마다 폭이 달라 들쭉날쭉하지 않게) → 칸의 폭(하나도 없으면 0)
MarkView.SLOT = 19
function MarkView.column(rows: any): number
	for _, r in if typeof(rows) == "table" then rows else {} do
		if typeof(r) == "table" and r.mark then
			return MarkView.SLOT
		end
	end
	return 0
end
function MarkView.inColumn(parent: Instance, code: any, x: number, midY: number)
	if code then
		MarkView.new(parent, code, x, midY):center(x + (MarkView.SLOT - 3) / 2, midY)
	end
end
Stage.onResize(function()
	for item in all do
		if item.Frame.Parent then
			item.fit()
			if item.onFit then
				item.onFit()
			end
		else
			all[item] = nil
		end
	end
end)

return MarkView
