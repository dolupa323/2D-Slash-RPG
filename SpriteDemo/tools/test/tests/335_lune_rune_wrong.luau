-- 룬 해방: 틀린 화살표를 누르면 빨간 칸 없이 그 자리에서 판이 닫힌다(2026-12-27 S870 사용자 "룬 틀렸을때 빨간색으로 표시하지말고 바로 끝나는걸로해")
--  · 맞게 누르면 전처럼 해방 · 룬이 나와 있을 때의 칸 글 = 「출현」(사용자 "룬 나옴 이라는 워딩 이상하잖아")
local g = SCREEN_GAME({ seed = 335, who = "riven", levels = { riven = 92 } })
local rig, state, World = g.rig, g.state, g.World
local ME = rig.player
rig.run(3)
World.jump(ME, "r4a1")
rig.run(6)
local RG = g.sreq("ServerScriptService/server/lune/modules/runeGuard")
local RuneView = g.creq("Client/lune/runeView")
local W = g.creq("ReplicatedStorage/shared/lune/data/rune.generated").rune.words
local C = g.creq("Client/lune/ui/ui").COLOR
local s = World.session(ME)
s.hero.god = true
for _, m in World.room(s.scene).mobs do
	m.state, m.hp, m.t, m.respawn = "gone", 0, 0, 1e9
end
eq(W.nextOut, "출현", "룬 칸의 글")
-- 내 룬이 나온다
local p = s.macro and s.macro.runeP or s.runeP or s.rune
expect(typeof(p) == "table", "내 룬의 셈")
p.h = 1e6
rig.run(2.5)
expect(p.mine ~= nil and p.mine.key == s.scene, "내 룬이 나왔다")
local PT = g.creq("Client/modules/ui/pixelText")
local function seen(text: string): boolean
	for _, t in PT.Texts() do
		if t == text then
			return true
		end
	end
	return false
end
expect(seen("출현"), "버프 줄의 룬 칸 아래에 「출현」")
expect(not seen("나옴"), "「나옴」은 없다")
local function stand()
	s.hero.x, s.hero.y = p.mine.x, p.mine.y
	state.body.x, state.body.y = p.mine.x, p.mine.y
	s.trust = true
	rig.run(0.5)
end
local function reds(): number
	local n = 0
	for _, e in rig.painted() do
		if e.t.ClassName == "Frame" and e.t.BackgroundTransparency < 1 and e.t.BackgroundColor3 == C.red and e.w > 15 and e.h > 15 and math.abs(e.w - e.h) < 2 then
			n += 1
		end
	end
	return n
end
local function open()
	stand()
	expect(RuneView.tryStart(state.body.x, state.body.y), "룬 곁에서 ↑")
	rig.run(0.4)
	expect(RuneView.prompting(), "화살표 판이 떴다")
end
local KEY = { up = "Up", down = "Down", left = "Left", right = "Right" }
local function tap(dir: string)
	rig.key(KEY[dir], true)
	rig.run(0.02)
	rig.key(KEY[dir], false)
end
local WRONG = { up = "down", down = "up", left = "right", right = "left" }
-- 첫 화살표부터 틀린다 → 바로 닫힌다
open()
local try = p.try.arrows
tap(WRONG[try[1]])
expect(not RuneView.prompting(), "틀리자마자 판이 닫혔다")
eq(reds(), 0, "빨간 칸이 없다")
rig.run(0.3)
eq(p.try, nil, "서버의 문제도 끝났다")
expect(p.mine ~= nil and p.retryAt > 0, "룬은 그대로 있다 · 잠깐 뒤 다시 풀 수 있다")
-- 하나 맞고 둘째에서 틀린다
rig.run(4.5)
open()
try = p.try.arrows
tap(try[1])
expect(RuneView.prompting(), "맞으면 이어진다")
tap(WRONG[try[2]])
expect(not RuneView.prompting(), "둘째에서 틀려도 바로 닫혔다")
eq(reds(), 0, "빨간 칸이 없다")
-- 다 맞으면 해방
rig.run(4.5)
open()
try = p.try.arrows
for _, a in try do
	tap(a)
end
rig.run(0.5)
expect(not RuneView.prompting() and p.mine == nil and p.buffUntil > 0, "차례대로 맞으면 해방")
eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
g.close()
