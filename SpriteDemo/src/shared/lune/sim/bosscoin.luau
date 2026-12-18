-- 보스 주화 장비(2026-11-05 — 공방 js/lune/design/bosscoin.js · 메이플의 앱솔랩스 · 아케인셰이드 코인처럼). 사용자: "메이플 스우, 데미안처럼 150제 장비를 만들수있는 코어를 드롭할거고 …
--  사냥하면 나오는 보조 코어랑 보스잡아서 나오는 코어랑 합쳐서 코인을 만들고 그걸로 150제 장비를 구할수 있는거야".
--  세트마다: 보스의 핵(core — 용암 거인을 격파한 사람마다 하나: 주간 보스의 보상 pay.goods) + 사냥의 핵(sub — 둘레 사냥터의 몬스터: sim/room.luau lootFor) → 주화(coin — 숯돌이 벼린다)
--   → 그 세트의 이름 붙은 장비(items.generated의 UNIQUES 가운데 set이 그 세트인 것 — cost = 주화 수 · 무기는 직업마다).
--  여기는 셈만 — 주민 곁인지(NPCDO coinshop)는 서버(world.luau의 Item "coinMake" · "coinBuy")가 본다.
local Items = require(script.Parent.items)
local Bag = require(script.Parent.bag)

local D = Items.data
local DATA = D.BOSSCOIN or { sets = {}, words = {} }

local BossCoin = {}
BossCoin.DATA = DATA
BossCoin.WORDS = DATA.words

local BY = {}
for _, s in DATA.sets do
	BY[s.id] = s
end

function BossCoin.set(id: any)
	return if typeof(id) == "string" then BY[id] else nil
end

-- 그 세트의 장비가 속한 세트(2026-11-27 — 흑월 주화는 화심의 장비를 쓴다: gearOf)
function BossCoin.gearSet(set): string
	return if set.gearOf then set.gearOf else set.id
end

-- 그 세트의 창의 말(세트에 적힌 것이 먼저 — 흑월 = 「등롱 사당의 달불」 · 없는 것은 숯돌의 화로의 말)
function BossCoin.words(set): { [string]: string }
	local own = set and set.words
	if not own then
		return DATA.words
	end
	return setmetatable(table.clone(own), { __index = DATA.words }) :: any
end

-- 그 세트의 장비들(UNIQUES의 차례 — 무기는 class의 것만 · class가 없으면 모두)
function BossCoin.gear(set, class: string?)
	local out = {}
	for _, u in D.UNIQUES or {} do
		if u.set == BossCoin.gearSet(set) and (u.who == nil or class == nil or u.who == class) then
			table.insert(out, u)
		end
	end
	return out
end

-- 그 맵(설계의 이름 — 방 번호를 뗀 것)의 몬스터가 떨어뜨리는 사냥의 핵들 { { id, pct } … }
function BossCoin.subsAt(base: any): { any }
	local out = {}
	if typeof(base) ~= "string" then
		return out
	end
	for _, s in DATA.sets do
		if table.find(s.sub.maps, base) then
			table.insert(out, { id = s.sub.id, pct = s.sub.pct })
		end
	end
	return out
end

-- 주화를 n개 벼릴 수 있나 → nil(된다) · 까닭
function BossCoin.canMake(h, set, n: number): string?
	local W = BossCoin.WORDS
	if typeof(n) ~= "number" or n ~= math.floor(n) or n < 1 or n > 999 then
		return "수가 맞지 않는다"
	end
	for _, need in { { set.core, set.coin.core }, { set.sub.id, set.coin.sub } } do
		if Bag.count(h, need[1]) < need[2] * n then
			local g = Items.goods(need[1])
			return (string.gsub(W.short or "{name}", "{name}", if g then g.name else need[1]))
		end
	end
	if Bag.room(h, set.coin.id) < n then
		return W.full
	end
	return nil
