-- 「달의 계승자」 — 10지역 구름 군도(2026-12-09 — 공방 design/skyPlan.js · world.js의 r10 · questplay.js의 PLAY10 · maps.js의 r10t ~ r10d4 · LUNE_PLAN S694)
--  사용자: "이제 180~190 지역 만들자" → Lv.180~190 · 백석 도성의 구름다리 승강장에서 비행선(8지역과 같은 자리)
--   → 지역은 지어져 있고(맵 열여덟 · 몬스터 열하나 · 메인 열 · 사이드 여섯), 여느 사람에게는 보이지도 닿지도 않는다(닫힌 지역 — 공방 world.js CLOSED_REGIONS).
--   9지역이 닫혀 있던 때의 시험(236 — d02b0be)과 같은 것을 본다. 보스는 아직 없다 — 생기면 보스의 방 · 보상의 방을 ②에 더한다.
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

-- ① 맵 열여덟: 모두 10지역 · 사냥터 열하나는 한 맵에 한 종류 여덟 마리 · 싸움 수치 · 그림 · 동작
local MAPS = { "r10t", "r10a1", "r10a2", "r10a3", "r10av", "r10b1", "r10b2", "r10b3", "r10bv", "r10bl", "r10c0", "r10c1", "r10c2", "r10ck", "r10d1", "r10d2", "r10d3", "r10d4" }
local HUNT = {
	r10a1 = "cloudsheep", r10a2 = "skysquirrel", r10a3 = "featherserpent", r10b1 = "galehawk", r10b2 = "clouddeer", r10b3 = "thundergoat",
	r10c1 = "hollowsailor", r10c2 = "balloonmine", r10d1 = "stonewing", r10d2 = "stormspirit", r10d3 = "blackwindwraith",
}
local isR10 = {}
for _, key in MAPS do
	isR10[key] = true
	local scene = SCENES.scenes[key]
	expect(scene ~= nil, "장면 " .. key)
	if scene then
		eq(scene.region, "r10", key .. "는 10지역")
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
-- 사냥터의 레벨: Lv.180~190(사용자 "180~190 지역")
do
	local n = 0
	for key in HUNT do
		for _, m in (SCENES.scenes[key] and SCENES.scenes[key].mobs) or {} do
			n += 1
			expect(typeof(m.lv) == "number" and m.lv >= 180 and m.lv <= 190, ("%s의 몬스터 레벨 180~190 — %s"):format(key, tostring(m.lv)))
		end
	end
	eq(n, 88, "10지역 사냥터 열하나 x 여덟 마리")
end

-- ② 문: 10지역의 문은 10지역 안에서만 이어진다 · 다른 지역의 어느 문도 10지역으로 가지 않는다(가는 길은 비행선 하나)
--  명예의 전당(r10_fame — 바람개비 마을의 건물)도 10지역의 것이다(맵 열여덟에는 세지 않는다) · 보스의 방은 아직 없다
isR10.r10_fame = true
expect(SCENES.scenes.r10_fame ~= nil, "바람개비 마을의 명예의 전당")
for key, scene in SCENES.scenes do
	for _, p in scene.portals or {} do
		if p.weekly then
			expect(not isR10[key], ("10지역에는 아직 보스 문이 없다(%s)"):format(key))
		elseif isR10[key] then
			expect(isR10[p.to] == true, ("%s의 문 「%s」은 10지역 안으로"):format(key, tostring(p.label)))
		else
			expect(not isR10[p.to], ("다른 지역의 문이 10지역으로 가지 않는다(%s → %s)"):format(key, tostring(p.to)))
		end
	end
end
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

