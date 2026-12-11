-- 검은 발톱의 보상을 바뀐 보상으로(2026-12-11 S724 — 사용자 "발톱은 바뀐보상으로 지급을해야지").
--  까닭: 라이브(버전 3400까지)의 서리 주화(검은 발톱 조각 1 + 흑빙 결정 20)는 화심 장비(150제)와 바꿨다. S715부터 서리 주화는 흑빙 장비(170제)와 바꾼다.
--   검은 발톱(12-03 밤 공개 · 목요일 0시마다 한 번)을 깨고 서리 주화를 화심 장비에 쓴 사람은 바뀐 보상(흑빙)을 받지 못한 채다.
--  하는 일: 계정마다 한 번(새 버전에 처음 들어올 때) — 서리 주화를 화심 장비에 쓴 만큼 서리 주화를 돌려준다(이미 받은 화심 장비는 그대로 — 가진 것은 줄이지 않는다).
--   쓴 서리 주화 = 검은 발톱에서 받은 조각(격파마다 노말 1 · 하드 2 — 보스 자료) - 계정에 남은 조각 - 계정에 남은 서리 주화(모든 캐릭터의 가방 + 창고).
--    받은 조각: 지금 저장의 기록(캐릭터마다 「마지막으로 깬 주 · 난이도」) + 그 기록이 둘째 주(12-10 ~)면 첫 주(12-03 ~ 12-09)의 기록을 12-10 0시의 저장본에서 읽는다
--    (서버가 Account.unpack에 넘긴다 — 저장본을 읽지 못하면 첫 주에 하드로 깼다고 친다: 넉넉한 쪽).
--   돌려주는 수의 위 끝 = 계정이 가진 화심 장비의 주화 값(무기 5 · 방어구 2) — 조각을 상점에 판 것 · 첫 주를 넉넉하게 친 것을 화심 장비가 없는 사람에게 주지 않게.
--  알 수 없어 하지 않은 것: 하드 상자에서 아주 드물게 나온 화심 장비 완제(0.8%)는 누가 주웠는지 남지 않았다 — 알려 오면 관리 창으로 바꿔 준다.
--  주는 곳: 그때 하는 캐릭터의 가방(기타 탭) — 자리가 없으면 서버가 10초마다 다시(알림은 한 번).
local Weekly = require(script.Parent.weekly)
local Items = require(script.Parent.items)

local BcFix = {}
BcFix.ID = "bcfix1211" -- 계정의 evGift: 셈을 마쳤다(값 = 해)
BcFix.LEFT = "bcfix1211n" -- 계정의 evGift: 아직 주지 못한 서리 주화(값 - BASE) — evGift는 2000 ~ 3000의 수만 남는다(옛 버전의 서버도 지우지 않는다)
BcFix.BASE = 2000
BcFix.YEAR = 2026
BcFix.BOSS = "blackclaw"
BcFix.COIN = "etc_bc_coin" -- 서리 주화
BcFix.SHARD = "etc_bc_shard" -- 검은 발톱 조각
BcFix.OLD_SET = "fireheart" -- 라이브의 서리 주화가 사던 세트(화심)
BcFix.WEEK1 = 2970 -- 검은 발톱의 첫 주(Weekly.weekOf — 2026-12-03 22:03 공개 ~ 12-10 0시)
BcFix.READ_AT = 1796828400 -- 2026-12-10 0시(한국 시각) — 첫 주가 끝난 때의 저장본을 읽는다
-- 알림(이미 번역된 글을 쓴다): 받았다 = 「운영자의 선물 — 서리 주화 +n」(server gifts.luau의 것) · 가방이 가득 = 주간 보스의 「가방이 가득 차 「{item}」 {n}개를 받지 못했다」
BcFix.FULL = Weekly.DATA.words.boxShort

local function isTable(v: any): boolean
	return typeof(v) == "table"
end

-- 그 난이도로 한 번 깰 때 받는 조각(보스 자료의 pay.<난이도>.goods)
function BcFix.shardsOf(mode: any): number
	local b = Weekly.boss(BcFix.BOSS)
	local p = b and b.pay and b.pay[mode]
	local n = 0
	for _, g in (p and p.goods) or {} do
		if g.id == BcFix.SHARD then
			n += g.n or 0
		end
	end
	return n
end

local function recOf(raw: any): any
	local h = isTable(raw) and raw.hero
	local r = isTable(h) and h.rift
	local w = isTable(r) and r.week
	local e = isTable(w) and w[BcFix.BOSS]
	if isTable(e) and typeof(e.w) == "number" and (e.m == "normal" or e.m == "hard") then
		return e
	end
	return nil
end

-- 저장된 계정(아직 풀지 않은 것)에 셀 것이 있는가: 아직 세지 않았고 검은 발톱을 깬 캐릭터가 있다 → 서버가 첫 주의 저장본을 읽을지 정한다
function BcFix.needed(data: any): boolean
	if not isTable(data) or not isTable(data.chars) then
		return false
	end
	if isTable(data.evGift) and data.evGift[BcFix.ID] ~= nil then
		return false
	end
	for _, raw in data.chars do
		if recOf(raw) then
			return true
		end
	end
	return false
end

