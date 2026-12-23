-- 1차의 온오프 사출기 · 핵심 장치 · 패시브 — 직업마다 셋(공방 js/lune/design/combat.js의 KIT1 → data/combat.generated.luau의 kit).
--  사용자 2026-10-08: "스킬중에 지금 온오프, 차지 이런거 구현 안된건가요" · "지금 옮기던 작업을 하다가 만거죠?" — 사냥기 · 보스기 · 이동기만 옮기고 멈춰 있던 것을 마저 옮겼다.
--   액시온   메아리 도끼(도끼질 세 번째 타마다 달빛 도끼) · 힘 모으기(강타 기술의 키를 누르고 있으면 모인다) · 묵직한 몸(최대 체력 +)
--   리븐     그림자 표창(베기가 맞으면 40%로 표창) · 표식(표식이 있는 적에게 치명타) · 날랜 몸(걸음 · 뛰는 힘 · 회피)
--   리퍼     혼불(낫질이 맞으면 2초에 한 번) · 사신 게이지(맞히면 · 쓰러뜨리면 찬다 — 가득하면 사신화 · 2026-10-31 게이지 직업) · 생기 흡수(쓰러뜨리면 체력 회복)
--   무니     수정 조각(대검이 맞으면 1.5초에 한 번, 수정마다 조각) · 수정 공명(수정이 맺히고, 곁에서 쓴 대검이 수정에서도 나간다) · 지키는 마음(받는 피해 -)
--   살라맨더 불티(주먹이 맞을 때마다) · 열기(맞히면 오르고 50부터 달아오름 — 불꽃이 한 번 더) · 뜨거운 피(체력이 찬다 · 달아오르면 걸음 +)
--  여기는 화면도 방도 모르는 셈이다: 캐릭터의 표(sim/hero.luau)에 얹는 상태 h.kit과, 레벨에 따른 값들. 맞혔을 때 따라 나가는 것(사출기 · 표식 · 수정 …)은 sim/room.luau가 이 값으로 푼다.
--  모든 "세기"는 마스터했을 때의 값이고, 그 스킬의 레벨에 따른 배수(레벨 1에서 40% → 마스터 100%)를 곱한다. 확률 · 시간 · 개수는 레벨과 상관없다.
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local CLASSES = require(script.Parent.Parent.data["classes.generated"])

local KIT = COMBAT.kit -- [직업] = { skills, toggle, core, passive }
local SKILL = COMBAT.kitSkill -- [스킬] = { who, role, max }
local PASS = COMBAT.passive -- 2~4차의 패시브가 장치를 키운다(깊은 호흡 = 3단계 · 영혼 주머니 = 영혼 8 · 끓는 피 = 열기) — 셈은 sim/passives.luau, 여기서는 장치의 크기만 읽는다
local FLOOR = CLASSES.skillRule.floor
local Items = require(script.Parent.items) -- (장비 추가 옵션 — 2026-11-07)
local Buffs = require(script.Parent.buffs) -- (사신화의 조건 · 시간을 버프에 건다 — 아래 Buffs.hooks)

local Kit = {}

-- ---------- 무니의 두 얼굴(2026-11-20 무니 — 사용자: "좋다 무니 이렇게 픽스하고" · 공방 design/jobs.js의 faces · FACES) ----------
--  「검」(대검 딜러)과 「가호」(힐러)는 따로 논다 — 같은 키의 스킬이 「가호」에서는 다른 스킬이다. 게임에서 「가호」의 얼굴은 따로 된 이름표(<이름표>_g)다:
--   제 수치(쓰는 스킬 COMBAT.cast · 버프 · 설치)와 제 다시 쓰기를 갖고, 레벨 · 배웠는가는 그 스킬(base)의 것(sim/hero.luau — 스킬 표가 얼굴의 이름표를 그 스킬로 읽는다).
local FACE_BASE = COMBAT.faceBase or {} -- [얼굴의 이름표] = 그 스킬
local FACE_OF = COMBAT.faceOf or {} -- [스킬] = 「가호」의 얼굴의 이름표
function Kit.base(id: any)
	return FACE_BASE[id] or id
end
function Kit.isFace(id: any): boolean
	return FACE_BASE[id] ~= nil
end
function Kit.faceOf(id: any)
	return FACE_OF[id]
end
-- 화면이 받은 스킬 표(서버가 보낸 것 — 그냥 표)도 얼굴의 이름표를 그 스킬로 읽게 한다(서버의 표는 sim/hero.luau가 한다)
local FACE_MT = {
	__index = function(t, k)
		local base = FACE_BASE[k]
		if base then
			return rawget(t, base)
		end
		return nil
	end,
}
function Kit.faceSkills(skills: any)
	if typeof(skills) == "table" and getmetatable(skills) == nil then
		setmetatable(skills, FACE_MT)
	end
	return skills
end
Kit.data = KIT

local FOLLOW = {} -- [기술] = true: 장치와 사출기가 따라붙는 기술(도끼질 · 베기 · 낫질 · 대검 · 주먹)
for _, k in KIT do
	for _, id in k.skills do
		FOLLOW[id] = true
	end
end

-- 스킬 레벨의 효과(sim/hero.luau의 skillScale과 같은 셈 — 레벨 1에서 floor, 마스터에서 1. 배우지 않았으면 0)
local function scaleOf(lv: number, max: number): number
	if lv <= 0 then
		return 0
	end
	return FLOOR + (1 - FLOOR) * (if max > 1 then (lv - 1) / (max - 1) else 1)
end

-- 2~4차의 패시브 하나의 값과 세기(배우지 않았으면 nil, 0)
local function pass(h, id: string)
	local def = PASS[id]
	local lv = h.skills[id] or 0
	if not def or lv <= 0 or def.who ~= h.class then
		return nil, 0
	end
	return def.fx, scaleOf(lv, def.max)
