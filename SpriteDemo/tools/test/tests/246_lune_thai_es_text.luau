-- 「달의 계승자」 — 스페인어 · 태국어 화면(2026-12-06 S663 사용자 "인게임 언어전환 태국어,스페인어 만들고, 스페인어쓰는 언어권 적용하면된다").
--  ① 언어 고르기: 로블록스의 언어가 스페인어(es-*) · 태국어(th-*)면 그 말 · 설정 창에서 고른 것이 먼저
--  ② 실제 사전(data/lang_es · lang_th.generated)이 영문 사전 위에 얹힌다(없는 글은 영문)
--  ③ 도트 글씨(client/modules/ui/pixelText.luau)의 태국어: 위아래 부호는 폭이 0이고 앞 글자 위아래에 놓인다 ·
--     성조 부호는 윗모음 위로 올라간다 · ำ 는 ํ + า 로 나뉘고 성조 부호가 ํ 위로 · 높은 자음(ป ฝ ฟ ฬ) 위 부호는 왼쪽으로 2점 ·
--     폭 없는 빈칸(U+200B)은 그리지 않고 줄을 바꿀 수 있는 자리 · 태국어 화면은 줄 사이가 2점 더
local Lang = req("ReplicatedStorage/shared/lune/lang")
eq(Lang.pick("th-th", nil), "th", "로블록스의 언어가 태국어면 태국어")
eq(Lang.pick("es-mx", nil), "es", "중남미 스페인어면 스페인어")
eq(Lang.pick("es-es", "auto"), "es", "자동 = 로블록스의 언어")
eq(Lang.pick("en-us", "th"), "th", "설정 창에서 고른 것이 먼저")
eq(Lang.pick("ja-jp", nil), "ja", "로블록스의 언어가 일본어면 일본어(S664)")
eq(Lang.pick("de-de", nil), "en", "못 그리는 말은 영문")

local Z = utf8.char(0x200B)
Lang.set("es")
eq(Lang.t("자동"), "Auto", "스페인어 사전")
eq(Lang.t("언어"), "Idioma", "스페인어 사전")
Lang.set("th")
eq((string.gsub(Lang.t("언어"), Z, "")), "ภาษา", "태국어 사전")
-- 일본어 사전(S664 — data/lang_ja.generated: 8,987줄 모두 · 줄을 바꿀 자리에 폭 없는 빈칸)
Lang.set("ja")
eq(Lang.t("자동"), "自動", "일본어 사전")
eq(Lang.t("장착"), "装備", "일본어 사전 — 장착 = 装備")
eq((string.gsub(Lang.t("내 캐릭터"), Z, "")), "自分のキャラ", "일본어 사전(빈칸을 빼면)")
eq(Lang.t("2차"), "2次", "숫자 자리도 일본어에")
Lang.set("ko")

local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local text = req("Client/ui/pixelText")
text.SetTranslator(nil)
local M = KIT.font.more.body
text.RegisterMore("body", M, "rbxassetid://1")
text.SetMarks(KIT.font.thai)

-- 폭: 부호는 폭이 없다(ต ั ้ ง ค ่ า = 6 · 0 · 0 · 6 · 6 · 0 · 6)
eq((text.Measure("ตั้งค่า", "body")), 24, "태국어 폭 — 부호는 0")
eq((text.Measure("น้ำ", "body")), 12, "ำ 는 한 글자 폭")
eq((text.Measure("กา" .. Z .. "กา", "body")), 24, "폭 없는 빈칸은 0")
eq(text.Wrap("กา" .. Z .. "กา", 15, "body"), "กา\nกา", "폭 없는 빈칸에서 줄을 바꾼다")
eq(text.Wrap("กา" .. Z .. "กา", 30, "body"), "กา" .. Z .. "กา", "들어가면 그대로 잇는다")

