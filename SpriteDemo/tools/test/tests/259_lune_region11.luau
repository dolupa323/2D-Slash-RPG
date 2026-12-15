-- 「달의 계승자」 — 11지역 단풍 계곡(2026-12-10 — 공방 world.js의 r11 · questplay.js · maps.js의 r11t ~ r11d4 · city.js의 r10t_r11t · LUNE_PLAN)
--  사용자: "190~200지역설계및개발로넘어가" → Lv.190~200 · 바람개비 마을(10지역)의 부두에서 비행선(선장 갈바람)
--   → 맵 열여덟 · 몬스터 열하나 · 메인 열 · 사이드 여섯 · S710 ~ S719에는 닫힌 지역(관리자만)이었다
--   → 보스(2026-12-10 S710 — 사용자 "설계마치면 바로작업도 들어가"): 「깨어난 검은 뿔」 · 문은 r11d4 하나 · 방 r11fd · 상자 방 wkbox_horn(260이 본다)
--   → 2026-12-11 S720 사용자 "단풍도 바로열리는거야 이제 지역 다열릴거야": 지역과 보스를 함께 열었다 — ③ · ④ · ⑤는 257(열린 10지역)과 같은 것을 본다.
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

-- ① 맵 열여덟: 모두 11지역 · 사냥터 열하나는 한 맵에 한 종류 여덟 마리 · 싸움 수치 · 그림 · 동작
local MAPS = { "r11t", "r11a1", "r11a2", "r11a3", "r11av", "r11b1", "r11b2", "r11b3", "r11bv", "r11bl", "r11c0", "r11c1", "r11c2", "r11ck", "r11d1", "r11d2", "r11d3", "r11d4" }
local HUNT = {
	r11a1 = "leaftanuki", r11a2 = "streamotter", r11a3 = "maplemonkey", r11b1 = "redhornet", r11b2 = "orchardbadger", r11b3 = "mapletiger",
	r11c1 = "hollowlogger", r11c2 = "timberbeaver", r11d1 = "guardtotem", r11d2 = "rootspirit", r11d3 = "blackleafwraith",
}
local isR11 = {}
for _, key in MAPS do
	isR11[key] = true
	local scene = SCENES.scenes[key]
	expect(scene ~= nil, "장면 " .. key)
	if scene then
		eq(scene.region, "r11", key .. "는 11지역")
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
-- 사냥터의 레벨: Lv.190~200(사용자 "190~200지역")
do
	local n = 0
	for key in HUNT do
		for _, m in (SCENES.scenes[key] and SCENES.scenes[key].mobs) or {} do
			n += 1
			expect(typeof(m.lv) == "number" and m.lv >= 190 and m.lv <= 200, ("%s의 몬스터 레벨 190~200 — %s"):format(key, tostring(m.lv)))
		end
	end
	eq(n, 88, "11지역 사냥터 열하나 x 여덟 마리")
end

-- ② 문: 11지역의 문은 11지역 안에서만 이어진다 · 다른 지역의 어느 문도 11지역으로 가지 않는다(가는 길은 비행선 하나)
--  명예의 전당(r11_fame — 단풍골 마을의 건물)도 11지역의 것이다(맵 열여덟에는 세지 않는다)
--  보스의 방(r11fd) · 상자 방(wkbox_horn)도 11지역의 것이다(2026-12-10 S710) · 보스 문은 r11d4의 하나(→ 깨어난 검은 뿔)
isR11.r11_fame = true
isR11.r11fd = true
isR11.wkbox_horn = true
expect(SCENES.scenes.r11_fame ~= nil, "단풍골 마을의 명예의 전당")
local bossDoors = 0
for key, scene in SCENES.scenes do
	for _, p in scene.portals or {} do
		if p.weekly then
			if isR11[key] then
				bossDoors += 1
				expect(key == "r11d4" and p.to == "blackhorn", ("11지역의 보스 문은 r11d4 → 깨어난 검은 뿔 하나(%s → %s)"):format(key, tostring(p.to)))
			end
		elseif isR11[key] then
			expect(isR11[p.to] == true, ("%s의 문 「%s」은 11지역 안으로"):format(key, tostring(p.label)))
		else
			expect(not isR11[p.to], ("다른 지역의 문이 11지역으로 가지 않는다(%s → %s)"):format(key, tostring(p.to)))
		end
	end
end
eq(bossDoors, 1, "11지역의 보스 문 하나")
for _, key in MAPS do
	local scene = SCENES.scenes[key]
	for _, p in (scene and scene.portals) or {} do
		if p.weekly then
			continue -- (보스 문은 장면이 아니라 보스로 간다 — 돌아오는 문은 보스 방 r11fd의 것: 260이 본다)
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

