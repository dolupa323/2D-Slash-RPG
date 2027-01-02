-- 화면 틀의 부품 — 판 · 칸 · 단추 · 키 딱지 · 띠 · 글 · 그림. 화면의 고운 격자(client/lune/stage.luau의 ui 층 — 1080p에서 960x540)에 놓는다.
--  방식은 산나비 계열 도트 게임(사용자 2026-10-07: "제가말하는건 산나비같은 도트게임을말하는거에요" → 실제 크기 시안을 보고 "훌룡합니다"):
--   판은 무채색에 강조색 하나(민트), 고른 것의 표시는 민트 테두리 한 가지. 늘 보이는 글은 판 없이 어두운 테두리를 두른 글씨로 게임 화면 위에 바로 적는다.
--   글씨는 둘뿐: 작은 글씨(small = 갈무리9 — 화면에서 20픽셀)와 본문 글씨(body = 갈무리11 — 24픽셀, 이름 · 말 · 제목).
--   그림은 둘: 화면의 것(창을 여는 단추 · 기술 칸 · 버프)은 24x24(pic), 게임 세계의 것(장비 — 땅에 떨어진 것과 같은 그림)은 게임의 굵은 도트 그대로(worldIcon).
--  부품 그림 한 장(ui_kit.png)과 그 자리 · 색 · 치수는 shared/lune/data/kit.generated.luau — 공방의 tools/build_lune_ui.mjs가 짓는다(시안 tools/preview_lune_ui_hd.mjs와 같은 그리기).
--  글은 칸을 넘지 않게 폭(width)을 꼭 준다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local KIT = require(lune.data["kit.generated"])
local ASSETS = require(lune.data["assets.generated"])
local Layout = require(lune.ui.layout) -- 창과 칸의 치수(자동 검사가 같은 값을 본다)
local pixelText = require(script.Parent.Parent.Parent.modules.ui.pixelText)
local Stage = require(script.Parent.Parent.stage)
local UiSound = require(script.Parent.Parent.uiSound) -- 단추의 소리(2026-12-28 S879)

local Ui = {}
Ui.IMAGE = ASSETS[KIT.image] or ""
Ui.M = KIT.ui.metric
local M = Ui.M
local PARTS = KIT.parts

-- 글자판을 글씨 모듈에 알린다: 작은 글씨 · 테두리를 두른 작은 글씨와 본문 글씨(본문 글씨의 맨 글자판은 글씨 모듈이 이미 갖고 있다)
for _, key in { "small", "small_o", "body_o" } do
	local meta = KIT.font[key]
	local pages = {}
	for i, file in meta.files do
		pages[i] = ASSETS[file] or ""
	end
	pixelText.Register(key, meta, pages)
end
-- 덧붙인 글자판(2026-12-06 S663 — 스페인어 á é ñ ¿ … · S664 일본어 가나 · 한자): 글씨마다 한 장 이상(공방 js/font.js buildMoreAtlas)
for key, meta in KIT.font.more or {} do
	local images = {}
	for i, file in meta.files or { meta.file } do
		images[i] = ASSETS[file] or ""
	end
	pixelText.RegisterMore(key, meta, images)
end
-- 번체 중국어의 글자판(2026-12-30 S918 — 공방 js/font.js buildMoreAtlas의 hant)
if KIT.font.hant then
	local sets = {}
	for key, meta in KIT.font.hant.sets do
		local images = {}
		for i, file in meta.files do
			images[i] = ASSETS[file] or ""
		end
		sets[key] = { meta = meta, images = images }
	end
	pixelText.RegisterHant(KIT.font.hant.chars, sets)
end
-- 태국어의 위아래 부호를 놓는 규칙(S663 — 태국 글자도 덧붙인 글자판에 있다)
pixelText.SetMarks(KIT.font.thai)

Ui.COLOR = {}
for name, c in KIT.ui.colors do
	Ui.COLOR[name] = Color3.fromRGB(c[1], c[2], c[3])
end
local C = Ui.COLOR
Ui.PANEL_ALPHA = 1 - M.panelAlpha / 255 -- 판은 조금 비친다(그림에 이미 들어 있다 — 빈 틀로 같은 판을 만들 때 쓴다)
Ui.TIER = { [0] = C.tier0, C.tier1, C.tier2, C.tier3, C.tier4 } -- 등급의 이름 색(낡은 · 허름한 · 보통 · 좋은 · 빼어난)

-- 글씨의 이름: font = "small" | "body", outline = 테두리를 두른 것
local function fontOf(font: string?, outline: boolean?): string
	local base = font or "small"
	return if outline then base .. "_o" else base
end

function Ui.measure(text: string, font: string?): number
	return (pixelText.Measure(text, font or "small"))
end

-- ---------- 빈 틀 · 색 상자 ----------
function Ui.box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?, alpha: number?): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color or C.panel
	f.BackgroundTransparency = alpha or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- 스크롤하는 칸: 속(contentH)이 칸(h)보다 길면 세로로 스크롤한다(마우스 휠 · 손가락으로 끌기). 오른쪽 끝에 가는 민트 막대(barW점)가 지금 자리를 보여 준다.
--  속이 칸보다 짧으면 막대도 스크롤도 없다(그냥 틀). 안에 놓는 것의 좌표는 속의 위에서부터
Ui.SCROLL_IMAGE = "rbxasset://textures/ui/Scroll/scroll-middle.png"
function Ui.scroll(parent: Instance, x: number, y: number, w: number, h: number, contentH: number, barW: number?): ScrollingFrame
	local f = Instance.new("ScrollingFrame")
	local long = contentH > h
	f.Name = "Scroll"
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.CanvasSize = UDim2.fromOffset(0, math.max(h, contentH))
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ScrollingDirection = Enum.ScrollingDirection.Y
	f.ScrollingEnabled = long
	f.ScrollBarThickness = if long then barW or 3 else 0
	f.ScrollBarImageColor3 = C.accent
	f.ScrollBarImageTransparency = 0.15
	f.TopImage, f.MidImage, f.BottomImage = Ui.SCROLL_IMAGE, Ui.SCROLL_IMAGE, Ui.SCROLL_IMAGE -- 모서리가 둥글지 않은 곧은 막대
	f.VerticalScrollBarInset = Enum.ScrollBarInset.None
	f.ElasticBehavior = Enum.ElasticBehavior.Never
	f.Parent = parent
	return f
