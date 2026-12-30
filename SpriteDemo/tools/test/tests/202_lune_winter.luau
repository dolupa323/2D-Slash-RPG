-- 겨울 이벤트 「눈꽃 달밤」(2026-11-24 — 공방 js/lune/design/winter.js의 WINTER.event · sim/winter.luau · server world.luau의 Winter · client ui/winterWindow.luau).
--  사용자: "버닝은 계정당 하나 레벨업은1+1 레벨150까지 버닝비욘드는 넣지않습니다" · "카운트 다운이랑 , 겨울이벤트 다 만들어서 넣으면된다. 공개만 각각 일시가 되면 공개되게 하면되는거야"
--  ① 자료 ② 때(12월 3일 0시 ~ 2월 10일 끝 · 주 = 목요일) ③ 달빛 버닝 ④ 눈꽃 모으기 ⑤ 눈 치우기 · 사냥 버프 ⑥ 눈꽃 상점 ⑦ 겨울 패스 ⑧ 저장 ⑨ 서버의 흐름 ⑩ 창
local WN = req("ReplicatedStorage/shared/lune/data/winter.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local BM = req("ReplicatedStorage/shared/lune/data/bm.generated") -- (뽑기 상자의 pool — 이벤트 꾸밈이 섞이지 않는가: 2026-11-28)
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
-- (2026-12-01 「겨울 내내」(sim/winterMore.luau — 주간 테마의 덤 · 받을 것의 수)는 시험 219가 본다. 이 시험은 그 전부터 있던 셈을 보므로 주간 테마의 덤을 비우고 「겨울 내내」의 받을 것을 0으로 둔다 — 끝에서 되돌린다)
local MORE_WAS = { ready = Winter.More.ready, bonus = {} }
for i, th in Winter.More.DATA.themes do
	MORE_WAS.bonus[i] = th.bonus
	th.bonus = {}
end
Winter.More.ready = function()
	return 0
end
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Event = req("ReplicatedStorage/shared/lune/sim/event")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local pixelText = req("Client/ui/pixelText")
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
local D = WN.event
-- (2026-12-01 밤 — 겨울 패스가 두 장(1차 · 2차)이 되었다: 아래의 옛 검사들은 1차의 것을 본다 — D.pass.free · paid · big · premium을 1차의 것으로 붙여 둔다. 두 장의 검사는 맨 아래)
do
	local P1 = D.pass.phases[1]
	D.pass.free, D.pass.paid, D.pass.big, D.pass.premium = P1.free, P1.paid, P1.big, P1.premium
end
local DAY = 86400
local FROM, END = Winter.FROM, Winter.END
local COIN = D.coin.id

local function at(y, m, d, hour)
	return Winter.at({ y, m, d }) + (hour or 0) * 3600
end
local function account(class)
	local acct = Account.new()
	local h = Hero.new(1, class or "riven")
	local c = Account.add(acct, "겨울이", class or "riven", Hero.pack(h), 0)
	return acct, h, c.id
end

-- ---- ① 자료 ----
do
	eq(D.id, "winter26", "이름표")
	eq(D.from[1] * 10000 + D.from[2] * 100 + D.from[3], 20261203, "12월 3일에 시작한다(사용자)")
	expect(END > FROM and (END - FROM) % (7 * DAY) == 0, "이벤트의 길이는 온 주(목요일에 시작해 수요일에 끝난다)")
	eq(END - FROM, 10 * 7 * DAY, "열 주(2026-12-23 S846 — 「설날 대축제」가 2월 10일까지: 그 전 여덟 주)")
	local coin = Items.goods(COIN)
	expect(coin ~= nil and coin.tab == "etc" and coin.kind == "event", "눈꽃 = 기타 탭의 이벤트 물건(경매장 불가)")
	expect(KIT.parts.icons.icons[COIN] ~= nil and KIT.parts.pics.icons[COIN] ~= nil, "눈꽃의 그림이 UI 키트에 있다(18 · 24점)")
	-- 버닝: 사용자가 정한 수
	expect(D.burn.to == 150 and D.burn.plus == 1, "버닝: Lv.150까지 · 레벨업마다 +1(사용자)")
	expect(D.burn.pickMax < D.burn.to, "버닝 캐릭터로 정할 수 있는 레벨이 150 아래")
	-- 보상의 꼴
	local rides = {}
	for _, q in RIDE.pets do
		rides[q.id] = q
	end
	for _, q in RIDE.mounts do
		rides[q.id] = q
	end
	local function check(list, tag)
		expect(#list >= 1, tag .. ": 보상이 하나 이상")
		for _, r in list do
			if r.k == "coin" or r.k == "dust" or r.k == "potion" then
				expect(r.n >= 1, tag .. ": 수")
			elseif r.k == "item" then
				expect(Items.goods(r.id) ~= nil and r.n >= 1, tag .. ": 있는 아이템 " .. tostring(r.id))
			elseif r.k == "box" then
				expect((r.id == "dustBox" or r.id == "moneyBag") and r.n >= 1 and Items.goods((if r.id == "dustBox" then "bm_dust_" else "bm_money_") .. "150") ~= nil, tag .. ": 상자 · 주머니")
			elseif r.k == "gear" then
				expect(table.find(Items.data.STAGES, r.stage) ~= nil, tag .. ": 있는 장비 단계 " .. tostring(r.stage))
			elseif r.k == "title" then
				expect(Titles.def(r.id) ~= nil, tag .. ": 있는 칭호 " .. tostring(r.id))
			elseif r.k == "mount" or r.k == "pet" then
				expect(rides[r.id] ~= nil and rides[r.id].free == "event", tag .. ": 팔지 않는 이벤트 탈것 · 펫 " .. tostring(r.id))
				expect(KIT.parts.pics.icons["ride_" .. r.id] ~= nil, tag .. ": 그림이 있다 " .. tostring(r.id))
			elseif r.k == "dskin" or r.k == "bubble" or r.k == "ntag" then
				-- 꾸밈(2026-11-28): 있는 것 · 뽑기 상자에 섞이지 않은 이벤트 것 · 게임에 그림이 있다(데미지 스킨 = 숫자판 · 그림 / 이름표 = 양 끝의 그림 / 말풍선 = 무늬)
				local q = Winter.lookOf(r.k, r.id)
				expect(q ~= nil, tag .. ": 있는 꾸밈 " .. tostring(r.id))
				if q then
					expect(q.event ~= nil or r.k == "dskin" and string.sub(r.id, 1, 6) == "dskin_", tag .. ": 이벤트 것(상자 밖) " .. tostring(r.id))
					for _, box in BM.boxes do
						for _, pick in box.pool or {} do
							expect(pick[1] ~= r.id, tag .. ": 뽑기 상자에 없다 " .. tostring(r.id))
						end
					end
				end
				if r.k == "dskin" then
					expect(q ~= nil and KIT.parts.pics.icons[q.icon] ~= nil and KIT.parts[q.part] ~= nil, tag .. ": 숫자판 · 그림이 UI 키트에 " .. tostring(r.id))
				elseif r.k == "ntag" then
					expect(KIT.parts[r.id] ~= nil, tag .. ": 이름표의 그림이 UI 키트에 " .. tostring(r.id))
				end
			elseif r.k == "chair" or r.k == "wskin" or r.k == "horn" then -- (2026-12-30 S916 「설날 대축제」의 새 보상)
				local q = Winter.lookOf(r.k, r.id)
				expect(q ~= nil and q.name ~= nil, tag .. ": 있는 꾸밈 " .. tostring(r.id))
				expect(KIT.parts.pics.icons[Winter.partIcon(r)] ~= nil and KIT.parts.icons.icons[Winter.partIcon(r)] ~= nil, tag .. ": 제 아이콘(18 · 24점) " .. tostring(r.id))
			else
				expect(false, tag .. ": 모르는 보상의 꼴 " .. tostring(r.k))
			end
			expect(Winter.partText(r) ~= "", tag .. ": 글이 있다")
		end
	end
	local prev = 0
	for _, r in D.burn.rewards do
		expect(r.lv > prev and r.lv <= D.burn.to, "버닝 보상의 레벨이 차례대로")
		prev = r.lv
		check(r.give, "버닝 Lv." .. r.lv)
	end
	expect(D.collect == nil and Winter.collect == nil and Winter.canCollect == nil, "눈꽃 모으기는 없다(2026-11-30 사용자 \"눈꽃 모으기는 삭제해\")")
	-- 달빛 버닝의 보상(2026-11-30 사용자 "버닝보상이 너무 부실해 장비도 주고 , 더 촘촘히"): Lv.10 ~ 150 · 10레벨마다 열다섯 칸 · 140까지는 칸마다 그 레벨의 별 붙은 장비 한 벌
	eq(#D.burn.rewards, 15, "버닝 보상 열다섯 칸")
	for i, r in D.burn.rewards do
		eq(r.lv, i * 10, "버닝 보상은 10레벨마다 " .. i)
		local gear = nil
		for _, q in r.give do
			if q.k == "gear" then
				gear = q
			end
		end
		if r.lv <= 140 then
			expect(gear ~= nil and gear.stage == r.lv and (gear.star or 0) >= 3 and table.find(Items.data.STAGES, gear.stage) ~= nil, ("Lv.%d: 그 레벨의 별 붙은 장비 한 벌"):format(r.lv))
		end
		expect(#r.give <= 4, ("Lv.%d: 보상은 넷까지(아래 칸의 글 두 줄에 든다)"):format(r.lv))
	end
	eq(#D.pass.free, D.pass.steps, "패스의 무료 줄 서른 칸")
	eq(#D.pass.paid, D.pass.steps, "패스의 프리미엄 줄 서른 칸")
	for k = 1, D.pass.steps do
		check(D.pass.free[k], "무료 " .. k)
		check(D.pass.paid[k], "프리미엄 " .. k)
	end
	-- (2026-12-01 밤 2 — 사용자 "막바지에 중요보상을배치하는거고"): 장마다 가장 좋은 것은 끝(15 ~ 20단계)에 · 장마다 이름이 다른 축제
	do
		local P1, P2 = D.pass.phases[1], D.pass.phases[2]
		expect(P1.fest == "첫눈 축제" and P1.name == "첫눈 패스" and P2.fest == "설날 대축제" and P2.name == "설날 패스", "두 축제: 「첫눈 축제」의 첫눈 패스 · 「설날 대축제」의 설날 패스(2026-12-23 S846 — 그 전 「오로라 새해」)")
		expect(P1.rank ~= P2.rank and P1.cal ~= P2.cal, "등급 · 달력의 이름도 축제마다 다르다")
		expect(P1.paid[18][1].id == "pet_fox_snow" and P1.paid[20][1].id == "mount_wolf_snow" and P1.free[20][1].id == "firstfest", "첫눈 패스: 펫 18 · 탈것 20 · 칭호 「첫눈 축제의 주인공」 20")
		-- (2026-12-30 S916 사용자 "패스도 손보고  보상들도 다 개선하고": 끝 = 이 패스에만 있는 「색동 무기」)
		expect(P2.paid[15][1].id == "ntag_seol" and P2.paid[17][1].id == "ticket_star17" and P2.paid[18][1].id == "dsk_saekdong" and P2.paid[20][1].id == "wskin_saekdong" and P2.free[20][1].id == "bub_seol" and P2.free[20][2].id == "snowlord", "설날 패스: 이름표 15 · 17성권 17 · 데미지 스킨 18 · 색동 무기 20 · 말풍선과 칭호 20")
		local KEY = { pet = true, mount = true, title = true, dskin = true, ntag = true, bubble = true, wskin = true, horn = true, chair = true }
		for n, ph in D.pass.phases do
			for _, line in { "free", "paid" } do
				for k = 1, D.pass.steps do
					for _, g in ph[line][k] do
						if KEY[g.k] or g.id == "ticket_star17" then
							expect(k >= 15, ("%d장 %s %d단계의 「%s」: 중요한 보상은 15단계부터"):format(n, line, k, tostring(g.id)))
							expect(table.find(ph.big, k) ~= nil, ("%d장 %s %d단계: 중요한 보상의 칸은 금빛 큰 칸"):format(n, line, k))
						end
					end
				end
			end
		end
	end
	for n, ph in D.pass.phases do
		eq(#ph.free, D.pass.steps, ("%d차: 무료 줄 스무 칸"):format(n))
		eq(#ph.paid, D.pass.steps, ("%d차: 프리미엄 줄 스무 칸"):format(n))
		for k = 1, D.pass.steps do
			check(ph.free[k], ("%d차 무료 %d"):format(n, k))
			check(ph.paid[k], ("%d차 프리미엄 %d"):format(n, k))
		end
		expect(ph.premium.luna > 0 and ph.premium.xp > 0, ("%d차: 프리미엄의 값 · 덤"):format(n))
	end
	expect(D.pass.phases[1].premium.id ~= D.pass.phases[2].premium.id, "프리미엄의 구매 기록 이름표는 장마다 다르다")
	-- 패스의 수: 미션의 합이 주의 상한을 채울 수 있다 · 이벤트 안에 다 오를 수 있다
	local sum = 0
	local whats = {}
	for _, m in D.pass.missions do
		sum += m.pts
		whats[m.what] = true
		expect(table.find(Winter.COUNTS, m.what) ~= nil, "미션이 세는 것 " .. m.what)
	end
	expect(sum >= D.pass.weekCap, ("미션의 합 %d ≥ 주의 상한 %d"):format(sum, D.pass.weekCap))
	local weeks = math.ceil(D.pass.steps * D.pass.per / D.pass.weekCap)
	expect(weeks <= 2, ("패스 한 장을 다 오르는 데 %d주 ≤ 두 주(네 주짜리 장의 3주차에 시작해도 끝까지 — 2026-12-01 밤 사용자 \"3주차에 시작하면 끝에닿지못한다는건 패스 설계가 잘못된거야\")"):format(weeks))
	expect(D.pass.premium.luna > 0 and D.pass.premium.xp > 0, "프리미엄의 값 · 덤")
	-- 상점
	local ids = {}
	for _, item in D.shop do
		expect(not ids[item.id], "상점의 물건이 겹치지 않는다 " .. item.id)
		ids[item.id] = true
		expect(item.cost >= 1, item.id .. ": 값")
		expect(Winter.what(item, 30) ~= "", item.id .. ": 이름")
		local icon = Winter.icon(item, 30)
		expect(icon ~= nil and KIT.parts.pics.icons[icon] ~= nil, item.id .. ": 그림이 있다(" .. tostring(icon) .. ")")
		if item.kind == "mount" or item.kind == "pet" then
			expect(rides[item.ride] ~= nil and rides[item.ride].free == "event", item.id .. ": 팔지 않는 이벤트의 것")
		elseif item.kind == "dskin" then
			local q = Event.dskin(item.dskin)
			expect(q ~= nil and KIT.parts[q.part] ~= nil and Cash.DSKIN[item.dskin] ~= nil, item.id .. ": 데미지 스킨의 숫자판이 UI 키트에 있다 · 저장할 수 있다")
		elseif item.kind == "title" then
			expect(Titles.def(item.title) ~= nil, item.id .. ": 있는 칭호")
		elseif item.kind == "goods" then
			expect(Items.goods(item.goods) ~= nil, item.id .. ": 있는 아이템")
		end
		expect(item.per == nil or item.per == "day" or item.per == "week", item.id .. ": 한도의 기간")
	end
	-- 사냥 버프: 문턱이 차례대로 · 이벤트 동안 닿을 수 있다
	local last = 0
	for _, b in D.hunt.buffs do
		expect(b.at > last and b.at <= 8 * D.hunt.steps, "버프의 문턱이 차례대로 · 여덟 주 안에")
		last = b.at
	end
	-- 칭호 넷
	for _, id in { "burnmoon", "burnfull", "snowpicker", "wintercross" } do
		local q = Titles.def(id)
		expect(q ~= nil and q.rule == "event", "이벤트의 칭호 " .. id)
	end
end

-- ---- ② 때 ----
do
	eq(Winter.on(FROM - 1), false, "12월 2일 밤: 아직")
	eq(Winter.on(FROM), true, "12월 3일 0시: 시작")
	eq(Winter.on(END - 1), true, "2월 10일 밤: 아직 한다")
	eq(Winter.on(END), false, "2월 11일 0시: 끝")
	eq(FROM, at(2026, 12, 3), "시작 = 12월 3일 0시(한국 시간)")
	eq(END, at(2027, 2, 11), "끝 = 2월 11일 0시")
	-- 주: 목요일 0시에 새로(12월 3일은 목요일)
	expect(Winter.weekOf(at(2026, 12, 2, 23)) ~= Winter.weekOf(at(2026, 12, 3)), "수요일 밤과 목요일 0시는 다른 주")
	eq(Winter.weekOf(at(2026, 12, 3)), Winter.weekOf(at(2026, 12, 9, 23)), "목요일 ~ 다음 수요일 = 한 주")
	expect(Winter.weekOf(at(2026, 12, 10)) == Winter.weekOf(at(2026, 12, 3)) + 1, "다음 목요일 = 다음 주")
	eq(Winter.nextWeek(at(2026, 12, 5, 13)), at(2026, 12, 10), "다음 주가 시작하는 때")
	local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
	eq(Winter.weekOf(at(2026, 12, 5)), Weekly.weekOf(at(2026, 12, 5)), "주간 보스와 같은 주")
end

-- ---- ③ 달빛 버닝 ----
do
	local now = FROM + 100
	local acct, h, cid = account("riven")
	local t = acct.wn
	expect(t ~= nil and t.burn == false, "새 계정: 버닝 캐릭터가 없다")
	-- 버닝이 아닌 캐릭터: 한 번에 한 레벨
	Hero.setLevel(h, 10)
	eq(Hero.gainXp(h, N.xpNeed(10)), 1, "버닝이 아니면 한 레벨")
	eq(h.level, 11, "Lv.11")
	-- 버닝은 설날 대축제가 끝나는 날까지(2026-12-29 S903 사용자 "버닝이벤트 기간좀 늘리자 설날이벤트 끝날때까지 아직 못한사람들 많으니까"): 첫눈 축제가 끝난 뒤에도 · 마지막 날 밤에도 새로 정하고 · 덤 레벨 · 보상이 이어진다
	do
		local _, seolEnd = Winter.phaseSpan(2)
		eq(END, seolEnd, "버닝이 끝나는 때 = 설날 대축제가 끝나는 때")
		for _, when in { at(2026, 12, 31), at(2027, 1, 28), END - 60 } do
			local a9 = { wn = Winter.new() }
			eq(Winter.burnPick(a9.wn, 77, 1, when, "riven"), true, "그날에도 새 캐릭터를 버닝으로 정한다")
			expect(Winter.burnOf(a9.wn, 77, when) ~= nil and Winter.burnReady(a9.wn, 77, 60, when) == 6, "덤 레벨과 보상이 이어진다")
		end
	end
	-- 정하기
	eq(select(2, Winter.burnPick(t, cid, 10, FROM - 10)), "off", "이벤트 전에는 정하지 못한다")
	eq(select(2, Winter.burnPick(t, cid, D.burn.pickMax + 1, now)), "high", "Lv.148부터는 정하지 못한다")
	-- 새 직업(활)은 이번 겨울 버닝을 받지 않는다(2026-12-23 사용자 "신캐릭터는 이번 겨울버닝 적용안된다 / 나중에 여름버닝나오면 그때부터 될거야")
	eq(select(2, Winter.burnPick(t, cid, 1, now, "bow")), "class", "새 직업은 버닝 캐릭터로 정하지 못한다")
	eq(t.burn, false, "정하지 못했으면 계정의 버닝 자리는 비어 있다(다른 직업으로 정할 수 있다)")
	for _, c in { "axion", "riven", "reaper", "mooni", "salamander" } do
		expect(Winter.burnClass(c), "다른 다섯 직업은 그대로 버닝을 받는다: " .. c)
	end
	eq(Winter.burnPick(t, cid, 11, now, "riven"), true, "정한다")
	eq(select(2, Winter.burnPick(t, cid + 1, 5, now)), "have", "계정에 하나 — 바꾸지 못한다")
	expect(Winter.isBurn(t, cid, now) and not Winter.isBurn(t, cid + 1, now), "그 캐릭터만 버닝")
	eq(Winter.isBurn(t, cid, END + 1), false, "이벤트가 끝나면 버닝이 아니다")
	-- 영웅에게 붙인다
	Winter.apply(t, h, cid, now)
	expect(h.burn ~= nil and h.burn.to == 150 and h.burn.plus == 1, "버닝의 표가 붙는다")
	local ap, lv = h.ap, h.level
	eq(Hero.gainXp(h, N.xpNeed(h.level)), 2, "레벨업 한 번에 두 레벨(1 + 1)")
	eq(h.level, lv + 2, "두 레벨이 올랐다")
	eq(h.ap, ap + 2 * 5, "덤 레벨의 능력치도 받는다(레벨마다 5)")
	-- Lv.from 아래에서는 덤이 없다
	local low = Hero.new(2, "axion")
	low.burn = Winter.burnOf(t, cid, now)
	Hero.setLevel(low, 5)
	eq(Hero.gainXp(low, N.xpNeed(5)), 1, ("Lv.%d 아래에서 오르면 덤이 없다"):format(D.burn.from))
	Hero.setLevel(low, D.burn.from - 1)
	eq(Hero.gainXp(low, N.xpNeed(D.burn.from - 1)), 2, "오른 레벨이 Lv.10이면 덤이 붙는다")
	-- 150에서 멈춘다
	Hero.setLevel(h, 148)
	h.burn = Winter.burnOf(t, cid, now)
	Hero.gainXp(h, N.xpNeed(148))
	eq(h.level, 150, "148 → 149 → 150")
	Hero.setLevel(h, 149)
	h.burn = Winter.burnOf(t, cid, now)
	eq(Hero.gainXp(h, N.xpNeed(149)), 1, "149에서 오르면 150(넘겨 주지 않는다)")
	eq(h.level, 150, "Lv.150")
	eq(Hero.gainXp(h, N.xpNeed(150)), 1, "150 뒤에는 덤이 없다(버닝 BEYOND 없음 — 사용자)")
	eq(h.level, 151, "Lv.151")
	-- 저장하지 않는다
	local packed = Hero.pack(h)
	expect(packed.burn == nil and packed.wnXp == nil and packed.wnDust == nil and packed.wnBoss == nil, "버닝 · 버프의 표는 저장하지 않는다")
	-- 이벤트가 끝나면 지운다
	Winter.apply(t, h, cid, END + 5)
	expect(h.burn == nil and h.wnXp == nil, "이벤트가 끝나면 덤이 모두 사라진다")
	-- 레벨 달성 보상
	local a2, h2, c2 = account("mooni")
	local t2 = a2.wn
	eq(select(2, Winter.burnClaim(t2, a2, h2, c2, now)), "not", "버닝 캐릭터가 아니면 받지 못한다")
	Winter.burnPick(t2, c2, 1, now)
	eq(select(2, Winter.burnClaim(t2, a2, h2, c2, now)), "low", "아직 그 레벨이 아니다")
	eq(Winter.burnReady(t2, c2, 9, now), 0, "Lv.9: 받을 것 없음")
	Hero.setLevel(h2, 60)
	eq(Winter.burnReady(t2, c2, 60, now), 6, "Lv.60: 받을 것 여섯(10 ~ 60)")
	-- 골라 받기(2026-11-30 사용자 "한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해"): Lv.60의 칸 하나만
	local gear0, dust0 = Bag.used(h2, "gear"), h2.dust
	local n, why, titles = Winter.burnClaim(t2, a2, h2, c2, now, 60, 60)
	expect(n == 1 and why == nil and #titles == 0, ("Lv.60의 칸 하나를 받는다(%s %s)"):format(tostring(n), tostring(why)))
	eq(Bag.used(h2, "gear"), gear0 + #Items.data.KIT.slots, "장비 한 벌이 가방에")
	local starred = 0
	for _, it in h2.gear do
		if typeof(it) == "table" and it.stage == 60 and it.star == 7 and it.nt == true and Items.bound(it) then
			starred += 1
		end
	end
	eq(starred, #Items.data.KIT.slots, "버닝 장비: 60제 · 7성 · 교환 불가(경매장에 올리지 못한다)")
	eq(h2.dust, dust0 + 500, "달가루 500")
	expect(Bag.count(h2, "bm_exp_nt") == 3 and Bag.count(h2, "bm_exp") == 0 and Bag.count(h2, "bm_drop") == 2, "경험치 쿠폰 3(교환 불가) · 드롭률 쿠폰 2 (2026-12-20 S809: 이벤트의 공짜 경험치 쿠폰 = bm_exp_nt 교환 불가)")
	expect(t2.burnGot[60] == true and not t2.burnGot[30] and not t2.burnGot[10], "그 칸만 받았다(앞의 칸은 그대로 남는다)")
	eq(Winter.burnReady(t2, c2, 60, now), 5, "남은 것 다섯")
	eq(select(1, Winter.burnClaim(t2, a2, h2, c2, now, 60, 60)), 0, "두 번 받지 못한다")
	eq(select(2, Winter.burnClaim(t2, a2, h2, c2, now, 60, 70)), "low", "아직 닿지 않은 칸은 받지 못한다")
	eq(select(2, Winter.burnClaim(t2, a2, h2, c2, now, 60, 65)), "low", "없는 칸")
	n = Winter.burnClaim(t2, a2, h2, c2, now, 60, 30)
	expect(n == 1 and t2.burnGot[30] == true and Bag.count(h2, Items.potionFor(60).id) == 100, "Lv.30의 칸: 물약 100병")
	expect(Winter.partText({ k = "gear", stage = 60, star = 7 }) ~= Winter.partText({ k = "gear", stage = 60 }) and string.find(Winter.partText({ k = "gear", stage = 60, star = 7 }), "7", 1, true) ~= nil, "장비의 글에 별이 든다")
	-- 가방이 차면 주지 않는다(장비 칸)
	Hero.setLevel(h2, 100)
	while Bag.free(h2, "gear") >= #Items.data.KIT.slots do
		Bag.add(h2, Items.make("hat", 1, Items.data.NORMAL))
	end
	local d1 = h2.dust
	n, why = Winter.burnClaim(t2, a2, h2, c2, now, 100, 100)
	expect(n == 0 and why ~= nil, "장비 칸이 모자라면 받지 못한다")
	eq(h2.dust, d1, "하나도 주지 않았다")
	expect(not t2.burnGot[100], "받은 것으로 적지 않는다")
	-- Lv.150: 탈것 · 칭호
	local a3, h3, c3 = account("reaper")
	Winter.burnPick(a3.wn, c3, 1, now)
	Hero.setLevel(h3, 150)
	-- (장비 다섯 벌 = 스물다섯 칸: 가방이 차면 거기서 멈추고 남은 것은 다시 받는다 — 받을 때마다 장비 칸을 비운다)
	n, titles = 0, {}
	for _ = 1, #D.burn.rewards do
		local k, _, got = Winter.burnClaim(a3.wn, a3, h3, c3, now, 150)
		n += k
		for _, id in got do
			table.insert(titles, id)
		end
		table.clear(h3.gear)
	end
	why = select(2, Winter.burnClaim(a3.wn, a3, h3, c3, now, 150))
	expect(n == #D.burn.rewards and why == "low", ("모두 받는다(%s %s)"):format(tostring(n), tostring(why)))
	expect(a3.bm.mounts.mount_deer_ice == true, "얼음 사슴이 계정에")
	expect(h3.titles.burnmoon and h3.titles.burnfull and #titles == 2, "칭호 둘")
	eq(select(2, Winter.burnClaim(a3.wn, a3, h3, c3, END + 1, 150)), "off", "이벤트가 끝나면 받지 못한다")
end

-- ---- ④ 눈꽃 모으기 ---- (2026-11-30에 뺐다 — 사용자 "눈꽃 모으기는 삭제해  눈치우기랑 그 기반으로 사냥버프 충전하는것만 살려". 그 눈꽃 · 경험치 쿠폰은 눈 치우기로: 아래 ⑤)
do
end

-- ---- ⑤ 눈 치우기 · 사냥 버프 ----
do
	local acct, h, cid = account("riven")
	local t = acct.wn
	local now = FROM + 3600
	Winter.killed(t, 50, FROM - 100)
	eq(t.hunt.kills, 0, "이벤트 전에는 세지 않는다")
	Winter.killed(t, 199, now)
	eq(Winter.huntReady(t, now), 0, "199마리: 아직")
	eq(select(2, Winter.huntClaim(t, acct, h, now, 1)), "none", "받을 것이 없다")
	Winter.killed(t, 1, now)
	eq(Winter.huntReady(t, now), 1, "200마리: 한 번")
	Winter.killed(t, 5000, now)
	eq(t.hunt.kills, D.hunt.steps * D.hunt.perStep, "한 주의 상한 1,000마리")
	eq(Winter.huntReady(t, now), 5, "다섯 번")
	local coin, why, opened = Winter.huntClaim(t, acct, h, now, 1)
	expect(coin == 5 * D.hunt.coin and coin == 750 and why == nil, "눈꽃 750(한 번 150 — 2026-11-30 눈꽃 모으기의 몫을 옮겼다)")
	eq(Bag.count(h, COIN), 750, "가방에")
	eq(Bag.count(h, "bm_exp_nt"), 5, "한 번마다 경험치 쿠폰 하나(교환 불가 (2026-12-20 S809: 이벤트의 공짜 경험치 쿠폰 = bm_exp_nt 교환 불가))")
	expect(#opened == 1 and opened[1].xp == 5, "누적 5번: 사냥 경험치 +5%가 열렸다")
	eq(select(2, Winter.huntClaim(t, acct, h, now, 1)), "week", "이번 주는 다 치웠다")
	-- 다음 주
	Winter.killed(t, 1000, now + 7 * DAY)
	eq(t.hunt.kills, 1000, "주가 바뀌면 새로 센다")
	coin, why, opened = Winter.huntClaim(t, acct, h, now + 7 * DAY, 1)
	expect(coin == 750 and #opened == 1 and opened[1].dust == 10, "누적 10번: 달가루 +10%")
	eq(t.hunt.all, 10, "누적")
	-- 버프의 값
	local b = Winter.buffAt(0)
	expect(b.xp == 0 and b.dust == 0 and b.boss == 0, "처음에는 버프가 없다")
	b = Winter.buffAt(30)
	expect(b.xp == 10 and b.dust == 10 and b.boss == 5, "누적 30번: 경험치 +10% · 달가루 +10% · 보스 +5%")
	-- 영웅에게: 경험치의 배율 · 달가루 · 보스
	Winter.apply(t, h, cid, now)
	expect(math.abs(Cash.expMul(h) - 1.05) < 1e-9, ("사냥 경험치 1.05배(%s)"):format(tostring(Cash.expMul(h))))
	expect(math.abs((h.wnDust or 0) - 1.1) < 1e-9 and h.wnBoss == nil, "달가루 1.1배 · 보스는 아직")
	t.hunt.all = 30
	t.pass.prem = true
	Winter.apply(t, h, cid, now)
	expect(math.abs(Cash.expMul(h) - 1.2) < 1e-9, "버프 +10% + 프리미엄 +10% = 1.2배")
	expect(math.abs((h.wnBoss or 0) - 1.05) < 1e-9, "보스 피해 1.05배")
	Winter.apply(t, h, cid, END + 1)
	expect(Cash.expMul(h) == 1 and h.wnDust == nil and h.wnBoss == nil, "이벤트가 끝나면 버프가 없다")
	-- 보스의 눈꽃
	local g = Winter.bossGoods("hard", now)
	expect(#g == 1 and g[1].id == COIN and g[1].n == D.boss.hard, "하드 보스: 눈꽃 200")
	eq(Winter.bossGoods("normal", now)[1].n, D.boss.normal, "노말 보스: 눈꽃 100")
	eq(#Winter.bossGoods("hard", FROM - 1), 0, "이벤트 전에는 없다")
	eq(#Winter.bossGoods("hard", END), 0, "이벤트 뒤에는 없다")
end

-- ---- ⑥ 눈꽃 상점 ----
do
	local acct, h = account("riven")
	local t = acct.wn
	local now = FROM + 3600
	local W = D.words
	local ok, msg = Winter.buy(t, acct, h, "mount", now, 1, 0)
	expect(ok == nil and string.find(msg, "0/1500", 1, true) ~= nil, "눈꽃이 모자란다")
	Bag.give(h, COIN, 9999)
	eq(select(2, Winter.buy(t, acct, h, "mount", FROM - 1, 1, 0)), W.off, "이벤트 전에는 사지 못한다")
	eq(select(2, Winter.buy(t, acct, h, "nothing", now, 1, 0)), W.off, "없는 물건")
	ok = Winter.buy(t, acct, h, "mount", now, 1, 0)
	expect(ok == true and acct.bm.mounts.mount_boar_frost == true, "서리 멧돼지")
	eq(Bag.count(h, COIN), 9999 - 1500, "눈꽃을 냈다")
	eq(select(2, Winter.buy(t, acct, h, "mount", now, 1, 0)), W.once, "이미 가진 것이다")
	ok = Winter.buy(t, acct, h, "pet", now, 1, 0)
	expect(ok == true and acct.bm.pets.pet_puff_snow == true, "아기 눈뭉치")
	ok = Winter.buy(t, acct, h, "dskin", now, 1, 0)
	expect(ok == true and acct.bm.dskins.dskin_snow == true and acct.bm.dskin == "dskin_snow", "눈꽃 데미지 스킨(낀 것이 없으면 바로 낀다)")
	local _, _, _, title = Winter.buy(t, acct, h, "title", now, 1, 0)
	expect(title == "snowpicker" and h.titles.snowpicker, "칭호")
	eq(select(2, Winter.buy(t, acct, h, "title", now, 1, 0)), W.once, "칭호는 캐릭터에 하나")
	-- 저장 뒤에도 남는다(이름표가 표에 있다)
	local back = Cash.unpack(Cash.pack(acct.bm), Account.MAX)
	expect(back.mounts.mount_boar_frost and back.pets.pet_puff_snow and back.dskins.dskin_snow and back.dskin == "dskin_snow", "산 것이 저장에 남는다")
	-- 하루 한도(달가루 랜덤 상자 3)
	local dust0 = h.dust
	for i = 1, 3 do
		local done, text, big = Winter.buy(t, acct, h, "dust", now, 150, 0.9999)
		expect(done == true and big == true and text ~= "", "랜덤 상자 " .. i)
	end
	expect(h.dust > dust0, "달가루가 늘었다")
	eq(select(2, Winter.buy(t, acct, h, "dust", now, 150, 0)), W.dayFull, "오늘은 다 샀다")
	eq(Winter.buy(t, acct, h, "dust", now + DAY, 150, 0), true, "다음 날 다시")
	-- 한 주의 한도(윤슬 조각 3)
	for _ = 1, 3 do
		eq(Winter.buy(t, acct, h, "yunseul", now, 1, 0), true, "윤슬 조각")
	end
	eq(select(2, Winter.buy(t, acct, h, "yunseul", now + DAY, 1, 0)), W.weekFull, "이번 주는 다 샀다")
	eq(Winter.buy(t, acct, h, "yunseul", now + 7 * DAY, 1, 0), true, "목요일에 다시")
	eq(Bag.count(h, "yunseul_nt"), 4, "윤슬 조각 넷")
	-- 한도가 없는 것
	local c0, p0 = Bag.count(h, COIN), Bag.count(h, Items.potionFor(h.level).id)
	eq(Winter.buy(t, acct, h, "potion", now, 1, 0), true, "물약")
	eq(Bag.count(h, Items.potionFor(h.level).id), p0 + 20, "물약 20병")
	eq(Bag.count(h, COIN), c0 - 10, "눈꽃 10")
	eq(Winter.buy(t, acct, h, "scroll", now, 1, 0), true, "귀환 주문서")
	eq(Bag.count(h, "scroll_return"), 5, "다섯 장")
	-- 화면의 셈(가진 것 · 산 수)
	local own, n, lim = Winter.owned(t, Winter.item("yunseul"), h, acct.bm, now + 7 * DAY)
	expect(own == false and n == 1 and lim == 3, "이번 주 1/3")
	eq(Winter.view(t, acct, 1, now + 7 * DAY).shop.yunseul, 1, "판에 산 수")
end

-- ---- ⑥-2 관리자의 「이벤트 물품 모두 받기」(2026-11-28 사용자: "이벤트로 얻어지는 모든건 내가 어드민기능으로 그냥 획득해볼수 있어야해 그래야 테스트를하니까") ----
do
	local all = Winter.allGoods()
	local has = {}
	for _, r in all.rides do
		has[r.k .. ":" .. r.id] = true
	end
	for _, r in all.looks do
		has[r.k .. ":" .. r.id] = true
	end
	for _, id in all.titles do
		has["title:" .. id] = true
	end
	-- 상점 · 패스 · 여정 · 버닝에 나오는 것이 모두 들어 있다
	for _, item in D.shop do
		local id = item.ride or item.dskin or item.bubble or item.ntag or item.title
		if id then
			expect(has[item.kind .. ":" .. id], "모두 받기에 상점의 것 " .. id)
		end
	end
	for _, key in { "pet:pet_fox_snow", "mount:mount_wolf_snow", "mount:mount_deer_ice", "pet:pet_snowman", "bubble:bub_aurora", "ntag:ntag_aurora", "dskin:dsk_blizzard", "title:snowlord", "title:snowfight", "title:burnfull" } do
		expect(has[key], "모두 받기에 " .. key)
	end
	local acct = Account.new()
	local h = Hero.new(9, "riven")
	local rides, looks, titles = Winter.grantAll(acct, h)
	eq(rides, #all.rides, "탈것 · 펫을 모두 계정에")
	eq(looks, #all.looks, "꾸밈을 모두 계정에")
	eq(titles, #all.titles, "칭호를 모두 이 캐릭터에")
	expect(acct.bm.mounts.mount_deer_ice and acct.bm.pets.pet_snowman and acct.bm.bubbles.bub_snow and acct.bm.ntags.ntag_snow and acct.bm.dskins.dsk_snowman and h.titles.snowlord, "받은 것이 계정 · 캐릭터에 있다")
	local r2, l2, t2 = Winter.grantAll(acct, h)
	expect(r2 == 0 and l2 == 0 and t2 == 0, "다시 눌러도 겹쳐 받지 않는다")
	-- 크리스마스 선물처럼 밖에서 주는 것(extra)도 함께
	local _, l3 = Winter.grantAll(acct, h, { { k = "bubble", id = "bub_xmas" } })
	expect(l3 == 1 and acct.bm.bubbles.bub_xmas, "extra의 꾸밈도 받는다")
end

-- ---- ⑦ 겨울 패스 ----
do
	local acct, h = account("riven")
	local t = acct.wn
	local now = FROM + 3600
	local P = D.pass
	eq(Winter.count(t, "daily", 1, FROM - 5), 0, "이벤트 전에는 세지 않는다")
	eq(Winter.count(t, "daily", 6, now), 0, "일일 의뢰 6개: 아직")
	eq(Winter.count(t, "daily", 1, now), 150, "7개: +150점")
	eq(Winter.count(t, "daily", 5, now), 0, "더 해도 그 미션의 점수는 한 번")
	eq(Winter.count(t, "rift", 5, now), 100, "토벌 5번")
	eq(Winter.count(t, "dungeon", 5, now), 100, "던전 5번")
	eq(Winter.count(t, "boss", 1, now), 100, "주간 보스")
	eq(Winter.count(t, "kill", 500, now), 100, "몬스터 500(2026-11-30 50 → 100점 — 눈꽃 모으기 미션의 50점을 옮겼다)")
	eq(Winter.count(t, "kill", 500, now), 50, "몬스터 1,000")
	eq(t.pass.pts, 600, "600점")
	eq(t.pass.wp, P.weekCap, "이번 주 600점(상한)")
	eq(Winter.count(t, "kill", 1000, now), 0, "몬스터 2,000: 상한 뒤에는 오르지 않는다")
	eq(Winter.count(t, "collect", 5, now), 0, "없는 미션(눈꽃 모으기)은 점수가 없다")
	eq(Winter.passStep(t), 10, "10단계(한 단계 60점 — 2026-12-01 밤: 한 장 20단계 x 60점)")
	-- 받기: 무료 줄만
	local free, paid = Winter.passReady(t, now)
	expect(free == 10 and paid == 0, "무료 10칸 · 프리미엄은 사야 한다")
	-- 골라 받기(2026-11-30): 5단계의 무료 칸 하나만 → 앞의 칸은 남는다
	local n, why = Winter.passClaim(t, acct, h, now, 1, { line = "free", step = 5 })
	expect(n == 1 and why == nil and Winter.passGot(t, "free", 5) and not Winter.passGot(t, "free", 1) and t.pass.free == 0, "5단계의 무료 칸 하나만 받았다")
	eq(Bag.count(h, COIN), 200, "5단계 눈꽃 200")
	free, paid = Winter.passReady(t, now)
	expect(free == 9 and paid == 0, "무료 아홉 칸이 남았다")
	eq(select(2, Winter.passClaim(t, acct, h, now, 1, { line = "free", step = 5 })), "none", "받은 칸은 다시 받지 못한다")
	eq(select(2, Winter.passClaim(t, acct, h, now, 1, { line = "free", step = 11 })), "none", "닿지 않은 단계")
	eq(select(2, Winter.passClaim(t, acct, h, now, 1, { line = "paid", step = 1 })), "lock", "프리미엄 줄은 사야 받는다")
	eq(select(2, Winter.passClaim(t, acct, h, now, 1, { line = "gold", step = 1 })), "bad", "없는 줄")
	eq(select(2, Winter.passClaim(t, acct, h, now, 1, "free:1")), "bad", "꼴이 다른 것")
	eq(select(2, Winter.passClaim(t, acct, h, now, 1, { line = "free", step = 1, pass = 2 })), "bad", "아직 오지 않은 장(2차)의 칸은 받지 못한다")
	n = Winter.passClaim(t, acct, h, now, 1, { line = "free", step = 1 })
	expect(n == 1 and t.pass.free == 1 and Winter.passGot(t, "free", 5), "1단계를 받으면 앞에서부터 이어 받은 수가 1")
	-- 남은 것 모두(번호 없이 — 시험의 길)
	n, why = Winter.passClaim(t, acct, h, now, 1)
	expect(n == 8 and why == nil and t.pass.free == 10 and next(t.pass.fx) == nil, ("남은 여덟 칸(%s %s)"):format(tostring(n), tostring(why)))
	eq(Bag.count(h, COIN), 50 + 50 + 200, "3 · 8단계 눈꽃 50씩 + 5단계 눈꽃 200")
	eq(Bag.count(h, "bm_exp_nt"), 2, "4 · 9단계 경험치 쿠폰 — 무료 줄은 교환 불가 (2026-12-20 S809: 이벤트의 공짜 경험치 쿠폰 = bm_exp_nt 교환 불가)")
	eq(Bag.count(h, "bm_exp"), 0, "무료 줄에서 상점의 쿠폰은 오지 않는다")
	eq(select(2, Winter.passClaim(t, acct, h, now, 1)), "none", "받을 것이 없다")
	-- 프리미엄: 지나온 단계의 것도
	eq(select(2, Winter.canPremium(t, FROM - 1)), "off", "이벤트 전에는 사지 못한다")
	eq(Winter.canPremium(t, now), true, "살 수 있다")
	t.pass.prem = true
	eq(select(2, Winter.canPremium(t, now)), "have", "두 번 사지 못한다")
	free, paid = Winter.passReady(t, now)
	expect(free == 0 and paid == 10, "프리미엄 10칸")
	n = Winter.passClaim(t, acct, h, now, 1)
	eq(n, 10, "프리미엄 열 칸")
	eq(Bag.count(h, "bm_exp"), 2 + 5 + 2, "프리미엄(루나로 산 줄) 4 · 9단계 2씩 + 5단계 5 = 교환되는 쿠폰(제가 정한 것 — 2026-12-20 S809)")
	eq(Bag.count(h, "bm_exp_nt"), 2, "무료 줄의 것은 그대로 교환 불가")
	expect(acct.bm.pets.pet_fox_snow ~= true, "첫눈 패스의 펫은 18단계 — 10단계까지는 아직(2026-12-01 밤 2)")
	-- 다음 주: 미션이 새로 · 점수는 쌓인다
	eq(Winter.count(t, "daily", 7, now + 7 * DAY), 150, "다음 주의 일일 의뢰")
	eq(t.pass.pts, 750, "쌓인다")
	eq(t.pass.c.rift or 0, 0, "지난 주의 미션 수는 지워졌다")
	-- 1차의 끝까지: 스무 단계 · 탈것
	t.pass.pts = P.steps * P.per
	eq(Winter.count(t, "rift", 5, now + 7 * DAY), 0, "스무 단계 뒤에는 오르지 않는다")
	eq(t.pass.pts, P.steps * P.per, "점수의 상한")
	local titles
	n, why, titles = Winter.passClaim(t, acct, h, now + 7 * DAY, 150)
	expect(n == (P.steps - 10) * 2 and why == nil, ("남은 칸을 모두(%s %s)"):format(tostring(n), tostring(why)))
	expect(#titles == 1 and titles[1] == "firstfest" and acct.bm.pets.pet_fox_snow == true and acct.bm.mounts.mount_wolf_snow == true, "첫눈 패스의 끝: 펫(18) · 탈것(20) · 칭호 「첫눈 축제의 주인공」(무료 20)")
	-- ---- 2차(2026-12-01 밤): 다섯째 주부터 새 장 — 점수 · 프리미엄이 따로 · 1차에서 닿고 안 받은 칸은 이벤트 끝까지 받는다 ----
	local a3, h3 = account("axion")
	local t3 = a3.wn
	Winter.count(t3, "daily", 7, now) -- 1차: 150점 = 2단계
	eq(Winter.passStep(t3), 2, "1차 2단계")
	local now2 = FROM + 28 * DAY + 3600
	eq(Winter.phaseOf(now), 1, "넷째 주까지 = 1차")
	eq(Winter.phaseOf(now2), 2, "다섯째 주부터 = 2차")
	eq(Winter.count(t3, "daily", 7, now2), 150, "2차의 첫 주: 미션이 새로")
	expect(t3.passN == 2 and t3.pass == t3.p[2] and t3.pass.pts == 150 and t3.p[1].pts == 150, "2차의 점수는 따로 쌓인다(1차의 것은 그대로)")
	free, paid = Winter.passReady(t3, now2)
	eq(free, 2 + 2, "받을 수 있는 칸 = 2차의 2칸 + 1차에서 닿고 안 받은 2칸")
	n = Winter.passClaim(t3, a3, h3, now2, 1, { line = "free", step = 1, pass = 1 })
	expect(n == 1 and Winter.passGot(t3, "free", 1) == false and t3.p[1].free == 1, "지난 장(1차)의 닿은 칸을 2차에서 받는다 · 지금 장의 기록은 그대로")
	eq(select(2, Winter.passClaim(t3, a3, h3, now2, 1, { line = "free", step = 3, pass = 1 })), "none", "지난 장에서 닿지 않은 칸은 받지 못한다")
	t3.p[1].prem = true
	eq(Winter.canPremium(t3, now2), true, "1차 프리미엄을 샀어도 2차 프리미엄은 따로 산다")
	eq(Winter.premiumOf(t3, now2).id, D.pass.phases[2].premium.id, "지금 파는 것 = 2차의 프리미엄")
	eq(select(2, Winter.passClaim(t3, a3, h3, now2, 1, { line = "paid", step = 1 })), "lock", "2차의 프리미엄 줄은 2차 프리미엄을 사야 받는다")
	t3.pass.prem = true
	t3.pass.pts = P.steps * P.per
	n, why, titles = Winter.passClaim(t3, a3, h3, now2, 150)
	expect(n == P.steps * 2 and why == nil, ("2차의 마흔 칸(%s %s)"):format(tostring(n), tostring(why)))
	expect(#titles == 2 and table.find(titles, "wintercross") and table.find(titles, "snowlord") and h3.titles.wintercross and h3.titles.snowlord, "설날 패스 무료 15 · 20단계 = 칭호 「겨울을 건넌 자」 · 「설날 대축제의 주인공」")
	expect(a3.bm.bubbles.bub_seol == true and a3.bm.ntags.ntag_seol == true and a3.bm.dskins.dsk_saekdong == true, "설날 패스: 색동 부채 말풍선(무료 18) · 청사초롱 이름표(프리미엄 18) · 색동 데미지 스킨(프리미엄 20)")
	expect(a3.bm.bubble == "bub_seol" and a3.bm.ntag == "ntag_seol", "낀 것이 없었으면 바로 낀다")
	eq(Bag.count(h3, "ticket_star17"), 1, "설날 패스 프리미엄 17단계 = 140제 17성 확정 강화권")
	expect(Bag.count(h3, "bm_dust_150") >= 2 + 5, "2차의 달가루 상자(무료 5단계 2 · 프리미엄 5단계 5 + 차례 칸)")
	-- 저장했다 읽어도 두 장이 그대로
	do
		local u = Winter.unpack(Winter.pack(t3))
		expect(u.p[1].pts == 150 and u.p[1].free == 1 and u.p[1].prem == true and u.p[2].pts == P.steps * P.per and u.p[2].prem == true and u.p[2].free == P.steps, "두 장의 기록이 저장되고 읽힌다")
	end
	-- 화면에 보내는 판: 장마다
	do
		local v3 = Winter.view(t3, a3, 0, now2)
		expect(v3.passNow == 2 and #v3.passes == 2 and v3.pass == v3.passes[2] and v3.passes[1].over == true and v3.passes[2].live == true, "보기: 지금의 장 = 2차 · 1차는 끝난 장")
		eq(v3.passes[1].step, 2, "보기: 1차에서 닿은 단계")
	end
	eq(select(2, Winter.passClaim(t, acct, h, END + 1, 150)), "off", "이벤트가 끝나면 받지 못한다")
	-- 받을 것의 수(노란 점)
	local a2, _, c2 = account("mooni")
	eq(Winter.ready(a2.wn, c2, 1, FROM - 1), 0, "이벤트 전: 0")
	eq(Winter.ready(a2.wn, c2, 1, now), 0, "처음: 받을 것이 없다(눈꽃 모으기는 뺐다)")
	Winter.killed(a2.wn, 400, now)
	eq(Winter.ready(a2.wn, c2, 1, now), 2, "치우기 2")
end

-- ---- ⑧ 저장 ----
do
	local acct, h, cid = account("riven")
	local t = acct.wn
	local now = FROM + 3600
	Winter.burnPick(t, cid, 1, now)
	t.burnGot[30] = true
	Winter.killed(t, 450, now)
	Winter.huntClaim(t, acct, h, now, 1)
	Bag.give(h, COIN, 500)
	Winter.buy(t, acct, h, "yunseul", now, 1, 0)
	Winter.count(t, "daily", 7, now)
	t.pass.prem = true
	local saved = Account.pack(acct)
	expect(saved.wn ~= nil and saved.wn.id == D.id, "계정의 저장에 겨울 기록이 든다")
	local b = Account.unpack(saved)
	local u = b.wn
	expect(u.burn == cid and u.burnGot[30] == true and u.burnGot[60] == nil, "버닝")
	expect(u.col == nil, "눈꽃 모으기의 칸은 없다")
	expect(u.hunt.kills == 450 and u.hunt.got == 2 and u.hunt.all == 2, "치우기")
	expect(u.shop.yunseul ~= nil and u.shop.yunseul.n == 1, "상점의 산 수")
	expect(u.pass.pts == 150 and u.pass.wp == 150 and u.pass.c.daily == 7 and u.pass.c.collect == nil and u.pass.prem == true, "패스")
	-- 이상한 저장
	saved.wn.pass.pts = 99999
	saved.wn.pass.free = 30
	saved.wn.col = { n = 3, wk = 1, w = 1, last = 5 } -- (옛 저장에 남은 눈꽃 모으기의 칸 — 읽지 않고 버린다)
	saved.wn.jr = { done = { "friend", "lv10" }, got = { "friend" }, gift = {}, seen = {} } -- (옛 저장에 남은 「친구 사귀기」 — 버린다)
	saved.wn.burn = "x"
	u = Account.unpack(saved).wn
	expect(u.pass.pts == 0 and u.pass.free == 0 and u.col == nil and u.burn == false, "꼴이 이상한 칸은 새 판의 값 · 옛 눈꽃 모으기의 칸은 버린다")
	expect(u.jr.done.friend == nil and u.jr.got.friend == nil and u.jr.done.lv10 == true, "옛 저장의 「친구 사귀기」는 버리고 남은 미션은 그대로")
	-- 띄엄띄엄 받은 단계(골라 받기)가 저장된다
	do
		local a9, h9 = account("axion")
		a9.wn.pass.pts = 500
		Winter.passClaim(a9.wn, a9, h9, now, 1, { line = "free", step = 4 })
		local u9 = Account.unpack(Account.pack(a9)).wn
		expect(Winter.passGot(u9, "free", 4) and not Winter.passGot(u9, "free", 3) and u9.pass.free == 0, "패스: 띄엄띄엄 받은 단계가 저장된다")
		local bad = Account.pack(a9)
		bad.wn.pass.fx = { 4, 99, "x", -1 }
		u9 = Account.unpack(bad).wn
		expect(Winter.passGot(u9, "free", 4) and not Winter.passGot(u9, "free", 99), "패스: 닿지 않은 단계 · 이상한 값은 버린다")
	end
	saved.wn = { id = "winter25", pass = { pts = 300 } }
	eq(Account.unpack(saved).wn.pass.pts, 0, "다른 겨울의 기록 = 새 판")
	saved.wn = nil
	eq(Account.unpack(saved).wn.pass.pts, 0, "옛 저장 = 새 판")
end

-- ---- ⑨ 서버의 흐름 ----
do
	local now = FROM - 3600
	Winter.clock = function()
		return now
	end
	local handlers, sent = {}, {}
	MOCK("ReplicatedStorage/shared/lune/net/net", {
		FireClient = function(name, player, ...)
			table.insert(sent, { name = name, player = player, args = { ... } })
		end,
		OnServer = function(name, fn)
			handlers[name] = fn
		end,
	})
	local function signal()
		return { Connect = function() end }
	end
	SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
	SERVICE("RunService", { Heartbeat = signal() })
	SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
	local disk, names = {}, {}
	MOCK("ServerScriptService/server/lune/modules/store", {
		loadAccount = function(id) return disk[id] end,
		saveAccount = function(id, data) disk[id] = data; return true end,
		loadOld = function() return nil end,
		nameOwner = function(key) return names[key] end,
		claimName = function(key, id) names[key] = id; return true end,
		freeName = function(key) names[key] = nil end,
		rankSet = function() end,
		rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
		rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
		isOffline = function() return false end,
	})
	local World = req("ServerScriptService/server/lune/modules/world")
	local WS = req("ReplicatedStorage/shared/lune/sim/winter") -- (the server's copy of the module)
	WS.clock = function()
		return now
	end
	World.start()
	expect(handlers.Winter ~= nil, "서버가 겨울 이벤트를 듣는다")
	local player = { UserId = 20201, Name = "길손20201", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end }
	handlers.Ready(player)
	local made = handlers.Chars(player, "create", "눈꽃시험", "riven")
	handlers.Chars(player, "enter", made.id)
	local s = World.session(player)
	local function lastSelf()
		local out = nil
		for _, m in sent do
			if m.name == "Self" then
				out = m.args[1]
			end
		end
		return out
	end
	-- 이벤트 전: 판만(on = false) · 아무것도 되지 않는다
	local r = handlers.Winter(player, "view", false)
	expect(r and r.view.on == false, "이벤트 전: 꺼져 있다")
	r = handlers.Winter(player, "hunt", false)
	expect(r.ok == false and r.msg == D.words.off, "이벤트 전에는 치우지 못한다")
	r = handlers.Winter(player, "collect")
	expect(r.ok == false, "눈꽃 모으기는 없다(2026-11-30)")
	r = handlers.Winter(player, "burn", false)
	expect(r.ok == false and s.acct.wn.burn == false, "이벤트 전에는 버닝 캐릭터를 정하지 못한다")
	expect(s.hero.burn == nil and s.hero.wnXp == nil, "이벤트 전: 덤이 없다")
	expect(lastSelf() == nil or (lastSelf().wnReady or 0) == 0, "이벤트 전: 받을 것 0")
	-- 이벤트가 시작했다
	now = FROM + 600
	table.clear(sent)
	r = handlers.Winter(player, "view", false)
	expect(r.view.on == true and r.view.col == nil and r.view.burn == false and r.view.name == "눈꽃시험", "이벤트 동안: 켜졌다 · 모을 수 있다")
	-- 버닝 캐릭터는 새 캐릭터를 만들 때만(2026-11-27 사용자 "버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식"):
	--  창의 "burn"은 거절 · 고르는 판에 burnAsk(이벤트 동안 · 아직 없을 때) · 만들 때 넷째 값 true → 그 새 캐릭터가 버닝(계정에 하나)
	r = handlers.Winter(player, "burn", false)
	expect(r.ok == false and r.msg == D.words.burnNewOnly and s.acct.wn.burn == false, "있는 캐릭터는 창에서 버닝으로 정하지 못한다")
	local left = handlers.Chars(player, "leave")
	expect(left and left.select and left.select.burnAsk == true, "고르는 판: 아직 버닝 캐릭터가 없다 → 만들 때 묻는다")
	local made2 = handlers.Chars(player, "create", "눈꽃버닝", "riven", true)
	expect(made2 and made2.ok == true and made2.burn == true and s.acct.wn.burn == made2.id, "만들 때 「버닝으로」 → 그 새 캐릭터가 버닝 캐릭터")
	expect(made2.select.burnAsk == false, "정한 뒤에는 묻지 않는다")
	local row = nil
	for _, c in made2.select.chars do
		if c.id == made2.id then
			row = c
		end
	end
	expect(row ~= nil and row.burn == true, "고르는 판의 그 칸에 버닝 표")
	local made3 = handlers.Chars(player, "create", "눈꽃셋째", "riven", true)
	expect(made3 and made3.ok == true and made3.burn == false and s.acct.wn.burn == made2.id, "둘째는 버닝이 되지 않는다(계정에 하나)")
	handlers.Chars(player, "enter", made2.id)
	s = World.session(player)
	-- 버닝 캐릭터로 들어왔다 → 영웅에 표가 붙는다 · 내 상태에 burnOn
	r = handlers.Winter(player, "view", false)
	expect(r.view.burnMine == true and r.view.burnName == "눈꽃버닝", "버닝 캐릭터로 들어왔다")
	expect(s.hero.burn ~= nil and s.hero.burn.to == 150, "영웅에 버닝의 표")
	World.tick(11)
	r = handlers.Winter(player, "burn", false)
	expect(r.ok == false and r.msg == D.words.burnNewOnly and s.acct.wn.burn == made2.id, "창에서는 바꾸지 못한다")
	r = handlers.Winter(player, "burnTake", false)
	expect(r.ok == false and r.msg == D.words.pickBad, "받을 칸을 주지 않으면 받지 않는다(모두 받는 길은 없다 — 2026-11-30)")
	r = handlers.Winter(player, "burnTake", 10)
	expect(r.ok == false and r.msg == D.words.burnLow, "아직 그 레벨이 아니다")
	-- 치우기: 아직
	r = handlers.Winter(player, "hunt", false)
	expect(r.ok == false and string.find(r.msg, "200", 1, true) ~= nil, "아직 200마리가 모자란다")
	s.acct.wn.hunt.kills, s.acct.wn.hunt.wk = 400, WS.weekOf(now)
	r = handlers.Winter(player, "hunt", false)
	expect(r.ok == true and r.view.hunt.got == 2, "두 번 치웠다")
	expect(lastSelf() ~= nil and lastSelf().burnOn == true, "내 상태에 버닝 중(받은 뒤에 온 내 상태 — 2026-11-30: 그 전에는 눈꽃 모으기의 답 뒤에 봤다)")
	eq(Bag.count(s.hero, COIN), 2 * D.hunt.coin, "눈꽃 +300")
	-- 상점
	r = handlers.Winter(player, "buy", "potion")
	expect(r.ok == true, "물약을 샀다")
	r = handlers.Winter(player, "buy", "mount")
	expect(r.ok == false and r.cash == nil, "눈꽃이 모자라 탈것은 못 산다")
	Bag.give(s.hero, COIN, 2000)
	r = handlers.Winter(player, "buy", "mount")
	expect(r.ok == true and r.cash ~= nil and table.find(r.cash.mounts, "mount_boar_frost") ~= nil, "탈것을 샀다 — 계정의 판이 같이 온다")
	-- 패스: 미션 → 받기
	WS.count(s.acct.wn, "daily", 7)
	r = handlers.Winter(player, "pass")
	expect(r.ok == false and r.msg == D.words.pickBad, "패스: 받을 칸을 주지 않으면 받지 않는다")
	r = handlers.Winter(player, "pass", "paid:1")
	expect(r.ok == false and r.msg == D.words.passLock, "패스: 프리미엄 줄은 사야 받는다")
	r = handlers.Winter(player, "pass", "free:1")
	expect(r.ok == true and r.view.pass.free == 1 and r.view.pass.step == 2, "1단계의 무료 칸(일일 의뢰 7개 = 150점 = 2단계 — 한 단계 60점)")
	r = handlers.Winter(player, "pass", "free:1")
	expect(r.ok == false and r.msg == D.words.passNone, "받을 것이 없다")
	-- 프리미엄: 루나가 모자라면 안 된다 · 사면 루나가 빠지고 기록에 남는다
	r = handlers.Winter(player, "premium", false)
	expect(r.ok == false and r.msg == D.words.lunaShort and s.acct.wn.pass.prem == false, "루나가 모자란다")
	s.acct.bm.luna = 2000
	r = handlers.Winter(player, "premium", false)
	expect(r.ok == true and s.acct.wn.pass.prem == true, ("프리미엄(%s)"):format(tostring(r.msg)))
	eq(s.acct.bm.luna, 2000 - D.pass.premium.luna, "루나가 빠졌다")
	local logged = false
	for _, e in Cash.pack(s.acct.bm).log or {} do
		for _, v in e do
			logged = logged or v == D.pass.premium.id
		end
	end
	expect(logged, "구매 기록에 winterpass가 남는다")
	expect(disk[player.UserId] ~= nil, "바로 저장했다")
	expect(math.abs((s.hero.wnXp or 0) - D.pass.premium.xp / 100) < 1e-9, "프리미엄의 사냥 경험치 +10%가 붙는다")
	r = handlers.Winter(player, "premium", false)
	expect(r.ok == false and s.acct.bm.luna == 2000 - D.pass.premium.luna, "두 번 사지 못한다(루나 그대로)")
	r = handlers.Winter(player, "pass", "paid:1")
	expect(r.ok == true and r.view.pass.paid == 1, "프리미엄 줄의 1단계")
	r = handlers.Winter(player, "pass", "1:free:2") -- (장을 적어 보내도 된다 — "<장>:free:<단계>" · 2026-12-01 밤)
	expect(r.ok == true and r.view.pass.free == 2, "장을 적은 받기(1:free:2)")
	r = handlers.Winter(player, "pass", "2:free:1")
	expect(r.ok == false, "아직 오지 않은 장(2차)의 칸은 받지 못한다")
	r = handlers.Winter(player, "pass", "paid:2")
	expect(r.ok == true and r.view.pass.paid == 2 and r.view.passNow == 1 and #r.view.passes == 2, "프리미엄 줄의 2단계 · 보기에 장마다의 것")
	-- 내 상태의 받을 것
	expect(lastSelf() ~= nil and lastSelf().wnReady == 0, "다 받았다 — 받을 것 0")
	-- 눈꽃 여정(2026-11-27): 10초마다 레벨을 본다 — 이벤트에서 처음 본 레벨(1)에서 10에 오르면 「Lv.10에 오르기」 · 알림 · 받기
	World.tick(11)
	local seen = s.acct.wn.jr.seen[s.cid]
	expect(seen ~= nil and seen.l == 1 and seen.j == 1, "여정: 이벤트에서 처음 본 레벨 · 차수를 적었다")
	table.clear(sent)
	s.hero.level = 10
	World.tick(11)
	World.tick(11)
	expect(s.acct.wn.jr.done.lv10 == true, "여정: Lv.10에 올랐다")
	local told = 0
	for _, m in sent do
		if m.name == "Megaphone" and string.find(tostring(m.args[1]), "Lv.10", 1, true) then
			told += 1
		end
	end
	eq(told, 1, "여정: 다 한 미션은 한 번 알린다")
	expect(lastSelf() ~= nil and lastSelf().wnReady == 2, "여정: 받을 것 2(여정의 미션 하나 + 버닝 Lv.10의 칸 — 2026-11-30 버닝 보상이 Lv.10부터)")
	local coin0 = Bag.count(s.hero, COIN)
	r = handlers.Winter(player, "journey", false)
	expect(r.ok == false and r.msg == D.words.pickBad, "여정: 받을 미션을 주지 않으면 받지 않는다")
	r = handlers.Winter(player, "journey", "m:lv10")
	expect(r.ok == true and table.find(r.view.jr.got, "lv10") ~= nil, ("여정: 받았다(%s)"):format(tostring(r.msg)))
	eq(Bag.count(s.hero, COIN) - coin0, 50, "여정: 눈꽃 50")
	r = handlers.Winter(player, "journey", "m:lv10")
	expect(r.ok == false and r.msg == D.words.journeyNone, "여정: 받을 것이 없다")
	-- 친구가 생기면 10초 안에(일일 의뢰 · 던전 · 토벌 · 보스는 그 자리에서 — sim은 아래 ⑪)
	s.hero.friends = { ["99"] = { name = "벗", class = "axion", level = 5, at = now } }
	World.tick(11)
	expect(s.acct.wn.jr.done.friend == nil, "여정: 「친구 사귀기」 미션은 없다(2026-11-30 사용자 \"친구 못사귈수도있잖아\")")
	s.hero.friends = {}
	expect(s.acct.wn.jr.done.job2 == nil, "여정: 2차 전직은 아직")
	-- 이벤트가 끝났다: 10초마다의 손질이 덤을 지운다
	now = END + 60
	World.tick(11)
	World.tick(11)
	expect(s.hero.burn == nil and s.hero.wnXp == nil, "이벤트가 끝나면 서버가 덤을 지운다")
	r = handlers.Winter(player, "hunt", false)
	expect(r.ok == false and r.view.on == false, "끝난 뒤에는 치우지 못한다")
	Winter.clock = os.time
	WS.clock = os.time
end

-- ---- ⑩ 창 ----
do
	local texts, buttons, tabs, bars, scrolls, groups = {}, {}, {}, {}, {}, {}
	local tagSamples, bubbleSamples = {}, {} -- (눈꽃 상점의 이름표 · 말풍선 칸 — 2026-11-28)
	local hits = {} -- 누르는 칸들(Ui.hit — 부모의 이름으로 찾는다: 아래 hitOn)
	local fields = {} -- 글 칸(Ui.field — 2026-12-04 S615 프리미엄 선물의 닉네임 칸)
	local function frame(name)
		local f = { Name = name, Visible = true, ZIndex = 1 }
		function f:Destroy()
			f.gone = true
		end
		return f
	end
	MOCK("Client/lune/chatBubbles", {
		sample = function(parent, skin, text)
			local b = { frame = frame("Bubble"), skin = skin, text = text, parent = parent, w = pixelText.Measure(text, "body") + 12, h = 20 }
			table.insert(bubbleSamples, b)
			return b
		end,
	})
	local COLOR = setmetatable({}, { __index = function(_, k) return k end })
	local function sigW() -- (장 칸 · 상점 칸을 누르는 가짜 신호 — 2026-11-28)
		local s = { fns = {} }
		function s:Connect(fn) table.insert(self.fns, fn) return { Disconnect = function() end } end
		function s:Fire(...) for _, fn in self.fns do fn(...) end end
		return s
	end
	MOCK("Client/lune/ui/ui", {
		COLOR = COLOR,
		M = { small = 10, smallLine = 14, body = 12, button = 26 },
		measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
		text = function(parent, value, x, y, width, opts)
			local it = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
			function it.set(_, v) it.value = v end
			function it.color(_, c) it.tint = c end
			function it.size(_) return math.min(it.width, pixelText.Measure(tostring(it.value), if it.opts.font == "body" then "body" else "small")), 10 end
			table.insert(texts, it)
			return it
		end,
		tab = function(parent, text, x, y, onClick)
			local t = { frame = frame("Tab"), text = text, x = x, width = pixelText.Measure(text, "small"), click = onClick, on = false }
			function t.setOn(_, on) t.on = on end
			table.insert(tabs, t)
			return t
		end,
		group = function(parent, x, y, w, h, name)
			local f = frame(name or "Group")
			f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
			table.insert(groups, f)
			return f
		end,
		scroll = function(parent, x, y, w, h, contentH, barW)
			local f = frame("Scroll")
			f.parent, f.x, f.y, f.w, f.h, f.contentH, f.CanvasPosition = parent, x, y, w, h, contentH, 0
			table.insert(scrolls, f)
			return f
		end,
		bar = function(parent, x, y, w, h)
			local b = { parent = parent, x = x, y = y, w = w, h = h, ratio = 0 }
			function b.set(_, r) b.ratio = r end
			table.insert(bars, b)
			return b
		end,
		box = function(parent) local f = frame("Box"); f.parent = parent; return f end, -- (부모를 안다 — 2026-11-28 카드 안의 글 · 단추가 탭을 바꾼 뒤에도 살아 있는 것으로 잡혔다)
		line = function() return frame("Line") end,
		smallIcon = function() return frame("Icon") end,
		hit = function(parent) local hh = { parent = parent, Activated = sigW() }; table.insert(hits, hh); return hh end, -- (누르는 칸 — 2026-11-30 골라 받기: 미션 줄 · 버닝의 마디 · 패스의 칸)
		hasPic = function(name) return KIT.parts.pics.icons[name] ~= nil end,
		pic = function() return frame("Pic") end,
		-- (2026-11-28 눈꽃 상점의 이름표 칸: 내 이름을 그 테두리로)
		tag = function(parent, text) local l = { Frame = frame("Tag"), Width = pixelText.Measure(text, "small") + 8, value = text, parent = parent }; table.insert(tagSamples, l); return l end,
		tagSkin = function(label, id) label.skin = id end,
		button = function(parent, text, x, y, w, onClick, opts)
			local b = { frame = frame("Button"), parent = parent, text = text, x = x, y = y, w = w, enabled = true, click = onClick, opts = opts or {} }
			function b.setEnabled(_, on) b.enabled = on end
			table.insert(buttons, b)
			return b
		end,
		field = function(parent, x, y, fw, fh, ph) -- (프리미엄 선물의 닉네임 칸 — 2026-12-04 S615: type(글) = 사람이 적는다)
			local f = frame("Field")
			f.parent, f.x, f.y, f.w, f.h, f.Text, f.ph = parent, x, y, fw, fh, "", ph
			local sig = sigW()
			function f:GetPropertyChangedSignal()
				return sig
			end
			function f.type(v)
				f.Text = v
				sig:Fire()
			end
			table.insert(fields, f)
			return f
		end,
	})
	-- (2026-11-28 다시 그린 창 — 사용자 "이벤트 ui 너무 구려 지금 이벤트같지가 않아": 그림 띠의 펫 · 장 보상 · 상점의 펫 · 탈것은 Sprite로 서고, 장마다 BindToRenderStep으로 장을 넘긴다 — 가짜로)
	local bound = {}
	SERVICE("RunService", { Heartbeat = sigW(), BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
	local CHARS_ALL = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local sprites = {}
	MOCK("Client/lune/stage", { uiScale = 2, scale = 5, ratio = 2, onResize = function() end })
	MOCK("Client/lune/sprite", {
		has = function(id) return CHARS_ALL.chars[id] ~= nil end,
		new = function(_, id)
			local sp = { char = CHARS_ALL.chars[id], label = { Parent = true }, who = id }
			function sp.set() end
			function sp.destroy() sp.gone = true end
			table.insert(sprites, sp)
			return sp
		end,
		frameAt = function() return 1 end,
		sizeOn = function(s) return s end,
	})
	local WW = req("Client/lune/ui/winterWindow")
	local S = D.layout
	local L = D.look
	local w, hgt = WW.size()
	expect(w + 36 <= 768 and hgt + 44 + 20 <= 432, ("스마트폰의 화면 틀(768x432)에 들어간다(%d x %d)"):format(w, hgt))
	local state = { view = nil, did = nil, arg = nil, res = nil, me = { level = 30, titles = {} }, cash = { mounts = {}, pets = {}, dskins = {}, luna = 1234, list = {} }, bagView = nil }
	local hero = Hero.new(9, "riven")
	local ctx = {
		winter = function() return state.view end,
		me = function() return state.me end,
		bag = function() return state.bagView end,
		cash = function() return state.cash end,
		winterDo = function(action, a)
			state.did, state.arg = action, a
			if state.res and state.res.view then
				state.view = state.res.view
			end
			return state.res
		end,
	}
	local function alive(it)
		local p = it.parent
		while p do
			if p.gone then
				return false
			end
			p = p.parent or p.Parent -- (Parent = 패스의 옆으로 미는 길처럼 Instance.new로 만든 것 — 2026-11-30: 그 안의 누르는 칸이 지워진 뒤에도 살아 있는 것으로 잡혔다)
		end
		return true
	end
	local function fits(tag, named)
		for _, it in texts do
			if alive(it) and type(it.value) == "string" and it.value ~= "" then
				local font = if it.opts.font == "body" then "body" else "small"
				local lines = it.opts.lines or 1
				if lines > 1 then
					local n = #string.split(pixelText.Wrap(it.value, it.width, font), "\n")
					expect(n <= lines, ("%s: 글이 %d줄에 든다 「%s」(%d줄)"):format(tag, lines, Lang.t(it.value), n))
				else
					local wd = pixelText.Measure(it.value, font)
					if wd > it.width and font == "body" and Lang.code ~= "ko" then
						wd = pixelText.Measure(it.value, "small")
					end
					expect(wd <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, Lang.t(it.value), wd, it.width))
				end
				if not (type(it.parent) == "table" and it.parent.Name == "Pass") then -- (패스의 서른 단계는 옆으로 미는 길 안 — 창보다 길다)
					expect(it.x >= 0 and it.x + it.width <= w, ("%s: 글의 칸이 창 안에 있다 「%s」(%d + %d)"):format(tag, Lang.t(it.value), it.x, it.width))
				end
				-- (named = 캐릭터의 이름이 든 화면 — 이름은 사람이 지은 것이라 번역하지 않는다: 이름을 뺀 글만 본다)
				local shown = Lang.t(it.value)
				if named then
					shown = string.gsub(shown, "겨울이", "")
					shown = string.gsub(shown, "가나다라마바사아자차카타", "")
				end
				expect(not (Lang.code == "en" and Lang.hasHangul(shown)), ("%s: 영문 화면에 한글이 남지 않는다 「%s」"):format(tag, Lang.t(it.value)))
			end
		end
		for _, b in buttons do
			if alive(b) then
				local font = if (b.opts.h or 26) >= 26 and not b.opts.font then "body" else "small"
				local wd = pixelText.Measure(b.text, font)
				if wd > b.w - 6 and Lang.code ~= "ko" then
					wd = pixelText.Measure(b.text, "small")
				end
				expect(wd <= b.w - 6, ("%s: 단추의 글이 든다 「%s」(%d / %d)"):format(tag, Lang.t(b.text), wd, b.w - 6))
				expect(b.x >= 0 and b.x + b.w <= w, tag .. ": 단추가 창 안에 있다")
			end
		end
	end
	-- 그 이름의 칸에 붙은 누르는 것(살아 있는 것 — 없으면 nil)
	local function hitOn(name)
		local out = nil
		for _, hh in hits do
			if alive(hh) and type(hh.parent) == "table" and hh.parent.Name == name and hh.Name ~= "Look" then -- (「Look」 = 보상을 글로 보는 누름 — 받는 누름이 아니다: 2026-12-30 S916)
				out = hh
			end
		end
		return out
	end
	local function button(name)
		local out = nil
		for _, b in buttons do
			if alive(b) and b.frame.Name == name then
				out = b
			end
		end
		return out
	end
	-- 판을 만든다(서버의 셈 그대로)
	local function viewOf(acct, cid, now)
		return Winter.view(acct.wn, acct, cid, now)
	end
	Winter.clock = function() return FROM + 3600 end -- (창이 스스로 보는 시계도 그날로 — 2026-12-31 S922: 진짜 시계면 설날 대축제가 열린 날부터 이 시험이 실패했다)
	for _, code in { "ko", "en" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		table.clear(texts)
		table.clear(buttons)
		table.clear(tabs)
		table.clear(bars)
		table.clear(scrolls)
		table.clear(groups)
		local now = FROM + 3600
		local acct, h, cid = account("riven")
		state.bagView = Bag.view(h)
		state.view = viewOf(acct, cid, now)
		state.res = nil
		WW.tab = "journey"
		local view = WW.build(frame("Body"), ctx, w, hgt)
		eq(#tabs, 6, code .. ": 탭 여섯(여정 · 버닝 · 치우기 · 상점 · 패스 · 매주 — 2026-12-01 「매주」를 맨 끝에 더했다)")
		local last = tabs[#tabs]
		expect(last.x + last.width <= w - 66, ("%s: 탭 줄이 가진 눈꽃의 자리와 겹치지 않는다(%d / %d)"):format(code, last.x + last.width, w - 66))
		-- 매주(2026-12-01 — 겨울 내내 · sim/winterMore.luau): 맨 끝 탭 · 글이 칸을 넘지 않는다 · 누르는 칸이 있다 → 다시 여정으로(아래의 검사는 여정에서 시작한다)
		tabs[6].click()
		fits(code .. " 매주(처음)")
		for _, name in { "MoreStamp", "MoreStamps_1", "MoreStamps_2", "MoreStamps_3", "MoreSnow_1", "MoreSnow_5", "MoreRank_t1", "MoreRank_t5", "MoreCal" } do
			expect(button(name) ~= nil, code .. ": 매주의 칸 " .. name)
		end
		acct.wn.mo.cal[1], acct.wn.mo.st[1], acct.wn.pass.pts = 9, true, 400 -- (등급: 400 + 도장 300 = 700 = 함박눈)
		state.view = viewOf(acct, cid, now)
		view.refresh()
		fits(code .. " 매주(달력 아홉 칸 · 도장 하나 · 등급 함박눈)")
		-- (2026-12-01 밤 2 — 사용자 "아예이름이달라서 다른이벤트처럼"): 띠의 제목 = 지금 축제 · 오로라 새해에는 띠가 바뀌고 글이 든다
		expect(WW.headTitle == D.pass.phases[1].fest, code .. ": 띠의 제목 = 「첫눈 축제」")
		do
			state.view = viewOf(acct, cid, FROM + 28 * DAY + 3600)
			view.refresh()
			expect(WW.headTitle == D.pass.phases[2].fest, code .. ": 12월 31일 — 띠의 제목 = 「설날 대축제」")
			fits(code .. " 매주(설날 대축제)")
			tabs[5].click()
			fits(code .. " 패스(설날 대축제)")
			tabs[6].click()
			state.view = viewOf(acct, cid, now)
			view.refresh()
			expect(WW.headTitle == D.pass.phases[1].fest, code .. ": 첫눈 축제의 날로 돌아오면 띠도 돌아온다")
		end
		state.did = nil
		button("MoreCal").click()
		expect(state.did == "cal", code .. ": 「달력 받기」 → 서버에 cal")
		-- 차수(2026-12-01 밤): 1차에는 「지난 차수 보기」가 없다 · 2차에서는 「1차 보기」로 1차에서 닿은 것을 받는다(받기에 { p = 1 }이 붙는다) · 글이 칸에 든다
		expect(button("MorePhase") == nil, code .. ": 1차에는 지난 차수 보기 단추가 없다")
		do
			local now2 = FROM + 28 * DAY + 3600
			acct.wn.mo.cal[2] = 3
			state.view = viewOf(acct, cid, now2)
			view.refresh()
			fits(code .. " 매주(2차)")
			expect(button("MoreRank_u1") ~= nil and button("MoreRank_t1") == nil, code .. ": 2차의 등급 칸")
			expect(button("MorePhase") ~= nil, code .. ": 2차에는 「1차 보기」 단추")
			button("MorePhase").click()
			eq(WW.phase, 1, code .. ": 「1차 보기」 → 1차를 본다")
			fits(code .. " 매주(2차에서 1차 보기)")
			expect(button("MoreRank_t1") ~= nil, code .. ": 1차의 등급 칸")
			state.did, state.arg = nil, nil
			button("MoreCal").click()
			expect(state.did == "cal" and typeof(state.arg) == "table" and state.arg.p == 1, code .. ": 지난 차수의 달력 받기 → 서버에 cal · { p = 1 }")
			tabs[5].click()
			fits(code .. " 패스(2차에서 1차 보기)")
			expect(button("PassPhase") ~= nil and button("Premium") == nil and button("PremiumGift") == nil, code .. ": 끝난 장에는 프리미엄을 팔지도 선물하지도 않는다")
			button("PassPhase").click()
			eq(WW.phase, nil, code .. ": 「지금 장으로」")
			fits(code .. " 패스(2차)")
			expect(button("Premium") ~= nil and button("PremiumGift") ~= nil, code .. ": 지금 장(2차)의 프리미엄 단추 · 「선물하기」")
			button("PremiumGift").click()
			fits(code .. " 패스(2차 · 선물의 닉네임 칸 — 「지난 축제」 단추와 함께)")
			button("GiftNo").click()
			tabs[6].click()
			acct.wn.mo.cal[2] = 0
		end
		acct.wn.mo.cal[1], acct.wn.mo.st[1], acct.wn.pass.pts = 0, nil, 0
		state.view = viewOf(acct, cid, now)
		tabs[1].click()
		-- 눈꽃 여정(2026-11-27): 처음 · 다 한 것 · 받은 것 · 장 보상까지
		fits(code .. " 여정(처음)")
		local J = Winter.JOURNEY
		local JR = WW.JOURNEY_ROWS
		-- (2026-11-28 다시 그린 창: 왼쪽에 장 다섯 · 오른쪽 목록은 고른 장의 미션만 — 처음에는 아직 받지 않은 첫 장)
		eq(scrolls[#scrolls].contentH, #J.chapters[1].missions * JR.row, code .. ": 여정의 목록(1장의 미션)")
		expect(5 * L.journey.chip + 4 + 26 <= L.bodyH and 6 * 30 + 4 + 26 <= L.bodyH, code .. ": 장 다섯(설날 대축제에는 여섯 — 칸이 30)과 「받기」가 속에 든다")
		expect(button("JourneyTake") == nil and button("ChapterTake") == nil, code .. ": 모두 받는 단추는 없다 · 장 보상 단추는 아직 없다")
		for i, ch in J.chapters do
			for k, m in ch.missions do
				if i <= 2 then
					acct.wn.jr.done[m.id] = true
					if i == 1 then
						acct.wn.jr.got[m.id] = true
					end
				elseif k == 1 then
					acct.wn.jr.done[m.id] = true
				end
			end
		end
		acct.wn.jr.gift.c1 = true
		state.view = viewOf(acct, cid, now)
		view.refresh()
		fits(code .. " 여정(1장 받음 · 2장 다 함 · 3~5장 하나씩)")
		-- 골라 받기(2026-11-30): 고른 장(2장 — 다 했고 아직 받지 않았다)의 미션 줄을 누르면 그 미션 하나만
		expect(hitOn("Mission_dg1") ~= nil and hitOn("Mission_dg2") ~= nil, code .. ": 다 한 미션의 줄이 눌린다")
		state.res = nil
		hitOn("Mission_dg2").Activated:Fire()
		expect(state.did == "journey" and state.arg == "m:dg2", code .. ": 서버에 그 미션(m:dg2)만 보낸다")
		expect(button("ChapterTake") == nil, code .. ": 미션을 다 받기 전에는 장 보상 단추가 없다")
		for _, m in J.chapters[2].missions do
			acct.wn.jr.got[m.id] = true
		end
		state.view = viewOf(acct, cid, now)
		view.refresh()
		fits(code .. " 여정(2장의 미션을 모두 받음 — 장 보상 받기)")
		expect(hitOn("Mission_dg1") == nil, code .. ": 받은 미션의 줄은 눌리지 않는다")
		expect(button("ChapterTake") ~= nil, code .. ": 미션을 모두 받으면 「장 보상 받기」가 나온다")
		button("ChapterTake").click()
		expect(state.did == "journey" and state.arg == "c:c2", code .. ": 서버에 그 장(c:c2)의 보상을 보낸다")
		-- 달빛 버닝: 버닝 캐릭터가 없다 → 「새 캐릭터를 만들 때 정한다」(정하기 단추는 없다 — 2026-11-27)
		tabs[2].click()
		fits(code .. " 버닝(없음)")
		expect(button("BurnPick") == nil and button("BurnTake") == nil, code .. ": 창에서 버닝 캐릭터를 정하지 않는다")
		Winter.burnPick(acct.wn, cid, 1, now)
		state.view = viewOf(acct, cid, now)
		view.refresh()
		fits(code .. " 버닝(내 캐릭터)", true)
		expect(button("BurnTake") == nil, code .. ": 모두 받는 단추는 없다(2026-11-30)")
		expect(hitOn("BurnCell_10") ~= nil and hitOn("BurnCell_30") ~= nil and hitOn("BurnCell_150") ~= nil, code .. ": 마디 열다섯이 눌린다")
		state.did, state.res = nil, nil
		hitOn("BurnCell_30").Activated:Fire()
		expect(state.did == "burnTake" and state.arg == 30, code .. ": 받을 수 있는 마디(Lv.30)를 누르면 그것 하나만 보낸다")
		state.did = nil
		hitOn("BurnCell_40").Activated:Fire()
		expect(state.did == nil and WW.burnSel == 40, code .. ": 아직인 마디는 서버에 보내지 않고 아래에 그 보상의 글을 보인다")
		for _, r in D.burn.rewards do
			WW.burnSel = r.lv
			view.refresh()
			fits(code .. " 버닝(마디 Lv." .. r.lv .. "의 글)", true)
		end
		WW.burnSel = nil
		local a2, _, c2 = account("axion")
		-- 다른 캐릭터가 버닝 캐릭터
		Winter.burnPick(a2.wn, 77, 1, now)
		state.view = viewOf(a2, c2, now)
		state.view.burnName = "가나다라마바사아자차카타"
		view.refresh()
		fits(code .. " 버닝(다른 캐릭터)", true)
		-- 다 받은 뒤
		for _, r in D.burn.rewards do
			acct.wn.burnGot[r.lv] = true
		end
		state.view = viewOf(acct, cid, now)
		state.me = { level = 150, titles = {} }
		view.refresh()
		fits(code .. " 버닝(다 받음)", true)
		state.did = nil
		hitOn("BurnCell_150").Activated:Fire()
		expect(state.did == nil, code .. ": 다 받은 마디는 눌러도 서버에 보내지 않는다")
		WW.burnSel = nil
		-- 눈 치우기(눈꽃 모으기의 칸은 2026-11-30에 뺐다)
		state.me = { level = 30, titles = {} }
		tabs[3].click()
		fits(code .. " 치우기(처음)")
		expect(button("Collect") == nil, code .. ": 「모으기」 단추는 없다")
		expect(button("Hunt").enabled == false, code .. ": 「치우기」는 아직")
		-- 가장 긴 수: 마흔 번 다 · 치우기 다 · 누적 40
		-- 가장 긴 수: 치우기 다 · 누적 38
		acct.wn.hunt.kills, acct.wn.hunt.got, acct.wn.hunt.all, acct.wn.hunt.wk = 1000, 3, 38, Winter.weekOf(now)
		state.view = viewOf(acct, cid, now)
		view.refresh()
		fits(code .. " 치우기(가장 긴 수)")
		expect(button("Hunt").enabled == true, code .. ": 받을 「치우기」가 있다")
		button("Hunt").click()
		eq(state.did, "hunt", code .. ": 서버에 hunt를 보낸다")
		-- 눈꽃 상점
		tabs[4].click()
		fits(code .. " 상점(눈꽃 0)")
		local shopNow = {} -- (둘째 축제의 물건 — phase = 2 — 은 첫눈 축제에 보이지 않는다: 2026-12-23 S846)
		for _, item in D.shop do
			if item.phase == nil then
				table.insert(shopNow, item)
			else
				expect(button("Buy_" .. item.id) == nil, code .. ": 둘째 축제의 물건은 아직 없다 " .. item.id)
			end
		end
		eq(#scrolls >= 1 and scrolls[#scrolls].contentH, math.ceil(#shopNow / 4) * (128 + 6), code .. ": 상점의 목록(칸 넷씩 — 2026-11-28 · 첫눈 축제에는 눈꽃으로 사는 것만)")
		for _, item in shopNow do
			local b = button("Buy_" .. item.id)
			expect(b ~= nil and b.enabled == false, code .. ": 눈꽃이 없으면 구매가 꺼져 있다 " .. item.id)
		end
		Bag.give(h, COIN, 99999)
		state.bagView = Bag.view(h)
		view.refresh()
		fits(code .. " 상점(눈꽃 많음)")
		local buy = button("Buy_mount")
		expect(buy ~= nil and buy.enabled == true, code .. ": 구매가 켜진다")
		state.res = nil
		buy.click()
		expect(state.did == "buy" and state.arg == "mount", code .. ": 서버에 buy mount를 보낸다")
		-- 가진 것 · 한도를 채운 것
		state.cash = { mounts = { "mount_boar_frost" }, pets = { "pet_puff_snow" }, dskins = { "dskin_snow" }, luna = 1234, list = {} }
		state.me = { level = 150, titles = { "snowpicker" } }
		for _, item in D.shop do
			if item.limit then
				acct.wn.shop[item.id] = { k = Winter.periodKey(item, now), n = item.limit }
			end
		end
		state.view = viewOf(acct, cid, now)
		view.refresh()
		fits(code .. " 상점(다 가짐 · 다 삼)")
		expect(button("Buy_mount") == nil and button("Buy_dust") == nil and button("Buy_potion") ~= nil, code .. ": 가진 것 · 다 산 것은 단추가 없다")
		-- 겨울 패스
		state.cash = { mounts = {}, pets = {}, dskins = {}, luna = 1234567, list = {} }
		acct.wn.pass.pts, acct.wn.pass.wp, acct.wn.pass.wk = 0, 0, Winter.weekOf(now)
		state.view = viewOf(acct, cid, now)
		tabs[5].click()
		fits(code .. " 패스(처음)")
		expect(button("PassTake") == nil and hitOn("PassCell_free_1") == nil, code .. ": 모두 받는 단추는 없다 · 닿은 단계가 없으면 눌리는 칸도 없다")
		local prem = button("Premium")
		expect(prem ~= nil, code .. ": 프리미엄의 값 단추")
		prem.click()
		fits(code .. " 패스(프리미엄을 묻는 중)")
		button("AskNo").click()
		expect(button("AskYes") == nil and button("Premium") ~= nil, code .. ": 취소하면 돌아간다")
		button("Premium").click()
		state.res = { ok = false, msg = D.words.lunaShort, view = state.view }
		button("AskYes").click()
		eq(state.did, "premium", code .. ": 서버에 premium을 보낸다")
		-- 프리미엄 선물(2026-12-04 S615 — 사용자 "겨울패스 프리미엄 말하는거야"): 윗줄의 「선물하기」 → 닉네임 칸 · 「보내기」 → 서버에 premiumGift(닉네임)
		state.res, state.did, state.arg = nil, nil, nil
		local gb = button("PremiumGift")
		expect(gb ~= nil, code .. ": 지금 장에 「선물하기」")
		gb.click()
		fits(code .. " 패스(선물의 닉네임 칸)")
		local fld = fields[#fields]
		expect(fld ~= nil and alive(fld) and fld.Name == "GiftTo" and button("GiftGo") ~= nil and button("GiftNo") ~= nil and button("Premium") == nil, code .. ": 닉네임 칸 · 「보내기」 · 「취소」(값 단추는 숨는다)")
		expect(not (Lang.code == "en" and Lang.hasHangul(Lang.t(fld.ph))), code .. ": 닉네임 칸의 안내도 영문")
		button("GiftGo").click()
		expect(state.did == nil, code .. ": 닉네임이 없으면 보내지 않는다")
		fld.type("받을이")
		state.res = { ok = false, msg = "x", view = state.view }
		button("GiftGo").click()
		expect(state.did == "premiumGift" and state.arg == "받을이", code .. ": 서버에 premiumGift(닉네임)")
		expect(button("GiftGo") ~= nil and fields[#fields].Text == "받을이", code .. ": 보내지 못하면 칸이 그대로(적은 닉네임도)")
		state.res = { ok = true, view = state.view } -- (글 없이 — 가짜 서버의 한국어가 영문 화면 검사에 남지 않게)
		button("GiftGo").click()
		expect(button("GiftGo") == nil and button("Premium") ~= nil, code .. ": 보내면 칸이 닫힌다")
		button("PremiumGift").click()
		expect(fields[#fields].Text == "", code .. ": 다음에 열면 빈칸")
		button("GiftNo").click()
		expect(button("GiftGo") == nil and button("Premium") ~= nil, code .. ": 「취소」로 돌아간다")
		state.res = nil
		-- 미션을 다 채운 주 · 12단계 · 프리미엄
		for _, m in D.pass.missions do
			acct.wn.pass.c[m.what] = math.max(acct.wn.pass.c[m.what] or 0, m.n)
		end
		acct.wn.pass.pts, acct.wn.pass.wp, acct.wn.pass.free, acct.wn.pass.paid, acct.wn.pass.prem = 740, 600, 3, 0, true -- (740점 = 12단계 — 한 단계 60점)
		state.view = viewOf(acct, cid, now)
		state.res = nil
		view.refresh()
		fits(code .. " 패스(12단계 · 프리미엄)")
		expect(button("PassTake") == nil and button("Premium") == nil, code .. ": 모두 받는 단추 · 프리미엄 단추는 없다")
		-- 골라 받기(2026-11-30): 닿았고 아직 받지 않은 칸만 눌린다 — 누르면 그 칸 하나만
		expect(hitOn("PassCell_free_3") == nil and hitOn("PassCell_free_4") ~= nil and hitOn("PassCell_free_12") ~= nil and hitOn("PassCell_free_13") == nil, code .. ": 무료 줄 — 받은 3단계까지 · 닿지 않은 13단계는 눌리지 않는다")
		expect(hitOn("PassCell_paid_1") ~= nil and hitOn("PassCell_paid_12") ~= nil, code .. ": 프리미엄 줄 — 닿은 단계가 모두 눌린다")
		state.did = nil
		hitOn("PassCell_free_5").Activated:Fire()
		expect(state.did == "pass" and state.arg == "free:5", code .. ": 서버에 그 칸(free:5)만 보낸다")
		hitOn("PassCell_paid_12").Activated:Fire()
		expect(state.did == "pass" and state.arg == "paid:12", code .. ": 프리미엄 줄의 그 칸(paid:12)")
		-- 띄엄띄엄 받은 칸(7단계)은 다시 눌리지 않는다
		acct.wn.pass.fx[7] = true
		state.view = viewOf(acct, cid, now)
		view.refresh()
		expect(hitOn("PassCell_free_7") == nil and hitOn("PassCell_free_6") ~= nil, code .. ": 골라 받은 7단계는 받은 칸 · 그 앞의 6단계는 그대로 받을 수 있다")
		acct.wn.pass.fx[7] = nil
		-- 서른 단계를 다 오름
		acct.wn.pass.pts, acct.wn.pass.free, acct.wn.pass.paid = D.pass.steps * D.pass.per, 30, 30
		state.view = viewOf(acct, cid, now)
		view.refresh()
		fits(code .. " 패스(끝)")
		-- 단계마다의 보상의 글이 그 칸에 든다
		local colW = math.floor((w - 8 - 46) / 2) - 4
		for k = 1, D.pass.steps do
			for _, line in { "free", "paid" } do
				local text = WW.stepText(line, k)
				expect(pixelText.Measure(text, "small") <= colW, ("%s: %s %d단계의 글이 든다 「%s」(%d / %d)"):format(code, line, k, Lang.t(text), pixelText.Measure(text, "small"), colW))
			end
		end
		-- 같은 판으로 다시 그리라고 하면 그대로 둔다(밀어 둔 목록이 맨 위로 돌아가지 않게)
		local before = #groups
		view.refresh()
		eq(#groups, before, code .. ": 바뀐 것이 없으면 다시 그리지 않는다")
		-- 이벤트가 아닐 때
		state.view = Winter.view(acct.wn, acct, cid, FROM - 100)
		view.refresh()
		fits(code .. " 이벤트 전")
		expect(button("Hunt") == nil and hitOn("PassCell_free_1") == nil, code .. ": 이벤트가 아니면 속이 없다")
		-- 서버의 글(요청의 답 · 알림)
		for _, key in { "off", "full", "burnDone", "burnHave", "burnNot", "burnLow", "burnNewOnly", "journeyNone", "pickBad", "passLock", "huntWeekFull", "once", "dayFull", "weekFull", "soldOut", "passNone", "premiumGot", "premiumOwn", "lunaShort" } do
			local text = D.words[key]
			expect(pixelText.Measure(text, "small") <= w, ("%s: 결과 줄의 글이 든다 %s(%d / %d)"):format(code, key, pixelText.Measure(text, "small"), w))
			expect(not (code == "en" and Lang.hasHangul(Lang.t(text))), code .. ": 영문이 있다 " .. key)
		end
		local Format = req("ReplicatedStorage/shared/lune/ui/format")
		for _, text in {
			Format.fill(D.words.short, { have = 99999, n = 1500 }), Format.fill(D.words.huntNot, { n = 200 }), Format.fill(D.words.burnHigh, { n = 148 }),
			Format.fill(D.words.huntGot, { n = 750 }), Format.fill(D.words.dustJackpot, { n = Format.short(1234000) }),
			Format.fill(D.words.bought, { what = Winter.what(Winter.item("mount"), 1) }), Format.fill(D.words.bought, { what = Winter.what(Winter.item("scroll"), 1) }),
		} do
			expect(pixelText.Measure(text, "small") <= w, ("%s: 결과 줄의 글이 든다 「%s」"):format(code, Lang.t(text)))
			expect(not (code == "en" and Lang.hasHangul(Lang.t(text))), ("%s: 영문이 있다 「%s」"):format(code, Lang.t(text)))
		end
		-- 여정의 알림(화면 위 — 미션마다)
		for _, ch in Winter.JOURNEY.chapters do
			for _, m in ch.missions do
				local text = Format.fill(D.words.journeyNew, { name = m.name })
				expect(pixelText.Measure(text, "small") <= 2 * 480 - 40, ("%s: 여정 알림이 두 줄 안에 든다 「%s」"):format(code, Lang.t(text)))
				expect(not (code == "en" and Lang.hasHangul(Lang.t(text))), ("%s: 여정 알림에 영문이 있다 「%s」"):format(code, Lang.t(text)))
			end
		end
		-- 화면 위의 알림
		local sub = Format.fill(D.words.bannerSub, { from = Format.fill(D.words.date, { m = 12, d = 3 }), to = Format.fill(D.words.date, { m = 12, d = 30 }), pass = D.pass.phases[1].name, ["until"] = Format.fill(D.words.date, { m = D.to[2], d = D.to[3] }) }) -- (버닝이 끝나는 날을 따로 적는다 — 2026-12-29 S903)
		expect(pixelText.Measure(sub, "small") <= 2 * 480 - 40, code .. ": 시작 알림의 둘째 줄이 두 줄 안에 든다")
		expect(not (code == "en" and Lang.hasHangul(Lang.t(sub))), code .. ": 시작 알림에 영문이 있다")
		for _, b in D.hunt.buffs do
			local text = Format.fill(D.words.buffOpen, { what = Winter.buffText(b) })
			expect(not (code == "en" and Lang.hasHangul(Lang.t(text))), ("%s: 버프 알림에 영문이 있다 「%s」"):format(code, Lang.t(text)))
		end
		state.cash = { mounts = {}, pets = {}, dskins = {}, luna = 1234, list = {} }
		state.me = { level = 30, titles = {} }
	end
	if not LANG_SWEEP then
		pixelText.SetTranslator(nil)
	end
	Lang.set("ko")
end

-- ---- ⑪ 눈꽃 여정 · 만들 때의 버닝(2026-11-27) ----
--  사용자: "겨울이벤트 보상도 어느정도 플레이했을때 어떤보스를깼을때, 어떤던전을 깼을때 이 게임을 자연스럽게 알아가면서 보상을획득해서 재미를붙여야해"
do
	local J = Winter.JOURNEY
	local now = FROM + 3600
	-- 자료: 다섯 장 · 장마다 칭호 + 펫 · 탈것 · 그 그림이 UI 키트에
	expect(#J.chapters == 10 and J.chapters[5].phase == nil and J.chapters[6].phase == 2 and J.chapters[10].phase == 2, "눈꽃 여정 다섯 장 + 설날 여정 다섯 장(2026-12-30 S916 — 시험 356)")
	local ids = {}
	for _, ch in J.chapters do
		local title, ride = false, false
		for _, r in ch.give do
			title = title or r.k == "title"
			if r.k == "pet" or r.k == "mount" then
				ride = true
				expect(KIT.parts.icons.icons["ride_" .. r.id] ~= nil and KIT.parts.pics.icons["ride_" .. r.id] ~= nil, "여정: 장 보상의 그림(18 · 24점) " .. r.id)
			end
		end
		expect(ch.phase == 2 or (title and ride), "여정: 장 보상 = 한정 칭호 + 펫 · 탈것 " .. ch.id)
		for _, m in ch.missions do
			expect(ids[m.id] == nil, "여정: 미션 이름이 겹치지 않는다 " .. m.id)
			ids[m.id] = true
			expect(#m.give >= 1, "여정: 미션마다 보상 " .. m.id)
		end
	end
	-- 이벤트 밖에서는 적지 않는다
	local acct, h, cid = account("riven")
	local t = acct.wn
	eq(#Winter.journeyMark(t, "daily", nil, nil, nil, nil, FROM - 10), 0, "여정: 이벤트 전에는 적지 않는다")
	-- 그 일 · 그 보스 · 그 난이도
	local got = Winter.journeyMark(t, "daily", nil, nil, nil, nil, now)
	expect(#got == 1 and got[1].id == "daily1" and t.jr.done.daily1, "여정: 일일 의뢰")
	eq(#Winter.journeyMark(t, "daily", nil, nil, nil, nil, now), 0, "여정: 한 번만")
	-- (2026-12-01 밤 점검: 그 던전이나 그보다 높은 구간의 던전 — 버닝 캐릭터가 구간을 넘겨 버려도 다음 던전으로 찬다)
	eq(#Winter.journeyMark(t, "dungeon", "zz", nil, nil, nil, now), 0, "여정: 없는 던전은 아니다")
	got = Winter.journeyMark(t, "dungeon", "dg1", nil, nil, nil, now)
	expect(#got == 1 and got[1].id == "dg1" and not t.jr.done.dg2, "여정: 던전 dg1(더 높은 던전의 미션은 차지 않는다)")
	got = Winter.journeyMark(t, "dungeon", "dg9", nil, nil, nil, now)
	expect(#got == 1 and got[1].id == "dg2", "여정: 더 높은 구간의 던전(dg9)을 끝내면 그 아래 던전의 미션(dg2)도 찬다")
	expect(Winter.journeyMark(t, "rift", "rf1", nil, nil, nil, now)[1].id == "rf1", "여정: 토벌 rf1")
	got = Winter.journeyMark(t, "boss", "lavagiant", "hard", nil, nil, now)
	expect(#got == 2 and t.jr.done.lava and t.jr.done.lavaH, "여정: 하드 용암 거인 = 「용암 거인」과 「하드 용암 거인」 둘")
	-- (2026-12-04 사용자 "겨울이벤트 마지막 하드잔재 너무 어려워 하드거인도 너무 어렵고 잔재 빼고, 노말거인으로 미션 완화하자": 5장의 잔재 미션 둘을 뺐다 · 하드 거인 → 노말도 된다)
	got = Winter.journeyMark(t, "boss", "firstdragon", "normal", nil, nil, now)
	eq(#got, 0, "여정: 잔재는 더 미션이 아니다(노말)")
	eq(#Winter.journeyMark(t, "boss", "firstdragon", "hard", nil, nil, now), 0, "여정: 잔재는 더 미션이 아니다(하드)")
	do
		local names = {}
		for _, ch in Winter.DATA.journey.chapters do
			for _, m in ch.missions do
				names[m.id] = m
			end
		end
		expect(names.remnant == nil and names.remnantH == nil and names.lavaH ~= nil and names.lavaH.mode == nil, "여정 5장: 잔재 둘이 없고 「용암 거인」은 난이도를 가리지 않는다")
		-- 노말 용암 거인 하나로 4장 · 5장의 거인 미션이 함께 찬다
		local a2 = account("riven")
		local t2 = a2.wn
		local g2 = Winter.journeyMark(t2, "boss", "lavagiant", "normal", nil, nil, now)
		expect(#g2 == 2 and t2.jr.done.lava and t2.jr.done.lavaH, "여정: 노말 용암 거인 = 4장 「용암 거인」과 5장 「용암 거인(노말 · 하드)」 둘")
		-- 바꾸기 전에 4장의 거인만 했던 계정(그때는 5장이 하드였다): 10초마다 보는 것(journeyTick)이 5장의 것도 다 한 것으로 친다(same)
		local a3 = account("riven")
		local t3 = a3.wn
		t3.jr.done.lava = true
		local g3 = Winter.journeyTick(t3, 900, { level = 1, job = 1 }, now)
		local hit = false
		for _, m in g3 do
			hit = hit or m.id == "lavaH"
		end
		expect(hit and t3.jr.done.lavaH, "여정: 전에 4장의 「용암 거인」을 했으면 5장의 것도 다 한 것(알림도 뜬다)")
		eq(#Winter.journeyTick(t3, 900, { level = 1, job = 1 }, now), 0, "여정: 한 번만")
	end
	-- 레벨 · 차수 · 각성기는 이벤트에서 처음 본 것에서 오른 것만
	local old = Winter.journeyTick(t, 500, { level = 120, job = 4, awaken = true }, now)
	expect(#old == 0 and t.jr.seen[500].l == 120, "여정: Lv.120 · 4차 · 각성한 캐릭터로 들어오기만 해서는 채워지지 않는다")
	old = Winter.journeyTick(t, 500, { level = 121, job = 4, awaken = true }, now)
	expect(#old == 0 and not t.jr.done.lv10 and not t.jr.done.job4 and not t.jr.done.awaken, "여정: 높은 캐릭터의 레벨업으로는 낮은 미션이 채워지지 않는다")
	Winter.journeyTick(t, cid, { level = 1, job = 1 }, now)
	got = Winter.journeyTick(t, cid, { level = 35, job = 3, friends = 1, --[[ (친구 수는 이제 보지 않는다) ]] guild = true, region = "r6" }, now)
	local names = {}
	for _, m in got do
		names[m.id] = true
	end
	expect(names.lv10 and names.job2 and names.job3 and not names.job4 and not names.friend and names.guild and names.r6, "여정: 새 캐릭터가 오르며 밟는다(Lv.10 · 2 · 3차 · 길드 · 새 지역 — 「친구 사귀기」는 없다)")
	got = Winter.journeyTick(t, cid, { level = 150, job = 4, awaken = true }, now)
	names = {}
	for _, m in got do
		names[m.id] = true
	end
	expect(names.job4 and names.awaken, "여정: 4차 전직 · 각성기")
	-- 받기: 앞에서부터 · 1장을 모두 받으면 장 보상(칭호 · 펫)
	local ready = Winter.journeyReady(t, now)
	expect(ready > 0, "여정: 받을 것 " .. ready)
	eq(Winter.ready(t, cid, 1, now) >= ready, true, "여정: 이벤트의 받을 것에 든다")
	acct.bm = acct.bm or Cash.new()
	-- 골라 받기(2026-11-30): 그 미션 하나만 · 장 보상은 그 장의 미션을 모두 받은 뒤에
	local n, why, titles = Winter.journeyClaim(t, acct, h, now, 1, "m:daily1")
	expect(n == 1 and why == nil and t.jr.got.daily1 and not t.jr.got.lv10, "여정: 고른 미션(일일 의뢰) 하나만 받았다")
	eq(select(2, Winter.journeyClaim(t, acct, h, now, 1, "m:daily1")), "none", "여정: 받은 미션은 다시 받지 못한다")
	eq(select(2, Winter.journeyClaim(t, acct, h, now, 1, "m:rf3")), "none", "여정: 아직 하지 않은 미션") -- (m:dg2는 위에서 더 높은 던전으로 채웠다 — 2026-12-01 밤)
	eq(select(2, Winter.journeyClaim(t, acct, h, now, 1, "m:friend")), "bad", "여정: 없는 미션(친구 사귀기)")
	eq(select(2, Winter.journeyClaim(t, acct, h, now, 1, 7)), "bad", "여정: 꼴이 다른 것")
	eq(select(2, Winter.journeyClaim(t, acct, h, now, 1, "c:c1")), "none", "여정: 미션이 남은 장의 보상은 받지 못한다")
	for _, id in { "lv10", "job2", "rf1" } do
		eq(select(1, Winter.journeyClaim(t, acct, h, now, 1, "m:" .. id)), 1, "여정: 1장의 미션 " .. id)
	end
	n, why, titles = Winter.journeyClaim(t, acct, h, now, 1, "c:c1")
	expect(n == 1 and why == nil and t.jr.gift.c1, "여정: 1장의 미션을 모두 받은 뒤 장 보상")
	expect(table.find(titles, "snowstep") ~= nil and acct.bm.pets.pet_star_snow == true, "여정: 1장 보상 = 칭호 「눈꽃 여행자」 · 펫 「아기 눈꽃별」")
	-- 남은 것 모두(번호 없이 — 시험의 길)
	n, why = Winter.journeyClaim(t, acct, h, now, 1)
	expect(n > 0 and (why == nil or why == "full"), ("여정: 남은 것을 받았다 %d(%s)"):format(n, tostring(why)))
	expect(t.jr.got.lv10 and t.jr.got.daily1 and t.jr.got.job2 and t.jr.got.rf1 and t.jr.gift.c1, "여정: 1장의 미션 넷과 장 보상까지")
	expect(table.find(titles, "snowstep") ~= nil and acct.bm.pets.pet_star_snow == true, "여정: 1장 보상 = 칭호 「눈꽃 여행자」 · 펫 「아기 눈꽃별」")
	expect(not t.jr.gift.c2, "여정: 2장은 미션이 남았다(던전 dg2 · 토벌 rf3 · 그림자 사수)")
	eq(Winter.journeyReady(t, now), 0, "여정: 다 받았다")
	eq(select(2, Winter.journeyClaim(t, acct, h, now, 1)), "none", "여정: 받을 것이 없다")
	eq(select(2, Winter.journeyClaim(t, acct, h, END + 5, 1)), "off", "여정: 끝난 뒤에는 받지 못한다")
	-- 저장
	local u = Account.unpack(Account.pack(acct)).wn
	expect(u.jr.done.lavaH and u.jr.got.lv10 and u.jr.gift.c1 and u.jr.seen[500] and u.jr.seen[500].l == 120 and u.jr.seen[cid].a == false, "여정: 저장")
	local saved = Account.pack(acct)
	saved.wn.jr = { done = { "nope", 3 }, got = "x", gift = { "c9" }, seen = { { c = -1, l = 5, j = 1 } } }
	u = Account.unpack(saved).wn
	expect(next(u.jr.done) == nil and next(u.jr.got) == nil and next(u.jr.gift) == nil and next(u.jr.seen) == nil, "여정: 꼴이 이상한 것은 버린다")
	-- 만들 때의 버닝: 고르는 판의 burnAsk(이벤트 동안 · 아직 없을 때만)
	Winter.clock = function()
		return now
	end
	local a3 = account("axion")
	expect(Account.view(a3).burnAsk == true, "고르는 판: 이벤트 동안 · 버닝 캐릭터가 없으면 묻는다")
	Winter.burnPick(a3.wn, a3.chars[1].id, 1, now)
	expect(Account.view(a3).burnAsk == false, "고르는 판: 정한 뒤에는 묻지 않는다")
	Winter.clock = function()
		return FROM - 100
	end
	expect(Account.view(account("axion")).burnAsk == false, "고르는 판: 이벤트 밖에서는 묻지 않는다")
	Winter.clock = os.time
	-- 만들 때 묻는 글(영문 · 칸)
	for _, code in { "ko", "en" } do
		Lang.set(code)
		for _, text in { D.words.createAsk.title, D.words.createAsk.yes, D.words.createAsk.no, D.words.burnTag } do
			expect(not (code == "en" and Lang.hasHangul(Lang.t(text))), ("%s: 만들 때 묻는 글에 영문 「%s」"):format(code, Lang.t(text)))
		end
		for _, line in D.words.createAsk.lines do
			local Format = req("ReplicatedStorage/shared/lune/ui/format")
			local text = Format.fill(line, { to = D.burn.to })
			expect(not (code == "en" and Lang.hasHangul(Lang.t(text))), ("%s: 만들 때 묻는 글에 영문 「%s」"):format(code, Lang.t(text)))
		end
	end
	Lang.set("ko")
end

-- (「겨울 내내」를 되돌린다)
Winter.More.ready = MORE_WAS.ready
for i, th in Winter.More.DATA.themes do
	th.bonus = MORE_WAS.bonus[i]
end

-- ---- 공짜 보상의 경험치 쿠폰 = 교환 불가(2026-12-20 S809 사용자 「이벤트로 뿌리는 무료경쿠는 싹다 교불이여야해 … 상점구매 경쿠만 교환가능」) ----
--  겨울 자료 전체를 훑어: 상점의 쿠폰(bm_exp)은 패스의 유료 줄(paid — 루나로 산 줄) 안에만 · 그 밖은 모두 bm_exp_nt
do
	local WD = req("ReplicatedStorage/shared/lune/data/winter.generated")
	local free, paid, nt = 0, 0, 0
	local function walk(t, inPaid: boolean, path: string)
		for k, v in t do
			if v == "bm_exp" then
				if inPaid then
					paid += 1
				else
					free += 1
					expect(false, "공짜 보상에 상점의 경험치 쿠폰: " .. path .. "." .. tostring(k))
				end
			elseif v == "bm_exp_nt" then
				nt += 1
			elseif typeof(v) == "table" then
				walk(v, inPaid or k == "paid", path .. "." .. tostring(k))
			end
		end
	end
	walk(WD, false, "winter")
	expect(free == 0 and paid > 0 and nt > 20, ("공짜 보상의 쿠폰은 모두 교환 불가(교환 불가 %d곳 · 유료 줄의 상점 쿠폰 %d곳)"):format(nt, paid))
end
