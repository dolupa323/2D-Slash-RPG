-- 캐릭터 그림판을 미리 받아 두고 띄워 둔다(2026-12-05 — 사용자 "보스 왜이렇게 깜빡거리냐 보스전하면 계속 보스 나왔다가 안나왔다가 … 동작 전환할때 로드속도가 안나오는거같은데").
--  까닭: 로블록스는 그림판(chars_N.png)을 그것이 처음 화면에 그려질 때에야 받아 온다(10-11에 잰 것: 0.35 ~ 0.5초 — 숨겨진 그림은 미리 받지 않는다).
--   보스의 장은 여러 판에 나뉘어 있어 동작이 바뀌면 아직 받지 않은 판으로 넘어가고, 그 판이 올 때까지 보스가 비어 보였다.
--  하는 일: 캐릭터 그림(Sprite)이 생길 때 그 캐릭터가 쓰는 판을 모두 이 틀의 작은 조각(1점 — 판의 왼쪽 위 투명한 점만 그린다)으로 실제로 그려 둔다.
--   → 로블록스가 그 판들을 받아 와 쥐고 있다. 장면을 바꿀 때의 막(curtain.luau)은 Stage.gui 아래의 그림을 다 기다리므로 이 조각들도 기다린다(보스 방에 들어서면 보스의 판이 다 와 있다).
--   그 캐릭터의 그림이 다 없어지면 LINGER초 뒤에 조각을 치운다(이펙트처럼 잠깐 생겼다 사라지는 것이 판을 넣었다 뺐다 하지 않게).
local Stage = require(script.Parent.stage)
local ImgRetry = require(script.Parent.imgRetry)

local Warm = {}
Warm.LINGER = 20 -- 쓰는 그림이 없어진 판을 이만큼(초) 더 쥐고 있다
local held: { [string]: { n: number, piece: ImageLabel?, off: number?, wait: number? } } = {} -- wait = 조각이 그려지지 않은 채 남은 때부터(imgRetry)
local live: { [any]: { string } } = {} -- 그림(label) → 그 그림이 쥔 판들(같은 판을 두 번 놓지 않게)
local root: Frame? = nil
local sweeping = false

local function ensureRoot(): Frame?
	if root and root.Parent then
		return root
	end
	local gui = Stage.gui
	if not gui then
		return nil -- (화면이 없다 — 시험)
	end
	local f = Instance.new("Frame")
	f.Name = "Warm"
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.Size = UDim2.fromOffset(1, 1)
	f.Position = UDim2.fromOffset(0, 0)
	f.ZIndex = 0 -- 화면 밖 검은 덮개(Back)의 뒤 — 조각은 투명한 한 점이라 어디에 있어도 보이지 않는다
	f.Parent = gui
	root = f
	for img, h in held do -- (틀을 다시 만들었다 — 쥐고 있던 판을 다시 놓는다)
		if h.piece == nil or h.piece.Parent ~= f then
			h.piece = nil
		end
		if h.piece == nil and (h.n > 0 or h.off ~= nil) then
			h.piece = Warm.piece(f, img)
		end
	end
	return f
end

function Warm.piece(parent: Instance, image: string): ImageLabel
	local p = Instance.new("ImageLabel")
	p.Name = "Page"
	p.BackgroundTransparency = 1
	p.BorderSizePixel = 0
	p.Size = UDim2.fromOffset(1, 1)
	p.ImageRectOffset = Vector2.new(0, 0) -- 판의 왼쪽 위 한 점(판의 가장자리 띠 — 늘 투명하다)
	p.ImageRectSize = Vector2.new(1, 1)
	p.Image = ImgRetry.of(image) -- (받지 못해 다시 받은 판이면 새 주소 — imgRetry.luau)
	p.Parent = parent
	return p
end

local function sweep()
	if sweeping then
		return
	end
	sweeping = true
	task.spawn(function()
		while true do
			task.wait(2)
			local now = os.clock()
			-- 치우지 않고 없어진 그림(그림을 담은 층을 통째로 지운 때): 부모가 없으면 놓는다
			for label, imgs in live do
				local ok, parent = pcall(function()
					return label.Parent
				end)
				if not ok or parent == nil then
					live[label] = nil
					Warm.release(imgs)
				end
			end
			-- 판을 받지 못했나(2026-12-11 S723 — imgRetry.luau): 조각은 화면에 그려 둔 한 점이라 받아지면 곧 IsLoaded가 선다.
			--  WAIT초 넘게 서지 않으면 받아졌는지 묻고, 실패면 주소를 바꿔 다시 받는다(그 판의 몬스터 · 캐릭터 그림도 함께 바뀐다). 그 전에는 접속 내내 투명했다
			for _, h in held do
				local p = h.piece
				if p and p.Parent then
					if p.IsLoaded then
						h.wait = nil
					elseif not h.wait then
						h.wait = now
					elseif now - h.wait >= ImgRetry.WAIT then
						h.wait = now
						ImgRetry.ask(p)
					end
				end
			end
			for img, h in held do
				if h.n <= 0 and h.off and now - h.off >= Warm.LINGER then
					if h.piece then
						h.piece:Destroy()
					end
					held[img] = nil
				end
			end
		end
	end)
end

-- 그 판들을 쥔다(쓰는 수 + 1)
function Warm.hold(imgs: { string })
	local r = ensureRoot()
	if not r then
		return
	end
	for _, img in imgs do
		local h = held[img]
		if not h then
			h = { n = 0 }
			held[img] = h
		end
		h.n += 1
		h.off = nil
		if not h.piece then
			h.piece = Warm.piece(r, img)
		end
	end
	sweep()
end

-- 그 판들을 놓는다(쓰는 수 − 1 — 0이 되면 LINGER초 뒤에 치운다)
function Warm.release(imgs: { string })
	local now = os.clock()
	for _, img in imgs do
		local h = held[img]
		if h then
			h.n = math.max(0, h.n - 1)
			if h.n == 0 then
				h.off = now
			end
		end
	end
end

-- 그림(label)이 살아 있는 동안 그 판들을 쥔다 — 그림이 지워지면(Destroying · 또는 부모가 없어지면 다음 훑기에) 놓는다
function Warm.bind(label: any, imgs: { string })
	if #imgs == 0 or live[label] or not ensureRoot() then
		return
	end
	live[label] = imgs
	Warm.hold(imgs)
	local ok, ev = pcall(function()
		return label.Destroying
	end)
	if ok and ev then
		ev:Connect(function()
			if live[label] then
				live[label] = nil
				Warm.release(imgs)
			end
		end)
	end
end

-- 이름 붙인 무리(지금 장면 · 이웃 장면 · 내 직업의 이펙트 · UI — preload.luau): 새 목록을 쥐고 그 이름의 앞 목록을 놓는다(같은 것은 쥔 채로 — 먼저 쥐고 나중에 놓는다)
local groups: { [string]: { string } } = {}
function Warm.group(name: string, imgs: { string })
	local old = groups[name]
	groups[name] = imgs
	Warm.hold(imgs)
	if old then
		Warm.release(old)
	end
end

-- 조각을 담는 틀(없으면 nil) — 장면의 그림 목록을 셀 때 이 아래는 뺀다(boot.luau showLoaded · 2026-12-08)
function Warm.rootFrame(): Frame?
	return if root and root.Parent then root else nil
end

-- 그 무리가 지금 쥔 목록(확인용)
function Warm.groupOf(name: string): { string }
	return groups[name] or {}
end

-- 지금 쥔 판의 수(확인용 — 관리 · 시험)
function Warm.count(): number
	local n = 0
	for _ in held do
		n += 1
	end
	return n
end

return Warm
