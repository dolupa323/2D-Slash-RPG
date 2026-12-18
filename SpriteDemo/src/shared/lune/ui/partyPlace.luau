-- 파티원 · 이 서버의 사람이 「어디에 있는지」의 셈(2026-11-21 — 플레이어의 의견: "파티원 위치도 표시해 주셨으면 좋을 것 같아요. 같은 맵에 있고 없고로만 파티원 찾아 다니기는 빡세네요").
--  화면을 모르는 셈: 방의 이름(<맵> · <맵>#c<채널> · <맵>#<번호>) → 적을 글 · 길찾기 이름표. 쓰는 곳 = client/lune/ui/partyWindow.luau(파티 창) · client/lune/partyHud.luau(왼쪽 위 파티원 칸).
--   글: 그 맵의 이름 + 채널로 나뉘는 사냥 맵이면 「 · 채널 n」(채널 1도 적는다 — 어느 채널인지가 곧 위치다). 나와 같은 방이면 SAME.
--   길찾기: 지도 창의 「길찾기」와 같은 이름표 "map:<맵>"(ui/navi.luau Navi.target) — 문을 따라 걸어갈 수 있는 맵만.
--    따로 들어가는 방(파티마다 · 혼자 · 토벌 · 던전 · 보스의 방 · 감옥 · 꿈) · 나와 같은 맵(채널만 다르다 — 「채널」 창으로 옮긴다) · 길이 없는 맵은 nil(단추를 숨긴다).
local lune = script.Parent.Parent
local SCENES = require(lune.data["scenes.generated"])
local Channel = require(lune.sim.channel)
local Format = require(script.Parent.format)

local Place = {}
Place.SAME = "같은 맵"
Place.SEP = " · "

-- 같은 방인가(같은 맵 · 같은 채널 · 같은 따로 된 방)
function Place.same(a: any, b: any): boolean
	return typeof(a) == "string" and a == b
end

-- 그 방의 맵(채널 · 방 번호를 뗀 설계의 장면 이름) · 채널 · 따로 된 방인가
function Place.split(scene: any): (string?, number, boolean)
	if typeof(scene) ~= "string" then
		return nil, 1, false
	end
	local key, ch = Channel.split(scene)
	local base = SCENES.base(key)
	return base, ch, base ~= key
end

-- 다른 사람에게 알리지 않는 자리인가(2026-11-21 사용자 "신지역 … 출시되지않은 보스들 비공개 잘되어있는지?"): 아직 열지 않은 지역의 맵(지도 자료의 closed — 6지역 백석 도성) ·
--  공개하지 않는 보스의 방(보스 자료의 dev — 쌍둥이 수문장 · 종지기 · 묵은 용 · 잠든 첫 용). 거기 설 수 있는 것은 관리자뿐인데, 그 맵의 이름이 파티 창 · 파티원 칸으로 새지 않게
--  서버가 그 자리를 관리자가 아닌 사람에게는 보내지 않는다(server world.luau World.placeFor)
function Place.hidden(scene: any): boolean
	if typeof(scene) ~= "string" then
		return false
	end
	local base = Place.split(scene)
	local sc = if base then rawget(SCENES.scenes, base) else nil
	local WM = require(lune.data["worldmap.generated"])
	local r = sc and sc.region and WM.regions[sc.region]
	if r and r.closed then
		return true
	end
	for _, b in require(lune.data["city.generated"]).weekly.bosses do
		if b.dev then
			if b.room == base then
				return true
			end
			for _, room in b.rooms or {} do
				if room == base then
					return true
				end
			end
		end
	end
	return false
end

-- 적을 글: 「맵 이름」 · 「맵 이름 · 채널 n」 — 모르는 방이면 ""
function Place.name(scene: any): string
	local base, ch = Place.split(scene)
	local sc = if base then rawget(SCENES.scenes, base) else nil
	if not sc then
		return ""
	end
	local name = sc.name or ""
	if Channel.COUNT > 1 and Channel.splits(base :: string) then
		return name .. Place.SEP .. Format.fill(Channel.DATA.words.row, { n = ch })
	end
	return name
end

-- 나(mine)에게 보일 글: 같은 방이면 SAME · 아니면 그 방의 글
function Place.text(scene: any, mine: any): string
	return if Place.same(scene, mine) then Place.SAME else Place.name(scene)
end

-- 걸어서 갈 수 있는 여느 맵인가(따로 들어가는 방 · 감옥 · 꿈 · 배 위가 아니다)
function Place.open(scene: any): boolean
	local base, _, private = Place.split(scene)
	local sc = if base then rawget(SCENES.scenes, base) else nil
	if not sc or private or sc.inst or sc.rift or sc.dungeon or sc.vault or sc.jail or sc.dojo or sc.ship or sc.tut or sc.story then
		return false
	end
	return not (sc.bosses and #sc.bosses > 0)
end

-- 길찾기 이름표("map:<맵>") — path(from, to) = 문을 따라 가는 길이 있는가를 알려 주는 함수(Navi.path에 내 퀘스트를 넣은 것). 갈 수 없으면 nil
function Place.naviKey(scene: any, mine: any, path: ((string, string) -> any)?): string?
	local base = Place.split(scene)
	local myBase = Place.split(mine)
	if not base or not myBase or base == myBase or not Place.open(scene) then
		return nil
	end
	if path and not path(myBase, base) then
		return nil
	end
	return "map:" .. base
end

-- 목록의 차례: 나와 같은 방 → 같은 맵(다른 채널) → 그 밖(맵 이름 차례) · 그 안에서는 레벨이 높은 사람 먼저 · 이름
function Place.sort(list, mine: any)
	local myBase = Place.split(mine)
	local function rank(o): number
		if Place.same(o.scene, mine) then
			return 0
		end
		local base = Place.split(o.scene)
		return if base ~= nil and base == myBase then 1 else 2
	end
	table.sort(list, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then
			return ra < rb
		end
		local na, nb = Place.name(a.scene), Place.name(b.scene)
		if ra == 2 and na ~= nb then
			return na < nb
		end
		if (a.level or 0) ~= (b.level or 0) then
			return (a.level or 0) > (b.level or 0)
		end
		return tostring(a.name) < tostring(b.name)
	end)
	return list
end

-- 맵 이름 줄을 칸에 맞춘다(2026-11-24 영문 — 왼쪽 위 파티 칸(130점)의 「Moonshadow Hunting Ground · Ch. 2」가 넘어 채널이 잘렸다):
--  화면의 말로 바꾼 글이 칸을 넘으면 맵 이름을 지도의 짧은 이름(사전의 열쇠 「@map 이름」 — 월드맵의 이름표와 같은 것)으로 바꾼다.
--  text = Place.name · Place.text가 준 글 · measure(글) = 화면의 말로 바꿔 잰 폭. 돌려주는 것: 그대로의 글(안 넘거나 짧은 이름이 없다) 또는 화면의 말로 된 짧은 글
function Place.fit(text: string, width: number, measure: (string) -> number): string
	if text == "" or measure(text) <= width then
		return text
	end
	local Lang = require(lune.lang)
	local name, tail = text, ""
	local at = string.find(text, Place.SEP, 1, true)
	if at then
		name, tail = string.sub(text, 1, at - 1), string.sub(text, at)
	end
	-- (the tail " · Ch. 2" is taken from the whole translated line - a piece that starts with the separator may not translate by itself)
	local shown, full = Lang.t(text), Lang.t(name)
	if tail ~= "" and string.sub(shown, 1, #full) ~= full then
		return text
	end
	local rest = string.sub(shown, #full + 1)
	local short = Lang.t("@map " .. name)
	local base = full
	if not (Lang.hasHangul(short) or string.sub(short, 1, 5) == "@map ") then
		base = short
		if rest == "" or measure(base .. rest) <= width then
			return base .. rest
		end
	elseif rest == "" or Lang.hasHangul(shown) then
		return text -- (채널이 없는 줄 · 한국어 줄: 넘으면 글 칸이 끝을 「…」로 줄인다 — 전과 같다. 채널이 붙는 한국어 줄은 모두 130점 안 — 시험 198 ⑥b)
	end
	-- 짧은 이름으로도 넘치면 채널(「 · 채널 2」)은 남기고 맵 이름을 「…」로 줄인다(2026-12-18 S799 점검: 130점 파티 칸에서 스페인어 65 · 태국어 5 · 영어 3곳의 채널 번호가 잘려
	--  다른 맵에 있는 파티원이 몇 채널에 있는지 보이지 않았다 — 글 칸은 줄의 끝을 자른다). 글자 단위(utf8)로 줄인다
	--  이름 끝의 짧은 낱말(6글자 이하 — 「III」 · 「Media」)은 남기고 그 앞을 줄인다: 「수도교 길 II」 · 「III」이 둘 다 「Camino del Acu…」가 되지 않게 → 「Camino del… III · Can. 2」
	local function cutTo(name: string, keep: string): string?
		local chars = {}
		for _, c in utf8.codes(name) do
			table.insert(chars, utf8.char(c))
		end
		for n = #chars - 1, 1, -1 do
			local head = string.gsub(table.concat(chars, "", 1, n), "%s+$", "") -- (낱말 사이의 빈칸에서 끊기면 빈칸을 뺀다: 「Broken Wedge…」)
			local cut = head .. "…" .. keep .. rest
			if head ~= "" and measure(cut) <= width then
				return cut
			end
		end
		return nil
	end
	local lead, last = string.match(base, "^(.-)(%s+%S+)$")
	if lead and lead ~= "" and (utf8.len((string.gsub(last, "%s", ""))) or 99) <= 6 then
		local kept = cutTo(lead, last)
		if kept then
			return kept
		end
	end
	return cutTo(base, "") or (base .. rest)
end

return Place
