-- 병아리 지원의 셈(공방 js/lune/design/chick.js — 2026-12-05 S649).
--  사용자: "아예기존 캐릭터가없는 신규유저들에게 병아리지원이벤트 상시적용되는거 설계해서 만들어봐"
--  누가(2026-12-05 S650 사용자 "아예 캐릭터가 없는경우랑 레벨 50이하 캐릭터만 가진경우로 좀완화하자 / 그리고 병아리 이벤트+달빛버닝이 가능해야해"):
--   새 캐릭터를 만들 때 계정에 캐릭터가 없거나 모든 캐릭터가 Lv.openMax 이하면 그 새 캐릭터 = 병아리 캐릭터(계정에 한 번 · 상시 — 날짜로 끝나지 않는다 · Chick.open).
--   이미 있는 캐릭터는 되지 않는다(만들 때 정한다 — 달빛 버닝도 만들 때 정하니 한 캐릭터가 둘을 함께 받는다). (그 전 S649: acct.next == 1의 첫 캐릭터만)
--   졸업(Lv.grad) 전에 그 캐릭터를 지우면 다음에 만드는 캐릭터가 병아리가 된다(받은 보상은 그대로 받은 것).
--   S651 사용자 "레밸은 높아도 시작한지 5일 이내라면 키운캐릭터도 병아리지원받을수있고 이미완료한것도 보상받을수있게":
--   시작한 지 newDays일 안의 계정은 레벨과 상관없이 받는다 — 새 캐릭터(만들 때 "fresh") · 이미 키운 캐릭터(Chick.pick — 창의 「이 캐릭터로 시작」) ·
--   지난 레벨의 성장 보상도 모두 받는다(takeLevel은 지금 레벨까지의 칸을 받게 한다).
--  계정의 표 acct.ck = {
--    id = 병아리 캐릭터의 번호(acct.chars의 id — 지워서 비었으면 false) · at = 시작한 때(초) · gd = 졸업했다(병아리 캐릭터가 Lv.grad에 닿았다) ·
--    got = 받은 성장 보상 { [레벨] = true } · an = 출석 칸 수(들어온 날 수 — days까지) · ad = 마지막으로 센 날(한국 시간의 날 번호) · ag = 받은 출석 칸 { [칸] = true } ·
--    told = 시작 알림을 보였다 · gt = 졸업 알림을 보였다
--  } · 아직 병아리가 없었던 계정 = acct.ck가 false(그때 받을 수 있는지는 Chick.open이 그 계정의 캐릭터 레벨로 본다).
--  보상의 꼴 · 주기 = 겨울 이벤트의 것(sim/winter.luau Winter.give — 교환 불가 장비 · 펫 · 이름표 · 칭호 · 달가루 · 물약 · 물건).
--  화면을 모르는 셈 — 서버(world.luau) · 창(client ui/chickWindow.luau) · 시험(245)이 같이 쓴다.
local D = require(script.Parent.Parent.data["chick.generated"])
local Winter = require(script.Parent.winter)
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local Chick = {}
Chick.DATA = D
Chick.WORDS = D.words
Chick.clock = os.time -- (the automatic tests replace it)

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end

local LV = {} -- 레벨 → 그 칸
for _, r in D.levels do
	LV[r.lv] = r
end
Chick.LEVEL = LV

-- 새 기록(병아리 캐릭터 cid로 시작)
function Chick.new(cid: number, now: number?)
	return { id = cid, at = now or Chick.clock(), gd = false, got = {}, an = 0, ad = 0, ag = {}, told = false, gt = false }
end

-- ---------- 저장 ----------
function Chick.pack(ck: any)
	if typeof(ck) ~= "table" then
		return false
	end
	local got, ag = {}, {}
	for _, r in D.levels do
		if ck.got[r.lv] then
			table.insert(got, r.lv)
		end
	end
	for k = 1, D.attend.days do
		if ck.ag[k] then
			table.insert(ag, k)
		end
	end
	return { id = ck.id, at = ck.at, gd = ck.gd == true, got = got, an = ck.an, ad = ck.ad, ag = ag, told = ck.told == true, gt = ck.gt == true }
