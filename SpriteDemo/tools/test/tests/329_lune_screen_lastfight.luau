-- 아르테의 첫 장면 「마지막 싸움」을 진짜 게임 전체에서 걸어 본다(2026-12-26 S864 — tools/test/screen_game.luau)
--  이야기(공방 assetpack/lune/dev/arte_story/forest.py의 첫 장면): 「만월성 밑 · 직접 싸운다. 옛 활을 쓴다」 — 아르테는 「달빛 꿈」을 꾸지 않아 조작을 익힐 데도 없었다.
--  ① 새 아르테는 「마지막 싸움」에서 시작한다(등에 옛 나무 활) → 미션 아홉을 차례로 → 문을 닫는 장면 → 뿔나무 언덕에서 깨어난다(등에 아무것도 없다)
--  ② 경험치 · 물건(물약 말고)을 주지 않는다 · 미션이 남았으면 문이 열리지 않는다
--  ③ 사슴신의 화살을 받으면 등에 하얀 화살(1차) · 2차부터 지금의 짙은 색 · 무기 색을 염색했으면 그 색
local g = SCREEN_GAME({ seed = 329, who = "bow", order = { "bow" }, admin = true, fresh = function() end })
local rig, state, World = g.rig, g.state, g.World
local ME = rig.player
local CineView = g.creq("Client/lune/cineView")
local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
local Tut = g.sreq("ReplicatedStorage/shared/lune/sim/tutorial")
local Quests = g.sreq("ReplicatedStorage/shared/lune/sim/quests")
local Dye = g.sreq("ReplicatedStorage/shared/lune/sim/dye")
local SCENES = g.sreq("ReplicatedStorage/shared/lune/data/scenes.generated")
local BIND = g.Input.BIND
local UP, RIGHT = BIND.up.Name, BIND.right.Name
local function tap(name: string)
	rig.key(name, true)
	rig.run(0.1)
	rig.key(name, false)
	rig.run(0.25)
end
local function warp(x: number, y: number)
	local h = g.session().hero
	h.x, h.y = x, y
	Net.FireClient("Warp", ME, x, y)
	rig.run(0.6)
end
local function through(limit: number): number -- 장면을 끝까지 넘긴다
	local n = 0
	while CineView.active() and n < limit do
		n += 1
		rig.run(0.6)
		tap(UP)
	end
	return n
end
local function step(): number
	return state.me.tut.step
end

