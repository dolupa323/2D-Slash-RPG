-- 미리 받기(2026-12-05 — 사용자 "맵도, 스킬도 모든것들이 이런식으로 최적화하자"): warm.luau의 이름 붙인 무리를 채운다.
--  로블록스는 그림을 처음 화면에 그릴 때에야 받아 온다(0.35 ~ 0.5초 — 그동안 비어 보인다). 그래서 곧 쓸 그림을 1점짜리 조각으로 먼저 그려 둔다:
--   scene = 지금 장면의 그림 모두(카메라 밖의 땅 · 숨은 그림까지 — 막이 기다린 것을 그대로 쥔다: 오래 있어도 내려지지 않게)
--   next  = 문으로 이어진 이웃 장면의 그림 · 그 장면의 몬스터 · 장식의 판(막이 걷힌 뒤 뒤에서 받는다 — 다음 문을 지날 때 막이 짧다)
--   kit   = 내 영웅 직업의 스킬 이펙트 판 모두(처음 쓰는 스킬이 비어 보이지 않게 — 그림판은 직업끼리 모아 두었다: 공방 export_lune_game.mjs의 KIT_FX와 같은 표)
--   ui    = 글씨 · UI 판 · 보스 체력바 · 월드맵 · 상점 배경 · 컷신 · 문 · 사다리(창을 처음 열 때 비어 보이지 않게 — 늘 쥔다)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local data = ReplicatedStorage.shared.lune.data
local ASSETS = require(data["assets.generated"])
local CHARS = require(data["chars.generated"])
local SCENES = require(data["scenes.generated"])
local COMBAT = require(data["combat.generated"])
local Sprite = require(script.Parent.sprite)
local Warm = require(script.Parent.warm)

local Preload = {}
Preload.KIT_FX = {
	axion = { "ax_", "or3_ax_", "pfx_ax_" },
	riven = { "rv_", "or3_rv_", "pfx_rv_" },
	reaper = { "rp_", "or3_rp_", "pfx_rp_", "rs_", "rq_" },
	mooni = { "mn_", "mn2_", "mg_", "ms_", "or3_mn_", "pfx_mn_", "or_mn_" },
	salamander = { "sl_", "or3_sl_", "pfx_sl_" },
}
Preload.UI = { "font_", "ui_kit", "guild_marks", "bossbar", "worldmap_", "shop_bg", "cine_", "portal", "ladder" } -- 그림 파일 이름의 머리
Preload.COMMON_FX = { "pfx_levelmoon" } -- 모든 직업이 보는 이펙트(캐릭터 이름의 머리 — 레벨 업 2026-12-10 S703): 시작할 때 「fx」 무리로 늘 쥔다(처음 레벨이 오를 때 비어 보이지 않게)
Preload.NEXT_PNG = 48 -- 이웃 장면의 그림 파일은 이만큼까지
Preload.NEXT_CHARS = 8 -- 이웃 장면의 몬스터 · 장식 판은 이만큼까지(한 판 1024 x 1024)
Preload.NEXT_LIGHT = 12 -- 이웃 장면의 빛 판은 이만큼까지(2026-12-29 S890 · S896: 막이 빛까지 기다리므로 6 → 12 — 다음 문에서 막이 길어지지 않게)

local function add(list: { string }, seen: { [string]: boolean }, id: string?)
	if id and not seen[id] then
		seen[id] = true
		table.insert(list, id)
	end
end

