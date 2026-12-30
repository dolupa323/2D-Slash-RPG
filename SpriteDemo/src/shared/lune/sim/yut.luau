-- 윷놀이의 규칙 · 셈(공방 js/lune/design/yut.js — 2026-12-07 S670).
--  사용자 2026-12-07: "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로".
--  화면을 모르는 셈 — 서버(server/lune/modules/yutGame.luau) · 창(client ui/yutWindow.luau) · 시험(247)이 같이 쓴다.
--  규칙(출처와 제가 정한 것은 design/yut.js의 머리글):
--   판 29밭(0 ~ 19 바깥 · 0 = 참먹이 · 20 ~ 24 모 → 찌모 안길 · 22 = 방 · 25 ~ 28 뒷모 → 참먹이 안길) · 한 사람 말 넷 · 도 1 ~ 모 5 · 빽도 = 뒤로 1.
--   윷 · 모 · 잡기 = 한 번 더 · 업기(제 말 위에 서면 함께 간다 · 잡히면 모두 처음으로) · 모 · 뒷모 · 방에 「정확히 서야」 꺾는다.
--   참먹이에 닿거나 지나면 난다 · 도 자리에서 빽도면 참먹이에 선다(다음에 무엇이 나와도 난다) · 판에 말이 없을 때의 빽도는 버린다.
--  판의 표 st = {
--    seats = { [자리] = { id = UserId(컴퓨터 0) · name · bot = 컴퓨터인가 · cls = 직업(말 그림) · gone = 판 도중에 일어났다 } } ·
--    pieces = { [자리] = { [1 ~ 넷] = { at = "home" | "board" | "done", route = 길(1 ~ 4), idx = 길의 몇째 밭(0부터), goal = 빽도로 참먹이에 섰다 } } } ·
--    order = 차례(자리 번호들) · turn = order의 몇째 · throws = 남은 던지기 · results = 나온 윷(1 ~ 5 · -1 = 빽도 — 아직 쓰지 않은 것) ·
--    phase = "throw" | "move" | "end" · winner = 이긴 자리 · ranks = 등수(자리 번호들) · turns = 지난 차례 수 ·
--    powers = { [자리] = { y = 윷의 힘 | nil, h = 말의 힘 | nil, yUsed, hUsed } } · fresh = 이 차례에 아직 던지지 않았다(힘은 이때만) · powered = 이 차례에 힘을 썼다 ·
--    mod = 이번 차례의 윷에 걸린 힘 { id, force = 꼭 나올 윷, either = 도 아니면 모, double, back, save } · saved = { [자리] = 아껴 둔 윷들 } · marks = { [밭] = { kind = "gate" | "bomb", seat } }
--  }
--  2026-12-30 S920 「달의 힘」(사용자 "윷놀이는 메이플 초능략윷놀이 참고하고 / 디자인도 참고해"): 시작할 때 저마다 윷의 힘 하나 · 말의 힘 하나(사람끼리 겹치지 않게 · 남은 쓰기 전까지 모른다) —
--   제 차례에 「던지기 전」 하나만 쓴다 · 한 판에 한 번씩. 이름 · 하는 일은 공방 design/yut.js powers(제가 정한 것). 나온 윷이 음수(-n) = 뒤로 n칸(참먹이까지만).
local D = require(script.Parent.Parent.data["yut.generated"])

local Yut = {}
Yut.D = D
Yut.BACKDO = -1

-- 길: 밭 번호의 줄(앞의 밭부터) — idx = 0부터 센 자리(spot = route[idx + 1]) · idx >= #route = 났다(참먹이에 닿거나 지났다)
Yut.ROUTES = {
	{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19 }, -- 1 바깥 한 바퀴
	{ 0, 1, 2, 3, 4, 5, 20, 21, 22, 23, 24, 15, 16, 17, 18, 19 }, -- 2 모에서 꺾어 방을 지나 찌모로
	{ 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 25, 26, 22, 27, 28 }, -- 3 뒷모에서 꺾어 방을 지나 참먹이로
	{ 0, 1, 2, 3, 4, 5, 20, 21, 22, 27, 28 }, -- 4 모에서 꺾어 방에 서서 참먹이로
}
local ROUTES = Yut.ROUTES

-- 그 길의 몇째에 있는 밭
function Yut.spotOf(route: number, idx: number): number
	return ROUTES[route][idx + 1] or 0
end

-- 길 r의 밭 spot의 자리(없으면 nil)
local function idxIn(r: number, spot: number): number?
	for i, s in ROUTES[r] do
		if s == spot then
			return i - 1
		end
	end
	return nil
end

-- 어느 밭에 「섰을 때」 그 말이 다음에 갈 길: 모(5)에 서면 2 · 뒷모(10)에 서면 3 · 방(22)에 서면 참먹이 쪽(3의 길이면 그대로 · 아니면 4) ·
--  바깥의 다른 밭은 바깥 길(1) — 단 찌모 뒤의 바깥(15 ~ 19)과 방 뒤의 안길(27 · 28)은 지금 길 그대로(앞으로 가는 길은 같고 빽도로 돌아가는 길만 다르다)
function Yut.settle(route: number, spot: number): (number, number)
	local r = route
	if spot == 5 or spot == 20 or spot == 21 or spot == 23 or spot == 24 then
		r = 2
	elseif spot == 10 or spot == 25 or spot == 26 then
		r = 3
	elseif spot == 22 then
		r = if route == 3 then 3 else 4
	elseif spot >= 15 and spot <= 19 then
		r = if route == 2 then 2 else 1
	elseif spot == 27 or spot == 28 then
		r = if route == 3 then 3 else 4
	else
		r = 1
	end
	return r, idxIn(r, spot) :: number
