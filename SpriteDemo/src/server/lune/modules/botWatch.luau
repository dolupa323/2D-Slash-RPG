-- 디버그 AI의 서버 쪽 귀(2026-12-13 S744 — client/lune/debugBot.luau): Studio에서 Workspace의 속성 LuneBot이 있을 때만 켠다(실제 서버에서는 아무 일도 하지 않는다).
--  화면만으로는 모르는 것 둘을 그 사람의 화면에 알린다(BotLog):
--   "error" = 서버의 오류(걸음의 오류는 World.tickFail이 error로 다시 던진다 — 그것도 온다)
--   "warp"  = 서버가 내 자리 보고를 받지 않고 되돌렸다(world.luau onMove · 공중 검사 hoverStep). 간이 포탈 · 보스가 끌거나 되감는 것 · 문은 정한 일이라 세지 않는다
--    (시험 285와 같은 가름 — 거기서도 되돌림이 onMove · hoverStep에서 나왔을 때만 결함으로 친다)
local RunService = game:GetService("RunService")

local BotWatch = {}
BotWatch.on = false

local function firstLine(text: any): string
	return (string.match(tostring(text or ""), "^[^\n]*")) or ""
end

-- 켰으면 true. Net = shared/lune/net/net(서버)
function BotWatch.start(Net): boolean
	local ok, on = pcall(function()
		return RunService:IsStudio() and typeof(workspace:GetAttribute("LuneBot")) == "string"
	end)
	if not ok or not on or BotWatch.on then
		return false
	end
	BotWatch.on = true
	pcall(function()
		game:GetService("ScriptContext").Error:Connect(function(message, trace)
			Net.FireAllClients("BotLog", "error", ("%s  [%s]"):format(tostring(message), firstLine(trace)))
		end)
	end)
	local fire0 = Net.FireClient
	Net.FireClient = function(name: string, player, ...)
		if name == "Warp" then
			local tb = debug.traceback()
			if string.find(tb, "onMove", 1, true) or string.find(tb, "hoverStep", 1, true) then
				local x, y = ...
				fire0("BotLog", player, "warp", ("%s, %s"):format(tostring(math.floor(tonumber(x) or 0)), tostring(math.floor(tonumber(y) or 0))))
			end
		end
		return fire0(name, player, ...)
	end
	print("[디버그 AI] 서버: 오류 · 자리 되돌림을 화면에 알린다")
	return true
end

return BotWatch
