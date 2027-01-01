-- 수정 틈 토벌 중의 화면(2026-10-16 — 공방 시험 탭의 P.paintRiftHud · P.paintRiftEnd와 같은 자리 · 모양).
--  화면 위 가운데의 판: 윗줄 = 단계의 이름(금색)과 남은 시간(1분 아래면 빨강) · 아랫줄 = 「물결 2/4 · 남은 몬스터 6」(마지막 물결은 「정예」) · 「곧 몰려온다」 · 「토벌 완료」 · 「시간이 다 됐다」.
--  끝나면 가운데의 판: 「토벌 완료」와 받은 것(경험치 · 달돈 · 달가루 · 장비) — 오늘 보상을 다 받았으면 그 말 / 「시간이 다 됐다」 · 아래 「n초 뒤 광장으로」.
--  무엇이 언제 바뀌는지는 서버가 정한다(sim/rift.luau — RiftView · RiftPay). 여기서는 받은 것을 그리고, 시계만 받은 뒤로 흐르게 한다.
--  던전의 몰려오기(2026-10-22): 아랫줄 = 「처치 87 / 163」 · 판 아래에 「12 연속 처치!」(gap초 안에 또 잡으면 이어진다 · from부터 보인다 — 늘 때 잠깐 하얗게). 공방 paint.js의 paintRiftHud와 같다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Rift = require(lune.sim.rift)
local Layout = require(lune.ui.layout)
local Format = require(lune.ui.format)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)

local C = Ui.COLOR
local M = Ui.M
local D = Rift.DATA
local W = D.words
local ROWS = 4 -- 끝의 판의 줄(경험치 · 달돈 · 달가루 · 장비)

local RiftView = {}
RiftView.view = nil -- 서버가 마지막으로 알린 상태(Rift.view) — 토벌의 방에 있을 때만
RiftView.since = 0 -- 그것을 받은 뒤로 흐른 시간(초)
RiftView.paid = nil -- 완료의 보상(RiftPay)
RiftView.comboN, RiftView.comboT, RiftView.comboFlash = 0, 0, 0 -- 몰려오기의 연속 처치(수 · 남은 시간 · 늘어난 뒤 하얀 시간)

-- 판의 윗자리: 폰(손가락 단추)에서는 오른쪽 위의 버프 줄(tr 484, 14 · 폭 174 — 작은 폰의 격자 768에서 x 292 ~ 466) 아래로(2026-11-19 폰 검토: 판 274 ~ 494 x 6 ~ 44가 버프 그림에 덮여 남은 시간이 안 보였다 ·
--  보스 체력 줄이 2026-11-07에 같은 까닭으로 yTouch = 58이 됐다) [폰의 높이 58은 제가 정한 것 — 보스 체력 줄과 같게]
function RiftView.top(): number
	local H = Layout.RIFT_HUD
	if not Stage.touchLike() then
		return H.y
	end
	local y = H.yTouch or H.y
	return y + Stage.underBuffs("Rift", "tc", math.floor((Stage.REF_W - H.w) / 2), y, H.w, H.h) -- (버프 줄과 겹치면 그 아래로 — 2026-12-29 S884 · 2027-01-02 S945)
end
-- 손가락 단추가 켜지고 꺼졌을 수 있다: 방에 들어설 때마다 자리를 다시 맞춘다
function RiftView.place()
	local H = Layout.RIFT_HUD
	local x, y = math.floor((Stage.REF_W - H.w) / 2), RiftView.top()
	-- (Stage.move: 「화면 배치」로 옮긴 만큼 · 화면 안을 지키고, 옮기는 모드가 아는 기준 자리도 고친다 — 검토 ⑥: 그냥 놓으면 방에 들어설 때마다 옮긴 자리가 처음으로 돌아갔다)
	if RiftView.box then
		Stage.move(RiftView.box, "tc", x, y)
	end
	if RiftView.comboBox then
		Stage.move(RiftView.comboBox, "tc", x, y + H.h + Layout.DUNGEON.comboGap)
	end
end

-- 판(연속 처치 줄이 떠 있으면 그것까지)의 아래 끝 — 보이지 않으면 nil(안내 글을 그 아래로 내린다: boot.luau의 Guide.setBelow)
function RiftView.bottom(): number?
	if not (RiftView.box and RiftView.box.Visible) then
		return nil
	end
	local H = Layout.RIFT_HUD
	local b = RiftView.top() + H.h
	if RiftView.comboBox and RiftView.comboBox.Visible then
		b += Layout.DUNGEON.comboGap + RiftView.comboBox.Size.Y.Offset
	end
	return b
