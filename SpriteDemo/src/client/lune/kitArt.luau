-- 설날 놀이의 그림 조각(한 판 folk_kit.png의 칸들 — 2026-12-30 S916 · 공방 design/seolkit.js ← assetpack/lune/dev/s916/pack.py).
--  사용자: "설날이벤트는 미니게임들 다 개선해야한다 / 판정이랑 보이는거 직관적이여야하고, 현재 퀄리티 너무 낮다 … 윷놀이는 에셋 다 입혀서 재밋게 보이게"
--  민속놀이(folkView.luau) · 「놀이」 탭(ui/folkTab.luau) · 윷놀이 창(ui/yutWindow.luau)이 같이 쓴다. 자리는 틀의 점 — (x, y) = 그림의 가운데(at = "c") · 아래 가운데("b") · 왼쪽 위("tl")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local ASSETS = require(lune.data["assets.generated"])
local KIT = require(lune.data["seol.generated"]).kit

local KitArt = {}
KitArt.KIT = KIT

function KitArt.size(part: string): (number, number)
	local p = KIT.parts[part]
	return if p then p[3] else 0, if p then p[4] else 0
end

-- 그림 조각 하나. part = 칸의 이름(뒤에 set으로 바꾼다)
function KitArt.new(parent: Instance, part: string?, z: number?)
	local label = Instance.new("ImageLabel")
	label.Name = "Kit"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ScaleType = Enum.ScaleType.Stretch
	label.Image = ASSETS[KIT.img] or ""
	label.ZIndex = z or 1
	label.Parent = parent
	local self = { label = label, part = nil :: string?, flip = nil :: boolean? }
	-- 칸 · 자리 · 뒤집기(좌우) · 크기(배)
	function self.set(name: string, x: number, y: number, at: string?, flip: boolean?, scale: number?)
		local p = KIT.parts[name]
		if not p then
			label.Visible = false
			return
		end
		local f = flip == true
		if self.part ~= name or self.flip ~= f then
			self.part, self.flip = name, f
			label.Name = name
			label.ImageRectOffset = Vector2.new(if f then p[1] + p[3] else p[1], p[2])
			label.ImageRectSize = Vector2.new(if f then -p[3] else p[3], p[4])
		end
		local s = scale or 1
		local w, h = p[3] * s, p[4] * s
		label.Size = UDim2.fromOffset(w, h)
		if at == "tl" then
			label.Position = UDim2.fromOffset(math.floor(x + 0.5), math.floor(y + 0.5))
		else
			label.Position = UDim2.fromOffset(math.floor(x - w / 2 + 0.5), math.floor((if at == "b" then y - h else y - h / 2) + 0.5))
		end
		label.Visible = true
	end
	function self.hide()
		label.Visible = false
	end
	function self.color(c: Color3)
		label.ImageColor3 = c
	end
	function self.fade(t: number)
		label.ImageTransparency = t
	end
	function self.destroy()
		label:Destroy()
	end
	if part then
		self.set(part, 0, 0, "tl")
	end
	return self
end

-- 장면 그림 한 장(배경 · 윷판): 있는 그림 전부 또는 그 안의 네모(rx, ry, rw, rh)
function KitArt.image(parent: Instance, name: string, img: string, x: number, y: number, w: number, h: number, z: number?, rect: { number }?): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.ScaleType = Enum.ScaleType.Stretch
	label.Image = ASSETS[img] or ""
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
	label.ZIndex = z or 1
	if rect then
		label.ImageRectOffset = Vector2.new(rect[1], rect[2])
		label.ImageRectSize = Vector2.new(rect[3], rect[4])
	end
	label.Parent = parent
	return label
end

return KitArt
