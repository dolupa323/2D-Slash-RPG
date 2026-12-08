-- 루돌프 레이싱의 서버(2026-12-08 S680 사용자: "루돌프레이싱 개발들어가고 다른 래이싱게임들 참고해서만들면된다 크레이지아케이드 레이싱맵같은거").
--  셈 = shared/lune/sim/race.luau · 수 = 공방 design/winter.js WINTER.xmas.race(winter.generated) · 화면 = client/lune/raceView.luau(+ 크리스마스 창의 「루돌프 레이싱」).
--  world.luau가 부른다: 「Race」 요청(RaceGame.on) · 0.2초마다(RaceGame.step) · 자리 보고(RaceGame.move — 받지 않으면 화면을 되돌린다) · 레이스의 방을 떠날 때 · 게임을 끌 때(RaceGame.left).
--  줄(한 서버 안 · 저장하지 않는다): RaceGame.queue = { uid … }(선 차례) · queueAt = 이번 판을 모으기 시작한 때 · fullAt = 가득 찬 때
--   모으기 시작한 지 gather초(혼자라도) · 가득 차면 fullWait초 → 줄의 앞 max명을 한 방(xm_race#번호)으로 한꺼번에 옮긴다(World.moveGroup — 모두가 보이는 채 막이 걷힌다)
--   데려갈 수 없는 곳(보스 · 던전 · 이야기의 방 · 배 위 · 감옥 · 보상의 방 · 쓰러짐)에 있는 사람은 그때 줄에서 뺀다(알림)
--  판: RaceGame.races[번호] = Race.new의 판 + back = { [uid] = { scene, x, y } }(들어오기 전의 자리) · stAt(등수를 보낸 때) · closeAt(결과를 보는 끝)
--   "load"(모두의 화면이 열릴 때까지 · 길어도 load초) → "count"(3 · 2 · 1) → "run" → "end"(결과 result초) → 모두 들어오기 전의 자리로
--  보상(sim/race.luau Race.reward — 계정에 하루 daily판): 판이 끝날 때 그 방에 남은 사람마다. 나간 사람(「나가기」 · 맵을 옮김 · 접속 끊김)은 없다
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Race = require(lune.sim.race)
local D = Race.DATA
local W = D.words

local RaceGame = {}
RaceGame.queue = {}
RaceGame.queueAt = nil :: number?
RaceGame.fullAt = nil :: number?
RaceGame.races = {}
RaceGame.at = {} -- [uid] = 달리는 판의 번호
RaceGame.board = {} -- 이 서버의 오늘 기록(Race.boardAdd)
local nextId = 0

-- deps = {
--   session(uid) · fire(이름, player, …) · toRoom(방, 이름, …) · moveGroup({ { s, 방, x, y } … }) · moveTo(s, 방, x, y) · newRoom() = 새 방의 이름 ·
--   canPull(s) = 지금 레이스로 데려갈 수 있나 · open(s) = 그 계정의 시계로 레이스가 열렸나 · at(s) = 그 계정의 지금(초 — 날짜 · 보상) ·
--   clock() = 초(판의 시간) · rng() = 0 ~ 1 · give(s, 눈꽃) = 다 들어갔나 · title(s, 칭호) · saveSoon(s) · sendWho(방) · home(s) = 돌아갈 곳(들어오기 전의 자리가 사라졌을 때)
-- }
local function clock(deps): number
	return if deps.clock then deps.clock() else os.clock()
end
local function rng(deps): number
	return if deps.rng then deps.rng() else math.random()
end
local function uidOf(s): number
	return s.player.UserId
end

local function inQueue(uid: number): number?
	for i, q in RaceGame.queue do
		if q == uid then
			return i
		end
	end
	return nil
end

-- 줄에서 기다리는 사람들에게: 몇 명 · 출발까지 남은 초
local function queueView(now: number)
	local n = #RaceGame.queue
	if n == 0 or not RaceGame.queueAt then
		return { n = 0, max = D.max, left = 0 }
	end
	local left = RaceGame.queueAt + D.gather - now
	if RaceGame.fullAt then
		left = math.min(left, RaceGame.fullAt + D.fullWait - now)
	end
	return { n = n, max = D.max, left = math.max(0, left) }
end
local function sendQueue(deps)
	local v = queueView(clock(deps))
	for i, uid in RaceGame.queue do
		local s = deps.session(uid)
		if s then
			deps.fire("RaceEv", s.player, "queue", { n = v.n, max = v.max, left = v.left, at = i })
		end
	end
end

-- 크리스마스 창의 레이스 칸: { on, queued(줄의 몇째), racing, queue = { n, max, left }, today(오늘 보상을 받은 판), daily, best(0.01초 · 0 = 없음), f(완주), w(1등), board = { { name, time } … } }
function RaceGame.view(s, deps)
	local now = clock(deps)
	local wn = s.acct and s.acct.wn
	local at = deps.at(s)
	local rc = if wn then Race.rec(wn) else { f = 0, w = 0, b = 0 }
	local board = {}
	for _, e in RaceGame.board do
		if e.day == Race.day(at) then
			table.insert(board, { name = e.name, time = e.time })
		end
	end
	return {
		on = deps.open(s),
		queued = inQueue(uidOf(s)) or false,
		racing = RaceGame.at[uidOf(s)] ~= nil,
		queue = queueView(now),
		today = if wn then Race.today(wn, at) else 0,
		daily = D.reward.daily,
		best = rc.b,
		f = rc.f,
		w = rc.w,
		board = board,
	}
end

local function dropQueue(uid: number)
	local i = inQueue(uid)
	if i then
		table.remove(RaceGame.queue, i)
	end
	if #RaceGame.queue == 0 then
		RaceGame.queueAt, RaceGame.fullAt = nil, nil
	elseif #RaceGame.queue < D.max then
		RaceGame.fullAt = nil
	end
end

-- 달리는 사람들(화면에 보낼 것): { uid, name, cls, gx }
local function racersView(st)
	local out = {}
	for _, uid in st.list do
		local r = st.racers[uid]
		table.insert(out, { uid = uid, name = r.name, cls = r.cls, gx = r.gx })
	end
	return out
end
-- 등수(0.5초마다): { { uid, k, place, fin, left } … } 앞에서부터
local function standView(st)
	local out = {}
	for _, r in Race.standings(st) do
		table.insert(out, { uid = r.uid, k = r.k, place = r.place or false, fin = r.fin or false, left = r.left == true })
	end
	return out
end

-- 들어오기 전의 자리로 돌려보낸다(그 판에서 뺀 뒤)
local function sendBack(s, st, deps)
	local uid = uidOf(s)
	s.race, s.raceRide = nil, nil
	if RaceGame.at[uid] == st.id then
		RaceGame.at[uid] = nil
	end
	deps.fire("RaceEv", s.player, "bye", {})
	if s.scene ~= st.key then
		return -- (이미 다른 곳으로 옮겼다)
	end
	local b = st.back[uid]
	if b and typeof(b.scene) == "string" and deps.placeOk(b.scene) then
		deps.moveTo(s, b.scene, b.x, b.y)
	else
		local to, x, y = deps.home(s)
		deps.moveTo(s, to, x, y)
	end
end

-- 줄의 앞 max명으로 한 판을 연다
local function startRace(deps)
	local now = clock(deps)
	local take, gone = {}, {}
	local n = 0
	for _, uid in RaceGame.queue do
		if n >= D.max then
			break
		end
		n += 1
		local s = deps.session(uid)
		if s and s.hero and s.acct and not RaceGame.at[uid] and deps.open(s) and deps.canPull(s) then
			table.insert(take, s)
		else
			table.insert(gone, uid)
			if s then
				deps.fire("RaceEv", s.player, "msg", { text = W.cant })
			end
		end
	end
	for _ = 1, n do
		table.remove(RaceGame.queue, 1)
	end
	RaceGame.queueAt = if #RaceGame.queue > 0 then now else nil -- (남은 사람은 다음 판을 다시 모은다)
	RaceGame.fullAt = if #RaceGame.queue >= D.max then now else nil
	if #take == 0 then
		sendQueue(deps)
		return nil
	end
	nextId += 1
	local key = deps.newRoom()
	local people = {}
	for _, s in take do
		table.insert(people, { uid = uidOf(s), name = s.name, cls = s.hero.class })
	end
	local st = Race.new(nextId, key, people, now)
	st.back, st.stAt = {}, now
	RaceGame.races[st.id] = st
	local list = {}
	for _, s in take do
		local uid = uidOf(s)
		st.back[uid] = { scene = s.scene, x = s.hero.x, y = s.hero.y }
		s.race, s.raceRide = st.id, D.sleigh -- (방 사람들의 화면에 썰매를 탄 모습 — world.luau roster)
		RaceGame.at[uid] = st.id
		local r = st.racers[uid]
		table.insert(list, { s, key, r.gx, r.y })
	end
	deps.moveGroup(list)
	local boxes = {}
	for i = 1, #D.boxes do
		boxes[i] = 0
	end
	for _, s in take do
		deps.fire("RaceEv", s.player, "start", { id = st.id, key = s.scene, me = uidOf(s), racers = racersView(st), load = D.load })
	end
	sendQueue(deps)
	return st
end

-- 판이 끝났다: 결과 · 보상 · 기록판
local function finish(st, deps)
	local now = clock(deps)
	st.phase = "end"
	st.closeAt = now + D.result
	local rows = Race.results(st)
	local fins = Race.finishers(st)
	for _, row in rows do
		row.coin = 0
		local s = deps.session(row.uid)
		if s and s.acct and s.acct.wn and not row.left and s.race == st.id then
			local at = deps.at(s)
			local coin, titles, why = Race.reward(s.acct.wn, row, fins, at)
			if coin > 0 and not deps.give(s, coin) then
				Race.undo(s.acct.wn)
				coin, why = 0, "full"
			end
			row.coin, row.why = coin, why or false
			row.today = Race.today(s.acct.wn, at)
			for _, id in titles do
				deps.title(s, id)
			end
			if row.fin then
				row.board = Race.boardAdd(RaceGame.board, row.name, row.time, at) or false
				local rc = Race.rec(s.acct.wn)
				row.best = rc.b
			end
			s.dirty = true
			deps.saveSoon(s)
		end
	end
	local out = {}
	for _, row in rows do
		table.insert(out, { uid = row.uid, name = row.name, cls = row.cls, place = row.place, time = row.time or false, fin = row.fin, left = row.left, coin = row.coin or 0, why = row.why or false, today = row.today or false, board = row.board or false, best = row.best or false })
	end
	local board = {}
	for _, e in RaceGame.board do
		table.insert(board, { name = e.name, time = e.time })
	end
	deps.toRoom(st.key, "RaceEv", "result", { rows = out, board = board, close = D.result, daily = D.reward.daily })
end

-- 판을 닫는다: 방에 남은 사람을 모두 돌려보낸다
local function close(st, deps)
	for uid in st.back do
		local s = deps.session(uid)
		if s and s.race == st.id then
			sendBack(s, st, deps)
		elseif RaceGame.at[uid] == st.id then
			RaceGame.at[uid] = nil
		end
	end
	RaceGame.races[st.id] = nil
end

-- 0.2초마다
function RaceGame.step(deps)
	local now = clock(deps)
	-- 줄: 떠난 사람 · 이미 달리는 사람을 빼고, 때가 되면 출발
	local changed = false
	for i = #RaceGame.queue, 1, -1 do
		local uid = RaceGame.queue[i]
		local s = deps.session(uid)
		if not s or RaceGame.at[uid] or not deps.open(s) then
			table.remove(RaceGame.queue, i)
			changed = true
		end
	end
	if #RaceGame.queue == 0 then
		RaceGame.queueAt, RaceGame.fullAt = nil, nil
	elseif RaceGame.queueAt then
		if #RaceGame.queue >= D.max and not RaceGame.fullAt then
			RaceGame.fullAt = now
			changed = true
		end
		if now >= RaceGame.queueAt + D.gather or (RaceGame.fullAt and now >= RaceGame.fullAt + D.fullWait) then
			startRace(deps)
			changed = false
		end
	end
	if changed then
		sendQueue(deps)
	end
	-- 판들
	for id, st in RaceGame.races do
		if st.phase == "load" then
			local all = true
			for _, uid in st.list do
				local r = st.racers[uid]
				if not r.left and not r.ready then
					all = false
				end
			end
			if all or now >= st.made + D.load then
				Race.count(st, now)
				deps.toRoom(st.key, "RaceEv", "count", { go = D.count })
			end
		end
		if st.phase == "count" and st.goAt and now >= st.goAt then
			st.phase = "run"
		end
		if (st.phase == "count" or st.phase == "run") and Race.over(st, now) then
			finish(st, deps)
		elseif st.phase == "run" and now - st.stAt >= 0.5 then
			st.stAt = now
			deps.toRoom(st.key, "RaceEv", "st", { list = standView(st), t = now - st.goAt, after = if st.firstAt then math.max(0, st.firstAt + D.after - now) else false })
		end
		if st.phase == "end" and now >= st.closeAt then
			close(st, deps)
		end
		-- 아무도 남지 않은 판(모두 나갔다 · 끊겼다)은 닫는다
		local anyone = false
		for _, uid in st.list do
			local s = deps.session(uid)
			if s and s.race == id then
				anyone = true
			end
		end
		if not anyone and RaceGame.races[id] then
			RaceGame.races[id] = nil
			for _, uid in st.list do
				if RaceGame.at[uid] == id then
					RaceGame.at[uid] = nil
				end
			end
		end
	end
end

-- 자리 보고(world.luau onMove가 다른 검사를 다 한 뒤): 받으면 true · 받지 않으면 false(화면을 서버가 아는 자리로 되돌린다)
function RaceGame.move(s, x0: number, y0: number, x1: number, y1: number, deps): boolean
	local st = RaceGame.races[s.race]
	local uid = uidOf(s)
	local r = st and st.racers[uid]
	if not st or not r or r.left or s.scene ~= st.key then
		return true
	end
	r.ready = true
	if st.phase == "end" then
		r.x, r.y = x1, y1
		return true
	end
	local now = clock(deps)
	if not Race.allow(st, r, x0, x1, now) then
		return false
	end
	local ev = Race.step(st, r, x1, y1, now, rng(deps))
	for _, e in ev do
		if e.k == "fin" then
			deps.toRoom(st.key, "RaceEv", "fin", { uid = uid, place = e.place, time = e.time, after = D.after })
		elseif e.k == "box" then
			deps.fire("RaceEv", s.player, "me", e)
			deps.toRoom(st.key, "RaceEv", "box", { i = e.i, back = D.boxBack })
		elseif e.k == "trap" then
			deps.toRoom(st.key, "RaceEv", "trap", { id = e.id, uid = uid, res = e.res })
		else
			deps.fire("RaceEv", s.player, "me", e) -- cp · lap · final · pad
		end
	end
	return true
end

-- 「Race」 요청: "view" · "join" · "cancel" · "use" a = 보는 쪽(1 · -1) · "out" → { ok, msg?, view?, k?, t? }
function RaceGame.on(s, action: string, a: any, deps)
	local uid = uidOf(s)
	local now = clock(deps)
	if action == "view" then
		return { ok = true, view = RaceGame.view(s, deps) }
	elseif action == "join" then
		local msg = nil
		if not deps.open(s) then
			msg = W.off
		elseif RaceGame.at[uid] then
			msg = W.racing
		elseif inQueue(uid) then
			msg = W.already
		elseif not deps.canPull(s) then
			msg = W.cant
		end
		if msg then
			return { ok = false, msg = msg, view = RaceGame.view(s, deps) }
		end
		table.insert(RaceGame.queue, uid)
		RaceGame.queueAt = RaceGame.queueAt or now
		if #RaceGame.queue >= D.max and not RaceGame.fullAt then
			RaceGame.fullAt = now
		end
		sendQueue(deps)
		return { ok = true, msg = W.joined, view = RaceGame.view(s, deps) }
	elseif action == "cancel" then
		if not inQueue(uid) then
			return { ok = false, view = RaceGame.view(s, deps) }
		end
		dropQueue(uid)
		deps.fire("RaceEv", s.player, "queue", { n = 0, max = D.max, left = 0, at = false })
		sendQueue(deps)
		return { ok = true, msg = W.left, view = RaceGame.view(s, deps) }
	elseif action == "use" then
		local st = RaceGame.races[s.race]
		local r = st and st.racers[uid]
		if not st or not r or s.scene ~= st.key then
			return { ok = false }
		end
		local dir = if a == -1 then -1 else 1
		local e = Race.use(st, r, dir, now)
		if not e then
			return { ok = false, msg = if r.item then nil else W.noItem }
		end
		if e.k == "snowball" then
			deps.toRoom(st.key, "RaceEv", "throw", { from = uid, to = if e.to then e.to.uid else false, res = e.res or false, fly = e.fly or 0.4, dir = dir, x0 = r.x, y0 = r.y, x1 = if e.to then e.to.x else r.x + dir * 120, y1 = if e.to then e.to.y else r.y })
		elseif e.k == "ice" then
			deps.toRoom(st.key, "RaceEv", "ice", { id = e.trap.id, x = e.trap.x, y = e.trap.y, owner = uid, life = D.items.ice.life })
		else
			deps.toRoom(st.key, "RaceEv", "item", { uid = uid, k = e.k, t = e.till - now }) -- 당근 · 방울 방패(모두의 화면에 그 사람의 모습)
		end
		return { ok = true, k = e.k, t = if e.till then e.till - now else false }
	elseif action == "out" then
		local st = RaceGame.races[s.race]
		if st then
			local r = st.racers[uid]
			if r and st.phase ~= "end" then
				Race.leave(st, uid)
				deps.toRoom(st.key, "RaceEv", "gone", { uid = uid })
			end
			sendBack(s, st, deps)
			return { ok = true }
		end
		return { ok = false }
	end
	return nil
end

-- 레이스의 방을 다른 길로 떠났다(마을 귀환 주문서 · 관리 이동 …) · 게임을 껐다: 줄에서 빼고, 달리던 판에서는 나간 것으로
function RaceGame.left(s, deps)
	if not s or not s.player then
		return
	end
	local uid = uidOf(s)
	if inQueue(uid) then
		dropQueue(uid)
		sendQueue(deps)
	end
	local id = RaceGame.at[uid]
	if id then
		local st = RaceGame.races[id]
		if st then
			local r = st.racers[uid]
			if r and not r.left and st.phase ~= "end" then
				Race.leave(st, uid)
				deps.toRoom(st.key, "RaceEv", "gone", { uid = uid })
			end
		end
		RaceGame.at[uid] = nil
	end
	s.race, s.raceRide = nil, nil
end

-- 관리 창: 지금 줄을 바로 출발시킨다(혼자라도 — 시험용)
function RaceGame.forceStart(deps)
	if #RaceGame.queue > 0 then
		return startRace(deps)
	end
	return nil
end

RaceGame.queueView = queueView
return RaceGame
