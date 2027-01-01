-- 보스 창 — 그 보스의 문 앞에서 ↑(2026-10-24 — 공방 design/weekboss.js · 주간 보스). 문은 그 보스 퀘스트(큰 「!!」)를 끝내야 열린다.
--  사용자: "보스 퀘스트 만들고 그 퀘스트를 깨다보면 보스문 있고, 거기에 입장 ui 있고 파티로 입장하는거야 주간 1회 격파고"
--  위부터: 이름(본문 · 금색) · 오른쪽 「이번 주 0/1」 / 보스의 글(두 줄) / 줄 / [노말] [하드](고른 쪽이 밝다) / 「입장 Lv.58 · 보스 Lv.60 · 제한 시간 15분」 /
--   「격파 보상」 세 줄(달가루 · 달돈 / 첫 격파 칭호 / 하드의 이름 붙은 장비 — 2026-10-27) / 「노말 · 하드 가운데 하나를 한 주에 한 번 …」 / 「한국 시간 목요일 0시에 다시 열린다」 / [혼자 입장] [파티 입장] / 들어가지 못한 까닭(빨강) · 안내 한 줄.
--  들어가기는 서버가 정한다(ctx.weekDo("enter", 보스, 난이도, 파티인가) → world.luau의 "Week"). 모양은 공방 시험 탭의 js/lune/ui/paint.js(paintWeekly)와 같다.
--  화면 오른쪽의 옆 판(ui/windows.luau). 문에서 멀어지면 닫힌다(boot.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Weekly = require(lune.sim.weekly)
local Format = require(lune.ui.format)
local Layout = require(lune.ui.layout)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local S = Layout.WEEKLY
local WD = Weekly.DATA
local W = WD.words

local WeeklyWindow = {}
WeeklyWindow.TITLE = W.title
WeeklyWindow.mode = "normal" -- 고른 난이도(창을 닫았다 열어도 남는다)
WeeklyWindow.practice = false -- [격파] [연습] 가운데 연습을 골랐는가(2026-11-10 — 공방 weekboss.js practice)

-- 탈것이 나오는 보스(2026-12-30 S910 — pay.<난이도>.ride)는 보상이 한 줄 더 있다: 그 아래를 한 줄씩 내린다
local function more(b): number
	for _, p in (b and b.pay) or {} do
		if typeof(p) == "table" and p.ride then
			return S.payGap
		end
	end
	return 0
end
function WeeklyWindow.size(arg: any): (number, number)
	return S.w, S.h + more(Weekly.boss(arg) or WD.bosses[1])
end

function WeeklyWindow.build(body: Frame, ctx, w: number, _h: number, arg: any)
	local b = Weekly.boss(arg) or WD.bosses[1]
	if WeeklyWindow.last ~= b.id then
		WeeklyWindow.last, WeeklyWindow.practice = b.id, false -- 다른 보스의 문이다: [연습]을 풀어 둔다(2026-12-27 S868 — 앞 보스에서 고른 「연습」이 남아, 보상 없는 싸움을 모르고 했다)
	end
	local view = {}
	local seenWeek = Weekly.weekOf(os.time()) -- 이 창이 보여 주는 주(열어 둔 채 목요일 0시를 넘기면 아래에서 다시 묻는다 — 2026-12-31 S931)
	Ui.text(body, b.name, 0, 2, w - 90, { font = "body", color = C.gold })
	local week = Ui.text(body, "", 0, 4, w, { align = "right", color = C.accent })
	Ui.text(body, b.text, 0, S.textY, w, { lines = S.textLines, color = C.text })
	Ui.line(body, 0, S.lineY, w)
	local half = math.floor((w - S.modeGap) / 2)
	local modeBtn = {}
	local only = not b.hard -- 난이도가 하나뿐인 보스(용암 거인 — 2026-11-04): 노말 단추 하나를 가득
	if only then
		WeeklyWindow.mode = "normal"
	end
	for i, mode in Weekly.MODES do
		if only and mode ~= "normal" then
			continue
		end
		local btn = Ui.button(body, WD.modes[mode].name, if i == 1 then 0 else half + S.modeGap, S.modeY, if only then w elseif i == 1 then half else w - half - S.modeGap, function()
			WeeklyWindow.mode = mode
			view.refresh()
		end)
		btn.frame.Name = if mode == "hard" then "Hard" else "Normal"
		modeBtn[mode] = btn
	end
	-- [격파] [연습](2026-11-10 사용자 "보스 연습모드도 추가해야해 내가 그 주에 그 보스를 클리어해도 도전할수있게 보상은 안주는 그냥 연습모드인거지"): 고른 쪽이 밝다
	local kindBtn = {}
	for i, k in { "clear", "practice" } do
		local btn = Ui.button(body, if k == "practice" then W.kindPractice else W.kindClear, if i == 1 then 0 else half + S.modeGap, S.kindY, if i == 1 then half else w - half - S.modeGap, function()
			WeeklyWindow.practice = k == "practice"
			view.refresh()
		end)
		btn.frame.Name = if k == "practice" then "Practice" else "Clear"
		kindBtn[k] = btn
	end
	local info = Ui.text(body, "", 0, S.infoY, w, { color = C.dim })
	Ui.text(body, W.pay, 0, S.payY, S.payLabelW, { color = C.dim })
	-- 격파 보상 세 줄(2026-10-27 — sim/weekly.luau의 payLines · 고른 난이도마다): 달가루 · 달돈 / 첫 격파 칭호(있는 보스만 — 그림자 사수는 없다 · 10-28) / 이름 붙은 장비(하드) — 장신구 줄은 민트
	local payRows = {}
	local down = more(b)
	for i = 1, (S.payRows or 3) + (if down > 0 then 1 else 0) do -- (넷째 줄 = 젬 — 2026-12-22 S840 사용자 "보스보상 보여주는 ui에서 젬 지급 안적혀있는거 수정했어?")
		payRows[i] = Ui.text(body, "", S.payLabelW, S.payY + (i - 1) * S.payGap, w - S.payLabelW, { color = if i == 3 then C.accent else C.gold })
	end
	local noteLine = Ui.text(body, W.note, 0, S.noteY + down, w, { color = C.dim }) -- (연습이면 「이번 주 격파와 상관없이 · 오늘 남은 연습 n/20」)
	Ui.text(body, W.reset, 0, S.resetY + down, w, { color = C.dim })
	local bthird = math.floor((w - S.btnGap * 2) / 3) -- 단추 셋: 혼자 입장 · 파티 입장 · 파티 찾기(2026-11-05)
	local entering = false
	local function enter(party: boolean)
		if entering then
			return
		end
		entering = true
		ctx.weekDo("enter", b.id, WeeklyWindow.mode, party, WeeklyWindow.practice)
		entering = false
	end
	local solo = Ui.button(body, W.solo, 0, S.btnY + down, bthird, function()
		enter(false)
	end, { main = true })
	solo.frame.Name = "Solo"
	local party = Ui.button(body, W.party, bthird + S.btnGap, S.btnY + down, bthird, function()
		enter(true)
	end)
	party.frame.Name = "Party"
	-- 파티 찾기(2026-11-05 — 로스트아크의 레이드 입장 창 오른쪽 아래 [파티 찾기]처럼): 이 보스의 모집 글 · 파티 대기실(넓은 창 — client/lune/ui/finderWindow.luau)
	local finder = Ui.button(body, W.finder or "", (bthird + S.btnGap) * 2, S.btnY + down, w - (bthird + S.btnGap) * 2, function()
		require(script.Parent.windows).open("finder", b.id)
	end)
	finder.frame.Name = "Finder"
	local note = Ui.text(body, "", 0, S.footY + down, w, { color = C.dim })

	function view.refresh()
		-- 주가 바뀌었으면 [연습]을 풀어 둔다(2026-12-31 S931 — 지난주에 고른 「연습」이 남아, 목요일 0시에 연 새 주의 첫 싸움을 기록 · 보상 없는 연습으로 했다)
		local thisWeek = Weekly.weekOf(os.time())
		if WeeklyWindow.week ~= thisWeek then
			if WeeklyWindow.week ~= nil then
				WeeklyWindow.practice = false
			end
			WeeklyWindow.week = thisWeek
		end
		local me = ctx.me()
		local level = if me then me.level else 1
		local got = ctx.week()
		local done = got and got.view and got.view.done and got.view.done[b.id]
		local mode = WeeklyWindow.mode
		local m = b[mode]
		local prac = WeeklyWindow.practice
		local pracMax = Weekly.PRACTICE.perDay or 999999 -- (false = 횟수 제한 없음 — 2026-11-10)
		local pracLeft = if got and got.view and typeof(got.view.prac) == "number" then got.view.prac else pracMax
		for k, btn in kindBtn do
			btn:setMain((k == "practice") == prac)
		end
		noteLine:set(if prac then Format.fill(W.practiceNote, { n = pracLeft, max = pracMax }) else W.note)
		week:set(Format.fill(W.week, { n = if done then 1 else 0 }))
		week:color(if done then C.dim else C.accent)
		for k, btn in modeBtn do
			btn:setMain(k == mode)
		end
		-- (그 보스만의 제한 시간 — 용암 거인 20분 · 물약 제한이 있으면 끝에 「물약 20개까지」 — 2026-11-07)
		--  조각마다 먼저 바꿔 잇는다(S910 — 이어 붙인 글 전체가 「{…}까지」의 틀에 걸려 영문 화면이 「Until Enter Lv.165 …」로 떴다)
		local LT = require(game:GetService("ReplicatedStorage").shared.lune.lang).t
		local infoText = LT(Format.fill(W.modeLine, { need = m.need, lv = m.lv })) .. " · " .. LT(Format.fill(W.time, { m = math.floor((b.time or WD.time) / 60) }))
		if typeof(b.potionCap) == "number" then
			infoText ..= " · " .. LT(Format.fill(W.potionCap, { n = b.potionCap }))
		end
		info:set(infoText)
		local lines, itemAt = Weekly.payLines(b, mode)
		if prac then
			lines, itemAt = { W.practicePay, "", "", "" }, 0 -- 연습: 보상 없음(2026-11-10)
		end
		for i in payRows do -- (줄마다 — 보낸 줄이 모자라면 비운다: 2026-12-31 S931 — 탈것이 나오는 보스는 줄이 다섯이라, 「연습」을 골라도 다섯째 줄의 「Lv.1 젬 2개씩」이 남았다)
			local t = lines[i] or ""
			-- 칸(w - payLabelW)을 넘는 줄(소비 아이템이 넷 — 용암 거인 · 2026-11-07 윤슬 조각을 더하며): 뒤에서부터 덜어 내고 「 외 n가지」(글은 칸을 넘지 않는다)
			local avail = w - S.payLabelW
			-- (연습의 한 줄 「없음 — 연습은 보상 · 격파 기록이 없다」는 이름의 목록이 아니라 한 문장 — 덜어 내지 않는다: 2026-12-10 영문 훑기에서 「None — 연습은 보상 +1 more」로 갈렸다)
			if not prac and Ui.measure(t) > avail and string.find(t, " · ", 1, true) then
				-- 조각마다 먼저 바꿔 둔다(riftWindow.mobsShown과 같다 — 2026-12-10: 한국어 조각에 「 외 n가지」를 붙인 글은 사전의 틀에 없어 영문 화면에서 한국어로 남았고,
				--  덜어 낼 때마다 새 글을 처음부터 찾았다 — 대시보드 「Script timeout」의 하나). 한국어 화면이면 Lang.t는 그대로 돌려준다
				local Lang = require(game:GetService("ReplicatedStorage").shared.lune.lang)
				-- (2026-12-30 S910: 줄 전체의 번역이 있으면 그것을 나눈다 — 전에는 한국어 줄을 먼저 나눠 「아주 드물게 「달빛 비늘 훈장」」 조각이 사전에 없어 영 · 스 · 태 화면에 한국어로 떴다)
				local parts = string.split(Lang.t(t), " · ")
				for k, part in parts do
					parts[k] = Lang.t(part)
				end
				local function more(n: number): string
					return Lang.t(Format.fill(W.payMore or " 외 {n}가지", { n = n }))
				end
				local cut = 0
				while #parts > 1 and Ui.measure(table.concat(parts, " · ") .. more(cut + 1)) > avail do
					table.remove(parts)
					cut += 1
				end
				if cut > 0 then
					t = table.concat(parts, " · ") .. more(cut)
				end
			end
			payRows[i]:set(t)
			payRows[i]:color(if prac then C.dim elseif i == itemAt then C.accent else C.gold) -- 장신구 줄은 민트(칭호가 없는 보스는 둘째 줄 — 2026-10-28) · 연습은 흐리게
		end
		local open = (if prac then pracLeft > 0 else not done) and level >= m.need -- (연습: 이번 주 격파와 상관없이 · 오늘 남은 연습이 있으면)
		solo:setEnabled(open)
		party:setEnabled(open and ctx.partyHere ~= nil and ctx.partyHere())
		local why = got and got.why
		if not why and prac and pracLeft <= 0 then
			why = Format.fill(W.practiceOut, { max = pracMax })
		elseif not why and done and not prac then
			why = W.done
		elseif not why and level < m.need then
			why = Format.fill(W.low, { a = m.need })
		end
		note:set(why or W.partyHint)
		note:color(if why then C.red else C.dim)
	end
	view.refresh()
	local alive = true
	function view.destroy()
		alive = false
	end
	task.spawn(function() -- 창을 열어 둔 채 목요일 0시를 넘겼다: 이번 주의 격파를 다시 묻는다(2026-12-31 S931 — 전에는 닫았다 열 때까지 「이번 주 1/1」이 남아 입장이 막혔다)
		-- 0시는 서버가 알려 준 남은 초(reset)로 센다(2027-01-02 S946): 기기의 시계로 세면, 서버보다 조금 빠른 기기가 서버의 0시 전에 물어 지난주의 답을 받고 다시 묻지 않았다
		local heard, due = nil :: any, nil :: number?
		while alive and body.Parent do
			task.wait(1)
			local now = Weekly.weekOf(os.time())
			if now ~= seenWeek and alive and body.Parent then -- (기기의 시계로 새 주: 지난주에 고른 [연습]을 푼다)
				seenWeek = now
				view.refresh()
			end
			local got = ctx.week()
			if got ~= heard then
				heard = got
				local v = got and got.view
				due = if v and typeof(v.reset) == "number" then os.clock() + v.reset + 1 else nil
			end
			if due and os.clock() >= due and alive and body.Parent then
				due = os.clock() + 10 -- (대답이 없으면 10초 뒤 다시)
				ctx.weekDo("view")
				view.refresh()
			end
		end
	end)
	return view
end

return WeeklyWindow
