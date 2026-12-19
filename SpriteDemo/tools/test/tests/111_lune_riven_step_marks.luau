-- 「달의 계승자」 — 리븐의 표식 · 스미는 독 · 섬영(2026-12-15 S774 사용자 "표식을 … 그냥 각개로 생기자마자 터지는방식으로하자" → "1개로 픽스하고 게임에 넣자그럼":
--  sim/room.luau Room:mark · popMark · poisoned · kitAfter, sim/caster.luau enter · follow, kits/riven.luau flash).
--  보는 것(S774): ① 표식은 쌓이지 않고 POP_AT초 뒤 하나씩 터진다 — 그 타 피해의 core.pop(90% — S788 · 그 전 85%) · 같은 적에 여럿이어도 줄 없이 각자 0.14초 뒤(S789 — 전에는 0.06초 차례) · 월식 동안에도 하나
--   ② 스미는 독: 리븐이 맞힌 적이 poisonT초 중독(맞은 기록에 psn) · 깊은 표식 = 중독된 적에게서 터지는 표식 + · 표식 공명 = 둘레의 중독된 적도 맞는다
--   ③ 섬영: 중독된 적을 베면 다시 쓰기가 바로 돌아온다 · 같은 적은 3초 · 중독된 적이 없으면 되돌리지 않는다 · 등 뒤로 순간이동 · 연계 시계 ④ 월식: 섬영을 늘 되돌린다
--  아래 줄들은 S774 전(연막 순보 · 표식을 터뜨리던 때)의 머리말:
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
	h.skills = { rv_step = 10, rv_mark = 10, rv_star = 10, rv_poison = 10 }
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

-- 때가 된 「조금 뒤의 타」(Room:later — 표식이 터지는 것)를 푼다(Room:step의 그 자리와 같다). 돌려주는 것: 그 타들의 맞은 기록
local function drain(room)
	local res = { hits = {}, kills = {} }
	if room.laters then
		for i = #room.laters, 1, -1 do
			local job = room.laters[i]
			if room.time >= job.at then
				table.remove(room.laters, i)
				job.fn(res)
			end
		end
	end
	return res
end
local function sumOf(hits, mobId: number, kind: string?): number
	local s = 0
	for _, e in hits do
		if e.mob == mobId and (kind == nil or e.proc == kind) then
			s += e.dmg
		end
	end
	return s
end

