-- 도트 글씨 — 에셋 공방(js/font.js — 레트로 비트맵 글꼴 「갈무리」, SIL OFL)에서 만든 글자판 이미지에서 한 글자씩 잘라 붙여 문자열을 그린다.
-- 로블록스에는 글꼴 파일을 올릴 수 없어서 쓰는 방식(비트맵 글꼴). 한글 11,172자·영문·숫자·기호를 지원하고,
-- 글자판에 없는 글자는 "?"로 그린다. 입력칸(TextBox)에는 못 쓴다.
-- 테두리를 두른 글자판(글꼴 규칙에 pad가 있는 것 — 「달의 계승자」의 small_o · body_o)은 글자 둘레에 어두운 테두리가 이미 그려져 있다:
--  판 없이 게임 화면 위에 바로 적는 글에 쓴다. 색을 입혀도 테두리는 어두운 채로 남는다.
--
-- 좌표 단위는 "UI 도트"(글자판 픽셀 그대로). 화면 크기는 부모에 걸린 정수 UIScale(pixelUI.Scale)이 키운다.
--   local label = pixelText.new(parent, { Text = "안녕", Font = "body", Color = Color3, Shadow = Color3?, Align = "left"|"center"|"right",
--                                         MaxWidth = 폭?, MaxLines = 줄 수?, Line = 줄 간격? })
--   label.Frame.Position = UDim2.fromOffset(x, y) / label:SetText("...") / label:SetColor(c) / label.Width, label.Height
-- 글씨가 칸을 넘지 않게: MaxWidth를 주면 그 폭에 맞춰 줄을 바꾸고(띄어쓰기에서 먼저, 낱말이 길면 글자에서), MaxLines를 주면
--  그 줄 수를 넘는 부분은 "…"로 줄인다. 칸이 정해진 자리의 글씨는 반드시 MaxWidth(와 MaxLines)를 줄 것.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local fontData = require(ReplicatedStorage.shared.data["pixelFont.generated"])
local townIds = require(ReplicatedStorage.shared.config["townAssets.generated"])

local JAMO_START = 0x3131
local JAMO_END = 0x3163
local HANGUL_START = 0xAC00
local HANGUL_END = 0xD7A3

local exports = {}

-- 글꼴: 기본 둘(body · title — pixelFont.generated.luau)에 더해, 게임이 제 글꼴을 등록할 수 있다(Register).
--  「달의 계승자」는 화면 글씨로 작은 글씨(small = 갈무리9)를 등록한다 — client/lune/ui/kit.luau.
local fonts = setmetatable({}, { __index = fontData })
local pagesOf = {} -- [글꼴 이름] = { 글자판 그림 id … }

-- meta = 글자판 규칙(pixelFont.generated.luau의 한 글꼴과 같은 꼴), pages = 글자판 그림의 id들
function exports.Register(key: string, meta, pages: { string })
	fonts[key] = meta
	pagesOf[key] = pages
end

-- 글자 → 글자판 번호(0부터)와 폭
local function glyphInfo(font, code: number): (number, number)
	local base = 95 + #font.extra
	if code >= 32 and code <= 126 then
		return code - 32, font.asciiAdv[code - 31]
	elseif code >= HANGUL_START and code <= HANGUL_END then
		return base + (JAMO_END - JAMO_START + 1) + (code - HANGUL_START), font.hangulAdv or font.cellW
	elseif code >= JAMO_START and code <= JAMO_END then
		return base + (code - JAMO_START), font.hangulAdv or font.cellW
	end
	for i, ch in font.extra do
		if utf8.codepoint(ch) == code then
			return 95 + i - 1, font.extraAdv[i]
		end
	end
	return 63 - 32, font.asciiAdv[63 - 31] -- "?"
end

-- 깨진 UTF-8(반쪽 글자)은 「?」로 바꾼다 — 글자를 셀 때(utf8.codes) 오류가 나지 않게.
--  2026-10-21 퍼블리시한 게임의 오류 보고: 「pixelText:55: invalid UTF-8 code」 554번. 빈칸을 지우는 패턴 %s는 바이트로 고르고 그 컴퓨터의 언어 설정을 따라,
--  한글의 가운데 바이트(0x85 · 0xA0)를 빈칸으로 보아 지울 수 있다 → 반쪽 글자. 그래서 빈칸은 [ \t\r\n]로만 지우고(아래 fitLine · 이름 칸들), 들어오는 글은 여기서 한 번 더 고친다
-- 글을 바꾸는 것(언어 — 2026-10-27 「달의 계승자」의 영문: shared/lune/lang.luau의 Lang.t). 없으면 그대로. 재기 · 줄바꿈 · 맞추기 · 그리기가 모두 clean을 지난다
local translator: ((string) -> string)? = nil
function exports.SetTranslator(fn: ((string) -> string)?)
	translator = fn