end

-- 굴린 자리(CanvasPosition)는 화면의 화소다 — 창의 배율(UIScale)을 타지 않는다(2026-12-31 S922 Studio에서 다시 쟀다: 배율 2에서 50을 넣으면 화면에서 50화소 움직이고, 끝 = 화소로 센 속 − 보이는 높이).
--  Ui.scrollK = 창의 점 하나가 몇 화소인가 · Ui.scrollTo = 창의 점 y가 맨 위에 오게(끝을 넘지 않게) · Ui.scrollKeep = 보던 자리(화소)로 되돌린다
function Ui.scrollK(f: ScrollingFrame): number
	local ok, k = pcall(function()
		return f.AbsoluteSize.Y / f.Size.Y.Offset
	end)
	return if ok and typeof(k) == "number" and k > 0 and k == k and k < math.huge then k else 1
end
local function scrollMost(f: ScrollingFrame, k: number): number
	return math.max(0, (f.CanvasSize.Y.Offset - f.Size.Y.Offset) * k)
end
function Ui.scrollTo(f: ScrollingFrame, y: number)
	local k = Ui.scrollK(f)
	f.CanvasPosition = Vector2.new(0, math.clamp(math.floor(y * k + 0.5), 0, scrollMost(f, k)))
end
function Ui.scrollKeep(f: ScrollingFrame, px: number)
	f.CanvasPosition = Vector2.new(0, math.clamp(px, 0, scrollMost(f, Ui.scrollK(f))))
end

-- 속의 높이가 나중에 바뀌는 목록: 속 · 굴리기 · 막대를 한 번에 맞춘다(2026-12-28 S881 — 디스코드 제보 「계승창 버그」: "보스장비가 5개까지만 표시되고 그 뒤에건 안보여요").
--  Ui.scroll은 지을 때의 속이 보이는 높이와 같으면 굴리기를 꺼 둔다 → 뒤에 CanvasSize만 늘리면 굴릴 수 없다(가방 칭호 탭 12-05 · 계승 · 대장간의 강화 목록이 모두 이 고장). 시험 341이 모든 창을 본다
function Ui.setCanvas(f: ScrollingFrame, contentH: number, barW: number?)
	local h = f.Size.Y.Offset
	local long = contentH > h
	f.CanvasSize = UDim2.fromOffset(0, math.max(h, contentH))
	f.ScrollingEnabled = long
	f.ScrollBarThickness = if long then barW or 3 else 0
end

-- 속을 다시 짓는 창에서 굴려 둔 자리를 지킨다(2026-12-29 S884 — 사용자: "공지에 버그있다는데 스크롤 내리면 좀있다 위로올라감").
--  까닭: 서버의 대답이 올 때마다 속을 통째로 다시 짓는 창(길드 · 친구 …)은 굴린 자리를 잊어 목록이 맨 위로 돌아갔다.
--  build()가 다시 짓는 동안 root 안의 굴리는 틀마다 자리를 적어 두었다가 같은 길(이름)의 새 틀에 되돌린다. sig = 보고 있는 것(탭 …) — 달라졌으면 맨 위에서 시작한다
local heldSig = setmetatable({}, { __mode = "k" }) -- [root] = 지난번의 sig
function Ui.holdScroll(root: Instance, sig: any, build: () -> ())
	local function each(found: (string, ScrollingFrame) -> ())
		local function walk(t: Instance, path: string)
			local count = {}
			for _, c in t:GetChildren() do
				if c:IsA("GuiObject") then
					count[c.Name] = (count[c.Name] or 0) + 1
					local p = path .. "/" .. c.Name .. "#" .. count[c.Name]
					if c:IsA("ScrollingFrame") then
						found(p, c :: ScrollingFrame)
					else
						walk(c, p)
					end
				end
			end
		end
		walk(root, "")
	end
	local was, any = {}, false
	each(function(p, f)
		local at = f.CanvasPosition
		if at.X > 0 or at.Y > 0 then
			was[p], any = { f, at }, true
		end
	end)
	local same = heldSig[root] == sig
	heldSig[root] = sig
	build()
	if any and same then
		each(function(p, f)
			local old = was[p]
			if old and old[1] ~= f then
				f.CanvasPosition = old[2]
			end
		end)
	end
end

function Ui.group(parent: Instance, x: number, y: number, w: number, h: number, name: string?): Frame
	local f = Ui.box(parent, x, y, w, h, C.panel, 1)
	if name then
		f.Name = name
	end
	return f
end

