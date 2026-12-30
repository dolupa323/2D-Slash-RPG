-- 「달빛 동행」 — 친구 초대 이벤트(2026-12-18 S800 · 공방 js/lune/design/invite.js · sim/invite.luau · server modules/inviteOps.luau · client ui/inviteWindow.luau).
--  사용자 2026-12-18: "그리고 이 작업들 다 진행하고나서 친구초대이벤트 공부하고 기획한뒤에 만들어봐"
--  ① 자료 ② 초대 코드(왕복 · 오타 · 헷갈리는 글자) ③ 잇기 규칙(셈) ④ 서버의 잇기(코드 · 로블록스 초대 · 서로 잇기 · 창을 연 적 없는 코드)
--  ⑤ 이정표 보고 · 알림 ⑥ 받기(새 친구 · 친구 · 다섯 명 잠금 · 모은 칭호) ⑦ 함께 사냥 ⑧ 저장 ⑨ 창(다섯 언어) ⑩ 이벤트 창의 배너
local IV = req("ReplicatedStorage/shared/lune/data/invite.generated")
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local Invite = req("ReplicatedStorage/shared/lune/sim/invite")
local Winter = req("ReplicatedStorage/shared/lune/sim/winter")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Titles = req("ReplicatedStorage/shared/lune/sim/titles")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local EventTab = req("ReplicatedStorage/shared/lune/sim/eventTab")
local Lang = req("ReplicatedStorage/shared/lune/lang")
local Format = req("ReplicatedStorage/shared/lune/ui/format")
local pixelText = req("Client/ui/pixelText")
local DAY = 86400
local FROM = Invite.FROM
-- 이벤트는 2026-12-20 S807에 닫았다(IV.off — 사용자 「그냥 친구 이벤트 닫자」). 코드는 다시 열 때를 위해 남겼으니 ① ~ ⑨는 꺼짐을 잠시 풀고 셈을 그대로 시험하고, ⑩에서 닫힘을 본다.
local CLOSED = IV.off
IV.off = nil
local W = Invite.WORDS

-- 계정 하나(made = 처음 캐릭터를 만든 때 · level = 그 캐릭터의 레벨) → 계정 · 영웅
local function account(made: number, level: number?, name: string?)
	local acct = Account.new()
	local h = Hero.new(1, "riven")
	h.level = level or 1
	Account.add(acct, name or "Newbie", "riven", Hero.pack(h), made)
	return acct, h
end

