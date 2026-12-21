-- 산타 레이드(2026-12-02 S578 → 2026-12-21 S829b: 들어가서 잡는 레이드로 — 사용자 「아니 마을에 뜨는 보스가 아니라 레이드로 입장해서 잡는 보스로 만들라는거야 일반스킬로 일반레이드하는」).
--  셈만 한다(화면을 모른다 — 서버 server/lune/modules/santaRaid.luau · 창 client/lune/ui/xmasWindow.luau · 시험 225가 같이 쓴다).
--  수 = 공방 design/winter.js의 WINTER.xmas.raid(winter.generated의 xmas.raid). 때 = 크리스마스(sim/xmas.luau Xmas.on) 동안 아무 때나.
--  산타 = 방(scene — 파티마다 따로 열리는 「산타의 눈밭」)의 몬스터(mob — combat.generated의 xm_santa: 걷다가 눈덩이를 던진다 · 평소 스킬로 때린다).
--   체력 = 「맞은 횟수」(sim/room.luau의 def.count — 어떤 타든 1): 들어간 사람마다 hits.
--  쓰러뜨리면 방의 모두에게 선물(계정에 하루 daily번 — 눈꽃 coin + roll 하나 · 선물을 sleighAt번 받으면 탈것). 여기에는 그 기록과 굴림만 있다.
local WN = require(script.Parent.Parent.data["winter.generated"])
local Days = require(script.Parent.days) -- 날짜 셈(한 곳 — 2026-12-13 S744)

local Santa = {}
local D = WN.xmas.raid
Santa.DATA = D
Santa.WORDS = D.words

-- 들어간 사람 수 → 산타의 체력(맞혀야 하는 수)
function Santa.hits(people: number): number
	return D.hits * math.clamp(math.floor(people), 1, D.party)
end

-- 그 방의 산타 몬스터(없으면 nil — 방 = sim/room.luau의 방)
function Santa.mobOf(room): any
	for _, mob in room.mobs do
		if mob.kind == D.mob then
			return mob
		end
	end
	return nil
end

-- 방의 산타를 들어가는 사람들에 맞춘다: 체력 = 사람 수 x hits · 레벨 = 가장 낮은 사람의 레벨(눈덩이가 누구에게도 아프지 않게 — 눈덩이의 세기는 산타의 레벨을 따른다)
function Santa.setup(room, people: number, lowLv: number)
	local mob = Santa.mobOf(room)
	if mob then
		mob.lv = math.max(1, math.floor(lowLv))
		mob.maxHp = Santa.hits(people)
		mob.hp = mob.maxHp
	end
	room.santa = { t = 0, state = "fight", n = people } -- state = "fight" → "down"(쓰러뜨렸다) · "gone"(시간이 다 됐다) · backAt = 밖으로 돌려보낼 때(방의 t)
	return room.santa
end

-- 방의 한 걸음(dt초): 일이 생기면 그 이름 — "down"(쓰러뜨렸다 → 선물) · "gone"(시간이 다 됐다) · "back"(밖으로 돌려보낼 때) · 없으면 nil
function Santa.step(room, dt: number): string?
	local R = room.santa
	if not R then
		return nil
	end
	R.t += dt
	local mob = Santa.mobOf(room)
	if R.state == "fight" then
		if mob and (mob.state == "dead" or mob.state == "gone") then
			mob.away = true -- 다시 나오지 않는다
			R.state, R.backAt = "down", R.t + D.down
			return "down"
		elseif R.t >= D.time then
			if mob then
				mob.away, mob.state, mob.t, mob.target = true, "gone", 0, nil -- 날아가 버렸다
			end
			R.state, R.backAt = "gone", R.t + D.failBack
			return "gone"
		end
	elseif R.backAt and R.t >= R.backAt then
		R.backAt = nil
		return "back"
	end
	return nil
end

-- ---------- 보상 ----------
-- 계정의 기록(겨울 기록 t = acct.wn 안의 sr = { d = 한국 시간의 날 번호, n = 그날 받은 수, k = 쓰러뜨린 수(크리스마스 동안 · 선물을 받은 판), sl = 썰매를 받았는가 })
function Santa.rec(t)
	local r = if typeof(t.sr) == "table" then t.sr else {}
	r.d = if typeof(r.d) == "number" then r.d else -1
	r.n = if typeof(r.n) == "number" then r.n else 0
	r.k = if typeof(r.k) == "number" then r.k else 0
	r.sl = r.sl == true
	t.sr = r
	return r
end
function Santa.pack(r)
	if typeof(r) ~= "table" then
		return nil
	end
	return { d = r.d, n = r.n, k = r.k, sl = r.sl == true }
end
function Santa.unpack(v: any)
	local r = { d = -1, n = 0, k = 0, sl = false }
	if typeof(v) == "table" then
		local function whole(x, lo, hi)
			return typeof(x) == "number" and x == math.floor(x) and x >= lo and x <= hi
		end
		r.d = if whole(v.d, -1, 1e7) then v.d else -1
		r.n = if whole(v.n, 0, 1000) then v.n else 0
		r.k = if whole(v.k, 0, 1e6) then v.k else 0
		r.sl = v.sl == true
	end
	return r
end
-- 한국 시간의 날 번호
function Santa.day(at: number): number
	return Days.dayOf(at, WN.xmas.tz)
end
-- 그 판의 선물을 받을 수 있는가 — 받을 수 있으면 하루의 수를 하나 센다(가방이 차서 못 주면 Santa.undo) → (true) / (false, "capped")
function Santa.take(t, at: number): (boolean, string?)
	local r = Santa.rec(t)
	local d = Santa.day(at)
	if r.d ~= d then
		r.d, r.n = d, 0
	end
	if r.n >= D.daily then
		return false, "capped"
	end
	r.n += 1
	r.k += 1
	return true, nil
end
function Santa.undo(t)
	local r = Santa.rec(t)
	r.n = math.max(0, r.n - 1)
	r.k = math.max(0, r.k - 1)
end
-- 이번에 썰매를 받을 차례인가(쓰러뜨린 수가 sleighAt에 닿았고 아직 받지 않았다) — 받으면 적는다
function Santa.sleighNow(t): boolean
	local r = Santa.rec(t)
	if r.sl or r.k < D.sleighAt then
		return false
	end
	r.sl = true
	return true
end
-- 굴림 하나(rng = Random) → 보상 { k, id, n }
function Santa.roll(rng): any
	local sum = 0
	for _, e in D.roll do
		sum += e.w
	end
	local v = rng:NextNumber() * sum
	for _, e in D.roll do
		v -= e.w
		if v < 0 then
			return e.give
		end
	end
	return D.roll[#D.roll].give
end
-- 한 판의 보상 목록(눈꽃 coin + 굴림 하나)
function Santa.gifts(rng): { any }
	return { { k = "coin", n = D.coin }, Santa.roll(rng) }
end

return Santa