end

function RiftView.init(root: Frame)
	local H = Layout.RIFT_HUD
	local box = Stage.place(root, "Rift", "tc", math.floor((Stage.REF_W - H.w) / 2), H.y, H.w, H.h)
	box.Visible = false
	Ui.panel(box, 0, 0, H.w, H.h)
	RiftView.box = box
	RiftView.name = Ui.text(box, "", 10, 6, H.w - 70, { color = C.gold })
	RiftView.clock = Ui.text(box, "", 10, 6, H.w - 20, { align = "right" })
	RiftView.what = Ui.text(box, "", 10, 21, H.w - 20)
	-- 연속 처치(몰려오기): 판 바로 아래 가운데
	local cb = Stage.place(root, "RiftCombo", "tc", math.floor((Stage.REF_W - H.w) / 2), H.y + H.h + Layout.DUNGEON.comboGap, H.w, M.body + 4)
	cb.Visible = false
	RiftView.comboBox = cb
	RiftView.combo = Ui.text(cb, "", 0, 0, H.w, { font = "body", align = "center", outline = true, color = C.gold })
	-- 끝의 판(완료 · 실패)
	local E = Layout.RIFT_END
	local eh = E.pad * 2 + M.body + 8 + ROWS * E.row + M.small + 6
	local eb = Stage.place(root, "RiftEnd", "tc", math.floor((Stage.REF_W - E.w) / 2), math.floor((Stage.REF_H - eh) / 2) - 20, E.w, eh)
	eb.Visible = false
	RiftView.endBox, RiftView.endH = eb, eh
	RiftView.endPanel = Ui.panel(eb, 0, 0, E.w, eh)
	RiftView.title = Ui.text(eb, "", 0, E.pad, E.w, { font = "body", align = "center" })
	RiftView.rows = {}
	for i = 1, ROWS do
		local ry = E.pad + M.body + 8 + (i - 1) * E.row
		local icon = Ui.smallIcon(eb, "coin", E.pad - 3, ry - 4)
		icon.Visible = false
		RiftView.rows[i] = { icon = icon, text = Ui.text(eb, "", E.pad, ry, E.w - E.pad * 2, { color = C.gold }), y = ry }
	end
	RiftView.back = Ui.text(eb, "", 0, eh - E.pad - M.small + 2, E.w, { align = "center", color = C.dim })
end

-- 토벌의 방에 들어섰다 · 나왔다(view = 방의 rift — 없으면 숨긴다)
function RiftView.enter(view: any)
	RiftView.view, RiftView.since, RiftView.paid = view, 0, nil
	pcall(RiftView.place)
	RiftView.comboN, RiftView.comboT, RiftView.comboFlash = 0, 0, 0
	RiftView.comboBox.Visible = false
	RiftView.box.Visible = view ~= nil
	RiftView.endBox.Visible = false
	RiftView.draw()
end
-- 서버가 상태를 알렸다
function RiftView.set(view: any)
	if not RiftView.view then
		return
	end
	-- 몰려오기: 남은 수가 줄었으면 그만큼 연속 처치에 더한다(gap초 안에 또 줄면 이어진다)
	local before = RiftView.view
	if typeof(view) == "table" and view.swarm and view.state == "run" and before.swarm and (view.left or 0) < (before.left or 0) then
		RiftView.comboN += before.left - view.left
		RiftView.comboT = Rift.DUNGEON.swarm.combo.gap
		RiftView.comboFlash = 0.15
	end
	RiftView.view, RiftView.since = view, 0
	RiftView.draw()
end
-- 완료의 보상이 왔다
function RiftView.pay(p: any)
	RiftView.paid = p
	RiftView.draw()
end

local function row(i: number, icon: string?, text: string, color: Color3?)
	local r = RiftView.rows[i]
	r.icon.Visible = icon ~= nil
	if icon then
		Ui.setWorldIcon(r.icon, icon)
	end
	r.text:move(Layout.RIFT_END.pad + (if icon then 16 else 0), r.y)
	r.text:set(text)
	r.text:color(color or C.gold)
end

