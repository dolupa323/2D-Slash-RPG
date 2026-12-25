-- 「달의 계승자」 — 숨김 직업 궁수(활 — 가제 · 2026-12-23 S845 사용자 "게임에 넣고 생성은 불가능하게 / 먹록에 뜨지도 않아야함 / 나만 생성할수있음").
--  kits/bow.luau · sim/kit.luau(핵심 장치가 없는 직업) · sim/room.luau kitAfter(가시 화살) · sim/items.luau rollDrop · server modules/charsOps.luau(만들기) · 공방 design/jobs.js CLASSES.bow(hidden)
--  보는 것: ① 자료 — 직업 자료에는 있고(hidden) 고르기 목록(order) · 능력치 설명의 직업 줄에는 없다 · 그림 자료(색 번호)의 꼴
--   ② 새 캐릭터 — 평타 「마법 화살」과 대쉬를 처음부터 받는다 · 평타가 사냥기 칸에 놓인다 · 핵심 장치가 없어도 직업 셈이 끊기지 않는다 · 가벼운 발 = 걸음 +
--   ③ 몫 — 쓰는 스킬 모두가 빈 방에서 오류 없이 돈다 · 평타 한 번의 몫의 합은 차수(1 ~ 4)와 상관없이 6 · 폭풍 속사 · 각성기의 몫
--   ④ 방에서 — 평타가 날아가 맞는다(화살 수 = 차수) · 가시 화살(사출기)이 켜 두었을 때만 · 집중이면 반드시 · 겹 화살 = 하나 더 · 전체기가 멀리 있는 적까지 · 묶음의 오류 없음
--   ⑤ 무기 드롭 — 다른 직업에게 궁수의 무기가 떨어지지 않는다
--   ⑥ 만들기 — 관리자가 아니면 못 만든다(없는 직업과 같은 대답) · 숨김 직업 목록은 관리자에게만 간다 · 관리자는 만들고 들어간다
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local ART = req("ReplicatedStorage/shared/lune/data/fxartIdx.generated")
local Kitset = req("ReplicatedStorage/shared/lune/kitset")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
local Quick = req("ReplicatedStorage/shared/lune/ui/quick")
local SUB = 1 / 60
local X, Y = 200, 176

