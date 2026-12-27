-- 방을 새로 그린 사람에게 이어지는 것 둘 + 보스 입장의 쿨타임(2026-12-27 S871)
--  ① 파티원이 놓아 둔 오래 남는 것: 치유의 샘 · 달의 요람 · 수정 수호령(무니) · 저승문(리퍼) — 되살아난 화면에도 남은 초만큼 · 이미 본 것은 겹치지 않는다
--     (사용자 "또이런거 없어? 화면은안그려주고 서버만보내는 버그현상?")
--  ② 종지기 「거꾸로 도는 바늘」의 예고
--  ③ 보스에 들어가면 스킬의 쿨타임이 모두 돌아와 있다(사용자 "그냥 보스 들어가면 다 쿨타임 돌아있는상태이면 안되는거야?")
local g = SCREEN_GAME({ seed = 336, who = "riven", levels = { riven = 195, mooni = 195, reaper = 195 } })
local rig, state, World, Weekly = g.rig, g.state, g.World, g.Weekly
local ME = rig.player
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local Awaken = g.sreq("ReplicatedStorage/shared/lune/sim/awaken")
rig.run(3)
World.jump(ME, "town")
rig.run(3)
local mooni = g.addOther(900336, "mooni", "샘")
local reaper = g.addOther(900337, "reaper", "문")
local function S(p)
	return World.session(p)
end
local A, M, R = S(ME), S(mooni.p), S(reaper.p)
for _, s in { A, M, R } do
	while s.hero.level < 195 do
		Hero.gainXp(s.hero, 1e12)
	end
	Hero.advanceAll(s.hero)
end

-- ---- ③ 입장의 쿨타임 ----
local aw = Awaken.idOf("riven")
A.hero.cds[aw], A.hero.cds["rv_chain"], A.hero.cds["rv_smoke"] = World.now + 55, World.now + 40, World.now + 300
A.cds = { rv_fan = World.now + 9 }
M.hero.cds["mn_plant_g"] = World.now + 30
rig.run(0.2)
for id, at in A.hero.cds do
	state.cds[id] = state.clock + (at - World.now)
end
state.cds.rv_fan = state.clock + 9
World.enterWeekly({ A, M, R }, Weekly.boss("bellringer"), "normal", true)
rig.run(6)
eq(next(A.hero.cds), nil, "서버: 쿨타임이 모두 비었다")
expect(A.cds == nil or next(A.cds) == nil, "서버: 1차 기술도")
eq(next(M.hero.cds), nil, "같이 들어간 파티원도")
local busy = 0
for _, at in state.cds do
	if at > state.clock then
		busy += 1
	end
end
eq(busy, 0, "화면: 칸이 모두 돌아와 있다")
local room = World.room(A.scene)
expect(string.find(A.scene, "#w", 1, true) ~= nil and M.scene == A.scene and R.scene == A.scene, "셋이 같은 방에 있다")
-- 각성기를 쓰고 진 뒤 바로 다시 들어가도 돌아와 있다(잠금 99999초가 남지 않는다)
Awaken.used(room, A.hero, aw, World.now)
expect(A.hero.cds[aw] > World.now + 1000 and A.hero.awakeLock ~= nil, "(그 싸움에서는 한 번 — 잠겼다)")
World.enterWeekly({ A, M, R }, Weekly.boss("bellringer"), "normal", true)
rig.run(6)
eq(A.hero.awakeLock, nil, "새 싸움: 각성기의 잠금이 풀렸다")
eq(A.hero.cds[aw], nil, "새 싸움: 각성기의 쿨타임도 없다")
room = World.room(A.scene)
expect(Awaken.can(room, A.hero), "새 싸움에서 각성기를 다시 한 번 쓸 수 있다")
-- 싸우는 중에는 풀리지 않는다(쓰러졌다가 일어나도)
A.hero.cds["rv_smoke"] = World.now + 300

-- ---- ① 파티원이 놓아 둔 것 ----
local b
for _, m in room.bosses do
	b = m
end
b.state, b.rest = "idle", 999
b.clock.rwT, b.clock.at = 999, b.clock.at
M.hero.god, R.hero.god = true, true
local function shots(life: number, summon: string?): (number, any)
	local n, last = 0, nil
	for _, p in state.cast.shots do
		if p.owner and p.owner.id ~= state.myId and not p.dead and (if summon then p.summon == summon else true) and math.abs((p.life - p.t) - life) < 1.2 then
			n += 1
			last = p
		end
	end
	return n, last
end
local function cradles(): (number, any)
	local n, last = 0, nil
	for _, sp in state.fx.sprites do
		if sp.sprite.who == "mg_cradle" then
			n += 1
			last = sp
		end
	end
	return n, last
end
local function rise()
	rig.from(ME, "Return")
	rig.run(2)
	expect(A.hero.alive, "일어났다")
end
A.hero.god, A.hero.invuln = nil, 0
Hero.hurt(A.hero, 1e12, true)
rig.run(3.2)
b.state, b.rest = "idle", 999
local spring = room:place(M.hero, "mn_plant_g", 1)
local guard = room:place(M.hero, "mn_guard", 1)
local gate = room:place(R.hero, "rp_gate", 1)
M.hero.buffs.mn_sanct_g = { t = 18, dur = 20, pow = 1, n = 1, x = 300, y = M.hero.y }
spring.till, gate.till, guard.till = room.time + 17, room.time + 9, room.time + 44
rise()
A.hero.god = true
expect(A.hero.cds["rv_smoke"] ~= nil, "싸우는 중에 일어나는 것으로는 쿨타임이 풀리지 않는다")
local n, p = shots(spring.till - room.time)
expect(n == 1 and math.abs(p.x - spring.x) < 1 and math.abs(p.y - spring.y) < 1, "치유의 샘이 그 자리에 남은 초만큼 " .. n)
n, p = shots(gate.till - room.time)
expect(n == 1 and math.abs(p.x - gate.x) < 1, "저승문 " .. n)
n = shots(guard.till - room.time, "mn_guard")
eq(n, 1, "수정 수호령")
local c, sp = cradles()
expect(c == 1 and math.abs(sp.x - 300) < 1 and sp.life - sp.t < 18.1 and sp.life - sp.t > 13, "달의 요람 " .. c)
-- 이미 본 것은 겹치지 않는다 · 때가 되면 사라진다
World.sendPlaced(A)
rig.run(0.3)
local again = shots(spring.till - room.time)
expect(again >= 1, "(다시 보내도 샘은 보인다)")
rig.run(18)
eq((cradles()), 0, "요람은 제 때에 사라진다")

-- ---- ② 되감기의 예고 ----
b.state, b.rest, b.clock.rwT = "idle", 0, 0
for _ = 1, 60 do
	if b.clock.rw then
		break
	end
	b.clock.rwT = 0
	if b.state ~= "idle" then
		b.state, b.t = "idle", 0
	end
	rig.run(0.1)
end
expect(b.clock.rw ~= nil, "되감기를 시작했다")
state.clockView = nil
World.sendGim(A)
rig.run(0.1)
local rw = state.clockView and state.clockView.rw
local tell = b.def.story.gimmick.rewind.tell
expect(rw ~= nil and #rw.spots == #b.clock.rw.spots and math.abs((rw.till - clock.now) - (tell - b.clock.rw.t)) < 0.3, "자명종 자리와 남은 초가 이어진다")
eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
g.close()
