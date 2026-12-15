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

-- 피해 숫자의 자리(2026-12-15 S775 — 사용자: "무영섬 설명은 9번에 나눠 283%의 피해인데 왜 타수는 3이야" · "리븐 잔상도 메이플스토리 쉐도우 파트너같은개념이야" ·
--  둘째: "일반몹 사냥할때는 아직도 겹겹이 나오잖아"):
--  새 숫자는 화면에 떠 있는 피해 숫자들(어느 적의 것이든 · 누구의 것이든 — 가로로 겹치는 것만)과 둘 다 또렷한 동안 겹치지 않는 가장 낮은 자리에 뜬다.
--   붙어서 오는 숫자(한 스킬의 여러 타 · 표식이 터진 타 · 그림자 분신의 타)는 위로 쌓이고(메이플처럼 · 분신의 숫자는 쉐도우 파트너처럼 같은 줄에),
--   그 적의 머리 위 첫 자리가 비었으면 다시 첫 자리부터.
--  그 전: 타마다 첫 줄이 머리 위의 같은 자리에서 떠서 무영 섬의 9줄이 3개로 보였다 → 첫 S775: 한 적의 숫자끼리만 피했다(줄 = 7점) —
--   사냥터에서 모여 있는 몬스터들의 숫자끼리 · 데미지 스킨의 큰 숫자(8 ~ 11점)는 여전히 겹겹이 겹쳤다.
--  겹치지 않는다 = 둘 다 또렷한 동안(뜬 뒤 life x fade초 — 그 뒤는 흐린 색) 위의 숫자의 아래 끝이 아래 숫자의 위 끝에 닿지 않는다.
--   새 숫자가 어떤 숫자의 위에 뜨면: 새 숫자가 늘 더 빨리 오르니(처음엔 빠르게 · 끝에선 느리게) 뜨는 순간만 떨어져 있으면 된다.
--   아래에 뜨면: 따라 올라가 좁혀지니 그 숫자가 흐려지기 시작하는 때에도 떨어져 있어야 한다.
--  첫 자리에서 R.max줄(15줄 = 105점 — 보통 몬스터의 머리 위에서 화면 꼭대기 가까이) 안에 자리가 없으면 그 옆에 줄을 세운다(아래 Lines.placeAt) [제가 정한 것]
-- 피해 숫자가 사는 초 · 다 오르는 점 · 흐린 색이 되는 몫(처음엔 빠르게 · 끝에선 느리게 오른다 — client/lune/effects.luau가 이 값으로 띄운다 · 공방 fx.js의 num과 같은 값)
Lines.NUM = { life = 0.7, rise = 16, fade = 0.8 }
function Lines.rise(age: number): number -- 뜬 지 age초 된 숫자가 오른 점
	local k = math.clamp(age / Lines.NUM.life, 0, 1)
	return Lines.NUM.rise * (1 - (1 - k) * (1 - k))
end
-- live = 떠 있는 숫자들 { x = 가운데, w = 폭, h = 높이, y = 처음 뜬 높이(화면 위로 갈수록 작다), age = 뜬 지 몇 초 }(effects.luau의 floats)
-- x · w · h = 새 숫자의 가운데 · 폭 · 높이(테두리까지) · base = 그 적의 머리 위 첫 자리의 y · side = 옆줄을 먼저 세울 쪽(1 = 오른쪽 · -1 = 왼쪽 — 때린 사람의 반대쪽)
-- → 새 숫자의 y · 자리가 없어 첫 자리에 겹쳐 띄웠는가 · 새 숫자의 x(옆줄이면 옮긴 것)
--  머리 위 줄(15줄 = 105점)이 차면(사냥터에 모인 몬스터들 · 큰 데미지 스킨 — 한 번에 숫자가 20 ~ 85개) 그 옆에 줄을 세운다: side 쪽부터 번갈아 양옆으로 SIDE_COLS줄까지(숫자의 폭 + 2점씩).
--   (사용자 "일반몹 사냥할때는 아직도 겹겹이 나오잖아" — 모인 다섯 마리에 사냥기를 쓰면 숫자가 한 줄에 다 들어가지 않는다 · 시험 291) [옆줄 · 3줄은 제가 정한 것]
Lines.SIDE_COLS = 3
function Lines.placeAt(live: { { x: number, w: number, h: number, y: number, age: number } }, x: number, w: number, h: number, base: number, side: number?): (number, boolean, number)
	local clear = Lines.NUM.life * Lines.NUM.fade
	local endRise = Lines.rise(clear)
	local cap = R.max * R.rise
	-- 가운데가 cx인 줄에서 들어갈 가장 낮은 높이(첫 자리에서 위로 몇 점) — 없으면 nil
	local function slotAt(cx: number): number?
		-- 가로로 겹치는 것만 — 높이는 이 적의 첫 자리에서 위로 잰 점(rel)으로 바꾼다
		local near = {}
		for _, L in live do
			if L.age < clear and math.abs(L.x - cx) < (L.w + w) / 2 then
				table.insert(near, { rel = base - L.y, age = L.age, h = L.h, cur = base - L.y + Lines.rise(L.age) })
			end
		end
		local function fits(off: number): boolean
			for _, L in near do
				if off >= L.cur then
					if off - L.cur < h - 1e-6 then -- 새 숫자가 위: 새 숫자의 높이만큼(뒤로는 벌어지기만 한다 — 새 숫자가 늘 더 빨리 오른다)
						return false
					end
				elseif (L.rel + endRise) - (off + Lines.rise(clear - L.age)) < L.h - 1e-6 then -- 아래: L이 흐려지기 시작할 때까지 L의 높이만큼
					return false
				end
			end
			return true
		end
		-- 자리의 후보: 머리 위 첫 자리 · 가로로 겹치는 숫자마다 그 바로 위 — 낮은 것부터
		local cands = { 0 }
		for _, L in near do
			local c = L.cur + h
			if c > 0 then
				table.insert(cands, c)
			end
		end
		table.sort(cands)
		for _, off in cands do
			if off > cap then
				break
			end
			if fits(off) then
				return off
			end
		end
		return nil
	end
	local dir = if side and side < 0 then -1 else 1
	local step = w + 2
	for k = 0, Lines.SIDE_COLS * 2 do
		local dx = if k == 0 then 0 elseif k % 2 == 1 then dir * step * (k + 1) / 2 else -dir * step * k / 2
		local off = slotAt(x + dx)
		if off then
			return base - off, false, x + dx
		end
	end
	-- 옆줄까지 다 찼다(아주 드물다): 머리 위 첫 자리에(그 자리의 숫자들은 가장 오래된 것이라 이미 올라가 있다) [제가 정한 것]
	return base, true, x
end

return Lines
