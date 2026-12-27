-- 월드맵의 셈 — 화면을 모르는 셈이다(그리는 것은 client/lune/ui/mapWindow.luau · 자동 검사가 그대로 부른다).
--  메이플스토리의 월드맵 · 길라잡이처럼: 그 지역의 맵들이 길로 이어진 그림에서 ① 내가 있는 곳 ② 맵마다의 레벨과 몬스터 ③ 퀘스트를 받을 곳(!) · 돌려줄 곳(?) ④ 내 레벨에 맞는 사냥터를 알려 준다.
--  자료는 data/worldmap.generated.luau(공방 js/lune/design/journey.js의 그림) · 맵의 몬스터와 주민은 data/scenes.generated.luau.
local D = require(script.Parent.Parent.data["worldmap.generated"])
local SCENES = require(script.Parent.Parent.data["scenes.generated"])
local COMBAT = require(script.Parent.Parent.data["combat.generated"])
local Quests = require(script.Parent.Parent.sim.quests)
local Lang = require(script.Parent.Parent.lang) -- 화면의 말(찾기가 영문 이름으로도 찾는다 — 2026-11-19)
local Navi = require(script.Parent.navi) -- 퀘스트 길찾기(켠 퀘스트가 있으면 「가는 길」이 그것을 따른다)
local Voyage = require(script.Parent.Parent.sim.voyage) -- 배(초승달 마을 ↔ 은달 항구 — 2026-10-16)

-- 그 장면에서 한 걸음에 닿는 곳: 문들 + 배(선장에게 말을 걸면 닿는 곳 · 갑판 위면 닿는 곳 — 문이 아니라 { to, ship = true }).
--  사용자 2026-10-16 "왜 대도시로 넘어갈때 배타는건 구현을 안합니까 왜 그냥 포탈이에요" — 마을 ↔ 항구는 문이 없다. 지도의 길 · 이어지는 곳은 배도 길로 친다
local function hopsOf(key: string)
	local out = table.clone(SCENES.scenes[key].portals or {})
	for _, r in Voyage.routesFrom(key) do
		table.insert(out, { to = r.to, ship = true, need = r.need })
	end
	local onShip = Voyage.onShip(key)
	if onShip then
		table.insert(out, { to = onShip.to, ship = true })
	end
	return out
end

local WM = {}
WM.data = D
WM.order = D.order
-- 그림으로 된 지도(client/lune/ui/mapWindow.luau): 그림의 크기 · 오른쪽 글 칸의 폭과 줄 수
WM.ART_W, WM.ART_H = D.artSize.w, D.artSize.h
WM.SIDE_W = 190
WM.SIDE = { mobLines = 2, npcLines = 2, routeLines = 2 }
WM.PIN = { town = 5, village = 5, rest = 4, hunt = 4, road = 3, climb = 4, dead = 3, boss = 4, out = 5 } -- 표시의 반지름(가운데에서 가장자리까지 — 점). out = 다른 지역
WM.PLATE = { padX = 4, h = 14, gap = 3 } -- 이름표: 글의 양옆 여백 · 높이 · 표시와의 사이

-- 그림이 있는 지역들(탭의 차례) — 그림이 없는 지역은 월드맵에 나오지 않는다
--  closed = 아직 열지 않은 지역(2026-11-10 사용자 "일단 신지역은 아직 막아둬"): 탭에 넣지 않는다(그 안에 서 있는 관리자에게는 mapWindow가 그 지역을 연다)
function WM.arted(): { string }
	local out = {}
	for _, rid in D.order do
		if D.regions[rid].art and not D.regions[rid].closed then
			table.insert(out, rid)
		end
	end
	return out
end

-- 마디를 이름표로 찾는 표: [지역][마디] = 마디
local byId = {}
for rid, region in D.regions do
	byId[rid] = {}
	for i, n in region.nodes do
		byId[rid][n.id] = n
		n.order = i
	end
end

function WM.region(rid: any)
	return if typeof(rid) == "string" then D.regions[rid] else nil
end

function WM.node(rid: string, id: string)
	return byId[rid] and byId[rid][id]
end

