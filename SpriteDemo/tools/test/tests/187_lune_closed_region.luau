-- 「달의 계승자」 — 아직 열지 않은 지역(닫힌 지역)은 여느 사람에게 보이지 않는다(2026-11-21).
--  사용자: "윤슬이후 중세느낌 신지역이랑 … 비공개 잘되어있는지?" · "… 메이플스토리의 오르비스 맵 정도의 규모여야하고 … 물론 공개는아직안할거고"
--  6지역 「백석 도성」을 8장 → 22장으로 넓히며(맵 14 · 몬스터 10 · 주민 5 · 부탁 12) 새로 생긴 것이 하나도 새지 않는지 — 지역의 이름을 적지 않고
--  (2026-11-27 사용자 "오케이 1,2,3 작업해" — 6지역을 열었다: 이제 닫힌 지역은 7지역 「태엽 고원」 · 6지역은 열린 것을 본다)
--  「닫힌 지역(지도 자료의 closed)」 모두에 대해 본다(다음 지역이 닫힌 채 더해져도 그대로 쓴다).
--  보는 것(LUNE_PLAN S484의 목록): ① 문 ② 탈것 ③ 역마차 ④ 퀘스트 ⑤ 일일 의뢰 ⑥ 업적 ⑦ 지도의 탭 · 세계 보기 · 찾기 · 다른 지역의 지도에 뜨는 「나가는 길」 ⑧ 파티의 자리
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local D = req("ReplicatedStorage/shared/lune/data/worldmap.generated")
local WM = req("ReplicatedStorage/shared/lune/ui/worldmap")
local Place = req("ReplicatedStorage/shared/lune/ui/partyPlace")
local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
local DAILY = req("ReplicatedStorage/shared/lune/data/daily.generated")
local ACH = req("ReplicatedStorage/shared/lune/data/achieve.generated")
local QD = req("ReplicatedStorage/shared/lune/data/quests.generated")
local Q = req("ReplicatedStorage/shared/lune/sim/quests")
local Voyage = req("ReplicatedStorage/shared/lune/sim/voyage")
local Coach = req("ReplicatedStorage/shared/lune/sim/coach")
local Daily = req("ReplicatedStorage/shared/lune/sim/daily")

-- ---- 닫힌 지역 · 그 맵 · 그 맵에만 사는 몬스터 · 거기에만 서는 주민 ----
local closed = {} :: { [string]: boolean }
local closedN = 0
for rid, r in D.regions do
	if r.closed then
		closed[rid] = true
		closedN += 1
	end
end
expect(closed.r6 == nil, "6지역 백석 도성은 열렸다(2026-11-27)")
expect(closed.r7 == nil, "7지역 태엽 고원은 열렸다(2026-12-01 밤 S573 사용자 \"시계태엽맵도 공개될거야\")")
expect(closed.r8 == nil, "8지역 얼음 산맥은 열렸다(2026-12-03 S606 사용자 \"탈것들도 수정하고, 8,9지역, 보스도 바로 공개여\")")
expect(closed.r9 == nil, "9지역 은모래 사막은 열렸다(2026-12-03 S606 — 같은 말)")
expect(closed.r10 == nil, "10지역 구름 군도는 열렸다(2026-12-09 S697 사용자 \"바로 열리면 되는거야 이지역은\")")
expect(closed.r11 == nil, "11지역 단풍 계곡은 열렸다(2026-12-11 S720 사용자 \"단풍도 바로열리는거야 이제 지역 다열릴거야\")")
expect(closed.r13 == true, "사슴신의 숲은 닫힌 지역으로 남는다 — 아르테만 들어가는 시작 세계(2026-12-24 S851). 다른 사람에게 보이지 않는지를 아래 ①~⑨가 본다")
eq(closedN, 1, "그 밖에 닫힌 지역은 없다(2026-12-11 S720 · 새 지역은 짓는 대로 바로 연다)")
-- 아래 ①~⑨는 닫힌 지역이 있을 때만 본다(다음 지역을 닫힌 채 더하면 world.js CLOSED_REGIONS → 지도 자료의 closed — 그때 위의 수와 아래의 「닫힌 맵」 목록을 그 지역의 것으로 바꾼다)
if closedN > 0 then