-- ① 자료
do
	local c = CLASSES.classes.bow
	expect(c ~= nil and c.hidden == true, "궁수는 직업 자료에 있고 숨김이다")
	expect(table.find(CLASSES.order, "bow") == nil, "고르기 목록(order)에는 없다")
	eq(#CLASSES.order, 5, "보이는 직업은 다섯")
	expect(table.find(UI.statTip.order, "bow") == nil, "능력치 설명의 「쓰는 직업」 줄에도 없다")
	for id, def in CLASSES.classes do
		if id ~= "bow" then
			expect(def.hidden == nil, "다른 직업은 숨김이 아니다 " .. id)
		end
	end
	expect(COMBAT.fx.tones[c.tone] ~= nil, "직업 색이 색 표에 있다 " .. tostring(c.tone))
	expect(Kitset.of("bow") ~= nil, "직업 묶음이 있다")
	eq(COMBAT.cast.bw_arrow and COMBAT.cast.bw_arrow.job, 1, "평타는 1차부터 직업 묶음이 돈다")
	expect(COMBAT.skills.bw_arrow == nil, "평타는 1차의 네모 판정 자료에 없다")
	-- 그림 자료: 점의 수 = w x h · 글자는 0 ~ 색의 수
	local n = 0
	for name, e in ART do
		n += 1
		eq(#e.px, e.w * e.h, "그림의 점 수 " .. name)
		expect(#e.pal >= 1 and #e.pal <= 61, "색의 수 " .. name)
		expect(string.find(e.px, "[^0-" .. tostring(math.min(9, #e.pal)) .. "]") == nil or #e.pal > 9, "색 번호가 색의 수 안에 있다 " .. name)
	end
	eq(n, 32, "궁수의 이펙트 그림 32장") -- (S859: 바람 · 떨어지는 화살 · 하늘의 문)
end

-- ② 새 캐릭터
do
	local h = Hero.new(1, "bow")
	eq(h.skills.bw_arrow, 1, "평타를 처음부터 받는다")
	eq(h.skills.bw_dash, 1, "대쉬를 처음부터 받는다")
	local mobAt = table.find(UI.quick.start, "mob")
	eq(h.slots[mobAt], "bw_arrow", "평타가 사냥기 칸에 놓인다")
	expect(table.find(h.slots, "bw_dash") ~= nil, "대쉬가 퀵슬롯에 놓인다")
	local n = 0
	for _, v in h.slots do
		if v == "bw_arrow" then
			n += 1
		end
	end
	eq(n, 1, "평타는 한 칸에만")
	-- 다른 직업의 처음 차림은 그대로다(사냥기 칸이 비지 않는다)
	for _, class in CLASSES.order do
		local o = Quick.start(CLASSES.classes[class].skills)
		expect(o[mobAt] ~= false, "사냥기 칸이 차 있다 " .. class)
	end
	-- 폰의 처음 배치: 물약은 다른 직업과 같은 칸(5) · 빈 큰 단추(보스기 칸)는 비어 있다
	local ts = Quick.touchStart(CLASSES.classes.bow.skills)
	eq(ts[5], Quick.START_POTION, "폰: 물약은 칸 5")
	eq(ts[mobAt], "bw_arrow", "폰: 평타는 사냥기 단추")
	eq(ts[table.find(UI.quick.start, "boss")], false, "폰: 보스기 단추는 비어 있다")
	-- 다른 직업의 패시브 설명에 궁수의 글이 섞이지 않는다(「멀리 쏘기」의 열쇠가 무니 「검날」의 range와 겹쳐 「화살이 닿는 거리 +2100%」가 붙었었다)
	for id, texts in COMBAT.kitEffects do
		if string.sub(id, 1, 3) ~= "bw_" then
			for _, t in texts do
				expect(string.find(t, "화살이 닿는", 1, true) == nil, "다른 직업의 설명에 궁수의 글이 없다 " .. id)
			end
		end
	end
	expect(COMBAT.kitEffects.bw_far ~= nil and string.find(COMBAT.kitEffects.bw_far[10], "화살이 닿는 거리 +30%", 1, true) ~= nil, "멀리 쏘기 마스터: 화살이 닿는 거리 +30%")
	-- 핵심 장치가 없다
	eq(Kit.scale(h, "core"), 0, "핵심 장치의 세기 0")
	eq(Kit.level(h, "core"), 0, "핵심 장치의 레벨 0")
	eq(Kit.chargeLevels(h), 0, "모으는 단계 없음")
	eq(Kit.chargeTime(h, "bw_arrow"), 0, "모으는 시간 없음")
	eq(select(1, Kit.charge(h, "bw_arrow", 1)), 0, "모아도 단계 0")
	eq(Kit.maxHp(h), 1, "직업의 체력 배수 없음")
	eq(Kit.dodge(h), 0, "회피 없음")
	eq(Kit.cut(h), 1, "직업의 피해 감소 없음")
	local run0 = Kit.move(h)
	eq(run0, 1, "가벼운 발을 배우기 전: 걸음 그대로")
	h.skills.bw_light = 10
	local run1 = Kit.move(h)
	expect(math.abs(run1 - (1 + COMBAT.kit.bow.passive.run / 100)) < 1e-9, "가벼운 발 마스터: 걸음 +" .. COMBAT.kit.bow.passive.run .. "%")
	Hero.setLevel(h, 160, 4)
	Hero.recalc(h)
	expect(h.maxHp > 0 and Hero.power(h) > 0, "레벨을 올려도 능력치 · 전투력이 선다")
	local back = Hero.unpack(1, Hero.pack(h))
	expect(back ~= nil and back.class == "bow", "저장 → 되살리기")
end

-- ③ 몫(빈 방)
local function dryW(skills, id: string): (number, { string })
	local def = COMBAT.cast[id]
	local room, dummy = Caster.makeDry(60 + (def.at or 14), 100)
	local c = Caster.new(room)
	c.dry = true
	local total = 0
	c.probe = function(m, w)
		if m == dummy then
			total += w
		end
	end
	local hero = Hero.new(0, "bow")
	hero.skills = skills
	hero.x, hero.y, hero.dir = 60, 100, 1
	c:dryCast(hero, id, 0, function()
		room.time += SUB
		c:sub(SUB)
	end)
	local guard = 0
	while (#c.timers > 0 or #c.shots > 0) and guard < 20 do
		room.time += SUB
		c:sub(SUB)
		guard += SUB
	end
	return total, c.errors
end
do
	local n = 0
	for id, def in COMBAT.cast do
		if def.who == "bow" then
			n += 1
			local sk = Kitset.skill(id)
			expect(sk ~= nil, "직업 묶음에 스킬이 있다 " .. id)
			local p = Caster.profile(id, 0)
			eq(#p.errors, 0, "빈 방에서 오류 없이 돈다 " .. id .. (if p.errors[1] then " — " .. p.errors[1] else ""))
			expect(p.time > 0, "쓰는 시간이 있다 " .. id)
		end
	end
	eq(n, 7, "궁수의 쓰는 스킬 일곱(평타 · 바람 타기 · 화살 비 · 폭풍 속사 · 전체기 · 밀어내는 화살 · 각성기)")
	eq(Caster.profile("bw_arrow", 0).measured, 6, "평타 한 번의 몫 6(1차 — 화살 둘 x 3)")
	for tier, skills in { { bw_arrow = 1 }, { bw_arrow = 1, bw_arrow2 = 1 }, { bw_arrow = 1, bw_arrow2 = 1, bw_arrow3 = 1 }, { bw_arrow = 1, bw_arrow2 = 1, bw_arrow3 = 1, bw_arrow4 = 1 } } do
		local w, errs = dryW(skills, "bw_arrow")
		eq(#errs, 0, ("평타 %d차: 오류 없음%s"):format(tier, if errs[1] then " — " .. errs[1] else ""))
		expect(math.abs(w - 6) < 1e-6, ("평타 %d차: 한 번의 몫의 합 6 (지금 %s)"):format(tier, tostring(w)))
	end
	eq(Caster.profile("bw_origin", 0).measured, 96, "각성기의 몫 96(다섯 번 x 6 + 마지막 66)")
	eq(Caster.profile("bw_deluge", 0).measured, 12, "전체기의 몫 12")
	eq(Caster.profile("bw_rain", 0).measured, 3, "화살 비의 몫 3")
	eq(Caster.profile("bw_push", 0).measured, 4, "밀어내는 화살의 몫 4")
	eq(Caster.profile("bw_rapid", 0).w, 80, "폭풍 속사: 끝까지 눌렀을 때의 몫(설계가 적은 값)")
	expect(Caster.profile("bw_rapid", 0).measured > 0, "폭풍 속사: 짧게 눌러도 화살이 나간다")
	expect(Caster.MOVERS.bw_glide == true, "바람 타기는 몸을 옮기는 스킬이다")
end

-- ④ 방에서
local function setup(skills, toggleOn: boolean)
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(11))
	local h = Hero.new(1, "bow")
	h.level = 160
	h.job = 4
	h.skills = skills
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	if toggleOn then
		Kit.toggle(h)
	end
	for _, m in room.mobs do
		m.state = "gone"
	end
	local foe = room.mobs[1]
	foe.state, foe.a, foe.b, foe.y = "idle", 0, 9000, Y
	foe.hp, foe.maxHp = 1e15, 1e15
	foe.x = X + 60
	return room, h, foe
end
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local function buffOn(h, id: string) -- 버프를 건다(서버가 하는 대로 — 그 스킬의 세기로)
	Buffs.give(h, id, Hero.skillScale(h.skills[id], COMBAT.buffs[id].max), h.x, h.y)
	expect(Buffs.has(h, id), "버프가 걸렸다 " .. id)
end
-- 스킬을 쓴다(서버가 돌린다). seg2At = 둘째 구간을 시작하는 때(초 — 화면이 구간마다 알린다)
local function cast(room, h, id: string, secs: number, seg2At: number?)
	local c = room.caster
	local a = c:actor(h)
	a.out = { hits = {}, kills = {} }
	expect(c:begin(h, id, 1, nil), "쓴다 " .. id)
	local t = 0
	for _ = 1, math.floor(secs / SUB) do
		room.time += SUB
		c:sub(SUB)
		t += SUB
		if seg2At and t >= seg2At then
			seg2At = nil
			expect(c:begin(h, id, 2, nil), "둘째 구간 " .. id)
		end
	end
	eq(#c.errors, 0, "묶음의 오류 없음 " .. id .. (if c.errors[1] then " — " .. c.errors[1] else ""))
	return a.out.hits
end
local function count(hits, foe, proc: string?): number
	local n = 0
	for _, e in hits do
		if e.mob == foe.id and e.proc == proc then
			n += 1
		end
	end
	return n
end
do
	-- 평타: 화살 수 = 차수(1차 2 · 2차 3 · 3차 3 + 터지는 촉 3 · 4차 4 + 터지는 촉 4) · 사출기를 꺼 두면 가시가 없다
	for tier, want in { 2, 3, 6, 8 } do
		local skills = { bw_arrow = 20 }
		for k = 2, tier do
			skills["bw_arrow" .. k] = 20
		end
		local room, h, foe = setup(skills, false)
		local hp0 = foe.hp
		local hits = cast(room, h, "bw_arrow", 1.2)
		eq(count(hits, foe, nil), want, ("평타 %d차: 맞은 타수"):format(tier))
		eq(count(hits, foe, "thorn"), 0, "사출기를 꺼 두면 가시 화살이 없다")
		expect(foe.hp < hp0, "피해가 들어갔다")
	end
	-- 가시 화살: 켜 두고 집중이 걸리면 화살마다 반드시 하나
	do
		local room, h, foe = setup({ bw_arrow = 20, bw_seek = 10, bw_focus = 15 }, true)
		expect(Kit.firing(h), "사출기를 켰다")
		buffOn(h, "bw_focus")

		local hits = cast(room, h, "bw_arrow", 1.2)
		eq(count(hits, foe, nil), 2, "화살 둘")
		eq(count(hits, foe, "thorn"), 2, "집중 동안: 화살마다 가시 하나")
		local arrow, thorn = 0, 0
		for _, e in hits do
			if e.proc == "thorn" then
				thorn += e.dmg
			elseif e.proc == nil then
				arrow += e.dmg
			end
		end
		local share = COMBAT.kit.bow.toggle.share
		expect(math.abs(thorn / arrow - share) < 0.08, ("가시의 피해 = 그 타의 %d%% 언저리 (지금 %.3f)"):format(share * 100, thorn / arrow))
	end
	-- 겹 화살(2차): 하나 더
	do
		local room, h, foe = setup({ bw_arrow = 20, bw_seek = 10, bw_seek2 = 10, bw_focus = 15 }, true)
		buffOn(h, "bw_focus")
		local hits = cast(room, h, "bw_arrow", 1.2)
		eq(count(hits, foe, "thorn"), 4, "겹 화살: 화살마다 가시 둘")
	end
	-- 확률(집중 없이): 켜 두면 40% 언저리
	do
		local room, h, foe = setup({ bw_arrow = 20, bw_seek = 10 }, true)
		local arrows, thorns = 0, 0
		for _ = 1, 150 do
			local hits = cast(room, h, "bw_arrow", 0.9)
			arrows += count(hits, foe, nil)
			thorns += count(hits, foe, "thorn")
		end
		local pct = thorns / arrows * 100
		expect(math.abs(pct - COMBAT.kit.bow.toggle.chance) < 8, ("가시가 나갈 확률 %d%% 언저리 (지금 %.1f%%)"):format(COMBAT.kit.bow.toggle.chance, pct))
	end
	-- 전체기 · 화살 비 · 밀어내는 화살 · 폭풍 속사 · 바람 타기 · 각성기: 방에서 오류 없이 돌고 맞는다
	do
		local all = { bw_arrow = 20, bw_arrow2 = 20, bw_arrow3 = 20, bw_arrow4 = 20, bw_rain = 10, bw_deluge = 10, bw_push = 15, bw_rapid = 20, bw_glide = 5, bw_origin = 1, bw_seek = 10, bw_far = 10 }
		local room, h, foe = setup(all, true)
		local far = room.mobs[2]
		far.state, far.a, far.b, far.y = "idle", 0, 9000, Y
		far.hp, far.maxHp = 1e15, 1e15
		far.x = X + 330 -- 화살 비(좌우 180)가 닿지 않는 자리
		local hits = cast(room, h, "bw_rain", 1.6)
		eq(count(hits, foe, nil), 1, "화살 비: 가까운 적이 맞는다")
		eq(count(hits, far, nil), 0, "화살 비: 먼 적은 맞지 않는다")
		hits = cast(room, h, "bw_deluge", 2.4)
		eq(count(hits, foe, nil), 1, "전체기: 가까운 적")
		eq(count(hits, far, nil), 1, "전체기: 먼 적도")
		hits = cast(room, h, "bw_push", 1.4)
		eq(count(hits, foe, nil), 1, "밀어내는 화살이 맞는다")
		hits = cast(room, h, "bw_rapid", 1.5, 1.0)
		expect(count(hits, foe, nil) >= 6, "폭풍 속사: 누르는 동안 화살이 이어 맞는다(1초에 8발)")
		-- 몸에 붙어 선 적도 맞는다(화살은 몸 앞에서 나간다 — 문장 · 고리 뒤의 적을 지나치지 않는다)
		foe.x = X + 6
		hits = cast(room, h, "bw_rapid", 1.5, 1.0)
		expect(count(hits, foe, nil) >= 6, "폭풍 속사: 붙어 선 적도 맞는다")
		hits = cast(room, h, "bw_arrow", 1.2)
		eq(count(hits, foe, nil), 8, "평타: 붙어 선 적도 맞는다(4차 — 화살 넷 + 터지는 촉 넷)")
		foe.x = X + 60
		local x0 = h.x
		cast(room, h, "bw_glide", 0.6)
		eq(math.floor(h.x - x0 + 0.5), COMBAT.moveCast.bw_glide.dist[5], "바람 타기: 설계의 거리만큼 앞으로")
		h.x = X
		hits = cast(room, h, "bw_origin", 3.4, 1.2)
		eq(count(hits, foe, nil), 6, "각성기: 다섯 번 + 마지막")
	end
end

-- ⑤ 무기 드롭
do
	local rng = Random.new(3)
	local seen = {}
	for _ = 1, 40000 do
		local it = Items.rollDrop(rng, 60, "axion", 30)
		if it and it.slot == "weapon" then
			seen[it.who] = (seen[it.who] or 0) + 1
		end
	end
	expect(seen.bow == nil, "다른 직업에게 궁수의 무기가 떨어지지 않는다")
	for _, class in CLASSES.order do
		expect((seen[class] or 0) > 0, "다섯 직업의 무기는 떨어진다 " .. class)
	end
	-- 경매장: 숨김 직업의 무기 · 젬은 장부가 없다 → 올리지 못한다(아무도 볼 수 없는 장부에 묻히지 않는다)
	local Market = req("ReplicatedStorage/shared/lune/sim/market")
	local Gem = req("ReplicatedStorage/shared/lune/sim/gem")
	expect(not Market.isBoard("w_bow") and not Market.isBoard("r_bow") and Market.isBoard("w_axion"), "궁수의 장부는 없다")
	expect(table.find(Market.boards(), "w_bow") == nil, "장부 목록에도 없다")
	local bowW = Items.make("weapon", 3, Items.data.NORMAL, "bow")
	eq(Market.boardOf(Market.pack(bowW)), nil, "궁수의 무기는 올릴 장부가 없다")
	eq(Market.boardOf(Market.pack(Items.make("weapon", 3, Items.data.NORMAL, "axion"))), "w_axion", "다른 직업의 무기는 그대로")
	-- 젬: 평타 「마법 화살」에 낄 수 있다(평타 하나를 계속 쓰는 직업)
	expect(Gem.fits("bow", "bw_arrow") and Gem.fits("bow", "bw_rapid") and Gem.fits("bow", "bw_origin"), "젬: 평타 · 폭풍 속사 · 각성기에 낄 수 있다")
	eq(Market.boardOf(Market.pack(Gem.make("bow", "bw_arrow", 1))), nil, "궁수의 젬도 올릴 장부가 없다")
	local own = Items.make("weapon", 3, Items.data.NORMAL, "bow")
	expect(own ~= nil and Items.name(own) ~= nil, "궁수의 무기를 만들 수 있다(이름 " .. tostring(own and Items.name(own)) .. ")")
end

-- ⑤-2 다른 직업과 똑같이(2026-12-23 사용자 "당연히만들어야지 신캐릭터가 게임 진행하는데 다똑같이가능해야하는거아 다른캐릭들이랑"):
--  보스 주화 세트 장비(화심 · 한빙 · 흑풍 · 홍엽 — 무기는 제 그림) · 젬의 전투력 몫 · 염색 · 컷신의 큰 그림. 처음엔 「숨김 직업이라 아직 없음」으로 빠져 있었다.
do
	local BossCoin = req("ReplicatedStorage/shared/lune/sim/bosscoin")
	local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
	local Gem = req("ReplicatedStorage/shared/lune/sim/gem")
	local DYE = req("ReplicatedStorage/shared/lune/data/dye.generated")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	local CINE = req("ReplicatedStorage/shared/lune/data/cine.generated")
	local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
	local icons = {}
	for _, id in { "fireheart", "frostcoin", "windcoin", "leafcoin" } do
		local set = BossCoin.set(id)
		expect(set ~= nil, "세트 " .. id)
		local h = Hero.new(7, "bow")
		h.level = 200
		local mine = BossCoin.gear(set, "bow")
		eq(#mine, 5, id .. ": 궁수에게 보이는 것 = 제 무기 하나 + 제 방어구 넷")
		-- 핵을 모아 주화를 벼리고(다른 직업과 같은 길) · 다섯 부위를 모두 바꿔 · 낀다
		local cost = 0
		for _, u in mine do
			cost += u.cost
		end
		Bag.give(h, set.core, cost * set.coin.core)
		Bag.give(h, set.sub.id, cost * set.coin.sub)
		eq(BossCoin.make(h, id, cost), true, id .. ": 궁수가 주화 " .. cost .. "개를 벼린다")
		local slots = {}
		for n, u in mine do
			eq(u.who, "bow", id .. ": 궁수의 것 " .. u.name)
			local it, why = BossCoin.buy(h, id, u.id, Random.new(10 + n))
			expect(it ~= nil and Items.classOf(it) == "bow" and Items.valid(it), ("%s: 궁수가 %s를 바꾼다(%s)"):format(id, u.name, tostring(why)))
			if it then
				local ok, w2 = Bag.equip(h, it.id)
				expect(ok, ("%s: 궁수가 %s를 낀다(%s)"):format(id, u.name, tostring(w2)))
				slots[u.slot] = true
			end
			if u.slot == "weapon" then
				eq(u.icon, "u_" .. id .. "_weapon_bow", id .. ": 궁수의 무기는 제 그림")
				expect(KIT.parts.pics.icons[u.icon] ~= nil and KIT.parts.icons.icons[u.icon] ~= nil, id .. ": 그 그림이 두 크기의 판에 있다")
				expect(icons[u.icon] == nil, id .. ": 세트마다 다른 그림")
				icons[u.icon] = true
				expect(string.find(u.name, "마법 활", 1, true) ~= nil, id .. ": 이름에 「마법 활」 — " .. u.name)
			end
		end
		expect(slots.weapon and slots.hat and slots.suit and slots.glove and slots.shoes, id .. ": 무기 · 투구 · 갑옷 · 장갑 · 신발을 모두 꼈다")
		eq(Bag.count(h, set.coin.id), 0, id .. ": 주화를 다 썼다")
		-- 남의 직업의 세트 무기는 바꾸지 못한다(다른 직업과 같은 규칙)
		Bag.give(h, set.coin.id, 5)
		local other = BossCoin.gear(set, "reaper")[1]
		local none, why = BossCoin.buy(h, id, other.id, Random.new(2))
		expect(none == nil and why == "내 직업의 장비가 아니다", id .. ": 궁수는 리퍼의 무기를 바꾸지 못한다 — " .. tostring(why))
	end
	-- 젬의 전투력: 궁수도 차수마다 스킬의 몫이 있다(없으면 젬을 껴도 전투력이 그대로였다) · 몫의 스킬은 모두 젬을 낄 수 있는 것 · 합 100 안팎
	local share = req("ReplicatedStorage/shared/lune/data/items.generated").GEM.share.bow
	expect(share ~= nil and #share == 4, "젬의 전투력 몫: 궁수의 줄(1 ~ 4차)")
	for job, row in share or {} do
		local sum = 0
		for id, pct in row do
			sum += pct
			expect(Gem.fits("bow", id), ("젬의 몫 %d차: %s에 젬을 낄 수 있다"):format(job, id))
		end
		expect(sum > 95 and sum <= 100.5, ("젬의 몫 %d차: 합 %.1f"):format(job, sum))
	end
	-- 염색: 궁수도 무기 색(등 뒤의 화살) · 로브 색을 바꿀 수 있다 — 색 칸의 두 색이 색마다 있다
	local dh = DYE.heroes.bow
	expect(dh ~= nil and dh.hair == false and #dh.base == 2, "염색: 궁수의 줄")
	for id in DYE.heroes.axion.chips do
		expect(dh ~= nil and dh.chips[id] ~= nil and #dh.chips[id] == 2, "염색: 궁수의 색 칸 " .. id)
	end
	-- 컷신의 큰 그림: 궁수의 장이 있고 올릴 목록에 있다(없으면 벽화 장면에서 그림이 빈 칸으로 떴다)
	for name, pd in CINE.pictures do
		expect(pd.files.bow ~= nil and ASSETS[pd.files.bow] ~= nil, "컷신의 큰 그림 " .. name .. ": 궁수의 장")
	end
end

-- ⑥ 만들기(서버)
do
	local TICK = 1 / 30
	local handlers = {}
	MOCK("ReplicatedStorage/shared/lune/net/net", {
		FireClient = function() end,
		OnServer = function(name, fn)
			handlers[name] = fn
		end,
	})
	local function signal()
		return { Connect = function() end }
	end
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("RunService", { Heartbeat = signal() })
	SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
	SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
	local disk, names = {}, {}
	MOCK("ServerScriptService/server/lune/modules/store", {
		lock = function() return true end,
		unlock = function() end,
		loadAccount = function(id) return disk[id] end,
		saveAccount = function(id, data) disk[id] = data; return true end,
		loadOld = function() return nil end,
		nameOwner = function(key) return names[key] end,
		claimName = function(key, id) names[key] = id; return true end,
		freeName = function(key) names[key] = nil end,
		rankSet = function() end,
		rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
		rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
		isOffline = function() return false end,
		marketRead = function() return true, nil end,
		marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	})
	local World = req("ServerScriptService/server/lune/modules/world")
	local Admin = req("ServerScriptService/server/lune/modules/admin")
	World.start()
	local function player(uid: number, name: string)
		return { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	end
	-- 보통 사람
	local p = player(30201, "보통사람")
	local ready = handlers.Ready(p)
	expect(ready and ready.select ~= nil, "고르기 화면부터")
	expect(ready.select.hidden == nil, "보통 사람에게는 숨김 직업 목록이 가지 않는다")
	local no = handlers.Chars(p, "create", "활못만듦", "bow")
	expect(no and no.ok == false, "보통 사람은 궁수를 만들지 못한다")
	eq(no and no.why, handlers.Chars(p, "create", "없는직업", "nothing").why, "없는 직업과 같은 대답")
	expect(no.select == nil or no.select.hidden == nil, "거절의 대답에도 목록이 없다")
	local yes = handlers.Chars(p, "create", "도끼만듦", "axion")
	expect(yes and yes.ok and yes.select.hidden == nil, "다른 직업은 그대로 만든다 · 목록은 여전히 없다")
	eq(#yes.select.chars, 1, "궁수는 만들어지지 않았다")
	-- 관리자
	Admin.IDS[30202] = "test"
	local q = player(30202, "관리자")
	local r2 = handlers.Ready(q)
	expect(r2 and r2.select and r2.select.hidden ~= nil and table.find(r2.select.hidden, "bow") ~= nil, "관리자에게는 숨김 직업 목록이 간다")
	-- 겨울 이벤트 동안 「버닝으로 만들기」를 보내도 버닝 캐릭터가 되지 않는다(2026-12-23 사용자 "신캐릭터는 이번 겨울버닝 적용안된다")
	local WinterSim = req("ReplicatedStorage/shared/lune/sim/winter")
	local clockWas = WinterSim.clock
	WinterSim.clock = function() return WinterSim.at({ 2026, 12, 25 }) + 3600 end
	local made = handlers.Chars(q, "create", "활만듦", "bow", true)
	eq(made and made.burn, false, "새 직업은 「버닝으로」를 보내도 버닝이 아니다")
	local other = handlers.Chars(q, "create", "창만듦", "riven", true)
	eq(other and other.burn, true, "그 계정의 다른 직업은 그대로 버닝으로 만들어진다")
	WinterSim.clock = clockWas
	expect(made and made.ok, "관리자는 궁수를 만든다" .. (if made and made.why then " — " .. tostring(made.why) else ""))
	expect(made.select.hidden ~= nil, "만든 뒤의 목록에도 숨김 직업이 있다")
	local entered = handlers.Chars(q, "enter", made.id)
	expect(entered ~= nil and entered.self ~= nil, "궁수로 세계에 들어간다")
	local s = World.session(q)
	eq(s.hero.class, "bow", "들어간 캐릭터는 궁수")
	World.wake(q)
	for _ = 1, 60 do
		World.tick(TICK)
	end
	-- 세계에서 평타를 쓴다(서버가 받는다 — 1차부터 직업 묶음)
	local okSkill = pcall(handlers.Skill, q, "bw_arrow", 1, s.hero.x, s.hero.y, 1)
	expect(okSkill, "세계에서 평타를 쓴다")
	for _ = 1, 45 do
		World.tick(TICK)
	end
	local left = handlers.Chars(q, "leave")
	expect(left and left.select and left.select.hidden ~= nil, "나와도 관리자의 목록에는 있다")
	Admin.IDS[30202] = nil
end

-- ---- 폭풍 속사의 이펙트(2026-12-23 S848 사용자: "더 작아야하고 방향이 반대잖아 … 톱니같은거 계속돌아가야하고 화살은 그 톱니 원 안에서 나가는거야") ----
--  직업 키트의 그리기를 가짜 붓으로 불러 무엇을 · 어디에 찍는지 본다(양쪽을 보며)
do
	local kit = req("ReplicatedStorage/shared/lune/kits/bow")
	for _, dir in { 1, -1 } do
		local shots, puts = {}, {}
		local ctx = {}
		function ctx.blit(_, img, sx, sy, w, h, x, y, dx, dy, flip)
			-- 찍힌 그림의 왼쪽 · 오른쪽(뒤집으면 기준점을 축으로)
			local l = if flip then x - (dx + w) else x + dx
			table.insert(puts, { img = img, sx = sx, sy = sy, w = w, h = h, l = l, r = l + w, t = y + dy, b = y + dy + h })
		end
		local art = setmetatable({}, { __index = function(_, k) return k end })
		local sk = { def = { id = "bw_rapid" }, i = 1, t = 0 }
		local hero = { x = 500, y = 300, dir = dir, skill = sk }
		local fx = setmetatable({ add = function() end, shards = function(_, _, _, _, o)
			if o.dir and o.speed == 120 then
				expect(o.dir == -dir, "빛 조각은 뒤로 흘러간다")
			end
		end }, { __index = function() return function() end end })
		local g = { hero = hero, x = 500, y = 300, dir = dir, art = art, clock = 10, s = {}, tone = {}, fx = fx, rnd = function() return 0.5 end, has = function() return false end, left = function() return 0 end,
			floorY = 300, fwd = function(d) return 500 + dir * d end, shot = function(sh) table.insert(shots, sh) return sh end } -- (floorY · mid = 화살의 맞는 높이 · 그림의 높이: 2026-12-25 S860)
		local cx = 500 + dir * 24 -- 톱니 원의 한가운데
		local function at(t)
			sk.t = t
			table.clear(puts)
			kit.drawBack(ctx, g)
			local nBack = #puts
			kit.draw(ctx, g)
			return puts, nBack
		end
		-- 다 펼친 동안: 톱니 원의 장이 0.06초마다 바뀐다(계속 돈다) · 깃은 톱니 원보다 뒤에만 · 크기
		local gears, last, turned = {}, nil, 0
		local top, bottom, front, back = 1e9, -1e9, nil, nil
		for i = 0, 19 do
			local list, nBack = at(0.21 + i * 0.06)
			for k, q in list do
				if q.img == "bw_eng_r" and q.w == 15 then
					gears[q.sx] = true
					if last and last ~= q.sx then
						turned += 1
					end
					last = q.sx
					expect(k > nBack, "톱니 원은 몸 앞 층")
				elseif q.img == "bw_eng_w" then
					expect(k <= nBack, "깃은 몸 뒤 층")
					-- 앞으로 뻗은 깃이 없다: 깃의 앞 끝이 톱니 원의 한가운데를 넘지 않고, 뒤 끝은 40점 넘게 뒤에 있다
					local f = if dir > 0 then q.r - cx else cx - q.l
					local b = if dir > 0 then cx - q.l else q.r - cx
					expect(f <= 2 and b >= 40, ("깃은 모두 뒤로 젖혀진다(앞 %d · 뒤 %d)"):format(f, b))
				end
				if q.img ~= "bw_eng_s" then
					top, bottom = math.min(top, q.t), math.max(bottom, q.b)
					front, back = math.max(front or -1e9, dir * (if dir > 0 then q.r else q.l)), math.min(back or 1e9, dir * (if dir > 0 then q.l else q.r))
				end
			end
		end
		local count = 0
		for _ in gears do
			count += 1
		end
		eq(count, 5, "톱니 원 다섯 장이 모두 쓰인다")
		eq(turned, 19, "톱니 원은 0.06초마다 쉬지 않고 돈다")
		expect(bottom - top <= 80 and front - back <= 62, ("더 작다: %d x %d점(그 전 94 x 124)"):format(front - back, bottom - top))
		-- 화살: 톱니 원의 구멍 한가운데에서부터만 보인다
		local seg = nil
		for _, d in kit.skills do
			if d.id == "bw_rapid" then
				seg = d.segs[1]
			end
		end
		for _ = 1, 6 do
			seg.every[2](g)
		end
		eq(#shots, 6, "여섯 발")
		for _, sh in shots do
			for step = 0, 8 do
				table.clear(puts)
				local p = { x = sh.x + sh.vx * step * 0.01, y = sh.y, mid = sh.mid, t = step * 0.01 }
				sh.draw(ctx, p)
				for _, q in puts do
					expect(if dir > 0 then q.l >= cx - 1 else q.r <= cx + 1, "화살은 톱니 원의 가운데보다 뒤에서 보이지 않는다")
				end
			end
			expect(math.abs(sh.y - (300 - 14)) <= 2, "화살은 톱니 원의 구멍(세로 21점) 안에서 나간다")
		end
	end
end
