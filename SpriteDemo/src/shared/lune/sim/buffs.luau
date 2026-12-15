-- 2~4차의 버프(갱신 · 파티 · 생존 · 극딜 · 공용) — 공방 js/lune/design/combat.js의 BUFFS → data/combat.generated.luau의 buffs.
--  사용자 2026-10-08: "2~4차 사출기, 설치기, 버프 다 옮겨야합니다."
--  버프 = { who(직업 — 공용은 "all") · job · type · max · dur(초) · cd(다시 쓰기) · fx(세기 — 마스터했을 때의 값) }
--   fx: haste 공격 속도 + · dmg 주는 피해 + · cut 받는 피해 − · guard 그동안 피해를 받지 않는다 · ward 쓰러질 피해를 한 번 버틴다 · full 강타를 끝까지 모은 것으로 친다
--       big 몸이 두 배가 되고 기술이 닿는 거리(앞 · 위)가 그만큼 는다(거신) · echo 분신이 내 베기를 after초 뒤에 따라 벤다 — 그 타 피해의 그만큼(그림자 분신)
--       near 걸어 둔 자리에서 이 거리 안에 있을 때만 듣는다 · party 파티원에게도 걸리는 거리(9999 = 같은 맵의 파티원 모두)
--  세기에는 그 스킬의 레벨에 따른 배수(레벨 1에서 40% → 마스터 100%)를 곱한다 — 건 사람의 레벨로 정해져 버프에 같이 적힌다(pow). 파티원에게 걸린 것도 건 사람의 세기다.
--  캐릭터의 표에 얹는 것: h.buffs[스킬] = { t 남은 시간 · dur · pow 세기 · n 건 차례 · x, y 건 자리 · by 남이 걸어 준 것이면 건 사람(Buffs.give) } · h.cds[스킬] = 다시 쓸 수 있는 때(방의 시간). 둘 다 저장하지 않는다(나가면 사라진다).
--  걸리는 순간의 이펙트 · 걸려 있는 동안의 모습은 직업 묶음(shared/lune/kits)이 화면에서 그린다.
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local CLASSES = require(script.Parent.Parent.data["classes.generated"])
local Items = require(script.Parent.items) -- (장비 추가 옵션 — 2026-11-07)

local BUFF = COMBAT.buffs
local FLOOR = CLASSES.skillRule.floor

local Buffs = {}
Buffs.data = BUFF

function Buffs.is(id: any): boolean
	return typeof(id) == "string" and BUFF[id] ~= nil
end

-- 누르면 바로 걸리는 버프인가(쓰는 동작이 있는 것 — 연막탄 — 은 기술의 길로 걸린다)
function Buffs.instant(id: any): boolean
	return typeof(id) == "string" and BUFF[id] ~= nil and BUFF[id].cast ~= "seg"
end

-- 그 캐릭터가 걸 수 있는 버프인가(제 직업의 것이거나 공용이고, 배웠다)
function Buffs.learned(h, id: any): boolean
	local def = if typeof(id) == "string" then BUFF[id] else nil
	return def ~= nil and (def.who == "all" or def.who == h.class) and (h.skills[id] or 0) > 0
end

local function scaleOf(lv: number, max: number): number
	if lv <= 0 then
		return 0
	end
	return FLOOR + (1 - FLOOR) * (if max > 1 then (lv - 1) / (max - 1) else 1)
end

function Buffs.init(h)
	h.buffs, h.cds, h.buffN = {}, {}, 0
end

-- 그 스킬 레벨에서의 다시 쓰기(초): 마스터 = 설계의 cd · 한 레벨 낮을 때마다 + fx.cdStep(용사의 의지 — 2026-12-01 · 공방 combat.js buffCd와 같은 셈). 서버와 화면이 같이 쓴다
function Buffs.cdOf(h, id: any): number
	local def = if typeof(id) == "string" then BUFF[id] else nil
	if not def then
		return 0
	end
	local step = def.fx.cdStep or 0
	if step <= 0 or def.cd <= 0 then
		return def.cd
	end
	local lv = math.max(1, (h and h.skills and h.skills[id]) or 1)
	return def.cd + step * math.max(0, def.max - lv)
