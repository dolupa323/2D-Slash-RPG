-- 「달의 계승자」 — 7지역 태엽 고원(2026-11-21 — 공방 design/clockPlan.js · world.js의 r7 · questplay.js의 PLAY7 · maps.js의 r7t ~ r7d4 · LUNE_PLAN S488)
--  사용자: "이어지는 개념으로 지역이 하나더 메이플의 루디브리엄 형식으로 제작되어야해 물론 공개는아직안할거고"
--   → 지역은 지어져 있고(맵 열여덟 · 몬스터 열하나 · 메인 열 · 사이드 여섯), 여느 사람에게는 보이지도 닿지도 않는다(닫힌 지역 — 공방 world.js CLOSED_REGIONS).
local D = req("ReplicatedStorage/shared/lune/data/quests.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local WM = req("ReplicatedStorage/shared/lune/data/worldmap.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local Voyage = req("ReplicatedStorage/shared/lune/sim/voyage")
local WMU = req("ReplicatedStorage/shared/lune/ui/worldmap")
local Place = req("ReplicatedStorage/shared/lune/ui/partyPlace")

local Q = {}
for _, def in D.list do
	Q[def.id] = def
end

-- ① 맵 열여덟: 모두 7지역 · 사냥터 열하나는 한 맵에 한 종류(세로 탑 = 열 마리 · 가로 맵 = 여덟 마리)
local MAPS = { "r7t", "r7a1", "r7a2", "r7a3", "r7av", "r7b1", "r7b2", "r7b3", "r7bv", "r7bl", "r7c0", "r7c1", "r7c2", "r7ck", "r7d1", "r7d2", "r7d3", "r7d4" }
local HUNT = {
	r7a1 = { "keymouse", 10 }, r7a2 = { "tinbugler", 10 }, r7a3 = { "blockgolem", 10 }, r7b1 = { "cuckoohouse", 10 }, r7b2 = { "moonjack", 10 }, r7b3 = { "ragbear", 10 },
	r7c1 = { "springfrog", 8 }, r7c2 = { "paintblob", 8 }, r7d1 = { "pendulumwraith", 10 }, r7d2 = { "sandkeeper", 8 }, r7d3 = { "clockman", 8 },
}
local isR7 = {}
for _, key in MAPS do
	isR7[key] = true
	local scene = SCENES.scenes[key]
	expect(scene ~= nil, "장면 " .. key)
	if scene then
		eq(scene.region, "r7", key .. "는 7지역")
		local want = HUNT[key]
		if want then
			eq(#scene.mobs, want[2], key .. "의 마릿수")
			for _, m in scene.mobs do
				eq(m.kind, want[1], key .. "의 몬스터는 한 종류")
			end
			local mob = COMBAT.mobs[want[1]]
			expect(mob ~= nil and mob.bare == true, "싸움 수치 " .. want[1])
			local char = mob and CHARS.chars[mob.sprite]
			expect(char ~= nil, "그림 " .. want[1])
			if char then
				for _, c in { "idle", "run", "atk" } do
					expect(char.clips[c] ~= nil and #char.clips[c].frames > 0, ("동작 %s.%s"):format(want[1], c))
				end
			end
		else
			eq(#scene.mobs, 0, key .. "는 마을 · 쉼터 · 이야기의 방 — 몬스터가 없다")
		end
	end
end

-- ② 문: 7지역의 문은 7지역 안에서만 이어진다 · 다른 지역의 어느 문도 7지역으로 가지 않는다(가는 길은 비행선 하나)
--  (2026-12-04: 태엽 마을의 명예의 전당 r7_fame(S617)도 7지역의 것 — 맵 열여덟에는 세지 않는다 · 9지역 시험 236의 r9_fame과 같게. S617에 이 목록을 고치지 않아 그때부터 실패하던 것)
isR7.r7_fame = SCENES.scenes.r7_fame ~= nil
expect(isR7.r7_fame, "명예의 전당 r7_fame")
for key, scene in SCENES.scenes do
	for _, p in scene.portals or {} do
		if isR7[key] then
			expect(isR7[p.to] == true, ("%s의 문 「%s」은 7지역 안으로"):format(key, tostring(p.label)))
		else
			expect(not isR7[p.to], ("다른 지역의 문이 7지역으로 가지 않는다(%s → %s)"):format(key, tostring(p.to)))
		end
	end
end
-- 문은 서로 맞물린다(가면 돌아오는 문이 있다)
for _, key in MAPS do
	local scene = SCENES.scenes[key]
	for _, p in (scene and scene.portals) or {} do
		local back = false
		for _, q in (SCENES.scenes[p.to] and SCENES.scenes[p.to].portals) or {} do
			if q.to == key then
				back = true
			end
		end
		expect(back, ("%s → %s: 돌아오는 문이 있다"):format(key, tostring(p.to)))
	end
end

-- ③ 메인 열 · 사이드 여섯: 있다 · 7지역의 것 · 닫힌 지역이라 받지 못한다 · 메인은 보스를 잡지 않는다(이야기 — 사용자 2026-10-24)
local sides = 0
for i = 1, 10 do
	local q = Q["r7m" .. i]
	expect(q ~= nil, "메인 r7m" .. i .. "가 있다")
	if q then
		expect(q.kind == "main" and q.region == "r7", q.id .. ": 7지역의 메인")
		expect(q.playable, q.id .. ": 열린 지역 — 받을 수 있는 메인(2026-12-01 밤 S573)")
		expect(q.lv >= 170 and q.lv <= 180, q.id .. ": Lv.170~180 — " .. tostring(q.lv))
		for _, st in q.steps do
			if st.type == "kill" then
				local mob = COMBAT.mobs[st.mob]
				expect(mob ~= nil and not mob.story and not mob.boss, q.id .. ": 메인이 잡는 것은 여느 몬스터")
			end
		end
	end
end
for _, def in D.list do
	if def.region == "r7" and def.kind ~= "main" then
		sides += 1
		expect(def.playable, def.id .. ": 열린 지역 — 받을 수 있는 퀘스트")
	end
end
eq(sides, 6, "7지역의 사이드 여섯")

-- ④ 7지역을 열었다(2026-12-01 밤 S573 사용자 "시계태엽맵도 공개될거야" — 그 전: 닫힌 지역): 지도의 탭 · 6지역 지도의 출구 · 「세계」 보기 · 찾기 · 비행선(6편의 끝 뒤) · 파티의 자리
--  첫 메인 r7m1은 6편의 끝 「궁의 외벽」(r6m10) 뒤에 열린다 — 비행선과 같은 조건(그 전에는 아무 때나 열려, 먼저 받으면 비행선을 못 타 막혔다)
expect(WM.regions.r7 ~= nil and not WM.regions.r7.closed, "태엽 고원은 열린 지역")
do
	local tab, world, exit = false, false, false
	for _, rid in WMU.arted() do
		tab = tab or rid == "r7"
	end
	for _, rid in WMU.worldRegions() do
		world = world or rid == "r7"
	end
	for _, ex in WMU.exits("r6") do
		exit = exit or ex.to == "r7"
	end
	expect(tab, "월드맵의 탭에 태엽 고원이 있다")
	expect(world, "「세계」 보기에 태엽 고원의 칸이 있다")
	expect(exit, "백석 도성의 지도에 태엽 고원으로 가는 출구가 있다(비행선)")
	local found = false
	for _, e in WMU.search("태엽", 50) do
		found = found or e.region == "r7"
	end
	expect(found, "찾기 「태엽」에 7지역의 것이 나온다")
	eq(Q.r7m1 and Q.r7m1.after, "r6m10", "첫 메인 r7m1은 6편의 끝 「궁의 외벽」 뒤")
end
do
	local out = Voyage.route("r6st", "r6conductor")
	local home = Voyage.route("r7t", "r6conductor")
	local book = { r6m10 = { done = true, c = {} } }
	expect(out ~= nil and out.to == "r7t" and out.need == "r6m10", "가는 비행선: 승강장의 해솔 · 6편의 마지막 메인 뒤")
	expect(out ~= nil and out.closed == nil, "가는 비행선: 닫혀 있지 않다")
	expect(out ~= nil and typeof(out.locked) == "string" and string.find(out.locked, "궁의 외벽", 1, true) ~= nil, "아직 못 타는 사람에게: 「궁의 외벽 일부터」(닫혀 있던 때의 「아직 뜨지 않아요」가 아니다)")
	expect(not Voyage.open({}, out), "6편을 끝내지 않으면 태우지 않는다")
	expect(Voyage.open(book, out), "6편을 끝내면 태운다")
	expect(home ~= nil and home.to == "r6st" and home.closed == nil and Voyage.open({}, home), "돌아오는 비행선: 열려 있다")
	expect(out ~= nil and home ~= nil and out.ship ~= home.ship and out.ship ~= "air_out" and home.ship ~= "air_home", "갑판은 제 것(은달 항구의 비행선 갑판을 같이 쓰지 않는다)")
	expect(SCENES.scenes[out and out.ship or ""] ~= nil and SCENES.scenes[home and home.ship or ""] ~= nil, "갑판의 장면이 있다")
	local routes = 0
	for _, r in Voyage.ROUTES do
		if isR7[r.to] or isR7[r.from] then
			routes += 1
		end
	end
	eq(routes, 2, "7지역을 오가는 탈것은 그 둘뿐")
end
for _, key in MAPS do
	expect(not Place.hidden(key), "열린 지역의 맵은 파티에 알리는 자리 " .. key)
end

-- ⑤ 이름이 새지 않는다(2026-11-22 — 관리자가 아닌 사람이 여는 화면의 자료): 세계 보기 · 찾기 · 역마차 · 일일 의뢰 · 업적 · 출석 · 칭호 · 상점 · 이벤트 · 공지 · 아이템 · 보스 수첩
--  7지역의 맵 이름 · 몬스터 이름(글 속에 들어 있어도 잡는다) · 장면 / 몬스터 / 주민의 이름표(꼭 같은 글)를 찾는다. 주민의 이름(구름 · 하루 · 서리 …)은 흔한 낱말이라 이름표로만 본다.
local names, ids = {}, {}
for _, key in MAPS do
	ids[key] = true
	local scene = SCENES.scenes[key]
	if scene and typeof(scene.name) == "string" then
		table.insert(names, scene.name)
	end
end
for _, want in HUNT do
	ids[want[1]] = true
	local mob = COMBAT.mobs[want[1]]
	if mob and typeof(mob.name) == "string" then
		table.insert(names, mob.name)
	end
end
for _, id in { "r7conductor", "gearsmith", "clockwarden", "cogelder", "calkeeper", "countclerk", "toykid", "lampkeeper", "keywinder" } do
	ids[id] = true
end
table.insert(names, "태엽 고원")
eq(#names, 18 + 11 + 1, "찾을 이름: 맵 열여덟 · 몬스터 열하나 · 지역")
local function leak(v, seen): string?
	if typeof(v) == "string" then
		if ids[v] then
			return v
		end
		for _, w in names do
			if string.find(v, w, 1, true) ~= nil then
				return w
			end
		end
	elseif typeof(v) == "table" then
		if seen[v] then
			return nil
		end
		seen[v] = true
		for k, x in v do
			local hit = leak(k, seen) or leak(x, seen)
			if hit then
				return hit
			end
		end
	end
	return nil
end
for _, file in { "achieve", "attend", "title", "bm", "event", "items" } do -- (notices는 뺐다 — 사용자가 디스코드에 쓴 공지 그대로: 12-01 23:03 「새 지역 「태엽 고원」이 열렸습니다.」 · 2026-12-03) -- (daily = 7지역의 게시판이 생겼다 — 아래)
	local data = req("ReplicatedStorage/shared/lune/data/" .. file .. ".generated")
	local hit = leak(data, {})
	expect(hit == nil, ("%s 자료에 7지역의 이름이 없다(%s)"):format(file, tostring(hit)))
end
do
	local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
	local hit = leak(CITY.weekly, {})
	expect(hit == nil, "보스 수첩(주간 보스)의 자료에 7지역의 이름이 없다(" .. tostring(hit) .. ")")
end
do
	local DAILY = req("ReplicatedStorage/shared/lune/data/daily.generated")
	local b = DAILY.boards and DAILY.boards.r7
	expect(b ~= nil and b.scene == "r7t" and b.npc == "clockboard" and b.from == 170, "일일 의뢰: 태엽 마을의 「태엽 의뢰 게시판」(Lv.170부터 — 2026-12-01 밤)")
	local mobs = 0
	for _, q in (b and b.pool) or {} do
		if isR7[q.scene] then
			mobs += 1
		end
	end
	expect(mobs >= 2, "일일 의뢰: 태엽 고원의 사냥터에서 뽑는다 — " .. mobs)
end
-- 역마차: 다른 땅의 정류장에서 7지역의 정류장으로 가는 삯이 없다(목록에 뜨지 않는다) · 7지역 안에서는 서로 오간다
do
	local Coach = req("ReplicatedStorage/shared/lune/sim/coach")
	local inside = 0
	for key, scene in SCENES.scenes do
		if Coach.isStation(key) then
			for _, e in Coach.from(key) do
				if isR7[key] then
					expect(isR7[e.scene] == true, ("7지역의 정류장 %s에서는 7지역 안으로만 간다(%s)"):format(key, tostring(e.scene)))
					inside += 1
				else
					expect(not isR7[e.scene], ("정류장 %s의 목록에 7지역의 정류장이 없다(%s)"):format(key, tostring(e.scene)))
				end
			end
		end
	end
	expect(inside > 0, "7지역 안의 정류장끼리는 오간다(태엽 마을 · 톱니골 · 달력골)")
end
