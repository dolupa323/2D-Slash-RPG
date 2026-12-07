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
--    phase = "throw" | "move" | "end" · winner = 이긴 자리 · ranks = 등수(자리 번호들) · turns = 지난 차례 수
--  }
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
	local st = { seats = {}, pieces = {}, order = {}, turn = 1, throws = 1, results = {}, phase = "throw", turns = 0 }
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
	return st
end

-- 지금 차례의 자리
function Yut.current(st): number
	return st.order[st.turn]
end

-- 윷가락 넷 던지기: flats = 평평한 면이 위로 온 가락(1번 가락 = 빽도 표시) → 결과(도 1 · 개 2 · 걸 3 · 윷 4 · 모 5(모두 엎어짐) · 빽도 -1)
function Yut.roll(rng: () -> number): ({ boolean }, number)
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
	if result == Yut.BACKDO then
		if idx <= 0 then
			return route, idx, path, false -- (판 밖의 말 · 참먹이의 말은 빽도로 움직이지 않는다 — moves가 거른다)
		end
		idx -= 1
		local spot = Yut.spotOf(route, idx)
		table.insert(path, spot)
		local r2, i2 = Yut.settle(route, spot)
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
		if result == Yut.BACKDO and p.idx <= 0 then
			continue -- 참먹이에 선 말은 뒤로 가지 않는다(제가 정한 것)
		end
		local _r, i2, path, done = Yut.step(p, result)
		local r2 = _r
		local to = if done then "goal" else Yut.spotOf(r2, i2)
		table.insert(out, { from = spot, ks = ks, to = to, path = path, catch = if done then {} else others(st, seat, to :: number) })
	end
	if result ~= Yut.BACKDO then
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
end

-- 던질 것이 다 끝났을 때: 둘 수 있는 윷이 있으면 "move" · 없으면 남은 윷을 버리고 다음 차례. 돌려주는 것 = 버린 윷들
local function afterThrows(st): { number }
	local lost = {}
	if st.throws > 0 then
		st.phase = "throw"
		return lost
	end
	local seat = Yut.current(st)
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
	st.throws -= 1
	table.insert(st.results, result)
	local again = result == 4 or result == 5
	if again then
		st.throws += 1
	end
	local turnWas = st.turn
	local lost = afterThrows(st)
	return { seat = seat, sticks = sticks, result = result, again = again, lost = lost, passed = st.turn ~= turnWas }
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
			p.goal = result == Yut.BACKDO and i2 == 0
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
		local turnWas = st.turn
		ev.lost = afterThrows(st)
		ev.passed = st.turn ~= turnWas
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
							if pr > 0 and not (p.at == "home" and result == Yut.BACKDO) then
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
				local mine = stacks(st, seat)[spot]
				if mine and m.from ~= spot then
					score += 12
				end
				score -= 60 * n * danger(st, seat, spot)
			end
			if result == Yut.BACKDO then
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

-- 화면에 보낼 판(남의 화면도 같은 것을 본다 — 비밀이 없다)
function Yut.view(st)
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
	}
end

return Yut
