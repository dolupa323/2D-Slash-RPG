-- 캐릭터 고르기 화면의 일(Net "Chars" — 이름 확인 · 만들기 · 이름 짓기 · 지우기 · 들어가기 · 나오기) — world.luau에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다.
--  이름을 지을 수 있는가(filtered · nameFree · claim)는 관리자 명령 · 길드도 써서 world.luau에 두고 받아 쓴다. world.luau가 처음 읽힐 때 그 자리에서 Ops.install(World, 그 파일의 것들)을 부른다.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Account = require(lune.sim.account)
local Achieve = require(lune.sim.achieve) -- 업적(계정이 같이 쌓는다 — 2026-10-15)
local Admin = require(script.Parent.admin) -- 누가 관리자인가(서버에만 있다)
local Analytics = require(script.Parent.analytics) -- 플레이어 데이터 기록(로블록스 분석 — 2026-10-15)
local Attend = require(lune.sim.attend) -- 출석(계정에 하루 한 칸 — 2026-10-15)
local Bag = require(lune.sim.bag)
local CLASSES = require(lune.data["classes.generated"])
local Cash = require(lune.sim.cash) -- 유료 상품의 셈(구매 보관함 · 결제 번호 · 주간 수 — 2026-10-20)
local CashServer = require(script.Parent.cash) -- 로블록스 결제(ProcessReceipt · 구매 창 · 게임 패스)
local Hero = require(lune.sim.hero)
local Quests = require(lune.sim.quests)
local Rank = require(lune.sim.rank) -- 명예의 전당(순위판 셋)
local SCENES = require(lune.data["scenes.generated"])
local Store = require(script.Parent.store)
local Tutorial = require(lune.sim.tutorial) -- 튜토리얼 「달빛 꿈」(2026-10-14)

local Ops = { world = {} } -- world = World에 달 함수 · 값
-- 캐릭터 고르기 화면에 보내는 계정의 모습(Account.view) + 숨김 직업(2026-12-23 S845 궁수 — 사용자 "게임에 넣고 생성은 불가능하게 / 먹록에 뜨지도 않아야함 / 나만 생성할수있음"):
--  숨김 직업(공방 design/jobs.js의 hidden — CLASSES.order에 없다)은 관리자에게만 hidden = { 직업 … }으로 알린다 → 그 사람의 만들기 화면에만 그 직업이 더 나온다(client/lune/title.luau).
--  다른 사람에게는 그 목록이 가지 않고, 만들기 요청을 직접 보내도 서버가 받지 않는다(아래 create).
function Ops.selectView(player, acct)
	local view = Account.view(acct)
	if Admin.is(player) then
		local list = {}
		for id, def in CLASSES.classes do
			if def.hidden then
				table.insert(list, id)
			end
		end
		table.sort(list)
		if #list > 0 then
			view.hidden = list
		end
	end
	return view
end

-- world.luau의 것들(install이 채운다 — 이 파일의 함수는 서버가 다 뜬 뒤에만 불린다)
local World: any
local KEEP_TIME, MARKET_WAIT, NAME_BURST, NAME_GAP, claim, describe, filtered, leaveWorld, markName, marketIdle, nameFree, place, pushRank, resumeScene, roomOf, saveAccount, saveSoon, sendParty, sendSelf, sendWho, sessions -- (world.luau의 같은 이름 — 표는 같은 표 · 함수는 같은 함수)

