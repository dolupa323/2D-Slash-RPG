-- 겨울 카운트다운의 셈(공방 js/lune/design/winter.js — 2026-11-24).
--  사용자: "겨울이벤트 카운트다운 이벤트는 11월 25일부터~ 12월 2일까지고 겨울이벤트 시작은 12월 3일 부터 시작이야
--   카운트 다운 보상은 출석은 카운트다운때 하는거고 , 보상수령은 겨울이벤트 시작하고 수령할수있는거야"
--  같은 날: "카운트다운 보상 좀더 상향되어야해요 140제 17성 확정강화권 이런것도 넣고 윤슬조각 몇개 넣고 좀더 탐나는보상으로 설계되어야합니다"
--  계정의 표 acct.cd = { id = 어느 카운트다운의 것, n = 찍은 도장, got = 받은 칸(앞에서부터), last = 마지막으로 찍은 날(날 번호) }
--  카운트다운 동안(from ~ to) 그날 처음 캐릭터로 들어오면 도장이 하나 찍힌다(checkIn — 출석과 같은 때 · 계정에 하루 하나 · 이어서 오지 않아도 쌓인다).
--  받기(claim)는 open부터 claimTo의 끝까지만 — 받지 않은 칸을 앞에서부터 모두 · 가방이 차면 거기서 멈춘다 · 칸 title.at개를 다 받으면 그 캐릭터에게 칭호.
--  칸의 보상 = [물건, 수]들: 물건은 소비 · 기타 아이템의 이름표, 또는 dustBox · moneyBag(달빛 상점의 달가루 상자 · 달돈 주머니 — 받는 계정의 가장 높은 레벨대의 것).
--  날은 한국 시간(세계 표준시 +tz)으로 센다. 화면을 모르는 셈 — 서버(world.luau) · 창(client ui/countdownWindow.luau) · 시험이 같이 쓴다.
local D = require(script.Parent.Parent.data["winter.generated"]).countdown
local Gift = require(script.Parent.gift)
local Items = require(script.Parent.items)
local Titles = require(script.Parent.titles)

local Countdown = {}
Countdown.DATA = D
Countdown.WORDS = D.words
Countdown.clock = os.time -- (the automatic tests replace it - every function below reads the time here when it is not given)
-- 관리자의 이벤트 미리 보기(2026-11-24 밤 — 사용자: "날짜 상관없이 내가 어드민권한으로만 이벤트 구현되어있는거 쉽게 확인할수 있어야해"):
--  기록(t — 계정의 것)에 저장하지 않는 칸 shift(초)가 있으면 그 계정에게만 지금 = 시계 + shift. 서버 world.luau의 World.eventPreview가 관리자의 기록에만 단다(pack은 이 칸을 적지 않는다)
function Countdown.nowOf(t: any): number
	return Countdown.clock() + ((typeof(t) == "table" and typeof(t.shift) == "number" and t.shift) or 0)
end

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

-- [연, 월, 일]의 날 번호(1970-01-01 = 0) — os.time(표)는 컴퓨터의 시간대를 타서 쓰지 않는다
local function civil(y: number, m: number, d: number): number
	if m <= 2 then
		y -= 1
	end
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local doy = math.floor((153 * (m + (if m > 2 then -3 else 9)) + 2) / 5) + d - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return era * 146097 + doe - 719468
end

-- 그 날(한국 시간)의 0시 = 세계 표준시의 초
function Countdown.at(ymd): number
	return civil(ymd[1], ymd[2], ymd[3]) * 86400 - D.tz * 3600
end

Countdown.FROM = Countdown.at(D.from) -- 출석이 시작하는 때
Countdown.OPEN = Countdown.at(D.open) -- 보상을 받기 시작하는 때(겨울 이벤트의 시작)
Countdown.END = Countdown.at(D.claimTo) + 86400 -- 받는 기간이 끝나는 때

