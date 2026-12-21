-- 산타 레이드의 서버(2026-12-02 S578 → 2026-12-21 S829b: 들어가서 잡는 레이드로 —
--  사용자 「아니 마을에 뜨는 보스가 아니라 레이드로 입장해서 잡는 보스로 만들라는거야 일반스킬로 일반레이드하는」).
--  셈 = shared/lune/sim/santa.luau · 수 = 공방 design/winter.js WINTER.xmas.raid · 창 = client/lune/ui/xmasWindow.luau(「혼자 입장」 · 「파티 입장」 — Net "Xmas"의 "raid" · "raidParty").
--  하는 일(world.luau가 읽힐 때 install — World에 셋을 붙인다):
--   World.santaEnter(s, 파티인가, 날짜를 보지 않는가) = 마을에 있는 그 사람(과 같은 마을의 파티원 party명까지)을 새 방 xm_santa#번호로 — 산타의 체력 · 레벨을 그 사람들에 맞춘다(Santa.setup)
--   World.santaStep(방 이름, 방, 방의 사람들, dt) = world.luau의 World.stepRoom이 산타의 방마다 부른다: 쓰러뜨렸으면 방의 모두에게 선물 → down초 뒤 밖으로 · 시간이 다 되면 산타가 날아가고 밖으로
--   World.santaOut(s) = 돌아갈 곳(들어온 마을의 그 자리 — 없으면 그 사람의 마을). 나가는 문 「밖으로」(travelOps.luau)도 이것을 쓴다
--  산타는 방의 몬스터라 맞고 · 던지고 · 쓰러지는 것은 모두 sim/room.luau가 한다(평소 스킬 · 소환수 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Santa = require(lune.sim.santa)
local Xmas = require(lune.sim.xmas)
local Winter = require(lune.sim.winter)
local Party = require(lune.sim.party)
local Town = require(lune.sim.town)
local Format = require(lune.ui.format)
local SCENES = require(lune.data["scenes.generated"])

local Ops = {}
local D = Santa.DATA
local W = D.words
Ops.rng = Random.new()
-- world.luau의 것들(install이 채운다)
local World: any
local book, byUser, fire, moveTo, nextInst, roomOf, toRoom

-- 쓰러뜨렸다: 방의 사람마다 선물(계정에 하루 daily번) · 선물을 받은 수가 sleighAt이면 썰매. give(s, 목록) = 가방에 넣는다(World.snowDeps의 giveList — 가방이 차면 false)
function Ops.reward(here, give)
	for _, p in here do
		if p.hero and p.acct and p.player then
			local at = Winter.clock() + (p.evShift or 0) -- (그 사람의 날짜 — 관리자의 미리 보기면 그 날)
			p.acct.wn = p.acct.wn or Winter.new()
			local ok = Santa.take(p.acct.wn, at)
			local text
			if not ok then
				text = Format.fill(W.capped, { n = D.daily })
			else
				local list = Santa.gifts(Ops.rng)
				local sleigh = Santa.sleighNow(p.acct.wn)
				if sleigh then
					table.insert(list, { k = "mount", id = D.sleigh })
				end
				if give and give(p, list) then
					text = Format.fill(W.got, { what = Winter.giftText(list) })
					if sleigh then
						local q = { k = "mount", id = D.sleigh }
						fire("Megaphone", p.player, Format.fill(W.sleigh, { n = D.sleighAt, name = (string.match(Winter.partText(q), "「(.-)」")) or D.sleigh }))
					end
				else
					Santa.undo(p.acct.wn)
					if sleigh then
						p.acct.wn.sr.sl = false
					end
					text = W.full
				end
			end
			p.dirty = true
			fire("Megaphone", p.player, text)
		end
	end
end

-- 그 사람이 지금 들어갈 수 있는 상태인가(마을에 서 있고 · 살아 있고 · 다른 일을 하는 중이 아니다)
local function free(t): boolean
	return t ~= nil and t.hero ~= nil and t.player ~= nil and t.hero.alive == true and not t.shop and not t.leaving and not t.hero.inCheck and not t.hero.inCine
end

function Ops.install(world, d)
	World = world
	book, byUser, fire, moveTo, nextInst, roomOf, toRoom = d.book, d.byUser, d.fire, d.moveTo, d.nextInst, d.roomOf, d.toRoom
	for _, name in { "book", "byUser", "fire", "moveTo", "nextInst", "roomOf", "toRoom" } do
		assert(d[name] ~= nil, "santaRaid: world.luau의 " .. name .. "가 없다")
	end

	-- 들어간다 → (true) / (false, 까닭). force = 날짜를 보지 않는다(관리자의 확인용)
	function World.santaEnter(s, withParty: boolean?, force: boolean?): (boolean, string?)
		if not free(s) then
			return false, W.busy
		end
		local now = Winter.clock() + (s.evShift or 0)
		if not force and not Xmas.on(now) then
			return false, W.off
		end
		if typeof(s.scene) ~= "string" or not Town.is(s.scene) then
			return false, W.noTown
		end
		local going = { s }
		if withParty then
			for _, uid in Party.members(book, s.player.UserId) do
				local ms = byUser[uid]
				if ms ~= s and free(ms) and ms.scene == s.scene and #going < D.party then
					table.insert(going, ms)
				end
			end
			if #going < 2 then
				return false, W.partyNone
			end
		end
		local key = D.scene .. "#" .. nextInst()
		local sc = SCENES.scenes[key]
		if not sc then
			return false, W.busy
		end
		local low = math.huge
		for _, ms in going do
			low = math.min(low, ms.hero.level)
		end
		Santa.setup(roomOf(key), #going, low)
		local group = {}
		for i, ms in going do
			ms.santaBack = { scene = ms.scene, x = ms.hero.x, y = ms.hero.y }
			table.insert(group, { ms, key, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
		end
		World.moveGroup(group) -- (한꺼번에 — 파티원이 막이 걷히기 전에 다 보이게: 주간 보스의 입장과 같다)
		toRoom(key, "Megaphone", W.start)
		return true, nil
	end

	-- 돌아갈 곳: 들어온 마을의 그 자리(그 맵이 마을일 때만) · 없으면 그 사람의 마을의 처음 자리
	function World.santaOut(s): (string, number, number)
		local b = s.santaBack
		s.santaBack = nil
		if b and typeof(b.scene) == "string" and rawget(SCENES.scenes, SCENES.base(b.scene) or b.scene) ~= nil and Town.is(b.scene) then
			return b.scene, b.x, b.y
		end
		local home = if s.hero and s.hero.home and SCENES.homes[s.hero.home] and rawget(SCENES.scenes, s.hero.home) then s.hero.home else SCENES.start
		return home, SCENES.scenes[home].spawn.x, SCENES.scenes[home].spawn.y
	end

	-- 산타의 방의 한 걸음(World.stepRoom이 부른다 — here = 그 방의 사람들)
	function World.santaStep(key: string, room, here, dt: number)
		if not room.santa then
			-- 입장을 거치지 않고 열린 방(관리자의 이동 등): 지금 있는 사람들에 맞춘다
			local low = math.huge
			for _, s in here do
				if s.hero then
					low = math.min(low, s.hero.level)
				end
			end
			Santa.setup(room, math.max(1, #here), if low == math.huge then 1 else low)
		end
		local ev = Santa.step(room, dt)
		if ev == "down" then
			toRoom(key, "Megaphone", W.down)
			local deps = if World.snowDeps then World.snowDeps() else nil
			Ops.reward(here, deps and deps.giveList)
		elseif ev == "gone" then
			toRoom(key, "Megaphone", W.gone)
		elseif ev == "back" then
			for _, s in here do
				if s.hero then
					local to, x, y = World.santaOut(s)
					moveTo(s, to, x, y)
				end
			end
		end
	end

	return Ops
end

return Ops
