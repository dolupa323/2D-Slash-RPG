-- 루돌프 레이싱의 화면(2026-12-08 S680 사용자: "루돌프레이싱 개발들어가고 다른 래이싱게임들 참고해서만들면된다 크레이지아케이드 레이싱맵같은거").
--  셈 = shared/lune/sim/race.luau · 서버 = server/lune/modules/raceGame.luau(RaceEv 패킷) · 수 · 말 · 화면의 치수 = 공방 design/winter.js WINTER.xmas.race(hud · look · marks · words).
--  화면 틀(HUD):
--   위 가운데의 판 = 내 등수(크게) · 「바퀴 2/3」 · 「다음 1」(마지막 바퀴의 끝이면 「다음 Final」) · 시간 / 그 아래 아이템 칸(그림 · 이름 · 「Z 쓰기」 — 폰은 칸을 누른다)
--   오른쪽 = 등수 목록(크레이지아케이드처럼 등수대로 — 0.5초마다 서버가 알린다 · 나는 금빛 · 골인한 사람은 기록 · 나간 사람은 흐리게)
--   가운데 큰 글 = 3 · 2 · 1 · 출발! · 「마지막 바퀴!」 · 「골인! 1등 · 1:45.00」 · 맞음 · 미끄러짐 · 방패가 막음(작은 줄)
--   끝 = 결과판(등수 · 이름 · 기록 · 눈꽃 · 오늘의 판 · 오늘의 기록) · 「나가기」 · 「n초 뒤 돌아간다」 / 기다리는 동안 = 위 가운데의 띠(「기다리는 사람 2/8 · 출발까지 12초」 · 「그만」)
--  맵 위(레이스의 방 — 캐릭터 뒤 · 땅 앞 층 21): 체크포인트(Start = 문 · 1 ~ 4 = 깃발 — 코스 맵의 소품 그림) · 다음 것 위에 금빛 마름모 · Start가 Final이 되면 체크 무늬 띠 ·
--   선물 상자(빨간 상자 · 금빛 끈 — 주우면 boxBack초 뒤 다시) · 깔린 빙판 · 얼음길의 반짝임 · 날아가는 눈덩이.
--  몸놀림(boot.luau가 부른다 — RaceView.input): 출발 전에는 서 있는다 · 맞으면 멈칫 · 빠르기 = 레이스의 빠르기 x (당근 · 얼음길). 기술 · 탄 채 대쉬 · 탈것 내리기는 막는다(boot)
--  마지막 바퀴: 내 캐릭터가 하얗게 깜빡인다(RaceView.flashing — boot가 그리는 몸에 흰 실루엣)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Race = require(lune.sim.race)
local Format = require(lune.ui.format)
local ASSETS = require(lune.data["assets.generated"])
local Stage = require(script.Parent.stage)
local Sprite = require(script.Parent.sprite)
local Ui = require(script.Parent.ui.ui)

local RaceView = {}
local D = Race.DATA
local W = D.words
local H = D.hud
local LK = D.look
local C = Ui.COLOR
local M = Ui.M
local ART = D.art or {} -- 그림(design/ambient.js의 amb_xr_* — 체크포인트 깃발 1 ~ 4 · 선물 상자 · 눈덩이 · 빙판 · 아이템 칸 그림 · 2026-12-08)
RaceView.Z = 21 -- 맵 틀 안의 층(땅 20 위 · 캐릭터 50 아래 — 「맵의 것은 캐릭터 앞에 그리지 않는다」)
RaceView.clock = function(): number
	return os.clock()
end

local function hex(h: string): Color3
	return Color3.fromHex(h)
end

-- 지금의 판(레이스의 방에 들어간 뒤 · 결과를 본 뒤 「bye」까지)
local R = nil
RaceView.queue = nil :: any -- 줄에 선 동안: { n, max, leftAt, at }
local opts = nil -- init이 받은 것: { invoke(action, a) → 서버의 대답, keyText() → 줍기 키의 이름, touch() → 폰인가, note(글) }
local hud = nil
local world = nil -- 맵 위의 그림(레이스의 방에 들어설 때 짓는다)

-- ---------- 셈 ----------
function RaceView.state()
	return R
end
-- 레이스의 방 안인가(그 방의 장면이 열려 있다)
function RaceView.active(): boolean
	return R ~= nil and world ~= nil and world.key == R.key
end
-- 내 거울(서버의 셈과 같은 칸 — Race.speedMul이 읽는다)
local function me()
	return R
end
-- 지금 달리는 중인가(출발 신호 뒤 · 골인 전)
local function running(now: number): boolean
	return R ~= nil and R.goAt ~= nil and now >= R.goAt and R.phase ~= "end" and not R.fin
end
-- 맞아서 멈칫한 동안인가
local function stunned(now: number): boolean
	return R ~= nil and now >= (R.stunAt or -1) and now < (R.stunTill or 0)
end
RaceView.stunned = function(): boolean
	return stunned(RaceView.clock())
