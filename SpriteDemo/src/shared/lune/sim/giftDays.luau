-- 날마다 선물 하나 — 크리스마스(sim/xmas.luau)와 설 연휴(sim/seolday.luau)가 같이 쓰는 셈(2026-12-23 S846 — 크리스마스의 셈을 옮겨 하나로).
--  D = 자료 { tz, from, to, gifts = { { id, day, name, give } … }, words } · field = 계정의 겨울 기록(acct.wn) 안의 칸(xm · sld)
--  선물은 그날 0시(한국 시간)부터 마지막 날 끝까지 받는다(빠진 날은 뒤에 받아도 된다) · 계정에 한 번씩. 꼴 = 겨울 이벤트의 보상(sim/winter.luau Winter.give)
--  기록 = { got = { [선물] = true } } · 저장 = 받은 선물의 이름표들. 시계 = 겨울 이벤트의 시계(관리자의 미리 보기면 그 날짜)
local Winter = require(script.Parent.winter)
local Days = require(script.Parent.days)

local GiftDays = {}

function GiftDays.make(D, field: string)
	local M = {}
	M.DATA = D
	M.WORDS = D.words
	function M.at(ymd): number
		return Days.at(ymd, D.tz)
	end
	M.FROM = M.at(D.from)
	M.END = M.at(D.to) + 86400
	-- 지금(그 계정의 시계 — 관리자의 미리 보기면 옮긴 것)
	function M.nowOf(t): number
		return Winter.nowOf(t)
	end
	function M.on(at: number?): boolean
		local now = at or Winter.clock()
		return now >= M.FROM and now < M.END
	end
	-- 계정의 기록(겨울 기록 안)
	function M.rec(t)
		t[field] = if typeof(t[field]) == "table" then t[field] else { got = {} }
		t[field].got = if typeof(t[field].got) == "table" then t[field].got else {}
		return t[field]
	end
	-- 저장의 꼴: 받은 선물의 이름표들 · 되살리기(모르는 이름표는 버린다)
	local GIFT = {}
	for _, g in D.gifts do
		GIFT[g.id] = g
	end
	M.GIFT = GIFT
	function M.pack(r): { string }
		local out = {}
		for _, g in D.gifts do
			if r and r.got and r.got[g.id] then
				table.insert(out, g.id)
			end
		end
		return out
	end
	function M.unpack(v: any)
		local r = { got = {} }
		if typeof(v) == "table" then
			for _, id in v do
				if typeof(id) == "string" and GIFT[id] then
					r.got[id] = true
				end
			end
		end
		return r
	end
	-- 그 선물이 열렸는가(그날 0시가 지났고 기간이 끝나지 않았다)
	function M.open(g, at: number): boolean
		return at >= M.at(g.day) and at < M.END
	end
	-- 화면의 판: { on, left(끝까지 남은 초), gifts = { { id, name, day, give, open, got } … }, ready(지금 받을 수 있는 수) }
	function M.view(t, at: number?)
		at = at or M.nowOf(t)
		local r = M.rec(t)
		local out = { on = M.on(at), left = math.max(0, M.END - at), gifts = {}, ready = 0 }
		for _, g in D.gifts do
			local open, got = M.open(g, at), r.got[g.id] == true
			table.insert(out.gifts, { id = g.id, name = g.name, day = g.day, give = g.give, open = open, got = got })
			if open and not got then
				out.ready += 1
			end
		end
		return out
	end
	-- 지금 받을 수 있는 수(메뉴 · 배너의 노란 점)
	function M.ready(t, at: number?): number
		at = at or M.nowOf(t)
		local r, n = M.rec(t), 0
		for _, g in D.gifts do
			if M.open(g, at) and not r.got[g.id] then
				n += 1
			end
		end
		return n
	end
	-- 받기: 열린 선물 가운데 받지 않은 것을 앞에서부터 모두 → 받은 수, 까닭(nil · "off" · "none" · 가방의 까닭), 새로 받은 칭호들
	function M.claim(t, acct, h, at: number?, band: number?): (number, string?, { string })
		at = at or M.nowOf(t)
		local titles = {}
		if not M.on(at) then
			return 0, "off", titles
		end
		local r = M.rec(t)
		local n = 0
		for _, g in D.gifts do
			if M.open(g, at) and not r.got[g.id] then
				local ok, why, got = Winter.give(acct, h, g.give, band)
				if not ok then
					return n, why, titles
				end
				r.got[g.id] = true
				n += 1
				for _, id in got or {} do
					table.insert(titles, id)
				end
			end
		end
		return n, if n == 0 then "none" else nil, titles
	end
	-- 관리자의 「이벤트 물품 모두 받기」가 함께 주는 것: 선물들의 보상 { { k, id } … }(탈것 · 펫 · 꾸밈 · 칭호만 쓰인다)
	function M.allGoods()
		local out = {}
		for _, g in D.gifts do
			for _, r in g.give do
				table.insert(out, r)
			end
		end
		return out
	end
	return M
end

return GiftDays
