-- 방의 전투 소식의 화면 이음매: 맞힌 것(Net "Hits" — 데미지 숫자 · 데미지 스킨 · 맞은 몸의 번쩍임) · 무니의 달 수정(방의 "Crystal") · 살라맨더의 재점화("Rekindle") ·
--  탄 채 대쉬("RideDashed") · 보호막이 막았다("Dodge") — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local CLASSES = require(lune.data["classes.generated"])
local Cast = require(script.Parent.cast) -- 기술의 이펙트(시험 탭의 것을 옮긴 것)
local DpsMeter = require(script.Parent.dpsMeter) -- 개인 연무장의 피해 측정 판(2026-10-26)
local Effects = require(script.Parent.effects)
local MobsView = require(script.Parent.mobsView)
local Music = require(script.Parent.music) -- 장면마다의 배경 음악 · 징글
local RIDE_DATA = require(lune.data["ride.generated"]) -- 탈것 · 펫(탄 동안의 빠르기 mountSpeed)
local RideView = require(script.Parent.rideView) -- 펫 · 탈것(2026-10-20)
local ViewOpts = require(script.Parent.viewOpts) -- 화면 설정: 다른 사람의 스킬 효과 · 피해 숫자를 보일지(2026-10-18)
local Lines = require(lune.sim.lines) -- 데미지 소리의 수(Lines.soundRoom — 2026-12-16 S781)
local DMG_SOUND = require(lune.data["music.generated"]).sfx.damage -- (짧게 낼 때의 길이 = upto초)

