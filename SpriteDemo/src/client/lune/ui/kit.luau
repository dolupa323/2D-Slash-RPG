-- 게임 세계의 부품 — 게임 화면(384x216)의 굵은 도트로 그리는 것: 장비 그림(땅에 떨어진 것 · 주민 머리 위의 표시) · 떨어진 돈과 달가루 · 피해 숫자.
--  화면의 글씨와 틀(판 · 칸 · 단추 · 창)은 여기 것이 아니다 — 화면 틀의 고운 격자에 그리는 ui/ui.luau를 쓴다.
--  부품 그림 한 장(ui_kit.png)과 그 자리 · 색은 shared/lune/data/kit.generated.luau — 공방의 tools/build_lune_ui.mjs가 짓는다. 여기서 모양을 따로 그리지 않는다.
--  좌표는 게임 화면의 도트.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local KIT = require(lune.data["kit.generated"])
local ASSETS = require(lune.data["assets.generated"])

local Kit = {}
Kit.DATA = KIT
Kit.IMAGE = ASSETS[KIT.image] or ""
Kit.ICON = KIT.icon -- 장비 그림의 한 변(18)
Kit.GROUND = KIT.ground -- 화면에서 땅의 윗면(발밑)의 y
local PARTS = KIT.parts

Kit.COLOR = {}
for name, c in KIT.colors do
	Kit.COLOR[name] = Color3.fromRGB(c[1], c[2], c[3])
end
local C = Kit.COLOR

-- ---------- 그림 ----------
local function image(parent: Instance, name: string, x: number, y: number, w: number, h: number): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.ResampleMode = Enum.ResamplerMode.Pixelated
	label.Image = Kit.IMAGE
	label.Position = UDim2.fromOffset(x, y)
	label.Size = UDim2.fromOffset(w, h)
	label.Parent = parent
	return label
end

-- 그림의 속을 다른 부품으로 바꾼다
function Kit.swap(label: ImageLabel, name: string)
	local p = PARTS[name]
	assert(p, "없는 부품 " .. tostring(name))
	label.ImageRectOffset = Vector2.new(p.x, p.y)
	label.ImageRectSize = Vector2.new(p.w, p.h)
end

-- 부품 하나(떨어진 돈 · 달가루 · 떨어진 장비의 귀퉁이 표시)
function Kit.part(parent: Instance, name: string, x: number, y: number): ImageLabel
	local p = PARTS[name]
	assert(p, "없는 부품 " .. tostring(name))
	local label = image(parent, name, x, y, p.w, p.h)
	Kit.swap(label, name)
	return label
end

-- 부품을 바꿔 끼우는 그림: 이름이 없으면 숨기고, 있으면 그 부품의 크기로 맞춘다(주민 머리 위의 퀘스트 표시 ! · ?)
function Kit.setPart(label: ImageLabel, name: string?)
	label.Visible = name ~= nil
	if name then
		local p = PARTS[name]
		assert(p, "없는 부품 " .. tostring(name))
		label.ImageRectOffset = Vector2.new(p.x, p.y)
		label.ImageRectSize = Vector2.new(p.w, p.h)
		label.Size = UDim2.fromOffset(p.w, p.h)
	end
end

function Kit.partSize(name: string): (number, number)
	local p = PARTS[name]
	return p.w, p.h
end

-- 장비 그림(18x18). 이름은 공방의 아이콘 이름(tools/build_lune_icons.mjs) — 없는 이름이면 빈 그림
function Kit.setIcon(label: ImageLabel, name: string?)
	local sheet = PARTS.icons
	local at = name and sheet.icons[name]
	label.Visible = at ~= nil
	if at then
		label.ImageRectOffset = Vector2.new(sheet.x + at[1], sheet.y + at[2])
		label.ImageRectSize = Vector2.new(sheet.size, sheet.size)
	end
end

function Kit.hasIcon(name: string): boolean
	return PARTS.icons.icons[name] ~= nil
end

function Kit.icon(parent: Instance, name: string?, x: number, y: number): ImageLabel
	local label = image(parent, "Icon", x, y, PARTS.icons.size, PARTS.icons.size)
	Kit.setIcon(label, name)
	return label
end

