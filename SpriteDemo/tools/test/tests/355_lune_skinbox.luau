-- 「무기 스킨 뽑기 상자」 · 「염색 뽑기 상자」를 진짜 게임 전체에서(2026-12-30 S914)
--  사용자: "이제 이걸 염색뽑기상자, 무기스킨 뽑기상자를 만들어서 넣을거고, 설명에 유저참여형이라고적어주면되고, 다른 뽑기상자처럼 등급정해서 확률 차등두면된다
--   그리고 잔재 라이딩 어드민기능으로 받을수있게해야해 그리고 이제 윤슬 탈것상자 판매 종료시키고, 무기스킨뽑기상자는 399루나나 염색뽑기상자는 299루나" · "뿔은 뿔 원본모양이 바뀌면안되는거고"
--  ① 자료: 값 · 유저참여형 · 등급마다의 확률(합 100 · 높은 등급일수록 낮다) · 이름 · 아이콘 · 용머리 · 판의 자리 ② 윤슬 탈것 상자: 12-30 판매 종료 → 2027-01-01 S942 다시 판다(사용자 "윤슬도 판매재개야 리디자인품목들") · 가진 것 · 안 연 상자는 그대로
--  ③ 루나로 산다 → 값만큼 빠진다 · 가진 수 · 바로 낀다 · 캐릭터마다 · 저장 · 꺼내 팔기 ④ 화면: 내 그림 · 다른 사람 · 여섯 직업의 모든 동작 · 뿔 밖에는 색을 입히지 않는다 ⑤ 가방 · 상점 · 뽑기 연출 ⑥ 관리자의 잔재 라이딩
local g = SCREEN_GAME({ seed = 355, who = "riven", admin = true, levels = { riven = 120 } })
local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
local ME = rig.player
local DYE = g.sreq("ReplicatedStorage/shared/lune/data/dye.generated")
local BM = g.sreq("ReplicatedStorage/shared/lune/data/bm.generated")
local KIT = g.sreq("ReplicatedStorage/shared/lune/data/kit.generated")
local CHARS = g.sreq("ReplicatedStorage/shared/lune/data/chars.generated")
local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
local Gacha = g.sreq("ReplicatedStorage/shared/lune/sim/gacha")
local Items = g.sreq("ReplicatedStorage/shared/lune/sim/items")
local Odds = g.sreq("ReplicatedStorage/shared/lune/ui/odds")
local PROD = {}
for _, p in BM.products do
	PROD[p.id] = p
end