-- 그린다(받았을 때 · 1초마다 — 시계와 「n초 뒤」)
function RiftView.draw()
	local v = RiftView.view
	if not v then
		return
	end
	local t = Rift.tier(v.tier)
	local run = v.state == "run"
	local rest = math.max(0, v.time - (v.t + (if run then RiftView.since else 0)))
	RiftView.name:set(if t then t.name else "")
	RiftView.clock:set(("%d:%02d"):format(math.floor(rest / 60), math.floor(rest % 60)))
	RiftView.clock:color(if rest < 60 then C.red else C.text)
	local DW = Rift.DUNGEON.words -- 던전(2026-10-21 — 수정 거울숲)의 글
	local dg = v.dungeon == true
	local what
	if v.state == "wait" then
		what = W.ready
	elseif v.state == "clear" then
		what = if dg then DW.clear else W.clear
	elseif v.state == "fail" then
		what = if dg then DW.fail else W.fail
	elseif v.swarm then
		what = Format.fill(DW.kills, { n = (v.total or 0) - (v.left or 0), max = v.total or 0 }) -- 몰려오기: 처치한 수
	else
		what = (if v.wave >= v.waves then W.eliteWave else Format.fill(W.wave, { a = v.wave, b = v.waves })) .. " · " .. Format.fill(W.mobs, { n = v.left })
	end
	RiftView.what:set(what)
	RiftView.what:color(if v.state == "clear" then C.green elseif v.state == "fail" then C.red else C.text)
	-- 끝의 판
	local over = v.state == "clear" or v.state == "fail"
	RiftView.endBox.Visible = over
	if not over then
		return
	end
	RiftView.title:set(if v.state == "clear" then (if dg then DW.clear else W.clear) else (if dg then DW.fail else W.fail))
	RiftView.title:color(if v.state == "clear" then C.green else C.red)
	for i = 1, ROWS do
		row(i, nil, "")
	end
	local p = RiftView.paid
	if v.state == "clear" and p and dg then
		-- 던전: 경험치 한 줄(오늘 이미 끝냈으면 그 말)
		if p.none then
			row(1, nil, DW.done, C.dim)
		else
			row(1, nil, ("경험치 %s"):format(Format.comma(p.xp or 0)))
		end
	elseif v.state == "clear" and p then
		if p.none then
			row(1, nil, W.noPay, C.dim)
		else
			local k = 0 -- (Lv.200은 경험치 0 — 그 줄을 빼고 위로 붙인다 · 2026-12-11 S721)
			if (p.xp or 0) > 0 then
				k += 1
				row(k, nil, ("경험치 %s"):format(Format.short(p.xp)))
			end
			row(k + 1, "coin", Format.short(p.money))
			row(k + 2, "dust", Format.short(p.dust))
			if p.gear then
				row(k + 3, nil, p.gearName or "")
			else
				row(k + 3, nil, if p.full then W.full else W.nogear, C.dim)
			end
		end
	end
	local wait = (if v.state == "clear" then (v.back or D.back) else Rift.FAIL_BACK) - (v.after + RiftView.since)
	local n = math.max(0, math.ceil(wait))
	RiftView.back:set(if dg then Format.fill(DW.back, { s = n }) else Format.fill(W.back, { n = n }))
end

-- 매 장면(boot의 LuneFrame): 받은 뒤로 흐른 시간 — 초가 바뀔 때만 다시 그린다
function RiftView.update(dt: number)
	if not RiftView.view then
		return
	end
	-- 연속 처치: gap초 동안 더 잡지 않으면 끊긴다 · from부터 보인다 · 늘어난 뒤 0.15초는 하얗게
	if RiftView.comboT > 0 then
		RiftView.comboT -= dt
		RiftView.comboFlash = math.max(0, RiftView.comboFlash - dt)
		if RiftView.comboT <= 0 or RiftView.view.state ~= "run" then
			RiftView.comboN, RiftView.comboT = 0, 0
		end
	end
	local show = RiftView.comboN >= Rift.DUNGEON.swarm.combo.from
	RiftView.comboBox.Visible = show
	if show then
		-- (바뀔 때만 고쳐 쓴다 — 장면마다 글자를 다시 짓지 않게)
		local text, white = Format.fill(Rift.DUNGEON.words.combo, { n = RiftView.comboN }), RiftView.comboFlash > 0
		if text ~= RiftView.comboText then
			RiftView.comboText = text
			RiftView.combo:set(text)
		end
		if white ~= RiftView.comboWhite then
			RiftView.comboWhite = white
			RiftView.combo:color(if white then C.text else C.gold)
		end
	end
	local before = math.floor(RiftView.since)
	RiftView.since += dt
	if math.floor(RiftView.since) ~= before then
		RiftView.draw()
	end
end

return RiftView