-- ③ 메인 열 · 사이드 여섯: 있다 · 10지역의 것 · 닫힌 지역이라 받지 못한다 · 메인은 보스를 잡지 않는다(이야기 — 사용자 2026-10-24)
local sides = 0
for i = 1, 10 do
	local q = Q["r10m" .. i]
	expect(q ~= nil, "메인 r10m" .. i .. "가 있다")
	if q then
		expect(q.kind == "main" and q.region == "r10", q.id .. ": 10지역의 메인")
		expect(not q.playable, q.id .. ": 닫힌 지역 — 받지 못하는 메인")
		expect(q.lv >= 180 and q.lv <= 190, q.id .. ": Lv.180~190 — " .. tostring(q.lv))
		for _, st in q.steps do
			if st.type == "kill" then
				local mob = COMBAT.mobs[st.mob]
				expect(mob ~= nil and not mob.story and not mob.boss, q.id .. ": 메인이 잡는 것은 여느 몬스터 — " .. tostring(st.mob))
			end
		end
	end
end
for _, def in D.list do
	if def.region == "r10" and def.kind ~= "main" and string.sub(def.id, 1, 2) ~= "wq" then -- (보스 퀘스트는 보스를 지을 때)
		sides += 1
		expect(not def.playable, def.id .. ": 닫힌 지역 — 받지 못하는 퀘스트")
	end
end
eq(sides, 6, "10지역의 사이드 여섯")
eq(Q.r10m1 and Q.r10m1.after, "r6m10", "첫 메인 r10m1은 6편 「궁의 외벽」 뒤(8지역 얼음 산맥과 나란히 — 같은 승강장의 비행선)")

-- ④ 닫힌 지역: 지도의 탭 · 출구에 없다 · 비행선은 관리자만 · 돌아오는 비행선은 열려 있다 · 파티의 자리 표시에서 빠진다
expect(WM.regions.r10 ~= nil and WM.regions.r10.closed == true, "구름 군도는 닫힌 지역(지도 자료는 있다 — 관리자가 본다)")
expect(WM.regions.r10 ~= nil and WM.regions.r10.art ~= nil and WM.regions.r10.art.out.r6 ~= nil, "구름 군도의 지도 그림 · 백석 도성으로 나가는 곳(비행선)")
for _, rid in WMU.arted() do
	expect(rid ~= "r10", "월드맵의 탭에 구름 군도가 없다")
end
for _, rid in WM.order do
	if rid ~= "r10" then
		for _, ex in WMU.exits(rid) do
			expect(ex.to ~= "r10", rid .. "의 지도에 구름 군도로 가는 출구가 없다")
		end
	end
end
do
	local out = Voyage.route("r6st", "r10conductor")
	local home = Voyage.route("r10t", "r10conductor")
	local book = { r6m10 = { done = true, c = {} } }
	expect(out ~= nil and out.to == "r10t" and out.need == "r6m10", "가는 비행선: 구름다리 승강장의 높새 · 6편 「궁의 외벽」 뒤")
	expect(out ~= nil and typeof(out.closed) == "string" and out.closed ~= "", "가는 비행선: 닫혔다(높새의 말이 있다)")
	expect(out ~= nil and typeof(out.closed) == "string" and string.find(out.closed, "구름 군도", 1, true) == nil and string.find(out.closed, "바람개비", 1, true) == nil, "닫힌 말에 가는 곳의 이름이 없다(닫힌 동안 승강장의 누구에게나 나오는 말)")
	expect(not Voyage.open(book, out), "6편을 끝내도 태우지 않는다")
	expect(Voyage.open(book, out, true), "관리자는 탄다")
	expect(home ~= nil and home.to == "r6st" and home.closed == nil and Voyage.open({}, home), "돌아오는 비행선: 열린 6지역으로 가는 길이라 닫혀 있지 않다")
	expect(out ~= nil and home ~= nil and out.ship ~= home.ship and out.kind == "airship" and home.kind == "airship", "갑판은 제 것 둘(비행선)")
	local routes = 0
	for _, r in Voyage.ROUTES do
		if isR10[r.to] or isR10[r.from] then
			routes += 1
		end
	end
	eq(routes, 2, "10지역을 오가는 탈것은 그 둘뿐")
	-- 승강장의 해솔(태엽 마을) · 설매(눈마루 마을)는 그대로다
	local clock = Voyage.route("r6st", "r6conductor")
	local north = Voyage.route("r6st", "r8conductor")
	expect(clock ~= nil and clock.to == "r7t", "승강장의 해솔은 그대로 태엽 마을로")
	expect(north ~= nil and north.to == "r8t", "승강장의 설매는 그대로 눈마루 마을로")