-- ---------- 그림 ----------
local function image(parent: Instance, name: string, x: number, y: number, w: number, h: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Image = Ui.IMAGE
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
	label.Parent = parent
	return label
end

-- 그림의 속을 다른 부품으로 바꾼다(단추에 마우스를 올렸을 때 · 칸을 골랐을 때)
function Ui.swap(label: ImageLabel, name: string)
	local p = PARTS[name]
	assert(p, "없는 부품 " .. tostring(name))
	label.ImageRectOffset = Vector2.new(p.x, p.y)
	label.ImageRectSize = Vector2.new(p.w, p.h)
	if p.m then
		label.ScaleType = Enum.ScaleType.Slice
		label.SliceCenter = Rect.new(p.m, p.m, p.w - p.m, p.h - (p.mb or p.m))
	end
end

-- 부품 하나. w · h를 주면 그 크기로 늘인다(가장자리는 그대로 두고 가운데만 — 아홉 조각)
function Ui.part(parent: Instance, name: string, x: number, y: number, w: number?, h: number?): ImageLabel
	local p = PARTS[name]
	assert(p, "없는 부품 " .. tostring(name))
	local label = image(parent, name, x, y, w or p.w, h or p.h)
	Ui.swap(label, name)
	return label
end

-- 화면의 그림(24x24): 창을 여는 단추 · 기술 칸 · 버프. 이름은 공방의 아이콘 이름 — 없는 이름이면 빈 그림
function Ui.setPic(label: ImageLabel, name: string?)
	local sheet = PARTS.pics
	local at = name and sheet.icons[name]
	label.Visible = at ~= nil
	if at then
		label.ImageRectOffset = Vector2.new(sheet.x + at[1], sheet.y + at[2])
		label.ImageRectSize = Vector2.new(sheet.size, sheet.size)
	end
end

function Ui.hasPic(name: string): boolean
	return PARTS.pics.icons[name] ~= nil
end

function Ui.pic(parent: Instance, name: string?, x: number, y: number): ImageLabel
	local label = image(parent, "Pic", x, y, PARTS.pics.size, PARTS.pics.size)
	Ui.setPic(label, name)
	return label
end

-- 게임 세계의 그림(18x18 — 장비 · 돈 · 달가루)을 게임과 같은 굵은 도트로, 칸(x, y, 한 변 s)의 한가운데에 놓는다.
--  화면 틀의 배율이 바뀌면(창 크기가 달라지면) 크기를 다시 맞춘다
local worldIcons = setmetatable({}, { __mode = "k" }) -- [그림] = { x, y, s }
local function fitWorldIcon(label: ImageLabel, at)
	local side = (at.dots or PARTS.icons.size) * Stage.ratio -- (dots = 그 그림을 몇 도트로 그리는가 — 가운데 큰 룬 칸은 24 · 2026-12-21 S815)
	label.Size = UDim2.fromOffset(side, side)
	label.Position = UDim2.fromOffset(at.x + math.floor((at.s - side) / 2), at.y + math.floor((at.s - side) / 2))
end
-- 24점 그림을 아이템 칸에 그대로 쓰는 장비(2026-12-15 S764 — 사용자 "24점으로 아이템창에 넣으면되잖아 그냥 비율맞춰서 넣으면되는건데"):
--  흑빙 · 흑풍 · 홍엽 장비 27개. 그림의 자리(크기)는 다른 장비와 같고, 속만 24점 그림(화면 틀의 그림 판 — 25색으로 몰지 않은 색)
--  (2026-12-16 S792 룬 gem1 ~ gem10도 — 레벨마다 보석의 색이 달라 25색으로 몰면 레벨이 섞인다)
--  (2026-12-17 S794 이름 붙은 보스 장신구 16개 u_acc_* — 사용자 "다 다른 아이템인데" · 부위의 공용 그림 acc_* 대신 제 그림)
local PIC_ITEMS = { "u_frostcoin_", "u_windcoin_", "u_leafcoin_", "gem", "u_acc_" }
local function itemPic(name: string): { number }?
	for _, head in PIC_ITEMS do
		if string.sub(name, 1, #head) == head then
			return PARTS.pics.icons[name]
		end
	end
	return nil
end
function Ui.setWorldIcon(label: ImageLabel, name: string?)
	local big = name and itemPic(name)
	if big then
		label.Visible = true
		label.ImageRectOffset = Vector2.new(PARTS.pics.x + big[1], PARTS.pics.y + big[2])
		label.ImageRectSize = Vector2.new(PARTS.pics.size, PARTS.pics.size)
		return
	end
	local sheet = PARTS.icons
	local at = name and sheet.icons[name]
	label.Visible = at ~= nil
	if at then
		label.ImageRectOffset = Vector2.new(sheet.x + at[1], sheet.y + at[2])
		label.ImageRectSize = Vector2.new(sheet.size, sheet.size)
	end
end
function Ui.worldIcon(parent: Instance, name: string?, x: number, y: number, s: number, dots: number?): ImageLabel
	local label = image(parent, "Icon", x, y, 1, 1)
	local at = { x = x, y = y, s = s, dots = dots }
	worldIcons[label] = at
	fitWorldIcon(label, at)
	Ui.setWorldIcon(label, name)
	return label
end
-- 글 옆에 붙이는 작은 그림(돈 · 달가루): 같은 그림을 화면 틀의 격자에 그대로(18x18점)
function Ui.smallIcon(parent: Instance, name: string, x: number, y: number): ImageLabel
	local label = image(parent, "Icon", x, y, PARTS.icons.size, PARTS.icons.size)
	Ui.setWorldIcon(label, name)
	return label
end
Stage.onResize(function()
	for label, at in worldIcons do
		if label.Parent then
			fitWorldIcon(label, at)
		end
	end
end)

-- ---------- 판 ----------
-- 어두운 판(창 · 알림 · 채팅을 쓸 때의 바탕). 돌려주는 것은 그 자리의 빈 틀 — 그 안에 내용을 놓는다
function Ui.panel(parent: Instance, x: number, y: number, w: number, h: number): Frame
	local outer = Ui.group(parent, x, y, w, h, "Panel")
	Ui.part(outer, "uPanel", 0, 0, w, h).Name = "Back"
	return outer
end

-- ---------- 글 ----------
-- 글. width = 이 글이 쓸 수 있는 폭(넘으면 줄을 바꾸고, lines를 넘으면 …로 줄인다). opts.align = "left" | "center" | "right"(그 폭 안에서)
--  opts.font = "small"(기본) · "body" / opts.outline = 어두운 테두리(판 없이 게임 화면 위에 적는 글) / opts.color / opts.lines / opts.line(줄 간격) / opts.z
--  opts.raw = 글을 영문으로 바꾸지 않는다(사람이 친 채팅 글 — 2026-11-06)
function Ui.text(parent: Instance, text: string, x: number, y: number, width: number, opts)
	opts = opts or {}
	local label = pixelText.new(parent, {
		Text = text,
		Font = fontOf(opts.font, opts.outline),
		Color = opts.color or C.text,
		Align = opts.align or "left",
		MaxWidth = width,
		MaxLines = opts.lines or 1,
		-- (2026-11-24 영문) 본문 글씨의 한 줄 글 · 단추의 글이 칸을 넘으면 작은 글씨로 그린다 — 영문 화면에서만(pixelText.ShrinkWhen · boot가 단다). 그래도 넘으면 전처럼 끝을 「…」로
		AltFont = if opts.font == "body" and (opts.lines or 1) == 1 then fontOf("small", opts.outline) else nil,
		Line = opts.line,
		ZIndex = opts.z,
		Raw = opts.raw,
	})
	local item = { label = label, x = x, y = y, width = width, align = opts.align or "left" }
	local function place()
		local px = item.x
		if item.align == "center" then
			px = item.x + math.floor((item.width - label.Width) / 2)
		elseif item.align == "right" then
			px = item.x + item.width - label.Width
		end
		label.Frame.Position = UDim2.fromOffset(px, item.y + (if label.Shrunk then 1 else 0)) -- (작은 글씨로 바뀐 글은 한 점 아래 — 본문 글씨 12점 · 작은 글씨 10점의 가운데를 맞춘다)
	end
	label.Placed = if item.align ~= "left" then place else nil
	function item.set(_, value: string)
		label:SetText(value)
		place()
	end
	function item.color(_, color: Color3)
		label:SetColor(color)
	end
	function item.move(_, nx: number, ny: number)
		item.x, item.y = nx, ny
		place()
	end
	function item.show(_, on: boolean)
		label.Frame.Visible = on
	end
	-- 글이 쓸 수 있는 폭을 바꾼다(같은 칸의 오른쪽에 값이 붙는 이름 — 능력치 표: 2026-12-14 S756). 같은 폭이면 다시 그리지 않는다
	function item.limit(_, w: number)
		label:SetMaxWidth(w, opts.lines or 1)
		place()
	end
	-- 지금 그려진 글의 폭 · 높이
	function item.size(_): (number, number)
		return label.Width, label.Height
	end
	function item.destroy()
		label:Destroy()
	end
	place()
	return item
end

-- 장비의 별(스타포스 — 2026-10-15): 한 줄에 15개(다섯마다 띄운다), 붙은 별은 노랑 · 아직 안 붙은 별은 흐리게. (x, y) = 왼쪽 위 · width = 폭(align "center"면 그 가운데에).
--  돌려주는 것 { set(n, max), height(max) } — 셈은 shared/lune/ui/starText.luau
function Ui.stars(parent: Instance, x: number, y: number, width: number, align: string?)
	local StarText = require(lune.ui.starText)
	local rowH = Layout.DETAIL.starRow
	local rows = {}
	for r = 1, 2 do
		rows[r] = {
			on = Ui.text(parent, "", x, y + (r - 1) * rowH, width, { color = C.gold }),
			off = Ui.text(parent, "", x, y + (r - 1) * rowH, width, { color = C.off }),
		}
	end
	local item = { rows = rows }
	function item.set(_, n: number, max: number)
		local list = StarText.rows(n, max)
		for r, row in rows do
			local t = list[r]
			local on, off = if t then t.on else "", if t then t.off else ""
			local x0 = if align == "center" then x + math.floor((width - Ui.measure(on .. off)) / 2) else x
			row.on:set(on)
			row.on:move(x0, y + (r - 1) * rowH)
			row.off:set(off)
			row.off:move(x0 + (if on == "" then 0 else Ui.measure(on)), y + (r - 1) * rowH)
		end
	end
	return item
end

-- 이름표: 판 없이 테두리를 두른 작은 글(발밑의 이름 · 문 위의 글). 글씨 모듈의 글(Frame · Width · SetText · SetColor · Destroy)처럼 쓴다
Ui.TAG_H = M.small + 3 -- 이름표 한 줄이 차지하는 높이(쌓을 때 쓴다)
--  plate = true: 플레이어(나 · 다른 사람)의 이름표 — 어두운 판에 민트의 가는 테두리를 두른다(data/ui.generated.luau의 layout.tag.plate).
--   사용자 2026-10-08: "닉네임 표시되는게 그냥 닉네임하얀글씨로 표시되는게 아니라 얇은 우리게임 민트색 테두리같은게 있으면 좋을거같네요". 주민(노랑 글) · 졸개의 이름표는 판이 없다.
--   같은 날 글자 둘레에 민트를 두르는 방식("이름 글씨만 있는데 글자 그자체 테두리에 민트 테두리")으로 바꿔 봤다가 되돌렸다 — "생각보다 별로네요 이전방식으로 롤백".
--  lead = 판 바깥 왼쪽에 따로 적는 글(플레이어의 레벨 「Lv.12」 — 2026-10-21 사용자: "이름테두리 바깥에 레벨표기입니다. 이 박스 안으로 들어오는게 아니라"). 바꾸려면 Ui.tagLead
function Ui.tag(parent: Instance, text: string, color: Color3?, maxWidth: number?, plate: boolean?, lead: string?)
	local label = pixelText.new(parent, { Text = text, Font = "small_o", Color = color or C.text, MaxWidth = maxWidth or 220, MaxLines = 1 })
	label.Frame.Name = "Tag"
	if plate then
		local P = Layout.TAG.plate
		local box = Instance.new("Frame")
		box.Name = "Plate"
		box.BackgroundColor3 = C.ink
		box.BorderSizePixel = 0
		box.ZIndex = 1 -- 글씨(틀 안에서 5부터) 아래
		box.Parent = label.Frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = C.accent
		stroke.Thickness = 1
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.LineJoinMode = Enum.LineJoinMode.Miter
		stroke.Parent = box
		-- 글이 바뀌면 판도 그 폭에 맞춘다(빈 글이면 숨긴다)
		local function fit()
			local w = label.Frame.Size.X.Offset
			box.Visible = w > 0
			box.Position = UDim2.fromOffset(-P.padX, -P.padY)
			box.Size = UDim2.fromOffset(w + P.padX * 2, M.small + P.padY * 2)
		end
		label.Frame:GetPropertyChangedSignal("Size"):Connect(fit)
		fit()
	end
	if lead ~= nil then
		Ui.tagLead(label, lead)
	end
	return label
end

-- 이름표의 판 바깥 왼쪽 글(레벨)을 적는다 · 바꾼다. 이름의 왼쪽 끝(판의 왼쪽 테두리 밖)에서 TAG_LEAD_GAP점 띄워 오른쪽을 맞춘다 — 이름이 바뀌어도 자리는 그대로(이름은 늘 0에서 시작)
Ui.TAG_LEAD_GAP = 3
function Ui.tagLead(label, text: string)
	local P = Layout.TAG.plate
	if not label.lead then
		label.lead = pixelText.new(label.Frame, { Text = text, Font = "small_o", Color = C.text, MaxWidth = 80, MaxLines = 1 })
		label.lead.Frame.Name = "Lead"
		label.lead.Placed = function() -- (언어가 바뀌면 바뀐 폭으로 — S949)
			label.lead.Frame.Position = UDim2.fromOffset(-P.padX - Ui.TAG_LEAD_GAP - (label.leadShift or 0) - label.lead.Width, 0)
		end
	else
		label.lead:SetText(text)
	end
	label.lead.Frame.Position = UDim2.fromOffset(-P.padX - Ui.TAG_LEAD_GAP - (label.leadShift or 0) - label.lead.Width, 0) -- (leadShift = 이름표 테두리의 왼쪽 그림만큼 더 밖으로 — 2026-11-10)
	label.lead.Frame.Visible = text ~= ""
end

-- 이름표 테두리(2026-11-10 — 달빛 상점의 「이름표 테두리 상자」 · 공방 design/nametag.js · 공방 시험 탭 paint.js nameTag(skin)과 같은 자리):
--  판(plate = true로 만든 이름표)의 바탕 · 테두리 색을 바꾸고, 안쪽 한 줄(inner — 두 겹 테두리) · 양 끝의 그림(UI 키트의 ntag_<이름> — 오른쪽은 뒤집는다 · 판 안으로 over점 겹친다) ·
--  위 가운데의 그림(ntag_<이름>_top) · 오른쪽 위 귀퉁이의 흰 별빛(spark)을 붙인다. id = nil이면 처음 모습(어두운 판 · 민트 테두리). 글씨는 그대로(흰 글)
local NTAGS = {}
for _, q in (require(lune.data["bm.generated"]).nametags or {}).list or {} do
	NTAGS[q.id] = q
end
Ui.NTAGS = NTAGS
local function hexColor(h: string): Color3
	return Color3.fromRGB(tonumber(string.sub(h, 2, 3), 16) or 0, tonumber(string.sub(h, 4, 5), 16) or 0, tonumber(string.sub(h, 6, 7), 16) or 0)
end
function Ui.tagSkin(label, id: string?)
	local box = label.Frame:FindFirstChild("Plate")
	if not box or label.ntag == (id or false) then
		return
	end
	label.ntag = id or false
	if label.ntagParts then
		for _, p in label.ntagParts do
			p:Destroy()
		end
	end
	label.ntagParts = {}
	local q = if id then NTAGS[id] else nil
	local stroke = box:FindFirstChildOfClass("UIStroke")
	box.BackgroundColor3 = if q then hexColor(q.fill) else C.ink
	if stroke then
		stroke.Color = if q then hexColor(q.border) else C.accent
	end
	label.leadShift = 0
	label.ntagFit = nil
	local P = Layout.TAG.plate
	if q and id then
		local parts = label.ntagParts
		local over = q.over or 2
		if q.inner then -- 안쪽 한 줄: 판의 가장자리 한 점(바깥 테두리 바로 안)
			local f = Instance.new("Frame")
			f.Name = "Inner"
			f.BackgroundTransparency = 1
			f.BorderSizePixel = 0
			f.Position = UDim2.fromOffset(1, 1)
			f.Size = UDim2.new(1, -2, 1, -2)
			f.ZIndex = 1
			local st = Instance.new("UIStroke")
			st.Color = hexColor(q.inner)
			st.Thickness = 1
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.LineJoinMode = Enum.LineJoinMode.Miter
			st.Parent = f
			f.Parent = box
			table.insert(parts, f)
		end
		-- (2026-11-28 고침: 이름표의 이름 자체가 「ntag_wave」라 그 전의 "ntag_" .. id는 「ntag_ntag_wave」를 찾아 양 끝 · 위의 그림이 하나도 붙지 않았다 — 11-10부터.
		--  UI 키트의 그림 이름 = 이름표의 이름 그대로 · 앞에 ntag_가 없는 이름이 오면 붙인다)
		local endName = if string.sub(id, 1, 5) == "ntag_" then id else "ntag_" .. id
		local endPart = PARTS[endName]
		local left = if endPart then Ui.part(label.Frame, endName, 0, 0) else nil
		local right = if endPart then Ui.part(label.Frame, endName, 0, 0) else nil
		if right and endPart then -- (오른쪽 = 뒤집은 것)
			right.ImageRectOffset = Vector2.new(endPart.x + endPart.w, endPart.y)
			right.ImageRectSize = Vector2.new(-endPart.w, endPart.h)
		end
		local topPart = PARTS[endName .. "_top"]
		local top = if topPart then Ui.part(label.Frame, endName .. "_top", 0, 0) else nil
		local spark = nil
		if q.spark then
			spark = Ui.group(label.Frame, 0, 0, 3, 3, "Spark")
			for _, d in { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 }, { 1, 2 } } do
				Ui.box(spark, d[1], d[2], 1, 1, Color3.new(1, 1, 1)).ZIndex = 3
			end
		end
		for _, p in { left, right, top, spark } do
			if p then
				p.ZIndex = 2
				table.insert(parts, p)
			end
		end
		if endPart then
			label.leadShift = endPart.w - over
		end
		-- 판의 크기가 바뀌면(이름이 바뀌면) 자리를 다시: 판의 테두리(UIStroke — 판 바깥 한 점) 기준
		local function fit()
			local w = label.Frame.Size.X.Offset
			local bx, by = -P.padX - 1, -P.padY - 1 -- 테두리의 왼쪽 위
			local bw, bh = w + P.padX * 2 + 2, M.small + P.padY * 2 + 2
			if left and right and endPart then
				local ey = by + math.floor((bh - endPart.h) / 2)
				left.Position = UDim2.fromOffset(bx - endPart.w + over, ey)
				right.Position = UDim2.fromOffset(bx + bw - over, ey)
			end
			if top and topPart then
				top.Position = UDim2.fromOffset(bx + math.floor((bw - topPart.w) / 2), by - topPart.h + over)
			end
			if spark then
				spark.Position = UDim2.fromOffset(bx + bw - 4, by - 1)
			end
		end
		label.ntagFit = fit
		if not label.ntagHooked then
			label.ntagHooked = true
			label.Frame:GetPropertyChangedSignal("Size"):Connect(function()
				if label.ntagFit then
					label.ntagFit()
				end
			end)
		end
		fit()
	end
	if label.lead then -- (레벨 글을 왼쪽 그림의 바깥으로 — Ui.tagLead와 같은 셈)
		label.lead.Frame.Position = UDim2.fromOffset(-P.padX - Ui.TAG_LEAD_GAP - label.leadShift - label.lead.Width, 0)
	end
end

-- 이름표 아래의 칭호(2026-10-26): 판 바로 아래 가운데에 작은 글 한 줄(그 칭호의 색). ""이면 숨긴다. 이름이 바뀌어 판의 폭이 바뀌면 다시 가운데로
Ui.TAG_TITLE_GAP = 3
function Ui.tagTitle(label, text: string, color: Color3?)
	local P = Layout.TAG.plate
	if not label.title then
		label.title = pixelText.new(label.Frame, { Text = text, Font = "small_o", Color = color or C.gold, MaxWidth = 160, MaxLines = 1 })
		label.title.Frame.Name = "Title"
		local function center()
			label.title.Frame.Position = UDim2.fromOffset(math.floor((label.Width - label.title.Width) / 2), M.small + P.padY + Ui.TAG_TITLE_GAP)
		end
		label.titleCenter = center
		label.title.Placed = center -- (언어를 바꾸면 칭호의 폭만 바뀌고 자리는 그대로라 한쪽으로 밀렸다 — 2027-01-02 S949 디스코드 제보 · modules/ui/pixelText.luau RefreshAll이 부른다)
		label.Frame:GetPropertyChangedSignal("Size"):Connect(center)
	else
		label.title:SetText(text)
		if color then
			label.title:SetColor(color)
		end
	end
	label.titleCenter()
	label.title.Frame.Visible = text ~= ""
	if label.guildCenter then
		label.guildCenter() -- (칭호 줄이 생기거나 사라지면 길드 줄의 높이가 바뀐다)
	end
end

-- 이름표 아래의 길드 이름(2026-11-24): 작은 글 한 줄(민트) — 칭호 줄이 있으면 그 아래 · 없으면 칭호의 자리에. ""이면 숨긴다. 길드 이름은 사람이 지은 글이라 영문으로 바꾸지 않는다
--  mark = 그 길드의 마크(2026-12-30 S908 — sim/guildMark.luau의 글 · 없으면 이름만): 이름 바로 왼쪽에 글씨와 같은 높이로 · 마크와 이름을 한 덩어리로 보고 가운데에
Ui.TAG_GUILD_GAP = 2
Ui.TAG_MARK_GAP = 2 -- 마크와 길드 이름 사이
function Ui.tagGuild(label, text: string, mark: any)
	local P = Layout.TAG.plate
	if not label.guildMark and mark then
		label.guildMark = require(script.Parent.markView).new(label.Frame, nil, 0, 0)
		label.guildMark.onFit = function()
			if label.guildCenter then
				label.guildCenter()
			end
		end
	end
	if label.guildMark then
		label.guildMark:set(if text ~= "" then mark else nil)
	end
	if not label.guild then
		label.guild = pixelText.new(label.Frame, { Text = text, Font = "small_o", Color = C.accent, MaxWidth = 160, MaxLines = 1, Raw = true })
		label.guild.Frame.Name = "Guild"
		local function center()
			local titled = label.title ~= nil and label.title.Frame.Visible
			local y = M.small + P.padY + Ui.TAG_TITLE_GAP + (if titled then M.small + Ui.TAG_GUILD_GAP else 0)
			local m = label.guildMark
			local mw = if m and m.code then math.ceil(m.Width) + Ui.TAG_MARK_GAP else 0
			local x = math.floor((label.Width - label.guild.Width - mw) / 2)
			label.guild.Frame.Position = UDim2.fromOffset(x + mw, y)
			if m and m.code then
				m:place(x, y + label.guild.Height / 2)
			end
		end
		label.guildCenter = center
		label.Frame:GetPropertyChangedSignal("Size"):Connect(center)
	else
		label.guild:SetText(text)
	end
	label.guildCenter()
	label.guild.Frame.Visible = text ~= ""
end

-- ---------- 누르는 것 ----------
-- 누르면 하는 일(단추마다 — 디버그 AI의 손가락(client/lune/finger.luau)이 Studio에서 화면의 단추를 누를 때 이것을 부른다 · 2026-12-14 S746).
--  시험 틀에서는 진짜 마우스 누름(rig.press)으로 누르므로 여기 없는 단추도 눌린다. 약한 표(단추가 사라지면 같이 사라진다)
Ui.taps = setmetatable({}, { __mode = "k" }) :: { [Instance]: () -> () }
function Ui.onTap(hit: GuiButton, fn: () -> ())
	Ui.taps[hit] = fn
	hit.Activated:Connect(function(...)
		UiSound.tap() -- 가벼운 딸깍(그 단추가 창을 열거나 물건을 사는 것이면 그 소리만 난다 — uiSound.luau)
		fn(...)
	end)
end
function Ui.hit(parent: Instance): TextButton
	local hit = Instance.new("TextButton")
	hit.Name = "Hit"
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Size = UDim2.fromScale(1, 1)
	hit.ZIndex = 9
	hit.Parent = parent
	return hit
end

-- 글을 적는 칸(틀 + Roblox의 글자 입력 칸 — 경매장의 값 · 찾기). 돌려주는 것: 입력 칸(TextBox — .Text를 읽고, 바뀐 것은 GetPropertyChangedSignal("Text")로 듣는다)
--  적는 글은 Roblox의 글씨다(도트 글씨는 그려서 찍는 것이라 입력 칸에 쓸 수 없다 — 처음 화면의 이름 칸과 같다)
function Ui.field(parent: Instance, x: number, y: number, w: number, h: number, placeholder: string): TextBox
	local frame = Ui.group(parent, x, y, w, h, "Field")
	Ui.part(frame, "uField", 0, 0, w, h)
	local box = Instance.new("TextBox")
	box.Name = "Input"
	box.BackgroundTransparency = 1
	box.Position = UDim2.fromOffset(6, 0)
	box.Size = UDim2.new(1, -12, 1, 0)
	box.Font = Enum.Font.SourceSans
	box.TextSize = 12
	box.TextColor3 = C.text
	box.PlaceholderText = require(game:GetService("ReplicatedStorage").shared.lune.lang).t(placeholder) -- (영문 — 2026-10-27)
	box.PlaceholderColor3 = C.off
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.Text = ""
	box.ZIndex = 6
	box.Parent = frame
	return box
end

-- 숫자 칸(2026-11-10 — 능력치 · 스킬 창의 「한 번에」): 숫자만 적힌다(셋째 자리까지) · 칸을 떠나면 1 이상의 정수로 맞추고 onSet(n). 돌려주는 것 = { box(TextBox), get() → 지금 적힌 수(빈칸이면 value) }
function Ui.numberField(parent: Instance, x: number, y: number, w: number, h: number, value: number, onSet: (number) -> ())
	local box = Ui.field(parent, x, y, w, h, tostring(value))
	box.Text = tostring(value)
	box.TextXAlignment = Enum.TextXAlignment.Center
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local clean = string.sub((string.gsub(box.Text, "%D", "")), 1, 3)
		if clean ~= box.Text then
			box.Text = clean
		end
	end)
	local item = { box = box }
	function item.get(): number
		local n = tonumber(box.Text)
		return if n and n >= 1 then math.floor(n) else value
	end
	box.FocusLost:Connect(function()
		value = item.get()
		box.Text = tostring(value)
		onSet(value)
	end)
	return item
