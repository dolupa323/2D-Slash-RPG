-- 불편 점검(2026-12-27 S868 — 사용자 「종합점검하고 유저가 불편해할만한 사안들 불편한 ui 등 종합점검하고 고쳐」)에서 고친 것을 진짜 게임 전체에서(tools/test/screen_game.luau)
--  ① 교환 불가 윤슬 조각만 있어도 「사용」으로 든다 ② 잠금 단추가 바로 「잠금 풀기」로 ③ 여러 개 분해의 「모두」가 빼는 것 ④ 같은 스킬의 젬은 자리를 바꾼다 ⑤ 달돈 주머니 여러 개 사용
--  ⑥ 초기화 → 다시 찍으면 스킬이 있던 칸으로 ⑦ PC: 공격 키를 누르고 있으면 이어 쓴다 ⑧ 온 세계의 사냥터 추천 · 퀘스트 창의 길찾기 ⑨ 겹치는 창은 뒤 창을 감춘다(좁은 화면)
--  ⑩ 초대 상자는 창 위 ⑪ 싸우는 보스 방의 문은 한 번 더 묻는다 ⑫ 연습은 다른 보스에서 풀린다 ⑬ 캐릭터 선택은 한 번 더 ⑭ 공지는 가장 새것부터 ⑮ 채팅 크기 · 알리미 크기 저장
local g = SCREEN_GAME({ seed = 330, who = "riven", levels = { axion = 45, riven = 155, reaper = 118, salamander = 200, mooni = 60 } })
local rig, state, World, Windows, Input = g.rig, g.state, g.World, g.Windows, g.Input
local session = g.session
local ME = rig.player
local Bag = g.sreq("ReplicatedStorage/shared/lune/sim/bag")
local Items = g.sreq("ReplicatedStorage/shared/lune/sim/items")
local Gem = g.sreq("ReplicatedStorage/shared/lune/sim/gem")
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local WM = g.creq("ReplicatedStorage/shared/lune/ui/worldmap")
local GearPick = g.creq("Client/lune/ui/gearPick")
local BagWindow = g.creq("Client/lune/ui/bagWindow")
local PT = g.creq("Client/modules/ui/pixelText")
local Guide = g.creq("Client/lune/guide")
local function closeAll()
	for _ = 1, 8 do
		if not Windows.closeTop() then
			break
		end
	end
	rig.run(0.3)
end
local function button(name: string)
	return g.findButton(name)