end

-- 새 판(자리 = { { id, name, bot, cls } … } · rng = 0 ~ 1의 수를 주는 함수 — 차례를 섞는다)
function Yut.new(seats, rng: () -> number)
	local st = { seats = {}, pieces = {}, order = {}, turn = 1, throws = 1, results = {}, phase = "throw", turns = 0, powers = {}, fresh = true, powered = false, mod = {}, saved = {}, marks = {} }
	for i, s in seats do
		st.seats[i] = { id = s.id or 0, name = s.name or "", bot = s.bot == true, cls = s.cls, gone = false }
		local ps = {}
		for k = 1, D.pieces do
			ps[k] = { at = "home", route = 1, idx = 0, goal = false }
		end
		st.pieces[i] = ps
		table.insert(st.order, i)
	end
	for i = #st.order, 2, -1 do -- 차례는 무작위(제가 정한 것)
		local j = math.clamp(math.floor(rng() * i) + 1, 1, i)
		st.order[i], st.order[j] = st.order[j], st.order[i]
	end
	-- 「달의 힘」: 윷의 힘 · 말의 힘을 하나씩(섞어서 앞에서부터 — 사람끼리 겹치지 않는다)
	if D.powers then
		for _, kind in { "y", "h" } do
			local ids = {}
			for _, p in D.powers[kind] do
				table.insert(ids, p.id)
			end
			for i = #ids, 2, -1 do
				local j = math.clamp(math.floor(rng() * i) + 1, 1, i)
				ids[i], ids[j] = ids[j], ids[i]
			end
			for seat = 1, #st.seats do
				st.powers[seat] = st.powers[seat] or {}
				st.powers[seat][kind] = ids[seat]
			end
		end
	end
	return st
end

-- 힘 하나의 표(공방 design/yut.js powers)
local POWER = {}
for kind, list in D.powers or {} do
	for _, p in list do
		POWER[p.id] = { id = p.id, kind = kind, name = p.name, line = p.line, need = p.need or {}, icon = p.icon }
	end
end
Yut.POWER = POWER

-- 지금 차례의 자리
function Yut.current(st): number
	return st.order[st.turn]
end

-- 그 결과가 나오게 놓인 윷가락(꼭 걸 · 꼭 윷 …)
local FORCE = { [1] = { false, true, false, false }, [2] = { false, true, true, false }, [3] = { false, true, true, true }, [4] = { true, true, true, true }, [5] = { false, false, false, false }, [-1] = { true, false, false, false } }

-- 윷가락 넷 던지기: flats = 평평한 면이 위로 온 가락(1번 가락 = 빽도 표시) → 결과(도 1 · 개 2 · 걸 3 · 윷 4 · 모 5(모두 엎어짐) · 빽도 -1)
--  mod = 이번 차례의 윷에 걸린 힘(st.mod): force = 꼭 그 윷 · either = 도 아니면 모(반반) — 첫 던지기에만
function Yut.roll(rng: () -> number, mod: any?): ({ boolean }, number)
	local want = mod and (mod.force or (if mod.either then (if rng() < 0.5 then 1 else 5) else nil))
	if want then
		return table.clone(FORCE[want]), want
	end
	local sticks, n = {}, 0
	for k = 1, 4 do
		sticks[k] = rng() < D.flat
		if sticks[k] then
			n += 1
		end
	end
	if n == 0 then
		return sticks, 5
	elseif n == 1 and sticks[1] and D.backdo then
		return sticks, Yut.BACKDO
	end
	return sticks, n
end

-- 결과의 이름(도 · 개 · 걸 · 윷 · 모 · 빽도)
function Yut.nameOf(result: number): string
	if result < Yut.BACKDO then -- (「거꾸로 걷기」 — 뒤로 n칸)
		return D.words.backs[-result - 1] or D.words.backdo
	end
	if result == Yut.BACKDO then
		return D.words.backdo
	end
	return D.words.results[result] or "?"
end

-- 그 자리의 말 가운데 판 위에서 같은 밭에 선 무리들: { [밭] = { 말 번호들 } }
local function stacks(st, seat: number)
	local out = {}
	for k, p in st.pieces[seat] do
		if p.at == "board" then
			local spot = Yut.spotOf(p.route, p.idx)
			out[spot] = out[spot] or {}
			table.insert(out[spot], k)
		end
	end
	return out
end
Yut.stacks = stacks

-- 그 밭에 선 남의 말들: { { seat, 말 번호들 } … }
local function others(st, seat: number, spot: number)
	local out = {}
	for s, ps in st.pieces do
		if s ~= seat then
			local ks = {}
			for k, p in ps do
				if p.at == "board" and Yut.spotOf(p.route, p.idx) == spot then
					table.insert(ks, k)
				end
			end
			if #ks > 0 then
				table.insert(out, { seat = s, ks = ks })
			end
		end
	end
	return out
