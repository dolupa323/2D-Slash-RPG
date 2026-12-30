-- 칭호(2026-10-26 사용자: "지금 레벨 선착순 150 만렙 달성자들 top 10 까지 칭호 만들어서 발급할거고, 강타는 top10 칭호도 주고, 1위 칭호도 줄거야 / 칭호이름 멋지게해서 만들고").
--  캐릭터가 갖는다(h.titles = { [id] = true } — 저장한다) · 이름표 아래에 하나를 단다(h.title = id — 없으면 nil · 다른 사람에게도 보인다).
--  자료 = 공방 js/lune/design/achieve.js의 TITLES(data/achieve.generated.luau의 titles — 목록의 앞일수록 높다). 주는 것은 서버(server/lune/modules/titles.luau)가 세계 기록을 보고 한다 — 여기는 셈만.
local AC = require(script.Parent.Parent.data["achieve.generated"])
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local Titles = {}
Titles.LIST = AC.titles.list
Titles.WORDS = AC.titles.words
Titles.CAP = AC.titles.ten -- 「만월의 십인」의 수(만렙에 오른 차례로)
Titles.CAPREC = AC.titles.capRec or 10 -- Lv.200에 오른 차례를 기록하는 사람의 수(2026-12-24 S854 사용자 "랭킹 200찍는 1~10등까지 별개로 보상하나더주려고" — 칭호는 앞의 CAPN 사람만)
Titles.CAPN = AC.titles.capN or 5 -- Lv.200에 오른 차례로 칭호를 받는 사람의 수(2026-11-11 사용자 "3명까지 칭호주고" → 2026-12-18 S804 "칭호도 1~5등 각자 다른문구로" — 5 · 순위마다 rule cap · rank)

local BY, ORDER = {}, {}
for i, t in Titles.LIST do
	BY[t.id], ORDER[t.id] = t, i
end

function Titles.def(id: any)
	return if typeof(id) == "string" then BY[id] else nil
end

-- 칭호의 색: 화면의 색표(palette)의 이름 · 또는 "#RRGGBB"(직업마다의 첫 만렙 — 그 직업의 색: 2026-10-27). 모르는 것은 금빛
function Titles.tint(t, palette)
	local c = t and t.color
	if typeof(c) == "string" and string.match(c, "^#%x%x%x%x%x%x$") then
		local n = tonumber(string.sub(c, 2), 16) :: number
		return Color3.fromRGB(bit32.rshift(n, 16), bit32.band(bit32.rshift(n, 8), 255), bit32.band(n, 255))
	end
	return palette[c] or palette.gold
end

-- 황금왕(후원 순위 1위 — 2026-10-29)의 주: 목요일 0시(한국 시간)에 바뀐다. 1970-01-01은 목요일이라 한국 시간으로 옮긴 초를 7일로 나누면 목요일 0시마다 1씩 오른다(제가 정한 때)
Titles.KST = 9 * 3600
function Titles.goldWeek(now: number): number
	return Days.weekOf(now, Titles.KST / 3600)
end
-- 그 주가 시작한 때(os.time — 목요일 0시 한국 시간)
function Titles.goldWeekStart(week: number): number
	return week * 7 * 86400 - Titles.KST
end

-- 가진 칭호의 목록(높은 차례 — 저장 · 화면에 보내는 꼴)
function Titles.owned(h): { string }
	local list = {}
	for id in h.titles or {} do
		if BY[id] then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		return ORDER[a] < ORDER[b]
	end)
	return list
end

-- 저장된 것에서 되살린다(모르는 칭호 · 갖지 않은 칭호를 단 것은 버린다)
-- 저장할 목록(가진 것 + 이 서버가 모르는 것)
function Titles.save(h): { string }
	local list = Titles.owned(h)
	if h.titlesKeep then
		list = table.clone(list)
		for _, id in h.titlesKeep do
			table.insert(list, id)
		end
	end
	return list
end
function Titles.unpack(h, list: any, worn: any)
	h.titles, h.titlesKeep = {}, nil
	if typeof(list) == "table" then
		for i, id in list do
			if typeof(i) == "number" and i <= 40 and typeof(id) == "string" and BY[id] then
				h.titles[id] = true
			elseif typeof(i) == "number" and i <= 60 and typeof(id) == "string" and #id <= 40 then
				h.titlesKeep = h.titlesKeep or {} -- (이 서버가 모르는 칭호 — 들고 있다가 다시 적는다: 2026-12-31 S922 · Titles.save)
				table.insert(h.titlesKeep, id)
			end
		end
	end
	h.title = if typeof(worn) == "string" and h.titles[worn] then worn else nil
