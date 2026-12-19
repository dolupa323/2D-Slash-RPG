-- 마을의 랭킹 석상(2026-11-03 사용자 "마을에 랭킹 1,2,3 등 석상 만들자 말걸면 멋진말 나오고").
--  장면의 주민 가운데 statue(순위)가 적힌 것(그림 없는 주민 — 이름표와 말만: 공방 design/town.js의 TOWNMAP.statues · 초승달 마을 명예의 전당 앞)의 자리에
--  받침대 ped200_<순위>(2026-12-19 S804o 사용자 "발판도 다시 만들어보자" → Codex 3판 가운데 「C인데 숫자도 색이빠져야해」: 짙은 슬레이트 돌 · 앞판에 초승달 · 로마 숫자 I ~ V · 별 —
--   숫자도 돌빛 · 28 x 16점 · 1배 · Lv.150(1 ~ 3위)도 같은 그림 · 공방 tools/build_lune_statue.py. S804j ~ S804n에는 받침대가 없었다 · 그 전 plinth1 ~ 3은 그림판에만 남음)를 놓고 그 윗면에
--  Lv.150에 오른 차례로 박제된 그 사람(Net "Rank"의 statues — 서버 world.luau World.statueRows: 1위 처음 만렙 · 2 · 3위 만렙 열 사람의 기록. 레벨 판이 아니다 —
--   2026-11-12 사용자 "석상은 150레벨때 찍은 순서대로 랭킹 1,2,3등이 박제되는거야 … 석상사람이 바뀌면 안되지")의 직업 캐릭터를 돌로 세운다: 캐릭터 그림판 stone_<직업>
--   (2026-12-19 S804h 사용자 "석상들 진짜 석상같아야해 지금 그냥 색깔만 넣고 너무 비루하잖아" → 「시안 1판 느낌이 정확해 여기서 우리게임캐릭터 디자인이 들어가면되는거야」 →
--   고른 C줄: 이끼 낀 돌로 깎은 그 직업 — Codex 그림을 점으로 옮긴 것 · 공방 tools/build_lune_statue.py. 전에는 서 있는 첫 장을 돌 다섯 색으로 다시 칠한 것뿐이었다).
--   사람은 주인공 · 맵과 같은 점의 그림(2026-12-19 S804h 사용자 "근데 그림채가 약간 우리개임이랑 안맞는데?": 전에 쓴 두 배 촘촘한 점은 1080p에서 2 ~ 3화소로 따로 놀았다)을
--   주인공과 같은 1배로 그린다(S804n 사용자 "너무커 그냥 다 동일크기로하고 캐릭터크기로맞추자" — S804i ~ S804m에는 순위의 크기: FIG150 · FIG200) · 기준점 = 두 발의 가운데.
--  석상은 받침대 윗면에 두 발로 선다(기준점 = 두 발의 가운데 = 받침대 한가운데). 순위가 비면 받침대만 선다(이름표 · 말 걸기는 숨김 — 제가 정한 것).
--  이름표 = 「레벨 n위 그 사람의 이름」. 순위가 비면 아무것도 서지 않는다 — 이름표도 숨기고 ↑로 말도 걸리지 않는다(S804j — 받침대가 없어 빈 땅에 이름표만 뜨므로 · 제가 정한 것:
--   npc.vacant · tagRec.off → sceneView npcNear · tagList). 들어설 때 받고 REFRESH초마다 다시 받는다.
--  층 = 맵 틀 안 포탈 그림 위 · 주민 · 몬스터 · 캐릭터 뒤(맵의 소품처럼 — 사람을 가리지 않는다). 자리 · 돌의 색 · 바라보는 쪽은 제가 정한 것
-- Lv.200 석상(2026-12-19 S804f — 사용자 "석상은 1~5등까지 / 1등부터 크기 제일크게해서 / 현재 150만랩 동상있는지역은 그대로 … 그 이후지역 마을부터 200만렙 동상"):
--  주민 가운데 statue200(순위 1 ~ 5)이 적힌 것(공방 design/town.js TOWNMAP.statues200 · maps.js의 statues200 — 3지역부터의 마을 아홉 곳)에 돌 석상을 세운다(FIG200 — S804n 모두 1배 · 한 점이 정수 화소가 되게 Sprite.sizeOn —
--  S804g ~ S804i에는 받침대 ped200_1 ~ 5를 size(1위 1.4 · 2 · 3위 1.2 · 4 · 5위 1 · 좁은 마을은 작게 — 공방 statues200Step)의 0.8배로 놓았다 · S804j에 뺌).
--  기준점 = 두 발의 가운데(캐릭터 그림판 stone200_<직업> — stone_<직업>과 같은 그림). 2026-12-19 S804g 사용자 "석상 받침에 정확하게 발부분이 위치해서
--   똑바로 서있어야하고 너무 크잖아 크기조절해야지": 전에는 그림 폭의 가운데로 받침대와 같은 크기로 세워 발이 0.5 ~ 4.5점 비켜 서고 사람이 갓돌보다 두 배 넓어 떠 보였다
--  사람 = Net "Rank"의 statues200(서버 World.statue200Rows — Lv.200에 오른 차례의 기록 · 한 번 적힌 자리는 바뀌지 않는다 · 상한이 올라도 Lv.200 그대로).
--  다섯은 띄워 선다(어떤 직업이 서도 이웃과 1점 넘게 — 시험 120) · 그래도 순위가 높을수록 앞(1위가 맨 앞 · 공방 시험 탭과 같은 차례)
--  이름표(2026-12-19 S804g — 사용자 "석상끼리 너무 붙어있어서 닉네임 나열하면 너무 겹치잖아 좀 거리를두고"): 전에는 줄을 자료(tagRow — 1위 0 · 2 · 5위 1 · 3 · 4위 2)로
--   못 박아 다섯이 늘 세 줄로 쌓였다 → 이제는 모두 발밑의 첫 줄에 두고, 이웃의 이름표와 겹칠 때만 그 이름표를 한 줄 아래로 내린다(1위부터 차례로 윗줄을 잡는다 ·
--   이름의 실제 폭과 화면의 배율(PC · 폰이 다르다)로 매 화면 센다 — RankStatues.tagRows). 겹친 이름표가 숨지 않는다(ui/tags.luau는 같은 줄에서 겹친 뒤의 것을 숨긴다)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Net = require(lune.net.net)
local CHARS = require(lune.data["chars.generated"])
local UI = require(lune.data["ui.generated"]) -- statueNamed = 석상에 선 사람마다의 말(2026-11-05)
local Sprite = require(script.Parent.sprite)
local Stage = require(script.Parent.stage)
local Layout = require(lune.ui.layout) -- 이름표 한 줄의 높이(Lv.200 석상의 이름표 줄 — S804g)