-- 날 번호(한국 시간의 자정마다 하나씩)
function Countdown.dayOf(now: number): number
	return math.floor((now + D.tz * 3600) / 86400)
end

-- 지금: "before"(아직) · "count"(출석하는 날들) · "claim"(받는 기간) · "over" — 둘째 값 = 겨울 이벤트까지 남은 날(count일 때: 첫날 8 … 마지막 날 1)
function Countdown.phase(at: number?): (string, number)
	local now = at or Countdown.clock()
	if now < Countdown.FROM then
		return "before", 0
	elseif now < Countdown.OPEN then
		return "count", Countdown.dayOf(Countdown.OPEN) - Countdown.dayOf(now)
	elseif now < Countdown.END then
		return "claim", 0
	end
	return "over", 0
end

-- 메뉴에 보이는 때(출석하는 날들 · 받는 기간)
function Countdown.shown(at: number?): boolean
	local p = Countdown.phase(at)
	return p == "count" or p == "claim"
end

-- ---------- 보상 ----------
local BOX = { dustBox = "bm_dust_", moneyBag = "bm_money_" } -- 달빛 상점의 상자 · 주머니(레벨대마다 하나 — bm_dust_150 …)

-- 그 레벨의 레벨대(달가루 상자 · 달돈 주머니가 있는 레벨대 가운데 그 레벨을 넘지 않는 가장 높은 것 — 150 · 140 … 10 · 1)
function Countdown.bandOf(level: number): number
	local best = 1
	for _, g in Items.data.GOODS do
		local b = tonumber(string.match(g.id, "^bm_dust_(%d+)$"))
		if b and b <= level and b > best then
			best = b
		end
	end
	return best
end

-- 칸 k의 물건들 { { what = 설계의 이름("bm_exp" · "dustBox" …), id = 가방에 들어가는 물건, n = 수, box = 상자 · 주머니인가 } … } — band = 받는 계정의 레벨대
function Countdown.parts(k: number, band: number?): { any }
	local out = {}
	for _, e in D.rewards[k] or {} do
		local head = BOX[e[1]]
		table.insert(out, { what = e[1], id = if head then head .. tostring(band or 1) else e[1], n = e[2], box = head ~= nil })
	end
	return out
end

-- 칸 k를 꾸러미로(sim/gift.luau — 다 들어가지 않으면 하나도 주지 않는다)
function Countdown.gift(k: number, band: number?)
	local items = {}
	for _, p in Countdown.parts(k, band) do
		items[p.id] = (items[p.id] or 0) + p.n
	end
	return { items = items }
end

function Countdown.new()
	return { id = D.id, n = 0, got = 0, last = -1, bp = false } -- (bp = 밀린 도장을 이미 받았는가 — 2026-12-06)
end

function Countdown.pack(t)
	return { id = t.id, n = t.n, got = t.got, last = t.last, bp = t.bp == true }
end

-- 저장된 것(없거나 · 다른 카운트다운의 것이거나 · 꼴이 이상하면 새 판)
function Countdown.unpack(v: any)
	local t = Countdown.new()
	if typeof(v) ~= "table" or v.id ~= D.id then
		return t
	end
	t.n = if whole(v.n, 0, D.days) then v.n else 0
	t.got = if whole(v.got, 0, t.n) then v.got else 0
	t.last = if whole(v.last, -1, 1e7) then v.last else -1
	t.bp = v.bp == true
	return t
end

-- 밀린 도장(2026-12-06 — 공방 winter.js countdown.backPay · 사용자 "지금 12월6일이니까 못받은 도장 채워주고"):
--  도장을 찍을 수 없던 날(backPay.from ~ to) 가운데 오늘 전의 날 수 — 받는 기간에 처음 들어올 때 계정에 한 번(오늘의 도장은 보충 도장이 따로 찍는다)
function Countdown.backPayDays(t, at: number?): number
	local bp = D.backPay
	local now = at or Countdown.nowOf(t)
	if typeof(bp) ~= "table" or t.bp == true or Countdown.phase(now) ~= "claim" then
		return 0
	end
	local a = Countdown.dayOf(Countdown.at(bp.from))
	local b = math.min(Countdown.dayOf(Countdown.at(bp.to)), Countdown.dayOf(now) - 1)
	return math.max(0, b - a + 1)