end
local function press(name: string): boolean
	local b = button(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(0.6)
	return true
end
-- 그 글이 적힌 단추를 누른다
local function pressText(text: string): boolean
	local seen = PT.Texts()
	for _, b in rig.buttons() do
		for _, k in b.t.Parent:GetChildren() do
			if seen[k] == text then
				rig.press(b.x, b.y)
				rig.run(0.6)
				return true
			end
		end
	end
	return false
end
local function written(text: string): boolean -- 화면에 그려 둔 글 가운데 있는가
	for _, t in PT.Texts() do
		if t == text then
			return true
		end
	end
	return false
end
rig.run(3)
World.jump(ME, "town")
rig.run(4)
closeAll()
local h = session().hero

-- ① ② ③ ④ ⑤ 가방 ---------------------------------------------------
local function clearTab(tab: string)
	for i = 1, Bag.size(h) do
		h[tab][i] = false
	end
end
clearTab("gear")
clearTab("use")
local NT = nil
for _, id in Items.useOrder(Items.EXTRA.reroll.id) do
	if id ~= Items.EXTRA.reroll.id then
		NT = id
	end
end
expect(NT ~= nil, "교환 불가 윤슬 조각이 자료에 있다 " .. tostring(NT))
Bag.give(h, NT, 3)
local function gearOf(slot: string, stage: number, star: number, class: string?)
	local it = Items.make(slot, stage, 2, class or "riven")
	it.star = star
	Bag.add(h, it)
	return it
end
local future = gearOf("hat", 170, 0)
local plain = gearOf("hat", 10, 0)
local starred = gearOf("hat", 10, 5)
local other = gearOf("weapon", 150, 0, "axion")
local unique = Items.makeUnique((function()
	for _, u in Items.data.UNIQUES do
		if u.stage <= 100 then
			return u.id
		end
	end
	return nil
end)())
if unique then
	Bag.add(h, unique)
end
local skills = Gem.skills("riven")
h.gems = Gem.unpack(nil)
local low, high = Gem.make("riven", skills[1], 2), Gem.make("riven", skills[1], 5)
h.gems[1] = low
Gem.refresh(h)
Bag.add(h, high)
rig.from(ME, "Item", "none") -- (서버가 지금의 가방을 다시 보낸다)
rig.run(1)
Windows.open("bag", nil, true)
rig.run(0.8)
-- ③ 셈
do
	local bag, me = state.bag, state.me
	local function keep(it): boolean
		for i = 1, bag.size do
			local v = bag.gear[i]
			if v and v.id == it.id then
				return BagWindow.bulkKeep(me, bag, v)
			end
		end
		error("가방에 없다")
	end
	expect(keep(future), "레벨이 되면 낄 장비(Lv.170)는 「모두」가 빼 둔다")
	expect(keep(starred), "강화한 장비도")
	expect(not keep(plain), "낮은 장비는 고른다")
	expect(not keep(other), "다른 직업의 장비는 고른다")
	if unique then
		expect(keep(unique), "이름 있는 장비도 빼 둔다")
	end
	expect(keep(high), "젬도")
	local warn = BagWindow.bulkWarn(bag, { [starred.id] = true, [plain.id] = true })
	eq(#warn, 1, "강화한 것이 들어 있으면 붉은 줄 하나")
end
-- ④ 같은 스킬의 젬
do
	local at, twin = BagWindow.gemTwin(state.bag, { g = high.g, who = high.who, lv = high.lv })
	eq(at, 1, "낮은 젬이 낀 칸과 바꾼다")
	eq(twin and twin.lv, 2, "지금 낀 젬의 레벨")
	eq((BagWindow.gemTwin(state.bag, { g = high.g, who = high.who, lv = 1 })), nil, "더 낮은 젬이면 바꾸지 않는다")
	rig.from(ME, "Item", "gemOn", high.id, at)
	rig.run(0.6)
	eq(h.gems[1] and h.gems[1].lv, 5, "높은 젬이 그 칸에")
	eq(h.gems[2], false, "다른 칸에 하나 더 끼워지지 않는다")
	local back = 0
	for i = 1, Bag.size(h) do
		if h.gear[i] and Items.isGem(h.gear[i]) and h.gear[i].lv == 2 then
			back += 1
		end
	end
	eq(back, 1, "낮은 젬은 가방으로")
end
-- ② 잠금
do
	local bag = state.bag
	local cell = nil
	for i = 1, bag.size do
		if bag.gear[i] and bag.gear[i].id == plain.id then
			cell = i
		end
	end
	local n = 0
	for _, b in rig.buttons() do
		if string.find(rig.fullName(b.t), "Window_bag", 1, true) and string.find(rig.fullName(b.t), "Cell", 1, true) then
			n += 1
			if n == cell then
				rig.press(b.x, b.y)
				rig.run(0.8)
				break
			end
		end
	end
	expect(pressText("잠금"), "상세 판의 「잠금」을 누른다")
	rig.run(0.5)
	local it = Bag.find(h, plain.id)
	expect(it.lock == true, "서버: 잠겼다")
	expect(pressText("잠금 풀기") or pressText("잠금 해제"), "단추가 바로 「풀기」로 바뀌어 다시 누를 수 있다")
	expect(not it.lock, "서버: 풀렸다")
end
-- ① 윤슬 조각
do
	closeAll()
	Windows.open("bag", nil, true)
	rig.run(0.8)
	expect(Bag.countIn(state.bag, Items.EXTRA.reroll.id) == 0 and Bag.countUse(state.bag, Items.EXTRA.reroll.id) == 3, "교환 불가 조각만 셋")
	expect(pressText("소비"), "소비 탭")
	expect(press("Window_bag.Window.Body.Grid") or press("Cell"), "조각이 든 칸")
	expect(pressText("사용"), "「사용」을 누른다")
	expect(GearPick.active(), "들고 있는 채로 남는다(장비를 누르기를 기다린다)")
	GearPick.stop()
	rig.run(0.3)
end
-- ⑤ 여러 개 사용
do
	local money = nil
	for _, d in Items.data.GOODS do
		if d.kind == "bmMoney" then
			money = d
			break
		end
	end
	expect(money ~= nil, "달돈 주머니가 있다")
	Bag.give(h, money.id, 7)
	local was = h.money
	rig.from(ME, "Item", "useMany", money.id, 5)
	rig.run(0.6)
	eq(h.money - was, money.amount * 5, "다섯 개의 달돈이 한 번에")
	eq(Bag.count(h, money.id), 2, "다섯 개만 줄었다")
	rig.from(ME, "Item", "useMany", money.id, 50)
	rig.run(0.6)
	eq(h.money - was, money.amount * 7, "가진 것보다 많이 청하면 가진 만큼")
	eq(Bag.count(h, money.id), 0, "다 썼다")
	rig.from(ME, "Item", "useMany", NT, 1)
	rig.run(0.6)
	eq(Bag.count(h, NT), 3, "다른 물건은 이 길로 쓰이지 않는다")
end
closeAll()

-- ⑥ 초기화 → 다시 찍기 ------------------------------------------------
do
	local before = table.clone(h.slots)
	local placed = {}
	for i, id in h.slots do
		if typeof(id) == "string" and (h.skills[id] or 0) > 0 then
			placed[id] = i
		end
	end
	expect(next(placed) ~= nil, "칸에 스킬이 놓여 있다")
	rig.from(ME, "SkillReset")
	rig.run(0.6)
	rig.from(ME, "SkillAuto")
	rig.run(0.8)
	for id, i in placed do
		if (h.skills[id] or 0) > 0 then
			eq(h.slots[i], id, "다시 배운 스킬이 있던 칸으로 " .. id)
		end
	end
	eq(#h.slots, #before, "칸의 수는 그대로")
	-- 화면도 따라온다
	rig.run(0.6)
	for id, i in placed do
		if (h.skills[id] or 0) > 0 then
			eq(state.slots[i], id, "화면의 칸도 " .. id)
		end
	end
end

-- ⑦ 누르고 있기 --------------------------------------------------------
do
	World.jump(ME, "r5a1")
	rig.run(5)
	closeAll()
	local slot = nil
	for i, id in state.slots do
		if typeof(id) == "string" and state.repeats(id) and not slot then
			slot = i
		end
	end
	expect(slot ~= nil, "이어 쓰는 스킬이 칸에 있다")
	local key = Input.BIND["slot:" .. slot].Name
	local casts, last = 0, nil
	rig.key(key, true)
	for _ = 1, 90 do
		rig.run(1 / 30)
		local sk = state.skill
		if sk ~= nil and sk ~= last then
			casts += 1
		end
		last = sk
	end
	rig.key(key, false)
	expect(casts >= 2, "키를 3초 누르고 있으면 두 번 넘게 나간다 — " .. casts)
	rig.run(2)
	local after = 0
	last = nil
	for _ = 1, 45 do
		rig.run(1 / 30)
		if state.skill ~= nil and state.skill ~= last then
			after += 1
		end
		last = state.skill
	end
	eq(after, 0, "떼면 멈춘다")
end

-- ⑧ 사냥터 추천 --------------------------------------------------------
do
	local rid, id = WM.best(92)
	eq(rid, "r3", "Lv.92 = 화롯골")
	eq(WM.naviKey(rid, id), "map:r3d1", "분화구")
	local rid2, id2 = WM.best(200)
	eq(rid2 .. "/" .. id2, "r11/r11d3", "Lv.200 = 검은 잎 숲")
	eq((WM.best(92, function(key)
		return string.sub(key, 1, 2) ~= "r3"
	end)), "sea", "갈 수 없는 지역은 건너뛴다")
	for lv = 1, 200 do
		local r, n = WM.best(lv)
		local lo, hi = nil, nil
		if r then
			lo, hi = WM.levels(WM.node(r, n))
		end
		expect(lo ~= nil and lo <= lv and lv - hi <= 10, ("Lv.%d의 추천은 경험치가 깎이지 않는 곳 %s"):format(lv, tostring(lo)))
	end
	local QW = g.creq("Client/lune/ui/questWindow")
	local hunt = QW.huntSpot(state.quests or {}, 155, state.sceneKey)
	expect(hunt ~= nil and hunt.text ~= "", "퀘스트 창의 지금 레벨의 사냥터 — " .. tostring(hunt and hunt.text))
end

-- ⑩ 초대 상자 · ⑬ 캐릭터 선택 · ⑭ 공지 · ⑮ 저장 ------------------------
do
	local Hud = g.creq("Client/lune/partyHud")
	Windows.open("skill", nil, true)
	rig.run(0.6)
	Hud.ask({ from = 1, name = "시험친구" })
	rig.run(0.3)
	expect(button("PartyAsk") ~= nil, "스킬 창이 열려 있어도 초대 상자의 단추가 눌린다")
	Hud.ask(nil)
	closeAll()
	local FA = g.creq("Client/lune/friendAsk")
	local said = {}
	for i = 1, 3 do
		FA.show(Guide.askLayer(), { name = "친구" .. i, key = "k" .. i, level = 10 }, function(what, key)
			table.insert(said, what .. key)
		end)
	end
	rig.run(0.3)
	expect(press("FriendAsk") and press("FriendAsk") and press("FriendAsk"), "밀린 신청 셋이 차례로 뜬다")
	eq(#said, 3, "셋 모두 답했다")
	expect(FA.prompt == nil, "다 답하면 사라진다")

	expect(state.askSelect ~= nil, "캐릭터 선택은 묻는 길로")
	state.askSelect()
	rig.run(0.5)
	expect(not g.atTitle(), "한 번으로는 나가지 않는다")
	-- 물음 상자(2026-12-28 S881 — 제보 "한번누르면 전체 창이 꺼지면서 다시 전체창 다시 켜서 눌러야해요"): 메뉴를 다시 열지 않고 그 자리에서 답한다
	expect(press("LeaveAsk.Box.Panel.Stay") or press("Stay"), "「취소」를 누른다")
	rig.run(0.3)
	expect(g.ui():FindFirstChild("LeaveAsk") == nil and not g.atTitle(), "취소하면 상자만 사라진다")
	state.askSelect()
	rig.run(0.3)
	expect(g.findButton("Leave") ~= nil, "다시 부르면 「나가기」가 있다")
	rig.press(rig.view.X * 0.3, rig.view.Y * 0.5) -- (상자 밖)
	rig.run(0.3)
	expect(g.ui():FindFirstChild("LeaveAsk") == nil and not g.atTitle(), "상자 밖을 눌러도 닫힌다")

	local NW = g.creq("Client/lune/ui/noticeWindow")
	NW.picked = nil
	Windows.open("notice", nil, true)
	rig.run(0.6)
	local newest
	for _, n in NW.LIST do
		if n.id == NW.newest() then
			newest = n
		end
	end
	expect(written(newest.at), "공지를 열면 가장 새 글이 펼쳐진다 " .. newest.at)
	closeAll()

	local Account = g.sreq("ReplicatedStorage/shared/lune/sim/account")
	local base = { music = 5, sfx = 5, on = true }
	local v = Account.cleanSound({ music = 5, sfx = 5, on = true, chatBig = true, chatMin = true, questSize = 2 })
	expect(v.chatBig == true and v.chatMin == true and v.questSize == 2, "채팅 크기 · 알리미 크기를 저장한다")
	local v0 = Account.cleanSound(base)
	expect(v0.chatBig == nil and v0.questSize == nil, "처음 값은 적지 않는다")
	expect(Account.cleanSound({ music = 5, sfx = 5, on = true, questSize = 9 }).questSize == nil, "이상한 값은 버린다")
end

-- ⑯ 글 속의 ↑: WASD는 W · 폰은 「상호작용 단추」 · 방향키는 그대로 -------
do
	local said = "문 앞에서 ↑ 키를 누르면 지나가요."
	local keep = Input.BIND.up
	Input.BIND.up = nil
	eq(Input.upShow(said), said, "방향키 타입은 그대로")
	Input.BIND.up = { Name = "W" }
	eq(Input.upShow(said), "문 앞에서 W 키를 누르면 지나가요.", "WASD 타입은 W")
	Input.BIND.up = keep
end

-- ⑫ 연습 ---------------------------------------------------------------
do
	local WW = g.creq("Client/lune/ui/weeklyWindow")
	Windows.open("weekly", "blackclaw", true)
	rig.run(0.5)
	WW.practice = true
	closeAll()
	Windows.open("weekly", "blackclaw", true)
	rig.run(0.5)
	expect(WW.practice == true, "같은 보스를 다시 열면 고른 것이 남는다")
	closeAll()
	Windows.open("weekly", "sandtail", true)
	rig.run(0.5)
	expect(WW.practice == false, "다른 보스에서는 [연습]이 풀려 있다")
	closeAll()
end

-- ⑰ 던전: 함께 못 들어가는 파티원의 까닭 · 쓰러지면 그 문 앞으로(오늘 횟수는 그대로) -----------------
do
	local Rift = g.sreq("ReplicatedStorage/shared/lune/sim/rift")
	h = session().hero
	local tier = nil
	for _, t in Rift.DUNGEON.tiers do
		if 92 >= t.lv and 92 <= t.lvMax then
			tier = t
		end
	end
	local keepLevel = h.level
	h.level = 92
	h.quests[tier.quest] = { done = true, c = {} }
	World.jump(ME, tier.door.scene)
	rig.run(2)
	h.x = tier.door.x
	g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", ME, tier.door.x, h.y)
	rig.run(1)
	local o = g.addOther(900401, "mooni", "옆친구")
	World.jump(o.p, tier.door.scene)
	rig.run(1)
	rig.from(ME, "Party", "invite", 900401)
	rig.run(0.5)
	rig.from(o.p, "Party", "accept")
	rig.run(0.5)
	local res = rig.from(ME, "Rift", "enter", tier.id, true)
	rig.run(1)
	expect(res ~= nil and res.ok ~= true and string.find(res.why, o.name, 1, true) ~= nil, "누가 왜 못 들어가는지 — " .. tostring(res and res.why))
	res = rig.from(ME, "Rift", "enter", tier.id, false)
	rig.run(4)
	expect(res.ok and Rift.tierOfKey(session().scene) == tier, "혼자 들어갔다 " .. session().scene)
	eq(state.deathHint(), "rift", "쓰러지면 「문 앞으로 나간다」는 안내")
	h.invuln = 0
	Hero.hurt(h, 1e12, true)
	rig.run(3)
	rig.from(ME, "Return")
	rig.run(3)
	expect(h.alive and g.SCENES.base(session().scene) == tier.door.scene and math.abs(h.x - tier.door.x) <= 60, ("던전의 문 앞에서 일어난다 %s %.0f"):format(session().scene, h.x))
	expect(not ((h.rift or {}).dungeon and h.rift.dungeon[tier.id]), "오늘 횟수는 줄지 않았다")
	rig.from(ME, "Party", "leave")
	rig.run(0.5)
	h.level = keepLevel
end

-- ⑪ 싸우는 방의 문 -----------------------------------------------------
do
	h = session().hero
	h.level, h.god = 190, true
	local claw = g.Weekly.boss("blackclaw")
	World.enterWeekly({ session() }, claw, "normal", true)
	rig.run(8)
	local room = session().scene
	expect(string.find(room, "#w", 1, true) ~= nil, "보스 방")
	local sc = g.SCENES.scenes[room]
	local door = sc.portals[1]
	h.x, h.y = door.x, door.y
	g.sreq("ReplicatedStorage/shared/lune/net/net").FireClient("Warp", ME, door.x, door.y)
	rig.run(2.5) -- (막 옮겨진 자리의 문은 1초 동안 잡지 않는다)
	local up = Input.BIND.up.Name
	rig.key(up, true)
	rig.run(0.1)
	rig.key(up, false)
	rig.run(0.4)
	expect(Guide.toastNow ~= nil and string.find(Guide.toastNow, "돌아올 수 없다", 1, true) ~= nil, "까닭이 뜬다 — " .. tostring(Guide.toastNow))
	rig.run(3.2)
	eq(session().scene, room, "한 번 ↑로는 나가지 않는다")
	for _ = 1, 2 do
		rig.key(up, true)
		rig.run(0.1)
		rig.key(up, false)
		rig.run(0.5)
	end
	rig.run(6)
	expect(session().scene ~= room, "이어서 두 번 누르면 나간다 " .. session().scene)
end
for _, key in rig.order do
	expect(false, "화면 오류: " .. string.sub(tostring(key), 1, 300))
end
g.close()
