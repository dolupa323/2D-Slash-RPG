-- 「캐릭터 정보」 창 — 같은 맵의 다른 사람을 누르면 뜬다(2026-12-14 S755 — 사용자 "인게임내에서도 그 캐릭터 눌러서 그캐릭터가 끼고있는 장비창이랑 전투력 이런거 볼수있게못하나? 메이플처럼?").
--  누르기는 client/lune/inspectTap.luau · 그 사람의 것은 서버가 준다(ctx.inspect → Net "Inspect" — server/lune/modules/inspectOps.luau: 같은 맵의 사람만).
--  짜임: 위 두 줄 = 「Lv.n」(금빛) · 이름 · 직업(오른쪽) / 길드 이름(민트) · 단 칭호(그 칭호의 색 — 오른쪽) → 가르는 줄 →
--   아래는 장비 창(equipWindow.luau)과 같은 자리: 왼쪽에 무기 · 방어구 넷(칸 옆 「Lv.170 ★22」), 오른쪽 위에 장신구 여덟, 오른쪽 아래에 능력치 표(전투력은 금빛).
--  보기만 한다: 칸을 누르면(마우스는 올리기만 해도) 그 장비의 상세가 창 옆에 뜬다 — 단추 없음(해제 · 강화는 제 장비에만). 연 때의 것을 보여 준다(그 뒤 바뀐 것은 다시 열면).
--  메이플스토리의 캐릭터 정보처럼 누구에게나 보인다(KMST 1.2.162 — 다른 사람의 능력치 · 장비 · 전투력, 감추는 설정 없음).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local lune = ReplicatedStorage.shared.lune
local CLASSES = require(lune.data["classes.generated"])
local Items = require(lune.sim.items)
local Titles = require(lune.sim.titles)
local ItemInfo = require(lune.ui.itemInfo)
local Sheet = require(lune.ui.sheet)
local Layout = require(lune.ui.layout)
local Stage = require(script.Parent.Parent.stage)
local Ui = require(script.Parent.ui)
local ItemCell = require(script.Parent.itemCell)
local ItemDetail = require(script.Parent.itemDetail)

local C = Ui.COLOR
local D = Items.data

local InspectWindow = {}
InspectWindow.OWNER = "inspect" -- 창의 이름표(상세 판의 주인)
InspectWindow.HEAD = 32 -- 위 두 줄과 가르는 줄이 차지하는 높이
InspectWindow.ROW2 = 16 -- 둘째 줄(길드 · 칭호)의 자리
InspectWindow.TRIES = 3 -- 답이 없으면(빠르기의 한도 · 잠깐의 오류) 몇 번까지 묻는가
InspectWindow.WORDS = {
	loading = "불러오는 중 …",
	failed = "불러오지 못했습니다",
}

-- 1대1 교환(2026-12-24 S853 — tradeLink.luau): 신청할 수 있으면 창 아래에 「교환 신청」 단추가 붙는다(boot가 단다 — 없으면 안 보인다)
InspectWindow.trade = nil :: (() -> boolean)?
InspectWindow.FOOT = 32 -- 그 단추 줄의 높이
-- 함께하는 단추 줄(2026-12-27 S868): 파티 초대 · 귓속말 · 친구 신청 · 차단. 전에는 사람을 눌러도 장비만 보여, 같이 하려면 파티 창의 목록에서 찾거나 친구 창에 닉네임을 똑같이 쳐야 했다.
--  차단 = 로블록스의 차단 창(StarterGui의 PromptBlockPlayer — 그 사람의 채팅이 보이지 않는다). 이 게임은 로블록스 이름을 보여 주지 않아 로블록스의 사람 목록에서는 누구인지 알 수 없었다
InspectWindow.SOCIAL = 32
InspectWindow.BLOCK_W = 54 -- 「차단」의 폭(나머지 셋이 남은 폭을 나눈다)
function InspectWindow.canTrade(): boolean
	return InspectWindow.trade ~= nil and InspectWindow.trade() == true
end

function InspectWindow.size(): (number, number)
	local w, h = Layout.equipBody(Stage.ratio)
	return w, h + InspectWindow.HEAD + InspectWindow.SOCIAL + (if InspectWindow.canTrade() then InspectWindow.FOOT else 0)
end

