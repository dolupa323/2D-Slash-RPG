-- 친구 신청을 묻는 상자(2026-11-28 — 서버 server/lune/modules/friend.luau의 FriendAsk { name, class, level, key }).
--  사용자 "친구신청을 띄운다음에 모달에서 닉네임을 입력해서 보내면 상대가 받으면 친구가 되는형식으로해야지 길드원 받는것처럼" — 받은 사람의 화면 위에 「수락 · 거절」.
--  파티 초대 · 길드 초대의 상자(partyHud.luau · guildAsk.luau)와 같은 꼴 · 길드 초대 상자 바로 아래(셋이 함께 떠도 겹치지 않는다). 글 = 공방 js/lune/design/ui.js FRIEND.words.
--  「수락」 · 「거절」을 누르면 answer("accept" | "decline", 보낸 캐릭터의 열쇠)를 부른다(boot가 서버에 보낸다). SHOW초가 지나면 상자만 사라진다(신청은 친구 창 「받은 신청」에 남는다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(ReplicatedStorage.shared.lune.data["ui.generated"])
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)
local FriendWindow = require(script.Parent.ui.friendWindow)

local WORDS = UI.friend.words
local A = require(ReplicatedStorage.shared.lune.ui.layout).PARTY.ask -- partyHud.luau의 PartyHud.ASK와 같은 표
local SHOW = 30 -- 상자가 떠 있는 시간(초) [제가 정한 것]

local FriendAsk = {}
FriendAsk.prompt = nil
FriendAsk.SHOW = SHOW
FriendAsk.Y = A.y + (A.h + 6) * 2 -- 파티 초대 → 길드 초대 → 친구 신청

-- 상자의 글: 「Lv.120 이름 님이 친구 신청을 했다」(틀은 그 사람의 언어로 · 이름은 그대로)
function FriendAsk.text(ask): string
	local who = if typeof(ask.level) == "number" then FriendWindow.line(ask.level, ask.name) else tostring(ask.name)
	return FriendWindow.fill(WORDS.ask, who)
end

-- 앞의 상자가 떠 있으면 줄을 선다(2026-12-27 S868 — 접속하면 밀린 신청이 셋까지 한꺼번에 오는데, 뒤의 것이 앞의 상자를 지워 마지막 하나만 보였다)
local queue = {}
function FriendAsk.clear() -- (캐릭터 고르기로 나갔다)
	table.clear(queue)
	if FriendAsk.prompt then
		FriendAsk.prompt:Destroy()
		FriendAsk.prompt = nil
	end
end
function FriendAsk.show(root: Instance, ask, answer: (string, string) -> ())
	local good = ask ~= nil and typeof(ask.name) == "string" and typeof(ask.key) == "string"
	if good and FriendAsk.prompt then
		if FriendAsk.key ~= ask.key then
			for _, q in queue do
				if q.key == ask.key then
					return
				end
			end
			table.insert(queue, ask)
		end
		return
	end
	if FriendAsk.prompt then
		FriendAsk.prompt:Destroy()
		FriendAsk.prompt = nil
	end
	if not good then
		ask = table.remove(queue, 1)
		if not ask then
			return
		end
	end
	FriendAsk.key = ask.key
	local holder = Stage.place(root, "FriendAsk", A.at, A.x, FriendAsk.Y, A.w, A.h)
	holder.ZIndex = 30
	local panel = Ui.panel(holder, 0, 0, A.w, A.h)
	Ui.text(panel, FriendAsk.text(ask), A.pad, 12, A.w - A.pad * 2, { lines = 2, raw = true })
	local bw = math.floor((A.w - A.pad * 2 - 8) / 2)
	Ui.button(panel, WORDS.yes, A.pad, 52, bw, function()
		FriendAsk.show(root, nil, answer)
		answer("accept", ask.key)
	end, { main = true }).frame.Name = "Accept"
	Ui.button(panel, WORDS.no, A.pad + bw + 8, 52, bw, function()
		FriendAsk.show(root, nil, answer)
		answer("decline", ask.key)
	end).frame.Name = "Decline"
	FriendAsk.prompt = holder
	task.delay(SHOW, function()
		if FriendAsk.prompt == holder then
			FriendAsk.show(root, nil, answer)
		end
	end)
end

return FriendAsk
