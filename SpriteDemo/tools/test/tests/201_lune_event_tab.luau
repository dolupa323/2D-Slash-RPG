-- 이벤트 창(메뉴 「소식」의 「이벤트」 — 2026-11-24 · 공방 js/lune/design/winter.js의 EVENT_TAB).
--  사용자: "이벤트 탭도 만들고 이벤트 탭에서 이벤트 기간이랑 이런거 좀 볼수있게 배너형식으로도 만들어서 넣고 , 누르면 이벤트 ui 로 연결되게 하고 ,
--   카운트 다운이랑 , 겨울이벤트 다 만들어서 넣으면된다. 공개만 각각 일시가 되면 공개되게 하면되는거야"
--  ① 자료: 이벤트마다 열 창 · 그림 · 기간(차례대로 · 겹치지 않는다) ② 날마다의 셈(언제부터 언제까지 보이는가 · 어느 기간 · 며칠 남았나)
--  ③ 메뉴: 「이벤트」가 메뉴에 · 「겨울 카운트다운」은 메뉴에서 빠졌다 ④ 창: 배너 · 글이 칸에 든다(한국어 · 영문) · 누르면 그 이벤트의 창 · 노란 점
local WN = req("ReplicatedStorage/shared/lune/data/winter.generated")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local EventTab = req("ReplicatedStorage/shared/lune/sim/eventTab")
local Countdown = req("ReplicatedStorage/shared/lune/sim/countdown")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local T = WN.tab

local function at(y, m, d, hour)
	return Countdown.at({ y, m, d }) + (hour or 0) * 3600
end
local function win(id)
	for _, w in UI.windows do
		if w.id == id then
			return w
		end
	end
	return nil
end

