-- 개인 연무장의 피해 측정 판(2026-10-26 사용자: "개인연무장 … 거기서 dps 측정할수있는 허수아비같은게 있는거지").
--  연무장(scene.dojo)에 있는 동안 화면 위 가운데에 뜬다: 누적 피해 · 잰 시간 · 초당 피해(누적 ÷ 잰 시간) · 가장 큰 한 방 · 「초기화」.
--  숫자는 서버가 보낸 내 타(Hits — 수련 인형이 받은 피해 그대로)를 모은 것이다. 첫 타에 재기 시작하고, idle초 동안 치지 않으면 그 판이 멈춘다(마지막 타의 때까지로 —
--  다음 타가 새로 잰다). 「초기화」 = 지금 판을 지운다. 치수 · 글 = 공방 js/lune/design/ui.js의 UILAYOUT.dojo(shared/lune/ui/layout.luau의 DOJO)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Format = require(ReplicatedStorage.shared.lune.ui.format)
local Layout = require(ReplicatedStorage.shared.lune.ui.layout)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)

local C = Ui.COLOR
local D = Layout.DOJO
local W = D.words

local Meter = {}
-- 길드 보스의 방 「해태의 빈터」(scene.gboss — 2026-11-24 저녁 · 공방 design/guildwar.js): 같은 판을 쓰되 — 제목 = 방의 이름 · 「초기화」가 없다 · 멈추지 않는다 ·
--  첫 타부터(치지 않아도 들어와 wait초 뒤부터) time초를 잰다 · 맨 아래 줄 = 남은 시간 → 끝나면 이번 주 기록(누적 ÷ time — 서버가 적는 값과 같은 셈). 그 뒤의 타는 세지 않는다
local GB = require(ReplicatedStorage.shared.lune.data["guildwar.generated"])
local boss: { time: number, wait: number, at: number }? = nil
local title
-- 길드 보스는 크다(금방울 해태 168 x 133점 — 화면 가운데 위까지 온다): 그 방에서는 판을 그림의 왼쪽에 둔다(왼쪽 위의 파티 칸 오른쪽 · 보스 그림의 왼쪽 끝 앞). bossLeft = 그 그림의 왼쪽 끝이 화면 폭의 몇 분의 몇인가
local bossLeftK: number? = nil
local function bossLeft(): number
	if not bossLeftK then
		local ok, k = pcall(function()
			local data = ReplicatedStorage.shared.lune.data
			local SC = require(data["scenes.generated"])
			local c = require(data["chars.generated"]).chars[GB.boss.id]
			local sc = SC.scenes[GB.boss.scene]
			local face = require(data["combat.generated"]).mobs[GB.boss.id].face
			return (sc.mobs[1].x - (if face == -1 then c.fw - c.ox else c.ox)) / SC.view[1] -- (왼쪽을 보는 보스는 그림이 뒤집혀 왼쪽 폭 = fw - ox — 2026-12-13 S739)
		end)
		bossLeftK = if ok and typeof(k) == "number" then k else 0.45
	end
	return bossLeftK :: number
end
Meter.PARTY_RIGHT = 154 -- 왼쪽 위 파티 칸(16 ~ 146)의 오른쪽

local root: Frame? = nil
local panel, rows, hint, resetBtn, cdBtn
Meter.onCd = nil :: (() -> ())? -- 「다시 쓰기 초기화」를 눌렀다(boot가 단다 — 2026-12-23 S849)
local total, top, first, last = 0, 0, nil :: number?, nil :: number?
local stopped = false
local shown = false

-- 지금 판의 숫자(자동 검사가 본다): 누적 · 잰 시간(초) · 초당 피해 · 가장 큰 한 방 · 멈췄는가
function Meter.stats(now: number)
	if not first then
		return { total = 0, time = 0, dps = 0, top = 0, stopped = false }
	end
	local till = if stopped then last :: number else now
	if boss then
		till = math.min(now, first + boss.time)
	end
	local time = math.max(till - first, 0)
	return { total = total, time = time, dps = if time >= 1 then math.floor(total / time + 0.5) else total, top = top, stopped = stopped }
end

function Meter.reset()
	total, top, first, last, stopped = 0, 0, nil, nil, false
	Meter.paint(os.clock(), true)
end

-- 내 타가 수련 인형에 들었다(Hits의 한 칸 — dmg = 그 타의 피해 합)
function Meter.add(dmg: number, now: number)
	if not shown or typeof(dmg) ~= "number" or dmg <= 0 then
		return
	end
	if boss then
		if not first then
			first = now
		end
		if now - first >= boss.time then
			return -- 시간이 끝난 뒤의 타는 세지 않는다
		end
	elseif stopped or not first then
		total, top, first, stopped = 0, 0, now, false -- 멈춘 뒤의 첫 타 = 새로 잰다
	end
	total += dmg
	top = math.max(top, dmg)
	last = now
end

