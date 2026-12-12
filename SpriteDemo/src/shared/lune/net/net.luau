-- 「달의 계승자」의 네트워크 계층 — shared/net/net.luau(닌자 게임의 것)를 그대로 가져와 리모트 폴더 이름만 바꿨다. 패킷 정의는 같은 폴더의 packets.luau.
-- 네트워크 계층. 모든 RemoteEvent/RemoteFunction은 shared/net/packets.luau의 정의로만 만들고 쓴다 — 모듈마다
-- 리모트를 제각각 만들고 이름 문자열로 찾던 구조를 대체한다.
--   서버: Net.OnServer(이름, 핸들러) — 인자 개수/타입과 요청 빈도를 검사해서 통과한 요청만 핸들러로 보낸다.
--         Net.FireClient / Net.FireAllClients
--   클라: Net.FireServer / Net.Invoke / Net.OnClient
-- 검증에 실패하거나 빈도를 넘긴 요청은 조용히 버리고(서버 로그에는 플레이어·패킷별로 몇 초에 한 번만 경고) 핸들러는
-- 호출하지 않는다. 이동 위치를 매번 거절하는 것은 엔진 공식 문서가 비권장하지만(오탐/지연), 이 계층은 "중요 행동
-- 요청이 형식에 맞는지, 폭주하지 않는지"만 본다 — 위치/내용의 타당성 검증은 각 서비스가 맡는다.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local packets = require(script.Parent.packets)
local Pace = require(script.Parent.pace) -- 요청 빈도의 셈(서버의 통 · 클라이언트가 기다릴 초 — 2026-12-11 S721)

local IS_SERVER = RunService:IsServer()
local FOLDER_NAME = "LuneRemotes"

local Net = {}

local folder: Folder
if IS_SERVER then
	folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME) or Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = ReplicatedStorage
	for name, def in packets do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new(if def.Kind == "Function" then "RemoteFunction" else "RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
end

local function getRemote(name: string)
	assert(packets[name], ("Net: 정의되지 않은 패킷 '%s' (shared/net/packets.luau에 먼저 추가)"):format(name))
	if IS_SERVER then
		return folder:FindFirstChild(name)
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name)
end

-- ===== 서버 =====

-- 플레이어별 패킷별 토큰 버킷: buckets[userId][name] = { tokens, last }
local buckets: { [number]: { [string]: { tokens: number, last: number } } } = {}
local lastWarn: { [string]: number } = {}

local function warnThrottled(key: string, message: string)
	local now = os.clock()
	if not lastWarn[key] or now - lastWarn[key] > 5 then
		lastWarn[key] = now
		warn(message)
	end
end

local function takeToken(player: Player, name: string, limit): boolean
	local perPlayer = buckets[player.UserId]
	if not perPlayer then
		perPlayer = {}
		buckets[player.UserId] = perPlayer
	end
	local bucket = perPlayer[name]
	if not bucket then
		bucket = {}
		perPlayer[name] = bucket
	end
	return Pace.allow(bucket, limit, os.clock()) -- (셈은 pace.luau — 2026-12-11 S721: 클라이언트의 Pace.wait와 같은 곳에 두어 시험 262가 함께 본다)
end

local function validArgs(def, ...): boolean
	if select("#", ...) > #def.Args then
		return false -- 정의보다 인자가 많으면 형식 위반
	end
	for i, check in def.Args do
		if not check((select(i, ...))) then
			return false
		end
	end
	return true
end

-- ClientToServer 패킷 핸들러 등록. Function 패킷이면 핸들러의 반환값이 클라이언트에 돌아간다.
function Net.OnServer(name: string, handler: (player: Player, ...any) -> ...any)
	assert(IS_SERVER, "Net.OnServer는 서버에서만 쓴다")
	local def = packets[name]
	assert(def and def.Direction == "ClientToServer", ("Net.OnServer: '%s'는 ClientToServer 패킷이 아니다"):format(name))
	local remote = getRemote(name)

	local function guarded(player: Player, ...)
		if not takeToken(player, name, def.RateLimit) then
			warnThrottled(player.UserId .. name .. "rate", ("Net: %s의 '%s' 요청이 빈도 제한을 넘어 버려졌다"):format(player.Name, name))
			return false
		end
		if not validArgs(def, ...) then
			warnThrottled(player.UserId .. name .. "arg", ("Net: %s의 '%s' 요청 인자가 형식에 맞지 않아 버려졌다"):format(player.Name, name))
			return false
		end
		return true
	end

	if def.Kind == "Function" then
		remote.OnServerInvoke = function(player: Player, ...)
			if not guarded(player, ...) then
				return nil
			end
			return handler(player, ...)
		end
	else
		remote.OnServerEvent:Connect(function(player: Player, ...)
			if guarded(player, ...) then
				handler(player, ...)
			end
		end)
	end
end

function Net.FireClient(name: string, player: Player, ...: any)
	assert(IS_SERVER)
	getRemote(name):FireClient(player, ...)
end

function Net.FireAllClients(name: string, ...: any)
	assert(IS_SERVER)
	getRemote(name):FireAllClients(...)
end

if IS_SERVER then
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		buckets[player.UserId] = nil
	end)
end

-- ===== 클라이언트 =====

local paced: { [string]: any } = {} -- [이름] = 클라이언트의 통 { tokens, last }
local function paceOf(name: string)
	local state = paced[name]
	if not state then
		state = {}
		paced[name] = state
	end
	return state
end

-- 서버에 보내기만 한다. Queue가 적힌 패킷(찍기 · 설정 저장 · 퀘스트 …)은 빈도를 넘길 만큼 빨리 부르면 버려지는 대신 차례로 조금 늦게 간다(2026-12-12 S734 — pace.luau)
function Net.FireServer(name: string, ...: any)
	assert(not IS_SERVER)
	local def = packets[name]
	if def and def.Queue and def.RateLimit then
		local delay = Pace.hold(paceOf(name), def.RateLimit, os.clock())
		if not delay then
			return
		elseif delay > 0 then
			local args = table.pack(...)
			task.delay(delay, function()
				getRemote(name):FireServer(table.unpack(args, 1, args.n))
			end)
			return
		end
	end
	getRemote(name):FireServer(...)
end

-- 서버에 묻고 답을 받는다. 패킷의 빈도를 넘길 만큼 빨리 부르면 서버가 버리는 대신 조금 기다렸다 보낸다(2026-12-11 S721 — pace.luau)
function Net.Invoke(name: string, ...: any): any
	assert(not IS_SERVER)
	local def = packets[name]
	if def and def.RateLimit then
		local delay = Pace.wait(paceOf(name), def.RateLimit, os.clock())
		if delay > 0 then
			task.wait(delay)
		end
	end
	return getRemote(name):InvokeServer(...)
end

function Net.OnClient(name: string, handler: (...any) -> ()): RBXScriptConnection
	assert(not IS_SERVER)
	return getRemote(name).OnClientEvent:Connect(handler)
end

return Net
