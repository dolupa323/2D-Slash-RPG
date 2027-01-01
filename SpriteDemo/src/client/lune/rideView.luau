-- 펫 · 탈것을 그린다(2026-10-20 — 사용자: "탈것, 펫 애니메이션 만들고, 게임에 적용하고"). 나 · 같은 맵의 다른 사람이 하나씩 갖는다(boot · othersView).
--  그림 = chars.generated의 펫 · 탈것(공방 tools/build_lune_ride_made.mjs — 시안의 도트를 그대로 옮기고 부위를 옮겨 짠 서기 · 뛰기 · 점프).
--  펫(수치 · 까닭 · 출처는 공방 design/ride.js의 RIDE.pet):
--   10-20 사용자 "플레이어랑 펫이 거리가 좀 있어야하고 좀멀리서 쫓아오는 느낌이야 아이템주우면서" → 영웅의 뒤 behind점(44)에 선다 · 빠르기 = base + per x 남은 거리(멀면 빨라진다)
--    · 영웅이 서 있으면 펫은 제가 있던 쪽에 남는다(돌아설 때마다 영웅을 넘어 반대쪽으로 달려가지 않게)
--   10-21 사용자 "펫도 지형에 걸려야해요 지금 펫 지형 다뚫고 다니는데 지형에 걸려서 플레이어에게 가지 못하는 거리가 되어버리면 그때는 텔레포트 해서 붙는방식으로
--    메이플스토리에서 일반펫이 어떻게 작동하는지를 파악하고" → 펫은 영웅과 같은 땅 셈(shared sim/physics.luau)으로 1/60초씩 걷는다:
--    막힌 칸 · 발판 위에 서고 벽에 막힌다 · 벽 · 턱에 막히면 windup초 웅크렸다 뛴다 · 영웅이 위 발판에 있어도 따라 오르지 않는다(메이플의 일반 펫) · 영웅이 아래에 있으면
--    낭떠러지를 걸어 떨어지고 얇은 발판은 하단 점프로 내려간다 · 같은 높이의 건너편이면 뛰어 건넌다 · 사다리는 타지 않는다
--    순간 이동(영웅의 발밑 땅으로): 영웅이 땅에 서 있을 때 가로 warpX · 세로 warpY보다 멀면 · 가려는데 stuck초 동안 못 가고 영웅이 behind점보다 멀면 · 맵 아래로 떨어지면
--   줍기: 내 펫만(drops · onPick을 받은 것) — 영웅에게서 reach점 안 · 펫의 높이에서 위아래 magnet점 안의 떨어진 것에 달려가(chase) 펫에서 원 magnet점 안이면 onPick(번호, x, y)(자석 — 10-21)
--    → 서버(world.luau의 onPetPick)가 확인하고 줍는다. 한 번 해 본 것 · 가다가 막힌 것은 3초 동안 다시 보지 않는다
--   2026-10-22 사용자 "펫이 너무 멍청해서 조금이라도 높은턱이 있으면 멍청하게 못줍는다 펫 지능 상향해라 로벅스 펫은 자석범위로 빨아들이는 형태로 한다
--    원래이미 펫을 가지고 있는사람들도 패치 적용되면 똑같이 적용 되어야한다" →
--    · 모든 펫: 주우러 갈 것 = 펫의 높이에서 위아래 climb점 안(전에는 magnet 24 — 두 칸 턱 위의 것을 아예 보지 않았다) · 고른 것이 머리 위 hop점 안이면 그 밑에서 뛰어오른다
--      (전에는 벽에 막힐 때만 뛰어 떠 있는 발판 위의 것은 못 주웠다) · 고른 것이 아래층이면 낭떠러지를 걸어 내려가고 얇은 발판은 뚫고 내려간다 · 주우러 갈 때는 웅크림이 windupChase초
--   2026-10-28 사용자 "무료펫 상하 단차를 조금더 수월하게 움직이게하자 지금 언덕을 잘 못넘어" → 한 칸(stepUp점) 턱은 계단처럼 걸어 오른다 · 더 높은 턱의 웅크림 windup 0.2 → 0.06초
--    · 로벅스 펫(design/ride.js에서 free가 없는 펫): 펫 몸 둘레 suck.r점 원 안의 것을 높이 · 턱과 상관없이 suck.every초마다 빨아들인다 — 펫의 종류로 정해진다(이미 산 사람도 같다)
--      같은 날 "로벅스 펫 빨아들이기 범위 더크게" → suck.r 80 → 160 · 서버가 받는 영웅과의 거리 suck.reach 256
--  펫 셋(2026-10-30 사용자 "펫 현재 한마리만 낄수있는데 3마리까지 낄수있게해줘"): 첫째는 이 판 · 둘째 · 셋째는 따로 된 판(extra — 같은 셈 · 영웅 뒤로 gap점씩 더 · 줍는 간격도 따로)
--   onPick(번호, x, y, slot) — slot = 꺼내 둔 펫의 차례(서버가 펫마다 간격을 센다 · world.luau onPetPick)
--  탈것: 탄 동안 영웅의 발밑에 탈것을 그리고, 영웅은 서기 모습으로 앉는 자리(seat)에 · 탈것의 등(<동작>_front)을 영웅 앞에 다시 그린다(다리가 몸에 묻혀 앉은 것으로 보인다).
--   사다리 위 · 기술을 쓰는 동안은 탈것을 감춘다(사용자 10-20 「탈것은 사다리에서 감추기 좋습니다」) — 영웅은 제 동작 그대로.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RIDE = require(ReplicatedStorage.shared.lune.data["ride.generated"])
local G = require(ReplicatedStorage.shared.lune.config.game)
local Physics = require(ReplicatedStorage.shared.lune.sim.physics)
local Sprite = require(script.Parent.sprite)

local RideView = {}
RideView.__index = RideView
local MOUNT = {}
for _, m in RIDE.mounts do
	MOUNT[m.id] = m
end
local PET = {} -- 펫의 종류(free = 쿠폰 펫 — 그 밖은 로벅스 펫)
for _, q in RIDE.pets do
	PET[q.id] = q
end
-- 발밑 (x, y)에서 depth점(없으면 3 — 서버 World.grounded와 같은 3점) 안에 땅 · 발판이 없고 사다리도 아닌가(나는 탈것의 「날기」 동작 — 남의 화면은 자리만 오므로 칸으로 본다)
RideView.FLY_CLEAR = 24 -- 날기 그림은 땅이 이만큼(점) 아래에 있을 때만 — 날개를 내리치면 끝이 발보다 24점 아래까지 내려가 낮게 뜨면 땅에 박혀 보인다(그보다 낮으면 전처럼 점프 그림) [제가 정한 것]
function RideView.aloft(scene: any, x: number, y: number, depth: number?): boolean
	if not scene or not scene.rows then
		return false
	end
	local T, half = G.TILE, G.BOX_W / 2
	for ty = math.floor(y / T), math.floor((y + (depth or 3)) / T) do
		for tx = math.floor((x - half) / T), math.floor((x + half - 1) / T) do
			local k = Physics.cell(scene, tx, ty)
			if k == "#" or (k == "=" and y <= ty * T + 3) then -- (발판은 그 윗면이 발 위 3점까지 — 밑에서 지나가는 발판은 아니다)
				return false
			end
		end
	end
	return Physics.ladderAt(scene, x, y) == nil
