-- 겨울 이벤트 「눈꽃 달밤」의 셈(공방 js/lune/design/winter.js의 WINTER.event — 2026-11-24).
--  사용자: "메이플스토리처럼 겨울 대형이벤트 버닝이벤트같은거 설계하고 , 추가적으로 이벤트 리워드같은거랑, 겨울패스 이런거 설계하고"
--  → "버닝은 계정당 하나 레벨업은1+1 레벨150까지 버닝비욘드는 넣지않습니다 무료로 경험치쿠폰은 그냥 거래가능한 쿠폰이여도됩니다. 주말혜택은 안넣습니다."
--  → "카운트 다운이랑 , 겨울이벤트 다 만들어서 넣으면된다. 공개만 각각 일시가 되면 공개되게 하면되는거야"
--  기간(from 0시 ~ to의 끝 · 한국 시간) 동안만 돈다 — 그 밖의 때는 모든 일이 "off"로 거절되고 덤(버닝 · 사냥 버프)도 없다.
--  계정의 표 acct.wn = {
--    id = 어느 겨울의 것,
--    burn = 버닝 캐릭터의 번호(acct.chars의 id — 없으면 false) · burnGot = 받은 레벨 달성 보상 { [레벨] = true },
--    (col = 눈꽃 모으기 — 2026-11-30에 뺐다: 사용자 "눈꽃 모으기는 삭제해  눈치우기랑 그 기반으로 사냥버프 충전하는것만 살려". 옛 저장에 남은 col은 읽지 않고 버린다)
--    hunt = 눈 치우기 { wk = 주 · kills = 그 주에 잡은 수 · got = 그 주에 받은 「치우기」 · all = 이벤트 동안 받은 「치우기」(사냥 버프의 문턱) },
--    shop = 눈꽃 상점에서 산 수 { [물건] = { k = 그 기간의 이름표 · n = 수 } },
--    pass = 겨울 패스 { wk = 주 · c = 그 주의 미션 수 { daily · rift · dungeon · boss · kill · collect } · wp = 그 주에 얻은 점수 · pts = 모든 점수 · free · paid = 앞에서부터 이어 받은 단계의 수 · fx · px = 그 뒤로 띄엄띄엄 받은 단계들(골라 받기 — 2026-11-30) · prem = 프리미엄 }
--  }
--  주 = 목요일 0시(한국 시간)에 새로(주간 보스와 같다 — 1970-01-01이 목요일이라 날 번호를 7로 나눈 몫).
--  화면을 모르는 셈 — 서버(world.luau) · 창(client ui/winterWindow.luau) · 시험이 같이 쓴다.
local D = require(script.Parent.Parent.data["winter.generated"]).event
local Gift = require(script.Parent.gift)
local Items = require(script.Parent.items)
local Bag = require(script.Parent.bag)
local Titles = require(script.Parent.titles)
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)
local Format = require(script.Parent.Parent.ui.format)
local More = require(script.Parent.winterMore) -- 겨울 내내(2026-12-01 — 주간 테마 · 눈꽃 사냥터 · 모두 함께 눈사람 · 겨울 등급 · 눈꽃 달력 · 마무리)

local Winter = {}
Winter.DATA = D
Winter.WORDS = D.words
Winter.clock = os.time -- (the automatic tests replace it - every function below reads the time here when it is not given)
-- 관리자의 이벤트 미리 보기(2026-11-24 밤 — 사용자: "날짜 상관없이 내가 어드민권한으로만 이벤트 구현되어있는거 쉽게 확인할수 있어야해"):
--  기록(t — 계정의 것)에 저장하지 않는 칸 shift(초)가 있으면 그 계정에게만 지금 = 시계 + shift. 서버 world.luau의 World.eventPreview가 관리자의 기록에만 단다(pack은 이 칸을 적지 않는다)
function Winter.nowOf(t: any): number
	return Winter.clock() + ((typeof(t) == "table" and typeof(t.shift) == "number" and t.shift) or 0)
end
-- 겨울 패스의 장들(2026-12-01 밤 사용자 "1차 패스, 2차패스 나눠서 진행하고 판매해야지 물품도나누고" — 공방 design/winter.js pass.phases):
--  장마다 { id · name · from · to(날) · free · paid(단계마다의 보상) · big · premium = { id = 구매 기록의 이름표 · luna · xp } }. (장이 없던 때의 자료는 한 장으로 읽는다)
--  계정의 표: t.p = { [장] = 기록 } · t.pass = 지금 보는 장의 기록(가리키기만 한다) · t.passN = 그 장 — 아래 point가 맞춘다(주의 굴림 roll · 보기 · 받기가 부른다)
local PASSES = D.pass.phases or { { id = "p1", name = D.pass.name, from = D.from, to = D.to, free = D.pass.free, paid = D.pass.paid, big = D.pass.big, premium = D.pass.premium } }
Winter.PASSES = PASSES
Winter.PREMIUM_KEY = PASSES[1].premium.id -- 1차 프리미엄을 산 기록의 이름표(계정의 구매 기록 — sim/cash.luau의 Cash.addLuna · 장마다의 것은 Winter.premiumOf)

local function whole(v: any, lo: number, hi: number): boolean
	return typeof(v) == "number" and v == math.floor(v) and v >= lo and v <= hi
end


-- 그 날(한국 시간)의 0시 = 세계 표준시의 초
function Winter.at(ymd): number
	return Days.at(ymd, D.tz)
end
Winter.FROM = Winter.at(D.from)
Winter.END = Winter.at(D.to) + 86400

function Winter.on(at: number?): boolean
	local now = at or Winter.clock()
	return now >= Winter.FROM and now < Winter.END
end
function Winter.dayOf(now: number): number
	return Days.dayOf(now, D.tz)
end
function Winter.weekOf(now: number): number
	return math.floor(Winter.dayOf(now) / 7)
end
More.setup(Winter.FROM, Winter.END, Winter.weekOf, Winter.dayOf)
-- 지금의 장(1부터 — 이벤트 전이면 1 · 끝난 뒤면 마지막 장)
local PASS_AT = {}
for i, ph in PASSES do
	PASS_AT[i] = Winter.at(ph.from)
end
function Winter.phaseOf(now: number): number
	local n = 1
	for i, at in PASS_AT do
		if now >= at then
			n = i
		end
	end
	return n
