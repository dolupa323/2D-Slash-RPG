-- 「달의 계승자」 — 요청의 빈도(2026-12-11 S721 — 스스로 찾은 것: 크리에이터 대시보드 오류 보고)
--  서버: 패킷마다 플레이어마다 토큰 통(초당 PerSecond개가 차고 많아야 Burst개 — packets.luau의 RateLimit). 통이 비었으면 요청을 버린다(Pace.allow — net.luau가 쓴다).
--  클라이언트: 서버에 묻는 요청(RemoteFunction — Net.Invoke)은 어차피 답을 기다린다. 그래서 통이 빌 만큼 빨리 부르면 버려지는 대신 조금 기다렸다 보낸다(Pace.wait).
--   그 전에는 버려져 nil이 돌아왔다 — 경매장에서 빠르게 누르면 「지금은 경매장을 쓸 수 없다」는 빨간 글이 떴다(V3400 하루 'Market' 버려짐 14번).
--   서버보다 조금 느리게 채운다(초당 RATE배 · 통은 SPARE개 덜): 오는 길에 요청들이 몰려 닿아도 서버의 통이 비지 않게.
--  보내기만 하는 요청(RemoteEvent — Net.FireServer): 패킷에 Queue가 적힌 것(찍기 · 설정 저장 · 퀘스트 …)만 같은 셈으로 조금 늦게 보낸다(Pace.hold — 2026-12-12 S734: 라이브 하루 반에
--   SkillAuto 3 · StatAuto 3 · SkillUp 2 · StatAdd 2번이 버려졌다). 그 밖(이동 · 줍기 · 물약)은 저마다 클라이언트에서 간격을 둔다.
local Pace = {}

Pace.RATE = 0.9 -- 클라이언트가 채우는 빠르기 = 서버의 0.9배
Pace.SPARE = 1 -- 클라이언트의 통 = 서버의 통보다 하나 작게

-- 서버: 그 통에서 하나를 꺼낼 수 있으면 꺼내고 true(bucket = { tokens, last } — 처음이면 빈 표를 넘긴다: 가득 찬 통으로 시작)
function Pace.allow(bucket, limit, now: number): boolean
	if bucket.tokens == nil then
		bucket.tokens, bucket.last = limit.Burst, now
	end
	bucket.tokens = math.min(limit.Burst, bucket.tokens + (now - bucket.last) * limit.PerSecond)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- 클라이언트: 지금 하나를 쓰기로 하고, 보내기 전에 기다릴 초를 돌려준다(0 = 바로).
--  통이 모자라면 빚(음수)으로 적어 둔다 — 한꺼번에 여럿이 불러도 저마다 제 차례의 초를 받는다.
function Pace.wait(state, limit, now: number): number
	local rate = limit.PerSecond * Pace.RATE
	local cap = math.max(1, limit.Burst - Pace.SPARE)
	if state.tokens == nil then
		state.tokens, state.last = cap, now
	end
	state.tokens = math.min(cap, state.tokens + (now - state.last) * rate)
	state.last = now
	state.tokens -= 1
	if state.tokens >= 0 then
		return 0
	end
	return -state.tokens / rate
end

-- 클라이언트: 보내기만 하는 요청(Queue) — 보내기 전에 기다릴 초. MAX초 넘게 밀렸으면 nil(보내지 않는다 — 누르고 있는 매크로가 끝없이 쌓이지 않게)
Pace.MAX = 3
function Pace.hold(state, limit, now: number): number?
	local delay = Pace.wait(state, limit, now)
	if delay > Pace.MAX then
		state.tokens += 1 -- 보내지 않았으니 되돌린다
		return nil
	end
	return delay
end

return Pace
