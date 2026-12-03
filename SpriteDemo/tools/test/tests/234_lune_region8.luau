-- 「달의 계승자」 — 8지역 얼음 산맥(2026-12-03 — 공방 design/snowPlan.js · world.js의 r8 · questplay.js의 PLAY8 · maps.js의 r8t ~ r8d4 · LUNE_PLAN S599)
--  사용자: "추가지역, 보스,스토리 개발해 수직으로 확장하지않고, 태엽마을이랑 동일밸류지역추가, 잔재랑 동급 보스 추가, 스토리 추가야" → 「A」(북쪽 설원)
--   → 지역은 지어져 있고(맵 열여덟 · 몬스터 열하나 · 메인 열 · 사이드 여섯), 처음에는 닫힌 지역(공방 world.js CLOSED_REGIONS)이었다.
--   2026-12-03 S606 사용자 "탈것들도 수정하고, 8,9지역, 보스도 바로 공개여" → 열었다: 7지역을 연 뒤의 검사(197)와 같은 것을 본다.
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

-- ① 맵 열여덟: 모두 8지역 · 사냥터 열하나는 한 맵에 한 종류 여덟 마리 · 싸움 수치 · 그림 · 동작
local MAPS = { "r8t", "r8a1", "r8a2", "r8a3", "r8av", "r8b1", "r8b2", "r8b3", "r8bv", "r8bl", "r8c0", "r8c1", "r8c2", "r8ck", "r8d1", "r8d2", "r8d3", "r8d4" }
local HUNT = {
	r8a1 = "iciclebat", r8a2 = "icecrab", r8a3 = "frostbeetle", r8b1 = "snowwolf", r8b2 = "frostboar", r8b3 = "yeti",
	r8c1 = "hollowdigger", r8c2 = "icelantern", r8d1 = "frozensentry", r8d2 = "iceknight", r8d3 = "blackicewraith",
}
local isR8 = {}
for _, key in MAPS do
	isR8[key] = true
	local scene = SCENES.scenes[key]
	expect(scene ~= nil, "장면 " .. key)
	if scene then
		eq(scene.region, "r8", key .. "는 8지역")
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
-- 사냥터의 레벨: 태엽 고원과 같은 Lv.170~180(사용자 "태엽마을이랑 동일밸류")
do
	local n = 0
	for key in HUNT do
		for _, m in (SCENES.scenes[key] and SCENES.scenes[key].mobs) or {} do
			n += 1
			expect(typeof(m.lv) == "number" and m.lv >= 170 and m.lv <= 180, ("%s의 몬스터 레벨 170~180 — %s"):format(key, tostring(m.lv)))
		end
	end
	eq(n, 88, "8지역 사냥터 열하나 x 여덟 마리")
end

-- ② 문: 8지역의 문은 8지역 안에서만 이어진다 · 다른 지역의 어느 문도 8지역으로 가지 않는다(가는 길은 비행선 하나)
--  보스의 방 · 보상의 방(얼어붙은 검은 발톱 — 2026-12-03)도 8지역의 것이다(맵 열여덟에는 세지 않는다) · 보스의 문(weekly)은 장면이 아니라 보스로 간다
for _, key in { "r8fd", "wkbox_claw", "r8_fame" } do -- (r8_fame = 눈마루 마을의 명예의 전당 — 2026-12-04 S617)
	expect(SCENES.scenes[key] ~= nil, "보스의 방 " .. key)
	isR8[key] = true
end
for key, scene in SCENES.scenes do
	for _, p in scene.portals or {} do
		if p.weekly then
			expect(not isR8[key] or p.weekly == "blackclaw", ("8지역의 보스 문은 검은 발톱의 것(%s)"):format(key))
		elseif isR8[key] then
			expect(isR8[p.to] == true, ("%s의 문 「%s」은 8지역 안으로"):format(key, tostring(p.label)))
		else
			expect(not isR8[p.to], ("다른 지역의 문이 8지역으로 가지 않는다(%s → %s)"):format(key, tostring(p.to)))
		end
	end
end
for _, key in MAPS do
	local scene = SCENES.scenes[key]
	for _, p in (scene and scene.portals) or {} do
		if p.weekly then
			continue -- (보스의 문 — 보스의 방에서는 끝나면 문 앞으로 돌아온다: 위의 「8지역 안으로」가 본다)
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

