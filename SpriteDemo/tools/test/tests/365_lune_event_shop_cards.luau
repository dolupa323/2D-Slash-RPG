-- 「설날 장터」 · 「눈꽃 상점」의 카드(2026-12-31 S924 — 사용자 "까치나 설날 코인샵보상 버그 왜이렇게 많아 / 까치얼굴은 다뚫려있고")
--  ① 펫 · 탈것의 그림이 카드 밖으로 잘리지 않는다(PC · 폰 · 노트북) — 「꼬마 호랑이」의 귀가 잘렸다 ② 데미지 스킨 = 뜨는 숫자 · 칭호 = 그 이름 — 저마다 달라 보인다
--  ③ 단추를 눌러 사면 바로 「보유」 — 값만큼 빠진다 ④ 설날 펫 셋: 24장 · 까치는 날갯짓(장마다 다른 그림)
for _, mode in { { "pc" }, { "ph", 832, 419 }, { "lap", 1366, 768 } } do
	local g = SCREEN_GAME({ seed = 365, who = "riven", levels = { riven = 92 }, before = function(rig)
		if mode[1] == "ph" then
			rig.touchMode(true)
		end
		if mode[2] then
			rig.resize(mode[2], mode[3])
		end
	end })
	local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
	local ME = rig.player
	local WW = g.creq("Client/lune/ui/winterWindow")
	local PT = g.creq("Client/modules/ui/pixelText")
	local Winter = g.sreq("ReplicatedStorage/shared/lune/sim/winter")
	local Titles = g.creq("ReplicatedStorage/shared/lune/sim/titles")
	local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
	local kept, newText = {}, PT.new
	PT.new = function(...)
		local label = newText(...)
		table.insert(kept, label)
		return label
	end
	rig.run(2)
	World.jump(ME, "town")
	rig.run(3)
	local s = World.session(ME)
	s.evShift = 0
	local day = Winter.DATA.pass.phases[2].from
	s.evShift = os.time({ year = day[1], month = day[2], day = day[3], hour = 3 }) + 86400 * 10 - Winter.clock() -- (설날 대축제의 열째 날)
	for _, t in { "gear", "use", "etc" } do
		for i = 1, Bag.size(s.hero) do
			s.hero[t][i] = false
		end
	end
	Bag.give(s.hero, "etc_yeop", 20000)
	Bag.give(s.hero, "etc_snow", 20000)
	local bm = s.acct.bm
	for _, k in { "mounts", "pets", "dskins", "ntags", "bubbles" } do
		table.clear(bm[k])
	end
	bm.dskin, bm.ntag, bm.bubble = false, false, false
	g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Bag", ME, Bag.view(s.hero))
	rig.run(1)
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	for _, sec in { "seol", "snow" } do
		WW.tab, WW.shopSec = "shop", sec
		rig.ctask.spawn(Windows.open, "winter", nil, true)
		rig.run(1.2)
		local seenPets, seenWords = 0, {}
		local function sweep()
			for _, e in rig.painted() do
				local name = rig.fullName(e.t)
				local id = string.match(name, "%.Item_([%w_]+)%.")
				if id and string.find(name, ".World.", 1, true) and e.t:IsA("ImageLabel") and e.clip[4] - e.clip[2] > 40 * 0.5 then
					local card = nil
					for _, it in Winter.DATA.shop do
						if it.id == id then
							card = it
						end
					end
					if card and (card.kind == "pet" or card.kind == "mount") then
						local pic = e.t
						while pic and not (pic.Parent and string.match(pic.Parent.Name, "^Item_")) do
							pic = pic.Parent
						end
						local top, left, wide = pic.AbsolutePosition.Y, pic.AbsolutePosition.X, pic.AbsoluteSize.X
						seenPets += 1
						expect(e.y >= top - 0.6, ("%s %s: 위가 잘린다(%.1f점)"):format(mode[1], id, top - e.y))
						expect(e.x >= left - 0.6 and e.x + e.w <= left + wide + 0.6, ("%s %s: 옆이 잘린다"):format(mode[1], id))
						expect(e.y + e.h <= top + pic.AbsoluteSize.Y + 0.6, ("%s %s: 발이 카드 밖"):format(mode[1], id))
					end
				end
			end
			for f, t in PT.Texts() do
				local at = f.Parent
				while at and not string.match(at.Name, "^Item_") do
					at = at.Parent
				end
				if at then
					seenWords[string.sub(at.Name, 6) .. "|" .. t] = true
				end
			end
		end
		local list = nil
		for _, d in rig.playerGui:GetDescendants() do
			if d.Name == "Shop" and d:IsA("ScrollingFrame") then
				list = d
			end
		end
		expect(list ~= nil, sec .. ": 목록이 있다")
		for y = 0, 1400, 120 do
			list.CanvasPosition = Vector2.new(0, y)
			rig.run(0.1)
			sweep()
		end
		expect(seenPets > 0, sec .. ": 펫 · 탈것의 그림을 보았다")
		for _, it in Winter.DATA.shop do
			if it.kind == "title" and (it.cur == "coin2") == (sec == "seol") then
				expect(seenWords[it.id .. "|" .. Titles.def(it.title).name], it.id .. ": 칭호의 이름이 그림 자리에")
			end
		end
		if mode[1] == "pc" and sec == "seol" then
			for _, id in { "sl_mount", "sl_pet", "sl_dskin" } do
				local item = Winter.item(id)
				list = nil
				for _, d in rig.playerGui:GetDescendants() do
					if d.Name == "Shop" and d:IsA("ScrollingFrame") then
						list = d
					end
				end
				list.CanvasPosition = Vector2.zero
				rig.run(0.2)
				local y0 = Bag.count(s.hero, "etc_yeop")
				local b = g.findButton("Buy_" .. id .. ".")
				expect(b ~= nil, id .. ": 구매 단추")
				if b then
					rig.press(b.x, b.y)
					rig.run(1)
				end
				eq(Bag.count(s.hero, "etc_yeop"), y0 - item.cost, id .. ": 값만큼 빠진다")
				expect(g.findButton("Buy_" .. id .. ".") == nil, id .. ": 산 것에는 「구매」가 없다")
			end
		end
		Windows.close("winter")
		rig.run(0.5)
	end
	eq(#rig.errors, 0, mode[1] .. ": 화면 오류 " .. tostring(rig.errors[1]))
	if mode[1] == "pc" then
		local CH = g.creq("ReplicatedStorage/shared/lune/data/chars.generated").chars
		for _, id in { "pet_sl_lamb", "pet_sl_magpie", "pet_sl_tiger" } do
			local fr = CH[id].clips.idle.frames
			eq(#fr, 24, id .. ": 24장")
			local kinds, n = {}, 0
			for _, f in fr do
				local key = f[1] .. "," .. f[2] .. "," .. f[3]
				if not kinds[key] then
					kinds[key] = true
					n += 1
				end
			end
			expect(n >= 18, id .. ": 장마다 다른 그림 " .. n)
		end
	end
	g.close()
end
