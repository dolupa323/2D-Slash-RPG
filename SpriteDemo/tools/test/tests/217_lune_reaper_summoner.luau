-- 「달의 계승자」 — 소환 리퍼(2026-12-01 사용자: "사신화 자체를 삭제하고 공격해서 … 망령을 소환하는거지 전직 차수가 올라갈수록 강한 소환수를 … 총 4차까지 완료하면 4마리의 소환수" ·
--  "리퍼가 쓰러져도 남아있어야지 … 맵을 옮겨도 따라와야지 … 소환하는스킬을 소환수마다 다르게 둬야지" · "소환수는 공격을 따라치는게 아니라 각각 각자의 공격이 있고 각자의 dps 가 있는거야 …
--  얘네가 플레이어 주변을떠도는게 아니라 훨씬 넓은영역을 커버하는거야 메이플스토리에 레테라는 직업과 같아" · "소환수 50퍼" · "그냥 게이지 자체를 없애자 그냥 소환하고 공격하고").
--  보는 것(서버 sim/kit.luau · sim/room.luau · sim/passives.luau · 공방 design/combat.js PLACED · PASSIVE · KIT1.reaper):
--  ① 게이지 · 사신화가 없다 ② 소환수 넷을 저마다 따로 부른다 · 지속(넋의 그릇) ③ 서로 다른 적을 맡아 흩어진다 ④ 「지목」을 켜 두면 리퍼가 마지막으로 친 적을 모두가 먼저
--  ⑤ 저마다의 공격(눈빛 탄 한 적 · 관통 줄 위 모두 · 초승달 앞 · 쌍고리 둘레) ⑥ 군주의 호령 ⑦ 주인이 쓰러져도 남는다(그동안은 치지 않는다) ⑧ 맵을 옮겨도 따라온다 ⑨ 망령의 맹세 · 군단 각성
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
COMBAT.rules.critChance = 0
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local Kit = req("ReplicatedStorage/shared/lune/sim/kit")
local Passives = req("ReplicatedStorage/shared/lune/sim/passives")
local X, Y = 1400, 176
local SUB = 1 / 30
local SUMS = { "rp_form", "rp_wisp2", "rp_ghost", "rp_ghost2" }

local function arena(skills)
	local room = Room.new("hunt", SCENES.scenes.hunt, Random.new(7))
	local h = Hero.new(1, "reaper")
	h.level, h.job = 150, 4
	for id, lv in skills do
		h.skills[id] = lv
	end
	Hero.recalc(h)
	h.hp = h.maxHp
	h.x, h.y, h.dir = X, Y, 1
	for i, mob in room.mobs do
		mob.state, mob.t = "idle", 0
		mob.a, mob.b = 0, 9000
		mob.y = Y
		mob.x = 5000 + i * 30 -- (멀리 — 시험마다 쓸 것만 끌어온다)
		mob.hp, mob.maxHp = 1e12, 1e12
	end
	return room, h
end
local ALL = { rp_soul = 10, rp_form = 10, rp_wisp2 = 10, rp_ghost = 10, rp_ghost2 = 10 }
local function summonAll(room, h)
	for _, id in SUMS do
		expect(room:place(h, id, 1, { hits = {}, kills = {} }) ~= nil, id .. "을 부른다")
	end
end
local function mine(room, h)
	local out = {}
	for _, p in room.placed or {} do
		if p.owner == h and p.def.atk then
			out[p.skill] = p
		end
	end
	return out
end
-- dt초 동안 돌리며 소환수의 타를 모은다: { [스킬] = { n = 타수, mobs = { [졸개 id] = 타수 }, dmg = 합 } }
local function run(room, h, secs: number)
	local got = {}
	for _ = 1, math.floor(secs / SUB) do
		h.invuln = 5
		for _, e in room:step({ h }, SUB) do
			if e.type == "kit" and e.result then
				for _, hit in e.result.hits do
					if hit.proc == "summon" and hit.sum then
						local g = got[hit.sum] or { n = 0, mobs = {}, dmg = 0, main = 0 }
						got[hit.sum] = g
						g.n += 1
						g.dmg += hit.dmg or hit.amount or 0
						g.mobs[hit.mob] = (g.mobs[hit.mob] or 0) + 1
						if hit.main then
							g.main += 1
						end
					end
				end
			end
		end
	end
	return got
end

-- ① 게이지 · 사신화가 없다 · 소환수 넷의 자료
do
	local _, h = arena(ALL)
	expect(COMBAT.kit.reaper.core.gauge == nil and COMBAT.buffs.rp_form == nil, "사신 게이지 · 사신화(버프)가 설계에 없다")
	expect(not Kit.formed(h) and not Kit.formReady(h) and not Kit.gainGauge(h, "hit") and not Kit.noCd(h, "mob"), "게이지가 차지 않고 사신화도 없다")
	for _, id in SUMS do
		local d = COMBAT.placed[id]
		expect(d ~= nil and d.kind == "roam" and d.atk ~= nil and d.cast == "instant" and d.who == "reaper", id .. " = 스스로 떠도는 소환수(누르면 바로)")
		expect(d.sight >= 400 and d.leash > d.sight, id .. ": 넓게 찾는다(sight 400 이상 · leash는 그보다 멀다)")
		expect((d.cost or 0) == 0 and d.cd == 0, id .. ": 드는 것 · 다시 쓰기가 없다(그냥 부른다)")
	end
	eq(COMBAT.placed.rp_form.job, 1, "두건 쓴 눈 = 1차")
	eq(COMBAT.placed.rp_wisp2.job, 2, "외눈 까마귀 = 2차")
	eq(COMBAT.placed.rp_ghost.job, 3, "망령 기사 = 3차")
	eq(COMBAT.placed.rp_ghost2.job, 4, "망령 군주 = 4차")
end

-- ② 넷을 저마다 따로 부른다 · 같은 것을 다시 부르면 하나로(새것) · 지속에 넋의 그릇
do
	local room, h = arena(ALL)
	room:place(h, "rp_form", 1, { hits = {}, kills = {} })
	eq(Kit.sumN(h), 1, "하나를 부르면 하나")
	summonAll(room, h)
	eq(Kit.sumN(h), 4, "넷을 다 부르면 넷")
	local n = 0
	for _ in mine(room, h) do
		n += 1
	end
	eq(n, 4, "방에 넷(같은 것은 하나만)")
	local p = mine(room, h).rp_form
	expect(math.abs((p.till - room.time) - COMBAT.placed.rp_form.life) < 1e-6, "지속 = 설계의 120초")
	local room2, h2 = arena({ rp_soul = 10, rp_form = 10, rp_soul2 = 10 })
	room2:place(h2, "rp_form", 1, { hits = {}, kills = {} })
	local p2 = mine(room2, h2).rp_form
	expect(math.abs((p2.till - room2.time) - COMBAT.placed.rp_form.life * (1 + COMBAT.passive.rp_soul2.fx.sumLife)) < 1e-6, "넋의 그릇(마스터): 지속 +30%")
	local view = Kit.sumsView(h)
	expect(view.rp_form ~= nil and view.rp_wisp2 ~= nil and view.rp_ghost ~= nil and view.rp_ghost2 ~= nil, "화면에 알리는 표에 넷")
end

-- ③ 서로 다른 적을 맡아 흩어진다(적 넷 — 넷이 한 적에 몰리지 않는다)
do
	local room, h = arena(ALL)
	for i = 1, 4 do
		room.mobs[i].x = X + 60 + i * 70
	end
	summonAll(room, h)
	run(room, h, 3)
	local seen, n = {}, 0
	for _, p in mine(room, h) do
		expect(p.tg ~= nil, p.skill .. ": 맡은 적이 있다")
		if p.tg and not seen[p.tg] then
			seen[p.tg] = true
			n += 1
		end
	end
	eq(n, 4, "소환수 넷이 서로 다른 적 넷을 맡는다")
end

-- ④ 「지목」(사출기)을 켜 두면 리퍼가 마지막으로 친 적을 모두가 먼저 · 끄면 다시 흩어진다
do
	local skills = table.clone(ALL)
	skills.rp_wisp = 10
	local room, h = arena(skills)
	for i = 1, 4 do
		room.mobs[i].x = X + 60 + i * 70
	end
	summonAll(room, h)
	h.kit.on = true
	h.kit.mark = room.mobs[3]
	run(room, h, 4)
	for _, p in mine(room, h) do
		expect(p.tg == room.mobs[3], p.skill .. ": 지목된 적을 노린다")
	end
	expect(Kit.focus(h) > 1, "지목된 적에게 소환수의 데미지 +")
	h.kit.on = false
	for _, p in mine(room, h) do
		p.tg = nil
	end
	run(room, h, 3)
	local seen, n = {}, 0
	for _, p in mine(room, h) do
		if p.tg and not seen[p.tg] then
			seen[p.tg] = true
			n += 1
		end
	end
	expect(n >= 3, "지목을 끄면 다시 흩어진다(서로 다른 적 셋 넘게 — " .. n .. ")")
end

-- ⑤ 저마다의 공격: 눈빛 탄 = 한 적 · 관통 찌르기 = 줄 위의 적 모두 · 쌍고리 파동 = 둘레의 적 모두 · 치는 사이 = 설계의 every
do
	-- 눈: 한 적만(곁에 다른 적이 있어도)
	local room, h = arena({ rp_soul = 10, rp_form = 10 })
	room.mobs[1].x, room.mobs[2].x = X + 200, X + 210
	room:place(h, "rp_form", 1, { hits = {}, kills = {} })
	local got = run(room, h, 14).rp_form
	expect(got ~= nil and got.n >= 8, "두건 쓴 눈이 스스로 찾아가 친다(14초에 여덟 번 넘게 — " .. tostring(got and got.n) .. ")")
	local kinds = 0
	for _ in got.mobs do
		kinds += 1
	end
	eq(kinds, 1, "눈빛 탄은 맡은 한 적만")
	expect(got.n <= math.ceil(14 / COMBAT.placed.rp_form.every) + 1, "치는 사이는 every(1.15초)보다 잦지 않다")
	-- 까마귀: 줄 위의 적 셋을 한 번에
	local room2, h2 = arena({ rp_soul = 10, rp_wisp2 = 10 })
	for i = 1, 3 do
		room2.mobs[i].x = X + 200 + i * 40
	end
	room2:place(h2, "rp_wisp2", 1, { hits = {}, kills = {} })
	local g2 = run(room2, h2, 10).rp_wisp2
	expect(g2 ~= nil and g2.n > g2.main and g2.main >= 3, "관통 찌르기: 한 번에 줄 위의 여러 적(타 " .. tostring(g2 and g2.n) .. " · 번 " .. tostring(g2 and g2.main) .. ")")
	-- 군주: 둘레 wide 안의 적 둘 · 밖의 적은 맞지 않는다
	local room3, h3 = arena({ rp_soul = 10, rp_ghost2 = 10 })
	room3.mobs[1].x, room3.mobs[2].x = X + 200, X + 200 + COMBAT.placed.rp_ghost2.wide - 10
	room3:place(h3, "rp_ghost2", 1, { hits = {}, kills = {} })
	local g3 = run(room3, h3, 12).rp_ghost2
	expect(g3 ~= nil and (g3.mobs[room3.mobs[1].id] or 0) >= 2 and (g3.mobs[room3.mobs[2].id] or 0) >= 2, "쌍고리 파동: 둘레의 두 적이 함께 맞는다")
	-- 기사: 앞 reach 안의 적
	local room4, h4 = arena({ rp_soul = 10, rp_ghost = 10 })
	room4.mobs[1].x = X + 200
	room4:place(h4, "rp_ghost", 1, { hits = {}, kills = {} })
	local g4 = run(room4, h4, 12).rp_ghost
	expect(g4 ~= nil and g4.n >= 4, "망령 기사가 스스로 찾아가 벤다")
end

-- ⑥ 군주의 호령: 망령 군주가 나와 있는 동안 다른 소환수가 더 자주 친다 · 소환수의 데미지 = 망령 지배 + 망령 숙련
do
	local function knightHits(skills, withLord: boolean): number
		local room, h = arena(skills)
		room.mobs[1].x = X + 200
		room:place(h, "rp_ghost", 1, { hits = {}, kills = {} })
		if withLord then
			room:place(h, "rp_ghost2", 1, { hits = {}, kills = {} })
		end
		local g = run(room, h, 40).rp_ghost
		return if g then g.main else 0
	end
	local base = knightHits({ rp_soul = 10, rp_ghost = 10, rp_ghost2 = 10 }, true)
	local fast = knightHits({ rp_soul = 10, rp_ghost = 10, rp_ghost2 = 10, rp_wisp4 = 10 }, true)
	expect(fast > base, "군주의 호령을 배우면 기사가 더 자주 친다(" .. base .. " → " .. fast .. ")")
	local _, h = arena({ rp_soul = 10 })
	expect(math.abs(Kit.sumDmg(h) - (1 + COMBAT.kit.reaper.core.sumDmg)) < 1e-6, "망령 지배(마스터): 소환수의 데미지 +20%")
	h.skills.rp_wisp3 = 10
	expect(math.abs(Kit.sumDmg(h) - (1 + COMBAT.kit.reaper.core.sumDmg + COMBAT.passive.rp_wisp3.fx.sumDmg)) < 1e-6, "망령 숙련(마스터): +20% 더")
end

-- ⑦ 주인이 쓰러져도 남는다(그동안은 치지 않는다) → 일어나면 다시 친다
do
	local room, h = arena(ALL)
	room.mobs[1].x = X + 150
	summonAll(room, h)
	run(room, h, 4)
	h.alive = false
	local dead = run(room, h, 6)
	local n = 0
	for _ in mine(room, h) do
		n += 1
	end
	eq(n, 4, "리퍼가 쓰러져도 소환수 넷이 남아 있다")
	expect(next(dead) == nil, "쓰러져 있는 동안은 치지 않는다")
	eq(Kit.sumN(h), 4, "쓰러져 있어도 넷으로 센다")
	h.alive = true
	local again = run(room, h, 6)
	expect(next(again) ~= nil, "일어나면 다시 친다")
end

-- ⑧ 맵을 옮겨도 따라온다: 떠나는 방에서 거둬(남은 시간과 함께) 새 방에 놓는다
do
	local room, h = arena(ALL)
	summonAll(room, h)
	run(room, h, 10)
	local left = mine(room, h).rp_ghost2.till - room.time
	local carry = room:takeRoam(h)
	eq(#carry, 4, "넷을 데리고 간다")
	expect(next(mine(room, h)) == nil, "떠난 방에는 남지 않는다")
	local room2 = Room.new("hunt", SCENES.scenes.hunt, Random.new(9))
	room2:bringRoam(h, carry)
	local m2 = mine(room2, h)
	expect(m2.rp_form ~= nil and m2.rp_wisp2 ~= nil and m2.rp_ghost ~= nil and m2.rp_ghost2 ~= nil, "새 방에 넷")
	expect(math.abs((m2.rp_ghost2.till - room2.time) - left) < 1e-6, "남은 시간은 그대로")
	eq(Kit.sumN(h), 4, "옮긴 뒤에도 넷")
	-- 때가 되면 사라지고 수도 준다
	for _ = 1, math.floor((left + 1) / 0.5) do
		room2:step({ h }, 0.5)
	end
	expect(mine(room2, h).rp_ghost2 == nil, "지속이 끝나면 사라진다")
	eq(Kit.sumN(h), 3, "셋이 남는다")
end

-- ⑨ 망령의 맹세(소환수 하나마다 최종 데미지 +) · 군단 각성(넷이 모두 나와 있으면 +)
do
	local skills = table.clone(ALL)
	skills.rp_edge, skills.rp_awaken = 10, 15
	local room, h = arena(skills)
	local base = Passives.atk(h)
	room:place(h, "rp_form", 1, { hits = {}, kills = {} })
	local per = COMBAT.passive.rp_edge.fx.perSum
	expect(math.abs(Passives.atk(h) / base - (1 + per)) < 1e-6, "소환수 하나: +3%")
	summonAll(room, h)
	expect(math.abs(Passives.atk(h) / base - (1 + per * 4 + COMBAT.passive.rp_awaken.fx.allSum)) < 1e-6, "넷: +12% + 군단 각성 +10%")
end
