-- 출석 보상의 셈 — 계정에 하루 한 칸, 한 달에 28칸(공방 js/lune/design/attend.js — 2026-10-15 · 사용자: "출석보상, 업적 만들어야합니다"; 판 · 수 · 보상은 제 제안).
--  계정의 표 acct.att = { m = 그 판의 달(연*100 + 월 · 한국 시간), n = 찬 칸, p = 받은 칸 { [칸] = true }, last = 마지막으로 찬 날(날 번호), total = 지금까지 출석한 날 }
--  그날 처음 캐릭터로 들어오면(어느 캐릭터든) 칸이 하나 찬다(checkIn).
--  받기 = 찬 칸 가운데 고른 칸 하나만(claim(t, h, 칸) — 2026-11-30 사용자: "출석체크나, 패스나 아이템을 한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해" ·
--   그 전: 「받기」 한 번에 받지 않은 칸을 앞에서부터 모두 · 저장은 「앞에서 받은 수 got」 하나였다 — 그 기록은 「1 ~ got 칸을 받았다」로 읽는다). 가방이 차면 그 칸은 그대로 남는다.
--  달이 바뀌면 새 판. 받지 않은 칸은 우편 mail에 적어 두고(2026-12-03 사용자 "우편으로주고" — 그 전: 사라졌다) 그 계정으로 들어온 캐릭터의 가방에 넣는다(mailOut — 가방이 차면 남는다).
--  하루 · 달은 한국 시간(세계 표준시 +9)으로 센다 — 일일 의뢰와 같다.
local D = require(script.Parent.Parent.data["attend.generated"])
local Gift = require(script.Parent.gift)
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local Attend = {}
Attend.DATA = D
Attend.WORDS = D.words

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

-- 날 번호(한국 시간의 자정마다 하나씩)
function Attend.dayOf(now: number): number
	return Days.dayOf(now, D.offset)
end

-- 달(연*100 + 월 · 한국 시간)
function Attend.monthOf(now: number): number
	local t = os.date("!*t", math.floor(now + D.offset * 3600)) :: any
	return t.year * 100 + t.month
end

Attend.MAIL_MAX = 200 -- 우편에 쌓아 두는 칸의 수(일곱 달 남짓 — 넘으면 오래된 것부터 버린다 · 제가 정한 것)

function Attend.new()
	return { m = 0, n = 0, p = {}, last = -1, total = 0, mail = {} }
end

-- 받은 칸의 목록(작은 것부터)
local function listOf(p): { number }
	local out = {}
	for k in p do
		table.insert(out, k)
	end
	table.sort(out)
	return out
end

function Attend.pack(t)
	return { m = t.m, n = t.n, p = listOf(t.p), last = t.last, total = t.total, mail = if t.mail and #t.mail > 0 then table.clone(t.mail) else nil }
end

-- 저장된 것(없거나 꼴이 이상하면 새 판). 옛 기록(got = 앞에서 받은 수 — 2026-11-30 전)은 1 ~ got 칸을 받은 것으로 읽는다
function Attend.unpack(v: any)
	local t = Attend.new()
	if typeof(v) ~= "table" then
		return t
	end
	t.m = if whole(v.m, 0, 999912) then v.m else 0
	t.n = if whole(v.n, 0, D.days) then v.n else 0
	if typeof(v.p) == "table" then
		for _, k in v.p do
			if whole(k, 1, t.n) then
				t.p[k] = true
			end
		end
	end
	if whole(v.got, 1, t.n) then
		for k = 1, v.got do
			t.p[k] = true
		end
	end
	t.last = if whole(v.last, -1, 1e7) then v.last else -1
	t.total = if whole(v.total, 0, 1e6) then v.total else 0
	if typeof(v.mail) == "table" then
		for _, k in v.mail do
			if whole(k, 1, D.days) and #t.mail < Attend.MAIL_MAX then
				table.insert(t.mail, k)
			end
		end
	end
	return t
end

-- 오늘 처음이면 칸을 채운다(달이 바뀌었으면 새 판부터). 새로 찼으면 true
function Attend.checkIn(t, now: number): boolean
	local day = Attend.dayOf(now)
	if t.last == day then
		return false
	end
	local m = Attend.monthOf(now)
	if t.m ~= m then
		-- 지난 판의 받지 않은 칸 → 우편(위 — 2026-12-03)
		t.mail = t.mail or {}
		for k = 1, t.n do
			if not t.p[k] then
				table.insert(t.mail, k)
			end
		end
		while #t.mail > Attend.MAIL_MAX do
			table.remove(t.mail, 1)
		end
		t.m, t.n, t.p = m, 0, {}
	end
	t.last = day
	if t.n < D.days then
		t.n += 1
	end
	t.total += 1
	return true
end

-- 그 칸을 받았는가 · 받을 수 있는가(찼고 아직 받지 않았다)
function Attend.taken(t, k: any): boolean
	return t.p[k] == true
end
function Attend.can(t, k: any): boolean
	return whole(k, 1, t.n) and t.p[k] ~= true
end

-- 받을 칸의 수(찼고 아직 받지 않은 칸)
function Attend.ready(t): number
	local n = 0
	for k = 1, t.n do
		if not t.p[k] then
			n += 1
		end
	end
	return n
end

-- 그 칸 하나를 받는다 → 받았는가 · 못 받은 까닭("none" = 받을 수 없는 칸 — 아직 차지 않았거나 이미 받았다 · 그 밖 = 가방이 찼다: Gift.give의 까닭). 못 받으면 그 칸은 그대로 남는다
function Attend.claim(t, h, k: any): (boolean, string?)
	if not Attend.can(t, k) then
		return false, "none"
	end
	local ok, why = Gift.give(h, D.rewards[k])
	if not ok then
		return false, why or "full"
	end
	t.p[k] = true
	return true, nil
end

-- 우편의 칸들을 그 캐릭터의 가방에 넣는다(앞에서부터 · 가방이 차면 거기서 멈추고 남긴다) → 받은 칸 수 · 남은 칸 수
function Attend.mailOut(t, h): (number, number)
	t.mail = t.mail or {}
	local got = 0
	while #t.mail > 0 do
		local ok = Gift.give(h, D.rewards[t.mail[1]])
		if not ok then
			break
		end
		table.remove(t.mail, 1)
		got += 1
	end
	return got, #t.mail
end

-- 화면에 보내는 것: 그 판의 달(월) · 찬 칸 · 받은 칸의 목록(p) · 받을 칸의 수(ready) · 오늘 찼는가
function Attend.view(t, now: number)
	return { month = t.m % 100, n = t.n, p = listOf(t.p), ready = Attend.ready(t), days = D.days, today = t.last == Attend.dayOf(now) }
end

return Attend
