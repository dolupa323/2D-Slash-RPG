-- 타수 나누기(2026-10-14) — 공격 스킬의 한 타를 여러 줄(숫자 여럿)로 쪼갠다. 피해의 합은 그대로다.
--  사용자: "현재 스킬들 거의다 타수가 너무 적습니다. 동일데미지에서 타수분할을 하세요 7~8번 다다다다다 데미지가 올라오는맛이 있어야합니다.
--   극딜기의 경우 더 높은 타수가 들어가야하구요 100% 데미지로 1타가 아닌 10% 데미지로 10번 이런식이여야합니다."
--  규칙은 공방 design/combat.js의 COMBAT.lines(→ combat.generated의 rules.lines): 한 번 쓸 때 붙어 있는 적 한 마리가 받는 줄이 per(극딜기 = 큰 기술은 nuke)쯤 되게
--   타마다의 줄 수 = per ÷ (한 번 쓸 때 그 적이 맞는 타의 수)를 반올림(1 ~ max), 그래도 per - 1보다 적으면 한 줄 더. 공방의 linesFor · firstLines와 같은 셈이다(스킬 창의 글이 같은 수를 적는다).
--  쪼개는 것은 서버(sim/room.luau의 Room:strike — 피해는 한 번에 넣고 숫자만 여러 줄로 적는다), 줄을 하나씩 위로 쌓아 띄우는 것은 화면(client/lune/boot.luau의 Hits).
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

-- 한 적 위의 숫자 줄(2026-12-15 S775 — 사용자: "무영섬 설명은 9번에 나눠 283%의 피해인데 왜 타수는 3이야" · "리븐 잔상도 메이플스토리 쉐도우 파트너같은개념이야"):
--  새 숫자는 그 적 위에 떠 있는 숫자들과 포개지지 않는 가장 낮은 자리에 뜬다 — 붙어서 오는 숫자(한 스킬의 여러 타 · 표식이 터진 타 · 그림자 분신의 타)는
--  앞의 숫자들 위로 한 줄씩 쌓이고(메이플처럼 · 분신의 숫자는 쉐도우 파트너처럼 내 숫자의 줄 위에), 머리 위 첫 자리의 숫자가 충분히 올라갔으면 다시 첫 자리부터.
--  그 전: 타마다 첫 줄이 머리 위의 같은 자리에서 떠서, 0.05초 사이로 오는 무영 섬의 세 타(타마다 3줄)가 같은 세 자리에 포개져 숫자가 3개로 보였다.
--  live = 그 적 위에 떠 있는 숫자들({ { off, at }, … } — 이 함수가 새 숫자를 넣고, 흐려지기 시작한 것은 뺀다) · now = 지금(초) → 이번 숫자의 높이(머리 위 첫 자리에서 위로 몇 점)
--  포개지지 않는다 = 둘 다 또렷한 동안(뜬 뒤 life x fade초 — 그 뒤는 흐린 색) 높이 차가 한 줄(R.rise = 7점: 3x5 숫자 + 위아래 테두리) 이상.
--   새 숫자가 어떤 숫자의 위에 뜨면: 새 숫자가 늘 더 빨리 오르니(처음엔 빠르게 · 끝에선 느리게) 뜨는 순간만 한 줄 떨어져 있으면 된다.
--   아래에 뜨면: 따라 올라가 좁혀지니 그 숫자가 흐려지기 시작하는 때에도 한 줄 아래에 있어야 한다.
--  R.max줄(15줄 = 105점 — 보통 몬스터의 머리 위에서 화면 꼭대기 가까이) 안에 자리가 없으면 첫 자리부터 다시 → 둘째 값 true [제가 정한 것]
-- 피해 숫자가 사는 초 · 다 오르는 점 · 흐린 색이 되는 몫(처음엔 빠르게 · 끝에선 느리게 오른다 — client/lune/effects.luau가 이 값으로 띄운다 · 공방 fx.js의 num과 같은 값)
Lines.NUM = { life = 0.7, rise = 16, fade = 0.8 }
function Lines.rise(age: number): number -- 뜬 지 age초 된 숫자가 오른 점
	local k = math.clamp(age / Lines.NUM.life, 0, 1)
	return Lines.NUM.rise * (1 - (1 - k) * (1 - k))
end
-- 높이 off에 지금 뜨는 숫자가 L과 가장 가까워지는 높이 차(L이 흐려지기 시작하기 전까지)
local function gapTo(L, off: number, now: number): number
	local cur = L.off + Lines.rise(now - L.at)
	if off >= cur then
		return off - cur -- 위: 벌어지기만 한다
	end
	local tEnd = L.at + Lines.NUM.life * Lines.NUM.fade
	return math.min(cur - off, (L.off + Lines.rise(tEnd - L.at)) - (off + Lines.rise(tEnd - now))) -- 아래: 좁혀진다
end
function Lines.place(live: { { off: number, at: number } }, now: number): (number, boolean)
	local clear = Lines.NUM.life * Lines.NUM.fade
	for i = #live, 1, -1 do
		if now - live[i].at >= clear then
			table.remove(live, i)
		end
	end
	-- 자리의 후보: 머리 위 첫 자리 · 떠 있는 숫자마다 그 바로 위(한 줄) — 낮은 것부터
	local cands = { 0 }
	for _, L in live do
		table.insert(cands, L.off + Lines.rise(now - L.at) + R.rise)
	end
	table.sort(cands)
	local cap = R.max * R.rise
	for _, off in cands do
		if off > cap then
			break
		end
		local ok = true
		for _, L in live do
			if gapTo(L, off, now) < R.rise - 1e-6 then
				ok = false
				break
			end
		end
		if ok then
			table.insert(live, { off = off, at = now })
			return off, false
		end
	end
	-- 15줄 안에 자리가 없다(아주 많은 숫자가 한꺼번에 — 그림자 난무 · 각성기 같은 것): 머리 위 첫 자리부터 다시(메이플이 새 공격의 숫자를 첫 자리부터 쌓는 것처럼).
	--  그 자리의 숫자들은 가장 오래된 것이라 이미 올라가 있다 — 「가장 덜 포개지는 자리」를 1점씩 찾는 것보다 따로 보이는 숫자가 많았다(시험 291로 잰 것) [제가 정한 것]
	table.insert(live, { off = 0, at = now })
	return 0, true
end

return Lines
