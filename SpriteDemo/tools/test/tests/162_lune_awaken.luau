-- 「달의 계승자」 — 각성기(2026-11-14 사용자: "150레벨에 얻을수있는 각성기 … 이펙트가 시작하기시작하면 무적 … 쿨 60초에 보스에서는 한번밖에 못쓰고, 사냥터에서는 60초에 한번")
--  sim/awaken.luau · sim/hero.luau(배우기 · 맞기) · sim/room.luau(hurtHero) · kits/origin.luau · 공방 design/jobs.js AWAKEN
--  보는 것: ① 자료 — 직업마다 하나 · 갈래 awaken · 다시 쓰기 60 · 무적 guard · 마스터 1 · 스킬 창의 차수 탭(tiers)에 들지 않는다 · 퀵슬롯에 놓을 수 있다(배운 뒤)
--   ② 배우기 — 처음에는 없다 · 퀘스트를 마치면 레벨 1 · 초기화 · 레벨 맞추기 · 저장 → 되살리기에도 남는다 · 스킬 포인트를 쓰지 않는다
--   ③ 무적 — 쓰는 동안 Hero.hurt가 0 · 시간이 지나면 다시 맞는다 · 방의 hurtHero(기믹의 트루 데미지 · 즉사까지)
--   ④ 보스와의 싸움에서 한 번 — 잠금 · 싸움이 끝나면(그 방을 떠나면) 60초로 풀린다 · 사냥터에서는 60초
local CLASSES = req("ReplicatedStorage/shared/lune/data/classes.generated")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local Awaken = req("ReplicatedStorage/shared/lune/sim/awaken")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Kitset = req("ReplicatedStorage/shared/lune/kitset")

-- ① 자료
local n, hid = 0, 0
-- 무적 시간의 바닥: 이펙트가 끝날 때까지 — 다섯 직업은 4초 넘게 · 궁수(숨김 · 가제 — 2026-12-23 S845)의 각성기는 사슴이 부서질 때까지 2.8초
local GUARD_MIN = { bow = 2.5 }
for class, c in CLASSES.classes do
	local aw = c.awaken
	expect(aw ~= nil, "각성기가 있다 " .. class)
	if aw then
		if c.hidden then
			hid += 1
		else
			n += 1
		end
		local def = COMBAT.cast[aw.id]
		expect(def ~= nil and def.type == "awaken" and def.who == class, "쓰는 스킬의 수치 " .. aw.id)
		eq(def and def.cd, 60, "다시 쓰기 60초 " .. aw.id)
		expect(def and (def.guard or 0) >= (GUARD_MIN[class] or 4), "무적 시간(이펙트가 끝날 때까지) " .. aw.id)
		eq(aw.max, 1, "마스터 1 " .. aw.id)
		eq(aw.lv, 150, "Lv.150 " .. aw.id)
		expect(type(aw.quest) == "string" and aw.quest ~= "", "받는 퀘스트 " .. aw.id)
		eq(Awaken.idOf(class), aw.id, "직업 → 각성기 " .. class)
		expect(Awaken.is(aw.id), "각성기다 " .. aw.id)
		local sk = Kitset.skill(aw.id)
		expect(sk ~= nil and sk.segs ~= nil, "직업 묶음에 동작이 있다 " .. aw.id)
		for _, t in c.tiers do
			for _, s in t.skills do
				expect(s.id ~= aw.id, "차수 탭(스킬 포인트)에 들지 않는다 " .. aw.id)
			end
		end
	end
end
eq(n, 5, "다섯 직업 모두")
eq(hid, 1, "숨김 직업(궁수 — 가제)에도 각성기가 있다")

