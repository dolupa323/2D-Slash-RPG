-- 스토리 보스의 화면 — 예고(바닥에 칠해지는 맞을 자리 · 머리 위의 느낌표) · 치는 순간의 이펙트 그림과 화면 흔들림 · 땅 울림의 물결 · 내달리기의 잔상과 먼지 ·
--  화면 위 가운데의 체력 바(이름 · 숫자 · 지금 쓰는 패턴의 이름).
--  보스가 무엇을 하는지는 서버가 정한다(sim/room.luau의 stepBoss) — 여기서는 서버가 보내는 모습(상태 · 패턴의 차례 · 흐른 시간: mobsView가 받아 적는다)이
--  바뀌는 때를 보고 그림을 띄운다. 그리는 것은 shared/lune/bossfx.luau(공방 시험 탭의 bossfx.js를 옮긴 것), 자료는 COMBAT.mobs[보스].story(공방 design/bosses.js의 STORYBOSS).
--  몸의 그림(대기 그림을 움직여 대신하는 것 · 예고 때의 분홍 윤곽)은 mobsView.luau가 그린다.
--  사용자 2026-10-11(해 보고): "뭐 보스 패턴도 없고 이펙트도없고 체력 몇인지도 숫자로안보이고 …" → 체력 바 안에 숫자(지금/최대)를 적고, 패턴을 쓸 때 그 이름을 바 아래에 띄우고, 예고와 이펙트를 크게 했다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local BossFx = require(lune.bossfx)
local BossPat = require(lune.sim.bosspat) -- 표시된 자리 · 도약 · 물결의 자리와 시간(서버와 같은 셈)
local MobsView = require(script.Parent.mobsView)
local Layout = require(lune.ui.layout)
local Format = require(lune.ui.format)
local Stage = require(script.Parent.stage)
local Ui = require(script.Parent.ui.ui)
local HpBar = require(script.Parent.ui.hpBar) -- 체력 바의 효과(플레이어의 체력 바와 같은 셈)

local C = Ui.COLOR
local M = Ui.M
local TRAIL = 0.05 -- 내달리는 동안 발밑의 먼지를 내는 간격(초 — 그 패턴에 적힌 것이 없을 때)
local GHOST = 0.07 -- 내달리는 동안 잔상을 남기는 간격(초)
local PINK = Color3.fromRGB(255, 126, 162) -- 패턴의 이름 · 잔상(적의 분홍)
local IMM_GAP = 16 -- 「바인드 면역」 줄: 데스 카운트 · 남은 시간 줄(Layout.WEEKLY.timeY)에서 몇 점 아래(2026-12-10 S699)
local IMM_COLOR = Color3.fromRGB(140, 220, 255) -- 바인드 면역(묶는 기술의 하늘빛 — 빨강 · 분홍과 섞이지 않게)

local BossView = {}
BossView.__index = BossView

-- 화면 위 가운데의 체력 바(한 번 만든다): 이름(금색) · 넓은 바(안에 지금/최대 숫자) · 그 아래에 지금 쓰는 패턴의 이름(분홍)
--  공방 「기본 · UI」의 UILAYOUT.boss · 시험 탭의 P.bossBar와 같은 자리 · 크기
--  폰(손가락 단추 — 2026-11-07): 작은 폰에서 오른쪽 위의 버프 줄에 걸려 그 아래(yTouch) · 조금 좁게(wTouch). 손가락 단추가 켜지고 꺼지면 update가 다시 짓는다
function BossView.init(root: Frame)
	local B = Layout.BOSS
	local touch = Stage.touchLike()
	local bw, by = if touch then B.wTouch or B.w else B.w, if touch then B.yTouch or B.y else B.y -- (폰에서 버프 줄과 겹치면 그 아래로 — 아래 BossView.replace)
	BossView.root, BossView.layoutTouch, BossView.top = root, touch, by
	local box = Stage.place(root, "Boss", "tc", math.floor((Stage.REF_W - bw) / 2), by, bw, math.max(B.patY, Layout.WEEKLY.timeY) + 16 + IMM_GAP) -- (데스 카운트 · 남은 시간 줄은 패턴 이름 아래 — 2026-11-07 · 그 아래 바인드 면역 줄 — 2026-12-10)
	box.Visible = false
	BossView.box = box
	BossView.name = Ui.text(box, "", 0, 0, bw, { font = "body", color = C.gold, align = "center", outline = true })
	-- 보스마다의 틀(2026-12-02 — 유저 의견 「보스마다 체력바 꾸미기」 → 사용자 "체력줄은 다 꾸며"): 체력 줄 뒤에 그 보스의 끝 장식 · 위아래 테(그림 = data/bossbar.generated · 틀이 없는 보스는 그대로)
	BossView.frame = Stage.image(box, "BossFrame", "", 1, 1)
	BossView.frame.ZIndex = 0
	BossView.frame.Visible = false
	BossView.frameKind = nil
	BossView.bar = Ui.bar(box, 0, B.barY, bw, B.h, C.hp)
	BossView.barFx = HpBar.attach(BossView.bar, bw, B.h) -- 닳은 자리가 밝게 남았다 줄어든다 · 번쩍임(사용자 2026-10-13: "몬스터 체력바도  유저 체력바처럼 고도화 되어야합니다.")
	BossView.hpText = Ui.text(box, "", B.pad, B.barY + math.floor((B.h - M.small) / 2), bw - B.pad * 2, { align = "center", outline = true, z = 6 })
	BossView.pat = Ui.text(box, "", 0, B.patY, bw, { font = "body", color = PINK, align = "center", outline = true })
	-- 주간 보스의 방(2026-10-24): 이름 줄의 오른쪽 끝에 「노말 · 14:59」(난이도의 색 · 남은 시간). 그 밖의 방에서는 비어 있다
	BossView.week = Ui.text(box, "", 0, Layout.WEEKLY.timeY, bw, { align = "right", color = C.dim, outline = true })
	-- 데스 카운트(2026-10-27): 같은 줄의 왼쪽 끝에 「데스 카운트 5」(내 것 — 1이 남으면 빨갛게). 그 밖의 방에서는 비어 있다
	BossView.lives = Ui.text(box, "", 0, Layout.WEEKLY.timeY, bw, { align = "left", color = C.dim, outline = true })
	-- 바인드 면역(2026-12-10 S699 사용자 "면역 90초는 보스 체력바 밑에 떠야하는거고"): 그 아래 줄 가운데에 「바인드 면역 1:23」 — 묶인 10초 + 90초 동안(서버 snapshot의 열여섯째). 없으면 비어 있다
	BossView.imm = Ui.text(box, "", 0, Layout.WEEKLY.timeY + IMM_GAP, bw, { align = "center", color = IMM_COLOR, outline = true })
	BossView.shownImm = nil
	BossView.shownName, BossView.shownHp, BossView.shownPat = nil, nil, nil
	BossView.replace()