-- ① 자료
local Q = {}
do
	for _, list in { DYE.skins, DYE.horns.list } do
		for _, q in list do
			Q[q.id] = q
		end
	end
	for _, e in { { "wskinbox", 399, "wskin", 9, "무기 상자 1" }, { "wskinbox2", 399, "wskin", 9, "무기 상자 2" }, { "hornbox", 299, "horn", 27, "염색 상자" } } do
		local id, luna, kind, n, name = table.unpack(e)
		local p, b = PROD[id], Gacha.box(id)
		expect(p ~= nil and p.name == name and Cash.lunaPrice(id) == luna and p.random == true and Cash.ready(p), id .. ": 이름 · 값 " .. luna .. " 루나 · 판다")
		expect(string.find(p.line, "유저참여형", 1, true) ~= nil, id .. ": 설명에 「유저참여형」 — " .. p.line)
		expect(table.find(BM.shop.rows.look, id) ~= nil, id .. ": 꾸밈 탭에 있다")
		expect(b.kind == kind and #b.pool == n, id .. ": " .. n .. "가지")
		local sum, by = 0, {}
		for _, o in Gacha.odds(id) do
			local q = Q[o.id]
			sum += o.pct
			expect(q ~= nil and DYE.horns.grades[q.grade] ~= nil, o.id .. ": 등급이 있다")
			by[q.grade] = by[q.grade] or o.pct
			expect(math.abs(by[q.grade] - o.pct) < 1e-9, o.id .. ": 같은 등급은 같은 확률")
			expect(o.rare == (q.grade == "unique" or q.grade == "legendary"), o.id .. ": 금빛 = 유니크 · 레전드리")
			local goods = Items.goods("bm_cos_" .. o.id)
			expect(goods ~= nil and goods.icon == o.id and goods.name == q.name, o.id .. ": 경매장 물건 · 제 아이콘")
			expect(KIT.parts.icons.icons[o.id] ~= nil and KIT.parts.pics.icons[o.id] ~= nil, o.id .. ": 아이콘 그림")
			if kind == "wskin" then
				expect(CHARS.chars["pfx_sl_minihead_" .. string.sub(o.id, 7)] ~= nil, o.id .. ": 살라맨더의 용머리")
			end
		end
		expect(math.abs(sum - 100) < 1e-6, id .. ": 확률의 합 100 — " .. sum)
		if kind == "wskin" then -- (2027-01-01 S941 사용자 "캐시무기는 유저참여형상자 1.2 로 나누어서 등급,확률 정하고": 두 상자의 꼴이 같다 — 레어 셋 19 · 에픽 셋 8 · 유니크 둘 7 · 레전드리 하나 5)
			for grade, want in { rare = 19, epic = 8, unique = 7, legendary = 5 } do
				expect(math.abs((by[grade] or 0) - want) < 1e-6, id .. ": " .. grade .. " 하나의 확률 " .. want .. "% — " .. tostring(by[grade]))
			end
		end
		expect(by.rare > by.epic and by.epic > by.unique and by.unique > by.legendary, id .. ": 등급이 높을수록 확률이 낮다")
		local rows = Odds.box(id, nil).rows
		expect(#rows == n and string.find(rows[1][1], "레어", 1, true) ~= nil, id .. ": 확률 창에 이름 · 등급이 모두")
	end
end

do -- 사용자가 정한 등급(2027-01-01 S942 "밤하늘이 유니크,달빛이 레전드리 / 수묵이 유니크,핓빛심장이 레전")
	for id, grade in { wskin_night = "unique", wskin_moon = "legendary", wskin_ink = "unique", wskin_heart = "legendary" } do
		eq(Q[id].grade, grade, id .. ": 사용자가 정한 등급")
	end
end

-- ①-2 두 상자에 나뉜 무기 스킨(2026-12-30 S915 시즌 1 · 2 → 2027-01-01 S942 사용자 "상자 기간없이 종류만다르게 둘다 동시출시야": 기간이 없다 · 함께 판다)
do
	for _, id in { "wskinbox", "wskinbox2", "hornbox", "mountbox", "mountbox2" } do
		expect(PROD[id].sale == nil and Cash.onSale(PROD[id], 0) and Cash.onSale(PROD[id], 4e9), id .. ": 기간 없이 늘 판다")
	end
	-- (기간 판매의 셈은 남아 있다 — 상품에 sale = { from?, till }를 적으면 그 기간만)
	local test = { sale = { from = 1000, till = 2000 } }
	expect(not Cash.onSale(test, 999) and Cash.onSale(test, 1000) and Cash.onSale(test, 1999) and not Cash.onSale(test, 2000), "기간을 적은 상품은 그 기간만")
	local seen, sums = {}, {}
	for n, id in { "wskinbox", "wskinbox2" } do
		sums[n] = {}
		for _, o in Gacha.odds(id) do
			expect(seen[o.id] == nil, o.id .. ": 한 상자에만 있다")
			seen[o.id] = true
			local q = Q[o.id]
			eq(q.season, n, o.id .. ": 상자의 번호")
			sums[n][q.grade] = (sums[n][q.grade] or 0) + o.pct
		end
		for grade, want in { rare = 57, epic = 24, unique = 14, legendary = 5 } do
			expect(math.abs((sums[n][grade] or 0) - want) < 1e-6, ("상자 %d %s의 합 %d%%"):format(n, grade, want))
		end
	end
	for _, q in DYE.skins do
		expect(not q.box or seen[q.id] or q.event == true, q.id .. ": 두 상자 가운데 하나에 있다(이벤트의 보상은 빼고)")
	end
end

-- ② 윤슬 탈것 상자(다시 판다 — 열 가지 · 확률 · 값은 그 전 그대로)
do
	local p = PROD.mountbox
	expect(p ~= nil and Cash.ready(p) and Cash.giftable("mountbox") and Cash.lunaPrice("mountbox") == 499, "윤슬 탈것 상자: 499 루나로 사고 선물할 수 있다")
	eq(#Gacha.box("mountbox").pool, 10, "열 가지")
	expect(table.find(BM.shop.rows.look, "mountbox") ~= nil, "꾸밈 탭에 있다")
	for _, s in BM.shop.sub.look do
		if s.id == "box" then
			expect(table.find(s.ids, "mountbox") ~= nil, "「뽑기 상자」 분류에 있다")
		end
	end
	expect(Items.goods("bm_box_mountbox") ~= nil and Items.goods("bm_cos_mount_whale") ~= nil and Gacha.box("mountbox") ~= nil, "안 연 상자 · 이미 나온 탈것의 물건은 그대로")
end

rig.run(3)
for _ = 1, 8 do
	if not Windows.closeTop() then
		break
	end
end
World.jump(ME, "town")
rig.run(3)
local s = World.session(ME)
s.hero.god = true
local c = s.acct.bm

-- ③ 산다
do
	c.luna = 100
	table.clear(c.wskins) -- (시험 계정이 가지고 시작하는 것)
	s.hero.wskin = false
	rig.from(ME, "Cash", "enter")
	rig.run(1)
	rig.from(ME, "Cash", "buy", "wskinbox")
	rig.run(1)
	eq(s.acct.bm.luna, 100, "루나가 모자라면 사지지 않는다")
	local NOW = g.sreq("ReplicatedStorage/shared/lune/sim/winter").clock -- (서버의 시계 — 시험은 12월의 어느 날)
	-- 두 상자를 함께 판다 · 날짜 글이 없다(2027-01-01 S942)
	local CashWindow = g.creq("Client/lune/ui/cashWindow")
	local tab = 0
	for i, t in BM.shop.tabs do
		if t[1] == "look" then
			tab = i
		end
	end
	local function row(id: string): any
		for _, r in CashWindow.rows(Cash.view(s.acct, NOW(), nil, 120, nil, nil, s.hero), tab) do
			if r.id == id then
				return r
			end
		end
		return nil
	end
	for _, id in { "wskinbox", "wskinbox2", "hornbox", "mountbox", "mountbox2" } do
		local r = row(id)
		expect(r ~= nil and (r.count == nil or r.count == ""), id .. ": 진열 · 날짜 글 없음")
	end
	s.acct.bm.luna = 399
	rig.from(ME, "Cash", "buy", "wskinbox2")
	rig.run(0.6)
	eq(s.acct.bm.luna, 0, "상자 2도 바로 산다")
	local s2 = Cash.skinList(s.acct.bm.wskins)
	expect(#s2 == 1 and Q[s2[1]].season == 2, "상자 2의 것이 나온다")
	expect(Cash.use(s.hero, s.acct, Items.goods("bm_box_wskinbox")) == true, "안 연 상자 1도 열린다")
	do -- 기간을 적은 상품이면 카드에 날짜가 정말 보인다(2027-01-01 S941: 확률 상품이라고 지워져 한 번도 보이지 않았다) — 잠깐 적어 보고 지운다
		local P2 = nil
		local BMC = g.creq("ReplicatedStorage/shared/lune/data/bm.generated")
		for _, p in BMC.products do
			if p.id == "wskinbox" then
				P2 = p
			end
		end
		local sale = { from = 0, till = NOW() + 86400, toM = 1, toD = 27 }
		PROD.wskinbox.sale, P2.sale = sale, sale
		g.creq("Client/lune/ui/gachaView").close() -- (방금 산 상자의 연출)
		rig.from(ME, "Cash", "leave")
		rig.run(3)
		local Shop, text = g.creq("Client/lune/cashShop"), g.creq("Client/modules/ui/pixelText")
		rig.ctask.spawn(Shop.enter, g.state.shopCtx)
		rig.run(4)
		local b = g.findButton("Tab_look")
		rig.press(b.x, b.y)
		rig.run(0.8)
		local seen = false
		for inst, line in text.Texts() do
			if line == "1월 27일까지" and inst.Visible then
				seen = true
			end
		end
		expect(seen, "기간을 적으면 카드에 「1월 27일까지」가 보인다")
		sale.till = NOW() - 1
		expect(row("wskinbox") == nil, "기간이 끝나면 내려간다")
		local okG, whyG = Cash.payGift(s.acct, "wskinbox", 5, "가나", "r1", NOW())
		expect(okG == false and whyG == BM.shop.words.saleOver, "끝난 상자는 선물할 수도 없다")
		PROD.wskinbox.sale, P2.sale = nil, nil
		Shop.leave(g.state.shopCtx)
		rig.run(5)
		rig.from(ME, "Cash", "enter") -- (상점 안에서만 살 수 있다)
		rig.run(1)
	end
	table.clear(s.acct.bm.wskins)
	s.acct.bm.extra = {}
	s.acct.bm.lastBox = nil
	s.hero.wskin = false
	s.acct.bm.luna = 399 + 299 * 11 + 499
	rig.from(ME, "Cash", "buy", "wskinbox")
	rig.run(1)
	c = s.acct.bm
	eq(c.luna, 299 * 11 + 499, "무기 상자 1 = 399 루나")
	eq(#Cash.skinList(c.wskins), 1, "무기 스킨 하나")
	local got = Cash.skinList(c.wskins)[1]
	eq(s.hero.wskin, got, "낀 것이 없었으니 바로 낀다")
	rig.from(ME, "Cash", "buy", "hornbox")
	rig.run(1)
	c = s.acct.bm
	eq(c.luna, 299 * 10 + 499, "염색 뽑기 상자 = 299 루나")
	local h1 = Cash.hornList(c.horns)[1]
	eq(s.hero.horn, h1, "염색도 바로")
	rig.from(ME, "Cash", "buy", { id = "hornbox", n = 10 })
	rig.run(1)
	c = s.acct.bm
	eq(c.luna, 499, "열 개 한 번에")
	local n = 0
	for id in c.horns do
		n += Cash.count(c, id)
	end
	eq(n, 11, "열한 번 = 가진 수의 합 11(겹치면 하나 더)")
	eq(s.hero.horn, h1, "이미 낀 것은 바뀌지 않는다")
	local function rides(): number
		local k = 0
		for _, o in BM.boxes.mountbox.pool do
			if s.acct.bm.mounts[o[1]] then
				k += Cash.count(s.acct.bm, o[1])
			end
		end
		return k
	end
	local ridesWas = rides()
	rig.from(ME, "Cash", "buy", "mountbox")
	rig.run(1)
	eq(s.acct.bm.luna, 0, "윤슬 탈것 상자 = 499 루나")
	eq(rides(), ridesWas + 1, "윤슬 탈것 하나가 들어온다")
	rig.from(ME, "Cash", "leave")
	rig.run(3)
	c = s.acct.bm
	-- 저장했다가 다시 읽는다
	local d = Cash.unpack(Cash.pack(c), 6)
	eq(#Cash.hornList(d.horns), #Cash.hornList(c.horns), "저장 → 다시 읽기: 염색")
	eq(#Cash.skinList(d.wskins), 1, "저장 → 다시 읽기: 무기 스킨")
	local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
	local packed = Hero.pack(s.hero)
	expect(packed.horn == h1 and packed.wskin == got, "캐릭터에 낀 것이 저장된다")
	-- 가지지 않은 것은 못 낀다 · 벗는다
	c.horns.horn_flame = nil
	local ok, why = Cash.setHorn(s.acct, "horn_flame", s.hero)
	expect(ok == nil and why == DYE.horns.words.notMine, "가지지 않은 염색은 못 낀다")
	-- 꺼내 팔기: 낀 마지막 하나는 안 되고 · 벗으면 된다 → 가방의 물건 → 쓰면 다시 계정에
	local more = Cash.count(c, h1)
	if more > 1 then
		c.extra[h1] = nil
	end
	local r1 = Cash.cosOut(c, s.hero, h1)
	expect(r1 == nil, "낀 마지막 염색은 꺼낼 수 없다")
	rig.from(ME, "Cash", "horn", false)
	rig.run(0.5)
	eq(s.hero.horn, false, "벗었다")
	c = s.acct.bm
	for i = 11, 20 do -- (소비 탭을 조금 비운다)
		s.hero.use[i] = false
	end
	local okO, whyO = Cash.cosOut(c, s.hero, h1)
	expect(okO == true and c.horns[h1] == nil, "벗은 것은 물건으로 꺼낸다 " .. tostring(whyO))
	expect(Cash.use(s.hero, s.acct, Items.goods("bm_cos_" .. h1)) == true and c.horns[h1] == true, "그 물건을 쓰면 다시 계정에")
	expect(Cash.heroHorn(s.acct, { horn = "horn_flame" }) == false, "없는 염색을 낀 캐릭터는 들어올 때 벗겨진다")
end

-- ④ 화면
local SkinLayer, Sprite
do
	for id in Q do
		if string.sub(id, 1, 5) == "horn_" then
			c.horns[id] = true
		elseif Q[id].box then
			c.wskins[id] = true
		end
	end
	local sp = state.sprite
	rig.from(ME, "Cash", "wskin", "wskin_night")
	rig.from(ME, "Cash", "horn", "horn_aurora")
	rig.run(1.2)
	eq(state.mySkin, "wskin_night", "내 화면: 무기 스킨")
	eq(state.myHorn, "horn_aurora", "내 화면: 뿔 염색")
	expect(sp.skinB ~= nil and sp.skinB.Visible and sp.hornL ~= nil and sp.hornN >= 5 and sp.hornL[1].Visible, "겹이 그려졌다")
	local seenPh, cols = {}, {}
	for _ = 1, 40 do
		rig.run(0.1)
		seenPh[sp.skinPh or 0] = true
		cols[tostring(sp.hornL[1].ImageColor3)] = true
	end
	expect(seenPh[0] and seenPh[1] and seenPh[2], "별이 번갈아 반짝인다(움직이는 겹 셋)")
	local n = 0
	for _ in cols do
		n += 1
	end
	expect(n >= 6, "뿔의 색이 흐른다 " .. n)
	-- 모든 무기 스킨 · 염색 x 여섯 직업 x 모든 동작 x 모든 장 x 좌우: 칸이 판 안 · 뿔의 겹은 영웅의 장 안 · 오류 없음
	SkinLayer = g.creq("Client/lune/skinLayer")
	Sprite = g.creq("Client/lune/sprite")
	local holder = state.view.heroLayer
	local list, hl = {}, {}
	for _, q in DYE.skins do
		if q.box then
			table.insert(list, q.id)
		end
	end
	for _, q in DYE.horns.list do
		table.insert(hl, q.id)
	end
	local frames, horned = 0, 0
	for ci, cls in { "axion", "riven", "reaper", "mooni", "salamander", "bow" } do
		local x = Sprite.new(holder, cls, 3)
		local k = ci
		for name, clip in x.char.clips do
			for i, f in clip.frames do
				if f then
					k += 1
					x:setLook({ skin = list[k % #list + 1], horn = hl[k % #hl + 1] })
					x:set(name, i, 200, 200, if k % 2 == 0 then 1 else -1)
					frames += 1
					local cell = SkinLayer.skinCell(f)
					if cell then
						expect(cell[1] >= 0 and cell[2] >= 0 and cell[1] + cell[3] <= 1024 and cell[2] + cell[4] <= 976, cls .. " " .. name .. i .. ": 무기의 칸이 판 안")
					end
					local hc = SkinLayer.hornCell(f)
					if hc then
						horned += 1
						expect(hc[5] >= 0 and hc[6] >= 0 and hc[5] + hc[3] <= f[4] and hc[6] + hc[4] <= f[5], cls .. " " .. name .. i .. ": 뿔은 영웅의 장 안(밖으로 한 점도 나가지 않는다)")
					end
				end
			end
		end
		for _, name in { "idle", "run", "jump", "fall", "climb" } do
			for i, f in x.char.clips[name].frames do
				expect(not f or SkinLayer.hornCell(f), cls .. " " .. name .. i .. ": 오래 보는 동작에는 모두 뿔이 있다")
			end
		end
		x:destroy()
	end
	expect(frames > 690 and horned > 480, ("모든 장 %d · 뿔이 있는 장 %d"):format(frames, horned))
	-- 떠다니는 것: 무기 · 뿔마다 몇 초 돌려도 한 영웅에 24개까지 · 벗으면 사라진다
	for _, e in { { "wskin_storm", "horn_blossom" }, { "wskin_comic", "horn_bee" }, { "wskin_soul", "horn_flame" }, { "wskin_story", "horn_bubble" }, { "wskin_forge", "horn_starry" }, { "wskin_crayred", "horn_ice" }, { "wskin_error", "horn_twig" }, { "wskin_spray", "horn_lava" } } do
		rig.from(ME, "Cash", "wskin", e[1])
		rig.from(ME, "Cash", "horn", e[2])
		rig.run(4)
		local seen = 0
		for _, d in state.view.heroLayer:GetChildren() do
			if d.Name == "Mote" and d.Visible then
				seen += 1
			end
		end
		expect(seen >= 1 and seen <= 25, e[1] .. " · " .. e[2] .. ": 떠다니는 것 " .. seen)
	end
	rig.from(ME, "Cash", "wskin", false)
	rig.from(ME, "Cash", "horn", false)
	rig.run(1)
	expect(state.sprite.skinB == nil and state.sprite.hornL == nil, "벗으면 겹이 없다")
	for _, d in state.view.heroLayer:GetChildren() do
		expect(not (d.Name == "Mote" and d.Visible), "벗으면 떠다니는 것도 없다")
	end
	eq(#rig.order, 0, "화면 오류가 없다 " .. tostring(rig.order[1]))
end

-- ⑤ 뽑기 연출 · 여러 개
do
	local GachaView = g.creq("Client/lune/ui/gachaView")
	for _, e in { { "wskinbox2", "wskin_heart" }, { "hornbox", "horn_flowing" } } do
		local spec = GachaView.specOf(e[1], e[2], nil)
		expect(spec ~= nil and spec.name == Q[e[2]].name and spec.rare and string.find(spec.line, "레전드리", 1, true) == 1, e[2] .. ": 이름 · 등급이 뜬다 — " .. tostring(spec and spec.line))
		spec.hero, spec.look = "salamander", { skin = if e[1] == "wskinbox2" then e[2] else nil, horn = if e[1] == "hornbox" then e[2] else nil }
		local v = GachaView.open(spec)
		for _, t in { 0.5, 2, 3, 3.5, 4, 5 } do
			GachaView.stepAt(t)
		end
		expect(v.sprite ~= nil and v.sprite.over == true, e[2] .. ": 내 캐릭터가 걸치고 선다")
		GachaView.close()
	end
	local many = GachaView.specMany("hornbox", { { got = "horn_pink" }, { got = "horn_pink", n = 2 }, { got = "horn_flame" } })
	expect(many ~= nil and #many.many == 2 and many.rareN == 1, "여러 개를 한 번에")
end

-- ⑥ 관리자: 잔재 라이딩 받기 · 빼기
do
	c = s.acct.bm
	expect(c.mounts.mount_remnant == nil, "(준비) 아직 없다")
	local r = rig.from(ME, "Admin", "remnant", "give")
	rig.run(0.5)
	expect(s.acct.bm.mounts.mount_remnant == true, "받기 — 계정에 들어왔다 " .. tostring(r and r.msg))
	rig.from(ME, "Cash", "ride", "mount_remnant")
	rig.run(1)
	eq(state.myRide, "mount_remnant", "탄다")
	rig.from(ME, "Admin", "remnant", "take")
	rig.run(1)
	expect(s.acct.bm.mounts.mount_remnant == nil and state.myRide == nil, "빼기 — 내려온다")
end
eq(#rig.order, 0, "끝까지 화면 오류가 없다 " .. tostring(rig.order[1]))
