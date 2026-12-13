-- Studio에서만 읽는 두 속성의 글(2026-12-13 S744) — 서버(world.luau World.guest)와 화면(client/lune/debugBot.luau)이 같은 셈으로 읽는다(한 곳에만 둔다).
--  LuneGuest = 확인용 임시 캐릭터: "new" · "select" · "직업" · "직업:레벨" · "직업:레벨:cast"(그 전부터 있던 것 — world.luau의 설명)
--  LuneBot = 디버그 AI(사용자 2026-12-13 "에이전트로 게임 플레이 해보는걸 만들어봐 그걸 내가 스튜디오에서도 볼수있게"):
--   "할 일" · "할 일:직업" · "할 일:직업:레벨" — 할 일 = quest(퀘스트를 차례로) · hunt(이 맵에서 사냥) · tour(갈 수 있는 맵을 모두 걸어서 돈다).
--   LuneGuest가 없으면 그 직업 · 레벨의 임시 캐릭터로 들어온다(저장하지 않는다 — 내 캐릭터의 저장은 읽지도 쓰지도 않는다).
--   직업을 안 적으면 리븐(제가 정한 것) · 레벨을 안 적으면 임시 캐릭터의 처음 레벨(Lv.22쯤).
local BotSpec = {}

BotSpec.MODES = { quest = "퀘스트", hunt = "사냥", tour = "맵 돌기", content = "콘텐츠" } -- content = 던전 · 토벌 · 주간 보스(2026-12-13 S745)
BotSpec.ORDER = { "quest", "hunt", "tour", "content" }
BotSpec.CLASS = "riven"

-- LuneGuest의 글 → (직업 또는 "new" · "select", 레벨, 모드). 못 읽으면 nil
function BotSpec.guest(value: any, classes): (string?, number?, string?)
	if typeof(value) ~= "string" then
		return nil, nil, nil
	end
	if value == "new" or value == "select" then
		return value, nil, nil
	end
	local class, level, mode = string.match(value, "^(%a+):?(%d*):?(%a*)$")
	if not class or classes[class] == nil then
		return nil, nil, nil
	end
	return class, tonumber(level), mode
end

-- LuneBot의 글 → (할 일, 직업, 레벨). 못 읽으면 nil
function BotSpec.bot(value: any, classes): (string?, string?, number?)
	if typeof(value) ~= "string" then
		return nil, nil, nil
	end
	local mode, class, level = string.match(value, "^(%a+):?(%a*):?(%d*)$")
	if not mode or BotSpec.MODES[mode] == nil then
		return nil, nil, nil
	end
	if class == "" then
		class = BotSpec.CLASS
	end
	if classes[class] == nil then
		return nil, nil, nil
	end
	return mode, class, tonumber(level)
end

-- 두 속성으로 정해지는 임시 캐릭터: LuneGuest가 먼저, 없으면(읽을 수 없으면) LuneBot의 직업 · 레벨. 임시 캐릭터가 아니면 nil
function BotSpec.pick(guestValue: any, botValue: any, classes): (string?, number?, string?)
	local g, level, mode = BotSpec.guest(guestValue, classes)
	if g then
		return g, level, mode
	end
	local m, class, lv = BotSpec.bot(botValue, classes)
	if m then
		return class, lv, nil
	end
	return nil, nil, nil
end

return BotSpec
