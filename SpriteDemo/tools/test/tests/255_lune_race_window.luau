-- 루돌프 레이싱의 창(client ui/raceWindow.luau · 공방 js/lune/design/winter.js의 WINTER.xmas.race.win) — 이벤트 창의 배너 「루돌프 레이싱」 → 이 창(12월 8일 ~ 1월 27일).
--  2026-12-09 S686 사용자 "그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어": 「참가」(줄) → 「달리기」(혼자 달리는 판 — client/lune/raceView.luau)
--  ① 창이 폰의 틀에 든다 · 그림 띠(썰매 · 눈사람 · 당근 · 선물 상자)와 글이 겹치지 않는다 ② 제목 · 기간 · D-n · 규칙 넷(조작 · 아이템 · 보상 · 칭호의 내 수)
--  ③ 오늘의 기록(점수 · 이름은 옮기지 않는다 · 없으면 「아직 기록이 없다」) ④ 「달리기」 → 서버(start) · 못 열면 까닭 한 줄 · 닫힘
--  ⑤ 글이 칸에 든다(한국어 · 영문 — 영문 화면에 한글은 사람 이름뿐) ⑥ 창을 닫으면 멈춘다
local WN = req("ReplicatedStorage/shared/lune/data/winter.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local Race = req("ReplicatedStorage/shared/lune/sim/race")
local EventTab = req("ReplicatedStorage/shared/lune/sim/eventTab")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
pixelText.Register("title", KIT.font.title or KIT.font.body, {})
local D = WN.xmas.race
local W = D.words
local K = D.win
local M = KIT.ui.metric

local function at(y, m, d, hour)
	return (Race.dayAt({ y, m, d }) * 86400 - WN.xmas.tz * 3600) + (hour or 0) * 3600
end
local function has(text, part)
	return type(text) == "string" and string.find(text, part, 1, true) ~= nil
end

local texts, buttons, boxes = {}, {}, {}
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1 }
	function f:Destroy()
		f.gone = true
	end
	return f
