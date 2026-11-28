-- 종지기의 기믹 「멈춘 시각」(2026-11-14 — 서버 sim/clockgim.luau가 보내는 "Gim" 신호)을 화면에 그린다.
--  · hide: 종지기가 사라진 자리에 톱니의 소용돌이(fx_vanish) · 큰 말 「시계 속으로 숨었다 — 바늘이 가리키는 상자를 부숴라!」 · 바 아래 줄 「태엽 상자 n · t초」(bv.note)
--  · box: 부서진 상자 자리에 톱니와 나뭇조각(fx_box) / out: 다시 톱니의 소용돌이 + 「시계에서 떨어졌다!」 / heal: 「멈춘 시각 — 체력을 되찾았다」
--  2026-11-27 더했다(사용자 "… 패턴도 독창적인 기막과 파훼하는 재미가 있어야해"):
--  · hand: 바늘이 가리키는 상자 위에 금빛 시곗바늘(아래를 가리킨다)과 그 상자의 남은 시간 띠 — 다른 상자는 맞지 않는다
--  · rewind(거꾸로 도는 바늘): 바닥의 자명종 자리마다 금빛 기둥(끝에 깜박인다) · 사람마다(나 · 같은 방의 다른 사람) lag초 전의 자리에 「잔상」(금빛 테두리 + 「3초 전」) ·
--    바 아래 줄 「되감기까지 n초」 · rewound: 자명종 자리마다 터짐 + 「시각이 되감겼다」 · last: 쓰러지며 「…시각을… 알린다.」
--  말(words)은 설계의 gimmick.words(영문은 lang) — {n} = 남은 상자 · {t} = 남은 초
local floor, max, min = math.floor, math.max, math.min

local ClockView = {}
local GOLD = { d = 0xb9771a, n = 0xffc23e, l = 0xffe7a3, w = 0xffffff }

local function mobOf(bv, id)
	for _, b in bv.list do
		if b.m.id == id then
			return b.m
		end
	end
	return nil
end
local function whoOf(bv): string?
	local b = bv.list[1]
	return b and b.m.sprite and b.m.sprite.who or nil
end
local function posOf(m): (number, number)
	return m.x or 0, (m.info and m.info.y) or 0
end
local function hOf(m): number
	local S = m and m.def and m.def.story
	return (S and S.body and S.body[2]) or 70
end