end

-- 힘 모으기의 단계(액시온: 깊은 호흡을 배우면 3단계) · 모으는 영혼의 수(리퍼: 영혼 주머니) · 달아오르는 열기(살라맨더: 끓는 피)
function Kit.chargeLevels(h): number
	local fx = pass(h, "ax_charge2")
	local n = if fx then fx.levels else (KIT[h.class].core.levels or 0)
	-- 만근(액시온 4차 — 옛 「달 그림자 도끼」 자리 · 2026-10-28 리마스터): 한 단계 더(4단계 — 설계 KITUP.axion.fast.levels)
	local up = COMBAT.kitUp[h.class]
	local fast = up and up.fast
	if fast and fast.levels and h.skills and (h.skills[fast.id] or 0) > 0 then
		n += fast.levels
	end
	return n
end
-- ---------- 소환 리퍼(2026-12-01 사용자: "사신화 자체를 삭제하고 … 소환수를 소환" · "소환수는 … 각각 각자의 공격이 있고 각자의 dps 가 있는거야 … 훨씬 넓은영역을 커버" ·
--  "소환수 50퍼" · "그냥 게이지 자체를 없애자 그냥 소환하고 공격하고 그러는 컨셉으로 가자") — 수치는 공방 combat.js의 KIT1.reaper · PLACED · PASSIVE ----------
--  사신 게이지 · 사신화는 없다(그 전: 2026-10-31의 게이지 직업). 아래 다섯은 부르는 곳이 남아 있어 빈 것으로 둔다
function Kit.gaugeMax(_h): number
	return 0
end
function Kit.formed(_h): boolean
	return false
end
function Kit.formReady(_h): boolean
	return false
end
function Kit.gainGauge(_h, _kind: string, _n: number?): boolean
	return false
end
function Kit.noCd(_h, _typ: any): boolean
	return false
end
-- 소환수 넷(이름표는 그대로 — rp_form = 두건 쓴 눈 · rp_wisp2 = 외눈 까마귀 · rp_ghost = 망령 기사 · rp_ghost2 = 망령 군주). h.kit.sums[스킬] = 남은 초(방의 한 걸음이 고친다 — sim/room.luau stepPlaced)
Kit.SUMS = { "rp_form", "rp_wisp2", "rp_ghost", "rp_ghost2" }
function Kit.sumN(h): number
	local n = 0
	if h.class == "reaper" and h.kit and h.kit.sums then
		for _, id in Kit.SUMS do
			if (h.kit.sums[id] or 0) > 0 then
				n += 1
			end
		end
	end
	return n
end
-- 다른 사람의 화면에 알리는 것(Sums): { [스킬] = 남은 초(올림) }
function Kit.sumsView(h)
	local out = {}
	if h.class == "reaper" and h.kit and h.kit.sums then
		for _, id in Kit.SUMS do
			local left = h.kit.sums[id] or 0
			if left > 0 then
				out[id] = math.ceil(left)
			end
		end
	end
	return out
end
-- 소환수의 데미지 배수: 망령 지배(핵심 장치) + 망령 숙련
function Kit.sumDmg(h): number
	if h.class ~= "reaper" then
		return 1
	end
	local mul = 1 + (KIT.reaper.core.sumDmg or 0) * Kit.scale(h, "core")
	local fx, s = pass(h, "rp_wisp3")
	if fx and fx.sumDmg then
		mul += fx.sumDmg * s
	end
	return mul
end
-- 소환수의 공격 속도 배수(군주의 호령: 망령 군주가 나와 있는 동안 다른 셋) — 버프의 공격 속도(서늘한 손)는 방이 따로 곱한다
function Kit.sumHaste(h, id: string): number
	local fx, s = pass(h, "rp_wisp4")
	if fx and fx.lordHaste and id ~= "rp_ghost2" and h.kit.sums and (h.kit.sums.rp_ghost2 or 0) > 0 then
		return 1 + fx.lordHaste * s
	end
	return 1
end
-- 소환수 합체(사신의 시간 — 2026-12-21 S833 사용자 "그냥 데미지 올라가는게 아니라 소환되어있던 모든 소환수가 합체해서 가장강한 소환수를 극딜시간동안 소환해서 딜하는걸로"):
--  그 버프가 걸려 있는 동안 나와 있는 소환수가 한 몸이 되어 싸운다(방 sim/room.luau stepPlaced의 fuse · 화면 kits/reaper.luau). 소환수는 그대로 「나와 있는 것」이라
--  소환수를 세는 패시브(망령의 맹세 · 군단 각성 · 사신 강림 · 군주의 호령)는 전과 같다. 합쳐진 동안 그 소환수들의 데미지 x (1 + fuse x 버프의 세기) — 설계 combat.js BUFFS.rp_hour
function Kit.fused(h): boolean
	return h.class == "reaper" and Buffs.has(h, "rp_hour")
end
function Kit.fuseMul(h): number
	local b = h.buffs and h.buffs.rp_hour
	local def = Buffs.data.rp_hour
	if h.class ~= "reaper" or not b or b.t <= 0 or not def or not def.fx.fuse then
		return 1
	end
	return 1 + def.fx.fuse * b.pow
end
-- (S833) the awakening keeps what the old Reaper's Hour gave it: while the buff is on, that one skill's damage x (1 + awaken x buff power).
--  Without it the 20 s that holds the awakening measured 12% lower than before (test 104 TL + AWAKEN) - design combat.js BUFFS.rp_hour.awaken
function Kit.fuseAwaken(h, id: any): number
	local b = h.buffs and h.buffs.rp_hour
	local def = Buffs.data.rp_hour
	if id ~= "rp_origin" or h.class ~= "reaper" or not b or b.t <= 0 or not def or not def.fx.awaken then
		return 1
	end
	return 1 + def.fx.awaken * b.pow
