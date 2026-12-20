-- 얼어붙은 검은 발톱의 기믹(2026-12-03 — 서버 sim/frostgim.luau가 보내는 "Gim" 신호)을 화면에 그린다.
--  · fire: 방 양쪽의 화톳불 — 켜진 쪽은 불꽃과 둘레(반폭 r)의 따뜻한 빛 · 꺼진 쪽은 재와 김 · 바뀌면 큰 말 「…쪽 화톳불로!」
--  · cold: 사람마다 머리 위에 추위 칸(눈송이 점 — max칸이 되면 얼어붙는다) · 바 아래 줄 「추위 n/max · 켜진 화톳불 곁에 2초」(내 칸)
--  · warm · freeze: 녹음(주황 불티) · 얼어붙어 맞음(얼음 조각)
--  · prison: 갇힌 사람을 얼음 덩이로 덮는다 · 위에 녹는 몫의 띠와 남은 초 · 내가 갇혔으면 ctx.iced(남은 초 · 자리)로 몸을 묶고 기술을 막는다 · rescue · free · shatter
--    다른 사람이 갇혔으면 그 자리를 알린다(2026-12-20 S812 — Discord 의견 「검은발톱」 "얼었을 때 친구들이 잘 못 보는 경우가 많아서 … 위치 알리기"):
--    갇힌 자리에서 위로 솟는 빛기둥(높이 150) · 얼음 덩이 위에 아래를 가리키는 세모(튄다) · 내가 가로로 60 넘게 떨어져 있으면 내 머리 위(발밑에서 33)에 그쪽을 가리키는 화살표(깜빡인다)
--    (새 글자 없음 — 번역이 필요 없다 · 제가 정한 것)
--  · chill · thaw: 내가 얼어붙었으면 ctx.chill(남은 초)로 걸음을 늦춘다(풀리면 0) · 몸 둘레에 서리 점
--  · brandTell · brand · brandAdd · brandOff(서리 낙인 — 하드 · 2026-12-04 S619): 예고의 큰 말 · 낙인이 붙은 사람마다 머리 위에 검푸른 낙인(깜빡인다) ·
--    바 아래 줄 「서리 낙인 n초 — 회복 불가 · 맞으면 +4초」(내 것) · 맞아서 길어지면 「+n초」
--  말(words)은 설계의 gimmick.words(영문은 lang) — {n} · {max} = 추위 칸 · {t} = 남은 초 · {side} = 켜진 쪽
local floor, max, min = math.floor, math.max, math.min
local abs, sin = math.abs, math.sin
local poly = require(game:GetService("ReplicatedStorage").shared.lune.fx).poly
local Kit = require(script.Parent.bossViewKit) -- 보스 화면이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)

local FrostView = {}
local ICE = { k = 0x232931, d = 0x2a7fb0, n = 0x6fe3ff, l = 0xd4f7ff, w = 0xffffff, s = 0xa9bccb, e = 0xcfdde6 }
local FIRE = { d = 0xc8582a, n = 0xe8843a, l = 0xf6c062, w = 0xfff3c4, ash = 0x515864, smoke = 0x7c8ea2 }

-- 화톳불 그림 = 예전 살라맨더 스킬 「화로」(X — 2026-11-03 리마스터 전 kits/salamander.luau의 sl_furnace draw)와 같은 꼴
--  (2026-12-08 사용자 "추운보스 화로패턴디자인 원래 예전 살라스킬 화로로 디자인 바꿔줘 지금 너무 디자인이구려" — 그 전 = 장작 · 네모 불꽃 넷):
--  짙은 쇠 사발(위 14 · 아래 8 · 높이 7) · 회색 테(16 x 2) · 세모 불꽃 셋(가운데 밝게 · 키가 흔들린다) · 위로 오르는 불티 넷.
--  꺼진 쪽 = 같은 사발과 테 · 테 위의 재 · 오르는 김(불꽃 · 불티 없음 — 제가 정한 것).
local function brazier(c, x: number, y: number, lit: boolean, t: number)
	poly(c, { { x - 7, y - 7 }, { x + 7, y - 7 }, { x + 4, y }, { x - 4, y } }, 0x232931)
	c:style(0x56657a)
	c:rect(x - 8, y - 8, 16, 2)
	if not lit then
		c:style(FIRE.ash)
		c:rect(x - 6, y - 10, 13, 2)
		return
	end
	for i = -1, 1 do
		local h = 5 + 4 * abs(sin(t * 8 + i * 2))
		poly(c, { { x + i * 4 - 3, y - 8 }, { x + i * 4 + sin(t * 6 + i), y - 8 - h }, { x + i * 4 + 3, y - 8 } }, if i ~= 0 then FIRE.n else FIRE.l)
	end
	c:style(FIRE.l)
	for i = 0, 3 do
		local k = (t * 0.7 + i * 0.25) % 1
		c:rect(floor(x + sin(i * 2 + t * 2) * 12 + 0.5), floor(y - 14 - k * 16 + 0.5), 1, 1)
	end
