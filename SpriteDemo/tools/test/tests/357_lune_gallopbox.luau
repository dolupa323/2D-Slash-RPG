-- 「질주 탈것 상자」를 진짜 게임 전체에서(2026-12-30 S917)
--  사용자: "그거 다하고나서 윤슬탈것 빠진자리에 새로운 탈것랜덤상자가 들어갈거야 그런데 나는탈것은 없어야해" · "스프라이트 시트는 아스트라+splite-gen 써서 만들어 장수 많게해서"
--  ① 자료: 여덟 가지 · 나는 탈것 없음 · 빠르기 · 대쉬가 다른 로벅스 탈것과 같다 · 등급마다 확률(합 100) · 이름 · 아이콘 · 서기 24장 · 달리기 24장(2026-12-30 S919 — 전: 12장) · 앞에 다시 그리는 판
--  ② 산다(499 루나) → 가진 수 · 탄다 → 다른 사람에게도 보인다 · 저장 · 선물 ③ 상점: 윤슬 탈것 상자가 있던 자리(염색 상자 다음) · 카드를 누르면 여덟을 차례로 타 본다(이름 · 등급)
--  ④ 확률 창 · 뽑기 연출 · 가방 설명에 등급
local g = SCREEN_GAME({ seed = 357, who = "riven", admin = true, levels = { riven = 120 } })
g.openHeld() -- (2026-12-31 S923: 아직 내놓지 않은 상자다 — 닫혀 있는 것은 시험 364 · 여기서는 열어 놓고 본다)
local rig, World, Windows = g.rig, g.World, g.Windows
local ME = rig.player
local BM = g.sreq("ReplicatedStorage/shared/lune/data/bm.generated")
local RIDE = g.sreq("ReplicatedStorage/shared/lune/data/ride.generated")
local DYE = g.sreq("ReplicatedStorage/shared/lune/data/dye.generated")
local KIT = g.sreq("ReplicatedStorage/shared/lune/data/kit.generated")
local CHARS = g.sreq("ReplicatedStorage/shared/lune/data/chars.generated")
local Cash = g.sreq("ReplicatedStorage/shared/lune/sim/cash")
local Gacha = g.sreq("ReplicatedStorage/shared/lune/sim/gacha")
local Items = g.sreq("ReplicatedStorage/shared/lune/sim/items")
local Odds = g.sreq("ReplicatedStorage/shared/lune/ui/odds")
local PROD, MOUNT = {}, {}
for _, p in BM.products do
	PROD[p.id] = p
end
for _, q in RIDE.mounts do
	MOUNT[q.id] = q
end
local GR = DYE.horns.grades

