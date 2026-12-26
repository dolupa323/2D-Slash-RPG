-- 아이템의 상세 — 가방 · 장비 창에서 고른 아이템을 창 옆의 작은 판에 적는 것(그리지는 않는다: client/lune/ui/itemDetail.luau가 그린다).
--  사용자 2026-10-08: "장비 탭에서 각각의 장비를 선택하면 그 해당장비가 장비창 옆에 작은모달이 떠서 아이템 스펙이 나와야합니다. 인벤토리에서 선택도 마찬가지입니다. 기타아이템, 소비아이템 모두 마찬가지입니다."
--  글과 차례는 공방 js/lune/design/items.js의 gearInfo · goodsInfo와 같다(낱말은 data/items.generated.luau의 WORDS) — tools/test/tests/15_lune_items.luau가 공방의 본보기(checks.info)와 맞춰 본다.
--  돌려주는 것 { name, tone(이름의 색), sub(이름 아래의 갈래), rows = { { 이름, 값, 색 } … }, notes = { { 글, 색 } … }, stars · starMax(장비 — 이름 위에 그리는 별) }
--  2026-10-15 스펙을 다시 짜며: 이름에 「+n」을 붙이지 않는다(별은 이름 위에 별 그림으로 — 1성에 별 하나) · 「강화 +n / 상한」 · 「전투력 +n」 줄 대신 옵션 줄
--   (무기 「공격력 +73 (65 +8)」 · 방어구 「올스탯」 · 「방어력」 — 괄호 안 = 기본 + 별이 붙인 몫) · 「장착하면 전투력 ±n」은 내 스펙(me.spec — 서버의 Hero.specView)으로 셈한다
--   색 = "text" · "dim" · "accent" · "red" · "gold" · "tier0"~"tier4"(성능 단: 낡은 … 빼어난)
local Items = require(script.Parent.Parent.sim.items)
local Gem = require(script.Parent.Parent.sim.gem) -- 룬(2026-12-16 S792 — I.gem)
local N = require(script.Parent.Parent.config.numbers)
local CLASSES = require(script.Parent.Parent.data["classes.generated"])
local Format = require(script.Parent.format)

local D = Items.data
local W = D.WORDS
local SPEC = N.data.SPEC
local STATS = N.data.STATS

local I = {}
-- 옵션의 차례(상세 판 · 강화 창): 올스탯 · 공격력 · 방어력(공방 items.js의 OPT_ORDER — 2026-10-28 방어구 · 장신구에도 공격력이 붙어서)
I.ORDER = { "stat", "atk", "def" }

-- 스펙이 오지 않았을 때(본보기 · 시험)의 스펙: 그 레벨의 점수를 다 주스탯에 · 그 장비들만 · 패시브 없이(공방 items.js의 specOf와 같은 셈)
function I.specOf(level: number, list)
	local all, atk = 0, 0
	for _, it in list do
		local o = Items.options(it).total
		all += o.stat or 0
		atk += o.atk or 0
	end
	return { main = STATS.base + STATS.perLevel * (level - 1) + all, sub = STATS.base + all, atk = atk, k = 1 + SPEC.crit.chance / 100 * (SPEC.crit.mul - 1) }
end

-- 그 레벨의 본보기 캐릭터의 스펙(같은 레벨 보통 무기 + 방어구 넷 · 찍은 점수는 다 주스탯 · 패시브 없이 — 공방 items.js의 refSpec) — 내 스펙을 모를 때 쓴다
function I.refSpec(level: number)
	local all = 4 * N.armorStat(level)
	return { main = STATS.base + STATS.perLevel * (level - 1) + all, sub = STATS.base + all, atk = N.weaponAtk(level) + 4 * math.max(1, math.floor(N.armorAtk(level) + 0.5)), k = 1 + SPEC.crit.chance / 100 * (SPEC.crit.mul - 1) } -- (방어구 넷의 공격력도 — 2026-10-28)
end

