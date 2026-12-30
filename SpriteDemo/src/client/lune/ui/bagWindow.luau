-- 가방 창 — 화면 오른쪽의 옆 판. 탭 셋(장비 · 소비 · 기타), 세 탭 모두 칸 여섯 x 넷이 보인다(늘리면 48칸까지 — 칸들이 위아래로 스크롤된다).
--  2026-10-15 사용자: "인벤토리 위아래 버튼으로 움직이는게아니라 스크롤이어야합니다. 모바일에서도 정상작동하게"
--   → ▲▼로 한 줄씩 넘기던 것을 없애고 칸들을 스크롤 틀(ScrollingFrame — 마우스 휠 · 손가락으로 밀기)에 넣었다. 오른쪽 끝에 가는 민트 막대.
--   스마트폰: 칸 위를 그냥 밀면 스크롤, 칸을 잠깐(HOLD초) 누르고 있다가 밀면 아이템을 끈다(끄는 동안은 스크롤이 서 있다). PC는 휠로 스크롤하고 끌기는 그대로.
--  사용자 2026-10-08: "지금 인벤토리 구조도 잘못되어있는데 … 품목이 고정되어있고 거기서 수량 1/8 이런식으로 표기하는게 인벤토리가 아닙니다."
--  → 가방은 탭마다 진짜 칸이다(공방 js/lune/design/items.js의 BAGPLAY — 셈은 shared/lune/sim/bag.luau):
--   · 칸에는 장비 하나 또는 소비 · 기타 아이템의 묶음(그림과 오른쪽 아래의 수)이 놓인다. 빈 칸은 비어 있고, 놓인 자리는 내가 옮기기 전까지 그대로다.
--   · 칸을 누르면 그 아이템의 상세가 창 옆의 작은 판에 뜬다(ui/itemDetail.luau) — 할 수 있는 일의 단추가 거기 있다:
--     장착 · 분해 / 사용 · 퀵슬롯 · 버리기 · 나누기 / (창고지기 앞) 맡기기 · (상점 앞) 팔기 · (대장장이의 강화 창) 강화.
--     "장비 탭에서 각각의 장비를 선택하면 … 작은모달이 떠서 아이템 스펙이 나와야합니다. 인벤토리에서 선택도 마찬가지입니다. 기타아이템, 소비아이템 모두 마찬가지입니다."
--   · 칸의 것을 끌어 다른 칸에 놓으면 옮겨진다(다른 것이 있으면 자리를 바꾸고, 같은 묶음이면 합친다). 소비 아이템은 끌어 퀵슬롯(스마트폰: 칸 단추)에 놓는다.
--   · 끌어서 창고 창에 놓으면 맡겨지고(놓은 칸에 — 묶음은 전부), 상점 창에 놓으면 팔지 묻는다
--     (사용자 2026-10-08: "소비, 기타아이템도 창고에 맡길수있어야하고, 상점에 팔기 가능해야하고 묶음나누기 가능해야하고 창고에 드래그앤 드랍으로 맡기기가능해야합니다").
--   · 같은 칸을 두 번 누르면 장비는 장착, 소비 아이템은 사용. 「정렬」은 그 탭을 앞에서부터 채운다.
--  달돈 · 달가루 · 정수는 칸을 차지하지 않는다 — 창 아래에 그림과 숫자로(공방 「돈 · 상점」 탭의 가방 규칙).
--  PC · 스마트폰이 같은 창이다: 누르기 = 톡, 끌기 = 누른 채 움직이기, 두 번 누르기 = 톡톡.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local Items = require(lune.sim.items)
local Bag = require(lune.sim.bag)
local Format = require(lune.ui.format)
local ItemInfo = require(lune.ui.itemInfo)
local Layout = require(lune.ui.layout) -- 치수(자동 검사가 같은 값을 본다)
local WORDS = require(lune.data["ui.generated"]).words -- 낱말(장착 · 정렬 …) — 공방에서 정한 것
local Stage = require(script.Parent.Parent.stage)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)
local ItemDetail = require(script.Parent.itemDetail)
local Windows = require(script.Parent.windows)
local CountBox = require(script.Parent.countBox) -- 수량 창(2026-10-21)
local CountPick = require(lune.ui.countPick)
local BMW = require(lune.data["bm.generated"]).shop.words -- 캐시 탭의 글(2026-10-21)
local BM_QTY = (require(lune.data["bm.generated"]).rules.qty or {}).max or 100 -- 한 번에 여는 · 선물하는 가장 많은 수(2026-12-14 S753 — 공방 bm.js BM_RULES.qty)
local Titles = require(lune.sim.titles) -- 칭호 탭(2026-12-05)
local TitleList = require(script.Parent.titleList)
local Guide = require(script.Parent.Parent.guide) -- (창 위의 한 줄 알림 — 2026-12-27 S868)
local GearPick = require(script.Parent.gearPick) -- 윤슬 조각을 들고 장비를 누른다(2026-12-16 S786 — 메이플 환생의 불꽃처럼)

local C = Ui.COLOR
local D = Items.data
local BAG = Layout.BAG
local COLS, ROWS = BAG.cols, BAG.rows
local GRID_Y = BAG.gridY -- 칸들의 윗줄
local KEYS = table.clone(D.BAG.keys) -- 탭의 이름표("gear" · "use" · "etc") + 넷째 "cash"(아래)
-- 캐시 탭(2026-10-21 사용자 "인벤토리 가방에 캐시 탭을 넣던지 방법을 고안해서 펫을꺼내거나 넣는것, 라이딩을 타거나 내리는것 다 가능해야하고"):
--  계정이 가진 펫 · 탈것이 칸에 놓인다(가방의 칸을 차지하지 않는다 — 서버의 상점 상태 Cash.view의 pets · mounts). 꺼내 둔 펫 · 타는 탈것은 칸의 오른쪽 아래에 민트 점.
--  누르면 상세 판에 「꺼내기 · 넣기」 / 「타기 · 내리기」 · 「퀵슬롯」 · 두 번 누르면 바로 · 끌어서 퀵슬롯에 놓으면 그 키로(boot의 state.togglePet · toggleRide)
table.insert(KEYS, "cash")
-- 칭호 탭(2026-12-05 사용자 "칭호를 가방에 칭호탭을 만들고 거기에 칭호를 아이템처럼 장착하는식으로 하고 계정내에서 캐릭터들 자유롭게 이동할수있게하자"):
--  이 캐릭터가 가진 칭호(「나」의 titles)가 이름의 줄로(ui/titleList.luau — 가방의 칸을 차지하지 않는다). 누르면 상세 판에 「장착 · 해제」 · (창고지기 앞) 「맡기기」 · 두 번 누르면 장착 · 해제
table.insert(KEYS, "title")
local TABNAMES = table.clone(D.BAG.tabs)
table.insert(TABNAMES, BMW.bagTab)
table.insert(TABNAMES, Titles.WORDS.tab)
local DOUBLE = 0.4 -- 이 안에 같은 칸을 다시 누르면 두 번 누른 것(초)
local HOLD = 0.3 -- 스마트폰: 칸을 이만큼(초) 누르고 있다가 밀어야 아이템을 끈다(그 전에 밀면 스크롤)
local BAR = 3 -- 스크롤 막대의 두께(화면 틀의 점 — 칸의 오른쪽 끝에 겹친다)

local BagWindow = { side = "right" } -- 가방은 늘 오른쪽에 뜬다(같이 열린 창은 왼쪽으로 간다)

-- 윤슬 조각(2026-11-07 — 장비 추가 옵션의 재설정 · 공방 items.js EXTRA): 장비 상세의 단추 둘 — 「옵션 재설정」(조각이 있을 때 · 부서진 것은 안 된다) · 「확률 보기」(늘 — 로블록스 규정: 쓰기 전에 확률을 본다)
BagWindow.TOOL = Items.EXTRA.reroll and Items.EXTRA.reroll.id or nil
-- 윤슬 조각인가(교환 가능한 것 · 이벤트로 받은 교환 불가 쌍둥이 — 2026-12-24 S855)
function BagWindow.isTool(id: any): boolean
	return BagWindow.TOOL ~= nil and typeof(id) == "string" and table.find(Items.useOrder(BagWindow.TOOL), id) ~= nil
end
function BagWindow.rerollButtons(bag, it, button, onReroll: () -> ())
	local EW = Items.EXTRA.words
	if not EW or not BagWindow.TOOL then
		return
	end
	local have = Bag.countUse(bag, BagWindow.TOOL) -- (이벤트로 받은 교환 불가 조각까지 — 2026-12-24 S855)
	if have > 0 and not it.broken then
		button(EW.reroll, function() -- 큐브 창(2026-11-10 — 메이플 큐브처럼 BEFORE · AFTER를 고른다 · 그 전: 묻고 바로 바꿨다)
			local _ = onReroll
			Windows.open("cube", it.id)
		end)
	end
	button(EW.odds, function()
		Windows.open("odds", "reroll:" .. it.stage .. ":" .. tostring(it.slot)) -- (부위 — 무기에만 나오는 보스 공격 시 데미지, S784)
	end)
end
-- 「140제 17성 확정 강화권」(2026-11-24 — 공방 items.js STAR_TICKETS · sim/items.luau Items.ticketFor): 장비 상세의 단추 「17성 강화권」 —
--  그 장비에 쓰는 강화권을 가졌고 · 쓸 수 있을 때만(단계가 같다 · 17성보다 낮다 · 부서지지 않았다) 보인다. 누르면 한 번 묻는다(onAsk)
function BagWindow.ticketOf(bag, it)
	local t = Items.TICKETS and Items.ticketFor(it)
	if t and Bag.countIn(bag, t.id) > 0 and Items.ticketWhy(it, t) == nil then
		return t
	end
	return nil
end
function BagWindow.ticketButton(bag, it, button, onAsk: () -> ())
	local t = BagWindow.ticketOf(bag, it)
	if t then
		button((string.gsub(Items.TICKETS.words.use, "{n}", tostring(t.star))), onAsk)
	end
end
-- 추가 옵션을 한 줄 글로(상세를 다시 그릴지 견준다)
function BagWindow.exKey(it): string
	local parts = {}
	for _, e in (it.ex or {}) do
		table.insert(parts, e.k .. e.v)
	end
	return table.concat(parts, ",")
end
BagWindow.COLS, BagWindow.ROWS = COLS, ROWS

function BagWindow.size(): (number, number)
	return Layout.bagBody(Stage.ratio)
end

-- 지금 끼고 있는 같은 스킬의 젬: 바꿀 칸(그것이 더 낮을 때만 — 아니면 nil) · 그 젬(가장 높은 것 — 없으면 nil)
function BagWindow.gemTwin(bag, it): (number?, any)
	local best, at = nil, nil
	for i, g in (bag and bag.gems) or {} do
		if g and g.g == it.g and g.who == it.who and (best == nil or g.lv > best.lv) then
			best, at = g, i
		end
	end
	return if best and best.lv < it.lv then at else nil, best
