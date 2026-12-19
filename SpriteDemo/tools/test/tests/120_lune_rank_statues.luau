-- 「달의 계승자」 — 마을의 랭킹 석상(2026-11-03 사용자 "마을에 랭킹 1,2,3 등 석상 만들자 말걸면 멋진말 나오고"). 보는 것:
--  ① 초승달 마을(town)에 석상 셋(statue 1 · 2 · 3) — 그림 없는 주민(stone)이라 이름표와 말만 · 말이 있다 · 같은 발판(명예의 전당의 섬) ·
--     받침대끼리 겹치지 않는다 · 명예의 전당의 문(포탈 그림)을 가리지 않는다 · 2위 이름표는 한 줄 아래(1위와 겹치지 않게)
--  ② 그림: 받침대 plinth1 ~ 3(1위가 가장 높다) · 다섯 직업의 돌 석상 stone_<직업>이 캐릭터 그림판에 있고 그 판이 로블록스에 올라가 있다
--  ③ client/lune/rankStatues.luau: 들어서면 받침대 셋 · 레벨 판을 받으면 그 직업의 돌 석상이 받침대 윗면에 서고 이름표 = 「레벨 n위 이름」 ·
--     순위가 비면 석상 없이 이름표 「레벨 n위 석상」 · 1위가 바뀌면 석상도 바뀐다 · 떠나면 다 걷는다
--  2026-11-12 사용자 "석상은 150레벨때 찍은 순서대로 랭킹 1,2,3등이 박제되는거야 200확장으로인해서 랭킹변동된다고 석상사람이 바뀌면 안되지":
--   석상은 레벨 판(got.level)이 아니라 Lv.150에 오른 차례의 기록(got.statues — 서버 World.statueRows · 시험 88)을 본다 → 레벨 판이 바뀌어도 그대로
--  ⑤ Lv.200 석상(2026-12-19 S804f — 사용자 "석상은 1~5등까지 / 1등부터 크기 제일크게해서 / 현재 150만랩 동상있는지역은 그대로 … 그 이후지역 마을부터 200만렙 동상"):
--     150 석상이 있는 초승달 마을 · 은달 항구에는 없다 · 3지역부터의 마을 아홉 곳에 다섯씩(순위 1 ~ 5 · 그림 없는 주민 · 말 · 같은 발판) ·
--     크기(S804g 사용자 "너무 크잖아 크기조절해야지") = 1위 1.4 · 2 · 3위 1.2 · 4 · 5위 1.0(땅이 좁은 마을은 0.2 · 0.4 작게) · 받침대끼리 6점 넘게 떨어진다(S804g "좀 거리를두고") ·
--     받침대 ped200_1 ~ 5 · 돌 석상 stone200_<직업>(기준점 = 두 발의 가운데 — S804g "석상 받침에 정확하게 발부분이 위치해서")이 올라가 있다 ·
--     rankStatues가 크기대로 받침대 · 석상을 세우고(1위가 맨 앞) got.statues200을 본다(got.statues가 아니다) · 이름표 「Lv.200 n위 이름」
--  ⑥ 2026-12-19 S804h(사용자 "받침대 크기 더줄여야해" · "석상들 진짜 석상같아야해" · "그림채가 약간 우리개임이랑 안맞는데?"): 돌 석상 = 새 그림(주인공과 같은 점) —
--     받침대 0.8배(PED150 · PED200) · 기준점 = 두 발의 가운데
--  ⑦ 2026-12-19 S804i(사용자 "크기는? 등수에따라 받침대 크기는 다른데 석상크기는 똑같네"): 사람도 순위의 크기 — Lv.200 1위 1.4 · 2 · 3위 1.2 · 4 · 5위 1배 ·
--     Lv.150 1위 1.4 · 2위 1.2 · 3위 1배(FIG200 · FIG150 — 마을의 크기와 상관없다). 말풍선 높이 · 이웃 석상의 사람끼리 · 문은 그 크기로 잰다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local ASSETS = req("ReplicatedStorage/shared/lune/data/assets.generated")
local PORTAL = req("ReplicatedStorage/shared/lune/data/portal.generated")
local CLASSES = { "axion", "riven", "reaper", "mooni", "salamander" }

-- ① 마을의 석상 셋
local town = SCENES.scenes.town
local statues = {}
for _, n in town.npcs or {} do
	if n.statue then
		statues[n.statue] = n
	end