-- 위 두 줄의 글(셈만 — 시험이 본다): info = 서버가 준 것 → { lv, name, class, guild, title, tint }
function InspectWindow.head(info)
	local cls = CLASSES.classes[info.class]
	local t = Titles.def(info.title)
	return {
		lv = ("Lv.%d"):format(if typeof(info.level) == "number" then info.level else 1),
		name = if typeof(info.name) == "string" then info.name else "",
		class = if cls then cls.name else "",
		guild = if typeof(info.guild) == "string" then info.guild else "",
		title = if t then t.name else "",
		tint = if t then Titles.tint(t, C) else nil,
	}
end

-- 첫 줄의 이름이 쓸 수 있는 폭: 창의 폭에서 「Lv.n」 + 6 · 직업 글 + 8을 뺀 것(20점 아래로는 줄이지 않는다)
function InspectWindow.nameW(w: number, lvW: number, classW: number): number
	return math.max(20, w - (lvW + 6) - classW - 8)
end

-- 장비 칸 옆의 한 줄(무기 · 방어구): 「Lv.170 ★22」 · 별이 없으면 「Lv.170」 · 빈 칸은 부위 이름(장비 창과 같다)
function InspectWindow.rowText(it, slot): string
	if it then
		return if (it.star or 0) > 0 then ("Lv.%d ★%d"):format(it.stage, it.star) else ("Lv.%d"):format(it.stage)
	end
	return slot.name
end

