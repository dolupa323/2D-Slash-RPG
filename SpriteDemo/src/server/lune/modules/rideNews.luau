-- 보스의 탈것이 나왔다는 소식(2026-12-30 S910 — 하드 「검은 심장의 잔재」의 「되살아난 잔재」 · 1만 번에 한 번): 이 서버의 모두에게 바로 · 다른 서버로는 MessagingService.
--  최초 격파(firstClear.luau)와 같은 길 — 보낸 서버에도 소식이 돌아오므로 띄운 번호를 기억해 두 번 띄우지 않는다. 소식 = { id, boss(이름표), hard, name(얻은 사람의 캐릭터 이름), ride(탈것의 이름표) }
local MessagingService = game:GetService("MessagingService")

local RideNews = {}
RideNews.TOPIC = "LuneBossRide"
local deliver: (any) -> () = function() end
local seen, order = {}, {}
local serial = 0

local function remember(id: string)
	seen[id] = true
	table.insert(order, id)
	while #order > 50 do
		seen[table.remove(order, 1)] = nil
	end
end

function RideNews.start(fn: (any) -> ())
	deliver = fn
	task.spawn(function()
		pcall(function()
			MessagingService:SubscribeAsync(RideNews.TOPIC, function(msg)
				local d = msg and msg.Data
				if typeof(d) == "table" and typeof(d.id) == "string" and typeof(d.ride) == "string" and typeof(d.name) == "string" and not seen[d.id] then
					remember(d.id)
					deliver(d)
				end
			end)
		end)
	end)
end

function RideNews.send(news)
	serial += 1
	news.id = ("%s-%d-%d-%d"):format(tostring(news.ride), os.time(), serial, math.random(1, 1e9))
	remember(news.id)
	deliver(news)
	task.spawn(function()
		pcall(function()
			MessagingService:PublishAsync(RideNews.TOPIC, news)
		end)
	end)
end

return RideNews
