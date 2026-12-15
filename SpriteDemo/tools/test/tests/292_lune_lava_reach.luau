-- 용암 거인의 팔: 맞는 곳 = 손이 있는 팔 전체(2026-12-15 S776 — 세 방 모두) · 사냥터 몬스터를 한 번에 쓰러뜨려도 스킬 창의 「N번」만큼 숫자가 뜬다
--  사용자: "용암거인 몸통판정 지금 데미지 출력되는 위치로 바꾸라고 내갸몇번을 말했는데 아직도 사거리가 짧은경우에 저 끝에 실제 판정이 존재하냐 어?
--   오른쪽 이나 왼쪽 벽끝에 붙어야 사거리가 닿잖아 … 첫번째 스크린샷처럼 용암거인 손이 있는부분이 히트박스라고 제발"
--   · "계속 사냥터 몹을 잡으면 무영섬 3번의 데미지 출력만 나온다고"
--  그 전(잰 것): 팔의 상자(벽 −232 ~ 0점)는 칼질 · 범위 타(Room:mobsInBox)만 봤다 — 날아가는 것(sim/caster.luau의 shots)은 몸(116점)을 보스의 자리(벽)에 두고 재서
--   리퍼 회전 낫은 벽에서 200점 · 살라맨더 화염 해일은 140점 안에서만 맞았고, 대상에게 가는 스킬(급습 …)은 벽으로 순간이동했으며, 소환수는 벽까지 날아가 쳤다(리퍼에게서 240점 밖이면 아예 치지 않았다).
--  보는 것: ① 보통 몬스터에 붙어 서서 쓰면 맞는 공격 스킬(빈 방에서 잰 타가 있는 것)은 손끝 앞에 같은 거리로 서서 써도 팔에 맞는다
--   ② 소환 리퍼의 소환수: 리퍼가 손끝 앞에 서 있으면 팔을 치고, 칠 때 손 둘레에 있다(벽이 아니라)
--   ③ 무영 섬(9번에 나눠): 한 번에 쓰러지는 사냥터 몬스터에게도 숫자가 9개(쓰러뜨린 타의 줄 + 남은 타의 줄 — sim/caster.luau overkill) · 피해는 쓰러뜨린 타까지
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Kitset = req("ReplicatedStorage/shared/lune/kitset")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
local LavaGim = req("ReplicatedStorage/shared/lune/sim/lavagim")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local DT = 1 / 30

local STAGES = { "r3d5", "r3d6", "r3d7" } -- 첫 굴(오른쪽 벽 · 왼팔) · 둘째 굴(왼쪽 벽 · 오른팔) · 분화구(가운데 · 몸통)
local function lavaRoom(stage: number)
	local id = STAGES[stage]
	local room = Room.new(id .. "#wn7", SCENES.scenes[id], Random.new(7))
	return room, room.bosses[1]
end
local function newHero(class: string, skills)
	local h = Hero.new(701, class)
	Hero.setLevel(h, 190)
	for id, lv in skills do
		h.skills[id] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	if Kit.firing(h) then
		Kit.toggle(h)
	end
	return h
end
local function settle(room, m, heroes)
	for _ = 1, math.floor((LavaGim.spawnTime(m) + 0.4) / DT) do
		room:step(heroes, DT)
	end
end
-- 화면이 하듯 구간을 잇는다(누르고 있는 것은 가장 짧게 · 모으는 것은 끝까지 · 「때까지」는 그대로 둔다)
local function drive(room, heroes, h, id: string, maxT: number, keep)
	room.caster:begin(h, id, 1, {}, {})
	local t, sent = 0, false
	while t < maxT do
		h.invuln, h.hp = 99, h.maxHp
		if keep then
			keep()
		end
		room:step(heroes, DT)
		t += DT
		local a = room.caster.actors[h]
		local sk = a and a.skill
		if not sk and a and a.last and a.last.id == id and not sent and Kitset.skill(id).segs[a.last.i + 1] then
			-- 모으는 구간을 서버가 먼저 닫았다(다 모였다): 화면이 하듯 「뗐다」 = 다음 구간을 보낸다(시험 104의 Hand:step과 같다)
			sent = true
			room.caster:begin(h, id, a.last.i + 1, {}, {})
		elseif sk and sk.id == id then
			sent = false
			local seg, over = sk.s, false
			if seg.loop then
				over = sk.t >= seg.dur
			elseif seg.hold then
				over = sk.t >= (seg.min or 0.15)
			elseif seg.charge then
				local per, levels = Caster.chargeOf(h, seg)
				over = sk.t >= Caster.segTime(h.class, seg) + per * levels + 0.02
			elseif not seg.till then
				over = sk.t >= sk.need
			end
			if over and Kitset.skill(id).segs[sk.i + 1] then
				room.caster:begin(h, id, sk.i + 1, {}, {})
			end
		end
	end
