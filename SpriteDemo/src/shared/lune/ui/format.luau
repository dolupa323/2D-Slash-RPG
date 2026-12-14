-- 화면에 적는 숫자와 글의 꼴 — 칸의 폭에 맞춰 고른다(글씨는 칸을 넘지 않는다). 화면과 상관없는 셈이라 테스트가 직접 돌린다.
--  measure(text) = 그 글의 폭(도트)을 재는 함수 — 게임에서는 pixelText.Measure.
local F = {}

-- 체력 칸 안의 자리: 레벨 글의 폭(Lv.150까지 들어가게) — 나머지가 체력 글의 폭이다
F.LEVEL_W = 48
F.LEVEL_GAP = 6

-- 큰 수를 짧게: 12,345 → 1.2만 · 123,456,789 → 1.2억
function F.short(n: number): string
	local function one(v: number, unit: string): string
		local s = string.format("%.1f", v)
		if s:sub(-2) == ".0" or #s >= 5 then
			s = string.format("%d", math.floor(v + 0.5))
		end
		return s .. unit
	end
	-- 영문 화면(2026-10-27 — shared/lune/lang.luau): 만 · 억 대신 K · M · B(천 · 백만 · 십억 — 1.2만 → 12K). 서버는 늘 한국어 · 스페인어 · 태국어도(2026-12-06 S663)
	--  (2026-12-14 S756) 반올림하면 다음 단위가 되는 수는 다음 단위로: 999,950 → 「1M」(전에는 「1000K」) · 99,995,000 → 「1억」(전에는 「10000만」)
	local lang = script.Parent.Parent:FindFirstChild("lang")
	if lang and require(lang :: any).code ~= "ko" then
		if n >= 999.5e6 then
			return one(n / 1e9, "B")
		elseif n >= 999.5e3 then
			return one(n / 1e6, "M")
		elseif n >= 1e4 then
			return one(n / 1e3, "K")
		end
		return tostring(math.floor(n + 0.5))
	end
	if n >= 9999.5e4 then
		return one(n / 1e8, "억")
	elseif n >= 1e4 then
		return one(n / 1e4, "만")
	end
	return tostring(math.floor(n + 0.5))
end

-- 줄이지 않은 수에 세 자리마다 쉼표: 1234567 -> 1,234,567 (경매장의 값 - 줄여 적으면 값을 견줄 수 없다)
function F.comma(n: number): string
	local s = string.format("%d", math.floor(n + 0.5))
	local out = string.reverse((string.gsub(string.reverse(s), "(%d%d%d)", "%1,")))
	return (string.gsub(out, "^,", ""))
end

-- 전투력의 글(2026-12-10 S708 — 사용자 "전투력이라는 지표가 제대로 동작하지않고"): 백만 아래는 끝자리까지 쉼표로(57,356 — 그 전 「5.7만」은 천 아래가 바뀌어도 그대로였다) ·
--  백만부터는 짧게(장비 창 능력치 표의 칸 78점에 「9,999,999」가 들지 않는다 — Lv.170 · 17성 보통 차림이 6만쯤이라 한참 뒤의 일)
function F.power(n: number): string
	return if n < 1e6 then F.comma(n) else F.short(n)
end

-- 체력 글: "지금/최대"가 들어가면 그대로, 안 들어가면 짧게, 그래도 안 들어가면 지금 것만
--  보호막이 있으면 "지금+보호막/최대"(2026-12-10 — 「1,200+300/2,000」의 꼴: 쉼표 없이 「1200+300/2000」 · 안 들어가면 짧게 · 그래도 안 들어가면 "지금+보호막")
function F.hp(cur: number, max: number, width: number, measure: (string) -> number, shield: number?): string
	local sh = math.floor((shield or 0) + 0.5)
	if sh > 0 then
		local withShield = { ("%d+%d/%d"):format(cur, sh, max), F.short(cur) .. "+" .. F.short(sh) .. "/" .. F.short(max), F.short(cur) .. "+" .. F.short(sh) }
		for _, t in withShield do
			if measure(t) <= width then
				return t
			end
		end
	end
	local full = ("%d/%d"):format(cur, max)
	if measure(full) <= width then
		return full
	end
	local short = F.short(cur) .. "/" .. F.short(max)
	if measure(short) <= width then
		return short
	end
	return F.short(cur)
end

-- 키 이름을 화면에 적는 꼴
local KEYNAME = {
	LeftShift = "Shift", RightShift = "Shift", LeftControl = "Ctrl", RightControl = "Ctrl", LeftAlt = "Alt", RightAlt = "Alt", Space = "Space",
	Left = "←", Right = "→", Up = "↑", Down = "↓", Return = "Enter", Backspace = "Back", Backquote = "`", Minus = "-", Equals = "=",
	LeftBracket = "[", RightBracket = "]", Semicolon = ";", Quote = "'", Comma = ",", Period = ".", Slash = "/", BackSlash = "\\",
	Zero = "0", One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9",
}
function F.key(name: string): string
	return KEYNAME[name] or name
