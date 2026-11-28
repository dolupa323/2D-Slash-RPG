-- 「달의 계승자」 — 피해 숫자의 틀을 돌려 쓰는 것(ui/kit.luau의 Kit.dmgTake · Kit.dmgFree — 2026-11-19 밤)이 새로 만든 숫자(Kit.dmg)와 같은 모습인가.
--  까닭: 게임에서 눈으로 볼 수 없는 채로 숫자 그리기를 바꿨다 — 숫자 · 색 · 스킨 · 크리티컬을 바꿔 가며, 돌려 쓴 틀의 보이는 그림 하나하나를
--  Kit.dmg가 새로 만든 것과 견준다(자리 · 크기 · 그림의 칸 · 색 · 층 · 폭). 앞에 쓴 숫자의 흔적(남는 자리 · 흐린 색 · 스킨의 앞 그림)이 남지 않는가도 본다.
local KIT = req("ReplicatedStorage/shared/lune/data/kit.generated")
local Kit = req("Client/lune/ui/kit")

local function near(a, b)
	return math.abs((a or 0) - (b or 0)) < 1e-6
end
local function sameColor(a, b) -- (안 입힌 색 = 흰색)
	local ar, ag, ab = if a then a.R else 1, if a then a.G else 1, if a then a.B else 1
	local br, bg, bb = if b then b.R else 1, if b then b.G else 1, if b then b.B else 1
	return near(ar, br) and near(ag, bg) and near(ab, bb)
end
local function sameImage(a, b): (boolean, string)
	if a.Name ~= b.Name then
		return false, "Name " .. tostring(a.Name) .. " / " .. tostring(b.Name)
	end
	for _, k in { "Position", "Size" } do
		if not (near(a[k].X.Offset, b[k].X.Offset) and near(a[k].Y.Offset, b[k].Y.Offset)) then
			return false, k .. (" %s,%s / %s,%s"):format(tostring(a[k].X.Offset), tostring(a[k].Y.Offset), tostring(b[k].X.Offset), tostring(b[k].Y.Offset))
		end
	end
	for _, k in { "ImageRectOffset", "ImageRectSize" } do
		if not (near(a[k].X, b[k].X) and near(a[k].Y, b[k].Y)) then
			return false, k .. (" %s,%s / %s,%s"):format(tostring(a[k].X), tostring(a[k].Y), tostring(b[k].X), tostring(b[k].Y))
		end
	end
	if not sameColor(a.ImageColor3, b.ImageColor3) then
		return false, "ImageColor3"
	end
	if (a.ZIndex or 1) ~= (b.ZIndex or 1) then
		return false, "ZIndex " .. tostring(a.ZIndex) .. " / " .. tostring(b.ZIndex)
	end
	if a.Image ~= b.Image then
		return false, "Image"
	end
	return true, ""
end

-- Kit.dmg가 새로 만든 것: 틀과 그 그림들(만든 차례 — 앞 그림 · 자리마다 테두리 · 속)
local function fresh(text, color, skin, crit)
	local n0 = #CREATED
	local item = Kit.dmg({}, text, color, skin, crit)
	local images = {}
	for i = n0 + 1, #CREATED do
		local inst = CREATED[i]
		if inst.ClassName == "ImageLabel" and inst.Parent == item.frame then
			table.insert(images, inst)
		end
	end
	return item, images
end
-- 돌려 쓴 것의 보이는 그림들(같은 차례)
local function shown(item)
	local images = {}
	if item.mark and item.mark.Visible then
		table.insert(images, item.mark)
	end
	for _, pair in item.pairs do
		if pair.line.Visible ~= pair.fill.Visible then
			expect(false, "a digit's outline and fill must show / hide together")
		end
		if pair.line.Visible then
			table.insert(images, pair.line)
			table.insert(images, pair.fill)
		end
	end
	return images
