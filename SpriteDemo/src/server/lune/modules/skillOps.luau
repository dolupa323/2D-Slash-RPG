-- 스킬 쓰기(Net "Skill" — onSkill: 누른 스킬이 쓸 수 있는지 · 다시 쓰기 · 마나 · 판정 · 버프 · 소환 · 설치 · 이동기 …) — world.luau에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다.
--  world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다. World.start가 Ops.onSkill을 outside()로 감싸 신호에 달고 onSkill2(시간이 된 장치가 다시 쓴다)에도 그것을 넣는다(옮기기 전과 같다).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Admin = require(script.Parent.admin) -- 누가 관리자인가(서버에만 있다)
local Buffs = require(lune.sim.buffs)
local COMBAT = require(lune.data["combat.generated"])
local Caster = require(lune.sim.caster) -- 몸을 옮기는 스킬의 목록(Caster.MOVERS — onMove)
local Hero = require(lune.sim.hero)
local Kit = require(lune.sim.kit)
local Party = require(lune.sim.party)
local Passives = require(lune.sim.passives) -- 2~4차의 패시브(충격파 · 넘치는 힘 · 꺼지지 않는 불은 여기서 때를 본다)

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local LOAD_STALE, applyResult, arrived, book, fire, inRoom, matesIn, pending, roomOf, sendBuffs, sendSelf, sendWho, sessions, skillPlace -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

