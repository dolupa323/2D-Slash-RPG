-- 뽑기 상자 다섯을 기간 없이 함께 판다(2027-01-01 S942) — 진짜 게임 전체에서 보통 플레이어(관리자가 아닌 사람) · PC와 폰
--  사용자: "윤슬도 판매재개야 리디자인품목들 / 가지고있던 유저들 적용되야하고 / 상자 기간없이 종류만다르게 둘다 동시출시야 / 뿔도 염색 바로 상자 출시할거고"
--  (그 전 — 2026-12-31 S923 「지금 퍼블리시에서 출시안할거야」로 닫아 둔 것이 보이지 않는지 보던 시험이었다. 지금은 닫아 둔 것이 없다)
--  ① 달빛 상점의 꾸밈 탭 · 「뽑기 상자」 분류에 다섯이 모두 있고 날짜 글이 없다 ② 카드의 「구매」 → 수량 창 「구매」를 눌러 산다(값만큼만 빠지고 그 상자의 것이 들어온다)
--  ③ 두 달 · 석 달 뒤에도 다섯 모두 팔고 있다 ④ 예전에 윤슬 탈것을 뽑아 둔 계정: 저장했다 읽어도 그대로이고, 타면 새로 그린 그림이다
local SELL = { { "wskinbox", 399, "wskins" }, { "wskinbox2", 399, "wskins" }, { "hornbox", 299, "horns" }, { "mountbox2", 499, "mounts" }, { "mountbox", 499, "mounts" } }
for _, mode in { "pc", "ph" } do
	local g = SCREEN_GAME({ seed = 364, who = "riven", levels = { riven = 120 } })
	local rig, World = g.rig, g.World
	local ME = rig.player
	if mode == "ph" then
		rig.touchMode(true)
		rig.resize(832, 419)
	end
	local BM = g.creq("ReplicatedStorage/shared/lune/data/bm.generated")
	local CHARS = g.creq("ReplicatedStorage/shared/lune/data/chars.generated")
	local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
	local Winter = g.sreq("ReplicatedStorage/shared/lune/sim/winter")
	local CashWindow = g.creq("Client/lune/ui/cashWindow")
	eq(#BM.shop.hold.ids, 0, "닫아 둔 상자가 없다")
	local PROD = {}
	for _, p in BM.products do
		PROD[p.id] = p
	end
	for _, e in SELL do
		local p = PROD[e[1]]
		expect(p ~= nil and p.sale == nil and Cash.ready(p) and Cash.giftable(p.id) and Cash.lunaPrice(p.id) == e[2], e[1] .. ": 기간 없이 팔고 · 선물할 수 있다 · " .. e[2] .. " 루나")
	end

	rig.run(3)
	for _ = 1, 8 do
		if not g.Windows.closeTop() then
			break
		end
	end
	World.jump(ME, "town")
	rig.run(3)
	local s = World.session(ME)
	s.hero.god = true

	local Shop = g.creq("Client/lune/cashShop")
	local text = g.creq("Client/modules/ui/pixelText")
	local kept, newText = {}, text.new -- (그려 둔 글의 목록은 약한 표라 청소되면 빠진다 — 시험 동안 붙들어 둔다)
	text.new = function(...)
		local label = newText(...)
		table.insert(kept, label)
		return label
	end
	local function shown(inst): boolean
		local at = inst
		while at do
			if at:IsA("GuiObject") and not at.Visible then
				return false
			end
			at = at.Parent
		end
		return true
	end
	local function lines(): { [string]: boolean }
		local out = {}
		for inst, line in text.Texts() do
			if shown(inst) and string.find(rig.fullName(inst), ".Card", 1, true) then -- (상점 카드의 글만 — 뒤에 가려진 게임 화면의 「버닝은 2월 10일까지」 같은 안내는 빼고)
				out[line] = true
			end
		end
		return out
	end
	local function press(name: string): boolean
		local b = g.findButton(name)
		if b then
			rig.press(b.x, b.y)
			rig.run(0.6)
		end
		return b ~= nil
	end
	s.acct.bm.luna = 10000 -- (들어가기 전에 충전해 둔 사람)
	rig.ctask.spawn(Shop.enter, g.state.shopCtx)
	rig.run(4)

	-- ① 보인다
	local tab = 0
	for i, t in BM.shop.tabs do
		if t[1] == "look" then
			tab = i
		end
	end
	for _, where in { "Tab_look", "Chip_box" } do
		expect(press(where), mode .. " " .. where .. ": 누른다")
		local seen = lines()
		for _, e in SELL do
			expect(seen[PROD[e[1]].name], ("%s %s: 「%s」이 보인다"):format(mode, where, PROD[e[1]].name))
		end
		for line in seen do
			expect(string.find(line, "월 %d+일까지") == nil, mode .. " " .. where .. ": 날짜가 없다 — " .. line)
		end
	end

	-- ② 카드의 「구매」 → 수량 창 「구매」(작은 분류 「뽑기 상자」에서 · 카드의 차례 = 작은 분류의 ids)
	local order = nil
	for _, q in BM.shop.sub.look do
		if q.id == "box" then
			order = q.ids
		end
	end
	local function count(key: string): number
		local c, n = s.acct.bm, 0
		for id in c[key] do
			n += Cash.count(c, id)
		end
		return n
	end
	local GachaView = g.creq("Client/lune/ui/gachaView")
	for _, e in SELL do
		local id, luna, key = table.unpack(e)
		local at = table.find(order, id)
		expect(at ~= nil, id .. ": 「뽑기 상자」 분류에 있다")
		local was, have = count(key), s.acct.bm.luna
		local before = {}
		for k in s.acct.bm[key] do
			before[k] = Cash.count(s.acct.bm, k)
		end
		-- 아래쪽 카드는 목록을 내려야 보인다
		local hit = g.findButton(".Card" .. at .. ".Act")
		if not hit then
			local first = g.findButton(".Card1.")
			local d = first and first.t
			while d and not d:IsA("ScrollingFrame") do
				d = d.Parent
			end
			if d then -- (손가락으로 미는 것과 같이 카드 한 줄씩 내린다)
				d.CanvasPosition = Vector2.new(0, (at // 2) * 90)
			end
			rig.run(0.4)
			hit = g.findButton(".Card" .. at .. ".Act")
		end
		expect(hit ~= nil, mode .. " " .. id .. ": 카드의 「구매」를 누를 수 있다")
		if hit then
			rig.press(hit.x, hit.y)
			rig.run(0.6)
			expect(press(".Yes"), mode .. " " .. id .. ": 수량 창의 「구매」")
			rig.run(1)
			eq(s.acct.bm.luna, have - luna, mode .. " " .. id .. ": 값 " .. luna .. " 루나만 빠진다")
			eq(count(key), was + 1, mode .. " " .. id .. ": 하나가 들어온다")
			local got, inPool = nil, false
			for k in s.acct.bm[key] do
				if Cash.count(s.acct.bm, k) ~= (before[k] or 0) then
					got = k
				end
			end
			for _, o in BM.boxes[id].pool do
				inPool = inPool or o[1] == got
			end
			expect(inPool, mode .. " " .. id .. ": 그 상자의 것 — " .. tostring(got))
			expect(GachaView.isOpen(), mode .. " " .. id .. ": 뽑기 연출이 뜬다")
			rig.run(7)
			GachaView.close()
			rig.run(0.4)
		end
	end

	-- ③ 날짜가 지나도 판다(관리자의 「이벤트 날짜 미리 보기」로 날을 옮겨 본다)
	s.acct.wn = s.acct.wn or Winter.new()
	for _, day in { 0, 35, 70, 100 } do
		s.acct.wn.shift = day * 86400
		local rows = {}
		for _, r in CashWindow.rows(Cash.view(s.acct, Winter.clock(), nil, 120, nil, nil, s.hero), tab) do
			rows[r.id] = r
		end
		for _, e in SELL do
			local r = rows[e[1]]
			expect(r ~= nil and r.state == "buy" and (r.count == nil or r.count == ""), ("%d일 뒤 %s: 진열 · 구매 · 날짜 없음"):format(day, e[1]))
			expect((Cash.canBuy(s.acct, e[1], Winter.clock(), 0, 6)), ("%d일 뒤 %s: 살 수 있다"):format(day, e[1]))
		end
	end
	s.acct.wn.shift = nil
	Shop.leave(g.state.shopCtx)
	rig.run(5)

	-- ④ 예전에 윤슬 탈것을 뽑아 둔 계정(저장본 → 읽기 → 탄다)
	local c = s.acct.bm
	table.clear(c.mounts)
	for _, o in BM.boxes.mountbox.pool do
		c.mounts[o[1]] = true
	end
	local back = Cash.unpack(Cash.pack(c), 6)
	for _, o in BM.boxes.mountbox.pool do
		expect(back.mounts[o[1]] == true, o[1] .. ": 가지고 있던 것이 그대로다")
	end
	for _, id in { "mount_jelly", "mount_whale", "mount_serpent", "mount_cloud" } do
		rig.from(ME, "Cash", "ride", id)
		rig.run(0.8)
		eq(s.acct.bm.mount, id, mode .. " " .. id .. ": 탄다")
		eq(#CHARS.chars[id].clips.run.frames, 24, id .. ": 새로 그린 그림(달리기 24장)")
		rig.from(ME, "Cash", "ride", false)
		rig.run(0.4)
	end
	eq(#rig.order, 0, mode .. ": 화면 오류가 없다 " .. tostring(rig.order[1]))
	text.new = newText
	g.close()
end
