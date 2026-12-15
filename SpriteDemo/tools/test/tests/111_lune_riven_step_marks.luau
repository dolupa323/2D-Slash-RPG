-- 「달의 계승자」 — 리븐 「섬영」(2026-10-30 리마스터 — 전에는 「연막 순보」)이 표식을 터뜨린 뒤의 표식 · 다시 쓰기 · 순간이동(sim/caster.luau의 enter · leave · room.luau의 Room:mark, kits/riven.luau의 flash).
--  2026-10-29 사용자 제보(연막 순보 때): "연막순보를 썼을때 표식을 모두 터트리지만 표식이 남아있다고 표시되는 경우가 있습니다 그 이후로 다시 연막순보를 쓰면 표식이 터지는 이펙트는 있지만 데미지는 안들어갑니다"
--  까닭: 터뜨린 타에 붙은 사출기(지금은 잔영 베기)가 그 적에게 표식을 새로 남기고 화면에 알렸는데, 스킬이 끝날 때 서버가 「묶음이 태운 표식」을 지우며 새 표식까지 지웠다.
--  보는 것: ① 화면에 「표식 있음」을 알린 적은 서버에도 표식이 있다 · 다음 섬영이 그 표식을 진짜로 터뜨린다 ② 사출기가 꺼져 있으면 터뜨린 표식은 사라진다
--   ③ 섬영(2026-10-30): 표식을 터뜨리면 다시 쓰기가 바로 돌아온다 · 같은 적은 3초 안에 다시 되돌리지 않는다 · 표식이 없으면 되돌리지 않는다 · 적의 등 뒤로 순간이동해 돌아선다 · 그림자 일격의 연계 시계
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Kitset = req("ReplicatedStorage/shared/lune/kitset")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
local SUB = 1 / 60
local X, Y = 200, 176 -- 사냥터(hunt — 폭 608도트) 안: 순간이동이 맵 끝으로 밀리지 않게

local function setup(starOn: boolean)
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(7))
	local h = Hero.new(1, "riven")
	h.level = 60
	h.skills = { rv_step = 10, rv_mark = 10, rv_star = 10 }
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	if starOn then
		Kit.toggle(h)
	end
	for _, m in room.mobs do
		m.state = "gone" -- 다른 적은 없다(그림자 표창이 「가까운 다른 적(없으면 그 적)」 — 늘 그 적에게)
	end
	local foe = room.mobs[1]
	foe.state, foe.a, foe.b, foe.y = "idle", 0, 9000, Y
	foe.hp, foe.maxHp = 1e12, 1e12
	foe.x = X + 60
	return room, h, foe
end

-- 섬영 한 번(서버가 돌린다 — 구간 하나: 순간이동 · 베기 · 터뜨리기). 돌려주는 것: 이번에 그 적의 맞은 기록에 화면으로 알린 표식(mark)이 있었는가 · 그 적이 받은 피해 합
local function step(room, h, foe): (boolean, number, number?)
	local c = room.caster
	local a = c:actor(h)
	a.out = { hits = {}, kills = {} }
	local hp0 = foe.hp
	expect(c:begin(h, "rv_step", 1, nil), "섬영 구간 1")
	for _ = 1, 60 do
		room.time += SUB
		c:sub(SUB)
	end
	local told, toldN = false, nil
	for _, e in a.out.hits do
		if e.mob == foe.id and e.mark then
			told, toldN = true, e.markN -- (마지막으로 알린 수 — 화면 hitLink가 이 수를 띄운다)
		end
	end
	return told, hp0 - foe.hp, toldN
end

