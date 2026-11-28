-- 각성기(Lv.150 — 공방 design/jobs.js의 AWAKEN · AWAKEN.looks)가 같이 쓰는 것 — 공방 dino-workshop/js/lune/kits/origin.js를 줄마다 옮긴 것.
--  2026-11-15 다시(사용자: "왜 다 같은 형식으로 이상한 장면식으로 만들었는지? 캐릭터마다 특성도 없고 이펙트 성의도없고"):
--   예전의 같은 뼈대(검은 띠 · 내 그림을 키운 그림자 · 코드로 그린 유리 금 → 깨짐)는 뺐다. 같이 쓰는 것은 스킬 이름 띄우기(begin) · 판정(hitAll) · 화면 깨기(breakSpec)의 꼴뿐 —
--   무엇이 나오고 화면이 어떻게 깨지는지는 직업마다(kits/<직업>.luau의 각성기 · 그림은 Codex 시안을 옮긴 것 — 공방 tools/build_lune_origin.py → 캐릭터 그림판 or_*).
--  판정은 화면에 보이는 둘레(BOX — 앞뒤 200 · 위 150 · 아래 60도트). 무적 · 보스에서 한 번은 서버가 정한다(sim/awaken.luau — combat.generated cast의 guard)
local floor, min, max, abs, ceil, round = math.floor, math.min, math.max, math.abs, math.ceil, math.round

local Origin = {}
local VW, VH = 384, 216 -- 게임 화면(도트 — config/game.luau의 VIEW_W · VIEW_H)
Origin.VW, Origin.VH = VW, VH
Origin.BOX = { from = -200, to = 200, up = 150, down = 60 }
Origin.LIFE = 4.4 -- 무적(= combat.generated cast의 guard)

-- 화면(카메라)의 왼쪽 위(서버는 0, 0 — 그림만 쓴다)
function Origin.camOf(g)
	local c = g.cam
	if c == nil then
		return { x = g.x - VW / 2, y = g.y - VH / 2 - 30 }
	end
	return c
end

-- 전체를 같은 판정으로 친다(몫 w)
function Origin.hitAll(g, w: number, o)
	local B = Origin.BOX
	return g.hit(B.from, B.to, B.up, B.down, w, o or {})
end

-- 시작: 스킬 이름(화면 위 가운데의 글 — client/lune/originBanner.luau)
function Origin.begin(g, name: string)
	if g.banner then
		g.banner(name)
	end
end

-- 화면 깨기의 꼴(직업마다 — 공방 luneTab.js의 breakFx · client/lune/cast.luau의 Cast:breakScreen이 이 꼴대로 그 순간의 화면을 조각내 움직인다)
--  kind: "vsplit"(액시온 — 세로로 갈라져 어긋남) · "bands"(리븐 — 가로 띠 여럿이 엇갈려 미끄러짐) · "maw"(리퍼 — 사선을 따라 계단처럼 위아래로 벌어져 저승이 보임)
--        "crystal"(무니 — 수정 조각처럼 칸칸이 깨져 떨어짐) · "sky"(살라맨더 — 하늘이 덩어리로 무너져 떨어짐)
--  sx, sy = 화면 위의 자리(도트) · 돌려주는 것 { life, mode = "shift" | "fall", gap, pieces = { { x, y, w, h, at(t) → dx, dy, edges = { { x, y, w, h, c, a(t) } } } } }
local MAW = { slope = -95 / 145, push = 11, n = 5, gap = 0x12161c } -- 리퍼의 틈: 기울기(찢어진 틈 그림 or_rp_tear와 같다 — 오른쪽으로 갈수록 위) · 벌어지는 점
Origin.MAW = MAW
local function ease(t: number, life: number, o: number, h: number): number
	local k = t / life
	if k < o then
		return k / o
	elseif k < h then
		return 1
	end
	return max(0, 1 - (k - h) / (1 - h))
end
local function one()
	return 1