end

Ui.TOUCH_LOW, Ui.TOUCH_PAD = 24, { 3, 3, 4, 4 } -- 폰: 이보다 낮은 단추의 눌리는 영역을 왼쪽 · 오른쪽 · 위 · 아래로 넓히는 폭(점) [제가 정한 것]
-- 단추(높이 26 — 글 12와 위아래 여백 7). opts.main = 그 창에서 가장 하고 싶은 일(민트로 칠한다 — 창마다 하나쯤) · opts.h = 다른 높이 · opts.font
--  onClick은 눌렀을 때(마우스 · 터치). 글은 단추 폭 안에 한 줄. 쓸 수 없을 때는 흐리게.
function Ui.button(parent: Instance, text: string, x: number, y: number, w: number, onClick: () -> (), opts)
	opts = opts or {}
	local h = opts.h or M.button
	local font = opts.font or (if h >= M.button then "body" else "small")
	local fh = if font == "body" then M.body else M.small
	local outer = Ui.group(parent, x, y, w, h, "Button")
	local item = { frame = outer, enabled = true, main = opts.main == true, hot = false }
	local back = Ui.part(outer, if item.main then "uBtnMain" else "uBtn", 0, 0, w, h)
	local label = Ui.text(outer, text, 3, math.floor((h - fh) / 2), w - 6, { align = "center", font = font, color = if item.main then C.ink else C.text })
	local hit: TextButton
	local function paint()
		if hit then
			hit:SetAttribute("off", not item.enabled or nil) -- (흐린 단추 — 디버그 AI의 손가락이 「눌러도 안 되는 단추」를 안다)
		end
		if not item.enabled then
			Ui.swap(back, "uBtnOff")
			label:color(C.off)
		elseif item.main then
			Ui.swap(back, if item.hot then "uBtnMainHot" else "uBtnMain")
			label:color(C.ink)
		else
			Ui.swap(back, if item.hot then "uBtnHot" else "uBtn")
			label:color(C.text)
		end
	end
	hit = Ui.hit(outer)
	-- opts.pad = { l, r, u, d }: 눌리는 영역을 그림 밖으로 넓히는 폭(점 — 그림은 그대로). 폰의 화면 틀에서 26점 단추는 4mm가 안 된다(2026-11-19 폰 검토 — 닫기 ×의 Ui.CLOSE_PAD · 탭의 Ui.TAB_PAD와 같은 방식).
	--  옆 단추 · 옆 줄과 겹치지 않는 만큼만 준다(부르는 쪽이 정한다)
	--  폰에서는 낮은 단추(24점 아래)에 따로 주지 않았어도 조금 넓힌다(2026-12-27 S868 — 경매장 분류 · 구매 · 받기 단추가 18 ~ 20점 = 3.5mm쯤이라 헛눌렸다: Ui.TOUCH_PAD)
	local pad = opts.pad or (if h < Ui.TOUCH_LOW and Stage.touchLike() then Ui.TOUCH_PAD else nil)
	if pad then
		local pl, pr, pu, pd = pad[1] or 0, pad[2] or 0, pad[3] or 0, pad[4] or 0
		hit.Position = UDim2.fromOffset(-pl, -pu)
		hit.Size = UDim2.new(1, pl + pr, 1, pu + pd)
	end
	Ui.onTap(hit, function()
		if item.enabled then
			onClick()
		else
			UiSound.play("ui_error") -- 지금은 안 되는 단추(흐린 것)
		end
	end)
	hit.MouseEnter:Connect(function()
		item.hot = true
		paint()
	end)
	hit.MouseLeave:Connect(function()
		item.hot = false
		paint()
	end)
	function item.setEnabled(_, on: boolean)
		if item.enabled ~= on then
			item.enabled = on
			paint()
		end
	end
	function item.setText(_, value: string)
		label:set(value)
	end
	function item.setMain(_, on: boolean)
		if item.main ~= on then
			item.main = on
			paint()
		end
	end
	return item
