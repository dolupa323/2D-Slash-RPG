-- 룬(2026-12-16 S792 — 공방 js/lune/design/gem.js · 수치는 data/items.generated.luau의 GEM). 사용자: "로스트아크 보석 시스템을 가져올거야 룬이라는 이름으로바꿀거고 …
--  옵션은 스킬퍼뎀+몇퍼센트 이런식인거고 그 옵션은 달돈을 가지고 돌릴수있는거야 랜덤으로 … 합성해서 더 높은레벨의 보석으로만들수있고 전투력도 … 점유율을 가졌냐에따라 올라야하고".
--  화면도 서버도 모르는 순수한 셈이다. 가방에서 옮기는 일(끼기 · 빼기 · 합성 · 옵션 변경)은 sim/bag.luau의 Bag.gem*이 이것을 써서 한다.
--  룬 하나 = 가방의 장비 탭에 놓이는 물건: { id, slot = "gem", stage = 1, q = 1, star = 0, who = 직업, g = 스킬, lv = 레벨(1 ~ max), fails = 0, broken = false, lock? }
--   (slot이 "gem"이라 장비의 부위표(items.luau SLOT)에 없다 — 장비의 셈(강화 · 옵션 · 분해 · 판매 · 장착)은 룬을 받지 않는다: Gem.is로 거른다)
--  낀 룬 = h.gems(길이 slots — 빈 칸은 false · 저장은 Hero.pack의 gems) · 효과 = h.gemFx([스킬] = 피해 +% — Gem.refresh가 셈한다 · sim/room.luau Room:gemMul이 곱한다)
local D = require(script.Parent.Parent.data["items.generated"]).GEM
local CLASSES = require(script.Parent.Parent.data["classes.generated"])
local COMBAT = require(script.Parent.Parent.data["combat.generated"])

local Gem = {}
Gem.D = D
Gem.MAX = D.max
Gem.SLOTS = D.slots
Gem.W = D.words

local FACE_BASE = COMBAT.faceBase or {} -- (무니의 「가호」 얼굴 → 그 스킬)
local READY = COMBAT.ready or {}
local TYPES = {}
for _, t in D.types do
	TYPES[t] = true
end

-- 직업마다 룬을 낄 수 있는 스킬(차수의 차례 · 각성기는 끝에) · 스킬의 이름
local LIST, FITS, NAME, JOB = {}, {}, {}, {}
for class, c in CLASSES.classes do
	local list, fits = {}, {}
	local function add(sk, job: number)
		NAME[sk.id] = NAME[sk.id] or sk.name -- (대상이 아닌 스킬의 이름도 — 대상에서 빠진 스킬의 룬이 경매장 · 교환에 남아 있어도 이름이 보이게 · S836)
		if TYPES[sk["type"]] and not FACE_BASE[sk.id] and READY[sk.id] and not fits[sk.id] then
			fits[sk.id] = true
			table.insert(list, sk.id)
			NAME[sk.id] = sk.name
			JOB[sk.id] = job
		end
	end
	for _, tier in c.tiers or {} do
		for _, sk in tier.skills or {} do
			add(sk, tier.job)
		end
	end
	if c.awaken then
		add(c.awaken, 5)
	end
	LIST[class], FITS[class] = list, fits
end

-- 그 직업이 룬을 낄 수 있는 스킬들(차례대로)
function Gem.skills(class: any): { string }
	return LIST[class] or {}
end
-- 그 스킬이 그 직업의 룬이 될 수 있는가
function Gem.fits(class: any, id: any): boolean
	return typeof(class) == "string" and typeof(id) == "string" and FITS[class] ~= nil and FITS[class][id] == true
end
-- 스킬 · 직업의 이름(화면의 글 — 한국어: 화면이 번역한다)
function Gem.skillName(id: any): string
	return NAME[id] or tostring(id)
end
function Gem.className(class: any): string
	local c = CLASSES.classes[class]
	return if c then c.name else tostring(class)
end
-- 그 레벨의 피해 +%
function Gem.pct(lv: any): number
	return (typeof(lv) == "number" and D.pct[lv]) or 0
end
-- 옵션 변경의 달돈
function Gem.rerollCost(lv: any): number
	return (typeof(lv) == "number" and D.reroll[lv]) or 0
end

function Gem.is(it: any): boolean
	return typeof(it) == "table" and it.slot == "gem"
end
function Gem.make(class: string, skill: string, lv: number)
	return { slot = "gem", stage = 1, q = 1, star = 0, who = class, g = skill, lv = lv, fails = 0, broken = false }
end
-- 저장된 것 · 받은 것의 꼴이 맞는가. 스킬은 그 직업의 것인지 보지 않는다 — 뒤에 스킬이 빠지거나 갈래가 바뀌어도 룬을 잃지 않게(효과만 없다: Gem.fx가 Gem.fits로 거른다 · 옵션 변경으로 살린다)
function Gem.valid(it: any): boolean
	if not Gem.is(it) then
		return false
	end
	local lv = it.lv
	return typeof(lv) == "number" and lv == math.floor(lv) and lv >= 1 and lv <= D.max and LIST[it.who] ~= nil and typeof(it.g) == "string" and #it.g > 0 and #it.g <= 40
