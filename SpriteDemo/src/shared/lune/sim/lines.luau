-- 타수 나누기(2026-10-14) — 공격 스킬의 한 타를 여러 줄(숫자 여럿)로 쪼갠다. 피해의 합은 그대로다.
--  사용자: "현재 스킬들 거의다 타수가 너무 적습니다. 동일데미지에서 타수분할을 하세요 7~8번 다다다다다 데미지가 올라오는맛이 있어야합니다.
--   극딜기의 경우 더 높은 타수가 들어가야하구요 100% 데미지로 1타가 아닌 10% 데미지로 10번 이런식이여야합니다."
--  규칙은 공방 design/combat.js의 COMBAT.lines(→ combat.generated의 rules.lines): 한 번 쓸 때 붙어 있는 적 한 마리가 받는 줄이 per(극딜기 = 큰 기술은 nuke)쯤 되게
--   타마다의 줄 수 = per ÷ (한 번 쓸 때 그 적이 맞는 타의 수)를 반올림(1 ~ max), 그래도 per - 1보다 적으면 한 줄 더. 공방의 linesFor · firstLines와 같은 셈이다(스킬 창의 글이 같은 수를 적는다).
--  쪼개는 것은 서버(sim/room.luau의 Room:strike — 피해는 한 번에 넣고 숫자만 여러 줄로 적는다), 줄을 하나씩 위로 쌓아 띄우는 것은 화면(client/lune/hitLink.luau의 Hits · 아래 Lines.schedule · Lines.stack).
local root = script.Parent.Parent
local COMBAT = require(root.data["combat.generated"])

local R = COMBAT.rules.lines

local Lines = {}
Lines.R = R

-- 타마다의 줄 수. hits = 한 번 쓸 때 그 적이 맞는 타의 수(평균이어도 된다) · nuke = 극딜기 · job = 그 스킬의 차수
--  (2026-10-15 — 사용자: "현재 저 차수 스킬은 타수가 너무 많습니다. 타수는 밸런스 있게 맞추고" → per · nuke가 차수마다 — 1차 3 · 2차 4 · 3차 6 · 4차 8줄, 극딜기 5 · 7 · 10 · 15줄)
function Lines.count(hits: number, nuke: boolean?, job: number?): number
	if not hits or hits <= 0 then
		return 1
	end
	local tier = math.clamp(job or 4, 1, 4)
	local per = (if nuke then R.nuke else R.per)[tier]
	local L = math.clamp(math.floor(per / hits + 0.5), 1, R.max)
	if hits * L < per - 1 then
		L = math.min(R.max, L + 1) -- 반올림으로 모자라면 한 줄 더: 적어도 per - 1
	end
	return L
end

-- 1차의 사냥기 · 보스기: 가운데 타(범위 밖으로 번진 타 — except — 는 빼고)의 수로 정한다. 공격 스킬이 아니면 1
local first: { [string]: number } = {}
function Lines.first(id: string?): number
	if not id then
		return 1
	end
	local got = first[id]
	if got then
		return got
	end
	local def = COMBAT.skills[id]
	local n = 0
	if def and def.job == 1 and def.hits then
		for _, h in def.hits do
			if not h.except then
				n += 1
			end
		end
	end
	got = if n > 0 then Lines.count(n, false, 1) else 1
	first[id] = got
	return got
end

-- 피해 total을 n줄로 쪼갠다(줄마다 ±jitter만큼 다르게 — 합은 꼭 total, 줄마다 1 이상). rng = 방의 Random(없으면 고르게 나눈다)
function Lines.split(total: number, n: number, rng: Random?): { number }
	n = math.clamp(math.floor(n), 1, math.max(1, math.floor(total)))
	if n == 1 then
		return { total }
	end
	local weights, sum = table.create(n), 0
	for i = 1, n do
		local w = 1 + (if rng then rng:NextNumber(-R.jitter, R.jitter) else 0)
		weights[i] = w
		sum += w
	end
	local out, given, acc = table.create(n), 0, 0
	for i = 1, n do
		acc += weights[i]
		local upto = if i == n then total else math.floor(total * acc / sum + 0.5)
		local d = math.max(1, upto - given)
		if i < n then
			d = math.min(d, total - given - (n - i)) -- 남은 줄이 1씩은 가져가게
		else
			d = total - given
		end
		out[i] = d
		given += d
	end
	return out