end

-- raw = 바꾸지 않는다(사람이 친 채팅 글 — 2026-11-06: 우리 게임의 채팅 창 · 말풍선. 영문 화면에서 남의 한국어 글이 낱말째 영문으로 바뀌지 않게)
local function clean(text: string, raw: boolean?): string
	if translator and not raw then
		text = translator(text)
	end
	if utf8.len(text) then
		return text
	end
	local out, i = {}, 1
	while i <= #text do
		local n, bad = utf8.len(text, i)
		if n then
			table.insert(out, string.sub(text, i))
			break
		end
		table.insert(out, string.sub(text, i, (bad :: number) - 1))
		table.insert(out, "?")
		i = (bad :: number) + 1
	end
	return table.concat(out)
end
exports.Clean = clean

local function lineWidth(font, line: string): number
	local w = 0
	for _, code in utf8.codes(line) do
		local _, adv = glyphInfo(font, code)
		w += adv
	end
	return w
end

function exports.Measure(text: string, fontKey: string?, raw: boolean?): (number, number)
	local font = fonts[fontKey or "body"]
	text = clean(text, raw)
	local w, n = 0, 0
	for line in (text .. "\n"):gmatch("(.-)\n") do
		w = math.max(w, lineWidth(font, line))
		n += 1
	end
	return w, n * font.line
end

-- 폭에 맞춰 줄바꿈: 띄어쓰기에서 먼저 끊고, 한 낱말이 폭보다 길면 글자에서 끊는다(공방 js/font.js wrap과 같은 규칙).
function exports.Wrap(text: string, maxWidth: number, fontKey: string?, raw: boolean?): string
	local font = fonts[fontKey or "body"]
	text = clean(text, raw)
	local out = {}
	for para in (text .. "\n"):gmatch("(.-)\n") do
		local line = ""
		for word in (para .. " "):gmatch("(.-) ") do
			local try = if line == "" then word else line .. " " .. word
			if lineWidth(font, try) <= maxWidth then
				line = try
			else
				if line ~= "" then
					table.insert(out, line)
				end
				line = ""
				for _, code in utf8.codes(word) do
					local ch = utf8.char(code)
					if line ~= "" and lineWidth(font, line .. ch) > maxWidth then
						table.insert(out, line)
						line = ""
					end
					line ..= ch
				end
			end
		end
		table.insert(out, line)
	end
	return table.concat(out, "\n")
end

-- 한 줄이 폭을 넘으면 끝을 "…"로 줄인다
local function fitLine(font, line: string, maxWidth: number): string
	if lineWidth(font, line) <= maxWidth then
		return line
	end
	local kept = ""
	for _, code in utf8.codes(line) do
		local try = kept .. utf8.char(code)
		if lineWidth(font, try .. "…") > maxWidth then
			break
		end
		kept = try
	end
	return (kept:gsub("[ \t]+$", "")) .. "…" -- (끝의 빈칸만 — %s는 한글의 가운데 바이트를 지울 수 있다)
end

-- 글이 칸에서 잘릴 때 알리는 고리(2026-11-24 — 시험이 영문에서 칸을 넘는 글을 모은다: tools/test/mock.luau · LUNE_LANG_SWEEP / LUNE_CUT_SWEEP). 게임에서는 nil이다.
--  kind = "cut"(줄 수를 넘어 끝이 …로 잘렸다) · "break"(한 낱말이 폭보다 길어 가운데서 줄이 바뀌었다)
exports.OnCut = nil :: ((kind: string, text: string, maxWidth: number, maxLines: number?, fontKey: string?) -> ())?

