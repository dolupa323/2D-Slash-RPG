-- 잠깐 떴다 사라지는 것들 — 피해 숫자 · 얻은 것 알림 · 화살 · 떨어진 물건 · 대쉬의 잔상과 속도선. 모두 맵 좌표(도트)에 놓여 카메라와 함께 움직인다.
--  대쉬의 잔상 · 속도선은 공방 「횡스크롤 시험」 탭의 것 그대로다(값은 data/combat.generated.luau의 fx — dino-workshop/js/lune/fx.js의 DASHFX).
--   사용자 2026-10-07: "대쉬 이펙트가 바뀐거같은데" — 게임에는 이 효과가 없었다. 시험 탭과 같게 넣었다.
--  피해 숫자 · 화살 · 떨어진 것은 게임 세계의 그림(굵은 도트)이고, 알림 글(「+12」 · 「레벨 업!」)은 글씨의 층(화면 틀의 고운 격자 — overlay.luau)에 테두리 두른 작은 글씨로 뜬다.
--  피해 숫자는 공방 「횡스크롤 시험」 탭과 똑같이 뜬다(ui/kit.luau의 dmg — 3x5 점 숫자 · 0.7초 · 16도트 떠오름), 그 밖의 글은 작은 글씨(갈무리9)로 그린다.
--  떨어진 달돈 · 달가루는 작은 그림(8x8), 장비는 그 장비의 아이콘 그대로 떨어진다.
--  1차의 사출기 · 장치(shared/lune/sim/kit.luau)가 보이는 것도 여기서 그린다 — 작은 네모 몇 개로 찍은 점 그림(직업 색)이다:
--   따로 나가는 타(proc): 달빛 도끼가 머리 위에서 떨어진다 · 표창 · 도깨비불 · 수정 조각 · 불티가 날아간다 · 달아오름의 불꽃이 솟는다 · 수정이 번쩍인다
--   달 수정(무니) · 졸개 머리 위의 표식(리븐) · 몸 둘레를 도는 영혼(리퍼) · 머리 위의 힘 모으기 단계(액시온)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local COMBAT = require(ReplicatedStorage.shared.lune.data["combat.generated"])
local CLASSES = require(ReplicatedStorage.shared.lune.data["classes.generated"])
local pixelText = require(script.Parent.Parent.modules.ui.pixelText)
local Sprite = require(script.Parent.sprite)
local Kit = require(script.Parent.ui.kit)
local Ui = require(script.Parent.ui.ui)
local Overlay = require(script.Parent.overlay)
local ItemCell = require(script.Parent.ui.itemCell)
local Bag = require(ReplicatedStorage.shared.lune.sim.bag)
local ViewOpts = require(script.Parent.viewOpts) -- 피해 숫자 모양(dnum — 2026-12-29 S906)
local Lines = require(ReplicatedStorage.shared.lune.sim.lines) -- 피해 숫자가 사는 초 · 오르는 점(Lines.NUM)

local C = Kit.COLOR -- 피해 숫자의 색
local U = Ui.COLOR -- 글의 색

