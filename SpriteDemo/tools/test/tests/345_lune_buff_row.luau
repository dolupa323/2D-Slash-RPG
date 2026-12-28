-- 「달의 계승자」 — 버프 줄: 걸린 것 · 세워 둔 것이 빠짐없이 그림으로 뜨고, 많아져도 가려지지 않는가(2026-12-29 S884)
--  사용자: "무니 버프 지금 아이콘 안뜨는건 뭐야"
--  까닭: ① 달 수정(60초) · 치유의 샘(20초) · 저승문(10초)은 칸이 아예 없었다 ② 한 줄로만 뻗어 폰에서는 일곱째 칸부터 「채팅」 단추 밑에 깔렸다(PC는 아홉째 칸부터 보스 체력 줄의 틀)
local PICS = nil
for _, mode in { "PC", "폰" } do
	for _, who in { "mooni", "reaper" } do
		local tag = mode .. " " .. who
		local g = SCREEN_GAME({ seed = 345, who = who, levels = { mooni = 200, reaper = 200 }, before = function(rig)
			if mode == "폰" then
				rig.touchMode(true)
				rig.resize(832, 419)
			end
		end })
		local rig, state, World, Windows = g.rig, g.state, g.World, g.Windows
		local ME = rig.player
		local Hud, Stage, Touch, BossView = g.creq("Client/lune/hud"), g.Stage, g.creq("Client/lune/touch"), g.creq("Client/lune/bossView")
		local KitSim = g.sreq("ReplicatedStorage/shared/lune/sim/kit")
		local COMBAT = g.sreq("ReplicatedStorage/shared/lune/data/combat.generated")
		PICS = PICS or g.creq("ReplicatedStorage/shared/lune/data/kit.generated").pics
		local function closeAll()
			for _ = 1, 8 do
				if not Windows.closeTop() then
					break
				end
			end
			rig.run(0.2)
		end
		rig.run(3)
		closeAll()
		local s = g.session()
		local h = s.hero
		h.god, s.trust, h.level = true, true, 195
		World.enterWeekly({ s }, g.Weekly.boss("blackclaw"), "normal", true)
		rig.run(9)
		closeAll()
		for _, b in World.room(s.scene).bosses do
			b.state, b.rest = "idle", 999
		end
		local function use(id: string)
			state.slots[1] = id
			table.clear(h.cds)
			table.clear(state.cds)
			h.kit.halo, h.kit.souls = 1e4, 99
			local key = g.Input.BIND["slot:1"].Name
			rig.key(key, true)
			rig.run(0.08)
			rig.key(key, false)
			rig.run(0.6)
		end
		-- 서버에 있는 것(걸린 버프 · 내가 세운 것 · 부른 것 · 달 수정)마다 칸이 있는가
		local function missing(): { string }
			local on, out = {}, {}
			for _, b in Hud.buffList do
				on[b.pic] = true
			end
			for id, b in h.buffs do
				local def = COMBAT.buffs[id]
				if b.t > 0.6 and not on[if def.gim then def.icon else "skill_" .. id] then
					table.insert(out, id)
				end
			end
			local room = World.room(s.field)
			for _, p in room.placed or {} do
				if p.owner == h and p.till - room.time > 0.6 and not on["skill_" .. p.skill] then
					table.insert(out, p.skill)
				end
			end
			for _, c in room.crystals or {} do
				if not on.skill_mn_crystal then
					table.insert(out, "mn_crystal")
				end
			end
			return out
		end
		-- 칸이 서로 · 「채팅」 단추 · 보스 체력 줄과 겹치거나 화면 밖으로 나가지 않는가
		local function overlap(): string?
			local sc = Stage.uiScale
			local rects = {}
			for i, item in Hud.buffs do
				local l = rig.layout(item.frame)
				rects[i] = { l.ax, l.ay, l.ax + l.aw, l.ay + l.ah }
			end
			local ui = rig.layout(Stage.ui)
			local others = {}
			local chat = nil
			for _, t in Stage.ui:FindFirstChild("Touch"):GetChildren() do
				if t.Name == "T21" and t.Visible then
					chat = rig.layout(t)
				end
			end
			if mode == "폰" then
				expect(chat ~= nil, tag .. ": 「채팅」 단추가 있다")
				table.insert(others, { chat.ax, chat.ay, chat.ax + chat.aw, chat.ay + chat.ah, "채팅" })
			end
			local b = rig.layout(BossView.box)
			table.insert(others, { b.ax, b.ay + 2 * sc, b.ax + b.aw, b.ay + b.ah, "보스 체력" })
			for i, a in rects do
				if a[1] < ui.ax - 1 or a[3] > ui.ax + ui.aw + 1 then
					return i .. "째 칸이 화면 밖"
				end
				for _, o in others do
					if a[1] < o[3] - 1 and a[3] > o[1] + 1 and a[2] < o[4] - 1 and a[4] > o[2] + 1 then
						return i .. "째 칸이 " .. o[5] .. "에 가린다"
					end
				end
				for j = 1, i - 1 do
					local c = rects[j]
					if a[1] < c[3] - 1 and a[3] > c[1] + 1 and a[2] < c[4] - 1 and a[4] > c[2] + 1 then
						return i .. "째 칸과 " .. j .. "째 칸이 겹친다"
					end
				end
			end
			return nil
		end
		local most, saw = 0, {}
		local function check(where: string)
			rig.run(0.2)
			local gone = missing()
			eq(table.concat(gone, " "), "", tag .. " " .. where .. ": 서버에 있는 것마다 칸이 있다")
			eq(overlap(), nil, tag .. " " .. where .. ": 칸이 가려지지 않는다(" .. #Hud.buffList .. "칸)")
			most = math.max(most, #Hud.buffList)
			for _, b in Hud.buffList do
				saw[b.pic] = true
				expect(PICS == nil or PICS[b.pic] ~= nil, tag .. ": 그림 " .. b.pic)
			end
		end
		if who == "mooni" then
			for _, m in { "검", "가호" } do
				if KitSim.grace(h) ~= (m == "가호") then
					use(KitSim.data.mooni.toggle.id)
				end
				for _, id in { "mn_crystal", "mn_guard", "mn_tide", "mn_bless", "mn_sanct", "mn_smash", "mn_plant", "mn_heal", "mn_divide", "mn_wall", "mn_range", "c_hero" } do
					use(id)
				end
				check(m)
			end
			for _, id in { "mn_crystal", "mn_plant_g", "mn_guard", "mn_smash_g", "mn_sanct_g" } do
				expect(saw["skill_" .. id], tag .. ": " .. id .. "의 칸을 보았다")
			end
			expect(most >= 11, tag .. ": 칸이 많은 모습을 보았다 " .. most)
			if mode == "폰" then
				expect(Stage.buffDrop > 0, "폰: 두 줄이 되면 보스 체력 줄이 내려간다")
				h.buffs = {}
				rig.from(ME, "Item", "sort", "gear")
				use("mn_tide")
				rig.run(65)
				check("거의 다 끝난 뒤")
				eq(Stage.buffDrop, 0, "폰: 한 줄로 돌아오면 보스 체력 줄도 제자리로")
			end
		else
			for _, id in { "rp_form", "rp_wisp2", "rp_ghost", "rp_ghost2", "rp_gate", "c_hero" } do
				use(id)
				rig.run(1)
				if id == "rp_gate" then
					check("저승문")
					expect(saw.skill_rp_gate, tag .. ": 저승문의 칸을 보았다")
				end
			end
			check("소환수 넷")
		end
		eq(#rig.order, 0, tag .. ": 화면 오류가 없다 " .. tostring(rig.order[1]))
	end
end
