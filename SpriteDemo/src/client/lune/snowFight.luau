-- 마을 눈싸움의 화면(2026-11-28 사용자: "마을에서 눈 주워서 던저서 플레이어끼리 맞추고 데미지 1 입고 눈싸움하는 그런 재미있는 요소도 만들어줘 눈집어서 던지는 눈싸움").
--  셈 = shared/lune/sim/snowball.luau · 서버 = server/lune/modules/snowFight.luau · 수 = 공방 design/winter.js WINTER.event.snowball.
--  겨울 이벤트 동안 마을(집 밖)에서:
--   뭉치기 = 줍기 키(Z — 곁에 떨어진 것이 없을 때 · 누르고 있으면 scoop초마다 하나) · 폰은 상황 단추 「눈 줍기」(곁에 떨어진 것 · 문 · 주민이 없을 때) — 발밑에 눈이 튄다
--   던지기 = 눈덩이를 든 채 공격 스킬(평타 · 사냥기 · 보스기 · 극딜기 · 각성기)을 누르면 그 기술 대신 보는 쪽으로(gap초에 하나 — 사이에 누른 것은 삼킨다). 이동기 · 버프는 그대로
--  든 수는 서버가 SnowHave로 알려 준다(누르는 순간에는 화면이 먼저 하나 줄여 둔다). 남이 던진 것 · 맞은 것은 SnowFly · SnowHit(같은 맵 — 맞은 자리에 흰 눈가루 · 남이 맞으면 흰 숫자)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Snow = require(lune.sim.snowball)
local Format = require(lune.ui.format)
local COMBAT = require(lune.data["combat.generated"])
local W = require(lune.data["winter.generated"]).event.words

local SnowFight = {}
SnowFight.have = 0 -- 든 눈덩이
SnowFight.scoopAt, SnowFight.throwAt = -99, -99
SnowFight.onSantaThrow = nil :: (() -> ())? -- 산타 레이드의 산타가 눈덩이를 던졌다(boot가 santaView.threw에 잇는다 — 2026-12-02)
local ATTACK = { attack = true, mob = true, boss = true, nuke = true, awaken = true } -- 던지기로 바뀌는 기술의 갈래(설치 · 버프 · 이동기 · 회복은 그대로)
SnowFight.ATTACK = ATTACK

-- 지금 이 맵에서 눈싸움을 하는가(겨울 이벤트 동안의 마을 — 관리자의 미리 보기면 그 날짜: sim/winter Winter.clock을 EventTab이 옮긴다)
function SnowFight.can(sceneKey: any): boolean
	return Snow.on(sceneKey)
end

-- 그 기술이 던지기로 바뀌는 공격인가
function SnowFight.isAttack(id: string): boolean
	local c = COMBAT.cast[id] or COMBAT.skills[id]
	return c ~= nil and ATTACK[c.type] == true
end

-- 뭉치기(줍기 키 · 상황 단추) — 했으면 true. state = boot의 상태(sceneKey · body · dir · fx), now = 화면의 시계(초)
function SnowFight.scoop(state, net, now: number): boolean
	if not SnowFight.can(state.sceneKey) or not state.body then
		return false
	end
	local D = Snow.DATA
	if SnowFight.have >= D.max then
		if now - SnowFight.scoopAt >= 1 and state.fx then
			SnowFight.scoopAt = now
			state.fx:float(W.snowFull, state.body.x, state.body.y - 40, Color3.fromRGB(207, 232, 255), 1)
		end
		return true -- (가득 — 키는 삼킨다)
	end
	if now - SnowFight.scoopAt < D.scoop then
		return true
	end
	SnowFight.scoopAt = now
	SnowFight.have += 1 -- (화면이 먼저 — 서버의 SnowHave가 바로잡는다)
	net.FireServer("Snow", "scoop", state.dir or 1)
	if state.fx then
		state.fx:hop(state.body.x, state.body.y) -- 발밑에 눈이 튄다
		state.fx:float(Format.fill(W.snowGot, { n = SnowFight.have, max = D.max }), state.body.x, state.body.y - 40, Color3.fromRGB(207, 232, 255), 0.8)
	end
	return true
end

-- 던지기: 눈덩이를 든 채 공격 스킬을 눌렀다 — 던졌거나 사이라 삼켰으면 true(그 기술은 나가지 않는다) · 들지 않았으면 false(기술이 그대로 나간다)
function SnowFight.throw(state, net, now: number): boolean
	if SnowFight.have <= 0 or not state.body or not SnowFight.can(state.sceneKey) then
		return false
	end
	if now - SnowFight.throwAt < Snow.DATA.gap then
		return true
	end
	SnowFight.throwAt = now
	SnowFight.have -= 1
	local dir = state.dir or 1
	net.FireServer("Snow", "throw", dir)
	if state.fx then
		local hx, hy = Snow.hand(state.body.x, state.body.y, dir)
		state.fx:snowball(hx, hy, dir, Players.LocalPlayer.UserId)
	end
	return true
end

-- 서버의 알림을 받는다(boot가 한 번 부른다) — getState() = boot의 상태 · Effects = 숫자의 색
function SnowFight.init(net, getState, Effects)
	local me = Players.LocalPlayer.UserId
	net.OnClient("SnowHave", function(n: any)
		if typeof(n) == "number" then
			SnowFight.have = math.clamp(math.floor(n), 0, Snow.DATA.max)
		end
	end)
	-- 대형마을의 눈싸움 한 판(2026-12-01 — 서버 modules/snowFight.luau): 든 팀 · 점수를 내 머리 위에 띄운다(청 = 하늘빛 · 백 = 흰빛)
	net.OnClient("SnowMatch", function(text: any, team: any)
		local state = getState()
		if typeof(text) == "string" and state.fx and state.body then
			state.fx:float(text, state.body.x, state.body.y - 52, if team == 2 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(126, 190, 236), 1.6)
		end
	end)
	net.OnClient("SnowFly", function(key: any, uid: any, x: any, y: any, dir: any)
		local state = getState()
		if uid == me or key ~= state.sceneKey or not state.fx or typeof(x) ~= "number" or typeof(y) ~= "number" then
			return -- (내가 던진 것은 이미 그렸다)
		end
		if uid == -1 and SnowFight.onSantaThrow then
			SnowFight.onSantaThrow() -- 산타 레이드의 산타가 던졌다(2026-12-02 — 던지는 자세)
		end
		state.fx:snowball(x, y, if dir == -1 then -1 else 1, uid)
	end)
	net.OnClient("SnowHit", function(key: any, uid: any, x: any, y: any, dmg: any, from: any)
		local state = getState()
		if key ~= state.sceneKey or not state.fx or typeof(x) ~= "number" or typeof(y) ~= "number" then
			return
		end
		state.fx:snowEnd(from, x, y)
		state.fx:splat(x, y)
		if uid ~= me and typeof(dmg) == "number" then
			state.fx:number(dmg, x, y - 6, Effects.DEAL) -- (내가 맞은 숫자는 Hurt가 붉게 띄운다)
		end
	end)
end

-- 맵을 옮겼다: 든 것은 서버가 0으로 본다(다른 마을로 가져가지 않는다)
function SnowFight.leave()
	SnowFight.have = 0
end

return SnowFight