end
-- 소환수의 지속 배수(넋의 그릇) · 빠르기의 배수(넓은 사냥터 — S752 2026-12-14부터 빠르기만: 적을 찾는 거리 · 돌아오는 거리는 늘리지 않는다)
function Kit.sumLife(h): number
	local fx, s = pass(h, "rp_soul2")
	return 1 + (if fx and fx.sumLife then fx.sumLife * s else 0)
end
function Kit.sumRoam(h): number
	local fx, s = pass(h, "rp_pact")
	return 1 + (if fx and fx.roam then fx.roam * s else 0)
end
-- 최종 데미지의 배수(망령의 맹세: 나와 있는 소환수 하나마다 · 군단 각성: 넷이 모두 나와 있으면) — sim/passives.luau Passives.atk가 곱한다
function Kit.sumFinal(h): number
	local n = Kit.sumN(h)
	if n <= 0 then
		return 1
	end
	local mul = 1
	local fx, s = pass(h, "rp_edge")
	if fx and fx.perSum then
		mul += fx.perSum * s * n
	end
	local fx2, s2 = pass(h, "rp_awaken")
	if fx2 and fx2.allSum and n >= #Kit.SUMS then
		mul += fx2.allSum * s2
	end
	return mul
end
-- 지목(사출기 — 켜 두었다)된 적에게 소환수의 데미지 배수
function Kit.focus(h): number
	local def = KIT.reaper.toggle
	return 1 + (def.focus or 0) * Kit.scale(h, "toggle")
end
function Kit.hotAt(_h): number
	return KIT.salamander.core.hot -- 연환 3단(2026-12-01 밤 S574 — 끓는 피가 기준을 낮추던 것을 뺐다)
end

-- 그 스킬이 어느 직업의 어느 갈래인가({ who, role("toggle" · "core" · "passive"), max } — 장치가 아니면 nil)
function Kit.skill(id: any)
	return if typeof(id) == "string" then SKILL[id] else nil
end

-- 그 캐릭터의 그 갈래의 자료 · 레벨 · 세기(레벨의 효과)
function Kit.def(h, role: string)
	return KIT[h.class][role]
end

function Kit.level(h, role: string): number
	return h.skills[KIT[h.class][role].id] or 0
end

function Kit.scale(h, role: string): number
	local def = KIT[h.class][role]
	if not def or not def.id then
		return 0 -- a class without that part (bow has no core, S845: the export writes core = {})
	end
	return scaleOf(h.skills[def.id] or 0, SKILL[def.id].max)
end

-- 그 기술에 장치와 사출기가 따라붙는가
function Kit.follows(skillId: any): boolean
	return FOLLOW[skillId] == true
end

-- 캐릭터에 얹는 그때그때의 상태. 저장하는 것은 사출기를 켰는지(on)뿐이다(sim/hero.luau의 pack)
--  n = 사출기가 센 타수 · at = 사출기가 마지막으로 나간 때(방의 시간) · gauge = 리퍼의 사신 게이지(2026-10-31 — 그 전: souls 영혼) · heat · heatT = 열기와 마지막으로 맞힌 뒤 흐른 시간 · regen = 아직 차지 않은 회복의 소수
function Kit.init(h)
	h.kit = { on = false, n = 0, at = -1e9, gauge = 0, sums = {}, heat = 0, heatT = 0, regen = 0, phase = 0, phaseT = 0, halo = 0 } -- phase = 무니의 달의 위상(찬 칸 — 아래 Kit.phaseHit)
end

-- ---------- 온오프 사출기 ----------
-- 그 스킬이 이 캐릭터의 (배운) 사출기인가
function Kit.isToggle(h, id: any): boolean
	local def = KIT[h.class].toggle
	return def.id == id and (h.skills[id] or 0) > 0
end

-- 사출기를 켜고 끈다. 바뀐 뒤의 상태를 돌려준다(배우지 않았으면 nil)
function Kit.toggle(h): boolean?
	if Kit.level(h, "toggle") < 1 then
		return nil
	end
	h.kit.on = not h.kit.on
	return h.kit.on
end

-- 사출기가 나가는가(켜 두었고 배웠다)
function Kit.firing(h): boolean
	return h.kit.on and Kit.level(h, "toggle") > 0
end

-- 무니의 모드(2026-11-19 리마스터 — 사용자: "무니를 메이플스토리에 비숍이라는 직업처럼 하나의 온오프 스킬을 이용해서 딜러모드와 힐러(버퍼)모드로 바꿀수 있게" · 공방 design/jobs.js mn_shard):
--  사출기(달빛 전환)를 배웠고 꺼 두었으면 「가호」(힐러) · 켜 두었으면 「검」(딜러 = Kit.firing). 아직 배우지 않았으면 어느 쪽도 아니다(그 전의 동작 그대로).
--  가호일 때: 대검이 맞으면 조각 대신 달빛 방울(가장 다친 아군을 치유 — room.luau kitAfter) · 달빛 치유 = 치유(검이면 달빛 응징) · 수호령 = 치유만(검이면 쏘기만) · 달빛 낙하 = 달빛 세례(파티 치유)
-- 사출기의 모습을 수 하나로(다른 사람의 화면에 알리는 값 — 2026-11-19 검토: 파티원의 화면은 무니의 모드를 몰라 「달빛 세례」(치유)를 늘 레이저로, 「달빛 응징」(공격)을 늘 치유 고리로 그렸다)
--  0 = 사출기를 배우지 않았다 · 1 = 켜 두었다 · 2 = 배웠고 꺼 두었다(무니면 「가호」)
function Kit.mode(h): number
	if not h.kit or Kit.level(h, "toggle") < 1 then
		return 0
	end
	return if h.kit.on then 1 else 2
