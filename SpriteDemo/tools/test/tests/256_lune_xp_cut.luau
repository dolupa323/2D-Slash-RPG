-- Lv.170 ~ 199 필요 경험치 줄임(2026-12-09 S689 사용자 "170~200 구간 경험치좀 줄이고 적용되면서 비율로 원래 가지고있던 경험치 다 비율맞춰서 적용해주고").
--  공방 numbers.js XP_CUT: 170 ~ 179 x 0.9 · 180 ~ 189 x 0.85 · 190 ~ 199 x 0.8
--  ★ 가진 경험치는 그대로(같은 날 사용자 "가지고있는경험치를 없애면 어떻게해") — 필요한 양만 줄어 막대가 올라가고, 넘치면 들어올 때 레벨이 오른다.
--    처음 판(37a8d15)이 줄여 둔 계정(evGift 표시 xpcut1209)은 한 번 되돌린다(sim/account.luau Account.xpCutUndo)
--  ① 몫 ② 한 레벨이 앞 레벨보다 크다 ③ 옛 저장의 경험치는 숫자 그대로(막대가 오른다 · 넘치면 레벨업) ④ 처음 판이 줄인 저장은 되돌린다 · 두 번 되돌리지 않는다 ⑤ 새 계정
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Account = req("ReplicatedStorage/shared/lune/sim/account")

-- 그 전의 필요 경험치(Lv.150부터 = XP_TOP의 곡선 x 1 — 2026-12-09 전의 XP_CUT은 Lv.160부터 1)
local function oldNeed(L: number): number
	return math.floor(N.XP_TOP.first * N.XP_TOP.ratio ^ (L - N.MAX_LEVEL) + 0.5)
end

-- ① 몫
do
	for _, c in { { 159, 0.85 }, { 160, 1 }, { 169, 1 }, { 170, 0.9 }, { 179, 0.9 }, { 180, 0.85 }, { 189, 0.85 }, { 190, 0.8 }, { 199, 0.8 } } do
		eq(N.xpCut(c[1]), c[2], ("Lv.%d의 몫 %s"):format(c[1], tostring(c[2])))
	end
	for L = 170, 199 do
		local want = math.floor(oldNeed(L) * N.xpCut(L) + 0.5)
		expect(math.abs(N.xpNeed(L) - want) <= 1, ("Lv.%d 필요 경험치 = 그 전 x %s"):format(L, tostring(N.xpCut(L))))
	end
	eq(N.xpNeed(169), oldNeed(169), "Lv.169는 그대로")
end

-- ② 한 레벨이 앞 레벨보다 크다(Lv.150 ~ 199)
do
	for L = N.MAX_LEVEL + 1, N.LEVEL_CAP - 1 do
		expect(N.xpNeed(L) > N.xpNeed(L - 1), ("Lv.%d > Lv.%d"):format(L, L - 1))
	end
end

-- 옛 저장을 만든다: 캐릭터마다 { 레벨, 그 레벨 옛 필요 경험치의 몫 }
local LEVELS = { { 165, 0.4 }, { 170, 0.4 }, { 175, 0.73 }, { 185, 0.5 }, { 195, 0.99 }, { 199, 0.25 }, { 200, 0 } }
local function oldXp(c)
	return math.floor(oldNeed(c[1]) * c[2])
end
local function save(marks)
	local acct = Account.new()
	acct.bm.slots = 4
	for i, c in LEVELS do
		local h = Hero.new(1, "riven")
		h.level = c[1]
		h.xp = oldXp(c)
		Account.add(acct, "xpc" .. i, "riven", Hero.pack(h), 0)
	end
	local data = Account.pack(acct)
	data.evGift = marks or {}
	return data
end

