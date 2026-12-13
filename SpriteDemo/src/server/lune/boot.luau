-- 「달의 계승자」(횡스크롤 MMORPG) 서버의 시작점. shared/config/features.luau의 GAME이 "lune"일 때 server/main.server.luau가 부른다.
--  server/lune/modules 아래의 모듈을 차례로 켠다. 지금은 world(사람 · 방 · 싸움) 하나다.
-- 실시간 숫자(Configs의 「lune_tune」 — 2026-12-13 S744 · modules/liveTune.luau): 다른 모듈이 표를 읽기 전에 덮는다(처음 한 번 읽어 두는 값까지 새 서버에서 듣게)
require(script.Parent.modules.liveTune).boot()
local World = require(script.Parent.modules.world)
local Chat = require(script.Parent.modules.chat)

local Boot = {}

function Boot.start()
	-- 이 게임의 캐릭터는 화면 위의 도트 그림이다 — Roblox 기본 캐릭터(3D)는 만들지 않는다.
	--  (만들어 두면 화살표 키로 보이지 않는 캐릭터가 같이 걷고, 스마트폰에서는 기본 조이스틱이 뜬다)
	local Players = game:GetService("Players")
	Players.CharacterAutoLoads = false
	-- 로블록스의 Shift Lock(시프트 락)을 끈다(2026-12-02 유저 의견: "Shift가 대쉬기로 기본설정이 되어 있는데, 이는 로블록스의 Shift Lock 기능과 충돌합니다"):
	--  켜져 있으면 Shift를 누를 때 마우스가 화면 가운데에 잠긴다(3D 캐릭터가 없는 이 게임에서는 쓸 데가 없다). 장소의 StarterPlayer.EnableMouseLockOption(default.project.json)도 끄고, 들어온 사람마다 한 번 더
	game:GetService("StarterPlayer").EnableMouseLockOption = false
	local function noLock(player)
		pcall(function()
			player.DevEnableMouseLock = false
		end)
	end
	Players.PlayerAdded:Connect(noLock)
	for _, player in Players:GetPlayers() do
		noLock(player)
		if player.Character then
			player.Character:Destroy()
		end
	end
	World.guard = true -- 걸음에서 한 사람 · 한 방의 오류가 서버 전체를 멈추지 않게(world.luau의 World.guarded — 자동 검사는 켜지 않는다 · 2026-11-19)
	-- 디버그 AI의 서버 쪽 귀(Studio + Workspace의 LuneBot일 때만 — 2026-12-13 S744 · modules/botWatch.luau)
	require(script.Parent.modules.botWatch).start(require(game:GetService("ReplicatedStorage").shared.lune.net.net))
	World.start()
	Chat.start(World)
	print("[lune] 서버 시작")
end

function Boot.stop()
	World.stop() -- 서버가 닫힐 때 모두 저장한다
end

return Boot