end
-- 그 장이 시작하는 때 · 끝나는 때(세계 표준시의 초)
function Winter.phaseSpan(n: number): (number, number)
	local ph = PASSES[math.clamp(n, 1, #PASSES)]
	return Winter.at(ph.from), Winter.at(ph.to) + 86400
end
-- 표가 가리키는 장을 맞춘다
local function point(t, n: number)
	n = math.clamp(n, 1, #PASSES)
	t.passN, t.pass = n, t.p[n]
end
local function passDef(t)
	return PASSES[t.passN or 1]
end
Winter.passDef = passDef
-- 지금 살 수 있는 프리미엄(지금 장의 것 — { id, luna, xp })
function Winter.premiumOf(t, at: number?)
	point(t, Winter.phaseOf(at or Winter.nowOf(t)))
	return passDef(t).premium
end
Winter.More = More
-- 다음 주가 시작하는 때(목요일 0시 — 세계 표준시의 초)
function Winter.nextWeek(now: number): number
	return (Winter.weekOf(now) + 1) * 7 * 86400 - D.tz * 3600
end

-- ---------- 계정의 표 ----------
local COUNTS = { "daily", "rift", "dungeon", "boss", "kill", "folk" } -- (collect = 눈꽃 모으기는 2026-11-30에 뺐다)
Winter.COUNTS = COUNTS
local SUMS = { "daily", "rift", "dungeon", "boss", "kill", "folk", "yut", "hunt" } -- 설날 여정이 합쳐 세는 일(2026-12-30 S916 — 둘째 축제 동안만)
local STEPS_MAX = D.pass.steps * D.pass.per
-- 둘째 재화 「엽전」(2026-12-23 S846 「설날 대축제」 — 공방 winter.js event.coin2)
Winter.COIN2 = D.coin2 and D.coin2.id
-- 그 상품의 값을 치르는 재화
function Winter.coinOf(item): string
	return if item.cur == "coin2" and D.coin2 then D.coin2.id else D.coin.id
end
-- 그 상품 · 그 여정의 장이 지금 보이는가(phase = 그 축제부터 — 이벤트가 끝난 뒤 상점만 여는 날에는 모두)
function Winter.shown(x, at: number): boolean
	return x.phase == nil or Winter.phaseOf(at) >= x.phase
end

function Winter.new()
	local t = {
		id = D.id,
		burn = false,
		burnGot = {},
		hunt = { wk = -1, kills = 0, got = 0, all = 0, all2 = 0 }, -- (all2 = 둘째 축제에 치운 수 — 「설날 사냥 버프」의 누적 · 2026-12-30 S916)
		shop = {},
		pass = nil :: any, -- (아래에서 t.p[1]을 가리킨다)
		jr = { done = {}, got = {}, gift = {}, seen = {}, n = {} }, -- n = 둘째 축제 동안 한 일의 합(설날 여정의 sum 미션 — 2026-12-30 S916) · 눈꽃 여정(2026-11-27): 다 한 미션 · 받은 미션 · 받은 장 보상 · 캐릭터마다 이벤트에서 처음 본 { l = 레벨 · j = 차수 · a = 각성기 }
		snow = 0, -- 마을 눈싸움에서 맞힌 수(2026-11-28 — sim/snowball.luau · 칭호 「눈싸움 대장」)
		xm = { got = {} }, -- 크리스마스의 받은 선물(2026-11-28 — sim/xmas.luau)
		mo = More.new(), -- 겨울 내내(2026-12-01 — sim/winterMore.luau)
	}
	t.p = {}
	for n = 1, #PASSES do
		t.p[n] = { wk = -1, c = {}, wp = 0, pts = 0, free = 0, paid = 0, fx = {}, px = {}, prem = false }
	end
	point(t, 1)
	return t
end

-- 눈꽃 여정의 표(미션 이름 → 미션 · 그 장)
local JOURNEY = D.journey or { chapters = {} }
local MISSION, CHAPTER = {}, {}
for _, ch in JOURNEY.chapters do
	CHAPTER[ch.id] = ch
	for _, m in ch.missions do
		MISSION[m.id] = { m = m, ch = ch }
	end
end
Winter.JOURNEY = JOURNEY

local function idList(set, known): { string }
	local out = {}
	for id in set do
		if known[id] then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- 번호의 모음 → 차례대로 늘어놓은 목록
local function numList(set): { number }
	local out = {}
	for k in set do
		table.insert(out, k)
	end
	table.sort(out)
	return out
end
-- 겨울 패스의 골라 받기(2026-11-30 사용자 "한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해"): 줄마다 「앞에서부터 이어 받은 수」(free · paid)와 그 뒤의 띄엄띄엄 받은 단계(fx · px).
local XSET = { free = "fx", paid = "px" }
-- 그 줄(free · paid)의 그 단계를 받았나
function Winter.passGot(t, line: string, k: number): boolean
	return k <= t.pass[line] or t.pass[XSET[line]][k] == true
end
-- 그 단계를 받았다고 적는다(이어진 만큼 앞의 수를 올린다)
local function passMark(t, line: string, k: number)
	local ps, x = t.pass, t.pass[XSET[line]]
	x[k] = true
	while x[ps[line] + 1] do
		ps[line] += 1
		x[ps[line]] = nil
	end
end
-- 그 줄에서 닿았고(step까지) 아직 받지 않은 칸의 수
local function passLeft(t, line: string, step: number): number
	local n = step - t.pass[line]
	for k in t.pass[XSET[line]] do
		if k <= step then
			n -= 1
		end
	end
	return math.max(0, n)
end

local function more(list, t, key: string)
	for id in (t.keep and t.keep[key]) or {} do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end
function Winter.pack(t)
	local got = {}
	for _, r in D.burn.rewards do
		if t.burnGot[r.lv] then
			table.insert(got, r.lv)
		end
	end
	local shop = {}
	for id, e in t.shop do
		shop[id] = { k = e.k, n = e.n }
	end
	for id, e in (t.keep and t.keep.shop) or {} do
		shop[id] = { k = e.k, n = e.n }
	end
	local function packPass(r, n: number)
		local c = {}
		for _, k in COUNTS do
			c[k] = r.c[k] or 0
		end
		return { wk = r.wk, c = c, wp = r.wp, pts = r.pts, free = r.free, paid = r.paid, fx = numList(r.fx), px = numList(r.px), prem = r.prem == true, rv = PASSES[n].rv }
	end
	local seen = {}
	for cid, e in t.jr.seen do
		table.insert(seen, { c = cid, l = e.l, j = e.j, a = e.a == true })
	end
	table.sort(seen, function(a, b)
		return a.c < b.c
	end)
	return {
		id = t.id,
		burn = t.burn,
		burnGot = got,
		hunt = { wk = t.hunt.wk, kills = t.hunt.kills, got = t.hunt.got, all = t.hunt.all, all2 = t.hunt.all2 },
		shop = shop,
		pass = packPass(t.p[1], 1), -- 1차의 기록(그 전의 이름 그대로)
		pass2 = if t.p[2] then packPass(t.p[2], 2) else nil, -- 2차의 기록(2026-12-01 밤)
		jr = { done = more(idList(t.jr.done, MISSION), t, "done"), got = more(idList(t.jr.got, MISSION), t, "got"), gift = more(idList(t.jr.gift, CHAPTER), t, "gift"), seen = seen, n = table.clone(t.jr.n) },
		snow = t.snow or 0, -- 마을 눈싸움에서 맞힌 수(2026-11-28 — sim/snowball.luau)
		xm = require(script.Parent.xmas).pack(t.xm), -- 크리스마스의 받은 선물(2026-11-28 — sim/xmas.luau)
		sr = require(script.Parent.santa).pack(t.sr), -- 산타 레이드(2026-12-02 — sim/santa.luau: 그날 받은 수 · 쓰러뜨린 수 · 썰매)
		fk = require(script.Parent.folk).pack(t.fk), -- 민속놀이(2026-12-23 S846 — sim/folk.luau: 그날 엽전을 받은 판 · 논 판 · 가장 높은 점수)
		sld = require(script.Parent.seolday).pack(t.sld), -- 설 연휴의 받은 선물(2026-12-23 S846 — sim/seolday.luau)
		rc = require(script.Parent.race).pack(t.rc), -- 루돌프 레이싱(2026-12-08 S680 · 2026-12-09 S686 혼자 달리기 — sim/race.luau: 그날 받은 판 · 달린 판 · 가장 높은 점수)
		mo = More.pack(t.mo), -- 겨울 내내(2026-12-01 — sim/winterMore.luau)
	}
end

local SHOP = {}
for _, item in D.shop do
	SHOP[item.id] = item
end

-- 저장된 것(없거나 · 다른 겨울의 것이거나 · 꼴이 이상하면 그 칸은 새 판의 값)
-- 이 서버가 모르는 미션 · 상품(업데이트 뒤 아직 켜져 있는 옛 서버 — 2026-12-31 S922): 쓰지 않고 들고 있다가 그대로 다시 적는다
local function strange(t)
	t.keep = t.keep or { shop = {}, done = {}, got = {}, gift = {} }
	return t.keep
end
function Winter.unpack(v: any)
	local t = Winter.new()
	if typeof(v) ~= "table" or v.id ~= D.id then
		return t
	end
	t.burn = if whole(v.burn, 1, 1e9) then v.burn else false
	t.snow = if whole(v.snow, 0, 1e7) then v.snow else 0 -- 마을 눈싸움에서 맞힌 수(2026-11-28)
	t.xm = require(script.Parent.xmas).unpack(v.xm) -- 크리스마스의 받은 선물(2026-11-28)
	t.sr = require(script.Parent.santa).unpack(v.sr) -- 산타 레이드(2026-12-02)
	t.rc = require(script.Parent.race).unpack(v.rc) -- 루돌프 레이싱(2026-12-08 S680)
	t.fk = require(script.Parent.folk).unpack(v.fk) -- 민속놀이(2026-12-23 S846)
	t.sld = require(script.Parent.seolday).unpack(v.sld) -- 설 연휴의 받은 선물(2026-12-23 S846)
	t.mo = More.unpack(v.mo) -- 겨울 내내(2026-12-01)
	if typeof(v.burnGot) == "table" then
		for _, lv in v.burnGot do
			for _, r in D.burn.rewards do
				if r.lv == lv then
					t.burnGot[lv] = true
				end
			end
		end
	end
	local hunt = v.hunt
	if typeof(hunt) == "table" then
		t.hunt.wk = if whole(hunt.wk, -1, 1e7) then hunt.wk else -1
		t.hunt.kills = if whole(hunt.kills, 0, D.hunt.steps * D.hunt.perStep) then hunt.kills else 0
		t.hunt.got = if whole(hunt.got, 0, D.hunt.steps) then hunt.got else 0
		t.hunt.all = if whole(hunt.all, 0, 1e5) then hunt.all else 0
		t.hunt.all2 = if whole(hunt.all2, 0, 1e5) then hunt.all2 else 0
	end
	if typeof(v.shop) == "table" then
		for id, e in v.shop do
			if SHOP[id] and typeof(e) == "table" and typeof(e.k) == "string" and #e.k <= 16 and whole(e.n, 1, 1e6) then
				t.shop[id] = { k = e.k, n = e.n }
			elseif typeof(id) == "string" and #id <= 40 and not SHOP[id] and typeof(e) == "table" and typeof(e.k) == "string" and #e.k <= 16 and whole(e.n, 1, 1e6) then
				strange(t).shop[id] = { k = e.k, n = e.n }
			end
		end
	end
	for pn = 1, #PASSES do
	local p = if pn == 1 then v.pass else v["pass" .. pn]
	point(t, pn)
	if typeof(p) == "table" then
		t.pass.wk = if whole(p.wk, -1, 1e7) then p.wk else -1
		if typeof(p.c) == "table" then
			for _, k in COUNTS do
				if whole(p.c[k], 1, 1e7) then
					t.pass.c[k] = p.c[k]
				end
			end
		end
		t.pass.wp = if whole(p.wp, 0, D.pass.weekCap) then p.wp else 0
		t.pass.pts = if whole(p.pts, 0, STEPS_MAX) then p.pts else 0
		local step = math.floor(t.pass.pts / D.pass.per)
		t.pass.free = if whole(p.free, 0, step) then p.free else 0
		t.pass.paid = if whole(p.paid, 0, step) then p.paid else 0
		for line, key in XSET do -- 띄엄띄엄 받은 단계들(골라 받기 — 2026-11-30 · 그 전의 저장에는 없다)
			if typeof(p[key]) == "table" then
				for _, k in p[key] do
					if whole(k, 1, step) and k > t.pass[line] then
						passMark(t, line, k)
					end
				end
			end
		end
		t.pass.prem = p.prem == true
		-- 보상이 바뀐 장(공방 winter.js pass.phases의 rv — 2026-12-31 S926): 그 전의 보상판에서 받은 칸을 비워 새 보상을 받을 수 있게 한다. 점수 · 산 프리미엄 · 이미 받은 것은 그대로
		--  (번호를 함께 적으므로 한 번만 — 사용자 "설날패스 이미 구매한사람은 잘 적용되는거지?")
		if (PASSES[pn].rv or 1) > (if whole(p.rv, 1, 1000) then p.rv else 1) then
			t.pass.free, t.pass.paid, t.pass.fx, t.pass.px = 0, 0, {}, {}
		end
	end
	end
	point(t, Winter.phaseOf(Winter.nowOf(t)))
	local jr = v.jr
	if typeof(jr) == "table" then
		for _, key in { "done", "got", "gift" } do
			local known = if key == "gift" then CHAPTER else MISSION
			if typeof(jr[key]) == "table" then
				for _, id in jr[key] do
					if typeof(id) == "string" and known[id] then
						t.jr[key][id] = true
					elseif typeof(id) == "string" and #id <= 40 then
						strange(t)[key][id] = true
					end
				end
			end
		end
		for id in t.jr.got do
			t.jr.done[id] = true -- (받은 것은 다 한 것)
		end
		if typeof(jr.n) == "table" then
			for _, k in SUMS do
				if whole(jr.n[k], 1, 1e9) then
					t.jr.n[k] = jr.n[k]
				end
			end
		end
		if typeof(jr.seen) == "table" then
			local n = 0
			for _, e in jr.seen do
				if n < 64 and typeof(e) == "table" and whole(e.c, 1, 1e9) and whole(e.l, 1, 1000) and whole(e.j, 1, 10) then
					t.jr.seen[e.c] = { l = e.l, j = e.j, a = e.a == true }
					n += 1
				end
			end
		end
	end
	return t
end

-- 주가 바뀌었으면 그 주의 수들을 새로(치우기의 그 주 것 · 패스의 그 주 미션)
local function roll(t, now: number)
	local wk = Winter.weekOf(now)
	if t.hunt.wk ~= wk then
		t.hunt.wk, t.hunt.kills, t.hunt.got = wk, 0, 0
	end
	point(t, Winter.phaseOf(now)) -- 지금의 장(2026-12-01 밤 — 1차 · 2차)
	if t.pass.wk ~= wk then
		t.pass.wk, t.pass.c, t.pass.wp = wk, {}, 0
	end
end
Winter.roll = roll

-- ---------- 보상 ----------
local BOX = { dustBox = "bm_dust_", moneyBag = "bm_money_" } -- 달빛 상점의 상자 · 주머니(레벨대마다 하나 — bm_dust_150 …)

-- 그 탈것 · 펫의 이름(ride.generated — sim/cash.luau의 표. 서로를 부르지 않게 쓰는 때에 부른다)
local function rideName(id: string): string
	local Cash = require(script.Parent.cash)
	local q = Cash.PET[id] or Cash.MOUNT[id] -- (2026-11-27: 전에는 Cash.RIDE[id] — RIDE는 { pets · mounts } 표라 늘 nil이어서 패스 · 여정의 보상 글에 이름 대신 「pet_fox_snow」가 나왔다)
	return (q and q.name) or id
end
-- 꾸밈(데미지 스킨 · 말풍선 · 이름표 테두리 — 2026-11-28)의 정의: { name, icon? } · 없으면 nil.
--  데미지 스킨 = 기간 이벤트 · 겨울 · 상자의 것 모두(sim/event Event.dskin) · 말풍선 · 이름표 = bm.generated(공방 design/bubble.js · nametag.js — 이벤트 것은 event로 적혀 상자에 없다)
local function lookOf(k: string, id: string)
	if k == "dskin" then
		return require(script.Parent.event).dskin(id)
	end
	local Cash = require(script.Parent.cash)
	if k == "bubble" then
		return Cash.BUBBLE[id]
	elseif k == "ntag" then
		return Cash.NTAG[id]
	elseif k == "chair" then -- (의자 · 무기 스킨 · 뿔 염색 — 2026-12-30 S916 「설날 대축제」의 보상)
		return Cash.CHAIR[id]
	elseif k == "wskin" then
		return Cash.WSKIN[id]
	elseif k == "horn" then
		return Cash.HORN[id]
	end
	return nil
end
Winter.lookOf = lookOf
-- 꾸밈의 그림(24점): 데미지 스킨 = 그 스킨의 그림 · 말풍선 · 이름표 = 상자의 그림(가방 「캐시」 탭과 같다 — client ui/itemCell.luau)
local function lookIcon(k: string, id: string): string?
	if k == "dskin" then
		local q = lookOf(k, id)
		return q and q.icon
	end
	if k == "chair" then
		local q = lookOf(k, id)
		return (q and q.icon) or id
	elseif k == "wskin" or k == "horn" then
		return id -- (저마다 제 아이콘)
	end
	return if k == "bubble" then "bm_bubblebox" elseif k == "ntag" then "bm_ntagbox" else nil
end
-- 꾸밈을 계정에(c = acct.bm): 가진 것으로 적고, 낀 것이 없으면 바로 낀다(뽑기 상자 Cash와 같은 셈)
--  (의자는 낄 것이 없다 · 무기 스킨 · 염색은 캐릭터마다 끼는 것이라 가방 「캐시」 탭에서 장착한다 — 2026-12-30 S916)
local LOOK_SET = { dskin = { "dskins", "dskin" }, bubble = { "bubbles", "bubble" }, ntag = { "ntags", "ntag" }, chair = { "chairs" }, wskin = { "wskins" }, horn = { "horns" } }
local function giveLook(c, k: string, id: string)
	local s = LOOK_SET[k]
	if c and s then
		c[s[1]] = c[s[1]] or {}
		c[s[1]][id] = true
		if s[2] then
			c[s[2]] = c[s[2]] or id
		end
	end
end
Winter.giveLook = giveLook

-- 보상 하나를 글로: 「눈꽃 200」 · 「Lv.30 장비 한 벌」 · 「칭호 「타오르는 달빛」」
function Winter.partText(r): string
	local W = D.words
	if r.k == "coin" then
		return Format.fill(W.coin, { n = r.n })
	elseif r.k == "dust" then
		return Format.fill(W.dust, { n = Format.short(r.n) })
	elseif r.k == "potion" then
		return Format.fill(W.potion, { n = r.n })
	elseif r.k == "item" then
		local g = Items.goods(r.id)
		return Format.fill(W.item, { name = (g and (g.short or g.name)) or r.id, n = r.n })
	elseif r.k == "box" then
		return Format.fill(W[r.id], { n = r.n })
	elseif r.k == "gear" then
		return if (r.star or 0) > 0 then Format.fill(W.gearStar, { n = r.stage, s = r.star }) else Format.fill(W.gear, { n = r.stage })
	elseif r.k == "title" then
		local q = Titles.def(r.id)
		return Format.fill(W.titleGift, { name = (q and q.name) or r.id })
	elseif r.k == "mount" then
		return Format.fill(W.mount, { name = rideName(r.id) })
	elseif r.k == "pet" then
		return Format.fill(W.pet, { name = rideName(r.id) })
	elseif LOOK_SET[r.k] then -- 데미지 스킨 · 말풍선 · 이름표 테두리(2026-11-28): 그 이름(「눈꽃 말풍선」 — 이름에 갈래가 들어 있다)
		local q = lookOf(r.k, r.id)
		return (q and q.name) or r.id
	end
	return ""
end
-- 보상들을 한 줄로(「 · 」로 잇는다)
function Winter.giftText(list): string
	local parts = {}
	for _, r in list do
		table.insert(parts, Winter.partText(r))
	end
	return table.concat(parts, " · ")
end
-- 보상의 그림(첫 것): 작은 그림의 이름(UI 키트의 18 · 24점 — 없는 것은 nil)
function Winter.partIcon(r, level: number?): string?
	if r.k == "coin" then
		return D.coin.id
	elseif r.k == "dust" then
		return "dust"
	elseif r.k == "potion" then
		local p = Items.potionFor(level or 1)
		return p and p.icon
	elseif r.k == "item" then
		local g = Items.goods(r.id)
		return g and g.icon
	elseif r.k == "box" then
		return if r.id == "dustBox" then "bm_dust" else "bm_money"
	elseif r.k == "mount" or r.k == "pet" then
		return "ride_" .. r.id
	elseif LOOK_SET[r.k] then
		return lookIcon(r.k, r.id)
	end
	return nil
end

-- 보상들을 준다(acct = 계정 · h = 받는 캐릭터 · band = 받는 계정의 가장 높은 레벨대). 다 들어가지 않으면 하나도 주지 않는다 → (true) / (nil, 까닭)
--  돌려주는 셋째 값: 새로 받은 칭호들
function Winter.give(acct, h, list, band: number?): (boolean?, string?, { string }?)
	local b = band or 1
	local items, gears = {}, {}
	local pack = { items = items, dust = 0, potion = 0 }
	for _, r in list do
		if r.k == "coin" then
			items[D.coin.id] = (items[D.coin.id] or 0) + r.n
		elseif r.k == "dust" then
			pack.dust += r.n
		elseif r.k == "potion" then
			pack.potion += r.n
		elseif r.k == "item" then
			items[r.id] = (items[r.id] or 0) + r.n
		elseif r.k == "box" then
			local id = BOX[r.id] .. tostring(b)
			items[id] = (items[id] or 0) + r.n
		elseif r.k == "gear" then
			-- 이벤트의 장비(달빛 버닝 — 2026-11-30): 별이 붙은 채(r.star) · 교환 불가(nt — Items.bound: 계정마다 공짜로 받는 것이라 경매장에 풀리지 않게 · 강화권으로 올린 장비와 같은 표시)
			for _, slot in Items.data.KIT.slots do
				local it = Items.make(slot, r.stage, Items.data.NORMAL, h.class)
				it.star = r.star or 0
				it.nt = true
				table.insert(gears, it)
			end
		end
	end
	if #gears > Bag.free(h, "gear") then
		return nil, Bag.FULL
	end
	local ok, why = Gift.give(h, pack)
	if not ok then
		return nil, why or Bag.FULL
	end
	for _, it in gears do
		Bag.add(h, it)
	end
	local titles = {}
	local c = acct and acct.bm
	for _, r in list do
		if r.k == "title" then
			if Titles.give(h, r.id) then
				table.insert(titles, r.id)
			end
		elseif r.k == "mount" and c then
			c.mounts[r.id] = true
		elseif r.k == "pet" and c then
			c.pets[r.id] = true
			require(script.Parent.cash).petAuto(c, r.id)
		elseif LOOK_SET[r.k] and c then
			giveLook(c, r.k, r.id) -- 데미지 스킨 · 말풍선 · 이름표 테두리(2026-11-28)
		end
	end
	return true, nil, titles
end

-- ---------- ① 달빛 버닝 ----------
-- 그 캐릭터가 지금 버닝 캐릭터인가(이벤트 동안만)
function Winter.isBurn(t, cid: any, at: number?): boolean
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	return t ~= nil and t.burn ~= false and t.burn == cid and Winter.on(at)
end
-- 영웅에게 붙이는 버닝의 표(sim/hero.luau의 Hero.gainXp가 읽는다 — 저장하지 않는다): 그 캐릭터가 버닝 캐릭터이고 이벤트 동안이면 { from, to, plus }
function Winter.burnOf(t, cid: any, at: number?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	if not Winter.isBurn(t, cid, at) then
		return nil
	end
	return { from = D.burn.from, to = D.burn.to, plus = D.burn.plus }
end
-- 그 직업이 이번 버닝을 받는가(공방 winter.js burn.except — 2026-12-23 사용자 "신캐릭터는 이번 겨울버닝 적용안된다 나중에 여름버닝나오면 그때부터 될거야")
function Winter.burnClass(class: any): boolean
	return table.find(D.burn.except or {}, class) == nil
end
-- 버닝 캐릭터로 정한다(계정에 한 번 · 그 캐릭터의 레벨이 pickMax 아래). → true / nil, 까닭("off" · "have" · "high" · "class" = 이번 버닝을 받지 않는 직업)
function Winter.burnPick(t, cid: any, level: number, at: number?, class: string?): (boolean?, string?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	if not Winter.on(at) then
		return nil, "off"
	elseif t.burn then
		return nil, "have"
	elseif level > D.burn.pickMax then
		return nil, "high"
	elseif not Winter.burnClass(class) then
		return nil, "class"
	end
	t.burn = cid
	return true
end
-- 받을 수 있는 레벨 달성 보상의 수(그 캐릭터가 버닝 캐릭터일 때 — level = 그 캐릭터의 레벨)
function Winter.burnReady(t, cid: any, level: number, at: number?): number
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	if not Winter.isBurn(t, cid, at) then
		return 0
	end
	local n = 0
	for _, r in D.burn.rewards do
		if level >= r.lv and not t.burnGot[r.lv] then
			n += 1
		end
	end
	return n
end
-- 레벨 달성 보상을 받는다 → 받은 수 · 못 받은 까닭 · 새 칭호들.
--  lv = 받을 칸의 레벨(골라 받기 — 2026-11-30 사용자 "한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해": 서버는 늘 이것을 준다) ·
--  lv가 없으면 낮은 레벨의 것부터 모두(가방이 차면 거기서 멈춘다 — 시험이 쓴다 · 화면에는 이 길이 없다)
function Winter.burnClaim(t, acct, h, cid: any, at: number?, band: number?, lv: number?): (number, string?, { string })
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local titles = {}
	if not Winter.on(at) then
		return 0, "off", titles
	elseif not Winter.isBurn(t, cid, at) then
		return 0, "not", titles
	end
	local n = 0
	for _, r in D.burn.rewards do
		if (lv == nil or r.lv == lv) and h.level >= r.lv and not t.burnGot[r.lv] then
			local ok, why, got = Winter.give(acct, h, r.give, band)
			if not ok then
				return n, why or "full", titles
			end
			t.burnGot[r.lv] = true
			n += 1
			for _, id in got or {} do
				table.insert(titles, id)
			end
		end
	end
	return n, if n == 0 then "low" else nil, titles
end

-- ---------- ② 눈 치우기 ----------
local HUNT_MAX = D.hunt.steps * D.hunt.perStep
-- 내 레벨에 맞는 몬스터를 n마리 잡았다(서버가 경험치의 %로 가린 뒤 부른다): 그 주의 수(상한까지) + 패스의 미션
function Winter.killed(t, n: number, at: number?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Winter.clock()
	if not Winter.on(now) then
		return
	end
	roll(t, now)
	t.hunt.kills = math.min(HUNT_MAX, t.hunt.kills + n)
	Winter.count(t, "kill", n, now)
end
-- 지금 받을 수 있는 「치우기」의 수
function Winter.huntReady(t, at: number?): number
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Winter.clock()
	if not Winter.on(now) then
		return 0
	end
	roll(t, now)
	return math.max(0, math.min(D.hunt.steps, math.floor(t.hunt.kills / D.hunt.perStep)) - t.hunt.got)
end
-- 받은 「치우기」의 누적으로 열린 사냥 버프 { xp = %, dust = %, boss = %, money = %, drop = %, mob = % }(같은 것은 큰 값 하나).
--  all = 이벤트 내내의 누적(첫눈 축제의 버프 넷) · all2 = 둘째 축제에 치운 수(2026-12-30 S916 「설날 사냥 버프」 — hunt.p2.buffs: 새로 0번부터 · 첫눈 버프에 더해진다)
local BUFF_KEYS = { "xp", "dust", "boss", "money", "drop", "mob" }
local function best(list, n: number)
	local out = {}
	for _, k in BUFF_KEYS do
		out[k] = 0
	end
	for _, b in list do
		if n >= b.at then
			for _, k in BUFF_KEYS do
				if b[k] and b[k] > out[k] then
					out[k] = b[k]
				end
			end
		end
	end
	return out
end
local P2 = D.hunt.p2
function Winter.buffAt(all: number, all2: number?)
	local out = best(D.hunt.buffs, all)
	if P2 and (all2 or 0) > 0 then
		for k, v in best(P2.buffs, all2 or 0) do
			out[k] += v
		end
	end
	return out
end
-- 지금 축제의 버프 사다리(목록 · 누적) — 화면이 그린다
function Winter.buffLine(hunt, phase: number)
	if P2 and phase >= 2 then
		return P2.buffs, hunt.all2 or 0
	end
	return D.hunt.buffs, hunt.all
end
-- 「치우기」: 받을 수 있는 것을 모두 → 받은 눈꽃(없으면 nil) · 까닭("off" · "none" · 가방) · 이번에 새로 열린 버프들(설계의 줄) · 받은 엽전(둘째 축제)
function Winter.huntClaim(t, acct, h, at: number?, band: number?): (number?, string?, { any }, number?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Winter.clock()
	local opened = {}
	if not Winter.on(now) then
		return nil, "off", opened
	end
	local k = Winter.huntReady(t, now)
	if k <= 0 then
		return nil, if t.hunt.got >= D.hunt.steps then "week" else "none", opened
	end
	local coin = k * D.hunt.coin * More.snowMul(now) -- (끝 주 = 눈꽃 2배 — 2026-12-01 주간 테마)
	local list = { { k = "coin", n = coin } }
	if D.hunt.item then -- 한 번마다 경험치 쿠폰(2026-11-30 — 뺀 눈꽃 모으기가 주던 것을 옮겼다)
		table.insert(list, { k = "item", id = D.hunt.item.id, n = D.hunt.item.n * k })
	end
	local two = P2 ~= nil and Winter.phaseOf(now) >= 2 -- 「설날 대축제」: 엽전도 · 새 누적(2026-12-30 S916)
	local yeop = if two then k * P2.coin2 * More.yeopMul(now) else 0
	if yeop > 0 then
		table.insert(list, { k = "item", id = Winter.COIN2, n = yeop })
	end
	local ok, why = Winter.give(acct, h, list, band)
	if not ok then
		return nil, why or "full", opened
	end
	local before, before2 = t.hunt.all, t.hunt.all2
	t.hunt.got += k
	t.hunt.all += k
	for _, b in D.hunt.buffs do
		if before < b.at and t.hunt.all >= b.at then
			table.insert(opened, b)
		end
	end
	if two then
		t.hunt.all2 += k
		for _, b in P2.buffs do
			if before2 < b.at and t.hunt.all2 >= b.at then
				table.insert(opened, b)
			end
		end
		Winter.sum(t, "hunt", k, now)
	end
	return coin, nil, opened, yeop
end
-- 버프 한 줄의 글 「사냥 경험치 +5%」
function Winter.buffText(b): string
	local W = D.words
	if b.xp then
		return Format.fill(W.buffXp, { n = b.xp })
	elseif b.dust then
		return Format.fill(W.buffDust, { n = b.dust })
	elseif b.money then
		return Format.fill(W.buffMoney, { n = b.money })
	elseif b.drop then
		return Format.fill(W.buffDrop, { n = b.drop })
	elseif b.mob then
		return Format.fill(W.buffMob, { n = b.mob })
	end
	return Format.fill(W.buffBoss, { n = b.boss or 0 })
end

-- 영웅에게 붙이는 덤(저장하지 않는다 — 서버가 들어올 때 · 받을 때 · 가끔 다시 붙인다): 이벤트 동안이 아니면 모두 지운다
--  h.wnXp = 사냥 경험치의 덤(0.05 = +5% — sim/cash.luau의 Cash.expMul이 더한다: 눈 치우기의 버프 + 프리미엄) · h.wnDust = 몬스터의 달가루(1.1 = +10%) ·
--  h.wnBoss = 보스에게 주는 피해(1.05 = +5% — sim/room.luau의 Room:bossMul) · h.burn = 버닝의 표 ·
--  「설날 사냥 버프」(2026-12-30 S916): h.wnMoney = 몬스터의 달돈(1.1 — Room:dropFor) · h.wnDrop = 드롭률의 덤(0.1 — Cash.dropMul) · h.wnMob = 보스가 아닌 몬스터에게 주는 피해(1.1 — Room:bossMul)
function Winter.apply(t, h, cid: any, at: number?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	if not t or not Winter.on(at) then
		h.wnXp, h.wnDust, h.wnBoss, h.burn = nil, nil, nil, nil
		h.wnMoney, h.wnDrop, h.wnMob = nil, nil, nil
		return
	end
	point(t, Winter.phaseOf(at)) -- 지금의 장(프리미엄의 덤은 그 장의 기간에만)
	local b = Winter.buffAt(t.hunt.all, t.hunt.all2)
	local tb = More.bonus(at or Winter.clock()) -- 주간 테마의 덤(2026-12-01 — 그 주 동안만)
	local xp = b.xp + (if t.pass.prem then passDef(t).premium.xp else 0) + (tb.xp or 0) -- (프리미엄의 덤 = 지금 장의 프리미엄을 샀을 때 — 그 장의 기간에만)
	local dust, boss = b.dust + (tb.dust or 0), b.boss + (tb.boss or 0)
	h.wnXp = if xp > 0 then xp / 100 else nil
	h.wnDust = if dust > 0 then 1 + dust / 100 else nil
	h.wnBoss = if boss > 0 then 1 + boss / 100 else nil
	h.wnMoney = if b.money > 0 then 1 + b.money / 100 else nil
	h.wnDrop = if b.drop > 0 then b.drop / 100 else nil
	h.wnMob = if b.mob > 0 then 1 + b.mob / 100 else nil
	h.burn = Winter.burnOf(t, cid, at)
end

-- 주간 보스의 보상의 방에 떨어지는 눈꽃 { { id, n, pile } }(이벤트 동안이 아니면 빈 표 — sim/weekly.luau)
function Winter.bossGoods(mode: string, at: number?)
	local n = D.boss[mode]
	if not Winter.on(at) or not n then
		return {}
	end
	return { { id = D.coin.id, n = n * More.snowMul(at or Winter.clock()), pile = D.boss.pile } } -- (끝 주 = 눈꽃 2배 — 2026-12-01)
end

-- ---------- 관리자의 「이벤트 물품 모두 받기」(2026-11-28 사용자: "이벤트로 얻어지는 모든건 내가 어드민기능으로 그냥 획득해볼수 있어야해 그래야 테스트를하니까") ----------
--  겨울 이벤트(상점 · 패스 · 여정 · 버닝)의 보상에 나오는 탈것 · 펫 · 꾸밈(데미지 스킨 · 말풍선 · 이름표) · 칭호를 모두 모은다 · extra = 더 모을 보상들 { { k, id } … }(크리스마스의 선물 — 부르는 쪽이 준다)
--  돌려주는 것: { rides = { { k = "mount" | "pet", id } … }, looks = { { k, id } … }, titles = { id … } } — 겹치지 않게 · 처음 나온 차례
function Winter.allGoods(extra: any)
	local out = { rides = {}, looks = {}, titles = {} }
	local seen = {}
	local function add(k: string, id: any)
		if typeof(id) ~= "string" or seen[k .. ":" .. id] then
			return
		end
		seen[k .. ":" .. id] = true
		if k == "mount" or k == "pet" then
			table.insert(out.rides, { k = k, id = id })
		elseif LOOK_SET[k] then
			table.insert(out.looks, { k = k, id = id })
		elseif k == "title" then
			table.insert(out.titles, id)
		end
	end
	local function list(rs)
		for _, r in rs or {} do
			add(r.k, r.id)
		end
	end
	for _, item in D.shop do
		add(item.kind, item.ride or item.dskin or item.bubble or item.ntag or item.title)
	end
	local allLines = {}
	for _, ph in PASSES do
		table.insert(allLines, ph.free)
		table.insert(allLines, ph.paid)
	end
	for _, line in allLines do
		for _, rs in line do
			list(rs)
		end
	end
	for _, ch in D.journey.chapters do
		list(ch.give)
		for _, m in ch.missions do
			list(m.give)
		end
	end
	for _, b in D.burn.rewards do
		list(b.give)
	end
	for _, q in D.titles or {} do -- (이벤트의 칭호 — 눈싸움 대장처럼 상점 · 패스 밖에서 얻는 것까지)
		add("title", q.id)
	end
	if typeof(extra) == "table" then
		list(extra)
	end
	return out
end
-- 그 모두를 계정(acct.bm)과 그 캐릭터(h — 칭호)에 준다 → 새로 받은 탈것 · 펫 수, 꾸밈 수, 칭호 수
function Winter.grantAll(acct, h, extra: any): (number, number, number)
	local all = Winter.allGoods(extra)
	local c = acct and acct.bm
	local rides, looks, titles = 0, 0, 0
	if c then
		for _, r in all.rides do
			local set = if r.k == "mount" then c.mounts else c.pets
			if not set[r.id] then
				set[r.id] = true
				rides += 1
				if r.k == "pet" then
					require(script.Parent.cash).petAuto(c, r.id)
				end
			end
		end
		for _, r in all.looks do
			c[LOOK_SET[r.k][1]] = c[LOOK_SET[r.k][1]] or {}
			local s = LOOK_SET[r.k]
			if c[s[1]] and not c[s[1]][r.id] then
				giveLook(c, r.k, r.id)
				looks += 1
			end
		end
	end
	for _, id in all.titles do
		if Titles.give(h, id) then
			titles += 1
		end
	end
	return rides, looks, titles
end

-- ---------- 눈꽃 상점 ----------
function Winter.item(id: any)
	return if typeof(id) == "string" then SHOP[id] else nil
end
-- 그 물건의 한도의 기간의 이름표: 하루 "d<날>" · 한 주 "w<주>" · 이벤트 동안 "s"
function Winter.periodKey(item, now: number): string
	if item.per == "day" then
		return "d" .. tostring(Winter.dayOf(now))
	elseif item.per == "week" then
		return "w" .. tostring(Winter.weekOf(now))
	end
	return "s"
end
-- 그 기간에 산 수
function Winter.boughtIn(t, item, at: number?): number
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local e = t.shop[item.id]
	return if e and e.k == Winter.periodKey(item, at or Winter.clock()) then e.n else 0
end
-- 가졌는가 · 그 기간에 산 수 · 한도(없으면 nil): 탈것 · 펫 · 데미지 스킨 = 계정(c = acct.bm) · 칭호 = 그 캐릭터
function Winter.owned(t, item, h, c, at: number?): (boolean, number, number?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	if item.kind == "mount" then
		return c ~= nil and c.mounts[item.ride] == true, 0, nil
	elseif item.kind == "pet" then
		return c ~= nil and c.pets[item.ride] == true, 0, nil
	elseif item.kind == "dskin" then
		return c ~= nil and c.dskins[item.dskin] == true, 0, nil
	elseif item.kind == "bubble" then -- (2026-11-28)
		return c ~= nil and c.bubbles ~= nil and c.bubbles[item.bubble] == true, 0, nil
	elseif item.kind == "ntag" then
		return c ~= nil and c.ntags ~= nil and c.ntags[item.ntag] == true, 0, nil
	elseif item.kind == "title" then
		return h ~= nil and h.titles ~= nil and Titles.has(h, item.title), 0, nil -- (이 계정의 어디에든 — 창고 · 다른 캐릭터: 2026-12-05)
	elseif item.limit then
		local n = Winter.boughtIn(t, item, at)
		return n >= item.limit, n, item.limit
	end
	return false, 0, nil
end
-- 그 물건의 이름(그 캐릭터의 레벨로 — 물약은 그 레벨의 것)
function Winter.what(item, level: number?): string
	local W = D.words
	if item.kind == "potion" then
		local p = Items.potionFor(level or 1)
		return Format.fill(W.potionWhat, { name = (p and (p.short or p.name)) or "", n = item.n })
	elseif item.kind == "goods" then
		local g = Items.goods(item.goods)
		return Format.fill(W.goodsWhat, { name = (g and (g.short or g.name)) or item.goods, n = item.n })
	elseif item.kind == "title" then
		local q = Titles.def(item.title)
		return Format.fill(W.titleWhat, { name = (q and q.name) or item.title })
	elseif item.kind == "mount" then
		return Format.fill(W.mountWhat, { name = rideName(item.ride) })
	elseif item.kind == "pet" then
		return Format.fill(W.petWhat, { name = rideName(item.ride) })
	elseif LOOK_SET[item.kind] then -- 데미지 스킨 · 말풍선 · 이름표 테두리(2026-11-28 — 겨울 것만 보던 것을 모든 꾸밈으로)
		local id = item[item.kind]
		local q = lookOf(item.kind, id)
		return if q then Format.fill(W.dskinWhat, { name = q.name }) else id
	end
	return W.dustWhat
end
-- 그 물건의 그림(24점 그림의 이름)
function Winter.icon(item, level: number?): string?
	if item.kind == "potion" then
		local p = Items.potionFor(level or 1)
		return p and p.icon
	elseif item.kind == "goods" then
		local g = Items.goods(item.goods)
		return g and g.icon
	elseif item.kind == "mount" or item.kind == "pet" then
		return "ride_" .. item.ride
	elseif LOOK_SET[item.kind] then
		return lookIcon(item.kind, item[item.kind])
	elseif item.kind == "dust" then
		return "bm_dust"
	end
	return Winter.coinOf(item) -- (칭호: 그 상점의 재화 그림 — 눈꽃 · 엽전)
end
-- 산다(r = 0 이상 1 미만의 수 — 달가루 랜덤 상자의 굴림) → true, 글, 대박인가, 새 칭호 / nil, 글
function Winter.buy(t, acct, h, id: any, at: number?, band: number?, r: number?): (boolean?, string, boolean?, string?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local W = D.words
	local now = at or Winter.clock()
	local item = Winter.item(id)
	if not Winter.on(now) and not More.shopOpen(now) then -- (끝난 뒤 며칠은 눈꽃 상점만 연다 — 2026-12-01 마무리)
		return nil, W.off
	elseif not item then
		return nil, W.off
	elseif not Winter.shown(item, now) then
		return nil, W.soon -- (「설날 장터」의 것은 그 축제부터 — 2026-12-23 S846)
	end
	local coinId = Winter.coinOf(item) -- 눈꽃 · 엽전
	local c = acct.bm
	local own, _, limit = Winter.owned(t, item, h, c, now)
	if own then
		return nil, if limit then (if item.per == "day" then W.dayFull elseif item.per == "week" then W.weekFull else W.soldOut) else W.once
	end
	local have = Bag.count(h, coinId)
	if have < item.cost then
		return nil, Format.fill(if coinId == D.coin.id then W.short else W.short2, { have = have, n = item.cost })
	end
	local what = Winter.what(item, h.level)
	local msg = Format.fill(W.bought, { what = what })
	local big, title = nil, nil
	if item.kind == "potion" or item.kind == "goods" then
		local gid = if item.kind == "potion" then Items.potionFor(h.level).id else item.goods
		if Bag.room(h, gid) < item.n then
			return nil, W.full
		end
		Bag.take(h, coinId, item.cost)
		Bag.give(h, gid, item.n)
	else
		Bag.take(h, coinId, item.cost)
		if item.kind == "title" then
			if Titles.give(h, item.title) then
				title = item.title
			end
		elseif item.kind == "mount" then
			c.mounts[item.ride] = true
		elseif item.kind == "pet" then
			c.pets[item.ride] = true
			require(script.Parent.cash).petAuto(c, item.ride)
		elseif LOOK_SET[item.kind] then -- 데미지 스킨 · 말풍선 · 이름표 테두리(2026-11-28)
			giveLook(c, item.kind, item[item.kind])
		elseif item.kind == "dust" then
			local got, pick = require(script.Parent.event).dustRoll(item, band or 1, r or 0)
			h.dust += got
			msg = Format.fill(W[pick.say or "dustGot"], { n = Format.short(got) })
			big = pick.big == true
		end
	end
	if item.limit then
		local k = Winter.periodKey(item, now)
		local e = t.shop[item.id]
		if e and e.k == k then
			e.n += 1
		else
			t.shop[item.id] = { k = k, n = 1 }
		end
	end
	return true, msg, big, title
end

-- ---------- ③ 겨울 패스 ----------
-- 지금의 단계(0 ~ steps)
function Winter.passStep(t): number
	return math.min(D.pass.steps, math.floor(t.pass.pts / D.pass.per))
end
-- 그 주의 미션 수로 얻는 점수(채운 미션의 합 — 주의 상한까지)
--  p = 몇째 장의 것인가(phase가 적힌 미션은 그 장에만 — 「민속놀이 5판」은 설날 패스만: 2026-12-23 S846)
function Winter.weekPoints(c, p: number?): number
	local sum = 0
	for _, m in D.pass.missions do
		if (m.phase == nil or m.phase == (p or 1)) and (c[m.what] or 0) >= m.n then
			sum += m.pts
		end
	end
	return math.min(D.pass.weekCap, sum)
end
-- 미션의 수를 더한다(what = daily · rift · dungeon · boss · kill) → 이번에 오른 점수
function Winter.count(t, what: string, n: number, at: number?): number
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Winter.clock()
	if not t or not Winter.on(now) then
		return 0
	end
	roll(t, now)
	More.count(t.mo, what, n, now) -- 주간 테마의 미션(2026-12-01)
	Winter.sum(t, what, n, now) -- 설날 여정의 합(2026-12-30 S916)
	local p = t.pass
	p.c[what] = math.min(1e7, (p.c[what] or 0) + n)
	local sum = Winter.weekPoints(p.c, t.passN)
	if sum <= p.wp then
		return 0
	end
	local gain = math.min(sum - p.wp, STEPS_MAX - p.pts)
	p.wp = sum
	p.pts += gain
	return gain
end
-- 설날 여정의 합에 더한다(둘째 축제 동안만 — 그 전에 한 것은 세지 않는다: 「새로 시작」 · 2026-12-30 S916)
function Winter.sum(t, what: string, n: number, at: number?)
	if t and t.jr and table.find(SUMS, what) and Winter.phaseOf(at or Winter.nowOf(t)) >= 2 then
		t.jr.n[what] = math.min(1e9, (t.jr.n[what] or 0) + n)
	end
end
-- 받을 수 있는 칸의 수(무료 줄 · 프리미엄 줄 — 프리미엄이 아니면 그 줄은 0)
function Winter.passReady(t, at: number?): (number, number)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	if not Winter.on(at) then
		return 0, 0
	end
	local cur = Winter.phaseOf(at)
	local free, paid = 0, 0
	for n = 1, cur do -- 지금 장 + 지난 장의 아직 받지 않은 칸
		point(t, n)
		local step = Winter.passStep(t)
		free += passLeft(t, "free", step)
		paid += if t.pass.prem then passLeft(t, "paid", step) else 0
	end
	point(t, cur)
	return free, paid
end
-- 받는다 → 받은 칸의 수 · 못 받은 까닭("off" · "none" 닿지 않았거나 이미 받았다 · "lock" 프리미엄이 아니다 · "bad" 없는 칸 · 가방) · 새 칭호들.
--  pick = { line = "free" | "paid", step = 단계 }(골라 받기 — 2026-11-30: 서버는 늘 이것을 준다) · 없으면 무료 줄 → 프리미엄 줄을 앞에서부터 모두(시험이 쓴다 · 화면에는 이 길이 없다)
function Winter.passClaim(t, acct, h, at: number?, band: number?, pick: any): (number, string?, { string })
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local titles = {}
	if not Winter.on(at) then
		return 0, "off", titles
	end
	-- 어느 장의 칸인가(pick.pass — 없으면 지금 장 · 지난 장의 닿은 칸은 이벤트가 끝날 때까지 받는다 · 아직 오지 않은 장은 안 된다)
	local cur = Winter.phaseOf(at)
	local which = cur
	if typeof(pick) == "table" and pick.pass ~= nil then
		if not whole(pick.pass, 1, cur) then
			return 0, "bad", titles
		end
		which = pick.pass
	end
	point(t, which)
	local n0, why0 = Winter.passClaimIn(t, acct, h, band, pick, titles)
	point(t, cur)
	return n0, why0, titles
end
function Winter.passClaimIn(t, acct, h, band: number?, pick: any, titles: { string }): (number, string?)
	local step = Winter.passStep(t)
	local n = 0
	local function take(line: string, k: number): (boolean, string?)
		local ok, why, got = Winter.give(acct, h, passDef(t)[line][k], band)
		if not ok then
			return false, why or "full"
		end
		passMark(t, line, k)
		n += 1
		for _, id in got or {} do
			table.insert(titles, id)
		end
		return true
	end
	if pick ~= nil then
		if typeof(pick) ~= "table" or not XSET[pick.line] or not whole(pick.step, 1, D.pass.steps) then
			return 0, "bad"
		elseif pick.line == "paid" and not t.pass.prem then
			return 0, "lock"
		elseif pick.step > step or Winter.passGot(t, pick.line, pick.step) then
			return 0, "none"
		end
		local ok, why = take(pick.line, pick.step)
		return n, if ok then nil else why
	end
	for _, line in { "free", "paid" } do
		if line == "free" or t.pass.prem then
			for k = 1, step do
				if not Winter.passGot(t, line, k) then
					local ok, why = take(line, k)
					if not ok then
						return n, why
					end
				end
			end
		end
	end
	return n, if n == 0 then "none" else nil
end
-- 프리미엄을 살 수 있는가 → true / false, 까닭("off" · "have")
function Winter.canPremium(t, at: number?): (boolean, string?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	if not Winter.on(at) then
		return false, "off"
	end
	point(t, Winter.phaseOf(at)) -- 지금 장의 프리미엄(지난 장의 것은 팔지 않는다)
	if t.pass.prem then
		return false, "have"
	end
	return true
end

-- 프리미엄 선물(2026-12-04 S615 — 사용자: "지금 패스 선물하기 안된다는데?" → "겨울패스 프리미엄 말하는거야"):
--  보내는 쪽 = 지금 장의 프리미엄만(값 = 그 장의 premium.luna — 보내는 사람의 루나) · 받는 사람의 선물 상자에 열쇠 "wnprem:<장>"(server cash.luau CashServer.winterPremiumGift).
--  받는 쪽 = 그 장의 프리미엄을 켠다(접속 중이면 바로 · 아니면 다음에 들어올 때). 못 쓰는 때 — 그 장의 프리미엄이 이미 있다 · 이벤트가 끝났다(받기를 할 수 없다) —
--  는 그 값의 루나로 받는다 [제가 정한 것 — 보낸 사람이 낸 루나가 사라지지 않게]
function Winter.giftKey(n: number): string
	return "wnprem:" .. tostring(n)
end
function Winter.giftOf(key: any): number?
	if typeof(key) ~= "string" then
		return nil
	end
	local n = tonumber(string.match(key, "^wnprem:(%d+)$"))
	return if n and PASSES[n] then n else nil
end
-- 그 장의 프리미엄을 가졌는가(표가 없으면 없다 — 이벤트에 한 번도 들어오지 않은 계정)
function Winter.hasPremium(t: any, n: number): boolean
	return typeof(t) == "table" and typeof(t.p) == "table" and typeof(t.p[n]) == "table" and t.p[n].prem == true
end
-- 받는다 → "prem"(켰다) · "have"(이미 있다) · "off"(이벤트가 끝났다) — 켜지 못한 때는 t를 바꾸지 않는다
function Winter.giftPremium(t, n: number, at: number?): string
	if Winter.hasPremium(t, n) then
		return "have"
	elseif not Winter.on(at or Winter.nowOf(t)) then
		return "off"
	end
	t.p[n].prem = true
	return "prem"
end
-- 선물의 이름(「첫눈 패스 프리미엄」)
function Winter.giftName(n: number): string
	local ph = PASSES[n] or PASSES[1]
	return Format.fill(D.words.premium or "{name}", { name = ph.name or "" })
end

-- ---------- ④ 눈꽃 여정(2026-11-27) ----------
--  사용자: "겨울이벤트 보상도 어느정도 플레이했을때 어떤보스를깼을때, 어떤던전을 깼을때 이 게임을 자연스럽게 알아가면서 보상을획득해서 재미를붙여야해"
--  계정에 한 번씩 · 이벤트 동안 한 일만 센다. 다 한 미션은 창의 「받기」로(앞에서부터 받을 수 있는 것을 모두) · 한 장의 미션을 모두 받으면 그 장의 보상도.
-- 그 미션이 어느 축제의 여정인가(1 = 눈꽃 여정 · 2 = 설날 여정 — 2026-12-30 S916)
function Winter.missionPhase(id: any): number
	local e = MISSION[id]
	return (e and e.ch.phase) or 1
end
-- 그 일이 미션을 채우는가(k = 미션의 종류 · id = 그 토벌 · 던전 · 보스 · 지역 · mode = 보스의 난이도 · from → to = 레벨 · 차수가 오른 폭)
local DUNGEON_ORDER = nil
local function dungeonOrder(id: any): number
	if not DUNGEON_ORDER then
		DUNGEON_ORDER = {}
		for i, t in require(script.Parent.Parent.data["city.generated"]).dungeon.tiers do
			DUNGEON_ORDER[t.id] = i
		end
	end
	return DUNGEON_ORDER[id] or 0
end
local function fits(m, k: string, id: any, mode: any, from: number?, to: number?): boolean
	if m.k ~= k then
		return false
	elseif k == "level" or k == "job" or k == "folkn" then -- (folkn = 민속놀이를 모두 합쳐 n판 — 2026-12-23 S846)
		return from ~= nil and to ~= nil and from < m.n and to >= m.n
	elseif k == "dungeon" then
		-- 그 던전 · 그보다 높은 구간의 던전(2026-12-01 밤 점검: 버닝 캐릭터는 레벨업마다 2레벨이라 Lv.30 ~ 40의 「수정 거울숲」 구간을 한 시간 안에 지나친다 —
		--  지나치면 그 캐릭터로는 다시 들어갈 수 없어 2장의 보상이 막혔다. 구간을 넘겨 버린 사람은 다음 던전을 끝내면 앞 던전의 미션도 찬다)
		return id == m.id2 or (dungeonOrder(id) > 0 and dungeonOrder(m.id2) > 0 and dungeonOrder(id) > dungeonOrder(m.id2))
	elseif k == "rift" or k == "visit" or k == "folk" then -- (folk = 그 민속놀이 한 판)
		return id == m.id2
	elseif k == "boss" then
		return id == m.id2 and (m.mode == nil or m.mode == mode)
	end
	return true -- daily · guild · awaken
end

-- 설날 여정의 미션이 지금 얼마나 찼나(sum = 축제 동안의 합 · score = 그 놀이의 가장 높은 점수 — 2026-12-30 S916) → 지금 · 채울 수(다른 갈래면 nil)
function Winter.missionHave(t, m): (number?, number?)
	if m.k == "sum" then
		return math.min(m.n, t.jr.n[m.what] or 0), m.n
	elseif m.k == "score" then
		return math.min(m.n, require(script.Parent.folk).rec(t).s[m.id2] or 0), m.n
	end
	return nil, nil
end
-- 합 · 점수의 미션 가운데 새로 찬 것을 다 한 것으로 적는다
local function sweep(t, at: number, out)
	for _, ch in JOURNEY.chapters do
		if ch.phase and Winter.shown(ch, at) then
			for _, m in ch.missions do
				if not t.jr.done[m.id] then
					local have, need = Winter.missionHave(t, m)
					if have and need and have >= need then
						t.jr.done[m.id] = true
						table.insert(out, m)
					end
				end
			end
		end
	end
end

-- 한 일을 적는다 → 새로 다 한 미션들(알림에 쓴다)
function Winter.journeyMark(t, k: string, id: any, mode: any, from: number?, to: number?, at: number?): { any }
	local out = {}
	at = at or Winter.nowOf(t)
	if not t or not t.jr or not Winter.on(at) then
		return out
	end
	for _, ch in JOURNEY.chapters do
		for _, m in if Winter.shown(ch, at) then ch.missions else {} do
			if not t.jr.done[m.id] and fits(m, k, id, mode, from, to) then
				t.jr.done[m.id] = true
				table.insert(out, m)
			end
		end
	end
	sweep(t, at, out)
	return out
end

-- 10초마다(서버): 지금 캐릭터의 레벨 · 차수 · 각성기 · 친구 · 길드 · 있는 지역을 본다 → 새로 다 한 미션들
--  레벨 · 차수 · 각성기는 「이벤트 동안 오른 것」만 — 이벤트에서 그 캐릭터를 처음 본 때의 것(seen)에서 오른 것(높은 캐릭터로 들어오기만 해서는 채워지지 않는다)
--  info = { level · job · awaken(배웠나) · guild(들었나) · region(지금 맵의 지역) } — (친구 수는 2026-11-30에 뺐다: 사용자 "친구사귀기는 삭제해 친구 못사귈수도있잖아")
function Winter.journeyTick(t, cid: any, info, at: number?): { any }
	local out = {}
	at = at or Winter.nowOf(t)
	if not t or not t.jr or typeof(cid) ~= "number" or not Winter.on(at) then
		return out
	end
	local seen = t.jr.seen[cid]
	if not seen then
		seen = { l = info.level or 1, j = info.job or 1, a = info.awaken == true }
		t.jr.seen[cid] = seen
	end
	local function add(list)
		for _, m in list do
			table.insert(out, m)
		end
	end
	if (info.level or 0) > seen.l then
		add(Winter.journeyMark(t, "level", nil, nil, seen.l, info.level, at))
	end
	if (info.job or 0) > seen.j then
		add(Winter.journeyMark(t, "job", nil, nil, seen.j, info.job, at))
	end
	if info.awaken and not seen.a then
		add(Winter.journeyMark(t, "awaken", nil, nil, nil, nil, at))
	end
	if info.guild then
		add(Winter.journeyMark(t, "guild", nil, nil, nil, nil, at))
	end
	if info.region then
		add(Winter.journeyMark(t, "visit", info.region, nil, nil, nil, at))
	end
	sweep(t, at, out)
	-- 조건이 같은 미션(same — 2026-12-04 5장의 「용암 거인」을 노말로 완화: 4장의 「레이드 「용암 거인」」을 이미 했으면 이것도 다 한 것 · 그 전에 잡은 것도 센다)
	for _, ch in JOURNEY.chapters do
		for _, m in ch.missions do
			if m.same and not t.jr.done[m.id] and t.jr.done[m.same] then
				t.jr.done[m.id] = true
				table.insert(out, m)
			end
		end
	end
	return out
end

-- 화면에 보낼 것: 설날 여정의 미션마다 지금까지의 수 { [미션] = 수 }(아직 다 하지 않은 것만)
function Winter.missionHaves(t, at: number): { [string]: number }
	local out = {}
	for _, ch in JOURNEY.chapters do
		if ch.phase and Winter.shown(ch, at) then
			for _, m in ch.missions do
				local have = Winter.missionHave(t, m)
				if have and not t.jr.done[m.id] then
					out[m.id] = have
				end
			end
		end
	end
	return out
end

-- 그 장의 미션을 모두 받았나
local function chapterAll(t, ch): boolean
	for _, m in ch.missions do
		if not t.jr.got[m.id] then
			return false
		end
	end
	return true
end

-- 받을 수 있는 것의 수(다 하고 아직 받지 않은 미션 + 미션을 모두 받고 아직 받지 않은 장 보상) · phase = 그 축제의 여정만(1 = 눈꽃 여정 · 2 = 설날 여정 — 없으면 모두: 2026-12-30 S916)
function Winter.journeyReady(t, at: number?, phase: number?): number
	at = at or Winter.nowOf(t)
	if not t or not t.jr or not Winter.on(at) then
		return 0
	end
	local n = 0
	for _, ch in JOURNEY.chapters do
		if phase and (ch.phase or 1) ~= phase then
			continue
		end
		local all = true
		for _, m in ch.missions do
			if t.jr.done[m.id] and not t.jr.got[m.id] then
				n += 1
			end
			if not (t.jr.done[m.id] or t.jr.got[m.id]) then
				all = false
			end
		end
		if all and not t.jr.gift[ch.id] then
			n += 1
		end
	end
	return n
end

-- 받는다 → 받은 수 · 못 받은 까닭("off" · "none" · "bad" 없는 것 · 가방) · 새 칭호들.
--  pick = "m:<미션>" 그 미션 하나 · "c:<장>" 그 장의 보상(골라 받기 — 2026-11-30: 서버는 늘 이것을 준다) ·
--  없으면 장의 차례 · 미션의 차례로 받을 수 있는 것을 모두(가방이 차면 거기서 멈춘다 — 시험이 쓴다 · 화면에는 이 길이 없다)
function Winter.journeyClaim(t, acct, h, at: number?, band: number?, pick: any): (number, string?, { string })
	at = at or Winter.nowOf(t)
	local titles = {}
	if not Winter.on(at) then
		return 0, "off", titles
	end
	local n = 0
	local function take(list): (boolean, string?)
		local ok, why, got = Winter.give(acct, h, list, band)
		if not ok then
			return false, why or "full"
		end
		n += 1
		for _, id in got or {} do
			table.insert(titles, id)
		end
		return true
	end
	if pick ~= nil then
		local kind, id = nil, nil
		if typeof(pick) == "string" and #pick <= 40 then
			kind, id = string.match(pick, "^([mc]):(.+)$")
		end
		if kind == "m" and MISSION[id] then
			if not t.jr.done[id] or t.jr.got[id] then
				return 0, "none", titles
			end
			local ok, why = take(MISSION[id].m.give)
			if ok then
				t.jr.got[id] = true
			end
			return n, if ok then nil else why, titles
		elseif kind == "c" and CHAPTER[id] then
			if t.jr.gift[id] or not chapterAll(t, CHAPTER[id]) then
				return 0, "none", titles
			end
			local ok, why = take(CHAPTER[id].give)
			if ok then
				t.jr.gift[id] = true
			end
			return n, if ok then nil else why, titles
		end
		return 0, "bad", titles
	end
	for _, ch in JOURNEY.chapters do
		for _, m in ch.missions do
			if t.jr.done[m.id] and not t.jr.got[m.id] then
				local ok, why = take(m.give)
				if not ok then
					return n, why, titles
				end
				t.jr.got[m.id] = true
			end
		end
		if not t.jr.gift[ch.id] and chapterAll(t, ch) then
			local ok, why = take(ch.give)
			if not ok then
				return n, why, titles
			end
			t.jr.gift[ch.id] = true
		end
	end
	return n, if n == 0 then "none" else nil, titles
end

-- ---------- 화면에 보내는 것 ----------
-- 받을 것의 수(메뉴 · 배너의 노란 점): 치우기 + 패스 + 버닝(cid · level = 지금 캐릭터) + 여정
function Winter.ready(t, cid: any, level: number?, at: number?): number
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Winter.clock()
	if not t or not Winter.on(now) then
		return 0
	end
	local free, paid = Winter.passReady(t, now)
	return Winter.huntReady(t, now) + free + paid + Winter.burnReady(t, cid, level or 1, now) + Winter.journeyReady(t, now) + More.ready(t.mo, t, now)
end

-- 겨울 내내의 받기(2026-12-01 — sim/winterMore.luau More.claim): action = "stamp" · "stamps" · "snowman" · "rank" · "cal" · a = 그것의 값 → (true, 새 칭호들) / (nil, 까닭)
function Winter.moreClaim(t, acct, h, action: string, a: any, at: number?, band: number?): (boolean?, any)
	at = at or Winter.nowOf(t)
	local now = at or Winter.clock()
	local list, commit, bad = More.claim(t.mo, t, action, a, now)
	if not list or not commit then
		return nil, bad or "not"
	end
	local ok, why, titles = Winter.give(acct, h, list, band)
	if not ok then
		return nil, why or "full"
	end
	commit()
	return true, titles or {}
end

function Winter.view(t, acct, cid: any, at: number?)
	at = at or Winter.nowOf(t) -- (관리자의 미리 보기 날짜 — t.shift · 2026-11-24 밤)
	local now = at or Winter.clock()
	local on = Winter.on(now)
	if on then
		roll(t, now)
	end
	local burnName, burnLv, name = nil, nil, nil
	if acct then
		for _, c in acct.chars do
			if t.burn and c.id == t.burn then
				burnName = c.name
				burnLv = (c.hero and c.hero.level) or nil -- (저장된 레벨 — 지금 들어와 있는 캐릭터면 화면이 제 레벨을 쓴다)
			end
			if c.id == cid then
				name = c.name
			end
		end
	end
	local got = {}
	for _, r in D.burn.rewards do
		if t.burnGot[r.lv] then
			table.insert(got, r.lv)
		end
	end
	local shop = {}
	for _, item in D.shop do
		if item.limit then
			shop[item.id] = Winter.boughtIn(t, item, now)
		end
	end
	local curPass = Winter.phaseOf(now)
	local passes = {}
	for n = 1, #PASSES do
		point(t, n)
		local c = {}
		for _, k in COUNTS do
			c[k] = t.pass.c[k] or 0
		end
		passes[n] = { n = n, c = c, wp = t.pass.wp, pts = t.pass.pts, step = Winter.passStep(t), free = t.pass.free, paid = t.pass.paid, freeX = numList(t.pass.fx), paidX = numList(t.pass.px), prem = t.pass.prem,
			live = n == curPass and on, over = n < curPass or not on } -- live = 지금 진행 중인 장 · over = 끝난 장(닿은 칸만 받는다)
	end
	point(t, curPass)
	return {
		on = on,
		name = name,
		burn = t.burn,
		burnMine = t.burn ~= false and t.burn == cid,
		burnName = burnName,
		burnLv = burnLv,
		burnGot = got,
		hunt = { kills = t.hunt.kills, got = t.hunt.got, all = t.hunt.all, all2 = t.hunt.all2, ready = Winter.huntReady(t, now) },
		shop = shop,
		pass = passes[curPass], passes = passes, passNow = curPass, -- 지금 장의 것(그 전의 이름 그대로) · 장마다의 것 · 지금의 장(2026-12-01 밤 — freeX · paidX = 띄엄띄엄 받은 단계)
		jr = { done = idList(t.jr.done, MISSION), got = idList(t.jr.got, MISSION), gift = idList(t.jr.gift, CHAPTER), ready = Winter.journeyReady(t, now), ready1 = Winter.journeyReady(t, now, 1), ready2 = Winter.journeyReady(t, now, 2), have = Winter.missionHaves(t, now) }, -- 눈꽃 여정(2026-11-27) · 설날 여정(have = 미션마다 지금까지의 수 — 2026-12-30 S916)
		more = More.view(t.mo, t, now), -- 겨울 내내(2026-12-01)
		phase = Winter.phaseOf(now), -- 지금의 축제(1 = 첫눈 축제 · 2 = 설날 대축제 — 창이 탭 · 상점 · 여정의 장을 고른다: 2026-12-23 S846)
		next = Winter.nextWeek(now),
		left = math.max(0, Winter.END - now), -- 끝나는 날까지 남은 초(창의 그림 띠 「D-n」 — 2026-11-28 · 관리자의 미리 보기 날짜를 따른다)
	}
end

return Winter