end
function Chick.unpack(v: any)
	if typeof(v) ~= "table" then
		return false -- (없음 · 꼴이 틀림 = 받지 않는 계정 — 이 기능 전의 계정도)
	end
	local ck = Chick.new(if whole(v.id, 1, 1e9) then v.id else 0, if typeof(v.at) == "number" then v.at else 0)
	if v.id == false then
		ck.id = false
	elseif not whole(v.id, 1, 1e9) then
		return false
	end
	ck.gd = v.gd == true
	if typeof(v.got) == "table" then
		for _, lv in v.got do
			if LV[lv] then
				ck.got[lv] = true
			end
		end
	end
	ck.an = if whole(v.an, 0, D.attend.days) then v.an else 0
	ck.ad = if whole(v.ad, 0, 1e7) then v.ad else 0
	if typeof(v.ag) == "table" then
		for _, k in v.ag do
			if whole(k, 1, D.attend.days) then
				ck.ag[k] = true
			end
		end
	end
	ck.told = v.told == true
	ck.gt = v.gt == true
	return ck
end

-- ---------- 누가 ----------
-- 계정이 시작한 때 = 지금 있는 캐릭터 가운데 가장 먼저 만든 캐릭터의 만든 때(c.made · 모르면 0 = 오래됨) — 캐릭터가 없으면 nil (S651)
function Chick.startedAt(acct): number?
	local first = nil
	for _, c in (acct and acct.chars) or {} do
		local m = if typeof(c.made) == "number" then c.made else 0
		if first == nil or m < first then
			first = m
		end
	end
	return first
end
-- 시작한 지 newDays일(24시간 × newDays) 안인가(S651 사용자 "레밸은 높아도 시작한지 5일 이내라면 키운캐릭터도")
function Chick.isNew(acct, now: number?): boolean
	local s = Chick.startedAt(acct)
	return s ~= nil and s > 0 and (now or Chick.clock()) - s <= D.newDays * 86400
end
-- 이미 키운 캐릭터를 병아리로 정할 수 있는가(창의 「이 캐릭터로 시작」 — S651): 병아리 기록이 없고 시작한 지 newDays일 안(레벨은 상관없다)
function Chick.canPick(acct, now: number?): boolean
	return acct ~= nil and typeof(acct.ck) ~= "table" and #(acct.chars or {}) > 0 and Chick.isNew(acct, now)
end

-- 다음에 만드는 캐릭터가 병아리가 되는가(만들기 바로 전에 묻는다 — S650 · S651):
--  "new" = 계정에 캐릭터가 하나도 없다 · "low" = 모든 캐릭터가 Lv.openMax 이하 · "fresh" = 시작한 지 newDays일 안(레벨 상관없이) ·
--  "again" = 졸업 전에 병아리를 지워 자리가 비었다 · nil = 아니다.
--  기록(acct.ck)이 생긴 계정은 다시 열리지 않는다(계정에 한 번). cid · level = 들어와 있는 캐릭터와 그 지금 레벨(저장된 레벨보다 새것 — 게임 안의 배너)
function Chick.open(acct, cid: any?, level: number?, now: number?): string?
	if not acct then
		return nil
	end
	local ck = acct.ck
	if typeof(ck) == "table" and not (ck.id == false and not ck.gd) then
		return nil
	end
	local n, high = 0, false
	for _, c in acct.chars or {} do
		n += 1
		local lv = if cid ~= nil and c.id == cid and typeof(level) == "number" then level
			elseif typeof(c.hero) == "table" and typeof(c.hero.level) == "number" then c.hero.level
			else 1
		if lv > D.openMax then
			high = true
		end
	end
	-- 졸업 전에 병아리를 지워 자리가 빈 계정도 같은 기준에 맞을 때만 이어받는다(2026-12-06 S656 사용자 "지금 병아리 기준이 아무것도 안되는 캐릭터가 병아리 적용되는경우가 있고" —
	--  전에는 기준과 상관없이 이어받아, 병아리를 지운 뒤 다른 캐릭터를 Lv.50 넘게 키운 계정의 새 캐릭터도 병아리가 됐다)
	local fits = n == 0 or not high or Chick.isNew(acct, now)
	if typeof(ck) == "table" then
		return if fits then "again" else nil
	end
	if n == 0 then
		return "new"
	elseif not high then
		return "low"
	elseif fits then
		return "fresh"
	end
	return nil
