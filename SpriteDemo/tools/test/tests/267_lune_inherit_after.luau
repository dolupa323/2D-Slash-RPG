-- 「달의 계승자」 — 보스 장비를 계승한 뒤의 일들(2026-12-12)
--  사용자: "계승한후에 강화하거나 추옵재설정등 여러 작업할때 문제는없었어? 전투력이나" — 시험 124는 계승의 셈(BossCoin)만 보았다.
--  여기는 서버(world.luau의 Item 요청)로 플레이어처럼 한다: 계승한 장비와 「계승하지 않고 같은 것을 가진」 쌍둥이를 나란히 두고
--   ① 계승: 별만 옮긴다(성능 · 추가 옵션은 받을 장비의 것) · 옮길 장비는 사라진다 · 달돈 · 저장할 것으로 적힌다
--   ② 강화(대장장이): 확률 · 달가루 · 떨어짐 · 파괴가 쌍둥이와 같다 · 실제로 여러 번 눌러 별이 결과대로 · 부서지면 되살리기
--   ③ 윤슬 조각(추가 옵션 재설정): 굴리고 · AFTER 적용 — 별 · 성능은 그대로
--   ④ 장착 · 전투력: 계승한 장비를 끼었을 때와 쌍둥이를 끼었을 때 전투력 · 스탯 공격력이 같다
--   ⑤ 한 번 더 계승(흑빙 → 흑풍 · 바람 주화의 곳) · 잠금 · 나갔다 다시 들어와도 별 · 성능 · 추가 옵션 그대로
shared.LUNE_NOEXTRA = nil -- 추가 옵션을 굴린다(자동 검사의 기본은 끔 — 시험 133처럼 이 시험만 켠다: 게임과 같게)
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local TICK = 1 / 20

local handlers = {}
local sent = {} -- [UserId] = { 이름 = 마지막에 보낸 것 }
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, payload)
		if typeof(player) == "table" and player.UserId then
			sent[player.UserId] = sent[player.UserId] or {}
			sent[player.UserId][name] = payload
		end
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
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names = {}, {}
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end,
	unlock = function() end,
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
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
	logAdd = function() return true end,
	logGet = function() return nil end,
})
local World = req("ServerScriptService/server/lune/modules/world")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Items = req("ReplicatedStorage/shared/lune/sim/items")
local Bag = req("ReplicatedStorage/shared/lune/sim/bag")
local BossCoin = req("ReplicatedStorage/shared/lune/sim/bosscoin")
local Bond = req("ReplicatedStorage/shared/lune/sim/bond")
World.start()
local function run(seconds)
	for _ = 1, math.floor(seconds / TICK + 0.5) do
		World.tick(TICK)
	end
end

