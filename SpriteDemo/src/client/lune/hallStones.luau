-- 명예의 전당의 비석에 새긴 순위(2026-10-15).
--  사용자: "명예의 전당이 상호작용해서 나오는 방식인데 그게 아니고 그냥 비석그림위에 비석에 새겨진것처럼 보여야합니다."
--  → 비석 앞에서 ↑로 창을 여는 것을 없애고(공방 items.js의 NPCDO에서 뺐다), 비석 면(scenes.generated의 npcs[].face — 방 그림에서 잰 도트)에
--    순위 · 이름 · 값을 돌에 판 글처럼 그린다: 어두운 글 + 한 점 아래의 밝은 테두리(새긴 홈에 빛이 걸린 모양). 들어설 때 서버에서 받고(Net "Rank") 30초마다 다시 받는다.
--  줄 수 = 비석 면의 높이에 들어가는 만큼(가장 많이 Rank.TOP). 이름은 폭을 넘으면 …로 줄인다.
--  2026-10-21: 명예의 전당의 비석을 넓혔고(면 81~82 x 60점 — 사용자 "닉네임 한글자부터 ... 처리 되버립니다"), 대영주의 성의 왼쪽 벽에 같은 순위 판 셋을 걸었다(scene의 npcs[].board · pad).
--  2026-10-29 사용자 제보 "랭킹판 글씨가 캐릭터앞에있는판정이네요": 전에는 글을 화면 틀의 글씨 층(이름표의 층 — 맵 전체보다 위)에 적어 캐릭터가 판 앞에 서도 글이 캐릭터를 덮었다.
--   → 맵의 층 안에 적는다: 방 그림(장면의 Layer — z 1~) 위 · 맵 틀(World — z 10: 주민 · 캐릭터 · 이펙트)보다 아래. 글은 그대로 화면 틀의 고운 격자로 그린다(층에 1/ratio 배율).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Net = require(lune.net.net)
local Rank = require(lune.sim.rank)
local Stage = require(script.Parent.stage)
local Overlay = require(script.Parent.overlay)
local Ui = require(script.Parent.ui.ui)

