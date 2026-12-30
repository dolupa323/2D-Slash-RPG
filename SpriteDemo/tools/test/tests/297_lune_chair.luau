-- 「달의 계승자」 — 의자(2026-12-18 S799 — 공방 js/lune/design/chair.js · shared/lune/sim/chair.luau · server/lune/modules/chairOps.luau · client/lune/chairView.luau).
--  사용자 12-18: "그냥 꾸밈이고, 같이앉는건 아무나 / 전투중엔 보스중에는 의자앉을수없고 / 같이앉는거에서 버그 생기면안된다" · "의자 상자 120루나, 의자 종류 더"
--  보는 것: ① 자료(의자 스물 · 등급 · 그림 · 자리의 장마다 옮김 · 상자의 확률 · 경매장 물건) ② 앉을 수 없는 맵(보스 · 파티의 방 · 토벌 · 구간 던전 · 보상의 방 · 길드 보스 · 눈길 질주)
--   ③ 자리 표의 경우들(둘이 같은 자리 · 주인이 접음 · 다른 의자 펴기 · 같은 의자의 다른 자리 · 내려 주기 1분 · 싸움 5초 · 움직임 · 나감)
--   ④ 무작위 1만 번 — 걸음마다 불변식(한 사람은 한 자리 · 주인 없는 의자 없음 · 방에 없는 사람이 앉아 있지 않다 · 사람 목록의 꼴)
--   ⑤ 서버의 흐름(Net Cash "chair" → 방 사람 목록 Who): 펴기 · 같이 앉기 · 꽉 참 · 움직이면 일어남 · 싸움 · 상점 · 보스 맵으로 옮김 · 만화 액자의 대사 · 나감
--   ⑥ 화면의 자리 셈(chairView) = 서버의 셈(Chair.seatPos) + 직업의 가로 고침(heroX) · 보는 쪽 · 화면에서 먼저 일어나기
local Chair = req("ReplicatedStorage/shared/lune/sim/chair")
local CH = req("ReplicatedStorage/shared/lune/data/chair.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Gacha = req("ReplicatedStorage/shared/lune/sim/gacha")
local Cash = req("ReplicatedStorage/shared/lune/sim/cash")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local R, W = CH.rules, CH.words

-- ---------- ⓪ 아이콘(2026-12-20 S808 사용자 「왜 어드민 기능에서 왜 의자 안줘?」): 가방 「캐시」 탭의 칸 = q.icon(chair_<그림 이름>) ----------
--  만월 왕좌 셋은 이름표(chair_top200_throne*)와 그림 이름(throne*)이 달라, 이름표로 찾던 칸이 빈칸이었다
do
	local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
	MOCK("Client/modules/ui/pixelText", req("Client/ui/pixelText")) -- (화면 틀 ui.luau가 찾는 길 — 110_lune_thiefboss와 같은 꼴)
	local ItemCell = req("Client/lune/ui/itemCell")
	for _, q in CH.list do
		local name = ItemCell.icon({ ride = q.id, kind = "chair" })
		eq(name, q.icon, q.id .. ": 가방 칸의 아이콘 이름 = 자료의 icon")
		expect(KIT.parts.icons.icons[name] ~= nil, q.id .. ": 18점 아이콘 시트에 " .. tostring(name))
		expect(KIT.parts.pics.icons[name] ~= nil, q.id .. ": 24점 그림 판에 " .. tostring(name))
	end
	eq(ItemCell.icon({ ride = "chair_top200_throne", kind = "chair" }), "chair_throne", "황금 만월 왕좌의 칸 = chair_throne 그림")
end

-- ---------- ① 자료 ----------
-- (2026-12-19 S804f: Lv.200 1 ~ 3등의 「만월 왕좌」 금 · 은 · 동(free top200 · top200_2 · top200_3)이 더해졌다 — 상자 · 상점에서 나오지 않고 경매장 물건도 없다(팔 수 없다) · 시험 299)
local FREE = { chair_top200_throne = "top200", chair_top200_throne_s = "top200_2", chair_top200_throne_b = "top200_3", chair_tteokguk = "seol" } -- (seol = 설날 여정 3장의 보상 — 2026-12-30 S916)
eq(#CH.list, 24, "의자 스물(상자) + Lv.200 왕좌 셋 + 설날의 떡국 밥상")
local per = { rare = 0, epic = 0, unique = 0, legendary = 0 }
local many = nil -- 자리가 가장 많은 의자(회전목마)
for _, q in CH.list do
	expect(per[q.grade] ~= nil, q.id .. ": 등급은 레어 · 에픽 · 유니크 · 레전드리 — " .. tostring(q.grade))
	per[q.grade] = (per[q.grade] or 0) + 1
	expect(CH.grades[q.grade] ~= nil and typeof(CH.grades[q.grade].name) == "string", q.id .. ": 등급 이름")
	local c = CHARS.chars[q.id]
	expect(c ~= nil and c.clips.idle ~= nil, q.id .. ": 그림(chars)")
	if c then
		eq(#c.clips.idle.frames, q.frames, q.id .. ": 장 수")
		expect((c.clips.front ~= nil) == (q.front ~= nil), q.id .. ": 앞판 동작은 앞판이 있는 의자에만")
		if c.clips.front then
			eq(#c.clips.front.frames, q.frames, q.id .. ": 앞판의 장 수 = 의자의 장 수")
		end
		eq(c.ox, q.foot[1], q.id .. ": 그림의 기준점 x = foot")
		eq(c.oy, q.foot[2], q.id .. ": 그림의 기준점 y = foot")
	end
	expect(#q.seats >= 1, q.id .. ": 자리가 있다")
	for k, st in q.seats do
		eq(#st.off, q.frames, ("%s 자리 %d: 장마다 옮김"):format(q.id, k))
	end
	local g = Items.goods("bm_cos_" .. q.id)
	eq(q.free, FREE[q.id], q.id .. ": 받는 길(free — Lv.200 왕좌 · 설날의 의자만)")
	if q.free then
		expect(g == nil, q.id .. ": 순위 선물은 경매장 물건이 없다(팔 수 없다)")
	else
		expect(g ~= nil and g.kind == "bmCos" and g.box == "chairbox" and g.icon == q.id, q.id .. ": 경매장 물건(아이콘 = 그 의자)")
	end
	eq(Cash.itemName(q.id), q.name, q.id .. ": 이름")
	expect((q.board == true) == (q.id == "chair_board") and (q.comic == true) == (q.id == "chair_comic"), q.id .. ": 전광판 · 만화 액자 표시")
	if not many or #q.seats > #many.seats then
		many = q
	end
end
eq(per.rare, 8, "레어 여덟")
eq(per.epic, 6, "에픽 여섯")
eq(per.unique, 5, "유니크 넷 + 설날의 떡국 밥상")
eq(per.legendary, 5, "레전드리 다섯(상자 둘 + Lv.200 왕좌 셋)")
eq(many.id, "chair_carousel", "자리가 가장 많은 의자 = 회전목마")
eq(#many.seats, 4, "회전목마 자리 넷")
for _, cls in { "axion", "riven", "reaper", "mooni", "salamander" } do
	expect(typeof(CH.heroX[cls]) == "number", cls .. ": 직업의 가로 고침(heroX)")
end
expect(R.fight == 5 and R.kick == 60 and R.reach > 0 and R.moveOff > 0 and R.comicLen == 10, "규칙: 싸운 뒤 5초 · 내려 준 뒤 60초 · 대사 10자")
local box = Gacha.box("chairbox")
expect(box ~= nil and box.kind == "chair", "의자 상자(뽑기 · 나오는 것 = 의자)")
if box then
	local sum, n = 0, 0
	for _, e in box.pool do
		sum += e[2]
		n += 1
		local q = Chair.BY[e[1]]
		expect(q ~= nil, "상자에서 나오는 것은 의자: " .. tostring(e[1]))
		expect(not FREE[e[1]], "Lv.200 왕좌는 상자에서 나오지 않는다: " .. tostring(e[1]))
		if q then
			eq(table.find(box.rare or {}, e[1]) ~= nil, q.grade == "unique" or q.grade == "legendary", e[1] .. ": 금빛(드문 것) = 유니크 · 레전드리")
		end
	end
	eq(n, 20, "상자의 것 스물")
	expect(math.abs(sum - 100) < 1e-6, "확률의 합 100% — " .. sum)
end
local cv = Cash.new()
expect(typeof(cv.chairs) == "table", "계정의 캐시 상태에 의자 칸")

-- ---------- ② 앉을 수 없는 맵 ----------
local BOSS17 = { "r3b5", "r1c4", "r2b5", "r2c5", "r3d5", "r3d6", "r3d7", "r8fd", "r9fd", "r11fd", "r10fd", "r9wh", "r9cp", "r4bm", "r4cm", "r4dm", "r5fd" }
for _, key in BOSS17 do
	expect(SCENES.scenes[key] ~= nil, "(준비) 있는 맵 " .. key)
	local ok, why = Chair.sceneOk(key)
	expect(not ok and why == W.noBoss, "보스 맵에서는 앉지 않는다: " .. key)
end
for _, key in { "in_gboss", "xm_race", "rf1", "rf2", "rf3" } do
	if SCENES.scenes[key] then
		expect(not Chair.sceneOk(key), "길드 보스 · 눈길 질주 · 토벌의 방: " .. key)
	end
end
local okN, noN = 0, 0
for key, sc in SCENES.scenes do
	local ok = Chair.sceneOk(key)
	if (sc.bosses and #sc.bosses > 0) or sc.inst == "party" or string.match(key, "^dg%d") or string.match(key, "^wkbox") then
		expect(not ok, "보스 · 파티의 방 · 구간 던전 · 보상의 방에서는 앉지 않는다: " .. key)
	end
	if ok then
		okN += 1
	else
		noN += 1
	end
end
expect(Chair.sceneOk("town"), "마을에서는 앉는다")
expect(Chair.sceneOk("town#c2"), "채널의 방도 그 맵의 규칙")
expect(not Chair.sceneOk(nil) and not Chair.sceneOk(5) and not Chair.sceneOk("없는맵"), "이상한 맵 이름")
expect(okN > 100 and noN > 20, ("앉을 수 있는 맵 %d · 없는 맵 %d"):format(okN, noN))

-- ---------- ③ 자리 표의 경우들 ----------
local function clean(book, where, what: string)
	local bad = Chair.check(book, where)
	expect(#bad == 0, what .. ": " .. table.concat(bad, " / "))
end
local CAR = "chair_carousel"
local book = Chair.newBook()
local now = 100
local where = { [1] = "town", [2] = "town", [3] = "town", [4] = "town", [5] = "town", [6] = "r1a1" }
local ok, why = Chair.open(book, 1, "town", CAR, 500, 300, 1, now, nil)
expect(ok, "편다")
clean(book, where, "편 뒤")
local rec = book.chairs[1]
local sx2 = Chair.seatPos(rec, 2)
local sx3 = Chair.seatPos(rec, 3)
local sx4 = Chair.seatPos(rec, 4)
ok = Chair.join(book, 2, "town", 1, 2, sx2, 300, now)
expect(ok, "2가 자리 2에")
ok, why = Chair.join(book, 3, "town", 1, 2, sx2, 300, now)
expect(not ok and why == W.full, "둘이 같은 자리를 — 나중 사람은 「자리가 찼습니다」")
for _, bad in { 1, 0, 5, 2.5, "2", -1, 1 / 0 } do
	ok, why = Chair.join(book, 3, "town", 1, bad, sx2, 300, now)
	expect(not ok, "없는 자리 · 주인 자리: " .. tostring(bad))
end
ok, why = Chair.join(book, 3, "town", 1, 3, sx3 + R.reach + 1, 300, now)
expect(not ok and why == W.far, "멀리서는 「더 가까이」")
ok, why = Chair.join(book, 3, "town", 1, 3, sx3, 300 - R.reachY - 1, now)
expect(not ok and why == W.far, "높이가 다르면 「더 가까이」")
ok, why = Chair.join(book, 6, "r1a1", 1, 3, sx3, 300, now)
expect(not ok and why == W.gone, "다른 맵의 사람은 못 앉는다")
ok, why = Chair.join(book, 1, "town", 1, 3, sx3, 300, now)
expect(not ok and why == W.gone, "주인은 제 의자에 같이 앉지 않는다")
ok, why = Chair.join(book, 3, "town", 99, 3, sx3, 300, now)
expect(not ok and why == W.gone, "없는 의자")
ok = Chair.join(book, 3, "town", 1, 3, sx3, 300, now)
expect(ok, "3이 자리 3에")
clean(book, where, "셋이 앉은 뒤")
local w1 = Chair.whoOf(book, 1)
expect(w1 and w1.id == CAR and w1.s[1] == 1 and w1.s[2] == 2 and w1.s[3] == 3 and w1.s[4] == 0 and #w1.s == 4, "주인의 명단 = 자리마다 사람(빈 자리 0 — 구멍 없는 배열)")
local w2 = Chair.whoOf(book, 2)
expect(w2 and w2.on == 1 and w2.k == 2, "같이 앉은 사람의 명단 = { 주인, 자리 }")
eq(Chair.whoOf(book, 4), false, "앉지 않은 사람 = false")
-- 같은 의자의 다른 자리로 옮겨 앉기: 앞 자리는 빈다
ok = Chair.join(book, 2, "town", 1, 4, sx4, 300, now)
expect(ok and rec.seats[2] == nil and rec.seats[4] == 2, "같은 의자의 다른 자리로 — 앞 자리는 빈다")
clean(book, where, "옮겨 앉은 뒤")
-- 내려 주기
expect(not Chair.kick(book, 3, 2, now), "주인이 아니면 내려 주지 못한다")
expect(not Chair.kick(book, 1, 1, now), "주인은 자기를 내려 주지 않는다")
expect(not Chair.kick(book, 1, 5, now), "앉지 않은 사람")
ok = Chair.kick(book, 1, 2, now)
expect(ok and rec.seats[4] == nil and book.at[2] == nil, "내려 준다")
ok, why = Chair.join(book, 2, "town", 1, 4, sx4, 300, now + R.kick - 1)
expect(not ok and why == W.kicked, "내려 준 뒤 1분 동안 그 의자에 다시 못 앉는다")
ok = Chair.join(book, 2, "town", 1, 4, sx4, 300, now + R.kick + 0.1)
expect(ok, "1분이 지나면 다시 앉는다")
clean(book, where, "내려 주기 뒤")
-- 움직임
expect(Chair.moved(book, 2, sx4 + R.moveOff, 300) == nil and book.at[2] ~= nil, "R.moveOff점까지는 그대로")
expect(Chair.moved(book, 2, sx4 + R.moveOff + 1, 300) ~= nil and book.at[2] == nil and rec.seats[4] == nil, "넘게 움직이면 일어난다")
-- 싸움
now += 200
local touched = Chair.fight(book, 3, now)
expect(touched and touched.town and book.at[3] == nil and rec.seats[3] == nil, "싸우면 일어난다(방에 다시 알린다)")
ok, why = Chair.open(book, 3, "town", CAR, 600, 300, 1, now + R.fight - 0.5)
expect(not ok and why == W.noFight, "싸운 뒤 5초 동안 못 편다")
ok, why = Chair.join(book, 3, "town", 1, 3, sx3, 300, now + R.fight - 0.5)
expect(not ok and why == W.noFight, "싸운 뒤 5초 동안 같이 앉지도 못한다")
expect(Chair.fightLeft(book, 3, now + 1) > 3.9, "남은 초")
ok = Chair.join(book, 3, "town", 1, 3, sx3, 300, now + R.fight + 0.1)
expect(ok, "5초가 지나면 앉는다")
-- 같이 앉은 사람이 제 의자를 편다: 앉았던 자리는 빈다
ok = Chair.open(book, 3, "town", "chair_teacup", 800, 300, -1, now + 6)
expect(ok and rec.seats[3] == nil and book.chairs[3] ~= nil and book.at[3].owner == 3, "같이 앉은 사람이 제 의자를 펴면 앉았던 자리는 빈다")
clean(book, where, "다른 의자를 편 뒤")
-- 주인이 다른 의자를 편다: 앞 의자는 접히고 앉은 사람은 모두 내린다
ok = Chair.join(book, 4, "town", 1, 2, sx2, 300, now + 6)
expect(ok, "4가 자리 2에")
ok = Chair.open(book, 1, "town", "chair_globe", 500, 300, 1, now + 7)
expect(ok and book.chairs[1].id == "chair_globe" and book.at[4] == nil, "주인이 다른 의자를 펴면 앞 의자는 접히고 앉은 사람은 내린다")
clean(book, where, "주인이 다른 의자를 편 뒤")
-- 주인이 일어난다 · 나간다
ok = Chair.open(book, 1, "town", CAR, 500, 300, 1, now + 8)
rec = book.chairs[1]
Chair.join(book, 2, "town", 1, 2, sx2, 300, now + 8)
Chair.join(book, 4, "town", 1, 3, sx3, 300, now + 8)
touched = Chair.stand(book, 1)
expect(touched.town and book.chairs[1] == nil and book.at[2] == nil and book.at[4] == nil, "주인이 일어나면 의자를 접고 모두 내린다")
clean(book, where, "주인이 일어난 뒤")
Chair.open(book, 1, "town", CAR, 500, 300, 1, now + 9)
Chair.join(book, 2, "town", 1, 2, sx2, 300, now + 9)
Chair.forget(book, 2)
expect(book.chairs[1].seats[2] == nil and book.at[2] == nil, "같이 앉은 사람이 나가면 그 자리만 빈다")
Chair.join(book, 4, "town", 1, 2, sx2, 300, now + 9)
Chair.forget(book, 1)
expect(book.chairs[1] == nil and book.at[4] == nil and book.fight[1] == nil and book.kicks[1] == nil, "주인이 나가면 의자가 접히고 그 사람의 표도 버린다")
clean(book, where, "나간 뒤")
ok, why = Chair.open(book, 5, "town", "chair_nope", 1, 1, 1, now)
expect(not ok and why == W.noHave, "없는 의자")
ok, why = Chair.open(book, 5, "r3b5", CAR, 1, 1, 1, now)
expect(not ok and why == W.noBoss, "보스 맵")

-- ---------- ④ 무작위 1만 번 ----------
local seed = 2991
local function rnd(): number
	seed = (seed * 48271) % 2147483647
	return seed / 2147483647
end
local function int(a: number, b: number): number
	return a + math.floor(rnd() * (b - a + 1))
end
local IDS, MULTI = {}, {}
for _, q in CH.list do
	table.insert(IDS, q.id)
	if #q.seats > 1 then
		table.insert(MULTI, q.id)
	end
end
expect(#MULTI >= 1, "(준비) 여러 자리 의자")
local MAPS = { "town", "town", "r1a1" }
book = Chair.newBook()
where = {}
for u = 1, 7 do
	where[u] = MAPS[int(1, #MAPS)]
end
local pos = {} -- 사람의 발(서버의 자리 — 같이 앉을 때 그 자리 앞에 선다)
for u = 1, 7 do
	pos[u] = { x = int(100, 900), y = 300 }
end
local tally = { open = 0, join = 0, stand = 0, kick = 0, fight = 0, moved = 0, map = 0, gone = 0 }
local t = 1000
local bad1 = nil
for i = 1, 10000 do
	t += rnd() * 4
	local u = int(1, 7)
	local op = int(1, 10)
	if op == 1 then
		local id = if rnd() < 0.05 then "chair_nope" elseif rnd() < 0.7 then MULTI[int(1, #MULTI)] else IDS[int(1, #IDS)]
		if Chair.open(book, u, where[u], id, pos[u].x, pos[u].y, if rnd() < 0.5 then -1 else 1, t, nil) then
			tally.open += 1
		end
	elseif op <= 4 then
		local owners = {}
		for o in book.chairs do
			table.insert(owners, o)
		end
		table.sort(owners)
		local o = if #owners > 0 and rnd() < 0.9 then owners[int(1, #owners)] else int(1, 7)
		local r0 = book.chairs[o]
		local k = if r0 and rnd() < 0.85 then int(2, #Chair.BY[r0.id].seats) else int(0, 5)
		if r0 and Chair.BY[r0.id].seats[k] and rnd() < 0.8 then
			pos[u].x, pos[u].y = Chair.seatPos(r0, k) + int(-R.reach, R.reach), r0.y + int(-3, 3)
		end
		if Chair.join(book, u, where[u], o, k, pos[u].x, pos[u].y, t) then
			tally.join += 1
		end
	elseif op == 5 then
		Chair.stand(book, u)
		tally.stand += 1
	elseif op == 6 then
		local target = int(1, 7)
		local mine = book.chairs[u]
		if mine and rnd() < 0.8 then
			for k2 = 2, 5 do
				if mine.seats[k2] then
					target = mine.seats[k2]
				end
			end
		end
		if Chair.kick(book, u, target, t) then
			tally.kick += 1
		end
	elseif op == 7 then
		Chair.fight(book, u, t)
		tally.fight += 1
	elseif op == 8 then
		pos[u].x += int(-9, 9)
		if Chair.moved(book, u, pos[u].x, pos[u].y) then
			tally.moved += 1
		end
	elseif op == 9 then
		Chair.stand(book, u) -- (서버 world.place가 맵을 옮기기 전에 일으킨다)
		where[u] = MAPS[int(1, #MAPS)]
		pos[u].x = int(100, 900)
		tally.map += 1
	else
		Chair.forget(book, u)
		where[u] = MAPS[int(1, #MAPS)]
		tally.gone += 1
	end
	local bad = Chair.check(book, where)
	-- 사람 목록의 꼴: 주인의 s = 구멍 없는 배열(빈 자리 0) · 같이 앉은 사람 = { on, k }가 주인의 s와 같다
	for owner, r in book.chairs do
		local w = Chair.whoOf(book, owner)
		local q = Chair.BY[r.id]
		if not w or #w.s ~= #q.seats then
			table.insert(bad, "주인의 명단 길이 " .. tostring(owner))
		else
			for k = 1, #q.seats do
				if w.s[k] ~= (r.seats[k] or 0) then
					table.insert(bad, ("주인 %d의 명단 자리 %d"):format(owner, k))
				end
				local who = r.seats[k]
				if who and who ~= owner then
					local ww = Chair.whoOf(book, who)
					if not ww or ww.on ~= owner or ww.k ~= k then
						table.insert(bad, ("같이 앉은 %d의 명단"):format(who))
					end
				end
			end
		end
	end
	if #bad > 0 then
		bad1 = ("%d번째(%d가 %d): %s"):format(i, u, op, table.concat(bad, " / "))
		break
	end
end
expect(bad1 == nil, "무작위 1만 번 — 걸음마다 불변식: " .. tostring(bad1))
expect(tally.open > 300 and tally.join > 300 and tally.kick > 10 and tally.moved > 20, ("경우가 고루 나왔다: 펴기 %d · 같이 앉기 %d · 내려 주기 %d · 움직여 일어남 %d"):format(tally.open, tally.join, tally.kick, tally.moved))

-- ---------- ⑤ 서버의 흐름 ----------
local TICK = 1 / 20
local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(sent, { name = name, player = player, args = { ... } })
	end,
	FireAllClients = function() end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return (string.gsub(text, "반가워요", "####")) end } end }) -- (거르기를 거친 것이 보이게 — 「반가워요」만 가린다)
SERVICE("TextChatService", { CanUserChatAsync = function() return true end })
local disk, names = {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end, unlock = function() end,
	loadAccount = function(id) return disk[id] end, saveAccount = function(id, data) disk[id] = data; return true end, loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end, claimName = function(key, id) names[key] = id; return true end, freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end, marketRead = function() return true, nil end, marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local Ops = req("ServerScriptService/server/lune/modules/chairOps")
expect(handlers.Cash ~= nil, "서버가 Cash를 받는다")
local function join(uid, name, cls)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made.id)
	World.jump(p, "town")
	local s = World.session(p)
	s.hero.level, s.hero.job = 150, 4
	return p, s, s.hero
end
local function run(sec)
	for _ = 1, math.floor(sec / TICK + 0.5) do
		World.tick(TICK)
	end
end
-- 그 사람이 받은 마지막 사람 목록에서 그 사람(uid)의 chair
local function seen(player, uid)
	for i = #sent, 1, -1 do
		local e = sent[i]
		if e.name == "Who" and e.player == player then
			for _, w in e.args[2] or {} do
				if w.id == uid then
					return w.chair
				end
			end
			return nil
		end
	end
	return nil
end
local pA, sA, hA = join(29701, "의자주인", "riven")
local pB, sB, hB = join(29702, "같이앉기", "axion")
local pC, sC, hC = join(29703, "셋째사람", "mooni")
local scene = SCENES.scenes[sA.scene]
-- 회전목마의 자리 넷이 모두 땅 위인 곳(마을의 땅)
local q = Chair.BY[CAR]
local x0, y0 = nil, nil
for x = 40, scene.w * 16 - 200, 4 do
	local okAll, land = World.grounded(scene, x, hA.y)
	if okAll and land then
		for k = 2, #q.seats do
			local okK, landK = World.grounded(scene, x + (q.seats[k].x - q.foot[1]), land)
			okAll = okAll and okK and landK == land
		end
		if okAll then
			x0, y0 = x, land
			break
		end
	end
end
expect(x0 ~= nil, "(준비) 마을에 회전목마를 펼 평평한 땅")
x0, y0 = x0 or hA.x, y0 or hA.y
hA.x, hA.y = x0, y0
local r = handlers.Cash(pA, "chair", { a = "open", id = CAR, d = 1 })
expect(r and not r.ok and r.why == W.noHave, "가지지 않은 의자는 못 편다")
sA.acct.bm.chairs[CAR] = true
sA.acct.bm.chairs.chair_comic = true
sA.riding = true
table.clear(sent)
r = handlers.Cash(pA, "chair", { a = "open", id = CAR, d = 1 })
expect(r and r.ok, "주인이 편다: " .. tostring(r and r.why))
expect(sA.riding == false, "앉으면 탈것에서 내린다")
local ca = seen(pB, hA.id)
expect(ca and ca.id == CAR and ca.s[1] == hA.id and ca.x == x0 and ca.y == y0 and ca.d == 1, "같은 맵 사람이 받은 명단에 주인의 의자")
-- 같이 앉기
local rec2 = Ops.book.chairs[hA.id]
hB.x, hB.y = math.floor(Chair.seatPos(rec2, 2) + 0.5), y0
hC.x, hC.y = math.floor(Chair.seatPos(rec2, 2) + 0.5), y0
r = handlers.Cash(pB, "chair", { a = "join", owner = hA.id, seat = 2 })
expect(r and r.ok, "같이 앉는다: " .. tostring(r and r.why))
r = handlers.Cash(pC, "chair", { a = "join", owner = hA.id, seat = 2 })
expect(r and not r.ok and r.why == W.full, "같은 자리 — 「자리가 찼습니다」")
hC.x = math.floor(Chair.seatPos(rec2, 3) + 0.5)
r = handlers.Cash(pC, "chair", { a = "join", owner = hA.id, seat = 3 })
expect(r and r.ok, "다른 빈 자리에는 앉는다")
ca = seen(pC, hA.id)
local cb = seen(pA, hB.id)
expect(ca and ca.s[2] == hB.id and ca.s[3] == hC.id and ca.s[4] == 0, "명단의 자리 = 주인 · 둘 · 셋 · 빈 자리")
expect(cb and cb.on == hA.id and cb.k == 2, "같이 앉은 사람의 명단")
clean(Ops.book, { [hA.id] = sA.scene, [hB.id] = sB.scene, [hC.id] = sC.scene }, "서버 — 셋이 앉은 뒤")
-- 움직이면 일어난다(자리 보고)
run(0.5)
handlers.Move(pB, hB.x + R.moveOff + 4, hB.y, 1)
expect(Ops.book.at[hB.id] == nil and Ops.book.chairs[hA.id].seats[2] == nil, "움직이면 일어난다")
ca = seen(pA, hA.id)
expect(ca and ca.s[2] == 0, "명단에서 그 자리가 빈다")
-- 내려 주기
r = handlers.Cash(pA, "chair", { a = "kick", who = hC.id })
expect(r and r.ok and Ops.book.at[hC.id] == nil, "주인이 내려 준다")
r = handlers.Cash(pC, "chair", { a = "join", owner = hA.id, seat = 3 })
expect(r and not r.ok and r.why == W.kicked, "내려 준 뒤에는 그 의자에 못 앉는다")
-- 싸움(기술 · 맞음 — skillOps · world의 Hurt가 부르는 것)
Ops.fight(sA)
expect(Ops.book.chairs[hA.id] == nil, "싸우면 의자를 접는다")
r = handlers.Cash(pA, "chair", { a = "open", id = CAR, d = 1 })
expect(r and not r.ok and r.left and r.left >= 4 and string.find(r.why, tostring(r.left), 1, true) ~= nil, "싸운 뒤 5초 — 「n초 뒤에」: " .. tostring(r and r.why))
run(R.fight + 0.5)
hA.x, hA.y = x0, y0
r = handlers.Cash(pA, "chair", { a = "open", id = CAR, d = -1 })
expect(r and r.ok and Ops.book.chairs[hA.id].dir == -1, "5초 뒤에는 편다(보는 쪽 = 왼쪽): " .. tostring(r and r.why))
-- 달빛 상점
sB.shop = World.now
r = handlers.Cash(pB, "chair", { a = "join", owner = hA.id, seat = 2 })
expect(r and not r.ok, "달빛 상점 안에서는 못 앉는다")
sB.shop = nil
-- 보스 맵으로 옮겨지면 접힌다 · 거기서는 못 편다
World.jump(pA, "r3b5")
expect(Ops.book.chairs[hA.id] == nil and Ops.book.at[hA.id] == nil, "맵을 옮기면 의자를 접는다")
r = handlers.Cash(pA, "chair", { a = "open", id = CAR, d = 1 })
expect(r and not r.ok and r.why == W.noBoss, "보스 맵에서는 못 편다: " .. tostring(r and r.why))
World.jump(pA, "town")
-- 만화 액자의 대사(10자 · 거르기)
hA.x, hA.y = x0, y0
r = handlers.Cash(pA, "chair", { a = "open", id = "chair_comic", d = 1, say = "  안녕하세요반가워요길게\n" })
expect(r and r.ok, "만화 액자를 편다")
run(0.2)
local cr = Ops.book.chairs[hA.id]
expect(cr and cr.info and cr.info.say == "안녕하세요####길", "대사 = 다듬어 10자 → 로블록스 거르기를 거친 글: " .. tostring(cr and cr.info and cr.info.say))
ca = seen(pB, hA.id)
expect(ca and ca.info and ca.info.say == "안녕하세요####길", "거른 글이 오면 방에 다시 알린다")
-- 이상한 값
for _, bad in { "x", 5, { a = 5 }, { a = "join", owner = "x", seat = {} }, { a = "open", id = {} }, { a = "kick", who = -1 } } do
	local okCall = pcall(handlers.Cash, pB, "chair", bad)
	expect(okCall, "이상한 값에도 멈추지 않는다")
end
-- 같이 앉은 사람이 나간다 · 주인이 나간다
hB.x, hB.y = x0, y0
Chair.stand(Ops.book, hB.id)
r = handlers.Cash(pB, "chair", { a = "join", owner = hA.id, seat = 2 })
World.removePlayer(pB)
expect(Ops.book.at[hB.id] == nil, "같이 앉은 사람이 나가면 자리가 빈다")
World.removePlayer(pA)
expect(Ops.book.chairs[hA.id] == nil, "주인이 나가면 의자가 접힌다")
clean(Ops.book, { [hC.id] = sC.scene }, "서버 — 모두 나간 뒤")
World.removePlayer(pC)

-- ---------- ⑥ 화면의 자리 셈 ----------
MOCK("Client/lune/sprite", {
	new = function(_, id)
		local s = { char = { id = id }, label = { Visible = true, ZIndex = 1 } }
		function s.set() end
		function s.destroy() end
		return s
	end,
	frameAt = function()
		return 1
	end,
	sizeOn = function(v)
		return v
	end,
})
MOCK("Client/lune/ui/ui", { M = { smallLine = 14 }, text = function() return { set = function() end, move = function() end, show = function() end, label = {} } end })
MOCK("Client/lune/overlay", { x = function(v) return v end, y = function(v) return v end, len = function(v) return v end })
local ChairView = req("Client/lune/chairView")
local OWNER, ME, OTHER = 11, 12, 13
local roster = {
	{ id = OWNER, chair = { id = CAR, x = 500, y = 300, d = -1, s = { OWNER, ME, 0, 0 }, t = 7 } },
	{ id = ME, chair = { on = OWNER, k = 2 } },
	{ id = OTHER, chair = false },
}
local view = ChairView.new(nil, nil, ME)
view:setWho(roster)
local recV = { id = CAR, x = 500, y = 300, dir = -1 }
for f = 1, q.frames do
	local tNow = (f - 1) / q.fps + 0.001
	for cls, hxk in CH.heroX do
		local hx, hy, d = view:seat(ME, cls, tNow)
		local sx, sy = Chair.seatPos(recV, 2, f)
		expect(hx == sx + hxk * -1 and hy == sy and d == -1, ("화면의 자리 = 서버의 자리 + heroX(왼쪽을 보면 뒤집힌다) — 장 %d · %s"):format(f, cls))
	end
end
expect(view:sitting(), "화면: 내가 앉아 있다")
expect(view:freeSeatNear(Chair.seatPos(recV, 3), 300) == nil, "앉아 있는 동안은 빈 자리를 고르지 않는다")
local other = ChairView.new(nil, nil, OTHER)
other:setWho(roster)
local o3, k3 = other:freeSeatNear(Chair.seatPos(recV, 3) + 3, 300)
expect(o3 == OWNER and k3 == 3, "곁의 빈 자리(3)를 고른다")
expect(other:freeSeatNear(Chair.seatPos(recV, 3) + R.reach + 5, 300) == nil, "멀면 고르지 않는다")
-- 화면에서 먼저 일어나기
view:leave()
expect(not view:sitting() and view:seat(ME, "riven", 0) == nil, "일어나면 바로 내려선다")
view:setWho(roster)
expect(view:seat(ME, "riven", 0) == nil, "서버가 아직 앉은 것으로 알려도(늦게 온 명단) 내려선 채")
view:setWho({ roster[1] and { id = OWNER, chair = { id = CAR, x = 500, y = 300, d = -1, s = { OWNER, 0, 0, 0 }, t = 7 } }, { id = ME, chair = false } })
view:setWho(roster)
expect(view:sitting(), "서버가 일으킨 뒤 다시 앉으면 다시 앉아 보인다")
-- 주인이 화면에서 먼저 일어나면 의자가 바로 접힌다(같이 앉은 사람도 내려선다)
local own = ChairView.new(nil, nil, OWNER)
own:setWho(roster)
expect(own:seat(ME, "riven", 0) ~= nil, "(준비) 주인의 화면에 같이 앉은 사람")
own:leave()
expect(own:folded(OWNER) and own:seat(ME, "riven", 0) == nil and own:seat(OWNER, "riven", 0) == nil, "주인이 일어나면 그 화면에서 의자가 바로 접힌다")
local junk = ChairView.new(nil, nil, OTHER)
junk:setWho({ { id = 1, chair = { id = "chair_nope", x = 1, y = 1, s = { 1 } } }, { id = 2, chair = { id = CAR, x = "1", y = 1, s = {} } }, { id = 3, chair = 5 } })
expect(next(junk.recs) == nil, "이상한 명단은 그리지 않는다")

-- ---------- ⑦ 놓아 둔 의자(2026-12-21 S831 사용자 "길드하우스에 본인이 가진 의자 배치할수 있게해줘") ----------
--  sim/chair.luau Chair.placeAll: 방에 놓인 의자(주인 자리가 없다 — 자리 1부터 아무나) · 문서에서 빠지거나 옮기면 걷히고 앉은 사람이 내려온다 · 불변식(Chair.check)은 그대로
do
	local ONE = nil -- 자리가 하나뿐인 의자
	for _, q in CH.list do
		if #q.seats == 1 and not ONE then
			ONE = q.id
		end
	end
	expect(ONE ~= nil, "(준비) 자리가 하나인 의자")
	local HOUSE, PRE = "ct_guild#1", "g:G1:"
	local K1, K2 = PRE .. "c1_1", PRE .. "c2_1"
	local bk = Chair.newBook()
	local at = { [7] = HOUSE, [8] = HOUSE, [9] = "town", [10] = "town" }
	local function fine(what)
		local bad = Chair.check(bk, at)
		expect(#bad == 0, what .. ": 자리 표가 맞다 — " .. table.concat(bad, " / "))
	end
	local list = { { key = K1, id = CAR, x = 300, y = 176, dir = 1, t = 10 }, { key = K2, id = ONE, x = 100, y = 176, dir = -1, t = 11, info = { lv = 5, cp = 9 } } }
	local touched = Chair.placeAll(bk, HOUSE, PRE, list, 500)
	local n = 0
	for _ in Chair.placedIn(bk, HOUSE) do
		n += 1
	end
	expect(touched[HOUSE] == true and n == 2 and bk.chairs[K1].placed == true and bk.chairs[K2].dir == -1 and bk.chairs[K2].info.lv == 5, "문서대로 두 의자가 방에 놓인다")
	fine("놓은 뒤")
	expect(next(Chair.placeAll(bk, HOUSE, PRE, list, 501)) == nil, "같은 목록을 다시 맞추면 바뀌는 것이 없다")
	-- 앉기: 주인 자리가 없다 — 자리 1부터 아무나
	local rec = bk.chairs[K1]
	local s1 = Chair.seatPos(rec, 1)
	local ok, why = Chair.join(bk, 7, HOUSE, K1, 1, s1, 176, 502)
	expect(ok, "놓아 둔 의자의 첫 자리에 앉는다: " .. tostring(why))
	local w7 = Chair.whoOf(bk, 7)
	expect(typeof(w7) == "table" and w7.on == K1 and w7.k == 1, "사람 목록의 chair = { on = 그 의자, k = 1 }")
	local ok8 = Chair.join(bk, 8, HOUSE, K1, 1, s1, 176, 503)
	expect(not ok8, "앉은 자리에는 못 앉는다")
	local s2 = Chair.seatPos(rec, 2)
	expect(Chair.join(bk, 8, HOUSE, K1, 2, s2, 176, 503), "둘째 자리에는 앉는다")
	fine("둘이 앉은 뒤")
	expect(not Chair.join(bk, 9, "town", K1, 3, Chair.seatPos(rec, 3), 176, 503), "다른 맵의 사람은 못 앉는다")
	-- 보통 의자(사람이 편 것)의 첫 자리는 전처럼 주인만
	expect(Chair.open(bk, 9, "town", CAR, 500, 300, 1, 504, nil), "(준비) 마을에 편 의자")
	expect(not Chair.join(bk, 10, "town", 9, 1, Chair.seatPos(bk.chairs[9], 1), 300, 505), "사람이 편 의자의 첫 자리(주인)에는 못 앉는다")
	fine("마을의 의자와 함께")
	-- 일어나기: 자리만 빈다(놓인 의자는 그대로)
	local t7 = Chair.stand(bk, 7)
	expect(t7[HOUSE] == true and bk.chairs[K1] ~= nil and bk.chairs[K1].seats[1] == nil and Chair.whoOf(bk, 7) == false, "일어나면 그 자리만 빈다 — 의자는 남는다")
	expect(Chair.join(bk, 7, HOUSE, K2, 1, Chair.seatPos(bk.chairs[K2], 1), 176, 506), "자리가 하나인 놓인 의자에도 앉는다")
	fine("옮겨 앉은 뒤")
	-- 앉은 채 제 의자를 펴면 놓인 자리에서 먼저 일어난다(한 사람은 한 자리만)
	expect(Chair.open(bk, 7, HOUSE, ONE, 200, 176, 1, 507, nil) and bk.chairs[K2].seats[1] == nil and bk.chairs[7] ~= nil, "제 의자를 펴면 놓인 의자의 자리가 빈다")
	fine("제 의자를 편 뒤")
	Chair.stand(bk, 7)
	-- 문서에서 빠졌다 · 옮겼다: 걷히고 앉은 사람이 내려온다
	expect(Chair.join(bk, 7, HOUSE, K1, 1, s1, 176, 508), "(준비) 다시 앉는다")
	local moved = { { key = K1, id = CAR, x = 340, y = 176, dir = 1, t = 20 } }
	local t2 = Chair.placeAll(bk, HOUSE, PRE, moved, 509)
	expect(t2[HOUSE] == true and bk.chairs[K2] == nil and bk.chairs[K1].x == 340 and next(bk.chairs[K1].seats) == nil, "치운 의자는 사라지고 옮긴 의자는 새 자리에 — 앉아 있던 사람은 내려온다")
	expect(Chair.whoOf(bk, 7) == false and Chair.whoOf(bk, 8) == false, "앉아 있던 두 사람의 자리가 비었다")
	fine("옮긴 뒤")
	-- 다른 길드의 의자는 건드리지 않는다 · 방이 새로 열리면(열쇠가 바뀌면) 옛 방의 것은 걷힌다
	Chair.placeAll(bk, "ct_guild#2", "g:G2:", { { key = "g:G2:c5_1", id = ONE, x = 50, y = 176, dir = 1 } }, 510)
	Chair.placeAll(bk, "ct_guild#3", PRE, moved, 511)
	expect(bk.chairs[K1].scene == "ct_guild#3" and bk.chairs["g:G2:c5_1"] ~= nil and bk.chairs["g:G2:c5_1"].scene == "ct_guild#2", "새 방으로 옮겨 놓인다 · 다른 길드의 의자는 그대로")
	expect(bk.chairs[9] ~= nil, "사람이 편 의자는 건드리지 않는다")
	Chair.placeAll(bk, "ct_guild#3", PRE, {}, 512)
	expect(bk.chairs[K1] == nil, "빈 목록이면 모두 걷힌다")
	Chair.placeAll(bk, HOUSE, PRE, { { key = "other", id = CAR, x = 1, y = 1 }, { key = K1, id = "chair_nope", x = 1, y = 1 }, { key = K2, id = CAR, x = "1", y = 1 } }, 513)
	expect(bk.chairs.other == nil and bk.chairs[K1] == nil and bk.chairs[K2] == nil, "꼴이 틀린 줄(다른 머리 · 없는 의자 · 글 좌표)은 놓지 않는다")
	at[7], at[8] = HOUSE, HOUSE
	fine("끝")

	-- 화면(chairView): 길드 화면의 목록으로 놓인 자리를, 사람 목록으로 앉은 사람을
	local ChairView2 = req("Client/lune/chairView")
	local v = ChairView2.new(nil, nil, 7)
	v:setWho({ { id = 7, chair = false }, { id = 8, chair = { on = K1, k = 2 } } })
	expect(next(v.recs) == nil, "놓인 목록을 받기 전에는 그리지 않는다")
	v:setPlaced({ { key = K1, id = CAR, x = 300, y = 176, d = 1, t = 10, info = false }, { key = K2, id = ONE, x = 100, y = 176, d = -1, t = 11, info = { lv = 5, cp = 9 } }, { key = 5, id = CAR, x = 1, y = 1 }, { key = "bad", id = "chair_nope", x = 1, y = 1 } })
	expect(v.recs[K1] ~= nil and v.recs[K2] ~= nil and v.recs.bad == nil and v.recs[K1].s[2] == 8 and v.recs[K1].s[1] == 0, "놓인 의자 둘 · 둘째 자리에 앉은 사람")
	local hx = v:seat(8, "riven", 0)
	expect(hx ~= nil, "놓인 의자에 앉은 다른 사람의 자리를 안다")
	local o1, k1 = v:freeSeatNear(Chair.seatPos({ id = CAR, x = 300, y = 176, dir = 1 }, 1), 176)
	expect(o1 == K1 and k1 == 1, "놓인 의자는 첫 자리부터 고른다")
	local o2, k2 = v:freeSeatNear(Chair.seatPos({ id = ONE, x = 100, y = 176, dir = -1 }, 1), 176)
	expect(o2 == K2 and k2 == 1, "자리가 하나인 놓인 의자도 고른다")
	v:setWho({ { id = 7, chair = { on = K2, k = 1 } }, { id = 8, chair = false } })
	expect(v:sitting() and v.recs[K2].s[1] == 7 and v.recs[K1].s[2] == 0, "새 사람 목록: 내가 앉았다 · 일어난 사람의 자리는 빈다")
	-- 놓아 둔 전광판(2026-12-23 S848 디스코드 제안): 앉은 사람의 값 · 아무도 없으면 꺼져 있다
	v:setPlaced({ { key = K1, id = "chair_board", x = 300, y = 176, d = 1, t = 10, info = { lv = 5, cp = 9 } } })
	v:setWho({ { id = 7, chair = false }, { id = 8, chair = false } })
	expect(v.recs[K1].info == nil, "아무도 앉지 않은 전광판은 꺼져 있다(놓은 사람의 값을 쓰지 않는다)")
	v:setWho({ { id = 7, chair = false }, { id = 8, chair = { on = K1, k = 1, info = { lv = 177, cp = 54321 } } } })
	expect(v.recs[K1].info and v.recs[K1].info.lv == 177 and v.recs[K1].info.cp == 54321, "앉은 사람의 레벨 · 전투력")
	v:setWho({ { id = 7, chair = { on = K1, k = 1, info = { lv = 42, cp = 7 } } }, { id = 8, chair = false } })
	expect(v.recs[K1].info.lv == 42, "다른 사람이 앉으면 그 사람의 값으로")
	v:setPlaced({})
	expect(next(v.recs) == nil and not v:sitting(), "목록이 비면 놓인 의자가 사라진다")
	-- 하우스 꾸미기에서 든 의자의 비친 모습(2026-12-22 S842 — ChairView:preview): 반쯤 투명 · 놓을 수 없는 자리면 붉게 · 다른 의자를 들면 갈음 · 내려놓으면 걷는다 · 놓인 의자 · 앉은 사람의 표는 건드리지 않는다
	do
		local vp = ChairView2.new(nil, nil, 7)
		vp:preview(nil)
		expect(vp.ghost == nil, "든 것이 없으면 아무것도 없다")
		vp:preview(CAR, 120, 336, -1, true, 0)
		local g1 = vp.ghost
		expect(g1 ~= nil and g1.id == CAR and g1.x == 120 and g1.y == 336 and g1.d == -1 and g1.ok == true and g1.sprite.label.ImageTransparency == ChairView2.GHOST_ALPHA and g1.sprite.label.ImageColor3.R == 1 and g1.sprite.label.ImageColor3.G == 1 and g1.sprite.label.ImageColor3.B == 1, "든 의자가 내 발 자리에 반쯤 투명하게 비친다")
		vp:preview(CAR, 130, 336, 1, false, 0.1)
		expect(vp.ghost == g1 and g1.x == 130 and g1.d == 1 and g1.ok == false and g1.sprite.label.ImageColor3 == ChairView2.GHOST_BAD, "같은 의자면 다시 만들지 않고 옮긴다 · 놓을 수 없는 자리면 붉게")
		local gone = false
		g1.sprite.destroy = function()
			gone = true
		end
		vp:preview(ONE, 130, 336, 1, true, 0.2)
		expect(gone and vp.ghost ~= g1 and vp.ghost.id == ONE, "다른 의자를 들면 앞의 것을 걷고 새로 비친다")
		vp:preview("chair_nope", 1, 1, 1, true, 0)
		expect(vp.ghost == nil, "없는 의자는 비치지 않는다")
		vp:preview(ONE, 130, 336, 1, true, 0.2)
		vp:preview(nil)
		expect(vp.ghost == nil and next(vp.recs) == nil, "내려놓으면 걷는다(놓인 의자의 표는 그대로 비어 있다)")
	end
	-- 사람이 편 의자의 첫 자리는 화면에서도 고르지 않는다(전 그대로)
	local v2 = ChairView2.new(nil, nil, 10)
	v2:setWho({ { id = 9, chair = { id = ONE, x = 500, y = 300, d = 1, s = { 0 }, t = 3 } } })
	expect(v2:freeSeatNear(Chair.seatPos({ id = ONE, x = 500, y = 300, dir = 1 }, 1), 300) == nil, "사람이 편 의자의 첫 자리는 고르지 않는다")
end

-- ---------- 그랜드 피아노: 앉은 사람이 건반 쪽을 본다(2026-12-22 S838 사용자 "그랜드 피아노 의자 앉으면 플레이어 반대로 앉아있다 방향이 피아노를 치는 방향으로 앉아야지") ----------
do
	local ChairViewP = req("Client/lune/chairView")
	local piano = nil
	for _, c in CH.list do
		expect(c.face == nil or c.face == -1, c.id .. ": face는 없거나 -1")
		if c.id == "chair_piano" then
			piano = c
		end
	end
	expect(piano ~= nil and piano.face == -1, "그랜드 피아노의 자료에 face = -1(의자가 보는 쪽의 반대)")
	local st = piano.seats[1]
	expect(st.x > piano.foot[1], "(그림) 걸상은 피아노의 오른쪽 — 건반은 그 왼쪽이다: 자리 x " .. tostring(st.x) .. " · 바닥 가운데 " .. tostring(piano.foot[1]))
	for _, dir in { 1, -1 } do
		local v = ChairViewP.new(nil, nil, 21)
		v:setWho({ { id = 21, chair = { id = "chair_piano", x = 500, y = 300, d = dir, s = { 21 }, t = 0 } } })
		for cls, hxk in CH.heroX do
			local hx, hy, d = v:seat(21, cls, 0.001)
			local sx, sy = Chair.seatPos({ id = "chair_piano", x = 500, y = 300, dir = dir }, 1, 1)
			eq(d, -dir, ("그랜드 피아노(의자가 %d쪽): 앉은 사람은 반대쪽(건반)을 본다 — %s"):format(dir, cls))
			expect(hx == sx + hxk * -dir and hy == sy, ("그랜드 피아노: 자리는 그대로 · 직업의 가로 고침만 사람이 보는 쪽으로 — %s"):format(cls))
		end
	end
	-- 앉는 사람은 보고 있던 쪽 그대로 앉는다(2026-12-28 S881 — 제보 「피아노 버그」(클짱): "다른 의자들은 보고 있는 방향으로 앉는데 피아노만 반대 방향으로 앉아요"): 사람을 돌리지 않고 피아노를 뒤집어 놓는다
	for _, c in CH.list do
		for _, dir in { 1, -1 } do
			local bk = Chair.newBook()
			expect(Chair.open(bk, 31, "town", c.id, 500, 300, dir, 0), c.id .. ": 편다")
			local w = ChairViewP.new(nil, nil, 31)
			w:setWho({ { id = 31, chair = Chair.whoOf(bk, 31) } })
			local _, _, fd = w:seat(31, "riven", 0.001)
			eq(fd, dir, ("%s: %d쪽을 보고 펴면 그쪽을 본 채 앉는다"):format(c.id, dir))
		end
	end
	-- 다른 의자는 전 그대로 의자와 같은 쪽
	local v = ChairViewP.new(nil, nil, 22)
	v:setWho({ { id = 22, chair = { id = "chair_teacup", x = 500, y = 300, d = 1, s = { 22 }, t = 0 } } })
	local _, _, d = v:seat(22, "riven", 0.001)
	eq(d, 1, "큰 찻잔: 의자와 같은 쪽을 본다(전 그대로)")
end
