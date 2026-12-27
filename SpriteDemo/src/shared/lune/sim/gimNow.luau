-- 보스 방에서 되살아난 사람에게 다시 보낼 「지금 모습」을 한 곳에서 모은다(2026-12-27 S870 — 사용자 "잔재 보스 지금 보라색 돌 설치되는거있잖아 데미지 입히는거
--  플레이어가 사망하고 다시 부활하면 안보인다는데?").
--  기믹의 일(Net "Gim")은 일어난 때 한 번만 보낸다 → 쓰러졌다가 그 방에서 일어나면 화면은 방을 새로 그려 앞에 받은 것을 잊는다. 서버는 그대로 때린다.
--  S861 · S863은 보스마다의 기믹 여섯만 다시 보냈다. 빠져 있던 것: 보스가 바닥에 놓아둔 것(모든 보스 — 아래 hazards) · 용암 거인 · 쌍둥이 · 도둑 두목 · 검은 꼬리의 표식 · 검은 뿔의 낙인 · 잔재의 맥박과 만월.
--  · hazards(room, mob) = 박힌 채 남은 것(stays — 잔재의 수정) · 곧 터질 자리(spots) · 날아가는 물결(waves). 남은 시간을 함께 보내 화면이 그만큼 지난 모습부터 그린다(client/lune/bossView.luau BossView:resume)
--  · 보스마다의 기믹 = 그 모듈의 now(mob, room)
--  모두 again = true — 화면은 소리 · 큰 말 · 터지는 이펙트 없이 모습만 되살린다(client/lune/bossGim.luau)
local GimNow = {}

-- [보스에 붙은 셈의 이름] = 그 모듈. 여기에 없는 것: wing(바람길 · 폭풍의 눈을 걸음마다 다시 보내 저절로 이어진다)
GimNow.PARTS = {
	gim = "thiefgim", lava = "lavagim", twin = "twingim", clock = "clockgim", heads = "headsgim", seal = "sealgim",
	frost = "frostgim", sand = "sandgim", whale = "whalegim", root = "rootgim", cart = "cartgim",
}

local OWN = { each = true, far = true, rand = true } -- 서버가 고른 자리(화면은 처음부터 끝까지 가는 것으로 그린다 — BossView:ownSpots)

local function patIndex(S, id: string?): number
	for i, p in S.patterns do
		if p.id == id then
			return i
		end
	end
	return 0
end

-- 그 보스가 방에 놓아둔 것(없으면 nil)
function GimNow.hazards(room, mob): any
	local S = mob.def and mob.def.story
	if not S or not S.patterns then
		return nil
	end
	local spots, stays, waves = {}, {}, {}
	for _, b in room.blasts or {} do
		local i = if b.mob == mob then patIndex(S, b.pat) else 0
		if i > 0 and b.t > 0 then
			-- armed = 보스가 무엇을 하든 터진다 · 아니면(예고하는 중) 끊기면 화면에서도 사라진다
			local armed = OWN[S.patterns[i].spots.aim or ""] == true or not (mob.state == "tell" and mob.pat == i)
			table.insert(spots, { pat = i, x = b.x, y = b.y, left = b.t, off = b.off, armed = armed })
		end
	end
	for _, st in room.stays or {} do
		local i = if st.mob == mob then patIndex(S, st.pat) else 0
		if i > 0 and st.t > 0 then
			table.insert(stays, { pat = i, x = st.x, y = st.y, left = st.t })
		end
	end
	for _, w in room.waves or {} do
		local i = if w.mob == mob then patIndex(S, w.pat) else 0
		if i > 0 and w.left > 0 then
			table.insert(waves, { pat = i, x = w.x, y = w.y, dir = w.dir, left = w.left, wait = w.wait or 0 })
		end
	end
	if #spots + #stays + #waves == 0 then
		return nil
	end
	return { type = "gim", k = "hazards", mob = mob.id, spots = spots, stays = stays, waves = waves, again = true }
end

-- 그 보스의 지금 모습 모두(보내는 차례대로)
function GimNow.list(room, mob): { any }
	local out = {}
	for part, file in GimNow.PARTS do
		if mob[part] then
			for _, e in require(script.Parent[file]).now(mob, room) do
				e.again = true
				table.insert(out, e)
			end
		end
	end
	local hz = GimNow.hazards(room, mob)
	if hz then
		table.insert(out, hz)
	end
	return out
end

return GimNow