-- ② 배우기
for class, c in CLASSES.classes do
	local id = c.awaken.id
	local h = Hero.new(1, class)
	Hero.setLevel(h, 160, 4)
	expect((h.skills[id] or 0) == 0, "처음에는 배우지 않았다 " .. class)
	expect(not Hero.canSlot(h, id), "배우기 전에는 퀵슬롯에 놓지 못한다 " .. class)
	local sp = h.sp
	h.quests[c.awaken.quest] = { done = true, c = {} }
	expect(Awaken.grant(h), "퀘스트를 마치면 배운다 " .. class)
	eq(h.skills[id], 1, "레벨 1 " .. class)
	eq(h.sp, sp, "스킬 포인트를 쓰지 않는다 " .. class)
	expect(Hero.canSlot(h, id), "배운 뒤에는 퀵슬롯에 놓는다 " .. class)
	Hero.resetSkills(h)
	eq(h.skills[id], 1, "스킬 초기화에도 남는다 " .. class)
	expect(not Hero.freeReset(h) or true, "초기화를 눌러도 오류가 없다")
	eq(h.skills[id], 1, "공짜 초기화 뒤에도 남는다 " .. class)
	Hero.setLevel(h, 158)
	eq(h.skills[id], 1, "레벨을 맞춰도 남는다 " .. class)
	local back = Hero.unpack(1, Hero.pack and Hero.pack(h) or nil)
	if back then
		eq(back.skills[id], 1, "저장 → 되살리기에도 남는다 " .. class)
	end
	-- 퀘스트를 마치지 않은 저장에 각성기가 찍혀 있어도 배운 것이 되지 않는다(포인트도 망가지지 않는다)
	local h2 = Hero.new(2, class)
	Hero.setLevel(h2, 160, 4)
	h2.skills[id] = 1
	local packed = Hero.pack and Hero.pack(h2)
	if packed then
		local b2 = Hero.unpack(2, packed)
		expect(b2 ~= nil and (b2.skills[id] or 0) == 0, "퀘스트 없이 찍힌 각성기는 지운다 " .. class)
		expect(b2 ~= nil and b2.sp == h2.sp, "다른 스킬 포인트는 그대로 " .. class)
	end
end

-- ③ 무적
do
	local h = Hero.new(3, "axion")
	Hero.setLevel(h, 160, 4)
	h.awakeT = 4.4
	eq(Hero.hurt(h, 999999), 0, "각성기를 쓰는 동안 맞지 않는다")
	expect(h.alive, "살아 있다")
	Hero.tick(h, 2)
	eq(Hero.hurt(h, 10), 0, "2초 뒤에도 무적")
	Hero.tick(h, 2.5)
	expect(Hero.hurt(h, 10) > 0, "무적이 끝나면 다시 맞는다")
end

-- ④ 보스와의 싸움에서 한 번
do
	local fight = true
	local room = { bossFight = function()
		return fight
	end }
	local field = { bossFight = function()
		return false
	end }
	local h = Hero.new(4, "riven")
	Hero.setLevel(h, 160, 4)
	local id = Awaken.idOf("riven")
	expect(Awaken.can(room, h), "처음에는 쓸 수 있다")
	Awaken.used(room, h, id, 100)
	expect(not Awaken.can(room, h), "그 싸움에서는 다시 못 쓴다")
	expect(h.cds[id] > 100 + 60, "칸이 잠긴다")
	expect(h.awakeT and h.awakeT >= 4, "무적")
	expect(not Awaken.release(h, room, 130), "싸우는 동안에는 풀리지 않는다")
	fight = false
	expect(Awaken.release(h, room, 130), "싸움이 끝나면 풀린다")
	expect(h.cds[id] <= 130 + 60, "다시 쓰기 60초로")
	expect(Awaken.can(room, h), "다음 싸움에서는 다시 쓴다")
	-- 싸움 중에 방을 떠났다
	fight = true
	Awaken.used(room, h, id, 200)
	expect(Awaken.release(h, field, 210), "그 방을 떠나면 풀린다")
	-- 사냥터: 60초
	local h2 = Hero.new(5, "mooni")
	local id2 = Awaken.idOf("mooni")
	Awaken.used(field, h2, id2, 50)
	eq(h2.cds[id2], 110, "사냥터에서는 60초")
	expect(Awaken.can(field, h2), "사냥터는 방의 잠금이 없다")
	expect(not h2.awakeLock, "잠금이 없다")
end

-- 뼈대(kits/origin.luau): 판정은 화면에 보이는 둘레 — 앞뒤 200 · 위 150
do
	local Origin = req("ReplicatedStorage/shared/lune/kits/origin")
	eq(Origin.BOX.from, -200, "뒤 200")
	eq(Origin.BOX.to, 200, "앞 200")
	expect(Origin.LIFE <= (COMBAT.cast.ax_origin.guard or 0) + 1e-6, "띠 · 어둠이 걷힐 때까지 무적")
