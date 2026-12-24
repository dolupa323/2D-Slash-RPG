-- 쿠폰(2026-10-21 사용자: "쿠폰 코드 입력창있어야하고 그 쿠폰 입력하면 그 기본펫 지급하는 방식으로 합니다" · "제가 무료 쿠폰으로 푸는 용도로 사용할 펫입니다").
--  서버에만 있는 목록이다 — ServerScriptService 아래라 화면(사람의 컴퓨터)에는 보내지지 않는다. 번호를 바꾸거나 더하려면 아래 LIST를 고친다.
--  code = 적는 번호(대문자 · 숫자만 — 화면에서 적은 글의 빈칸 · 줄표는 빼고 대문자로 맞춘 뒤 견준다. 가장 길게 24자) · pet = 주는 펫 · mount = 주는 탈것(design/ride.js의 이름표)
--  goods = 주는 물건 { { id = 아이템 이름표, n = 수 } … } — 쓴 캐릭터의 가방에(그 탭에 자리가 없으면 계정의 「보관함」에 — modules/cash.luau coupon)
--  from · till = 쓸 수 있는 때(os.time — 없으면 늘). 한 계정이 한 쿠폰을 한 번만 쓴다(계정 저장의 bm.coupons). 셈은 shared/lune/sim/cash.luau의 Cash.redeem
local Coupons = {}

Coupons.LIST = {
	-- 기본펫 「아기 재까마귀」(쿠폰으로만 받는 펫 — 2026-10-21: 처음의 「까망 동글이」를 사용자가 재까마귀로 바꿨다). 번호는 제가 정한 것 — 나눠 줄 번호로 바꾸시면 된다
	{ code = "DONGGEULI", pet = "pet_crow" },
	-- 쿠폰 탈것 「떠도는 책」(2026-10-21 사용자: "간단한 탈것 하나 만들어볼래? 무료로뿌릴거고 쿠폰용이야" — 걷는 빠르기 그대로). 번호는 제가 정한 것 — 나눠 줄 번호로 바꾸시면 된다
	{ code = "FLYINGBOOK", mount = "mount_book" },
	-- 쿠폰 펫 둘째 「볼빵빵 햄스터」(2026-12-07 S672 사용자 "귀여운 펫.디자인 귀엽게뽑아서 붕어빵펫이랑 동일스펙으로 쿠폰펫하나 만들어 동작은 aether 쓰고" —
	--  붕어빵처럼 둘레의 떨어진 것을 빨아들인다: design/ride.js vac). 번호는 제가 정한 것 — 나눠 줄 번호로 바꾸시면 된다
	{ code = "BOLPPANG", pet = "pet_cp_hamster" },
	-- 누적 접속 10만 기념(2026-12-16 S782 사용자 "10만달성 칭호랑, 이름표+말풍선이 좋겠다, 탈것도 좀 재밌는걸로" · 「이름표 1, 탈것 4」):
	--  탈것 「보라 오리」(걷는 빠르기 그대로) + 이름표 「10만 축하 이름표」 + 말풍선 「10만 축하 말풍선」 + 칭호 「함께한 10만」(칭호는 쓴 캐릭터에게 — modules/cash.luau coupon).
	--  번호 · 끝나는 날 없음은 제가 정한 것 — 바꾸시려면 code · till(os.time)을 고친다
	--  + 윤슬 조각 10개(2026-12-16 S785 사용자 "10만 선물에 윤슬조각 10개 넣자" — 이 줄을 넣기 전에 쓴 계정은 로그인할 때 「보관함」에 · CashServer.syncCoupons)
	{ code = "LUNE100K", mount = "mount_k100_duck", ntag = "ntag_k100", bubble = "bub_k100", title = "k100", goods = { { id = "yunseul_nt", n = 10 } } },
}

local BY = {}
for _, def in Coupons.LIST do
	BY[def.code] = def
end

-- 쿠폰의 물건(goods)을 받았다는 표시: 계정의 쓴 쿠폰 기록(bm.coupons)에 이 이름으로 받은 때를 적는다(2026-12-16 S785).
--  「+」는 쿠폰 번호에 쓸 수 없는 글자라(Cash.couponCode — 글자 · 숫자만) 누가 이 이름을 쿠폰으로 적을 수 없고, 목록에서 찾아지지도 않는다(Coupons.find = nil)
function Coupons.goodsKey(code: string): string
	return code .. "+g"
end

-- 그 번호의 쿠폰(없으면 nil). code = Cash.couponCode로 맞춘 꼴
function Coupons.find(code: string?)
	return if code then BY[code] else nil
end

return Coupons
