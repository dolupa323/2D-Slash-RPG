-- 아이템 한 칸 — 가방 · 장비 창 · 창고 · 강화 창 · 상세 판이 같이 쓴다. 칸에 놓이는 것 = 장비({ slot, stage, q, star … }) 또는 소비 · 기타 아이템의 묶음({ item = 이름표, n = 수 }).
--  묶음은 그 아이템의 그림과 오른쪽 아래의 수(사용자 2026-10-08: 소비 · 기타 아이템도 장비처럼 칸에 놓인다).
--  어두운 칸에 그 장비의 그림(땅에 떨어진 것과 같은 그림 — 게임의 굵은 도트 그대로). 오른쪽 아래의 +숫자 = 별, 부서진 것은 어둡게 하고 빨간 ×.
--  고른 칸은 민트 테두리. 등급(성능 단)은 칸에 표시하지 않는다 — 이름의 글자색으로만 보인다(던그리드처럼. 낡은 갈색 · 허름한 회색 · 보통 흰색 · 좋은 하늘색 · 빼어난 노랑).
--  그림은 공방의 아이콘(tools/build_lune_icons.mjs): 무기는 직업마다 하나, 방어구는 부위 x 재질(가죽 · 수정 · 무쇠 · 달빛), 장신구는 부위마다 하나.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Items = require(lune.sim.items)
local Gem = require(lune.sim.gem) -- 룬(2026-12-16 S792 — 가방의 장비 탭 · 장비 창의 룬 탭)
local KIT = require(lune.data["kit.generated"])
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local D = Items.data
local ICONS = KIT.parts.icons.icons
-- 의자의 아이콘 이름 = chair_<그림 이름>(공방 chair_icons.py): 의자 상자의 20개는 이름표와 같지만 Lv.200 만월 왕좌 셋은
--  이름표 chair_top200_throne* · 그림 throne*이다(2026-12-20 S808 사용자 「왜 어드민 기능에서 왜 의자 안줘?」 — 가방 「캐시」 탭의 왕좌 칸이 빈칸이었다)
local CHAIR_ICON = {}
for _, q in require(lune.data["chair.generated"]).list do
	CHAIR_ICON[q.id] = q.icon
end

local ItemCell = {}
-- 칸의 한 변(화면 틀의 배율을 따른다 — 1080p에서 50). 창을 지을 때마다 다시 묻는다
function ItemCell.size(): number
	return Ui.cellSize()
end
-- 성능 단의 글자색: 낡은 · 허름한 · 보통 · 좋은 · 빼어난
ItemCell.QUALITY = { C.tier0, C.tier1, C.tier2, C.tier3, C.tier4 }
local WEAPON = { axion = "w_axe", riven = "w_spear", reaper = "w_scythe", mooni = "w_sword", salamander = "w_fist", bow = "w_bow" }

-- 룬의 색(레벨 — 1 · 2 좋은색 … 7 ~ 10 빼어난색): 「tier1」 ~ 「tier4」(ui/itemInfo.luau I.gem과 같다)
function ItemCell.gemTone(lv: number): string
	return "tier" .. math.clamp(math.floor((lv - 1) / 2) + 1, 1, 4)
end
function ItemCell.color(it): Color3
	if it.broken then
		return C.red
	elseif Gem.is(it) then
		return C[ItemCell.gemTone(it.lv)] or C.text
	end
	return ItemCell.QUALITY[it.q] or C.text
end

-- 방어구의 재질 번호(1 가죽 · 2 수정 · 3 무쇠 · 4 달빛) — 장비 단계로 정해진다
function ItemCell.material(stage: number): number
	for i, m in D.MATERIAL do
		if stage < m.below then
			return i
		end
	end
	return #D.MATERIAL
end

-- 소비 · 기타 아이템의 묶음인가
function ItemCell.isStack(it: any): boolean
	return it ~= nil and it.item ~= nil
end

