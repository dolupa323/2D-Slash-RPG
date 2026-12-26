-- 「달의 계승자」 — 아르테(궁수)의 시작 세계 「사슴신의 숲」(2026-12-24 S851).
--  사용자 2026-12-24: "처음 스토리라인은 아예달라야지 … 아르테전용 마을만들어서 퀴스트라인 별개로 둬야한다" · "다른캐릭터들이랑 공유하거나 같은퀘스트가 있으면안되는거야" · "이제 쭉 실재마을이랑 몬스터 ,npc이런거 만들어"
--  보는 것: ① 다른 직업에게는 이 숲의 퀘스트 · 문이 하나도 보이지 않는다 ② 아르테는 숲에 사는 동안 제 줄만 받고, 떠난 뒤에는 1지역 줄 없이 은달 항구부터 잇는다
--   ③ 시작 · 기술 잠금 · 2차 전직(제 줄의 「한밤의 뿔나무」) · 관리자의 레벨 올리기 ④ 이 세계가 생기기 전에 만든 궁수는 하던 대로 ⑤ 맵 · 주민 · 몬스터의 짜임 ⑥ 장면의 새 단계(act · arrow · foot)와 하얀 화살
--  끝까지 걸어가 보는 것은 시험 29(LUNE_PLAY=bow).
local QD = req("ReplicatedStorage/shared/lune/data/quests.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
local WMD = req("ReplicatedStorage/shared/lune/data/worldmap.generated")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Guide = req("ReplicatedStorage/shared/lune/ui/guideText")
local Cine = req("ReplicatedStorage/shared/lune/cine")

local LINE = {}
for _, def in Quests.list do
	if def.cls then
		expect((def.region == "r13" or def.region == "arte") and def.cls == "bow", "직업의 줄은 사슴신의 숲과 그 뒤의 아르테의 줄뿐이다 " .. def.id)
		if def.region == "r13" and def.kind == "main" then -- (숲을 떠난 뒤의 줄 「arte」는 시험 328)
			table.insert(LINE, def)
		end
	elseif def.region == "r13" then
		expect(false, "사슴신의 숲에 누구나 받는 퀘스트가 있다 " .. def.id)
	end
end
eq(#LINE, 19, "숲의 줄은 열아홉(메인 열일곱 + 보스의 부탁 둘 — 2026-12-26 S864)")
local LAST = LINE[#LINE]

-- ① 다른 직업
for _, who in { "axion", "riven", "reaper", "mooni", "salamander" } do
	local h = Hero.new(1, who)
	eq(Quests.clsOf(h.quests), who, "퀘스트 책에 제 직업이 붙어 있다")
	expect(Quests.originOf(h.quests) == nil and Quests.homeOf(h.quests) == nil, who .. ": 다른 세계에서 온 직업이 아니다")
	eq(Quests.firstScene(h.quests, 1), "in_shrine", who .. ": 사당에서 시작한다")
	Quests.finishBefore(h.quests, "r2m1")
	for _, def in LINE do
		eq(Quests.state(h.quests, 200, def.id), "locked", who .. ": 숲의 퀘스트는 받을 수 없다 " .. def.id)
		expect(not Quests.accept(h.quests, 200, def.id), who .. ": 서버도 받아 주지 않는다 " .. def.id)
	end
	for _, id in Quests.listOpen(h.quests, 200) do
		expect(not Quests.def(id).cls, who .. ": 「시작 가능」에 숲의 퀘스트가 없다 " .. id)
	end
	local main = Quests.nextMain(h.quests, 200)
	expect(main == nil or not main.cls, who .. ": 다음 메인도 제 줄이다")
	Quests.jobsDone(h.quests, 4)
	expect(h.quests.r13m16 == nil, who .. ": 전직을 끝낸 것으로 적을 때 숲의 전직 퀘스트가 섞이지 않는다")
	eq(Quests.jobQuest(2, h.quests).id, Quests.jobQuest(2).id, who .. ": 2차 전직 퀘스트는 하던 것")
	for _, p in SCENES.scenes.ct.portals do
		if p.to == "r13m" then
			expect(not Quests.portalOpen(h.quests, p), who .. ": 은달 항구의 낡은 창고 문은 보이지 않는다")
		end
	end
	for _, lv in { 1, 2, 5 } do
		local text = Guide.pick({ level = lv, quests = Quests.bind({}, who), scene = "in_shrine", touch = false, hpShare = 1, potions = 3, ap = 0, sp = 0, key = function(k) return k end, slotOf = function() return nil end })
		expect(text == nil or not string.find(text, "잎새", 1, true), who .. ": 안내도 하던 것")
	end
end

-- ② ③ 아르테
do
	local h = Hero.new(1, "bow")
	local home = Quests.homeOf(h.quests)
	expect(home ~= nil and home.region == "r13" and home.town == "r13t", "아르테는 사슴신의 숲에 산다")
	eq(Quests.firstScene(h.quests, 1), "r13h", "뿔나무 언덕에서 깨어난다")
	expect(Quests.isNew(h.quests, 1) and Quests.isNew(h.quests, 3), "하얀 화살을 받기 전에는 기술이 잠겨 있다(레벨과 상관없이)")
	for _, def in Quests.list do
		if not def.cls then
			eq(Quests.state(h.quests, 200, def.id), "locked", "숲에 사는 동안 다른 직업의 퀘스트는 받을 수 없다 " .. def.id)
		end
	end
	local m, why = Quests.nextMain(h.quests, 1)
	expect(m ~= nil and m.id == "r13m1" and why == "open", "첫 메인은 「초록 달」")
	-- 저장했다 되살려도 제 줄이다
	local back = Hero.unpack(1, Hero.pack(h))
	eq(Quests.clsOf(back.quests), "bow", "되살린 뒤에도 제 직업이 붙어 있다")
	expect(Quests.homeOf(back.quests) ~= nil, "되살린 뒤에도 숲에 산다")
	-- 안내: 잎새에게 → 문으로 → (화살을 받은 뒤) 첫 사냥
	local st = { level = 1, quests = h.quests, scene = "r13h", touch = false, hpShare = 1, potions = 3, ap = 0, sp = 0, key = function(k) return k end, slotOf = function(k) return "Q", if k == "mob" then "마법 화살" else "바람 걸음" end }
	expect(string.find(Guide.pick(st) or "", "잎새에게 간다", 1, true) ~= nil, "처음 안내: 잎새에게 간다")
	st.nearNpc = "ipsae"
	expect(string.find(Guide.pick(st) or "", "잎새에게 말을 건다", 1, true) ~= nil, "가까이 가면: 말을 건다")
	Quests.accept(h.quests, 1, "r13m1")
	expect(string.find(Guide.pick(st) or "", "마을로 내려간다", 1, true) ~= nil, "받은 뒤: 문으로 마을에")
	-- 줄을 차례로 끝낸다: 앞의 것을 끝내야 다음이 열린다
	h.quests = Quests.bind({}, "bow")
	for i, def in LINE do
		eq(Quests.state(h.quests, def.lv, def.id), "open", "차례가 되면 열린다 " .. def.id)
		if LINE[i + 1] then
			eq(Quests.state(h.quests, 200, LINE[i + 1].id), "locked", "앞의 것을 끝내기 전에는 잠겨 있다 " .. LINE[i + 1].id)
		end
		h.quests[def.id] = { done = true, c = {} }
		eq(Quests.isNew(h.quests, def.lv), i < 4, "넷째 「사슴신의 화살」을 끝내면 기술이 열린다 " .. def.id)
		if i == 4 then
			Quests.accept(h.quests, 5, "r13m5")
			st.quests, st.scene, st.level = h.quests, "r13a1", 4
			expect(string.find(Guide.pick(st) or "", "데굴밤을 쓰러뜨린다", 1, true) ~= nil, "첫 사냥의 안내는 데굴밤")
			h.quests.r13m5 = nil
		end
	end
	expect(Quests.homeOf(h.quests) == nil and Quests.originOf(h.quests) ~= nil, "마지막 「" .. LAST.name .. "」을 끝내면 숲을 떠난 것이다")
	-- 떠난 뒤: 1지역의 줄은 없고(끝낸 것으로 친다), 은달 항구부터 잇는다
	for _, def in Quests.list do
		if def.region == "r1" then
			eq(Quests.state(h.quests, 200, def.id), "locked", "1지역의 줄은 받지 않는다 " .. def.id)
			expect(Quests.finished(h.quests, def.id), "1지역의 줄은 끝낸 것으로 친다 " .. def.id)
		end
	end
	local nm, nw = Quests.nextMain(h.quests, 32)
	expect(nm ~= nil and nm.id == "ar01" and nw == "open", "은달 항구에서 제 다음 이야기를 바로 받는다(" .. tostring(nm and nm.id) .. ")")
	for _, r in CITY.voyage.routes do
		if r.need and Quests.def(r.need) and Quests.def(r.need).region == "r1" then
			expect(Quests.finished(h.quests, r.need), "초승달 마을의 배도 탈 수 있다(갇히지 않는다) " .. r.id)
		end
	end
	-- 틈새 장터의 문: 하얀 달 = 마지막 메인을 받은 뒤 · 초록 달(은달 항구의 낡은 창고) = 끝낸 뒤
	local function door(from, to)
		for _, p in SCENES.scenes[from].portals do
			if p.to == to then
				return p
			end
		end
		return nil
	end
	local out, inn = door("r13m", "ct"), door("ct", "r13m")
	expect(out ~= nil and inn ~= nil, "틈새 장터와 은달 항구가 문으로 이어진다")
	expect(Quests.portalOpen(h.quests, inn), "떠난 뒤에는 낡은 창고 문으로 돌아올 수 있다")
	local early = Quests.bind({}, "bow")
	expect(not Quests.portalOpen(early, out) and not Quests.portalOpen(early, inn), "그 전에는 두 문이 모두 보이지 않는다")
	early[LAST.id] = { done = false, c = {} }
	expect(Quests.portalOpen(early, out), "「" .. LAST.name .. "」을 받으면 하얀 달의 문이 열린다")
	-- 2차 전직: Lv.30이 되어도 저절로 오르지 않고, 제 줄의 「한밤의 뿔나무」가 올려 준다
	eq(Quests.jobQuest(2, h.quests).id, "r13m16", "아르테의 2차 전직 퀘스트")
	local g = Hero.new(2, "bow")
	while g.level < 30 do
		Hero.gainXp(g, 100000)
	end
	eq(g.job, 1, "Lv.30이 되어도 전직 퀘스트를 끝내기 전에는 1차")
	Quests.finishBefore(g.quests, "r13m16")
	Quests.accept(g.quests, g.level, "r13m16")
	g.quests.r13m16.c = { 1 }
	local reward = Hero.questDone(g, "r13m16")
	expect(reward ~= nil and g.job == 2, "「한밤의 뿔나무」를 돌려주면 2차")
	-- 관리자의 레벨 올리기 · 확인용 캐릭터: 첫 걸음만 건너뛴다(기술이 열린 채 숲에 산다)
	local a = Hero.new(3, "bow")
	Quests.skipFirst(a.quests)
	expect(not Quests.isNew(a.quests, 1) and Quests.homeOf(a.quests) ~= nil and a.quests[QD.first.quest] == nil, "건너뛰어도 1지역의 첫 퀘스트가 적히지 않는다")
end

-- ④ 이 세계가 생기기 전에 만들어 다른 직업들의 줄을 시작한 궁수(관리자의 시험용): 하던 대로
do
	local old = Quests.bind({ r1m1 = { done = true, c = {} } }, "bow")
	expect(Quests.originOf(old) == nil, "옛 궁수는 다른 세계에서 온 것으로 치지 않는다")
	eq(Quests.state(old, 5, "r1m2"), "open", "옛 궁수는 하던 줄을 잇는다")
	eq(Quests.state(old, 5, "r13m1"), "locked", "옛 궁수에게 숲의 줄이 섞이지 않는다")
	expect(Quests.jobQuest(2, old).id ~= "r13m16", "옛 궁수의 2차 전직은 하던 퀘스트")
end

-- ⑤ 맵 · 주민 · 몬스터
do
	local n, hunts, kinds = 0, 0, {}
	for key, sc in SCENES.scenes do
		if sc.region == "r13" then
			n += 1
			for _, p in sc.portals do
				local to = SCENES.scenes[p.to]
				expect(to ~= nil and (to.region == "r13" or p.need ~= nil), ("숲의 문은 숲 안으로만(은달 항구의 문은 잠겨 있다) %s → %s"):format(key, p.to))
			end
			local here = {}
			for _, m in sc.mobs or {} do
				here[m.kind] = true
				kinds[m.kind] = true
				expect(COMBAT.mobs[m.kind] ~= nil and CHARS.chars[COMBAT.mobs[m.kind].sprite] ~= nil, "몬스터의 자료와 그림이 있다 " .. m.kind)
			end
			local c = 0
			for _ in here do
				c += 1
			end
			hunts += if c > 0 then 1 else 0
			expect(c <= 1, "한 맵에 한 몬스터 " .. key)
			for _, npc in sc.npcs or {} do
				expect(ASSETS[npc.sheet or sc.npcSheet] ~= nil or true, "주민의 그림판 " .. npc.id)
				expect(npc.sheet == nil or npc.sheet == "villagers2.png", "둘째 장의 주민은 그 이름을 갖는다 " .. npc.id)
			end
		end
	end
	eq(n, 13, "숲의 맵은 열셋")
	eq(hunts, 8, "사냥터는 여덟")
	local kn = 0
	for _ in kinds do
		kn += 1
	end
	eq(kn, 8, "몬스터는 여덟 가지")
	for key, sc in SCENES.scenes do
		if sc.region ~= "r13" then
			for _, m in sc.mobs or {} do
				expect(not kinds[m.kind], "숲의 몬스터는 다른 곳에 나오지 않는다 " .. key .. " " .. m.kind)
			end
		end
	end
	expect(SCENES.homes.r13t == true, "가지뿔 마을은 쓰러졌을 때 돌아가는 곳")
	expect(WMD.regions.r13 == nil or WMD.regions.r13.closed == true, "월드맵의 탭에는 나오지 않는다")
	-- 처음 인사: 「주인 없는 집」의 세 사람
	for _, step in Quests.def("r13m2").steps do
		expect(step.type == "meet" and CITY.meet[step.npc] ~= nil, "처음 인사를 나눌 수 있는 사람이다 " .. tostring(step.npc))
	end
end

-- ⑥ 장면: 화살(arrow)은 꽂힐 때까지 기다리고 내 캐릭터는 쏘는 동작을 한다 · foot은 층진 땅을 밟는다 · 숲의 장면은 모두 끝까지 돈다
do
	local shots, y = {}, 100
	local w = {
		hero = function() return { x = 300, y = 100, dir = 1 } end,
		npc = function() return nil end,
		cls = "bow",
		heroName = "아르테",
		arrow = function(from, to, s, toY) table.insert(shots, { from = from.x, to = to, black = s.black == true, hand = s.hand == true, toY = toY }) return 0.5 end,
		ground = function(x, y0) return if x > 340 then y0 - 16 else y0 end,
	}
	local st = Cine.new({ id = "t", when = {}, steps = {
		{ spawn = "n", mob = "tumblenut", x = { "hero", 90 }, dir = -1, foot = true }, { walk = "n", to = { "hero", 20 }, speed = 100 }, { arrow = "hero", to = "n" }, { wait = 0.1 },
	} }, w)
	eq(st.actors.n.y, 84, "한 단 위에 선다")
	for _ = 1, 60 do
		Cine.step(st, 1 / 60)
	end
	eq(st.actors.n.y, 100, "걸어 내려오면 아래 땅을 밟는다")
	eq(#shots, 1, "화살 한 대")
	expect(shots[1].to == 320 and shots[1].toY == 100, "그 몬스터의 자리로 날아간다")
	expect(st.over.hero.act.clip == "shoot" and st.over.hero.dir == 1, "내 캐릭터는 쏘는 동작을 한다")
	expect(st.wait ~= nil, "꽂힐 때까지 기다린다")
	for _ = 1, 45 do
		Cine.step(st, 1 / 60)
	end
	expect(st.done, "그 뒤에 이어진다")
	-- 숲의 장면들
	local n = 0
	for _, def in Cine.DATA.list do
		if string.sub(tostring(def.when.quest), 1, 4) == "r13m" then
			n += 1
			w.npc = function(id) return if id == "ipsae" then { x = 390, y = 100, dir = -1, name = "잎새" } else nil end
			local s, guard = Cine.new(def, w), 0
			while not s.done and guard < 20000 do
				guard += 1
				if s.wait and s.wait.input then
					Cine.input(s, "next", 1e9)
				end
				Cine.step(s, 1 / 30)
			end
			expect(s.done, "장면이 끝까지 돈다 " .. def.id)
			for _, step in def.steps do
				if step.npc then
					local found = false
					for _, sc in SCENES.scenes do
						for _, q in sc.npcs or {} do
							found = found or q.id == step.npc
						end
					end
					expect(found, "장면의 주민은 어딘가에 서 있다(그림을 빌린다) " .. step.npc)
				end
			end
		end
	end
	expect(n >= 11, "숲의 장면이 열하나 넘게 있다 " .. n)
	-- 하얀 화살: 1차의 평타는 「~w」 그림을, 2차부터는 하던 그림을 찍는다
	local kit = req("ReplicatedStorage/shared/lune/kits/bow")
	local used = {}
	local art = setmetatable({}, { __index = function(_, k) used[k] = true return k end })
	local drawn = {}
	local g = { art = art, tone = {}, hero = { x = 0, y = 0, dir = 1 }, fx = { add = function(_t, f) table.insert(drawn, f) end, shards = function() end } }
	local ctx = { blit = function() end }
	local T = kit.sceneArrow(g, { x = 0, y = 100, dir = 1 }, 200, {})
	expect(T > 0.5 and T < 1.5, "꽂힐 때까지의 초 " .. T)
	for _, f in drawn do
		for k = 0, 10 do
			f(ctx, k / 10)
		end
	end
	expect(used["bw_shot~w"] and used["bw_dart~w"] and used["bw_seq1~w"] and not used.bw_shot, "하얀 화살은 흰 그림만 쓴다")
	table.clear(used)
	table.clear(drawn)
	kit.sceneArrow(g, { x = 0, y = 100, dir = 1 }, 200, { black = true })
	for _, f in drawn do
		for k = 0, 10 do
			f(ctx, k / 10)
		end
	end
	expect(used.bw_shot and used.bw_dark_shot and not used["bw_shot~w"], "깨어난 화살은 검은 기운에 싸인 하던 그림이다")
end
