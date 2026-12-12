-- 마을 눈싸움의 서버(2026-11-28 사용자: "마을에서 눈 주워서 던저서 플레이어끼리 맞추고 데미지 1 입고 눈싸움하는 그런 재미있는 요소도 만들어줘 눈집어서 던지는 눈싸움").
--  world.luau의 Net.OnServer("Snow")가 부른다. 셈 = shared/lune/sim/snowball.luau(포물선 · 맞음) · 수 = 공방 design/winter.js WINTER.event.snowball.
--  "scoop" = 눈덩이 하나(max까지 · scoop초에 하나) · "throw" = 보는 쪽으로 하나(gap초에 하나).
--   던지면 같은 맵의 모두에게 SnowFly(던진 사람의 화면은 제가 먼저 그렸다 — 받으면 건너뛴다) · 맞는 사람은 서버가 던지는 순간의 자리로 셈하고, 눈덩이가 닿는 때에
--   그 사람이 아직 그 자리 가까이(slack)에 있으면 맞는다: 체력 dmg(1 아래로는 내려가지 않는다 — 쓰러지지 않는다) · 그 사람에게 Hurt(붉은 숫자 · 깜박임) · 같은 맵의 모두에게 SnowHit(흰 눈가루).
--   맞힌 수 = 던진 사람의 계정(acct.wn.snow) — titleAt번째에 칭호 「눈싸움 대장」.
--  든 눈덩이는 저장하지 않는다(맵을 옮기면 0 — 다른 마을로 가져가지 않는다). 때 · 곳(겨울 이벤트 동안의 마을)은 서버의 시계로 다시 본다(관리자의 미리 보기면 그 날짜).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local Snow = require(lune.sim.snowball)
local Winter = require(lune.sim.winter)

local SnowFight = {}
SnowFight.SLACK = 16 -- 눈덩이가 닿을 때 맞는 사람이 처음 자리에서 이만큼(도트)까지 움직였어도 맞는다

-- 그 사람이 지금 든 눈덩이의 수(다른 맵에서 든 것은 버린다)
local function have(s): number
	if s.snowScene ~= s.scene then
		s.snowScene, s.snowBalls = s.scene, 0
	end
	return s.snowBalls or 0
end
SnowFight.have = have

