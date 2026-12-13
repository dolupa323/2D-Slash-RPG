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
local Bot = g.creq("Client/lune/debugBot")
-- 어디서 시작하나(길게 돌릴 때 — LUNE_BOT의 넷째 칸): 장면 이름이면 거기 · 지역(r5)이면 그 지역에서 처음 받을 퀘스트를 주는 사람이 선 맵
if RUN and RUN.at then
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
			print(("~ %d:%02d %s (%d, %d)%s Lv.%s · %s"):format(i // 60, i % 60, tostring(state.sceneKey), b.x, b.y, if b.ground then "" else " 공중", tostring(state.me and state.me.level), bot.doing))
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