-- ③ 메인 열 · 사이드 여섯: 있다 · 11지역의 것 · 열린 지역이라 받을 수 있다 · 메인은 보스를 잡지 않는다(이야기 — 사용자 2026-10-24)
local sides = 0
for i = 1, 10 do
	local q = Q["r11m" .. i]
	expect(q ~= nil, "메인 r11m" .. i .. "가 있다")
	if q then
		expect(q.kind == "main" and q.region == "r11", q.id .. ": 11지역의 메인")
		expect(q.playable, q.id .. ": 열린 지역 — 받을 수 있는 메인(2026-12-11 S720)")
		expect(q.lv >= 190 and q.lv <= 200, q.id .. ": Lv.190~200 — " .. tostring(q.lv))
		for _, st in q.steps do
			if st.type == "kill" then
				local mob = COMBAT.mobs[st.mob]
				expect(mob ~= nil and not mob.story and not mob.boss, q.id .. ": 메인이 잡는 것은 여느 몬스터 — " .. tostring(st.mob))
			end
		end
	end
end
for _, def in D.list do
	if def.region == "r11" and def.kind ~= "main" and string.sub(def.id, 1, 2) ~= "wq" then -- (보스 퀘스트는 보스를 지을 때)
		sides += 1
		expect(def.playable, def.id .. ": 열린 지역 — 받을 수 있는 퀘스트")
	end
end
eq(sides, 6, "11지역의 사이드 여섯")
eq(Q.r11m1 and Q.r11m1.after, "r10m10", "첫 메인 r11m1은 10지역의 마지막 메인 「날개가 잠든 곳」 뒤(창포가 남은 한 집안을 말해 준다)")

-- ④ 11지역을 열었다(2026-12-11 S720 사용자 "단풍도 바로열리는거야 이제 지역 다열릴거야" — 그 전 S710 ~ S719: 닫힌 지역):
--  지도의 탭 · 10지역 지도의 출구 · 「세계」 보기 · 찾기 · 비행선(10지역의 마지막 메인 「날개가 잠든 곳」 뒤) · 파티의 자리
expect(WM.regions.r11 ~= nil and not WM.regions.r11.closed, "단풍 계곡은 열린 지역")
expect(WM.regions.r11 ~= nil and WM.regions.r11.art ~= nil and WM.regions.r11.art.out.r10 ~= nil, "단풍 계곡의 지도 그림 · 구름 군도로 나가는 곳(비행선)")
do
	local tab, world, exit = false, false, false
	for _, rid in WMU.arted() do
		tab = tab or rid == "r11"
	end
	for _, rid in WMU.worldRegions() do
		world = world or rid == "r11"
	end
	for _, ex in WMU.exits("r10") do
		exit = exit or ex.to == "r11"
	end
	expect(tab, "월드맵의 탭에 단풍 계곡이 있다")
	expect(world, "「세계」 보기에 단풍 계곡의 칸이 있다(ui/worldmap.luau WORLD.at · 대륙 그림의 넷째 줄 — 공방 journey.js WORLDVIEW · 그림을 아래로 한 줄 넓혔다)")
	expect(WM.world ~= nil and WM.world.spots.r11 ~= nil, "대륙 그림 위에 단풍 계곡의 자리가 있다")
	expect(exit, "구름 군도의 지도에 단풍 계곡으로 가는 출구가 있다(비행선)")
	local found = false
	for _, e in WMU.search("단풍골", 50) do
		found = found or e.region == "r11"
	end
	expect(found, "찾기 「단풍골」에 11지역의 것이 나온다")
end
do
	local out = Voyage.route("r10t", "r11conductor")
	local home = Voyage.route("r11t", "r11conductor")
	local book = { r10m10 = { done = true, c = {} } }
	expect(out ~= nil and out.to == "r11t" and out.need == "r10m10", "가는 비행선: 바람개비 마을의 갈바람 · 10지역의 마지막 메인 뒤")
	expect(out ~= nil and out.closed == nil, "가는 비행선: 닫혀 있지 않다")
	expect(out ~= nil and typeof(out.locked) == "string" and out.locked ~= "", "아직 못 타는 사람에게 하는 말이 있다(닫혀 있던 때의 말이 아니다)")
	expect(not Voyage.open({}, out), "10지역을 끝내지 않으면 태우지 않는다")
	expect(Voyage.open(book, out), "10지역을 끝내면 태운다")
	expect(home ~= nil and home.to == "r10t" and home.closed == nil and Voyage.open({}, home), "돌아오는 비행선: 열려 있다")
	expect(out ~= nil and home ~= nil and out.ship ~= home.ship and out.kind == "airship" and home.kind == "airship", "갑판은 제 것 둘(비행선)")
	local routes = 0
	for _, r in Voyage.ROUTES do
		if isR11[r.to] or isR11[r.from] then
			routes += 1
		end
	end
	eq(routes, 4, "11지역을 오가는 탈것은 갈바람의 비행선 둘 + 너울의 비행선 둘(단풍골 마을 ↔ 금물결 도시 — 2026-12-16 S790)뿐")
	-- 바람개비 마을의 높새(구름다리 승강장으로)는 그대로다
	local back = Voyage.route("r10t", "r10conductor")
	expect(back ~= nil and back.to == "r6st" and back.closed == nil, "바람개비 마을의 높새는 그대로 구름다리 승강장으로")
