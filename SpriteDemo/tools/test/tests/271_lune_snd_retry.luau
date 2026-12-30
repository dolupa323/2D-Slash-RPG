-- 「달의 계승자」 — 받지 못한 소리를 다시 받고, 끝내 못 받은 소리를 치운다(2026-12-12 S732 — client/lune/sndRetry.luau)
--  보는 것: ① 배경 음악: 실패 → 그 자리에서 &retry=1 · 2 · 3으로 다시 튼다 · 3번까지만
--   ② 효과음: 실패 → 치운다(쌓이지 않는다) · 다음 것은 새 주소 ③ 먼저 치워진 짧은 소리의 실패도 안다
--   ④ 받아진 소리는 그대로 · 다시 살피지 않는다 ⑤ 받는 중인 배경 음악은 건드리지 않고, 효과음은 DROP초에 치운다 ⑥ 오류 보고에는 소리마다 한 번
local SndRetry = req("Client/lune/sndRetry")
local STATUS = {}
SndRetry.status = function(url)
	return STATUS[url] or "Loading"
end
local function sound(id)
	local s = { SoundId = SndRetry.of(id), Parent = {}, IsLoaded = false, plays = 1 }
	function s:Play()
		self.plays += 1
	end
	function s:Destroy()
		self.Parent = nil
	end
	return s
end
local t = 100
local function pass(sec)
	for _ = 1, math.ceil(sec) do
		t += 1
		SndRetry.step(t)
	end
end

runTest("배경 음악: 받지 못하면 그 자리에서 새 주소로 다시 튼다(3번까지)", function()
	local id = "rbxassetid://101"
	STATUS[id], STATUS[id .. "&retry=1"], STATUS[id .. "&retry=2"], STATUS[id .. "&retry=3"] = "Failure", "TimedOut", "Failure", "Failure"
	local s = sound(id)
	SndRetry.watch(s, id, "bgm_test", true, t)
	pass(3)
	eq(s.SoundId, id, "5초 전에는 그대로 기다린다")
	pass(3)
	eq(s.SoundId, id .. "&retry=1", "→ &retry=1")
	eq(s.plays, 2, "다시 튼다")
	expect(#warnings == 1 and string.find(warnings[1], "bgm_test", 1, true) ~= nil, "오류 보고에 이름표를 남긴다")
	pass(6)
	eq(s.SoundId, id .. "&retry=2", "→ &retry=2")
	pass(12)
	eq(s.SoundId, id .. "&retry=3", "→ &retry=3까지만")
	eq(SndRetry.count(), 0, "그 뒤로는 살피지 않는다")
	expect(s.Parent ~= nil, "배경 음악은 치우지 않는다(맵을 옮길 때 music.luau가 치운다)")
	eq(#warnings, 1, "오류 보고는 소리마다 한 번")
end)

runTest("효과음: 받지 못한 것은 치우고 다음 것은 새 주소로", function()
	local id = "rbxassetid://102"
	STATUS[id] = "Failure"
	local list = {}
	for i = 1, 5 do
		list[i] = sound(id)
		SndRetry.watch(list[i], id, "sk_test", false, t)
	end
	pass(7)
	for i = 1, 5 do
		expect(list[i].Parent == nil, "받지 못한 효과음을 치웠다")
	end
	eq(SndRetry.of(id), id .. "&retry=1", "다섯이 함께 실패해도 횟수는 하나만 쓴다")
	local s = sound(id)
	eq(s.SoundId, id .. "&retry=1", "다음 것은 새 주소")
	s.IsLoaded = true
	SndRetry.watch(s, id, "sk_test", false, t)
	pass(2)
	expect(s.Parent ~= nil, "받아진 소리는 건드리지 않는다")
	SndRetry.watch(sound(id), id, "sk_test", false, t)
	eq(SndRetry.count(), 0, "한 번 받아진 소리는 다시 살피지 않는다")
end)

runTest("앞부분만 트는 짧은 소리(먼저 치워진다)의 실패도 안다", function()
	local id = "rbxassetid://103"
	STATUS[id] = "Failure"
	local s = sound(id)
	SndRetry.watch(s, id, "damage", false, t)
	s:Destroy()
	pass(2)
	eq(SndRetry.of(id), id .. "&retry=1", "다음 것은 새 주소")
	eq(SndRetry.count(), 0, "목록에서 뺐다")
end)

runTest("받는 중: 배경 음악은 기다리고 효과음은 20초 뒤에 치운다", function()
	local a, b = sound("rbxassetid://104"), sound("rbxassetid://105")
	SndRetry.watch(a, "rbxassetid://104", "bgm", true, t)
	SndRetry.watch(b, "rbxassetid://105", "sfx", false, t)
	pass(15)
	expect(a.Parent ~= nil and b.Parent ~= nil, "15초에는 둘 다 기다린다")
	pass(10)
	expect(a.Parent ~= nil and a.SoundId == "rbxassetid://104", "배경 음악은 그대로 기다린다")
	expect(b.Parent == nil, "효과음은 치웠다")
	eq(#warnings, 0, "받는 중은 오류가 아니다")
end)

runTest("끝내 못 받는 소리는 쉰다 — 기술을 쓸 때마다 또 받으려 하지 않는다(2026-12-30 S921)", function()
	local id = "rbxassetid://106"
	for _, u in { id, id .. "&retry=1", id .. "&retry=2", id .. "&retry=3" } do
		STATUS[u] = "Failure"
	end
	local made = 0
	for _ = 1, 60 do -- 2초마다 한 번씩 내려 한다
		if not SndRetry.resting(id, t) then
			made += 1
			SndRetry.watch(sound(id), id, "sk_dead", false, t)
		end
		pass(2)
	end
	expect(made <= 14, "120초 동안 받으려 한 것은 처음 몇 번뿐(" .. made .. ")")
	expect(SndRetry.resting(id, t), "쉬고 있다")
	expect(not SndRetry.resting("rbxassetid://102", t), "다른 소리는 쉬지 않는다")
	pass(SndRetry.REST)
	expect(not SndRetry.resting(id, t), "쉬고 나면 다시 받아 본다")
	eq(#warnings, 1, "오류 보고는 한 번")
end)
