-- 1대1 교환의 화면 이음매(2026-12-24 S853 — 서버 modules/tradeOps.luau): 신청을 묻는 상자(Net "TradeAsk") · 두 사람의 창(Net "TradeView" → ui/tradeWindow.luau) · 부탁(Net "Trade").
--  상자 = 파티 · 길드 초대 · 친구 신청의 상자와 같은 꼴 · 위쪽 가운데의 세 자리 가운데 비어 있는 첫 자리(셋이 다 차 있으면 맨 위에 겹쳐 뜬다). 30초(D.askLife)가 지나면 사라진다.
--  boot.luau의 listen()이 Link.bind(Net, { state })를 한 번 부른다.
local lune = game:GetService("ReplicatedStorage").shared.lune
local Trade = require(lune.sim.trade)
local Town = require(lune.sim.town)
local Format = require(lune.ui.format)
local A = require(lune.ui.layout).PARTY.ask -- partyHud.luau의 PartyHud.ASK와 같은 표
local FriendAsk = require(script.Parent.friendAsk)
local Guide = require(script.Parent.guide)
local GuildAsk = require(script.Parent.guildAsk)
local Hud = require(script.Parent.hud)
local Music = require(script.Parent.music)
local PartyHud = require(script.Parent.partyHud)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)
local Windows = require(script.Parent.ui.windows)

local D, W = Trade.DATA, Trade.WORDS
local Link = {}
Link.prompt = nil :: Frame?
local Net: any
local state: any

-- 상자의 글: 「Lv.120 이름 님이 교환을 신청했다」(틀은 그 사람의 언어로 · 이름은 그대로 — guildWindow.luau askText와 같은 까닭)
function Link.askText(ask): string
	local t = require(lune.lang).t(W.ask)
	local who = (if typeof(ask.level) == "number" then Format.fill(W.lv, { lv = ask.level }) .. " " else "") .. tostring(ask.name)
	for _, slot in { "{name}", "{1}" } do -- (옮긴 글의 자리는 「{1}」로 온다)
		t = string.gsub(t, slot, function()
			return who
		end)
	end
	return t
end
-- 비어 있는 자리의 y
function Link.askY(): number
	if not PartyHud.prompt then
		return A.y
	elseif not GuildAsk.prompt then
		return A.y + A.h + 6
	elseif not FriendAsk.prompt then
		return FriendAsk.Y
	end
	return A.y
end

function Link.ask(ask: any)
	if Link.prompt then
		Link.prompt:Destroy()
		Link.prompt = nil
	end
	if not ask or not ask.from then
		return
	end
	local holder = Stage.place(Hud.root, "TradeAsk", A.at, A.x, Link.askY(), A.w, A.h)
	holder.ZIndex = 31
	local panel = Ui.panel(holder, 0, 0, A.w, A.h)
	Ui.text(panel, Link.askText(ask), A.pad, 12, A.w - A.pad * 2, { lines = 2, raw = true })
	local bw = math.floor((A.w - A.pad * 2 - 8) / 2)
	local function answer(what: string)
		Link.ask(nil)
		Link.call("answer", what, nil, nil, function(res)
			if res and not res.ok then
				Guide.toast(res.why, "bad")
			end
		end)
	end
	Ui.button(panel, W.yes, A.pad, 52, bw, function()
		answer("accept")
	end, { main = true }).frame.Name = "Accept"
	Ui.button(panel, W.no, A.pad + bw + 8, 52, bw, function()
		answer("decline")
	end).frame.Name = "Decline"
	Link.prompt = holder
	task.delay(D.askLife, function()
		if Link.prompt == holder then
			Link.ask(nil)
		end
	end)
end

-- 서버에 부탁한다(기다리지 않는다). after(답 — 없으면 nil)
function Link.call(action: string, a: any, b: any, c: any, after: ((any) -> ())?)
	task.spawn(function()
		local ok, res = pcall(Net.Invoke, "Trade", action, a, b, c)
		if after then
			after(if ok and typeof(res) == "table" then res else nil)
		end
	end)
end

-- 교환을 신청할 수 있는가(「캐릭터 정보」 창의 단추): 열려 있거나 관리자 · 마을
function Link.open(): boolean
	local me = state and state.me
	return me ~= nil and (D.on == true or me.admin ~= nil) and Town.is(state.sceneKey)
end
function Link.send(id: number)
	Link.call("ask", id, nil, nil, function(res)
		if res and res.ok then
			Guide.toast(res.msg)
		else
			Guide.toast(if res then res.why else Trade.WHY.off, "bad")
		end
	end)
end

function Link.view(v: any)
	if typeof(v) ~= "table" then
		return
	elseif v.closed then
		state.trade = nil -- (먼저 비운다 — 창이 닫히며 「취소」를 보내지 않게)
		if Windows.isOpen("trade") then
			Windows.close("trade")
		end
		if typeof(v.why) == "string" then
			Guide.toast(v.why, if v.done then nil else "bad")
		end
		if v.done then
			Music.sfx("success")
		end
	elseif v.note then
		state.tradeWhy = v.note
		Windows.refresh(state.me)
	elseif v.me and v.you and v.with then
		v.at = os.clock()
		local fresh = state.trade == nil
		state.trade = v
		if fresh then
			Windows.open("trade", nil, true)
			if not Windows.isOpen("trade") then
				state.trade = nil
				Link.call("close") -- (창을 띄울 수 없다 — 상대가 기다리지 않게)
			end
		else
			Windows.refresh(state.me)
		end
	end
end

function Link.bind(net, d)
	Net, state = net, d.state
	assert(state ~= nil, "tradeLink: boot.luau did not pass state")
	Net.OnClient("TradeAsk", Link.ask)
	Net.OnClient("TradeView", Link.view)
end

return Link