end

-- 주민의 말풍선(화면 틀의 고운 격자의 점): 말은 본문 글씨로 폭 textW에 lines줄까지. 말풍선은 그 주민 머리 위에 뜬다(얼굴 칸 · 이름표를 따로 두지 않는다 — 산나비처럼).
--  padX · padY = 글 둘레의 여백 · tail = 꼬리의 높이 · up = 머리 위로 띄우는 높이(게임의 도트). 값은 공방 js/lune/design/ui.js의 BUBBLE(시험 탭과 같은 값)
F.BUBBLE = require(script.Parent.Parent.data["ui.generated"]).bubble

-- 대화창(2026-10-14 — 사용자: 혼잣말만 말풍선, 말을 걸면 "일반 도트 게임처럼 … 대화창이떠서" · 둘째 판: 게임 UI의 색 · 한 글자씩 · 초상화 없음 · 좁게 · 모바일도):
--  화면 아래 가운데의 어두운 판. 대사는 본문 글씨로 폭 (w - padX x 2)에 lines줄까지, cps자/초로 한 글자씩. 값은 공방 js/lune/design/ui.js의 DIALOG(시험 탭과 같은 값)
local UIG = require(script.Parent.Parent.data["ui.generated"])
F.DIALOG = UIG.dialog
F.DIALOG_TEXT_W = UIG.dialog.w - UIG.dialog.padX * 2
F.IDLE = UIG.idle -- 주민의 혼잣말(머리 위 말풍선): near 점 안 · gap초마다 · show초 동안
F.TALK_KEYS = UIG.talkKeys -- 대사 속에서 칠할 낱말(몬스터 · 물건 · 곳 · 사람 — 긴 것부터)

-- 대사 속 강조 낱말의 자리: 바이트 자리 → true(그 낱말의 모든 바이트). 긴 낱말부터 찾는다(「수습 검병」 안의 「검병」이 따로 칠해지지 않게 — 결과는 같다)
function F.keyMarks(text: string, keys: { string }?): { [number]: boolean }
	local marks = {}
	for _, key in keys or F.TALK_KEYS do
		local init = 1
		while true do
			local a, b = string.find(text, key, init, true)
			if not a then
				break
			end
			for i = a, b do
				marks[i] = true
			end
			init = b + 1
		end
	end
	return marks
end

