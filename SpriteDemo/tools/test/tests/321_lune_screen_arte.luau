-- 아르테의 처음을 진짜 게임 전체에서 걸어 본다(2026-12-25 S855 — tools/test/screen_game.luau): 하나를 돌려주면 다음 것이 그 자리에서 이어진다.
--  사용자 2026-12-25: "아르테 레벨 5에서 가르쳐주세요 퀘스트가 자연스럽게 연결이안되고 뚝끊기잖아 뭐해야될지 붕뜨는 부분이 있으면 어떻게하자는거야" ·
--   "퀘스트 하나 마치고 다음 퀘스트 자동길찾기좀해라 자동수락이되던가 … 직업전용마을인데 너무 불편하잖아 초반에"
--  ① Lv.5 — 「빛으로 된 활」(데굴밤 여덟 마리를 다 잡았다)을 잎새에게 「위」 글쇠로 돌려준다 → 말을 넘기면 「가르쳐 주세요」를 이미 받았고, 잎새의 말이 이어서 뜨고, 길찾기가 켜져 있다
--  ② 주는 사람이 바뀌는 자리(산딸기 → 잎새): 산딸기 앞에서 「(잎새가 시무룩한 얼굴로 다가왔다.)」부터 잎새의 이름으로 뜬다 · 할 일로 길을 가리킨다
--  ③ 대쉬의 그림자 색 · 주민 그림의 한 점 = 정수 화소
local g = SCREEN_GAME({
	seed = 321,
	who = "bow",
	order = { "bow" },
	admin = true,
	fresh = function(h, sreq)
		local Hero = sreq("ReplicatedStorage/shared/lune/sim/hero")
		Hero.gainXp(h, 541) -- (앞의 넷의 보상 429 + 데굴밤 여덟 112)
		for i = 1, 4 do
			h.quests["r13m" .. i] = { done = true, c = {} }
		end
		h.quests.r13m5 = { done = false, c = { 8 } }
	end,
})
local rig, state, World = g.rig, g.state, g.World
local session = g.session
local ME = rig.player
local Talk = g.creq("Client/lune/ui/talk")
local Quests = g.sreq("ReplicatedStorage/shared/lune/sim/quests")
local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
local Stage = g.Stage
local UP = g.Input.BIND.up.Name
local function tap(name: string)
	rig.key(name, true)
	rig.run(0.1)
	rig.key(name, false)
	rig.run(0.25)
end
for _, w in { "attend", "event", "notice" } do
	g.Windows.close(w)
end
-- 그 사람 앞에 선다
local function standBy(scene: string, id: string)
	if state.sceneKey ~= scene then
		World.jump(ME, scene)
		rig.run(5)
	end
	expect(state.sceneKey == scene, "그 맵에 왔다 " .. scene .. " · 지금 " .. tostring(state.sceneKey))
	for _, npc in state.view.npcs do
		if npc.def.id == id then
			session().hero.x, session().hero.y = npc.def.x, npc.def.y
			Net.FireClient("Warp", ME, npc.def.x, npc.def.y)
			rig.run(1)
			return npc
		end
	end
	expect(false, "그 사람이 없다 " .. id)
	return nil
end
-- 말을 끝까지 넘기며 뜬 말(이름 · 글)을 모은다. secs 동안 아무 말도 없으면 끝
local seen
local function talkThrough(limit: number)
	seen = {}
	local quiet, n = 0, 0
	while quiet < 35 and n < limit do -- (장의 제목 띠가 뜨는 동안은 다음 말을 기다린다)
		n += 1
		if Talk.npc then
			quiet = 0
			table.insert(seen, { who = Talk.npc.id, name = Talk.npc.name })
			tap(UP)
		else
			quiet += 1
			rig.run(0.2)
		end
	end
end
local function heard(id: string): boolean
	for _, s in seen do
		if s.who == id then
			return true
		end
	end
	return false
end
local function book()
	return session().hero.quests
end