end
function BagWindow.gemTwinKey(bag, it): string
	local at, g = BagWindow.gemTwin(bag, it)
	return if g then ("%s:%d"):format(tostring(at), g.lv) else "-"
end
-- 가방을 늘리는 단추의 글
BagWindow.GROW_SURE, BagWindow.GROW_WAIT = "한 번 더 눌러 확인", 3
function BagWindow.growText(cost: number): string
	return ("+%d칸 %s"):format(D.BAG.step, Format.short(cost))
end

-- 그 장비를 지금 낄 수 있는가(화면의 단추를 켜고 끄는 데 쓴다 — 서버가 다시 본다)
function BagWindow.canWear(me, it): boolean
	if Items.isGem(it) then
		return false -- (룬은 장비 칸에 끼지 않는다 — 두 번 누르면 룬 칸에: 아래 quickAct · 2026-12-16 S792)
	end
	local cls = Items.classOf(it) -- 무기 · 보스 주화의 방어구(2026-11-05 — 그 직업만)
	return not it.broken and (cls == nil or cls == me.class) and me.level >= Items.needLevel(it)
end

-- 여러 개 분해의 「모두」 · 여러 개 판매의 등급 단추가 고르지 않는 것(2026-12-27 S868): 강화한 것(★) · 잠근 것 · 젬 · 지금보다 좋은 것(▲) ·
--  이름 있는 장비(보스 전리품 · 주화 장비) · 레벨이 되면 낄 내 직업의 장비. 전에는 뒤의 둘도 골라져, 몇 레벨 뒤에 쓰려고 모아 둔 장비와 보스 장비가 한꺼번에 사라질 수 있었다(하나씩 누르면 고를 수 있다)
function BagWindow.bulkKeep(me, bag, it): boolean
	if (it.star or 0) > 0 or it.lock or Items.isGem(it) or it.u ~= nil then
		return true
	end
	local cls = Items.classOf(it)
	if not it.broken and (cls == nil or cls == me.class) and me.level < Items.needLevel(it) then
		return true
	end
	return BagWindow.better(me, bag, it)
end
-- 고른 것 안에 든 아까운 것(묻는 글 위에 붉은 줄로): 강화한 장비 · 이름 있는 장비의 수
function BagWindow.bulkWarn(bag, picked): { any }
	local star, named = 0, 0
	for i = 1, bag.size do
		local it = bag.gear[i]
		if it and picked[it.id] then
			if (it.star or 0) > 0 then
				star += 1
			end
			if it.u ~= nil then
				named += 1
			end
		end
	end
	local out = {}
	if star > 0 then
		table.insert(out, { Format.fill(WORDS.bulkStar, { n = star }), "red" })
	end
	if named > 0 then
		table.insert(out, { Format.fill(WORDS.bulkNamed, { n = named }), "red" })
	end
	return out
end

-- 지금 낀 것보다 좋은 장비인가(2026-10-18 — 칸의 왼쪽 위에 초록 ▲): 장착할 수 있고, 장착하면 전투력이 오른다(상세 판의 「장착하면 전투력 +n」과 같은 셈)
function BagWindow.better(me, bag, it): boolean
	if not it or it.item or typeof(it.stage) ~= "number" or typeof(it.q) ~= "number" or typeof(it.star) ~= "number" or not BagWindow.canWear(me, it) then
		return false -- (장비의 꼴이 다 갖춰지지 않은 것 — 셈하지 않는다)
	end
	return ItemInfo.wearDiff(it, (bag.equip or {})[it.slot], me.spec or ItemInfo.refSpec(me.level or 1), me.class, if me.spec then bag.equip else nil) > 0 -- (장착한 것의 표가 없으면 빈 몸으로 셈한다 · 세트 효과의 몫 — 2026-12-10 S708)
end

-- 그림과 숫자(달돈 · 달가루 · 정수). (x, y) = 그림의 왼쪽 위 — 숫자는 그 오른쪽에
local function purse(parent: Instance, icon: string, x: number, y: number, w: number)
	Ui.smallIcon(parent, icon, x, y)
	return Ui.text(parent, "", x + 21, y + 4, w - 21)
end
BagWindow.purse = purse

-- 마우스를 올린 칸의 정보를 띄우는가(셈만 — 시험이 본다 · 장비 창도 쓴다): 칸에 것이 있고 · 고른 것 · 여러 개 분해가 없고 · 다른 창(owner가 아닌 것)의 상세가 떠 있지 않고 ·
--  캐시 탭이 아니고 · 끌지 않고 · 마우스(손가락 아님)
function BagWindow.canPeek(has: boolean, selected: boolean, bulkOn: boolean, detailOwner: string?, owner: string, tabKey: string, dragging: boolean, touch: boolean): boolean
	-- (칭호 탭도 아니다 — 2026-12-10 대시보드 오류 「bagWindow:942: attempt to index nil with number」: 칭호 탭(12-05)은 가방의 칸 목록이 없어 bag.title이 없다)
	return has and not selected and not bulkOn and (detailOwner == nil or detailOwner == owner) and tabKey ~= "cash" and tabKey ~= "title" and not dragging and not touch
end

