-- 모두에게 인사와 선물(2026-12-24 S852 사용자: "당장내가 12시 땡하면 인게임 전체공지로 크리스마스인사랑 경쿠 10개씩 접속해있는유저들한테 뿌릴거야 그거 작업해줘").
--  자료 = 공방 design/event.js EVENTS.greets(언제 · 무엇을 몇 개 · 글) → sim/event.luau Event.GREETS.
--  ① 저절로: 서버마다 제 시계로 그 시각(at)이 되면 이 서버의 모두에게 — 다른 서버에 알릴 것이 없어 소식을 놓치는 서버가 없다. span초 동안 열려 있다
--     (그 순간 캐릭터 고르기 · 불러오는 중이거나 서버를 옮기던 사람도 들어오면 받는다).
--  ② 손으로: 관리 창 「이벤트 → 크리스마스」의 「0시 인사 모두에게」 — 지금 연다(이 서버는 바로 · 다른 서버는 MessagingService). 게시가 늦어 0시를 놓쳤을 때.
--  ③ 계정마다 한 번: 받은 표시 = 계정의 접속 선물 칸 acct.evGift[이름표] = 해(sim/account.luau가 저장한다) → 저절로와 손으로가 겹쳐도 한 번만.
--  쿠폰은 바로 가방에 · 자리가 모자라면 남은 것은 관리자의 선물 상자(gifts.luau의 것 — Store.giftAdd)에 넣어 다음에 그 캐릭터로 들어올 때 받는다.
--  (2026-12-30 S916 새해 인사: 주는 것이 여러 가지 — gifts = { { id, n } … } · 손으로 연 것은 hand초 동안 — 새해 인사는 하루 종일 열려 있어 손으로 열 때는 짧게)
--  알림은 확성기와 같은 길(Net "Megaphone" — 둘째 값 = 큰 알림의 제목).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MessagingService = game:GetService("MessagingService")

local lune = ReplicatedStorage.shared.lune
local Account = require(lune.sim.account)
local Bag = require(lune.sim.bag)
local Event = require(lune.sim.event)
local Gifts = require(script.Parent.gifts)
local Store = require(script.Parent.store)

local Greet = {}
Greet.TOPIC = "LuneGreet"
Greet.TRIES = 3 -- 다른 서버에 알리기 · 선물 상자에 적기를 다시 해 보는 수
Greet.WAIT = 2 -- 다시 하기까지(초)

local till = {} -- [이름표] = 관리자가 손으로 연 것이 닫히는 때(os.time)

local function def(id: any)
	for _, g in Event.GREETS do
		if g.id == id then
			return g
		end
	end
	return nil
end

-- 지금 주는 인사(없으면 nil)
function Greet.live(now: number): any?
	for _, g in Event.GREETS do
		if Event.greetOn(g, now) or now < (till[g.id] or 0) then
			return g
		end
	end
	return nil
end

-- 관리 창의 단추가 보낼 인사: 아직 끝나지 않은 첫 것(없으면 마지막 것 — 2026-12-30 S916: 전에는 늘 첫 것 = 크리스마스)
function Greet.pick(now: number): any?
	for _, g in Event.GREETS do
		if now < g.at + g.span then
			return g
		end
	end
	return Event.GREETS[#Event.GREETS]
end

-- 듣기 시작한다(서버가 켜질 때 한 번)
function Greet.start()
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(Greet.TOPIC, function(msg)
				local d = msg and msg.Data
				local g = typeof(d) == "table" and def(d.id)
				if g and typeof(d.till) == "number" then
					till[g.id] = math.max(till[g.id] or 0, math.min(d.till, os.time() + g.hand))
				end
			end)
		end)
	end)
end

-- 몇 번 해 본다 → 됐는가
local function try(fn: () -> boolean): boolean
	for i = 1, Greet.TRIES do
		local ok, got = pcall(fn)
		if ok and got then
			return true
		end
		if i < Greet.TRIES then
			task.wait(Greet.WAIT)
		end
	end
	return false
end

-- 관리자가 지금 연다(이 서버는 바로 · 다른 서버에는 알린다) → 다른 서버에 알렸는가
function Greet.open(g, now: number): boolean
	till[g.id] = now + g.hand
	return try(function()
		MessagingService:PublishAsync(Greet.TOPIC, { id = g.id, till = now + g.hand })
		return true
	end)
end

-- 한 사람에게 인사하고 준다. d = { fire, sendBag, saveSoon }(world.luau의 것) · mine = 관리자가 저에게만 해 본다(받은 표시를 보지도 적지도 않는다) → 주었는가
function Greet.give(s, g, d, mine: boolean?): boolean
	if not s.hero or not s.acct then
		return false
	end
	if not mine then
		s.acct.evGift = s.acct.evGift or {}
		if s.acct.evGift[g.id] then
			return false
		end
		s.acct.evGift[g.id] = g.year -- (먼저 적는다 — 아래에서 저장소를 기다리는 동안 또 주지 않게)
	end
	local left, any = {}, false
	for _, q in g.gifts do
		local put = math.min(q.n, Bag.room(s.hero, q.id))
		if put > 0 then
			Bag.give(s.hero, q.id, put)
			any = true
		end
		if put < q.n then
			table.insert(left, { id = q.id, n = q.n - put })
		end
	end
	if any then
		d.sendBag(s)
	end
	d.saveSoon(s)
	d.fire("Megaphone", s.player, g.words.text, g.words.head)
	if #left > 0 and s.name and s.name ~= "" and not s.guest then
		local uid, name, player = s.player.UserId, Account.nameKey(s.name), s.player
		task.spawn(function()
			local kept = false
			for _, q in left do
				if try(function()
					return Store.giftAdd(uid, { name = name, id = q.id, n = q.n, at = os.time() }) == true
				end) then
					kept = true
				else
					warn(("[lune] 인사 선물(%s)을 상자에 적지 못했다: %d — %s %d개"):format(g.id, uid, q.id, q.n))
				end
			end
			if kept then
				d.fire("Megaphone", player, Gifts.WORDS.kept)
			end
		end)
	end
	return true
end

-- (자동 검사: 비운다)
function Greet.reset()
	table.clear(till)
end

return Greet
