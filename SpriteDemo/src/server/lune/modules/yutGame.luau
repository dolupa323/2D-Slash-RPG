-- 윷놀이의 서버(2026-12-07 S670 사용자: "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로").
--  규칙 · 셈 = shared/lune/sim/yut.luau · 수 = 공방 design/yut.js(data/yut.generated) · 창 = client ui/yutWindow.luau.
--  world.luau가 부른다: 「Yut」 요청(YutGame.on) · 0.2초마다(YutGame.step) · 나갈 때(YutGame.left).
--  판(한 서버 안 · 저장하지 않는다): YutGame.tables[번호] = {
--    id · host = 판을 연 사람의 UserId · seats = { { uid(컴퓨터 0), name, bot, cls } } · phase = "wait" | "play" | "end" · st = 규칙의 판(Yut.new) ·
--    due = 지금 차례가 끝나는 때(사람 — 넘기면 컴퓨터가 대신 둔다) · botAt = 컴퓨터가 둘 때 · closeAt = 끝난 판이 닫히는 때 · humans = 시작할 때의 사람 수 · ev = 마지막 일 · seq = 보낸 차례 수 ·
--    counted = 센 판인가 · wins = [자리] 끝까지 둔 사람의 이긴 판 수(끝난 판)
--  }
--  보상(제가 정한 것 — 게임 돈 · 아이템은 걸지 않는다 · 2026-12-23 S846부터 「설날 대축제」 동안 끝까지 둔 사람 모두에게 같은 엽전): 사람 둘 이상으로 시작해 끝까지 자리를 지킨 사람의 1등만 계정의 「이긴 판」(acct.yut.w)으로 센다 → 칭호(D.titles의 wins).
--   끝까지 둔 판 수(acct.yut.p)도 센다(사람 둘 이상인 판).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Yut = require(lune.sim.yut)
-- 「달의 힘」(2026-12-30 S920): 시작할 때 저마다 윷의 힘 · 말의 힘 하나씩 — 「power」 요청(a = 힘 · b = { mine, foe, at, spot }) · 남이 아직 쓰지 않은 힘은 "?"로 보낸다(viewOf의 uid)
local D = Yut.D

local YutGame = {}
YutGame.tables = {}
YutGame.at = {} -- [UserId] = 앉은 판의 번호
local nextId = 0

local W = D.words

-- deps = { session(uid) = 그 사람의 세션 · fire(이름, player, …) · title(세션, 칭호) · saveSoon(세션) · clock() = 초 · rng() = 0 ~ 1 }
local function clock(deps): number
	return if deps.clock then deps.clock() else os.clock()
end
local function rng(deps): number
	return if deps.rng then deps.rng() else math.random()
end

local function humansOf(t): number
	local n = 0
	for _, s in t.seats do
		if not s.bot then
			n += 1
		end
	end
	return n
end