-- ① 잔영 베기(사출기)가 늘 나갈 때(확률 100): 터뜨린 뒤 잔영이 새 표식을 남긴다 → 서버에도 있다
do
	COMBAT.kit.riven.toggle.chance = 100
	local room, h, foe = setup(true)
	room:mark(h, foe, { hits = {} })
	expect(room:marksOf(h, foe) > 0, "처음 표식")
	local told = step(room, h, foe)
	expect(told, "터뜨린 타의 잔영이 새 표식을 남겨 화면에 알렸다")
	expect(room:marksOf(h, foe) > 0, "화면에 알린 표식은 서버에도 남아 있다(전에는 스킬이 끝날 때 함께 지웠다)")
	-- 다음 섬영(같은 적은 3초 뒤 — 그 사이는 터뜨려도 다시 쓰기를 되돌리지 않는다)은 그 표식을 진짜로 터뜨린다: 표식이 있을 때의 피해가 표식이 없을 때보다 크다
	room.time += 3.1
	h.x, h.dir = X, 1
	local _, withMark = step(room, h, foe)
	local room2, h2, foe2 = setup(true)
	local _, noMark = step(room2, h2, foe2) -- 표식 없이(잔영은 터뜨리는 타가 아니라 베기에만 붙는다)
	expect(noMark > 0, "표식이 없어도 베기는 맞는다 — " .. noMark)
	expect(withMark > noMark * 1.2, ("두 번째 섬영은 남은 표식을 터뜨린다(피해 %.0f · 표식 없이 %.0f)"):format(withMark, noMark))
end

-- ② 잔영 베기가 꺼져 있으면: 터뜨린 표식은 서버에서도 사라진다(화면에도 알리지 않는다)
do
	local room, h, foe = setup(false)
	room:mark(h, foe, { hits = {} })
	local told = step(room, h, foe)
	-- 베기(g.hit)는 표식을 남기지 않는 타 · 잔영이 없다 → 새 표식이 없다
	expect(not told, "새 표식을 알리지 않았다")
	eq(room:marksOf(h, foe), 0, "터뜨린 표식은 지워진다")
end

-- ③ 섬영: 다시 쓰기를 되돌린다 · 같은 적은 3초 · 등 뒤로 순간이동 · 연계(그림자 일격)
do
	local room, h, foe = setup(false)
	h.skills.rv_back = 10
	Hero.recalc(h)
	room:mark(h, foe, { hits = {} })
	h.cds.rv_step = room.time + 3 -- (세계 world.luau가 쓴 순간 적는 것 — 여기서는 손으로)
	step(room, h, foe)
	eq(h.cds.rv_step, nil, "표식을 터뜨리면 섬영의 다시 쓰기가 바로 돌아온다")
	expect(h.x > foe.x, ("적의 등 뒤로 순간이동했다(나 %.0f · 적 %.0f)"):format(h.x, foe.x))
	eq(h.dir, -1, "돌아서서 적을 본다")
	expect((h.pass.link or -1) > room.time - 0.5, "그림자 일격: 순간이동한 뒤 연계 시계가 켜졌다(순간이동한 때 + 1초 — 시험은 그 뒤 1초를 돌렸다)")
	-- 같은 적에게 곧바로 다시: 표식을 새로 얹어도 3초 안이면 되돌리지 않는다
	room:mark(h, foe, { hits = {} })
	h.cds.rv_step = room.time + 3
	step(room, h, foe)
	expect(h.cds.rv_step ~= nil, "같은 적은 3초 안에 다시 터뜨려도 다시 쓰기를 되돌리지 않는다")
	-- 표식이 없으면 되돌리지 않는다
	local room2, h2, foe2 = setup(false)
	h2.cds.rv_step = room2.time + 3
	local _, dmg = step(room2, h2, foe2)
	expect(dmg > 0, "표식이 없어도 가까운 적에게 가서 벤다")
	expect(h2.cds.rv_step ~= nil, "표식을 터뜨리지 않았으면 다시 쓰기 그대로")
end