end
-- 가진 것으로 벼릴 수 있는 가장 많은 수
function BossCoin.maxMake(h, set): number
	local a = Bag.count(h, set.core) // math.max(1, set.coin.core)
	local b = Bag.count(h, set.sub.id) // math.max(1, set.coin.sub)
	return math.max(0, math.min(a, b, Bag.room(h, set.coin.id)))
end
-- 주화를 n개 벼린다(핵을 덜고 주화를 넣는다) → true · 또는 nil과 까닭
function BossCoin.make(h, setId: any, n: any): (boolean?, string?)
	local set = BossCoin.set(setId)
	if not set then
		return nil, "모르는 세트다"
	end
	n = if typeof(n) == "number" then n else 1
	local why = BossCoin.canMake(h, set, n)
	if why then
		return nil, why
	end
	Bag.take(h, set.core, set.coin.core * n)
	Bag.take(h, set.sub.id, set.coin.sub * n)
	Bag.give(h, set.coin.id, n)
	return true
end

-- 주화로 장비를 바꿀 수 있나 → nil(된다) · 까닭
function BossCoin.canBuy(h, set, u): string?
	local W = BossCoin.words(set)
	if not u or u.set ~= BossCoin.gearSet(set) then
		return "모르는 장비다"
	elseif u.who ~= nil and u.who ~= h.class then
		return "내 직업의 장비가 아니다"
	elseif Bag.count(h, set.coin.id) < u.cost then
		local g = Items.goods(set.coin.id)
		return (string.gsub(W.short or "{name}", "{name}", if g then g.name else set.coin.id))
	elseif Bag.free(h) <= 0 then
		return W.full
	end
	return nil
end
-- 주화를 내고 장비를 받는다 → 받은 장비 · 또는 nil과 까닭. rng = 성능을 굴리는 난수(2026-11-05 사용자 "교환할때 샤냥터 드롭 장비처럼 랜덤값으로" — Items.rollQuality: 낡은 10 · 허름한 20 · 보통 40 · 좋은 22 · 빼어난 8%)
function BossCoin.buy(h, setId: any, uid: any, rng)
	local set = BossCoin.set(setId)
	if not set then
		return nil, "모르는 세트다"
	end
	local u = Items.unique(uid)
	local why = BossCoin.canBuy(h, set, u)
	if why then
		return nil, why
	end
	Bag.take(h, set.coin.id, u.cost)
	local it = Items.makeUnique(uid, if u.roll and rng then Items.rollQuality(rng) else nil)
	Bag.add(h, it)
	return it
end

-- ---------- 계승(2026-12-11 S715 — 사용자 "로스트아크처럼 계승방식을 사용해서 계승할수있게 설계한다" · 공방 design/bosscoin.js의 inherit) ----------
--  보스 주화 장비(화심 · 한빙 · 홍엽 · 흑풍) 둘: 옮길 장비(별이 높은 것)의 별을 받을 장비로 옮기고, 옮길 장비는 사라진다.
--  같은 단계 = 별 그대로 · 높은 단계 = 옮길 장비의 세기(무기 = 공격력 · 방어구 = 올스탯)에 닿는 가장 낮은 별(로스트아크의 상위 계승처럼 별은 줄고 세기는 줄지 않는다).
--  대장장이의 「별 옮기기」(2026-10-15에 뺐다 — Items.transfer · Bag.transfer는 없다)와 다르다: 보스 장비끼리만 · 보스 주화의 곳에서만(서버 world.luau Item "inherit").
local IN = DATA.inherit or { money = {}, words = { why = {} } }
BossCoin.INHERIT = IN
local IW = IN.words or { why = {} }
BossCoin.IWORDS = IW

-- 보스 주화 장비인가(이름표의 set이 주화 세트 — 화심 · 한빙 · 홍엽 · 흑풍. 보스 전리품 장신구 bossacc는 아니다)
function BossCoin.isGear(it): boolean
	local u = it and it.u and Items.unique(it.u)
	return u ~= nil and u.set ~= nil and BY[u.set] ~= nil and not BY[u.set].gearOf -- (내보낸 자료의 gearOf는 없으면 false)
