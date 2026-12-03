-- 「달의 계승자」 — 보스방에 패턴이 하나도 닿지 않는 자리(무적 자리)가 없는가(2026-12-03 S610)
--  사용자: "저번 잔재처럼 무적자리가있는거아니야?" — 2026-12-02 잔재는 몸에 붙어 치면 패턴이 하나도 맞지 않았다(S576 — 판정이 몸에서 20 · 30점부터).
--  보는 법(진짜 서버의 셈 Room:step 위에서): 한 사람이 방의 왼쪽 벽에서 오른쪽 벽까지 STEP점마다 한 자리에 가만히 서서(쓰러지지 않게 체력만 채운다)
--   SECS초 동안 싸움을 돌리고, 그 사람에게 닿은 「패턴」의 타를 센다(기믹의 피해 — 표식 · 샘 · 추위 · 감옥 — 는 세지 않는다).
--   보스 체력 100% · 40%(체력 절반 아래에서 쓰는 패턴까지) × 혼자 · 동료 하나가 보스 앞(+200) · 뒤(-200)에 서 있을 때(보스가 그 동료를 볼 수도 있다).
--  한 번도 맞지 않은 자리가 있으면 실패 — 그 자리를 적는다. 방에는 발판이 없다(바닥 한 줄 — 위로 피할 곳이 없다).
--  비교: 잔재(S576에 고친 것)도 같이 본다.
local COMBAT = req("ReplicatedStorage/shared/lune/data/combat.generated")
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Room = req("ReplicatedStorage/shared/lune/sim/room")
local DT = 1 / 20
local SECS = 120
local STEP = 32

local BOSSES = { { id = "blackclaw", room = "r8fd", lv = 175 }, { id = "blacktail", room = "r9fd", lv = 165 }, { id = "firstdragon", room = "r5fd", lv = 165 } }

local function runAt(B, x: number, hpFrac: number, anchorDx: number?, seed: number)
	local scene = SCENES.scenes[B.room]
	local FLOOR = scene.spawn.y
	local room = Room.new(B.room .. "#wn" .. seed, scene, Random.new(seed))
	room.weeklyMode = "normal"
	local probe = Hero.new(seed * 10 + 1, "riven")
	Hero.setLevel(probe, B.lv)
	probe.x, probe.y = x, FLOOR
	local heroes = { [probe.id] = probe }
	for _ = 1, 5 do
		room:step(heroes, DT)
	end
	local boss
	for _, m in room.bosses do
		if m.kind == B.id then
			boss = m
		end
	end
	if not boss then
		return nil
	end
	boss.state, boss.t = "idle", 0
	boss.hp = math.max(1, math.floor(boss.maxHp * hpFrac))
	local anchor, ax = nil, nil
	if anchorDx then
		anchor = Hero.new(seed * 10 + 2, "riven")
		Hero.setLevel(anchor, B.lv)
		ax = math.clamp(boss.x + anchorDx, 24, scene.w * 16 - 24)
		anchor.x, anchor.y = ax, FLOOR
		heroes[anchor.id] = anchor
	end
	-- 보스방에서 Room:hurtHero를 부르는 것 = 패턴뿐이다(치는 자리 bossStrike · 내달리기는 pat 없이 · 물결 · 떨어지는 자리는 pat과 함께).
	--  기믹의 트루 데미지(추위 · 감옥 · 꺼지는 바닥)는 이 함수를 지나지 않는다 — 검은 모래 표식의 가시만 pat "mark"로 지나간다(그것은 빼고 센다)
	local hits, other = 0, {}
	local orig = Room.hurtHero
	room.hurtHero = function(self, events, h, mob, mul, kill, pierce, pat)
		if h == probe then
			if pat == "mark" then
				other.mark = (other.mark or 0) + 1
			else
				hits += 1
			end
		end
		return orig(self, events, h, mob, mul, kill, pierce, pat)
	end
	for _ = 1, math.floor(SECS / DT + 0.5) do
		for _, p in heroes do
			p.x, p.y = (p == probe) and x or ax, FLOOR
			p.alive, p.hp, p.invuln = true, p.maxHp, 0
		end
		if boss.hp < boss.maxHp * hpFrac * 0.98 then
			boss.hp = math.floor(boss.maxHp * hpFrac) -- (치지 않는다 — 체력의 몫을 그대로 둔다)
		end
		room:step(heroes, DT)
	end
	return hits, other, boss.x
end

for _, B in BOSSES do
	local scene = SCENES.scenes[B.room]
	expect(scene ~= nil and COMBAT.mobs[B.id] ~= nil, B.id .. ": 방 · 싸움 자료")
	if scene and COMBAT.mobs[B.id] then
		local W = scene.w * 16
		local seed = 0
		local summary = {}
		for _, hpFrac in { 1, 0.4 } do
			for _, anchorDx in { false, 200, -200 } do
				local zero, n, minHits, bx, minX = {}, 0, math.huge, nil, nil
				-- 설 수 있는 곳만(방의 양 끝 두 칸 = 「#」 벽 · 몸 상자의 반 너비 5) — 벽에 붙은 두 자리도 꼭 본다
				--  (처음에는 24부터 돌려 벽 속 24에서 「0타」가 나왔다 — 사람은 거기 설 수 없다)
				local edgeL, edgeR = 32 + 5, W - 32 - 5
				local xs = { edgeL }
				for x = edgeL + STEP, edgeR - 1, STEP do
					table.insert(xs, x)
				end
				table.insert(xs, edgeR)
				for _, x in xs do
					seed += 1
					local hits, _, bossX = runAt(B, x, hpFrac, if anchorDx then anchorDx else nil, seed + #B.id * 1000)
					bx = bossX
					if hits then
						n += 1
						if hits < minHits then
							minHits, minX = hits, x
						end
						if hits == 0 then
							table.insert(zero, x)
						end
					end
				end
				local tag = ("%s 체력 %d%% · %s"):format(B.id, hpFrac * 100, if anchorDx then ("동료 보스 %+d"):format(anchorDx) else "혼자")
				expect(n > 10, tag .. ": 자리를 다 돌렸다 " .. n)
				expect(#zero == 0, ("%s: %d초 동안 패턴이 하나도 닿지 않는 자리가 없다(보스 x %s) — 없어야 하는데 %s"):format(tag, SECS, tostring(bx), table.concat(zero, ", ")))
				table.insert(summary, ("%s 가장 적게 맞은 자리 x %s · %d타"):format(tag, tostring(minX), minHits))
			end
		end
		print("[SAFE] " .. table.concat(summary, " / "))
	end
end
