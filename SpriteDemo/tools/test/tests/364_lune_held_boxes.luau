-- 아직 내놓지 않은 상자 셋(무기 스킨 · 염색 · 질주 탈것)이 플레이어에게 보이지 않는다(2026-12-31 S923)
--  사용자: "일단 무기스킨, 염색, 탈것새로운상자 다  일단 유저한테 안보이게 지금 퍼블리시에서 출시안할거야"
--  진짜 게임 전체에서(보통 플레이어 · PC와 폰): 달빛 상점의 모든 탭 · 작은 분류를 눌러 화면의 글을 읽는다 · 사기 · 선물 · 여러 개 사기를 서버에 바로 보낸다 · 시즌 2의 날에도
local HELD = { "wskinbox", "wskinbox2", "hornbox", "mountbox2" }
for _, mode in { "pc", "ph" } do
	local g = SCREEN_GAME({ seed = 364, who = "riven", levels = { riven = 120 } })
	local rig, World = g.rig, g.World
	local ME = rig.player
	if mode == "ph" then
		rig.touchMode(true)
		rig.resize(832, 419)
	end
	local BM = g.creq("ReplicatedStorage/shared/lune/data/bm.generated")
	local DYE = g.creq("ReplicatedStorage/shared/lune/data/dye.generated")
	local RIDE = g.creq("ReplicatedStorage/shared/lune/data/ride.generated")
	local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
	local Winter = g.sreq("ReplicatedStorage/shared/lune/sim/winter")
	eq(#BM.shop.hold.ids, #HELD, "닫아 둔 상자의 수")

	-- 보이면 안 되는 이름: 상자 셋(시즌 둘) · 그 안의 무기 스킨 17 · 염색 27 · 탈것 8
	local bad = {}
	for _, p in BM.products do
		if table.find(HELD, p.id) then
			table.insert(bad, p.name)
			expect(not Cash.ready(Cash.product(p.id)) and not Cash.giftable(p.id), p.id .. ": 팔지 않는다 · 선물할 수 없다")
		end
	end
	for _, q in DYE.skins do
		if (q.season or 0) > 0 then
			table.insert(bad, q.name)
		end
	end
	for _, o in BM.boxes.hornbox.pool do
		for _, q in DYE.horns.list do
			if q.id == o[1] then
				table.insert(bad, q.name)
			end
		end
	end
	for _, q in RIDE.mounts do
		if q.box == "mountbox2" then
			table.insert(bad, q.name)
		end
	end
	eq(#bad, 4 + 17 + 27 + 8, "살필 이름의 수")
	for _, t in { "유저참여형", "무기 스킨", "염색을 누르면" } do
		table.insert(bad, t)
	end

	local Shop = g.creq("Client/lune/cashShop")
	local text = g.creq("Client/modules/ui/pixelText")
	-- (그려 둔 글의 목록은 약한 표라 청소되면 화면에 있어도 빠진다 — 시험 동안 붙들어 둔다: 2026-12-31 S923)
	local kept, newText = {}, text.new
	text.new = function(...)
		local label = newText(...)
		table.insert(kept, label)
		return label
	end
	local function shown(inst): boolean -- 화면에 보이는가(저와 위의 칸이 모두 켜져 있다)
		local at = inst
		while at do
			if at:IsA("GuiObject") and not at.Visible then
				return false
			end
			at = at.Parent
		end
		return true
	end
	rig.ctask.spawn(Shop.enter, g.state.shopCtx)
	rig.run(4)
	local function look(where: string)
		local texts = 0
		for inst, line in text.Texts() do
			if not shown(inst) then
				continue
			end
			texts += 1
			for _, w in bad do
				expect(string.find(line, w, 1, true) == nil, ("%s %s: 「%s」이 보인다 — %s"):format(mode, where, w, line))
			end
		end
		return texts
	end
	local pressed = 0
	for _, t in BM.shop.tabs do
		local b = g.findButton("Tab_" .. t[1])
		if b then
			rig.press(b.x, b.y)
			rig.run(0.8)
			pressed += 1
			expect(look(t[2]) > 3, mode .. " " .. t[2] .. ": 화면의 글을 읽었다")
		end
	end
	expect(pressed >= 5, mode .. ": 상점의 탭을 눌렀다 — " .. pressed)
	local b = g.findButton("Tab_look")
	rig.press(b.x, b.y)
	rig.run(0.8)
	local chips = 0
	for _, q in BM.shop.sub.look do
		local c = g.findButton("Chip_" .. q.id)
		if c then
			rig.press(c.x, c.y)
			rig.run(0.5)
			look("꾸밈 — " .. q.name)
			chips += 1
		end
	end
	eq(chips, #BM.shop.sub.look, mode .. ": 꾸밈 탭의 작은 분류를 모두 눌렀다")
	local CashWindow = g.creq("Client/lune/ui/cashWindow")
	for tab, t in BM.shop.tabs do
		if t[1] ~= "luna" and t[1] ~= "box" then
			for _, gift in { false, true } do
				for _, r in CashWindow.rows(g.state.cash, tab, gift) do
					expect(table.find(HELD, r.id) == nil, ("%s %s(선물 %s): %s가 줄에 있다"):format(mode, t[2], tostring(gift), r.id))
				end
			end
		end
	end

	if mode == "pc" then -- 견줌: 열어 놓으면 같은 방법으로 상자의 이름이 읽힌다(못 보고 지나친 것이 아니다)
		local was = table.clone(BM.shop.rows.look)
		g.openHeld()
		rig.from(ME, "Cash", "view")
		rig.run(1)
		local t = g.findButton("Tab_conv")
		rig.press(t.x, t.y)
		rig.run(0.6)
		t = g.findButton("Tab_look")
		rig.press(t.x, t.y)
		rig.run(0.8)
		local seen = 0
		for inst, line in text.Texts() do
			if shown(inst) and (line == "염색 뽑기 상자" or line == "질주 탈것 상자") then
				seen += 1
			end
		end
		expect(seen >= 2, "열어 놓으면 상자의 이름이 읽힌다 — " .. seen)
		for _, req in { g.sreq, g.creq } do -- 도로 닫는다
			local D = req("ReplicatedStorage/shared/lune/data/bm.generated")
			for _, p in D.products do
				if table.find(HELD, p.id) then
					p.built = false
				end
			end
			table.clear(D.shop.rows.look)
			for _, id in was do
				table.insert(D.shop.rows.look, id)
			end
		end
	end

	-- 서버에 바로 보내도 사지지 않는다(시즌 2의 날 · 시즌이 다 끝난 날에도)
	local s = g.session()
	local c = s.acct.bm
	local names = { "wskins", "horns", "mounts" }
	local before = {}
	for _, k in names do
		before[k] = #Cash.skinList(c[k] or {})
	end
	for _, day in { 0, 35, 70 } do
		s.acct.wn = s.acct.wn or Winter.new()
		s.acct.wn.shift = day * 86400
		for _, id in HELD do
			c.luna = 5000
			rig.from(ME, "Cash", "buy", id)
			rig.run(0.5)
			rig.from(ME, "Cash", "buy", { id = id, n = 10 })
			rig.run(0.5)
			eq(c.luna, 5000, ("%s: %d일 뒤에도 사지지 않는다"):format(id, day))
			local ok = Cash.payGift(s.acct, id, 5, "가나", "r" .. day .. id, Winter.clock())
			expect(ok == false and c.luna == 5000, id .. ": 선물할 수 없다")
		end
	end
	s.acct.wn.shift = nil
	for _, k in names do
		eq(#Cash.skinList(c[k] or {}), before[k], k .. ": 받은 것이 없다")
	end
	g.close()
end
