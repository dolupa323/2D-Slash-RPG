-- 자동 생성 파일 — 직접 고치지 말 것(dino-workshop/tools/export_lune_game.mjs).
-- 겨울 이벤트(dino-workshop/js/lune/design/winter.js): countdown = 겨울 카운트다운 — from · to = 출석하는 날들 · open = 보상을 받기 시작하는 날 · claimTo = 받는 마지막 날([연, 월, 일] · 세계 표준시 +tz) ·
--  days = 칸 · rewards = 칸마다의 꾸러미(sim/gift.luau) · title = 칸 at개를 다 받으면 주는 칭호 · layout = 창의 치수 · words = 화면의 글
return {
	countdown = {
		id = "winter26",
		name = "겨울 카운트다운",
		tz = 9,
		from = { 2026, 11, 25 },
		to = { 2026, 12, 2 },
		open = { 2026, 12, 3 },
		claimTo = { 2026, 12, 31 },
		days = 8,
		rewards = {
			{
				{ "bm_exp", 2 },
			},
			{
				{ "dustBox", 1 },
			},
			{
				{ "yunseul", 2 },
			},
			{
				{ "bm_drop", 2 },
			},
			{
				{ "dustBox", 2 },
				{ "moneyBag", 1 },
			},
			{
				{ "yunseul", 3 },
			},
			{
				{ "ticket_star17", 1 },
			},
			{
				{ "yunseul", 5 },
				{ "bm_exp", 2 },
			},
		},
		big = { 7, 8 },
		makeUp = { min = 0 },
		backPay = {
			from = { 2026, 12, 3 },
			to = { 2026, 12, 6 },
		},
		title = { id = "firstsnow", at = 8 },
		layout = { w = 360, top = 24, cell = 38, gap = 5, lineY = 8, labelH = 14, giftLines = 3, giftLine = 13, rowGap = 6, btnW = 68 },
		look = {
			head = { h = 76, ground = 62, dot = 1.5, titleY = 8, subY = 32, chipY = 46 },
			pets = { "pet_star_snow", "pet_snowman" },
			petsRight = 34,
			petGap = 4,
			dayH = 12,
			barGap = 5,
			barH = 4,
		},
		words = { title = "겨울 카운트다운", head = "겨울 이벤트까지 D-{n}", headOpen = "겨울 이벤트가 시작됐습니다", count = "출석 {n}/{days}", date = "{m}월 {d}일", take = "받기", taken = "완료", day = "{n}번째 출석", ready = "받을 칸 {n}", sum = "모은 보상", all = "모두 받았습니다", dayN = "{n}일째", note = "보상은 {date}부터 받습니다", noteOpen = "{date}까지 받을 수 있습니다", noteMakeUp = "출석이 {date}까지 늘었습니다 · 접속한 날마다 도장 하나", full = "가방이 차서 {n}칸은 남겨 둡니다", got = "카운트다운 보상을 받았습니다", early = "보상은 {date}부터 받을 수 있습니다", late = "받는 기간이 끝났습니다", titleGift = "칭호 「{name}」", banner = "겨울 이벤트까지 D-{n}", bannerSub = "카운트다운 출석 {n}/{days} — 보상은 {date}부터", bannerOpen = "겨울 이벤트 시작!", bannerOpenSub = "카운트다운 보상 {n}칸을 받을 수 있습니다 — 메뉴 「이벤트」", item = "{name} {n}개", dustBox = "달가루 상자", moneyBag = "달돈 주머니" },
	},
	event = {
		id = "winter26",
		name = "눈꽃 달밤",
		tz = 9,
		from = { 2026, 12, 3 },
		to = { 2027, 1, 27 },
		coin = { id = "etc_snow" },
		burn = {
			from = 10,
			to = 150,
			plus = 1,
			pickMax = 147,
			rewards = {
				{
					lv = 10,
					give = {
						{ k = "gear", stage = 10, star = 3 },
						{ k = "potion", n = 50 },
						{ k = "item", id = "scroll_return", n = 5 },
					},
				},
				{
					lv = 20,
					give = {
						{ k = "gear", stage = 20, star = 3 },
						{ k = "potion", n = 80 },
						{ k = "dust", n = 100 },
					},
				},
				{
					lv = 30,
					give = {
						{ k = "gear", stage = 30, star = 5 },
						{ k = "potion", n = 100 },
						{ k = "dust", n = 200 },
						{ k = "item", id = "bm_exp", n = 1 },
					},
				},
				{
					lv = 40,
					give = {
						{ k = "gear", stage = 40, star = 5 },
						{ k = "potion", n = 100 },
						{ k = "dust", n = 300 },
					},
				},
				{
					lv = 50,
					give = {
						{ k = "gear", stage = 50, star = 5 },
						{ k = "dust", n = 400 },
						{ k = "item", id = "bm_exp", n = 2 },
					},
				},
				{
					lv = 60,
					give = {
						{ k = "gear", stage = 60, star = 7 },
						{ k = "dust", n = 500 },
						{ k = "item", id = "bm_exp", n = 3 },
						{ k = "item", id = "bm_drop", n = 2 },
					},
				},
				{
					lv = 70,
					give = {
						{ k = "gear", stage = 70, star = 7 },
						{ k = "potion", n = 150 },
						{ k = "dust", n = 600 },
					},
				},
				{
					lv = 80,
					give = {
						{ k = "gear", stage = 80, star = 7 },
						{ k = "dust", n = 700 },
						{ k = "item", id = "bm_exp", n = 3 },
					},
				},
				{
					lv = 90,
					give = {
						{ k = "gear", stage = 90, star = 7 },
						{ k = "dust", n = 800 },
						{ k = "item", id = "bm_drop", n = 3 },
					},
				},
				{
					lv = 100,
					give = {
						{ k = "gear", stage = 100, star = 10 },
						{ k = "dust", n = 1000 },
						{ k = "item", id = "bm_exp", n = 5 },
						{ k = "title", id = "burnmoon" },
					},
				},
				{
					lv = 110,
					give = {
						{ k = "gear", stage = 110, star = 10 },
						{ k = "dust", n = 1200 },
						{ k = "item", id = "yunseul", n = 2 },
					},
				},
				{
					lv = 120,
					give = {
						{ k = "gear", stage = 120, star = 10 },
						{ k = "dust", n = 1500 },
						{ k = "item", id = "yunseul", n = 3 },
						{ k = "item", id = "bm_exp", n = 5 },
					},
				},
				{
					lv = 130,
					give = {
						{ k = "gear", stage = 130, star = 12 },
						{ k = "dust", n = 2000 },
						{ k = "item", id = "bm_drop", n = 5 },
					},
				},
				{
					lv = 140,
					give = {
						{ k = "gear", stage = 140, star = 12 },
						{ k = "dust", n = 2500 },
						{ k = "item", id = "yunseul", n = 5 },
					},
				},
				{
					lv = 150,
					give = {
						{ k = "dust", n = 5000 },
						{ k = "item", id = "yunseul", n = 5 },
						{ k = "mount", id = "mount_deer_ice" },
						{ k = "title", id = "burnfull" },
					},
				},
			},
		},
		hunt = {
			name = "눈 치우기",
			rate = 50,
			perStep = 200,
			coin = 150,
			item = { id = "bm_exp", n = 1 },
			steps = 5,
			buffs = {
				{ at = 5, xp = 5 },
				{ at = 10, dust = 10 },
				{ at = 20, xp = 10 },
				{ at = 30, boss = 5 },
			},
		},
		boss = { normal = 100, hard = 200, pile = 20 },
		shop = {
			{ id = "mount", kind = "mount", ride = "mount_boar_frost", cost = 1500 },
			{ id = "pet", kind = "pet", ride = "pet_puff_snow", cost = 1200 },
			{ id = "pet2", kind = "pet", ride = "pet_bat_snow", cost = 1000 },
			{ id = "pet3", kind = "pet", ride = "pet_xm_ginger", cost = 1000 },
			{ id = "pet4", kind = "pet", ride = "pet_xm_penguin", cost = 1200 },
			{ id = "drop", kind = "goods", goods = "bm_drop", n = 1, cost = 80, limit = 5, per = "week" },
			{ id = "dskin", kind = "dskin", dskin = "dskin_snow", cost = 800 },
			{ id = "dskin2", kind = "dskin", dskin = "dsk_snowman", cost = 900 },
			{ id = "bubble", kind = "bubble", bubble = "bub_snow", cost = 600 },
			{ id = "ntag", kind = "ntag", ntag = "ntag_snow", cost = 700 },
			{ id = "title", kind = "title", title = "snowpicker", cost = 300 },
			{ id = "title2", kind = "title", title = "snowstyle", cost = 500 },
			{
				id = "dust",
				kind = "dust",
				cost = 150,
				limit = 3,
				per = "day",
				roll = {
					{ x = 0.1, w = 40, say = "dustSmall" },
					{ x = 0.25, w = 25 },
					{ x = 0.5, w = 17 },
					{ x = 1, w = 10 },
					{ x = 2, w = 6, say = "dustBig" },
					{ x = 5, w = 2, say = "dustJackpot", big = true },
				},
			},
			{ id = "yunseul", kind = "goods", goods = "yunseul", n = 1, cost = 200, limit = 3, per = "week" },
			{ id = "exp", kind = "goods", goods = "bm_exp", n = 1, cost = 60, limit = 10, per = "week" },
			{ id = "charm", kind = "goods", goods = "charm", n = 1, cost = 20 },
			{ id = "scroll", kind = "goods", goods = "scroll_return", n = 5, cost = 15 },
			{ id = "potion", kind = "potion", n = 20, cost = 10 },
		},
		dskins = {
			{ id = "dskin_snow", name = "눈꽃 데미지 스킨", part = "dmg_snow", icon = "dskin_snow", line = "얼음빛 숫자 · 크리티컬은 금빛 · 숫자 앞에 작은 눈꽃" },
		},
		snowball = {
			max = 5,
			scoop = 0.4,
			gap = 0.5,
			vx = 260,
			vy = 70,
			grav = 420,
			life = 0.8,
			hand = { 8, -22 },
			hitW = 12,
			hitH = 34,
			dmg = 1,
			titleAt = 100,
			title = "snowfight",
			match = {
				scenes = { "ct", "r6t" },
				every = 1800,
				len = 300,
				minHits = 5,
				win = 80,
				lose = 40,
				draw = 60,
				daily = 3,
				words = {
					teams = { "청팀", "백팀" },
					start = "눈싸움 한 판 시작! 5분 동안 눈을 주워 다른 팀을 맞히세요",
					join = "{team}에 들었다",
					score = "청 {a} : 백 {b}",
					win = "눈싸움 한 판 — {team} 승리 {a} : {b} · 눈꽃 +{n}",
					draw = "눈싸움 한 판 — 비김 {a} : {b} · 눈꽃 +{n}",
					few = "눈싸움 한 판 — 청 {a} : 백 {b} · {n}번 이상 맞혀야 눈꽃을 받는다",
					capped = "눈싸움 한 판 — 청 {a} : 백 {b} · 오늘의 보상은 다 받았다",
				},
			},
		},
		pass = {
			steps = 20,
			per = 60,
			weekCap = 600,
			missions = {
				{ id = "daily", what = "daily", n = 7, pts = 150, name = "일일 의뢰 {n}개" },
				{ id = "rift", what = "rift", n = 5, pts = 100, name = "수정 틈 토벌 {n}번" },
				{ id = "dungeon", what = "dungeon", n = 5, pts = 100, name = "던전 {n}번" },
				{ id = "boss", what = "boss", n = 1, pts = 100, name = "주간 보스 {n}번" },
				{ id = "kill1", what = "kill", n = 500, pts = 100, name = "내 레벨의 몬스터 {n}마리" },
				{ id = "kill2", what = "kill", n = 1000, pts = 50, name = "내 레벨의 몬스터 {n}마리" },
				{ id = "kill3", what = "kill", n = 2000, pts = 100, name = "내 레벨의 몬스터 {n}마리" },
			},
			phases = {
				{
					id = "p1",
					name = "첫눈 패스",
					fest = "첫눈 축제",
					rank = "첫눈 등급",
					cal = "첫눈 달력",
					line = "첫눈 패스 · 첫눈 등급 · 첫눈 달력 · 크리스마스",
					look = {
						parade = { "pet_star_snow", "pet_bud_snow", "pet_snowman", "pet_fox_snow" },
					},
					from = { 2026, 12, 3 },
					to = { 2026, 12, 30 },
					free = {
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "coin", n = 50 },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "coin", n = 200 },
						},
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "coin", n = 50 },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "coin", n = 50 },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "item", id = "yunseul", n = 2 },
						},
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "coin", n = 400 },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "title", id = "firstfest" },
							{ k = "item", id = "yunseul", n = 2 },
						},
					},
					paid = {
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "box", id = "moneyBag", n = 1 },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "item", id = "bm_exp", n = 5 },
						},
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "box", id = "moneyBag", n = 1 },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "box", id = "dustBox", n = 3 },
						},
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "box", id = "moneyBag", n = 1 },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "item", id = "yunseul", n = 5 },
						},
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "pet", id = "pet_fox_snow" },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "mount", id = "mount_wolf_snow" },
						},
					},
					big = { 5, 10, 15, 18, 20 },
					premium = { id = "winterpass", luna = 490, xp = 10 },
				},
				{
					id = "p2",
					name = "오로라 패스",
					fest = "오로라 새해",
					rank = "오로라 등급",
					cal = "새해 달력",
					line = "오로라 패스 · 오로라 등급 · 새해 달력 · 새해 주간",
					look = {
						sky = {
							{ "#0c1628", 0, 20 },
							{ "#10203a", 20, 16 },
							{ "#152a48", 36, 14 },
							{ "#1a3454", 50, 12 },
							{ "#203e60", 62, 10 },
						},
						aurora = {
							{ y = 6, amp = 4, period = 120, top = 2, drop = 16, color = "#5fd6a8", fade = 0.45, fadeDrop = 0.8, from = 180, to = 404 },
							{ y = 15, amp = 3, period = 85, top = 2, drop = 11, color = "#8a9cf0", fade = 0.5, fadeDrop = 0.82, from = 226, to = 398 },
						},
						parade = { "pet_puff_snow", "pet_bud_snow", "pet_snowman", "pet_star_snow" },
					},
					from = { 2026, 12, 31 },
					to = { 2027, 1, 27 },
					free = {
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "coin", n = 50 },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "box", id = "dustBox", n = 2 },
						},
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "coin", n = 50 },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "coin", n = 300 },
						},
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "coin", n = 50 },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "title", id = "wintercross" },
						},
						{
							{ k = "potion", n = 20 },
						},
						{
							{ k = "item", id = "scroll_return", n = 3 },
						},
						{
							{ k = "bubble", id = "bub_aurora" },
						},
						{
							{ k = "item", id = "bm_exp", n = 1 },
						},
						{
							{ k = "title", id = "snowlord" },
							{ k = "item", id = "yunseul", n = 2 },
						},
					},
					paid = {
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "box", id = "moneyBag", n = 1 },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "box", id = "dustBox", n = 5 },
						},
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "box", id = "moneyBag", n = 1 },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "item", id = "bm_exp", n = 5 },
						},
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "box", id = "dustBox", n = 1 },
						},
						{
							{ k = "box", id = "moneyBag", n = 1 },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "box", id = "dustBox", n = 3 },
						},
						{
							{ k = "coin", n = 100 },
						},
						{
							{ k = "item", id = "ticket_star17", n = 1 },
						},
						{
							{ k = "ntag", id = "ntag_aurora" },
						},
						{
							{ k = "item", id = "bm_exp", n = 2 },
						},
						{
							{ k = "dskin", id = "dsk_blizzard" },
						},
					},
					big = { 5, 10, 15, 17, 18, 20 },
					premium = { id = "winterpass2", luna = 490, xp = 10 },
				},
			},
		},
		journey = {
			chapters = {
				{
					id = "c1",
					name = "첫 발자국",
					lv = "1~30",
					give = {
						{ k = "title", id = "snowstep" },
						{ k = "pet", id = "pet_star_snow" },
					},
					missions = {
						{
							id = "lv10",
							k = "level",
							n = 10,
							name = "Lv.10에 오르기",
							give = {
								{ k = "coin", n = 50 },
								{ k = "potion", n = 50 },
							},
						},
						{
							id = "daily1",
							k = "daily",
							name = "일일 의뢰 하나 끝내기",
							give = {
								{ k = "coin", n = 50 },
								{ k = "item", id = "bm_exp", n = 1 },
							},
						},
						{
							id = "job2",
							k = "job",
							n = 2,
							name = "2차 전직",
							give = {
								{ k = "coin", n = 100 },
								{ k = "dust", n = 100 },
							},
						},
						{
							id = "rf1",
							k = "rift",
							id2 = "rf1",
							name = "토벌 「수정 숲의 틈」 끝내기",
							give = {
								{ k = "coin", n = 80 },
							},
						},
					},
				},
				{
					id = "c2",
					name = "설원의 모험가",
					lv = "30~60",
					give = {
						{ k = "title", id = "snowfarer" },
						{ k = "mount", id = "mount_deer_snow" },
					},
					missions = {
						{
							id = "dg1",
							k = "dungeon",
							id2 = "dg1",
							name = "「수정 거울숲」 또는 더 높은 던전 끝내기",
							give = {
								{ k = "coin", n = 100 },
							},
						},
						{
							id = "dg2",
							k = "dungeon",
							id2 = "dg2",
							name = "「검은 거울숲」 또는 더 높은 던전 끝내기",
							give = {
								{ k = "coin", n = 120 },
							},
						},
						{
							id = "rf3",
							k = "rift",
							id2 = "rf3",
							name = "토벌 「성당의 틈」 끝내기",
							give = {
								{ k = "coin", n = 120 },
							},
						},
						{
							id = "archer",
							k = "boss",
							id2 = "shadowarcher",
							name = "보스 「그림자 사수」 쓰러뜨리기",
							give = {
								{ k = "coin", n = 150 },
								{ k = "dust", n = 300 },
							},
						},
						{
							id = "job3",
							k = "job",
							n = 3,
							name = "3차 전직",
							give = {
								{ k = "coin", n = 150 },
								{ k = "item", id = "bm_exp", n = 2 },
							},
						},
						{
							id = "guild",
							k = "guild",
							name = "길드에 들기",
							give = {
								{ k = "coin", n = 80 },
							},
						},
					},
				},
				{
					id = "c3",
					name = "서리의 기사",
					lv = "60~120",
					give = {
						{ k = "title", id = "frostknight" },
						{ k = "pet", id = "pet_bud_snow" },
					},
					missions = {
						{
							id = "knight",
							k = "boss",
							id2 = "fallenknight",
							name = "보스 「타락한 부단장」 쓰러뜨리기",
							give = {
								{ k = "coin", n = 180 },
							},
						},
						{
							id = "thief",
							k = "boss",
							id2 = "thiefboss",
							name = "보스 「불씨 도둑 두목」 쓰러뜨리기",
							give = {
								{ k = "coin", n = 200 },
								{ k = "dust", n = 600 },
							},
						},
						{
							id = "job4",
							k = "job",
							n = 4,
							name = "4차 전직",
							give = {
								{ k = "coin", n = 200 },
								{ k = "item", id = "yunseul", n = 1 },
							},
						},
						{
							id = "sluice",
							k = "boss",
							id2 = "sluicekeeper",
							name = "보스 「쌍둥이 수문장」 쓰러뜨리기",
							give = {
								{ k = "coin", n = 250 },
							},
						},
					},
				},
				{
					id = "c4",
					name = "겨울의 전설",
					lv = "120~160",
					give = {
						{ k = "title", id = "winterlegend" },
						{ k = "mount", id = "mount_wolf_aurora" },
					},
					missions = {
						{
							id = "lava",
							k = "boss",
							id2 = "lavagiant",
							name = "레이드 「용암 거인」 쓰러뜨리기",
							give = {
								{ k = "coin", n = 300 },
							},
						},
						{
							id = "bell",
							k = "boss",
							id2 = "bellringer",
							name = "보스 「종지기」 쓰러뜨리기",
							give = {
								{ k = "coin", n = 300 },
							},
						},
						{
							id = "heads",
							k = "boss",
							id2 = "olddragon",
							name = "보스 「묵은 세머리」 쓰러뜨리기",
							give = {
								{ k = "coin", n = 350 },
								{ k = "dust", n = 1000 },
							},
						},
						{
							id = "awaken",
							k = "awaken",
							name = "각성기 얻기",
							give = {
								{ k = "coin", n = 350 },
								{ k = "item", id = "yunseul", n = 3 },
							},
						},
					},
				},
				{
					id = "c5",
					name = "눈꽃 계승자",
					lv = "150~",
					give = {
						{ k = "title", id = "snowheir" },
						{ k = "pet", id = "pet_snowman" },
					},
					missions = {
						{
							id = "r6",
							k = "visit",
							id2 = "r6",
							name = "새 지역 「백석 도성」에 닿기",
							give = {
								{ k = "coin", n = 300 },
							},
						},
						{
							id = "lavaH",
							k = "boss",
							id2 = "lavagiant",
							same = "lava",
							name = "「용암 거인」 쓰러뜨리기(노말 · 하드)",
							give = {
								{ k = "coin", n = 500 },
							},
						},
					},
				},
			},
		},
		more = {
			themes = {
				{
					id = "w1",
					name = "첫눈 주간",
					bonus = { xp = 5 },
					missions = {
						{ what = "kill", n = 3000 },
						{ what = "daily", n = 5 },
						{ what = "day", n = 3 },
					},
				},
				{
					id = "w2",
					name = "탐험 주간",
					bonus = { dust = 10 },
					missions = {
						{ what = "dungeon", n = 5 },
						{ what = "rift", n = 7 },
						{ what = "kill", n = 2000 },
					},
				},
				{
					id = "w3",
					name = "보스 주간",
					bonus = { boss = 5 },
					missions = {
						{ what = "boss", n = 1 },
						{ what = "dungeon", n = 5 },
						{ what = "daily", n = 7 },
					},
				},
				{
					id = "w4",
					name = "크리스마스 주간",
					bonus = { xp = 5 },
					missions = {
						{ what = "snow", n = 30 },
						{ what = "daily", n = 5 },
						{ what = "kill", n = 2000 },
					},
				},
				{
					id = "w5",
					name = "새해 주간",
					bonus = { xp = 10 },
					missions = {
						{ what = "kill", n = 2027 },
						{ what = "boss", n = 1 },
						{ what = "day", n = 4 },
					},
				},
				{
					id = "w6",
					name = "달가루 주간",
					bonus = { dust = 20 },
					missions = {
						{ what = "rift", n = 10 },
						{ what = "dungeon", n = 5 },
						{ what = "kill", n = 3000 },
					},
				},
				{
					id = "w7",
					name = "함께 주간",
					bonus = { boss = 5 },
					missions = {
						{ what = "snow", n = 50 },
						{ what = "boss", n = 1 },
						{ what = "daily", n = 7 },
					},
				},
				{
					id = "w8",
					name = "피날레 주간",
					bonus = { snow = 2 },
					missions = {
						{ what = "kill", n = 3000 },
						{ what = "boss", n = 2 },
						{ what = "daily", n = 7 },
					},
				},
			},
			stamp = {
				{ k = "coin", n = 200 },
				{ k = "item", id = "bm_exp", n = 1 },
			},
			phaseWeeks = 4,
			stamps = {
				{
					{
						at = 1,
						give = {
							{ k = "coin", n = 150 },
							{ k = "item", id = "bm_exp", n = 1 },
						},
					},
					{
						at = 2,
						give = {
							{ k = "coin", n = 300 },
							{ k = "item", id = "yunseul", n = 1 },
						},
					},
					{
						at = 3,
						give = {
							{ k = "title", id = "winterkeeper" },
							{ k = "item", id = "yunseul", n = 2 },
							{ k = "item", id = "bm_drop", n = 2 },
						},
					},
				},
				{
					{
						at = 1,
						give = {
							{ k = "coin", n = 150 },
							{ k = "item", id = "bm_exp", n = 1 },
						},
					},
					{
						at = 2,
						give = {
							{ k = "coin", n = 300 },
							{ k = "item", id = "yunseul", n = 1 },
						},
					},
					{
						at = 3,
						give = {
							{ k = "title", id = "aurorakeeper" },
							{ k = "item", id = "yunseul", n = 2 },
							{ k = "item", id = "bm_drop", n = 3 },
						},
					},
				},
			},
			zone = {
				per = 25,
				coin = 5,
				cap = 300,
				weeks = {
					{ "r1", "r5" },
					{ "r2", "r6" },
					{ "r3", "r7" },
					{ "r4", "r5" },
					{ "r1", "r6" },
					{ "r2", "r7" },
					{ "r3", "r4" },
					{  },
				},
				names = { r1 = "초승 고개", r2 = "수정 숲", r3 = "땅속 화롯골", r4 = "만월성", r5 = "윤슬 호수", r6 = "백석 도성", r7 = "태엽 고원", r8 = "얼음 산맥", r9 = "은모래 사막" },
			},
			snowman = {
				key = "snowman_winter26",
				goals = { 500, 1500, 3000, 5000, 8000 },
				gifts = {
					{
						{ k = "coin", n = 100 },
					},
					{
						{ k = "coin", n = 150 },
						{ k = "item", id = "bm_exp", n = 1 },
					},
					{
						{ k = "coin", n = 200 },
						{ k = "item", id = "yunseul", n = 1 },
					},
					{
						{ k = "coin", n = 300 },
						{ k = "item", id = "bm_exp", n = 2 },
					},
					{
						{ k = "coin", n = 500 },
						{ k = "item", id = "yunseul", n = 2 },
					},
				},
			},
			rank = {
				stamp = 300,
				journey = 50,
				tiers = {
					{
						{
							id = "t1",
							name = "싸락눈",
							at = 300,
							give = {
								{ k = "coin", n = 50 },
							},
						},
						{
							id = "t2",
							name = "함박눈",
							at = 600,
							give = {
								{ k = "coin", n = 100 },
								{ k = "item", id = "bm_exp", n = 1 },
							},
						},
						{
							id = "t3",
							name = "눈보라",
							at = 1000,
							give = {
								{ k = "coin", n = 150 },
								{ k = "item", id = "yunseul", n = 1 },
							},
						},
						{
							id = "t4",
							name = "설원",
							at = 1400,
							give = {
								{ k = "coin", n = 200 },
								{ k = "box", id = "dustBox", n = 1 },
							},
						},
						{
							id = "t5",
							name = "첫눈의 별",
							at = 1800,
							give = {
								{ k = "title", id = "winterpeak" },
								{ k = "item", id = "yunseul", n = 2 },
							},
						},
					},
					{
						{
							id = "u1",
							name = "새벽별",
							at = 300,
							give = {
								{ k = "coin", n = 50 },
							},
						},
						{
							id = "u2",
							name = "여명",
							at = 600,
							give = {
								{ k = "coin", n = 100 },
								{ k = "item", id = "bm_exp", n = 1 },
							},
						},
						{
							id = "u3",
							name = "극광",
							at = 1000,
							give = {
								{ k = "coin", n = 150 },
								{ k = "item", id = "yunseul", n = 1 },
							},
						},
						{
							id = "u4",
							name = "오로라",
							at = 1400,
							give = {
								{ k = "coin", n = 200 },
								{ k = "box", id = "dustBox", n = 2 },
							},
						},
						{
							id = "u5",
							name = "새해의 빛",
							at = 1800,
							give = {
								{ k = "title", id = "aurorapeak" },
								{ k = "item", id = "yunseul", n = 3 },
							},
						},
					},
				},
			},
			cal = {
				n = 14,
				each = {
					{ k = "coin", n = 30 },
				},
				big = {
					{
						["7"] = {
							{ k = "item", id = "bm_exp", n = 3 },
						},
						["14"] = {
							{ k = "item", id = "yunseul", n = 2 },
						},
					},
					{
						["7"] = {
							{ k = "box", id = "dustBox", n = 3 },
						},
						["14"] = {
							{ k = "coin", n = 500 },
							{ k = "item", id = "bm_drop", n = 3 },
						},
					},
				},
			},
			finale = { shopDays = 4 },
			words = {
				tab = "매주",
				head = "{n}주차 · {name}",
				bonus = "이번 주의 덤 — {what}",
				bonusSnow = "눈꽃 {n}배",
				left = "{d}일 {h}시간 뒤 다음 주",
				mission = { kill = "내 레벨의 몬스터 {n}마리", daily = "일일 의뢰 {n}개", dungeon = "던전 {n}번", rift = "수정 틈 토벌 {n}번", boss = "주간 보스 {n}번", snow = "마을에서 눈덩이 {n}번 던지기", day = "{n}일 접속" },
				stampTake = "도장 받기",
				stampGot = "도장을 받았다",
				stampNot = "이번 주의 미션 셋을 다 해야 한다",
				stampDone = "이번 주 도장 완료",
				stamps = "주간 도장 {n} / {max}",
				stampsAt = "도장 {n}개",
				take = "받기",
				got = "받음",
				notYet = "아직 받을 수 없다",
				zone = "눈꽃 사냥터 — {where} · 내 레벨의 몬스터 {per}마리마다 눈꽃 {coin}({n}/{cap})",
				zoneAll = "모든 지역",
				zoneGot = "눈꽃 사냥터 — 눈꽃 +{n}",
				snowman = "모두 함께 눈사람 — {n} / {max}",
				snowmanLine = "모든 서버의 「눈 치우기」가 모여 눈사람이 자란다 · 단계마다 모두에게 선물",
				snowmanStage = "{n}단계",
				rank = "{part} — {name} · {n}점",
				rankNone = "{part} — 아직 없음 · {n}점",
				rankLine = "이 축제의 패스 점수 + 도장 x {a} + 여정 미션 x {b}",
				rankAt = "{name} {n}점",
				cal = "{part} — {n} / {max}칸",
				calLine = "이 축제에 접속한 날마다 한 칸",
				calTake = "달력 받기 {n}",
				calGot = "달력의 선물을 받았다",
				phase = "{name} · {a}",
				phaseOld = "지난 축제",
				phaseBack = "지금 축제",
				phaseOldLine = "{name}는 끝났다 — 닿은 보상은 {m}월 {d}일까지 받는다",
				stampNote = "도장은 그 주 안에 받아야 한다 — 목요일 0시에 새 주가 된다",
				endNote = "{next}가 열리면 도장 · 등급 · 달력이 새로 시작한다 · 모든 받기는 {m}월 {d}일까지",
				endLast = "도장 · 등급 · 달력은 이 축제의 것 · 모든 받기는 {m}월 {d}일까지",
				shopOnly = "이벤트가 끝났다 — 눈꽃 상점은 {m}월 {d}일까지 연다",
			},
		},
		titles = {
			{ id = "burnmoon" },
			{ id = "burnfull" },
			{ id = "snowpicker" },
			{ id = "wintercross" },
			{ id = "snowstyle" },
			{ id = "snowlord" },
			{ id = "winterkeeper" },
			{ id = "winterpeak" },
			{ id = "firstfest" },
			{ id = "aurorakeeper" },
			{ id = "aurorapeak" },
			{ id = "snowfight" },
			{ id = "merryxmas" },
			{ id = "snowstep" },
			{ id = "snowfarer" },
			{ id = "frostknight" },
			{ id = "winterlegend" },
			{ id = "snowheir" },
		},
		layout = { w = 340, tabY = 0, topY = 22, bodyH = 232, row = 30, btnW = 60, barW = 150, barH = 5, scrollW = 3, icon = 24, priceW = 44, noteH = 14 },
		look = {
			w = 440,
			tabH = 22,
			bodyH = 214,
			noteH = 14,
			head = { h = 86, ground = 72, dot = 1.5, titleY = 10, subY = 36, purseY = 54 },
			sky = {
				{ "#141b36", 0, 20 },
				{ "#192345", 20, 16 },
				{ "#1f2c55", 36, 14 },
				{ "#263764", 50, 12 },
				{ "#2d4274", 62, 10 },
			},
			snow = { top = "#f4f9ff", mid = "#dcebfb", shade = "#b4cbe8", edge = "#8ea8cf" },
			drifts = {
				{ 0, 6, 70 },
				{ 150, 4, 60 },
				{ 300, 5, 80 },
				{ 380, 3, 70 },
			},
			moon = {
				x = 423,
				y = 15,
				r = 9,
				light = "#fff6d8",
				mid = "#f3dd9a",
				spots = {
					{ -3, -2, 2 },
					{ 2, 2, 2 },
					{ -1, 4, 1 },
				},
			},
			stars = {
				{ 198, 6 },
				{ 236, 14 },
				{ 270, 4 },
				{ 318, 18 },
				{ 352, 8 },
				{ 400, 30 },
				{ 150, 50 },
				{ 176, 12 },
				{ 436, 40 },
			},
			starColor = "#cfe0ff",
			flakes = {
				n = 28,
				speed = { 7, 16 },
				sway = 4,
				color = "#eaf4ff",
			},
			title = "#ffffff",
			titleShade = "#0d1226",
			sub = "#bfe6ff",
			purse = "#ffe08a",
			parade = { "pet_star_snow", "pet_bud_snow", "pet_snowman", "pet_fox_snow" },
			paradeX = 192,
			paradeGap = 3,
			journey = { listW = 132, chip = 34, chipH = 32, show = 76, rewardW = 150, row = 22 },
			chip = "#1b2436",
			chipHot = "#26344c",
			night = "#1a2446",
			gold = "#f2c45a",
			burn = "#ff9d5c",
		},
		words = {
			title = "눈꽃 달밤",
			till = "{m}월 {d}일까지",
			off = "지금은 겨울 이벤트 기간이 아니다",
			dLeft = "D-{n}",
			bubbleSample = "안녕!",
			ntagSample = "이름표",
			snowAct = "눈 줍기",
			snowGot = "눈덩이 {n}/{max}",
			snowFull = "눈덩이를 더 들 수 없다",
			snowTitle = "눈싸움 — {n}번 맞혔다",
			chapterShort = "{n}장 「{name}」",
			readyN = "받기 {n}",
			takeN = "받기 {n}",
			chapterGot = "장 보상을 받았다",
			burnName = "달빛 버닝",
			burnNext = "다음 보상 · Lv.{n}",
			tabs = { journey = "여정", more = "매주", burn = "버닝", snow = "치우기", shop = "상점", pass = "패스" },
			journeyHead = "눈꽃 여정 — 게임을 밟아 가며 받는 보상",
			journeyHint = "레벨 · 전직 · 각성은 이벤트 동안 오른 것만 센다 · 계정에 한 번씩",
			chapter = "{n}장 「{name}」 · Lv.{range}",
			chapterGift = "장을 모두 받으면",
			missionDone = "완료",
			missionGot = "받음",
			missionWait = "아직",
			journeyTake = "받기",
			journeyNone = "받을 것이 없다",
			chapterTake = "장 보상 받기",
			pickHint = "받을 칸을 누르면 그것만 받는다",
			pickBad = "받을 수 없는 칸이다",
			journeyNew = "눈꽃 여정 — 「{name}」 완료! 이벤트 창에서 받기",
			take = "받기",
			taken = "완료",
			full = "가방이 차서 받지 못했다",
			got = "받았다 — {what}",
			coinHave = "가진 눈꽃",
			coin = "눈꽃 {n}",
			dust = "달가루 {n}",
			potion = "물약 {n}",
			item = "{name} {n}개",
			gear = "Lv.{n} 장비 한 벌",
			gearStar = "Lv.{n} 장비 한 벌 ★{s}",
			titleGift = "칭호 「{name}」",
			mount = "탈것 「{name}」",
			pet = "펫 「{name}」",
			dustBox = "달가루 상자 {n}",
			moneyBag = "달돈 주머니 {n}",
			burnHead = "Lv.10부터 레벨이 오를 때마다 1레벨을 더 — Lv.{to}까지",
			burnNone = "계정에 캐릭터 하나만 버닝 캐릭터가 된다(바꾸지 못한다)",
			burnPick = "이 캐릭터로 정하기",
			burnAsk = "「{name}」(Lv.{lv})을 버닝 캐릭터로 정할까요? 바꾸지 못합니다.",
			burnYes = "정하기",
			burnNo = "취소",
			burnMine = "버닝 캐릭터 「{name}」 Lv.{lv}",
			burnOther = "버닝 캐릭터는 「{name}」 — 그 캐릭터로 들어와야 받는다",
			burnHigh = "Lv.{n} 아래의 캐릭터만 정할 수 있다",
			burnHave = "이미 버닝 캐릭터를 정했다",
			burnNewOnly = "버닝 캐릭터는 새 캐릭터를 만들 때 정한다(계정에 하나)",
			burnTag = "달빛 버닝",
			createAsk = {
				title = "달빛 버닝 캐릭터로 만들까요?",
				lines = { "Lv.10부터 레벨이 오를 때마다 1레벨을 더 — Lv.{to}까지", "Lv.10부터 10레벨마다 강화된 장비 · 달가루 · 쿠폰", "계정에 하나뿐 · 지우면 다시 만들 수 있다" },
				yes = "버닝으로 만들기",
				no = "그냥 만들기",
			},
			burnLv = "Lv.{n}",
			burnWait = "Lv.{n}에 닿으면",
			burnDone = "버닝 캐릭터가 되었다 — Lv.10부터 레벨업마다 +1레벨",
			burnNot = "버닝 캐릭터로 들어와야 받는다",
			burnLow = "아직 그 레벨이 아니다",
			burnUp = "달빛 버닝 +1레벨!",
			huntHead = "눈 치우기",
			huntLine = "내 레벨의 몬스터 {n}마리마다 눈꽃 {coin} + 경험치 쿠폰 1",
			huntCount = "{n}/{max}마리",
			huntStep = "이번 주 {n}/{max}번",
			hunt = "치우기",
			huntNot = "아직 {n}마리가 모자란다",
			huntWeekFull = "이번 주는 다 치웠다 — 목요일에 다시",
			huntGot = "눈 치우기 — 눈꽃 +{n}",
			buffHead = "사냥 버프(치우기 누적 {n}번)",
			buffXp = "사냥 경험치 +{n}%",
			buffDust = "달가루 +{n}%",
			buffBoss = "보스 피해 +{n}%",
			buffAt = "치우기 {n}번",
			buffOpen = "사냥 버프가 열렸다 — {what}",
			bossLine = "주간 보스의 보상의 방에서도 눈꽃(노말 {a} · 하드 {b})",
			buy = "구매",
			own = "보유",
			soldOut = "다 샀다",
			count = "{n}/{max}",
			dayCount = "오늘 {n}/{max}",
			weekCount = "이번 주 {n}/{max}",
			dayOut = "내일 다시",
			weekOut = "목요일에 다시",
			short = "눈꽃이 모자란다({have}/{n})",
			once = "이미 가진 것이다",
			dayFull = "오늘은 다 샀다 — 한국 시각 0시에 다시",
			weekFull = "이번 주는 다 샀다 — 목요일 0시에 다시",
			bought = "받았다 — {what}",
			potionWhat = "{name} {n}개",
			goodsWhat = "{name} {n}개",
			titleWhat = "칭호 「{name}」",
			mountWhat = "탈것 「{name}」",
			petWhat = "펫 「{name}」",
			dskinWhat = "{name}",
			dustWhat = "달가루 랜덤 상자",
			dustGot = "달가루 랜덤 상자 — 달가루 +{n}",
			dustSmall = "아쉽다… 달가루 +{n}",
			dustBig = "많이 나왔다! 달가루 +{n}",
			dustJackpot = "대박! 달가루 +{n}",
			passStep = "{n}단계",
			passPts = "{n}/{max}점",
			passWeek = "이번 주 {n}/{max}점",
			passMax = "스무 단계를 모두 올랐다",
			passPhase = "{name} · {a}",
			passOld = "지난 축제",
			passBack = "지금 축제",
			passOver = "끝난 장",
			free = "무료",
			paid = "프리미엄",
			passLock = "프리미엄을 사면 받는다",
			premium = "{name} 프리미엄",
			premiumLine = "프리미엄 줄의 보상 + 사냥 경험치 +{n}%(그 장이 끝날 때까지)",
			premiumBuy = "{n} 루나",
			premiumOwn = "프리미엄 보유",
			premiumAsk = "{name} 프리미엄을 {n} 루나로 살까요? (가진 루나 {have})",
			premiumYes = "구매",
			premiumNo = "취소",
			premiumGot = "{name} 프리미엄을 샀다",
			lunaShort = "루나가 모자란다",
			premiumGift = "선물하기",
			premiumGiftHead = "{name} 프리미엄 선물 — {n} 루나 (가진 루나 {have})",
			premiumGiftSent = "「{to}」에게 {name}을 보냈다 — 루나 {n}",
			premiumGiftHave = "「{to}」 님은 {name}이 이미 있다",
			premiumGiftWait = "「{to}」 님에게 보낸 {name}이 아직 받기를 기다린다",
			premiumGiftPh = "받는 사람의 닉네임",
			premiumGiftGo = "보내기",
			premiumGiftNeed = "받는 사람의 닉네임을 적어 주세요",
			premiumGiftSelf = "나에게는 선물할 수 없다 — 루나 단추로 산다",
			premiumGiftLuna = "「{name}」 — {from}님이 보낸 선물 · 이미 있거나 이벤트가 끝나 {n} 루나로 받았다",
			missions = "이번 주의 미션",
			passNone = "받을 보상이 없다",
			banner = "눈꽃 달밤",
			bannerSub = "{from} ~ {to} · {pass} · 달빛 버닝 · 눈꽃 상점 — 메뉴 「이벤트」",
			date = "{m}월 {d}일",
		},
	},
	xmas = {
		name = "크리스마스",
		tz = 9,
		from = { 2026, 12, 24 },
		to = { 2026, 12, 26 },
		gifts = {
			{
				id = "d24",
				day = { 2026, 12, 24 },
				name = "크리스마스 이브",
				give = {
					{ k = "coin", n = 300 },
					{ k = "bubble", id = "bub_xmas" },
					{ k = "item", id = "bm_exp", n = 2 },
				},
			},
			{
				id = "d25",
				day = { 2026, 12, 25 },
				name = "크리스마스의 선물",
				give = {
					{ k = "coin", n = 500 },
					{ k = "pet", id = "pet_xm_rudolph" },
					{ k = "title", id = "merryxmas" },
					{ k = "ntag", id = "ntag_xmas" },
				},
			},
			{
				id = "d26",
				day = { 2026, 12, 26 },
				name = "산타의 마지막 선물",
				give = {
					{ k = "coin", n = 300 },
					{ k = "dskin", id = "dsk_candy" },
					{ k = "item", id = "yunseul", n = 3 },
				},
			},
		},
		look = {
			w = 400,
			headH = 76,
			ground = 62,
			cardH = 130,
			gap = 8,
			sky = {
				{ "#1d1530", 0, 20 },
				{ "#2a1a3a", 20, 16 },
				{ "#3a2244", 36, 14 },
				{ "#4a2a4a", 50, 12 },
				{ "#5a3050", 62, 10 },
			},
		},
		words = { title = "크리스마스", line = "날마다 산타의 선물 — 12월 26일까지 받는다", take = "받기", got = "받음", wait = "{m}월 {d}일에", day = "{m}월 {d}일", done = "크리스마스 선물을 받았다", none = "받을 선물이 없다", off = "크리스마스가 아니다", full = "가방이 차서 받지 못했다", banner = "메리 크리스마스!", bannerSub = "산타의 선물이 도착했다 — 메뉴 「이벤트」 → 「크리스마스」" },
		raid = {
			every = 1800,
			off = 900,
			len = 600,
			land = 2.5,
			down = 5,
			flee = 2.5,
			spots = {
				town = { x = 420, y = 240, from = 300, to = 640 },
				ct = { x = 1549, y = 480, from = 1380, to = 1720 },
				r6t = { x = 687, y = 368, from = 630, to = 990 },
			},
			speed = 26,
			hitW = 16,
			hitH = 40,
			hand = { 10, -24 },
			throwEvery = 3.2,
			hp = { base = 30, per = 15, max = 900 },
			minHits = 3,
			daily = 3,
			coin = 60,
			sleighAt = 5,
			sleigh = "mount_xm_sleigh",
			roll = {
				{
					w = 40,
					give = { k = "item", id = "bm_exp", n = 1 },
				},
				{
					w = 25,
					give = { k = "item", id = "bm_drop", n = 1 },
				},
				{
					w = 25,
					give = { k = "box", id = "dustBox", n = 1 },
				},
				{
					w = 10,
					give = { k = "item", id = "yunseul", n = 1 },
				},
			},
			words = { come = "산타가 {place}의 트리 곁에 내려왔다! 눈을 주워 던져 맞히면 선물을 준다", comeHere = "산타가 내려왔다! 눈을 주워 던져 맞히세요", down = "산타를 쓰러뜨렸다! 선물 보따리가 터졌다", gone = "산타가 선물 보따리를 메고 날아가 버렸다…", got = "산타의 선물 — {what}", few = "산타를 {n}번 이상 맞혀야 선물을 받는다", capped = "오늘 산타의 선물은 다 받았다(하루 {n}번)", full = "가방이 차서 산타의 선물을 받지 못했다", sleigh = "산타를 {n}번 쓰러뜨렸다 — 탈것 「{name}」을 받았다!", count = "산타 {n}/{max}", hp = "산타", hitMe = "산타 {n}/{max}", info = "매시 15분 · 45분 — 초승달 마을 · 은달 항구 · 백석 대광장의 트리 곁에 산타가 내려온다(10분)", infoSub = "눈덩이로 {n}번 이상 맞혀 쓰러뜨리면 선물(하루 {d}번) · 선물을 {s}번 받으면 탈것 「{name}」", mine = "오늘 {n}/{d} · 쓰러뜨린 수 {k}/{s}" },
		},
	},
	tab = {
		tz = 9,
		list = {
			{
				id = "countdown",
				win = "countdown",
				name = "겨울 카운트다운",
				line = "날마다 들어오면 도장 하나 · 여덟 칸의 보상",
				tone = "night",
				icon = "ticket_star17",
				art = "stamps",
				spans = {
					{
						name = "출석",
						from = { 2026, 11, 25 },
						to = { 2026, 12, 2 },
					},
					{
						name = "보상 받기",
						from = { 2026, 12, 3 },
						to = { 2026, 12, 31 },
					},
				},
			},
			{
				id = "winter",
				win = "winter",
				name = "눈꽃 달밤",
				line = "눈꽃 상점만 열려 있다 — 못 쓴 눈꽃을 쓰세요",
				tone = "snow",
				icon = "etc_snow",
				art = "pets",
				pets = { "pet_star_snow", "pet_snowman" },
				spans = {
					{
						name = "첫눈 축제",
						from = { 2026, 12, 3 },
						to = { 2026, 12, 30 },
					},
					{
						name = "오로라 새해",
						from = { 2026, 12, 31 },
						to = { 2027, 1, 27 },
					},
					{
						name = "눈꽃 상점만",
						from = { 2027, 1, 28 },
						to = { 2027, 1, 31 },
					},
				},
				faces = {
					{
						name = "첫눈 축제",
						line = "첫눈 패스 · 크리스마스 · 달빛 버닝 · 눈꽃 상점",
						tone = "snow",
						pets = { "pet_star_snow", "pet_fox_snow" },
					},
					{
						name = "오로라 새해",
						line = "오로라 패스 · 새해 주간 · 달빛 버닝 · 눈꽃 상점",
						tone = "aurora",
						pets = { "pet_puff_snow", "pet_snowman" },
					},
				},
			},
			{
				id = "xmas",
				win = "xmas",
				name = "크리스마스",
				line = "날마다 산타의 선물 — 눈꽃 · 꾸밈 · 칭호",
				tone = "xmas",
				icon = "bm_bubblebox",
				art = "pets",
				pets = { "pet_xm_rudolph", "pet_xm_penguin" },
				spans = {
					{
						name = "선물",
						from = { 2026, 12, 24 },
						to = { 2026, 12, 26 },
					},
				},
			},
			{
				id = "chick",
				win = "chick",
				personal = true,
				name = "병아리 지원",
				line = "새로 시작하는 분께 — 사냥 경험치 덤 · 레벨 보상 · 7일 출석",
				tone = "spring",
				icon = "ride_pet_chick",
				art = "pets",
				pets = { "pet_chick" },
				spans = {  },
			},
		},
		tones = {
			night = { edge = "#0E1428" },
			snow = {
				edge = "#0E1428",
				sky = {
					{ "#1c2850", 0, 20 },
					{ "#22315e", 20, 16 },
					{ "#2a3b6c", 36, 14 },
					{ "#33477b", 50, 12 },
					{ "#3c5389", 62, 10 },
				},
			},
			aurora = {
				edge = "#08101c",
				sky = {
					{ "#0c1628", 0, 20 },
					{ "#10203a", 20, 16 },
					{ "#152a48", 36, 14 },
					{ "#1a3454", 50, 12 },
					{ "#203e60", 62, 10 },
				},
				aurora = {
					{ y = 6, amp = 4, period = 120, top = 2, drop = 16, color = "#5fd6a8", fade = 0.45, fadeDrop = 0.8, from = 180, to = 404 },
					{ y = 15, amp = 3, period = 85, top = 2, drop = 11, color = "#8a9cf0", fade = 0.5, fadeDrop = 0.82, from = 226, to = 398 },
				},
			},
			xmas = {
				edge = "#1a0e14",
				sky = {
					{ "#1d1530", 0, 20 },
					{ "#2a1a3a", 20, 16 },
					{ "#3a2244", 36, 14 },
					{ "#4a2a4a", 50, 12 },
					{ "#5a3050", 62, 10 },
				},
			},
			spring = {
				edge = "#141a12",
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
				stars = false,
			},
		},
		flakes = 14,
		layout = {
			w = 360,
			h = 96,
			gap = 8,
			pic = { 10, 8 },
			tx = 38,
			nameY = 7,
			lineY = 32,
			spanY = 48,
			spanLine = 12,
			ground = 12,
			stateW = 140,
			btnW = 56,
			btnH = 20,
			foot = 16,
			adminH = 64,
			adminBtnH = 18,
			art = 206,
			artW = 90,
			dot = 1,
			moon = { 354, 36, 10 },
		},
		words = { title = "이벤트", empty = "지금 열린 이벤트가 없습니다", span = "{name}  {ma}월 {da}일 ~ {mb}월 {db}일", left = "{name} · {n}일 남음", last = "{name} · 오늘까지", next = "{name}까지 D-{n}", open = "참여하기", foot = "이벤트의 날짜는 한국 시간 자정에 바뀝니다", adminHead = "관리자 미리 보기", adminOn = "{ma}월 {da}일로 보는 중", adminNone = "꺼짐 — 오늘 날짜", adminOff = "끔", adminReset = "이벤트 기록 지우기", adminSure = "한 번 더" },
	},
}