-- ---- 자료 ----
local C = Tut.COURSES.bow
expect(C ~= nil and C.scene == "lastfight" and #C.steps == 9, "아르테의 판 — 미션 아홉")
local sc = SCENES.scenes[C.scene]
expect(sc ~= nil and sc.quiet == true and sc.inst == "party" and sc.region == false, "그 맵: 사람마다 따로 · 보상이 없는 싸움 · 지역이 없다")
eq(#(sc.warps or {}), 0, "그 맵에는 맵 안의 순간이동 문이 없다")
eq(Tut.kind(C.steps[#C.steps]), "exit", "마지막 미션은 문 닫기")
for _, def in C.steps do
	if def.check.zone then
		local found = false
		for _, z in sc.tut do
			found = found or z.id == def.check.zone
		end
		expect(found, "맵에 그 미션의 자리가 있다 " .. def.check.zone)
	end
end
do -- 셈: 저장했다 되살려도 그 판 그대로 · 모르는 판은 마친 것으로
	local t = Tut.new("bow")
	eq(t.course, "bow", "새 아르테의 판")
	eq(Tut.new("riven").course, nil, "다른 직업은 달빛 꿈")
	t.step = 5
	local u = Tut.unpack(Tut.pack(t))
	expect(u.course == "bow" and u.step == 5 and not u.done, "저장 → 되살리기")
	expect(Tut.unpack({ step = 3, n = 0, done = false, course = "없는 판" }).course == nil, "모르는 판의 이름은 버린다")
	expect(Tut.dropsPotion(t), "물약 미션 앞에서는 물약이 떨어진다")
	t.step = 8
	expect(not Tut.dropsPotion(t), "마지막 무리는 물약을 떨어뜨리지 않는다")
end

-- ---- ① 처음부터 끝까지 ----
eq(SCENES.base(state.sceneKey), "lastfight", "새 아르테는 「마지막 싸움」에서 시작한다")
eq(state.sprite.who, "bow0", "등에 옛 나무 활을 멘 몸")
expect(state.actor.oldBow == true, "옛 나무 활로 쏜다")
expect(CineView.active(), "처음 장면(쓰러진 용사들)이 돈다")
through(40)
expect(not CineView.active(), "처음 장면이 끝났다")
for _, w in { "attend", "event", "notice", "quest" } do
	g.Windows.close(w)
end
eq(step(), 1, "첫 미션은 걷기")
-- 문은 아직 열리지 않는다
warp(46 * 16, 10 * 16)
tap(UP)
rig.run(1)
expect(SCENES.base(state.sceneKey) == "lastfight" and not CineView.active() and state.outroGo == nil, "미션이 남았으면 문이 열리지 않는다")
warp(sc.spawn.x, sc.spawn.y)
rig.key(RIGHT, true)
rig.run(1)
rig.key(RIGHT, false)
rig.run(0.5)
eq(step(), 2, "걷기 → 뛰기")
warp(11 * 16, 9 * 16)
rig.run(0.5)
eq(step(), 3, "턱에 올랐다 → 두 번 뛰기")
warp(15.5 * 16, 5 * 16)
rig.run(0.5)
eq(step(), 4, "높은 단 → 활 쏘기")
warp(20 * 16, 11 * 16)
local function keyOf(what: string): string? -- 그 칸의 글쇠(배치마다 다르다)
	local want = state.slotOf(what)
	for i = 1, 12 do
		local k = BIND["slot:" .. i]
		if k and state.keyName and state.keyName("slot:" .. i) == want then
			return k.Name
		end
	end
	return nil
end
local KEY = keyOf("mob") :: string
expect(KEY ~= nil, "첫 기술의 글쇠")
tap(KEY)
rig.run(0.6)
eq(step(), 5, "활을 쏘았다 → 길 뚫기")
local function fight(at: number)
	for _ = 1, 80 do
		if step() ~= at then
			return
		end
		local best, bd = nil, math.huge
		for _, m in state.mobs.mobs do
			local d = math.abs(m.x - state.body.x)
			if m.state ~= "dead" and m.state ~= "gone" and m.info.y >= 11 * 16 and d < bd then
				best, bd = m, d
			end
		end
		if best then
			g.session().hero.hp = g.session().hero.maxHp
			warp(math.max(320, best.x - 60), 11 * 16)
			rig.key(RIGHT, true)
			rig.run(0.05)
			rig.key(RIGHT, false)
			tap(KEY)
			rig.run(0.3)
		else
			rig.run(1)
		end
	end
end
fight(5)
eq(step(), 6, "용의 병사 넷 → 줍기")
for _ = 1, 20 do
	if step() ~= 6 then
		break
	end
	for _, d in World.room(g.session().scene).drops do
		warp(d.x, d.y)
		break
	end
	tap(BIND.pickup.Name)
	rig.run(0.3)
end
eq(step(), 7, "물약을 주웠다 → 마시기")
tap(keyOf("potion") :: string)
rig.run(0.8)
eq(step(), 8, "물약을 마셨다 → 마지막 무리")
local before = #World.room(g.session().scene).drops
fight(8)
eq(step(), 9, "문 앞의 병사 여섯 → 문 닫기")
expect(#World.room(g.session().scene).drops <= before, "마지막 무리는 아무것도 떨어뜨리지 않는다")
local h = g.session().hero
expect(h.level == 1 and h.xp == 0, ("경험치를 주지 않는다 — Lv.%d · %d"):format(h.level, h.xp))
warp(46 * 16, 10 * 16)
tap(UP)
rig.run(0.6)
expect(CineView.active(), "문을 잠그는 장면이 돈다")
local wore = false
local n = 0
while CineView.active() and n < 60 and SCENES.base(state.sceneKey) == "lastfight" do
	n += 1
	rig.run(0.5)
	wore = wore or state.sprite.who == "bow1"
	tap(UP)
end
expect(wore, "활을 문에 걸고 나면 등에 활이 없다")
for _ = 1, 20 do
	if SCENES.base(state.sceneKey) == "r13h" then
		break
	end
	rig.run(0.5)
end
eq(SCENES.base(state.sceneKey), "r13h", "뿔나무 언덕에서 깨어난다")
expect(state.me.tut.done == true, "첫 싸움을 마쳤다")
rig.run(1.5)
expect(CineView.active(), "초록 달 아래에서 깨어나는 장면")
through(60)
eq(state.sprite.who, "bow1", "하얀 화살을 받기 전 — 등에 아무것도 없다")
expect(state.actor.oldBow ~= true, "이제 옛 활이 아니다")

-- ---- ③ 등의 화살 ----
do
	local book = h.quests
	eq(Quests.bodyOf(book, "bow"), "bow1", "화살을 받기 전의 몸")
	Quests.finishBefore(book, "r13m4")
	book.r13m4 = { done = false, c = { 1 } }
	eq(Quests.bodyOf(book, "bow"), "bow", "사슴신의 화살을 받았다(아직 돌려주기 전) — 등에 화살")
	book.r13m4 = { done = true, c = {} }
	eq(Quests.bodyOf(book, "bow"), "bow", "끝낸 뒤에도")
	eq(Dye.shown({}, "bow", 1).point, "white", "1차의 등 화살은 하얗다")
	eq(Dye.shown({}, "bow", 2).point, nil, "2차부터 지금의 색")
	eq(Dye.shown({ point = "gold" }, "bow", 1).point, "gold", "염색한 색이 앞선다")
	eq(Dye.shown({}, "riven", 1).point, nil, "다른 직업은 그대로")
	eq(Dye.valid("point", "white"), false, "염색 창에서는 고를 수 없다")
	eq(Dye.clean({ point = "white" }).point, nil, "저장되지 않는다")
	local a = g.sreq("ReplicatedStorage/shared/lune/data/dye.generated").hidden[1]
	expect(a.page == "dye_p_white.png" and (g.sreq("ReplicatedStorage/shared/lune/data/assets.generated")[a.page] or "") ~= "", "하얀 화살의 그림판을 올렸다")
end