-- ①
expect(session().hero.level == 5, "Lv.5에서 시작 — " .. session().hero.level)
expect(Quests.isReady(book(), "r13m5"), "「빛으로 된 활」을 다 했다")
standBy("r13h", "ipsae")
tap(UP)
expect(Talk.npc ~= nil and Talk.npc.id == "ipsae", "잎새에게 말을 걸었다")
talkThrough(160)
expect(book().r13m5.done == true, "돌려줬다")
expect(book().r13m6 ~= nil and book().r13m6.done == false, "「가르쳐 주세요」를 그 자리에서 받았다(Lv." .. session().hero.level .. ")")
expect(state.quests.r13m6 ~= nil, "화면도 안다")
eq(state.navi, "r13m6", "길찾기가 저절로 켜졌다")
expect(Quests.goal(book(), session().hero.level).scene == "r13a2", "길찾기의 목표 = 족제비가 있는 맵")
expect(Talk.npc == nil and state.flowTalk == nil, "말이 다 끝났다")
expect(#seen >= 12, "돌려주는 말 뒤에 「가르쳐 주세요」의 말까지 이어서 들었다 " .. #seen)

-- ② 여울 가재를 다 잡고 산딸기에게
Quests.finishBefore(book(), "r13m7")
g.sreq("ReplicatedStorage/shared/lune/sim/hero").gainXp(session().hero, 2500)
book().r13m6 = { done = true, c = { 8 } }
book().r13m7 = { done = false, c = { 8 } }
Net.FireClient("Quests", ME, Quests.view(book()))
rig.run(1)
talkThrough(110)
standBy("r13t", "sanddalgi")
tap(UP)
expect(Talk.npc ~= nil and Talk.npc.id == "sanddalgi", "산딸기에게 말을 걸었다 " .. tostring(Talk.npc and Talk.npc.id))
talkThrough(160)
expect(book().r13m7.done == true and book().r13m8 ~= nil and book().r13m8.done == false, "돌려주자 「당기고, 멈추고, 놓는다」를 받았다")
expect(heard("ipsae"), "산딸기 앞에서 잎새의 말이 이어진다")
for _, s in seen do
	if s.who == "ipsae" then
		eq(s.name, "잎새", "이름표도 잎새")
		break
	end
end
eq(state.navi, "r13m8", "길찾기는 다음 할 일로")
expect(Quests.goal(book(), session().hero.level).scene == "r13h", "과녁이 있는 뿔나무 언덕")
expect(state.sceneKey == "r13t", "맵은 그대로")

-- ②-2 레벨이 모자란 채 끝냈어도(보상을 다 못 받은 옛 캐릭터 …): 사냥으로 레벨이 오르는 순간 저절로 받고, 말과 길찾기가 이어진다
do
	local b = book()
	local lv = session().hero.level
	for i = 1, 17 do
		b["r13m" .. i] = if i <= 9 then { done = true, c = {} } else nil
	end
	session().hero.level, session().hero.xp = 15, 0
	Net.FireClient("Quests", ME, Quests.view(b))
	rig.run(1)
	state.navi = nil
	expect(b.r13m10 == nil, "Lv.15에서는 아직 「골짜기의 화살 하나」(Lv.16)를 못 받는다")
	local W = World
	local N = g.sreq("ReplicatedStorage/shared/lune/config/numbers")
	g.sreq("ReplicatedStorage/shared/lune/sim/hero").gainXp(session().hero, N.xpNeed(15))
	Net.FireClient("Quests", ME, Quests.view(session().hero.quests)) -- (사냥에서 레벨이 오르면 서버가 보낸다)
	rig.run(1.5)
	expect(book().r13m10 ~= nil and state.navi == "r13m10", "Lv.16이 되는 순간 받고 길찾기가 켜진다")
	talkThrough(110)
	expect(heard("gasi"), "옹이의 말이 이어진다")
	local _ = lv, W
end

-- ③ 대쉬의 색 · 주민의 점
do
	local Effects = g.creq("Client/lune/effects")
	local CLASSES = g.creq("ReplicatedStorage/shared/lune/data/classes.generated")
	eq(Effects.dashTone("bow"), "bowdash", "아르테의 대쉬 = 검은 그림자")
	for _, who in { "axion", "riven", "reaper", "salamander", "mooni" } do
		eq(Effects.dashTone(who), CLASSES.classes[who].tone, who .. "의 대쉬는 직업 색 그대로")
	end
	local c = Effects.TONE.bowdash
	expect(c.n.R < 0.15 and c.n.G < 0.15 and c.n.B < 0.25 and c.l.B < 0.5, "거의 검은 보라 · 아주 어두운 보라")
	local SceneView = g.creq("Client/lune/sceneView")
	local real = Stage.scale
	for _, k in { 2, 2.94, 3, 4, 4.68, 5, 6, 8 } do
		Stage.scale = k
		for _, npc in state.view.npcs do
			SceneView.npcFit(npc)
			local dot = npc.fit.Scale * k
			expect(math.abs(dot - math.floor(dot + 0.5)) < 1e-6 and dot >= 1, ("화면 %.2f배: 주민의 한 점 = 정수 화소(%.3f)"):format(k, dot))
		end
	end
	Stage.scale = 5
	local npc = state.view.npcs[1]
	SceneView.npcFit(npc)
	expect(math.abs(npc.dw - 38.4) < 1e-6 and math.abs(npc.dh - 33.6) < 1e-6, "1080p에서는 정확히 1.2배(38.4 x 33.6점 — 2026-11-24 「npc 크기는 1.2배로」)")
	expect(npc.label.AnchorPoint == Vector2.new(0.5, 1) and npc.label.Position.Y.Offset == npc.def.y and npc.label.Size.X.Offset == npc.nw, "발밑 가운데를 기준으로 줄인다")
	Stage.scale = real
	SceneView.npcFit(npc)
end
g.close()
