-- 이벤트 창의 셈(공방 js/lune/design/winter.js의 EVENT_TAB — 2026-11-24).
--  사용자: "이벤트 탭도 만들고 이벤트 탭에서 이벤트 기간이랑 이런거 좀 볼수있게 배너형식으로도 만들어서 넣고 , 누르면 이벤트 ui 로 연결되게 하고 ,
--   카운트 다운이랑 , 겨울이벤트 다 만들어서 넣으면된다. 공개만 각각 일시가 되면 공개되게 하면되는거야"
--  이벤트마다 기간(spans — 이름 · 시작하는 날 · 끝나는 날)이 하나 이상. 배너는 첫 기간이 시작하는 날 0시(한국 시간)부터 마지막 기간이 끝나는 날의 끝까지만 보인다.
--  화면을 모르는 셈 — 창(client ui/eventWindow.luau) · 시험이 같이 쓴다.
local D = require(script.Parent.Parent.data["winter.generated"]).tab
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local EventTab = {}
EventTab.DATA = D
EventTab.WORDS = D.words
EventTab.clock = os.time -- (the automatic tests replace it)


-- [연, 월, 일]의 날 번호(한국 시간의 날)
function EventTab.dayAt(ymd): number
	return Days.civil(ymd[1], ymd[2], ymd[3])
end

-- 지금의 날 번호(한국 시간의 자정마다 하나씩)
function EventTab.dayOf(now: number): number
	return Days.dayOf(now, D.tz)
end