end

-- 체력 줄의 제자리(버프 줄을 피해 내려가지 않았을 때 — 화면 틀의 점: x, y, w, h · 틀의 장식이 양옆으로 나온 만큼 BossView.PAD를 더해 본다): 버프 줄이 이것을 보고 줄을 바꾼다(boot.luau Hud.blocks)
BossView.PAD = 50
function BossView.homeRect(): (number?, number?, number?, number?)
	local box = BossView.box
	if not box then
		return nil
	end
	local B, touch = Layout.BOSS, BossView.layoutTouch
	return Stage.rectAt(box.Name, "tc", math.floor((Stage.REF_W - (if touch then B.wTouch or B.w else B.w)) / 2), if touch then B.yTouch or B.y else B.y, box.Size.X.Offset, box.Size.Y.Offset)
end
-- 폰: 버프 줄이 두 줄이 되거나 한 줄로 돌아왔다(Stage.buffDrop) — 체력 줄을 그 아래로 옮긴다
function BossView.replace()
	if BossView.box and BossView.layoutTouch then
		local B = Layout.BOSS
		local x, y = math.floor((Stage.REF_W - (B.wTouch or B.w)) / 2), B.yTouch or B.y
		BossView.top = y + Stage.underBuffs(BossView.box.Name, "tc", x, y, BossView.box.Size.X.Offset, BossView.box.Size.Y.Offset, BossView.PAD)
		Stage.move(BossView.box, "tc", x, BossView.top)
	end
end

-- 그 보스의 틀을 체력 줄 뒤에 놓는다(kind = 보스의 그림 이름 — towerlieutenant …). 틀이 없거나 그림을 아직 올리지 않았으면 감춘다(맨 체력 줄)
--  rec = { x, y, w, h, 칸x, 칸y }: 그림판 안의 자리 · 틀 안에서 체력 줄의 왼쪽 위 — 체력 줄(0, barY)에 그 자리가 오게 놓는다. 폰은 좁은 줄(wTouch)에 맞춘 틀
function BossView.setFrame(kind: string?)
	local f = BossView.frame
	BossView.frameKind = kind
	if not f then
		return
	end
	local BAR = require(lune.data["bossbar.generated"])
	local ASSETS = require(lune.data["assets.generated"])
	local set = kind and BAR.list[kind]
	local rec = set and (if BossView.layoutTouch then set.touch else set.pc)
	local img = ASSETS[BAR.sheet] or ""
	-- 이름 · 패턴의 이름 · 남은 시간 줄이 틀의 위 · 아래 테(top · bot = 체력 줄 밖으로 나온 점)에 겹치지 않게 비킨다(이름 = 본문 글씨 12점 · 체력 줄 위 6점 틈 / 패턴 = 줄 아래 4점 틈)
	local on = rec ~= nil and img ~= ""
	local up = if on then math.max(0, (set.top or 0) - 5) else 0
	local down = if on then math.max(0, (set.bot or 0) - 3) else 0
	local B = Layout.BOSS
	BossView.name:move(0, -up)
	BossView.pat:move(0, B.patY + down)
	BossView.week:move(0, Layout.WEEKLY.timeY + down)
	BossView.lives:move(0, Layout.WEEKLY.timeY + down)
	if BossView.imm then
		BossView.imm:move(0, Layout.WEEKLY.timeY + IMM_GAP + down)
	end
	if not on then
		f.Visible = false
		return
	end
	f.Image = img
	f.ImageRectOffset = Vector2.new(rec[1], rec[2])
	f.ImageRectSize = Vector2.new(rec[3], rec[4])
	f.Size = UDim2.fromOffset(rec[3], rec[4])
	f.Position = UDim2.fromOffset(-rec[5], Layout.BOSS.barY - rec[6])
	f.Visible = true