-- ③ 메인 열 · 사이드 여섯: 있다 · 8지역의 것 · 열린 지역이라 받을 수 있다 · 메인은 보스를 잡지 않는다(이야기 — 사용자 2026-10-24)
local sides = 0
for i = 1, 10 do
	local q = Q["r8m" .. i]
	expect(q ~= nil, "메인 r8m" .. i .. "가 있다")
	if q then
		expect(q.kind == "main" and q.region == "r8", q.id .. ": 8지역의 메인")
		expect(q.playable, q.id .. ": 열린 지역 — 받을 수 있는 메인(2026-12-03 S606)")
		expect(q.lv >= 170 and q.lv <= 180, q.id .. ": Lv.170~180 — " .. tostring(q.lv))
		for _, st in q.steps do
			if st.type == "kill" then
				local mob = COMBAT.mobs[st.mob]
				expect(mob ~= nil and not mob.story and not mob.boss, q.id .. ": 메인이 잡는 것은 여느 몬스터 — " .. tostring(st.mob))
			end
		end
	end
end
for _, def in D.list do
	if def.region == "r8" and def.kind ~= "main" and string.sub(def.id, 1, 2) ~= "wq" then -- (wq12 = 보스 퀘스트 — 아래 시험 235가 본다)
		sides += 1
		expect(def.playable, def.id .. ": 열린 지역 — 받을 수 있는 퀘스트")
	end
end
eq(sides, 6, "8지역의 사이드 여섯")
eq(Q.r8m1 and Q.r8m1.after, "r6m10", "첫 메인 r8m1은 6편의 끝 「궁의 외벽」 뒤(태엽 고원과 나란히)")

-- ④ 8지역을 열었다(2026-12-03 S606 — 그 전: 닫힌 지역): 지도의 탭 · 6지역 지도의 출구 · 「세계」 보기 · 찾기 · 비행선(6편의 끝 뒤) · 파티의 자리
expect(WM.regions.r8 ~= nil and not WM.regions.r8.closed, "얼음 산맥은 열린 지역")
do
	local tab, world, exit = false, false, false
	for _, rid in WMU.arted() do
		tab = tab or rid == "r8"
	end
	for _, rid in WMU.worldRegions() do
		world = world or rid == "r8"
	end
	for _, ex in WMU.exits("r6") do
		exit = exit or ex.to == "r8"
	end
	expect(tab, "월드맵의 탭에 얼음 산맥이 있다")
	expect(world, "「세계」 보기에 얼음 산맥의 칸이 있다")
	expect(exit, "백석 도성의 지도에 얼음 산맥으로 가는 출구가 있다(비행선)")
	local found = false
	for _, e in WMU.search("눈마루", 50) do
		found = found or e.region == "r8"
	end
	expect(found, "찾기 「눈마루」에 8지역의 것이 나온다")
	expect(WM.regions.r8.art ~= nil and WM.regions.r8.art.out.r6 ~= nil, "얼음 산맥의 지도 그림 · 백석 도성으로 나가는 곳")
end
do
	local out = Voyage.route("r6st", "r8conductor")
	local home = Voyage.route("r8t", "r8conductor")
	local book = { r6m10 = { done = true, c = {} } }
	expect(out ~= nil and out.to == "r8t" and out.need == "r6m10", "가는 비행선: 승강장의 설매 · 6편의 마지막 메인 뒤")
	expect(out ~= nil and out.closed == nil, "가는 비행선: 닫혀 있지 않다")
	expect(out ~= nil and typeof(out.locked) == "string" and string.find(out.locked, "궁의 외벽", 1, true) ~= nil, "아직 못 타는 사람에게: 「궁의 외벽」 일부터(닫혀 있던 때의 말이 아니다)")
	expect(not Voyage.open({}, out), "6편을 끝내지 않으면 태우지 않는다")
	expect(Voyage.open(book, out), "6편을 끝내면 태운다")
	expect(home ~= nil and home.to == "r6st" and home.closed == nil and Voyage.open({}, home), "돌아오는 비행선: 열려 있다")
	expect(out ~= nil and home ~= nil and out.ship ~= home.ship and out.ship ~= "air_out" and home.ship ~= "air_home", "갑판은 제 것(은달 항구의 비행선 갑판을 같이 쓰지 않는다)")
	local routes = 0
	for _, r in Voyage.ROUTES do
		if isR8[r.to] or isR8[r.from] then
			routes += 1
		end
	end
	eq(routes, 2, "8지역을 오가는 탈것은 그 둘뿐")
	-- 승강장의 해솔(태엽 고원 비행선)은 그대로다
	local r7 = Voyage.route("r6st", "r6conductor")
	expect(r7 ~= nil and r7.to == "r7t", "승강장의 해솔은 그대로 태엽 고원으로")