-- 그 아이템의 아이콘 이름
function ItemCell.icon(it): string
	if it.ride then
		if it.kind == "bubble" then
			return "bm_bubblebox" -- 말풍선 꾸밈(2026-11-07): 말풍선 상자의 그림
		end
		if it.kind == "chair" then
			return CHAIR_ICON[it.ride] or it.ride -- 의자(2026-12-18 S799): 그 의자의 아이콘(chair_<그림 이름> — 공방 chair_icons.py)
		end
		if it.kind == "ntag" then
			return "bm_ntagbox" -- 이름표 테두리(2026-11-10): 이름표 테두리 상자의 그림
		end
		if it.kind == "dskin" then
			local q = require(game:GetService("ReplicatedStorage").shared.lune.sim.event).dskin(it.ride)
			return if q then q.icon else it.ride -- 데미지 스킨(2026-10-29): 그 스킨의 아이콘
		end
		return if it.kind == "wskin" or it.kind == "horn" then it.ride else "ride_" .. it.ride -- 펫 · 탈것(가방의 캐시 탭 — 2026-10-21) · 캐시 무기는 제 이름의 아이콘(2026-10-23)
	end
	if it.item then
		local g = Items.goods(it.item)
		return if g then g.icon else ""
	end
	if Gem.is(it) then
		-- 룬(S792): 레벨마다의 그림(gem1 ~ gem10)이 있으면 그것 · 없으면 하나뿐인 그림(gem)
		local byLv = "gem" .. tostring(it.lv)
		return if ICONS[byLv] then byLv else Gem.D.icon
	end
	local u = it.u and Items.unique(it.u)
	if u and u.icon and ICONS[u.icon] then
		return u.icon -- 제 그림이 있는 이름 붙은 장비(2026-11-05 화심 세트)
	end
	if it.slot == "weapon" then
		return WEAPON[it.who] or "w_sword"
	end
	local armor = ("a_%s%d"):format(it.slot, ItemCell.material(it.stage))
	if ICONS[armor] then
		return armor
	end
	return "acc_" .. it.slot
end

-- 땅에 떨어진 장비의 귀퉁이 표시(게임 세계의 그림 — client/lune/effects.luau가 쓴다): 보통이면 nil
local TIER = { "tier0", "tier1", nil, "tier3", "tier4" }
ItemCell.TRI = 6 -- 칸의 등급 귀퉁이 한 변(점 — 땅의 부품 tier와 같은 6 · 2026-12-01 밤)
function ItemCell.tier(it): string?
	if Gem.is(it) then
		return nil -- (룬은 등급이 없다 — 레벨의 숫자 · S792)
	end
	return TIER[it.q]
end

-- 글로 적는 장비(한 줄): 이름(2026-10-15부터 「+별」을 붙이지 않는다 — 별은 상세 판의 이름 위에 별 그림으로)
function ItemCell.label(it): string
	local name = Items.name(it)
	if it.broken then
		return name .. " (부서짐)"
	end
	return name
end
-- 칸 귀퉁이의 별 표시(좁은 칸이라 글 하나로): 「★5」 — 별이 없으면 빈 글
function ItemCell.starMark(star: number): string
	return if star > 0 then "★" .. star else ""
end

-- 성능 단의 글: 보통이면 빈 글
function ItemCell.qualityText(it): string
	if Gem.is(it) then
		return ""
	end
	local q = D.QUALITY[it.q]
	if q.bonus == 0 then
		return ""
	end
	return ("%s %s%d%%"):format(q.name, if q.bonus > 0 then "+" else "", q.bonus)
end

-- 화면의 그 자리(at)에 있는 칸의 차례(없으면 nil) — 끌던 것을 놓을 칸을 찾을 때 쓴다. cells = ItemCell.new로 만든 칸들
function ItemCell.at(cells, at: Vector2): number?
	for i, cell in cells do
		local p, s = cell.frame.AbsolutePosition, cell.frame.AbsoluteSize
		if at.X >= p.X and at.X < p.X + s.X and at.Y >= p.Y and at.Y < p.Y + s.Y then
			return i
		end
	end
	return nil
end

-- 화면의 그 자리(at)가 그 틀(frame) 안인가
function ItemCell.over(frame: GuiObject, at: Vector2): boolean
	local p, s = frame.AbsolutePosition, frame.AbsoluteSize
	return at.X >= p.X and at.X < p.X + s.X and at.Y >= p.Y and at.Y < p.Y + s.Y
end

