-- 병아리 지원의 창(이벤트 창의 배너 → 이 창 — 2026-12-05 S649 · 공방 js/lune/design/chick.js).
--  사용자: "아예기존 캐릭터가없는 신규유저들에게 병아리지원이벤트 상시적용되는거 설계해서 만들어봐"
--  위 = 그림 띠(봄 아침 하늘 · 해 · 풀밭 · 날리는 꽃잎 · 종종걸음 아기 병아리 셋 — 이벤트 창의 그림 판 ui/winterScene.luau의 봄 옵션) · 큰 제목 · 한 줄 · 지금의 사냥 경험치 덤
--  가운데 = 병아리 캐릭터의 지금(누구 · 몇 레벨) / 성장 보상 열세 칸(Lv.5 ~ 100 — 길 위의 마디: 받을 수 있는 칸을 누르면 그것 하나를 받는다 · 아니면 아래 칸에 그 보상의 글)
--  아래 = 병아리 출석 일곱 칸(들어온 날마다 한 칸 — 받을 수 있는 칸을 누르면 받는다) · 결과 한 줄. 셈 = shared/lune/sim/chick.luau(받기는 서버가 — ctx.chickDo)
--  (누르는 칸의 이름: 성장 Road_<레벨> · 출석 Att_<칸> — 시험 245)
--  S650: 아직 시작하지 않았지만 받을 수 있는 계정(모든 캐릭터가 Lv.50 이하 — 판의 open)에는 「새 캐릭터를 만들면 그 캐릭터가 병아리가 된다」 · 받을 보상만 보인다
--  S651: 시작한 지 5일 안이면(판의 pick) 아래 칸에 「이 캐릭터로 시작」(PickBtn → 묻기 PickYes · PickNo) — 정하면 지난 레벨의 보상 칸을 눌러 받는다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Chick = require(lune.sim.chick)
local Winter = require(lune.sim.winter)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)
local WinterScene = require(script.Parent.winterScene)

local ChickWindow = {}
local C = Ui.COLOR
local D = Chick.DATA
local W = Chick.WORDS
local L = D.look
local K = L.head
local BIND = "LuneChickWindow"
ChickWindow.sel = nil :: any -- 눌러 본 칸 { k = "lv" | "att", v = 레벨 | 칸 } (아래 칸에 그 보상의 글 — 없으면 다음 보상)
ChickWindow.PARADE = { "pet_chick", "pet_chick", "pet_chick" } -- 띠에 서는 병아리(같은 펫 셋 — 장이 엇갈려 따로 움직인다 · 그림이 있을 때만)

-- 치수(창의 속): 위 띠 · 지금 줄 · 길(마디 · 레벨 글) · 보상 글 칸 · 출석 머리 · 출석 칸 · 결과 줄
local Y = {}
Y.status = K.h + 6
Y.line = K.h + 62 -- 길의 줄(마디의 가운데 — 마디 칸의 위 = 줄 - 28이 「성장 보상」 글 아래에 오게: 54면 글이 Lv.5 그림에 겹쳤다 · 2026-12-05 그려 보고)
Y.detail = K.h + 98
Y.detailH = 40
Y.attHead = Y.detail + Y.detailH + 8
Y.att = Y.attHead + 16
Y.attH = 62
Y.note = Y.att + Y.attH + 6
ChickWindow.Y = Y

function ChickWindow.size()
	return L.w, Y.note + Ui.M.small + 2
end

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 보상 하나의 그림(장비 = 갑옷 그림 · 칭호는 없다) · 수
local function partOf(r): (string?, number?)
	local icon = Winter.partIcon(r)
	if r.k == "gear" then
		icon = "a_suit2"
	end
	local n = if (r.k == "dust" or r.k == "potion" or r.k == "item") then (r.n or 1) else nil
	return icon, n
end
-- 앞에 내세울 보상(펫 > 이름표 > 장비 > 물건 > 달가루 > 물약)
local function leadPart(list)
	local rank = { pet = 1, mount = 1, ntag = 2, gear = 3, item = 4, dust = 5, potion = 6, title = 7 }
	local best, br = nil, 99
	for _, r in list do
		local k = rank[r.k] or 9
		if k < br then
			best, br = r, k
		end
	end
	return best
