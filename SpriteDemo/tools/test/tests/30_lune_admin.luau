-- 「달의 계승자」 — 관리자(어드민)의 시험용 명령: 관리자만 쓸 수 있는가 · 값을 서버가 다시 보는가 · 저장되지 않는가.
--  사용자 2026-10-11: "저만 쓸수있는 어드민용 탭 … 경험치 배율증가, 레벨 조정, 아이템발급 등등 … 누군가 해킹같은거해서 사용도 못해야하고 오직 어드민만 사용할수있어야합니다."
--  지키는 것(server/lune/modules/admin.luau · world.luau의 onAdmin): 관리자인지는 서버가 계정 번호로만 가린다 · 명령이 올 때마다 다시 가린다 · 값의 범위와 꼴을 다시 본다.
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")

local handlers = {}
local sent = {} -- 서버가 보낸 것들 { name, player }
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player)
		table.insert(sent, { name = name, player = player })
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
local disk, book = {}, {}
local rankDisk, rankInfo = {}, {}
local marketBoards = {} -- 경매장의 장부(가짜 저장소)
local bmGifts = {} -- 달빛 상점의 선물 상자(가짜 저장소 — 계정 번호 → 목록)
MOCK("ServerScriptService/server/lune/modules/store", {
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return book[key] end,
	claimName = function(key, id) book[key] = id; return true end,
	freeName = function(key) book[key] = nil end,
	rankSet = function(board, key, score) rankDisk[board] = rankDisk[board] or {}; rankDisk[board][key] = score end,
	rankRaise = function(board, key, score) local d = rankDisk[board]; if d and d[key] and d[key] < score then d[key] = score end end,
	rankRemove = function(board, key) if rankDisk[board] then rankDisk[board][key] = nil end end,
	rankTop = function() return {} end,
	rankWalk = function(board) -- (2026-11-13 「모든 계정」 — 판 전체를 높은 차례로 · 끝까지 읽었다)
		local rows = {}
		for k, v in rankDisk[board] or {} do
			table.insert(rows, { key = k, score = v })
		end
		table.sort(rows, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.key < b.key end)
		return rows, true
	end,
	rankInfoSet = function(key, info) rankInfo[key] = info end,
	rankInfoGet = function(key) return rankInfo[key] end,
	rankInfoRemove = function(key) rankInfo[key] = nil end,
	isOffline = function() return false end,
	-- 달빛 상점의 선물 상자(관리 창 「뽑기 보상」의 겹침 보상이 여기에 들어간다 — 2026-11-10 · 자세한 것은 116_lune_cash_gift.luau)
	bmGiftAdd = function(uid, g) bmGifts[uid] = bmGifts[uid] or {}; table.insert(bmGifts[uid], g); return true end,
	bmGiftList = function(uid) return true, bmGifts[uid] or {} end,
	bmGiftRemove = function(uid, rids) local keep = {}; for _, g in bmGifts[uid] or {} do if not rids[g.rid] then table.insert(keep, g) end end; bmGifts[uid] = keep; return true end,
	-- 경매장의 장부(관리 창의 「경매장 시험」이 쓴다 — 자세한 것은 41_lune_market.luau)
	marketRead = function(key) return true, marketBoards[key] end,
	marketUpdate = function(key, fn)
		local new, x, y = fn(marketBoards[key])
		if new ~= nil then
			marketBoards[key] = new
		end
		return true, x, y, marketBoards[key]
	end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Admin = req("ServerScriptService/server/lune/modules/admin")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
World.start()

local OWNER = 10311679477 -- 게임의 주인(dolupa95)
local function person(t)
	t.attrs = {}
	t.SetAttribute = function(self, key, value) self.attrs[key] = value end
	return t
end
local function enter(userId: number, name: string, class: string)
	local p = person({ UserId = userId, Name = name })
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, class)
	local got = handlers.Chars(p, "enter", made.id)
	return p, World.session(p), got
end

-- ---- 1) 누가 관리자인가 ----
expect(Admin.is({ UserId = OWNER }) == true, "게임의 주인은 관리자다")
for _, who in { { UserId = 3001 }, { UserId = OWNER + 1 }, { UserId = 0 }, { UserId = -OWNER }, { UserId = tostring(OWNER) }, {}, { UserId = OWNER + 0.5 } } do
	expect(Admin.is(who) == false, "다른 계정 번호는 관리자가 아니다 " .. tostring(who.UserId))
end
expect(Admin.is(nil) == false and Admin.is("dolupa95") == false and Admin.is(OWNER) == false, "계정이 아닌 것은 관리자가 아니다")
expect(handlers.Admin ~= nil, "관리자 명령을 듣는 곳이 있다")

-- ---- 2) 관리자가 아닌 사람: 어떤 명령도 듣지 않는다(대답도 없다) — 아무것도 바뀌지 않는다 ----
local pUser, sUser, gotUser = enter(3001, "해본다3001", "axion")
expect(gotUser.self.admin == nil, "관리자가 아닌 사람의 상태에는 admin 칸이 없다(관리 창을 여는 단추가 보이지 않는다)")
local hu = sUser.hero
local function snap(hero, session)
	local bag = 0
	for i = 1, Bag.size(hero) do
		if hero.gear[i] then
			bag += 1
		end
	end
	return table.concat({ hero.level, hero.xp, hero.job, hero.ap, hero.sp, hero.money, hero.dust, hero.hp, hero.maxHp, bag, Hero.potions(hero), tostring(hero.xpBoost), tostring(hero.dmgBoost), tostring(hero.god), session.scene }, "|")
end
local before = snap(hu, sUser)
local tries = {
	{ "xp", 100 }, { "dmg", 100 }, { "god", true }, { "heal" }, { "level", 150 }, { "level", 30 }, { "job", 2 }, { "skills", "max" }, { "skills", "reset" }, { "stats", "reset" },
	{ "money", 100000000 }, { "dust", 1000000 }, { "gear", 30, 5, 5 }, { "goods", "potion1", 999 }, { "quests", "fill" }, { "goto", "r1c3" }, { "awaken" }, { "없는 일" },
	{ "setGear", "leafcoin|all", 5, 22 }, { "setGear", "frostcoin|weapon", 3, 0 }, { "accAll" }, { "accAll", 22 }, { "unique", "claw_medal" }, { "unique", "claw_medal", 22 }, { "gem", "", 5 }, -- (「장비」 탭 — 2026-12-14 S754)
	{ "cos", "mount", "*", "give" }, { "cos", "mount", "mount_rb_dodo", "use" }, { "cos", "box", "bm_box_petbox", 10 }, -- (「캐시」 탭 — 2027-01-01 S934)
}
for _, t in tries do
	table.clear(sent)
	local got = handlers.Admin(pUser, t[1], t[2], t[3], t[4])
	eq(got, nil, "관리자가 아니면 대답이 없다 — " .. t[1])
	eq(snap(hu, sUser), before, "관리자가 아니면 아무것도 바뀌지 않는다 — " .. t[1])
	eq(#sent, 0, "관리자가 아니면 아무것도 보내지 않는다 — " .. t[1])
end

-- ---- 3) 관리자: 내 상태에 admin 칸이 온다 ----
local pAdmin, sAdmin, gotAdmin = enter(OWNER, "해본다9477", "axion")
expect(typeof(gotAdmin.self.admin) == "table" and gotAdmin.self.admin.xp == 1 and gotAdmin.self.admin.dmg == 1 and gotAdmin.self.admin.god == false, "관리자의 상태에는 admin 칸이 있다")
local h = sAdmin.hero
local function ask(what, a, b, c)
	return handlers.Admin(pAdmin, what, a, b, c)
end
local function refused(what, a, b, c, note)
	local was = h.level .. "|" .. h.job .. "|" .. h.money .. "|" .. h.dust .. "|" .. sAdmin.scene
	local got = ask(what, a, b, c)
	expect(typeof(got) == "table" and got.ok == false and typeof(got.msg) == "string" and got.msg ~= "", "거절한다(까닭과 함께) — " .. note)
	eq(h.level .. "|" .. h.job .. "|" .. h.money .. "|" .. h.dust .. "|" .. sAdmin.scene, was, "거절하면 바뀌지 않는다 — " .. note)
end

-- 레벨: 올리고 내린다 — 능력치 · 스킬의 점수가 그 레벨의 것으로 다시 주어진다
local r = ask("level", 30)
expect(r.ok and h.level == 30 and h.xp == 0 and h.job == 1, "Lv.30으로(차수는 그대로 1차)")
eq(h.ap, N.apAt(30), "능력치 점수는 그 레벨까지 받은 만큼(찍지 않은 채로)")
eq(h.hp, h.maxHp, "체력이 다 찬다")
expect(h.quests.job2 == nil and Quests.state(h.quests, h.level, "job2") == "open", "Lv.30의 1차는 전직 퀘스트를 받을 수 있다(저절로 받지는 않는다 — 사제에게 가서 받는다)")
ask("level", 5)
expect(h.level == 5 and h.ap == N.apAt(5), "Lv.5로 내린다")
for _, bad in { 0, N.LEVEL_CAP + 1, 1.5, -3, 0 / 0, math.huge, "30", true } do -- (만렙 200 — 2026-11-05: 관리 창도 200까지)
	refused("level", bad, nil, nil, "레벨 " .. tostring(bad))
end
-- 차수: 그 레벨이 되어야 한다
refused("job", 2, nil, nil, "Lv.5에 2차")
ask("level", 60)
r = ask("job", 3)
expect(r.ok and h.job == 3, "Lv.60에 3차로")
r = ask("job", 1)
expect(r.ok and h.job == 1 and h.level == 60, "차수를 내린다(레벨은 그대로)")
for _, bad in { 0, 5, 2.5, "2" } do
	refused("job", bad, nil, nil, "차수 " .. tostring(bad))