end

-- ---------- 계정의 칭호 창고(2026-12-05) ----------
--  사용자 2026-12-05: "칭호 계정내에서 창고로 교환가능하게하자 … 칭호를 가방에 칭호탭을 만들고 거기에 칭호를 아이템처럼 장착하는식으로 하고 계정내에서 캐릭터들 자유롭게 이동할수있게하자".
--  h.titles = 이 캐릭터의 가방 「칭호」 탭(전과 같다 — 저장한다) · h.titleBox = 계정의 창고에 맡긴 칭호 { [id] = true } — 계정의 표(acct.titleBox)와 같은 표다(서버가 들어올 때 잇는다 ·
--  창고의 물건처럼 어느 캐릭터로 들어가든 같은 창고) · h.titleOther = 이 계정의 다른 캐릭터들이 가진 칭호 { [id] = true }(들어올 때 서버가 저장된 캐릭터들에서 센다 · 저장하지 않는다).
--  한 계정에 같은 칭호는 하나: 어디에든(이 캐릭터 · 창고 · 다른 캐릭터) 있으면 다시 주지 않는다(Titles.give · 이벤트 교환의 「가졌다」).
--  (그 전에 캐릭터마다 따로 받아 둔 같은 칭호는 그대로 둔다 — 빼앗지 않는다. 그런 칭호는 창고에 하나만 들어간다: 이미 있으면 맡기지 못한다 — 제가 정한 것)
Titles.MAX = 40 -- 한 캐릭터가 가질 수 있는 칭호(Titles.unpack이 읽는 수와 같다)

-- 이 계정이 그 칭호를 어디에든 가졌는가
function Titles.has(h, id: any): boolean
	if typeof(id) ~= "string" or not h then
		return false
	end
	return (h.titles ~= nil and h.titles[id] == true) or (h.titleBox ~= nil and h.titleBox[id] == true) or (h.titleOther ~= nil and h.titleOther[id] == true)
end

-- 화면의 「나」(서버 view — titles · titleBox · titleOther가 목록)에서 같은 것을 본다(이벤트 상점의 「가졌다」)
function Titles.hasInView(me: any, id: any): boolean
	if typeof(me) ~= "table" or typeof(id) ~= "string" then
		return false
	end
	for _, k in { "titles", "titleBox", "titleOther" } do
		if typeof(me[k]) == "table" and table.find(me[k], id) then
			return true
		end
	end
	return false
end

-- 집합 { [id] = true }를 높은 차례의 목록으로(저장 · 화면)
function Titles.listOf(set: any): { string }
	local list = {}
	for id in (if typeof(set) == "table" then set else {}) do
		if BY[id] then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		return ORDER[a] < ORDER[b]
	end)
	return list
end

-- 창고의 칭호: 저장 꼴(목록) ↔ 집합. 이 서버가 모르는 칭호는 보이지 않지만 버리지 않고 다시 적는다(2026-12-31 S922)
function Titles.packBox(set: any): { string }
	local list, more = Titles.listOf(set), {}
	for id in (if typeof(set) == "table" then set else {}) do
		if not BY[id] then
			table.insert(more, id)
		end
	end
	table.sort(more)
	for _, id in more do
		table.insert(list, id)
	end
	return list
end
function Titles.unpackBox(list: any): { [string]: boolean }
	local set = {}
	if typeof(list) == "table" then
		for i, id in list do
			if typeof(i) == "number" and i <= #Titles.LIST + 40 and typeof(id) == "string" and #id <= 40 then
				set[id] = true
			end
		end
	end
	return set
end

-- 이 계정의 다른 캐릭터들(저장된 꼴 — acct.chars의 hero.titles 목록)이 가진 칭호 { [id] = true }. cid = 지금 들어온 캐릭터(빼고 센다)
function Titles.others(acct: any, cid: any): { [string]: boolean }
	local set = {}
	if typeof(acct) ~= "table" or typeof(acct.chars) ~= "table" then
		return set
	end
	for _, c in acct.chars do
		if c.id ~= cid and typeof(c.hero) == "table" and typeof(c.hero.titles) == "table" then
			for _, id in c.hero.titles do
				if typeof(id) == "string" and BY[id] then
					set[id] = true
				end
			end
		end
	end
	return set