end

-- 주간 보스의 방의 상태(서버의 WeekView · 방에 들어설 때의 room.weekly — sim/weekly.luau의 roomView): 남은 시간을 받은 뒤로 흐르게 한다. nil = 주간의 방이 아니다
function BossView.setWeekly(view)
	BossView.weekly = view
	BossView.weeklyAt = os.clock()
	BossView.shownWeek = nil
	if BossView.week and not view then
		BossView.week:set("")
	end
	BossView.shownLives = nil
	if BossView.lives and not view then
		BossView.lives:set("")
	end
end
-- 내 남은 데스 카운트(주간 보스의 방에서 싸우는 동안만 — 아니면 nil). 쓰러졌을 때의 상자(boot.luau)도 이것을 본다
function BossView.livesLeft(): number?
	local v = BossView.weekly
	if not v or v.state ~= "fight" or not v.livesMax then
		return nil
	end
	local lp = game:GetService("Players").LocalPlayer
	local n = if lp and v.lives then v.lives[tostring(lp.UserId)] else nil
	return if n then n else v.livesMax
end
-- 내 남은 물약(물약 제한이 있는 보스의 방에서 싸우는 동안만 — 아니면 nil · 2026-11-07)
function BossView.potionsLeft(): number?
	local v = BossView.weekly
	if not v or v.state ~= "fight" or typeof(v.potionCap) ~= "number" then
		return nil
	end
	local lp = game:GetService("Players").LocalPlayer
	local used = if lp and v.potions then v.potions[tostring(lp.UserId)] else nil
	return math.max(0, v.potionCap - (tonumber(used) or 0))
end
local function weekText(): string?
	local v = BossView.weekly
	if not v then
		return nil
	end
	local W = require(ReplicatedStorage.shared.lune.sim.weekly).DATA
	local mode = W.modes[v.mode]
	local left = if v.state == "fight" then math.max(0, (v.left or 0) - (os.clock() - (BossView.weeklyAt or os.clock()))) else 0
	local tag = if v.practice then " " .. (W.words.practiceTag or "") else "" -- 연습의 방(2026-11-10): 「노말 연습 · 20:00」
	return (if mode then mode.name else "") .. tag .. " · " .. string.format("%d:%02d", math.floor(left / 60), math.floor(left % 60))
end

-- 체력 글: "지금 / 최대"(칸에 안 들어가면 짧게 — shared/lune/ui/format.luau의 hp)
function BossView.hpLabel(hp: number, maxHp: number, width: number, measure): string
	-- 천만이 넘는 체력은 짧게 + 남은 %(2026-12-27 S868): 「10791495000/10791495000」은 열한 자리 숫자 둘이라 싸우며 읽을 수 없었다 → 「107억/107억 · 100%」. 단계가 바뀌는 체력(70% · 40% …)도 여기서 본다
	if maxHp >= 1e7 then
		local cur = math.max(0, math.ceil(hp))
		local text = Format.short(cur) .. "/" .. Format.short(maxHp)
		local long = text .. (" · %d%%"):format(math.clamp(math.ceil(cur / maxHp * 100), 0, 100))
		return if measure(long) <= width then long elseif measure(text) <= width then text else Format.short(cur)
	end
	return Format.hp(math.max(0, math.ceil(hp)), maxHp, width, measure)
end

-- mobs = 그 장면의 졸개 그림(mobsView) · cast = 기술의 이펙트를 돌리는 것(cast.fx = 이펙트 한 벌 · 화면 흔들기) · effects = 장면의 효과(잔상) · scene = 장면 자료(bosses의 range = 내달리기의 끝)
--  hooks = { push(x, dist) } — 보스가 포효할 때 부른다(x = 보스의 자리 · dist = 밀어내는 거리): 내 캐릭터가 가까이 있으면 밀려난다(boot.luau)
--   · sfx(이름) — 보스의 소리(2026-10-28 — 사용자: "모든 보스가 소리가없어서 심심해"): 치는 순간(패턴의 sfx) · 표시된 자리가 터질 때(spots.sfx) · 포효 · 벽에 부딪침 · 쓰러짐
--     이름은 공방 design/bosses.js의 bossSnd — bs_<보스>_<패턴>(_h 터짐 · _c 벽) · bs_<보스>_roar · _down · 기믹 _g_*(2026-12-14 S758 — 그 앞: 모든 보스가 boss_* 여덟 개를 돌려 썼다) · 소리 파일은 design/aetherSound.js의 BOSS_SND_SFX
--          music(곡의 이름표 또는 nil) — 보스가 나타나 그 곡으로 바꿀 때 · 쓰러지거나 사라져 맵의 곡으로 돌아갈 때(nil)
-- 보스의 소리 하나(hooks.sfx가 없으면 조용하다 — 시험)
function BossView:sound(k: string?)
	if k and self.hooks.sfx and not self.quiet then -- (quiet = 다시 보낸 기믹의 모습 — bossGim.luau · 2026-12-26 S863)
		self.hooks.sfx(k)
	end
