-- 숫자 뼈대의 식 — 공방 설계 자료(dino-workshop/js/lune/design/numbers.js · economy.js)와 같은 식을 다시 짠 것.
--  상수는 data/numbers.generated.luau에서 읽는다(여기에 숫자를 직접 적지 않는다). 공방의 식을 고치면 여기도 같이 고친다 —
--  tools/test/tests/11_lune_numbers.luau가 공방에서 셈한 값(checks)과 맞춰 본다.
local D = require(script.Parent.Parent.data["numbers.generated"])

local C, POWER, BODY, STATS, SPEC = D.CURVE, D.POWER, D.BODY, D.STATS, D.SPEC
local MAX = D.MAX_LEVEL

local N = {}
N.MAX_LEVEL = MAX
-- 레벨의 진짜 상한(2026-11-05 사용자 "만렙은 200 이고 절대 레벨업이 불가능한수준으로 151을 찍는것도 불가능하게") · Lv.150부터 다음 레벨까지의 경험치. MAX_LEVEL(150)은 만렙의 기록 · 칭호 · 순위 · 곡선의 기준 그대로
N.LEVEL_CAP = D.LEVEL_CAP or MAX
-- Lv.200 다섯 사람(랭킹 보상 · 석상 · 칭호 — 2026-12-18 S804 사용자: "나중에 만렙풀린다고 동상 박제가 변동되면안되는거고")의 레벨 — 상한(LEVEL_CAP)이 올라도 200 그대로.
--  Lv.200에 오른 때(hero.capAt) · 기록에 적히는 사람(server modules/titles.luau) · 석상(rankSync.luau statue200Rows)이 이것을 본다(레벨 판의 차례는 LEVEL_CAP 그대로 — sim/rank.luau)
N.TOP_LEVEL = 200
N.XP_TOP = D.XP_TOP or { first = 1e8, ratio = 1.122 } -- Lv.150부터 한 레벨 = first x ratio^(L - 150) · knee부터 앞 레벨 x ratio2(2026-12-09 S691 — 아래 N.xpNeed) (2026-11-11 벽을 풀었다 — 공방 jobs.js: 별 · 룬 · 쿠폰 · 패스를 다 쓰는 24시간 사냥으로 150 → 200 약 90일 · 그 전 XP_WALL 720억)
N.data = D

local function round(v: number): number
	return math.floor(v + 0.5)
end

-- ---- 레벨과 경험치 ----
-- Lv.30까지는 쉽게(공방 numbers.js의 CURVE.soft — 사용자 2026-10-11): 한 레벨에 드는 시간의 배수 · 일반 몬스터의 한 방의 배수. Lv.29까지 낮고, 그 뒤로 조금씩 올라 back에서 1
local function rampBack(L: number, s): number
	return if L <= s.upto then s.mul elseif L >= s.back then 1 else s.mul + (1 - s.mul) * (L - s.upto) / (s.back - s.upto)
end
function N.softTimeAt(L: number): number
	local s = C.soft.time
	return if L <= s.from then 1 elseif L < s.low then 1 - (1 - s.mul) * (L - s.from) / (s.low - s.from) else rampBack(L, s)
end
function N.softHitAt(L: number): number
	return rampBack(L, C.soft.hit)
end
function N.minutesAt(L: number): number -- 그 레벨에서 다음 레벨까지 드는 분
	return (C.T0 + C.C * L ^ C.K) * N.softTimeAt(L)
end
function N.rateAt(L: number): number -- 같은 레벨 몬스터를 1분에 몇 마리 잡나
	return C.rate0 + (C.rate1 - C.rate0) * L / MAX
end
function N.killsAt(L: number): number
	return round(N.minutesAt(L) * N.rateAt(L))
end
function N.mobXp(L: number): number
	return round(C.xp0 * C.xpR ^ L)
end
-- 초반 몬스터의 체력 배수: Lv.1에 ease.from에서 Lv.ease.upto에 1까지 고르게(그 뒤는 1)
function N.easeAt(L: number): number
	local e = C.ease
	return if L >= e.upto then 1 else e.from + (1 - e.from) * (L - 1) / (e.upto - 1)
end
-- ---- 스펙(2026-10-15 — 공방 numbers.js 2-1의 SPEC: 메이플의 스탯 공격력 방식) ----
--  스탯 공격력 = (주스탯 x 4 + 부스탯) x 공격력 / 100 (그 위에 공격력% · 데미지% · 최종 데미지%를 곱한다 — sim/hero.luau)
function N.weaponAtk(stage: number): number -- 무기의 기본 공격력(보통)
	return SPEC.weapon.atk0 + SPEC.weapon.atk1 * stage
end
function N.armorStat(stage: number): number -- 방어구의 기본 올스탯(보통)
	return SPEC.armor.stat0 + SPEC.armor.stat1 * stage
end
function N.armorDef(stage: number): number -- 방어구의 기본 방어력(보통)
	return SPEC.armor.def0 + SPEC.armor.def1 * stage
