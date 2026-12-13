-- 날짜 셈 하나(2026-12-13 S744 — 사용자 "코드도 여러군데 계속 중복수정하지않게 최적화를진행해"):
--  전에는 같은 식이 파일마다 따로 있었다 — [연, 월, 일]의 날 번호(civil)가 다섯 곳(countdown · eventTab · winter · xmas · race),
--  「그 시간대의 오늘 번호」(floor((지금 + 시간대) / 86400))가 열 곳(attend · chick · countdown · daily · eventTab · race · santa · weekly · winter …),
--  「목요일 0시에 바뀌는 주 번호」가 세 곳(guildWar · titles · weekly). 고칠 일이 생기면 여기 한 곳만 고친다.
--  os.time(표)는 컴퓨터의 시간대를 타서 쓰지 않는다. 시간대(tz)는 시간 단위(한국 = 9 — 표마다 설계의 값을 그대로 넘긴다).
local Days = {}

Days.DAY = 86400
Days.WEEK = 7 * 86400

-- [연, 월, 일]의 날 번호(1970-01-01 = 0 · 그레고리력)
function Days.civil(y: number, m: number, d: number): number
	if m <= 2 then
		y -= 1
	end
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local doy = math.floor((153 * (m + (if m > 2 then -3 else 9)) + 2) / 5) + d - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return era * 146097 + doe - 719468
end

-- { 연, 월, 일 }의 그 시간대 0시 = 세계 표준시의 초
function Days.at(ymd, tz: number): number
	return Days.civil(ymd[1], ymd[2], ymd[3]) * 86400 - tz * 3600
end

-- 그 시간대의 오늘 번호(1970-01-01 = 0 — 그날 0시에 바뀐다)
function Days.dayOf(now: number, tz: number): number
	return math.floor((now + tz * 3600) / 86400)
end

-- 그 시간대의 주 번호(1970-01-01이 목요일이라 목요일 0시에 바뀐다)
function Days.weekOf(now: number, tz: number): number
	return math.floor(Days.dayOf(now, tz) / 7)
end

return Days