end

function BossView.new(mobs, cast, effects, scene, hooks)
	local self = setmetatable({ cast = cast, effects = effects, list = {}, hooks = hooks or {}, spots = {}, mobs = mobs }, BossView) -- mobs = 화면의 몬스터(기믹의 졸개 — 용암 거인의 혹 · 심장의 자리와 체력)
	-- 이펙트 한 벌: 예고(맞을 자리 · 느낌표)는 기술의 이펙트와 같은 판(cast.fx)에 그리고, 패턴의 이펙트 그림(스프라이트)은 장면의 효과(effects:play)가 튼다
	self.fx = setmetatable({
		sprite = function(who: string, clip: string, x: number, y: number, dir: number, opts)
			if effects and effects.play then
				return effects:play(who, clip, x, y, dir, opts)
			end
			return nil
		end,
	}, { __index = cast.fx })
	self.roomLo, self.roomHi = BossPat.bounds(scene) -- 표시된 자리들이 놓이는 범위(서버와 같다)
	self.shake = function(amount: number, t: number)
		cast.shakeA, cast.shakeT = math.max(cast.shakeA or 0, amount), math.max(cast.shakeT or 0, t)
	end
	-- 방의 양 끝(보스가 선 바닥 바로 위의 줄에서 막힌 칸이 아닌 첫 칸 · 끝 칸): 땅 울림의 물결을 그 밖으로는 그리지 않는다(서버의 판정도 벽에서 멈춘다)
	self.lo, self.hi = 0, scene.w * 16
	local first = (scene.bosses or {})[1]
	if first then
		local row = scene.rows[math.floor((first.y - 1) / 16) + 1]
		local mid = math.floor(first.x / 16)
		local a, b = mid, mid
		while a > 0 and string.sub(row, a, a) ~= "#" do
			a -= 1
		end
		while b < scene.w - 1 and string.sub(row, b + 2, b + 2) ~= "#" do
			b += 1
		end
		self.lo, self.hi = a * 16, (b + 1) * 16
	end
	local range = {}
	for _, b in scene.bosses or {} do
		range[b.kind] = b.range
	end
	for _, m in mobs.mobs do
		if m.def.story then
			local r = range[m.info.kind] or { 0, scene.w * 16 }
			table.insert(self.list, { m = m, state = m.state, pat = m.pat or 0, a = r[1], b = r[2], trail = 0, ghost = 0, x = nil :: number? })
		end
	end
	table.sort(self.list, function(p, q)
		return p.m.info.id < q.m.info.id
	end)
	return self
end

-- 표시된 자리 하나를 놓는다: 예고하는 동안 기둥(장판)을 그리고(BossFx.spot — 서버의 판정과 같은 x ± r · 발판에서 up) · 때가 되면 update가 터뜨린다
--  wait = 예고가 끝난 뒤 더 기다리는 시간 · off = 따라가는 자리(follow)가 겨눈 곳에서 떨어진 만큼 · armed = 처음부터 끝까지 가는 것(서버가 고른 자리 — 아래 ownSpots)
function BossView:addSpot(m, p, pat: number, x: number, y: number, wait: number, off: number?, fromX: number?, fromY: number?, armed: boolean?, left: number?)
	local S = m.def.story
	local mark = S.mark or (if S.gimmick and S.gimmick.mod == "lava" then "lava" else nil) -- (용암 거인의 장판 색 — 제 화면(lavaView)이 그리던 것과 같게)
	local spot = { m = m, who = m.sprite.who, pat = pat, x = x, y = y, off = off or 0, at = os.clock(), T = p.tell + (wait or 0), def = p.spots, live = true, armed = armed == true }
	if left then -- 다시 온 자리(BossView:resume): 터지기까지 left초 남은 모습부터
		spot.T = math.max(p.tell, left)
		spot.at = os.clock() - (spot.T - left)
		spot.grace = os.clock() + 0.4 -- (방을 막 그려 보스의 상태가 아직 안 왔을 수 있다 — 그동안은 끊긴 것으로 보지 않는다)
	end
	table.insert(self.spots, spot)
	local sx, sy = m.toX - m.dir * 10, m.info.y - m.def.body[2] + 10 -- 던지는 것이 떠나는 자리(등의 성벽 · 치켜든 등롱)
	self.fx.add(spot.T + 0.1, function(ctx)
		if spot.live then
			local k = (os.clock() - spot.at) / spot.T
			if spot.def.follow and m.state == "tell" and m.pat == pat and k < 1 - spot.def.follow / spot.T then
				spot.x = math.clamp((m.aim or spot.x) + spot.off, self.roomLo + spot.def.r, self.roomHi - spot.def.r)
				spot.y = m.aimY or spot.y
			end
			BossFx.left = spot.T - (os.clock() - spot.at) -- (디버그 AI의 눈 — 터지기까지 남은 초)
			BossFx.spot(ctx, spot.x, spot.y, spot.def.r, spot.def.up, k, fromX, fromY, mark)
			BossFx.left = nil
			if spot.def.look then
				BossFx.thrown(ctx, spot.def.look, sx, sy, spot.x, spot.y, k)
			end
		end
	end, { back = true })
	return spot