end
local function compare(label, item, text, color, skin, crit)
	local ref, refImages = fresh(text, color, skin, crit)
	local got = shown(item)
	eq(#got, #refImages, label .. ": number of visible images")
	eq(item.width, ref.width, label .. ": width")
	eq(item.height, ref.height, label .. ": height")
	expect(near(item.frame.Size.X.Offset, ref.frame.Size.X.Offset) and near(item.frame.Size.Y.Offset, ref.frame.Size.Y.Offset), label .. ": frame size")
	eq(item.frame.Name, ref.frame.Name, label .. ": frame name")
	for i = 1, math.min(#got, #refImages) do
		local ok, why = sameImage(got[i], refImages[i])
		expect(ok, ("%s: image %d (%s) - %s"):format(label, i, tostring(refImages[i].Name), why))
	end
end

-- 스킨(세 줄짜리 숫자판): 앞 그림(mark)이 있는 것 · 없는 것을 하나씩 찾는다
local skinMark, skinPlain = nil, nil
for name, p in KIT.parts do
	if typeof(p) == "table" and p.rows == 3 then
		if p.mark and not skinMark then
			skinMark = name
		elseif not p.mark and not skinPlain then
			skinPlain = name
		end
	end
end
expect(skinMark ~= nil or skinPlain ~= nil, "there is at least one damage skin (rows = 3) to test with")

local WHITE, GOLD, FADE = Color3.new(1, 1, 1), Color3.fromRGB(255, 200, 60), Color3.fromRGB(90, 90, 100)
local layer = {}
local POOL = {} -- the caller owns the pool (Effects keeps one per scene layer)
eq(#POOL, 0, "the pool starts empty")

-- 1) 처음 꺼낸 것 = 새로 만든 것과 같다
local a = Kit.dmgTake(layer, "1234567", WHITE, nil, false, POOL)
compare("first take, plain 1234567", a, "1234567", WHITE, nil, false)
expect(a.frame.Parent == layer and a.frame.Visible == true, "taken: on the layer and visible")
-- 흐린 색을 입히고(사라지기 직전) 쉬게 둔다
a:color(FADE)
Kit.dmgFree(a, POOL)
expect(a.frame.Parent == layer and a.frame.Visible == false, "freed: hidden in place, not destroyed")
eq(#POOL, 1, "freed: back in the pool")

-- 2) 더 짧은 숫자 · 다른 색으로 다시: 남는 자리가 숨고 흐린 색이 남지 않는다 · 새 부품을 만들지 않는다
local n0 = #CREATED
local b = Kit.dmgTake(layer, "88", GOLD, nil, true, POOL)
expect(b == a, "the freed frame is reused")
expect(b.frame.Visible == true, "reused: visible again")
eq(#CREATED, n0, "reuse with fewer digits creates no new instances")
compare("reuse, plain 88 gold", b, "88", GOLD, nil, true)
Kit.dmgFree(b, POOL)

-- 3) 스킨(앞 그림 있음 · 크리티컬)으로 다시 → 4) 보통 숫자로 다시: 앞 그림이 숨고 색이 돌아온다
if skinMark then
	local c = Kit.dmgTake(layer, "9051", WHITE, skinMark, true, POOL)
	compare("reuse, skin with mark, crit", c, "9051", WHITE, skinMark, true)
	c:color(FADE)
	Kit.dmgFree(c, POOL)
	local c2 = Kit.dmgTake(layer, "9051", WHITE, skinMark, false, POOL)
	compare("reuse after fade, skin with mark, no crit (tint reset)", c2, "9051", WHITE, skinMark, false)
	Kit.dmgFree(c2, POOL)
	local d = Kit.dmgTake(layer, "40", GOLD, nil, false, POOL)
	compare("reuse, plain after a marked skin (mark hidden)", d, "40", GOLD, nil, false)
	expect(d.mark ~= nil and d.mark.Visible == false, "the skin's mark is hidden for a plain number")
	Kit.dmgFree(d, POOL)
end
if skinPlain then
	local e = Kit.dmgTake(layer, "777", WHITE, skinPlain, false, POOL)
	compare("reuse, skin without mark", e, "777", WHITE, skinPlain, false)
	Kit.dmgFree(e, POOL)
end
-- 4b) a tint must not survive on digits that were hidden during the next use: 4 digits faded -> 1 digit -> 4 digits again
do
	local t1 = Kit.dmgTake(layer, "1234", GOLD, nil, false, POOL)
	t1:color(FADE)
	Kit.dmgFree(t1, POOL)
	local t2 = Kit.dmgTake(layer, "5", GOLD, nil, false, POOL)
	compare("one digit after a faded four", t2, "5", GOLD, nil, false)
	Kit.dmgFree(t2, POOL)
	local t3 = Kit.dmgTake(layer, "6789", GOLD, nil, false, POOL)
	expect(t3 == t1, "(same frame through the three uses)")
	compare("four digits again: no stale fade on digits 2-4", t3, "6789", GOLD, nil, false)
	Kit.dmgFree(t3, POOL)
	if skinMark then
		local m1 = Kit.dmgTake(layer, "12", WHITE, skinMark, false, POOL)
		m1:color(FADE)
		Kit.dmgFree(m1, POOL)
		local m2 = Kit.dmgTake(layer, "3", GOLD, nil, false, POOL)
		Kit.dmgFree(m2, POOL)
		local m3 = Kit.dmgTake(layer, "45", WHITE, skinMark, true, POOL)
		compare("marked skin again after a plain use: mark and digits are not left faded", m3, "45", WHITE, skinMark, true)
		Kit.dmgFree(m3, POOL)
	end