BagWindow.onOpen = nil :: (() -> ())? -- 창을 열었다(boot — 새로 들어온 더 좋은 장비를 본 것으로 적고 가방 단추의 점을 끈다: 2026-12-02)
function BagWindow.build(body: Frame, ctx, w: number, _h: number)
	if BagWindow.onOpen then
		task.defer(BagWindow.onOpen)
	end
	local ui = ctx.ui
	local S = ItemCell.size()
	local tab = 1
	local sel = nil :: { tab: string, slot: number, id: any }? -- 고른 칸(id = 장비의 번호 · 묶음의 이름표 — 칸의 것이 바뀌면 고른 것을 푼다)
	local ask = nil :: { kind: string, n: number? }? -- 수를 고르는 중(버리기 · 맡기기 · 팔기 · 나누기 — 장비 팔기는 n 없이 묻기만)
	-- 여러 개 분해(2026-10-22 사용자: "장비 분해를 한번에 여러개 할수있게 해달라" — 공방 시험 탭의 luneTab.js bulkSpec과 같다): 장비 탭 아래 「분해」로 켠다 →
	--  칸을 누르면 고름 · 풂(bulk[장비 번호]) → 옆 판에 고른 수 · 받는 달가루 · [분해] [모두] [취소] → [분해]는 한 번 더 묻는다(bulkAsk) → 서버가 한꺼번에(Bag.dismantleMany)
	local bulk = nil :: { [any]: boolean }?
	local bulkAsk = false
	-- 여러 개 판매(2026-10-23 사용자: "인벤토리에서 모두판매할때 등급에 따라 판매할수있게해줘 낡은만 팔거나, 허름한만 팔거나, 빼어난만 팔거나" — 공방 탭의 bulkSellSpec과 같다):
	--  잡화 상인의 상점 창이 옆에 있으면(ui.service == "shop") 「분해」 자리가 「판매」 → 칸 · 등급 단추(그 등급의 장비를 모두 고름 · 다시 누르면 풂 · ★는 빼고) → [판매]는 한 번 더 묻는다 → 서버 Bag.sellMany
	local bulkMode = "dismantle" -- "dismantle" · "sell"(켤 때 정한다 — 상점 창이 닫히면 판매는 꺼진다)
	local hot: number? = nil -- 끌던 것을 놓을 칸
	-- 마우스를 올린 칸(2026-11-13 사용자 "pc 버전의 ux 를 개선" — 메이플 PC처럼 칸에 마우스를 올리면 누르지 않아도 그 아이템의 정보가 뜬다):
	--  아무것도 고르지 않았을 때만(고른 것 · 여러 개 분해 · 다른 창의 상세가 먼저) · 할 일 단추 없이 정보만 · 벗어나면 닫힌다 · 누르면 지금처럼 고른다(단추가 붙는다). 손가락은 아니다(폰은 누를 때도 MouseEnter가 온다)
	local peek = nil :: { tab: string, slot: number }?
	local lastClick = { slot = 0, t = 0 }
	local dragEnd = 0 -- 마지막으로 끌기를 끝낸 때(그 직후에 오는 "눌렀다"는 끌기의 끝이지 누른 것이 아니다)
	local view = {}
	local gridRoot: ScrollingFrame -- 칸들의 스크롤 틀(아래에서 만든다 — 탭 단추가 맨 위로 되돌린다)

	local function key(): string
		return KEYS[tab]
	end
	local function unselect()
		sel, ask = nil, nil
	end
	-- 캐시 탭의 칸들: 가진 펫(산 차례) → 가진 탈것 · on = 꺼내 둔 펫 / 타는 탈것(서버의 상점 상태 — 없으면 빈 탭)
	local function cashList()
		local v = ctx.cash and ctx.cash()
		local out = {}
		if not v then
			return out
		end
		local myPets, myRide = ctx.myPets and ctx.myPets(), ctx.myRide and ctx.myRide()
		for _, id in v.pets or {} do
			local outN = 0 -- 꺼내 둔 그 펫의 수(같은 펫을 여럿 가졌으면 여럿 — 2026-11-10)
			for _, k in myPets or v.petsOut or { v.petOut } do
				if k == id then
					outN += 1
				end
			end
			table.insert(out, { ride = id, kind = "pet", on = outN > 0, out = outN }) -- 꺼내 둔 펫들(셋까지 — 2026-10-30)
		end
		for _, id in v.mounts or {} do
			table.insert(out, { ride = id, kind = "mount", on = myRide == id })
		end
		local mySkin = if ctx.mySkin then ctx.mySkin() else v.wskin
		for _, id in v.wskins or {} do
			table.insert(out, { ride = id, kind = "wskin", on = (mySkin or v.wskin) == id }) -- 캐시 무기(2026-10-23)
		end
		local myH = if ctx.myHorn then ctx.myHorn() else v.horn
		for _, id in v.horns or {} do
			table.insert(out, { ride = id, kind = "horn", on = (myH or v.horn) == id }) -- 뿔 염색(2026-12-30 S914 염색 뽑기 상자)
		end
		local myD = if ctx.myDskin then ctx.myDskin() else v.dskin
		for _, id in v.dskins or {} do
			table.insert(out, { ride = id, kind = "dskin", on = (myD or v.dskin) == id }) -- 데미지 스킨(2026-10-29 — 할로윈)
		end
		local myB = if ctx.myBubble then ctx.myBubble() else v.bubble
		for _, id in v.bubbles or {} do
			table.insert(out, { ride = id, kind = "bubble", on = (myB or v.bubble) == id }) -- 말풍선 꾸밈(2026-11-07)
		end
		local myN = if ctx.myNtag then ctx.myNtag() else v.ntag
		for _, id in v.ntags or {} do
			table.insert(out, { ride = id, kind = "ntag", on = (myN or v.ntag) == id }) -- 이름표 테두리(2026-11-10)
		end
		local myC = ctx.myChair and ctx.myChair()
		for _, id in v.chairs or {} do
			table.insert(out, { ride = id, kind = "chair", on = myC == id }) -- 의자(2026-12-18 S799): on = 지금 펴 두고 앉아 있는 것
		end
		for _, e in out do
			e.n = 1 + ((typeof(v.extra) == "table" and v.extra[e.ride]) or 0) -- 가진 수(뽑기에서 가진 것이 나오면 하나 더 — 2026-11-10 · 칸의 「×n」)
		end
		return out
	end
	-- 모든 창을 다시 그린다(상세 판은 하나뿐이라, 여기서 고르면 다른 창이 고른 것은 풀린다)
	local function redraw()
		Windows.refresh(ctx.me())
	end
	local function choose(tabKey: string, slot: number, it)
		sel = { tab = tabKey, slot = slot, id = if it.ride then it.ride elseif it.item then it.item else it.id }
		ask = nil
		ui.detail = "bag"
	end
	-- 윤슬 조각을 든다(2026-12-16 S786 사용자 "윤슬조각 사용 ui가 메이플스토리 환생의 불꽃 사용처럼 되어야해"): 고른 것 · 올린 것 · 여러 개 분해를 풀고 「장비」 탭으로 →
	--  상세 판에 안내와 「취소」 · 장비(가방 · 장비 창)를 누르면 그 장비의 옵션 재설정 창(gearPick.luau)
	function view.startPick()
		if not BagWindow.TOOL then
			return
		end
		unselect()
		peek = nil
		bulk, bulkAsk = nil, false
		local g = table.find(KEYS, "gear")
		if g and tab ~= g then
			tab = g
			gridRoot.CanvasPosition = Vector2.zero
		end
		ui.detail = "bag"
		GearPick.start(BagWindow.TOOL)
		redraw()
	end
	local unlisten = GearPick.listen(redraw) -- (들고 · 그만두면 다시 그린다 — 장비 창 · Esc · 오른쪽 클릭에서 그만두어도)

	local tabs = {}
	local tx = 0
	for i, name in TABNAMES do
		tabs[i] = Ui.tab(body, name, tx, 0, function()
			if tab ~= i then
				tab = i
				unselect()
				GearPick.stop() -- (윤슬 조각을 들고 다른 탭으로 — 그만둔다)
				bulk, bulkAsk = nil, false -- 여러 개 분해는 장비 탭에서만
				gridRoot.CanvasPosition = Vector2.zero -- 다른 탭은 맨 위부터
				if KEYS[i] == "cash" and not (ctx.cash and ctx.cash()) and ctx.cashFetch then
					ctx.cashFetch() -- 가진 펫 · 탈것을 서버에 묻는다(받으면 다시 그린다)
				end
				redraw()
			end
		end)
		-- 노란 점(2026-10-31 사용자 "세부ui에서는 노란점 표시가 없어서"): 이 탭이 가득 찼다 — 메뉴 단추(가방)의 점과 같은 까닭 · 같은 그림
		local dot = Ui.box(tabs[i].frame, tabs[i].width + 1, -2, 6, 6, C.ink)
		Ui.box(dot, 1, 1, 4, 4, C.gold)
		dot.ZIndex = 9
		dot.Visible = false
		tabs[i].dot = dot
		tx += tabs[i].width + 16
	end
	local count = Ui.text(body, "", w - BAG.countW, 0, BAG.countW, { align = "right", color = C.dim }) -- 찬 칸 / 가방의 칸

	-- 고른 칸의 것으로 할 수 있는 일(상세 판의 단추 · 두 번 누르기가 같이 쓴다)
	local function gemOn(it)
		-- 룬을 빈 룬 칸에(2026-12-16 S792 — 서버 Bag.gemOn) · 같은 스킬의 더 낮은 것을 끼고 있으면 그 칸과 바꾼다(2026-12-27 S868 — 전에는 다른 칸에 하나 더 끼워져 아무 효과가 없었고, 칸이 다 찼으면 장비 창에서 빼고 와야 했다)
		ctx.send("Item", "gemOn", it.id, (BagWindow.gemTwin(ctx.bag(), it)))
	end
	local function wear(it)
		ctx.send("Item", "equip", it.id)
		unselect()
	end
	local function use(entry)
		local g = Items.goods(entry.item)
		if entry.item ~= nil and BagWindow.isTool(entry.item) then
			view.startPick() -- 윤슬 조각(2026-12-16 S786 — S787부터 소비 탭): 들고 장비를 누른다(메이플 환생의 불꽃처럼)
			return
		elseif g and g.kind == "bmRename" and ctx.openRename then
			ctx.openRename() -- 이름 바꾸기 주문서: 새 이름을 적는 칸(상점 창 — 이름이 바뀔 때 서버가 주문서를 쓴다)
			return
		elseif g and (g.kind == "bmDyePoint" or g.kind == "bmDyeRobe") and ctx.openDye then
			ctx.openDye(if g.kind == "bmDyePoint" then "point" else "robe") -- 염색약: 색을 고르는 창(색이 바뀔 때 서버가 염색약을 쓴다 — 2026-10-22)
			return
		elseif g and g.kind == "bmPick" and ctx.openPick then
			ctx.openPick(g.box) -- 선택 상자: 그 상자의 것을 고르는 창(고르면 서버가 선택 상자를 쓴다 — 2026-11-10)
			return
		elseif g and g.kind == "potion" then
			local me = ctx.me()
			if me and me.hp and me.maxHp and me.hp >= me.maxHp then
				Guide.toast(WORDS.hpFull) -- (물약은 줄지 않는다 — 전에는 아무 말도 없었다: 2026-12-27 S868)
				return
			end
		end
		if g and (g.kind == "bmExp" or g.kind == "bmDrop") and ctx.sendPotion then
			ctx.sendPotion(entry.item) -- 경험치 · 드롭률 쿠폰: 퀵슬롯과 같은 길(거듭 누른 것은 한 번 — 2026-12-28 S882)
			return
		end
		ctx.send("Potion", entry.item)
	end
	-- 팔 때 묻는 것: 장비는 팔지 말지만, 묶음은 몇 개를(처음에는 전부). 팔 수 없는 것(퀘스트의 물건)은 nil
	-- 수를 정하는 일(버리기 · 나누기 · 맡기기 · 팔기)은 화면 가운데의 수량 창으로(2026-10-21 사용자: "… 수량 입력하는 모달 받아서 처리해야지 … 모든 곳에서 수량받아서 처리해" —
	--  전에는 상세 판의 「-10 -1 +1 +10」). 처음 수 = 나누기 절반 · 나머지 그 칸의 전부 · 맡기기는 창고에 들어가는 만큼까지
	local function askCount(kind: string, tabKey: string, slot: number, entry)
		local bag = ctx.bag()
		local def = Items.goods(entry.item)
		if not bag or not def then
			return
		end
		local hi = CountPick.hi(kind, entry.n)
		if kind == "store" then
			hi = math.min(hi, Bag.storeRoomInView(bag, entry.item))
		elseif kind == "dismantleGoods" then
			hi = math.max(hi, Bag.goodsFree(bag, tabKey, entry.item)) -- 분해는 같은 물건의 잠기지 않은 칸을 모두 합친 수까지(2026-12-16 S791 — 처음 수는 그대로 누른 칸의 묶음)
		end
		if hi < 1 then
			if kind == "store" then
				ctx.send("Item", "storeIn", tabKey, slot, 1) -- 창고가 가득 찼다(서버가 까닭을 알린다)
			end
			return
		end
		CountBox.open({
			owner = "bag",
			kind = kind,
			icon = def.icon,
			name = def.name,
			hi = hi,
			n = if kind == "dismantleGoods" then math.min(entry.n, hi) else nil,
			gainEach = if kind == "sell" then def.sell else nil,
			gainDust = if kind == "dismantleGoods" then function(n: number): number
				return Items.goodsDust(entry.item, n) or 0
			end else nil, -- 물약 · 귀환 주문서의 분해: 받을 달가루(0이면 「분해」가 눌리지 않는다 — 2026-10-27)
			onYes = function(n: number)
				local action = if kind == "store" then "storeIn" else kind -- "discard" · "sell" · "split" · "dismantleGoods"
				ctx.send("Item", action, tabKey, slot, n)
				if kind == "store" and ui.storeShow then
					ui.storeShow(tabKey)
				end
				unselect()
				redraw()
			end,
		})
	end
	local function sellAsk(tabKey: string, entry)
		if tabKey == "gear" and not Items.isGem(entry) then -- (룬은 상점에 팔지 않는다 — 상세만 뜬다 · S792)
			return { kind = "sellGear" }
		end
		return nil
	end

	gridRoot = Ui.scroll(body, 0, GRID_Y, COLS * S, ROWS * S, ROWS * S, BAR) -- 칸들(늘린 가방은 위아래로 스크롤)
	gridRoot.Name = "Grid"
	-- 칭호 탭의 줄(칸들과 같은 자리 — 칭호 탭에서만 보인다): 누르면 고른다 · 두 번 누르면 장착 · 해제(서버 Title — 「」이면 뗀다)
	local titleList = TitleList.new(body, 0, GRID_Y, COLS * S, ROWS * S, function(id: string, twice: boolean)
		local me = ctx.me()
		if twice then
			ctx.send("Title", if me and me.title == id then "" else id)
			unselect()
		else
			sel = { tab = "title", slot = 0, id = id }
			ask = nil
			ui.detail = "bag"
		end
		redraw()
	end, "Titles")
	view.titleList = titleList -- (시험이 본다)
	local cells = {}
	-- 화면의 그 자리에 있는 칸(가방의 몇째 칸인가 — 없으면 nil). 끌던 것을 놓을 때 쓴다 — 스크롤 틀 밖(가려진 칸)은 아니다
	local function slotAt(at: Vector2): number?
		local bag = ctx.bag()
		if not ItemCell.over(gridRoot, at) then
			return nil
		end
		local n = ItemCell.at(cells, at)
		return if n and bag and n <= bag.size then n else nil
	end
	-- 칸의 것을 바로 쓴다(두 번 누르기 · PC 오른쪽 클릭 — 2026-11-13 사용자 "pc 버전의 ux 를 개선": 많은 PC RPG처럼 오른쪽 클릭 한 번으로 장착 · 사용):
	--  장비 = 장착(낄 수 있을 때) · 소비 = 사용(윤슬 조각은 든다 — S786 · S787) · 캐시 탭 = 꺼내기 · 넣기 / 타기 · 내리기 / 장착 · 해제 · 그 밖은 아무것도 하지 않는다
	local function quickAct(it)
		if it.ride then
			if it.kind == "pet" and ctx.togglePet then
				ctx.togglePet(it.ride)
			elseif it.kind == "mount" and ctx.toggleRide then
				ctx.toggleRide(it.ride)
			elseif it.kind == "wskin" and ctx.toggleWskin then
				ctx.toggleWskin(it.ride) -- 캐시 무기: 장착 · 해제
			elseif it.kind == "horn" and ctx.toggleHorn then
				ctx.toggleHorn(it.ride) -- 뿔 염색: 장착 · 해제(2026-12-30 S914)
			elseif it.kind == "dskin" and ctx.toggleDskin then
				ctx.toggleDskin(it.ride) -- 데미지 스킨: 장착 · 해제(2026-10-29)
			elseif it.kind == "bubble" and ctx.toggleBubble then
				ctx.toggleBubble(it.ride) -- 말풍선 꾸밈: 장착 · 해제(2026-11-07)
			elseif it.kind == "ntag" and ctx.toggleNtag then
				ctx.toggleNtag(it.ride) -- 이름표 테두리: 장착 · 해제(2026-11-10)
			elseif it.kind == "chair" and ctx.toggleChair then
				ctx.toggleChair(it.ride) -- 의자: 앉기 · 일어나기(2026-12-18 S799)
			end
			return
		end
		local me = ctx.me()
		if key() == "gear" and Items.isGem(it) then
			gemOn(it) -- 룬: 장비 창의 룬 칸에(다른 직업의 것이면 서버가 까닭을 알린다 — S792)
		elseif key() == "gear" and me and BagWindow.canWear(me, it) then
			wear(it)
		elseif key() == "use" then
			use(it)
		end
	end
	local function makeCell(i: number)
		local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
		local cell
		cell = ItemCell.new(gridRoot, col * S, row * S, function(it)
			local n = i
			local now = os.clock()
			-- 끌어서 놓은 것은 누른 것이 아니다(끌기를 끝낼 때 놓은 자리의 칸에도 "눌렀다"가 온다 — 그대로 받으면 방금 옮긴 것의 고르기가 풀린다)
			if ctx.quick.dragging() or now - dragEnd < 0.2 then
				return
			end
			if GearPick.active() then
				-- 윤슬 조각을 들고 있다(2026-12-16 S786): 장비를 누르면 그 장비의 옵션 재설정 창 · 빈 칸은 아무것도 하지 않는다
				if it and key() == "gear" and not Items.isGem(it) then -- (룬은 옵션 재설정이 없다 — 달돈의 옵션 변경 · S792)
					GearPick.take(it, Windows.open)
				end
				lastClick = { slot = 0, t = 0 } -- (그 뒤의 한 번 더 누르기가 두 번 누르기 — 장착 — 가 되지 않게)
				redraw()
				return
			end
			if bulk and key() == "gear" then
				if it and it.id ~= nil and not it.lock and not Items.isGem(it) then -- (잠긴 것은 고르지 않는다 — 2026-11-11 · 룬은 팔고 분해하지 않는다 — S792)
					bulk[it.id] = if bulk[it.id] then nil else true -- 여러 개 분해: 누르면 고름 · 풂
				end
				bulkAsk = false
				redraw()
				return
			end
			local twice = it ~= nil and lastClick.slot == n and now - lastClick.t < DOUBLE
			lastClick = { slot = if twice then 0 else n, t = now }
			if not it then
				unselect()
			elseif twice then
				quickAct(it) -- 두 번 누르기(아래 — 오른쪽 클릭과 같은 일)
			else
				choose(key(), n, it)
			end
			redraw()
		end, S)
		cells[i] = cell
		cell.frame:SetAttribute("bagSlot", i) -- (몇째 칸인가 — 디버그 AI의 손가락이 그 칸을 찾는다: client/lune/botSlots.luau)
		local right = (cell.hit :: any).MouseButton2Click -- (시험의 가짜 화면에는 없을 수 있다)
		if right then
			right:Connect(function()
				local it = cell.item
				if not it or bulk or ctx.quick.dragging() or GearPick.active() or GearPick.rightEaten() then
					return -- (윤슬 조각을 든 오른쪽 클릭 = 그만두기 — 그 칸의 것을 장착 · 사용하지 않는다)
				end
				peek = nil
				quickAct(it)
				redraw()
			end)
		end
		cell.hit.MouseEnter:Connect(function()
			if BagWindow.canPeek(cell.item ~= nil, sel ~= nil, bulk ~= nil, ui.detail or ItemDetail.pinned(), "bag", key(), ctx.quick.dragging(), UIS:GetLastInputType() == Enum.UserInputType.Touch) then
				peek = { tab = key(), slot = i }
				view.refresh()
			end
		end)
		cell.hit.MouseLeave:Connect(function()
			if peek and peek.slot == i then
				peek = nil
				view.refresh()
			end
		end)
		-- 끌기: 칸의 것을 누른 채 움직이면 그림이 따라온다(ui/quickEdit.luau가 끌기를 맡는다).
		--  가방의 다른 칸 = 옮긴다 · 퀵슬롯 = 소비 아이템을 그 칸에 놓는다 · 창고 창 = 맡긴다 · 상점 창 = 팔지 묻는다
		cell.hit.InputBegan:Connect(function(input)
			local it = cell.item
			if not it then
				return
			end
			local from, tabKey = i, key()
			local moved = false
			ctx.quick.press(if tabKey == "use" and not BagWindow.isTool(it.item) then it.item elseif tabKey == "cash" then it.ride else nil, nil, input, { -- (윤슬 조각은 퀵슬롯에 놓지 않는다 — S787)
				icon = ItemCell.icon(it),
				size = S,
				hold = HOLD, -- 스마트폰: 잠깐 누르고 있다가 밀어야 끈다(그 전에 밀면 스크롤)
				onStart = function()
					gridRoot.ScrollingEnabled = false -- 끄는 동안은 칸들이 움직이지 않는다
				end,
				onMove = function(at: Vector2)
					moved = true
					local to = slotAt(at)
					if hot ~= to then
						hot = to
						view.refresh()
					end
					if ui.storeHover then
						ui.storeHover(at, tabKey) -- 창고의 놓을 칸이 밝아진다
					end
				end,
				onDrop = function(at: Vector2): boolean
					local to = slotAt(at)
					if tabKey == "cash" then
						return to ~= nil -- 캐시 탭의 칸끼리는 옮기지 않는다(차례는 가진 차례) · 퀵슬롯에 놓는 것은 quickEdit이 한다
					end
					if to and to ~= from then
						ctx.send("Item", "move", tabKey, from, to)
						-- 화면은 바로 옮긴다(서버가 가진 가방이 곧 다시 온다 — 그때 그것으로 맞춘다). 같은 묶음끼리 합치는 것은 서버의 셈을 기다린다
						local bag = ctx.bag()
						local list = if bag then bag[tabKey] else nil
						local a = if list then list[from] else nil
						local b = if list then list[to] else nil
						local merge = tabKey ~= "gear" and a and b and a.item == b.item
						if list and a and not merge then
							list[from], list[to] = b or false, a
						end
						-- 고른 것은 고른 채로 따라간다(합쳐지는 묶음이면 푼다)
						if sel and sel.tab == tabKey and (sel.slot == from or sel.slot == to) then
							if merge then
								unselect()
							else
								sel.slot = if sel.slot == from then to else from
							end
						end
					end
					if to then
						return true -- 가방의 칸에 놓았으면 여기서 끝(퀵슬롯에는 놓지 않는다)
					end
					-- 창고 창 위에 놓았다: 맡긴다(놓은 칸에 — 묶음은 전부)
					if ui.storeDrop and ui.storeDrop(at, tabKey, from) then
						if sel and sel.tab == tabKey and sel.slot == from then
							unselect()
						end
						return true
					end
					-- 대장장이 창 위에 놓았다: 그 장비를 강화할 장비로 올린다(2026-10-15 — 사용자: "강화에 드래그앤 드랍으로 둘수가 없음")
					if tabKey == "gear" and not Items.isGem(it) and ui.forgeDrop and ui.forgeDrop(at) then -- (룬은 강화하지 않는다 — S792)
						ctx.toForge(it.id)
						return true
					end
					-- 상점 창 위에 놓았다: 그것을 고르고 팔지 묻는다(상세 판에 — 팔 수 없는 것이면 상세만 뜬다)
					if ui.shopDrop and ui.shopDrop(at) then
						choose(tabKey, from, it)
						ask = sellAsk(tabKey, it)
						if tabKey ~= "gear" and Items.goodsSell(it.item) > 0 then
							askCount("sell", tabKey, from, it) -- 묶음은 수량 창(처음 = 전부)
						end
						redraw()
						return true
					end
					return false
				end,
				onEnd = function()
					if moved then
						dragEnd = os.clock()
					end
					view.refresh() -- 스크롤을 다시 켠다(칸이 넷 줄을 넘을 때)
					if ui.storeHover then
						ui.storeHover(nil, nil)
					end
					if hot then
						hot = nil
						view.refresh()
					end
				end,
			})
		end)
	end

	for i = 1, COLS * ROWS do
		makeCell(i)
	end

	-- 창고에서 끌어 온 것을 놓는 자리(ui/shopWindow.luau의 창고가 묻는다): 가방 창 위인가 · 그 탭의 어느 칸인가.
	--  다른 탭이 열려 있었으면 그 탭으로 넘긴다(찾은 것이 보이게)
	local panel = body.Parent :: GuiObject
	ui.bagDrop = function(at: Vector2, tabKey: string): (boolean, number?)
		if not ItemCell.over(panel, at) then
			return false, nil
		end
		local slot = if tabKey == key() then slotAt(at) else nil
		if tabKey ~= key() then
			tab = table.find(KEYS, tabKey) or tab
			gridRoot.CanvasPosition = Vector2.zero
			unselect()
		end
		return true, slot
	end
	-- 창고에서 「찾기」로 찾았을 때: 가방이 그 탭을 보여 준다(찾은 것이 보이게)
	ui.bagShow = function(tabKey: string)
		if tabKey ~= key() then
			tab = table.find(KEYS, tabKey) or tab
			gridRoot.CanvasPosition = Vector2.zero
			unselect()
		end
	end
	ui.bagHover = function(at: Vector2?, tabKey: string?)
		local to = if at and tabKey == key() then slotAt(at) else nil
		if hot ~= to then
			hot = to
			view.refresh()
		end
	end

	-- 칸 아래: 「정렬」 · 「+4칸 값」, 그 아래 지갑(달돈 · 달가루 · 정수)
	local fy = GRID_Y + ROWS * S + BAG.footY
	local sort = Ui.button(body, WORDS.sort, 0, fy, BAG.sortW, function()
		ctx.send("Item", "sort", key())
		unselect()
		view.refresh()
	end)
	sort.frame.Name = "Sort"
	-- 「분해」(여러 개 분해를 켠다 · 켠 동안은 「취소」 — 장비 탭에서만)
	local bulkBtn = Ui.button(body, WORDS.dismantle, BAG.sortW + BAG.footGap, fy, BAG.bulkW, function()
		if bulk then
			bulk, bulkAsk = nil, false
		else
			bulk, bulkAsk = {}, false
			bulkMode = if ui.service == "shop" then "sell" else "dismantle"
			sel, ask = nil, nil
			ui.detail = "bag"
		end
		redraw()
	end)
	bulkBtn.frame.Name = "Bulk"
	-- (2026-11-19 검토: 한 번에 달돈 5,000 ~ 160,000이 나가는 단추가 누르자마자 됐다 — 「정렬」 곁이라 잘못 누르기 쉽다. 누르면 GROW_SURE로 바뀌고 GROW_WAIT초 안에 다시 눌러야 늘린다)
	local growArmed = -99
	local grow
	grow = Ui.button(body, "", w - BAG.growW, fy, BAG.growW, function()
		if os.clock() - growArmed < BagWindow.GROW_WAIT then
			growArmed = -99
			ctx.send("Item", "grow")
			redraw()
		else
			growArmed = os.clock()
			grow:setText(BagWindow.GROW_SURE)
			task.delay(BagWindow.GROW_WAIT + 0.1, function()
				if os.clock() - growArmed >= BagWindow.GROW_WAIT then
					redraw()
				end
			end)
		end
	end, { font = "small" })
	view.growArmed = function(): boolean -- (다시 그릴 때 단추의 글을 덮어쓰지 않게 · 시험이 본다)
		return os.clock() - growArmed < BagWindow.GROW_WAIT
	end
	grow.frame.Name = "Grow"
	Ui.line(body, 0, fy + BAG.purseY - 5, w)
	local pw = Layout.purseW(w)
	local money = purse(body, "coin", -3, fy + BAG.purseY, pw)
	local dust = purse(body, "dust", pw - 3, fy + BAG.purseY, pw)
	local essence = purse(body, "orb", pw * 2 - 3, fy + BAG.purseY, pw)

	-- 고른 것의 상세 판(창 옆)
	local function detail(bag, me)
		if GearPick.active() and (ui.detail ~= "bag" or Bag.countUse(bag, GearPick.tool :: string) <= 0) then -- (교환 불가 조각만 있어도 든다 — 2026-12-27 S868: 이벤트 · 쿠폰으로 받은 조각의 「사용」이 장비 탭으로 가기만 하고 아무 일도 하지 않았다)
			GearPick.stop() -- (다른 창이 상세 판을 가져갔다 · 들고 있던 것을 다 썼다)
		end
		if GearPick.active() then
			-- 윤슬 조각을 들고 있다(2026-12-16 S786): 상세 판 = 그 물건 · 「옵션을 재설정할 장비를 누르세요」 · 「취소」
			local EW = Items.EXTRA.words or {}
			local tool = GearPick.tool :: string
			local have = Bag.countUse(bag, tool)
			unselect()
			peek = nil
			local spec = { item = { item = tool, n = have }, buttons = {}, onClose = function()
				GearPick.stop()
			end }
			spec.info = ItemInfo.goods(tool, me, have)
			spec.info.notes = spec.info.notes or {}
			table.insert(spec.info.notes, 1, { EW.pickHint or "", "accent" })
			table.insert(spec.info.notes, 2, { EW.pickNote or "", "dim" })
			table.insert(spec.buttons, { text = WORDS.askNo, onClick = function()
				GearPick.stop()
			end })
			spec.key = table.concat({ "pick", tool, have, me.level }, "|")
			ItemDetail.show("bag", spec)
			return
		end
		if ui.detail ~= "bag" then
			unselect() -- 다른 창에서 골랐다
			bulk, bulkAsk = nil, false
		end
		if bulk and bulkMode == "sell" and ui.service ~= "shop" then
			bulk, bulkAsk = nil, false -- 상점 창이 닫혔다: 여러 개 판매를 끈다(분해로 바뀌지 않게)
		end
		if bulk and bulkMode == "sell" and key() == "gear" then
			local W = WORDS.bulkSell
			local ids, gain, first = {}, 0, nil
			local ofGrade = {} -- 등급마다 등급 단추가 고를 장비(★ 빼고)
			for i = 1, bag.size do
				local it = bag.gear[i]
				if it then
					if bulk[it.id] then
						table.insert(ids, it.id)
						gain += Items.sellPrice(it)
						first = first or it
					end
					if not BagWindow.bulkKeep(me, bag, it) then -- (잠긴 것은 등급 단추가 고르지 않는다 — 2026-11-11 · 룬은 팔지 않는다 — S792 · 좋은 것 · 이름 있는 것 · 곧 낄 것도 — 2026-12-27 S868)
						ofGrade[it.q] = ofGrade[it.q] or {}
						table.insert(ofGrade[it.q], it.id)
					end
				end
			end
			for id in bulk do
				if not table.find(ids, id) then
					bulk[id] = nil -- 가방에서 사라진 것
				end
			end
			local spec = { item = first, buttons = {}, chips = {}, onClose = function()
				bulk, bulkAsk = nil, false
				redraw()
			end }
			spec.info = { name = W.title, tone = "text", sub = W.sub, rows = { { W.picked, ("%d개"):format(#ids) }, { W.gain, "+" .. Format.short(gain), "gold" } }, notes = { { W.hint, "dim" } } }
			local grades = {}
			for q, def in Items.data.QUALITY do
				local list = ofGrade[q] or {}
				local on = #list > 0
				for _, id in list do
					on = on and bulk[id] == true
				end
				table.insert(grades, (if on then "1" else "0") .. #list)
				table.insert(spec.chips, { text = def.name, on = on, off = #list == 0, onClick = function()
					for _, id in list do
						bulk[id] = if on then nil else true -- 다 골라져 있으면 풀고, 아니면 모두 고른다
					end
					bulkAsk = false
					redraw()
				end })
			end
			if bulkAsk and #ids > 0 then
				local warn = BagWindow.bulkWarn(bag, bulk)
				spec.info.notes = if #warn > 0 then warn else spec.info.notes
				spec.ask = {
					text = Format.fill(W.ask, { n = #ids }) .. "  " .. Format.fill(WORDS.gain, { n = Format.short(gain) }),
					yes = { text = W.go, onClick = function()
						ctx.send("Item", "sellMany", ids)
						bulk, bulkAsk = {}, false -- 판 뒤에도 켜 둔다(이어서 더 고른다)
						redraw()
					end },
					no = { text = WORDS.askNo, onClick = function()
						bulkAsk = false
						redraw()
					end },
				}
			else
				bulkAsk = false
				table.insert(spec.buttons, { text = W.go, main = true, off = #ids == 0, onClick = function()
					bulkAsk = true
					redraw()
				end })
				table.insert(spec.buttons, { text = W.stop, onClick = function()
					bulk, bulkAsk = nil, false
					redraw()
				end })
			end
			spec.key = table.concat({ "bulkSell", #ids, gain, tostring(bulkAsk), table.concat(grades, ","), if first then first.id else 0 }, "|")
			ItemDetail.show("bag", spec)
			return
		end
		if bulk and key() == "gear" then
			-- 여러 개 분해의 판: 고른 장비의 수 · 받는 달가루 · [분해] [모두 · 풀기] [취소] — [분해]는 한 번 더 묻는다
			local W = WORDS.bulk
			local ids, gain, first = {}, 0, nil
			local all, allOn = 0, true -- 「모두」가 고를 것(강화하지 않았고 지금보다 좋지 않은 장비)이 다 골라졌나
			for i = 1, bag.size do
				local it = bag.gear[i]
				if it then
					if bulk[it.id] then
						table.insert(ids, it.id)
						gain += Items.dismantle(it)
						first = first or it
					end
					if not BagWindow.bulkKeep(me, bag, it) then
						all += 1
						allOn = allOn and bulk[it.id] == true
					end
				end
			end
			for id in bulk do
				if not table.find(ids, id) then
					bulk[id] = nil -- 가방에서 사라진 것(서버가 다시 보낸 가방에 없다)
				end
			end
			local spec = { item = first, buttons = {}, onClose = function()
				bulk, bulkAsk = nil, false
				redraw()
			end }
			spec.info = { name = W.title, tone = "text", sub = W.sub, rows = { { W.picked, ("%d개"):format(#ids) }, { W.gain, "+" .. Format.short(gain), "gold" } }, notes = { { W.hint, "dim" } } }
			if bulkAsk and #ids > 0 then
				local warn = BagWindow.bulkWarn(bag, bulk)
				spec.info.notes = if #warn > 0 then warn else spec.info.notes
				spec.ask = {
					text = Format.fill(W.ask, { n = #ids }) .. "  " .. Format.fill(WORDS.gainDust, { n = Format.short(gain) }),
					yes = { text = W.go, onClick = function()
						ctx.send("Item", "dismantleMany", ids)
						bulk, bulkAsk = {}, false -- 분해한 뒤에도 여러 개 분해는 켜 둔다(이어서 더 고른다)
						redraw()
					end },
					no = { text = WORDS.askNo, onClick = function()
						bulkAsk = false
						redraw()
					end },
				}
			else
				bulkAsk = false
				table.insert(spec.buttons, { text = W.go, main = true, off = #ids == 0, onClick = function()
					bulkAsk = true
					redraw()
				end })
				table.insert(spec.buttons, { text = if all > 0 and allOn then W.none else W.all, onClick = function()
					local on = not (all > 0 and allOn)
					for i = 1, bag.size do
						local it = bag.gear[i]
						if it and not BagWindow.bulkKeep(me, bag, it) then
							bulk[it.id] = if on then true else nil
						elseif it and not on then
							bulk[it.id] = nil
						end
					end
					redraw()
				end })
				table.insert(spec.buttons, { text = W.stop, onClick = function()
					bulk, bulkAsk = nil, false
					redraw()
				end })
			end
			spec.key = table.concat({ "bulk", #ids, gain, tostring(bulkAsk), tostring(all > 0 and allOn), if first then first.id else 0 }, "|")
			ItemDetail.show("bag", spec)
			return
		end
		if sel and sel.tab == "cash" then
			-- 캐시 탭의 펫 · 탈것(가진 것의 차례가 바뀌어도 이름표로 따라간다)
			local entry = nil
			for _, e in cashList() do
				if e.ride == sel.id then
					entry = e
				end
			end
			if not entry then
				unselect()
				ItemDetail.hide("bag")
				return
			end
			local prod = ctx.cashProduct and ctx.cashProduct(entry.ride)
			local isPet = entry.kind == "pet"
			local isD = entry.kind == "dskin" -- 데미지 스킨(2026-10-29): 캐시 무기처럼 장착 · 해제
			local isB = entry.kind == "bubble" -- 말풍선 꾸밈(2026-11-07): 데미지 스킨과 같다
			local isN = entry.kind == "ntag" -- 이름표 테두리(2026-11-10): 말풍선 꾸밈과 같다
			local isC = entry.kind == "chair" -- 의자(2026-12-18 S799): 앉기 · 일어나기(퀵슬롯에는 놓지 않는다 — 제가 정한 것)
			local CHD = if isC then require(lune.data["chair.generated"]) else nil
			local CQ = nil
			if CHD then
				for _, q in CHD.list do
					if q.id == entry.ride then
						CQ = q
					end
				end
				if CQ then
					prod = { name = CQ.name, line = CQ.line }
				end
			end
			local isH = entry.kind == "horn" -- 뿔 염색(2026-12-30 S914): 캐시 무기와 같다(캐릭터마다)
			local HD = require(lune.data["dye.generated"]).horns
			local boxQ = nil -- 뽑기 상자의 무기 스킨 · 염색(이름 · 한 줄 · 등급 — dye.generated)
			if isH or entry.kind == "wskin" then
				boxQ = (if isH then require(lune.sim.cash).HORN else require(lune.sim.cash).WSKIN)[entry.ride]
				if boxQ and boxQ.grade then
					prod = { name = boxQ.name, line = boxQ.line }
				else
					boxQ = nil
				end
			end
			local isSkin = entry.kind == "wskin" or isH or isD or isB or isN -- 캐시 무기(2026-10-23): 장착 · 해제(퀵슬롯에는 놓지 않는다)
			if isD then
				local q = require(lune.sim.event).dskin(entry.ride)
				prod = q and { name = q.name, line = q.line } or prod
			end
			local BUB = if isB then require(lune.sim.cash).BUBBLE[entry.ride] else nil
			if BUB then
				prod = { name = BUB.name, line = BUB.line }
			end
			local NT = if isN then require(lune.sim.cash).NTAG[entry.ride] else nil
			if NT then
				prod = { name = NT.name, line = NT.line }
			end
			local BW_ = if isB then require(lune.data["bm.generated"]).bubbles.words elseif isN then require(lune.data["bm.generated"]).nametags.words else nil -- (이름표 테두리도 같은 꼴의 글 — kind · hint)
			local spec = { item = entry, buttons = {}, onClose = function()
				unselect()
				redraw()
			end }
			spec.info = {
				name = if prod then prod.name else entry.ride,
				tone = "text",
				sub = (if (isB or isN) and BW_ then BW_.kind elseif isD then BMW.dskinKind elseif isSkin then BMW.skinKind elseif isPet then BMW.petKind else BMW.mountKind)
					.. (if (entry.n or 1) > 1 then " · " .. Format.fill(BMW.countTag or "", { n = entry.n }) else "") -- (가진 수 — 2026-11-10)
					.. (if entry.on then " · " .. (if isSkin then BMW.skinTag elseif isPet then BMW.petOutTag .. (if (entry.n or 1) > 1 then " " .. tostring(entry.out or 1) else "") else BMW.rideTag) else ""),
				rows = {},
				notes = { { if prod then prod.line or "" else "", "text" }, { if (isB or isN) and BW_ then BW_.hint elseif isD then BMW.dskinHint elseif isSkin then BMW.skinHint elseif isPet then BMW.bagHint else BMW.rideHint, "dim" } },
			}
			if boxQ then
				local grade = HD.grades[boxQ.grade]
				spec.info.sub = (if isH then HD.words.kind else HD.words.wkind) .. (if (boxQ.season or 0) > 0 then " · " .. Format.fill(HD.words.season or "", { n = boxQ.season }) else "") .. (if grade then " · " .. grade.name else "") .. (if (entry.n or 1) > 1 then " · " .. Format.fill(BMW.countTag or "", { n = entry.n }) else "") .. (if entry.on then " · " .. HD.words.tag else "")
				spec.info.notes = { { boxQ.line or "", "text" }, { if isH then HD.words.hint else HD.words.whint, "dim" } }
			end
			if entry.kind == "mount" then -- 등급이 있는 탈것(질주 탈것 상자 — 2026-12-30 S917): 「탈것 · 레전드리」
				for _, q in require(lune.data["ride.generated"]).mounts do
					local grade = q.id == entry.ride and q.grade and HD.grades[q.grade]
					if grade then
						spec.info.sub = (string.gsub(spec.info.sub, "^" .. BMW.mountKind, function() return BMW.mountKind .. " · " .. grade.name end))
					end
				end
			end
			if CHD then
				local CW = CHD.words
				local grade = CQ and CHD.grades[CQ.grade]
				spec.info.sub = CW.kind .. (if grade then " · " .. grade.name else "") .. (if (entry.n or 1) > 1 then " · " .. Format.fill(BMW.countTag or "", { n = entry.n }) else "") .. (if entry.on then " · " .. CW.sitting else "")
				spec.info.notes = { { if prod then prod.line or "" else "", "text" }, { CW.hint, "dim" } }
			end
			-- 겹침 보상(2026-11-10 — 운영자가 보낸 것 · sim/cash.luau dupfix): 이것이 나오는 상자에 남은 횟수가 있으면 안내 한 줄 + 「겹침 보상 받기」(마지막 단추)
			local fixLeft = 0
			local cv = ctx.cash and ctx.cash()
			if cv and typeof(cv.dupfix) == "table" then
				for bid, b in require(lune.sim.gacha).BOXES do
					for _, e in b.pool or {} do
						if e[1] == entry.ride and typeof(cv.dupfix[bid]) == "number" and cv.dupfix[bid] > fixLeft then
							fixLeft = cv.dupfix[bid]
						end
					end
				end
			end
			if fixLeft > 0 then
				table.insert(spec.info.notes, { Format.fill(BMW.dupfixHint or "", { n = fixLeft }), "accent" })
			end
			local manyPets = isPet and (entry.n or 1) > 1 and ctx.petOne ~= nil
			if CHD then
				-- 의자: 「앉기」(만화 액자는 대사를 적는 칸이 먼저 열린다) · 「일어나기」
				table.insert(spec.buttons, {
					text = if entry.on then CHD.words.stand else CHD.words.sit,
					main = not entry.on,
					onClick = function()
						if ctx.toggleChair then
							ctx.toggleChair(entry.ride)
						end
					end,
				})
			elseif manyPets then
				-- 같은 펫을 둘 이상 가졌다(2026-11-10): 「꺼내기 · 더 꺼내기」(가진 수까지 · 셋까지) · 「하나 넣기」 — 하나씩
				table.insert(spec.buttons, {
					text = if (entry.out or 0) > 0 then BMW.petMore else BMW.petOn,
					main = true,
					off = (entry.out or 0) >= entry.n,
					onClick = function()
						ctx.petOne(entry.ride, true)
					end,
				})
				table.insert(spec.buttons, {
					text = BMW.petLess,
					off = (entry.out or 0) <= 0,
					onClick = function()
						ctx.petOne(entry.ride, false)
					end,
				})
			else
				table.insert(spec.buttons, {
					text = if isSkin then (if entry.on then BMW.skinOff else BMW.skinOn) elseif isPet then (if entry.on then BMW.petOff else BMW.petOn) else (if entry.on then BMW.rideOff else BMW.rideOn),
					main = not entry.on,
					onClick = function()
						if isB and ctx.toggleBubble then
							ctx.toggleBubble(entry.ride)
						elseif isN and ctx.toggleNtag then
							ctx.toggleNtag(entry.ride)
						elseif isH and ctx.toggleHorn then
							ctx.toggleHorn(entry.ride)
						elseif isD and ctx.toggleDskin then
							ctx.toggleDskin(entry.ride)
						elseif isSkin and ctx.toggleWskin then
							ctx.toggleWskin(entry.ride)
						elseif isPet and ctx.togglePet then
							ctx.togglePet(entry.ride)
						elseif not isPet and ctx.toggleRide then
							ctx.toggleRide(entry.ride)
						end
					end,
				})
			end
			if not isSkin and not isC then -- (캐시 무기는 퀵슬롯에 놓지 않는다 — 한 번 장착하면 그대로 · 의자도 가방에서만)
				table.insert(spec.buttons, {
					text = WORDS.quick,
					onClick = function()
						ctx.quick.pick(entry.ride) -- 퀵슬롯이 반짝인다 — 놓을 칸을 누른다
					end,
				})
			end
			if fixLeft > 0 and ctx.dupfixUse then
				table.insert(spec.buttons, {
					text = BMW.dupfixBtn,
					main = true,
					onClick = function()
						ctx.dupfixUse(entry.ride)
					end,
				})
			end
			-- 상자 결과물(2026-11-11 — 경매장에서 사고판다): 「꺼내 팔기」 = 하나를 가방 소비 탭의 물건(bm_cos_<이름>)으로 꺼낸다 · 서버가 쓰는 중인 마지막 하나 · 가방이 찬 것을 막는다
			local cosDef = Items.goods("bm_cos_" .. tostring(entry.ride))
			if cosDef and cosDef.kind == "bmCos" and ctx.cosOut then
				table.insert(spec.info.notes, { BMW.cosHint or "", "dim" })
				table.insert(spec.buttons, {
					text = BMW.cosOut,
					onClick = function()
						ctx.cosOut(entry.ride)
					end,
				})
			end
			spec.key = table.concat({ "cash", entry.ride, tostring(entry.on), tostring(entry.out or ""), tostring(entry.n or 1), tostring(fixLeft) }, "|")
			ItemDetail.show("bag", spec)
			return
		end
		if sel and sel.tab == "title" then
			-- 칭호 탭의 칭호(2026-12-05): 이름(그 색) · 「칭호 · 장착 중」 · 어떻게 받는 칭호인가 · 안내 — 「장착」 · 「해제」 · (창고지기 앞) 「맡기기」
			local id = sel.id
			local t = Titles.def(id)
			if not t or not table.find(me.titles or {}, id) then
				unselect() -- 맡겼다 · 빠졌다
				ui.detail = nil
				ItemDetail.hide("bag")
				return
			end
			local TW = Titles.WORDS
			local worn = me.title == id
			local service = ui.service
			local spec = { item = nil, noCell = true, buttons = {}, onClose = function()
				unselect()
				redraw()
			end }
			spec.info = {
				name = t.name,
				color = Titles.tint(t, C),
				sub = TW.kind .. (if worn then " · " .. TW.worn else ""),
				rows = {},
				notes = { { t.line or "", "text" }, { TW.hint, "dim" } },
			}
			table.insert(spec.buttons, { text = if worn then WORDS.unequip else WORDS.equip, main = not worn, onClick = function()
				ctx.send("Title", if worn then "" else id)
			end })
			if service == "store" then
				table.insert(spec.buttons, { text = WORDS.toStore, onClick = function()
					ctx.send("Item", "titleIn", id)
					if ui.storeShow then
						ui.storeShow("title") -- 창고가 칭호 탭을 보여 준다(맡긴 것이 보이게)
					end
					unselect()
					redraw()
				end })
			end
			spec.key = table.concat({ "title", id, tostring(worn), service or "-" }, "|")
			ItemDetail.show("bag", spec)
			return
		end
		local entry = if sel then bag[sel.tab][sel.slot] else nil
		if sel and sel.tab == "gear" and (not entry or entry.id ~= sel.id) then
			-- 고른 장비가 다른 칸으로 갔으면(정렬 · 옮기기) 따라간다
			entry = nil
			for i = 1, bag.size do
				local it = bag.gear[i]
				if it and it.id == sel.id then
					sel.slot, entry = i, it
					break
				end
			end
		elseif sel and sel.tab ~= "gear" and entry and entry.item ~= sel.id then
			entry = nil -- 그 칸에 다른 것이 놓였다(정렬 · 옮기기)
		end
		if not sel or not entry then
			unselect()
			if ui.detail == "bag" then
				ui.detail = nil -- 고른 것이 없다: 주인 표시를 푼다(2026-11-14 — 남아 있으면 다른 창의 마우스 올림이 창을 닫을 때까지 막혔다)
			end
			-- 마우스를 올린 칸(위의 peek): 정보만(단추 없음 · 닫기 = 올린 것을 푼다)
			local pin = ItemDetail.pinned()
			local plist = if peek then bag[peek.tab] else nil -- (가방의 칸 목록이 있는 탭만 — 위 canPeek)
			local pe = if peek and plist and peek.tab == key() and ui.detail == nil and (pin == nil or pin == "bag") then plist[peek.slot] else nil
			if pe then
				local pspec = { item = pe, buttons = {}, peek = true, onClose = function()
					peek = nil
					ItemDetail.hide("bag")
				end }
				if peek.tab == "gear" then
					pspec.info = ItemInfo.gear(pe, { level = me.level, class = me.class, spec = me.spec, equip = bag.equip }, bag.equip[pe.slot], false)
					pspec.key = table.concat({ "peek", "gear", pe.id, pe.q, pe.star, me.level, BagWindow.exKey(pe), tostring(pe.lock) }, "|")
				else
					pspec.info = ItemInfo.goods(pe.item, me, Bag.countIn(bag, pe.item))
					pspec.key = table.concat({ "peek", peek.tab, peek.slot, pe.item, pe.n, me.level }, "|")
				end
				if pe.lock and pspec.info and pspec.info.notes then
					table.insert(pspec.info.notes, { WORDS.lockNote, "accent" })
				end
				ItemDetail.show("bag", pspec)
				return
			end
			peek = nil
			ItemDetail.hide("bag")
			return
		end
		peek = nil -- (고르면 올린 것은 잊는다)
		local slot, tabKey, service = sel.slot, sel.tab, ui.service
		local spec = { item = entry, buttons = {}, onClose = function()
			unselect()
			redraw()
		end }
		local function button(text: string, onClick: () -> (), main: boolean?, off: boolean?)
			table.insert(spec.buttons, { text = text, main = main, off = off, onClick = onClick })
		end
		local function stopAsk()
			ask = nil
			view.refresh()
		end
		if tabKey == "gear" and Items.isGem(entry) then
			-- 룬(S792 — 사용자 "로스트아크 보석 시스템을 가져올거야 룬이라는 이름으로 … 가방에서는 장비로 들어가고 더블클릭하면 장착되고 … 그 옵션은 달돈을 가지고 돌릴수있는거야 … 합성해서 더 높은레벨의 보석으로"):
			--  단추 = 장착(장비 창 룬 탭의 빈 칸으로) · 합성(같은 레벨 셋 → 다음 레벨) · 옵션 변경(달돈 — 묻고) · 버리기(묻고) · 맡기기(창고 앞) · 잠금. 분해 · 팔기 · 대장간은 없다
			local it = entry
			local Gem = require(lune.sim.gem)
			local GW = Gem.W
			spec.info = ItemInfo.gear(it, { level = me.level, class = me.class, spec = me.spec, equip = bag.equip }, nil, false)
			local same = 0 -- (같은 레벨 · 잠기지 않은 다른 룬의 수 — 합성 단추가 켜지는가)
			for _, o in bag.gear do
				if o and o ~= it and Items.isGem(o) and o.lv == it.lv and not o.lock then
					same += 1
				end
			end
			local cost = Gem.rerollCost(it.lv)
			local function gemAsk(text: string, yesText: string, onYes: () -> ())
				spec.ask = { text = text, yes = { text = yesText, onClick = onYes }, no = { text = WORDS.askNo, onClick = stopAsk } }
			end
			if ask and ask.kind == "gemReroll" then
				gemAsk(Format.fill(GW.rerollAsk, { money = Format.comma(cost) }), GW.reroll, function()
					ctx.send("Item", "gemReroll", it.id)
					ask = nil
					view.refresh()
				end)
			elseif ask and ask.kind == "gemDiscard" then
				gemAsk(GW.discardAsk, WORDS.discard, function()
					ctx.send("Item", "discard", "gear", slot, 1)
					unselect()
					redraw()
				end)
			else
				ask = nil
				local swap, twin = BagWindow.gemTwin(bag, it)
				if twin and spec.info and spec.info.notes then
					table.insert(spec.info.notes, 1, { Format.fill(if swap then WORDS.gemSwap else WORDS.gemUseless, { lv = twin.lv }), if swap then "accent" else "red" })
				end
				button(GW.equip, function()
					gemOn(it)
					unselect()
					redraw()
				end, true, it.who ~= me.class)
				-- 「합성」 → 룬 합성 창(2026-12-21 S820 사용자 "합성도 로스트아크 보석합성방식 … 그렇게 만들어야해" — 재료 칸 셋에 올려 합성 · 일괄 합성: ui/gemFuseWindow.luau).
				--  이 룬이 첫 재료 칸에 올라간 채 열린다(잠근 룬 · Lv.10이면 빈 칸으로). 전에는 여기서 「합성할까요?」를 묻고 같은 레벨 둘을 알아서 골랐다
				button(GW.fuse, function()
					Windows.open("gemfuse", it.id)
				end)
				button(GW.reroll, function()
					ask = { kind = "gemReroll" }
					view.refresh()
				end, nil, it.lock == true or (me.money or 0) < cost)
				button(WORDS.discard, function()
					ask = { kind = "gemDiscard" }
					view.refresh()
				end, nil, it.lock == true)
				if service == "store" then
					button(WORDS.toStore, function()
						ctx.send("Item", "storeIn", "gear", slot)
						if ui.storeShow then
							ui.storeShow("gear")
						end
						unselect()
						redraw()
					end)
				end
				button(if it.lock then WORDS.unlock else WORDS.lock, function()
					ctx.send("Item", "lock", "gear", slot, not it.lock)
				end)
			end
			if it.lock and spec.info and spec.info.notes then
				table.insert(spec.info.notes, { WORDS.lockNote, "accent" })
			end
			spec.key = table.concat({ "gem", it.id, it.lv, tostring(it.g), tostring(it.who), tostring(it.lock), me.class, me.money or 0, same, service or "-", if ask then ask.kind else "-", BagWindow.gemTwinKey(bag, it) }, "|")
		elseif tabKey == "gear" then
			local it = entry
			local worn = bag.equip[it.slot]
			local can = BagWindow.canWear(me, it)
			spec.info = ItemInfo.gear(it, { level = me.level, class = me.class, spec = me.spec, equip = bag.equip }, worn, false) -- equip = 세트 효과의 낀 수(2026-11-05)
			if ask and ask.kind == "sellGear" then
				spec.ask = ItemDetail.ask("sellGear", nil, 1, 1, {
					gain = function()
						return Items.sellPrice(it)
					end,
					yes = function()
						ctx.send("Item", "sell", "gear", slot)
						unselect()
						redraw()
					end,
					no = stopAsk,
				})
			elseif ask and ask.kind == "reroll" then
				-- 윤슬 조각(2026-11-07 — 추가 옵션을 다시 굴린다): 「윤슬 조각 1개로 추가 옵션을 다시 굴릴까요?」 · 재설정 · 취소 → 서버가 굴려 상세가 새 옵션으로 다시 그려진다
				spec.ask = ItemDetail.ask("reroll", nil, 1, 1, {
					yes = function()
						ctx.send("Item", "reroll", it.id)
						ask = nil
						view.refresh()
					end,
					no = stopAsk,
				})
			elseif ask and ask.kind == "starTicket" then
				-- 17성 강화권(2026-11-24): 「강화권 1장을 써서 17성으로 만들까요?」 · 사용 · 취소 → 서버가 별을 올린다
				spec.ask = ItemDetail.ask("starTicket", nil, 1, 1, {
					yes = function()
						ctx.send("Item", "starTicket", it.id)
						ask = nil
						view.refresh()
					end,
					no = stopAsk,
				})
			elseif ask and ask.kind == "dismantle" then
				-- 분해도 한 번 묻는다(2026-10-18 — 전에는 누르면 바로 사라졌다): 「이 장비를 분해할까요?  달가루 +n」 · 분해 · 취소
				spec.ask = ItemDetail.ask("dismantle", nil, 1, 1, {
					gain = function()
						return Items.dismantle(it)
					end,
					gainWord = "gainDust",
					yes = function()
						ctx.send("Item", "dismantle", it.id)
						unselect()
						redraw()
					end,
					no = stopAsk,
				})
			else
				ask = nil
				button(WORDS.equip, function()
					wear(it)
					redraw()
				end, true, not can)
				button(WORDS.dismantle, function()
					ask = { kind = "dismantle" }
					view.refresh()
				end, nil, it.lock == true) -- (잠긴 것은 꺼진다 — 2026-11-11 아이템 잠금)
				BagWindow.rerollButtons(bag, it, button, function()
					ask = { kind = "reroll" }
					view.refresh()
				end)
				BagWindow.ticketButton(bag, it, button, function()
					ask = { kind = "starTicket" }
					view.refresh()
				end)
				if service == "store" then
					button(WORDS.toStore, function()
						ctx.send("Item", "storeIn", "gear", slot)
						if ui.storeShow then
							ui.storeShow("gear") -- 창고가 그 탭을 보여 준다(맡긴 것이 보이게)
						end
						unselect()
						redraw()
					end)
				elseif service == "forge" then
					button(WORDS.toForge, function()
						ctx.toForge(it.id)
					end)
				elseif service == "shop" then
					button(WORDS.sell, function()
						ask = { kind = "sellGear" }
						view.refresh()
					end, nil, it.lock == true)
				end
				-- 아이템 잠금(2026-11-11 사용자: "아이템 잠금기능 만들어줘 잠근거는 판매, 분해 이런거 적용안되게"): 잠그면 분해 · 팔기 · 경매장 · 여러 개 분해 · 판매에서 빠진다
				button(if it.lock then WORDS.unlock else WORDS.lock, function()
					ctx.send("Item", "lock", "gear", slot, not it.lock)
				end)
			end
			if it.lock and spec.info and spec.info.notes then
				table.insert(spec.info.notes, { WORDS.lockNote, "accent" })
			end
			spec.key = table.concat({ "gear", it.id, it.q, it.star, tostring(it.broken), me.level, if worn then worn.id else 0, if worn then worn.star else 0, service or "-", tostring(can), if ask then ask.kind else "-", BagWindow.exKey(it), Bag.countUse(bag, BagWindow.TOOL or ""), tostring(BagWindow.ticketOf(bag, it) ~= nil), tostring(it.lock) }, "|") -- (추가 옵션 · 가진 윤슬 조각이 바뀌면 다시 그린다 — 2026-11-07)
		else
			local def = Items.goods(entry.item)
			local have = Bag.countIn(bag, entry.item)
			spec.info = ItemInfo.goods(entry.item, me, have)
			ask = nil -- (묶음의 수는 수량 창이 정한다 — 위의 askCount)
			if not ask then
				if tabKey == "use" then
					button(WORDS.use, function()
						use(entry) -- (윤슬 조각 = 든다 — S786 · S787)
					end, true, def.lv ~= false and me.level < def.lv)
					if not BagWindow.isTool(entry.item) then -- (윤슬 조각은 퀵슬롯에 놓지 않는다 — 들고 장비를 눌러야 쓰인다 · S787)
						button(WORDS.quick, function()
							ctx.quick.pick(entry.item) -- 퀵슬롯(스마트폰: 칸 단추)이 반짝인다 — 놓을 칸을 누른다
						end)
					end
					if def.kind == "bmCos" and ctx.openGiftItem then
						-- 꺼낸 상자 결과물의 선물 (2026-11-11 사용자: "꺼내팔기 한다음에 경매장에 거래가능하게만들면된다 선물하기도 가능하게"): 닉네임을 적는 창(상점 창의 giftItem 모습)
						--  (2026-12-14 S753 사용자 "수량입력해서 선물할수있고": 2개 이상 가졌으면 먼저 수량 창 → 그 수로)
						button(BMW.giftItem, function()
							if have >= 2 then
								CountBox.open({ owner = "bag", kind = "giftItem", icon = def.icon, name = def.name, hi = math.min(have, BM_QTY), n = 1, onYes = function(n: number)
									ctx.openGiftItem(entry.item, n)
								end })
							else
								ctx.openGiftItem(entry.item)
							end
						end)
					end
					if def.kind == "bmBox" and have >= 2 and ctx.openBoxes then
						-- 안 연 상자 여러 개를 한 번에(2026-12-14 S753 사용자 "여러개한번에깔수있고"): 수량 창(처음 = 가진 수 · BM_QTY까지) → 서버가 열고 저장 → 한 화면에 나온 것들
						button(BMW.openMany, function()
							CountBox.open({ owner = "bag", kind = "openBox", icon = def.icon, name = def.name, hi = math.min(have, BM_QTY), onYes = function(n: number)
								ctx.openBoxes(entry.item, n)
								unselect()
								redraw()
							end })
						end)
					end
				end
				if (def.kind == "bmMoney" or def.kind == "bmDust") and have >= 2 then
					-- 달돈 주머니 · 달가루 상자를 여러 개 한 번에(2026-12-27 S868 — 상점은 100개까지 한 번에 파는데 쓰기는 하나씩이었다): 수량 창 → 서버 useMany
					button(WORDS.useMany, function()
						CountBox.open({ owner = "bag", kind = "useMany", icon = def.icon, name = def.name, hi = math.min(have, BM_QTY), onYes = function(n: number)
							ctx.send("Item", "useMany", entry.item, n)
							unselect()
							redraw()
						end })
					end)
				end
				if Items.goodsDust(entry.item, 1) ~= nil then
					-- 물약 · 귀환 주문서: 분해하면 소량의 달가루(2026-10-27 사용자 "포션이랑 마을귀환주문서 분해할수있게하고 분해하면 소량의 달가루 주는형식으로")
					button(WORDS.dismantle, function()
						askCount("dismantleGoods", tabKey, slot, entry) -- 처음에는 그 칸의 묶음 전부
					end, nil, entry.lock == true)
				end
				button(WORDS.discard, function()
					askCount("discard", tabKey, slot, entry) -- 처음에는 그 칸의 묶음 전부
				end, nil, entry.lock == true)
				if entry.n > 1 then
					button(WORDS.split, function()
						askCount("split", tabKey, slot, entry) -- 처음에는 절반
					end)
				end
				if service == "store" and def.kind ~= "quest" then -- 퀘스트 물건은 맡길 수 없다(sim/bag.luau의 storeIn)
					button(WORDS.toStore, function()
						if entry.n == 1 then
							ctx.send("Item", "storeIn", tabKey, slot, 1)
							if ui.storeShow then
								ui.storeShow(tabKey)
							end
							unselect()
							redraw()
						else
							askCount("store", tabKey, slot, entry) -- 처음에는 그 칸의 묶음 전부
						end
					end)
				elseif service == "shop" and def.sell > 0 then
					button(WORDS.sell, function()
						askCount("sell", tabKey, slot, entry)
					end, nil, entry.lock == true)
				end
				-- 아이템 잠금(2026-11-11): 이 칸의 묶음을 잠그고 푼다
				button(if entry.lock then WORDS.unlock else WORDS.lock, function()
					ctx.send("Item", "lock", tabKey, slot, not entry.lock)
				end)
				if entry.lock and spec.info and spec.info.notes then
					table.insert(spec.info.notes, { WORDS.lockNote, "accent" })
				end
			end
			spec.key = table.concat({ tabKey, slot, entry.item, entry.n, have, me.level, service or "-", tostring(entry.lock) }, "|") -- (lock — 2026-12-27 S868: 잠가도 단추가 「잠금」인 채라 풀 수 없었고, 분해 · 버리기도 눌리는 것처럼 보였다)
		end
		ItemDetail.show("bag", spec)
	end

	local cashEmpty = nil -- 캐시 탭이 비었을 때의 글(칸들의 가운데 — 2026-12-27 S868: 전에는 오른쪽 위 70점 칸에 적어 「가진 펫 · 탈…」로 잘렸다)
	function view.refresh()
		local bag, me = ctx.bag(), ctx.me()
		if not bag or not me then
			return
		end
		if cashEmpty then
			cashEmpty:show(false)
		end
		local full = Bag.fullTabs(bag)
		for i, button in tabs do
			button:setOn(i == tab)
			if button.dot then
				button.dot.Visible = table.find(full, KEYS[i]) ~= nil -- 가득 찬 탭
			end
		end
		gridRoot.Visible = key() ~= "title"
		titleList:show(key() == "title")
		if key() == "title" then
			-- 칭호 탭(2026-12-05): 가진 칭호의 줄 · 위 오른쪽에 가진 수 / 가질 수 있는 수(정렬 · 늘리기 · 분해 없음)
			local own = me.titles or {}
			count:set(("%d / %d"):format(#own, Titles.MAX))
			detail(bag, me)
			titleList:set(own, me.title or nil, if sel and sel.tab == "title" then sel.id else nil, Titles.WORDS.empty)
			grow.frame.Visible = false
			sort.frame.Visible = false
			bulkBtn.frame.Visible = false
			money:set(Format.short(me.money))
			dust:set(Format.short(bag.dust))
			essence:set(Format.short(bag.essence))
			return
		end
		if key() == "cash" then
			-- 캐시 탭: 가진 펫 · 탈것 · 캐시 무기 · 데미지 스킨 · 말풍선 · 이름표 테두리(정렬 · 늘리기 없음). 비었으면 안내
			--  가진 것이 한 화면(COLS x ROWS)을 넘으면 칸을 더 만들고 밀어서 본다(2026-11-10 사용자 "캐시칸이 적어서 그냥 템 증발해버리는데" — 전에는 스물네 번째 뒤의 것이 그려지지 않아
			--   계정에는 있는데 가방에서 보이지 않고 낄 수도 없었다)
			local own = cashList()
			local rowsC = math.max(ROWS, math.ceil(#own / COLS))
			for i = #cells + 1, rowsC * COLS do
				makeCell(i)
			end
			local scrollC = rowsC > ROWS
			gridRoot.CanvasSize = UDim2.fromOffset(0, rowsC * S)
			gridRoot.ScrollingEnabled = scrollC and not ctx.quick.dragging()
			gridRoot.ScrollBarThickness = if scrollC then BAR else 0
			count:set("")
			if #own == 0 then
				cashEmpty = cashEmpty or Ui.text(gridRoot, BMW.bagEmpty, 0, math.floor(S * 1.5) - 5, COLS * S, { align = "center", color = C.dim, z = 12, lines = 2 })
				cashEmpty:show(true)
			end
			detail(bag, me)
			for i, cell in cells do
				cell.frame.Visible = i <= rowsC * COLS
				cell:set(own[i], { selected = sel ~= nil and sel.tab == "cash" and own[i] ~= nil and own[i].ride == sel.id })
			end
			grow.frame.Visible = false
			sort.frame.Visible = false
			bulkBtn.frame.Visible = false
			money:set(Format.short(me.money))
			dust:set(Format.short(bag.dust))
			essence:set(Format.short(bag.essence))
			return
		end
		sort.frame.Visible = true
		bulkBtn.frame.Visible = key() == "gear"
		bulkBtn:setText(if bulk then WORDS.bulk.stop elseif ui.service == "shop" then WORDS.bulkSell.go else WORDS.dismantle) -- 상점 창이 옆에 있으면 「판매」(2026-10-23)
		local list = bag[key()]
		-- 스크롤: 늘린 가방은 네 줄을 넘는다 — 넘는 만큼 칸을 만들고 스크롤 틀의 속을 늘린다
		local rows = math.ceil(bag.size / COLS)
		for i = #cells + 1, rows * COLS do
			makeCell(i)
		end
		local scroll = rows > ROWS
		gridRoot.CanvasSize = UDim2.fromOffset(0, math.max(ROWS, rows) * S)
		gridRoot.ScrollingEnabled = scroll and not ctx.quick.dragging()
		gridRoot.ScrollBarThickness = if scroll then BAR else 0
		local used = 0
		for i = 1, bag.size do
			if list[i] then
				used += 1
			end
		end
		count:set(("%d / %d"):format(used, bag.size))
		detail(bag, me) -- 고른 것이 사라졌으면 여기서 풀린다
		for i, cell in cells do
			cell.frame.Visible = i <= rows * COLS -- 줄여진 적은 없지만, 넘치는 칸은 숨긴다
			local item = list[i] or nil
			local picked = bulk ~= nil and key() == "gear" and item and bulk[item.id] == true -- 여러 개 분해로 고른 칸(2026-10-22)
			cell:set(item, { locked = i > bag.size, selected = picked or (sel ~= nil and sel.tab == key() and sel.slot == i), hot = hot == i, better = key() == "gear" and BagWindow.better(me, bag, item) })
		end
		-- 가방 늘리기(세 탭이 함께 늘어난다 — 값이 적혀 있다). 다 늘렸으면 단추가 없다
		grow.frame.Visible = bag.growCost ~= false
		if bag.growCost ~= false then
			grow:setText(if view.growArmed() then BagWindow.GROW_SURE else BagWindow.growText(bag.growCost))
			grow:setEnabled(me.money >= bag.growCost)
		end
		sort:setEnabled(used > 1)
		money:set(Format.short(me.money))
		dust:set(Format.short(bag.dust))
		essence:set(Format.short(bag.essence))
	end

	function view.destroy()
		unlisten()
		GearPick.stop() -- (윤슬 조각을 든 채 가방을 닫았다 — 그만둔다)
		CountBox.hide("bag")
		ItemDetail.hide("bag")
		if ui.detail == "bag" then
			ui.detail = nil
		end
		ui.bagDrop, ui.bagHover, ui.bagShow = nil, nil, nil
	end
	return view
end

return BagWindow