-- 칸에 맞추기: 폭(maxWidth)을 넘으면 줄을 바꾸고, 줄 수(maxLines)를 넘으면 마지막 줄 끝을 "…"로 줄인다.
-- maxLines = 1이면 줄을 바꾸지 않고 한 줄로 줄인다.
function exports.Fit(text: string, maxWidth: number, maxLines: number?, fontKey: string?, raw: boolean?): string
	local font = fonts[fontKey or "body"]
	text = clean(text, raw)
	if maxLines == 1 then
		if exports.OnCut and lineWidth(font, (text:gsub("\n", " "))) > maxWidth then
			exports.OnCut("cut", text, maxWidth, maxLines, fontKey)
		end
		return fitLine(font, (text:gsub("\n", " ")), maxWidth)
	end
	if exports.OnCut then
		for word in string.gmatch(text, "%S+") do
			if lineWidth(font, word) > maxWidth then
				exports.OnCut("break", text, maxWidth, maxLines, fontKey)
				break
			end
		end
	end
	local lines = {}
	for line in (exports.Wrap(text, maxWidth, fontKey, raw) .. "\n"):gmatch("(.-)\n") do
		table.insert(lines, line)
	end
	if maxLines and #lines > maxLines then
		if exports.OnCut then
			exports.OnCut("cut", text, maxWidth, maxLines, fontKey)
		end
		local last = lines[maxLines] .. "…"
		while #lines > maxLines do
			table.remove(lines)
		end
		-- "…"를 붙여도 폭 안에 들어오게
		local kept = ""
		for _, code in utf8.codes(lines[maxLines]) do
			local try = kept .. utf8.char(code)
			if lineWidth(font, try .. "…") > maxWidth then
				break
			end
			kept = try
		end
		lines[maxLines] = if lineWidth(font, last) <= maxWidth then last else kept .. "…"
	end
	return table.concat(lines, "\n")
end

-- 좁은 칸의 한 줄 글(2026-11-24 영문 — 스킬 이름 185개 가운데 58개가 스킬 창 목록의 본문 글씨 칸 94점을 넘어 끝이 「…」로 잘렸다. 작은 글씨로는 다 든다):
--  AltFont를 준 글(MaxLines = 1)은, ShrinkWhen()이 참일 때(boot가 단다 — 화면의 말이 한국어가 아닐 때) 제 글씨로 MaxWidth에 안 들면 AltFont로 그린다.
--  그렸으면 label.Shrunk = true(부르는 쪽이 세로 자리를 맞춘다). 한국어 화면은 달라지는 것이 없다(전처럼 끝을 「…」로)
exports.ShrinkWhen = nil :: (() -> boolean)?
-- 그 글이 작은 글씨로 바뀌는가(셈만 — 시험 · Ui가 같이 쓴다): text = 화면의 말로 바꾸기 전의 글
function exports.Shrinks(text: string, maxWidth: number?, maxLines: number?, fontKey: string?, altKey: string?, raw: boolean?): boolean
	if not (altKey and fonts[altKey] and maxWidth and maxLines == 1 and exports.ShrinkWhen and exports.ShrinkWhen()) then
		return false
	end
	return lineWidth(fonts[fontKey or "body"], (clean(text, raw):gsub("\n", " "))) > maxWidth
end

local Label = {}
Label.__index = Label
local live = setmetatable({}, { __mode = "k" }) -- 그려 둔 글들(언어를 바꾸면 모두 다시 그린다 — RefreshAll)

-- 그려 둔 글을 모두 다시 그린다(언어가 바뀌었다 — 2026-10-27)
function exports.RefreshAll()
	for label in live do
		if label.Frame and label.Frame.Parent then
			label:_render()
		end
	end
end

-- 칸 제한(MaxWidth · MaxLines)이 있으면 그 안에 들어가게 고친 글
function Label:_fitted(text: string): string
	if self._maxWidth then
		return exports.Fit(text, self._maxWidth, self._maxLines, self._fontKey, self._raw)
	end
	return text
end