end

-- ---------- 상태 이상(2026-12-01 — 용사의 의지 c_will: 사용자 "의지 스킬추가해서 쓸수있도록 상태이상해제") ----------
--  캐릭터에 걸리는 상태 이상의 칸들: { 칸 = 풀린 값 }. 지금은 「회복 금지」(검은 심장의 잔재 「검은 맥박」의 핏줄 — sim/sealgim.luau) 하나다.
--   몬스터가 캐릭터에게 거는 기절 · 묶임 · 둔화 · 화상 · 중독이 생기면 여기에 그 칸을 더한다(거는 쪽은 Buffs.immune을 먼저 본다).
--  풀지 않는 것(벌칙 · 운영의 것): 쓰러진 뒤의 약해짐 weak(부적으로 푼다) · 룬의 저주 curse · 매크로 확인 inCheck · 보상 멈춤 rewardStop · 검정 방 · 날파리의 물약 막힘
Buffs.AILS = { healBan = 0, frost = 0 } -- frost = 얼어붙음(얼어붙은 검은 발톱의 서리 숨 — 걸음이 느려진다 · sim/frostgim.luau · 2026-12-03)
Buffs.AIL_NOTE = { "healBanWhy" } -- 그 상태 이상에 딸린 글(같이 지운다)

-- 상태 이상에 걸려 있는가(화면 · 검사가 본다)
function Buffs.ailing(h): boolean
	for k in Buffs.AILS do
		if (tonumber(h[k]) or 0) > 0 then
			return true
		end
	end
	return false
end

-- 걸려 있는 상태 이상을 모두 푼다. 푼 수를 돌려준다
function Buffs.cleanse(h): number
	local n = 0
	for k, off in Buffs.AILS do
		if (tonumber(h[k]) or 0) > 0 then
			n += 1
		end
		if h[k] ~= nil then
			h[k] = off
		end
	end
	for _, k in Buffs.AIL_NOTE do
		h[k] = nil
	end
	return n
end

-- 지금 상태 이상에 걸리지 않는가(용사의 의지가 걸려 있는 동안 — fx.cleanse인 버프). 상태 이상을 거는 쪽이 먼저 본다
function Buffs.immune(h): boolean
	for id, b in h.buffs or {} do
		if b.t > 0 and BUFF[id] and BUFF[id].fx.cleanse then
			return true
		end
	end
	return false
end

-- 버프마다 따로 정한 조건 · 시간 · 건 뒤의 일(리퍼의 사신화 — sim/kit.luau가 넣는다: { can(h) · dur(h) · cast(h) })
Buffs.hooks = Buffs.hooks or {}

-- 버프 하나를 얹는다(이미 있으면 새로 건 것으로 바뀐다 — 맨 뒤로 간다). pow = 세기 · (x, y) = 건 자리
--  by = 건 사람의 번호(파티원 · 무니의 달빛 고취 · 만월의 치유 …) 또는 "gim"(보스 기믹) — 내가 건 것이면 비운다.
--   길드 보스의 방에서는 by가 있는 버프(남이 건 것)를 걷는다(2026-12-08 사용자: "길드보스는 완전히 본인의 Dps를 증명하는장소 … 자기가쓰는버프만 적용되야해" — Buffs.dropOthers)
function Buffs.give(h, id: string, pow: number, x: number, y: number, by: any?)
	local def = BUFF[id]
	local hook = Buffs.hooks[id]
	local dur = if hook and hook.dur then hook.dur(h) else def.dur
	h.buffN += 1
	h.buffs[id] = { t = dur, dur = dur, pow = pow, n = h.buffN, x = x, y = y, by = if by ~= nil and by ~= h.id then by else nil }
end