-- ctx = { words(설계의 gimmick.words) · float(글, x, y) · people() → { { id, x, y, me } … }(나와 같은 방의 사람들 — 잔상) }
function ClockView.new(bv, ctx)
	local cv = { bv = bv, ctx = ctx, till = 0, left = 0, noted = false, hand = nil, rw = nil }
	bv.fx.add(1e9, function(c)
		local W = cv.ctx.words or {}
		local now = os.clock()
		local text = nil
		-- 숨은 동안: 「태엽 상자 n · t초」 · 바늘이 가리키는 상자
		local t = cv.till - now
		if t > 0 then
			if W.left then
				text = string.gsub(W.left, "{n}", tostring(cv.left))
				text = string.gsub(text, "{t}", tostring(math.ceil(t)))
			end
			local hd = cv.hand
			if hd and now < hd.till then
				local x, y = hd.x, hd.y
				local bob = floor(math.sin(now * 8) * 2)
				c:alpha(1)
				c:style(GOLD.d)
				c:rect(floor(x - 1), y - 62 + bob, 3, 18)
				c:style(GOLD.l)
				c:rect(floor(x), y - 62 + bob, 1, 18)
				for i = 0, 4 do -- 바늘 끝(아래를 가리키는 삼각)
					c:style(if i == 0 then GOLD.w else GOLD.n)
					c:rect(floor(x - 4 + i), y - 44 + bob + i, 9 - i * 2, 1)
				end
				local f = max(0, min(1, (hd.till - now) / max(0.1, hd.t)))
				c:style(0x232931)
				c:rect(floor(x - 13), y - 70 + bob, 26, 4)
				c:style(GOLD.n)
				c:rect(floor(x - 12), y - 69 + bob, max(1, floor(24 * f + 0.5)), 2)
			end
		end
		-- 거꾸로 도는 바늘: 자명종 자리 · 잔상
		local rw = cv.rw
		if rw then
			local left = rw.till - now
			if left > 0 then
				if W.rewindLeft then
					text = string.gsub(W.rewindLeft, "{t}", tostring(math.ceil(left)))
				end
				local blink = left < 1 and floor(left * 10) % 2 == 0
				for _, sx in rw.spots do
					c:alpha(if blink then 0.45 else 0.24)
					c:style(if blink then GOLD.l else GOLD.n)
					c:rect(floor(sx - rw.r), rw.y - 120, floor(rw.r * 2), 120)
					c:alpha(0.95)
					c:style(GOLD.l)
					c:rect(floor(sx - rw.r), rw.y - 1, floor(rw.r * 2), 1)
					-- 자명종(바닥의 작은 시계)
					c:style(GOLD.d)
					c:rect(floor(sx - 4), rw.y - 9, 9, 8)
					c:style(GOLD.w)
					c:rect(floor(sx - 3), rw.y - 8, 7, 6)
					c:style(GOLD.d)
					c:rect(floor(sx), rw.y - 7, 1, 3)
					c:rect(floor(sx), rw.y - 5, 2, 1)
				end
				-- 잔상: lag초 전의 자리(사람마다 적어 둔 자리에서)
				local people = if cv.ctx.people then cv.ctx.people() else {}
				local at = now - rw.lag
				for _, p in people do
					local list = rw.hist[p.id]
					if not list then
						list = {}
						rw.hist[p.id] = list
					end
					local last = list[#list]
					if not last or now - last.t >= 0.05 then
						table.insert(list, { t = now, x = p.x, y = p.y })
					end
					local g = list[1]
					for _, s in list do
						if s.t <= at then
							g = s
						end
					end
					if g then
						local gx, gy = floor(g.x), floor(g.y)
						c:alpha(0.2)
						c:style(GOLD.l)
						c:rect(gx - 6, gy - 20, 12, 20)
						c:alpha(0.9)
						c:style(if p.me then GOLD.w else GOLD.n)
						c:rect(gx - 6, gy - 20, 12, 1)
						c:rect(gx - 6, gy - 1, 12, 1)
						c:rect(gx - 6, gy - 20, 1, 20)
						c:rect(gx + 5, gy - 20, 1, 20)
						if p.me then
							-- 내 잔상: 머리 위에 거꾸로 도는 작은 시곗바늘(누구의 것인지 — 다른 사람의 잔상은 테두리만)
							local a = -now * 6
							c:style(GOLD.w)
							c:rect(gx, gy - 27, 1, 1)
							c:rect(gx + floor(math.cos(a) * 3 + 0.5), gy - 27 + floor(math.sin(a) * 3 + 0.5), 1, 1)
						end
					end
				end
			else
				cv.rw = nil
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

local function say(cv, key: string, x: number, y: number)
	local W = cv.ctx.words or {}
	if W[key] and cv.ctx.float then
		cv.ctx.float(W[key], x, y)
	end
end

local function burst(bv, clip: string, x: number, y: number)
	if not bv.fx.sprite(whoOf(bv) or "", clip, x, y, 1, {}) then
		bv.fx.shards(x, y - 20, 8, GOLD, { kind = "dot", up = 70, speed = 70 })
	end
end

function ClockView.event(cv, e)
	local bv = cv.bv
	local k = e.k
	local m = mobOf(bv, e.mob)
	local x, y = 0, 0
	if m then
		x, y = posOf(m)
	end
	if k == "hide" then
		cv.till, cv.left = os.clock() + (e.t or 20), e.n or 4
		burst(bv, "fx_vanish", x, y)
		say(cv, "hide", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("boss_roar")
		end
	elseif k == "hand" then
		cv.hand = { x = e.x or x, y = y, t = e.t or 3, till = os.clock() + (e.t or 3) }
	elseif k == "box" then
		cv.left = max(0, e.left or 0)
		burst(bv, "fx_box", e.x or x, e.y or y)
	elseif k == "out" then
		cv.till, cv.hand = 0, nil
		burst(bv, "fx_vanish", x, y)
		say(cv, "out", x, y - hOf(m) - 30)
	elseif k == "heal" then
		cv.till, cv.hand = 0, nil
		burst(bv, "fx_vanish", x, y)
		say(cv, "heal", x, y - hOf(m) - 30)
	elseif k == "back" then
		cv.till, cv.hand = 0, nil
	elseif k == "rewind" then
		cv.rw = { till = os.clock() + (e.t or 5), lag = e.lag or 3, spots = e.spots or {}, r = e.r or 22, y = y, hist = {} }
		say(cv, "rewind", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("boss_roar")
		end
	elseif k == "rewound" then
		local spots = e.spots or (cv.rw and cv.rw.spots) or {}
		cv.rw = nil
		for _, sx in spots do
			bv.fx.shards(sx, y - 12, 8, GOLD, { kind = "dot", up = 120, speed = 90 })
		end
		say(cv, "rewound", x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("boss_slam")
		end
	elseif k == "last" then
		say(cv, "last", x, y - hOf(m) - 30)
	end
end

return ClockView