end

-- 새 각성기(2026-11-20 사용자: "각성기들 새로운 디자인들도 적용하고 샛래맨더는 마지막에 작은폭풍 여러개가아니라 큰폭풍한개로해줘" — kits/<직업>.luau · 공방 js/lune/kits/<직업>.js와 같다):
--  직업마다 몫의 합 96(그 전과 같다 — 세기는 서버가 이 합으로 나눠 맞춘다) · 타수(액시온 한 방 · 리븐 찌르기 다섯 + 일섬 · 리퍼 한 번 · 살라맨더 주먹 셋 + 폭풍) · 쓰는 시간이 무적 시간 안 · 옛 그림(or_*)을 부르지 않는다
--  (무니는 「검」 · 「가호」를 옮기는 일과 함께 따로 옮긴다 — 여기서는 넷만 본다)
do
	local _Room = req("ReplicatedStorage/shared/lune/sim/room") -- (sim/room.luau builds the dry room Caster.profile needs)
	local Caster = req("ReplicatedStorage/shared/lune/sim/caster")
	local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
	local WANT = { ax_origin = { hits = 1 }, rv_origin = { hits = 6 }, rp_origin = { hits = 1 }, sl_origin = { hits = 4 }, mn_origin = { hits = 2 } }
	for id, want in WANT do
		local p = Caster.profile(id, 0)
		eq(#p.errors, 0, "묶음의 코드가 오류 없이 돈다 " .. id .. (if p.errors[1] then " — " .. p.errors[1] else ""))
		expect(math.abs(p.w - 96) < 1e-6, ("몫의 합 96 %s(실제 %s)"):format(id, tostring(p.w)))
		eq(p.hits, want.hits, "타수 " .. id)
		expect(p.time > 1 and p.time <= COMBAT.cast[id].guard, ("쓰는 시간이 무적 시간 안 %s %.2f"):format(id, p.time))
	end
	for _, name in { "or3_ax_back", "or3_ax_front", "or3_rv_stab", "or3_rv_final", "or3_rp_reap", "or3_sl_blast", "or3_sl_sky", "or3_mn_grow", "or3_mn_strike" } do
		local c = CHARS.chars[name]
		expect(c ~= nil and c.clips.play ~= nil, "새 각성기의 그림이 게임에 실렸다 " .. name)
	end
	for _, name in { "or_ax_axe", "or_rv_flash", "or_rp_tear", "or_sl_fist", "or_mn_sword" } do
		expect(CHARS.chars[name] == nil, "옛 각성기의 그림은 싣지 않는다 " .. name)
	end
end

-- 아직 열지 않았다(2026-11-16 사용자: "각성기는 아직 업데이트 안되는거지? 막아뒀지?" — 공방 design/jobs.js AWAKEN.open):
--  닫혀 있으면 각성 퀘스트와 그 뒤의 메인을 받지 못한다 · 자료의 open과 Awaken.OPEN이 같다. 서버가 각성기를 받지 않는 것(world.luau — 관리자만)은 여기서 보지 못한다.
do
	local Quests = req("ReplicatedStorage/shared/lune/sim/quests")
	for class, c in CLASSES.classes do
		eq(c.awaken.open, Awaken.OPEN, "자료의 open = Awaken.OPEN " .. class)
	end
	eq(Quests.def(Awaken.QUEST).playable, Awaken.OPEN, "각성 퀘스트는 열었을 때만 받는다")
	eq(Quests.def("r5m15").playable, true, "그 뒤의 메인 「해가 지지 않는 도성」도 받는다(2026-11-21에는 6지역 백석 도성 · 대영주를 말하는 떡밥이라 닫았다 — 2026-11-27 6지역을 열며 함께 열었다 · 공방 world.js CLOSED_TEASERS)")
	eq(Quests.def("r5m13").playable, Awaken.OPEN, "각성 퀘스트 줄의 첫 메인 「끝 소절」도 열었을 때만(공방 jobs.js AWAKEN.line)")
	eq(Quests.def("r5m12").playable, true, "그 앞의 메인은 그대로 받는다")
	eq(Awaken.OPEN, true, "열려 있다(2026-11-20 사용자: 이번 버전에 각성기를 얻을 수 있게 — 공방 jobs.js AWAKEN.open = true)")
end