end
for rank = 1, 3 do
	local n = statues[rank]
	expect(n ~= nil, ("마을에 %d위 석상"):format(rank))
	if n then
		expect(n.stone == true, ("%d위 석상은 그림 없는 주민(받침대 · 석상은 rankStatues가 그린다)"):format(rank))
		expect(typeof(n.lines) == "table" and #n.lines >= 1, ("%d위 석상에 말을 걸면 말이 나온다"):format(rank))
		expect(string.find(n.role, tostring(rank), 1, true) ~= nil, ("%d위 석상의 구실에 순위"):format(rank))
	end
end
if statues[1] and statues[2] and statues[3] then
	expect(statues[1].y == statues[2].y and statues[2].y == statues[3].y, "셋이 같은 발판 위")
	eq(statues[2].tagRow, 1, "2위 이름표는 한 줄 아래(1위와 30점 떨어져 있다)")
	-- 받침대의 폭(그림판) — 왼쪽부터 늘어놓고 겹치지 않는가
	local spans = {}
	for rank = 1, 3 do
		local n, c = statues[rank], CHARS.chars["plinth" .. rank]
		if c then
			table.insert(spans, { a = n.x - c.ox, b = n.x - c.ox + c.fw, rank = rank })
		end
	end
	table.sort(spans, function(p, q)
		return p.a < q.a
	end)
	for i = 2, #spans do
		expect(spans[i - 1].b <= spans[i].a, ("받침대 %d위 · %d위가 겹치지 않는다"):format(spans[i - 1].rank, spans[i].rank))
	end
	-- 같은 발판의 문(명예의 전당) — 포탈 그림 폭 안에 받침대가 들지 않는다
	local door = nil
	for _, p in town.portals or {} do
		if math.abs(p.y - statues[1].y) < 4 and p.x > spans[1].a - 40 and p.x < spans[#spans].b + 40 then
			door = p
		end
	end
	expect(door ~= nil, "석상 곁에 명예의 전당의 문")
	if door then
		local half = PORTAL.w / 2
		for _, s in spans do
			expect(s.b <= door.x - half or s.a >= door.x + half, ("%d위 받침대가 문을 가리지 않는다"):format(s.rank))
		end
	end
end

-- ①-2 은달 항구(2026-11-03 사용자 "석상 은달항구에도 만들어주고"): 3층 대영주의 성 앞에 셋 · 순위의 구실 · 말은 마을의 것과 같다 · 받침대끼리 · 성의 문과 겹치지 않는다
do
	local ct = SCENES.scenes.ct
	local got = {}
	for _, n in ct.npcs or {} do
		if n.statue then
			got[n.statue] = n
		end
	end
	local door = nil
	for _, p in ct.portals or {} do
		if p.to == "ct_castle" then
			door = p
		end
	end
	expect(door ~= nil, "은달 항구에 대영주의 성 문")
	local spans = {}
	for rank = 1, 3 do
		local n, t = got[rank], statues[rank]
		expect(n ~= nil and n.stone == true, ("은달 항구에 %d위 석상"):format(rank))
		if n and t then
			eq(n.role, t.role, ("%d위 석상의 구실 = 마을의 것"):format(rank))
			eq(table.concat(n.lines, "/"), table.concat(t.lines, "/"), ("%d위 석상의 말 = 마을의 것"):format(rank))
			eq(n.tagRow, t.tagRow, ("%d위 이름표 줄 = 마을의 것"):format(rank))
			expect(door ~= nil and n.y == door.y, ("%d위 석상이 성 문과 같은 층(3층)"):format(rank))
			local c = CHARS.chars["plinth" .. rank]
			table.insert(spans, { a = n.x - c.ox, b = n.x - c.ox + c.fw, rank = rank })
		end
	end
	table.sort(spans, function(p, q)
		return p.a < q.a
	end)
	for i = 2, #spans do
		expect(spans[i - 1].b <= spans[i].a, ("은달 항구: 받침대 %d위 · %d위가 겹치지 않는다"):format(spans[i - 1].rank, spans[i].rank))
	end
	if door then
		for _, sp in spans do
			expect(sp.b <= door.x - PORTAL.w / 2 or sp.a >= door.x + PORTAL.w / 2, ("은달 항구: %d위 받침대가 성 문을 가리지 않는다"):format(sp.rank))
		end
	end
end

-- ② 그림판과 판
local function uploaded(c)
	local ok = c ~= nil
	for _, clip in (c and c.clips or {}) do
		for _, f in clip.frames do
			if f then
				local file = CHARS.pages[f[1]]
				ok = ok and ASSETS[file] ~= nil and ASSETS[file] ~= ""
			end
		end
	end
	return ok
end
local hs = {}
for rank = 1, 3 do
	local c = CHARS.chars["plinth" .. rank]
	expect(c ~= nil and c.clips.idle ~= nil and #c.clips.idle.frames == 1, ("받침대 plinth%d(서 있는 한 장)"):format(rank))
	expect(uploaded(c), ("받침대 plinth%d의 판이 올라가 있다"):format(rank))
	hs[rank] = c and c.fh or 0
end
expect(hs[1] > hs[2] and hs[2] > hs[3], "1위 받침대가 가장 높고 3위가 가장 낮다")
for _, cls in CLASSES do
	local c = CHARS.chars["stone_" .. cls]
	expect(c ~= nil and c.clips.idle ~= nil, ("돌 석상 stone_%s"):format(cls))
	expect(uploaded(c), ("돌 석상 stone_%s의 판이 올라가 있다"):format(cls))
	expect(c and c.oy == c.fh, ("돌 석상 stone_%s의 발밑 = 그림의 밑"):format(cls))
	-- 2026-12-19 S804h 사용자 "150석상도 똑같이 고치고": 기준점 = 맨 밑 줄 두 발의 가운데(전에는 그림 폭의 가운데라 발이 받침대 가운데에서 0.5 ~ 4.5점 비켜 섰다)
	local c2 = CHARS.chars["stone200_" .. cls]
	expect(c and c2 and (c.ox * 2) % 1 == 0 and c.ox > 2 and c.ox < c.fw - 2 and c.ox == c2.ox, ("돌 석상 stone_%s의 기준점 = 두 발의 가운데(stone200_과 같은 값)"):format(cls))
end

-- ③ 게임에서 세우기(화면 없이)
local made = {}
MOCK("Client/lune/sprite", {
	sizeOn = function(size)
		return size -- (화면 배율이 없는 시험 — 그대로)
	end,
	new = function(parent, who, z)
		local sp = { who = who, z = z, parent = parent, label = {} }
		function sp.set(_, clip, f, x, y, dir, scale)
			sp.clip, sp.f, sp.x, sp.y, sp.dir, sp.scale = clip, f, x, y, dir, scale
		end
		function sp.destroy()
			sp.gone = true
		end
		table.insert(made, sp)
		return sp
	end,
})
MOCK("Client/lune/stage", {
	group = function(_, name, z)
		local f = { Name = name, z = z }
		function f.Destroy()
			f.gone = true
		end
		return f
	end,
})
local answer = { level = { { name = "레벨판1위", class = "riven" } }, statues = { { name = "가나다", class = "mooni" }, { name = "라마", class = "axion" }, false } } -- (레벨 판의 1위는 석상과 다른 사람)
local asked = 0
MOCK("ReplicatedStorage/shared/lune/net/net", {
	Invoke = function(name)
		if name == "Rank" then
			asked += 1
			return answer
		end
		return nil
	end,
})
local Statues = req("Client/lune/rankStatues")
local view = { world = {}, npcs = {} }
for rank = 1, 3 do
	local n = statues[rank]
	if n then
		local tag = { text = "" }
		function tag.SetText(_, t)
			tag.text = t
		end
		table.insert(view.npcs, { def = n, tag = tag })
	end
end
table.insert(view.npcs, { def = { id = "someone", x = 10, y = 10 }, tag = {} }) -- 석상이 아닌 주민은 건드리지 않는다
Statues.enter(view)
local bases = {}
for _, sp in made do
	if string.sub(sp.who, 1, 6) == "plinth" then
		bases[tonumber(string.sub(sp.who, 7))] = sp
	end
end
for rank = 1, 3 do
	local b, n = bases[rank], statues[rank]
	expect(b ~= nil and n ~= nil and b.x == n.x and b.y == n.y, ("%d위 받침대가 그 자리(발밑)"):format(rank))
end
Statues.update()
eq(asked, 1, "들어서면 레벨 판을 묻는다")
local figs = {}
for _, sp in made do
	if string.sub(sp.who, 1, 6) == "stone_" and not sp.gone then
		table.insert(figs, sp)
	end
end
eq(#figs, 2, "순위가 둘이면 석상 둘")
local function figOf(rank)
	for _, sp in figs do
		local n = statues[rank]
		if n and sp.x == n.x then
			return sp
		end
	end
	return nil
end
local f1, f2 = figOf(1), figOf(2)
expect(f1 ~= nil and f1.who == "stone_mooni", "1위 = 그 사람의 직업(무니)의 돌 석상")
expect(f2 ~= nil and f2.who == "stone_axion", "2위 = 액시온의 돌 석상")
if f1 and statues[1] then
	eq(f1.y, statues[1].y - CHARS.chars.plinth1.oy * Statues.PED150, "석상은 (줄인) 받침대의 윗면에 선다")
	eq(f1.scale, 1.4, "Lv.150 1위 석상의 크기 = 1.4배(S804i — 순위의 크기)")
	eq(f1.dir, statues[1].dir or 1, "석상은 설계의 쪽을 본다")
end
eq(f2 and f2.scale, 1.2, "Lv.150 2위 석상의 크기 = 1.2배(S804i)")
expect(figOf(3) == nil, "순위가 비면 석상 없이 받침대만")
local tags = {}
for _, v in view.npcs do
	if v.def.statue then
		tags[v.def.statue] = v.tag.text
	end
end
eq(tags[1], statues[1].role .. " 가나다", "1위 이름표 = 「레벨 1위 이름」")
eq(tags[2], statues[2].role .. " 라마", "2위 이름표")
eq(tags[3], statues[3].role .. " " .. statues[3].name, "빈 순위의 이름표 = 「레벨 3위 석상」")
-- 1위가 바뀌었다(만렙 최초 달성 등) → 곧 다시 묻고 석상을 바꾼다
answer = { level = { { name = "Lv200사람", class = "riven" } }, statues = { { name = "새1위", class = "reaper" }, { name = "라마", class = "axion" }, { name = "셋째", class = "salamander" } } }
Statues.soon()
Statues.update()
eq(asked, 2, "soon → 다시 묻는다")
local live = {}
for _, sp in made do
	if string.sub(sp.who, 1, 6) == "stone_" and not sp.gone then
		live[sp.x] = sp.who
	end
end
eq(live[statues[1].x], "stone_reaper", "1위 석상이 새 사람의 직업으로 바뀐다")
eq(live[statues[3].x], "stone_salamander", "3위가 생기면 석상이 선다")
expect(live[statues[1].x] ~= "stone_riven", "레벨 판의 1위(Lv.200 · 리븐)는 석상에 서지 않는다")
Statues.update()
eq(asked, 2, "다시 묻는 것은 60초에 한 번")
Statues.leave()
Statues.update()
eq(asked, 2, "떠나면 묻지 않는다")

-- ④ 석상이 될 뻔한 돌(2026-11-07 사용자: "랭킹석상 옆에 약간 찌그러진 돌 추가하고 말걸면 석상이 될뻔한 돌이다. 이렇게 나오게해줘"):
--  마을의 석상 곁(같은 발판 · 3위 받침대와 겹치지 않는다 · 섬 안) · 그림 없는 주민 + rock = statue_rock · 말 = 사용자의 말 그대로 · 이름표는 이름만(구실이 비었다) ·
--  그림판에 있고 올라가 있다 · rankStatues가 그 자리에 그린다 · 3위와 사이에 서면 가까운 쪽(↑)
local rockNpc = nil
for _, n in town.npcs or {} do
	if n.rock then
		rockNpc = n
	end
end
expect(rockNpc ~= nil and rockNpc.rock == "statue_rock" and rockNpc.stone == true, "마을에 석상이 될 뻔한 돌(그림 없는 주민 + 돌 그림)")
if rockNpc then
	eq(rockNpc.lines and rockNpc.lines[1], "석상이 될뻔한 돌이다.", "말을 걸면 「석상이 될뻔한 돌이다.」")
	eq(rockNpc.role, "", "구실이 비었다(이름표 = 이름만)")
	local c = CHARS.chars.statue_rock
	expect(c ~= nil and c.clips.idle ~= nil and #c.clips.idle.frames == 1 and uploaded(c), "돌 그림 statue_rock이 그림판에 있고 올라가 있다")
	if c and statues[3] then
		local p3 = CHARS.chars.plinth3
		eq(rockNpc.y, statues[3].y, "석상과 같은 발판 위")
		expect(statues[3].x - p3.ox + p3.fw <= rockNpc.x - c.ox, "3위 받침대와 겹치지 않는다")
		expect(rockNpc.x - c.ox + c.fw <= 832, "명예의 전당의 섬(832점까지) 안")
		expect(c.fh < CHARS.chars.plinth3.fh + 10, "석상보다 훨씬 낮다(받침대 높이 언저리)")
	end
	expect(rockNpc.tagRow == 1, "이름표는 한 줄 아래(3위의 이름표와 겹치지 않게)")
	-- rankStatues가 그 자리에 돌을 그린다 · 순위가 바뀌어도 건드리지 않는다
	table.clear(made)
	Statues.enter({ world = {}, npcs = { { def = rockNpc, tag = {} } } })
	local rockSp = nil
	for _, sp in made do
		if sp.who == "statue_rock" then
			rockSp = sp
		end
	end
	expect(rockSp ~= nil and rockSp.x == rockNpc.x and rockSp.y == rockNpc.y and rockSp.dir == -1, "돌이 그 자리(발밑)에 그려진다(그린 그대로)")
	Statues.leave()
	-- ↑: 3위와 돌 사이에서는 가까운 쪽(게임 client/lune/sceneView.luau의 npcNear와 같은 규칙 — 30점 안에서 가장 가까운 주민. 이 시험의 가짜 모듈로는 sceneView를 불러올 수 없어 규칙을 옮겨 본다)
	local mid = math.floor((statues[3].x + rockNpc.x) / 2)
	local function near(x)
		local best, bestD = nil, 30
		for _, d in { statues[3], rockNpc } do
			local dd = math.abs(d.x - x)
			if dd < bestD then
				best, bestD = d, dd
			end
		end
		return best
	end
	expect(near(rockNpc.x) == rockNpc and near(mid + 2) == rockNpc and near(mid - 2) == statues[3], "돌 앞에서 ↑ = 돌 · 3위 앞에서 ↑ = 3위")
end

-- ⑤ Lv.200 석상(2026-12-19 S804f)
local TOWN150 = { town = true, city = true } -- (150 석상이 있는 곳 — 그대로)
local towns200 = {}
for id, sc in SCENES.scenes do
	local five = {}
	for _, n in sc.npcs or {} do
		if n.statue200 then
			expect(five[n.statue200] == nil, ("%s: Lv.200 %d위 석상이 둘"):format(id, n.statue200))
			five[n.statue200] = n
		end
	end
	if next(five) then
		table.insert(towns200, id)
		expect(not TOWN150[id], ("%s: 150 석상이 있는 곳에는 Lv.200 석상이 없다"):format(id))
		for rank = 1, 5 do
			local n = five[rank]
			expect(n ~= nil, ("%s: Lv.200 %d위 석상"):format(id, rank))
			if n then
				expect(n.stone == true and n.statue == nil, ("%s: %d위는 그림 없는 주민(Lv.200 석상만)"):format(id, rank))
				expect(typeof(n.lines) == "table" and #n.lines >= 1, ("%s: %d위에 말을 걸면 말"):format(id, rank))
				eq(n.role, ("Lv.200 %d위"):format(rank), ("%s: %d위의 구실"):format(id, rank))
				eq(n.y, five[1] and five[1].y, ("%s: %d위가 1위와 같은 발판"):format(id, rank))
				if five[1] and rank > 1 then
					local DROP = { 0, 2, 2, 4, 4 } -- (1위 1.4 · 2 · 3위 1.2 · 4 · 5위 1.0 — 0.1배 단위)
					eq(math.floor((five[1].size - n.size) * 10 + 0.5), DROP[rank], ("%s: %d위는 1위보다 %0.1f배 작다"):format(id, rank, DROP[rank] / 10))
				end
			end
		end
		if five[1] then
			local s1 = five[1].size
			expect(s1 == 1.4 or s1 == 1.2 or s1 == 1.0, ("%s: 1위 크기 1.4(땅이 좁으면 1.2 · 1.0) — %s"):format(id, tostring(s1)))
		end
		-- 받침대끼리 떨어져 선다(S804g 사용자 "석상끼리 너무 붙어있어서 … 좀 거리를두고"): 받침대(ped200 폭 x 크기)의 끝끼리 6점 넘게 · 이름표는 화면마다 줄을 센다(아래 tagRows)
		for a = 1, 5 do
			for b = a + 1, 5 do
				local na, nb = five[a], five[b]
				local ca, cb = CHARS.chars["ped200_" .. a], CHARS.chars["ped200_" .. b]
				if na and nb and ca and cb then
					local function on(v) -- (1080p — 한 점 = 화면 5화소의 배수: Sprite.sizeOn)
						return math.floor(5 * v + 0.5) / 5
					end
					local gap = math.abs(na.x - nb.x) - (ca.fw * on(na.size * Statues.PED200) + cb.fw * on(nb.size * Statues.PED200)) / 2 -- (그리는 받침대의 폭 — S804h 전에는 넉넉히 size배로 쟀다: 사람이 1배가 되어 받침대보다 넓어진 뒤로는 사람끼리의 사이(아래)가 더 좁다)
					expect(gap > 5.9, ("%s: %d위 · %d위 받침대가 떨어져 선다(사이 %0.1f점)"):format(id, a, b, gap))
				end
			end
		end
	end
end
table.sort(towns200)
eq(#towns200, 9, "Lv.200 석상은 마을 아홉 곳(" .. table.concat(towns200, ",") .. ")")
for rank = 1, 5 do
	local c = CHARS.chars["ped200_" .. rank]
	expect(c ~= nil and c.clips.idle ~= nil and #c.clips.idle.frames == 1, ("받침대 ped200_%d(서 있는 한 장)"):format(rank))
	expect(uploaded(c), ("받침대 ped200_%d의 판이 올라가 있다"):format(rank))
	expect(c and c.ox == c.fw / 2 and c.oy == c.fh, ("받침대 ped200_%d의 기준점 = 밑 가운데"):format(rank))
end
expect(CHARS.chars.plinth4 == nil and CHARS.chars.plinth5 == nil, "예전 Lv.200 4 · 5위 받침대(plinth4 · 5)는 빠졌다")
for _, cls in CLASSES do
	local c, c0 = CHARS.chars["stone200_" .. cls], CHARS.chars["stone_" .. cls]
	expect(c ~= nil and c.clips.idle ~= nil and uploaded(c), ("Lv.200 돌 석상 stone200_%s(판이 올라가 있다)"):format(cls))
	if c and c0 then
		expect(c.fw == c0.fw and c.fh == c0.fh and c.oy == c.fh, ("stone200_%s = stone_%s와 같은 그림 · 발밑 = 그림의 밑"):format(cls, cls))
		expect((c.ox * 2) % 1 == 0 and c.ox > 2 and c.ox < c.fw - 2, ("stone200_%s의 기준점 = 두 발 사이 틈의 가운데(%s)"):format(cls, tostring(c.ox)))
	end
end
-- 말풍선 · 머리 위 표시의 높이 h(2026-12-19 S804h — 사람이 1배가 되어 석상이 커졌다): 1080p로 그린 받침대 + 가장 큰 돌 석상의 키보다 높고, 6점 넘게 뜨지 않는다(Lv.150 · Lv.200 모두)
do
	local figH = 0
	for _, cls in CLASSES do
		local c = CHARS.chars["stone_" .. cls]
		figH = math.max(figH, c and c.fh or 0)
	end
	local function on(v) -- (1080p — 한 점 = 화면 5화소의 배수: Sprite.sizeOn)
		return math.floor(5 * v + 0.5) / 5
	end
	for id, sc in SCENES.scenes do
		for _, n in sc.npcs or {} do
			local ped = if n.statue200 then CHARS.chars["ped200_" .. n.statue200] elseif n.statue then CHARS.chars["plinth" .. n.statue] else nil
			if ped then
				local fig = if n.statue200 then Statues.FIG200[n.statue200] else Statues.FIG150[n.statue] -- (S804i — 사람도 순위의 크기)
				local top = ped.fh * on(if n.statue200 then n.size * Statues.PED200 else Statues.PED150) + figH * on(fig)
				expect(typeof(n.h) == "number" and n.h >= top and n.h <= top + 6, ("%s: %s 말풍선 높이 h %s(받침대 + 가장 큰 석상 %0.1f점)"):format(id, tostring(n.role), tostring(n.h), top))
			end
		end
	end
end
-- 이웃 석상의 사람끼리 · 문(S804h — 사람이 1배가 되어 받침대보다 넓다: 리퍼의 낫은 발에서 17.5점): 어떤 직업이 서도 닿지 않고, 같은 층의 문 그림을 가리지 않는다
do
	local function span(n, cls) -- (그리는 자리의 왼쪽 · 오른쪽 끝 — 보는 쪽 dir ≥ 0이면 뒤집어 그린다: rankStatues · Sprite:set · 순위의 크기 FIG200 · FIG150 — S804i)
		local c = CHARS.chars["stone_" .. cls]
		local s = math.floor(5 * (if n.statue200 then Statues.FIG200[n.statue200] else Statues.FIG150[n.statue]) + 0.5) / 5
		if (n.dir or 1) >= 0 then
			return n.x - (c.fw - c.ox) * s, n.x + c.ox * s
		end
		return n.x - c.ox * s, n.x + (c.fw - c.ox) * s
	end
	local checked = 0
	for id, sc in SCENES.scenes do
		local st = {}
		for _, n in sc.npcs or {} do
			if n.statue or n.statue200 then
				table.insert(st, n)
			end
		end
		table.sort(st, function(p, q)
			return p.x < q.x
		end)
		for i = 2, #st do
			local worst = math.huge
			for _, ca in CLASSES do
				for _, cb in CLASSES do
					local _, ra = span(st[i - 1], ca)
					local lb = span(st[i], cb)
					worst = math.min(worst, lb - ra)
				end
			end
			checked += 1
			expect(worst >= 0.9, ("%s: %s · %s 석상의 사람이 닿지 않는다(가장 좁을 때 %0.1f점)"):format(id, st[i - 1].id, st[i].id, worst))
		end
		for _, n in st do
			for _, p in sc.portals or {} do
				if math.abs(p.y - n.y) < 4 then
					for _, cls in CLASSES do
						local l, r = span(n, cls)
						expect(r <= p.x - PORTAL.w / 2 or l >= p.x + PORTAL.w / 2, ("%s: %s 석상(%s)이 문 %s 그림을 가리지 않는다"):format(id, n.id, cls, tostring(p.to)))
					end
				end
			end
		end
	end
	expect(checked >= 9 * 4 + 2 * 2, ("이웃 석상 사이를 쟀다(%d쌍)"):format(checked))
end
-- 세우기: 다섯(크기 · 층 · 받침대 윗면 · got.statues200)
local five = {}
for _, n in SCENES.scenes[towns200[1]].npcs do
	if n.statue200 then
		five[n.statue200] = n
	end
end
table.clear(made)
local view2 = { world = {}, npcs = {} }
local TAG_W = { 150, 96, 120, 140, 104 } -- (이름표의 폭 — 화면 틀의 점 · 순위마다 다르게)
for rank = 1, 5 do
	local tag = { text = "" }
	function tag.SetText(_, t)
		tag.text = t
	end
	local rec = { label = { Width = TAG_W[rank] }, wx = five[rank].x, wy = five[rank].y, dy = 4 + (five[rank].tagRow or 0) * 13 } -- (sceneView의 tagRec와 같은 꼴)
	table.insert(view2.npcs, { def = five[rank], tag = tag, tagRec = rec })
end
answer = { statues = { { name = "백오십", class = "riven" } }, statues200 = { { name = "첫이백", class = "axion" }, { name = "둘이백", class = "mooni" }, false, { name = "넷이백", class = "reaper" } } }
asked = 0
Statues.enter(view2)
local base2, fig2 = {}, {}
for _, sp in made do
	local r = string.match(sp.who, "^ped200_(%d)$")
	if r then
		base2[tonumber(r)] = sp
	end
end
for rank = 1, 5 do
	local b, n = base2[rank], five[rank]
	expect(b ~= nil and b.x == n.x and b.y == n.y and b.dir == -1, ("Lv.200 %d위 받침대(ped200_%d)가 그 자리"):format(rank, rank))
	eq(b and b.scale, n.size * Statues.PED200, ("Lv.200 %d위 받침대의 크기 = size(%s)의 PED200배"):format(rank, tostring(n.size)))
end
eq(Statues.PED200, 0.8, "Lv.200 받침대 = size의 0.8배(S804h — 공방 luneTab.js와 같은 수)")
eq(table.concat(Statues.FIG200, ","), "1.4,1.2,1.2,1,1", "Lv.200 돌 석상 = 1위 1.4 · 2 · 3위 1.2 · 4 · 5위 1배(S804i — 공방 luneTab.js와 같은 수)")
eq(Statues.PED150, 0.8, "Lv.150 받침대 = 0.8배(공방 luneTab.js와 같은 수)")
eq(table.concat(Statues.FIG150, ","), "1.4,1.2,1", "Lv.150 돌 석상 = 1위 1.4 · 2위 1.2 · 3위 1배(S804i — 공방 luneTab.js와 같은 수)")
for rank = 1, 4 do
	expect(base2[rank] and base2[rank + 1] and base2[rank].z > base2[rank + 1].z, ("%d위가 %d위보다 앞(이웃과 겹치는 곳)"):format(rank, rank + 1))
end
Statues.update()
eq(asked, 1, "Lv.200 석상도 들어서면 묻는다")
for _, sp in made do
	if string.sub(sp.who, 1, 9) == "stone200_" and not sp.gone then
		for rank = 1, 5 do
			if sp.x == five[rank].x then
				fig2[rank] = sp
			end
		end
	end
end
eq(fig2[1] and fig2[1].who, "stone200_axion", "Lv.200 1위 = got.statues200의 1위(액시온) — 150 석상의 사람(리븐)이 아니다")
eq(fig2[2] and fig2[2].who, "stone200_mooni", "Lv.200 2위 = 무니")
expect(fig2[3] == nil and fig2[5] == nil, "빈 순위(3 · 5위)는 받침대만")
eq(fig2[4] and fig2[4].who, "stone200_reaper", "Lv.200 4위 = 리퍼")
for _, rank in { 1, 2, 4 } do
	local f, n = fig2[rank], five[rank]
	if f then
		eq(f.y, n.y - CHARS.chars["ped200_" .. rank].oy * (n.size * Statues.PED200), ("Lv.200 %d위 석상은 받침대의 윗면에 선다"):format(rank))
		eq(f.scale, Statues.FIG200[rank], ("Lv.200 %d위 석상의 크기 = 순위의 크기(S804i — 마을의 크기와 상관없다)"):format(rank))
		eq(f.dir, n.dir or 1, ("Lv.200 %d위 석상은 설계의 쪽을 본다"):format(rank))
		expect(f.z == base2[rank].z + 1 and (rank == 1 or f.z < base2[rank - 1].z), ("Lv.200 %d위 석상은 제 받침대 바로 위 · 앞 순위의 받침대 뒤"):format(rank))
	end
end
eq(view2.npcs[1].tag.text, "Lv.200 1위 첫이백", "Lv.200 1위 이름표 = 「Lv.200 1위 이름」")
eq(view2.npcs[4].tag.text, "Lv.200 4위 넷이백", "Lv.200 4위 이름표")
eq(view2.npcs[3].tag.text, "Lv.200 3위 석상", "빈 순위의 이름표 = 「Lv.200 3위 석상」")
-- 이름표의 줄(2026-12-19 S804g — 사용자 "석상끼리 너무 붙어있어서 닉네임 나열하면 너무 겹치잖아"): 전에는 자료의 tagRow로 늘 세 줄 →
--  이제는 발밑의 첫 줄 · 같은 줄의 이웃과 겹칠 때만 한 줄 아래(1위부터 윗줄 · 화면의 배율 · 이름의 폭으로 센다)
do
	local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
	local H = Layout.TAG.h
	local function check(items, ratio, what)
		local rows = Statues.tagRows(items, ratio)
		for i, a in items do
			local ra = rows[i]
			expect(typeof(ra) == "number" and ra >= 0, what .. (": %d위의 줄"):format(a.rank))
			if a.rank == 1 then
				eq(ra, 0, what .. ": 1위는 늘 첫 줄")
			end
			for j, b in items do
				if i < j and ra == rows[j] then
					expect(math.abs(a.x - b.x) * ratio >= (a.w + b.w) / 2 + Statues.TAG_GAP, what .. (": %d위 · %d위 이름표가 같은 줄에서 겹치지 않는다"):format(a.rank, b.rank))
				end
			end
			-- 내려간 줄이면 그 위의 줄마다 앞 순위의 이름표와 겹쳐서다(괜히 내려가지 않는다)
			for up = 0, ra - 1 do
				local hit = false
				for j, b in items do
					if b.rank < a.rank and rows[j] == up and math.abs(a.x - b.x) * ratio < (a.w + b.w) / 2 + Statues.TAG_GAP then
						hit = true
					end
				end
				expect(hit, what .. (": %d위가 %d줄에 오르지 못한 까닭이 있다"):format(a.rank, up))
			end
		end
		return rows
	end
	local far = check({ { x = 0, w = 140, rank = 4 }, { x = 60, w = 140, rank = 2 }, { x = 120, w = 140, rank = 1 }, { x = 180, w = 140, rank = 3 }, { x = 240, w = 140, rank = 5 } }, 3, "넉넉히 떨어짐(PC)")
	for i = 1, 5 do
		eq(far[i], 0, "넉넉히 떨어지면 다섯 다 첫 줄")
	end
	local near = check({ { x = 0, w = 150, rank = 4 }, { x = 40, w = 150, rank = 2 }, { x = 80, w = 150, rank = 1 }, { x = 120, w = 150, rank = 3 }, { x = 160, w = 150, rank = 5 } }, 2, "붙어 섬(폰 · 긴 이름)")
	expect(near[2] == 1 and near[4] == 1, "1위의 곁(2 · 3위)은 한 줄 아래")
	check({ { x = 0, w = 260, rank = 1 }, { x = 1, w = 260, rank = 2 }, { x = 2, w = 260, rank = 3 }, { x = 3, w = 260, rank = 4 }, { x = 4, w = 260, rank = 5 } }, 2, "한 자리에 다섯")
	-- 매 화면: 그 장면의 다섯 이름표가 제 줄로(sceneView의 tagRec.dy — 첫 줄 = 발밑 4점)
	local StageM = req("Client/lune/stage")
	for _, ratio in { 3, 2.5, 2 } do
		StageM.ratio = ratio
		Statues.update()
		local items = {}
		for rank = 1, 5 do
			items[rank] = { x = five[rank].x, w = TAG_W[rank], rank = rank }
		end
		local rows = check(items, ratio, ("마을 %s · 배율 %s"):format(towns200[1], tostring(ratio)))
		for rank = 1, 5 do
			eq(view2.npcs[rank].tagRec.dy, 4 + rows[rank] * H, ("배율 %s: Lv.200 %d위 이름표가 제 줄에"):format(tostring(ratio), rank))
		end
	end
	StageM.ratio = 1
end
Statues.leave()