-- 그 장면이 어느 지역의 어느 마디인가. 마디에 없는 장면(가게 · 사당 같은 실내 · 숨은 방)은 문을 따라 가장 가까운 마디다. 못 찾으면 nil
local nodeCache = {}
function WM.nodeOf(sceneKey: any): (string?, string?)
	if typeof(sceneKey) ~= "string" or not SCENES.scenes[sceneKey] then
		return nil, nil
	end
	sceneKey = string.match(sceneKey, "^(.-)#c?w?p?[nh]?%d+$") or sceneKey -- 토벌의 방(rf1#3) = 그 장면(rf1) — 캐시가 방마다 쌓이지 않게(2026-10-16)
	local hit = nodeCache[sceneKey]
	if hit ~= nil then
		if hit == false then
			return nil, nil
		end
		return hit.region, hit.node
	end
	local seen = { [sceneKey] = true }
	local queue, at = { sceneKey }, 1
	local found = nil
	while queue[at] do
		local key = queue[at]
		at += 1
		if D.sceneNode[key] then
			found = D.sceneNode[key]
			break
		end
		-- 퀘스트를 받아야 열리는 문(need — 달의 사당 안의 「사당 지하」)은 늘 열린 문 다음에 따라간다: 사당 안은 지하가 아니라 마을의 마디다
		local next, gated = {}, {}
		for _, p in hopsOf(key) do
			if SCENES.scenes[p.to] and not seen[p.to] then
				seen[p.to] = true
				table.insert(if p.need or p.done then gated else next, p.to)
			end
		end
		table.sort(next) -- 차례가 늘 같게
		table.sort(gated)
		for _, k in next do
			table.insert(queue, k)
		end
		for _, k in gated do
			table.insert(queue, k)
		end
	end
	nodeCache[sceneKey] = found or false
	if found then
		return found.region, found.node
	end
	return nil, nil
end

-- 그 마디의 몬스터 레벨(가장 낮은 · 가장 높은). 몬스터가 없으면 nil
function WM.levels(node): (number?, number?)
	local lo, hi = nil, nil
	for _, key in node.scenes do
		for _, m in SCENES.scenes[key].mobs or {} do
			lo = if lo then math.min(lo, m.lv) else m.lv
			hi = if hi then math.max(hi, m.lv) else m.lv
		end
	end
	return lo, hi
end

-- 「Lv.14~15」 · 한 레벨이면 「Lv.9」 · 몬스터가 없으면 빈 글
function WM.levelText(node): string
	local lo, hi = WM.levels(node)
	if not lo then
		return ""
	end
	return if lo == hi then ("Lv.%d"):format(lo) else ("Lv.%d~%d"):format(lo, hi :: number)
end

-- 그 마디에 나오는 몬스터의 이름들(겹치지 않게, 맵의 차례대로)
function WM.mobNames(node): { string }
	local out, seen = {}, {}
	for _, key in node.scenes do
		for _, m in SCENES.scenes[key].mobs or {} do
			local def = COMBAT.mobs[m.kind]
			local name = if def then def.name else m.kind
			if not seen[name] then
				seen[name] = true
				table.insert(out, name)
			end
		end
	end
	return out
end

-- 그 지역의 마디마다 서 있는 주민: [마디] = { [주민 id] = 이름 } — 실내의 주민은 그 건물이 선 마디에 든다
local npcCache = {}
local houseCache = {} -- [지역][마디][주민 이름] = 그 주민이 선 집의 이름(집 밖에도 서 있으면 false — 2026-11-28)
function WM.npcs(rid: string)
	if npcCache[rid] then
		return npcCache[rid]
	end
	local out, houses = {}, {}
	for key, sc in SCENES.scenes do
		if sc.npcs and #sc.npcs > 0 then
			local r, id = WM.nodeOf(key)
			if r == rid and id then
				out[id] = out[id] or {}
				houses[id] = houses[id] or {}
				local _, house = Quests.placeParts(key)
				for _, n in sc.npcs do
					if not n.stone then -- 비석(명예의 전당)은 주민이 아니다
						out[id][n.id] = n.name
						if house and houses[id][n.name] == nil then
							houses[id][n.name] = house
						elseif not house then
							houses[id][n.name] = false
						end
					end
				end
			end
		end
	end
	npcCache[rid] = out
	houseCache[rid] = houses
	return out
end
-- 그 마디의 그 주민이 선 집(마을의 문으로 들어가는 집 · 가게) — 집 밖에 서 있으면 nil(찾기의 「갈매 — 은달 항구 「갈매의 집」」: 2026-11-28)
function WM.npcHouse(rid: string, nodeId: string, name: string): string?
	WM.npcs(rid)
	local h = houseCache[rid] and houseCache[rid][nodeId] and houseCache[rid][nodeId][name]
	return if h then h else nil
end

-- 그 마디의 주민 이름들(가나다 차례)
function WM.npcNames(rid: string, nodeId: string): { string }
	local out = {}
	for _, name in WM.npcs(rid)[nodeId] or {} do
		table.insert(out, name)
	end
	table.sort(out)
	return out
end

-- 퀘스트의 표시: [마디] = "?"(돌려줄 것이 있다) · "!"(받을 것이 있다). 그 지역의 마디만.
--  돌려줄 것 = 다 한 퀘스트를 돌려받는 주민이 선 마디 · 받을 것 = 지금 받을 수 있는 퀘스트를 주는 주민이 선 마디(그 퀘스트를 하는 맵에서 가장 가까운 곳)
function WM.marks(rid: string, book, level: number): { [string]: string }
	local out = {}
	local npcs = WM.npcs(rid)
	for _, def in Quests.list do
		local state = Quests.state(book, level, def.id)
		if state == "ready" then
			for nodeId, set in npcs do
				if set[def.endNpc] then
					out[nodeId] = "?"
				end
			end
		elseif state == "open" and not def.auto then
			local key = Quests.giverScene(def)
			local r, nodeId = WM.nodeOf(key)
			if r == rid and nodeId and out[nodeId] ~= "?" then
				out[nodeId] = "!"
			end
		end
	end
	return out
end

-- 내 레벨에 맞는 사냥터(그 지역에서): 몬스터의 가장 낮은 레벨이 내 레벨을 넘지 않는 마디 가운데 그 레벨이 가장 높은 것 — 같으면 그림의 차례가 앞선 것.
--  모두 내 레벨보다 높으면 가장 낮은 마디. 사냥터가 없는 지역이면 nil
function WM.recommend(rid: string, level: number): string?
	local region = D.regions[rid]
	if not region then
		return nil
	end
	local best, bestLo, lowest, lowestLo = nil, -1, nil, math.huge
	for _, n in region.nodes do
		local lo = WM.levels(n)
		-- 이야기의 방(사당 지하 — 그 퀘스트를 하는 동안에만 병사가 나온다)은 사냥터로 권하지 않는다
		local story = false
		for _, key in n.scenes do
			story = story or SCENES.scenes[key].story == true
		end
		if lo and not story then
			if lo <= level and lo > bestLo then
				best, bestLo = n.id, lo
			end
			if lo < lowestLo then
				lowest, lowestLo = n.id, lo
			end
		end
	end
	return best or lowest
end

-- 온 세계에서 내 레벨에 맞는 사냥터(2026-12-27 S868 — 디스코드 질문 「92렙인데 98퀘 받으려고 사냥으로 레벨업 하긴 …」 · 「사냥효율은 어디가 젤 좋나요」):
--  열린 지역의 사냥터 가운데 가장 낮은 몬스터가 내 레벨을 넘지 않으면서 그 레벨이 가장 높은 곳(WM.recommend와 같은 잣대 — 지역 하나가 아니라 모두에서). 같으면 탭의 차례가 앞선 것.
--  reach(장면) = 거기까지 갈 수 있는가(부르는 쪽이 준다 — 퀘스트로 열리는 문 너머의 사냥터를 권하지 않게 · 위에서부터 BEST_TRY곳까지 본다). 모두 못 가면(보스 방 안 …) 맨 위의 것
WM.BEST_TRY = 12
function WM.best(level: number, reach: ((string) -> boolean)?): (string?, string?)
	local list = {}
	for order, rid in WM.worldRegions() do
		for i, n in D.regions[rid].nodes do
			local lo = WM.levels(n)
			local story = false
			for _, key in n.scenes do
				story = story or SCENES.scenes[key].story == true
			end
			if lo and lo <= level and not story then
				table.insert(list, { rid = rid, id = n.id, lo = lo, at = order * 1000 + i, scene = n.scenes[1] })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.lo > b.lo or (a.lo == b.lo and a.at < b.at)
	end)
	if reach then
		for i = 1, math.min(#list, WM.BEST_TRY) do
			if reach(list[i].scene) then
				return list[i].rid, list[i].id
			end
		end
	end
	local top = list[1]
	if top then
		return top.rid, top.id
	end
	return nil, nil
end

-- ---------- 다른 지역으로 이어지는 곳 ----------
-- 그 지역의 마디에서 문 하나로 다른 지역의 마디에 닿는 것들: { { node, to(지역), toNode } … } — 그림의 차례, 같은 마디면 탭의 차례.
--  예: 초승 고개의 수비대 야영지 → 은달 항구(성문 거리) · 은달 항구의 부두 → 수정 숲(반달 나루) · 물마루 바다(물마루 마을)
local exitCache = {}
function WM.exits(rid: string)
	if exitCache[rid] then
		return exitCache[rid]
	end
	local out, seen, rank = {}, {}, {}
	for i, id in D.order do
		rank[id] = i
	end
	local region = D.regions[rid]
	for _, n in (if region then region.nodes else {}) do
		for _, key in n.scenes do
			for _, p in hopsOf(key) do
				local to = D.sceneNode[p.to]
				if to and to.region ~= rid and not seen[n.id .. ">" .. to.region] and not (D.regions[to.region] and D.regions[to.region].closed) then -- (아직 열지 않은 지역으로 가는 출구는 싣지 않는다 — 2026-11-10)
					seen[n.id .. ">" .. to.region] = true
					table.insert(out, { node = n.id, to = to.region, toNode = to.node })
				end
			end
		end
	end
	table.sort(out, function(a, b)
		local na, nb = byId[rid][a.node].order, byId[rid][b.node].order
		if na ~= nb then
			return na < nb
		end
		return rank[a.to] < rank[b.to]
	end)
	exitCache[rid] = out
	return out
end

-- 그 마디에서 이어지는 다른 지역들(없으면 빈 표)
function WM.exitsOf(rid: string, nodeId: string)
	local out = {}
	for _, ex in WM.exits(rid) do
		if ex.node == nodeId then
			table.insert(out, ex)
		end
	end
	return out
end

-- 마디 아래에 적는 줄들(그림): 짧은 이름 · 몬스터의 레벨(있으면) · 이어지는 지역마다 「→ 은달 항구」. { { text, kind = "name" | "level" | "exit", exit? } … }
WM.ROWS_MAX = 5 -- 마디 아래에 적는 줄의 끝(이름 + 이어지는 지역 넷 — 은달 항구 한 장: 초승 고개(배) · 수정 숲 · 땅속 화롯골(비행선) · 물마루 바다. 2026-10-13에 셋 → 넷, 2026-10-16 도시를 한 장으로 합쳐 넷 → 다섯)
function WM.rows(rid: string, node)
	local rows = { { text = node.label, kind = "name" } }
	local lv = WM.levelText(node)
	if lv ~= "" then
		table.insert(rows, { text = lv, kind = "level" })
	end
	for _, ex in WM.exitsOf(rid, node.id) do
		table.insert(rows, { text = "→ " .. D.regions[ex.to].name, kind = "exit", exit = ex })
	end
	return rows
end

-- ---------- 가는 길 ----------
-- 장면에서 장면까지 문을 가장 적게 지나는 길(장면의 이름표들 — 처음과 끝을 넣어). 같은 수면 문이 놓인 차례가 앞선 쪽. 닿지 않으면 nil
function WM.path(from: any, to: any): { string }?
	if typeof(from) ~= "string" or typeof(to) ~= "string" or not SCENES.scenes[from] or not SCENES.scenes[to] then
		return nil
	end
	from, to = SCENES.base(from), SCENES.base(to) -- 따로 된 방(rf1#3 · r1c4#5)은 그 장면에서(2026-10-21 — 방 이름을 다른 장면으로 보면 제자리로 가는 길을 문 밖으로 돌아 그렸다)
	local prev = { [from] = from }
	local queue, at = { from }, 1
	while queue[at] and not prev[to] do
		local key = queue[at]
		at += 1
		for _, p in hopsOf(key) do
			if SCENES.scenes[p.to] and not prev[p.to] then
				prev[p.to] = key
				table.insert(queue, p.to)
			end
		end
	end
	if not prev[to] then
		return nil
	end
	local out = { to }
	while out[1] ~= from do
		table.insert(out, 1, prev[out[1]])
	end
	return out
end

-- 그 길이 지나는 마디들: { { region, node } … } — 이어서 같은 마디는 한 번만(실내 · 여러 층은 한 마디다). 닿지 않으면 nil
function WM.route(from: any, to: any)
	local path = WM.path(from, to)
	if not path then
		return nil
	end
	local out = {}
	for _, key in path do
		local r, n = WM.nodeOf(key)
		local last = out[#out]
		if r and n and (not last or last.region ~= r or last.node ~= n) then
			table.insert(out, { region = r, node = n })
		end
	end
	return out
end

-- 가는 길의 글: 지금 있는 마디의 다음부터 끝까지의 이름을 「→」로 잇는다 — 「성문 거리 → 달맞이 광장 → … → 부두 → 반달 나루」.
--  네 곳을 넘으면 앞의 하나 · … · 뒤의 둘만(오른쪽 글 칸의 두 줄에 들어가게 — 길 자체는 그림 위의 금빛 점줄이 보여 준다). 이미 그 마디에 있으면 빈 글
WM.ROUTE_MAX = 4
function WM.routeText(route): string
	if not route then
		return ""
	end
	local names = {}
	for i = 2, #route do
		local n = WM.node(route[i].region, route[i].node)
		table.insert(names, n.label)
	end
	if #names > WM.ROUTE_MAX then
		names = { names[1], "…", names[#names - 1], names[#names] }
	end
	return table.concat(names, " → ")
end

-- 가는 길의 글을 칸에 맞춘다(2026-11-24 — 영문: 장소의 이름이 길어 오른쪽 글 칸의 두 줄을 넘으면 셋째 줄이 잘려 도착지가 안 보였다).
--  fits(글) = 그 글이 칸에 드는가(화면이 제 말 · 제 글씨로 잰다). 단계를 차례로 줄여 처음 드는 것을 돌려준다:
--   0 = 여느 것(routeText) · 1 = 첫 곳 → … → 끝의 둘 · 2 = … → 끝의 둘 · 3 = … → 도착지 · 4 = 도착지만. 한국어는 0에서 든다(시험 28)
WM.ROUTE_STEPS = 4
function WM.routeTextAt(route, step: number): string
	if step <= 0 then
		return WM.routeText(route)
	end
	local names = {}
	for i = 2, #route do
		table.insert(names, WM.node(route[i].region, route[i].node).label)
	end
	local n = #names
	local out
	if step == 1 and n > 3 then
		out = { names[1], "…", names[n - 1], names[n] }
	elseif step <= 2 and n > 2 then
		out = { "…", names[n - 1], names[n] }
	elseif step <= 3 and n > 1 then
		out = { "…", names[n] }
	else
		out = { names[n] }
	end
	return table.concat(out, " → ")
end
-- house = 길의 끝에 붙이는 집의 이름(2026-11-28 — 「… → 은달 항구 → 「갈매의 집」」: 줄일 때도 늘 남는다)
function WM.routeFit(route, fits: (string) -> boolean, house: string?): string
	local tail = if house then (" → 「%s」"):format(house) else ""
	local text = WM.routeText(route) .. tail
	for step = 1, WM.ROUTE_STEPS do
		if fits(text) then
			return text
		end
		text = WM.routeTextAt(route, step) .. tail
	end
	return text
end

-- 지금 가야 할 곳의 한 줄(월드맵의 맨 아래 줄): 「「고갯길」 받으러 가는 길: 달그림자 사냥터 → 세 갈래 길 → …」 · 그 맵에 이미 있으면 「「고갯길」 — 지금 있는 맵에서 받는다」.
--  돌려주는 것: 글, 길(마디들 — 그림이 그 길을 금빛으로 칠한다), 갈 곳(goal). 갈 곳이 없으면 빈 글과 nil
local GOAL_WORD = { ["do"] = "하러", back = "돌려주러", take = "받으러", go = "" } -- go = 지도에서 고른 장소(2026-11-19)
local GOAL_HERE = { ["do"] = "한다", back = "돌려준다", take = "받는다", go = "" }
function WM.goalText(goal, sceneKey: any): (string, any)
	local route = WM.route(sceneKey, goal.scene)
	if not route or #route == 0 then
		return "", nil
	end
	if #route == 1 then
		return ("「%s」 — 지금 있는 맵에서 %s"):format(goal.def.name, GOAL_HERE[goal.kind]), route
	end
	return ("「%s」 %s 가는 길: %s"):format(goal.def.name, GOAL_WORD[goal.kind], WM.routeText(route)), route
end
function WM.goalLine(book, level: number, sceneKey: any): (string, any, any)
	local goal = Quests.goal(book, level)
	if not goal then
		return "", nil, nil
	end
	local text, route = WM.goalText(goal, sceneKey)
	return text, route, goal
end

-- 내 레벨에 맞는 사냥터의 한 줄(월드맵의 셋째 줄). 돌려주는 것: 글, 그 마디(이름을 풀빛으로 칠한다 — 권할 것이 없으면 nil)
--  그 지역의 사냥터가 모두 내 레벨보다 높으면 권하지 않고 「이 지역의 사냥터는 Lv.47부터(갯바위 해변)」라고만 적는다. 사냥터가 없는 지역(은달 항구)이면 빈 글
function WM.recommendLine(rid: string, level: number): (string, string?)
	local id = WM.recommend(rid, level)
	local n = id and WM.node(rid, id)
	if not n then
		return "", nil
	end
	local lo = WM.levels(n)
	if lo and lo > level then
		return ("이 지역의 사냥터는 Lv.%d부터(%s)"):format(lo, n.name), nil
	end
	return ("Lv.%d에 맞는 사냥터: %s(%s)"):format(level, n.name, WM.levelText(n)), id
end

-- 내 레벨에 맞는 사냥터를 오른쪽 글 칸의 한 줄로: 「굽잇길 Lv.14~15」 — 그 지역이 모두 내 레벨보다 높으면 「Lv.47부터(갯바위 해변)」. 돌려주는 것: 글, 그 마디(권할 것이 없으면 nil)
function WM.recommendShort(rid: string, level: number): (string, string?)
	local id = WM.recommend(rid, level)
	local n = id and WM.node(rid, id)
	if not n then
		return "", nil
	end
	local lo = WM.levels(n)
	if lo and lo > level then
		return ("Lv.%d부터(%s)"):format(lo, n.label), nil
	end
	return ("%s %s"):format(n.label, WM.levelText(n)), id
end

-- 그 지역의 몬스터 레벨의 폭(「Lv.1~26」 — 오른쪽 글 칸의 머리줄). 몬스터가 없으면 빈 글
function WM.regionLevels(rid: string): string
	local lo, hi = nil, nil
	for _, n in D.regions[rid].nodes do
		local a, b = WM.levels(n)
		if a then
			lo = if lo then math.min(lo, a) else a
			hi = if hi then math.max(hi, b :: number) else b
		end
	end
	return if lo then ("Lv.%d~%d"):format(lo, hi :: number) else ""
end

-- 장소 하나를 고르면 오른쪽 글 칸에 적는 것: { name(이름), sub(「사냥터 · Lv.14~15」), mobs(「폭탄병 · 바위 산양」), npcs(「주모 달래 · 반달」) }
-- 사람 이름들을 한 줄의 글로 — cap명이 넘으면 앞의 cap명과 「외 n명」(큰 도시 — 은달 항구는 건물 안까지 스물 남짓)
WM.CARD_PEOPLE = 9 -- 오른쪽 글 칸(두 줄 · 190점)에 적는 사람의 수
WM.PEOPLE_MORE = " 외 %d명" -- 다 못 적은 사람의 수(창이 영문에서 이름을 더 줄일 때도 이 틀을 쓴다 — mapWindow.luau fitNames)
WM.PLACES_MORE = " 외 %d곳" -- 다 못 적은 장소의 수(2026-11-27 — 세계 보기의 「마을 · 쉼터」 줄을 창이 칸에 맞춰 줄일 때)
function WM.peopleLine(names: { string }, cap: number): string
	if #names <= cap then
		return table.concat(names, " · ")
	end
	return table.concat(table.move(names, 1, cap, 1, {}), " · ") .. WM.PEOPLE_MORE:format(#names - cap)
end
function WM.card(rid: string, nodeId: string)
	local n = WM.node(rid, nodeId)
	if not n then
		return { name = "", sub = "", link = "", mobs = "", npcs = "" }
	end
	local lv = WM.levelText(n)
	local kind = D.kinds[n.kind] or n.kind
	return {
		name = n.name,
		sub = (if lv ~= "" then ("%s · %s"):format(kind, lv) else kind) .. (if WM.isStation(rid, nodeId) then " · 역마차 정류장" else ""), -- (정류장 — 2026-11-19)
		link = WM.linkText(rid, nodeId),
		mobs = table.concat(WM.mobNames(n), " · "),
		npcs = WM.peopleLine(WM.npcNames(rid, nodeId), WM.CARD_PEOPLE),
	}
end

-- 그 장소에서 다른 지역으로 가는 문이 있으면 한 줄: 「은달 항구로 가는 포탈이 있다」(없으면 빈 글)
function WM.linkText(rid: string, nodeId: string): string
	local names = {}
	for _, ex in WM.exitsOf(rid, nodeId) do
		table.insert(names, D.regions[ex.to].name)
	end
	return if #names > 0 then ("%s로 가는 포탈이 있다"):format(table.concat(names, " · ")) else ""
end

-- 그림 위의 다른 지역(은달 항구)을 골랐을 때 오른쪽 글 칸에 적는 것: { name, sub(「다른 지역」), link(「수비대 야영지의 포탈로 간다」), mobs = "", npcs = "" }
function WM.outCard(rid: string, to: string)
	local from = {}
	for _, ex in WM.exits(rid) do
		if ex.to == to then
			table.insert(from, WM.node(rid, ex.node).label)
		end
	end
	return {
		name = D.regions[to].name,
		sub = "다른 지역",
		link = if #from > 0 then ("%s의 포탈로 간다"):format(table.concat(from, " · ")) else "",
		mobs = "",
		npcs = "",
	}
end

-- 이름표를 놓는다(화면을 모르는 셈 — 그림 위에서 서로, 그리고 표시와 겹치지 않게): 차례대로 아래 → 위 → 오른쪽 → 왼쪽을 대 보고 처음 맞는 자리에.
--  items = { { id, x, y, r(표시의 반지름), w(글의 폭) } … }(앞선 것이 먼저 자리를 잡는다). 돌려주는 것: [id] = { x, y, w, h }(놓을 자리가 없으면 그 이름은 빠진다)
--  lines = 가리지 말아야 할 점줄들({ { x1, y1, x2, y2 } … } — 포탈로 이어진 두 곳 사이): 그 점을 가장 적게 가리는 자리를 고른다(같으면 앞선 자리)
-- 점줄의 점들: 표시에서 표시로 곧게, 다섯 점마다 한 점(지도 창이 이대로 그린다)
function WM.linkDots(ax: number, ay: number, bx: number, by: number)
	local dx, dy = bx - ax, by - ay
	local n = math.max(1, math.floor(math.sqrt(dx * dx + dy * dy) / 5))
	local out = {}
	for k = 1, n - 1 do
		table.insert(out, { math.floor(ax + dx * k / n) - 1, math.floor(ay + dy * k / n) - 1 })
	end
	return out
end

-- 그 지역의 이어진 줄들(지도 창과 이름표 놓기가 함께 쓴다): 장소끼리 + 다른 지역으로 나가는 줄
function WM.lines(rid: string)
	local region = D.regions[rid]
	local A = region and region.art
	local out = {}
	if not (region and A) then
		return out
	end
	for _, link in region.links do
		local a, b = A.at[link[1]], A.at[link[2]]
		if a and b then
			table.insert(out, { a[1], a[2], b[1], b[2], link[1], link[2] })
		end
	end
	for _, ex in WM.exits(rid) do
		local a, b = A.at[ex.node], A.out and A.out[ex.to]
		if a and b then
			table.insert(out, { a[1], a[2], b[1], b[2], ex.node, "out:" .. ex.to })
		end
	end
	return out
end

WM.PLACE = { amb = 4, drop = 100, budget = 20000, depth = 2 } -- 남의 표시에 더 가까운 자리의 값 · 못 놓은 이름의 값 · 되돌아가며 대 보는 횟수의 끝
function WM.placeLabels(items, lines)
	local P, K = WM.PLATE, WM.PLACE
	local dotsAll = {}
	for _, l in lines or {} do
		for _, d in WM.linkDots(l[1], l[2], l[3], l[4]) do
			table.insert(dotsAll, d)
		end
	end
	local function covered(x: number, y: number, w: number, h: number): number
		local n = 0
		for _, d in dotsAll do
			if d[1] + 2 > x and d[1] < x + w and d[2] + 2 > y and d[2] < y + h then
				n += 1
			end
		end
		return n
	end
	-- 네모에서 표시의 가장자리까지
	local function gapTo(x: number, y: number, w: number, h: number, pin): number
		local dx = math.max(x - pin.x, 0, pin.x - (x + w))
		local dy = math.max(y - pin.y, 0, pin.y - (y + h))
		return math.sqrt(dx * dx + dy * dy) - pin.r
	end
	-- ① 이름마다 놓을 수 있는 자리들과 그 값(다른 이름표와는 상관없는 것): 그림 안 · 표시를 가리지 않음 · 가린 점의 수 + 남의 표시에 더 가까우면 amb
	local cands = {}
	for n, it in items do
		local w, h = it.w + P.padX * 2, P.h
		local cx = it.x - math.floor(w / 2)
		-- 대 보는 자리의 차례: 바로 아래 · 바로 위(가운데 → 오른쪽으로 · 왼쪽으로 반씩 민 것) → 오른쪽 · 왼쪽(가운데 → 아래로 · 위로 민 것) → 한 줄 더 떨어진 아래 · 위
		local below, above = it.y + it.r + P.gap, it.y - it.r - P.gap - h
		local half, quarter = math.floor(w / 2) - it.r, math.floor(w / 4)
		local right, left = it.x + it.r + P.gap + 1, it.x - it.r - P.gap - 1 - w
		local mid = it.y - math.floor(h / 2)
		local tries = {
			{ cx, below }, { cx, above },
			{ cx + quarter, below }, { cx - quarter, below }, { cx + quarter, above }, { cx - quarter, above },
			{ cx + half, below }, { cx - half, below }, { cx + half, above }, { cx - half, above },
			{ right, mid }, { left, mid },
			{ right, mid + it.r + 3 }, { left, mid + it.r + 3 }, { right, mid - it.r - 3 }, { left, mid - it.r - 3 },
			{ cx, below + h + 1 }, { cx, above - h - 1 },
			{ cx + half, below + h + 1 }, { cx - half, below + h + 1 }, { cx + half, above - h - 1 }, { cx - half, above - h - 1 },
		}
		local list = {}
		for k, t in tries do
			-- 옆으로 조금 밀어도 된다(그림의 가장자리에 붙은 마을)
			local x, y = math.clamp(t[1], 1, WM.ART_W - 1 - w), t[2]
			local ok = y >= 1 and y + h <= WM.ART_H - 1
			if ok then
				for _, pin in items do
					if x < pin.x + pin.r + 2 and x + w > pin.x - pin.r - 2 and y < pin.y + pin.r + 2 and y + h > pin.y - pin.r - 2 then
						ok = false
						break
					end
				end
			end
			if ok then
				local cost = covered(x, y, w, h)
				local own = gapTo(x, y, w, h, it)
				for _, other in items do
					if other ~= it and gapTo(x, y, w, h, other) <= own then
						cost += K.amb
						break
					end
				end
				table.insert(list, { x = x, y = y, w = w, h = h, cost = cost, k = k })
			end
		end
		table.sort(list, function(a, b)
			if a.cost ~= b.cost then
				return a.cost < b.cost
			end
			return a.k < b.k
		end)
		cands[n] = list
	end
	-- ② 서로 겹치지 않는 짝 가운데 값의 합이 가장 작은 것: 앞선 이름부터 값이 작은 자리를 먼저 대 본다(첫 답 = 예전처럼 차례로 놓은 것 → 그보다 나쁜 답은 없다)
	local chosen, best, bestCost, budget = {}, nil, math.huge, K.budget
	local function clash(c, upto: number): boolean
		for n = 1, upto do
			local o = chosen[n]
			if o and c.x < o.x + o.w + 1 and c.x + c.w > o.x - 1 and c.y < o.y + o.h + 1 and c.y + c.h > o.y - 1 then
				return true
			end
		end
		return false
	end
	-- left = 값이 가장 작은 자리(예전의 답)에서 벗어나도 되는 횟수: 0 → 1 → 2로 늘려 가며 찾는다(앞쪽 이름 하나만 옮기면 풀리는 일이 많다)
	local function walk(n: number, cost: number, left: number)
		if cost >= bestCost or budget <= 0 then
			return
		end
		if n > #items then
			best, bestCost = table.clone(chosen), cost
			return
		end
		budget -= 1
		local first = true
		for _, c in cands[n] do
			if cost + c.cost >= bestCost then
				break
			end
			if not clash(c, n - 1) then
				if not first and left <= 0 then
					break
				end
				chosen[n] = c
				walk(n + 1, cost + c.cost, if first then left else left - 1)
				chosen[n] = nil
				first = false
				if bestCost == 0 then
					return
				end
			end
		end
		if first then
			chosen[n] = false -- 놓을 자리가 없으면 그 이름은 빠진다
			walk(n + 1, cost + K.drop, left)
			chosen[n] = nil
		end
	end
	for left = 0, K.depth do
		walk(1, 0, left)
		if bestCost == 0 or budget <= 0 then
			break
		end
	end
	local out = {}
	for n, it in items do
		local c = best and best[n]
		if c then
			out[it.id] = { x = c.x, y = c.y, w = c.w, h = c.h }
		end
	end
	return out
end

-- 지금 가야 할 곳을 오른쪽 글 칸에 두 토막으로: title(「「고갯길」 받으러」) · text(가는 길의 이름들 — 그 맵에 있으면 「지금 있는 맵에서 받는다」).
--  갈 곳이 없으면 nil. route = 그 길의 마디들(그림이 금빛 점줄을 잇는다) · goal
local CARD_WORD = { ["do"] = "하러", back = "돌려주러", take = "받으러", go = "가는 길" }
local CARD_HERE = { ["do"] = "지금 있는 맵에서 한다", back = "지금 있는 맵에서 돌려준다", take = "지금 있는 맵에서 받는다", go = "" }
-- 갈 곳이 마을의 집 · 가게 안일 때(2026-11-28 — 플레이어 글 「길치를 위한 개선책」: 지도는 마을까지만 보여 줘 「마을에 있는 집인데 다른데까지 막 가는 일」이 많았다).
--  전에는 마을에 서 있으면 「지금 있는 맵에서 받는다」라고 적었다 — 사람은 집 안에 있는데. 이제 「「갈매의 집」 안에서 받는다」 · 길의 끝에 「→ 「갈매의 집」」
local CARD_IN = { ["do"] = "「%s」 안에서 한다", back = "「%s」 안에서 돌려준다", take = "「%s」 안에서 받는다", go = "「%s」 안" }
-- 갈 곳의 집 이름(마을의 문으로 들어가는 집 · 가게 · 사당 — 그 집 안에 이미 있으면 nil)
function WM.houseOf(goalScene: any, sceneKey: any): string?
	if typeof(goalScene) ~= "string" or SCENES.base(sceneKey) == goalScene then
		return nil
	end
	local _, house = Quests.placeParts(goalScene)
	return house
end
function WM.goalCardOf(goal, sceneKey: any)
	local route = WM.route(sceneKey, goal.scene)
	if not route or #route == 0 then
		return nil
	end
	local house = WM.houseOf(goal.scene, sceneKey)
	local text
	if #route == 1 then
		text = if house then CARD_IN[goal.kind]:format(house) else CARD_HERE[goal.kind]
	else
		text = WM.routeText(route) .. (if house then (" → 「%s」"):format(house) else "")
	end
	return {
		title = ("「%s」 %s"):format(goal.def.name, CARD_WORD[goal.kind]),
		text = text,
		route = route,
		goal = goal,
		house = house,
	}
end
--  navi = 길찾기를 켠 줄의 이름표(알리미의 화살표 단추) · daily = 일일 의뢰의 모습: 켠 것이 있으면 그 퀘스트의 지금 진행에 맞는 곳까지의 길을 적는다(머리 위의 화살표와 같은 곳)
WM.DAILY_NAME = "일일 의뢰"
function WM.naviGoal(navi: any, book, level: number, daily: any)
	local target = Navi.target(navi, book, level, daily)
	if not target then
		return nil
	end
	if target.place then -- 지도에서 고른 장소(2026-11-19): 「그 장소의 이름」 가는 길
		local rid, nid = WM.nodeOf(target.scene)
		local n = if rid and nid then WM.node(rid, nid) else nil
		return { def = { name = if n then n.name else target.scene }, scene = target.scene, kind = "go" }
	end
	local def = Quests.def(navi)
	local kind = if target.kind ~= "npc" then "do" elseif def and not (book and book[navi]) then "take" else "back"
	return { def = def or { name = WM.DAILY_NAME }, scene = target.scene, kind = kind }
end
function WM.goalCard(book, level: number, sceneKey: any, navi: any, daily: any)
	local goal = (if navi then WM.naviGoal(navi, book, level, daily) else nil) or Quests.goal(book, level)
	return if goal then WM.goalCardOf(goal, sceneKey) else nil
end

-- 마디 하나를 고르면 아래에 적는 두 줄: 「굽잇길 · 사냥터 · Lv.14~15」 / 「폭탄병 · 고갯길 염소」(주민이 있으면 「주민: 달래 · 반달」)
WM.INFO_PEOPLE = 10 -- 아래 둘째 줄에 적는 주민의 수(넘으면 「외 n명」)
function WM.info(rid: string, nodeId: string): (string, string)
	local n = WM.node(rid, nodeId)
	if not n then
		return "", ""
	end
	local head = { n.name, D.kinds[n.kind] or n.kind }
	local lv = WM.levelText(n)
	if lv ~= "" then
		table.insert(head, lv)
	end
	local parts = {}
	local mobs = WM.mobNames(n)
	if #mobs > 0 then
		table.insert(parts, table.concat(mobs, " · "))
	end
	local people = WM.npcNames(rid, nodeId)
	if #people > WM.INFO_PEOPLE then -- 큰 도시(은달 항구 — 사람 스물 남짓)는 앞의 몇 사람과 「외 n명」(창의 폭 620에 든다)
		local more = #people - WM.INFO_PEOPLE
		people = table.move(people, 1, WM.INFO_PEOPLE, 1, {})
		table.insert(people, ("외 %d명"):format(more))
	end
	if #people > 0 then
		table.insert(parts, "주민: " .. table.concat(people, " · "))
	end
	return table.concat(head, " · "), table.concat(parts, " / ")
end

-- ---------- 세계 보기(대륙 단위 — 2026-11-19) ----------
--  사용자: "월드맵에대한 개선이 필요한데 대륙단위로 가시성이 좋게 보여야하고 현재 내가 어디에있는지, 현재 월드맵은 다른 상용게임 월드맵에 비해 기능적으로 너무 아쉽기때문에 공부하고 개선해야한다"
--  조사(기억 ref-worldmap-ux — 메이플스토리 · 메이플M · 라그나로크 · WoW · 로스트아크): 세계 → 지역의 두 단 · 늘 보이는 「지금 여기」 · 지역마다의 레벨대(내 레벨에 견준 색) · 누르면 그 지역 · 찾기(맵 · 몬스터 · 주민).
--  세계 보기 = 열린 지역을 모두 한 화면에: 지역의 그림을 줄인 칸(그림이 없으면 어두운 칸) · 이름 · 레벨대 · 내가 있는 지역 · 가야 할 지역 · 파티원 · 지역 사이의 길(문 하나로 이어진 지역끼리).
--  칸의 자리: 위 줄 = 나아가는 차례(초승 고개 → 은달 항구 → 수정 숲 → 땅속 화롯골) · 아래 줄 = 그 뒤(오른쪽에서 왼쪽으로: 만월성 → 윤슬 호수 → 백석 도성) · 물마루 바다는 항구의 아래(뱃길). 자리는 제가 정한 것
WM.WORLD = {
	tile = { w = 90, h = 60 }, -- 지역의 그림을 줄인 칸
	plateH = 28, -- 칸 아래의 글(이름 · 레벨대)
	at = { r1 = { 5, 8 }, city = { 100, 8 }, r2 = { 195, 8 }, r3 = { 290, 8 }, sea = { 5, 134 }, r6 = { 100, 134 }, r5 = { 195, 134 }, r4 = { 290, 134 }, r7 = { 5, 260 }, r9 = { 100, 260 }, r8 = { 195, 260 }, r10 = { 290, 260 }, r11 = { 5, 386 } }, -- (r11 — 2026-12-11 S720 11지역을 열며: 넷째 줄 · 칸의 줄이 틀을 넘으면 세계 보기가 세로로 스크롤한다 · r10 — 2026-12-10 S697 10지역을 열며 ·r7 — 2026-12-01 밤 S573 7지역을 열며: 칸이 없으면 「세계」 보기 · 찾기에서 빠진다 · 대륙 그림이 있으면 그 자리는 그림의 spots · r9 · r8 — 2026-12-03 S606 8 · 9지역을 열며)
	words = { title = "세계", here = "지금 여기", goal = "가야 할 곳", fit = "내 레벨에 맞는 지역", high = "아직 이르다 — Lv.%d부터", highShort = "아직 이르다", low = "지나온 지역", none = "마을", pick = "지역을 누르면 그 지역의 지도가 열린다",
		towns = "마을 · 쉼터 %d곳", hunts = "사냥터 %d곳", noArt = "지도 준비 중", hereLine = "지금: %s · %s", search = "찾기", noResult = "찾는 것이 없다", back = "세계" },
}
-- 세계 보기의 한 장(대륙의 그림 — 2026-11-19 · 공방 design/journey.js WORLDART.world): { img, zone = { 폭, 높이 }, spots = { [지역] = { x, y } } } · 그림이 없으면 nil(그때는 지역 지도의 축소 그림을 칸으로)
function WM.worldArt()
	return D.world
end
-- 칸을 넘는 글은 끝을 「…」로 줄인다(2026-11-19 — 영문: 그림 위의 이름표 칸 LABEL_MAX 88점을 넘는 이름이 서른 개쯤이고, 넘는 이름표는 놓을 자리를 못 찾아 지도에서 빠졌다).
--  text = 이미 화면의 말로 바꾼 글(Lang.t) · measure = 글의 폭을 재는 함수. 한국어의 이름은 모두 칸에 든다(시험 28) — 달라지는 것이 없다
WM.LABEL_MAX = 88
function WM.fitLabel(text: string, max: number, measure: (string) -> number): string
	if measure(text) <= max then
		return text
	end
	local cut = text
	while #cut > 1 and measure(cut .. "…") > max do
		local at = utf8.offset(cut, -1)
		cut = string.sub(cut, 1, (at or #cut) - 1)
	end
	cut = string.gsub(cut, "[ \t]+$", "")
	return cut .. "…"
end
-- 대륙의 그림 위의 이름표들의 가로 자리(2026-11-19): 풍경의 아래 가운데에 두되 그림 밖으로 나가지 않게, 같은 높이의 이름표끼리 겹치면 옆으로 민다
--  (영문 이름은 길다 — 「Emberhollow Depths」와 「Full Moon Castle」의 이름표가 나란히 서면 겹쳤다). list = { { id, cx(풍경의 가운데), top(이름표의 윗줄), w, h } … } → { [id] = 이름표의 왼쪽 끝 }
WM.PLATE_GAP = 2 -- 이름표 사이 · 그림의 끝과의 틈(점)
function WM.worldPlates(list, artW: number)
	local gap = WM.PLATE_GAP
	local out = {}
	for _, p in list do
		out[p.id] = math.clamp(math.floor(p.cx - p.w / 2), gap, math.max(gap, artW - gap - p.w))
	end
	for _ = 1, 4 do
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i], list[j]
				if math.abs(a.top - b.top) < math.max(a.h, b.h) then -- 같은 높이의 띠에 있다
					local left, right = a, b
					if out[b.id] < out[a.id] then
						left, right = b, a
					end
					local lx, rx = out[left.id], out[right.id]
					local over = lx + left.w + gap - rx
					if over > 0 then
						local nl = math.max(gap, lx - math.ceil(over / 2))
						local nr = math.min(math.max(gap, artW - gap - right.w), rx + (over - (lx - nl)))
						local still = nl + left.w + gap - nr -- 오른쪽이 그림 끝에 걸려 다 못 갔으면 왼쪽을 더 민다
						if still > 0 then
							nl = math.max(gap, nl - still)
						end
						out[left.id], out[right.id] = nl, nr
					end
				end
			end
		end
	end
	return out
end
-- 세계 보기에 나오는 지역들(탭의 차례 — 닫힌 지역은 뺀다)
function WM.worldRegions(): { string }
	local out = {}
	for _, rid in D.order do
		local r = D.regions[rid]
		if r and not r.closed and WM.WORLD.at[rid] then
			table.insert(out, rid)
		end
	end
	return out
end
-- 그 지역의 몬스터 레벨의 폭(수 — 몬스터가 없으면 nil)
function WM.regionRange(rid: string): (number?, number?)
	local lo, hi = nil, nil
	for _, n in D.regions[rid].nodes do
		local a, b = WM.levels(n)
		if a then
			lo = if lo then math.min(lo, a) else a
			hi = if hi then math.max(hi, b :: number) else b
		end
	end
	return lo, hi
end
-- 내 레벨에 견준 그 지역: "fit"(맞다) · "high"(아직 이르다 — 가장 낮은 몬스터가 내 레벨보다 높다) · "low"(지나왔다 — 가장 높은 몬스터가 내 레벨보다 LOW_GAP 넘게 낮다) · "none"(몬스터가 없다 — 도시)
WM.LOW_GAP = 5
function WM.regionFit(rid: string, level: number): string
	local lo, hi = WM.regionRange(rid)
	if not lo then
		return "none"
	elseif level < lo then
		return "high"
	elseif level > (hi :: number) + WM.LOW_GAP then
		return "low"
	end
	return "fit"
end
-- 문 하나로 이어진 지역의 짝들(세계 보기의 길): { { a, b } … } — 한 짝은 한 번만 · 탭의 차례
function WM.worldLinks()
	local out, seen = {}, {}
	local open = {}
	for _, rid in WM.worldRegions() do
		open[rid] = true
	end
	for _, rid in WM.worldRegions() do
		for _, ex in WM.exits(rid) do
			local key = if rid < ex.to then rid .. ">" .. ex.to else ex.to .. ">" .. rid
			if open[ex.to] and not seen[key] then
				seen[key] = true
				table.insert(out, { rid, ex.to })
			end
		end
	end
	return out
end
-- 대륙 그림 위의 길(2026-12-17 S795 — 대륙 그림을 실제 지도로 다시 그리며 · 사용자 "메이플 월드맵처럼 실제 대륙처럼 보여야해 진짜 지도처럼 그래야 뭘타고 간다는게 체감이되잖아"):
--  자료 = D.world.routes(공방 design/journey.js WORLDVIEW.routes — 문 · 탈것 하나로 이어진 지역의 짝 · kind = 탈것 · via = 꺾는 점)
--  → { { a, b, kind, pts = { 자리 a, 꺾는 점…, 자리 b } } … } · 두 끝이 다 「세계」 보기에 나오는 지역인 것만 · 자료가 없으면 빈 표(그때는 그 전처럼 그림만)
--  탈것마다의 점줄(제가 정한 것): 걸어서 = 흰 점 5점마다 · 배 = 하늘빛 7점마다 · 수문의 배(강) = 하늘빛 5점마다 · 비행선 = 민트 6점마다 · 별고래 = 금빛 6점마다 · 모래배 = 모래빛 6점마다
WM.ROUTE_STYLE = {
	walk = { color = "text", step = 5 },
	ship = { color = "tier3", step = 7 },
	boat = { color = "tier3", step = 5 },
	air = { color = "accent", step = 6 },
	whale = { color = "gold", step = 6 },
	sand = { color = "tier4", step = 6 },
}
function WM.worldRoutes()
	local W = D.world
	local out = {}
	if not (W and W.routes) then
		return out
	end
	local open = {}
	for _, rid in WM.worldRegions() do
		open[rid] = true
	end
	for _, r in W.routes do
		local a, b = W.spots[r.a], W.spots[r.b]
		if open[r.a] and open[r.b] and a and b then
			local pts = { a }
			for _, v in r.via or {} do
				table.insert(pts, v)
			end
			table.insert(pts, b)
			table.insert(out, { a = r.a, b = r.b, kind = r.kind, pts = pts })
		end
	end
	return out
end
-- 꺾인 줄 위의 점들(2x2 점의 왼쪽 위 자리): step 점마다 하나 — 꺾는 곳에서 끊기지 않게 이어서 센다.
--  skip = 비워 둘 네모들 { { x, y, w, h } … }(지역의 누르는 칸 · 이름표 — 풍경과 글을 가리지 않게 · 둘레 2점도 비운다)
WM.ROUTE_CLEAR = 2
function WM.routeDots(pts, step: number, skip)
	local out = {}
	local carry = step / 2
	local m = WM.ROUTE_CLEAR
	for i = 1, #pts - 1 do
		local ax, ay, bx, by = pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2]
		local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
		if len >= 1 then
			local d = carry
			while d <= len do
				local x, y = ax + (bx - ax) * d / len, ay + (by - ay) * d / len
				local hidden = false
				for _, r in skip or {} do
					if x >= r[1] - m and x < r[1] + r[3] + m and y >= r[2] - m and y < r[2] + r[4] + m then
						hidden = true
						break
					end
				end
				if not hidden then
					table.insert(out, { math.floor(x) - 1, math.floor(y) - 1 })
				end
				d += step
			end
			carry = d - len
		end
	end
	return out
end
-- 세계 보기의 칸들: { { id, name, x, y, levels(「Lv.1~26」 · 없으면 「마을」), fit, here(내가 있는 지역), goal(가야 할 곳이 있는 지역), party(그 지역의 파티원 수), img(그림의 이름 — 없으면 nil) } … }
--  goalRegion = 가야 할 곳의 지역(없으면 nil) · partyScenes = 파티원들의 장면({ 장면 … })
function WM.worldTiles(level: number, sceneKey: any, goalRegion: any, partyScenes: any)
	local mine = WM.nodeOf(sceneKey)
	local count = {}
	for _, key in partyScenes or {} do
		local r = WM.nodeOf(key)
		if r then
			count[r] = (count[r] or 0) + 1
		end
	end
	local out = {}
	for _, rid in WM.worldRegions() do
		local r, at = D.regions[rid], WM.WORLD.at[rid]
		local lv = WM.regionLevels(rid)
		table.insert(out, { id = rid, name = r.name, x = at[1], y = at[2], levels = if lv ~= "" then lv else WM.WORLD.words.none, fit = WM.regionFit(rid, level),
			here = rid == mine, goal = rid == goalRegion, party = count[rid] or 0, img = if r.art then r.art.img else nil })
	end
	return out
end
-- 세계 보기에서 지역 하나를 골랐을 때 오른쪽 글 칸에 적는 것(지역 보기의 card와 같은 꼴): { name, sub(레벨대 · 내 레벨에 견준 말), link(가는 길 — 내가 있는 곳에서), mobs(사냥터 · 마을의 수), npcs(마을 · 쉼터의 이름) }
function WM.worldCard(rid: string, level: number, sceneKey: any)
	local r = D.regions[rid]
	local Wd = WM.WORLD.words
	local fit = WM.regionFit(rid, level)
	local lo = WM.regionRange(rid)
	local lv = WM.regionLevels(rid)
	local word = if fit == "fit" then Wd.fit elseif fit == "high" then Wd.high:format(lo or 0) elseif fit == "low" then Wd.low else Wd.none
	local towns, hunts, rests = {}, 0, 0
	local first = nil -- 그 지역의 첫 마을(없으면 첫 마디) — 가는 길의 끝
	for _, n in r.nodes do
		if n.kind == "town" or n.kind == "village" or n.kind == "rest" then
			rests += 1
			if #towns < 4 then
				table.insert(towns, n.label)
			end
			if not first and (n.kind == "town" or n.kind == "village") then
				first = n
			end
		elseif WM.levels(n) then
			hunts += 1
		end
	end
	first = first or r.nodes[1]
	local mine = WM.nodeOf(sceneKey)
	local link = ""
	local linkRoute = nil -- 가는 길의 마디들(2026-11-24 — 영문: 창이 이 길을 한 줄에 맞춰 줄인다 · WM.routeFit. 없으면 nil)
	if mine == rid then
		link = Wd.here
	elseif first then
		local route = WM.route(sceneKey, first.scenes[1])
		link = if route and #route > 1 then WM.routeText(route) else ""
		linkRoute = if route and #route > 1 then route else nil
	end
	local counts = {}
	if hunts > 0 then
		table.insert(counts, Wd.hunts:format(hunts))
	end
	if rests > 0 then
		table.insert(counts, Wd.towns:format(rests))
	end
	-- subShort = 칸에 다 들지 않을 때의 짧은 줄(2026-12-11 S720 — 11지역을 열자 영문 「Lv.190~200 · Too early — from Lv.190」이 칸 190점을 1점 넘었다: 레벨대가 이미 시작 레벨을 보여 주므로 뒤의 「— Lv.190부터」를 뺀다)
	local short = if fit == "high" and lv ~= "" then ("%s · %s"):format(lv, Wd.highShort) else nil
	return { name = r.name, sub = if lv ~= "" then ("%s · %s"):format(lv, word) else word, subShort = short, link = link, linkRoute = linkRoute, mobs = table.concat(counts, " · "), npcs = table.concat(towns, " · ") }
end

-- ---------- 찾기(2026-11-19 — 메이플 월드맵의 찾기: 맵 · 몬스터 · 주민의 이름으로) ----------
--  q = 적은 글(앞뒤의 빈칸은 뺀다 · 영문은 대소문자를 가리지 않는다). 돌려주는 것: { { region, node, text(「굽잇길 — 폭탄병 Lv.14」), kind("map" · "mob" · "npc") } … } — 맵 → 몬스터 → 주민의 차례 · cap개까지
WM.SEARCH_CAP = 7
function WM.search(q: any, cap: number?)
	local out = {}
	if typeof(q) ~= "string" then
		return out
	end
	q = string.lower((string.gsub(q, "^%s*(.-)%s*$", "%1")))
	if q == "" then
		return out
	end
	local max = cap or WM.SEARCH_CAP
	local function has(text: string): boolean -- 적힌 이름 · 화면의 말로 바꾼 이름(영문) 어느 쪽에든 들어 있으면(2026-11-19 검토 ⑤ — 그 전에는 한국어 이름만 보아 영문 화면에서는 아무것도 찾지 못했다)
		if string.find(string.lower(text), q, 1, true) ~= nil then
			return true
		end
		local shown = Lang.t(text)
		return shown ~= text and string.find(string.lower(shown), q, 1, true) ~= nil
	end
	local maps, mobs, npcs = {}, {}, {}
	for _, rid in WM.worldRegions() do
		local r = D.regions[rid]
		for _, n in r.nodes do
			if has(n.name) or has(n.label) then
				local lv = WM.levelText(n)
				table.insert(maps, { region = rid, node = n.id, kind = "map", text = if lv ~= "" then ("%s · %s %s"):format(n.label, r.name, lv) else ("%s · %s"):format(n.label, r.name) })
			end
			for _, name in WM.mobNames(n) do
				if has(name) then
					table.insert(mobs, { region = rid, node = n.id, kind = "mob", text = ("%s — %s %s"):format(name, n.label, WM.levelText(n)) })
				end
			end
			for _, name in WM.npcNames(rid, n.id) do
				if has(name) then
					local house = WM.npcHouse(rid, n.id, name) -- (집 안의 주민이면 그 집까지 — 2026-11-28)
					table.insert(npcs, { region = rid, node = n.id, kind = "npc", text = if house then ("%s — %s 「%s」"):format(name, n.label, house) else ("%s — %s"):format(name, n.label) })
				end
			end
		end
	end
	for _, list in { maps, mobs, npcs } do
		for _, e in list do
			if #out < max then
				table.insert(out, e)
			end
		end
	end
	return out
end

-- 지도에서 고른 장소의 길찾기 이름표("map:<장면>" — shared/lune/ui/navi.luau Navi.target) · 그 마디의 첫 장면. 마디가 없으면 nil
function WM.naviKey(rid: string, nodeId: string): string?
	local n = WM.node(rid, nodeId)
	return if n and n.scenes and n.scenes[1] then "map:" .. n.scenes[1] else nil
end

-- 그 마디가 역마차의 정류장인가(지역 보기의 표시 곁에 작은 금빛 점 — 2026-11-19)
function WM.isStation(rid: string, nodeId: string): boolean
	local n = WM.node(rid, nodeId)
	if not n or not D.coach then
		return false
	end
	for _, key in n.scenes do
		if table.find(D.coach.stations, key) then
			return true
		end
	end
	return table.find(D.coach.stations, nodeId) ~= nil
end

return WM
