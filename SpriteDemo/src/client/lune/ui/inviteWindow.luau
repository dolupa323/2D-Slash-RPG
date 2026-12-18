-- 「달빛 동행」 — 친구 초대 이벤트의 창(이벤트 창의 배너 → 이 창 — 2026-12-18 S800 · 공방 js/lune/design/invite.js · 셈 shared/lune/sim/invite.luau).
--  사용자 2026-12-18: "그리고 이 작업들 다 진행하고나서 친구초대이벤트 공부하고 기획한뒤에 만들어봐"
--  위 = 그림 띠(달밤의 길을 나와 다른 직업의 친구가 함께 달린다 · 제목 · 한 줄 · 남은 날) · 탭 셋(한 장에 모두 넣으면 폰의 높이를 넘는다):
--   「초대하기」 = 내 초대 코드 · 「친구 초대하기」(로블록스 초대 창) · 친구가 자랄 때 내가 받는 것 · 함께 사냥의 규칙
--   「초대한 친구」 = 친구마다 한 줄(이름 · 레벨 · Lv.10 · 30 · 60 · 100 칸 — 받을 수 있는 칸을 누르면 받는다) · 다섯 명씩 장 · 모은 칭호 세 칸
--   「새 친구」 = 친구의 코드 적기(처음 시작한 지 7일 안 · 이어지지 않았을 때) · 새 친구의 다섯 칸(환영 · Lv.10 · 30 · 60 · 100)
--  아래 = 함께 사냥 중이면 그 줄 · 결과 한 줄. 받기 · 잇기는 서버가 정한다(ctx.inviteDo — server modules/inviteOps.luau).
--  (누르는 것의 이름: 탭 Tab_<id> · InviteBtn · InviteCode · LinkBtn · 새 친구 칸 Fresh_<레벨> · 친구 칸 Friend_<줄>_<레벨> · 모은 칭호 Cum_<n> · 장 PagePrev · PageNext — 시험 298)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Invite = require(lune.sim.invite)
local Winter = require(lune.sim.winter)
local Titles = require(lune.sim.titles)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene)

local InviteWindow = {}
local C = Ui.COLOR
local D = Invite.DATA
local W = Invite.WORDS
local L = D.look
local K = L.head
local BIND = "LuneInviteWindow"
InviteWindow.tab = nil :: string? -- 지금 탭("invite" · "friends" · "fresh" — 처음 판이 오면 고른다)
InviteWindow.page = 1
InviteWindow.sel = nil :: any -- 눌러 본 칸 { k = "fresh" | "friend" | "cum", lv, u, n }
InviteWindow.TABS = { "invite", "friends", "fresh" }

local Y = {}
Y.tab = L.tabY
Y.body = L.body
Y.endY = L["end"]
Y.together = Y.endY + 2
Y.note = Y.endY + 16
InviteWindow.Y = Y

function InviteWindow.size()
	return L.w, Y.note + Ui.M.small + 2
end

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 보상 하나의 그림 · 수(병아리 지원 창과 같은 고르기)
local function partOf(r): (string?, number?)
	local icon = Winter.partIcon(r)
	local n = if (r.k == "dust" or r.k == "potion" or r.k == "item") then (r.n or 1) else nil
	return icon, n
end
local function leadPart(list)
	local rank = { pet = 1, mount = 1, ntag = 2, title = 3, gear = 4, item = 5, dust = 6, potion = 7 }
	local best, br = nil, 99
	for _, r in list do
		local k = rank[r.k] or 9
		if k < br then
			best, br = r, k
		end
	end
	return best
end
InviteWindow.leadPart = leadPart

-- 처음 고를 탭: 이을 수 있거나 새 친구 칸을 받을 수 있으면 「새 친구」 · 이어진 친구가 있으면 「초대한 친구」 · 아니면 「초대하기」
function InviteWindow.pickTab(v): string
	if v.canLink and not v.linked then
		return "fresh"
	end
	for _, c in v.fresh do
		if c.st == "take" then
			return "fresh"
		end
	end
	if #v.friends > 0 then
		return "friends"
	end
	return "invite"
end

