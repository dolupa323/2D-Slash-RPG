-- 각성기의 이름(2026-11-14 — 공방 js/lune/kits/origin.js의 NAME · 게임 shared/lune/kits/origin.luau의 open이 g.banner로 부른다):
--  각성기를 쓰면 화면 위 가운데(맵 이름 칸 바로 아래)에 「각성」(작은 글)과 스킬 이름(본문 글 · 직업 색)이 잠깐 떴다가 흐려진다 — 메이플 오리진 스킬의 이름이 뜨는 것처럼.
--  내 각성기만(다른 사람의 것은 띄우지 않는다 — 화면이 어지럽지 않게 · 제가 정한 것). 시간 = 공방 NAME(from 0.3 · to 1.9초)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Layout = require(lune.ui.layout)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)

local C = Ui.COLOR
local L = Layout.MAPNAME
local W, FROM, TO = 260, 0.3, 1.9 -- 칸의 폭(UI 점) · 뜨는 때 · 사라지는 때(초 — 쓰기 시작부터)

local OriginBanner = {}
OriginBanner.WORD = "각성"
local box: Frame? = nil
local sub, name
local t = -1
local lastA: number? = nil

function OriginBanner.init(root: Frame)
	box = Stage.place(root, "OriginBanner", "tc", math.floor((Stage.REF_W - W) / 2), L.y + L.h + 6, W, L.h)
	sub = Ui.text(box, "", 0, 0, W, { align = "center", outline = true, color = C.gold })
	name = Ui.text(box, "", 0, L.nameY, W, { font = "body", align = "center", outline = true, color = C.text })
	box.Visible = false
end

-- 각성기의 이름을 띄운다(color = 직업 색)
function OriginBanner.show(text: string, color: Color3?)
	if not box then
		return
	end
	sub:set(OriginBanner.WORD)
	name:set(text)
	if color then
		name:color(color)
	end
	t = 0
	lastA = nil
	box.Visible = false
end

local function fade(a: number)
	if not box then
		return
	end
	local q = math.floor(a * 64 + 0.5) / 64
	if lastA == q then
		return
	end
	lastA = q
	box.Visible = q > 0
	for _, d in box:GetDescendants() do
		if d:IsA("ImageLabel") then
			local base = d:GetAttribute("baseT")
			if base == nil then
				base = d.ImageTransparency
				d:SetAttribute("baseT", base)
			end
			d.ImageTransparency = base + (1 - base) * (1 - a)
		end
	end
end

-- 지금 보이는 정도(0 ~ 1)
function OriginBanner.alpha(): number
	if t < FROM or t > TO then
		return 0
	end
	return math.min(1, (t - FROM) / 0.15, (TO - t) / 0.3)
end

function OriginBanner.step(dt: number)
	if t < 0 then
		return
	end
	t += dt
	if t > TO then
		t = -1
		fade(0)
		return
	end
	fade(OriginBanner.alpha())
end

return OriginBanner
