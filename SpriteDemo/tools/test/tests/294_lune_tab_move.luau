-- 「달의 계승자」 — 탭이 바뀐 아이템을 옮긴다(2026-12-16 S787 — 사용자: "윤슬조각이 기타가 아니라 소비여야하는거아니야?" → 윤슬 조각 기타 → 소비 탭).
--  sim/bag.luau(unpackStacks · relocate · Bag.stuck · Bag.unstick) · sim/hero.luau(Hero.canSlot).
--  보는 것: ① 윤슬 조각 = 소비 탭 · 겹치는 수 9999 그대로 ② 예전 저장(기타 탭의 것)을 읽으면 소비 탭으로 — 같은 묶음에 더하고(잠금이 같을 때) · 빈 칸에 · 잠금 그대로
--   ③ 소비 탭이 가득하면 놓인 자리에 그대로(잃지 않는다) · Bag.stuck이 알려 준다 · Bag.unstick(넣을 곳이 받으면 비운다 · 안 받으면 그대로) ④ 창고도 같다
--   ⑤ 다른 아이템은 그대로 · 수가 줄지 않는다 ⑥ 윤슬 조각은 퀵슬롯에 놓지 않는다(물약은 그대로)
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local D = Items.data
local TOOL = Items.EXTRA.reroll.id

-- ① 윤슬 조각의 탭
local g = Items.goods(TOOL)
expect(g ~= nil and g.tab == "use" and g.kind == "reroll", "윤슬 조각 = 소비 탭")
eq(g.stack, 9999, "겹치는 수 9999 그대로(가진 묶음이 여러 칸으로 쪼개지지 않게)")

local function fresh()
	local h = Hero.new(1, "riven")
	h.level = 30
	return h
end
local function total(h, id: string, where: string?): number
	local n = 0
	for _, tab in { "use", "etc" } do
		local list = if where == "store" then h.store[tab] else h[tab]
		for i = 1, (if where == "store" then Bag.storeSize(h) else Bag.size(h)) do
			local st = list[i]
			if st and st.item == id then
				n += st.n
			end
		end
	end
	return n
end