-- 판을 글로(같으면 다시 짓지 않는다 — 누르는 도중에 칸이 사라지지 않게)
local function sig(x: any): string
	if typeof(x) ~= "table" then
		return tostring(x)
	end
	local keys = {}
	for k in x do
		table.insert(keys, tostring(k))
	end
	table.sort(keys)
	local out = {}
	for _, k in keys do
		local v = x[k]
		if v == nil then
			v = x[tonumber(k)]
		end
		table.insert(out, k .. "=" .. sig(v))
	end
	return "{" .. table.concat(out, ",") .. "}"
end

local function stateText(st: string): string
	return if st == "got" then W.stateGot elseif st == "take" then W.stateTake elseif st == "lock" then W.stateLock else W.stateWait
end
local function stateColor(st: string): Color3
	return if st == "got" then C.green elseif st == "take" then hex(L.gold) elseif st == "lock" then C.off else C.dim
end

function InviteWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local holder: Frame? = nil
	local note, noteTone = nil, nil
	local busy = false
	local drawn: string? = nil
	local t0 = os.clock()
	local field: TextBox? = nil
	local typed = "" -- (장을 다시 지어도 적던 코드가 남게)

	-- ---------- 그림 띠 ----------
	local headF = Ui.group(body, 0, 0, w, K.h, "Head")
	headF.ClipsDescendants = true
	local scene = WinterScene.new(headF, 0, 0, w, K.h, { ground = K.ground, dot = K.dot, sky = L.sky, moon = L.moon, flakes = 10, name = "Scene" })
	do -- 나와 친구(오른쪽 — 달 앞까지)
		local rw = scene.rowWidth(L.parade, 10)
		if rw > 0 then
			scene.row(L.parade, w - 40 - rw, 10)
		end
	end
	Ui.text(headF, W.title, 15, K.titleY + 1, 220, { font = "title", color = hex(L.titleShade) })
	Ui.text(headF, W.title, 14, K.titleY, 220, { font = "title", color = hex(L.title) })
	Ui.text(headF, W.line, 14, K.subY, w - 150, { color = hex(L.sub), outline = true })
	local dText = Ui.text(headF, "", 14, K.dY, 220, { color = hex(L.gold), outline = true })

	-- ---------- 탭 ----------
	local tabs = {}
	local tx = 0
	local names = { invite = W.tabInvite, friends = W.tabFriends, fresh = W.tabFresh }
	for _, id in InviteWindow.TABS do
		local item = Ui.tab(body, names[id], tx, Y.tab, function()
			if InviteWindow.tab ~= id then
				InviteWindow.tab = id
				InviteWindow.sel = nil
				view.refresh()
			end
		end)
		item.frame.Name = "Tab_" .. id
		tabs[id] = item
		tx += item.width + 16
	end
	local readyText = Ui.text(body, "", w - 90, Y.tab, 90, { align = "right", color = C.accent })

	-- ---------- 아래 줄 ----------
	local togetherText = Ui.text(body, "", 0, Y.together, w, { color = hex(L.mint) })
	local noteText = Ui.text(body, "", 0, Y.note, w, { color = C.dim })

	local function act(action: string, a: any)
		if busy or not ctx.inviteDo then
			return
		end
		busy = true
		task.spawn(function()
			local res = ctx.inviteDo(action, a)
			busy = false
			if res and res.msg then
				note, noteTone = res.msg, if res.ok then C.green else C.red
			elseif not res then
				note, noteTone = W.codeBusy, C.red
			end
			view.refresh()
		end)
	end

	-- 칸 하나(테두리 + 속)
	local function cell(parent: Instance, x: number, y: number, cw: number, ch: number, st: string, name: string): Frame
		local edge = Ui.box(parent, x, y, cw, ch, if st == "take" then hex(L.gold) else C.line)
		edge.Name = name
		Ui.box(edge, 1, 1, cw - 2, ch - 2, hex(if st == "take" then L.chipHot else L.chip))
		return edge
	end

	-- ---------- 「초대하기」 ----------
	local function buildInvite(f: Frame, v)
		local y = Y.body
		Ui.text(f, W.myCode, 0, y, 200, { color = hex(L.gold) })
		Ui.text(f, v.code or W.codeNone, 0, y + 13, w - 150, { font = if v.code then "title" else "small", color = if v.code then hex(L.title) else C.dim })
		local btn = Ui.button(f, W.inviteBtn, w - 136, y + 4, 136, function()
			if not ctx.invitePrompt then
				return
			end
			task.spawn(function()
				local opened = ctx.invitePrompt(W.prompt)
				if not opened then
					note, noteTone = W.inviteOff, C.dim
					view.refresh()
				end
			end)
		end, { h = 24, main = true })
		btn.frame.Name = "InviteBtn"
		if not v.on then
			btn:setEnabled(false)
		end
		Ui.text(f, W.codeHint, 0, y + 38, w, { color = C.dim })
		-- 친구가 자랄 때 내가 받는 것
		Ui.text(f, W.howHead, 0, y + 58, w - 150, { color = hex(L.gold) })
		Ui.text(f, Format.fill(W.capLine, { max = v.cap }), w - 150, y + 58, 150, { align = "right", color = C.dim })
		for i, r in D.friend do
			local ry = y + 58 + i * 13
			Ui.text(f, Format.fill(W.howRow, { lv = r.lv }), 4, ry, 50, { color = C.text })
			Ui.text(f, Winter.giftText(r.give), 56, ry, w - 56, { color = C.text })
		end
		local cy = y + 58 + (#D.friend + 1) * 13 + 4
		Ui.text(f, Format.fill(W.together, { n = D.together }), 0, cy, w, { lines = 2, line = 12, color = hex(L.mint) })
	end

	-- ---------- 「초대한 친구」 ----------
	local function buildFriends(f: Frame, v)
		local y = Y.body
		local per = L.perPage
		local pages = math.max(1, math.ceil(#v.friends / per))
		InviteWindow.page = math.clamp(InviteWindow.page, 1, pages)
		-- 머리줄: 왼쪽 = 친구 수 · 오른쪽 = 다섯 명까지(다 차면 「다른 친구의 칸은 잠겼다」 — 친구가 많을 때 꼭 보여야 해서 장 단추는 아래 줄로)
		Ui.text(f, Format.fill(W.friendsHead, { n = #v.friends }), 0, y, 160, { color = hex(L.gold) })
		Ui.text(f, Format.fill(if v.claimedN >= v.cap then W.capFull else W.capLine, { max = v.cap }), 170, y, w - 170, { align = "right", color = if v.claimedN >= v.cap then hex(L.gold) else C.dim })
		local dy = y + 14 + per * L.row + 2 -- (아래 줄: 고른 칸의 글 · 장 단추)
		if pages > 1 then
			local px = w - 70
			Ui.button(f, "<", px, dy - 3, 20, function()
				InviteWindow.page = math.max(1, InviteWindow.page - 1)
				view.refresh()
			end, { h = 16 }).frame.Name = "PagePrev"
			Ui.text(f, Format.fill(W.page, { a = InviteWindow.page, b = pages }), px + 20, dy, 30, { align = "center", color = C.dim })
			Ui.button(f, ">", px + 50, dy - 3, 20, function()
				InviteWindow.page = math.min(pages, InviteWindow.page + 1)
				view.refresh()
			end, { h = 16 }).frame.Name = "PageNext"
		end
		local sel = InviteWindow.sel
		local selText = nil
		if #v.friends == 0 then
			Ui.text(f, W.friendsNone, 0, y + 20, w, { lines = 2, line = 12, color = C.dim })
		end
		local nx, cx0 = 110, 160
		local cw = math.floor((w - cx0 - 3 * 4) / 4)
		for i = 1, per do
			local idx = (InviteWindow.page - 1) * per + i
			local e = v.friends[idx]
			if not e then
				break
			end
			local ry = y + 14 + (i - 1) * L.row
			Ui.text(f, if e.n ~= "" then e.n else "?", 0, ry + 4, nx, { color = C.text })
			Ui.text(f, if e.lv > 0 then Format.fill(W.friendLv, { lv = e.lv }) else W.friendNew, nx + 2, ry + 4, cx0 - nx - 4, { color = C.dim })
			for k, c in e.cells do
				local x = cx0 + (k - 1) * (cw + 4)
				local edge = cell(f, x, ry, cw, L.row - 4, c.st, ("Friend_%d_%d"):format(idx, c.lv))
				Ui.text(edge, if c.st == "wait" then Format.fill(W.at, { n = c.lv }) else stateText(c.st), 0, 4, cw, { align = "center", color = stateColor(c.st) })
				local picked = sel and sel.k == "friend" and sel.u == e.u and sel.lv == c.lv
				if picked then
					selText = Format.fill(W.detail, { name = e.n, lv = c.lv, what = Winter.giftText((Invite.FRIEND[c.lv] or {}).give or {}) })
				end
				Ui.hit(edge).Activated:Connect(function()
					InviteWindow.sel = { k = "friend", u = e.u, lv = c.lv }
					if c.st == "take" then
						act("friend", { u = e.u, lv = c.lv })
					else
						view.refresh()
					end
				end)
			end
		end
		-- 고른 칸의 글(없으면 비운다 · 장 단추가 있으면 그 앞까지)
		if selText then
			Ui.text(f, selText, 0, dy, if pages > 1 then w - 76 else w, { color = C.text })
		end
		-- 모은 칭호
		local hy = Y.endY - L.cum - 14
		Ui.text(f, W.cumHead, 0, hy, 150, { color = hex(L.gold) })
		Ui.text(f, Format.fill(W.cumRule, { lv = D.cumLv }) .. " · " .. tostring(v.cumN), 150, hy, w - 150, { align = "right", color = C.dim })
		local n = #v.cum
		local gw = math.floor((w - (n - 1) * 6) / n)
		for i, c in v.cum do
			local x = (i - 1) * (gw + 6)
			local edge = cell(f, x, hy + 14, gw, L.cum, c.st, "Cum_" .. c.n)
			local r = Invite.CUM[c.n]
			local tid = r and r.give[1] and r.give[1].id
			local def = tid and Titles.def(tid)
			Ui.text(edge, if def then def.name else "", 0, 3, gw, { align = "center", color = if def and def.color then hex(def.color) else C.text })
			Ui.text(edge, Format.fill(W.cumCell, { n = c.n }) .. " · " .. stateText(c.st), 0, 16, gw, { align = "center", color = stateColor(c.st) })
			Ui.hit(edge).Activated:Connect(function()
				InviteWindow.sel = { k = "cum", n = c.n }
				if c.st == "take" then
					act("cum", c.n)
				else
					view.refresh()
				end
			end)
		end
	end

	-- ---------- 「새 친구」 ----------
	local function buildFresh(f: Frame, v)
		local y = Y.body
		field = nil
		if v.linked then
			Ui.text(f, if v.byName then Format.fill(W.linkedBy, { name = v.byName }) else W.linkedAnon, 0, y, w, { color = hex(L.mint) })
		elseif v.canLink then
			Ui.text(f, W.codeHead, 0, y, w, { color = hex(L.gold) })
			local box = Ui.field(f, 0, y + 14, w - 116, 22, W.placeholder)
			box.Name = "InviteCode"
			box.Text = typed
			box:GetPropertyChangedSignal("Text"):Connect(function()
				typed = box.Text
			end)
			field = box
			Ui.button(f, W.linkBtn, w - 110, y + 14, 110, function()
				local text = if field then field.Text else ""
				if string.gsub(text, "[%s%-]", "") == "" then
					note, noteTone = W.codeBad, C.red
					view.refresh()
					return
				end
				act("link", text)
			end, { h = 22, main = true }).frame.Name = "LinkBtn"
			Ui.text(f, Format.fill(W.freshRule, { d = D.linkDays }), 0, y + 40, w, { color = C.dim })
		else
			local why = if v.why == "notNew" then Format.fill(W.notNew, { m = D.from[2], d = D.from[3] })
				elseif v.why == "late" then Format.fill(W.late, { d = D.linkDays })
				else W.off
			Ui.text(f, why, 0, y, w, { lines = 2, line = 12, color = C.dim })
		end
		local hy = y + 58
		Ui.text(f, W.freshHead, 0, hy, 150, { color = hex(L.gold) })
		if not v.linked then
			Ui.text(f, W.freshWait, 150, hy, w - 150, { align = "right", color = C.dim })
		end
		local n = #v.fresh
		local gap = 6
		local cw = math.floor((w - gap * (n - 1)) / n)
		local sel = InviteWindow.sel
		local selR, nextR = nil, nil
		for i, c in v.fresh do
			local r = Invite.FRESH[c.lv]
			if c.st ~= "got" and not nextR then
				nextR = r
			end
			if sel and sel.k == "fresh" and sel.lv == c.lv then
				selR = r
			end
			local x = (i - 1) * (cw + gap)
			local edge = cell(f, x, hy + 14, cw, L.cell, c.st, "Fresh_" .. c.lv)
			Ui.text(edge, if c.lv == 0 then W.welcome else Format.fill(W.at, { n = c.lv }), 0, 3, cw, { align = "center", color = if c.st == "take" then hex(L.gold) else C.dim })
			local lead = r and leadPart(r.give)
			local icon, cnt = nil, nil
			if lead then
				icon, cnt = partOf(lead)
			end
			if icon and Ui.hasPic(icon) then
				local pic = Ui.pic(edge, icon, math.floor((cw - 24) / 2), 15)
				if c.st == "got" then
					pic.ImageTransparency = 0.6
				end
				if cnt and cnt > 1 then
					Ui.text(edge, Format.short(cnt), math.floor((cw - 24) / 2), 29, 26, { align = "right", outline = true })
				end
			end
			Ui.text(edge, stateText(c.st), 0, L.cell - 14, cw, { align = "center", color = stateColor(c.st) })
			Ui.hit(edge).Activated:Connect(function()
				InviteWindow.sel = { k = "fresh", lv = c.lv }
				if c.st == "take" then
					act("fresh", c.lv)
				else
					view.refresh()
				end
			end)
		end
		local r = selR or nextR or Invite.FRESH[D.fresh[#D.fresh].lv]
		if r then
			local head = if r.lv == 0 then W.welcome else Format.fill(W.at, { n = r.lv })
			Ui.text(f, head, 0, hy + 14 + L.cell + 6, 60, { color = hex(L.gold) })
			Ui.text(f, Winter.giftText(r.give), 62, hy + 14 + L.cell + 6, w - 62, { lines = 2, line = 12, color = C.text })
		end
	end

	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		scene.step(os.clock() - t0)
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	local seenReady: number? = nil
	function view.refresh(me: any?)
		-- 받을 것의 수가 바뀌었으면(친구가 이정표에 닿았다는 소식 · 레벨이 올랐다) 서버의 판을 다시 받아 온다
		if me and ctx.inviteFetch and me.ivReady ~= nil and me.ivReady ~= seenReady then
			local first = seenReady == nil
			seenReady = me.ivReady
			if not first then
				ctx.inviteFetch()
			end
		end
		local v = ctx.invite and ctx.invite()
		noteText:set(note or W.foot) -- (결과가 없으면 「보상은 모두 교환 불가 · 날짜는 한국 시간 자정에 바뀐다」)
		noteText:color(noteTone or C.dim)
		if v and InviteWindow.tab == nil then
			InviteWindow.tab = InviteWindow.pickTab(v)
		end
		local tab = InviteWindow.tab or "invite"
		for id, item in tabs do
			item:setOn(id == tab)
		end
		local sel = InviteWindow.sel
		local m = sig(v) .. "|" .. tab .. "|" .. tostring(InviteWindow.page) .. "|" .. sig(sel)
		if holder and drawn == m then
			return
		end
		drawn = m
		if holder then
			holder:Destroy()
		end
		holder = Ui.group(body, 0, 0, w, Y.endY, "Page")
		if not v then
			dText:set("")
			readyText:set("")
			togetherText:set("")
			Ui.text(holder :: Frame, W.off, 0, Y.body + 30, w, { align = "center", color = C.dim })
			return
		end
		dText:set(if not v.open then W.dOff
			elseif v.claimOnly then Format.fill(W.dClaim, { n = v.left })
			elseif v.left <= 0 then W.dLast
			else Format.fill(W.dLeft, { n = v.left }))
		readyText:set(if v.ready > 0 then Format.fill(W.readyN, { n = v.ready }) else "")
		togetherText:set(if v.together then Format.fill(W.togetherOn, { n = D.together }) else "")
		if tab == "friends" then
			buildFriends(holder :: Frame, v)
		elseif tab == "fresh" then
			buildFresh(holder :: Frame, v)
		else
			buildInvite(holder :: Frame, v)
		end
	end
	if ctx.inviteFetch then
		ctx.inviteFetch() -- 열 때 서버의 지금 판을 받아 온다(받으면 다시 그린다)
	end
	view.refresh()
	return view
end

return InviteWindow