-- 색 상자(화살 · 땅속을 메우는 바탕)
function Kit.box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?, alpha: number?): Frame
	local f = Instance.new("Frame")
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BackgroundColor3 = color or C.line
	f.BackgroundTransparency = alpha or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

-- 틀만 있는 빈 자리(그 안에 부품을 놓는다)
function Kit.group(parent: Instance, x: number, y: number, w: number, h: number): Frame
	return Kit.box(parent, x, y, w, h, C.line, 1)
end

-- 피해 숫자: 공방 「횡스크롤 시험」 탭의 3x5 점 숫자 그대로(dino-workshop/js/lune/fx.js의 num — 사용자 2026-10-07:
--  "데미지 폰트는 이전 횡스크롤 시험 탭에서 실제 플레이할때의 데미지 출력이랑 동일해야합니다").
--  속에는 색을 입히고, 위 · 아래 · 옆 한 점의 테두리는 늘 같은 어두운 색이다. 틀의 왼쪽 위가 테두리의 왼쪽 위 — width = 글자 수 x 4 + 1.
-- skin = 데미지 스킨의 숫자판(UI 키트의 부품 이름 — 2026-10-29 할로윈의 dmg_halloween · 없으면 보통의 흰 숫자). 스킨의 판은 색이 들어 있다:
--  줄 0 = 보통의 속 · 줄 1 = 크리티컬의 속(crit) · 줄 2 = 테두리 · mark = 숫자 앞의 작은 그림. 색을 입히지 않는다(사라질 때의 흐린 색만 — item:color)
function Kit.dmg(parent: Instance, text: string, color: Color3, skin: string?, crit: boolean?)
	local sk = skin and PARTS[skin]
	if sk and sk.rows == 3 then
		local frame = Kit.group(parent, 0, 0, 1, sk.ch)
		frame.Name = "Dmg"
		local fills = {}
		local x0 = 0
		if sk.mark then
			local m = image(frame, "mark", 0, math.floor((sk.ch - sk.mark[4]) / 2), sk.mark[3], sk.mark[4])
			m.ImageRectOffset = Vector2.new(sk.x + sk.mark[1], sk.y + sk.mark[2])
			m.ImageRectSize = Vector2.new(sk.mark[3], sk.mark[4])
			table.insert(fills, m)
			x0 = sk.mark[3] + 1
		end
		local n = 0
		for i = 1, #text do
			local d = tonumber(text:sub(i, i))
			if d then
				local line = image(frame, "line", x0 + n * sk.adv, 0, sk.cw, sk.ch)
				line.ImageRectOffset = Vector2.new(sk.x + d * sk.cw, sk.y + 2 * sk.ch)
				line.ImageRectSize = Vector2.new(sk.cw, sk.ch)
				local fill = image(frame, "fill", x0 + n * sk.adv, 0, sk.cw, sk.ch)
				fill.ImageRectOffset = Vector2.new(sk.x + d * sk.cw, sk.y + (if crit then sk.ch else 0))
				fill.ImageRectSize = Vector2.new(sk.cw, sk.ch)
				fill.ZIndex = 2
				table.insert(fills, fill)
				n += 1
			end
		end
		local width = x0 + n * sk.adv + 1
		frame.Size = UDim2.fromOffset(width, sk.ch)
		local item = { frame = frame, width = width, height = sk.ch }
		function item.color(_, tint: Color3)
			for _, g in fills do
				g.ImageColor3 = tint
			end
		end
		return item
	end
	local sheet = PARTS.dmg
	local frame = Kit.group(parent, 0, 0, 1, sheet.ch)
	frame.Name = "Dmg"
	local fills = {}
	local n = 0
	for i = 1, #text do
		local d = tonumber(text:sub(i, i))
		if d then
			local line = image(frame, "line", n * sheet.adv, 0, sheet.cw, sheet.ch)
			line.ImageRectOffset = Vector2.new(sheet.x + d * sheet.cw, sheet.y + sheet.ch)
			line.ImageRectSize = Vector2.new(sheet.cw, sheet.ch)
			local fill = image(frame, "fill", n * sheet.adv, 0, sheet.cw, sheet.ch)
			fill.ImageRectOffset = Vector2.new(sheet.x + d * sheet.cw, sheet.y)
			fill.ImageRectSize = Vector2.new(sheet.cw, sheet.ch)
			fill.ImageColor3 = color
			fill.ZIndex = 2
			table.insert(fills, fill)
			n += 1
		end
	end
	local width = n * sheet.adv + 1
	frame.Size = UDim2.fromOffset(width, sheet.ch)
	local item = { frame = frame, width = width, height = sheet.ch }
	function item.color(_, tint: Color3)
		for _, g in fills do
			g.ImageColor3 = tint
		end
	end
	return item