-- 플레이어 하나(Lv.190 리븐)
local UID = 26700
local function player(uid: number)
	local name = "계승뒤" .. uid
	return { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
end
local p = player(UID)
handlers.Ready(p)
local made = handlers.Chars(p, "create", "계승뒤" .. UID, "riven")
handlers.Chars(p, "enter", made.id)
World.wake(p)
local s = World.session(p)
local h = s.hero
Hero.setLevel(h, 190, Hero.jobAt(190))
h.hp = h.maxHp
h.money = 100000000
h.dust = 100000000

-- 곳으로 가기: 그 주민 곁에(만나야 열리는 주민은 만난 것으로)
local function npcWhere(test: (any) -> boolean): (string?, any)
	for key, sc in SCENES.scenes do
		for _, n in sc.npcs or {} do
			if n.id and test(n) then
				return key, n
			end
		end
	end
	return nil, nil
end
local function goTo(key: string, n)
	World.jump(p, key)
	s.trust, s.stale = true, nil
	h.x, h.y = n.x, n.y
	Bond.meet(h.bond, n.id)
end
local function item(action: string, ...)
	sent[UID] = {}
	handlers.Item(p, action, ...)
	return (sent[UID] or {}).ItemDone or {}
end
local function u1(setId: string, slot: string): any
	for _, u in Items.data.UNIQUES do
		if u.set == setId and u.slot == slot and (u.who == nil or u.who == "riven") then
			return Items.makeUnique(u.id, Items.data.NORMAL)
		end
	end
	return nil
end
local function add(it)
	expect(Bag.add(h, it) ~= nil, "가방에 넣었다")
	return it
end
local function exText(ex): string
	local t = {}
	for _, e in ex or {} do
		table.insert(t, tostring(e.k) .. "=" .. tostring(e.v))
	end
	return table.concat(t, ",")
end
local function cloneEx(ex)
	local out = {}
	for i, e in ex or {} do
		out[i] = { k = e.k, v = e.v }
	end
	return out
end
-- 쌍둥이: 같은 이름표의 새 장비에 성능 · 별 · 추가 옵션 · 실패 수를 옮겨 적는다(계승하지 않은 것)
local function twinOf(it)
	local t = Items.makeUnique(it.u, Items.data.NORMAL)
	add(t)
	t.q, t.star, t.fails, t.ex, t.nt = it.q, it.star, it.fails, cloneEx(it.ex), it.nt
	return t
end

-- ① 계승: 빼어난 화심 창 ★18 → 보통 흑빙 창 ★0 (도끼 집안의 옛 화로 곁 — 강화에서 떨어짐 · 파괴까지 보려고 낮은 별로)
--  (빼어난 화심 ★22 → 보통 흑빙이면 ★21: 셈만 본다)
eq(BossCoin.inheritStar({ slot = "weapon", stage = 150, q = 5, star = 22, who = "riven", u = "fireheart_weapon_riven" }, { slot = "weapon", stage = 170, q = 3, star = 0, who = "riven", u = "frostcoin_weapon_riven" }), 21, "빼어난 화심 ★22 → 보통 흑빙 ★21(성능까지 넣어 센다)")
local src = add(u1("fireheart", "weapon"))
src.q, src.star = 5, 18
local dst = add(u1("frostcoin", "weapon"))
dst.q, dst.star = 3, 0
expect(#(src.ex or {}) == 3 and #(dst.ex or {}) == 3, ("보스 장비는 추가 옵션 세 줄(가방에 들 때 굴린다) — 화심 %d줄 [%s] · 흑빙 %d줄 [%s]"):format(#(src.ex or {}), exText(src.ex), #(dst.ex or {}), exText(dst.ex)))
local dstEx0 = exText(dst.ex)
local key, smithN = npcWhere(function(n) return n.id == BossCoin.set("frostcoin").npc end)
expect(key ~= nil, "서리 주화의 곳(옛 화로)이 맵에 있다")
goTo(key :: string, smithN)
local money0 = h.money
s.dirty = false
local r = item("inherit", "frostcoin", src.id, dst.id)
expect(r.ok == true, "계승했다: " .. tostring(r.why))
local wantStar = BossCoin.inheritStar({ slot = "weapon", stage = 150, q = 5, star = 18, who = "riven", u = src.u }, { slot = "weapon", stage = 170, q = 3, star = 0, who = "riven", u = dst.u })
expect(wantStar >= 14 and wantStar < 18, "빼어난 화심 ★18 → 보통 흑빙 ★" .. wantStar)
eq(dst.star, wantStar, "계승한 별 = 셈(세기가 같아지는 별)")
expect(Bag.find(h, src.id) == nil, "옮길 장비는 사라졌다")
eq(dst.q, 3, "성능은 받을 장비의 것(보통) 그대로 — 옮기지 않는다")
eq(exText(dst.ex), dstEx0, "추가 옵션은 받을 장비의 것 그대로 — 옮기지 않는다")
eq(dst.fails or 0, 0, "받을 장비의 실패 수 0")
eq(money0 - h.money, BossCoin.inheritCost(170, wantStar), "달돈 = 흑빙 ★" .. wantStar .. "의 값")
expect(s.dirty == true, "계승하면 저장할 것으로 적힌다(1분마다의 저장에 들어간다)")
local bagView = sent[UID] and sent[UID].Bag
expect(bagView ~= nil, "계승한 뒤 화면에 가방을 다시 보냈다")
expect(Items.options(dst).total.atk >= Items.options({ slot = "weapon", stage = 150, q = 5, star = 18, who = "riven", u = src.u }).total.atk, "세기는 줄지 않았다")

-- ② 강화: 쌍둥이와 같은가 · 실제로 눌러 본다
local smithKey, smith = npcWhere(function(n) return Items.data.NPCDO[n.id] == "smith" end)
expect(smithKey ~= nil, "대장장이가 맵에 있다")
goTo(smithKey :: string, smith)
local twin = twinOf(dst)
local function sameInfo(a, b, label)
	local ia = Items.enhanceInfo(a, false, Items.firstFree(h.forged, h.level, a))
	local ib = Items.enhanceInfo(b, false, Items.firstFree(h.forged, h.level, b))
	local same = ia.can == ib.can and ia.ok == ib.ok and ia.fail == ib.fail and ia.boom == ib.boom and ia.dust == ib.dust and ia.drops == ib.drops and ia.sure == ib.sure and ia.first == ib.first
	expect(same, ("%s: 강화 확률 · 값이 쌍둥이와 같다 (★%d 성공 %s 파괴 %s 달가루 %s / ★%d 성공 %s 파괴 %s 달가루 %s)"):format(label, a.star, tostring(ia.ok), tostring(ia.boom), tostring(ia.dust), b.star, tostring(ib.ok), tostring(ib.boom), tostring(ib.dust)))
	local ga = Items.enhanceInfo(a, true, false)
	local gb = Items.enhanceInfo(b, true, false)
	expect(ga.dust == gb.dust and ga.boom == gb.boom and ga.guard == gb.guard, label .. ": 파괴 방지를 켰을 때도 같다")
end
sameInfo(dst, twin, "계승 직후")
local spare = add(u1("frostcoin", "weapon")) -- (부서지면 되살릴 같은 장비)
local tries, booms, oks, drops = 0, 0, 0, 0
for _ = 1, 120 do
	if dst.broken then
		local rr = item("restore", dst.id, spare.id)
		expect(rr.ok == true and not dst.broken, "부서진 계승 장비를 같은 흑빙 창으로 되살렸다: " .. tostring(rr.why))
		spare = add(u1("frostcoin", "weapon"))
	end
	if dst.star >= 22 then
		break
	end
	twin.star, twin.fails, twin.broken = dst.star, dst.fails, dst.broken
	sameInfo(dst, twin, "강화 " .. (tries + 1) .. "번째")
	local before, dust0 = dst.star, h.dust
	local need = Items.enhanceInfo(dst, false, Items.firstFree(h.forged, h.level, dst)).dust
	s.dirty = false
	local er = item("enhance", dst.id, false)
	tries += 1
	expect(er.ok == true, "강화를 눌렀다: " .. tostring(er.why))
	eq(dust0 - h.dust, need, "달가루를 셈만큼 냈다")
	expect(s.dirty == true, "강화하면 저장할 것으로 적힌다")
	local res = er.result
	if res == "ok" then
		oks += 1
		eq(dst.star, before + 1, "붙었다 → 별 +1")
	elseif res == "drop" then
		drops += 1
		eq(dst.star, before - 1, "떨어졌다 → 별 -1")
	elseif res == "boom" then
		booms += 1
		expect(dst.broken == true and dst.star <= 12, "파괴 → 부서진 흔적 · 별은 12 이하")
	else
		eq(dst.star, before, "실패 → 별 그대로")
	end
	eq(dst.q, 3, "강화해도 성능 그대로")
	eq(exText(dst.ex), dstEx0, "강화해도 추가 옵션 그대로")
end
expect(tries >= 1, ("강화를 %d번 눌렀다(붙음 %d · 떨어짐 %d · 파괴 %d)"):format(tries, oks, drops, booms))
print(("[267] 계승한 흑빙 창 강화 %d번 — 붙음 %d · 떨어짐 %d · 파괴 %d · 끝 ★%d"):format(tries, oks, drops, booms, dst.star))
if dst.broken then
	item("restore", dst.id, spare.id)
end

-- ③ 윤슬 조각(추가 옵션 재설정)
local tool = Items.EXTRA.reroll and Items.EXTRA.reroll.id
expect(tool ~= nil, "윤슬 조각이 있다")
Bag.give(h, tool, 3)
local starNow = dst.star
s.dirty = false
local rr = item("reroll", dst.id)
expect(rr.ok == true and rr.result ~= nil, "윤슬 조각을 썼다: " .. tostring(rr.why))
local pick = item("rerollPick", dst.id, "after")
expect(pick.ok == true, "AFTER 적용: " .. tostring(pick.why))
expect(s.dirty == true, "재설정하면 저장할 것으로 적힌다")
eq(dst.star, starNow, "재설정해도 별 그대로")
eq(dst.q, 3, "재설정해도 성능 그대로")
expect(#(dst.ex or {}) == 3, "추가 옵션은 여전히 세 줄")
local dstEx1 = exText(dst.ex)

-- ④ 장착 · 전투력: 계승한 것 = 쌍둥이
twin.star, twin.fails, twin.broken, twin.ex = dst.star, dst.fails, dst.broken, cloneEx(dst.ex)
local base = Hero.power(h)
local e1 = item("equip", dst.id)
expect(e1.ok == true, "계승한 장비를 끼었다: " .. tostring(e1.why))
local pw1, atk1 = Hero.power(h), Hero.spec(h).atk
expect(pw1 > base, ("끼면 전투력이 오른다 %d → %d"):format(base, pw1))
local self1 = sent[UID] and sent[UID].Self
local e2 = item("equip", twin.id)
expect(e2.ok == true, "쌍둥이로 바꿔 끼었다: " .. tostring(e2.why))
local pw2, atk2 = Hero.power(h), Hero.spec(h).atk
eq(pw1, pw2, "전투력: 계승한 장비 = 계승하지 않은 같은 장비")
eq(atk1, atk2, "스탯 공격력: 계승한 장비 = 계승하지 않은 같은 장비")
expect(self1 ~= nil, "끼면 「나」를 화면에 보낸다(전투력 줄)")
item("unequip", "weapon")

-- ⑤ 한 번 더 계승(흑빙 → 흑풍) · 잠금 · 나갔다 다시 들어오기
local wind = add(u1("windcoin", "weapon"))
wind.q = 4
local windEx = exText(wind.ex)
local wKey, wNpc = npcWhere(function(n) return n.id == BossCoin.set("windcoin").npc end)
expect(wKey ~= nil, "바람 주화의 곳(옛 대장간)이 맵에 있다")
goTo(wKey :: string, wNpc)
local want = BossCoin.inheritStar(dst, wind)
local r2 = item("inherit", "windcoin", dst.id, wind.id)
expect(r2.ok == true, "흑빙 → 흑풍 계승: " .. tostring(r2.why))
eq(wind.star, want, "흑풍의 별 = 셈")
expect(Bag.find(h, dst.id) == nil, "계승한 흑빙도 다시 옮기면 사라진다")
eq(wind.q, 4, "흑풍의 성능 그대로")
eq(exText(wind.ex), windEx, "흑풍의 추가 옵션 그대로")
local lk = item("lock", "gear", select(3, Bag.find(h, wind.id)), true)
expect(lk.ok == true and wind.lock == true, "잠갔다: " .. tostring(lk.why))
local keep = { star = wind.star, q = wind.q, ex = exText(wind.ex), u = wind.u, id = wind.id }
World.removePlayer(p)
expect(disk[UID] ~= nil, "나갈 때 저장했다")
local p2 = player(UID)
handlers.Ready(p2)
handlers.Chars(p2, "enter", made.id)
World.wake(p2)
local s2 = World.session(p2)
local again
for _, it in s2.hero.gear do
	if it and it.u == keep.u then
		again = it
	end
end
expect(again ~= nil, "다시 들어와도 흑풍 창이 가방에 있다")
if again then
	eq(again.star, keep.star, "다시 들어와도 별 그대로")
	eq(again.q, keep.q, "다시 들어와도 성능 그대로")
	eq(exText(again.ex), keep.ex, "다시 들어와도 추가 옵션 그대로")
	expect(again.lock == true, "다시 들어와도 잠금 그대로")
end
local hasTwin = false
for _, it in s2.hero.gear do
	if it and it.u == dst.u and exText(it.ex) == dstEx1 then
		hasTwin = true
	end
end
expect(hasTwin, "쌍둥이(재설정한 추가 옵션을 적어 둔 흑빙 창)도 그대로")
run(0.2)
World.removePlayer(p2)

finish()