end
ChickWindow.leadPart = leadPart

-- 화면의 판(v = Chick.view)으로: 그 레벨의 칸을 받았나 · 받을 수 있나
function ChickWindow.lvState(v, lv: number): string
	if table.find(v.got, lv) then
		return "got"
	elseif v.mine and (v.lv or 0) >= lv then
		return "take"
	end
	return "wait"
end
function ChickWindow.attState(v, k: number): string
	if table.find(v.ag, k) then
		return "got"
	elseif v.mine and k <= v.an then -- (병아리 캐릭터로만 — 2026-12-06 S656 · server Chick.takeAtt도 같다)
		return "take"
	end
	return "wait"
end

function ChickWindow.build(body: Frame, ctx, w: number, _h: number)
	local view = {}
	local holder: Frame? = nil
	local note, noteTone = nil, nil
	local busy = false
	local asking = false -- 「이 캐릭터로 시작」을 눌러 한 번 더 묻는 중(S651)
	local drawn: string? = nil
	local t0 = os.clock()

	-- ---------- 그림 띠 ----------
	local headF = Ui.group(body, 0, 0, w, K.h, "Head")
	headF.ClipsDescendants = true
	local scene = WinterScene.new(headF, 0, 0, w, K.h, { ground = K.ground, dot = K.dot, sky = L.sky, land = L.land, sun = L.sun, moon = { L.sun.x, L.sun.y, L.sun.r },
		flakes = L.petals.n, flakeColor = L.petals.color, stars = false, name = "Scene" })
	do -- 병아리 셋(오른쪽 — 해 앞까지)
		local rw = scene.rowWidth(ChickWindow.PARADE, 6)
		if rw > 0 then
			scene.row(ChickWindow.PARADE, w - 34 - rw, 6)
		end
	end
	Ui.text(headF, W.title, 15, K.titleY + 1, 200, { font = "title", color = hex(L.titleShade) })
	Ui.text(headF, W.title, 14, K.titleY, 200, { font = "title", color = hex(L.title) })
	Ui.text(headF, Format.fill(W.line, { lv = D.grad }), 14, K.subY, w - 150, { color = hex(L.sub), outline = true })
	local xpBack = Ui.box(headF, 12, K.xpY - 2, 200, 16, hex(L.titleShade))
	xpBack.BackgroundTransparency = 0.35
	local xpText = Ui.text(headF, "", 16, K.xpY + 1, 260, { color = hex(L.xp) })

	-- ---------- 결과 줄 ----------
	local noteText = Ui.text(body, "", 0, Y.note, w, { color = C.dim })

	local function act(action: string, a: any)
		if busy or not ctx.chickDo then
			return
		end
		busy = true
		task.spawn(function()
			local res = ctx.chickDo(action, a)
			busy = false
			if res and res.msg then
				note, noteTone = res.msg, if res.ok then C.green else C.red
			end
			view.refresh()
		end)
	end

	-- 칸(카드)
	local function card(parent: Instance, x: number, y: number, cw: number, ch: number, hot: boolean?): Frame
		local f = Ui.box(parent, x, y, cw, ch, hex(if hot then L.chipHot else L.chip))
		Ui.box(f, 0, 0, cw, 1, if hot then hex(L.chick) else C.line)
		return f
	end

	local function build(v)
		local f = holder :: Frame
		-- 지금 줄: 누구(병아리 캐릭터) · 받을 것
		local status = if v.pick then Format.fill(W.pickStatus, { name = v.name or "", lv = v.lv or 1 }) -- (시작한 지 5일 안 — 이 캐릭터로 정할 수 있다 · S651)
			elseif v.open then W.openStatus -- (아직 시작하지 않았지만 받을 수 있는 계정 — S650)
			elseif v.mine then Format.fill(W.mine, { name = v.name or "", lv = v.lv or 1 })
			elseif v.name then Format.fill(W.other, { name = v.name })
			else W.none
		Ui.text(f, status, 0, Y.status, w - 70, { color = if v.mine or v.open then hex(L.chick) else C.text })
		if v.ready > 0 then
			Ui.text(f, Format.fill(W.readyN, { n = v.ready }), w - 66, Y.status, 66, { align = "right", color = C.accent })
		end
		-- 성장 보상의 길(마디 열셋을 고르게 — 레벨대로 놓으면 앞쪽 다섯이 겹친다)
		Ui.text(f, W.roadHead, 0, Y.status + 16, 120, { color = hex(L.gold) })
		if v.pick then -- 누가 받나(시작한 지 5일 안 · 레벨 상관없이 — S651)
			Ui.text(f, Format.fill(W.pickRule, { n = D.newDays }), 120, Y.status + 16, w - 120, { align = "right", color = C.dim })
		elseif v.open then -- 누가 받나(모든 캐릭터가 Lv.50 이하인 계정 · 한 번)
			Ui.text(f, Format.fill(W.openRule, { lv = D.openMax }), 120, Y.status + 16, w - 120, { align = "right", color = C.dim })
		end
		local n = #D.levels
		local x0, x1, ly = 18, w - 18, Y.line
		local step = (x1 - x0) / math.max(1, n - 1)
		local function px(i: number): number
			return math.floor(x0 + step * (i - 1) + 0.5)
		end
		Ui.box(f, x0, ly, x1 - x0, 4, C.line)
		if v.lv then -- 지금 레벨까지 불빛(마디 사이는 그 사이의 레벨로 나눈다)
			local fill = x0
			for i, r in D.levels do
				if v.lv >= r.lv then
					fill = px(i)
				elseif i > 1 then
					local prev = D.levels[i - 1].lv
					if v.lv > prev then
						fill = math.floor(px(i - 1) + (px(i) - px(i - 1)) * (v.lv - prev) / (r.lv - prev) + 0.5)
					end
					break
				end
			end
			if fill > x0 then
				Ui.box(f, x0, ly, fill - x0, 4, hex(L.chick))
			end
		end
		local nextR, selR = nil, nil
		local sel = ChickWindow.sel
		for i, r in D.levels do
			local st = ChickWindow.lvState(v, r.lv)
			if st ~= "got" and not nextR then
				nextR = r
			end
			local picked = sel ~= nil and sel.k == "lv" and sel.v == r.lv
			if picked then
				selR = r
			end
			local nx = px(i)
			local cellF = Ui.box(f, nx - 13, ly - 28, 26, 50, hex(if st == "take" then L.chipHot else L.chip))
			cellF.Name = "Road_" .. r.lv
			cellF.BackgroundTransparency = if st == "take" or picked then 0 else 1
			if st == "take" then
				Ui.box(cellF, 0, 0, 26, 1, hex(L.gold))
				Ui.box(cellF, 0, 49, 26, 1, hex(L.gold))
			end
			Ui.hit(cellF).Activated:Connect(function()
				ChickWindow.sel = { k = "lv", v = r.lv }
				if st == "take" then
					act("take", r.lv)
				else
					view.refresh()
				end
			end)
			local node = Ui.box(f, nx - 5, ly - 3, 10, 10, if st == "got" then C.green elseif st == "take" then hex(L.chick) else C.line)
			Ui.box(node, 2, 2, 6, 6, if st == "got" then C.green elseif st == "take" then hex(L.gold) else hex(L.chip))
			local lead = leadPart(r.give)
			local icon = lead and partOf(lead)
			if icon and Ui.hasPic(icon) then
				local ic = Ui.smallIcon(f, icon, nx - 9, ly - 26)
				if st == "got" then
					ic.ImageTransparency = 0.55
				end
			end
			Ui.text(f, tostring(r.lv), nx - 15, ly + 10, 30, { align = "center", color = if st == "got" then C.green elseif st == "take" then hex(L.chick) else C.dim })
		end
		-- 아래 칸: 눌러 본 것(없으면 다음 성장 보상)의 글
		local dk = card(f, 0, Y.detail, w, Y.detailH, v.pick)
		dk.Name = "Detail"
		local head, give
		if v.pick then
			-- 시작한 지 5일 안(S651): 「이 캐릭터로 시작」(정하기 전에는 늘 이 칸) — 누르면 한 번 더 묻는다(바꾸지 못한다) · 정하면 지난 레벨의 보상 칸을 눌러 받는다
			if asking then
				Ui.text(dk, Format.fill(W.pickAsk, { name = v.name or "", lv = v.lv or 1 }), 8, 5, w - 16 - 176, { lines = 2, line = 12, color = C.text })
				Ui.button(dk, W.pickYes, w - 8 - 166, 8, 80, function()
					asking = false
					act("pick", false)
				end, { h = 24, main = true }).frame.Name = "PickYes"
				Ui.button(dk, W.pickNo, w - 8 - 80, 8, 80, function()
					asking = false
					view.refresh()
				end, { h = 24 }).frame.Name = "PickNo"
			else
				Ui.text(dk, W.pickHead, 8, 4, 140, { color = hex(L.gold) })
				local ly2 = 17
				if (v.pct or 0) > 0 then -- (「이 캐릭터로 시작하면」 아래에 「이 캐릭터: …」를 또 쓰지 않게 — 「사냥 경험치 +20% · Lv.99까지」 · 2026-12-05 그려 보고)
					Ui.text(dk, if v.to then Format.fill(W.xpLine, { n = v.pct, lv = v.to }) else Format.fill(W.xpNow, { n = v.pct }), 8, ly2, w - 16 - 132, { color = C.text })
					ly2 += 11
				end
				if (v.can or 0) > 0 then
					Ui.text(dk, Format.fill(W.pickGifts, { n = v.can }), 8, ly2, w - 16 - 132, { color = C.text })
				end
				Ui.button(dk, W.pickBtn, w - 8 - 124, 8, 124, function()
					asking = true
					view.refresh()
				end, { h = 24, main = true }).frame.Name = "PickBtn"
			end
		elseif sel and sel.k == "att" then
			head, give = Format.fill(W.attDay, { n = sel.v }), D.attend.rewards[sel.v]
		else
			local r = selR or nextR or D.levels[#D.levels]
			head, give = if selR then Format.fill(W.at, { n = r.lv }) else Format.fill(W.next, { n = r.lv }), r.give
		end
		if head then
			Ui.text(dk, head, 8, 5, 140, { color = hex(L.gold) })
			Ui.text(dk, Winter.giftText(give or {}), 8, 19, w - 16, { color = C.text, lines = 2, line = 12 })
		end
		-- 병아리 출석
		Ui.text(f, W.attHead, 0, Y.attHead, 120, { color = hex(L.gold) })
		Ui.text(f, if v.today and v.an < D.attend.days then W.attToday else W.attLine, 110, Y.attHead, w - 110, { align = "right", color = C.dim })
		local days = D.attend.days
		local gap = 6
		local cw = math.floor((w - gap * (days - 1)) / days)
		for k = 1, days do
			local st = ChickWindow.attState(v, k)
			local big = table.find(D.attend.big, k) ~= nil
			local cx = (k - 1) * (cw + gap)
			local edge = Ui.box(f, cx, Y.att, cw, Y.attH, if st == "take" then hex(L.gold) elseif big then hex(L.chick) else C.line)
			edge.Name = "Att_" .. k
			Ui.box(edge, 1, 1, cw - 2, Y.attH - 2, hex(if st == "take" then L.chipHot else L.chip))
			Ui.text(edge, Format.fill(W.attDay, { n = k }), 0, 4, cw, { align = "center", color = if st == "take" then hex(L.gold) else C.dim })
			local lead = leadPart(D.attend.rewards[k])
			local icon, cnt = nil, nil
			if lead then
				icon, cnt = partOf(lead)
			end
			if icon and Ui.hasPic(icon) then
				local pic = Ui.pic(edge, icon, math.floor((cw - 24) / 2), 17)
				if st == "got" then
					pic.ImageTransparency = 0.6
				end
				if cnt and cnt > 1 then
					Ui.text(edge, Format.short(cnt), math.floor((cw - 24) / 2), 31, 26, { align = "right", outline = true })
				end
			end
			Ui.text(edge, if st == "got" then W.stateGot elseif st == "take" then W.stateTake else W.stateWait, 0, Y.attH - 14, cw, { align = "center", color = if st == "got" then C.green elseif st == "take" then hex(L.gold) else C.off })
			Ui.hit(edge).Activated:Connect(function()
				ChickWindow.sel = { k = "att", v = k }
				if st == "take" then
					act("att", k)
				else
					view.refresh()
				end
			end)
		end
	end

	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value, function()
		scene.step(os.clock() - t0)
	end)
	function view.destroy()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end

	-- me가 와도(내 상태 — 자주 온다) 판 · 고른 칸 · 결과가 같으면 다시 짓지 않는다(누르는 도중에 칸이 사라지지 않게 — 2026-11-24 규칙)
	local fetchedFor: string? = nil
	function view.refresh(_me: any?)
		local v = ctx.chick and ctx.chick()
		-- 내 상태(레벨 · 출석 칸 수)가 판과 다르면 서버의 판을 다시 받아 온다(레벨이 오르거나 날이 바뀌었다 — 받으면 다시 그린다)
		local me = ctx.me and ctx.me()
		if v and me and ctx.chickFetch then
			local ckAn = if typeof(me.ck) == "table" then me.ck.an else nil
			local meOpen = typeof(me.ck) == "table" and me.ck.open == true
			local want = ("%s/%s/%s"):format(tostring(me.level), tostring(ckAn), tostring(meOpen))
			-- (「새 캐릭터로 시작」이 끝났다 — 레벨이 Lv.50을 넘었다 — 도 다시 받는다 · S650)
			if (((v.mine or v.pick) and me.level ~= v.lv) or (ckAn ~= nil and ckAn ~= v.an) or (v.open == true) ~= meOpen) and fetchedFor ~= want then
				fetchedFor = want
				ctx.chickFetch()
			end
		end
		noteText:set(note or "")
		noteText:color(noteTone or C.dim)
		local sel = ChickWindow.sel
		local m = if v
			then ("%s|%s|%s|%s|%s|%s|%s|%s|%s"):format(tostring(v.mine), tostring(v.lv), table.concat(v.got, ","), tostring(v.an), table.concat(v.ag, ","), tostring(v.today), tostring(v.pct), tostring(v.name), tostring(v.open))
				.. ("|%s|%s|%s"):format(tostring(v.pick), tostring(v.can), tostring(asking))
			else "none"
		m ..= "|" .. (if sel then sel.k .. tostring(sel.v) else "-")
		if holder and drawn == m then
			return
		end
		drawn = m
		if holder then
			holder:Destroy()
		end
		holder = Ui.group(body, 0, 0, w, Y.note, "Page")
		if not v then
			xpText:set("")
			Ui.text(holder :: Frame, W.off, 0, Y.status + 30, w, { align = "center", color = C.dim })
			return
		end
		-- 띠의 경험치 덤 줄
		local xpLine = if v.mine and v.pct > 0 then (if v.to then Format.fill(W.xpLine, { n = v.pct, lv = v.to }) else Format.fill(W.xpNow, { n = v.pct })) -- (한 틀로 — 둘을 이으면 영문이 「Until Hunting EXP …」로 잘못 옮겨졌다)
			elseif v.pick then (if (v.pct or 0) > 0 then Format.fill(W.pickXp, { n = v.pct }) else "") -- (이 캐릭터로 정하면 받을 덤 — S651)
			elseif v.open then Format.fill(W.openXp, { n = Chick.xpPct(1) }) -- (새 캐릭터가 받을 덤 — S650)
			elseif v.gd then W.xpDone
			else ""
		xpText:set(xpLine)
		xpBack.Visible = xpLine ~= ""
		xpBack.Size = UDim2.fromOffset(math.max(20, Ui.measure(xpLine) + 10), 16)
		build(v)
	end
	if ctx.chickFetch then
		ctx.chickFetch() -- 열 때 서버의 지금 판을 받아 온다(받으면 다시 그린다)
	end
	view.refresh()
	return view
end

return ChickWindow
