-- 자동 생성 파일 — 직접 고치지 말 것(dino-workshop/tools/export_lune_game.mjs).
-- 병아리 지원(dino-workshop/js/lune/design/chick.js): 캐릭터를 한 번도 만들지 않은 계정의 첫 캐릭터 = 병아리 캐릭터 · grad = 졸업 레벨(경험치 덤이 끝난다) ·
--  xp = 레벨 구간마다 사냥 경험치 +%(to = 그 레벨까지) · levels = 성장 보상(lv · give — sim/winter.luau Winter.give의 꼴) · attend = 병아리 출석(들어온 날마다 한 칸 · days칸) · look = 창 · words = 화면의 글
return {
	id = "chick",
	name = "병아리 지원",
	grad = 100,
	openMax = 50,
	newDays = 5,
	xp = {
		{ to = 29, pct = 100 },
		{ to = 69, pct = 50 },
		{ to = 99, pct = 20 },
	},
	pet = "pet_chick",
	ntag = "ntag_chick",
	title = "chickgrad",
	attTitle = "chickweek",
	levels = {
		{
			lv = 5,
			give = {
				{ k = "potion", n = 30 },
				{ k = "item", id = "scroll_return", n = 3 },
			},
		},
		{
			lv = 10,
			give = {
				{ k = "pet", id = "pet_chick" },
				{ k = "gear", stage = 10, star = 3 },
				{ k = "potion", n = 50 },
			},
		},
		{
			lv = 15,
			give = {
				{ k = "dust", n = 100 },
				{ k = "potion", n = 50 },
			},
		},
		{
			lv = 20,
			give = {
				{ k = "gear", stage = 20, star = 3 },
				{ k = "dust", n = 100 },
			},
		},
		{
			lv = 25,
			give = {
				{ k = "dust", n = 150 },
				{ k = "potion", n = 80 },
				{ k = "item", id = "scroll_return", n = 3 },
			},
		},
		{
			lv = 30,
			give = {
				{ k = "gear", stage = 30, star = 5 },
				{ k = "dust", n = 200 },
			},
		},
		{
			lv = 40,
			give = {
				{ k = "gear", stage = 40, star = 5 },
				{ k = "dust", n = 300 },
			},
		},
		{
			lv = 50,
			give = {
				{ k = "gear", stage = 50, star = 5 },
				{ k = "dust", n = 400 },
			},
		},
		{
			lv = 60,
			give = {
				{ k = "gear", stage = 60, star = 7 },
				{ k = "dust", n = 500 },
			},
		},
		{
			lv = 70,
			give = {
				{ k = "gear", stage = 70, star = 7 },
				{ k = "dust", n = 600 },
			},
		},
		{
			lv = 80,
			give = {
				{ k = "gear", stage = 80, star = 7 },
				{ k = "dust", n = 700 },
			},
		},
		{
			lv = 90,
			give = {
				{ k = "gear", stage = 90, star = 7 },
				{ k = "dust", n = 800 },
			},
		},
		{
			lv = 100,
			give = {
				{ k = "gear", stage = 100, star = 10 },
				{ k = "dust", n = 1000 },
				{ k = "title", id = "chickgrad" },
			},
		},
	},
	attend = {
		tz = 9,
		big = { 7 },
		days = 7,
		rewards = {
			{
				{ k = "potion", n = 30 },
				{ k = "item", id = "scroll_return", n = 2 },
			},
			{
				{ k = "dust", n = 100 },
			},
			{
				{ k = "potion", n = 50 },
				{ k = "item", id = "scroll_return", n = 3 },
			},
			{
				{ k = "dust", n = 200 },
			},
			{
				{ k = "potion", n = 80 },
			},
			{
				{ k = "dust", n = 300 },
			},
			{
				{ k = "ntag", id = "ntag_chick" },
				{ k = "title", id = "chickweek" },
				{ k = "dust", n = 500 },
			},
		},
	},
	titles = {
		{ id = "chickgrad" },
		{ id = "chickweek" },
	},
	look = {
		w = 440,
		head = { h = 86, ground = 72, dot = 1.5, titleY = 10, subY = 36, xpY = 56 },
		sky = {
			{ "#2b3a52", 0, 20 },
			{ "#34465f", 20, 16 },
			{ "#3f536b", 36, 14 },
			{ "#4b6176", 50, 12 },
			{ "#586e80", 62, 10 },
		},
		land = { top = "#a8d68a", mid = "#7fb86a", shade = "#5e9a52" },
		sun = {
			x = 418,
			y = 16,
			r = 9,
			light = "#fff3c4",
			mid = "#ffd77a",
			spots = {  },
		},
		petals = { n = 18, color = "#ffe9a8" },
		title = "#ffffff",
		titleShade = "#1b2230",
		sub = "#fff1c2",
		xp = "#ffd84a",
		chip = "#1b2436",
		chipHot = "#2e3a26",
		gold = "#f2c45a",
		chick = "#ffd84a",
		green = "#8fd17a",
		road = { h = 122, y = 70 },
		att = { h = 86, cell = 52 },
		foot = 14,
		parade = { "pet_chick" },
	},
	words = { title = "병아리 지원", line = "새로 시작하는 캐릭터 하나를 Lv.{lv}까지 돕습니다", bannerLine = "새로 시작하는 분께 — 사냥 경험치 덤 · 레벨 보상 · 7일 출석", openState = "새 캐릭터로 시작", openXp = "새 캐릭터: 사냥 경험치 +{n}%", openRule = "캐릭터가 모두 Lv.{lv} 이하일 때", openStatus = "새 캐릭터를 만들면 그 캐릭터가 병아리가 된다", createNote = "이 캐릭터는 「병아리 지원」을 받습니다", createBurn = "달빛 버닝으로 만들어도 함께 받습니다", pickState = "이 캐릭터로 시작", pickXp = "이 캐릭터: 사냥 경험치 +{n}%", pickGifts = "지난 레벨 보상 {n}칸도 받는다", pickStatus = "「{name}」 Lv.{lv}로 시작할 수 있다", pickRule = "시작한 지 {n}일 안 · 레벨 상관없이", pickHead = "이 캐릭터로 시작하면", pickBtn = "이 캐릭터로 시작", pickAsk = "「{name}」(Lv.{lv})을 병아리 캐릭터로 정할까요? 바꾸지 못합니다.", pickYes = "정하기", pickNo = "그만두기", picked = "병아리 지원 시작! 받을 보상 {n}칸", pickOff = "이 캐릭터로는 시작할 수 없다", tag = "병아리", removeChick = "병아리 지원 캐릭터입니다. 지우면 이미 받은 보상은 다시 받지 못하고, 다음에 만드는 캐릭터는 그때도 받을 수 있는 계정일 때만 이어받습니다.", xpNow = "사냥 경험치 +{n}%", xpTill = "Lv.{lv}까지", xpLine = "사냥 경험치 +{n}% · Lv.{lv}까지", xpDone = "졸업 — 경험치 덤이 끝났다", mine = "병아리 캐릭터 「{name}」 Lv.{lv}", other = "병아리 캐릭터는 「{name}」 — 그 캐릭터로 들어와야 받는다", none = "병아리 캐릭터를 지웠다 — 받을 수 있는 계정이면 다음 새 캐릭터가 이어받는다", roadHead = "성장 보상", roadHint = "받을 칸을 누르면 그것만 받는다", next = "다음 보상 · Lv.{n}", at = "Lv.{n}", attHead = "병아리 출석", attLine = "병아리 캐릭터로 들어온 날마다 한 칸", attDay = "{n}일째", attToday = "내일 다시 오면 다음 칸", stateGot = "받음", stateTake = "받기", stateWait = "아직", readyN = "받기 {n}", bannerState = "Lv.{lv} · 졸업 Lv.{max}", bannerDone = "졸업 · 받을 것 {n}", got = "받았다 — {what}", full = "가방이 차서 받지 못했다", notMine = "병아리 캐릭터로 들어와야 받는다", low = "아직 그 레벨이 아니다", notYet = "아직 그 날이 아니다", had = "이미 받았다", bad = "받을 수 없는 칸이다", off = "병아리 지원을 받는 계정이 아니다", start = "병아리 지원 시작! 사냥 경험치 +{n}% · Lv.{lv}에 {what}", gradNote = "병아리 졸업! Lv.{lv} — 경험치 덤이 끝났다", lvGift = "Lv.{lv}에 {what}", attCount = "병아리 출석 {n}/{max}" },
}
