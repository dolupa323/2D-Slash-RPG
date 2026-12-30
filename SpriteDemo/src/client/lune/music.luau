-- 음악 — 장면마다의 배경 음악과 짧은 징글(레벨 업 · 전직), 효과음(줍기 · 완료 · 수락 …).
--  때릴 때 · 맞을 때 · 대쉬의 소리는 없다(사용자 2026-10-14: "플레이어랑 몬스터 때릴 때 나는 소리랑 맞을때 나는 소리 전부 빼겠습니다. 대쉬 소리 빼겠습니다.") · 뛰기 소리도 없다("점프소리도 제거하세요").
--  다만 내 타의 데미지 숫자가 뜰 때마다 「damage」가 한 번씩 난다(사용자가 고른 소리 — 틈 0: 여러 마리 · 여러 타가 겹쳐도 하나하나 난다).
--  2026-10-14 사용자가 소리를 다시 골라 올렸다 — 퀘스트 완료 · 사망 · 숨은 방에는 징글이 없고(배경 음악을 줄이지 않는다) 효과음만 난다.
--  사용자 2026-10-10: "소리는 … 뮤직에셋 가져왔습니다. 이걸 알맞게 배치해보고 추후 제가 어색한게있으면 말해드릴게요"
--  어느 곡을 어디에 트는지 · 곡마다의 크기는 shared/lune/data/music.generated.luau(공방의 js/lune/design/music.js — 배치는 모두 제안이다).
--  배경 음악: 장면이 바뀌면 그 장면의 곡으로 천천히(fade초) 넘어간다. 같은 곡이면 끊지 않고 이어 튼다(마을 → 건물 안).
--  징글: 배경 음악을 잠깐 줄이고(duck) 한 번 튼다.
--  크기: 배경 음악과 효과음(타격 · 줍기 · 징글)을 따로 0~steps칸으로(한 칸 10%) — 메뉴 → 「소리 설정」(ui/soundWindow.luau). 계정에 저장된다.
--   사용자 2026-10-13: "소리조절 있어야합니다." — 그 앞에는 「소리 끄기 / 켜기」뿐이었고 저장되지 않았다.
--  올린 오디오의 번호(id)가 아직 없는 곡은 조용히 건너뛴다 — 오디오는 사용자가 로블록스에 올린다(공방의 tools/build_lune_music.mjs).
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MUSIC = require(ReplicatedStorage.shared.lune.data["music.generated"])
local SOUND = require(ReplicatedStorage.shared.lune.data["ui.generated"]).layout.sound -- 칸 수(steps) · 처음 크기(start)
local SndRetry = require(script.Parent.sndRetry) -- 받지 못한 소리를 다시 받는다(2026-12-12 S732)

local Music = {}
Music.on = true -- 모두 켰는가(소리 설정의 「모두 끄기 / 켜기」)
Music.MAX = SOUND.steps
Music.level = { music = SOUND.start, sfx = SOUND.start } -- 크기(0~MAX칸): music = 배경 음악 · sfx = 효과음과 징글
Music.now = nil :: string? -- 지금 트는 곡의 이름표
Music.amb = nil :: string? -- 지금 깔린 환경음의 이름표(2026-12-28 S879 — 밤벌레 · 항구 · 굴 …)
-- 지금 장면의 곡과 환경음: 환경음은 그 장면의 곡이 흐를 때만 깔린다(보스와 싸우는 곡 · 처음 화면 · 달빛 상점 · 경주에서는 잦아든다)
local sceneTrack, sceneAmb = nil :: string?, nil :: string?

local folder: Folder? = nil
local playing = {} -- [이름표] = { sound, want(가려는 크기 0~1), at(지금 크기 0~1), base(그 곡의 크기) }
local duckT = 0 -- 징글이 끝날 때까지 남은 시간(초)

-- 그 갈래의 크기(0~1): 모두 껐으면 0
local function gain(kind: string): number
	return if Music.on then Music.level[kind] / Music.MAX else 0
end
Music.gain = gain