-- 판의 짜임: 맨 위 = 제목(왼쪽) · 「초기화」(오른쪽) / 숫자 넷(이름 왼쪽 · 값 오른쪽) / 맨 아래 = 안내 한 줄(판의 폭 그대로)
local ROWS_Y = D.pad + Ui.M.button + 2
local function row(i: number, label: string)
	local y = ROWS_Y + (i - 1) * D.row
	local l = Ui.text(panel, label, D.pad, y, 100, { color = C.dim })
	local v = Ui.text(panel, "", D.pad, y, D.w - D.pad * 2, { align = "right" })
	return { label = l, value = v }
end
Meter.H = ROWS_Y + 4 * D.row + 4 + 14 + D.pad -- 판의 높이

function Meter.init(parent)
	root = Ui.group(parent, 0, 0, D.w, Meter.H + 4 + D.cdH, "DpsMeter")
	root.Visible = shown -- (장면이 먼저 열렸으면 그대로)
	panel = Ui.panel(root, 0, 0, D.w, Meter.H)
	title = Ui.text(panel, W.title, D.pad, D.pad + math.floor((Ui.M.button - Ui.M.body) / 2), D.w - D.pad * 3 - D.btnW, { font = "body", color = C.accent })
	resetBtn = Ui.button(panel, W.reset, D.w - D.pad - D.btnW, D.pad, D.btnW, function()
		Meter.reset()
	end)
	rows = { total = row(1, W.total), time = row(2, W.time), dps = row(3, W.dps), top = row(4, W.top) }
	rows.dps.value:color(C.gold)
	hint = Ui.text(panel, W.hint, D.pad, ROWS_Y + 4 * D.row + 4, D.w - D.pad * 2, { color = C.dim })
	resetBtn.frame.Name = "Do_dpsReset"
	-- 「다시 쓰기 초기화」(2026-12-23 S849 — 디스코드 「허수아비」): 판 바로 아래, 판의 폭 그대로. 길드 보스의 방에는 없다
	cdBtn = Ui.button(root, W.cd, 0, Meter.H + 4, D.w, function()
		if Meter.onCd and not boss then
			Meter.onCd()
		end
	end, { h = D.cdH })
	cdBtn.frame.Name = "Do_dojoCd"
	Meter.place()
end

-- 화면 위 가운데(화면 틀이 바뀌면 다시)
function Meter.place()
	if root then
		local x = math.floor((Stage.uiW - D.w) / 2)
		if boss then
			x = math.max(Meter.PARTY_RIGHT, math.floor(Stage.uiW * bossLeft()) - D.w - 8)
		end
		root.Position = UDim2.fromOffset(x, D.top)
	end
end

-- 연무장에 들어섰다 · 나갔다(나가면 판을 지운다)
function Meter.show(on: boolean, gboss: boolean?, now: number?)
	shown = on
	boss = if on and gboss then { time = GB.boss.time, wait = GB.boss.wait, at = now or os.clock() } else nil
	total, top, first, last, stopped = 0, 0, nil, nil, false
	if root then
		root.Visible = on
		title:set(if boss then GB.words.runHead else W.title)
		title:color(C.accent)
		resetBtn.frame.Visible = boss == nil
		cdBtn.frame.Visible = boss == nil
		Meter.place()
	end
	if not on then
		total, top, first, last, stopped = 0, 0, nil, nil, false
	else
		Meter.paint(os.clock(), true)
	end
end

-- 매 화면: idle초 동안 치지 않았으면 멈추고, 숫자를 다시 적는다
local painted = -1
function Meter.paint(now: number, force: boolean?)
	if not root or not shown or (not force and now - painted < 0.1) then
		return -- (글은 0.1초마다 — 매 화면 다시 적지 않는다)
	end
	painted = now
	if boss then
		if not first and now - boss.at >= boss.wait then
			first = boss.at + boss.wait -- 치지 않아도 들어와 wait초 뒤부터 시계가 간다(서버와 같다)
		end
	elseif first and not stopped and last and now - last >= D.idle then
		stopped = true
	end
	local s = Meter.stats(now)
	rows.total.value:set(Format.short(s.total))
	rows.time.value:set(("%.1f초"):format(s.time))
	rows.dps.value:set(Format.short(s.dps))
	rows.top.value:set(Format.short(s.top))
	if boss then
		local left = if first then boss.time - (now - first) else boss.time
		-- 시간 제한을 제목 줄에 크게(2026-11-24 밤 — 사용자: "1분이나 이렇게 시간제한을 걸어야 그안에 최대 dps 라는게 의미가 있는거지" — 전에는 맨 아래의 작은 줄뿐이었다):
		--  치기 전 = 방의 이름 · 재는 중 = 「남은 시간 42초」(열 초부터 붉게) · 끝 = 「측정 끝」
		title:set(if not first then GB.words.runHead elseif left > 0 then Format.fill(GB.words.runGo, { n = math.ceil(left) }) else GB.words.runEnd)
		title:color(if first and left > 0 and left <= 10 then C.red else if first and left > 0 then C.gold else C.accent)
		hint:set(if not first then Format.fill(GB.words.runWait, { n = boss.time }) elseif left > 0 then Format.fill(GB.words.runLeft, { n = math.ceil(left) }) else Format.fill(GB.words.runBest, { n = Format.short(math.floor(total / boss.time)) }))
		return
	end
	hint:set(if s.stopped then Format.fill(W.done, { n = D.idle }) elseif not first then W.hint else "")
end

return Meter