-- ④ 표식 공명(2026-10-30 — 전에는 스미는 독): 섬영이 터뜨린 표식 둘레(90도트)의 다른 표식도 함께 터진다 · 월식 동안 섬영은 다시 쓰기를 늘 되돌린다
do
	local room, h, foe = setup(false)
	h.skills.rv_venom = 10
	Hero.recalc(h)
	local near = room.mobs[2]
	near.state, near.a, near.b, near.y = "idle", 0, 9000, Y
	near.hp, near.maxHp = 1e12, 1e12
	near.x = foe.x + 50
	room:mark(h, foe, { hits = {} })
	room:mark(h, near, { hits = {} })
	step(room, h, foe)
	expect(near.hp < 1e12, "표식 공명: 둘레의 표식도 함께 터져 피해를 받는다")
	eq(room:marksOf(h, near), 0, "표식 공명: 함께 터진 표식은 사라진다")
	-- 월식: 표식을 터뜨리지 않아도 되돌린다
	local room2, h2, foe2 = setup(false)
	h2.skills.rv_eclipse = 10
	Hero.recalc(h2)
	req("ReplicatedStorage/shared/lune/sim/buffs").give(h2, "rv_eclipse", 1, h2.x, h2.y)
	h2.cds.rv_step = room2.time + 3
	step(room2, h2, foe2)
	eq(h2.cds.rv_step, nil, "월식: 섬영을 다시 쓰기 없이 이어 쓴다")
end

-- ⑤ 암살 연계: 등 뒤로 순간이동해 돌아선다 · 무영 섬: 앞으로 내달려 적을 지나간 곳에서 멈춘다(2026-10-31 사용자 "왔다 갔다 하는거아니고 그냥 지나가면서 베는형식으로")
do
	for _, id in { "rv_kill", "rv_phantom" } do
		local room, h, foe = setup(false)
		h.skills[id] = 20
		Hero.recalc(h)
		local c = room.caster
		c:actor(h).out = { hits = {}, kills = {} }
		expect(c:begin(h, id, 1, nil), id .. " 구간 1")
		for _ = 1, 40 do
			room.time += SUB
			c:sub(SUB)
		end
		if id == "rv_kill" then
			expect(h.x > foe.x and h.dir == -1, ("암살 연계: 적의 등 뒤로 순간이동해 돌아섰다(나 %.0f · 적 %.0f)"):format(h.x, foe.x))
		else
			expect(h.x > foe.x + 20 and h.dir == 1, ("무영 섬: 적을 지나간 곳에서 앞을 본 채 멈췄다(나 %.0f · 적 %.0f)"):format(h.x, foe.x))
			-- 늘 앞 200도트를 네 번(50씩)에 — 이 맵은 x 300 ~ 390이 두 칸 높은 땅(벽)인데 넘어간다(2026-10-31 사용자 "벽을 넘어야지")
			expect(math.abs(h.x - (X + 200)) < 1, ("무영 섬: 높은 땅(벽)을 넘어 앞 200(%.0f)"):format(h.x - X))
			expect(foe.hp < 1e12, "무영 섬: 앞의 적이 맞았다")
		end
	end
	-- 암살 연계: 이미 찌르는 거리(앞 44 + 그 적의 몸 반폭) 안이면 순간이동하지 않고 그 자리에서 찌른다(2026-12-04 사용자 "리븐 4차 보스주력기 계속이동되서 보스전이너무힘들어" —
	--  그 전에는 누를 때마다 등 뒤로 옮겨 가 보스의 양옆을 오갔다). 위의 60도트는 닿지 않는 거리라 전처럼 등 뒤로(한 번)
	do
		local room, h, foe = setup(false)
		h.skills.rv_kill = 20
		Hero.recalc(h)
		local hw = foe.def.body and foe.def.body[1] / 2 or 6
		expect(60 > 44 + hw, ("위의 60도트는 닿지 않는 거리다(닿는 거리 %.0f)"):format(44 + hw))
		foe.x = X + 30
		local c = room.caster
		c:actor(h).out = { hits = {}, kills = {} }
		for n = 1, 3 do
			expect(c:begin(h, "rv_kill", 1, nil), "암살 연계 " .. n .. "번째")
			for _ = 1, 40 do
				room.time += SUB
				c:sub(SUB)
			end
			expect(h.x == X and h.dir == 1, ("암살 연계 %d번째: 닿는 거리라 그 자리에서 앞을 본 채(나 %.0f · 적 %.0f)"):format(n, h.x, foe.x))
		end
		expect(foe.hp < 1e12, "암살 연계: 그 자리에서 찌른 것이 맞았다")
	end
