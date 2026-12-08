-- 보스의 동작 사이를 잇는다(2026-12-08 사용자 "보스몬스터 패턴에서 다음패턴으로 진행될때 너무 부자연스러워 시트가 뚝뚝 끊기는 느낌이라고 해야하나 동작 사이사이가 자연스러워야해")
--  anim.back이 있는 보스(Aether의 36장을 다 쓴 시트 — 공방 aether_try/build_aether_boss.py --fine · 처음 = 얼어붙은 검은 발톱)에서 BossFx.body가:
--  ① 친 동작이 끝나면 서기를 그 동작의 끝 장과 닮은 장(anim.back)부터 잇는다(그 전: 시계로 아무 장에서나 — 몸이 튀었다)
--  ② 예고의 처음에 서 있던 장에서 서기 첫 장으로 한 장씩 돌아온다 → ③ 치켜드는 장을 차례로(뒤로 가지 않는다) · 치기 앞 lead초에 다 치켜든 자세 · 치는 순간 = hit 장
--  ④ anim.back이 없는 보스는 flow를 넘겨도 그 전과 똑같다
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local CHARS = req("ReplicatedStorage/shared/lune/data/chars.generated")
local BossFx = req("ReplicatedStorage/shared/lune/bossfx")

-- 자료: back이 있는 보스마다 장 번호가 서기 안에 있다 · 치는 동작의 fps가 같다
local smooth = 0
for kind, def in COMBAT.mobs do
	local S = def.story
	if S and S.anim and S.anim.back then
		smooth += 1
		local clips = CHARS.chars[def.sprite or kind].clips
		for clip, b in S.anim.back do
			expect(b >= 1 and b <= #clips.idle.frames, `{kind}: back.{clip} = {b}가 서기 {#clips.idle.frames}장 안`)
			expect(clips[clip] ~= nil, `{kind}: back.{clip}의 동작이 그림에 있다`)
		end
		for clip, a in S.anim do
			if type(a) == "table" and a.hit then
				expect(clips[clip].fps == S.anim.fps, `{kind}: {clip}의 fps {clips[clip].fps} = 보스의 fps {S.anim.fps}`)
			end
		end
	end
end
expect(smooth >= 1, "anim.back이 있는 보스가 하나 넘게 있다(검은 발톱)")

local def = COMBAT.mobs.blackclaw
local S = def.story
local clips = CHARS.chars[def.sprite or "blackclaw"].clips
local A = S.anim
local NI = #clips.idle.frames
local p
for _, q in S.patterns do
	if q.clip == "swipe" then
		p = q
	end
end
expect(p ~= nil, "검은 발톱의 휘두르기 패턴")

local flow = {}
local now = 50
-- 처음 서기: 첫 장부터
local c, f = BossFx.body("idle", nil, 0, now, clips, A, nil, flow)
expect(c == "idle" and f == 1, `처음 서기 = 서기 1째 장(받은 것 {c} {f})`)
-- 0.5초 서 있었다
now += 0.5
c, f = BossFx.body("idle", nil, 0.5, now, clips, A, nil, flow)
local k0 = f
expect(c == "idle" and k0 > 1, `0.5초 뒤 서기의 장이 넘어갔다({k0})`)

-- 예고: 60분의 1초마다
local a = A.swipe
local s = a.swing or 1
local lead = s / A.fps
local DT = 1 / 60
local t = 0
local lastIdle, lastRaise, backStep, raiseBack = k0, 0, 0, 0
local sawIdle, sawRaise = false, false
local maxStep = 0
local prevF = nil
while t < p.tell - lead - 1e-6 do
	c, f = BossFx.body("tell", p, t, now + t, clips, A, nil, flow)
	if c == "idle" then
		sawIdle = true
		expect(not sawRaise, "서기로 돌아오는 것은 치켜들기 앞에서만")
		-- 짧은 쪽으로 한 장씩: 앞 절반이면 번호가 줄고 뒤 절반이면 늘어 36 → 1로 넘어간다
		if k0 - 1 <= NI // 2 then
			if f > lastIdle then
				backStep += 1
			end
		end
		lastIdle = f
	else
		expect(c == "swipe", `예고 동안의 동작 = swipe(받은 것 {c})`)
		sawRaise = true
		if f < lastRaise then
			raiseBack += 1
		end
		if prevF and c == "swipe" then
			maxStep = math.max(maxStep, f - prevF)
		end
		lastRaise = f
		prevF = f
	end
	t += DT
end
expect(sawIdle, `예고의 처음에 서기 첫 장으로 돌아온다(서 있던 장 {k0})`)
expect(backStep == 0, `돌아오는 동안 반대로 가지 않는다({backStep}번)`)
expect(sawRaise and raiseBack == 0, `치켜드는 장이 뒤로 가지 않는다({raiseBack}번)`)
expect(lastRaise == a.hit - s, `치기 lead초 앞에 다 치켜든 장(hit-s = {a.hit - s} · 받은 것 {lastRaise})`)
expect(maxStep <= 4, `치켜드는 동안 한 번에 4칸(60fps) 넘게 건너뛰지 않는다({maxStep})`)
-- 치는 순간
c, f = BossFx.body("act", p, 0, now + p.tell, clips, A, nil, flow)
expect(c == "swipe" and f == a.hit + 1, `치는 순간 = hit 장({a.hit + 1} · 받은 것 {f})`)
-- 굳는 시간이 끝나고 남은 장을 다 틀면 서기는 back 장부터
local tail = { clip = "swipe", act = p.act, t = p.act }
c, f = BossFx.body("act", p, p.act - 0.001, now + p.tell + p.act, clips, A, nil, flow)
local after = p.act + (a.to - a.hit + 2) / A.fps
tail.t = after
c, f = BossFx.body("idle", nil, after - p.act, now + p.tell + after, clips, A, tail, flow)
expect(c == "idle" and f == A.back.swipe, `휘두르기가 끝난 뒤 서기 = back.swipe {A.back.swipe}째 장(받은 것 {c} {f})`)

-- ④ back이 없는 보스: flow를 넘겨도 그 전과 같다
for kind, d in COMBAT.mobs do
	local St = d.story
	if St and St.anim and not St.anim.back and CHARS.chars[d.sprite or kind] then
		local cl = CHARS.chars[d.sprite or kind].clips
		if cl.idle then
			local fl = {}
			for _, q in St.patterns do
				if q.clip and q.tell then
					for _, tt in { 0, 0.2, q.tell * 0.5, q.tell - 0.01 } do
						local c1, f1, s1 = BossFx.body("tell", q, tt, 77 + tt, cl, St.anim, nil, nil)
						local c2, f2, s2 = BossFx.body("tell", q, tt, 77 + tt, cl, St.anim, nil, fl)
						expect(c1 == c2 and f1 == f2 and s1 == s2, `{kind} {q.id}: back이 없으면 그 전과 같다({tt}초)`)
					end
					break
				end
			end
			local c1, f1 = BossFx.body("idle", nil, 3, 81.3, cl, St.anim, nil, nil)
			local c2, f2 = BossFx.body("idle", nil, 3, 81.3, cl, St.anim, nil, fl)
			expect(c1 == c2 and f1 == f2, `{kind}: back이 없으면 서기도 그 전과 같다`)
		end
	end
end

-- 페이즈가 있는 보스(용암 거인 — 2026-12-08 S679): 왼손 · 오른손 · 몸통의 서기가 다르다(idle · idle2 · idle3)
--  휘청(stagger → 그 페이즈의 stagger2 · stagger3)이 끝나면 그 페이즈 서기의 닮은 장(anim.back의 stagger · stagger2 · stagger3)부터 잇는다
do
	local L = COMBAT.mobs.lavagiant
	local LA = L.story.anim
	local LC = CHARS.chars[L.sprite or "lavagiant"].clips
	expect(LA.back ~= nil, "용암 거인에 anim.back이 있다")
	for ph = 1, 3 do
		local PC = BossFx.phaseClips(LC, ph)
		local name = if ph > 1 then "stagger" .. ph else "stagger"
		local idle = if ph > 1 then "idle" .. ph else "idle"
		local flow = { ph = ph }
		BossFx.body("stagger", nil, 0.5, 50, PC, LA, nil, flow)
		local clip, f = BossFx.body("idle", nil, 0, 50.01, PC, LA, nil, flow)
		local want = LA.back[name]
		expect(want ~= nil and want >= 1 and want <= #LC[idle].frames, `용암 거인 {ph}페이즈: back.{name} = {want}가 {idle}의 {#LC[idle].frames}장 안`)
		expect(clip == "idle" and f == want, `용암 거인 {ph}페이즈: 휘청이 끝나면 서기를 back.{name}({want})째 장부터 — 받은 것 {clip} {f}`)
	end
end
