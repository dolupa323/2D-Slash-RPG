-- Lv.170 ~ 199 필요 경험치 줄임(2026-12-09 S689 사용자 "170~200 구간 경험치좀 줄이고 적용되면서 비율로 원래 가지고있던 경험치 다 비율맞춰서 적용해주고").
--  공방 numbers.js XP_CUT: 170 ~ 179 x 0.9 · 180 ~ 189 x 0.85 · 190 ~ 199 x 0.8 · 저장된 경험치 = 계정을 읽을 때 한 번 같은 몫(sim/account.luau Account.xpCutFix)
--  ① 몫 ② 한 레벨이 앞 레벨보다 크다 ③ 옛 저장의 경험치가 그 레벨의 같은 %로 ④ 두 번 줄지 않는다(다시 읽기 · 옛 서버가 적은 저장) ⑤ 새 계정은 줄이지 않는다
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

-- 옛 저장(표시 없음)을 만든다: 캐릭터마다 { 레벨, 그 레벨 옛 필요 경험치의 몫 }
local LEVELS = { { 165, 0.4 }, { 170, 0.4 }, { 175, 0.73 }, { 185, 0.5 }, { 195, 0.99 }, { 199, 0.25 }, { 200, 0 } }
local function oldSave()
	local acct = Account.new()
	acct.bm.slots = 4
	for i, c in LEVELS do
		local h = Hero.new(1, "riven")
		h.level = c[1]
		h.xp = math.floor(oldNeed(c[1]) * c[2])
		Account.add(acct, "xpc" .. i, "riven", Hero.pack(h), 0)
	end
	local data = Account.pack(acct)
	data.evGift = {} -- 퍼블리시 전의 저장(표시가 없다)
	return data
end

-- ③ 옛 저장의 경험치가 그 레벨의 같은 %로
local fixed
do
	local data = oldSave()
	eq(#data.chars, #LEVELS, "옛 저장의 캐릭터 일곱")
	local acct = Account.unpack(data)
	expect(acct ~= nil, "옛 저장을 읽는다")
	eq(acct.evGift[Account.XPCUT_ID], Account.XPCUT_YEAR, "읽으면 표시가 생긴다")
	for i, c in LEVELS do
		local h = Hero.unpack(acct.chars[i].id, acct.chars[i].hero)
		eq(h.level, c[1], ("Lv.%d 그대로"):format(c[1]))
		if c[1] >= 170 and c[1] < N.LEVEL_CAP then
			local was = math.floor(oldNeed(c[1]) * c[2]) / oldNeed(c[1])
			local now = h.xp / N.xpNeed(c[1])
			expect(math.abs(now - was) < 1e-6, ("Lv.%d: 그 레벨의 %.4f%% → %.4f%%(같다)"):format(c[1], was * 100, now * 100))
			expect(h.xp < N.xpNeed(c[1]), ("Lv.%d: 줄인 뒤에도 다음 레벨 아래"):format(c[1]))
		elseif c[1] < 170 then
			eq(h.xp, math.floor(oldNeed(c[1]) * c[2]), ("Lv.%d는 경험치 그대로"):format(c[1]))
		end
	end
	fixed = acct
end

-- ④ 두 번 줄지 않는다
do
	local again = Account.unpack(Account.pack(fixed))
	for i, c in fixed.chars do
		eq(again.chars[i].hero.xp, c.hero.xp, ("다시 읽어도 그대로 — %s"):format(c.name))
	end
	-- 옛 서버(이 셈을 모르는 코드)가 다시 적은 저장: 표시는 접속 선물 칸이라 그대로 남는다 → 줄지 않는다
	local data = Account.pack(fixed)
	local oldServer = { evGift = {} }
	for id, y in data.evGift do
		if typeof(id) == "string" and #id <= 20 and y == math.floor(y) and y >= 2000 and y <= 3000 then
			oldServer.evGift[id] = y -- (옛 Account.unpack의 evGift 거르기와 같은 셈)
		end
	end
	eq(oldServer.evGift[Account.XPCUT_ID], Account.XPCUT_YEAR, "옛 서버의 거르기를 지나도 표시가 남는다(20자 안 · 해)")
	data.evGift = oldServer.evGift
	local third = Account.unpack(data)
	for i, c in fixed.chars do
		eq(third.chars[i].hero.xp, c.hero.xp, ("옛 서버를 거친 저장도 그대로 — %s"):format(c.name))
	end
end

-- ⑤ 새 계정은 처음부터 표시를 가진다(새 곡선으로 쌓은 경험치를 줄이지 않는다)
do
	local acct = Account.new()
	eq(acct.evGift[Account.XPCUT_ID], Account.XPCUT_YEAR, "새 계정의 표시")
	local h = Hero.new(1, "riven")
	h.level, h.xp = 185, 12345678
	Account.add(acct, "xpcnew", "riven", Hero.pack(h), 0)
	local back = Account.unpack(Account.pack(acct))
	eq(back.chars[1].hero.xp, 12345678, "새 계정의 Lv.185 경험치 그대로")
	eq(Account.xpCutFix(back), 0, "이미 한 계정은 다시 하지 않는다")
end