end

-- 닫기(×)
Ui.CLOSE_PAD = 12 -- 닫기의 눌리는 영역을 그림 밖으로 넓히는 폭(점)
function Ui.closeButton(parent: Instance, x: number, y: number, onClick: () -> ()): ImageLabel
	local back = Ui.part(parent, "uClose", x, y)
	back.Name = "Close"
	local hit = Ui.hit(back)
	-- (2026-11-19 검토: 그림은 11x11 그대로 · 눌리는 영역만 사방으로 넓힌다 — 폰의 화면 틀에서 11점은 2mm가 안 돼 손가락으로 누르기 어려웠다)
	hit.Position = UDim2.fromOffset(-Ui.CLOSE_PAD, -Ui.CLOSE_PAD)
	hit.Size = UDim2.new(1, Ui.CLOSE_PAD * 2, 1, Ui.CLOSE_PAD * 2)
	Ui.onTap(hit, onClick)
	hit.MouseEnter:Connect(function()
		Ui.swap(back, "uCloseHot")
	end)
	hit.MouseLeave:Connect(function()
		Ui.swap(back, "uClose")
	end)
	return back
end

-- 키 이름의 딱지(어두운 작은 딱지에 글자 — 칸 위 · 말풍선 아래). (cx, y) = 가운데 · 윗줄. 폭은 글에 맞춘다
Ui.KEY_H = M.key
function Ui.keycap(parent: Instance, text: string, cx: number, y: number)
	local outer = Ui.group(parent, cx, y, 1, M.key, "Key")
	local back = Ui.part(outer, "uKey", 0, 0, 8, M.key)
	local label = pixelText.new(outer, { Text = text, Font = "small", Color = C.text })
	label.Frame.Position = UDim2.fromOffset(4, 2)
	local item = { frame = outer, width = 0, cx = cx, y = y }
	local function fit()
		item.width = label.Width + 8
		outer.Size = UDim2.fromOffset(item.width, M.key)
		back.Size = UDim2.fromOffset(item.width, M.key)
		outer.Position = UDim2.fromOffset(item.cx - math.floor(item.width / 2), item.y)
		outer.Visible = label.Width > 0
	end
	function item.set(_, value: string)
		label:SetText(value)
		fit()
	end
	function item.move(_, ncx: number, ny: number)
		item.cx, item.y = ncx, ny
		fit()
	end
	function item.color(_, tint: Color3)
		label:SetColor(tint)
	end
	fit()
	return item
