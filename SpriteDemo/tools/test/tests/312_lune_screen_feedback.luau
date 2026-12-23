-- 디스코드 의견에서 사용자가 좋다고 답한 셋을 진짜 게임 전체에서(2026-12-23 S849 — tools/test/screen_game.luau)
--  ① 무니의 수정 수호령: 부르면 버프 줄에 남은 초가 뜨고, 그 칸을 오른쪽 클릭하면 화면 · 서버에서 거둔다 · 다른 무니가 거두면 내 화면에서도 사라진다(「무니 수정수호령」 12-07)
--  ② 개인 연무장의 「다시 쓰기 초기화」: 그 방에서만 스킬의 다시 쓰기가 모두 풀린다(「허수아비」 12-13) — 마을 · 길드 보스의 방에서는 서버가 받지 않는다
--  ③ 경매장 「판매 등록」의 목록 위의 분류 단추: 구매 탭과 같은 분류 + 「전체」(「경매장」 12-11)
local g = SCREEN_GAME({ seed = 312, who = "mooni", levels = { mooni = 155, riven = 60, reaper = 45, axion = 45, salamander = 45 } })
local rig, state, World, Windows, Input = g.rig, g.state, g.World, g.Windows, g.Input
local session = g.session
local ME = rig.player
local Hud = g.creq("Client/lune/hud")
local function tap(key: string)
	rig.key(key, true)
	rig.run(1 / 30)
	rig.key(key, false)
end
local function closeAll()
	for _, w in Windows.all() do
		if Windows.isOpen(w.id) then
			Windows.close(w.id)
		end
	end
	rig.run(0.3)
end
local function press(name: string): boolean
	local b = g.findButton(name)
	if not b then
		return false
	end
	rig.press(b.x, b.y)
	rig.run(0.6)
	return true
end
rig.run(3)
World.jump(ME, "town")
rig.run(4)
closeAll()
local h = session().hero
local SLOT1 = Input.BIND["slot:1"].Name

-- ① 수정 수호령
local function guards(who): number -- 서버에 놓인 수
	local n = 0
	for _, p in World.room(session().scene).placed or {} do
		if p.skill == "mn_guard" and p.owner == who then
			n += 1
		end
	end
	return n
end
local function buffAt(): number? -- 버프 줄의 수호령 칸
	for i, b in Hud.buffList or {} do
		if string.find(b.pic, "mn_guard", 1, true) then
			return i
		end
	end
	return nil
end
expect((h.skills.mn_guard or 0) > 0, "수호령을 배웠다")
expect(buffAt() == nil, "부르기 전에는 버프 줄에 없다")
state.slots[1] = "mn_guard"
tap(SLOT1)
rig.run(1)
expect(guards(h) == 1, "수호령을 불렀다 " .. guards(h))
local i = buffAt()
expect(i ~= nil and string.find(Hud.buffList[i].text, "5%d초") ~= nil, "버프 줄에 남은 초가 뜬다 " .. tostring(i and Hud.buffList[i].text))
expect(i ~= nil and Hud.buffOff(i), "그 칸을 오른쪽 클릭")
rig.run(0.5)
expect(guards(h) == 0, "서버에서 거뒀다")
expect(buffAt() == nil and state.cast:summonLeft(state.actor, "mn_guard") == 0, "화면에서도 사라졌다")
table.clear(h.cds)
table.clear(state.cds)
tap(SLOT1)
rig.run(1)
expect(guards(h) == 1 and buffAt() ~= nil, "다시 부를 수 있다")
-- 다른 무니
do
	local o = g.addOther(900777, "mooni", "이웃")
	World.jump(o.p, "town")
	rig.run(3)
	local oh = World.session(o.p).hero
	rig.from(o.p, "Skill", "mn_guard", 1, oh.x, oh.y, 1, 0)
	rig.run(1)
	local a = state.cast.actors[oh.id]
	expect(guards(oh) == 1 and a ~= nil and state.cast:summonLeft(a, "mn_guard") > 50, "이웃의 수호령이 내 화면에 있다")
	rig.from(o.p, "BuffOff", "mn_guard")
	rig.run(0.5)
	expect(guards(oh) == 0 and a ~= nil and state.cast:summonLeft(a, "mn_guard") == 0, "이웃이 거두면 내 화면에서도 사라진다")
	expect(guards(h) == 1 and buffAt() ~= nil, "내 것은 그대로")
end

-- ② 다시 쓰기 초기화
local function cool(): boolean -- 화면 · 서버 모두 도는 중인가
	return (h.cds.mn_smash or 0) > World.now and (state.cds.mn_smash or 0) > state.clock
end
local function setCool()
	h.cds.mn_smash = World.now + 100
	state.cds.mn_smash = state.clock + 100
	session().cds = { x1 = World.now + 50 }
end
setCool()
expect(g.findButton("Do_dojoCd") == nil, "마을에는 단추가 없다")
rig.from(ME, "DojoCd")
rig.run(0.5)
expect(cool(), "마을에서는 서버가 받지 않는다")
World.jump(ME, "in_dojo")
rig.run(4)
closeAll()
setCool()
rig.run(0.2)
expect(cool(), "연무장에서 다시 쓰기가 도는 중")
expect(press("Do_dojoCd"), "「다시 쓰기 초기화」 단추가 있다")
expect((h.cds.mn_smash or 0) <= World.now and (state.cds.mn_smash or 0) <= state.clock and session().cds == nil, "화면 · 서버의 다시 쓰기가 모두 풀렸다")
World.jump(ME, "in_gboss")
rig.run(4)
if World.room(session().scene).scene.gboss then
	setCool()
	expect(g.findButton("Do_dojoCd") == nil, "길드 보스의 방에는 단추가 없다")
	rig.from(ME, "DojoCd")
	rig.run(0.5)
	expect((h.cds.mn_smash or 0) > World.now, "길드 보스의 방에서는 서버가 받지 않는다")
end

-- ③ 판매 등록의 분류
World.jump(ME, "town")
rig.run(4)
closeAll()
local View = g.creq("ReplicatedStorage/shared/lune/ui/auctionView")
local Market = g.creq("ReplicatedStorage/shared/lune/sim/market")
state.openWin("auction")
rig.run(1.5)
expect(Windows.isOpen("auction"), "경매장")
local cats = View.pickCats()
expect(#cats == #Market.cats() + 1 and cats[1].id == "all", "분류 = 전체 + 구매 탭의 분류")
local all, sum = View.sellables(state.bag), 0
for k = 2, #cats do
	sum += #View.sellables(state.bag, cats[k].id)
end
expect(#all > 0 and sum == #all, ("분류를 다 더하면 전체와 같다 %d · %d"):format(sum, #all))
expect(#View.sellables(state.bag, "all") == #all, "「전체」 = 모두")
for _, e in View.sellables(state.bag, "weapon") do
	expect(e.it.slot == "weapon", "무기 분류에는 무기만")
end
for _, e in View.sellables(state.bag, "use") do
	expect(e.it.item ~= nil and e.tab == "use", "소비 분류에는 소비만")
end
expect(#rig.order == 0, "화면 · 서버 오류 없음 " .. #rig.order)
g.close()