end

-- 피해 숫자 — 메이플처럼 적마다 머리 위 한 줄(2026-12-15 S776)
--  사용자: "데미지가 사냥터에서 왜이렇게 더럽게나가 메이플처럼 깨끗하게나가야지 지금 보스도 마찬가지고 왜 따로나가
--   따로나갈거면 한번출력뒤에 타다다 , 타다다, 타다다 이런식으로나가던가 왜 한번에출력되는데 3개뜨고 띄워서 3개뜨고 이러는거야"
--  메이플(공개된 클라이언트 재현 HeavenClient의 Combat::place_numbers): 한 번 친 줄들을 머리 위에서 숫자 높이만큼씩 위로 붙여 쌓는다 — 좌우로 흔들지 않는다.
--  ① 차례(Lines.schedule): 한 적에 오는 한 사람의 줄은 하나씩 COL.gap초 사이로 뜬다. 한 타의 줄 = 한 묶음(타다다), 묶음 사이는 COL.pause초 더 쉰다.
--     그 전: 타마다 줄을 stagger초 사이로 띄워서, 0.05초 사이로 오는 무영 섬의 세 타의 줄이 서로 끼어 거의 같은 때에 3개씩 떴다.
--  ② 자리(Lines.stack): 새 숫자는 그 적의 줄의 마지막 숫자 바로 위(그 숫자가 지금 오른 자리에 붙여서 — 숫자들이 같은 빠르기로 올라 붙은 채 간다).
--     줄의 마지막 숫자가 뜬 지 COL.fresh초가 지났거나(다음 공격) · 머리 위 첫 자리에서 R.max x R.rise + NUM.rise(121점)를 넘으면 머리 위 첫 자리부터 새 줄.
--     어느 자리든 화면의 또렷한 숫자와 닿으면 다음 후보(아래 Lines.stack) — 모여 있는 몬스터면 줄째 옆의 가장 가까운 빈 곳으로(줄끼리 2점 띄워 나란히).
--     그 전(S775): 화면의 모든 숫자를 피해 숫자마다 「가장 낮은 빈자리」를 따로 골라 차례가 뒤섞였고(먼저 뜬 숫자가 오르면 그 아래 빈자리에 끼었다),
--      다른 적의 숫자 사이에 끼었고, 105점이 차면 숫자 하나씩 옆으로 갔다 · 숫자마다 좌우 ±4점 흔들렸다.
--  [제가 정한 것: pause 0.06초 · fresh 0.25초 · 모인 몬스터의 줄을 옆으로 · lag]
Lines.NUM = { life = 0.7, rise = 16, fade = 0.8, pop = 2, popT = 0.15 } -- 숫자가 사는 초 · 다 오르는 점 · 흐린 색이 되는 몫 · 크리티컬이 처음(사는 초의 popT 몫) 더 솟는 점 — 줄 밖의 숫자만(client/lune/effects.luau · 공방 fx.js num)
-- 「솟는 숫자」(설정 「피해 숫자 모양」의 둘째 — 2026-12-29 S906 · S907 사용자 "타수=데미지 출력값이야 이게 변하면 안되는거야 … 애니메이션 방식을보라는거지 어디서 출력되고 이런걸 보라는거지"):
--  숫자의 수 = 타수 그대로(줄을 합치지 않는다). 바뀌는 것은 뜨는 자리와 움직임뿐 — 공방 pixelcore 시험판(dino-workshop/pixelcore/main.js의 num · drawUi)에서 잰 것:
--   ① 새 숫자는 언제나 그 몬스터의 머리 바로 위 같은 자리에서 뜬다(머리 위 14점) ② 0.8초 동안 16점을 처음엔 빠르게, 끝에선 느리게 오른다 ③ 마지막 30%는 비쳐서 사라진다
--   ④ 먼저 뜬 숫자는 그 위에 있다 — 줄이 빠르게 이어지면(다다다다) 새 숫자가 앞 숫자를 위로 밀어 올린다(겹쳐서 안 보이지 않게 · 미는 데 push초)
--  (지금까지의 모양은 반대다: 새 숫자가 탑의 꼭대기에 얹힌다 — 아래 Lines.stack)
Lines.POP = { life = 0.8, rise = 16, fade = 0.7, up = 12, upSelf = 4, push = 0.05, lap = 1, high = 121, side = 3, margin = 2 }
-- 뜬 지 age초에 오른 점(시험판의 식)
function Lines.popRise(age: number): number
	local k = math.clamp(age / Lines.POP.life, 0, 1)
	return Lines.POP.rise * (1 - (1 - k) * (1 - k))
