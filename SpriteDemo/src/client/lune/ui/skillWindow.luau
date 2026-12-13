-- 스킬 창(넓은 창) — 위에 차수 탭(로마 숫자 I · II · III · IV — 사용자 2026-10-07: "1차 이렇게 적지말고 로마자로 적으세요 차 라는말 빼고"), 그 아래 그 차수의 스킬들(두 줄로 — 그림 · 이름 · 레벨 / 마스터 · + 단추)과 「추천대로 찍기」, 오른쪽에 고른 스킬의 설명.
--  사용자 2026-10-07: "스킬창에 차수 탭이 없습니다. 1,2,3,4 차 스킬 탭이있어야지 지금뭐가뭔지" · "패시브든 뭐든 다 아이콘이 있는거에요"(별 그림으로 때우던 것을 없앴다 — 스킬마다 제 그림이 있다)
--  공방의 횡스크롤 시험 탭(js/lune/ui/paint.js의 paintSkill)과 같은 그림이다. 치수는 Layout.SKILL · 글은 UI.skillWords · 스킬은 CLASSES.classes[직업].tiers(차수마다).
--  퀵슬롯에 놓기(사용자 2026-10-07: "스킬키를 단축키에 등록하기 쉬워야합니다"): 스킬을 끌어다 화면 아래의 칸에 놓거나, 스킬을 누른 뒤 반짝이는 칸을 누른다 — ctx.quick(ui/quickEdit.luau)이 맡는다.
--   설명 칸의 맨 아래 두 줄에 그 스킬이 놓인 칸(「퀵슬롯 Q」)과 놓는 법을 적는다.
--  올리는 것은 서버에 부탁한다(SkillUp · SkillAuto). 아직 전직하지 않은 차수는 볼 수만 있다(+ 단추가 꺼져 있고, 언제 배우는지를 적는다). 화면 오른쪽의 옆 판(ui/windows.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local CLASSES = require(lune.data["classes.generated"])
local UI = require(lune.data["ui.generated"])
local Layout = require(lune.ui.layout)
local Format = require(lune.ui.format)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local S = Layout.SKILL
local WORDS = UI.skillWords
local QWORDS = UI.quick.words
local COMBAT = require(lune.data["combat.generated"])
local BONUS = COMBAT.rules.targetBonus -- 사냥기 · 보스기가 맞는 상대에게 더 주는 피해(%)
local SkillDamage = require(lune.ui.skillDamage) -- 그 레벨의 효과 글: 사출기 · 장치 · 패시브 · 버프의 효과와 공격 스킬의 % 피해(사용자 2026-10-13: "스킬 퍼뎀같은거 스킬 창에 설명에 나와있어야해  메이플처럼")
local READY = COMBAT.ready -- 게임에 들어와 있는 스킬. 여기에 없는 스킬은 + 단추가 꺼져 있고 「아직 준비 중」이라고 적힌다(서버도 찍어 주지 않는다 — sim/hero.luau의 skillUp)
local TYPES = CLASSES.types
local SQ = UI.skillWords.seq -- 시퀀스(2026-10-30 — 설명 칸 오른쪽 위의 「시퀀스」 단추로 시퀀스 창을 연다)

local SkillWindow = { wide = true }
-- mooni's two faces (2026-11-20): while in Grace the window shows the face of each two-faced skill (its own name, text and numbers) -- Quick.show = the id shown now (set by boot)
local Quick = require(lune.ui.quick)
local FACE = {} -- [face id] = { id, name, type, text, ... }
for _, c in CLASSES.classes do
	for _, f in c.faces or {} do
		FACE[f.id] = f
	end
end
local function shown(sk)
	local id = if Quick.show then Quick.show(sk.id) else sk.id
	local face = if id ~= sk.id then FACE[id] else nil
	return face or sk, if face then id else sk.id
end
SkillWindow.per = 1 -- 「한 번에」 올리는 레벨(창을 닫았다 열어도 그대로 — 2026-11-10)

function SkillWindow.size(): (number, number)
	local w, h = Layout.skillBody()
	return w, h
end

-- 지금 레벨에서 열린 차수(전직이 생기면 내 상태의 차수를 쓴다)
function SkillWindow.jobOf(me): number
	if me.job then
		return me.job
	end
	local job = 1
	for _, j in CLASSES.jobs do
		if j.lv <= me.level then
			job = math.max(job, j.job)
		end
	end
	return job
end

-- 누르는 자리. onPress = 누르기 시작했을 때(끌기의 시작 — 없어도 된다)
local function picker(parent: Instance, x: number, y: number, w: number, h: number, name: string, onClick: () -> (), onPress: ((InputObject) -> ())?): TextButton
	local hit = Instance.new("TextButton")
	hit.Name = name
	hit.Text = ""
	hit.BackgroundTransparency = 1
	hit.Position = UDim2.fromOffset(x, y)
	hit.Size = UDim2.fromOffset(w, h)
	hit.ZIndex = 4
	hit.Parent = parent
	Ui.onTap(hit, onClick) -- (디버그 AI의 손가락도 Studio에서 누른다 — client/lune/finger.luau)
	if onPress then
		hit.InputBegan:Connect(onPress)
	end
	return hit
end

-- 「- / +」의 눌리는 영역을 그림 밖으로 넓히는 폭 { 왼 · 오른 · 위 · 아래 }: 둘 사이 4점은 반씩 · 줄(36점)의 위 2 · 아래 8점까지(옆 줄에 닿지 않는다)
SkillWindow.STEP_PAD = { minus = { 6, 2, 2, 8 }, plus = { 2, 6, 2, 8 } }
function SkillWindow.build(body: Frame, ctx, _w: number, h: number)
	local _, _, listW = Layout.skillBody()
	local tiers = nil -- 내 직업의 차수들 { { job, lv, skills } … }
	local names = {} -- [스킬] = 이름(앞 차수의 기술을 잇는 스킬의 설명에 쓴다)
	local tab, selected = 1, 1
	local last = nil
	local tabs = {}
	local view = {}

	local points = Ui.text(body, "", listW - 160, 2, 160, { color = C.gold, align = "right" })
	-- 한 번에 올리는 레벨(2026-11-10 사용자 "스킬포인트도 마찬가지 한번에 숫자입력해서 그값만큼 찍을수있게"): 「추천대로 찍기」 왼쪽 「한 번에 [n]」 — +를 누르면 n레벨
	--  (서버가 한 레벨씩 올리다 그 차수의 포인트 · 마스터 · 먼저 배울 스킬에서 멈춘다). 자리는 공방 design/ui.js UILAYOUT.skill.per(제가 정한 것)
	local PER = S.per
	local perX = listW - S.autoW - 8 - PER.w
	Ui.text(body, WORDS.per, perX - 4 - PER.label, S.infoY + 6, PER.label, { align = "right", color = C.dim })
	local per = Ui.numberField(body, perX, S.infoY + 1, PER.w, PER.h, SkillWindow.per, function(n)
		SkillWindow.per = n
	end)
	per.box.Parent.Name = "Per"
	SkillWindow.perField = per
	local info = Ui.text(body, "", 0, S.infoY + 6, perX - 4 - PER.label - 8, {})
	local auto = Ui.button(body, WORDS.auto, listW - S.autoW, S.infoY, S.autoW, function()
		ctx.send("SkillAuto")
	end, { main = true, h = 22, font = "small" })
	SkillWindow.autoFrame = auto.frame -- 튜토리얼(꿈)의 「스킬 찍기」 미션에서 반짝인다(2026-10-14)
	-- 시퀀스(2026-10-30 — 메이플: 스킬 창의 「시퀀스」 단추로 시퀀스 창을 연다): 오른쪽 설명 칸의 오른쪽 위(스킬 이름 줄의 끝 — 가장 긴 이름 「되돌아오는 표창」도 닿지 않는다).
	--  메이플은 창의 오른쪽 아래 — 우리 창의 오른쪽 아래는 퀵슬롯 안내 두 줄 · 탭 줄의 오른쪽 끝은 「스킬 포인트」의 자리라 여기에 두었다(제가 정한 것)
	local seqBtn = Ui.button(body, SQ.open, listW + S.gap + S.detailW - SQ.openW, 0, SQ.openW, function()
		require(script.Parent.windows).open("seq")
	end, { h = 20, font = "small" })
	seqBtn.frame.Name = "SeqOpen"
	-- 스킬 초기화: 공짜 · 몇 번이든(2026-10-21 사용자: "스텟, 스킬 초기화 완전무료로 풀겠습니다" — 전에는 전직할 때마다 한 번이라 남아 있을 때만 보였다) — 탭의 오른쪽에 늘 보인다.
	--  잘못 누르지 않게 두 번 눌러야 한다(「정말 초기화?」 — 3초 안에)
	local RESET_X, RESET_W = (S.tabW + S.tabGap) * 5 + 8, 96 -- (탭 다섯 — 각성 탭 2026-11-14)
	local resetHolder = Ui.group(body, RESET_X, -2, RESET_W, 20, "Reset")
	local resetBtn: Instance? = nil
	local resetArmed, resetShown = 0, nil :: string?
	local function drawReset(me)
		local armed = os.clock() - resetArmed < 3
		local label = if me == nil then "" elseif armed then "정말 초기화?" else "초기화"
		if label == resetShown then
			return
		end
		resetShown = label
		if resetBtn then
			resetBtn:Destroy()
			resetBtn = nil
		end
		if label ~= "" then
			local button = Ui.button(resetHolder, label, 0, 0, RESET_W, function()
				if os.clock() - resetArmed < 3 then
					resetArmed = 0
					ctx.send("SkillReset")
				else
					resetArmed = os.clock()
					task.delay(3.1, function()
						-- (그 사이에 창이 닫혀 부서졌으면 그리지 않는다 — 전에는 부서진 틀에 새 단추를 붙였다: 2026-12-14 S749, 길게 마구 누르는 시험 275가 찾음)
						if resetHolder.Parent then
							drawReset(ctx.me())
						end
					end)
				end
				drawReset(ctx.me())
			end, { h = 18, font = "small" })
			button.frame.Name = "Do_reset"
			resetBtn = button.frame
		end
	end
	view.drawReset = drawReset

	-- 스킬 칸들(cols x rows)을 미리 만들어 두고, 탭에 따라 채운다
	local cells = {}
	local nameW = S.colW - S.slot - 8 - S.plusW * 2 - 8 -- (「−」 · 「+」 둘 — 2026-10-31: 칸이 162 → 192로 넓어져 이름의 폭은 그대로)
	for i = 1, S.cols * S.rows do
		local holder = Ui.group(body, ((i - 1) % S.cols) * (S.colW + S.colGap), S.top + math.floor((i - 1) / S.cols) * S.row, S.colW, S.row, "Skill" .. i)
		local cell = Ui.slot(holder, 0, 0, S.slot)
		local pic = Ui.pic(holder, nil, 3, 3)
		pic.ZIndex = 2
		local name = Ui.text(holder, "", S.slot + 8, 2, nameW, { font = "body" })
		local level = Ui.text(holder, "", S.slot + 8, 18, nameW, { color = C.dim })
		local plus = Ui.button(holder, "+", S.colW - S.plusW, 2, S.plusW, function()
			local sk = tiers and tiers[tab].skills[i]
			if sk then
				selected = i
				local n = per.get()
				SkillWindow.per = n
				ctx.send("SkillUp", sk.id, n) -- (「한 번에」의 레벨 — 서버가 포인트 · 마스터에서 멈춘다)
				view.paint()
			end
		end, { pad = SkillWindow.STEP_PAD.plus }) -- (눌리는 영역을 넓힌다 — 2026-11-19 폰 검토: 26x26 · 사이 4점)
		-- 「−」(2026-10-31 사용자 "스킬포인트 초기화 했을때 + 옆에 - 버튼도 만들어서 좀 편의있게 스킬 찍을수있게"): 하나 내린다 — 포인트는 그 차수로(서버 Hero.skillDown)
		-- (글자는 보통의 "-" — 글꼴에 「−」(U+2212)가 없어 「?」로 보였다, 2026-11-01 사용자 "스킬 -버튼이 왜 ?로 표기되는지?" · 수량 창 · 소리 창과 같다)
		local minus = Ui.button(holder, "-", S.colW - S.plusW * 2 - 4, 2, S.plusW, function()
			local sk = tiers and tiers[tab].skills[i]
			if sk then
				selected = i
				local n = per.get() -- 「한 번에」의 레벨만큼 내린다(2026-11-19 — +와 같게 · 서버가 처음 주는 레벨에서 멈춘다)
				SkillWindow.per = n
				ctx.send("SkillDown", sk.id, n)
				view.paint()
			end
		end, { pad = SkillWindow.STEP_PAD.minus })
		-- 칸을 누르면 오른쪽에 설명이 나오고, 퀵슬롯에 놓을 수 있는 스킬이면 칸들이 반짝인다(한 번 더 누르면 그만둔다). 누른 채 움직이면 끌기
		picker(holder, 0, 0, S.colW - S.plusW * 2 - 8, S.slot, "Pick", function()
			local sk = tiers and tiers[tab].skills[i]
			if sk then
				selected = i
				ctx.quick.pick(sk.id)
				view.paint()
			end
		end, function(input: InputObject)
			local sk = tiers and tiers[tab].skills[i]
			if sk then
				ctx.quick.press(sk.id, nil, input)
			end
		end)
		cells[i] = { holder = holder, cell = cell, pic = pic, name = name, level = level, plus = plus, minus = minus }
	end

	-- 오른쪽: 고른 스킬의 그림 · 이름 · 갈래와 레벨 · 설명 · (앞 차수의 기술을 잇는 것이면) 그 기술의 이름
	local dx = listW + S.gap
	local detailW = S.detailW - S.slot - 10
	Ui.box(body, listW + math.floor(S.gap / 2), 0, 1, h, C.line)
	Ui.slot(body, dx, 0, S.slot)
	local detailPic = Ui.pic(body, nil, dx + 3, 3)
	local detailName = Ui.text(body, "", dx + S.slot + 10, 1, detailW, { font = "body", color = C.gold })
	local detailType = Ui.text(body, "", dx + S.slot + 10, 18, detailW, { color = C.dim })
	local detailBonus = Ui.text(body, "", dx, S.slot + 14, S.detailW, { color = C.accent }) -- 사냥기 · 보스기의 쓰임(일반 몬스터 · 보스에게 피해 +%)
	local detailText = Ui.text(body, "", dx, S.slot + 14, S.detailW, { lines = S.textLines, line = S.textLine })
	local detailNote = Ui.text(body, "", dx, S.slot + 14, S.detailW, { color = C.dim })
	-- 설명 아래에 그 레벨의 효과를 숫자로(지금의 것 · + 를 누르면 되는 것): 온오프 사출기 · 핵심 장치 · 패시브 · 버프의 효과, 공격 스킬의 % 피해
	--  「지금 Lv.n」과 「다음 Lv.n+1」이 나란히 적혀, 한 레벨을 찍으면 얼마가 오르는지 보인다(사용자 2026-10-13: "스킬레벨 추가로 찍으면 퍼뎀올라가는것도 보여야하고")
	local effects = {}
	for i = 1, 2 do
		effects[i] = {
			label = Ui.text(body, "", dx, 0, S.detailW, { color = C.dim }),
			text = Ui.text(body, "", dx, 0, S.detailW, { lines = 3, line = S.textLine, color = if i == 1 then C.text else C.dim }),
		}
	end
	-- 맨 아래 두 줄: 퀵슬롯의 어느 칸에 있는가 · 놓는 법
	local quickAt = Ui.text(body, "", dx, h - Ui.M.small - 16, S.detailW, { color = C.dim })
	local quickHint = Ui.text(body, "", dx, h - Ui.M.small, S.detailW, { color = C.dim })

	-- 차수 탭: 로마 숫자(본문 글씨)를 같은 폭의 칸에 가운데로 — 고른 것은 민트 글씨에 밑줄, 아직 못 배우는 차수는 더 흐리다
	local function buildTabs()
		for i, t in tiers do
			local holder = Ui.group(body, (i - 1) * (S.tabW + S.tabGap), 0, S.tabW, 18, "Tier" .. t.job)
			-- (2026-11-24 English) a tab word wider than the tab (30 dots - "AWAKENING") uses the tab-only short word from the dictionary (key "@tab <word>" - workshop lang/parts/en_manual.json)
			local tabText = WORDS.tabs[t.job] or tostring(t.job)
			if Ui.measure(tabText, "small") > S.tabW then
				local Lang = require(lune.lang)
				local short = Lang.t("@tab " .. tabText)
				if not Lang.hasHangul(short) and string.sub(short, 1, 5) ~= "@tab " then
					tabText = short
				end
			end
			local label = Ui.text(holder, tabText, 0, 0, S.tabW, { font = "body", align = "center", color = C.dim })
			local under = Ui.box(holder, 0, 15, S.tabW, 2, C.accent)
			under.Visible = false
			-- 노란 점(2026-10-31 사용자 "메뉴에 노란점 떠있어서 눌러서 들어가면 세부ui에서는 노란점 표시가 없어서"): 이 차수에 찍을 포인트가 남았다 — 메뉴 단추의 점과 같은 그림
			local dot = Ui.box(holder, S.tabW - 6, -3, 6, 6, C.ink)
			Ui.box(dot, 1, 1, 4, 4, C.gold)
			dot.ZIndex = 9
			dot.Visible = false
			picker(holder, 0, -4, S.tabW, 24, "Hit", function()
				if tab ~= i then
					tab, selected = i, 1
					ctx.quick.pick(nil)
					view.paint()
				end
			end)
			tabs[i] = { label = label, under = under, job = t.job, dot = dot, awaken = t.awaken }
		end
	end

	function view.paint()
		local me = last
		if not me or not tiers then
			return
		end
		local job = SkillWindow.jobOf(me)
		for i, t in tabs do
			t.label:color(if i == tab then C.accent elseif t.awaken then C.gold elseif t.job > job then C.off else C.dim)
			t.under.Visible = i == tab
			if t.dot then
				t.dot.Visible = not t.awaken and t.job <= job and (if me.sps then (me.sps[t.job] or 0) else me.sp) > 0 -- 찍을 포인트가 남은 차수
			end
		end
		local tier = tiers[tab]
		local aw = tier.awaken == true -- 각성 탭(2026-11-14): 스킬 포인트가 없다 · 퀘스트로 배운다
		local locked = tier.job > job and not aw
		-- 스킬 포인트는 차수마다 따로다(받은 SP는 그때의 차수 스킬에만 쓴다) — 보고 있는 탭의 것을 적는다
		local pool = if me.sps then me.sps[tier.job] or 0 else me.sp
		points:set(Format.fill(WORDS.points, { n = pool }))
		if aw then
			local learned = (me.skills[tier.skills[1].id] or 0) > 0
			points:set("")
			info:set(if learned then WORDS.awakenOn else Format.fill(WORDS.awakenOff, { lv = tier.lv, quest = tier.questName or "" }))
			info:color(if learned then C.gold else C.dim)
			auto:setEnabled(false)
		else
			info:set(Format.fill(if locked then WORDS.locked else WORDS.open, { job = tier.job, lv = tier.lv, n = #tier.skills }))
			info:color(if locked then C.red else C.dim)
			auto:setEnabled(not locked and pool > 0)
		end
		for i, c in cells do
			local sk = tier.skills[i]
			c.holder.Visible = sk ~= nil
			if sk then
				local lv = me.skills[sk.id] or 0
				c.cell:setOn(i == selected)
				Ui.setPic(c.pic, Quick.pic(sk.id) or ("skill_" .. sk.id))
				c.name:set((shown(sk)).name)
				c.name:color(if i == selected then C.accent elseif not READY[sk.id] then C.off elseif lv > 0 then C.text else C.dim)
				c.level:set(("%d / %d"):format(lv, sk.max))
				c.level:color(if lv >= sk.max then C.accent else C.dim)
				c.plus:setEnabled(not aw and not locked and pool > 0 and lv < sk.max and READY[sk.id] == true and (not sk.needs or not READY[sk.needs] or (me.skills[sk.needs] or 0) > 0))
				c.minus:setEnabled(not aw and me.class ~= nil and require(lune.sim.hero).canSkillDown(me.class, job, me.skills, sk.id)) -- 내릴 수 있는가(처음 주는 레벨 · 먼저 배워야 하는 스킬 — 서버와 같은 셈)
			end
		end
		local sk = tier.skills[selected]
		if sk then
			local lv = me.skills[sk.id] or 0
			local look, lookId = shown(sk)
			Ui.setPic(detailPic, Quick.pic(sk.id) or ("skill_" .. sk.id))
			detailName:set(look.name)
			detailType:set(("%s · Lv.%d / %d"):format(TYPES[look.type] or look.type, lv, sk.max))
			local bonus = WORDS.bonus[look.type]
			local top = S.slot + 14 + (if bonus then S.textLine else 0)
			detailBonus:set(if bonus then Format.fill(bonus, { pct = BONUS }) else "")
			detailText:set(look.text)
			detailText:move(dx, top)
			local _, th = detailText:size()
			-- 알림 한 줄: 게임에 아직 없는 스킬이면 그것부터(빨강), 먼저 배워야 하는 스킬을 아직 안 배웠으면 그것(빨강), 아니면 앞 차수의 어느 기술 자리에 들어가는지
			local soon = not READY[sk.id]
			-- (2026-11-21: the name of another skill in the note follows the mode too -- in Grace the face name of that skill)
			local function nameNow(id: string): string?
				local shownId = if Quick.show then Quick.show(id) else id
				local face = if shownId ~= id then FACE[shownId] else nil
				return if face then face.name else names[id]
			end
			local needs = not soon and sk.needs and READY[sk.needs] and (me.skills[sk.needs] or 0) < 1 and nameNow(sk.needs)
			local note = if soon then WORDS.soon elseif needs then Format.fill(WORDS.needs, { name = needs }) elseif sk.replaces and names[sk.replaces] then Format.fill(WORDS.replaces, { name = nameNow(sk.replaces) }) else ""
			detailNote:color(if soon or needs then C.red else C.dim)
			detailNote:set(note)
			local below = top + math.max(1, math.floor(th / S.textLine + 0.5)) * S.textLine
			detailNote:move(dx, below + 6)
			-- 그 레벨의 효과: 지금(배웠을 때) · 다음(마스터가 아닐 때)
			local y = below + S.effGap + (if note ~= "" then S.textLine + 6 else 0)
			for i, e in effects do
				local at = lv + i - 1
				local text = if at >= 1 and at <= sk.max then SkillDamage.text(lookId, at) else nil
				e.label:set(if text then Format.fill(if i == 1 then WORDS.now else WORDS.next, { lv = at }) else "")
				e.label:color(if i == 1 then C.accent else C.dim)
				e.text:set(text or "")
				if text then
					e.label:move(dx, y)
					e.text:move(dx, y + S.textLine)
					local _, eh = e.text:size()
					y += S.textLine + math.max(1, math.floor(eh / S.textLine + 0.5)) * S.textLine
				end
			end
			-- 퀵슬롯: 놓인 칸의 키 · 놓는 법(놓으려고 고른 중이면 민트)
			local q = ctx.quick.info(sk.id, sk.type)
			local armed = ctx.quick.picked() == sk.id
			quickAt:set(if q.state == "passive" then QWORDS.passive elseif q.state == "unlearned" then QWORDS.unlearned elseif q.state == "later" then QWORDS.later elseif q.key then Format.fill(QWORDS.at, { key = q.key }) else QWORDS.none)
			quickAt:color(if q.state == "ok" and q.key then C.gold else C.dim)
			quickHint:set(if q.state ~= "ok" then "" elseif armed then QWORDS.armed else QWORDS.hint)
			quickHint:color(if armed then C.accent else C.dim)
		end
	end

	function view.refresh(me)
		last = me
		drawReset(me)
		if not tiers then
			-- 처음: 내 직업의 차수들로 탭을 만든다. 지금 배울 수 있는 가장 높은 차수의 탭부터 보여 준다
			tiers = table.clone(CLASSES.classes[me.class].tiers)
			-- 각성 탭(2026-11-14 — 공방 jobs.js AWAKEN): 직업의 각성기 하나 · 받는 퀘스트의 이름
			local aw = CLASSES.classes[me.class].awaken
			-- (아직 열지 않은 각성기 — aw.open = false · 2026-11-16: 이미 배운 사람(관리자가 써 보는 캐릭터)에게만 탭을 보인다)
			if aw and (aw.open ~= false or (me.skills[aw.id] or 0) > 0) then
				local q = require(lune.sim.quests).def(aw.quest)
				table.insert(tiers, { job = 5, lv = aw.lv, skills = { aw }, awaken = true, questName = q and q.name or "" })
			end
			for _, t in tiers do
				for _, sk in t.skills do
					names[sk.id] = sk.name
				end
			end
			buildTabs()
			tab = math.clamp(SkillWindow.jobOf(me), 1, #tiers)
		end
		view.paint()
	end
	-- 탭을 고른다(시험 · 화면 확인용)
	function view.setTab(i: number, pick: number?)
		if tiers and tiers[i] then
			tab, selected = i, pick or 1
			view.paint()
		end
	end
	return view
end

return SkillWindow