end

-- 보충 도장을 받는 계정인가(2026-12-05 — 공방 winter.js countdown.makeUp): 받는 기간 · 도장이 min개 이상 · 아직 여덟 개가 안 된다.
--  사용자 "카운트다운 출석체크 왜고장난거야? 맨날접속했는데" — 퍼블리시 전에 열린 옛 서버에서 논 날은 도장이 빠졌고 어느 날인지는 기록에 없다
function Countdown.makeUpOn(t, at: number?): boolean
	local mk = D.makeUp
	return typeof(mk) == "table" and Countdown.phase(at or Countdown.nowOf(t)) == "claim" and t.n >= (mk.min or 1) and t.n < D.days
end

-- 오늘 처음이면 도장을 찍는다(출석하는 날들에만 — 받는 기간에는 보충 도장: 위). 새로 찍혔으면 true
function Countdown.checkIn(t, at: number?): boolean
	at = at or Countdown.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Countdown.clock()
	-- 밀린 도장 먼저(받는 기간에 처음 들어올 때 계정에 한 번 — 2026-12-06)
	local back = false
	if Countdown.phase(now) == "claim" and typeof(D.backPay) == "table" and t.bp ~= true then
		local k = Countdown.backPayDays(t, now)
		t.bp = true
		if k > 0 and t.n < D.days then
			t.n = math.min(D.days, t.n + k)
			back = true
		end
	end
	if Countdown.phase(now) ~= "count" and not Countdown.makeUpOn(t, now) then
		return back
	end
	local day = Countdown.dayOf(now)
	if t.last == day or t.n >= D.days then
		return back
	end
	t.last = day
	t.n += 1
	return true
end

-- 지금 받을 수 있는 칸의 수(받는 기간이 아니면 0 — 「메뉴」 단추의 점)
function Countdown.ready(t, at: number?): number
	at = at or Countdown.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	return if Countdown.phase(at) == "claim" then t.n - t.got else 0
end

-- 받지 않은 칸을 앞에서부터 모두 받는다. band = 받는 계정의 가장 높은 레벨대(상자 · 주머니의 크기 — 없으면 그 캐릭터의 레벨로).
--  돌려주는 것: 받은 칸의 수 · 못 받은 까닭("early" · "late" · 가방의 까닭) · 칭호를 받았으면 그 이름표
function Countdown.claim(t, h, at: number?, band: number?): (number, string?, string?)
	at = at or Countdown.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local p = Countdown.phase(at)
	if p == "before" or p == "count" then
		return 0, "early", nil
	elseif p ~= "claim" then
		return 0, "late", nil
	end
	local b = band or Countdown.bandOf(h.level or 1)
	local claimed, title = 0, nil
	while t.got < t.n do
		local ok, why = Gift.give(h, Countdown.gift(t.got + 1, b))
		if not ok then
			return claimed, why or "full", title
		end
		t.got += 1
		claimed += 1
		if t.got == D.title.at and Titles.give(h, D.title.id) then
			title = D.title.id
		end
	end
	return claimed, nil, title
end

-- 화면에 보내는 것
function Countdown.view(t, at: number?)
	at = at or Countdown.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Countdown.clock()
	local p, d = Countdown.phase(now)
	return { phase = p, d = d, n = t.n, got = t.got, days = D.days, today = t.last == Countdown.dayOf(now), mk = Countdown.makeUpOn(t, now) or nil } -- (mk = 보충 도장을 받는 계정 — 창의 안내 한 줄)
end

return Countdown