-- 칸 하나(한 변 s — 안 주면 ItemCell.size()). onClick(item) — 빈 칸을 눌러도 불린다(item = nil)
function ItemCell.new(parent: Instance, x: number, y: number, onClick: (any) -> (), s: number?)
	local S = s or ItemCell.size()
	local slot = Ui.slot(parent, x, y, S)
	local outer = slot.frame
	outer.Name = "Cell"
	local icon = Ui.worldIcon(outer, nil, 0, 0, S)
	local star = Ui.text(outer, "", 0, S - 13, S - 4, { align = "right", outline = true, color = C.text, z = 6 })
	local cross = Ui.text(outer, "", 0, math.floor((S - 12) / 2), S, { font = "body", align = "center", outline = true, color = C.red, z = 6 })
	local up = Ui.text(outer, "", 3, 2, S - 6, { outline = true, color = C.green, z = 6 }) -- 지금 낀 것보다 좋은 장비 ▲(2026-10-18 — opts.better) · 캐시 탭의 가진 수 「×2」(2026-11-10)
	-- 아이템 잠금(2026-11-11): 오른쪽 위 작은 금빛 자물쇠(점 — 고리 · 몸 · 열쇠 구멍 · 어두운 테)
	local lockMark = Ui.group(outer, S - 11, 2, 9, 11, "LockMark")
	lockMark.ZIndex = 7
	for _, r in { { 1, 0, 7, 5, C.ink }, { 0, 4, 9, 7, C.ink }, { 2, 1, 5, 1, C.gold }, { 2, 2, 1, 3, C.gold }, { 6, 2, 1, 3, C.gold }, { 1, 5, 7, 5, C.gold }, { 4, 7, 1, 2, C.ink } } do
		local b = Ui.box(lockMark, r[1], r[2], r[3], r[4], r[5])
		b.ZIndex = 7
	end
	lockMark.Visible = false
	-- 등급 귀퉁이(2026-12-01 밤 — 유저 의견 "맵에 드롭된 아이템에는 왼쪽 위에 삼각형 … 가방에서는 안 보이니까"): 땅에 떨어진 장비(ItemCell.tier — 부품 tier0 ~ 4)와 같은 자리 · 같은 색의
	--  왼쪽 위 직각 삼각형(한 변 TRI점 · 어두운 테 한 점) — 보통(q 3)이면 없다 · 묶음 · 펫 · 탈것에는 없다
	local tri = Ui.group(outer, 1, 1, ItemCell.TRI + 1, ItemCell.TRI + 1, "Tier")
	tri.ZIndex = 6
	local triRows = {}
	for r = 0, ItemCell.TRI - 1 do
		local edge = Ui.box(tri, 0, r, ItemCell.TRI - r + 1, 1, C.ink)
		edge.ZIndex = 6
		local fill = Ui.box(tri, 0, r, ItemCell.TRI - r, 1, C.text)
		fill.ZIndex = 7
		triRows[r + 1] = fill
	end
	tri.Visible = false
	local veil = Ui.box(outer, 1, 1, S - 2, S - 2, C.ink, 0.45) -- 아직 열리지 않은 칸
	veil.Name = "Locked"
	veil.ZIndex = 5
	veil.Visible = false
	local cell = { frame = outer, item = nil :: any, size = S }
	cell.hit = Ui.hit(outer) -- 누르는 자리(가방은 여기서 끌기도 받는다)
	Ui.onTap(cell.hit, function() -- (디버그 AI의 손가락도 Studio에서 누른다 — client/lune/finger.luau)
		onClick(cell.item)
	end)
	-- it = 장비 · 묶음(없으면 빈 칸). opts = { locked 아직 열리지 않은 칸, selected 고른 칸, hot 끌던 것을 놓을 칸, better 지금 낀 것보다 좋은 장비(▲) }
	function cell.set(_, it: any, opts)
		opts = opts or {}
		cell.item = it
		Ui.setWorldIcon(icon, if it then ItemCell.icon(it) else nil)
		if it and it.ride then
			star:set(if it.on then "●" else "") -- 펫 · 탈것: 꺼내 둔 펫 · 타는 탈것에 민트 점(2026-10-21)
			star:color(C.accent)
		elseif it and it.item then
			star:set(tostring(it.n)) -- 묶음: 수
			star:color(C.text)
		elseif it and Gem.is(it) then
			star:set((string.gsub(Gem.W.lvTag, "{lv}", tostring(it.lv)))) -- 룬: 「Lv.3」(레벨의 색 — S792)
			star:color(ItemCell.color(it))
		else
			star:set(if it then ItemCell.starMark(it.star) else "") -- 장비: 「★5」(2026-10-15 — 「+5」에서)
			star:color(C.text)
		end
		local broken = it ~= nil and it.broken == true
		icon.ImageColor3 = if broken then Color3.fromRGB(90, 90, 100) else Color3.new(1, 1, 1)
		cross:set(if broken then "×" else "")
		if it and it.ride and (it.n or 1) > 1 then
			up:set("×" .. tostring(it.n)) -- 같은 것을 여럿 가졌다(뽑기의 「하나 더」 — 2026-11-10)
			up:color(C.text)
		else
			up:set(if it and opts.better then "▲" else "")
			up:color(C.green)
		end
		slot:setOn(opts.selected == true or opts.hot == true)
		veil.Visible = opts.locked == true
		lockMark.Visible = it ~= nil and it.lock == true -- (아이템 잠금 — opts.locked는 「아직 열리지 않은 칸」)
		local q = it and not it.item and not it.ride and not Gem.is(it) and it.q or nil -- (룬은 등급 귀퉁이가 없다 — S792)
		local col = q and q ~= 3 and ItemCell.QUALITY[q] or nil
		tri.Visible = col ~= nil
		if col then
			for _, f in triRows do
				f.BackgroundColor3 = col
			end
		end
	end
	cell:set(nil)
	return cell
