-- 「달의 계승자」 — 디스코드 🐛버그・제보 「영자님」(2026-12-12): 영상의 손놀림 그대로(진짜 화면 코드 + 진짜 서버 코드 — tools/test/screen_game.luau)
--  리븐이 「추의 방」(태엽 마을 던전 r7d1) 맨 위층 왼쪽 벽에 붙어 서서 뛰기 → 공중에서 한 번 더 뛰기 → 무영 섬 → 맵 지붕 위에 섰다(몬스터에게 맞지 않고 스킬은 아래에 다 맞았다).
--  고친 것은 S732(physics.luau의 cell — 맨 윗줄이 막힌 칸이면 그 위도 막힌 칸). 여기서는 누르는 때 · 보는 쪽을 바꿔 가며 화면의 몸과 서버가 아는 자리가 모두 맵 안인지 본다
local g = SCREEN_GAME({ seed = 277, who = "riven", levels = { riven = 171 } })
local rig, state, World, SCENES, Input = g.rig, g.state, g.World, g.SCENES, g.Input
local P = g.sreq("ReplicatedStorage/shared/lune/sim/physics")
local Net = g.sreq("ReplicatedStorage/shared/lune/net/net")
local ME = rig.player
local KEY = "r7d1"
local scene = SCENES.scenes[KEY]
expect(scene ~= nil and scene.name == "추의 방", "영상의 맵")
World.jump(ME, KEY)
rig.run(5)
local s = g.session()
expect(string.sub(state.sceneKey, 1, 4) == KEY and string.sub(s.scene, 1, 4) == KEY, "추의 방에 섰다")
-- 무영 섬이 놓인 키
local key = nil
for i, what in state.slots do
	if what == "rv_phantom" then
		key = Input.BIND["slot:" .. i]
	end
end
expect(key ~= nil, "무영 섬이 퀵슬롯에 있다")
local function press(name: string, t: number?)
	rig.key(name, true)
	rig.run(t or 0.03)
	rig.key(name, false)
end
local TOP = 112 -- 맨 위층의 높이(일곱째 줄의 발판)
local n, cast, out = 0, 0, 0
for _, side in { "left", "right" } do
	for _, face in { false, true } do -- 벽을 본 채 · 돌아서서(영상은 돌아서서 썼다)
		for wait = 0, 0.5, 0.05 do -- 두 번째로 뛰고 나서 무영 섬을 누르기까지
			rig.run(0.2)
			-- 맨 위층의 벽 곁으로
			local hero = s.hero
			hero.hp = hero.maxHp
			hero.x, hero.y = if side == "left" then 60 else scene.w * 16 - 60, TOP
			Net.FireClient("Warp", ME, hero.x, hero.y)
			rig.run(0.3)
			rig.key(Input.BIND[side].Name, true)
			rig.run(0.6)
			rig.key(Input.BIND[side].Name, false)
			if face then
				press(Input.BIND[if side == "left" then "right" else "left"].Name, 0.05)
			end
			hero.cds.rv_phantom = nil
			if state.cds then
				state.cds.rv_phantom = nil
			end
			press(Input.BIND.jump.Name)
			rig.run(0.3)
			press(Input.BIND.jump.Name)
			rig.run(wait)
			local x0 = state.body.x
			press(key.Name)
			local top = math.huge
			local far = 0
			for _ = 1, 16 do
				rig.run(0.05)
				top = math.min(top, state.body.y, hero.y)
				far = math.max(far, math.abs(state.body.x - x0))
			end
			rig.run(0.5)
			n += 1
			if far > 20 then
				cast += 1
			end
			if top <= 32 or P.solidBox(scene, state.body.x, state.body.y) then
				out += 1
			end
			expect(top > 32, ("%s 벽 · 돌아섬 %s · %.2f초 뒤: 지붕 위로 나가지 않는다(가장 높은 자리 %.0f)"):format(side, tostring(face), wait, top))
			expect(not P.solidBox(scene, state.body.x, state.body.y) and math.abs(state.body.y - hero.y) < 8 and math.abs(state.body.x - hero.x) < 8,
				("%s 벽 · %.2f초 뒤: 화면(%.0f, %.0f)과 서버(%.0f, %.0f)가 맵 안의 같은 자리"):format(side, wait, state.body.x, state.body.y, hero.x, hero.y))
		end
	end
end
print(("    영상의 손놀림 %d번 · 무영 섬으로 옮겨진 것 %d번 · 지붕 위로 나간 것 %d번"):format(n, cast, out))
expect(cast >= n / 4, "무영 섬이 실제로 나갔다")
g.close()
