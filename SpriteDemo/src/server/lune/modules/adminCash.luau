-- 관리 창 「캐시」 탭의 명령(2027-01-01 S934 사용자 "이런거 내가 어드민기능으로 바로 획득할수있는기능 붙여 그래야 탈것이랑 이것저것 다 테스트하지").
--  부르는 곳은 adminOps.luau의 onAdmin 하나 — 관리자인지는 거기서 계정 번호로 가린 뒤다(Admin.is). 여기서는 그 물건이 정말 있는지(sim/cosAll.luau) · 수가 맞는지를 본다.
--   what "cos" · a = 갈래(mount · pet · chair · wskin · horn · dskin · bubble · ntag · box) · b = 이름표("*" = 그 갈래 모두) · c = "use" | "stop" | "give" | "take" | 상자의 수
--   use  = 없으면 받고 바로 쓴다(탄다 · 꺼낸다 · 앉는다 · 장착한다 — 가방 「캐시」 탭에서 누른 것과 같은 길: cashOps.onCash)
--   stop = 그만 쓴다 · give = 받기만 한다 · take = 이 탭에서 받은 것만 뺀다(산 것 · 얻은 것은 그대로)
--  돌려주는 것 { ok, msg, cash = 상점 상태(가진 것 — 화면이 가방 · 이 탭을 고쳐 그린다) }
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local All = require(lune.sim.cosAll)
local Bag = require(lune.sim.bag)
local Cash = require(lune.sim.cash)
local CashServer = require(script.Parent.cash)

local AdminCash = {}

local function reply(s, ok: boolean, msg: string)
	local view = Cash.view(s.acct, os.time(), s.passes, s.hero.level, CashServer.prices(), CashServer.stocks(), s.hero)
	view.ok, view.riding = true, s.riding == true
	return { ok = ok, msg = msg, cash = view }
end

-- 쓴다 · 그만 쓴다 → cashOps의 대답 { ok, why }
local function use(player, s, kind: string, id: string, on: boolean)
	local onCash = require(script.Parent.cashOps).onCash
	local c = s.acct.bm
	if kind == "chair" then
		return onCash(player, "chair", if on then { a = "open", id = id, d = 1 } else { a = "stand" })
	elseif kind == "pet" then
		local out = Cash.petsOut(c)
		if (table.find(out, id) ~= nil) == on then
			return { ok = true }
		elseif on and #out >= Cash.PET_MAX then
			Cash.petRemove(c, out[1]) -- (셋이 차 있으면 가장 먼저 꺼낸 것을 넣고 꺼낸다 — 하나씩 눌러 가며 보게 · 제가 정한 것)
		end
		return onCash(player, "pet", id)
	end
	return onCash(player, if kind == "mount" then "ride" else kind, if on then id else false)
end

-- World = 서버 · d = { saveSoon, sendBag, sendWho }
function AdminCash.run(World, d, player, s, kind: any, id: any, how: any)
	if not s.acct or not s.acct.bm or s.guest then
		return { ok = false, msg = "캐릭터로 들어온 뒤에 쓴다" }
	end
	local k = All.kind(kind)
	local all = id == "*"
	if not k or not (all or All.find(kind, id)) then
		return { ok = false, msg = "없는 물건이다" }
	elseif World.lunaHeld(s) then
		return { ok = false, msg = "앞의 구매를 처리하는 중이다" }
	end
	local c = s.acct.bm
	if kind == "box" then
		if all or typeof(how) ~= "number" or how ~= how or how ~= math.floor(how) or how < 1 or how > All.BOX_MAX then
			return { ok = false, msg = ("수는 1~%d"):format(All.BOX_MAX) }
		end
		local ok, why = Bag.give(s.hero, id, how)
		if not ok then
			return { ok = false, msg = why or Bag.FULL }
		end
		s.dirty = true
		d.saveSoon(s)
		d.sendBag(s)
		return reply(s, true, "가방 「소비」 탭에 넣었다")
	end
	local list = if all then All.list(kind) else { All.find(kind, id) }
	local n = 0
	if how == "give" or (how == "use" and not all) then
		for _, q in list do
			if All.give(c, kind, q.id) then
				n += 1
			end
		end
	elseif how == "take" then
		for _, q in list do
			local rode = kind == "mount" and c.mount == q.id
			if All.take(c, kind, q.id) then
				n += 1
				if rode and c.mount ~= q.id then
					s.riding = false -- (타고 있던 것을 뺐다 — 내린다)
				end
			end
		end
	elseif how ~= "stop" or all then
		return { ok = false, msg = "모르는 일이다" }
	end
	if n > 0 then
		s.dirty = true
		d.saveSoon(s)
	end
	if how == "give" then
		return reply(s, true, ("%d개를 받았다"):format(n))
	elseif how == "take" then
		if n > 0 then
			if kind == "chair" then
				require(script.Parent.chairOps).recheck(s) -- (펴 둔 의자를 뺐으면 접는다)
				require(script.Parent.guild).chairRecheck(s) -- (길드 하우스에 놓아 둔 것도 곧 확인한다)
			end
			if s.scene then
				d.sendWho(s.scene)
			end
		end
		return if n > 0 or all then reply(s, true, ("%d개를 뺐다"):format(n)) else reply(s, false, "이 탭에서 받은 것이 아니라서 빼지 않는다")
	end
	local got = use(player, s, kind, id, how == "use")
	if typeof(got) ~= "table" or got.ok ~= true then
		return reply(s, false, (typeof(got) == "table" and got.why) or "지금은 쓸 수 없다") -- (받기는 했다 — 칸에 「가짐」으로 보인다)
	end
	return reply(s, true, if how == "stop" then "그만 쓴다" elseif n > 0 then "받아서 바로 쓴다" else "이제 이것을 쓴다")
end

return AdminCash
