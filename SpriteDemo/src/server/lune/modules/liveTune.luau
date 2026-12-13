-- 실시간 숫자의 서버 쪽(2026-12-13 S744 — 셈과 규칙은 shared/lune/sim/tune.luau의 맨 위 설명).
--  ConfigService(Creator Hub → 이 경험 → Configs)의 열쇠 「lune_tune」을 서버가 열릴 때 읽어 표를 덮고, 새 값이 게시되면(UpdateAvailable) 다시 읽어 덮는다.
--  덮은 목록은 Workspace의 속성 LuneTune으로 화면들에 건넨다(새로 들어온 사람도 속성으로 바로 받는다 — 패킷을 따로 두지 않는다).
--  server/lune/boot.luau가 다른 모듈(world …)보다 먼저 부른다: 처음 읽기를 3초까지 기다린 뒤 연다(늦으면 열고 나서 받은 때 덮는다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Tune = require(ReplicatedStorage.shared.lune.sim.tune)

local LiveTune = {}
LiveTune.WAIT = 3 -- 처음 읽기를 기다리는 초
LiveTune.last = nil -- 마지막으로 받은 목록(관리자 · 시험이 본다)

local function decodeJson(text: string)
	local ok, v = pcall(function()
		return game:GetService("HttpService"):JSONDecode(text)
	end)
	return if ok and typeof(v) == "table" then v else nil
end

-- 받은 값(JSON 표 · JSON 글 · 없음) → 표를 덮고 화면들에 건넨다
function LiveTune.use(raw: any, ws: any?)
	local map = if typeof(raw) == "table" then raw elseif typeof(raw) == "string" then decodeJson(raw) else nil
	if raw ~= nil and map == nil then
		warn("[실시간 숫자] 「" .. Tune.KEY .. "」의 값이 JSON 표가 아니다 — 덮지 않음(지금 덮어 둔 것은 그대로)")
		return
	end
	LiveTune.last = map or {}
	local done, bad, back = Tune.apply(map or {})
	pcall(function()
		(ws or workspace):SetAttribute(Tune.ATTR, Tune.encode(Tune.current()))
	end)
	if #done > 0 or #bad > 0 or #back > 0 then
		local parts = {}
		for _, path in done do
			table.insert(parts, ("%s = %s(처음 %s)"):format(path, tostring(Tune.current()[path]), tostring(Tune.original(path))))
		end
		print(("[실시간 숫자] 덮음 %d개 · 되돌림 %d개 · 거절 %d개%s"):format(#done, #back, #bad, if #parts > 0 then " — " .. table.concat(parts, " · ") else ""))
		for _, b in bad do
			warn(("[실시간 숫자] 거절: %s — %s"):format(b[1], b[2]))
		end
		if #back > 0 then
			print("[실시간 숫자] 처음 값으로 되돌림: " .. table.concat(back, " · "))
		end
	end
end

-- 서버가 열릴 때 한 번. opts.service = 시험이 넣는 가짜 ConfigService
function LiveTune.boot(opts: any?)
	opts = opts or {}
	local svc = opts.service
	if svc == nil then
		local ok, s = pcall(function()
			return game:GetService("ConfigService")
		end)
		if not ok or s == nil then
			return -- (이 Roblox에 ConfigService가 없다 · 자동 시험의 가짜 서버)
		end
		svc = s
	end
	local ready = false
	task.spawn(function()
		local ok, snap = pcall(function()
			return svc:GetConfigAsync()
		end)
		if not ok or snap == nil then
			ready = true
			warn("[실시간 숫자] Configs를 읽지 못함(게시된 판의 값 그대로): " .. tostring(snap))
			return
		end
		local function read()
			local okV, v = pcall(function()
				return snap:GetValue(Tune.KEY)
			end)
			LiveTune.use(if okV then v else nil, opts.workspace)
		end
		read()
		ready = true
		pcall(function()
			snap.UpdateAvailable:Connect(function()
				local okR = pcall(function()
					snap:Refresh()
				end)
				if okR then
					read()
				end
			end)
		end)
	end)
	local t = 0
	while not ready and t < LiveTune.WAIT do
		t += task.wait(0.1)
	end
end

return LiveTune
