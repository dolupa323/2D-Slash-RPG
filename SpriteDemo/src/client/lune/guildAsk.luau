-- 길드 초대를 묻는 상자(2026-11-24 — 서버 server/lune/modules/guild.luau의 GuildAsk { name, guild } · name이 false면 지운다).
--  파티 초대의 상자(partyHud.luau PartyHud.ask)와 같은 꼴 · 같은 자리 바로 아래(둘이 함께 떠도 겹치지 않는다). 글 = 공방 js/lune/design/ui.js GUILD.words.
--  상자 = 초대의 글 두 줄까지(「○○ 님이 길드 「△△」에 초대했다」 — 틀은 그 사람의 언어로 · 이름은 그대로) + 단추 둘.
--  「수락」 · 「거절」을 누르면 answer("accept" | "decline")를 부른다(boot가 서버에 보낸다). 초대가 살아 있는 시간(rule.askLife)이 지나면 저절로 사라진다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UI = require(ReplicatedStorage.shared.lune.data["ui.generated"])
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)
local GuildWindow = require(script.Parent.ui.guildWindow)

local WORDS, RULE = UI.guild.words, UI.guild.rule
local A = require(ReplicatedStorage.shared.lune.ui.layout).PARTY.ask -- partyHud.luau의 PartyHud.ASK와 같은 표(ui.generated의 layout.party.ask)

local GuildAsk = {}
GuildAsk.prompt = nil

function GuildAsk.show(root: Instance, ask, answer: (string) -> any)
	if GuildAsk.prompt then
		GuildAsk.prompt:Destroy()
		GuildAsk.prompt = nil
	end
	if not ask or not ask.name then
		return
	end
	local holder = Stage.place(root, "GuildAsk", A.at, A.x, A.y + A.h + 6, A.w, A.h)
	holder.ZIndex = 30
	local panel = Ui.panel(holder, 0, 0, A.w, A.h)
	Ui.text(panel, GuildWindow.askText(ask.name, ask.guild), A.pad, 12, A.w - A.pad * 2, { lines = 2, raw = true })
	local bw = math.floor((A.w - A.pad * 2 - 8) / 2)
	-- (2026-12-12 S735: 서버에 보낸 때에만 상자를 걷는다 — 쓰러져 있거나 다른 길드 일을 기다리는 중이면 남겨 둔다. 전에는 상자만 사라지고 초대에 답한 것이 없었다)
	local function say(what: string)
		if answer(what) ~= false and GuildAsk.prompt == holder then
			GuildAsk.show(root, nil, answer)
		end
	end
	Ui.button(panel, WORDS.yes, A.pad, 52, bw, function()
		say("accept")
	end, { main = true }).frame.Name = "Accept"
	Ui.button(panel, WORDS.no, A.pad + bw + 8, 52, bw, function()
		say("decline")
	end).frame.Name = "Decline"
	GuildAsk.prompt = holder
	task.delay(RULE.askLife, function()
		if GuildAsk.prompt == holder then
			GuildAsk.show(root, nil, answer)
		end
	end)
end

return GuildAsk
