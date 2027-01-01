-- 민속놀이의 서버(2026-12-23 S846 「설날 대축제」 · 공방 js/lune/design/seol.js) — 제기차기 · 연날리기 · 투호의 판 · 엽전 · 칭호 · 전체 순위 · 윷놀이의 엽전.
--  사용자: "1~2월 오로라 이벤트로 되어있는거 설날대축제로 바꾸고 이벤트 풍성하게 겨울이벤트처럼 만들어 미니게임도 만들고 윷놀이같은거나 민속놀이들"
--  눈길 질주(raceGame.luau)와 같은 틀: "start" = 서버가 씨앗을 준다 → 화면이 셈하며 누른 때를 적는다 → "end" = 같은 씨앗 · 같은 기록으로 서버가 처음부터 다시 셈해 점수를 정한다
--   (화면이 점수를 보내지 않는다 · 보낸 셈 수는 판을 연 뒤 흐른 진짜 시간을 넘지 못한다 — 빨리 감은 기록은 받지 않는다).
--  셈 = shared/lune/sim/folk.luau · 화면 = client/lune/folkView.luau · 창 = 「설날 대축제」 창의 「놀이」 탭(client ui/folkTab.luau). eventOps.luau가 부른다(「Folk」 요청 · 윷놀이가 끝날 때 yutDone).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Folk = require(lune.sim.folk)
local Winter = require(lune.sim.winter)
local Format = require(lune.ui.format)
local D = Folk.DATA
local W = D.words

local FolkGame = {}
FolkGame.runs = {} -- [uid] = { id, game, seed, at(연 때 — clock) }
FolkGame.top = {} -- [놀이] = { at(clock), rows = { { uid, score } … } } — 읽어 둔 전체 순위(모든 서버 — 축제 동안 계정마다 가장 높은 점수)
FolkGame.mine = {} -- [놀이] = { [uid] = 이 서버에서 올린 점수 }(저장소의 읽기는 몇 초 늦을 수 있다)
FolkGame.names = {} -- [uid] = { name, at }
FolkGame.SLACK = 3 -- 진짜 시간보다 이만큼(초)은 더 논 것으로 받는다
FolkGame.SAME = 12 -- 판을 연 지 이만큼(초) 안에 끝내지 않고 또 열면 같은 판(화면이 기다리는 10초보다 길게)
local nextId = 0

-- deps = { at(s) = 그 계정의 지금 · canRun(s) = 지금 놀 수 있는 곳 · 몸인가(마을) · clock() · rng() · give(s, 엽전) = 다 들어갔나 · title(s, 칭호) · saveSoon(s) · name(s) ·
--   journey(s, 새로 다 한 미션들) · together(n) = 모두 함께 달집 · rankRaise(놀이, uid, 점수, 이름) · rankTop(놀이, n) · rankName(uid) }
local function clock(deps): number
	return if deps.clock then deps.clock() else os.clock()
end
local function uidOf(s): number
	return s.player.UserId
end
local function open(s, deps): boolean
	return s.acct ~= nil and s.acct.wn ~= nil and Folk.on(deps.at(s))
end
FolkGame.open = open

-- 읽어 둔 줄에 내 점수를 넣는다(내 줄은 하나 · 낮아지지 않는다) → 내 자리(top줄 밖이면 nil)
local function put(rows, uid: number, score: number): number?
	for i = #rows, 1, -1 do
		if rows[i].uid == uid then
			score = math.max(score, rows[i].score)
			table.remove(rows, i)
		end
	end
	local at = #rows + 1
	for i, e in rows do
		if score > e.score then
			at = i
			break
		end
	end
	table.insert(rows, at, { uid = uid, score = score })
	while #rows > D.rank.top do
		table.remove(rows)
	end
	return if at <= D.rank.top then at else nil
end
local function topRows(game: string, deps)
	local t = FolkGame.top[game]
	local now = clock(deps)
	if (t and now - t.at < D.rank.refresh) or not deps.rankTop then
		return if t then t.rows else {}
	end
	local ok, got = deps.rankTop(game, D.rank.top)
	if not ok or typeof(got) ~= "table" then
		if t then
			t.at = now - D.rank.refresh + 10 -- (못 읽었다 — 있던 것을 보이고 10초 뒤에 다시)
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
	for uid, score in FolkGame.mine[game] or {} do
		put(rows, uid, score)
	end
	FolkGame.top[game] = { at = now, rows = rows }
	return rows
