-- 「달의 계승자」 — 디버그 AI(client/lune/debugBot.luau)가 진짜 화면 코드 + 진짜 서버 코드 위에서 게임을 해 본다(2026-12-13 S744).
--  사용자 2026-12-13: "에이전트로 게임 플레이 해보는걸 만들어봐 그걸 내가 스튜디오에서도 볼수있게 … 어떤 디버깅용 … ai 를 설계하는거지"
--  Studio에서는 Workspace의 속성 LuneBot = "quest" 등으로 켠다(화면 왼쪽의 판). 이 시험은 같은 AI를 오프라인 틀(SCREEN_GAME)에서 돌려 본다:
--   ① 설정 글(sim/botSpec.luau — LuneGuest · LuneBot)을 서버 · 화면이 같이 읽는다
--   ② 퀘스트: 마을에서 받아 문을 지나 해내고 돌려준다(Lv.30 리븐 · 처음 퀘스트부터) ③ 사냥: 사냥터에서 몬스터를 잡는다 ④ 맵 돌기: 문으로 걸어서 여러 맵을 돈다
--   ⑤ 판: 할 일 단추 · 멈춤 단추가 듣는다 ⑥ 돌리는 동안 화면 · 서버 오류 0 · AI가 적은 「이상한 것」 0
--  길게: LUNE_BOT=quest:1800 python tools/test/run.py 286_lune_debug_bot (hunt · tour도 · 끝에 AI의 보고를 찍는다 — 실패로 치는 것은 오류와 이상한 것)
--  그 전에 AI가 찾은 것(고침): 「무너진 다리」의 오른쪽 문 곁 간이 포탈 — 화살표 「↑」를 따라 누르면 간이 포탈이 잡혀 끝없이 돌았다(ui/navi.luau Navi.grabs)
local BotSpec = req("ReplicatedStorage/shared/lune/sim/botSpec")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")

-- ① 설정 글
do
	local C = CLASSES.classes
	local a, b, c = BotSpec.bot("quest", C)
	eq(a, "quest", "LuneBot quest → 할 일")
	eq(b, BotSpec.CLASS, "직업을 안 적으면 " .. BotSpec.CLASS)
	eq(c, nil, "레벨을 안 적으면 nil")
	a, b, c = BotSpec.bot("tour:reaper:60", C)
	expect(a == "tour" and b == "reaper" and c == 60, "tour:reaper:60")
	expect(BotSpec.bot("dance", C) == nil, "모르는 할 일은 읽지 않는다")
	expect(BotSpec.bot("quest:nobody", C) == nil, "없는 직업은 읽지 않는다")
	expect(BotSpec.bot(nil, C) == nil, "속성이 없으면 nil")
	-- LuneGuest가 먼저(그 전의 읽기 그대로) · 없으면 LuneBot의 직업 · 레벨
	a, b, c = BotSpec.pick("mooni:120:cast", "quest:riven:30", C)
	expect(a == "mooni" and b == 120 and c == "cast", "LuneGuest가 먼저")
	a, b = BotSpec.pick("new", "quest", C)
	expect(a == "new" and b == nil, "LuneGuest new")
	a, b, c = BotSpec.pick(nil, "hunt:salamander:45", C)
	expect(a == "salamander" and b == 45 and c == nil, "LuneGuest가 없으면 LuneBot의 직업 · 레벨")
	expect(BotSpec.pick("foo", nil, C) == nil, "읽을 수 없으면 임시 캐릭터가 아니다")
end

local RUN = BOT_RUN
local LV = if RUN and RUN.level then math.clamp(RUN.level, 1, 200) else 30
local g = SCREEN_GAME({ seed = SCREEN_SEED or 286, who = SCREEN_WHO or "riven", long = true, levels = { axion = LV, riven = LV, reaper = LV, salamander = LV, mooni = LV } })
local rig, state, World, SCENES = g.rig, g.state, g.World, g.SCENES
-- LUNE_BOT_HP=몫: 이 시험에서만 이야기 · 주간 보스의 체력을 그만큼(2026-12-14 S746 — AI의 아무 장비 · 혼자로는 파티용 보스의 뒤쪽 기믹(체력 절반 · 25%)까지 가지 못한다.
--  게임의 수는 그대로 — 서버가 읽는 이 시험의 표만 바꾼다. 보고에 적어 둔다)
if RUN and RUN.hp then
	local COMBAT = g.sreq("ReplicatedStorage/shared/lune/data/combat.generated")
	local n = 0
	for _, kind in COMBAT.mobs do
		if kind.story then
			if kind.hp then
				kind.hp *= RUN.hp
			end
			for _, wk in kind.story.week or {} do
				if wk.hp then
					wk.hp *= RUN.hp
				end
			end
			n += 1
		end
	end
	print(("[시험] 보스 %d마리의 체력 ×%g(이 시험에서만)"):format(n, RUN.hp))