end

-- 한 말(또는 무리의 앞 말)을 result만큼 옮긴 끝: (길, 자리, 지나간 밭들, 났는가)
--  p = { route, idx, at, goal } · 새 말(at = "home")은 참먹이(0)에서 출발
function Yut.step(p, result: number): (number, number, { number }, boolean)
	local route, idx = p.route, p.idx
	if p.at == "home" then
		route, idx = 1, 0
	end
	local path = {}
	if result < 0 then -- 빽도(-1) · 「거꾸로 걷기」(-n): 온 길을 되짚는다(참먹이까지만)
		if idx <= 0 then
			return route, idx, path, false -- (판 밖의 말 · 참먹이의 말은 빽도로 움직이지 않는다 — moves가 거른다)
		end
		for _ = 1, -result do
			idx -= 1
			table.insert(path, Yut.spotOf(route, idx))
			if idx <= 0 then
				break
			end
		end
		local r2, i2 = Yut.settle(route, Yut.spotOf(route, idx))
		return r2, i2, path, false
	end
	if p.at == "board" and p.goal then -- 빽도로 참먹이에 선 말: 무엇이 나와도 난다
		return route, #ROUTES[route], { 0 }, true
	end
	local last = #ROUTES[route]
	for _ = 1, result do
		idx += 1
		if idx >= last then
			table.insert(path, 0) -- 참먹이에 닿았다 = 났다(남는 칸은 버린다)
			return route, last, path, true
		end
		table.insert(path, Yut.spotOf(route, idx))
	end
	local r2, i2 = Yut.settle(route, Yut.spotOf(route, idx))
	return r2, i2, path, false
end

-- 그 자리가 나온 윷 하나(results의 ri째)로 둘 수 있는 수: { { from = 밭 | "new", ks = 옮기는 말들, to = 밭 | "goal", path, catch = { { seat, ks } } } … }
function Yut.moves(st, seat: number, ri: number)
	local result = st.results[ri]
	local out = {}
	if not result then
		return out
	end
	for spot, ks in stacks(st, seat) do
		local p = st.pieces[seat][ks[1]]
		if result < 0 and p.idx <= 0 then
			continue -- 참먹이에 선 말은 뒤로 가지 않는다(제가 정한 것)
		end
		local _r, i2, path, done = Yut.step(p, result)
		local r2 = _r
		local to = if done then "goal" else Yut.spotOf(r2, i2)
		table.insert(out, { from = spot, ks = ks, to = to, path = path, catch = if done then {} else others(st, seat, to :: number) })
	end
	if result > 0 then
		for k, p in st.pieces[seat] do
			if p.at == "home" then
				local r2, i2, path, done = Yut.step(p, result)
				local to = if done then "goal" else Yut.spotOf(r2, i2)
				table.insert(out, { from = "new", ks = { k }, to = to, path = path, catch = if done then {} else others(st, seat, to :: number) })
				break -- 새 말은 하나만 보인다(어느 말이든 같다)
			end
		end
	end
	table.sort(out, function(a, b)
		return tostring(a.from) < tostring(b.from)
	end)
	return out
end

-- 남은 윷 가운데 하나라도 둘 수 있는가
function Yut.canMove(st, seat: number): boolean
	for ri = 1, #st.results do
		if #Yut.moves(st, seat, ri) > 0 then
			return true
		end
	end
	return false
end

-- 다 난 말의 수
function Yut.doneCount(st, seat: number): number
	local n = 0
	for _, p in st.pieces[seat] do
		if p.at == "done" then
			n += 1
		end
	end
	return n
end

-- 참먹이까지 남은 밭의 합(집의 말 = 한 바퀴 20)
function Yut.remain(st, seat: number): number
	local n = 0
	for _, p in st.pieces[seat] do
		if p.at == "home" then
			n += #ROUTES[1]
		elseif p.at == "board" then
			n += if p.goal then 1 else #ROUTES[p.route] - p.idx
		end
	end
	return n
end

-- 등수: 다 난 말이 많은 사람 → 남은 밭이 적은 사람 → 차례가 앞인 사람
function Yut.rank(st): { number }
	local list = table.clone(st.order)
	local pos = {}
	for i, s in st.order do
		pos[s] = i
	end
	table.sort(list, function(a, b)
		if st.winner == a then
			return true
		elseif st.winner == b then
			return false
		end
		local da, db = Yut.doneCount(st, a), Yut.doneCount(st, b)
		if da ~= db then
			return da > db
		end
		local ra, rb = Yut.remain(st, a), Yut.remain(st, b)
		if ra ~= rb then
			return ra < rb
		end
		return pos[a] < pos[b]
	end)
	return list
end

-- 차례를 다음 사람에게
function Yut.nextTurn(st)
	st.turn = st.turn % #st.order + 1
	st.throws, st.results, st.phase = 1, {}, "throw"
	st.turns += 1
	st.fresh, st.powered, st.mod = true, false, {}
	local seat = st.order[st.turn]
	if st.saved and st.saved[seat] then -- 「아껴 두기」로 미룬 윷 — 이 차례에 함께 쓴다
		st.results, st.saved[seat] = st.saved[seat], nil
	end
end

