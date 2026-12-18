-- 「달의 계승자」 — Lv.200 다섯 사람의 세계 기록을 저장소(server/lune/modules/store.luau)가 적는 셈(2026-12-18 S804 — 가짜 DataStore 위에서).
--  사용자: "1,2,3,4,5 등 200렙 찍히자마자 정확하게 지급되어야하고 누락있으면안된다 … 이 랭킹보상은 절대 버그가 있으면안된다"
--  보는 것: ① capThreeAdd는 뒤에 붙이기만(오른 때 at이 더 이르더라도 끼워 넣지 않는다 — 한 번 적힌 차례가 밀리지 않는다) · 둘째 값 = 새로 적었는가
--   ② 같은 캐릭터는 다시 적지 않는다(false) ③ 다섯이 차면 더 적지 않는다(false · 목록에 없다)
--   ④ 적고 나서 답을 못 받아(저장소 오류) 다시 해도 「새로 적었다」는 그대로(축하 알림이 빠지지 않는다) ⑤ 만렙 열 사람(maxTen)은 그대로 오른 때의 차례로 끼운다
local data = {}
local failAfterWrite = 0 -- 이만큼 UpdateAsync가 적은 뒤 오류를 낸다(답을 못 받은 것)
local fake = {
	GetAsync = function(_, key)
		return data[key]
	end,
	SetAsync = function(_, key, value)
		data[key] = value
	end,
	UpdateAsync = function(_, key, fn)
		local value = fn(data[key])
		if value ~= nil then
			data[key] = value
		end
		if failAfterWrite > 0 then
			failAfterWrite -= 1
			error("답을 받지 못했다(시험)")
		end
	end,
}
SERVICE("DataStoreService", {
	GetDataStore = function()
		return fake
	end,
	GetOrderedDataStore = function()
		return fake
	end,
})
local Store = req("ServerScriptService/server/lune/modules/store")
local function rec(i, at)
	return { key = "c" .. i .. "_1", name = "사람" .. i, class = "riven", at = at }
end
local function order(list)
	local out = {}
	for _, r in list or {} do table.insert(out, r.name) end
	return table.concat(out, ",")
end

-- ① 뒤에 붙이기만
local list, added = Store.capThreeAdd(rec(1, 500), 5)
eq(order(list), "사람1", "첫째")
eq(added, true, "새로 적었다")
list, added = Store.capThreeAdd(rec(2, 100), 5) -- (더 일찍 닿았지만 늦게 적힌다 — 다른 서버가 늦게 적은 것)
eq(order(list), "사람1,사람2", "더 이른 at이어도 뒤에 붙는다(첫째가 밀리지 않는다)")
eq(added, true, "새로 적었다")
-- ② 같은 캐릭터
list, added = Store.capThreeAdd(rec(1, 500), 5)
eq(order(list), "사람1,사람2", "그대로")
eq(added, false, "이미 있다 = 새로 적지 않았다")
-- ③ 다섯에서 멈춘다
for i = 3, 5 do
	Store.capThreeAdd(rec(i, 50), 5)
end
list, added = Store.capThreeAdd(rec(6, 1), 5)
eq(order(list), "사람1,사람2,사람3,사람4,사람5", "다섯이 차면 더 적지 않는다")
eq(added, false, "여섯째는 적지 않았다")
eq(order(Store.capThreeGet()), "사람1,사람2,사람3,사람4,사람5", "저장소에서 읽어도 같은 차례")
-- ④ 적고 나서 답을 못 받았다(오류) → store의 try가 다시 한다 → 둘째 시도는 「이미 있다」를 보지만 새로 적은 것은 맞다
data.capThree = nil
failAfterWrite = 1
local done = false
task.spawn(function() -- (try가 다시 하기 전에 기다린다 — 시험의 시계를 흘린다)
	list, added = Store.capThreeAdd(rec(7, 10), 5)
	done = true
end)
advance(10)
expect(done, "다시 해서 끝났다")
eq(order(list), "사람7", "한 번만 적혔다")
eq(added, true, "다시 한 뒤에도 「새로 적었다」(축하 알림이 빠지지 않는다)")
-- ⑤ 만렙 열 사람은 그대로(오른 때의 차례로 끼운다)
Store.maxTenAdd(rec(11, 300), 10)
local ten = Store.maxTenAdd(rec(12, 100), 10)
eq(order(ten), "사람12,사람11", "만렙 열 사람은 오른 때의 차례(바뀌지 않았다)")