end
for _, key in MAPS do
	expect(not Place.hidden(key), "열린 지역의 맵은 파티에 알리는 자리 " .. key)
end

-- ⑤ 이름이 새지 않는다(관리자가 아닌 사람이 여는 화면의 자료): 업적 · 출석 · 칭호 · 상점 · 이벤트 · 아이템 · 역마차
--  (열고 나서 뺀 것: 일일 의뢰 = 11지역의 게시판이 생겼다 · 보스 수첩 = 깨어난 검은 뿔이 나온다 · 세계 보기 · 찾기 = 나온다 — 위 ④와 아래)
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
for _, id in { "r11conductor", "leafelder", "miller", "swordkeeper", "camphand", "leafkid", "gotgam", "loghand" } do -- (게시판 이름표 leafboard11은 items의 NPCDO에 「일일 의뢰 창을 연다」로만 있다 — 화면에 나오는 글이 아니다 · 257의 skyboard10과 같다)
	ids[id] = true
end
table.insert(names, "단풍 계곡")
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
-- (보스 주화 BOSSCOIN: 11지역 보스 깨어난 검은 뿔의 세트 — 단풍 주화 — 는 조각을 주는 11지역 사냥터(r11d1 ~ d3)를 적는다 — 그 보스의 것이라 뺀다 · 257의 검은 날개와 같다)
local devBoss = { blackhorn = true }
for _, file in { "achieve", "attend", "title", "bm", "event", "items" } do
	local data = req("ReplicatedStorage/shared/lune/data/" .. file .. ".generated")
	if file == "items" and data.BOSSCOIN then
		local open = {}
		for k, v in data do
			open[k] = v
		end
		local coin = {}
		for k, v in data.BOSSCOIN do
			coin[k] = v
		end
		local sets = {}
		for _, st in data.BOSSCOIN.sets or {} do
			if not devBoss[st.boss] then
				table.insert(sets, st)
			end
		end
		coin.sets = sets
		open.BOSSCOIN = coin
		data = open
	end
	local hit = leak(data, {})
	expect(hit == nil, ("%s 자료에 11지역의 이름이 없다(%s)"):format(file, tostring(hit)))
end
do
	-- 일일 의뢰: 단풍골 마을의 「단풍골 의뢰 게시판」(Lv.190부터 — 공방 daily.js · 닫힌 동안에는 게임 자료에 싣지 않았다)
	local DAILY = req("ReplicatedStorage/shared/lune/data/daily.generated")
	local b = DAILY.boards and DAILY.boards.r11
	expect(b ~= nil and b.scene == "r11t" and b.npc == "leafboard11" and b.from == 190, "일일 의뢰: 단풍골 마을의 게시판(Lv.190부터)")
	local mobs = 0
	for _, q in (b and b.pool) or {} do
		if isR11[q.scene] then
			mobs += 1
		end
	end
	expect(mobs >= 2, "일일 의뢰: 단풍 계곡의 사냥터에서 뽑는다 — " .. mobs)
	-- 보스 수첩(주간 보스): 깨어난 검은 뿔이 공개됐다(dev가 없다)
	local found = nil
	for _, wb in req("ReplicatedStorage/shared/lune/data/city.generated").weekly.bosses or {} do
		if wb.id == "blackhorn" then
			found = wb
		end
	end
	expect(found ~= nil and not found.dev, "보스 수첩: 깨어난 검은 뿔은 공개한 보스(2026-12-11 S720)")
end
-- 역마차: 다른 땅의 정류장에서 11지역의 정류장으로 가는 삯이 없다 · 11지역 안에서는 서로 오간다
do
	local Coach = req("ReplicatedStorage/shared/lune/sim/coach")
	local inside = 0
	for key in SCENES.scenes do
		if Coach.isStation(key) then
			for _, e in Coach.from(key) do
				if isR11[key] then
					expect(isR11[e.scene] == true, ("11지역의 정류장 %s에서는 11지역 안으로만 간다(%s)"):format(key, tostring(e.scene)))
					inside += 1
				else
					expect(not isR11[e.scene], ("정류장 %s의 목록에 11지역의 정류장이 없다(%s)"):format(key, tostring(e.scene)))
				end
			end
		end
	end
	expect(inside > 0, "11지역 안의 정류장끼리는 오간다")
end
