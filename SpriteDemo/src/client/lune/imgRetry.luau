-- 받지 못한 그림을 다시 받는다(2026-12-11 S723 — 디스코드 🐛버그・제보 「몬스터가 투명화물약먹었어요」(12-11 새벽 5:51 · 버전 3400 · PC · Lv.177 · 8지역):
--  사냥터의 몬스터가 하나도 보이지 않는데 맞는 피해는 들어오고, 한 시간 넘게 그랬다가 다시 접속하니 보였다).
--  까닭(개발자 포럼 — 공식 문서는 없다): 로블록스는 그림 받기에 한 번 실패하면 그 주소의 실패를 접속 내내 기억하고 다시 받지 않는다(다시 접속해야 풀린다).
--   몬스터 그림판(chars_N.png) 한 장이 받다가 끊기면 그 판에 있는 몬스터가 모두 접속 내내 투명해진다. 막(curtain.luau)은 8초를 기다린 뒤 「끝내 오지 않은 그림」으로 적고 넘어갔다.
--   https://devforum.roblox.com/t/failed-to-load-assets-should-automatically-retry/2037387 — 주소 끝에 「&retry=n」을 붙이면 다른 주소로 여겨 새로 받는다
--   (2026-12-11 Studio에서 확인: rbxassetid://판&retry=1 · &retry=2 모두 Success — 같은 그림).
--  하는 일: 실패한 그림의 주소에 「&retry=n」(n = 1 · 2 · 3)을 붙인 주소로 바꾸고, 화면의 그 그림을 쓰는 것을 모두 새 주소로 바꾼다.
--   알아채는 곳: 막이 그림을 받을 때의 결과(Failure · TimedOut) · 캐릭터 그림판을 쥔 조각(warm.luau)이 WAIT초 넘게 그려지지 않을 때 받아졌는지 물어 본 결과.
--   그 뒤로 새로 짓는 캐릭터 그림(sprite.luau) · 판 조각(warm.luau)은 ImgRetry.of로 새 주소를 쓴다.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")

local ImgRetry = {}
ImgRetry.MAX = 3 -- 한 그림을 다시 받는 가장 많은 횟수
ImgRetry.WAIT = 5 -- 화면에 그려 둔 판 조각이 이만큼(초) 넘게 그려지지 않으면 받아졌는지 묻는다
ImgRetry.log = {} :: { { base: string, n: number } } -- 다시 받은 것(확인용 — 처음 주소 · 몇 번째)

local alias: { [string]: string } = {} -- 처음 주소 → 지금 쓰는 주소
local baseOf: { [string]: string } = {} -- 다시 받은 주소 → 처음 주소
local tries: { [string]: number } = {}
local asking: { [string]: boolean } = {}

-- 그림을 찾아 바꿀 뿌리(시험이 바꾼다)
function ImgRetry.root(): Instance?
	local lp = Players.LocalPlayer
	return lp and lp:FindFirstChildOfClass("PlayerGui")
end

-- 그 그림의 지금 주소(다시 받았으면 새 주소 · 아니면 그대로)
function ImgRetry.of(id: string): string
	return alias[id] or id
end

-- 화면에서 old 주소를 쓰는 그림을 모두 new 주소로
local function swap(old: string, new: string): number
	local n = 0
	local ok = pcall(function()
		local r = ImgRetry.root()
		if not r then
			return
		end
		for _, d in r:GetDescendants() do
			if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and (d :: any).Image == old then
				(d :: any).Image = new
				n += 1
			end
		end
	end)
	return if ok then n else 0
end

-- 그 그림(ImageLabel · ImageButton)이 다시 받은 그림의 처음 주소를 쓰면 새 주소로 바꾼다(바꿨으면 true)
function ImgRetry.fix(d: any): boolean
	if next(alias) == nil then
		return false
	end
	local ok, changed = pcall(function()
		if d:IsA("ImageLabel") or d:IsA("ImageButton") then
			local to = alias[d.Image]
			if to then
				d.Image = to
				return true
			end
		end
		return false
	end)
	return ok and changed == true
end

-- 다시 받은 그림이 생긴 뒤로는 화면에 새로 붙는 그림도 본다(창 · 장면의 그림은 ASSETS의 처음 주소로 짓는다 — 한 번만 잇는다)
local watching = false
local function watch()
	if watching then
		return
	end
	local r = ImgRetry.root()
	if not r then
		return
	end
	local ok = pcall(function()
		r.DescendantAdded:Connect(ImgRetry.fix)
	end)
	watching = ok
end

-- 그 그림을 받지 못했다(id = 처음 주소 또는 다시 받은 주소). 바꾼 그림의 수를 돌려준다
function ImgRetry.fail(id: any): number
	if typeof(id) ~= "string" or string.sub(id, 1, 13) ~= "rbxassetid://" then
		return 0
	end
	local base = baseOf[id] or id
	local now = alias[base]
	if now and id == base then
		-- 처음 주소를 아직 쓰는 그림이 남았다(다시 받은 뒤에 ASSETS에서 바로 지은 것 — 장면의 땅 · 창의 그림): 이미 다시 받은 주소로
		return swap(base, now)
	end
	local n = (tries[base] or 0) + 1
	if n > ImgRetry.MAX then
		return 0
	end
	tries[base] = n
	local new = base .. "&retry=" .. n
	alias[base] = new
	baseOf[new] = base
	table.insert(ImgRetry.log, { base = base, n = n })
	warn(("[그림] 받지 못한 그림을 다시 받는다 %s (%d번째)"):format(base, n)) -- (크리에이터 대시보드의 오류 보고에서 얼마나 자주 일어나는지 본다)
	watch()
	local changed = swap(now or base, new)
	if now then
		changed += swap(base, new)
	end
	return changed
end

-- 실패로 볼 받기 결과(Failure · TimedOut — 막의 PreloadAsync가 주는 것)
function ImgRetry.bad(status: any): boolean
	return status == Enum.AssetFetchStatus.Failure or status == Enum.AssetFetchStatus.TimedOut
end

-- 그 그림(화면에 그려 둔 것)이 받아졌는지 묻는다 — 실패면 다시 받는다. 묻는 동안 같은 주소는 또 묻지 않는다
function ImgRetry.ask(label: any)
	local image = label.Image
	if typeof(image) ~= "string" or image == "" or asking[image] then
		return
	end
	asking[image] = true
	task.spawn(function()
		local bad = false
		pcall(function()
			ContentProvider:PreloadAsync({ label }, function(_, status)
				if ImgRetry.bad(status) then
					bad = true
				end
			end)
		end)
		asking[image] = nil
		if bad then
			ImgRetry.fail(image)
		end
	end)
end

-- (시험용) 처음으로
function ImgRetry.reset()
	table.clear(alias)
	table.clear(baseOf)
	table.clear(tries)
	table.clear(asking)
	table.clear(ImgRetry.log)
	watching = false
end

return ImgRetry
