-- 「달의 계승자」 — 아르테가 숲을 떠난 뒤의 메인 쉰넷(2026-12-26 S864 — 공방 design/arteQuests.js).
--  사용자 2026-12-26: "아르테 관련 작업들 마저 하자" · 2026-12-24: "다른캐릭터들이랑 공유하거나 같은퀘스트가 있으면안되는거야" · "다른직업과 퀘스트 진행으로 얻는경험치설계는 같아?"
--  ① 숲을 떠난 아르테는 다른 직업의 메인 · 전직 퀘스트를 하나도 받지 않고, 다른 직업은 아르테의 것을 받지 않는다 ② 처음부터 Lv.200까지 한 줄로 이어진다(주고받는 사람이 서 있고 · 할 일의 맵에 그 몬스터 · 그 자리가 있다)
--  ③ Lv.91까지는 사냥 없이 다음 메인의 레벨에 닿고, 그 위는 레벨 구간마다 메인이 주는 경험치 · 달돈의 합이 다른 직업과 같다
--  ④ 다른 직업의 메인을 끝내야 열리는 배 · 문 · 주간 보스의 퀘스트 · 일일 의뢰가 아르테에게도 같은 때 열린다 ⑤ 3차 · 4차 전직과 각성기 ⑥ 숲이 아르테를 잊는다 · 만월성을 묻는다
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local D = req("ReplicatedStorage/shared/lune/data/quests.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
local DAILY = req("ReplicatedStorage/shared/lune/data/daily.generated")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Awaken = req("ReplicatedStorage/shared/lune/sim/awaken")
local Navi = req("ReplicatedStorage/shared/lune/ui/navi")
local Cine = req("ReplicatedStorage/shared/lune/cine")

local LINE, FOREST = {}, {}
for _, def in Quests.list do
	if def.cls == "bow" then
		table.insert(if def.region == "arte" then LINE else FOREST, def)
	end
end
eq(#LINE, 54, "숲을 떠난 뒤의 메인은 쉰넷")
local names, others = {}, {}
for _, def in Quests.list do
	if not def.cls then
		names[def.name] = def.id
		if def.kind == "main" and def.playable then
			table.insert(others, def)
		end
	end
end

local function leaver(): any
	local h = Hero.new(1, "bow")
	for _, def in FOREST do
		if def.kind == "main" then
			h.quests[def.id] = { done = true, c = {} }
		end
	end
	Hero.setLevel(h, 30, 2)
	return h
end

-- ① 섞이지 않는다
do
	local h = leaver()
	expect(Quests.homeOf(h.quests) == nil, "숲을 떠났다")
	for _, def in Quests.list do
		if not def.cls and (def.kind == "main" or def.kind == "job") then
			local st = Quests.state(h.quests, 200, def.id)
			expect(st == "locked" or st == "done", "아르테는 다른 직업의 메인을 받지 않는다 " .. def.id .. " " .. st)
		end
	end
	for _, who in { "axion", "mooni" } do
		local o = Hero.new(2, who)
		for _, def in LINE do
			eq(Quests.state(o.quests, 200, def.id), "locked", who .. "은 아르테의 줄을 받지 않는다 " .. def.id)
		end
	end
	local mobs = {}
	for _, def in LINE do
		expect(names[def.name] == nil, ("「%s」은 다른 직업의 퀘스트(%s)와 이름이 같지 않다"):format(def.name, tostring(names[def.name])))
		for _, st in def.steps do
			if st.type == "kill" then
				expect(mobs[st.mob] == nil, ("한 몬스터를 두 번 잡지 않는다 %s(%s · %s)"):format(st.mob, def.id, tostring(mobs[st.mob])))
				mobs[st.mob] = def.id
			end
		end
	end
	-- 이 줄이 생기기 전에 다른 직업의 메인을 받아 둔 아르테: 하던 것은 거두고 끝낸 것은 그대로
	h.quests.r2m1, h.quests.r2m2 = { done = true, c = {} }, { done = false, c = { 3 } }
	h.quests.cq04 = { done = false, c = {} }
	local back = Hero.unpack(1, Hero.pack(h))
	expect(back.quests.r2m2 == nil and back.quests.r2m1 ~= nil and back.quests.r2m1.done, "하던 다른 직업의 메인은 거두고 끝낸 것은 남는다")
	expect(back.quests.cq04 ~= nil, "주민의 부탁은 그대로 한다")
end

-- ② 끝까지 이어진다 · ③ 경험치 · ⑤ 전직 · 각성
local eqOf = D.homeOf.bow.eq
local standing = {}
for key, sc in SCENES.scenes do
	for _, n in sc.npcs or {} do
		standing[n.id] = standing[n.id] or {}
		table.insert(standing[n.id], key)
	end
end
do
	local h = leaver()
	local mobLv = {}
	for _, sc in SCENES.scenes do
		for _, m in sc.mobs or {} do
			mobLv[m.kind] = math.min(mobLv[m.kind] or math.huge, m.lv or 1)
		end
	end
	local function kills(def)
		for _, st in def.steps do
			if st.type == "kill" or st.type == "gather" then
				Hero.gainXp(h, math.floor(st.n / ((st.pct or 100) / 100) * N.mobXp(def.lv)))
			end
		end
	end
	local function sides()
		local again = true
		while again do
			again = false
			for _, def in Quests.list do
				if def.kind == "side" and def.playable and def.region ~= "r1" and not h.quests[def.id] and Quests.state(h.quests, h.level, def.id) == "open" then
					kills(def)
					Hero.gainXp(h, def.reward.xp)
					h.quests[def.id] = { done = true, c = {} }
					again = true
				end
			end
		end
	end
	for i, def in LINE do
		if def.lv <= 91 then
			sides()
			expect(h.level >= def.lv, ("%s 「%s」(Lv.%d): 퀘스트만으로 Lv.%d — 사냥 없이 닿는다"):format(def.id, def.name, def.lv, h.level))
		end
		if h.level < def.lv then
			Hero.gainXp(h, (function()
				local need = N.xpNeed(h.level) - h.xp
				for L = h.level + 1, def.lv - 1 do
					need += N.xpNeed(L)
				end
				return need
			end)())
		end
		if def.flow then
			expect(h.quests[def.id] ~= nil and not h.quests[def.id].done, ("「%s」: 꿈에서 부른다 — 레벨이 되면 저절로 받는다"):format(def.name))
		else
			local nm, why = Quests.nextMain(h.quests, h.level)
			expect(nm ~= nil and nm.id == def.id and why == "open", ("다음 메인은 %s(실제 %s %s)"):format(def.id, tostring(nm and nm.id), tostring(why)))
			local at = Navi.target(def.id, h.quests, h.level, nil)
			expect(at ~= nil and at.kind == "npc" and at.npc == def.giver, "길찾기가 주는 사람을 가리킨다 " .. def.id)
			local sc = at and SCENES.scenes[at.scene]
			expect(sc ~= nil and table.find(Quests.atNpc(h.quests, h.level, def.giver, sc.region, sc.also).offer, def.id) ~= nil, "그 사람이 그 자리에서 준다 " .. def.id)
			expect(Quests.accept(h.quests, h.level, def.id) == true, "받는다 " .. def.id)
		end
		expect(standing[def.giver] ~= nil and standing[def.endNpc] ~= nil, "주고받는 사람이 서 있다 " .. def.id)
		for k, st in def.steps do
			local at = Navi.target(def.id, h.quests, h.level, nil)
			local sc = at and SCENES.scenes[at.scene]
			expect(sc ~= nil, ("할 일의 맵이 있다 %s %d"):format(def.id, k))
			if st.type == "kill" then
				local has = false
				for _, m in sc.mobs or {} do
					has = has or m.kind == st.mob
				end
				expect(has, ("%s: %s에 %s가 있다"):format(def.id, tostring(at.scene), st.mob))
				local g = Quests.goal(h.quests, h.level)
				eq(g and g.scene, at.scene, "월드맵도 같은 맵을 가리킨다 " .. def.id)
				expect(string.find(Quests.stepHint(def, st), sc.name, 1, true) ~= nil, "안내 글의 맵 이름 " .. def.id)
				for _ = 1, st.n do
					Quests.onKill(h.quests, st.mob, at.scene)
				end
				Hero.gainXp(h, math.floor(st.n * N.mobXp(def.lv)))
			elseif st.type == "use" then
				local list = Quests.spotsIn(h.quests, at.scene)
				expect(#list == 1 and list[1].quest == def.id, "↑를 누르는 자리가 그 맵에 뜬다 " .. def.id)
				expect(Quests.use(h.quests, def.id, at.scene, st.x, st.y) == true, "그 자리에서 ↑ " .. def.id)
			elseif st.type == "visit" then
				Quests.onVisit(h.quests, st.at)
			elseif st.type == "meet" then
				local said = Quests.askOf(h.quests, st.npc)
				expect(said ~= nil and #said == 2 and string.sub(said[1], 1, 6) == "@hero ", "만월성을 묻는다 " .. tostring(st.npc))
				Quests.onMeet(h.quests, st.npc)
			end
			eq(h.quests[def.id].c[k], st.n, ("할 일을 다 했다 %s %d"):format(def.id, k))
		end
		expect(Quests.isReady(h.quests, def.id), "다 됐다 " .. def.id)
		local jobWas = h.job
		local reward, why = Hero.questDone(h, def.id)
		expect(reward ~= nil, ("돌려준다 %s %s"):format(def.id, tostring(why)))
		if def.reward.job then
			eq(h.job, def.reward.job, ("「%s」에서 %d차 전직"):format(def.name, def.reward.job))
			eq(jobWas, def.reward.job - 1, "차례대로")
		else
			eq(h.job, jobWas, "전직은 정한 퀘스트에서만 " .. def.id)
		end
		if def.id == "ar32" then
			expect(reward and reward.awaken == Awaken.idOf("bow") and (h.skills[Awaken.idOf("bow")] or 0) == 1, "「빈손」에서 각성기를 배운다")
		elseif i < 32 then
			expect(not Awaken.earned(h), "그 전에는 각성기가 없다 " .. def.id)
		end
	end
	eq(h.job, 4, "4차까지")
	expect(Quests.nextMain(h.quests, 200) == nil, "마지막 뒤에는 남은 메인이 없다")
end
for _, b in { { 91, 100, true }, { 100, 150 }, { 150, 160 }, { 160, 170 }, { 170, 180 }, { 180, 190 }, { 190, 201 } } do
	for _, k in { "xp", "money" } do
		local a, o = 0, 0
		for _, def in LINE do
			if def.lv > b[1] - (if b[3] then 0 else 1) and def.lv < b[2] then
				a += def.reward[k]
			end
		end
		for _, def in others do
			if def.lv > b[1] - (if b[3] then 0 else 1) and def.lv < b[2] then
				o += def.reward[k]
			end
		end
		expect(math.abs(a - o) <= 60, ("Lv.%d ~ %d 메인의 %s 합이 다른 직업과 같다(%d · %d)"):format(b[1], b[2], k, a, o))
	end
end

-- ④ 같은 때 열린다: 다른 직업의 메인마다 대신하는 것이 있고, 그 레벨이 멀지 않다
do
	local h, at = leaver(), {}
	for i, def in LINE do
		at[def.id] = i
	end
	for _, def in others do
		if def.region ~= "r1" then
			local own = eqOf[def.id]
			expect(own ~= nil and at[own] ~= nil, "대신하는 메인이 있다 " .. def.id)
			local mine = own and Quests.def(own)
			expect(mine ~= nil and math.abs(mine.lv - def.lv) <= 12, ("%s(Lv.%d)를 대신하는 %s(Lv.%d) — 레벨이 멀지 않다"):format(def.id, def.lv, tostring(own), mine and mine.lv or 0))
		end
	end
	local gates = 0
	local function check(id, what)
		if typeof(id) == "string" and Quests.def(id) and Quests.def(id).kind == "main" and not Quests.def(id).cls and Quests.def(id).region ~= "r1" then
			gates += 1
			local own = eqOf[id]
			h.quests[own] = nil
			expect(not Quests.finished(h.quests, id) and not Quests.reached(h.quests, id), "아직 닫혀 있다 " .. what)
			h.quests[own] = { done = false, c = {} }
			expect(Quests.reached(h.quests, id) and not Quests.finished(h.quests, id), "받으면 닿은 것 " .. what)
			h.quests[own] = { done = true, c = {} }
			expect(Quests.finished(h.quests, id), "끝내면 열린다 " .. what)
		end
	end
	for _, r in CITY.voyage.routes do
		check(r.need, "배 " .. r.id)
	end
	for key, sc in SCENES.scenes do
		for _, p in sc.portals or {} do
			check(p.need, key .. " > " .. tostring(p.to))
			check(p.done, key .. " > " .. tostring(p.to))
		end
	end
	for _, def in Quests.list do
		if def.kind ~= "main" and def.after then
			check(def.after, "퀘스트 " .. def.id)
		end
	end
	local function walk(t)
		for k, v in t do
			if k == "need" then
				check(v, "일일 의뢰")
			elseif typeof(v) == "table" then
				walk(v)
			end
		end
	end
	walk(DAILY)
	expect(gates > 20, ("열리는 것을 셌다(%d)"):format(gates))
end

-- ⑥ 숲이 아르테를 잊는다
do
	local h = Hero.new(1, "bow")
	expect(Quests.saidOf(h.quests, "ipsae") == nil, "숲에 사는 동안은 하던 말")
	h.quests.r13m17 = { done = true, c = {} }
	local away = Quests.saidOf(h.quests, "ipsae")
	expect(away ~= nil and away[1] == "누구세요?", "떠나면 잎새가 알아보지 못한다")
	h.quests.ar54 = { done = true, c = {} }
	expect(string.find(Quests.saidOf(h.quests, "ipsae")[1], "아르테", 1, true) ~= nil, "마지막 뒤에는 이름을 부른다")
	expect(Quests.saidOf(Hero.new(2, "axion").quests, "ipsae") == nil, "다른 직업에게는 없는 말")
	for id, list in D.later do
		expect(standing[id] ~= nil, "바뀐 말을 하는 사람이 서 있다 " .. id)
		for _, r in list do
			expect(Quests.def(r.after) ~= nil and #r.lines > 0, "바뀐 말의 때 " .. id)
		end
	end
end

-- 장면: 장의 이름 열 · 장면마다 그 퀘스트가 있다
do
	local n, cards = 0, 0
	for _, c in Cine.list or req("ReplicatedStorage/shared/lune/data/cine.generated").list do
		if string.sub(c.when.quest, 1, 2) == "ar" then
			n += 1
			expect(Quests.def(c.when.quest) ~= nil, "장면의 퀘스트 " .. c.id)
			if string.find(c.id, "_ch_", 1, true) then
				cards += 1
			end
		end
	end
	eq(cards, 10, "장의 이름 열")
	expect(n >= 35, ("장면 %d개"):format(n))
end

-- ⑦ 갈 수 있다: 앞의 것을 모두 끝내고 이것을 받은 때, 앞 퀘스트를 돌려준 자리 → 주는 사람 → 할 일의 맵 → 돌려줄 사람까지 열린 문과 배만으로 이어진다
--  (2026-12-26: 「하얀 도성으로」는 도성에 닿는 일인데 그 배가 이 퀘스트를 끝내야 열렸다 — 여기서 잡는다)
do
	local Voyage = req("ReplicatedStorage/shared/lune/sim/voyage")
	local base = SCENES.base
	local h = leaver()
	Hero.setLevel(h, 200, 4)
	local function reach(from: string, to: string): boolean
		local seen, queue = { [from] = true }, { from }
		local i = 1
		while i <= #queue do
			local at = queue[i]
			i += 1
			if at == to then
				return true
			end
			local function go(k)
				k = k and base(k)
				if k and SCENES.scenes[k] and not seen[k] then
					seen[k] = true
					table.insert(queue, k)
				end
			end
			for _, p in SCENES.scenes[at].portals or {} do
				if not p.dungeon and not p.weekly and Quests.portalOpen(h.quests, p) then
					go(p.to)
				end
			end
			for _, r in CITY.voyage.routes do
				if r.from == at and Voyage.open(h.quests, r) then
					go(r.to)
				end
			end
		end
		return false
	end
	expect(not reach("r5t", "r6t"), "아직은 도성에 못 간다(배가 닫혀 있다)")
	local at = "r13m"
	for _, def in LINE do
		local function to(scene, what)
			scene = scene and base(scene)
			expect(scene ~= nil and reach(at, scene), ("%s 「%s」 — %s까지 길이 열려 있다(%s → %s)"):format(def.id, def.name, what, at, tostring(scene)))
			at = scene or at
		end
		to(Quests.npcScene(def, def.giver), "주는 사람")
		h.quests[def.id] = { done = false, c = {} }
		for _, st in def.steps do
			to(if st.type == "meet" then Quests.npcScene(def, st.npc) else Quests.stepScene(def, st), "할 일")
		end
		to(Quests.npcScene(def, def.endNpc), "돌려줄 사람")
		h.quests[def.id] = { done = true, c = {} }
	end
end