-- 줄마다의 조각: lines = 이미 폭에 맞춰 바꾼 줄들(pixelText.Fit의 결과를 줄바꿈으로 나눈 것) · 원문 text에서 각 줄의 자리를 찾아 강조 여부가 같은 글자끼리 묶는다.
--  shown = 앞에서부터 보일 글자 수(한 글자씩 — 줄을 넘어 센다). 돌려주는 것 = { { { t = 글, key = 강조인가 }, … }, … }(줄마다)
function F.talkSegments(text: string, lines: { string }, shown: number?, keys: { string }?): { { { t: string, key: boolean } } }
	local marks = F.keyMarks(text, keys)
	local out, cursor, left = {}, 1, shown or math.huge
	for _, ln in lines do
		local segs = {}
		local bare = string.gsub(ln, "…$", "")
		local at = string.find(text, bare, cursor, true)
		if at then
			cursor = at + #bare
		end
		for pos, code in utf8.codes(ln) do
			if left <= 0 then
				break
			end
			left -= 1
			local ch = utf8.char(code)
			local key = at ~= nil and pos <= #bare and marks[at + pos - 1] == true
			local last = segs[#segs]
			if last and last.key == key then
				last.t ..= ch
			else
				table.insert(segs, { t = ch, key = key })
			end
		end
		table.insert(out, segs)
	end
	return out
end

-- 칸 위의 키 딱지에 적는 키 이름(작은 글씨): 다섯 글자까지 — 긴 이름은 줄임말로
local CAP = { PageUp = "PgUp", PageDown = "PgDn", CapsLock = "Caps", Insert = "Ins", Delete = "Del", Escape = "Esc", NEnter = "NEnt" }
function F.keyShort(name: string): string
	local text = F.key(name)
	local pad = string.match(text, "^Keypad(.+)$")
	if pad then
		text = "N" .. F.key(pad)
	end
	text = CAP[text] or text
	local out, n = "", 0
	for _, code in utf8.codes(text) do
		n += 1
		if n > 5 then
			break
		end
		out ..= utf8.char(code)
	end
	return out
end

-- 이름표에 적는 이름. 도트 글꼴에 있는 글자(한글 · 영문 · 숫자 · 몇 가지 기호 · 일본어 가나와 글꼴에 있는 한자)로만 된 이름은 그대로, 다른 글자가 섞였으면 대신할 이름(로블록스 아이디)을 쓴다.
--  길면 max글자에서 자른다.
local OK_EXTRA = { ["·"] = true, ["★"] = true, ["♥"] = true }
function F.safeName(display: any, fallback: string, max: number?): string
	local name = if typeof(display) == "string" and #display > 0 then display else fallback
	local NameChars = require(game:GetService("ReplicatedStorage").shared.lune.sim.nameChars) -- 일본어(가나 · 글꼴에 있는 한자)도 글꼴에 있다(2026-12-07 S666)
	local ok = pcall(function()
		for _, code in utf8.codes(name) do
			local fine = (code >= 32 and code <= 126) or (code >= 0xAC00 and code <= 0xD7A3) or (code >= 0x3131 and code <= 0x3163) or OK_EXTRA[utf8.char(code)] or NameChars.isJa(code)
			assert(fine)
		end
	end)
	if not ok then
		name = fallback
	end
	local out, n = "", 0
	for _, code in utf8.codes(name) do
		n += 1
		if n > (max or 12) then
			break
		end
		out ..= utf8.char(code)
	end
	return out
end

-- 좁은 칸에 적는 키 이름: 다 들어가면 그대로, 아니면 줄임말, 그래도 안 되면 들어가는 만큼만(적어도 한 글자)
local SHORT = { Space = "Spc", Shift = "Sft", Ctrl = "Ctl", Enter = "Ent", Back = "Bk", Alt = "Alt" }
function F.fitKey(name: string, width: number, measure: (string) -> number): string
	local text = F.key(name)
	if measure(text) <= width then
		return text
	end
	local short = SHORT[text]
	if short and measure(short) <= width then
		return short
	end
	local out = ""
	for _, code in utf8.codes(text) do
		local try = out .. utf8.char(code)
		if out ~= "" and measure(try) > width then
			break
		end
		out = try
	end
	return out
end

-- 스킬 칸 · 메뉴 단추의 귀퉁이에 아주 작은 글씨(3x5 — 영문 대문자 · 숫자 · 몇 가지 기호)로 적는 키 이름. 네 글자까지.
--  화살표는 그 글씨의 < > ^ ~ 자리에 그려져 있다. 그 글씨에 없는 글자는 뺀다.
local MICRO = { Shift = "SHFT", Ctrl = "CTRL", Space = "SPC", Enter = "ENT", Back = "BACK", Alt = "ALT", Tab = "TAB", ["←"] = "<", ["→"] = ">", ["↑"] = "^", ["↓"] = "~" }
F.MICRO_CHARS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ+-/%.,:!?<>^~[];'\\=`*"
function F.keyMicro(name: string): string
	local text = F.key(name)
	if MICRO[text] then
		return MICRO[text]
	end
	local out = ""
	for i = 1, #text do
		local ch = string.upper(text:sub(i, i))
		if #out < 4 and string.find(F.MICRO_CHARS, ch, 1, true) then
			out ..= ch
		end
	end
	return out
end

-- 한 줄에 나란히 놓는 칸들의 폭: 저마다 글이 들어갈 만큼(min 이상) 잡고, 남는 폭은 고루 나눈다. 다 못 들어가면 nil.
function F.split(total: number, gap: number, needs: { number }, min: number): { number }?
	local n = #needs
	local widths, sum = {}, 0
	for i, need in needs do
		widths[i] = math.max(min, need)
		sum += widths[i]
	end
	local left = total - gap * (n - 1) - sum
	if left < 0 then
		return nil
	end
	local each = math.floor(left / n)
	for i = 1, n do
		widths[i] += each
	end
	return widths
end

-- ---------- 능력치의 설명 · 스킬 창의 글 ----------  글은 공방 js/lune/design/ui.js의 STATTIP · SKILLWORDS(data/ui.generated.luau의 statTip · skillWords)
-- 글 속의 {이름}을 o의 값으로 채운다
function F.fill(text: string, o): string
	return (text:gsub("{(%w+)}", function(k)
		local v = o[k]
		return if v == nil then "" else tostring(v)
	end))
end

-- 오르는 값을 적는 법: 100부터는 정수 · 10부터는 소수 한 자리 · 그 아래는 소수 두 자리
function F.gain(v: number): string
	if v >= 100 then
		return tostring(math.floor(v + 0.5))
	elseif v >= 10 then
		return ("%.1f"):format(v)
	end
	return ("%.2f"):format(v)
end

-- 능력치 하나의 설명(능력치 창에서 마우스를 올렸을 때): { kind(main 주 · sub 부 · none 이 직업은 안 쓴다 · hp 체력), title(능력치 이름), tag, lines }
--  사용자 2026-10-07: "능력치에 각각 스텟별로 마우스 올리면 호버로 스텟 효과를 보여줘야합니다. 뭔지알고 스텟을찍으라는건지"
--  그 직업에게 무엇을 해 주는지와, 지금 레벨에서 1점에 얼마가 오르는지를 실제 숫자로 적는다(공방 js/lune/ui/paint.js의 statTip과 같은 글 — 테스트 14가 맞춰 본다)
--  atk = 1점의 값을 셈할 공격력(지금의 공격력 x 데미지 x 최종 데미지 — 2026-10-15 · 안 주면 그 레벨의 기준 무기)
--  spec = 내 스펙(서버의 Hero.specView — 2026-12-10 S708): 「1점 찍으면 전투력 +n」(전투력 = 버프를 뺀 스탯 공격력 x 크리티컬의 기댓값 — 창 아래의 전투력이 오르는 만큼).
--   사용자 "스탯공격력이라고 되어있어서 전투력을 말하는건지?" — 그 전에는 스탯 공격력(버프까지)만 적어 창 아래 전투력의 오름과 맞지 않았다. 없으면 그 레벨의 기준 무기 · 기본 크리티컬로
function F.statTip(class: string, id: string, level: number, atk: number?, spec: any?)
	local N = require(script.Parent.Parent.config.numbers)
	local CLASSES = require(script.Parent.Parent.data["classes.generated"])
	local TIP = require(script.Parent.Parent.data["ui.generated"]).statTip
	local STATS = N.data.STATS
	local SPEC = N.data.SPEC
	local pair = STATS.classes[class]
	local kind = if id == "hp" then "hp" elseif id == pair[1] then "main" elseif id == pair[2] then "sub" else "none"
	local gain = N.statGain(class, level, atk)
	local cpGain = if typeof(spec) == "table" and typeof(spec.atk) == "number" and typeof(spec.k) == "number"
		then N.statGain(class, level, spec.atk * spec.k)
		else N.statGain(class, level, nil)
	local cpK = if typeof(spec) == "table" and typeof(spec.k) == "number" then 1 else 1 + SPEC.crit.chance / 100 * (SPEC.crit.mul - 1)
	local users = {}
	for _, c in TIP.order do
		local q = STATS.classes[c]
		if q[1] == id or q[2] == id then
			table.insert(users, ("%s(%s)"):format(CLASSES.classes[c].name, if q[1] == id then TIP.marks.main else TIP.marks.sub))
		end
	end
	local o = {
		class = CLASSES.classes[class].name,
		main = STATS.names[pair[1]],
		ratio = STATS.mainW / STATS.subW,
		power = F.gain(if kind == "main" then gain.main else gain.sub),
		cp = F.gain((if kind == "main" then cpGain.main else cpGain.sub) * cpK),
		hp = F.gain(gain.hp * (if typeof(spec) == "table" and typeof(spec.hpK) == "number" then spec.hpK else 1)), -- 최대 체력의 배수(액시온의 묵직한 몸 · 장비 추가 옵션의 체력 % — S722: 전에는 빼고 적어 실제로 오르는 것보다 작았다)
		users = table.concat(users, " · "),
	}
	local lines = {}
	for i, text in TIP[kind].lines do
		lines[i] = F.fill(text, o)
	end
	return { kind = kind, title = STATS.names[id], tag = TIP[kind].tag, lines = lines }
end

-- 「이름 수」 꼴의 글을 폭에 맞춘다(2026-11-24 — 영문: 제작 재료 「Dark Crystal Ore 9999/10」이 칸을 넘어 뒤의 수가 잘렸다).
--  넘치면 앞(이름)의 끝을 …로 줄이고 맨 뒤 낱말(수)은 남긴다. shown = 화면의 말로 이미 바꾼 글 · measure = 글의 폭을 재는 함수. 안 넘치면 그대로
function F.fitTail(shown: string, width: number, measure: (string) -> number): string
	if measure(shown) <= width then
		return shown
	end
	local head, tail = string.match(shown, "^(.-) (%S+)$")
	if not head or head == "" then
		return shown
	end
	local room = width - measure(" " .. tail)
	local cut = head
	while #cut > 1 and measure(cut .. "…") > room do
		local at = utf8.offset(cut, -1)
		cut = string.sub(cut, 1, (at or #cut) - 1)
	end
	return (string.gsub(cut, "[ \t]+$", "")) .. "… " .. tail
end

return F
