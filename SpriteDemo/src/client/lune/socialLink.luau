-- 길드 · 길드 보스 · 친구 · 귓속말의 화면 이음매: 창이 부르는 일(state.guildFetch · guildDo · warFetch · warDo · friendFetch · friendDo · Chat.openWhisper)과
--  서버의 알림(Net "GuildAsk" · "FriendAsk" · "FriendPing" · "GuildPing") — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Chat = require(script.Parent.chat)
local Guide = require(script.Parent.guide)
local Hud = require(script.Parent.hud)
local Windows = require(script.Parent.ui.windows)

local Ops = {}
local state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	state = d.state
	for _, name in { "state" } do
		assert(d[name] ~= nil, "socialLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 길드(2026-11-24): 화면을 다시 읽는다 · 일을 부탁한다 · 초대를 묻는 상자 · 내 길드가 바뀌었다는 소식
	state.guildFetch = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Guild", "view", nil, nil)
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				res.view.why = if state.guild then state.guild.why else nil -- (물어본 대답은 까닭이 없다 — 앞의 까닭을 남긴다)
				state.guild = res.view
				require(script.Parent.guildHouse).set(state.guild)
				Windows.refresh(state.me)
				if state.socialMark then
					state.socialMark()
				end
			end
		end)
	end
	-- 기다리는 동안(2026-11-24 밤 — 사용자: "누르고 한번더 뜨고 아무 피드백이 없으니까 한번더만 계속누르고 문제만 생기잖아 로딩창을 넣던가 해야될거아니야 아예 말자체가 안되는 ux 잖아"):
	--  서버의 일(길드 문서를 읽고 쓴다 — 몇 초 걸릴 수 있다)을 기다리는 동안 state.guildBusy = 길드 창을 덮는 글(「길드 하우스를 여는 중…」) — 그동안의 누름은 받지 않는다.
	--  대답이 오면 걷고, 안 됐으면 까닭을 화면 아래의 알림으로도 띄운다(전에는 창 맨 아래의 붉은 줄뿐이라 놓치기 쉬웠다). BUSY_MAX초가 지나도 대답이 없으면 걷고 알린다
	local GWW = require(lune.data["guildwar.generated"]).words
	local BUSY_MAX = 12
	local function guildBusy(text: string)
		local mine = { text = text, at = os.clock() }
		state.guildBusy = mine
		Windows.refresh(state.me)
		task.delay(BUSY_MAX, function()
			if state.guildBusy == mine then
				state.guildBusy = nil
				Guide.toast(GWW.slow, "bad")
				Windows.refresh(state.me)
			end
		end)
		return mine
	end
	local GUILD_BUSY = { house = GWW.busyHouse, enter = GWW.busyGoHouse, create = GWW.busyCreate }
	state.guildDo = function(action: string, a: any, b: any)
		if state.guildBusy then
			return false -- 앞의 일을 기다리는 중
		end
		if state.dead then
			Guide.toast("쓰러져 있다", "bad") -- 서버는 쓰러진 사람의 길드 일에 대답하지 않는다(guild.luau onRemote의 alive) — 그 전에는 「처리하지 못했다」만 떠 까닭을 알 수 없었다(S722)
			return false
		end
		local mine = guildBusy(GUILD_BUSY[action] or GWW.busyOther)
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Guild", action, a, b)
			if state.guildBusy == mine then
				state.guildBusy = nil
			end
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				res.view.why = if res.ok then nil else res.why
				state.guild = res.view
				require(script.Parent.guildHouse).set(state.guild)
				if res.why then
					Guide.toast(res.why, if res.ok then nil else "bad")
				end
			else
				Guide.toast(GWW.fail, "bad")
			end
			Windows.refresh(state.me)
			if state.socialMark then
				state.socialMark()
			end
		end)
	end
	-- 하우스 꾸미기(2026-12-22 S842 — ui/decorWindow.luau): 의자를 놓는다 · 옮긴다("chair") · 치운다("chairOff"). 길드 창을 덮는 「기다리는 중」 글은 쓰지 않는다(창이 다르다 — 그 창이 단추를 잠근다).
	--  대답의 길드 화면으로 놓인 의자를 바로 맞추고(guildHouse.set) done(됐는가, 알림의 글)을 부른다
	state.decorDo = function(action: string, a: any, done: any)
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Guild", action, a, nil)
			local good = ok and typeof(res) == "table" and res.ok == true
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				res.view.why = if state.guild then state.guild.why else nil
				state.guild = res.view
				require(script.Parent.guildHouse).set(state.guild)
			end
			if typeof(done) == "function" then
				done(good, if ok and typeof(res) == "table" and typeof(res.why) == "string" then res.why else GWW.fail)
			end
			Windows.refresh(state.me)
		end)
	end
	-- 길드 보스 · 랭킹 · 스킬 · 직급(2026-11-24 저녁 — 패킷 GuildWar · ui/guildWarTabs.luau): 판을 읽는다 · 일을 부탁한다(랭킹의 판도 같은 길 — "rank")
	state.warFetch = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "GuildWar", "view", nil, nil)
			if ok and typeof(res) == "table" then
				state.war = if typeof(res.war) == "table" then res.war else nil
				Windows.refresh(state.me)
			end
		end)
	end
	state.warDo = function(action: string, a: any, b: any)
		local mine = nil
		if action ~= "rank" then -- (랭킹의 판을 읽는 것은 덮지 않는다 — 판 자리에 「…」가 뜬다)
			if state.guildBusy then
				return -- 앞의 일을 기다리는 중
			end
			if state.dead then
				Guide.toast("쓰러져 있다", "bad") -- (길드 일과 같다 — 서버 guildWar.luau onRemote의 alive · S722)
				return
			end
			mine = guildBusy(if action == "enter" then GWW.busyEnter else GWW.busyOther)
		end
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "GuildWar", action, a, b)
			if mine and state.guildBusy == mine then
				state.guildBusy = nil
			end
			if mine and not (ok and typeof(res) == "table") then
				Guide.toast(GWW.fail, "bad")
				Windows.refresh(state.me)
			end
			if ok and typeof(res) == "table" then
				state.war = if typeof(res.war) == "table" then res.war else nil
				if typeof(res.board) == "table" then
					state.warBoard = res.board
				end
				if action ~= "rank" then
					state.warWhy = if res.ok then nil else res.why
					if res.why then
						Guide.toast(res.why, if res.ok then nil else "bad") -- (안 된 까닭도 알림으로 — 2026-11-24 밤)
					end
					if res.ok and action == "enter" then
						Windows.close("guild") -- 수호목의 빈터로 들어갔다
					end
				end
				Windows.refresh(state.me)
			end
		end)
		return true -- 서버에 보냈다
	end
	Net.OnClient("GuildAsk", function(ask)
		if ask and ask.name then
			Chat.note(require(script.Parent.ui.guildWindow).askText(ask.name, ask.guild)) -- (상자를 놓쳐도 채팅에 남는다 — 친구 신청처럼: 2026-12-27 S868)
		end
		require(script.Parent.guildAsk).show(Guide.askLayer(), ask, function(answer: string)
			return state.guildDo(answer)
		end)
	end)
	-- 친구 · 귓속말(2026-11-27 — ui/friendWindow.luau · 서버 modules/friend.luau): 화면을 다시 읽는다 · 일을 부탁한다 · 받은 친구 신청 · 내 목록이 바뀌었다는 소식 · 귓속말 채널
	state.friendFetch = function()
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Friend", "view", nil)
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				res.view.why = if state.friend then state.friend.why else nil
				state.friend = res.view
				if state.socialMark then
					state.socialMark()
				end
				Windows.refresh(state.me)
			end
		end)
	end
	state.friendDo = function(action: string, a: any, done: any)
		task.spawn(function()
			local ok, res = pcall(Net.Invoke, "Friend", action, a)
			if ok and typeof(res) == "table" and typeof(res.view) == "table" then
				-- 친구 신청 상자(2026-11-28): 안 된 까닭은 상자 안에 보인다 — 창 아래의 빨간 줄 · 알림은 띄우지 않는다
				local inBox = action == "send" and typeof(done) == "function"
				res.view.why = if res.ok or inBox then nil else res.why
				state.friend = res.view
				if state.socialMark then
					state.socialMark()
				end
				if res.why and (res.ok or not inBox) then
					Guide.toast(res.why, if res.ok then nil else "bad")
				end
				Windows.refresh(state.me)
			end
			if typeof(done) == "function" then
				local good = ok and typeof(res) == "table" and res.ok == true
				pcall(done, good, if ok and typeof(res) == "table" and typeof(res.why) == "string" then res.why else nil)
			end
		end)
	end
	-- 받은 친구 신청(2026-11-28 — 어느 서버에서 보냈든 · 접속하지 않은 동안 온 것은 들어온 뒤에): 화면 위의 「수락 · 거절」 상자(friendAsk.luau) + 채팅 알림
	Net.OnClient("FriendAsk", function(a)
		if typeof(a) ~= "table" or typeof(a.name) ~= "string" then
			return
		end
		local FW = require(script.Parent.ui.friendWindow)
		local FWORDS = require(lune.data["ui.generated"]).friend.words
		Chat.note(FW.fill(FWORDS.askNote, a.name))
		require(script.Parent.friendAsk).show(Guide.askLayer(), a, function(answer: string, key: string)
			state.friendDo(answer, key)
		end)
		state.friendFetch() -- (창이 열려 있으면 받은 신청이 바로 뜬다 · 닫혀 있어도 다음에 열 때를 위해)
	end)
	Net.OnClient("FriendPing", function()
		state.friendFetch() -- (받은 신청 · 보낸 신청 · 목록이 바뀌었다 — 창을 아직 열지 않았어도 읽어 둔다: 메뉴의 점 · 다음에 열 때)
	end)
	Chat.openWhisper = function(name: string)
		local ok, res = pcall(Net.Invoke, "Friend", "whisper", name)
		if ok and typeof(res) == "table" and res.ok and typeof(res.channel) == "string" then
			return res.channel, (if typeof(res.to) == "string" then res.to else name), nil
		end
		return nil, nil, if ok and typeof(res) == "table" and typeof(res.why) == "string" then res.why else nil
	end
	Net.OnClient("GuildPing", function()
		if state.guild then
			state.guildFetch() -- (길드 창을 한 번이라도 열었으면 — 열려 있는 창이 다시 그려진다)
			if Windows.isOpen("guild") then
				state.warFetch() -- 보스 · 스킬 · 직급의 판도(2026-11-24 저녁)
			end
		end
	end)
end

return Ops
