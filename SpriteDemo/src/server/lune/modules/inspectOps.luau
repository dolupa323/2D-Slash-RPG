-- 다른 사람의 「캐릭터 정보」(2026-12-14 S755 — 사용자 "인게임내에서도 그 캐릭터 눌러서 그캐릭터가 끼고있는 장비창이랑 전투력 이런거 볼수있게못하나? 메이플처럼?").
--  화면에서 같은 맵의 다른 사람(몸 · 이름표)을 누르면(client/lune/inspectTap.luau) 「캐릭터 정보」 창(client/lune/ui/inspectWindow.luau)이 Net "Inspect"(그 사람의 번호)로 묻는다.
--  메이플스토리의 캐릭터 정보처럼 누구에게나 보인다 — 감추는 설정은 두지 않았다(KMST 1.2.162의 캐릭터 정보 창: 다른 사람의 능력치 · 장비 · 전투력을 숨길 수 없다).
--  돌려주는 것: { ok = true, id, name, level, class, job, guild, title, power, maxHp, stats, sheet, equip = { [부위] = 장비 } } · 안 되면 { ok = false, why }
--   power = 버프를 뺀 전투력(Hero.power — 명예의 전당과 같은 수) · sheet = 그 사람이 제 장비 창에서 보는 능력치 표 그대로(Hero.sheet — 지금 걸린 버프까지)
--  같은 맵(같은 방)에 있는 사람만 — 화면은 그 사람을 그리고 있을 때만 누를 수 있다(달빛 상점에 들어가 있는 사람은 맵에서 빠져 있어 안 된다). 보기만 한다: 저장 · 상태를 바꾸지 않는다.
--  world.luau가 처음 읽힐 때 Ops.install(World, { sessions, byUser })를 부르고 Net "Inspect"에 Ops.onInspect를 잇는다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Bag = require(lune.sim.bag)
local Hero = require(lune.sim.hero)

local Ops = {}
local byUser, sessions -- (world.luau의 같은 이름 — 표는 같은 표)

Ops.WHY = {
	gone = "그 사람이 이 맵에 없습니다", -- 맵을 떠났다 · 나갔다 · 달빛 상점에 들어갔다 · 다른 방(채널)
}

-- 보는 사람(세션) s가 t(세션)의 정보를 본다 — 같은 방이 아니면 nil
function Ops.view(s, t)
	if not (s and t and s.hero and t.hero) or s == t or s.shop or t.shop or t.scene == nil or t.scene ~= s.scene then
		return nil
	end
	local h = t.hero
	local sp = Hero.spec(h) -- (전투력 · 능력치 표가 같이 쓴다 — Hero.view와 같다)
	return {
		ok = true,
		id = h.id,
		name = t.name,
		level = h.level,
		class = h.class,
		job = h.job,
		guild = h.gname or false,
		gmark = h.gmark or false, -- 길드 마크(S908)
		title = h.title or false,
		power = Hero.power(h, sp),
		maxHp = h.maxHp,
		stats = h.stats,
		sheet = Hero.sheet(h, sp),
		equip = Bag.viewEquip(h),
	}
end

-- Net "Inspect"(그 사람의 번호 — 이름표의 id = 그 사람의 UserId)
function Ops.onInspect(player, id: any)
	local s = sessions[player]
	if not s or not s.hero or s.shop then
		return nil
	end
	local t = if typeof(id) == "number" then byUser[id] else nil
	return Ops.view(s, t) or { ok = false, why = Ops.WHY.gone }
end

function Ops.install(_w, d)
	byUser, sessions = d.byUser, d.sessions
	for _, name in { "byUser", "sessions" } do
		assert(d[name] ~= nil, "inspectOps: world.luau did not pass " .. name)
	end
	return Ops
end

return Ops