end

function Kit.grace(h): boolean
	return h.class == "mooni" and not h.kit.on and Kit.level(h, "toggle") > 0
end

-- 지금 모드에서 그 스킬을 쓰면 나가는 이름표(「가호」이고 그 스킬에 얼굴이 있으면 그 얼굴)
function Kit.face(h, id: any)
	local face = FACE_OF[id]
	return if face and Kit.grace(h) then face else id
end

-- 지금 모드에서 쓸 수 있는 이름표인가: 얼굴은 「가호」에서만 · 얼굴이 있는 스킬은 「가호」가 아닐 때만(달빛 전환을 배우기 전 = 「검」)
function Kit.faceOk(h, id: any): boolean
	if FACE_BASE[id] then
		return Kit.grace(h)
	end
	if FACE_OF[id] then
		return not Kit.grace(h)
	end
	return true
end

-- ---------- 늘 걸려 있는 것 ----------
-- 공격력의 배수(2026-10-31 — 리퍼의 영혼 하나마다 +3%는 뺐다: 사신 게이지는 그 자체로 세지지 않는다 · 세지는 것은 사신화)
function Kit.attack(_h): number
	return 1
end

-- 최대 체력의 배수: 액시온의 묵직한 몸
function Kit.maxHp(h): number
	local ex = 1 + Items.exOf(h, "hp") / 100 -- (장비 추가 옵션의 최대 체력 % — 2026-11-07)
	if h.class == "axion" then
		return (1 + KIT.axion.passive.hp / 100 * Kit.scale(h, "passive")) * ex
	end
	return ex
end

-- 달아올랐는가(살라맨더: 열기가 hot 이상)
-- 달아오름(2026-11-07 사용자: "계속 때리고 막타치면 열기 빠지는데 뎀감효과가 깜빡깜빡 거리는거 장난치는것도아니고"): 열기가 기준(50 · 끓는 피 40)에 닿으면 켜지고,
--  강화판이 열기를 써서 내려가도 꺼지지 않는다 — 싸움을 멈춰 열기가 식어서(Kit.step의 식기) 기준 아래로 내려갈 때만 꺼진다(k.hotOn). 달궈진 몸(받는 피해 감소) · 뜨거운 피 · 겹불티가 이것을 본다
function Kit.hot(h): boolean
	if h.class ~= "salamander" or Kit.level(h, "core") <= 0 then
		return false
	end
	local k = h.kit
	if k.heat >= Kit.hotAt(h) then
		k.hotOn = true
	end
	return k.hotOn == true
end

-- 걸음 · 뛰는 힘의 배수: 리븐의 날랜 몸 · 살라맨더의 뜨거운 피(달아오름 동안)
function Kit.move(h): (number, number)
	local ex = Items.exOf(h, "run") / 100 -- (장비 추가 옵션의 이동 속도 % — 2026-11-07 · 더한다)
	if h.class == "riven" then
		local p, s = KIT.riven.passive, Kit.scale(h, "passive")
		return 1 + p.run / 100 * s + ex, 1 + p.jump / 100 * s
	elseif h.class == "salamander" and Kit.hot(h) then
		return 1 + KIT.salamander.passive.run / 100 * Kit.scale(h, "passive") + ex, 1
	elseif h.class == "bow" then -- light feet (bw_light, S845): walk speed +
		return 1 + KIT.bow.passive.run / 100 * Kit.scale(h, "passive") + ex, 1
	end
	return 1 + ex, 1
end

-- 맞지 않을 확률(0~1): 리븐의 날랜 몸
function Kit.dodge(h): number
	if h.class == "riven" then
		return KIT.riven.passive.dodge / 100 * Kit.scale(h, "passive")
	end
	return 0
end

-- 받는 피해의 배수: 무니의 지키는 마음(near = 내 수정 곁인가 — 그러면 두 배로 준다)
function Kit.cut(h, near: boolean?): number
	if h.class == "mooni" then
		local p = KIT.mooni.passive
		return 1 - p.cut / 100 * Kit.scale(h, "passive") * (if near then p.nearMul else 1)
	end
	return 1
end

-- ---------- 힘 모으기(액시온) ----------
-- 단계마다 오르는 초당 피해(레벨 1 ~ 마스터 사이를 고르게 — 공방의 chargeBonus와 같은 셈)
function Kit.chargeBonus(lv: number, max: number): number
	if lv <= 0 then
		return 0
	end
	local b = KIT.axion.core.bonus
	return b[1] + (b[2] - b[1]) * (if max > 1 then (lv - 1) / (max - 1) else 1)
end

-- 힘이 모이는 시간을 줄이는 몫(액시온 「전투 호흡」 — 2026-10-28 리마스터: 공격 속도 대신 모으는 시간 −25%). 서버의 영웅은 걸린 버프에서, 화면의 영웅(kitHero)은 서버가 준 chargeCut
local BUFF = COMBAT.buffs
function Kit.chargeCut(h): number
	if typeof(h.buffs) ~= "table" then
		return math.clamp(h.chargeCut or 0, 0, 0.6)
	end
	local cut = 0
	for id, b in h.buffs do
		local fx = BUFF[id] and BUFF[id].fx
		if fx and fx.chargeCut then
			cut += fx.chargeCut * (b.pow or 1)
		end
	end
	return math.clamp(cut, 0, 0.6)