local Ops = {}
local damageSound = { ends = {} } -- 지금 울리는 데미지 소리들의 끝나는 때(Lines.soundRoom)
local BUFFTIP, LINES, RULES, crystalAdd, crystalGone, myId, state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	BUFFTIP, LINES, RULES, crystalAdd, crystalGone, myId, state = d.BUFFTIP, d.LINES, d.RULES, d.crystalAdd, d.crystalGone, d.myId, d.state
	for _, name in { "BUFFTIP", "LINES", "RULES", "crystalAdd", "crystalGone", "myId", "state" } do
		assert(d[name] ~= nil, "hitLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 때린 사람의 직업 색(민트 · 분홍) — 센 타격의 숫자에 쓴다
	local function toneOf(id: any): string
		local class = state.who
		if id ~= myId and state.others and state.others.list[id] then
			class = state.others.list[id].class
		end
		local def = class and CLASSES.classes[class]
		return if def then def.tone else "mint"
	end
	-- 그 번호의 사람(나 · 방의 다른 사람)의 이펙트 쪽 모습 — 없으면 nil
	local function actorOf(id: any)
		if id == state.myId then
			return state.actor
		end
		local o = state.others and state.others.list[id]
		return if o then state.cast:actor(id, o.class, false) else nil
	end
	Net.OnClient("Hits", function(by, list)
		local tone = toneOf(by)
		-- 때린 사람의 데미지 스킨(2026-10-29 — 계정의 것: 나 = 내 이름표(Who)의 dskin · 다른 사람 = 그 사람의 이름표) → UI 키트의 숫자판 이름
		local dsk = if by == state.myId then state.myDskin elseif state.others and state.others.list[by] then state.others.list[by].dskin else nil
		local dpart = nil
		if dsk then
			local q = require(lune.sim.event).dskin(dsk)
			dpart = q and q.part
		end
		for _, h in list do
			local m = state.mobs and state.mobs:get(h.mob)
			if m then
				state.cast:ready(m) -- (방금 나타난 적: 이펙트가 읽는 자리 · 키를 먼저 채운다 — cast.luau Cast:ready · S832)
				m.hp = h.hp
				if by == state.myId then
					DpsMeter.add(h.dmg, os.clock()) -- 개인 연무장: 내 타의 피해를 잰다(연무장이 아니면 아무것도 하지 않는다)
				end
				-- 시험 탭과 같은 색: 치명타는 때린 사람 직업의 밝은 색(보통의 타는 희다). 맞는 순간 파편이 튀고, 쓰러지면 세모 파편이 터진다(시험 탭의 hurt)
				--  타수 나누기(sim/lines.luau): 한 타가 여러 줄(h.lines — 줄마다의 피해, 합 = h.dmg)로 오면 메이플처럼 머리 위 한 줄에 하나씩 쌓여 뜬다(다다다다).
				--  숫자가 뜨는 차례 · 자리(2026-12-15 S776 — 사용자 "메이플처럼 깨끗하게나가야지 … 따로나갈거면 한번출력뒤에 타다다 , 타다다, 타다다 이런식으로나가던가
				--   왜 한번에출력되는데 3개뜨고 띄워서 3개뜨고 이러는거야"): 그 적에 오는 내 줄은 하나씩 0.045초 사이로, 한 타의 줄이 한 묶음(묶음 사이는 0.06초 더) —
				--   effects.luau Effects:queue(sim/lines.luau Lines.schedule) · 자리는 그 적의 줄의 마지막 숫자 바로 위(Effects:number의 key → Lines.stack).
				--   그 전: 타마다 줄을 0.045초 사이로 따로 띄워서, 0.05초 사이로 오는 무영 섬의 세 타의 줄이 서로 끼어 거의 같은 때에 3개씩 떴고,
				--   자리는 화면의 다른 숫자를 피한 「가장 낮은 빈자리」라 차례가 뒤섞이고 옆줄로 흩어졌다(S775 Lines.placeAt).
				--  번쩍임 · 파편 · 멈칫은 맞은 순간에(숫자를 기다리지 않는다), 쓰러지는 파편은 그 타의 마지막 줄의 때에. 데미지 소리는 숫자가 뜰 때마다
				local lines = h.lines or { h.dmg }
				local per = #lines -- 한 타의 줄(한 묶음)
				-- 색: 보통의 타는 흰 숫자, 크리티컬만 때린 사람 직업의 밝은 색 숫자(사용자 2026-10-14: "크리티컬이 아닌 일반공격이 하얀색, 크리티컬이 뜨는게 색깔들어간 데미지 폰트") — 센 타도 크리티컬이 아니면 희다.
				--  크리티컬은 줄마다 따로 굴린다(h.crits[몇째 줄] — 서버의 Room:strike). crits가 없으면 그 타 전체가 크리티컬인가(h.crit — 흘리기 · 쪼개지 않은 타)
				local crits = table.create(#lines)
				for i = 1, #lines do
					crits[i] = if h.crits then h.crits[i] == true else h.crit == true
				end
				-- 쓰러뜨린 타에 이어 뜨는 남은 타의 줄(h.more — 서버 sim/caster.luau overkill · 2026-12-15 S776 사용자 "계속 사냥터 몹을 잡으면 무영섬 3번의 데미지 출력만 나온다고"):
				--  메이플처럼 한 번 쓴 스킬의 줄이 다 뜬다(무영 섬 = 9개 — 남은 타마다 한 묶음) — 보이기만 하는 숫자(피해는 쓰러뜨린 타까지)
				if typeof(h.more) == "table" and #h.more > 0 then
					lines = table.clone(lines)
					for i, d in h.more do
						lines[#lines + 1] = d
						crits[#crits + 1] = typeof(h.moreCrits) == "table" and h.moreCrits[i] == true
					end
				end
				-- 「크게 하나」(설정 「피해 숫자 모양」 — 2026-12-29 S906): 한 번 맞을 때마다 그 타의 줄을 더한 굵은 숫자 하나(공방 pixelcore 시험판처럼)
				local nper = per
				if ViewOpts.dnum == 1 then
					lines, crits = Lines.merge(lines, crits, per)
					nper = 1
				end
				local mine = by == state.myId
				local mobsNow = state.mobs
				-- 숫자 하나(그 적의 차례가 왔을 때 — 그 사이에 장면이 바뀌었으면 띄우지 않는다)
				local function show(line: number, dir: number)
					if state.mobs ~= mobsNow then
						return
					end
					local crit = crits[line] == true
					if (mine and ViewOpts.myNums) or (not mine and ViewOpts.nums and state.fx:crowded() == false) then -- (남의 숫자는 떠 있는 것이 Effects.OTHERS_CAP을 넘으면 건너뛴다 — 2026-11-19) -- 다른 사람의 피해 숫자(2026-10-18) · 내 피해 숫자(2026-10-30)는 설정의 「화면」에서 끌 수 있다
						-- (부위가 있는 보스 — 용암 거인의 팔: 손 위에 뜬다 · 2026-11-10 사용자 "손에있어야해 거기에 데미지가떠야하는거고" — 전에는 보스의 자리(벽 = 겨드랑이) 위)
						--  그림자 분신의 숫자도 같은 줄에(쉐도우 파트너처럼 — 사용자 "리븐 잔상도 메이플스토리 쉐도우 파트너같은개념이야")
						state.fx:number(lines[line], m.aimX or m.x, m.info.y - (m.aimTop or MobsView.topOf(m)), if crit then Effects.BIG[tone] else Effects.DEAL, crit, dpart, nil, m, dir)
					end
					-- 데미지 소리: 내 타의 숫자가 뜰 때마다 한 번(사용자 2026-10-14: "출력되는 데미지는 이소리를 아주 짧게 재생합니다. 한 틱당 한번재생" —
					--  3타 기술이 한 마리에 맞으면 타타타 세 번, 세 마리에 같이 맞으면 마리마다 — 그래서 이 소리는 틈(gap)이 0이다). 다른 사람의 타는 소리 없이 숫자만(내 판단)
					--  줄마다는 짧게(다다다다) 내다가 그 타의 마지막 줄은 끝까지 낸다(사용자 2026-10-14: "데미지 출력음 다다다다 하다가 마지막 출력음은 끝까지 출력")
					--  너무 많으면 몇 개는 빠진다(2026-12-16 S781 사용자 "데미지 소리를 원래랑 같은방식으로 롤백하는데 거기서 데미지가 일정숫자이상 너무많으면 몇개는 소리재생을 누락시켜버려"):
					--  지금 울리는 데미지 소리가 Lines.SOUND.max개면 이번 숫자는 소리 없이(sim/lines.luau Lines.soundRoom) — S779의 「한 순간에 하나 · 앞 소리를 끈다」는 되돌렸다
					if mine then
						local whole = line == #lines and h.proc ~= "clone" -- (분신의 타는 짧게만 — 숫자가 둘 더 떠도 소리의 꼬리가 겹쳐 커지지 않게: 2026-12-12 S733)
						if Lines.soundRoom(damageSound, os.clock(), if whole then Lines.SOUND.whole else (DMG_SOUND and DMG_SOUND.upto or 0.2)) then
							Music.sfx("damage", whole)
						end
					end
				end
				-- 맞은 순간(따로 나가는 타는 그 그림이 닿는 순간)
				local function land()
					local a = actorOf(by)
					local dir = if (m.aimX or m.x) >= (if a then a.x else state.body.x) then 1 else -1 -- 때린 쪽의 반대(번쩍임 · 숫자 줄을 옆으로 옮길 때 먼저 가는 쪽)
					-- 타격감(공방 combat.js의 hit): 몬스터가 하얗게 번쩍이며 때린 쪽의 반대로 조금 밀리고, 맞은 자리에 불꽃과 파편이 튄다.
					--  내가 직접 때린 타(따로 나가는 사출기 · 장치의 타는 빼고)에는 그림이 잠깐 멈칫한다 — gap초에 한 번만(연타가 굼떠지지 않게)
					MobsView.hit(m, state.now, dir)
					if mine or ViewOpts.fx then -- 맞은 자리의 불꽃 · 파편(다른 사람의 것은 「스킬 효과」를 끄면 없다 — 몬스터의 번쩍임은 그대로)
						state.cast:hurt(m, Cast.tone(tone), h.big, h.dead and per == 1, dir, a)
						if h.dead and per > 1 then -- 쓰러지는 파편: 그 타의 마지막 줄의 때(전과 같다 — 줄 사이 stagger초)
							task.delay((per - 1) * LINES.stagger, function()
								if state.mobs == mobsNow then
									state.cast:hurt(m, Cast.tone(tone), h.big, true, dir, a)
								end
							end)
						end
					end
					local H = RULES.hit
					if mine and not h.proc and state.now - state.holdAt >= H.gap then
						state.holdAt, state.holdNow = state.now, state.now
						state.holdT = if h.big or h.dead then H.holdBig else H.hold
					end
					for line, wait in state.fx:queue(m, by, #lines, nper) do
						if wait <= 0 then
							show(line, dir)
						else
							task.delay(wait, show, line, dir)
						end
					end
				end
				-- 따로 나가는 타(사출기 · 장치): 그 직업의 이펙트가 날아가 닿는 순간에 맞는다(달빛 도끼 · 표창 · 도깨비불 · 수정 조각 · 불티 · 불꽃).
				--  그 사람이 아직 화면에 없으면(방금 들어왔다) 바로
				if not (h.proc and (by == state.myId or ViewOpts.fx) and state.cast:proc(actorOf(by), h.proc, m, h.sx, h.sy, function()
					land()
				end, h)) then
					land()
				end
				-- 쓰러뜨린 사람의 직업 그림(리퍼: 넋 · 피가 빨려 든다 — 2026-10-31 · 되찾는 체력은 서버가 처치 때 준다)
				if h.dead and (by == state.myId or ViewOpts.fx) then
					state.cast:killed(actorOf(by), m)
				end
				-- 표식 · 중독(리븐 — 2026-12-15 S774): 내 것만 — 표식은 머리 위에 초승달로 떴다가 곧 터진다(kits/riven.luau drawMarks가 m.moonAdd를 받아 적는다) ·
				--  중독은 남은 초(m.psnT — cast.luau syncMobs가 줄인다 · 섬영 · 섬광 연참 · 종결이 m.psn으로 찾는다). 그 전: 누구의 것이든 표식의 수(m.mark)를 적었다
				if h.dead then
					m.mark, m.psnT, m.moonAdd = 0, 0, 0
				elseif by == state.myId then
					if h.mark then
						m.moonAdd = (m.moonAdd or 0) + (h.markN or 1)
					end
					if h.psn then
						m.psnT, m.psn = h.psn, true
					end
				end
			end
		end
	end)
	-- 무니의 달 수정이 서고 사라진다
	state.onRoom("Crystal", function(e)
		if not state.fx then
			return
		end
		for _, id in e.gone do
			crystalGone(id)
		end
		for _, c in e.add do
			crystalAdd(c)
		end
	end)
	-- 재점화(살라맨더 4차 — 2026-11-03 사용자 "체력만 차니까 써졌는지도 구분할수가 없어서 사용되었을때 극적인 이펙트가 있어야해"): 그 자리에 분홍 불기둥(pixelfx로 만든 그림 —
	--  공방 vendor/pixelfx/src/fx/lune/sl-rekindle.js · 캐릭터 그림판 pfx_sl_rekindle) — 방의 모두가 본다. 나면 화면이 크게 흔들리고 잠깐 반전 · 머리 위에 「재점화」
	Net.OnClient("Rekindle", function(id, x, y)
		if not state.fx or typeof(x) ~= "number" or typeof(y) ~= "number" then
			return
		end
		state.fx:play("pfx_sl_rekindle", "play", x, y, 1, {})
		if state.myId ~= nil and id == state.myId and state.cast then
			state.cast.shakeA, state.cast.shakeT = math.max(state.cast.shakeA or 0, 3), math.max(state.cast.shakeT or 0, 0.45)
			state.cast.invertT = 0.08
			state.fx:float(BUFFTIP.rekindleFloat, x, y - 34, Effects.PINK, 1.2)
		end
	end)
	-- 같은 방의 누가 탄 채 대쉬를 썼다(2026-11-03): 그 사람이 내달리는 동안(그 탈것의 거리 ÷ 빠르기) 탈것 · 탄 영웅의 잔상(othersView가 그린다 — 내 것과 같은 그림)
	Net.OnClient("RideDashed", function(id, _x, _y, _dir)
		local o = state.others and state.others.list[id]
		local m = o and o.rv and o.rv.rideId and RideView.MOUNT[o.rv.rideId] -- (그 사람이 탄 탈것 — othersView의 rv)
		local d = (m and m.dash) or RIDE_DATA.mountDash
		if o then
			o.rideDashTo = state.now + d.dist / d.speed + 0.1 -- (자리가 조금 늦게 따라오는 만큼 0.1초 더)
			if o.rv then
				o.rv.dashAt, o.rv.dashTo = state.now, o.rideDashTo -- (그동안 탈것의 대시 동작 — rideView · 2026-12-19 S804p)
			end
		end
	end)
	-- 수정 방벽의 보호막이 막았다(2026-12-03 · 리븐의 회피는 2026-12-29 S901에 없앴다)
	Net.OnClient("Dodge", function(what)
		if state.fx and what == "shield" then
			state.fx:float("보호막", state.body.x, state.body.y - 30, Effects.MINT, 0.9)
		end
	end)
end

return Ops