-- 남이 걸어 준 버프(by가 있는 것)를 모두 걷는다. 걷은 버프의 이름들을 돌려준다(없으면 빈 목록)
local NONE = table.freeze({})
function Buffs.dropOthers(h): { string }
	local gone = nil
	for id, b in h.buffs or NONE do
		if b.by ~= nil then
			gone = gone or {}
			table.insert(gone, id)
		end
	end
	if not gone then
		return NONE -- (걷을 것이 없다 — 길드 보스의 방이 돌 때마다 부르니 새 표를 만들지 않는다)
	end
	for _, id in gone do
		h.buffs[id] = nil
	end
	return gone
end

-- 건다: 배웠고 다시 쓰기가 끝났으면. now = 서버의 시간. 걸었으면 그 세기를 돌려준다(못 걸었으면 nil)
function Buffs.cast(h, id: string, now: number): number?
	if not Buffs.learned(h, id) or (h.cds[id] or 0) > now then
		return nil
	end
	local hook = Buffs.hooks[id]
	if hook and hook.can and not hook.can(h) then
		return nil -- (사신화: 사신 게이지가 가득하지 않다)
	end
	local def = BUFF[id]
	if def.cd > 0 then
		h.cds[id] = now + Buffs.cdOf(h, id) -- (레벨에 따라 줄어드는 다시 쓰기 — 용사의 의지 · 그 밖의 버프는 설계의 cd 그대로)
	end
	local pow = scaleOf(h.skills[id], def.max)
	Buffs.give(h, id, pow, h.x, h.y)
	if def.fx.cleanse then
		Buffs.cleanse(h) -- 용사의 의지: 걸려 있는 상태 이상을 모두 푼다(걸려 있는 동안은 Buffs.immune)
	end
	if hook and hook.cast then
		hook.cast(h)
	end
	return pow
end

function Buffs.has(h, id: string): boolean
	local b = h.buffs[id]
	return b ~= nil and b.t > 0
end

-- 시간이 흐른다. 끝난 버프의 이름들을 돌려준다(없으면 빈 목록)
function Buffs.tick(h, dt: number)
	local ended = {}
	for id, b in h.buffs do
		b.t -= dt
		if b.t <= 0 then
			table.insert(ended, id)
		end
	end
	for _, id in ended do
		h.buffs[id] = nil
	end
	return ended
end

-- 그 버프가 지금 듣는가(걸어 둔 자리 곁에서만 듣는 것은 거리를 본다)
local function works(h, b, fx): boolean
	return not fx.near or (math.abs(h.x - b.x) <= fx.near and math.abs(h.y - b.y) <= 60)
end

-- 주는 피해의 배수
function Buffs.dmg(h): number
	local mul = 1
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.dmg and works(h, b, fx) then
			mul *= 1 + fx.dmg * b.pow
		end
	end
	return Buffs.dmgBase(h) * mul
end

-- 데미지 %의 칸(배수 — 1 = 0%): 장비 추가 옵션의 데미지 %(2026-11-07 · 화면의 「데미지」 줄에도 든다) + 폭주의 추가 데미지(2026-12-01 밤 S574 — 장비의 데미지 %와 더해진다).
--  보스를 칠 때는 무기의 보스 데미지 %도 이 칸에 더한다(2026-12-16 S787 메이플식 — sim/room.luau Room:bossMul)
function Buffs.dmgBase(h): number
	local base = 1 + Items.exOf(h, "dmg") / 100
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.more and works(h, b, fx) then
			base += fx.more * b.pow
		end
	end
	return base
end

-- 버프의 보스 피해(폭주의 「보스 피해」 — 2026-12-01 밤 S574): 더하는 몫(0.2 = +20%). 보스 · 보스처럼 맞는 것(연무장의 인형 · 수호목)에게만 —
--  sim/room.luau Room:bossMul이 무기의 보스 데미지 · 겨울 이벤트의 보스 피해와 함께 데미지 %의 칸에 더한다(2026-12-16 S787 「보스피해는 다 동일개념」 ·
--  전에는 Buffs.boss가 배수를 돌려주어 Passives.vs가 따로 곱했다 · 버프가 여럿이면 곱했다 → 이제 더한다)
function Buffs.bossAdd(h): number
	local add = 0
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.boss and works(h, b, fx) then
			add += fx.boss * b.pow
		end
	end
	return add
