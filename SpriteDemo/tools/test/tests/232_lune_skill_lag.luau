-- 「달의 계승자」 — 화면 ↔ 서버의 때(2026-12-03 점검 「디버깅자체를안하는건가?」 뒤의 맞대기):
--  화면은 제 시계로 1차 기술을 끝내고 바로 다음 기술을 보낸다. 서버는 ① 앞 기술이 끝나기 전에 온 1차 기술을 줄 세워 시각을 앞 기술이 끝난 때로 적고(0.35초까지)
--  ② 기술의 끝(free)을 시작 때의 공격 속도로 셈한다. 그만큼 서버의 때가 화면보다 늦은데 다음 기술(2~4차 · 모으기의 다음 구간 · 다시 쓰기)은 0.1 ~ 0.15초만 기다려 줘서
--  화면에는 스킬이 나가고 다시 쓰기가 도는데 서버가 통째로 버렸다(피해 없음). 지금: world.luau World.lag만큼 더 기다린다(0.45초까지 · 너무 이른 것은 그대로 버린다).
local TICK = 1 / 30
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Buffs = req("ReplicatedStorage/shared/lune/sim/buffs")
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")

local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function() end,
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
	lock = function() return true end, unlock = function() end,
	loadAccount = function(id) return disk[id] end, saveAccount = function(id, data) disk[id] = data; return true end, loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end, claimName = function(key, id) names[key] = id; return true end, freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end, marketRead = function() return true, nil end, marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function step(n: number)
	for _ = 1, n do
		World.tick(TICK)
	end
end
local function until_(t: number)
	local guard = 0
	while World.now < t - 1e-6 and guard < 600 do
		step(1)
		guard += 1
	end
end

