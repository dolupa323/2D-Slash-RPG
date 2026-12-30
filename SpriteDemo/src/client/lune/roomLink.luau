-- 같은 맵의 화면 이음매: 같은 맵의 사람들의 명단(Net "Who" — 내 펫 · 탈것 · 꾸밈도) · 마을의 축포("Fireworks") · 마을 눈싸움 · 산타 레이드("Santa") ·
--  사람들의 자리("Heroes") · 리퍼의 소환수("Sums") · 버프의 모습("Buffs") · 다른 사람의 기술("Act") — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { … })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Buffs = require(lune.sim.buffs) -- 2~4차의 버프(걸 수 있는지 · 다시 쓰기)
local COMBAT = require(lune.data["combat.generated"])
local Effects = require(script.Parent.effects)
local Kitset = require(lune.kitset) -- 직업 묶음(2~4차의 쓰는 스킬의 구간 — 동작과 이펙트)
local Ui = require(script.Parent.ui.ui)
local ViewOpts = require(script.Parent.viewOpts) -- 화면 설정: 다른 사람의 스킬 효과 · 피해 숫자를 보일지(2026-10-18)
local Windows = require(script.Parent.ui.windows)

local Ops = {}
local state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	state = d.state
	for _, name in { "state" } do
		assert(d[name] ~= nil, "roomLink: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 같은 맵의 다른 사람들: 이름표 · 자리 · 기술
	Net.OnClient("Who", function(key, roster)
		-- 내 펫 · 탈것(서버가 정한 것 — 펫을 꺼냈다 · 탔다 · 기술을 써서 내렸다)
		for _, w in roster do
			if w.id == state.myId then
				local pets = if typeof(w.pets) == "table" then w.pets elseif w.pet then { w.pet } else {} -- 꺼내 둔 펫들(셋까지 — 2026-10-30)
				local changed = table.concat(state.myPets or {}, ",") ~= table.concat(pets, ",") or state.myRide ~= (w.ride or nil) or state.mySkin ~= (w.wskin or nil) or state.myHorn ~= (w.horn or nil)
				state.myPet, state.myRide = w.pet or nil, w.ride or nil
				state.myPets = pets
				state.mySkin = w.wskin or nil -- 장착한 캐시 무기(2026-10-23)
				state.myHorn = w.horn or nil -- 장착한 뿔 염색(2026-12-30 S914)
				state.myDskin = w.dskin or nil -- 장착한 데미지 스킨(2026-10-29)
				state.myBubble = w.bubble or nil -- 장착한 말풍선 꾸밈(2026-11-07)
				state.myNtag = w.ntag or nil -- 장착한 이름표 테두리(2026-11-10)
				if state.tag then
					Ui.tagSkin(state.tag, state.myNtag)
				end
				if state.sprite then
					state.sprite:setLook(state.lookOf(state.me and state.me.look))
				end
				if state.ride then
					state.ride:setPets(state.myPets)
					state.mountSound(state.myRide)
					state.ride:setRide(state.myRide)
				end
				if changed and state.me then
					Windows.refresh(state.me) -- 가방의 캐시 탭(꺼내 둔 펫 · 타는 탈것의 점)
				end
			end
		end
		if key == state.sceneKey and state.others then
			local before = {}
			for id in state.others.list do
				before[id] = true
			end
			state.others:setWho(roster)
			if state.chairs then
				state.chairs:setWho(roster) -- 의자 · 앉은 자리(2026-12-18 S799 — chairView.luau)
			end
			-- 맵을 떠난 사람의 효과(영혼 · 수정 · 열기 · 버프의 모습)를 걷는다(2026-10-18 검토: 남아서 그 자리에 계속 그려졌다)
			if state.cast then
				for id in before do
					if not state.others.list[id] and id ~= state.myId then
						state.cast:drop(id)
					end
				end
			end
			Windows.refresh(state.me)
		elseif key ~= state.sceneKey then
			state.whoNext = { key = key, roster = roster } -- (2026-12-12 S735) 옮겨 가는 맵의 명단이 막이 닫히는 사이에 먼저 왔다: 그 맵을 그릴 때 쓴다 — 전에는 버려서, 그 사이에 들어온 사람이 다음 명단까지 보이지 않았다
		end
	end)
	-- 마을의 축포 상자에서 누군가 불꽃을 쏘았다(2026-11-10 — 같은 맵 모두 · 같은 씨앗)
	Net.OnClient("Fireworks", function(key, x, y, seed)
		state.fireRoom = { key = key, at = os.clock() }
		if key == state.sceneKey and state.ambient then
			state.ambient.burst(x, y, seed)
		end
	end)
	-- 마을 눈싸움(2026-11-28 — client/lune/snowFight.luau): 든 수 · 남이 던진 눈덩이 · 맞은 자리
	require(script.Parent.snowFight).init(Net, function()
		return state
	end, Effects)
	Net.OnClient("Heroes", function(key, list)
		if key == state.sceneKey and state.others then
			state.others:apply(list, state.now)
		end
	end)
	-- 리퍼의 소환수(2026-12-01 — 서버 world.luau sendSums): 그 사람(나도)의 소환수를 이 표에 맞춘다(없는 것은 세우고 · 표에 없는 것은 거둔다 — kits/reaper.luau syncSums)
	Net.OnClient("Sums", function(id, view)
		if not state.cast or typeof(view) ~= "table" then
			return
		end
		local a = nil
		if state.myId ~= nil and id == state.myId then
			a = state.actor
			state.sums, state.sumsAt = view, state.now -- 버프 줄에 남은 초(paintBuffs — 2026-12-01 밤 S570)
		else
			local o = state.others and state.others.list[id]
			a = if o then state.cast:actor(id, o.class, false) else nil
		end
		if a and a.kit and a.kit.syncSums then
			a.kit.syncSums(a.g, view)
		end
	end)
	-- 방의 누군가에게 걸린 버프가 바뀌었다: 그 사람의 몸에 버프의 모습이 보인다
	Net.OnClient("Buffs", function(id, list)
		local o = state.others and state.others.list[id]
		if o and state.cast then
			state.cast:setBuffs(state.cast:actor(id, o.class, false), list)
		end
	end)
	-- 방을 새로 그린 나에게 온 것: 다른 사람이 놓아 둔 오래 남는 것(2026-12-27 S871). 새로 그린 뒤 「Act」로 이미 본 것이면 겹쳐 그리지 않는다
	Net.OnClient("Placed", function(id, skillId, x, y, dir, left)
		local o = state.others and state.others.list[id]
		if not (o and state.cast and ViewOpts.fx) or (state.cast.acted and state.cast.acted[tostring(id) .. ":" .. tostring(skillId)]) then
			return
		end
		local a = state.cast:actor(id, o.class, false)
		local again = a.kit and a.kit.resume and a.kit.resume[skillId]
		if again and typeof(left) == "number" and left > 0.2 then
			a.x, a.y, a.dir = o.x or x, o.y or y, dir
			again(a.g, x, y, left)
		end
	end)
	Net.OnClient("Act", function(id, skillId, seg, x, y, dir, lv, hot, mode) -- hot = 살라맨더의 강화판으로 쓴 판(2026-11-04) · mode = 사출기의 모습(0 · 1 켬 · 2 끔 — 2026-11-19)
		if state.cast then
			state.cast.acted = state.cast.acted or {}
			state.cast.acted[tostring(id) .. ":" .. tostring(skillId)] = true -- (위 "Placed")
		end
		-- 그 사람의 사출기(무니의 모드): 킷이 g.toggle · g.sk(사출기)로 갈라 그린다 — 「달빛 세례」(가호)와 레이저(검)가 다른 사람의 화면에서도 맞게
		if typeof(mode) == "number" and state.cast and ViewOpts.fx then
			local o = state.others and state.others.list[id]
			local a = if o then state.cast:actor(id, o.class, false) else nil
			if a then
				a.toggle = mode == 1
				if a.kit and typeof(a.kit.toggle) == "string" then
					a.skills[a.kit.toggle] = if mode > 0 then math.max(1, a.skills[a.kit.toggle] or 0) else nil
				end
			end
		end
		-- 다른 사람이 버프를 건다 · 설치 · 소환을 놓는다(바로 놓이는 것): 그 순간의 이펙트
		if Buffs.instant(skillId) or (COMBAT.placed[skillId] and COMBAT.placed[skillId].cast == "instant") then
			if seg == 0 then -- 그 사람이 부른 것을 거뒀다(무니의 수정 수호령 — 2026-12-23 S849 · 서버 world.luau BuffOff)
				local a = state.cast and state.cast.actors[id]
				if a then
					state.cast:endSummon(a, skillId)
				end
				return
			end
			local o = state.others and state.others.list[id]
			if o and state.cast and ViewOpts.fx then -- 다른 사람의 스킬 효과(설정의 「화면」에서 끌 수 있다 — 2026-10-18)
				local a = state.cast:actor(id, o.class, false)
				a.x, a.y, a.dir = x, y, dir
				state.cast:instant(a, skillId)
			end
			return
		end
		-- 2~4차의 스킬 가운데 쓰는 동작이 없는 것(열 방출)
		if COMBAT.cast[skillId] and Kitset.skill(skillId) and Kitset.skill(skillId).instant then
			local o = state.others and state.others.list[id]
			if o and state.cast and ViewOpts.fx then -- 다른 사람의 스킬 효과(설정의 「화면」에서 끌 수 있다 — 2026-10-18)
				local a = state.cast:actor(id, o.class, false)
				a.x, a.y, a.dir = x, y, dir
				state.cast:instant(a, skillId)
			end
			return
		end
		if state.others then
			state.others:act(id, skillId, seg, x, y, dir, state.now)
			-- 그 사람의 기술의 이펙트(이동기는 othersView가 잔상 · 속도선을 낸다)
			local o = state.others.list[id]
			local def = COMBAT.skills[skillId] or COMBAT.cast[skillId]
			if o and def and def.type ~= "move" and state.cast and ViewOpts.fx then
				local a = state.cast:actor(id, o.class, false)
				a.x, a.y, a.dir = x, y, dir
				state.cast:start(a, skillId, seg, lv or 0, hot == true)
			end
		end
	end)
end

return Ops