-- 던질 것이 다 끝났을 때: 둘 수 있는 윷이 있으면 "move" · 없으면 남은 윷을 버리고 다음 차례. 돌려주는 것 = 버린 윷들
local function afterThrows(st): { number }
	local lost = {}
	if st.throws > 0 then
		st.phase = "throw"
		return lost
	end
	local seat = Yut.current(st)
	if st.mod and st.mod.save and #st.results > 0 then -- 「아껴 두기」: 나온 윷을 다음 제 차례로
		st.saved[seat] = st.results
		Yut.nextTurn(st)
		return lost
	end
	if #st.results > 0 and Yut.canMove(st, seat) then
		st.phase = "move"
		return lost
	end
	lost = st.results
	Yut.nextTurn(st)
	return lost
end

-- 던지기(서버가 굴린 결과를 넣는다): 돌려주는 것 = { seat, sticks, result, again = 한 번 더, lost = 버린 윷들 }
function Yut.throw(st, sticks: { boolean }, result: number)
	if st.phase ~= "throw" or st.throws <= 0 then
		return nil
	end
	local seat = Yut.current(st)
	local mod = st.mod or {}
	st.throws -= 1
	st.fresh = false
	local got = if mod.back and result > 0 then -result else result -- 「거꾸로 걷기」: 이 차례에 나온 윷은 모두 뒤로
	table.insert(st.results, got)
	local double = mod.double == true
	if double then -- 「두 번 걷기」: 처음 나온 윷을 하나 더
		table.insert(st.results, got)
	end
	mod.double, mod.force, mod.either = nil, nil, nil -- (첫 던지기에만)
	local again = result == 4 or result == 5
	if again then
		st.throws += 1
	end
	local turnWas = st.turns
	local save = mod.save == true
	local lost = afterThrows(st)
	local passed = st.turns ~= turnWas
	return { seat = seat, sticks = sticks, result = got, again = again, lost = lost, passed = passed, double = double or nil, saved = (save and passed) or nil }
end

