-- 「달의 계승자」 — 소환 리퍼(2026-12-01 사용자: "사신화 자체를 삭제하고 공격해서 … 망령을 소환하는거지 전직 차수가 올라갈수록 강한 소환수를 … 총 4차까지 완료하면 4마리의 소환수" ·
--  "리퍼가 쓰러져도 남아있어야지 … 맵을 옮겨도 따라와야지 … 소환하는스킬을 소환수마다 다르게 둬야지" · "소환수는 공격을 따라치는게 아니라 각각 각자의 공격이 있고 각자의 dps 가 있는거야 …
--  얘네가 플레이어 주변을떠도는게 아니라 훨씬 넓은영역을 커버하는거야 메이플스토리에 레테라는 직업과 같아" · "소환수 50퍼" · "그냥 게이지 자체를 없애자 그냥 소환하고 공격하고").
--  보는 것(서버 sim/kit.luau · sim/room.luau · sim/passives.luau · 공방 design/combat.js PLACED · PASSIVE · KIT1.reaper):
--  ① 게이지 · 사신화가 없다 ② 소환수 넷을 저마다 따로 부른다 · 지속(넋의 그릇) ③ 서로 다른 적을 맡아 흩어진다 ④ 「지목」을 켜 두면 리퍼가 마지막으로 친 적을 모두가 먼저
--  ⑤ 저마다의 공격(눈빛 탄 한 적 · 관통 줄 위 모두 · 십자 베기 앞 · 달빛 기둥 둘레) ⑥ 군주의 호령 ⑦ 주인이 쓰러져도 남는다(그동안은 치지 않는다) ⑧ 맵을 옮겨도 따라온다 ⑨ 망령의 맹세 · 군단 각성
--  ⑬ 리퍼 둘레에서만 사냥(S752 2026-12-14 사용자 S751 「A좋다」 — 그 전의 「훨씬 넓은 영역」 · 「sight 400 이상」은 이것으로 바뀌었다)
--  (적은 이 방에서 스스로 걸어 다닌다 — 리퍼 둘레 240점 밖으로 걸어 나가면 소환수가 놓아준다. 그래서 치는 것을 보는 곳은 적을 제자리에 세워 둔다: run의 pin)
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
local function run(room, h, secs: number, pin: { [number]: number }?)
	local got = {}
	for _ = 1, math.floor(secs / SUB) do
		h.invuln = 5
		if pin then -- (그 졸개들을 제자리에 세워 둔다 — 걸어 다니면 그림의 네모에 드나든다)
			for i, x in pin do
				room.mobs[i].x, room.mobs[i].y, room.mobs[i].state = x, Y, "idle"
			end
		end
		for _, e in room:step({ h }, SUB) do
			if e.type == "kit" and e.result then
				for _, hit in e.result.hits do
					if hit.proc == "summon" and hit.sum then
						local g = got[hit.sum] or { n = 0, mobs = {}, dmg = 0, main = 0 }
						got[hit.sum] = g
						g.n += 1
						g.dmg += hit.dmg or hit.amount or 0
						g.mobs[hit.mob] = (g.mobs[hit.mob] or 0) + 1
						-- (타수 나누기 — 2026-12-02: 한 타가 몇 줄로 왔는가 · 줄의 합 = 그 타의 피해)
						local ls = hit.lines or { hit.dmg }
						local sum = 0
						for _, d in ls do
							sum += d
						end
						g.lineN = g.lineN or {}
						g.lineN[#ls] = (g.lineN[#ls] or 0) + 1
						if sum ~= hit.dmg then
							g.badSum = (g.badSum or 0) + 1
						end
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
		-- (S752 2026-12-14: 리퍼 둘레에서만 — 찾는 거리 200 · 돌아오는 거리 240 · 떠도는 곳 ±120점. 그 전: 420 ~ 520 · 520 ~ 620 · 200 ~ 300점 = 화면 384점 밖까지)
		eq(d.sight, 200, id .. ": 적을 찾는 거리 200점")
		eq(d.leash, 240, id .. ": 리퍼에게서 240점 넘게 멀어지면 돌아온다")
		eq(d.wander, 120, id .. ": 할 일이 없으면 리퍼 ±120점 안을 떠돈다")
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

-- ②-1 오른쪽 클릭으로 거둔다(2026-12-05 사용자 "버프나 리퍼 소환수 이런거 마우스 우클릭으로 우측상단애있는 버프아이콘누르면 해제되게해야해"):
--  Room:dismiss = 그 소환수만 끝날 때를 지금으로 → 다음 걸음에 시간이 다 된 것처럼 거두고 방에 알린다(sums) · 다른 소환수는 그대로
do
	local room, h = arena(ALL)
	summonAll(room, h)
	eq(room:dismiss(h, "rp_ghost"), true, "망령 기사를 거둔다")
	local told = false
	for _, e in room:step({ h }, SUB) do
		if e.type == "sums" and e.hero == h.id then
			told = true
		end
	end
	expect(mine(room, h).rp_ghost == nil and (h.kit.sums.rp_ghost or 0) == 0, "다음 걸음에 방에서 사라지고 남은 시간도 지운다")
	expect(told, "방 사람들에게 알린다(sums)")
	eq(Kit.sumN(h), 3, "나머지 셋은 그대로")
	eq(room:dismiss(h, "rp_ghost"), false, "없는 것은 거두지 않는다")
	local other = Hero.new(2, "reaper")
	eq(room:dismiss(other, "rp_form"), false, "남의 소환수는 거두지 않는다")
	eq(Kit.sumN(h), 3, "그대로 셋")
end

-- ③ 서로 다른 적을 맡아 흩어진다(적 넷 — 넷이 한 적에 몰리지 않는다 · S752: 넷 다 리퍼 둘레 240점 안에 세워 둔다 — 그 전 130 ~ 340점)
do
	local room, h = arena(ALL)
	local pin = {}
	for i = 1, 4 do
		pin[i] = X + 30 + i * 35
	end
	summonAll(room, h)
	run(room, h, 3, pin)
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
	local pin = {}
	for i = 1, 4 do
		pin[i] = X + 30 + i * 35
	end
	summonAll(room, h)
	h.kit.on = true
	h.kit.mark = room.mobs[3]
	run(room, h, 4, pin)
	for _, p in mine(room, h) do
		expect(p.tg == room.mobs[3], p.skill .. ": 지목된 적을 노린다")
	end
	expect(Kit.focus(h) > 1, "지목된 적에게 소환수의 데미지 +")
	h.kit.on = false
	for _, p in mine(room, h) do
		p.tg = nil
	end
	run(room, h, 3, pin)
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
	room:place(h, "rp_form", 1, { hits = {}, kills = {} })
	local got = run(room, h, 14, { X + 150, X + 210 }).rp_form -- (둘째 적은 탄의 그림 밖 · S752: 둘 다 리퍼 둘레 240점 안 — 그 전 200 · 260점)
	expect(got ~= nil and got.n >= 5, "두건 쓴 눈이 스스로 찾아가 친다(14초에 다섯 번 넘게 — " .. tostring(got and got.n) .. ")")
	local kinds = 0
	for _ in got.mobs do
		kinds += 1
	end
	eq(kinds, 1, "눈빛 탄: 탄의 그림(33 x 15도트) 밖의 적은 맞지 않는다")
	expect(got.main <= math.ceil(14 / COMBAT.placed.rp_form.every) + 1, "치는 사이는 every보다 잦지 않다")
	-- 까마귀: 줄 위의 적 셋을 한 번에
	local room2, h2 = arena({ rp_soul = 10, rp_wisp2 = 10 })
	room2:place(h2, "rp_wisp2", 1, { hits = {}, kills = {} })
	local g2 = run(room2, h2, 10, { X + 120, X + 160, X + 200 }).rp_wisp2 -- (S752: 리퍼 둘레 240점 안 — 그 전 240 ~ 320점)
	expect(g2 ~= nil and g2.n > g2.main and g2.main >= 3, "관통 찌르기: 한 번에 줄 위의 여러 적(타 " .. tostring(g2 and g2.n) .. " · 번 " .. tostring(g2 and g2.main) .. ")")
	-- 군주: 둘레 wide 안의 적 둘 · 밖의 적은 맞지 않는다
	local room3, h3 = arena({ rp_soul = 10, rp_ghost2 = 10 })
	local half = COMBAT.placed.rp_ghost2.fxW / 2
	room3:place(h3, "rp_ghost2", 1, { hits = {}, kills = {} })
	local g3 = run(room3, h3, 12, { X + 100, X + 100 + half - 10, X + 100 + half + 40 }).rp_ghost2 -- (둘째 = 기둥 그림의 반 폭 안 · 셋째 = 그림 밖 · S752: 셋 다 리퍼 둘레 240점 안 — 그 전 첫째가 200점)
	expect(g3 ~= nil and (g3.mobs[room3.mobs[1].id] or 0) >= 2 and (g3.mobs[room3.mobs[2].id] or 0) >= 2, "달빛 기둥: 그림의 네모 안의 두 적이 함께 맞는다")
	expect((g3.mobs[room3.mobs[3].id] or 0) == 0 or mine(room3, h3).rp_ghost2.tg == room3.mobs[3], "그림 밖의 적은 맞지 않는다(그 적을 맡은 때가 아니면)")
	-- 기사: 앞 reach 안의 적
	local room4, h4 = arena({ rp_soul = 10, rp_ghost = 10 })
	room4:place(h4, "rp_ghost", 1, { hits = {}, kills = {} })
	local g4 = run(room4, h4, 16, { X + 200, X + 215 }).rp_ghost -- (둘 다 십자 그림의 네모 안)
	expect(g4 ~= nil and g4.n >= 4, "망령 기사가 스스로 찾아가 벤다")
	expect((g4.mobs[room4.mobs[1].id] or 0) >= 2 and (g4.mobs[room4.mobs[2].id] or 0) >= 2, "십자 베기: 그림의 네모 안의 두 적이 함께 맞는다(1인 판정이 아니다)")
	local K = COMBAT.placed.rp_ghost
	expect(math.abs(K.fxW * K.fxScale - 87 * 0.75) < 1e-6, "십자 베기의 크기 = 그림 87도트의 0.75배(2026-12-01 0.5 → 0.75)")
end

-- ⑥ 군주의 호령: 망령 군주가 나와 있는 동안 다른 소환수가 더 자주 친다 · 소환수의 데미지 = 망령 지배 + 망령 숙련
do
	local function knightHits(skills, withLord: boolean): number
		local room, h = arena(skills)
		room:place(h, "rp_ghost", 1, { hits = {}, kills = {} })
		if withLord then
			room:place(h, "rp_ghost2", 1, { hits = {}, kills = {} })
		end
		local g = run(room, h, 40, { X + 200 }).rp_ghost -- (S752: 적을 세워 둔다 — 걸어서 240점 밖으로 나가면 소환수가 놓아준다)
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
	local pin = { X + 150 } -- (S752: 적을 세워 둔다 — 걸어서 240점 밖으로 나가면 소환수가 놓아준다)
	summonAll(room, h)
	run(room, h, 4, pin)
	h.alive = false
	local dead = run(room, h, 6, pin)
	local n = 0
	for _ in mine(room, h) do
		n += 1
	end
	eq(n, 4, "리퍼가 쓰러져도 소환수 넷이 남아 있다")
	expect(next(dead) == nil, "쓰러져 있는 동안은 치지 않는다")
	eq(Kit.sumN(h), 4, "쓰러져 있어도 넷으로 센다")
	h.alive = true
	local again = run(room, h, 6, pin)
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

-- ⑩ 소환 스킬 넷은 스킬 시퀀스에 다 들어간다(2026-12-01 사용자 "소환수 소환은 시퀀스에 다 들어가야하고" — sim/sequence.luau: 배운 「바로 놓이는 설치 · 소환」)
do
	local Seq = req("ReplicatedStorage/shared/lune/sim/sequence")
	local _, h = arena(ALL)
	local cands = Seq.candidates(h, "skill")
	for _, id in SUMS do
		expect(Seq.can(h, "skill", id) and table.find(cands, id) ~= nil, id .. ": 스킬 시퀀스에 넣을 수 있다")
	end
	expect(Seq.SIZE.skill >= 4, "한 시퀀스에 넷이 다 들어간다")
end

-- ⑪ 소환수의 그림(2026-12-01 사용자 "소환수들 투명도 살짝 높여서 플레이하는데 안거슬리게만들고 기사 공격스프라이트 시트 똑바로 만들던가"):
--   2026-12-12 S731 사용자 "리퍼 소환수 움직임도 에테르 써서 넣고": 서 있기 · 치기를 온몸으로 새로 그렸다 — 설계의 장 수 · 빠르기(atkN · atkFps · idleN · idleFps) = 그 그림의 띠(다르면 화면이 없는 장을 그린다) ·
--   치는 동작은 다음 공격 전에 끝난다(가장 빠를 때 = 서늘한 손 1.25 x 군주의 호령 1.2) · 비치는 정도 0.7
do
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	for _, id in SUMS do
		local d = COMBAT.placed[id]
		local ch = CHARS.chars[d.look]
		expect(ch ~= nil and ch.clips.idle ~= nil and ch.clips.atk ~= nil, id .. ": 그림에 서 있기 · 치기 띠가 있다")
		eq(#ch.clips.atk.frames, d.atkN, id .. ": 치는 동작의 장 수 = 그림의 장 수")
		eq(#ch.clips.idle.frames, d.idleN, id .. ": 서 있기의 장 수 = 그림의 장 수")
		eq(ch.clips.atk.fps, d.atkFps, id .. ": 치기의 빠르기 = 그림의 빠르기")
		eq(ch.clips.idle.fps, d.idleFps, id .. ": 서 있기의 빠르기 = 그림의 빠르기")
		expect(d.atkN >= 8 and d.idleN >= 11, id .. ": 부드러운 동작(치기 8장 · 서 있기 11장 이상)")
		expect(d.atkN / d.atkFps + 0.007 < d.every / (1.25 * 1.2), id .. ": 치는 동작이 다음 공격 전에 끝난다")
		eq(d.alpha, 0.7, id .. ": 비치는 정도 0.7")
	end
end

-- ⑪-2 사신의 시간의 모습(2026-12-12 S731 사용자 "사신의 시간 이펙트는 3번으로 하면된다" = 넋 소용돌이 rq_soulswirl): 켜져 있는 동안 등 뒤에서 돈다 · 꺼지면 없다 · 끝나기 전에 흐려진다 · 그림의 장을 넘지 않는다
do
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local KIT = req("ReplicatedStorage/shared/lune/kits/reaper")
	local n = #CHARS.chars.rq_soulswirl.clips.play.frames
	eq(n, 12, "넋 소용돌이 = 12장")
	local on, left, drawn = true, 10, {}
	local g = { x = 100, y = 50, dir = 1, clock = 0, s = { ghosts = {} }, has = function(id)
		return on and id == "rp_hour"
	end, left = function()
		return left
	end, spriteOf = function(who, clip, i, x, y, dir, o)
		table.insert(drawn, { who = who, clip = clip, i = i, o = o })
	end }
	for k = 0, 60 do
		g.clock = k / 30
		KIT.drawBack(nil, g)
	end
	eq(#drawn, 61, "켜져 있으면 장마다 하나씩 그린다")
	local seen = {}
	for _, d in drawn do
		expect(d.who == "rq_soulswirl" and d.clip == "play" and d.i >= 0 and d.i < n and d.o.back == true, "넋 소용돌이의 장을 등 뒤에")
		eq(d.o.alpha, 1, "한창때는 또렷하다")
		seen[d.i] = true
	end
	for i = 0, n - 1 do
		expect(seen[i], "소용돌이의 " .. i .. "째 장이 나온다")
	end
	drawn, left = {}, 0.25
	KIT.drawBack(nil, g)
	expect(drawn[1].o.alpha > 0.4 and drawn[1].o.alpha < 0.6, "끝나기 0.25초 전 = 반쯤 흐리다")
	drawn, on = {}, false
	KIT.drawBack(nil, g)
	eq(#drawn, 0, "꺼지면 그리지 않는다")
end

-- ⑫ 타수 나누기(2026-12-02 사용자 "리퍼 순수 소환수딜을 타수분할하고 데미지도 올려서 엑시온이랑 비슷한수준까지맞춰"):
--   소환수의 한 번의 공격 = 설계 lines줄(두건 쓴 눈 3 · 외눈 까마귀 4 · 망령 기사 6 · 망령 군주 8 — 차수의 COMBAT.lines.per) · 줄의 합 = 그 타의 피해(나눠 띄울 뿐) · 크리티컬은 없다(그대로)
do
	local want = { rp_form = 3, rp_wisp2 = 4, rp_ghost = 6, rp_ghost2 = 8 }
	for _, id in SUMS do
		eq(COMBAT.placed[id].lines, want[id], id .. ": 한 번의 공격 = " .. want[id] .. "줄")
		local room, h = arena({ rp_soul = 10, [id] = 10 })
		room:place(h, id, 1, { hits = {}, kills = {} })
		local g = run(room, h, 12, { X + 200 })[id]
		expect(g ~= nil and g.n >= 2, id .. "이 친다")
		local only = g and g.lineN and g.lineN[want[id]] == g.n
		expect(only == true, id .. ": 모든 타가 " .. want[id] .. "줄로 온다")
		expect(g ~= nil and (g.badSum or 0) == 0, id .. ": 줄의 합 = 그 타의 피해")
	end
	-- 초당 피해(rate)는 x1.05 — 허수아비 기준(시험 104 hard) 엑시온과 같게
	-- 2026-12-04 S622 사용자 "액시온 그대로두고 나머지를 상향해서 맞춰": 리퍼의 4차 · 각성기 · 소환수 넷 x1.407(허수아비 = 액시온 3,645,071)
	eq(COMBAT.placed.rp_form.rate, 0.6555, "두건 쓴 눈 rate 0.38 → 0.399 → 0.5614(S622) → 0.6555(S728 x1.1677)")
	eq(COMBAT.placed.rp_ghost2.rate, 2.3987, "망령 군주 rate 1.39 → 1.46 → 2.0542(S622) → 2.3987(S728 x1.1677)")
end

-- ⑬ 리퍼 둘레에서만 사냥(S752 2026-12-14 사용자 "리퍼 사냥효율이 너무 압도적" → "소환수의 자동사냥 매커니즘이 타직업과 효율차이가나는거라고" → S751 물음의 A 「A좋다」):
--   찾는 거리 200 · 돌아오는 거리 240 · 떠도는 곳 ±120점 · 리퍼에게서 240점 밖의 적은 맡지 않는다(지목해 둔 적도) · 넓은 사냥터는 빠르기만
--   그 전: 찾는 거리 420 ~ 520 · 돌아오는 거리 520 ~ 620점(넓은 사냥터 마스터면 둘 다 +30%) — 화면(384점) 밖까지 맵 전체를 넷이 나눠 잡았다
do
	local skills = table.clone(ALL)
	skills.rp_pact, skills.rp_wisp = 10, 10
	local function watch(room, h, secs: number, pinX: number)
		local hits, took, off = 0, false, 0
		for _ = 1, math.floor(secs / SUB) do
			h.invuln = 5
			local m = room.mobs[1]
			m.x, m.y, m.state = pinX, Y, "idle"
			for _, e in room:step({ h }, SUB) do
				if e.type == "kit" and e.result then
					for _, hit in e.result.hits do
						if hit.proc == "summon" and hit.mob == m.id then
							hits += 1
						end
					end
				end
			end
			for _, p in mine(room, h) do
				if p.tg == m then
					took = true
				end
				off = math.max(off, math.abs(p.x - h.x))
			end
		end
		return hits, took, off
	end
	-- 300점(240 밖)에 세워 둔 적: 넷 다 맡지 않고 치지 않는다 — 넓은 사냥터 마스터 · 지목을 켜 두고 그 적을 지목해도
	local room, h = arena(skills)
	summonAll(room, h)
	h.kit.on = true
	h.kit.mark = room.mobs[1]
	local hits, took, off = watch(room, h, 10, X + 300)
	eq(hits, 0, "리퍼에게서 300점의 적은 소환수가 치지 않는다(넓은 사냥터 마스터 · 지목해 두어도)")
	expect(not took, "그 적을 맡지도 않는다")
	expect(off <= 240, "할 일이 없으면 리퍼 둘레에 머문다(가장 멀리 " .. math.floor(off) .. "점)")
	-- 200점(안)의 적은 친다
	local room2, h2 = arena(skills)
	summonAll(room2, h2)
	local hits2 = watch(room2, h2, 10, X + 200)
	expect(hits2 > 0, "리퍼에게서 200점의 적은 친다(" .. hits2 .. "타)")
	-- 리퍼가 옮겨 가면 따라가서 그 둘레의 적을 친다
	local room3, h3 = arena(skills)
	summonAll(room3, h3)
	h3.x = X + 600
	local hits3 = watch(room3, h3, 10, X + 700)
	expect(hits3 > 0, "리퍼가 600점 옮겨 가면 따라가서 그 둘레(100점)의 적을 친다(" .. hits3 .. "타)")
	-- 넓은 사냥터 = 빠르기만(마스터 +30%): 같은 곳에서 0.5초 동안 더 멀리 간다 · 찾는 거리 · 돌아오는 거리는 그대로(위 300점)
	local _, hp = arena(skills)
	expect(math.abs(Kit.sumRoam(hp) - (1 + COMBAT.passive.rp_pact.fx.roam)) < 1e-6, "넓은 사냥터(마스터): 소환수의 빠르기 x1.3")
	local function moved(lv: number): number
		local sk = { rp_soul = 10, rp_ghost = 10, rp_pact = lv }
		local r, hh = arena(sk)
		r:place(hh, "rp_ghost", 1, { hits = {}, kills = {} })
		local p = mine(r, hh).rp_ghost
		p.x = hh.x + 400 -- (240 밖 — 리퍼에게 돌아오는 길: 0.5초 안에 다 오지 못한다)
		local x0 = p.x
		for _ = 1, 15 do
			r:step({ hh }, SUB)
		end
		return math.abs(p.x - x0)
	end
	local slow, fast = moved(0), moved(10)
	expect(slow > 0 and fast > slow * 1.2, "넓은 사냥터를 배우면 소환수가 더 빨리 돌아온다(0.5초에 " .. math.floor(slow) .. " → " .. math.floor(fast) .. "점)")
end

-- ⑬-2 화면이 그리는 소환수(kits/reaper.luau roamSummon — 서버와 같은 셈)도 리퍼 둘레에서만: 300점의 적(지목해 두어도)은 맡지 않고 · 150점의 적은 맡는다
do
	local KIT = req("ReplicatedStorage/shared/lune/kits/reaper")
	local function client(mobX: number, toggle: boolean): boolean
		local made
		local mob = { x = mobX, y = 50, dead = -1, h = 20 }
		local g
		g = { x = 100, y = 50, dir = 1, clock = 0, toggle = toggle, s = { ghosts = {}, mark = if toggle then mob else nil },
			has = function()
				return false
			end,
			sk = function(id)
				return if id == "rp_pact" or id == "rp_soul" or id == "rp_ghost" then 10 else 0
			end,
			fx = setmetatable({}, { __index = function()
				return function() end
			end }),
			rnd = function()
				return 0.5
			end,
			mobs = function()
				return { mob }
			end,
			shot = function(o)
				o.t = 0
				made = o
				return o
			end }
		KIT.syncSums(g, { rp_ghost = 60 })
		if not made then
			return false
		end
		local took = false
		for i = 1, 300 do
			g.clock = i / 30
			made.t = g.clock
			made.update(made, 1 / 30)
			if made.tg == mob then
				took = true
			end
		end
		return took
	end
	eq(client(100 + 300, false), false, "화면: 리퍼에게서 300점의 적은 맡지 않는다(넓은 사냥터 마스터)")
	eq(client(100 + 300, true), false, "화면: 지목해 두어도 300점의 적은 맡지 않는다")
	eq(client(100 + 150, false), true, "화면: 150점의 적은 맡는다")
	eq(client(100 + 150, true), true, "화면: 지목해 둔 150점의 적을 맡는다")
end

-- ⑭ 소환수 합체(사신의 시간 — 2026-12-21 S833 사용자 "지금 리퍼 극딜버프 너무 재미없잖아  그냥 데미지 올라가는게 아니라 소환되어있던 모든  소환수가 합체해서 가장강한 소환수를
--   극딜시간동안 소환해서 딜하는걸로 해줘  지금 극딜버프쓰고 극딜하는거랑 비슷한 딜량을 보여주면된다"): 걸려 있는 동안 소환수가 한 몸 — 한 자리에서 저마다의 공격을 제 사이대로 ·
--   그 데미지 x (1 + fuse) · 리퍼 몸의 데미지는 그대로 · 소환수의 수(패시브)는 그대로 넷 · 까마귀는 꿰뚫고 지나가지 않는다 · 끝나면 다시 흩어진다 · 중간에 부른 소환수도 합쳐진다 ·
--   몸이 되는 소환수(lead)가 사라져도 그 자리에서 이어진다 · 맵을 옮겨도 합쳐진 채 · 각성기는 그 전처럼 +(awaken)
do
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local B = COMBAT.buffs.rp_hour
	expect(B.fx.dmg == nil and (B.fx.fuse or 0) > 0, "사신의 시간 = 데미지 버프가 아니라 소환수 합체")
	local body = B.fx.body
	local ch = CHARS.chars[body.look]
	expect(ch ~= nil and #ch.clips.atk.frames == body.atkN and #ch.clips.idle.frames == body.idleN, "합쳐진 몸의 그림에 서 있기 · 치기 띠가 있다(장 수가 같다)")
	local skills = table.clone(ALL)
	skills.rp_hour, skills.rp_edge, skills.rp_awaken = 10, 10, 15
	local pin = { X + 40 }
	local function same(room, h): (boolean, number, number)
		local x, y, ok, n = nil, nil, true, 0
		for _, p in mine(room, h) do
			n += 1
			if x == nil then
				x, y = p.x, p.y
			elseif math.abs(p.x - x) > 1e-6 or math.abs(p.y - y) > 1e-6 then
				ok = false
			end
		end
		return ok and n > 0, x or 0, n
	end
	-- 합치지 않은 15초 · 합친 15초: 한 타의 피해 = (1 + fuse)배 · 넷이 모두 친다
	local roomA, hA = arena(skills)
	summonAll(roomA, hA)
	run(roomA, hA, 4, pin)
	local plain = run(roomA, hA, 15, pin)
	expect(not same(roomA, hA), "합치지 않았으면 저마다의 자리")
	local room, h = arena(skills)
	summonAll(room, h)
	run(room, h, 4, pin)
	local dmgWas, atkWas = Buffs.dmg(h), Passives.atk(h)
	expect(not Kit.fused(h) and Kit.fuseMul(h) == 1, "걸기 전에는 합쳐져 있지 않다")
	expect(Buffs.cast(h, "rp_hour", room.time) ~= nil, "사신의 시간을 건다")
	expect(Kit.fused(h), "걸려 있는 동안 = 합체")
	expect(math.abs(Kit.fuseMul(h) - (1 + B.fx.fuse)) < 1e-9, "마스터: 합쳐진 소환수의 데미지 x (1 + fuse)")
	eq(Buffs.dmg(h), dmgWas, "리퍼의 데미지 배수는 오르지 않는다(그 전: +40%)")
	local ravenDash, apart = false, 0
	local fusedGot = {}
	for i = 1, math.floor(15 / SUB) do
		local got = run(room, h, SUB, pin)
		for id, g in got do
			local t = fusedGot[id] or { n = 0, dmg = 0 }
			fusedGot[id] = t
			t.n += g.n
			t.dmg += g.dmg
		end
		if not same(room, h) then
			apart += 1
		end
		if (mine(room, h).rp_wisp2.dashT or 0) > 0 then
			ravenDash = true
		end
	end
	eq(apart, 0, "합쳐져 있는 동안 넷은 늘 한 자리")
	expect(not ravenDash, "합쳐져 있는 동안 까마귀는 꿰뚫고 지나가지 않는다")
	eq(Kit.sumN(h), 4, "합쳐져 있어도 소환수는 넷으로 센다")
	eq(Passives.atk(h), atkWas, "망령의 맹세 · 군단 각성은 그대로")
	for _, id in SUMS do
		local a, b = plain[id], fusedGot[id]
		expect(a ~= nil and b ~= nil and a.n > 0 and b.n > 0, id .. ": 합쳐져 있어도 제 공격을 친다")
		if a and b and a.n > 0 and b.n > 0 then
			local ratio = (b.dmg / b.n) / (a.dmg / a.n)
			expect(math.abs(ratio - (1 + B.fx.fuse)) < 0.06, ("%s: 한 타의 피해 = (1 + fuse)배 (잰 값 %.3f)"):format(id, ratio))
			expect(math.abs(b.n - a.n) <= 1, ("%s: 치는 사이는 그대로 (%d → %d번)"):format(id, a.n, b.n))
		end
	end
	-- 중간에 그 몸이 되는 소환수를 거둬도 그 자리에서 이어진다(리퍼 곁으로 튀지 않는다)
	local _, xWas = same(room, h)
	local lead = room.fuse and room.fuse[h] and room.fuse[h].lead
	expect(lead ~= nil, "방이 그 몸이 되는 소환수를 알고 있다")
	if lead then
		room:dismiss(h, lead.skill)
		run(room, h, SUB * 2, pin)
		local ok, x2, n2 = same(room, h)
		eq(n2, 3, "하나를 거두면 셋")
		expect(ok and math.abs(x2 - xWas) < 20, "남은 셋이 그 자리에서 한 몸으로 이어진다")
		-- 합쳐져 있는 동안 부른 소환수도 합쳐진다
		expect(room:place(h, lead.skill, 1, { hits = {}, kills = {} }) ~= nil, "다시 부른다")
		run(room, h, SUB * 2, pin)
		local ok3, x3, n3 = same(room, h)
		eq(n3, 4, "다시 넷")
		expect(ok3 and math.abs(x3 - x2) < 20, "새로 부른 소환수가 그 몸에 합쳐진다(몸이 리퍼 곁으로 튀지 않는다)")
	end
	-- 맵을 옮겨도 합쳐진 채
	local carry = room:takeRoam(h)
	local room2 = Room.new("hunt", SCENES.scenes.hunt, Random.new(11))
	room2:bringRoam(h, carry)
	for i, mob in room2.mobs do
		mob.state, mob.t, mob.a, mob.b, mob.y, mob.x, mob.hp, mob.maxHp = "idle", 0, 0, 9000, Y, 5000 + i * 30, 1e12, 1e12
	end
	run(room2, h, 1, pin)
	expect(Kit.fused(h) and same(room2, h), "맵을 옮겨도 합쳐진 채로 싸운다")
	-- 버프가 끝나면 다시 흩어진다
	h.buffs.rp_hour = nil
	run(room2, h, 4, pin)
	expect(not Kit.fused(h) and not same(room2, h), "끝나면 다시 저마다의 자리로 흩어진다")
	expect(room2.fuse == nil, "방의 합체 표도 비운다")
	eq(Kit.sumN(h), 4, "끝난 뒤에도 넷")
	-- 스킬 레벨의 세기 · 각성기
	local _, h1 = arena({ rp_soul = 10, rp_form = 10, rp_hour = 1 })
	Buffs.cast(h1, "rp_hour", 0)
	expect(math.abs(Kit.fuseMul(h1) - (1 + B.fx.fuse * 0.7)) < 1e-9, "레벨 1: fuse의 70%")
	expect(math.abs(Kit.fuseAwaken(h, "rp_origin") - 1) < 1e-9, "버프가 없으면 각성기는 그대로")
	Buffs.give(h, "rp_hour", 1, h.x, h.y)
	expect(math.abs(Kit.fuseAwaken(h, "rp_origin") - (1 + B.fx.awaken)) < 1e-9, "걸려 있는 동안 각성기 +(그 전의 +40% 그대로)")
	eq(Kit.fuseAwaken(h, "rp_behead"), 1, "다른 스킬은 오르지 않는다")
end

-- ⑭-1b 합쳐진 짐승의 제 이펙트(2026-12-22 S833 사용자 "저 극딜버프 소환수도 공격 이펙트가 있어야하는거아닌지" → 아스트라 후보 3번 "3번으로 하자"):
--   네 공격 모두 그 그림(rq_maul) 하나를 겨눈 적의 가슴에 놓는다 → 판정 = 그 그림의 네모(2026-12-01 "크기랑 보이는 이펙트범위랑 똑같아야해"와 같은 규칙).
--   눈빛 탄은 합치지 않았으면 겨눈 적 하나(33 x 15점)만 맞히고, 합쳐지면 그 곁 45점의 적도 맞는다 · 100점 곁은 맞지 않는다
do
	local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local body = COMBAT.buffs.rp_hour.fx.body
	local fxc = CHARS.chars[body.fx]
	expect(fxc ~= nil and #fxc.clips.play.frames == body.fxN and fxc.fw == body.fxW and fxc.fh == body.fxH and fxc.ox == body.fxOx and fxc.oy == body.fxOy,
		"합쳐진 짐승의 공격 이펙트: 그림판의 칸 · 기준점 · 장 수 = 설계의 것")
	expect(body.fxW / 2 > 45 + 6 and body.fxOx > 45 and body.fxW - body.fxOx > 45 and body.fxW < 2 * 100 - 12, "그 그림은 곁 45점을 덮고 100점은 덮지 않는다")
	local skills = table.clone(ALL)
	skills.rp_hour = 10
	local near, far = { X + 40, X + 40 + 45 }, { X + 40, X + 40 + 100 }
	local roomA, hA = arena(skills)
	summonAll(roomA, hA)
	run(roomA, hA, 4, near)
	local a = run(roomA, hA, 12, near).rp_form
	expect(a ~= nil and a.n > 0 and a.n == a.main, "합치지 않았으면 눈빛 탄은 겨눈 적 하나만 맞힌다")
	local room, h = arena(skills)
	summonAll(room, h)
	run(room, h, 4, near)
	Buffs.cast(h, "rp_hour", room.time)
	local got = run(room, h, 12, near)
	for _, id in SUMS do
		local b = got[id]
		expect(b ~= nil and b.main > 0 and b.n == b.main * 2, ("%s: 합쳐지면 그 그림의 네모 안(곁 45점)의 적도 맞는다(%d타 · 겨눈 적 %d타)"):format(id, b and b.n or 0, b and b.main or 0))
	end
	local room2, h2 = arena(skills)
	summonAll(room2, h2)
	run(room2, h2, 4, far)
	Buffs.cast(h2, "rp_hour", room2.time)
	local got2 = run(room2, h2, 12, far)
	for _, id in SUMS do
		local b = got2[id]
		expect(b ~= nil and b.main > 0 and b.n == b.main, ("%s: 그 그림의 네모 밖(곁 100점)의 적은 맞지 않는다(%d타 · 겨눈 적 %d타)"):format(id, b and b.n or 0, b and b.main or 0))
	end
end

-- ⑭-2 화면(kits/reaper.luau fuseOf · stepSummon · drawSummon): 걸려 있으면 넷이 한 자리로 날아들고 합쳐진 몸 하나만 그린다 · 꺼지면 다시 넷을 그린다
do
	local KIT = req("ReplicatedStorage/shared/lune/kits/reaper")
	local body = COMBAT.buffs.rp_hour.fx.body
	local on, shots, drawn = false, {}, {}
	local g
	g = { x = 100, y = 50, dir = 1, clock = 0, toggle = false, tone = "reaper", s = { ghosts = {} },
		has = function(id)
			return on and id == "rp_hour"
		end,
		sk = function()
			return 10
		end,
		fx = setmetatable({}, { __index = function()
			return function() end
		end }),
		rnd = function()
			return 0.5
		end,
		mobs = function()
			return {}
		end,
		shot = function(o)
			o.t = 0
			table.insert(shots, o)
			return o
		end,
		spriteOf = function(who, clip, i, x, y, dir, o)
			table.insert(drawn, { who = who, clip = clip, x = x, y = y, o = o })
		end }
	KIT.syncSums(g, { rp_form = 60, rp_wisp2 = 60, rp_ghost = 60, rp_ghost2 = 60 })
	eq(#shots, 4, "화면: 넷을 세운다")
	local function frame()
		g.clock += 1 / 30
		for _, p in shots do
			p.t += 1 / 30
			if p.update then
				p.update(p, 1 / 30)
			end
		end
		drawn = {}
		for _, p in shots do
			p.draw(nil, p)
		end
	end
	for _ = 1, 30 do
		frame()
	end
	eq(#drawn, 4, "화면: 합치지 않았으면 넷을 저마다 그린다")
	on = true
	for _ = 1, 30 do
		frame()
	end
	eq(#drawn, 1, "화면: 합쳐지면 몸 하나만 그린다")
	expect(drawn[1] ~= nil and drawn[1].who == body.look and drawn[1].o.scale == body.scale, "화면: 그 몸 = 설계의 합쳐진 몸(그림 · 크기)")
	local x0, y0, together = shots[1].x, shots[1].y, true
	for _, p in shots do
		if math.abs(p.x - x0) > 1e-6 or math.abs(p.y - y0) > 1e-6 then
			together = false
		end
	end
	expect(together, "화면: 넷이 한 자리에 모여 있다")
	-- 서버가 그 타를 알리면 치는 동작은 합쳐진 몸이 한다 · 까마귀는 꿰뚫고 지나가지 않는다
	local mob = { x = 140, y = 50, dead = -1, h = 20 }
	KIT.procs.summon(g, mob, { sum = "rp_wisp2", main = true, face = 1, sx = x0, sy = y0 - 12 })
	frame()
	expect(#drawn >= 1 and drawn[1].clip == "atk" and drawn[1].who == body.look, "화면: 치는 동작 = 합쳐진 몸")
	-- 짐승의 제 이펙트(2026-12-22 사용자가 고른 초승달 rq_maul): 네 공격 모두 그 그림 하나가 그 적의 가슴에 · 까마귀의 관통 찌르기 그림은 나오지 않는다
	local maul, pierce = nil, false
	for _, d in drawn do
		if d.who == body.fx then
			maul = d
		elseif d.who == "rq_pierce" then
			pierce = true
		end
	end
	expect(maul ~= nil and maul.clip == "play" and maul.x == 140 and maul.y == 50 - 12, "화면: 합쳐진 짐승의 공격 = 제 이펙트가 그 적의 가슴에")
	expect(not pierce, "화면: 합쳐진 동안 까마귀의 관통 찌르기 그림은 나오지 않는다")
	local raven
	for _, p in shots do
		if p.kind == "rp_wisp2" then
			raven = p
		end
	end
	expect(raven ~= nil and (raven.dashT or 0) <= 0, "화면: 합쳐진 동안 까마귀는 꿰뚫고 지나가지 않는다")
	on = false
	for _ = 1, 30 do
		frame()
	end
	local looks, n4 = {}, 0
	for _, d in drawn do
		if d.clip == "idle" or d.clip == "atk" then
			n4 += 1
			looks[d.who] = true
			expect(d.o.scale ~= body.scale or d.who ~= body.look, "the fused body is gone")
		end
	end
	local kinds = 0
	for _ in looks do
		kinds += 1
	end
	expect(n4 == 4 and kinds == 4, ("client: four separate summons again after the buff (%d drawn, %d looks)"):format(n4, kinds))
end