end
-- 로벅스 펫인가(빨아들인다 — 2026-10-22). 쿠폰 펫 · 모르는 것은 아니다
function RideView.sucks(id: any): boolean
	local q = PET[id]
	return q ~= nil and (not q.free or q.vac == true) and RIDE.pet.suck ~= nil -- (vac = 팔지 않는 펫이지만 빨아들인다 — 겨울 패스 프리미엄의 펫 · 2026-11-30)
end
RideView.MOUNT = MOUNT
-- Draw order on the hero layer (2026-11-24 night - the user: "탈것들 지금 대시나 이런거 되게 이상하게 이미지가 잘려 라이딩 전체가 어떤 그림범위여야하는데 ...
--  캐릭터가 있는 아주 좁은범위만 가만히있고 대쉬가 이상하게 나오고 다 다른 라이딩탄사람이랑 겹치면 이미지가 엄청 이상하게잘려").
--  Before: every other player shared mount 3 / hero 4 / mount-back 5, so where two riders overlapped one rider's mount-back strip was drawn over the OTHER rider's hero,
--   and my own mount sat at 0 - the same level as the dash afterimages (made later = drawn above), so the tinted afterimages covered my mount and only the hero + the
--   mount-back strip stayed clean.
--  Now: one person = one band of levels in a row; bands never interleave; the afterimages (0) lie under every band.
-- (2026-12-04 S613 - the user, with a screenshot of a Reaper on the Flower Cloud: "탈것 탔을때 플레이어 있는 부분만 네모나게 잘리고 왜 다른부분이 z인덱스가 다른요소들이 우선이냐고 고치라고 17번을말했는데".
--  Cause: the Reaper's summons (cast.luau g.spriteOf, 70% opaque) were drawn just in front of the hero (hero + 1 = the mount-back level), so they covered the whole mount -
--   except the mount-back strip around the rider, which shares that level and was drawn above them: a clean rectangle around the player, the rest of the mount darkened.
--  Now the band has four levels: back (pets, summons - band bottom) - mount - hero - mount-back. The whole mount is drawn over the person's own pets and summons.)
--   me = 1 - 2 - 3 - 4 · other players = 5 - 6 - 7 - 8, 9 - 10 - 11 - 12, ... (the lowest free band when they enter the map)
RideView.Z = { ghost = 0, me = 3, other = 7, band = 4, top = 903 }
-- (top = 다른 사람을 흐리게 보는 동안의 내 자리: 모든 사람의 앞 — 2026-12-29 S885. 그대로 보면 전처럼 내가 가장 뒤라 겹치면 다른 사람에게 가린다)
RideView.BACK = 2 -- pets and summons: this many levels under the hero (one under the mount)
-- the hero level of another player's band (k = 1, 2, ...)
function RideView.zOther(k: number): number
	return RideView.Z.other + (math.max(1, k) - 1) * RideView.Z.band
end
-- the lowest band no one uses (used = { [band] = true })
function RideView.freeBand(used: any): number
	local k = 1
	while used[k] do
		k += 1
	end
	return k
end
local P = RIDE.pet
local STEP = 1 / 60 -- 펫의 걸음(영웅과 같은 1/60초)
local SETTLE = 4 -- 영웅이 서면 이 초 안에 펫도 자리를 잡는다(가장 먼 384점도 걸어 3초 안)
local T = G.TILE
local HALF = G.BOX_W / 2

-- layer = 영웅을 그리는 층 · z = 영웅의 ZIndex(탈것 · 펫은 그 뒤, 탈것의 등은 그 앞) · scene = 이 맵의 칸(shared data의 scenes — 펫이 걷는 땅)
function RideView.new(layer: Instance, z: number, scene: any)
	return setmetatable({
		layer = layer, z = z, scene = scene, petId = nil, pet = nil, rideId = nil, mount = nil, front = nil,
		body = nil, acc = 0, pdir = 1, goal = nil, tried = {}, fail = {}, nextPick = 0, windT = nil, prog = nil, warps = 0,
		slot = 1, behind = P.behind, extra = {}, -- slot = 꺼내 둔 펫의 차례 · behind = 영웅 뒤로 서는 거리 · extra = 둘째 · 셋째 펫의 판
	}, RideView)
end

function RideView:setPet(id: any)
	id = if typeof(id) == "string" then id else nil
	if id == self.petId then
		return
	end
	if self.pet then
		self.pet:destroy()
		self.pet = nil
	end
	self.petId, self.body = id, nil
	self.petLastX, self.petAct, self.petNextAct = nil, nil, nil -- (새 펫은 동작을 처음부터 — petClip)
	self.petFly, self.petFlyIn, self.petStillAt = nil, nil, nil
	if id then
		self.pet = Sprite.new(self.layer, id, self.z - RideView.BACK) -- (2026-12-04 S613: one level under the mount - before, the same level as the mount, so a pet made later was drawn over it)
	end
end

-- 꺼내 둔 펫들(차례대로 — 셋까지): 첫째 = 이 판 · 둘째부터 = 따로 된 판(영웅 뒤로 gap점씩 더 떨어져 선다)
function RideView:setPets(list: any)
	list = if typeof(list) == "table" then list else {}
	self:setPet(list[1])
	for k = 2, math.max(#list, 3) do -- (셋까지 — 남은 판은 걷는다)
		local id = list[k]
		local e = self.extra[k]
		if id then
			if not e then
				e = RideView.new(self.layer, self.z, self.scene)
				e.slot, e.behind = k, P.behind + (P.gap or 26) * (k - 1)
				self.extra[k] = e
			end
			e:setPet(id)
		elseif e then
			e:destroy()
			self.extra[k] = nil
		end
	end
end

function RideView:setRide(id: any)
	id = if typeof(id) == "string" and MOUNT[id] then id else nil
	if id == self.rideId then
		return
	end
	for _, k in { "mount", "front" } do
		if self[k] then
			self[k]:destroy()
			self[k] = nil
		end
	end
	self.rideId = id
	self.act, self.actIn, self.actBag, self.idleT0, self.landOff = nil, nil, nil, nil, true -- (쉬는 모션 · 도착은 새 탈것에서 처음부터)
	self.goP, self.runT0 = nil, nil -- (몸을 폈다 세우는 탈것의 자세 — update의 「go」)
	if id then
		self.mount = Sprite.new(self.layer, id, self.z - 1)
		self.front = Sprite.new(self.layer, id, self.z + 1)
	end
end

-- 이 사람의 탈것 · 펫을 얼마나 진하게(1 = 그대로 — 다른 사람을 흐리게 보는 설정: 2026-12-29 S885)
local function dim(sp, t: number)
	if sp and sp.veilT ~= t then
		sp.veilT = t
		sp.label.ImageTransparency = t
	end
end
-- 이 사람의 층을 바꾼다(탈것 · 펫 · 탈것의 등이 함께 — 묶음의 짜임은 그대로)
function RideView:setZ(z: number)
	if self.z == z then
		return
	end
	self.z = z
	if self.pet then
		self.pet.label.ZIndex = z - RideView.BACK
	end
	if self.mount then
		self.mount.label.ZIndex = z - 1
		self.front.label.ZIndex = z + 1
	end
	for _, e in self.extra do
		e:setZ(z)
	end
end
-- petV = 펫만 따로 더 흐리게(설정의 「펫」 — 내 것도: 2026-12-29 S888)
function RideView:setVeil(v: number, petV: number?)
	local t, pt = 1 - v, 1 - v * (petV or 1)
	dim(self.mount, t)
	dim(self.front, t)
	dim(self.pet, pt)
	for _, e in self.extra do
		dim(e.pet, pt)
	end
end

function RideView:riding(): boolean
	return self.rideId ~= nil
end

-- (x, y)에서 아래로 maxDown점 안의 첫 땅(막힌 칸 · 얇은 발판의 윗면)이 있는 높이 — 몸 상자가 들어갈 자리만
local function groundBelow(scene, x: number, y: number, maxDown: number): number?
	for ty = math.floor(y / T), math.floor((y + maxDown) / T) do
		local surf = ty * T
		if surf >= y - 0.01 then
			for tx = math.floor((x - HALF) / T), math.floor((x + HALF - 1) / T) do
				local k = Physics.cell(scene, tx, ty)
				if (k == "#" or k == "=") and not Physics.solidBox(scene, x, surf) then
					return surf
				end
			end
		end
	end
	return nil
end
RideView.groundBelow = groundBelow

-- 영웅 곁의 x에 펫이 설 수 있는가: 영웅과 같은 높이의 땅이 있고 · 영웅과 그 자리 사이에 막힌 칸이 없다
local function spotOK(scene, hx: number, hy: number, x: number): boolean
	local sy = groundBelow(scene, x, hy - 4, 12)
	if not sy or math.abs(sy - hy) > 4 then
		return false
	end
	local s = if x > hx then 1 else -1
	for xx = hx, x, s * 6 do
		if Physics.solidBox(scene, xx, hy) then
			return false
		end
	end
	return not Physics.solidBox(scene, x, hy)
end
-- 펫이 설 자리: 영웅의 뒤(side 쪽) behind점 → 그 반 → 반대쪽 behind점 → 그 반 가운데 설 수 있는 첫 곳 · 없으면 영웅의 자리(벽 곁 · 좁은 발판 — 그 자리가 벽 속이면 벽 앞에서 뛰기만 했다)
local function spotFor(scene, hx: number, hy: number, side: number, behind: number?): number
	local bh = behind or P.behind
	for _, off in { side * bh, side * bh / 2, -side * bh, -side * bh / 2 } do
		if spotOK(scene, hx, hy, hx + off) then
			return hx + off
		end
	end
	return hx
end
-- 서 있는 영웅 곁의 자리(위 spotFor)는 맵 · 자리 · 쪽 · 거리가 같으면 늘 같다 — 펫마다 기억해 두고 다시 쓴다
--  (2026-12-08 최적화 — 사용자 "게임이점점 무거워서 플레이시 랙이걸리는데": 전에는 펫마다 1/60초마다 칸을 수십 번 읽었다. 마을에 서 있는 사람이 많을수록 컸다)
function RideView:spotNear(scene, hx: number, hy: number, side: number): number
	local c = self.spotC
	if c and c.scene == scene and c.hx == hx and c.hy == hy and c.side == side and c.behind == self.behind then
		return c.x
	end
	local x = spotFor(scene, hx, hy, side, self.behind)
	if not c then
		c = {}
		self.spotC = c
	end
	c.scene, c.hx, c.hy, c.side, c.behind, c.x = scene, hx, hy, side, self.behind, x
	return x
end

-- 영웅의 발밑 땅으로 옮긴다(메이플: 「lands on the ground under you」): 그 땅에서 영웅의 뒤 behind점(spotFor — 설 수 있는 곳)
function RideView:warp(x: number, y: number, dir: number)
	local scene = self.scene
	local b = self.body or { x = x, y = y, vx = 0, vy = 0, ground = false, air = 0 }
	self.body = b
	local gy = groundBelow(scene, x, y, 240) or y -- 영웅의 발밑 땅(사다리 · 공중이면 그 아래)
	local gx = spotFor(scene, x, gy, -dir, self.behind)
	if Physics.solidBox(scene, gx, gy) then
		gx, gy = x, y -- 그 자리가 막힌 칸이면 영웅이 선 자리(영웅의 발밑은 늘 비어 있다)
	end
	b.x, b.y, b.vx, b.vy, b.ground, b.air, b.climb = gx, gy, 0, 0, true, 0, nil
	self.goal, self.windT, self.prog, self.rest = nil, nil, nil, nil
	self.warps += 1
end

-- 펫의 동작(2026-12-06 사용자: "aether 로 리틀시리즈도 귀여운 모션 만들어 idle 도 애교부리는 모션만들고 모션많이만들어"):
--  그 펫에 run이 있으면 옆으로 움직이는 동안 run · 서 있으면 idle(애교) · 그 밖의 동작(hop · cheer · dance …)이 있으면 서 있는 동안 ACT_EVERY초마다 그 가운데 하나를 한 번.
--  동작이 idle 하나뿐인 펫은 전과 같다(사용자 10-21 "펫은 idle 제외하고 그냥 움직이기만하면되지" — 그 펫들은 그대로). 초 · 빠르기의 문턱은 제가 정한 것
local ACT_EVERY = { 4, 8 } -- 서 있는 동안 다음 애교까지(초 — 그 사이에서 고른다)
local RUN_SPEED = 12 -- 이보다 빠르게(점/초) 옆으로 움직이면 달린다
local RUN_HOLD = 0.15 -- 멈춘 뒤 이만큼은 달리기를 이어 그린다(한두 장 서는 깜빡임을 막는다)
--  「아기 달빛 그리폰」(2026-12-25 S858 사용자: "자랑하기, 애교부리기 , 졸기 이런거 넣자 , 따라달릴때 때때로 허접하게 나는모션도"):
--   fly = 달리는 동안에만 — 땅에서 달린 시간이 FLY_EVERY초 쌓일 때마다 한 번. 한 번 뜨면 멈춰 서도 땅에 내려앉을 때까지 이어 그린다
--   doze(졸기) = 가만히 선 지 DOZE_AFTER초가 지난 뒤부터만 고른다(방금 멈춰 선 펫이 곧바로 졸지 않게). 초는 제가 정한 것
local FLY_EVERY = { 6, 14 }
local DOZE_AFTER = 12
local actRng = Random.new()
local actsOf = setmetatable({}, { __mode = "k" }) -- 그림마다 애교 동작의 이름(차례대로)
-- 탈것의 쉬는 모션(2027-01-01 S942 「흰 가면의 밤짐승」): 가만히 선 지 REST_FIRST초 안에 첫 모션 · 끝난 뒤 REST_EVERY초마다 다음 모션 — 섞은 차례대로 하나씩(같은 것이 잇달아 나오지 않고 모두 나온다).
--  숨쉬기의 첫 장에서만 시작하고, 끝나면 숨쉬기도 첫 장부터(앞뒤가 이어진다). 움직이면 곧바로 그만둔다. 초는 제가 정한 것
local REST_FIRST, REST_EVERY = { 2.5, 4.5 }, { 4, 8 }
local restsOf = setmetatable({}, { __mode = "k" }) -- 그림마다 쉬는 모션의 이름(차례대로)
local restRng = Random.new()
local function rests(char): { string }
	local list = restsOf[char]
	if not list then
		list = {}
		for name in char.clips do
			if string.find(name, "^act_") and not string.find(name, "_front", 1, true) then
				table.insert(list, name)
			end
		end
		table.sort(list)
		restsOf[char] = list
	end
	return list
end
-- 지금 그릴 쉬는 모션 · 장 · 시각(숨쉬기면 장은 nil — 부르는 쪽이 시각으로 센다)
function RideView:mountAct(now: number): (string, number?, number)
	local char = self.mount.char
	local list = rests(char)
	if #list == 0 then
		return "idle", nil, now
	end
	local a = self.act
	if a then
		local c = char.clips[a.clip]
		local i = if c then math.floor((now - a.at) * c.fps) + 1 else math.huge
		if c and i <= #c.frames then
			return a.clip, i, now
		end
		self.act, self.idleT0, self.actIn = nil, now, now + restRng:NextNumber(REST_EVERY[1], REST_EVERY[2])
	end
	self.idleT0 = self.idleT0 or now
	self.actIn = self.actIn or now + restRng:NextNumber(REST_FIRST[1], REST_FIRST[2])
	local t = now - self.idleT0
	if now >= self.actIn and Sprite.frameAt(char, "idle", t, false) == 1 then
		local bag = self.actBag
		if not bag or #bag == 0 then
			bag = table.clone(list)
			for i = #bag, 2, -1 do
				local j = restRng:NextInteger(1, i)
				bag[i], bag[j] = bag[j], bag[i]
			end
			if #bag > 1 and bag[#bag] == self.actLast then
				bag[#bag], bag[1] = bag[1], bag[#bag]
			end
			self.actBag = bag
		end
		local name = table.remove(bag) :: string
		self.act, self.actLast = { clip = name, at = now }, name
		return name, 1, now
	end
	return "idle", nil, t
end
local function petActs(char): { string }
	local list = actsOf[char]
	if not list then
		list = {}
		for name in char.clips do
			if name ~= "idle" and name ~= "run" and name ~= "jump" and name ~= "fly" and not string.find(name, "_front", 1, true) then
				table.insert(list, name)
			end
		end
		table.sort(list)
		actsOf[char] = list
	end
	return list
end
function RideView:petClip(now: number, dt: number, char, b): (string, number)
	local clips = char.clips
	if not clips then
		return "idle", Sprite.frameAt(char, "idle", now, false)
	end
	local lastX = self.petLastX or b.x
	self.petLastX = b.x
	if dt > 0 and math.abs(b.x - lastX) / dt > RUN_SPEED then
		self.petRunUntil = now + RUN_HOLD
	end
	if self.petAct and not clips[self.petAct.clip] then
		self.petAct = nil -- (애교 도중 펫을 바꿨다 — 그 동작은 새 펫에 없다)
	end
	if self.petFly then
		local c = clips.fly
		local i = if c then math.floor((now - self.petFly) * c.fps) else math.huge
		if c and i < #c.frames then
			self.petAct, self.petNextAct, self.petStillAt = nil, nil, nil
			return "fly", i + 1
		end
		self.petFly = nil
	end
	if clips.run and (self.petRunUntil or 0) > now then
		self.petAct, self.petNextAct, self.petStillAt = nil, nil, nil -- (달리면 애교를 멈추고 · 다시 선 뒤부터 센다)
		if clips.fly and b.ground and not b.climb then
			self.petFlyIn = (self.petFlyIn or actRng:NextNumber(FLY_EVERY[1], FLY_EVERY[2])) - dt
			if self.petFlyIn <= 0 then
				self.petFly, self.petFlyIn = now, nil
				return "fly", 1
			end
		end
		return "run", Sprite.frameAt(char, "run", now, false)
	end
	self.petStillAt = self.petStillAt or now
	local acts = petActs(char)
	if #acts > 0 then
		local a = self.petAct
		if a then
			local c = clips[a.clip]
			local i = math.floor((now - a.t0) * c.fps)
			if i < #c.frames then
				return a.clip, i + 1
			end
			self.petAct = nil
			self.petNextAct = now + actRng:NextNumber(ACT_EVERY[1], ACT_EVERY[2])
		end
		self.petNextAct = self.petNextAct or (now + actRng:NextNumber(ACT_EVERY[1], ACT_EVERY[2]))
		if now >= self.petNextAct then
			local pick = acts[actRng:NextInteger(1, #acts)]
			if pick == "doze" and now - self.petStillAt < DOZE_AFTER and #acts > 1 then
				repeat
					pick = acts[actRng:NextInteger(1, #acts)]
				until pick ~= "doze"
			end
			self.petAct = { clip = pick, t0 = now }
			return pick, 1
		end
	end
	return "idle", Sprite.frameAt(char, "idle", now, false)
end

-- 못 간 물건(2026-12-13 S743): fail[번호] = { 영웅이 있던 자리 x, y · n = 가 보다 만 횟수 } — 두 번이면 영웅이 24점 넘게 옮길 때까지 다시 가 보지 않는다
local function near24(f, hero): boolean
	return math.abs(f.x - hero.x) <= 24 and math.abs(f.y - hero.y) <= 24
end
local function gaveUp(f, hero): boolean
	return f ~= nil and f.n >= 2 and near24(f, hero)
end
local function failed(list, id, hero, n: number)
	local f = list[id]
	list[id] = { x = hero.x, y = hero.y, n = (if f and near24(f, hero) then f.n else 0) + n }
end

-- 펫의 한 걸음(1/60초). hero = { x, y, dir, moving, air }
function RideView:petStep(now: number, hero, drops: any?, onPick: ((number, number, number, number) -> ())?)
	local scene, b = self.scene, self.body
	-- 순간 이동: 영웅이 땅에 서 있을 때 멀면(사다리 · 공중에서는 기다린다 — 영웅의 발밑 땅이 아직 정해지지 않았다)
	--  펫이 위에 있는 것은 땅에 섰을 때만 잰다(2026-12-13 S743 — 전에는 뛰어오른 높이까지 세어, 영웅보다 두 칸 위에서 뛰면 그 꼭대기에서 「너무 멀다」며 순간 이동했다)
	local apart = hero.y - b.y
	if not hero.air and (math.abs(hero.x - b.x) > P.warpX or -apart > P.warpY or (b.ground and apart > P.warpY)) then
		if self.goal then
			failed(self.fail, self.goal, hero, 1) -- 쫓다가 영웅에게서 너무 멀어졌다(아래층으로 떨어졌다) — 곁에 왔다가 또 같은 데로 떨어지기를 되풀이하지 않게
		end
		self:warp(hero.x, hero.y, hero.dir)
		return
	end
	-- 주우러 갈 것: 영웅에게서 reach점 안 · 펫의 높이에서 위아래 magnet점 안(턱 · 발판 위에 놓여 펫이 오르지 못해도 원 안이면 줍는다) · 펫에게서 가장 가까운 것
	--  self.can(그것) = 내가 주울 수 있는가(boot.luau — 주인 · 가방의 자리): 아닌 것은 고르지 않는다 · 가다가 아니게 되면(가방이 찼다) 만다(2026-12-13 S743)
	local can = self.can
	local goal = if self.goal and drops then drops[self.goal] else nil
	if goal and can and not can(goal) then
		goal = nil
	end
	local climb = P.climb or P.magnet -- 주우러 갈 높이 차(2026-10-22: 24 → 40)
	-- 높이는 펫이 마지막으로 디딘 땅에서 잰다(2026-12-13 S743): 전에는 지금 높이로 재서, 벽 · 구덩이를 뛰어넘는 꼭대기(한 번에 55점쯤)에서 같은 높이의 물건을 「다른 층의 것」으로 보고
	--  포기했다 → 공중에서 되돌아서고 · 내려서서 다시 고르고 · 또 뛰기를 물건이 사라질 때까지 되풀이했다(벽 · 구덩이 건너의 것은 영영 줍지 못했다)
	if b.ground then
		self.standY = b.y
	end
	if goal and (math.abs(goal.x - hero.x) > P.reach + P.slack or math.abs(goal.y - (self.standY or b.y)) > climb) then
		if math.abs(goal.x - hero.x) <= P.reach + P.slack then
			failed(self.fail, self.goal, hero, 1) -- 쫓다가 다른 높이의 발판에 섰다(두 번 그러면 그만둔다 — 전에는 오르내리며 끝없이 다시 골랐다)
		end
		goal = nil -- 영웅이 멀어졌다 · 펫이 다른 높이로 갔다
	end
	self.goal = if goal then self.goal else nil
	if not goal and drops and onPick and b.ground and now >= self.nextPick then
		local bd = math.huge
		for id, d in drops do
			if not d.nopet and math.abs(d.x - hero.x) <= P.reach and math.abs(d.y - b.y) <= climb and (self.tried[id] or 0) <= now and not gaveUp(self.fail[id], hero) and (not can or can(d)) then -- (nopet = 보상의 방의 것 — 직접 주워야 한다 · 2026-10-28)
				local dd = math.abs(d.x - b.x)
				if dd < bd then
					self.goal, goal, bd = id, d, dd
				end
			end
		end
	end
	-- 갈 곳 · 빠르기: 주우러 가면 그것 · 아니면 영웅이 움직이면 그 뒤로, 서 있으면 펫이 있던 쪽에
	local tx, speed
	if goal then
		tx, speed = goal.x, P.chase
	else
		local side = if hero.moving then -hero.dir elseif b.x < hero.x then -1 else 1
		-- 영웅이 달리는 동안은 늘 영웅의 뒤(2026-10-21 — 뒤에 설 땅이 없으면 영웅의 앞으로 갈 곳이 바뀌어 곧게 달리는데도 펫이 앞뒤로 튀었다) · 서 있으면 설 수 있는 곳
		--  (맵의 끝을 넘지 않게 — 2026-12-13 S743: 왼쪽 끝 가까이에서 오른쪽으로 걸으면 갈 곳이 맵 밖이라 펫이 맵 끝의 벽에 대고 뛰었다)
		tx = if hero.air or hero.moving then math.clamp(hero.x + side * self.behind, HALF + 1, math.max(HALF + 1, scene.w * T - HALF - 1)) else self:spotNear(scene, hero.x, hero.y, side)
		speed = math.min(P.max, P.base + P.per * math.abs(tx - b.x))
	end
	local d = tx - b.x
	local mx = if math.abs(d) <= (if goal then 1 else 2) then 0 elseif d > 0 then 1 else -1
	-- 쉬기(2026-12-13 S743): 영웅이 바로 위 턱에 서 있고 펫이 그리 오르지 못해 걸렸다 → 영웅이 움직일 때까지 · 주우러 갈 것이 생길 때까지 그 밑에 가만히 선다
	--  (전에는 영웅이 서 있는 내내 턱 밑에서 끝없이 제자리 뛰기를 했다)
	local rest = self.rest
	if rest and (goal or hero.moving or hero.air or math.abs(hero.x - rest.x) > 4 or math.abs(hero.y - rest.y) > 4) then
		self.rest, rest = nil, nil
	end
	if rest then
		mx = 0
	end
	-- calm = 바람이 몸을 잡지 않는다(sim/wind.luau): 튀는 구름은 펫에게 그냥 발판이고 바람 기둥에도 실리지 않는다(2026-12-13 S741 사용자 "구름에서 뛰면 사이에 펫끼면 펫 고장나버려" —
	--  전에는 펫도 구름에서 튕겼다: 영웅이 구름에 있으면 펫은 튕겨 올랐다가 72점 넘게 멀어져 되돌아오기를 10초에 35번 되풀이했다)
	local input = { mx = mx, speed = speed / G.RUN, calm = true }
	-- 영웅이 위(한 칸 턱 위)에 섰는데 펫이 턱 바로 밑에서 갈 곳과 2점 안이라 멈췄다: 그쪽으로 한 걸음 더(아래의 걸어 오르기가 턱 위로 올린다 — 2026-10-28)
	if mx == 0 and not rest and b.ground and not goal and not hero.air and hero.y < b.y - 4 then
		local s = if tx >= b.x then 1 else -1
		if Physics.solidBox(scene, b.x + s * 2, b.y) then
			mx = s
			input.mx = s
		end
	end
	-- 영웅이 선 채(주우러 갈 것도 없이) SETTLE초가 지났는데 아직 자리를 잡지 못했다: 되풀이하는 것이다(턱 앞에서 뛰어 얇은 발판에 올랐다가 영웅이 아래라 도로 내려오기 …) → 거기서 쉰다
	--  · 멀면 곁으로 옮긴다(2026-12-13 S743 — 걸림은 「나아가지 못함」만 잡아서, 오르내리기를 되풀이하는 것은 몰랐다)
	local hold = self.hold
	if not hold or goal or hero.moving or hero.air or math.abs(hero.x - hold.x) > 4 or math.abs(hero.y - hold.y) > 4 then
		self.hold = { x = hero.x, y = hero.y, t = now }
	elseif not rest and b.ground and mx ~= 0 and now - hold.t >= SETTLE then
		if math.abs(hero.x - b.x) > self.behind + 24 then
			self:warp(hero.x, hero.y, hero.dir)
			return
		end
		rest = { x = hero.x, y = hero.y }
		self.rest, mx, input.mx = rest, 0, 0
	end
	local heroBelow = not hero.air and hero.y > b.y + 8
	local goalUp = goal ~= nil and goal.y < b.y - 6 and math.abs(goal.x - b.x) <= (P.hop or 0) -- 고른 것이 머리 위(턱 · 떠 있는 발판 위)
	local goalDown = goal ~= nil and goal.y > b.y + 6 -- 고른 것이 아래층
	local wantJump = false
	if b.ground and goalUp then
		wantJump = true -- 그 밑에서 뛰어오른다(얇은 발판은 밑에서 뚫고 올라 그 위에 선다 · 턱은 옆으로 다가가며 오른다)
	end
	if b.ground and mx ~= 0 then
		-- 낮은 턱(P.stepUp점 — 한 칸)은 계단처럼 걸어 오른다(2026-10-28 사용자 "무료펫 상하 단차를 조금더 수월하게 움직이게하자 지금 언덕을 잘 못넘어" —
		--  전에는 한 칸 턱마다 웅크렸다(windup) 뛰어서 계단 같은 언덕에서 턱마다 멈칫했다). 그 위가 비어 있어야 오른다 · 더 높으면 전처럼 뛴다
		local lift = 0
		if Physics.solidBox(scene, b.x + mx * 2, b.y) then
			for h = 1, P.stepUp or 0 do
				if not Physics.solidBox(scene, b.x + mx * 2, b.y - h) and not Physics.solidBox(scene, b.x, b.y - h) then
					lift = h
					break
				end
			end
		end
		if lift > 0 then
			b.x += mx * 2 -- 턱 위로(그 칸만큼 앞으로 함께 — 몸이 턱에 걸쳐야 받친다: 들어 올리기만 하면 가장자리에서 받침 없이 다시 떨어졌다)
			b.y -= lift
		elseif Physics.solidBox(scene, b.x + mx * 2, b.y) then
			wantJump = true -- 벽 · 높은 턱
		elseif not groundBelow(scene, b.x + mx * (HALF + 2), b.y, 2) and not Physics.solidBox(scene, b.x + mx * (HALF + 2), b.y) then
			-- (앞이 턱 · 벽이면 그 자리에 몸이 들어가지 않아 「땅이 없다」로 읽혔다 — 낭떠러지가 아니다: 다가가서 위에서 오르거나 뛴다. 2026-10-28 — 전에는 영웅이 위에 있으면
			--  턱 바로 앞에서 「낭떠러지 앞이니 선다」가 되어 1.2초 서 있다가 순간 이동했다 = 「언덕을 잘 못 넘는다」의 까닭)
			-- 낭떠러지: 영웅이 아래면 걸어 떨어진다 · 같은 높이의 건너편이면 뛰어 건넌다 · 위면 멈춘다(메이플의 일반 펫은 다른 발판으로 오르지 않는다)
			if heroBelow or goalDown then
				-- 그대로 걷는다(영웅 · 주우러 갈 것이 아래층)
			elseif not hero.air and math.abs(hero.y - b.y) <= 8 then
				wantJump = true
			else
				input.mx = 0 -- 선다(걸림은 아래에서 잰다)
			end
		end
	end
	-- 하단 점프: 영웅이 아래에 있고 펫이 얇은 발판 위면(영웅 쪽으로 가까울 때)
	if b.ground and ((heroBelow and math.abs(hero.x - b.x) <= self.behind + 24) or (goalDown and math.abs(goal.x - b.x) <= (P.hop or 0))) and Physics.onPlatform(scene, b) then
		input.down, input.jump = true, true
	elseif wantJump then
		if not self.windT then
			self.windT = now + (if goal then (P.windupChase or P.windup) else P.windup) -- 웅크린다(그 자리에 선다 — 주우러 갈 때는 짧게)
		end
		if now >= self.windT then
			input.jump, self.windT = true, nil
		else
			input.mx = 0
		end
	elseif b.ground then
		self.windT = nil
	end
	local x0, stood = b.x, b.ground
	if Physics.step(scene, b, input, STEP) == "respawn" then
		self:warp(hero.x, hero.y, hero.dir) -- 맵 아래로 떨어졌다
		return
	end
	-- 걸림: 가려는데(mx ~= 0) stuck초 동안 가려는 쪽으로 4점도 움직이지 못했다 — 벽 앞에서 뛰기를 되풀이하는 것 · 낭떠러지 앞에서 선 것 모두
	--  (한 걸음씩 세면 웅크림 · 뛰기 사이에 끊겨 키보다 높은 벽에서 영영 세지 못한다)
	--  2026-10-21 사용자 "마을을 일자로 달리면 계속 팅기듯이 프레임드랍 일어나는것처럼 보여요": 전에는 「갈 곳까지의 거리가 4점 줄었나」로 쟀다 —
	--   영웅이 달리면 펫은 갈 곳에서 같은 거리를 두고 따라가므로 거리가 줄지 않아 1.2초마다 「걸렸다」며 영웅 뒤로 순간 이동했다 → 펫이 실제로 움직인 만큼으로 잰다
	--  2026-12-13 S743: 갈 곳 바로 옆(2점 안)이 벽이면 땅에서만 가려 하고(mx) 공중에서는 0이라, 뛸 때마다 이 시계가 지워져 영영 걸린 줄 모르고 끝없이 뛰었다
	--   → 땅에 서서 갈 곳이 없을 때만 지운다(공중에서는 세던 것을 잇는다)
	--   · 영웅이 서 있으면 갈 곳이 그대로이므로 「갈 곳까지 남은 거리가 4점 줄었나」로 잰다: 좁은 틈 앞에서 뛰어 지나쳤다가 되돌아오기를 되풀이하는 펫은 두 쪽으로 다 움직여 걸린 줄 몰랐다
	local prog = self.prog
	local fixed = if goal or hero.moving or hero.air then nil else tx
	local left = math.abs(tx - b.x)
	if mx == 0 and (stood or not prog) then
		self.prog = nil
	elseif not prog or prog.tx ~= fixed or (if fixed then left <= prog.left - 4 else mx ~= 0 and (b.x - prog.x) * mx >= 4) then
		self.prog = { x = b.x, t = now, tx = fixed, left = left }
	elseif now - prog.t >= P.stuck then
		self.prog = nil
		if self.goal then
			self.tried[self.goal] = now + 3 -- 막혀 못 가는 것: 3초 동안 빼고 영웅에게 돌아간다
			-- 그 뒤로도 영웅이 자리를 옮기기 전에는 다시 가 보지 않는다(2026-12-13 S743 — 전에는 3초마다 다시 가서 같은 벽 앞에서 뛰었다 · 지나가다 닿으면 줍는 것은 그대로)
			failed(self.fail, self.goal, hero, 1)
			self.goal = nil
			if not hero.air and math.abs(hero.x - b.x) > P.behind then
				-- 영웅과 떨어져 있으면 바로 곁으로(2026-12-13 S743): 영웅 둘레에 떨어진 것이 여럿이면 못 가는 것을 하나씩 바꿔 가며 해 보느라 건너편에 선 채 돌아오지 않았다
				self:warp(hero.x, hero.y, hero.dir)
				return
			end
		elseif not hero.air and math.abs(hero.x - b.x) > (if hero.moving then self.behind else P.behind) then
			self:warp(hero.x, hero.y, hero.dir) -- 지형에 걸려 영웅에게 가지 못한다(영웅이 바로 위의 발판 · behind점 안이면 기다린다 — 메이플의 일반 펫)
			return -- (영웅이 서 있으면 둘째 · 셋째 펫도 첫째의 behind로 잰다 — 제 자리가 멀어(90 · 116점) 구덩이에 빠진 채 남았다 · 2026-12-13 S743)
		elseif not hero.air and not hero.moving then
			self.rest = { x = hero.x, y = hero.y }
		end
	end
	if math.abs(b.x - x0) > 0.01 then
		self.pdir = if b.x > x0 then 1 else -1
	elseif math.abs(hero.x - b.x) > 1 then
		self.pdir = if hero.x > b.x then 1 else -1 -- 멈추면 영웅 쪽을 본다
	end
	-- 닿았다: 펫(몸의 가운데)에서 원 magnet점 안이면 줍는다 — 자석처럼(2026-10-21 사용자 "펫의 줍기판정이 살짝 자석처럼 되어야합니다. 원형판정으로 지형이 좀 안좋거나 ,
	--  펫이 잘 올라가지 못하더라도 주워지게") · 원 안의 것은 갈 곳이 아니어도 지나가며 줍는다(가장 가까운 것 하나 — every초마다)
	if drops and onPick and now >= self.nextPick then
		local cy = b.y - 6 -- 펫 몸의 가운데쯤(발밑에서 6점 위)
		local suck = RideView.sucks(self.petId) -- 로벅스 펫: 둘레 suck.r점 원 안을 빨아들인다(2026-10-22)
		local SK = (PET[self.petId] and PET[self.petId].suck) or P.suck -- 드문 상자 펫은 제 빨아들이기(맵 전체 — 2026-11-07 ride.js의 suck)
		local radius = if suck then SK.r else P.magnet
		local far = if suck then (SK.reach or P.reach + P.slack) else P.reach + P.slack -- 서버가 받는 영웅과의 거리(로벅스 펫은 더 멀리 — 10-22 「범위 더크게」)
		local pick, pd = nil, math.huge
		for id, d in drops do
			local ddx, ddy = d.x - b.x, d.y - 4 - cy
			local dist = math.sqrt(ddx * ddx + ddy * ddy)
			local settled = not suck or (now - (d.born or -math.huge)) >= (SK.wait or 0) -- 빨아들이는 펫: 떨어진 뒤 wait초가 지난 것만(2026-11-10 사용자 "성능좋은 희귀 펫들 빨아들이는게 그냥 아이템 나오자마자 띡띡 없어져서 체감 자체가 안되잖아 드롭이 되면 기다렸다가 먹는다는 느낌이 있어야지 피드백적으로")
			if settled and not d.nopet and dist <= radius and dist < pd and (self.tried[id] or 0) <= now and math.abs(d.x - hero.x) <= far and (not can or can(d)) then
				pick, pd = id, dist
			end
		end
		if pick then
			self.tried[pick] = now + 3
			if self.goal == pick then
				self.goal = nil
			end
			self.nextPick = now + (if suck then SK.every else P.every)
			onPick(pick, b.x, cy, self.slot)
		end
	end
end

-- 한 장 그린다. (x, y) = 영웅의 발밑 · dir = 보는 쪽 · moving · air = 옆으로 움직이는 중 · 공중(사다리 위도) · hide = 사다리 위 · 기술 중 · 쓰러짐(탈것을 감춘다)
--  drops = 땅에 떨어진 것들({ [번호] = { x, y } } — effects.luau의 drops) · onPick(번호) = 펫이 닿았다(내 펫만 — 남의 펫은 nil: 따라다니기만)
--  돌려주는 것: 탄 동안 영웅을 그릴 자리(x, y) · 크기(서기 그림을 줄여 그리는 배 — ride.generated의 riderSize를 화면 화소에 맞춘 것) — 그 밖에는 nil(영웅은 제자리에 제 동작으로)
--   2026-10-21 사용자 "캐릭터가 탑승한모습이 자연스럽지않아요" · "탑승할때 플레이어도 idle 재생하면될듯 그 위치에서" → 탄 동안 영웅은 서기 그림 그대로 작게 · 안장 자리의 등 위에(장마다 잰 높이)
function RideView:update(now: number, dt: number, x: number, y: number, dir: number, moving: boolean, air: boolean, hide: boolean, drops: any?, onPick: ((number, number, number, number) -> ())?): (number?, number?, number?)
	for _, e in self.extra do
		e.can = self.can
		e:update(now, dt, x, y, dir, moving, air, hide, drops, onPick) -- 둘째 · 셋째 펫(탈것이 없는 판 — 펫만)
	end
	if self.pet and self.scene then
		if not self.body then
			self:warp(x, y, dir) -- 처음 · 펫을 꺼낸 때: 영웅의 뒤
		end
		-- 벽을 밀고 서 있는 것(빠르기는 있는데 자리가 그대로)은 걷는 것이 아니다(2026-12-13 S743 — 전에는 벽에 대고 방향키를 누르고 있는 내내 펫이 영웅의 뒤로 가려고 턱 · 벽 앞에서 끝없이 뛰었다)
		if math.abs(x - (self.heroX or x + 1)) > 0.01 then
			self.heroX, self.wentAt = x, now
		end
		local hero = { x = x, y = y, dir = dir, moving = moving and now - self.wentAt < 0.15, air = air }
		-- 1/60초씩 걷는다(웅크림 · 다시 줍기의 초는 화면의 시각 now로 잰다) · 끊겼다 이어진 화면에서 한꺼번에 몰아 걷지 않게 여덟 걸음까지
		self.acc = math.min(self.acc + dt, STEP * 8)
		while self.acc >= STEP do
			self.acc -= STEP
			self:petStep(now, hero, drops, onPick)
		end
		local b = self.body
		local char = self.pet.char
		-- 펫의 그림 = 서기 하나(사용자 10-21 "펫은 idle 제외하고 그냥 움직이기만하면되지") — 걸어도 · 뛰어도 그 그림이 자리만 옮긴다
		--  자리 = 영웅이 그려지는 점(반올림) + 영웅과의 간격(반올림): 펫의 자리를 따로 반올림하면 같은 빠르기로 따라와도 영웅(과 화면)에 대해 장마다 한 점씩 떨렸다(2026-10-21)
		local hx, hy = math.floor(x + 0.5), math.floor(y + 0.5)
		local clip, f = self:petClip(now, dt, char, b)
		self.pet:set(clip, f, hx + math.floor(b.x - x + 0.5), hy + math.floor(b.y - y + 0.5), self.pdir)
	end
	if not self.mount then
		return nil, nil
	end
	local show = not hide
	if not show then
		self.mount.label.Visible = false
		self.front.label.Visible = false
		self.shownClip, self.shownF = nil, nil
		self.act, self.actIn, self.idleT0, self.landOff = nil, nil, nil, true
		return nil, nil
	end
	local m = MOUNT[self.rideId]
	local clip = if air then "jump" elseif moving then "run" else "idle"
	-- 나는 탈것(2026-12-19 S804p — 달빛 그리폰): 발밑 FLY_CLEAR점 안에 땅 · 발판이 없으면 「날기」(날개를 치며 — 이어 돈다 · 그보다 낮으면 전처럼 점프 · 서기 · 달리기) ·
	--  탄 채 대쉬 동안(dashAt ~ dashTo — boot의 rideDashTry · 남의 것은 hitLink의 RideDashed)은 「대시」(날개를 뒤로 접고 앞으로 뻗는다 — 한 번).
	--  그 동작(과 앞 그림 _front)이 그 탈것의 그림에 있을 때만 — 없으면 전처럼
	local clips = self.mount.char.clips
	local t = now
	local sunk = nil -- 탄 영웅이 그림자에 잠긴 몫(0 ~ 1 — 아래 shade)
	if m.fly and clips.fly and clips.fly_front and RideView.aloft(self.scene, x, y, RideView.FLY_CLEAR) then
		clip = "fly"
	end
	if self.dashTo and now < self.dashTo and clips.dash and clips.dash_front then
		clip, t = "dash", now - (self.dashAt or now)
	end
	local f
	-- 그림자 대시(2027-01-01 S942 「흰 가면의 밤짐승」 — 사용자 "대시할때 그림자로 변해버리고 도착하는 느낌으로 엄청멋진 대시모션"): m.shade가 있는 탈것.
	--  내달리는 동안 「대시」(웅크림 → 그림자 셋 → 가면만 남은 긴 그림자)를 그 길이에 꼭 맞춰 틀고, 다 온 뒤 「도착」(파도 → 고리 → 가면부터 색이 돌아온다)을 한 번 튼다.
	--  빠르기 · 거리 · 다시 쓰기는 다른 탈것과 같다(그림만). 영웅은 그림자에 잠겼다가 떠오른다(장마다의 몫 m.shade.dash · land — sprite.luau의 melt) ·
	--  도착의 free째 장부터는 걷거나 뛰면 곧바로 달리기 · 점프로 넘어간다(조작이 늦게 느껴지지 않게)
	local sh = m.shade
	if sh and clips.land and clips.land_front and self.dashTo and self.dashAt then
		if clip == "dash" then
			local n = #clips.dash.frames
			f = math.clamp(math.floor((now - self.dashAt) / math.max(0.05, self.dashTo - self.dashAt) * n) + 1, 1, n)
			sunk = sh.dash[f]
			self.landOff = nil
		elseif not self.landOff then
			local i = math.floor((now - self.dashTo) * clips.land.fps) + 1
			if i <= #clips.land.frames and not (i >= sh.free and clip ~= "idle") then
				clip, f = "land", i
				sunk = sh.land[i]
			else
				self.landOff = true -- (한 번 달리기로 넘어갔으면 도착의 남은 장으로 돌아오지 않는다)
			end
		end
	end
	-- 서 있는 동안 가끔 트는 모션(2027-01-01 S942 — 사용자 "래전두리답게 idle 모션도 여러개 여야해"): 그림에 act_…가 있는 탈것만(mountAct)
	if clip == "idle" then
		clip, f, t = self:mountAct(now)
	else
		self.act, self.actIn, self.idleT0 = nil, nil, nil
	end
	-- 몸을 폈다 세우는 탈것(2027-01-01 S934 여의주 이무기 — 사용자 "쭉펴지면서 가야지"): 「go」 = 서 있는 자세에서 달리는 자세로 몸이 펴지는 장들.
	--  나아가면 앞에서 뒤로 · 멈추면 거꾸로 튼다(도중에 바뀌면 그 장에서 되돌아간다). 다 펴진 뒤에는 달리기를 첫 장부터 — 뛰어올라도 편 채로 간다
	if clips.go and clips.go_front and clip ~= "dash" and clip ~= "fly" and clip ~= "land" then
		local n, on = #clips.go.frames, clip ~= "idle"
		local p = self.goP or (if on then n + 1 else 0) -- 0 = 세운 몸 · 1 ~ n = 펴지는 장 · n + 1 = 다 편 몸(처음 보이는 탈것은 이미 끝난 자세로)
		p = math.clamp(p + (if on then dt else -dt) * clips.go.fps, 0, n + 1)
		self.goP = p
		if p <= 0 then
			clip = "idle"
		elseif p < n + 1 then
			clip, f = "go", math.clamp(math.floor(p), 1, n)
			self.runT0 = nil
		else
			self.runT0 = self.runT0 or now
			clip, t = "run", now - self.runT0
		end
	end
	f = f or Sprite.frameAt(self.mount.char, clip, t, clip == "jump" or clip == "dash")
	self.shownClip, self.shownF = clip, f -- 지금 그린 동작 · 장(탄 채 대쉬의 잔상이 이 모습을 남긴다 — effects.luau의 rideTrail)
	self.mount:set(clip, f, x, y, dir)
	self.front:set(clip .. "_front", f, x, y, dir)
	local bob = (m.bob[clip] and m.bob[clip][f]) or 0
	local bobx = (m.bobx and m.bobx[clip] and m.bobx[clip][f]) or 0 -- 어깨를 따라 앞뒤로(질주에서 어깨가 서 있는 그림보다 뒤 — 2026-10-21 사용자 "늑대 탑승위치가 갑자기 앞쪽으로가서")
	-- 탈것은 char.size배로 그린다(사용자 "탈것들의 크기가 좀더 커야하고" — 화면 화소에 맞춘 배) → 탈것 그림의 점으로 적힌 영웅의 자리도 그 배
	local ms = Sprite.sizeOn(self.mount.char.size or 1)
	return x + (m.seat.dx + bobx) * ms * dir, y + (m.seat.dy + bob) * ms, Sprite.sizeOn(RIDE.riderSize or 1), if sunk and sunk > 0 then sunk else nil
end

function RideView:destroy()
	for k, e in self.extra do
		e:destroy()
		self.extra[k] = nil
	end
	self:setPet(nil)
	self:setRide(nil)
end

return RideView
