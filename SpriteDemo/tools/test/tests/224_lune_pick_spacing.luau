-- 「달의 계승자」 — ↑(상호작용)로 잡는 것들의 간격: 어느 것이든 그 앞에 서면 그것이 잡힌다(2026-12-01 — shared ui/pick.luau · client sceneView.luau · boot.luau).
--  사용자 2026-12-01(문 둘이 3칸 간격 · 순위 석상이 문에서 27점이라는 점검 결과에): "비율 잘수정해야지"
--  그 전: 간이 포탈 → 문 → 퀘스트의 자리 → 주민의 차례로 먼저 닿는 것이 잡혀, 겹치는 데는 늘 앞 차례의 것이 가져갔다(석상만 잡히는 폭 16 ~ 21점 · 꽃 앞에서 ↑ = 간이 포탈).
--  이제: 닿는 것들 가운데 가장 가까운 것. 이 검사는 모든 장면에서 화면과 같은 셈(Pick)으로 본다:
--   ① 닿는 거리의 수가 서버 · 예전 화면의 것과 같다 ② 가장 가까운 것이 잡힌다(같으면 예전 차례)
--   ③ 모든 문 · 간이 포탈 · 퀘스트의 자리 · 숨은 이야기 · 주민(석상 · 게시판 · 축포 상자도)에 대해: 그것의 자리와 좌우 6점에 서면 그것이 잡히고, 그것만 잡히는 폭이 20점 넘는다
--   ④ 같은 줄의 문 둘은 ↑가 닿는 폭이 겹치지 않게 52점 넘게 떨어져 있다
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local QD = req("ReplicatedStorage/shared/lune/data/quests.generated")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Bond = req("ReplicatedStorage/shared/lune/sim/bond")
local Pick = req("ReplicatedStorage/shared/lune/ui/pick")

-- ① 수
eq(Pick.REACH.gate.x, 26, "문 가로 26")
eq(Pick.REACH.gate.y, 4, "문 세로 4")
eq(Pick.REACH.warp.x, 16, "간이 포탈 가로 16")
eq(Pick.REACH.npc.x, 30, "주민 가로 30")
eq(Pick.REACH.spot.x, Quests.USE_REACH.x, "자리의 가로 = 서버가 받는 거리(Quests.USE_REACH)")
eq(Pick.REACH.spot.y, Quests.USE_REACH.y, "자리의 세로 = 서버가 받는 거리")

-- ② 가장 가까운 것
do
	local gate, npc, warp, spot = { x = 100, y = 0 }, { x = 127, y = 0 }, { x = 60, y = 0 }, { x = 73, y = 0 }
	eq(Pick.first(113, { gate = gate, npc = npc }), "gate", "문이 더 가깝다 → 문")
	eq(Pick.first(114, { gate = gate, npc = npc }), "npc", "석상이 더 가깝다 → 석상(그 전: 문이 닿으면 늘 문)")
	eq(Pick.first(110, { gate = { x = 100, y = 0 }, npc = { x = 120, y = 0 } }), "gate", "거리가 같으면 예전 차례(문)")
	eq(Pick.first(67, { warp = warp, spot = spot }), "spot", "꽃이 더 가깝다 → 꽃(그 전: 간이 포탈이 닿으면 늘 간이 포탈)")
	eq(Pick.first(66, { warp = warp, spot = spot }), "warp", "간이 포탈이 더 가깝다 → 간이 포탈")
	eq(Pick.first(50, {}), nil, "닿는 것이 없으면 없다")
	local a, b = { x = 456, y = 0 }, { x = 504, y = 0 }
	eq(Pick.near("gate", { b, a }, 479, 0), a, "닿는 문이 둘이면 가까운 쪽(목록의 차례가 아니다)")
	eq(Pick.near("gate", { b, a }, 481, 0), b, "닿는 문이 둘이면 가까운 쪽")
	eq(Pick.near("gate", { a }, 482, 0), nil, "26점부터는 닿지 않는다")
	eq(Pick.near("spot", { a }, 486, 0), a, "자리는 30점까지 닿는다")
	eq(Pick.near("gate", { a }, 456, 4), nil, "다른 층의 문은 닿지 않는다")
end

-- ③ ④ 모든 장면
local spotsOf = {}
for _, d in QD.list do
	for _, st in d.steps do
		if st.type == "use" and st.x then
			spotsOf[d.scene] = spotsOf[d.scene] or {}
			table.insert(spotsOf[d.scene], { x = st.x, y = st.y, name = ("%s 「%s」의 %s"):format(d.id, d.name, tostring(st.name)), quest = d.id })
		end
	end
end
for _, st in Bond.DATA.stories do
	spotsOf[st.scene] = spotsOf[st.scene] or {}
	table.insert(spotsOf[st.scene], { x = st.x, y = st.y, name = "숨은 이야기 「" .. tostring(st.name) .. "」", story = true })
