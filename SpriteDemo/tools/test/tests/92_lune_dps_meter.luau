-- 「달의 계승자」 — 개인 연무장의 피해 측정 판(client/lune/dpsMeter.luau)을 화면 없이 돌려 본다(2026-10-26).
--  보는 것: 연무장 밖에서는 재지 않는다 · 첫 타에 재기 시작 · 누적 · 초당 피해 = 누적 ÷ 잰 시간 · 가장 큰 한 방 · idle초 동안 치지 않으면 멈춤(잰 시간이 서) · 다음 타 = 새 판 · 「초기화」 · 나가면 지움
local function frame(name)
	local f = { Name = name, Visible = true, Size = UDim2.fromOffset(1, 1), Position = UDim2.fromOffset(0, 0) }
	function f:FindFirstChild() return nil end
	return f
end
local texts = {}
local function textItem(t)
	local it = { text = t }
	function it.set(_, v) it.text = v end
	function it.color() end
	table.insert(texts, it)
	return it
end
local clicks = {}
MOCK("Client/lune/stage", { uiW = 960, uiH = 540, onResize = function() end })
MOCK("Client/lune/ui/ui", {
	COLOR = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end }),
	M = { body = 12, small = 9, bodyLine = 16, button = 26 },
	group = function(_, x, y, w, h, name) return frame(name or "Group") end,
	panel = function() return frame("Panel") end,
	text = function(_, t) return textItem(t) end,
	button = function(_, text, x, y, w, fn) local b = { frame = frame("Button") } clicks[text] = fn return b end,
})
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local D = Layout.DOJO
local Meter = req("Client/lune/dpsMeter")
Meter.init(frame("Hud"))

Meter.add(500, 1)
eq(Meter.stats(2).total, 0, "연무장 밖에서는 재지 않는다")
Meter.show(true)
eq(Meter.stats(0).total, 0, "처음에는 비어 있다")
Meter.add(100, 10)
Meter.add(300, 11)
Meter.add(200, 12)
local s = Meter.stats(12)
eq(s.total, 600, "누적 피해")
eq(s.top, 300, "가장 큰 한 방")
eq(s.time, 2, "잰 시간 = 첫 타부터")
eq(s.dps, 300, "초당 피해 = 누적 ÷ 잰 시간")
eq(Meter.stats(14).dps, 150, "치지 않는 동안에도 시간이 흐른다(멈추기 전)")
-- idle초 동안 치지 않으면 멈춘다(잰 시간 = 마지막 타까지)
Meter.paint(12 + D.idle + 0.1, true)
local st = Meter.stats(100)
expect(st.stopped and st.time == 2 and st.dps == 300, ("%d초 동안 치지 않으면 멈춘다(마지막 타까지 — %s초)"):format(D.idle, tostring(st.time)))
-- 다음 타 = 새 판
Meter.add(50, 200)
local n = Meter.stats(200)
expect(n.total == 50 and n.top == 50 and not n.stopped, "멈춘 뒤의 첫 타는 새로 잰다")
-- 「초기화」
clicks[D.words.reset]()
eq(Meter.stats(201).total, 0, "「초기화」를 누르면 지운다")
-- 1초가 안 되면 초당 피해 = 누적 그대로(0으로 나누지 않는다)
Meter.add(70, 300)
eq(Meter.stats(300.5).dps, 70, "1초가 안 되면 누적 그대로")
-- 나가면 지운다
Meter.show(false)
Meter.show(true)
eq(Meter.stats(400).total, 0, "연무장을 나가면 판을 지운다")
-- 안내 글이 판의 폭 안에 든다(글자 수 — 작은 글씨 한 글자 9점까지로 어림)
for _, key in { "hint", "done" } do
	local t = string.gsub(D.words[key], "{n}", tostring(D.idle))
	expect(utf8.len(t) * 9 <= D.w - D.pad * 2, ("안내 「%s」이 판의 폭(%d) 안에 든다"):format(t, D.w - D.pad * 2))
end

