-- 크리스마스(2026-11-28 사용자: "12월 24일부터 26일까지는 크리스마스 이벤트 별도로 마을에 트리같은거 생기고 산타할아버지 날아다니고, 이벤트에 크리스마스 이벤트 뜨면서
--  유저들한테 여러 선물주면된다. 코인도 조금주고 이런저런 크리스마스 선물도주고") — 셈만 한다(서버 world.luau의 Xmas · 화면 ui/xmasWindow.luau · 시험 213).
--  자료 = 공방 design/winter.js의 WINTER.xmas(winter.generated의 xmas). 때 = 12월 24일 0시 ~ 26일 끝(한국 시간 — 겨울 이벤트의 시계 Winter.clock · 관리자의 미리 보기면 그 날짜).
--  선물은 날마다 하나: 그날 0시부터 26일 끝까지 받는다(빠진 날은 뒤에 받아도 된다) · 계정에 한 번씩. 꼴 = 겨울 이벤트의 보상(sim/winter.luau Winter.give — 칭호는 받는 캐릭터에).
--  기록 = 계정의 겨울 기록 t = acct.wn의 xm = { got = { [선물] = true } }(겨울 기록과 같이 저장 · 같이 지운다)
local WN = require(script.Parent.Parent.data["winter.generated"])
local Winter = require(script.Parent.winter)

local Xmas = {}
local D = WN.xmas
Xmas.DATA = D
Xmas.WORDS = D.words

-- [연, 월, 일](한국 시간의 0시)를 세계 표준시의 초로(sim/countdown.luau와 같은 셈)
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
function Xmas.at(ymd): number
	return civil(ymd[1], ymd[2], ymd[3]) * 86400 - D.tz * 3600
end
Xmas.FROM = Xmas.at(D.from)
Xmas.END = Xmas.at(D.to) + 86400

-- 지금(그 계정의 시계 — 관리자의 미리 보기면 옮긴 것)
function Xmas.nowOf(t): number
	return Winter.nowOf(t)
end
function Xmas.on(at: number?): boolean
	local now = at or Winter.clock()
	return now >= Xmas.FROM and now < Xmas.END
end

-- 계정의 기록(겨울 기록 안)
function Xmas.rec(t)
	t.xm = if typeof(t.xm) == "table" then t.xm else { got = {} }
	t.xm.got = if typeof(t.xm.got) == "table" then t.xm.got else {}
	return t.xm
end
-- 저장의 꼴: 받은 선물의 이름표들 · 되살리기(모르는 이름표는 버린다)
local GIFT = {}
for _, g in D.gifts do
	GIFT[g.id] = g
end
Xmas.GIFT = GIFT
function Xmas.pack(xm): { string }
	local out = {}
	for _, g in D.gifts do
		if xm and xm.got and xm.got[g.id] then
			table.insert(out, g.id)
		end
	end
	return out
end
function Xmas.unpack(v: any)
	local xm = { got = {} }
	if typeof(v) == "table" then
		for _, id in v do
			if typeof(id) == "string" and GIFT[id] then
				xm.got[id] = true
			end
		end
	end
	return xm
end

-- 그 선물이 열렸는가(그날 0시가 지났고 크리스마스가 끝나지 않았다)
function Xmas.open(g, at: number): boolean
	return at >= Xmas.at(g.day) and at < Xmas.END
end

-- 화면의 판: { on, left(끝까지 남은 초), gifts = { { id, name, day, give, open, got } … }, ready(지금 받을 수 있는 수) }
function Xmas.view(t, at: number?)
	at = at or Xmas.nowOf(t)
	local xm = Xmas.rec(t)
	local out = { on = Xmas.on(at), left = math.max(0, Xmas.END - at), gifts = {}, ready = 0 }
	do -- 산타 레이드(2026-12-02 — sim/santa.luau): 오늘 받은 수 · 쓰러뜨린 수 · 썰매
		local Santa = require(script.Parent.santa)
		local r = Santa.rec(t)
		out.raid = { n = if r.d == Santa.day(at) then r.n else 0, d = Santa.DATA.daily, k = r.k, s = Santa.DATA.sleighAt, sl = r.sl }
	end
	for _, g in D.gifts do
		local open, got = Xmas.open(g, at), xm.got[g.id] == true
		table.insert(out.gifts, { id = g.id, name = g.name, day = g.day, give = g.give, open = open, got = got })
		if open and not got then
			out.ready += 1
		end
	end
	return out
end
-- 지금 받을 수 있는 수(메뉴 · 배너의 노란 점)
function Xmas.ready(t, at: number?): number
	return Xmas.view(t, at).ready
end

-- 받기: 열린 선물 가운데 받지 않은 것을 앞에서부터 모두 → 받은 수, 까닭(nil · "off" · "none" · 가방의 까닭), 새로 받은 칭호들
function Xmas.claim(t, acct, h, at: number?, band: number?): (number, string?, { string })
	at = at or Xmas.nowOf(t)
	local titles = {}
	if not Xmas.on(at) then
		return 0, "off", titles
	end
	local xm = Xmas.rec(t)
	local n = 0
	for _, g in D.gifts do
		if Xmas.open(g, at) and not xm.got[g.id] then
			local ok, why, got = Winter.give(acct, h, g.give, band)
			if not ok then
				return n, why, titles
			end
			xm.got[g.id] = true
			n += 1
			for _, id in got or {} do
				table.insert(titles, id)
			end
		end
	end
	return n, if n == 0 then "none" else nil, titles
end

-- 관리자의 「이벤트 물품 모두 받기」가 함께 주는 것: 선물들의 보상 { { k, id } … }(탈것 · 펫 · 꾸밈 · 칭호만 쓰인다)
function Xmas.allGoods()
	local out = {}
	for _, g in D.gifts do
		for _, r in g.give do
			table.insert(out, r)
		end
	end
	return out
end

return Xmas