end
-- 스킬 · 능력치
ask("job", 2)
ask("skills", "max")
local maxed = 0
for _, tier in CLASSES.classes.axion.tiers do
	if tier.job <= 2 then
		for _, sk in tier.skills do
			if Hero.ready(sk.id) then
				expect(h.skills[sk.id] == sk.max, "모두 마스터 " .. sk.id)
				maxed += 1
			end
		end
	end
end
expect(maxed >= 6, "1 · 2차의 스킬을 봤다")
ask("skills", "reset")
local spent = 0
for _, lv in h.skills do
	spent += lv
end
expect(spent <= 12, ("스킬을 되돌리면 차수가 주는 레벨 1만 남는다(%d)"):format(spent))
handlers.StatAuto(pAdmin)
expect(h.ap == 0, "능력치를 찍었다")
ask("stats", "reset")
eq(h.ap, N.apAt(60), "능력치를 되돌리면 점수를 모두 돌려받는다")
-- 경험치 배율: 표에 있는 값만 · 받는 경험치에 그대로 곱한다
refused("xp", 3, nil, nil, "표에 없는 배율")
refused("xp", 1000, nil, nil, "큰 배율")
ask("level", 10)
ask("xp", 10)
eq(h.xpBoost, 10, "경험치 x10")
Hero.gainXp(h, 7)
eq(h.xp, 70, "받는 경험치가 열 배")
ask("xp", 1)
eq(h.xpBoost, nil, "x1이면 끈다")
-- 피해 배율: 피해의 셈에만 — 보이는 전투력은 그대로
local shown, raw = Hero.power(h), Hero.powerRaw(h)
ask("dmg", 20)
expect(math.abs(Hero.powerRaw(h) - raw * 20) < 0.001 and Hero.power(h) == shown, "피해 x20 — 보이는 전투력과 순위는 그대로")
refused("dmg", 7, nil, nil, "표에 없는 피해 배율")
ask("dmg", 1)
-- 무적 · 체력
ask("god", true)
eq(Hero.hurt(h, 99999), 0, "무적이면 맞지 않는다")
ask("god", false)
h.invuln = 0 -- 맵에 들어선 뒤의 보호 시간을 지운다
expect(Hero.hurt(h, 10) > 0, "끄면 다시 맞는다")
h.invuln = 0
Hero.hurt(h, 999999)
expect(not h.alive, "쓰러뜨려 본다")
r = ask("heal")
expect(r.ok and h.alive and h.hp == h.maxHp, "체력 채우기는 쓰러진 캐릭터도 일으킨다")
-- 달돈 · 달가루
local m0, d0 = h.money, h.dust
ask("money", 1000000)
ask("dust", 10000)
expect(h.money == m0 + 1000000 and h.dust == d0 + 10000, "달돈과 달가루")
for _, bad in { 0, -5, 100000001, 2.5, "100" } do
	refused("money", bad, nil, nil, "달돈 " .. tostring(bad))