-- 지금 장착한 것(worn — 없으면 nil)을 it로 바꾸면 달라지는 전투력. sp = 내 스펙 { main, sub, atk, k } · cls = 내 직업(추가 옵션의 힘 · 민첩 · 지능 · 운이 주스탯 · 부스탯인가 — 없으면 올스탯만)
--  추가 옵션(2026-11-07): 올스탯 · 공격력 · 그 직업의 주 · 부스탯 · 데미지 % · 최종 데미지 %를 넣는다
--  2026-12-10 S708(사용자 "적용되지 않는 스펙도있고"): 서버의 전투력(sim/hero.luau Hero.power)과 같은 셈으로 —
--   · 크리티컬 확률 · 크리티컬 데미지도 넣는다(sp.cc · sp.cm — 그 전: 넣지 않아 그 줄만 바뀌는 장비는 「장착해도 전투력은 같다」였는데 실제로는 올랐다)
--   · 데미지 % · 최종 데미지 %는 이미 가진 것에 더한다(sp.dmg · sp.fin — 그 전: 곱해서 이미 데미지 +20%면 +4% 한 줄을 약 20% 많게 적었다)
--   · equip(내가 낀 것 { [부위] = 장비 } — 있으면)으로 세트 효과가 바뀌는 몫도 넣는다(그 전: 세트의 넷째를 껴도 세트의 올스탯 · 공격력은 빠졌다)
--  sp에 낱낱(pct …)이 없으면(본보기 · 옛 서버) 예전처럼 k를 곱한다 — 추가 옵션이 없으면 두 셈은 같다
function I.wearDiff(it, worn, sp, cls: string?, equip: any?): number
	if Items.isGem(it) then
		return 0 -- (룬은 장비 칸에 끼지 않는다 — S792)
	end
	local a = Items.options(it).total
	local b = if worn then Items.options(worn).total else {}
	local ea = Items.exSum({ it })
	local eb = if worn then Items.exSum({ worn }) else {}
	local function dx(k: string): number
		return (ea[k] or 0) - (eb[k] or 0)
	end
	local ds, da = (a.stat or 0) - (b.stat or 0) + dx("all"), (a.atk or 0) - (b.atk or 0) + dx("atk")
	if typeof(equip) == "table" and it.slot then
		local before, after = {}, {}
		for slot, e in equip do
			table.insert(before, e)
			if slot ~= it.slot then
				table.insert(after, e)
			end
		end
		table.insert(after, it)
		local sa, sb = Items.setBonus(after), Items.setBonus(before)
		ds += sa.stat - sb.stat
		da += sa.atk - sb.atk
	end
	local pair = cls and STATS.classes and STATS.classes[cls]
	local dm, dsub = ds + (if pair then dx(pair[1]) else 0), ds + (if pair then dx(pair[2]) else 0)
	local was = N.statAtk(sp.main, sp.sub, sp.atk)
	local now = N.statAtk(sp.main + dm, sp.sub + dsub, sp.atk + da)
	local raw
	if sp.pct and sp.fin and sp.dmg and sp.cc and sp.cm then
		local function k(fin, dmg, cc, cm, boss)
			return (1 + sp.pct) * (1 + fin) * (1 + (dmg + boss) / 100) * (1 + math.clamp(cc, 0, 100) / 100 * (cm - 1)) -- (보스 데미지 %는 데미지 %와 한 칸에 더한다 — 2026-12-16 S787 메이플식 · 서버 Hero.power와 같다)
		end
		local boss0 = sp.boss or 0 -- (무기의 보스 공격 시 데미지 % — 2026-12-16 S784 · 옛 서버의 표에는 없다)
		raw = now * k(sp.fin + dx("final") / 100, sp.dmg + dx("dmg"), sp.cc + dx("crit"), sp.cm + dx("critDmg") / 100, boss0 + dx("boss")) - was * k(sp.fin, sp.dmg, sp.cc, sp.cm, boss0)
	else
		local mul = (1 + (dx("dmg") + dx("boss")) / 100) * (1 + dx("final") / 100)
		raw = (now * mul - was) * sp.k
	end
	return math.sign(raw) * math.floor(math.abs(raw) + 0.5)
end

-- 추가 옵션 한 줄의 값(2026-11-07): 「+12」 · % 옵션은 「+3%」
local EXOPT = {}
for _, p in (Items.EXTRA.pool or {}) do
	EXOPT[p.id] = p
