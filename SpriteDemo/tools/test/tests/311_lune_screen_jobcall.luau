-- 「달이 부른다」(전직 안내)를 진짜 게임 전체에서(2026-12-23 S849 — tools/test/screen_game.luau)
--  디스코드 🐛 「전직 알림」(12-05): 3차 전직을 아직 안 한 캐릭터로 놀다가 캐릭터 고르기에서 Lv.150이 넘은 캐릭터로 바꿔 들어오면 「3차 전직 퀘스트를 받는다」가 떴다.
--  까닭: 바꿔 들어온 캐릭터의 레벨(Self)이 먼저 오고, 퀘스트는 아직 앞 캐릭터의 것이었다 → 고르기 화면에 있는 동안에는 셈하지 않고, 들어온 뒤 그 캐릭터의 퀘스트로 한 번 셈한다.
--  ① 3차를 받을 수 있는 캐릭터로 들어오면 그 안내가 뜬다 ② 다 끝낸 캐릭터로 바꿔 들어오면 뜨지 않는다 ③ 다시 그 캐릭터로 오면 다시 뜬다
local g = SCREEN_GAME({ seed = 311, who = "reaper", levels = { reaper = 61, riven = 155, axion = 45, salamander = 45, mooni = 45 }, before = function(rig)
	-- 영구 경험치 패스를 가진 계정(로블록스에 묻고 난 뒤 내 상태가 한 번 더 온다 — 늦게 오는 Self)
	rig.serverServices.MarketplaceService.UserOwnsGamePassAsync = function()
		return true
	end
end })
local rig, state = g.rig, g.state
local Guide = g.creq("Client/lune/guide")
local seen = {}
local was = Guide.banner
Guide.banner = function(head, line, sec)
	if head == "달이 부른다" then
		table.insert(seen, line)
	end
	return was(head, line, sec)
end
local function swap(class: string): boolean
	rig.ctask.spawn(state.toSelect)
	rig.run(3)
	local ok = g.atTitle() and g.enterAs(class)
	rig.run(4)
	return ok
end
rig.run(4)
local Quests = g.sreq("ReplicatedStorage/shared/lune/sim/quests")
do -- 레벨은 됐는데 3차 전직을 아직 하지 않은 캐릭터로 만든다
	local h = g.session().hero
	expect(h.level == 61, "Lv.61 리퍼로 들어왔다")
	h.job = 2
	h.quests[Quests.jobQuest(3).id] = nil
	h.quests[Quests.jobQuest(2).id] = { done = true, c = {} }
end
expect(swap("reaper"), "나갔다 다시 들어왔다") -- (화면도 그 퀘스트를 안다)
table.clear(seen)
expect(swap("riven") and g.session().hero.level == 155, "Lv.155 리븐으로 바꿔 들어왔다")
expect(#seen == 0, "다 전직한 캐릭터에는 뜨지 않는다 " .. table.concat(seen, " / "))
table.clear(seen)
expect(swap("reaper") and g.session().hero.level == 61, "다시 리퍼로")
expect(#seen == 1 and string.find(seen[1], "3차 전직", 1, true) ~= nil, "3차를 받을 수 있는 캐릭터에는 한 번 뜬다 " .. #seen .. " " .. table.concat(seen, " / "))
expect(#rig.order == 0, "화면 · 서버 오류 없음 " .. #rig.order)
g.close()