end
for _, key in MAPS do
	expect(Place.hidden(key) and Place.hidden(key .. "#c2"), "닫힌 지역의 맵은 알리지 않는 자리 " .. key)
end

-- ⑤ 이름이 새지 않는다(관리자가 아닌 사람이 여는 화면의 자료): 업적 · 출석 · 칭호 · 상점 · 이벤트 · 아이템 · 일일 의뢰 · 보스 수첩 · 세계 보기 · 찾기 · 역마차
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
for _, id in { "r10conductor", "skyelder", "falconer", "spearkeeper", "worksman", "cloudkid", "nestfeeder", "ropehand" } do -- (게시판 이름표 skyboard10은 items의 NPCDO에 「일일 의뢰 창을 연다」로만 있다 — 화면에 나오는 글이 아니다 · 236의 sandboard9와 같다)
	ids[id] = true
end
table.insert(names, "구름 군도")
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
for _, file in { "daily", "achieve", "attend", "title", "bm", "event", "items" } do
	local data = req("ReplicatedStorage/shared/lune/data/" .. file .. ".generated")
	local hit = leak(data, {})
	expect(hit == nil, ("%s 자료에 10지역의 이름이 없다(%s)"):format(file, tostring(hit)))
end
do
	-- 보스 수첩(주간 보스): 공개 전 보스(dev — release false)는 빼고 본다(스케줄러 · 파티 찾기 · 입장이 dev를 관리자에게만 보인다)
	local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
	local open = {}
	for k, v in CITY.weekly do
		open[k] = v
	end
	local list = {}
	for _, b in CITY.weekly.bosses or {} do
		if not b.dev then
			table.insert(list, b)
		end
	end
	open.bosses = list
	local hit = leak(open, {})
	expect(hit == nil, "보스 수첩(주간 보스)의 자료에 10지역의 이름이 없다(" .. tostring(hit) .. ")")
	-- 일일 의뢰: 바람개비 마을의 게시판은 닫힌 동안 게임 자료에 싣지 않는다(열 때 싣는다 — 공방 daily.js의 r10)
	local DAILY = req("ReplicatedStorage/shared/lune/data/daily.generated")
	expect(DAILY.boards == nil or DAILY.boards.r10 == nil, "일일 의뢰: 닫힌 동안 바람개비 마을의 게시판이 없다")
end
for _, rid in WMU.worldRegions() do
	expect(rid ~= "r10", "「세계」 보기에 구름 군도의 칸이 없다")
end
for _, q in { "구름 군도", "바람개비", "징검다리", "바위섬", "새둥지", "높바람", "과수원", "등대", "공사판", "말뚝", "사당", "높새", "창포", "cloud", "pinwheel", "sheep" } do
	for _, e in WMU.search(q, 50) do
		expect(e.region ~= "r10", ("찾기 「%s」에 10지역의 것이 나오지 않는다(%s)"):format(q, tostring(e.text)))
	end
end
-- 역마차: 다른 땅의 정류장에서 10지역의 정류장으로 가는 삯이 없다 · 10지역 안에서는 서로 오간다(바람개비 마을 · 새둥지 섬 · 바람 등대)
do
	local Coach = req("ReplicatedStorage/shared/lune/sim/coach")
	local inside = 0
	for key in SCENES.scenes do
		if Coach.isStation(key) then
			for _, e in Coach.from(key) do
				if isR10[key] then
					expect(isR10[e.scene] == true, ("10지역의 정류장 %s에서는 10지역 안으로만 간다(%s)"):format(key, tostring(e.scene)))
					inside += 1
				else
					expect(not isR10[e.scene], ("정류장 %s의 목록에 10지역의 정류장이 없다(%s)"):format(key, tostring(e.scene)))
				end
			end
		end
	end
	expect(inside > 0, "10지역 안의 정류장끼리는 오간다")
end
