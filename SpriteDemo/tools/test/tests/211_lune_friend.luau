-- 「달의 계승자」 — 친구 · 귓속말(2026-11-27 사용자 "오케이 1,2,3 작업해" ③ — 메이플의 친구 목록 · 귓속말).
--  2026-11-28 다시: 친구 신청 = 닉네임으로(사용자 "친구신청을 띄운다음에 모달에서 닉네임을 입력해서 보내면 상대가 받으면 친구가 되는형식으로해야지 길드원 받는것처럼") ·
--   귓속말이 일반 채팅과 갈리게(사용자 "귓속말이 지금 귓속말이 맞아? 그냥 채팅으로 나오는거같은데").
--  보는 것:
--   ① 셈(shared/lune/sim/friend.luau): 저장된 목록 되살리기(꼴 · 50명) · 넣기 · 지우기 · 가득 · 새로 적기 · 화면의 줄의 차례 · 귓속말 말머리(/ㅈ · /ㄱ도) · 채널 이름 · 신청함의 꼴(7일 · 30개)
--   ② 서버(modules/friend.luau — world.luau의 Friend): 닉네임으로 보내기(앞뒤 빈칸 · 이미 보냄 · 나 · 없는 이름 · 꿈 · 내 계정 · 틈) → 받은 사람의 신청함 · FriendAsk ·
--      수락 → 둘 다의 목록 · 보낸 사람에게 알림 / 다른 서버 · 접속하지 않은 사람(신청함에 남는다 → 답이 오면 목록에) / 들어온 뒤 알림(한 번만) / 거절 → 답 /
--      서로 보내면 친구 / 취소 / 상대의 신청함이 가득 · 접속 표시 · 귓속말 채널 · 지우기(내 목록만) · 가득 · 저장 · 나가면 채널을 걷는다(신청함은 남는다)
--   ③ 받은 신청 상자의 자리 · 채팅의 「귓속말」 탭 · 귓속말의 색(다른 글과 갈린다) · 앞머리
--   ④ 친구 창을 화면 없이 짓고 눌러 본다: 탭 셋 · 받은 신청 「수락」 「거절」 · 보낸 신청 「취소」 · 「친구 신청」 상자(빈 칸 · 안 됨 · 보냄 · 닫기) · 크기 · 자리
local SCENES = req("ReplicatedStorage/shared/lune/data/scenes.generated")
local UI = req("ReplicatedStorage/shared/lune/data/ui.generated")
local Sim = req("ReplicatedStorage/shared/lune/sim/friend")
local Hero = req("ReplicatedStorage/shared/lune/sim/hero")
local Tutorial = req("ReplicatedStorage/shared/lune/sim/tutorial")
local TOWN = SCENES.start
local MAX = Sim.RULE.max

-- ---- ① 셈 ----
do
	eq(MAX, 50, "친구는 캐릭터마다 50명")
	local raw = { c1_1 = { n = "가", c = "riven", l = 30, at = 5 }, bad = { n = "x" }, c2_1 = { n = "", c = "axion" }, c3_1 = { n = "다", c = "?", l = -3, at = 1 }, [7] = { n = "y" } }
	local list = Sim.clean(raw)
	expect(list.c1_1 and list.c1_1.n == "가" and list.c1_1.c == "riven" and list.c1_1.l == 30, "꼴이 맞는 것은 그대로")
	expect(list.bad == nil and list.c2_1 == nil and list[7] == nil, "열쇠 · 이름이 이상한 것은 버린다")
	expect(list.c3_1 and list.c3_1.c == "axion" and list.c3_1.l == 1, "직업 · 레벨이 이상하면 처음 값")
	eq(Sim.count(Sim.clean(nil)), 0, "없으면 빈 목록")
	local many = {}
	for i = 1, MAX + 7 do
		many["c" .. i .. "_1"] = { n = "사람" .. i, c = "axion", l = 1, at = i }
	end
	local cut = Sim.clean(many)
	eq(Sim.count(cut), MAX, "50명을 넘는 저장은 50명까지(먼저 친구가 된 차례)")
	expect(cut["c1_1"] ~= nil and cut["c" .. (MAX + 1) .. "_1"] == nil, "늦게 된 친구가 잘린다")
	local l2 = {}
	expect(Sim.add(l2, "c9_2", { name = "나무", class = "mooni", level = 77 }, 100) == true, "넣는다")
	local ok, why = Sim.add(l2, "c9_2", { name = "나무", class = "mooni", level = 77 }, 101)
	expect(ok == nil and why == "have", "같은 사람은 두 번 넣지 않는다")
	expect(Sim.touch(l2, "c9_2", "나무2", "mooni", 80) == true and l2.c9_2.n == "나무2" and l2.c9_2.l == 80, "새 이름 · 레벨을 적는다(바뀌었다)")
	expect(Sim.touch(l2, "c9_2", "나무2", "mooni", 80) == false, "같으면 바뀌지 않았다")
	expect(Sim.remove(l2, "c9_2") and not Sim.remove(l2, "c9_2"), "지운다 · 없는 것은 못 지운다")
	-- 화면의 줄: 같은 서버 → 다른 서버 → 접속 안 함 · 안에서는 이름
	local rows = Sim.rows({ c1_1 = { n = "다", c = "axion", l = 1, at = 1 }, c2_1 = { n = "가", c = "axion", l = 1, at = 1 }, c3_1 = { n = "나", c = "axion", l = 1, at = 1 }, c4_1 = { n = "라", c = "axion", l = 1, at = 1 } },
		{ c1_1 = { on = true, same = false, place = "hunt" }, c3_1 = { on = true, same = true, place = TOWN }, c4_1 = { on = true, same = true, place = false } })
	eq(table.concat({ rows[1].name, rows[2].name, rows[3].name, rows[4].name }, ","), "나,라,다,가", "같은 서버(나 · 라) → 다른 서버(다) → 접속 안 함(가)")
	expect(rows[1].whisper and rows[2].whisper and not rows[3].whisper and not rows[4].whisper, "귓속말은 같은 서버의 친구에게만")
	expect(rows[2].place == false and rows[3].place == "hunt" and rows[4].place == nil, "자리 = 장면 · 알리지 않는 자리 false · 접속 안 함 nil")
	-- 귓속말 말머리
	local k, n, b = Sim.parseWhisper("/w 사냥꾼 안녕 친구야")
	expect(k == "to" and n == "사냥꾼" and b == "안녕 친구야", "「/w 이름 할 말」")
	k, n, b = Sim.parseWhisper("/귓 Hunter hi")
	expect(k == "to" and n == "Hunter" and b == "hi", "「/귓 이름 할 말」")
	k, n, b = Sim.parseWhisper("/W 사냥꾼")
	expect(k == "to" and n == "사냥꾼" and b == "", "할 말이 없으면 빈 글(화면이 쓰는 법을 알린다)")
	k, n, b = Sim.parseWhisper("/r 고마워")
	expect(k == "reply" and n == nil and b == "고마워", "「/r 할 말」 = 마지막 상대에게")
	expect(Sim.parseWhisper("안녕하세요") == nil and Sim.parseWhisper("/wave") == nil and Sim.parseWhisper("") == nil, "보통 글 · 다른 말머리는 귓속말이 아니다")
	eq(Sim.channelName(9, 3), Sim.channelName(3, 9), "누가 먼저 보내도 같은 채널")
	expect(Sim.isChannel(Sim.channelName(3, 9)) and not Sim.isChannel("RBXGeneral") and not Sim.isChannel(UI.chatUi.party.channel), "귓속말 채널을 가린다")
