-- 「모두 함께 눈사람」(2026-12-01 — 겨울 내내 ㉯ · 공방 design/winter.js more.snowman): 모든 서버의 「눈 치우기」 받기의 합.
--  이 서버에서 받은 것(add)을 모아 두었다가 EVERY초마다 한 번 세계 저장소의 한 칸(Store.logAdd — 열쇠 snowman.key)에 더하고, 그 합을 읽어 sim/winterMore.luau의 More.total에 둔다.
--  저장소에 적지 못하면 다음에 다시 더한다(잃지 않는다). 합은 조금 늦게 따라온다(다른 서버의 것은 길어야 EVERY초 뒤).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage:WaitForChild("shared"):WaitForChild("lune")
local More = require(lune.sim.winterMore)
local Store = require(script.Parent.store)

local Together = {}
Together.EVERY = 60
-- 「모두 함께」 둘(2026-12-23 S846): 1 = 눈사람(눈 치우기) · 2 = 달집(「설날 대축제」의 민속놀이 판) — 저장소의 칸 · 합의 이름(More)만 다르다
local LINES = { { key = More.DATA.snowman.key, total = "total", pending = 0 } }
if More.DATA.daljip then
	table.insert(LINES, { key = More.DATA.daljip.key, total = "total2", pending = 0 })
end
local last, busy = -1e9, false

-- 이 서버에서 눈 치우기를 n번 받았다(which = 2면 민속놀이 n판)
function Together.add(n: number, which: number?)
	local L = LINES[which or 1]
	if n > 0 and L then
		L.pending += n
		More[L.total] += n -- (이 서버의 화면에는 바로 — 저장소의 합은 다음 맞춤 때)
	end
end
-- 자주 불러도 된다(EVERY초에 한 번만 저장소에 간다)
function Together.tick(clock: number?)
	local now = clock or os.clock()
	if busy or now - last < Together.EVERY or not Store.logAdd or not Store.logGet then
		return
	end
	last, busy = now, true
	task.spawn(function()
		for _, L in LINES do
			local add = L.pending
			L.pending = 0
			if add > 0 then
				local ok = Store.logAdd(L.key, function(old)
					return { n = (if typeof(old) == "table" and typeof(old.n) == "number" then old.n else 0) + add }
				end)
				if not ok then
					L.pending += add
				end
			end
			local got = Store.logGet(L.key)
			if typeof(got) == "table" and typeof(got.n) == "number" then
				More[L.total] = got.n + L.pending
			end
		end
		busy = false
	end)
end

return Together