-- 목록에 보일 한 줄
local function brief(t)
	local names = {}
	for _, s in t.seats do
		table.insert(names, if s.bot then W.computer else s.name)
	end
	local hostName = ""
	for _, s in t.seats do
		if s.uid == t.host then
			hostName = s.name
		end
	end
	return { id = t.id, host = hostName, n = #t.seats, max = D.seats, phase = t.phase, names = names }
end

-- 그 판을 보는 사람들에게 보낼 것
local function viewOf(t, now: number, uid: number?)
	local seats = {}
	local my = nil
	for i, s in t.seats do
		if s.uid == uid and not s.bot then
			my = i
		end
		seats[i] = { uid = s.uid, name = s.name, bot = s.bot, cls = s.cls, gone = if t.st then t.st.seats[i].gone else false }
	end
	return {
		id = t.id,
		host = t.host,
		phase = t.phase,
		seats = seats,
		st = if t.st then Yut.view(t.st, my) else nil,
		left = if t.phase == "play" and t.due then math.max(0, t.due - now) else nil,
		close = if t.phase == "end" and t.closeAt then math.max(0, t.closeAt - now) else nil,
		ev = t.ev,
		seq = t.seq,
		counted = t.counted,
		wins = t.wins,
	}
end

-- 판에 앉은 사람들에게 지금의 판을 보낸다
local function push(t, deps)
	t.seq = (t.seq or 0) + 1
	local now = clock(deps)
	t.idleAt = if t.phase == "wait" then now + D.waitStay else nil -- (기다리는 판: 아무 일이 없으면 이때 닫힌다 — 2026-12-30 S921)
	for _, s in t.seats do
		if not s.bot and YutGame.at[s.uid] == t.id then
			local sess = deps.session(s.uid)
			if sess then
				deps.fire("YutState", sess.player, viewOf(t, now, s.uid)) -- (사람마다 — 남의 「달의 힘」은 감춘다)
			end
		end
	end
end
YutGame.push = push

local function close(t, deps)
	for _, s in t.seats do
		if not s.bot and YutGame.at[s.uid] == t.id then
			YutGame.at[s.uid] = nil
			local sess = deps.session(s.uid)
			if sess then
				deps.fire("YutState", sess.player, { id = t.id, phase = "closed" })
			end
		end
	end
	YutGame.tables[t.id] = nil
end

-- 화면이 움직임을 보여 줄 초(윷가락이 굴러 멈추기 · 말이 밭을 건너기)
local function showTime(ev): number
	if not ev then
		return 0
	end
	if ev.kind == "throw" then
		return D.throwShow + (D.resultShow or 0) -- (멈춘 결과를 보여 주는 동안도 — 2026-12-31 S927: 전에는 그만큼 내 시간이 먼저 줄었다)
	elseif ev.kind == "move" then
		return D.stepSec * #(ev.path or {}) + 0.2
	elseif ev.kind == "power" then
		return D.powerShow
	end
	return 0 -- (시작 · 나감 — 화면에 움직임이 없다)
end

-- 다음 차례의 때를 정한다
local function arm(t, deps)
	if t.phase ~= "play" then
		return
	end
	local now = clock(deps)
	local st = t.st
	local seat = Yut.current(st)
	local wait = showTime(t.ev)
	if st.seats[seat].bot then
		t.botAt, t.due = now + wait + D.botSec, nil
	else
		t.botAt = nil
		t.due = now + wait + (if st.phase == "throw" then D.throwSec else D.moveSec)
	end
end

-- 한 판이 끝났다: 센다 · 칭호
local function finish(t, deps)
	t.phase = "end"
	t.closeAt = clock(deps) + D.endStay
	t.counted = t.humans >= 2
	-- 「설날 대축제」의 엽전(2026-12-23 S846): 끝까지 앉아 있던 사람 모두에게 같은 값(이기고 지는 것으로 가르지 않는다 — server folkGame.luau yutDone)
	--  (2026-12-30 S921: 캐릭터 고르기에 가 있어 캐릭터가 없는 사람은 건너뛴다 · 한 사람의 오류가 나머지 사람의 보상과 「끝」을 막지 않는다)
	if deps.done then
		for i, s in t.seats do
			local sess = if not s.bot and not t.st.seats[i].gone then deps.session(s.uid) else nil
			if sess and sess.acct and sess.hero then
				local ok, err = pcall(deps.done, sess, t.humans)
				if not ok then
					warn("[lune] 윷놀이의 엽전을 주지 못했다: " .. tostring(err))
				end
			end
		end
	end
	if not t.counted then
		return
	end
	local st = t.st
	t.wins = table.create(#t.seats, false) -- [자리] = 그 사람의 이긴 판 수(끝난 판의 창에 「이긴 판 n」 · 세지 않은 자리 = false — 빈칸 없는 배열로 보낸다)
	for i, s in t.seats do
		if not s.bot and not st.seats[i].gone then
			local sess = deps.session(s.uid)
			if sess and sess.acct and sess.hero then
				local y = sess.acct.yut or { w = 0, p = 0 }
				sess.acct.yut = y
				y.p = (y.p or 0) + 1
				if st.winner == i then
					y.w = (y.w or 0) + 1
					for _, q in D.titles do
						if y.w >= q.wins and deps.title then
							deps.title(sess, q.id)
						end
					end
				end
				t.wins[i] = y.w or 0
				if deps.saveSoon then
					deps.saveSoon(sess)
				end
			end
		end
	end
end

-- 한 수(던지기 · 옮기기)를 판에 넣는다 — 사람이 누른 것 · 컴퓨터 · 시간이 넘은 사람 모두 이리로
local function act(t, deps, kind: string, ri: any, from: any, late: boolean?): boolean -- (late = 시간이 넘어 대신 둔 것 · kind "power" = 「달의 힘」: ri = 힘 · from = 고른 것)
	local st = t.st
	if not st or t.phase ~= "play" then
		return false
	end
	local seat = Yut.current(st)
	if kind == "throw" then
		if st.phase ~= "throw" then
			return false
		end
		local sticks, res = Yut.roll(function()
			return rng(deps)
		end, st.mod)
		local ev = Yut.throw(st, sticks, res)
		if not ev then
			return false
		end
		t.ev = { kind = "throw", seat = seat, sticks = sticks, result = ev.result, again = ev.again, lost = ev.lost, passed = ev.passed, double = ev.double, saved = ev.saved, n = (t.ev and t.ev.n or 0) + 1 }
	elseif kind == "move" then
		if st.phase ~= "move" or type(ri) ~= "number" then
			return false
		end
		local ev = Yut.move(st, ri, from)
		if not ev then
			return false
		end
		t.ev = {
			kind = "move",
			seat = seat,
			result = ev.result,
			from = ev.from,
			to = ev.to,
			path = ev.path,
			n = (t.ev and t.ev.n or 0) + 1,
			catch = ev.catch,
			out = ev.out,
			again = ev.again,
			win = ev.win,
			lost = ev.lost,
			passed = ev.passed,
			stack = #ev.ks,
			mark = ev.mark, -- 「달빛 문」 "gate" · 「폭죽 함정」 "bomb"에 섰다
		}
		if ev.win then
			finish(t, deps)
		end
	elseif kind == "power" then
		if type(ri) ~= "string" then
			return false
		end
		local ev = Yut.power(st, seat, ri, from, function()
			return rng(deps)
		end)
		if not ev then
			return false
		end
		ev.n = (t.ev and t.ev.n or 0) + 1
		t.ev = ev
	else
		return false
	end
	t.ev.auto = if late then true else nil -- (화면이 「시간이 지나 대신 두었습니다」를 적는다 — 2026-12-31 S927)
	arm(t, deps)
	push(t, deps)
	return true
end

-- 컴퓨터(또는 시간이 넘은 사람)의 한 수
local function auto(t, deps): boolean
	local st = t.st
	local late = not st.seats[Yut.current(st)].bot
	if st.phase == "throw" then
		if st.seats[Yut.current(st)].bot then -- (컴퓨터만 — 시간이 넘은 사람의 힘은 대신 쓰지 않는다)
			local id, tar = Yut.botPower(st, function()
				return rng(deps)
			end)
			if id and act(t, deps, "power", id, tar) then
				return true
			end
		end
		return act(t, deps, "throw", nil, nil, late)
	end
	local ri, from = Yut.bot(st)
	if ri then
		return act(t, deps, "move", ri, from, late)
	end
	return false
end

-- 판에서 일어난다(기다리는 판 = 자리를 비운다 · 두는 판 = 컴퓨터가 이어서 둔다)
local function stand(uid: number, deps)
	local id = YutGame.at[uid]
	if not id then
		return
	end
	YutGame.at[uid] = nil
	local t = YutGame.tables[id]
	if not t then
		return
	end
	if t.phase == "wait" then
		for i, s in t.seats do
			if s.uid == uid and not s.bot then
				table.remove(t.seats, i)
				break
			end
		end
		if humansOf(t) == 0 then
			YutGame.tables[id] = nil
			return
		end
		if t.host == uid then
			for _, s in t.seats do
				if not s.bot then
					t.host = s.uid
					break
				end
			end
		end
		push(t, deps)
	elseif t.phase == "play" then
		local name = ""
		for i, s in t.seats do
			if s.uid == uid and not s.bot then
				Yut.leave(t.st, i)
				name = s.name
			end
		end
		local anyone = false
		for _, s in t.seats do
			if not s.bot and YutGame.at[s.uid] == t.id then
				anyone = true
			end
		end
		if not anyone then
			YutGame.tables[id] = nil -- 사람이 다 일어났다 = 판을 닫는다
			return
		end
		t.ev = { kind = "leave", name = name, n = (t.ev and t.ev.n or 0) + 1 }
		arm(t, deps)
		push(t, deps)
	end
end

-- 열린 판 목록(기다리는 판이 먼저)
function YutGame.list()
	local out = {}
	for _, t in YutGame.tables do
		table.insert(out, brief(t))
	end
	table.sort(out, function(a, b)
		if (a.phase == "wait") ~= (b.phase == "wait") then
			return a.phase == "wait"
		end
		return a.id < b.id
	end)
	return out
end

-- 「Yut」 요청: action = "list" | "make" | "join"(a = 판) | "leave" | "bot" | "botOut" | "start" | "throw" | "move"(a = 나온 윷의 몇째 · b = 밭 | "new") | "power"(a = 힘 · b = 고른 것)
--  돌려주는 것 = { ok, msg = 알릴 글, list = 열린 판들, view = 내 판 }
function YutGame.on(s, action: any, a: any, b: any, deps)
	local uid = s.player.UserId
	local reply = { ok = true }
	local function done()
		reply.list = YutGame.list()
		local id = YutGame.at[uid]
		local t = id and YutGame.tables[id]
		reply.view = if t then viewOf(t, clock(deps), uid) else nil
		return reply
	end
	local function no(msg: string)
		reply.ok, reply.msg = false, msg
		return done()
	end
	local mine = YutGame.at[uid] and YutGame.tables[YutGame.at[uid]]
	if mine == nil and YutGame.at[uid] then
		YutGame.at[uid] = nil -- (닫힌 판의 남은 표)
	end
	local cls = s.hero and s.hero.class or nil
	local name = if s.name and s.name ~= "" then s.name else s.player.Name
	if action == "list" then
		return done()
	elseif action == "make" then
		if mine then
			return no(W.busy)
		end
		local n = 0
		for _ in YutGame.tables do
			n += 1
		end
		if n >= D.maxTables then
			return no(W.tooMany)
		end
		nextId += 1
		local t = { id = nextId, host = uid, seats = { { uid = uid, name = name, bot = false, cls = cls } }, phase = "wait", humans = 0, seq = 0 }
		YutGame.tables[t.id] = t
		YutGame.at[uid] = t.id
		push(t, deps)
		return done()
	elseif action == "join" then
		if mine then
			return no(W.busy)
		end
		local t = YutGame.tables[tonumber(a) or -1]
		if not t or t.phase ~= "wait" then
			return no(W.gone)
		end
		if #t.seats >= D.seats then
			return no(W.full)
		end
		table.insert(t.seats, { uid = uid, name = name, bot = false, cls = cls })
		YutGame.at[uid] = t.id
		push(t, deps)
		return done()
	elseif action == "leave" then
		stand(uid, deps)
		return done()
	end
	local t = mine
	if not t then
		return no(W.gone)
	end
	if action == "bot" or action == "botOut" or action == "start" then
		if t.host ~= uid or t.phase ~= "wait" then
			return no(W.gone)
		end
		if action == "bot" then
			if #t.seats >= D.seats then
				return no(W.full)
			end
			local k = 0
			for _, q in t.seats do
				if q.bot then
					k += 1
				end
			end
			table.insert(t.seats, { uid = 0, name = W.computer .. " " .. (k + 1), bot = true })
		elseif action == "botOut" then
			for i = #t.seats, 1, -1 do
				if t.seats[i].bot then
					table.remove(t.seats, i)
					break
				end
			end
		else
			if #t.seats < D.minPlay then
				return no(W.needMore)
			end
			t.humans = humansOf(t)
			t.st = Yut.new(t.seats, function()
				return rng(deps)
			end)
			t.phase = "play"
			t.ev = { kind = "start", n = 1 }
			arm(t, deps)
		end
		push(t, deps)
		return done()
	elseif action == "throw" or action == "move" or action == "power" then
		if t.phase ~= "play" then
			return no(W.gone)
		end
		local seat = Yut.current(t.st)
		if t.seats[seat].uid ~= uid or t.st.seats[seat].bot then
			reply.ok = false -- (내 차례가 아니다 — 말없이)
			return done()
		end
		if action == "power" then
			local tar = {}
			if type(b) == "table" then
				for _, k in { "mine", "foe", "at", "spot" } do
					local v = b[k]
					if type(v) == "number" and v == v and v >= 0 and v < 100 then
						tar[k] = math.floor(v)
					end
				end
			end
			if type(a) ~= "string" or not act(t, deps, "power", a, tar) then
				reply.ok = false
			end
			return done()
		end
		local from = b
		if type(from) == "number" then
			from = math.floor(from)
		elseif from ~= "new" then
			from = nil
		end
		if not act(t, deps, action, if action == "move" then math.floor(tonumber(a) or 0) else nil, from) then
			reply.ok = false
		end
		return done()
	end
	return no(W.gone)
end

-- 0.2초마다: 컴퓨터의 수 · 시간이 넘은 사람 · 끝난 판 닫기
function YutGame.step(deps)
	local now = clock(deps)
	for _, t in YutGame.tables do
		if t.phase == "play" then
			if (t.botAt and now >= t.botAt) or (t.due and now >= t.due) then
				t.botAt, t.due = nil, nil
				if not auto(t, deps) then
					arm(t, deps) -- (둘 수가 없었다 — 판이 멈추지 않게 때를 다시 잡는다)
				end
			end
		elseif t.phase == "end" and t.closeAt and now >= t.closeAt then
			close(t, deps)
		elseif t.phase == "wait" and t.idleAt and now >= t.idleAt then
			close(t, deps) -- (판만 만들어 두고 잊은 것 — 전에는 방장이 게임을 끌 때까지 목록에 남아 한 서버의 아홉 판을 채웠다: 2026-12-30 S921)
		end
	end
end

-- 나간 사람(world.luau removePlayer · 캐릭터 고르기로 = leaveWorld — 2026-12-30 S921: 전에는 캐릭터 고르기로 나가면 자리에 그대로 남아, 그 판이 끝날 때 오류가 나 남은 사람도 엽전을 못 받았다)
function YutGame.left(s, deps)
	if s and s.player then
		local uid = s.player.UserId
		local id = YutGame.at[uid]
		stand(uid, deps)
		if id and deps.session(uid) then
			deps.fire("YutState", s.player, { id = id, phase = "closed" }) -- (아직 접속해 있다 — 화면도 그 판을 잊는다)
		end
	end
end

return YutGame
