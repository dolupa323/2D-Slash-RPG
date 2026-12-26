-- 「달의 계승자」 — 시작 지역의 줄은 퀘스트만 따라가도 끊기지 않는다(2026-12-25 S855).
--  사용자 2026-12-25: "아르테 레벨 5에서 가르쳐주세요 퀘스트가 자연스럽게 연결이안되고 뚝끊기잖아 / 뭐해야될지 붕뜨는 부분이 있으면 어떻게하자는거야 처음 게임을 시작하는단계인데"
--  까닭: 공방 questplay.js의 killsFor가 찾아가기 · 인사하기까지 한 마리로 세어 보상이 모자랐다(Lv.5 86%에서 끝나는데 다음은 Lv.6부터). 공방의 검사도 같은 셈을 써서 몰랐다.
--  여기서는 게임의 셈(몬스터의 진짜 경험치)으로 줄을 처음부터 끝까지 따라가, 하나를 끝낼 때마다 다음 퀘스트를 바로 받을 수 있는지 본다.
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")

local mobLv = {}
for _, sc in SCENES.scenes do
	for _, m in sc.mobs or {} do
		mobLv[m.kind] = math.min(mobLv[m.kind] or math.huge, m.lv)
	end
end

for _, set in { { region = "r1", class = "axion" }, { region = "r13", class = "bow" } } do
	local line = {}
	for _, def in Quests.list do
		if def.line and def.region == set.region then
			table.insert(line, def)
		end
	end
	expect(#line >= 14, set.region .. ": 줄이 있다")
	local h = Hero.new(1, set.class)
	if set.region == "r1" then
		Hero.gainXp(h, N.xpNeed(1)) -- (튜토리얼 「달빛 꿈」에서 Lv.2가 되어 나온다)
	end
	for i, def in line do
		eq(Quests.state(h.quests, h.level, def.id), "open", ("%s 「%s」(Lv.%d)을 바로 받는다 — 지금 Lv.%d"):format(def.id, def.name, def.lv, h.level))
		if set.region == "r13" then
			local goal = Quests.goal(h.quests, h.level)
			expect(goal ~= nil and goal.def.id == def.id, "월드맵 · 길찾기가 다음 퀘스트를 가리킨다 " .. def.id)
		end
		for _, st in def.steps do
			if st.type == "kill" or st.type == "gather" then
				local n = if st.type == "gather" then math.floor(st.n / (st.pct / 100)) else st.n
				for _ = 1, n do
					Hero.gainXp(h, Hero.killXp(h, mobLv[st.mob] or def.lv, 1))
				end
			end
		end
		Hero.gainXp(h, def.reward.xp)
		h.quests[def.id] = { done = true, c = {} }
	end
	expect(h.level >= 30, set.region .. ": 줄을 다 끝내면 Lv.30을 넘는다")
end

-- 이어 받기(같은 날 사용자 "퀘스트 하나 마치고 다음 퀘스트 자동길찾기좀해라 자동수락이되던가 … 직업전용마을인데 너무 불편하잖아 초반에"):
--  아르테의 숲은 하나를 돌려주면 다음 것을 그 자리에서 받는다(flow). 주는 사람이 다르면 받는 말의 첫 줄이 누가 왔는지 알려 준다
do
	local WORD = { ipsae = "잎새", gomok = "할아버지", gasi = "옹이", mindeulle = "민들레", sanddalgi = "산딸기" }
	local h = Hero.new(1, "bow")
	local line = {}
	for _, def in Quests.list do
		if def.cls == "bow" and def.region == "arte" then
			-- (숲을 떠난 뒤의 줄은 다른 직업처럼 주는 사람에게서 받는다 — 꿈에서 부르는 둘만 이어 받는다: 시험 328)
		elseif def.cls == "bow" and def.kind == "main" then
			expect(def.flow == true, "이어 받는 줄 " .. def.id)
			table.insert(line, def)
		elseif def.flow then
			expect(false, "다른 줄은 전처럼 주는 사람에게서 받는다 " .. def.id)
		end
	end
	expect(h.quests[line[1].id] == nil, "첫 퀘스트는 잎새에게 말을 걸어 받는다")
	Quests.accept(h.quests, 1, line[1].id)
	for i, def in line do
		expect(h.quests[def.id] ~= nil and not h.quests[def.id].done, ("「%s」을 이미 받아 두었다"):format(def.name))
		for _, st in def.steps do
			if st.type == "kill" then
				for _ = 1, st.n do
					Hero.gainXp(h, Hero.killXp(h, mobLv[st.mob] or def.lv, 1))
				end
			end
		end
		for k, st in def.steps do
			h.quests[def.id].c[k] = st.n
		end
		local reward, why = Hero.questDone(h, def.id)
		expect(reward ~= nil, ("「%s」을 돌려준다 %s"):format(def.name, tostring(why)))
		local nx = line[i + 1]
		if nx then
			eq(Quests.activeCount(h.quests), 1, "한 번에 하나만 하는 중이다")
			if nx.giver ~= def.endNpc then
				local first = nx.offer[1]
				expect(string.sub(first, 1, 1) == "(" and (string.find(first, WORD[nx.giver], 1, true) ~= nil or string.find(first, "낯선 사람", 1, true) ~= nil), ("「%s」: 누가 찾아왔는지 먼저 알려 준다 — %s"):format(nx.name, first))
			end
		else
			eq(Quests.activeCount(h.quests), 0, "마지막 뒤에는 저절로 받는 것이 없다")
		end
	end
	eq(h.job, 2, "줄의 「한밤의 뿔나무」에서 2차 전직")
	-- 이미 만들어 둔 캐릭터: 앞의 것을 끝낸 채 저장돼 있으면 들어올 때 이어 받는다
	local old = Hero.new(3, "bow")
	for i = 1, 5 do
		old.quests[line[i].id] = { done = true, c = {} }
	end
	old.level = 5
	local back = Hero.unpack(3, Hero.pack(old))
	expect(back.quests[line[6].id] ~= nil and not back.quests[line[6].id].done, "Lv.5에서 멈춰 있던 캐릭터는 들어오면 「" .. line[6].name .. "」를 하고 있다")
	-- 다른 직업은 그대로: 저절로 받는 것이 없다
	local other = Hero.new(4, "axion")
	Hero.gainXp(other, 5000)
	eq(Quests.activeCount(other.quests), 0, "다른 직업은 주는 사람에게서 받는다")
end
