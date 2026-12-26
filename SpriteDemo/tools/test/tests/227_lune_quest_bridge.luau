-- 퀘스트만으로 Lv.91까지(2026-12-02 — 유저 의견 「메인 퀘스트 공백」 → 사용자 "퀘스트는 90렙정도꺼지 이어지게해" · 공방 design/questplay.js의 BRIDGE_TO)
--  가상의 사람: 튜토리얼 뒤 Lv.2에서 메인 퀘스트를 차례로 · 그 사이에 받을 수 있는 다른 퀘스트(부탁 · 도시 · 전직 …)를 모두 한다(일일 의뢰 · 버닝 · 쿠폰 없음 · 사냥은 퀘스트가 시키는 「잡기」 · 「모으기」(평균 마리)만).
--  ① Lv.91 이하의 메인은 모두 사냥 없이 그 레벨이 되어 받는다 ② 그 위(Lv.98 「분화구의 깃발」부터)는 그대로 사냥의 구간 — 메인의 경험치가 적다(2026-10-24 MAIN_XP)
local Q = req("ReplicatedStorage/shared/lune/data/quests.generated")
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local BRIDGE_TO = 91
local list = Q.list
local done = {}
local L, xp = 2, 0
local function gain(v)
	xp += v
	while L < 200 and xp >= N.xpNeed(L) do
		xp -= N.xpNeed(L)
		L += 1
	end
end
local function doQuest(q)
	local s = 0
	for _, st in q.steps or {} do
		if st.type == "kill" then
			s += (st.n or 0) * N.mobXp(q.lv or 1)
		elseif st.type == "gather" and (st.pct or 0) > 0 then
			s += (st.n or 0) / (st.pct / 100) * N.mobXp(q.lv or 1) -- (모으기 = 평균 n / 확률 마리를 잡는다)
		end
	end
	gain(s + ((q.reward and q.reward.xp) or 0))
	done[q.id] = true
end
local function sweep()
	local again = true
	while again do
		again = false
		for _, q in list do
			if not done[q.id] and q.playable ~= false and not q.cls and q.kind ~= "main" and q.kind ~= "daily" and (q.lv or 1) <= L and (not q.after or done[q.after]) then
				doQuest(q)
				again = true
			end
		end
	end
end
local mains, gaps = 0, 0
for _, q in list do
	if q.kind == "main" and q.playable ~= false and not q.cls then -- (아르테의 줄은 시험 328)
		sweep()
		if (q.lv or 1) <= BRIDGE_TO then
			mains += 1
			if (q.lv or 1) > L then
				gaps += 1
				expect(false, ("%s 「%s」(Lv.%d): 퀘스트만으로 Lv.%d — 사냥 없이 닿지 않는다"):format(q.id, q.name, q.lv, L))
			end
		elseif q.lv >= 98 and q.lv <= 150 then
			-- 그 위는 메인의 경험치가 그 레벨의 한 레벨의 몇 %뿐(사냥의 구간 — 2026-10-24)
			expect((q.reward.xp or 0) <= N.xpNeed(q.lv) * 0.5, ("%s 「%s」(Lv.%d): Lv.91 위의 메인은 경험치가 적다(%d / 한 레벨 %d)"):format(q.id, q.name, q.lv, q.reward.xp or 0, N.xpNeed(q.lv)))
		end
		if (q.lv or 1) > L then
			-- (그 위의 구간: 사냥으로 그 레벨까지 채운다고 친다)
			while L < q.lv do
				gain(N.xpNeed(L) - xp)
			end
		end
		doQuest(q)
	end
end
expect(mains >= 30, ("Lv.91 이하의 메인을 셌다(%d)"):format(mains))
eq(gaps, 0, "Lv.91 이하의 메인은 모두 퀘스트만으로 받는다")
print(("[bridge] Lv.%d 이하 메인 %d개 · 공백 %d"):format(BRIDGE_TO, mains, gaps))
