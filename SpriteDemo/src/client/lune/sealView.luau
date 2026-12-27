-- 잠든 첫 용의 기믹 「만월의 숨」 · 「마지막 한 수」(2026-11-14 — 서버 sim/sealgim.luau가 보내는 "Gim" 신호)를 화면에 그린다.
--  · moon: 방 전체가 옅은 보랏빛 예고(바닥에서 위로) · 무덤돌 그림자 셋(safe)만 어두운 칸으로 비운다(끝 1초는 깜박) · 바 아래 「만월 — 무덤돌 그림자 속으로! n초」 →
--    moonhit: 그림자 밖 곳곳에 내리꽂히는 달빛 커튼(fx_moonfall) · 그 뒤 바 아래 「만월까지 n초」
--  · open: 큰 말 「심장이 열렸다 — 각성기를 심장에!」 · 용의 머리 위에 봉인 칸(need개 — 찬 칸은 보랏빛) · 바 아래 「봉인 n/need · t초」
--  · seal: 「(이름)의 마지막 한 수!」 · sealed: 봉인의 고리(fx_seal) + 「첫 용이 다시 물 밑에 묶였다」 · fail: 「봉인이 풀렸다 — 첫 용이 날뛴다」
--  · 검은 맥박(2026-11-27 — 회복 금지): pulse = 큰 말 「검은 맥박 — 달빛 줄기에 핏줄을 태워라!」 · 심장에서 핏줄이 붙은 사람마다 검보랏 점선(사람 → 심장으로 빛 알갱이가 흐른다 · 마실 때 밝게) ·
--    바 아래 줄 「회복 불가 · 핏줄 n · t초」 / beam = 그 자리에 위에서 내려오는 가는 빛(예고 warn초 · 깜박) → 너비 w의 달빛 기둥(lit초 — 바닥에 빛 고리) /
--    burn = 「핏줄이 끊어졌다」(그 사람 머리 위) · choke = 「핏줄이 다 끊어졌다 — 심장이 멎었다!」 + 바 아래 「멎은 심장 · t초」 · gorge = 「잔재가 n명의 숨을 마셨다」
--  말(words)은 설계의 gimmick.words(영문은 lang) — {t} = 남은 초 · {n} · {need} = 찬 칸 · 칸 · {name} = 맞힌 사람
local Kit = require(script.Parent.bossViewKit) -- 보스 화면이 같이 쓰는 작은 셈(한 곳 — 2026-12-13 S744)
local floor, max, sin = math.floor, math.max, math.sin

local SealView = {}
local VIOLET = { d = 0x6a35c4, n = 0xb47cff, l = 0xe6d2ff, w = 0xffffff }
local ROCK = { d = 0x232931, n = 0x393e46 }
local VEIN = { d = 0x2a1446, n = 0x6a35c4 } -- 검은 핏줄(검보랏 — 보스의 보랏빛보다 어둡게)
local MOON = { d = 0x9fc6e8, n = 0xdff3ff, w = 0xffffff } -- 달빛 줄기(차가운 흰빛 — 보랏빛 기믹과 다른 빛깔: 「여기가 살 자리」)

-- 지금 화면의 사람들(나 · 같은 방의 다른 사람) — boot가 준다
local function people(sv)
	local ok, list = pcall(function()
		return sv.ctx.people and sv.ctx.people() or {}
	end)
	return if ok and typeof(list) == "table" then list else {}
end

-- 점선(검은 핏줄): (ax, ay) → (bx, by) · 3점마다 2x2 · 흐르는 빛 알갱이(f = 0 ~ 1: 사람 → 심장)
local function veinLine(c, ax: number, ay: number, bx: number, by: number, f: number, bright: boolean)
	local dx, dy = bx - ax, by - ay
	local len = math.sqrt(dx * dx + dy * dy)
	local n = math.max(1, floor(len / 3))
	c:alpha(if bright then 0.95 else 0.8)
	for i = 0, n do
		local k = i / n
		c:style(if i % 4 == 0 then VEIN.n else VEIN.d)
		c:rect(floor(ax + dx * k), floor(ay + dy * k), 2, 2)
	end
	for j = 0, 2 do -- 빛 알갱이 셋(사람 쪽에서 심장 쪽으로)
		local k = (f + j / 3) % 1
		c:style(if bright then VIOLET.w else VIOLET.n)
		c:rect(floor(ax + dx * k) - 1, floor(ay + dy * k) - 1, 3, 3)
	end
	c:alpha(1)
end