local RankStatues = {}
RankStatues.Z = 28 -- 맵 틀 안의 차례: 포탈(22) · 이펙트 뒤 판(25) 위 · 주민(30) · 몬스터(40) · 캐릭터(50) 뒤
local REFRESH = 60 -- 다시 받는 사이(초)
-- 크기(공방 시험 탭 luneTab.js와 같은 수): 한 점이 정수 화소가 되게 Sprite.sizeOn으로 맞춘다 — 1080p(한 점 = 5화소) 사람은 1위 1.4 / 2위 1.2 / 3위 1.2(Lv.150 1) / 4 · 5위 1
-- 돌 석상(사람)의 크기 = 순위(2026-12-19 S804i — 사용자 "등수에따라 받침대 크기는 다른데 석상크기는 똑같네" · 제가 정한 것): 1위 1.4 · 2 · 3위 1.2 · 4 · 5위 1배(1080p 한 점 7 · 6 · 5화소 —
--  가장 작은 순위가 주인공과 같은 점 · 2 · 3위는 탈것과 같은 1.2배). 마을과 상관없다. 전에는 다섯이 다 1배
-- 2026-12-19 S804n 사용자 "너무커 그냥 다 동일크기로하고 캐릭터크기로맞추자": 전에는 1위 1.4 · 2 · 3위 1.2 · 4 · 5위 1배(위 S804i) → 이제는 모두 1배(주인공 서 있는 첫 장과 같은 점 · 같은 크기)
RankStatues.FIG200 = { 1, 1, 1, 1, 1 }
RankStatues.FIG150 = { 1, 1, 1 } -- Lv.150 돌 석상(1 · 2 · 3위 — S804n 모두 1배 · S804i ~ S804m 1.4 · 1.2 · 1)

local layer: Frame? = nil
local list = {} -- { npc, n, base = 받침대, top = 받침대 윗면의 높이(발밑에서), who = 지금 세운 직업, figure = 돌 석상, name, rank, fscale = 사람을 그리는 크기, z = 석상의 층, rows = 받는 줄의 이름 }
local gen = 0
local nextFetch = 0

