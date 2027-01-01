-- 루돌프 레이싱의 서버 — 혼자 달리는 미니게임(2026-12-09 S686 사용자: "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어").
--  (2026-12-08 S680에는 줄을 세워 여럿을 레이스의 방 xm_race#번호로 옮겨 세 바퀴를 돌렸다 — 줄 · 방 · 등수 · 아이템은 모두 뺐다)
--  셈 = shared/lune/sim/race.luau · 수 = 공방 design/winter.js WINTER.xmas.race(winter.generated) · 화면 = client/lune/raceView.luau · 창 = client/lune/ui/raceWindow.luau
--  world.luau가 부른다: 「Race」 요청(RaceGame.on) · 게임을 끌 때(RaceGame.left — 달리던 판을 버린다).
--  한 판: "start" → 서버가 씨앗을 뽑아 준다(RaceGame.runs[uid] = { id, seed, at }) — 캐릭터는 그 자리(마을)에 서 있고 화면이 달리기 판을 연다.
--   "end" { id, n(셈 수), log(누른 기록) } → 같은 씨앗 · 같은 기록으로 서버가 처음부터 다시 달려(Race.run) 점수를 정한다 → 보상 · 칭호 · 전체 순위(새 최고일 때).
--   화면이 보낸 셈 수는 판을 연 뒤 흐른 진짜 시간(+ 「준비」 · 넉넉히)을 넘지 못한다 — 빨리 감은 기록은 받지 않는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Race = require(lune.sim.race)
local D = Race.DATA
local W = D.words

local RaceGame = {}
RaceGame.runs = {} -- [uid] = { id, seed, at(연 때 — clock) }
-- 전체 순위(2026-12-09 S695 사용자 "지금 눈길질주 기록 순위 왜 서버안에서만 돌아가? 전체여야지 모든게임에서 순위를해야지"):
--  전에는 이 서버의 오늘 기록(RaceGame.board — 서버의 메모리에만 · 서버마다 달랐다). 이제 모든 서버가 같이 쓰는 순위판(deps.rankRaise · rankTop — 저장소의 순위판):
--  이벤트 동안 계정(UserId)마다 가장 높은 점수 하나. 이 서버는 위에서 rank.top줄을 rank.refresh초마다 읽어 두고(RaceGame.top) 창에 board줄 · 내 자리를 보낸다
RaceGame.top = nil -- { at(clock), rows = { { uid, score } … } } — 읽어 둔 전체 순위
RaceGame.mine = {} -- [uid] = 이 서버에서 올린 점수(읽은 순위판이 아직 그것을 모를 때 — 저장소의 읽기는 몇 초 늦을 수 있다)
RaceGame.names = {} -- [uid] = { name, at } — 순위판의 이름(rank.nameKeep초 동안 쓴다)
RaceGame.SAME = 12 -- 판을 연 지 이만큼(초) 안에 끝내지 않고 또 열면 같은 판(화면이 기다리는 10초보다 길게)
RaceGame.SLACK = 3 -- 진짜 시간보다 이만큼(초)은 더 달린 것으로 받는다(화면의 시계 · 보내는 데 걸린 시간)
local nextId = 0

-- deps = {
--   open(s) = 그 계정의 시계로 열렸나 · at(s) = 그 계정의 지금(초 — 날짜 · 보상) · canRun(s) = 지금 달릴 수 있는 곳 · 몸인가(마을 · 살아 있음) ·
--   clock() = 초(판의 시간) · rng() = 0 ~ 1 · give(s, 눈꽃) = 다 들어갔나 · title(s, 칭호) · saveSoon(s) · name(s) = 순위판의 이름 ·
--   rankRaise(uid, 점수, 이름) = 순위판의 내 점수를 올린다(낮으면 그대로) · rankTop(n) = 읽었나, { { key(UserId 글), score } … } · rankName(uid) = 순위판의 이름(없으면 nil)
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

-- 읽어 둔 전체 순위(rank.refresh초가 지났으면 다시 읽는다 — 못 읽으면 있던 것 · 10초 뒤에 다시)
local function topRows(deps)
	local t = RaceGame.top
	local now = clock(deps)
	if t and now - t.at < D.rank.refresh then
		return t.rows
	end
	if not deps.rankTop then
		return if t then t.rows else {}
	end
	local ok, got = deps.rankTop(D.rank.top)
	if not ok or typeof(got) ~= "table" then
		if t then
			t.at = now - D.rank.refresh + 10
		end
		return if t then t.rows else {}
	end
	local rows = {}
	for _, e in got do
		local uid = tonumber(e.key)
		if uid and typeof(e.score) == "number" then
			table.insert(rows, { uid = uid, score = e.score })
		end
	end
	for uid, score in RaceGame.mine do -- (이 서버에서 막 올린 것을 순위판이 아직 모르면)
		Race.rankPut(rows, uid, score)
	end
	RaceGame.top = { at = now, rows = rows }
	return rows
end
-- 순위판의 이름(읽어 둔 것 — 오래되면 다시 읽는다)
local function nameOf(uid: number, deps): string
	local n = RaceGame.names[uid]
	if n and clock(deps) - n.at < D.rank.nameKeep then
		return n.name
	end
	local got = if deps.rankName then deps.rankName(uid) else nil
	local name = if typeof(got) == "string" and got ~= "" then got elseif n then n.name else "?"
	RaceGame.names[uid] = { name = name, at = clock(deps) } -- (못 찾았어도 적어 둔다 — 창을 열 때마다 저장소를 다시 읽지 않게)
	return name
end
-- 내 점수를 전체 순위에 올린다(낮으면 그대로) → 읽어 둔 줄에서의 내 자리(rank.top줄 밖이면 nil)
local function raise(s, score: number, deps): number?
	local uid = uidOf(s)
	local name = deps.name(s)
	if (RaceGame.mine[uid] or 0) < score then
		RaceGame.mine[uid] = score
	end
	RaceGame.names[uid] = { name = name, at = clock(deps) }
	if deps.rankRaise then
		deps.rankRaise(uid, score, name)
	end
	local rows = topRows(deps)
	return Race.rankPut(rows, uid, score)
end

-- 레이스 창의 판: { on, running, today(오늘 보상을 받은 판), daily, best(가장 높은 점수), f(달린 판), board = { { name, score } … }(전체 순위의 위 board줄), place(내 자리 · 없으면 false), top }
function RaceGame.view(s, deps)
	local wn = s.acct and s.acct.wn
	local at = deps.at(s)
	local rc = if wn then Race.rec(wn) else { f = 0, s = 0 }
	local uid = uidOf(s)
	-- 전체 순위가 생기기 전의 최고 기록(S686 ~ S694 — 계정에만 있다)은 이 접속에서 처음 창을 열 때 한 번 올린다
	if wn and rc.s > 0 and not s.raceRanked then
		s.raceRanked = true
		raise(s, rc.s, deps)
	end
	local rows = topRows(deps)
	local board = {}
	for i = 1, math.min(D.board, #rows) do
		table.insert(board, { name = nameOf(rows[i].uid, deps), score = rows[i].score })
	end
	return {
		on = deps.open(s),
		running = RaceGame.runs[uid] ~= nil,
		today = if wn then Race.today(wn, at) else 0,
		daily = D.reward.daily,
		best = rc.s,
		f = rc.f,
		board = board,
		place = Race.rankOf(rows, uid) or false,
		top = D.rank.top,
	}
end

-- 판을 연다 → { ok, id, seed } (못 열면 { ok = false, msg })
local function start(s, deps)
	if not deps.open(s) then
		return { ok = false, msg = W.off }
	end
	if not deps.canRun(s) then
		return { ok = false, msg = W.town }
	end
	-- 방금 연 판(아직 끝내지 않은 것)이면 그 판을 다시 준다(2027-01-02 S945 — folkGame.luau와 같다: 새로 열면 화면이 달리는 판과 어긋나 기록이 버려졌다)
	local open0 = RaceGame.runs[uidOf(s)]
	if open0 and clock(deps) - open0.at < RaceGame.SAME then
		return { ok = true, id = open0.id, seed = open0.seed }
	end
	nextId += 1
	local run = { id = nextId, seed = Race.seed(math.floor(rng(deps) * 2147483646)), at = clock(deps) }
	RaceGame.runs[uidOf(s)] = run -- (달리던 판이 있었으면 그것은 버린다 — 「한 번 더」)
	return { ok = true, id = run.id, seed = run.seed }
end

-- 판을 끝낸다(a = { id, n, log }) → { ok, res = { score, m, flakes, boxes, why, coin, cut(까닭), best, newBest, today, daily, board(새 최고면 전체 순위의 내 자리 · 아니면 false), titles } }
local function finish(s, a, deps)
	local uid = uidOf(s)
	local run = RaceGame.runs[uid]
	if typeof(a) ~= "table" or not run or a.id ~= run.id then
		return { ok = false, msg = W.lost }
	end
	local n, log = a.n, a.log
	if not Race.valid(log, n) then
		RaceGame.runs[uid] = nil
		return { ok = false, msg = W.lost }
	end
	-- 진짜로 흐른 시간보다 긴 판은 받지 않는다(빨리 감기)
	local real = clock(deps) - run.at - D.ready
	if n > (real + RaceGame.SLACK) * Race.HZ then
		RaceGame.runs[uid] = nil
		return { ok = false, msg = W.lost }
	end
	RaceGame.runs[uid] = nil
	local st = Race.run(run.seed, log, n)
	local res = Race.result(st)
	local wn = s.acct and s.acct.wn
	if not wn then
		return { ok = false, msg = W.lost }
	end
	local at = deps.at(s)
	local before = Race.rec(wn).s
	local coin, titles, why = Race.reward(wn, res, at)
	if coin > 0 and not deps.give(s, coin) then
		Race.undo(wn)
		coin, why = 0, "full"
	end
	for _, id in titles do
		deps.title(s, id)
	end
	s.dirty = true
	deps.saveSoon(s)
	local newBest = why ~= "short" and res.score > before
	local place = nil
	if newBest then -- (전체 순위 = 계정의 가장 높은 점수 — 새 최고일 때만 올린다)
		s.raceRanked = true
		place = raise(s, res.score, deps)
	end
	res.coin = coin
	res.cut = why or false
	res.best = Race.rec(wn).s
	res.newBest = newBest
	res.today = Race.today(wn, at)
	res.daily = D.reward.daily
	res.board = place or false
	return { ok = true, res = res }
end

function RaceGame.on(s, action: string, a: any, deps)
	if action == "view" then
		return { ok = true, view = RaceGame.view(s, deps) }
	elseif action == "start" then
		local r = start(s, deps)
		r.view = RaceGame.view(s, deps)
		return r
	elseif action == "end" then
		local r = finish(s, a, deps)
		r.view = RaceGame.view(s, deps)
		return r
	end
	return nil
end

-- 게임을 껐다: 달리던 판은 버린다
function RaceGame.left(s, _deps)
	if s and s.player then
		RaceGame.runs[uidOf(s)] = nil
	end
end

return RaceGame
