-- 받지 못한 소리를 다시 받고, 끝내 못 받은 소리를 치운다(2026-12-12 S732 — 스스로 찾은 것: 게임의 오류 보고에 「Failed to load sound」가 하루 2백 번 남짓).
--  전에는: ① 배경 음악을 받다가 끊기면 그 맵에 있는 동안 음악이 없었다 ② 효과음은 「끝났다」(Ended)가 와야 치우는데 받지 못한 소리는 그것이 오지 않아
--   낼 때마다 소리 하나가 치워지지 않고 쌓였다 ③ 오류 보고에 번호만 남거나 번호도 없어 어느 소리인지 알 수 없었다.
--  이제는: 받지 못했으면 주소 끝에 「&retry=n」(n = 1 ~ MAX)을 붙인 새 주소로 다시 받는다(그림의 imgRetry.luau와 같은 길 — 2026-12-12 Studio에서 확인: 소리도 &retry=1 · 2로 받아진다).
--   배경 음악은 그 자리에서 새 주소로 바꿔 다시 튼다 · 효과음은 치우고 다음에 낼 때 새 주소로 낸다(한참 뒤에 엉뚱하게 나지 않게 — 제가 정한 것). 처음 못 받은 때 소리의 이름표를 오류 보고에 한 번 남긴다.
local ContentProvider = game:GetService("ContentProvider")

local SndRetry = {}
SndRetry.MAX = 3 -- 한 소리를 다시 받는 가장 많은 횟수
SndRetry.WAIT = 5 -- 튼 지 이만큼(초) 지나도 받아지지 않았으면 받아졌는지 묻는다
SndRetry.DROP = 20 -- 효과음: 이만큼(초) 지나도 받는 중이면 치운다
SndRetry.EVERY = 1 -- 살피는 사이(초)
SndRetry.REST = 300 -- MAX번을 다시 받아도 안 되는 소리는 이만큼(초) 쉰다(2026-12-30 S921 — 스스로 찾은 것: 받을 수 없는 소리를 기술을 쓸 때마다 또 받으려 해 오류가 하루 7만 건)

local alias: { [string]: string } = {} -- 처음 주소 → 지금 쓰는 주소
local tries: { [string]: number } = {}
local good: { [string]: boolean } = {} -- 한 번 받아진 소리(다시 살피지 않는다)
local told: { [string]: boolean } = {}
local rest: { [string]: number } = {} -- 쉬는 소리 → 다시 받아 볼 때
local watching: { { sound: any, id: string, url: string, key: string, at: number, loop: boolean } } = {}
local nextAt = 0

-- 그 소리의 지금 주소
function SndRetry.of(id: string): string
	return alias[id] or id
end

-- 쉬는 소리인가(그동안은 내지 않는다 — music.luau의 Music.sfx)
function SndRetry.resting(id: string, now: number?): boolean
	return (rest[id] or 0) > (now or os.clock())
end

-- 받아졌는지 묻는 것(시험이 바꾼다)
function SndRetry.status(url: string): string
	local ok, st = pcall(function()
		return ContentProvider:GetAssetFetchStatus(url).Name
	end)
	return if ok then st else "None"
end

function SndRetry.failed(url: string): boolean
	local st = SndRetry.status(url)
	return st == "Failure" or st == "TimedOut"
end

-- 방금 튼 소리를 살핀다: id = 처음 주소 · key = 소리의 이름표 · loop = 배경 음악인가
function SndRetry.watch(sound, id: string, key: string, loop: boolean, now: number?)
	if good[id] then
		return
	end
	table.insert(watching, { sound = sound, id = id, url = SndRetry.of(id), key = key, at = now or os.clock(), loop = loop })
end

-- 그 주소가 받아지지 않았다 → 새 주소로(이미 다른 소리가 바꿔 놓았으면 그것을 쓴다 · MAX번까지)
local function bump(w, now: number): boolean
	if not told[w.id] then
		told[w.id] = true
		warn(("[lune] 소리를 받지 못했다 %s — 다시 받는다"):format(w.key))
	end
	if SndRetry.of(w.id) ~= w.url then
		return true
	end
	local n = (tries[w.id] or 0) + 1
	if n > SndRetry.MAX then
		rest[w.id] = now + SndRetry.REST
		return false
	end
	tries[w.id] = n
	alias[w.id] = w.id .. "&retry=" .. n
	return true
end

-- 장마다 부른다(EVERY초에 한 번만 일한다)
function SndRetry.step(now: number)
	if now < nextAt or #watching == 0 then
		return
	end
	nextAt = now + SndRetry.EVERY
	for i = #watching, 1, -1 do
		local w = watching[i]
		local s = w.sound
		if s.IsLoaded then
			good[w.id] = true
			table.remove(watching, i)
		elseif not s.Parent then
			-- 이미 치운 소리(앞부분만 트는 짧은 소리 — 데미지 소리 …): 못 받은 것이었으면 다음 것은 새 주소로
			if SndRetry.failed(w.url) then
				bump(w, now)
			end
			table.remove(watching, i)
		elseif now - w.at >= SndRetry.WAIT then
			local failed = SndRetry.failed(w.url)
			if failed and w.loop then
				if bump(w, now) then
					w.url, w.at = SndRetry.of(w.id), now
					s.SoundId = w.url
					s:Play()
				else
					table.remove(watching, i) -- 더 받지 않는다(맵을 옮기면 music.luau가 치운다)
				end
			elseif not w.loop and (failed or now - w.at >= SndRetry.DROP) then
				if failed then
					bump(w, now)
				end
				table.remove(watching, i)
				s:Destroy()
			end
		end
	end
end

-- 살피는 소리의 수(시험용)
function SndRetry.count(): number
	return #watching
end

return SndRetry