end

-- 모아 친 한 방의 피해 배수(2026-10-28 사용자 "차징안하고 여러대 때리는거보다 풀차징해서 때리는 한방이 더쎄야해 시간을 생각해서 dps 계산을해서 설계를해야해"):
--  모은 시간만큼(그동안 톡톡 쳤으면 넣었을 피해) x 단계마다 초당 피해 +bonus — 그래서 n단계로 치면 초당 피해가 늘 1 + n x bonus배다.
--  base = 모으지 않고 한 번 다 쓰는 시간 · per = 한 단계가 모이는 시간(전투 호흡을 빼기 전 — 전투 호흡은 빨리 모일 뿐 한 방은 그대로라 그만큼 초당 피해가 오른다)
function Kit.chargeMul(h, level: number, base: number, per: number): number
	local core = KIT[h.class].core
	if level <= 0 or not core.bonus or base <= 0 then
		return 1
	end
	return (1 + level * Kit.chargeBonus(h.skills[core.id] or 0, SKILL[core.id].max)) * (base + level * per) / base
end

-- 1차의 그 기술을 모으지 않고 한 번 다 쓰는 시간(구간들의 시간을 더한 것 — 공격 속도를 곱하기 전)
local function firstTime(skillId: string): number
	local t = 0
	for _, s in COMBAT.skills[skillId].segs do
		t += s.time
	end
	return t
end

-- 그 기술의 한 단계가 모이는 시간(힘 모으기 — 액시온의 core.per = { 기술 = 초 }). 모을 수 없으면 nil
--  (2026-12-10 — 크리에이터 대시보드 오류 보고: 「kit:413: attempt to index number with 'rv_fan' · 'rv_double'」 하루 800번 남짓): 리븐의 core.per는 숫자(터질 때 표식 하나의 세기 — 다른 뜻)라
--  폰의 스킬 단추를 누르고 있을 때 이어 쓸지 묻는 셈(boot repeats → chargeTime)이 그 숫자를 표로 읽다 끊겼다 — 리븐은 폰에서 초승 베기 · 이중 베기를 누르고 있어도 한 번만 나갔다
local function perOf(core, skillId: string): number?
	local per = core.per
	return if type(per) == "table" then per[skillId] else nil
end

-- 그 기술을 held초 동안 모았을 때: 단계 · 피해의 배수 · 더 닿는 거리(도트). 모을 수 없는 기술 · 배우지 않았으면 0 · 1 · 0
--  from = 이 단계에서 모으기 시작한다(넘치는 힘 — 끝까지 모은 강타를 맞힌 직후의 강타는 2단계부터 · 2026-10-28)
function Kit.charge(h, skillId: string, held: number, from: number?): (number, number, number)
	local core = KIT[h.class].core
	local per = perOf(core, skillId)
	local lv = h.skills[core.id] or 0
	if not per or lv < 1 then
		return 0, 1, 0
	end
	local level = math.clamp(math.floor(math.max(held, 0) / (per * (1 - Kit.chargeCut(h))) + 1e-6) + (from or 0), 0, Kit.chargeLevels(h))
	return level, Kit.chargeMul(h, level, firstTime(skillId), per), level * core.reach
end

