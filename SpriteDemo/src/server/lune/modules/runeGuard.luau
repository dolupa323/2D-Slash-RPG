-- 룬 · 별똥별 조각의 서버(2026-11-07 사용자: "메이플 룬을 답습해서 만들자 미끼두는 방식도 채용하자 누가봐도 먹어야되게 보이는 별똥별 조각이 떨어지고 그걸 안먹는 걸
--  로그나 정보로 수집해서 매크로 위험수치를 판단할수있게") — 셈은 shared/lune/sim/rune.luau · 설계 공방 js/lune/design/rune.js.
--  world.luau가 부른다: bind(방) · onScene(맵을 옮겼다) · tick(사람마다 1초마다) · onRemote(↑로 해방 · 화살표 · 별똥별 줍기 · 화면이 묻는 내 룬)
--  ① 룬 — 사람마다 자기 룬(2026-11-16 사용자: "룬을 쓰고 다시 게임을 껐다 키거나, 채널을 변경하거나 이러면 15분 제한을 회피하면서 룬을 연속적으로 사용한다거나 패널티를 회피한다거나
--     패널티가 없는사람이 패널티가 옮아버린다거나 룬 관련 모든 문제를 확인하고 정상화 시켜야해"):
--     계정마다 시계 하나 h(룬을 푼 뒤 사냥터에서 직접 사냥한 초 — 계정의 매크로 기록 saved.rn.h에 남는다: 다시 접속 · 채널 · 서버 · 캐릭터를 바꿔도 그대로).
--     h ≥ own(15분) → 내 룬이 내가 선 사냥 맵의 몬스터 자리 하나에 나온다(나에게만 보인다 · 나만 푼다 · 맵 · 채널을 옮기면 그 맵에 다시 놓인다).
--     ↑로 다가가 화살표 넷 → 해방: h = 0 · 경험치 +100% 3분 · 15분 동안 다시 풀 수 없다.
--     두고 사냥하면 5분 뒤부터 저주(경험치 · 떨어지는 것 50 → 70 → 90 → 100% 덜 — 단계 = Rune.stageOf(h - own)). 깎는 것은 사냥터에서만(보스 · 던전 · 마을은 그대로).
--     맵의 룬 · 맵의 저주 · 가호는 없다 — 남의 룬은 보이지도 않고 내 시계에 아무 일도 하지 않는다(전에는 남의 룬 곁에서 사냥한 초가 쌓여 옮았다).
--     사람의 표시 hero.runeXp · hero.curse(저장하지 않는다 — 1초마다 다시 단다). 전의 hero.runeCurse(캐릭터마다의 저주 초)는 쓰지 않는다 — 남아 있으면 지운다.
--     저주가 풀리는 때: 내 룬을 해방했을 때 · 관리자가 풀어 줬을 때(uncurse) — 그 밖에는 없다.
--  ② 별똥별 조각(사람마다): 사냥 중이면 6 ~ 10분에 한 번 곁에 떨어진다(그 사람에게만) — 몸으로 닿으면 줍는다(작은 달가루). 놓친 것은 매크로 확인의 st.bait에 남아 의심이 된다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Rune = require(lune.sim.rune)
local SCENES = require(lune.data["scenes.generated"])
local Net = require(lune.net.net)

local RuneGuard = {}
RuneGuard.SYNC = 60 -- 룬 칸의 남은 시간을 다시 보내는 사이(초)
local R, B = Rune.DATA.rune, Rune.DATA.bait
local rng = Random.new()
local ctx: any = nil -- world.luau가 단다: { roomFor(s) = 그 사람의 몬스터가 도는 방(2026-12-28 S877) · sessionsIn(맵) }

function RuneGuard.bind(c)
	ctx = c
end

local function huntScene(key: string?): boolean
	return require(script.Parent.macroGuard).huntScene(key)
end
-- 계정에 남는 표(매크로 기록 — macroGuard.start가 s.macro.saved로 쓰는 것과 같은 표 acct.macro): 세션이 매크로 기록을 열기 전(들어온 첫 1초)에도 계정에서 바로 읽는다
--  (전에는 s.macro가 생긴 뒤에야 읽어, 다시 들어온 첫 1초 동안 쿨 · 힘이 0이었다)
local function savedOf(s)
	if s.macro and s.macro.saved then
		return s.macro.saved
	end
	return if s.acct then s.acct.macro else nil
end
local function playerOf(s)
	local p = s.rune
	if not p then
		p = Rune.newPlayer()
		s.rune = p
	end
	if not p.loaded then
		local sv = savedOf(s)
		if sv then
			p.loaded = true
			local rn = sv.rn
			if rn then
				p.cdUntil, p.buffUntil, p.h = rn.c or 0, rn.b or 0, math.min(Rune.H_MAX, rn.h or 0)
				-- 사람마다 자기 룬이 되기 전의 저장(rn.v ~= 2 — 2026-11-16): 그때의 h는 저주와 따로 흘렀다(남이 그 맵의 룬을 풀어 주면 저주만 풀렸다) —
				--  바꾼 날 갑자기 저주가 붙지 않게 한 번만 「룬이 나올 때」(own)까지로 줄인다: 저주 0에서 다시 시작하고, 룬을 두고 5분 더 사냥하면 그때부터 저주 [제가 정한 것]
				if rn.v ~= 2 then
					p.h = math.min(p.h, R.own)
				end
			end
		end
	end
	return p
end
-- 계정에 적는다(같은 표를 고친다 — 바뀐 것이 있을 때만). 돌려주는 것: 바뀌었나
local function keep(s, p): boolean
	local sv = savedOf(s)
	if not p.loaded or not sv then
		return false
	end
	local rn = sv.rn
	if not rn then
		rn = {}
		sv.rn = rn
	end
	local hh = math.floor(p.h or 0)
	if rn.c == p.cdUntil and rn.b == p.buffUntil and rn.h == hh and rn.v == 2 then
		return false
	end
	rn.c, rn.b, rn.h, rn.v = p.cdUntil, p.buffUntil, hh, 2
	rn.g = nil -- (가호는 없어졌다 — 2026-11-16)
	return true
end
-- 내 시계가 가는 맵인가: 사냥 맵 · 균열(토벌)의 방 — 거기서만 화면의 룬 칸이 뜬다(2026-12-26 S865)
local function clockScene(key: string?): boolean
	if not key then
		return false
	end
	if huntScene(key) then
		return true
	end
	local sc = SCENES.scenes[SCENES.base(key) or key]
	return sc ~= nil and sc.rift ~= nil and sc.rift ~= false and not sc.dungeon -- (dungeon rooms also carry .rift; their mobs pay nothing - not counted)
end
local function viewFor(s, key: string?)
	local v = Rune.view(playerOf(s), key, os.time())
	v.show = clockScene(key)
	return v
end
local function push(s, key: string?)
	playerOf(s).pushAt = os.time()
	Net.FireClient("RuneMap", s.player, viewFor(s, key))
end
-- 룬이 설 자리: 그 맵의 몬스터가 서는 자리 가운데 하나(땅 위) — 구간 안의 아무 곳
local function spotIn(key: string): (number?, number?)
	local sc = SCENES.scenes[SCENES.base(key) or key]
	if not sc or not sc.mobs or #sc.mobs == 0 then
		return nil, nil
	end
	local m = sc.mobs[rng:NextInteger(1, #sc.mobs)]
	local a, b = m.x, m.x
	if typeof(m.range) == "table" then
		a, b = m.range[1], m.range[2]
	end
	return math.floor(rng:NextNumber(a, b) + 0.5), m.y
end
-- 내 룬을 지금 선 맵에 맞춘다: 나올 때(h ≥ own)이고 사냥 맵이면 그 맵에 놓고 · 사냥 맵이 아니면 걷는다. 돌려주는 것: 바뀌었나
local function settle(p, key: string?): boolean
	if key and Rune.due(p) and huntScene(key) then
		if p.mine and p.mine.key == key then
			return false
		end
		local x, y = spotIn(key)
		if not x or not y then
			return false
		end
		Rune.place(p, key, x, y)
		return true
	elseif p.mine then
		Rune.lift(p)
		return true
	end
	return false
end

-- 맵을 옮겼다: 떠 있던 별똥별은 사라진다(놓친 것으로 세지 않는다 — 떠났을 뿐) · 내 룬은 새 맵에 다시 놓인다(사냥 맵이면)
function RuneGuard.onScene(s, key: string?)
	local p = playerOf(s)
	if p.bait.cur then
		Net.FireClient("Bait", s.player, { gone = p.bait.cur.id })
		p.bait.cur = nil
	end
	p.try = nil
	if p.mine and p.mine.key ~= key then
		Rune.lift(p)
	end
	settle(p, key)
	push(s, key)
end

-- 사람마다 1초마다(World.tick): 내 시계 · 내 룬 · 내 저주 · 사람의 배율 · 별똥별
function RuneGuard.tick(s, key: string?)
	local h = s.hero
	if not h then
		return
	end
	local p = playerOf(s)
	local now = os.time()
	local hunt = huntScene(key)
	-- 이어 사냥으로 다시 들어왔다(2026-11-13 — sim/macro.luau Macro.new · design/macro.js relog): 별똥별이 곧(bait초 안에) — 나갔다 들어와 미끼를 피하지 못하게
	if s.macro and s.macro.relogged and not p.relogBait then
		p.relogBait = true
		local RB = s.macro.saved and require(lune.sim.macro).DATA.relog
		if RB then
			p.bait.nextAt = now + rng:NextInteger(RB.bait[1], RB.bait[2])
		end
	end
	local xp = Rune.xpMul(p, now)
	h.runeXp = if xp ~= 1 then xp else nil
	if h.runeCurse then -- 전의 저주 초(캐릭터마다 — 남의 룬 곁에서 쌓인 것이 섞여 있다): 쓰지 않는다 · 지운다(2026-11-16)
		h.runeCurse = nil
		s.dirty = true
	end
	-- 내 시계: 사냥터에서 직접 잡고 있는 동안만(매크로 확인의 처치 기록 — 지난 B.hunt.window초 안에 잡았다) 흐른다
	local dt = math.clamp(now - (p.tickAt or now), 0, 2)
	p.tickAt = now
	local mst0 = s.macro
	local last = mst0 and mst0.kills and mst0.kills[#mst0.kills]
	local killing = last ~= nil and now - last <= B.hunt.window
	-- (2026-11-19 검토 ④: 균열(토벌)의 방에서 잡는 것도 사냥이다 — 그 전에는 균열의 방이 「사냥 맵이 아니다」여서 그 안에서는 시계가 멈추고 저주도 사라져,
	--  룬을 풀지 않고 균열만 돌면 벌 없이 내내 사냥할 수 있었다(졸개가 경험치 · 물건을 그대로 준다). 룬은 여전히 사냥 맵에만 놓인다 — 나와서 풀어야 한다)
	local counts = clockScene(key)
	local run = counts and killing and h.alive ~= false
	if run then
		Rune.hunted(p, dt)
	end
	-- 내 룬 · 내 저주
	local changed = settle(p, key)
	local st = Rune.stageFor(p)
	if st ~= (p.stageShown or 0) then
		p.stageShown = st
		changed = true
	end
	if changed then
		s.dirty = true
	end
	-- 화면의 룬 칸(2026-12-26 S865): 시계가 가다 멎거나 다시 갈 때 · 그 밖에는 1분에 한 번 맞춘다(그 사이의 초는 화면이 센다)
	local moved = p.run ~= run
	p.run = run
	if changed or moved or (counts and now - (p.pushAt or 0) >= RuneGuard.SYNC) then
		push(s, key)
	end
	local cut = if counts and st > 0 then (R.curse.cut[st] or 0) else 0
	h.curse = if cut > 0 then cut else nil
	keep(s, p)
	-- 별똥별 조각: 지난 B.hunt.window초 안에 B.hunt.kills마리 넘게 잡고 있으면(매크로 확인의 처치 기록)
	local mst = s.macro
	if not mst or not mst.bait then
		return
	end
	local recent = 0
	for i = #mst.kills, 1, -1 do
		if now - mst.kills[i] > B.hunt.window then
			break
		end
		recent += 1
	end
	local curId = p.bait.cur and p.bait.cur.id
	local what = Rune.baitTick(p, mst.bait, now, hunt and recent >= B.hunt.kills and h.alive ~= false, function(a: number, b: number)
		return rng:NextInteger(a, b)
	end)
	if what == "miss" then
		Net.FireClient("Bait", s.player, { gone = curId })
		require(script.Parent.macroGuard).bait(s, false) -- 계정의 매크로 기록: 놓쳤다(2026-11-09)
	elseif what == "drop" and ctx and key then
		local room = ctx.roomFor(s)
		-- 떨어지는 높이는 발밑의 땅이다(2026-12-12 S736 — 디스코드 🐛버그・제보 「별똥별」: "공중에 스폰 되네요 자꾸" · "캐릭터가 있던 높이에 스폰 되던디"): 전에는 그 순간의 몸의 높이(h.y)라
		--  뛰어오른 때에 떨어지면 공중에 떠 줍지 못했고(몸에서 위아래 28점 안이어야 줍는다 · 놓친 수에도 적혔다), 공중이라 발판의 끝도 재지 못해 벽 속 · 발판 밖에도 놓였다
		if not room then
			return
		end
		local fx, fy = room:standUnder(h.x, h.y)
		if not fx or not fy then
			p.bait.nextAt = now + 1 -- 발밑이 뚫린 곳을 지나는 중: 1초 뒤에 다시
			return
		end
		-- 다니지 않던 자리에(2026-11-13 — design/rune.js BAIT.route): 지난 route.sec초 동안 서 본 가로 범위 밖 · 같은 층 · 곁에서 route.far점 안
		local x, route = RuneGuard.offRoute(room, mst, { x = fx, y = fy }, now)
		if not x then
			route = true -- (그런 자리가 없다 — 발판 전체를 다닌다: 전처럼 곁에 · 길 위로 적는다)
			local side = if rng:NextNumber() < 0.5 then -1 else 1
			x = room:onFloor(fx + side * rng:NextInteger(B.dist[1], B.dist[2]), fx, fy)
			if math.abs(x - fx) < B.dist[1] * 0.5 then -- 그쪽 땅이 짧다: 반대쪽으로
				x = room:onFloor(fx - side * rng:NextInteger(B.dist[1], B.dist[2]), fx, fy)
			end
		end
		local c = Rune.baitDrop(p, mst.bait, now, math.floor(x + 0.5), fy, route)
		Net.FireClient("Bait", s.player, { id = c.id, x = c.x, y = c.y, life = B.life })
	end
end

-- 별똥별을 떨어뜨릴, 그 사람이 다니지 않던 자리(2026-11-13): x(점) · false 또는 nil(없다)
--  같은 층의 끝(room:onFloor로 잰다)과 지난 route.sec초 동안 서 본 가로 범위(sim/macro.luau Macro.rangeX)로 — 범위의 왼쪽 · 오른쪽 바깥 가운데 곁(far점 안)에 남는 쪽
function RuneGuard.offRoute(room, mst, h, now: number): (number?, boolean)
	local RT = B.route
	if not RT or not room or not room.onFloor then
		return nil, false
	end
	local a, b = require(lune.sim.macro).rangeX(mst, now, RT.sec, h.y)
	if not a or not b then
		a, b = h.x - 8, h.x + 8 -- (아직 서 본 칸이 없다 — 지금 선 자리만)
	end
	local l = room:onFloor(-1e9, h.x, h.y)
	local r = room:onFloor(1e9, h.x, h.y)
	local spans = {}
	local lo1, hi1 = math.max(l, h.x - RT.far), math.min(a - RT.margin, h.x - B.dist[1])
	if hi1 - lo1 >= 1 then
		table.insert(spans, { lo1, hi1 })
	end
	local lo2, hi2 = math.max(b + RT.margin, h.x + B.dist[1]), math.min(r, h.x + RT.far)
	if hi2 - lo2 >= 1 then
		table.insert(spans, { lo2, hi2 })
	end
	if #spans == 0 then
		return nil, false
	end
	local sp = spans[rng:NextInteger(1, #spans)]
	return rng:NextNumber(sp[1], sp[2]), false
end

-- 그 사람(계정)의 룬의 저주 단계(0 = 없다) — 관리 창의 목록(world.luau)
function RuneGuard.stage(s): number
	return Rune.stageFor(playerOf(s))
end

-- 관리자가 그 사람의 룬의 저주를 풀어 준다(2026-11-12 사용자: "룬의 저주 걸려있는사람 내가 풀어줄수있는기능도 있어야하고" — 관리 창 · server adminCmd.luau) → 풀었는가(걸려 있었나)
--  저주는 계정의 시계로 세므로(2026-11-16) 시계를 0으로 — 룬을 해방한 것과 같다(힘은 주지 않는다): 다음 룬은 다시 15분 사냥한 뒤
function RuneGuard.uncurse(s): boolean
	local h = s.hero
	if not h then
		return false
	end
	local p = playerOf(s)
	local had = Rune.stageFor(p) > 0 or h.runeCurse ~= nil
	p.h = 0
	Rune.lift(p)
	p.stageShown = 0
	h.runeCurse = nil
	h.curse = nil
	keep(s, p)
	s.dirty = true
	push(s, s.scene)
	return had
end

-- 화면이 보낸 것: ("view") 내 룬의 모습 · ("start") ↑로 해방을 시작 · ("answer", { 화살표 … }) · ("bait", 번호) 별똥별에 닿았다
function RuneGuard.onRemote(s, action: string, a: any, _b: any)
	local h = s.hero
	local key = s.scene
	if not h or not key then
		return { why = "none" }
	end
	local p = playerOf(s)
	local now = os.time()
	if action == "view" then
		-- 화면이 맵을 다 그린 뒤에 묻는다(2026-11-16 — client runeView.attach): 맵을 옮길 때 서버가 먼저 보낸 것이 새 장면을 그리며 지워져 룬이 보이지 않던 것
		return viewFor(s, key)
	elseif action == "start" then
		local arrows, why = Rune.start(p, now, key, h.x, h.y, function(n: number)
			return rng:NextInteger(1, n)
		end)
		if not arrows then
			return { why = why, cdLeft = math.max(0, p.cdUntil - now), retryLeft = math.max(0, p.retryAt - now) }
		end
		return { arrows = arrows, time = R.time }
	elseif action == "answer" then
		local res = Rune.answer(p, a, now)
		if res == "done" then
			-- 해방: 시계 0(저주도 풀린다) · 힘 · 쿨 — 그 자리에서 계정에 적는다(전에는 다음 1초에 적어, 풀자마자 나가면 쿨 · 시계가 남지 않았다)
			p.stageShown = 0
			h.runeCurse = nil
			h.curse = nil
			h.runeXp = Rune.xpMul(p, now)
			keep(s, p)
			s.dirty = true
			push(s, key)
			require(script.Parent.analytics).custom(s, "RuneSolved", 1, key)
		end
		return { result = res, retry = R.retry, buffLeft = math.max(0, p.buffUntil - now), cdLeft = math.max(0, p.cdUntil - now) }
	elseif action == "bait" then
		local mst = s.macro
		if not mst or not mst.bait then
			return { got = false }
		end
		local onRoute = p.bait.cur ~= nil and p.bait.cur.route == true
		if Rune.baitPick(p, mst.bait, now, a, h.x, h.y) then
			if onRoute then
				require(lune.sim.macro).baitRoute(mst, now) -- 길 위의 것: 지나가다 주울 수 있다 — 사람의 증거로 치지 않는다(2026-11-13)
				s.dirty = true
			else
				require(script.Parent.macroGuard).bait(s, true) -- 계정의 매크로 기록: 주웠다(2026-11-09)
			end
			local n = if h.huntCap then 0 else (B.dust and B.dust[math.clamp(h.level, 1, #B.dust)] or 1) -- (하루 사냥 시간이 다 됐으면 달가루 없음 — 줍기는 매크로 기록에 그대로 · 2026-11-12)
			h.dust += n
			s.dirty = true
			return { got = true, dust = n }
		end
		return { got = false }
	end
	return nil
end

-- 관리 창(매크로 탭): 지난 한 시간의 별똥별 주운 수 / 떨어진 수
function RuneGuard.baitCounts(s): (number, number)
	local mst = s.macro
	return Rune.baitCounts(mst and mst.bait, os.time())
end

return RuneGuard
