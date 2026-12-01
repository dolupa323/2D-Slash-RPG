-- 「달의 계승자」 — ↑(상호작용)가 잡는 것: 닿는 거리와, 닿는 것이 둘 넘게 겹칠 때 무엇을 잡는가(2026-12-01).
--  사용자 2026-12-01(문 둘이 3칸 간격 · 순위 석상이 문에서 27점이라는 점검 결과에): "비율 잘수정해야지"
--  그 전: 간이 포탈 → 문 → 퀘스트의 자리 → 주민의 차례로 「먼저 닿는 것」이 잡혔다(client boot.luau) — 그래서 겹치는 데는 늘 앞 차례의 것이 가져갔다:
--   초승달 마을의 1위 석상(733)은 명예의 전당의 문(760) 때문에 석상만 잡히는 폭이 16점 · 3위 석상(794)은 21점 · 은달 항구의 1 · 3위 석상도 같았고,
--   빛나는 연못의 「물가의 별꽃」(405)은 간이 포탈(392)에 가려 꽃 앞에 서서 ↑를 누르면 맵 건너편으로 옮겨졌고, 식어 가는 불길의 문 둘(456 · 504)은 겹치는 4점에서 목록의 앞 문이 잡혔다.
--  이제: 닿는 것들 가운데 「가장 가까운 것」을 잡는다(거리가 꼭 같으면 예전 차례 — 간이 포탈 → 문 → 자리 → 주민). 겹치는 데가 두 것의 한가운데에서 나뉜다 — 어느 것이든 그 앞에 서면 그것이 잡힌다.
--  닿는 거리는 그대로다(서버가 받는 거리도 그대로 — world.luau: 문 28 · 자리 Quests.USE_REACH · 주민 nearNpcId).
--  화면(client sceneView.luau · boot.luau)과 시험(tools/test/tests/224_lune_pick_spacing.luau)이 같이 쓴다 — 수를 여기 한 곳에 둔다.
local Pick = {}

-- 닿는 거리(가로 · 세로 — 게임의 도트). strict = 그 수보다 작아야 닿는다(문 · 간이 포탈 · 주민) / 아니면 같아도 닿는다(자리 — sim/quests.luau의 USE_REACH와 같은 수)
Pick.REACH = {
	warp = { x = 16, y = 24, strict = true },
	gate = { x = 26, y = 4, strict = true },
	spot = { x = 30, y = 24, strict = false },
	npc = { x = 30, y = 24, strict = true },
}
-- 거리가 같을 때의 차례(예전의 차례 그대로)
Pick.ORDER = { "warp", "gate", "spot", "npc" }

local function reaches(kind: string, item, x: number, y: number): boolean
	local r = Pick.REACH[kind]
	local dx, dy = math.abs(item.x - x), math.abs(item.y - y)
	if r.strict then
		return dx < r.x and dy < r.y
	end
	return dx <= r.x and dy <= r.y
end
Pick.reaches = reaches

-- 그 가지(kind)의 것들 가운데 닿는 가장 가까운 것(없으면 nil). ok(item) = 그것을 셀 것인가(열린 문만 · 새겨진 비석은 빼고 …)
function Pick.near(kind: string, list, x: number, y: number, ok: ((any) -> boolean)?)
	local best, bestD = nil, math.huge
	for _, item in list or {} do
		if reaches(kind, item, x, y) and (ok == nil or ok(item)) then
			local d = math.abs(item.x - x)
			if d < bestD then
				best, bestD = item, d
			end
		end
	end
	return best
end

-- 가지마다 닿는 것 하나씩({ warp = …, gate = …, spot = …, npc = … } — 없는 가지는 nil)에서 무엇을 잡는가: 가장 가까운 가지의 이름(없으면 nil)
function Pick.first(x: number, found): string?
	local best, bestD = nil, math.huge
	for _, kind in Pick.ORDER do
		local item = found[kind]
		if item then
			local d = math.abs(item.x - x)
			if d < bestD then -- (같으면 앞 차례의 것 그대로)
				best, bestD = kind, d
			end
		end
	end
	return best
end

return Pick
