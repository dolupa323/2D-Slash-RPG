-- 체력 바의 효과 — 화면을 모르는 셈(그리는 것은 client/lune/hud.luau · 공방 시험 탭의 js/lune/ui/hpfx.js와 같은 셈이다).
--  사용자 2026-10-13: "플레이어 체력표기 gui 체력 다는거나  회복되는게 잘 보이지않습니다. 효과가 좀 들어가야해요"
--  닳을 때: 빨간 띠는 바로 줄고, 닳은 만큼이 밝은 색으로 잠깐 남았다가(hold) 따라 줄어든다(drain) · 띠가 희게 번쩍인다 · 「-23」이 떠오른다
--  찰 때: 찬 만큼이 풀빛으로 먼저 보이고 빨간 띠가 그 자리까지 차오른다(fill) · 풀빛으로 번쩍인다 · 「+60」이 떠오른다
--  수는 공방의 UILAYOUT.vitals.fx(data/ui.generated.luau).
--  상태: fill = 빨간 띠(0~1 — 처음에는 nil) · lag = 닳은 자리의 끝 · gain = 찬 자리의 끝 · hold · flash(남은 초) · kind("hurt" | "heal") · delta(더한 수) · deltaT(남은 초) · to(지금의 체력 0~1) · hp
local F = require(script.Parent.Parent.data["ui.generated"]).layout.vitals.fx

local HpFx = {}
HpFx.F = F

function HpFx.new()
	return { fill = nil :: number?, lag = 0, gain = 0, hold = 0, flash = 0, kind = nil :: string?, delta = 0, deltaT = 0, hp = 0, to = 0 }
end

-- 새 체력(ratio 0~1 · hp = 숫자): 처음이면 그대로 놓고, 닳았으면 · 찼으면 효과를 건다
function HpFx.set(st, ratio: number, hp: number)
	if st.fill == nil then
		st.fill, st.lag, st.gain, st.to, st.hp = ratio, ratio, ratio, ratio, hp
		return
	end
	local d = hp - st.hp
	if d == 0 and ratio == st.to then
		return
	end
	if d == 0 then
		-- 체력은 그대로인데 바의 눈금만 바뀌었다(보호막 · 받는 피해 감소가 바를 늘리거나 줄였다 · 최대 체력이 바뀌었다 — 2026-12-10): 번쩍임 없이 옮긴다
		st.fill, st.lag, st.gain, st.to = ratio, ratio, ratio, ratio
		return
	end
	if ratio < st.to then
		st.lag = math.max(st.lag, st.fill)
		st.fill = math.min(st.fill, ratio)
		st.gain = math.min(st.gain, ratio)
		st.hold, st.flash, st.kind = F.hold, F.flash, "hurt"
	elseif ratio > st.to then
		st.gain = ratio
		st.flash, st.kind = F.flash, "heal"
	end
	if d ~= 0 then
		-- 잇달아 닳으면(merge초 안) 숫자를 더한다
		st.delta = if st.deltaT > F.delta - F.merge and math.sign(st.delta) == math.sign(d) then st.delta + d else d
		st.deltaT = F.delta
	end
	st.to, st.hp = ratio, hp
end

function HpFx.step(st, dt: number)
	if st.fill == nil then
		return
	end
	st.flash = math.max(0, st.flash - dt)
	st.deltaT = math.max(0, st.deltaT - dt)
	if st.fill < st.to then
		st.fill = math.min(st.to, st.fill + F.fill * dt) -- 차오른다
	end
	-- 닳은 자리: 잠깐(hold) 남아 있다가 따라 줄어든다 — 한 장 안에서 hold가 끝나면 남은 시간만큼은 줄인다
	local left = dt
	if st.hold > 0 then
		local used = math.min(st.hold, left)
		st.hold -= used
		left -= used
	end
	if st.hold <= 0 and st.lag > st.fill then
		st.lag = math.max(st.fill, st.lag - F.drain * left)
	end
	if st.lag < st.fill then
		st.lag = st.fill
	end
end

-- 보호막 · 받는 피해 감소를 바에(2026-12-10 사용자 "무니 수정방벽 보호막이 적용되는지 확인하고 체력바에 보호막수치가 표기되는지 확인하기,
--  모든 보호막, 피해감소 기능은 그 수치만큼 체력바에 즉각적으로 보여지게하기"): 빨간 띠 뒤에 보호막(노란빛 — 12-10 사용자 "보호막은 노란색으로 보여야해") · 그 뒤에 피해 감소(하늘빛)를 잇는다.
--  shield = 보호막(체력보다 먼저 닳는 수) · cut = 받는 피해 감소(0 ~ 1 — 서버 Room:guardOf).
--  피해 감소는 「그만큼 더 버티는 체력」으로 그린다: (체력 + 보호막) x cut / (1 - cut) — 감소 30%면 (체력 + 보호막)의 43%만큼 더 버틴다(제가 정한 것).
--  셋의 합이 최대 체력을 넘으면 바 전체를 그 합에 맞춘다(빨간 띠가 그만큼 짧아진다 — 보호막을 바에 잇는 게임들의 흔한 꼴).
--  돌려주는 것: 빨간 띠 · 보호막 · 더 버티는 몫이 바에서 차지하는 몫(0 ~ 1)
HpFx.GUARD = { shield = { 255, 208, 64 }, cut = { 111, 183, 240 }, cutAlpha = 0.25 } -- 색: 보호막 = 노란빛(사용자 12-10 · 그 노랑의 값은 제가 정한 것 — 전에는 흰빛 236,240,245) · 피해 감소 = 하늘빛(제가 정한 것)(조금 비친다 — 아직 닳지 않은 「버틸 몫」)
function HpFx.guard(hp: number, maxHp: number, shield: number?, cut: number?): (number, number, number)
	local h = math.max(0, hp)
	local s = math.max(0, shield or 0)
	local c = math.clamp(cut or 0, 0, 0.95)
	local extra = if c > 0 then (h + s) * c / (1 - c) else 0
	local total = math.max(maxHp, h + s + extra, 1)
	return h / total, s / total, extra / total
end
-- 바 안의 칸(안쪽 폭 w 점)에 놓을 자리: 보호막이 시작하는 점(빨간 띠의 끝) · 보호막의 폭 · 피해 감소의 폭 — 반올림이 바를 넘지 않게
function HpFx.cells(w: number, r: number, s: number, e: number): (number, number, number)
	local x = math.clamp(math.floor(w * r + 0.5), 0, w)
	local sw = math.clamp(math.floor(w * (r + s) + 0.5) - x, 0, w - x)
	local ew = math.clamp(math.floor(w * (r + s + e) + 0.5) - x - sw, 0, w - x - sw)
	return x, sw, ew
end

-- 효과가 다 끝났는가(그릴 것이 없다)
function HpFx.idle(st): boolean
	return st.fill == nil or (st.flash <= 0 and st.deltaT <= 0 and st.fill == st.to and st.lag <= st.fill)
end

-- 떠오르는 글: 「-23」 · 「+60」(없으면 nil), 그리고 얼마나 떠올랐는가(도트)
function HpFx.deltaText(st): (string?, number)
	if st.deltaT <= 0 or st.delta == 0 then
		return nil, 0
	end
	return (if st.delta > 0 then "+" else "") .. tostring(st.delta), math.floor(F.deltaUp * (1 - st.deltaT / F.delta) + 0.5)
end

return HpFx
