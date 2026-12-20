-- Lv.150 ~ 199 필요 경험치를 새로 짰다(2026-12-09 S691 사용자 "지금 150이후부터 200이 엄청 빡세 그냥 전체적으로 줄이고, 유저들의 획득한 경험치만큼 레벨보정,경험치 보정을 꼼꼼히 해라
--  그래서 200찍는데 한 3개월 걸리면되게 하지만 이전레벨보다 다음레벨이 레벨업이 쉬운 역전현상은 벌어져서는 안되는거고").
--  공방 jobs.js XP_TOP { first 1억 · ratio 1.138 · knee 178 · ratio2 1.068 } — Lv.177까지 1억 x 1.138^(L - 150) · Lv.178부터 앞 레벨 x 1.068 (같은 날 S689 · S690의 XP_CUT · XP_TAIL은 퍼블리시 전에 이것으로 바꿨다)
--  ★ 가진 경험치는 그대로(같은 날 사용자 "가지고있는경험치를 없애면 어떻게해" · "경험치도 자산") — 처음 판(37a8d15)이 줄여 둔 계정(evGift 표시 xpcut1209)은 한 번 되돌린다(Account.xpCutUndo)
--  보정(S690 "이미 176을 찍은사람은 보정이 안들어가면 …" → S691 Lv.150부터): Lv.151 ~ 199 캐릭터에 지나온 레벨(150 ~ 지금 - 1)마다 옛 필요량 - 새 필요량을 더 준다(Account.xpFix)
--   → Lv.150부터 번 경험치를 새 곡선으로 다시 센 레벨 · 남은 몫
--  ★ S692(같은 날 사용자 "정확히해야지"): 지나온 레벨마다 「그 레벨을 지난 때의 값」(곡선이 바뀐 네 때 A ~ E — Account.xpNeedEra)으로 센다. 그때의 레벨은 서버가 저장본에서 읽는다(Account.xpHist).
--   읽지 못하면 { fallback = true } = 모두 E(12-01 뒤의 값 — ③ ~ ⑥은 이것으로 본다) · hist 없이 읽은 계정(선물 · 관리 창)은 보정도 표시도 하지 않는다.
--  ① 새 곡선 ② 역전 없음(필요 경험치 · 실제 시간) ③ 옛 저장 = 번 경험치를 새 곡선으로 다시 센 자리 ④ 사용자의 176 ⑤ 처음 판이 줄인 저장 · 두 번 하지 않는다 ⑥ 새 계정
--  ⑦ 그때의 값 ⑧ 저장본에서 레벨 모으기 ⑨ 그때 값이 새 값보다 싸면 지금 그대로(줄이지 않는다) ⑩ hist 없이 읽으면 하지 않는다
local N = req("ReplicatedStorage/shared/lune/config/numbers")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Account = req("ReplicatedStorage/shared/lune/sim/account")
local FALLBACK = { fallback = true } -- (저장본을 읽지 못했을 때 — 모두 E)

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
	for L = 178, 194 do
		eq(N.xpNeed(L), math.floor(N.xpNeed(177) * 1.068 ^ (L - 177) + 0.5), ("Lv.%d = Lv.177 x 1.068^%d"):format(L, L - 177))
	end
	-- Lv.195부터 앞 레벨 x 1.01(2026-12-21 S819 사용자 "195~200 구간 좀 완화하고" — 그 전: 195 107.2 · 196 114.5 · 197 122.3 · 198 130.6 · 199 139.4억)
	for L = 195, 199 do
		eq(N.xpNeed(L), math.floor(N.xpNeed(194) * 1.01 ^ (L - 194) + 0.5), ("Lv.%d = Lv.194 x 1.01^%d"):format(L, L - 194))
		eq(Account.xpNeed1209(L), math.floor(N.xpNeed(177) * 1.068 ^ (L - 177) + 0.5), ("Lv.%d의 그 전 값(12-09 ~ 12-21)"):format(L))
		expect(N.xpNeed(L) < Account.xpNeed1209(L), ("Lv.%d: 그 전(%.1f억)보다 적다(%.1f억)"):format(L, Account.xpNeed1209(L) / 1e8, N.xpNeed(L) / 1e8))
	end
	eq(Account.xpNeed1209(194), N.xpNeed(194), "Lv.194까지는 그 전과 같다")
	eq(N.data.XP_TOP.knee2, 195, "Lv.195부터 x1.01")
	for _, c in { { 160, 3.64 }, { 170, 13.27 }, { 180, 39.95 }, { 190, 77.14 }, { 194, 100.36 }, { 195, 101.37 }, { 199, 105.48 } } do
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
	local acct = Account.unpack(save(), FALLBACK)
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
	local again = Account.unpack(Account.pack(acct), FALLBACK)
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
	local a = Account.unpack(data, FALLBACK)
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
	local acct = Account.unpack(data, FALLBACK)
	eq(acct.evGift[Account.XPBACK_ID], Account.XPCUT_YEAR, "되돌렸다는 표시")
	for i, c in LEVELS do
		local want = oldXp(c) + (if c[1] > N.MAX_LEVEL and c[1] < N.LEVEL_CAP then credit(c[1]) else 0)
		expect(math.abs(acct.chars[i].hero.xp - want) <= 2, ("Lv.%d: 줄었던 경험치가 돌아오고 보정까지(%d → %d)"):format(c[1], want, acct.chars[i].hero.xp))
	end
	local again = Account.unpack(Account.pack(acct), FALLBACK)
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
	local third = Account.unpack(packed, FALLBACK)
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
	eq(Account.xpFix(back, FALLBACK), 0, "보정할 것이 없다")
end

-- ⑦ 그때의 값(공지 원문의 다섯 때 — 그때의 config/numbers.luau와 같은 셈)
do
	eq(Account.xpNeedEra(1, 150), 100000000, "A(11-11 20:21 ~ 23:41) Lv.150 = 1억")
	eq(Account.xpNeedEra(2, 150), 155000000, "B(~ 11-27 04:14) Lv.150 = 1억 5,500만")
	eq(Account.xpNeedEra(3, 150), 131750000, "C(~ 11-28 00:30) Lv.150 = 1억 5,500만 x 0.85")
	eq(Account.xpNeedEra(3, 160), Account.xpNeedEra(2, 160), "C의 Lv.160은 B와 같다(15%는 159까지)")
	eq(Account.xpNeedEra(4, 165), math.floor(155000000 * 1.136 ^ 15 + 0.5), "D(~ 12-01 23:03) Lv.165 = 1억 5,500만 x 1.136^15")
	eq(Account.xpNeedEra(5, 175), Account.xpNeedBefore(175), "E = 12-01 뒤의 값")
	for i = 2, 4 do
		expect(Account.XP_ERA_AT[i] > Account.XP_ERA_AT[i - 1], "때의 차례")
	end
	eq(Account.XP_READ_AT[1], Account.XP_ERA_AT[1] - 3600, "값이 오른 때는 한 시간 앞의 판을 읽는다")
	eq(Account.XP_READ_AT[2], Account.XP_ERA_AT[2], "값이 내린 때(15%)는 그때의 판")
	-- 캐릭터: 11-11 23:41에 152 · 11-27 04:14에 163 · 11-28 00:30에 166 · 12-01 23:03에 171 → 지금 176
	local at = { 152, 163, 166, 171 }
	local paid, want = 0, 0
	for l = 150, 175 do
		local era = if l < 152 then 1 elseif l < 163 then 2 elseif l < 166 then 3 elseif l < 171 then 4 else 5
		paid += Account.xpNeedEra(era, l)
		want += Account.xpNeedEra(era, l) - N.xpNeed(l)
	end
	eq(Account.xpCredit(176, at), want, ("176: 레벨마다 그때 낸 값 - 새 값 = %.1f억"):format(want / 1e8))
	local eAll = Account.xpCredit(176, nil)
	expect(Account.xpCredit(176, at) < eAll, ("그때의 값으로 세면 모두 12-01 뒤의 값으로 센 것(%.1f억)보다 적다(%.1f억)"):format(eAll / 1e8, want / 1e8))
	-- 들어오면: 150부터 그때 낸 값의 합(paid)을 새 곡선으로 번 사람과 같은 자리
	local acct = Account.new()
	local h = Hero.new(1, "riven")
	h.level, h.xp = 176, 0
	Account.add(acct, "xpcera", "riven", Hero.pack(h), 0)
	local data = Account.pack(acct)
	data.evGift = {}
	local id = data.chars[1].id
	local hist = { lv = { { [id] = 152 }, { [id] = 163 }, { [id] = 166 }, { [id] = 171 } } }
	local a = Account.unpack(data, hist)
	eq(a.evGift[Account.XPFIX_ID], Account.XPCUT_YEAR, "보정 표시")
	eq(a.xpFixRows and a.xpFixRows[1].add, want, "기록: 더한 경험치")
	eq(a.xpFixRows[1].lv, 176, "기록: 보정 전 레벨")
	eq(a.xpFixRows[1].at[2], 163, "기록: 네 때의 레벨")
	eq(Account.pack(a).xpFixRows, nil, "기록은 계정에 저장하지 않는다(서버가 세계 기록에 옮긴다)")
	local ha = Hero.unpack(a.chars[1].id, a.chars[1].hero)
	local hc = Hero.new(1, "riven")
	hc.level, hc.xp = 150, 0
	Hero.gainXp(hc, paid)
	eq(ha.level, hc.level, ("그때 낸 %.1f억을 새 곡선으로 → Lv.%d"):format(paid / 1e8, hc.level))
	expect(math.abs(ha.xp - hc.xp) <= 1, ("같은 남은 몫(%.1f%%)"):format(ha.xp / N.xpNeed(ha.level) * 100))
	expect(ha.level >= 176, "176보다 내려가지 않는다")
end

-- ⑧ 저장본에서 레벨 모으기(Account.xpHist) · 보정할 계정인가(Account.xpFixNeeded)
do
	local reads = {}
	local function fake(at: number)
		table.insert(reads, at)
		if at == Account.XP_READ_AT[1] then
			return true, nil -- 그때 계정이 없었다
		end
		return true, { chars = { { id = 1, hero = { level = 150 + #reads } }, { id = 2, hero = { level = 120 } }, { id = "x", hero = {} } } }
	end
	local hist = Account.xpHist(fake)
	eq(#reads, 4, "네 때를 읽는다")
	eq(reads[3], Account.XP_READ_AT[3], "읽는 때의 차례")
	eq(next(hist.lv[1]), nil, "그때 없던 계정 = 빈 칸")
	eq(hist.lv[2][1], 152, "캐릭터 1의 둘째 때 레벨")
	eq(hist.lv[4][2], 120, "캐릭터 2")
	local bad = Account.xpHist(function(at: number)
		if at == Account.XP_READ_AT[2] then
			return false, nil
		end
		return true, nil
	end)
	eq(bad.fallback, true, "하나라도 읽지 못하면 넉넉한 쪽(모두 E)")
	-- 빈 칸(그때 없던 캐릭터) = 그 뒤에 지난 레벨 → 뒤의 때의 값
	eq(Account.xpCredit(160, { 0, 0, 0, 0 }), Account.xpCredit(160, nil), "네 때 모두 없으면 모두 E")
	local d = save()
	expect(Account.xpFixNeeded(d), "Lv.151 ~ 199가 있고 표시가 없으면 읽는다")
	d.evGift = { [Account.XPFIX_ID] = Account.XPCUT_YEAR }
	expect(not Account.xpFixNeeded(d), "표시가 있으면 읽지 않는다")
	local low = Account.new()
	local hl = Hero.new(1, "riven")
	hl.level = 150
	Account.add(low, "xpclow", "riven", Hero.pack(hl), 0)
	local dl = Account.pack(low)
	dl.evGift = {}
	expect(not Account.xpFixNeeded(dl), "Lv.150까지만 있으면 읽지 않는다")
end

-- ⑨ 그때 값이 새 값보다 쌌으면(A — 1억 x 1.122) 다시 센 것이 지금보다 낮다 → 지금 그대로(줄이지 않는다)
do
	local acct = Account.new()
	local h = Hero.new(1, "riven")
	h.level, h.xp = 170, 12345
	Account.add(acct, "xpccheap", "riven", Hero.pack(h), 0)
	local data = Account.pack(acct)
	data.evGift = {}
	local id = data.chars[1].id
	local paid, newSum = 0, 0
	for l = 150, 169 do
		paid += Account.xpNeedEra(1, l)
		newSum += N.xpNeed(l)
	end
	expect(paid < newSum, ("A로 낸 %.1f억 < 새 곡선 150 → 170 %.1f억"):format(paid / 1e8, newSum / 1e8))
	eq(Account.xpCredit(170, { 170, 170, 170, 170 }), 0, "보정 0(빼지 않는다)")
	local a = Account.unpack(data, { lv = { { [id] = 170 }, { [id] = 170 }, { [id] = 170 }, { [id] = 170 } } })
	local ha = Hero.unpack(a.chars[1].id, a.chars[1].hero)
	eq(ha.level, 170, "Lv.170 그대로")
	eq(ha.xp, 12345, "경험치 그대로")
end

-- ⑩ hist 없이 읽은 계정(선물 · 관리 창이 저장된 계정을 읽을 때): 보정도 표시도 하지 않는다 — 그 사람이 들어올 때 한 번
do
	local a = Account.unpack(save())
	eq(a.evGift[Account.XPFIX_ID], nil, "표시 없음")
	for i, c in LEVELS do
		eq(a.chars[i].hero.xp, oldXp(c), ("Lv.%d 경험치 그대로"):format(c[1]))
	end
	local b = Account.unpack(Account.pack(a), FALLBACK)
	eq(b.evGift[Account.XPFIX_ID], Account.XPCUT_YEAR, "그 뒤 들어올 때 보정")
end

-- ⑪ Lv.195 ~ 199를 한 번 더 줄인 몫(2026-12-21 S819 — Account.xpFix195): 150 보정을 전에 이미 한 계정의 Lv.196 ~ 199 캐릭터에 지나온 레벨(195 ~)의 「그 전 값 - 새 값」
do
	local function make(levels, marks)
		local acct = Account.new()
		for i, c in levels do
			local h = Hero.new(i, "riven")
			h.level, h.xp = c[1], c[2]
			Account.add(acct, "xp195_" .. i, "riven", Hero.pack(h), 0)
		end
		local data = Account.pack(acct)
		data.evGift = marks
		return data
	end
	local function diff(from: number, to: number): number
		local d = 0
		for L = from, to do
			d += Account.xpNeed1209(L) - N.xpNeed(L)
		end
		return d
	end
	eq(Account.xpCredit195(195), 0, "Lv.195는 아직 195를 지나지 않았다 — 0")
	eq(Account.xpCredit195(196), diff(195, 195), ("Lv.196: Lv.195 하나의 차이 %.2f억"):format(diff(195, 195) / 1e8))
	eq(Account.xpCredit195(199), diff(195, 198), ("Lv.199: 195 ~ 198의 차이 %.2f억"):format(diff(195, 198) / 1e8))
	expect(math.abs(diff(195, 199) / 1e8 - 96.8) < 0.1, ("다섯 레벨의 차이 %.1f억(614.0 → 517.2억)"):format(diff(195, 199) / 1e8))
	-- 새 계정: 처음부터 표시
	eq(Account.new().evGift[Account.XPFIX195_ID], Account.XPCUT_YEAR, "새 계정은 처음부터 195 표시")
	-- 150 보정을 이미 한 계정: 190(그대로) · 195(그대로 — 막대만 오른다) · 197 · 199 · 200(그대로)
	local LV = { { 190, 111 }, { 195, 5000000000 }, { 197, 222 }, { 199, 10300000000 }, { 200, 0 } }
	local data = make(LV, { [Account.XPFIX_ID] = Account.XPCUT_YEAR })
	local a = Account.unpack(data, {})
	eq(a.evGift[Account.XPFIX195_ID], Account.XPCUT_YEAR, "195 표시")
	eq(a.chars[1].hero.xp, 111, "Lv.190 경험치 그대로")
	eq(a.chars[2].hero.xp, 5000000000, "Lv.195 가진 경험치 그대로(필요량만 107.2 → 101.4억)")
	eq(a.chars[3].hero.xp, 222 + diff(195, 196), ("Lv.197: +%.2f억"):format(diff(195, 196) / 1e8))
	eq(a.chars[4].hero.xp, 10300000000 + diff(195, 198), ("Lv.199: +%.2f억"):format(diff(195, 198) / 1e8))
	eq(a.chars[5].hero.xp, 0, "Lv.200은 그대로")
	-- Lv.199에 103억을 가진 캐릭터: 차이를 받아 새 필요량(105.5억)을 넘으니 들어올 때 Lv.200
	local h199 = Hero.unpack(a.chars[4].id, a.chars[4].hero)
	eq(h199.level, 200, "Lv.199 103억 + 차이 → Lv.200")
	local h197 = Hero.unpack(a.chars[3].id, a.chars[3].hero)
	eq(h197.level, 197, "Lv.197은 그대로 197(막대만 오른다)")
	-- 기록 줄(fix = 195)
	local rows = 0
	for _, r in a.xpFixRows or {} do
		if r.fix == 195 then
			rows += 1
		end
	end
	eq(rows, 2, "rows: the two characters at Lv.196-199 (197 and 199)")
	-- 두 번 주지 않는다
	local again = Account.unpack(Account.pack(a), {})
	eq(again.chars[3].hero.xp, 222 + diff(195, 196), "다시 들어와도 한 번만")
	-- 들어올 때가 아닌 읽기(hist 없음): 하지 않는다 · 표시도 없다
	local quiet = Account.unpack(make(LV, { [Account.XPFIX_ID] = Account.XPCUT_YEAR }))
	eq(quiet.evGift[Account.XPFIX195_ID], nil, "hist 없이 읽으면 195 표시 없음")
	eq(quiet.chars[3].hero.xp, 222, "hist 없이 읽으면 그대로")
	-- 150 보정을 이번에 처음 하는 계정: 그 보정이 새 곡선으로 센다 → 195의 차이를 또 주지 않는다(표시만)
	local fresh = Account.unpack(make({ { 197, 222 } }, {}), FALLBACK)
	eq(fresh.evGift[Account.XPFIX_ID], Account.XPCUT_YEAR, "150 보정 표시")
	eq(fresh.evGift[Account.XPFIX195_ID], Account.XPCUT_YEAR, "195 표시도 함께")
	eq(fresh.chars[1].hero.xp, 222 + Account.xpCredit(197, nil), "150 보정 한 번만(새 곡선과의 차이 — 195의 몫이 이미 들어 있다)")
	-- 보정할 캐릭터가 없는 옛 계정이 들어올 때(빈 표): 두 표시가 남는다 → 뒤에 Lv.151을 넘겨도 「옛 값으로 지났다」고 세지 않는다
	local low = Account.unpack(make({ { 150, 99 } }, {}), {})
	expect(low.evGift[Account.XPFIX_ID] == Account.XPCUT_YEAR and low.evGift[Account.XPFIX195_ID] == Account.XPCUT_YEAR, "Lv.150 계정: 들어올 때 두 표시")
	eq(low.chars[1].hero.xp, 99, "경험치 그대로")
end