end
function N.armorAtk(stage: number): number -- 방어구의 기본 공격력(보통 — 장신구는 SPEC.acc.atk배 · 2026-10-28)
	return SPEC.armor.atk0 + SPEC.armor.atk1 * stage
end
-- 별 n개가 기본 옵션에 붙인 %(kind = "weapon" | "armor" — 장신구도 방어구의 셈): 1~15성은 별마다 star[1], 16성부터 star[2]
function N.starPct(kind: string, star: number): number
	local pcts = if kind == "weapon" then SPEC.star.weapon else SPEC.star.armor
	local k = SPEC.star.from - 1
	return pcts[1] * math.min(star, k) + pcts[2] * math.max(0, star - k)
end
function N.statAtk(main: number, sub: number, atk: number): number
	return (SPEC.main * main + SPEC.sub * sub) * atk / 100
end
-- 그 레벨의 기준 스탯 공격력: 같은 레벨 보통 무기 + 방어구 넷(별 없음) · 찍은 점수를 다 주스탯에 — 몬스터 체력의 기준이라 방어구의 공격력(2026-10-28)은 넣지 않는다
function N.refAttack(L: number): number
	local all = 4 * N.armorStat(L)
	return N.statAtk(STATS.base + STATS.perLevel * (L - 1) + all, STATS.base + all, N.weaponAtk(L))
end
-- 받는 피해 감소 %: def = 끼고 있는 방어구의 방어력 합(같은 레벨 방어구 넷 = 30%)
function N.cutOf(def: number, mobLv: number): number
	return SPEC.cut.max * def / (def + 4 * N.armorDef(mobLv))
end
-- 일반 몬스터의 체력 = 7.5 x 그 레벨의 기준 스탯 공격력 x ease(2026-10-15 — 기준 차림으로 몬스터 하나에 드는 타수가 예전과 같다)
function N.mobHp(L: number): number
	return round(SPEC.hpK * N.refAttack(L) * N.easeAt(L))
end
-- 레벨 구간마다 한 레벨의 경험치를 줄이는 몫(2026-11-25 사용자 "120레벨까지 경험치 요구량 25%정도 줄이고 120레벨부터 160레벨까지 경험치요구량 15%정도 줄이고" — 공방 numbers.js XP_CUT · xpCut: Lv.1 ~ 119 x 0.75 · 120 ~ 159 x 0.85)
function N.xpCut(L: number): number
	for _, c in D.XP_CUT or {} do
		if L < c.below then
			return c.k
		end
	end
	return 1
end
-- Lv.150부터 한 레벨(2026-12-09 S691 사용자 "150이후부터 200이 엄청 빡세 그냥 전체적으로 줄이고 … 200찍는데 한 3개월 … 역전현상은 벌어져서는 안되는거고" — 공방 jobs.js XP_TOP):
--  first(1억) x ratio(1.138)^(L - 150) · knee(178)부터는 앞 레벨 x ratio2(1.068). 150 1.0억 · 160 3.6억 · 170 13.3억 · 180 40.0억 · 190 77.1억 · 199 139.5억(그 전 1,399.6억)
--  실제 사냥 하루 6시간으로 150 → 200 약 91일(그 전 약 477일) · 매 레벨 앞 레벨보다 크다. XP_CUT은 Lv.149까지만(150부터는 이 곡선 그대로).
--  이미 지난 레벨은 sim/account.luau Account.xpFix가 옛 필요량과의 차이를 경험치로 더해 새 곡선으로 다시 센다
function N.xpNeed(L: number): number -- 다음 레벨까지 필요한 경험치(공방 numbers.js xpNeed · xpTop과 같은 셈)
	if L >= MAX then
		local T = N.XP_TOP
		if T.knee2 and L >= T.knee2 then
			-- Lv.195부터 앞 레벨 x ratio3(1.01 — 2026-12-21 S819 사용자 "195~200 구간 좀 완화하고": 195 101.4억 … 199 105.5억 · 그 전 107.2 … 139.4억). 이미 지난 레벨은 Account.xpFix195
			return round(N.xpNeed(T.knee2 - 1) * T.ratio3 ^ (L - T.knee2 + 1))
		end
		if T.knee and L >= T.knee then
			return round(N.xpNeed(T.knee - 1) * T.ratio2 ^ (L - T.knee + 1))
		end
		return round(T.first * T.ratio ^ (L - MAX))
	end
	return round(N.killsAt(L) * N.mobXp(L) * (D.XP_EASE or 1) * N.xpCut(L)) -- XP_EASE = Lv.1 ~ 149의 몫(2026-11-06 「150레벨까지 조금 완화」 — 0.8 · 공방 numbers.js)