local shut, shutN, openN = {} :: { [string]: boolean }, 0, 0
for key, sc in SCENES.scenes do
	if sc.region and closed[sc.region] then
		shut[key] = true
		shutN += 1
	else
		openN += 1
	end
end
expect(shutN >= 1, "닫힌 지역의 맵이 있다: " .. shutN) -- (얼음 산맥 · 은모래 사막이 닫혀 있던 때(12-03): 서른여섯 · 맵 이름을 하나하나 적었다)
for _, key in { "r7t", "r7a1", "r7av", "r7bv", "r7d4" } do
	expect(SCENES.scenes[key] ~= nil and not shut[key], "태엽 고원의 맵은 열렸다(2026-12-01 밤): " .. key)
end
for _, key in { "r6t", "r6p", "r6st", "r6q1", "r6q2", "r6q3", "r6q4", "r6g1", "r6g2", "r6g3", "r6a6", "r6w1", "r6w2", "r6w3", "r6w0", "r6a1", "r6a5", "r6c1" } do
	expect(SCENES.scenes[key] ~= nil and not shut[key], "백석 도성의 맵은 열렸다(2026-11-27): " .. key)
end

local mobOpen, mobShut = {} :: { [string]: boolean }, {} :: { [string]: boolean }
local npcOpen, npcShut = {} :: { [string]: boolean }, {} :: { [string]: boolean }
for key, sc in SCENES.scenes do
	for _, m in sc.mobs or {} do
		if shut[key] then
			mobShut[m.kind] = true
		else
			mobOpen[m.kind] = true
		end
	end
	for _, n in sc.npcs or {} do
		if n.id then
			if shut[key] then
				npcShut[n.id] = true
			else
				npcOpen[n.id] = true
			end
		end
	end
end
local onlyShut, onlyN = {} :: { [string]: boolean }, 0 -- 닫힌 지역에만 사는 몬스터
for kind in mobShut do
	if not mobOpen[kind] then
		onlyShut[kind] = true
		onlyN += 1
	end
end
expect(onlyN >= 1, "닫힌 지역에만 사는 몬스터가 있다: " .. onlyN)
for _, kind in { "amphorimp", "bannercrow", "mosslion", "hollowbearer", "laurelsnake", "thornrose", "cisternnewt", "pipegolem", "bronzeowl", "caryatid" } do
	expect(mobOpen[kind] == true and not onlyShut[kind], "백석 도성의 몬스터는 열린 맵에 산다(2026-11-27): " .. kind)
end

-- ---- ① 문: 열린 맵에서 닫힌 맵으로 이어진 문이 없다 ----
do
	local n = 0
	-- 닫힌 지역 보스의 보상의 방(지역 없음 — 보상의 방은 모두 그렇다): 그 보스를 쓰러뜨린 사람만 들어온다(보스의 방 안에서) → 닫힌 쪽으로 본다(얼어붙은 검은 발톱 wkbox_claw — 2026-12-03)
	local boxShut = {}
	for _, wb in CITY.weekly.bosses or {} do
		if wb.boxRoom and wb.door and shut[wb.door.scene] then
			boxShut[wb.boxRoom] = true
		end
	end
	for key, sc in SCENES.scenes do
		if not shut[key] and not boxShut[key] then
			for _, p in sc.portals or {} do
				local to = p.to and (SCENES.base(p.to) or p.to)
				n += 1
				expect(not (to and shut[to]) or key == "lastfight" or (key == "ct" and to == "r13m" and not Q.portalOpen(Q.bind({}, "axion"), p)), ("열린 맵에서 닫힌 맵으로 가는 문이 없다 %s → %s"):format(key, tostring(to)))
			end
		end
	end
	expect(n > 100, "열린 맵의 문을 다 봤다: " .. n)
end