end

-- 서버가 고른 자리(사람마다 · 가장 먼 사람 · 방 곳곳 — 서버 BossPat.pick · "Gim" k = "spots"): 용암 거인 밖의 보스(2026-12-02 — 그 전에는 장판도 판정도 없었다)
--  e = { mob = 보스의 번호, pat = 패턴의 차례, list = { { x, 기다림, 발 높이? } } } — 높이는 서버와 같다(up 150 아래면 그 사람의 발 높이 · 하늘까지 솟는 것은 바닥)
function BossView:ownSpots(e)
	for _, b in self.list do
		local m = b.m
		local p = m.info.id == e.mob and m.def.story.patterns[e.pat or 0]
		if p and p.spots then
			for _, s in e.list or {} do
				self:addSpot(m, p, e.pat, s[1], if s[3] and p.spots.up < 150 then s[3] else m.info.y, s[2] or 0, nil, nil, nil, true)
			end
		end
	end
end

-- 그 방에서 되살아나 화면을 새로 그린 나에게 온, 보스가 놓아둔 것(서버 sim/gimNow.luau hazards — 2026-12-27 S870 사용자 "잔재 보스 지금 보라색 돌 … 다시 부활하면 안보인다는데?"):
--  e.spots 곧 터질 자리 · e.stays 박힌 채 남은 것 · e.waves 날아가는 물결 — 저마다 남은 시간(left)이 있어 그만큼 지난 모습부터 그린다
function BossView:resume(e)
	for _, b in self.list do
		local m = b.m
		if m.info.id ~= e.mob then
			continue
		end
		local who, P = m.sprite.who, m.def.story.patterns
		local had = table.clone(self.spots) -- (방이 열린 뒤 · 다시 받기 전에 이미 받은 자리는 겹쳐 놓지 않는다)
		for _, s in e.spots or {} do
			local p = P[s.pat]
			local dup = false
			for _, o in had do
				if o.m == m and o.pat == s.pat and math.abs(o.x - s.x) < 2 then
					dup = true
				end
			end
			if p and p.spots and not dup then
				self:addSpot(m, p, s.pat, s.x, s.y, 0, s.off, nil, nil, s.armed, s.left)
			end
		end
		for _, s in e.stays or {} do
			local p = P[s.pat]
			local clip = p and p.spots and p.spots.fx and m.sprite.char.clips[p.spots.fx]
			if clip then -- 떨어지는 장면은 지났다: 박힌 장부터 남은 만큼 머문다
				local at = p.spots.hold or 2
				self.fx.sprite(who, p.spots.fx, s.x, s.y, 1, { hold = { at, s.left }, delay = -(at / clip.fps + 0.001) })
			end
		end
		for _, w in e.waves or {} do
			local p = P[w.pat]
			local def = p and (p.wave or (p.roll and { speed = p.roll.speed, range = p.roll.range, w = 12, up = 18 }))
			if def then
				local gone = def.range - w.left -- 이미 간 거리
				BossFx.wave(self.fx, who, w.x - w.dir * gone, w.y, w.dir, def, if w.wait > 0 then -w.wait else gone / def.speed, self.lo, self.hi)
			end
		end
	end
end