-- ---- 길드 보스의 방 「수호목의 빈터」(2026-11-24 저녁 — scene.gboss): 같은 판 · 제목 = 방의 이름 · 멈추지 않는다 · 첫 타부터 time초 · 그 뒤의 타는 세지 않는다 ----
do
	local GB = req("ReplicatedStorage/shared/lune/data/guildwar.generated")
	local T, WAIT = GB.boss.time, GB.boss.wait
	local root, resetFrame = nil, nil
	Meter.show(false)
	Meter.show(true, true, 1000)
	local function has(s)
		for _, it in texts do
			if it.text == s then
				return true
			end
		end
		return false
	end
	expect(has(GB.words.runHead), "제목이 방의 이름으로 바뀐다")
	Meter.paint(1001, true)
	expect(has((string.gsub(GB.words.runWait, "{n}", tostring(T)))), "치기 전: 「첫 타격부터 60초를 잰다」")
	Meter.add(600, 1005)
	Meter.add(1200, 1010)
	local s1 = Meter.stats(1010)
	expect(s1.total == 1800 and s1.time == 5 and s1.top == 1200, "첫 타부터 잰다")
	Meter.paint(1010 + D.idle + 20, true)
	expect(not Meter.stats(1010 + D.idle + 20).stopped, "치지 않아도 멈추지 않는다(시간은 서버가 잰다)")
	expect(has((string.gsub(GB.words.runLeft, "{n}", tostring(T - (5 + D.idle + 20))))), "남은 시간")
	-- (2026-11-24 밤) 시간 제한은 제목 줄에도 — 「남은 시간 30초」
	local goCount = 0
	for _, it in texts do
		if it.text == (string.gsub(GB.words.runGo, "{n}", tostring(T - (5 + D.idle + 20)))) then
			goCount += 1
		end
	end
	expect(goCount >= 1 and not has(GB.words.runHead), "재는 동안 제목 줄이 남은 시간으로 바뀐다")
	Meter.add(400, 1005 + T - 0.5)
	eq(Meter.stats(1005 + T).total, 2200, "끝나기 전의 타는 센다")
	Meter.add(9999, 1005 + T + 0.1)
	eq(Meter.stats(1005 + T + 5).total, 2200, "시간이 끝난 뒤의 타는 세지 않는다")
	eq(Meter.stats(1005 + T + 5).time, T, "잰 시간은 time초에서 선다")
	Meter.paint(1005 + T + 1, true)
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	expect(has((string.gsub(GB.words.runBest, "{n}", Format.short(math.floor(2200 / T))))), "끝나면 이번 주 기록(누적 ÷ time)")
	expect(has(GB.words.runEnd), "끝나면 제목 줄이 「측정 끝」")
	-- 치지 않아도 wait초 뒤부터 시계가 간다(서버와 같다)
	Meter.show(false)
	Meter.show(true, true, 2000)
	Meter.paint(2000 + WAIT - 1, true)
	eq(Meter.stats(2000 + WAIT - 1).time, 0, "wait초 전에는 시계가 서 있다")
	Meter.paint(2000 + WAIT + 10, true)
	eq(Meter.stats(2000 + WAIT + 10).time, 10, "wait초가 지나면 치지 않아도 시계가 간다")
	-- 연무장으로 가면 전처럼
	Meter.show(false)
	Meter.show(true)
	expect(has(D.words.title), "연무장에서는 제목이 「피해 측정」으로 돌아온다")
	Meter.add(100, 3000)
	Meter.paint(3000 + D.idle + 0.1, true)
	expect(Meter.stats(3100).stopped, "연무장에서는 전처럼 멈춘다")
	Meter.show(false)
	-- 글이 판의 폭에 든다
	for _, t in { (string.gsub(GB.words.runWait, "{n}", tostring(T))), (string.gsub(GB.words.runLeft, "{n}", tostring(T))), (string.gsub(GB.words.runBest, "{n}", "123.4억")), GB.words.runHead } do
		expect(utf8.len(t) * 9 <= D.w - D.pad * 2, ("글 「%s」이 판의 폭(%d) 안에 든다"):format(t, D.w - D.pad * 2))
	end
	expect(Meter.PARTY_RIGHT >= 146 + 8, "판은 파티 칸의 오른쪽에서 시작한다")
end