end

-- 계승 값(달돈) = 옮긴 뒤의 별의 값(money.star = { { 그 별까지, 달돈 } … }) x 받을 장비의 단계(money.stage — 170제 = 1)
--  2026-12-13 S737(사용자 "너무 적잖아 어느정도 달돈 소각역할도해야해") — 전에는 단계마다 하나(410,000 ~ 680,000 = 실제 사냥 10분쯤)
function BossCoin.inheritCost(stage: number, star: number): number
	local m = IN.money or {}
	local list, by = m.star or {}, m.stage or {}
	local base = 0
	for _, row in list do
		base = row[2]
		if star <= row[1] then
			break
		end
	end
	return math.floor(base * (by[stage] or by[tostring(stage)] or 1) + 0.5)
end

-- 계승한 뒤 받을 장비의 별: 같은 단계 = 옮길 장비의 별 · 높은 단계 = 세기에 닿는 가장 낮은 별(옮길 장비의 별까지)
function BossCoin.inheritStar(src, dst): number
	if dst.stage == src.stage then
		return src.star
	end
	local key = if src.slot == "weapon" then "atk" else "stat"
	local want = Items.options(src).total[key] or 0
	local probe = table.clone(dst)
	probe.broken = false
	for s = 0, src.star do
		probe.star = s
		if (Items.options(probe).total[key] or 0) >= want then
			return s
		end
	end
	return src.star
end

-- 계승할 수 있나 → { star(뒤의 별), money } · 또는 nil과 까닭. src · dst = 장비(가방의 것 — h가 있으면 가방에 있는지도 본다)
function BossCoin.inheritInfo(h, src, dst): (any, string?)
	local why = IW.why or {}
	if not src or not dst then
		return nil, why.none
	end
	if h then
		local a, wa = Bag.find(h, src.id)
		local b, wb = Bag.find(h, dst.id)
		if not a or not b then
			return nil, why.none
		elseif wa == "equip" or wb == "equip" then
			return nil, why.worn
		elseif wa ~= "gear" or wb ~= "gear" then
			return nil, why.none -- (창고의 것은 꺼내서)
		end
	end
	if src.id ~= nil and src.id == dst.id then
		return nil, why.self
	elseif not BossCoin.isGear(src) or not BossCoin.isGear(dst) then
		return nil, why.boss
	elseif src.slot ~= dst.slot then
		return nil, why.slot
	elseif Items.classOf(src) ~= Items.classOf(dst) then
		return nil, why.cls
	elseif src.broken or dst.broken then
		return nil, why.broken
	elseif src.lock or dst.lock then
		return nil, why.locked
	elseif dst.stage < src.stage then
		return nil, why.down
	elseif (src.star or 0) <= (dst.star or 0) then
		return nil, why.star
	end
	local star = BossCoin.inheritStar(src, dst)
	if star <= (dst.star or 0) then
		return nil, why.strong
	end
	local money = BossCoin.inheritCost(dst.stage, star)
	if h and (h.money or 0) < money then
		return { star = star, money = money, same = dst.stage == src.stage }, why.money
	end
	return { star = star, money = money, same = dst.stage == src.stage }, nil
end

-- 계승한다(달돈을 내고 · 옮길 장비를 없애고 · 받을 장비의 별을 바꾼다) → 받을 장비 · 또는 nil과 까닭
function BossCoin.inherit(h, srcId: any, dstId: any)
	local src, ws, si = Bag.find(h, srcId)
	local dst = Bag.find(h, dstId)
	local info, why = BossCoin.inheritInfo(h, src, dst)
	if not info or why then
		return nil, why or (IW.why or {}).none
	end
	h.money -= info.money
	dst.star = info.star
	dst.fails = 0
	if src.nt then
		dst.nt = true -- 강화권으로 올린 별(교환 불가 — Items.bound)은 옮겨도 교환 불가
	end
	if ws == "gear" and si then
		h.gear[si] = false
	end
	return dst
end

return BossCoin
