-- 보스전에서 쓰러졌다가 그 방에서 다시 일어나면, 도는 중인 기믹이 화면에 이어진다(2026-12-26 S863 — S861의 검은 발톱과 같은 까닭: 기믹의 일은 일어난 때 한 번만 보낸다)
--  다섯 보스: 늙은 모래고래(막힌 숨구멍) · 묵은 세머리(꺾인 머리) · 종지기(시계 속에 숨음) · 모래 거상(갑옷) · 잠든 첫 용(열린 심장)
--  다시 보낸 것은 소리 · 큰 말을 내지 않는다
local g = SCREEN_GAME({ seed = 327, who = "riven", levels = { riven = 195 } })
local rig, state, World, Weekly = g.rig, g.state, g.World, g.Weekly
local ME = rig.player
local Hero = g.sreq("ReplicatedStorage/shared/lune/sim/hero")
local Effects = g.creq("Client/lune/effects")
local floats = 0
do
	local f0 = Effects.float
	Effects.float = function(self, ...)
		floats += 1
		return f0(self, ...)
	end
end
rig.run(3)
World.jump(ME, "town")
rig.run(4)
local function s()
	return World.session(ME)
end
local function bossOf(part: string)
	local room = World.room(s().scene)
	for _, m in room.bosses do
		if m[part] and not m.away then
			return m, room
		end
	end
	return nil, room
end
local ROWS = {
	{ id = "sandwhale", part = "whale", view = "whale", start = function(m)
		m.whale.chokeT = 0
	end, on = function(m)
		return m.whale.choke ~= nil
	end, keep = function(m)
		m.whale.choke.t, m.whale.choke.left = 60, m.whale.choke.need * 0.5
	end, seen = function(v)
		return v.choke ~= nil and math.abs(v.choke.n - 0.5) < 0.05
	end },
	{ id = "olddragon", part = "heads", view = "heads", start = function(m)
		m.heads.broken[2], m.heads.window = true, 60
	end, on = function(m)
		return m.heads.broken[2] == true
	end, keep = function(m)
		m.heads.window = 60
	end, seen = function(v)
		return v.broken[2] == true and v.broken[1] == false and v.till > clock.now + 20
	end },
	{ id = "bellringer", part = "clock", view = "clockView", start = function(m)
		m.hp = math.floor(m.maxHp * 0.5)
	end, on = function(m)
		return m.clock.hide ~= nil
	end, keep = function(m)
		m.clock.hide.t = 60
	end, seen = function(v)
		return v.till > clock.now + 20 and v.left >= 1
	end },
	{ id = "sandcolossus", part = "cart", view = "cartView", start = function(m)
		table.insert(m.cart.armor, 60)
	end, on = function(m)
		return #m.cart.armor > 0
	end, keep = function(m)
		m.cart.armor[1] = 60
	end, seen = function(v)
		return v.armor ~= nil and v.armor.n >= 1 and v.armor.till > clock.now + 20
	end },
	{ id = "firstdragon", part = "seal", view = "seal", start = function(m)
		m.seal.heart, m.seal.need, m.seal.n, m.seal.got = 60, 3, 1, {}
	end, on = function(m)
		return m.seal.heart ~= nil
	end, keep = function(m)
		m.seal.heart = 60
	end, seen = function(v)
		return v.heartTill > clock.now + 20 and v.n == 1 and v.need == 3
	end },
}
for _, row in ROWS do
	local b = Weekly.boss(row.id)
	expect(b ~= nil, "보스 " .. row.id)
	s().hero.level = 195
	World.enterWeekly({ s() }, b, "normal", true)
	rig.run(5)
	local m = bossOf(row.part)
	expect(m ~= nil, row.id .. ": 보스가 섰다 — " .. s().scene)
	if not m then
		continue
	end
	s().hero.god = true
	rig.run(3)
	row.start(m)
	for _ = 1, 40 do
		if row.on(m) then
			break
		end
		rig.run(0.5)
	end
	expect(row.on(m), row.id .. ": 기믹이 돈다")
	if not row.on(m) then
		continue
	end
	row.keep(m)
	-- 쓰러졌다가 그 방에서 다시 일어난다
	s().hero.god = nil
	s().hero.invuln = 0
	Hero.hurt(s().hero, 1e12, true)
	expect(not s().hero.alive, row.id .. ": 쓰러졌다")
	rig.run(3.5)
	row.keep(m)
	rig.from(ME, "Return")
	local f0 = floats
	rig.run(2.5)
	s().hero.god = true
	expect(s().hero.alive and string.find(s().scene, "#w", 1, true) ~= nil, row.id .. ": 그 방에서 다시 일어났다")
	local v = state[row.view]
	expect(typeof(v) == "table" and row.seen(v), row.id .. ": 도는 중인 기믹이 화면에 이어진다")
	expect(floats - f0 <= 2, row.id .. ": 큰 말을 다시 쏟아 내지 않는다 " .. (floats - f0))
	expect(state.boss.quiet ~= true, row.id .. ": 그 뒤의 소리는 난다")
	s().hero.god = nil
	World.jump(ME, "town")
	rig.run(3)
end
eq(#rig.order, 0, "오류 없음 " .. tostring(rig.order[1]))
g.close()