end
-- 마지막 바퀴의 하얀 깜빡임(골인 전까지)
function RaceView.flashing(): boolean
	if not RaceView.active() or not R.finalAt or R.fin then
		return false
	end
	local t = RaceView.clock() - R.finalAt
	return t >= 0 and (t % D.flash.every) < D.flash.on
end

-- 몸놀림(boot의 걸음 — 기술 · 밀림을 뺀 보통 걸음일 때): input을 고쳐 돌려준다
function RaceView.input(input, body)
	if not RaceView.active() then
		return input
	end
	local now = RaceView.clock()
	input.vx = nil
	input.float = false
	if R.phase == "end" or R.fin then
		input.speed = D.speed
		return input
	end
	if not running(now) or stunned(now) then
		input.mx = 0 -- 출발 전 · 멈칫: 서 있는다(뛰기는 된다 — 출발 전에는 제자리에서)
		if stunned(now) then
			input.jump = false
		end
		input.speed = D.speed
		return input
	end
	-- 얼음길(서버와 같은 셈 — 발이 그 줄 위)
	for _, p in D.pads do
		if body.x >= p[1] and body.x <= p[2] and math.abs(body.y - p[3]) <= 1 then
			R.padTill = now + D.pad.t
		end
	end
	input.speed = Race.speedMul(me(), now)
	return input
end

-- 든 아이템을 쓴다(줍기 키 · 폰의 상호작용 단추 · 아이템 칸)
function RaceView.use(dir: number)
	if not RaceView.active() or not R.item or R.using then
		return
	end
	R.using = true
	task.spawn(function()
		local res = opts and opts.invoke("use", dir)
		if R then
			R.using = false
			if res and res.ok then
				local now = RaceView.clock()
				R.item = nil
				if res.k == "carrot" and res.t then
					R.boostTill = now + res.t
				elseif res.k == "bell" and res.t then
					R.bellTill = now + res.t
				end
			elseif res and res.msg then
				RaceView.say(res.msg, nil, 1.2)
			end
		end
	end)
end
function RaceView.hasItem(): boolean
	return RaceView.active() and R.item ~= nil
end

-- 가운데 큰 글(text · 아래 작은 줄 sub · secs초)
function RaceView.say(text: string, sub: string?, secs: number?, color: Color3?)
	if not hud then
		return
	end
	hud.msgUntil = RaceView.clock() + (secs or 1.5)
	hud.msgShade:set(text)
	hud.msg:set(text)
	hud.msg:color(color or hex(LK.gold))
	hud.msgSub:set(sub or "")
end

-- ---------- 화면 틀 ----------
local function nameOf(uid: any): string
	local r = R and R.racers[uid]
	return if r then r.name else "?"
end
local function itemName(k: string?): string
	return if k then (W[k] or k) else W.noItem
end
-- 아이템의 색(이름의 글 색 · 그림이 없을 때의 칸 안 표시 — 제가 정한 것)
local ITEM_COLOR = { carrot = "#FF9F43", snowball = "#F4F8FF", ice = "#9FD8FF", bell = "#FFD27A" }
-- 그림이 실렸으면 그 이름(없으면 nil — 색 상자로 그린다)
local function artOf(id: string?): string?
	return if id and Sprite.has(id) then id else nil
end