function BossView:update(dt: number)
	if BossView.root and BossView.box and Stage.touchLike() ~= BossView.layoutTouch then -- 손가락 단추가 켜졌다 · 꺼졌다: 그 자리 · 폭으로 다시 짓는다
		local was = BossView.box
		BossView.init(BossView.root)
		was:Destroy()
	end
	local shown, shownPat = nil, ""
	local now = os.clock()
	for _, b in self.list do
		local m = b.m
		local pat = m.pat or 0
		local S = m.def.story
		local p = MobsView.patOf(m) -- 연속기 안에서는 예고 · 굳는 시간이 줄어든 것
		local y = m.info.y
		local top = m.sprite.char.fh -- 그림의 높이(뿔 · 깃발까지) — 느낌표를 그 위에 띄운다
		local who = m.sprite.who -- 패턴의 이펙트 그림은 그 보스의 동작 묶음에 있다
		if m.state == "tell" and p and (b.state ~= "tell" or b.pat ~= pat) then
			-- 예고가 시작됐다: 그 자리에(보스는 예고하는 동안 서 있다 — 연속기는 한 걸음 다가서며) 맞을 자리와 머리 위의 느낌표를 그린다 — 끊기면(묶임) 그리지 않는다
			--  도약 찍기: 내려앉을 자리는 겨눈 사람을 따라오고(m.aim), 날아가는 동안에도 보인다
			b.x = m.toX
			self.fx.add(p.tell + (if p.leap then p.leap.time else 0) + 0.5, function(ctx)
				if m.state == "tell" and m.pat == pat then
					BossFx.left = p.tell - (m.tNow or 0) + (if p.leap then p.leap.time else 0) -- (디버그 AI의 눈 — 터지기까지 남은 초 · 도약은 내려앉을 때)
					BossFx.tell(ctx, m.x, y, m.dir, p, math.clamp((m.tNow or 0) / p.tell, 0, 1), b.a, b.b, top, m.aim, S.mark, self.lo, self.hi, m.def.body[1] / 2)
					BossFx.left = nil
				elseif p.leap and m.state == "act" and m.pat == pat and (m.tNow or 0) < p.leap.time then
					BossFx.left = p.leap.time - (m.tNow or 0)
					BossFx.tell(ctx, b.leapX or m.x, y, b.leapDir or m.dir, p, 1, b.a, b.b, nil, m.aim, S.mark, self.lo, self.hi, m.def.body[1] / 2)
					BossFx.left = nil
				end
			end, { back = true })
			if p.spots then
				-- 표시된 자리들(불씨 뿌리기 · 봉화 불기둥): 지금 정해진다 — 예고가 끝나면(자리마다 더 기다린 뒤) 솟는다. 자리는 서버와 같은 식으로 센다
				local fromX, fromY = nil, nil
				if p.spots.aim ~= "grid" and S.mark == nil then -- (제 표시가 있는 보스는 불씨가 날아오지 않는다 — 그림자 사수의 조준경 · 타락한 부단장의 떨어지는 종이)
					fromX, fromY = m.toX - m.dir * 10, y - m.def.body[2] - 16 -- 등의 화로에서 불씨가 날아온다
				end
				-- perch(2026-12-02): 겨눈 사람이 선 발판의 높이(서버가 보낸 m.aimY) · follow = 터지기 follow초 전까지 그 사람을 따라간다(쇠사슬 간수의 등롱 불꽃)
				local perch = p.spots.aim == "perch"
				local base = m.aim or m.toX
				for _, sp in BossPat.spots(p, base, self.roomLo, self.roomHi, m.toX or m.x, m.dir) do -- (from · dir = 폭탄 깔기의 줄 — 보스의 자리와 보는 쪽)
					self:addSpot(m, p, pat, sp[1], if perch then (m.aimY or y) else y, sp[2], sp[1] - math.clamp(base, self.roomLo + p.spots.r, self.roomHi - p.spots.r), fromX, fromY)
				end
			end
		elseif (m.state == "act" or m.state == "dash") and p and b.state == "tell" then
			local x = m.toX
			if p.leap then
				-- 도약: 뛰어오른다 — 이펙트와 물결은 내려앉을 때
				BossFx.jump(self.fx, who, p, b.x or x, y)
				b.leapX, b.leapDir, b.leapPat = b.x or x, m.dir, pat
			else
				-- 친다: 그 순간의 이펙트(화면이 흔들린다) · 물결(화면이 조금 늦게 알았으면 그만큼 간 자리에서 시작한다)
				BossFx.strike(self.fx, who, p, x, y, m.dir, self.shake)
				self:sound(p.sfx)
				for _, spot in self.spots do
					if spot.m == m and spot.pat == pat then
						spot.armed = true -- 예고가 끝까지 갔다: 표시된 자리는 이제 보스가 무엇을 하든 제 때에 솟는다
					end
				end
				if p.wave then
					for _, w in BossPat.waves(p, m.dir) do
						BossFx.wave(self.fx, who, x + m.dir * p.wave.at, y, w[1], p.wave, (m.tNow or 0) - w[2], self.lo, self.hi)
					end
				end
			end
			b.trail, b.ghost = 0, 0
			b.dashP = if p.dash then p else nil -- 내달리기가 끝날 때(그때는 패턴이 이미 바뀌어 있다) 그 패턴의 그림으로 터진다
		elseif b.state == "dash" and m.state ~= "dash" and m.state ~= "gone" and m.state ~= "dead" then
			-- 내달리기가 끝났다(벽에 닿았다)
			BossFx.crash(self.fx, who, b.dashP, m.toX, y, m.dir, self.shake)
			self:sound(if b.dashP and b.dashP.dash and b.dashP.dash.sfx then b.dashP.dash.sfx else "boss_slam") -- 그 보스 · 그 돌진의 부딪는 소리(2026-12-14 S758 — 그 앞: 모든 보스가 boss_slam)
		elseif m.state == "roar" and b.state ~= "roar" then
			-- 체력 구간의 포효: 큰 고리와 긴 흔들림 — 가까이 있는 내 캐릭터는 밀려난다
			BossFx.roar(self.fx, who, S, m.toX, y, self.shake)
			self:sound(if S.phase and S.phase.sfx then S.phase.sfx else "boss_roar") -- 그 보스의 포효(S758)
			if self.hooks.push and S.phase then
				self.hooks.push(m.toX, S.phase.push)
			end
		end
		if b.leapPat and (m.state ~= "act" or m.pat ~= b.leapPat) then
			b.leapPat = nil -- 뛰어오른 것이 끊겼다(묶임)
		elseif b.leapPat and p and p.leap and (m.tNow or 0) >= p.leap.time then
			-- 도약: 내려앉았다 — 그 자리에서 친다
			b.leapPat = nil
			BossFx.strike(self.fx, who, p, m.toX, y, m.dir, self.shake)
			self:sound(p.sfx)
			if p.wave then
				for _, w in BossPat.waves(p, m.dir) do
					BossFx.wave(self.fx, who, m.toX + m.dir * p.wave.at, y, w[1], p.wave, (m.tNow or 0) - p.leap.time - w[2], self.lo, self.hi)
				end
			end
		end
		if m.state == "dash" then
			b.trail -= dt
			if b.trail <= 0 then
				local dp = if p and p.dash then p else b.dashP
				b.trail = (dp and dp.dash.trail and dp.dash.trail.every) or TRAIL
				BossFx.dashTrail(self.fx, who, dp, m.x, y, m.dir)
			end
			b.ghost -= dt
			if b.ghost <= 0 and self.effects then
				b.ghost = GHOST
				self.effects:ghost(m.def.sprite, "idle", 1, m.x, y, m.dir, PINK) -- 달리는 몸의 잔상(분홍)
			end
		end
		if (b.state ~= m.state or b.pat ~= pat) and BossView.box then
			-- 확인용: 지금 보스가 하는 것을 체력 바의 틀에 적어 둔다(PlayerGui.LuneStage.Holder.Ui.Hud.Boss의 속성 State · Pattern · Chain)
			if m.state ~= "gone" then
				BossView.box:SetAttribute("State", m.state)
				BossView.box:SetAttribute("Pattern", if p then p.id else "")
				BossView.box:SetAttribute("Chain", if S.patterns[m.chain or 0] then S.patterns[m.chain].id else "")
			end
		end
		if m.state == "dead" and b.state ~= "dead" and b.state ~= nil then
			self:sound(S.down or "boss_down") -- 쓰러졌다(그 보스의 소리 — S758)
		end
		b.state, b.pat = m.state, pat
		if m.state ~= "gone" and m.state ~= "dead" then
			shown = m
			-- 바 아래의 이름: 포효 = 그 이름 · 연속기 = 연속기의 이름 · 그 밖에는 패턴의 이름
			local chain = S.patterns[m.chain or 0]
			shownPat = if m.state == "roar" and S.phase then S.phase.name elseif p and (m.state == "tell" or m.state == "act" or m.state == "dash") then (if chain then chain.name else p.name) else ""
		end
	end
	-- 표시된 자리들: 때가 되면 솟는다. 예고하던 중에 끊기거나(묶임) 보스가 쓰러지면 사라진다(서버와 같다)
	for i = #self.spots, 1, -1 do
		local spot = self.spots[i]
		local m = spot.m
		local age = now - spot.at
		if m.state == "dead" or m.state == "gone" or (not spot.armed and not (m.state == "tell" and m.pat == spot.pat) and now >= (spot.grace or 0)) then
			spot.live = false
			table.remove(self.spots, i)
		elseif age >= spot.T then
			spot.live = false
			table.remove(self.spots, i)
			BossFx.blast(self.fx, spot.who, spot.x, spot.y or m.info.y, spot.def, self.shake) -- (perch = 겨눈 발판의 높이에서 — 2026-12-02)
			self:sound(spot.def.sfx)
		end
	end
	-- 보스의 곡: 보스가 나타나 있는 동안은 그 보스의 곡을(없으면 그 맵의 곡 그대로), 쓰러지거나 사라지면 맵의 곡으로 — 바뀔 때만 알린다(boot.luau가 튼다)
	local track = if shown then shown.def.story.music else nil
	if track ~= self.track then
		self.track = track
		if self.hooks.music then
			self.hooks.music(track)
		end
	end
	local box = BossView.box
	if not box then
		return
	end
	box.Visible = shown ~= nil
	-- 보스가 없는 방의 「손님」(2026-12-21 S829b — 산타 레이드의 산타: 공방 combat.js MOBS의 bar가 적힌 몬스터): 같은 자리에 이름 · 체력 줄만(틀 · 패턴 이름 없이 · 수 대신 %)
	local guest = nil
	if shown == nil and self.mobs then
		for _, m in self.mobs.mobs do
			if m.def and m.def.bar and m.state ~= "gone" and m.state ~= "dead" and m.info and (m.info.maxHp or 0) > 0 then
				guest = self.guest or {}
				self.guest = guest
				guest.name, guest.hp, guest.max = m.info.name or m.def.name, m.hp, m.info.maxHp
				break
			end
		end
	end
	if guest and guest.max and guest.max > 0 then
		box.Visible = true
		if BossView.shownName ~= guest.name then
			BossView.shownName = guest.name
			BossView.name:set(guest.name)
		end
		if BossView.frameKind ~= nil then
			BossView.setFrame(nil)
		end
		if BossView.shownMob ~= guest then
			BossView.shownMob = guest
			BossView.shownHp = nil
			BossView.barFx:reset()
		end
		if BossView.shownHp ~= guest.hp then
			BossView.shownHp = guest.hp
			BossView.barFx:set(math.max(0, guest.hp) / guest.max, math.max(0, guest.hp))
			BossView.hpText:set(string.format("%d%%", math.clamp(math.ceil(math.max(0, guest.hp) / guest.max * 100), 0, 100))) -- (체력 = 맞은 횟수라 수 대신 %)
		end
		if BossView.shownPat ~= "" then
			BossView.shownPat = ""
			BossView.pat:set("")
		end
	end
	if shown then
		-- 부위가 있는 보스(용암 거인 — 2026-11-04): 이름 옆에 지금 부위 · 바는 그 부위의 체력(남은 체력으로 페이즈를 안다 — 서버 sim/lavagim.luau의 partOf와 같은 셈)
		local barHp, barMax, nameText = shown.hp, shown.info.maxHp, shown.info.name
		local parts = shown.def.story.gimmick and shown.def.story.gimmick.parts
		if parts then
			local lo, hi, acc = 0, 1, 0
			for i = #parts, 1, -1 do
				local share = parts[i].share
				if shown.hp > shown.info.maxHp * acc then -- (아래 부위부터 — 남은 체력이 그 부위의 아래 끝보다 많으면 그 위 부위)
					lo, hi = acc, acc + share
					nameText = shown.info.name .. " · " .. parts[i].name
				end
				acc += share
			end
			barHp, barMax = math.max(0, shown.hp - shown.info.maxHp * lo), shown.info.maxHp * (hi - lo)
		end
		-- 쌍둥이 보스(2026-11-14 「쌍둥이 수문장」): 바 하나 = 둘의 체력의 합(쓰러진 쪽은 0 — 일어서면 다시 찬다)
		local SG = shown.def.story.gimmick
		if SG and SG.mod == "twin" then
			local hp, mx = 0, 0
			for _, b in self.list do
				if b.m.def == shown.def then
					mx += b.m.info.maxHp
					if b.m.state ~= "dead" and b.m.state ~= "gone" then
						hp += math.max(0, b.m.hp)
					end
				end
			end
			if mx > 0 then
				barHp, barMax = hp, mx
			end
		end
		if BossView.shownName ~= nameText then
			BossView.shownName = nameText
			BossView.name:set(nameText)
		end
		if BossView.frameKind ~= shown.def.sprite then
			BossView.setFrame(shown.def.sprite)
		end
		if BossView.shownMob ~= shown then
			BossView.shownMob = shown -- 다른 보스 · 다시 나타난 보스: 효과 없이 그대로 놓는다
			BossView.shownHp = nil
			BossView.barFx:reset()
		end
		if BossView.shownHp ~= barHp then
			BossView.shownHp = barHp -- (보통 보스는 shown.hp와 같다 — 쌍둥이 · 부위의 바는 그 셈의 값)
			BossView.barFx:set(math.max(0, barHp) / barMax, math.max(0, barHp))
			BossView.hpText:set(BossView.hpLabel(math.floor(barHp + 0.5), math.floor(barMax + 0.5), Layout.BOSS.w - Layout.BOSS.pad * 2, Ui.measure))
		end
		if self.note and self.note ~= "" then
			shownPat = self.note -- 보스의 기믹이 알리는 글(용암 거인의 「대분화까지 n초」 — lavaView가 쓴다)이 패턴의 이름보다 앞선다
		end
		if BossView.shownPat ~= shownPat then
			BossView.shownPat = shownPat
			BossView.pat:set(shownPat)
		end
		local wt = weekText()
		if BossView.week and BossView.shownWeek ~= wt then
			BossView.shownWeek = wt
			BossView.week:set(wt or "")
			local v = BossView.weekly
			if v and v.mode == "hard" then
				BossView.week:color(Color3.fromRGB(217, 48, 107)) -- 하드의 색(design/weekboss.js의 modes)
			else
				BossView.week:color(Color3.fromRGB(47, 127, 168))
			end
		end
		local left = BossView.livesLeft()
		-- 물약 제한(2026-11-07 — 용암 거인 한 레이드에 20개): 데스 카운트 뒤에 「 · 물약 17/20」(남은 수 / 처음 수 · 다 쓰면 빨강). 제한이 없는 보스는 데스 카운트만
		local pot = BossView.potionsLeft()
		local key = if left then ("%d/%s"):format(left, tostring(pot)) else nil
		if BossView.lives and BossView.shownLives ~= key then
			BossView.shownLives = key
			local W = require(ReplicatedStorage.shared.lune.sim.weekly).DATA
			local text = if left then (string.gsub(W.words.lives, "{n}", tostring(left))) else ""
			if left and pot then
				local cap = BossView.weekly and BossView.weekly.potionCap or pot
				text ..= " · " .. string.gsub(string.gsub(W.words.potions, "{n}", tostring(pot)), "{max}", tostring(cap))
			end
			BossView.lives:set(text)
			BossView.lives:color(if left and (left <= 1 or pot == 0) then C.red else C.dim)
		end
		-- 바인드 면역: 남은 초(올림)가 바뀔 때만 다시 쓴다
		local immLeft = math.ceil(shown.bindImm or 0)
		if BossView.imm and BossView.shownImm ~= immLeft then
			BossView.shownImm = immLeft
			local W = require(ReplicatedStorage.shared.lune.sim.weekly).DATA
			BossView.imm:set(if immLeft > 0 then (string.gsub(W.words.bindImm, "{t}", ("%d:%02d"):format(immLeft // 60, immLeft % 60))) else "")
		end
		BossView.barFx:step(dt)
	else
		BossView.shownMob = nil
	end
end

function BossView:destroy()
	table.clear(self.list)
	for _, spot in self.spots do
		spot.live = false
	end
	table.clear(self.spots)
	if BossView.box then
		BossView.box.Visible = false
	end
	BossView.shownHp, BossView.shownPat = nil, nil
end

return BossView