end
-- 캐릭터를 만들었다: how = 만들기 바로 전의 Chick.open → 병아리가 되면 true
--  "new" · "low" · "fresh"면 새 기록 · "again"이면(기록이 있고 자리가 비었다) 이 캐릭터가 이어받는다
function Chick.made(acct, how: string?, cid: number, now: number?): boolean
	if (how == "new" or how == "low" or how == "fresh") and typeof(acct.ck) ~= "table" then
		acct.ck = Chick.new(cid, now)
		return true
	end
	local ck = acct.ck
	if how == "again" and typeof(ck) == "table" and ck.id == false and not ck.gd then
		ck.id = cid
		return true
	end
	return false
end
-- 이미 키운 캐릭터를 병아리로 정한다(창의 「이 캐릭터로 시작」 — S651): 새 기록 · 시작 알림은 띄우지 않는다(정한 답이 알린다) ·
--  지난 레벨의 성장 보상은 칸을 눌러 모두 받는다(takeLevel이 지금 레벨까지 받게 한다) · Lv.grad 이상이면 곧 졸업(덤 없음 · 졸업 알림도 띄우지 않는다)
--  → 정했으면 true / false, 까닭("off")
function Chick.pick(acct, h, cid: any, now: number?): (boolean, string?)
	local here = false
	for _, c in (acct and acct.chars) or {} do
		if c.id == cid then
			here = true
		end
	end
	if not here or not Chick.canPick(acct, now) then
		return false, "off"
	end
	local ck = Chick.new(cid, now)
	ck.told = true
	ck.gt = h.level >= D.grad
	acct.ck = ck
	Chick.apply(acct, h, cid)
	return true, nil
end

-- 캐릭터를 지웠다: 졸업 전의 병아리 캐릭터면 자리를 비운다
function Chick.deleted(acct, cid: any)
	local ck = acct.ck
	if typeof(ck) == "table" and ck.id == cid and not ck.gd then
		ck.id = false
	end
end
-- 그 캐릭터가 병아리 캐릭터인가
function Chick.isChick(acct, cid: any): boolean
	local ck = acct and acct.ck
	return typeof(ck) == "table" and ck.id ~= false and ck.id == cid
end

-- 그 레벨의 사냥 경험치 덤(%) — 졸업 레벨부터 0
function Chick.xpPct(level: number): number
	if level >= D.grad then
		return 0
	end
	for _, b in D.xp do
		if level <= b.to then
			return b.pct
		end
	end
	return 0
end
-- 그 레벨의 덤이 끝나는 레벨(「Lv.29까지」) — 없으면 nil
function Chick.xpTo(level: number): number?
	if level >= D.grad then
		return nil
	end
	for _, b in D.xp do
		if level <= b.to then
			return b.to
		end
	end
	return nil
end

-- 영웅에게 붙이는 덤(저장하지 않는다 — 서버가 들어올 때 · 10초마다 붙인다): h.ckXp = 사냥 경험치의 덤(1.0 = +100% — sim/cash.luau Cash.expMul이 더한다)
--  병아리 캐릭터가 Lv.grad에 닿으면 졸업(gd)을 적는다 → 졸업했으면 true(이번에 막 졸업했으면 둘째 값 true)
function Chick.apply(acct, h, cid: any): (boolean, boolean)
	local ck = acct and acct.ck
	if not Chick.isChick(acct, cid) then
		h.ckXp = nil
		return typeof(ck) == "table" and ck.gd == true, false
	end
	local now = false
	if h.level >= D.grad and not ck.gd then
		ck.gd = true
		now = true
	end
	local pct = if ck.gd then 0 else Chick.xpPct(h.level)
	h.ckXp = if pct > 0 then pct / 100 else nil
	return ck.gd, now
