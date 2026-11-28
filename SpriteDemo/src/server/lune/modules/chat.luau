-- 채팅이 누구에게 가는지 — Roblox의 채팅(TextChatService)에 얹는다. 글 거르기는 Roblox가 한다. 화면은 우리 게임의 채팅 창이다(2026-11-06 — client/lune/chat.luau · 2026-10-13 ~ 11-06에는 Roblox의 기본 창).
--  둘레(기본 채널 RBXGeneral): 같은 맵에 있는 사람에게만 간다.
--  파티(채널 「파티」): 모두가 들어 있되, 같은 파티인 사람에게만 간다(파티가 없으면 나만 본다).
--  길드(채널 「길드」 — 2026-11-24): 모두가 들어 있되, 이 서버의 같은 길드 사람에게만 간다(길드가 없으면 나만 본다). 길드는 server/lune/modules/guild.luau에 묻는다.
--  누가 어느 맵 · 어느 파티인지는 world.luau에 묻는다.
local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GUILD = require(ReplicatedStorage.shared.lune.data["ui.generated"]).chatUi.guild.channel -- 길드 채널의 이름(2026-11-24 — 파티와 같은 꼴: 모두가 들어 있되 같은 길드에게만 간다)
local PARTY = require(ReplicatedStorage.shared.lune.data["ui.generated"]).chatUi.party.channel -- 파티 채널의 이름(화면에는 뜨지 않는다 — 화면의 chat.luau가 이 이름으로 파티의 글을 가린다 · 같은 자료)

local Chat = {}

function Chat.start(World)
	task.spawn(function()
		local channels = TextChatService:WaitForChild("TextChannels", 15)
		if not channels then
			warn("[lune] 채팅 채널을 찾지 못했다 — 채팅은 Roblox 기본 그대로 돈다")
			return
		end
		local general = channels:WaitForChild("RBXGeneral", 15)
		if general then
			general.ShouldDeliverCallback = function(message, target)
				local from = message.TextSource
				if not from then
					return true
				end
				if from.UserId == target.UserId then
					return true -- 제 말은 늘 제게 보인다
				end
				-- 같은 맵의 사람끼리만. 맵이 없는 사람(캐릭터 고르기 화면)은 주고받지 않는다(2026-10-18 검토: 전에는 모든 맵의 말을 주고받았다)
				local a, b = World.sceneOf(from.UserId), World.sceneOf(target.UserId)
				return a ~= nil and a == b
			end
		end
		local party = Instance.new("TextChannel")
		party.Name = PARTY
		party.Parent = channels
		party.ShouldDeliverCallback = function(message, target)
			local from = message.TextSource
			return from ~= nil and World.sameParty(from.UserId, target.UserId)
		end
		local guild = Instance.new("TextChannel")
		guild.Name = GUILD
		guild.Parent = channels
		guild.ShouldDeliverCallback = function(message, target)
			local from = message.TextSource
			if not from then
				return false
			end
			if from.UserId == target.UserId then
				return true -- 제 말은 늘 제게 보인다(길드가 없어도 — 화면이 「나에게만 보인다」고 알린다)
			end
			local ok, same = pcall(function()
				return require(script.Parent.guild).sameGuild(from.UserId, target.UserId)
			end)
			return ok and same == true
		end
		local function add(player)
			pcall(function()
				party:AddUserAsync(player.UserId)
			end)
			pcall(function()
				guild:AddUserAsync(player.UserId)
			end)
		end
		Players.PlayerAdded:Connect(add)
		for _, player in Players:GetPlayers() do
			task.spawn(add, player)
		end
	end)
end

return Chat
