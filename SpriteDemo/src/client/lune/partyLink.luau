-- 파티의 화면 이음매: 내 파티(Net "PartyInfo") · 파티 초대("PartyAsk") · 이 서버의 사람들("PartyWho") · 파티 찾기의 내 방("FinderView") — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(그 사이에 있던 길드 · 친구의 이음매(socialLink)는 바로 앞에서 부른다 — 신호의 이름이 달라 차례와 상관없다).
local PartyHud = require(script.Parent.partyHud)
local Windows = require(script.Parent.ui.windows)
local Chat = require(script.Parent.chat)
local Guide = require(script.Parent.guide)

local Ops = {}
local state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	state = d.state
	for _, name in { "state" } do
		assert(d[name] ~= nil, "partyLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 파티
	Net.OnClient("PartyInfo", function(info)
		state.party = info
		table.clear(state.partySet)
		for _, m in info.members do
			state.partySet[m.id] = true
		end
		PartyHud.set(info, state.myId, state.sceneKey)
		Windows.refresh(state.me)
	end)
	Net.OnClient("PartyAsk", function(ask)
		if ask and ask.from then
			Chat.note(("파티 초대 — %s 님"):format(tostring(ask.name))) -- (상자를 놓쳐도 채팅에 남는다 — 2026-12-27 S868)
		end
		PartyHud.ask(ask)
	end)
	-- 이 서버의 사람들(2026-11-21 — 파티 창이 열려 있는 동안 5초마다 묻는다: 아래 LuneFrame)
	Net.OnClient("PartyWho", function(list)
		if typeof(list) == "table" then
			state.serverWho = list
			if Windows.isOpen("party") then
				Windows.refresh(state.me)
			end
		end
	end)
	-- 파티 찾기(2026-11-05): 내 방이 바뀌었다(신청 · 수락 · 거절 · 닫힘 · 입장 — 서버가 먼저 보낸다)
	Net.OnClient("FinderView", function(v)
		if typeof(v) == "table" then
			v.why = nil
			-- 내 모집에 새 신청이 왔다: 창을 닫고 있어도 알린다(2026-12-27 S868 — 전에는 창을 열어 봐야만 알 수 있어 신청한 사람이 기다리다 갔다)
			local was, now = state.finder and state.finder.mine, v.mine
			if now and now.lead and now.apps then
				local seen = {}
				for _, a in (was and was.lead and was.apps) or {} do
					seen[a.id] = true
				end
				for _, a in now.apps do
					if not seen[a.id] and not Windows.isOpen("finder") then
						local text = ("파티 찾기 — %s 님이 참가를 신청했다"):format(tostring(a.name))
						Guide.toast(text)
						Chat.note(text)
					end
				end
			end
			state.finder = v
			Windows.refresh(state.me)
		end
	end)
end

return Ops
