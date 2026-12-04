-- 발굴단의 모래 거상의 기믹(2026-12-04 S625 — 서버 sim/cartgim.luau가 보내는 "Gim" 신호)을 화면에 그린다.
--  · carts(모래 수레꾼이 나옴): 큰 말 「모래 수레꾼이 온다 — 거상에게 닿기 전에 쓰러뜨려라!」 · 걸어가는 꼭두각시(방의 졸개 — 몬스터 그림 그대로)의 앞에 모래 수레를 그린다
--  · fix(닿아 몸을 고침): 거상의 몸에 모래 조각 · 큰 말 「모래 갑옷 n겹」 · 거상 머리 위에 갑옷의 겹(모래빛 방패 점)과 남은 초의 띠 · 바 아래 줄 「모래 갑옷 n겹 — 받는 피해가 줄었다 · t초」
--  · crack(그 판을 모두 쓰러뜨림): 붉은 금 조각 · 큰 말 「거상의 몸에 금이 갔다!」 · 바 아래 줄 「금이 갔다 — 받는 피해가 늘었다 · t초」 · armorOff · mend: 거둔다
--  말(words)은 설계의 gimmick.words(영문은 lang)
local floor, max = math.floor, math.max

local CartView = {}
local SAND = { k = 0x232931, c = 0x393e46, g = 0x515864, d = 0x9a8f80, n = 0xbfb4a2, l = 0xddd4c4, w = 0xffffff }
local RED = { d = 0x8a1f2a, n = 0xe04848, l = 0xff9a8a, w = 0xffffff }

local function mobOf(bv, id)
	for _, b in bv.list do
		if b.m.id == id then
			return b.m
		end
	end
	return nil
end
local function posOf(m): (number, number)
	return m.x or 0, (m.info and m.info.y) or 0
end
local function hOf(m): number
	local S = m and m.def and m.def.story
	return (S and S.body and S.body[2]) or 70
end

local function fill(s: string, t: { [string]: string }): string
	for k, v in t do
		s = string.gsub(s, "{" .. k .. "}", v)
	end
	return s
end

-- ctx = { words · float(글, x, y) · add(번호) → { x, y, dir, alive } 또는 nil(그 졸개의 지금 자리) }
function CartView.new(bv, ctx)
	local cv = { bv = bv, ctx = ctx, mob = nil, adds = {}, armor = nil, crack = nil, noted = false }
	bv.fx.add(1e9, function(c)
		local W = cv.ctx.words or {}
		local now = os.clock()
		local text = nil
		-- 걸어가는 꼭두각시 앞의 모래 수레
		if cv.ctx.add then
			for _, id in cv.adds do
				local a = cv.ctx.add(id)
				if a and a.alive then
					local x, y, d = floor(a.x), floor(a.y), a.dir or 1
					local cx = x + d * 14
					c:alpha(1)
					c:style(SAND.k)
					c:rect(cx - 9, y - 12, 19, 9)
					c:style(SAND.g)
					c:rect(cx - 8, y - 11, 17, 7)
					c:style(SAND.n)
					c:rect(cx - 7, y - 15, 15, 4) -- 수레 위의 모래 더미
					c:style(SAND.l)
					c:rect(cx - 4, y - 17, 8, 2)
					c:style(SAND.k)
					c:rect(cx - 7, y - 3, 4, 3) -- 바퀴
					c:rect(cx + 4, y - 3, 4, 3)
				end
			end
		end
		local m = cv.mob
		if m then
			local x, y = posOf(m)
			x, y = floor(x), floor(y)
			local top = y - hOf(m) - 22
			local ar = cv.armor
			if ar and now < ar.till then
				for j = 1, ar.n do
					local bx = x - 6 * ar.n + (j - 1) * 12 + 1
					c:alpha(1)
					c:style(SAND.k)
					c:rect(bx - 1, top - 1, 10, 11)
					c:style(SAND.n)
					c:rect(bx, top, 8, 8)
					c:style(SAND.l)
					c:rect(bx + 1, top + 1, 6, 2)
					c:style(SAND.d)
					c:rect(bx + 2, top + 8, 4, 1)
				end
				c:style(SAND.k)
				c:rect(x - 21, top + 12, 43, 4)
				c:style(SAND.n)
				c:rect(x - 20, top + 13, max(1, floor(41 * max(0, (ar.till - now) / ar.t) + 0.5)), 2)
				if W.armorNote then
					text = fill(W.armorNote, { n = tostring(ar.n), t = tostring(math.ceil(ar.till - now)) })
				end
			elseif ar then
				cv.armor = nil
			end
			local ck = cv.crack
			if ck and now < ck.till then
				-- 몸의 붉은 금(번쩍인다)
				c:alpha(0.6 + 0.3 * math.sin(now * 12))
				c:style(RED.n)
				for j = 0, 3 do
					c:rect(x - 12 + j * 7, y - hOf(m) + 18 + (j % 2) * 9, 2, 10)
				end
				c:alpha(1)
				if W.crackNote then
					text = text or fill(W.crackNote, { t = tostring(math.ceil(ck.till - now)) })
				end
			elseif ck then
				cv.crack = nil
			end
		end
		if text then
			cv.noted, bv.note = true, text
		elseif cv.noted then
			cv.noted, bv.note = false, nil
		end
	end)
	return cv
end

local function say(cv, key: string, x: number, y: number, t: { [string]: string }?)
	local s = (cv.ctx.words or {})[key]
	if s and cv.ctx.float then
		cv.ctx.float(fill(s, t or {}), x, y)
	end
end

function CartView.event(cv, e)
	local bv = cv.bv
	local k = e.k
	local m = mobOf(bv, e.mob)
	local x, y = 0, 0
	if m then
		cv.mob = m
		x, y = posOf(m)
	end
	if k == "carts" then
		cv.adds = e.adds or {}
		say(cv, "carts", x, y - hOf(m) - 34)
		if bv.sound then
			bv:sound("boss_boom")
		end
	elseif k == "fix" then
		cv.armor = { n = e.n or 1, t = e.t or 15, till = os.clock() + (e.t or 15) }
		bv.fx.shards(x, y - hOf(m) / 2, 14, SAND, { kind = "mix", up = 80, speed = 70 })
		say(cv, "fix", x, y - hOf(m) - 34, { n = tostring(e.n or 1) })
		local left = {}
		for _, id in cv.adds do
			if id ~= e.add then
				table.insert(left, id)
			end
		end
		cv.adds = left
	elseif k == "crack" then
		cv.crack = { t = e.t or 8, till = os.clock() + (e.t or 8) }
		bv.fx.shards(x, y - hOf(m) / 2, 16, RED, { kind = "dot", up = 120, speed = 80 })
		say(cv, "crack", x, y - hOf(m) - 34)
		if bv.sound then
			bv:sound("boss_slam")
		end
	elseif k == "armorOff" then
		cv.armor = nil
	elseif k == "mend" then
		cv.crack = nil
	end
end

return CartView