-- 줄 사이(태국어 화면 — boot의 LineExtra): 줄과 줄 사이에만 더하고 한 줄 글의 높이는 그대로
text.LineExtra = function()
	return 2
end
eq(select(2, text.Measure("ก", "body")), 14, "한 줄 글의 높이는 그대로")
eq(select(2, text.Measure("ก\nก\nก", "body")), 14 * 3 + 2 * 2, "줄 사이마다 2점 더")
text.LineExtra = nil

-- 그린 자리(점 — 글자 그림의 왼쪽 위): 덧붙인 글자판의 글자는 up만큼 위에서 · ox만큼 왼쪽에서
local function placed(s: string)
	local label = text.new(nil, { Text = s, Font = "body" })
	local out = {}
	for _, g in label._glyphs do
		table.insert(out, { g.Position.X.Offset, g.Position.Y.Offset })
	end
	return out
end
local up = M.up
local p = placed("ตั้ง") -- ต ั ้ ง
eq(#p, 4, "ตั้ง = 네 글자")
eq(p[1][1], 0, "ต")
eq(p[2][1], 0, "ั 는 앞 글자 위(폭 6 - 6)")
eq(p[2][2], -up, "ั 는 제자리 높이")
eq(p[3][1], 1, "้ 는 앞 글자 위(폭 6 - 5)")
eq(p[3][2], -up - 4, "้ 는 ั 위로 4점(ั 의 윗선 11 - 성조의 자리 7)")
eq(p[4][1], 6, "ง")

p = placed("น้ำ") -- น ํ ้ า (ำ 를 나누고 ํ 를 성조 앞에)
eq(#p, 4, "น้ำ = น ํ ้ า")
eq(p[2][2], -up, "ํ 는 제자리")
eq(p[3][2], -up - 4, "้ 는 ํ 위로 4점")
eq(p[4][1], 6, "า 는 다음 칸")

p = placed("ปี") -- 높은 자음 위의 부호는 왼쪽으로 2점
eq(p[2][1], 6 - 5 - 2, "ปี 의 ี 는 ป 의 기둥을 비켜 왼쪽으로 2점")
p = placed("กี")
eq(p[2][1], 6 - 5, "กี 의 ี 는 제자리")

p = placed("á")
eq(p[1][2], -up, "스페인어 글자는 up만큼 위에서(악센트 자리)")

-- 설정 창의 언어 단추 여섯(자동 · 한국어 · English · Español · ไทย · 日本語 — S664)이 창 폭에 들고, 이름이 단추 안(폭 - 6 · 높이 22 단추라 작은 글씨)에 든다 · 태국어 화면의 글꼴 출처 줄이 한 줄에 든다
text.Register("small", KIT.font.small, {}) -- (the game registers the small font at boot — client/lune/ui/ui.luau)
text.RegisterMore("small", KIT.font.more.small, "")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local S = Layout.SOUND
local G = S.lang
eq(#G.choices, 7, "언어 단추 일곱(번체 중국어 — 2026-12-30 S918)")
local sumW = -(G.btnGap or 8)
for _, def in G.choices do
	sumW += (def[3] or G.btnW) + (G.btnGap or 8)
end
expect(sumW <= S.w, "언어 단추가 창 폭에 든다 — " .. sumW)
for _, def in G.choices do
	expect(text.Measure(def[2], "small", true) <= (def[3] or G.btnW) - 6, "단추 안에 든다: " .. def[2])
	expect(not string.find(text.Fit(def[2], (def[3] or G.btnW) - 6, 1, "small", true), "?", 1, true), "글자판에 있는 글자: " .. def[2])
end
expect(type(G.credit) == "string" and text.Measure(G.credit, "small", true) <= S.w, "태국 글자 글꼴의 출처가 한 줄에 든다")

-- 칸에 들지 않는 글은 사전의 짧은 말(「@short 한국어」 — pixelText.Shorten · 2026-12-06 S663): 스페인어 「Rechazar」 47점 > 단추 안 40점 → 「Negar」
text.SetTranslator(Lang.t)
Lang.set("es")
eq(text.Shorten("거절", 40, "small"), "Negar", "단추에 안 들면 짧은 말")
eq(text.Shorten("거절", 60, "small"), "거절", "들면 그대로(화면의 말로는 그리면서 바꾼다)")
eq(text.Shorten("부탁", 26, "small"), "Sec.", "퀘스트 알리미의 표(26점)")
eq(text.Shorten("겨울 카운트다운", 70, "small", nil, 2), "Conteo de Invierno", "두 줄 칸: 한 낱말이 폭을 넘으면 짧은 말")
eq(text.Shorten("겨울 카운트다운", 200, "small", nil, 2), "겨울 카운트다운", "두 줄에 들면 그대로")
eq(text.Shorten("수련 인형", 10, "small"), "수련 인형", "짧은 말이 없으면 그대로(끝을 …로)")
local tag = text.new(nil, { Text = "부탁", Font = "small", MaxWidth = 26, MaxLines = 1 })
eq(tag.Width, (text.Measure("Sec.", "small", true)), "그린 글 = 짧은 말")
Lang.set("th")
eq(text.Shorten("일일", 26, "small"), "วัน", "태국어도 같은 사전")
Lang.set("ko")
eq(text.Shorten("거절", 1, "small"), "거절", "한국어 화면은 짧은 말을 찾지 않는다")
text.SetTranslator(nil)

-- 일본어(2026-12-06 S664 사용자 "일본판 제목,썸네일이랑 인게임언어 해줄래?"): 가나 · 한자는 갈무리 글자(덧붙인 글자판 — 한 글자 = 한글 한 글자 폭)
text.RegisterMore("body", KIT.font.more.body, { "rbxassetid://1" })
eq((text.Measure("日本語", "body", true)), 36, "일본 글자 = 12점(한글과 같은 폭)")
eq((text.Measure("あア、。ー", "body", true)), 60, "가나 · 일본어 기호도 12점")
eq((text.Measure("日本語", "small", true)), 30, "작은 글씨는 10점")
-- 줄은 폭 없는 빈칸(공방 lang_export가 문절 사이에 넣는다)에서 바꾸고 · 한 덩이가 칸보다 길면 글자에서
eq(text.Wrap("月コインが" .. Z .. "足りません。", 72, "body", true), "月コインが\n足りません。", "일본어는 폭 없는 빈칸에서 줄을 바꾼다")
eq(text.Wrap("足りません。", 60, "body", true), "足りませ\nん。", "줄머리 금칙: 「。」는 줄 맨 앞에 두지 않는다(앞 글자와 같이 내린다)")
eq(text.Wrap("ちょっと", 24, "body", true), "ち\nょっ\nと", "작은 가나도 줄 맨 앞에 두지 않는다")
eq(text.Wrap("月コインが" .. Z .. "足りません。", 200, "body", true), "月コインが" .. Z .. "足りません。", "들어가면 그대로")
eq(text.Wrap("ありがとうございます", 60, "body", true), "ありがとう\nございます", "빈칸이 없으면 글자에서")
-- 덧붙인 글자판이 여러 장(제목 글씨는 일본어 한자가 많아 두 장 — 글자 k는 k // perPage 번째 장)
local T = KIT.font.more.title
expect(#T.files >= 2 and T.perPage < #T.chars, "제목 글씨의 덧붙인 글자판은 여러 장")
text.RegisterMore("title", T, { "rbxassetid://11", "rbxassetid://22" })
local function imageOf(ch: string, font: string)
	local label = text.new(nil, { Text = ch, Font = font })
	return label._glyphs[1] and label._glyphs[1].Image, label._glyphs[1] and label._glyphs[1].ImageRectOffset
end
local first, last = T.chars[1], T.chars[#T.chars]
eq((imageOf(first, "title")), "rbxassetid://11", "앞 글자는 첫 장")
local img, off = imageOf(last, "title")
local k = #T.chars - 1
eq(img, "rbxassetid://" .. (if k // T.perPage == 0 then "11" else "22"), "뒤 글자는 제 장")
eq(off.Y, ((k % T.perPage) // T.cols) * T.cellH, "장 안의 줄")
eq(off.X, ((k % T.perPage) % T.cols) * T.cellW, "장 안의 칸")

-- 귀환 주문서의 설명 글(2026-12-07 S667 — 「보스와 싸우는 중에는」을 더해 길어졌다): 아이템 상세 판의 알림 글 칸(속 폭 · 작은 글씨)에
--  한국어는 두 줄(시험 15) · 다른 말은 세 줄(client/lune/ui/itemDetail.luau — 한국어가 아니면 한 줄 더) 안에 든다. 스페인어는 「durante un combate contra un jefe」로는 네 줄이라 「contra un jefe」
do
	local GOODS = req("ReplicatedStorage/shared/lune/data/items.generated").GOODS
	local desc
	for _, g in GOODS do
		if g.id == "scroll_return" then
			desc = g.text
		end
	end
	expect(type(desc) == "string" and string.find(desc, "보스와 싸우는 중에는", 1, true) ~= nil, "귀환 주문서의 설명에 보스전")
	local inner, lines = Layout.detailInner(), Layout.DETAIL.noteLines
	for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(code)
		local t = if code == "ko" then desc else Lang.t(desc)
		expect(code == "ko" or t ~= desc, code .. ": 귀환 주문서의 설명이 옮겨져 있다")
		local n = #string.split(text.Wrap(t, inner, "small", true), "\n")
		local most = if code == "ko" then lines else lines + 1
		expect(n <= most, ("%s: 귀환 주문서의 설명이 상세 판에 %d줄(%d줄까지)"):format(code, n, most))
	end
	Lang.set("ko")
end

-- 계승의 값 줄(2026-12-13 S737): 어느 값 · 어느 말이든 값 칸(coinWindow — 300 - 21 - 68 - 8 = 203점)에 든다
do
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	local IN = req("ReplicatedStorage/shared/lune/data/items.generated").BOSSCOIN.inherit
	for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(code)
		local worst, at = 0, ""
		for _, row in IN.money.star do
			for _, mul in IN.money.stage do
				for _, have in { 9999999, 88888888, 103961187, 888888888, 8888888888 } do
					local t = Lang.t(Format.fill(IN.words.cost, { n = Format.short(math.floor(row[2] * mul + 0.5)), have = Format.short(have) }))
					local w = text.Measure(t, "small", true)
					if w > worst then
						worst, at = w, t
					end
				end
			end
		end
		expect(worst > 0 and worst <= 203, ("%s: 계승 값 줄 %d점 「%s」"):format(code, worst, at))
	end
	Lang.set("ko")
end

-- 하우스 꾸미기 창(2026-12-22 S842 — client/lune/ui/decorWindow.luau)의 글이 다섯 말 모두 제 칸에 든다(진짜 글꼴의 폭):
--  줄의 단추(폭 50 · 높이 24 = 작은 글씨 · 안 44) 「놓기 · 옮기기 · 거두기」 · 아래 단추 둘(반 폭 118 · 큰 글씨 · 안 112) · 안내(두 줄 · 240) · 수 한 줄 · 목록의 갈래와 안내(234) · 의자 이름(단추 하나 = 150 · 둘 = 96) · 아래 상태 글(두 줄 · 240)
do
	local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
	local CH = req("ReplicatedStorage/shared/lune/data/chair.generated")
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	local W, WHY, RULE = UI.guild.words, UI.guild.why, UI.guild.rule
	text.Register("body", KIT.font.body, {})
	local function lines(t: string, w: number): number
		return select(2, string.gsub(text.Wrap(t, w, "small", true), "\n", "")) + 1
	end
	for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(code)
		for _, k in { "decorPut", "decorMove", "decorOff" } do
			local t = Lang.t(W[k])
			expect(text.Measure(t, "small", true) <= 44, ("%s: 줄의 단추 「%s」 %d점 <= 44"):format(code, t, (text.Measure(t, "small", true))))
		end
		for _, k in { "decorHere", "decorCancel" } do
			local t = Lang.t(W[k])
			expect(text.Measure(t, "body", true) <= 112, ("%s: 아래 단추 「%s」 %d점 <= 112"):format(code, t, (text.Measure(t, "body", true))))
		end
		expect(lines(Lang.t(W.decorHint), 240) <= 2, ("%s: 안내가 두 줄에 든다 — %s"):format(code, text.Wrap(Lang.t(W.decorHint), 240, "small", true)))
		local count = Lang.t(Format.fill(W.decorCount, { n = RULE.chairMax, max = RULE.chairMax, m = RULE.chairPer, per = RULE.chairPer }))
		expect(text.Measure(count, "small", true) <= 240 and not Lang.hasHangul(if code == "ko" then "" else count), ("%s: 수 한 줄 「%s」 %d점"):format(code, count, (text.Measure(count, "small", true))))
		for _, k in { "decorPlaced", "decorOwned", "decorNoPlaced", "decorNone", "decorAll" } do
			local t = Lang.t(W[k])
			expect(text.Measure(t, "small", true) <= 234, ("%s: 목록의 글 「%s」"):format(code, t))
		end
		-- 의자 이름: 단추 둘 곁(96) · 하나 곁(150) 어느 쪽이든 두 줄 안에 든다(창이 한 줄에 안 들면 두 줄로 적는다 — DecorWindow.nameW: 그 두 수는 시험 185가 본다)
		local worst, at = 0, ""
		for _, q in CH.list do
			local t = Lang.t(q.name)
			local w = lines(t, 96)
			if w > worst then
				worst, at = w, t
			end
			expect(lines(t, 150) <= 2, ("%s: 의자 이름이 150점 두 줄에 든다 — %s"):format(code, t))
			local held = Lang.t(Format.fill(W.decorHold, { name = q.name }))
			expect(lines(held, 240) <= 2 and (code == "ko" or not Lang.hasHangul(held)), ("%s: 든 의자의 글이 두 줄에 든다 — %s"):format(code, held))
		end
		-- 두 줄 이름의 높이: 위 2점에서 시작해 줄(30) 안 · 길드원의 의자 줄(42)에서는 「누구의 것」(위 28점) 위에서 끝난다
		local h2 = select(2, text.Measure(Lang.t("가") .. "\n" .. Lang.t("가"), "small", true))
		local h1 = select(2, text.Measure(Lang.t("가"), "small", true))
		expect(2 + h2 <= 28 and 28 + h1 <= 42, ("%s: 두 줄 이름의 높이 %d · 한 줄 %d"):format(code, h2, h1))
		expect(worst > 0 and worst <= 2, ("%s: 의자 이름이 96점 두 줄에 든다 — 가장 긴 것 「%s」 %d줄"):format(code, at, worst))
		for _, t in { W.decorOut, W.chairPutNote, W.chairMovedNote, W.chairOffNote, WHY.chairSpot, WHY.chairDoor, WHY.chairSame, WHY.chairHave, WHY.chairHouse, WHY.chairNone, WHY.chairFull,
			(string.gsub(WHY.chairPer, "{n}", tostring(RULE.chairPer))) } do
			local out = Lang.t(t)
			expect(lines(out, 240) <= 2 and (code == "ko" or not Lang.hasHangul(out)), ("%s: 아래 상태 글이 두 줄에 든다 — %s"):format(code, out))
		end
	end
	Lang.set("ko")
end