end
function Origin.breakSpec(kind: string, sx: number, sy: number, tone)
	if kind == "vsplit" then
		local life = 0.75
		local cx = round(max(60, min(VW - 60, sx)))
		local function on(t)
			return ease(t, life, 0.12, 0.7)
		end
		return { life = life, mode = "shift", gap = 0x05070a, pieces = {
			{ x = 0, y = 0, w = cx, h = VH, at = function(t)
				return -round(12 * on(t)), -round(7 * on(t))
			end, edges = { { x = cx - 3, y = 0, w = 3, h = VH, c = tone.n, a = on }, { x = cx - 1, y = 0, w = 1, h = VH, c = tone.w, a = on } } },
			{ x = cx, y = 0, w = VW - cx, h = VH, at = function(t)
				return round(12 * on(t)), round(7 * on(t))
			end, edges = { { x = 0, y = 0, w = 3, h = VH, c = tone.n, a = on }, { x = 0, y = 0, w = 1, h = VH, c = tone.w, a = on } } },
		} }
	elseif kind == "bands" then
		local life, n = 0.9, 5
		local bh = ceil(VH / n)
		local pieces = {}
		for i = 0, n - 1 do
			local d = if i % 2 == 1 then 1 else -1
			local y = i * bh
			local h = min(bh, VH - y)
			local function on(t)
				return ease(max(0, t - i * 0.05), life - 0.2, 0.15, 0.7)
			end
			table.insert(pieces, { x = 0, y = y, w = VW, h = h, at = function(t)
				return d * round(22 * on(t)), 0
			end, edges = if i > 0 then { { x = 0, y = 0, w = VW, h = 2, c = tone.n, a = on }, { x = 0, y = 0, w = VW, h = 1, c = tone.w, a = on } } else {} })
		end
		return { life = life, mode = "shift", gap = 0x05070a, pieces = pieces }
	elseif kind == "maw" or kind == "mawL" then
		-- 찢어진 틈과 같은 사선(maw = 오른쪽 위로 · mawL = 왼쪽 위로 — 기울기 MAW.slope)을 따라 세로 칸 넷이 계단처럼 위아래로 벌어진다 — 틈은 칠흑(분홍 테두리 — 저승)
		local sg = if kind == "mawL" then -1 else 1
		local life, n = 1.0, MAW.n
		local cw = ceil(VW / n)
		local function on(t)
			return ease(t, life, 0.18, 0.72)
		end
		local pieces = {}
		for i = 0, n - 1 do
			local x = i * cw
			local w = min(cw, VW - x)
			local cy = round(max(30, min(VH - 30, sy + sg * MAW.slope * (x + w / 2 - sx))))
			table.insert(pieces, { x = x, y = 0, w = w, h = cy, at = function(t)
				return -sg * round(MAW.push * 0.55 * on(t)), -round(MAW.push * 0.84 * on(t))
			end, edges = { { x = 0, y = cy - 3, w = w, h = 3, c = tone.n, a = on }, { x = 0, y = cy - 1, w = w, h = 1, c = tone.w, a = on } } })
			table.insert(pieces, { x = x, y = cy, w = w, h = VH - cy, at = function(t)
				return sg * round(MAW.push * 0.55 * on(t)), round(MAW.push * 0.84 * on(t))
			end, edges = { { x = 0, y = 0, w = w, h = 3, c = tone.n, a = on }, { x = 0, y = 0, w = w, h = 1, c = tone.w, a = on } } })
		end
		return { life = life, mode = "shift", gap = MAW.gap, pieces = pieces }
	elseif kind == "crystal" then
		local life, crack = 1.5, 0.22
		local ROWS, COLS = { { 0, 92 }, { 92, VH } }, { { 0, 118, 262, VW }, { 0, 150, 246, VW } } -- 줄마다 나누는 자리가 어긋난다
		local function lit(t)
			return if t < crack then t / crack else max(0, 1 - (t - crack) / 0.4)
		end
		local function rim(t)
			return if t > crack then 1 else 0
		end
		local pieces = {}
		for r = 1, #ROWS do
			for c = 1, #COLS[r] - 1 do
				local x, y = COLS[r][c], ROWS[r][1]
				local w, h = COLS[r][c + 1] - x, ROWS[r][2] - y
				local mx, my = x + w / 2, y + h / 2
				local dly = crack + 0.06 * min(2, math.sqrt((mx - sx) ^ 2 + (my - sy) ^ 2) / 120)
				local vx = (if mx < sx then -1 else 1) * (14 + 8 * abs(mx - sx) / 60)
				table.insert(pieces, { x = x, y = y, w = w, h = h, at = function(t)
					local u = max(0, t - dly)
					return round(vx * u), round(-30 * u + 0.5 * 520 * u * u)
				end, edges = {
					{ x = 0, y = 0, w = w, h = 1, c = tone.w, a = lit }, { x = 0, y = h - 1, w = w, h = 1, c = tone.w, a = lit },
					{ x = 0, y = 0, w = 1, h = h, c = tone.w, a = lit }, { x = w - 1, y = 0, w = 1, h = h, c = tone.w, a = lit },
					{ x = 0, y = 0, w = w, h = 2, c = tone.l, a = rim }, { x = 0, y = h - 2, w = w, h = 2, c = tone.n, a = rim },
					{ x = 0, y = 0, w = 2, h = h, c = tone.l, a = rim }, { x = w - 2, y = 0, w = 2, h = h, c = tone.n, a = rim },
				} })
			end
		end
		return { life = life, mode = "fall", pieces = pieces }
	elseif kind == "sky" then
		local life = 1.4
		local widths, heights = { 70, 92, 64, 88, 70 }, { 96, 78, 104, 84, 92 }
		local pieces = {}
		local x = 0
		for i, w0 in widths do
			local w = if i == #widths then VW - x else w0
			local h = heights[i]
			local mx = x + w / 2
			local dly = 0.05 + abs(mx - sx) / VW * 0.3
			local vx = (if mx < sx then -1 else 1) * 10
			table.insert(pieces, { x = x, y = 0, w = w, h = h, at = function(t)
				local u = max(0, t - dly)
				return round(vx * u), round(0.5 * 600 * u * u)
			end, edges = {
				{ x = 0, y = h - 3, w = w, h = 3, c = tone.n, a = one }, { x = 0, y = h - 1, w = w, h = 1, c = tone.w, a = one }, -- (아래 가장자리만 불빛 — 옆까지 두르면 상자처럼 보인다)
			} })
			x += w
		end
		return { life = life, mode = "fall", pieces = pieces }
	end
	return nil
end

return Origin