local Effects = {}
Effects.__index = Effects
Effects.WHITE, Effects.MINT, Effects.PINK, Effects.GOLD = U.text, U.accent, U.pink, U.gold
-- 피해 숫자의 색(시험 탭 그대로): 보통 = 흰색 · 센 타격 = 때린 사람 직업의 밝은 색(민트 · 분홍) · 사라지기 직전 = 흐린 청회색.
--  내가 받은 피해만 붉게 한다(시험 탭에는 없는 것 — 시험 탭의 캐릭터는 맞지 않는다)
Effects.DEAL, Effects.HURT, Effects.FADE = C.dmg, U.red, C.dmgFade
Effects.BIG = { mint = C.dmgBig, pink = C.dmgBigPink }
local NUM_JITTER = 4 -- dino-workshop/js/lune/fx.js의 num과 같은 값(솟는 점 · 초는 sim/lines.luau — 숫자 줄의 자리가 같은 값으로 센다)
-- 사는 초(0.7) · 다 오르는 점(16) · 흐린 색이 되는 몫(0.8)은 sim/lines.luau의 Lines.NUM에 — 피해 숫자의 자리(Lines.placeAt)가 떠 있는 숫자들의 높이를 같은 값으로 센다(2026-12-15 S775)
local NUM = Lines.NUM
-- 솟는 숫자(설정 「피해 숫자 모양」의 둘째 — 2026-12-29 S906 · S907): 흰 숫자의 색 · 비쳐 사라지는 단계의 수(장마다 그림을 다시 적지 않게)
Effects.BOLD_WHITE = Color3.fromRGB(242, 248, 251)
local CLEAR_STEPS = 5
local NUM_SIDE = 6 -- 옆줄의 숫자(side)가 가운데의 숫자와 떨어지는 점(가운데의 숫자는 한 자리 더 길고 NUM_JITTER만큼 흔들린다)
local GHOST, STREAK = COMBAT.fx.dash.ghost, COMBAT.fx.dash.streak
local SHADE = Color3.fromRGB(46, 10, 41) -- 「흰 가면의 밤짐승」의 그림자 색(그 그림의 가장 어두운 점 #2e0a29)
-- 직업 색(mint · pink): n = 직업 색 · l = 밝은 색
Effects.TONE = {}
for name, t in COMBAT.fx.tones do
	Effects.TONE[name] = { n = Color3.fromRGB(t.n[1], t.n[2], t.n[3]), l = Color3.fromRGB(t.l[1], t.l[2], t.l[3]) }
	if Effects.BIG[name] == nil then
		Effects.BIG[name] = Effects.TONE[name].l -- 새 직업 색(fire — 2026-11-30 살라맨더 분홍 → 불색): 크리티컬 숫자 = 그 색의 밝은 색(전에는 mint · pink만 있어 색이 없었다)
	end
end

-- 대쉬(직업 대쉬 · 탄 채 대쉬)의 잔상 · 속도선의 색: 따로 적힌 직업(아르테 = 검은 그림자 — 2026-12-25 S855)은 그 색, 아니면 직업 색
function Effects.dashTone(who: string): string
	local c = CLASSES.classes[who]
	return c.dash or c.tone
end

-- layer = 게임 세계의 맨 위 층 · textLayer = 글씨의 층(화면 틀 — overlay) · heroLayer = 캐릭터들의 층(잔상은 캐릭터 뒤에 깔린다)
function Effects.new(layer: Frame, textLayer: Frame, heroLayer: Frame?)
	local self = setmetatable({}, Effects)
	self.layer = layer
	self.textLayer = textLayer
	self.heroLayer = heroLayer or layer
	self.ghosts = {} -- 잔상
	self.lines = {} -- 속도선
	self.floats = {} -- 떠오르는 글씨 · 숫자
	self.shots = {} -- [번호] = 화살
	self.drops = {} -- [번호] = 떨어진 것
	self.sprites = {} -- 잠깐 틀고 사라지는 그림(기술의 광선 등)
	self.puffs = {} -- 2단 점프의 흩어지는 점
	return self
end

-- 같은 자리에 겹치지 않게 조금씩 어긋나게 올린다(h = 게임의 도트)
function Effects:_push(item, h: number)
	for _, other in self.floats do
		if math.abs(other.x - item.x) < 60 and other.t < 0.25 then
			item.y -= h
		end
	end
	table.insert(self.floats, item)
end

-- (x, y) 위로 떠오르는 글씨
function Effects:float(text: string, x: number, y: number, color: Color3, life: number?)
	local label = pixelText.new(self.textLayer, { Text = text, Font = "small_o", Color = color, Align = "center" })
	label.Frame.ZIndex = 10
	self:_push({ frame = label.Frame, text = true, width = label.Width, x = x, y = y, t = 0, life = life or 0.7 }, 6)
end

-- 떠 있는 글 · 숫자가 많은가(남의 피해 숫자를 건너뛸 때 본다 — 2026-11-19 오래 켜 둘 때의 조사: 숫자 하나가 자리마다 틀 하나 + 그림 둘이고 0.7초 뒤 지운다.
--  여덟이 찬 채널에서 광역기가 겹치면 1초에 수천 개를 만들고 지웠다 · 내 숫자는 줄이지 않는다) [40은 제가 정한 것]
Effects.OTHERS_CAP = 40
function Effects:crowded(): boolean
	return #self.floats >= Effects.OTHERS_CAP
end

-- 피해 숫자. (x, y) = 숫자들의 가운데 · 윗줄이 처음 뜨는 자리. big = 센 타격(처음 잠깐 두 점 더 높이 뜬다 — 적의 숫자 줄(key)에 쌓인 숫자는 솟지 않는다 · 2026-12-15 S776)
--  key가 없으면(내가 받은 피해 · 알림 숫자) 시험 탭처럼 좌우로 조금씩 흩어져 뜬다.
--  skin = 때린 사람의 데미지 스킨(UI 키트의 숫자판 이름 — 2026-10-29 · 없으면 보통의 흰 숫자 · 크리티컬 = big)
-- side = 1 · -1: 가운데의 숫자를 가리지 않게 그 옆의 줄에 띄운다(그림자 분신의 피해 — 2026-12-12 S733 · 지금은 부르는 곳이 없다)
-- key = 적이 맞은 피해 숫자의 줄(그 적 — client/lune/hitLink.luau) · dir = 때린 쪽의 반대(1 · -1): y = 그 적의 머리 위 첫 자리 —
--  메이플처럼 그 적의 줄의 마지막 숫자 바로 위에 붙여 쌓는다 · 좌우로 흔들지 않는다 · 다음 공격(마지막 숫자가 뜬 지 0.25초 뒤)이면 머리 위 첫 자리부터 새 줄 ·
--  모여 있는 다른 적의 줄과 겹치면 줄째 옆으로(sim/lines.luau Lines.stack — 2026-12-15 S776 사용자 "메이플처럼 깨끗하게나가야지").
--  그 전(S775): 화면의 모든 숫자를 피해 숫자마다 가장 낮은 빈자리를 따로 골라 차례가 뒤섞였다(Lines.placeAt — 뺐다)
function Effects:number(value: number, x: number, y: number, color: Color3, big: boolean?, skin: string?, side: number?, key: any?, dir: number?)
	self.numPool = self.numPool or {} -- 쉬는 숫자 틀(이 층에 붙은 채 숨어 있다 — 층을 치울 때 같이 지운다)
	local bold = ViewOpts.dnum == 1 -- 「솟는 숫자」(sim/lines.luau Lines.POP — 2026-12-29 S907)
	if bold and color == Effects.DEAL then
		color = Effects.BOLD_WHITE
	end
	local num = Kit.dmgTake(self.layer, tostring(math.max(0, math.floor(value + 0.5))), color, skin, big, self.numPool, bold) -- (쉬는 틀을 돌려 쓴다 — ui/kit.luau · 2026-11-19)
	num.frame.ZIndex = 11
	local fx, fy, col = if side then x + side * (num.width * 1.15 + NUM_SIDE) else x + (if bold then 0 else (math.random() - 0.5) * NUM_JITTER * 2), y, nil
	if bold then -- 뜨는 자리 = 머리 바로 위(언제나 같은 자리) · 먼저 뜬 숫자는 위로 밀려 올라간다
		y -= if key ~= nil then Lines.POP.up else Lines.POP.upSelf
		fy = y
		key = if key ~= nil then key else self -- (내가 맞은 숫자 · 알림 숫자도 한 줄)
		self.pops = self.pops or setmetatable({}, { __mode = "k" }) -- 몬스터마다의 떠 있는 숫자들(뜬 차례)
		fx = Lines.popX(self.pops, key, x, num.width, num.height, y, dir)
	elseif key ~= nil then
		self.cols = self.cols or setmetatable({}, { __mode = "k" }) -- 적마다의 숫자 줄(적이 사라지면 같이 잊는다)
		local digits = #tostring(math.max(0, math.floor(value + 0.5)))
		fx, fy, col = Lines.stack(self.cols, key, x, num.width, num.height, y, dir, math.ceil(num.width / (digits + 1))) -- (마지막 = 숫자 한 자리쯤의 폭)
	end
	local rec = {
		frame = num.frame,
		num = num,
		big = big == true,
		faded = false,
		width = num.width - 2, -- 테두리를 뺀 숫자의 폭(가운데를 맞출 때 쓴다)
		x = fx,
		y = fy,
		t = 0,
		life = if bold then Lines.POP.life else NUM.life,
		home = x, -- (솟는 숫자: 그 몬스터의 가운데 — 옮겨 가면 새 줄)
		bold = bold,
		col = col ~= nil, -- 적의 숫자 줄에 쌓인 숫자: 일정한 빠르기로 오른다(Lines.rise)
	}
	table.insert(self.floats, rec)
	if bold then
		rec.w, rec.h = num.width, num.height
		local rows = self.pops[key]
		if not rows then
			rows = {}
			self.pops[key] = rows
		end
		table.insert(rows, rec)
	end
	if col then
		Lines.push(col, rec, num.width, num.height)
	end
end

-- 그 적(key)에 그 사람(by)의 줄 n개가 뜰 때까지의 초(지금부터) — 하나씩 · 한 타의 줄(per)마다 한 묶음(타다다 · 타다다)(sim/lines.luau Lines.schedule — 2026-12-15 S776)
function Effects:queue(key: any, by: any, n: number, per: number?): { number }
	self.numQ = self.numQ or setmetatable({}, { __mode = "k" })
	local qs = self.numQ[key]
	if not qs then
		qs = {}
		self.numQ[key] = qs
	end
	local q = qs[by]
	if not q then
		q = {}
		qs[by] = q
	end
	local now = os.clock()
	local at = Lines.schedule(q, now, n, per)
	for i, t in at do
		at[i] = t - now
	end
	return at
end

-- 캐릭터 판의 동작 하나를 (x, y)에 한 번 튼다(화염 광선처럼 기술에 딸린 그림)
function Effects:addSprite(who: string, clip: string, x: number, y: number, dir: number, life: number, fps: number)
	local sprite = Sprite.new(self.layer, who, 6)
	table.insert(self.sprites, { sprite = sprite, clip = clip, x = x, y = y, dir = dir, t = 0, life = life, fps = fps })
end

-- 캐릭터 판의 동작 하나를 그 동작의 빠르기로 튼다(보스 패턴의 이펙트 그림 — shared/lune/bossfx.luau). 공방 시험 탭의 fx.sprite와 같은 셈
--  opts: delay 늦게(음수면 그만큼 이미 흐른 데서) · back 몸들의 뒤(캐릭터들의 층 맨 아래) · loop 돌려 트는 시간(초 — 없으면 한 번 튼다) · vx 가는 빠르기(점/초) · drop · dropT 처음에 위에서 내려오는 점 · 초
--        lo · hi 그 밖에서는 보이지 않는다(방의 벽) · fade 끝에서 사라지는 몫(0~1)
--        alpha 비치는 정도(0~1 — 없으면 또렷하다 · 2026-11-30 살라맨더 염왕권의 연한 용 머리: 사용자 "훨씬 용머리가 연하게 출력되고")
--        hold = { 장(0부터), 초 } 그 장에 그만큼 머문 뒤 이어서 튼다(2026-11-14 잠든 첫 용의 박힌 수정 — 6초 남았다 부서진다)
--        follow = x · y를 가진 것(그 영웅의 actor) — 장마다 그 자리를 따라간다(2026-12-10 레벨 업 · 공방 fx.sprite의 follow와 같다)
--        seq = loop일 때 되풀이하는 장(0부터 — 2026-12-20 S812 검은 발톱의 눈사태: 판정 높이만큼 큰 장만 · 공방 fx.sprite의 seq와 같다)
function Effects:play(who: string, clip: string, x: number, y: number, dir: number, opts)
	opts = opts or {}
	if not Sprite.has(who) then
		return -- 그 그림판이 없다(아직 싣지 않았거나 뺀 이펙트 — 2026-11-20: 전에는 여기서 오류가 났다)
	end
	local sprite = Sprite.new(if opts.back then self.heroLayer else self.layer, who, if opts.back then 0 else 6)
	local c = sprite.char.clips[clip]
	if not c then
		sprite:destroy() -- 그 그림이 없다(아직 싣지 않은 이펙트)
		return
	end
	sprite.label.Name = "BossFx"
	local rec = {
		sprite = sprite,
		clip = clip,
		x = x,
		y = y,
		dir = dir,
		t = -(opts.delay or 0),
		life = opts.loop or (#c.frames / c.fps + (if opts.hold then opts.hold[2] else 0)),
		hold = opts.hold,
		fps = c.fps,
		loop = opts.loop ~= nil,
		vx = opts.vx or 0,
		drop = opts.drop or 0, -- 처음 dropT초 동안 drop점 위에서 내려온다(쇠뇌 높이에서 무릎 높이로 내리꽂히는 화살 — 2026-10-27)
		dropT = opts.dropT or 0,
		lo = opts.lo,
		hi = opts.hi,
		fade = opts.fade or 0,
		alpha = opts.alpha,
		follow = opts.follow,
		seq = if opts.seq and #opts.seq > 0 then opts.seq else nil,
	}
	if opts.alpha then
		sprite.label.ImageTransparency = 1 - opts.alpha
	end
	table.insert(self.sprites, rec)
	return rec -- (일찍 끝내려면 rec.t = rec.life — 2026-10-28 불씨 도둑 두목의 바닥 불씨: 주우면 사라진다)
end

-- 잔상: 그 캐릭터의 그 장을 한 색 실루엣으로 남긴다. 처음의 불투명도에서 곧게 옅어져 사라진다(시험 탭의 ghost)
function Effects:ghost(who: string, clip: string, frame: number, x: number, y: number, dir: number, color: Color3, scale: number?, life: number?, alpha: number?)
	alpha = (alpha or GHOST.alpha) * (self.ghostK or 1) -- (ghostK = 흐리게 보기로 한 다른 사람의 잔상 — 2026-12-29 S885)
	local sprite = Sprite.new(self.heroLayer, who, 0, true)
	sprite.label.Name = "Ghost"
	sprite.label.ImageColor3 = color
	sprite.label.ImageTransparency = 1 - (alpha or GHOST.alpha)
	sprite:set(clip, frame, x, y, dir, scale) -- scale = 탄 영웅의 크기 · life · alpha = 탄 채 대쉬의 잔상(아래 rideTrail — 없으면 직업 대쉬의 것)
	table.insert(self.ghosts, { sprite = sprite, t = 0, life = life or GHOST.life, alpha = alpha or GHOST.alpha })
end

-- 대쉬를 하는 동안 every초마다 잔상을 남긴다. o = 그 사람의 상태(o.ghostT에 시간을 쌓는다). 남겼으면 true
function Effects:trail(o, dt: number, who: string, clip: string, frame: number, x: number, y: number, dir: number, tone: string): boolean
	o.ghostT = (o.ghostT or 0) + dt
	if o.ghostT <= GHOST.every then
		return false
	end
	o.ghostT = 0
	self:ghost(who, clip, frame, x, y, dir, Effects.TONE[tone].n)
	return true
end

-- 탄 채 대쉬의 잔상(2026-11-03 사용자 "탈것대쉬는 이펙트가 샤샤샥처럼 그 탈것의 그림자가 연속적으로 나오는 형태로"): d = 그 탈것의 dash(ride.generated — every초마다 ·
--  life초 동안 alpha에서 옅어진다) — 그 순간의 탈것(mount의 clip · f 장 — 발밑 x, y)과 그 위에 탄 영웅(서기 hf 장 — 안장 자리 rx, ry · 크기 rs)을 직업 색 한 색으로 남긴다.
--  직업 대쉬의 잔상(0.035초마다)보다 성기게 — 탈것이 커서 촘촘하면 한 덩어리로 번진다. o = 그 사람의 상태(o.ghostT) · 탈것이 먼저(뒤) · 영웅이 그 앞
function Effects:rideTrail(o, dt: number, d, mount: string, clip: string, f: number, x: number, y: number, who: string, hf: number, rx: number, ry: number, rs: number?, dir: number, tone: string)
	o.ghostT = (o.ghostT or 0) + dt
	if o.ghostT <= d.every then
		return
	end
	o.ghostT = 0
	local color = Effects.TONE[tone].n
	self:ghost(mount, clip, f, x, y, dir, color, nil, d.life, d.alpha)
	self:ghost(who, "idle", hf, rx, ry, dir, color, rs, d.life, d.alpha)
end

-- 그림자 대시(2027-01-01 S942 「흰 가면의 밤짐승」 — ride.generated의 shade): 직업 색의 잔상 대신, 떠난 자리에 그림자 허물(탈것의 husk 동작)과 탄 영웅의 그림자가 남아 흩어진다.
--  o = 그 사람의 상태(한 번의 대시에 한 번만 — o.shadeAt) · at = 그 대시를 시작한 때(rideView의 dashAt)
function Effects:rideShade(o, at: number, mount: string, x: number, y: number, who: string, hf: number, rx: number, ry: number, rs: number?, dir: number)
	if o.shadeAt == at then
		return
	end
	o.shadeAt = at
	local k = self.ghostK or 1 -- (흐리게 보기로 한 다른 사람)
	self:play(mount, "husk", x, y, dir, { back = true, alpha = if k < 1 then k else nil })
	self:ghost(who, "idle", hf, rx, ry, dir, SHADE, rs, 0.3, 0.95)
end

-- 속도선: 대쉬를 시작할 때 한 번. (x, y) = 발밑 · speed = 대쉬의 속도(점/초 — 빠를수록 줄이 많고 길다) · tone = 직업 색의 이름(시험 탭의 streaks)
function Effects:streaks(x: number, y: number, speed: number, dir: number, tone: string)
	local n = math.floor(STREAK.base + speed / STREAK.perSpeed + 0.5)
	local len = STREAK.len + speed / STREAK.lenPerSpeed
	for _ = 1, n do
		local frame = Kit.box(self.layer, 0, 0, 1, 1, Effects.TONE[tone].l)
		frame.Name = "Streak"
		frame.ZIndex = 5
		frame.Visible = false
		table.insert(self.lines, {
			frame = frame,
			x = x + (math.random() - 0.5) * STREAK.w,
			y = y - STREAK.up - math.random() * STREAK.h,
			len = len * (0.5 + math.random()),
			life = STREAK.life * (0.6 + math.random() * 0.6),
			t = -math.random() * STREAK.delay, -- 제각기 조금씩 늦게 뜬다
			dir = dir,
			tone = Effects.TONE[tone],
			late = false,
		})
	end
end

-- 2단 점프: 발밑에서 좌우로 흩어지며 가라앉는 밝은 점 여섯(0.3초) — 공중에서 발을 구른 자리가 보인다
local HOP = { n = 6, life = 0.3, speed = 34, drop = 14, color = Color3.fromRGB(238, 246, 246) }
function Effects:hop(x: number, y: number)
	for i = 1, HOP.n do
		local frame = Kit.box(self.layer, 0, 0, if i <= 2 then 2 else 1, 1, HOP.color)
		frame.Name = "Hop"
		frame.ZIndex = 5
		local side = if i % 2 == 0 then 1 else -1
		table.insert(self.puffs, { frame = frame, x = x + side * 2, y = y - 1, vx = side * HOP.speed * (0.35 + 0.22 * math.ceil(i / 2)), t = 0 })
	end
end

-- 마을 눈싸움(2026-11-28 — shared sim/snowball.luau): 눈덩이 = 흰 3x3(아래 한 줄은 옅은 하늘빛 그늘) · 손 (x, y)에서 포물선(Snow.at) · life초 뒤 · 맞으면(snowEnd) 사라진다.
--  눈가루 = 맞은 자리에서 흰 점 여덟이 위 · 옆으로 튀었다가 떨어진다(0.45초)
local SNOW = { white = Color3.fromRGB(248, 252, 255), shade = Color3.fromRGB(176, 206, 236), n = 8, life = 0.45, speed = 46, up = 60, grav = 260 }
function Effects:snowball(x: number, y: number, dir: number, owner: any)
	self.snows = self.snows or {}
	local f = Kit.box(self.layer, 0, 0, 3, 3, SNOW.white)
	f.Name = "Snowball"
	f.ZIndex = 9
	Kit.box(f, 0, 2, 3, 1, SNOW.shade).ZIndex = 9
	table.insert(self.snows, { frame = f, x = x, y = y, dir = dir, t = 0, owner = owner })
end
-- 그 사람이 던진 눈덩이 가운데 (x, y)에 가장 가까운 것을 거둔다(맞았다)
function Effects:snowEnd(owner: any, x: number, y: number)
	local Snow = require(ReplicatedStorage.shared.lune.sim.snowball)
	local best, bi = math.huge, nil
	for i, s in self.snows or {} do
		if s.owner == owner then
			local bx, by = Snow.at(s.x, s.y, s.dir, s.t)
			local d = math.abs(bx - x) + math.abs(by - y)
			if d < best then
				best, bi = d, i
			end
		end
	end
	if bi and best < 80 then
		self.snows[bi].frame:Destroy()
		table.remove(self.snows, bi)
	end
end
function Effects:splat(x: number, y: number)
	self.splats = self.splats or {}
	for i = 1, SNOW.n do
		local frame = Kit.box(self.layer, 0, 0, if i <= 3 then 2 else 1, if i <= 3 then 2 else 1, if i % 3 == 0 then SNOW.shade else SNOW.white)
		frame.Name = "Splat"
		frame.ZIndex = 9
		local a = (i - 1) / SNOW.n * math.pi * 2
		table.insert(self.splats, { frame = frame, x = x, y = y, vx = math.cos(a) * SNOW.speed, vy = -SNOW.up * (0.5 + 0.5 * math.abs(math.sin(a))), t = 0 })
	end
end

-- 화살. 쏜 졸개의 종류(s.kind)에 제 날아가는 그림(shot)이 있으면 그 그림이 날아간다(빈 투구의 덩어리) — 없으면 흰 줄(궁병의 화살)
function Effects:addShot(s, now: number)
	local def = s.kind and COMBAT.mobs[s.kind]
	if def and def.atk.shot and def.atk.shot.clip then
		local sprite = Sprite.new(self.layer, def.sprite, 8)
		self.shots[s.id] = { sprite = sprite, clip = def.atk.shot.clip, x = s.x, y = s.y, dir = s.dir, speed = s.speed, born = now, range = s.range }
		return
	end
	if def and def.atk.shot and def.atk.shot.ball then
		-- 둥근 눈덩이(산타 레이드의 산타 — 2026-12-21 S829b · 공방 combat.js의 shot.ball): 마을 눈싸움의 눈덩이와 같은 모양을 조금 크게(4점 · 밑에 그늘 한 줄)
		local ball = Kit.box(self.layer, 0, 0, 4, 4, SNOW.white)
		ball.Name = "SnowShot"
		ball.ZIndex = 8
		Kit.box(ball, 0, 3, 4, 1, SNOW.shade).ZIndex = 8
		self.shots[s.id] = { frame = ball, ox = 2, oy = 2, x = s.x, y = s.y, dir = s.dir, speed = s.speed, born = now, range = s.range }
		return
	end
	local frame = Kit.box(self.layer, 0, 0, 7, 1, C.white)
	frame.Name = "Arrow"
	frame.ZIndex = 8
	self.shots[s.id] = { frame = frame, x = s.x, y = s.y, dir = s.dir, speed = s.speed, born = now, range = s.range }
end

function Effects:endShot(id: number)
	local s = self.shots[id]
	if s then
		if s.sprite then
			s.sprite:destroy()
		else
			s.frame:Destroy()
		end
		self.shots[id] = nil
	end
end

-- 몬스터의 마법(몸 동작과 따로 뜨는 그림): 그 종류의 마법 그림(cast)을 (x, y)에서 한 번 튼다 — 사람들의 앞에 그린다(맞는 것은 서버가 예고 뒤에 알린다)
function Effects:addMobCast(kind: string, x: number, y: number, dir: number?)
	local def = COMBAT.mobs[kind]
	local cast = def and def.atk.cast
	if not cast then
		return
	end
	local sprite = Sprite.new(self.layer, def.sprite, 7)
	local clip = sprite.char.clips[cast.clip]
	-- 앞으로 뻗는 마법(front — 등불 해파리의 번개 줄기)은 쓴 몬스터가 보던 쪽으로 뒤집어 그린다. 나머지(발밑 · 몸)는 뒤집지 않는다
	table.insert(self.sprites, { sprite = sprite, clip = cast.clip, x = x, y = y, dir = if cast.place == "front" then dir or 1 else 1, t = 0, life = cast.life, fps = clip.fps })
end

-- 떨어진 것: 달돈 · 달가루 = 작은 그림 · 장비 = 그 장비의 아이콘(성능 단이 보통이 아니면 귀퉁이에 세모)
--  땅에 놓이는 크기: 가방의 그림(18점)을 그대로 놓으면 캐릭터(키 17점)만 하다 — DROP_SCALE배로 줄여 놓는다(18 → 11점쯤).
--   사용자 2026-10-11: "드랍되는 아이템들 크기가 너무 큽니다. 다들 평균적으로". 달돈 · 달가루는 처음부터 8점으로 그린 그림을 그대로 쓴다(줄이면 뭉개진다)
Effects.DROP_SCALE = 0.6
Effects.COIN = { frames = 4, fps = 7, scale = 0.45 } -- 떨어진 달돈이 도는 그림의 장 수 · 빠르기(1초에 몇 장 — 한 바퀴에 0.57초)
function Effects:addDrop(d)
	local frame, w, h
	if d.kind == "gear" or d.kind == "quest" or d.kind == "goods" or d.kind == "ride" then -- (ride = 보스의 탈것 — S910)
		w, h = Kit.ICON, Kit.ICON
		frame = Kit.group(self.layer, 0, 0, w, h)
		if d.kind == "gear" then
			Kit.icon(frame, ItemCell.icon(d.item), 0, 0)
			local tier = ItemCell.tier(d.item)
			if tier then
				Kit.part(frame, tier, 0, 0)
			end
		else
			-- 퀘스트의 물건 · 재료 · 물약 같은 가방의 아이템: 그 물건의 그림(공방의 그림 이름 — quests.generated · items.generated의 icon)
			Kit.icon(frame, d.icon, 0, 0)
		end
		local scale = Instance.new("UIScale")
		scale.Scale = Effects.DROP_SCALE
		scale.Parent = frame
		w, h = w * Effects.DROP_SCALE, h * Effects.DROP_SCALE
	else
		-- 달돈 = 도는 주화(부품 dropCoin1~4 — Codex의 그림을 칸 그대로 옮긴 것: 테두리 · 초승달 각인 · 빛) · 달가루 = 8x8 수정(부품 dropDust). 공방 tools/build_lune_coin.mjs · build_lune_ui.mjs.
		--  달돈이 지나온 길: 손으로 찍은 어두운 금색 8x8("돈처럼 안보이고 무슨 똥같이보입니다" — 2026-10-07) → 가방의 그림 18x18("돈너무 이미지 크기가 크게나온다") → 그것을 줄인 12x12("달돈 생긴거 너무 못생겼음" — 2026-10-11: 줄이며 뭉개졌다)
		--  → 손으로 찍은 밝은 민무늬 8x8("전혀 돈 같지 않고 그냥 노랑 동그란 과자같은데" — 같은 날: 테두리도 각인도 없었다) → Codex가 그린 주화를 손대지 않고 그대로. 달돈은 내가 손으로 그리지 않는다
		frame = Kit.part(self.layer, if d.kind == "dust" then "dropDust" else "dropCoin1", 0, 0)
		w, h = frame.Size.X.Offset, frame.Size.Y.Offset
		if d.kind ~= "dust" then
			-- 주화의 그림은 가로 19 · 세로 21점으로 그려져 있다(Codex의 칸 그대로 — 테두리와 초승달 각인이 들어가려면 그만한 칸이 든다). 땅에는 COIN.scale배로 놓는다(세로 9.5점쯤 — 캐릭터 키의 절반 남짓).
			--  화면의 점은 게임 세계의 도트보다 곱절 넘게 잘아서(세계 배율 3 이상) 줄여 놓아도 그림의 칸이 빠지지 않는다
			local scale = Instance.new("UIScale")
			scale.Scale = Effects.COIN.scale
			scale.Parent = frame
			w, h = w * Effects.COIN.scale, h * Effects.COIN.scale
		end
	end
	frame.Name = "Drop" .. d.id
	frame.ZIndex = 7
	-- 보상의 방의 상자에서 튀어나온다(2026-10-28 — 서버가 fromX · fromY · delay · popT를 붙인다): delay초 뒤 from에서 (x, y)로 포물선을 그리며 떨어진다 · 그 전에는 보이지 않는다
	local pop = if typeof(d.fromX) == "number" and typeof(d.fromY) == "number" then { x0 = d.fromX, y0 = d.fromY, delay = d.delay or 0, dur = d.popT or 0.7, t = 0 } else nil
	if pop then
		frame.Visible = false
	end
	-- 달돈은 빙글 돈다(spin — 부품 dropCoin1~4를 차례로: 앞 → 비스듬히 → 옆 → 비스듬히). 주화라는 것이 한눈에 보인다
	-- born = 땅에 놓인 때(화면의 시계 state.now — 튀어나오는 것은 다 떨어진 뒤): 빨아들이는 펫은 그만큼(ride.js suck.wait) 지난 것만 줍는다(2026-11-10 사용자 "성능좋은 희귀 펫들 빨아들이는게 그냥 아이템 나오자마자 띡띡 없어져서 체감 자체가 안되잖아 드롭이 되면 기다렸다가 먹는다는 느낌이 있어야지 피드백적으로")
	local born = (self.now or 0) + (if pop then pop.delay + pop.dur else 0.35)
	self.drops[d.id] = { frame = frame, x = d.x, y = d.y, w = w, h = h, amount = d.amount, kind = d.kind, item = d.item, name = d.name, phase = d.id * 0.7, pop = pop, nopet = d.nopet == true, born = born, spin = d.kind ~= "dust" and d.kind ~= "gear" and d.kind ~= "quest" and d.kind ~= "goods" }
	-- 주인(2026-11-19 — sim/room.luau의 Room.dropView가 붙인다): owner = 떨군 사람 · who = 같이 주울 수 있는 사람들(파티 · 보상의 방) · lock = "only"(그 사람만) · "party"(who만) ·
	--  ownLeft = 주인만 줍는 남은 시간(초) → freeAt = 그때(화면의 시계)부터는 누구나
	local rec = self.drops[d.id]
	rec.owner, rec.who, rec.lock = d.owner, d.who, d.lock
	rec.goods, rec.share = d.goods, d.share -- (아래 Effects.fits — 가방에 들어가는가)
	rec.freeAt = (self.now or 0) + (if typeof(d.ownLeft) == "number" then d.ownLeft else 0)
	-- 드문 것(2026-12-04 사용자 "확률낮은 아이템 나올때 이펙트 화려하게 나와야하고" → 후보판에서 "2번" = pixelfx holy/holy-pillar · 금빛 · 그림 pfx_rare_drop):
	--  보스 상자에서 확률로 나온 장신구 · 쿠폰(서버 sim/weekly.luau Weekly.isRare가 rare를 붙인다)이 땅에 닿는 자리에서 「성스러운 기둥」을 한 번(상자에서 튀어나오면 다 떨어진 뒤 · 물건보다 뒤에)
	if d.rare then
		self:play("pfx_rare_drop", "play", d.x, d.y, 1, { delay = if pop then pop.delay + pop.dur else 0 })
	end
	-- 룬(2026-12-21 S831 사용자 "룬 사냥터나 보스에서 드랍될때 희귀장신구 드롭만큼 화려한건 아니고 약하지만 이펙트이긴한정도로 표시이펙트 뜨게하자"):
	--  땅에 닿을 때 가는 민트 빛줄기 하나 + 떠오르는 점 몇 개(아래 Effects.RUNE — 장신구의 금빛 기둥은 그림 192x214점 · 이것은 6x34점) · 놓여 있는 동안은 가끔 점이 한둘 떠오른다(아래 update)
	rec.rune = d.kind == "gear" and typeof(d.item) == "table" and d.item.slot == "gem"
end
-- 룬이 떨어진 자리의 표시(제가 정한 것 — 모두 약하게): beam = 빛줄기의 폭 · 높이 · 시간 · rise = 닿을 때 떠오르는 점의 수 · every = 놓여 있는 동안 점이 떠오르는 사이(초) · twinkle = 그때의 점 수
Effects.RUNE = { tone = "mint", beamW = 6, beamH = 34, beamLife = 0.7, ring = 14, rise = 6, every = 1.4, twinkle = 2 }

-- 펫이 주웠다: 그것이 (x, y)로 빨려 든다(2026-10-21 사용자 "펫의 줍기판정이 살짝 자석처럼 되어야합니다" — 그림만. 줍는 것은 서버)
Effects.PULL = 0.3 -- (0.15 → 0.3초: 펫에게 날아가는 것이 보이게 — 2026-11-10)
function Effects:pull(id: number, x: number, y: number)
	local d = self.drops[id]
	if d then
		d.pull = { x = x, y = y, t = 0 }
	end
end

function Effects:removeDrop(id: number)
	local d = self.drops[id]
	if d then
		d.frame:Destroy()
		self.drops[id] = nil
	end
	return d
end

-- 그것을 내가(me = 내 번호) 지금 주울 수 있는가 — 서버의 Room:pickup과 같은 셈(주인의 시간 · 그 사람만 · 받을 사람들). me가 없으면 가리지 않는다
function Effects.mine(d, me: any, now: number): boolean
	if me == nil then
		return true
	end
	if d.who and table.find(d.who, me) then
		return true
	end
	if d.lock == "party" then
		return false
	end
	if d.owner == nil or d.owner == me then
		return true
	end
	if d.lock == "only" then
		return false
	end
	return now >= (d.freeAt or 0)
end

-- 그것이 내 가방에 들어가는가(2026-12-13 S743 — 서버의 Room:pickup과 같은 셈). bag = 보낸 가방(sim/bag.luau의 Bag.view) — 없으면 들어간다고 본다.
--  달돈 · 달가루 · 보상의 방의 나눠 받는 덩이(share)는 늘 들어간다.
--  까닭: 가방이 가득 차면 펫이 넣지 못하는 장비 앞으로 3초마다 다시 달려가 뛰었고, Z 키 · 폰의 「줍기」는 가장 가까운 장비에만 걸려 그 뒤의 달돈을 줍지 못했다
local roomOf = { bag = nil :: any, list = {} } -- 그 가방의 남은 자리(장비 = "@gear" · 아이템 이름 → 수). 서버가 가방을 새로 보내면 새 표라 다시 센다
function Effects.fits(d, bag: any): boolean
	if not bag or d.share or (d.kind ~= "gear" and not d.goods) then
		return true
	end
	if roomOf.bag ~= bag then
		roomOf.bag, roomOf.list = bag, {}
	end
	local key = if d.kind == "gear" then "@gear" else d.goods
	local n = roomOf.list[key]
	if not n then
		n = if d.kind == "gear" then (if table.find(Bag.fullTabs(bag), "gear") then 0 else 1) else Bag.roomInView(bag, d.goods)
		roomOf.list[key] = n
	end
	return n >= (if d.kind == "gear" then 1 else d.amount or 1)
end

-- 주울 수 있는 거리 안에서 가장 가까운 것의 번호. me = 내 번호(주면 내가 주울 수 있는 것만 — 2026-11-19 새 플레이어 조사: 남이 떨군 것(30초 동안 주인만 줍는다)이 가장 가까우면
--  줍기가 그것만 되풀이해 청해 조금 먼 내 것을 줍지 못했고, 폰에서는 「줍기」 단추가 떠 있는 동안 곁의 문 · 주민에게 ↑를 보낼 수 없었다)
-- 내가 주울 수 있는 떨어진 것이 이 방에 몇 개 남았나(보상의 방을 나가기 전의 경고 — 2026-12-03 사용자 "보스전 보상 안 받고 나가면 경고 띄워")
function Effects:dropsLeft(me: any?, kind: string?): number -- kind = 그 갈래만(보상의 방의 문 경고 — "gear" · 2026-12-03)
	local n = 0
	for _, d in self.drops do
		if Effects.mine(d, me, self.now or 0) and (kind == nil or d.kind == kind) then
			n += 1
		end
	end
	return n
end

--  bag = 내 가방(주면 가방에 들어가는 것이 먼저 — 하나도 없을 때만 들어가지 않는 것: 누르면 서버가 「가득 찼다」고 알린다 · 2026-12-13 S743). 둘째 = 가방에 들어가는 것인가
function Effects:dropNear(x: number, y: number, reach: number, me: any?, bag: any?): (number?, boolean)
	local best, bestD, bestFits = nil, reach, false
	for id, d in self.drops do
		local dist = math.abs(d.x - x)
		if dist <= reach and math.abs(d.y - y) <= reach + 12 and (dist <= bestD or not bestFits) and Effects.mine(d, me, self.now or 0) then
			local fits = Effects.fits(d, bag)
			if (fits and not bestFits) or (fits == bestFits and dist <= bestD) then
				best, bestD, bestFits = id, dist, fits
			end
		end
	end
	return best, bestFits
end

function Effects:update(now: number, dt: number)
	self.now = now -- (떨어진 것의 born — 화면의 시계)
	for i = #self.floats, 1, -1 do
		local f = self.floats[i]
		f.t += dt
		if f.cut then -- (한 적의 숫자 줄이 넘쳐 새 숫자에 자리를 내준 옛 숫자 — sim/lines.luau Lines.stack 4) · 5) · 2026-12-16 S780)
			f.life = 0
		end
		if f.t >= f.life then
			if f.num then
				Kit.dmgFree(f.num, self.numPool) -- 피해 숫자의 틀은 지우지 않고 숨겨 둔다(다음 숫자가 다시 쓴다)
			else
				f.frame:Destroy()
			end
			table.remove(self.floats, i)
		else
			local k = f.t / f.life
			if f.num then
				-- 시험 탭의 num과 같은 식: 16도트를 처음엔 빠르게 · 끝에선 느리게 오르고, 마지막 20%는 흐린 색
				if not f.bold then
					local rise = (if f.col then Lines.rise(f.t) else NUM.rise * (1 - (1 - k) * (1 - k))) + (if f.big and not f.col and k < NUM.popT then NUM.pop else 0) -- (적의 숫자 줄: 일정한 빠르기 · 크리티컬도 솟지 않는다 — 메이플 · sim/lines.luau Lines.topOf · 2026-12-15 S776)
					f.frame.Position = UDim2.fromOffset(math.floor(f.x - f.width / 2 + 0.5) - 1, math.floor(f.y - rise + 0.5) - 1)
				end
				if f.bold then -- 솟는 숫자(자리는 아래에서 한꺼번에 — Lines.popAll): 색은 그대로 · 마지막 30%에 비쳐서 사라진다(시험판의 alpha)
					if k > Lines.POP.fade then
						f.num:alpha(math.ceil((k - Lines.POP.fade) / (1 - Lines.POP.fade) * CLEAR_STEPS) / (CLEAR_STEPS + 1))
					end
				elseif k > NUM.fade and not f.faded then
					f.faded = true
					f.num:color(Effects.FADE)
				end
			else
				-- 알림 글: 게임의 도트로 6쯤 떠오른다(화면 틀의 점으로 자리를 잡는다)
				local rise = 6 * (1 - (1 - k) * (1 - k))
				f.frame.Position = UDim2.fromOffset(Overlay.x(f.x) - math.floor(f.width / 2), Overlay.y(f.y - rise))
			end
		end
	end
	-- 솟는 숫자의 자리(몬스터마다 새 숫자부터 · 아래에 선 몬스터부터 — sim/lines.luau Lines.popAll)
	for key, rows in self.pops or {} do
		for i = #rows, 1, -1 do
			if rows[i].t >= rows[i].life or rows[i].cut then
				table.remove(rows, i)
			end
		end
		if #rows == 0 then
			self.pops[key] = nil
		end
	end
	if self.pops and next(self.pops) ~= nil then
		Lines.popAll(self.pops)
		for _, rows in self.pops do
			for _, f in rows do
				f.frame.Position = UDim2.fromOffset(math.floor(f.x - f.width / 2 + 0.5) - 1, math.floor(f.top + 0.5) - 1)
			end
		end
	end
	for i = #self.sprites, 1, -1 do
		local sp = self.sprites[i]
		sp.t += dt
		if sp.t >= sp.life then
			sp.sprite:destroy()
			table.remove(self.sprites, i)
		elseif sp.t < 0 then
			sp.sprite.label.Visible = false -- 아직 제 때가 아니다(늦게 뜨는 것)
		else
			local n = #sp.sprite.char.clips[sp.clip].frames
			local tt = sp.t
			if sp.hold then -- 그 장에 머문다(hold[2]초) — 그 뒤는 머문 만큼 늦게
				local reach = sp.hold[1] / sp.fps
				if tt > reach then
					tt = if tt < reach + sp.hold[2] then reach else tt - sp.hold[2]
				end
			end
			local f = math.floor(tt * sp.fps)
			if sp.follow then
				sp.x, sp.y = sp.follow.x or sp.x, sp.follow.y or sp.y -- 따라가는 것(레벨 업)
			end
			local x = sp.x + (sp.vx or 0) * sp.t
			if (sp.lo and x < sp.lo) or (sp.hi and x > sp.hi) then
				sp.sprite.label.Visible = false -- 방의 벽 밖
			else
				local y = sp.y - (if (sp.drop or 0) > 0 and (sp.dropT or 0) > 0 then sp.drop * math.max(0, 1 - sp.t / sp.dropT) else 0)
				local fi = if not sp.loop then math.min(n, f + 1) elseif sp.seq then math.min(n, sp.seq[f % #sp.seq + 1] + 1) else f % n + 1
				sp.sprite:set(sp.clip, fi, x, y, sp.dir)
				if sp.fade and sp.fade > 0 then
					local k = sp.t / sp.life
					sp.sprite.label.ImageTransparency = 1 - (sp.alpha or 1) * (if k > 1 - sp.fade then math.max(0, (1 - k) / sp.fade) else 1)
				end
			end
		end
	end
	for i = #self.ghosts, 1, -1 do
		local g = self.ghosts[i]
		g.t += dt
		if g.t > g.life then
			g.sprite:destroy()
			table.remove(self.ghosts, i)
		else
			g.sprite.label.ImageTransparency = 1 - g.alpha * (1 - g.t / g.life)
		end
	end
	for i = #self.lines, 1, -1 do
		local s = self.lines[i]
		s.t += dt
		local k = s.t / s.life
		if k >= 1 then
			s.frame:Destroy()
			table.remove(self.lines, i)
		elseif k >= 0 then
			-- 뒤로 밀리며 짧아진다. 앞의 절반은 밝은 색, 뒤의 절반은 직업 색
			local l = s.len * (1 - k)
			s.frame.Position = UDim2.fromOffset(math.floor(s.x - s.dir * k * STREAK.slide - (if s.dir > 0 then l else 0) + 0.5), math.floor(s.y + 0.5))
			s.frame.Size = UDim2.fromOffset(math.max(1, math.floor(l + 0.5)), 1)
			s.frame.Visible = true
			if k >= 0.5 and not s.late then
				s.late = true
				s.frame.BackgroundColor3 = s.tone.n
			end
		end
	end
	for i = #self.puffs, 1, -1 do
		local p = self.puffs[i]
		p.t += dt
		local k = p.t / HOP.life
		if k >= 1 then
			p.frame:Destroy()
			table.remove(self.puffs, i)
		else
			-- 처음엔 빠르게, 끝에선 느리게 옆으로 퍼지며 조금 가라앉고 흐려진다
			local out = 1 - (1 - k) * (1 - k)
			p.frame.Position = UDim2.fromOffset(math.floor(p.x + p.vx * HOP.life * out + 0.5), math.floor(p.y + HOP.drop * k * k + 0.5))
			p.frame.BackgroundTransparency = k
		end
	end
	-- 마을 눈싸움의 눈덩이 · 눈가루(2026-11-28)
	if self.snows and #self.snows > 0 then
		local Snow = require(ReplicatedStorage.shared.lune.sim.snowball)
		for i = #self.snows, 1, -1 do
			local s = self.snows[i]
			s.t += dt
			if s.t >= Snow.DATA.life then
				s.frame:Destroy()
				table.remove(self.snows, i)
			else
				local bx, by = Snow.at(s.x, s.y, s.dir, s.t)
				s.frame.Position = UDim2.fromOffset(math.floor(bx - 1 + 0.5), math.floor(by - 1 + 0.5))
			end
		end
	end
	for i = #(self.splats or {}), 1, -1 do
		local p = self.splats[i]
		p.t += dt
		if p.t >= SNOW.life then
			p.frame:Destroy()
			table.remove(self.splats, i)
		else
			p.frame.Position = UDim2.fromOffset(math.floor(p.x + p.vx * p.t + 0.5), math.floor(p.y + p.vy * p.t + SNOW.grav * p.t * p.t / 2 + 0.5))
			p.frame.BackgroundTransparency = math.max(0, (p.t / SNOW.life - 0.5) * 2)
		end
	end
	for id, s in self.shots do
		local gone = (now - s.born) * s.speed
		if gone > s.range + 20 then
			self:endShot(id)
		else
			local x = s.x + s.dir * gone
			if s.sprite then
				s.sprite:set(s.clip, Sprite.frameAt(s.sprite.char, s.clip, now - s.born, false), x, s.y, s.dir)
			else
				s.frame.Position = UDim2.fromOffset(math.floor(x - (s.ox or 3) + 0.5), math.floor(s.y - (s.oy or 0))) -- (ox · oy = 둥근 눈덩이의 가운데 — S829b)
			end
		end
	end
	-- 떨어진 것은 땅 바로 위에서 천천히 오르내린다 · 펫이 주우면(pull) 펫 쪽으로 PULL초 동안 빨려 든다(서버가 DropGone을 보내면 사라진다 — 오지 않으면 제자리로)
	for _, d in self.drops do
		local bob = math.floor(math.sin(now * 4 + d.phase) * 1.5 + 0.5)
		local dx, dy = d.x, d.y
		if d.pop then
			local pp = d.pop
			pp.t += dt
			local k = (pp.t - pp.delay) / pp.dur
			if k >= 1 then
				d.pop = nil
			else
				d.frame.Visible = k > 0
				k = math.max(0, k)
				local arc = 34 + math.abs(d.x - pp.x0) * 0.35 -- 멀리 가는 것일수록 높이 뜬다
				dx, dy, bob = pp.x0 + (d.x - pp.x0) * k, pp.y0 + (d.y - pp.y0) * k - arc * 4 * k * (1 - k), 0
			end
		end
		if d.pull then
			d.pull.t += dt
			if d.pull.t > 1 then
				d.pull = nil -- 서버가 주지 않았다(남의 것 · 가방이 가득): 제자리로
			else
				local k = math.min(1, d.pull.t / Effects.PULL)
				k = k * k -- 처음엔 천천히 떠올랐다가 빨려 든다(2026-11-10)
				dx, dy, bob = d.x + (d.pull.x - d.x) * k, d.y + (d.pull.y - d.y) * k - 10 * math.sin(math.pi * k), 0
			end
		end
		local px, py = math.floor(dx - d.w / 2 + 0.5), math.floor(dy - d.h - 2 + bob + 0.5)
		if px ~= d.px or py ~= d.py then -- (바뀐 때만 — 떨어진 것은 120초 남고 방 모두에게 보여 수십 개가 장면마다 같은 자리를 다시 적었다 · 2026-11-19)
			d.px, d.py = px, py
			d.frame.Position = UDim2.fromOffset(px, py)
		end
		-- 룬의 표시(위 Effects.RUNE): 점 그림판(self.dots — boot가 그 장면의 것을 단다)이 있을 때만 · 날아오는 중 · 빨려 드는 중에는 쉰다
		if d.rune and self.dots and not d.pop and not d.pull and now >= d.born then
			local RN = Effects.RUNE
			local tone = self.runeTone
			if not tone then
				tone = require(game:GetService("ReplicatedStorage").shared.lune.fx).TONE[RN.tone]
				self.runeTone = tone
			end
			if not d.runeLit then
				d.runeLit, d.runeNext = true, now + RN.every
				self.dots.beam(d.x, d.y, RN.beamW, RN.beamH, tone, { life = RN.beamLife })
				self.dots.ring(d.x, d.y, 2, RN.ring, tone, { squash = 0.3, life = 0.5 })
				self.dots.rise(d.x, d.y - 4, RN.rise, tone, { w = 12, speed = 30, life = 1.0 })
			elseif now >= d.runeNext then
				d.runeNext = now + RN.every
				self.dots.rise(d.x, d.y - 4, RN.twinkle, tone, { w = 10, speed = 22, life = 0.9 })
			end
		end
		if d.spin then
			local f = math.floor(now * Effects.COIN.fps + d.phase) % Effects.COIN.frames + 1
			if f ~= d.spinAt then
				d.spinAt = f
				Kit.swap(d.frame, "dropCoin" .. f)
			end
		end
	end
end

function Effects:destroy()
	for _, f in self.floats do
		f.frame:Destroy()
	end
	for _, item in self.numPool or {} do -- 쉬는 숫자 틀도 같이
		item.frame:Destroy()
	end
	self.numPool = nil
	self.cols, self.numQ, self.pops = nil, nil, nil -- 적마다의 숫자 줄 · 차례(2026-12-15 S776)
	-- 날아가는 것: 흰 줄(frame)이거나 제 그림으로 나는 것(sprite — 빈 투구의 덩어리)이다. 둘 다 지운다
	--  (2026-10-13 — 전에는 모두 frame이라고 보고 지워서, 그림으로 나는 것이 떠 있는 동안 문을 지나면 여기서 오류가 났고 새 장면이 그려지지 않았다)
	for _, s in self.shots do
		if s.sprite then
			s.sprite:destroy()
		else
			s.frame:Destroy()
		end
	end
	for _, d in self.drops do
		d.frame:Destroy()
	end
	for _, list in { self.snows or {}, self.splats or {} } do -- 마을 눈싸움의 눈덩이 · 눈가루(2026-11-28)
		for _, s in list do
			s.frame:Destroy()
		end
	end
	self.snows, self.splats = nil, nil
	for _, sp in self.sprites do
		sp.sprite:destroy()
	end
	for _, g in self.ghosts do
		g.sprite:destroy()
	end
	for _, s in self.lines do
		s.frame:Destroy()
	end
	for _, p in self.puffs do
		p.frame:Destroy()
	end
	table.clear(self.puffs)
	table.clear(self.ghosts)
	table.clear(self.lines)
	table.clear(self.sprites)
	table.clear(self.floats)
	table.clear(self.shots)
	table.clear(self.drops)
end

return Effects
