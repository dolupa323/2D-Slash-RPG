-- 「달의 계승자」 — 9지역 은모래 사막(2026-12-03 — 공방 design/desertPlan.js · world.js의 r9 · questplay.js의 PLAY9 · maps.js의 r9t ~ r9d4 · LUNE_PLAN S602)
--  사용자: "165 지역하나 만들고 / 용암거인이랑 동일밸류로" → Lv.160~170(백석 도성과 나란히) · 안 B(모래 폐허)
--   → 지역은 지어져 있고(맵 열여덟 · 몬스터 열하나 · 메인 열 · 사이드 여섯), 처음에는 닫힌 지역(공방 world.js CLOSED_REGIONS)이었다.
--   2026-12-03 S606 사용자 "탈것들도 수정하고, 8,9지역, 보스도 바로 공개여" → 열었다: 8지역(234)과 같은 것을 본다.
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

-- ① 맵 열여덟: 모두 9지역 · 사냥터 열하나는 한 맵에 한 종류 여덟 마리 · 싸움 수치 · 그림 · 동작
local MAPS = { "r9t", "r9a1", "r9a2", "r9a3", "r9av", "r9b1", "r9b2", "r9b3", "r9bv", "r9bl", "r9c0", "r9c1", "r9c2", "r9ck", "r9d1", "r9d2", "r9d3", "r9d4" }
local HUNT = {
	r9a1 = "sandray", r9a2 = "jerboa", r9a3 = "antlion", r9b1 = "hyena", r9b2 = "sandvulture", r9b3 = "pangolin",
	r9c1 = "sandpuppet", r9c2 = "sarcophagus", r9d1 = "templecobra", r9d2 = "mummypriest", r9d3 = "blacksandwraith",
}
local isR9 = {}
for _, key in MAPS do
	isR9[key] = true
	local scene = SCENES.scenes[key]
	expect(scene ~= nil, "장면 " .. key)
	if scene then
		eq(scene.region, "r9", key .. "는 9지역")
		local want = HUNT[key]
		if want then
			eq(#scene.mobs, 8, key .. "의 마릿수")
			for _, m in scene.mobs do
				eq(m.kind, want, key .. "의 몬스터는 한 종류")
			end
			local mob = COMBAT.mobs[want]
			expect(mob ~= nil and mob.bare == true, "싸움 수치 " .. want)
			local char = mob and CHARS.chars[mob.sprite]
			expect(char ~= nil, "그림 " .. want)
			if char then
				for _, c in { "idle", "run", "atk" } do
					expect(char.clips[c] ~= nil and #char.clips[c].frames > 0, ("동작 %s.%s"):format(want, c))
				end
			end
		else
			eq(#scene.mobs, 0, key .. "는 마을 · 쉼터 · 이야기의 방 — 몬스터가 없다")
		end
	end
end
-- 사냥터의 레벨: 백석 도성과 같은 Lv.160~170(사용자 "165 지역")
do
	local n = 0
	for key in HUNT do
		for _, m in (SCENES.scenes[key] and SCENES.scenes[key].mobs) or {} do
			n += 1
			expect(typeof(m.lv) == "number" and m.lv >= 160 and m.lv <= 170, ("%s의 몬스터 레벨 160~170 — %s"):format(key, tostring(m.lv)))
		end
	end
	eq(n, 88, "9지역 사냥터 열하나 x 여덟 마리")
end

-- ② 문: 9지역의 문은 9지역 안에서만 이어진다 · 다른 지역의 어느 문도 9지역으로 가지 않는다(가는 길은 비행선 하나)
--  보스의 방 · 보상의 방(모래에 묻힌 검은 꼬리 — 2026-12-03 S605)도 9지역의 것이다(맵 열여덟에는 세지 않는다) · 보스의 문(weekly)은 장면이 아니라 보스로 간다
--  2026-12-04 S625: 9지역의 보스 둘 더(노말만) — 늙은 모래고래(r9wh · wkbox_whale — 문은 바람 우물 r9av) · 발굴단의 모래 거상(r9cp · wkbox_colossus — 문은 큰 발굴터 r9c2)
local R9BOSS = { blacktail = true, sandwhale = true, sandcolossus = true }
for _, key in { "r9fd", "wkbox_tail", "r9_fame", "r9wh", "wkbox_whale", "r9cp", "wkbox_colossus" } do -- (r9_fame = 모래샘 마을의 명예의 전당 — 2026-12-04 S617)
	expect(SCENES.scenes[key] ~= nil, "보스의 방 " .. key)
	isR9[key] = true
end
for key, scene in SCENES.scenes do
	for _, p in scene.portals or {} do
		if p.weekly then
			expect(not isR9[key] or R9BOSS[p.weekly] == true, ("9지역의 보스 문은 9지역 보스의 것(%s → %s)"):format(key, tostring(p.weekly)))
		elseif isR9[key] then
			expect(isR9[p.to] == true, ("%s의 문 「%s」은 9지역 안으로"):format(key, tostring(p.label)))
		else
			expect(not isR9[p.to], ("다른 지역의 문이 9지역으로 가지 않는다(%s → %s)"):format(key, tostring(p.to)))
		end
	end
end
for _, key in MAPS do
	local scene = SCENES.scenes[key]
	for _, p in (scene and scene.portals) or {} do
		if p.weekly then
			continue -- (보스의 문 — 보스의 방에서는 끝나면 문 앞으로 돌아온다: 위의 「9지역 안으로」가 본다)
		end
		local back = false
		for _, q in (SCENES.scenes[p.to] and SCENES.scenes[p.to].portals) or {} do
			if q.to == key then
				back = true
			end
		end
		expect(back, ("%s → %s: 돌아오는 문이 있다"):format(key, tostring(p.to)))
	end
end

-- ③ 메인 열 · 사이드 여섯: 있다 · 9지역의 것 · 열린 지역이라 받을 수 있다 · 메인은 보스를 잡지 않는다(이야기 — 사용자 2026-10-24)
local sides = 0
for i = 1, 10 do
	local q = Q["r9m" .. i]
	expect(q ~= nil, "메인 r9m" .. i .. "가 있다")
	if q then
		expect(q.kind == "main" and q.region == "r9", q.id .. ": 9지역의 메인")
		expect(q.playable, q.id .. ": 열린 지역 — 받을 수 있는 메인(2026-12-03 S606)")
		expect(q.lv >= 160 and q.lv <= 170, q.id .. ": Lv.160~170 — " .. tostring(q.lv))
		for _, st in q.steps do
			if st.type == "kill" then
				local mob = COMBAT.mobs[st.mob]
				expect(mob ~= nil and not mob.story and not mob.boss, q.id .. ": 메인이 잡는 것은 여느 몬스터 — " .. tostring(st.mob))
			end
		end
	end
end
for _, def in D.list do
	if def.region == "r9" and def.kind ~= "main" and string.sub(def.id, 1, 2) ~= "wq" then -- (보스 퀘스트는 보스를 지을 때)
		sides += 1
		expect(def.playable, def.id .. ": 열린 지역 — 받을 수 있는 퀘스트")
	end
end
eq(sides, 6, "9지역의 사이드 여섯")
-- (2026-12-16 S793 스토리 점검: r5m15 → r6m1 — 9지역을 먼저 하면 r6m1이 「처음 닿는 도성」으로 그려진 것과 어긋났다. 모래배는 그대로 5편의 끝 뒤)
eq(Q.r9m1 and Q.r9m1.after, "r6m1", "첫 메인 r9m1은 도성에 닿는 r6m1 뒤")

-- ④ 9지역을 열었다(2026-12-03 S606 — 그 전: 닫힌 지역): 지도의 탭 · 6지역 지도의 출구 · 「세계」 보기 · 찾기 · 모래배(5편의 끝 뒤) · 파티의 자리
expect(WM.regions.r9 ~= nil and not WM.regions.r9.closed, "은모래 사막은 열린 지역")
do
	local tab, world, exit = false, false, false
	for _, rid in WMU.arted() do
		tab = tab or rid == "r9"
	end
	for _, rid in WMU.worldRegions() do
		world = world or rid == "r9"
	end
	for _, ex in WMU.exits("r6") do
		exit = exit or ex.to == "r9"
	end
	expect(tab, "월드맵의 탭에 은모래 사막이 있다")
	expect(world, "「세계」 보기에 은모래 사막의 칸이 있다")
	expect(exit, "백석 도성의 지도에 은모래 사막으로 가는 출구가 있다(모래배)")
	local found = false
	for _, e in WMU.search("모래샘", 50) do
		found = found or e.region == "r9"
	end
	expect(found, "찾기 「모래샘」에 9지역의 것이 나온다")
	expect(WM.regions.r9.art ~= nil and WM.regions.r9.art.out.r6 ~= nil, "은모래 사막의 지도 그림 · 백석 도성으로 나가는 곳")
end
do
	local out = Voyage.route("r6t", "r9conductor")
	local home = Voyage.route("r9t", "r9conductor")
	local book = { r5m15 = { done = true, c = {} } }
	expect(out ~= nil and out.to == "r9t" and out.need == "r5m15", "가는 모래배: 백석 대광장의 모래울 · 5편의 마지막 메인 뒤")
	expect(out ~= nil and out.closed == nil, "가는 모래배: 닫혀 있지 않다")
	expect(out ~= nil and typeof(out.locked) == "string" and out.locked ~= "", "아직 못 타는 사람에게 하는 말이 있다(닫혀 있던 때의 말이 아니다)")
	expect(not Voyage.open({}, out), "5편을 끝내지 않으면 태우지 않는다")
	expect(Voyage.open(book, out), "5편을 끝내면 태운다")
	expect(home ~= nil and home.to == "r6t" and home.closed == nil and Voyage.open({}, home), "돌아오는 모래배: 열려 있다")
	expect(out ~= nil and home ~= nil and out.ship ~= home.ship and out.kind == "sandship" and home.kind == "sandship", "갑판은 제 것 둘(모래배)")
	local routes = 0
	for _, r in Voyage.ROUTES do
		if isR9[r.to] or isR9[r.from] then
			routes += 1
		end
	end
	eq(routes, 2, "9지역을 오가는 탈것은 그 둘뿐")
	-- 대광장의 가람(물별 마을로 가는 배)은 그대로다
	local back = Voyage.route("r6t", "lakeguard")
	expect(back ~= nil and back.to == "r5t", "대광장의 가람은 그대로 물별 마을로")
end
for _, key in MAPS do
	expect(not Place.hidden(key), "열린 지역의 맵은 파티에 알리는 자리 " .. key)
end

-- ⑤ 이름이 새지 않는다(관리자가 아닌 사람이 여는 화면의 자료): 업적 · 출석 · 칭호 · 상점 · 이벤트 · 아이템 · 역마차
--  (열고 나서 뺀 것: 일일 의뢰 = 9지역의 게시판이 생겼다 · 보스 수첩 = 검은 꼬리가 공개되어 문의 자리가 9지역 · 세계 보기 · 찾기 = 나온다 — 위 ④와 아래)
local names, ids = {}, {}
for _, key in MAPS do
	ids[key] = true
	local scene = SCENES.scenes[key]
	if scene and typeof(scene.name) == "string" then
		table.insert(names, scene.name)
	end
end
for _, kind in HUNT do
	ids[kind] = true
	local mob = COMBAT.mobs[kind]
	if mob and typeof(mob.name) == "string" then
		table.insert(names, mob.name)
	end
end
for _, id in { "r9conductor", "oasiselder", "wellkeeper", "bowguide", "digworker", "oasiskid", "caravaner", "diggerhand" } do -- (게시판 이름표 sandboard9는 items의 NPCDO에 「일일 의뢰 창을 연다」로만 있다 — 화면에 나오는 글이 아니다 · 197의 clockboard와 같다)
	ids[id] = true
end
table.insert(names, "은모래 사막")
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
		if v.boss == "blacktail" then
			return nil -- 공개 전 보스(관리자만)의 것: 모래 주화 묶음(검은 모래 알이 나오는 맵 — 서버가 떨어뜨릴 곳을 안다 · 화면의 「나오는 곳」 글에는 맵 이름이 없다) · 모래 꼬리 훈장(S605)
		end
		for k, x in v do
			local hit = leak(k, seen) or leak(x, seen)
			if hit then
				return hit
			end
		end
	end
	return nil
end
for _, file in { "achieve", "attend", "title", "bm", "event", "items" } do
	local data = req("ReplicatedStorage/shared/lune/data/" .. file .. ".generated")
	local hit = leak(data, {})
	expect(hit == nil, ("%s 자료에 9지역의 이름이 없다(%s)"):format(file, tostring(hit)))
end
do
	-- 보스 수첩(주간 보스): 공개 전 보스(dev — release false)가 없다(검은 발톱 · 검은 꼬리를 함께 열었다 — 2026-12-03 S606)
	local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
	local tail = false
	for _, b in CITY.weekly.bosses or {} do
		expect(not b.dev, "공개 전 보스가 없다 — " .. tostring(b.id))
		tail = tail or b.id == "blacktail"
	end
	expect(tail, "보스 수첩에 모래에 묻힌 검은 꼬리가 있다")
	-- 일일 의뢰: 모래샘 마을의 「모래샘 의뢰 게시판」(Lv.160부터 — 공방 daily.js · 닫힌 동안에는 게임 자료에 싣지 않았다)
	local DAILY = req("ReplicatedStorage/shared/lune/data/daily.generated")
	local b = DAILY.boards and DAILY.boards.r9
	expect(b ~= nil and b.scene == "r9t" and b.npc == "sandboard9" and b.from == 160, "일일 의뢰: 모래샘 마을의 게시판(Lv.160부터)")
	local mobs = 0
	for _, q in (b and b.pool) or {} do
		if isR9[q.scene] then
			mobs += 1
		end
	end
	expect(mobs >= 2, "일일 의뢰: 은모래 사막의 사냥터에서 뽑는다 — " .. mobs)
end
-- 역마차: 다른 땅의 정류장에서 9지역의 정류장으로 가는 삯이 없다 · 9지역 안에서는 서로 오간다(모래샘 마을 · 바람 우물 · 길잡이의 천막)
do
	local Coach = req("ReplicatedStorage/shared/lune/sim/coach")
	local inside = 0
	for key in SCENES.scenes do
		if Coach.isStation(key) then
			for _, e in Coach.from(key) do
				if isR9[key] then
					expect(isR9[e.scene] == true, ("9지역의 정류장 %s에서는 9지역 안으로만 간다(%s)"):format(key, tostring(e.scene)))
					inside += 1
				else
					expect(not isR9[e.scene], ("정류장 %s의 목록에 9지역의 정류장이 없다(%s)"):format(key, tostring(e.scene)))
				end
			end
		end
	end
	expect(inside > 0, "9지역 안의 정류장끼리는 오간다")
end