end

-- 방마다: 맞는 상자 · 손끝(보스 쪽에서 가장 먼 팔 끝) · 서는 쪽 · 「손 둘레」(벽 · 몸의 한가운데가 아닌 곳)
local function layout(stage: number)
	local _, m = lavaRoom(stage)
	local part = m.def.story.gimmick.parts[stage]
	local box = part.box
	local L, R = m.x + box[1], m.x + box[2]
	local tip, dir, near
	if box[2] <= 0 then -- 왼팔: 벽에서 왼쪽으로 뻗는다 → 왼쪽에 서서 오른쪽을 본다
		tip, dir, near = L, 1, { L - 40, R - 60 }
	elseif box[1] >= 0 then -- 오른팔: 벽에서 오른쪽으로
		tip, dir, near = R, -1, { L + 60, R + 40 }
	else -- 몸통: 가운데 — 왼쪽에 서서
		tip, dir, near = L, 1, { L - 40, R + 40 }
	end
	eq(m.hitBox and m.hitBox[1], box[1], ("%s: 맞는 상자 = 그 방의 부위(%d ~ %d)"):format(STAGES[stage], box[1], box[2]))
	print(("  %s(%s): 보스 %d · 상자 %d ~ %d · 손끝 %d · 겨눌 자리 %d"):format(STAGES[stage], part.key or stage, m.x, L, R, tip, m.x + part.aim[1]))
	return { stage = stage, part = part, tip = tip, dir = dir, near = near, x = m.x }
end

