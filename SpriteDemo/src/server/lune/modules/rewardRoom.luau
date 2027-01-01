-- 보상의 방 · 보스의 문 앞 · 첫 클리어 · 매크로 의심의 날파리 — world.luau에서 옮겼다(2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐").
--  하는 일은 옮기기 전과 같다. 원래 줄과 다른 곳: World.x의 정의 줄(Ops.world.x — install이 World에 단다)뿐.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Admin = require(script.Parent.admin) -- 누가 관리자인가(서버에만 있다)
local Bag = require(lune.sim.bag)
local COMBAT = require(lune.data["combat.generated"])
local SCENES = require(lune.data["scenes.generated"])

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local byUser, fire, isBot, roomOf, rooms, saveSoon, sendBag, sendSelf, sessions, toRoom -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- ---------- 보상의 방(2026-10-28 — sim/weekly.luau · 공방 design/weekboss.js의 box) — World의 함수로(이 파일의 지역 이름은 한도에 닿아 있다) ----------
-- 그 보스의 문 앞(장면 · x · y): 보스의 방 · 보상의 방에서 나갈 때
function Ops.world.boxDoor(bossId: string)
	local Weekly = require(lune.sim.weekly)
	local b = Weekly.boss(bossId)
	local dsc = SCENES.scenes[b.door.scene]
	local dy = dsc.spawn.y
	for _, p in dsc.portals do
		if p.weekly == b.id then
			dy = p.y
		end
	end
	return b.door.scene, b.door.x - 30, dy
end

-- 격파한 보스의 방 → 새 보상의 방(wkbox#번호): 방의 사람 모두(쓰러진 사람은 일으켜서). 받을 사람 · 드롭률은 격파할 때 적어 둔 것(room.weekly의 who · mul · test)
Ops.world.boxSerial = 0
function Ops.world.toBox(room, here)
	local wk = room.weekly
	return World.openBoxFor(here, wk.boss, wk.mode, wk.who or {}, wk.mul, wk.test)
end
-- 방이 여럿인 보스(2026-11-04 용암 거인 — 첫 굴 r3d5 → 둘째 굴 r3d6 → 분화구 r3d7): 손이 굴 밖으로 다 빠져나가면(sim/lavagim.luau의 room.lavaNext) 방의 모두를 다음 방(같은 번호 — r3d6#wn12)으로.
--  흐른 시간 · 사람마다 남은 데스 카운트 · 거인의 체력은 그대로 이어진다(사용자 "제한시간이랑 데스카운트는 세방이 합쳐서 하나야 당연한거야").
--  쓰러져 있던 사람은 일으켜서 데려간다(moveTo — 데스 카운트는 쓰지 않는다: 제가 정한 것). 떠난 방은 끝(state "moved" — 보스가 다시 서지 않고 실패로도 세지 않는다 · 아무도 없으니 곧 닫힌다)
function Ops.world.toStage(room, here, key: string)
	local nx = room.lavaNext
	room.lavaNext = nil
	local Weekly = require(lune.sim.weekly)
	local wk = room.weekly
	local b = wk and Weekly.boss(wk.boss)
	local nextRoom = b and b.rooms and b.rooms[nx.ph]
	if not nextRoom then
		return
	end
	local nkey = Weekly.stageKey(key, nextRoom)
	local nroom = roomOf(nkey)
	local w2 = nroom.weekly
	if w2 then
		w2.t, w2.lives, w2.time, w2.changed = wk.t, table.clone(wk.lives or {}), wk.time, true
		w2.potions = table.clone(wk.potions or {}) -- 쓴 물약도 이어진다(2026-11-07 — 한 레이드에 20개)
		w2.stats = {} -- MVP의 기록도 이어진다(2026-11-07)
		for k, v in wk.stats or {} do
			local c = table.clone(v)
			if typeof(v.sk) == "table" then
				c.sk = table.clone(v.sk) -- 스킬마다의 몫(보스 기록 — 2026-11-29)
			end
			w2.stats[k] = c
		end
		w2.hit0, w2.taint = wk.hit0, wk.taint -- 보스 기록(2026-11-29 — sim/bossLog.luau): 싸움이 시작된 때 · 관리자의 배율 / 무적이 있었던 판
		w2.dp = if wk.dp then table.clone(wk.dp) else nil -- (쓰러뜨린 패턴도 이어진다)
	end
	for _, mob in nroom.bosses or {} do
		if mob.kind == wk.boss then
			mob.startHp = nx.hp -- 앞 방에서 깎은 그대로(그 부위의 위 끝 — 넘친 피해는 버렸다)
		end
	end
	-- 각성기도 세 방이 합쳐서 한 번(2026-11-19 사용자: "레이드에서 1번이라고 했는데 왜 용암거인 레이드에서 팔,팔, 몸통해서 3번쓸수있는거야?") —
	--  쓴 기록이 방마다 따로라(room.awakeUsed) 방을 옮길 때마다 다시 쓸 수 있었다. 쓴 사람의 표시를 다음 방으로 넘기고, 잠금(hero.awakeLock)도 다음 방의 것으로 바꾼다(방을 떠났다고 풀리지 않게 — sim/awaken.luau Awaken.release)
	if room.awakeUsed then
		nroom.awakeUsed = nroom.awakeUsed or {}
		for id, v in room.awakeUsed do
			nroom.awakeUsed[id] = v
		end
	end
	for _, s in here do
		if s.hero and s.hero.awakeLock == room then
			s.hero.awakeLock = nroom
		end
	end
	wk.state = "moved"
	local sc = SCENES.scenes[nkey]
	local group = {}
	for i, s in here do
		table.insert(group, { s, nkey, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
	end
	World.moveGroup(group) -- (한꺼번에 — 2026-11-12)
	if w2 then
		toRoom(nkey, "WeekView", Weekly.roomView(nroom))
	end
end
-- 보스의 출현(2026-11-05 — server modules/reveal.luau · shared sim/reveal.luau): 1초마다 — ① 떡밥 알림 · 출현을 이 서버의 모두에게(RevealNews — 모든 서버가 같은 시각 · 같은 말)
--  ② 출현 시각을 모르는 화면 · 바뀐 화면에 보낸다(Reveal — 왼쪽 아래 닉네임 위의 빨간 남은 시간). 출현하면 보스 퀘스트 · 문 · 스케줄러가 저절로 열린다(Reveal.open을 본다)
function Ops.world.revealTick(dt: number)
	World.revealT = (World.revealT or 0) + dt
	if World.revealT < 1 then
		return
	end
	World.revealT = 0
	local RS = require(script.Parent.reveal)
	local now = os.time()
	for _, news in RS.tick(now) do
		for p in sessions do
			fire("RevealNews", p, news)
		end
	end
	local view = RS.view(now)
	local sig = ""
	for id, at in view.at do
		sig ..= id .. "=" .. tostring(at) .. ";"
	end
	for p, s in sessions do
		if s.revealSig ~= sig then
			s.revealSig = sig
			fire("Reveal", p, view)
		end
	end
end
-- 보스의 최초 격파(2026-11-05 사용자: "퍼클 이벤트도 들어가야해 최초 격파 3 파티까지야 … 퍼클 칭호 깨자마자 바로 지급되어야하고, 전 서버에 메시지 송출된다"):
--  그 보스(design/weekboss.js의 first)를 격파한 방의 사람들로 세계 기록에 적어 본다(server modules/firstClear.luau). 자리를 얻으면 그 자리에서 칭호 · 모든 서버에 알림.
--  기록에 적는 사람 = 캐릭터가 있는 사람(관리자 · 시험 봇 · 확인용 임시 계정은 빼고 센다 — 만렙 최초 달성 · 명예의 전당과 같다) · 퍼블리시하지 않는 보스(dev)는 셈하지 않는다.
--  Studio = 시험(저장소에 적지 않고 이 서버의 기억에만 · 관리자 · dev 보스도 — 알림과 칭호를 Play에서 볼 수 있게)
function Ops.world.firstClear(b, here, mode: string?)
	if not b or not b.first then
		return
	end
	if b.first.mode and mode ~= b.first.mode then
		return -- 그 난이도의 격파만 센다(2026-11-27 사용자 "잔재 최초클 보상은 하드야 하드최초클임" — 검은 심장의 잔재 = 하드만 · design/weekboss.js first.mode)
	end
	local test = World.studio == true
	if (b.dev or not require(lune.sim.reveal).open(b.id)) and not test then
		return -- 퍼블리시하지 않는 보스 · 아직 출현하지 않은 보스(관리자의 시험 입장)는 셈하지 않는다
	end
	local Rank = require(lune.sim.rank)
	local members, byKey = {}, {}
	for _, s in here do
		if s.hero and s.cid and s.name ~= "" and not s.guest and not isBot(s.player) and (test or not Admin.is(s.player)) then
			local key = Rank.charKey(s.player.UserId, s.cid)
			table.insert(members, { key = key, name = s.name, class = s.hero.class })
			byKey[key] = s
		end
	end
	if #members == 0 then
		return
	end
	require(script.Parent.firstClear).claim(b, { at = os.time(), members = members }, test, function(_rank, entry)
		local Titles = require(lune.sim.titles)
		for _, m in entry.members do
			local s = byKey[m.key]
			-- (2026-12-12 S735: 기록을 적는 사이에 다른 캐릭터로 바꿔 들어왔으면 그 캐릭터에게 주지 않는다 — 그 칭호는 잡은 캐릭터가 다음에 들어올 때 받는다)
			local same = s and s.hero and Rank.charKey(s.player.UserId, s.cid) == m.key
			if same and s.hero.titles and Titles.give(s.hero, b.first.title) then
				s.dirty = true
				fire("TitleGot", s.player, { b.first.title })
			end
		end
	end)
end
-- 사람들(list)을 새 보상의 방으로(관리 「보상의 방」도 이 길로 — 격파를 적지 않고 나 혼자)
function Ops.world.openBoxFor(here, bossId: string, mode: string, who, mul: number?, test: number?)
	local Weekly = require(lune.sim.weekly)
	World.boxSerial += 1
	local bkey = Weekly.boxKey(World.boxSerial, bossId) -- (보스마다의 보상의 방 — 2026-11-06)
	local broom = roomOf(bkey)
	Weekly.startBox(broom, bossId, mode, who, mul, test)
	local sc = SCENES.scenes[bkey]
	local group = {}
	for i, s in here do
		table.insert(group, { s, bkey, sc.spawn.x + (i - 1) * 12, sc.spawn.y })
	end
	World.moveGroup(group) -- (한꺼번에 · 쓰러진 사람은 일으켜 — 2026-11-12)
	broom.box.changed = false
	toRoom(bkey, "BoxView", Weekly.boxView(broom))
	return bkey
end

-- 보상의 방이 끝난다(머무는 시간이 다 됐다 · 다들 나갔다): 상자를 아무도 열지 않았으면 열어서, 줍지 않은 달가루 · 달돈은 받을 사람 모두에게(사람마다 같은 합) ·
--  줍지 않은 장비는 받을 사람 가운데 가방에 자리가 있는 하나(차례를 섞어)에게(제가 정한 것 — 사용자 "그냥 파티보상으로 전부 지급되는거야").
--  받을 사람 = 이 서버에 접속해 있는 받을 사람 가운데 아직 제 몫을 받지 않은 사람(bx.gone이 아닌) + opt.extra(지금 떠나는 사람 — World.boxLeave: 이미 접속 목록에서 빠졌을 수 있다).
--  opt.quiet = 떠나는 사람(extra)에게는 알리지 않는다(게임을 껐다 · 캐릭터 고르기) · opt.all = 아무에게도 알리지 않는다(서버가 닫힌다)
function Ops.world.boxSettle(room, opt: any?)
	local Weekly = require(lune.sim.weekly)
	local bx = room.box
	if not bx or bx.settled then
		return
	end
	bx.settled, bx.changed = true, true
	if not bx.opened then
		Weekly.openBox(room, room.lootRng or room.rng)
	end
	local left = Weekly.boxLeft(room)
	local extra = opt and opt.extra
	local function hush(s): boolean
		return opt ~= nil and (opt.all == true or (opt.quiet == true and s == extra))
	end
	local takers = {}
	for id in bx.who do
		local s = byUser[id]
		if s and s ~= extra and s.hero and s.hero.id == id and not (bx.gone and bx.gone[id]) then
			table.insert(takers, s)
		end
	end
	if extra and extra.hero and bx.who[extra.hero.id] and not (bx.gone and bx.gone[extra.hero.id]) then
		table.insert(takers, extra)
	end
	for _, s in takers do
		World.boxPay(s, left, hush(s))
	end
	local rng = room.lootRng or room.rng
	for _, it in left.items do
		for i = #takers, 2, -1 do
			local j = rng:NextInteger(1, i)
			takers[i], takers[j] = takers[j], takers[i]
		end
		local given = false
		for _, s in takers do
			if Bag.add(s.hero, it) then
				saveSoon(s)
				if not hush(s) then
					sendBag(s)
					fire("WeekPay", s.player, { item = it.u, mine = true })
				end
				given = true
				break
			end
		end
		if not given and takers[1] then
			World.stash(takers[1], it, { item = it.u }, hush(takers[1])) -- (모두 장비 칸이 가득하다 — 2026-12-31 S922: 전에는 아무 말 없이 사라졌다)
		end
	end
	-- 줍지 않은 보스의 탈것(S910): 받을 사람 가운데 아직 없는 하나(차례를 섞어)의 계정에 — 버려지지 않게
	for _, id in left.rides or {} do
		for i = #takers, 2, -1 do
			local j = rng:NextInteger(1, i)
			takers[i], takers[j] = takers[j], takers[i]
		end
		for _, s in takers do
			if World.ridePay(s, id, bx.boss, bx.mode) then
				break
			end
		end
	end
	-- 그 사람만의 것(룬 — 2026-12-16 S792 · Weekly.boxLeft의 own): 그 사람이 받을 사람 가운데 있으면 그 사람에게(없으면 — 이미 떠나 제 몫을 받았다)
	for _, o in left.own or {} do
		for _, s in takers do
			if s.hero.id == o.owner then
				World.gemPay(s, o.item, hush(s))
				break
			end
		end
	end
	bx.gone = bx.gone or {}
	for _, s in takers do
		bx.gone[s.hero.id] = true -- (모두 받았다 — 화면의 남은 사람 목록에서도 빠진다)
	end
end

-- 보스의 탈것(2026-12-30 S910 — sim/weekly.luau의 kind "ride"): 그 사람의 계정에 넣고 바로 저장한다 · 본인에게 알리고(CashGot) 모든 서버에 알린다(rideNews.luau). 이미 가졌으면 false
function Ops.world.rideHas(s, id: any): boolean
	return s.acct ~= nil and s.acct.bm ~= nil and s.acct.bm.mounts[id] == true
end
function Ops.world.ridePay(s, id: string, bossId: string?, mode: string?): boolean
	local Weekly = require(lune.sim.weekly)
	local def = Weekly.rideDef(id)
	if not def or not require(script.Parent.cash).bossRide(s, id) then
		return false
	end
	require(script.Parent.analytics).custom(s, "BossRide", 1, id)
	local b = if bossId then Weekly.boss(bossId) else nil
	require(script.Parent.rideNews).send({ boss = b and b.id or false, hard = mode == "hard", name = s.name, ride = id })
	return true
end

-- 가방의 장비 칸이 가득해 못 넣은 것(장비 · 젬): 창고의 빈 칸에 → 창고도 가득하면 경매장 「완료」 탭에 맡겨 둔다(거기서 수령한다 — 산 것과 같은 칸). what = 알림에 적을 것 { item | gem }
--  (2026-12-31 S922 — 어디에 둘지는 제가 정한 것)
function Ops.world.stash(s, it, what: any, quiet: boolean?)
	local at = "store"
	if not Bag.toStore(s.hero, it) then
		local Market = require(lune.sim.market)
		local now = os.time()
		at = "hold"
		s.acct.market.list["h_" .. Market.nextToken(s.acct.market, now)] = { hold = true, it = Market.pack(it), p = 0, t = now, e = now }
	end
	saveSoon(s)
	if not quiet then
		sendBag(s)
		what.at = at
		fire("WeekPay", s.player, { kept = what })
	end
end

-- 주간 보스의 룬 하나를 그 사람의 가방에(2026-12-16 S792 — 방이 닫힐 때 · 먼저 떠날 때 줍지 않은 제 룬). 가방의 장비 탭이 가득 차면 넣지 못한다(소비 아이템과 같다 — 알린다)
function Ops.world.gemPay(s, it, quiet: boolean?)
	local Gem = require(lune.sim.gem)
	if Bag.add(s.hero, it) then
		saveSoon(s)
		if not quiet then
			sendBag(s)
			fire("WeekPay", s.player, { gem = Gem.view(it) })
		end
	else
		World.stash(s, it, { gem = Gem.view(it) }, quiet)
	end
end

-- 그 사람의 몫(share = { dust, money, goods = { { id, n } … } } — Weekly.boxLeft · boxShare)을 넣는다. 가방에 들지 않는 소비 아이템은 넣지 못한다(전과 같다 — 화면에 알린다).
--  quiet = 알리지 않는다(게임을 끄며 · 캐릭터 고르기로 · 서버가 닫히며 — 넣은 것은 곧 저장된다)
function Ops.world.boxPay(s, share, quiet: boolean?)
	if share.dust <= 0 and share.money <= 0 and #share.goods == 0 and #(share.gems or {}) == 0 then
		return
	end
	local h = s.hero
	h.dust += share.dust
	h.money += share.money
	-- 그 사람의 룬(2026-12-16 S792 — Weekly.boxShare의 gems: 먼저 떠난 사람이 줍지 않은 제 룬 · 상자를 열기 전이면 그 사람 몫으로 굴린 것.
	--  boxLeft의 items(줍지 않은 장비 — 받을 사람 가운데 하나에게만: boxSettle)와 이름이 달라야 한다 — 같으면 모두에게 한 번씩 들어간다)
	for _, it in share.gems or {} do
		World.gemPay(s, it, quiet)
	end
	-- 줍지 않은 소비 아이템(2026-10-28): 사람마다 가방에 들어가는 만큼 · 못 받은 것은 알린다
	local got = {}
	for _, g in share.goods do
		local n = math.min(g.n, Bag.room(h, g.id))
		if n > 0 and Bag.give(h, g.id, n) then
			table.insert(got, { id = g.id, n = n })
		else
			n = 0
		end
		if n < g.n and not quiet then
			fire("WeekPay", s.player, { short = { item = g.id, n = g.n - n } })
		end
	end
	saveSoon(s) -- (격파의 기록과 함께 몇 초 안에 — 2027-01-02 S946)
	if not quiet then
		fire("WeekPay", s.player, { left = true, dust = share.dust, money = share.money, goods = got })
		sendSelf(s)
		sendBag(s)
	end
end

-- 받을 사람이 보상의 방을 떠난다(2026-12-03 사용자 "보스 보상방에서 상자안까고 로블록스를 종료해버리면?"):
--  전에는 방이 닫힐 때(World.boxSettle) 「그때 이 서버에 접속해 있는 받을 사람」에게만 나눠 — 게임을 끄면(혼자든 파티든) 상자의 보상을 하나도 받지 못했다
--  (그 주의 격파는 쓰러뜨릴 때 이미 적혀 다시 들어가지도 못한다) · 파티에서 먼저 문으로 나간 사람은 그 뒤에 남은 사람이 주운 덩이를 받지 못했다.
--  이제는 떠나는 그 자리에서(게임을 끈다 · 캐릭터 고르기 · 문 · 마을 귀환 주문서 · 관리 이동 — 저장하기 전에) 그 사람의 몫을 넣는다:
--   방에 남은 받을 사람이 없으면 = 방을 끝낸다(boxSettle — 상자를 열지 않았으면 열어서 줍지 않은 것 모두 · 장비까지 이 사람에게)
--   남은 사람이 있으면 = 달가루 · 달돈 · 소비 아이템의 몫만(Weekly.boxShare) — 장비는 남은 사람들의 것(줍거나 · 방이 닫힐 때 그 가운데 하나에게)
--  key = 그 방의 이름(떠나는 사람의 s.scene — 아직 바뀌기 전) · quiet = 알리지 않는다(게임을 끄며 · 캐릭터 고르기로)
function Ops.world.boxLeave(s, key: string, quiet: boolean?)
	local room = rooms[key]
	local bx = room and room.box
	local h = s.hero
	if not bx or bx.settled or not h or not bx.who[h.id] or (bx.gone and bx.gone[h.id]) then
		return
	end
	local others = false
	for _, o in sessions do
		if o ~= s and o.hero and o.scene == key and bx.who[o.hero.id] and not (bx.gone and bx.gone[o.hero.id]) then
			others = true
			break
		end
	end
	if not others then
		World.boxSettle(room, { extra = s, quiet = quiet })
		return
	end
	local share = require(lune.sim.weekly).boxShare(room, room.lootRng or room.rng, h) -- (h = 그 사람의 룬 — S792)
	bx.gone = bx.gone or {}
	bx.gone[h.id] = true
	bx.changed = true -- (남은 사람들의 화면: 방에 남은 받을 사람 목록이 바뀌었다)
	World.boxPay(s, share, quiet)
end

-- 보스를 쓰러뜨린 뒤 보상의 방으로 옮겨지기 전(weekboss.js box.after초)에 떠난다(2026-12-12 S735 — 위 World.boxLeave와 같은 까닭):
--  그 주의 격파는 쓰러뜨릴 때 이미 적혔는데 상자는 아직 없어, 그 사이에 게임을 끄거나 · 캐릭터 고르기 · 주문서로 나가거나 · 서버가 닫히면 그 주의 보상이 통째로 사라졌다.
--  이제는 떠나는 그 자리에서 그 사람의 몫을 넣는다 — 값은 보상의 방과 같은 셈: 이 사람만의 상자를 그 자리에서 열어(Weekly.startBox)
--   방에 남은 받을 사람이 없으면 = 모두(장비까지) · 있으면 = 달가루 · 달돈 · 소비 아이템의 몫만(장비는 남은 사람들의 상자에서)
function Ops.world.clearLeave(s, key: string, quiet: boolean?)
	local room = rooms[key]
	local wk = room and room.weekly
	local h = s.hero
	if not wk or wk.state ~= "clear" or not wk.boxAt or not h or not wk.who or not wk.who[h.id] then
		return
	end
	local others = false
	for _, o in sessions do
		if o ~= s and o.hero and o.scene == key and wk.who[o.hero.id] then
			others = true
			break
		end
	end
	wk.who[h.id] = nil -- (한 번만 · 남은 사람들의 상자에서는 빠진다)
	local Weekly = require(lune.sim.weekly)
	World.boxSerial += 1
	local bkey = Weekly.boxKey(World.boxSerial, wk.boss)
	local broom = roomOf(bkey)
	Weekly.startBox(broom, wk.boss, wk.mode, { [h.id] = true }, wk.mul, wk.test)
	broom.heroes = { h } -- (하드의 화심 장비 = 이 사람의 직업으로 — Weekly.openBox)
	if others then
		World.boxPay(s, Weekly.boxShare(broom, broom.lootRng or broom.rng, h), quiet) -- (h = 그 사람의 룬 — S792)
	else
		World.boxSettle(broom, { extra = s, quiet = quiet })
	end
	rooms[bkey] = nil -- (아무도 들어가지 않는 방이다)
end

-- 매크로로 보이는 사람에게 날파리를 보낸다(1초마다 — World.tick · 2026-10-28 사용자 "그냥 뜨는게 아니라 어느정도 매크로라고 판명되면 뜨는걸로하자"). 보냈으면 true
--  사냥터에서 · 매크로 확인을 놓친 「사냥 보상 멈춤」이거나 매크로 의심(누르는 간격이 지나치게 고르다 · 한자리에서 잡는다)일 때(modules/macroGuard.luau의 flyWanted — design/afk.js의 when).
--  문제가 떠 있는 동안 · 연출 중 · 배 위 · 시험용 손님(봇)은 빼고. 잡혀도 아직 그러면 AFK.again초 뒤에 또(World의 함수로 — 지역 이름의 한도)
function Ops.world.flyIfMacro(s): boolean
	local AFK = COMBAT.afk
	local h = s.hero
	if not h then
		return false
	end
	local Guard = require(script.Parent.macroGuard)
	-- 더 쫓을 까닭이 없으면(확인을 통과해 보상 멈춤이 풀렸다 · 문제가 떴다 · 사냥터가 아니다 · 장면을 본다) 붙어 있던 날파리도 떠난다(room.luau stepFly — 2026-10-29 사용자
	--  "날파리 작동이 메크로가 아닌 일반인에게 적용되서 괴롭히지않는지 확인하고": 전에는 통과한 뒤에도 이미 붙은 날파리가 그 사람이 쓰러지거나 맵을 떠날 때까지 찔렀다)
	local forced = s.adminFlyUntil ~= nil and World.now < s.adminFlyUntil -- 관리자가 붙였다(2026-11-12 — 관리 창 「날파리」: 5분 동안 · 사냥터에서)
	local wanted = h.alive and not h.inCheck and not h.inCine and not s.voyage and not isBot(s.player) and Guard.huntScene(s.scene) and (forced or Guard.flyWanted(s))
	h.flyAway = not wanted or nil
	if not wanted or World.now < (s.flyNext or 0) then
		return false
	end
	local room = roomOf(s.field)
	if room:flyOf(h.id) or not room:sendFly(h) then
		return false
	end
	s.flyNext = World.now + AFK.again
	fire("Fly", s.player)
	return true
end

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	byUser, fire, isBot, roomOf, rooms, saveSoon, sendBag, sendSelf, sessions, toRoom = d.byUser, d.fire, d.isBot, d.roomOf, d.rooms, d.saveSoon, d.sendBag, d.sendSelf, d.sessions, d.toRoom
	for _, name in { "byUser", "fire", "isBot", "roomOf", "rooms", "saveSoon", "sendBag", "sendSelf", "sessions", "toRoom" } do
		assert(d[name] ~= nil, "rewardRoom: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
