-- 마을 눈싸움(2026-11-28 사용자: "마을에서 눈 주워서 던저서 플레이어끼리 맞추고 데미지 1 입고 눈싸움하는 그런 재미있는 요소도 만들어줘 눈집어서 던지는 눈싸움")
--  셈만 한다(화면을 모른다 — 서버 server/lune/modules/snowFight.luau · 화면 client/lune/snowFight.luau · 시험이 같이 쓴다). 수는 공방 design/winter.js의 WINTER.event.snowball.
--  때 = 겨울 이벤트 동안(sim/winter.luau Winter.on) · 곳 = 마을(쓰러지면 돌아가는 곳 — scenes의 homes · 집 안은 아니다).
--  눈덩이는 포물선으로 난다: 손(던진 사람의 발 자리 + hand) → 앞으로 vx · 위로 vy · 떨어지는 힘 grav(도트/초 — y는 아래가 +) · life초.
--  맞음 = 날아가는 동안 다른 사람의 몸(발 자리에서 가로 hitW · 위로 hitH 안)에 닿는 첫 순간.
local SCENES = require(script.Parent.Parent.data["scenes.generated"])
local WN = require(script.Parent.Parent.data["winter.generated"]).event

local Snow = {}
local D = WN.snowball
Snow.DATA = D
Snow.STEP = 1 / 60 -- 맞음을 셀 때의 한 걸음(초)

-- 눈싸움을 하는 맵인가(마을 — 집 · 가게 안 · 배는 아니다). 파티마다의 방(town#3)은 그 장면으로 본다
function Snow.place(sceneKey: any): boolean
	if typeof(sceneKey) ~= "string" then
		return false
	end
	local base = SCENES.base(sceneKey) or sceneKey
	local sc = SCENES.scenes[base]
	return SCENES.homes[base] == true and sc ~= nil and sc.indoor ~= true
end

-- 지금 눈싸움을 할 수 있는가(겨울 이벤트 동안 · 마을). at = 그 계정의 지금(관리자의 미리 보기면 옮긴 시계)
-- 대형마을의 「눈싸움 한 판」(2026-12-01 사용자: "대형마을에서 눈싸움하는거 만들고" — 공방 design/winter.js snowball.match): 그 맵인가 · 지금 한 판 중인가(→ 판의 번호 · 남은 초)
local MT = D.match
Snow.MATCH = MT
function Snow.matchScene(sceneKey: any): boolean
	if not MT or typeof(sceneKey) ~= "string" then
		return false
	end
	return table.find(MT.scenes, SCENES.base(sceneKey) or sceneKey) ~= nil
end
function Snow.matchAt(now: number): (number?, number?)
	if not MT then
		return nil, nil
	end
	local t = now % MT.every
	if t < MT.len then
		return math.floor(now / MT.every), MT.len - t
	end
	return nil, nil
end
function Snow.on(sceneKey: any, at: number?): boolean
	return Snow.place(sceneKey) and require(script.Parent.winter).on(at)
end

-- 손의 자리: 발 자리(x, y) · 보는 쪽 dir(1 · -1)
function Snow.hand(x: number, y: number, dir: number): (number, number)
	return x + dir * D.hand[1], y + D.hand[2]
end

-- 던진 뒤 t초의 자리(손 (x0, y0)에서)
function Snow.at(x0: number, y0: number, dir: number, t: number): (number, number)
	return x0 + dir * D.vx * t, y0 - D.vy * t + D.grav * t * t / 2
end

-- 맞는 사람: targets = { { id, x, y, w?, h? } … }(발 자리 — 던진 사람은 넣지 않는다) → 처음 맞는 사람의 id · 맞는 때(초) · 그 자리 / 아무도 없으면 nil
function Snow.hit(x0: number, y0: number, dir: number, targets): (any, number?, number?, number?)
	local n = math.floor(D.life / Snow.STEP + 0.5)
	for i = 1, n do
		local t = i * Snow.STEP
		local bx, by = Snow.at(x0, y0, dir, t)
		for _, tg in targets do
			if math.abs(bx - tg.x) <= (tg.w or D.hitW) and by <= tg.y and by >= tg.y - (tg.h or D.hitH) then -- (w · h = 그 표적의 몸 — 산타 레이드의 산타는 크다: 2026-12-02)
				return tg.id, t, bx, by
			end
		end
	end
	return nil
end

-- 맞힌 수를 센다(계정의 겨울 기록 t = acct.wn) → 지금의 수 · 칭호를 받을 수인가
--  (2026-12-12 S732 — 디스코드 🐛버그・제보 「눈싸움」(12-04) "칭호를 버닝캐에선 얻었는데 본캐에선 안얻어지네요": 수는 계정이 세는데 딱 titleAt번째에만 주어,
--   다른 캐릭터로 채운 계정의 본 캐릭터는 다시 받을 길이 없었다 → 채운 뒤로는 맞힐 때마다 묻는다. 이미 가진 캐릭터에게는 다시 주지 않는다: Titles.give)
function Snow.count(t): (number, boolean)
	t.snow = (typeof(t.snow) == "number" and t.snow or 0) + 1
	return t.snow, t.snow >= D.titleAt
end

return Snow
