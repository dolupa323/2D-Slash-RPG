-- 「달의 계승자」 — 룬 · 별똥별 조각(2026-11-07 사용자: "메이플 룬을 답습해서 만들자 미끼두는 방식도 채용하자 누가봐도 먹어야되게 보이는 별똥별 조각이 떨어지고
--  그걸 안먹는 걸 로그나 정보로 수집해서 매크로 위험수치를 판단할수있게") — shared/lune/sim/rune.luau · 설계 공방 js/lune/design/rune.js
local Rune = req("ReplicatedStorage/shared/lune/sim/rune")
local Macro = req("ReplicatedStorage/shared/lune/sim/macro")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local R, B = Rune.DATA.rune, Rune.DATA.bait

-- ① 설계의 숫자(메이플과 같은 것: 15분 · 넷 · 3초 · +100% 3분 · 50/70/90/100%)
--  2026-11-16(사용자: "룬 관련 모든 문제를 확인하고 정상화 시켜야해"): 룬은 사람마다 자기 룬 — 맵의 룬(appear) · 가호(guard)의 숫자는 없다
eq(R.own, 900, "내 룬은 룬을 푼 뒤 15분 사냥하면 나온다")
expect(R.appear == nil and R.guard == nil, "맵의 룬 · 가호의 숫자는 없다(사람마다 자기 룬)")
eq(R.keys, 4, "화살표 넷")
eq(R.retry, 3, "틀리면 3초 뒤 다시")
eq(R.buff.xp, 1, "해방하면 경험치 +100%")
eq(R.buff.time, 180, "3분")
eq(R.cooldown, 900, "다음 룬까지 15분")
eq(#R.curse.cut, 0, "저주 단계가 없다(2026-12-21 S813 사용자: 사냥터 룬 디버프를 없앤다 — 전에는 50 · 70 · 90 · 100%)")

-- ② 내 시계: 룬을 푼 뒤 사냥한 초 h — own초가 되면 내 룬이 나올 때
local p = Rune.newPlayer()
Rune.hunted(p, R.own - 1)
expect(not Rune.due(p), "15분이 되기 전에는 나오지 않는다")
Rune.hunted(p, 1)
expect(Rune.due(p), "15분 사냥하면 내 룬이 나올 때")
eq(Rune.stageFor(p), 0, "막 나왔을 때는 저주가 없다")

-- ③ 저주: 내 룬을 두고 after초 더 사냥하면 1단계 · every초마다 — 따로 세는 초가 없다(시계 h 하나)
Rune.hunted(p, R.curse.after - 1)
eq(Rune.stageFor(p), 0, "5분 전에는 저주가 없다")
Rune.hunted(p, 1)
eq(Rune.stageFor(p), 0, "룬을 두고 5분 사냥해도 저주가 없다(S813)")
eq(Rune.cutFor(p), 0, "덜 받는 몫 0(S813)")
Rune.hunted(p, R.curse.every)
eq(Rune.stageFor(p), 0, "다시 5분이 지나도 저주가 없다(S813)")
Rune.hunted(p, 1e6)
eq(Rune.stageFor(p), #R.curse.cut, "가장 높은 단계에서 멈춘다")
eq(p.h, Rune.H_MAX, "시계는 한도에서 멈춘다(저장하는 수가 끝없이 커지지 않는다)")
eq(Rune.stageOf(-5), 0, "아직 룬이 나올 때가 아니면 0")

-- ④ 해방: 내 룬이 선 맵에서만 · 멀면 못 한다 · 화살표는 서버가 고른다 · 틀리면 3초 · 맞으면 시계 0(저주도 풀린다)
p = Rune.newPlayer()
p.h = R.own + R.curse.after + 10 -- (저주 1단계)
local now = 5000
local arrows, why = Rune.start(p, now, "A", 100, 160, function()
	return 1
end)
expect(arrows == nil and why == "none", "내 룬이 놓이지 않았으면 풀 것이 없다")
Rune.place(p, "A", 100, 160)
arrows, why = Rune.start(p, now, "B", 100, 160, function()
	return 1
end)
expect(arrows == nil and why == "none", "다른 맵(채널의 방)에서는 풀 수 없다 — 내 룬은 그 맵에 놓여 있다")
arrows, why = Rune.start(p, now, "A", 300, 160, function()
	return 1
end)
expect(arrows == nil and why == "far", "멀면 시작하지 못한다")
arrows = Rune.start(p, now, "A", 105, 160, function(n)
	return ((now % n) + 1)
end)
expect(arrows ~= nil and #arrows == R.keys, "화살표 넷을 받는다")
local wrong = table.clone(arrows)
wrong[1] = if wrong[1] == "up" then "down" else "up"
eq(Rune.answer(p, wrong, now + 1), "wrong", "틀리면 wrong")
eq(Rune.stageFor(p), 0, "틀려도 저주는 없다(S813)")
local a2, why2 = Rune.start(p, now + 2, "A", 105, 160, function()
	return 1
end)
expect(a2 == nil and why2 == "wait", "틀린 뒤 3초 안에는 다시 못 한다")
local a3 = Rune.start(p, now + 4, "A", 105, 160, function()
	return 2
end)
eq(Rune.answer(p, a3, now + 4 + R.time + 2), "late", "시간이 지나면 late(1초의 여유 뒤 — 2026-12-03)")
local late = now + 4 + R.time + 2 -- (늦은 대답의 때 — 그 뒤 retry초)
local a4 = Rune.start(p, late + R.retry, "A", 105, 160, function()
	return 3
end)
eq(Rune.answer(p, a4, late + R.retry + 1), "done", "차례대로 맞게 누르면 해방")
now = late + R.retry + 1
eq(p.mine, nil, "내 룬이 사라진다")
eq(p.h, 0, "시계 0 — 다음 룬은 다시 15분 사냥한 뒤")
eq(Rune.stageFor(p), 0, "저주가 풀린다")
eq(Rune.xpMul(p, now + 1), 1 + R.buff.xp, "경험치 +100%")
eq(Rune.xpMul(p, now + R.buff.time + 1), 1, "3분 뒤에는 그대로")
local a5, why5 = Rune.start(p, now + 20, "A", 105, 160, function()
	return 1
end)
expect(a5 == nil and why5 == "none", "푼 뒤에는 풀 룬이 없다(연달아 쓸 수 없다)")
-- 겹 자물쇠: 시계가 어떻게든 own이 되어 룬이 놓였어도 푼 지 15분(실제 시간) 안에는 못 푼다
p.h = R.own
Rune.place(p, "A", 0, 0)
a5, why5 = Rune.start(p, now + 20, "A", 0, 0, function()
	return 1
end)
expect(a5 == nil and why5 == "cool", "푼 지 15분 안에는 다시 풀지 못한다")
expect(Rune.start(p, now + R.cooldown, "A", 0, 0, function()
	return 1
end) ~= nil, "15분 뒤에는 풀 수 있다")
-- 화면에 보내는 것: 지금 선 맵의 내 룬만
local v = Rune.view(p, "A", now)
expect(v.rune ~= nil and v.rune.x == 0 and v.stage == 0 and v.curse == 0 and v.guardLeft == nil, "내 룬의 자리 · 내 저주 단계(가호는 없다)")
eq(Rune.view(p, "A#c2", now).rune, nil, "다른 채널의 방에서는 보이지 않는다(그 방에 다시 놓일 때까지)")
Rune.lift(p)
eq(Rune.view(p, "A", now).rune, nil, "걷으면 없다")

-- ⑤ 경험치에 붙는다(Hero.killXp): 룬의 힘 · 룬의 저주
local h = Hero.new(1, "axion")
h.level = 100
local base = Hero.killXp(h, 100, 1)
h.runeXp = 2
eq(Hero.killXp(h, 100, 1), math.floor(base * 2 + 0.5), "룬의 힘 = 경험치 두 배")
h.runeXp = nil
h.curse = 0.5
expect(math.abs(Hero.killXp(h, 100, 1) - base * 0.5) <= 1, "저주 1단계 = 경험치 반")
h.curse = nil

-- ⑥ 별똥별 조각: 사냥 중일 때만 · 떨어진 것 · 주운 것 · 놓친 것 · 의심
local q = Rune.newPlayer()
local st = Rune.newStat()
local fixed = function(a, b)
	return a
end
eq(Rune.baitTick(q, st, 0, false, fixed), nil, "사냥 중이 아니면 떨어지지 않는다")
eq(Rune.baitTick(q, st, 0, true, fixed), nil, "처음에는 다음 때를 정한다")
eq(Rune.baitTick(q, st, B.every[1], true, fixed), "drop", "때가 되면 떨어진다")
local c = Rune.baitDrop(q, st, B.every[1], 200, 160)
expect(not Rune.baitPick(q, st, B.every[1] + 1, c.id, 260, 160), "멀면 줍지 못한다")
expect(Rune.baitPick(q, st, B.every[1] + 1, c.id, 205, 160), "닿으면 줍는다")
eq(#st.got, 1, "주운 것을 센다")
-- 놓치기만 하는 사람(매크로): 한 시간 안에 mid · high
local bot = Rune.newPlayer()
local bs = Rune.newStat()
local tt = 10000
for i = 1, B.high do
	tt += B.every[1]
	Rune.baitDrop(bot, bs, tt, 0, 0)
	eq(Rune.baitTick(bot, bs, tt + B.life + 1, true, fixed), "miss", "줍지 않으면 놓침 " .. i)
end
eq(Rune.baitLevel(bs, tt + B.life + 1), "high", "한 시간 동안 하나도 줍지 않고 " .. B.high .. "번 놓치면 high")
local some = Rune.newStat()
for i = 1, B.mid do
	table.insert(some.missed, tt)
end
eq(Rune.baitLevel(some, tt), "mid", B.mid .. "번이면 mid")
table.insert(some.got, tt)
eq(Rune.baitLevel(some, tt), nil, "하나라도 주웠으면 의심하지 않는다")
-- 매크로 확인의 의심에 들어간다
local ms = Macro.new(tt, nil)
ms.bait = bs
eq(Macro.level(ms, tt + B.life + 1, true), "low", "별똥별을 줍지 않아도 매크로 확인은 잦아지지 않는다(2026-11-17 사용자 \"정확히 매크로 쓴사람한테만 그 제재가 들어가야하는건데\" — 확인이 잦아지는 것은 확정으로만)")
local g, shown = Rune.baitCounts(st, B.every[1] + 2)
expect(g == 1 and shown == 1, "관리 창의 「별똥별 1/1」")

-- ⑦ 서버(modules/runeGuard.luau) — 사람마다 자기 룬(2026-11-16 사용자: "룬을 쓰고 다시 게임을 껐다 키거나, 채널을 변경하거나 이러면 15분 제한을 회피하면서 룬을 연속적으로 사용한다거나
--  패널티를 회피한다거나 패널티가 없는사람이 패널티가 옮아버린다거나 룬 관련 모든 문제를 확인하고 정상화 시켜야해"):
--  ⓐ 내 룬은 나에게만 ⓑ 남의 룬 곁에서 사냥해도 옮지 않는다 ⓒ 남의 룬은 풀 수 없다 ⓓ 두면 저주(사냥터에서만 깎는다) ⓔ 채널 · 맵을 옮겨도 ⓕ 다시 접속해도 ⓖ 캐릭터를 바꿔도 남는다
--  ⓗ 남이 제 룬을 풀어도 내 저주는 그대로 ⓘ 풀면 그 자리에서 계정에 남는다(풀자마자 나가도) ⓙ 연달아 쓸 수 없다(채널 · 다시 접속 · 캐릭터 바꾸기) ⓚ 옛 저장 ⓛ 관리자가 풀어 준다 ⓜ 화면이 묻는다
do
	local fired = {}
	MOCK("ReplicatedStorage/shared/lune/net/net", {
		FireClient = function(name, player, v)
			table.insert(fired, { name = name, player = player, v = v })
		end,
		OnServer = function() end,
	})
	local RG = req("ServerScriptService/server/lune/modules/runeGuard")
	RG.bind({ roomFor = function()
		return nil
	end })
	local A, Bm, TOWN = "r1a1", "r1a3", "town" -- (사냥터 둘 · 마을)
	local function now0()
		return 1700000000 + math.floor(clock.now) -- (서버의 모듈이 보는 시계 — mock.luau osMock)
	end
	-- 접속 하나: 계정의 매크로 기록(saved — 계정에 남는 표) · 캐릭터 하나. open = 매크로 기록을 이미 열었나(들어온 첫 1초에는 아직 없다)
	local function sess(id, saved, open)
		local hero = Hero.new(id, "axion")
		hero.level = 30
		local x = { player = { UserId = id }, scene = A, hero = hero, acct = { macro = saved } }
		if open ~= false then
			x.macro = Macro.new(now0(), saved)
		end
		RG.tick(x, x.scene) -- (들어와 첫 1초의 일)
		return x
	end
	-- 그 사람이 sec초 사냥한다(1초마다 잡는다) / 서 있기만 한다
	local function hunt(x, sec)
		for _ = 1, sec do
			table.insert(x.macro.kills, now0())
			clock.now += 1
			RG.tick(x, x.scene)
		end
	end
	local function stand(x, sec)
		for _ = 1, sec do
			clock.now += 1
			RG.tick(x, x.scene)
		end
	end
	local function move(x, key)
		x.scene = key
		RG.onScene(x, key)
	end
	-- 그 사람에게 마지막으로 보낸 내 룬의 모습 · mark 뒤로 룬이 보인 적이 있나
	local function lastView(x)
		for i = #fired, 1, -1 do
			if fired[i].name == "RuneMap" and fired[i].player == x.player then
				return fired[i].v
			end
		end
		return nil
	end
	local function sawRune(x, mark)
		for i = (mark or 0) + 1, #fired do
			local f = fired[i]
			if f.name == "RuneMap" and f.player == x.player and f.v and f.v.rune then
				return true
			end
		end
		return false
	end
	local function solve(x)
		local r = x.rune.mine
		if not r then
			return "no-rune"
		end
		x.hero.x, x.hero.y = r.x, r.y
		local ok = RG.onRemote(x, "start")
		if not ok or not ok.arrows then
			return "start:" .. tostring(ok and ok.why)
		end
		local res = RG.onRemote(x, "answer", ok.arrows)
		return res and res.result
	end

	local savedA, savedB = Macro.newSaved(), Macro.newSaved()
	local sa, sb = sess(71, savedA), sess(72, savedB)
	-- ⓐ A가 15분 사냥 → A의 룬이 A에게만
	hunt(sa, R.own - 1)
	expect(not sawRune(sa, 0) and sa.rune.mine == nil, "15분이 되기 전에는 룬이 없다")
	hunt(sa, 1)
	expect(sa.rune.mine ~= nil and sa.rune.mine.key == A and sawRune(sa, 0), "15분 사냥하면 내 룬이 내가 선 맵에 나온다")
	expect(not sawRune(sb, 0), "같은 맵의 다른 사람에게는 보내지 않는다(나에게만 보인다)")
	eq(sa.hero.curse, nil, "막 나왔을 때는 저주가 없다")
	-- ⓑ B가 A의 룬 곁(같은 맵)에서 10분 사냥: B에게는 아무 일도 없다 — 옮지 않는다
	hunt(sb, 600)
	eq(sb.hero.curse, nil, "남의 룬이 나와 있는 맵에서 10분 사냥: 저주 없음(옮지 않는다)")
	eq(RG.stage(sb), 0, "남의 룬 곁의 사람: 저주 단계 0")
	expect(math.abs(savedB.rn.h - 600) <= 2, "B의 시계는 B가 사냥한 초뿐(600 — " .. tostring(savedB.rn.h) .. ")")
	expect(sb.rune.mine == nil and not sawRune(sb, 0), "B에게는 룬이 없다(아직 15분이 아니다)")
	local mark = #fired
	move(sb, Bm)
	hunt(sb, 60)
	expect(not sawRune(sb, mark), "B가 다른 맵으로 가도 그 맵에 룬이 놓이지 않는다(전에는 남의 룬 곁의 초를 지닌 사람이 가는 맵마다 룬이 놓여 번졌다)")
	eq(sb.hero.curse, nil, "다른 맵에서도 저주 없음")
	-- ⓒ B는 A의 룬을 풀 수 없다(그 자리에 서도)
	move(sb, A)
	sb.hero.x, sb.hero.y = sa.rune.mine.x, sa.rune.mine.y
	local rb = RG.onRemote(sb, "start")
	expect(rb and rb.arrows == nil and rb.why == "none", "남의 룬 자리에 서서 ↑: 풀 것이 없다")
	-- ⓓ A가 제 룬을 두고 5분 더 사냥 → 저주 1단계(사냥터에서만 깎는다)
	stand(sa, 400)
	eq(RG.stage(sa), 0, "잡지 않고 서 있기만 하면 시계가 흐르지 않는다")
	hunt(sa, R.curse.after)
	eq(RG.stage(sa), 0, "내 룬을 두고 5분 사냥해도 저주가 없다(S813)")
	eq(sa.hero.curse, nil, "사냥터에서 깎지 않는다(S813)")
	eq(lastView(sa).curse, 0, "화면에 알리는 저주의 단계 0(S813)")
	hunt(sa, R.curse.every)
	eq(sa.hero.curse, nil, "5분 더 사냥해도 깎지 않는다(S813)")
	move(sa, TOWN)
	stand(sa, 1)
	eq(sa.hero.curse, nil, "마을에서는 깎지 않는다")
	eq(RG.stage(sa), 0, "마을에서도 저주가 없다(S813)")
	eq(sa.rune.mine, nil, "마을에는 룬이 없다")
	-- ⓔ 채널 · 맵을 옮겨도 남는다 · 내 룬이 그 방에 바로 다시 놓인다(풀 수 있다)
	local C2 = A .. "#c2"
	mark = #fired
	move(sa, C2)
	expect(sa.rune.mine ~= nil and sa.rune.mine.key == C2 and sawRune(sa, mark), "채널을 옮기면 그 채널의 방에 내 룬이 바로 놓인다(잡지 않아도)")
	stand(sa, 1)
	eq(sa.hero.curse, nil, "채널을 옮겨도 저주가 없다(S813)")
	move(sa, Bm)
	stand(sa, 1)
	expect(sa.rune.mine ~= nil and sa.rune.mine.key == Bm and sa.hero.curse == nil, "다른 사냥터로 옮기면 룬이 따라온다 · 저주는 없다(S813)")
	-- ⓕ 다시 접속(계정 저장 → 불러오기): 남는다 — 매크로 기록을 열기 전(들어온 첫 1초)에도 계정에서 바로 읽는다
	local savedA2 = Macro.unpack(Macro.pack(savedA))
	eq(savedA2.rn.v, 2, "저장했다 읽어도 새 꼴(v = 2)")
	local sa2 = sess(71, savedA2, false)
	sa2.hero = Hero.unpack(71, Hero.pack(sa.hero))
	mark = #fired
	move(sa2, Bm)
	eq(lastView(sa2).curse, 0, "다시 들어온 첫 알림에도 저주 0(S813)")
	expect(sawRune(sa2, mark), "다시 들어오자마자 내 룬이 그 맵에 놓인다")
	sa2.macro = Macro.new(now0(), savedA2)
	stand(sa2, 1)
	eq(sa2.hero.curse, nil, "다시 접속해도 저주가 없다(S813)")
	-- ⓖ 캐릭터를 바꿔도 남는다(저주는 계정의 것 — 전에는 캐릭터에 적혀 다른 캐릭터로 들어가면 없었다)
	local other = Hero.new(71, "riven")
	other.level = 30
	sa2.hero = other
	stand(sa2, 1)
	eq(sa2.hero.curse, R.curse.cut[2], "다른 캐릭터로 들어가도 저주가 그대로")
	-- ⓗ 같은 맵의 다른 사람(B)이 제 룬을 풀어도 내 저주는 그대로(전에는 그 맵에 서 있으면 같이 풀렸다)
	move(sb, Bm)
	hunt(sb, R.own) -- (B도 15분을 채워 제 룬이 나온다)
	expect(sb.rune.mine ~= nil, "B의 룬이 나왔다")
	eq(solve(sb), "done", "B가 제 룬을 해방")
	stand(sa2, 1)
	eq(sa2.hero.curse, R.curse.cut[2], "곁의 사람이 제 룬을 풀어도 내 저주는 그대로(제 손으로 풀어야)")
	expect(sa2.rune.mine ~= nil, "내 룬도 그대로 있다")
	-- ⓘ 해방: 시계 0 · 저주 풀림 · 힘 · 쿨 — 그 자리에서 계정에 남는다(다음 1초를 기다리지 않는다)
	eq(solve(sa2), "done", "내 룬을 해방")
	eq(sa2.hero.curse, nil, "저주가 풀린다")
	eq(sa2.hero.runeXp, 1 + R.buff.xp, "경험치 +100%")
	expect(savedA2.rn.h == 0 and savedA2.rn.c == now0() + R.cooldown and savedA2.rn.b == now0() + R.buff.time, "풀자마자 계정에 적힌다(시계 0 · 쿨 · 힘) — 풀고 바로 나가도 남는다")
	local v = lastView(sa2)
	expect(v.rune == nil and v.curse == 0 and v.buffLeft == R.buff.time, "화면: 룬 없음 · 저주 0 · 힘 3분")
	-- ⓙ 연달아 쓸 수 없다: 풀자마자 나갔다 들어와도 · 채널을 옮겨도 · 캐릭터를 바꿔도 다음 룬은 15분 사냥한 뒤 — 30분 사냥하며 1분마다 채널을 바꾸고 5분마다 다시 접속해도 두 번뿐
	local saved3 = Macro.unpack(Macro.pack(savedA2))
	local s3 = sess(71, saved3, false)
	move(s3, A)
	local r3 = RG.onRemote(s3, "start")
	expect(r3 and r3.arrows == nil and r3.why == "none", "풀고 바로 다시 들어와도 풀 룬이 없다")
	expect(lastView(s3).buffLeft > 0 and lastView(s3).cdLeft > 0, "다시 들어온 첫 알림에 힘 · 쿨이 그대로(전에는 첫 1초 동안 0)")
	s3.macro = Macro.new(now0(), saved3)
	local solved = 0
	for minute = 1, 30 do
		move(s3, if minute % 2 == 0 then A .. "#c" .. (2 + minute % 3) else Bm) -- 채널 · 맵을 바꾼다
		if minute % 5 == 0 then -- 다시 접속 · 다른 캐릭터
			saved3 = Macro.unpack(Macro.pack(saved3))
			local scene = s3.scene
			s3 = sess(71, saved3)
			s3.hero = Hero.new(71, if minute % 10 == 0 then "axion" else "reaper")
			s3.hero.level = 30
			move(s3, scene)
		end
		hunt(s3, 60)
		if s3.rune.mine and solve(s3) == "done" then
			solved += 1
		end
	end
	eq(solved, 2, "30분 사냥(채널 · 다시 접속 · 캐릭터를 계속 바꾼다): 룬은 15분에 한 번 — 두 번")
	-- ⓚ 옛 저장: 사람마다 자기 룬이 되기 전의 시계(v 없음)는 한 번만 「룬이 나올 때」까지로(저주 0에서 다시) · 캐릭터에 적힌 옛 저주 초는 읽지 않는다
	local oldSaved = Macro.unpack({ rn = { c = 0, g = 0, b = 0, h = 5000 } })
	local so = sess(81, oldSaved)
	move(so, A)
	eq(RG.stage(so), 0, "옛 저장의 큰 시계: 바꾼 날 저주 0에서 다시")
	expect(so.rune.mine ~= nil, "룬은 바로 나와 있다(15분을 넘겼다)")
	hunt(so, R.curse.after)
	eq(RG.stage(so), 0, "그 룬을 두고 5분 사냥해도 저주가 없다(S813)")
	local old = Hero.pack(Hero.new(75, "axion"))
	old.runeCurse = { s = 3, n = 1500, map = A }
	eq(Hero.unpack(75, old).runeCurse, nil, "캐릭터에 적힌 옛 저주 초는 읽지 않는다")
	-- ⓛ 관리자가 풀어 준다(관리 창 — adminCmd uncurse): 시계 0
	expect(RG.uncurse(so) == false, "저주가 없으니 풀 것이 없다(S813) — 시계는 0으로")
	eq(oldSaved.rn.h, 0, "푼 그 자리에서 계정의 시계 0")
	stand(so, 1)
	expect(RG.stage(so) == 0 and so.hero.curse == nil and so.rune.mine == nil and oldSaved.rn.h <= 2, "풀린 뒤: 저주 0 · 룬 없음 · 시계 0(계정에)")
	expect(RG.uncurse(so) == false, "걸려 있지 않으면 false")
	-- ⓜ 화면이 맵을 다 그린 뒤 묻는다("view" — 맵을 옮길 때 먼저 받은 것이 지워져 룬이 보이지 않던 것)
	so.rune.h = R.own
	move(so, Bm)
	local vv = RG.onRemote(so, "view")
	expect(vv and vv.rune ~= nil and vv.rune.x == so.rune.mine.x and vv.why == nil, "물으면 지금 선 맵의 내 룬을 돌려준다")
	move(so, TOWN)
	eq(RG.onRemote(so, "view").rune, nil, "마을에서는 없다")
	-- ⓝ 룬이 언제 나오는지(2026-12-26 S865 사용자: "사냥터 룬 언제뜨는지좀 알수있개해줘"): 남은 사냥 초 · 시계가 가는 중 · 그 칸이 뜨는 맵
	eq(RG.onRemote(so, "view").show, false, "마을에서는 룬 칸이 없다")
	local sn = sess(91, Macro.unpack({}))
	move(sn, A)
	local v0 = lastView(sn)
	expect(v0.show == true and v0.need == R.own and v0.run == false, "사냥 맵에 처음 서면: 15분 · 아직 멈춤")
	hunt(sn, 1)
	expect(lastView(sn).run == true, "잡기 시작하면 바로 알린다(가는 중)")
	hunt(sn, 299)
	local left = R.own - math.floor(sn.rune.h)
	expect(math.abs(RG.onRemote(sn, "view").need - left) <= 1 and left <= 601, ("5분 사냥한 뒤 약 10분(%d초)"):format(left))
	expect(math.abs(lastView(sn).need - left) <= RG.SYNC + 1, "1분에 한 번은 다시 보낸다")
	stand(sn, 200)
	expect(lastView(sn).run == false and lastView(sn).need < R.own, "잡지 않으면 멈췄다고 알린다 · 남은 시간은 그대로")
	hunt(sn, 700)
	local vz = lastView(sn)
	expect(vz.need == 0 and vz.rune ~= nil, "다 차면 0 · 룬이 나와 있다")
end