end
local function nameOf(uid: number, deps): string
	local n = FolkGame.names[uid]
	if n and clock(deps) - n.at < D.rank.nameKeep then
		return n.name
	end
	local got = if deps.rankName then deps.rankName(uid) else nil
	local name = if typeof(got) == "string" and got ~= "" then got elseif n then n.name else "?"
	FolkGame.names[uid] = { name = name, at = clock(deps) }
	return name
end
local function raise(s, game: string, score: number, deps): number?
	if (s.acct.wn.shift or 0) ~= 0 then
		return nil -- (관리자의 「이벤트 미리 보기」로 논 점수는 진짜 순위에 올리지 않는다 — 2026-12-30 S921)
	end
	local uid = uidOf(s)
	local name = deps.name(s)
	FolkGame.mine[game] = FolkGame.mine[game] or {}
	FolkGame.mine[game][uid] = math.max(FolkGame.mine[game][uid] or 0, score)
	FolkGame.names[uid] = { name = name, at = clock(deps) }
	if deps.rankRaise then
		deps.rankRaise(game, uid, score, name)
	end
	local rows = topRows(game, deps)
	if deps.rankTop and not FolkGame.top[game] then
		return nil -- (순위를 한 번도 읽지 못했다 — 빈 표에 넣어 「1등」이라고 하지 않는다: 2026-12-30 S921)
	end
	return put(rows, uid, score)
end