end

-- 칸(한 변 s). setOn(true) = 고른 것(민트 테두리)
function Ui.slot(parent: Instance, x: number, y: number, s: number)
	local outer = Ui.group(parent, x, y, s, s, "Slot")
	local back = Ui.part(outer, "uSlot", 0, 0, s, s)
	local item = { frame = outer, on = false }
	function item.setOn(_, on: boolean)
		if item.on ~= on then
			item.on = on
			Ui.swap(back, if on then "uSlotOn" else "uSlot")
		end
	end
	return item
end

-- ---------- 띠(게이지) ----------
-- 어두운 테두리 한 점 + 바탕(back — 빈 데의 색) + 채운 띠. set(0~1)
function Ui.bar(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, back: Color3?)
	local outer = Ui.box(parent, x, y, w, h, C.ink)
	outer.Name = "Bar"
	Ui.box(outer, 1, 1, w - 2, h - 2, back or C.ink).Name = "Empty"
	local fill = Ui.box(outer, 1, 1, w - 2, h - 2, color)
	fill.Name = "Fill"
	local item = { frame = outer, fill = fill }
	function item.set(_, ratio: number)
		fill.Size = UDim2.fromOffset(math.floor((w - 2) * math.clamp(ratio, 0, 1) + 0.5), h - 2)
	end
	function item.setColor(_, tint: Color3)
		fill.BackgroundColor3 = tint
	end
	return item