function RaceView.init(root: Frame, options)
	opts = options
	hud = {}
	-- 위 가운데의 판
	local T = H.top
	local top = Stage.place(root, "RaceTop", "tc", math.floor((Stage.REF_W - T.w) / 2), T.y, T.w, T.h)
	top.Visible = false
	Ui.panel(top, 0, 0, T.w, T.h)
	hud.top = top
	-- 세 칸: 내 등수(크게) / 「/ 4」 · 바퀴 / 다음 체크포인트 · 시간 / 끝까지 남은 초(1등이 들어온 뒤)
	hud.place = Ui.text(top, "", 6, 6, 50, { font = "body", color = hex(LK.gold), align = "center" })
	hud.placeOf = Ui.text(top, "", 6, 22, 50, { color = C.dim, align = "center" })
	hud.lap = Ui.text(top, "", 60, 6, 82, { font = "body" })
	hud.next = Ui.text(top, "", 60, 22, 82, { color = hex(LK.gold) })
	hud.time = Ui.text(top, "", T.w - 94, 6, 86, { font = "body", align = "right" })
	hud.after = Ui.text(top, "", T.w - 94, 22, 86, { align = "right", color = hex(LK.red) })
	-- 아이템 칸(판 아래 가운데) — 폰은 칸을 눌러 쓴다
	local I = H.item
	local iw = I.s + 4 + 120
	local item = Stage.place(root, "RaceItem", "tc", math.floor((Stage.REF_W - iw) / 2), T.y + T.h + I.gap, iw, I.s)
	item.Visible = false
	hud.item = item
	local slot = Ui.box(item, 0, 0, I.s, I.s, C.line)
	hud.slotBack = Ui.box(slot, 1, 1, I.s - 2, I.s - 2, C.panel)
	hud.slotIn = Ui.box(slot, 7, 7, I.s - 14, I.s - 14, C.line)
	hud.itemPics = {} -- 아이템 칸의 그림(24점 — 칸 가운데 · 든 것만 보인다)
	for k, id in ART.item or {} do
		local a = artOf(id)
		if a then
			local sp = Sprite.new(slot, a, 2)
			sp:set("idle", 1, math.floor(I.s / 2), math.floor(I.s / 2), 1)
			sp.label.Visible = false
			hud.itemPics[k] = sp
		end
	end
	hud.itemName = Ui.text(item, "", I.s + 6, 3, 118, { font = "body", outline = true })
	hud.itemKey = Ui.text(item, "", I.s + 6, 19, 118, { outline = true, color = C.dim })
	local hit = Ui.hit(slot)
	hit.Activated:Connect(function()
		RaceView.use(if R and R.dir then R.dir else 1)
	end)
	-- 오른쪽 등수 목록
	local K = H.rank
	local rows = D.max
	local rh = K.pad * 2 + rows * K.row
	local rank = Stage.place(root, "RaceRank", "tr", Stage.REF_W - K.w - 6, K.y, K.w, rh)
	rank.Visible = false
	hud.rankPanel = Ui.part(rank, "uPanel", 0, 0, K.w, rh) -- (판 그림을 따로 쥔다 — 달리는 사람 수만큼 줄인다: fitRank)
	hud.rank = rank
	hud.rows = {}
	for i = 1, rows do
		local y = K.pad + (i - 1) * K.row
		hud.rows[i] = {
			n = Ui.text(rank, tostring(i), K.pad, y, 14, { color = C.dim, align = "right" }),
			name = Ui.text(rank, "", K.pad + 18, y, K.w - K.pad * 2 - 18 - 44, { raw = true }), -- (사람의 이름은 옮기지 않는다 — 영문 화면에서 「루나」가 「Luna」가 됐다: 오프라인 그림)
			tail = Ui.text(rank, "", K.w - K.pad - 44, y, 44, { align = "right", color = C.dim }),
		}
	end
	-- 가운데 큰 글
	local mw = 420
	local msgBox = Stage.place(root, "RaceMsg", "tc", math.floor((Stage.REF_W - mw) / 2), H.msg.y, mw, 48)
	msgBox.Visible = false
	hud.msgBox = msgBox
	hud.msgShade = Ui.text(msgBox, "", 1, 1, mw, { font = "title", align = "center", color = Color3.fromRGB(20, 16, 30) })
	hud.msg = Ui.text(msgBox, "", 0, 0, mw, { font = "title", align = "center" })
	hud.msgSub = Ui.text(msgBox, "", 0, 28, mw, { font = "body", align = "center", outline = true })
	hud.msgUntil = 0
	-- 결과판
	local E = H.result
	local eh = E.pad * 2 + M.body + 6 + (D.max + 1) * E.row + 8 + M.small + 4 + (E.board + 1) * E.row + 8 + M.button
	local res = Stage.place(root, "RaceResult", "tc", math.floor((Stage.REF_W - E.w) / 2), math.max(4, math.floor((Stage.REF_H - eh) / 2)), E.w, eh)
	res.Visible = false
	hud.resPanel = Ui.part(res, "uPanel", 0, 0, E.w, eh) -- (판 그림을 따로 쥔다 — 들어온 줄 수만큼 줄인다: fitResult)
	hud.res, hud.resH = res, eh
	hud.resTitle = Ui.text(res, W.result, 0, E.pad, E.w, { font = "body", align = "center", color = hex(LK.gold) })
	hud.resRows = {}
	local ry = E.pad + M.body + 6
	local cols = { place = E.pad, name = E.pad + 40, time = E.w - E.pad - 160, coin = E.w - E.pad - 80 } -- (영문 「Rank 8」 33점 · 「Snowflake ×150」 74점이 들도록 — 시험 254)
	for i = 1, D.max do
		local y = ry + i * E.row
		hud.resRows[i] = {
			place = Ui.text(res, "", cols.place, y, 36, { align = "right" }),
			name = Ui.text(res, "", cols.name, y, cols.time - cols.name - 6, { raw = true }),
			time = Ui.text(res, "", cols.time, y, 74),
			coin = Ui.text(res, "", cols.coin, y, 80, { align = "right", color = hex(LK.gold) }),
		}
	end
	local my = ry + (D.max + 1) * E.row + 4
	hud.resMine = Ui.text(res, "", E.pad, my, E.w - E.pad * 2, { color = C.text, lines = 1 })
	local by = my + M.small + 8
	hud.boardHead = Ui.text(res, W.board, E.pad, by, E.w - E.pad * 2, { color = hex(LK.gold) })
	hud.boardRows = {}
	for i = 1, E.board do
		hud.boardRows[i] = Ui.text(res, "", E.pad, by + i * E.row, E.w - E.pad * 2, { color = C.dim, raw = true }) -- (이름 · 기록 — 옮기지 않는다)
	end
	hud.boardNone = Ui.text(res, "", E.pad, by + E.row, E.w - E.pad * 2, { color = C.dim }) -- 「아직 기록이 없다」(옮기는 글)
	local fy = eh - E.pad - M.button
	hud.resBack = Ui.text(res, "", E.pad, fy + math.floor((M.button - M.small) / 2), E.w - 200, { color = C.dim })
	hud.again = Ui.button(res, W.again, E.w - E.pad - 180, fy, 86, function()
		RaceView.again()
	end)
	hud.out = Ui.button(res, W.out, E.w - E.pad - 86, fy, 86, function()
		RaceView.leave()
	end, { main = true })
	-- 기다리는 동안의 띠
	local Q = H.queue
	local q = Stage.place(root, "RaceQueue", "tc", math.floor((Stage.REF_W - Q.w) / 2), Q.y, Q.w, Q.h)
	q.Visible = false
	Ui.panel(q, 0, 0, Q.w, Q.h)
	hud.queue = q
	hud.qName = Ui.text(q, W.name, 8, math.floor((Q.h - M.small) / 2), 90, { color = hex(LK.gold) })
	hud.qText = Ui.text(q, "", 96, math.floor((Q.h - M.small) / 2), Q.w - 96 - 70)
	hud.qCancel = Ui.button(q, W.cancel, Q.w - 64, 2, 60, function()
		task.spawn(function()
			if opts then
				opts.invoke("cancel")
			end
			RaceView.queue = nil
		end)
	end, { h = Q.h - 4 })