-- 「놀이」 탭의 판: { on, mul(이번 주 엽전의 배수), games = { [놀이] = { today, daily, best, f(논 판) } }, board = { game, rows = { { name, score } … }, place } (game을 고른 것만) }
function FolkGame.view(s, game: any, deps)
	local wn = s.acct and s.acct.wn
	local at = deps.at(s)
	local out = { on = open(s, deps), mul = Winter.More.yeopMul(at), games = {} }
	if not wn then
		return out
	end
	local r = Folk.rec(wn)
	for _, id in Folk.IDS do
		out.games[id] = { today = Folk.today(wn, id, at), daily = Folk.daily(id), best = r.s[id] or 0, f = r.f[id] or 0 }
	end
	if typeof(game) == "string" and Folk.DEF[game] then
		local rows = topRows(game, deps)
		local list = {}
		for i = 1, math.min(D.board, #rows) do
			table.insert(list, { name = nameOf(rows[i].uid, deps), score = rows[i].score })
		end
		local place = nil
		for i, e in rows do
			if e.uid == uidOf(s) then
				place = i
			end
		end
		out.board = { game = game, rows = list, place = place or false, top = D.rank.top }
	end
	return out
end

-- 한 판을 놀았다: 주간 미션 · 패스 · 여정 · 달집(paid = 엽전을 받은 판 — 달집은 그것만 센다)
local function played(s, game: string, paid: boolean, deps)
	local wn = s.acct.wn
	local at = deps.at(s)
	Winter.count(wn, "folk", 1, at)
	if game == "yut" then
		Winter.More.count(wn.mo, "yut", 1, at)
		Winter.sum(wn, "yut", 1, at) -- 설날 여정(2026-12-30 S916)
	end
	local total = 0
	for _, n in Folk.rec(wn).f do
		total += n
	end
	local done = Winter.journeyMark(wn, "folk", game, nil, nil, nil, at)
	for _, m in Winter.journeyMark(wn, "folkn", nil, nil, total - 1, total, at) do
		table.insert(done, m)
	end
	if deps.journey then
		deps.journey(s, done)
	end
	if paid and deps.together then
		deps.together(1)
	end
end

local function start(s, game: any, deps)
	if not open(s, deps) then
		return { ok = false, msg = W.off }
	elseif typeof(game) ~= "string" or not Folk.DEF[game] then
		return { ok = false, msg = W.lost }
	elseif not deps.canRun(s) then
		return { ok = false, msg = W.town }
	end
	-- 방금 연 판(아직 끝내지 않은 같은 놀이)이면 그 판을 다시 준다(2027-01-02 S945): 대답이 늦어 두 번 물은 것이다 — 새로 열면 화면이 노는 판과 서버가 기억하는 판이 어긋나 기록이 버려졌다
	local open0 = FolkGame.runs[uidOf(s)]
	if open0 and open0.game == game and clock(deps) - open0.at < FolkGame.SAME then
		return { ok = true, id = open0.id, game = game, seed = open0.seed }
	end
	nextId += 1
	local r = if deps.rng then deps.rng() else math.random()
	local run = { id = nextId, game = game, seed = Folk.seed(math.floor(r * 2147483646)), at = clock(deps) }
	FolkGame.runs[uidOf(s)] = run -- (놀던 판이 있었으면 그것은 버린다 — 「한 번 더」)
	return { ok = true, id = run.id, game = game, seed = run.seed }
end

-- 판을 끝낸다(a = { id, n, log }) → { ok, res = { game, score, why, coin, cut, best, newBest, today, daily, board } }
local function finish(s, a, deps)
	local uid = uidOf(s)
	local run = FolkGame.runs[uid]
	FolkGame.runs[uid] = nil
	if typeof(a) ~= "table" or not run or a.id ~= run.id or not Folk.valid(run.game, a.log, a.n) then
		return { ok = false, msg = W.lost }
	end
	if a.n > (clock(deps) - run.at - D.ready + FolkGame.SLACK) * Folk.HZ then
		return { ok = false, msg = W.lost } -- (진짜로 흐른 시간보다 긴 판 — 빨리 감기)
	end
	local wn = s.acct and s.acct.wn
	if not wn then
		return { ok = false, msg = W.lost }
	end
	local game = run.game
	local st = Folk.run(game, run.seed, a.log, a.n)
	local res = Folk.result(st)
	local at = deps.at(s)
	local before = Folk.rec(wn).s[game] or 0
	local coin, titles, why = Folk.reward(wn, game, res, at, Winter.More.yeopMul(at))
	if why ~= "short" then
		played(s, game, coin > 0, deps)
	end
	if coin > 0 and not deps.give(s, coin) then
		Folk.undo(wn, game)
		coin, why = 0, "full"
	end
	for _, id in titles do
		deps.title(s, id)
	end
	s.dirty = true
	deps.saveSoon(s)
	local newBest = why ~= "short" and res.score > before
	-- (순위판이 새로 바뀐 놀이 — def.board: 옛 규칙의 최고 기록에 막혀 새 판에 못 오르지 않게, 이 서버에서 올린 것보다 높으면 올린다. 판은 높은 점수만 남긴다 — 2026-12-31 S927)
	local fresh = Folk.DEF[game].board ~= nil and why ~= "short" and res.score > ((FolkGame.mine[game] or {})[uid] or 0)
	local place = if newBest or fresh then raise(s, game, res.score, deps) else nil
	return { ok = true, res = {
		game = game, score = res.score, why = res.why, coin = coin, cut = why or false, best = Folk.rec(wn).s[game] or 0, newBest = newBest,
		today = Folk.today(wn, game, at), daily = Folk.daily(game), board = place or false,
	} }
end

-- 윷놀이를 끝까지 두었다(yutGame.luau가 그 판의 사람마다 부른다): 둔 사람 모두 같은 엽전(이기고 지는 것으로 가르지 않는다) → 알림 글(축제가 아니면 nil)
function FolkGame.yutDone(s, humans: number, deps): string?
	if not open(s, deps) then
		return nil
	end
	local wn, at = s.acct.wn, deps.at(s)
	local coin, why = Folk.yutReward(wn, humans, at, Winter.More.yeopMul(at))
	played(s, "yut", coin > 0, deps)
	if coin > 0 and not deps.give(s, coin) then
		Folk.undo(wn, "yut")
		coin, why = 0, "full"
	end
	s.dirty = true
	deps.saveSoon(s)
	return if coin > 0 then Format.fill(W.yutGot, { n = coin }) elseif why == "full" then W.full else W.yutCap
end

function FolkGame.on(s, action: string, a: any, deps)
	if action == "view" then
		return { ok = true, view = FolkGame.view(s, a, deps) }
	elseif action == "start" then
		local r = start(s, a, deps)
		r.view = FolkGame.view(s, a, deps)
		return r
	elseif action == "end" then
		local run = FolkGame.runs[uidOf(s)]
		local r = finish(s, a, deps)
		r.view = FolkGame.view(s, run and run.game, deps)
		return r
	end
	return nil
end

-- 게임을 껐다: 놀던 판은 버린다
function FolkGame.left(s)
	if s and s.player then
		FolkGame.runs[uidOf(s)] = nil
	end
end

return FolkGame