end

-- ---------- 병아리 출석 ----------
-- 한국 시간의 날 번호
function Chick.dayOf(now: number): number
	return Days.dayOf(now, D.attend.tz)
end
-- 들어와 있는 동안 부른다(10초 틱): 오늘을 아직 세지 않았으면 한 칸 → 늘었으면 true
function Chick.tick(acct, now: number?): boolean
	local ck = acct and acct.ck
	if typeof(ck) ~= "table" or ck.an >= D.attend.days then
		return false
	end
	local day = Chick.dayOf(now or Chick.clock())
	if day <= ck.ad then
		return false
	end
	ck.an += 1
	ck.ad = day
	return true
end

-- ---------- 받을 것 ----------
function Chick.levelReady(acct, cid: any, level: number): number
	if not Chick.isChick(acct, cid) then
		return 0
	end
	local n = 0
	for _, r in D.levels do
		if level >= r.lv and not acct.ck.got[r.lv] then
			n += 1
		end
	end
	return n
end
function Chick.attReady(acct): number
	local ck = acct and acct.ck
	if typeof(ck) ~= "table" then
		return 0
	end
	local n = 0
	for k = 1, ck.an do
		if not ck.ag[k] then
			n += 1
		end
	end
	return n
end
-- 지금 받을 수 있는 수(배너 · 왼쪽 아이콘의 노란 점) — 병아리 캐릭터로 들어와 있을 때만(같은 계정의 다른 캐릭터는 0 — 2026-12-06 S656)
function Chick.ready(acct, cid: any, level: number): number
	if not Chick.isChick(acct, cid) then
		return 0
	end
	return Chick.levelReady(acct, cid, level) + Chick.attReady(acct)
end
-- 모두 받았는가(성장 보상 열셋 · 출석 일곱) — 그러면 배너가 사라진다
function Chick.allDone(acct): boolean
	local ck = acct and acct.ck
	if typeof(ck) ~= "table" then
		return true
	end
	for _, r in D.levels do
		if not ck.got[r.lv] then
			return false
		end
	end
	for k = 1, D.attend.days do
		if not ck.ag[k] then
			return false
		end
	end
	return true
end
-- 이 계정에 병아리 지원의 창 · 배너를 보일까
function Chick.shown(acct): boolean
	return typeof(acct and acct.ck) == "table" and not Chick.allDone(acct)
end

-- 성장 보상 한 칸을 받는다(lv = 그 칸의 레벨) → 받은 수(0 · 1) · 까닭(nil · "off" · "not" · "low" · "had" · "bad" · 가방) · 새 칭호들
function Chick.takeLevel(acct, h, cid: any, lv: any, band: number?): (number, string?, { string })
	local titles = {}
	local ck = acct and acct.ck
	if typeof(ck) ~= "table" then
		return 0, "off", titles
	end
	local r = LV[lv]
	if not r then
		return 0, "bad", titles
	elseif not Chick.isChick(acct, cid) then
		return 0, "not", titles
	elseif ck.got[r.lv] then
		return 0, "had", titles
	elseif h.level < r.lv then
		return 0, "low", titles
	end
	local ok, why, got = Winter.give(acct, h, r.give, band)
	if not ok then
		return 0, why or "full", titles
	end
	ck.got[r.lv] = true
	for _, id in got or {} do
		table.insert(titles, id)
	end
	return 1, nil, titles
end
-- 출석 한 칸을 받는다(k = 칸) → 받은 수 · 까닭("off" · "not" · "wait" · "had" · "bad" · 가방) · 새 칭호들
--  병아리 캐릭터로만(2026-12-06 S656 — 전에는 같은 계정의 어느 캐릭터로든 받아, 기준에 맞지 않는 캐릭터가 병아리 출석 보상을 받았다)
function Chick.takeAtt(acct, h, cid: any, k: any, band: number?): (number, string?, { string })
	local titles = {}
	local ck = acct and acct.ck
	if typeof(ck) ~= "table" then
		return 0, "off", titles
	elseif not Chick.isChick(acct, cid) then
		return 0, "not", titles
	elseif not whole(k, 1, D.attend.days) then
		return 0, "bad", titles
	elseif ck.ag[k] then
		return 0, "had", titles
	elseif k > ck.an then
		return 0, "wait", titles
	end
	local ok, why, got = Winter.give(acct, h, D.attend.rewards[k], band)
	if not ok then
		return 0, why or "full", titles
	end
	ck.ag[k] = true
	for _, id in got or {} do
		table.insert(titles, id)
	end
	return 1, nil, titles
