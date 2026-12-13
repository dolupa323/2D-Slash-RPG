-- 확인용 명령(Net "Debug" — onDebug): Studio에서만 듣는다(실제 서버에서는 아무 일도 하지 않는다) — world.luau에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다.
--  「Studio인가」(inStudio)는 World.start도 쓰므로 world.luau에 두고 받아 쓴다. world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Bag = require(lune.sim.bag)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local CashServer = require(script.Parent.cash) -- 로블록스 결제(ProcessReceipt · 구매 창 · 게임 패스)
local Hero = require(lune.sim.hero)
local Items = require(lune.sim.items)
local Party = require(lune.sim.party)
local Quests = require(lune.sim.quests)
local Room = require(lune.sim.room)
local SCENES = require(lune.data["scenes.generated"])

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local addBot, book, fire, inStudio, isBot, leaveWorld, markName, place, roomOf, sendBag, sendSelf, sessions, toRoom -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

local function onDebug(player, what: string, n: number)
	local s = sessions[player]
	if not inStudio() or not s or not s.hero then
		return
	end
	local hero = s.hero
	if what == "cash" then
		-- Studio에서만: n번째 상품을 산 것처럼(로블록스 결제 없이 ProcessReceipt와 같은 길) — 결제 번호는 매번 새로
		local p = Cash.PRODUCTS[math.floor(n)]
		if p then
			CashServer.processReceipt({ PlayerId = player.UserId, ProductId = 0, PurchaseId = ("debug-%d-%d"):format(os.time(), math.random(1, 1e9)), CurrencySpent = 0 }, p.id)
		end
	elseif what == "luna" then
		-- Studio에서만: 루나 n을 넣는다 · 음수면 뺀다(2026-11-11 — 루나 묶음의 상품 번호가 없어도 루나로 사 보게 · Studio도 진짜 저장에 적으니 확인 뒤 같은 수를 빼 둔다 · 결제의 기록에 「debug」)
		Cash.addLuna(s.acct, n, "debug", os.time())
		s.dirty = true
	elseif what == "wreset" then
		-- Studio에서만: 이 계정의 겨울 이벤트 기록을 지운다(2026-11-24 — 날짜를 옮겨 미리 본 뒤 · Studio도 진짜 저장에 적는다: 버닝 캐릭터 · 모은 수 · 패스 · 프리미엄까지 새 판으로)
		s.acct.wn = require(lune.sim.winter).new()
		require(lune.sim.winter).apply(s.acct.wn, hero, s.cid)
		s.dirty = true
		sendSelf(s)
	elseif what == "wkill" then
		-- Studio에서만: 눈 치우기 · 겨울 패스의 「내 레벨의 몬스터」를 n마리 잡은 것으로(2026-11-24)
		if s.acct.wn then
			require(lune.sim.winter).killed(s.acct.wn, math.max(0, math.floor(n)))
			s.dirty = true
			sendSelf(s)
		end
	elseif what == "xp" then
		local ups = Hero.gainXp(hero, math.max(0, n))
		fire("Gain", player, { xp = n, ups = ups, level = hero.level })
		if ups > 0 then
			fire("Quests", player, Quests.view(hero.quests))
		end
	elseif what == "money" then
		hero.money += math.max(0, math.floor(n))
	elseif what == "hp" then
		hero.hp = math.clamp(math.floor(n), 1, hero.maxHp)
	elseif what == "dust" then
		hero.dust += math.max(0, math.floor(n))
		fire("Bag", player, Bag.view(hero))
	elseif what == "potion" then
		-- 확인용: 물약을 단마다 n병씩 가방에 넣는다(소비 탭 · 상세 판 · 퀵슬롯을 본다)
		for _, g in Items.data.GOODS do
			if g.kind == "potion" then
				Bag.give(hero, g.id, math.clamp(math.floor(n), 1, 999))
			end
		end
		fire("Bag", player, Bag.view(hero))
	elseif what == "bot" then
		-- 확인용: 내 옆에 가짜 사람을 세운다(n = 1 리븐 · 2 리퍼 · 3 무니 · 4 살라맨더 · 그 밖 액시온)
		local class = ({ "riven", "reaper", "mooni", "salamander" })[math.floor(n)] or "axion"
		addBot(s.scene, hero.x + 50, hero.y, class)
		return
	elseif what == "botInvite" then
		-- 확인용: 가짜 사람이 나를 파티에 초대한다
		for other, os in sessions do
			if isBot(other) and os.scene == s.scene and Party.invite(book, other.UserId, player.UserId, World.now) then
				fire("PartyAsk", player, { from = other.UserId, name = os.name })
				break
			end
		end
		return
	elseif what == "drop" then
		-- 확인용: 발 앞에 그 단계의 장비 하나와 달가루를 떨어뜨린다
		local room = roomOf(s.scene)
		local stage = math.max(1, math.floor(n))
		local gear = room:addDrop({ kind = "gear", item = Items.make("weapon", stage, 5, hero.class), amount = 1 }, hero.x + 24, hero.y, hero.id)
		local dust = room:addDrop({ kind = "dust", amount = 7 }, hero.x + 40, hero.y, hero.id)
		toRoom(s.scene, "DropAdd", Room.dropView(gear))
		toRoom(s.scene, "DropAdd", Room.dropView(dust))
		local coin = room:addDrop({ kind = "money", amount = 12 }, hero.x + 58, hero.y, hero.id) -- 달돈의 그림도 본다
		toRoom(s.scene, "DropAdd", Room.dropView(coin))
	elseif what == "qdrop" then
		-- 확인용: 발 앞에 퀘스트의 물건들을 하나씩 떨어뜨린다(그림과 줍기를 본다 — 주우면 가방의 기타 탭에 들어간다. 받지 않은 퀘스트의 것은 숫자가 오르지 않는다)
		local room = roomOf(s.scene)
		local i = 0
		for _, def in Quests.list do
			for k, step in def.steps do
				if step.type == "gather" then
					i += 1
					local d = room:addDrop({ kind = "quest", amount = 1, quest = def.id, step = k, name = step.name, icon = step.icon, goods = step.item }, hero.x + 10 + i * 16, hero.y, hero.id)
					fire("DropAdd", player, Room.dropView(d))
				end
			end
		end
	elseif what == "mats" then
		-- 확인용: 재료(광석 · 가죽)를 종류마다 n개씩, 귀환 주문서를 한 장 가방에 넣는다(제작 창과 귀환을 빨리 본다)
		for _, m in Items.data.MATS do
			Bag.give(hero, m.id, math.min(math.max(1, math.floor(n)), Bag.room(hero, m.id)))
		end
		Bag.give(hero, "scroll_return", 1)
		sendBag(s)
		return
	elseif what == "awaken" then
		-- 확인용(2026-11-14): 각성 퀘스트(윤슬 호수 메인 「계승의 시련」)를 마친 것으로 적고 각성기를 배운다 — 레벨은 그대로(Lv.150 아래면 먼저 Debug("xp", n)).
		--  퀵슬롯의 빈 칸에 놓는다(2026-11-15 — 관리 창 「성장 → 각성기 → 배우기」와 같다). n은 쓰지 않는다
		local Aw = require(lune.sim.awaken)
		if Aw.QUEST then
			hero.quests[Aw.QUEST] = hero.quests[Aw.QUEST] or { done = true, c = {} }
			hero.quests[Aw.QUEST].done = true
			Aw.grant(hero)
			Hero.slotAwaken(hero)
			fire("Quests", player, Quests.view(hero.quests))
			sendSelf(s)
		end
		return
	elseif what == "qitem" then
		-- 확인용: 하는 중인 퀘스트가 모으는 물건을 n개씩 가방에 넣는다(모으는 퀘스트 · 전직 퀘스트를 돌려주는 데까지 빨리 본다)
		for id, st in hero.quests do
			local def = Quests.def(id)
			if def and not st.done then
				for _, step in def.steps do
					if step.type == "gather" and step.item then
						Bag.give(hero, step.item, math.min(math.max(1, math.floor(n)), Bag.room(hero, step.item)))
					end
				end
			end
		end
		sendBag(s)
		return
	elseif what == "gear" then
		-- 확인용: 그 단계의 장비 다섯 부위를 가방에 넣는다(성능은 차례로)
		for i, slot in Items.data.GEAR do
			Bag.add(hero, Items.make(slot, math.max(1, math.floor(n)), ((i - 1) % #Items.data.QUALITY) + 1, hero.class))
		end
		fire("Bag", player, Bag.view(hero))
	elseif what == "tough" then
		-- 확인용: 이 방의 졸개들의 체력을 n배로 늘린다(쓰러지지 않고 오래 맞는다 — 사출기 · 장치가 나가는 것을 본다. 체력 띠는 방에 다시 들어와야 맞는다)
		for _, mob in roomOf(s.scene).mobs do
			mob.maxHp = math.floor(mob.maxHp * math.clamp(n, 1, 1000))
			mob.hp = mob.maxHp
		end
		return
	elseif what == "portal" then
		-- 확인용: 이 장면의 n째 문 앞으로 옮긴다(새 맵을 걸어 들어가 볼 때 — 그 자리에서 ↑를 누르면 문을 지난다). 화면도 그 자리로 맞춘다
		local p = SCENES.scenes[s.scene].portals[math.floor(n)]
		if p then
			place(s, s.scene, p.x, p.y)
			fire("Warp", player, p.x, p.y)
		end
		return
	elseif what == "npc" then
		-- 확인용: 이 장면의 n째 주민 앞(8점 옆)으로 옮긴다 — 그 자리에서 ↑를 누르면 말을 건다. 화면도 그 자리로 맞춘다
		local npc = (SCENES.scenes[s.scene].npcs or {})[math.floor(n)]
		if npc then
			place(s, s.scene, npc.x + 8, npc.y)
			fire("Warp", player, npc.x + 8, npc.y)
		end
		return
	elseif what == "spot" then
		-- 확인용: 이 장면의 n째 퀘스트의 자리(맵에 놓인 것 앞에서 ↑를 누르는 일 — 샘 · 깃발) 앞(12점 옆)으로 옮긴다. 화면도 그 자리로 맞춘다
		local spot = Quests.spotsIn(hero.quests, s.scene)[math.floor(n)]
		if spot then
			place(s, s.scene, spot.x - 12, spot.y)
			fire("Warp", player, spot.x - 12, spot.y)
		end
		return
	elseif what == "mob" then
		-- 확인용: 이 장면의 n째 졸개 곁(같은 층 · 그 졸개의 구간 안 · 20점 옆)으로 옮긴다 — 층이 많은 맵(망루)에서 그 몬스터가 치는 것을 볼 때. 화면도 그 자리로 맞춘다
		local m = roomOf(s.scene).mobs[math.floor(n)]
		if m then
			local x = math.clamp(m.x + 20, m.a, m.b)
			place(s, s.scene, x, m.y)
			fire("Warp", player, x, m.y)
		end
		return
	elseif what == "goto" then
		-- 확인용: 그 장면의 시작 자리로 곧장 옮긴다 — 문을 하나씩 지나지 않고 먼 맵을 본다. 마을로 돌아갈 때와 같은 길(Revive)로 화면을 바꾼다.
		--  n = 장면의 이름표를 가나다(ABC) 차례로 늘어놓았을 때의 번호(확인용 명령은 숫자만 받는다)
		local keys = {}
		for k in SCENES.scenes do
			table.insert(keys, k)
		end
		table.sort(keys)
		local key = keys[math.floor(n)]
		if key then
			World.jump(player, key)
		end
		return
	elseif what == "reset" then
		-- 세계에서 나와 캐릭터 고르기 화면의 상태로 돌아간다(저장하고 나온다 — 계정도 캐릭터도 지우지 않는다. 캐릭터를 지우는 것은 고르기 화면의 삭제뿐이다)
		if not s.acct then
			return -- 확인용 임시 캐릭터에게는 고르기 화면이 없다
		end
		leaveWorld(s)
		markName(s)
		return
	end
	sendSelf(s)
end

Ops.onDebug = onDebug

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	addBot, book, fire, inStudio, isBot, leaveWorld, markName, place, roomOf, sendBag, sendSelf, sessions, toRoom = d.addBot, d.book, d.fire, d.inStudio, d.isBot, d.leaveWorld, d.markName, d.place, d.roomOf, d.sendBag, d.sendSelf, d.sessions, d.toRoom
	for _, name in { "addBot", "book", "fire", "inStudio", "isBot", "leaveWorld", "markName", "place", "roomOf", "sendBag", "sendSelf", "sessions", "toRoom" } do
		assert(d[name] ~= nil, "debugOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