function Label:_render()
	for _, child in self._glyphs do
		child:Destroy()
	end
	table.clear(self._glyphs)
	-- (2026-11-24) 제 글씨로 한 줄에 안 드는 영문은 AltFont로 — exports.Shrinks
	local fontKey = self._fontKey
	self.Shrunk = exports.Shrinks(self._text, self._maxWidth, self._maxLines, fontKey, self._altFontKey, self._raw)
	if self.Shrunk then
		fontKey = self._altFontKey
	end
	local font = fonts[fontKey]
	local pages = pagesOf[fontKey] or (townIds.FONT and townIds.FONT[fontKey]) or {}
	local shown = clean(self._text, self._raw) -- (clean = 언어 · 깨진 글자 — 칸 제한이 없는 글도 지난다 · Raw면 언어는 그대로)
	if self._maxWidth then -- 칸 제한(MaxWidth · MaxLines)이 있으면 그 안에 들어가게 고친 글
		shown = exports.Fit(shown, self._maxWidth, self._maxLines, fontKey, self._raw)
	end
	local width, height = exports.Measure(shown, fontKey, self._raw)
	local lineH = self._line or font.line -- 줄 간격(Line을 주면 그 값 — 말풍선처럼 줄 사이를 넓게 쓸 때)
	if self._line then
		height = height / font.line * lineH
	end
	self.Width, self.Height = width, height
	self.Frame.Size = UDim2.fromOffset(width, height)

	local pad = font.pad or 0 -- 테두리를 두른 글자판은 칸이 글자보다 사방으로 이만큼 크다(글자의 자리는 그대로)
	local layers = {}
	if self._shadow then
		table.insert(layers, { color = self._shadow, dx = 1, dy = 1, z = 0 })
	end
	table.insert(layers, { color = self._color, dx = 0, dy = 0, z = 1 })

	local y = 0
	for line in (shown .. "\n"):gmatch("(.-)\n") do
		local lw = lineWidth(font, line)
		local x = if self._align == "center" then math.floor((width - lw) / 2) elseif self._align == "right" then width - lw else 0
		for _, code in utf8.codes(line) do
			local index, adv = glyphInfo(font, code)
			if code ~= 32 then
				local page = index // font.perPage
				local k = index % font.perPage
				for _, layer in layers do
					local img = Instance.new("ImageLabel")
					img.Name = "g"
					img.BackgroundTransparency = 1
					img.BorderSizePixel = 0
					img.Image = pages[page + 1] or ""
					img.ImageRectOffset = Vector2.new((k % font.cols) * font.cellW, (k // font.cols) * font.cellH)
					img.ImageRectSize = Vector2.new(font.cellW, font.cellH)
					img.Size = UDim2.fromOffset(font.cellW, font.cellH)
					img.Position = UDim2.fromOffset(x + layer.dx - pad, y + layer.dy - pad)
					img.ResampleMode = Enum.ResamplerMode.Pixelated
					img.ImageColor3 = layer.color
					img.ImageTransparency = if layer.z == 0 and self._shadowHidden then 1 else 0
					img.ZIndex = self._zIndex + layer.z
					img.Parent = self.Frame
					table.insert(self._glyphs, img)
				end
			end
			x += adv
		end
		y += lineH
	end
end

function Label:SetText(text: string)
	text = tostring(text)
	if text == self._text then
		return
	end
	self._text = text
	self:_render()
end

-- 칸 크기가 바뀌었을 때(같은 글씨를 다른 폭에 맞춰 다시 그린다)
function Label:SetMaxWidth(maxWidth: number?, maxLines: number?)
	if self._maxWidth == maxWidth and self._maxLines == maxLines then
		return -- 같은 폭이면 다시 그리지 않는다(내 상태가 올 때마다 이름을 다시 그렸다 — 2026-10-18 검토)
	end
	self._maxWidth, self._maxLines = maxWidth, maxLines
	self:_render()
end

function Label:SetColor(color: Color3)
	self._color = color
	for _, g in self._glyphs do
		if g.ZIndex == self._zIndex + 1 then
			g.ImageColor3 = color
		end
	end
end

-- 그림자 색 바꾸기(nil이면 숨김)
function Label:SetShadow(color: Color3?)
	self._shadowHidden = color == nil
	if color then
		self._shadow = color
	end
	for _, g in self._glyphs do
		if g.ZIndex == self._zIndex then
			g.ImageTransparency = if color then 0 else 1
			if color then
				g.ImageColor3 = color
			end
		end
	end
end

function Label:Destroy()
	live[self] = nil
	self.Frame:Destroy()
end

function exports.new(parent: Instance, props)
	local fontKey = props.Font or "body"
	local frame = Instance.new("Frame")
	frame.Name = props.Name or "PixelText"
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.AnchorPoint = props.AnchorPoint or Vector2.zero
	frame.Position = props.Position or UDim2.fromOffset(0, 0)
	frame.ZIndex = props.ZIndex or 5
	frame.Parent = parent
	local self = setmetatable({
		Frame = frame,
		_font = fonts[fontKey],
		_fontKey = fontKey,
		_text = tostring(props.Text or ""),
		_color = props.Color or Color3.fromRGB(20, 27, 27), -- 팩 외곽선 색(uiKit colors.ink)
		_shadow = props.Shadow,
		_align = props.Align or "left",
		_zIndex = props.ZIndex or 5,
		_maxWidth = props.MaxWidth, -- 이 폭을 넘으면 줄바꿈
		_maxLines = props.MaxLines, -- 이 줄 수를 넘으면 …로 줄임
		_altFontKey = props.AltFont, -- 한 줄 글이 제 글씨로 폭을 넘으면 쓰는 글씨(영문 화면 — exports.Shrinks)
		_line = props.Line, -- 줄 간격(안 주면 글꼴의 것)
		_raw = props.Raw == true, -- 글을 영문으로 바꾸지 않는다(사람이 친 채팅 글)
		_glyphs = {},
	}, Label)
	live[self] = true
	self:_render()
	return self
end

return exports