end

-- ⑤-2 무영 섬의 거리는 늘 같다(2026-10-31 사용자: "리븐 왜 이동거리가 매번 판정이달라 ? 몬스터가 바로앞에있으면 돌진을 안한다던지 점프하고 쓰면 훨씬 멀리간다던지"):
--  적이 바로 앞이든 멀리든 · 적이 없든 · 공중이든 앞 200도트(벽이 없는 곳에서) · 동작 중에는 걷기 · 뛰던 기세로 옆으로 가지 않는다(still)
do
	local Physics = req("ReplicatedStorage/shared/lune/sim/physics")
	local sc = SCENES.scenes.hunt
	local open = nil
	for x0 = 24, sc.w * 16 - 240, 8 do
		local ok = true
		for k = 0, 4 do
			if Physics.solidBox(sc, x0 + k * 50, Y) or Physics.solidBox(sc, x0 + k * 50, Y - 40) then
				ok = false
			end
		end
		if ok then
			open = x0
			break
		end
	end
	expect(open ~= nil, "사냥터에 벽 없는 200도트가 있다")
	local ends = {}
	for _, case in { { "적이 바로 앞", 16, 0 }, { "적이 멀리", 170, 0 }, { "적이 없다", nil, 0 }, { "공중에서", 16, 40 } } do
		local room, h, foe = setup(false)
		h.skills.rv_phantom = 20
		Hero.recalc(h)
		h.x, h.y = open, Y - case[3]
		if case[2] then
			foe.x, foe.y = open + case[2], Y
		else
			foe.state = "gone"
		end
		local c = room.caster
		c:actor(h).out = { hits = {}, kills = {} }
		expect(c:begin(h, "rv_phantom", 1, nil), "무영 섬 — " .. case[1])
		for _ = 1, 40 do
			room.time += SUB
			c:sub(SUB)
		end
		ends[case[1]] = h.x - open
		expect(math.abs(h.x - (open + 200)) < 1, ("무영 섬 — %s: 앞 200도트(%.0f)"):format(case[1], h.x - open))
	end
	-- 내릴 자리가 높은 땅 안이면 그 위에 선다(x 300 ~ 390 = 두 칸 높은 땅 — 윗면 y 144): 150에서 쓰면 350 · 144
	do
		local room, h, foe = setup(false)
		h.skills.rv_phantom = 20
		Hero.recalc(h)
		h.x, h.y = 150, Y
		foe.state = "gone"
		local c = room.caster
		c:actor(h).out = { hits = {}, kills = {} }
		expect(c:begin(h, "rv_phantom", 1, nil), "무영 섬 — 높은 땅 안으로")
		for _ = 1, 40 do
			room.time += SUB
			c:sub(SUB)
		end
		expect(math.abs(h.x - 350) < 1 and math.abs(h.y - (Y - 32)) < 1, ("무영 섬: 높은 땅 위에 섰다(x %.0f · y %.0f)"):format(h.x, h.y))
		expect(not Physics.solidBox(sc, h.x, h.y), "땅 속에 끼지 않았다")
	end
	local Kitset2 = req("ReplicatedStorage/shared/lune/kitset")
	local seg = Kitset2.skill("rv_phantom").segs[1]
	expect(seg.still == true and not seg.walk, "동작 중에는 걷기 · 뛰던 기세로 옆으로 가지 않는다(still)")
end

-- ⑥ 섬영은 다른 스킬을 쓰는 중에도 쓴다(2026-10-31 사용자 "섬영 거의 그냥 쉽게 쓸수있어야해 지금 너무 선딜, 후딜이 길어" — 동작이 없는 기술 · anytime)
do
	local room, h, foe = setup(false)
	h.skills.rv_flurry = 20
	h.skills.rv_kill = 20
	Hero.recalc(h)
	local c = room.caster
	c:actor(h).out = { hits = {}, kills = {} }
	expect(c:begin(h, "rv_kill", 1, nil), "암살 연계를 쓰기 시작했다")
	for _ = 1, 3 do
		room.time += SUB
		c:sub(SUB)
	end
	expect(c:busy(h), "아직 동작 중이다")
	expect(c:begin(h, "rv_step", 1, nil), "그 사이에도 섬영이 나간다")
	local Kitset = req("ReplicatedStorage/shared/lune/kitset")
	expect(Kitset.skill("rv_step").instant and Kitset.skill("rv_step").anytime, "섬영 = 동작이 없는 기술 · 언제든")
	expect(not Kitset.skill("rv_cleave").anytime, "다른 스킬은 그대로 동작 중에는 못 쓴다")