local function enter(uid: number, class: string)
	local p = { UserId = uid, Name = "c" .. uid, DisplayName = "c", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made = handlers.Chars(p, "create", "c" .. uid, class)
	handlers.Chars(p, "enter", made.id)
	World.wake(p)
	local s = World.session(p)
	Hero.setLevel(s.hero, 150, Hero.jobAt(150))
	Hero.autoSkill(s.hero)
	World.jump(p, "hunt")
	s.trust, s.stale = true, nil
	step(45)
	local room = World.room(s.scene)
	for _, m in room.mobs do
		m.x = 99999 -- (맞힐 것이 없어도 된다 — 받았는가만 본다)
	end
	handlers.Move(p, s.hero.x, s.hero.y, 1)
	step(6)
	return p, s, room
end

local function sorted(t)
	local out = {}
	for id in t do
		table.insert(out, id)
	end
	table.sort(out)
	return out
end

-- ---------- 리븐: 1차 기술(한 구간) → 2~4차 기술 ----------
local p, s, room = enter(23201, "riven")
local basic, adv = nil, nil
for _, id in sorted(COMBAT.skills) do
	local d = COMBAT.skills[id]
	if not basic and d.who == "riven" and (d.type == "mob" or d.type == "boss") and (d.cd or 0) == 0 and #d.segs == 1 and not d.segs[1].charge and not d.segs[1].next and Hero.skillLevel(s.hero, id) > 0 then
		basic = id
	end
end
for _, id in sorted(COMBAT.cast) do
	local d = COMBAT.cast[id]
	if not adv and d.who == "riven" and d.type == "attack" and d.cd > 0 and Hero.skillLevel(s.hero, id) > 0 then -- (공격기 — 다시 쓰기가 있는 2~4차 기술)
		adv = id
	end
end
expect(basic ~= nil and adv ~= nil, ("리븐의 1차 기술(%s) · 2~4차 기술(%s)"):format(tostring(basic), tostring(adv)))

local function fresh()
	step(90) -- (앞 기술 · 다시 쓰기가 끝나게)
	room.caster:cut(s.hero)
	s.hero.cds[adv] = nil
	s.hero.buffs.rv_quick = nil
	s.skill = nil
end

-- ① 줄 선 1차 기술 뒤: 화면은 둘째 판을 제 시계로 끝내자마자 2~4차를 보낸다
do
	fresh()
	handlers.Skill(p, basic, 1, s.hero.x, s.hero.y, 1)
	local first = s.skill
	local dur = first.free - World.now
	until_(first.free - 0.3) -- 둘째 판이 0.3초 일찍 닿았다(네트워크의 흔들림)
	local sent = World.now
	handlers.Skill(p, basic, 1, s.hero.x, s.hero.y, 1)
	local second = s.skill
	expect(second ~= first and math.abs((second.lead or 0) - 0.3) < 0.05, ("둘째 판을 줄 세워 받는다(앞 판이 끝난 때부터 · 늦은 몫 %.2f초)"):format(second.lead or -1))
	until_(sent + dur + 0.01) -- 화면: 둘째 판을 보낸 때부터 그 길이가 지나 끝났다 → 2~4차
	handlers.Skill(p, adv, 1, s.hero.x, s.hero.y, 1)
	expect(room.caster:busy(s.hero), ("줄 선 1차 기술(서버의 끝까지 %.2f초 남음) 뒤에 바로 누른 2~4차 기술을 받는다(그 전: 0.1초만 기다려 버렸다 — 화면에만 나가고 피해 없음)"):format(second.free - World.now))
end

-- ② 1차 기술을 쓰는 도중에 공격 속도 버프(질주 — 사냥 속도 +25%): 화면은 그 순간부터 빨리 돌아 일찍 끝난다
do
	fresh()
	handlers.Skill(p, basic, 1, s.hero.x, s.hero.y, 1)
	local sk = s.skill
	local t0, dur = World.now, sk.free - World.now
	Buffs.give(s.hero, "rv_quick", 1, s.hero.x, s.hero.y)
	local h1 = Buffs.haste(s.hero)
	expect(h1 > 1.1, ("공격 속도 버프가 걸렸다(x%.2f)"):format(h1))
	local clientEnd = t0 + dur / h1 -- (곧바로 걸렸다고 친다 — 화면은 남은 동작을 그 빠르기로)
	until_(clientEnd + 0.01)
	handlers.Skill(p, adv, 1, s.hero.x, s.hero.y, 1)
	expect(room.caster:busy(s.hero), ("쓰는 도중에 빨라진 1차 기술(서버의 끝까지 %.2f초 남음) 뒤의 2~4차 기술을 받는다"):format(sk.free - World.now))
end

-- ③ 너무 이른 것은 그대로 버린다(줄 서지 않은 판 · 버프 없음): 끝나기 0.6초 전
do
	fresh()
	handlers.Skill(p, basic, 1, s.hero.x, s.hero.y, 1)
	local sk = s.skill
	if sk.free - World.now > 0.7 then
		until_(sk.free - 0.6)
		handlers.Skill(p, adv, 1, s.hero.x, s.hero.y, 1)
		expect(not room.caster:busy(s.hero), "1차 기술이 끝나기 0.6초 전에 온 2~4차 기술은 받지 않는다(여유는 늦은 몫만큼만)")
	else
		until_(World.now + 0.05)
		handlers.Skill(p, adv, 1, s.hero.x, s.hero.y, 1)
		expect(room.caster:busy(s.hero) == (World.now >= sk.free - 0.1), "짧은 1차 기술: 0.1초의 여유 그대로")
	end
end

-- ④ 다시 쓰기: 0.1초 앞까지 받고, 다음 다시 쓰기는 원래 끝난 때부터 센다
do
	fresh()
	handlers.Skill(p, adv, 1, s.hero.x, s.hero.y, 1)
	local cdEnd = s.hero.cds[adv]
	expect(cdEnd ~= nil and cdEnd > World.now, "2~4차 기술의 다시 쓰기가 돈다")
	room.caster:cut(s.hero)
	until_(cdEnd - 0.05)
	handlers.Skill(p, adv, 1, s.hero.x, s.hero.y, 1)
	expect(room.caster:busy(s.hero), "다시 쓰기가 끝나기 0.05초 전에 온 것을 받는다")
	eq(math.floor((s.hero.cds[adv] - cdEnd) * 100 + 0.5), math.floor(COMBAT.cast[adv].cd * 100 + 0.5), "다음 다시 쓰기는 원래 끝난 때부터(일찍 받은 만큼 빨라지지 않는다)")
	room.caster:cut(s.hero)
	local cd2 = s.hero.cds[adv]
	until_(cd2 - 0.3)
	handlers.Skill(p, adv, 1, s.hero.x, s.hero.y, 1)
	expect(not room.caster:busy(s.hero), "0.3초 일찍 온 것은 받지 않는다")
end
World.removePlayer(p)

-- ---------- 액시온: 「대지 강타」를 톡톡 이어 친다(폰의 단추를 누르고 있거나 연타 — 모으는 구간 → 내리치는 구간 → 다음 강타가 줄을 선다) ----------
--  (2026-12-03 사용자 "모바일에서 엑시온 차징은?" — 처음 이 시험은 앞에 줄 세울 다른 1차 기술을 찾다가 없어서(액시온의 나머지는 모으기 · 대쉬) 줄을 서지 않은 강타만 보아, 고침 전 코드로도 통과했다)
do
	local p2, s2 = enter(23202, "axion")
	expect(Hero.skillLevel(s2.hero, "ax_slam") > 0 and COMBAT.skills.ax_slam.segs[1].charge, "액시온의 대지 강타(모으는 구간 → 내리치는 구간)")
	local prevTime = COMBAT.skills.ax_slam.segs[1].time / Buffs.haste(s2.hero)
	local function slam(label: string, early: number)
		-- 앞 강타의 내리치는 구간이 끝나기 early초 전에 다음 강타가 닿았다(화면은 제 시계로 앞 강타를 끝내고 바로 보냈다 — 폰은 네트워크가 더 흔들린다)
		if s2.skill and s2.skill.free > World.now then
			until_(s2.skill.free - early)
		end
		local sentAt = World.now
		handlers.Skill(p2, "ax_slam", 1, s2.hero.x, s2.hero.y, 1)
		local sl = s2.skill
		expect(sl ~= nil and sl.id == "ax_slam" and sl.seg == 1, ("%s: 대지 강타의 첫 구간을 받았다(늦은 몫 %.2f초)"):format(label, sl and sl.lead or -1))
		until_(sentAt + prevTime + 0.02) -- 화면: 톡 친 강타(모으지 않음) — 화면의 첫 구간이 끝나자마자 내리치는 구간
		handlers.Skill(p2, "ax_slam", 2, s2.hero.x, s2.hero.y, 1, 0)
		expect(s2.skill ~= nil and s2.skill.id == "ax_slam" and s2.skill.seg == 2, ("%s: 내리치는 구간(피해가 모두 든 구간)을 받는다"):format(label))
	end
	slam("첫 강타", 0)
	slam("줄 선 둘째 강타(0.3초 일찍 닿음)", 0.3) -- (그 전: 첫 구간의 시각이 0.3초 늦게 적혀 내리치는 구간이 0.15초의 여유를 넘어 버려졌다 — 화면에는 강타가 나가고 피해 0)
	slam("줄 선 셋째 강타(0.2초 일찍)", 0.2)
	World.removePlayer(p2)
end