-- 화면이 센 모은 단계(claim)와 서버가 흐른 시간으로 센 단계(lv)를 맞춘다(2026-11-11 밤 — 사용자: "엑시온 전투호흡 활성화하고 도끼 범위가 오락가락하는데? 위 아래, 범위가 계속 왔다갔다해
--  전투호흡 안쓰면 그냥 원래 사거리 쭉 자연스럽게 이어지는데"): 서버는 두 구간의 알림이 닿은 때의 차이로 단계를 세어, 네트워크가 흔들린 만큼(수십 ms) 화면과 한 단계씩 어긋났다 —
--  전투 호흡이면 한 단계가 0.2 → 0.15초로 짧아 더 자주 어긋났다. 화면은 제 단계로 커진 몸 · 휘두른 자국을 그리고 판정은 서버의 단계로 나가 보이는 범위와 맞는 범위가 매번 달랐다.
--  · 화면이 더 낮게 셌다 → 화면의 단계(그린 대로 맞는다 — 이득이 없다) · 한 단계 더 높게 셌다 → 서버가 잰 시간 + CLAIM_TOL초로 그 단계에 닿을 때만 받는다 · 그 밖 = 서버의 단계
--  held = 서버가 잰 모은 시간(초) · per = 한 단계의 시간(전투 호흡을 뺀 뒤) · from = 넘치는 힘으로 거저 얻은 단계 · levels = 끝 단계
Kit.CLAIM_TOL = 0.12 -- (흔들림의 여유 — 제가 정한 것)
function Kit.chargeClaim(lv: number, claim: any, held: number, per: number, from: number?, levels: number): number
	if typeof(claim) ~= "number" or claim ~= math.floor(claim) then
		return lv
	end
	claim = math.clamp(claim, 0, levels)
	if claim <= lv then
		return claim
	elseif claim == lv + 1 and per > 0 and held + Kit.CLAIM_TOL >= (claim - (from or 0)) * per then
		return claim
	end
	return lv
end

-- 그 기술을 가장 오래 모으는 시간(초 — 모을 수 없으면 0)
function Kit.chargeTime(h, skillId: string): number
	local core = KIT[h.class].core
	local per = perOf(core, skillId)
	if not per or (h.skills[core.id] or 0) < 1 then
		return 0
	end
	return per * (1 - Kit.chargeCut(h)) * Kit.chargeLevels(h)
end

-- 1차의 그 기술을 그 단계로 쳤을 때의 피해의 배수 · 더 닿는 거리(서버가 단계를 따로 정했을 때 — 넘치는 힘)
function Kit.chargeAt(h, level: number, skillId: string): (number, number)
	local core = KIT[h.class].core
	local per = perOf(core, skillId)
	if not per then
		return 1, 0
	end
	return Kit.chargeMul(h, level, firstTime(skillId), per), level * (core.reach or 0)
end

-- ---------- 살라맨더의 연환(2026-11-29 사용자 "연계콤보 좋다" · 2026-11-30 "서로다른스킬로 쌓아서 터지는 콤보형" — 공방 design/combat.js KIT1.salamander.core.chain) ----------
-- 연환에 드는 기술인가(chain.ids — 공격 기술 열)
local CHAIN_ID = {}
for _, id in KIT.salamander.core.chain.ids do
	CHAIN_ID[id] = true
end
-- 연환의 단(0 ~ 5 — 열기 step마다 한 단). 살라맨더가 아니면 0
function Kit.chainSteps(h): number
	if h.class ~= "salamander" or not h.kit or Kit.level(h, "core") < 1 then -- (열기를 배운 사람만 — Kit.gainHeat와 같다)
		return 0
	end
	local core = KIT.salamander.core
	return math.floor(math.min(core.max, h.kit.heat or 0) / core.chain.step)
end
-- 연환의 데미지 배수: 단마다 +chain.dmg x 열기의 세기(스킬 레벨 — 마스터면 단마다 3% · 다섯 단 +15% · 스킬 창의 글과 같은 셈) — 피해의 셈(sim/passives.luau Passives.atk)이 곱한다
function Kit.chainMul(h): number
	return if h.class == "salamander" then 1 + Kit.chainSteps(h) * KIT.salamander.core.chain.dmg * Kit.scale(h, "core") else 1
end
-- 잇기: 그 사람이 from을 쓰다가 to로 넘어갈 수 있는 짝인가(둘 다 연환의 기술이고 서로 다르다 · 열기를 배운 살라맨더) — 타가 모두 나갔는지는 부르는 쪽이 본다(sim/caster.luau Caster.hitsOut)
function Kit.chainPair(h, from: any, to: any): boolean
	return h.class == "salamander" and from ~= to and CHAIN_ID[from] == true and CHAIN_ID[to] == true and Kit.level(h, "core") >= 1
end

-- ---------- 맞혔을 때 · 쓰러뜨렸을 때(방이 부른다) ----------
-- 주먹이 맞았다(살라맨더): 이음이 이어지고(끊기는 때를 다시 센다), 「직전에 센 기술과 다른」 연환 기술이면 열기가 한 단(gain 20 · 끓는 피 +30%) 오른다. 맞힌 뒤에 달아올라 있는지를 돌려준다.
--  cast = 그 판(한 판에 한 번만 센다) · id = 그 기술 · enh = 용권(강화판)의 타인가 — 용권의 타는 채우지 않는다(이음만 잇는다 · 용권은 Kit.empower가 새 이음의 첫 기술로 적는다).
--  id가 없으면(놓인 것 · 따라붙는 것) 이음만 잇는다. 같은 기술을 거듭 맞히면 오르지 않는다(그 전 2026-11-04: 아무 기술이나 한 판에 +34 · 세 판이면 가득)
function Kit.gainHeat(h, cast, id: any, enh: boolean?): boolean
	if h.class ~= "salamander" or Kit.level(h, "core") < 1 then
		return false
	end
	local core, k = KIT.salamander.core, h.kit
	k.heatT = 0 -- 맞혔다: 이음은 이어진다
	if enh or not CHAIN_ID[id] then
		return Kit.hot(h)
	end
	if cast then
		if cast.heated then
			return Kit.hot(h)
		end
		cast.heated = true
	end
	if k.chainLast == id then
		return Kit.hot(h) -- 직전에 센 기술과 같다: 오르지 않는다
	end
	k.chainLast = id
	k.heat = math.min(core.max, k.heat + core.gain) -- (한 단 = 열기 20 · 끓는 피가 빨리 쌓던 것은 뺐다 — 2026-12-01 밤 S574 사용자 "끓는 피는 연환이 더 빨리쌓이는효과는 있어서는안된다")
	return Kit.hot(h)
end

-- ---------- 무니의 달 수정(2026-11-23 — 공방 combat.js KIT1.mooni.crystal) ----------
-- 수정에서 나가는 공격의 세기(내 것의 몇 배): 그 캐릭터의 차수마다(echo = { 1차, 2차, 3차, 4차 } — 수 하나면 늘 그 값). 0이면 나가지 않는다
function Kit.echoShare(h): number
	local c = KIT.mooni and KIT.mooni.crystal
	local e = c and c.echo
	if typeof(e) == "table" then
		return e[math.clamp(h.job or 1, 1, #e)] or 0
	end
	return e or 0
end

-- ---------- 무니의 달의 위상(2026-11-20 — 공방 combat.js KIT1.mooni.core: need · moon · keep) ----------
--  사용자가 고른 「검」의 정체성(넷 가운데 "d"): 대검 기술(사냥기 · 보스기)이 맞을 때마다 달이 한 칸 찬다 → need번째 대검 기술 = 월광 일격(그 판의 모든 타가 Kit.empower의 배수).
--  cast = 그 판(한 판에 한 번만 센다 — 열기와 같은 법) · enh = 그 판이 월광 일격이었는가(맞으면 달이 비고, 맞지 않았으면 그대로 남아 다음 대검 기술이 월광 일격이 된다).
--  돌려주는 것: 찬 칸이 바뀌었는가(화면에 알린다)
function Kit.phaseHit(h, cast, enh: boolean, kind: string?): boolean
	if h.class ~= "mooni" or (kind ~= "mob" and kind ~= "boss") or Kit.grace(h) or Kit.level(h, "core") < 1 then
		return false
	end
	if cast then
		if cast.phased then
			return false
		end
		cast.phased = true
	end
	local k, core = h.kit, KIT.mooni.core
	local before = k.phase or 0
	k.phase = if enh then 0 else math.min(core.need - 1, before + 1)
	k.phaseT = 0
	return k.phase ~= before
end

-- ---------- 무니의 달무리(「가호」의 정체성 — 2026-11-21 사용자 "달무리 컨셉 확정하고 적용하고" · 공방 combat.js KIT1.mooni.halo) ----------
--  「가호」의 공격(fill의 얼굴 — 달빛 구슬 · 별빛 소나기 · 달꽃 개화 · 빛의 심판)이 적을 맞히면 달무리가 한 칸(need칸 · 기술 하나에 한 번) → 가득 차면 달빛 치유 · 달빛 고취 가운데 하나로 터뜨린다
--   (Kit.haloSpend — 달빛 치유 = 만월의 치유: sim/caster.luau g.heal · 달빛 고취 = 만월의 고취: server world.luau World.haloCheer). 「검」에서는 차지도 쓰이지도 않는다 · 가득 찬 것은 풀리지 않는다.
local HALO = KIT.mooni.halo
local HALO_FILL, HALO_OUT = {}, {}
if HALO then
	for _, base in HALO.fill do
		HALO_FILL[FACE_OF[base] or base] = true
	end
	HALO_OUT[FACE_OF[HALO.outHeal] or HALO.outHeal] = HALO.outHeal
	HALO_OUT[FACE_OF[HALO.outCheer] or HALO.outCheer] = HALO.outCheer
end
-- 달무리가 도는가: 「가호」 · 장치를 배웠다 · 터뜨릴 스킬(달빛 치유 · 달빛 고취)을 하나라도 배웠다
function Kit.haloOn(h): boolean
	return HALO ~= nil and h.class == "mooni" and Kit.grace(h) and Kit.level(h, "core") >= 1 and ((h.skills[HALO.outHeal] or 0) > 0 or (h.skills[HALO.outCheer] or 0) > 0)
end
-- 2026-11-23 버블(사용자: "로아 바드 처럼 만들어서 … 공격을하면 게이지를 쌓아서 버블이 생성이 되고 그 버블 하나 있을땐 하나 소모되고 , 3개있을땐 3개 소모되고 … 많이 소모할수록 성능이 좋게"):
--  h.kit.halo = 게이지의 점수(0 ~ need x cell) — 버블 수 = 내림(점수 / cell). 「가호」의 공격이 맞으면 gain만큼(한 판에 한 번) · 터뜨리는 스킬을 쓰면 있는 버블을 모두 쓴다(남은 게이지는 그대로)
-- 「가호」의 공격이 맞았다(id = 그 기술 · cast = 그 판 — 한 판에 한 번). 게이지가 바뀌었으면 true
function Kit.haloHit(h, cast, id: any): boolean
	if not HALO_FILL[id] or not Kit.haloOn(h) then
		return false
	end
	if cast then
		if cast.haloed then
			return false
		end
		cast.haloed = true
	end
	local before = h.kit.halo or 0
	h.kit.halo = math.min(HALO.need * HALO.cell, before + HALO.gain)
	return h.kit.halo ~= before
end
-- 지금의 버블 수(0 ~ need) — 달무리가 돌지 않으면(「검」 · 배우기 전) 0
function Kit.haloCount(h): number
	if not Kit.haloOn(h) then
		return 0
	end
	return math.min(HALO.need, math.floor((h.kit.halo or 0) / HALO.cell))
end
function Kit.haloFull(h): boolean
	return Kit.haloCount(h) >= HALO.need
end
-- 터뜨린다: id가 터뜨릴 스킬(달빛 치유 · 달빛 고취의 얼굴)이고 버블이 하나라도 있으면 있는 버블을 모두 쓰고 그 수를 돌려준다(없으면 0)
function Kit.haloSpend(h, id: any): number
	if not HALO_OUT[id] or (h.skills[HALO_OUT[id]] or 0) < 1 then
		return 0
	end
	local n = Kit.haloCount(h)
	if n > 0 then
		h.kit.halo -= n * HALO.cell
	end
	return n
end

-- ---------- 살라맨더의 강화판(2026-11-04 사용자 "게이지를 가득채우면 불길에 휩싸이면서 사냥기, 보스기 가 강화되고 강화된 스킬들은 퀵슬롯에서 빛나는거야 그리고 그 스킬을 사용하면
--  열기가 모두 소모되면서 원래스킬이아니라 더 강력한 스킬이 나가는거라고") — 수치는 공방 combat.js의 KIT1.salamander.core.enh · 패시브 폭열 · 용광로 심장 · 백열(PASSIVE의 enh · enhAfter) ----------
-- 그 판(첫 구간)을 강화판으로 쓰는가: 열기가 가득(폭주면 늘) 찬 채 쓴 사냥기 · 보스기면 열기를 모두 쓰고(용광로 심장이면 enhAfter에서 다시 · 폭주는 그대로) 그 판의 모든 타에 곱할 배수를 돌려준다
--  (1 + enh.x[차수] x 열기의 세기 + 패시브의 enh — 아니면 nil). want = 화면이 그 판을 강화판으로 그렸는가: false면 강화하지 않고 열기는 그대로 남는다 · nil이면 서버가 혼자 정한다(시퀀스 · 잴 때)
--  id = 그 기술(2026-11-30 연환: 용권은 그 자신이 새 이음의 첫 기술 — 바로 뒤에 같은 기술을 맞혀도 단이 오르지 않는다)
function Kit.empower(h, kind: string?, want: boolean?, id: any): number?
	if h.class == "mooni" then
		-- 월광 일격(달의 위상 — 위 Kit.phaseHit): 달이 다 찬 채(need - 1칸) 쓴 대검 기술. 달은 여기서 비우지 않는다(맞았을 때 비운다). 「가호」의 기술 · 장치를 배우기 전은 아니다
		local core = KIT.mooni.core
		if want == false or (kind ~= "mob" and kind ~= "boss") or Kit.grace(h) or Kit.level(h, "core") < 1 or (h.kit.phase or 0) < core.need - 1 then
			return nil
		end
		local up = 0
		for id, def in PASS do
			if def.who == "mooni" and def.fx.moonUp then
				local fx, s = pass(h, id)
				if fx then
					up += fx.moonUp * s -- 차오르는 달(3차 패시브): 월광 일격 +
				end
			end
		end
		return 1 + core.moon / 100 * Kit.scale(h, "core") * (1 + up)
	end
	if h.class ~= "salamander" or want == false or (kind ~= "mob" and kind ~= "boss") or Kit.level(h, "core") < 1 then
		return nil
	end
	local core, k = KIT.salamander.core, h.kit
	local over = h.buffs ~= nil and h.buffs.sl_overheat ~= nil
	if k.heat < core.max and not over then
		return nil
	end
	local more = 0
	for id, def in PASS do
		if def.who == h.class and def.fx.enh then
			local fx, s = pass(h, id)
			if fx then
				more += (fx.enh or 0) * s
			end
		end
	end
	if not over then
		k.heat, k.heatT = 0, 0 -- 다섯 단을 모두 쓴다(그 전: 용광로 심장이면 열기 14 ~ 20이 남았다)
	end
	local ff = pass(h, "sl_furnace") -- 용광로 심장의 잔열(2026-12-01 밤 S574): 용권을 쓴 뒤 after초 — 데미지 +(Passives.atk가 본다)
	if ff and ff.after then
		k.afterT = ff.after
	end
	k.chainLast = id
	return 1 + core.enh.x[math.clamp(h.job or 1, 1, #core.enh.x)] * Kit.scale(h, "core") + more
end

-- ---------- 한 걸음 ----------
-- 시간이 흐른다: 영혼이 흩어지고, 열기가 식고, 체력이 찬다. 돌려주는 것: 장치의 모습이 바뀌었는가(화면에 알린다) · 되찾은 체력(없으면 0)
function Kit.tick(h, dt: number): (boolean, number)
	local k = h.kit
	local changed, healed = false, 0
	if h.class == "salamander" then
		local core = KIT.salamander.core
		if (k.afterT or 0) > 0 then -- 용광로 심장의 잔열이 줄어든다(2026-12-01 밤 S574 — Kit.empower가 건다 · Passives.atk가 본다)
			k.afterT = math.max(0, k.afterT - dt)
		end
		if h.buffs and h.buffs.sl_overheat then
			-- 폭주: 열기가 가득한 채 고정(2026-11-03 — 그 전에는 화면만 가득으로 그리고 서버는 식혔다. 이제 강화판이 서버의 열기를 본다)
			if k.heat < core.max then
				k.heat, changed = core.max, true
			end
			k.heatT = 0
		elseif k.heat > 0 or k.chainLast ~= nil or k.hotOn then
			-- 연환이 끊긴다(2026-11-30): cool초(3 · 끓는 피면 그 slow만큼 더 — 4.2초) 동안 아무것도 맞히지 못하면 한꺼번에 0단 · 달아오름도 꺼진다(그 전: 6초 뒤부터 초마다 15씩 식었다)
			k.heatT += dt
			local fx, s = pass(h, "sl_heat2")
			if k.heatT > core.cool * (1 + (if fx then fx.slow * s else 0)) then
				changed = k.heat > 0 or k.hotOn == true
				k.heat, k.chainLast, k.hotOn = 0, nil, false
			end
		end
		-- 뜨거운 피: 초마다 최대 체력의 regen%
		local s = Kit.scale(h, "passive")
		if s > 0 and h.alive and h.hp < h.maxHp and (h.healBan or 0) <= 0 then -- (검은 맥박의 핏줄 = 회복 금지 — 2026-11-27)
			k.regen += h.maxHp * KIT.salamander.passive.regen / 100 * s * dt
			if k.regen >= 1 then
				healed = math.min(math.floor(k.regen), h.maxHp - h.hp)
				k.regen -= math.floor(k.regen)
				h.hp += healed
			end
		else
			k.regen = 0
		end
	end
	if h.class == "mooni" and (k.phase or 0) > 0 then
		-- 달의 위상: keep초 동안 대검을 맞히지 못하면 찬 달이 풀린다
		k.phaseT = (k.phaseT or 0) + dt
		if k.phaseT > KIT.mooni.core.keep then
			k.phase, k.phaseT, changed = 0, 0, true
		end
	end
	return changed, healed
end

-- ---------- 화면에 보내는 것 ----------
-- on = 사출기를 켰는가 · gauge = 사신 게이지(정수 — 리퍼) · heat = 열기(정수) · hot = 달아올랐는가
function Kit.view(h)
	local k = h.kit
	return { on = k.on, halo = if h.class == "mooni" then (k.halo or 0) else nil, phase = if h.class == "mooni" then (k.phase or 0) else nil, sumN = if h.class == "reaper" then Kit.sumN(h) else nil, heat = math.floor(k.heat), hot = Kit.hot(h) } -- gaugeMax = 리퍼의 가득(차수마다 — 2026-11-09)
end

return Kit
