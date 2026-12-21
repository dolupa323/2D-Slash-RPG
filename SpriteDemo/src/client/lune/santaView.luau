-- 산타 레이드의 화면(2026-12-02 사용자 "크리스마스 만들던거 마저만들자" — 셈 shared/lune/sim/santa.luau · 서버 server/lune/modules/santaRaid.luau).
--  서버가 보내는 판(Santa 패킷 — 처음 들어설 때 · 바뀔 때 · 2초마다)을 받아 산타를 그린다. 걷는 자리는 받은 뒤 흐른 초로 스스로 잇는다(Santa.walkAt — 서버와 같은 셈).
--   land = 하늘에서 트리 곁으로 내려앉는다 · walk = 걷기(던질 때 0.5초 던지는 자세 — 산타가 던진 눈덩이 SnowFly의 번호 -1) · down = 주저앉아 머리 위 별 · flee = 하늘로 날아오른다 · over = 치운다.
--  그림 = CHARS의 amb_sr_walk · amb_sr_throw · amb_sr_down(공방 design/ambient.js — 간격 6의 고운 점이라 SCALE배로 그린다) · 머리 위 체력 줄(남은 수 / 맞혀야 하는 수).
--  층 = 맵 틀의 21(땅 위 · 주민 · 캐릭터 아래 — 「맵의 것은 캐릭터 앞에 그리지 않는다」 2026-10-08)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Santa = require(lune.sim.santa)
local Stage = require(script.Parent.stage)
local Sprite = require(script.Parent.sprite)

local SantaView = {}
SantaView.SCALE = 0.6 -- 그림 한 점 = 세계 0.6점(키 60점 → 36점 — 영웅의 약 1.7배 · 제가 정한 것)
SantaView.Z = 21
SantaView.FALL = 140 -- 내려앉을 때 · 날아오를 때 오르내리는 높이(점)
SantaView.THROW = 0.5 -- 던지는 자세를 보이는 초
SantaView.BAR = { w = 34, h = 3, up = 42 } -- 머리 위 체력 줄(점 — 발에서 위로 up)
SantaView.clock = function(): number
	return os.clock()
end

local now = nil -- { key, group, sprites = { walk, throw, down }, bar, fill, snap, got(받은 때), throwAt }
-- 화면 위의 보스 체력 줄(2026-12-21 S829 — 사용자 「진짜 보스 레이드처럼」): 산타가 맞을 수 있는 동안(걷는 동안) BossView.guest에 이 표를 둔다(client bossView.luau가 그린다 — 이름 「산타」 · 남은 수 / 맞혀야 하는 수)
local guest = { name = Santa.WORDS.hp, hp = 0, max = 0 }
local function setGuest(snap)
	local BossView = require(script.Parent.bossView)
	if snap and snap.ph == "walk" and snap.max and snap.max > 0 then
		guest.hp, guest.max = snap.hp, snap.max
		BossView.guest = guest
	elseif BossView.guest == guest then
		BossView.guest = nil
	end
end
-- 산타가 이 맵에 있는가(내려오는 중 ~ 날아가는 중 — boot.luau가 그동안 산타의 곡 bgm_santa를 튼다)
function SantaView.active(): boolean
	return now ~= nil and now.snap ~= nil and now.snap.ph ~= "over"
end

local function hideAll(n)
	for _, sp in n.sprites do
		sp.label.Visible = false
	end
	n.barBg.Visible = false
end

function SantaView.leave()
	if now then
		for _, sp in now.sprites do
			sp:destroy()
		end
		now.group:Destroy()
		now = nil
	end
	setGuest(nil)
end