end

-- ---------- 화면 ----------
-- 창의 판: { mine = 이 캐릭터가 병아리, name = 병아리 캐릭터의 이름(지웠으면 nil), lv = 그 캐릭터의 레벨, gd, pct = 지금의 덤(%), to = 덤이 끝나는 레벨,
--   got = { 받은 레벨 … }, an = 출석 칸 수, ag = { 받은 칸 … }, today = 오늘을 이미 셌다, ready = 받을 수 있는 수 } · 받지 않는 계정 = nil
--  아직 시작하지 않았지만 받을 수 있는 계정(모든 캐릭터가 Lv.openMax 이하 — S650 · 시작한 지 newDays일 안 — S651) = open = true인 빈 판(「새 캐릭터를 만들면 시작」)
--   시작한 지 newDays일 안이면 pick = true(「이 캐릭터로 시작」) · name · lv = 이 캐릭터 · pct = 정하면 받을 덤 · can = 정하면 바로 받을 지난 레벨 보상의 칸 수
function Chick.view(acct, cid: any, level: number, now: number?)
	local ck = acct and acct.ck
	if typeof(ck) ~= "table" then
		if Chick.open(acct, cid, level, now) then
			local v = { open = true, mine = false, gd = false, pct = 0, got = {}, an = 0, ag = {}, today = false, ready = 0, shown = true }
			if Chick.canPick(acct, now) then
				v.pick = true
				v.lv = level
				v.pct = Chick.xpPct(level)
				v.to = Chick.xpTo(level)
				v.can = 0
				for _, c in acct.chars or {} do
					if c.id == cid then
						v.name = c.name
					end
				end
				for _, r in D.levels do
					if level >= r.lv then
						v.can += 1
					end
				end
			end
			return v
		end
		return nil
	end
	local name, lv = nil, nil
	for _, c in acct.chars or {} do
		if ck.id ~= false and c.id == ck.id then
			name = c.name
			lv = if c.id == cid then level else (c.hero and c.hero.level) or 1
		end
	end
	local mine = Chick.isChick(acct, cid)
	local got, ag = {}, {}
	for _, r in D.levels do
		if ck.got[r.lv] then
			table.insert(got, r.lv)
		end
	end
	for k = 1, D.attend.days do
		if ck.ag[k] then
			table.insert(ag, k)
		end
	end
	local at = lv or level
	return {
		mine = mine,
		name = name,
		lv = lv,
		gd = ck.gd == true,
		pct = if mine and not ck.gd then Chick.xpPct(at) else 0,
		to = if mine and not ck.gd then Chick.xpTo(at) else nil,
		got = got,
		an = ck.an,
		ag = ag,
		today = ck.ad >= Chick.dayOf(now or Chick.clock()),
		ready = Chick.ready(acct, cid, level),
		shown = Chick.shown(acct),
	}
end

-- 관리자의 「이벤트 물품 모두 받기」가 함께 주는 것: 펫 · 이름표 · 칭호 { { k, id } … }
function Chick.allGoods()
	local out = {}
	for _, r in D.levels do
		for _, g in r.give do
			if g.k == "pet" or g.k == "mount" or g.k == "title" or g.k == "ntag" or g.k == "bubble" or g.k == "dskin" then
				table.insert(out, g)
			end
		end
	end
	for _, list in D.attend.rewards do
		for _, g in list do
			if g.k == "pet" or g.k == "mount" or g.k == "title" or g.k == "ntag" or g.k == "bubble" or g.k == "dskin" then
				table.insert(out, g)
			end
		end
	end
	return out
end

return Chick