-- ---- ① 자료 ----
do
	eq(#IV.steps, 4, "이정표 넷(Lv.10 · 30 · 60 · 100)")
	eq(#IV.fresh, #IV.steps + 1, "새 친구 칸 = 환영 + 이정표")
	eq(IV.fresh[1].lv, 0, "새 친구 첫 칸 = 환영(Lv.0 — 잇자마자)")
	eq(#IV.friend, #IV.steps, "친구 칸 = 이정표마다")
	for i, lv in IV.steps do
		eq(IV.fresh[i + 1].lv, lv, "새 친구 칸의 레벨 = 이정표 " .. lv)
		eq(IV.friend[i].lv, lv, "친구 칸의 레벨 = 이정표 " .. lv)
	end
	expect(IV.cap >= 1 and IV.keep >= IV.cap, "보상 받는 친구 수 ≤ 기록에 적는 친구 수")
	expect(FROM < Invite.TO and Invite.TO < Invite.CLAIM_END, "잇기가 열리고 → 닫히고 → 받기가 닫힌다")
	for _, g in Invite.allGoods() do
		expect(g.k ~= "item" or (g.id ~= "bm_exp" and g.id ~= "bm_drop" and g.id ~= "yunseul"), "경매장에 오르는 쿠폰 · 윤슬은 넣지 않는다(공짜 보상 — 부계정으로 캐지 않게 · 사용자 11-25)")
		expect(g.k ~= "coin" and g.k ~= "box" and g.k ~= "gear", "달돈 · 상자 · 장비는 넣지 않는다(초대한 사람이 다섯 명까지 받는 것 — 부계정의 보상이 쌓여도 적게)")
		local icon = Winter.partIcon(g)
		expect(g.k == "title" or (icon ~= nil and KIT.parts.pics.icons[icon] ~= nil), "보상의 그림이 UI 키트에 " .. tostring(icon))
		if g.k == "item" then
			expect(Items.goods(g.id) ~= nil, "보상 물건이 있다 " .. g.id)
		end
	end
	for _, t in IV.titles do
		local def = Titles.def(t.id)
		expect(def ~= nil and def.rule == "event", "칭호가 칭호 목록에(이벤트 칭호) " .. t.id)
	end
	local e = EventTab.find("invite")
	if not CLOSED then -- (닫혀 있으면 배너를 내보내지 않는다 — ⑩)
		expect(e ~= nil and e.win == "invite", "이벤트 창의 배너 → 달빛 동행 창")
	end
	-- 창 아래 글이 거짓이 아니게: 귀환 주문서 · 물약은 경매장에 오른다 → 「모두 교환 불가」라고 적지 않는다
	expect(not string.find(W.foot, "교환 불가"), "창 아래 글에 「모두 교환 불가」가 없다(귀환 주문서는 경매장에 오른다)")
end

-- ---- ② 초대 코드 ----
do
	local seen = {}
	local uids = { 1, 2, 3, 100, 12345, 99999999, 1234567890, 9876543210, Invite.MAX_UID }
	local r = 7
	for _ = 1, 300 do
		r = (r * 1103515245 + 12345) % 2147483648
		table.insert(uids, 1 + (r * 31) % Invite.MAX_UID)
	end
	local okRound, okForm = true, true
	for _, uid in uids do
		local c = Invite.code(uid)
		if not (c and string.match(c, "^[0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z]%-[0-9A-Z][0-9A-Z][0-9A-Z][0-9A-Z]$")) then
			okForm = false
		end
		if Invite.decode(c) ~= uid or Invite.decode(string.lower(c)) ~= uid or Invite.decode(" " .. string.gsub(c, "%-", " ") .. " ") ~= uid then
			okRound = false
		end
		if c then
			expect(not string.find(c, "[ILOU]"), "코드에 헷갈리는 글자(I · L · O · U)가 없다 " .. c)
			expect(not seen[c], "코드가 겹치지 않는다 " .. c)
			seen[c] = true
		end
	end
	expect(okForm, "코드 = 「XXXX-XXXX」(글자 · 숫자 8자)")
	expect(okRound, "코드 → 계정 번호(작은 글자 · 빈칸 · 줄표 없이도)")
	-- 0 ↔ O · 1 ↔ I · L 을 바꿔 적어도 같은 사람
	for _, uid in { 1, 77, 5000000 } do
		local c = Invite.code(uid) :: string
		local alt = string.gsub(string.gsub(c, "0", "O"), "1", "I")
		eq(Invite.decode(alt), uid, "0 → O · 1 → I로 적어도 같은 사람 " .. c)
	end
	-- 이웃한 번호의 코드는 닮지 않는다(번호를 하나씩 바꿔 남의 코드를 맞히지 못하게)
	local same = 0
	local a, b = Invite.code(500000) :: string, Invite.code(500001) :: string
	for i = 1, #a do
		if string.sub(a, i, i) == string.sub(b, i, i) then
			same += 1
		end
	end
	expect(same <= 5, ("이웃한 번호의 코드가 닮지 않는다 %s / %s(같은 자리 %d)"):format(a, b, same))
	-- 한 글자 오타는 거의 모두 「맞지 않는 코드」(확인 4비트 — 16에 15)
	local ABC = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
	local tries, caught = 0, 0
	for _, uid in { 3, 4242, 7777777, 123456789 } do
		local c = string.gsub(Invite.code(uid) :: string, "%-", "")
		for i = 1, 8 do
			for j = 1, #ABC, 3 do
				local ch = string.sub(ABC, j, j)
				if ch ~= string.sub(c, i, i) then
					tries += 1
					local typo = string.sub(c, 1, i - 1) .. ch .. string.sub(c, i + 1)
					if Invite.decode(typo) == nil then
						caught += 1
					end
				end
			end
		end
	end
	expect(caught / tries >= 0.85, ("한 글자 오타를 거른다 %d / %d"):format(caught, tries))
	for _, bad in { 0, -5, 1.5, Invite.MAX_UID + 1, "12", nil } do
		eq(Invite.code(bad), nil, "코드가 없는 번호(Studio의 시험 사람 · 범위 밖) " .. tostring(bad))
	end
	for _, bad in { "", "ABCD-EFG", "ABCD-EFGHJ", "ABCD!EFG", string.rep("A", 80), 12345678, false } do
		eq(Invite.decode(bad), nil, "맞지 않는 글 " .. tostring(bad))
	end
end

-- ---- ③ 잇기 규칙(셈) ----
do
	local INV = 5001
	local fresh = account(FROM + DAY, 1)
	local ok, why = Invite.canLink(fresh, 6001, INV, FROM + 2 * DAY)
	expect(ok and why == nil, "이벤트 첫날 뒤에 시작 · 이틀째 = 이을 수 있다")
	ok, why = Invite.canLink(fresh, 6001, INV, FROM - 1)
	expect(not ok and why == "off", "이벤트 전 = off")
	ok, why = Invite.canLink(fresh, 6001, INV, Invite.TO)
	expect(not ok and why == "off", "잇기가 닫힌 뒤(받기만 하는 기간) = off")
	ok, why = Invite.canLink(fresh, 6001, 6001, FROM + 2 * DAY)
	expect(not ok and why == "self", "내 코드 = self")
	ok, why = Invite.canLink(fresh, 6001, 0, FROM + 2 * DAY)
	expect(not ok and why == "bad", "번호가 아니다 = bad")
	local old = account(FROM - DAY, 80)
	ok, why = Invite.canLink(old, 6002, INV, FROM + 2 * DAY)
	expect(not ok and why == "notNew", "이벤트 전에 시작한 계정 = notNew(옛 계정을 새 친구로 만들지 못한다)")
	-- 옛 캐릭터를 지우고 새로 만들어도 옛 계정(가장 먼저 만든 캐릭터의 때 — 지운 것은 보이지 않는다: 남은 캐릭터 가운데 가장 이른 것)
	local both = account(FROM - 30 * DAY, 50)
	Account.add(both, "Second", "axion", Hero.pack(Hero.new(2, "axion")), FROM + DAY)
	ok, why = Invite.canLink(both, 6003, INV, FROM + 2 * DAY)
	expect(not ok and why == "notNew", "옛 캐릭터가 있는 계정의 새 캐릭터 = notNew")
	local late = account(FROM + DAY, 20)
	ok, why = Invite.canLink(late, 6004, INV, FROM + DAY + IV.linkDays * DAY + 1)
	expect(not ok and why == "late", ("처음 시작한 지 %d일이 지나면 = late"):format(IV.linkDays))
	ok = Invite.canLink(late, 6004, INV, FROM + DAY + IV.linkDays * DAY - 60)
	expect(ok, ("%d일 안이면 된다"):format(IV.linkDays))
	local none = Account.new()
	ok, why = Invite.canLink(none, 6005, INV, FROM + DAY)
	expect(not ok and why == "notNew", "캐릭터가 없는 계정 = notNew(만들고 나서)")
	Invite.link(fresh, INV, "code", FROM + 2 * DAY)
	ok, why = Invite.canLink(fresh, 6001, 5002, FROM + 2 * DAY)
	expect(not ok and why == "had", "한 번 이으면 바꿀 수 없다 = had")
	-- 판의 canLink · why
	local v = Invite.view(account(FROM - DAY, 3), 3, { uid = 1 }, FROM + DAY)
	expect(v.canLink == false and v.why == "notNew", "판: 옛 계정 = 이을 수 없다(notNew)")
	v = Invite.view(account(FROM + DAY, 3), 3, { uid = 1 }, FROM + DAY * 2)
	expect(v.canLink == true and v.why == nil and v.linked == false, "판: 새 계정 = 이을 수 있다")
	v = Invite.view(fresh, 1, { uid = 6001 }, FROM + DAY * 2)
	expect(v.canLink == false and v.why == "had" and v.linked == true, "판: 이어진 계정")
end

-- ---- ④ 서버의 잇기 · ⑤ 이정표 ----
local world, down = {}, false
MOCK("ServerScriptService/server/lune/modules/store", {
	inviteUpdate = function(uid, fn, clean)
		if down then
			return nil, nil
		end
		local rec = clean(world[uid])
		local write, out = fn(rec)
		if write then
			world[uid] = rec
		end
		return true, out
	end,
})
local published = {}
SERVICE("MessagingService", { PublishAsync = function(_, topic, data) table.insert(published, { topic = topic, data = data }) end, SubscribeAsync = function() end })
SERVICE("HttpService", { JSONDecode = function(_, s)
	local n = string.match(s, '"iv"%s*:%s*(%d+)')
	if not n then
		error("json")
	end
	return { iv = tonumber(n) }
end })
local Ops = req("ServerScriptService/server/lune/modules/inviteOps")
local NOW = FROM + 3 * DAY
Invite.clock = function() return NOW end
local function session(uid: number, name: string, made: number, level: number, join: any?)
	local acct, h = account(made, level, name)
	return { acct = acct, hero = h, name = name, player = { UserId = uid, GetJoinData = function() return join or {} end } }
end
local fired, selfSent, saved = {}, 0, 0
local deps = {
	fire = function(kind, _p, a) table.insert(fired, { kind, a }) end,
	saveSoon = function() saved += 1 end,
	sendSelf = function() selfSent += 1 end,
	sendBag = function() end,
	markName = function() end,
	sendWho = function() end,
	band = 1,
}
do
	-- 초대한 사람 A(옛 계정) · 창을 열면 기록에 이름이 적힌다(코드를 쓸 수 있게)
	local A = session(1001, "Alpha", FROM - 60 * DAY, 120)
	local res = Ops.request(A, "view", false, deps)
	expect(res.ok and world[1001] and world[1001].me == "Alpha", "창을 열면 내 이름이 기록에(코드를 쓸 수 있게)")
	expect(res.view.code == Invite.code(1001), "판: 내 초대 코드")
	-- 새 친구 B가 A의 코드를 적는다
	local B = session(2002, "Bravo", FROM + 2 * DAY, 1)
	res = Ops.request(B, "link", string.lower(Invite.code(1001) :: string), deps)
	expect(res.ok and res.msg == Format.fill(W.linked, { name = "Alpha" }), "코드로 잇기 = 「이어졌다! 「Alpha」의 초대」")
	eq(B.acct.iv.by, 1001, "B의 기록: 나를 초대한 사람 = A")
	expect(world[1001].f[1] and world[1001].f[1].u == 2002 and world[1001].f[1].n == "Bravo", "A의 세계 기록에 B가 적힌다")
	eq(world[2002] and world[2002].by, 1001, "B의 세계 기록에도 by(서로 잇기를 막는다)")
	-- 같은 코드를 또 = 이미 이어진 계정
	res = Ops.request(B, "link", Invite.code(1001), deps)
	expect(not res.ok and res.msg == W.codeHad, "또 적으면 「이미 이어진 계정이다」")
	-- 서로 잇기: A가 B의 코드를 적는다(A가 새 계정이라 해도) → loop
	local A2 = session(1001, "Alpha", FROM + DAY, 1) -- (시험: A가 새 계정이라 셈이 막지 않는 경우)
	Ops.request(B, "view", false, deps) -- (B도 창을 열어 기록에 이름)
	res = Ops.request(A2, "link", Invite.code(2002), deps)
	expect(not res.ok and res.msg == W.codeLoop, "나를 초대한 사람에게 이을 수 없다(loop)")
	-- 창을 연 적 없는 사람의 코드 = noOne(아무 번호나 적어 남을 잇지 못하게)
	local C = session(3003, "Charlie", FROM + 2 * DAY, 1)
	res = Ops.request(C, "link", Invite.code(987654), deps)
	expect(not res.ok and res.msg == W.codeNoOne, "창을 연 적 없는 사람의 코드 = 「아직 창을 열지 않았다」")
	expect(C.acct.iv.by == false, "이어지지 않았다")
	res = Ops.request(C, "link", "ZZZZ-ZZZZ", deps)
	expect(not res.ok and res.msg == W.codeBad, "맞지 않는 코드")
	res = Ops.request(C, "link", Invite.code(3003), deps)
	expect(not res.ok and res.msg == W.codeSelf, "내 코드")
	local Old = session(4004, "Oldie", FROM - DAY, 90)
	res = Ops.request(Old, "link", Invite.code(1001), deps)
	expect(not res.ok and res.msg == Format.fill(W.notNew, { m = IV.from[2], d = IV.from[3] }), "옛 계정 = 「12월 24일 뒤에 처음 시작한 계정만」")
	-- 저장소에 닿지 못하면 「잠시 뒤에」 · 이어지지 않는다
	down = true
	res = Ops.request(C, "link", Invite.code(1001), deps)
	down = false
	expect(not res.ok and res.msg == W.codeBusy and C.acct.iv.by == false, "저장소에 닿지 못하면 「잠시 뒤에 다시」")
	-- 로블록스 초대 · 추천 링크(ReferredByPlayerId) → 틱에서 저절로(창을 연 적 없어도 — 그 사람이 보낸 초대)
	local D = session(5005, "Delta", FROM + 2 * DAY, 1, { ReferredByPlayerId = 7007 })
	table.clear(fired)
	Ops.tick(D, false, deps)
	eq(D.acct.iv.by, 7007, "추천 링크로 들어오면 저절로 이어진다")
	eq(D.acct.iv.how, "ref", "길 = ref")
	expect(world[7007] and world[7007].f[1] and world[7007].f[1].u == 5005, "초대한 사람의 기록에 적힌다(창을 연 적 없어도)")
	expect(fired[1] and fired[1][1] == "Megaphone" and fired[1][2] == Format.fill(W.autoLinked, { n = IV.together }), "「친구의 초대로 이어졌다!」 알림")
	-- 우리 초대 창의 LaunchData {"iv":번호}
	local E = session(6006, "Echo", FROM + 2 * DAY, 1, { LaunchData = '{"iv":1001}' })
	Ops.tick(E, false, deps)
	eq(E.acct.iv.by, 1001, "초대 창의 LaunchData로 들어와도 이어진다")
	-- 옛 계정이 링크로 들어오면 조용히(잇지 않는다 · 한 번만 해 본다)
	local F = session(6007, "Fox", FROM - 10 * DAY, 40, { ReferredByPlayerId = 1001 })
	table.clear(fired)
	Ops.tick(F, false, deps)
	expect(F.acct.iv.by == false and #fired == 0, "옛 계정은 링크로 들어와도 잇지 않는다 · 알림 없음")
	-- 자기 자신의 링크
	local G = session(6008, "Golf", FROM + 2 * DAY, 1, { ReferredByPlayerId = 6008 })
	Ops.tick(G, false, deps)
	eq(G.acct.iv.by, false, "내 링크로 들어오면 잇지 않는다")

	-- ⑤ 이정표: B가 Lv.12가 되면 A의 기록에 10 · 모든 서버에 한 번 알린다
	table.clear(published)
	B.hero.level = 12
	Ops.tick(B, false, deps)
	eq(world[1001].f[1].lv, 10, "B가 Lv.12 → A의 기록에 이정표 10")
	eq(B.acct.iv.sent, 10, "B: 보낸 이정표 10")
	expect(#published == 1 and published[1].data.uid == 1001 and published[1].data.lv == 10 and published[1].data.n == "Bravo", "모든 서버에 알림 하나(A의 번호 · Bravo · 10)")
	Ops.tick(B, false, deps)
	eq(#published, 1, "같은 이정표는 다시 보내지 않는다")
	-- 저장 실패로 sent를 잃어도(기록엔 이미 10) — 다시 적되 알리지 않는다
	B.acct.iv.sent = 0
	Ops.tick(B, false, deps)
	expect(B.acct.iv.sent == 10 and #published == 1, "이미 적힌 이정표는 다시 알리지 않는다(헛알림 없음)")
	-- 저장소에 닿지 못하면 1분 뒤에 다시
	B.hero.level = 31
	down = true
	Ops.tick(B, false, deps)
	down = false
	eq(B.acct.iv.sent, 10, "닿지 못하면 sent는 그대로")
	Ops.tick(B, false, deps)
	eq(B.acct.iv.sent, 10, "1분 안에는 다시 해 보지 않는다")
	NOW += 61
	Ops.tick(B, false, deps)
	expect(B.acct.iv.sent == 30 and world[1001].f[1].lv == 30, "1분 뒤 다시 → 이정표 30")
	-- 목록이 찬 뒤 이어진 친구: 이어지지만 목록에 없다 → 이정표를 알리지 않는다
	local full = { me = "Hotel", f = {} }
	for i = 1, IV.keep do
		table.insert(full.f, { u = 90000 + i, n = "F" .. i, lv = 0, at = 0 })
	end
	world[8008] = full
	local K = session(8100, "Kilo", NOW - DAY, 1)
	local okL = Ops.link(K, 8008, "code", NOW)
	expect(okL and K.acct.iv.by == 8008 and #world[8008].f == IV.keep, ("기록이 %d명이면 이어지되 목록에는 오르지 않는다"):format(IV.keep))
	table.clear(published)
	K.hero.level = 15
	Ops.tick(K, false, deps)
	expect(K.acct.iv.sent == 10 and #published == 0, "목록에 없는 친구의 이정표는 알리지 않는다(받을 칸이 없는데 「보상을 받으세요」가 가지 않게)")
end

-- ---- ⑥ 받기 ----
do
	local at = FROM + 3 * DAY
	local acct, h = account(FROM + DAY, 1)
	local n, why = Invite.takeFresh(acct, h, 0, 1, 1, at)
	expect(n == 0 and why == "not", "이어지기 전에는 새 친구 칸을 받지 못한다")
	Invite.link(acct, 1001, "code", at)
	eq(Invite.freshReady(acct, 1, at), 1, "이으면 환영 칸 하나를 받을 수 있다")
	n = Invite.takeFresh(acct, h, 0, 1, 1, at)
	eq(n, 1, "환영 칸을 받는다")
	n, why = Invite.takeFresh(acct, h, 0, 1, 1, at)
	expect(n == 0 and why == "had", "두 번 받지 못한다")
	n, why = Invite.takeFresh(acct, h, 10, 9, 1, at)
	expect(n == 0 and why == "low", "Lv.9에는 Lv.10 칸을 받지 못한다")
	n = Invite.takeFresh(acct, h, 10, 10, 1, at)
	eq(n, 1, "Lv.10 칸")
	n, why = Invite.takeFresh(acct, h, 7, 50, 1, at)
	expect(n == 0 and why == "bad", "없는 칸")
	n, why = Invite.takeFresh(acct, h, 30, 40, 1, Invite.CLAIM_END)
	expect(n == 0 and why == "off", "받기가 닫힌 뒤에는 받지 못한다")
	-- 칭호(Lv.60 — 함께 온 길손)
	local _, _, titles = Invite.takeFresh(acct, h, 60, 60, 1, at)
	expect(#titles == 1 and titles[1] == "ivnew", "Lv.60 칸 = 칭호 「함께 온 길손」")
	-- 초대한 사람: 친구 여섯 명 · 다섯 명까지 받는다
	local inv, ih = account(FROM - 90 * DAY, 150)
	local rec = { me = "Alpha", f = {} }
	for i = 1, 6 do
		table.insert(rec.f, { u = 100 + i, n = "P" .. i, lv = 30, at = at })
	end
	eq(Invite.friendReady(inv, rec, at), 6 * 2 + 3, "친구 여섯 × 칸 둘(Lv.10 · 30) + 모은 칭호 셋(Lv.30 친구 1 · 3 · 5명)")
	for i = 1, 5 do
		eq((Invite.takeFriend(inv, ih, rec, 100 + i, 10, 1, at)), 1, "친구 " .. i .. "의 Lv.10 칸")
	end
	local n6, why6 = Invite.takeFriend(inv, ih, rec, 106, 10, 1, at)
	expect(n6 == 0 and why6 == "capped", ("%d명을 받은 뒤 여섯째 친구 = capped(잠김)"):format(IV.cap))
	eq(Invite.friendState(inv, rec.f[6], 10), "lock", "여섯째 친구의 칸 = lock")
	eq((Invite.takeFriend(inv, ih, rec, 101, 30, 1, at)), 1, "이미 받은 친구의 다음 칸은 받는다")
	local _, whyW = Invite.takeFriend(inv, ih, rec, 102, 60, 1, at)
	eq(whyW, "low", "친구가 Lv.60에 닿기 전에는 Lv.60 칸을 받지 못한다")
	local _, whyH = Invite.takeFriend(inv, ih, rec, 101, 10, 1, at)
	eq(whyH, "had", "두 번 받지 못한다")
	local _, whyB = Invite.takeFriend(inv, ih, rec, 999, 10, 1, at)
	eq(whyB, "bad", "목록에 없는 친구")
	local _, whyN = Invite.takeFriend(inv, ih, rec, 101, nil, 1, at)
	eq(whyN, "bad", "레벨이 없는 요청")
	-- 모은 칭호: Lv.30 친구 여섯 → 셋 모두
	for _, r in IV.cum do
		local nC, _, t = Invite.takeCum(inv, ih, rec, r.n, 1, at)
		expect(nC == 1 and #t == 1 and t[1] == r.give[1].id, ("모은 칭호 %d명 = %s"):format(r.n, r.give[1].id))
	end
	local rec2 = { f = { { u = 1, n = "a", lv = 10, at = 0 }, { u = 2, n = "b", lv = 30, at = 0 } } }
	eq(Invite.cumCount(rec2), 1, ("Lv.%d에 닿은 친구만 센다"):format(IV.cumLv))
	local acct3, h3 = account(FROM - DAY, 10)
	local _, whyC = Invite.takeCum(acct3, h3, rec2, 3, 1, at)
	eq(whyC, "low", "세 명이 안 되면 받지 못한다")
	-- 서버의 받기(창의 단추 — 친구 칸은 그때 기록을 다시 읽는다)
	world[1201] = { me = "Mike", f = { { u = 1301, n = "Nov", lv = 10, at = 0 } } }
	local S = session(1201, "Mike", FROM - 30 * DAY, 70)
	local res = Ops.request(S, "friend", { u = 1301, lv = 10 }, deps)
	expect(res.ok and string.find(res.msg, Winter.giftText(Invite.FRIEND[10].give), 1, true) ~= nil, "서버: 친구 칸을 받으면 「받았다 — …」")
	res = Ops.request(S, "friend", { u = 1301, lv = 10 }, deps)
	expect(not res.ok and res.msg == W.had, "서버: 두 번 = 「이미 받았다」")
	res = Ops.request(S, "friend", "nonsense", deps)
	expect(not res.ok, "서버: 꼴이 틀린 요청은 받지 않는다")
	res = Ops.request(S, "cum", 1, deps)
	expect(not res.ok and res.msg == W.low, "서버: 모은 칭호 — 아직")
end

-- ---- ⑦ 함께 사냥 ----
do
	local a = account(FROM + DAY, 5)
	local b = account(FROM - DAY, 80)
	Invite.link(a, 22, "code", FROM + DAY)
	expect(Invite.paired(a, 11, b, 22) and Invite.paired(b, 22, a, 11), "이어진 두 계정(어느 쪽에서 보아도)")
	expect(not Invite.paired(a, 11, b, 33), "다른 사람과는 아니다")
	expect(not Invite.paired(b, 22, account(0, 1), 44), "이어지지 않은 계정")
	eq(Invite.togetherOf(true, FROM + DAY), IV.together / 100, "함께 사냥 = +" .. IV.together .. "%")
	eq(Invite.togetherOf(true, Invite.TO), nil, "잇기 기간이 끝나면 덤도 끝")
	eq(Invite.togetherOf(false, FROM + DAY), nil, "함께가 아니면 없다")
	local h = Hero.new(1, "riven")
	local base = Cash.expMul(h)
	h.ivXp = Invite.togetherOf(true, FROM + DAY)
	expect(math.abs(Cash.expMul(h) - base - IV.together / 100) < 1e-9, "경험치 배수에 더해진다(Cash.expMul)")
	-- 서버 틱: with가 바뀌면 판을 보낸다
	local s = session(7001, "Tango", FROM + DAY, 5)
	NOW = FROM + 2 * DAY
	selfSent = 0
	Ops.tick(s, true, deps)
	expect(s.hero.ivXp == IV.together / 100 and selfSent >= 1, "틱: 함께 사냥이면 h.ivXp · 판을 보낸다")
	Ops.tick(s, false, deps)
	eq(s.hero.ivXp, nil, "틱: 떨어지면 덤이 꺼진다")
end

-- ---- ⑧ 저장 ----
do
	local acct = account(FROM + DAY, 30)
	Invite.link(acct, 4242, "ref", FROM + DAY)
	acct.iv.got[0], acct.iv.got[10] = true, true
	acct.iv.sent = 30
	acct.iv.mine["17:10"] = true
	acct.iv.cum[1] = true
	acct.iv.told = true
	local back = Account.unpack(Account.pack(acct))
	expect(back ~= nil, "저장한 것을 다시 읽는다")
	local iv = back.iv
	expect(iv.by == 4242 and iv.how == "ref" and iv.at == FROM + DAY and iv.sent == 30 and iv.told == true, "by · how · at · sent · told")
	expect(iv.got[0] and iv.got[10] and not iv.got[30] and iv.mine["17:10"] and iv.cum[1], "받은 칸 · 친구 칸 · 모은 칭호")
	local blank = Account.unpack(Account.pack(Account.new()))
	expect(blank.iv.by == false and next(blank.iv.got) == nil, "이어지지 않은 계정은 그대로 새것")
	local junk = Invite.unpack({ by = -3, got = { 0, 999, "x" }, mine = { "a:b", "1:10", string.rep("9", 40) .. ":1" }, cum = { 1, 9 }, sent = 1e9, how = "hack" })
	expect(junk.by == false and next(junk.got) == nil and junk.sent == 0 and junk.how == "", "꼴이 틀린 저장 = 버린다(이어지지 않은 기록에는 칸이 없다)")
	expect(junk.mine["1:10"] and not junk.mine["a:b"] and junk.cum[1] and not junk.cum[9], "맞는 칸만 남는다")
	local cl = Invite.clean({ me = string.rep("a", 99), by = 0, f = { { u = 1, n = "x", lv = 10 }, { u = 1, n = "dup" }, { u = -1 }, "bad" } })
	expect(cl.me == nil and cl.by == nil and #cl.f == 1 and cl.f[1].lv == 10, "세계 기록의 꼴을 맞춘다(겹친 친구 · 틀린 칸을 버린다)")
end

-- ---- ⑨ 창 ----
pixelText.Register("small", KIT.font.small, {})
pixelText.Register("body", KIT.font.body, {})
pixelText.Register("title", KIT.font.title or KIT.font.body, {})
for key, meta in KIT.font.more or {} do
	pixelText.RegisterMore(key, meta, "")
end
local texts, buttons, boxes, groups, pics, tabs, fields = {}, {}, {}, {}, {}, {}, {}
local function frame(name)
	local f = { Name = name, Visible = true, ZIndex = 1 }
	function f:Destroy()
		f.gone = true
	end
	return f
end
local function alive(f)
	while f do
		if f.gone then
			return false
		end
		f = f.parent
	end
	return true
end
local COLOR = setmetatable({}, { __index = function(_, k) return k end })
MOCK("Client/lune/ui/ui", {
	COLOR = COLOR,
	M = { small = 10, smallLine = 14, body = 12, button = 26 },
	measure = function(text, font) return (pixelText.Measure(text, font or "small")) end,
	text = function(parent, value, x, y, width, opts)
		local it = { parent = parent, value = value, x = x, y = y, width = width, opts = opts or {} }
		function it.set(_, v) it.value = v end
		function it.color(_, c) it.tint = c end
		table.insert(texts, it)
		return it
	end,
	group = function(parent, x, y, w, h, name)
		local f = frame(name or "Group")
		f.parent, f.x, f.y, f.w, f.h = parent, x, y, w, h
		table.insert(groups, f)
		return f
	end,
	box = function(parent, x, y, w, h, color)
		local f = frame("Box")
		f.parent, f.x, f.y, f.w, f.h, f.color = parent, x, y, w, h, color
		table.insert(boxes, f)
		return f
	end,
	hasPic = function(name) return KIT.parts.pics.icons[name] ~= nil end,
	pic = function(parent, name, x, y)
		local p = { parent = parent, name = name, x = x, y = y }
		table.insert(pics, p)
		return p
	end,
	hit = function(parent)
		local hh = { parent = parent }
		hh.Activated = { Connect = function(_, fn) parent.press = fn end }
		return hh
	end,
	field = function(parent, x, y, w, h, placeholder)
		local f = frame("Input")
		f.parent, f.x, f.y, f.w, f.h, f.placeholder, f.Text = parent, x, y, w, h, placeholder, ""
		local changed = {}
		function f:GetPropertyChangedSignal() return { Connect = function(_, fn) table.insert(changed, fn) end } end
		function f.type(text)
			f.Text = text
			for _, fn in changed do
				fn()
			end
		end
		table.insert(fields, f)
		return f
	end,
	button = function(parent, text, x, y, w, onClick, opts)
		local b = { frame = frame("Button"), parent = parent, text = text, x = x, y = y, w = w, enabled = true, click = onClick, opts = opts or {} }
		b.frame.parent = parent
		function b.setEnabled(_, on) b.enabled = on end
		table.insert(buttons, b)
		return b
	end,
	tab = function(parent, text, x, y, onClick)
		local w = pixelText.Measure(text, "small")
		local t = { frame = frame("Tab"), parent = parent, text = text, x = x, y = y, width = w, click = onClick, on = false }
		t.frame.parent = parent
		function t.setOn(_, on) t.on = on end
		table.insert(tabs, t)
		table.insert(texts, { parent = t.frame, value = text, x = x, y = y, width = w, opts = {} })
		return t
	end,
})
local parade = nil
MOCK("Client/lune/ui/winterScene", {
	new = function(_parent, _x, _y, _w, _h, opt)
		local sc = { opt = opt }
		function sc.rowWidth(ids) parade = ids return 40 * #ids end
		function sc.row() return 0 end
		function sc.step() end
		return sc
	end,
})
local bound = {}
SERVICE("RunService", { Heartbeat = { Connect = function() return { Disconnect = function() end } end }, BindToRenderStep = function(_, name, _p, fn) bound[name] = fn end, UnbindFromRenderStep = function(_, name) bound[name] = nil end })
local function shown(t: string): string
	return if Lang.code == "ko" then t else Lang.t(t)
end
local function fits(tag)
	for _, it in texts do
		if type(it.value) == "string" and it.value ~= "" and alive(it.parent) then
			local font = if it.opts.font == "body" or it.opts.font == "title" then it.opts.font else "small"
			local lines = it.opts.lines or 1
			local t = shown(it.value)
			if lines == 1 then
				local wd = pixelText.Measure(t, font)
				if wd > it.width and font == "body" and Lang.code ~= "ko" then
					wd = pixelText.Measure(t, "small")
				end
				expect(wd <= it.width, ("%s: 글이 칸에 든다 「%s」(%d / %d)"):format(tag, t, wd, it.width))
			else
				local wrapped = pixelText.Wrap(t, it.width, font)
				local n = select(2, string.gsub(wrapped, "\n", "")) + 1
				expect(n <= lines, ("%s: 글이 %d줄 안에 든다 「%s」(%d줄)"):format(tag, lines, t, n))
			end
			expect(Lang.code == "ko" or not Lang.hasHangul(t), ("%s: 한국어가 아닌 화면에 한글이 남지 않는다 「%s」"):format(tag, t))
		end
	end
end
local function named(prefix)
	local out = {}
	for _, b in boxes do
		if type(b.Name) == "string" and string.sub(b.Name, 1, #prefix) == prefix and alive(b) then
			out[b.Name] = b
		end
	end
	return out
end
local function btn(nm)
	local found = nil
	for _, b in buttons do
		if b.frame.Name == nm and alive(b.parent) then
			found = b
		end
	end
	return found
end
local function tabOf(id)
	for _, t in tabs do
		if t.frame.Name == "Tab_" .. id and alive(t.parent) then
			return t
		end
	end
	return nil
end
local function sawText(value)
	for _, it in texts do
		if it.value == value and alive(it.parent) then
			return true
		end
	end
	return false
end
do
	local IW = req("Client/lune/ui/inviteWindow")
	local w, hh = IW.size()
	expect(w + 36 <= 768 and hh + 44 + 20 <= 432, ("스마트폰의 화면 틀에 들어간다(%d x %d)"):format(w, hh))
	local at = FROM + 3 * DAY
	-- 판: 초대한 사람(친구 여섯 — 다섯 받음 · 여섯째 잠김) · 새 친구(이어짐 · Lv.12)
	local inv = account(FROM - 90 * DAY, 150)
	local rec = { me = "Alpha", f = {} }
	for i = 1, 7 do
		table.insert(rec.f, { u = 100 + i, n = "Player_" .. i, lv = if i <= 6 then 30 else 0, at = at })
	end
	for i = 1, 5 do
		inv.iv.mine[("%d:10"):format(100 + i)] = true
	end
	local invView = Invite.view(inv, 150, { rec = rec, uid = 1001 }, at)
	local nb = account(FROM + DAY, 12)
	Invite.link(nb, 1001, "code", at)
	local nbView = Invite.view(nb, 12, { uid = 2002, byName = "Alpha", together = true }, at)
	local newView = Invite.view(account(FROM + DAY, 3), 3, { uid = 3003 }, at)
	local oldView = Invite.view(account(FROM - DAY, 3), 3, { uid = 4004 }, at)
	expect(IW.pickTab(invView) == "friends" and IW.pickTab(nbView) == "fresh" and IW.pickTab(newView) == "fresh" and IW.pickTab(oldView) == "invite", "처음 탭: 친구가 있으면 「초대한 친구」 · 받을 새 친구 칸 · 이을 수 있으면 「새 친구」 · 아니면 「초대하기」")
	for _, code in { "ko", "en", "es", "th", "ja", "zh" } do
		Lang.set(code)
		pixelText.SetTranslator(Lang.t)
		local function open(v, tab)
			table.clear(texts)
			table.clear(boxes)
			table.clear(groups)
			table.clear(buttons)
			table.clear(tabs)
			table.clear(fields)
			IW.tab, IW.sel, IW.page = tab, nil, 1
			local sent, prompts, fetched = {}, {}, 0
			local cur = v
			local ctx = {
				invite = function() return cur end,
				inviteFetch = function() fetched += 1 end,
				inviteDo = function(action, a)
					table.insert(sent, { action, a })
					return { ok = true, msg = "ok", view = cur }
				end,
				invitePrompt = function(m)
					table.insert(prompts, m)
					return false
				end,
			}
			local view = IW.build(frame("Body"), ctx, w, hh)
			return view, sent, prompts, function() return fetched end, function(nv) cur = nv end
		end
		-- 「초대하기」
		local view, sent, prompts = open(oldView, "invite")
		fits(code .. " 초대하기")
		expect(sawText(Invite.code(4004)), code .. ": 내 코드가 보인다")
		expect(tabOf("invite") and tabOf("invite").on, code .. ": 「초대하기」 탭이 켜졌다")
		local last = 0
		for _, t in tabs do
			expect(t.x >= last and t.x + t.width <= w - 90, ("%s: 탭이 겹치지 않고 「받기 n」 앞에 든다 %s(%d)"):format(code, t.frame.Name, t.x + t.width))
			last = t.x + t.width
		end
		expect(parade and parade[1] == "me@run" and parade[2] == "pal@run", code .. ": 그림 띠에 나와 친구가 달린다")
		btn("InviteBtn").click()
		expect(#prompts == 1 and prompts[1] == W.prompt, code .. ": 「친구 초대하기」 = 로블록스 초대 창(글 = 「함께 달빛 길을 걸어요!」)")
		expect(sawText(W.inviteOff), code .. ": 초대 창을 열 수 없으면 「코드를 알려 주세요」")
		view.destroy()
		expect(bound.LuneInviteWindow == nil, code .. ": 창을 닫으면 장마다의 일이 멈춘다")
		-- 「초대한 친구」
		view, sent = open(invView, "friends")
		fits(code .. " 초대한 친구")
		local fr = named("Friend_")
		local nf = 0
		for _, b in fr do
			nf += 1
			expect(b.x >= 0 and b.x + b.w <= w, code .. ": 친구 칸이 창 안에 " .. b.Name)
		end
		eq(nf, IV.cap * 4, code .. ": 한 장에 다섯 명 × 칸 넷")
		expect(btn("PageNext") ~= nil, code .. ": 일곱 명이면 다음 장 단추")
		fr.Friend_1_30.press()
		expect(#sent == 1 and sent[1][1] == "friend" and sent[1][2].u == 101 and sent[1][2].lv == 30, code .. ": 받을 칸을 누르면 friend {u, lv}")
		fr = named("Friend_")
		fr.Friend_1_10.press()
		eq(#sent, 1, code .. ": 받은 칸은 보내지 않는다")
		btn("PageNext").click()
		fits(code .. " 초대한 친구 2장")
		fr = named("Friend_")
		expect(fr.Friend_6_10 and fr.Friend_7_10, code .. ": 둘째 장 = 여섯째 · 일곱째")
		fr.Friend_6_10.press()
		eq(#sent, 1, code .. ": 잠긴 칸(다섯 명을 받은 뒤의 여섯째)은 보내지 않는다")
		expect(sawText(Format.fill(W.detail, { name = "Player_6", lv = 10, what = Winter.giftText(Invite.FRIEND[10].give) })), code .. ": 누른 칸의 보상 글")
		local cumB = named("Cum_")
		expect(cumB.Cum_1 and cumB.Cum_3 and cumB.Cum_5, code .. ": 모은 칭호 셋")
		for _, b in cumB do
			expect(b.x >= 0 and b.x + b.w <= w and b.y + b.h <= IW.Y.endY, code .. ": 모은 칭호 칸이 창 안에 " .. b.Name)
		end
		cumB.Cum_5.press()
		expect(sent[#sent][1] == "cum" and sent[#sent][2] == 5, code .. ": 모은 칭호를 누르면 cum n")
		-- 같은 판이면 다시 짓지 않는다
		local nbx = #boxes
		for _ = 1, 10 do
			view.refresh({ ivReady = 3 })
		end
		eq(#boxes, nbx, code .. ": 바뀐 것이 없으면 다시 짓지 않는다")
		view.destroy()
		-- 「새 친구」(이어짐 · 함께 사냥 중)
		view, sent = open(nbView, "fresh")
		fits(code .. " 새 친구(이어짐)")
		expect(sawText(Format.fill(W.linkedBy, { name = "Alpha" })), code .. ": 「「Alpha」의 초대로 왔다」")
		expect(sawText(Format.fill(W.togetherOn, { n = IV.together })), code .. ": 함께 사냥 중 줄")
		local fc = named("Fresh_")
		local nfc = 0
		for _, b in fc do
			nfc += 1
			expect(b.x >= 0 and b.x + b.w <= w, code .. ": 새 친구 칸이 창 안에 " .. b.Name)
		end
		eq(nfc, #IV.fresh, code .. ": 새 친구 칸 다섯")
		fc.Fresh_10.press()
		expect(#sent == 1 and sent[1][1] == "fresh" and sent[1][2] == 10, code .. ": Lv.10 칸 = fresh 10")
		fc = named("Fresh_")
		fc.Fresh_60.press()
		eq(#sent, 1, code .. ": 아직인 칸은 보내지 않는다")
		expect(btn("LinkBtn") == nil, code .. ": 이어진 뒤에는 코드 칸이 없다")
		view.destroy()
		-- 「새 친구」(아직 — 코드를 적는다)
		view, sent = open(newView, "fresh")
		fits(code .. " 새 친구(코드 적기)")
		expect(#fields == 1 and fields[1].placeholder == W.placeholder, code .. ": 코드 칸")
		btn("LinkBtn").click()
		expect(#sent == 0 and sawText(W.codeBad), code .. ": 빈 코드는 보내지 않는다")
		local f1 = fields[#fields]
		f1.type("abcd-efgh")
		btn("LinkBtn").click()
		expect(#sent == 1 and sent[1][1] == "link" and sent[1][2] == "abcd-efgh", code .. ": 「이어 두기」 = link <적은 글>")
		fits(code .. " 새 친구(보낸 뒤)")
		view.destroy()
		-- 「새 친구」(옛 계정 — 까닭)
		view = open(oldView, "fresh")
		fits(code .. " 새 친구(옛 계정)")
		expect(sawText(Format.fill(W.notNew, { m = IV.from[2], d = IV.from[3] })), code .. ": 옛 계정 = 「12월 24일 뒤에 처음 시작한 계정만」")
		expect(#fields == 0, code .. ": 옛 계정에는 코드 칸이 없다")
		view.destroy()
		-- 받기만 하는 기간 · 닫힌 뒤
		local claimV = Invite.view(inv, 150, { rec = rec, uid = 1001 }, Invite.TO + DAY)
		expect(claimV.claimOnly and not claimV.on and claimV.open, "받기만 하는 기간")
		view = open(claimV, "fresh")
		fits(code .. " 받기만 하는 기간")
		expect(sawText(W.off), code .. ": 받기 기간의 새 계정 = 「열려 있지 않다」")
		view.destroy()
		-- 판이 아직 없을 때
		view = open(nil, nil)
		fits(code .. " 판 없음")
		view.destroy()
	end
	Lang.set("ko")
	pixelText.SetTranslator(Lang.t)
end

-- ---- ⑩ 닫힘(2026-12-20 S807): 자료가 off면 날짜와 상관없이 잇기 · 받기 · 함께 사냥 · 배너가 없다 ----
IV.off = CLOSED
eq(CLOSED, true, "달빛 동행은 닫혀 있다(invite.generated off = true — 2026-12-20)")
if CLOSED then
	eq(EventTab.find("invite"), nil, "닫힘: 이벤트 창에 「달빛 동행」 배너가 없다")
	for _, t in { FROM - 1, FROM, FROM + 10 * DAY, Invite.TO - 1, Invite.TO, Invite.CLAIM_END - 1 } do
		local tag = " " .. (t - FROM) / DAY
		eq(Invite.on(t), false, "닫힘: 잇기 · 함께 사냥 없음" .. tag)
		eq(Invite.open(t), false, "닫힘: 받기 · 이정표 없음" .. tag)
		eq(Invite.togetherOf(true, t), nil, "닫힘: 함께 사냥 경험치 덤 없음" .. tag)
		local fresh = account(t - 60, 1)
		local ok, why = Invite.canLink(fresh, 501, 777, t)
		expect(ok == false and why == "off", "닫힘: 새 계정도 이어지지 않는다" .. tag)
		local a2, h2 = account(t - 60, 100)
		local n, why2 = Invite.takeFresh(a2, h2, 0, 100, nil, t)
		expect(n == 0 and why2 == "off", "닫힘: 새 친구 칸을 받지 못한다" .. tag)
		local v = Invite.view(a2, 100, { uid = 501 }, t)
		expect(v.on == false and v.open == false and v.canLink == false and v.ready == 0, "닫힘: 창의 판도 닫힘 · 받을 것 0" .. tag)
	end
end

-- ---- (다시 열 때) 배너의 글(이벤트 창 — 다섯 언어의 폭은 시험 201) — 닫혀 있으면 배너가 없으니 건너뛴다 ----
if not CLOSED then
	local e = EventTab.find("invite")
	expect(e and #e.spans == 2, "배너의 두 기간(초대 · 보상 받기)")
	eq(EventTab.state(e, FROM - 1), nil, "이벤트 전에는 배너가 없다")
	local s = EventTab.state(e, FROM)
	expect(s ~= nil and s.span == 1, "첫날 = 초대 기간")
	s = EventTab.state(e, Invite.TO)
	expect(s ~= nil and s.span == 2, "잇기가 닫힌 다음 날 = 보상 받기 기간")
	eq(EventTab.state(e, Invite.CLAIM_END), nil, "받기가 닫히면 배너도 없다")
	-- (배너의 기간과 셈의 기간이 같다 — 창은 열리는데 배너는 없거나 그 반대가 없게)
	for _, t in { FROM, FROM + 10 * DAY, Invite.TO - 1, Invite.TO, Invite.CLAIM_END - 1 } do
		expect((EventTab.state(e, t) ~= nil) == Invite.open(t), "배너 = Invite.open " .. (t - FROM) / DAY)
	end
end
Invite.clock = os.time