end

-- 등수 목록의 높이 = 달리는 사람 수(여덟 줄 그대로면 다섯 명일 때 아래가 비어 보였다 — 2026-12-08 오프라인 그림으로 봄)
local function fitRank(n: number)
	local K = H.rank
	local rh = K.pad * 2 + math.max(1, n) * K.row
	hud.rank.Size = UDim2.fromOffset(K.w, rh)
	hud.rankPanel.Size = UDim2.fromOffset(K.w, rh)
end
-- 결과판의 높이 = 줄 수(n명 · 오늘의 기록 nb줄): 내 줄 · 오늘의 기록 · 단추를 그 아래로 당긴다(자리는 위쪽 그대로)
local function fitResult(n: number, nb: number)
	local E = H.result
	local ry = E.pad + M.body + 6
	local my = ry + (math.max(1, n) + 1) * E.row + 4
	local by = my + M.small + 8
	local fy = by + (math.max(1, nb) + 1) * E.row + 8
	local eh = fy + M.button + E.pad
	hud.resMine:move(E.pad, my)
	hud.boardHead:move(E.pad, by)
	for i, t in hud.boardRows do
		t:move(E.pad, by + i * E.row)
	end
	hud.boardNone:move(E.pad, by + E.row)
	hud.resBack:move(E.pad, fy + math.floor((M.button - M.small) / 2))
	hud.again.frame.Position = UDim2.fromOffset(E.w - E.pad - 180, fy)
	hud.out.frame.Position = UDim2.fromOffset(E.w - E.pad - 86, fy)
	hud.res.Size = UDim2.fromOffset(E.w, eh)
	hud.resPanel.Size = UDim2.fromOffset(E.w, eh)
	hud.resH = eh
end

-- 결과판의 「한 번 더」: 다시 줄을 선다(돌아간 뒤 다음 판으로)
function RaceView.again()
	task.spawn(function()
		local res = opts and opts.invoke("join")
		if res and res.msg then
			RaceView.say(res.msg, nil, 1.5, if res.ok then hex(LK.green) else hex(LK.red))
		end
		if hud and res and res.ok then
			hud.again:setEnabled(false)
		end
	end)
end
-- 「나가기」(도중이면 그 판에서 나간다 — 보상 없음)
function RaceView.leave()
	task.spawn(function()
		if opts then
			opts.invoke("out")
		end
	end)
end

-- ---------- 맵 위 ----------
local function clearWorld()
	if world then
		world.group:Destroy()
		world = nil
	end
end