for stage = 1, #STAGES do
	local P = layout(stage)
	-- ① 공격 스킬마다: 손끝 앞(빈 방에서 적이 서는 거리)에 서서 쓴다
	local tried, missed = 0, {}
	for class, def in CLASSES.classes do
		if def.tiers then
			for _, t in def.tiers do
				for _, s in t.skills do
					local c = COMBAT.cast[s.id]
					local prof = c and c.who == class and c.type ~= "move" and Caster.profile(s.id, 0)
					-- (월영 비수 = 비수를 꽂고 한 번 더 눌러야 벤다 — 한 번 쓰기로는 재지 않는다)
					if prof and prof.hits > 0 and not Kitset.skill(s.id).instant and s.id ~= "rv_smoke" then
						local room, m = lavaRoom(stage)
						local h = newHero(class, { [s.id] = s.max })
						local heroes = { [h.id] = h }
						settle(room, m, heroes)
						local at = c.at or 14
						h.x, h.y, h.dir = P.tip - at * P.dir, m.y, P.dir
						local hp0 = m.hp
						drive(room, heroes, h, s.id, 2.5, function()
							h.dir = P.dir
						end)
						tried += 1
						if not (m.hp < hp0) then
							table.insert(missed, ("%s %s(손끝에서 %d점)"):format(class, s.name, at))
						end
					end
				end
			end
		end
	end
	expect(tried >= 30, ("%s: 공격 스킬을 넉넉히 써 봤다(%d개)"):format(STAGES[stage], tried))
	eq(#missed, 0, STAGES[stage] .. ": 보통 몬스터에 붙어 서서 맞는 스킬은 손끝 앞에서 써도 맞는다 — 안 맞은 것: " .. table.concat(missed, " · "))
	print(("  ① %s: 손끝 앞에서 쓴 공격 스킬 %d개 — 안 맞은 것 %d개%s"):format(STAGES[stage], tried, #missed, if #missed > 0 then " (" .. table.concat(missed, " · ") .. ")" else ""))

	-- ② 소환 리퍼의 소환수
	do
		local room, m = lavaRoom(stage)
		local h = newHero("reaper", { rp_ghost = 20, rp_wisp2 = 20, rp_ghost2 = 20 })
		local heroes = { [h.id] = h }
		settle(room, m, heroes)
		local hx = P.tip - 20 * P.dir
		h.x, h.y, h.dir = hx, m.y, P.dir
		for _, id in { "rp_ghost", "rp_wisp2", "rp_ghost2" } do
			room:place(h, id, Hero.skillScale(h.skills[id], COMBAT.placed[id].max), { hits = {}, kills = {} }) -- (서버 skillOps.luau가 소환을 세우는 길)
		end
		local hp0 = m.hp
		local seen, near = 0, 0
		for _ = 1, math.floor(8 / DT) do
			h.invuln, h.hp, h.x, h.dir = 99, h.maxHp, hx, P.dir
			local before = m.hp
			room:step(heroes, DT)
			if m.hp < before then
				for _, p in room.placed or {} do
					if p.owner == h and p.def.atk and p.tg == m then
						seen += 1
						if p.x >= P.near[1] and p.x <= P.near[2] then
							near += 1
						end
					end
				end
			end
		end
		expect(m.hp < hp0, ("%s: 리퍼가 손끝 앞(보스에서 %d점)에 서 있어도 소환수가 친다(%d → %d)"):format(STAGES[stage], math.abs(P.x - hx), hp0, m.hp))
		expect(seen > 0 and near == seen, ("%s: 칠 때 소환수는 손 둘레(%d ~ %d)에 있다(%d번 중 %d번)"):format(STAGES[stage], P.near[1], P.near[2], seen, near))
		print(("  ② %s: 보스에서 %d점에 선 리퍼의 소환수 — %d → %d · 칠 때 손 둘레에 있던 것 %d/%d"):format(STAGES[stage], math.abs(P.x - hx), hp0, m.hp, near, seen))
	end
end

-- ③ 무영 섬으로 사냥터 몬스터를 한 번에
do
	local X, Y = 2000, 176
	local room, first = Caster.makeDry(X + 40, Y)
	local foes = { first }
	for k = 2, 3 do
		local mm = table.clone(first)
		mm.id, mm.x, mm.homeX = k, X + 40 + (k - 1) * 30, X + 40 + (k - 1) * 30
		room.mobs[k] = mm
		foes[k] = mm
	end
	local c = Caster.new(room)
	c.dry = true
	local h = newHero("riven", { rv_phantom = 30 })
	h.x, h.y, h.dir = X, Y, 1
	Buffs.cast(h, "rv_clone", 0)
	local entries = {}
	local strike = room.strike
	room.strike = function(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local dead, dealt = strike(self, who, mob, dmg, fromX, mates, out, extra, ...)
		local e = out and out.hits and out.hits[#out.hits]
		if e and e.mob == mob.id and not e.proc then
			table.insert(entries, e)
		end
		return dead, dealt
	end
	for _, mm in foes do
		mm.hp, mm.maxHp = 1, 1 -- (첫 타에 쓰러진다)
	end
	local function tick()
		room.time += 1 / 60
		c:sub(1 / 60)
	end
	c:dryCast(h, "rv_phantom", 0, tick)
	for _ = 1, 60 do
		tick()
	end
	local per = {}
	for _, e in entries do
		per[e.mob] = per[e.mob] or { n = 0, hits = 0, more = 0 }
		local q = per[e.mob]
		q.hits += 1
		q.n += #(e.lines or { e.dmg })
		if e.more then
			q.more += #e.more
			eq(#(e.moreCrits or {}), #e.more, "남은 타의 줄마다 크리티컬 표시(빈 번호 없이)")
		end
	end
	local want = math.floor(Caster.profile("rv_phantom", 0).hits + 0.5) * Caster.lines("rv_phantom")
	eq(want, 9, "무영 섬 = 스킬 창의 「9번에 나눠」")
	local mobs, shown = 0, {}
	for id, q in per do
		mobs += 1
		table.insert(shown, tostring(q.n + q.more))
		eq(q.hits, 1, ("몬스터 %d: 첫 타에 쓰러져 맞은 타는 하나"):format(id))
		eq(q.n + q.more, want, ("몬스터 %d: 뜨는 숫자 = 쓰러뜨린 타의 줄 %d + 남은 타의 줄 %d = %d"):format(id, q.n, q.more, want))
	end
	expect(mobs >= 2, ("무영 섬이 지나간 사냥터 몬스터 %d마리"):format(mobs))
	print(("  ③ 무영 섬: 한 번에 쓰러진 사냥터 몬스터 %d마리 — 마리마다 숫자 %s개(스킬 창 %d번)"):format(mobs, table.concat(shown, " · "), want))
end