end

-- 가르는 줄(한 점)
function Ui.line(parent: Instance, x: number, y: number, w: number): Frame
	local f = Ui.box(parent, x, y, w, 1, C.line)
	f.Name = "Line"
	return f
end

-- ---------- 창 ----------
-- 장비 칸의 한 변: 장비 그림(게임의 굵은 도트 18개)에 사방으로 여백을 둔 크기 — 화면 틀의 배율에 따라 달라진다(1080p에서 50)
function Ui.cellSize(): number
	return Layout.cellFor(Stage.ratio)
end

-- 탭(글자만 — 고른 것은 민트 글씨에 밑줄). 돌려주는 것 { frame, width, setOn }
Ui.TAB_PAD = { side = 6, up = 6, down = 4 } -- (위 6 · 아래 4: 대장간처럼 탭 줄이 둘인 창(줄 사이 22점)에서 두 줄의 눌리는 영역이 글 위에서 겹치지 않는 값)
function Ui.tab(parent: Instance, text: string, x: number, y: number, onClick: () -> ())
	local w = Ui.measure(text)
	local outer = Ui.group(parent, x, y, w, 16, "Tab")
	local label = Ui.text(outer, text, 0, 0, w, { color = C.dim })
	local under = Ui.box(outer, 0, 13, w, 2, C.accent)
	under.Visible = false
	local item = { frame = outer, width = w, on = false }
	local hit = Ui.hit(outer)
	-- (2026-11-19 검토: 눌리는 영역을 글 밖으로 넓힌다 — 높이 16점의 글만 눌려 폰에서 탭을 자주 헛눌렀다. 옆은 탭 사이(12점)의 절반까지라 이웃 탭과 겹치지 않는다)
	hit.Position = UDim2.fromOffset(-Ui.TAB_PAD.side, -Ui.TAB_PAD.up)
	hit.Size = UDim2.new(1, Ui.TAB_PAD.side * 2, 1, Ui.TAB_PAD.up + Ui.TAB_PAD.down)
	Ui.onTap(hit, onClick)
	function item.setOn(_, on: boolean)
		if item.on ~= on then
			item.on = on
			label:color(if on then C.accent else C.dim)
			under.Visible = on
		end
	end
	return item