-- 그 장면에 들어섰다: statue가 적힌 주민마다 받침대를 놓는다(없으면 아무것도 하지 않는다). view = sceneView
function RankStatues.enter(view)
	RankStatues.leave()
	local found, rocks = {}, {}
	for _, npc in view.npcs or {} do
		if npc.def.statue or npc.def.statue200 then
			table.insert(found, npc)
		elseif typeof(npc.def.rock) == "string" then
			table.insert(rocks, npc)
		end
	end
	if #found == 0 and #rocks == 0 then
		return
	end
	gen += 1
	layer = Stage.group(view.world, "Statues", RankStatues.Z)
	-- 석상이 될 뻔한 돌(2026-11-07 사용자: "랭킹석상 옆에 약간 찌그러진 돌 추가하고 말걸면 석상이 될뻔한 돌이다. 이렇게 나오게해줘"):
	--  그림 없는 주민 가운데 rock(그림의 이름 — 공방 town.js TOWNMAP.statueRock · tools/build_lune_statue.py의 statue_rock)이 적힌 것의 자리에 그 돌을 놓는다(말은 주민의 말 그대로 · 순위와 상관없다)
	for _, npc in rocks do
		local n = npc.def
		if CHARS.chars[n.rock] then
			Sprite.new(layer :: Frame, n.rock, 1):set("idle", 1, n.x, n.y, -1) -- (-1 = 그린 그대로)
		end
	end
	for _, npc in found do
		local n = npc.def
		local is200 = typeof(n.statue200) == "number"
		local rank = if is200 then n.statue200 else n.statue
		-- Lv.200의 층: 5위가 맨 뒤 2 → 1위가 맨 앞 10
		local fscale = Sprite.sizeOn((if is200 then RankStatues.FIG200 else RankStatues.FIG150)[rank] or 1) -- 돌 석상(S804n — 모두 주인공과 같은 1배 · 한 점이 정수 화소)
		local zb = if is200 then (5 - math.clamp(rank, 1, 5)) * 2 + 1 else 1
		-- 받침대(S804o — Lv.150 · Lv.200 같은 그림 ped200_<순위> · 1배 · 바로 위의 층에 제 석상)
		local key = "ped200_" .. tostring(rank)
		local c = CHARS.chars[key]
		local base = nil
		if c then
			base = Sprite.new(layer :: Frame, key, zb)
			base:set("idle", 1, n.x, n.y, -1, Sprite.sizeOn(1)) -- (-1 = 그린 그대로 — 캐릭터 그림판은 왼쪽을 보는 그림이라 1이면 뒤집는다)
		end
		local rec = npc.tagRec
		npc.vacant = true -- (그 사람을 받기 전 · 순위가 비면 이름표를 숨기고 ↑로 말도 걸리지 않는다 — stand가 바꾼다)
		if rec then
			rec.off = true
		end
		local dy0 = if rec then rec.dy - (if typeof(n.tagRow) == "number" then n.tagRow * Layout.TAG.h else 0) else 0 -- (첫 줄의 자리 — Lv.200은 줄을 매 화면 센다)
		table.insert(list, { npc = npc, n = n, base = base, top = if c then c.oy * Sprite.sizeOn(1) else 0, rank = rank, fscale = fscale, z = zb + 1, rows = if is200 then "statues200" else "statues", rec = if is200 then rec else nil, dy0 = dy0 })
	end
	nextFetch = 0
end

function RankStatues.leave()
	gen += 1
	if layer then
		layer:Destroy()
		layer = nil
	end
	list = {}
end

-- 곧 다시 받는다(만렙 최초 달성 — 레벨 판의 1위가 바뀌었다)
function RankStatues.soon()
	nextFetch = 0
end