local function ensure()
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "LuneMusic"
	f.Parent = SoundService
	folder = f
	-- 크기를 장마다 조금씩 옮긴다(넘어가기 · 징글 동안 줄이기)
	RunService.Heartbeat:Connect(function(dt)
		SndRetry.step(os.clock())
		duckT = math.max(0, duckT - dt)
		local duck = if duckT > 0 then MUSIC.duck else 1
		local master = gain("music")
		for key, p in playing do
			local step = dt / MUSIC.fade
			if p.at < p.want then
				p.at = math.min(p.want, p.at + step)
			elseif p.at > p.want then
				p.at = math.max(p.want, p.at - step)
			end
			p.sound.Volume = p.base * p.at * duck * master
			if p.want == 0 and p.at == 0 then
				p.sound:Destroy()
				playing[key] = nil
			end
		end
	end)
end

-- 곡 하나를 미리 받아 둔다(2026-12-29 S906 사용자 "게임 시작하면 왜 바로 로그인창 브금 안나오냐"): 게임이 켜지자마자 처음 화면의 곡부터 —
--  전에는 그림판 300여 장을 다 받은 뒤에야 곡을 받기 시작했고, 곧이어 부르는 그림 천여 장과 같은 줄에 서서 더 늦었다
local held: { [string]: { sound: Sound, done: boolean } } = {}
function Music.fetch(key: string?)
	local def = if key then MUSIC.tracks[key] else nil
	if not key or not def or def.id == "" or held[key] or playing[key] then
		return
	end
	ensure()
	local sound = Instance.new("Sound")
	sound.Name = key
	sound.SoundId = SndRetry.of(def.id)
	sound.Volume = 0
	sound.Parent = folder
	local h = { sound = sound, done = false }
	held[key] = h
	task.spawn(function()
		pcall(function()
			ContentProvider:PreloadAsync({ sound })
		end)
		h.done = true
	end)
end
-- 미리 받던 곡이 다 올 때까지(가장 길게 sec초) 기다린다
function Music.fetched(key: string?, sec: number): boolean
	local h = if key then held[key] else nil
	local till = os.clock() + sec
	while h and not h.done and os.clock() < till do
		task.wait()
	end
	return h == nil or h.done
end

-- 그 이름표의 곡을 배경 음악으로 튼다(nil이면 끈다). 번호가 없는 곡이면 지금 곡만 잦아든다
local function start(key: string?, def: any, now: boolean?)
	if not key or not def or def.id == "" or playing[key] then
		return
	end
	local got = held[key] -- (미리 받아 둔 것이면 그것으로 — 받는 틈 없이 바로 난다)
	held[key] = nil
	local sound = if got then got.sound else Instance.new("Sound")
	sound.Name = key
	sound.SoundId = SndRetry.of(def.id)
	sound.Looped = true
	sound.Volume = 0
	sound.Parent = folder
	sound:Play()
	SndRetry.watch(sound, def.id, key, true)
	playing[key] = { sound = sound, want = 1, at = if now then 1 else 0, base = def.volume } -- (now = 천천히 커지지 않고 바로 제 크기로 — 처음 화면)
end
function Music.play(key: string?, now: boolean?)
	ensure()
	local amb = if key ~= nil and key == sceneTrack then sceneAmb else nil
	if key == Music.now and amb == Music.amb then
		return
	end
	Music.now, Music.amb = key, amb
	for k, p in playing do
		p.want = if k == key or k == amb then 1 else 0
	end
	start(key, if key then MUSIC.tracks[key] else nil, now)
	start(amb, if amb and MUSIC.amb then MUSIC.amb[amb] else nil) -- 환경음(크기는 배경 음악 칸을 따른다 — 음악을 끄면 같이 꺼진다)
end

-- 지금 곡의 빠르기(1 = 보통 — 루돌프 레이싱의 마지막 바퀴: 2026-12-08 S680 크레이지아케이드처럼 마지막 바퀴에 음악이 빨라진다). 곡이 바뀌면 새 곡은 보통 빠르기
function Music.speed(mul: number)
	for key, p in playing do
		p.sound.PlaybackSpeed = if key == Music.now then mul else 1
	end
end