-- 캐릭터 고르기 화면의 일(세계에 캐릭터가 서 있지 않을 때만 — leave만 빼고).
--  check(이름) → { ok, why }: 그 이름을 지을 수 있는가(중복 확인)
--  create(이름, 직업) → { ok, why, id, select }: Lv.1 캐릭터를 만든다
--  name(번호, 이름) → { ok, why, select }: 이름이 없는 캐릭터(계정이 생기기 전의 캐릭터)에 이름을 짓는다
--  delete(번호, 이름) → { ok, why, select }: 캐릭터를 지운다 — 그 캐릭터의 이름을 그대로 적어 보내야 한다(잘못 누른 것이 아님을 서버도 본다)
--  enter(번호) → Ready와 같은 것(self · bag · room …): 그 캐릭터로 세계에 들어간다
--  leave() → { select }: 세계에서 나와 고르기 화면으로(저장하고 나온다)
local function onCharsInner(player, action: string, a: any, b: any, burn: any) -- burn = 만들 때 「달빛 버닝 캐릭터로」(2026-11-27)
	local s = sessions[player]
	if not s or not s.loaded or not s.acct then
		return nil
	end
	local acct = s.acct
	if action == "leave" then
		if s.hero then
			-- (2026-11-19 검토: 나가는 동안 — 저장소에 쓰는 사이 — 다른 요청을 받지 않는다(World.gated). 그 전에는 캐릭터를 적은 뒤 · 저장이 끝나기 전에 온
			--  경매 등록 · 재설정 · 교환이 그대로 처리돼, 적힌 캐릭터에는 물건이 남고 판에는 올라가는 식으로 둘이 될 수 있었다)
			s.leaving = true
			local ok, err = pcall(function()
				marketIdle(s) -- 경매장의 일이 끝난 뒤에 나온다(받을 것이 그 캐릭터의 가방에 들어간 뒤에)
				local waited = 0 -- 이름 바꾸기가 저장소의 대답을 기다리는 중이면 끝난 뒤에(주문서를 먼저 썼다 — 못 바꾸면 이 캐릭터의 가방에 돌려줘야 한다 · 2026-11-19 검토 ②)
				while s.renameBusy and waited < MARKET_WAIT do -- (경매장의 일과 같은 한도 — 30초면 저장소가 느릴 때 주문서를 쓴 채 나가졌다 · 검토 ⑤)
					waited += task.wait(0.1) or 0.1
				end
				leaveWorld(s)
				markName(s)
			end)
			s.leaving = nil
			if not ok then
				warn("[lune] 캐릭터 고르기로 나가다 오류: " .. tostring(err))
			end
		end
		return { select = Ops.selectView(player, acct) }
	elseif s.hero then
		return nil
	end
	if action == "check" then
		-- 저장소 · 글 거르기에 묻는 이름 확인은 한 사람이 한 번에 NAME_BURST번까지 · NAME_GAP초마다 한 번씩 다시 찬다(2026-10-18 검토: 새 이름을 1초에 두 번씩
		--  끝없이 물어 서버의 저장소 몫을 다 쓰면, 들어오는 사람의 계정을 읽지 못해 내보내졌다). 이름의 꼴만 보는 것(글자 수 · 쓸 수 없는 글자)은 그대로 곧장 답한다
		if Account.nameOk(a) then
			local nowC = os.clock()
			s.nameTokens = math.min(NAME_BURST, (s.nameTokens or NAME_BURST) + (nowC - (s.nameAt or nowC)) / NAME_GAP)
			s.nameAt = nowC
			if s.nameTokens < 1 then
				return { ok = false, why = "잠시 뒤에 다시 확인해 주세요" }
			end
			s.nameTokens -= 1
		end
		local ok, why = nameFree(s, a)
		return { ok = ok, why = why }
	elseif action == "keytype" then
		-- 조작 타입을 골랐다(2026-11-24 저녁 — 첫 캐릭터를 만든 뒤의 고르는 판): 계정에 적는다(바꿔 둔 키는 그 타입의 기본으로 — 아직 없다)
		if a ~= "arrow" and a ~= "wasd" then
			return { ok = false, why = "없는 조작 타입입니다" }
		end
		acct.keyType = a
		acct.keys = false
		saveAccount(s)
		return { ok = true, select = Ops.selectView(player, acct) }
	elseif action == "create" then
		if Account.full(acct) then
			return { ok = false, why = ("캐릭터는 %d명까지 만들 수 있습니다"):format(Account.maxChars(acct)) }
		elseif typeof(b) ~= "string" or not CLASSES.classes[b] then
			return { ok = false, why = "없는 직업입니다" }
		elseif CLASSES.classes[b].hidden and not Admin.is(player) then
			return { ok = false, why = "없는 직업입니다" } -- 숨김 직업(궁수 — S845): 관리자만 만든다. 다른 사람에게는 없는 직업과 같은 대답(있다는 것도 알리지 않는다)
		end
		local ok, why = nameFree(s, a)
		if ok then
			ok, why = claim(s, a)
		end
		if not ok then
			return { ok = false, why = why }
		end
		local data = Hero.pack(Hero.new(player.UserId, b))
		data.bag.store = nil
		local ckHow = require(lune.sim.chick).open(acct) -- 만들기 바로 전의 계정으로: 이 새 캐릭터가 병아리가 되는가("new" · "low" · "fresh"(시작한 지 5일 안 — S651) · "again" · nil)
		local c = Account.add(acct, a, b, data, os.time())
		-- 병아리 지원(2026-12-05 S649 · S650 사용자 "아예 캐릭터가 없는경우랑 레벨 50이하 캐릭터만 가진경우로 좀완화하자"): 캐릭터가 없거나 모두 Lv.50 이하인 계정이 만든 새 캐릭터 = 병아리 캐릭터 ·
		--  졸업 전에 병아리를 지웠던 계정이면 이 캐릭터가 이어받는다(sim/chick.luau). 아래 달빛 버닝과 따로 정한다 — 둘 다 받을 수 있다(사용자 S650 "병아리 이벤트+달빛버닝이 가능해야해")
		if c and require(lune.sim.chick).made(acct, ckHow, c.id, os.time()) then
			Analytics.custom(s, "ChickStart", 1, ckHow)
		end
		-- 달빛 버닝(2026-11-27 사용자 "버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식"): 만들 때 「버닝으로」를 고르면(burn = true)
		--  겨울 이벤트 동안 · 이 계정에 아직 버닝 캐릭터가 없을 때만 이 새 캐릭터를 버닝 캐릭터로(계정에 하나 · 바꾸지 못한다)
		local burned = false
		if burn == true and acct.wn then
			local Winter = require(lune.sim.winter)
			burned = Winter.burnPick(acct.wn, c.id, 1, Winter.nowOf(acct.wn), b) == true -- (b = 직업: 새 직업은 이번 겨울 버닝을 받지 않는다 — 2026-12-23)
			if burned then
				Analytics.custom(s, "WinterBurnPick", 1, b)
			end
		end
		saveAccount(s)
		Analytics.made(s)
		return { ok = true, id = c.id, burn = burned, select = Ops.selectView(player, acct) }
	elseif action == "name" then
		local c = Account.find(acct, a)
		if not c or c.name ~= "" then
			return { ok = false, why = "이름을 지을 수 없는 캐릭터입니다" }
		end
		local ok, why = nameFree(s, b, c.id)
		if ok then
			ok, why = claim(s, b)
		end
		if not ok then
			return { ok = false, why = why }
		end
		c.name = b
		saveAccount(s)
		return { ok = true, select = Ops.selectView(player, acct) }
	elseif action == "move" then
		-- 자리 옮기기(2026-12-04 사용자 "캐릭터 선택창에서 캐릭터 배치 위치 바꿀수 있게 해주고"): 고른 캐릭터를 왼쪽(-1) · 오른쪽(+1)의 캐릭터와 바꾼다.
		--  연달아 옮기는 동안은 저장하지 않고 마지막에서 SAVE_SOON초 뒤 한 번(saveSoon · 고르는 화면에서도 — World.saveDue의 orderSoon)
		if not Account.move(acct, a, b) then
			return { ok = false, why = "더 옮길 수 없습니다" }
		end
		s.orderSoon = true
		saveSoon(s)
		return { ok = true, select = Ops.selectView(player, acct) }
	elseif action == "delete" then
		local c = Account.find(acct, a)
		if not c then
			return { ok = false, why = "없는 캐릭터입니다" }
		elseif c.name ~= "" and b ~= c.name then
			return { ok = false, why = "캐릭터의 이름을 똑같이 적어야 지울 수 있습니다" }
		end
		if typeof(c.hero) == "table" and c.hero.cen == 1 and Store.censusAdd then
			task.spawn(Store.censusAdd, c.hero.class, -1, os.time()) -- 직업별 인구에서도 뺀다(2026-11-21)
		end
		if typeof(c.hero) == "table" and typeof(c.hero.guild) == "string" then
			task.spawn(require(script.Parent.guild).charDeleted, player.UserId, c.id, c.hero.guild) -- 길드에서도 뺀다(2026-11-24)
		end
		if typeof(c.hero) == "table" and typeof(c.hero.gapply) == "table" and typeof(c.hero.gapply.g) == "string" then
			task.spawn(require(script.Parent.guild).applyGone, c.hero.gapply.g, Rank.charKey(player.UserId, c.id)) -- 넣어 둔 가입 신청도 거둔다(2026-12-31 S922 — 길드장이 받으면 없는 캐릭터가 길드원이 됐다)
		end
		-- 달빛 버닝 캐릭터를 지우면 버닝의 자리가 빈다(2026-12-01 밤 사용자 "버닝캐릭터를 지우면 다시 버닝캐릭터를 생성할수있는데 수령한 버닝보상을 또받지는못해"):
		--  새 캐릭터를 다시 「버닝으로」 만들 수 있다 · 이미 받은 레벨 달성 보상(acct.wn.burnGot)은 그대로 남아 다시 받지 못한다. 지우는 창이 그것을 알린다(client title.luau)
		if acct.wn and acct.wn.burn == c.id then
			acct.wn.burn = false
		end
		require(lune.sim.chick).deleted(acct, c.id) -- 병아리 지원(2026-12-05): 졸업 전의 병아리 캐릭터면 자리가 빈다(다음에 만드는 캐릭터가 이어받는다 · 받은 보상은 그대로)
		Account.remove(acct, c.id)
		saveAccount(s)
		-- 명예의 전당에서도 뺀다
		local rankKey = Rank.charKey(player.UserId, c.id)
		Store.rankRemove("level", rankKey)
		Store.rankRemove("power", rankKey)
		Store.rankRemove("play", rankKey)
		Store.rankInfoRemove(rankKey)
		if c.name ~= "" and not s.guest then
			Store.freeName(Account.nameKey(c.name), player.UserId) -- 지운 캐릭터의 이름은 다시 누구나 지을 수 있다(내 제안)
		end
		return { ok = true, select = Ops.selectView(player, acct) }
	elseif action == "enter" then
		local c = Account.find(acct, a)
		if not c then
			return nil
		elseif c.name == "" then
			return { ok = false, why = "이름을 먼저 지어야 합니다" }
		end
		-- 이름을 다시 본다: 지은 뒤에 우리 금칙어(Account.nameBanned)가 늘었으면 이름을 비우고 다시 짓게 한다.
		--  Roblox의 글 거르기로는 이제 비우지 않는다(2026-10-26 사용자: "LaNu 라는 닉네임도 지금 똑같은 방식으로 날아갔어 … 이런일이 절대 생기면안된다").
		--  전에는 들어올 때마다 다시 물어 가려져 오면 비웠다 — 지을 때 거르기를 거친 이름(「Ryuville」 · 「LaNu」)이 Roblox의 거르기가 그때그때 달라 지워졌다(세 번 물어도 · S220).
		--  지을 때 모두에게 보이는 글(Broadcast)로 거른 이름이다. 지금 가려져 오면 서버 출력에만 남긴다(제가 정한 것 — create.roblox.com/docs/ui/text-filtering).
		if not s.guest then
			-- 운영자 사칭(2026-10-29 사용자: "이미 생성된경우 닉네임 변경할수있도록 안내해주고 사용 못하게 해야한다"): 관리자 계정이 아니면 같은 길로 이름을 비우고 까닭을 알린다
			--  → 고르기 화면에 그 캐릭터가 「이름 짓기」로 남는다(레벨 · 아이템 · 퀘스트는 그대로). 비운 이름은 장부에서 놓아 준다(그 이름은 다시 누구도 지을 수 없다 — nameOk)
			local staffOk = Admin.is(player)
			if Account.nameBanned(c.name, staffOk) then
				local staff = not staffOk and Account.nameStaff(c.name)
				Store.freeName(Account.nameKey(c.name), player.UserId)
				warn(("[이름] 들어올 때 이름을 비웠다(%s): %s"):format(if staff then "운영자 사칭" else "금칙어", c.name))
				c.name = ""
				saveAccount(s)
				return { ok = false, why = if staff then Account.TEXT.staffGone else Account.TEXT.gone, select = Ops.selectView(player, acct) }
			end
			task.spawn(function()
				local asked, clean = filtered(c.name, player.UserId)
				if asked and not clean then
					warn(("[이름] Roblox 글 거르기가 지금은 가린다(이름은 그대로 둔다): %s · %d"):format(c.name, player.UserId))
				end
			end)
		end
		local hero = Hero.unpack(player.UserId, c.hero)
		if not hero then
			return { ok = false, why = "이 캐릭터를 읽을 수 없습니다" }
		end
		-- 키 설정은 계정의 것(2026-11-07 사용자: "지금 키세팅을 캐릭터별로 해줘야하는 불편함이있어"): 계정에 적힌 키가 있으면 어느 캐릭터든 그 키로 ·
		--  아직 없으면(바꾸기 전의 저장) 이 캐릭터가 바꿔 둔 키를 계정의 것으로 삼는다(먼저 들어간 캐릭터의 것 — 제가 정한 것)
		if acct.keys then
			hero.keys = table.clone(acct.keys)
		elseif next(hero.keys or {}) ~= nil then
			acct.keys = table.clone(hero.keys)
		end
		-- 창고를 늘리는 부탁(「창고 칸 +4」 — 2026-10-18): 이 캐릭터가 이미 끝낸 것은 계정에 붙인다(그 보상이 생기기 전에 끝낸 캐릭터)
		for id, st in hero.quests do
			local def = Quests.def(id)
			if st.done and def and (def.reward.store or 0) > 0 then
				acct.storeGot[id] = true
			end
		end
		hero.storeExtra = Account.storeExtra(acct)
		Bag.loadStore(hero, acct.store) -- 창고는 계정의 것: 어느 캐릭터로 들어가든 같은 창고다
		-- 칭호 창고(2026-12-05 — sim/titles.luau): 계정의 창고에 맡긴 칭호(같은 표 — 맡기고 찾으면 계정에 바로 적힌다) · 이 계정의 다른 캐릭터들이 가진 칭호(같은 칭호를 다시 주지 않게)
		acct.titleBox = acct.titleBox or {}
		hero.titleBox = acct.titleBox
		hero.titleOther = require(lune.sim.titles).others(acct, c.id)
		-- 뺀 맵에 남은 저장(반달 나루 — 2026-10-16 밤): 마지막 맵 · 마지막으로 들른 마을을 그 자리를 대신하는 곳으로(scenes의 gone)
		if hero.last and SCENES.gone[string.match(hero.last, "^(.-)#c?w?p?[nh]?%d+$") or hero.last] then
			hero.last = SCENES.gone[string.match(hero.last, "^(.-)#c?w?p?[nh]?%d+$") or hero.last]
		end
		if hero.home and SCENES.gone[hero.home] then
			hero.home = SCENES.gone[hero.home]
		end
		s.hero, s.cid, s.name = hero, c.id, c.name
		-- 탭이 바뀐 아이템(2026-12-16 S787 — 윤슬 조각 기타 → 소비): 소비 탭이 가득해 기타 탭에 남은 묶음은 계정의 「보관함」으로 → 곧바로 저장(가방 · 보관함이 한 번에)
		if CashServer.unstick(s, hero) > 0 then
			saveAccount(s)
		end
		task.spawn(function() -- 영구 게임 패스(경험치 · 드롭률 1.25배 — 2026-10-22): 로블록스에 물어 이 캐릭터에 얹는다(묻는 동안 들어서는 것을 기다리지 않게)
			if CashServer.applyPasses(s) and s.hero == hero then
				sendSelf(s)
			end
		end)
		acct.last = c.id
		-- 첫 퀘스트를 아직 끝내지 않은 새 캐릭터는 사당 안(사제의 방)에서 시작한다 — 그 밖에는 마지막으로 있던 맵(없으면 마지막 마을 · 시작 마을)
		--  사용자 2026-10-16 밤: "게임을 시작하면 항상 초승달마을에서 시작합니다" → 메이플처럼 나갔던 맵의 시작 자리에서 다시 시작한다(resumeScene)
		local world = Quests.homeOf(hero.quests) -- 다른 세계에서 시작하는 직업(2026-12-24 S851 — 아르테의 「사슴신의 숲」): 달빛 꿈을 꾸지 않고 제 세계에서 깨어난다 · 쓰러지면 그 세계의 마을로
		if world then
			if not (hero.tut.course and not hero.tut.done) then -- (제 판에서 시작하는 새 캐릭터 — 아르테의 「마지막 싸움」: 2026-12-26 S864 · 그 전에 만든 캐릭터는 마친 것으로)
				hero.tut = Tutorial.finished()
			end
			if not (hero.home and SCENES.homes[hero.home] and SCENES.scenes[hero.home].region == world.region) then
				hero.home = world.town
			end
			if hero.last and not (SCENES.scenes[hero.last] and SCENES.scenes[hero.last].region == world.region) then
				hero.last = nil -- (이 세계가 생기기 전에 다른 직업들의 땅에서 만들어진 새 캐릭터 — 그 땅의 자리를 잇지 않는다)
			end
		end
		local startKey, startX, startY = Quests.firstScene(hero.quests, hero.level), nil, nil
		if not startKey then
			startKey, startX, startY = resumeScene(hero)
		end
		if not hero.tut.done and SCENES.scenes[Tutorial.dataOf(hero.tut).scene] then
			startKey, startX, startY = Tutorial.dataOf(hero.tut).scene, nil, nil -- 꿈에서 깨지 않은 새 캐릭터는 꿈(튜토리얼)에서 시작한다(2026-10-14) · 자리는 꿈의 시작 자리(이어하기의 자리를 쓰지 않는다 — 2026-10-18 검토)
		end
		if not SCENES.scenes[startKey] then
			startKey, startX, startY = SCENES.start, nil, nil
		end
		-- 매크로 감옥(2026-11-11 — modules/macroGuard.luau): 이 계정이 아직 갇혀 있으면 검정 방에서 시작한다(어느 캐릭터든 — 감옥은 계정의 것)
		if require(script.Parent.macroGuard).jailedAcct(s) and rawget(SCENES.scenes, require(script.Parent.macroGuard).JAIL) then -- (지역 이름의 한도 — 여기서 부른다)
			startKey, startX, startY = require(script.Parent.macroGuard).JAIL, nil, nil
		end
		local scene = SCENES.scenes[startKey]
		place(s, startKey, startX or scene.spawn.x, startY or scene.spawn.y)
		-- 꿈의 물약 미션에서 다시 들어왔다: 체력은 저장하지 않아 가득 찬 채라 물약을 마실 수 없다 — 그 미션이면 다시 조금 다친 채로(tutChanged와 같은 셈 · 2026-10-18 검토)
		if Tutorial.isDream(s.scene) then
			local def = Tutorial.current(hero.tut)
			if def and Tutorial.kind(def) == "potion" and hero.hp > hero.maxHp * 0.6 then
				hero.hp = math.floor(hero.maxHp * 0.6)
			end
		end
		-- 캐릭터 고르기로 잠깐 나갔다 온 같은 캐릭터: 체력 · 다시 쓰기 · 물약 대기를 이어 간다(leaveWorld의 keep — 쓰러진 채 나갔으면 마을에서 가득 찬 채로)
		local kept = s.keep and s.keep[c.id]
		if kept then
			s.keep[c.id] = nil
			if World.now - kept.at <= KEEP_TIME then
				if kept.alive and kept.hp > 0 then
					hero.hp = math.clamp(math.floor(kept.hp), 1, hero.hp) -- (꿈의 물약 미션이면 위에서 덜어 둔 체력보다 많아지지 않게)
				end
				for k, v in kept.cds do
					if v > World.now then
						hero.cds[k] = v
					end
				end
				hero.potionWait = math.max(hero.potionWait or 0, (kept.potionWait or 0) - (World.now - kept.at))
			end
		end
		roomOf(s.field)
		s.dirty = true
		s.rankSent = nil
		markName(s)
		pushRank(s) -- 들어오자마자 순위판에 올린다(명예의 전당)
		Analytics.begin(s) -- 이 캐릭터의 기록을 시작한다(레벨 · 퀘스트 · 달돈을 이 때부터 견준다)
		-- 출석: 오늘 처음이면 칸이 찬다(어느 캐릭터든 계정에 하루 한 칸) — 화면이 판을 물을 때 「오늘 처음」(fresh)이라 알려 창을 한 번 띄운다
		if Attend.checkIn(acct.att, os.time()) then
			Achieve.add(acct.ach, "attend")
			Cash.passAdd(acct, "attend", os.time()) -- 달빛 패스: 출석 = 달빛 2(2026-10-20)
			s.attFresh = true
		end
		acct.cd = acct.cd or require(lune.sim.countdown).new()
		if require(lune.sim.countdown).checkIn(acct.cd) then -- 겨울 카운트다운의 도장(2026-11-24 — 출석과 같은 때 · 계정에 하루 하나)
			s.cdFresh = true
			s.dirty = true
		end
		acct.wn = acct.wn or require(lune.sim.winter).new()
		require(lune.sim.winter).apply(acct.wn, hero, s.cid) -- 겨울 이벤트(2026-11-24): 이 캐릭터의 버닝 · 계정의 사냥 버프 · 프리미엄의 덤(이벤트 동안만)
		s.achAlive = hero.alive
		task.defer(sendWho, s.scene) -- 먼저 와 있던 사람들에게 내가 왔다고 알린다
		sendParty({ player.UserId })
		if World.moonJoin then
			World.moonJoin(s) -- 달돈 마켓에 받을 것이 있으면 조금 뒤에 알린다(2026-12-23 S847)
		end
		return describe(s)
	end
	return nil