end
local COLOR = setmetatable({}, { __index = function(_, k) return k end })
MOCK("Client/lune/ui/ui", {
	COLOR = COLOR,
	M = M,
	measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
	text = function(parent, value, x, y, width, opts)
		local it = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
		function it.set(_, v) it.value = v end
		function it.color(_, c) it.tint = c end
		table.insert(texts, it)
		return it
	end,
	group = function(parent, x, y, w, h, name)
		local f = frame(name or "Group")
		f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
		return f
	end,
	box = function(parent, x, y, w, h, color)
		local f = frame("Box")
		f.parent, f.x, f.y, f.w, f.h, f.color = parent, x, y, w, h, color
		table.insert(boxes, f)
		return f
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		local b = { frame = frame("Button"), parent = parent, text = text, x = x, y = y, w = w, enabled = true, click = onClick, opts = opts or {} }
		function b.setEnabled(_, on) b.enabled = on end
		function b.setText(_, v) b.text = v end
		table.insert(buttons, b)
		return b
	end,
})
-- 그림 띠: 세운 것의 폭은 진짜 그림(캐릭터 판의 서기 첫 장)으로 잰다
local stood = {}
MOCK("Client/lune/ui/winterScene", {
	new = function()
		local function wd(id)
			local c = CHARS.chars[id]
			return if c then c.clips.idle.frames[1][4] else 0
		end
		return {
			rowWidth = function(ids, gap)
				local t, n = 0, 0
				for _, id in ids do
					if wd(id) > 0 then
						t += wd(id)
						n += 1
					end
				end
				return t + math.max(0, n - 1) * gap
			end,
			row = function(ids, x0, _gap)
				table.clear(stood)
				for _, id in ids do
					table.insert(stood, { id = id, x0 = x0 })
				end
			end,
			step = function() end,
		}
	end,
})
local bound = {}
SERVICE("RunService", { BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
local RW = req("Client/lune/ui/raceWindow")

-- "who@clip" = that sprite's clip · "me@clip" = every class has that clip (S687 banner/window: my class running)
local function standOk(chars, id: string): boolean
	local who, clip = string.match(id, "^(.-)@(.+)$")
	if not who then
		return chars[id] ~= nil
	end
	local list = if who == "me" then { "riven", "axion", "reaper", "salamander", "mooni" } else { who }
	for _, w in list do
		local c = chars[w]
		if not (c and c.clips and c.clips[clip]) then
			return false
		end
	end
	return true
end
-- ① 자료: 세울 그림이 모두 캐릭터 판에 있다
for _, id in K.stand do
	expect(standOk(CHARS.chars, id), "그림 띠에 세울 그림이 있다 " .. id)
end
expect(table.find(K.stand, "me@run") ~= nil and table.find(K.stand, "mount_xm_sleigh") == nil, "S687: 그림 띠 = 내 캐릭터가 달린다(썰매가 아니다)")

for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
	Lang.set(code)
	pixelText.SetTranslator(Lang.t)
	EventTab.clock = function() return at(2026, 12, 8, 12) end
	local rv = { on = true, running = false, today = 2, daily = 5, best = 2496, f = 3, board = { { name = "가나다라마바", score = 3120 }, { name = "Moon", score = 2500 } }, place = 37, top = 100 } :: any
	local reply = { ok = false, msg = W.town } :: any
	local did = {}
	local ctx = {
		race = function() return rv end,
		raceFetch = function() table.insert(did, "fetch") end,
		raceDo = function(what)
			table.insert(did, what)
			return reply
		end,
	}
	table.clear(texts)
	table.clear(buttons)
	table.clear(boxes)
	local w, hh = RW.size()
	expect(w + 36 <= 768 and hh + 44 + 20 <= 432, ("%s: 스마트폰의 화면 틀에 들어간다(%d x %d)"):format(code, w, hh))
	local body = frame("Body")
	local view = RW.build(body, ctx, w, hh)
	eq(did[1], "fetch", code .. ": 창을 열면 서버의 판을 받아 온다")
	-- 글이 칸에 든다(줄 수 · 폭) · 영문 화면에 한글은 사람 이름(raw)뿐 · 창 안
	local function fits(tag)
		for _, it in texts do
			if type(it.value) == "string" and it.value ~= "" then
				local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small"
				local lines = it.opts.lines or 1
				local shown = if it.opts.raw then it.value else Lang.t(it.value)
				local wrapped = pixelText.Wrap(it.value, it.width, font)
				local n = select(2, string.gsub(wrapped, "\n", "")) + 1
				expect(n <= lines, ("%s: 글이 %d줄 안에 든다 「%s」(%d줄)"):format(tag, lines, shown, n))
				if lines == 1 then
					expect(pixelText.Measure(it.value, font) <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, shown, pixelText.Measure(it.value, font), it.width))
				end
				expect(it.opts.raw or not (code == "en" and Lang.hasHangul(Lang.t(it.value))), ("%s: 영문 화면에 한글이 남지 않는다 「%s」"):format(tag, shown))
				local p = it.parent
				local pw = if p == body then w elseif p and p.w then p.w else w
				expect(it.x >= 0 and it.x + it.width <= pw, ("%s: 글이 제 칸 안 「%s」(%d + %d / %d)"):format(tag, shown, it.x, it.width, pw))
			end
		end
		for _, b in buttons do
			expect(pixelText.Measure(b.text, "body") <= b.w - 6, ("%s: 단추의 글이 든다 「%s」"):format(tag, Lang.t(b.text)))
			expect(b.x + b.w <= w and b.y + M.button <= hh, code .. ": 단추가 창 안에")
		end
	end
	local function textOf(value)
		for _, it in texts do
			if it.value == value then
				return it
			end
		end
		return nil
	end
	local function textsIn(parent)
		local out = {}
		for _, it in texts do
			if it.parent == parent and it.value ~= "" then
				table.insert(out, it.value)
			end
		end
		return out
	end
	local function named(name)
		for _, b in boxes do
			if b.Name == name then
				return b
			end
		end
		return nil
	end
	fits(code .. " 연 창")
	-- ② 그림 띠의 글은 세운 그림의 왼쪽에만 · 제목 · 기간 · D-n
	local rowX = stood[1] and stood[1].x0
	expect(rowX ~= nil and #stood == #K.stand, code .. ": 그림 띠에 썰매 · 깃발 · 선물 상자")
	for _, it in texts do
		if it.parent and it.parent.Name == "Head" and it.value ~= "" then
			local wd = math.min(it.width, pixelText.Measure(it.value, if it.opts.font == "title" then "title" else "small"))
			expect(it.x + wd <= rowX, ("%s: 그림 띠의 글이 그림과 겹치지 않는다 「%s」(%d / %d)"):format(code, Lang.t(it.value), it.x + wd, rowX))
			expect(it.y + (it.opts.lines or 1) * 11 <= K.ground + 2, ("%s: 그림 띠의 글이 눈 덮인 땅 위에 「%s」"):format(code, Lang.t(it.value)))
		end
	end
	expect(textOf(W.name) ~= nil, code .. ": 큰 제목 「루돌프 레이싱」")
	local when = string.gsub(string.gsub(string.gsub(string.gsub(W.when, "{ma}", tostring(D.from[2])), "{da}", tostring(D.from[3])), "{mb}", tostring(D.to[2])), "{db}", tostring(D.to[3]))
	expect(textOf(when) ~= nil, code .. ": 기간 「" .. when .. "」")
	expect(textOf("D-64") ~= nil, code .. ": 12월 8일 = 끝(2월 10일)까지 D-64")
	-- 규칙 넷: 조작 · 아이템 · 보상(하루 5판 · 점수 10점마다 눈꽃 1 · 20 ~ 150) · 칭호(내 달린 판 3/10 · 한 판 1500점)
	local rules = named("Rules")
	local rl = textsIn(rules)
	eq(#rl, 4, code .. ": 규칙 넷")
	expect(rl[1] == W.how and rl[2] == W.items, code .. ": 조작 · 아이템")
	expect(has(rl[3], tostring(D.reward.daily)) and has(rl[3], tostring(D.reward.per)) and has(rl[3], tostring(D.reward.min)) and has(rl[3], tostring(D.reward.max)), code .. ": 보상 — " .. tostring(rl[3]))
	expect(has(rl[4], "3/" .. D.titles.runs.n) and has(rl[4], tostring(D.titles.score.n)), code .. ": 칭호의 내 수 — " .. tostring(rl[4]))
	-- 규칙의 글: 칸 안 · 저마다의 줄 수만큼 쌓여 서로 겹치지 않는다(2026-12-08 — 칸마다 두 줄이면 한 줄짜리 아래가 비었다)
	local prevBottom = 0
	for _, it in texts do
		if it.parent == rules then
			local n = select(2, string.gsub(pixelText.Wrap(it.value, it.width, "small"), "\n", "")) + 1
			expect(it.y >= prevBottom, ("%s: 규칙의 글이 겹치지 않는다(%d / %d)"):format(code, it.y, prevBottom))
			expect(it.y - prevBottom <= K.ruleGap + 4, ("%s: 규칙의 글 사이가 벌어지지 않는다(%d)"):format(code, it.y - prevBottom))
			prevBottom = it.y + n * K.line
			expect(prevBottom <= rules.h - 1, code .. ": 규칙의 글이 칸 안에(아래)")
		end
	end
	expect(rules.h - prevBottom <= 8, ("%s: 규칙 칸의 아래가 비지 않는다(%d)"):format(code, rules.h - prevBottom))
	-- ③ 오늘의 기록: 이름은 옮기지 않는다 · 점수
	local board = named("Board")
	local bl = table.concat(textsIn(board), "|")
	expect(has(bl, "가나다라마바") and has(bl, "Moon") and has(bl, "3120") and has(bl, "2500"), code .. ": 오늘의 기록 — " .. bl)
	for _, it in texts do
		if it.parent == board and (it.value == "가나다라마바" or it.value == "Moon") then
			expect(it.opts.raw == true, code .. ": 사람 이름은 옮기지 않는다 " .. it.value)
		end
	end
	expect(not has(bl, W.none), code .. ": 기록이 있으면 「아직 기록이 없다」가 없다")
	for _, it in texts do
		if it.parent == board then
			expect(it.y + 11 <= RW.boardH(), code .. ": 기록의 글이 칸 안에")
		end
	end
	-- 전체 순위의 머리 줄(S695): 왼쪽 「전체 순위」 · 오른쪽 「내 순위 37등」 — 둘이 겹치지 않는다
	local function headPair(tag)
		local title, place = nil, nil
		for _, it in texts do
			if it.parent == board and it.y == 6 and it.value ~= "" then
				if it.value == W.board then
					title = it
				else
					place = it
				end
			end
		end
		expect(title ~= nil, tag .. ": 머리 줄 「" .. W.board .. "」")
		if title and place then
			local tw, pw = pixelText.Measure(title.value, "small"), pixelText.Measure(place.value, "small")
			expect(place.opts.align == "right" and tw + 8 + pw <= place.width, ("%s: 「%s」와 「%s」가 겹치지 않는다(%d + 8 + %d / %d)"):format(tag, Lang.t(title.value), Lang.t(place.value), tw, pw, place.width))
		end
		return place
	end
	local p1 = headPair(code .. " 내 순위")
	expect(p1 ~= nil and has(p1.value, "37"), code .. ": 내 순위 37등 — " .. tostring(p1 and p1.value))
	rv.place = false
	view.refresh()
	local p2 = headPair(code .. " 순위 밖")
	expect(p2 ~= nil and p2.value == RW.placeLine(rv) and has(p2.value, "100"), code .. ": 읽어 둔 100줄 밖이면 「내 순위 100등 밖」 — " .. tostring(p2 and p2.value))
	fits(code .. " 순위 밖")
	rv.best = 0
	view.refresh()
	eq(RW.placeLine(rv), "", code .. ": 기록이 없으면 내 순위를 쓰지 않는다")
	rv.best, rv.place = 2496, 37
	view.refresh()
	-- ④ 내 일 · 「달리기」
	local btn = nil
	for _, b in buttons do
		if b.frame.Name == "RaceRun" then
			btn = b
		end
	end
	local function mine()
		for _, it in texts do
			if it.parent == body and it.y < btn.y + M.button and it.value ~= "" then
				return it.value
			end
		end
		return nil
	end
	expect(btn ~= nil and btn.text == W.run and btn.enabled, code .. ": 「달리기」 켜짐")
	expect(has(mine(), "2/5") and has(mine(), "2496"), code .. ": 오늘 2/5판 · 내 최고 2496점 — " .. tostring(mine()))
	btn.click()
	eq(did[#did], "start", code .. ": 「달리기」 = 서버에 start(열리면 화면 가득 달리는 판)")
	expect(textOf(W.town) ~= nil, code .. ": 못 열면 까닭 한 줄 「" .. W.town .. "」")
	fits(code .. " 못 엶")
	-- 닫힘(레이스의 날이 아니다)
	rv.on = false
	view.refresh()
	expect(not btn.enabled and mine() == W.closed, code .. ": 닫혀 있으면 「달리기」 꺼짐 · 「" .. W.closed .. "」")
	fits(code .. " 닫힘")
	rv.on = true
	-- 기록이 없으면 「아직 기록이 없다」
	rv.board = {}
	view.refresh()
	expect(has(table.concat(textsIn(board), "|"), W.none), code .. ": 기록이 없으면 「" .. W.none .. "」")
	fits(code .. " 기록 없음")
	-- 마지막 날 = D-0 · 닫힌 날 = D-n 없음
	EventTab.clock = function() return at(2027, 2, 10, 20) end
	view.refresh()
	expect(textOf("D-0") ~= nil, code .. ": 2월 10일 = D-0")
	EventTab.clock = function() return at(2027, 2, 11, 1) end
	view.refresh()
	expect(textOf("D-0") == nil and textOf("D-1") == nil, code .. ": 끝난 뒤에는 D-n이 없다")
	-- ⑥ 닫으면 멈춘다
	expect(bound.LuneRaceWindow ~= nil, code .. ": 그림 띠가 움직인다")
	view.destroy()
	expect(bound.LuneRaceWindow == nil, code .. ": 창을 닫으면 멈춘다")
end
if not LANG_SWEEP then
	pixelText.SetTranslator(nil)
end
Lang.set("ko")