-- 그 장면의 곡을 튼다
function Music.scene(sceneKey: string)
	local base = if MUSIC.scene[sceneKey] then sceneKey else (string.match(sceneKey, "^(.-)#c?w?p?[nh]?%d+$") or "")
	sceneTrack = MUSIC.scene[base]
	sceneAmb = if MUSIC.ambScene then MUSIC.ambScene[base] else nil
	Music.play(sceneTrack) -- 토벌의 방(rf1#3)은 그 장면(rf1)의 곡
end

-- 짧은 징글을 한 번 튼다(배경 음악은 그동안 줄인다)
function Music.jingle(key: string)
	ensure()
	local def = MUSIC.jingles[key]
	if not def or def.id == "" or gain("sfx") <= 0 then
		return
	end
	local sound = Instance.new("Sound")
	sound.Name = "Jingle_" .. key
	sound.SoundId = SndRetry.of(def.id)
	sound.Volume = def.volume * gain("sfx")
	sound.Parent = folder
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	sound:Play()
	SndRetry.watch(sound, def.id, key, false)
	duckT = math.max(duckT, def.sec)
end

-- 효과음을 한 번 낸다(줍기 · 완료 · 수락 … — 공방 music.js의 sfx). 올린 번호가 없으면 아무 소리도 나지 않는다.
--  같은 소리는 gap초 안에 다시 내지 않는다(연타 · 여럿을 한꺼번에 칠 때 뭉개지지 않게). 돌려주는 것: 소리를 냈는가
--  whole = upto가 있는 소리도 끝까지 튼다(데미지 소리: 줄마다는 짧게 다다다다, 그 타의 마지막 줄만 끝까지 — 사용자 2026-10-14)
local sfxAt: { [string]: number } = {}
-- 돌려주는 것: 소리를 냈는가 · 그 소리(중간에 끌 때 — Music.stopSfx · 2026-12-05 액시온의 모으는 소리)
function Music.sfx(key: string, whole: boolean?): (boolean, Sound?)
	local def = MUSIC.sfx and MUSIC.sfx[key]
	if not def or gain("sfx") <= 0 then
		return false
	end
	-- 셋을 돌려 내는 소리(2026-10-28 보스의 소리 — vars): 올린 것 가운데 하나를 무작위로(같은 소리가 되풀이되지 않게) · 크기는 그것마다
	local id, volume = def.id, def.volume
	if def.vars then
		local got = {}
		for _, v in def.vars do
			if v.id ~= "" then
				table.insert(got, v)
			end
		end
		if #got > 0 then
			local v = got[math.random(1, #got)]
			id, volume = v.id, v.volume
		end
	end
	if id == "" or SndRetry.resting(id) then
		return false
	end
	local now = os.clock()
	if now - (sfxAt[key] or -9) < def.gap then
		return false
	end
	sfxAt[key] = now
	ensure()
	local sound = Instance.new("Sound")
	sound.Name = "Sfx_" .. key
	sound.SoundId = SndRetry.of(id)
	sound.Volume = volume * gain("sfx")
	if (def.upto or def.from) and not whole then
		-- 앞에서부터 upto초까지만 튼다(데미지 소리 — 사용자 2026-10-14: "이 음성파일의 절반 만 재생합니다")
		--  from = 그 초부터(2026-11-24 — 사용자가 가져온 동작의 소리: 앞이 조용한 파일은 건너뛰고 · 뒤의 조용한 꼬리는 틀지 않는다)
		local from, upto = def.from or 0, def.upto or 60
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(from, upto)
		if from > 0 then
			sound.TimePosition = from
		end
		task.delay(upto - from + 0.5, function()
			if sound.Parent then
				sound:Destroy() -- 구간 끝에서 Ended가 오지 않아도 치운다
			end
		end)
	end
	sound.Parent = folder
	sound.Ended:Connect(function()
		sound:Destroy()
	end)
	sound:Play()
	SndRetry.watch(sound, id, key, false)
	return true, sound
end

-- 내고 있는 효과음을 끈다(fade초 동안 잦아들고 치운다 — 딸깍 소리가 나지 않게). 이미 끝난 소리면 아무것도 하지 않는다
--  (2026-12-05 사용자 "엑시온 차징하는 소리가없고" — 모으는 동안의 소리는 키를 떼거나 끝까지 모이면 끊는다)
function Music.stopSfx(sound: Sound?, fade: number?)
	if not sound or not sound.Parent then
		return
	end
	local f = fade or 0.12
	local v0 = sound.Volume
	task.spawn(function()
		local t = 0
		while t < f and sound.Parent do
			t += task.wait()
			sound.Volume = v0 * math.max(0, 1 - t / f)
		end
		if sound.Parent then
			sound:Destroy()
		end
	end)
end

-- 체력이 낮을 때의 심장 소리(2026-11-24 — 사용자가 가져온 act_lowhp): 체력이 LOW_HP(25% — 제가 정한 것) 아래이고 살아 있는 동안 되풀이한다.
--  장마다 불러도 된다 — 같은 소리 사이의 틈(gap 1.1초)이 박자를 만든다. 돌려주는 것: 이번에 소리를 냈는가
Music.LOW_HP = 0.25
function Music.lowHp(hp: any, maxHp: any, dead: any): boolean
	if dead or typeof(hp) ~= "number" or typeof(maxHp) ~= "number" or hp <= 0 or maxHp <= 0 or hp / maxHp > Music.LOW_HP then
		return false
	end
	return Music.sfx("act_lowhp")
end

-- 뛰고 내려서는 소리(2026-11-24 — 사용자가 가져온 act_jump · act_downjump · act_land): 화면을 모르는 셈 — 한 걸음(P.step)의 앞뒤를 받아 어느 소리인지 돌려준다.
--  was = { ground(땅을 디디고 있었나), y, air(공중에서 구른 수) } · now = 같은 것 · jumpAsk = 그 걸음에 점프를 눌렀나 · dropAsk = 얇은 발판 위에서 ↓ + 점프였나 ·
--  takeoff = 땅을 떠난 자리의 y(없으면 nil). 돌려주는 것: 소리의 이름표(없으면 nil) · 새 takeoff
--   아래 점프 = 발판을 빠져나갔다 · 점프 = 땅에서 떴다(점프를 눌러) 또는 공중에서 한 번 더 굴렀다 · 착지 = 떠난 자리보다 LAND_DROP점 넘게 낮은 곳을 디뎠다(제자리 점프에는 나지 않는다)
Music.LAND_DROP = 20
function Music.moveSound(was, now, jumpAsk: boolean, dropAsk: boolean, takeoff: number?): (string?, number?)
	local key = nil
	if was.ground and not now.ground then
		takeoff = was.y
		-- (점프 소리 act_jump는 뺐다 — 사용자 2026-11-24 저녁: "점프 소리는 빼자 거슬린다". 땅에서 뛸 때도 · 공중에서 한 번 더 뛸 때도 소리가 없다. 아래 점프 · 착지는 그대로)
		if dropAsk then
			key = "act_downjump"
		end
	elseif not was.ground and now.ground then
		if takeoff and now.y - takeoff > Music.LAND_DROP then
			key = "act_land"
		end
		takeoff = nil
	end
	return key, takeoff
end

-- 모두 켜고 끈다(소리 설정). 돌려주는 것: 지금 켜져 있는가
function Music.toggle(): boolean
	ensure()
	Music.on = not Music.on
	return Music.on
end

-- 그 갈래("music" · "sfx")의 크기를 n칸으로. 돌려주는 것: 바뀌었는가(범위 밖 · 같은 값이면 false)
function Music.setLevel(kind: string, n: number): boolean
	if typeof(n) ~= "number" or Music.level[kind] == nil or n ~= math.floor(n) or n < 0 or n > Music.MAX or Music.level[kind] == n then
		return false
	end
	Music.level[kind] = n
	return true
end

-- 저장된 설정을 얹는다(서버가 준 계정의 것 — 꼴은 서버가 이미 봤다) · 저장할 꼴로 내놓는다
function Music.import(sound: any)
	if typeof(sound) ~= "table" then
		return
	end
	Music.setLevel("music", sound.music)
	Music.setLevel("sfx", sound.sfx)
	Music.on = sound.on ~= false
end
function Music.export()
	return { music = Music.level.music, sfx = Music.level.sfx, on = Music.on }
end

return Music