local function onSkill(player, id: string, seg: number, x: number, y: number, dir: number, hot: boolean?) -- hot = 화면이 그 판을 살라맨더의 강화판으로 그렸는가(2026-11-04 — sim/kit.luau Kit.empower)
	local s = sessions[player]
	if s and s.hero then
		-- 기술을 쓴다 = 화면이 열렸다(옮긴 뒤의 긴 보호를 끝낸다). 단 서버가 옮긴 지 LOAD_STALE초 안이고 새 맵의 자리 보고가 아직 없으면 옮겨지기 전에 떠난 기술일 수 있다 —
		--  그것으로 긴 보호(LOAD_GUARD)를 끝내지 않는다(2026-11-19 검토: 토벌의 다음 방으로 다 같이 옮겨질 때 치고 있던 사람은 막이 걷히기도 전에 보호가 2.5초로 줄어 맞았다)
		if not (s.loading and World.now - s.loading < LOAD_STALE) then
			arrived(s)
		end
		if s.riding then
			s.riding = false -- 기술을 쓰면 탈것에서 내린다(design/ride.js — 화면은 먼저 내린다)
			sendWho(s.scene)
		end
		require(script.Parent.chairOps).fight(s) -- 의자(2026-12-18 S799): 기술을 쓰면 일어나고 5초 동안 못 앉는다
		if seg == nil or seg == 1 then
			require(script.Parent.macroGuard).onSkill(s, id) -- 매크로 확인: 같은 스킬을 다시 누른 간격(2026-10-23)
		end
		-- 매크로 확인 문제가 떠 있는 동안은 스킬을 받지 않는다(2026-10-24 사용자 "매크로 완전히 파훼할수있어야해" — 전에는 문제가 떠 있어도 매크로가 계속 쳤다)
		if s.hero.inCheck then
			return
		end
		if (s.hero.iced or 0) > 0 then
			return -- 얼음 감옥에 갇힌 동안은 기술을 받지 않는다(얼어붙은 검은 발톱 — sim/frostgim.luau · 2026-12-03 · 화면도 막는다)
		end
		s.hero.inCine = false -- 기술을 쓴다 = 장면을 보는 중이 아니다(장면 동안 맞지 않는 것을 싸움에 쓰지 못하게 — 2026-10-18 검토)
	end
	-- 온오프 사출기: 누르면 켜고 끈다(쓰는 동작이 없다 — 켜 두면 주력기가 맞을 때 저절로 나간다. sim/kit.luau)
	if s and s.hero and s.hero.alive and Kit.isToggle(s.hero, id) then
		Kit.toggle(s.hero)
		sendSelf(s)
		return
	end
	if s and s.hero and not Kit.faceOk(s.hero, id) then
		return -- 무니의 두 얼굴(2026-11-20 — sim/kit.luau): 「가호」의 얼굴(<이름표>_g)은 「가호」에서만 · 얼굴이 있는 스킬은 「검」에서만 쓴다
	end
	-- 버프(갱신 · 파티 · 생존 · 극딜 · 공용): 누르면 바로 걸린다(쓰는 동작이 없다 — 다른 동작 중에도 걸린다). 파티 버프는 가까운 파티원에게도 걸린다
	if s and s.hero and s.hero.alive and Buffs.instant(id) then
		local hero = s.hero
		local pow = Buffs.cast(hero, id, World.now)
		if pow then
			-- 버프와 함께 놓이는 것(작은 태양)
			if COMBAT.placed[id] then
				hero.dir = dir
				local result = { hits = {}, kills = {} }
				roomOf(s.field):place(hero, id, pow, result)
				applyResult(s, s.field, result)
			end
			skillPlace(s, x, y)
			local fxd = Buffs.data[id].fx
			local reach = fxd.party -- (무니의 달의 숨결 · 달의 축복: 2026-12-21 S818부터 「검」에서도 파티에게 — 전에는 graceParty로 「검」에서 나에게만이었다)
			if fxd.one then
				-- 「앞쪽」 = 누른 때의 방향(2026-11-29 — 그 전에는 서버가 마지막으로 안 방향이라, 돌아서자마자 누르면(시퀀스도) 앞의 파티원 대신 나 · 뒤의 사람에게 걸렸다: 시험 215 ②)
				if dir == 1 or dir == -1 then
					hero.dir = dir
				end
				World.buffOne(s, id, pow, fxd.one) -- 한 명에게만 거는 버프(달빛 고취)
			end
			local bubbles = Kit.haloSpend(hero, id) -- (쓴 버블의 수 — 2026-11-23)
			if bubbles > 0 then
				World.haloCheer(s, bubbles) -- 만월의 고취(무니의 달무리 — 2026-11-21): 가까운 파티원 모두 잠시 데미지 +
			end
			-- 달 수정(무니 — 2026-11-23): 수정에서도 나가는 버프(만월의 기도)는 수정의 둘레(같은 거리)에 있는 파티원에게도 걸린다(sim/room.luau Room:echoSpot)
			local spot = if reach and reach < 9999 then roomOf(s.field):echoSpot(hero, id) else nil
			if reach then
				-- Party.mates는 [번호] = 캐릭터(level을 본다)를 받는다 — 세션을 넘기면 level이 없어 오류가 났다(2026-10-18 검토: 파티원에게 버프가 가지 않았다)
				local here, sessionOf = {}, {}
				for _, o in inRoom(s.scene) do
					if o.hero.alive then
						here[o.hero.id], sessionOf[o.hero.id] = o.hero, o
					end
				end
				for _, mid in Party.near(book, hero.id, here) do -- 같은 맵의 파티원 모두(레벨 차이를 보지 않는다 — 2026-10-24: 전에는 경험치 나누기의 목록이라 20레벨 넘게 차이 나면 받지 못했다)
					local o = sessionOf[mid]
					-- reach 9999 = 같은 맵의 파티원 모두(높이도 보지 않는다 — 2026-10-23: 120도트 위 · 아래 층의 파티원은 「같은 맵 모두」인데도 받지 못했다)
					if o and o ~= s and (reach >= 9999 or (math.abs(o.hero.x - hero.x) <= reach and math.abs(o.hero.y - hero.y) <= math.min(reach, 120)) or (spot and math.abs(o.hero.x - spot.x) <= reach and math.abs(o.hero.y - spot.y) <= math.min(reach, 120))) then
						Buffs.give(o.hero, id, pow, hero.x, hero.y, hero.id) -- (by = 건 사람 — 길드 보스의 방은 남이 건 버프를 걷는다 · 2026-12-08)
						sendSelf(o)
						sendBuffs(o)
					end
				end
			end
			-- 방의 다른 사람들에게: 이 사람이 버프를 건다(걸리는 순간의 이펙트)
			for _, other in inRoom(s.scene) do
				if other ~= s then
					fire("Act", other.player, hero.id, id, 1, hero.x, hero.y, dir, 0)
				end
			end
			sendSelf(s)
			sendBuffs(s)
		end
		return
	end
	-- 설치 · 소환 가운데 누르면 바로 놓이는 것(화로 · 망령 · 수호령): 쓰는 동작이 없다. 다시 쓰기 · 태우는 영혼을 본다
	local placed = COMBAT.placed[id]
	if s and s.hero and s.hero.alive and placed and placed.cast == "instant" then
		local hero = s.hero
		if placed.who ~= hero.class or (hero.skills[id] or 0) < 1 or (hero.cds[id] or 0) > World.now or (placed.cost and hero.kit.souls < placed.cost) then
			return
		end
		if placed.cost then
			hero.kit.souls -= placed.cost
		end
		if placed.cd > 0 then
			hero.cds[id] = World.now + placed.cd
		end
		skillPlace(s, x, y)
		hero.dir = dir
		local result = { hits = {}, kills = {} }
		roomOf(s.field):place(hero, id, Hero.skillScale(hero.skills[id], placed.max), result)
		for _, other in inRoom(s.scene) do
			if other ~= s then
				fire("Act", other.player, hero.id, id, 1, hero.x, hero.y, dir, 0)
			end
		end
		applyResult(s, s.field, result)
		sendSelf(s)
		if placed.atk then
			World.sendSums(s) -- 리퍼의 소환수(2026-12-01)
		end
		return
	end
	-- 2~4차의 쓰는 스킬(사냥기 · 보스기 · 공격기 · 큰 기술 · 바인드 · 회복): 직업 묶음의 그 스킬을 방이 돌린다(sim/caster.luau).
	--  구간마다 온다 — 누르고 있는 구간을 뗀 때 · 이어 누른 때 · 땅에 닿은 때는 화면만 안다. 방은 그 구간이 너무 이르지 않은지만 본다
	local castDef = COMBAT.cast[id]
	if s and s.hero and s.hero.alive and castDef then
		local hero = s.hero
		if castDef.who ~= hero.class or Hero.skillLevel(hero, id) < 1 or typeof(seg) ~= "number" then
			return
		end
		local now = World.now
		local cutPart = nil -- 잇기로 받은 1차 기술의 지금 구간(World.cutReady)
		if seg == 1 then
			if (hero.cds[id] or 0) > now + 0.1 then
				return -- (다시 쓰기: 0.1초 앞까지는 받는다 — 화면은 누른 때부터 세어 네트워크가 흔들리면 조금 일찍 온다 · 받으면 다음 다시 쓰기는 원래 끝난 때부터 센다(아래) — 2026-12-03 점검)
			end
			-- 다시 쓰기가 없는 순간 기술(리븐 섬영 — 2026-12-19 S804q): Caster.INSTANT_GAP초보다 잦게 오면 받지 않는다(매크로 막기 — 화면도 그 간격으로만 보낸다 · 0.05초는 네트워크가 흔들리는 몫)
			if castDef.cd <= 0 and hero.instAt and now - (hero.instAt[id] or -9) < Caster.INSTANT_GAP - 0.05 then
				return
			end
			-- 각성기(2026-11-14 — sim/awaken.luau): 보스와의 싸움에서는 그 싸움에 한 번 · Lv.150부터
			if castDef.type == "awaken" and (not require(lune.sim.awaken).can(roomOf(s.field), hero) or hero.level < require(lune.sim.awaken).LV) then
				return
			end
			-- 아직 열지 않은 각성기(2026-11-16 — 공방 jobs.js AWAKEN.open = false): 관리자만 쓴다(배운 기록이 있어도 받지 않는다)
			if castDef.type == "awaken" and not require(lune.sim.awaken).OPEN and not Admin.is(s.player) then
				return
			end
			if s.skill and now < s.skill.free - 0.1 - World.lag(s.skill, hero) and not (require(lune.kitset).skill(id) or {}).anytime then -- (World.lag: 서버의 때가 화면보다 늦은 몫 — 2026-12-03)
				-- 잇기(살라맨더의 연환 — 2026-11-30): 1차 기술의 타가 모두 나간 뒤(out)면 거두는 동작을 건너뛰고 받는다
				local ready, part = World.cutReady(s.skill, now, hero)
				if not (Kit.chainPair(hero, s.skill.id, id) and ready) then
					return -- 1차의 기술을 쓰는 중이다(다른 동작 중에도 쓰는 것 — 리븐의 섬영 — 은 받는다: 2026-10-31)
				end
				cutPart = part
			end
		end
		local was = hero.dir
		hero.dir = dir
		local key = s.field -- 몬스터가 도는 방(2026-12-28 S877 — 사람들에게 알리는 것은 s.scene)
		-- 쓴 자리: 서버가 아는 자리와 크게 다르지 않으면 화면이 말한 자리를 받아 적는다(이동 몫 안에서) — 받아 주지 않는 기술이면 되돌린다(2026-10-18 검토)
		local ox, oy, ob = hero.x, hero.y, s.moveBudget
		skillPlace(s, x, y)
		local fromX, fromY = hero.x, hero.y -- (이동기는 시작하는 순간 몸이 도착한 자리에 있다 — 다른 사람들에게는 떠난 자리를 알린다: 아래 Act · 2026-12-27 S869)
		local ok, lv, enh = roomOf(key).caster:begin(hero, id, seg, matesIn(key, hero), { hot = if typeof(hot) == "boolean" then hot else nil, claim = if typeof(hot) == "number" then hot else nil }) -- claim = 화면이 센 모은 단계(2026-11-11 밤 — Kit.chargeClaim)
		if not ok then
			hero.dir = was
			hero.x, hero.y, s.moveBudget = ox, oy, ob
			return
		end
		if seg == 1 and s.skill and s.skill.free > now then
			if cutPart then
				World.cutRest(s.skill, cutPart) -- (잇기로 받았다: 그 1차 기술의 뒤 구간 — 화면이 그리지 않는 것 — 의 타를 버린다)
			end
			s.skill.free = now -- (잇기로 받았다: 1차 기술은 여기서 끝난 것으로 적는다)
		end
		-- 이 스킬이 몸을 옮긴다(순간이동 · 돌진) — 잠깐은 멀리 간 자리 보고도 받는다(onMove). 몸을 옮기는 스킬만이다(2026-10-18 검토 — Caster.MOVERS:
		--  서버가 그 스킬을 돌리며 g.move · g.teleport를 부른 적이 있는 것. 처음 쓰는 때는 그 순간에 hero.warpMark가 선다)
		if Caster.MOVERS[id] then
			hero.warpAt = now
			if castDef.type ~= "move" then
				hero.warpShort = nil -- (앞서 쓴 텔레포트의 표시 — 이 스킬은 멀리 간 자리를 받는다)
			end
		end
		if seg == 1 and castDef.type == "awaken" then
			require(lune.sim.awaken).used(roomOf(key), hero, id, now) -- 각성기: 무적(guard초) · 다시 쓰기 60초 · 보스와의 싸움이면 그 싸움 동안 잠근다(2026-11-14)
			sendSelf(s)
		elseif seg == 1 and castDef.cd > 0 and not Kit.noCd(hero, castDef.type) then -- (사신 각성: 리퍼가 사신으로 변해 있는 동안 사냥기 · 공격기의 다시 쓰기가 없다 — 2026-10-31 · 어디서나 2026-11-10)
			hero.cds[id] = math.max(now, hero.cds[id] or 0) + castDef.cd -- (일찍 받았으면 원래 끝난 때부터 — 위 0.1초)
		elseif seg == 1 and castDef.cd <= 0 and (require(lune.kitset).skill(id) or {}).instant then
			hero.instAt = hero.instAt or {}
			hero.instAt[id] = now -- (다시 쓰기가 없는 순간 기술 — 위 INSTANT_GAP)
		end
		-- the bow's basic attack (S845): its tier (1-4, from the learned upgrade passives) rides in the lv slot so other screens draw that tier (kits/bow.luau actLv)
		local actKit = require(lune.kitset).of(hero.class)
		local actLv = (if actKit and actKit.actLv then actKit.actLv(hero.skills, id) else nil) or lv or 0
		for _, other in inRoom(s.scene) do
			if other ~= s then
				fire("Act", other.player, hero.id, id, seg, if castDef.type == "move" then fromX else hero.x, if castDef.type == "move" then fromY else hero.y, dir, actLv, enh == true, Kit.mode(hero)) -- (끝 = 사출기의 모습 — 무니의 모드, 2026-11-19) -- (enh = 강화판 — 그 사람들의 화면도 강화판을 그린다)
			end
		end
		if enh then
			sendSelf(s) -- 열기를 모두 썼다(퀵슬롯의 빛이 꺼진다)
		end
		return
	end
	local def = COMBAT.skills[id]
	if not s or not def or not s.hero or not s.hero.alive or def.who ~= s.hero.class or Hero.skillLevel(s.hero, id) < 1 then
		return
	end
	local cutKit = false -- 잇기(살라맨더의 연환 — 2026-11-30): 2~4차 기술의 타가 모두 나간 뒤면 그 거두기를 건너뛰고 이 1차 기술을 받는다(아래에서 그 기술을 닫는다)
	if roomOf(s.field).caster:busy(s.hero) then
		cutKit = seg == 1 and roomOf(s.field).caster:canCut(s.hero, id)
		if not cutKit then
			return -- 2~4차의 스킬을 쓰는 중이다(뒤 구간도 — 2026-10-18 검토: 전에는 첫 구간만 보아 겹쳐 쓸 수 있었다)
		end
	end
	local haste = Buffs.haste(s.hero) -- 공격 속도 버프: 동작과 타격이 그만큼 빨라진다(이동기는 그대로)
	if def.type == "move" then
		haste = 1
	end
	local segDef = def.segs[seg]
	if not segDef or seg ~= math.floor(seg) then
		return
	end
	local now = World.now
	local last = s.skill
	local prev = def.segs[seg - 1]
	local charged = nil -- 힘을 모아 쳤으면 { mul 피해의 배수, reach 더 닿는 거리, level 단계 }
	-- 이 구간이 시작한 때로 적는 시각: 조금 일찍 온 요청(네트워크의 흔들림)은 받되, 시각은 앞 동작이 끝난 때로 적는다 —
	--  일찍 받은 만큼이 쌓여 기술이 빨라지지 않게(2026-10-18 검토: 1차 연속기를 앞당겨 보내 1.7배쯤 빨랐다)
	local start = now
	if seg == 1 then
		-- 앞 기술이 아직 안 끝났다(0.35초 앞까지는 받는다 — 시각은 앞 기술이 끝난 때로 적으니 빨라지지 않는다. 2026-11-03 액시온 제보: 끝까지 모아 친 뒤 키를 누른 채 이어 쓰면
		--  다음 판의 알림이 네트워크가 흔들려 0.1초 넘게 빨리 닿을 때 그 판을 통째로 버려, 화면은 모아 친 그림을 그렸지만 피해가 없었다 — 전에는 0.1초)
		-- 잇기(살라맨더의 연환 — 2026-11-30): 앞 1차 기술의 타가 모두 나간 뒤(out)면 거두는 동작을 건너뛴다 — 시각도 지금으로 적는다
		local ready, part = false, nil
		if last ~= nil and last.free > now then
			ready, part = World.cutReady(last, now, s.hero)
		end
		local cut = last ~= nil and last.free > now and Kit.chainPair(s.hero, last.id, id) and ready
		if cut and part then
			World.cutRest(last, part) -- (그 1차 기술의 뒤 구간의 타를 버린다 — 화면은 그 구간을 그리지 않는다)
		end
		if last and now < last.free - 0.35 and not cut then
			return
		end
		if last and last.free > now and not cut then
			start = last.free
		end
		if def.cd > 0 and s.cds and s.cds[id] and now < s.cds[id] - 0.1 then
			return -- (0.1초 앞까지는 받는다 — 위 2~4차와 같이 · 2026-12-03)
		end
		if cutKit then
			roomOf(s.field).caster:cut(s.hero) -- 쓰던 2~4차 기술을 닫는다(아직 안 터진 장은 마저 터진다)
		end
	elseif segDef.next or prev.charge then
		-- 한 번 더 눌러 잇는 구간(next) · 힘을 모으는 구간(charge)의 다음 구간: 바로 앞 구간이어야 한다.
		--  next = 앞 구간이 반쯤 지난 뒤부터 끝난 직후까지 / charge의 다음 = 앞 구간이 끝난 뒤부터, 끝까지 모으는 시간이 지난 직후까지(키를 뗄 때 온다)
		if not (last and last.id == id and last.seg == seg - 1) then
			return
		end
		local elapsed = now - last.at
		local hold = if prev.charge then Kit.chargeTime(s.hero, id) else 0
		local prevTime = prev.time / haste
		-- 화면은 앞 구간이 끝난 뒤에 다음 구간을 보낸다(boot) — 끝나기 0.15초 전부터 받는다(전에는 next를 앞 구간의 40%부터 받아 연속기를 앞당길 수 있었다)
		local from = prevTime - 0.15 - (last.lead or 0) -- (앞 구간이 줄을 서서 그 시각(last.at)이 화면보다 늦게 적혔으면 그만큼 더 — World.lag · 2026-12-03 점검: 그 전에는 모으기의 다음 구간(피해가 모두 든 구간)이 버려졌다)
		-- 끝까지 모으는 시간 뒤 1.0초까지 받는다(전에는 0.4 — 화면의 「전투 호흡」 몫이 한 박자 낡았거나 네트워크가 흔들리면 그보다 늦게 와 버려졌다 · 2026-11-03 · 모은 단계는 끝까지를 넘지 않는다)
		if elapsed < from or elapsed > prevTime + hold + 1.0 then
			return
		end
		start = math.max(now, last.at + prevTime)
		if prev.charge then
			-- 모은 단계는 서버가 흐른 시간으로 셈한다(화면이 말한 단계를 믿지 않는다). 만월 동안에는 모으지 않아도 끝까지 모은 것으로 친다
			local held = if Buffs.full(s.hero) then hold else math.min(elapsed - prevTime, hold)
			-- 넘치는 힘(액시온 4차): 끝까지 모은 강타를 맞힌 직후(3초)의 강타는 2단계에서 모으기 시작한다 — 톡 치면 2단계, 두 단계만 더 모으면 끝까지(한 번 쓰면 사라진다).
			--  2026-10-28 사용자 "넘치는힘 패시브가 적용되는게 맞아?": 전에는 「적어도 2단계」였다 — 누르고 있으면 0단계부터 다시 세어 아무 이득이 없었다(끝까지 모으면 저절로 나가는 액시온은 늘 누르고 있다)
			local surge = Passives.get(s.hero, "surge")
			local surged = surge ~= nil and hold > 0 and not Buffs.full(s.hero) and s.hero.pass.surge > roomOf(s.field).time
			local level, mul, reach = Kit.charge(s.hero, id, held, if surged then surge.surgeFrom else nil)
			-- 화면이 센 단계(여섯째 값이 숫자 — 모으기 다음 구간)와 맞춘다: 흔들림 안이면 화면의 단계로(보이는 범위 = 맞는 범위 — sim/kit.luau Kit.chargeClaim · 2026-11-11 밤)
			if not Buffs.full(s.hero) and typeof(hot) == "number" then
				local levelsN = Kit.chargeLevels(s.hero)
				local fixed = Kit.chargeClaim(level, hot, held, if levelsN > 0 then hold / levelsN else 0, if surged then surge.surgeFrom else 0, levelsN)
				if fixed ~= level then
					level = fixed
					mul, reach = Kit.chargeAt(s.hero, level, id)
				end
			end
			if surged then
				s.hero.pass.surge = -1e9
			end
			if level > 0 then
				charged = { mul = mul, reach = reach, level = level, surged = surged } -- surged = 모으지 않고 얻은 단계(이 타로는 넘치는 힘이 다시 켜지지 않는다)
			end
		end
	else
		return -- 저절로 이어지는 구간은 서버가 잇는다(화면이 보낼 일이 없다)
	end
	local hero = s.hero
	-- 살라맨더의 강화판(2026-11-04 — 열기가 가득 찬 채 쓴 1차의 사냥기 · 보스기): 열기를 모두 쓰고 그 판의 모든 타가 그 배수만큼 세다(sim/kit.luau Kit.empower — 그 판의 타는 열기를 채우지 않는다)
	--  강화판의 범위(design/combat.js의 core.enh.first — 화염 광선: 앞으로 182 더 · 위로 3배). charged는 그 판에 하나다(살라맨더의 열기는 한 판에 한 번 오른다 — room.luau kitAfter의 cast)
	local enh = if seg == 1 then Kit.empower(hero, def.type, if typeof(hot) == "boolean" then hot else nil, id) else nil
	if enh then
		local far = COMBAT.kit.salamander.core.enh.first[id]
		charged = { mul = enh, reach = if far then far.reach else 0, tall = if far then far.up else 1, level = 0, enh = true }
		sendSelf(s)
	end
	charged = charged or { mul = 1, reach = 0, level = 0 }
	-- 깊은 호흡(액시온 — 2026-12-03): 모으는 구간이 열리면 그동안(방의 시각)을 적고, 그 다음 구간(내리치기)에서 덜 받은 피해만큼 세진다(Passives.breathTake)
	if prev and prev.charge then
		local bm = Passives.breathTake(s.hero)
		if bm > 1 then
			charged = table.clone(charged)
			charged.mul *= bm
		end
	elseif s.hero.pass then
		s.hero.pass.breathTill, s.hero.pass.breathSaved = nil, nil -- (다른 기술을 썼다 — 모으던 것은 끝났다)
	end
	-- 쓴 자리: 서버가 아는 자리와 크게 다르지 않으면 클라이언트가 말한 자리를 받아 적는다(판정은 맞는 순간의 자리로 한다 · 이동 몫 안에서)
	skillPlace(s, x, y)
	hero.dir = dir
	-- 저절로 이어지는 뒤 구간은 한꺼번에 받는다 — 한 번 더 눌러 잇는 구간(next) · 힘을 모으는 구간(charge)의 다음 구간 앞에서 끊는다(그것들은 따로 온다)
	local free = start + segDef.time / haste
	local startAt = (start - now) * haste -- 늦은 판정의 때(아래 pending — 동작의 시간으로 적고 haste로 나눈다)도 그 시각부터
	local segs = { seg }
	for i = seg + 1, #def.segs do
		if def.segs[i].next or def.segs[i - 1].charge then
			break
		end
		table.insert(segs, i)
		free += def.segs[i].time / haste
	end
	s.skill = { id = id, seg = segs[#segs], at = start, free = free, out = start, parts = {}, lead = start - now, haste = haste } -- lead · haste = World.lag(2026-12-03) -- out = 이 구간들의 마지막 타가 나가는 때(아래에서 적는다 — 살라맨더의 잇기가 본다) · parts[구간] = { from 시작 · out 그 구간의 마지막 타 }(World.cutReady)
	hero.actUntil = roomOf(s.field).time + (free - now) -- 기술의 동작을 하는 동안(굳센 자세: 그동안은 받는 피해가 더 준다)
	if segDef.charge and hero.pass then
		hero.pass.breathTill = roomOf(s.field).time + (free - now) + Kit.chargeTime(hero, id) + 1.0 -- 깊은 호흡: 모으는 동안(서버가 다음 구간을 받는 끝까지 — 위 charge의 다음 구간)
	end
	if def.cd > 0 then
		s.cds = s.cds or {}
		s.cds[id] = math.max(now, s.cds[id] or 0) + def.cd -- (일찍 받았으면 원래 끝난 때부터 — 위 0.1초 · 2026-12-03)
	end
	local key = s.field -- 몬스터가 도는 방(2026-12-28 S877)
	-- 방의 다른 사람들에게: 이 사람이 이 기술의 이 구간을 쓴다(그 사람들의 화면에서 동작이 나온다)
	for _, other in inRoom(s.scene) do
		if other ~= s then
			fire("Act", other.player, hero.id, id, seg, hero.x, hero.y, dir, if charged then charged.level else 0, enh ~= nil, Kit.mode(hero))
		end
	end
	-- 쓰는 동작이 있는 설치(연막탄 · 수정 심기 · 저승문): 그 동작의 그 장에서 놓인다(연막탄은 그 자리에 버프가 걸린다)
	if seg == 1 and placed and placed.cast == "seg" then
		table.insert(pending, {
			at = start + placed.at / haste,
			fn = function()
				local cur = sessions[player]
				if not cur or cur.field ~= key or cur.hero ~= hero or not hero.alive then
					return -- 나갔다 · 맵을 옮겼다 · 다른 캐릭터로 다시 들어왔다(2026-10-18 검토 — 옛 캐릭터의 스킬이 새 캐릭터로 맞지 않게)
				end
				local pow = Hero.skillScale(cur.hero.skills[id] or 0, placed.max)
				local result = { hits = {}, kills = {} }
				if placed.buff and Buffs.is(id) then
					Buffs.give(cur.hero, id, pow, cur.hero.x, cur.hero.y)
					sendBuffs(cur)
				end
				roomOf(key):place(cur.hero, id, pow, result)
				applyResult(cur, key, result)
				sendSelf(cur)
			end,
		})
	end
	-- 충격파(액시온 2차 — 2026-10-28 리마스터: 한 번 더 치지 않는다 · 사용자 "딜도 단일타수로 빵 뜨고"): 끝까지 모아 친 대지 강타는 그 타가 세지고(shock),
	--  양옆의 가시가 땅을 따라 wide도트까지 닿으며, 맞은 보통 적을 stun초 넘어뜨린다(설계 PASSIVE.ax_shock)
	local hits = def.hits
	local shock, shockS = Passives.get(hero, "shock")
	if shock and id == "ax_slam" and charged and charged.level >= Kit.chargeLevels(hero) then
		hits = {}
		for i, hit in def.hits do
			local h = table.clone(hit)
			h.mul = hit.mul * (1 + shock.shock * shockS)
			h.stun = shock.stun
			if hit.except then
				h.box = { -shock.wide, shock.wide, hit.box[3], hit.box[4] }
			end
			hits[i] = h
		end
	end
	local castTok = s.skill
	for _, index in segs do
		local part = { from = now + startAt / haste, out = nil }
		part.cutAt = World.segCutAt(id, index, part.from, haste)
		castTok.parts[index] = part
		for _, hit in hits do
			if hit.seg == index then
				s.skill.out = math.max(s.skill.out, now + (startAt + hit.at) / haste)
				part.out = math.max(part.out or 0, now + (startAt + hit.at) / haste)
				table.insert(pending, {
					cast = castTok, -- (잇기로 끊기면 World.cutRest가 뒤 구간의 것을 버린다)
					seg = index,
					at = now + (startAt + hit.at) / haste,
					fn = function()
						local cur = sessions[player]
						if not cur or cur.field ~= key or cur.hero ~= hero or not hero.alive then
							return -- 나갔다 · 맵을 옮겼다 · 다른 캐릭터로 다시 들어왔다(2026-10-18 검토)
						end
						-- 맞는 순간의 자리에서 판정한다(걸으면서 쓰는 기술이 있다). 세기는 스킬 레벨을 따른다
						-- 같은 맵의 파티원(레벨 차이 20 안쪽)과 경험치를 나눈다
						local here, heroOf = {}, {}
						for _, o in World.inField(key) do
							if o.hero.alive then
								here[o.hero.id], heroOf[o.hero.id] = o.hero, o.hero
							end
						end
						local mates = {}
						for _, mid in Party.mates(book, cur.hero.id, here) do
							table.insert(mates, heroOf[mid])
						end
						local result = roomOf(key):skillHit(cur.hero, hit, cur.hero.x, cur.hero.y, dir, Hero.scale(cur.hero, id), if #mates > 1 then mates else nil, COMBAT.skills[id].type, id, charged)
						applyResult(cur, key, result)
					end,
				})
			end
		end
		startAt += def.segs[index].time
	end
end

Ops.onSkill = onSkill

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	LOAD_STALE, applyResult, arrived, book, fire, inRoom, matesIn, pending, roomOf, sendBuffs, sendSelf, sendWho, sessions, skillPlace = d.LOAD_STALE, d.applyResult, d.arrived, d.book, d.fire, d.inRoom, d.matesIn, d.pending, d.roomOf, d.sendBuffs, d.sendSelf, d.sendWho, d.sessions, d.skillPlace
	for _, name in { "LOAD_STALE", "applyResult", "arrived", "book", "fire", "inRoom", "matesIn", "pending", "roomOf", "sendBuffs", "sendSelf", "sendWho", "sessions", "skillPlace" } do
		assert(d[name] ~= nil, "skillOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