local mobOf = Kit.mobOf
local bossOf = Kit.bossOf
local whoOf = Kit.whoOf
local hOf = Kit.hOf
local function floorY(bv): number
	local m = bossOf(bv)
	return (m and m.info and m.info.y) or 176
end

-- ctx = { words(설계의 gimmick.words) · float(글, x, y) · every(만월의 사이 — 초) }
function SealView.new(bv, ctx)
	local sv = { bv = bv, ctx = ctx, moonAt = 0, moonT = 0, safe = nil, w = 40, nextMoon = nil, heartTill = 0, n = 0, need = 0, noted = false, pulse = nil, beams = {}, chokeTill = 0, beatAt = 0 }
	bv.fx.add(1e9, function(c)
		local W = sv.ctx.words or {}
		local now = os.clock()
		local fy = floorY(bv)
		local text
		-- 달빛 줄기: 예고(위에서 내려오는 가는 빛 · 깜박) → 빛기둥(바닥에 빛 고리)
		for i = #sv.beams, 1, -1 do
			local b = sv.beams[i]
			local age = now - b.at
			if age > b.warn + b.lit then
				table.remove(sv.beams, i)
				continue
			end
			local top = fy - 260
			if age < b.warn then
				local k = age / max(0.1, b.warn)
				local reach = floor(260 * k) -- (빛이 위에서 바닥까지 내려온다)
				c:alpha(if floor(age * 10) % 2 == 0 then 0.75 else 0.45)
				c:style(MOON.n)
				c:rect(floor(b.x - 1), top, 2, reach)
				c:alpha(0.5)
				c:style(MOON.d)
				c:rect(floor(b.x - b.w / 2), fy - 1, floor(b.w), 1) -- 바닥에 설 자리
			else
				local left = b.warn + b.lit - age
				local fade = if left < 0.4 then left / 0.4 else 1
				local half = floor(b.w / 2)
				c:alpha(0.22 * fade)
				c:style(MOON.n)
				c:rect(floor(b.x - half), top, half * 2, 260)
				c:alpha(0.4 * fade)
				c:style(MOON.w)
				c:rect(floor(b.x - half / 2), top, half, 260)
				c:alpha(0.9 * fade)
				c:style(MOON.w)
				c:rect(floor(b.x - half), top, 1, 260)
				c:rect(floor(b.x + half - 1), top, 1, 260)
				c:style(MOON.n)
				c:rect(floor(b.x - half - 2), fy - 2, half * 2 + 4, 2)
			end
			c:alpha(1)
		end
		-- 검은 맥박: 심장 → 핏줄이 붙은 사람마다 점선 · 바 아래 줄
		local P = sv.pulse
		if P and now < P.till then
			local m = bossOf(bv)
			if m then
				local hx, hy = floor((m.x or 0) + 0.5), floor(fy - hOf(m) * 0.55)
				local bright = now - sv.beatAt < 0.35
				for _, p in people(sv) do
					if P.who[p.id] or P.who[tostring(p.id)] then
						veinLine(c, p.x, p.y - 14, hx, hy, (now * 0.9) % 1, bright)
					end
				end
				-- 심장 둘레의 고리(뛸 때 커진다)
				local r = if bright then 9 else 6
				c:alpha(0.7)
				c:style(VEIN.n)
				c:rect(hx - r, hy - r, r * 2, 1)
				c:rect(hx - r, hy + r, r * 2, 1)
				c:rect(hx - r, hy - r, 1, r * 2)
				c:rect(hx + r, hy - r, 1, r * 2 + 1)
				c:alpha(1)
				if W.veins then
					local cnt = 0
					for _ in P.who do
						cnt += 1
					end
					text = string.gsub(string.gsub(W.veins, "{n}", tostring(cnt)), "{t}", tostring(math.ceil(P.till - now)))
				end
			end
		elseif sv.chokeTill > now and W.chokeLeft then
			text = string.gsub(W.chokeLeft, "{t}", tostring(math.ceil(sv.chokeTill - now)))
		end
		-- 만월의 예고: 방 전체가 보랏빛 · 무덤돌 그림자만 비운다
		local left = sv.moonAt + sv.moonT - now
		if sv.safe and left > 0 then
			local lo, hi = floor(bv.lo or 0), floor(bv.hi or 768)
			local k = 1 - left / max(0.1, sv.moonT)
			local blink = left < 1 and floor(left * 10) % 2 == 0
			local half = floor(sv.w / 2)
			local x = lo
			local cuts = table.clone(sv.safe)
			table.sort(cuts)
			c:alpha(0.22 + 0.22 * k) -- (방이 보랏빛이라 진하게)
			c:style(if blink then VIOLET.l else VIOLET.n)
			for _, sx in cuts do
				local a = floor(sx - half)
				if a > x then
					c:rect(x, fy - 110, a - x, 110)
				end
				x = max(x, floor(sx + half))
			end
			if hi > x then
				c:rect(x, fy - 110, hi - x, 110)
			end
			-- 무덤돌 그림자: 어두운 칸과 보랏빛 테두리
			for _, sx in cuts do
				local a = floor(sx - half)
				c:alpha(0.45)
				c:style(ROCK.d)
				c:rect(a, fy - 110, sv.w, 110)
				c:alpha(0.9)
				c:style(if blink then VIOLET.w else VIOLET.l)
				c:rect(a, fy - 110, 1, 110)
				c:rect(a + sv.w - 1, fy - 110, 1, 110)
				c:rect(a, fy - 1, sv.w, 1)
			end
			c:alpha(1)
			if W.moon then
				text = string.gsub(W.moon, "{t}", tostring(math.ceil(left)))
			end
		end
		-- 열린 심장: 머리 위의 봉인 칸 · 바 아래 줄
		local hl = sv.heartTill - now
		if hl > 0 then
			local m = bossOf(bv)
			if m and sv.need > 0 then
				local cx, top = floor((m.x or 0) + 0.5), floor(fy - hOf(m) - 44) -- (일어선 몸 · 큰 말보다 위)
				local gap = 16
				local x0 = cx - floor((sv.need - 1) * gap / 2)
				for i = 1, sv.need do
					local x = x0 + (i - 1) * gap
					local on = i <= sv.n
					local pulse = if on then 1 else 0.6 + 0.4 * sin(now * 6 + i)
					c:alpha(pulse)
					c:style(VIOLET.d) -- 칸의 테(보랏빛) · 속(빈 칸 = 어둡게 · 찬 칸 = 보랏빛과 흰 빛)
					c:rect(x - 6, top - 6, 13, 13)
					c:style(if on then VIOLET.l else VIOLET.n)
					c:rect(x - 5, top - 5, 11, 11)
					c:style(if on then VIOLET.n else ROCK.d)
					c:rect(x - 4, top - 4, 9, 9)
					if on then
						c:style(VIOLET.w)
						c:rect(x - 2, top - 2, 3, 3)
					end
				end
				c:alpha(1)
			end
			if W.seal then
				text = string.gsub(string.gsub(string.gsub(W.seal, "{n}", tostring(sv.n)), "{need}", tostring(sv.need)), "{t}", tostring(math.ceil(hl)))
			end
		elseif not text and sv.nextMoon and sv.nextMoon > now and W.moonIn then
			text = string.gsub(W.moonIn, "{t}", tostring(math.ceil(sv.nextMoon - now)))
		end
		if text then
			sv.noted, bv.note = true, text
		elseif sv.noted then
			sv.noted, bv.note = false, nil
		end
	end)
	return sv