end

-- ⑤ 표식의 상한(2026-11-26 다섯 → 2026-12-15 S772 사용자 "그냥 표식을 12개까지 쌓이게해 … 극딜버프에선 15개" — 공방 design/combat.js PASSIVE.rv_mark2.marks · KIT1.riven.core.eclipse · sim/room.luau Room:mark):
--  월식이 아니면 열둘까지(깊은 표식) · 월식 동안은 한 번에 둘씩 열다섯까지 · 월식이 끝나도 쌓인 것을 줄이지 않는다
do
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	local DEEP, ECLD = COMBAT.passive.rv_mark2.fx.marks, COMBAT.kit.riven.core.eclipse
	eq(DEEP, 12, "깊은 표식: 열둘까지(S772 — 그 전 셋)")
	eq(ECLD.cap, 15, "월식: 열다섯까지(S772 — 그 전 다섯)")
	local room, h, foe = setup(false)
	h.skills.rv_mark2 = 10
	Hero.recalc(h)
	for _ = 1, DEEP + 3 do
		room:mark(h, foe, { hits = {} })
	end
	eq(room:marksOf(h, foe), DEEP, "월식이 아니면 표식은 열둘까지")
	h.skills.rv_eclipse = 10
	Buffs.cast(h, "rv_eclipse", room.time)
	expect(Buffs.has(h, "rv_eclipse"), "월식이 걸렸다")
	room:mark(h, foe, { hits = {} })
	eq(room:marksOf(h, foe), DEEP + ECLD.add, "월식 동안은 한 번에 둘 — 열둘에서 열넷")
	for _ = 1, 4 do
		room:mark(h, foe, { hits = {} })
	end
	eq(room:marksOf(h, foe), ECLD.cap, "열다섯보다 많아지지 않는다")
	h.buffs = {}
	Buffs.init(h)
	room:mark(h, foe, { hits = {} })
	eq(room:marksOf(h, foe), ECLD.cap, "월식이 끝나도 쌓인 열다섯은 줄지 않는다")
end

-- ⑥ (2026-12-15 S772 — 사용자 "근데 지금 리븐표식이 계속 그대로있는데" → "버그 고치고"): 터뜨린 타의 잔영이 남긴 새 표식은 「이번에 새로 붙은 수」만 남는다.
--  그 전: 서버가 터뜨린 표식을 스킬이 끝난 뒤(caster leave)에 지우는데, 그 사이 Room:mark가 아직 남은 옛 표식 위에 더해 셈해 잔영 하나가 표식을 가득 되살렸다(화면에는 터져도 그대로)
do
	local DEEP = COMBAT.passive.rv_mark2.fx.marks
	COMBAT.kit.riven.toggle.chance = 100
	local room, h, foe = setup(true)
	h.skills.rv_mark2 = 10
	Hero.recalc(h)
	for _ = 1, DEEP + 2 do
		room:mark(h, foe, { hits = {} })
	end
	eq(room:marksOf(h, foe), DEEP, "섬영 전 표식 열둘")
	local told, dmg, toldN = step(room, h, foe)
	expect(dmg > 0, "섬영이 맞았다")
	expect(told, "터뜨린 타의 잔영이 새 표식을 남겨 화면에 알렸다")
	local n = room:marksOf(h, foe)
	expect(n >= 1 and n <= 2, ("터뜨린 뒤 남은 표식은 이번에 새로 붙은 것만 — %d(전에는 열둘이 그대로)"):format(n))
	eq(toldN, n, "화면에 알린 수 = 서버의 수")
end