-- 그 이벤트의 지금: 보이지 않으면 nil.
--  { def = 이벤트, span = 지금의 기간의 차례(기간들 사이의 빈 날이면 nil) , left = 그 기간이 끝나는 날까지 남은 날(오늘이 마지막 날이면 0) ·
--    next = 다음에 시작하는 기간의 차례(빈 날일 때) · wait = 그때까지 남은 날 }
function EventTab.state(e, now: number?)
	local day = EventTab.dayOf(now or EventTab.clock())
	local first, last = EventTab.dayAt(e.spans[1].from), EventTab.dayAt(e.spans[#e.spans].to)
	if day < first or day > last then
		return nil
	end
	for k, sp in e.spans do
		local a, b = EventTab.dayAt(sp.from), EventTab.dayAt(sp.to)
		if day >= a and day <= b then
			return { def = e, span = k, left = b - day }
		elseif day < a then
			return { def = e, next = k, wait = a - day }
		end
	end
	return nil
end

-- 그 계정의 배너(personal — 날짜가 아니라 그 계정의 것: 2026-12-05 병아리 지원). 화면(boot)이 내 상태를 받을 때 정한다:
--  EventTab.mine[이름표] = { text = 오른쪽 위의 지금(「Lv.12 · 졸업 Lv.100」), lines = 기간 줄 자리의 글 { … } } · 없으면 그 배너는 보이지 않는다
EventTab.mine = {} :: { [string]: any }

-- 배너의 차례를 정하는 수(작을수록 위): 지금 열려 있는 기간이 끝나기까지 남은 날 · 기간 사이의 빈 날이면 그 뒤 · 그 계정의 배너(날짜가 없다)는 맨 뒤
local function rank(st): number
	if st.personal then
		return 1e9
	elseif st.span then
		return st.left
	end
	return 1e6 + (st.wait or 0)
end
-- 지금 보이는 이벤트들 — personal = 그 계정의 것(EventTab.mine에 있을 때만 · { def, personal = mine의 그 줄 })
--  차례 = 곧 끝나는 이벤트가 위(2026-12-21 S830 사용자 「크리스마스 배너가 딱 가려져서 미리아는사람만 스크롤 내려서보고 모르는사람은 평생 모를수밖에없어」):
--   그 전에는 설계에 적힌 차례 그대로라 12월 24 ~ 26일에 「겨울 카운트다운」 · 「눈꽃 달밤」 · 「눈길 질주」 다음 넷째가 「크리스마스」 — 한 번에 셋(layout.maxN)만 보여 스크롤해야 나왔다.
--   남은 날이 같으면 설계의 차례 그대로.
function EventTab.list(now: number?): { any }
	local out = {}
	for i, e in D.list do
		if e.personal then
			local m = EventTab.mine[e.id]
			if m then
				table.insert(out, { def = e, personal = m, at = i })
			end
		else
			local st = EventTab.state(e, now)
			if st then
				st.at = i
				table.insert(out, st)
			end
		end
	end
	table.sort(out, function(x, y)
		local rx, ry = rank(x), rank(y)
		if rx ~= ry then
			return rx < ry
		end
		return x.at < y.at
	end)
	return out
end

-- Studio에서만 쓰는 미리 보기(서버 world.luau · 화면 boot.luau가 Studio일 때만 부른다 — 게임에서는 불리지 않는다):
--  text = "2026-12-05" 꼴의 날짜면 이벤트 창 · 겨울 카운트다운 · 겨울 이벤트의 시계를 그 날 정오(한국 시간)부터 흐르게 한다 → 옮긴 초(날짜가 아니면 nil — 아무것도 바꾸지 않는다)
function EventTab.previewDate(text: any): number?
	if typeof(text) ~= "string" then
		return nil
	end
	local y, m, d = string.match(text, "^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
	if not y then
		return nil
	end
	local shift = Days.civil(tonumber(y) :: number, tonumber(m) :: number, tonumber(d) :: number) * 86400 - D.tz * 3600 + 12 * 3600 - os.time()
	local function clock(): number
		return os.time() + shift
	end
	EventTab.clock = clock
	require(script.Parent.countdown).clock = clock
	require(script.Parent.winter).clock = clock
	return shift
end

-- 관리자의 이벤트 미리 보기(2026-11-24 밤): 그 날짜(글 "2026-12-03")의 낮 12시(한국 시간)가 지금이 되는 shift(초) — 꼴이 아니면 nil
function EventTab.shiftOf(text: any): number?
	if typeof(text) ~= "string" then
		return nil
	end
	local y, m, d = string.match(text, "^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
	local mn, dn = tonumber(m) or 0, tonumber(d) or 0
	if not y or mn < 1 or mn > 12 or dn < 1 or dn > 31 then
		return nil
	end
	return Days.civil(tonumber(y) :: number, tonumber(m) :: number, tonumber(d) :: number) * 86400 - D.tz * 3600 + 12 * 3600 - os.time()
end
-- (화면만 부른다 — 화면은 한 사람의 것이다. 서버는 기록의 shift를 쓴다) 세 시계를 shift초만큼 옮긴다 · nil이면 제자리로
--  (바탕 = EventTab.baseClock — 화면은 서버의 시각으로 바꿔 둔다(boot · 2026-12-11 S722). 전에는 기기의 시계(os.time)로 되돌려, 미리 보기를 끄면 겨울 시계까지 기기의 시계가 됐다)
EventTab.baseClock = os.time
function EventTab.shiftClock(shift: number?)
	local base = EventTab.baseClock
	local clock = base
	if typeof(shift) == "number" and shift ~= 0 then
		clock = function(): number
			return base() + shift
		end
	end
	EventTab.clock = clock
	require(script.Parent.countdown).clock = clock
	require(script.Parent.winter).clock = clock
end
-- 미리 볼 만한 날짜들(이벤트의 기간마다 첫날 · 마지막 날 — 차례대로 · 겹치는 것은 하나): { { y, m, d } … }
function EventTab.keyDates()
	local seen, list = {}, {}
	for _, e in D.list do
		for i, sp in e.spans do
			-- (2026-12-01 밤 2: 다음 기간이 바로 이어 시작하면 이 기간의 끝 날은 넣지 않는다 — 다음 기간의 첫날이 그 경계를 보인다 · 첫눈 축제의 끝 12-30 = 오로라 새해의 첫날 12-31 앞)
			local nx = e.spans[i + 1]
			local joined = nx ~= nil and e.faces ~= nil and e.faces[i + 1] ~= nil and EventTab.dayAt(nx.from) == EventTab.dayAt(sp.to) + 1
			for _, day in if joined then { sp.from } else { sp.from, sp.to } do
				local k = day[1] * 10000 + day[2] * 100 + day[3]
				if not seen[k] then
					seen[k] = true
					table.insert(list, { day[1], day[2], day[3], k = k })
				end
			end
		end
	end
	table.sort(list, function(x, y)
		return x.k < y.k
	end)
	return list
end

-- 배너의 얼굴(2026-12-01 밤 2 — 「첫눈 축제」 · 「오로라 새해」가 다른 이벤트처럼): 지금의 기간(st.span · 빈 날이면 st.next)의 faces를 이벤트 위에 덮는다
--  → { name, line, tone, pets } (faces가 없거나 그 기간의 것이 없으면 이벤트의 것)
function EventTab.face(st)
	local e = st.def
	local fc = e.faces and e.faces[st.span or st.next or 0]
	return {
		name = (fc and fc.name) or e.name,
		line = (fc and fc.line) or e.line,
		tone = (fc and fc.tone) or e.tone,
		pets = (fc and fc.pets) or e.pets, icon = (fc and fc.icon) or e.icon,
	}
end

-- 그 이름표의 이벤트
function EventTab.find(id: string)
	for _, e in D.list do
		if e.id == id then
			return e
		end
	end
	return nil
end

return EventTab
