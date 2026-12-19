-- 자동 생성 파일 — 직접 고치지 말 것(dino-workshop/tools/export_lune_game.mjs).
-- 달빛 동행(친구 초대 — dino-workshop/js/lune/design/invite.js): from · to = 잇는 기간(한국 시간 0시의 날) · claimTo = 받기만 하는 마지막 날 · linkDays = 처음 시작한 지 이 날 수 안에 잇는다
--  cap = 초대한 사람이 보상을 받는 친구 수 · keep = 세계 기록에 적는 친구 수 · together = 함께 사냥 경험치 +% · steps = 이정표 레벨 · fresh = 새 친구의 칸(lv 0 = 환영) · friend = 친구마다의 칸 · cum = 모은 칭호(Lv.cumLv에 닿은 친구 n명)
--  (give의 꼴 = sim/winter.luau Winter.give) · 셈 = shared/lune/sim/invite.luau · 서버 = modules/inviteOps.luau · 창 = client ui/inviteWindow.luau
return {
	id = "invite1",
	name = "달빛 동행",
	off = true,
	from = { 2026, 12, 24 },
	to = { 2027, 1, 27 },
	claimTo = { 2027, 2, 10 },
	linkDays = 7,
	cap = 5,
	keep = 10,
	together = 20,
	cumLv = 30,
	steps = { 10, 30, 60, 100 },
	fresh = {
		{
			lv = 0,
			give = {
				{ k = "potion", n = 50 },
				{ k = "item", id = "scroll_return", n = 3 },
				{ k = "dust", n = 100 },
			},
		},
		{
			lv = 10,
			give = {
				{ k = "dust", n = 200 },
				{ k = "potion", n = 50 },
			},
		},
		{
			lv = 30,
			give = {
				{ k = "dust", n = 400 },
				{ k = "potion", n = 100 },
				{ k = "item", id = "scroll_return", n = 5 },
			},
		},
		{
			lv = 60,
			give = {
				{ k = "dust", n = 800 },
				{ k = "title", id = "ivnew" },
			},
		},
		{
			lv = 100,
			give = {
				{ k = "dust", n = 1500 },
			},
		},
	},
	friend = {
		{
			lv = 10,
			give = {
				{ k = "dust", n = 100 },
			},
		},
		{
			lv = 30,
			give = {
				{ k = "dust", n = 300 },
				{ k = "potion", n = 100 },
			},
		},
		{
			lv = 60,
			give = {
				{ k = "dust", n = 600 },
			},
		},
		{
			lv = 100,
			give = {
				{ k = "dust", n = 1000 },
			},
		},
	},
	cum = {
		{
			n = 1,
			give = {
				{ k = "title", id = "ivg1" },
			},
		},
		{
			n = 3,
			give = {
				{ k = "title", id = "ivg3" },
			},
		},
		{
			n = 5,
			give = {
				{ k = "title", id = "ivg5" },
			},
		},
	},
	titles = {
		{ id = "ivnew" },
		{ id = "ivg1" },
		{ id = "ivg3" },
		{ id = "ivg5" },
	},
	look = {
		w = 440,
		head = { h = 70, ground = 58, dot = 1.5, titleY = 8, subY = 30, dY = 46 },
		sky = {
			{ "#141c3a", 0, 20 },
			{ "#1a2548", 20, 16 },
			{ "#213058", 36, 14 },
			{ "#283a66", 50, 12 },
			{ "#304574", 62, 10 },
		},
		moon = { 404, 20, 10 },
		title = "#ffffff",
		titleShade = "#0c1226",
		sub = "#d8e6ff",
		gold = "#f2c45a",
		mint = "#8fe3c8",
		chip = "#1b2436",
		chipHot = "#24363a",
		tabY = 76,
		body = 98,
		row = 24,
		perPage = 5,
		cell = 58,
		cum = 30,
		["end"] = 292,
		parade = { "me@run", "pal@run" },
	},
	words = { title = "달빛 동행", line = "친구를 데려와 함께 자라면 두 사람 모두 보상", bannerLine = "친구 초대 — 친구가 자라면 둘 다 보상 · 함께 사냥 +{n}%", spanInvite = "초대", spanClaim = "보상 받기", dLeft = "{n}일 남음", dLast = "오늘까지", dClaim = "보상 받기 · {n}일 남음", dOff = "열려 있지 않다", tabInvite = "초대하기", tabFriends = "초대한 친구", tabFresh = "새 친구", myCode = "내 초대 코드", codeHint = "새로 시작한 친구가 「새 친구」 탭에 적으면 이어진다", codeNone = "이 계정은 코드를 만들 수 없다", howHead = "친구가 자랄 때 내가 받는 것", howFresh = "새 친구가 받는 것", howRow = "Lv.{lv}", inviteBtn = "친구 초대하기", inviteOff = "이 기기에서는 초대 창을 열 수 없다 — 코드를 알려 주세요", prompt = "함께 달빛 길을 걸어요!", friendsHead = "내가 초대한 친구 {n}명", friendsNone = "아직 이어진 친구가 없다 — 친구가 Lv.10 · 30 · 60 · 100에 닿을 때마다 받는다", capLine = "보상은 친구 {max}명까지", capFull = "보상을 받은 친구가 {max}명 — 다른 친구의 칸은 잠겼다", friendLv = "Lv.{lv}", friendNew = "이어짐", page = "{a}/{b}", detail = "「{name}」 Lv.{lv} — {what}", cumHead = "모은 칭호", cumCell = "친구 {n}명", cumRule = "Lv.{lv}에 닿은 친구", together = "함께 사냥: 이어진 친구와 같은 파티로 같은 맵에 있으면 사냥 경험치 +{n}%", togetherOn = "함께 사냥 중 · 사냥 경험치 +{n}%", freshHead = "새 친구 보상", welcome = "환영", at = "Lv.{n}", codeHead = "친구의 초대 코드", placeholder = "ABCD-EFGH", linkBtn = "이어 두기", linkedBy = "「{name}」의 초대로 왔다", linkedAnon = "친구의 초대로 왔다", freshRule = "처음 시작한 지 {d}일 안에 한 번 — 바꿀 수 없다", notNew = "「{m}월 {d}일」 뒤에 처음 시작한 계정만 이어진다", late = "처음 시작한 지 {d}일이 지났다", freshWait = "이어 두면 받는다", stateGot = "받음", stateTake = "받기", stateWait = "아직", stateLock = "잠김", readyN = "받기 {n}", bannerState = "친구 {n}명 · 받기 {r}", bannerFresh = "새 친구 · 받기 {r}", got = "받았다 — {what}", full = "가방이 차서 받지 못했다", low = "아직 그 레벨이 아니다", had = "이미 받았다", bad = "받을 수 없는 칸이다", off = "달빛 동행이 열려 있지 않다", capped = "보상은 친구 {max}명까지 — 다른 친구의 칸을 이미 받았다", notLinked = "아직 이어진 친구가 없다", linked = "이어졌다! 「{name}」의 초대", linkedNoName = "이어졌다! 친구의 초대", codeBad = "맞지 않는 코드다", codeSelf = "내 코드는 적을 수 없다", codeLoop = "나를 초대한 친구에게는 이을 수 없다", codeHad = "이미 이어진 계정이다", codeNoOne = "그 코드의 친구가 아직 「달빛 동행」 창을 열지 않았다", codeBusy = "잠시 뒤에 다시 해 주세요", autoLinked = "「달빛 동행」 — 친구의 초대로 이어졌다! 함께 사냥하면 경험치 +{n}%", friendUp = "「달빛 동행」 — 초대한 친구 「{name}」 Lv.{lv} 달성! 창에서 보상을 받으세요", foot = "날짜는 모두 한국 시간 자정에 바뀐다" },
}