end
for _, key in MAPS do
	expect(not Place.hidden(key), "열린 지역의 맵은 파티에 알리는 자리 " .. key)
end

-- ⑤ 이름이 새지 않는다(관리자가 아닌 사람이 여는 화면의 자료): 업적 · 출석 · 칭호 · 상점 · 이벤트 · 아이템 · 역마차
--  (열고 나서 뺀 것: 일일 의뢰 = 8지역의 게시판이 생겼다 · 보스 수첩 = 검은 발톱이 공개되어 문의 자리가 8지역 · 세계 보기 · 찾기 = 나온다 — 위 ④와 아래)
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
for _, id in { "r8conductor", "snowelder", "axehunter", "icefisher", "campworker", "snowkid", "oldfisher", "icehauler" } do -- (게시판 이름표 mtnboard는 items의 NPCDO에 「일일 의뢰 창을 연다」로만 있다 — 화면에 나오는 글이 아니다 · 197의 clockboard와 같다)
	ids[id] = true
end
table.insert(names, "얼음 산맥")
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
		if v.boss == "blackclaw" then
			return nil -- 공개 전 보스(관리자만)의 것: 서리 주화 묶음(흑빙 결정이 나오는 맵 — 서버가 떨어뜨릴 곳을 안다 · 화면의 「나오는 곳」 글에는 맵 이름이 없다) · 서리 발톱 훈장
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
	expect(hit == nil, ("%s 자료에 8지역의 이름이 없다(%s)"):format(file, tostring(hit)))
end
do
	-- 보스 수첩(주간 보스): 공개 전 보스(dev — release false)가 없다(검은 발톱 · 검은 꼬리를 함께 열었다 — 2026-12-03 S606)
	local CITY = req("ReplicatedStorage/shared/lune/data/city.generated")
	local claw = false
	for _, b in CITY.weekly.bosses or {} do
		expect(not b.dev, "공개 전 보스가 없다 — " .. tostring(b.id))
		claw = claw or b.id == "blackclaw"
	end
	expect(claw, "보스 수첩에 얼어붙은 검은 발톱이 있다")
	-- 일일 의뢰: 눈마루 마을의 「눈마루 의뢰 게시판」(Lv.170부터 — 공방 daily.js · 닫힌 동안에는 게임 자료에 싣지 않았다)
	local DAILY = req("ReplicatedStorage/shared/lune/data/daily.generated")
	local b = DAILY.boards and DAILY.boards.r8
	expect(b ~= nil and b.scene == "r8t" and b.npc == "mtnboard" and b.from == 170, "일일 의뢰: 눈마루 마을의 게시판(Lv.170부터)")
	local mobs = 0
	for _, q in (b and b.pool) or {} do
		if isR8[q.scene] then
			mobs += 1
		end
	end
	expect(mobs >= 2, "일일 의뢰: 얼음 산맥의 사냥터에서 뽑는다 — " .. mobs)
end
-- 역마차: 다른 땅의 정류장에서 8지역의 정류장으로 가는 삯이 없다 · 8지역 안에서는 서로 오간다(눈마루 마을 · 얼음 낚시터 · 사냥꾼 오두막)
do
	local Coach = req("ReplicatedStorage/shared/lune/sim/coach")
	local inside = 0
	for key in SCENES.scenes do
		if Coach.isStation(key) then
			for _, e in Coach.from(key) do
				if isR8[key] then
					expect(isR8[e.scene] == true, ("8지역의 정류장 %s에서는 8지역 안으로만 간다(%s)"):format(key, tostring(e.scene)))
					inside += 1
				else
					expect(not isR8[e.scene], ("정류장 %s의 목록에 8지역의 정류장이 없다(%s)"):format(key, tostring(e.scene)))
				end
			end
		end
	end
	expect(inside > 0, "8지역 안의 정류장끼리는 오간다")
end