end

-- ---- ①-2 신청함의 꼴(2026-11-28) ----
do
	local now = 1000000
	local b = Sim.box(nil, now)
	expect(#b.ins == 0 and #b.ans == 0 and #b.outs == 0, "없으면 빈 신청함")
	b = Sim.box({
		ins = {
			{ k = "c1_1", u = 1, n = "가", c = "riven", l = 30, to = "나", at = now - 10 },
			{ k = "bad", u = 1, n = "x", to = "나", at = now },
			{ k = "c2_1", u = 2, n = "늙은", c = "axion", l = 1, to = "나", at = now - Sim.RULE.inLife - 1 },
			{ k = "c3_1", u = 3, n = "", to = "나", at = now },
		},
		ans = { { k = "c4_1", n = "답", c = "mooni", l = 9, f = "c5_1", t = "답", yes = true, at = now }, { k = "c4_1", n = "답", f = "zz", at = now } },
		outs = { { t = "멀리", n = "멀리", u = 9, f = "c5_1", at = now }, { t = "멀리", n = "멀리", u = "x", f = "c5_1", at = now } },
	}, now)
	expect(#b.ins == 1 and b.ins[1].n == "가" and b.ins[1].c == "riven", "꼴이 맞고 7일 안의 신청만 남는다")
	expect(#b.ans == 1 and b.ans[1].yes == true and #b.outs == 1, "답 · 보낸 신청도 꼴이 맞는 것만")
	local many = { ins = {} }
	for i = 1, 40 do
		table.insert(many.ins, { k = "c" .. i .. "_1", u = i, n = "사람" .. i, c = "axion", l = 1, to = "나", at = now - 100 + i })
	end
	local cut = Sim.box(many, now)
	expect(#cut.ins == Sim.RULE.inMax and cut.ins[1].n == "사람40", ("받은 신청은 새것부터 %d개까지"):format(Sim.RULE.inMax))
	local k = Sim.parseWhisper("/ㅈ 사냥꾼 안녕")
	expect(k == "to", "한글 자판으로 친 「/ㅈ」 = /w")
	k = Sim.parseWhisper("/ㄱ 응")
	expect(k == "reply", "한글 자판으로 친 「/ㄱ」 = /r")
end

-- ---- ② 서버 ----
local handlers, sent = {}, {}
MOCK("ReplicatedStorage/shared/lune/net/net", {
	FireClient = function(name, player, ...)
		table.insert(sent, { name = name, player = player, args = { ... } })
	end,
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
SERVICE("MemoryStoreService", { GetHashMap = function() error("(시험: MemoryStore 없음 — 이 파일의 메모리)") end })
SERVICE("TextService", { FilterStringAsync = function(_, text) return { GetNonChatStringForBroadcastAsync = function() return text end } end })
local disk, names, fboxes = {}, {}, {}
local RG = { ok = true, v = {}, n = 0 } -- 순위판(레벨 판)의 점수 — 이 서버에 없는 친구의 레벨(2026-12-23 S848)
MOCK("ServerScriptService/server/lune/modules/store", {
	rankGet = function(board, key)
		expect(board == "level", "친구 창은 레벨 판만 읽는다")
		RG.n += 1
		return RG.ok, RG.v[key]
	end,
	friendRead = function(key) return true, fboxes[key] end, -- 친구 신청함(2026-11-28 — LuneFriend_v1 m_<번호>)
	friendUpdate = function(key, fn)
		local new, x, y = fn(fboxes[key])
		if new ~= nil then
			fboxes[key] = new
		end
		return true, x, y, fboxes[key]
	end,
	lock = function() return true end,
	unlock = function() end,
	loadAccount = function(id) return disk[id] end,
	saveAccount = function(id, data) disk[id] = data; return true end,
	loadOld = function() return nil end,
	nameOwner = function(key) return names[key] end,
	claimName = function(key, id) names[key] = id; return true end,
	freeName = function(key) names[key] = nil end,
	rankSet = function() end,
	rankRaise = function() end, rankRemove = function() end, rankTop = function() return {} end,
	rankInfoSet = function() end, rankInfoGet = function() return nil end, rankInfoRemove = function() end,
	isOffline = function() return false end,
	marketRead = function() return true, nil end,
	marketUpdate = function(_, fn) return true, nil, nil, fn(nil) end,
})
-- 귓속말 채널: 시험에는 TextChatService가 없다 — 지은 채널 · 걷은 사람을 적는다
local FriendMod = req("ServerScriptService/server/lune/modules/friend")
local made, dropped = {}, {}
FriendMod.textChannel = function(from, to)
	local name = Sim.channelName(from.UserId, to.UserId)
	made[name] = true
	return name
end
FriendMod.dropTextChannels = function(uid)
	table.insert(dropped, uid)
end
local World = req("ServerScriptService/server/lune/modules/world")
World.start()
local function last(name, player)
	for i = #sent, 1, -1 do
		if sent[i].name == name and sent[i].player == player then
			return sent[i].args
		end
	end
	return nil
end
local function join(uid, name, cls, where)
	local p = { UserId = uid, Name = name, DisplayName = name, attrs = {}, SetAttribute = function(self, k, v) self.attrs[k] = v end, Kick = function() end }
	handlers.Ready(p)
	local made2 = handlers.Chars(p, "create", name, cls)
	handlers.Chars(p, "enter", made2.id)
	if where then
		World.jump(p, where)
	end
	return p, World.session(p)
end
local pa, a = join(21101, "마을사람", "axion", TOWN)
local pb, b = join(21102, "사냥꾼", "riven", "hunt")
local pc, c = join(21103, "셋째", "mooni", "hunt")
local pd, d = join(21104, "꿈꾸는이", "reaper", nil)
expect(Tutorial.isDream(d.scene), "막 만든 캐릭터는 꿈에 있다")
local function F(p, action, x)
	local s = World.session(p)
	if s and action == "send" then
		s.fsendAt = nil -- (보내는 틈 sendGap초 — 시험은 기다리지 않는다: 틈은 아래에서 따로 본다)
	end
	return handlers.Friend(p, action, x)
end
local function keyOf(s)
	return ("c%d_%d"):format(s.player.UserId, s.cid)
end
-- 서버의 시계(시험의 가짜 시계 — mock.luau의 os.time = 1700000000 + 흐른 초): 신청함의 때는 이 시계로 적힌다
local SRV = 1700001000
local function box(uid)
	return Sim.box(fboxes["m_" .. uid], SRV + 3000)
end
local function fill(t, name)
	return (string.gsub(t, "{name}", name))
end
do
	-- 처음: 빈 목록 · 빈 신청함
	local r = F(pa, "view")
	expect(r and r.ok and r.view and r.view.count == 0 and r.view.max == MAX and #r.view.rows == 0, "처음에는 친구가 없다")
	expect(#r.view.ins == 0 and #r.view.outs == 0 and r.view.who == nil, "받은 · 보낸 신청이 없다 · 「이 서버의 사람」 목록은 걷었다")
	-- 닉네임으로 보낸다 → 받은 사람의 신청함 · 받은 사람에게 FriendAsk(같은 서버 = 바로)
	table.clear(sent)
	r = F(pa, "send", "  사냥꾼 ")
	expect(r.ok and r.why == fill(Sim.WORDS.sentTo, "사냥꾼"), "친구 신청을 보냈다(앞뒤 빈칸은 뗀다)")
	local ask = last("FriendAsk", pb)
	expect(ask ~= nil and ask[1].name == "마을사람" and ask[1].key == keyOf(a) and ask[1].level == a.hero.level, "받는 사람에게 FriendAsk { name, level, key }")
	expect(#box(21102).ins == 1 and box(21102).ins[1].to == "사냥꾼", "받은 사람의 신청함(m_<번호>)에 들었다")
	expect(#r.view.outs == 1 and r.view.outs[1].name == "사냥꾼", "보낸 사람의 창 = 「보낸 신청」에 한 줄")
	local rb = F(pb, "view")
	expect(#rb.view.ins == 1 and rb.view.ins[1].name == "마을사람" and rb.view.ins[1].key == keyOf(a), "받은 사람의 창 = 「받은 신청」에 한 줄")
	-- 안 되는 것들
	r = F(pa, "send", "사냥꾼")
	expect(not r.ok and r.why == Sim.WHY.sentAlready, "이미 보낸 사람")
	r = F(pa, "send", "마을사람")
	expect(not r.ok and r.why == Sim.WHY.self, "나에게는 못 보낸다")
	r = F(pa, "send", "없는이름")
	expect(not r.ok and r.why == Sim.WHY.noName, "그런 닉네임의 캐릭터가 없다")
	r = F(pa, "send", "")
	expect(not r.ok and r.why == Sim.WHY.name, "이름이 없다")
	r = F(pd, "send", "사냥꾼")
	expect(not r.ok and r.why == Sim.WHY.shut, "꿈(튜토리얼)에서는 보내지 못한다")
	names["부캐릭"] = 21101
	r = F(pa, "send", "부캐릭")
	expect(not r.ok and r.why == Sim.WHY.mine, "내 계정의 다른 캐릭터")
	a.fsendAt = os.clock()
	r = handlers.Friend(pa, "send", "셋째")
	expect(not r.ok and r.why == Sim.WHY.busy, "보낸 바로 뒤에는 잠깐 기다린다(sendGap)")
	-- 수락 → 내 목록 · 보낸 사람의 신청함에 답 → 보낸 사람(같은 서버)이 바로 읽어 목록에
	table.clear(sent)
	r = F(pb, "accept", keyOf(a))
	expect(r.ok and r.why == fill(Sim.WORDS.added, "마을사람") and r.view.count == 1 and #r.view.ins == 0, "수락 = 내 목록에 · 받은 신청이 사라진다")
	expect(b.hero.friends[keyOf(a)] ~= nil and a.hero.friends[keyOf(b)] ~= nil, "둘 다의 목록에")
	expect(#box(21101).ans == 0 and #box(21101).outs == 0, "보낸 사람이 답을 읽고 지웠다 · 보낸 신청도 사라졌다")
	local done = last("ItemDone", pa)
	expect(done and done[1].action == "friend" and done[1].ok and done[1].why == fill(Sim.WORDS.acceptedOther, "사냥꾼"), "보낸 사람에게 「수락했다 — 친구가 되었다」")
	expect(last("FriendPing", pa) ~= nil, "보낸 사람의 창을 다시 읽게")
	r = F(pb, "accept", keyOf(a))
	expect(not r.ok and r.why == Sim.WHY.noAsk, "받은 신청이 없으면 수락하지 못한다")
	r = F(pa, "send", "사냥꾼")
	expect(not r.ok and r.why == Sim.WHY.have, "이미 친구")
	-- 다른 서버 · 접속하지 않은 사람에게: 신청함에 남는다 → 그쪽 서버가 수락하면 내 신청함에 답이 온다 → 내 서버가 읽는다
	names[string.lower("FarAway")] = 88801
	r = F(pa, "send", "FarAway")
	expect(r.ok and #box(88801).ins == 1 and box(88801).ins[1].to == "faraway", "다른 서버 · 접속하지 않은 사람의 신청함에 넣는다(이름은 대소문자를 가리지 않는다)")
	local doc = fboxes["m_21101"]
	table.insert(doc.ans, { k = "c88801_1", n = "FarAway", c = "salamander", l = 120, f = keyOf(a), t = "faraway", yes = true, at = SRV })
	FriendMod.drain(a)
	expect(a.hero.friends["c88801_1"] ~= nil and a.hero.friends["c88801_1"].l == 120, "다른 서버에서 온 수락 = 내 목록에")
	-- 레벨(2026-12-23 S848 사용자 "랭킹판은 바로반영되는데 왜 친구창은 레벨이 바로반영이안되는지?"): 접속하지 않은 친구도 순위판의 레벨로
	do
		local function rowOf(v, key)
			for _, x in v.view.rows do
				if x.key == key then
					return x
				end
			end
			return nil
		end
		clock.now += 200
		RG.v["c88801_1"], RG.n = 131 * 1000000 + 432100, 0
		table.clear(sent)
		F(pa, "view")
		advance(0.1)
		expect(RG.n == 1, ("이 서버에 없는 친구만 읽는다(같은 서버의 사냥꾼은 읽지 않는다) — %d"):format(RG.n))
		expect(last("FriendPing", pa) ~= nil, "레벨이 달라졌으면 창을 다시 읽게 한다")
		expect(rowOf(F(pa, "view"), "c88801_1").level == 131 and a.hero.friends["c88801_1"].l == 131, "친구 창의 레벨 120 → 131(접속하지 않았어도)")
		advance(0.1)
		expect(RG.n == 1, "읽은 지 얼마 안 됐으면 다시 읽지 않는다")
		clock.now += Sim.RULE.levelKeep + 1
		RG.v["c88801_1"] = 118 * 1000000
		table.clear(sent)
		F(pa, "view")
		advance(0.1)
		expect(RG.n == 2 and rowOf(F(pa, "view"), "c88801_1").level == 131 and last("FriendPing", pa) == nil, "낮은 값으로는 내리지 않는다")
		clock.now += Sim.RULE.levelKeep + 1
		RG.ok = false
		F(pa, "view")
		advance(0.1)
		expect(rowOf(F(pa, "view"), "c88801_1").level == 131, "읽지 못하면 그대로 둔다")
		RG.ok = true
		-- 같은 서버의 친구는 지금의 레벨이 바로
		local was = b.hero.level
		b.hero.level = was + 3
		expect(rowOf(F(pa, "view"), keyOf(b)).level == was + 3, "같은 서버의 친구는 창을 볼 때마다 지금의 레벨")
		-- 레벨이 오르면 접속 표시를 바로 다시 적는다(다른 서버의 친구가 presence초를 기다리지 않게)
		FriendMod.tick()
		FriendMod.memory[keyOf(b)] = nil
		b.hero.level = was + 4
		FriendMod.tick()
		expect(FriendMod.memory[keyOf(b)] and FriendMod.memory[keyOf(b)].v.l == was + 4, "레벨이 오른 사람의 접속 표시를 바로 다시 적는다")
		b.hero.level = was
		b.fseenLevel = was
		a.hero.friends[keyOf(b)].l = was
		a.hero.friends["c88801_1"].l = 120
		FriendMod.forget() -- (읽어 둔 접속 표시 · 레벨을 잊는다 — 아래 시험이 새로 읽게)
	end
	FriendMod.memory["c88801_1"] = { v = { n = "FarAway", c = "salamander", l = 131, s = "r5t", j = "다른서버의번호" }, at = os.clock() } -- (그 친구는 다른 서버에 접속해 있다 — 아래 접속 표시)
	expect(#box(21101).outs == 0, "답이 온 보낸 신청은 사라진다")
	-- 접속하지 않은 동안 온 신청: 들어온 뒤 고리(Friend.tick)가 읽어 알린다 · 거절하면 보낸 사람의 신청함에 답(거절)
	table.insert(fboxes["m_21102"].ins, { k = "c88802_1", u = 88802, n = "먼친구", c = "axion", l = 33, to = "사냥꾼", at = SRV })
	b.fboxCid = nil
	table.clear(sent)
	FriendMod.tick()
	local ask2 = last("FriendAsk", pb)
	expect(ask2 and ask2[1].name == "먼친구" and ask2[1].key == "c88802_1", "들어온 뒤 받은 신청을 알린다")
	table.clear(sent)
	FriendMod.tick()
	expect(last("FriendAsk", pb) == nil, "같은 신청은 두 번 알리지 않는다")
	r = F(pb, "decline", "c88802_1")
	expect(r.ok and r.why == Sim.WORDS.declined and #r.view.ins == 0, "거절")
	local far = box(88802)
	expect(#far.ans == 1 and far.ans[1].yes == false and far.ans[1].f == "c88802_1" and far.ans[1].n == "사냥꾼", "보낸 사람의 신청함에 「거절」 답")
	-- 거절 답을 받은 사람: 알림(빨강)
	table.insert(fboxes["m_21101"].outs, { t = "셋째", n = "셋째", u = 21103, f = keyOf(a), at = SRV })
	table.insert(fboxes["m_21101"].ans, { k = keyOf(c), n = "셋째", c = "mooni", l = 1, f = keyOf(a), t = "셋째", yes = false, at = SRV })
	table.clear(sent)
	FriendMod.drain(a)
	local dn = last("ItemDone", pa)
	expect(dn and dn[1].ok == false and dn[1].why == fill(Sim.WORDS.declinedOther, "셋째") and a.hero.friends[keyOf(c)] == nil, "보낸 사람에게 「거절했다」 · 목록에 넣지 않는다")
	-- 서로 원한다: 셋째가 먼저 보내 두었으면, 내가 셋째에게 보낼 때 그 신청을 수락한다
	r = F(pc, "send", "마을사람")
	expect(r.ok, "셋째 → 마을사람")
	r = F(pa, "send", "셋째")
	expect(r.ok and a.hero.friends[keyOf(c)] ~= nil and c.hero.friends[keyOf(a)] ~= nil, "서로 보냈다 = 친구가 된다")
	-- 보낸 신청 거두기(꿈에 있는 사람에게도 신청은 간다 — 알림은 나중에)
	table.clear(sent)
	r = F(pa, "send", "꿈꾸는이")
	expect(r.ok and last("FriendAsk", pd) == nil and #box(21104).ins == 1, "꿈에 있는 사람: 신청함에는 들고 알림은 꿈을 나온 뒤에")
	r = F(pa, "cancel", "꿈꾸는이")
	expect(r.ok and r.why == Sim.WORDS.cancelled and #r.view.outs == 0 and #box(21104).ins == 0, "취소 = 내 보낸 신청 · 받은 사람의 신청함에서 지운다")
	r = F(pa, "cancel", "꿈꾸는이")
	expect(not r.ok and r.why == Sim.WHY.noOut, "없는 신청은 못 거둔다")
	-- 받은 신청이 가득
	local fullBox = { ins = {} }
	for i = 1, Sim.RULE.inMax do
		table.insert(fullBox.ins, { k = "c" .. (70000 + i) .. "_1", u = 70000 + i, n = "줄" .. i, c = "axion", l = 1, to = "가득이", at = SRV })
	end
	fboxes["m_88803"] = fullBox
	names["가득이"] = 88803
	r = F(pa, "send", "가득이")
	expect(not r.ok and r.why == Sim.WHY.boxFull, "상대의 받은 신청이 가득")
	-- 접속 표시: 같은 서버
	r = F(pa, "view")
	local by0 = {}
	for _, x in r.view.rows do
		by0[x.key] = x
	end
	local row = by0[keyOf(b)]
	expect(row.on and row.same and row.whisper and row.place == b.scene, "같은 서버의 친구 = 접속 중 · 같은 서버 · 그 맵 · 귓속말")
	-- 다른 서버의 친구(MemoryStore 대신 이 파일의 메모리)
	local farK = "c88801_1"
	local hid = "c88805_1"
	a.hero.friends[hid] = { n = "숨은친구", c = "axion", l = 150, at = 2 }
	FriendMod.memory[hid] = { v = { n = "숨은친구", c = "axion", l = 150, s = false, j = "다른서버의번호" }, at = os.clock() }
	local gone = "c88806_1"
	a.hero.friends[gone] = { n = "자는친구", c = "reaper", l = 60, at = 3 }
	r = F(pa, "view")
	local by = {}
	for _, x in r.view.rows do
		by[x.key] = x
	end
	expect(by[farK].on and not by[farK].same and by[farK].place == "r5t" and not by[farK].whisper, "다른 서버의 친구 = 접속 중 · 다른 서버 · 그 맵 · 귓속말 없음")
	eq(by[farK].level, 131, "다른 서버에서 본 레벨로 새로 적는다")
	expect(by[hid].on and by[hid].place == false, "알리지 않는 자리 = false(「어딘가」)")
	expect(not by[gone].on and by[gone].place == nil, "접속 안 함")
	expect(r.view.rows[1].same, "같은 서버의 친구가 맨 위")
	-- 귓속말
	local w = F(pa, "whisper", "사냥꾼")
	expect(w.ok and w.channel == Sim.channelName(21101, 21102) and w.to == "사냥꾼" and made[w.channel], "같은 서버의 사람과 귓속말 채널")
	w = F(pa, "whisper", "꿈꾸는이")
	expect(w.ok and w.to == "꿈꾸는이", "친구가 아니어도 같은 서버의 사람이면 된다")
	w = F(pa, "whisper", "마을사람")
	expect(not w.ok and w.why == Sim.WHY.self, "나에게는 못 보낸다")
	w = F(pa, "whisper", "FarAway")
	expect(not w.ok and w.why == Sim.WHY.far, "다른 서버의 친구 = 「같은 서버에만」")
	w = F(pa, "whisper", "없는이름")
	expect(not w.ok and w.why == Sim.WHY.noOne, "없는 사람")
	w = F(pa, "whisper", "")
	expect(not w.ok and w.why == Sim.WHY.name, "이름이 없다")
	-- 지우기 = 내 목록에서만
	r = F(pa, "remove", keyOf(b))
	expect(r.ok and a.hero.friends[keyOf(b)] == nil and b.hero.friends[keyOf(a)] ~= nil, "지우기는 내 목록에서만(상대의 목록은 그대로)")
	r = F(pa, "remove", keyOf(b))
	expect(not r.ok and r.why == Sim.WHY.none, "없는 친구는 못 지운다")
	-- 가득
	for i = 1, MAX do
		a.hero.friends["c7770" .. i .. "_1"] = { n = "채움" .. i, c = "axion", l = 1, at = 10 + i }
	end
	r = F(pa, "send", "사냥꾼")
	expect(not r.ok and r.why == Sim.WHY.full, "내 목록이 가득이면 못 보낸다")
	-- 저장 · 되살리기
	local packed = Hero.pack(a.hero)
	expect(typeof(packed.friends) == "table", "저장에 친구 목록")
	local back = Hero.unpack(a.hero.id, packed)
	eq(Sim.count(back.friends), MAX, "되살리면 50명까지")
	local blank = Hero.unpack(1, { class = "axion", level = 5 })
	expect(typeof(blank.friends) == "table" and Sim.count(blank.friends) == 0, "이것이 생기기 전의 저장 = 빈 목록")
	-- 나간다: 귓속말 채널을 걷는다 · 신청함은 저장소에 남는다(다음에 들어올 때 읽는다)
	F(pc, "send", "사냥꾼")
	World.removePlayer(pb)
	local hit = false
	for _, uid in dropped do
		hit = hit or uid == 21102
	end
	expect(hit, "나간 사람의 귓속말 채널을 걷는다")
	expect(#box(21102).ins == 1 and box(21102).ins[1].n == "셋째", "나간 사람에게 온 신청은 신청함에 남는다")
end

-- ---- ③ 창 · 받은 신청 상자 · 채팅 줄의 자리와 글 ----
do
	local Layout = req("ReplicatedStorage/shared/lune/ui/layout")
	local A = Layout.PARTY.ask
	local friendAskY = A.y + (A.h + 6) * 2
	expect(friendAskY >= A.y + (A.h + 6) * 2 and friendAskY + A.h <= 432, ("받은 신청 상자는 길드 초대 상자 아래 · 폰의 틀 안(%d ~ %d)"):format(friendAskY, friendAskY + A.h))
	local Log = req("ReplicatedStorage/shared/lune/ui/chatLog")
	local CU = UI.chatUi
	local ids = {}
	for _, t in CU.tabs do
		ids[t.id] = true
	end
	expect(ids.whisper, "채팅 탭 「귓속말」")
	expect(Log.shows("whisper", "whisper") and not Log.shows("whisper", "near") and not Log.shows("whisper", "party") and not Log.shows("whisper", "note"), "「귓속말」 탭 = 귓속말만")
	expect(Log.shows("all", "whisper") and not Log.shows("note", "whisper"), "귓속말은 전체에도(알림 탭은 빼고)")
	local name = Color3.fromHex(CU.nameColor)
	local wc = Color3.fromHex(CU.whisper.color)
	local function far(c1, c2)
		return math.abs(c1.R - c2.R) + math.abs(c1.G - c2.G) + math.abs(c1.B - c2.B)
	end
	for _, other in { CU.nameColor, CU.textColor, CU.noteColor, CU.party.color, CU.guild.color } do
		expect(far(wc, Color3.fromHex(other)) > 0.35, ("귓속말의 색(%s)이 다른 글의 색(%s)과 갈린다"):format(CU.whisper.color, other))
	end
	expect(far(wc, name) > 0.35, "이름의 민트와도 갈린다")
	expect(string.find(CU.whisper.from, "{name}", 1, true) and string.find(CU.whisper.to, "{name}", 1, true), "받은 글 「○○ → 나」 · 보낸 글 「나 → ○○」")
	expect(CU.whisper.sendName ~= nil and CU.whisper.hint ~= nil, "보낼 곳 「귓말」 · 적는 칸의 안내")
end

-- ---- ④ 친구 창을 화면 없이 짓고 눌러 본다(기억 ui-window-build-test) ----
do
	local function frame(name, parent)
		local f = { Name = name, Visible = true, ZIndex = 1, parent = parent, dead = false }
		function f:Destroy() f.dead = true end
		return f
	end
	local function strict(t, what)
		return setmetatable(t, { __index = function(_, k)
			error(("%s에 없는 칸 「%s」을 읽었다"):format(what, tostring(k)), 2)
		end })
	end
	local function live(f)
		while f do
			if f.dead then
				return false
			end
			f = f.parent
		end
		return true
	end
	local texts, buttons, fields, tabs = {}, {}, {}, {}
	local UiMock = {
		COLOR = setmetatable({}, { __index = function() return Color3.fromRGB(1, 2, 3) end }),
		M = { body = 12, small = 10, bodyLine = 18, smallLine = 14, button = 26 },
		group = function(parent, x, y, w, h, name)
			local f = frame(name or "Group", parent)
			f.x, f.y, f.w, f.h = x, y, w, h
			return f
		end,
		box = function(parent) return frame("Box", parent) end,
		panel = function(parent, x, y, w, h)
			local f = frame("Panel", parent)
			f.x, f.y, f.w, f.h = x, y, w, h
			return f
		end,
		text = function(parent, t, x, y, w, opts)
			local it = { text = t, parent = parent, x = x, y = y, w = w }
			function it.set(_, v) it.text = v end
			function it.color() end
			table.insert(texts, it)
			return strict(it, "글 칸(Ui.text)")
		end,
		holdScroll = function(_, _, build) build() end, -- (보던 자리 지키기 — 진짜 화면의 시험 344가 본다)
		scroll = function(parent, x, y, w, h, contentH)
			local f = frame("Scroll", parent)
			f.h, f.contentH = h, contentH
			return f
		end,
		field = function(parent, x, y, w, h, placeholder)
			local holder = frame("Field", parent)
			local changed, lost = nil, nil
			local fb = { Text = "", Parent = holder, placeholder = placeholder, y = y, w = w, h = h }
			function fb.GetPropertyChangedSignal(_, prop)
				return { Connect = function(_, fn) changed = fn end }
			end
			fb.FocusLost = { Connect = function(_, fn) lost = fn end }
			function fb.CaptureFocus() end
			function fb.type(text, enter)
				fb.Text = text
				if changed then
					changed()
				end
				if enter and lost then
					lost(true)
				end
			end
			table.insert(fields, fb)
			return fb
		end,
		hit = function(parent)
			local h = { parent = parent, Activated = {} }
			function h.Activated:Connect(fn) h.fn = fn end
			return h
		end,
		tab = function(parent, text, x, y, onClick)
			local t = { frame = frame("Tab", parent), width = #text * 4, on = false, text = text, click = onClick, x = x }
			function t.setOn(_, on) t.on = on end
			table.insert(tabs, t)
			return strict(t, "탭(Ui.tab)")
		end,
		button = function(parent, text, x, y, w, onClick, opts)
			local bt = { frame = frame("Button", parent), click = onClick, text = text, enabled = true, x = x, y = y, w = w, h = opts and opts.h or 26 }
			function bt.setEnabled(_, on) bt.enabled = on end
			table.insert(buttons, bt)
			return strict(bt, "단추(Ui.button)")
		end,
		measure = function(t) return #t * 4 end,
	}
	MOCK("Client/lune/ui/ui", strict(UiMock, "Ui"))
	local FW = req("Client/lune/ui/friendWindow")
	local function find(list, pred)
		local got = nil
		for _, x in list do
			if (x.frame == nil or live(x.frame)) and pred(x) then
				got = x
			end
		end
		return got
	end
	local function btn(name)
		return find(buttons, function(x) return x.frame.Name == name end)
	end
	local function tab(id)
		return find(tabs, function(x) return x.frame.Name == "Tab_" .. id end)
	end
	local W0, H0 = FW.size()
	expect(W0 + 36 <= 768 and H0 + 44 + 20 <= 432, ("폰의 화면 틀(768x432)에 든다 — %d x %d"):format(W0, H0))
	local Y = FW.Y
	expect(Y.tabs >= Y.head + 22 and Y.list >= Y.tabs + 18 and Y.act >= Y.list + FW.ROW * FW.ROWS and Y.why >= Y.act + 26, "위 줄(친구 n/50 · 「친구 신청」) · 탭 · 목록 · 단추 · 까닭이 겹치지 않는다")
	local M = FW.M
	expect(M.y >= Y.head + 26 and M.y + M.h <= Y.why and M.hint >= M.title + 18 and M.field >= M.hint + 14 * M.hintLines and M.btn >= M.field + M.fieldH + 4 and M.why >= M.btn + 26 and M.why + 14 <= M.h, "친구 신청 상자가 위 줄(친구 n/50 · 「친구 신청」) 아래에 · 안(제목 · 안내 두 줄 · 칸 · 단추 · 까닭)이 겹치지 않고 창 안에 든다")
	local calls = {}
	local view = {
		rows = { { key = "c1_1", name = "가나", class = "axion", level = 50, on = true, same = true, place = TOWN, whisper = true } },
		count = 1, max = 50,
		ins = { { key = "c2_1", name = "보낸이", class = "riven", level = 12, at = 1 } },
		outs = { { t = "멀리", name = "멀리", at = 1 } },
	}
	local whispered = nil
	local ctx = {
		friend = function() return view end,
		friendDo = function(action, x, done)
			table.insert(calls, { action, x })
			if done then
				done(x ~= "없는이름", if x == "없는이름" then Sim.WHY.noName else nil)
			end
		end,
		friendWhisper = function(n) whispered = n end,
	}
	local body = frame("Body")
	local v = FW.build(body, ctx, W0, H0)
	expect(tab("list") and tab("in") and tab("out") and tab("who") == nil, "탭 셋(친구 · 받은 신청 · 보낸 신청) — 「이 서버의 사람」은 없다")
	expect(tab("in").text == Sim.WORDS.tabIn .. " 1" and tab("out").text == Sim.WORDS.tabOut .. " 1", "탭에 받은 · 보낸 신청의 수")
	expect(btn("Add") ~= nil and btn("Add").text == Sim.WORDS.add, "위의 「친구 신청」 단추")
	-- 친구 줄 → 귓속말
	local row = nil
	for _, t in texts do
		if live(t.parent) and t.text == "Lv.50 가나" then
			row = t
		end
	end
	expect(row ~= nil, "친구 줄 「Lv.50 가나」")
	-- 받은 신청 탭 → 수락 · 거절
	tab("in").click()
	expect(btn("Accept1") and btn("Decline1"), "받은 신청 줄에 「수락」 「거절」")
	btn("Accept1").click()
	expect(calls[#calls][1] == "accept" and calls[#calls][2] == "c2_1", "수락 = 그 사람의 열쇠로 accept")
	btn("Decline1").click()
	expect(calls[#calls][1] == "decline" and calls[#calls][2] == "c2_1", "거절 = decline")
	-- 보낸 신청 탭 → 취소
	tab("out").click()
	expect(btn("Cancel1") ~= nil, "보낸 신청 줄에 「취소」")
	btn("Cancel1").click()
	expect(calls[#calls][1] == "cancel" and calls[#calls][2] == "멀리", "취소 = 받는 이름으로 cancel")
	-- 친구 신청 상자
	btn("Add").click()
	expect(FW.modal.open and btn("Send") and btn("Close") and tab("list") == nil, "「친구 신청」 → 상자(목록 · 탭 대신)")
	local fb = fields[#fields]
	expect(fb.placeholder == Sim.WORDS.field, "닉네임 칸")
	local before = #calls
	btn("Send").click()
	expect(#calls == before, "빈 칸이면 보내지 않는다")
	local whyShown = false
	for _, t in texts do
		whyShown = whyShown or (live(t.parent) and t.text == Sim.WHY.name)
	end
	expect(whyShown, "빈 칸 = 상자 안에 「이름을 적는다」")
	fields[#fields].type("없는이름", true)
	expect(calls[#calls][1] == "send" and calls[#calls][2] == "없는이름" and FW.modal.open, "Enter = 보내기 · 안 되면 상자가 그대로")
	local shown = false
	for _, t in texts do
		shown = shown or (live(t.parent) and t.text == Sim.WHY.noName)
	end
	expect(shown, "안 된 까닭이 상자 안에")
	fields[#fields].type("새친구")
	btn("Send").click()
	expect(calls[#calls][1] == "send" and calls[#calls][2] == "새친구" and not FW.modal.open and FW.tab == "out", "보냈다 → 상자가 닫히고 「보낸 신청」 탭")
	btn("Add").click()
	btn("Close").click()
	expect(not FW.modal.open and tab("list") ~= nil, "「닫기」")
	-- 친구 탭 · 귓속말
	tab("list").click()
	v.destroy()
	expect(whispered == nil, "(귓속말은 줄을 골라야)")
	eq(FW.placeName(false), Sim.WORDS.somewhere, "알리지 않는 자리 = 「어딘가」")
	eq(FW.placeName(TOWN), SCENES.scenes[TOWN].name, "그 맵의 이름")
	eq(FW.placeName(nil), "", "모르면 빈 글")
	eq((FW.state({ same = true, on = true })), Sim.WORDS.same, "같은 서버")
	eq((FW.state({ same = false, on = true })), Sim.WORDS.other, "다른 서버")
	eq((FW.state({ on = false })), Sim.WORDS.offline, "접속 안 함")
	eq(FW.fill("{name} 님이 친구 신청을 했다", "가나다"), "가나다 님이 친구 신청을 했다", "틀에 이름을 넣는다(이름은 바꾸지 않는다)")
	expect(FW.NAME_W + FW.STATE_W + 12 < FW.W and FW.W - 5 - FW.PICK_W * 2 - 12 >= 120, "이름 · 자리 · 상태 / 이름 · 「수락」 「거절」이 한 줄에 든다")
end