end
function I.exText(k: string, v: number): string
	local p = EXOPT[k]
	return if p and p.pct then ("+%d%%"):format(v) else "+" .. Format.short(v)
end
-- 추가 옵션들을 줄로(큐브 창의 BEFORE · AFTER — 2026-11-10): { { 이름, 값 } … }
function I.exRows(ex: any): { { string } }
	local out = {}
	for _, e in (if typeof(ex) == "table" then ex else {}) do
		local p = EXOPT[e.k]
		if p then
			table.insert(out, { p.name, I.exText(e.k, e.v) })
		end
	end
	return out
end
-- 옵션 줄(올스탯 · 공격력 · 방어력)과 같은 추가 옵션의 종류
local EXSAME = { stat = "all", atk = "atk", def = "def" }

-- 옵션 한 줄의 값: 「+68」 · 별이 붙었으면 「+68 (65 +3)」
function I.optText(base: number, total: number): string
	if total > base then
		return ("+%s (%s +%s)"):format(Format.short(total), Format.short(base), Format.short(total - base))
	end
	return "+" .. Format.short(total)
end

-- 장비의 상세. me = { level, class, spec(내 스펙 — 없으면 그 레벨 · 장착한 것으로 셈한다) } · worn = 같은 부위에 장착한 것(없으면 nil) · isWorn = 이 장비가 바로 장착한 그것인가(장비 창에서 골랐다)
function I.gear(it, me, worn: any, isWorn: boolean?)
	if Gem.is(it) then
		return I.gem(it, me, isWorn) -- (룬 — 가방 · 창고 · 경매장의 상세가 이리로 온다 · 2026-12-16 S792)
	end
	local slot, q, need = Items.slot(it.slot), D.QUALITY[it.q], Items.needLevel(it)
	local tier = "tier" .. (it.q - 1)
	local o = Items.options(it)
	local rows = { { W.need, "Lv." .. need, if me.level >= need then "text" else "red" } }
	local cls = Items.classOf(it) -- 무기 · 보스 주화의 방어구(2026-11-05 — 그 직업만)
	if cls and CLASSES.classes[cls] then
		table.insert(rows, { W.job, CLASSES.classes[cls].name, if cls == me.class then "text" else "red" })
	end
	table.insert(rows, { W.quality, if q.bonus == 0 then q.name else ("%s %s%d%%"):format(q.name, if q.bonus > 0 then "+" else "", q.bonus), tier })
	-- 추가 옵션(2026-11-07 — 사용자 "장비 능력치 옆에 연두색으로 + 몇 이라고 뜨고 거기에는 특별한 옵션들이뜬다"): 같은 종류의 옵션 줄 끝에 연두 「+n」(4째 칸) ·
	--  그 장비에 없는 줄(무기의 방어력 · 올스탯 …)과 그 밖의 것(힘 · 크리티컬 확률 …)은 아래에 줄마다 연두로(추가 옵션의 차례대로). 부서진 장비(흔적)는 쳐 주지 않아 보이지 않는다
	local ex = {}
	if not it.broken and typeof(it.ex) == "table" then
		for _, e in it.ex do
			ex[e.k] = (ex[e.k] or 0) + e.v
		end
	end
	local shownEx = {}
	for _, k in I.ORDER do
		if o.base[k] ~= nil then
			local ek = EXSAME[k]
			local add = ex[ek]
			if add then
				shownEx[ek] = true
			end
			table.insert(rows, { W[k], I.optText(o.base[k], o.total[k]), if k == "def" then "text" else "gold", if add then I.exText(ek, add) else nil })
		end
	end
	if not it.broken and typeof(it.ex) == "table" then
		for _, e in it.ex do
			if not shownEx[e.k] and EXOPT[e.k] then
				table.insert(rows, { EXOPT[e.k].name, I.exText(e.k, e.v), "extra" })
			end
		end
	end
	local notes = {}
	if it.broken then
		table.insert(notes, { W.brokenNote, "red" })
	elseif isWorn then
		table.insert(notes, { W.worn, "accent" })
	elseif cls ~= nil and cls ~= me.class then
		table.insert(notes, { W.otherJob, "red" })
	elseif me.level < need then
		table.insert(notes, { Format.fill(W.needLv, { n = need }), "red" })
	else
		local d = I.wearDiff(it, worn, me.spec or I.refSpec(me.level), me.class, if me.spec then me.equip else nil) -- (me.equip = 세트 효과가 바뀌는 몫 — 2026-12-10 S708)
		if d > 0 then
			table.insert(notes, { Format.fill(W.wearUp, { n = Format.short(d) }), "accent" })
		elseif d < 0 then
			table.insert(notes, { Format.fill(W.wearDown, { n = Format.short(-d) }), "red" })
		else
			table.insert(notes, { W.wearSame, "dim" })
		end
	end
	-- 교환 불가(보스 주화 장비 · 강화권으로 별을 올린 장비 — 2026-11-25): 그 줄이 「상점에 팔면 …」 줄의 자리에 든다(알림 글이 늘지 않게 — 상세 판의 높이)
	local bound = Items.bound(it)
	if bound and isWorn then
		table.insert(notes, { W.bound, "gold" })
	end
	if not isWorn then
		table.insert(notes, { Format.fill(W.dust, { n = Format.short(Items.dismantle(it)) }), "dim" })
		if bound then
			table.insert(notes, { W.bound, "gold" })
		else
			table.insert(notes, { Format.fill(W.sell, { n = Format.short(Items.sellPrice(it)) }), "dim" })
		end
	end
	local name = Items.name(it)
	if it.broken then
		name = name .. " " .. W.broken
	end
	local u = Items.unique(it.u)
	if u then
		table.insert(notes, 1, { u.text, "text" }) -- 이름 붙은 장비(보스 — 2026-10-27)의 글을 맨 위에
		-- 세트 효과(2026-11-05 — Items.setBonus): 「화심 세트 3/5」 · 단계마다 「2세트 — 올스탯 +20」(지금 받는 단계는 민트 · 아직은 흐림). 낀 수 = me.equip(장착한 것 — 없으면 0)
		--  2026-12-26 S865: 드는 세트마다(보스 훈장은 둘) · 장신구 세트는 머리 아래에 그 세트의 장비 이름들
		local worn = {}
		for _, e in (me.equip or {}) do
			table.insert(worn, e)
		end
		local counts = Items.setCounts(worn)
		local at = 1
		local function put(text: string, tone: string)
			at += 1
			table.insert(notes, at, { text, tone })
		end
		local function what(st): string
			local parts = {}
			for _, k in I.ORDER do
				if (st[k] or 0) > 0 then
					table.insert(parts, ("%s +%d"):format(W[k], st[k]))
				end
			end
			return table.concat(parts, " · ")
		end
		local sets = Items.setsOf(it.u)
		for _, setId in sets do
			local set = Items.gearSet(setId)
			local top = set.steps[#set.steps].n
			local have = math.min(top, counts[set.id] or 0)
			put(Format.fill(W.setHead, { name = set.name, n = have, max = top }), "gold")
			if set.show then
				put(table.concat(set.show, " · "), "dim")
			end
			if #sets == 1 then
				for _, st in set.steps do
					put(Format.fill(W.setStep, { n = st.n, what = what(st) }), if have >= st.n then "accent" else "dim")
				end
			else -- 두 세트에 드는 것(보스 훈장): 단계마다 적으면 폰에서 판이 줄어 글씨가 뭉갠다 → 「지금」 · 「n개 모두」 두 줄로
				local now, full = { stat = 0, atk = 0, def = 0 }, { stat = 0, atk = 0, def = 0 }
				for _, st in set.steps do
					for _, k in I.ORDER do
						full[k] = (full[k] or 0) + (st[k] or 0)
						if have >= st.n then
							now[k] = (now[k] or 0) + (st[k] or 0)
						end
					end
				end
				if have < top and what(now) ~= "" then
					put(Format.fill(W.setNow, { what = what(now) }), "accent")
				end
				put(Format.fill(W.setFull, { n = top, what = what(full) }), if have >= top then "accent" else "dim")
			end
		end
	end
	return {
		name = name,
		tone = if it.broken then "red" else tier,
		sub = if it.slot == "weapon" then slot.kind else slot.kind .. " · " .. slot.name,
		rows = rows,
		notes = notes,
		stars = it.star,
		starMax = D.ENHANCE.max,
	}
end

-- 룬의 상세(2026-12-16 S792 — sim/gem.luau): 이름 「Lv.3 룬」 · 효과 「무영섬 피해 +9%」 · 직업 · 보스 피해 몫(그 직업 · 차수의 점유율 — 전투력의 셈) · 합성 · 옵션 변경의 말.
--  isWorn = 장비 창의 룬 칸에 낀 것 · off = 같은 스킬의 더 높은 룬이 있어 적용 안 됨
function I.gem(it, me, isWorn: boolean?, off: boolean?)
	local GW = Gem.W
	local mine = it.who == me.class
	local tone = if off then "dim" else "accent"
	local rows = { -- (스킬 · 피해를 두 줄로 — 「암살 연계 피해 +21%」 한 줄은 스페인어 · 태국어에서 값의 칸을 넘었다 · S792 그림 확인)
		{ GW.skillRow, Gem.skillName(it.g), tone },
		{ GW.dmgRow, ("+%d%%"):format(Gem.pct(it.lv)), tone },
		{ W.job, Gem.className(it.who), if mine then "text" else "red" },
	}
	-- (「보스 피해 몫 N%」 줄은 뺐다 — 2026-12-22 S836 사용자: "사람들이 무슨 추가데미지 더 들어가는것처럼 착각해버려 이거 아예 빼버려". 점유율은 전투력의 셈(Gem.powerK)에만 쓴다)
	local notes = {}
	if not mine then
		table.insert(notes, { GW.notMine, "red" })
	elseif off then
		table.insert(notes, { GW.off, "red" })
		table.insert(notes, { GW.same, "dim" })
	end
	if not isWorn then
		if it.lv < Gem.MAX then
			table.insert(notes, { Format.fill(GW.fuseTip, { n = Gem.D.fuse, lv = it.lv + 1 }), "dim" })
		end
		table.insert(notes, { Format.fill(GW.rerollTip, { money = Format.short(Gem.rerollCost(it.lv)) }), "dim" })
	end
	return {
		name = Gem.name(it),
		tone = "tier" .. math.clamp(math.floor((it.lv - 1) / 2) + 1, 1, 4),
		sub = GW.name,
		rows = rows,
		notes = notes,
		stars = 0,
		starMax = 0,
	}
end

-- 소비 · 기타 아이템의 상세. id = 이름표 · n = 가방에 든 수(모든 칸의 합)
function I.goods(id: string, me, n: number)
	local g = Items.goods(id)
	local rows = { { W.have, Format.fill(W.count, { n = n }), "text" } }
	if g.kind == "potion" then
		table.insert(rows, { W.effect, Format.fill(W.heal, { n = g.heal }), "accent" })
		table.insert(rows, { W.useLv, "Lv." .. g.lv, if me.level >= g.lv then "text" else "red" })
		table.insert(rows, { W.wait, Format.fill(W.sec, { n = N.data.BODY.cooldown.field }), "text" })
	end
	table.insert(rows, { W.stack, Format.fill(W.upTo, { n = g.stack }), "dim" })
	local notes = { { g.text, "text" } }
	if g.kind == "potion" and me.level < g.lv then
		table.insert(notes, { Format.fill(W.useNeed, { n = g.lv }), "red" })
	end
	if g.from then
		table.insert(notes, { Format.fill(W.from, { mob = g.from }), "dim" })
	end
	if g.quest then
		table.insert(notes, { Format.fill(W.quest, { quest = g.quest, n = g.need }), "dim" })
	end
	if g.bound then
		table.insert(notes, { W.bound, "gold" }) -- 교환 불가(강화권 · 보스 주화 · 윤슬 조각 — 2026-11-25): 「상점에 팔면 …」 줄의 자리에(알림 글은 셋까지)
	elseif g.sell > 0 then
		table.insert(notes, { Format.fill(W.sellEach, { n = Format.short(g.sell) }), "dim" })
	end
	return {
		name = g.name,
		tone = "text",
		sub = if g.kind == "quest" then W.tab[g.tab] .. " · " .. W.questItem else W.tab[g.tab],
		rows = rows,
		notes = notes,
	}
end

return I