local function startsWith(s: string, p: string): boolean
	return string.sub(s, 1, #p) == p
end

-- 장면 하나가 쓰는 그림: 장면 자료 안의 「…png」(땅 · 하늘 · 먼 · 가까운 배경 · 소품 · 벽 · 바다 · 배 · 사람들) → 에셋 id · 그 장면의 몬스터 · 장식의 그림판
function Preload.sceneImages(key: string): ({ string }, { string })
	local sc = SCENES.scenes[key]
	local pngs, pseen, chars = {}, {}, {}
	if not sc then
		return pngs, {}
	end
	local function walk(v: any, depth: number)
		if depth > 8 then
			return
		end
		if type(v) == "string" then
			if string.sub(v, -4) == ".png" then
				add(pngs, pseen, ASSETS[v])
			elseif CHARS.chars[v] then
				chars[v] = true
			elseif COMBAT.mobs[v] and COMBAT.mobs[v].sprite then
				chars[COMBAT.mobs[v].sprite] = true
			end
		elseif type(v) == "table" then
			for k, x in v do
				if type(k) == "string" then
					walk(k, depth + 1)
				end
				walk(x, depth + 1)
			end
		end
	end
	walk(sc, 0)
	local pages, cseen = {}, {}
	for who in chars do
		for _, id in Sprite.pagesOf(who) do
			add(pages, cseen, id)
		end
	end
	return pngs, pages
end

-- 문으로 이어진 장면들(자료의 to = "장면")
function Preload.neighbors(key: string): { string }
	local out, seen = {}, { [key] = true }
	local function walk(v: any, depth: number)
		if depth > 8 or type(v) ~= "table" then
			return
		end
		local to = rawget(v, "to")
		if type(to) == "string" and SCENES.scenes[to] and not seen[to] then
			seen[to] = true
			table.insert(out, to)
		end
		for _, x in v do
			walk(x, depth + 1)
		end
	end
	walk(SCENES.scenes[key], 0)
	return out
end

-- 장면이 열렸다(막이 기다린 뒤): current = 막이 기다린 그림들(Curtain.images)
function Preload.scene(key: string?, current: { string })
	Warm.group("scene", current)
	if not key then
		return
	end
	local cur = {}
	for _, id in current do
		cur[id] = true
	end
	local nxt, seen = {}, {}
	local nPng, nChar = 0, 0
	local near = Preload.neighbors(key)
	local charLists = {}
	for _, n in near do -- 그림 파일 먼저(모든 이웃) — 그다음 몬스터 · 장식의 판
		local pngs, pages = Preload.sceneImages(n)
		table.insert(charLists, pages)
		for _, id in pngs do
			if not cur[id] and not seen[id] and nPng < Preload.NEXT_PNG then
				add(nxt, seen, id)
				nPng += 1
			end
		end
	end
	for _, pages in charLists do
		for _, id in pages do
			if not cur[id] and not seen[id] and nChar < Preload.NEXT_CHARS then
				add(nxt, seen, id)
				nChar += 1
			end
		end
	end
	-- 이웃 맵의 빛 그림(2026-12-29 S890 — 빛 효과를 켠 때만 · 맨 뒤에: 맵 · 몬스터의 그림이 먼저다)
	pcall(function()
		local LightView = require(script.Parent.lightView)
		local n = 0
		for _, k in near do
			for _, id in LightView.pagesOf(k) do
				if not cur[id] and not seen[id] and n < Preload.NEXT_LIGHT then
					add(nxt, seen, id)
					n += 1
				end
			end
		end
	end)
	Warm.group("next", nxt)
end

-- 그 직업의 스킬 이펙트 판 모두
function Preload.kitPages(who: string): { string }
	local pre = Preload.KIT_FX[who]
	local list, seen = {}, {}
	if not pre then
		return list
	end
	for name in CHARS.chars do
		for _, p in pre do
			if startsWith(name, p) then
				for _, id in Sprite.pagesOf(name) do
					add(list, seen, id)
				end
				break
			end
		end
	end
	return list
end

-- 내 영웅이 생겼다(장면마다 · 직업이 바뀌면 그 직업의 것으로)
function Preload.kit(who: string)
	Warm.group("kit", Preload.kitPages(who))
end

-- UI의 그림(게임을 시작할 때 한 번 — 늘 쥔다)
function Preload.uiImages(): { string }
	local list, seen = {}, {}
	for file, id in ASSETS do
		if type(file) == "string" and type(id) == "string" then
			for _, p in Preload.UI do
				if startsWith(file, p) then
					add(list, seen, id)
					break
				end
			end
		end
	end
	table.sort(list)
	return list
end

-- 모든 직업이 보는 이펙트의 판(COMMON_FX)
function Preload.commonPages(): { string }
	local list, seen = {}, {}
	for name in CHARS.chars do
		for _, p in Preload.COMMON_FX do
			if startsWith(name, p) then
				for _, id in Sprite.pagesOf(name) do
					add(list, seen, id)
				end
				break
			end
		end
	end
	return list
end

function Preload.ui()
	Warm.group("ui", Preload.uiImages())
	Warm.group("fx", Preload.commonPages())
end

return Preload
