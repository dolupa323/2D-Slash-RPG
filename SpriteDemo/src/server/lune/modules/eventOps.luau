-- 이벤트의 요청(마을 축포 상자 · 마을 눈싸움 · 겨울 카운트다운 · 크리스마스 · 윷놀이 · 눈길 질주 · 병아리 지원 · 겨울 이벤트) — world.luau의 World.start 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  world.luau가 읽힐 때 World.start 바로 위에서 Ops.install(World, 그 파일의 것들)을 부르고, 서버가 뜰 때 World.start가 원래 자리에서 Ops.bind(Net)으로 신호를 단다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local Bag = require(lune.sim.bag)
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local CashServer = require(script.Parent.cash) -- 로블록스 결제(ProcessReceipt · 구매 창 · 게임 패스)
local Format = require(lune.ui.format) -- 글 속의 {이름}을 채운다(경매장의 알림)
local SCENES = require(lune.data["scenes.generated"])
local Store = require(script.Parent.store)

local Ops = {}
-- world.luau의 것들(install이 채운다 — bind는 서버가 뜰 때 World.start가 부른다)
local World: any
local byUser, fire, markName, nearNpcId, roomOf, saveSoon, sendBag, sendSelf, sendWho, sessions, toRoom -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- 서버가 뜰 때 World.start가 부른다: Net = 문을 거치는 Net(World.gated — 나가는 중인 사람의 요청은 받지 않는다)
function Ops.bind(Net)
	-- 마을의 축포 상자(2026-11-10 — 공방 design/ambient.js의 launch · 즐길거리): 그 앞(주민 앞과 같은 거리)에서 ↑ → 같은 맵 모두의 화면에서 불꽃이 솟아 터진다.
	--  한 사람 L.gap초에 한 번 · 한 맵 L.roomGap초에 한 번(너무 잦으면 조용히 버린다 — 클라이언트가 「채우는 중」을 띄운다). 상과 상관없는 그림일 뿐이다
	-- 마을 눈싸움(2026-11-28 — server/lune/modules/snowFight.luau · shared sim/snowball.luau): "scoop" · "throw", 보는 쪽
	Net.OnServer("Snow", function(player, what, dir)
		local s = sessions[player]
		if not s or not s.hero then
			return
		end
		require(script.Parent.snowFight).on(s, what, dir, World.snowDeps())
	end)
	-- (눈싸움의 일을 맡길 것들 — 던질 때 · 한 판의 틱(위 10초 틱)이 같이 쓴다: 2026-12-01)
	World.snowDeps = function()
		return {
			sessions = sessions,
			toRoom = toRoom,
			fire = fire,
			sendSelf = sendSelf,
			give = function(t, n: number) -- 눈싸움 한 판의 눈꽃
				if Bag.give(t.hero, require(lune.sim.winter).DATA.coin.id, n) then
					sendBag(t)
					saveSoon(t)
					return true
				end
				return false -- (가방이 찼다 — snowFight.luau가 그 판을 하루의 수에서 되돌린다)
			end,
			title = function(t, id: string)
				if require(lune.sim.titles).give(t.hero, id) then
					fire("TitleGot", t.player, { id })
					markName(t)
					saveSoon(t)
				end
			end,
			-- 산타 레이드의 선물(2026-12-02): 겨울 이벤트의 보상 꼴 그대로(sim/winter.luau Winter.give — 눈꽃 · 쿠폰 · 상자 · 탈것) → 다 들어갔나
			giveList = function(t, list)
				if not t.hero or not t.acct then
					return false
				end
				local ok, _, titles = require(lune.sim.winter).give(t.acct, t.hero, list, Cash.bandOf(Cash.topLevel(t.acct, t.hero.level))) -- (상자 = 계정의 가장 높은 레벨대 — 크리스마스 선물과 같은 셈)
				if not ok then
					return false
				end
				if titles and #titles > 0 then
					fire("TitleGot", t.player, titles)
					markName(t)
				end
				sendBag(t)
				sendSelf(t)
				saveSoon(t)
				return true
			end,
		}
	end
	Net.OnServer("Firework", function(player)
		local s = sessions[player]
		local sc = s and s.hero and SCENES.scenes[s.scene]
		local L = SCENES.ambLaunch
		if not sc or not L or not s.hero.alive or not nearNpcId(s, L.id) then
			return
		end
		local now = os.clock()
		local room = roomOf(s.field)
		if (s.fireAt and now - s.fireAt < L.gap) or (room.fireAt and now - room.fireAt < L.roomGap) then
			return
		end
		s.fireAt, room.fireAt = now, now
		local npc = nil
		for _, n in sc.npcs or {} do
			if n.id == L.id then
				npc = n
			end
		end
		if npc then
			toRoom(s.scene, "Fireworks", s.scene, npc.x, npc.y, math.random(1, 2000000000))
		end
	end)
	-- 겨울 카운트다운(2026-11-24 — sim/countdown.luau): "view" = 판(오늘 처음 도장이 찍혔으면 fresh — 화면이 창을 한 번 띄운다) · "claim" = 받지 않은 칸을 앞에서부터 모두(겨울 이벤트가 시작한 뒤에만)
	--  돌려주는 것 { view, fresh?, got?, why?("early" · "late" · 가방의 까닭), title?(받은 칭호의 이름표) }. 받은 것은 그 캐릭터의 기록(Analytics)에 남는다
	Net.OnServer("Countdown", Analytics.wrap("Countdown", function(player, action: string)
		local s = sessions[player]
		if not s or not s.hero or not s.acct then
			return nil
		end
		local Countdown = require(lune.sim.countdown)
		local now = Countdown.clock() + (s.evShift or 0) -- (evShift = 관리자의 이벤트 미리 보기 — 2026-11-24 밤)
		s.acct.cd = s.acct.cd or Countdown.new()
		local cd = s.acct.cd
		if action == "claim" then
			local got, why, title = Countdown.claim(cd, s.hero, now, Cash.bandOf(Cash.topLevel(s.acct, s.hero.level))) -- (band = the account's top level band: the size of the dust box / money bag)
			if got > 0 then
				s.dirty = true
				saveSoon(s) -- (one-time rewards were taken - write the account soon)
				Analytics.custom(s, "CountdownClaim", got, tostring(cd.got)) -- (how many cells this claim took · cells taken so far)
				sendBag(s) -- 가방 · 달돈 · 달가루 · 메뉴의 점
				if title then
					fire("TitleGot", s.player, { title }) -- 「칭호 획득」 알림(이벤트 상점의 칭호와 같은 길)
					markName(s) -- 칭호가 이름표에 달렸을 수 있다
					task.defer(sendWho, s.scene)
				end
				sendSelf(s)
			end
			return { view = Countdown.view(cd, now), got = got, why = why, title = title }
		end
		local fresh = s.cdFresh == true
		s.cdFresh = nil
		return { view = Countdown.view(cd, now), fresh = fresh }
	end, World.session))
	-- 크리스마스(2026-11-28 — sim/xmas.luau · 공방 design/winter.js의 WINTER.xmas): "view" = 판 · "claim" = 열린 선물 가운데 받지 않은 것을 모두(12-24 ~ 12-26) →
	--  { ok, msg, view, cash?(꾸밈 · 펫이 들어 있으면 가진 것) }. 받은 것은 그 캐릭터의 기록(Analytics)에. 시계 = 겨울 이벤트의 시계(관리자의 미리 보기면 그 날짜)
	Net.OnServer("Xmas", Analytics.wrap("Xmas", function(player, action: string)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or not s.cid then
			return nil
		end
		local Winter, Xmas = require(lune.sim.winter), require(lune.sim.xmas)
		local XW = Xmas.WORDS
		local now = Winter.clock() + (s.evShift or 0)
		s.acct.wn = s.acct.wn or Winter.new()
		local wn, h = s.acct.wn, s.hero
		local ok, msg = false, nil
		if action == "raid" or action == "raidParty" then
			-- 산타 레이드에 들어간다(2026-12-21 S829b — server santaRaid.luau World.santaEnter): 「혼자 입장」 · 「파티 입장」(같은 마을의 파티원과)
			ok, msg = World.santaEnter(s, action == "raidParty", false)
			if ok then
				Analytics.custom(s, "SantaRaidEnter", 1, action)
			end
			return { ok = ok, msg = msg, view = Xmas.view(wn, now) }
		end
		if action == "claim" then
			local n, bad, titles = Xmas.claim(wn, s.acct, h, now, Cash.bandOf(Cash.topLevel(s.acct, h.level)))
			ok = n > 0
			msg = if n > 0 then XW.done elseif bad == "off" then XW.off elseif bad == "none" then XW.none else XW.full
			if n > 0 then
				s.dirty = true
				saveSoon(s)
				sendBag(s)
				if #titles > 0 then
					fire("TitleGot", s.player, titles)
					markName(s)
				end
				task.defer(sendWho, s.scene) -- (말풍선 · 이름표 · 칭호가 남에게도 보이게)
				sendSelf(s)
				Analytics.custom(s, "XmasClaim", n, "")
			end
		end
		return { ok = ok, msg = msg, view = Xmas.view(wn, now),
			cash = if ok then Cash.view(s.acct, os.time(), s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) else nil }
	end, World.session))
	-- 윷놀이(2026-12-07 S670 — server yutGame.luau · 규칙 sim/yut.luau): 사용자 "미니게임 같은거 만들어서 넣을수있나?  여럿이서 할수있는 부루마블같은거" → "윷놀이 룰로"
	World.yutDeps = function()
		return {
			session = function(uid: number)
				return byUser[uid]
			end,
			fire = fire,
			saveSoon = saveSoon,
			done = function(t, humans: number) -- 한 판을 끝까지 두었다(2026-12-23 S846 「설날 대축제」의 엽전 — folkGame.luau)
				local msg = require(script.Parent.folkGame).yutDone(t, humans, World.folkDeps())
				if msg then
					fire("Megaphone", t.player, msg)
				end
			end,
			title = function(t, id: string) -- 이긴 판 수의 칭호(design/yut.js titles)
				if t.hero and require(lune.sim.titles).give(t.hero, id) then
					fire("TitleGot", t.player, { id })
					markName(t)
					saveSoon(t)
					if t.scene then
						task.defer(sendWho, t.scene)
					end
				end
			end,
		}
	end
	Net.OnServer("Yut", Analytics.wrap("Yut", function(player, action: string, a: any, b: any)
		if not require(lune.data["yut.generated"]).live then
			return nil -- (게임에 내놓기 전 — 공방 design/yut.js live: 2026-12-07 S671 「지금은 게임에 넣지마」)
		end
		local s = sessions[player]
		if not s or not s.acct or not s.hero then
			return nil
		end
		-- 「설날 대축제」 동안만 연다(2026-12-23 S846 — design/yut.js event): 끝난 뒤에는 새 판을 열거나 앉지 못한다(두던 판은 끝까지)
		if require(lune.data["yut.generated"]).event and ((action == "list" and not require(script.Parent.yutGame).at[player.UserId]) or action == "make" or action == "join") and not require(script.Parent.folkGame).open(s, World.folkDeps()) then
			return { ok = false, msg = require(lune.sim.folk).WORDS.off, list = {} }
		end
		return require(script.Parent.yutGame).on(s, action, a, b, World.yutDeps())
	end, World.session))
	-- 루돌프 레이싱(2026-12-08 S680 → 2026-12-09 S686 혼자 달리는 미니게임 — server raceGame.luau · 셈 sim/race.luau · 수 공방 design/winter.js WINTER.xmas.race):
	--  사용자 S686 "지금 루돌프레이싱 맵구조가 이상해 그냥 혼자하는 미니게임으로 고군분투,쿠키런같은느낌으로만들어". 여기는 이음매만(한 번 지어 두고 쓴다)
	local raceDeps = nil
	World.raceDeps = function()
		if raceDeps then
			return raceDeps
		end
		local Xmas = require(lune.sim.xmas)
		local Town = require(lune.sim.town)
		raceDeps = {
			-- 지금 달릴 수 있나: 마을(채널의 방 포함 — 몬스터가 없는 곳: 달리는 동안 캐릭터는 그 자리에 서 있다)에서 살아 있을 때 · 매크로 확인 중은 아니다
			canRun = function(s): boolean
				return s.hero ~= nil and s.hero.alive and s.scene ~= nil and not s.hero.inCheck and Town.is(SCENES.base(s.scene))
			end,
			open = function(s): boolean
				return s.acct ~= nil and s.acct.wn ~= nil and require(lune.sim.race).on(Xmas.nowOf(s.acct.wn)) -- (12월 8일 ~ 1월 27일 — 크리스마스와 따로 · 관리자의 이벤트 미리 보기면 그 날짜: Winter.nowOf)
			end,
			at = function(s): number
				return Xmas.nowOf(s.acct and s.acct.wn)
			end,
			clock = os.clock,
			give = function(t, n: number) -- 한 판의 눈꽃(눈싸움과 같다 — 가방이 차면 false: raceGame이 그 판을 하루의 수에서 되돌린다)
				if Bag.give(t.hero, require(lune.sim.winter).DATA.coin.id, n) then
					sendBag(t)
					return true
				end
				return false
			end,
			title = function(t, id: string)
				if t.hero and require(lune.sim.titles).give(t.hero, id) then
					fire("TitleGot", t.player, { id })
					markName(t)
					saveSoon(t)
					if t.scene then
						task.defer(sendWho, t.scene)
					end
				end
			end,
			saveSoon = saveSoon,
			name = function(t): string
				return if t.hero and typeof(t.hero.name) == "string" then t.hero.name else (t.name or "?")
			end,
		}
		-- 전체 순위(2026-12-09 S695 — 모든 서버가 같이 쓰는 순위판 · 이벤트마다 이름: LuneRace_<시작하는 날>)
		local RD = require(lune.sim.race).DATA
		local raceBoard = ("LuneRace_%04d%02d%02d"):format(RD.from[1], RD.from[2], RD.from[3])
		raceDeps.rankRaise = function(uid: number, score: number, name: string): boolean
			return Store.raceRaise(raceBoard, uid, score, name)
		end
		raceDeps.rankTop = function(n: number)
			return Store.raceTop(raceBoard, n)
		end
		raceDeps.rankName = Store.raceName
		return raceDeps
	end
	Net.OnServer("Race", Analytics.wrap("Race", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.acct or not s.hero then
			return nil
		end
		return require(script.Parent.raceGame).on(s, action, a, World.raceDeps())
	end, World.session))
	-- 민속놀이 · 설 연휴 선물(2026-12-23 S846 「설날 대축제」 — server folkGame.luau · 셈 sim/folk.luau · sim/seolday.luau · 수 공방 design/seol.js)
	local folkDeps = nil
	World.folkDeps = function()
		if folkDeps then
			return folkDeps
		end
		local FK = require(lune.sim.folk)
		local base = World.raceDeps() -- (눈길 질주와 같은 것: 마을에서만 · 칭호 · 저장 · 이름)
		local from = require(lune.data["seol.generated"]).from
		local function board(game: string): string -- 놀이마다 순위판 하나(이벤트마다 이름: LuneFolk_<놀이>_<시작하는 날>)
			local def = FK.DEF[game]
			local ver = if def and def.board then "_b" .. def.board else "" -- (규칙이 크게 달라진 놀이는 새 판에서 겨룬다 — 투호 2: 2026-12-31 S927 · 쉬운 때의 점수가 위를 막지 않게)
			return ("LuneFolk_%s_%04d%02d%02d%s"):format(game, from[1], from[2], from[3], ver)
		end
		folkDeps = {
			at = base.at, canRun = base.canRun, clock = base.clock, title = base.title, saveSoon = base.saveSoon, name = base.name, rankName = base.rankName,
			give = function(t, n: number)
				if Bag.give(t.hero, FK.COIN, n) then
					sendBag(t)
					return true
				end
				return false
			end,
			journey = World.winterJourney,
			together = function(n: number)
				require(script.Parent.snowTogether).add(n, 2)
			end,
			rankRaise = function(game: string, uid: number, score: number, name: string): boolean
				return Store.raceRaise(board(game), uid, score, name)
			end,
			rankTop = function(game: string, n: number)
				return Store.raceTop(board(game), n)
			end,
		}
		return folkDeps
	end
	--  "view"(a = 고른 놀이) · "start"(a = 놀이) → { ok, msg?, id, game, seed, view } · "end"(a = { id, n, log }) → { ok, msg?, res, view } / "day" = 설 연휴의 판 · "dayTake" = 받기 → { ok, msg?, day, cash? }
	Net.OnServer("Folk", Analytics.wrap("Folk", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.acct or not s.hero or not s.cid then
			return nil
		end
		s.acct.wn = s.acct.wn or require(lune.sim.winter).new()
		if action ~= "day" and action ~= "dayTake" then
			local r = require(script.Parent.folkGame).on(s, action, a, World.folkDeps())
			if r and r.ok and action == "end" then
				Analytics.custom(s, "FolkEnd", r.res.score, r.res.game)
				sendSelf(s)
			end
			return r
		end
		local Day = require(lune.sim.seolday)
		local wn, h = s.acct.wn, s.hero
		local now = Day.nowOf(wn)
		local ok, msg = false, nil
		if action == "dayTake" then
			local n, bad, titles = Day.claim(wn, s.acct, h, now, Cash.bandOf(Cash.topLevel(s.acct, h.level)))
			ok = n > 0
			msg = if n > 0 then Day.WORDS.done elseif bad == "off" then Day.WORDS.off elseif bad == "none" then Day.WORDS.none else Day.WORDS.full
			if n > 0 then
				s.dirty = true
				saveSoon(s)
				sendBag(s)
				if #titles > 0 then
					fire("TitleGot", s.player, titles)
					markName(s)
					task.defer(sendWho, s.scene)
				end
				sendSelf(s)
				Analytics.custom(s, "SeolDayClaim", n, "")
			end
		end
		return { ok = ok, msg = msg, day = Day.view(wn, now),
			cash = if ok then Cash.view(s.acct, os.time(), s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) else nil }
	end, World.session))
	-- 병아리 지원(2026-12-05 S649 — sim/chick.luau · 공방 design/chick.js): "view" = 판 · "take" a = 레벨(성장 보상 한 칸 — 병아리 캐릭터로만) · "att" a = 칸(출석 한 칸 — 병아리 캐릭터로만 · 2026-12-06 S656)
	--  → { ok, msg, view, cash?(펫 · 이름표가 들어 있으면 가진 것) }. 받지 않는 계정이면 view = nil
	-- 달빛 동행(친구 초대 — 2026-12-18 S800 · modules/inviteOps.luau · sim/invite.luau): 판 · 코드로 잇기 · 새 친구 칸 · 친구 칸 · 모은 칭호
	Net.OnServer("Invite", Analytics.wrap("Invite", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or not s.cid or s.guest then
			return nil
		end
		return require(script.Parent.inviteOps).request(s, action, a, {
			fire = fire, saveSoon = saveSoon, sendSelf = sendSelf, sendBag = sendBag, markName = markName, sendWho = sendWho,
			band = Cash.bandOf(Cash.topLevel(s.acct, s.hero.level)),
		})
	end, World.session))
	Net.OnServer("Chick", Analytics.wrap("Chick", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or not s.cid then
			return nil
		end
		local Chick = require(lune.sim.chick)
		local CW = Chick.WORDS
		local h = s.hero
		local ok, msg, titles = false, nil, {}
		local function why(code: string?): string
			return if code == "off" then CW.off elseif code == "not" then CW.notMine elseif code == "low" then CW.low elseif code == "wait" then CW.notYet
				elseif code == "had" then CW.had elseif code == "bad" then CW.bad else CW.full
		end
		if action == "pick" then
			-- 이미 키운 캐릭터를 병아리로 정한다(2026-12-05 S651 사용자 "레밸은 높아도 시작한지 5일 이내라면 키운캐릭터도 병아리지원받을수있고 이미완료한것도 보상받을수있게"):
			--  병아리 기록이 없고 계정이 시작한 지 5일 안일 때만(sim/chick.luau Chick.pick) · 지난 레벨의 성장 보상은 창의 칸을 눌러 받는다
			local picked = Chick.pick(s.acct, h, s.cid, os.time())
			ok = picked
			if picked then
				msg = Format.fill(CW.picked, { n = Chick.levelReady(s.acct, s.cid, h.level) })
				s.dirty = true
				saveSoon(s)
				sendSelf(s)
				Analytics.custom(s, "ChickStart", 1, "pick")
			else
				msg = CW.pickOff
			end
		elseif action == "take" or action == "att" then
			local band = Cash.bandOf(Cash.topLevel(s.acct, h.level))
			local n, bad, got = 0, "bad", {}
			if action == "take" then
				n, bad, got = Chick.takeLevel(s.acct, h, s.cid, a, band)
			else
				n, bad, got = Chick.takeAtt(s.acct, h, s.cid, a, band)
			end
			ok, titles = n > 0, got
			if ok then
				local give = if action == "take" then (Chick.LEVEL[a] or {}).give else Chick.DATA.attend.rewards[a]
				msg = Format.fill(CW.got, { what = require(lune.sim.winter).giftText(give or {}) })
				s.dirty = true
				saveSoon(s)
				sendBag(s)
				if #titles > 0 then
					fire("TitleGot", s.player, titles)
					markName(s)
				end
				task.defer(sendWho, s.scene) -- (이름표 · 칭호가 남에게도 보이게)
				sendSelf(s)
				Analytics.custom(s, if action == "take" then "ChickTake" else "ChickAtt", 1, tostring(a))
			else
				msg = why(bad)
			end
		end
		return { ok = ok, msg = msg, view = Chick.view(s.acct, s.cid, h.level, os.time()),
			cash = if ok then Cash.view(s.acct, os.time(), s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) else nil }
	end, World.session))
	-- 겨울 이벤트 「눈꽃 달밤」(2026-11-24 — sim/winter.luau · 공방 design/winter.js의 WINTER.event): 이벤트 동안(12월 3일 ~ 1월 27일)만 — 그 밖의 때는 판만 돌려준다(on = false).
	--  (world.luau의 맨 위 지역 변수가 상한에 가까워 여기 안에 적는다 — 위의 Countdown과 같은 까닭)
	Net.OnServer("Winter", Analytics.wrap("Winter", function(player, action: string, a: any)
		local s = sessions[player]
		if not s or not s.hero or not s.acct or not s.cid then
			return nil
		end
		local Winter = require(lune.sim.winter)
		local WW = Winter.WORDS
		local now = Winter.clock() + (s.evShift or 0) -- (evShift = 관리자의 이벤트 미리 보기 — 2026-11-24 밤)
		s.acct.wn = s.acct.wn or Winter.new()
		local wn, h = s.acct.wn, s.hero
		local band = Cash.bandOf(Cash.topLevel(s.acct, h.level))
		local ok, msg, big, cash = false, nil, nil, false
		local titles = {}
		local function why(code: string?): string
			return if code == "off" or code == nil then WW.off else if code == Bag.FULL or code == "full" then WW.full else code
		end
		-- (「collect」 = 눈꽃 모으기는 2026-11-30에 뺐다 — 사용자 "눈꽃 모으기는 삭제해  눈치우기랑 그 기반으로 사냥버프 충전하는것만 살려")
		-- 골라 받기(2026-11-30 사용자 "한번에 받는게 아니라 내가 받고싶은것만 눌러서 받을수 있어야해"): 버닝 · 여정 · 패스의 받기는 a = 받을 칸(없거나 꼴이 다르면 받지 않는다 — 모두 받는 길은 없다)
		if action == "hunt" then
			local allWas = wn.hunt.all
			local coin, bad, opened, yeop = Winter.huntClaim(wn, s.acct, h, now, band)
			if coin then
				require(script.Parent.snowTogether).add(wn.hunt.all - allWas) -- 모두 함께 눈사람(2026-12-01): 받은 「치우기」의 수를 모든 서버의 합에
				ok, msg = true, if (yeop or 0) > 0 then Format.fill(WW.huntGot2, { n = coin, m = yeop }) else Format.fill(WW.huntGot, { n = coin })
				Analytics.custom(s, "WinterHunt", coin, tostring(wn.hunt.all))
				for _, b in opened do
					fire("Megaphone", s.player, Format.fill(WW.buffOpen, { what = Winter.buffText(b) }))
				end
			else
				msg = if bad == "week" then WW.huntWeekFull elseif bad == "none" then Format.fill(WW.huntNot, { n = Winter.DATA.hunt.perStep - wn.hunt.kills % Winter.DATA.hunt.perStep }) else why(bad)
			end
		elseif action == "buy" then
			local item = Winter.item(a)
			local done, text, jackpot, title = Winter.buy(wn, s.acct, h, a, now, band, math.random())
			ok, msg, big = done == true, text, jackpot
			if ok and item then
				cash = item.kind == "mount" or item.kind == "pet" or Winter.giveLook ~= nil and (item.kind == "dskin" or item.kind == "bubble" or item.kind == "ntag") -- (말풍선 · 이름표 — 2026-11-28)
				if title then
					table.insert(titles, title)
				end
				Analytics.custom(s, "WinterBuy", item.cost, item.id)
			end
		elseif action == "burn" then
			-- (2026-11-27 사용자 "버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식": 있는 캐릭터를 이 창에서 정하던 길을 닫았다 — 만들 때만(Chars "create"의 넷째))
			ok, msg = false, WW.burnNewOnly
		elseif action == "burnTake" then
			-- a = 받을 칸의 레벨(골라 받기 — 2026-11-30)
			local n, bad, got = 0, "pick", {}
			if typeof(a) == "number" and a == math.floor(a) and a >= 1 and a <= 1000 then
				n, bad, got = Winter.burnClaim(wn, s.acct, h, s.cid, now, band, a)
			end
			ok, titles, cash = n > 0, got, n > 0
			msg = if n > 0 and not bad then nil elseif bad == "pick" then WW.pickBad elseif bad == "not" then WW.burnNot elseif bad == "low" then WW.burnLow else why(bad)
			if n > 0 then
				Analytics.custom(s, "WinterBurnTake", n, tostring(h.level))
			end
		elseif action == "journey" then
			-- 눈꽃 여정(2026-11-27): a = "m:<미션>" 그 미션 하나 · "c:<장>" 그 장의 보상(골라 받기 — 2026-11-30 · 그 전: 앞에서부터 모두)
			local n, bad, got = 0, "bad", {}
			if typeof(a) == "string" then
				n, bad, got = Winter.journeyClaim(wn, s.acct, h, now, band, a)
			end
			ok, titles, cash = n > 0, got, n > 0
			msg = if n > 0 and not bad then nil elseif bad == "none" then WW.journeyNone elseif bad == "bad" then WW.pickBad else why(bad)
			if n > 0 then
				Analytics.custom(s, "WinterJourneyTake", n, "")
			end
		elseif action == "pass" then
			-- a = "free:<단계>" · "paid:<단계>" 그 칸 하나(골라 받기 — 2026-11-30 · 그 전: 두 줄을 앞에서부터 모두)
			local n, bad, got = 0, "bad", {}
			--  (2026-12-01 밤 — 패스가 두 장: "<장>:free:<단계>"로 지난 장의 닿은 칸도 받는다 · 장이 없으면 지금 장)
			if typeof(a) == "string" and #a <= 14 then
				local which, line, k = string.match(a, "^(%d?):?(%a+):(%d+)$")
				if line then
					n, bad, got = Winter.passClaim(wn, s.acct, h, now, band, { line = line, step = tonumber(k), pass = if which ~= "" then tonumber(which) else nil })
				end
			end
			ok, titles, cash = n > 0, got, n > 0
			msg = if n > 0 and not bad then nil elseif bad == "none" then WW.passNone elseif bad == "lock" then WW.passLock elseif bad == "bad" then WW.pickBad else why(bad)
			if n > 0 then
				Analytics.custom(s, "WinterPass", n, tostring(Winter.passStep(wn)))
			end
		elseif action == "premium" then
			local done, res = CashServer.winterPremium(s)
			wn = s.acct.wn -- (저장하지 못해 되돌렸으면 새 표다)
			ok, cash = done == true, true
			msg = if ok then Format.fill(WW.premiumGot, { name = (Winter.PASSES[wn.passN or 1] or {}).name or "" }) else tostring(res)
			if ok then
				Analytics.custom(s, "WinterPremium", res, "luna")
			end
		elseif action == "premiumGift" then
			-- 프리미엄 선물(2026-12-04 S615 — 사용자 "겨울패스 프리미엄 말하는거야"): a = 받는 사람의 닉네임 → 지금 장의 프리미엄을 그 사람에게(cash.luau CashServer.winterPremiumGift)
			local done, res, to, spent = CashServer.winterPremiumGift(s, a)
			ok, cash = done == true, true
			msg = if ok then Format.fill(WW.premiumGiftSent, { to = to or "", name = Winter.giftName(Winter.phaseOf(now)), n = Format.comma(spent or 0) }) else tostring(res)
			if ok then
				Analytics.custom(s, "WinterPremiumGift", spent or 0, "luna")
			end
		end
		if action == "stamp" or action == "stamps" or action == "snowman" or action == "rank" or action == "cal" then
			-- 겨울 내내의 받기(2026-12-01 — sim/winterMore.luau): 이번 주의 도장 · 도장 보상(a = 개수) · 눈사람 단계(a) · 등급(a = id) · 달력
			local done, res = Winter.moreClaim(wn, s.acct, h, action, a, now, band)
			local MW = Winter.More.WORDS
			if done then
				ok, titles = true, res
				msg = if action == "stamp" then MW.stampGot elseif action == "cal" then MW.calGot else nil
				Analytics.custom(s, "WinterMore", 1, action)
			else
				msg = if res == "not" then (if action == "stamp" then MW.stampNot else MW.notYet) elseif res == "got" then MW.got else why(res)
			end
		end
		if ok then
			Winter.apply(wn, h, s.cid, now) -- 버닝 · 사냥 버프 · 프리미엄의 덤을 다시 붙인다
			s.dirty = true
			saveSoon(s)
			sendBag(s)
			if #titles > 0 then
				fire("TitleGot", s.player, titles)
				markName(s)
			end
			if #titles > 0 or cash then
				task.defer(sendWho, s.scene)
			end
			sendSelf(s)
		end
		return { ok = ok, msg = msg, big = big, view = Winter.view(wn, s.acct, s.cid, now),
			cash = if cash then Cash.view(s.acct, os.time(), s.passes, h.level, CashServer.prices(), CashServer.stocks(), s.hero) else nil }
	end, World.session))
end

-- world.luau가 읽힐 때(World.start 바로 위에서) 부른다: 그 파일의 것들을 받아 둔다
function Ops.install(w, d)
	World = w
	byUser, fire, markName, nearNpcId, roomOf, saveSoon, sendBag, sendSelf, sendWho, sessions, toRoom = d.byUser, d.fire, d.markName, d.nearNpcId, d.roomOf, d.saveSoon, d.sendBag, d.sendSelf, d.sendWho, d.sessions, d.toRoom
	for _, name in { "byUser", "fire", "markName", "nearNpcId", "roomOf", "saveSoon", "sendBag", "sendSelf", "sendWho", "sessions", "toRoom" } do
		assert(d[name] ~= nil, "eventOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	return Ops
end

return Ops