end

-- 맡긴다: 가방 「칭호」 탭의 것을 창고로(달고 있었으면 뗀다). 돌려주는 것: 됐는가 · 안 된 까닭(낱말)
function Titles.boxIn(h, id: any): (boolean, string?)
	local W = Titles.WORDS
	if typeof(id) ~= "string" or not BY[id] or not h.titles or not h.titles[id] then
		return false, W.notHave
	end
	if not h.titleBox then
		return false, W.notHave -- (창고가 이어지지 않은 캐릭터 — 손님)
	end
	if h.titleBox[id] then
		return false, W.inBox
	end
	h.titles[id] = nil
	h.titleBox[id] = true
	if h.title == id then
		h.title = nil
	end
	return true, nil
end

-- 찾는다: 창고의 것을 이 캐릭터의 가방 「칭호」 탭으로(달지 않는다 — 장착은 가방에서)
function Titles.boxOut(h, id: any): (boolean, string?)
	local W = Titles.WORDS
	if typeof(id) ~= "string" or not BY[id] or not h.titleBox or not h.titleBox[id] then
		return false, W.notHave
	end
	if h.titles[id] then
		return false, W.have
	end
	local n = 0
	for _ in h.titles do
		n += 1
	end
	if n >= Titles.MAX then
		return false, (string.gsub(W.full, "{n}", tostring(Titles.MAX)))
	end
	h.titleBox[id] = nil
	h.titles[id] = true
	return true, nil
end

-- 뺀다(서버의 기록이 빼는 칭호 — 운영자 · 황금왕 · 최초 격파): 이 캐릭터의 것과 창고의 것을. 뺀 것이 있으면 true
function Titles.revoke(h, id: string): boolean
	local gone = false
	if h.titles and h.titles[id] then
		h.titles[id] = nil
		gone = true
	end
	if h.titleBox and h.titleBox[id] then
		h.titleBox[id] = nil
		gone = true
	end
	if h.title == id then
		h.title = nil
	end
	return gone
end

-- 계정의 칭호(운영자 · 황금왕): 그 계정의 캐릭터면 누구나 받는다(전과 같다 — 캐릭터마다 하나씩). 다른 캐릭터가 가졌어도 주고, 이 캐릭터 · 창고에 있을 때만 주지 않는다
Titles.PER_CHAR = { admin = true, goldking = true }

-- 준다: 새로 받았으면 true. 단 칭호가 없을 때만 받은 것을 단다 — 단 것이 있으면 그대로(사용자 2026-10-27: "칭호는 그냥 바꿔끼는거야" — 능력치 창 「바꾸기」로 고른다.
--  전에는 받은 것이 단 것보다 높으면 바꿔 달았다). 이 계정이 어디에든 가졌으면(창고 · 다른 캐릭터 — 2026-12-05) 주지 않는다(계정의 칭호는 이 캐릭터 · 창고만 본다)
function Titles.give(h, id: string): boolean
	local t = BY[id]
	if not t then
		return false
	end
	if Titles.PER_CHAR[t.rule] then
		if h.titles[id] or (h.titleBox ~= nil and h.titleBox[id]) then
			return false
		end
	elseif Titles.has(h, id) then
		return false
	end
	local n = 0
	for _ in h.titles do
		n += 1
	end
	if n >= Titles.MAX then
		return false -- (가방 「칭호」 탭이 찼다 — 저장에서 넘치는 것은 사라지므로 받지 않는다)
	end
	h.titles[id] = true
	if not h.title then
		h.title = id
	end
	return true
end

-- 단다(""이면 뗀다). 가진 것만 — 됐으면 true
function Titles.wear(h, id: any): boolean
	if id == "" or id == nil or id == false then
		h.title = nil
		return true
	end
	if typeof(id) == "string" and h.titles[id] then
		h.title = id
		return true
	end
	return false
end

-- 「바꾸기」의 다음: 없음 → 가진 것을 높은 차례로 → 없음(가진 것이 없으면 nil)
function Titles.nextOf(h): string?
	local list = Titles.owned(h)
	if #list == 0 then
		return nil
	end
	if not h.title then
		return list[1]
	end
	local i = table.find(list, h.title) or 0
	return list[i + 1] -- 마지막 다음 = 없음(nil)
end

return Titles
