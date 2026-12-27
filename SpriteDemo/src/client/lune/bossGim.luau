-- 보스의 기믹(Net "Gim"): 서버가 보낸 기믹의 일을 그 보스의 그림(thiefView · bossView …)에 넘긴다 — boot.luau의 listen() 안에서 옮겼다
--  (2026-12-14 S748 — 사용자 "기능별로 너가 최적화하는게 맞고 기능문제가생기지않는다면 알아서작업해봐"). 하는 일은 옮기기 전과 한 줄도 다르지 않다(들여쓰기까지 그대로).
--  boot.luau의 listen()이 원래 자리에서 Ops.bind(Net, { state })를 한 번 부른다(차례도 그대로).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local lune = ReplicatedStorage.shared.lune
local Effects = require(script.Parent.effects)
local SCENES = require(lune.data["scenes.generated"])

local Ops = {}
local state -- (boot.luau의 같은 이름 — bind가 받는다: 표는 같은 표 · 함수는 같은 함수)

-- boot.luau의 listen()이 부른다: Net = 신호 · d = boot.luau의 것들
function Ops.bind(Net, d)
	state = d.state
	for _, name in { "state" } do
		assert(d[name] ~= nil, "bossGim: boot.luau가 " .. name .. "을 넘기지 않았다")
	end
	-- 보스의 기믹(2026-10-28 셋째 보스전 「불씨 도둑 두목」 — 서버 sim/thiefgim.luau): 폭탄 · 단지 · 되찾은 불씨 · 연막 · 갈고리를 그린다(thiefView.luau — 한도라 여기서 부른다)
	--  e.again = 그 방에서 다시 일어난 나에게 지금 모습을 다시 보낸 것(서버 world.luau World.sendGim — 2026-12-26 S863): 모습만 되살리고 소리 · 큰 말은 다시 내지 않는다
	local quiet = false
	local function gimFloat(text: string, x: number, y: number, tone: any, life: number)
		if not quiet then
			state.fx:float(text, x, y, tone, life)
		end
	end
	local function onGim(e)
		if not state.boss or not state.cast or typeof(e) ~= "table" then
			return
		end
		-- 넷째 보스전 「용암 거인」(2026-11-04 — sim/lavagim.luau): 혹 · 끓는 바닥 · 움켜쥐기 · 사람마다의 자리 · 심장(lavaView.luau)
		local lead = state.boss.list[1]
		local LG = lead and lead.m.def.story and lead.m.def.story.gimmick
		-- 되살아난 나에게 다시 온 것: 그 보스가 바닥에 놓아둔 것(박힌 수정 · 곧 터질 자리 · 날아가는 물결 — 모든 보스 · sim/gimNow.luau · 2026-12-27 S870)
		if e.k == "hazards" then
			state.boss:resume(e)
			return
		end
		if LG and LG.mod == "lava" then
			local LV = require(script.Parent.lavaView)
			if not state.lava or state.lava.bv ~= state.boss then
				state.lava = LV.new(state.boss, {
					me = state.myId,
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.PINK, 1.4)
						end
					end,
					dim = function(a: number, t: number)
						local c = state.cast
						c.dimA, c.dimT, c.dimLife = a, t, t
					end,
					heroPos = function(id)
						if id == state.myId and state.body then
							return state.body.x, state.body.y
						end
						local o = state.others and state.others.list[id]
						if o then
							return o.x, o.y
						end
						return nil, nil
					end,
					hold = function(x: number?, y: number?, t: number?) -- 쥔 주먹의 자리에 묶인다(아래 걸음에서 — 놓이면 nil)
						state.held = if x then { x = x, y = y, till = os.clock() + (t or 4) } else nil
					end,
				})
			end
			LV.event(state.lava, e)
			return
		end
		-- 서버가 고른 자리(사람마다 · 가장 먼 사람 · 방 곳곳 — 2026-12-02: 용암 거인 밖의 보스도 · 종지기 자명종 · 묵은 세머리 · 잠든 첫 용): 그 자리에 장판을 그린다
		if e.k == "spots" then
			state.boss:ownSpots(e)
			return
		end
		-- 쌍둥이 보스(2026-11-14 「쌍둥이 수문장」 — sim/twingim.luau): 홀로 남은 쪽의 시계 · 일으켜 세우기(twinView.luau)
		if LG and LG.mod == "twin" then
			local TW = require(script.Parent.twinView)
			if not state.twin or state.twin.bv ~= state.boss then
				state.twin = TW.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.MINT, 1.6)
						end
					end,
				})
			end
			TW.event(state.twin, e)
			return
		end
		-- 종지기(2026-11-14 — sim/clockgim.luau): 시계 속에 숨음 · 태엽 상자 · 떨어짐 · 되찾음(clockView.luau)
		if LG and LG.mod == "clock" then
			local CV = require(script.Parent.clockView)
			-- (2026-11-19 검토 ③: state.clock은 화면의 걸음 시계(수)다 — 같은 이름에 종지기의 화면을 담아 「수에서 bv를 읽는다」 오류로 이 보스의 기믹 그림이 하나도 뜨지 않았다. 따로 clockView에)
			if not state.clockView or state.clockView.bv ~= state.boss then
				state.clockView = CV.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.GOLD, 1.6)
						end
					end,
					-- 잔상을 그릴 사람들(2026-11-27 「거꾸로 도는 바늘」 — 나와 같은 방의 다른 사람)
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			CV.event(state.clockView, e)
			return
		end
		-- 묵은 용(2026-11-14 — sim/headsgim.luau): 세 머리 꺾기 · 쓰러짐 · 다시 섬(headsView.luau)
		if LG and LG.mod == "heads" then
			local HV = require(script.Parent.headsView)
			if not state.heads or state.heads.bv ~= state.boss then
				state.heads = HV.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.MINT, 1.6)
						end
					end,
				})
			end
			HV.event(state.heads, e)
			return
		end
		-- 얼어붙은 검은 발톱(2026-12-03 — sim/frostgim.luau): 화톳불 추위 · 얼음 감옥 · 얼어붙음(frostView.luau)
		if LG and LG.mod == "frost" then
			local FV = require(script.Parent.frostView)
			if not state.frost or state.frost.bv ~= state.boss then
				state.frost = FV.new(state.boss, {
					words = LG.words,
					fires = LG.cold and LG.cold.fires,
					me = state.myId,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.MINT, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
					-- 내가 얼음 감옥에 갇혔다: 그 자리에 묶이고(용암 거인의 움켜쥐기와 같은 held) 기술을 쓰지 못한다(skillsLocked — 서버도 받지 않는다)
					iced = function(t: number, x: number?, y: number?)
						if t > 0 and state.body then
							state.held = { x = x or state.body.x, y = y or state.body.y, till = os.clock() + t }
							state.icedTill = os.clock() + t
						else
							if state.icedTill then
								state.held = nil
							end
							state.icedTill = nil
						end
					end,
					-- 내가 얼어붙었다: 걸음이 느려진다(아래 걸음의 input.speed)
					chill = function(t: number)
						state.chillTill = if t > 0 then os.clock() + t else nil
					end,
				})
			end
			FV.event(state.frost, e)
			return
		end
		-- 모래에 묻힌 검은 꼬리(2026-12-03 — sim/sandgim.luau): 마르는 샘 · 검은 모래 표식(sandView.luau)
		if LG and LG.mod == "sand" then
			local SDV = require(script.Parent.sandView)
			if not state.sand or state.sand.bv ~= state.boss then
				state.sand = SDV.new(state.boss, {
					words = LG.words,
					stones = LG.spring and LG.spring.stones,
					r = LG.spring and LG.spring.r,
					me = state.myId,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.GOLD, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			SDV.event(state.sand, e)
			return
		end
		-- 깨어난 검은 뿔(2026-12-10 S710 — sim/rootgim.luau): 뿌리 다시 감기 · 붉은 낙인(rootView.luau)
		if LG and LG.mod == "root" then
			local RTV = require(script.Parent.rootView)
			if not state.root or state.root.bv ~= state.boss then
				state.root = RTV.new(state.boss, {
					words = LG.words,
					sprouts = LG.bind and LG.bind.sprouts,
					r = LG.bind and LG.bind.r,
					me = state.myId,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.PINK, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			RTV.event(state.root, e)
			return
		end
		-- 풀려난 검은 날개(2026-12-11 S719 — sim/winggim.luau): 폭풍의 눈 · 검은 깃 바람길(wingView.luau)
		if LG and LG.mod == "wing" then
			local WGV = require(script.Parent.wingView)
			if not state.wing or state.wing.bv ~= state.boss then
				state.wing = WGV.new(state.boss, {
					words = LG.words,
					me = state.myId,
					span = function(): (number, number)
						local sc = SCENES.scenes[state.sceneKey]
						return 32, ((sc and sc.w) or 56) * 16 - 32 -- (방의 안쪽 — sim/bosspat.luau BossPat.bounds와 같다)
					end,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.PINK, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			WGV.event(state.wing, e)
			return
		end
		-- 늙은 모래고래 · 발굴단의 모래 거상(2026-12-04 S625 — sim/whalegim.luau · sim/cartgim.luau): 막히는 숨구멍 · 모래 수레꾼(whaleView.luau · cartView.luau)
		if LG and (LG.mod == "whale" or LG.mod == "cart") then
			local whale = LG.mod == "whale"
			local V = require(if whale then script.Parent.whaleView else script.Parent.cartView)
			local cur = if whale then state.whale else state.cartView
			if not cur or cur.bv ~= state.boss then
				cur = V.new(state.boss, {
					words = LG.words,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.GOLD, 1.6)
						end
					end,
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
					add = function(id)
						local m = state.mobs and state.mobs.mobs[id]
						if not m then
							return nil
						end
						return { x = m.x or 0, y = (m.info and m.info.y) or 0, dir = m.dir or 1, alive = m.state ~= "dead" and m.state ~= "gone" }
					end,
				})
				if whale then
					state.whale = cur
				else
					state.cartView = cur
				end
			end
			V.event(cur, e)
			return
		end
		-- 잠든 첫 용(2026-11-14 — sim/sealgim.luau): 만월의 숨 · 열린 심장 · 봉인(sealView.luau)
		if LG and LG.mod == "seal" then
			local SV = require(script.Parent.sealView)
			if not state.seal or state.seal.bv ~= state.boss then
				state.seal = SV.new(state.boss, {
					words = LG.words,
					every = LG.moon and LG.moon.every,
					float = function(text: string, x: number, y: number)
						if text ~= "" then
							gimFloat(text, x, y, Effects.MINT, 1.6)
						end
					end,
					-- 검은 핏줄을 그릴 사람들(2026-11-27 「검은 맥박」 — 나와 같은 방의 다른 사람)
					people = function()
						local out = {}
						if state.body then
							table.insert(out, { id = state.myId or "me", x = state.body.x, y = state.body.y, me = true })
						end
						for id, o in (state.others and state.others.list) or {} do
							if o.placed and not o.fallen then
								table.insert(out, { id = id, x = o.x, y = o.y })
							end
						end
						return out
					end,
				})
			end
			SV.event(state.seal, e)
			return
		end
		local TV = require(script.Parent.thiefView)
		if not state.thief or state.thief.bv ~= state.boss then
			local first = state.boss.list[1]
			local G = first and first.m.def.story and first.m.def.story.gimmick
			state.thief = TV.new(state.boss, {
				me = state.myId,
				words = G and G.words,
				float = function(text: string, x: number, y: number)
					if text ~= "" then
						gimFloat(text, x, y, Effects.PINK, 1.2)
					end
				end,
				dim = function(a: number, t: number)
					local c = state.cast
					c.dimA, c.dimT, c.dimLife = a, t, t
				end,
				body = function()
					return state.body
				end,
			})
		end
		TV.event(state.thief, e)
	end
	Net.OnClient("Gim", function(e)
		quiet = typeof(e) == "table" and e.again == true
		if state.boss then
			state.boss.quiet = quiet
		end
		onGim(e)
		quiet = false
		if state.boss then
			state.boss.quiet = false
		end
	end)
end

return Ops