end
local Bot = g.creq("Client/lune/debugBot")
-- 손가락(client/lune/finger.luau): 시험 틀에서는 진짜 마우스 누름으로 단추를 누른다(그 점의 맨 위 것만 받는다 — 덮인 단추는 눌리지 않는다)
local Finger = g.creq("Client/lune/finger")
Finger.rig = { buttons = rig.buttons, press = rig.press }
Bot.say = print -- (블랙박스 같은 여러 줄 — 화면 코드의 print는 시험 틀이 받지 않는다)
-- 어디서 시작하나(길게 돌릴 때 — LUNE_BOT의 넷째 칸): 장면 이름이면 거기 · 지역(r5)이면 그 지역에서 처음 받을 퀘스트를 주는 사람이 선 맵
-- 콘텐츠 하나만(LUNE_BOT=content:초:레벨:<보스 id · 던전 · 토벌 · daily_지역>[:hard]): 그 자리에서 그것만 한다(2026-12-14 S746 — 기믹을 하나씩 본다)
local ONLY = nil
if RUN and RUN.mode == "content" and RUN.at and not SCENES.scenes[RUN.at] and not string.match(RUN.at, "^r%d+$") and RUN.at ~= "ct" then
	ONLY = RUN.at
end
if RUN and RUN.at and not ONLY then
	local at = RUN.at
	if not SCENES.scenes[at] then
		local Quests = g.sreq("ReplicatedStorage/shared/lune/sim/quests")
		local QD = g.sreq("ReplicatedStorage/shared/lune/data/quests.generated")
		local first = nil
		for _, q in QD.list do
			if q.playable and tostring(q.region) == at and Quests.state(state.quests or {}, state.me.level, q.id) == "open" and (first == nil or q.lv < first.lv) then
				first = q
			end
		end
		local keys = {}
		for key, sc in SCENES.scenes do
			if typeof(key) == "string" and not string.find(key, "#", 1, true) and not sc.ship then -- (배 · 비행선의 갑판에서는 시작하지 않는다 — 떠나지 않는 배에 선다)
				table.insert(keys, key)
			end
		end
		table.sort(keys)
		local where, spare = nil, nil
		for _, key in keys do
			local sc = SCENES.scenes[key]
			for _, n in sc.npcs or {} do
				if first and n.id == first.giver and (where == nil or tostring(sc.region) == at) then
					where = key
				end
			end
			if not spare and tostring(sc.region) == at and sc.npcs and #sc.npcs > 0 then
				spare = key
			end
		end
		where = where or spare
		print(("[시작] %s의 첫 퀘스트 %s → %s"):format(at, first and first.name or "없음", tostring(where)))
		at = where
	end
	if at then
		World.jump(rig.player, at)
		rig.run(3)
	end
end
local errors0 = #rig.order