end

local mobOf = Kit.mobOf
local posOf = Kit.posOf
local hOf = Kit.hOf

-- ctx = { words · fires = { 왼 x, 오른 x } · float(글, x, y) · me = 내 번호 · people() → { { id, x, y, me } … } ·
--         iced(초, x, y) — 내가 갇혔다(0 = 풀림) · chill(초) — 내가 얼어붙었다(0 = 풀림) }
function FrostView.new(bv, ctx)
	local fv = { bv = bv, ctx = ctx, lit = 1, litX = nil, r = 40, floorY = nil, cold = {}, max = 5, prison = nil, chillTill = 0, noted = false, brand = {} }
	bv.fx.add(1e9, function(c)
		local W = fv.ctx.words or {}
		local now = os.clock()
		local fires = fv.ctx.fires or {}
		local fy = fv.floorY
		local text = nil
		if fy then
			-- 화톳불 둘
			for i, fx in fires do
				local x = floor(fx)
				if i == fv.lit then
					-- 따뜻한 둘레(바닥의 띠)
					c:alpha(0.16 + 0.04 * math.sin(now * 5))
					c:style(FIRE.n)
					c:rect(x - fv.r, fy - 46, fv.r * 2, 46)
					c:alpha(0.9)
					c:style(FIRE.l)
					c:rect(x - fv.r, fy - 1, fv.r * 2, 1)
					-- 화로(예전 살라맨더 스킬 「화로」의 꼴 — 위 brazier)
					c:alpha(1)
					brazier(c, x, fy, true, now)
				else
					-- 꺼진 화로: 재 · 김
					c:alpha(1)
					brazier(c, x, fy, false, now)
					c:alpha(0.5)
					c:style(FIRE.smoke)
					for j = 0, 2 do
						local up = (now * 14 + j * 9) % 26
						c:rect(x - 2 + j * 2 - 2, floor(fy - 12 - up), 2, 2) -- (화로 테 · 재 위에서 — 그 전 장작 위 fy - 8)
					end
				end
			end
		end
		-- 추위 칸(사람마다 머리 위 — 눈송이 점)
		local people = if fv.ctx.people then fv.ctx.people() else {}
		for _, p in people do
			local n = fv.cold[tostring(p.id)] or 0
			if p.me then
				n = fv.cold[tostring(fv.ctx.me)] or n
				if n > 0 and W.coldNote then
					text = string.gsub(string.gsub(W.coldNote, "{n}", tostring(n)), "{max}", tostring(fv.max))
				end
			end
			if n > 0 then
				local x0 = floor(p.x - (n * 4 - 1) / 2)
				for i = 0, n - 1 do
					c:alpha(1)
					c:style(if n >= fv.max - 1 then ICE.w else ICE.n)
					c:rect(x0 + i * 4 + 1, floor(p.y) - 44, 1, 3)
					c:rect(x0 + i * 4, floor(p.y) - 43, 3, 1)
				end
			end
		end
		-- 얼음 감옥
		local pr = fv.prison
		if pr then
			local left = pr.till - now
			if left > 0 then
				local x, y = floor(pr.x), floor(pr.y)
				-- 갇힌 사람이 움직였으면(다른 사람 — 화면의 자리) 그 자리를 따른다
				for _, p in people do
					if tostring(p.id) == tostring(pr.hero) then
						x, y = floor(p.x), floor(p.y)
					end
				end
				-- 다른 사람이 갇혔다: 그 자리를 알린다(위 머리 설명 · S812) — 빛기둥은 얼음 덩이 뒤에
				local meP = nil
				for _, p in people do
					if p.me then
						meP = p
					end
				end
				local tell = not pr.me
				if tell then
					local pulse = 0.5 + 0.5 * sin(now * 6)
					c:alpha(0.14 + 0.12 * pulse)
					c:style(ICE.n)
					c:rect(x - 6, y - 196, 13, 150)
					c:alpha(0.45 + 0.3 * pulse)
					c:style(ICE.l)
					c:rect(x - 1, y - 196, 3, 150)
				end
				c:alpha(0.55)
				c:style(ICE.e)
				c:rect(x - 10, y - 32, 21, 32)
				c:alpha(0.95)
				c:style(ICE.w)
				c:rect(x - 10, y - 32, 21, 1)
				c:rect(x - 10, y - 32, 1, 32)
				c:style(ICE.s)
				c:rect(x + 10, y - 32, 1, 32)
				c:rect(x - 10, y - 1, 21, 1)
				c:style(ICE.d)
				c:rect(x - 4, y - 25, 1, 6)
				c:rect(x - 3, y - 20, 4, 1)
				c:rect(x + 5, y - 14, 1, 5)
				-- 녹는 몫의 띠 · 남은 시간의 띠
				c:alpha(1)
				c:style(ICE.k)
				c:rect(x - 13, y - 41, 27, 6)
				c:style(FIRE.n)
				c:rect(x - 12, y - 40, max(0, floor(25 * min(1, pr.got) + 0.5)), 2)
				c:style(ICE.n)
				c:rect(x - 12, y - 38, max(1, floor(25 * max(0, left / pr.t) + 0.5)), 2)
				if tell then
					-- 얼음 덩이 위: 아래를 가리키는 세모(위아래로 튄다 — 추위 칸 · 서리 낙인 위)
					local ty = y - 62 - floor(4 * abs(sin(now * 5)) + 0.5)
					c:alpha(1)
					poly(c, { { x - 6, ty - 6 }, { x + 7, ty - 6 }, { x + 0.5, ty + 2 } }, ICE.k)
					poly(c, { { x - 4, ty - 5 }, { x + 5, ty - 5 }, { x + 0.5, ty } }, ICE.n)
					-- 내가 멀면: 내 머리 위에 그쪽을 가리키는 화살표
					if meP and abs(x - meP.x) > 60 and (now * 3) % 1 < 0.75 then
						local dir = if x > meP.x then 1 else -1
						local ax, ay = floor(meP.x + 0.5), floor(meP.y) - 33 -- (머리(다섯 직업 가장 큰 키 23) 위 3 ~ 추위 칸 눈송이(41 ~ 44) 아래 2 — 화살표 26 ~ 39)
						c:style(ICE.k)
						c:rect(ax - dir * 9 - (if dir > 0 then 0 else 9), ay - 2, 10, 5)
						poly(c, { { ax + dir, ay - 6 }, { ax + dir, ay + 7 }, { ax + dir * 9, ay + 0.5 } }, ICE.k)
						c:style(ICE.n)
						c:rect(ax - dir * 8 - (if dir > 0 then 0 else 7), ay - 1, 8, 3)
						poly(c, { { ax + dir * 2, ay - 4 }, { ax + dir * 2, ay + 5 }, { ax + dir * 7, ay + 0.5 } }, ICE.l)
					end
				end
				if pr.me then
					if W.prisonMe then
						text = string.gsub(W.prisonMe, "{t}", tostring(math.ceil(left)))
					end
				elseif W.prisonNote then
					text = string.gsub(W.prisonNote, "{t}", tostring(math.ceil(left)))
				end
			else
				fv.prison = nil
			end
		end
		-- 서리 낙인(하드 — 2026-12-04 S619): 붙은 사람마다 머리 위(추위 칸 위)에 검푸른 마름모 낙인 · 내 것이면 바 아래 줄에 남은 초
		for _, p in people do
			local till = fv.brand[tostring(p.id)]
			if p.me then
				till = fv.brand[tostring(fv.ctx.me)] or till
			end
			if till and till > now then
				local bx, by = floor(p.x), floor(p.y) - 54
				local blink = (now * 3) % 1 < 0.7
				c:alpha(1)
				c:style(ICE.k)
				c:rect(bx - 1, by - 4, 3, 1)
				c:rect(bx - 2, by - 3, 5, 1)
				c:rect(bx - 3, by - 2, 7, 3)
				c:rect(bx - 2, by + 1, 5, 1)
				c:rect(bx - 1, by + 2, 3, 1)
				c:style(if blink then ICE.n else ICE.d)
				c:rect(bx, by - 3, 1, 1)
				c:rect(bx - 1, by - 2, 3, 3)
				c:rect(bx, by + 1, 1, 1)
				c:style(ICE.w)
				c:rect(bx, by - 1, 1, 1)
				if p.me and W.brandNote then
					text = string.gsub(W.brandNote, "{t}", tostring(math.ceil(till - now)))
				end
			end
		end
		-- 얼어붙음(나): 몸 둘레의 서리 점
		if fv.chillTill > now then
			for _, p in people do
				if p.me then
					for j = 0, 3 do
						local a = now * 4 + j * 1.57
						c:alpha(0.9)
						c:style(if j % 2 == 0 then ICE.l else ICE.n)
						c:rect(floor(p.x + math.cos(a) * 9), floor(p.y - 12 + math.sin(a) * 9), 1, 1)
					end
				end
			end
		end
		if text then
			fv.noted, bv.note = true, text
		elseif fv.noted then
			fv.noted, bv.note = false, nil
		end
	end)
	return fv