end

-- 창: 어두운 판 + 제목(본문 글씨) + 닫기(×) + 가르는 줄 + 속. (x, y, w, h)는 판의 자리.
--  속은 판에서 옆으로 pad(18), 위로 head(44) 안쪽이다. 돌려주는 것 { frame, body(속을 넣는 틀), w, h(속의 크기), setTitle }
Ui.WIN = { pad = Layout.WIN.pad, head = Layout.WIN.head, foot = Layout.WIN.foot, w = Layout.WIN.bodyW + Layout.WIN.pad * 2, gap = 8 }
function Ui.windowSize(bodyW: number, bodyH: number): (number, number)
	return bodyW + Ui.WIN.pad * 2, bodyH + Ui.WIN.head + Ui.WIN.foot
end
function Ui.window(parent: Instance, title: string, x: number, y: number, w: number, h: number, onClose: () -> ())
	local W = Ui.WIN
	local outer = Ui.panel(parent, x, y, w, h)
	outer.Name = "Window"
	local name = Ui.text(outer, title, W.pad, 13, w - W.pad * 2 - 20, { font = "body" })
	Ui.closeButton(outer, w - W.pad - 10, 13, onClose)
	Ui.line(outer, W.pad, 34, w - W.pad * 2)
	local body = Ui.group(outer, W.pad, W.head, w - W.pad * 2, h - W.head - W.foot, "Body")
	return { frame = outer, body = body, w = w - W.pad * 2, h = h - W.head - W.foot, setTitle = function(_, value: string)
		name:set(value)
	end }
end

return Ui