end
-- 이름(가방 · 상세 · 경매장): 「Lv.3 룬」
function Gem.name(it): string
	return (string.gsub(D.words.item, "{lv}", tostring(it.lv)))
end
-- 효과 한 줄: 「무영섬 피해 +9%」
function Gem.effectText(it): string
	local t = string.gsub(D.words.effect, "{skill}", Gem.skillName(it.g))
	t = string.gsub(t, "{p}", tostring(Gem.pct(it.lv)))
	return t
end

-- 얻었을 때의 알림: 「룬을 얻었다 — 무영섬 피해 +9%」
function Gem.gotText(it): string
	return Gem.sayText("got", it)
end
-- 룬 하나를 넣은 글(words의 이름: got · fused · rolled — {skill} · {p} · {lv})
function Gem.sayText(key: string, it): string
	local t = string.gsub(D.words[key] or "", "{skill}", (string.gsub(Gem.skillName(it.g), "%%", "%%%%")))
	t = string.gsub(t, "{p}", tostring(Gem.pct(it.lv)))
	t = string.gsub(t, "{lv}", tostring(it.lv))
	return t
end

-- 저장 줄(가방 · 창고 · 경매장 · 교환 — Items.packRow와 같은 자리): { "gem", lv, 1, 0, who, 0, 0, g, false, 잠금(1 · 0), 교환 불가(1) }
function Gem.packRow(it)
	local row = { "gem", it.lv, 1, 0, it.who, 0, 0, it.g }
	if it.lock or it.nt then
		row[9] = false
		row[10] = if it.lock then 1 else 0
	end
	if it.nt then
		row[11] = 1
	end
	return row
end
function Gem.unpackRow(row: any)
	if typeof(row) ~= "table" or row[1] ~= "gem" then
		return nil
	end
	local it = Gem.make(row[5], row[8], row[2])
	if row[10] == 1 then
		it.lock = true
	end
	if row[11] == 1 then
		it.nt = true
	end
	return if Gem.valid(it) then it else nil
end
-- 보낼 꼴(화면): 그대로
function Gem.view(it)
	return { id = it.id, slot = "gem", stage = 1, q = 1, star = 0, who = it.who, g = it.g, lv = it.lv, lock = it.lock, nt = it.nt }
end

