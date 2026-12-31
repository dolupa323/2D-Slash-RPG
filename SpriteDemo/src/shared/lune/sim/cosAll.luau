-- 꾸밈 물건을 한자리에 모은 표 — 관리 창의 「캐시」 탭이 쓴다(2027-01-01 S934 사용자 "이런거 내가 어드민기능으로 바로 획득할수있는기능 붙여 그래야 탈것이랑 이것저것 다 테스트하지").
--  화면(ui/adminWindow.luau — 무엇이 있는지 그린다)과 서버(server/lune/modules/adminCash.luau — 정말 있는 것인지 본다)가 같은 표를 본다.
--  손으로 적지 않는다: 탈것 · 펫 · 의자 · 무기 스킨 · 염색 · 데미지 스킨 · 말풍선 · 이름표 · 상자의 자료를 그대로 돈다 → 새 물건은 자료에 들어가는 순간 단추가 생긴다(시험 368이 본다).
--  아직 내놓지 않은 상자(bm.generated shop.hold)와 그 속의 것은 held = true — 맨 앞에 「미공개」로 놓는다(먼저 살펴볼 것이라서 · 제가 정한 것).
--  이 탭에서 받은 것은 계정에 적어 둔다(bm.adm { [이름표] = true }): 「빼기」는 거기 적힌 것만 뺀다 — 산 것 · 얻은 것은 건드리지 않는다.
local lune = script.Parent.Parent
local BM = require(lune.data["bm.generated"])
local ITEMS = require(lune.data["items.generated"])
local RIDE = require(lune.data["ride.generated"])
local DYE = require(lune.data["dye.generated"])
local CHAIR = require(lune.data["chair.generated"])
local Cash = require(script.Parent.cash)

local All = {}
-- id = 갈래(가방 칸의 kind와 같다 — ui/itemCell.luau) · field = 계정의 가진 표(acct.bm) · worn = 쓰는 중일 때의 글
All.KINDS = {
	{ id = "mount", name = "탈것", field = "mounts", worn = "타는 중" },
	{ id = "pet", name = "펫", field = "pets", worn = "꺼내 둠" },
	{ id = "chair", name = "의자", field = "chairs", worn = "앉는 중" },
	{ id = "wskin", name = "무기 스킨", field = "wskins", worn = "장착 중" },
	{ id = "horn", name = "염색", field = "horns", worn = "장착 중" },
	{ id = "dskin", name = "데미지 스킨", field = "dskins", worn = "장착 중" },
	{ id = "bubble", name = "말풍선", field = "bubbles", worn = "장착 중" },
	{ id = "ntag", name = "이름표", field = "ntags", worn = "장착 중" },
	{ id = "box", name = "상자" }, -- (가방 「소비」 탭에 넣는다 — 계정의 것이 아니다)
}
All.BOX_MAX = 100 -- 한 번에 받는 상자의 수

local KIND = {}
for _, k in All.KINDS do
	KIND[k.id] = k
end
function All.kind(id: any)
	return if typeof(id) == "string" then KIND[id] else nil
end

-- 아직 내놓지 않은 상자 · 그 속의 것
local heldBox, heldItem = {}, {}
for _, bid in (BM.shop.hold and BM.shop.hold.ids) or {} do
	heldBox[bid] = true
	local b = BM.boxes and BM.boxes[bid]
	for _, e in (b and b.pool) or {} do
		heldItem[e[1]] = true
	end
end

-- 갈래마다의 목록 { { id, name, held } … }: 미공개가 먼저 · 그 안은 자료의 차례
local LISTS = {}
local function fill(kind: string, src)
	local list = LISTS[kind] or {}
	LISTS[kind] = list
	local seen = {}
	for _, q in list do
		seen[q.id] = true
	end
	for _, q in src or {} do
		if not seen[q.id] then
			seen[q.id] = true
			table.insert(list, { id = q.id, name = q.name, held = heldItem[q.id] == true })
		end
	end
end
fill("mount", RIDE.mounts)
fill("pet", RIDE.pets)
fill("chair", CHAIR.list)
fill("wskin", DYE.skins)
fill("horn", DYE.horns.list)
fill("dskin", BM.dskins and BM.dskins.list)
for _, e in require(lune.data["event.generated"]).list do
	fill("dskin", e.dskins)
end
fill("dskin", require(lune.data["winter.generated"]).event.dskins)
fill("bubble", BM.bubbles and BM.bubbles.list)
fill("ntag", BM.nametags and BM.nametags.list)
LISTS.box = {}
for _, g in ITEMS.GOODS do
	if g.kind == "bmBox" or g.kind == "bmPick" then
		table.insert(LISTS.box, { id = g.id, name = g.name, held = heldBox[g.box] == true })
	end
end
local FIND = {}
for kind, list in LISTS do
	local first, rest = {}, {}
	FIND[kind] = {}
	for _, q in list do
		FIND[kind][q.id] = q
		table.insert(if q.held then first else rest, q)
	end
	table.move(rest, 1, #rest, #first + 1, first)
	LISTS[kind] = first
end
function All.list(kind: any): { any }
	return LISTS[kind] or {}
end
function All.find(kind: any, id: any): any
	local f = typeof(kind) == "string" and FIND[kind]
	return if f and typeof(id) == "string" then f[id] else nil
end

-- 하나를 계정에 넣는다 → 새로 받았나(이미 있으면 false). c = acct.bm
function All.give(c, kind: string, id: string): boolean
	local k = KIND[kind]
	if not k or not k.field or not All.find(kind, id) then
		return false
	end
	c[k.field] = c[k.field] or {}
	if c[k.field][id] then
		return false
	end
	c[k.field][id] = true
	c.adm = c.adm or {}
	c.adm[id] = true
	return true
end

-- 하나를 뺀다(이 탭에서 받은 것만) → 뺐나. 그 뒤에 상자에서 같은 것을 더 받았으면 하나만 줄고 남은 것은 그대로다
function All.take(c, kind: string, id: string): boolean
	local k = KIND[kind]
	if not k or not k.field or typeof(c.adm) ~= "table" or not c.adm[id] or not (c[k.field] and c[k.field][id]) then
		return false
	end
	c.adm[id] = nil
	local more = typeof(c.extra) == "table" and c.extra[id] or 0
	if more > 0 then
		c.extra[id] = if more > 1 then more - 1 else nil
		while kind == "pet" and Cash.petOutCount(c, id) > Cash.count(c, id) do
			Cash.petOne({ bm = c }, id, false) -- (가진 수보다 많이 꺼내 두지 않는다)
		end
		return true
	end
	if kind == "pet" then
		Cash.petRemove(c, id)
	end
	c[k.field][id] = nil
	for _, worn in { "mount", "wskin", "dskin", "bubble", "ntag" } do -- (계정이 고른 것이면 고르지 않은 것으로 — 캐릭터가 낀 무기 스킨 · 염색은 Cash.heroWskin · heroHorn이 저절로 뺀다)
		if c[worn] == id then
			c[worn] = false
		end
	end
	return true
end

return All