end
-- 5) 더 긴 숫자: 모자란 자리만 새로 만든다
do
	local n1 = #CREATED
	local f = Kit.dmgTake(layer, "123456789", GOLD, nil, false, POOL)
	eq(#CREATED - n1, 4, "two more digits = four new images only (outline + fill each)")
	compare("reuse, longer 123456789", f, "123456789", GOLD, nil, false)
	Kit.dmgFree(f, POOL)
end
-- 6) 숫자가 아닌 글자는 건너뛴다(Kit.dmg와 같게) · 빈 숫자
do
	local g = Kit.dmgTake(layer, "1,2x3", WHITE, nil, false, POOL)
	compare("non-digits skipped", g, "1,2x3", WHITE, nil, false)
	Kit.dmgFree(g, POOL)
	local z = Kit.dmgTake(layer, "", WHITE, nil, false, POOL)
	compare("empty text", z, "", WHITE, nil, false)
	Kit.dmgFree(z, POOL)
end
-- 7) 여럿을 한꺼번에: 서로 다른 틀 · 쉬는 틀의 한도
do
	local many = {}
	for i = 1, 5 do
		many[i] = Kit.dmgTake(layer, tostring(i * 111), WHITE, nil, false, POOL)
	end
	for i = 1, 5 do
		for j = i + 1, 5 do
			expect(many[i] ~= many[j] and many[i].frame ~= many[j].frame, "live numbers never share a frame")
		end
	end
	for i = 1, 5 do
		compare("several live at once #" .. i, many[i], tostring(i * 111), WHITE, nil, false)
	end
	for i = 1, 5 do
		Kit.dmgFree(many[i], POOL)
	end
	eq(#POOL, 5, "all five are back in the pool")
	expect(Kit.DMG_POOL >= 48, "the pool holds at least one big cast (48 numbers)")
	-- Kit.dmg로 만든 것(pairs가 없다)을 dmgFree에 주면 쉬는 틀에 넣지 않고 지운다
	local plain = Kit.dmg({}, "5", WHITE, nil, false)
	local destroyed = false
	plain.frame.Destroy = function()
		destroyed = true
	end
	Kit.dmgFree(plain, POOL)
	expect(destroyed and #POOL == 5, "an item made by Kit.dmg is destroyed, not pooled")
	Kit.dmgFree(nil, POOL)
end