end
refused("dust", 1000001, nil, nil, "달가루가 너무 많다")
-- 장비 한 벌: 단계 · 성능 · 별의 범위
local used = Bag.used(h, "gear")
r = ask("gear", 30, 5, 5)
expect(r.ok and Bag.used(h, "gear") == used + #Items.data.GEAR, "Lv.30 장비 다섯 부위가 가방에 들어온다")
local found = 0
for i = 1, Bag.size(h) do
	local it = h.gear[i]
	if it and it.stage == 30 and it.q == 5 and it.star == 5 then
		found += 1
	end
end
eq(found, #Items.data.GEAR, "그 단계 · 성능 · 별이다")
refused("gear", 31, 3, 0, "없는 단계")
refused("gear", 30, 6, 0, "없는 성능")
refused("gear", 30, 3, Items.starCap(30) + 1, "그 단계의 상한을 넘는 별")
refused("gear", 30, 3, -1, "음수의 별")
-- 「장비」 탭의 보스 장비(2026-12-14 S754 — 사용자 "그리고 관리자탭에 왜 신장비들지급탭없냐"): 보스 세트 한 벌 · 한 부위(내 직업의 것 · 고른 성능 · 별) · 보스 장신구 모두
local SET_GEAR = {} -- 세트 → 부위 → 내 직업의 이름 붙은 장비
for _, u in Items.data.UNIQUES do
	if u.set and table.find(Items.data.GEAR, u.slot) and (u.who == nil or u.who == h.class) then
		SET_GEAR[u.set] = SET_GEAR[u.set] or {}
		SET_GEAR[u.set][u.slot] = u
	end
end
local function bagUniques(): { any }
	local list = {}
	for i = 1, Bag.size(h) do
		if h.gear[i] then
			table.insert(list, h.gear[i])
		end
	end
	return list
end
local nSets = 0
for setId, bySlot in SET_GEAR do
	nSets += 1
	table.clear(h.gear)
	r = ask("setGear", setId .. "|all", 4, 18)
	expect(r.ok, "보스 세트 한 벌 — " .. setId)
	local got = bagUniques()
	eq(#got, #Items.data.GEAR, "한 벌 = 무기 + 방어구 넷 — " .. setId)
	for _, it in got do
		local u = Items.unique(it.u)
		expect(u ~= nil and u.set == setId and bySlot[it.slot] == u and it.stage == u.stage and it.q == 4 and it.star == 18,
			("한 벌의 한 부위 — 그 세트 · 내 직업 · 고른 성능 · 별(%s ★%s)"):format(tostring(it.u), tostring(it.star)))
		expect(Items.classOf(it) == nil or Items.classOf(it) == h.class, "내 직업이 낄 수 있다 — " .. tostring(it.u))
	end
end
expect(nSets >= 4 and SET_GEAR.fireheart and SET_GEAR.frostcoin and SET_GEAR.windcoin and SET_GEAR.leafcoin, ("보스 세트를 모두 봤다(화심 · 흑빙 · 흑풍 · 홍엽 — %d)"):format(nSets))
table.clear(h.gear)
r = ask("setGear", "leafcoin|weapon", 5, 22)
local one = bagUniques()
expect(r.ok and #one == 1 and one[1].u == SET_GEAR.leafcoin.weapon.id and one[1].q == 5 and one[1].star == 22, "한 부위만 — 홍엽 무기(내 직업 · 빼어난 · 22성)")
for _, bad in {
	{ "nosuch|all", 3, 0, "없는 세트" }, { "leafcoin|neck", 3, 0, "세트에 없는 부위" }, { "bossacc|all", 3, 0, "장신구 세트는 무기 · 방어구가 아니다" },
	{ "leafcoin", 3, 0, "부위가 없다" }, { "leafcoin|all|x", 3, 0, "칸이 셋" }, { 123, 3, 0, "글이 아니다" }, { "leafcoin|all", 6, 0, "없는 성능" }, { "leafcoin|all", 0, 0, "성능 0" },
	{ "leafcoin|all", 3, Items.starCap(190) + 1, "상한을 넘는 별" }, { "leafcoin|all", 3, -1, "음수의 별" }, { "leafcoin|all", 3, 1.5, "별이 정수가 아니다" }, { "leafcoin|all", "3", 0, "성능이 글" },
} do
	refused("setGear", bad[1], bad[2], bad[3], bad[4])
	eq(#bagUniques(), 1, "거절하면 가방은 그대로 — " .. bad[4])
end
table.clear(h.gear)
local ACCS = {}
for _, u in Items.data.UNIQUES do
	if not table.find(Items.data.GEAR, u.slot) then
		ACCS[u.id] = true
	end
end
r = ask("accAll")
local accGot, accSeen = bagUniques(), {}
for _, it in accGot do
	expect(ACCS[it.u] == true and accSeen[it.u] == nil and it.q == Items.unique(it.u).q and (it.star or 0) == 0, "보스 장신구 하나씩 — " .. tostring(it.u))
	accSeen[it.u] = true
end
local accN = 0
for _ in ACCS do
	accN += 1
end
expect(r.ok and #accGot == accN and accN >= 16, ("보스 장신구를 모두 하나씩(%d / %d)"):format(#accGot, accN))
-- 장신구도 고른 별로(2026-12-14 사용자 "장신구들은 22성으로 못받네?" — 모든 장비가 22성까지): 성능은 보스가 주는 그대로
table.clear(h.gear)
r = ask("accAll", 22)
accGot = bagUniques()
local all22 = #accGot == accN
for _, it in accGot do
	all22 = all22 and it.star == 22 and it.q == Items.unique(it.u).q and Items.valid(it)
end
expect(r.ok and all22, "보스 장신구 모두 22성(성능은 보스의 것 · 저장되는 꼴)")
table.clear(h.gear)
r = ask("unique", "claw_medal", 22)
one = bagUniques()
expect(r.ok and #one == 1 and one[1].u == "claw_medal" and one[1].star == 22 and one[1].q == Items.unique("claw_medal").q and Items.valid(one[1]), "장신구 하나를 22성으로(서리 발톱 훈장)")
table.clear(h.gear)
r = ask("unique", "archer_eye")
one = bagUniques()
expect(r.ok and #one == 1 and one[1].star == 0, "별을 보내지 않으면 별 0(「전투」 탭의 단추 셋은 전처럼)")
table.clear(h.gear)
for _, bad in { { Items.starCap(190) + 1, "상한을 넘는 별" }, { -1, "음수의 별" }, { 1.5, "별이 정수가 아니다" }, { "22", "별이 글" }, { 0 / 0, "별이 NaN" } } do
	refused("unique", "claw_medal", bad[1], nil, "장신구 하나 — " .. bad[2])
	refused("accAll", bad[1], nil, nil, "장신구 모두 — " .. bad[2])
	eq(#bagUniques(), 0, "거절하면 가방은 그대로 — 장신구 " .. bad[2])
end
-- 룬 지급(2026-12-21 S813 — 사용자 "운영자한테 룬 지급기능 있어야해" · 「장비」 탭의 「룬」): 내 직업의 스킬 · 레벨 1 ~ 가장 높은 레벨 · 가방 「장비」 탭에 하나
do
	local Gem = req("ReplicatedStorage/shared/lune/sim/gem")
	local function bagGems()
		local list = {}
		for _, it in h.gear do
			if Gem.is(it) then
				table.insert(list, it)
			end
		end
		return list
	end
	table.clear(h.gear)
	local skills = Gem.skills(h.class)
	expect(#skills >= 3, "내 직업에 룬이 될 스킬이 있다")
	r = ask("gem", skills[1], Gem.MAX)
	local got = bagGems()
	expect(r.ok and #got == 1 and got[1].g == skills[1] and got[1].lv == Gem.MAX and got[1].who == h.class and Gem.valid(got[1]), "고른 스킬 · 가장 높은 레벨의 룬 하나(저장되는 꼴) — " .. tostring(r.msg))
	r = ask("gem", "", 1)
	got = bagGems()
	expect(r.ok and #got == 2 and Gem.fits(h.class, got[2].g) and got[2].lv == 1, "스킬을 비우면 내 직업의 스킬 가운데 하나(Lv.1)")
	expect(Bag.gemOn(h, got[1].id) ~= nil, "받은 룬은 떨어진 룬처럼 낀다")
	local other = nil
	for _, c in { "axion", "riven", "reaper", "mooni", "salamander" } do
		if c ~= h.class then
			other = Gem.skills(c)[1]
			if not Gem.fits(h.class, other) then
				break
			end
		end
	end
	for _, bad in { { skills[1], 0, "레벨 0" }, { skills[1], Gem.MAX + 1, "가장 높은 레벨을 넘는다" }, { skills[1], 1.5, "레벨이 정수가 아니다" }, { skills[1], "3", "레벨이 글" }, { skills[1], 0 / 0, "레벨이 NaN" },
		{ "없는스킬", 1, "없는 스킬" }, { other, 1, "다른 직업의 스킬" }, { 123, 1, "스킬이 글이 아니다" } } do
		local n0 = #bagGems()
		refused("gem", bad[1], bad[2], nil, "룬 — " .. bad[3])
		eq(#bagGems(), n0, "거절하면 가방은 그대로 — 룬 " .. bad[3])
	end
end
table.clear(h.gear)
for _ = 1, 20 do
	ask("gear", 1, 1, 0)
end
refused("gear", 1, 1, 0, "가방이 가득 차면")
refused("setGear", "frostcoin|all", 3, 0, "가방이 가득 차면 보스 세트도")
refused("accAll", nil, nil, nil, "가방이 가득 차면 장신구도")
-- 소비 · 기타 아이템
local p0 = Bag.count(h, "potion1")
r = ask("goods", "potion1", 50)
expect(r.ok and Bag.count(h, "potion1") == p0 + 50, "물약 50병")
refused("goods", "없는아이템", 1, nil, "없는 아이템")
refused("goods", "potion1", 1000, nil, "너무 많은 수")
refused("goods", "potion1", 0, nil, "0개")
refused("goods", 12345, 1, nil, "이름표가 글이 아니다")
-- 맵 이동
r = ask("goto", "r1b2")
expect(r.ok and sAdmin.scene == "r1b2", "굽잇길로 옮긴다")
refused("goto", "없는맵", nil, nil, "없는 맵")
refused("goto", 123, nil, nil, "맵의 이름표가 글이 아니다")
-- 퀘스트의 할 일 채우기
ask("level", 30)
expect(h.job == 1 and h.quests.job2 == nil and Quests.state(h.quests, h.level, "job2") == "open", "차수를 내린 뒤 Lv.30이 되면 전직 퀘스트를 다시 받을 수 있다")
expect(Quests.accept(h.quests, h.level, "job2"), "전직 퀘스트를 받아 둔다")
r = ask("quests", "fill")
expect(r.ok and Quests.state(h.quests, h.level, "job2") == "ready", "하는 중인 전직 퀘스트의 할 일이 찬다(돌려주러 간다)")
refused("quests", "모두 끝내기", nil, nil, "모르는 일")
refused("없는 일", nil, nil, nil, "모르는 명령")

-- ---- 4) 시험용 값은 저장되지 않는다 ----
ask("xp", 50)
ask("dmg", 100)
ask("god", true)
local packed = Hero.pack(h)
expect(packed.xpBoost == nil and packed.dmgBoost == nil and packed.god == nil and packed.admin == nil, "배율 · 무적은 저장하지 않는다")
local back = Hero.unpack(OWNER, packed)
expect(back ~= nil and back.xpBoost == nil and back.dmgBoost == nil and back.god == nil, "다시 들어오면 꺼져 있다")

-- ---- 5) 관리자의 명령이 다른 사람에게 새지 않는다 ----
eq(snap(hu, sUser), before, "관리자가 무엇을 해도 다른 사람은 그대로다")

-- ---- 6) 관리 창을 화면 없이 돌려 본다(client/lune/ui/adminWindow.luau): 네 탭의 단추를 모두 눌러 서버까지 — 관리자면 모두 대답이 오고, 관리자가 아니면 하나도 듣지 않는다 ----
do
	local pixelText = req("Client/ui/pixelText")
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	pixelText.Register("small", KIT.font.small, {})
	pixelText.Register("body", KIT.font.body, {})
	local buttons = {} -- 지금 그려진 단추들 { text, w, font, click }
	local texts = {} -- 지금 그려진 글들 { text, x, y, width, lines }(2026-11-16 — 매크로 기록의 글이 창 안에 드는가)
	local tabClicks = {} -- 탭의 이름 → 눌렀을 때
	local status = nil -- 아래 줄의 글
	local function frame(name: string?)
		local f = { Name = name or "Frame" }
		function f:Destroy()
			self.destroyed = true
			if self.Name == "Page" then
				table.clear(buttons)
				table.clear(texts)
			end
		end
		return f
	end
	local any = setmetatable({}, { __index = function() return "c" end })
	MOCK("Client/lune/ui/ui", {
		COLOR = any,
		measure = function(text: string, font: string?) return (pixelText.Measure(text, font or "small")) end,
		group = function(_, _, _, _, _, name) return frame(name) end,
		line = function() return frame("Line") end,
		tab = function(_, text, _, _, onClick)
			tabClicks[text] = onClick
			local t = { width = 30 }
			function t.setOn() end
			return t
		end,
		text = function(_, text, x, y, width, opts)
			table.insert(texts, { text = text, x = x, y = y, width = width, lines = (opts and opts.lines) or 1 })
			local item = { value = text, width = width, label = { Frame = frame("Text") } }
			function item.set(_, v) item.value = v end
			function item.color() end
			function item.show() end
			if status == nil and text == "관리자에게만 보이는 창이다" then
				status = item
			end
			return item
		end,
		-- 「캐시」 탭의 부품(2027-01-01 S934 — 진짜 화면에서 누르는 시험은 368)
		cellSize = function() return 50 end,
		scroll = function() local f = frame("Scroll"); f.CanvasPosition = { X = 0, Y = 0 }; return f end,
		scrollKeep = function() end,
		slot = function() return { frame = frame("Slot"), setOn = function() end } end,
		worldIcon = function() return frame("Icon") end,
		hit = function() return frame("Hit") end,
		onTap = function() end,
		field = function() -- 글을 적는 칸(확성기 — 2026-10-21)
			local f = frame("Field")
			f.Text = ""
			f.FocusLost = { Connect = function() end }
			function f:GetPropertyChangedSignal() return { Connect = function() end } end -- (정지 탭이 적은 닉네임을 기억한다 — 2026-10-26)
			return f
		end,
		button = function(_, text, x, y, w, onClick, opts)
			local font = if opts and opts.font then opts.font elseif opts and opts.h and opts.h < 26 then "small" else "body"
			local entry = { text = text, x = x, y = y, w = w, font = font, click = onClick }
			table.insert(buttons, entry)
			return { frame = frame("Button"), setText = function(_, v) entry.text = v end }
		end,
	})
	local refreshed = 0
	MOCK("Client/modules/ui/pixelText", { RefreshAll = function() refreshed += 1 end }) -- 언어를 바꾸면 그려 둔 글을 다시 그린다(viewOpts.applyLang)
	local AdminWindow = req("Client/lune/ui/adminWindow")
	local w, hgt = AdminWindow.size()
	expect(w + 36 <= 768 and hgt + 64 <= 432, "관리 창이 스마트폰의 화면 틀(768x432)에 들어간다")
	-- 이동 탭의 맵 묶음: 게임의 모든 장면이 한 번씩
	local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
	local places, count = {}, 0
	for _, g in AdminWindow.places() do
		for _, at in g.list do
			expect(SCENES.scenes[at.key] ~= nil and places[at.key] == nil, "이동 탭의 맵 " .. at.key)
			places[at.key] = true
			count += 1
		end
	end
	local total = 0
	for _ in SCENES.scenes do
		total += 1
	end
	eq(count, total, "모든 장면으로 옮겨 갈 수 있다")
	for _, g in AdminWindow.goods() do
		expect(Items.goods(g.id) ~= nil and g.n >= 1 and g.n <= 999, "받을 수 있는 아이템 " .. g.id)
	end

	local shown, showCalls = 75, 0 -- 「보스 크기」 미리보기(화면 쪽만 — 서버에 묻지 않는다)
	local function run(player, expectAnswer: boolean)
		local calls, answered = 0, 0
		local ctx = {
			bossShow = function(v: number?)
				if v then
					shown = v
					showCalls += 1
				end
				return shown
			end,
			me = function()
				local sess = World.session(player)
				return { level = sess.hero.level, job = sess.hero.job, admin = if expectAnswer then { xp = 1, dmg = 1, god = false } else nil }
			end,
			admin = function(what, a, b, c)
				calls += 1
				local got = handlers.Admin(player, what, a, b, c)
				if got ~= nil then
					answered += 1
					expect(typeof(got.msg) == "string" and got.msg ~= "", "서버의 대답에 글이 있다 — " .. tostring(what))
				end
				return got
			end,
		}
		table.clear(buttons)
		status = nil
		local view = AdminWindow.build(frame("Body"), ctx, w, hgt)
		for _, t in AdminWindow.TABS do
			tabClicks[t.name]()
			-- 단추의 글이 단추 안에 들어간다 · 단추가 창 밖으로 나가지 않는다
			for _, b in buttons do
				expect(pixelText.Measure(b.text, b.font) <= b.w - 6, ("단추의 글이 단추에 들어간다 「%s」(%d / %d)"):format(b.text, pixelText.Measure(b.text, b.font), b.w - 6))
				expect(b.x >= 0 and b.x + b.w <= w, ("단추가 창 안이다 「%s」(%d ~ %d)"):format(b.text, b.x, b.x + b.w))
				expect(b.y >= 0 and b.y + 22 <= hgt - 52, ("단추가 창의 속 안이다(위아래) 「%s」(%d)"):format(b.text, b.y))
			end
			-- 「정지」 탭의 글(2026-12-06 S657 — 아래에 「길드장 옮기기」를 넣었다): 글이 칸에 들어가고 창의 속(위아래) 안이다 — 한국어 · 영문(그리는 때 옮긴 글)
			if t.id == "ban" or t.id == "bgear" then -- (「장비」 탭 — 2026-12-14 S754)
				for _, x in texts do
					local wide = pixelText.Measure(x.text, "small")
					expect(wide <= x.width * x.lines, ("%s 탭: 「%s」가 칸에 들어간다(%d / %d)"):format(t.name, x.text, wide, x.width * x.lines))
					expect(x.y >= 0 and x.y + 12 * x.lines <= hgt - 52, ("%s 탭: 「%s」가 창의 속 안이다(y %d)"):format(t.name, x.text, x.y))
				end
			end
			-- 그려진 단추를 차례로 모두 누른다(누르면 다시 그려지는 단추도 있어 이름으로 다시 찾는다)
			local names = {}
			for _, b in buttons do
				table.insert(names, b.text)
			end
			expect(#names >= (if t.id == "acct" or t.id == "macro" then 1 else 3), "탭에 단추가 있다 " .. t.name) -- (계정 탭은 쿠폰 기록 지우기 하나 — 2026-10-21 · 매크로 탭은 목록을 받기 전에는 「새로 고침」 하나 — 2026-10-23)
			for _, name in names do
				for _, b in buttons do
					if b.text == name then
						b.click()
						break
					end
				end
			end
		end
		view.destroy()
		return calls, answered
	end
	-- the "DPS" tab (2026-11-25 - guild boss records as a balance gauge: 208_lune_dps_log.luau): it is one of the tabs built and pressed above; its two tables fit the window
	do
		local has = false
		for _, t in AdminWindow.TABS do
			has = has or t.id == "dps"
		end
		expect(has, "the admin window has the DPS tab")
		for _, cols in { AdminWindow.DPS_COL, AdminWindow.DPS_COL2 } do
			local x = 0
			for _, c in cols do
				eq(c[1], x, "DPS tab: the columns follow each other without a gap or an overlap")
				x += c[2]
			end
			expect(x <= AdminWindow.W, ("DPS tab: the columns fit the window (%d of %d)"):format(x, AdminWindow.W))
		end
		-- the 「보스 DPS」 tab (2026-11-29 - raid boss records: 214_lune_boss_log.luau)
		local hasBoss = false
		for _, t in AdminWindow.TABS do
			hasBoss = hasBoss or t.id == "boss"
		end
		expect(hasBoss, "the admin window has the boss DPS tab")
		for _, cols in { AdminWindow.BOSS_SUM, AdminWindow.BOSS_COL } do
			local x = 0
			for _, c in cols do
				eq(c[1], x, "boss tab: the columns follow each other without a gap or an overlap")
				x += c[2]
			end
			expect(x <= AdminWindow.W, ("boss tab: the columns fit the window (%d of %d)"):format(x, AdminWindow.W))
		end
		eq(AdminWindow.skillName("etc"), "그 밖", "boss tab: damage outside a skill = 「그 밖」")
		local CL = req("ReplicatedStorage/shared/lune/data/classes.generated")
		local sk = CL.classes.riven.tiers[1].skills[1]
		eq(AdminWindow.skillName(sk.id), sk.name, "boss tab: a skill id shows the skill's name")
	end
	-- 언어 단추(2026-10-27 사용자: "관리탭에서 영문, 한글 바꿀수있게"): 아래 줄 오른쪽 · 누르면 한국어 ↔ English · 게임 설정의 「언어」와 같은 값을 계정에 저장
	do
		local Lang = req("ReplicatedStorage/shared/lune/lang")
		local ViewOpts = req("Client/lune/viewOpts")
		Lang.set("ko")
		ViewOpts.lang = "auto"
		local saves = 0
		table.clear(buttons)
		local view = AdminWindow.build(frame("Body"), { me = function() return nil end, admin = function() return nil end, saveSound = function() saves += 1 end }, w, hgt)
		local lang = nil
		for _, b in buttons do
			if b.text == "English" then
				lang = b
			end
		end
		expect(lang ~= nil and lang.x + lang.w == w and lang.y >= hgt - 20, "아래 줄 오른쪽에 「English」 단추")
		if lang then
			expect(pixelText.Measure("English", lang.font) <= lang.w - 6 and pixelText.Measure("한국어", lang.font) <= lang.w - 6, "언어 단추의 글이 단추에 들어간다")
			lang.click()
			expect(ViewOpts.lang == "en" and Lang.code == "en" and saves == 1 and refreshed >= 1, "누르면 영문 · 계정에 저장 · 그려 둔 글을 다시 그린다")
			eq(lang.text, "한국어", "영문일 때 단추는 「한국어」")
			lang.click()
			expect(ViewOpts.lang == "ko" and Lang.code == "ko" and saves == 2, "다시 누르면 한국어")
			eq(lang.text, "English", "한국어일 때 단추는 「English」")
		end
		view.destroy()
		-- 한국어 · 영문일 때 탭 줄(이름 + 사이 — 넘치면 16 → 12점까지 줄인다: S754 AdminWindow.tabGap)이 창 폭에 들어간다
		for _, code in { "ko", "en" } do
			Lang.set(code)
			local sum = 0
			for _, t in AdminWindow.TABS do
				sum += pixelText.Measure(Lang.t(t.name), "small")
			end
			local gap = AdminWindow.tabGap(sum, #AdminWindow.TABS, w)
			local total = sum + gap * (#AdminWindow.TABS - 1)
			expect(gap >= AdminWindow.TAB_GAP.min and gap <= AdminWindow.TAB_GAP.max, ("%s 탭 사이 %d점(12 ~ 16)"):format(code, gap))
			expect(total <= w, ("%s 탭 줄이 창 폭에 들어간다(%d / %d · 사이 %d)"):format(code, total, w, gap))
		end
		eq(AdminWindow.tabGap(100, 5, 480), 16, "자리가 남으면 탭 사이는 그대로 16점")
		Lang.set("ko")
		ViewOpts.lang = "auto"
	end
	-- 「보스 DPS」 탭(2026-11-29 — 레이드 보스 기록 · 214_lune_boss_log.luau): 서버가 기록을 보냈을 때 — 요약 · 직업(한 쪽 가득) 모두
	--  한국어 · 영문에서 글이 칸에 들어가고(영문 = 그리는 때 옮긴 글) · 글과 단추가 창의 속(위아래) 안에 든다 · 오류 없이
	do
		local Lang = req("ReplicatedStorage/shared/lune/lang")
		local BossLog = req("ReplicatedStorage/shared/lune/sim/bossLog")
		local Weekly = req("ReplicatedStorage/shared/lune/sim/weekly")
		local CL = req("ReplicatedStorage/shared/lune/data/classes.generated")
		local function skills(class: string)
			local list = {}
			for _, t in CL.classes[class].tiers do
				for _, sk in t.skills do
					table.insert(list, sk)
				end
			end
			table.sort(list, function(a, b) -- (이름이 가장 긴 것 — 영문으로 옮긴 뒤의 폭)
				return pixelText.Measure(Lang.t(a.name), "small") > pixelText.Measure(Lang.t(b.name), "small")
			end)
			return list
		end
		local function data(class: string?)
			local sum, top = {}, {}
			for _, id in CL.order do
				sum[id] = { n = 3000, avg = 98765432, top = 123456789, pw = 9876543, per = 12.3 }
				top[id] = { skills(id)[1].id, 0.987 }
			end
			local rows, sk = {}, {}
			if class then
				for i = 1, BossLog.PER do
					table.insert(rows, { c = class, lv = 200, pw = 9876543, ws = 25, as = 100, aw = 1, d = 123456789, n = 4, s = 1199, dt = 9, p = if i == 2 then 1 else nil, t = 1 })
				end
				for i, s in skills(class) do
					if i <= 6 then
						table.insert(sk, { s.id, 0.333 })
					end
				end
			end
			-- 쓰러뜨린 패턴(2026-11-29): 패턴 이름이 가장 긴 보스의 긴 이름 셋(영문으로 옮긴 폭)
			local COMBAT30 = req("ReplicatedStorage/shared/lune/data/combat.generated")
			local bestBoss, bestW, bestDp = Weekly.DATA.bosses[1].id, -1, {}
			for _, wb in Weekly.DATA.bosses do
				local pats = table.clone((COMBAT30.mobs[wb.id] and COMBAT30.mobs[wb.id].story and COMBAT30.mobs[wb.id].story.patterns) or {})
				table.sort(pats, function(x, y2)
					return pixelText.Measure(Lang.t(x.name or ""), "small") > pixelText.Measure(Lang.t(y2.name or ""), "small")
				end)
				local wsum, dp = 0, {}
				for i = 1, math.min(3, #pats) do
					wsum += pixelText.Measure(Lang.t(pats[i].name or ""), "small")
					dp[pats[i].id] = 99999 - i
				end
				if wsum > bestW then
					bestBoss, bestW, bestDp = wb.id, wsum, dp
				end
			end
			local run = BossLog.runView({ tr = 99999, cl = 99999, fl = 99999, gu = 99999, pr = 99999, cs = 1199 * 99999, best = 1199, dt = 999999, np = { ["1"] = 9999, ["2"] = 9999, ["3"] = 9999, ["4"] = 9999 }, cc = { riven = 9999, reaper = 9999, axion = 9999, salamander = 9999, mooni = 9999 }, dp = bestDp })
			return { ok = true, msg = "ok", boss = { back = 0, boss = bestBoss, mode = "normal", class = class, run = run, sum = sum, top = top, rows = rows, pages = 99, page = 99, sk = sk } }
		end
		for _, code in { "ko", "en" } do
			Lang.set(code)
			pixelText.SetTranslator(if code == "en" then Lang.t else nil) -- (게임처럼 재는 때 옮긴다: 단추의 폭 · 보스 줄의 줄바꿈이 영문으로 정해진다)
			local asked = {}
			table.clear(buttons)
			local view = AdminWindow.build(frame("Body"), { me = function() return nil end, saveSound = function() end, admin = function(what, _, b)
				table.insert(asked, what)
				if what == "boss" then
					local class = string.match(tostring(b), "|([%w_]*)$")
					return data(if class ~= "" then class else nil)
				elseif what == "stat" then
					-- 「DPS」 탭의 「인구」 · 「레벨 시간」(2026-11-29 — sim/statLog.luau): 가장 긴 숫자
					local Stat = req("ReplicatedStorage/shared/lune/sim/statLog")
					local rows = {}
					for _, id in CL.order do
						local cells = {}
						for i = 1, #Stat.BANDS do
							cells[i] = if b == "lvt" then { n = if i == 2 then 3 else 99999, min = 12345.6 } else 99999
						end
						rows[id] = { cells = cells, total = if b == "lvt" then { n = 999999, min = 99.94 } else 599994 }
					end
					return { ok = true, msg = "ok", stat = { back = 0, view = b, rows = rows } }
				end
				return { ok = true, msg = "ok" }
			end }, w, hgt)
			for _, view2 in { "summary", "riven", "salamander", "act", "lvt" } do
				if view2 == "summary" then
					tabClicks["보스 DPS"]()
				elseif view2 == "act" or view2 == "lvt" then
					tabClicks["DPS"]()
					local pressed = false
					for _, bt in buttons do
						if bt.text == (if view2 == "act" then "인구" else "레벨 시간") then
							bt.click()
							pressed = true
							break
						end
					end
					expect(pressed, ("DPS tab (%s): the view button %s"):format(code, view2))
				else
					local pressed = false
					for _, bt in buttons do
						if bt.text == CL.classes[view2].name then
							bt.click()
							pressed = true
							break
						end
					end
					expect(pressed, ("boss tab (%s): the class button %s"):format(code, view2))
				end
				expect(asked[#asked] == (if view2 == "act" or view2 == "lvt" then "stat" else "boss"), ("boss tab (%s · %s): asked the server"):format(code, view2))
				local n = 0
				for _, t in texts do
					n += 1
					local shown = if code == "en" then Lang.t(t.text) else t.text
					local wide = pixelText.Measure(t.text, "small")
					expect(wide <= t.width * (t.lines or 1), ("boss tab (%s · %s): 「%s」 fits its box (%d / %d)"):format(code, view2, shown, wide, t.width * (t.lines or 1)))
					expect(t.y >= 0 and t.y + 12 * (t.lines or 1) <= hgt - 52, ("boss tab (%s · %s): 「%s」 inside the page (y %d)"):format(code, view2, shown, t.y))
				end
				expect(n >= 20, ("boss tab (%s · %s): the page was drawn (%d texts)"):format(code, view2, n))
				for _, bt in buttons do
					local shown = if code == "en" then Lang.t(bt.text) else bt.text
					expect(bt.x >= 0 and bt.x + bt.w <= w and bt.y >= 0 and bt.y + 22 <= hgt - 52, ("boss tab (%s · %s): button 「%s」 inside the page"):format(code, view2, shown))
					expect(pixelText.Measure(bt.text, bt.font) <= bt.w - 6, ("boss tab (%s · %s): 「%s」 fits its button (%d / %d)"):format(code, view2, shown, pixelText.Measure(bt.text, bt.font), bt.w - 6))
				end
			end
			view.destroy()
		end
		pixelText.SetTranslator(nil)
		Lang.set("ko")
	end
	-- 매크로 탭의 계정 기록 · 위험 순위(2026-11-09 사용자 "계정마다 종속된 로그기록이랑 점수를 내가 계속 볼수있어야해"): 서버가 보낸 기록을 그린다 —
	--  오류 없이 · 단추가 창 안 · 「경고」는 접속 중인 사람에게만 · 위험 순위의 줄을 누르면 그 사람의 기록
	do
		local now = os.time()
		local rec = { name = "시험꾼", uid = 7, online = true, score = 85, grade = "severe", parts = { behave = 62, bait = 80, check = 50, rune = 30, blind = 0, period = 100, steady = 100, hold = 100, spot = 100 }, bait = { 2, 10 },
			proof = false, human = true, trust = true, -- (trust = 사람 확인: 단추가 「확인 거두기」(더 길다) — 2026-11-19)
			verdict = "sanction", stopped = true, jail = { n = 12, left = 3599 }, -- (판정의 가장 긴 꼴: 제재 중 · 감옥 60분 남음 · 사냥 보상 멈춤 · 갇힘 12번 — 2026-11-19)
			sure = { n = 20, need = 2, last = { t = now, k = "miss", n = 5000, span = 62, why = "period", it = 5000, ir = 5000, f = 167 } }, -- (확정 줄의 가장 긴 꼴 — 2026-11-16 · 까닭 「너무 빠름」 = 손으로 못 내는 빠르기 2026-11-17)
			days = { { key = "20261109", m = 120, ls = 62, rc = 40, ci = 2, cp = 1, cf = 1, bl = 0, bg = 1, bm = 4, score = 85 }, { key = "20261108", m = 300, ls = 70, rc = 0, ci = 5, cp = 2, cf = 3, bl = 2, bg = 0, bm = 9, score = 95 },
				-- (2026-11-16 손의 분석 — 숫자가 가장 긴 날들: 하루 1440분 · 1분에 5000번)
				{ key = "20261107", m = 1440, ls = 100, rc = 1440, ci = 120, cp = 100, cf = 20, bl = 0, bg = 100, bm = 140, rl = 20, ca = 20, br2 = 100, score = 100, kt = 720000, kz = 720000, tt = 720000, ts = 720000, tz = 720000, it = 720000, ir = 720000, ht = 720000, hr = 720000, sn = 1440, ss = 1440, pk = 5000 },
				{ key = "20261106", m = 1440, ls = 100, rc = 1440, ci = 120, cp = 100, cf = 20, bl = 0, bg = 100, bm = 140, rl = 20, ca = 20, br2 = 100, score = 100, kt = 720000, kz = 720000, tt = 720000, ts = 720000, tz = 720000, it = 720000, ir = 720000, ht = 720000, hr = 720000, sn = 1440, ss = 1440, pk = 5000 },
				{ key = "20261105", m = 1440, ls = 100, rc = 1440, ci = 120, cp = 100, cf = 20, bl = 0, bg = 100, bm = 140, rl = 20, ca = 20, br2 = 100, score = 100, kt = 720000, kz = 720000, tt = 720000, ts = 720000, tz = 720000, it = 720000, ir = 720000, ht = 720000, hr = 720000, sn = 1440, ss = 1440, pk = 5000 },
				{ key = "20261104", m = 10, ls = 0, score = 0 }, { key = "20261103", m = 10, ls = 0, score = 0 } },
			eps = { { t0 = now - 3600, t1 = now - 600, map = "hunt", peak = 96, how = { loop = { seq = "s:ax_slam|pick|s:ax_slam|hop|potion", lap = 4, laps = 48, cv = 1, cover = 100 }, route = { n = 6, lap = 4.2, laps = 26, cv = 0, cover = 98 }, sim = 99 } },
				{ t0 = now - 90000, t1 = now - 86000, map = "nope", peak = 60 } },
			warns = { { t = now - 86400, s = 85, by = "auto", before = 80, after = 12 }, { t = now - 600, s = 90, by = "admin" } } }
		local asked = {}
		table.clear(buttons)
		local view = AdminWindow.build(frame("Body"), { me = function() return nil end, saveSound = function() end, admin = function(what)
			table.insert(asked, what)
			if what == "macroFind" or what == "macroWarn" then
				return { ok = true, msg = "ok", record = rec }
			elseif what == "macroTop" then
				return { ok = true, msg = "ok", top = { { uid = 7, name = "시험꾼", score = 85, v = "sanction", at = now }, { uid = 8, name = "둘째", score = 40, v = "old", at = now } } } -- (v = 판정 — 2026-11-19)
			end
			return { ok = true, msg = "ok", rows = {}, log = {} }
		end }, w, hgt)
		tabClicks["매크로"]()
		local function press(text: string): boolean
			for _, b in buttons do
				if b.text == text then
					b.click()
					return true
				end
			end
			return false
		end
		local function inside(what: string)
			for _, b in buttons do
				expect(b.x >= 0 and b.x + b.w <= w and b.y >= 0 and b.y + 22 <= hgt - 52, ("%s: 단추가 창 안이다 「%s」"):format(what, b.text))
				expect(pixelText.Measure(b.text, b.font) <= b.w - 6, ("%s: 단추의 글이 단추에 들어간다 「%s」"):format(what, b.text))
			end
		end
		expect(press("기록"), "매크로 탭: 「기록」 단추")
		expect(table.find(asked, "macroFind") ~= nil, "「기록」 = 서버에 그 계정의 기록을 묻는다")
		inside("계정 기록")
		-- 기록의 글이 창 안에 든다(2026-11-16 — 손의 분석을 더하며 아래 칸을 셋으로 나눴다): 줄마다의 폭 · 맨 아래 줄의 높이
		local function fits(what: string)
			local days = 0
			for _, tx in texts do
				local n = 0
				for part in string.gmatch(tx.text, "[^\n]+") do
					n += 1
					local wid = pixelText.Measure(part, "small")
					local wrap = if string.find(tx.text, "\n", 1, true) then 1 else tx.lines -- (줄을 나누지 않은 글은 폭에서 저절로 줄이 바뀐다 — 줄 수만큼)
					expect(wid <= tx.width * wrap, ("%s: 글이 폭에 든다(%d > %d) 「%s」"):format(what, wid, tx.width * wrap, part))
				end
				expect(n <= tx.lines, ("%s: 줄 수(%d > %d) 「%s」"):format(what, n, tx.lines, tx.text))
				expect(tx.y + 14 * tx.lines <= hgt - 52, ("%s: 글이 창의 속 안이다(아래 %d > %d) 「%s」"):format(what, tx.y + 14 * tx.lines, hgt - 52, tx.text))
				if string.find(tx.text, "^%d%d%-%d%d · ") then
					days += 1
				end
			end
			return days
		end
		expect(fits("기록 · 날마다") >= 4, "날마다: 적어도 4일이 보인다")
		expect(press("손의 기록"), "기록의 아래 칸 「손의 기록」")
		inside("기록 · 손의 기록")
		expect(fits("기록 · 손의 기록") >= 3, "손의 기록: 적어도 3일이 보인다")
		local seen = false
		for _, tx in texts do
			seen = seen or string.find(tx.text, "가장 빠른 분 5000번", 1, true) ~= nil
		end
		expect(seen, "손의 기록: 한 단추를 1분에 가장 많이 누른 수")
		expect(press("구간 · 경고"), "기록의 아래 칸 「구간 · 경고」")
		inside("기록 · 구간 · 경고")
		fits("기록 · 구간 · 경고")
		expect(press("날마다"), "기록의 아래 칸 「날마다」로 돌아온다")
		expect(press("경고"), "기록에는 「경고」 단추")
		expect(table.find(asked, "macroAct") ~= nil, "「경고」 = 서버에 바로 하는 조치(macroAct — 2026-11-12: 어느 서버에 있든)")
		rec.online = false
		expect(press("기록"), "다시 「기록」")
		local has = {}
		for _, b in buttons do
			has[b.text] = true
		end
		-- 2026-11-12(사용자 "모든유저를 확인하고 즉시 경고메시지보내고 … 깜빵에 바로 … 날파리 … 룬의 저주 … 풀어줄수있는기능"): 접속하지 않은 사람에게도(다음에 들어올 때)
		for _, want in { "경고", "감옥 10분", "제재 풀기", "날파리", "저주 풀기", "쿠폰 +1", "정지", "정지 풀기" } do
			expect(has[want], "접속하지 않은 사람의 기록에도 「" .. want .. "」")
		end
		expect(press("모든 계정"), "「모든 계정」 단추(2026-11-12 — 「위험 순위」가 이름을 바꿨다: 접속하지 않은 사람도)")
		inside("모든 계정")
		local row = nil
		for _, b in buttons do
			if string.find(b.text, "시험꾼", 1, true) then
				row = b
			end
		end
		expect(row ~= nil, "모든 계정에 그 사람의 줄")
		if row then
			local before = #asked
			row.click()
			expect(asked[before + 1] == "macroFind", "줄을 누르면 그 사람의 기록")
		end
		expect(press("이 서버"), "「이 서버」로 돌아간다")
		view.destroy()
	end
	-- 관리자: 누른 만큼 서버가 대답한다
	local calls, answered = run(pAdmin, true)
	expect(showCalls == #AdminWindow.BOSS_SHOW and shown == AdminWindow.BOSS_SHOW[#AdminWindow.BOSS_SHOW], ("「보스 크기」의 단추마다 그림의 크기를 바꾼다(%d번 · 마지막 %d%%)"):format(showCalls, shown))
	expect(calls >= 40 and answered == calls, ("관리자가 누른 단추는 모두 서버가 대답한다(%d번 가운데 %d번)"):format(calls, answered))
	-- 「뽑기 보상」 탭(2026-11-10): 닉네임을 비우고 누르면 나에게 — 선물 상자에 "dupfix:<상자>:<횟수>"가 횟수 단추마다 하나씩
	local fixSent = 0
	for _, g in bmGifts[pAdmin.UserId] or {} do
		if string.match(g.k, "^dupfix:[%w_]+:%d+$") and g.from == "운영자" then
			fixSent += 1
		end
	end
	eq(fixSent, #AdminWindow.FIX_N, "「뽑기 보상」의 횟수 단추마다 선물 상자에 겹침 보상")
	-- 「장비」 탭(2026-12-14 S754): 손으로 적은 줄이 아니라 자료에서 — 모든 보스 세트(무기 · 방어구가 있는 세트)에 단추 · 모든 보스 장신구에 쪽을 넘겨 닿는다 ·
	--  한 벌 · 부위 단추는 고른 세트 · 성능 · 별을 그대로 보낸다(서버가 다시 본다)
	do
		local ITEMS30 = req("ReplicatedStorage/shared/lune/data/items.generated")
		local wantSets, wantAccs = {}, {}
		for _, u in ITEMS30.UNIQUES do
			if table.find(ITEMS30.GEAR, u.slot) then
				if u.set then
					wantSets[u.set] = true
				end
			else
				wantAccs[u.name] = u.id
			end
		end
		local sets = AdminWindow.gearSets()
		local seenSet = {}
		for _, gs in sets do
			expect(wantSets[gs.id] == true and seenSet[gs.id] == nil and typeof(gs.name) == "string" and gs.stage >= 150, "「장비」 탭의 보스 세트 " .. gs.id)
			seenSet[gs.id] = true
		end
		for id in wantSets do
			expect(seenSet[id] == true, "무기 · 방어구가 있는 세트는 모두 「장비」 탭에 — " .. id)
		end
		local sent30 = {}
		local view = AdminWindow.build(frame("Body"), {
			me = function() return { level = 200, job = 4, class = "riven", admin = { xp = 1, dmg = 1, god = false } } end,
			admin = function(what, a, b, c)
				table.insert(sent30, { what, a, b, c })
				return { ok = true, msg = "ok" }
			end,
		}, w, hgt)
		tabClicks["장비"]()
		local function press30(text: string): boolean
			for _, b in buttons do
				if b.text == text then
					b.click()
					return true
				end
			end
			return false
		end
		for _, gs in sets do
			expect(press30(gs.name), "세트를 고른다 — " .. gs.name)
			table.clear(sent30)
			expect(press30("한 벌"), "「한 벌」 단추 — " .. gs.name)
			expect(#sent30 == 1 and sent30[1][1] == "setGear" and sent30[1][2] == gs.id .. "|all" and sent30[1][3] == 3 and sent30[1][4] == 0, "한 벌 = 그 세트 · 보통 · 별 0을 보낸다 — " .. gs.id)
			table.clear(sent30)
			expect(press30("무기"), "「무기」 단추 — " .. gs.name)
			expect(#sent30 == 1 and sent30[1][2] == gs.id .. "|weapon", "부위 단추 = 그 세트의 그 부위 — " .. gs.id)
		end
		-- 성능 · 별을 바꾸면 그 값으로
		expect(press30("보통") and press30("좋은") and press30("별 0") and press30("별 5"), "성능 · 별을 고른다(보통 → 좋은 → 빼어난 · 별 0 → 5 → 10)")
		table.clear(sent30)
		press30("한 벌")
		expect(#sent30 == 1 and sent30[1][3] == 5 and sent30[1][4] == 10, ("고른 성능 · 별을 보낸다(%s · %s)"):format(tostring(sent30[1] and sent30[1][3]), tostring(sent30[1] and sent30[1][4])))
		-- 보스 장신구: 「다음」으로 쪽을 넘기며 모두 본다(쪽마다 누르면 그 장신구 하나 — unique)
		local seenAcc, askedAcc = {}, {}
		for _ = 1, 10 do
			local names = {}
			for _, b in buttons do
				if wantAccs[b.text] then
					table.insert(names, b.text)
				end
			end
			for _, name in names do
				seenAcc[name] = true
				table.clear(sent30)
				press30(name)
				if #sent30 == 1 and sent30[1][1] == "unique" and sent30[1][2] == wantAccs[name] and sent30[1][3] == 10 then -- (고른 별 10 — 2026-12-14 "장신구들은 22성으로 못받네?")
					askedAcc[name] = true
				end
			end
			press30("다음")
		end
		for name, id in wantAccs do
			expect(seenAcc[name] == true, "보스 장신구는 모두 「장비」 탭에 — " .. id)
			expect(askedAcc[name] == true, "장신구 단추 = 그 장신구 하나(unique) · 고른 별 — " .. id)
		end
		table.clear(sent30)
		expect(press30("모두 받기"), "「모두 받기」 단추")
		expect(#sent30 == 1 and sent30[1][1] == "accAll" and sent30[1][2] == 10, "「모두 받기」 = accAll · 고른 별")
		-- 별을 22까지 돌려 22성으로(별 10 → 15 → 20 → 22)
		expect(press30("별 10") and press30("별 15") and press30("별 20"), "별을 22로 고른다")
		table.clear(sent30)
		press30("모두 받기")
		expect(#sent30 == 1 and sent30[1][2] == 22, "장신구 모두 22성을 보낸다")
		-- 「룬」(2026-12-21 S813): 「받을 것」에서 룬을 고르면 레벨 열 · 「무작위 스킬」 · 내 직업의 스킬마다 단추
		do
			local Gem = req("ReplicatedStorage/shared/lune/sim/gem")
			expect(press30("젬"), "「받을 것」의 「젬」 단추(2026-12-22 S839: 화면 이름 「룬」 → 「젬」)")
			expect(press30("Lv." .. Gem.MAX), "룬 레벨을 고른다")
			for _, b in buttons do
				expect(pixelText.Measure(b.text, b.font) <= b.w - 6, ("룬: 단추의 글이 단추에 들어간다 「%s」"):format(b.text))
				expect(b.x >= 0 and b.x + b.w <= w and b.y >= 0 and b.y + 22 <= hgt - 52, ("룬: 단추가 창의 속 안이다 「%s」(%d · %d)"):format(b.text, b.x, b.y))
			end
			table.clear(sent30)
			expect(press30("무작위 스킬"), "「무작위 스킬」 단추")
			expect(#sent30 == 1 and sent30[1][1] == "gem" and sent30[1][2] == "" and sent30[1][3] == Gem.MAX, "무작위 스킬 = gem · 빈 스킬 · 고른 레벨")
			local myClass = "riven"
			local n = 0
			for _, id in Gem.skills(myClass) do
				table.clear(sent30)
				if press30(Gem.skillName(id)) and #sent30 == 1 and sent30[1][1] == "gem" and sent30[1][2] == id and sent30[1][3] == Gem.MAX then
					n += 1
				end
			end
			eq(n, #Gem.skills(myClass), "내 직업의 스킬마다 단추 = 그 스킬 · 고른 레벨의 룬")
			expect(n >= 3, "룬 스킬 단추가 있다")
			expect(press30("보스 장비"), "「보스 장비」로 돌아간다")
		end
		view.destroy()
	end
	-- 영문(관리 창의 언어 단추 — 2026-10-27): 글을 영문으로 바꿔 재고 그리는 게임과 같이 — 모든 탭의 단추 글이 단추에, 단추가 창 안에 든다
	do
		local Lang = req("ReplicatedStorage/shared/lune/lang")
		Lang.set("en")
		pixelText.SetTranslator(Lang.t)
		local c2, a2 = run(pAdmin, true)
		expect(c2 >= 40 and a2 == c2, ("영문으로도 단추가 모두 서버까지 간다(%d번 가운데 %d번)"):format(c2, a2))
		pixelText.SetTranslator(nil)
		Lang.set("ko")
	end
	-- 관리자가 아닌 사람이 이 창을 억지로 띄워 모든 단추를 눌러도: 서버는 하나도 듣지 않고, 그 사람은 그대로다
	local was = snap(hu, sUser)
	calls, answered = run(pUser, false)
	expect(calls >= 40 and answered == 0, ("관리자가 아닌 사람이 누른 단추는 하나도 듣지 않는다(%d번 가운데 %d번)"):format(calls, answered))
	eq(snap(hu, sUser), was, "그 사람은 그대로다")
	expect(status ~= nil and status.value:find("관리자가 아니다", 1, true) ~= nil, "창에는 「서버가 듣지 않았다」고 뜬다")
end

-- ---- 7) 관리 이동 뒤에 문을 지난다(2026-10-11 — 사용자: "어드민 기능으로 이동후에 포탈이용 불가능합니다. 똑바로 만드세요") ----
do
	local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
	local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
	ask("heal")
	ask("god", false)
	-- (가) 옮긴 직후: 옮겨지기 전에 떠난 늦은 자리 보고(옛 장면의 자리)가 뒤따라 와도 받지 않는다 — 새 장면의 시작 자리에 그대로 서 있다
	expect(ask("goto", "hunt").ok, "달그림자 사냥터로 옮긴다")
	local hunt = SCENES.scenes.hunt
	expect(sAdmin.scene == "hunt" and h.x == hunt.spawn.x and h.y == hunt.spawn.y, "그 장면의 시작 자리에 선다")
	expect(h.invuln >= 10, "화면이 열릴 때까지(막을 치고 그림을 불러온다) 피해를 받지 않는다 " .. h.invuln)
	handlers.Move(pAdmin, hunt.spawn.x + 400, hunt.spawn.y, 1)
	expect(h.x == hunt.spawn.x and h.y == hunt.spawn.y, "늦은 보고를 새 장면의 자리로 믿지 않는다")
	expect(h.invuln >= 10, "늦은 보고는 화면이 열린 것으로 치지 않는다")
	-- (나) 화면이 열렸다: 시작 자리에서의 첫 보고부터 받고, 거기서부터 보통의 들어선 뒤 보호를 센다
	handlers.Move(pAdmin, hunt.spawn.x + 2, hunt.spawn.y, 1)
	eq(h.x, hunt.spawn.x + 2, "도착한 자리의 보고를 받는다")
	eq(h.invuln, COMBAT.rules.arrive, "화면이 열린 때부터 들어선 뒤의 보호")
	handlers.Move(pAdmin, hunt.spawn.x + 60, hunt.spawn.y, 1)
	eq(h.x, hunt.spawn.x + 60, "그 뒤로는 걷는 대로 받는다")
	-- 문으로 옮겼을 때도 화면이 열릴 때까지 보호한다(첫 기술이 와도 열린 것으로 친다)
	expect(ask("goto", "r1a1").ok, "마을 어귀로")
	expect(h.invuln >= 10, "옮긴 뒤의 긴 보호")
	-- (2026-11-19 검토: 옮긴 직후 — LOAD_STALE 2초 안 — 에 온 기술은 옮겨지기 전에 떠난 것일 수 있다: 그것으로는 긴 보호를 끝내지 않는다. 조금 지난 뒤의 기술은 그 전처럼)
	handlers.Skill(pAdmin, "ax_slam", 1, h.x, h.y, 1)
	expect(h.invuln >= 10, "옮긴 직후에 온 기술은 긴 보호를 끝내지 않는다 " .. h.invuln)
	World.now += 2.5
	sAdmin.skill = nil
	handlers.Skill(pAdmin, "ax_slam", 1, h.x, h.y, 1)
	expect(h.invuln <= COMBAT.rules.arrive, "조금 뒤에 기술을 쓰면(화면이 열렸다) 긴 보호가 끝난다 " .. h.invuln)
	-- (다) 모든 장면: 관리로 옮긴 뒤 걸어서(한 번의 보고에 가로 60점 · 세로 120점까지) 문마다 가서 지난다
	local count = 0
	for key, sc in SCENES.scenes do
		for _, portal in sc.portals do
			local r = ask("goto", key)
			expect(r ~= nil and r.ok and SCENES.base(sAdmin.scene) == key, "옮긴다 " .. key) -- (파티마다 따로 들어가는 장면이면 그 방 — r1c4#번호 · 2026-10-21)
			local here = sAdmin.scene
			handlers.Move(pAdmin, sc.spawn.x, sc.spawn.y, 1) -- 화면이 열렸다(도착 보고)
			local guard = 0
			while (math.abs(h.x - portal.x) > 1 or math.abs(h.y - portal.y) > 1) and guard < 400 do
				guard += 1
				sAdmin.trust = true -- (시간을 흘리지 않고 걷는다 — 이동 몫을 셈하지 않게)
				handlers.Move(pAdmin, h.x + math.clamp(portal.x - h.x, -60, 60), h.y + math.clamp(portal.y - h.y, -120, 120), 1)
			end
			expect(math.abs(h.x - portal.x) <= 1 and math.abs(h.y - portal.y) <= 1, ("%s: 문 %s 앞까지 걸어간다(%d, %d)"):format(key, portal.to, h.x, h.y))
			-- 퀘스트를 받아야 열리는 문(need — 달의 사당 안의 「사당 지하」): 받기 전에는 지나가지 못하고, 받은 뒤에는 지난다
			if portal.need then
				-- need = 퀘스트의 이름표 하나 또는 여럿(그 가운데 하나라도 받으면 열린다)
				local needs = if typeof(portal.need) == "table" then portal.need else { portal.need }
				local kept = {}
				for _, id in needs do
					kept[id] = h.quests[id]
					h.quests[id] = nil
				end
				expect(handlers.Travel(pAdmin, portal.to) == nil and sAdmin.scene == here, ("%s: 퀘스트 %s를 받기 전에는 문 %s을 지나가지 못한다"):format(key, table.concat(needs, " · "), portal.to))
				for _, id in needs do
					h.quests[id] = kept[id]
				end
				h.quests[needs[#needs]] = kept[needs[#needs]] or { done = false, c = {} } -- 마지막 것 하나만 받아도 열린다
			end
			if portal.done then
				-- done = 그 퀘스트를 끝내야 열리는 문(초승달 마을의 작은 나루 — 「불타는 마을」): 받기만 해서는 안 열리고, 끝내면 열린다
				h.quests[portal.done] = nil
				expect(handlers.Travel(pAdmin, portal.to) == nil and sAdmin.scene == here, ("%s: 퀘스트 %s가 없으면 문 %s을 지나가지 못한다"):format(key, portal.done, portal.to))
				h.quests[portal.done] = { done = false, c = {} }
				expect(handlers.Travel(pAdmin, portal.to) == nil and sAdmin.scene == here, ("%s: 퀘스트 %s를 받기만 해서는 문 %s이 열리지 않는다"):format(key, portal.done, portal.to))
				h.quests[portal.done] = { done = true, c = {} }
			end
			local Tut = req("ReplicatedStorage/shared/lune/sim/tutorial")
			if Tut.isDream(key) then -- (아르테의 「마지막 싸움」도 — 2026-12-26 S864)
				-- 꿈(튜토리얼 — 2026-10-14)의 빛나는 문: 미션을 다 하기 전에는 열리지 않고, 마지막 미션(나가기)의 차례에 지나가면 꿈을 마친다
				h.tut = Tut.new(if key == Tut.SCENE then nil else "bow")
				expect(handlers.Travel(pAdmin, portal.to) == nil and sAdmin.scene == here, "꿈의 문은 첫 미션 때는 열리지 않는다")
				h.tut.step = Tut.total(h.tut)
			end
			local trip = handlers.Travel(pAdmin, portal.to)
			if portal.dungeon or portal.weekly then
				-- 던전의 문(2026-10-21 — 수정 거울숲) · 보스의 문(2026-10-24 — 주간 보스): 맵을 옮기지 않는다(앞에서 ↑ = 던전 · 보스 창 · 들어가기는 Rift · Week "enter")
				expect(trip == nil and sAdmin.scene == here, ("%s: 던전 · 보스의 문 %s으로는 걸어 들어가지 못한다"):format(key, portal.to))
				continue
			end
			-- (개인 연무장의 나가는 문 @home = 마지막으로 들른 마을 — 2026-10-26)
			local want = if portal.to == "@home" then (if h.home and SCENES.homes[h.home] then h.home else SCENES.start) else portal.to
			expect(trip ~= nil and SCENES.base(trip.scene) == want and sAdmin.scene == trip.scene, ("%s: 관리로 옮긴 뒤 문 %s을 지난다"):format(key, portal.to))
			if key == Tut.SCENE then
				expect(h.tut.done, "꿈의 문을 지나면 튜토리얼이 끝난다")
			end
			count += 1
		end
	end
	expect(count > 150, "모든 장면의 모든 문을 지나 봤다 " .. count)
	-- (라) 쓰러졌을 때의 「체력 채우기」: 서버가 일으키고, 화면에도 일어났다고 알린다(이것이 없으면 화면은 쓰러진 채 남아 움직이지도 문을 지나지도 못한다)
	h.alive, h.hp = false, 0
	refused("goto", "town", nil, nil, "쓰러져 있으면 옮기지 못한다")
	table.clear(sent)
	local r = ask("heal")
	expect(r.ok and h.alive and h.hp == h.maxHp, "쓰러졌어도 일으켜 체력을 채운다")
	local raised = false
	for _, e in sent do
		raised = raised or (e.name == "Raise" and e.player == pAdmin)
	end
	expect(raised, "화면에 일어났다고 알린다(Raise)")
	expect(ask("goto", "town").ok and sAdmin.scene == "town", "일어난 뒤에는 옮길 수 있다")
end

-- ---- 순위 사슴 넣어 보기 · 빼기(2026-10-26 사용자: "1위는 금은동 다주고 … 그리고 나도 볼수있어야지") — 관리자의 계정에만 ----
do
	local c = sAdmin.acct.bm
	local r = handlers.Admin(pAdmin, "rankMounts", "give")
	expect(r and r.ok, "순위 사슴 「셋 받기」")
	expect(c.mounts.mount_deer_gold and c.mounts.mount_deer_silver and c.mounts.mount_deer_bronze, "백금 · 실버 · 동색 사슴이 관리자의 계정에 들어왔다")
	-- (2026-12-19 S804g 「순위 선물」: Lv.200 금 · 은 · 동 그리폰과 만월 왕좌 셋도 — 사용자 "지금 그리폰이랑 의자랑 내가 확인해볼수가 없어")
	local G3 = { "mount_top200_griffin", "mount_top200_griffin_s", "mount_top200_griffin_b" }
	local T3 = { "chair_top200_throne", "chair_top200_throne_s", "chair_top200_throne_b" }
	for k = 1, 3 do
		expect(c.mounts[G3[k]] == true, G3[k] .. ": 관리자의 계정에 Lv.200 그리폰")
		expect(c.chairs and c.chairs[T3[k]] == true, T3[k] .. ": 관리자의 계정에 만월 왕좌")
	end
	expect(c.mounts.mount_top200_griffin_r and c.mounts.mount_top200_griffin_p, "4 · 5등의 루비 · 사파이어 그리폰도(2026-12-29 S883)")
	-- 펴 둔 왕좌는 「빼기」에 접힌다
	local ChairSim = req("ReplicatedStorage/shared/lune/sim/chair")
	local COps = req("ServerScriptService/server/lune/modules/chairOps")
	local hid = sAdmin.hero.id
	local okOpen, whyOpen = ChairSim.open(COps.book, hid, sAdmin.scene, "chair_top200_throne", sAdmin.hero.x, sAdmin.hero.y, 1, 1e9) -- (싸운 지 5초가 지난 때)
	expect(okOpen and COps.book.chairs[hid] ~= nil, "(준비) 황금 만월 왕좌를 폈다: " .. tostring(whyOpen) .. " @ " .. tostring(sAdmin.scene))
	c.mount = "mount_deer_silver"
	r = handlers.Admin(pAdmin, "rankMounts", "take")
	expect(r and r.ok, "순위 선물 「빼기」")
	expect(not c.mounts.mount_deer_gold and not c.mounts.mount_deer_silver and not c.mounts.mount_deer_bronze, "셋 다 빠졌다")
	for k = 1, 3 do
		expect(not c.mounts[G3[k]] and not c.chairs[T3[k]], G3[k] .. " · " .. T3[k] .. ": 빠졌다")
	end
	expect(COps.book.chairs[hid] == nil, "펴 둔 왕좌는 접혔다")
	expect(c.mount == false or c.mount == nil, "고른 탈것이 순위 사슴이었으면 고르지 않은 것으로")
	expect(handlers.Admin(pAdmin, "rankMounts", "모름").ok == false, "모르는 일은 하지 않는다")
end
-- ---- 각성기 배우기(2026-11-15 사용자 "각성퀘스트를 어떻게 마친것으로하는데?") — 관리 창 「성장 → 각성기 → 퀘스트 끝내고 배우기」 ----
do
	local Aw = req("ReplicatedStorage/shared/lune/sim/awaken")
	local Quick = req("ReplicatedStorage/shared/lune/ui/quick")
	expect(ask("level", 30).ok, "(Lv.30에서 시작)")
	local id = Aw.idOf(h.class)
	h.quests[Aw.QUEST] = nil
	h.skills[id] = nil
	for _, slots in { h.slots, h.tslots } do
		local i = Quick.find(slots, id)
		if i then
			slots[i] = false
		end
	end
	table.clear(sent)
	local r = ask("awaken")
	expect(r and r.ok and typeof(r.msg) == "string" and string.find(r.msg, "계승의 시련", 1, true) ~= nil, "각성 퀘스트를 끝낸 것으로 했다고 알린다")
	expect(h.quests[Aw.QUEST] and h.quests[Aw.QUEST].done, "각성 퀘스트(계승의 시련)를 끝낸 것으로")
	local q = req("ReplicatedStorage/shared/lune/sim/quests").def(Aw.QUEST)
	expect(q.after and h.quests[q.after] and h.quests[q.after].done, "그 앞의 메인(끝 소절)도 끝낸 것으로")
	expect(h.level >= Aw.LV and h.job == 4, "레벨 150 · 4차로")
	eq(h.skills[id], 1, "각성기를 배웠다")
	expect(Quick.find(h.slots, id) ~= nil, "PC 퀵슬롯의 빈 칸에 놓였다")
	expect(Quick.find(h.tslots, id) ~= nil, "폰의 칸에도 놓였다")
	local selfSent = false
	for _, e in sent do
		if e.name == "Self" and e.player == pAdmin then
			selfSent = true
		end
	end
	expect(selfSent, "화면에 내 상태(칸)를 보낸다")
	local n = 0
	ask("awaken")
	for _, what in h.slots do
		if what == id then
			n += 1
		end
	end
	eq(n, 1, "또 눌러도 칸에 하나만")
end
-- ---- 「모든 계정」은 모든 계정을 쪽마다(2026-11-13 사용자 "관리 탭에서 모든계정 누르면 왜 모든계정이 안나오고 11명만나와?") ----
--  전에는 종합 30 넘는 계정만 순위판에 적고(record.board.min) 50줄만 읽었다 — 이제 모든 계정을 적고(min 0) · 쪽마다 12줄
do
	local MD = req("ReplicatedStorage/shared/lune/data/macro.generated")
	eq(MD.record.board.min, 0, "모든 계정을 적는다(종합 0점도)")
	rankDisk.macro = {}
	for i = 1, 30 do
		rankDisk.macro[tostring(900000 + i)] = i % 7 -- (0점인 계정도 있다)
		rankInfo["macro_" .. (900000 + i)] = { name = "계정" .. i, at = 1 }
	end
	local r1 = handlers.Admin(pAdmin, "macroTop", 1)
	expect(r1 and r1.ok, "모든 계정 1쪽")
	eq(r1.total, 30, "30명 모두(0점도)")
	eq(r1.pages, 3, "12명씩 3쪽")
	eq(#r1.top, 12, "1쪽에 12줄")
	expect(r1.top[1].score >= r1.top[12].score, "높은 차례")
	local r3 = handlers.Admin(pAdmin, "macroTop", 3)
	eq(#r3.top, 6, "3쪽에 6줄")
	eq(r3.top[1].i, 25, "3쪽의 첫 줄은 25번째")
	expect(string.find(r3.top[6].name, "계정", 1, true) ~= nil, "줄마다 이름")
	local zero = 0
	for _, r in r3.top do
		if r.score == 0 then
			zero += 1
		end
	end
	expect(zero > 0, "0점인 계정도 나온다")
	rankDisk.macro = {}
end