-- 장면에 들어섰다(맵 틀이 새로 지어졌다) — 산타가 내려오는 마을이 아니면 아무것도 하지 않는다
function SantaView.enter(view, key: string)
	SantaView.leave()
	if not view or not Santa.spot(key) then
		return
	end
	local group = Stage.group(view.world, "Santa", SantaView.Z)
	local sprites = {}
	for clip, art in { walk = "amb_sr_walk", throw = "amb_sr_throw", down = "amb_sr_down" } do
		if Sprite.has(art) then
			sprites[clip] = Sprite.new(group, art, 1)
		end
	end
	local B = SantaView.BAR
	local barBg = Instance.new("Frame")
	barBg.Name = "SantaBar"
	barBg.BorderSizePixel = 0
	barBg.BackgroundColor3 = Color3.fromRGB(26, 20, 34)
	barBg.Size = UDim2.fromOffset(B.w + 2, B.h + 2)
	barBg.ZIndex = 3
	barBg.Visible = false
	barBg.Parent = group
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.fromRGB(232, 72, 72)
	fill.Position = UDim2.fromOffset(1, 1)
	fill.Size = UDim2.fromOffset(B.w, B.h)
	fill.ZIndex = 4
	fill.Parent = barBg
	now = { key = key, group = group, sprites = sprites, barBg = barBg, fill = fill, snap = nil, got = 0, throwAt = -99 }
end

-- 서버의 판(Santa 패킷)
function SantaView.snap(key: any, snap: any)
	if not now or key ~= now.key then
		return
	end
	if typeof(snap) ~= "table" or typeof(snap.x) ~= "number" or typeof(snap.y) ~= "number" then
		return
	end
	now.snap = snap
	now.got = SantaView.clock()
end

-- 산타가 눈덩이를 던졌다(SnowFly의 던진 사람 -1 — client snowFight.luau가 부른다)
function SantaView.threw()
	if now then
		now.throwAt = SantaView.clock()
	end
end

-- 지금 그릴 자리 · 동작 → (x, y, 쪽, 동작, 장의 시간) / 그리지 않으면 nil
function SantaView.pose(snap, dt: number, sinceThrow: number?): (number?, number?, number?, string?, number?)
	if not snap or snap.ph == "over" then
		return nil
	end
	local t = (snap.t or 0) + dt
	local D = Santa.DATA
	if snap.ph == "land" then
		local p = math.clamp(t / D.land, 0, 1)
		local e = 1 - (1 - p) * (1 - p) -- 천천히 내려앉는다
		return snap.x, snap.y - SantaView.FALL * (1 - e), snap.dir, "walk", 0
	elseif snap.ph == "walk" then
		local x, dir = Santa.walkAt(snap.x, snap.dir, snap.from, snap.to, dt)
		if sinceThrow and sinceThrow < SantaView.THROW then
			return x, snap.y, dir, "throw", sinceThrow
		end
		return x, snap.y, dir, "walk", t
	elseif snap.ph == "down" then
		return snap.x, snap.y, snap.dir, "down", t
	elseif snap.ph == "flee" then
		local p = math.clamp(t / D.flee, 0, 1)
		return snap.x, snap.y - SantaView.FALL * p * p, snap.dir, "walk", t * 2
	end
	return nil
end

function SantaView.update(_dt: number)
	local n = now
	if not n or not n.group.Parent then
		return
	end
	local clock = SantaView.clock()
	local x, y, dir, clip, ct = SantaView.pose(n.snap, clock - n.got, clock - n.throwAt)
	setGuest(n.snap)
	if not x then
		hideAll(n)
		return
	end
	for name, sp in n.sprites do
		if name ~= clip then
			sp.label.Visible = false
		end
	end
	local sp = n.sprites[clip]
	if sp then
		local frame = Sprite.frameAt(sp.char, "idle", ct or 0)
		sp:set("idle", frame, x, y, dir or 1, SantaView.SCALE)
	end
	-- 체력 줄(걷는 동안만 · 남은 수 / 맞혀야 하는 수)
	local snap = n.snap
	local B = SantaView.BAR
	if snap.ph == "walk" and snap.max and snap.max > 0 then
		n.barBg.Visible = true
		n.barBg.Position = UDim2.fromOffset(math.floor(x - B.w / 2 - 1 + 0.5), math.floor(y - B.up + 0.5))
		n.fill.Size = UDim2.fromOffset(math.max(0, math.floor(B.w * snap.hp / snap.max + 0.5)), B.h)
	else
		n.barBg.Visible = false
	end
end

-- 지금 그리고 있는 판(자동 검사가 본다)
function SantaView.state()
	return now
end

return SantaView
