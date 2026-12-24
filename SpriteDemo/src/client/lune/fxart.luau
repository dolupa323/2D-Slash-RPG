-- 이펙트의 그림(Aseprite로 그린 것 — 무니의 수정): 공방이 내보낸 점 자료(data/fxart.generated.luau)를 그림판에 찍을 수 있는 꼴로 푼다.
--  FxArt[이름] = { w, h, buf(RGBA) , hi = 흰 모서리 · 반짝임만 남긴 그림(반투명으로 겹칠 때도 모서리는 또렷하게 — 시험 탭의 hiOf) }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DATA = require(ReplicatedStorage.shared.lune.data["fxart.generated"])

local FxArt = {}
for name, e in DATA do
	local n = e.w * e.h * 4
	local buf, hi = buffer.create(n), buffer.create(n)
	local hex = e.hex
	for i = 0, n - 1 do
		buffer.writeu8(buf, i, tonumber(string.sub(hex, i * 2 + 1, i * 2 + 2), 16) or 0)
	end
	for p = 0, n - 4, 4 do
		if buffer.readu8(buf, p) > 250 and buffer.readu8(buf, p + 1) > 250 and buffer.readu8(buf, p + 2) > 250 then
			buffer.writeu32(hi, p, buffer.readu32(buf, p))
		end
	end
	FxArt[name] = { w = e.w, h = e.h, buf = buf, hi = { w = e.w, h = e.h, buf = hi } }
end

-- 색 번호로 줄인 그림(data/fxartIdx.generated.luau — 궁수의 이펙트 · 2026-12-23 S845): 그 그림을 처음 그릴 때에야 그 자료를 읽고 푼다.
--  궁수는 숨김 직업이라(관리자만 만든다) 그 그림 28장(32만 점)을 모든 사람의 접속 때 풀지 않는다 — 궁수가 화면에 나와 그 그림을 처음 찍는 순간에 그 한 장만 푼다.
--  자료의 꼴: { w, h, pal = { 0xRRGGBBAA … }, px = 점마다 한 글자('0' = 빈 점 · 그 밖 = pal의 번호: 1 ~ 9 · a ~ z · A ~ Z) }. 없는 이름은 nil(직업 묶음은 그림이 없으면 그리지 않는다).
local IDX = nil
local CODE = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
local AT = {} -- [글자의 번호] = pal의 번호(0 = 빈 점)
for i = 1, #CODE do
	AT[string.byte(CODE, i)] = i - 1
end
-- 하얀 화살(2026-12-24 S851 — 사용자 "원래 마법화살 처음배울때는 백색이었다가 …"): 이름 뒤에 「~w」가 붙으면 같은 그림을 흰 계열 다섯 색으로 바꿔 푼다(공방 js/lune/bowKit.js WHITE_OF와 같은 표).
local WHITE = { [0xffffff] = 0xffffff, [0xdcc8f5] = 0xf0f4fc, [0xb57edc] = 0xd4ddee, [0x7a4fb8] = 0xaab7d2, [0x232931] = 0x7886a4 }
setmetatable(FxArt, {
	__index = function(self, key)
		local name, white = key, false
		if typeof(key) == "string" and string.sub(key, -2) == "~w" then
			name, white = string.sub(key, 1, -3), true
		end
		if IDX == nil then
			local ok, data = pcall(require, ReplicatedStorage.shared.lune.data["fxartIdx.generated"])
			IDX = if ok and typeof(data) == "table" then data else {}
		end
		local e = IDX[name]
		if not e then
			return nil
		end
		local n = e.w * e.h
		local buf, hi = buffer.create(n * 4), buffer.create(n * 4)
		local px, pal = e.px, e.pal
		if white then
			pal = {}
			for i, c in e.pal do
				local w = WHITE[bit32.rshift(c, 8)]
				pal[i] = if w then w * 256 + bit32.band(c, 255) else c
			end
		end
		for i = 0, n - 1 do
			local c = pal[AT[string.byte(px, i + 1)] or 0]
			if c then
				local r, g, b, a = bit32.rshift(c, 24), bit32.band(bit32.rshift(c, 16), 255), bit32.band(bit32.rshift(c, 8), 255), bit32.band(c, 255)
				local at = i * 4
				buffer.writeu8(buf, at, r)
				buffer.writeu8(buf, at + 1, g)
				buffer.writeu8(buf, at + 2, b)
				buffer.writeu8(buf, at + 3, a)
				if r > 250 and g > 250 and b > 250 then
					buffer.writeu32(hi, at, buffer.readu32(buf, at))
				end
			end
		end
		local art = { w = e.w, h = e.h, buf = buf, hi = { w = e.w, h = e.h, buf = hi } }
		rawset(self, key, art)
		return art
	end,
})

return FxArt
