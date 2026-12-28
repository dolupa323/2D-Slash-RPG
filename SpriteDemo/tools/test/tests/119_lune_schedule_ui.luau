-- 「달의 계승자」 — 스케줄러 창을 화면 없이 지어 본다(client/lune/ui/scheduleWindow.luau — 2026-11-03 사용자 "스케줄러를 만들어서 모바일,pc 에서 스케줄러 ui 가 나오고 …
--  깨면 체크표시되고 메이플에 스케줄러기능이있어 참고하면된다"). 모양은 공방 시험 탭의 paintSchedule과 같다. 보는 것:
--   대답 전 「불러오는 중」 · 탭 「일일 n/m」 · 「주간 n/m」 · 줄마다 칸 · 이름 · 진행 · 끝낸 줄에 체크(점 일곱) · 잠긴 줄은 흐림 · 탭을 누르면 바뀌고 다시 묻는다 · 다음 초기화 글 · 글은 칸 안(폭)
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local UIG = req("ReplicatedStorage/shared/lune/data/ui.generated")
local S = Layout.SCHEDULE

local texts, boxes, tabs, lines = {}, {}, {}, 0
local buttons, scrolls, lastScroll = {}, 0, nil -- (바로가기 「→」 · 스크롤 목록 — 2026-11-27)
local function frame(name)
	local f = { Name = name, Visible = true }
	function f:Destroy()
		f.gone = true
	end
	return f
end
local function text(parent, value, x, y, width, opts)
	local t = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
	t.tint = t.opts.color
	function t.set(_, v)
		t.value = v
	end
	function t.color(_, c)
		t.tint = c
	end
	table.insert(texts, t)
	return t
end
local COLOR = setmetatable({}, { __index = function(_, k)
	return k
end }) -- 색 = 그 이름(검사가 읽기 쉽게)
MOCK("Client/lune/ui/ui", {
	COLOR = COLOR,
	text = text,
	group = function(parent, x, y, w, h, name)
		local f = frame(name)
		f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
		return f
	end,
	box = function(parent, x, y, w, h, color)
		local b = { parent = parent, x = x, y = y, w = w, h = h, color = color }
		table.insert(boxes, b)
		return b
	end,
	line = function()
		lines += 1
		return frame("Line")
	end,
	holdScroll = function(_, _, build) build() end, -- (보던 자리 지키기 — 진짜 화면의 시험 344가 본다)
	scroll = function(parent, x, y, w, h, contentH)
		local f = frame("Scroll")
		f.parent, f.x, f.y, f.w, f.h, f.contentH = parent, x, y, w, h, contentH
		scrolls += 1
		lastScroll = f
		return f
	end,
	button = function(parent, label, x, y, w, onClick, opts)
		local it = { frame = frame("Button"), text = label, x = x, y = y, w = w, h = (opts or {}).h, click = onClick, enabled = true, parent = parent }
		function it.setEnabled(_, on)
			it.enabled = on
		end
		table.insert(buttons, it)
		return it
	end,
	tab = function(parent, label, x, y, onClick)
		local it = { frame = frame("Tab"), width = #label * 3, text = label, on = false, click = onClick, parent = parent }
		function it.setOn(_, on)
			it.on = on
		end
		table.insert(tabs, it)
		return it
	end,
})
local ScheduleWindow = req("Client/lune/ui/scheduleWindow")
local Schedule = req("ReplicatedStorage/shared/lune/sim/schedule")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Attend = req("ReplicatedStorage/shared/lune/sim/attend")
local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")

local NOW = 1793700000
local h = Hero.new(1, "axion")
h.level = 35
local acct = { att = Attend.new() }
Attend.checkIn(acct.att, NOW)
acct.att.p[1] = true -- 출석 받음(체크 — 2026-11-30 골라 받기: 받은 칸을 칸마다 적는다)
local b = Weekly.DATA.bosses[1]
h.quests[b.quest] = { done = true }
h.level = math.max(h.level, b.normal.need)
Weekly.mark(h.rift, b.id, "hard", NOW) -- 주간 보스 하나 격파(체크)

local answer = nil
local fetched = 0
local went = {}
local ctx = {
	schedule = function()
		return answer
	end,
	scheduleGo = function(id)
		table.insert(went, id)
	end,
	scheduleFetch = function()
		fetched += 1
	end,
}
local w, hgt = ScheduleWindow.size()
eq(w, S.w, "창의 폭 = 공방의 치수")
local body = frame("Body")
ScheduleWindow.tab = "daily"
local ok, view = pcall(ScheduleWindow.build, body, ctx, w, hgt)
expect(ok, "창을 짓는다 " .. tostring(view))
eq(fetched, 1, "창을 열면 서버에 묻는다")
local loading = false
for _, t in texts do
	if t.value == UIG.schedule.loading then
		loading = true
	end
end
expect(loading, "대답 전에는 「불러오는 중」")

-- 대답이 왔다 → 다시 그린다
answer = Schedule.view(h, acct, NOW)
texts, boxes, tabs, buttons = {}, {}, {}, {}
view.refresh()
eq(#tabs, 2, "탭 둘")
local dd, dt = Schedule.count(answer.daily)
local wd, wt = Schedule.count(answer.weekly)
eq(tabs[1].text, UIG.schedule.tabs.daily .. " " .. dd .. "/" .. dt, "탭 「일일 n/m」")
eq(tabs[2].text, UIG.schedule.tabs.weekly .. " " .. wd .. "/" .. wt, "탭 「주간 n/m」")
expect(tabs[1].on and not tabs[2].on, "일일 탭이 켜져 있다")
local function rowTexts()
	local names, status = {}, {}
	for _, t in texts do
		if t.x == S.nameX then
			table.insert(names, t)
		elseif t.opts.align == "right" then
			table.insert(status, t)
		end
	end
	return names, status
end
local names, status = rowTexts()
eq(#names, #answer.daily, "일일 줄마다 이름(7줄이 넘어도 모두 — 목록이 스크롤한다: 2026-11-27)")
expect(lastScroll ~= nil and lastScroll.h == S.rows * S.rowH and lastScroll.contentH == #answer.daily * S.rowH, "목록 = 7줄 높이의 스크롤 칸 · 속 = 줄 수만큼")
eq(#buttons, #answer.daily, "줄마다 바로가기 단추")
for i, bt in buttons do
	eq(bt.text, UIG.schedule.go, "단추의 글 「→」")
	eq(bt.enabled, answer.daily[i].go == true, "잠긴 줄의 단추는 흐림 · 열린 줄은 눌린다 " .. answer.daily[i].id)
	expect(bt.x + bt.w <= w, "단추는 창 안")
	expect(status[i].x + status[i].width <= bt.x, "진행 글은 단추 왼쪽")
end
buttons[1].click()
eq(went[1], answer.daily[1].id, "단추를 누르면 그 줄의 id로 바로가기를 묻는다")
expect(answer.daily[1].id == "attend" and answer.daily[1].go == true, "출석 줄은 늘 누를 수 있다(출석 창)")
-- 같은 대답이면 다시 짓지 않는다(내 상태가 올 때마다 다시 지으면 누르는 손 · 스크롤 자리를 잃는다)
local before0 = #texts
view.refresh()
eq(#texts, before0, "같은 대답 · 같은 탭이면 다시 짓지 않는다")
eq(#status, #names, "줄마다 진행 글")
for i, t in names do
	expect(t.width > 0 and t.width + S.nameX + S.statusW + S.goW <= w, "이름은 진행 글 · 단추와 겹치지 않는 폭 안")
	eq(t.value, answer.daily[i].name, "줄의 이름 = 서버의 줄")
	eq(t.tint, if answer.daily[i].locked and not answer.daily[i].take then "off" else "text", "잠긴 줄은 흐림(퀘스트를 받을 수 있는 던전 줄은 흰 글 — 보스 줄과 같다: 2026-12-27 S868)")
	eq(status[i].tint, if answer.daily[i].done then "accent" elseif answer.daily[i].locked and not answer.daily[i].take then "off" else "gold", "진행 글의 색(끝냄 = 민트)")
end
local checks = 0
for _, bx in boxes do
	if bx.color == "ink" and bx.w == 1 and bx.h == 2 then
		checks += 1
	end
end
eq(checks, 7 * dd, "끝낸 줄마다 체크(점 일곱)")
local resetText = nil
for _, t in texts do
	if t.y == S.resetY then
		resetText = t.value
	end
end
-- (다음 초기화 줄은 창을 지을 때 만든 것 — 다시 그릴 때 글만 바뀐다: 처음 목록에서 찾는다)
-- 주간 탭을 누른다 → 바뀌고 다시 묻는다
local before = fetched
tabs[2].click()
expect(ScheduleWindow.tab == "weekly", "주간 탭으로")
expect(fetched == before + 1, "탭을 바꾸면 다시 묻는다")
local wn = 0
for _, t in texts do
	if t.x == S.nameX and t.value == b.name then
		wn += 1
	end
end
expect(wn >= 1, "주간 탭에 보스의 줄")
local beaten = false
for _, t in texts do
	if t.opts.align == "right" and string.find(t.value, Weekly.DATA.modes.hard.name, 1, true) and t.tint == "accent" then
		beaten = true
	end
end
expect(beaten, "격파한 보스 = 「하드 격파」 민트")
ScheduleWindow.tab = "daily"

-- (2026-12-11 S722) 다음 초기화까지: 대답을 받은 때(at — boot)부터 흐른 시간을 빼서 적는다 · 초기화 시각이 지나면 한 번 다시 묻는다
--  (전에는 창을 연 때의 숫자에 멈춰 있었고, 열어 둔 채 자정이 지나면 어제의 체크가 남았다)
do
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	texts = {}
	-- (시계 = 시험 틀의 가짜 시계 clock.now — 창의 os.clock이 이 값을 돌려준다)
	answer = Schedule.view(h, acct, NOW)
	answer.dayLeft = 3600
	answer.at = clock.now - 1800
	ScheduleWindow.tab = "daily"
	local v2 = ScheduleWindow.build(frame("Body2"), ctx, w, hgt)
	local rl
	for _, t in texts do
		if t.y == S.resetY then
			rl = t
		end
	end
	expect(rl ~= nil and rl.value == Format.fill(UIG.schedule.resetDay, { t = Schedule.leftText(1800) }), "받은 뒤 30분이 흘렀다: 「" .. Schedule.leftText(1800) .. "」")
	local f0 = fetched
	answer.at = clock.now - 3700
	v2.refresh()
	expect(fetched == f0 + 1, "초기화 시각이 지나면 다시 묻는다")
	v2.refresh()
	eq(fetched, f0 + 1, "다시 묻는 것은 한 번")
	v2.destroy()
end