-- ---- ② 탈것: 닫힌 맵으로 가는 길은 닫혀 있다(관리자만) ----
do
	local n = 0
	for _, r in CITY.voyage.routes do
		local to = SCENES.base(r.to) or r.to
		if shut[to] and not shut[SCENES.base(r.from) or r.from] then
			n += 1
			expect(typeof(r.closed) == "string" and r.closed ~= "", "닫힌 지역으로 가는 탈것에는 「닫혔다」는 말이 있다: " .. r.id)
			expect(not Voyage.open({}, r) and not Voyage.open({}, r, false), "여느 사람은 못 탄다: " .. r.id)
			expect(not Voyage.open({ [r.need or "-"] = { done = true, c = {} } }, r), "앞 퀘스트를 끝냈어도 못 탄다: " .. r.id)
			for id in closed do
				local name = D.regions[id].name
				expect(string.find(r.closed, name, 1, true) == nil, ("못 타는 까닭의 글에 닫힌 지역의 이름이 없다 %s · %s"):format(r.id, name))
			end
			for key in shut do
				local name = SCENES.scenes[key].name
				expect(#name < 6 or string.find(r.closed, name, 1, true) == nil, ("못 타는 까닭의 글에 닫힌 맵의 이름이 없다 %s · %s"):format(r.id, name))
			end
		end
	end
	expect(n >= 1 or closedN == 1, "닫힌 지역으로 가는 탈것이 있다: " .. n) -- (사슴신의 숲에는 탈것이 없다)
end

-- ---- ③ 역마차: 열린 정류장에서 닫힌 정류장으로 가는 길이 없다 ----
do
	local stations, shutStations = 0, 0
	for _, key in Coach.DATA.stations do
		if shut[key] then
			shutStations += 1
		else
			stations += 1
			for _, row in Coach.from(key) do
				expect(not shut[row.scene], ("역마차의 목록에 닫힌 지역의 정류장이 없다 %s → %s"):format(key, row.scene))
			end
		end
	end
	expect(stations >= 5, "열린 정류장을 다 봤다: " .. stations)
	for key in shut do
		for _, other in Coach.DATA.stations do
			if not shut[other] then
				expect(Coach.fare(other, key) == nil, ("열린 정류장에서 닫힌 맵으로 가는 삯이 없다 %s → %s"):format(other, key))
			end
		end
	end
end

-- ---- ④ 퀘스트: 닫힌 지역의 것은 받을 수 없다 · 열린 퀘스트가 닫힌 맵으로 보내지 않는다 ----
do
	local n, sides = 0, 0
	local book = {}
	for _, def in QD.list do
		if def.region and closed[def.region] then
			n += 1
			if def.kind == "side" then
				sides += 1
			end
			expect(def.playable == false or def.cls ~= false, "닫힌 지역의 퀘스트는 놀이 자료가 닫혀 있다: " .. def.id)
			local ok = Q.accept(book, 200, def.id)
			expect(not ok, "닫힌 지역의 퀘스트는 받을 수 없다(Lv.200): " .. def.id)
			expect(Q.state(book, 200, def.id) ~= "open", "닫힌 지역의 퀘스트는 「받을 수 있음」이 아니다: " .. def.id)
		elseif def.playable and def.cls then
			-- 아르테만의 퀘스트(2026-12-26 S864 — ar01~ar54): 숲의 맵 · 숲의 사람을 쓴다. 다른 직업에게는 받을 수 있는 것으로 보이지 않는다
			expect(not Q.accept(book, 200, def.id) and Q.state(book, 200, def.id) ~= "open", "다른 직업은 받을 수 없다: " .. def.id)
		elseif def.playable then
			expect(not (def.scene and shut[def.scene]), "열린 퀘스트의 맵이 닫힌 지역이 아니다: " .. def.id)
			for _, st in def.steps or {} do
				expect(not (st.scene and shut[st.scene]), "열린 퀘스트의 할 일이 닫힌 맵을 가리키지 않는다: " .. def.id)
				expect(not (st.mob and onlyShut[st.mob]), "열린 퀘스트가 닫힌 지역의 몬스터를 잡으라 하지 않는다: " .. def.id)
			end
			expect(not (def.giver and npcShut[def.giver] and not npcOpen[def.giver]), "열린 퀘스트를 닫힌 지역의 주민이 주지 않는다: " .. def.id)
		end
	end
	expect(n >= 1, ("닫힌 지역의 퀘스트를 다 봤다: %d · 부탁 %d"):format(n, sides))
	local list = Q.listOpen(book, 200)
	for _, id in list do
		local def = Q.def(id)
		expect(not (def and def.region and closed[def.region]), "받을 수 있는 퀘스트의 목록(Lv.200 · 빈 책)에 닫힌 지역의 것이 없다: " .. id)
	end
	for _, row in Q.openSides(book, 200) do
		local id = if typeof(row) == "table" then (row.id or row[1]) else row
		local def = Q.def(id)
		expect(not (def and def.region and closed[def.region]), "받을 수 있는 부탁의 목록에 닫힌 지역의 것이 없다: " .. tostring(id))
	end
end

-- ---- ⑤ 일일 의뢰: 게시판 · 사냥 의뢰의 풀에 닫힌 맵 · 닫힌 지역의 몬스터가 없다 ----
do
	local n = 0
	for rid, b in DAILY.boards do
		expect(not closed[rid], "닫힌 지역에는 일일 의뢰 게시판이 없다: " .. rid)
		expect(not shut[b.scene], "게시판이 닫힌 맵에 있지 않다: " .. rid)
		for _, e in b.pool do
			n += 1
			expect(not shut[e.scene], ("사냥 의뢰의 풀에 닫힌 맵이 없다 %s · %s"):format(rid, e.scene))
			expect(not onlyShut[e.mob], ("사냥 의뢰의 풀에 닫힌 지역의 몬스터가 없다 %s · %s"):format(rid, e.mob))
		end
		-- 가장 높은 레벨의 사람이 뽑는 그날의 의뢰(스무 날)
		for day = 1, 20 do
			for _, t in Daily.pick(rid, 200, day) or {} do
				expect(not (t.scene and shut[t.scene]) and not (t.mob and onlyShut[t.mob]), ("Lv.200의 그날 의뢰에 닫힌 지역이 없다 %s · %d일"):format(rid, day))
			end
		end
	end
	-- 6지역의 게시판(도성 의뢰 게시판 — 공방 daily.js에는 있다)은 지역을 열 때까지 게임 자료에 싣지 않는다: 닫힌 맵의 게시판에 말을 걸어도 의뢰 창이 열리지 않는다
	for key in shut do
		expect(Daily.regionAt(key) == nil, "닫힌 맵에는 일일 의뢰를 여는 게시판이 없다: " .. key)
	end
	expect(n > 30, "의뢰의 풀을 다 봤다: " .. n)
end

-- ---- ⑥ 업적: 닫힌 지역을 세는 업적이 없다 · 이름과 글에 닫힌 지역 · 맵 · 몬스터의 이름이 없다 ----
do
	local words = {} :: { string }
	for rid in closed do
		table.insert(words, D.regions[rid].name)
	end
	for key in shut do
		local name = SCENES.scenes[key].name
		if #name >= 9 then -- (한글 세 글자부터 — 「옛 샘」처럼 짧은 이름은 다른 글에 우연히 들어갈 수 있어 뺀다)
			table.insert(words, name)
		end
	end
	local n = 0
	for _, a in ACH.list do
		n += 1
		local g = a.goal or {}
		expect(not (g.region and closed[g.region]), "닫힌 지역을 세는 업적이 없다: " .. tostring(a.id))
		expect(not (g.mob and onlyShut[g.mob]), "닫힌 지역의 몬스터를 세는 업적이 없다: " .. tostring(a.id))
		local text = tostring(a.name or "") .. " " .. tostring(a.text or "") .. " " .. tostring(a.title or "")
		for _, w in words do
			expect(string.find(text, w, 1, true) == nil, ("업적의 글에 닫힌 지역의 이름이 없다 %s · %s"):format(tostring(a.id), w))
		end
	end
	expect(n >= 30, "업적을 다 봤다: " .. n)
end

-- ---- ⑦ 지도: 탭 · 세계 보기 · 찾기 · 열린 지역의 「나가는 길」 ----
do
	for _, rid in WM.arted() do
		expect(not closed[rid], "지도의 탭에 닫힌 지역이 없다: " .. rid)
	end
	for _, rid in WM.worldRegions() do
		expect(not closed[rid], "세계 보기에 닫힌 지역이 없다: " .. rid)
	end
	for _, rid in D.order do
		if not closed[rid] and D.regions[rid].art then
			for _, e in WM.exits(rid) do
				local to = e.region or e.to
				expect(not (typeof(to) == "string" and closed[to]), ("열린 지역의 지도에 닫힌 지역으로 「나가는 길」이 없다 %s → %s"):format(rid, tostring(to)))
			end
		end
	end
	-- 찾기: 닫힌 지역의 맵 · 몬스터 · 주민의 이름을 적어도 아무것도 나오지 않는다(닫힌 지역의 마디가 결과에 없다)
	local asked = 0
	local function ask(q: string)
		asked += 1
		for _, hit in WM.search(q, 50) do
			expect(not closed[hit.region], ("찾기 「%s」에 닫힌 지역의 것이 없다 → %s"):format(q, tostring(hit.text)))
		end
	end
	for rid in closed do
		ask(D.regions[rid].name)
		for _, node in D.regions[rid].nodes do
			ask(node.name)
			for _, name in WM.mobNames(node) do
				ask(name)
			end
			for _, name in WM.npcNames(rid, node.id) do
				ask(name)
			end
		end
	end
	for _, q in { "눈마루", "얼음 굴", "얼음 낚시터", "눈보라", "설인", "도끼 집안", "감독관", "얼음 금고", "Snowcrest", "Ice Cave", "Yeti", "모래샘", "은모래", "바람 우물", "발굴단", "봉인석", "Sandspring", "Silver Sand", "Antlion", "바람개비", "구름 군도", "징검다리", "항로단", "Pinwheel", "Cloud Isles", "Cloud Sheep", "단풍골", "단풍 계곡", "벌목단", "물레방아", "천년 단풍", "Maple Hollow", "Maple Valley", "Leaf Tanuki" } do -- (단풍 계곡 — 2026-12-10 · 얼음 산맥 — 2026-12-03 · 그 전: 태엽 고원의 이름들)
		ask(q)
	end
	expect(asked >= 40, "닫힌 지역의 이름들을 다 찾아 봤다: " .. asked)
end

-- ---- ⑧ 파티의 자리: 닫힌 맵에 서 있는 사람(관리자뿐)의 자리는 알리지 않는다 ----
do
	for key in shut do
		expect(Place.hidden(key), "닫힌 맵은 알리지 않는 자리: " .. key)
		expect(Place.hidden(key .. "#c2"), "닫힌 맵의 채널 방도 알리지 않는다: " .. key)
	end
	expect(not Place.hidden(SCENES.start) and not Place.hidden("r5t"), "열린 맵은 알린다")
end

-- ---- ⑨ 목록으로 보이는 자료의 글: 닫힌 지역의 맵 · 거기에만 사는 몬스터의 이름이 한 글자도 없다 ----
--  (업적 · 칭호 · 일일 의뢰 · 출석 · 이벤트 · 공지 — 화면이 이 자료를 그대로 늘어놓는다. 주민의 이름은 「물결」 · 「솔잎」처럼 흔한 말이라 글에서 찾지 않는다 — 주민은 ④ 퀘스트 · ⑦ 찾기에서 본다)
do
	local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
	local words = {} :: { string }
	for kind in onlyShut do
		local m = COMBAT.mobs[kind]
		if m and typeof(m.name) == "string" and #m.name >= 9 then
			table.insert(words, m.name)
		end
	end
	local mobWords = #words
	local openNames = {} :: { [string]: boolean } -- 열린 맵도 쓰는 이름(「명예의 전당」 · 「비행선 갑판」처럼 지역마다 같은 이름)은 닫힌 지역을 드러내지 않는다(2026-12-09 — r10_fame)
	for key, sc in SCENES.scenes do
		if not shut[key] and typeof(sc.name) == "string" then
			openNames[sc.name] = true
		end
	end
	for key in shut do
		local name = SCENES.scenes[key].name
		if #name >= 10 and not openNames[name] then -- 넉 자쯤부터(「수도교 길 I」 · 「측백 공원」 · 「구름다리 승강장」 … — 「옛 샘」처럼 짧은 이름은 다른 글에 우연히 들 수 있어 뺀다)
			table.insert(words, name)
		end
	end
	expect(mobWords >= 8 and #words >= 20, ("찾을 이름: 몬스터 %d · 모두 %d"):format(mobWords, #words))
	local function dump(v: any, out: { string }, depth: number)
		if typeof(v) == "string" then
			table.insert(out, v)
		elseif typeof(v) == "table" and depth < 12 then
			for k, x in v do
				if typeof(k) == "string" then
					table.insert(out, k)
				end
				dump(x, out, depth + 1)
			end
		end
	end
	local seen = 0
	for _, name in { "achieve.generated", "title.generated", "daily.generated", "attend.generated", "event.generated", "notices.generated" } do
		local out = {}
		dump(req("ReplicatedStorage/shared/lune/data/" .. name), out, 0)
		local text = table.concat(out, "\n")
		seen += #out
		for _, w in words do
			expect(string.find(text, w, 1, true) == nil, ("%s의 글에 닫힌 지역의 이름이 없다: %s"):format(name, w))
		end
	end
	expect(seen > 500, "자료의 글을 다 훑었다: " .. seen)
end

end -- (닫힌 지역이 있을 때만 — 위 ①~⑨)

-- ---- ⑩ 6지역 백석 도성은 열렸다(2026-11-27): 가람의 배 · 퀘스트 · 지도 · 파티의 자리 ----
do
	local r = nil
	for _, x in CITY.voyage.routes do
		if x.id == "r5t_r6t" then
			r = x
		end
	end
	expect(r ~= nil and r.closed == nil, "가람의 배는 닫혀 있지 않다")
	expect(r ~= nil and not Voyage.open({}, r), "「해가 지지 않는 도성」 전에는 못 탄다")
	expect(r ~= nil and Voyage.open({ r5m15 = { done = true, c = {} } }, r), "「해가 지지 않는 도성」을 끝내면 탄다")
	local mains, sides = 0, 0
	for _, def in QD.list do
		if def.region == "r6" then
			expect(def.playable == true, "백석 도성의 퀘스트를 받을 수 있다: " .. def.id)
			if def.kind == "side" then
				sides += 1
			else
				mains += 1
			end
		end
	end
	expect(mains >= 10 and sides >= 12, ("백석 도성의 퀘스트(메인 10 + 부탁 12): %d · 부탁 %d"):format(mains, sides))
	expect(Q.def("r5m15") ~= nil and Q.def("r5m15").playable == true, "5편 마지막 메인 「해가 지지 않는 도성」을 받는다")
	local tab = false
	for _, rid in WM.arted() do
		if rid == "r6" then
			tab = true
		end
	end
	expect(tab, "지도의 탭에 백석 도성이 있다")
	expect(not Place.hidden("r6t") and not Place.hidden("r6a5#c2"), "백석 도성의 맵은 파티의 자리로 알린다")
end

-- ---- ⑪ 「세계」 보기의 대륙 그림: 열린 지역마다 그림 위의 자리가 있다(2026-12-03 S606 — 열한 곳으로 다시 그렸다 · 그 전에는 7지역이 그림 없는 빈 땅 · 이름표가 그림 아래 끝 밖) ----
do
	local W = D.world
	expect(W ~= nil and W.spots ~= nil, "대륙 그림의 자리 자료가 있다")
	local n = 0
	for _, rid in D.order do
		if not closed[rid] and D.regions[rid].nodes and #D.regions[rid].nodes > 0 then
			n += 1
			local s = W and W.spots[rid]
			expect(s ~= nil, "대륙 그림 위에 열린 지역의 자리가 있다: " .. rid)
			if s and W then
				local h = W.zone[2]
				expect(s[1] - W.zone[1] / 2 >= 0 and s[1] + W.zone[1] / 2 <= D.artSize.w + 6 and s[2] - h / 2 >= 0, "누르는 칸이 그림 안에: " .. rid)
				local artH = if W.size then W.size.h else D.artSize.h -- (2026-12-11 S720: 대륙 그림이 지역 그림보다 길 수 있다 — 세계 보기가 세로로 스크롤한다)
				expect(s[2] - h / 2 + h + 1 + WM.WORLD.plateH - 2 <= artH, ("이름표가 그림의 아래 끝 안에: %s (%d)"):format(rid, s[2] - h / 2 + h + 1 + WM.WORLD.plateH - 2))
			end
		end
	end
	expect(n >= 11, "열린 지역 열한 곳(1~9지역 · 은달 항구 · 물마루 바다): " .. n)
end