end

-- 공격 속도의 배수(동작과 타격이 그만큼 빨라진다)
--  2026-11-23 사용자: "공격속도 버프는 계속 중첩되서 막 엄청빠른속도가 되는게 아니라 파티에서 가장 높은 공속버프만 적용되면되는거야" —
--   걸려 있는 공격 속도 버프(제 것 · 파티원이 걸어 준 것 모두) 가운데 **가장 높은 하나만** 적용된다(그 전: 모두 더했다 — 리븐의 가벼운 손 25% + 무니의 달의 숨결 25% = 1.5배).
--   변신(리퍼의 사신화 — 버프의 갈래 form)의 공격 속도는 버프가 아니라 그 변신의 몫이라 그 위에 더한다(제가 정한 것 — 사신화의 「더 빠르다」가 한기 서림에 묻히지 않게)
function Buffs.haste(h): number
	-- (2026-11-24: the reaper form's haste is no exception -- the user: "사신화도 안겹치지?" -- every haste source competes, the highest one counts)
	local best = 0
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.haste then
			local v = fx.haste * b.pow
			if v > best then
				best = v
			end
		end
	end
	return 1 + best
end

-- 받는 피해의 배수
function Buffs.cut(h): number
	local mul = 1
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.cut and works(h, b, fx) then
			mul *= 1 - fx.cut * b.pow
		end
	end
	return mul
end

-- 크리티컬 확률 +(%p — 무니 「가호」의 달빛 고취 · 2026-11-20)
function Buffs.crit(h): number
	local add = 0
	for id, b in h.buffs or {} do
		local fx = BUFF[id].fx
		if fx.crit and works(h, b, fx) then
			add += fx.crit * b.pow
		end
	end
	return add
end

-- 지속 회복(무니 「가호」의 만월의 기도 · 달의 요람 — 2026-11-20): dt초 동안 찬 체력을 돌려준다(초마다 최대 체력의 fx.regen x 세기 — 나머지는 버프에 쌓아 둔다)
function Buffs.regen(h, dt: number): number
	local healed = 0
	if not h.alive or (h.healBan or 0) > 0 then -- (검은 맥박의 핏줄 = 회복 금지 — Hero.canHeal · 2026-11-27: 쌓아 두지도 않는다)
		return 0
	end
	for id, b in h.buffs or {} do
		local fx = BUFF[id].fx
		if fx.regen and works(h, b, fx) and h.hp < h.maxHp then
			b.acc = (b.acc or 0) + h.maxHp * fx.regen * b.pow * dt
			if b.acc >= 1 then
				local n = math.min(math.floor(b.acc), h.maxHp - h.hp)
				b.acc -= math.floor(b.acc)
				h.hp += n
				healed += n
			end
		end
	end
	return healed
end

-- 피해를 받지 않는 중인가(생존기)
function Buffs.guard(h): boolean
	for id in h.buffs do
		if BUFF[id].fx.guard then
			return true
		end
	end
	return false
end

-- 맞불(sl_cross — 2026-12-03 사용자 "피해 실제로 넣어야"): 생존기 동안 맞으면 그 적에게 되받아치는 세기(초당 피해의 배수 · 스킬 레벨의 세기를 곱한 것 — 없으면 0)
function Buffs.counter(h): number
	local best = 0
	for id, b in h.buffs do
		local c = BUFF[id].fx.counter
		if c then
			best = math.max(best, c * (b.pow or 1))
		end
	end
	return best
end
-- 달의 축복(mn_bless — 2026-12-03): 상태 이상의 시간을 줄이는 몫(0 ~ 0.9)
function Buffs.resist(h): number
	local best = 0
	for id, b in h.buffs do
		local r = BUFF[id].fx.resist
		if r then
			best = math.max(best, r * (b.pow or 1))
		end
	end
	return math.min(0.9, best)
end
-- 수정 방벽(mn_wall — 2026-12-03): 이 사람에게 걸린 방벽이 줄이는 몫 · 시전한 사람이 받는 보호막의 한도(최대 체력의 몫 — 없으면 0, 0)
function Buffs.wall(h): (number, number)
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.shield and fx.cut and works(h, b, fx) then -- (원 안에 있을 때만 — 위 Buffs.cut과 같이)
			return fx.cut * (b.pow or 1), fx.shield
		end
	end
	return 0, 0
end

-- 쓰러질 피해를 버틴다: 그런 버프가 있으면 그것을 쓰고 true
function Buffs.ward(h): boolean
	for id in h.buffs do
		if BUFF[id].fx.ward then
			h.buffs[id] = nil
			return true
		end
	end
	return false
end

-- 적이 나를 놓치는가(연막 안에 있다)
function Buffs.stealth(h): boolean
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.stealth and works(h, b, fx) then
			return true
		end
	end
	return false
end

-- 강타를 모으지 않아도 끝까지 모은 것으로 치는가(만월)
function Buffs.full(h): boolean
	for id in h.buffs do
		if BUFF[id].fx.full then
			return true
		end
	end
	return false
end

-- 기술이 닿는 거리의 배수(거신: 앞 · 위로 그만큼 더 닿는다)
function Buffs.big(h): number
	local mul = 1
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.big then
			mul = math.max(mul, 1 + fx.big * b.pow)
		end
	end
	return mul
end

-- 분신의 따라 베기(그림자 분신): 그 타 피해의 몫 · 몇 초 뒤에 · 그 몫 가운데 둘째 분신의 것. 없으면 0. 쌍영(2~4차의 패시브)을 배웠으면 둘째 분신의 몫이 더해진다
function Buffs.echo(h): (number, number, number)
	for id, b in h.buffs do
		local fx = BUFF[id].fx
		if fx.echo then
			local share, second = fx.echo * b.pow, 0
			local twin = COMBAT.passive.rv_clone2
			local lv = h.skills.rv_clone2 or 0
			if twin and lv > 0 and h.class == twin.who then
				second = share * twin.fx.clones * scaleOf(lv, twin.max)
			end
			return share + second, fx.after or 0.25, second
		end
	end
	return 0, 0, 0
end

-- 세기(scaleOf의 값)에서 그 스킬의 레벨을 되짚는다 — 남이 걸어 준 버프의 설명을 건 사람의 레벨로 적으려고(2026-12-11 S722). scaleOf로 만든 세기가 아니면 nil
function Buffs.levelOfPow(id: string, pow: any): number?
	local def = BUFF[id]
	if not def or typeof(pow) ~= "number" or pow <= 0 or typeof(def.max) ~= "number" or def.max < 1 then
		return nil
	end
	local lv = if def.max > 1 then math.floor((pow - FLOOR) / (1 - FLOOR) * (def.max - 1) + 1 + 0.5) else 1
	lv = math.clamp(lv, 1, def.max)
	return if math.abs(scaleOf(lv, def.max) - pow) < 1e-6 then lv else nil
end

-- 화면에 보내는 것: list = 걸린 버프들(건 차례로) { id, t, dur } · cds = 다시 쓰기까지 남은 시간 { [스킬] = 초 }
--  other = 남이 걸어 준 것 · lv = 그 사람의 스킬 레벨(세기에서 — 모르면 nil): 버프 칸의 설명이 내 레벨이 아니라 건 사람의 레벨로 적는다(2026-12-11 S722 — 전에는 늘 내 레벨의 수치였다)
function Buffs.view(h, now: number)
	local list, cds = {}, {}
	for id, b in h.buffs do
		local other = b.by ~= nil
		table.insert(list, { id = id, t = b.t, dur = b.dur, n = b.n, x = b.x, y = b.y, pow = b.pow, other = if other then true else nil, lv = if other then Buffs.levelOfPow(id, b.pow) else nil }) -- pow = 세기(보스 기믹의 버프는 겹친 수 — 화면의 버프 칸이 적는다)
	end
	table.sort(list, function(a, b)
		return a.n < b.n
	end)
	for id, at in h.cds do
		if at > now then
			cds[id] = at - now
		end
	end
	return { list = list, cds = cds }
end

return Buffs
