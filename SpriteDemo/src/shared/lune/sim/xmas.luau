-- 크리스마스(2026-11-28 사용자: "12월 24일부터 26일까지는 크리스마스 이벤트 별도로 마을에 트리같은거 생기고 산타할아버지 날아다니고, 이벤트에 크리스마스 이벤트 뜨면서
--  유저들한테 여러 선물주면된다. 코인도 조금주고 이런저런 크리스마스 선물도주고") — 셈만 한다(서버 world.luau의 Xmas · 화면 ui/xmasWindow.luau · 시험 213).
--  자료 = 공방 design/winter.js의 WINTER.xmas(winter.generated의 xmas). 때 = 12월 24일 0시 ~ 26일 끝(한국 시간 — 겨울 이벤트의 시계 Winter.clock · 관리자의 미리 보기면 그 날짜).
--  선물은 날마다 하나: 그날 0시부터 26일 끝까지 받는다(빠진 날은 뒤에 받아도 된다) · 계정에 한 번씩. 꼴 = 겨울 이벤트의 보상(sim/winter.luau Winter.give — 칭호는 받는 캐릭터에).
--  기록 = 계정의 겨울 기록 t = acct.wn의 xm = { got = { [선물] = true } }(겨울 기록과 같이 저장 · 같이 지운다)
local WN = require(script.Parent.Parent.data["winter.generated"])
-- (날마다 선물 하나의 셈은 sim/giftDays.luau로 옮겼다 — 설 연휴의 선물(sim/seolday.luau)과 같이 쓴다: 2026-12-23 S846. 여기에는 산타 레이드의 줄만 더한다)
local Xmas = require(script.Parent.giftDays).make(WN.xmas, "xm")

local viewDays = Xmas.view
function Xmas.view(t, at: number?)
	at = at or Xmas.nowOf(t)
	local out = viewDays(t, at)
	-- 산타 레이드(2026-12-02 — sim/santa.luau): 오늘 받은 수 · 쓰러뜨린 수 · 썰매
	local Santa = require(script.Parent.santa)
	local r = Santa.rec(t)
	out.raid = { n = if r.d == Santa.day(at) then r.n else 0, d = Santa.DATA.daily, k = r.k, s = Santa.DATA.sleighAt, sl = r.sl }
	return out
end

return Xmas