-- ① 자료
do
	eq(#T.list, 6, "이벤트 여섯(+ 설날 — 2026-12-23 S846 · 겨울 카운트다운 · 눈꽃 달밤 · 루돌프 레이싱 — 2026-12-08 · 크리스마스 — 2026-11-28 · 병아리 지원 — 2026-12-05 · 달빛 동행은 2026-12-20 S807에 닫아 배너가 없다)")
	eq(EventTab.find("invite"), nil, "달빛 동행(친구 초대) 배너 없음 — 2026-12-20 닫음")
	local seen = {}
	for _, e in T.list do
		expect(not seen[e.id], "이벤트의 이름표가 겹치지 않는다 " .. e.id)
		seen[e.id] = true
		expect(win(e.win) ~= nil, e.id .. ": 누르면 열리는 창이 있다(" .. tostring(e.win) .. ")")
		expect(T.tones[e.tone] ~= nil, e.id .. ": 배너의 빛깔이 있다")
		expect(KIT.parts.pics.icons[e.icon] ~= nil, e.id .. ": 배너의 그림이 UI 키트에 있다(" .. tostring(e.icon) .. ")")
		-- (personal = 그 계정의 배너 — 날짜가 없다: 병아리 지원 2026-12-05 · 날짜로는 보이지 않는다)
		expect(e.personal == true or #e.spans >= 1, e.id .. ": 기간이 하나 이상(그 계정의 배너가 아니면)")
		local prev = nil
		for k, sp in e.spans do
			local a, b = EventTab.dayAt(sp.from), EventTab.dayAt(sp.to)
			expect(a <= b, ("%s: 기간 %d의 시작이 끝보다 앞"):format(e.id, k))
			expect(prev == nil or a > prev, ("%s: 기간 %d가 앞 기간 뒤에 온다"):format(e.id, k))
			prev = b
		end
	end
	-- 카운트다운의 기간 = 카운트다운의 설계와 같은 날들 · 겨울 이벤트의 시작 = 카운트다운의 보상을 받기 시작하는 날
	local cd, wn = EventTab.find("countdown"), EventTab.find("winter")
	eq(EventTab.dayAt(cd.spans[1].from), EventTab.dayAt(WN.countdown.from), "카운트다운 배너의 첫날 = 출석의 첫날")
	eq(EventTab.dayAt(cd.spans[1].to), EventTab.dayAt(WN.countdown.to), "카운트다운 배너의 출석 끝 = 출석의 마지막 날")
	eq(EventTab.dayAt(cd.spans[2].from), EventTab.dayAt(WN.countdown.open), "보상 받기의 첫날 = 겨울 이벤트의 시작")
	eq(EventTab.dayAt(cd.spans[2].to), EventTab.dayAt(WN.countdown.claimTo), "보상 받기의 끝")
	eq(EventTab.dayAt(wn.spans[1].from), EventTab.dayAt(WN.countdown.open), "겨울 이벤트의 첫날 = 12월 3일")
	eq(wn.spans[1].from[2] * 100 + wn.spans[1].from[3], 1203, "겨울 이벤트는 12월 3일에 시작한다")
	-- (2026-11-28 배너 = 「눈꽃 달밤」 창과 같은 그림 판: 내리는 눈의 수 · 오른쪽 그림 칸)
	expect(type(T.flakes) == "number" and T.flakes >= 4 and T.flakes <= 40, "배너마다 내리는 눈의 수")
	local CHARS_ALL = req("ReplicatedStorage/shared/lune/data/chars.generated")
	-- "who@clip" = that sprite's clip · "me@clip" = every class has that clip (S687 banner/window: my class running)
	local function standOk(chars, id: string): boolean
		local who, clip = string.match(id, "^(.-)@(.+)$")
		if not who then
			return chars[id] ~= nil
		end
		local list = if who == "me" then { "riven", "axion", "reaper", "salamander", "mooni" } elseif who == "pal" then { "riven", "mooni" } else { who } -- (pal = 달빛 동행의 함께 달리는 친구 — 내 직업이 아닌 리븐 · 무니)
		for _, w in list do
			local c = chars[w]
			if not (c and c.clips and c.clips[clip]) then
				return false
			end
		end
		return true
	end
	for _, e in T.list do
		expect(e.art == "pets" or e.art == "stamps", e.id .. ": 배너 오른쪽의 그림(펫 · 도장 판)")
		if e.art == "pets" then
			for _, id in e.pets do
				expect(standOk(CHARS_ALL.chars, id), e.id .. ": 배너의 펫 그림이 있다 " .. id)
			end
		end
	end
	expect(T.layout.art >= T.layout.tx and T.layout.art + T.layout.artW <= T.layout.w - T.layout.btnW - 8, "그림 칸이 글과 「참여하기」 사이에 든다")
end

-- ② 날마다의 셈
do
	local cd, wn = EventTab.find("countdown"), EventTab.find("winter")
	eq(EventTab.state(cd, at(2026, 11, 24, 23)), nil, "11월 24일 밤: 카운트다운 배너가 아직 없다")
	eq(#EventTab.list(at(2026, 11, 24, 23)), 0, "11월 24일: 열린 이벤트 없음")
	local s = EventTab.state(cd, at(2026, 11, 25))
	expect(s ~= nil and s.span == 1 and s.left == 7, "11월 25일 0시: 출석 · 7일 남음")
	eq(EventTab.state(wn, at(2026, 11, 25)), nil, "11월 25일: 겨울 이벤트의 배너는 아직 보이지 않는다(그날이 되어야 공개)")
	eq(#EventTab.list(at(2026, 11, 25)), 1, "11월 25일: 배너 하나")
	s = EventTab.state(cd, at(2026, 12, 2, 23))
	expect(s ~= nil and s.span == 1 and s.left == 0, "12월 2일 밤: 출석 · 오늘까지")
	eq(EventTab.state(wn, at(2026, 12, 2, 23)), nil, "12월 2일 밤: 겨울 이벤트는 아직")
	s = EventTab.state(cd, at(2026, 12, 3))
	expect(s ~= nil and s.span == 2 and s.left == 28, "12월 3일 0시: 보상 받기 · 28일 남음")
	s = EventTab.state(wn, at(2026, 12, 3))
	expect(s ~= nil and s.span == 1 and s.left == 27, "12월 3일 0시: 겨울 이벤트의 첫 기간 「첫눈 축제」 · 27일 남음(2026-12-01 밤 2: 기간 = 첫눈 축제 · 오로라 새해 · 눈꽃 상점만)")
	expect(s ~= nil and EventTab.face(s).name == "첫눈 축제" and EventTab.face(s).tone == "snow", "12월 3일: 배너의 이름 = 「첫눈 축제」")
	do
		local s2 = EventTab.state(wn, at(2026, 12, 31, 1))
		expect(s2 ~= nil and s2.span == 2 and s2.left == 41 and EventTab.face(s2).name == "설날 대축제" and EventTab.face(s2).tone == "seol" and EventTab.DATA.tones.seol ~= nil and EventTab.face(s2).icon == "etc_yeop", "12월 31일: 배너 = 「설날 대축제」 · 엽전 그림 · 41일 남음(2026-12-23 S846)")
		local days = EventTab.keyDates()
		local has30, has31 = false, false
		for _, d in days do
			has30 = has30 or (d[2] == 12 and d[3] == 30)
			has31 = has31 or (d[2] == 12 and d[3] == 31)
		end
		expect(has31 and not has30, "관리자 날짜: 설날 대축제의 첫날 12-31은 있고 바로 앞의 끝 날 12-30은 뺐다")
	end
	eq(#EventTab.list(at(2026, 12, 3)), 2, "12월 3일: 배너 둘")
	s = EventTab.state(cd, at(2026, 12, 31, 23))
	expect(s ~= nil and s.span == 2 and s.left == 0, "12월 31일 밤: 보상 받기 · 오늘까지")
	eq(EventTab.state(cd, at(2027, 1, 1)), nil, "1월 1일: 카운트다운 배너가 사라진다")
	eq(#EventTab.list(at(2027, 1, 1)), 2, "1월 1일: 배너 둘(겨울 이벤트 · 루돌프 레이싱)")
	s = EventTab.state(wn, at(2027, 2, 10, 23))
	expect(s ~= nil and s.left == 0, "2월 10일 밤: 겨울 이벤트 · 오늘까지")
	s = EventTab.state(wn, at(2027, 2, 11))
	expect(s ~= nil and s.span == 3 and EventTab.face(s).name == wn.name, "2월 11일: 겨울 이벤트의 배너 = 「눈꽃 상점만」(2026-12-01 — 끝난 뒤 나흘 · 2026-12-01 밤 2: 셋째 기간 · 이름은 「눈꽃 달밤」)")
	eq(EventTab.state(wn, at(2027, 2, 15)), nil, "2월 15일: 겨울 이벤트의 배너가 사라진다")
	eq(#EventTab.list(at(2027, 2, 15)), 0, "2월 15일: 열린 이벤트 없음(달빛 동행은 닫음)")
	-- 설 연휴(2026-12-23 S846): 2월 6일 0시 ~ 9일 끝 · 배너 셋(설날 · 설날 대축제 · 눈길 질주)
	do
		local sd = EventTab.find("seolday")
		local Seolday = req("ReplicatedStorage/shared/lune/sim/seolday")
		expect(sd ~= nil and sd.win == "seolday", "설날 배너 → 설 연휴 선물 창")
		for _, c in { { at(2027, 2, 5, 23), false, "2월 5일 밤" }, { at(2027, 2, 6), true, "2월 6일 0시" }, { at(2027, 2, 9, 23), true, "2월 9일 밤" }, { at(2027, 2, 10), false, "2월 10일 0시" } } do
			eq(EventTab.state(sd, c[1]) ~= nil, c[2], c[3] .. ": 설날 배너")
			eq(Seolday.on(c[1]), c[2], c[3] .. ": 선물을 받을 수 있나(서버의 셈)")
		end
		eq(#EventTab.list(at(2027, 2, 7)), 3, "설날: 배너 셋")
	end
	-- 크리스마스(2026-11-28): 12월 24일 0시 ~ 26일 끝 · 그 사흘은 배너 셋
	local xm = EventTab.find("xmas")
	expect(xm ~= nil and xm.win == "xmas", "크리스마스 배너 → 크리스마스 창")
	eq(EventTab.state(xm, at(2026, 12, 23, 23)), nil, "12월 23일 밤: 크리스마스 배너가 아직 없다")
	eq(#EventTab.list(at(2026, 12, 23, 23)), 3, "12월 23일: 배너 셋(카운트다운의 보상 받기 · 겨울 이벤트 · 루돌프 레이싱)")
	s = EventTab.state(xm, at(2026, 12, 24))
	expect(s ~= nil and s.span == 1 and s.left == 2, "12월 24일 0시: 크리스마스 · 2일 남음")
	eq(#EventTab.list(at(2026, 12, 24)), 4, "12월 24일: 배너 넷(+ 크리스마스)")
	s = EventTab.state(xm, at(2026, 12, 26, 23))
	expect(s ~= nil and s.left == 0, "12월 26일 밤: 크리스마스 · 오늘까지")
	eq(EventTab.state(xm, at(2026, 12, 27)), nil, "12월 27일: 크리스마스 배너가 사라진다")
	eq(#EventTab.list(at(2026, 12, 27)), 3, "12월 27일: 배너 셋(카운트다운의 보상 받기 · 겨울 이벤트 · 루돌프 레이싱)")
	-- 루돌프 레이싱(2026-12-08 S680 — 사용자 "그냥 바로열리는 추가이벤트개념으로"): 12월 8일 0시 ~ 2월 10일 끝(2026-12-23 S846) · 배너 → 레이스 창 · 레이스의 셈(Race.on)과 같은 날들
	do
		local rc = EventTab.find("race")
		local Race = req("ReplicatedStorage/shared/lune/sim/race")
		expect(rc ~= nil and rc.win == "race" and #rc.spans == 1, "루돌프 레이싱 배너 → 레이스 창")
		eq(EventTab.dayAt(rc.spans[1].from), Race.dayAt(Race.DATA.from), "레이스 배너의 첫날 = 레이스가 열리는 날")
		eq(EventTab.dayAt(rc.spans[1].to), Race.dayAt(Race.DATA.to), "레이스 배너의 끝 = 레이스의 마지막 날")
		eq(rc.spans[1].from[2] * 100 + rc.spans[1].from[3], 1208, "레이스는 12월 8일에 연다(바로 — 사용자)")
		eq(EventTab.dayAt(rc.spans[1].to), EventTab.dayAt(WN.event.to), "레이스의 끝 = 겨울 이벤트의 끝(보상이 눈꽃)")
		for _, c in { { at(2026, 12, 7, 23), false, "12월 7일 밤" }, { at(2026, 12, 8), true, "12월 8일 0시" }, { at(2026, 12, 25, 12), true, "12월 25일" }, { at(2027, 2, 10, 23), true, "2월 10일 밤" }, { at(2027, 2, 11), false, "2월 11일 0시" } } do
			eq(EventTab.state(rc, c[1]) ~= nil, c[2], c[3] .. ": 레이스 배너")
			eq(Race.on(c[1]), c[2], c[3] .. ": 레이스가 열렸나(서버의 셈)")
		end
		eq(#EventTab.list(at(2026, 12, 8)), 3, "12월 8일: 배너 셋(+ 루돌프 레이싱)")
	end
	local XM = req("ReplicatedStorage/shared/lune/sim/xmas")
	eq(EventTab.dayAt(xm.spans[1].from), EventTab.dayAt(XM.DATA.from), "배너의 첫날 = 선물의 첫날")
	eq(EventTab.dayAt(xm.spans[1].to), EventTab.dayAt(XM.DATA.to), "배너의 끝 = 선물의 마지막 날")
	-- 기간 사이에 빈 날이 있는 이벤트(지금의 자료에는 없다 — 셈만): 다음 기간까지 남은 날
	local gap = { id = "x", spans = { { name = "a", from = { 2026, 12, 1 }, to = { 2026, 12, 2 } }, { name = "b", from = { 2026, 12, 5 }, to = { 2026, 12, 6 } } } }
	s = EventTab.state(gap, at(2026, 12, 3))
	expect(s ~= nil and s.span == nil and s.next == 2 and s.wait == 2, "빈 날: 다음 기간까지 D-2")
	-- 카운트다운의 셈과 같은 날에 바뀐다
	eq(Countdown.shown(at(2026, 11, 25)), EventTab.state(cd, at(2026, 11, 25)) ~= nil, "카운트다운의 셈과 배너가 같은 때에 시작한다")
	eq(Countdown.shown(at(2027, 1, 1)), EventTab.state(cd, at(2027, 1, 1)) ~= nil, "카운트다운의 셈과 배너가 같은 때에 끝난다")
end

-- ③ 메뉴
do
	local ev, cd = win("event"), win("countdown")
	expect(ev ~= nil and ev.menu == true and ev.need == false, "「이벤트」는 메뉴에 늘 있다")
	expect(cd ~= nil and cd.menu == false, "「겨울 카운트다운」은 메뉴의 칸이 아니다(이벤트 창의 배너로 연다)")
	local inNews, cdIn = false, false
	for _, g in UI.menuGroups do
		for _, id in g.ids do
			if id == "event" then
				inNews = g.id == "news"
			elseif id == "countdown" then
				cdIn = true
			end
		end
	end
	expect(inNews, "「이벤트」는 메뉴의 「소식」 묶음에")
	expect(not cdIn, "메뉴의 묶음에 「겨울 카운트다운」이 남아 있지 않다")
	expect(UI.menuIcon.event ~= nil and KIT.parts.pics.icons[UI.menuIcon.event] ~= nil, "메뉴 칸의 그림이 있다")
end

-- ④ 창
do
	local texts, buttons, boxes, groups, pics = {}, {}, {}, {}, {}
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
		M = { small = 10, smallLine = 14, body = 12, button = 26 },
		measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
		text = function(parent, value, x, y, width, opts)
			local it = { parent = parent, value = value, x = x, y = y, width = width, shown = true, opts = opts or {} }
			it.label = { maxW = width }
			function it.set(_, v) it.value = v end
			function it.color(_, c) it.tint = c end
			function it.show(_, on) it.shown = on end
			table.insert(texts, it)
			return it
		end,
		group = function(parent, x, y, w, h, name)
			local f = frame(name or "Group")
			f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
			table.insert(groups, f)
			return f
		end,
		box = function(parent, x, y, w, h, color, alpha)
			local f = frame("Box")
			f.parent, f.x, f.y, f.w, f.h, f.color = parent, x, y, w, h, color
			table.insert(boxes, f)
			return f
		end,
		hasPic = function(name) return KIT.parts.pics.icons[name] ~= nil end,
		pic = function(parent, name, x, y)
			local p = { parent = parent, name = name, x = x, y = y }
			table.insert(pics, p)
			return p
		end,
		hit = function(parent) return { Activated = { Connect = function(_, fn) parent.press = fn end } } end,
		holdScroll = function(_, _, build) build() end, -- (보던 자리 지키기 — 진짜 화면의 시험 344가 본다)
		scroll = function(parent, x, y, w, h, contentH)
			local f = frame("Scroll")
			f.parent, f.x, f.y, f.w, f.h, f.contentH = parent, x, y, w, h, contentH
			table.insert(groups, f)
			return f
		end,
		button = function(parent, text, x, y, w, onClick, opts)
			local b = { frame = frame("Button"), parent = parent, text = text, x = x, y = y, w = w, enabled = true, click = onClick, opts = opts or {} }
			table.insert(buttons, b)
			return b
		end,
	})
	-- 그림 판의 펫(Sprite) · 장마다(BindToRenderStep) — 가짜로(2026-11-28)
	local bound, sprites = {}, {}
	SERVICE("RunService", { Heartbeat = { Connect = function() return { Disconnect = function() end } end }, BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
	local CHARS_ALL = req("ReplicatedStorage/shared/lune/data/chars.generated")
	MOCK("Client/lune/stage", { uiScale = 2, scale = 5, ratio = 2, onResize = function() end })
	MOCK("Client/lune/sprite", {
		has = function(id) return CHARS_ALL.chars[id] ~= nil end,
		new = function(parent, id)
			local sp = { char = CHARS_ALL.chars[id], label = { Parent = true }, who = id, frames = 0, parent = parent }
			function sp.set() sp.frames += 1 end
			function sp.destroy() sp.gone = true end
			table.insert(sprites, sp)
			return sp
		end,
		frameAt = function() return 1 end,
		sizeOn = function(s) return s end,
	})
	local EW = req("Client/lune/ui/eventWindow")
	local S = T.layout
	local opened, ready, cdView = nil, {}, nil
	local ctx = {
		eventOpen = function(e) opened = e end,
		eventReady = function(id) return ready[id] == true end,
		countdown = function() return cdView end,
	}
	local function fits(tag)
		for _, it in texts do
			if type(it.value) == "string" and it.value ~= "" then
				local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small" -- (title = 배너의 이름 — 2026-11-28)
				local wd = pixelText.Measure(it.value, font)
				if wd > it.width and font == "body" and Lang.code ~= "ko" then
					wd = pixelText.Measure(it.value, "small")
				end
				expect(wd <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), wd, it.width))
				expect(not (Lang.code == "en" and Lang.hasHangul(Lang.t(it.value))), ("%s: 영문 화면에 한글이 남지 않는다 「%s」"):format(tag, Lang.t(it.value)))
			end
		end
		for _, b in buttons do
			local font = if (b.opts.h or 26) >= 26 and not b.opts.font then "body" else "small"
			local wd = pixelText.Measure(b.text, font)
			expect(wd <= b.w - 6, ("%s: 단추의 글이 든다 「%s」(%d / %d)"):format(tag, Lang.t(b.text), wd, b.w - 6))
		end
	end
	local function banners()
		local out = {}
		for _, g in groups do
			if not g.gone and string.sub(g.Name, 1, 7) == "Banner_" and not (g.parent and g.parent.gone) then
				table.insert(out, g)
			end
		end
		return out
	end
	local function build(now)
		EventTab.clock = function() return now end
		table.clear(texts)
		table.clear(buttons)
		table.clear(boxes)
		table.clear(groups)
		table.clear(pics)
		table.clear(sprites)
		local w, h = EW.size()
		expect(w + 36 <= 768 and h + 44 + 20 <= 432, ("스마트폰의 화면 틀(768x432)에 들어간다(%d x %d)"):format(w, h))
		return EW.build(frame("Body"), ctx, w, h), w, h
	end
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		-- 열린 이벤트가 없는 날
		local _, w0 = build(at(2026, 11, 24, 12))
		eq(#banners(), 0, code .. ": 11월 24일 — 배너 없음")
		local found = false
		for _, it in texts do
			found = found or it.value == T.words.empty
		end
		expect(found, code .. ": 「지금 열린 이벤트가 없습니다」")
		fits(code .. " 빈 창")
		eq(w0, S.w, code .. ": 창의 폭")
		-- 카운트다운의 날들(가장 긴 글: 7일 남음 · 오늘까지)
		for _, day in { 25, 28, 30 } do
			local _, w, h = build(at(2026, 11, day, 9))
			local bs = banners()
			eq(#bs, 1, ("%s: 11월 %d일 — 배너 하나"):format(code, day))
			eq(bs[1].Name, "Banner_countdown", code .. ": 그 배너 = 겨울 카운트다운")
			eq(h, S.h + S.foot, code .. ": 배너 하나의 높이")
			eq(bs[1].w, w, code .. ": 배너의 폭 = 창의 폭")
			fits(("%s 11월 %d일"):format(code, day))
		end
		build(at(2026, 12, 2, 20))
		fits(code .. " 12월 2일(오늘까지)")
		-- 겨울 이벤트가 시작한 날: 배너 둘 · 누르면 그 이벤트 · 노란 점
		ready = { countdown = true }
		opened = nil
		cdView = { phase = "claim", n = 5, got = 2, days = 8 }
		local view3, _, h2 = build(at(2026, 12, 3, 0))
		local bs = banners()
		eq(#bs, 2, code .. ": 12월 3일 — 배너 둘")
		eq(h2, 2 * S.h + S.gap + S.foot, code .. ": 배너 둘의 높이")
		eq(bs[2].y, S.h + S.gap, code .. ": 둘째 배너의 자리")
		-- 차례 = 곧 끝나는 이벤트가 위(2026-12-21 S830 — sim/eventTab.luau EventTab.list): 12월 3일에는 「첫눈 축제」(12-30까지)가 카운트다운의 보상 받기(12-31까지)보다 위
		local function named(list, id)
			for _, g in list do
				if g.Name == "Banner_" .. id then
					return g
				end
			end
			return nil
		end
		local bCd, bWn = named(bs, "countdown"), named(bs, "winter")
		expect(bCd ~= nil and bWn ~= nil, code .. ": 12월 3일 — 카운트다운 · 겨울 배너")
		eq(bs[1], bWn, code .. ": 먼저 끝나는 겨울 배너가 위")
		-- (2026-12-01 밤 2) 겨울 배너의 글: 이름 = 「첫눈 축제」 · 기간은 지금 것과 다음 것 둘만 · 모든 글이 눈 덮인 땅 위에
		do
			local named, spanLines, low = false, 0, 0
			for _, t in texts do
				if t.parent == bWn and t.shown then
					named = named or t.value == "첫눈 축제"
					if t.y >= S.spanY then
						spanLines += 1
						low = math.max(low, t.y + 10)
					end
				end
			end
			expect(named, code .. ": 12월 3일 — 겨울 배너의 이름 = 「첫눈 축제」")
			eq(spanLines, 2, code .. ": 겨울 배너의 기간 줄 = 지금(첫눈 축제) · 다음(설날 대축제) 둘")
			expect(low <= S.h - S.ground, ("%s: 기간 줄이 눈 덮인 땅 위에 든다(%d / %d)"):format(code, low, S.h - S.ground))
		end
		fits(code .. " 12월 3일")
		eq(#buttons, 2, code .. ": 「참여하기」 둘")
		expect(pics[1] ~= nil and pics[1].name == "etc_snow" and pics[2] ~= nil and pics[2].name == "ticket_star17", code .. ": 배너의 그림")
		bCd.press()
		expect(opened ~= nil and opened.id == "countdown" and opened.win == "countdown", code .. ": 첫 배너를 누르면 겨울 카운트다운의 창")
		for _, b in buttons do
			if b.parent == bWn then
				b.click()
			end
		end
		expect(opened ~= nil and opened.id == "winter" and opened.win == "winter", code .. ": 둘째 배너의 「참여하기」 = 겨울 이벤트의 창")
		expect(buttons[1].frame.ZIndex > 9, code .. ": 단추가 배너의 누름 칸 위에 있다")
		local dots = 0
		for _, b in boxes do
			if b.Name == "Ready" then
				dots += 1
				eq(b.parent, bCd, code .. ": 노란 점은 받을 것이 있는 배너에")
			end
		end
		eq(dots, 1, code .. ": 노란 점 하나")
		ready = {}
		-- 그림 판(2026-11-28): 카운트다운 배너의 도장 판(받은 칸 초록 · 찍힌 칸 금빛) · 눈꽃 달밤 배너의 펫 · 장마다 눈 · 펫
		local cells, green, lit = 0, 0, 0
		for _, b in boxes do
			if type(b.Name) == "string" and string.match(b.Name, "^Stamp%d$") then
				cells += 1
				eq(b.parent, bCd, code .. ": 도장 판은 카운트다운 배너에")
			end
		end
		for _, b in boxes do
			local p = b.parent
			if type(p) == "table" and type(p.Name) == "string" and string.match(p.Name, "^Stamp%d$") then
				if b.color == "green" then
					green += 1
				elseif type(b.color) ~= "string" and b.color ~= nil and (b.color.R or 0) > 0.5 then -- (금빛 #f2c45a — 빈 칸 #1b2436은 어둡다)
					lit += 1
				end
			end
		end
		eq(cells, 8, code .. ": 도장 판의 칸 여덟")
		expect(green == 2 and lit == 3, ("%s: 받은 칸 2 = 초록 · 찍힌 칸 3 = 금빛(%d · %d)"):format(code, green, lit))
		eq(#sprites, #EventTab.find("winter").pets, code .. ": 눈꽃 달밤 배너에 펫이 선다")
		expect(bound.LuneEventWindow ~= nil, code .. ": 장마다 눈 · 펫을 움직인다")
		local f0 = sprites[1] and sprites[1].frames or 0
		bound.LuneEventWindow()
		expect(sprites[1] ~= nil and sprites[1].frames > f0, code .. ": 장마다 펫의 장을 넘긴다")
		-- 서버의 도장 판이 바뀌면 다시 짓는다
		local nb = #buttons
		cdView = { phase = "claim", n = 5, got = 5, days = 8 }
		view3.refresh({ level = 1 })
		expect(#buttons > nb, code .. ": 도장 판이 바뀌면 배너를 다시 짓는다")
		view3.destroy()
		expect(bound.LuneEventWindow == nil, code .. ": 창을 닫으면 장마다의 일이 멈춘다")
		cdView = nil
		-- 배너 안의 것들이 배너 밖으로 나가지 않는다
		for _, it in texts do
			if it.parent == bs[1] or it.parent == bs[2] then
				expect(it.x >= 0 and it.x + it.width <= S.w and it.y >= 0 and it.y + 10 <= S.h - S.ground, ("%s: 글이 배너 안에 있다 「%s」(%d, %d)"):format(code, Lang.t(it.value), it.x, it.y))
			end
		end
		for _, b in buttons do
			expect(b.x + b.w <= S.w and b.y + (b.opts.h or 26) <= S.h - S.ground, code .. ": 단추가 배너 안에 있다")
		end
		-- 기간의 글과 「참여하기」가 겹치지 않는다(같은 높이의 줄)
		for _, it in texts do
			for _, b in buttons do
				if it.parent == b.parent and it.y + 10 > b.y and it.y < b.y + (b.opts.h or 26) and not it.opts.align then
					local wd = math.min(it.width, pixelText.Measure(it.value, "small"))
					expect(it.x + wd <= b.x, ("%s: 글이 단추와 겹치지 않는다 「%s」(%d / %d)"):format(code, Lang.t(it.value), it.x + wd, b.x))
				end
			end
		end
		-- 그 뒤의 날들
		build(at(2026, 12, 31, 12))
		eq(#banners(), 3, code .. ": 12월 31일 — 배너 셋")
		fits(code .. " 12월 31일")
		-- 크리스마스(2026-11-28): 12월 25일 = 배너 넷(2026-12-08 루돌프 레이싱이 셋째) · 넷째 = 크리스마스(펫 둘) · 「참여하기」 = 크리스마스 창
		--  (배너가 S.maxN(셋)보다 많으면 창은 셋의 높이 그대로 · 배너 칸이 스크롤 — 폰의 높이 368점 안)
		do
			local _, _, h3 = build(at(2026, 12, 25, 12))
			local b3 = banners()
			eq(#b3, 4, code .. ": 12월 25일 — 배너 넷")
			eq(h3, 3 * S.h + 2 * S.gap + S.foot, code .. ": 창의 높이 = 배너 셋(넷째부터는 스크롤)")
			local scroll = nil
			for _, g in groups do
				if g.Name == "Scroll" and not g.gone then
					scroll = g
				end
			end
			expect(scroll ~= nil and scroll.h == 3 * S.h + 2 * S.gap and scroll.contentH == 4 * S.h + 3 * S.gap, code .. ": 배너 칸이 스크롤한다(보이는 셋 · 속 넷)")
			for _, b in b3 do
				eq(b.parent, scroll, code .. ": 배너는 스크롤 칸 안에 " .. b.Name)
			end
			-- (2026-12-21 S830 사용자 「크리스마스 배너가 딱 가려져서 … 모르는사람은 평생 모를수밖에없어」: 곧 끝나는 이벤트가 위 — 크리스마스가 첫 배너 · 스크롤 없이 보인다)
			eq(b3[1].Name, "Banner_xmas", code .. ": 첫 배너 = 크리스마스(사흘짜리 — 가장 먼저 끝난다)")
			eq(b3[2].Name, "Banner_winter", code .. ": 둘째 배너 = 겨울 이벤트(첫눈 축제 12-30까지)")
			eq(b3[3].Name, "Banner_countdown", code .. ": 셋째 배너 = 카운트다운의 보상 받기(12-31까지)")
			eq(b3[4].Name, "Banner_race", code .. ": 넷째 배너 = 눈길 질주(1-27까지 — 스크롤)")
			expect(b3[1].y == 0, code .. ": 크리스마스 배너는 맨 위 자리")
			eq(b3[5], nil, code .. ": 다섯째 배너 없음(달빛 동행은 닫음)")
			fits(code .. " 12월 25일")
			eq(#sprites, #EventTab.find("winter").pets + #EventTab.find("race").pets + #EventTab.find("xmas").pets, code .. ": 눈꽃 달밤 · 루돌프 레이싱 · 크리스마스 배너에 펫이 선다")
			opened = nil
			for _, b in buttons do
				if b.parent == b3[1] then
					b.click()
				end
			end
			expect(opened ~= nil and opened.id == "xmas" and opened.win == "xmas", code .. ": 크리스마스 배너의 「참여하기」 = 크리스마스 창")
			for _, b in buttons do
				if b.parent == b3[4] then
					b.click()
				end
			end
			expect(opened ~= nil and opened.id == "race" and opened.win == "race", code .. ": 루돌프 레이싱 배너의 「참여하기」 = 레이스 창")
			-- 레이스 배너의 그림(S687: 내 캐릭터가 달린다 · 눈사람 · 얼음 결정 — 전에는 꼬마 루돌프 · 선물 상자)이 설명 줄 아래 · 눈 덮인 땅 위에 선다(설명 줄과 겹치지 않게 — 키 lineY + 12까지 · 달리는 동작은 가장 높은 장으로)
			local raceClip, seen = {}, {}
			for _, id in EventTab.find("race").pets do
				local who, clip = string.match(id, "^(.-)@(.+)$")
				if who == "me" then
					who = "riven" -- (WinterScene.ME_DEFAULT — 시험에서는 내 직업을 넣지 않았다)
				end
				raceClip[who or id] = clip or "idle"
			end
			expect(raceClip.riven == "run" and raceClip.pet_xm_rudolph == nil, code .. ": S687 레이스 배너 = 달리는 캐릭터(루돌프가 아니다)")
			for _, sp in sprites do
				local clip = sp.parent and raceClip[sp.who]
				if clip then
					seen[sp.who] = true
					local top = math.huge
					for _, f in sp.char.clips[clip].frames do
						top = math.min(top, S.h - S.ground - f[5])
					end
					expect(top >= S.lineY + 12, ("%s: 레이스 배너의 그림이 설명 줄 아래에 선다 %s(위 %d)"):format(code, sp.who, top))
				end
			end
			expect(seen.riven and seen.amb_snowman and seen.amb_xr_ice, code .. ": 레이스 배너에 셋이 선다(달리는 캐릭터 · 눈사람 · 얼음 결정)")
		end
		-- 12월 8일(레이스를 연 날): 배너 셋 · 스크롤 없음
		do
			build(at(2026, 12, 8, 12))
			eq(#banners(), 3, code .. ": 12월 8일 — 배너 셋(카운트다운의 보상 받기 · 겨울 이벤트 · 루돌프 레이싱)")
			local scroll = nil
			for _, g in groups do
				if g.Name == "Scroll" and not g.gone then
					scroll = g
				end
			end
			eq(scroll, nil, code .. ": 셋이면 스크롤하지 않는다")
			fits(code .. " 12월 8일")
		end
		build(at(2027, 1, 10, 12))
		eq(#banners(), 2, code .. ": 1월 10일 — 배너 둘")
		eq(banners()[1].Name, "Banner_winter", code .. ": 첫 배너 = 겨울 이벤트")
		eq(banners()[2].Name, "Banner_race", code .. ": 둘째 배너 = 루돌프 레이싱")
		eq(banners()[3], nil, code .. ": 셋째 배너 없음(달빛 동행은 닫음)")
		fits(code .. " 1월 10일")
		build(at(2027, 2, 7, 12))
		eq(#banners(), 3, code .. ": 2월 7일(설날) — 배너 셋")
		fits(code .. " 2월 7일")
		build(at(2027, 2, 11, 12))
		eq(#banners(), 1, code .. ": 2월 11일 — 배너 하나(상점만)")
		fits(code .. " 2월 11일")
		build(at(2027, 2, 15, 12))
		eq(#banners(), 0, code .. ": 2월 15일 — 배너 없음(달빛 동행은 닫음)")
		-- 다시 그리기: 앞의 것을 지우고 새로
		local view = build(at(2026, 12, 3, 0))
		local before = #banners()
		view.refresh()
		eq(#banners(), before, code .. ": 다시 그려도 배너의 수가 같다")
		-- 관리자 미리 보기(2026-11-24 밤 — 사용자: "날짜 상관없이 내가 어드민권한으로만 이벤트 구현되어있는거 쉽게 확인할수 있어야해"):
		--  관리자에게만 창 맨 아래에 줄 하나 — 날짜 단추(이벤트의 기간마다 첫날 · 마지막 날) · 「끔」 · 「이벤트 기록 지우기」(두 번 눌러야)
		do
			local sentDate, resets, shift = {}, 0, nil
			ctx.eventShift = function() return shift end
			ctx.eventPreview = function(d) table.insert(sentDate, d) end
			ctx.eventReset = function() resets += 1 end
			local function btn(name)
				local found = nil
				for _, b in buttons do
					if b.frame.Name == name and not b.frame.gone then
						found = b
					end
				end
				return found
			end
			EW.admin = false
			local _, _, h1 = build(at(2026, 12, 3, 0))
			expect(btn("DateOff") == nil and btn("DateReset") == nil, code .. ": 관리자가 아니면 미리 보기 줄이 없다")
			EW.admin = true
			local v2, _, h2 = build(at(2026, 12, 3, 0))
			eq(h2, h1 + EW.adminH(), code .. ": 관리자의 창은 관리자 줄만큼 높다")
			-- (2026-12-08 S680: 날짜가 열 개(레이스의 첫날 12-08이 더해졌다)면 날짜 단추가 두 줄 — 관리자 줄이 한 줄만큼 높다)
			local nd = #EventTab.keyDates()
			eq(EW.adminH(), S.adminH + (if EW.datesPerRow(nd) < nd then S.adminBtnH + 4 else 0), code .. ": 관리자 줄의 높이 = 날짜 단추의 줄 수만큼")
			fits(code .. " 관리자 줄(꺼짐)")
			local days = EventTab.keyDates()
			for _, day in days do
				expect(btn("Date_" .. EW.dateLabel(day)) ~= nil, code .. ": 날짜 단추 " .. EW.dateLabel(day))
			end
			expect(btn("DateOff") ~= nil and btn("DateOff").opts.main == true, code .. ": 꺼져 있으면 「끔」이 켜진 색")
			for _, b in buttons do
				expect(b.y + (b.opts.h or 26) <= h2 and b.x >= 0 and b.x + b.w <= S.w, code .. ": 단추가 창 안에 있다 「" .. b.text .. "」")
			end
			-- 내 상태가 와도(바뀐 것 없음) 다시 짓지 않는다 — 누르는 도중에 단추가 사라지지 않게
			local n = #buttons
			for _ = 1, 30 do
				v2.refresh({ level = 1 })
			end
			eq(#buttons, n, code .. ": 바뀐 것이 없으면 다시 짓지 않는다")
			btn("Date_12-03").click()
			eq(sentDate[#sentDate], "2026-12-03", code .. ": 날짜 단추는 그 날짜를 서버에 보낸다")
			btn("DateOff").click()
			eq(sentDate[#sentDate], "", code .. ": 「끔」은 빈 글")
			-- 켜진 모습: 그 날짜의 단추가 켜진 색 · 지금 보는 날짜가 적힌다
			shift = 12345
			v2.refresh({ level = 1 })
			expect(#buttons > n, code .. ": 미리 보기 날짜가 바뀌면 다시 짓는다")
			fits(code .. " 관리자 줄(켜짐)")
			expect(btn("Date_12-03").opts.main == true and btn("DateOff").opts.main ~= true, code .. ": 보는 날짜의 단추가 켜진 색")
			local told = false
			for _, it in texts do
				if it.value == Format.fill(T.words.adminOn, { ma = 12, da = 3 }) then
					told = true
				end
			end
			expect(told, code .. ": 「12월 3일로 보는 중」")
			-- 기록 지우기: 두 번
			btn("DateReset").click()
			eq(resets, 0, code .. ": 「이벤트 기록 지우기」는 한 번 눌러서는 지우지 않는다")
			eq(btn("DateReset").text, T.words.adminSure, code .. ": 「한 번 더」")
			btn("DateReset").click()
			eq(resets, 1, code .. ": 다시 누르면 지운다")
			EW.admin = false
			ctx.eventShift, ctx.eventPreview, ctx.eventReset = nil, nil, nil
		end
		-- 상태 글
		eq(EW.stateText({ def = EventTab.find("countdown"), span = 1, left = 0 }), string.gsub(T.words.last, "{name}", "출석"), code .. ": 오늘까지")
	end
	EventTab.clock = os.time
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	Lang.set("ko")
end