local M = Ui.M
local INK = Color3.fromRGB(46, 54, 66) -- 판 홈의 그늘(비석 면 #697b90보다 어둡게)
local LIGHT = Color3.fromRGB(150, 166, 184) -- 홈 아래쪽 가장자리에 걸린 빛
local PAD = 3 -- 비석 면 안쪽 여백(화면 틀의 점)
local REFRESH = 30 -- 다시 받는 사이(초)

local HallStones = {}
-- 판에 새기는 값의 글(2026-11-24 밤 — 플레이 시간 · 길드의 판이 생겼다): 플레이 시간 = 「123시간」(면이 좁아 분은 뺀다 — sim/rank.luau의 playShort) ·
--  길드 = 길드 점수를 짧게(화면의 언어로 — 12.3만 / 123K: 서버의 글은 늘 한국어라 화면이 수로 다시 적는다) · 그 밖 = 서버가 보낸 글
function HallStones.valueText(board: string, it): string
	if board == "play" and typeof(it.score) == "number" then
		return Rank.playShort(it.score)
	elseif board == "guild" and typeof(it.score) == "number" then
		return require(lune.ui.format).short(it.score)
	end
	return it.value
end
HallStones.Z = 9 -- 장면 틀 안의 차례: 방 그림(Layer1~ — z 1~) 위 · 맵 틀(World — z 10)보다 아래
HallStones.fetch = function()
	return Net.Invoke("Rank")
end

local layer: Frame? = nil
local fine: UIScale? = nil -- 맵의 도트 배율 안에서 화면 틀의 점으로 그리게 줄이는 배율(1/ratio)
local stones = {} -- { board, face, rows = { { no, name, value } } }
local boards = nil
local nextFetch = 0
local placedKey = ""
local gen = 0

local function engraved(parent: Instance, align: string?, width: number)
	local t = Ui.text(parent, "", 0, 0, width, { color = INK, align = align or "left" })
	if t.label.SetShadow then
		t.label:SetShadow(LIGHT)
	end
	return t
end

-- 그 장면에 들어섰다: 비석 면이 있는 비석마다 글을 만든다(없으면 아무것도 하지 않는다)
--  parent = 그 장면의 틀(sceneView의 root — 카메라를 따라 밀리지 않는다: 실내의 방 그림처럼 화면에 붙어 있다)
function HallStones.enter(scene, parent: Instance)
	HallStones.leave()
	local list = {}
	for _, n in scene.npcs or {} do
		if n.stone and typeof(n.face) == "table" then
			table.insert(list, n)
		end
	end
	if #list == 0 then
		return
	end
	gen += 1
	layer = Stage.group(parent, "HallStones", HallStones.Z)
	local scale = Instance.new("UIScale")
	scale.Parent = layer
	fine = scale
	for _, n in list do
		-- board = 새길 순위판(대영주의 성의 판처럼 이름표가 hall_가 아니면 board로 — 2026-10-21) · pad = 면 안쪽 여백(얇은 판은 1)
		local st = { board = n.board or string.match(n.id, "^hall_(%a+)$") or "level", face = n.face, pad = n.pad or PAD, rows = {} }
		for i = 1, Rank.TOP do
			st.rows[i] = { no = engraved(layer, "right", 14), name = engraved(layer, "left", 120), value = engraved(layer, "right", 60) }
		end
		table.insert(stones, st)
	end
	boards, nextFetch, placedKey = nil, 0, ""
end

-- 곧 다시 받는다(만렙 최초 달성 — 레벨 판의 1위가 바뀌었다, 2026-10-24)
function HallStones.soon()
	nextFetch = 0
end

function HallStones.leave()
	gen += 1
	if layer then
		layer:Destroy()
		layer = nil
	end
	fine = nil
	stones = {}
	boards = nil
end

-- 매 화면: 때가 되면 순위를 받고, 화면 틀이 바뀌었으면 다시 놓는다
function HallStones.update()
	if not layer then
		return
	end
	local now = os.clock()
	if now >= nextFetch then
		nextFetch = now + REFRESH
		local my = gen
		task.spawn(function()
			local ok, got = pcall(HallStones.fetch)
			if ok and got and my == gen then
				boards = got
				placedKey = "" -- 글을 다시 적는다
			end
		end)
	end
	local key = ("%d:%d:%d:%d:%s"):format(Stage.uiW, Stage.uiH, Overlay.camX, Overlay.camY, tostring(boards ~= nil))
	if key == placedKey then
		return
	end
	placedKey = key
	if fine then
		fine.Scale = 1 / Stage.ratio -- 맵의 층(도트 배율) 안에서 글은 화면 틀의 점으로
	end
	layer.Size = UDim2.fromOffset(Stage.uiW, Stage.uiH)
	for _, st in stones do
		-- face = 방 그림의 자리(실내의 방 그림은 화면에 붙은 층이다 — 카메라를 따라가지 않는다): 화면의 점 = 그림의 점. 세계의 자리로 바꾸려면 카메라를 더한다
		local cx, cy = Overlay.camX, Overlay.camY
		local pad = st.pad
		local x0, y0 = Overlay.vx(st.face[1] + cx) + pad, Overlay.vy(st.face[2] + cy) + pad + 1 -- (맵의 층 안 — 잘린 만큼을 빼지 않는 vx · vy: 2026-12-18 S798h)
		local x1, y1 = Overlay.vx(st.face[3] + 1 + cx) - pad, Overlay.vy(st.face[4] + 1 + cy) - pad
		local w = x1 - x0
		-- 줄 사이: 보통 M.smallLine(14점 — 글 10점 + 4). 한 점 좁히면(13) 열 줄이 다 들어가는 면이면 좁힌다(2026-11-24 밤 — 비석이 다섯이 되며 면이 55점으로 낮아졌다: 1080p에서 14점이면 아홉 줄)
		--  (열 줄이 안 되는 면은 한 점 좁혀 한 줄이라도 더 들어가면 좁힌다 — 스마트폰: 명예의 전당 7 → 8줄 · 성 8 → 9줄)
		local line = M.smallLine
		if math.floor((y1 - y0) / line) < Rank.TOP and math.floor((y1 - y0) / (line - 1)) > math.floor((y1 - y0) / line) then
			line -= 1
		end
		local fit = math.clamp(math.floor((y1 - y0) / line), 0, Rank.TOP) -- 면에 들어가는 줄
		local list = boards and boards[st.board] or {}
		local valueW = 0
		for i = 1, fit do
			local it = list[i]
			if it then
				valueW = math.max(valueW, Ui.measure(HallStones.valueText(st.board, it)))
			end
		end
		for i, row in st.rows do
			local it = list[i]
			local on = i <= fit and it ~= nil
			row.no:show(on)
			row.name:show(on)
			row.value:show(on)
			if on then
				local y = y0 + (i - 1) * line
				row.no:set(tostring(i))
				row.no:move(x0 - 2, y)
				row.value:set(HallStones.valueText(st.board, it))
				row.value.width = valueW
				row.value:move(x1 - valueW, y)
				-- 이름 자리(2026-11-24 밤 — 비석이 다섯이 되어 면이 좁아졌다: 순위와 이름 사이 15 → 14 · 이름과 값 사이 4 → 3 — 스마트폰의 명예의 전당에서 한글 여섯 자가 든다)
				local nameX = x0 + 14
				local nameW = math.max(10, w - 14 - valueW - 3)
				row.name.label:SetMaxWidth(nameW, 1)
				row.name.width = nameW
				row.name:set(it.name)
				row.name:move(nameX, y)
			end
		end
	end
end

return HallStones
