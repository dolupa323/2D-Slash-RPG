-- 순간이동의 돌(2026-12-07 S674 — 사용자 "텔레포트 구현하고 판매하고"): 월드맵(M)에서 고른 맵으로 바로 간다 — 메이플스토리의 하이퍼 텔레포트 록이 월드맵으로 대부분의 맵에 가는 것처럼
--  (StrategyWiki 「MapleStory/Teleportation」 · 메이플 SEA v242 공지). 갖는 법: 달빛 상점의 「순간이동의 돌(7일 · 30일)」을 가방에서 쓰면 계정에 그 날수(acct.bm.tele = 끝나는 때 · os.time)
--  · 또는 영구 게임 패스 tele(h.passOwn.tele — 상품 번호를 받으면 연다).
--  [제가 정한 것] 가는 곳 = 월드맵의 장소 가운데 갈래가 rules.tele.kinds(마을 · 작은 마을 · 쉼터 · 사냥터 · 길 · 막다른 곳)이고, 이 계정이 들렀던 맵(업적의 들른 맵 acct.ach.seen)
--   · 열린 지역. 오르는 맵(던전) · 보스 · 실내 · 파티마다 드는 방 · 이야기 방으로는 못 간다.
--  떠나는 곳 = 지역이 있는 맵(바깥 · 실내) 가운데 보스가 없고 · 파티마다 드는 방 · 이야기 방 · 꿈(튜토리얼) · 다른 맵의 방(#)이 아닌 곳. 셈은 화면도 서버도 같다(옮기는 것은 서버 world.luau의 Tele)
local lune = script.Parent.Parent
local SCENES = require(lune.data["scenes.generated"])
local WMD = require(lune.data["worldmap.generated"])
local BM = require(lune.data["bm.generated"])

local R = BM.rules.tele
local Tele = {}
Tele.RULES = R
Tele.DAY = 86400
Tele.WORDS = {
	button = "순간이동",
	none = "순간이동의 돌이 없다 — 달빛 상점 「편의」 탭",
	busy = "지금은 순간이동할 수 없다",
	wait = "잠시 뒤에 다시",
	here = "여기에서는 순간이동할 수 없다",
	there = "그곳으로는 순간이동할 수 없다",
	same = "이미 그 맵에 있다",
	unseen = "한 번 들른 맵으로만 갈 수 있다",
	done = "{name}(으)로 순간이동했다",
	full = "더 쌓을 수 없다({n}일까지)",
	used = "순간이동의 돌 — {n}일 남음",
}

local KIND = {}
for _, k in R.kinds do
	KIND[k] = true
end

-- 그 맵의 월드맵 장소(갈래 · 지역) — 장소에 없는 맵이면 nil
local function nodeOf(key: string)
	local at = WMD.sceneNode[key]
	local region = at and WMD.regions[at.region]
	if not region then
		return nil, nil
	end
	for _, n in region.nodes do
		if n.id == at.node then
			return n, region
		end
	end
	return nil, nil
end

-- 게임에 켜져 있나(2026-12-08 사용자 "순간이동의돌은 일단 게임에 들어가면안된다 달빛상점에서 살수없게 일단 막아야해" — 설계 bm.js rules.tele.live):
--  꺼져 있으면 상점에 없고(설계의 rows · built에서 뺐다) · 월드맵의 「순간이동」 단추가 없고 · 서버가 받지 않고 · 가방의 돌은 쓰이지 않고 그대로 남는다
function Tele.live(): boolean
	return R.live == true
end

-- 남은 초(기간의 돌 — 영구 패스는 따로)
function Tele.left(c, now: number): number
	local t = if typeof(c) == "table" and typeof(c.tele) == "number" then c.tele else 0
	return math.max(0, t - now)
end

-- 순간이동을 쓸 수 있나(기간이 남았다 · 영구 패스를 가졌다)
function Tele.has(c, h, now: number): boolean
	if typeof(h) == "table" and typeof(h.passOwn) == "table" and h.passOwn.tele == true then
		return true
	end
	return Tele.left(c, now) > 0
end

-- 기간의 돌을 쓴다: days일을 더한다(남은 것이 있으면 그 뒤에) → 끝나는 때 / nil · 까닭(cap일을 넘는다)
function Tele.add(c, days: number, now: number): (number?, string?)
	if typeof(days) ~= "number" or days <= 0 then
		return nil, Tele.WORDS.there
	end
	local from = math.max(if typeof(c.tele) == "number" then c.tele else 0, now)
	local to = from + days * Tele.DAY
	if to > now + R.cap * Tele.DAY then
		return nil, (Tele.WORDS.full:gsub("{n}", tostring(R.cap)))
	end
	c.tele = to
	return to, nil
end

-- 남은 날(올림 — 「n일 남음」)
function Tele.daysLeft(c, now: number): number
	return math.ceil(Tele.left(c, now) / Tele.DAY)
end

-- 여기에서 떠날 수 있나
function Tele.from(scene: any): (boolean, string?)
	if typeof(scene) ~= "string" then
		return false, Tele.WORDS.here
	end
	local sc = SCENES.scenes[scene]
	if not sc or SCENES.base(scene) ~= scene or scene == "dream" or not sc.region or sc.inst or sc.story or (sc.bosses and #sc.bosses > 0) then
		return false, Tele.WORDS.here
	end
	local n = nodeOf(scene)
	if n and n.kind == "boss" then
		return false, Tele.WORDS.here
	end
	return true, nil
end

-- 그 맵이 순간이동으로 갈 수 있는 갈래의 장소인가(들렀는지는 보지 않는다 — 월드맵이 단추를 보일지 정할 때)
function Tele.place(to: any): boolean
	if typeof(to) ~= "string" then
		return false
	end
	local sc = SCENES.scenes[to]
	if not sc or SCENES.base(to) ~= to or sc.inst or sc.story or sc.indoor or not sc.region or not sc.spawn then
		return false
	end
	local n, region = nodeOf(to)
	return n ~= nil and KIND[n.kind] == true and not region.closed
end

-- seen(acct.ach.seen — 들른 맵)을 가진 사람이 from에서 to로 갈 수 있나
function Tele.to(seen: any, from: any, to: any): (boolean, string?)
	if not Tele.place(to) then
		return false, Tele.WORDS.there
	elseif typeof(from) == "string" and (SCENES.base(from) or from) == to then
		return false, Tele.WORDS.same
	elseif typeof(seen) ~= "table" or seen[to] ~= true then
		return false, Tele.WORDS.unseen
	end
	return true, nil
end

-- 월드맵 장소(지역 · 장소의 이름표)의 순간이동 맵 — 갈 수 있는 갈래가 아니면 nil
function Tele.nodeScene(rid: string, nodeId: string): string?
	local region = WMD.regions[rid]
	for _, n in (region and region.nodes) or {} do
		if n.id == nodeId then
			local key = n.scenes and n.scenes[1]
			return if key and Tele.place(key) then key else nil
		end
	end
	return nil
end

-- 내리는 자리: 그 맵의 시작 자리(역마차와 같다)
function Tele.spot(scene: string): (number, number)
	local sc = SCENES.scenes[scene]
	return sc.spawn.x, sc.spawn.y
end

return Tele