-- deps = { sessions = { [player] = 세션 }, toRoom(장면, 이름, …), fire(이름, player, …), title(세션, 칭호 이름표), clock() = os.clock 대신(시험) }
function SnowFight.on(s, what: any, dir: any, deps)
	local h = s.hero
	if not h or not h.alive then
		return
	end
	local at = Winter.clock() + (s.evShift or 0)
	if not Snow.on(s.scene, at) then
		return
	end
	local D = Snow.DATA
	local now = if deps.clock then deps.clock() else os.clock()
	local n = have(s)
	if what == "scoop" then
		-- (화면은 scoop초마다 보낸다 — 서버는 조금 너그럽게: 0.8배)
		if n < D.max and now - (s.snowScoopAt or -99) >= D.scoop * 0.8 then
			s.snowScoopAt = now
			s.snowBalls = n + 1
		end
		deps.fire("SnowHave", s.player, s.snowBalls or 0)
		return
	elseif what ~= "throw" then
		return
	end
	if n <= 0 or now - (s.snowThrowAt or -99) < D.gap * 0.8 then
		deps.fire("SnowHave", s.player, n)
		return
	end
	local d = if dir == -1 then -1 else 1
	s.snowThrowAt = now
	s.snowBalls = n - 1
	-- 주간 테마의 「눈덩이 n번 던지기」(2026-12-01 밤 점검 — 그 전: 「맞히기」를 맞힌 때에 셌다. 눈덩이의 표적은 같은 방의 다른 사람뿐이라 혼자서는 0에서 움직이지 않았다)
	if s.acct then
		s.acct.wn = s.acct.wn or Winter.new()
		Winter.More.count(s.acct.wn.mo, "snow", 1, at) -- (at = 이벤트의 시계 — now는 던진 간격을 재는 시계다)
		s.dirty = true
	end
	local hx, hy = Snow.hand(h.x, h.y, d)
	local targets, byId = {}, {}
	for _, t in deps.sessions do
		if t ~= s and t.scene == s.scene and t.hero and t.hero.alive and t.player and not t.shop then -- (상점 안의 사람은 그 맵에 보이지 않는다 — 2026-12-02 전면 점검)
			local id = t.player.UserId
			table.insert(targets, { id = id, x = t.hero.x, y = t.hero.y })
			byId[id] = { s = t, x = t.hero.x, y = t.hero.y }
		end
	end
	-- 산타 레이드(2026-12-02 — server santaRaid.luau): 그 맵에 맞을 수 있는 산타가 있으면 표적에 넣는다(산타의 몸은 크다 — w · h)
	local SantaRaid = require(script.Parent.santaRaid)
	local santa = SantaRaid.target(s.scene)
	if santa then
		table.insert(targets, santa)
	end
	deps.toRoom(s.scene, "SnowFly", s.scene, s.player.UserId, hx, hy, d)
	deps.fire("SnowHave", s.player, s.snowBalls)
	local id, tt, bx, by = Snow.hit(hx, hy, d, targets)
	if not id then
		return
	end
	local scene = s.scene
	if id == "santa" then
		local x0 = santa.x
		if deps.now then
			SantaRaid.land(s, scene, x0, bx, by, deps)
		else
			task.delay(tt, function()
				SantaRaid.land(s, scene, x0, bx, by, deps)
			end)
		end
		return
	end
	local function land()
		local e = byId[id]
		local t = e and e.s
		if not t or t.scene ~= scene or not t.hero or not t.hero.alive then
			return
		end
		if math.abs(t.hero.x - e.x) > SnowFight.SLACK or math.abs(t.hero.y - e.y) > SnowFight.SLACK * 2 then
			return -- 그새 비켰다
		end
		local hp = t.hero.hp or 1
		t.hero.hp = math.max(1, hp - D.dmg) -- (쓰러지지 않는다)
		t.dirty = true
		deps.fire("Hurt", t.player, { dmg = D.dmg, hp = t.hero.hp, from = "snow", dead = false })
		if deps.sendSelf then
			deps.sendSelf(t) -- (체력 띠 — 몬스터에게 맞은 때와 같은 길)
		end
		deps.toRoom(scene, "SnowHit", scene, id, bx, by, D.dmg, s.player.UserId)
		SnowFight.matchHit(s, t, at, deps) -- 대형마을의 눈싸움 한 판(2026-12-01)
		if s.acct then
			s.acct.wn = s.acct.wn or Winter.new()
			local count, reached = Snow.count(s.acct.wn)
			-- (주간 테마의 수는 던질 때 센다 — 위)
			s.dirty = true
			deps.fire("SnowHave", s.player, have(s), count)
			if reached then
				deps.title(s, D.title)
			end
		end
	end
	if deps.now then
		land() -- (시험: 기다리지 않는다)
	else
		task.delay(tt, land)
	end
end

-- ---------- 대형마을의 「눈싸움 한 판」(2026-12-01 사용자: "대형마을에서 눈싸움하는거 만들고" — 셈 sim/snowball.luau Snow.matchAt · 설계 design/winter.js snowball.match) ----------
--  방(장면의 이름 — 채널마다)마다의 판: { id = 판의 번호 · score = { 청, 백 } · team = { [사람] = 1 | 2 } · size = { 청의 수, 백의 수 } · hits = { [사람] = 맞힌 수 } · sess = { [사람] = 세션 } }
SnowFight.matches = {}
local Format = require(lune.ui.format)
local function matchOf(scene: any, at: number)
	if not Snow.matchScene(scene) or not Winter.on(at) then
		return nil
	end
	local id = Snow.matchAt(at)
	if not id then
		return nil
	end
	local m = SnowFight.matches[scene]
	if not m or m.id ~= id then
		m = { id = id, score = { 0, 0 }, team = {}, size = { 0, 0 }, hits = {}, sess = {} }
		SnowFight.matches[scene] = m
	end
	return m