-- 장면에 들어섰다(맵 틀이 새로 지어졌다): 레이스의 방이면 맵 위의 것을 짓는다 · 아니면 걷는다
function RaceView.enter(view, key: string, scene)
	clearWorld()
	RaceView.view = view
	if not view or not scene or not scene.race then
		if R and R.key ~= key then
			RaceView.bye() -- (레이스의 방을 떠났다 — 서버의 bye가 늦어도 화면을 걷는다)
		end
		return
	end
	local group = Stage.group(view.world, "Race", RaceView.Z)
	world = { key = key, group = group, gates = {}, boxes = {}, traps = {}, flies = {}, pads = {} }
	local sheet = ASSETS[scene.props] or ""
	local function prop(id: string, x: number, y: number, name: string): ImageLabel?
		local r = scene.rects and scene.rects[id]
		if not r then
			return nil
		end
		local label = Stage.image(group, name, sheet, r.w, r.h)
		label.ImageRectOffset = Vector2.new(r.x, r.y)
		label.ImageRectSize = Vector2.new(r.w, r.h)
		label.Position = UDim2.fromOffset(math.floor(x - r.w / 2 + 0.5), y - r.h + 1)
		label.ZIndex = 1
		return label
	end
	-- 체크포인트
	for i, cp in D.cps do
		local y = if cp.lane == "top" then D.path.upTop else D.path.upBottom
		local flagArt = if i > 1 then artOf(ART.cp and ART.cp[i - 1]) else nil
		local pic, gh = nil, 40
		if flagArt then
			local sp = Sprite.new(group, flagArt, 1)
			sp:set("idle", 1, cp.x, y, 1)
			pic, gh = sp, sp.char.oy or 46
		else
			pic = prop(if i == 1 then D.marks.start else D.marks.cp, cp.x, y, "Gate" .. i)
			local r = scene.rects and scene.rects[if i == 1 then D.marks.start else D.marks.cp]
			gh = if r then r.h else 40
		end
		-- 다음 체크포인트 위의 금빛 마름모
		local mark = Ui.box(group, cp.x - 3, y - gh - 12, 6, 6, hex(LK.gold))
		mark.Rotation = 45
		mark.ZIndex = 3
		mark.Visible = false
		-- Final의 체크 무늬 띠(Start 문 위)
		local checks = nil
		if i == 1 then
			checks = Ui.group(group, cp.x - 24, y - gh - 4, 48, 6, "Checks")
			checks.ZIndex = 2
			for k = 0, 11 do
				for row = 0, 1 do
					local c = Ui.box(checks, k * 4, row * 3, 4, 3, hex(if (k + row) % 2 == 0 then LK.check[1] else LK.check[2]))
					c.ZIndex = 2
				end
			end
			checks.Visible = false
		end
		world.gates[i] = { pic = pic, mark = mark, checks = checks, x = cp.x, y = y, top = y - gh - 12 }
	end
	-- 선물 상자(그림 — 없으면 빨간 상자 + 금빛 끈)
	local boxArt = artOf(ART.box)
	for i, b in D.boxes do
		if boxArt then
			local sp = Sprite.new(group, boxArt, 2)
			sp:set("idle", 1, b[1], b[2], 1)
			world.boxes[i] = { sp = sp, x = b[1], y = b[2] }
		else
			local w, h = D.boxW, D.boxH
			local f = Ui.box(group, b[1] - w / 2, b[2] - h, w, h, hex(LK.box))
			f.Name = "Box" .. i
			f.ZIndex = 2
			local v = Ui.box(f, math.floor(w / 2) - 1, 0, 2, h, hex(LK.ribbon))
			v.ZIndex = 3
			local hz = Ui.box(f, 0, math.floor(h / 2) - 1, w, 2, hex(LK.ribbon))
			hz.ZIndex = 3
			world.boxes[i] = { f = f, x = b[1], y = b[2] }
		end
	end
	-- 얼음길(발밑의 얇은 띠)
	for i, p in D.pads do
		local f = Ui.box(group, p[1], p[3] - 1, p[2] - p[1], 2, hex(LK.pad), 0.35)
		f.Name = "Pad" .. i
		f.ZIndex = 2
		world.pads[i] = f
	end
	if R and R.key == key then
		RaceView.showHud(true)
	end
end

-- 깔린 빙판 · 날아가는 눈덩이
local function addTrap(id: any, x: number, y: number, till: number)
	if not world then
		return
	end
	local trapArt = artOf(ART.trap)
	if trapArt then
		local sp = Sprite.new(world.group, trapArt, 2)
		sp:set("idle", 1, x, y + 1, 1)
		world.traps[id] = { sp = sp, till = till }
		return
	end
	local w = D.items.ice.w
	local f = Ui.box(world.group, x - w / 2, y - 3, w, 3, hex(LK.ice), 0.1)
	f.Name = "Trap" .. tostring(id)
	f.ZIndex = 2
	world.traps[id] = { f = f, till = till }
end
local function dropTrap(id: any)
	local t = world and world.traps[id]
	if t then
		if t.sp then
			t.sp:destroy()
		else
			t.f:Destroy()
		end
		world.traps[id] = nil
	end
	if R then
		R.traps[id] = nil
	end
end

-- ---------- 서버의 알림(RaceEv) ----------
function RaceView.showHud(on: boolean)
	if not hud then
		return
	end
	local board = on and not (R and R.phase == "end") -- (결과판이 떠 있으면 위의 판 · 아이템 칸 · 등수 목록은 숨긴다 — 결과판에 다 있다)
	hud.top.Visible = board
	hud.item.Visible = board
	hud.rank.Visible = board
	if not on then
		hud.res.Visible = false
		hud.msgBox.Visible = false
	end
end

function RaceView.bye()
	R = nil
	RaceView.showHud(false)
	if opts and opts.final then
		opts.final(false)
	end
	if RaceView.view and RaceView.view.camLead then
		RaceView.view.camLead = 0
	end
end

