-- 「달의 계승자」 — 쿠폰 탈것 「떠도는 책」(mount_book · 2026-10-21).
--  사용자: "간단한 탈것 하나 만들어볼래? 무료로뿌릴거고 쿠폰용이야 애니메이션 소요가 심하지않게 이미 있는 떠도는 책 몬스터에서 위에 플레이어가 타는형식으로
--   라이딩 만들고 이동속도는 유료보다 느리게 그냥 플레이어 이동속도로 만들어줘"
--  보는 것: ① 탈것 표(쿠폰 · 걷는 빠르기 1 — 유료 셋은 mountSpeed) ② 달빛 상점의 상품이 아니다 ③ 그림 = 몬스터 「떠도는 책」의 장 수 · 칸 크기 그대로 · 서기 · 뛰기 · 점프와 영웅 앞에 다시 그리는 것 · 아이콘
--   ④ 쿠폰의 셈(탈것을 받고 고른 것이 없으면 고른다 · 이미 고른 것은 그대로) ⑤ 서버(번호 → 탈것 · 저장 · 쓴 쿠폰을 지금의 목록에 맞춤 · 관리자의 쿠폰 기록 지우기가 탈것도 뺀다)
local RIDE = req("ReplicatedStorage/shared/lune/data/ride.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local BM = req("ReplicatedStorage/shared/lune/data/bm.generated")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local Quick = req("ReplicatedStorage/shared/lune/ui/quick")

-- ① 탈것 표
local book = nil
for _, m in RIDE.mounts do
	if m.id == "mount_book" then
		book = m
	elseif not m.free and not string.find(m.id, "^mount_golem") then -- (거대 탈것 「이끼 골렘」 · 「황금 골렘」(2026-10-29)은 일부러 느리다 — speed 0.6 · 2026-10-22 · 시험 80)
		expect(m.speed == nil, m.id .. ": 유료 탈것은 따로 빠르기를 적지 않는다(mountSpeed)")
	end
end
expect(book ~= nil, "탈것 표에 「떠도는 책」")
eq(book.name, "떠도는 책", "이름")
eq(book.free, "coupon", "쿠폰으로만 받는다")
eq(book.speed, 1, "걷는 빠르기 그대로(빠르기 배수 1)")
expect(RIDE.mountSpeed > book.speed, ("유료 탈것(%.1f배)보다 느리다"):format(RIDE.mountSpeed))
expect(typeof(book.line) == "string" and book.line ~= "", "가방의 설명 한 줄")
expect(Cash.MOUNT.mount_book ~= nil, "서버의 탈것 표에도(타기 · 내리기)")
eq(Quick.ride("mount_book"), "mount", "퀵슬롯에 놓으면 탈것")

-- ② 상품이 아니다
for _, p in BM.products do
	expect(p.id ~= "mount_book", "달빛 상점의 상품이 아니다(쿠폰으로만)")
end
for _, ids in BM.shop.rows do
	expect(table.find(ids, "mount_book") == nil, "상점의 어느 탭에도 없다")
end

-- ③ 그림
do
	local mon, c = CHARS.chars.book, CHARS.chars.mount_book
	expect(c ~= nil, "탈것의 그림")
	eq(c.fw, mon.fw, "칸 폭 = 몬스터의 칸")
	eq(c.fh, mon.fh, "칸 높이 = 몬스터의 칸")
	eq(c.ox, mon.ox, "기준점(가로) = 몬스터의 것")
	expect(c.oy > mon.oy, "땅에서 띄운다(책갈피 끈이 땅에 끌리지 않게)")
	eq(c.size, CHARS.chars.mount_wolf.size, "다른 탈것과 같은 배율")
	for _, clip in { "idle", "run", "jump" } do
		expect(c.clips[clip] ~= nil and c.clips[clip .. "_front"] ~= nil, clip .. ": 탈것과 영웅 앞에 다시 그리는 것")
		eq(#c.clips[clip].frames, #mon.clips.idle.frames, clip .. ": 몬스터의 여섯 장")
		eq(#c.clips[clip .. "_front"].frames, #c.clips[clip].frames, clip .. ": 앞에 다시 그리는 것도 같은 장 수")
		-- 책 전체를 영웅 앞에(이어서 사용자 "책 라이딩 z인덱스가 플레이어가 더 높으면 안됩니다 . 책이 우선으로 보여져야해요"): 앞에 다시 그리는 장 = 탈것의 그 장(그림판의 같은 칸)
		for i, f in c.clips[clip].frames do
			eq(table.concat(c.clips[clip .. "_front"].frames[i], ","), table.concat(f, ","), ("%s %d장: 책 전체가 영웅 앞에"):format(clip, i))
		end
		for _, v in book.bob[clip] do
			eq(v, 0, clip .. ": 영웅이 흔들리지 않는다(세로)")
		end
		for _, v in book.bobx[clip] do
			eq(v, 0, clip .. ": 영웅이 흔들리지 않는다(가로)")
		end
	end
	expect(c.clips.run.fps > c.clips.idle.fps, "달릴 때 책장이 더 빨리 퍼덕인다")
	expect(book.seat.dy < 0, "영웅은 책 위에 앉는다")
end
expect(KIT.parts.icons.icons.ride_mount_book ~= nil and KIT.parts.pics.icons.ride_mount_book ~= nil, "아이콘 18점 · 24점")

-- ④ 쿠폰의 셈
do
	local acct = Account.new()
	local ok, got = Cash.redeem(acct, { code = "TESTBOOK", mount = "mount_book" }, 1000)
	expect(ok and got.mount == "mount_book" and got.pet == nil, "쓰면 탈것을 받는다")
	expect(acct.bm.mounts.mount_book == true and acct.bm.mount == "mount_book", "고른 탈것이 없으면 그것을 고른다")
	expect(acct.bm.petOut == false, "펫은 그대로(없다)")
	local acct2 = Account.new()
	acct2.bm.mounts.mount_wolf, acct2.bm.mount = true, "mount_wolf"
	expect(Cash.redeem(acct2, { code = "TESTBOOK", mount = "mount_book" }, 1000), "다른 계정도 쓴다")
	eq(acct2.bm.mount, "mount_wolf", "이미 고른 탈것은 그대로")
	local bad, why = Cash.redeem(Account.new(), { code = "NOPE", mount = "mount_none" }, 1000)
	expect(not bad and why == "없는 탈것이다", "없는 탈것이면 쓰지 않는다")
	local back = Cash.unpack(Cash.pack(acct.bm), Account.MAX)
	expect(back.mounts.mount_book == true and back.mount == "mount_book", "받은 탈것이 저장된다")
end

-- ⑤ 서버
local function json(v)
	if typeof(v) ~= "table" then
		return v
	end
	local out = {}
	for k, x in v do
		out[k] = json(x)
	end
	return out
end
local disk = {}
local handlers, fired = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(fired, { name = name, player = player, args = { ... } })
	end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local names = {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return json(disk[id]) end,
	saveAccount = function(id, value)
		disk[id] = json(value)
		return true
	end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id)
		if names[key] ~= nil and names[key] ~= id then
			return false
		end
		names[key] = id
		return true
	end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end,
	rankRemove = function() end,
	rankTop = function() return {} end,
	rankInfoSet = function() end,
	rankInfoGet = function() return nil end,
	rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, json(fn(nil)) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Coupons = req("ServerScriptService/server/lune/modules/coupons")
local Admin = req("ServerScriptService/server/lune/modules/admin")
World.start()
local code = nil
for _, def in Coupons.LIST do
	if def.mount == "mount_book" then
		code = def.code
	end
end
expect(code ~= nil, "「떠도는 책」을 주는 쿠폰 번호가 있다")
expect(Cash.couponCode(code) == code, "번호의 꼴(대문자 · 숫자 · 24자 안) — " .. tostring(code))
local function person(id: number, name: string)
	local p = { UserId = id, Name = "u" .. id, DisplayName = "u" .. id, attrs = {} }
	p.SetAttribute = function(self, k, v) self.attrs[k] = v end
	p.Kick = function() end
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, "riven")
	handlers.Chars(p, "enter", made.id)
	return p, World.session(p)
end
local p, s = person(7201, "책타는손님")
local r = handlers.Coupon(p, string.lower(code))
expect(r and r.ok and r.mount == "mount_book", "맞는 번호면 탈것을 받는다 — " .. tostring(r and r.why))
expect(s.acct.bm.mounts.mount_book and s.acct.bm.mount == "mount_book", "계정에 들어오고 고른 탈것이 된다")
expect(disk[p.UserId] and disk[p.UserId].bm.mounts and table.find(disk[p.UserId].bm.mounts, "mount_book") ~= nil, "바로 저장한다")
local cashGot = false
for _, f in fired do
	cashGot = cashGot or (f.name == "CashGot" and f.player == p and f.args[1] == "mount_book")
end
expect(cashGot, "화면에 알린다(가진 것을 다시 읽는다)")
local r2 = handlers.Coupon(p, code)
expect(r2 and not r2.ok and r2.why == "이미 쓴 쿠폰이다", "두 번째는 안 된다")
local rideRes = handlers.Cash(p, "ride", "mount_book")
expect(rideRes and rideRes.ok and rideRes.riding and s.riding == true, "받은 탈것에 탄다")
local off = handlers.Cash(p, "ride", false)
expect(off and off.ok and not off.riding, "내린다")
World.removePlayer(p)

-- 쓴 쿠폰을 지금의 목록에 맞춘다(쿠폰의 탈것이 없는 계정)
do
	local old = Account.new()
	old.bm.coupons[code] = 1000
	disk[7202] = json(Account.pack(old))
	local q = { UserId = 7202, Name = "u7202", DisplayName = "u7202", attrs = {} }
	q.SetAttribute = function(self, k, v) self.attrs[k] = v end
	q.Kick = function() end
	handlers.Ready(q)
	local sq = World.session(q)
	expect(sq.acct.bm.mounts.mount_book == true and sq.acct.bm.mount == "mount_book", "쓴 쿠폰의 탈것이 없으면 넣어 준다")
	World.removePlayer(q)
end

-- 관리자의 「쿠폰 기록 지우기」가 쿠폰 탈것도 뺀다(산 탈것은 그대로)
do
	local pa = { UserId = next(Admin.IDS), Name = "admin", DisplayName = "admin", attrs = {} }
	pa.SetAttribute = function(self, k, v) self.attrs[k] = v end
	pa.Kick = function() end
	handlers.Ready(pa)
	local mk = handlers.Chars(pa, "create", "책영상", "axion")
	handlers.Chars(pa, "enter", mk.id)
	local sa = World.session(pa)
	expect(handlers.Coupon(pa, code).ok, "관리자도 쿠폰을 쓴다")
	sa.acct.bm.mounts.mount_deer = true -- 산 탈것
	local res = handlers.Admin(pa, "coupons")
	expect(res and res.ok and string.find(res.msg or "", "탈것", 1, true) ~= nil, "쿠폰 기록을 지운다 — " .. tostring(res and res.msg))
	expect(not sa.acct.bm.mounts.mount_book and sa.acct.bm.mount == false, "쿠폰 탈것이 빠지고 고른 것도 풀린다")
	expect(sa.acct.bm.mounts.mount_deer == true, "산 탈것은 그대로")
	local again = handlers.Coupon(pa, code)
	expect(again and again.ok and sa.acct.bm.mounts.mount_book, "다시 처음부터 쿠폰을 쓸 수 있다")
	World.removePlayer(pa)
end

-- 레벨 순위 1위 선물 「백금 사슴」(mount_deer_gold · 2026-10-25 사용자: "… 만렙 축하선물로줄거야" → "랭킹 1등으로 한사람만주는거야 백금사슴")
--  보는 것: ① 탈것 표(free = max · 수정 사슴과 같은 칸 · 장 수 · 빠르기) ② 상점의 상품이 아니다 — 누가 받는지(1위 한 사람만)는 시험 88
do
	local gift, deer = nil, nil
	for _, q in RIDE.mounts do
		if q.id == "mount_deer_gold" then
			gift = q
		elseif q.id == "mount_deer" then
			deer = q
		end
	end
	expect(gift ~= nil and gift.free == "max", "탈것 표에 백금 사슴(free = max)")
	expect(gift and deer and gift.speed == deer.speed, "빠르기는 수정 사슴과 같다")
	local a, b = CHARS.chars.mount_deer_gold, CHARS.chars.mount_deer
	expect(a ~= nil and b ~= nil and a.fw == b.fw and a.fh == b.fh and a.clips.run.n == b.clips.run.n and a.clips.idle.n == b.clips.idle.n, "그림: 수정 사슴과 같은 칸 · 같은 장 수")
	local inShop = false
	for _, q in BM.products do
		inShop = inShop or q.id == "mount_deer_gold"
	end
	expect(not inShop, "달빛 상점에서 팔지 않는다")
end
-- 레벨 순위 2위 「실버 사슴」 · 3위 「동색 사슴」(2026-10-26 — 누가 받는지는 시험 88): 표(free = max2 · max3) · 수정 사슴과 같은 칸 · 장 수 · 빠르기 · 상점에서 팔지 않는다
do
	for _, case in { { "mount_deer_silver", "max2" }, { "mount_deer_bronze", "max3" } } do
		local gift, deer = nil, nil
		for _, q in RIDE.mounts do
			if q.id == case[1] then
				gift = q
			elseif q.id == "mount_deer" then
				deer = q
			end
		end
		expect(gift ~= nil and gift.free == case[2], ("탈것 표에 %s(free = %s)"):format(case[1], case[2]))
		expect(gift and deer and gift.speed == deer.speed, "빠르기는 수정 사슴과 같다 " .. case[1])
		local g, d = CHARS.chars[case[1]], CHARS.chars.mount_deer
		expect(g ~= nil and d ~= nil and g.fw == d.fw and g.fh == d.fh and g.clips.run.n == d.clips.run.n and g.clips.idle.n == d.clips.idle.n, "그림: 수정 사슴과 같은 칸 · 같은 장 수 " .. case[1])
		local inShop = false
		for _, q in BM.products do
			inShop = inShop or q.id == case[1]
		end
		expect(not inShop, "달빛 상점에서 팔지 않는다 " .. case[1])
	end
end

-- 기도 탑의 일일 의뢰를 서버로(2026-10-25 — 셈은 시험 36): 탑 앞에서 수락 · 다 잡으면 보상 받기(경험치 · 달가루 · 달돈 없음) · 탑에서 멀면 안 된다
do
	local pt, st = person(7401, "기도탑손님")
	st.hero.level = 60
	World.jump(pt, "ct")
	local tower = nil
	for _, n in req("ReplicatedStorage/shared/lune/data/scenes.generated").scenes.ct.npcs do
		if n.id == "tower" then
			tower = n
		end
	end
	expect(tower ~= nil, "은달 항구에 기도 탑의 자리")
	st.hero.x, st.hero.y = tower.x + 300, tower.y
	local far = handlers.Daily(pt, "accept", "tower", 1)
	expect(far and not far.ok, "탑에서 멀면 받지 못한다")
	st.hero.x = tower.x
	local r1 = handlers.Daily(pt, "accept", "tower", 1)
	expect(r1 and r1.ok, "탑 앞에서 수락한다 — " .. tostring(r1 and r1.why))
	local t = st.hero.daily.tower and st.hero.daily.tower.tasks[1]
	expect(t ~= nil and t.st == 1, "하는 중")
	if t then
		t.have = t.n
	end
	local dust0, money0 = st.hero.dust, st.hero.money
	local r2 = handlers.Daily(pt, "turn", "tower", 1)
	expect(r2 and r2.ok and r2.reward and r2.reward.dust > 0 and r2.reward.money == 0, "보상 받기: 달가루 > 0 · 달돈 0 — " .. tostring(r2 and r2.why))
	expect(st.hero.dust > dust0 and st.hero.money == money0, "달가루가 늘고 달돈은 그대로")
	World.removePlayer(pt)
end

-- 누적 접속 10만 기념 쿠폰 LUNE100K(2026-12-16 S782): 탈것 「보라 오리」 + 이름표 · 말풍선(계정) + 칭호 「함께한 10만」(쓴 캐릭터) — 한 번에 · 한 계정에 한 번
do
	local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
	local def = nil
	for _, d in Coupons.LIST do
		if d.code == "LUNE100K" then
			def = d
		end
	end
	expect(def ~= nil and def.mount == "mount_k100_duck" and def.ntag == "ntag_k100" and def.bubble == "bub_k100" and def.title == "k100", "쿠폰 LUNE100K = 오리 · 이름표 · 말풍선 · 칭호")
	expect(Cash.MOUNT.mount_k100_duck ~= nil and Cash.NTAG.ntag_k100 ~= nil and Cash.BUBBLE.bub_k100 ~= nil and Titles.def("k100") ~= nil, "넷 모두 게임 표에 있다")
	local duck, bookQ = nil, nil
	for _, q in RIDE.mounts do
		if q.id == "mount_k100_duck" then
			duck = q
		elseif q.id == "mount_book" then
			bookQ = q
		end
	end
	expect(duck and bookQ and duck.speed == bookQ.speed and duck.speed == 1, "오리의 빠르기 = 걷기(떠도는 책과 같다)")
	local inShop = false
	for _, q in BM.products do
		inShop = inShop or q.id == "mount_k100_duck"
	end
	expect(not inShop, "오리는 달빛 상점에서 팔지 않는다")
	local p5, s5 = person(7501, "오리손님")
	local n0 = #fired
	local r = handlers.Coupon(p5, "lune-100k")
	expect(r and r.ok and r.mount == "mount_k100_duck" and r.ntag == "ntag_k100" and r.bubble == "bub_k100" and r.title == "k100", "받는 것 넷 — " .. tostring(r and r.why))
	local bm = s5.acct.bm
	expect(bm.mounts.mount_k100_duck and bm.ntags.ntag_k100 and bm.bubbles.bub_k100, "계정에 탈것 · 이름표 · 말풍선")
	expect(bm.ntag == "ntag_k100" and bm.bubble == "bub_k100", "낀 것이 없었으면 바로 낀다")
	expect(Titles.has(s5.hero, "k100") and s5.hero.title == "k100", "칭호가 이 캐릭터에 · 단 것이 없었으면 바로 단다")
	local titleGot = false
	for i = n0 + 1, #fired do
		titleGot = titleGot or (fired[i].name == "TitleGot" and fired[i].player == p5)
	end
	expect(titleGot, "「칭호 획득」 알림")
	expect(disk[p5.UserId] ~= nil, "바로 저장한다")
	local again = handlers.Coupon(p5, "LUNE100K")
	expect(again and not again.ok and again.why == "이미 쓴 쿠폰이다", "두 번째는 안 된다")
	local W = req("ReplicatedStorage/shared/lune/data/ui.generated").layout.coupon.words
	local Format = req("ReplicatedStorage/shared/lune/ui/format")
	expect(W.gotMany ~= nil and Format.fill(W.gotMany, { name = "보라 오리", n = 3 }) == "「보라 오리」 외 3개를 받았습니다 — 가방의 「캐시」 · 「칭호」 탭", "쿠폰 창 글: 「보라 오리」 외 3개")
	World.removePlayer(p5)
	-- 쓴 쿠폰을 지금의 목록에 맞춘다: 이름표 · 말풍선이 없는 계정이면 넣어 준다(칭호는 캐릭터의 것이라 다시 주지 않는다)
	local old = Account.new()
	old.bm.coupons.LUNE100K = 1000
	disk[7502] = json(Account.pack(old))
	local q = { UserId = 7502, Name = "u7502", DisplayName = "u7502", attrs = {} }
	q.SetAttribute = function(self, k, v) self.attrs[k] = v end
	q.Kick = function() end
	handlers.Ready(q)
	local sq = World.session(q)
	expect(sq.acct.bm.mounts.mount_k100_duck and sq.acct.bm.ntags.ntag_k100 and sq.acct.bm.bubbles.bub_k100, "쓴 쿠폰의 탈것 · 이름표 · 말풍선이 없으면 넣어 준다")
	World.removePlayer(q)
end

-- 모든 펫 · 탈것에 아이콘이 있다: 가방 「캐시」 탭 · 상세 판의 18점(세계 아이콘 — parts.icons)과 상점의 24점(parts.pics)
--  (2026-10-26 사용자: 동색 사슴의 칸이 비어 "이거 아이콘 원래 없는거야?" — 24점 묶음만 다시 지어 18점 묶음에 백금 · 실버 · 동색 사슴이 없었다)
do
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	for _, list in { RIDE.pets, RIDE.mounts } do
		for _, q in list do
			expect(KIT.parts.icons.icons["ride_" .. q.id] ~= nil, "18점 아이콘(가방 「캐시」 칸)이 있다 " .. q.id)
			expect(KIT.parts.pics.icons["ride_" .. q.id] ~= nil, "24점 아이콘(상점)이 있다 " .. q.id)
		end
	end
end