-- 말 옮기기: ri = 쓸 윷(results의 몇째) · from = 밭 번호 | "new" → 돌려주는 것 = { seat, result, from, path, to, ks, catch = { { seat, n } }, out = 난 말 수, again = 잡아서 한 번 더, win, lost }
function Yut.move(st, ri: number, from: any)
	if st.phase ~= "move" then
		return nil
	end
	local seat = Yut.current(st)
	local pick
	for _, m in Yut.moves(st, seat, ri) do
		if m.from == from then
			pick = m
			break
		end
	end
	if not pick then
		return nil
	end
	local result = table.remove(st.results, ri)
	local lead = st.pieces[seat][pick.ks[1]]
	local r2, i2, _path, done = Yut.step(lead, result)
	local ev = { seat = seat, result = result, from = from, path = pick.path, to = pick.to, ks = pick.ks, catch = {}, out = 0, again = false }
	for _, k in pick.ks do
		local p = st.pieces[seat][k]
		if done then
			p.at, p.goal = "done", false
			ev.out += 1
		else
			p.at, p.route, p.idx = "board", r2, i2
			p.goal = result < 0 and i2 == 0
		end
	end
	if not done then
		local spot = pick.to :: number
		-- 그 밭에 이미 선 제 말 = 업는다(길 · 자리를 옮긴 말의 것으로 맞춘다)
		for _, p in st.pieces[seat] do
			if p.at == "board" and Yut.spotOf(p.route, p.idx) == spot then
				p.route, p.idx, p.goal = r2, i2, lead.goal
			end
		end
		-- 남의 말 = 잡는다(업힌 말도 모두 처음으로) · 한 번 더
		for _, o in pick.catch do
			for _, k in o.ks do
				local q = st.pieces[o.seat][k]
				q.at, q.route, q.idx, q.goal = "home", 1, 0, false
			end
			table.insert(ev.catch, { seat = o.seat, n = #o.ks })
		end
		if #ev.catch > 0 then
			st.throws += 1
			ev.again = true
		end
		-- 「달빛 문」 · 「폭죽 함정」이 놓인 밭에 섰다(누구의 말이든 · 한 번 쓰이면 사라진다)
		local mark = st.marks and st.marks[spot]
		if mark then
			st.marks[spot] = nil
			ev.mark = mark.kind
			for _, k in pick.ks do
				local p = st.pieces[seat][k]
				if mark.kind == "gate" then
					p.at, p.goal = "done", false
					ev.out += 1
				else
					p.at, p.route, p.idx, p.goal = "home", 1, 0, false
				end
			end
		end
	end
	if Yut.doneCount(st, seat) >= D.pieces then
		st.phase, st.winner = "end", seat
		st.ranks = Yut.rank(st)
		ev.win = true
		return ev
	end
	if #st.results == 0 and st.throws == 0 then
		Yut.nextTurn(st)
	else
		local turnWas = st.turns
		ev.lost = afterThrows(st)
		ev.passed = st.turns ~= turnWas
	end
	return ev
end

---------------------------------------------------------------- 「달의 힘」(2026-12-30 S920)
-- 그 자리의 말 한 무리(밭)가 간 칸
local function progress(st, seat: number, spot: number): (number, number)
	local n, best = 0, 0
	for _, p in st.pieces[seat] do
		if p.at == "board" and Yut.spotOf(p.route, p.idx) == spot then
			n += 1
			best = if p.goal then 20 else math.max(best, 20 - (#ROUTES[p.route] - p.idx))
		end
	end
	return best, n
end
-- 그 밭이 비었나(말 · 문 · 함정이 없다)
local function empty(st, spot: number): boolean
	if st.marks[spot] then
		return false
	end
	for _, ps in st.pieces do
		for _, p in ps do
			if p.at == "board" and Yut.spotOf(p.route, p.idx) == spot then
				return false
			end
		end
	end
	return true
end
-- 무리를 한 밭으로 옮긴다(길 · 자리)
local function put(st, seat: number, ks: { number }, route: number, idx: number)
	local r2, i2 = Yut.settle(route, Yut.spotOf(route, idx))
	for _, k in ks do
		local p = st.pieces[seat][k]
		p.at, p.route, p.idx, p.goal = "board", r2, i2, i2 == 0
	end
	-- 이미 거기 선 제 말과 하나로(길을 맞춘다)
	local spot = Yut.spotOf(r2, i2)
	for _, p in st.pieces[seat] do
		if p.at == "board" and Yut.spotOf(p.route, p.idx) == spot then
			p.route, p.idx, p.goal = r2, i2, i2 == 0
		end
	end
end
-- 「내 앞으로」: 내 말(spot) 앞 1 ~ 3칸 가운데 상대 말을 세울 수 있는 길의 자리들
local function ahead(st, seat: number, spot: number, foe: number, foeSpot: number)
	local ks = stacks(st, seat)[spot]
	local p = ks and st.pieces[seat][ks[1]]
	local out = {}
	if not p then
		return out
	end
	for d = 1, 3 do
		local idx = p.idx + d
		if idx < #ROUTES[p.route] then
			local s = Yut.spotOf(p.route, idx)
			if s ~= foeSpot and (empty(st, s) or (stacks(st, foe)[s] ~= nil and #others(st, foe, s) == 0)) then
				table.insert(out, { route = p.route, idx = idx })
			end
		end
	end
	return out
end
-- 「바짝 뒤로」: 상대 말(foeSpot)의 한 칸 뒤 — 비었거나 내 말만 선 밭이어야 한다
local function behind(st, seat: number, spot: number, foe: number, foeSpot: number)
	local ks = stacks(st, foe)[foeSpot]
	local q = ks and st.pieces[foe][ks[1]]
	if not q or q.idx < 2 then
		return nil
	end
	local s = Yut.spotOf(q.route, q.idx - 1)
	if s == spot or not (empty(st, s) or (stacks(st, seat)[s] ~= nil and #others(st, seat, s) == 0)) then
		return nil
	end
	return { route = q.route, idx = q.idx - 1 }
end

-- 그 힘으로 고를 수 있는 것: { mine = { 밭들 }, foe = { { seat, spot } … }, spot = { 밭들 } } · 쓸 수 없으면 nil
--  mineAt = 이미 고른 내 말(다음에 고를 상대 말을 거른다)
function Yut.targets(st, seat: number, id: string, mineAt: number?)
	local def = POWER[id]
	if not def then
		return nil
	end
	local out = { mine = {}, foe = {}, spot = {} }
	local mineS, any = stacks(st, seat), false
	for spot in mineS do
		any = true
		table.insert(out.mine, spot)
	end
	table.sort(out.mine)
	for s in st.pieces do
		if s ~= seat then
			for spot in stacks(st, s) do
				table.insert(out.foe, { seat = s, spot = spot })
			end
		end
	end
	table.sort(out.foe, function(a, b)
		return a.seat * 100 + a.spot < b.seat * 100 + b.spot
	end)
	if id == "backdo" or id == "walkback" then -- 뒤로 갈 말이 있어야 한다
		for spot, ks in mineS do
			if st.pieces[seat][ks[1]].idx > 0 then
				return out
			end
		end
		return nil
	elseif id == "sendhome" then
		return if #out.foe > 0 then out else nil
	elseif id == "carry" then
		local home = false
		for _, p in st.pieces[seat] do
			home = home or p.at == "home"
		end
		return if any and home then out else nil
	elseif id == "swap" then
		return if any and #out.foe > 0 then out else nil
	elseif id == "pull" or id == "close" then
		-- 되는 짝만 남긴다
		local okMine, okFoe = {}, {}
		for _, m in out.mine do
			for _, f in out.foe do
				local good = if id == "pull" then #ahead(st, seat, m, f.seat, f.spot) > 0 else behind(st, seat, m, f.seat, f.spot) ~= nil
				if good then
					okMine[m] = true
					if mineAt == nil or mineAt == m then
						okFoe[f.seat * 100 + f.spot] = f
					end
				end
			end
		end
		out.mine, out.foe = {}, {}
		for m in okMine do
			table.insert(out.mine, m)
		end
		table.sort(out.mine)
		for _, f in okFoe do
			table.insert(out.foe, f)
		end
		table.sort(out.foe, function(a, b)
			return a.seat * 100 + a.spot < b.seat * 100 + b.spot
		end)
		return if #out.mine > 0 and #out.foe > 0 then out else nil
	elseif id == "shake" then
		return if any or #out.foe > 0 then out else nil
	elseif id == "gate" or id == "bomb" then
		for spot = 1, #D.spots - 1 do
			if empty(st, spot) then
				table.insert(out.spot, spot)
			end
		end
		return out
	end
	return out
end

-- 지금 그 힘을 쓸 수 있나(제 차례 · 던지기 전 · 이 차례에 아직 하나도 안 썼다 · 아직 있는 힘)
function Yut.canPower(st, seat: number, id: string): boolean
	local mine = st.powers[seat]
	if st.phase ~= "throw" or not st.fresh or st.powered or Yut.current(st) ~= seat or not mine then
		return false
	end
	if not ((mine.y == id and not mine.yUsed) or (mine.h == id and not mine.hUsed)) then
		return false
	end
	return Yut.targets(st, seat, id) ~= nil
end

-- 힘을 쓴다: t = { mine = 내 말의 밭, foe = 상대 자리, at = 상대 말의 밭, spot = 빈 밭 } → 일어난 일(ev) · 못 쓰면 nil
function Yut.power(st, seat: number, id: string, t: any, rng: () -> number)
	if not Yut.canPower(st, seat, id) then
		return nil
	end
	t = if type(t) == "table" then t else {}
	local def = POWER[id]
	local ev = { kind = "power", seat = seat, id = id }
	local mineS = stacks(st, seat)
	local need = {}
	for _, n in def.need do
		need[n] = true
	end
	local mks, fks
	if need.mine then
		mks = mineS[t.mine]
		if not mks then
			return nil
		end
	end
	if need.foe then
		if type(t.foe) ~= "number" or t.foe == seat or not st.pieces[t.foe] then
			return nil
		end
		fks = stacks(st, t.foe)[t.at]
		if not fks then
			return nil
		end
		ev.foe, ev.at, ev.n = t.foe, t.at, #fks
	end
	if need.mine then
		ev.mine = t.mine
	end
	if need.spot then
		if type(t.spot) ~= "number" or t.spot < 1 or t.spot >= #D.spots or t.spot % 1 ~= 0 or not empty(st, t.spot) then
			return nil
		end
		ev.spot = t.spot
	end
	if id == "dogae" then -- 도개의 걸음: 던지지 않고 도 · 개
		table.insert(st.results, 1)
		table.insert(st.results, 2)
		st.throws = 0
	elseif id == "geol" then
		st.mod = { id = id, force = 3 }
	elseif id == "backdo" then
		st.mod = { id = id, force = Yut.BACKDO }
	elseif id == "twice" then
		st.mod = { id = id, double = true }
	elseif id == "domo" then
		st.mod = { id = id, either = true }
	elseif id == "gold" then
		st.mod = { id = id, force = 4 }
	elseif id == "save" then
		st.mod = { id = id, save = true }
	elseif id == "walkback" then
		st.mod = { id = id, back = true }
	elseif id == "sendhome" then
		for _, k in fks do
			local q = st.pieces[t.foe][k]
			q.at, q.route, q.idx, q.goal = "home", 1, 0, false
		end
	elseif id == "carry" then
		local lead = st.pieces[seat][mks[1]]
		for _, p in st.pieces[seat] do
			if p.at == "home" then
				p.at, p.route, p.idx, p.goal = "board", lead.route, lead.idx, lead.goal
				break
			end
		end
	elseif id == "swap" then
		local a, b = st.pieces[seat][mks[1]], st.pieces[t.foe][fks[1]]
		local ar, ai, ag, br, bi, bg = a.route, a.idx, a.goal, b.route, b.idx, b.goal
		for _, k in mks do
			local p = st.pieces[seat][k]
			p.route, p.idx, p.goal = br, bi, bg
		end
		for _, k in fks do
			local p = st.pieces[t.foe][k]
			p.route, p.idx, p.goal = ar, ai, ag
		end
	elseif id == "pull" then
		local spots = ahead(st, seat, t.mine, t.foe, t.at)
		if #spots == 0 then
			return nil
		end
		local s = spots[math.clamp(math.floor(rng() * #spots) + 1, 1, #spots)]
		ev.to = Yut.spotOf(s.route, s.idx)
		put(st, t.foe, fks, s.route, s.idx)
	elseif id == "close" then
		local s = behind(st, seat, t.mine, t.foe, t.at)
		if not s then
			return nil
		end
		ev.to = Yut.spotOf(s.route, s.idx)
		put(st, seat, mks, s.route, s.idx)
	elseif id == "shake" then
		-- 판 위의 무리들을 저마다 다른 빈 밭으로(참먹이 · 문 · 함정이 있는 밭은 뺀다)
		local free = {}
		for spot = 1, #D.spots - 1 do
			if not st.marks[spot] then
				table.insert(free, spot)
			end
		end
		local groups = {}
		for s = 1, #st.seats do
			for spot, ks in stacks(st, s) do
				table.insert(groups, { seat = s, spot = spot, ks = ks })
			end
		end
		table.sort(groups, function(a, b)
			return a.seat * 100 + a.spot < b.seat * 100 + b.spot
		end)
		ev.moves = {}
		for _, g in groups do
			local i = math.clamp(math.floor(rng() * #free) + 1, 1, #free)
			g.to = table.remove(free, i)
		end
		for _, g in groups do
			local route = 1
			for r = 1, #ROUTES do
				if idxIn(r, g.to) then
					route = r
					break
				end
			end
			local r2, i2 = Yut.settle(route, g.to)
			for _, k in g.ks do
				local p = st.pieces[g.seat][k]
				p.route, p.idx, p.goal = r2, i2, false
			end
			table.insert(ev.moves, { seat = g.seat, from = g.spot, to = g.to, n = #g.ks })
		end
	elseif id == "gate" or id == "bomb" then
		st.marks[t.spot] = { kind = id, seat = seat }
	else
		return nil
	end
	local mine = st.powers[seat]
	if mine.y == id then
		mine.yUsed = true
	else
		mine.hUsed = true
	end
	st.powered = true
	if id == "dogae" then
		st.fresh = false
		local turnWas = st.turns
		ev.lost = afterThrows(st)
		ev.passed = st.turns ~= turnWas
	end
	return ev
end

-- 판 도중에 일어난 사람: 그 자리는 컴퓨터가 이어서 둔다
function Yut.leave(st, seat: number)
	local s = st.seats[seat]
	if s then
		s.gone, s.bot = true, true
	end
end

-- 남이 그 밭에 닿을 수 있는 셈(다음 한 번 던지기로 — 도 ~ 모 · 빽도의 셈을 더한다)
local CHANCE = nil
local function chance()
	if CHANCE then
		return CHANCE
	end
	local f = D.flat
	local function c(n)
		local k = 1
		for i = 1, n do
			k = k * (4 - i + 1) / i
		end
		return k * f ^ n * (1 - f) ^ (4 - n)
	end
	CHANCE = { [5] = c(0), [1] = c(1) * (if D.backdo then 0.75 else 1), [Yut.BACKDO] = if D.backdo then c(1) * 0.25 else 0, [2] = c(2), [3] = c(3), [4] = c(4) }
	return CHANCE
end
Yut.chance = chance

local function danger(st, seat: number, spot: number): number
	local risk = 0
	for s, ps in st.pieces do
		if s ~= seat then
			local seen = {}
			for _, p in ps do
				if p.at ~= "done" then
					local key = if p.at == "home" then "home" else tostring(Yut.spotOf(p.route, p.idx))
					if not seen[key] then
						seen[key] = true
						for result, pr in chance() do
							if pr > 0 and not (p.at == "home" and result < 0) then
								local r2, i2, _, done = Yut.step(p, result)
								if not done and Yut.spotOf(r2, i2) == spot and (p.at == "board" or result ~= Yut.BACKDO) then
									risk += pr
								end
							end
						end
					end
				end
			end
		end
	end
	return math.min(risk, 1)
end

-- 컴퓨터의 수: (ri, from) — 잡기 > 내기 > 지름길 밭(모 · 뒷모 · 방) > 업기 > 앞으로 · 잡힐 자리는 피한다(제가 정한 셈)
function Yut.bot(st): (number?, any)
	local seat = Yut.current(st)
	local best, bri, bfrom = -math.huge, nil, nil
	for ri, result in st.results do
		for _, m in Yut.moves(st, seat, ri) do
			local n = #m.ks
			local score = 0
			for _, c in m.catch do
				score += 100 * #c.ks
			end
			if m.to == "goal" then
				score += 70 * n
			else
				local spot = m.to :: number
				if spot == 5 or spot == 10 or spot == 22 then
					score += 25
				end
				local mark = st.marks and st.marks[spot]
				if mark then -- (달빛 문 = 난 것과 같다 · 폭죽 함정 = 처음으로)
					score += if mark.kind == "gate" then 75 * n else -90 * n
				end
				local mine = stacks(st, seat)[spot]
				if mine and m.from ~= spot then
					score += 12
				end
				score -= 60 * n * danger(st, seat, spot)
			end
			if result < 0 then
				score -= 8
			else
				score += result * 2
			end
			if m.from == "new" then
				score += 6
			end
			if score > best then
				best, bri, bfrom = score, ri, m.from
			end
		end
	end
	return bri, bfrom
end

-- 컴퓨터가 힘을 쓸까: (힘, 고른 것) — 좋은 때에만 · 아니면 nil(제가 정한 셈)
function Yut.botPower(st, rng: () -> number): (string?, any)
	local seat = Yut.current(st)
	local mine = st.powers and st.powers[seat]
	if not mine or st.phase ~= "throw" or not st.fresh or st.powered then
		return nil, nil
	end
	local best, bid, btar = 24, nil, nil -- (이만큼은 좋아야 쓴다)
	local function try(id, score, tar)
		if score > best and Yut.canPower(st, seat, id) then
			best, bid, btar = score, id, tar
		end
	end
	local foes, ours, foeSum, ourSum = {}, {}, 0, 0
	for s in st.pieces do
		for spot in stacks(st, s) do
			local far, n = progress(st, s, spot)
			local row = { seat = s, spot = spot, far = far, n = n }
			if s == seat then
				table.insert(ours, row)
				ourSum += far * n
			else
				table.insert(foes, row)
				foeSum += far * n
			end
		end
	end
	local late = math.min(20, st.turns * 1.2) -- (판이 길어지면 아끼지 않는다)
	local function luck(id)
		return rng() * 14 + late
	end
	for _, id in { if not mine.yUsed then mine.y else false, if not mine.hUsed then mine.h else false } do
		if not id then
			continue
		end
		if id == "gold" or id == "dogae" or id == "twice" then
			try(id, 14 + luck(id), {})
		elseif id == "domo" then
			try(id, 10 + luck(id), {})
		elseif id == "save" then
			try(id, 4 + luck(id), {})
		elseif id == "geol" or id == "backdo" then
			-- 그 윷이면 잡거나 날 수 있을 때
			local r = if id == "geol" then 3 else Yut.BACKDO
			local keep = st.results
			st.results = { r }
			for _, m in Yut.moves(st, seat, 1) do
				local sc = if m.to == "goal" then 45 * #m.ks else 0
				for _, c in m.catch do
					sc += 60 * #c.ks
				end
				if r < 0 and type(m.to) == "number" and m.to == 0 then
					sc += 40 * #m.ks
				end
				try(id, sc + (if id == "geol" then 4 + late * 0.6 else 0), {})
			end
			st.results = keep
		elseif id == "walkback" then
			for _, o in ours do
				local p = st.pieces[seat][stacks(st, seat)[o.spot][1]]
				try(id, if p.idx > 0 and p.idx <= 3 then 44 * o.n - 8 * p.idx else 0, {})
			end
		elseif id == "sendhome" then
			for _, f in foes do
				try(id, f.far * 2.4 * f.n + late * 0.5, { foe = f.seat, at = f.spot })
			end
		elseif id == "carry" then
			for _, o in ours do
				try(id, 8 + o.far * 1.6 - 40 * danger(st, seat, o.spot) + late * 0.5, { mine = o.spot })
			end
		elseif id == "swap" then
			for _, o in ours do
				for _, f in foes do
					try(id, (f.far * f.n - o.far * o.n) * 2.6 + late * 0.3, { mine = o.spot, foe = f.seat, at = f.spot })
				end
			end
		elseif id == "pull" then
			for _, o in ours do
				for _, f in foes do
					if #ahead(st, seat, o.spot, f.seat, f.spot) > 0 then
						try(id, 12 + f.far * 1.2 * f.n - o.far * 0.6 + late * 0.4, { mine = o.spot, foe = f.seat, at = f.spot })
					end
				end
			end
		elseif id == "close" then
			for _, o in ours do
				for _, f in foes do
					if behind(st, seat, o.spot, f.seat, f.spot) then
						try(id, (f.far - o.far) * 2.2 + 8 + late * 0.3, { mine = o.spot, foe = f.seat, at = f.spot })
					end
				end
			end
		elseif id == "shake" then
			try(id, (foeSum - ourSum) * 1.6 + late * 0.3, {})
		elseif id == "gate" or id == "bomb" then
			local tar = Yut.targets(st, seat, id)
			for _, spot in tar and tar.spot or {} do
				-- 내가(또는 상대가) 다음 던지기로 설 셈
				local function reach(who: number): number
					local sum = 0
					for sp, ks in stacks(st, who) do
						local p = st.pieces[who][ks[1]]
						for result, pr in chance() do
							local r2, i2, _, done = Yut.step(p, result)
							if pr > 0 and not done and Yut.spotOf(r2, i2) == spot and sp ~= spot then
								sum += pr * #ks
							end
						end
					end
					return sum
				end
				local us, them = reach(seat), 0
				for s in st.pieces do
					if s ~= seat then
						them += reach(s)
					end
				end
				local sc = if id == "gate" then (us - them) * 90 else (them - us) * 80
				try(id, sc + late * 0.2, { spot = spot })
			end
		end
	end
	return bid, btar
end

-- 화면에 보낼 판(남의 화면도 같은 것을 본다 — 비밀은 하나: 남이 아직 쓰지 않은 「달의 힘」은 "?"로 — me = 보는 사람의 자리)
function Yut.view(st, me: number?)
	local pows = {}
	for seat, p in st.powers or {} do
		local open = seat == me or st.phase == "end"
		pows[seat] = { y = if open or p.yUsed then p.y else "?", h = if open or p.hUsed then p.h else "?", yUsed = p.yUsed == true, hUsed = p.hUsed == true }
	end
	local marks = {}
	for spot, m in st.marks or {} do
		table.insert(marks, { spot = spot, kind = m.kind, seat = m.seat })
	end
	table.sort(marks, function(a, b)
		return a.spot < b.spot
	end)
	local saved = {}
	for seat = 1, #st.seats do
		saved[seat] = st.saved and st.saved[seat] or {}
	end
	local ps = {}
	for seat, list in st.pieces do
		local row = {}
		for k, p in list do
			row[k] = {
				at = p.at,
				spot = if p.at == "board" then Yut.spotOf(p.route, p.idx) else nil,
				route = p.route,
				idx = p.idx,
				goal = p.goal or nil,
			}
		end
		ps[seat] = row
	end
	return {
		seats = st.seats,
		pieces = ps,
		order = st.order,
		turn = st.turn,
		throws = st.throws,
		results = st.results,
		phase = st.phase,
		winner = st.winner,
		ranks = st.ranks,
		powers = pows,
		marks = marks,
		saved = saved,
		mod = st.mod and st.mod.id or nil,
		fresh = st.fresh == true,
		powered = st.powered == true,
	}
end

return Yut