-- 무게(배열 — 레벨 1부터)로 레벨을 굴린다
local function pickLv(rng, weights): number
	local total = 0
	for _, w in weights do
		total += w
	end
	if total <= 0 then
		return 1
	end
	local r = rng:NextNumber(0, total)
	for i, w in weights do
		r -= w
		if r < 0 then
			return math.clamp(i, 1, D.max)
		end
	end
	return math.clamp(#weights, 1, D.max)
end
-- 그 직업의 스킬 가운데 하나(not = 나오지 않을 스킬)
function Gem.rollSkill(rng, class: string, not_: string?): string?
	local list = LIST[class]
	if not list or #list == 0 then
		return nil
	end
	local pool = list
	if not_ and #list > 1 then
		pool = {}
		for _, id in list do
			if id ~= not_ then
				table.insert(pool, id)
			end
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end
-- 대상에서 빠진 스킬의 룬(GEM.gone — 2026-12-22 S836: 묶기 스킬 「수정 감옥」 · 「저승 사슬」은 피해가 없어 그 룬은 아무 효과가 없었다)을
--  그 룬의 직업의 다른 스킬의 룬으로 바꾼다(레벨 · 잠금 그대로 · 공짜). 캐릭터로 들어올 때 서버가 부른다(modules/charsOps.luau) — 가방의 장비 탭 · 창고 · 낀 룬.
--  고르는 스킬은 그 룬의 번호 · 레벨로 정해지는 무작위(같은 저장을 다시 읽어도 같은 결과). 바꾼 수를 돌려준다
local GONE = {}
for _, id in D.gone or {} do
	GONE[id] = true
end
function Gem.fixGone(h): number
	local n = 0
	local function fix(it, salt: number)
		if Gem.is(it) and GONE[it.g] and not Gem.fits(it.who, it.g) then
			local g = Gem.rollSkill(Random.new((it.id or 0) * 7919 + it.lv * 131 + salt), it.who)
			if g then
				it.g = g
				n += 1
			end
		end
	end
	for i, it in h.gear or {} do
		fix(it, i)
	end
	for i, it in (h.store and h.store.gear) or {} do
		fix(it, 1000 + i)
	end
	for i, it in h.gems or {} do
		fix(it, 2000 + i)
	end
	if n > 0 then
		Gem.refresh(h)
	end
	return n
end

-- 떨어지는 룬: kind = "mob"(사냥터의 보통 몬스터) · "boss"(스토리 · 필드의 보스 — 2026-12-21 S816부터 자료에 줄이 없다 = 나오지 않는다) · 주간 보스의 상자는 Gem.rollWeekly. mul = 드롭 배율 · 없으면 nil
function Gem.rollDrop(rng, class: string, kind: string, mul: number?)
	local t = D.drop[kind]
	if not t or not LIST[class] then
		return nil
	end
	if rng:NextNumber(0, 100) >= t.chance * (mul or 1) then
		return nil
	end
	local g = Gem.rollSkill(rng, class)
	return if g then Gem.make(class, g, pickLv(rng, t.lv)) else nil
end
-- 주간 보스의 상자(받을 사람마다 따로): mode = "normal" · "hard" → 룬의 목록(없으면 빈 목록)
--  2026-12-21 S816 사용자 "노말에서는 안뜨고, 하드에서는 1레벨짜리 여러개 한 3~4개 뜨는거야 풀드랍기준": 자료에 줄이 있는 난이도만(하드) · 수 = n x 드롭 배율 —
--   정수 몫은 그대로, 나머지는 확률로 하나 더(n 2: 배율 1 = 2개 · 1.25 = 2 ~ 3개 · 1.5 = 3개 · 1.75 = 3 ~ 4개). 전에는 확률(chance)로 하나였다
function Gem.rollWeekly(rng, class: string, mode: string, mul: number?): { any }
	local out = {}
	local t = D.drop.weekly and D.drop.weekly[mode]
	if not t or not LIST[class] then
		return out
	end
	local want = (t.n or 0) * (mul or 1)
	local count = math.floor(want + 1e-9)
	if rng:NextNumber() < want - count then
		count += 1
	end
	for _ = 1, count do
		local g = Gem.rollSkill(rng, class)
		if g then
			table.insert(out, Gem.make(class, g, pickLv(rng, t.lv)))
		end
	end
	return out
end

-- 낀 룬의 효과: [스킬] = 피해 +%(같은 스킬 둘이면 높은 것 하나 — 다른 직업의 룬은 세지 않는다) · best[칸] = 그 칸의 룬이 적용되는가
function Gem.fx(h)
	local fx, at = {}, {}
	for i = 1, D.slots do
		local it = h.gems and h.gems[i]
		if Gem.is(it) and it.who == h.class and Gem.fits(h.class, it.g) then
			local p = Gem.pct(it.lv)
			if not fx[it.g] or p > fx[it.g] then
				fx[it.g], at[it.g] = p, i
			end
		end
	end
	local best = {}
	for _, i in at do
		best[i] = true
	end
	return fx, best
end
-- 낀 룬이 바뀌었다(끼기 · 빼기 · 불러오기 · 직업이 바뀜): h.gemFx를 다시 셈한다(비면 nil — Room:gemMul이 1)
function Gem.refresh(h)
	local fx = Gem.fx(h)
	h.gemFx = if next(fx) then fx else nil
end

-- 전투력의 룬 배수: 1 + Σ 점유율(그 직업 · 차수 — design/gem.js share) x 룬의 % / 10000 (Hero.power · Hero.specView가 곱한다)
function Gem.powerK(h): number
	local fx = h.gemFx
	if not fx then
		return 1
	end
	local per = D.share[h.class]
	local share = per and per[math.clamp(h.job or 1, 1, #per)]
	if not share then
		return 1
	end
	local add = 0
	for id, p in fx do
		add += (share[id] or 0) * p
	end
	return 1 + add / 10000
end

-- 빈 칸(없으면 nil)
function Gem.freeSlot(h): number?
	for i = 1, D.slots do
		if not (h.gems and h.gems[i]) then
			return i
		end
	end
	return nil
end
-- 낀 룬들(저장 꼴 — Hero.pack): 칸의 차례 그대로(빈 칸은 false · 맨 뒤 빈 칸은 뺀다)
function Gem.pack(h)
	local out, last = {}, 0
	for i = 1, D.slots do
		local it = h.gems and h.gems[i]
		if Gem.is(it) then
			out[i] = Gem.packRow(it)
			last = i
		else
			out[i] = false
		end
	end
	for i = #out, last + 1, -1 do
		out[i] = nil
	end
	return if last > 0 then out else nil
end
-- 낀 룬을 푼다(Hero.unpack): 칸의 차례 그대로. 꼴이 맞지 않는 줄(Gem.valid — 깨진 저장)만 빈 칸이 된다
function Gem.unpack(rows: any): { any }
	local gems = table.create(D.slots, false)
	if typeof(rows) ~= "table" then
		return gems
	end
	for i = 1, D.slots do
		local it = Gem.unpackRow(rows[i])
		if it then
			gems[i] = it
		end
	end
	return gems
end
-- 보낼 꼴(내 상태 · 장비 창): 칸마다 Gem.view(빈 칸 false) · on[칸] = 적용되는가
function Gem.viewSlots(h)
	local out = table.create(D.slots, false)
	local _, best = Gem.fx(h)
	for i = 1, D.slots do
		local it = h.gems and h.gems[i]
		if Gem.is(it) then
			local v = Gem.view(it)
			v.on = best[i] == true
			out[i] = v
		end
	end
	return out
end

return Gem