-- ③ 옛 저장(표시 없음): 경험치 숫자 그대로 · 막대는 오른다 · 넘친 몫은 레벨
do
	local acct = Account.unpack(save())
	expect(acct ~= nil, "옛 저장을 읽는다")
	eq(acct.evGift[Account.XPBACK_ID], nil, "표시가 없는 저장은 되돌릴 것도 없다")
	for i, c in LEVELS do
		eq(acct.chars[i].hero.xp, oldXp(c), ("Lv.%d: 가진 경험치 숫자 그대로"):format(c[1]))
	end
	-- Lv.175 · 73%: 숫자는 그대로 → 막대 73% / 0.9 = 81%
	local h175 = Hero.unpack(acct.chars[3].id, acct.chars[3].hero)
	eq(h175.level, 175, "Lv.175 그대로")
	expect(math.abs(h175.xp / N.xpNeed(175) - oldXp(LEVELS[3]) / (oldNeed(175) * 0.9)) < 1e-6, ("Lv.175: 막대 73%% → %.1f%%"):format(h175.xp / N.xpNeed(175) * 100))
	-- Lv.195 · 99%: 새 필요(x 0.8)를 넘는다 → 들어올 때 Lv.196, 넘친 몫이 남는다
	local h195 = Hero.unpack(acct.chars[5].id, acct.chars[5].hero)
	eq(h195.level, 196, "Lv.195 · 99%였던 캐릭터는 들어올 때 Lv.196")
	eq(h195.xp, oldXp(LEVELS[5]) - N.xpNeed(195), "넘친 경험치가 Lv.196에 남는다")
end

-- ④ 처음 판(37a8d15)이 줄인 저장: 되돌린다 · 다시 읽어도 · 옛 서버를 거쳐도 두 번 되돌리지 않는다
do
	local data = save({ [Account.XPCUT_ID] = Account.XPCUT_YEAR })
	for _, raw in data.chars do -- (그 판이 한 일: Lv.170 ~ 199의 경험치 x 몫)
		local h = raw.hero
		if h.level >= 170 and h.level < N.LEVEL_CAP then
			h.xp = math.floor(h.xp * N.xpCut(h.level))
		end
	end
	local acct = Account.unpack(data)
	eq(acct.evGift[Account.XPBACK_ID], Account.XPCUT_YEAR, "되돌렸다는 표시")
	for i, c in LEVELS do
		expect(math.abs(acct.chars[i].hero.xp - oldXp(c)) <= 2, ("Lv.%d: 줄었던 경험치가 돌아왔다(%d → %d)"):format(c[1], oldXp(c), acct.chars[i].hero.xp))
	end
	local again = Account.unpack(Account.pack(acct))
	for i, c in acct.chars do
		eq(again.chars[i].hero.xp, c.hero.xp, ("다시 읽어도 그대로 — %s"):format(c.name))
	end
	-- 옛 서버(이 셈을 모르는 코드)가 다시 적은 저장: 표시는 접속 선물 칸이라 남는다(20자 안 · 해)
	local packed = Account.pack(acct)
	local kept = {}
	for id, y in packed.evGift do
		if typeof(id) == "string" and #id <= 20 and y == math.floor(y) and y >= 2000 and y <= 3000 then
			kept[id] = y -- (옛 Account.unpack의 evGift 거르기와 같은 셈)
		end
	end
	eq(kept[Account.XPBACK_ID], Account.XPCUT_YEAR, "옛 서버의 거르기를 지나도 되돌린 표시가 남는다")
	packed.evGift = kept
	local third = Account.unpack(packed)
	for i, c in acct.chars do
		eq(third.chars[i].hero.xp, c.hero.xp, ("옛 서버를 거친 저장도 그대로 — %s"):format(c.name))
	end
end

-- ⑤ 새 계정: 표시가 없고 경험치는 그대로
do
	local acct = Account.new()
	eq(next(acct.evGift), nil, "새 계정의 접속 선물 칸은 비어 있다")
	local h = Hero.new(1, "riven")
	h.level, h.xp = 185, 12345678
	Account.add(acct, "xpcnew", "riven", Hero.pack(h), 0)
	local back = Account.unpack(Account.pack(acct))
	eq(back.chars[1].hero.xp, 12345678, "새 계정의 Lv.185 경험치 그대로")
	eq(Account.xpCutUndo(back), 0, "되돌릴 것이 없다")
end