-- 12-10 0시의 저장본에서 첫 주에 깬 캐릭터 → 난이도. readAt(때) → (읽었나, 그때의 저장). 읽지 못하면 { fallback = true }
function BcFix.hist(readAt: (number) -> (boolean, any)): any
	local ok, old = readAt(BcFix.READ_AT)
	if not ok then
		return { fallback = true }
	end
	local w1 = {}
	if isTable(old) and isTable(old.chars) then
		for _, raw in old.chars do
			local e = recOf(raw)
			if e and e.w == BcFix.WEEK1 and typeof(raw.id) == "number" then
				w1[raw.id] = e.m
			end
		end
	end
	return { w1 = w1 }
end

-- 묶음 칸들(저장의 꼴 { 아이템, 수, 잠금? } · 빈 칸은 false)에서 그 아이템의 수
local function countRows(rows: any, id: string): number
	local n = 0
	if isTable(rows) then
		for _, row in rows do
			if isTable(row) and row[1] == id and typeof(row[2]) == "number" then
				n += row[2]
			end
		end
	end
	return n
end

-- 장비 줄들(저장의 꼴 — 8째 = 이름표)에서 화심 장비의 주화 값(무기 5 · 방어구 2)
local function gearValue(rows: any): number
	local v = 0
	if isTable(rows) then
		for _, row in rows do
			local u = isTable(row) and typeof(row[8]) == "string" and Items.unique(row[8]) or nil
			if u and u.set == BcFix.OLD_SET then
				v += u.cost or 0
			end
		end
	end
	return v
end

-- 계정 하나를 센다(data = 저장된 계정 · hist = BcFix.hist의 것).
--  돌려주는 것: { got = 받은 조각, shard = 남은 조각, coin = 남은 서리 주화, gear = 화심 장비의 주화 값, give = 돌려줄 서리 주화, fb = 저장본을 읽지 못했나, c = 캐릭터마다 { id, name, m = 지금 기록의 난이도, w = 그 주, w1 = 첫 주의 난이도 } }
function BcFix.count(data: any, hist: any): any
	local out = { got = 0, shard = 0, coin = 0, gear = 0, give = 0, fb = isTable(hist) and hist.fallback == true or nil, c = {} }
	local w1 = isTable(hist) and isTable(hist.w1) and hist.w1 or {}
	for _, raw in (isTable(data) and isTable(data.chars) and data.chars) or {} do
		local e = recOf(raw)
		if e then
			local first = nil
			if e.w > BcFix.WEEK1 then
				first = if out.fb then "hard" else w1[raw.id] -- (읽지 못했으면 첫 주에 하드로 깼다고 친다 — 넉넉한 쪽)
			end
			out.got += BcFix.shardsOf(e.m) + (if first then BcFix.shardsOf(first) else 0)
			table.insert(out.c, { id = raw.id, name = raw.name, m = e.m, w = e.w, w1 = first or false })
		end
		local bag = isTable(raw) and isTable(raw.hero) and raw.hero.bag or nil
		if isTable(bag) then
			for _, tab in { "etc", "use" } do
				out.shard += countRows(bag[tab], BcFix.SHARD)
				out.coin += countRows(bag[tab], BcFix.COIN)
			end
			out.gear += gearValue(bag.gear) + gearValue(bag.equip)
		end
	end
	local store = isTable(data) and data.store
	if isTable(store) then
		for _, tab in { "etc", "use" } do
			out.shard += countRows(store[tab], BcFix.SHARD)
			out.coin += countRows(store[tab], BcFix.COIN)
		end
		out.gear += gearValue(store.gear)
	end
	out.give = math.max(0, math.min(out.got - out.shard - out.coin, out.gear))
	return out
end

-- 계정에 적는다(Account.unpack이 부른다 — 들어올 때 한 번). hist가 없으면(들어올 때가 아닌 읽기: 선물 · 관리 창) 아무것도 하지 않는다. 센 것을 돌려준다(셌으면)
function BcFix.apply(acct, data: any, hist: any): any
	if not isTable(hist) or acct.evGift[BcFix.ID] ~= nil then
		return nil
	end
	local r = BcFix.count(data, hist)
	acct.evGift[BcFix.ID] = BcFix.YEAR
	if r.give > 0 then
		acct.evGift[BcFix.LEFT] = BcFix.BASE + r.give
	end
	return r
end

-- 아직 주지 못한 서리 주화
function BcFix.left(acct): number
	local v = acct and acct.evGift and acct.evGift[BcFix.LEFT]
	return if typeof(v) == "number" and v > BcFix.BASE then v - BcFix.BASE else 0
end

-- 그 캐릭터의 가방에 넣는다 → 넣은 수(0 = 넣을 것이 없거나 자리가 없다 · full = 자리가 없었다)
function BcFix.give(acct, h): (number, boolean)
	local n = BcFix.left(acct)
	if n <= 0 then
		return 0, false
	end
	local Bag = require(script.Parent.bag)
	if Bag.room(h, BcFix.COIN) >= n and Bag.give(h, BcFix.COIN, n) then
		acct.evGift[BcFix.LEFT] = nil
		return n, false
	end
	return 0, true
end

return BcFix