-- ② 예전 저장: 기타 탭의 윤슬 조각(잠근 것 · 안 잠근 것) + 소비 탭에 이미 있는 윤슬 조각 · 물약
do
	local h = fresh()
	h.etc[2] = { item = TOOL, n = 30 }
	h.etc[4] = { item = TOOL, n = 5, lock = true }
	h.etc[6] = { item = "mat_ore1", n = 12 }
	h.use[1] = { item = "potion1", n = 50 }
	h.use[3] = { item = TOOL, n = 9990 } -- (9개만 더 들어간다)
	local data = Bag.pack(h)
	local h2 = fresh()
	Bag.unpack(h2, data)
	eq(h2.use[1] and h2.use[1].item, "potion1", "물약은 그 칸에 그대로")
	eq(h2.use[1].n, 50, "물약 수 그대로")
	expect(h2.use[3] and h2.use[3].item == TOOL and h2.use[3].n == 9999, "소비 탭의 같은 묶음(안 잠긴 것)에 먼저 더한다 — " .. tostring(h2.use[3] and h2.use[3].n))
	expect(h2.etc[6] and h2.etc[6].item == "mat_ore1" and h2.etc[6].n == 12, "기타 탭의 다른 것(광석)은 그대로")
	expect(not h2.etc[2] and not h2.etc[4], "기타 탭의 윤슬 조각 칸은 빈다")
	local locked, open = 0, 0
	for i = 1, Bag.size(h2) do
		local st = h2.use[i]
		if st and st.item == TOOL then
			if st.lock then
				locked += st.n
			else
				open += st.n
			end
		end
	end
	eq(locked, 5, "잠근 5개는 잠긴 채로(잠기지 않은 묶음에 섞지 않는다)")
	eq(open, 9999 + 21, "안 잠근 것: 9999 + 넘친 21개는 빈 칸에")
	eq(Bag.count(h2, TOOL), 9990 + 30 + 5, "가진 수가 줄지 않는다")
	eq(#Bag.stuck(h2), 0, "남은 것 없음")
	-- 한 번 더 저장 · 읽어도 같다
	local h3 = fresh()
	Bag.unpack(h3, Bag.pack(h2))
	eq(Bag.count(h3, TOOL), 9990 + 30 + 5, "다시 저장 · 읽어도 그대로")
end

-- ③ 소비 탭이 가득: 놓인 자리에 그대로 · Bag.stuck · Bag.unstick
do
	local h = fresh()
	for i = 1, Bag.size(h) do
		h.use[i] = { item = "potion1", n = 200 }
	end
	h.etc[3] = { item = TOOL, n = 8, lock = true }
	local h2 = fresh()
	Bag.unpack(h2, Bag.pack(h))
	expect(h2.etc[3] and h2.etc[3].item == TOOL and h2.etc[3].n == 8 and h2.etc[3].lock == true, "소비 탭이 가득하면 기타 칸에 그대로(잃지 않는다 · 잠금 그대로)")
	local st = Bag.stuck(h2)
	expect(#st == 1 and st[1].store == false and st[1].tab == "etc" and st[1].slot == 3 and st[1].item == TOOL and st[1].n == 8, "Bag.stuck이 그 묶음을 알려 준다")
	eq(Bag.unstick(h2, function() return false end), 0, "넣을 곳이 받지 않으면 그대로")
	expect(h2.etc[3] and h2.etc[3].n == 8, "(그대로 남는다)")
	local got = {}
	eq(Bag.unstick(h2, function(id, n) table.insert(got, { id, n }) return true end), 1, "넣을 곳이 받으면 하나를 내보낸다")
	expect(#got == 1 and got[1][1] == TOOL and got[1][2] == 8 and not h2.etc[3], "받은 것 = 윤슬 조각 8개 · 기타 칸은 빈다")
	eq(#Bag.stuck(h2), 0, "남은 것 없음")
	-- 남아 있는 채로 저장해도 다음에 다시 옮긴다(자리가 생기면)
	local h4 = fresh()
	for i = 1, Bag.size(h4) do
		h4.use[i] = { item = "potion1", n = 200 }
	end
	h4.etc[3] = { item = TOOL, n = 8 }
	local h5 = fresh()
	Bag.unpack(h5, Bag.pack(h4))
	h5.use[7] = false -- (물약 한 칸을 비웠다)
	local h6 = fresh()
	Bag.unpack(h6, Bag.pack(h5))
	expect(h6.use[7] and h6.use[7].item == TOOL and h6.use[7].n == 8 and not h6.etc[3], "자리가 생기면 다음에 읽을 때 소비 탭으로")
end

-- ④ 창고
do
	local h = fresh()
	h.store.etc[1] = { item = TOOL, n = 4 }
	h.store.use[2] = { item = TOOL, n = 1 }
	h.store.etc[5] = { item = "mat_ore1", n = 2 }
	local packed = Bag.packStore(h)
	local h2 = fresh()
	Bag.loadStore(h2, packed)
	eq(total(h2, TOOL, "store"), 5, "창고의 윤슬 조각 수 그대로")
	expect(h2.store.use[2] and h2.store.use[2].n == 5 and not h2.store.etc[1], "창고의 기타 탭 것은 창고 소비 탭의 같은 묶음에")
	expect(h2.store.etc[5] and h2.store.etc[5].item == "mat_ore1", "창고의 광석은 그대로")
	-- 창고의 소비 탭이 가득
	local h3 = fresh()
	for i = 1, Bag.storeSize(h3) do
		h3.store.use[i] = { item = "potion1", n = 200 }
	end
	h3.store.etc[2] = { item = TOOL, n = 3 }
	local h4 = fresh()
	Bag.loadStore(h4, Bag.packStore(h3))
	local st = Bag.stuck(h4)
	expect(#st == 1 and st[1].store == true and st[1].tab == "etc" and st[1].slot == 2 and st[1].n == 3, "창고가 가득하면 창고 기타 칸에 그대로 · Bag.stuck이 알려 준다")
	eq(Bag.unstick(h4, function() return true end), 1, "창고의 남은 것도 내보낸다")
	expect(not h4.store.etc[2], "(창고 기타 칸이 빈다)")
end

-- ⑤ 꼴이 이상한 것은 전처럼 버린다(없는 아이템 · 수가 이상한 것)
do
	local h = fresh()
	local data = Bag.pack(h)
	data.etc[1] = { "no_such_item", 3 }
	data.etc[2] = { TOOL, 0 }
	data.etc[3] = { TOOL, 2.5 }
	local h2 = fresh()
	Bag.unpack(h2, data)
	expect(not h2.etc[1] and not h2.etc[2] and not h2.etc[3] and Bag.count(h2, TOOL) == 0, "없는 아이템 · 0개 · 소수는 버린다")
end

-- ⑥ 퀵슬롯
do
	local h = fresh()
	expect(Hero.canSlot(h, "potion1") == true, "물약은 퀵슬롯에 놓는다")
	expect(Hero.canSlot(h, TOOL) == false, "윤슬 조각은 퀵슬롯에 놓지 않는다(들고 장비를 눌러야 쓰인다)")
	expect(D.BAG.tabs[table.find(D.BAG.keys, "use")] == "소비", "(가방의 소비 탭 이름)")
end