end
-- 새 숫자가 뜰 가로 자리: rows = 그 몬스터의 떠 있는 숫자들(뜬 차례) · all = 다른 몬스터들의 것 { [열쇠] = rows } · x · base = 머리 위 · w · h = 숫자의 크기 · dir = 때린 쪽의 반대
--  이어지는 줄이면 앞 숫자와 같은 줄에. 새로 시작하는 줄은 같은 높이에 모여 있는 다른 몬스터의 숫자를 피해 가장 가까운 옆으로(숫자 폭의 side배까지 · 없으면 제자리)
--  (위아래 발판에 따로 선 몬스터는 옆으로 옮기지 않는다 — 아래의 숫자들이 위의 숫자들을 밀어 올린다: Lines.popAll)
function Lines.popX(all, key: any, x: number, w: number, h: number, base: number, dir: number?): number
	local P = Lines.POP
	local rows = all[key]
	local last = rows and rows[#rows]
	if last and last.t < Lines.COL.fresh and math.abs(last.home - x) < w then
		return last.x
	end
	local function free(cx: number): boolean
		for k, list in all do
			if k ~= key then
				for _, r in list do
					if r.t < P.life * P.fade and math.abs(r.x - cx) < (r.w + w) / 2 + P.margin and math.abs(r.y - base) < 3 * h then
						return false
					end
				end
			end
		end
		return true
	end
	if free(x) then
		return x
	end
	local s = if dir and dir < 0 then -1 else 1
	for d = 2, P.side * w, 2 do
		if free(x + s * d) then
			return x + s * d
		elseif free(x - s * d) then
			return x - s * d
		end
	end
	return x
end
-- 한 몬스터의 숫자들(뜬 차례)의 지금 위 끝(r.top)을 정한다: 가장 새 숫자부터 — 제 몫만큼 오른 자리와 「아래 숫자의 바로 위」 가운데 더 높은 쪽.
function Lines.popStep(rows: { any })
	local P = Lines.POP
	local floor = nil
	for i = #rows, 1, -1 do
		local r = rows[i]
		local top = r.y - Lines.popRise(r.t)
		if floor and floor < top then
			top = floor
		end
		r.top = top
		floor = top - (r.h - P.lap) * math.min(1, r.t / P.push) -- (갓 뜬 숫자는 push초에 걸쳐 앞 숫자를 밀어 올린다)
	end
end
-- 모든 몬스터의 숫자(all = { [열쇠] = rows })의 자리: 저마다 popStep → 아래에 선 몬스터의 것부터 놓고, 위아래로 겹치는 다른 몬스터의 숫자는 그 위로 밀어 올린다(글자가 뭉개지지 않게).
--  제 머리 위에서 high점 넘게 밀려난 옛 숫자는 치운다(r.cut)
function Lines.popAll(all)
	local P = Lines.POP
	local cols = {}
	for _, rows in all do
		if #rows > 0 then
			Lines.popStep(rows)
			table.insert(cols, rows)
		end
	end
	table.sort(cols, function(a, b)
		local ya, yb = a[#a].y, b[#b].y
		if ya ~= yb then
			return ya > yb
		end
		return a[#a].x < b[#b].x
	end)
	local placed = {}
	for ci, rows in cols do
		local floor = nil
		local n0 = #placed
		for i = #rows, 1, -1 do
			local r = rows[i]
			if floor and floor < r.top then
				r.top = floor
			end
			if ci > 1 then
				for _ = 1, n0 do -- (한 번에 한 숫자 위로 — 빈 곳까지)
					local hit = nil
					for k = 1, n0 do
						local q = placed[k]
						if math.abs(q.x - r.x) < (q.w + r.w) / 2 - P.lap and r.top < q.top + q.h - P.lap - 1e-6 and q.top < r.top + r.h - P.lap - 1e-6 then
							hit = if hit == nil or q.top < hit then q.top else hit
						end
					end
					if hit == nil then
						break
					end
					r.top = hit - (r.h - P.lap)
				end
			end
			r.top = math.min(r.top, r.was or r.top) -- (한 번 올라간 숫자는 아래 숫자가 사라져도 다시 내려오지 않는다)
			r.was = r.top
			if r.y - r.top > P.high then
				r.cut = true
			end
			floor = r.top - (r.h - P.lap) * math.min(1, r.t / P.push)
			table.insert(placed, r)
		end
	end
end
Lines.COL = { gap = R.stagger, pause = 0.06, fresh = 0.25, lag = 0.35, side = 4, margin = 2 } -- 줄 사이 · 묶음 사이 더 · 이어 쌓는 초 · 밀림 · 옆으로 옮기는 끝(숫자 폭의 몇 배) · 옆 줄과의 틈(점)
-- 줄에 쌓인 피해 숫자가 뜬 지 age초에 오른 점 — 메이플처럼 일정한 빠르기(HeavenClient DamageNumber: vspeed = -0.25 그대로)라 한 줄의 숫자들이 붙은 채 같이 오른다.
--  (그 전: 처음엔 빠르게 · 끝에선 느리게 — 늦게 뜬 숫자가 더 빨리 올라 줄 사이가 아래쪽일수록 벌어졌다 · 2026-12-15 S776 Studio에서 그려 보고 바꿈)
function Lines.rise(age: number): number
	return Lines.NUM.rise * math.clamp(age / Lines.NUM.life, 0, 1)
end
-- 떠 있는 숫자 f = { y = 처음 뜬 위 끝(화면 위로 갈수록 작다), t = 뜬 지 몇 초, h = 높이(테두리까지) }의 지금 위 끝
--  줄에 쌓인 숫자는 크리티컬이어도 솟지 않는다 — 메이플(HeavenClient DamageNumber)도 크리티컬은 숫자판으로만 다르고 같은 빠르기로 오른다.
--  (그 전: 크리티컬이 처음 0.1초 2점 솟아 그 위에 쌓인 숫자와의 사이가 2점 벌어졌다 — Studio에서 잰 줄 사이 7 · 7 · 7 · 9점 · 2026-12-15 S776 제가 정한 것)
function Lines.topOf(f): number
	return f.y - Lines.rise(f.t)
end

-- ① 줄들이 뜰 때(초): q = 그 적 · 그 사람의 차례 { at = 마지막 줄이 뜨는 때 } · now = 지금 · n줄 · per = 한 타의 줄(그만큼씩 한 묶음)
--  이 타가 오기 전에 앞 줄들이 lag초 넘게 밀려 있었으면 이 타의 줄은 gap의 반 사이로 · 묶음 사이도 쉬지 않고 · 첫 줄은 2 x lag초보다 늦게 띄우지 않는다(파티 · 아주 많은 타)
function Lines.schedule(q, now: number, n: number, per: number?): { number }
	local C = Lines.COL
	local out = table.create(n)
	local busy = (q.at or -math.huge) - now > C.lag -- 이 타가 오기 전에 앞 타들의 줄이 lag초 넘게 밀려 있다
	for i = 1, n do
		local last = q.at or -math.huge
		local start = i == 1 or (per ~= nil and per > 0 and (i - 1) % per == 0)
		local wait = if busy then C.gap * 0.5 else C.gap + (if start then C.pause else 0)
		local t = math.max(now, last + wait)
		if i == 1 then
			t = math.min(t, now + C.lag * 2)
		end
		out[i] = t
		q.at = t
	end
	return out
end

-- ② 새 숫자의 자리: cols = 화면의 줄들 { [열쇠] = 줄 } · key = 그 적 · x = 그 적의 머리 위 가운데 · w · h = 새 숫자의 폭 · 높이 · base = 머리 위 첫 자리(숫자의 위 끝 y)
--  dir = 때린 쪽의 반대(1 = 오른쪽 — 줄째 옆으로 옮길 때 먼저 가는 쪽) · pad = 숫자 한 자리의 폭(새 줄은 그만큼 넓게 자리를 잡는다)
--  → 새 숫자의 가운데 x · 위 끝 y · 그 줄(띄운 뒤 Lines.push로 그 숫자를 적는다)
--  자리의 차례(처음 맞는 것 — 「맞는다」 = 화면의 또렷한 숫자(어느 적의 것이든 · 가로로 겹치는 것)와 닿지 않는다):
--   1) 이어 쌓기: 그 적의 줄의 마지막 숫자가 뜬 지 COL.fresh초 안 → 그 숫자의 지금 위 끝 바로 위(새 숫자의 위 끝이 머리 위 첫 자리에서 121점 안 — 15줄 105점 + 오르는 16점)
--   2) 머리 위 첫 자리에서 새 줄(다음 공격)
--   3) 머리 위가 아직 차 있으면 이어 쌓기(마지막 숫자가 또렷한 동안 · 121점 안)
--   4) · 5) 그 적의 숫자에만 막혔으면(다른 적의 숫자는 그 자리에 없다) 막은 그 적의 옛 숫자를 지우고(r.cut = true — 화면이 곧 치운다) 3)의 자리 · 없으면 머리 위 첫 자리
--      (2026-12-16 S780 사용자 "왜 리븐 보스전하면 데미지 여기저기 뜨는거야?" — 리븐 4차 보스기를 이어 쓰면 숫자가 초당 24개라 한 줄(121점)이 비기 전에 차서,
--       그 전에는 6)으로 좌우 19 · 39 · 42점 옆 줄에 번갈아 떴다(시험 291 ⑦: 6초에 144개 중 45개 · 달빛 스킨 83개). 이제 한 적의 숫자는 늘 그 머리 위 한 줄 — 넘치면 오래된 것부터 지운다)
--   6) 줄째 옆으로 — 가장 가까운 빈 곳(1점씩 · 때린 쪽의 반대 먼저 · 숫자 폭 x COL.side까지 · 옆 줄과 COL.margin점 띄워): 모여 있는 몬스터(다른 적의 숫자에 막혔다)
--   7) 어디도 안 맞으면 머리 위 첫 자리(이때만 겹친다 — 시험 291이 센다)
--  닿지 않는다: 새 숫자가 위에 뜨면 뜨는 순간만(같은 빠르기라 사이가 그대로다) · 아래에 뜨면 위의 숫자가 흐려질 때(life x fade초)까지.
function Lines.stack(cols, key, x: number, w: number, h: number, base: number, dir: number?, pad: number?): (number, number, any)
	local C = Lines.COL
	local cap = R.max * R.rise + Lines.NUM.rise -- (15줄 105점 + 숫자가 오르는 16점 = 121점)
	local clear = Lines.NUM.life * Lines.NUM.fade
	local endRise = Lines.rise(clear)
	pad = pad or 0
	for _, o in cols do -- (흐려진 숫자는 잊는다)
		for i = #o.rows, 1, -1 do
			if o.rows[i].t >= clear then
				table.remove(o.rows, i)
			end
		end
	end
	-- own = 그 적의 줄(주면 그 줄의 숫자는 막지 않고 닿는 것을 모은다 — 4) · 5)) → 맞는가 · 닿은 그 적의 숫자들
	local function fits(cx: number, top: number, wide: boolean?, own: any?): (boolean, { any }?)
		local more = if wide then pad else 0 -- 새 줄을 세울 때: 숫자가 한 자리 늘어도 옆 줄에 닿지 않게(pad = 한 자리의 폭)
		local hit = nil
		for _, o in cols do
			for _, r in o.rows do
				if math.abs(r.x - cx) < (r.w + w) / 2 + more + C.margin then -- (옆의 줄과는 margin점 넘게 떨어진다)
					local rt = Lines.topOf(r)
					local touch
					if top <= rt then
						touch = rt - top < h - 1e-6 -- 위: 새 숫자의 아래 끝이 그 숫자의 위 끝에 닿는다
					else
						touch = top - rt < r.h - 1e-6 or (top - Lines.rise(clear - r.t)) - (r.y - endRise) < r.h - 1e-6 -- 아래: 지금 · 그 숫자가 흐려질 때
					end
					if touch then
						if o ~= own then
							return false
						end
						hit = hit or {}
						table.insert(hit, r)
					end
				end
			end
		end
		return true, hit
	end
	-- 닿은 그 적의 옛 숫자를 지운다(줄에서 빼고 r.cut — 화면은 다음 장에 치운다 · 시험은 그때 사라진 것으로 센다)
	local function cut(o, list)
		for _, r in list or {} do
			r.cut = true
			local i = table.find(o.rows, r)
			if i then
				table.remove(o.rows, i)
			end
		end
	end
	local col = cols[key]
	local onTop = if col and col.last and col.last.t < clear then Lines.topOf(col.last) - h else nil
	if onTop and col.base - onTop > cap then
		onTop = nil -- (머리 위 첫 자리에서 121점 넘게 올라간다)
	end
	if onTop and col.last.t < C.fresh and fits(col.x, onTop) then
		return col.x, onTop, col
	end
	local function fresh(cx: number)
		col = col or { rows = {} }
		col.x, col.base, col.last = cx, base, nil
		cols[key] = col
		return cx, base, col
	end
	if fits(x, base, true) then
		return fresh(x)
	end
	if onTop and fits(col.x, onTop) then
		return col.x, onTop, col
	end
	if col then -- 4) · 5) 그 적의 숫자에만 막혔다 → 오래된 그 숫자를 지우고 그 머리 위 한 줄에(옆으로 가지 않는다)
		if onTop then
			local ok, hit = fits(col.x, onTop, false, col)
			if ok then
				cut(col, hit)
				return col.x, onTop, col
			end
		end
		local ok, hit = fits(x, base, true, col)
		if ok then
			cut(col, hit)
			return fresh(x)
		end
	end
	local s = if dir and dir < 0 then -1 else 1
	for d = 1, math.ceil(C.side * (w + pad + C.margin)) do -- 가장 가까운 빈 곳(1점씩 — 때린 쪽의 반대 먼저)
		if fits(x + s * d, base, true) then
			return fresh(x + s * d)
		end
		if fits(x - s * d, base, true) then
			return fresh(x - s * d)
		end
	end
	return fresh(x)