end

-- 룬 칸(마름모 — 2026-12-21 S815 사용자 "룬 장착 슬롯 그냥 네모나게 하는게 아니라 좀더 멋지게 만들어야하고" → Codex 시안 넷 가운데 사용자가 고른 「c」):
--  룬 판(부품 runePanel — 게임의 굵은 도트 · 도트 하나 = k점)의 마름모 자리 하나. 칸의 틀은 판에 그려져 있다 — 여기는 룬 그림 · 「Lv.n」 · 고른 칸의 민트 테두리 · 누르는 자리.
--  (cx, cy) = 마름모 가운데(부모 안의 점) · k = Stage.ratio · big = 가운데 큰 칸(룬 그림 24도트 — 다른 칸은 가방과 같은 18도트).
--  누르는 자리는 마름모 속의 네모(hit도트) — 이웃 칸과 모서리 4도트만 겹친다. 돌려주는 것은 ItemCell.new와 같은 꼴(frame · item · hit · set — opts는 selected만 본다)
function ItemCell.socket(parent: Instance, cx: number, cy: number, onClick: (any) -> (), k: number, big: boolean?)
	local P = KIT.parts.runePanel
	local ringName = if big then "runeRingBig" else "runeRing"
	local side = math.floor(KIT.parts[ringName].w * k + 0.5)
	local dots = if big then P.bigGem else P.gem
	local outer = Ui.group(parent, math.floor(cx - side / 2 + 0.5), math.floor(cy - side / 2 + 0.5), side, side, "Socket")
	local icon = Ui.worldIcon(outer, nil, 0, 0, side, dots)
	local ring = Ui.part(outer, ringName, 0, 0, side, side)
	ring.ZIndex = 5
	ring.Visible = false
	local lv = Ui.text(outer, "", 0, math.floor(side / 2 + dots * k / 2) - 11, side, { align = "center", outline = true, color = C.text, z = 6 }) -- 「Lv.3」: 룬의 아래 꼭짓점에 걸친다
	local cell = { frame = outer, item = nil :: any, size = side }
	local hs = math.floor((if big then P.bigHit else P.hit) * k + 0.5)
	local hit = Ui.hit(outer)
	hit.Size = UDim2.fromOffset(hs, hs)
	hit.Position = UDim2.fromOffset(math.floor((side - hs) / 2), math.floor((side - hs) / 2))
	cell.hit = hit
	Ui.onTap(hit, function()
		onClick(cell.item)
	end)
	function cell.set(_, it: any, opts)
		cell.item = it
		Ui.setWorldIcon(icon, if it then ItemCell.icon(it) else nil)
		lv:set(if it then (string.gsub(Gem.W.lvTag, "{lv}", tostring(it.lv))) else "")
		if it then
			lv:color(ItemCell.color(it))
		end
		ring.Visible = opts ~= nil and opts.selected == true
	end
	cell:set(nil)
	return cell
end

return ItemCell