end

-- 피해 숫자를 돌려 쓴다(2026-11-19 밤 — 오래 켜 둘 때의 조사): Kit.dmg는 숫자 하나마다 틀 하나 + 자리마다 그림 둘을 새로 만들고, 화면(effects.luau)이 0.7초 뒤 지웠다.
--  Studio에서 재 보니 일곱 자리 숫자 48개(여덟 줄짜리 스킬로 여섯을 친 한 번)를 만들고 지우는 데 PC에서 16.7밀리초 — 한 장면의 몫을 다 쓴다(폰은 더 느리다).
--  dmgTake(parent, …, pool) = pool에서 쉬는 틀을 꺼내(없으면 만든다) 그 숫자 · 색 · 스킨으로 다시 꾸민다 — 바뀐 것만 다시 적는다 ·
--  dmgFree(item, pool) = 틀을 숨겨 pool에 둔다(DMG_POOL개까지 — 넘으면 지운다). pool은 부르는 쪽의 표다: 쉬는 틀은 그 층(parent)에 붙은 채 숨어 있으므로 층과 같이 살고,
--  층을 치울 때 부르는 쪽이 같이 지운다(effects.luau의 Effects:destroy).
--  모습(자리 · 크기 · 그림의 칸 · 색 · 폭)은 Kit.dmg가 새로 만든 것과 같다 — 자동 검사 172가 숫자 · 스킨 · 크리티컬을 바꿔 가며 하나씩 견준다. Kit.dmg는 그대로 둔다(뽑기 연출의 본보기 숫자).
Kit.DMG_POOL = 96
local WHITE = Color3.new(1, 1, 1)
-- bold = 굵은 숫자판(dmg_bold — 설정 「피해 숫자 모양」의 「솟는 숫자」 · 2026-12-29 S906). 데미지 스킨이 있으면 그 스킨의 숫자판 그대로
-- item:alpha(a) = 비치는 정도(0 또렷 ~ 1 안 보임) — 다시 꺼낼 때 또렷하게 돌아온다
function Kit.dmgTake(parent: Instance, text: string, color: Color3, skin: string?, crit: boolean?, pool: { any }, bold: boolean?)
	local item = table.remove(pool)
	if not item then
		local frame = Kit.group(parent, 0, 0, 1, 1)
		frame.Name = "Dmg"
		item = { frame = frame, pairs = {}, fills = {}, mark = nil, markOf = nil, width = 0, height = 0 }
		function item.color(_, tint: Color3)
			for _, g in item.fills do
				g.ImageColor3 = tint
			end
			item.tinted = true
		end
		function item.alpha(_, a: number)
			if item.clear == a then
				return
			end
			item.clear = a
			for _, pair in item.pairs do
				pair.line.ImageTransparency, pair.fill.ImageTransparency = a, a
			end
			if item.mark then
				item.mark.ImageTransparency = a
			end
		end
	end
	if item.clear and item.clear ~= 0 then
		item:alpha(0)
	end
	local frame = item.frame
	local sk = skin and PARTS[skin]
	if not (sk and sk.rows == 3) then
		sk = nil
	end
	local sheet = sk or (if bold then PARTS.dmg_bold else nil) or PARTS.dmg
	local cw, ch, adv, advs = sheet.cw, sheet.ch, sheet.adv, sheet.advs
	local tinted = item.tinted == true -- 지난번에 흐린 색을 입었다(item:color) — 색을 모두 다시 적는다
	item.tinted = false
	if tinted then -- forget every remembered colour, also of digits that are hidden right now: a digit tinted earlier and shown again two uses later must be re-coloured
		for _, pair in item.pairs do
			pair.color = nil
		end
		item.markWhite = false
	end
	table.clear(item.fills)
	local x0 = 0
	if sk and sk.mark then
		local m = item.mark
		if not m then
			m = image(frame, "mark", 0, 0, 1, 1)
			item.mark = m
		end
		if item.markOf ~= sk then
			item.markOf = sk
			m.Position = UDim2.fromOffset(0, math.floor((ch - sk.mark[4]) / 2))
			m.Size = UDim2.fromOffset(sk.mark[3], sk.mark[4])
			m.ImageRectOffset = Vector2.new(sk.x + sk.mark[1], sk.y + sk.mark[2])
			m.ImageRectSize = Vector2.new(sk.mark[3], sk.mark[4])
		end
		if item.markWhite ~= true then
			item.markWhite = true
			m.ImageColor3 = WHITE
		end
		if item.markOn ~= true then
			item.markOn = true
			m.Visible = true
		end
		table.insert(item.fills, m)
		x0 = sk.mark[3] + 1
	elseif item.mark and item.markOn ~= false then
		item.markOn = false
		item.mark.Visible = false
	end
	local lineY = sheet.y + (if sk then 2 * ch else ch) -- 테두리의 줄: 스킨은 셋째 줄 · 보통은 둘째 줄
	local fillY = sheet.y + (if sk and crit then ch else 0) -- 속의 줄: 스킨의 크리티컬은 둘째 줄
	local fillC = if sk then WHITE else color -- 스킨의 판은 색이 들어 있다(입히지 않는다) · 보통의 숫자는 속에 색을 입힌다
	local n, at0 = 0, x0 -- (at0 = 다음 숫자의 왼쪽 — 굵은 숫자판은 「1」이 좁다: advs)
	for i = 1, #text do
		local d = tonumber(text:sub(i, i))
		if d then
			n += 1
			local pair = item.pairs[n]
			if not pair then
				pair = { line = image(frame, "line", 0, 0, 1, 1), fill = image(frame, "fill", 0, 0, 1, 1), on = true }
				pair.fill.ZIndex = 2
				pair.line.Visible, pair.fill.Visible = true, true -- (said out loud: `on = true` above relies on it)
				item.pairs[n] = pair
			end
			local line, fill = pair.line, pair.fill
			local px = at0
			at0 += if advs then advs[d + 1] else adv
			if pair.sheet ~= sheet or pair.px ~= px then -- 자리 · 크기: 숫자판이나 앞 그림의 폭이 달라졌을 때만
				pair.sheet, pair.px = sheet, px
				local at, size, rect = UDim2.fromOffset(px, 0), UDim2.fromOffset(cw, ch), Vector2.new(cw, ch)
				line.Position, line.Size, line.ImageRectSize = at, size, rect
				fill.Position, fill.Size, fill.ImageRectSize = at, size, rect
				pair.lx, pair.ly, pair.fx, pair.fy = nil, nil, nil, nil
			end
			local rx = sheet.x + d * cw
			if pair.lx ~= rx or pair.ly ~= lineY then
				pair.lx, pair.ly = rx, lineY
				line.ImageRectOffset = Vector2.new(rx, lineY)
			end
			if pair.fx ~= rx or pair.fy ~= fillY then
				pair.fx, pair.fy = rx, fillY
				fill.ImageRectOffset = Vector2.new(rx, fillY)
			end
			if pair.color ~= fillC then
				pair.color = fillC
				fill.ImageColor3 = fillC
			end
			if not pair.on then
				pair.on = true
				line.Visible, fill.Visible = true, true
			end
			table.insert(item.fills, fill)
		end
	end
	for j = n + 1, #item.pairs do
		local pair = item.pairs[j]
		if pair.on then
			pair.on = false
			pair.line.Visible, pair.fill.Visible = false, false
		end
	end
	local width = at0 + 1
	if item.width ~= width or item.height ~= ch then
		item.width, item.height = width, ch
		frame.Size = UDim2.fromOffset(width, ch)
	end
	if frame.Parent ~= parent then
		frame.Parent = parent
	end
	frame.Visible = true
	return item
end
function Kit.dmgFree(item, pool: { any })
	if not item or not item.frame then
		return
	end
	if item.pairs == nil or #pool >= Kit.DMG_POOL then
		item.frame:Destroy() -- (Kit.dmg로 만든 것 · 쉬는 틀이 가득 찼다)
		return
	end
	item.frame.Visible = false
	table.insert(pool, item)
end

return Kit