-- 한 석상을 그 사람(row = { name, class } — Lv.150(Lv.200 석상은 Lv.200)에 오른 차례의 기록 · 없으면 nil)으로 세운다
local function stand(s, row)
	local pre = if s.rows == "statues200" then "stone200_" else "stone_" -- (Lv.200 = 발 가운데가 기준점인 돌 그림)
	local who = if row and typeof(row.class) == "string" and CHARS.chars[pre .. row.class] then pre .. row.class else nil
	if s.who ~= who then
		if s.figure then
			s.figure:destroy()
			s.figure = nil
		end
		s.who = who
		if who and layer then
			local n = s.n
			s.figure = Sprite.new(layer, who, s.z or 2)
			s.figure:set("idle", 1, n.x, n.y - (s.top or 0), n.dir or 1, s.fscale) -- 받침대의 윗면에 두 발로 선다(두 발의 가운데가 받침대 한가운데 — S804o)
		end
	end
	s.npc.vacant = who == nil -- (빈 순위: 이름표 · ↑ 말 걸기 없음 — S804j)
	if s.npc.tagRec then
		s.npc.tagRec.off = who == nil
	end
	local name = if row and typeof(row.name) == "string" and row.name ~= "" then row.name else s.n.name
	if s.name ~= name and s.npc.tag then
		s.name = name
		s.npc.tag:SetText(("%s %s"):format(s.n.role, name))
	end
	-- 그 사람만의 말(2026-11-05 — 공방 ui.js STATUE_NAMED · 강타 「무언가를 지키러 떠났다…」): 말을 걸 때마다 그 줄들 가운데 하나(ui/talk.luau의 pickLines). 없으면 순위의 말
	--  (Lv.150 석상만 — 그 줄들은 150 석상에 선 그 사람을 두고 쓴 말이다. Lv.200 석상은 순위의 말: 제가 정한 것)
	local pool = s.rows == "statues" and row and typeof(row.name) == "string" and UI.statueNamed and UI.statueNamed[row.name]
	s.npc.pickLines = if pool and #pool > 0 then function()
		return { pool[math.random(1, #pool)] }
	end else nil
end

-- 이름표의 줄(S804g): items = { { x = 가운데(게임의 점), w = 폭(화면 틀의 점), rank } } · ratio = 게임의 한 점이 화면 틀의 몇 점인가 → 줄(0 = 발밑의 첫 줄)의 표(items와 같은 차례).
--  1위부터 차례로: 이미 놓인 이름표와 같은 줄에서 겹치지 않는(사이 GAP점 넘게) 가장 윗줄에 놓는다
RankStatues.TAG_GAP = 8 -- 같은 줄의 이름표 사이(화면 틀의 점 — ui/tags.luau는 4점보다 가까우면 겹친 것으로 보고 뒤의 것을 숨긴다)
function RankStatues.tagRows(items, ratio: number): { number }
	local order = {}
	for i in items do
		table.insert(order, i)
	end
	table.sort(order, function(a, b)
		return items[a].rank < items[b].rank
	end)
	local out, placed = {}, {}
	for _, i in order do
		local it = items[i]
		local row = 0
		while true do
			local hit = false
			for _, q in placed do
				if q.row == row and math.abs(it.x - q.x) * ratio < (it.w + q.w) / 2 + RankStatues.TAG_GAP then
					hit = true
					break
				end
			end
			if not hit then
				break
			end
			row += 1
		end
		out[i] = row
		table.insert(placed, { x = it.x, w = it.w, row = row })
	end
	return out
end

-- Lv.200 석상의 이름표를 제 줄로(매 화면 — 이름 · 화면의 배율이 바뀌면 줄도 바뀐다 · sceneView:update가 다음 화면에 그 자리에 놓는다)
local tagItems, tagRecs = {}, {}
local function placeTags()
	table.clear(tagItems)
	table.clear(tagRecs)
	for _, s in list do
		local rec = s.rec
		if rec and rec.label and not s.npc.vacant then -- (숨긴 빈 순위의 이름표는 줄을 차지하지 않는다)
			table.insert(tagItems, { x = s.n.x, w = rec.label.Width, rank = s.rank })
			table.insert(tagRecs, s)
		end
	end
	if #tagItems == 0 then
		return
	end
	local ratio = Stage.ratio
	for i, row in RankStatues.tagRows(tagItems, if typeof(ratio) == "number" and ratio > 0 then ratio else 1) do
		local s = tagRecs[i]
		s.rec.dy = s.dy0 + row * Layout.TAG.h
	end
end

-- 매 화면: 이름표의 줄 · 때가 되면 레벨 판을 받는다
function RankStatues.update()
	if not layer then
		return
	end
	placeTags()
	local now = os.clock()
	if now < nextFetch then
		return
	end
	nextFetch = now + REFRESH
	local my = gen
	task.spawn(function()
		local ok, got = pcall(Net.Invoke, "Rank")
		if not ok or typeof(got) ~= "table" or my ~= gen then
			return
		end
		-- (레벨 판 got.level이 아니다 — 2026-11-12) · Lv.200 석상은 got.statues200(2026-12-19 S804f)
		for _, s in list do
			local rows = if typeof(got[s.rows]) == "table" then got[s.rows] else {}
			local row = rows[s.rank]
			stand(s, if typeof(row) == "table" then row else nil)
		end
	end)
end

return RankStatues