-- ① 자료
do
	local p, b = PROD.mountbox2, Gacha.box("mountbox2")
	expect(p ~= nil and p.name == "질주 탈것 상자" and Cash.lunaPrice("mountbox2") == 499 and p.random == true and Cash.ready(p) and Cash.onSale(p, 2e9), "이름 · 값 499 루나 · 늘 판다")
	expect(b.kind == "mount" and #b.pool == 8, "여덟 가지")
	local sum, by, seen = 0, {}, {}
	for _, o in Gacha.odds("mountbox2") do
		local q = MOUNT[o.id]
		sum += o.pct
		expect(q ~= nil and GR[q.grade] ~= nil and q.box == "mountbox2", o.id .. ": 등급이 있다")
		expect(not seen[q.name], o.id .. ": 이름이 저마다 다르다")
		seen[q.name] = true
		by[q.grade] = by[q.grade] or o.pct
		expect(math.abs(by[q.grade] - o.pct) < 1e-9, o.id .. ": 같은 등급은 같은 확률")
		expect(o.rare == (q.grade == "unique" or q.grade == "legendary"), o.id .. ": 금빛 = 유니크 · 레전드리")
		expect(q.fly == nil and q.speed == nil and q.dash ~= nil, o.id .. ": 날지 않는다 · 빠르기는 보통 탈것과 같다 · 탄 채 대쉬")
		eq(q.dash.dist, MOUNT.mount_wolf.dash and MOUNT.mount_wolf.dash.dist or RIDE.mountDash.dist, o.id .. ": 대쉬의 거리가 같다")
		local ch = CHARS.chars[o.id]
		expect(ch ~= nil and #ch.clips.idle.frames == 24 and #ch.clips.run.frames == 24 and #ch.clips.idle_front.frames == 24 and #ch.clips.run_front.frames == 24, o.id .. ": 서기 24장 · 달리기 24장")
		for _, k in { "idle", "run" } do
			for i = 2, 24 do
				expect(q.bob[k][i] == q.bob[k][1] and q.bobx[k][i] == q.bobx[k][1], o.id .. " " .. k .. ": 탄 영웅이 흔들리지 않는다")
			end
			local same = 0
			for i = 1, 24 do
				local a, c = ch.clips[k].frames[i], ch.clips[k].frames[i % 24 + 1]
				if a[1] == c[1] and a[2] == c[2] and a[3] == c[3] then
					same += 1
				end
			end
			expect(k == "idle" or same == 0, o.id .. " " .. k .. ": 이웃한 장이 모두 다르다(" .. same .. ")")
		end
		local goods = Items.goods("bm_cos_" .. o.id)
		expect(goods ~= nil and goods.icon == "ride_" .. o.id and goods.name == q.name, o.id .. ": 경매장 물건 · 제 아이콘")
		expect(KIT.parts.icons.icons["ride_" .. o.id] ~= nil and KIT.parts.pics.icons["ride_" .. o.id] ~= nil, o.id .. ": 아이콘 그림")
	end
	for _, id in { "mount_rb_ostrich", "mount_rb_tortoise", "mount_rb_mammoth", "mount_rb_leopard", "mount_rb_steamcar", "mount_rb_unicorn" } do -- (2026-12-31 S929 사용자 "합격선은 카피바라, 여우 밖에 없어 나머지는 다 다시만들어")
		expect(MOUNT[id] == nil and CHARS.chars[id] == nil and Items.goods("bm_cos_" .. id) == nil, id .. ": 빠진 것은 어디에도 없다")
	end
	expect(math.abs(sum - 100) < 1e-6, "확률의 합 100")
	local function near(a: number, b: number): boolean
		return math.abs(a - b) < 1e-6
	end
	expect(near(by.rare, 19) and near(by.epic, 12) and near(by.unique, 7) and near(by.legendary, 5), "레어 19% · 에픽 12% · 유니크 7% · 레전드리 5%")
	expect(KIT.parts.icons.icons.bm_mountbox2 ~= nil and KIT.parts.pics.icons.bm_mountbox2 ~= nil and p.icon == "bm_mountbox2", "상자의 그림")
	local rows = Odds.box("mountbox2", nil).rows
	expect(#rows == 8 and rows[1][1] == "귤 카피바라 · 레어" and rows[8][1] == "해골 뿔 정령 · 레전드리", "확률 창에 이름 · 등급: " .. rows[1][1] .. " / " .. rows[8][1])
	-- 자리: 꾸밈 탭에서 윤슬 탈것 상자가 있던 곳(염색 상자 다음 · 말풍선 상자 앞)
	local look = BM.shop.rows.look
	local at = table.find(look, "mountbox2")
	expect(at ~= nil and look[at - 1] == "hornbox" and look[at + 1] == "bubblebox" and table.find(look, "mountbox") == nil, "윤슬 탈것 상자가 있던 자리")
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

-- ② 산다 · 탄다
do
	local c = s.acct.bm
	table.clear(c.mounts)
	c.mount = false
	c.extra = {}
	c.luna = 498
	rig.from(ME, "Cash", "enter")
	rig.run(1)
	rig.from(ME, "Cash", "buy", "mountbox2")
	rig.run(0.6)
	eq(s.acct.bm.luna, 498, "루나가 모자라면 사지지 않는다")
	s.acct.bm.luna = 499 * 6
	rig.from(ME, "Cash", "buy", "mountbox2")
	rig.run(1)
	c = s.acct.bm
	eq(c.luna, 499 * 5, "하나 = 499 루나")
	local n, first = 0, nil
	for id in c.mounts do
		n += Cash.count(c, id)
		first = id
		expect(MOUNT[id] ~= nil and MOUNT[id].box == "mountbox2", id .. ": 이 상자의 탈것이 나온다")
	end
	eq(n, 1, "탈것 하나")
	rig.from(ME, "Cash", "buy", { id = "mountbox2", n = 5 })
	rig.run(1)
	c = s.acct.bm
	eq(c.luna, 0, "다섯 개 한 번에")
	n = 0
	for id in c.mounts do
		n += Cash.count(c, id)
	end
	eq(n, 6, "여섯 번 = 가진 수의 합 6(겹치면 하나 더)")
	-- 상점의 미리보기: 카드를 누르면 여덟을 차례로 타 본다
	rig.from(ME, "Cash", "leave")
	rig.run(3)
	local d = Cash.unpack(Cash.pack(s.acct.bm), 6)
	expect(d.mounts[first] == true, "저장 → 다시 읽기")
	expect(Cash.giftable("mountbox2") and not Cash.giftable("mountbox"), "선물할 수 있다(윤슬 탈것 상자는 끝났다)")
	-- 여덟을 모두 타 본다: 걷고 뛰고 대쉬해도 탄 채로 · 화면에 판이 있다
	for _, o in Gacha.odds("mountbox2") do
		s.acct.bm.mounts[o.id] = true
		rig.from(ME, "Cash", "ride", o.id)
		rig.run(0.5)
		eq(s.acct.bm.mount, o.id, MOUNT[o.id].name .. ": 탄다")
		rig.from(ME, "Cash", "ride", false)
		rig.run(0.4)
	end
end

-- ③ 뽑기 연출 · 여러 개
do
	local GachaView = g.creq("Client/lune/ui/gachaView")
	local a = GachaView.specOf("mountbox2", "mount_rb_skullbeast")
	expect(a.rare and a.grade == "legendary" and a.name == "해골 뿔 정령" and string.find(a.line, "^레전드리 · ") ~= nil, "연출: 레전드리 · 이름 — " .. a.line)
	local b = GachaView.specOf("mountbox2", "mount_rb_capy")
	expect(not b.rare and string.find(b.line, "^레어 · ") ~= nil, "연출: 레어 — " .. b.line)
	local m = GachaView.specMany("mountbox2", { { got = "mount_rb_capy" }, { got = "mount_rb_skullbeast" }, { got = "mount_rb_capy" } })
	expect(m.graded == true and m.rareN == 1 and m.many[1].id == "mount_rb_skullbeast", "여러 개: 드문 것이 앞에")
end

-- ④ 상점의 카드를 눌러(진짜 누름) 여덟을 차례로 타 본다 — 이름 · 등급이 아래에 · 「원래대로」면 내 탈것으로
do
	local Shop = g.creq("Client/lune/cashShop")
	local CashWindow = g.creq("Client/lune/ui/cashWindow")
	rig.ctask.spawn(Shop.enter, g.state.shopCtx)
	rig.run(4)
	local tab = 0
	for i, t in BM.shop.tabs do
		if t[1] == "look" then
			tab = i
		end
	end
	local b = g.findButton("Tab_look")
	rig.press(b.x, b.y)
	rig.run(0.8)
	local at = 0
	for i, r in CashWindow.rows(g.state.cash, tab) do
		if r.id == "mountbox2" then
			at = i
		end
	end
	local card = g.findButton("Card" .. at .. ".Preview")
	expect(card ~= nil, "카드의 그림을 누를 수 있다")
	rig.press(card.x, card.y)
	local seen, n = {}, 0
	for _ = 1, 8 * 17 do
		rig.run(0.1)
		local id = Shop.previewRide()
		if id and not seen[id] then
			seen[id] = true
			n += 1
		end
	end
	eq(n, 8, "여덟을 차례로 타 본다")
	for id in seen do
		expect(MOUNT[id].box == "mountbox2", id .. ": 이 상자의 탈것")
	end
	Shop.resetPreview()
	rig.run(0.3)
	expect(Shop.previewRide() == nil or MOUNT[Shop.previewRide()] ~= nil and g.state.myRide == Shop.previewRide(), "「원래대로」 = 지금 내 탈것")
end

-- ---- 몸을 폈다 세우는 탈것(2027-01-01 S934 여의주 이무기): 나아가면 「go」 다섯 장을 차례로 → 달리기 첫 장부터 · 멈추면 거꾸로 → 서기 · 도중에 바뀌면 그 장에서 되돌아간다 ----
--  사용자: "이무기도 달리는개 너무이상해 / 쭉펴지면서 가야지"
do
	local g = SCREEN_GAME({ seed = 934, who = "riven", levels = { riven = 120 } })
	local rig, World, ME = g.rig, g.World, g.rig.player
	World.jump(ME, "town")
	rig.run(3)
	local s = World.session(ME)
	s.acct.bm.mounts.mount_serpent = true
	rig.from(ME, "Cash", "ride", "mount_serpent")
	rig.run(1)
	local ride = g.state.ride
	local char = ride.mount.char
	local n = #char.clips.go.frames
	eq(n, 5, "펴지는 장의 수")
	eq(#char.clips.go_front.frames, n, "영웅 앞에 다시 그리는 장도 같은 수")
	eq(ride.shownClip, "idle", "서 있으면 서기")
	local KR = g.creq("Client/lune/input").BIND.right.Name
	local function walk(sec: number): { string }
		local seen = {}
		for _ = 1, math.floor(sec * 60 + 0.5) do
			rig.run(1 / 60)
			local now = ride.shownClip .. ride.shownF
			if seen[#seen] ~= now then
				table.insert(seen, now)
			end
		end
		return seen
	end
	rig.key(KR, true)
	local out = walk(0.6)
	local first = table.find(out, "go1")
	expect(first ~= nil, "나아가면 펴지기 시작한다 — " .. table.concat(out, " "))
	for i = 1, n do
		eq(out[(first or 1) + i - 1], "go" .. i, "펴지는 차례 " .. i)
	end
	eq(out[(first or 1) + n], "run1", "다 펴지면 달리기 첫 장부터")
	eq(out[(first or 1) + n + 1], "run2", "그대로 이어 달린다")
	rig.key(KR, false)
	out = walk(0.7)
	local at = table.find(out, "go" .. n)
	expect(at ~= nil and out[(at :: number) + n - 1] == "go1" and out[#out] == "idle" .. ride.shownF, "멈추면 거꾸로 접히고 선다 — " .. table.concat(out, " "))
	-- 톡 눌렀다 떼면 펴지다 말고 되돌아간다
	rig.key(KR, true)
	rig.run(0.1)
	rig.key(KR, false)
	out = walk(0.6)
	expect(table.find(out, "run1") == nil and ride.shownClip == "idle", "펴지다 멈추면 그 장에서 되돌아간다 — " .. table.concat(out, " "))
	eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
end