end
local SLACK, MINZONE, APART = 6, 20, 52
local seen = { scene = 0, gate = 0, warp = 0, spot = 0, npc = 0 }
local bad = {}
for key, sc in SCENES.scenes do
	if typeof(sc) == "table" and not string.find(key, "#") and sc.portals then
		seen.scene += 1
		local gates, warps, spots, npcs = sc.portals, sc.warps or {}, spotsOf[key] or {}, {}
		for _, v in sc.npcs or {} do
			if not (v.stone and typeof(v.face) == "table") then -- (순위가 새겨진 비석에는 말을 걸지 않는다 — sceneView.luau npcNear)
				table.insert(npcs, v)
			end
		end
		local function locked(p): boolean
			return p.done ~= nil and p.done ~= false or p.dungeon ~= nil and p.dungeon ~= false or p.weekly ~= nil and p.weekly ~= false
		end
		-- 그것(kind · item)을 보는 동안 함께 서 있는 것들에서 (x, y)의 ↑가 잡는 것
		local function pickAt(kind: string, item, x: number, y: number)
			local found = {
				warp = Pick.near("warp", warps, x, y),
				gate = Pick.near("gate", gates, x, y, function(p)
					-- 퀘스트의 자리를 보는 동안에는 잠기는 문(던전 · 보스 · 퀘스트로 열리는 문)을 세지 않는다 — 그 자리의 퀘스트를 하는 동안에는 닫혀 있다(문에 손 대기 · 그 문 앞의 일)
					return not (kind == "spot" and locked(p))
				end),
				spot = Pick.near("spot", spots, x, y, function(s)
					if kind == "spot" then
						return s == item or (s.story == true) or (item.quest ~= nil and s.quest == item.quest)
					elseif kind == "gate" and locked(item) then
						return math.abs(s.x - item.x) >= 8 -- (잠기는 문에 손을 대는 자리는 그 문이 열리면 사라진다)
					end
					return true
				end),
				npc = Pick.near("npc", npcs, x, y),
			}
			local k = Pick.first(x, found)
			return k, k and found[k]
		end
		local function check(kind: string, item, label: string)
			seen[kind] += 1
			for _, dx in { -SLACK, 0, SLACK } do
				local k, got = pickAt(kind, item, item.x + dx, item.y)
				if not (k == kind and got == item) then
					table.insert(bad, ("%s(%s): %s %d점 — 그 앞(%+d)에 서면 %s이(가) 잡힌다"):format(key, tostring(sc.name), label, item.x, dx,
						if k == nil then "아무것도 안" elseif got and (got.label or got.id or got.name) then k .. " " .. tostring(got.label or got.id or got.name) .. "(" .. tostring(got.x) .. ")" else tostring(k)))
					return
				end
			end
			local zone = 0
			for x = item.x - 31, item.x + 31 do
				local k, got = pickAt(kind, item, x, item.y)
				if k == kind and got == item then
					zone += 1
				end
			end
			if zone < MINZONE then
				table.insert(bad, ("%s(%s): %s %d점 — 그것만 잡히는 폭이 %d점뿐이다(%d점 넘어야)"):format(key, tostring(sc.name), label, item.x, zone, MINZONE))
			end
		end
		for _, p in gates do
			check("gate", p, "문 「" .. tostring(p.label) .. "」")
		end
		for _, w in warps do
			check("warp", w, "간이 포탈")
		end
		for _, s in spots do
			check("spot", s, s.name)
		end
		for _, v in npcs do
			check("npc", v, "주민 " .. tostring(v.id))
		end
		for i = 1, #gates do
			for j = i + 1, #gates do
				local a, b = gates[i], gates[j]
				if math.abs(a.y - b.y) < 8 and math.abs(a.x - b.x) < APART then
					table.insert(bad, ("%s(%s): 문 「%s」(%d) · 「%s」(%d)이 %d점 — ↑가 닿는 폭이 겹친다(%d점 넘어야)"):format(key, tostring(sc.name), tostring(a.label), a.x, tostring(b.label), b.x, math.abs(a.x - b.x), APART))
				end
			end
		end
	end
end
expect(seen.scene > 200 and seen.gate > 350 and seen.npc > 150 and seen.spot > 40 and seen.warp > 150, ("모든 장면을 봤다(장면 %d · 문 %d · 간이 포탈 %d · 자리 %d · 주민 %d)"):format(seen.scene, seen.gate, seen.warp, seen.spot, seen.npc))
for _, line in bad do
	expect(false, line)
end
expect(#bad == 0, ("그 앞에 서도 잡히지 않는 것 · 너무 붙은 것 %d곳"):format(#bad))