end
-- 띄운 숫자 f(Lines.topOf의 f — t는 화면이 늘린다)를 그 줄의 마지막으로 적는다(w · h = 그 숫자의 폭 · 높이)
function Lines.push(col, f, w: number, h: number)
	f.w, f.h = w, h
	col.last = f
	table.insert(col.rows, f)
end

-- ③ 데미지 소리(2026-12-16 S781 — 사용자 "데미지 소리를 원래랑 같은방식으로 롤백하는데 거기서 데미지가 일정숫자이상 너무많으면 몇개는 소리재생을 누락시켜버려"):
--  원래처럼 내 숫자가 뜰 때마다 소리 하나(줄마다 짧게 · 그 타의 마지막 줄은 끝까지 — 앞 소리를 끄지 않는다) — 다만 지금 울리는 데미지 소리가 SOUND.max개면 새 소리는 내지 않는다.
--  (S779의 「한 순간에 하나 · 새 소리가 앞 소리를 끈다」는 되돌림. 그 전 원래대로는 다섯 마리를 같이 치면 한꺼번에 75개까지 — 시험 291 ⑥)
--  max = 원래 방식에서 몬스터 한 마리를 칠 때 겹치는 수(시험 291 ⑥이 잰다)만큼 — 한 마리는 원래와 같게 · 여러 마리일 때만 빠진다. whole = 끝까지 내는 소리의 길이(공방 design/music.js의 damage sec). 제 숫자.
Lines.SOUND = { max = 15, whole = 0.685 }
-- st = 울리는 소리들 { ends = { 끝나는 때 } } · now = 지금 · len = 이번 소리의 길이(초) → 이번에 소리를 내는가(내면 st에 적는다)
function Lines.soundRoom(st, now: number, len: number): boolean
	st.ends = st.ends or {}
	for i = #st.ends, 1, -1 do
		if st.ends[i] <= now then
			table.remove(st.ends, i)
		end
	end
	if #st.ends >= Lines.SOUND.max then
		return false
	end
	table.insert(st.ends, now + len)
	return true
end

return Lines
