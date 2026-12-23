-- 길드 하우스 안의 길드 이름(2026-11-24 — 사용자: "길드 하우스에 어떤 꾸미기 요소라던지 상호작용이라던지 뭐 아무런 재미요소가없는 그냥 빈송간이네").
--  장면 ct_guild(공방 tools/build_lune_guild.mjs)에 처음부터 있는 것 = 방 그림 · 깃발 둘 · 가구(장면의 놓인 것 back — sceneView가 그린다).
--  여기서 그리는 것 = 길드마다 다른 것 하나: 깃발 사이의 벽에 그 길드의 이름(금색 · 맵의 도트로 — 벽에 새긴 글처럼 크게). 자리 = 공방 js/lune/design/ui.js GUILD.hall.name.
--  (같은 날 먼저 넣었던 「가구 사기」 · 수련 인형은 걷었다 — 사용자: "가구 구매 이런거 없애고 , 허수아비 인형도 있으면 안되는거야")
--  층 = 맵 틀 안: 놓인 것(Back 10) 위 · 땅(20) · 포탈 · 주민 · 캐릭터 뒤 — 글이 사람을 가리지 않는다.
--  boot가 부른다: 장면에 들어설 때 enter(view, scene, 길드 화면) · 서버의 대답이 올 때마다 set(길드 화면) · 장면을 떠날 때 leave().
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local UI = require(lune.data["ui.generated"])
local ASSETS = require(lune.data["assets.generated"])
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)

local GuildHouse = {}
GuildHouse.Z = 12

local HALL = UI.guild.hall
local layer: Frame? = nil
local shown = "" -- 지금 그려 둔 이름(같으면 다시 그리지 않는다)
local chairs: any = nil -- 이 장면의 의자 화면(chairView — boot가 attachChairs로 단다 · 2026-12-21 S831)
local last: any = nil -- 마지막으로 받은 길드 화면
local walls: any = nil -- 이 장면의 배경 층의 그림들 { labels, base }(벽지를 갈아 끼운다 — 2026-12-23 S848)

-- 길드 화면에서 하우스에 놓은 의자들(없으면 빈 표) — sim/guild.luau Guild.view의 chairs
function GuildHouse.chairsOf(got): { any }
	local g = if typeof(got) == "table" and typeof(got.guild) == "table" then got.guild else nil
	return if g and typeof(g.chairs) == "table" then g.chairs else {}
end
-- 하우스에 놓은 의자(S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘"): 장면의 의자 화면이 지어지면 boot가 단다 → 길드 화면이 올 때마다 그 목록을 넘긴다(chairView:setPlaced)
function GuildHouse.attachChairs(view: any)
	chairs = if layer then view else nil
	if chairs then
		chairs:setPlaced(GuildHouse.chairsOf(last))
	end
end

-- 길드 화면({ guild = { name, … } })에서 벽에 적을 이름(없으면 "")
function GuildHouse.nameOf(got): string
	local g = if typeof(got) == "table" and typeof(got.guild) == "table" then got.guild else nil
	return if g and typeof(g.name) == "string" then g.name else ""
end

-- 벽지: 배경 층(맵과 같이 움직이는 벽 그림)의 그림을 통째로 갈아 끼운다 — 문 · 계단 · 바닥의 자리는 모두 같다. 첫 벽지(돌벽)와 모르는 것은 원래 그림
function GuildHouse.wallImage(id: any): string?
	return if typeof(id) == "string" then ASSETS["wall_ct_" .. id .. ".png"] else nil
end
local function paper(got)
	if not walls then
		return
	end
	local g = if typeof(got) == "table" and typeof(got.guild) == "table" then got.guild else nil
	local img = g and GuildHouse.wallImage(g.wall) or walls.base
	for _, l in walls.labels do
		if l.Image ~= img then
			l.Image = img
		end
	end
end

local function draw(name: string)
	if not layer then
		return
	end
	for _, c in layer:GetChildren() do
		c:Destroy()
	end
	if name ~= "" then
		local n = HALL.name
		Ui.text(layer, name, math.floor(n.x - n.w / 2), n.y, n.w, { align = "center", color = Ui.COLOR.gold, outline = true, raw = true })
	end
end

-- 길드 화면이 왔다(처음 받았다 · 바뀌었다): 하우스 안이면 이름을 맞춘다
function GuildHouse.set(got)
	last = got
	if not layer then
		return
	end
	if chairs then
		chairs:setPlaced(GuildHouse.chairsOf(got))
	end
	paper(got)
	local name = GuildHouse.nameOf(got)
	if name ~= shown then
		shown = name
		draw(name)
	end
end

-- 길드 하우스에 들어섰다. view = sceneView(맵 틀 view.world)
function GuildHouse.enter(view, scene, got)
	GuildHouse.leave()
	if not scene.guild or not view or not view.world then
		return
	end
	layer = Stage.group(view.world, "GuildHouse", GuildHouse.Z)
	shown = "?"
	local L = view.layers and view.layers[1]
	walls = if L and L.labels and L.labels[1] then { labels = L.labels, base = L.labels[1].Image } else nil
	GuildHouse.set(got)
end

function GuildHouse.leave()
	if layer then
		layer:Destroy()
	end
	layer, shown = nil, ""
	walls = nil
	chairs = nil -- (그 장면의 의자 화면은 장면과 함께 지워진다 — S831)
end

return GuildHouse
