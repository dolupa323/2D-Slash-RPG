-- 「달의 계승자」 — 캐릭터 고르기에서 캐릭터의 자리 옮기기(2026-12-04 사용자 "그 캐릭터 선택창에서 캐릭터 배치 위치 바꿀수 있게 해주고").
--  보는 것: ① Account.move — 고른 캐릭터를 왼쪽(-1) · 오른쪽(+1)의 캐릭터와 바꾼다 · 끝에서는 옮기지 않는다 · 이상한 값은 받지 않는다
--   ② 서버 Chars "move" — 고르는 화면의 차례(Account.view)가 바뀐다 · 고르는 화면에서도 곧 저장(saveSoon → World.saveDue — 캐릭터가 없어도) · 들어간 뒤에는 받지 않는다
--   ③ 화면(client title.luau)의 「< 왼쪽으로」 · 「오른쪽으로 >」 글(design/title.js — 영문 있음)
local Account = req("ReplicatedStorage/shared/lune/sim/account")

-- ① 계정의 셈
do
	local acct = Account.new()
	local a = Account.add(acct, "가나", "axion", {}, 1)
	local b = Account.add(acct, "다라", "riven", {}, 2)
	local c = Account.add(acct, "마바", "mooni", {}, 3)
	local function order(): string
		local t = {}
		for _, x in acct.chars do
			table.insert(t, x.name)
		end
		return table.concat(t, ",")
	end
	eq(order(), "가나,다라,마바", "만든 차례")
	expect(Account.move(acct, c.id, -1), "마바를 왼쪽으로")
	eq(order(), "가나,마바,다라", "마바가 다라와 자리를 바꿨다")
	expect(Account.move(acct, a.id, 1), "가나를 오른쪽으로")
	eq(order(), "마바,가나,다라", "가나가 마바와 자리를 바꿨다")
	eq(Account.move(acct, c.id, -1), false, "맨 왼쪽은 더 왼쪽으로 가지 않는다")
	eq(Account.move(acct, b.id, 1), false, "맨 오른쪽은 더 오른쪽으로 가지 않는다")
	eq(Account.move(acct, a.id, 2), false, "한 칸씩만(±1)")
	eq(Account.move(acct, a.id, "1" :: any), false, "숫자가 아니면 받지 않는다")
	eq(Account.move(acct, 999, 1), false, "없는 캐릭터")
	eq(order(), "마바,가나,다라", "받지 않은 것은 차례를 바꾸지 않는다")
	-- 싸고 풀어도 차례가 그대로다(저장)
	local back = Account.unpack(Account.pack(acct))
	local t = {}
	for _, x in back.chars do
		table.insert(t, x.name)
	end
	eq(table.concat(t, ","), "마바,가나,다라", "저장했다 불러와도 옮긴 차례")
	local v = Account.view(acct)
	eq(v.chars[1].name, "마바", "고르는 화면의 첫 칸 = 옮긴 차례의 첫 캐릭터")
end

-- ② 서버
local handlers = {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function() end,
	OnServer = function(name, fn)
		handlers[name] = fn
	end,
})
local function signal()
	return { Connect = function() end }
end
SERVICE("Players", { PlayerAdded = signal(), PlayerRemoving = signal(), GetPlayers = function() return {} end })
SERVICE("RunService", { Heartbeat = signal() })
SERVICE("MessagingService", { PublishAsync = function() end, SubscribeAsync = function() end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names, saves = {}, {}, 0
MOCK("ServerScriptService/server/lune/modules/store", {
	lock = function() return true end, unlock = function() end,
	loadAccount = function(id) return disk[id] end, saveAccount = function(id, data) disk[id] = data; saves += 1; return true end, loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end, claimName = function(key, id) names[key] = id; return true end, freeName = function(key) names[key] = nil end,
	rankSet = function() end, rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end, marketRead = function() return true, nil end, marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local p = { UserId = 24101, Name = "o24101", DisplayName = "o", attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
handlers.Ready(p)
local ids = {}
for i, cls in { "axion", "riven", "salamander" } do
	local made = handlers.Chars(p, "create", "자리" .. ({ "가", "나", "다" })[i], cls)
	expect(made and made.ok, "캐릭터를 만들었다 " .. cls)
	table.insert(ids, made.id)
end
local function names3(sel): string
	local t = {}
	for _, c in sel.chars do
		table.insert(t, c.class)
	end
	return table.concat(t, ",")
end
local res = handlers.Chars(p, "move", ids[3], -1)
expect(res and res.ok and res.select, "셋째(살라맨더)를 왼쪽으로 옮겼다")
eq(names3(res.select), "axion,salamander,riven", "고르는 화면의 차례가 바뀌었다")
res = handlers.Chars(p, "move", ids[3], -1)
eq(names3(res.select), "salamander,axion,riven", "한 번 더 왼쪽으로 — 맨 앞")
res = handlers.Chars(p, "move", ids[3], -1)
expect(res and res.ok == false and res.why ~= nil, "맨 앞에서는 더 옮기지 않고 까닭을 알린다")
-- 연달아 옮기는 동안은 저장하지 않고, 곧 저장(saveSoon)이 고르는 화면에서도 돈다
local s = World.session(p)
expect(s.dirty and s.soon ~= nil and s.orderSoon == true, "옮기면 곧 저장하기로 적는다(고르는 화면 — 캐릭터가 없어도)")
local before = saves
s.soon = 0
World.saveDue()
local waited = 0
while saves == before and waited < 30 do
	task.wait()
	waited += 1
end
expect(saves > before, "곧 저장의 때가 되면 저장한다(그 전: 캐릭터가 들어가 있을 때만 저장해 고르는 화면에서는 저장하지 않았다)")
local saved = Account.unpack(disk[p.UserId])
local t = {}
for _, c in saved.chars do
	table.insert(t, c.class)
end
eq(table.concat(t, ","), "salamander,axion,riven", "저장된 차례 = 옮긴 차례")
-- 들어간 뒤에는 받지 않는다(고르는 화면의 일)
handlers.Chars(p, "enter", ids[1])
eq(handlers.Chars(p, "move", ids[1], 1), nil, "캐릭터로 들어가 있는 동안은 자리를 옮기지 않는다")
World.removePlayer(p)

-- ③ 화면의 글
local T = req("ReplicatedStorage/shared/lune/data/title.generated")
local TXT = T.text
expect(TXT and TXT.moveLeft == "< 왼쪽으로" and TXT.moveRight == "오른쪽으로 >", "단추의 글(design/title.js)")