local function play(bot, secs: number)
	if RUN and RUN.trace and not bot.traced then
		bot.traced = true
		local line0 = bot.line
		bot.line = function(self, text)
			print(("  %d:%02d %s"):format(self.t // 60, self.t % 60, text))
			return line0(self, text)
		end
	end
	for i = 1, secs do
		rig.run(1)
		if i % 15 == 0 then
			bot:drawPanel()
		end
		-- LUNE_BOT_TRACE=초: 그 간격마다 AI가 무엇을 · 어디서(그 사이의 일 줄도)
		if RUN and RUN.trace and i % RUN.trace == 0 then
			local b = state.body
			local lead = state.boss and state.boss.list and state.boss.list[1]
			local boss = if lead then (" · 보스 %s %.1f%% %s"):format(tostring(lead.m.info.kind), 100 * math.max(0, lead.m.hp or 0) / (lead.m.info.maxHp or 1), tostring(lead.m.state)) else ""
			local me = state.me
			-- 몸의 상태(움직이지 못하는 까닭을 찾는다): 묶임(held) · 얼음(icedTill) · 기술 중 · 뛰는 중(AI의 계획) · 바쁨 · 누르는 키
			local flags = {}
			if state.held then
				table.insert(flags, "묶임")
			end
			if state.icedTill and state.icedTill > os.clock() then
				table.insert(flags, "얼음")
			end
			if state.skill then
				table.insert(flags, "기술 중")
			end
			if bot.plan then
				table.insert(flags, "뛰는 중")
			end
			if state.busy then
				table.insert(flags, "바쁨")
			end
			local keys = {}
			for a in bot.held do
				table.insert(keys, a)
			end
			table.sort(keys)
			if #keys > 0 then
				table.insert(flags, "키 " .. table.concat(keys, "+"))
			end
			print(("~ %d:%02d %s (%d, %d)%s Lv.%s 체력 %s/%s%s%s · %s"):format(i // 60, i % 60, tostring(state.sceneKey), b.x, b.y, if b.ground then "" else " 공중", tostring(me and me.level), tostring(me and me.hp), tostring(me and me.maxHp), boss, if #flags > 0 then " [" .. table.concat(flags, " · ") .. "]" else "", bot.doing))
		end
	end
end
local function issues(bot): string
	local out = {}
	for _, k in bot.order do
		local r = bot.issues[k]
		table.insert(out, ("%s ×%d %s"):format(r.kind, r.n, r.first))
	end
	return table.concat(out, " / ")
end

if RUN then
	local bot = Bot.start(state, RUN.mode, {})
	bot.weekMode = if RUN.hard then "hard" else "normal"
	bot.only = ONLY
	play(bot, RUN.secs)
	print(bot:report())
	eq(bot:issueCount(), 0, "디버그 AI가 적은 이상한 것: " .. issues(bot))
else
	-- ② 퀘스트(처음 퀘스트부터 — 마을의 주민에게 받아 문을 지나 해낸다)
	local bot = Bot.start(state, "quest", {})
	expect(bot.body ~= nil and rig.playerGui:FindFirstChild("LuneBotPanel") ~= nil, "판이 떴다")
	play(bot, 150)
	print(bot:report())
	expect(bot.stats.quests >= 1, ("퀘스트를 끝냈다(%d개)"):format(bot.stats.quests))
	expect(bot.stats.levels >= 1, "레벨이 올랐다")
	eq(bot:issueCount(), 0, "퀘스트: AI가 적은 이상한 것: " .. issues(bot))
	-- ⑤ 판의 단추: 「사냥」 → 할 일이 바뀐다 · 「멈춤」 → 키를 놓고 멈춘다 · 「다시」
	local function press(name: string)
		local b = g.findButton("LuneBotPanel.Panel." .. name)
		expect(b ~= nil, "판의 단추 " .. name)
		if b then
			rig.press(b.x, b.y)
			rig.run(0.2)
		end
	end
	-- (2026-12-20 S809: 150초째에 봇이 맵을 옮기는 중이면 장면 막(LuneCurtain.Shade)이 화면을 모두 덮어 단추가 하나도 눌리지 않는다 —
	--  막이 걷혀 판의 단추가 보일 때까지 기다린다(5초까지). 봇이 하는 일의 차례가 조금만 바뀌어도 그 순간이 맵 옮김과 겹쳤다)
	for _ = 1, 50 do
		if g.findButton("LuneBotPanel.Panel.Mode_hunt") then
			break
		end
		rig.run(0.1)
	end
	press("Mode_hunt")
	eq(bot.mode, "hunt", "「사냥」 단추로 할 일이 바뀐다")
	press("Pause")
	expect(bot.on == false and next(bot.held) == nil, "「멈춤」: 멈추고 누르던 키를 모두 놓는다")
	press("Pause")
	expect(bot.on == true, "「다시」")
	bot:drawPanel()
	expect(string.find(bot.body.Text, "디버그 AI · 사냥", 1, true) ~= nil, "판의 첫 줄: " .. string.sub(bot.body.Text, 1, 60))
	-- ③ 사냥: 몬스터가 사는 첫 사냥터로 옮겨 잡는다
	local field = nil
	for _, key in { "r1a1", "r1a2", "r1b1" } do
		local sc = SCENES.scenes[key]
		if sc and sc.mobs and #sc.mobs > 0 then
			field = key
			break
		end
	end
	expect(field ~= nil, "사냥터")
	World.jump(rig.player, field :: string)
	rig.run(3)
	local kills0 = bot.stats.kills
	play(bot, 45)
	expect(bot.stats.kills - kills0 >= 3, ("사냥: 잡았다(%d마리)"):format(bot.stats.kills - kills0))
	eq(bot:issueCount(), 0, "사냥: AI가 적은 이상한 것: " .. issues(bot))
	-- ④ 맵 돌기: 문으로 걸어서
	bot:setMode("tour")
	play(bot, 120)
	print(bot:report())
	expect(bot.stats.maps >= 4, ("맵 돌기: 들른 맵 %d곳"):format(bot.stats.maps))
	eq(bot:issueCount(), 0, "맵 돌기: AI가 적은 이상한 것: " .. issues(bot))
	-- ⑦ (2026-12-18 S799) 콘텐츠 「의자」 · 「눈길 질주」만: 마을에서 — 가방 「캐시」 탭의 칸 → 「의자에 앉기」 → 화면 · 서버 → 걸으면 일어난다 /
	--  이벤트 창의 「달리기」 → 잘 뛰는 사람의 손으로 달린다 → 서버가 기록을 받고 점수가 화면과 같다
	do
		local s = World.session(rig.player)
		s.acct.bm.chairs = s.acct.bm.chairs or {}
		s.acct.bm.chairs.chair_teacup = true -- (의자 하나 — 상자를 연 것처럼)
		state.cash = nil -- (캐시 탭을 누르면 서버에 다시 묻는다)
		-- (시험 화면의 시계는 12월 6일 — 눈길 질주가 여는 날의 낮으로 이 계정만 옮긴다: 관리자 미리 보기와 같은 wn.shift)
		local Race = g.sreq("ReplicatedStorage/shared/lune/sim/race")
		local Winter = g.sreq("ReplicatedStorage/shared/lune/sim/winter")
		local raceNoon = Race.dayAt(Race.DATA.from) * 86400 - 9 * 3600 + 12 * 3600
		s.evShift = math.max(0, raceNoon - Winter.clock()) -- (관리자의 「이벤트 미리 보기」가 쓰는 칸 — adminOps의 evApply가 계정의 기록에 단다)
		if s.acct.wn then
			s.acct.wn.shift = s.evShift
		end
		World.jump(rig.player, "town")
		rig.run(3)
		for _, only in { "chair", "race" } do
			bot.jobs, bot.job, bot.only = nil, nil, only
			bot:setMode("content")
			local n0 = #bot.results
			play(bot, if only == "race" then 660 else 60)
			local r = bot.results[n0 + 1]
			print(("[⑦ %s] %s"):format(only, if r then tostring(r.result) else "결과 없음"))
			if only == "chair" then
				expect(r ~= nil and string.find(tostring(r.result), "앉음 · 걸어서 일어남", 1, true) ~= nil, "의자: 가방에서 앉고 걸어서 일어났다 — " .. (if r then tostring(r.result) else "결과 없음"))
			else
				expect(r ~= nil and string.find(tostring(r.result), "점 · 눈꽃", 1, true) ~= nil, "눈길 질주: 달리고 서버가 기록을 받았다 — " .. (if r then tostring(r.result) else "결과 없음"))
			end
			eq(bot:issueCount(), 0, only .. ": AI가 적은 이상한 것: " .. issues(bot))
		end
	end
	bot:stop()
	expect(rig.playerGui:FindFirstChild("LuneBotPanel") == nil and state.bot == bot and not bot.on, "끄면 판이 사라진다")
	state.bot = nil
end
-- ⑥ 돌리는 동안 화면 · 서버의 오류
for i = errors0 + 1, #rig.order do
	local k = rig.order[i]
	if not string.find(k, "[디버그 AI]", 1, true) then -- (AI가 적은 이상한 것은 위에서 따로 센다 — Studio의 출력 창에서 노란 줄로 보이게 warn으로 찍는다)
		expect(false, "오류: " .. k .. " ×" .. rig.errors[k].n)
	end
end

-- 사냥기 · 보스기가 따로 없는 직업(궁수 — 평타 하나로 싸운다 · 2026-12-23 S845)도 쓸 기술을 고른다: 그 평타는 COMBAT.skills가 아니라 COMBAT.cast에 있다
do
	local bot = Bot.new({ who = "bow", me = { skills = { bw_arrow = 1, bw_dash = 1 } }, cds = {}, clock = 0 }, "hunt")
	eq(bot:nextSkill(), "bw_arrow", "궁수의 디버그 봇은 평타 「마법 화살」을 고른다")
	local bot2 = Bot.new({ who = "reaper", me = { skills = { rp_double = 1 } }, cds = {}, clock = 0 }, "hunt")
	eq(bot2:nextSkill(), "rp_double", "다른 직업은 전과 같이 사냥기 · 보스기를 고른다")
end
