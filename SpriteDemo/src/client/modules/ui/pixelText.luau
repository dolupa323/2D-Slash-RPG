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

-- 덧붙인 글자판(2026-12-06 S663 — 다른 언어의 글자: 스페인어 á é ñ ¿ …): 원래 글자판(이미 올린 그림)은 그대로 두고 글씨마다 한 장 더.
--  meta = { cellW, cellH, up, pad, cols, perPage?, chars, adv } (lune kit.generated의 font.more[글씨]) · 칸은 원래보다 위아래로 크고(악센트 붙은 대문자), 줄의 자리보다 up만큼 위에서 그린다
--  images = 그림 id 하나 또는 여러 장(2026-12-06 S664 일본어 — 글자가 많아 판이 여러 장: 글자 k(0부터)는 k // perPage 번째 장)
local moreOf = {} -- [글꼴 규칙 표] = { map = { [글자 코드] = 차례 }, meta, images }
function exports.RegisterMore(key: string, meta, images: string | { string })
	local font = fonts[key]
	if not font then
		return
	end
	local map = {}
	for i, ch in meta.chars do
		map[utf8.codepoint(ch)] = i
	end
	moreOf[font] = { map = map, meta = meta, images = if type(images) == "table" then images else { images } }
end

-- 번체 중국어의 글자판(2026-12-30 S918 — 사용자 "대만, 싱가포르용 번체중국어로 게임 플레이할수있게해줘"): 상용한자 5,400여 자를 글씨마다 따로(대만의 글자 모양 — Fusion Pixel · GNU Unifont).
--  chars = 글자들을 이은 글 하나(다섯 글씨가 같은 차례) · set = { cellW, cellH, up, pad, cols, perPage, adv } · images = 그림들
--  HantWhen()이 참이면(중국어 화면 — boot가 단다) 한자와 중국어 부호를 여기서 먼저 찾는다. 꺼져 있으면 덧붙인 글자판(일본 모양)에 없는 글자만 여기서(다른 나라 말 화면에서도 대만 사람의 채팅 · 이름이 보이게)
exports.HantWhen = nil :: (() -> boolean)?
local function hantOn(): boolean
	return exports.HantWhen ~= nil and (exports.HantWhen :: any)() == true
end
local HANT = 1000000 -- glyphInfo가 돌려주는 번호: -(HANT + 차례)
local hantMap = nil :: { [number]: number }? -- [글자 코드] = 차례(1부터)
local hantOf = {} -- [글꼴 규칙 표] = { meta, images }
function exports.RegisterHant(chars: string, sets: { [string]: any })
	local map, i = {}, 0
	for _, code in utf8.codes(chars) do
		i += 1
		map[code] = i
	end
	hantMap = map
	for key, set in sets do
		local font = fonts[key]
		if font then
			hantOf[font] = set
		end
	end
end

local ZWSP = 0x200B -- 폭 없는 빈칸(태국어의 낱말 사이 — 줄을 바꿀 수 있는 자리 · 그리지 않는다)
local ZWSP_CH = utf8.char(ZWSP)

-- 태국어의 위아래 부호(2026-12-06 S663 — 공방 js/font.js shapeThai와 같은 규칙 · 자료 = lune kit.generated의 font.thai):
--  태국 글자(도트 글꼴 「Plain Pixel」, CC BY 4.0)의 부호는 폭이 0이고 앞 글자 위아래에 얹힌다(덧붙인 글자판의 ox만큼 왼쪽에서 그린다).
--  ① ำ 는 ํ + า 로 나누고 ํ 를 앞의 성조 부호보다 앞에 둔다 ② 윗부호 뒤의 윗부호는 앞 부호 위로(m2 - m1) ③ 높은 자음(ป ฝ ฟ ฬ) 위의 부호는 shift점 왼쪽으로
local marks = nil
function exports.SetMarks(rules)
	if not rules then
		marks = nil
		return
	end
	local function set(list)
		local s = {}
		for _, c in list do
			s[c] = true
		end
		return s
	end
	local function anchors(list)
		local t = {}
		for _, a in list do
			t[a[1]] = { a[2], a[3] }
		end
		return t
	end
	marks = {
		above = set(rules.above),
		below = set(rules.below),
		tones = set(rules.tones),
		tall = set(rules.tall),
		shift = rules.shift,
		am = rules.am,
		m1 = anchors(rules.m1),
		m2 = anchors(rules.m2),
	}
end

-- 한 줄의 글자들 + 부호를 옮길 만큼(dx · dy — dy는 위로 +). 태국 글자가 없는 줄은 옮길 것이 없다(nil)
local THAI_BYTES = "\xE0[\xB8\xB9]"
local function shapeLine(line: string): ({ number }, { number }?, { number }?)
	local codes = {}
	if not marks or not string.find(line, THAI_BYTES) then
		for _, c in utf8.codes(line) do
			table.insert(codes, c)
		end
		return codes, nil, nil
	end
	local am = marks.am
	for _, c in utf8.codes(line) do
		if c == am[1] then
			local j = #codes
			while j > 0 and marks.tones[codes[j]] do
				j -= 1
			end
			table.insert(codes, j + 1, am[2])
			table.insert(codes, am[3])
		else
			table.insert(codes, c)
		end
	end
	local dxs, dys = table.create(#codes, 0), table.create(#codes, 0)
	local base, prev = nil, nil
	for i, c in codes do
		if marks.above[c] or marks.below[c] then
			if marks.above[c] then
				local a, b = if prev then marks.m2[codes[prev]] else nil, marks.m1[c]
				if a and b then
					dxs[i] = dxs[prev] + a[1] - b[1]
					dys[i] = dys[prev] + a[2] - b[2]
				elseif base and marks.tall[base] then
					dxs[i] = marks.shift
				end
			end
			prev = i
		else
			base = c
			prev = nil
		end
	end
	return codes, dxs, dys
end

-- 줄과 줄 사이를 더 띄우는 만큼(boot가 단다 — 태국어 화면은 2: 위아래 부호가 윗줄 · 아랫줄에 묻히지 않게). 한 줄 글의 높이는 그대로
exports.LineExtra = nil :: (() -> number)?
local function lineExtra(): number
	return if exports.LineExtra then exports.LineExtra() else 0
end

-- 글자 → 글자판 번호(0부터)와 폭. 덧붙인 글자판의 글자는 음수(-차례)
local function glyphInfo(font, code: number): (number, number)
	if code == ZWSP then
		return 0, 0
	end
	local base = 95 + #font.extra
	if code >= 32 and code <= 126 then
		return code - 32, font.asciiAdv[code - 31]
	elseif code >= HANGUL_START and code <= HANGUL_END then
		return base + (JAMO_END - JAMO_START + 1) + (code - HANGUL_START), font.hangulAdv or font.cellW
	elseif code >= JAMO_START and code <= JAMO_END then
		return base + (code - JAMO_START), font.hangulAdv or font.cellW
	end
	local hi = if hantMap and code >= 0x2014 then hantMap[code] else nil -- 번체 중국어의 글자(2026-12-30 S918)
	local hant = if hi then hantOf[font] else nil
	if hant and hantOn() then
		return -(HANT + hi :: number), hant.meta.adv
	end
	for i, ch in font.extra do
		if utf8.codepoint(ch) == code then
			return 95 + i - 1, font.extraAdv[i]
		end
	end
	local more = moreOf[font]
	if more then
		local i = more.map[code]
		if i then
			return -i, more.meta.adv[i]
		end
	end
	if hant then
		return -(HANT + hi :: number), hant.meta.adv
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
	return w, n * font.line + (n - 1) * lineExtra()
end

-- 일본어의 줄머리 금칙 글자(줄 맨 앞에 오지 않는 것 — 공방 tools/lang_export.mjs NO_START와 같은 글자 중 일본 글자 · …)
local NO_START = {}
for _, c in utf8.codes("、。，．！？）」』】〕〉》ー・…ぁぃぅぇぉっゃゅょゎァィゥェォッャュョヮヵヶ々ゝゞ〜：；") do
	NO_START[c] = true
end

-- 중국어의 줄 바꿀 자리(2026-12-30 S918): 띄어쓰기가 없어 글자마다 바꿀 수 있다 — 한자 사이에 폭 없는 빈칸을 넣어 Wrap이 거기서 바꾸게 한다.
--  줄머리에 오지 않는 부호(，。」 …) 앞 · 줄끝에 오지 않는 부호(「（ …) 뒤에는 넣지 않는다 · 숫자와 영문(Lv.30 · +10%)은 나누지 않는다
local NO_END = {}
for _, c in utf8.codes("「『（【〈《") do
	NO_END[c] = true
end
local function isHan(c: number): boolean
	return (c >= 0x4E00 and c <= 0x9FFF) or (c >= 0x3001 and c <= 0x3011) or (c >= 0xFF01 and c <= 0xFF5E)
end
local HAN_BYTES = "[\xE3-\xE9\xEF][\x80-\xBF][\x80-\xBF]"
local function hanBreaks(word: string): string
	if not string.find(word, HAN_BYTES) or not hantOn() then
		return word
	end
	local out, prev = {}, nil
	for _, c in utf8.codes(word) do
		if prev and (isHan(prev) or isHan(c)) and not NO_START[c] and not NO_END[prev] and c ~= 0x25 and prev ~= 0x2B then -- (「%」 앞 · 「+」 뒤는 붙인다)
			table.insert(out, ZWSP_CH)
		end
		table.insert(out, utf8.char(c))
		prev = c
	end
	return table.concat(out)
end
exports.HanBreaks = hanBreaks

-- 폭에 맞춰 줄바꿈: 띄어쓰기에서 먼저 끊고, 한 낱말이 폭보다 길면 글자에서 끊는다(공방 js/font.js wrap과 같은 규칙).
function exports.Wrap(text: string, maxWidth: number, fontKey: string?, raw: boolean?): string
	local font = fonts[fontKey or "body"]
	text = clean(text, raw)
	local out = {}
	for para in (text .. "\n"):gmatch("(.-)\n") do
		local line = ""
		for word in (para .. " "):gmatch("(.-) ") do
			-- 태국어(2026-12-06 S663): 낱말 사이의 폭 없는 빈칸(U+200B — 공방 lang_export가 넣는다)에서도 줄을 바꾼다(빈칸 없이 잇는다)
			for pi, piece in string.split(hanBreaks(word), ZWSP_CH) do
				local joint = if pi == 1 then " " else ZWSP_CH
				local try = if line == "" then piece else line .. joint .. piece
				if lineWidth(font, try) <= maxWidth then
					line = try
				else
					if line ~= "" then
						table.insert(out, line)
					end
					line = ""
					for _, code in utf8.codes(piece) do
						local ch = utf8.char(code)
						if line ~= "" and lineWidth(font, line .. ch) > maxWidth then
							-- 줄머리 금칙(2026-12-06 S664 일본어): 、。」 · 작은 가나 · ー 같은 글자는 줄 맨 앞에 두지 않는다 — 앞 글자 하나를 같이 다음 줄로
							local last = utf8.offset(line, -1)
							if NO_START[code] and last and last > 1 then
								table.insert(out, string.sub(line, 1, last - 1))
								line = string.sub(line, last)
							else
								table.insert(out, line)
								line = ""
							end
						end
						line ..= ch
					end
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
		for word in string.gmatch((string.gsub(hanBreaks(text), "\xE2\x80\x8B", " ")), "%S+") do -- (태국어는 폭 없는 빈칸 U+200B도 낱말 사이 — Wrap이 거기서 줄을 바꾼다)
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

-- 칸에 들지 않는 한 줄 글은 사전의 짧은 말로(2026-12-06 S663 스페인어 · 태국어 — 「Reclamar」 46점이 단추 안 34점에 · 「Secundaria」 54점이 퀘스트 알리미의 표 26점에 들지 않았다):
--  사전에 「@short 한국어」가 있으면(공방 lang/parts/en_manual.json · 다른 말은 lang/loc) 그 말 · 없으면 그대로(끝을 「…」로).
--  한국어 화면은 바뀌지 않는다(바꾼 글이 처음 글과 같으면 찾지 않는다). text = 화면의 말로 바꾸기 전의 글 · fontKey = 실제로 그릴 글씨
--  여러 줄 칸(maxLines 2 이상)은 줄 수를 넘거나 한 낱말이 폭을 넘을 때(폰 「전체 메뉴」 칸의 두 줄 이름 「Cuenta Regresiva de Invierno」)
exports.SHORT = "@short "
local function overflows(font, fontKey: string?, shown: string, maxWidth: number, maxLines: number?): boolean
	if (maxLines or 1) == 1 then
		return lineWidth(font, (shown:gsub("\n", " "))) > maxWidth
	end
	for word in string.gmatch((string.gsub(shown, "\xE2\x80\x8B", " ")), "%S+") do
		if lineWidth(font, word) > maxWidth then
			return true
		end
	end
	if not maxLines then
		return false
	end
	local _, breaks = string.gsub(exports.Wrap(shown, maxWidth, fontKey, true), "\n", "")
	return breaks + 1 > maxLines
end
function exports.Shorten(text: string, maxWidth: number?, fontKey: string?, raw: boolean?, maxLines: number?): string
	if raw or not translator or not maxWidth or type(text) ~= "string" then
		return text
	end
	local font = fonts[fontKey or "body"]
	local shown = translator(text)
	if not font or shown == text or not overflows(font, fontKey, shown, maxWidth, maxLines or 1) then
		return text
	end
	local short = translator(exports.SHORT .. text)
	if string.find(short, exports.SHORT, 1, true) or string.find(short, "[\xEA-\xED][\x80-\xBF][\x80-\xBF]") then -- (사전에 없다 · 한글이 남았다)
		return text
	end
	return short
end

local Label = {}
Label.__index = Label
local live = setmetatable({}, { __mode = "k" }) -- 그려 둔 글들(언어를 바꾸면 모두 다시 그린다 — RefreshAll)

-- 그려 둔 글을 모두 다시 그린다(언어가 바뀌었다 — 2026-10-27)
function exports.RefreshAll()
	for label in live do
		if label.Frame and label.Frame.Parent then
			label:_render()
			if label.Placed then
				label.Placed() -- (가운데 · 오른쪽 맞춤: 바뀐 폭으로 다시 놓는다 — ui/ui.luau Ui.text · 2026-12-31 S922)
			end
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

-- 글자 칸 하나를 놓는다(2026-12-08 최적화): n번째 칸이 이미 있으면 그 칸을 다시 쓰고, 없으면 새로 만든다.
--  전에는 글이 바뀔 때마다 칸을 모두 지우고 새로 만들었다 — Studio에서 잰 값: 칸 하나를 만들고 붙이는 데 약 0.031ms · 지우는 데 약 0.018ms,
--  속성 하나를 바꾸는 데 약 0.0008ms. 숫자 하나가 바뀌는 글(남은 시간 · 체력 …)이 매번 칸 20개쯤을 새로 만들던 것을 속성만 바꾸게 한다.
--  다시 쓰는 칸에는 새로 만든 칸과 같은 값을 모두 다시 적는다(다른 코드가 바꿔 둔 투명도 · 층도 새 칸처럼 돌아간다).
local function putGlyph(self, n: number, image: string, rectX: number, rectY: number, cellW: number, cellH: number, px: number, py: number, color: Color3, hidden: boolean, z: number)
	local img = self._glyphs[n]
	local fresh = img == nil
	if fresh then
		img = Instance.new("ImageLabel")
		img.Name = "g"
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.ResampleMode = Enum.ResamplerMode.Pixelated
		self._glyphs[n] = img
	elseif img:GetAttribute("baseT") ~= nil then
		img:SetAttribute("baseT", nil) -- (mapName · originBanner가 서서히 나타나게 할 때 적어 두는 처음 투명도 — 새 칸에는 없다)
	end
	img.Image = image
	img.ImageRectOffset = Vector2.new(rectX, rectY)
	img.ImageRectSize = Vector2.new(cellW, cellH)
	img.Size = UDim2.fromOffset(cellW, cellH)
	img.Position = UDim2.fromOffset(px, py)
	img.ImageColor3 = color
	img.ImageTransparency = if hidden then 1 else 0
	img.ZIndex = z
	img.Visible = true
	if fresh then
		img.Parent = self.Frame -- (값을 다 적은 뒤에 붙인다)
	end
end

function Label:_render()
	local used = 0 -- 이번에 쓴 칸의 수(남는 칸은 끝에서 지운다)
	-- (2026-11-24) 제 글씨로 한 줄에 안 드는 영문은 AltFont로 — exports.Shrinks
	local fontKey = self._fontKey
	self.Shrunk = exports.Shrinks(self._text, self._maxWidth, self._maxLines, fontKey, self._altFontKey, self._raw)
	if self.Shrunk then
		fontKey = self._altFontKey
	end
	local font = fonts[fontKey]
	local pages = pagesOf[fontKey] or (townIds.FONT and townIds.FONT[fontKey]) or {}
	local source = self._text
	if self._maxWidth and self._maxLines then
		source = exports.Shorten(source, self._maxWidth, fontKey, self._raw, self._maxLines) -- (칸에 안 드는 글은 사전의 짧은 말 — 2026-12-06 S663)
	end
	local shown = clean(source, self._raw) -- (clean = 언어 · 깨진 글자 — 칸 제한이 없는 글도 지난다 · Raw면 언어는 그대로)
	if self._maxWidth then -- 칸 제한(MaxWidth · MaxLines)이 있으면 그 안에 들어가게 고친 글
		shown = exports.Fit(shown, self._maxWidth, self._maxLines, fontKey, self._raw)
	end
	local width, height = exports.Measure(shown, fontKey, self._raw)
	local lineH = self._line or (font.line + lineExtra()) -- 줄 간격(Line을 주면 그 값 — 말풍선처럼 줄 사이를 넓게 쓸 때 · 태국어는 줄 사이 + LineExtra)
	if self._line then
		local _, breaks = string.gsub(shown, "\n", "")
		height = (breaks + 1) * lineH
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
		local codes, dxs, dys = shapeLine(line) -- (태국어 부호의 자리 — S663)
		for ci, code in codes do
			local index, adv = glyphInfo(font, code)
			if index < 0 then -- 덧붙인 글자판의 글자(2026-12-06 S663)
				local more = if index <= -HANT then hantOf[font] else moreOf[font]
				local m = more.meta
				local k = -index - 1 - (if index <= -HANT then HANT else 0)
				local per = m.perPage or #m.chars
				local page, j = k // per, k % per -- (판이 여러 장 — S664)
				local gx = x + (if m.ox then m.ox[k + 1] or 0 else 0) + (if dxs then dxs[ci] else 0)
				local gy = y - (if dys then dys[ci] else 0)
				for _, layer in layers do
					used += 1
					putGlyph(self, used, more.images[page + 1] or "", (j % m.cols) * m.cellW, (j // m.cols) * m.cellH, m.cellW, m.cellH,
						gx + layer.dx - m.pad, gy + layer.dy - m.up - m.pad, layer.color, layer.z == 0 and self._shadowHidden == true, self._zIndex + layer.z)
				end
			elseif code ~= 32 and code ~= ZWSP then
				local page = index // font.perPage
				local k = index % font.perPage
				for _, layer in layers do
					used += 1
					putGlyph(self, used, pages[page + 1] or "", (k % font.cols) * font.cellW, (k // font.cols) * font.cellH, font.cellW, font.cellH,
						x + layer.dx - pad, y + layer.dy - pad, layer.color, layer.z == 0 and self._shadowHidden == true, self._zIndex + layer.z)
				end
			end
			x += adv
		end
		y += lineH
	end
	-- 남은 칸(앞의 글이 더 길었다)을 지운다
	for i = #self._glyphs, used + 1, -1 do
		self._glyphs[i]:Destroy()
		self._glyphs[i] = nil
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

-- 지금 그려 둔 글들 { [틀] = 원래 글 } — 디버그 AI의 손가락(client/lune/finger.luau)이 단추의 글을 읽는다(그림 글씨라 Roblox의 글 칸이 없다 · 2026-12-14 S746)
function exports.Texts(): { [Instance]: string }
	local out = {}
	for label in live do
		out[label.Frame] = label._text
	end
	return out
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