end
-- 내 레벨과 몬스터 레벨의 차이에 따른 경험치 %(차이 10 안쪽 100 · 11~20은 한 레벨마다 5씩 줄어 50까지 · 21 넘으면 10)
--  내 레벨은 150(MAX_LEVEL)까지만 센다(2026-11-11 — 몬스터가 Lv.150에서 끝나 Lv.171부터는 어디서든 10%였다 · 150 → 200을 사냥으로 갈 수 있게)
--  → 2026-11-27 6지역(Lv.160~170)을 열며 150이 아니라 XP_GAP_TOP(열린 사냥터의 가장 높은 몬스터 레벨 — 공방 jobs.js)까지 센다(그 전에는 Lv.170이 Lv.170 몬스터를 잡아도 50%)
local GAP_TOP = D.XP_GAP_TOP or MAX
function N.xpRate(myLevel: number, mobLevel: number): number
	local diff = math.abs(math.min(myLevel, GAP_TOP) - mobLevel)
	local rule = D.XPRULE.diff
	if diff <= rule[1].upto then
		return rule[1].pct
	elseif diff <= rule[2].upto then
		return rule[1].pct - (rule[1].pct - rule[2].pct) * (diff - rule[1].upto) / (rule[2].upto - rule[1].upto)
	end
	return rule[3].pct
end
function N.spAt(L: number): number -- 그 레벨이 될 때 받는 스킬 포인트
	local sp = D.SP.early
	for _, step in D.SP.steps do
		if L >= step[1] then
			sp = step[2]
		end
	end
	return if L > D.SP.steps[#D.SP.steps][1] then 0 else sp
end

-- ---- 전투력 ----
function N.refPower(L: number): number -- 그 레벨의 사냥 장비를 다 찬 전투력
	return round(POWER.base * POWER.grow ^ L)
end

-- ---- 능력치 ----
function N.apAt(L: number): number -- 그 레벨까지 받은 능력치 점수
	return STATS.perLevel * (L - 1)
end
function N.statAttack(main: number, sub: number): number
	return STATS.mainW * main + STATS.subW * sub
end
-- 능력치 효율: 다 주 능력치에 찍었을 때 1. toHp = 체력에 찍은 점수 · toSub = 부 능력치에 찍은 점수
function N.statEff(L: number, toHp: number?, toSub: number?): number
	local hp, sub = toHp or 0, toSub or 0
	return N.statAttack(STATS.base + N.apAt(L) - hp - sub, STATS.base + sub) / N.statAttack(STATS.base + N.apAt(L), STATS.base)
end

-- ---- 맞는 쪽 ----
function N.baseHp(L: number): number
	return round(BODY.hp0 * BODY.hpR ^ L)
end
function N.hpOf(class: string, L: number, toHp: number?): number
	return round(N.baseHp(L) * BODY.classHp[class] * (1 + (toHp or 0) * STATS.hpPerPoint / 100))
end
-- 능력치 1점의 효과 — 능력치 창에서 능력치에 마우스를 올리면 보여 주는 값(공방 numbers.js의 statGain과 같은 식).
--  2026-10-15부터: main · sub = 주스탯 · 부스탯 1점이 스탯 공격력에 더하는 값(= 4 · 1 x 공격력 / 100 — atk = 지금 낀 무기의 공격력, 안 주면 그 레벨의 기준 무기) · hp = 체력 1점이 최대 체력에 더하는 값
function N.statGain(class: string, L: number, atk: number?)
	local a = atk or N.weaponAtk(L)
	return { main = SPEC.main * a / 100, sub = SPEC.sub * a / 100, hp = N.baseHp(L) * BODY.classHp[class] * STATS.hpPerPoint / 100 }
end
function N.armorCut(armorLv: number, mobLv: number): number -- 방어구 네 부위가 모두 그 단계(보통 · 별 없음)일 때 받는 피해 감소 %
	return N.cutOf(4 * N.armorDef(armorLv), mobLv)
end
-- 한 방의 크기. kind = mob 일반 몬스터 · field 필드 보스 · lieutenant 부관 · boss · big · wipe
function N.hitOf(kind: string, mobLv: number, armorLv: number?): number
	return round(N.baseHp(mobLv) * BODY.hit[kind] / 100 * (if kind == "mob" then N.softHitAt(mobLv) else 1) * (1 - N.armorCut(armorLv or mobLv, mobLv) / 100))
end
-- 방어로 줄이기 전의 한 방(방어구는 sim/items.luau의 cut이 부위마다 셈한다)
function N.rawHit(kind: string, mobLv: number): number
	return N.baseHp(mobLv) * BODY.hit[kind] / 100 * (if kind == "mob" then N.softHitAt(mobLv) else 1)
end
function N.deathMinutes(L: number): number -- 쓰러진 뒤 벌칙이 이어지는 분
	return round(BODY.death.min + (BODY.death.max - BODY.death.min) * L / MAX)
end
-- 그 레벨에 쓰는 물약(이름 · 회복 % · 값)
function N.potionAt(L: number)
	local best = BODY.potion[1]
	for _, p in BODY.potion do
		if p.lv <= L then
			best = p
		end
	end
	return best
end

-- ---- 달돈 ----
function N.killMoney(L: number): number -- 같은 레벨 몬스터 한 마리의 평균 달돈
	return L * (D.COIN.a + L / D.COIN.b)
end

return N
