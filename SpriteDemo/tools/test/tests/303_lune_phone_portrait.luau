-- 폰을 세로로 든 채 들어와도 게임 화면이 가로 화면에 꽉 찬다(2026-12-23 S846 — 디스코드 버그 제보 「엄」: "이거 모바일만 그런건가요?" + 사진)
--  사진의 폰 = 956 x 440점(2868 x 1320). 게임 화면이 왼쪽 62(노치만큼 들어간 화면 틀의 왼쪽 끝) · 위 306 · 폭 440점에 작게 놓이고 나머지는 검었다
--   = 그 폰을 세로로 세운 화면(노치 · 아래 띠를 뺀 440 x 860)에서 Stage의 fit이 내는 값(① 이 그대로 확인한다).
--  ② 화면 키보드가 떠 있다고 나와도(Roblox 앱의 검색 칸에서 막 들어온 때) 화면이 가로로 돌아가면 바로 다시 맞춘다
--  ③ 크기가 바뀌었다는 신호를 놓쳐도 0.5초 안에 다시 맞춘다  ④ 가로인 채로 키보드에 높이만 줄면 전처럼 그대로 둔다(창이 닫히지 않게) · 키보드가 내려가면 맞춘다
local LAND_W, LAND_H = 832, 419 -- 가로로 돌아간 그 폰의 화면 틀(양옆 62 · 아래 21을 뺀 것)
local function near(a: number, b: number): boolean
	return math.abs(a - b) <= 1
end
local function holderOf(rig)
	local h = rig.playerGui.LuneStage.Holder
	return h.Position.X.Offset, h.Position.Y.Offset, h.Size.X.Offset, h.Size.Y.Offset
end
local function full(rig, label: string)
	local x, y, w, h = holderOf(rig)
	expect(near(w, 745) and near(h, LAND_H) and near(x, 43) and near(y, 0), ("%s: 게임 화면이 가로 화면에 꽉 찬다(자리 %d, %d · 크기 %d x %d)"):format(label, x, y, w, h))
end
local g = SCREEN_GAME({
	seed = 303,
	who = "reaper",
	before = function(rig)
		rig.touchMode(true)
		rig.resize(440, 860)
		rig.raw(rig.clientServices.UserInputService, "OnScreenKeyboardVisible", true)
	end,
	started = function(rig, Stage)
		-- ① 세로 화면에서 처음 맞춘 값 = 제보 사진의 자리
		local x, y, w = holderOf(rig)
		expect(near(w, 440) and near(y, 306) and near(x, 0), ("세로 화면에서는 제보 사진의 자리와 같다(폭 %d · 위 %d · 왼쪽 %d)"):format(w, y, x))
		-- ② 가로로 돌아간다 — 키보드가 아직 떠 있다고 나온다
		rig.resize(LAND_W, LAND_H)
		rig.run(0.1)
		full(rig, "키보드가 떠 있다고 나오는 채로 가로로 돌아감")
		expect(near(Stage.scale * 100, 194), "게임 세계의 배율 1.94(그 전: 1.15 그대로)")
		rig.raw(rig.clientServices.UserInputService, "OnScreenKeyboardVisible", false)
		-- ③ 신호 없이 세로 → 가로
		rig.resize(440, 860)
		rig.run(1)
		rig.resize(LAND_W, LAND_H, true)
		rig.run(0.7)
		full(rig, "크기 바뀜 신호를 놓친 채로 가로로 돌아감")
	end,
})
local rig, Stage = g.rig, g.Stage
rig.run(1)
full(rig, "캐릭터로 들어간 뒤")
-- ④ 가로인 채로 키보드에 높이만 준다: 그대로 둔다
local resized = 0
local off = Stage.onResize(function(scaled)
	if scaled then
		resized += 1
	end
end)
rig.raw(rig.clientServices.UserInputService, "OnScreenKeyboardVisible", true)
rig.resize(LAND_W, 230)
rig.run(3)
eq(resized, 0, "가로 화면에서 키보드가 떠 있는 동안에는 다시 맞추지 않는다(창이 닫히지 않는다)")
rig.raw(rig.clientServices.UserInputService, "OnScreenKeyboardVisible", false)
rig.resize(LAND_W, LAND_H)
rig.run(2)
eq(resized, 0, "키보드가 내려가 크기가 돌아오면 바뀐 것이 없다")
full(rig, "키보드가 내려간 뒤")
off()
for _, key in rig.order do
	expect(false, "화면 오류: " .. key)
end
