-- 「달의 계승자」 — 태블릿(iPad) 화면(2026-10-23).
--  사용자: "현재 모바일, pc 는 괜찮은데 모바일버전으로 아이패드로 플레이할때 불편하다고하네 방법을 찾아봐"
--  보는 것: ① 화면 배율 — 폰 · PC는 전과 같다 · 터치 태블릿은 정수 배율이 화면을 6% 넘게 비우면 꽉 차게(10.2인치 iPad 1080x810: 2배 = 화면의 38% → 2.81배)
--   ② 터치 단추 — 폰은 전과 같다(k = 1) · 태블릿은 이동 패드 지름 ≤ 140점 · 모든 단추가 게임 화면 안 · 서로 겹치지 않음 · 가장 작은 단추도 44점 이상(Apple의 누르는 칸 기준)
--  화면 크기는 Roblox가 주는 점(pt — iPad 10.2인치 = 1080x810). 기기에서 재지는 못했다(제가 계산한 것).
local Stage = req("Client/lune/stage")
local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local G = req("ReplicatedStorage/shared/lune/config/game")

local function near(a, b)
	return math.abs(a - b) < 1e-6
end

-- ① 배율
do
	local s, us = Stage.scalesFor(1920, 1080, false)
	expect(s == 5 and near(G.VIEW_W * s / us, UI.grid.max.w), ("PC 1080p: 5배 · 화면 틀 = 가장 큰 격자 %d점(2026-12-03 「Pc기준 ui너무크다」 — 전: 2배 · 960점) — %.3f배"):format(UI.grid.max.w, us))
	s, us = Stage.scalesFor(1600, 900, false)
	expect(s == 4 and near(G.VIEW_W * s / us, UI.grid.max.w), "PC 900p: 화면 틀 = 가장 큰 격자(전: 768점)")
	-- 2026-12-18 S798h 「(다)」(사용자 "그럼 다 로 진행해봐"): 정수 배율이 화면을 6% 넘게 비우는 PC 창은 한 단계 큰 정수 배율로 키우고 넘치는 둘레를 자른다 —
	--  게임 세계가 어느 쪽으로든 CUT_MAX(8%)보다 많이 잘리면 전처럼(S667) 꽉 채운다(소수 배율)
	local cut
	s, us, cut = Stage.scalesFor(2560, 1440, false)
	expect(s == 7 and cut == true and near(G.VIEW_W * s / us, UI.grid.max.w), ("PC 1440p: 6.67배(점이 6 · 7화소로 섞임)가 아니라 7배로 키우고 둘레를 자른다(가로 · 세로 4.8%%) — %s배"):format(tostring(s)))
	s, us, cut = Stage.scalesFor(1366, 768, false)
	expect(near(s, 768 / G.VIEW_H) and not cut and us >= 1 and near(G.VIEW_W * s / us, UI.grid.max.w), ("PC 768p 노트북: 4배면 11%%가 잘려 전처럼 꽉 차게 %.3f배 · 화면 틀 = 가장 큰 격자(S667)"):format(s))
	-- 최대화한 창(2026-12-07 S667 사용자 "f11키를 굳이 눌러야 확대가되거든? 그냥 처음부터 확대로시작하게해줘"): 1920x1080 화면에서 창 안쪽 약 1916x1010
	s, us, cut = Stage.scalesFor(1916, 1010, false)
	expect(s == 5 and cut == true and near(G.VIEW_W * s / us, UI.grid.max.w), ("PC 최대화 창 1916x1010: 4.68배가 아니라 5배(1920x1080)로 키우고 위아래 7점씩을 자른다 — %s배"):format(tostring(s)))
	s, us, cut = Stage.scalesFor(1920, 1080, false)
	expect(s == 5 and not cut, "PC 1080p 전체 화면: 5배가 꽉 차므로 자르지 않는다")
	s, us, cut = Stage.scalesFor(1916, 960, false)
	expect(not cut and near(s, 960 / G.VIEW_H), ("창 1916x960: 5배면 세로 11%%가 잘려 꽉 차게 %.3f배"):format(s))
	s = Stage.scalesFor(2560, 1369, false)
	expect(s == 6, "PC 1440p 최대화 창 2560x1369: 6배가 화면의 95%라 정수 그대로")
	s, us = Stage.scalesFor(1920, 1080, true)
	expect(s == 5 and us == 2, "터치 PC 1080p: 손가락 단추가 작아지지 않게 화면 틀 2배(전과 같다)")
	s = Stage.scalesFor(1920, 1080, true)
	expect(s == 5, "터치 PC 1080p: 정수 배율이 꽉 차므로 그대로 5배")
	local ps, pus = Stage.scalesFor(844, 390, true)
	local qs, qus = Stage.scalesFor(844, 390, false)
	expect(near(ps, qs) and near(pus, qus) and ps < 2, "폰(844x390): 터치든 아니든 전과 같다(꽉 차게)")
	s, us, cut = Stage.scalesFor(1080, 810, false)
	expect(s == 3 and cut == true, "1080x810을 PC로 셈하면 3배로 키우고 좌우를 자른다(가로 6.25% — S798h · 전: 2.81배 S667 · 그 전: 2배 · 화면의 38%)")
	local ts, _, tcut = Stage.scalesFor(1916, 1010, true)
	expect(not tcut and near(ts, 1010 / G.VIEW_H), "터치 화면은 자르지 않는다(전과 같다 — 터치 단추가 게임 세계의 자리에 놓인다)")
	s, us = Stage.scalesFor(1080, 810, true)
	expect(near(s, 1080 / G.VIEW_W) and near(G.VIEW_W * s / us, UI.grid.w), ("iPad 10.2인치(터치): 가로를 꽉 채운다 — %.3f배 · 화면 틀 %d점"):format(s, G.VIEW_W * s / us))
	s = Stage.scalesFor(1180, 820, true)
	expect(s == 3, "iPad Air 11인치: 3배가 화면의 98%라 정수 그대로")
	s = Stage.scalesFor(1366, 1024, true)
	expect(near(s, 1366 / G.VIEW_W), "iPad Pro 12.9인치: 꽉 차게")
	s = Stage.scalesFor(1133, 744, true)
	expect(near(s, 1133 / G.VIEW_W), "iPad mini: 꽉 차게")