-- ① 표식은 쌓이지 않고 곧 하나씩 터진다(S774) — 그 타 피해의 core.pop(표식 Lv.10 = 100%)
do
	COMBAT.kit.riven.toggle.chance = 0
	local CORE = COMBAT.kit.riven.core
	eq(CORE.pop, 0.9, "표식이 터질 때 = 그 타 피해의 90%(LUNE_PLAN S774의 85% → S788 사용자 \"리븐 살짝 버프해  표식데미지 조금만올려서\" 90%)")
	expect(CORE.crit == nil and CORE.eclipse == nil, "표식의 크리티컬 확률 + · 월식의 표식 둘은 없다")
	local room, h, foe = setup(false)
	local c = room.caster
	local a = c:actor(h)
	a.out = { hits = {}, kills = {} }
	expect(c:begin(h, "rv_step", 1, nil), "섬영 구간 1")
	for _ = 1, 8 do -- (0.13초 — 섬영의 베기는 맞았고 표식은 아직 터지지 않았다: 맞은 때 + 0.14초)
		room.time += SUB
		c:sub(SUB)
	end
	local hit, told = 0, nil
	for _, e in a.out.hits do
		if e.mob == foe.id and not e.proc then
			hit += e.dmg
		end
		if e.mob == foe.id and e.mark then
			told = e.markN
		end
	end
	expect(hit > 0, "섬영의 베기가 맞았다")
	eq(told, 1, "맞은 기록에 표식 하나를 알렸다(화면 hitLink가 초승달 하나)")
	eq(room:marksOf(h, foe), 0, "표식은 쌓이지 않는다")
	eq(sumOf(drain(room).hits, foe.id, "pop"), 0, "0.14초 전에는 터지지 않는다")
	room.time += 0.2
	local pop = sumOf(drain(room).hits, foe.id, "pop")
	expect(math.abs(pop / hit - CORE.pop) < 0.02, ("0.14초 뒤 터진다 — 그 타의 %.1f%%(%.0f / %.0f)"):format(pop / hit * 100, pop, hit))
	-- 같은 적에 둘: 줄을 서지 않고 둘 다 0.14초 뒤(2026-12-16 S789 — 전에는 0.06초씩 차례라 보스전에서 수십 초 밀렸다)
	local r2, h2, foe2 = setup(false)
	r2:mark(h2, foe2, { hits = {} }, 100)
	r2:mark(h2, foe2, { hits = {} }, 100)
	r2.time += 0.13
	eq(#drain(r2).hits, 0, "0.13초에는 아직 둘 다 안 터진다")
	r2.time += 0.02
	eq(#drain(r2).hits, 2, "0.15초에 둘 다 터진다(차례 없음)")
	-- 한 적에 초당 40개(줄의 한도였던 16.7개를 넘게) 3초 동안: 어느 것도 0.14초보다 늦지 않다 · 하나도 빠지지 않는다
	local rf, hf, foef = setup(false)
	foef.hp, foef.maxHp = 1e15, 1e15
	local put, got, late = 0, 0, 0
	for _ = 1, 120 do
		rf:mark(hf, foef, { hits = {} }, 1)
		put += 1
		rf.time += 0.025
		local n = #drain(rf).hits
		got += n
		late = math.max(late, put - got - 6) -- (0.14초 안의 것 = 0.14 / 0.025 = 5.6개까지는 아직 터지지 않은 게 맞다)
	end
	eq(late, 0, "초당 40개여도 밀리지 않는다(아직 안 터진 것은 0.14초 안의 것뿐)")
	rf.time += 0.2
	got += #drain(rf).hits
	eq(got, put, ("초당 40개 · 3초: 붙은 %d개가 모두 터졌다"):format(put))
	-- 월식 동안에도 하나(S774 사용자 "1개로 픽스하고")
	local r3, h3, foe3 = setup(false)
	h3.skills.rv_eclipse = 10
	Hero.recalc(h3)
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	Buffs.cast(h3, "rv_eclipse", r3.time)
	expect(Buffs.has(h3, "rv_eclipse"), "월식이 걸렸다")
	local out3 = { hits = { { mob = foe3.id } } }
	r3:mark(h3, foe3, out3, 100)
	eq(out3.hits[1].markN, 1, "월식 동안에도 표식 하나")
	r3.time += 0.5
	eq(#drain(r3).hits, 1, "월식 동안에도 터지는 것은 하나")
	-- 표식 Lv.1 = 70%
	local r4, h4, foe4 = setup(false)
	h4.skills.rv_mark = 1
	Hero.recalc(h4)
	local r5, h5, foe5 = setup(false)
	r4:mark(h4, foe4, { hits = {} }, 1000)
	r5:mark(h5, foe5, { hits = {} }, 1000)
	r4.time += 0.2
	r5.time += 0.2
	local lo, hi = sumOf(drain(r4).hits, foe4.id), sumOf(drain(r5).hits, foe5.id)
	expect(math.abs(lo / hi - 0.7) < 0.02, ("표식 Lv.1은 Lv.10의 70%%(%.0f / %.0f)"):format(lo, hi))
end

-- ② 스미는 독: 리븐이 맞힌 적이 중독 · 깊은 표식 · 표식 공명
do
	local POISON = COMBAT.passive.rv_poison.fx
	local room, h, foe = setup(false)
	expect(not room:poisoned(h, foe), "맞히기 전에는 중독이 아니다")
	local c = room.caster
	local a = c:actor(h)
	a.out = { hits = {}, kills = {} }
	expect(c:begin(h, "rv_step", 1, nil), "섬영")
	for _ = 1, 30 do
		room.time += SUB
		c:sub(SUB)
	end
	expect(room:poisoned(h, foe), "섬영에 맞은 적은 중독")
	local psn = nil
	for _, e in a.out.hits do
		if e.mob == foe.id and e.psn then
			psn = e.psn
		end
	end
	eq(psn, POISON.poisonT, "맞은 기록에 중독의 초(psn)를 알렸다")
	room.time += POISON.poisonT + 0.1
	expect(not room:poisoned(h, foe), "poisonT초가 지나면 풀린다")
	-- 배우지 않았으면 중독되지 않는다
	local r2, h2, foe2 = setup(false)
	h2.skills.rv_poison = nil
	Hero.recalc(h2)
	r2.caster:actor(h2).out = { hits = {}, kills = {} }
	r2.caster:begin(h2, "rv_step", 1, nil)
	for _ = 1, 30 do
		r2.time += SUB
		r2.caster:sub(SUB)
	end
	expect(not r2:poisoned(h2, foe2), "스미는 독을 배우지 않았으면 중독되지 않는다")
	-- 깊은 표식: 중독된 적에게서 터지는 표식 +deep
	local r3, h3, foe3 = setup(false)
	h3.skills.rv_mark2 = 10
	Hero.recalc(h3)
	r3:mark(h3, foe3, { hits = {} }, 1000)
	r3.time += 0.2
	local plain = sumOf(drain(r3).hits, foe3.id)
	foe3.poison = { [h3.id] = r3.time + 8 }
	r3:mark(h3, foe3, { hits = {} }, 1000)
	r3.time += 0.2
	local deep = sumOf(drain(r3).hits, foe3.id)
	expect(math.abs(deep / plain - (1 + COMBAT.passive.rv_mark2.fx.deep)) < 0.02, ("깊은 표식: 중독된 적에게서 %.2f배(%.0f / %.0f)"):format(deep / plain, deep, plain))
	-- 표식 공명: 둘레 90의 중독된 적도 resonShare — 중독되지 않은 적은 맞지 않는다
	local r4, h4, foe4 = setup(false)
	h4.skills.rv_venom = 10
	Hero.recalc(h4)
	local near, far = r4.mobs[2], r4.mobs[3]
	expect(near ~= nil and far ~= nil, "사냥터에 졸개가 셋 넘게 있다")
	for _, m in { near, far } do
		m.state, m.a, m.b, m.y = "idle", 0, 9000, Y
		m.hp, m.maxHp = 1e12, 1e12
	end
	near.x, far.x = foe4.x + 50, foe4.x - 40
	near.poison = { [h4.id] = r4.time + 8 }
	r4:mark(h4, foe4, { hits = {} }, 1000)
	r4.time += 0.2
	local res = drain(r4)
	local main, side = sumOf(res.hits, foe4.id, "pop"), sumOf(res.hits, near.id, "reson")
	expect(side > 0 and math.abs(side / main - COMBAT.passive.rv_venom.fx.resonShare) < 0.02, ("표식 공명: 둘레의 중독된 적이 %.0f%%(%.0f / %.0f)"):format(side / main * 100, side, main))
	eq(sumOf(res.hits, far.id), 0, "표식 공명: 중독되지 않은 적은 맞지 않는다")
end

-- ③ 섬영: 중독된 적을 베면 다시 쓰기를 되돌린다 · 같은 적은 3초 · 등 뒤로 순간이동 · 연계(그림자 일격)
do
	local room, h, foe = setup(false)
	h.skills.rv_back = 10
	Hero.recalc(h)
	foe.poison = { [h.id] = room.time + 8 }
	h.cds.rv_step = room.time + 3 -- (세계 world.luau가 쓴 순간 적는 것 — 여기서는 손으로)
	step(room, h, foe)
	eq(h.cds.rv_step, nil, "중독된 적을 베면 섬영의 다시 쓰기가 바로 돌아온다")
	expect(h.x > foe.x, ("적의 등 뒤로 순간이동했다(나 %.0f · 적 %.0f)"):format(h.x, foe.x))
	eq(h.dir, -1, "돌아서서 적을 본다")
	expect((h.pass.link or -1) > room.time - 0.5, "그림자 일격: 순간이동한 뒤 연계 시계가 켜졌다(순간이동한 때 + 1초 — 시험은 그 뒤 1초를 돌렸다)")
	-- 같은 적에게 곧바로 다시: 3초 안이면 되돌리지 않는다
	h.cds.rv_step = room.time + 3
	step(room, h, foe)
	expect(h.cds.rv_step ~= nil, "같은 적은 3초 안에 다시 베어도 다시 쓰기를 되돌리지 않는다")
	-- 중독된 적이 없으면 되돌리지 않는다
	local room2, h2, foe2 = setup(false)
	h2.cds.rv_step = room2.time + 3
	local _, dmg = step(room2, h2, foe2)
	expect(dmg > 0, "중독된 적이 없어도 가까운 적에게 가서 벤다")
	expect(h2.cds.rv_step ~= nil, "중독되지 않은 적을 벴으면 다시 쓰기 그대로")
end

-- ④ 섬영은 다시 쓰기가 없다(2026-12-19 S804q 사용자 「섬영은 쿨이 없어야하고 / 그래야 캔슬로쓰지」 — 그 전: 월식 동안만 다시 쓰기 없이 이어 썼다)
do
	local CAST = req("ReplicatedStorage/shared/lune/data/combat.generated").cast
	eq(CAST.rv_step.cd, 0, "섬영: 다시 쓰기 없음")
	eq(CAST.rv_step.cdTime, 0, "섬영: 다시 쓰기가 없어 한 번의 피해에 다시 쓰기 몫이 들지 않는다")
	eq(req("ReplicatedStorage/shared/lune/kitset").skill("rv_step").lock, 0.3, "섬영 뒤 0.3초는 다른 기술을 시작하지 않는다(lock)")
end

-- ⑤ 암살 연계: 등 뒤로 순간이동해 돌아선다 · 무영 섬: 앞으로 내달려 적을 지나간 곳에서 멈춘다(2026-10-31 사용자 "왔다 갔다 하는거아니고 그냥 지나가면서 베는형식으로")
do
	for _, id in { "rv_kill", "rv_phantom" } do
		local room, h, foe = setup(false)
		h.skills[id] = 20
		Hero.recalc(h)
		if id == "rv_kill" then
			h.x = X - 30 -- (적은 앞 90 — 찌르는 거리 64 + 몸 반폭 밖 · 찾는 거리 100 안 · S804q)
		end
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
		expect(90 > 64 + hw, ("위의 90도트는 닿지 않는 거리다(닿는 거리 %.0f)"):format(64 + hw))
		foe.x = X + 30
		local c = room.caster
		c:actor(h).out = { hits = {}, kills = {} }
		for n = 1, 3 do
			if n > 1 then
				for _ = 1, 100 do -- (S804q: 1타 뒤 2타를 기다리는 1초 동안은 1타를 다시 받지 않는다 — 그 시간을 흘린다)
					room.time += SUB
					c:sub(SUB)
				end
			end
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
	-- 2026-12-19 S804q: 다시 쓰기가 없어져 찌르기 위에 겹쳐 쓰면 DPS가 두 배 — 타가 나가는 동안은 받지 않고, 타가 모두 나간 뒤(끊는 자리 · cutBy)에만 받아 남은 동작을 끊는다
	expect(not c:begin(h, "rv_step", 1, nil), "찌르기가 나가는 동안에는 섬영을 받지 않는다(겹쳐 쓰지 않는다)")
	local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
	local a = c:actor(h)
	for _ = 1, 120 do
		if not a.skill or Caster.hitsOut(a.skill.s, a.skill.i, a.skill.t) then
			break
		end
		room.time += SUB
		c:sub(SUB)
	end
	expect(a.skill ~= nil and a.skill.i == 1 and not a.skill.done, "1타의 찌르기가 모두 나갔고 아직 거두는 동작 중이다")
	expect(c:begin(h, "rv_step", 1, nil), "찌르기가 모두 나간 뒤에는 섬영이 나간다")
	expect(a.skill == nil and a.last and a.last.id == "rv_kill" and a.last.i == 1, "섬영이 1타의 남은 동작을 끊었다")
	expect(not c:begin(h, "rv_kill", 2, nil), "섬영 뒤 0.3초(lock) 안에는 2타를 받지 않는다")
	expect(not c:begin(h, "rv_step", 1, nil), "lock 안에는 섬영도 다시 받지 않는다")
	expect(not c:begin(h, "rv_kill", 1, nil), "2타를 기다리는 동안은 1타를 다시 받지 않는다")
	for _ = 1, 20 do -- 0.33초
		room.time += SUB
		c:sub(SUB)
	end
	expect(c:begin(h, "rv_kill", 2, nil), "lock이 지나면 1초 안의 2타를 받는다")
	room, h, foe = setup(false)
	h.skills.rv_kill = 20
	Hero.recalc(h)
	c = room.caster
	c:actor(h).out = { hits = {}, kills = {} }
	expect(c:begin(h, "rv_kill", 1, nil), "암살 연계 다시")
	for _ = 1, 150 do -- 2.5초: 1타가 끝나고 2타를 기다리는 1초도 지났다
		room.time += SUB
		c:sub(SUB)
	end
	expect(not c:begin(h, "rv_kill", 2, nil), "1초가 지나면 2타는 사라진다")
	expect(c:begin(h, "rv_kill", 1, nil), "그다음 누르면 다시 1타")
	-- 화면이 기다림을 끝낸 때(끝난 뒤 1초)에 보낸 1타를 서버가 받는다(S804q 점검 — 그 전에는 끝난 뒤 1.8초까지 버렸다)
	room, h, foe = setup(false)
	h.skills.rv_kill = 20
	Hero.recalc(h)
	c = room.caster
	local a2 = c:actor(h)
	a2.out = { hits = {}, kills = {} }
	expect(c:begin(h, "rv_kill", 1, nil), "암살 연계 다시(끝난 때를 잰다)")
	local doneAt = nil
	for _ = 1, 300 do
		room.time += SUB
		c:sub(SUB)
		if not doneAt and a2.skill and a2.skill.done then
			doneAt = room.time
		end
		if doneAt and room.time - doneAt >= 1.0 then
			break
		end
	end
	expect(doneAt ~= nil, "1타가 제 시간을 다 썼다")
	expect(c:begin(h, "rv_kill", 1, nil), "끝난 뒤 1초(화면의 기다림이 끝난 때)에 누른 1타를 받는다")
	local Kitset = req("ReplicatedStorage/shared/lune/kitset")
	expect(Kitset.skill("rv_step").instant and Kitset.skill("rv_step").anytime, "섬영 = 동작이 없는 기술 · 언제든")
	expect(not Kitset.skill("rv_cleave").anytime, "다른 스킬은 그대로 동작 중에는 못 쓴다")
end


-- ⑦ 표식이 터지는 그림의 자리(2026-12-15 S775 사용자 "너무 표식 터지는 이펙트가 겹쳐서 출력되는데? 위치가 좀 산발적이거나해야지"):
--  같은 적에서 연달아 터지면 자리가 다르고(바로 앞의 것과 16점 넘게 떨어진다) · 몸 둘레 안 · 좌우를 번갈아.
--  숫자는 흩어지지 않는다 — o.land()를 자리 없이 불러 머리 위의 줄에 뜬다(사용자 "이펙트가 따로뜨라고했지 … 데미지는 왜 여기저기서 출력되는거야" — 처음 S775는 숫자도 터진 자리에 띄웠다)
do
	local Riven = req("ReplicatedStorage/shared/lune/kits/riven")
	local plays, lands = {}, {}
	local g = {
		rnd = function() return 0.5 end,
		has = function() return false end,
		play = function(who, clip, x, y, dir) table.insert(plays, { who = who, x = x, y = y, dir = dir }) end,
	}
	local m = { x = 300, y = 176, h = 0, def = { body = { 20, 24 } } }
	for _ = 1, 8 do
		Riven.procs.pop(g, m, { land = function(...) table.insert(lands, select("#", ...)) end })
	end
	eq(#plays, 8, "터질 때마다 그림 하나")
	eq(#lands, 8, "터질 때마다 숫자 하나")
	local cy = m.y - 24 / 2
	for i, p in plays do
		expect(p.who == "pfx_rv_burst3", "월식이 아니면 작은 그림")
		expect(math.abs(p.x - m.x) <= 16 and math.abs(p.y - cy) <= 14, ("%d번째: 몸 둘레 안 (%d, %d)"):format(i, p.x - m.x, p.y - cy))
		eq(lands[i], 0, i .. "번째: 숫자는 자리 없이(머리 위의 줄)")
		if i > 1 then
			local q = plays[i - 1]
			expect(math.sqrt((p.x - q.x) ^ 2 + (p.y - q.y) ^ 2) > 16, ("%d번째: 바로 앞의 것과 떨어진 자리(%d, %d → %d, %d)"):format(i, q.x, q.y, p.x, p.y))
			expect(p.dir ~= q.dir, i .. "번째: 좌우를 번갈아")
		end
	end
	g.has = function(id) return id == "rv_eclipse" end
	Riven.procs.pop(g, m, { land = function() end })
	eq(plays[#plays].who, "pfx_rv_burst5", "월식 동안은 큰 그림")
end
