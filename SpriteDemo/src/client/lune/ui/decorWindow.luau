-- 하우스 꾸미기 창(2026-12-22 S842 사용자 "내가가진의자를 길드하우스에 고정배치하는 마치 집꾸미기 같은게 되어야한다는거야").
--  여는 곳: 길드 하우스 안에서 길드 창의 「하우스 꾸미기」(ui/guildWindow.luau). 화면의 옆 판(ui/windows.luau) — 가운데의 캐릭터와 방은 그대로 보인다.
--  위: 안내 한 줄 · 「하우스 n/30 · 내가 놓은 것 m/3」
--  벽지(2026-12-23 S848): 「벽지」 단추 넷 — 길드장 · 부길드장만 눌린다(다른 길드원은 지금 것만 보고 「벽지는 길드장과 부길드장이 고른다」)
--  목록(넘치면 굴린다): 「놓은 의자」 = 하우스에 놓인 의자 가운데 내 것(「옮기기」 · 「거두기」)과 내가 거둘 수 있는 길드원의 것(「거두기」 — 길드장 · 부길드장)
--                     「가진 의자」 = 내가 가진 의자 가운데 아직 놓지 않은 것(「놓기」)
--  「놓기」 · 「옮기기」를 누르면 그 의자를 든다(ctx.decorHold) → 내 발밑에 비쳐 보이며 따라온다(chairView.luau ChairView:preview — boot.luau가 장면마다 그린다 · 못 놓는 자리면 붉게)
--   → 놓을 자리로 걸어가 아래의 「여기에 놓기」 · 그만두려면 「취소」. 창을 닫아도 든 것을 내려놓는다.
--  서버: Net "Guild" "chair"({ id } = 놓기 · { n } = 옮기기) · "chairOff"({ n, who? }) — modules/guild.luau(자리 = 서버가 아는 내 자리 · 평평한 바닥 · 문과 포탈 앞이 아니다)
--  셈 · 수: sim/guild.luau(txChair · txChairOff) · 공방 design/ui.js GUILD(rule chairPer · chairMax · chairDoor · words decor…)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Format = require(lune.ui.format)
local UI = require(lune.data["ui.generated"])
local CH = require(lune.data["chair.generated"])
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local W = UI.guild.words
local RULE = UI.guild.rule
local BY: { [string]: any } = {}
for _, q in CH.list do
	BY[q.id] = q
end

-- [제가 정한 것] 창의 속 폭 · 목록의 높이 · 줄 높이 · 그림 칸 · 단추 폭 · 갈래 글의 높이
local WIDTH, LIST_H, ROW, ICON, BTN_W, HEAD = 240, 176, 30, 24, 50, 16
local ROW_BY = 42 -- 길드원의 의자 줄(이름 두 줄까지 + 「누구의 것」 한 줄)
local WALL_Y = 38 -- 벽지 한 줄(S848)
local TOP = 62 -- 목록의 위(안내 두 줄 + 수 한 줄 + 벽지 한 줄)
local FOOT = 30 -- 목록 아래: 지금 든 것 · 알림(두 줄)

local DecorWindow = {}

function DecorWindow.size(): (number, number)
	return WIDTH, TOP + LIST_H + 6 + FOOT + Ui.M.button
end

