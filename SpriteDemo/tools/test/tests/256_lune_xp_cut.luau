-- Lv.150 ~ 199 필요 경험치를 새로 짰다(2026-12-09 S691 사용자 "지금 150이후부터 200이 엄청 빡세 그냥 전체적으로 줄이고, 유저들의 획득한 경험치만큼 레벨보정,경험치 보정을 꼼꼼히 해라
--  그래서 200찍는데 한 3개월 걸리면되게 하지만 이전레벨보다 다음레벨이 레벨업이 쉬운 역전현상은 벌어져서는 안되는거고").
--  공방 jobs.js XP_TOP { first 1억 · ratio 1.138 · knee 178 · ratio2 1.068 } — Lv.177까지 1억 x 1.138^(L - 150) · Lv.178부터 앞 레벨 x 1.068 (같은 날 S689 · S690의 XP_CUT · XP_TAIL은 퍼블리시 전에 이것으로 바꿨다)
--  ★ 가진 경험치는 그대로(같은 날 사용자 "가지고있는경험치를 없애면 어떻게해" · "경험치도 자산") — 처음 판(37a8d15)이 줄여 둔 계정(evGift 표시 xpcut1209)은 한 번 되돌린다(Account.xpCutUndo)
--  보정(S690 "이미 176을 찍은사람은 보정이 안들어가면 …" → S691 Lv.150부터): Lv.151 ~ 199 캐릭터에 지나온 레벨(150 ~ 지금 - 1)마다 옛 필요량 - 새 필요량을 더 준다(Account.xpFix)
--   → Lv.150부터 번 경험치를 새 곡선으로 다시 센 레벨 · 남은 몫
--  ① 새 곡선 ② 역전 없음(필요 경험치 · 실제 시간) ③ 옛 저장 = 번 경험치를 새 곡선으로 다시 센 자리 ④ 사용자의 176 ⑤ 처음 판이 줄인 저장 · 두 번 하지 않는다 ⑥ 새 계정
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Account = req("ReplicatedStorage/shared/lune/sim/account")

-- 퍼블리시된 2026-12-09 전의 필요 경험치(Lv.150부터 1억 5,500만 x 1.149^(L - 150) · Lv.150 ~ 159는 x 0.85 — 그때의 config/numbers.luau와 같은 셈)
local function oldNeed(L: number): number
	if L < N.MAX_LEVEL then
		return N.xpNeed(L)
	end
	return math.floor(155000000 * 1.149 ^ (L - 150) * (if L < 160 then 0.85 else 1) + 0.5)
end

-- ① 새 곡선
do
	eq(N.xpNeed(149), 33297504, "Lv.149는 그대로(3,329만)")
	eq(oldNeed(150), 131750000, "옛 Lv.150 = 1억 3,175만(1억 5,500만 x 0.85)")
	eq(N.xpNeed(150), 100000000, "Lv.150 = 1억")
	for L = 150, 177 do
		eq(N.xpNeed(L), math.floor(1e8 * 1.138 ^ (L - 150) + 0.5), ("Lv.%d = 1억 x 1.138^%d"):format(L, L - 150))
	end
	for L = 178, 199 do
		eq(N.xpNeed(L), math.floor(N.xpNeed(177) * 1.068 ^ (L - 177) + 0.5), ("Lv.%d = Lv.177 x 1.068^%d"):format(L, L - 177))
	end
	for _, c in { { 160, 3.64 }, { 170, 13.27 }, { 180, 39.95 }, { 190, 77.14 }, { 199, 139.45 } } do
		expect(math.abs(N.xpNeed(c[1]) / 1e8 - c[2]) < 0.01, ("Lv.%d 약 %.2f억 — %.2f억"):format(c[1], c[2], N.xpNeed(c[1]) / 1e8))
	end
	eq(N.data.XP_TOP.knee, 178, "Lv.178부터 x1.068")
	for L = 150, 199 do
		expect(N.xpNeed(L) < oldNeed(L), ("Lv.%d: 그 전(%.2f억)보다 적다(%.2f억)"):format(L, oldNeed(L) / 1e8, N.xpNeed(L) / 1e8))
	end
end

-- ② 역전 없음: 한 레벨이 앞 레벨보다 크다(Lv.149 → 150 → … → 199) · 실제 한 레벨의 시간도 매 레벨 늘어난다
--  (실제 빠르기 = 공방 numbers.js XP_REAL — 한 시간에 6,970만 x 1.0655^(L - 150) · Lv.177부터 그대로)
do
	for L = N.MAX_LEVEL, N.LEVEL_CAP - 1 do
		expect(N.xpNeed(L) > N.xpNeed(L - 1), ("Lv.%d(%.2f억) > Lv.%d(%.2f억)"):format(L, N.xpNeed(L) / 1e8, L - 1, N.xpNeed(L - 1) / 1e8))
	end
	local function hours(L: number): number
		return N.xpNeed(L) / (6.97e7 * 1.0655 ^ (math.min(L, 177) - 150))
	end
	local sum = 0
	for L = N.MAX_LEVEL, N.LEVEL_CAP - 1 do
		sum += hours(L)
		if L > N.MAX_LEVEL then
			expect(hours(L) > hours(L - 1), ("실제 한 레벨: Lv.%d %.1f시간 > Lv.%d %.1f시간"):format(L, hours(L), L - 1, hours(L - 1)))
		end
	end
	expect(sum / 6 > 85 and sum / 6 < 95, ("Lv.150 → 200 = 하루 6시간 %.1f일(약 3개월)"):format(sum / 6))
end

-- 옛 저장을 만든다: 캐릭터마다 { 레벨, 그 레벨 옛 필요 경험치의 몫 }
local LEVELS = { { 120, 0.5 }, { 150, 0.9 }, { 155, 0.4 }, { 165, 0.4 }, { 176, 0.5 }, { 179, 0.3 }, { 185, 0.5 }, { 199, 0.25 }, { 200, 0 } }
local function oldXp(c)
	return if c[1] >= N.LEVEL_CAP then 0 else math.floor(oldNeed(c[1]) * c[2])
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

-- 지나온 레벨의 보정(옛 필요량 - 새 필요량 · Lv.150부터)
local function credit(L: number): number
	local c = 0
	for l = N.MAX_LEVEL, L - 1 do
		c += oldNeed(l) - N.xpNeed(l)
	end
	return c
end
-- Lv.150에서부터 번 경험치(옛 기준) → 새 곡선으로 다시 센 레벨 · 남은 몫
local function replay(L: number, xp: number): (number, number)
	local total = xp
	for l = N.MAX_LEVEL, L - 1 do
		total += oldNeed(l)
	end
	local nl = N.MAX_LEVEL
	while nl < N.LEVEL_CAP and total >= N.xpNeed(nl) do
		total -= N.xpNeed(nl)
		nl += 1
	end
	return nl, total
end

-- ③ 옛 저장(표시 없음): 보정을 더하고, 들어오면 새 곡선으로 다시 센 레벨
do
	local acct = Account.unpack(save())
	expect(acct ~= nil, "옛 저장을 읽는다")
	eq(#acct.chars, #LEVELS, "캐릭터를 다 읽었다")
	eq(acct.evGift[Account.XPBACK_ID], nil, "37a8d15를 거치지 않은 저장은 되돌릴 것도 없다")
	eq(acct.evGift[Account.XPFIX_ID], Account.XPCUT_YEAR, "보정했다는 표시")
	for i, c in LEVELS do
		local want = oldXp(c) + (if c[1] > N.MAX_LEVEL and c[1] < N.LEVEL_CAP then credit(c[1]) else 0)
		eq(acct.chars[i].hero.xp, want, ("Lv.%d: 가진 경험치 + 보정 %.1f억"):format(c[1], (want - oldXp(c)) / 1e8))
		expect(acct.chars[i].hero.xp >= oldXp(c), ("Lv.%d: 가진 경험치는 줄지 않는다"):format(c[1]))
	end
	for i, c in LEVELS do
		local h = Hero.unpack(acct.chars[i].id, acct.chars[i].hero)
		if c[1] >= N.MAX_LEVEL and c[1] < N.LEVEL_CAP then
			local L, left = replay(c[1], oldXp(c))
			eq(h.level, L, ("Lv.%d · %d%%였던 캐릭터 → 새 곡선으로 다시 세면 Lv.%d"):format(c[1], math.floor(c[2] * 100), L))
			expect(h.level >= c[1], ("Lv.%d: 레벨이 내려가지 않는다"):format(c[1]))
			if L < N.LEVEL_CAP then
				expect(math.abs(h.xp - left) <= 1, ("Lv.%d: 남은 경험치 %.1f억이 막대에(%.1f%%)"):format(L, left / 1e8, left / N.xpNeed(L) * 100))
			end
		else
			eq(h.level, c[1], ("Lv.%d는 레벨 그대로"):format(c[1]))
		end
	end
	local again = Account.unpack(Account.pack(acct))
	for i, c in acct.chars do
		eq(again.chars[i].hero.xp, c.hero.xp, ("다시 읽어도 보정은 한 번 — %s"):format(c.name))
	end
end

-- ④ 사용자의 예: 패치 전에 Lv.176을 찍은 사람(경험치 0) vs 패치 뒤에 Lv.176을 찍은 사람(경험치 0)
do
	local before = Account.new()
	local h = Hero.new(1, "riven")
	h.level, h.xp = 176, 0
	Account.add(before, "xpcold", "riven", Hero.pack(h), 0)
	local data = Account.pack(before)
	data.evGift = {} -- (패치 전의 저장)
	local a = Account.unpack(data)
	local ha = Hero.unpack(a.chars[1].id, a.chars[1].hero)
	local paidOld, paidNew = 0, 0
	for l = 150, 175 do
		paidOld += oldNeed(l)
		paidNew += N.xpNeed(l)
	end
	expect(paidOld > paidNew, ("150 → 176에 쓴 경험치: 패치 전 %.1f억 · 패치 뒤 %.1f억"):format(paidOld / 1e8, paidNew / 1e8))
	local after = Account.new()
	local hb0 = Hero.new(1, "riven")
	hb0.level, hb0.xp = 176, 0
	Account.add(after, "xpcnew176", "riven", Hero.pack(hb0), 0)
	local b = Account.unpack(Account.pack(after))
	local hb = Hero.unpack(b.chars[1].id, b.chars[1].hero)
	eq(hb.level, 176, "패치 뒤에 176을 찍은 사람은 176 · 보정 없음")
	eq(hb.xp, 0, "패치 뒤의 사람 경험치 0 그대로")
	local L = replay(176, 0)
	eq(ha.level, L, ("패치 전에 176을 찍은 사람 → Lv.%d(더 쓴 %.1f억을 새 곡선으로)"):format(L, (paidOld - paidNew) / 1e8))
	eq(ha.level, 180, "패치 전 Lv.176(0%) → Lv.180")
	expect(math.abs(ha.xp / N.xpNeed(180) * 100 - 85.7) < 0.1, ("Lv.180의 약 85.7%% — %.1f%%"):format(ha.xp / N.xpNeed(180) * 100))
	expect(ha.level > hb.level, ("패치 전 176(Lv.%d · %.1f억) > 패치 뒤 176(Lv.%d · 0)"):format(ha.level, ha.xp / 1e8, hb.level))
	-- 번 경험치가 같으면 같은 자리: 패치 전 사람이 Lv.150부터 번 것(paidOld)을 패치 뒤 사람이 새 곡선으로 벌면 같은 레벨 · 같은 남은 몫
	local hc0 = Hero.new(1, "riven")
	hc0.level, hc0.xp = 150, 0
	Hero.gainXp(hc0, paidOld)
	eq(hc0.level, ha.level, "같은 경험치를 패치 뒤에 번 사람과 같은 레벨")
	expect(math.abs(hc0.xp - ha.xp) <= 1, "같은 남은 경험치")
	-- 능력치 · 스킬 점수도 오른 레벨만큼(Hero.gainXp의 레벨업 그대로)
	local function pts(x)
		return x.ap + x.stats.str + x.stats.dex + x.stats.int + x.stats.luk + x.stats.hp
	end
	eq(pts(ha) - pts(hb), N.apAt(180) - N.apAt(176), "올라간 네 레벨만큼 능력치 점수를 더 받았다(176 → 180)")
end

-- ⑤ 처음 판(37a8d15)이 줄인 저장: 되돌린 뒤 보정 · 다시 읽어도 · 옛 서버를 거쳐도 한 번
do
	local data = save({ [Account.XPCUT_ID] = Account.XPCUT_YEAR })
	for _, raw in data.chars do -- (그 판이 한 일: Lv.170 ~ 199의 경험치 x 몫)
		local h = raw.hero
		if h.level >= 170 and h.level < N.LEVEL_CAP then
			h.xp = math.floor(h.xp * Account.xpCutOld(h.level))
		end
	end
	local acct = Account.unpack(data)
	eq(acct.evGift[Account.XPBACK_ID], Account.XPCUT_YEAR, "되돌렸다는 표시")
	for i, c in LEVELS do
		local want = oldXp(c) + (if c[1] > N.MAX_LEVEL and c[1] < N.LEVEL_CAP then credit(c[1]) else 0)
		expect(math.abs(acct.chars[i].hero.xp - want) <= 2, ("Lv.%d: 줄었던 경험치가 돌아오고 보정까지(%d → %d)"):format(c[1], want, acct.chars[i].hero.xp))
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
	eq(kept[Account.XPFIX_ID], Account.XPCUT_YEAR, "옛 서버의 거르기를 지나도 보정 표시가 남는다")
	packed.evGift = kept
	local third = Account.unpack(packed)
	for i, c in acct.chars do
		eq(third.chars[i].hero.xp, c.hero.xp, ("옛 서버를 거친 저장도 그대로 — %s"):format(c.name))
	end
end

-- ⑥ 새 계정: 처음부터 보정 표시 · 경험치 그대로
do
	local acct = Account.new()
	eq(acct.evGift[Account.XPFIX_ID], Account.XPCUT_YEAR, "새 계정은 처음부터 보정 표시(새 곡선으로만 올린다)")
	local h = Hero.new(1, "riven")
	h.level, h.xp = 185, 12345678
	Account.add(acct, "xpcnew", "riven", Hero.pack(h), 0)
	local back = Account.unpack(Account.pack(acct))
	eq(back.chars[1].hero.xp, 12345678, "새 계정의 Lv.185 경험치 그대로")
	eq(Account.xpCutUndo(back), 0, "되돌릴 것이 없다")
	eq(Account.xpFix(back), 0, "보정할 것이 없다")
end