end

-- ② 단추
local function rects(k)
	local out = {}
	for _, t in UI.touch do
		if t.kind == "pad" or t.slot or t.act then -- 누르는 단추만(hud = 폰 화면의 보스 체력 · 버프 같은 자리는 단추가 아니다)
			local x, y, w, h = Layout.touchRect(t, k, G.VIEW_W, G.VIEW_H)
			table.insert(out, { t = t, x = x, y = y, w = w, h = h })
		end
	end
	return out
end
do
	local phone = Stage.scalesFor(844, 390, true)
	eq(Layout.touchK(phone, UI.touch), 1, "폰: 단추 그대로(k = 1)")
	for _, r in rects(1) do
		expect(near(r.x, r.t.x) and near(r.y, r.t.y) and near(r.w, r.t.w), "k = 1이면 자리 · 크기가 전과 같다 " .. tostring(r.t.no))
	end
	for _, dev in { { "iPad 10.2", 1080, 810 }, { "iPad Pro 12.9", 1366, 1024 }, { "iPad mini", 1133, 744 }, { "iPad Air 11", 1180, 820 } } do
		local s = Stage.scalesFor(dev[2], dev[3], true)
		local k = Layout.touchK(s, UI.touch)
		local list = rects(k)
		local smallest = math.huge
		for _, r in list do
			expect(r.x >= -0.01 and r.y >= -0.01 and r.x + r.w <= G.VIEW_W + 0.01 and r.y + r.h <= G.VIEW_H + 0.01, dev[1] .. ": 단추가 게임 화면 안 " .. tostring(r.t.no))
			smallest = math.min(smallest, math.min(r.w, r.h) * s)
			if r.t.kind == "pad" then
				expect(r.w * s <= Layout.TOUCH_PAD_MAX + 0.01, ("%s: 이동 패드 지름 %.0f점 ≤ %d"):format(dev[1], r.w * s, Layout.TOUCH_PAD_MAX))
			end
		end
		expect(smallest >= 44, ("%s: 가장 작은 단추 %.0f점 ≥ 44점"):format(dev[1], smallest))
		for i = 1, #list do
			for j = i + 1, #list do
				local a, b = list[i], list[j]
				local overlap = a.x < b.x + b.w - 0.01 and b.x < a.x + a.w - 0.01 and a.y < b.y + b.h - 0.01 and b.y < a.y + a.h - 0.01
				expect(not overlap, ("%s: 단추 %s · %s가 겹치지 않는다"):format(dev[1], tostring(a.t.no), tostring(b.t.no)))
			end
		end
	end
end

-- ③ 「페이지」 단추(1/3)는 큰 화면에서도 스킬 칸의 무리 곁에 있다(2026-11-30 사용자 "버튼 넘길수있는 1/3 버튼이 가운데 생기는버그가 있어, 패드류 에서 생기는거같은데"):
--  설계의 자리는 가운데 줄 바로 왼쪽이라, 쪽을 못 박지 않으면 혼자 왼쪽 구석으로 모여 무리에서 떨어진다 — touch.luau가 side를 넣는다(오른쪽 · 왼손 배치면 왼쪽)
do
	local page, near12
	for _, t in UI.touch do
		if t.act == "page" then
			page = t
		elseif t.slot == 12 then
			near12 = t
		end
	end
	expect(page ~= nil and near12 ~= nil, "「페이지」 단추와 칸 12가 있다")
	local k = Layout.touchK(Stage.scalesFor(1366, 1024, true), UI.touch)
	expect(k < 1, "iPad Pro: 단추가 줄어든다")
	local gap0 = near12.x - (page.x + page.w) -- 설계의 틈
	local sx = Layout.touchRect(near12, k, G.VIEW_W, G.VIEW_H)
	local bare = table.clone(page)
	local bx, _, bw = Layout.touchRect(bare, k, G.VIEW_W, G.VIEW_H)
	expect(sx - (bx + bw) > gap0 * 3, "쪽을 못 박지 않으면 무리에서 멀리 떨어진다(고치기 전의 모습)")
	local fixed = table.clone(page)
	fixed.side = "right"
	local px, _, pw = Layout.touchRect(fixed, k, G.VIEW_W, G.VIEW_H)
	expect(math.abs((sx - (px + pw)) - gap0 * k) < 0.01, "side = right: 칸 12와의 틈이 줄어든 배만큼 그대로다")
	local lefty = table.clone(page)
	lefty.x, lefty.side = G.VIEW_W - page.x - page.w, "left"
	local lx = Layout.touchRect(lefty, k, G.VIEW_W, G.VIEW_H)
	expect(math.abs(lx - lefty.x * k) < 0.01, "왼손 배치(side = left): 왼쪽 구석으로 모인다")
end