-- 내 계정의 캐릭터가 놓은 것인가(의자는 계정의 것 — 놓은 열쇠 「c<사람>_<캐릭터>」의 앞머리로 본다)
local function sameAccount(by: any, me: any): boolean
	if typeof(by) ~= "string" or typeof(me) ~= "string" then
		return false
	end
	local head = string.match(me, "^(c%d+_)")
	return head ~= nil and string.sub(by, 1, #head) == head
end
DecorWindow.sameAccount = sameAccount
-- 줄의 높이 · 이름 칸의 폭(단추 하나 = 150 · 둘 = 96 — 긴 이름은 두 줄로 적는다: 스페인어 「Trono de Bronce de Luna Llena」 157점 · tools/test 246이 다섯 말로 잰다)
function DecorWindow.rowH(r: any): number
	return if r.kind == "placed" then (if r.mine then ROW else ROW_BY) elseif r.kind == "owned" then ROW else HEAD
end
function DecorWindow.nameW(inner: number, btns: number): number
	return inner - ICON - 6 - btns * (BTN_W + 4)
end

-- 목록의 줄들: { kind = "head", text } · { kind = "placed", c = 놓인 의자, mine } · { kind = "owned", id } · { kind = "note", text }
--  g = 길드 화면(sim/guild.luau Guild.view) · cash = 캐시 화면(가진 의자 chairs · 더 가진 수 extra)
function DecorWindow.rows(g: any, cash: any): ({ any }, number, number)
	local rows = {}
	local chairs = if typeof(g) == "table" and typeof(g.chairs) == "table" then g.chairs else {}
	local me = g and g.me
	local mine, placedOf = 0, {}
	table.insert(rows, { kind = "head", text = W.decorPlaced })
	local shown = 0
	for _, c in chairs do
		if typeof(c) == "table" and BY[c.id] then
			local own = c.by == me
			if own then
				mine += 1
			end
			if sameAccount(c.by, me) then
				placedOf[c.id] = (placedOf[c.id] or 0) + 1
			end
			if own or c.off == true then
				table.insert(rows, { kind = "placed", c = c, mine = own })
				shown += 1
			end
		end
	end
	if shown == 0 then
		table.insert(rows, { kind = "note", text = W.decorNoPlaced })
	end
	table.insert(rows, { kind = "head", text = W.decorOwned })
	local owned, left = 0, 0
	for _, id in if typeof(cash) == "table" and typeof(cash.chairs) == "table" then cash.chairs else {} do
		if BY[id] then
			local have = 1 + ((typeof(cash.extra) == "table" and tonumber(cash.extra[id])) or 0)
			if have > (placedOf[id] or 0) then
				table.insert(rows, { kind = "owned", id = id })
				left += 1
			end
			owned += 1
		end
	end
	if left == 0 then
		table.insert(rows, { kind = "note", text = if owned == 0 then W.decorNone else W.decorAll }) -- 가진 것이 없다 · 가진 것을 모두 놓았다
	end
	return rows, #chairs, mine
end

function DecorWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local alive = true
	local busy = false
	local msg, msgColor = "", C.dim
	Ui.text(body, W.decorHint, 0, 0, w, { color = C.dim, lines = 2 })
	local count = Ui.text(body, "", 0, 24, w, { color = C.text })
	-- 벽지(S848): 이름표 + 단추들. 고른 것 = 민트
	local walls = UI.guild.walls or {}
	Ui.text(body, W.wall, 0, WALL_Y + 5, 34, { color = C.dim })
	local wallBtns = {}
	local ask0: any = nil -- (아래의 ask)
	do
		local x0, gap = 38, 3
		local bw = math.floor((w - x0 - gap * (#walls - 1)) / math.max(1, #walls))
		for i, q in walls do
			local b = Ui.button(body, q.name, x0 + (i - 1) * (bw + gap), WALL_Y, bw, function()
				ask0("wall", q.id)
			end, { h = 20 })
			b.frame.Name = "DecorWall_" .. q.id
			wallBtns[q.id] = b
		end
	end
	local list: any = nil
	local status = Ui.text(body, "", 0, TOP + LIST_H + 6, w, { color = C.dim, lines = 2 })
	local half = math.floor((w - 4) / 2)
	local by = TOP + LIST_H + 6 + FOOT
	local here, cancel
	local drawn = ""

	local function hold(): any
		return ctx.decorHold and ctx.decorHold() or nil
	end
	local function setHold(h: any)
		if ctx.decorSet then
			ctx.decorSet(h)
		end
	end
	local function say(text: string?, color: Color3?)
		msg, msgColor = text or "", color or C.dim
	end
	-- 서버에 부탁한다(대답이 올 때까지 단추를 받지 않는다) → 됐으면 든 것을 내려놓는다
	local function ask(action: string, a: any)
		if busy or not ctx.decorDo then
			return
		end
		busy = true
		view.refresh()
		ctx.decorDo(action, a, function(ok: boolean, why: string?)
			busy = false
			if not alive then
				return
			end
			if ok then
				setHold(nil)
			end
			say(why, if ok then C.accent else C.red)
			view.refresh()
		end)
	end

	ask0 = ask
	here = Ui.button(body, W.decorHere, 0, by, half, function()
		local h = hold()
		if h then
			ask("chair", if h.n ~= nil then { n = h.n } else { id = h.id })
		end
	end, { main = true })
	here.frame.Name = "DecorHere"
	cancel = Ui.button(body, W.decorCancel, half + 4, by, w - half - 4, function()
		setHold(nil)
		say(nil)
		view.refresh()
	end)
	cancel.frame.Name = "DecorCancel"

	-- 목록을 다시 짓는다(바탕이 바뀌었을 때만 — 아래 refresh)
	local function rebuild(rows: { any }, inside: boolean)
		local scrollAt = if list then list.CanvasPosition else Vector2.zero
		if list then
			list:Destroy()
		end
		local total = 0
		for _, r in rows do
			total += DecorWindow.rowH(r)
		end
		list = Ui.scroll(body, 0, TOP, w, LIST_H, total)
		list.Name = "DecorList"
		local inner = w - 6 -- (굴림 막대의 자리)
		local h = hold()
		local y = 0
		local nPlaced, nOwned = 0, 0
		for _, r in rows do
			if r.kind == "head" then
				Ui.text(list, r.text, 0, y + 3, inner, { color = C.accent })
				y += HEAD
			elseif r.kind == "note" then
				Ui.text(list, r.text, 0, y + 3, inner, { color = C.dim })
				y += HEAD
			else
				local id = if r.kind == "placed" then r.c.id else r.id
				local q = BY[id]
				local rh = DecorWindow.rowH(r)
				local btnY = math.floor((rh - 24) / 2) -- (단추의 높이 24 — 줄의 가운데)
				local row = Ui.group(list, 0, y, inner, rh, "Row")
				Ui.worldIcon(row, q.icon, 0, math.floor((rh - ICON) / 2), ICON)
				local held = h ~= nil and h.id == id and (if r.kind == "placed" then h.n == r.c.n and r.mine else h.n == nil)
				local btns = if r.kind == "placed" and r.mine then 2 else 1
				local nameW = DecorWindow.nameW(inner, btns)
				local two = Ui.measure(q.name) > nameW -- (화면의 말로 잰 폭 — 한 줄에 들지 않으면 두 줄)
				if r.kind == "placed" and not r.mine then
					Ui.text(row, q.name, ICON + 6, 2, nameW, { color = C.text, lines = 2 })
					Ui.text(row, Format.fill(W.decorBy, { name = tostring(r.c.name) }), ICON + 6, 28, nameW, { color = C.dim, raw = true }) -- (사람의 이름은 영문으로 바꾸지 않는다)
				else
					Ui.text(row, q.name, ICON + 6, if two then 2 else 9, nameW, { color = if held then C.accent else C.text, lines = if two then 2 else 1 })
				end
				if r.kind == "placed" then
					nPlaced += 1
					local off = Ui.button(row, W.decorOff, inner - BTN_W, btnY, BTN_W, function()
						ask("chairOff", { n = r.c.n, who = if r.mine then nil else r.c.by })
					end, { h = 24 })
					off:setEnabled(not busy)
					off.frame.Name = "DecorOff" .. nPlaced
					if r.mine then
						local move = Ui.button(row, W.decorMove, inner - BTN_W * 2 - 4, btnY, BTN_W, function()
							setHold({ id = id, n = r.c.n })
							say(nil)
							view.refresh()
						end, { h = 24 })
						move:setEnabled(inside and not busy)
						move:setMain(held)
						move.frame.Name = "DecorMove" .. nPlaced
					end
				else
					nOwned += 1
					local put = Ui.button(row, W.decorPut, inner - BTN_W, btnY, BTN_W, function()
						setHold({ id = id })
						say(nil)
						view.refresh()
					end, { h = 24 })
					put:setEnabled(inside and not busy)
					put:setMain(held)
					put.frame.Name = "DecorPut" .. nOwned
				end
				y += rh
			end
		end
		pcall(function()
			list.CanvasPosition = scrollAt
		end)
	end

	function view.refresh(_me)
		if not alive then
			return
		end
		local got = ctx.guild and ctx.guild() or nil
		local g = if typeof(got) == "table" and typeof(got.guild) == "table" then got.guild else nil
		local cash = ctx.cash and ctx.cash() or nil
		local inside = ctx.inGuildHouse ~= nil and ctx.inGuildHouse() == true
		local h = hold()
		if h and not inside then
			setHold(nil) -- 하우스 밖으로 나갔다: 든 것을 내려놓는다
			h = nil
		end
		local rows, total, mine = DecorWindow.rows(g, cash)
		count:set(Format.fill(W.decorCount, { n = total, max = (g and g.chairMax) or RULE.chairMax, m = mine, per = (g and g.chairPer) or RULE.chairPer }))
		-- 바탕(놓인 의자 · 가진 의자 · 든 것 · 기다리는 중 · 하우스 안)을 글로 적어 견준다 — 같으면 목록을 다시 짓지 않는다(굴린 자리 · 누르던 단추가 그대로)
		local parts = { tostring(inside), tostring(busy), if h then h.id .. ":" .. tostring(h.n) else "-" }
		for _, r in rows do
			table.insert(parts, if r.kind == "placed" then ("p%s/%s/%s/%s"):format(tostring(r.c.key), r.c.id, tostring(r.mine), tostring(r.c.name)) elseif r.kind == "owned" then "o" .. r.id else r.kind)
		end
		local sig = table.concat(parts, "|")
		if sig ~= drawn then
			drawn = sig
			rebuild(rows, inside)
		end
		for id, b in wallBtns do
			b:setMain(g ~= nil and g.wall == id)
			b:setEnabled(g ~= nil and g.wallCan == true and inside and not busy or (g ~= nil and g.wall == id))
		end
		here:setEnabled(h ~= nil and inside and not busy)
		cancel:setEnabled(h ~= nil and not busy)
		if not inside then
			status:set(W.decorOut)
			status:color(C.red)
		elseif h and msg == "" then
			status:set(Format.fill(W.decorHold, { name = (BY[h.id] and BY[h.id].name) or h.id }))
			status:color(C.accent)
		else
			status:set(if msg == "" and g and not g.wallCan then W.wallWho else msg)
			status:color(msgColor)
		end
	end
	function view.destroy()
		alive = false
		setHold(nil) -- 창을 닫으면 든 것을 내려놓는다(발밑의 비친 의자가 사라진다)
	end
	if ctx.cashFetch and not (ctx.cash and ctx.cash()) then
		ctx.cashFetch() -- 가진 의자의 목록(아직 받지 않았으면 — 오면 Windows.refresh가 다시 그린다)
	end
	if ctx.guildFetch then
		ctx.guildFetch()
	end
	view.refresh()
	return view
end

return DecorWindow