end


-- 캐릭터 만들기 · 들어가기 · 지우기 · 나오기는 한 사람에 하나씩(2026-10-18 검토): 저장소를 기다리는 사이에 「지우기」가 끼어들면, 지운 캐릭터로 들어가
--  창고가 저장되지 않는 채 물건을 꺼내 경매에 올리면 물건이 둘이 됐다 · 만들기 둘을 같이 보내면 이름이 장부에만 남거나 같은 이름이 둘 생겼다. 이름 확인(check)은 읽기만 해서 막지 않는다
local function onChars(player, action: string, a: any, b: any, burn: any)
	local s = sessions[player]
	if action == "check" or not s then
		return onCharsInner(player, action, a, b, burn)
	end
	if s.charsBusy then
		return { ok = false, why = "앞의 일을 처리하고 있습니다. 잠시만 기다려 주세요" }
	end
	s.charsBusy = true
	local ok, res = pcall(onCharsInner, player, action, a, b, burn)
	s.charsBusy = false
	if not ok then
		warn("[lune] 캐릭터 일에서 오류: " .. tostring(res))
		return nil
	end
	return res
end

Ops.onChars = onChars

-- world.luau가 부른다: 그 파일의 것들을 받아 두고 World에 함수 · 값을 단다
function Ops.install(w, d)
	World = w
	KEEP_TIME, MARKET_WAIT, NAME_BURST, NAME_GAP, claim, describe, filtered, leaveWorld, markName, marketIdle, nameFree, place, pushRank, resumeScene, roomOf, saveAccount, saveSoon, sendParty, sendSelf, sendWho, sessions = d.KEEP_TIME, d.MARKET_WAIT, d.NAME_BURST, d.NAME_GAP, d.claim, d.describe, d.filtered, d.leaveWorld, d.markName, d.marketIdle, d.nameFree, d.place, d.pushRank, d.resumeScene, d.roomOf, d.saveAccount, d.saveSoon, d.sendParty, d.sendSelf, d.sendWho, d.sessions
	for _, name in { "KEEP_TIME", "MARKET_WAIT", "NAME_BURST", "NAME_GAP", "claim", "describe", "filtered", "leaveWorld", "markName", "marketIdle", "nameFree", "place", "pushRank", "resumeScene", "roomOf", "saveAccount", "saveSoon", "sendParty", "sendSelf", "sendWho", "sessions" } do
		assert(d[name] ~= nil, "charsOps: world.luau가 " .. name .. "을 넘기지 않았다")
	end
	for k, f in Ops.world do
		w[k] = f
	end
	return Ops
end

return Ops