end

local function say(sv, text: string?, x: number, y: number)
	if text and text ~= "" and sv.ctx.float then
		sv.ctx.float(text, x, y)
	end
end

local function burst(bv, clip: string, x: number, y: number)
	if not bv.fx.sprite(whoOf(bv) or "", clip, x, y, 1, {}) then
		bv.fx.shards(x, y - 20, 10, VIOLET, { kind = "dot", up = 80, speed = 80 })
	end
end

function SealView.event(sv, e)
	local bv = sv.bv
	local W = sv.ctx.words or {}
	local k = e.k
	local m = mobOf(bv, e.mob) or bossOf(bv)
	local x, y = 0, floorY(bv)
	if m then
		x, y = m.x or 0, (m.info and m.info.y) or y
	end
	if k == "wait" then
		if (sv.moonAt + sv.moonT) < os.clock() then -- (예고 중이 아니면)
			sv.nextMoon = os.clock() + (e.t or 0)
		end
	elseif k == "moon" then
		local T = e.T or e.t or 4 -- (T = 예고 전체 · t = 남은 초: 되살아나 다시 받은 것은 그만큼 지난 모습부터 — S870)
		sv.moonAt, sv.moonT, sv.safe, sv.w = os.clock() - (T - (e.t or 4)), T, e.safe, e.w or 40
		sv.nextMoon = nil
		say(sv, W.moonHit, x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_firstdragon_g_moon") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_roar)
		end
	elseif k == "moonhit" then
		-- 그림자 밖 곳곳에 달빛 커튼이 내리꽂힌다
		local lo, hi = floor(bv.lo or 0), floor(bv.hi or 768)
		local half = floor((sv.w or 40) / 2)
		for cx = lo + 32, hi - 16, 64 do
			local inSafe = false
			for _, sx in sv.safe or {} do
				if math.abs(cx - sx) <= half + 16 then
					inSafe = true
				end
			end
			if not inSafe then
				burst(bv, "fx_moonfall", cx, y)
			end
		end
		sv.safe = nil
		sv.nextMoon = if sv.ctx.every then os.clock() + sv.ctx.every else nil
		if bv.sound then
			bv:sound("bs_firstdragon_g_moonfall") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_boom)
		end
	elseif k == "open" then
		sv.heartTill, sv.n, sv.need = os.clock() + (e.t or 30), 0, e.need or 1
		sv.safe = nil
		sv.nextMoon = nil -- (심장이 열린 동안 만월 시계는 멈춘다 — 다시 돌면 서버가 남은 초를 바로 보낸다: S870)
		say(sv, W.open, x, y - hOf(m) - 40)
		if bv.sound then
			bv:sound("bs_firstdragon_g_open") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_roar)
		end
	elseif k == "seal" then
		sv.n, sv.need = e.n or sv.n, e.need or sv.need
		say(sv, W.sealOne and e.name and (string.gsub(W.sealOne, "{name}", e.name)), x, y - hOf(m) - 50)
		if bv.sound then
			bv:sound("bs_firstdragon_g_seal") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_slam)
		end
	elseif k == "sealed" then
		sv.heartTill = 0
		burst(bv, "fx_seal", x, y - floor(hOf(m) / 2))
		say(sv, W.sealed, x, y - hOf(m) - 40)
	elseif k == "fail" then
		sv.heartTill = 0
		say(sv, W.fail, x, y - hOf(m) - 40)
		if bv.sound then
			bv:sound("bs_firstdragon_g_fail") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_roar)
		end
	-- 검은 맥박(2026-11-27 — 회복 금지)
	elseif k == "pulse" then
		local who = {}
		for _, id in e.who or {} do
			who[id] = true
		end
		sv.pulse, sv.beams, sv.chokeTill = { till = os.clock() + (e.t or 16), who = who }, {}, 0
		sv.nextMoon = sv.nextMoon and sv.nextMoon + (e.tell or 0) -- 맥박이 시작되는 동안 만월 시계는 서버에서 멈춰 있다 → 화면의 초도 그만큼 미룬다(2026-12-27 S870 — 「5초였다가 10초로」)
		say(sv, W.pulse, x, y - hOf(m) - 30)
		if bv.sound then
			bv:sound("bs_firstdragon_g_pulse") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_roar)
		end
	elseif k == "beam" then
		table.insert(sv.beams, { x = e.x or x, at = os.clock() - (e.age or 0), warn = e.warn or 1.2, lit = e.lit or 2.4, w = e.w or 36 })
	elseif k == "burn" then
		if sv.pulse then
			sv.pulse.who[e.who] = nil
		end
		local px, py = e.x or x, y
		for _, p in people(sv) do
			if p.id == e.who or tostring(p.id) == tostring(e.who) then
				px, py = p.x, p.y
			end
		end
		say(sv, W.burn, px, py - 46)
		bv.fx.shards(px, py - 14, 8, { d = MOON.d, n = MOON.n, l = MOON.w, w = MOON.w }, { kind = "dot", up = 60, speed = 60 })
	elseif k == "drink" then
		sv.beatAt = os.clock() -- (핏줄이 밝게 — 심장이 마셨다)
	elseif k == "choke" then
		sv.pulse = nil
		sv.chokeTill = os.clock() + (e.t or 6)
		sv.nextMoon = sv.nextMoon and sv.nextMoon + (e.t or 6) -- (심장이 멎은 동안에도 만월 시계는 멈춘다 — 위와 같다)
		say(sv, W.choke, x, y - hOf(m) - 40)
		if bv.sound then
			bv:sound("bs_firstdragon_g_choke") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_boom)
		end
	elseif k == "gorge" then
		sv.pulse = nil
		say(sv, W.gorge and (string.gsub(W.gorge, "{n}", tostring(e.n or 0))), x, y - hOf(m) - 40)
		if bv.sound then
			bv:sound("bs_firstdragon_g_gorge") -- 이 보스만의 소리(2026-12-14 S758 — 그 앞: boss_roar)
		end
	elseif k == "pulseOff" then
		sv.pulse, sv.chokeTill = nil, 0
	end
end

return SealView
