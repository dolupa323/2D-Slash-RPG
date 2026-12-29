-- 쿠폰 창 — 메뉴 → 「쿠폰」(2026-10-21 사용자: "쿠폰 코드 입력창있어야하고 그 쿠폰 입력하면 그 기본펫 지급하는 방식으로 합니다").
--  위에 안내 두 줄 · 쿠폰 번호를 적는 칸과 「사용」 · 아래에 결과 두 줄(받았다 · 까닭). 번호는 서버가 본다(server/lune/modules/cash.luau의 CashServer.coupon —
--  쿠폰의 목록은 서버에만 있다). 받은 펫 · 탈것은 가방의 「캐시」 탭에 들어온다(꺼내 둔 펫이 없으면 바로 꺼낸다 · 고른 탈것이 없으면 그것을 고른다 — 산 것과 같다).
--  치수 · 글은 공방 js/lune/design/ui.js의 UILAYOUT.coupon. 화면 오른쪽의 옆 판(ui/windows.luau).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local lune = ReplicatedStorage.shared.lune
local Layout = require(lune.ui.layout)
local Format = require(lune.ui.format)
local UI = require(lune.data["ui.generated"])
local RIDE = require(lune.data["ride.generated"])
local Items = require(lune.sim.items) -- 쿠폰의 물건 이름(2026-12-16 S785 — 윤슬 조각)
local Ui = require(script.Parent.ui)

local C = Ui.COLOR
local S = UI.layout.coupon
local W = S.words

local CouponWindow = {}
CouponWindow.LAYOUT = S

function CouponWindow.size(): (number, number)
	return S.w, S.noteY + S.noteH
end

-- 펫 · 탈것의 이름(ride.generated의 pets · mounts — 상점에서 팔지 않는 것도 든다 · 쿠폰 탈것 「떠도는 책」 2026-10-21)
local function petName(id: string?): string
	for _, list in { RIDE.pets, RIDE.mounts } do
		for _, q in list do
			if q.id == id then
				return q.name
			end
		end
	end
	return id or ""
end
CouponWindow.petName = petName

function CouponWindow.build(body: Frame, ctx, w: number, _h: number)
	local _ = Layout
	Ui.text(body, W.guide, 0, 0, w, { lines = 2, color = C.dim })
	local field = Ui.field(body, 0, S.fieldY, w - S.btnW - 6, S.fieldH, W.placeholder)
	field.Name = "CouponInput"
	local note = Ui.text(body, "", 0, S.noteY, w, { lines = 2 })
	local busy = false
	local use
	local function say(text: string, color: Color3)
		note:set(text)
		note:color(color)
	end
	local function send()
		if busy then
			return
		end
		local text = field.Text
		if string.gsub(text, "[ \t\r\n]", "") == "" then
			say(W.empty, C.dim)
			return
		end
		busy = true
		use:setEnabled(false)
		say(W.busy, C.dim)
		task.spawn(function()
			local ok, res = false, nil
			if ctx.coupon then
				ok, res = ctx.coupon(text)
			end
			busy = false
			use:setEnabled(true)
			if ok and typeof(res) == "table" and res.ok and res.link then -- 계정 확인 번호(2026-12-29 S899)
				field.Text = ""
				say(W.linked, C.accent)
			elseif ok and typeof(res) == "table" and res.ask and typeof(res.why) == "string" then -- 한 번 더 묻는다(적은 글은 그대로 둔다)
				say(res.why, C.gold or C.text)
			elseif ok and typeof(res) == "table" and res.ok then
				field.Text = ""
				-- 하나만 주는 쿠폰 = 「이름」을 받았습니다 · 여럿을 주는 쿠폰(탈것 + 이름표 · 말풍선 · 칭호 · 물건 — 2026-12-16 S782 · S785 10만 기념) = 「첫 이름」 외 n개
				--  물건을 가방이 가득 차 보관함에 넣었으면 = 「…」 외 n개 — 가방이 가득 차 「물건」은(는) 상점의 「보관함」에(gotManyBox)
				local goods = if typeof(res.goods) == "table" then res.goods else {}
				local extra = (if res.ntag then 1 else 0) + (if res.bubble then 1 else 0) + (if res.title then 1 else 0) + #goods
				local first = res.pet or res.mount
				local boxed = nil
				for _, g in goods do
					if typeof(g) == "table" and g.box and not boxed then
						local def = Items.goods(g.id)
						boxed = if def then def.name else tostring(g.id)
					end
				end
				if first and extra > 0 and boxed and W.gotManyBox then
					say(Format.fill(W.gotManyBox, { name = petName(first), n = extra, item = boxed }), C.accent)
				elseif first and extra > 0 and W.gotMany then
					say(Format.fill(W.gotMany, { name = petName(first), n = extra }), C.accent)
				else
					say(Format.fill(W.got, { name = petName(first) }), C.accent)
				end
				if ctx.couponGot then
					ctx.couponGot(res) -- 가진 펫 · 탈것을 다시 읽는다(가방의 캐시 탭 · 폰의 단추 배치 목록)
				end
			else
				say(if typeof(res) == "table" and typeof(res.why) == "string" then res.why else W.fail, C.red)
			end
		end)
	end
	use = Ui.button(body, W.use, w - S.btnW, S.fieldY, S.btnW, send, { main = true, h = S.fieldH })
	use.frame.Name = "Do_coupon"
	field.FocusLost:Connect(function(enter: boolean)
		if enter then
			send()
		end
	end)
	local view = {}
	function view.refresh(_me) end
	-- (시험용) 적고 누른 것처럼
	function view.try(text: string)
		field.Text = text
		send()
	end
	view.note = note
	return view
end

return CouponWindow