end
local function teamOf(m, s, deps): number
	local uid = s.player.UserId
	local t = m.team[uid]
	if not t then
		t = if m.size[1] <= m.size[2] then 1 else 2
		m.team[uid], m.sess[uid] = t, s
		m.size[t] += 1
		local MW = Snow.MATCH.words
		deps.fire("SnowMatch", s.player, Format.fill(MW.join, { team = MW.teams[t] }), t)
	end
	m.sess[uid] = s -- (2026-12-12 S735: 판 도중에 다시 접속했다 — 전에는 앞 접속을 쥐고 있어 점수 소식도 · 판의 눈꽃도 오지 않았다)
	return t
end
-- s가 t를 맞혔다: 한 판 중인 방이면 두 사람을 팀에 넣고(처음이면) 다른 팀일 때 점수
function SnowFight.matchHit(s, t, at: number, deps)
	local m = matchOf(s.scene, at)
	if not m then
		return
	end
	local a, b = teamOf(m, s, deps), teamOf(m, t, deps)
	if a == b then
		return
	end
	local uid = s.player.UserId
	m.score[a] += 1
	m.hits[uid] = (m.hits[uid] or 0) + 1
	local text = Format.fill(Snow.MATCH.words.score, { a = m.score[1], b = m.score[2] })
	for id, p in m.sess do
		if p.scene == s.scene and p.player then
			deps.fire("SnowMatch", p.player, text, m.team[id])
		end
	end
end
-- 서버가 몇 초마다 부른다: 한 판이 시작한 큰 마을의 사람에게 한 번 알리고 · 끝난 판을 셈한다(눈꽃 — deps.give(세션, 수))
function SnowFight.tick(deps, at: number)
	local MT = Snow.MATCH
	if not MT then
		return
	end
	local id = if Winter.on(at) then Snow.matchAt(at) else nil
	if id then
		for _, s in deps.sessions do
			if s.hero and s.player and s.snowMatchSeen ~= id and Snow.matchScene(s.scene) and Snow.on(s.scene, at) then
				s.snowMatchSeen = id
				deps.fire("Megaphone", s.player, MT.words.start)
			end
		end
	end
	for scene, m in SnowFight.matches do
		if m.id ~= id then
			SnowFight.matches[scene] = nil
			local a, b = m.score[1], m.score[2]
			local won = if a > b then 1 elseif b > a then 2 else 0
			for uid, p in m.sess do
				if p.player and deps.sessions[p.player] == p and p.hero and p.acct then
					local MW = MT.words
					local text
					if (m.hits[uid] or 0) < MT.minHits then
						text = Format.fill(MW.few, { a = a, b = b, n = MT.minHits })
					else
						p.acct.wn = p.acct.wn or Winter.new()
						if Winter.More.matchTake(p.acct.wn.mo, at, MT.daily) then
							local n = if won == 0 then MT.draw elseif m.team[uid] == won then MT.win else MT.lose
							if not deps.give(p, n) then
								p.acct.wn.mo.sn -= 1 -- 가방이 차서 못 받았다: 하루의 수에서 되돌린다(2026-12-01 밤 최종 점검)
								text = Winter.DATA.words.full
							else
								text = if won == 0 then Format.fill(MW.draw, { a = a, b = b, n = n }) else Format.fill(MW.win, { team = MW.teams[won], a = a, b = b, n = n })
							end
						else
							text = Format.fill(MW.capped, { a = a, b = b })
						end
						p.dirty = true
					end
					deps.fire("Megaphone", p.player, text)
				end
			end
		end
	end
end

return SnowFight
