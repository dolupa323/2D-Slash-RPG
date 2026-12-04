-- 늙은 모래고래의 기믹(2026-12-04 S625 — 서버 sim/whalegim.luau가 보내는 "Gim" 신호)을 화면에 그린다.
--  · choke(숨이 막힘): 고래 머리 위에 막힌 숨구멍의 띠(남은 몫 — 검게) · 그 아래 남은 초의 띠(청록) · 방 바닥 전체에 차오르는 검은 모래(물결 치는 띠) ·
--    바 아래 줄 「숨구멍이 막혔다 — 발판에 올라 쳐라 · 검은 모래 n% · t초」
--  · gauge: 남은 몫 · 초를 고친다 · clear: 숨구멍에서 청록 물줄기 조각 · 큰 말 「숨을 토했다 — 휘청!」 · burst: 사람마다 검은 모래 조각 · 큰 말 「검은 물보라!」 · back: 거둔다
--  말(words)은 설계의 gimmick.words(영문은 lang) — {t} = 남은 초 · {n} = 남은 몫(%)
local floor, max, min = math.floor, math.max, math.min

local WhaleView = {}
local SAND = { k = 0x232931, c = 0x393e46, g = 0x515864, d = 0x9a8f80, n = 0xbfb4a2, l = 0xddd4c4, w = 0xffffff }
local TEAL = { d = 0x128a9e, n = 0x2fd3e6, l = 0xa6f3fb, w = 0xffffff }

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

-- ctx = { words · float(글, x, y) · people() → { { id, x, y, me } … } }
function WhaleView.new(bv, ctx)
	local wv = { bv = bv, ctx = ctx, choke = nil, noted = false, mob = nil }
	bv.fx.add(1e9, function(c)
		local W = wv.ctx.words or {}
		local now = os.clock()
		local ch = wv.choke
		local text = nil
		if ch and now >= ch.till then
			wv.choke, ch = nil, nil
		end
		local m = wv.mob
		if ch and m then
			local x, y = posOf(m)
			x, y = floor(x), floor(y)
			-- 바닥에 차오른 검은 모래(방 바닥 전체 — 물결 치는 띠 · 높이 = 서버의 floor.up)
			local up = ch.up or 6
			local rise = min(1, (now - ch.at) / 1.2)
			local hgt = max(2, floor((up + 2) * rise + 0.5))
			for sx = -960, 960, 8 do
				local wob = floor(math.sin(now * 4 + sx * 0.05) * 1.5 + 0.5)
				c:alpha(0.85)
				c:style(if (floor(sx / 8)) % 3 == 0 then SAND.c else SAND.k)
				c:rect(x + sx, y - hgt - wob, 8, hgt + wob)
			end
			-- 머리 위의 띠: 막힌 숨구멍(검게 — 남은 몫) · 남은 초(청록)
			local top = y - hOf(m) - 24
			c:alpha(1)
			c:style(SAND.k)
			c:rect(x - 31, top, 63, 9)
			c:style(SAND.g)
			c:rect(x - 30, top + 1, 61, 3)
			c:style(SAND.c)
			c:rect(x - 30, top + 1, max(1, floor(61 * max(0, ch.n) + 0.5)), 3)
			c:style(TEAL.n)
			c:rect(x - 30, top + 5, max(1, floor(61 * max(0, (ch.till - now) / ch.t) + 0.5)), 3)
			-- 숨구멍의 검은 모래 덩이(남은 몫만큼 — 흔들린다)
			local nClump = max(0, floor(5 * ch.n + 0.99))
			for j = 1, nClump do
				local a = now * 5 + j * 1.3
				c:style(if j % 2 == 0 then SAND.k else SAND.g)
				c:rect(floor(x - 8 + j * 3 + math.cos(a) * 2), floor(top - 6 - (j % 3) * 3 + math.sin(a) * 2), 3, 3)
			end
			if W.chokeNote then
				text = fill(W.chokeNote, { t = tostring(math.ceil(max(0, ch.till - now))), n = tostring(math.ceil(max(0, ch.n) * 100)) })
			end
		end
		if text then
			wv.noted, bv.note = true, text
		elseif wv.noted then
			wv.noted, bv.note = false, nil
		end
	end)
	return wv
end

local function say(wv, key: string, x: number, y: number)
	local s = (wv.ctx.words or {})[key]
	if s and wv.ctx.float then
		wv.ctx.float(s, x, y)
	end
end

function WhaleView.event(wv, e)
	local bv = wv.bv
	local k = e.k
	local m = mobOf(bv, e.mob)
	local x, y = 0, 0
	if m then
		wv.mob = m
		x, y = posOf(m)
	end
	if k == "choke" then
		wv.choke = { t = e.t or 12, till = os.clock() + (e.t or 12), n = 1, up = e.up or 6, at = os.clock() }
		say(wv, "choke", x, y - hOf(m) - 34)
		if bv.sound then
			bv:sound("boss_boom")
		end
	elseif k == "gauge" then
		if wv.choke then
			wv.choke.n = e.n or wv.choke.n
			if e.t then
				wv.choke.till = os.clock() + e.t
			end
		end
	elseif k == "clear" then
		wv.choke = nil
		bv.fx.shards(x, y - hOf(m), 18, TEAL, { kind = "dot", up = 160, speed = 60 })
		bv.fx.shards(x, y - hOf(m), 10, SAND, { kind = "mix", up = 120, speed = 80 })
		say(wv, "clear", x, y - hOf(m) - 34)
	elseif k == "burst" then
		wv.choke = nil
		for _, p in (if wv.ctx.people then wv.ctx.people() else {}) do
			bv.fx.shards(p.x, p.y - 6, 12, SAND, { kind = "mix", up = 90, speed = 90 })
		end
		say(wv, "burst", x, y - hOf(m) - 34)
		if bv.sound then
			bv:sound("boss_slam")
		end
	elseif k == "back" then
		wv.choke = nil
	end
end

return WhaleView
