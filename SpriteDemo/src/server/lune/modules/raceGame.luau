-- 루돌프 레이싱의 서버 — 혼자 달리는 미니게임(2026-12-09 S686 사용자: "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어").
--  (2026-12-08 S680에는 줄을 세워 여럿을 레이스의 방 xm_race#번호로 옮겨 세 바퀴를 돌렸다 — 줄 · 방 · 등수 · 아이템은 모두 뺐다)
--  셈 = shared/lune/sim/race.luau · 수 = 공방 design/winter.js WINTER.xmas.race(winter.generated) · 화면 = client/lune/raceView.luau · 창 = client/lune/ui/raceWindow.luau
--  world.luau가 부른다: 「Race」 요청(RaceGame.on) · 게임을 끌 때(RaceGame.left — 달리던 판을 버린다).
--  한 판: "start" → 서버가 씨앗을 뽑아 준다(RaceGame.runs[uid] = { id, seed, at }) — 캐릭터는 그 자리(마을)에 서 있고 화면이 달리기 판을 연다.
--   "end" { id, n(셈 수), log(누른 기록) } → 같은 씨앗 · 같은 기록으로 서버가 처음부터 다시 달려(Race.run) 점수를 정한다 → 보상 · 칭호 · 오늘의 기록.
--   화면이 보낸 셈 수는 판을 연 뒤 흐른 진짜 시간(+ 「준비」 · 넉넉히)을 넘지 못한다 — 빨리 감은 기록은 받지 않는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Race = require(lune.sim.race)
local D = Race.DATA
local W = D.words

local RaceGame = {}
RaceGame.runs = {} -- [uid] = { id, seed, at(연 때 — clock) }
RaceGame.board = {} -- 이 서버의 오늘 기록(Race.boardAdd)
RaceGame.SLACK = 3 -- 진짜 시간보다 이만큼(초)은 더 달린 것으로 받는다(화면의 시계 · 보내는 데 걸린 시간)
local nextId = 0

-- deps = {
--   open(s) = 그 계정의 시계로 열렸나 · at(s) = 그 계정의 지금(초 — 날짜 · 보상) · canRun(s) = 지금 달릴 수 있는 곳 · 몸인가(마을 · 살아 있음) ·
--   clock() = 초(판의 시간) · rng() = 0 ~ 1 · give(s, 눈꽃) = 다 들어갔나 · title(s, 칭호) · saveSoon(s) · name(s) = 기록판의 이름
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

-- 레이스 창의 판: { on, running, today(오늘 보상을 받은 판), daily, best(가장 높은 점수), f(달린 판), board = { { name, score } … } }
function RaceGame.view(s, deps)
	local wn = s.acct and s.acct.wn
	local at = deps.at(s)
	local rc = if wn then Race.rec(wn) else { f = 0, s = 0 }
	local board = {}
	for _, e in RaceGame.board do
		if e.day == Race.day(at) then
			table.insert(board, { name = e.name, score = e.score })
		end
	end
	return {
		on = deps.open(s),
		running = RaceGame.runs[uidOf(s)] ~= nil,
		today = if wn then Race.today(wn, at) else 0,
		daily = D.reward.daily,
		best = rc.s,
		f = rc.f,
		board = board,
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
	nextId += 1
	local run = { id = nextId, seed = Race.seed(math.floor(rng(deps) * 2147483646)), at = clock(deps) }
	RaceGame.runs[uidOf(s)] = run -- (달리던 판이 있었으면 그것은 버린다 — 「한 번 더」)
	return { ok = true, id = run.id, seed = run.seed }
end

-- 판을 끝낸다(a = { id, n, log }) → { ok, res = { score, m, flakes, boxes, why, coin, cut(까닭), best, newBest, today, daily, board(기록판의 자리), titles } }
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
	local place = nil
	if why ~= "short" then
		place = Race.boardAdd(RaceGame.board, deps.name(s), res.score, at)
	end
	s.dirty = true
	deps.saveSoon(s)
	res.coin = coin
	res.cut = why or false
	res.best = Race.rec(wn).s
	res.newBest = why ~= "short" and res.score > before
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