function RaceView.on(kind: string, v: any)
	local now = RaceView.clock()
	if typeof(v) ~= "table" then
		v = {}
	end
	if kind == "queue" then
		RaceView.queue = if v.at then { n = v.n, max = v.max, leftAt = now + (v.left or 0), at = v.at } else nil
	elseif kind == "msg" then
		if opts and opts.note and v.text then
			opts.note(v.text)
		end
	elseif kind == "start" then
		RaceView.queue = nil
		R = { id = v.id, key = v.key, me = v.me, racers = {}, order = {}, stand = {}, phase = "load", goAt = nil, k = 0, item = nil, boostTill = 0, padTill = 0, stunAt = -9, stunTill = 0, bellTill = 0,
			fin = nil, place = nil, finalAt = nil, result = nil, closeAt = nil, boxes = {}, traps = {}, afterAt = nil, dir = 1 }
		for _, r in v.racers or {} do
			R.racers[r.uid] = { name = r.name, cls = r.cls, gx = r.gx }
			table.insert(R.order, r.uid)
			R.stand[r.uid] = { k = 0 }
		end
		if hud then
			hud.again:setEnabled(true)
			fitRank(#R.order)
		end
		if world and world.key == R.key then
			RaceView.showHud(true)
		end
		RaceView.say(W.start, W.loading, 3)
	elseif not R then
		return
	elseif kind == "count" then
		R.phase = "count"
		R.goAt = now + (v.go or D.count)
	elseif kind == "st" then
		if R.goAt and now >= R.goAt then
			R.phase = "run"
		end
		R.order = {}
		for _, e in v.list or {} do
			table.insert(R.order, e.uid)
			R.stand[e.uid] = { k = e.k, place = e.place, fin = e.fin, left = e.left }
		end
		R.afterAt = if v.after then now + v.after else nil
	elseif kind == "me" then
		if v.k == "cp" then
			R.k += 1
		elseif v.k == "lap" then
			if (v.n or 1) > 1 then
				RaceView.say(Format.fill(W.lap, { n = v.n, m = D.laps }), nil, 1.2, C.text)
			end
		elseif v.k == "final" then
			R.finalAt = now
			RaceView.say(W.final, nil, 2, hex(LK.red))
			if opts and opts.final then
				opts.final(true)
			end
		elseif v.k == "box" then
			R.item = v.item
			RaceView.say(itemName(v.item), W[(v.item or "") .. "Tip"], 1.2, hex(ITEM_COLOR[v.item] or LK.gold))
		end
	elseif kind == "box" then
		R.boxes[v.i] = now + (v.back or D.boxBack)
	elseif kind == "trap" then
		dropTrap(v.id)
		if v.uid == R.me then
			if v.res == "blocked" then
				R.bellTill = 0
				RaceView.say(W.blocked, nil, 1.2, hex(LK.green))
			else
				R.stunAt, R.stunTill = now, now + D.items.ice.slip
				R.boostTill = 0
				RaceView.say(W.slip, nil, 1.2, hex(LK.red))
			end
		end
	elseif kind == "ice" then
		R.traps[v.id] = true
		addTrap(v.id, v.x or 0, v.y or 0, now + (v.life or D.items.ice.life))
	elseif kind == "throw" then
		if world then
			local fl = { t0 = now, fly = v.fly or 0.4, x0 = v.x0 or 0, y0 = (v.y0 or 0) - 10, x1 = v.x1 or 0, y1 = (v.y1 or 0) - 10 }
			local ballArt = artOf(ART.ball)
			if ballArt then
				fl.sp = Sprite.new(world.group, ballArt, 4)
				fl.sp:set("idle", 1, fl.x0, fl.y0, 1)
			else
				local f = Ui.box(world.group, 0, 0, 5, 5, hex(LK.snow))
				f.Name = "Snowball"
				f.ZIndex = 4
				fl.f = f
			end
			table.insert(world.flies, fl)
		end
		if v.to == R.me then
			local at = now + (v.fly or 0.4)
			if v.res == "blocked" then
				task.delay(v.fly or 0.4, function()
					if R then
						R.bellTill = 0
						RaceView.say(W.blocked, nil, 1.2, hex(LK.green))
					end
				end)
			elseif v.res == "hit" then
				R.stunAt, R.stunTill = at, at + D.items.snowball.stun
				task.delay(v.fly or 0.4, function()
					if R then
						R.boostTill = 0
						RaceView.say(Format.fill(W.hit, { name = nameOf(v.from) }), nil, 1.2, hex(LK.red))
					end
				end)
			end
		elseif v.from == R.me and not v.to then
			RaceView.say(W.miss, nil, 1, C.dim)
		end
	elseif kind == "item" then
		if v.uid == R.me then
			if v.k == "carrot" then
				R.boostTill = now + (v.t or D.items.carrot.t)
			elseif v.k == "bell" then
				R.bellTill = now + (v.t or D.items.bell.t)
			end
		end
	elseif kind == "fin" then
		local st = R.stand[v.uid] or {}
		st.fin, st.place = v.time, v.place
		R.stand[v.uid] = st
		if v.place == 1 then
			R.afterAt = now + (v.after or D.after)
		end
		if v.uid == R.me then
			R.fin, R.place = v.time, v.place
			R.item = nil
			RaceView.say(Format.fill(W.finish, { rank = v.place, time = Race.clock(v.time) }), nil, 3, hex(LK.gold))
			if opts and opts.final then
				opts.final(false)
			end
		end
	elseif kind == "gone" then
		local st = R.stand[v.uid] or {}
		st.left = true
		R.stand[v.uid] = st
	elseif kind == "result" then
		R.phase = "end"
		R.result = v
		R.closeAt = now + (v.close or D.result)
		if opts and opts.final then
			opts.final(false)
		end
		RaceView.drawResult()
	elseif kind == "bye" then
		RaceView.bye()
	end
end

-- 결과판을 채운다
function RaceView.drawResult()
	if not hud or not R or not R.result then
		return
	end
	local v = R.result
	hud.res.Visible = true
	hud.msgBox.Visible = false
	hud.top.Visible, hud.item.Visible, hud.rank.Visible = false, false, false
	local nb = 0
	for i = 1, #hud.boardRows do
		if v.board and v.board[i] then
			nb = i
		end
	end
	fitResult(if v.rows then #v.rows else 1, nb)
	local mine = nil
	for i, row in hud.resRows do
		local e = v.rows and v.rows[i]
		local show = e ~= nil
		row.place:show(show)
		row.name:show(show)
		row.time:show(show)
		row.coin:show(show)
		if e then
			local isMe = e.uid == R.me
			if isMe then
				mine = e
			end
			local tone = if isMe then hex(LK.me) elseif e.left then C.dim else C.text
			row.place:set(Format.fill(W.rank, { n = e.place }))
			row.place:color(tone)
			row.name:set(e.name or "?")
			row.name:color(tone)
			row.time:set(if e.left then W.quit elseif e.fin and e.time then Race.clock(e.time) else W.dnf)
			row.time:color(if e.fin then tone else C.dim)
			row.coin:set(if (e.coin or 0) > 0 then Format.fill(W.got, { n = e.coin }) else "")
		end
	end
	local line = ""
	if mine then
		if mine.why == "capped" then
			line = Format.fill(W.capped, { n = v.daily or D.reward.daily })
		elseif mine.why == "full" then
			line = W.full
		elseif mine.today then
			line = Format.fill(W.today, { n = mine.today, d = v.daily or D.reward.daily })
		end
		if mine.best and mine.best > 0 then
			line ..= "  ·  " .. Format.fill(W.best, { time = Race.clock(mine.best / 100) })
		end
	end
	hud.resMine:set(line)
	hud.boardNone:set(if nb == 0 then W.none else "")
	for i, t in hud.boardRows do
		local e = v.board and v.board[i]
		t:set(if e then string.format("%d. %s  %s", i, e.name, Race.clock(e.time)) else "")
	end
end

-- ---------- 매 장 ----------
-- dir = 내가 보는 쪽 · body = 내 몸(카메라를 앞으로 — 달리는 쪽이 더 보이게)
function RaceView.update(dt: number, body, dir: number)
	local now = RaceView.clock()
	-- 기다리는 띠(레이스의 방 밖)
	if hud then
		local q = RaceView.queue
		hud.queue.Visible = q ~= nil and not RaceView.active()
		if q then
			hud.qText:set(Format.fill(W.waiting, { n = q.n, max = q.max, s = math.max(0, math.ceil(q.leftAt - now)) }))
		end
	end
	if not RaceView.active() then
		return
	end
	R.dir = dir
	-- 카메라: 달리는 쪽으로 앞당긴다(부드럽게)
	local view = RaceView.view
	if view then
		local want = if running(now) and body and math.abs(body.vx or 0) > 1 then (if (body.vx or 0) > 0 then 1 else -1) * 70 else 0
		view.camLead = (view.camLead or 0) + (want - (view.camLead or 0)) * math.min(1, dt * 2.5)
	end
	-- 위 가운데의 판
	if hud then
		local total = #R.order
		local myPlace = 0
		for i, uid in R.order do
			if uid == R.me then
				myPlace = i
			end
		end
		hud.place:set(if R.place then Format.fill(W.rank, { n = R.place }) elseif myPlace > 0 then Format.fill(W.rank, { n = myPlace }) else "-")
		hud.placeOf:set("/ " .. total)
		local lap = Race.lapOf(R.k)
		hud.lap:set(Format.fill(W.lap, { n = if R.k <= 0 then 1 else lap, m = D.laps }))
		if R.fin then
			hud.next:set(W.fin)
		else
			local nxt = Race.nextOf(R.k)
			local label = if nxt == 1 and R.k >= D.laps * Race.CPN then W.fin else W.cp[nxt]
			hud.next:set(Format.fill(W.next, { cp = label }))
		end
		local t = if R.fin then R.fin elseif R.goAt and now >= R.goAt then now - R.goAt else 0
		hud.time:set(Race.clock(t))
		hud.after:set(if R.afterAt and not R.fin and R.phase ~= "end" then Format.fill(W.after, { s = math.max(0, math.ceil(R.afterAt - now)) }) else "")
		-- 아이템 칸
		local key = if opts and opts.touch and opts.touch() then "" else (if opts and opts.keyText then opts.keyText() else "Z")
		hud.itemName:set(itemName(R.item))
		hud.itemName:color(if R.item then hex(ITEM_COLOR[R.item] or LK.gold) else C.dim)
		hud.itemKey:set(if R.item then (if key ~= "" then Format.fill(W.use, { key = key }) else W.act) else "")
		hud.slotIn.BackgroundColor3 = if R.item then hex(ITEM_COLOR[R.item] or LK.gold) else C.line
		hud.slotIn.BackgroundTransparency = if R.item then 0 else 0.6
		local pic = R.item and hud.itemPics[R.item]
		for k, sp in hud.itemPics do
			sp.label.Visible = k == R.item
		end
		hud.slotIn.Visible = pic == nil -- (그림이 있으면 색 네모 대신 그림 — 빈 칸은 흐린 네모)
		-- 등수 목록
		for i, row in hud.rows do
			local uid = R.order[i]
			local st = uid and R.stand[uid]
			row.n:show(uid ~= nil)
			row.name:show(uid ~= nil)
			row.tail:show(uid ~= nil)
			if uid then
				local isMe = uid == R.me
				local tone = if isMe then hex(LK.me) elseif st and st.left then C.dim else C.text
				row.name:set(nameOf(uid))
				row.name:color(tone)
				row.n:color(if isMe then hex(LK.me) else C.dim)
				local tail = ""
				if st and st.left then
					tail = W.quit
				elseif st and st.fin then
					tail = Race.clock(st.fin)
				elseif st then
					tail = Format.fill(W.laps, { n = Race.lapOf(st.k or 0) })
				end
				row.tail:set(tail)
				row.tail:color(if st and st.fin then hex(LK.gold) else C.dim)
			end
		end
		-- 가운데 큰 글: 3 · 2 · 1 · 출발!
		if R.goAt and R.phase ~= "end" then
			local left = R.goAt - now
			if left > 0 then
				local n = math.ceil(left)
				hud.msgShade:set(tostring(n))
				hud.msg:set(tostring(n))
				hud.msg:color(hex(LK.gold))
				hud.msgSub:set("")
				hud.msgUntil = now + 0.05
			elseif left > -0.8 and not R.goSaid then
				R.goSaid = true
				RaceView.say(W.go, nil, 0.9, hex(LK.green))
			end
		end
		hud.msgBox.Visible = now < hud.msgUntil and not hud.res.Visible
		if R.phase == "end" and R.closeAt then
			hud.resBack:set(Format.fill(W.backIn, { s = math.max(0, math.ceil(R.closeAt - now)) }))
		end
	end
	-- 맵 위
	if world then
		local nxt = Race.nextOf(R.k)
		local final = nxt == 1 and R.k >= D.laps * Race.CPN and not R.fin
		for i, g in world.gates do
			local on = i == nxt and not R.fin and R.phase ~= "end"
			g.mark.Visible = on and (now % 0.6) < 0.45
			if on then
				g.mark.Position = UDim2.fromOffset(g.x - 3, g.top + math.floor(math.sin(now * 5) * 2 + 0.5))
			end
			if g.checks then
				g.checks.Visible = final or (R.k >= D.laps * Race.CPN)
			end
		end
		for i, b in world.boxes do
			local on = now >= (R.boxes[i] or 0)
			local bob = math.floor(math.sin(now * 3 + i) * 1.5 + 0.5)
			if b.sp then
				if on then
					b.sp:set("idle", 1, b.x, b.y + bob, 1)
				else
					b.sp.label.Visible = false
				end
			else
				b.f.Visible = on
				if on then
					b.f.Position = UDim2.fromOffset(math.floor(b.x - D.boxW / 2), b.y - D.boxH + bob)
				end
			end
		end
		for id, t in world.traps do
			if now >= t.till then
				dropTrap(id)
			end
		end
		for i, p in world.pads do
			p.BackgroundTransparency = 0.35 + 0.25 * math.sin(now * 4 + i)
		end
		for k = #world.flies, 1, -1 do
			local fl = world.flies[k]
			local p = (now - fl.t0) / math.max(0.05, fl.fly)
			if p >= 1 then
				if fl.sp then
					fl.sp:destroy()
				else
					fl.f:Destroy()
				end
				table.remove(world.flies, k)
			else
				local x = fl.x0 + (fl.x1 - fl.x0) * p
				local y = fl.y0 + (fl.y1 - fl.y0) * p - math.sin(p * math.pi) * 28
				if fl.sp then
					fl.sp:set("idle", 1, x, y, 1)
				else
					fl.f.Position = UDim2.fromOffset(math.floor(x - 2), math.floor(y - 2))
				end
			end
		end
	end
end

return RaceView