end

local function say(fv, key: string, x: number, y: number, fill: { [string]: string }?)
	local W = fv.ctx.words or {}
	local s = W[key]
	if s and fv.ctx.float then
		for k, v in fill or {} do
			s = string.gsub(s, "{" .. k .. "}", v)
		end
		fv.ctx.float(s, x, y)
	end
end

local function isMe(fv, id): boolean
	return id ~= nil and tostring(id) == tostring(fv.ctx.me)
end

function FrostView.event(fv, e)
	local bv = fv.bv
	local k = e.k
	local m = mobOf(bv, e.mob)
	local x, y = 0, 0
	if m then
		x, y = posOf(m)
		fv.floorY = fv.floorY or y
	end
	if k == "fire" then
		local was = fv.lit
		fv.lit, fv.r = e.lit or 1, e.r or fv.r
		if was ~= fv.lit or not fv.firstFire then
			fv.firstFire = true
			local W = fv.ctx.words or {}
			local side = if fv.lit == 1 then (W.left or "") else (W.right or "")
			say(fv, "fire", x, y - hOf(m) - 30, { side = side })
		end
	elseif k == "cold" then
		fv.cold, fv.max = e.n or {}, e.max or fv.max
	elseif k == "warm" then
		fv.cold[tostring(e.hero)] = 0
		if isMe(fv, e.hero) then
			say(fv, "warm", x, y - hOf(m) - 30)
		end
	elseif k == "freeze" then
		fv.cold[tostring(e.hero)] = 0
		for _, p in (if fv.ctx.people then fv.ctx.people() else {}) do
			if tostring(p.id) == tostring(e.hero) or (p.me and isMe(fv, e.hero)) then
				bv.fx.shards(p.x, p.y - 16, 10, ICE, { kind = "dot", up = 90, speed = 80 })
			end
		end
		if isMe(fv, e.hero) then
			say(fv, "freeze", x, y - hOf(m) - 30)
		end
	elseif k == "prison" then
		local me = isMe(fv, e.hero)
		fv.prison = { hero = e.hero, x = e.x or x, y = e.y or y, t = e.t or 8, till = os.clock() + (e.t or 8), got = 0, me = me }
		if me and fv.ctx.iced then
			fv.ctx.iced(e.t or 8, e.x, e.y)
		end
		say(fv, if me then "prisonIn" else "prison", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_blackclaw_g_prison") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "rescue" then
		if fv.prison then
			fv.prison.got = e.n or fv.prison.got
		end
	elseif k == "free" or k == "shatter" then
		local pr = fv.prison
		fv.prison = nil
		if pr then
			bv.fx.shards(pr.x, pr.y - 16, 12, ICE, { kind = "dot", up = 100, speed = 90 })
		end
		if isMe(fv, e.hero) and fv.ctx.iced then
			fv.ctx.iced(0)
		end
		say(fv, k, x, y - hOf(m) - 30)
	elseif k == "chill" then
		if isMe(fv, e.hero) then
			local t = (e.t or 3) * (1 - (e.resist or 0))
			fv.chillTill = os.clock() + t
			if fv.ctx.chill then
				fv.ctx.chill(t)
			end
			say(fv, "chill", x, y - hOf(m) - 30)
		end
	elseif k == "thaw" then
		if isMe(fv, e.hero) then
			fv.chillTill = 0
			if fv.ctx.chill then
				fv.ctx.chill(0)
			end
		end
	elseif k == "brandTell" then
		-- 서리 낙인의 예고(하드 — 2026-12-04 S619): 발톱이 울부짖는다
		say(fv, "brandTell", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_blackclaw_g_brand") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "brand" then
		local till = os.clock() + (e.t or 12)
		local mine = false
		for _, id in e.heroes or {} do
			fv.brand[tostring(id)] = till
			mine = mine or isMe(fv, id)
		end
		for _, p in (if fv.ctx.people then fv.ctx.people() else {}) do
			if fv.brand[tostring(p.id)] or (p.me and mine) then
				bv.fx.shards(p.x, p.y - 30, 8, ICE, { kind = "dot", up = 60, speed = 50 })
			end
		end
		say(fv, if mine then "brandMe" else "brand", x, y - hOf(m) - 30)
	elseif k == "brandAdd" then
		fv.brand[tostring(e.hero)] = os.clock() + (e.t or 0)
		if isMe(fv, e.hero) then
			say(fv, "brandAdd", x, y - hOf(m) - 30, { n = tostring(math.floor((e.add or 0) + 0.5)) })
		end
	elseif k == "brandOff" then
		fv.brand[tostring(e.hero)] = nil
		if isMe(fv, e.hero) then
			say(fv, "brandOff", x, y - hOf(m) - 30)
		end
	end
end

-- 싸움이 끝났다 · 방을 떠난다: 내 묶임 · 느린 걸음을 거둔다
function FrostView.stop(fv)
	if fv and fv.ctx then
		if fv.ctx.iced then
			fv.ctx.iced(0)
		end
		if fv.ctx.chill then
			fv.ctx.chill(0)
		end
	end
end

return FrostView