function InspectWindow.build(body: Frame, ctx, w: number, h: number, arg: any)
	local ui = ctx.ui
	local OWNER = InspectWindow.OWNER
	local HEAD = InspectWindow.HEAD
	local S = ItemCell.size()
	local _, _, RX = Layout.equipBody(Stage.ratio)
	local nameW = w - RX
	local info = nil -- 서버가 준 것(아직이면 nil)
	local why = nil :: string? -- 안 된 까닭(그 사람이 맵을 떠났다 · 답이 없다)
	local alive = true
	local selected: string? = nil -- 누른 부위(상세 판이 뜬다)
	local peek: string? = nil -- 마우스를 올린 부위(고른 것이 없을 때 정보만 · 마우스만)
	local view = {}

	-- 위 두 줄
	local lv = Ui.text(body, "", 0, 2, 60, { color = C.gold })
	local name = Ui.text(body, "", 0, 2, w, { raw = true }) -- (사람이 지은 이름 — 낱말로 옮기지 않는다)
	local class = Ui.text(body, "", 0, 2, w, { color = C.dim, align = "right" })
	local half = math.floor(w / 2) - 4 -- (둘째 줄: 길드는 왼쪽 반 · 칭호는 오른쪽 반 — 둘 다 길어도 겹치지 않게)
	local guild = Ui.text(body, "", 0, InspectWindow.ROW2, half, { color = C.accent, raw = true })
	local mark = require(script.Parent.markView).new(body, nil, 0, InspectWindow.ROW2) -- 길드 이름 왼쪽의 길드 마크(2026-12-30 S908)
	local title = Ui.text(body, "", w - half, InspectWindow.ROW2, half, { align = "right" })
	Ui.line(body, 0, HEAD - 5, w)
	-- 의자(2026-12-18 S799): 그 사람이 내 의자에 같이 앉아 있으면 둘째 줄 오른쪽(칭호 자리)에 「내려 주기」 — 그 사람은 1분 동안 내 의자에 다시 못 앉는다
	local KICK_W = 64
	local kick = Ui.button(body, require(ReplicatedStorage.shared.lune.data["chair.generated"]).words.kick, w - KICK_W, InspectWindow.ROW2 - 3, KICK_W, function()
		if ctx.chairKick then
			ctx.chairKick(arg)
		end
	end, { h = 14 })
	kick.frame.Name = "ChairKick"
	kick.frame.Visible = false
	local note = Ui.text(body, InspectWindow.WORDS.loading, 0, HEAD + 2 * S, w, { color = C.dim, align = "center", lines = 2 })

	-- 13부위(장비 창과 같은 자리 — HEAD만큼 아래)
	local rows = {}
	local left, right = 0, 0
	for _, slot in D.SLOTS do
		local isAcc = slot.kind == "장신구"
		local x, y
		if isAcc then
			x, y = RX + (right % Layout.EQUIP.accCols) * S, HEAD + math.floor(right / Layout.EQUIP.accCols) * S
			right += 1
		else
			x, y = 0, HEAD + left * (S + 2)
			left += 1
		end
		local cell = ItemCell.new(body, x, y, function(it)
			if it and selected ~= slot.id then
				selected = slot.id
				ui.detail = OWNER
			else
				selected = nil
			end
			view.refresh()
		end, S)
		cell.hit.MouseEnter:Connect(function()
			if cell.item ~= nil and selected == nil and (ui.detail == nil or ui.detail == OWNER) and UIS:GetLastInputType() ~= Enum.UserInputType.Touch then
				peek = slot.id
				view.refresh()
			end
		end)
		cell.hit.MouseLeave:Connect(function()
			if peek == slot.id then
				peek = nil
				view.refresh()
			end
		end)
		local text = if isAcc then nil else Ui.text(body, "", x + S + 8, y + math.floor((S - 10) / 2), Layout.EQUIP.textW, { color = C.dim })
		rows[slot.id] = { cell = cell, text = text, slot = slot }
	end
	local ny = HEAD + 2 * S + 12
	Ui.line(body, RX, ny, nameW)
	local sheet = {}
	for _, cell in Sheet.cells(nameW) do
		local label = Ui.text(body, Sheet.name(cell.id), RX + cell.x, ny + cell.y, cell.w, { color = C.dim })
		local value = Ui.text(body, "", RX + cell.x, ny + cell.y, cell.w, { color = if cell.id == "power" then C.gold else C.text, align = "right" })
		sheet[cell.id] = { label = label, value = value, w = cell.w }
	end
	local TONE = { main = C.gold, sub = C.accent, none = C.dim, hp = C.text }
	local social = {}
	do
		local sy = h - (if InspectWindow.canTrade() then InspectWindow.FOOT else 0) - InspectWindow.SOCIAL
		Ui.line(body, 0, sy + 3, w)
		local bw = math.floor((w - 18 - InspectWindow.BLOCK_W) / 3)
		local function put(i: number, id: string, text: string, fn: () -> ())
			local b = Ui.button(body, text, (i - 1) * (bw + 6), sy + 8, if i == 4 then w - 3 * (bw + 6) else bw, fn, { h = 24, font = "small" })
			b.frame.Name = "Social_" .. id
			b:setEnabled(false) -- (그 사람의 것을 받은 뒤에 켠다 — view.refresh)
			social[id] = b
		end
		put(1, "party", "파티 초대", function()
			if ctx.send then
				ctx.send("Party", "invite", arg)
			end
		end)
		put(2, "whisper", "귓속말", function()
			if info and ctx.friendWhisper then
				ctx.friendWhisper(info.name)
			end
		end)
		put(3, "friend", "친구 신청", function()
			if info and ctx.friendDo then
				ctx.friendDo("send", info.name)
			end
		end)
		put(4, "block", "차단", function()
			pcall(function()
				local who = game:GetService("Players"):GetPlayerByUserId(arg)
				if who then
					game:GetService("StarterGui"):SetCore("PromptBlockPlayer", who)
				end
			end)
		end)
		view.social = social
	end
	if InspectWindow.canTrade() and ctx.tradeAsk then
		local TW = require(lune.sim.trade).WORDS
		local bw = 110
		Ui.line(body, 0, h - InspectWindow.FOOT + 3, w)
		Ui.button(body, TW.button, w - bw, h - 24, bw, function()
			ctx.tradeAsk(arg)
		end, { h = 24 }).frame.Name = "TradeAskButton"
	end
	view.rows, view.sheet, view.head = rows, sheet, { lv = lv, name = name, class = class, guild = guild, title = title, note = note, kick = kick } -- (시험이 칸을 눌러 보고 글을 읽는다)

	-- 고른 · 올린 부위의 상세 판(창 옆 — 보기만)
	local function detail()
		if ui.detail ~= OWNER then
			selected = nil -- 다른 창에서 골랐다
		end
		local eq = if info then info.equip or {} else {}
		local it = if selected then eq[selected] else nil
		if not it then
			selected = nil
			if ui.detail == OWNER then
				ui.detail = nil
			end
		end
		local pin = ItemDetail.pinned()
		local shown = it or (if peek and ui.detail == nil and (pin == nil or pin == OWNER) then eq[peek] else nil)
		if not shown then
			peek = nil
			ItemDetail.hide(OWNER)
			return
		end
		ItemDetail.show(OWNER, {
			peek = it == nil,
			key = table.concat({ OWNER, tostring(arg), tostring(shown.id), shown.slot, shown.q, shown.star, tostring(it ~= nil) }, "|"),
			info = ItemInfo.gear(shown, { level = info.level, class = info.class, equip = eq }, nil, true), -- (그 사람의 레벨 · 직업 · 낀 것 — 세트 효과의 낀 수)
			item = shown,
			buttons = {},
			onClose = function()
				selected, peek = nil, nil
				if ui.detail == OWNER then
					ui.detail = nil
				end
				ItemDetail.hide(OWNER)
				view.refresh()
			end,
		})
	end

	function view.refresh()
		if not alive then
			return
		end
		local shown = info ~= nil
		note:show(not shown)
		note:set(why or InspectWindow.WORDS.loading)
		local hd = InspectWindow.head(info or {})
		lv:set(if shown then hd.lv else "")
		local lvW = lv:size()
		local nameW2 = InspectWindow.nameW(w, lvW, Ui.measure(hd.class))
		name.width = nameW2
		name.label:SetMaxWidth(nameW2, 1) -- (이름이 길면 끝을 「…」로 — 직업 글과 겹치지 않게)
		name:move(if shown then lvW + 6 else 0, 2)
		name:set(if shown then hd.name else "")
		class:set(if shown then hd.class else "")
		mark:set(if shown and hd.guild ~= "" and info then info.gmark or nil else nil)
		mark:place(0, InspectWindow.ROW2 + Ui.M.small / 2)
		local mw = if mark.code then math.ceil(mark.Width) + 3 else 0
		guild:limit(half - mw)
		guild:move(mw, InspectWindow.ROW2)
		guild:set(if shown then hd.guild else "")
		title:set(if shown then hd.title else "")
		if hd.tint then
			title:color(hd.tint)
		end
		local onChair = ctx.onMyChair ~= nil and ctx.onMyChair(arg) == true
		kick.frame.Visible = onChair
		title:show(not onChair)
		for id, b in social do
			local on = shown
			if id == "party" and shown and ctx.party then
				-- 이미 같은 파티이거나 내가 파티장이 아니면 끈다(파티 창의 「초대」와 같은 셈)
				local p = ctx.party()
				local list = (p and p.members) or {}
				local mine = if ctx.myId then ctx.myId() else nil
				on = #list == 0 or p.leader == mine
				for _, m in list do
					if m.id == arg then
						on = false
					end
				end
			end
			b:setEnabled(on)
		end
		local eq = if info then info.equip or {} else {}
		for id, row in rows do
			local it = eq[id]
			row.cell:set(it, { selected = id == selected })
			if row.text then
				row.text:set(if shown then InspectWindow.rowText(it, row.slot) else row.slot.name)
				row.text:color(if it then ItemCell.color(it) else C.dim)
			end
		end
		local values = if info then Sheet.values(info) else {}
		for id, cell in sheet do
			cell.value:set(values[id] or "")
			cell.label:limit(Sheet.labelW(cell.w, (cell.value:size()))) -- (이름은 값의 왼쪽까지만 — 2026-12-14 S756)
			local tone = if info then Sheet.tone(info.class, id) else nil
			if tone then
				cell.label:color(TONE[tone])
			end
		end
		detail()
	end
	view.refresh()

	-- 서버에 묻는다(답이 없으면 몇 번 더 — 명예의 전당 창과 같다)
	task.spawn(function()
		for i = 1, InspectWindow.TRIES do
			local ok, got = pcall(ctx.inspect, arg)
			if not alive then
				return
			end
			if ok and typeof(got) == "table" and got.ok == true then
				info, why = got, nil
				view.refresh()
				return
			elseif ok and typeof(got) == "table" and typeof(got.why) == "string" then
				why = got.why
				view.refresh()
				return
			end
			if i == InspectWindow.TRIES then
				why = InspectWindow.WORDS.failed
				view.refresh()
				return
			end
			task.wait(1)
			if not alive then
				return -- (기다리는 사이 창을 닫았다 — 더 묻지 않는다)
			end
		end
	end)

	function view.destroy()
		alive = false
		ItemDetail.hide(OWNER)
		if ui.detail == OWNER then
			ui.detail = nil
		end
	end
	return view
end

return InspectWindow
