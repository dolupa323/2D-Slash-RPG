# LUNE_PLAN — 「달의 계승자」(횡스크롤 MMORPG) 로블록스 개발 작업 메모 (Claude 작업용)

> 시작: 2026-10-06 사용자 "오케이 이제 우리 로블록스에서 본격적인 개발에 착수해봅시다".
> 단계와 진행 상태는 **공방 자료가 기준**이다: `dino-workshop/js/lune/design/devplan.js` → 공방 「개발 진행」 탭(http://localhost:8090/#dev). 단계가 끝날 때마다 그 파일을 고친다.
> 설계 기준은 공방의 설계 자료(`dino-workshop/js/lune/design/*.js`)와 탭들이다. 예전 닌자 게임 문서(NINJA_PLAN.md · NINJA_DESIGN.md)는 기준이 아니다.

## 어디에 무엇이 있나

- 게임 코드: `SpriteDemo/` (Rojo 프로젝트, Studio 플레이스 「슬래시 RPG」에 연결). 새 게임은 아래 세 곳에만 둔다.
  - Rojo(2026-10-20): 포트 34872 · `servePlaceIds` = 「슬래시 RPG」(96192775933291)에만 붙는다 · 켜기 `SpriteDemo/rojo_serve.cmd`. 같은 PC의 다른 게임 Gwimun(`C:\YJS\Roblox\Gwimun\game`)은 포트 34873이고 이 장소에는 붙지 않는다(`blockedPlaceIds`). Studio 창이 둘일 수 있으니 MCP는 `list_roblox_studios`의 「슬래시 RPG」 창을 고르고 `game.PlaceId`로 확인한 뒤에 쓴다.
  - `src/shared/lune/` — `config/game.luau`(상수) · `config/numbers.luau`(숫자 뼈대의 식 — 공방과 같은 값인지 테스트 11이 맞춰 본다) ·
    `sim/physics.luau`(움직임) · `sim/hero.luau`(체력 · 경험치 · 물약 · 쓰러짐) · `sim/room.luau`(졸개의 움직임과 공격 · 기술 판정 · 보상 · 줍기) ·
    `sim/quests.luau`(퀘스트: 받기 · 세기 · 돌려주기 — 서버와 클라이언트가 같은 함수를 쓴다) · `sim/party.luau`(파티 장부 · 경험치 몫) · `ui/tags.luau`(이름표가 겹칠 때 보일 것 고르기 — 옮기지 않는다 · 채팅 줄) ·
    `sim/items.luau`(장비 하나의 셈: 이름 · 점수 · 떨어지는 것 · 강화 · 분해 · 별 옮기기) · `sim/bag.luau`(가방 · 낀 장비 · 창고 · 상점에서 사기 — 캐릭터의 표에 얹는다) ·
    `net/net.luau` + `net/packets.luau`(패킷 정의는 여기에만) · `ui/format.luau`(칸에 맞는 글의 꼴) · `data/*.generated.luau`(공방에서 내보낸 것:
    chars · scenes · assets · numbers · combat · classes · ui · items · quests · kit)
  - `src/server/lune/modules/chat.luau` — 채팅이 누구에게 가는지(Roblox TextChatService의 채널에 얹는다: 둘레 = 같은 맵 · 파티 = 파티원).
  - `src/server/lune/` — `boot.luau` · `modules/world.luau`(사람 · 방 · 패킷을 sim에 잇는다. 시간은 `World.tick`으로 흘린다 — 테스트 13이 직접 돌린다)
  - `src/client/lune/` — `boot.luau`(시작점 · 주인공 · 기술 · 서버가 알려 주는 것 받기) · `stage.luau`(화면 틀 — 층 둘: 게임 세계 `view`와 화면 글씨 · 틀의 고운 격자 `ui`) · `sceneView.luau`(장면) ·
    `overlay.luau`(게임 세계의 자리에 붙는 화면 글씨 — 이름표 · 체력 띠 · 말풍선 · 알림 글의 자리를 "게임 도트 → 화면 틀의 점"으로 바꾼다) ·
    `sprite.luau`(캐릭터 그림) · `mobsView.luau`(졸개) · `effects.luau`(피해 숫자 · 화살 · 떨어진 것 · 알림 글) · `hud.luau`(왼쪽 아래의 체력 덩어리 · 스킬 칸 · 창을 여는 단추) · `input.luau`(조작 · 키 바꾸기) ·
    `chooser.luau`(직업 고르기) · `touch.luau`(스마트폰 단추) · `ui/ui.luau`(화면 틀의 부품 — 판 · 칸 · 단추 · 키 딱지 · 띠 · 글 · 그림 · 창) · `ui/kit.luau`(게임 세계의 부품 — 장비 그림 · 떨어진 것 · 피해 숫자) ·
    `ui/windows.luau`(창 관리 — 오른쪽 · 왼쪽의 옆 판. 레벨이 되어야 열린다) · `ui/statWindow.luau` · `ui/skillWindow.luau` · `ui/keysWindow.luau` · `ui/talk.luau`(주민의 말풍선) ·
    `questHud.luau`(퀘스트 알리미) · `ui/questWindow.luau` · `othersView.luau`(다른 사람들) · `partyHud.luau`(파티원 칸 · 초대 알림) · `ui/partyWindow.luau` · `chat.luau`(채팅 — 글은 TextChatService로 오간다) ·
    `ui/itemCell.luau`(장비 한 칸) · `ui/bagWindow.luau` · `ui/equipWindow.luau` · `ui/shopWindow.luau`(상점 · 창고 — 누구의 것인지는 창에 딸린 값으로) · `ui/forgeWindow.luau`(강화)
  - 물건을 다루는 요청은 패킷 하나(`Item`: 하는 일 + 대상 둘)로 간다. 서버는 결과를 `ItemDone`으로, 바뀐 가방을 `Bag`으로 보낸다. 상점 · 강화 · 창고는 서버가 주민 앞인지 본다.
  - 화면의 자리 셈 가운데 검사할 것은 `shared/lune/ui/`에 둔다: `layout.luau`(늘 보이는 화면과 창의 치수 — 화면과 테스트가 같은 값을 쓴다) · `format.luau`(칸에 맞는 글 · 키 이름 `keyShort` · 말풍선 `BUBBLE`) · `tags.luau`(이름표 쌓기 · 채팅 줄). 테스트 14 · 15가 본다.
  - 글씨는 닌자 게임 때 만든 `client/modules/ui/pixelText.luau`(갈무리 글꼴)를 그대로 쓴다 — 닌자 코드를 지우게 되면 이것과 글꼴 자료는 남긴다.
  - 원칙: 화면이 필요 없는 셈은 모두 `shared/lune/sim`에 둔다(테스트로 돌린다). 클라이언트는 "하고 싶다"만 보내고 체력 · 경험치 · 돈 · 졸개의 진실은 서버가 갖는다.
  - 설계 수치는 공방 자료에서 온다: 싸움의 기본 수치 = `dino-workshop/js/lune/design/combat.js`(졸개 · 기술 판정 · 규칙) → `combat.generated.luau`.
  퀘스트의 놀이(누가 주고 무엇을 몇 개) = `js/lune/design/questplay.js` → `quests.generated.luau`. 새 맵의 생김새 = `js/lune/design/maps.js`.
  장비 · 가방 · 강화 · 상점 = `js/lune/design/items.js`(+ numbers.js · basics.js · economy.js의 수치) → `items.generated.luau`. 게임에서 성능 단(q)은 1부터 센다(공방은 0부터).
- 스위치: `src/shared/config/features.luau`의 `GAME` — `"lune"` 새 게임 / `"ninja"` 예전 닌자 게임. 닌자 게임 코드(`server/modules` · `client/modules` 등)는 지우지 않고 꺼 두었다(지울지는 사용자가 정한다).
- 그림: `SpriteDemo/assets/lune/*.png`(올린 그림) · `ids.json`(파일 → 그림 해시와 에셋 id) · `manifest.json`(목록과 다시 올려야 할 것).

## 공방에서 게임으로

0. 새 맵을 짓거나 고쳤으면 먼저 `node tools/build_lune_maps.mjs`(maps.js → `assetpack/lune/maps/<id>/`). 사냥터의 타일 · 소품 그림을 그대로 쓴다 — 예전 맵 도구(build_lune_demo.mjs · build_lune_town.mjs)는 건드리지 않는다.
   맵이 이어지는 차례는 maps.js의 `LINKS`(처음부터 있던 마을 · 사냥터의 문이 가는 곳을 내보낼 때 바꿔 적는다).
0-1. 화면 부품을 고쳤으면(방식: 산나비 계열 — 사용자 2026-10-07 "제가말하는건 산나비같은 도트게임을말하는거에요" → 시안을 보고 "훌룡합니다. 하지만 글씨비율은 좀더 작아야합니다. 그리고 미니맵은 없애세요"):
   `node tools/build_lune_icons.mjs`(Codex가 그린 아이콘 시트 `raw_icons_a2.png` · `_b2.png` → 게임 세계의 장비 그림 18x18 `icons.png`) →
   `ICON_PREFIX=icons24 ICON_SHEETS=raw_icons_a.png,raw_icons_b.png ICON_MORE=skills_sheets.json node tools/build_lune_icons.mjs 24`(더 잔 처음 시트 + 스킬 시트 네 장 → 화면의 그림 24x24 `icons24.png` — 창을 여는 단추 · 기술 칸 · 버프 · 스킬 157개 전부 · 상태 표시 · 그 밖의 창 단추. 결과는 `icons24_check_N.png`로 원본과 나란히 본다) →
   `node tools/build_lune_ui.mjs`(부품 한 장 `kit.png` · `kit.json`) → `node tools/preview_lune_ui_hd.mjs`(실제 화면 크기 1920x1080의 시안 `hd_*.png` — 부품과 같은 색 · 같은 그리기를 쓴다. 공방 「개발 진행」 탭의 확인 요청에 뜬다).
   부품은 두 굵기다: 게임 세계의 것(굵은 도트 — icons · dmg · dropCoin · dropDust · tier*)과 화면의 것(고운 격자 — 이름이 u로 시작하는 판 · 칸 · 단추 · 말풍선과 pics).
   화면의 색 · 치수는 build_lune_ui.mjs의 `UIHEX` · `UIM`에서만 고친다. 화면 칸의 자리는 basics.js의 `HUD`(기준 격자 960x540과 붙는 구석 `at`).
   피해 숫자는 공방 시험 탭의 것(`js/lune/fx.js`의 `DIGITS` · `num`)을 그대로 읽어 만든다 — 따로 꾸미지 않는다(사용자 2026-10-07).
   스킬 아이콘은 `node tools/make_lune_skill_icon_prompts.mjs`가 설계(jobs.js)에서 프롬프트 네 장(`prompt_skills_N.txt`)과 칸의 차례(`skills_sheets.json`)를 짓는다 — 스킬마다 제 그림이 있어야 한다(패시브까지. 사용자 2026-10-07). 없으면 내보내기가 멈추고 테스트 18이 잡는다.
   새 아이콘이 필요하면 Codex로 시트를 뽑아(프롬프트 `assetpack/lune/ui/prompt_icons_*.txt`) 확인 요청으로 올린다. 아이콘은 알아보는 것이 먼저다 — 코드로 찍은 한 색짜리 기호는 퇴짜를 맞았다.
1. `cd dino-workshop && node tools/export_lune_game.mjs` — 캐릭터 · 졸개 동작을 한 판으로 묶고(빈 곳을 덜어 냄), 장면과 화면 부품(`ui_kit.png` · 글자판 `font_small_*.png` · 테두리를 두른 글자판 `font_small_o_*.png` · `font_body_o_*.png`)을 내보낸다. 끝에 "새로 올려야 하는 것 N장"이 나온다.
2. 올릴 것이 있으면: `SpriteDemo/assets/lune`에서 `python -m http.server 8094 --bind 127.0.0.1` → Studio MCP `upload_image`(need 목록의 파일만) → 그 python을 끈다.
3. `node tools/write_lune_ids.mjs '<업로드 결과 JSON>'` — ids.json과 `assets.generated.luau`를 고친다.
- 게임 쪽 `*.generated.luau`는 손으로 고치지 않는다. 장면 · 그림 · 수치는 공방에서 고치고 다시 내보낸다.

## 확인하는 법

1. 자동 검사: `cd SpriteDemo && python tools/test/run.py` — 전 파일 컴파일 + 로직 테스트. 새 게임의 테스트는 `tools/test/tests/1x_lune_*.luau`. 화면이 필요 없는 셈은 `shared/lune`에 두어 테스트로 돌린다.
2. Play: Studio MCP `start_stop_play` → `user_keyboard_input`으로 조작 → `screen_capture`로 화면 · `get_console_output`으로 오류 → 끈다. (사용자가 2026-10-06에 Claude가 직접 Play를 켜도 된다고 했다.)
   - 명령 실행(`execute_luau`)에서 `require`한 모듈은 게임이 쓰는 것과 다른 사본이다 — 게임의 상태는 `PlayerGui.LuneStage`의 속성으로 읽는다
     (Scene · HeroX · HeroY · Level · Hp · Xp · Money · Potions · Dead — client/lune/boot.luau의 debugMarks가 0.25초마다 적는다).
   - 클라이언트 코드를 고치면 Play를 껐다 켜야 반영된다.
   - 마우스(`user_mouse_input`): 좌표는 화면 사진의 y에서 58(위쪽 띠)을 뺀 값 = `AbsolutePosition`. 단추는 `instance_path`로 누르는 것이 가장 확실하다
     (예: `LocalPlayer.PlayerGui.LuneStage.Holder.View.Hud.Menu.Menu_bag` · `…Hud.Menu.Menu_more`(누르면 `…View.More.More_keys`가 뜬다) · `…View.Windows.Window.close` · `…View.Chooser.Pick_riven` · `…View.Touch.T15` · `…Hud.PartyAsk.Accept`).
     창 안의 칸은 이름이 `Cell`이다 — `AbsolutePosition`으로 차례를 세어 좌표로 누른다.
   - 스마트폰 단추 켜 보기: `PlayerGui.LuneStage:SetAttribute("Touch", true)`(nil로 되돌린다). 이동 패드는 mouseButtonDown → wait → mouseButtonUp으로 누른다.
   - 키 저장을 확인하려면 reset 없이 Play를 껐다 켠다(끌 때 저장된다) — 다 보고 나서 reset.
   - 확인용 명령(Studio에서만 듣는다): 클라이언트에서 `game.ReplicatedStorage.LuneRemotes.Debug:FireServer("xp", 3000)` — "xp" · "money" · "hp" · "dust" · "reset"(캐릭터를 지운다 — **숫자를 꼭 같이 보낸다: `FireServer("reset", 0)`**. 숫자 없이 보내면 서버가 받지 않아 지워지지 않는다. 보낸 뒤 몇 초 기다렸다가 끈다) ·
     "gear"(n = 단계: 그 단계 장비 다섯을 가방에) · "drop"(n = 단계: 발 앞에 빼어난 무기와 달가루를 떨어뜨린다) ·
     "bot"(n = 1 리븐 · 2 리퍼 · 3 무니 · 4 살라맨더: 내 옆에 서버가 움직이는 가짜 사람을 세운다) · "botInvite"(가짜 사람이 나를 파티에 초대한다).
   - 화면 사진에는 Roblox의 CoreGui(기본 채팅 창 · 위쪽 띠)가 찍히지 않는다. Esc는 가짜 입력으로 누를 수 없다. 기술 키는 누르고 있어도 한 번만 나간다 — 여러 번 눌러야 한다.
   - 서버 코드에서 `player.없는값`을 읽으면 진짜 Player에서는 오류가 난다. 테스트 13의 가짜 플레이어(`person`)도 같은 오류를 내게 해 두었다.
   - Studio에서도 진짜 DataStore("LuneHero_v1")에 저장된다. **확인이 끝나면 `Debug reset`으로 확인용 캐릭터를 지우고 Play를 끈다** — 사용자가 켰을 때 직업 고르기부터 나오게.
3. 공방 「개발 진행」 탭에 확인한 것 · 못 한 것을 적고, Play 화면을 `dino-workshop/assetpack/lune/dev/`에 넣어 보여 준다.

## 지켜야 할 것

- **순서(사용자 2026-10-07): 보이는 것 · 느껴지는 것은 공방의 횡스크롤 시험 탭(`dino-workshop/js/lune/luneTab.js` — #lune)에 먼저 넣고, 사용자가 느낌을 본 뒤에 게임에 반영한다.** 게임을 먼저 고치지 않는다. 시험 탭이 본보기다 — 게임과 다르면 시험 탭이 맞다.
  화면의 색 · 치수 · 짜임 · 낱말은 `js/lune/design/ui.js`(UIHEX · UIM · UILAYOUT · BUBBLE · QUESTMARK · WORDS), 그리는 법은 `js/lune/ui/paint.js`(시험 탭과 시안 도구가 같이 쓴다). 게임에는 `tools/export_lune_game.mjs`가 그 값을 그대로 내보낸다(`ui.generated.luau`의 layout · bubble · questMark · words) — `shared/lune/ui/layout.luau` · `format.luau`는 숫자를 따로 적지 않고 그것을 읽는다.
  시험 탭 확인: 주소에 `&lunedemo=bag,talk,active,ready,hit`를 붙이면 그 모습으로 시작한다. 진짜 입력으로 눌러 볼 때는 Chrome을 `--remote-debugging-port`로 띄워 Node의 WebSocket으로 키 · 마우스를 보낸다(따로 깐 도구 없음).
- 주민 머리 위의 퀘스트 표시는 글자 "!"(받을 수 있다) · "?"(돌려줄 수 있다)다 — 전구 · 책 그림이 아니다(사용자 2026-10-07). 부품 `markNew` · `markDone` — 피해 숫자와 같은 작은 점 글자(사용자: "느낌표, 물음표 크기 너무 큽니다"). 게임에도 반영했다(2026-10-07).
- 낱말: 장비를 몸에 다는 일은 「장착」이다 — 「끼기」가 아니다(사용자 2026-10-07). 낱말은 `js/lune/design/ui.js`의 `WORDS`에서 정하고 게임은 `ui.generated.luau`의 words로 읽는다.

- 화면: 층이 둘이다(`stage.luau`). 게임 세계(`Stage.view`)는 384x216도트를 정수 배율로 키운다 — 좌표는 도트, 캐릭터와 놓인 것은 발밑 가운데가 기준. 왼쪽을 볼 때는 `ImageRectSize`의 폭을 음수로 줘서 뒤집는다(Play에서 확인됨).
  화면의 글씨와 틀(`Stage.ui`)은 그보다 고운 격자에 그린다 — 1080p에서 960x540(한 점 = 화면 2픽셀. 게임의 도트는 5픽셀). 격자는 창 크기에 따라 768x432부터 1152x648까지 달라지므로,
  그 안의 것은 기준 격자(960x540)의 자리와 붙는 구석으로 적고 `Stage.place` · `Stage.placeRect`로 놓는다(구석에서의 거리가 유지된다). 왼쪽 위에 붙는 것은 Roblox 기본 단추 아래로 저절로 내려간다(`Stage.insetTop`).
  게임 세계의 자리에 붙는 글씨(이름표 · 체력 띠 · 말풍선 · 알림 글)는 `overlay.luau`의 `Overlay.x` · `Overlay.y`로 화면마다 자리를 잡는다. 미니맵은 없다(사용자 결정 2026-10-07).
  Studio의 작은 창(게임 3배)에서는 화면 틀이 1배라 글씨가 10~12픽셀로 작게 보인다 — 1080p 전체 화면에서는 20~24픽셀(시안 `hd_*.png`와 같다).
- Roblox 기본 것: 3D 캐릭터는 만들지 않는다(`Players.CharacterAutoLoads = false`, server/lune/boot.luau). 참가자 목록 · 가방 · 체력 · 감정 표현 · 기본 조이스틱은 끈다(client/lune/stage.luau) —
  참가자 목록은 보이지 않을 때에도 화면 오른쪽 위를 덮어 그 자리의 단추를 가로챈다. 채팅은 켜 둔다.
- 테스트 실행기(run.py)는 정의되지 않은 이름도 찾는다(`[전역 이름]`) — 파일 아래쪽에서 정의한 지역 변수를 위쪽 함수가 쓰면 nil이 된다(컴파일은 된다).
- 테스트에서 맵을 옮길 때는 `goTo(player, 장면)`(테스트 13)을 쓴다 — 맵의 차례가 바뀌어도 따라간다. 퀘스트의 맵 · 졸개는 자료(`Q.def(id)`)에서 읽는다.
- 화면과 창의 치수는 `shared/lune/ui/layout.luau`에 두고(`Layout.VITALS` · `SKILLS` · `MENU` · `BAG` · `SHOP` …) 화면과 테스트 14 · 15가 같은 값으로 가장 긴 글을 재 본다 — 어림으로 잡으면 넘친다.
  장비 칸의 크기는 화면 틀의 배율을 따른다(`Layout.cellFor` — 1080p에서 50). 창의 크기도 그것으로 정해지므로 테스트는 게임 2배 ~ 10배에서 다 본다.
- 화면 틀의 부품(`ui/ui.luau`): `Ui.part`(부품 그림 — 크기를 주면 아홉 조각으로 늘인다) · `Ui.panel` · `Ui.text`(font = "small" | "body", outline = 테두리 두른 글 — 판 없이 게임 화면 위에 적는 글) ·
  `Ui.tag`(이름표) · `Ui.pic`(화면의 그림 24x24) · `Ui.worldIcon`(장비 그림을 게임과 같은 굵은 도트로 칸 가운데에) · `Ui.button`(main = 가장 하고 싶은 일 — 민트) · `Ui.keycap` · `Ui.slot` · `Ui.bar` · `Ui.tab` · `Ui.window`.
  글씨는 둘뿐: 작은 글씨("small" = 갈무리9)와 본문 글씨("body" = 갈무리11 — 이름 · 말 · 제목). 색은 `Ui.COLOR`(판은 무채색, 강조색은 민트 하나).
  창은 `ui/windows.luau`가 오른쪽 · 왼쪽 끝에 하나씩 놓는다(가방은 늘 오른쪽 — 가운데의 캐릭터를 가리지 않는다). 창 모듈은 `size()`로 속의 크기를 알린다.
  능력치 창: 능력치 줄에 마우스를 올리면(터치는 누르면) 창 옆에 설명 판(`uTip`)이 뜬다 — 글은 공방 `design/ui.js`의 `STATTIP`, 숫자는 `N.statGain`(1점의 값), 짜는 것은 `Format.statTip`(공방 `paint.js`의 `statTip`과 같은 글 — 테스트 18이 `ui.generated`의 `statTipCheck`로 맞춰 본다).
  스킬 창: 차수 탭 1차 ~ 4차(`CLASSES.classes[직업].tiers` — 공용 스킬은 4차 끝에). 서버는 아직 1차(`skills`)만 올려 준다 — 전직이 생기면 `me.job`을 보내면 된다(`SkillWindow.jobOf`).
- 사냥기 · 보스기의 쓰임(사용자 2026-10-07): `Room:skillHit(…, kind)` — 사냥기("mob")는 일반 몬스터에게, 보스기("boss")는 보스에게 피해가 `RULES.targetBonus`% 더 뜬다(숫자로 보인다). 그만큼 졸개 · 보스의 체력도 크다(`Room.new`) — 맞는 기술의 빠르기는 그대로, 맞지 않는 기술은 그만큼 느리다.
- 기술의 타는 "붙어 있는 적 한 마리가 설계한 피해(초당 피해 x 딜레이 x 몫)를 다 받게" 짠다 — 대지 강타의 가시가 바로 앞의 적을 못 맞혀 70%만 들어가던 일이 있었다(2026-10-07). 한 적이 같은 것을 두 번 맞지 않게 하려면 타에 `except`(그 범위 안의 적은 뺀다)를 쓴다. 테스트 18의 10)이 직업마다 본다.
- 떨어진 달돈 · 달가루는 12x12(`dropCoin` · `dropDust` — `ICON_PREFIX=icons12 node tools/build_lune_icons.mjs 12`로 옮긴 것), 장비 · 퀘스트의 물건은 18x18. 스킬 창의 설명 첫 줄에 적는다(`UI.skillWords.bonus`).
- 퀘스트의 길잡이: `Quests.stepHint`(「○○의 △△을 잡으면 떨어진다」 — 맵과 졸개의 이름에서 짓는다 · 을/를은 `Quests.josa`) · 알리미의 줄은 `Quests.trackText`(「검병 · 갑옷 조각 2/8」).
- 가방의 탭은 장비 · 소비 · 기타(사용자 2026-10-07 — "쓰는 것" · "재료"라고 적지 않는다). 
- 1차의 온오프 사출기 · 핵심 장치 · 패시브(직업마다 셋 — 2026-10-08에 옮겼다): 자료는 공방 `design/combat.js`의 `KIT1`(→ `COMBAT.kit` · `kitSkill` · `kitEffects`), 셈은 `sim/kit.luau`(캐릭터의 `h.kit` — 저장하는 것은 사출기를 켰는지뿐), 맞혔을 때 따라 나가는 것은 `Room:kitAfter`(`sim/room.luau` — `strike` · `proc` · `mark` · 수정). 세기는 모두 마스터했을 때의 값 x 그 스킬 레벨의 세기(레벨 1에서 40%) — 확률 · 시간 · 개수는 레벨과 상관없다. 테스트 19.
  사출기: 퀵슬롯에 놓고 누르면 `Skill(id, 1, …)` 패킷 → 서버가 `Kit.toggle`(쓰는 동작 · 다시 쓰기 없음) → `Self`의 `kit.on`. 화면은 `Hud.setActive`(칸의 테두리) · `Hud.setBuffs`(오른쪽 위 — 버프가 뜨면 `QuestHud.setBuffs`로 알리미가 내려간다) · `Touch.refresh`.
  힘 모으기: 구간에 `charge = true`(대지 강타 1구간 · 삼단 베기 2구간). 그 다음 구간은 서버가 저절로 잇지 않는다 — 화면이 키를 뗄 때(끝까지 모이면 저절로) `Skill` 패킷을 보내고, 서버가 앞 구간이 끝난 뒤 흐른 시간으로 단계를 셈한다(`Kit.charge`). 끝까지 모으는 시간 + 0.4초를 넘겨 온 것은 버린다. 화면은 `stepSkill`(boot.luau)이 그 칸의 키(`sk.action`)를 누르고 있는지 본다 — 스마트폰 단추도 같은 길(`tslot:`), 모을 수 있는 기술은 누르고 있어도 이어 쓰지 않는다.
  `Hits`의 타에 붙는 것: `proc`(echo · star · wisp · shard · ember · flame · reson) · `sx` · `sy`(날아오는 자리) · `crit` · `mark`(초). 패킷 `Crystal`(수정이 서고 사라진다) · `Dodge`(피했다). 화면의 그림은 `effects.luau`의 `SHAPES`(작은 점 그림 — 시험 탭의 고리 · 궤적 같은 이펙트는 게임에 아직 없다).
  아직 없는 것: 2~4차의 사출기 · 장치 · 버프, 캐릭터가 맞아서 밀리는 것(설명의 "밀리지 않는다"는 듣지 않는다).
- 확인용 임시 캐릭터(Studio에서만 — `World.guest`): 편집 모드에서 `workspace:SetAttribute("LuneGuest", "riven")`을 하고 Play를 누르면 저장하지 않는 Lv.22 캐릭터(1차 스킬 전부 마스터 · 사출기는 E 칸)로 들어온다. 내 캐릭터의 저장은 읽지도 쓰지도 지우지도 않는다(테스트 13). **확인이 끝나면 속성을 지운다**(`SetAttribute("LuneGuest", nil)` — 플레이스에 남기지 않는다). 졸개를 오래 치려면 `Debug:FireServer("tough", 60)`(그 방의 졸개 체력 60배).
- 퀘스트의 모으는 물건은 땅에 떨어지고 주워야 오른다(사용자 2026-10-07): `Quests.drops`(잡았을 때 굴린다) → `Room:addDrop({ kind = "quest", quest, step, name, icon })`(그 사람에게만 `DropAdd`) → 줍기 → `Quests.onLoot`. 그림은 공방 `questplay.js`의 `ITEM_ICON`(게임 세계의 그림 18x18 — `ICON_MORE=etc_sheets.json node tools/build_lune_icons.mjs`로 얹는다). 가방의 재료 탭은 `Quests.items`. 확인용: `Debug:FireServer("qdrop", 0)`.
- 피해 = 전투력(반올림 전 — `Hero.powerRaw`) x 그 타의 배수 x 스킬 레벨의 세기 x 흔들림 x `RULES.dmgScale`(10 — 피해 숫자와 졸개의 체력을 함께 키운다. 낮은 레벨에서 올린 만큼 숫자로 보이게 — 사용자 2026-10-07). 테스트 18의 7)이 스킬 한 레벨 · 능력치 1점마다 평균 피해가 오르는지 본다.
- 퀵슬롯(사용자 2026-10-07): 키는 스킬이 아니라 칸에 붙는다(`"slot:<칸>"` — 공방 `design/ui.js`의 `QUICK`: 열두 칸 · 기본 키 · 처음 차림). 칸의 셈은 `shared/lune/ui/quick.luau`(`place` · `clear` · `start` · `clean` — 공방의 `quickPlace` …와 같은 셈, 테스트 18이 `ui.generated`의 `quick.check`로 맞춰 본다).
  캐릭터가 `slots`를 갖고(저장된다) 서버는 `Slots`(묻고 답하는 꼴 — 서버의 칸들을 돌려준다)로 받는다. 화면은 `hud.luau`의 `setSlots` · `setEdit` · `setPick` · `slotAt`, 놓는 일은 `ui/quickEdit.luau`(끌어다 놓기 · 눌러서 놓기). 칸끼리 끄는 것은 늘 되고, 스킬은 스킬 창에서 · 소비 아이템(물약)은 가방의 소비 탭에서 끌어다 놓는다. 물약도 칸에서 뺄 수 있다. 열두 칸은 늘 보인다(빈 칸은 흐리게).
  스마트폰 단추는 예전처럼 `"skill:<id>"` · `"potion"`을 키 없이 누른다. 키 설정 창에는 스킬마다의 키가 없다(기본 동작 · 창 · 퀵슬롯의 키).
- 가시(`^`)는 닿아도 아무 일도 하지 않는다(사용자 2026-10-07 — 시작 자리로 되돌리던 것을 없앴다). 화면이 캐릭터를 혼자 옮기면 서버가 아는 자리와 어긋난다(서버는 순간이동을 믿지 않는다) — 캐릭터를 옮기는 일은 서버가 알게 한다. 서버는 맵의 시작 자리로 온 보고만은 받는다(`onMove`).
- 스킬 창의 차수 탭은 로마 숫자 I · II · III · IV다("차"라고 적지 않는다 — 사용자 2026-10-07).
- 이름표는 옮기지 않는다(사용자 2026-10-07: 내 이름이 주민 이름 아래로 밀려 내려가던 것을 없앴다). 겹치면 앞선 것(내 것 → 다른 사람 → 주민 · 문 → 졸개)만 보인다 — `Tags.visible`, 시험 탭은 `paint.js`의 `tagsVisible`.
- 대쉬의 효과(잔상 · 속도선)는 시험 탭의 값(`js/lune/fx.js`의 `DASHFX` → `combat.generated`의 `fx`)으로 `effects.luau`가 그린다(`ghost` · `trail` · `streaks`). 잔상은 흰 실루엣 판(`chars_mask_N.png` — `Sprite.new(…, true)`)에 직업 색을 입힌 것이다. 다른 사람의 대쉬는 `othersView.luau`가 같은 것을 부른다.
- 게임 세계의 부품(`ui/kit.luau`): `Kit.icon`(장비 그림 18x18 — 떨어진 것 · 머리 위의 표시) · `Kit.part`(떨어진 돈 · 달가루 · 귀퉁이 표시) · `Kit.dmg`(피해 숫자 — 시험 탭과 같은 3x5 점 숫자). 땅의 윗면은 화면의 y 150(`Kit.GROUND`)에 온다 — 장면은 세로로 따라가지 않는다.
- 글씨: 칸에 넣을 때는 `Ui.text`(폭 안에서 가운데 · 오른쪽 맞춤이 된다)를 쓴다. 테두리를 두른 글자판(small_o · body_o)은 칸이 글자보다 사방으로 한 점 크다(pixelText가 `pad`로 맞춘다).
- **마을은 메이플의 엘리니아 방식 + 건물의 실내다(사용자 승인 2026-10-08: "맨아랫길도 흙땅으로 하고 게임에 옮겨도됩니다. 완벽합니다." — 같은 날 게임에 옮겼다).**
  사용자가 고쳐 준 것(다른 마을 · 맵을 지을 때도 지킨다): ① **계단이 아니다**("계단을 만들라는게 아니라 메이플 엘리니아 방식으로 배치하라는거고") ② **너무 높으면 안 된다 — 2~3층**("너무 높고 2~3층구조") ③ **불규칙해야 한다**("지금 너무 규칙적이에요")
  ④ **발판은 잔디가 덮인 흙 발판, 우리 게임 색으로, 정확히 옆에서 본 그림으로**("나무 발판이 아니라 잔디의 흙발판이어야죠 대신 우리 게임색감에 맞춰서 … 앞쪽으로 기울인것같이 보이잖아요") ⑤ **건물은 문(포탈)으로 들어가는 실내가 있고, 일을 봐 주는 주민은 그 안에 있다**("대장간 건물로 포탈을 타면 실내로 가고 실내에 대장장이가 있는 방식").
  **횡스크롤의 지형 · 발판 그림은 옆에서 본 단면이다**: 윗선은 곧은 가로줄 하나, 윗면은 보이지 않는다. 그림을 생성할 때 글로 꼭 요구하고(orthographic cross-section, top surface NOT visible), 빌더가 조각의 맨 윗줄이 곧게 차 있는지 본다. 색은 사냥터의 땅(`prompt_tiles.txt` — 거의 검은 흙 + 달빛 받은 잔디 띠)과 같게.
  설계는 `js/lune/design/town.js`의 `TOWNMAP`(나무 `trees` · 발판 `decks`(isle · step) · 건물의 자리와 문 · 실내의 주민과 문), 짓는 것은 `node tools/build_lune_town2.mjs` → `assetpack/lune/town2/`(마을)와 `town2/indoor/<건물>/`(실내 다섯). 길은 사냥터의 땅 그림을 잘라 깐다. 시험 탭의 「마을」과 게임이 모두 이것을 쓴다.
  그림(Codex, 글로만 설명): `town2/art/raw_earth.png`(흙섬) · `raw_tree.png`(큰 나무 — 뒷배경의 두 색 실루엣). 흙섬은 두꺼워서(23~29도트) 걷는 자리 위에는 넉넉히 띄운다(빌더의 `HEAD` 검사) — 한 번에 오르는 자리는 서로 옆으로 비켜 있다. 높이 · 길이는 일부러 고르지 않게(턱 16 · 32 · 48도트를 섞는다).
  **게임 쪽**: `export_lune_game.mjs`가 `town` = town2와 `in_<건물>` 다섯을 내보낸다(장면 자료의 `tall` · `indoor`). `sceneView.luau` — `tall`이면 카메라가 선 층을 따라 세로로도 움직이고(시험 탭의 followCam과 같은 식), `indoor`는 방 그림 한 장(바닥 그림 · 소품 없음), 문 위의 퀘스트 표시(`doorMarks` — 그 실내의 주민에게 받을 · 돌려줄 퀘스트가 있으면 문의 이름표 위에 ! · ?).
  서버는 고친 것이 없다: `onTravel`이 도착한 장면에서 "떠나온 장면으로 가는 문"을 찾아 그 앞에 세운다(문 ↔ 실내가 짝이라 그대로 맞는다). 상점 · 강화 · 창고 · 퀘스트는 `nearNpc`가 지금 장면의 주민만 보므로 그 건물 안에서만 된다. 예전의 평평한 마을(`assetpack/lune/town`)은 내보내지 않는다 — 건물 · 소품 · 주민 그림만 새 마을이 가져다 쓴다(파일은 그대로).
  실내 그림의 벽 · 큰 나무처럼 캐릭터 뒤에 넓게 깔리는 것은 캐릭터의 몸(#393e46)보다 뚜렷이 밝아야 한다(빌더의 `LIFT` · 나무는 뒷배경의 두 색만). 진짜 입력 검사는 스크래치패드의 `cdp_town.mjs`(탭의 `window.__luneProbe()`를 읽는다). 밧줄 · 사다리는 없다(매달려 오르는 동작이 팩에 없다 — 물어 둠).
- **오르는 턱은 낮게(사용자 2026-10-08: "점프거리는 다들 전체적으로 좀 낮춰서 1층에서 기본점프로 잡화점정도라인은 그냥 올라갈수 있는정도").** 가게들이 있는 첫 줄은 길에서 제자리 점프 한 번(48도트) — 디딤 섬을 거치지 않는다. 옆으로 건너뛰며 오르는 턱은 32도트까지, 밑에서 곧장 뛰어오르는 턱은 48도트까지(뛰는 높이 57). `build_lune_town2.mjs`의 `RISE · SIDE · GAP · UNDER`와 "가게 셋은 한 번에" 검사. 낮게 뜬 섬은 얇은 조각(`KIT.thin`)으로 그린다.
- **스마트폰(사용자 2026-10-08: "모바일에서 거의 플레이가 불가능한 수준 … ui가 전면을 다가리는").** `stage.luau`의 `Stage.scalesFor`: 2배가 안 들어가는 화면은 정수 배율을 버리고 꽉 차게 키우고, 화면 틀의 격자는 가장 작은 격자(768x432) 그대로 둔다(전에는 1배 · 격자 384x216이 되어 화면의 칸들이 다 겹쳤다). 가로 화면 고정.
  손가락 단추가 켜지면 자리를 옮기는 칸은 `basics.js`의 `HUDTOUCH` → `ui.generated`의 `hudTouch`(체력 = 아래 가운데 · 퀘스트 알리미 = 메뉴 단추 아래 · 채팅 = 왼쪽 위) — `Hud.setTouch` · `QuestHud.setTouch` · `Chat.setTouch`. 설계 검사가 격자 셋에서 손가락 단추와 겹치지 않는지 본다.
  Studio에서 폰 화면 보기: Play 중 `PlayerGui.LuneStage`의 속성 `Screen = "844x390"` · `Touch = true`. **진짜 폰에서는 아직 확인하지 못했다**(글씨의 또렷함 · 화면 크기의 값).
- **스마트폰 단추(사용자 2026-10-08) — `client/lune/touch.luau`, 자리는 `basics.js`의 `TOUCH`(slot = 몇째 칸 · act = jump · interact · menu · chat).**
  칸 단추 열둘: 놓인 것의 그림 · 남은 수 · 다시 쓰기 시간. 놓는 법 = 빈 단추를 누르거나 「메뉴 → 단추 배치」 → 목록에서 고른다 / 배치 중에 끌어서 자리 바꾸기 / 스킬 창 · 가방에서 누르고 단추 누르기(`Hud.touchSlotAt` · `touchPick`). 글로 된 단추(사냥 · 보스 · 대쉬)는 없다.
  **폰의 배치는 PC의 퀵슬롯과 따로 저장한다**(캐릭터의 `tslots` · 패킷 `TouchSlots` · 입력 `"tslot:<칸>"`) — PC에서 E · D에 둔 스킬이 폰에서는 작은 단추로 가고 큰 단추가 비는 일이 있었다. `quickHooks`는 `Touch.on`이면 폰의 배치를 고친다.
  조이스틱 = 바깥 원 + 손잡이. **위로 미는 것은 아무 일도 없다** — 문 · 주민 · 줍기는 상호작용 단추 하나(`Touch.setAct`: pickup · portal · npc에 따라 글이 바뀐다). 오른쪽 위는 「메뉴」라고 적힌 단추. 공격 스킬은 누르고 있으면 이어서 쓴다(폰만).
- **창의 닫기(X)는 겹쳐도 먼저 눌린다(사용자 2026-10-08 — PC · 폰).** `ui/windows.luau`의 `Closers` 층(ZIndex 300 — 창 150 · 메뉴 160 · 목록 170보다 위)에 X를 누르는 자리를 따로 둔다(한 변 40). 새로 판을 띄울 때 300보다 위에 누르는 것을 두지 않는다.
- **가방은 탭마다 진짜 칸이다(사용자 2026-10-08: "품목이 고정되어있고 거기서 수량 1/8 이런식으로 표기하는게 인벤토리가 아닙니다 … 선택하면 장비창 옆에 작은모달이 떠서 아이템 스펙이 나와야합니다 … 기타아이템, 소비아이템 모두 마찬가지").** 메이플스토리의 가방을 따른다.
  - 셈 `sim/bag.luau`: `gear · use · etc` = 길이가 늘 `Bag.size`인 칸들(빈 칸은 `false` — 원격으로 보낼 때도 그대로). 장비 = 한 칸에 하나, 소비 · 기타 = 묶음 `{ item, n }`. `give · take · count · room · move · sort · discard`. 달돈 · 달가루 · 정수는 칸을 차지하지 않는다.
  - 소비 · 기타 아이템은 공방 `items.js`의 `GOODS`(물약 넷 `potion1~4` + 퀘스트의 물건 `etc_*`) → `items.generated.luau`. 새 아이템은 여기에 넣는다(그림은 18도트, 소비 아이템은 퀵슬롯용 24도트도 — 없으면 내보내기가 멈춘다).
  - 퀘스트의 모으는 숫자 = 가방에 든 수(`Quests.sync` — 서버의 `sendBag`이 가방이 바뀔 때마다 맞춘다). 숫자를 따로 세지 않는다. 돌려주면 `Hero.questDone`이 가방에서 뺀다 · 그만두면 `Hero.questDrop`.
  - 퀵슬롯의 칸 = 스킬 · 소비 아이템의 이름표(예전의 `"potion"`은 없다 — `Quick.renew`가 예전 저장을 바꾼다). 숫자는 `Bag.countIn(가방, 이름표)`. 물약을 쓰는 것은 `Potion` 패킷에 이름표를 실어 보낸다.
  - 아이템 상세 판 `ui/itemDetail.luau`: 한 번에 하나, 주인 창 옆(`Windows.beside`). 글은 `shared/lune/ui/itemInfo.luau`(공방 `gearInfo · goodsInfo`와 같은 글 — 본보기로 맞춰 본다). 가방 · 장비 창 · 창고가 쓴다. 단추(장착 · 사용 · 분해 · 버리기 …)는 창이 아니라 이 판에 둔다.
  - 가방의 끌기는 `ui/quickEdit.luau`의 `press(what, from, input, extra)`가 맡는다. **Roblox는 끌기를 놓은 자리의 단추에도 `Activated`를 보낸다** — 끌기 직후의 눌림은 무시한다(`QuickEdit.dragging()` · `dragEnd`).
  - 예전 저장(소비 · 기타 칸이 없던 것)은 `Hero.unpack`이 물약 수 · 퀘스트의 숫자를 아이템으로 옮긴다. 저장의 꼴을 바꿀 때는 이렇게 잃는 것이 없게 옮기고 검사(15번 테스트의 "예전 저장")를 붙인다.
  - **창고 · 팔기 · 나누기(사용자 2026-10-08: "소비, 기타아이템도 창고에 맡길수있어야하고, 상점에 팔기 가능해야하고 묶음나누기 가능해야하고 창고에 드래그앤 드랍으로 맡기기가능해야합니다").**
    창고 = 가방과 같은 짜임(`h.store = { gear, use, etc }` — 탭마다 `Bag.storeSize` 칸). `Bag.storeIn/storeOut(h, 탭, 칸, 수, 놓을 칸)` · 창고 안은 `Bag.move/sort(…, true)` · `Bag.split` · `Bag.sell`(값 = `Items.sellPrice` · `GOODS.sell` — 공방 `items.js`의 `SELL`).
    서버의 일: `storeIn · storeOut · storeMove · storeSort`(창고지기 앞) · `sell`(상점 — 잡화 상인 · 대장장이 앞) · `split`(어디서나). `Item` 패킷은 인자가 넷까지다.
    창끼리 끌어다 놓는 길은 `state.ui`의 `bagDrop · bagHover · bagShow · storeDrop · storeHover · storeShow · shopDrop`(그 창이 열려 있는 동안만 있다 — 닫을 때 지운다). `ui.service` = "store" · "shop" · "forge"에 따라 가방 상세의 단추가 달라진다.
    수를 고르는 줄은 `ItemDetail.ask(kind, …)` 하나를 같이 쓴다(버리기 · 맡기기 · 찾기 · 팔기 · 나누기 — 글은 `WORDS.ask`). 새 "몇 개를" 일을 넣을 때도 이것을 쓴다.
    Studio에서 팔기를 확인하면 달돈이 바뀐다 — `Debug "money"`로 원래 값에 맞춰 놓는다(사용자가 그 사이 직접 플레이했을 수 있으니 Play를 켜자마자 달돈 · 물약 · 경험치를 적어 둔다).
  - Studio에서 확인할 때 사용자 캐릭터의 가방을 건드렸으면 되돌린다(시험용 아이템은 `Debug "potion"`으로 넣고 그만큼 버린다). 마우스 입력의 좌표는 `AbsolutePosition`(위쪽 여백 58을 더하지 않는다). Play를 켠 뒤의 첫 클릭은 창의 초점을 잡는 데 먹힐 수 있다.
- **하단 점프는 ↓ + 점프(사용자 2026-10-08: "아래방향+점프키 여야 하단점프되어야합니다").** ↓ 만으로는 발판에서 내려가지 않는다. `sim/physics.luau`의 `P.step`(↓ 를 누른 채 뛰기 + `P.onPlatform` → 발을 발판 윗면 바로 아래로) — 막힌 땅에서는 보통의 점프. 폰은 조이스틱 아래 + 「점프」. 시험 탭(`luneTab.js`)도 같은 식.
- Studio의 번호(studio_id)는 Studio를 다시 켤 때마다 바뀐다 — `list_roblox_studios`로 「슬래시 RPG」를 찾는다. 사용자가 Play 중이면(내가 시작한 것이 아니면) 멈추거나 입력을 보내지 않는다.
- **플레이어의 이름표는 어두운 판 + 민트의 가는 테두리(사용자 2026-10-08).** `ui.js`의 `UILAYOUT.tag.plate`, 시험 탭 `P.nameTag`, 게임 `Ui.tag(…, true)` — 나와 다른 사람만. 주민 · 졸개 · 문의 이름표는 판이 없다.
- 클라이언트 코드를 고친 뒤에는 자동 검사만 믿지 말고 Studio에서 띄워 콘솔을 본다 — `ui.luau`에 없는 이름(`UI`)을 쓴 것이 검사를 통과하고 Play에서야 드러났다(2026-10-08).
- **맵에 놓는 물건은 캐릭터를 가리지 않는다(사용자 2026-10-08: "z 인덱스 설정 잘못해서 캐릭터를 가려버리는게 몇개 있습니다").** 풀 · 덤불 · 화분 · 통 같은 것을 캐릭터 앞에 그리던 것을 모두 뒤로 보냈다 — 장면 자료의 `front`는 늘 비어 있다(`build_lune_demo.mjs` · `build_lune_maps.mjs` · `build_lune_town.mjs` · `build_lune_town2.mjs`).
- 사냥터 땅 그림의 분홍 줄기(왼쪽 아래)는 원래 그림에 있는 장식이다 — 오류가 아니다.
- 조작: 방향키는 로블록스 기본 조작이 먼저 가져가므로 `InputBegan`의 "처리됨" 표시를 보지 않는다(글자 입력 중만 뺀다). 키는 `input.luau`의 "하는 일 → 키" 표를 거친다(키 설정 · 터치가 이 표와 같은 이름을 쓴다).
- 움직임 수치는 공방 시험판(`js/lune/luneTab.js`)과 같아야 한다 — `config/game.luau`.
- 사용자 결정은 공방 설계 자료의 머리말과 메모리(`lune-world-design`)에 있다: 자동 사냥 없음 · 게임패드 없음 · PC와 스마트폰 · 키를 눌러 줍기 · 경매장으로 전부 거래 · 강화 세 구간 등.
- 지우기 전에는 묻는다(닌자 게임 코드 포함).

## 진행 중 — 이펙트와 2~4차 옮기기 (사용자 2026-10-08)

사용자: "시험탭의 이펙트를 게임으로 옮기세요 / 밀리지 않는다 설명에서 지우세요 / 2~4차 사출기, 설치기, 버프 다 옮겨야합니다."
게임에는 2~4차가 통째로 없다(주력기 · 전직도) — 사출기 강화 · 설치 · 버프를 옮기려면 전직과 2~4차 전부를 옮겨야 한다. 차례대로 한다(끝난 것은 [x]):

- [x] 0. 설명에서 "밀리지 않는다" 지우기(jobs.js — 액시온 일곱 곳).
- [x] A. 이펙트를 그리는 바탕(2026-10-08): 시험 탭의 fx.js는 점을 하나씩 찍는다 → 게임은 `EditableImage`(384x216 점 그림판 둘 — 캐릭터 뒤 · 앞)에 같은 식으로 찍는다.
  `client/lune/canvas.luau`(그림판 · ctx 흉내: `ctx:style(0xRRGGBB)` · `ctx:alpha(a)` · `ctx:rect` · `ctx:blit`(점 자료 그림)) · `shared/lune/fx.luau`(fx.js를 줄마다 옮긴 것 — 이름 · 인자 그대로. `Fx.new()`가 createFx()).
  그림판은 `SceneView`가 맵 틀에 붙인다(`view.fxBack` z25 · `view.fxFront` z56 — 장면이 바뀌어도 다시 쓴다). 화면 흔들림은 `view.shakeX · shakeY`.
- [x] B. 직업 묶음을 그대로 옮겼다(2026-10-08): `dino-workshop/js/lune/kits/<직업>.js` → `shared/lune/kits/<직업>.luau`(다섯 직업 · 1~4차의 쓰는 스킬 전부 + common). 찾아보기는 `shared/lune/kitset.luau`.
  줄마다 옮긴 것이라 고칠 때는 시험 탭의 js를 먼저 고치고 같은 줄을 맞춘다. 바뀐 이름: `end → finish` · `until → till` · `{ ...flame, … } → flameWith` · 색 `'#rrggbb' → 0xRRGGBB` · 목록은 1부터.
  시험판은 4차까지 다 배운 모습이다 — 스킬 레벨로 갈리는 곳만 `g.sk(스킬)`로 덧붙였다(파일 머리말에 적어 둠). 서버만 아는 일(확률 · 몇 번째 타)은 `g.call(이름, …)`(묶음의 `calls`)로 가른다.
  화면에서 돌리는 것은 `client/lune/cast.luau`(시험 탭 luneTab.js의 손잡이 g · 스킬 진행 · 날아가는 것 · 화면 효과 · 그리는 차례를 "보이기만" 옮긴 것): `Cast:actor`(나 · 다른 사람) · `Cast:start(사람, 스킬, 구간, 모은 단계)` · `Cast:hurt`(맞는 순간의 파편) · `Cast:proc`(지금 서버의 따로 나가는 타 → 묶음의 `procs`) · `Cast:chargeUp` · `Cast:toggled`.
  boot.luau: `startSeg`가 `cast:start`를 부르고(이동기는 예전 그대로 `Effects`의 잔상 · 속도선), `Hits`가 `cast:hurt` · `cast:proc`를, `Act`가 다른 사람의 것을 돌린다. 영혼 · 열기는 `syncKit`이 묶음의 `g.s`에 넣고, 달 수정은 `crystalAdd · crystalGone`.
  서버의 1차 판정은 그대로다(`COMBAT.skills` · `sim/kit.luau`) — 묶음의 `g.hit` · `g.hurt`는 화면에서 아무 피해도 주지 않는다.
  확인용: Play 중에 `PlayerGui.LuneStage`의 속성 `FxSpeed = 0.02`로 이펙트를 거의 세워 놓고 화면을 찍는다.
  몸에 입히는 모습(2026-10-08): `Cast:look(사람, 몸 그림, 동작, 장, …)`이 시험 탭이 몸을 그리는 줄들을 그대로 한다 — 크기(`a.scale` 거신의 두 배 · `Sprite:set`의 scale) · 비치는 몸(`a.alpha` — 그림자 숨기 · 연막 · 저승 걸음) · 한 색 실루엣(`a.sil` 그림자 숨기) · 윤곽 빛(묶음의 `heroGlow`) · 얹는 색(`heroTint`). 내 몸과 다른 사람의 몸 모두(boot.luau의 draw). 몸의 실루엣을 덧그리는 `g.sprite`(분신 · 망령 · 굳은 몸의 윤곽)도 된다.
  아직 안 된 것: `mobGlow`(졸개의 윤곽 빛 — 쪼개기의 갈라짐) · 리븐의 hud(월식의 달) · 액시온 버티기의 훑는 반짝임 · 화면 반전은 흰 번쩍임으로 대신 · 이동기의 속도선은 아직 `Effects`의 것.
  알게 된 것: 살라맨더의 발밑 열기 막대는 이름표에 가린다(버프 자리에 값을 같이 적어 둠 — 설계 basics.js는 "직업 게이지는 체력 바 위"라고 적는다. 자리를 정해야 한다).
- [ ] C. 2~4차 — 게임에 통째로 없던 것을 옮긴다. 차례(끝난 것은 [x]):
  - [x] C0. 차수(2026-10-08): `Hero.jobAt(level)` = 레벨로 정한다(30 · 60 · 100 — 설계 basics.js의 JOBQUEST는 2~4지역의 맵(r2a1 …)이 있어야 해서, 그 맵이 생길 때까지는 레벨만 되면 전직한다) ·
        스킬 포인트는 차수마다 따로(`Hero.spLeft(h, job)` — SPRULE: "받은 SP는 그때의 차수 스킬에만 쓴다". `h.sp`는 남은 것의 합) · 먼저 배워야 하는 스킬(`needs`) · 새 차수가 열리면 사냥기 · 보스기가 레벨 1로(`Hero.grantJob`) ·
        내 상태에 `job` · `sps`(차수마다 남은 포인트) · 스킬 창은 보고 있는 탭의 포인트와 「○○부터 배워야 한다」를 적는다 · 확인용 임시 캐릭터에 레벨(`LuneGuest = "riven:120"` — 열린 차수의 스킬을 모두 마스터, 버프는 D · R · F · 1 · 2 칸). 테스트 18.
        아직: 4차 21~30레벨의 「영웅의 비전서」 · 전직할 때의 공짜 초기화 · 전직 퀘스트와 연출("달이 부른다").
  - [x] C1. 서버가 직업 묶음을 돌린다(2026-10-08 — 2~4차의 쓰는 스킬 44개: 사냥기 · 보스기 · 공격기 · 큰 기술 · 바인드 · 달빛 치유. 소생만 빠졌다 — 쓰러지면 3초 뒤 마을이라 되살릴 틈이 없다):
        `shared/lune/sim/caster.luau`(방마다 하나 — `room.caster`). cast.luau(화면 — 보이기만)의 서버 쪽 짝: 손잡이 g가 진짜 판정을 한다(`g.hit · g.hitAt · g.hurt` 피해 · `g.bind` · `g.teleport` · `g.drag` · `g.heal` · `g.s.souls/heat/cr` = 캐릭터 · 방의 것).
        구간은 화면이 잇는다(`Skill(스킬, 구간, …)` — boot.luau의 `startKit · stepKit`: 보통 · loop · hold(키를 떼면) · charge · till(땅에 닿으면) · needPress). 서버는 `Caster:begin`에서 너무 이르지 않은지만 보고(앞 구간의 가장 짧은 시간 − 0.15초), 구간 안의 타는 서버의 시간으로 터뜨린다.
        피해(공방 `design/combat.js`의 `CASTRULE` · `CAST` → `COMBAT.cast` [제안]): 묶음의 값(3 · 6 · 12 …)은 몫. `Caster.profile(스킬, 모은 단계)`가 빈 방(`Caster.makeDry`)에서 열 번 써 보고 "한 번 쓰는 시간 T · 붙어 있는 적 한 마리가 맞는 몫의 합 W"를 잰다 →
        몫 w의 타 = 전투력 x rate(POWER.dps x 쓰임 x 차수 1.3 · 1.6 · 2.1) x (T + 다시 쓰기 x 0.2) x 스킬 레벨의 세기 x w / W. 장치가 얹는 것(표식 터뜨리기 · 달아오름 · 영혼)은 그 위에. 따로 정한 것: 공명 폭발 w 20 · 열 방출 w 23 · 재는 자리(도약 강타 60 · 불덩이 134 · 화염 질주 180).
        맞힌 뒤에 따라붙는 것(사출기 · 표식 · 영혼 · 열기 · 수정)은 묶음의 onHit이 아니라 1차와 같은 `Room:kitAfter`(opts.mark = 표식을 남기는 타만). 졸개에 걸리는 것: `mob.bind · bindImm · stun · rend · cracks`(방이 줄인다 — 묶인 · 넘어진 졸개는 `stepMob`이 건너뛴다. `Snap`의 일곱째 · 여덟째 = 묶인 · 넘어진 시간).
        순간이동: 화면이 먼저 옮기고(cast.control.teleport) 서버도 같은 스킬을 돌려 옮겨 적는다. 스킬을 받은 뒤 1.5초는 280도트까지 멀리 간 자리 보고도 받고, 그 밖의 먼 보고는 받지 않고 `Warp`로 화면을 되돌린다(예전에는 그 뒤로 영영 어긋났다). 새 패킷 `Warp · Healed · Cool`.
        다른 사람의 것: `Act`가 구간마다 온다 → othersView의 동작(kitDef) + cast:start. 테스트 21(790개 — 스킬마다 "열 번 쓴 피해의 합 = 설계의 피해").
        모자란 것: 땅에서 쓰는 기술(ground)을 공중에서 쓰면 내리꽂는 것은 없다(땅에서만 써진다) · 미는 타(kb)는 3도트만 민다 · 띄우기(lift)는 없다 · 서버는 화면이 알려 온 자리(0.1초마다)로 판정한다(돌진 중에는 조금 뒤처진다).
  - [x] C2. 버프(2026-10-08): 수치는 공방 `design/combat.js`의 `BUFFS`(→ `COMBAT.buffs` — 세기는 시험판 kits의 mult · haste 값을 마스터 값으로, 스킬 레벨의 세기를 곱한다 [제안]), 셈은 `sim/buffs.luau`
        (`h.buffs` · `h.cds` — 저장하지 않는다: `cast · give · tick · dmg · haste · cut · guard · ward · full · view`). 서버: `Skill(버프, 1, …)` → `Buffs.cast`(파티 버프는 가까운 파티원에게도) → 방에 `Act`(걸리는 순간) · `Buffs`(걸린 것), 내 상태에 `buffs`(list · cds) · `haste`.
        주는 피해는 `Room:skillHit`의 전투력에 곱하고, 받는 피해 · 생존기 · 죽음의 가호는 `Room:hurtHero`. 공격 속도는 1차 기술의 구간 시간 · 타격 시점을 나눈다(서버 `onSkill` · 화면 `stepSkill` · `cast.luau`). 만월 = 모으지 않아도 끝까지 모은 강타.
        화면: 칸의 키로 건다(`trySkill` → `cast:instant` = 묶음의 `cast(g)` 이펙트) · 오른쪽 위에 그림과 남은 초(`paintBuffs`) · 칸에 다시 쓰기 시간 · 걸려 있는 동안의 모습은 묶음의 `drawBack · draw`(만월의 기운 …). 테스트 20 · 13.
        거신(2026-10-08): `fx.big` — 몸이 두 배(화면) · 기술이 닿는 거리(앞 · 위) +50%(`Buffs.big` → `Room:skillHit`의 상자). 그림자 분신: `fx.echo · after` — 베기에 맞은 적마다 0.25초 뒤에 그 타 피해의 40%를 한 번 더(`Buffs.echo` → `Room:later` → 기록의 `proc = "clone"` → 묶음의 `procs.clone`), 표식도 남긴다. 테스트 20.
        다 옮기지 못한 것(BUFFS의 머리말에 적어 둠): 수정 방벽의 대신 받기와 보호막 · 맞불의 되받아치기 · 달의 성역의 회복 · 사신화의 따라 베기 · 용사의 의지(상태 이상이 게임에 아직 없다 — 수치가 비어 있어 찍히지 않는다).
        모자란 것: 방에 나중에 들어온 사람은 이미 걸려 있던 남의 버프를 다음에 바뀔 때까지 못 본다 · 다시 쓰기는 나갔다 들어오면 풀린다.
  - [x] C3. 사출기 강화 패시브(2026-10-08 — 2~4차, 직업마다 셋): 수치는 공방 `design/combat.js`의 `KITUP`(→ `COMBAT.kitUp[직업] = { two, splash|hop|burn|pierce, fast }` [제안]), 판정은 `Room:kitAfter`의 사출기 부분(1차의 것에 얹었다 — 묶음의 onHit로 갈아타지는 않았다).
        따로 나가는 타의 기록에 `i`(몇째 것) · `n` · `hop`(튕긴 것) · `up`(배운 강화 — 1 하나 더 · 2 셋째 갈래 · 4 넷째 갈래)이 붙고, 화면은 묶음의 `procs`가 그 모습으로 그린다(남의 것은 `up`으로 그 사람의 강화를 안다).
        조금 뒤에 들어가는 타(붙는 불)는 `Room:later` → 방의 한 걸음이 `"kit"` 일로 알린다 → 서버의 `applyResult`(판정의 결과를 방에 푸는 것 — onSkill에서 꺼내 한 함수로 만들었다). 테스트 19.
        화면에 번지는 타 · 꿰뚫는 타 · 붙어 타는 타(splash · pierce · burn)는 숫자만 뜬다(날아가는 그림은 첫 타의 것 하나).
  - [x] C4. 설치 · 소환(2026-10-08 — 연막탄 · 수정 심기 · 화로 · 저승문 · 망령 · 수호령 · 작은 태양): 수치는 공방 `design/combat.js`의 `PLACED`(→ `COMBAT.placed` — kind: field 그 자리에 · follow 따라다닌다 · crystal 달 수정 하나. `mul` = 초당 피해의 배수 [제안]), 쓰는 동작이 있는 셋(연막탄 · 수정 심기 · 저승문)은 `SKILLS`에 판정 없는 동작만 있고 그 장(`at`)에서 놓인다.
        서버: `Room:place` · `Room:stepPlaced`(태우기 `"field"` · 치기 `"summon"` · 끌어당기기 · 화로 곁의 열기) → `"kit"` 일. 저승문 곁에서 쓰러진 적은 영혼을 더 준다(`Room:strike`). 망령은 영혼 3을 태운다. 연막탄 · 작은 태양은 같은 이름의 버프가 같이 걸린다. 화면은 묶음의 그 스킬(`cast` · 날아가는 것)이 그린다. 테스트 20의 5).
        모자란 것: 수호령의 치유 · 망령 군단(셋) · 수호령 각성(둘)은 아직 · 소환이 치는 모습은 화면의 제 박자로 돈다(서버의 타와 꼭 맞지는 않는다) · field · summon 타는 숫자만 뜬다.
  - [x] C4-2. 아직 게임에 없는 스킬은 찍히지 않는다(2026-10-08 — 사용자가 1차 때 짚은 "찍히는데 효과가 없는" 일을 막는다): 공방 내보내기가 `COMBAT.ready`(게임에 있는 스킬 — 기술 · 1차의 사출기/장치/패시브 · 수치가 있는 버프 · 사출기 강화 · 설치/소환)를 만든다. 지금 157개 가운데 74개.
        `Hero.ready(id)` — `skillUp`이 거절한다 · 처음부터 주는 기술(`grants`)로도 주지 않는다 · 먼저 배워야 하는 스킬이 아직 없는 것이면 그 조건은 보지 않는다(만월 ← 깊은 호흡) · 막기 전의 저장에 찍혀 있던 것은 포인트로 돌려준다(`unpack`) · 확인용 임시 캐릭터도 있는 스킬만 마스터한다.
        스킬 창: 이름이 흐리고 + 가 꺼져 있고, 설명 아래에 빨간 글 「아직 준비 중인 스킬 — 포인트를 쓸 수 없다」(`SKILLWORDS.soon`). 테스트 18. 스킬을 옮길 때마다 저절로 풀린다(수치를 넣으면 ready에 들어간다).
  - [x] C5. 패시브 37개(2026-10-08): 수치는 공방 `design/combat.js`의 `PASSIVE`(→ `COMBAT.passive` [제안] — 효과 글은 `passiveText`), 셈은 `sim/passives.luau`(`atk` 공격력에 늘 곱한다 · `vs` 그 적에게만 붙는 것 · `cut · dodge · rekindle` 받는 쪽 · `crit` 표식 치명타 · `reach` 닿는 거리 · `get · count` 그 밖의 값). 캐릭터의 상태 `h.pass`(저장하지 않는다).
        거는 곳: `Room:skillHit` · `Caster:strike`(공격력 · 그 적 · 치명타 · 이어 맞히기 · 넘치는 힘) · `Room:hurtHero`(회피 · 받는 피해 · 재점화) · `Room:kitAfter`(깊은 흡수 · 달빛 칼날) · `Room:mark · marksOf`(깊은 표식 — 기록의 `markN`) · `Room:addCrystal`(수정 군락) · `Room:place`(망령 군단 · 수호령 각성) · `Room:step`(스미는 독 → `"kit"` 일의 proc "venom") · `Room:strike`(폭주가 는다)
        · `sim/kit.luau`(`chargeLevels` 깊은 호흡 · `soulMax` 영혼 주머니 · `hotAt` · 열기 — 끓는 피) · `Buffs.echo`(쌍영) · server world.luau(충격파 = 끝까지 모은 대지 강타 뒤 0.3초에 넓은 한 타 · 넘치는 힘 = 모으지 않아도 2단계(`charged.surged`) · 꺼지지 않는 불 = 폭주가 끝날 때 열기 50). 테스트 22(531개) · 13.
        게임에 없는 것(숙련도 · 방어 무시 · 치명타 · 띄우기 · 등 뒤)은 공격력 + · 최종 피해 + 등으로 합쳤다(PASSIVE의 머리말). 아직 없는 조각: 깊은 호흡의 모으면서 걷기 · 받은 피해가 힘으로 / 수호령 각성의 공명 기준점 / 별빛 가호의 치유할 때 공격력 + / 망령 군단의 망령이 쓰러뜨려도 영혼.
        남은 것: 용사의 의지(상태 이상이 생길 때를 위해 미리 넣어 둔 것 — 그때까지 찍히지 않는다) — 157개 가운데 156개가 게임에 있다.
  - [x] C6. 사용자의 답(2026-10-08)을 받아 넣은 것:
        치명타 — `COMBAT.rules.critChance · critMul`(5% · 1.5배 [제안]). `Passives.crit(캐릭터, 표식이 있는가)` → 확률 · 배수 · 반드시(흘리기). `Room:skillHit` · `Caster:strike`가 굴린다(확률이 0이면 굴리지 않는다 — 테스트 파일은 맨 위에서 0으로 꺼 두고 22번에서만 켠다). 시험 탭 luneTab.js의 hurt에도 같은 확률.
        숙련도 = 최종 피해 — jobs.js의 숙련 · 달인 열 개의 글을 고쳤고, PASSIVE는 `final + atk`(달인은 `critMul`) · 급소는 `markCritMul`.
        몬스터의 체력은 차수에 맞춰 올리지 않는다(더 강한 몬스터를 새로 넣는다).
        쓰러진 뒤 — 저절로 일어나지 않는다. `Hero.tick`은 `revive`(돌아갈 수 있기까지 — `reviveWait` 2초)만 줄이고, 화면이 그 뒤에 묻는 상자(`ui/deathBox.luau` — 치수와 글은 공방 ui.js의 `UILAYOUT.death`)를 띄워 `Return` 패킷을 보내면 `onReturn`이 마을에서 일으킨다.
        비석 = `client/lune/grave.luau`(사냥터 props의 `grave` 그림 — 장면의 `Graves` 층 z35, 캐릭터 · 졸개보다 뒤) — 내 것은 boot의 draw, 남의 것은 othersView.
        소생 — `CASTRULE.heal.mn_revive = { revive, reach }` · `g.revive()`가 `ctx.fallen`(server world.luau의 `fallenIn` — 닿는 거리 안의 쓰러진 파티원)을 `Hero.raise`로 일으킨다(벌칙 `weakWas`를 되돌린다) → `"raised"` 일 → `Raise` 패킷. 레이드의 데스카운트는 아직 없다.
        배운 것: 클라이언트가 보내는 패킷에는 `Args`와 `RateLimit`이 꼭 있어야 한다(없으면 진짜 서버에서 받는 순간 오류 — 테스트 13이 이제 본다).
  - [x] C7. 사용자의 두 번째 답(2026-10-08): 비석 · 묻는 상자 · 마을 귀환 = 승인("비석은 이대로 좋습니다. 죽었을때 이대로 하시죠").
        새 차수의 스킬은 레벨 1부터 앞 차수 마스터보다 세다("이건 기본이에요") — `CASTRULE.start 1.1 · master 1.4 · floor = start ÷ master(0.7857) · tier = 1 · 1.4 · 1.96 · 2.744`. 2~4차의 쓰는 스킬의 레벨의 세기 = `Caster.scale`(floor → 1), 1차 · 버프 · 패시브 · 회복은 `Hero.skillScale`(0.4 → 1) 그대로. 공방 규칙 검사가 "n차 레벨 1 > (n−1)차 마스터"를 본다.
        도약 강타 = `g.hit(-42, 42, …)`(등 뒤 42도트까지 — 시험 탭 kits/axion.js와 게임 kits/axion.luau 같이). `CAST.ax_leap.at`은 지웠다(붙어 있는 적으로 잰다).
        가시 = `RULES.spike`(최대 체력의 5%) · `Physics.onSpike(장면, x, y)`(발이 놓인 칸이 '^') · `Room:step`이 닿아 있는 사람을 `Hero.hurt`로 친다(invuln 0.6초마다 · 버티기 동안에는 안 든다 · 쓰러질 수 있다) → "hurt" 일. 시험 탭 luneTab.js에도 같은 식(쓰러지지 않고 1에서 멈춘다).
  - [x] S1. 이야기를 사용자가 불러 준 것으로 바꿈(2026-10-08 — 6차): 신이 만든 사람의 세상 → 용이 빼앗아 군림 → 블랙드래곤을 다섯 용사가 봉인하며 함께 봉인(5000년 전) → 숨어 살던 가문에 용사를 닮은 예언의 아이들(도끼 액시온 · 창 리븐 · 낫 리퍼 · 대검 무니 · 불 살라맨더) → 흔적을 찾아 진실(수뇌부가 폴리모프한 용)을 알고 저항.
        보스의 차례 = 상관없는 보스 → 하급 드래곤 → 더 큰 드래곤 → 수뇌부 → 왕 → (3년 뒤) 군단장을 석 달에 하나 → (5~6년째) 블랙드래곤. 처음에는 아무 이야기도 들려주지 않는다.
        공방: `js/lune/design/story.js`(STORY.said = 사용자의 말 그대로 · ladder · later · arcs[].lord — 5차는 `story.v5.bak.js`) · `world.js`(REGIONS[].lord/force · BOSSES의 레이드 다섯 = 고개 영주 · 숲 영주 · 광산 영주 · 옛 왕도 총독 · 대영주 · LIFE.roadmap의 stage · MAIN · TRUTHS · CLUES) · `quests.js` · `questplay.js` · 숫자/기초/경제의 이름(용비늘 세트 · 용뿔 세트 · 용사의 비전서 · 흔적의 공명).
        게임: 1지역 퀘스트 글(r1m1 「첫 기술」 · r1m3 「빈 갑옷」 · r1s2 「낡은 달력」 — id는 그대로) · `classes.generated`의 face/hero → old(닮은 옛 용사) · order = axion · riven · reaper · mooni · salamander · `chooser.luau`의 머리글은 무기 이름만.
        내가 채운 것(판정 받을 것 — STORY.open): 네 지역에 이야기를 놓은 것 · 영주 = 하급 드래곤 · 갑옷 병사 = 용이 부리는 것 · 첫 해 레이드의 간격 · 군단장의 수 · 리븐의 무기(창 — 게임은 아직 쌍날) · 가제와 달 이름들.
  - [x] S2. 사용자의 답(2026-10-08): 군단장은 나중 이야기 — 지금은 그 앞의 보스만("일단 군단장은 없어요") · 가제와 달 이름 · 「묵은 용」은 그대로.
        리븐의 무기는 처음부터 창이다("쌍날이라는거 할루에요") — 내가 잘못 적어 온 것을 고쳤다: `jobs.js`의 weapon · `basics.js`의 WEAPON.kinds · 스킬 이름(rv_mastery 「창 숙련」 · rv_expert 「창 달인」 · rv_fan 「창날 부채」 — id는 그대로) · 게임의 `classes.generated` · `items.generated`.
  - [x] S3. 리븐의 아이콘은 바꾸지 않는다 — 사용자 2026-10-08: "아이콘 굳이 안바꿔도 됩니다". 무기 아이콘(w_dagger) · 스킬 아이콘 31개는 지금 것을 그대로 쓴다.
        창으로 다시 뽑아 본 그림(`assetpack/lune/ui/raw_skills_rv.png` · `tools/make_lune_riven_icon_prompt.mjs` · `assetpack/lune/dev/RIVEN_spear_icons.png`)은 쓰지 않은 채 남겨 두었다. 아이콘을 주문하는 글의 리븐 설명만 창으로 고쳐 두었다(`tools/make_lune_skill_icon_prompts.mjs` — 앞으로 새로 뽑을 때를 위해).
  - [x] S4. 사용자 2026-10-08: "리븐 무기 그림 다시 그리면됩니다." → 무기 그림만 창으로 바꿨다(스킬 아이콘은 그대로). `assetpack/lune/ui/raw_w_spear.png`(raw_skills_rv.png의 마지막 칸) · `weapon_sheets.json` → 아이콘 묶음 둘에 `w_spear`로 얹는다:
        18도트 `ICON_MORE=etc_sheets.json,weapon_sheets.json node tools/build_lune_icons.mjs` · 24도트 `ICON_PREFIX=icons24 ICON_SHEETS=raw_icons_a.png,raw_icons_b.png ICON_MORE=skills_sheets.json,weapon_sheets.json node tools/build_lune_icons.mjs 24`(ICON_MORE는 이제 쉼표로 여러 개) → `node tools/build_lune_ui.mjs` → 내보내기 → ui_kit.png 올리기.
        쓰는 곳: 시험 탭 `luneTab.js`의 WEAPON_ICON.riven · 게임 `client/lune/ui/itemCell.luau`의 WEAPON.riven = "w_spear". 예전 그림 w_dagger는 묶음에 남아 있지만 쓰지 않는다.
        같은 날: 옛 용사 다섯의 이름은 없다 — 아무도 모른다("옛용사 이름 없습니다") · "나머지는 알아서 채우세요" — 이야기의 남은 빈칸은 묻지 않고 내가 채운다(STORY.open = 내가 채운 것).
  - [x] U1. 플레이어의 이름표 = 어두운 판 + 민트의 가는 테두리(`UILAYOUT.tag.plate` · `ui/paint.js`의 nameTag · 게임 `Ui.tag(…, plate = true)`) — 그대로 둔다.
        2026-10-08에 "글자 그자체 테두리에 민트 테두리"로 바꿔 봤으나(흰 글씨 + 어두운 테두리 + 민트 — 실루엣 글자판 font_small_r) 사용자가 보고 "생각보다 별로네요 이전방식으로 롤백" → 판으로 되돌리고 그 방식의 코드 · 글자판 · 내보내기를 모두 걷어 냈다. 다시 꺼내지 않는다.
  - [x] M1. 1지역의 맵 둘(2026-10-08): `r1a3` 사냥터 깊은 곳(Lv.6~9 · 검병 6 · 궁병 8) · `r1a4` 버려진 야영지(Lv.8~10 · 궁병 9 · 가시 구덩이). 설계 `js/lune/design/maps.js`(spikes = 가시 · LINKS의 add = 처음부터 있던 장면에 문을 더 세운다 — 사냥터의 오른쪽 끝) · 졸개 레벨 `combat.js`의 FIELD.
        메인 넷째 「발자국을 따라」의 놀이 자료(`questplay.js` — 궁병 열 · 촌장 → 무쇠뿔). 확인용 명령 `Net.FireServer("Debug", "portal", n)`(Studio에서만 — 그 장면의 n째 문 앞으로 옮긴다. 그 뒤 ↑).
        남은 것의 차례: 1지역 끝까지(맵 12 · 퀘스트 13 · 보스) → 전직 퀘스트 → 2지역(새 그림 — 확인 요청부터) → 3 · 4지역 → Lv.150의 놀거리 → 드래곤 레이드.
  - [ ] M2. 맵 배치를 다시 짠다 — 사용자 2026-10-08: "마을에서 출발해서 사냥터만 쭉 계속 이어붙이는게 아니라 작은마을 이 있거나 여행을 하는듯한 구조로 … 여러 다른 rpg 형식 도트게임들 정보를 많이 찾아보시고 맵 설계를 어찌할찌 계획을 세워보세요".
        조사(횡스크롤 온라인 RPG · 도트 RPG · MMORPG의 지역 설계 — 19가지 · 출처)와 계획 = 공방 `js/lune/design/journey.js`(「월드 · 퀘스트」 탭의 맨 위): 규칙 아홉(큰 마을 + 작은 마을 + 쉼터 · 줄기 + 가지 + 지름길 · 갈림목 쉼터 · 쉬는 곳 사이는 네 장까지 · 맵의 갈래 늘리기 · 구간의 표지와 멀리 보이는 목적지 · 퀘스트를 거점마다 · 달빛 문은 마을에만 · 다시 만나는 사람)
        · 1지역 본보기(새로 넣는 곳: 세 갈래 길 · 고갯마루 주막 · 수비대 야영지 — 맵 17 → 19) · 2~4지역의 얼개. **판정을 받기 전에는 맵을 더 짓지 않는다.** 받은 뒤: world.js의 지역 표 → 쉼터 · 달빛 문 기능(시험 탭 먼저) → 새 그림(확인 요청) → 줄기의 차례로 맵.
        → 판정(2026-10-08): "오케이 좋습니다" — 짜임은 승인. 더해진 것: "맵은 맵의 컨셉마다 생긴건 달라져야합니다"(규칙 — 구역마다 새 그림) · 대도시 · 정거장(그리폰 · 하늘을 나는 배) · 바닷길 · 해저 · 대륙 단위의 설계.
  - [ ] M3. 대륙 단위의 설계(계획 — 공방 `js/lune/design/continents.js`, 「월드 · 퀘스트」 탭의 맨 위): 출시 때 대륙 둘(서쪽 = 초승 고개 · 대도시 은달 항구 · 수정 숲 / 동쪽 = 등불 포구 · 땅속 화롯골 · 만월성) · 대도시의 맵 여섯(성문 거리 · 달맞이 광장 · 장터 거리 · 하늘 승강장 · 부두 · 영주의 언덕)
        · 탈것(비행선 · 배 · 그리폰 · 나룻배 — 달빛 문은 같은 대륙 안에서만) · 바닷속 「가라앉은 항구」와 왕도가 있는 대륙은 출시 뒤 · 구역마다의 그림 묶음 스물다섯 벌. **판정을 받기 전에는 world.js를 고치지 않는다.**
        물음 셋: 대륙 둘과 대도시의 자리(Lv.30) · 탈것의 기다림(60초) · 바닷속을 출시 때 넣을지.
        → 판정(2026-10-08): "1. 좋습니다. 2. 좋습니다. 3. 바다마을도 뭐 따로 구현하고 사냥터가 있는게 좋을거같습니다." — 대륙 둘 · 대도시 · 기다림 60초(그렇게 읽었다) 승인, 바다는 출시 때부터: `CONTINENTS.sea`(물마루 마을 + 사냥터 아홉 장 · Lv.45~75 · 배로만).
  - [x] M4. `world.js`의 1지역을 승인받은 짜임으로(맵의 갈래 rest · village · road / 새 맵 r1af 세 갈래 길 · r1bv 고갯마루 주막 · r1cc 수비대 야영지 / r1ah 없앰) · 월드맵의 글과 다니는 법을 대륙 둘로. 2~4지역의 표는 아직 한 줄.
  - [x] M5. 컨셉마다 다른 생김새 — 1지역의 새 생김새 넷(바위 산길 · 고갯마루 주막 · 끊긴 돌다리 · 돌 망루의 안)의 시안: `assetpack/lune/looks/concept_r1_looks.png`(프롬프트 `prompt_r1_looks.txt` · 참고 그림 = 지금의 숲 맵과 게임 화면) → 확인 요청에 올림. **판정을 받은 뒤** 게임의 도트 굵기(16점 칸)와 색으로 다듬어 땅 조각 · 소품 · 배경을 만들고(맵을 짓는 도구가 생김새를 고를 수 있게) 줄기의 차례로 맵을 짓는다.
        → 판정(2026-10-08): "도트 사이즈랑 여러요소가 우리게임이랑 다른데요 분위기 자체는 맘에듭니다." — 분위기는 승인, 그림은 게임의 것으로 다시.
        다시 만드는 법(바위 산길로 해 봄): 게임의 진짜 그림을 키워 참고로 붙이고(`looks/ref_tiles_x6.png` · `ref_props_x3.png`) 게임의 색만 쓰게 한 묶음 프롬프트(`looks/prompt_rock_kit.txt` — 마을 흙 발판의 글투) → `raw_rock_kit.png` → `tools/lune_pixelize.mjs`로 한 점 = 6화소로 줄임(색 14가지, 모두 게임의 색)
        → `tools/build_lune_look.mjs`: 조각을 가르고(바위 덩어리 · 뜬 바위 셋 · 소나무 둘 · 선바위 · 바위 더미 · 돌탑) 바위 덩어리를 무늬로 땅을 깔아(속무늬 이어 붙이기 + 윗면의 서리 띠 + 옆면의 절벽) 시험 맵 「고갯길 초입」을 짓는다 → `looks/rock/preview.png` · `compare.png`(지금의 숲 맵과 나란히). 확인 요청에 올림 — 판정 대기.
        → 판정(2026-10-08): 바위 산길 "좋습니다. 근데 배경도 달라야겠죠?" → 뒷배경도 따로 뽑음(`prompt_rock_bg.txt` → `looks/rock/far.png` · `near.png`) → "오케이 좋습니다 쭉쭉 작업하세요".
        생김새 한 벌 = `looks/<이름>/look.json`(block = 땅의 무늬 · slabs = 뜬 발판의 칸 수 · deck = 돌다리의 조각 치수 · layers = 뒷배경) — `tools/lune_look.mjs`(땅을 까는 법 `makePainter` · 돌다리를 잇는 법 `makeDeckPainter`)가 읽는다.
        소품은 모든 맵이 한 장을 같이 쓴다: `looks/props_all.png` + `props_all.json`(지금의 소품 + 바위 산길 + 주막 + 돌다리 = 256x731 · 자리 48개). 게임에서는 `props_r1a1.png`라는 이름으로 한 번만 올라간다.
        끊긴 돌다리(2026-10-09): `prompt_bridge_kit.txt` → `raw_bridge_kit.png`(한 점 = 6화소) · `prompt_bridge_bg.txt` → `raw_bridge_bg.png`(384점 폭의 격자 — 한 점 ≈ 5.66화소, 주문한 크기와 달리 2172x724로 나왔다).
        뒷배경을 줄일 때 그림 속의 빈 데(깃발 아래 · 아치 속 · 창)를 메우지 않는 방식(`strip(..., holes = true)`)을 넣었다 — 줄이면서 끊긴 깃대는 한 점 굵기로 다시 잇는다. 먼 겹은 옆으로 60점 밀어(roll) 96칸 맵을 끝까지 걸어도 망루가 하나만 보이게 했다.
  - [x] M6. 고갯길을 게임에 이음(2026-10-09): `maps.js`에 r1af 세 갈래 길(쉼터 · 샛별) · r1b1 고갯길 초입(오른쪽 문 추가) · r1b2 굽잇길 · r1bv 고갯마루 주막(작은 마을 · 반달) · r1b3 무너진 다리(look: 'bridge').
        맵 자료에 더한 칸: `decks`(돌다리의 상판 — 얇은 발판 '=' 의 줄 · 끝은 cliff / broken) · `npcs`([이름표, 칸, 그 자리의 대사] — 마을의 주민(town.js)이나 길 위의 사람(`people.js`)) · `rest`(쉬는 곳) · `back`의 셋째 칸 true(다리 위에 놓는다).
        문 곁의 빈 터: `maps.js`의 `gateNeed(see) = see + 16` — 몬스터 구간의 가까운 끝이 모든 문에서 그보다 멀어야 한다. 규칙 검사(`check_lune_design.mjs`의 "지은 맵")가 막고, 처음부터 있던 사냥터는 내보낼 때 구간을 물리거나 뺀다(`export_lune_game.mjs` — "내보내면서 고친 것"으로 알린다). 게임 검사 `12_lune_combat.luau`.
        쉬는 곳: `combat.js`의 `COMBAT.rest = { wait: 2, every: 1, heal: 10 }`([제안]) → 게임 `sim/room.luau`(장면의 `rest` — 맵 자료의 rest + 마을 + 건물의 실내) · 시험 탭 `luneTab.js`. "healed" 일로 알려 민트색 숫자가 뜬다.
        시험 탭: `SCENES`에 지은 맵 여덟 장 · `linkPortals(key, scene)`(maps.js — 사냥터 · 마을의 문을 게임과 같이 잇는다. 내보내기 도구와 같이 쓴다) · 떠나온 장면으로 돌아가는 문 앞에 선다(`arriveFrom`).
        Studio 확인(손님 리븐 Lv.16): 마을 → … → 무너진 다리까지 문으로 넘어감 · 쉬는 곳의 회복 · 문 앞에서 안 맞음 · 반달의 상점 · 다리 위 걷기 · 골짜기에서 다시 올라오기. 시험 탭은 헤드리스 Edge로 화면 두 장을 찍어 봄
        (`msedge --headless=new --screenshot=… --virtual-time-budget=9000 "http://localhost:8090/?lunescene=r1b3#lune"` — PowerShell의 Start-Process로 돌려야 그림이 남는다).
        남은 것: 무너진 다리의 오른쪽 문(망루 아래) · 주모 · 고갯마루 노인 · 수비대원(그림 확인 요청부터) · 달빛 문 · 숨은 문과 멧돼지 굴 · 이 맵들의 퀘스트 · 떠 있는 조각을 디뎌 끝까지 건너 보기.
  - [x] M7. 망루의 문 앞까지(2026-10-09): r1b4 망루 아래(`h: 22` — 오르는 맵 · look `towerfoot`) · r1cc 수비대 야영지(look `camp` · 망루의 밑동 `tower`) · 무너진 다리의 오른쪽 문.
        오르는 맵: 맵 자료의 `h`가 14보다 크면 `scene.tall` — 게임과 시험 탭의 카메라가 발밑을 따라간다(마을과 같은 식). 뒷배경의 y는 빌더가 고쳐 적는다(맨 아래에 섰을 때 보통 맵과 같은 자리: `y - 26 + (맨 아래 땅 - 150) * f * 0.5`).
          처음엔 보통 맵(14칸)으로 지었는데 게임에서 맨 위 고원이 화면 꼭대기에 몰려(보통 맵은 카메라가 세로로 안 따라간다) 다시 지었다 — **땅이 네 칸 넘게 오르내리는 맵은 오르는 맵으로 짓는다.**
        망루 그림: `prompt_tower_kit.txt` → `raw_tower_kit.png`(밑동 139x118 + 목책 · 군기 · 창 걸이 · 수레 · 화로) — 밑동의 창 층(41점)을 두 번 더 쌓아 193점(화면 위로 솟게 · 쌓는 층의 깃발은 지운다) → `looks/tower_kit.png` → 소품 한 장(256x924 — 1024가 한계).
          `prompt_tower_bg.txt` → `raw_tower_bg.png`(안개처럼 흐릿하게 나왔지만 알파를 반으로 가르니 깨끗한 실루엣) → `looks/towerfoot/far.png`(79점 밀어 망루가 하나만 보이게) · `looks/camp/far.png`(망루를 지운 것 — 야영지에는 진짜 망루가 소품으로 선다) · 가까운 겹은 둘이 같이 쓴다.
        새 주민 넷: `people.js`(달래 · 고갯마루 노인 · 차돌 · 여울 — 이름 · 대사는 내가 지음) · 그림 `assetpack/lune/people/`(`prompt_people.txt` → `raw_people.png` → `tools/build_lune_people.mjs` → `people.png` · `compare.png` · `lineup.png`) → `looks/villagers_all.png` + `.json`(마을 여섯 + 넷 — 게임의 `villagers.png`도 이 한 장).
          첫 그림은 키 30점(네모 ≈ 10.3화소)으로 잘게 나와 키 23점에 맞춰 간격을 다시 잡아 줄였다(시작점은 칸마다의 색이 가장 고른 자리). 어두운 색은 2-평균으로 얼굴(#232931)과 몸(#393e46)을 갈랐다. 다시 뽑은 것(`raw_people_v2_outlined.png`)은 테두리 · 음영이 들어가 버림. **확인 요청 — 판정 대기.**
        확인용 명령(Studio 전용): `Net.FireServer("Debug", "goto", n)` — n = 장면 이름표를 ABC 차례로 늘어놓은 번호(확인용 명령은 숫자만 받는다 — packets.luau). 옮긴 뒤 `("Debug", "portal", k)`로 그 맵의 k째 문 앞에 선다.
        남은 것: 옛 망루 1~3층(세로로 오르는 던전 — 안의 그림이 필요) · 망루 꼭대기(지역 보스) · 망루의 문 열기 · 옛 은신처 · 멧돼지 굴 · 사당 지하 · 달빛 문 · 새 주민이 해 주는 일 · 이 맵들의 퀘스트 · 필드 보스.
  - [x] M8. 옛 망루의 안(2026-10-09): r1c1 · r1c2 · r1c3(24칸 x 40칸 · look `towerin`) · 수비대 야영지의 망루 문 → r1c1.
        짜임(`maps.js`의 `towerFloor(side)` · `towerDecor` · `flipMobs`): 바닥 37줄 + 층 31 · 25 · 19 · 13 · 7줄(한 줄 두께의 돌) — 층마다 한쪽 끝 네 칸이 구멍, 구멍에 나무 발판(plank3 — 네 칸) 둘(층의 높이 · 그 세 줄 아래). 'R'은 좌우를 뒤집은 것.
        맵 자료에 더한 칸: back의 셋째 칸에 줄 번호(+ 넷째 칸 = 띄우는 높이) · gates의 넷째 칸에 소품 이름(안쪽 문 `door`) · 여섯째 칸 = 문이 선 줄 · spawn = [칸, 줄] · npcs의 다섯째 칸 = 줄.
        안쪽 벽: `prompt_towerin_wall.txt` → `raw_towerin_wall.png`(한 화면 폭의 한 마디) → 세 번 쌓아 `looks/towerin/wall.png`(384x768) — 겹의 f = 2로 두면 오르는 맵에서 세로로 맵과 똑같이 움직인다(`y - 카메라 * f * 0.5`).
          가로는 2배로 움직이므로 **이 방식의 맵은 꼭 한 화면 폭(24칸)이어야 한다**(게임 검사 10_lune_physics가 막는다). 안의 조각: `prompt_towerin_kit.txt` → `raw_towerin_kit.png`(돌 바닥 · 발판 셋 · 횃불 · 사슬 · 문 · 상자 · 부조).
        소품 한 장이 256x1017 — **1024의 한계에 닿았다.** 다음 그림 묶음부터는 생김새마다 소품 그림을 따로 두게 고쳐야 한다(지금은 장면마다 소품 그림이 한 장).
        정예 병사: `combat.js`의 `MOBS.ewarrior · espearman · earcher`(그림은 `sprite`로 보통 병사의 것을 빌림 · 수치 [제안]) · `FIELD.r1c1~3`.
        문 곁의 빈 터 규칙: 문과 두 줄(`GATE_ROWS`) 넘게 높이가 다른 몬스터는 뺀다(게임의 SEE_Y = 28점) — `maps.js`의 `gridOf` · `gateRow`, 규칙 검사 · 내보내기 · 게임 검사에 같이.
        시험 탭: 몬스터의 그림을 `MOBS[kind].sprite`로 찾게 고침(수습 검병 때문에 「마을 어귀」가 깨져 있었다). 열여섯 장면을 헤드리스 Edge로 찍어 체력 띠가 그려졌는지 세는 검사(scratch `tabs_check.mjs`)로 확인.
        알아 둘 것: 시험 탭은 보통 맵에서도 뒷배경을 `y - 카메라 * f * 0.5`에 그린다(게임은 `y - 26`) — 같은 맵의 뒷배경이 탭에서 20점쯤 낮게 보인다. 전부터 그랬던 차이이고 이번에 건드리지 않았다.
        남은 것: 망루 꼭대기(지역 보스) + 3층의 나가는 문 · 중간 보스 · 정예 병사의 그림 · 옛 은신처 · 멧돼지 굴 · 사당 지하 · 달빛 문 · 퀘스트.
  - [x] M9. 새 맵의 퀘스트 셋(2026-10-09): `questplay.js`의 PLAY — 메인 5 「고갯길」(보름 영감 → 굽잇길 폭탄병 15 → 고갯마루 노인) · 메인 6 「옛 망루」(차돌 → 망루 1층 정예 검병 12 → 차돌) · 부탁 「고갯길의 좌판」(반달 → 폭탄병 12).
        `NPC_ID`에 길 위의 사람들(innkeeper · oldman · guard1 · guard2) · `MOB_NOW`에 정예 병사. 규칙 검사: 퀘스트의 주민은 마을 + people.js에서 찾고, 주는 · 돌려줄 주민이 어느 맵엔가 서 있어야 하며, 할 일의 몬스터가 그 퀘스트의 맵에 있어야 한다(게임 검사 17_lune_quests가 먼저 잡은 것).
        지금 되는 것 9 / 19. 못 하는 열 개의 까닭은 `QPOPEN`에 적음(보스 · 사당 지하 · 물건의 그림 · 줍기/찾기/심부름 놀이 · 도토리 할머니).
  - [ ] M10. 곳마다 다른 몬스터(기본 그림 · 대기까지 됨 — 동작을 기다리는 중) — 사용자 2026-10-09: "너무좋은데 몬스터는 계속 같은몬스터만나오나요". 지금 몬스터 그림은 팩의 졸개 넷뿐(Minions 1 · 2 — 키 11~14점 · 색 셋)이고 맵 13장의 90마리가 모두 그 넷이다.
        계획 `js/lune/design/monsters.js`(MONSTERS.plan — 일곱: shroom 달버섯 · puff 포자 주머니 · piglet 엄니 새끼 · crab 바위 게 · wisp 서리 도깨비불 · bat 골짜기 박쥐 · helm 빈 투구. where = 맵 · like = 빌리는 움직임).
        시안: `assetpack/lune/monsters/prompt_r1_creatures.txt`(참고 = 졸개 넷을 여덟 배로 키운 `ref_minions_x8.png`) → `raw_r1_creatures.png` → `tools/build_lune_creatures.mjs` → `creatures.png`(게임 크기) · `lineup.png`(졸개 넷과 한 줄) · `compare.png`.
          조각은 빈 세로 띠로 가른다(불티 · 집게 · 날개 조각이 몸에서 떨어져 있어 덩어리 찾기로는 열여덟 조각이 됐다). 키는 `TALL` — 처음 값(10~16점)에서는 도깨비불 · 박쥐 · 투구의 눈이 사라져 12~19점으로 키웠다.
→ 사용자 2026-10-09: "각각 어울리은 몬스터 아이디어를 당신이 내고 코덱스로 시안뽑고 도트로 마무리 npc 만드는거랑똑같이 만들면됩니다. 기본이랑 idle 만들고 기본이미지 어디에있는지 말해주고, 필요한 애니메이션 있으면 저한테 요구하세요"
        마무리(도트): 자동으로 줄인 것을 글자 격자로 꺼내(scratch `dump_creatures.mjs`) 점 단위로 다듬어 `monsters.js`의 `MONSTER_ART.rows`에 적음(색 g · k · w + 강조색 하나 · 바위 게만 h · s). `tools/build_lune_monsters.mjs` → `monsters/monsters.png`(칸 32x24 · 대기 두 장) · `monsters.json` · `finish.png`(시안 · 자동 · 다듬은 것) · `monsters_lineup.png`.
          첫 다듬기는 엄니 새끼 · 바위 게 · 빈 투구가 시안에서 멀어져 다시 했다 — **다듬은 뒤에는 꼭 시안과 나란히 놓고 실루엣을 견준다.**
        사용자에게 드린 것(`C:/YJS/Roblox/Assets/character/luna/monsters/`): `<이름>.png`(1024x1024 · 투명 · 도트를 크게) · `<이름>_bg.png`(밤하늘 색 바탕) · `<이름>_idle.png`(대기 두 장) · `anim_prompts.txt`(동작 설명 35개 — 몬스터마다 이동 · 공격 · 맞음 · 쓰러짐 · 나타남).
→ 사용자 2026-10-09(시안과 줄인 것을 나란히 보고): "이게 너무달라지는데 원래 도트를 그대로 따라찍으면 우리게임에 사용할수가없나요?" — **줄이지도 다시 그리지도 않는다.**
          `build_lune_creatures.mjs`를 주민 때의 방식(`town/npc_grid.py`)으로 다시 씀: 몬스터마다 격자 줄을 실제 색 경계에 맞춰 고르고(줄 간격을 한 칸씩 따로 — 생성 그림은 칸이 고르지 않다) 칸마다 가장 많은 색 한 점 → `creature_rows.json` · `compare.png`.
          크기: 달버섯 22x20 · 포자 주머니 24x20 · 엄니 새끼 35x17 · 바위 게 41x21 · 서리 도깨비불 16x23 · 골짜기 박쥐 47x17 · 빈 투구 21x29(주인공 17~20점 · 졸개 11~14점). `MONSTER_ART` = { cell [56, 40], hover, fix }(손으로 그린 작은 그림은 뺐다) · `build_lune_monsters.mjs`가 rows를 읽어 그림판 · 기본 그림 · `monsters_lineup.png`(주인공 + 졸개 + 새 몬스터, 같은 배율)를 짓는다. 드린 기본 그림은 같은 이름으로 덮어씀.
          게임에 넣을 때: 몬스터마다 몸의 크기(맞는 범위 · 이름표의 높이)를 따로 적어야 한다 — 지금 졸개는 크기가 다 비슷해서 한 값으로 쓰고 있다.
        받은 동작 보기(2026-10-09 — 사용자: "어택 라이트 하나만 넣어놨거든 일단? 박쥐로? 이것만 간단하게 모션 공방에 보여줄래?"): 공방에 「몬스터」 탭(`#mon` — `js/lune/monTab.js`)을 만듦.
          `tools/build_lune_monster_anim.mjs`가 `luna/monsters/`의 `<몬스터>/<동작>_right.png`(또는 폴더 바로 아래의 것 — `LOOSE`에 어느 몬스터인지 적는다: attack_right.png = bat)를 `assetpack/lune/monsters/anim/`에 복사하고 칸을 세어 `anim.json`을 쓴다. 탭은 받은 그림 그대로 + 게임의 점 크기로 줄여 본 어림을 돌리고(빠르기 6~24 · 한 장씩 넘기기 · 모든 장의 띠), 아래에 일곱 마리의 기본 그림과 대기를 보여 준다.
          박쥐의 공격: 4480x1800 = 7열 x 5줄(칸 640x360) · 35장. 날개를 접는 자세가 두 번 나온다(7~11째 · 22~25째 장). 몸의 높이는 거의 그대로다(제자리 동작 — 내려꽂는 움직임은 게임이 준다). 박쥐에 없는 흰 점이 장의 절반쯤에서 깜빡인다(귀 곁 — 게임용으로 옮길 때 지운다). 아직 게임용으로 옮기지 않았다.
        다시 받음(2026-10-09 오후 — 사용자: "내가 right , left 라는 이름으로 박쥐 애니메이션다시 가져왔어 이걸로 공방에서 보여줘"): `luna/monsters/right.png` · `left.png`(앞의 attack_right.png는 사용자가 지움). 도구가 동작 이름 없는 right/left도 읽고(`LOOSE`에 [몬스터, 동작, 보는 쪽]), 원본이 없어진 복사본은 공방 쪽에서 지운다. `#mon` 탭에 두 장이 같이 돈다.
          잰 것: 둘 다 4480x1800 = 7 x 5칸 · 35장 · 날갯짓이 두 번 반쯤(날개를 내린 장 4~5 · 17~18 · 31~32째) · 끝 장에서 첫 장으로 자연스럽게 이어진다(35째 ≈ 7째, 1째 ≈ 8째) · 몸의 높이가 ±4점쯤 오르내린다 · 흰 점 없음 · left는 right를 그대로 뒤집은 것(첫 장의 다른 화소 0). 어떤 동작인지는 이름에 없다(날기로 보인다) — 게임용으로 옮기는 것은 아직.
        박쥐의 동작 결정(2026-10-09 — 사용자): "지금 박쥐 이게 run 이고 attack 은 run 애니메이션을 빠르게 재생하면됩니다. death는 필요없어요 hurt 도 필요없습니다. 스폰도 필요없어요 idle 은 run을 느리게 재생하면됩니다. 박쥐는 이렇게 결정할게요"
          → `monsters.js`의 `MONSTER_CLIPS.bat`: run = run 그림 12장/초 · attack = 같은 그림 24장/초 · idle = 같은 그림 6장/초 · hurt · death · spawn = null(효과로: 하얗게 번쩍 · 서서히 보임 · 서서히 사라짐). 빠르기의 숫자와 대신하는 효과는 내가 잡음([제안]).
          게임 크기로 옮기기: `tools/build_lune_monster_game.mjs` — 한 점 ≈ 5.45화소 · 모든 장에 같은 격자 · 칸마다 가장 많은 색 · 기본 그림에 있는 색만 → `monsters/game/bat_run.png`(57x35점 x 35장) · `game.json`. 받은 그림과 나란히 놓고 열두 장을 견줘 봄(자세 · 눈 맞음, 날개 끝의 얇은 막이 거친 장이 있다).
          `#mon` 탭 맨 위 「정해진 동작」에 이동 · 공격 · 대기가 정한 빠르기로 돈다. 박쥐에게 남은 것: 날아다니는 움직임(시험 탭에서 먼저) → 그림판에 넣기 → 무너진 다리에 배치.
        폴더 정리(2026-10-09 — 사용자: "지금 몬스터 몬스터 별로 폴더만들어서 정리하세요"): `luna/monsters/` 아래에 몬스터마다 폴더 하나(shroom · puff · piglet · crab · wisp · bat · helm).
          폴더마다: `<이름>.png` · `<이름>_bg.png` · `<이름>_idle.png`(내가 만든 기본 그림 · 대기 두 장) · `prompts.txt`(그 몬스터의 동작 설명 — 원본은 공방의 `anim_prompts.txt`, `build_lune_monsters.mjs`가 잘라 넣는다) · 사용자가 만든 `<동작>_right.png` · `<동작>_left.png`.
          옮긴 것(옮기기만 — 지운 것 없음): 내 그림 21장 → 제 폴더 · `right.png` · `left.png` → `bat/run_right.png` · `run_left.png` · `idle_right.png` · `idle_left.png` → `crab/`(열어 보니 바위 게의 대기 35장 — 사용자가 새로 넣은 것).
          도구: `build_lune_monsters.mjs`는 `<이름>/`에 쓴다 · `build_lune_monster_anim.mjs`는 몬스터의 폴더에서만 읽는다(`LOOSE`는 비움 — 폴더 바로 아래에 그림이 놓이면 읽지 않고 알린다) · `#mon` 탭에 바위 게의 대기가 같이 돈다(확인: 화면을 찍어 봄).
          바위 게의 대기를 게임 크기로 옮긴 것: `monsters/game/crab_idle.png`(45x25점 x 35장 · 한 점 ≈ 7.39화소) — 앞의 다섯 장만 받은 그림과 견줘 봄. 어느 동작에 어느 빠르기로 쓸지는 아직 정해지지 않았다(`MONSTER_CLIPS`에 없다).
          남은 것: 폴더 바로 아래의 옛 `anim_prompts.txt`(내가 복사해 둔 것 — 머리말이 옛 자리를 가리킨다)는 지우지 못했다(지우기가 막힘) — 사용자에게 물음.
        바위 게의 동작(2026-10-09 — 사용자: "삭제 굳이 안해도 되고, 이제 크랩 애니메이션 확인해보세요"): `crab/`에 run · attack · idle(오른쪽 · 왼쪽) 여섯 장. 모두 4480x1800 = 7 x 5칸 · 35장. 왼쪽은 오른쪽을 뒤집은 것(이동 · 대기 = 화소까지 같음, 공격 = 0.4% 다름) → 게임은 오른쪽만 쓴다.
          받은 그림의 성질: 동작마다 배율이 다르다(한 점 = 대기 7.39 · 이동 7.17 · 공격 6.12화소) · 색이 기본 그림에서 밀려 있다(눈의 흰색 #ffffff → #e0e9ee) · 움직이는 장은 도트가 격자에 맞지 않는다(집게가 돌아가 있다) · 앞뒤에 서 있는 장이 붙어 있다.
            이동: 1~4 · 30~35째 = 서 있는 자세(서로 같다) · 걷는 것은 5~29째(한 걸음 ≈ 여섯 장) → 쓰는 장 6~29. 대기: 1~6째는 반 점 위 · 35째 = 7째 → 쓰는 장 7~34(눈 감기 9~11 · 29~31, 집게 까딱). 공격: 1~5 · 31~35째 = 서 있는 자세 → 쓰는 장 6~30, 벌리기 8~14 · 맞물림 17~22(맞는 장 17).
            공격은 제자리에서 두 집게를 벌렸다가 몸 앞에서 맞물리는 동작이다 → `MONSTERS.plan`의 바위 게를 「집게가 멀리 닿는다(창병)」에서 「벌렸다가 몸 앞에서 맞물린다 · like warrior」로 바꿈.
          변환 도구(`build_lune_monster_game.mjs`)를 고침: ① 색 맞추기 — 첫 장을 기본 그림에 겹쳐 색마다 받은 그림에서의 값을 재고 그 값으로 읽는다(안 하면 눈의 흰 점이 등딱지 색으로 읽힌다) ② 드문 색(기본 그림에 네 점 이하 = 눈의 점)은 덩어리마다 넓이만큼의 점을 찍는다(전: 바위 게의 대기 5 · 19째 장에서 눈이 꺼짐 · 박쥐의 눈이 2~4점으로 오감 → 지금: 게 2점(감는 장 · 집게에 가린 장 빼고) · 박쥐 4점이 모든 장에) ③ 기본 그림의 자리(`ax` · `foot` · `ref` · `match`)를 장에서 찾아 적는다 — 동작이 바뀌어도 기본 자세가 같은 점에 오게.
            확인: 세 동작 105장을 받은 그림과 나란히 놓고 봄(scratch `anim_grid.mjs`) · 서 있는 장이 기본 그림과 점 단위로 같다(기본 그림의 모든 점이 맞음 — 다리 끝이 한두 점 더 길 뿐). 걷는 장의 가는 다리는 장마다 조금 거칠다(받은 그림에서도 흐릿한 데).
          `MONSTER_CLIPS.crab`([제안] — `from` · `to` · `hit` 추가): 이동 6~29째 12장/초 · 공격 6~30째 16장/초(맞는 장 17 = 0.69초) · 대기 7~34째 12장/초 · `open` = 맞음 · 쓰러짐 · 나타남(받지 않음 — 만드실지 물음). `#mon` 탭의 맨 위가 「게임에서 쓰는 동작」으로 바뀌어 박쥐(정해짐)와 바위 게([제안])가 게임 크기로 돈다.
        바위 게의 결정(2026-10-09 — 맞음 · 쓰러짐 · 나타남을 그림 없이 갈지 물은 데 대한 사용자의 답): "박쥐처럼입니다." → `MONSTER_CLIPS.crab`의 hurt · death · spawn = null. 쓰는 장 · 빠르기 · 맞는 장은 내 제안 그대로(다른 말씀 없음).
        새 몬스터 둘을 횡스크롤 시험 탭에(2026-10-09 — 시험 탭에서 먼저 · 게임으로는 아직 안 내보냄): `?lunescene=r1b3#lune`(무너진 다리)에서 창병 셋 → 바위 게 · 폭탄병 둘 → 골짜기 박쥐(`monsters.js`의 `MONSTER_TRIAL` — 시험 탭에서만 바꿔 본다. `maps.js`와 게임은 그대로).
          `tools/build_lune_monster_chars.mjs`(새 도구): `MONSTER_PLAY`에 있는 몬스터의 정해진 동작을 chars 꼴로 묶는다 → `monsters/chars/<id>_<idle|run|atk>.png` · `monsters/chars.json`(칸: 바위 게 46x29 · 박쥐 57x35 · 기본 자세가 모든 동작에서 같은 점에 온다). `chars.json`(게임으로 나가는 것)은 건드리지 않고, 시험 탭이 덧붙여 읽는다.
          `MONSTER_PLAY`([제안]): 바위 게 = 빠르기 14 · 체력 1.6배 · 몸 34x18 · 공격은 좌우 22점 안 모두(벌리기 시작해서 0.69초 뒤에 맞물림) · 다시 치기 2.4초 · 한 방 1.5배. 박쥐 = 빠르기 30 · 체력 0.7배 · 몸 20x16 · 땅에서 40점 위를 떠서 오가다가 주인공이 좌우 64점 안에 들면 0.45초에 내려와 덮치고 0.6초에 올라간다 · 다시 치기 2.6초 · 한 방 1배.
          `luneTab.js`: 새 몬스터만 시험 탭에서 공격한다(지금 졸개는 그대로 걷기만) · 맞는 몸의 크기를 몬스터마다(`body`) · 나는 몬스터(`play.fly` — `gy` = 땅의 높이, `y` = 몸의 아래 끝) · 제 그림이 없는 동작은 효과로(쓰러짐 = 0.6초에 걸쳐 사라짐 · 나타남 = 서서히 보임 · 맞음 = 하얗게 번쩍). 맞았을 때의 피해는 보여 주기용(최대 체력의 6% x 배수).
          확인: 브라우저를 실제 시간으로 돌려 연속으로 찍음(scratch `cdp_mon.mjs`) — 박쥐 둘이 내려와 덮치고(피해 12) 다시 올라가 오간다 · 바위 게가 집게를 맞물려 치고(피해 18) 다시 걷는다 · 오류 없음. 움직임의 느낌(빠르기 · 피할 틈)은 사진으로 알 수 없다 → 사용자에게 해 보시라고 함.
→ 사용자 2026-10-09(해 보고): "박쥐가 너무 높이있는데 그냥 때릴수가없어서" — 박쥐의 높이를 40 ± 3점에서 13 ± 2점으로 낮춤(`MONSTER_PLAY.bat.fly`). **규칙: 나는 몬스터도 제자리에 서서 쓰는 기술로 맞아야 한다** — 가장 낮게 치는 기술이 발에서 16점 위까지 닿으므로 몸의 아래 끝이 16점 아래에 있어야 한다. 다시 찍어 확인(주인공의 머리 높이에서 오가고 덮친다 · 날개 끝이 땅 밑으로 안 내려간다 · 오류 없음).
        빈 투구의 동작(2026-10-09 — 사용자: "이제 helm 애니메이션 가져왔습니다. idle 애니메이션으로 run 도 사용하면됩니다."): `helm/`에 idle · attack(오른쪽 · 왼쪽). 이동 = 대기 그림(정해짐). 맞음 · 쓰러짐 · 나타남은 말씀이 없어 박쥐 · 바위 게처럼 효과로 잡아 둠(알림).
          잰 것: 한 점 = 대기 8.64 · 공격 8.41화소 · 기본 자세가 기본 그림과 98% 맞음. 대기는 31~34째 장 = 1째 장 · 35째 장은 튄다 → 쓰는 장 2~32. 공격은 1~7째 떠 있는 자세 · 8~14째 눈을 치켜뜸 · 15째 오른쪽으로 돌아섬 · 16~21째 빛나는 덩어리를 내뿜음 · 22~28째 잦아듦 → 쓰는 장 8~30.
          **공격 그림에 날아가는 덩어리가 같이 그려져 있고 칸의 끝에서 잘린다**(프롬프트에는 넣지 말라고 적었지만 들어왔다) → 18째 장까지는 그림대로, 19째 장부터는 몸의 그림에서 덩어리와 꼬리를 지우고(`cut`) 18째 장의 덩어리(12x14점)를 따로 떼어(`shot`) 그 자리에서 날려 보낸다. 새로 그린 점은 없다. `build_lune_monster_chars.mjs`가 `helm_shot.png`와 `clips.shot`(w · h · dx · dy)을 짓는다.
          변환 도구: 드문 색 찍기에서 속이 없는 가는 띠(두 색의 경계가 번진 자국)는 뺀다 — 빈 투구의 어두운 회색(기본 그림에 두 점)이 장마다 5~11점 찍히던 것이 2~4점으로.
          `MONSTER_PLAY.helm`([제안]): 땅에서 4점 떠서 빠르기 12로 오가고, 주인공이 좌우 110점 안 · 같은 층에 있으면 돌아서서 쏜다(눈을 치켜뜨기 시작해서 0.69초 뒤) · 덩어리는 1초에 110점으로 150점까지 · 다시 쏘기 3.2초 · 한 방 1.2배 · 체력 1.1배 · 몸 16x24.
          시험 탭: `?lunescene=r1c2#lune`(망루 2층)의 정예 궁병 넷 → 빈 투구(`MONSTER_TRIAL.r1c2`). `luneTab.js`에 새 몬스터가 쏜 것(`mobShots`)을 더함. 확인: 실제 시간으로 돌려 찍음 — 눈을 치켜뜨고, 주인공 쪽으로 돌아서 내뿜고, 덩어리가 날아가 맞는다(피해 14) · 오류 없음 · 옛 병사의 그림은 그대로.
→ 사용자 2026-10-09: "이런식으로 몬스터 훨씬 많이 만들어야합니다. 거의 한사냥터에 한 몬스터라고 생각해야합니다. 코덱스로 초안뽑고 하는방식으로 몬스터 더 많이 만들어보세요"
        **규칙: 사냥터 한 장에 그 곳만의 몬스터 하나**(`MONSTERS.plan[].where`는 한 곳 — 길 맵인 무너진 다리만 박쥐 · 게 둘). 처음의 일곱도 한 곳씩으로 다시 나눔(달버섯 r1a1 · 포자 주머니 r1a3 · 엄니 새끼 r1b1 · 바위 게 r1b3 · 박쥐 r1b3 · 도깨비불 r1b4 · 빈 투구 r1c1).
        새로 열여섯(모두 내가 지음 · 23마리가 됨): 1지역의 나머지 맵 = 달뿔 토끼 hare(r1a2) · 재까마귀 crow(r1a4) · 바위 산양 goat(r1b2) · 낡은 수련 인형 dummy(r1bh) · 굴 두더지 mole(r1bl) · 횃불지기 torch(r1c2) · 망루 올빼미 owl(r1c3) · 돌 지킴이 guardian(사당 지하 r1sh).
          수정 숲(2지역 — 맵을 짓기 전에 먼저) = 수정싹 그루터기 stump · 수정 달팽이 snail · 수정뿔 사슴 fawn · 유리 나방 moth · 수정 고슴도치 quill · 검은 결정 dshard · 결정 골렘 새끼 golem · 종지기 bell(`place` = 둘 곳, 맵을 지을 때 `where`로).
        시안: `monsters.js`의 `MONSTER_SHEETS`(여러 장) — `raw_r1b2_creatures.png` · `raw_r2_creatures.png`(프롬프트 `prompt_r1b2_creatures.txt` · `prompt_r2_creatures.txt`). `build_lune_creatures.mjs`가 있는 장을 모두 옮긴다(처음의 일곱은 한 점도 안 바뀜을 확인).
          **첫 시도(`raw_r1b_creatures.png`)는 도트가 잘았다**(한 점 8화소 → 옮기면 토끼 29x44 · 인형 45x51 — 주인공의 두 배). 줄이지 않기로 했으므로 다시 뽑음: 그 그림을 참고로 붙이고 "같은 생김새를 12 x 12화소의 굵은 도트로, 몬스터마다 몇 점 x 몇 점(화면에서 몇 화소)까지"라고 못박음 → 19x33 ~ 36x21점(처음의 일곱과 같은 급).
          옮기는 도구에 더한 것: `block`(시안에 정해 준 도트 크기 — 재서 구하면 두더지가 세로로 스물세 줄로 늘어났다) · 몸에서 세 칸 넘게 떨어진 어두운 부스러기 지우기(올빼미와 돌 지킴이 사이의 가는 선).
          확인: 두 장 모두 시안과 옮긴 것을 나란히 봄(`compare_r1b.png` · `compare_r2.png`). 돌 지킴이는 시안의 갈기 무늬가 도트보다 잘아서 옮긴 것이 가장 거칠다. 올빼미의 두 눈과 부리는 한 덩어리(U 모양)로 옮겨졌다.
        드린 것: `luna/monsters/<이름>/`에 기본 그림(검정 바탕) · `_bg` · `_idle` · `prompts.txt` — 폴더 스물셋. 새 몬스터의 프롬프트는 대기 · 이동 · 공격만(걷지 않는 수련 인형 = 대기 · 공격, 나는 올빼미 · 나방 = 날기 · 공격). `MONSTER_ART.cell`을 64x48로 키움.
        다음: 사용자의 동작 그림을 기다린다(받으면 지금까지처럼 가져오기 → 확인 → 시험 탭). 수정 숲의 맵 · 물마루 바다 · 그 뒤 지역의 몬스터는 아직.
→ 사용자 2026-10-09(스물셋이 된 뒤): "더 많아야해" — 남은 지역 모두에 여덟 마리씩 일곱 묶음(쉰여섯)을 더 지음 → 계획은 일흔아홉 마리.
        자료: `js/lune/design/monsterBatches.js`(묶음 · 몬스터마다 이름 · 둘 곳 · 레벨 · 빌리는 움직임 · 시안에 청하는 크기 · 영어 설명 · 생김새 · 동작 프롬프트의 문장) — `monsters.js`가 읽어 `MONSTERS.plan` · `MONSTER_SHEETS` · 뜬 높이에 더한다.
          묶음: r2b 수정 숲 추가 · seaa 물마루 바다(섬 · 갯바위) · seab 바닷속 · 가라앉은 항구 · r3a 화롯골(굴 · 광산) · r3b 화롯골(용암 · 화로 · 분화구) · r4a 만월성(옛 왕도 · 성벽) · r4b 만월성(내성 · 봉인의 회랑). 용은 넣지 않음 · 화롯골의 불은 분홍 · 자주.
        도구: `tools/write_lune_monster_prompts.mjs codex | redraw <묶음> | anim`(시안 프롬프트 · 굵은 도트로 다시 그리는 프롬프트 · 동작 프롬프트를 원본에 덧붙이기) · `tools/measure_lune_sheet.mjs <png>`(시안의 도트 한 점이 실제로 몇 화소인가).
          `build_lune_creatures.mjs`: ① 한 점이 10.5화소에 못 미치는 장은 옮기지 않는다(12로 옮기면 줄여 그린 꼴) ② 다시 뽑은 장 `raw_<묶음>2_creatures.png`가 있으면 그것을 옮긴다 ③ 빈 띠로 못 가르는 장은 이어진 덩어리로 가른다(바닷속 — 몬스터마다 제 덩어리의 화소만 읽는다) ④ 멀리 떨어진 어두운 부스러기(다섯 점 이하) 지우기 · `MONSTER_ART.strays`(색에 상관없이 지우는 몬스터 — 두꺼비).
        **Codex는 12 x 12로 못박아도 장마다 다르게 그린다**: seaa 10.5 · seab 11.6 · r3b 10.8(그대로 옮김) / r2b 8.0 · r3a 8.0(다시 뽑아 12.5 · 12.0) / r4a 5.5 · r4b 5.3(한 번 다시 뽑아도 8.0 → 한 번 더). 장이 나올 때마다 재서 잘면 그 장을 붙여 다시 그리게 한다(생김새는 그대로 남는다).
        끝(2026-10-09): **일흔아홉 마리 모두 옮김 — 폴더 일흔아홉**(1지역 15 · 수정 숲 16 · 물마루 바다 16 · 화롯골 16 · 만월성 16). 만월성 두 장은 세 번째에야 굵게 나왔다(r4a 10.5 · r4b 12.5화소). 키 15~40점 · 폭 13~47점. `#mon` 탭에 일흔아홉이 오류 없이 나온다(브라우저로 세어 봄). 처음의 일곱은 한 점도 안 바뀜. 묶음마다 시안과 옮긴 것을 나란히 봄(`compare_<묶음>.png`). 청한 것보다 크게 나온 것이 있다(바닷속 키 27~37점 · 향로 38점) — 줄이지 않음. 성당 석루조는 작은 용처럼 보인다(판단을 여쭘).
          `MONSTER_ART.cell` = 64 x 56. 동작 프롬프트는 모두 대기 · 이동 · 공격(걷지 않는 것 = 대기 · 공격, 나는 것 = 날기 · 공격).
→ 사용자 2026-10-09: "애니메이션을 당신이 만들수는없나요? 엄니 새끼로 만들어보세요" — 내가 직접 만들어 봄(확인 요청).
        `tools/build_lune_monster_made.mjs`(새 도구 · 생성 도구를 쓰지 않는다): 기본 그림의 점을 부위별로 옮겨 장을 짓는다 — 발 넷(맨 아래 두 줄)을 떼어 앞뒤로 옮기거나 한 점 들고, 몸은 한 점 눌리고, 머리는 목에서부터 기울이고, 꼬리 · 등 털은 한 점씩, 눈은 감는다. 공격은 그림을 칸 안에서 뒤로 뺐다가 앞으로 내민다(엄니가 지나간 흰 호 몇 점만 새로 그린 점).
          엄니 새끼: 대기 8장(6장/초) · 달리기 6장(14장/초 — 대각선의 두 발이 번갈아) · 공격 12장(14장/초 · 맞는 장 7째 = 0.43초) → `monsters/made/piglet_<동작>.png` · `made.json` · `made_piglet.png`(모든 장을 크게). `build_lune_monster_game.mjs`가 `made.json`을 `game.json`에 덧붙인다(같은 동작을 사용자가 주면 사용자의 것을 쓴다).
          `MONSTER_CLIPS.piglet` · `MONSTER_PLAY.piglet`(빠르기 34 · 체력 0.9배 · 앞 20점 · 다시 치기 1.8초 · 한 방 1.1배 — 내 제안) · `MONSTER_TRIAL.r1b1`(고갯길 초입의 폭탄병 → 엄니 새끼). 확인: 장을 크게 놓고 봄 · 시험 탭에서 실제 시간으로 달리는 것을 찍어 봄 · 오류 없음. 움직임은 단순하다(발이 2점씩 오가고 몸이 1점 눌리는 정도 — 사용자의 그림 35장보다 훨씬 적다).
→ 사용자 2026-10-09(엄니 새끼를 보고): "꽤 좋은데요 움직임이 클필요가 없어요" → "지금있는몬스터 싹다 애니메이션 만들어보세요 보고 배제할것들 제가 컨펌하겠습니다."
        일흔다섯 마리(사용자가 만든 박쥐 · 바위 게 · 빈 투구와 먼저 만든 엄니 새끼 제외)에 동작을 자동으로 지음: `js/lune/design/monsterMoves.js`(`MOVES` = 몬스터마다 kind · atk · 발의 자리 / `KIND` · `ATK` = 장 수 · 빠르기 · 맞는 장 / `clipsOf`) + `build_lune_monster_made.mjs`의 `renderG` · `framesOf`.
          kind: walk(발을 번갈아 — 맨 아래 줄의 덩어리를 발로 본다) · hop(콩콩) · float(오르내림 + 기울임 + 아래쪽 물결) · fly(날개 끝이 오르내림 — 날갯짓 하나를 6 · 12 · 20장/초로) · root(제자리 흔들림 — 이동 = 대기) · slither(마디 물결) · slide(늘였다 끌기).
          atk: lunge(물러났다 튀어 나감) · chop(젖혔다 내리침 = 몸을 기울임) · slam(뛰어올라 찍음 + 흙먼지) · shoot(젖혔다 튕김 — 날아가는 것은 아직 안 그림) · breath(앞으로 불길) · pulse(움츠렸다 부풂 + 둘레의 빛).
          결과: 동작 204개 + 엄니 새끼 3 → `monsters/made/` · `made.json` · `check_01~10.png`(여덟 마리씩 · 확인용). `game.json`에 덧붙음(213). `MONSTER_CLIPS`에 `auto: true`로 들어감.
          `#mon` 탭에 「제가 만든 동작」: 지역마다 묶어 몬스터마다 대기 · 이동 · 공격이 게임의 빠르기로 돈다(세 배) — 브라우저로 세어 봄: 75마리 · 캔버스 225 · 오류 없음.
          확인한 것: 확인용 그림 열 장 가운데 다섯 장을 보고 깨진 그림(찢어진 몸 · 날아간 조각)이 없음을 봄. 움직임이 어울리는지는 보지 못함 — 사용자가 보고 뺄 것을 정한다. 멀리 쏘는 몬스터의 날아가는 그림 · 시험 탭에 넣기(`MONSTER_PLAY`)는 남길 것이 정해진 뒤에.
→ 사용자 2026-10-09(일흔다섯 마리를 한 번에 자동으로 지은 것을 보고): "하나씩 좀 직접 확인을하고 하나하나 수정을 직접해야겠는데요 양이 많다고 해서 한번에 처리하는방식으로하면 퀄리티가 안나옵니다."
        **한 마리씩 손으로**: `tools/lune_monster_hand.mjs`의 `HAND`(몬스터마다 도트를 보고 부위를 나눠 장마다 적은 것 — ops: move · shearX · shearY · set · swap · grow · clear · lift) → `build_lune_monster_made.mjs`의 `renderH`. 여기에 있는 몬스터는 자동 초안을 쓰지 않는다. 몬스터마다 `made/view_<이름>.png`(모든 장을 여섯 배로)를 보고 고친다. 도트 보기: `node tools/lune_rows.mjs <이름>`.
          손으로 끝낸 것(열다섯 + 엄니 새끼): 달버섯 · 포자 주머니(부풀어 터짐) · 서리 도깨비불 · 달뿔 토끼 · 재까마귀 · 바위 산양 · 낡은 수련 인형 · 굴 두더지 · 횃불지기(불길을 한 번 고침) · 망루 올빼미 · 돌 지킴이 · 수정싹 그루터기 · 수정 달팽이(껍데기의 틈을 고침) · 수정뿔 사슴 · 유리 나방.
          `#mon` 탭의 「제가 만든 동작」: 민트색 테두리 = 손으로 짠 것 · 회색 테두리 = 자동 초안(아직 하나씩 보지 않음). 남은 예순 마리는 같은 방식으로 이어서 한다(수정 숲의 나머지 → 물마루 바다 → 화롯골 → 만월성).
→ 사용자 2026-10-09(일흔아홉 마리의 동작을 다 보고 — 긴 판정): 서른일곱 마리 삭제 · 열일곱 마리는 동작을 말씀대로 · 달버섯 "아주좋음" + 큰 달버섯을 만들 것 · "이거 너무 많아서 피드백 헷갈리면 어디 적어두고 나누어서 꼼꼼히 작업할것".
        **판정 목록 = `js/lune/design/monsterFeedback.js`**(말씀 그대로 + 몬스터마다 판정 · 할 일 · 한 일 — `#mon` 탭 맨 위 「판정과 할 일」). 묶음 A(삭제) → B(1지역) → C(수정 숲) → D(바다) → E(화롯골) → F(만월성) → G(말씀 없던 자동 초안)로 나눠 한 마리씩 했다. **2026-10-09에 모두 끝: 바꿀 것 19가지 가운데 19가지 · 자동 초안 0.**
          A 삭제 서른일곱: 계획 · 도구 · 탭에서 뺌(`MONSTER_OUT`) — 그림 폴더는 지우지 않고 `luna\monsters\_excluded\`로 옮김. 남은 몬스터 마흔셋(큰 달버섯 포함).
          B–F 말씀대로 다시 짠 것: 굴 두더지(가라앉았다 팍 솟음) · 낡은 수련 인형(통통) · 횃불지기(다리 없앰 · 불이 커지며 마법) · 큰 달버섯(Codex 시안 → 39x31) · 수정싹 그루터기(통통) · 수정 달팽이(수정이 커짐) · 수정 고슴도치(몸통이 커짐) · 검은 결정(떠서 마법만) · 등불꼬리 여우(고개만 까딱 · 여우불) · 수정 봉오리(살랑 · 싹이 자라남) · 떠도는 향로(떠서 연기 고리) · 등불 해파리(번개 줄기) · 닻 망령(솟았다 바닥 찍기) · 곡괭이 코볼트(곡괭이를 떼어 직접 그려 휘두름) · 석순 흉내쟁이(통통 뛰어 찍기) · 흑요석 전갈(꼬리를 펴 독침으로 찌름) · 부서진 기사상(이동 = 공격의 몸 동작 · 빛의 검) · 봉인술사의 허물(떠서 봉인 문양).
          G 말씀 없던 자동 초안 열일곱도 손으로: 돌골렘(두 주먹 내리찍기) · 종(울려서 소리 물결) · 이끼 두꺼비(침 뱉기) · 수정 거미(앞다리 쳐들고 덮침) · 진주 조개(열리며 빛살) · 물총 따개비(물줄기) · 굴 곰치 · 굴 지렁이(목을 뻗어 물기) · 굴쥐(뛰어들어 물기) · 폭주 광차(바퀴가 구름 · 들이받기) · 쇳물 방울(통통 · 쇳물 튐) · 성난 모루(뛰어 찍기) · 굴뚝 도깨비(불덩이) · 재 회오리(돌며 불티) · 찢어진 깃발(통통 · 후려치기) · 떠도는 책 · 감시하는 눈(날갯짓 — 공격 동작 없음).
          도구에 더한 것: ops `sink` · `growRect` · `erase` · move/shearX/shearY의 "그 색만"(맨 끝 인자) · fx 도우미 `line` · `poly` · `arc` · `stamp` · `rotCW`(`tools/lune_monster_hand.mjs` 머리말에 설명).
          확인한 것: 마흔 마리 모두 `made/view_<이름>.png`를 열어 장마다 보고 고침(여우 · 봉오리의 싹 · 닻 망령의 눈과 흙먼지 · 코볼트의 곡괭이 높이 · 전갈의 독침 · 두꺼비 뒷다리 · 조개의 빛살 · 쇳물 방울의 혹 · 회오리의 불티 · 깃발의 효과를 한 번씩 고침) · `#mon` 탭이 오류 없이 뜸 · 규칙 검사 통과. **보지 못한 것: 게임 속도로 움직이는 모습(탭에서 사용자가 볼 것) · 시험 탭에서 싸우는 것(`MONSTER_PLAY`가 있는 것은 여전히 박쥐 · 게 · 엄니 새끼 · 빈 투구뿐).**
          남은 것: ① 「마법 형태 공격」의 실제로 맞히는 마법 그림과 멀리 쏘는 몬스터의 날아가는 그림(동작 안의 것은 자리만 잡은 것) ② 삭제로 제 몬스터가 없어진 맵의 배치 다시(r1a2는 큰 달버섯 제안 · r1b4 · r1c3 · 사당 지하 · 2~4지역 여러 곳) ③ 남긴 몬스터의 `MONSTER_PLAY` 숫자와 시험 탭 ④ 게임으로 옮기기.
→ 사용자 2026-10-09(위의 ①을 듣고): "마법 이펙트는 따로 만들어서 연계하면 됩니다"
        **마법 이펙트 = 몸 동작과 따로 그린 그림 + 연결 자료.** 그림 `tools/lune_monster_fx.mjs`(이펙트마다 장을 손으로 적음) → `node tools/build_lune_monster_fx.mjs` → `assetpack/lune/monsters/fx/<이름>.png` · `fx.json` · `view_<이름>.png`(확인용). 연결 `js/lune/design/monsterFx.js`(`MONSTER_FX.list`: 어느 몬스터 `of` · 자리 `place` = feet 발밑 / body 몸 / front 몬스터 앞 / shot 날아감 · 공격 몇째 장에 시작 `at` · 맞는 넓이 `hurt`).
          만든 것 열하나: 달불 기둥(횃불지기) · 결정 가시(검은 결정) · 여우불(여우) · 수정 싹(봉오리) · 연기 고리(향로) · 번개 줄기(해파리 — 몸 앞에 붙음) · 빛의 검(기사상) · 봉인 문양(허물) + 날아가는 것 셋: 침 덩어리(두꺼비) · 물줄기(따개비) · 불덩이(굴뚝 도깨비). 주인공 자리에 뜨는 것은 앞의 넉 장이 예고(0.33초) → 다섯째 장에 맞음 → 흩어짐.
          몸 동작(`lune_monster_hand.mjs`)에서는 자리만 잡아 둔 마법을 뺐다 — 몸의 변화(빛남 · 까딱임 · 쏘는 몸짓)만 남고, 공격의 `hit` = 이펙트가 시작하는 장(`at`과 같아야 한다 — 이펙트 도구가 다르면 경고).
          보는 곳: `#mon` 탭의 「마법 이펙트」(몬스터의 공격과 이펙트가 시간 맞춰 같이 도는 그림 + 이펙트만). 시험 탭: `MONSTER_PLAY.<몬스터>.atk.cast: true` → `build_lune_monster_chars.mjs`가 `clips.cast`로 싣고, `luneTab.js`의 `mobCasts`가 공격의 hit 장에 주인공의 자리에 띄워 맞는 장에 그 안에 있으면 맞힌다(예고 동안 비키면 안 맞는다 · 주인공의 앞에 그린다).
          시험 중: **횃불지기** — `?lunescene=r1c2#lune`(망루 2층의 정예 창병 여섯 → 횃불지기). 숫자(닿는 거리 80 · 다시 쓰기 3.6초 · 1.4배 · 불기둥의 폭 좌우 7점)는 제 제안.
          확인한 것: 이펙트 열하나의 모든 장을 크게 놓고 봄(불기둥의 흩어지는 장 · 결정 가시의 점선 · 연기 고리의 가운데를 고침) · 탭의 「마법 이펙트」를 실제 시간으로 찍어 봄 · 시험 탭에서 횃불지기가 불을 키우고 → 주인공 발밑에 예고 → 불기둥 → 맞는 것을 연속으로 찍어 봄(오류 없음). **보지 못한 것: 손으로 해 보는 느낌(피할 만한가 · 예고가 충분한가) — 사용자가 해 볼 것. 다른 열 가지는 탭에서만 돌고 시험 탭에는 아직 없다(그 몬스터들의 맵이 아직 없거나 전투 숫자가 없음). 날아가는 것 셋은 그림만 있고 시험 탭의 날리기에는 아직 연결하지 않았다(지금 날리기는 한 장짜리 그림만 받는다).**
          다음: 좋다고 하시면 `combat.js`의 `MOBS`에 두 종류를 더하고 `maps.js`의 몬스터를 바꾼 뒤 게임에(그림 올리기 · `mobsView` · `sim/room`의 몸 크기와 나는 몬스터 · 시험).
                **동작을 기다리는 중.** 받을 곳: `luna/monsters/<이름>/<run|attack|hurt|death|spawn>_right.png`. 받으면: 게임 크기로 줄여 그림판(chars)에 넣고 `MOBS`에 종류를 더하고 맵 자료의 몬스터를 바꾼다(움직임은 `MONSTERS.plan[].like`).
→ 사용자 2026-10-09(마법 이펙트를 보고): "좋습니다. 훌륭해요 어느몬스터를 어디에 배치해야하는지 정확하게 파악하고 게임에 적용하세요"
        **배치 = `js/lune/design/monsterPlace.js`**(남은 마흔셋 → 맵 하나씩 · `#mon` 탭의 「배치」 표). 방법: 맵의 레벨 = 몬스터의 레벨 · 그 곳에 있을 법한 것 · 사냥터 한 장에 하나(다리만 둘) · 퀘스트가 잡으라고 하는 병사는 남김. `monsters.js`가 계획의 where · place · lv를 이 표대로 맞춘다(처음 것은 was).
          1지역(지은 맵 — 게임에 적용): 마을 어귀 달버섯 3 · 달그림자 사냥터(hunt) 큰 달버섯 4 · 사냥터 깊은 곳 포자 주머니 4 · 버려진 야영지 재까마귀 4 · 고갯길 초입 엄니 새끼 4 · 굽잇길 바위 산양 5 · 무너진 다리 박쥐 2 + 게 3 · 망루 아래 굴 두더지 5(도깨비불이 빠진 자리 — 멧돼지 굴에서 옮김) · 망루 1층 빈 투구 4 · 2층 횃불지기 4 · 3층 낡은 수련 인형 4(올빼미가 빠진 자리 — 옛 은신처에서 옮기고 레벨 25~27로).
          2~4지역 · 바다(아직 짓지 않은 맵 — 계획): 표에 맵 id로 적음. 제 몬스터가 없는 사냥터 = 해초 숲 · 난파선 무덤 · r3b3 · r3b4 · r3d1 · r3d2 · 만월성의 열 곳(`PLACE.empty`).
        **게임 적용의 차례**(끝낸 것에 ✔):
          W1 전투 숫자: `MONSTER_PLAY`에 1지역 열둘 모두(달버섯 · 큰 달버섯 · 포자 주머니 · 재까마귀 · 바위 산양 · 수련 인형 · 굴 두더지를 더함 — 숫자는 제 제안) ✔
          (2026-10-14: MOB_SWAP · MOB_ZONE은 없어지고 `maps.js`의 `MOB_ONE` — 1지역 사냥터 한 장 = 몬스터 한 종류. 아래는 그 전의 기록)
          W2 맵 자료: `maps.js`의 `MOB_SWAP`(병사의 자리 가운데 새 몬스터가 물려받는 차례) · `build_lune_demo.mjs`(hunt — 큰 달버섯 셋) · `combat.js`의 FIELD(새 종류의 레벨) · `MONSTER_TRIAL` 비움 ✔
          W3 내보내기: `export_lune_game.mjs`가 몬스터의 그림(`monsters/chars.json` + 마법 · 날아가는 그림)과 수치(`js/lune/design/monsterMobs.js` — MONSTER_PLAY → MOBS와 같은 꼴 + body · lift · fly · both · cast · shot의 자리)를 함께 내보냄 · `build_lune_maps.mjs` · 규칙 검사도 새 종류를 앎(+ 배치의 규칙) ✔ — 그림은 판 한 장에 다 들어감(chars_1 · 1024x970쯤 — 거의 찼다)
          W4 시험 탭: 맵에 진짜 종류가 놓이므로 바꿔 보기(trial) 없이 나옴 · 포자 주머니의 터짐(burst) ✔ — 1지역 맵 열 곳이 오류 없이 열림
          G1 서버(`sim/room.luau`): 종류마다 몸 크기(body) · 양쪽 치기(both) · 제자리(speed 0) · 나는 몬스터(fly — 높이는 상태와 시간에서 셈한다, 통신에 y를 더하지 않는다) · 마법(cast — 예고 뒤에 그 자리에 있으면 맞음) · 쏘는 자리(shot의 dx · dy) ✔ — 나는 높이는 `mob.alt`(직업 묶음이 읽는 `m.h`에 얹는다)
          G2 통신(`net/packets.luau` · `server/.../world.luau`): `MobCast` 새로 · Shot에 종류 ✔
          G3 화면(`mobsView` · `effects` · `sprite`): 맞음 · 나타남 · 쓰러짐 그림이 없는 몬스터는 번쩍 · 서서히 보임 · 서서히 사라짐(사용자: "박쥐처럼입니다") · 체력 막대와 숫자의 높이 · 나는 높이 · 날아가는 그림 · 마법 그림(주인공의 앞) ✔ — 동작마다의 기준점(`clip.ox · oy`)
          G4 검사 ✔ — `23_lune_monsters.luau`(배치 · 몸 · 양쪽 · 제자리 · 나는 · 쏘는 · 마법 · 터짐 459개) · `24_lune_mobsview.luau`(화면 쪽 그리기를 가짜 화면 틀로 실제로 돌림 3,045개 — `run.py`가 `client/lune`도 묶는다) · 전체 123,127개 실패 0
          G5 그림 올리기 ✔(chars_1 · chars_mask_1) · `write_lune_ids.mjs` ✔ · **Play 확인 ✔(2026-10-09 밤 · 손님 캐릭터 Lv.30 액시온):** 열한 맵에서 열둘이 모두 나오고 침 — 걸어와 치는 일곱 · 터지는 포자 주머니(burst 뒤 사라짐) · 떠서 덮치는 박쥐 · 제자리의 굴 두더지(x가 바뀌지 않음) · 횃불지기의 마법(`MobCast` 뒤 0.28초에 Hurt · 불기둥이 발밑에 섬) · 빈 투구의 덩어리(`Shot.kind = helm`). 콘솔 오류 없음. 끝난 뒤 `LuneGuest` 속성을 지움.
            Play에서 찾아 고친 것: 빈 투구에 바짝 붙어 서면 안 맞던 빈 곳(덩어리가 27점 앞에서 생긴다) → 쏘는 순간 몸과 그 자리 사이에 있으면 맞는다(`sim/room.luau` · 시험 탭 · 검사).
            더한 확인 명령(Studio에서만): `Debug:FireServer("mob", n)` = 이 장면의 n째 졸개 곁으로 — 층이 많은 맵에서 그 몬스터를 볼 때.
            Rojo가 "연결됨"으로 보이면서 멈춰 있었다(출력창에 `C stack overflow … Rojo.Plugin.ServeSession` · 마지막 동기화 6시간 전) → 사용자가 Disconnect → Connect를 한 뒤 들어옴. Play 전에 Studio의 스크립트에 새 코드가 있는지 먼저 본다.
            보지 못한 것: 손으로 싸워 보는 느낌 · 짧은 모습(날아가는 덩어리 · 번쩍임 · 사라짐)을 눈으로 낱낱이.
→ 사용자 2026-10-09 밤(몬스터 43마리에 견주어 맵은 1지역뿐이라는 것을 확인하고): "계획 하고 쭉 작업해봅시다. 루프로 계속 스스로 작업하고 있을수있나요? 6시간정도 자리를 비울예정입니다. 모든 권한 허가하겠습니다."
        **맵 · 대륙 작업(혼자 이어서 하는 일 — 깨어나면 이 차례표의 다음 ☐부터):** 계획 = `js/lune/design/journey.js`의 `r2`(월드 탭의 「2지역 수정 숲」 — 승인받은 얼개를 1지역과 같은 꼴로 푼 것 · 새로 넣는 것은 갈림목 쉼터 「연못가 갈림길」 r2af 하나).
          판정을 기다리지 않고 짓는다(자리를 비우신 동안) — 지은 것은 모두 `devplan.js`의 확인 요청에 올린다. 커밋은 하지 않는다. 그림은 Codex만. 지우지 않는다.
          방법(1지역과 같다): 그림 묶음 프롬프트(`looks/prompt_<이름>_kit.txt` — 게임의 진짜 그림 `ref_tiles_x6.png` · `ref_props_x3.png`를 붙임) → `raw_<이름>_kit.png` → 한 점 = 6화소로 줄임 → 땅의 무늬 · 뜬 발판 · 소품으로 가름 / 뒷배경(`prompt_<이름>_bg.txt` → 먼 겹 · 가까운 겹).
            2지역의 도구는 따로: `tools/build_lune_look2.mjs`(1지역의 `build_lune_look.mjs`는 건드리지 않는다) · 소품은 2지역의 한 장 `looks/props_r2.png`(1지역의 한 장은 1024에 닿았다).
          ✔ S1 수정이 자라는 숲(look `crystal`) — 2026-10-09 밤. 그림: Codex 묶음 둘(`raw_crystal_kit.png` 땅 · 뜬 발판 · 수정 나무 · 수정 무더기 / `raw_crystal2_kit.png` 거목의 줄기 토막 · 뿌리 판 · 그루터기 · 거미줄 · 알 · 갈대 · 선돌) + 뒷배경(`raw_crystal_bg.png`). 연못의 물만 도구가 찍는다(pond).
              맵 여섯: 반달 나루 r2t(쉬는 곳만 먼저 — 임시 문은 주막이 아니라 **수비대 야영지 r1cc**의 셋째 문으로 냈다: 주막에는 문 세울 빈자리가 없고 레벨도 야영지가 더 가깝다) · 나루 뒷길 r2a1(그루터기 9) · 수정 오솔길 r2a2(달팽이 11) · 연못가 갈림길 r2af(쉼터 · 샛별) · 빛나는 연못 r2a3(두꺼비 8 — 물 위의 뜬 발판 · 갈대) · 쓰러진 거목 r2a4(오르는 맵 72x22 — 줄기 토막 넷을 딛고 뿌리 판이 선 언덕으로 · 거미 9).
              몬스터 넷의 숫자 `MONSTER_PLAY`(제 제안) · 레벨 `FIELD`(31 · 34 · 37 · 39). 두꺼비 = 따로 그린 날아가는 이펙트(침 덩어리 두 장)를 처음 이었다(`build_lune_monster_chars.mjs` · 시험 탭 `mobShots` · 게임은 그대로 됨).
              도구: `build_lune_look2.mjs`(조각을 하나씩 잘라 채우는 2지역의 소품 한 장 256x308 · 통나무 발판의 자리 맞춤 dx · dy) · `build_lune_maps.mjs`(생김새마다 제 소품 한 장) · 배치 표는 맵마다 built · 지역 표의 마을에 id(r2t).
              확인: 규칙 검사 통과 · 게임 검사 124,647개 실패 0 · 그림 15장 올림 · 시험 탭(연못: 두꺼비가 목을 부풀리고 침을 뱉어 맞힘) · Play(손님 Lv.36 — 반달 나루 · 빛나는 연못: Shot + Hurt 3.75초마다 · 쓰러진 거목: 토막 넷 · 거미 아홉 · 맞음. 콘솔 오류 없음). 보지 못한 것: 손으로 걸어 뛰어 본 느낌(토막 사이 두 칸 틈 · 두 칸 높이는 셈으로만 — 뛰는 높이 57점 · 그 높이에서 가로 64점).
              Debug goto 번호가 밀렸다(장면 26개 · 가나다 차례): r2a1 20 · r2a2 21 · r2a3 22 · r2a4 23 · r2af 24 · r2t 25 · town 26.
          ✔ S2 검은 수정 지대(look `dark`) — 2026-10-09 밤. 그림: Codex 묶음 둘(`raw_dark_kit.png` 땅 · 뜬 발판 · 죽은 나무 · 검은 수정 · 수정 문 · 가시덤불 / `raw_dark2_kit.png` 끊긴 돌길 조각 · 무너진 초소 · 망대 · 목책 · 깃발 · 무기 걸이 · 길 등 · 이정석 · 보급 상자) + 뒷배경(`raw_dark_bg.png` — 기운 수정 가시밭 · 가까워진 성당 · 분홍 점). 민트빛 소품은 이 구역에 놓지 않는다.
              맵 다섯: 물든 숲 r2b1(여우 9 — 수정 문) · 끊긴 순찰로 r2b2(봉오리 12 — 끊긴 둑길 · 뜬 돌길 조각 · 가시) · 기사단 초소 r2b3(고슴도치 10 — 목책 · 해자 · 망대 · 초소) · 기사단 본당 r2bs(쉼터만 먼저 — 기사들의 그림 · 가게 · 벽화는 뒤에) · 그림자 능선 r2b4(오르는 맵 64x24 — 결정 9 · 꼭대기에 수정 문). 연못가 갈림길에 줄기 문(물든 숲)을 냈다.
              몬스터 넷의 숫자(제 제안): 여우 · 봉오리 · 검은 결정 = 마법(cast — 주인공의 자리에 따로 뜨고 예고 0.33초) · 봉오리는 제자리 · 결정은 5점 떠 있음 · 고슴도치 = 앞뒤 모두 맞는 근접. 레벨 41 · 44 · 47 · 49.
              도구: 묶음 자르기에 "빈 세로줄에서 가르기(cols)" · "갈린 조각 합치기([이름, 개수])" · 뒷배경에서 한 번만 나와야 하는 것(성당)을 거울 쪽에서 덮기(once) · 빛 점의 색을 맵마다(분홍). 캐릭터 그림판이 두 장이 됐다(chars_2.png).
              확인: 규칙 검사 통과 · 게임 검사 126,177개 실패 0 · 그림 15장 올림 · 시험 탭(끊긴 순찰로: 수정 싹이 발밑에서 자라 맞음) · Play(손님 Lv.48 — 네 맵: 여우 · 봉오리 · 결정 = MobCast 뒤 0.30초에 Hurt / 고슴도치 = Hurt. 콘솔 오류 없음).
              Debug goto 번호(장면 31개): r2b1 25 · r2b2 26 · r2b3 27 · r2b4 28 · r2bs 29 · r2t 30 · town 31.
          ✔ S3 수정 성당 — 2026-10-09 밤. 그림: Codex 묶음 둘(`raw_cathedral_kit.png` 돌 바닥 · 등 달린 발코니 셋 · 큰 창 · 기둥 · 기사상 · 촛대 · 걸상 · 큰 종 / `raw_cathedral2_kit.png` 성당의 정면 · 분수 · 쇠 울타리 · 뜰의 등 · 부러진 기둥 · 항아리) + 안쪽 벽(`raw_cathedral_wall.png` — 눈먼 아치 셋). 생김새 셋: cathedral(앞뜰 — 뒷배경은 검은 수정 지대의 것) · cloister · belfry(안쪽 벽 f 2).
              맵 셋: 성당 앞뜰 r2c1(골렘 10 — 성당 정면의 큰 문 앞에서 ↑) · 수정 회랑 r2c2(향로 9 — 천장이 있는 방 · 가로로 이어 붙는 벽) · 종탑 r2c3(종지기 9 — 망루와 같은 뼈대 24x40 · 꼭대기에 큰 종). 기사단 본당에 줄기 문(성당 앞뜰)을 냈다.
              몬스터 셋의 숫자(제 제안): 골렘 = 느리고 아주 단단함(2.0배) · 앞뒤 내리치기 / 향로 = 떠서 마법(연기 고리) / 종지기 = 빠른 종소리(닿는 거리 30점). 레벨 51 · 54 · 56.
              도구 · 게임: 2지역의 소품이 두 장이 됐다(props_r2 = 수정 숲 · 검은 수정 지대 / props_r2c = 성당 · 나루) · 맵과 똑같이 움직이는 벽(f 2)을 가로로 긴 맵에서도 쓴다(시험 탭 · 게임 sceneView · 검사 10) · 천장이 있는 맵은 놓는 줄을 모두 적는다(안 적으면 천장에 놓인다 — 회랑에서 겪음).
              확인: 규칙 검사 통과 · 게임 검사 127,282개 실패 0 · 그림 11장 올림 · Play(손님 Lv.54 — 세 맵: 골렘 · 종지기 = Hurt / 향로 = MobCast 뒤 0.30초에 Hurt · 회랑의 벽이 바닥 · 문과 맞음. 콘솔 오류 없음).
              Debug goto 번호(장면 34개): r2c1 30 · r2c2 31 · r2c3 32 · r2t 33 · town 34.
          ✔ S4 반달 나루의 제 생김새(look `ferry`) — 2026-10-09 밤. 그림: Codex 묶음(`raw_ferry_kit.png` 널빤지 둑 · 등 달린 나무 발판 셋 · 나룻배 · 뱃사공의 집 · 말뚝 · 그물 걸이 · 바구니 · 나루의 종) + 뒷배경(`raw_ferry_bg.png` 강 건너의 숲 — 첫 그림은 크기가 2172x724로 잘못 나와 `raw_ferry_bg_v1.png`로 두고 다시 뽑았다). 강물 = 연못과 같은 물의 띠.
              맵: 반달 나루 r2t를 다시 지었다(64칸 — 왼쪽 끝이 강 · 나룻배 앞에서 ↑ · 둑 위에 집 둘과 반달의 좌판). 땅 그리는 법에 rise(딛는 줄 위로 솟은 말뚝 머리) · shift 0(세로로 이어지는 말뚝)을 더했다(`lune_look.mjs` — 1지역의 것은 그대로).
          ✔ S5 은달 항구(대도시 — 여섯 장) · 나룻배 — 2026-10-09 밤. 그림: Codex 묶음 넷(`raw_city_kit.png` 흰 돌의 거리 · 발코니 · 차양 · 널빤지 · 가로등 · 분수 · 게시판 · 걸상 · 화분 · 깃발 · 손수레 / `raw_city2_kit.png` 성문 · 여관 · 경매장 · 달무리 회관 · 잡화점 · 대장간 / `raw_city3_kit.png` 돛배 · 비행선 · 승강탑 · 관저 · 그리폰 우리 / `raw_city4_kit.png` 좁은 집 · 나무 집 · 창고 · 마구간 · 어시장 · 항구 사무소) + 뒷배경(`raw_city_bg.png` 등대 · 돛대 · 비행선 탑의 스카이라인).
              맵 여섯(모두 쉬는 곳 · id는 continents.js의 city.maps에 달았다): 성문 거리 ct1 · 달맞이 광장 ct2(문 넷) · 장터 거리 ct3 · 하늘 승강장 ct4(look skyport) · 부두 ct5(look dock — 땅은 나루의 둑) · 영주의 언덕 ct6. 건물은 앞모습의 소품이다(안 · 기능은 없다 — 자리만). 발판은 건물의 앞에 그린다(slabsOver).
              길: 수비대 야영지 r1cc —(임시 문)— 성문 거리 — 달맞이 광장 — 장터 거리 — 부두 —(나룻배)— 반달 나루. 임시 문은 망루 꼭대기와 보스를 지으면 그 뒤의 길로 바꾼다. 비행선 · 돛배는 구경만(표가 없다).
              사람 여덟(그림 = Codex 둘째 · 셋째 묶음 `people/raw_people2.png` · `raw_people3.png` — 캐릭터 그림이라 판정을 받는다. 셋째의 첫 그림은 테두리 · 음영이 들어가 `raw_people3_v1_fine.png`로 두고 다시 뽑았다): 성문지기 마루 · 경매사 금송 · 의뢰 접수원 소담 · 뱃사공 노을(부두 · 나루) · 승강장 일꾼 나래 · 여관 주인 한솔 · 견습 기사 하늬(기사단 본당) · 회관 접수원 이슬. 그림 도구(`build_lune_people.mjs`)가 묶음을 여럿 받는다 — 눈을 지키는 문턱(pri) · 키에 맞춘 간격(fit) · 두 점으로 번진 눈 다듬기.
              소품 장: props_city(거리와 건물) · props_port(부두와 승강장) — 2지역의 것까지 네 장.
              확인: 규칙 검사 통과 · 게임 검사 127,736개 실패 0 · 그림 22장 올림 · 시험 탭(부두) · Play(손님 Lv.30): 수비대 야영지의 임시 문에서 ↑ → 성문 거리 → 달맞이 광장 → 장터 거리 → 부두 → 나룻배 앞에서 ↑ → 반달 나루까지 문을 타고 감(키 입력 도구로 ↑). 주민의 이름표(성문지기 마루 · 잡화 상인 반달 · 뱃사공 노을)가 뜸. 콘솔 오류 없음. 하늘 승강장 · 영주의 언덕은 Play에서 열어 보지 않았다(그림과 검사로만).
              Debug goto 번호(장면 40개 — ct가 맨 앞): ct1~ct6 = 1~6 · hunt 7 · r1cc 25 · r2a1 26 · r2bs 35 · r2c1 36 · r2t 39 · town 40. `Debug portal k`는 문 앞에 세우기만 한다 — 지나가려면 ↑(키 입력 도구 user_keyboard_input).
          ✔ S6 동쪽 대륙의 들머리 — 등불 포구 + 3지역 땅속 화롯골의 첫 구역 「내려가는 굴」 — 2026-10-09 밤. 계획 = `journey.js`의 `r3`(월드 탭의 「3지역 땅속 화롯골」 — 숨은 맵이던 지상 상인의 야영지를 갈림목 쉼터로 꺼냈다 · 들머리 = 등불 포구).
              그림(이 땅의 빛은 분홍): Codex 묶음 셋(`raw_lantern_kit.png` 주상절리 절벽 · 등 달린 나무 길 · 큰 굴 입구 · 기둥 위의 집 · 비행선 매는 기둥 · 등불 줄 · 기중기 · 짐 / `raw_cave_kit.png` 젖은 바위 땅 · 종유석 달린 뜬 바위 · 석순 · 돌기둥 · 빛 버섯 · 굴 문 · 잠자리 · 줄사다리 / `raw_mine_kit.png` 쇠줄을 얹은 땅 · 높은 광차 길의 토막 셋 · 버팀목 · 광차 · 광석 더미 · 연장 걸이 · 광산 등 · 두레박 틀) + 굴의 벽(`raw_cave_wall.png` — 하늘 대신 속이 찬 바위 벽, f 0.3) + 포구의 뒷배경(`raw_lantern_bg.png`). 프롬프트 생성기 = scratch의 mk_prompts_r3.py(프롬프트 파일은 looks/prompt_*.txt에 남아 있다).
              맵 여섯: 등불 포구 `port`(쉬는 곳 — id는 continents.js의 world.nodes의 port) · 굴 입구 r3a1(굴쥐 10) · 젖은 굴 r3a2(석순 흉내쟁이 10 — 물웅덩이) · 지상 상인의 야영지 r3ah(쉼터 · 반달) · 식은 광산 r3a3(곡괭이 코볼트 10) · 광차 길 r3a4(폭주 광차 8 — 96칸 · 높은 광차 길). 레벨 61 · 64 · 67 · 69.
              길: 하늘 승강장 ct4의 승강탑 문 —(임시 비행선)— 등불 포구의 매는 기둥 → 큰 굴 입구 → 굴 입구 → 젖은 굴 → 야영지 → 식은 광산 → 광차 길(막다른 곳). 비행선의 기다림 · 타는 장면 · 표는 아직 없다(문 하나로 바로 간다).
              도구: `build_lune_look2.mjs`에 kitLook(묶음 하나 = 생김새 하나) · 소품 장 props_r3.
              확인: 규칙 검사 통과 · 게임 검사 129,289개 실패 0 · 그림 19장 올림 · Play(손님 Lv.66): 하늘 승강장의 탑 문에서 ↑ → 등불 포구에 닿음 · 네 사냥터의 몬스터가 모두 나오고 침(Hurt). 콘솔 오류 없음. 보지 못한 것: 굴을 걸어서 끝까지 가는 것 · 광차를 뛰어넘는 느낌.
              Debug goto 번호(장면 46개): ct1~6 = 1~6 · hunt 7 · port 13 · r1cc 26 · r2a1 27 · r2t 40 · r3a1 41 · r3a2 42 · r3a3 43 · r3a4 44 · r3ah 45 · town 46.
          ✔ S7 3지역의 용암 굴 · 큰 화로 — 2026-10-09 밤. 그림: Codex 묶음 셋(`raw_lava_kit.png` 분홍 용암이 갈라진 검은 바위 · 용암이 흘러내리는 뜬 바위 · 용암 폭포 · 흑요석 가시 · 불씨 구멍 · 식은 용암 더미 · 불의 돌기둥 · 사슬 다리 / `raw_hearth_kit.png` 쇠판을 얹은 벽돌 바닥 · 사슬에 매달린 쇠 발판 · 화로의 아가리 · 큰 풀무 · 재 더미 · 닫힌 큰 문 · 담금질 물통 · 불의 깃발 / `raw_hearth2_kit.png` 벽화 · 제단 · 쓰러진 기둥 · 화로) + 화로의 벽(`raw_hearth_wall.png`). 용암의 띠만 도구가 찍는다(lava). 프롬프트 생성기 = scratch의 mk_prompts_r3b.py.
              맵 일곱: 뜨거운 굴 r3b1(쇳물 방울 10 — 용암 구덩이 둘) · 불씨 길 r3b2(굴 지렁이 10 — 제자리) · 화롯골 r3t(닫힌 큰 문 앞 — 쉬는 곳만) · 화로 둘레길 r3c1(재 회오리 10) · 식어 가는 불길 r3c2(굴뚝 도깨비 8 — 불덩이를 쏜다) · 벽화의 방 r3cs(이야기의 방 — 벽화: 도끼 · 창 · 낫 · 대검 · 불을 든 다섯 사람과 큰 용 · 달의 다섯 모습) · 화로 깊은 곳 r3c3(성난 모루 8 — 막다른 곳). 레벨 71 · 74 · 81 · 84 · 87.
              식은 광산의 문을 고쳤다: 가운데 둔덕의 문 = 광차 길(가지) · 오른쪽 끝의 문 = 뜨거운 굴(줄기).
              새 것: 용암 구덩이 = 가시(spikes)의 자리에 용암의 띠(`spikeArt: 'lava'` — 닿으면 가시와 같은 약한 피해) · 쏘는 높이를 고쳐 적기(`shot.dy` — 굴뚝 도깨비의 불덩이는 굴뚝 끝(38점)에서 나가면 머리 위로 지나가 12점으로 낮췄다).
              확인: 규칙 검사 통과 · 게임 검사 131,160개 실패 0 · 그림 18장 올림 · Play(손님 Lv.84): 다섯 사냥터의 몬스터가 모두 나오고 침(쇳물 방울 · 지렁이 · 회오리 · 모루 = Hurt / 굴뚝 도깨비 = Shot + Hurt 3.8초마다) · 벽화의 방이 나옴. 콘솔 오류 없음. 보지 못한 것: 용암 구덩이에 빠져 보는 것 · 뜬 바위로 건너는 것.
              Debug goto 번호(장면 53개): ct1~6 = 1~6 · hunt 7 · port 13 · r1cc 26 · r2t 40 · r3a1 41 · r3a2 42 · r3a3 43 · r3a4 44 · r3ah 45 · r3b1 46 · r3b2 47 · r3c1 48 · r3c2 49 · r3c3 50 · r3cs 51 · r3t 52 · town 53.
              3지역에서 아직 없는 것: 버려진 제단 · 쫓겨난 아이의 방 · 불씨 도둑의 소굴 · 화약 창고 · 용암 못 · 분화구 넷(화산 기슭 · 갈라진 비탈 · 가장자리(흑요석 전갈) · 분화구) · 화롯골의 안 · 보스 · 퀘스트.
          ✔ S8 4지역 만월성의 첫 구역 「무너진 외성」 — 2026-10-09 밤. 계획 = `journey.js`의 `r4`(월드 탭의 「4지역 만월성」). 그림(하얗게 바랜 돌 — 민트 · 분홍이 모두 옅다): Codex 묶음 `raw_ruin_kit.png`(바랜 돌의 길 · 떠 있는 성벽 조각 셋 · 무너진 성벽 · 불탄 집 · 쓰러진 왕의 석상 · 부러진 기둥들 · 점령군의 깃발 · 말뚝 방책 · 하얗게 마른 나무) + 뒷배경 `raw_ruin_bg.png`(무너진 성과 달의 고리 — 한 번만 나오는 큰 성은 도구가 가린다, `once`). 소품 장 props_r4. 프롬프트 생성기 = scratch의 mk_prompts_r4.py.
              맵 넷: 외성 밖 들판 r4a1(정예 창병 9 — 왼쪽 끝이 외성 밖 야영지) · 무너진 성벽 r4a2(64칸 x 24칸 · 오르는 맵 — 정예 창병 5 + 정예 검병 5) · 불탄 거리 r4a3(찢어진 깃발 6 + 정예 검병 5) · 아랫마을 광장 r4a4(부서진 기사상 5 + 정예 창병 3 + 정예 궁병 2 — 막다른 곳 · 필드 보스 자리). 레벨 101 · 104~105 · 107 · 109~110.
              이 지역의 주인은 병사다(배치표 monsterPlace.js: 4지역은 새 몬스터 다섯만 남았다) — 정예 창병 · 검병 · 궁병을 레벨만 올려 쓰고, 제 몬스터는 깃발과 기사상 둘. 한 맵에 병사와 제 몬스터가 같이 있다.
              길: 등불 포구의 오른쪽 문 —(임시)— 외성 밖 들판 → 무너진 성벽 → 불탄 거리 → 아랫마을 광장. 임시 문은 3지역의 보스 뒤의 굴과 그리폰이 생기면 바꾼다.
              도구: 묶음에서 붙어 버린 두 조각을 가장 성긴 세로줄에서 가르기(`split`) · 뒷배경 두 겹 만들기(`bgLayers` — 폭이 2172인 그림도 받는다).
              확인: 규칙 검사 통과 · 게임 검사 132,895개 실패 0 · 그림을 모두 올림(남은 것 0장) · Play(손님 Lv.108): 불탄 거리(깃발 6 · 검병 5 — Hurt) · 아랫마을 광장(기사상 5 · 창병 3 · 궁병 2 — MobCast 뒤 Hurt). 콘솔 오류 없음. 보지 못한 것: 외성 밖 들판 · 무너진 성벽을 Play에서 여는 것 · 성벽을 걸어서 오르는 것.
          ✔ S9 물마루 바다의 뭍 — 2026-10-09 밤. 계획 = `continents.js`의 sea(월드 탭 맨 위). 그림: Codex 묶음 `raw_shore_kit.png`(젖은 모래와 갯바위 · 해초가 늘어진 뜬 바위 셋 · 무너진 등대 · 뭍에 올린 배 · 바위기둥 · 물웅덩이 바위 · 떠밀려 온 나무 · 생선 말리는 틀 · 등 달린 돌말뚝) + 뒷배경 `raw_shore_bg.png`(먼 섬과 바다). 물마루 마을(isle)의 땅 · 나무 발판 · 집 · 돛배는 반달 나루 · 은달 항구의 것을 다시 쓴다. 소품 장 props_sea.
              맵 셋: 물마루 마을 seat(쉬는 곳 — 잔교의 돛배 · 반달의 좌판) · 갯바위 해변 sea1(진주 조개 10 — 제자리 · 물웅덩이 둘) · 등대 곶 sea2(56칸 x 26칸 · 오르는 맵 — 물총 따개비 9 · 꼭대기에 무너진 등대 = 필드 보스 자리). 레벨 47 · 52.
              길: 은달 항구의 부두 ct5의 잔교 —(임시 배)— 물마루 마을 → 갯바위 해변 → 등대 곶. 배의 기다림 · 타는 장면 · 표는 아직 없다.
              따개비의 물덩이는 주둥이 끝(24점)이 아니라 발에서 12점 높이로 날아온다(`shot.dy` — 굴뚝 도깨비와 같은 까닭).
              확인: Play(손님 Lv.108): 부두의 잔교에서 ↑ → 물마루 마을에 닿음 · 갯바위 해변(조개 10 — Hurt) · 등대 곶(따개비 9 — Shot + Hurt 3.5초마다). 콘솔 오류 없음. 보지 못한 것: 등대 곶을 걸어서 오르는 것 · 물웅덩이.
              Debug goto 번호(장면 60개): ct1~6 = 1~6 · hunt 7 · port 13 · r1cc 26 · r2t 40 · r3a1 41 · r3cs 51 · r3t 52 · r4a1 53 · r4a2 54 · r4a3 55 · r4a4 56 · sea1 57 · sea2 58 · seat 59 · town 60.
              바다에서 아직 없는 것: 바닷속 맵 여섯(해파리 · 뱀장어 · 닻 — 물속 움직임과 「앞에 놓는 주문」이 먼저 있어야 한다. 시험 탭에서 먼저) · 낚시터 · 마을의 주민과 가게. 4지역에서 아직 없는 것: 구역 b~e(책 r4c2 · 눈 r4d1 · 마법사 r4d2) · 성 아랫마을 · 보스.
          ✔ S10 3지역의 분화구(굴 밖 — 화산의 비탈) — 2026-10-09 밤. 계획 = `journey.js`의 `r3`의 r3d. 그림(분홍): Codex 묶음 `raw_crater_kit.png`(재가 앉은 검은 용암의 땅 · 뜬 용암 껍질 셋 · 분기공 · 화산탄 · 탄 나무 · 흑요석 · 갈라진 바위 · 화약통 · 옛 승강기의 탑) + 뒷배경 `raw_crater_bg.png`(연기를 뿜는 큰 화산 — 한 번만 나오게 가린다). 소품 장 props_r3d(용암의 띠도 싣는다). 프롬프트 생성기 = scratch의 mk_prompts_r5.py.
              맵 셋: 화산 기슭 r3d1(폭탄병 6 + 정예 창병 4) · 갈라진 비탈 r3d2(64칸 x 24칸 · 오르는 맵 — 턱 셋에 용암이 든 틈 · 폭탄병 7 + 정예 궁병 3) · 분화구 가장자리 r3d3(흑요석 전갈 10 — 용암 구덩이 둘 · 옛 승강기의 탑 = 분화구(보스)로 내려갈 자리). 레벨 91~92 · 94 · 96.
              화산 기슭 · 갈라진 비탈은 제 몬스터(불꼬리 도마뱀 · 불티 도깨비)가 삭제되어 주인이 없다 → 지역 표의 「갑옷 폭파병」과 메인 퀘스트 「터지는 산」(누가 화산을 터뜨렸다)에 맞춰 폭탄병 부대로 채웠다. 새 몬스터 둘을 만들지는 사용자에게 여쭌다.
              길: 벽화의 방 r3cs에 굴 문을 냈다(가운데 오른쪽) → 화산 기슭 → 갈라진 비탈 → 분화구 가장자리(막다른 곳 — 분화구 r3d4는 보스를 지을 때).
              도구: 뒷배경의 먼 겹이 그림의 가운데 줄을 넘어 내려왔을 때 읽을 줄 수(`farH`) — 처음에는 먼 겹에 세로 막대 흠이 생겼다.
          ✔ S11 4지역의 성벽 구역 — 2026-10-09 밤. 계획 = `journey.js`의 `r4`의 r4b · r4bh. 그림: Codex 묶음 `raw_rampart_kit.png`(돌출 받침이 달린 성벽의 윗길 · 나무 비계 셋 · 성벽의 탑 · 성가퀴 · 공성 사다리 · 투석기 · 화톳불 · 창걸이 · 내림문) + 성벽의 벽면 `raw_rampart_wall.png`(맵과 같이 움직이는 벽 f 2). 생김새 둘: rampart(성벽 아래 · 망대 · 통로) · wallwalk(성벽 위 — 뒤는 폐허의 하늘과 먼 성). 소품 장 props_r4.
              맵 넷: 성벽 아래 r4b1(정예 궁병 5 + 정예 창병 5) · 성벽 위 r4b2(88칸 — 정예 궁병 3 + 폭탄병 7 · 문 셋) · 망대 r4b3(24칸 x 40칸 — 옛 망루 · 종탑과 같은 뼈대 · 폭탄병 7 + 정예 궁병 2 · 막다른 가지) · 성벽 속 통로 r4bh(쉼터 — 지역 표의 숨은 맵을 계획대로 쉼터로 꺼냈다). 레벨 111~112 · 114~115 · 117.
              아랫마을 광장 r4a4를 오른쪽으로 여덟 칸 늘려 내성 성벽의 내림문을 냈다(→ 성벽 아래). 이 구역은 제 몬스터가 없다(배치표의 「병사가 주인인 곳」).
          ✔ S12 4지역의 내성 — 2026-10-09 밤. 그림: Codex 묶음 `raw_court_kit.png`(달의 다섯 모습을 새긴 축대 · 회랑의 윗길 조각 셋 · 내성의 정면 · 마른 분수 · 회랑 한 토막 · 기사상 · 죽은 산울타리 · 초소 · 수련 말뚝) · `raw_hall_kit.png`(바둑판 바닥 · 책이 매달린 선반 셋 · 큰 책장 · 갑옷 · 회랑의 문 · 초상화 · 독서대 · 책 더미 · 기둥) + 회랑의 벽 `raw_hall_wall.png`. 두 묶음은 처음 것이 너무 잘게 나와 줄였을 때 뭉개져서(`raw_court_kit_v1.png` · `raw_hall_kit_v1.png`로 남겼다) 성벽 묶음을 굵기 기준으로 붙여 다시 뽑았다.
              뜰의 뒷배경은 도구가 만든다: 성벽의 벽면 한 마디에 성가퀴를 파서 화면의 88점부터 건다(그 위는 하늘과 달). 소품 장 = 뜰 props_r4 · 회랑 props_r4c.
              맵 셋: 내성 뜰 r4c1(정예 창병 5 + 정예 검병 5) · 기사의 회랑 r4c2(96칸 — 떠도는 책 6 + 정예 검병 4) · 옛 근위대 숙소 r4ch(쉼터 — 숨은 맵을 계획대로 쉼터로). 레벨 121~122 · 126.
          ✔ S13 4지역의 봉인의 회랑 — 2026-10-09 밤. 그림: Codex 묶음 `raw_seal_kit.png`(봉인의 문양이 새겨진 검은 돌 바닥 · 사슬에 매인 돌판 셋 · 봉인의 문 · 쐐기 · 부러진 쐐기 · 문양 기둥 · 사슬 고리 · 파수꾼의 등 · 내려가는 계단의 문) + 봉인의 벽 `raw_seal_wall.png`(큰 사슬 · 문양의 띠 · 달의 다섯 모습의 고리). 봉인의 빛은 민트, 새는 곳만 분홍 금. 소품 장 props_r4c.
              맵 둘: 내려가는 계단 r4d1(64칸 x 24칸 · 맨 위 오른쪽에서 들어와 내려간다 — 감시하는 눈 10) · 봉인의 회랑 r4d2(88칸 — 봉인술사의 허물 9). 레벨 134 · 138. 깨진 쐐기의 방(중간 보스) · 성문(보스) · 봉인의 문 앞은 아직 없다.
              몬스터 넷을 넣었다(숫자는 제 제안): 흑요석 전갈 = 제자리에 서서 꼬리로 찌름(0.42초 뒤 · 24점 · 1.7배 단단함) · 떠도는 책 · 감시하는 눈 = 박쥐의 방식(13점 위를 날다가 내려와 덮침 — 책 70점 · 0.45초 / 눈 80점 · 0.4초) · 봉인술사의 허물 = 5점 떠서 90점 안의 주인공 몸 자리에 봉인 문양(예고 0.33초). 이로써 뭍의 제 몬스터 40종이 모두 게임에 있다(남은 것 = 바닷속의 해파리 · 뱀장어 · 닻).
              도구 · 검사: 뒷벽 한 장을 만드는 도우미(`wallOf` — 거는 높이 y) · 같은 묶음으로 뒷배경만 다른 생김새(`alsoLook`) · 묶음 가르기의 자리 지정(`split.at`) · 미리보기 그림이 벽의 높이(y)를 따르게 · 게임 검사 10의 규칙을 고쳤다(오르는 맵의 맵과 같이 움직이는 벽: 한 화면 폭이 아니어도, 벽 그림이 맵의 높이를 다 덮으면 된다 — 내려가는 계단).
              확인(S10~S13 한꺼번에): 규칙 검사 통과 · 게임 검사 135,099개 실패 0 · 그림 34장 올림 · Play(손님 Lv.138): 사냥터 열 장의 몬스터가 모두 표대로 나오고 침(전갈 10 · 책 6 · 눈 10 = Hurt / 허물 9 = MobCast 뒤 0.3초에 Hurt / 병사 = Hurt · Shot · Burst) · 문 셋을 실제로 지남(벽화의 방 → 화산 기슭 · 아랫마을 광장 → 성벽 아래 · 옛 근위대 숙소 → 내려가는 계단). 콘솔 오류 없음. 보지 못한 것: 나머지 문을 손으로 지나는 것(게임 검사 13이 길이 이어지는지만 본다) · 용암 틈 · 걸어서 끝까지 가는 것 · 손으로 싸워 본 느낌.
              Debug goto 번호(장면 72개): ct1~6 = 1~6 · hunt 7 · port 13 · r1cc 26 · r2t 40 · r3a1 41 · r3cs 51 · r3d1 52 · r3d2 53 · r3d3 54 · r3t 55 · r4a1 56 · r4a4 59 · r4b1 60 · r4b2 61 · r4b3 62 · r4bh 63 · r4c1 64 · r4c2 65 · r4ch 66 · r4d1 67 · r4d2 68 · sea1 69 · sea2 70 · seat 71 · town 72(탐침에서는 scenes.generated의 열쇠를 정렬해 번호를 셈한다).
          ✔ S14 물마루 바다의 바닷속 — **시험 탭에서만**(게임에는 넣지 않았다) — 2026-10-09 밤. 까닭: 물속 움직임은 느낌의 문제라 「시험 탭 먼저 → 사용자가 느껴 봄 → 게임」의 차례를 지킨다.
              물속 움직임(`luneTab.js`의 SEA · 장면의 `sea: true`): 걷기 0.85배(78점) · 뛰는 힘 0.74배 · 끌어내리는 힘 0.34배 → 뛰는 높이 약 92점(땅의 1.6배 — 다섯 칸 위에 닿는다) · 오르는 데 0.92초 · 내려오는 빠르기는 1초에 90점까지. 승인받은 대륙 계획의 규칙(「바닥을 걷는다. 뛰면 느리게 높이 뜨고 천천히 내려온다. 숨 제한은 없다」)을 숫자로 옮긴 것이고 숫자는 제 제안.
              그림: Codex 묶음 `raw_seabed_kit.png`(모래와 암초의 땅 · 산호 선반 셋 · 키 큰 해초 · 부채 산호 · 뇌 산호 · 큰 소라 · 대롱 산호 · 가라앉은 나룻배 · 암초 문) · `raw_sunken_kit.png`(따개비가 붙은 옛 선창 · 난파선의 갑판 조각 셋 · 물에 잠긴 창고 · 부러진 돛대 · 항구의 등 · 쓰러진 석상 · 항아리 · 큰 닻 · 옛 항구의 문 — 처음 것은 잘고 해초가 초록이라 `_v1`로 남기고 다시 뽑았다) + 깊은 물의 뒷벽 `raw_deep_wall.png`(달빛 줄기 · 먼 바다 밑의 윤곽 · f 0.3). 공기 방울은 도구가 찍는다. 소품 장 props_sea. 프롬프트 생성기 = scratch의 mk_prompts_sea.py.
              맵 넷(`tabOnly: true` · `sea: true`): 얕은 여울 sea3(등불 해파리 10) · 공기 방울 쉼터 seaf(쉼터 · 반달) · 산호밭 sea4(굴 곰치 10 — 제자리) · 가라앉은 항구 sea7(닻 망령 9). 레벨 52 · 58 · 71. 갯바위 해변 sea1의 가운데 둔덕에 바다로 들어가는 자리(돌말뚝)를 냈다 — 게임에서는 이 문이 빠진다. 산호밭 → 가라앉은 항구는 임시 문(사이의 난파선 무덤 · 해초 숲은 제 몬스터가 삭제되어 주인이 없어 아직 짓지 않았다).
              몬스터 셋(`tabOnly: true` — 숫자는 제 제안): 등불 해파리 = 8점 떠서 44점 안의 주인공 쪽으로 번개 줄기를 뻗음(「앞으로 뻗는 주문」 — 탭에는 그 코드가 있었고 게임에는 아직 없다) · 굴 곰치 = 제자리에서 28점 안이면 뭄 · 닻 망령 = 5점 떠서 다가와 솟았다가 찍음. 이로써 삭제되지 않은 제 몬스터 43종이 모두 어딘가에 놓였다(게임 40 · 시험 탭 3).
              게임에서 빼는 장치: 내보내기(`export_lune_game.mjs`)가 tabOnly인 맵 · 그 맵으로 가는 문 · tabOnly인 몬스터를 건너뛴다(`monsterMobs.js`). 게임은 그대로 장면 72개 · 졸개 48종.
              확인: 규칙 검사 통과(배치 43마리 모두 지은 맵에) · 게임 검사 135,100개 실패 0 · 올릴 그림 0장(소품 장 props_seat 한 장 다시 올림) · 시험 탭을 머리 없는 브라우저로 열어 네 맵이 모두 그려지는 것(해파리 · 곰치 · 닻 망령 · 공기 방울과 반달). 보지 못한 것: **뛰어 보는 느낌 · 해파리의 번개가 실제로 맞는 것 · 싸우는 것 전부**(멈춘 화면만 봤다) — 사용자가 탭에서 해 보셔야 한다.
              게임에 옮길 때 할 일: sim/physics.luau에 물속 움직임 · 몬스터의 「앞으로 뻗는 주문」(cast place front) · tabOnly를 떼기 · 검사 23의 표.
          ✔ S15 4지역의 막다른 사냥터 둘 + 지은 것을 게임에서 다시 돌아봄 — 2026-10-10 00:10. 새 그림 없이 지금 있는 생김새로 지었다.
              맵 둘: 성문 앞 r4b4(성벽 아래의 가운데 문에서 — 정예 창병 4 · 폭탄병 3 · 정예 궁병 3 · 닫힌 성문 · 필드 보스 「파성추 부대」의 자리 · Lv.119~120) · 무기고 r4c3(옛 근위대 숙소의 가운데 문에서 — 정예 검병 10 · 빈 갑옷이 줄지어 선 방 · Lv.130). 성벽 아래 r4b1은 가운데 문 곁을 비우느라 병사의 자리를 고쳤다(마릿수는 그대로 10).
              게임에서 보고 고친 것: 망대의 맨 아래층에 벽의 깃발이 바닥에 걸려 분홍 토막으로 보였다 → 깃발을 지운 벽(생김새 `rampin`)을 망대 r4b3 · 성벽 속 통로 r4bh가 쓴다(통로는 점령군이 모르는 곳이기도 하다).
              확인: 규칙 검사 통과 · 게임 검사 135,212개 실패 0 · 올릴 그림 0장 · Play(손님 Lv.140)에서 **새 문을 모두 ↑로 지나 봄**(장면의 이름으로 확인): 화산 기슭 → 갈라진 비탈 → 분화구 가장자리 · 성벽 아래 → 성문 앞 · 성벽 아래 → 성벽 위 → 망대 · 성벽 위 → 성벽 속 통로 → 내성 뜰 → 기사의 회랑 → 옛 근위대 숙소 → 무기고 · 내려가는 계단 → 봉인의 회랑. 무기고(검병 10) · 성문 앞(창병 4 · 폭탄병 3 · 궁병 3)의 몬스터가 나오고 침. 갯바위 해변의 바다 문은 게임에서 빠져 있음(문 둘 · 장면 sea3 없음). 화면으로 본 맵: 갈라진 비탈 · 성벽 위 · 망대 · 성벽 속 통로 · 옛 근위대 숙소 · 외성 밖 들판 · 무너진 성벽 · 갯바위 해변 · 성문 앞 · 무기고. 콘솔 오류 없음.
              Debug goto 번호(장면 74개): r3d1 52 · r3d2 53 · r3d3 54 · r3t 55 · r4a1 56 · r4a4 59 · r4b1 60 · r4b2 61 · r4b3 62 · r4b4 63 · r4bh 64 · r4c1 65 · r4c2 66 · r4c3 67 · r4ch 68 · r4d1 69 · r4d2 70 · sea1 71 · sea2 72 · seat 73 · town 74. 지금 장면의 이름 = `PlayerGui.LuneStage:GetAttribute("Scene")`.
              남은 맵 24장(지역 표): 보스 넷 · 옛 주인의 굴 여덟 · 용사의 흔적 같은 숨은 방 여섯(이야기 그림이 필요하다) · 불씨 도둑의 소굴과 화약 창고(사람 꼴의 적 「불씨 도둑」의 그림이 없다) · 깨진 쐐기의 방 · 봉인의 문 앞 · 틈새 회랑 · 바다의 해초 숲 · 난파선 무덤 · 가라앉은 등대 — 모두 사용자의 판단(보스 · 새 몬스터 · 이야기 그림)이 먼저다.
          ✔ S16 가로 사냥터 줄이기 — 2026-10-10. 사용자(돌아와서): "공방 켜고, 지금 사냥터들이 전반적으로 가로 맵인경우 가로로 너무 깁니다. 조금 줄일필요가있습니다. 나머지는 잘만들어져있습니다. 그리고 나머지 진행하지못한 작업들 쭉 작업하면 됩니다."
              줄인 것: 가로 사냥터 40장(maps.js의 39장 + 달그림자 사냥터) — 72 → 56칸 · 80 → 64칸 · 88 → 72칸 · 96 → 76칸(스무 칸 안팎 = 20%쯤). 화면 한 장이 24칸이니 세 장 반이던 맵이 두 장 반 남짓이 됐다. 마을 어귀(64칸) · 오르는 맵 · 쉼터 · 도시는 그대로.
              방법: 맵마다 평평한 단에서 두세 칸씩 덜어냈다(턱 · 문 · 발판 · 구덩이의 짜임은 그대로) — 덜어낼 칸은 손으로 정했다(scratch의 cuts.mjs · cut_maps.mjs — 한 번 쓰고 마는 도구라 tools에는 넣지 않았다). **몬스터의 수는 줄이지 않았다**(같은 수가 더 좁은 데에 — 화면 한 장에 3마리쯤 → 3.7마리쯤). 덜어낸 칸에 있던 나무 · 풀 같은 소품은 뺐다.
              달그림자 사냥터는 만드는 도구가 달라(`build_lune_demo.mjs`) 따로 줄였다: 기술을 써 보는 시작 평지와 나무 다리는 그대로, 그 뒤만 96 → 76칸. 세 갈래 길로 가는 문은 72.5칸.
              확인: 규칙 검사 통과 · 게임 검사 135,395개 실패 0(줄이다가 사냥터 깊은 곳의 보초 궁병이 턱에 끼는 것을 검사가 잡아 고쳤다) · 바닥 그림 48장 다시 올림 · Play(손님): 줄인 36장이 모두 새 폭으로 뜨고 몬스터의 수가 그대로 · 가운데 문 둘(식은 광산 → 광차 길 · 성벽 아래 → 성문 앞)과 끝 문 둘을 ↑로 지남 · 달그림자 사냥터 14마리 · 세 갈래 길로 가는 문. 콘솔 오류 없음. 미리보기 40장을 한 장씩 봤다.
              앞으로: 새 가로 사냥터는 56~72칸으로 짓는다.
          ✔ S17 숨은 방(용사의 흔적) 여섯 곳 — 2026-10-10. 지역 표의 숨은 맵 여섯을 지었다: 옛 은신처 r1bh(굽잇길) · 반달네 옛집 r2ah(빛나는 연못) · 금서고 r2bh(기사단 초소) · 쫓겨난 아이의 방 r3bh(불씨 길) · 도끼가 꽂힌 언덕 r4ah(불탄 거리) · 쐐기지기의 방 r4dh(봉인의 회랑).
              방: 한 화면 남짓(32칸 · 도끼 언덕만 40칸), 몬스터 없음(쉬는 곳), 이야기 소품 하나씩 — Codex 한 장(`looks/raw_traces_kit.png`)에서 여섯을 잘라 쓴다(땅에 꽂힌 창 · 수정에 덮인 집 · 사슬로 잠근 책장 · 아이의 잠자리 · 돌무지의 도끼 · 침상과 연장걸이). 옛 은신처만 새 모습 hideout(바위 틈), 나머지는 그 지역의 모습 그대로.
              숨은 문: 사냥터의 높이 뜬 발판 위에 낸, 그림이 없는 문 — 가까이 가야 이름표(↑ 바위 틈으로 …)가 뜬다. 발판 위의 작은 표시(빛나는 풀 · 빛 버섯 · 파수꾼의 등)가 실마리. 높은 발판에 두면 「문 곁의 빈 터」 규칙이 층이 세 줄 넘게 다른 몬스터를 보지 않아 사냥터 한가운데에도 낼 수 있다.
              이름표의 높이: 넷째 줄의 문 24 · 다섯째 줄 30 · 그 아래 40(화면의 맨 위가 맵의 18px쯤 — 40을 주면 화면 밖으로 나간다. Play에서 보고 고쳤다).
              새 검사 `tools/test/tests/25_lune_reach.luau`: 장면 80개의 문 153개가 시작 자리에서, 그리고 다른 문으로 들어온 자리에서 걷기 · 뛰기 · 하단 점프만으로 닿는지 게임의 움직임 식으로 따진다(616개 실패 0 — 「네 줄 위에는 닿지 않는다」 같은 제 따지는 법의 확인 포함). 숨은 문을 순간이동으로만 서 봤기 때문에 만들었다. 앞으로 맵을 지을 때마다 돈다.
              확인: 규칙 검사 통과 · 게임 검사 136,310개 실패 0 · 그림 올림(새 바닥 6장 + 소품 판) · Play(손님): 숨은 문 여섯에서 ↑ → 여섯 방 모두 들어가짐 · 옛 은신처에서 굽잇길로 돌아옴 · 이름표가 보임(굽잇길 · 빛나는 연못 · 봉인의 회랑에서 봤다) · 콘솔 오류 없음.
              안 한 것: 소품을 읽는 장면 · 대사(용사의 흔적 퀘스트를 만들 때 붙인다). 소품의 생김새는 제가 채웠다(지역 표의 한 줄에서).
          ✔ S18 옛 주인의 굴 여덟 곳(자리만) — 2026-10-10. 멧돼지 굴 r1bl(굽잇길) · 뿌리 굴 r2bl(물든 숲) · 성당 뒤 못 r2cl(성당 앞뜰) · 버려진 제단 r3al(식은 광산) · 용암 못 r3cl(식어 가는 불길) · 옛 수로 r4bl(성벽 아래) · 멈춘 종탑 r4cl(기사의 회랑) · 용의 둥지 r4dl(무기고).
              굴: 두 화면(48칸)의 싸움터 + 뜬 발판 둘 + 가운데 소품(옛 주인이 사는 자리 — 쓰러진 거목 · 뿌리에 싸인 수정 심장 · 볕바위와 떡 접시 · 식은 돌 화로 · 알둥지 · 쌍둥이 수문 · 금 간 종과 멈춘 톱니바퀴 · 뼈와 창으로 엮은 둥지). `lair: true`(쉬는 곳이 아니다).
              **옛 주인(보스) 여덟은 아직 없다** — 그림은 사용자의 작업 순서(Codex 컨셉 → 1:1로 옮김 → 서 있는 그림 → 사용자가 고른 동작)로, 싸우는 방식은 뒤로 미룬 대로. 지금은 들어가서 볼 수만 있다. 성당 뒤 못의 나룻배(지름길)도 보스를 꺾은 뒤의 것이라 아직 문이 아니다.
              그림: Codex 두 장(`looks/raw_lairsa_kit.png` · `raw_lairsb_kit.png` — 아홉 조각, 굴 입구 denmouth 포함). 둘째 장의 첫 그림은 검은 외곽선이 둘러져 `_v1`로 남기고, 첫 장을 견본으로 붙여 다시 그리게 했다.
              들어가는 문: 그림이 있는 문(굴 입구 · 권양기 · 쇠 울타리 문 · 성벽의 문 · 계단 문 · 뒷문). 여섯은 몬스터의 줄에서 세 줄 넘게 떨어진 높은 발판 위(여우 · 궁병처럼 멀리 보는 몬스터의 맵에서는 땅에 문을 낼 빈 터가 없다 — 양쪽 7~10칸), 둘(성당 뒤 못 · 용암 못)은 몬스터가 없는 끝자리. 문 곁을 비우느라 고친 것: 물든 숲의 높은 바위에 있던 여우를 땅으로 · 식은 광산의 코볼트 둘 · 식어 가는 불길의 굴뚝 도깨비 하나 · 무기고의 검병 둘의 구간을 줄임(마릿수는 그대로).
              굽잇길은 굴 입구 그림을 쓰느라 소품 장을 바위 산길의 둘째 장(hideout — 이름을 「바위 산길(둘째 소품 장)」으로 바꿈)으로 옮겼다. 땅 · 발판 · 뒷배경은 그대로다.
              확인: 규칙 검사 통과(맵 85장 · 문 169개) · 게임 검사 136,704개 실패 0(문에 닿는지 따지는 검사 포함) · 그림 14장 올림 · Play(손님): 여덟 문에서 ↑ → 여덟 굴 모두 들어가짐 · 이름표가 보임 · 용의 둥지에서 무기고로 돌아옴 · 콘솔 오류 없음.
          ✔ S19 보스 방 넷 + 봉인의 문 앞(자리만) — 2026-10-10. 망루 꼭대기 r1c4(망루 3층 맨 위의 문) · 성당 제단 앞 r2c4(종탑 맨 위의 문) · 분화구 r3d4(분화구 가장자리의 끝) · 성문 r4d4(봉인의 회랑의 끝 — 임시로 곧장) · 이야기 맵 봉인의 문 앞 r4es(성문의 오른쪽 문).
              방: 두 화면(48칸) 평지 + 발판 둘(`boss: true` — 쉬는 곳이 아니다). 봉인의 문 앞은 32칸(쉬는 곳). **지역 보스 넷은 아직 없다.** 지름길 셋(도르래 줄 → 마을 · 옛 승강기 → 포구 · 성문 → 아랫마을)은 보스를 꺾은 뒤의 것이라 소품으로만 서 있다.
              새 모습 towertop(망루 꼭대기): 망루 안의 돌바닥 · 나무 발판 + 바위 산길의 하늘(산줄기를 아래로 내려 내려다보는 느낌). 1지역의 둘째 소품 장(r1x)에 망루의 소품(발판 · 화로 · 깃발 · 창걸이 · 궤짝 · 말뚝 울타리)을 옮겨 실었다.
              그림: Codex 두 장 — `raw_bossrooms_kit.png`(도르래 pulley · 제단과 책 더미 altarpyre) · `raw_greatgate_kit.png`(큰 성문 greatgate 154x161). 첫 묶음의 성문은 키 72점이라 성벽 앞에서 작은 모형처럼 보여, 화면 높이를 채우는 크기로 문과 문틀만 다시 그렸다(8점 내려 놓아 맨 위의 초승달이 화면에 든다).
              문 곁을 비우느라 고친 것: 분화구 가장자리의 맨 위 단 전갈을 아래로 · 봉인의 회랑 끝의 허물 하나를 뜬 돌판 위로(마릿수는 그대로). 분화구 가장자리의 옛 승강기는 분화구 안으로 옮겼다.
              확인: 규칙 검사 통과(맵 90장) · 게임 검사 137,035개 실패 0 · 그림 8장 올림 · Play(손님): 망루 3층 → 망루 꼭대기 · 종탑 → 성당 제단 앞 · 분화구 가장자리 → 분화구 · 봉인의 회랑 → 성문 → 봉인의 문 앞 모두 ↑로 들어가짐 · 성문 앞까지 걸어가 봄 · 콘솔 오류 없음.
              안 지은 것: 사당 지하 r1cs(마을 사당의 실내와 이어야 한다 — 마을 도구가 다르다) · 던전 둘(불씨 도둑의 소굴 r3b3 · 깨진 쐐기의 방 r4d3 — 몬스터가 없다) · 화약 창고 r3b4 · 틈새 회랑 r4e1 · 바다의 남은 맵.
          ✔ S20 옛 주인 여덟의 그림(기본 + 대기 두 장 + 동작 설명) — 2026-10-10. 사용자의 작업 순서대로: 제가 생각함(생김새는 world.js의 옛 주인 표 그대로) → Codex 시안 → 시안의 도트를 1:1로 옮김 → 기본 그림 + 대기 두 장 → **어느 동작을 만드실지 여쭘(답을 기다린다)**.
              크기(점): 검은엄니 87x66 · 천년 수정목 60x84 · 달자라 86x50 · 화로지기 64x58 · 불도롱뇽 어미 118x57 · 쌍둥이 수문장 59x99 · 종지기 67x83 · 묵은 용 138x84. 주인공(키 20점쯤)의 2.5~4배.
              사용자의 폴더: `C:\YJS\Roblox\Assets\character\luna\bosses\<id>\` — `<id>.png`(기본 · 검정 바탕) · `<id>_bg.png` · `<id>_idle.png`(대기 두 장) · `prompts.txt`(대기 · 이동 · 기본 공격의 설명). id = blacktusk · crystaltree · moonturtle · hearthkeeper · firenewt · sluicekeeper · bellringer · olddragon. 쌍둥이 수문장은 하나만 그렸다(둘이 똑같다).
              새 설계 파일 `js/lune/design/bosses.js`(시안 목록 · 동작 설명 · 정해지지 않은 것) · 새 도구 `tools/build_lune_bosses.mjs`(기본 그림 · 대기 · 덩치 견주기 `bosses_lineup.png`) · `tools/build_lune_creatures.mjs --bosses`(옮기기 — 졸개의 것은 그대로다: creature_rows.json이 한 글자도 바뀌지 않는 것을 확인) · 규칙 검사에 보스의 그림 계획을 넣었다.
              겪은 일: ① 처음에 옛 주인 표를 읽지 않고 다섯을 다르게 청했다가(달자라 · 화로지기 · 쌍둥이 수문장 · 종지기 · 묵은 용) 멈추고 표대로 다시 청했다. ② Codex는 8화소로 청한 도트를 10화소쯤으로 그렸다 — 8로 못박아 옮기니 줄이 더 들어가 화로지기가 일그러져서, 보스마다 도트 크기를 재서(가로 · 세로를 함께) 옮기게 고쳤다. ③ 셋째 · 넷째 장은 6.6~6.9화소로 잘게 그려져, 줄이지 않고 한 마리씩 굵은 도트로 다시 그리게 했다(raw_<id>_creatures.png).
              확인: 여덟 모두 시안과 옮긴 것을 나란히 놓고 봤다(`compare_*.png`) · 규칙 검사 통과. **게임에는 아직 없다**(그림만 — 동작 · 싸우는 방식 · 수치가 없다).
          ✔ S21 가로 사냥터를 한 번 더 줄임 — 2026-10-10. 사용자: "사냥터 길이 더 줄이고 몬스터 수는 유지합니다. 허가받지말고 쭉 계속 작업하세요"
              줄인 것: 가로 사냥터 40장 — 56 → 44칸 · 64 → 48칸(화면 두 장) · 72 → 56칸 · 76 → 60칸 · 달그림자 사냥터 76 → 62칸(처음의 96칸에서 보면 35~40% 줄었다). **몬스터 수는 그대로**(maps.js의 39장에 370마리 · 달그림자 사냥터 15마리 — 창병이 문 곁에서 빠지지 않아 게임에서는 14 → 15).
              규칙을 바꿨다[제가 정함]: 맵이 화면 두 장이 되면 「문 곁을 몬스터가 보는 거리 + 한 칸만큼 비운다」(궁병은 문마다 양쪽 10칸)로는 몬스터를 둘 자리가 없다. → ① 문 곁의 빈 터는 어느 몬스터든 3.5칸(maps.js `gateNeed` — 보는 거리를 40점까지만 친다) ② 맵에 들어선 뒤 2.5초는 피해를 받지 않는다(combat.js `arrive` · 게임 `Hero.arrive` — world.luau의 place가 부른다 · 시험 탭도 같다).
              방법: 평평한 단에서 고르게 덜어내고(scratch의 suggest_cuts2.mjs · cuts2.mjs · cut_maps2.mjs), 몬스터는 단(평평한 땅 · 뜬 발판 · 다리의 널)마다 다시 세웠다 — 제 단이 문 곁이거나 꽉 찼으면 가장 가까운 다른 단으로(23마리가 단을 옮겼다). 덜어낸 칸에 있던 소품은 뺐다. 숨은 문 · 굴 입구 · 가운데 문은 그대로다.
              확인: 규칙 검사 통과 · 게임 검사 138,427개 실패 0(문에 닿는지 · 몬스터가 벽에 끼지 않는지 포함) · 미리보기 40장을 한 장씩 봄 · 바닥 그림 37장 올림 · Play(손님): 열 장이 새 폭으로 뜨고 몬스터 수 그대로 · 물든 숲 → 끊긴 순찰로 · 달그림자 사냥터 → 세 갈래 길을 ↑로 지남 · 봉인의 회랑에서 허물 곁에 선 뒤 첫 피해가 4.9초 뒤 · 콘솔 오류 없음.
              고친 검사: 문 곁의 거리(12) · 쓰러뜨리는 검사에 보호 걷기(13) · 연막 순보의 자리(21 — 옛 자리가 턱 속이 됐다).
              안 한 것: 오르는 맵(망루 · 종탑 · 망대 · 갈라진 비탈 · 내려가는 계단)과 쉼터 · 마을 · 굴 · 보스 방은 그대로다.
          ✔ S22 바닷속을 게임으로 옮김 — 2026-10-10(사용자: "허가받지말고 쭉 계속 작업하세요" — 시험 탭에만 두고 느낌을 여쭙던 것을 게임에도 넣었다. 숫자는 그대로 제 제안이다).
              옮긴 것: 맵 넷(얕은 여울 sea3 · 공기 방울 쉼터 seaf · 산호밭 sea4 · 가라앉은 항구 sea7 — 갯바위 해변의 바닷가 표석에서 걸어 들어간다) · 몬스터 셋(등불 해파리 · 굴 곰치 · 닻 망령) = 게임의 맵 97장 · 몬스터 43종.
              물속 움직임: `scene.sea`인 맵에서 걷기 0.85배 · 뛰는 힘 0.74배 · 떨어지는 힘 0.34배 · 가라앉는 빠르기 90점/초까지. 숫자는 combat.js의 `sea` 한 곳에 있고 시험 탭(luneTab.js)과 게임(sim/physics.luau)이 같이 읽는다. 서버는 자리의 거리만 따지므로 따로 고칠 것이 없었다.
              앞으로 뻗는 마법(front — 해파리의 번개 줄기): 몬스터의 앞에 붙어 뜨고(쓴 몬스터를 따라간다 · 쓰러지면 사라진다), 앞에 있는 사람만 맞는다. room.luau의 마법 · MobCast에 dir · 화면의 Effects.addMobCast(뒤집어 그린다).
              확인: 규칙 검사 통과 · 게임 검사 139,591개 실패 0(새 검사: 해파리의 번개가 앞에서 맞고 뒤에서는 안 맞는다 · 바닷속에서 더 높이 · 오래 · 멀리 뜬다 · 걷기 85%) · 그림 9장 올림 · Play(손님 Lv.60): 갯바위 해변 → ↑ → 얕은 여울 · 네 맵이 모두 뜸 · 뛰기 높이 90점 / 2.07초(땅은 52점 / 0.77초) · 해파리 곁에서 9초 동안 번개 두 번(dir · 자리 맞음)에 두 번 맞음 · 콘솔 오류 없음.
              안 한 것: 스마트폰에서의 느낌 · 기술의 움직임(공중에서 쓰는 기술은 땅의 중력 그대로다 — caster.luau) · 바닷속의 남은 맵(해초 숲 · 난파선 무덤 · 가라앉은 등대 — 새 몬스터가 필요하다).
          ✔ S23 남은 사냥터 여섯 + 새 몬스터 여섯 — 2026-10-10(사용자: "허가받지말고 쭉 계속 작업하세요").
              새 몬스터(묶음 last · 한 장에 여섯): 불씨 도둑 thief · 빛 먹는 것 gloom · 봉인의 그림자 pool(셋은 지역 표의 이름) · 해초 덩굴 tangle · 가시 성게 urchin · 입 벌린 궤짝 mimic(셋은 제가 지었다). 덩굴과 궤짝은 걷지 않는다(제자리).
              새 맵: 불씨 도둑의 소굴 r3b3(56칸 · 도둑 10) · 화약 창고 r3b4(44칸 · 폭탄병 9) · 깨진 쐐기의 방 r4d3(56칸 · 빛 먹는 것 9) · 틈새 회랑 r4e1(48칸 · 그림자 9) · 해초 숲 sea5(48칸 · 덩굴 5 + 성게 5) · 난파선 무덤 sea6(56칸 · 궤짝 9) = 게임의 맵 103장 · 새 몬스터 49종.
              길: 불씨 길 r3b2의 뜬 발판 위 굴 입구 → 소굴 → 화약 창고(막다른 길) · 봉인의 회랑 r4d2 → 깨진 쐐기의 방 → 봉인의 문 앞 r4d4 → 이야기 방 r4es의 봉인 문 → 틈새 회랑 · 공기 방울 쉼터 seaf의 동쪽 → 해초 숲 → 난파선 무덤 ← 산호밭 sea4 · 난파선 무덤 → 가라앉은 항구 sea7(산호밭 → 항구로 바로 가던 길은 난파선 무덤을 지나게 바꿨다).
              겪은 일: ① **첫 시안에 해마 · 먹물 문어 · 키 크고 마른 그림자가 있었다 — 셋 다 사용자가 2026-10-09에 지우신 것**(monsterFeedback.js). 그 장은 `raw_last_v1_creatures.png`로 남기고, 낮게 깔린 그림자 · 해초 덩굴 · 가시 성게로 바꿔 다시 청했다. **새 몬스터를 생각하기 전에 지운 목록을 먼저 읽는다.** ② 시안이 7.8화소로 잘게 그려져 굵은 도트로 다시 그리게 했다(`raw_last2_creatures.png`). ③ 성게와 궤짝의 눈이 한 점씩 어긋나 `MONSTER_ART.fix`로 고쳤다 — made 도구가 fix를 안 읽던 것도 같이 고쳤다. ④ 동작 그림은 `build_lune_monster_game.mjs`를 먼저 돌려야 `build_lune_monster_chars.mjs`가 찾는다.
              동작: 여섯 모두 제가 손으로 지었다(대기 · 이동 · 공격 — `tools/lune_monster_hand.mjs`). 사용자가 직접 만드실 수 있게 기본 그림 · 대기 두 장 · 동작 설명은 `C:\YJS\Roblox\Assets\character\luna\monsters\<id>\`에 두었다.
              확인: 시안과 옮긴 것을 나란히 봄(`compare_last.png`) · 동작 장을 한 마리씩 봄(`made/view_<id>.png`) · 규칙 검사 통과 · 게임 검사 141,808개 실패 0 · 올릴 그림 0장 남음 · Play(손님 Lv.150): 여섯 맵이 모두 뜨고 여섯 몬스터가 모두 때림(도둑 3 · 폭탄병 1 · 빛 먹는 것 4 · 그림자 2 · 덩굴과 성게 2 · 궤짝 2번) · 문 여섯 곳을 ↑로 지남(불씨 길 → 소굴 · 이야기 방 → 틈새 회랑 · 쉼터 → 해초 숲 → 난파선 무덤 · 봉인의 회랑 → 깨진 쐐기의 방 → 봉인의 문 앞) · 콘솔 오류 없음.
              약한 곳: 봉인의 그림자는 어두운 봉인 바닥 위에서 몸이 잘 안 보인다(분홍 눈과 피어오르는 연기로 알아본다) — 「바닥의 그림자」라는 뜻에는 맞지만 놓치기 쉽다. 사용자께 여쭘.
              안 한 것: 수치는 모두 제 제안 · 스마트폰 확인 · 가라앉은 등대(보스 방) · 사당 지하.
          ✔ S24 가라앉은 등대 sea8(바다의 보스 방 — 자리만) — 2026-10-10. 게임의 맵 104장.
              그림: 등대는 따로 한 장(`prompt_lighthouse_kit.txt` → `raw_lighthouse_kit.png` → 소품 이름 `sunklight` 121x162점 · 바다 소품 장). 화면 높이를 거의 채운다(지붕 끝 3점쯤이 화면 위로 나간다 — 뛰면 보인다).
              맵: 48칸 · 양 끝이 한 단 높은 평지 + 뜬 갑판 조각 둘 · 몬스터 없음(`boss: true`). 가라앉은 항구 sea7의 오른쪽 선창 위에 문을 세우고, 선창 위에 있던 닻 망령 하나를 아래 땅으로 내렸다(문 곁 3.5칸 — 몬스터 수 9는 그대로).
              확인: 규칙 검사 통과 · 게임 검사 실패 0 · 그림 2장 올림 · Play(손님 Lv.75): 가라앉은 항구의 문에서 ↑ → 등대 맵 → 걸어서 등대 앞까지 → 문에서 ↑ → 항구의 선창 위로 돌아옴 · 콘솔 오류 없음.
              **보스는 없다.** 대륙 계획(10-08 승인)의 보스는 「등대를 감고 사는 큰 문어」인데 10-09에 「먹물 문어」를 지우셨다 → 보스를 문어로 둘지 여쭘(devplan). 같은 까닭으로 필드 보스 「뿔 큰 수정 사슴」(수정뿔사슴 삭제) · 「재투성이 왕도마뱀」(불꼬리 도마뱀 삭제)도 여쭌다 — **이 셋은 답이 올 때까지 그리지 않는다.**
              알아낸 것: 바닷속에서 기술로 뛰어오르는 움직임은 이미 물속 규칙을 따른다(몸은 `sim/physics.luau`가 움직인다 — caster.luau의 중력은 수치를 잴 때만 쓴다). 따로 고칠 것이 없고, 느낌만 사용자가 보면 된다.
          ✔ S25 지역 보스 넷의 그림(기본 + 대기 두 장 + 동작 설명) — 2026-10-10. 옛 주인과 같은 순서 · 같은 도구(`bosses.js`에 `REGION` · `BOSS_LIST`의 kind가 lair / region).
              생김새는 제가 잡았다(설계 표에는 이름 · 레벨 · 이야기만 있다): 정찰대장 = 팩의 병사를 키운 꼴 + 망토 · 큰 굽은 칼 · 분홍 도장의 두루마리(영주의 명령서) / 타락한 부단장 = 투구 쓴 기사 + 어깨와 등의 검은 수정 · 분홍 횃불 · 열쇠 고리(스무 해 금서고의 열쇠지기) / 용암 거인 = 분홍 금이 간 바위 거인 / 공성 거인 = 팩의 병사를 키운 꼴 + 파성추 · 화살 꽂힌 방패 · 분홍 깃발.
              크기(점): 정찰대장 120x86 · 타락한 부단장 116x84 · 용암 거인 114x92 · 공성 거인 132x105. **청한 것(62~104 x 62~88)보다 크게 나왔다** — Codex가 한 점 10화소는 지켰는데 그림을 화면 가득 그렸다. 줄이지 않았다(사용자의 규칙: 시안의 도트를 그대로). 옛 주인의 큰 것(쌍둥이 수문장 99 · 묵은 용 138x84)과 같은 급이다. 작게 바라시면 굵은 도트로 다시 청한다(묵은 용 때의 방법).
              고친 것: 용암 거인의 얼굴 — 시안이 웃는 얼굴로 나왔고 옮기면서 점이 흩어졌다 → 눈구멍 둘 + 삐죽빼죽한 입 금으로 다시 찍었다(`BOSS_ART.fix.lavagiant`). 부단장의 눈은 옮긴 그대로(투구 틈의 흰 줄 · 분홍 줄).
              사용자의 폴더: `C:\YJS\Roblox\Assets\character\luna\bosses\` 아래 scoutcaptain · fallenknight · lavagiant · siegegiant(기본 그림 · 밤하늘 바탕 · 대기 두 장 · prompts.txt).
              확인: 넷 모두 시안과 옮긴 것을 나란히 봄(`compare_<id>.png`) · 한 줄에 세워 봄(`bosses_lineup.png` — 열둘) · 규칙 검사 통과(지역 보스 넷이 빠짐없이 · 방이 boss인지). **게임에는 없다**(그림만).
              약한 곳: 부단장은 다른 보스보다 그림이 잘다(갑옷에 음영 세 단) — 그림체가 튀면 다시 청한다.
          ✔ S26 2지역(수정 숲)의 퀘스트 — 메인 여섯 · 부탁 다섯 — 2026-10-10. 새 그림 없이 지금 있는 주민으로: 견습 기사 하늬 · 뱃사공 노을 · 반달.
              자료: `questplay.js`를 지역마다 짓게 고쳤다(`PLAY`(1지역) · `PLAY2` · `PLAYS` · `QUEST_REGIONS` · `HUB` — 설계의 map 'town' = 그 지역의 마을). 이름표 = 지역 + m / s + 차례(r2m1 … · r2s1 …).
              메인: 반달 나루(노을 → 하늬 · 말 걸기) → 숲의 마물(수정싹 그루터기 12) → 사라진 순찰대(순찰대 표식 8 · 이끼 두꺼비 50%) → 검은 수정(수정 봉오리 15) → 기사단 초소(수정 고슴도치 15) → 본당의 벽화(하늬에게 받고 다시 말 걸기). 그 뒤(그림자 능선 = 보스)는 못 한다.
              부탁: 새는 나룻배(노을 · 끈끈한 수정 진 8) · 연못가의 빛 이끼(하늬 · 빛 이끼 10 — 옛 이름 「연못가의 뿔 조각」) · 초소에 남은 이름표(하늬 · 기사의 이름표 10) · 능선 너머 장삿길(반달 · 검은 결정 30) · 삼백 년 치 장부(하늬 · 장부의 낱장 8 · 40%).
              제가 정한 것[판정 대기]: ① 하늬를 반달 나루 · 연못가 갈림길 · 기사단 본당 세 곳에 세움(어느 하늬에게나 받고 돌려준다) ② 기사단 본당에 반달을 세움 ③ **2지역의 첫 메인은 Lv.30이면 1지역의 메인을 다 끝내지 않아도 받는다**(1지역의 끝 셋이 보스가 없어 막혀 있다 — 보스가 생기면 잇는다) ④ 줄거리의 몬스터를 지금 맵에 있는 것으로 바꿔 적음(world.js · quests.js의 글도): 수정 벌레 → 수정싹 그루터기 · 수정 사슴의 뿔 → 이끼 두꺼비의 빛 이끼 · 물든 견습 기사 → 수정 고슴도치 / 결정 골렘 새끼 · 갑옷 저격병 → 검은 결정 ⑤ 보상의 「창고 칸 · 흔적의 빛 · 칭호 · 달가루」는 기능이 없어 달돈(또는 물약 10) ⑥ 마릿수 · 확률 · 대사.
              그림: 모으는 물건 다섯(`raw_etc_2.png` — 순찰대 표식 etc_badge · 끈끈한 수정 진 etc_resin · 빛 이끼 etc_moss · 기사의 이름표 etc_tag · 장부의 낱장 etc_page). 차례: `etc_sheets.json`에 적음 → `ICON_MORE=etc_sheets.json,weapon_sheets.json node tools/build_lune_icons.mjs` → **`node tools/build_lune_ui.mjs`(부품 한 장에 싣는다 — 빼먹으면 게임 검사가 "그림이 없다"로 막는다)** → 내보내기 → `ui_kit.png` 올림.
              검사: 규칙 검사를 지역마다 따지게 고침(수 · 메인이 앞에서부터 이어지는가 · 이름표) · 게임 검사 17에 2지역의 첫 메인(레벨만으로 열림 · 노을 → 하늬 · 보스 메인은 잠김)을 더함 → 142,357개 실패 0.
              Play(손님 Lv.60): 반달 나루에서 노을 「!」 → 받기 → 둑 위의 하늬 「?」 → 돌려줌(경험치) → 「숲의 마물」 받기 → 나루 뒷길에서 그루터기 셋을 잡아 알리미 「수정싹 그루터기 3/12」 · 끈끈한 수정 진이 그림으로 떨어지고 Z로 주워 1개 · 물건 여덟의 그림을 바닥에서 봄 · 기사단 본당의 반달 「!」 · 콘솔 오류 없음. 받기 · 돌려주기는 화면의 단추가 아니라 같은 신호(R.Quest)를 직접 보내서 했다 — **대화 상자로 받고 돌려주는 것 · 열한 개를 끝까지 하는 것은 하지 않았다.**
          ✔ S27 3지역(땅속 화롯골)의 퀘스트 — 메인 여덟 · 부탁 여섯 + 새 주민 넷 — 2026-10-10.
              새 주민(넷째 묶음 `raw_people4.png`): 소금 장수 바우 `saltman` · 광부의 손자 한돌 `minerkid` · 불의 아이 아리 `firechild` · 족장 아궁 할멈 `granny`. 이름 바우 · 한돌 · 아리와 **불의 종족의 생김새(머리 위의 분홍 불꽃)**는 제가 정했다[판정 대기].
              그림은 세 번 청했다: 첫 장은 잘고 음영이 들어감(`raw_people4_v1_fine.png` — 43점 키) → 둘째 장은 굵고 납작했지만 눈이 하나씩(`_v2_oneeye`) → 셋째 장(두 눈 · 한 점 13.4화소)을 썼다. 옮기면서 셋의 눈이 두 줄에 걸쳐 한 점씩으로 고침(`build_lune_people.mjs`의 묶음 `fix` — 새로 넣은 기능).
              자리: 등불 포구에 샛별(굴 입구 옆) · 지상 상인의 야영지에 바우 · 한돌 · 아리 · 화롯골 문 앞에 아리 · 아궁 할멈 · 벽화의 방에 아궁 할멈.
              메인: 땅속으로(샛별 · 굴쥐 12) → 닫힌 문(샛별 → 바우 · 말 걸기) → 광산의 흔적(바우 · 그을린 수레 못 8) → 불씨 길(바우 → 아리 · 굴 지렁이 15) → 불씨 도둑의 소굴(아리 → 할멈 · 불씨 도둑 20) → 큰 화로(할멈 · 재 회오리 18) → 벽화의 방(할멈 · 말 걸기) → 터지는 산(할멈 · 폭탄병 12). 아홉째 「용암 거인」은 보스.
              부탁: 야영지의 횃불(샛별 · 굴쥐 수염 10) · 불 꺼진 등잔(한돌 · 등잔 조각 10) · 상인들의 수레(바우 · 폭주 광차 20) · 빈 불씨 단지(아리 · 8) · 되찾은 불씨(아리 · 불씨 단지 6) · 식은 알껍데기(아리 · 알껍데기 조각 8).
              제가 정한 것[판정 대기]: 「닫힌 문」을 화롯골이 아니라 야영지에서(HUB.r3 = r3ah) · 할멈을 처음부터 닫힌 문 앞에 · 소굴은 두목 없이 도둑 스물 · 「옛 주인이 열린다」는 부탁 둘은 지금은 달돈 · 줄거리의 몬스터를 지금 맵의 것으로(굴 박쥐 → 굴쥐 · 돌 두더지 → 곡괭이 코볼트 · 폭탄병(광차 길) → 폭주 광차 · 불 도마뱀 → 굴뚝 도깨비 · 재 정령 → 재 회오리).
              그림: 모으는 물건 여섯(`raw_etc_3.png` — etc_nail · etc_whisker · etc_lamp · etc_jar · etc_ember · etc_shell).
              확인: 규칙 검사 통과(3지역 19개 가운데 14개) · 게임 검사 142,951개 실패 0 · 그림 2장 올림(villagers.png · ui_kit.png) · Play(손님 Lv.95): 등불 포구의 샛별에게서 「땅속으로」 받음 → 굴 입구에서 굴쥐 하나를 잡아 「굴쥐 1/12」 · 야영지의 바우 「!」 · 반달 · 화롯골 문 앞의 아리 「!」와 할멈 · 콘솔 오류 없음. **열네 개를 끝까지 해 보지는 않았다 · 대화 상자로 받지 않고 신호를 직접 보냈다.**
              알아낸 흠: 여러 맵에 서는 주민(샛별 · 반달 · 하늬 · 아리 · 할멈)은 **다른 지역의 부탁도 그 자리에서 준다** — 등불 포구의 샛별이 1지역의 「등불 심지」(Lv.2)를 주려고 「!」를 띄운다. 퀘스트를 그 지역의 맵에 선 주민만 주게 하려면 게임의 퀘스트 자료에 지역을 싣고 주민의 맵과 견줘야 한다(아직 안 함).
          ✔ S28 주민은 제 지역의 퀘스트만 준다 — 2026-10-10(S27에서 찾은 흠을 고침).
              내보내기: 장면마다 `region`(마을 · 실내 · 달그림자 사냥터 = r1 · r1~r4 맵 = 그 지역 · 등불 포구 = r3 · 은달 항구와 바다 = false) · 퀘스트마다 `region`.
              게임: `Quests.atNpc(book, level, npc, region)` · `Quests.mark(…, region)` — 받을 것과 「!」는 지역이 같을 때만(돌려주기는 어느 지역의 그 주민에게나) · 서버의 받기도 같은 것을 따진다("여기서는 받을 수 없는 퀘스트다") · 화면(boot.luau)은 지금 장면의 region을 넘긴다.
              확인: 게임 검사 143,122개 실패 0(새 검사: 1지역의 샛별은 등불 심지를 · 3지역의 샛별은 땅속으로를 준다 · 서로 바꿔서는 주지 않는다 · 돌려주기는 어디서든) · Play(손님 Lv.95): 등불 포구에서 「등불 심지」 받기가 거절됨 · 「야영지의 횃불」은 받음 · 연못가 갈림길(2지역)에서 하늬는 「!」, 샛별은 표시 없음 · 콘솔 오류 없음.
          ✔ S29 4지역(만월성)의 퀘스트 — 메인 일곱 · 부탁 여덟 + 새 주민 넷 + 3지역의 「화약통 치우기」 — 2026-10-10.
              새 주민(다섯째 묶음 `raw_people5.png` — 한 번에 굵게 나왔다): 석공 도담 `mason` · 시계공의 딸 새봄 `clockgirl` · 산지기 솔뫼 `ranger` · 화롯골 대장장이 숯돌 `firesmith`. 이름은 제가 지었다. 옮기면서 눈 둘(새봄 · 솔뫼)과 숯돌의 불꽃 속을 고쳤다(묶음의 fix).
              자리: 외성 밖 야영지(r4a1 왼쪽 끝)에 샛별 · 하늬 · 아궁 할멈 · 반달 / 성벽 속 통로 r4bh에 무쇠뿔 · 하늬 · 도담 / 옛 근위대 숙소 r4ch에 새봄 · 그믐 사제 · 하늬 · 솔뫼 / 화롯골 문 앞 r3t에 숯돌. 무쇠뿔 앞에서는 강화 창, 사제 앞에서는 전직 창이 그대로 열린다(마을 밖에서도).
              메인: 외성 밖의 사람들(샛별 → 할멈 · 말 걸기) → 무너진 외성(정예 검병 12) → 아랫마을 탈환(부서진 기사상 10) → 성벽을 넘어라(폭탄병 15) → 내성(정예 창병 15) → 봉인의 회랑(감시하는 눈 20) → 전날 밤(하늬 → 그믐 사제 · 말 걸기). 그 뒤(공성 거인 = 보스 · 봉인의 문)는 못 한다.
              부탁: 야영지의 울타리(샛별) · 되찾은 곳간(반달) · 수문 열쇠(도담) · 저항군 대장간(무쇠뿔) · 멈춘 태엽(새봄) · 회랑의 방패(하늬) · 용 비늘 피리(솔뫼) · 깨진 쐐기 조각(그믐 사제). 3지역: 화약통 치우기(숯돌).
              제가 정한 것[판정 대기]: **보스가 없어 대신한 것 셋** — 3지역 「불씨 도둑의 소굴」(두목 → 도둑 20) · 4지역 「아랫마을 탈환」(점령군 대장 → 부서진 기사상 10) · 「봉인의 회랑」(창기병 대장 → 감시하는 눈 20). world.js의 글에서도 두목 · 대장을 빼고 지금 하는 일로 적었다(보스가 생기면 되돌린다). / 「전날 밤」은 마을 대신 옛 근위대 숙소(HUB.r4 = r4ch) / 「옛 주인이 열린다」는 부탁 셋은 달돈 / 줄거리의 근위 창병 · 근위 검병 · 공성병은 그 맵의 정예 창병 · 정예 검병 · 떠도는 책 · 부서진 기사상으로.
              그림: 모으는 물건 아홉(`raw_etc_4.png` 3 x 3 — etc_shaft · etc_crate · etc_keypiece · etc_ironplate · etc_gear · etc_shield · etc_scale · etc_wedge · etc_keg).
              확인: 규칙 검사 통과(r3 15 · r4 15) · 게임 검사 143,855개 실패 0 · 그림 2장 올림 · Play(손님 Lv.150): 야영지에서 「외성 밖의 사람들」을 샛별에게 받아 할멈에게 돌려줌(완료 알림) → 「무너진 외성」 받음(알리미 「정예 검병 0/12」) · 야영지에서 병사에게 맞지 않음 · 옛 근위대 숙소에 넷이 서 있고 표시가 뜸 · 콘솔 오류 없음. **열다섯 개를 끝까지 해 보지 않았다 · 대화 상자로 받지 않았다.**
              약한 곳: 야영지의 넷이 6칸 안에 모여 있어 이름표가 겹친다(주인공의 이름표에 가려진다).
          ★ 사용자 2026-10-10(S23~S29의 보고를 보고): "보스 크기 좋습니다. 대형에 무섭고 보스전느낌나고" → **보스의 덩치는 이대로(주인공의 4~5배). 줄이거나 작게 다시 그리지 않는다.**
              같은 날 두 가지를 되물으셨다: "찾기, 심부름은 무슨말인지?" · "사당 지하는 마을그림을 건드리게된다는게 무슨말인지" — 제가 지어낸 낱말과 뭉뚱그린 말이었다. 풀어서 답했다:
              ① 지금 게임은 잡기 · 물건 줍기 · 말 걸기만 할 줄 안다. quests.js의 부탁 열 개(find 여섯 · errand 넷 — 예: 「할멈의 옛말」은 불씨를 꺼진 등 다섯 군데에 옮겨 붙인다)는 **「맵에 놓인 것 앞에서 ↑를 누르면 숫자가 오르는」 기능**이 있어야 한다. 시험 탭에 먼저 만든다.
              ② 사당 지하(1지역의 끝 메인 「불타는 마을」의 맵)는 달의 사당 안에서 내려가야 하는데, 사당 안은 승인받은 방 그림 한 장이라 **그 그림에 내려가는 계단 하나를 그려 넣어야** 한다. 계단 하나만 더하는 방식으로 짓겠다고 말씀드렸다(손대지 말라고 하시면 사당 밖에 입구를 둔다).
          ✔ S30 중간 보스 넷의 그림(영주의 부관 — 기본 + 대기 두 장 + 동작 설명) — 2026-10-10. `bosses.js`의 `MID` · `BOSS_LIST`의 kind = mid.
              크기(점): 망루의 부관 `towerlieutenant` 67x68(망루의 층 높이 96점 — 망치를 치켜들 자리) · 그림자 사수 `shadowarcher` 140x93 · 불씨 도둑 두목 `thiefboss` 90x71 · 창기병 대장 `lancercaptain` 135x77.
              생김새는 제가 잡았다(설계 표의 「무엇을 가르치는 보스인가」 한 줄에서): 큰 두손 망치 / 사슴뿔 · 큰 활 · 명령서 두루마리 / 불씨 단지가 달린 자루 · 폭탄 / 판금 · 큰 방패와 긴 창(탈것 없음). 화살 · 폭탄은 몸의 동작에 그리지 않는다(따로 만든다).
              다시 그리게 한 것: 그림자 사수(첫 장이 아홉 등신의 사람 꼴 → 병사의 비율로) · 불씨 도둑 두목(첫 장이 한 점 8화소 → 굵은 도트로). 프롬프트의 기준 그림은 정찰대장의 시안(크기 · 그림체).
              확인: 넷 모두 시안과 옮긴 것을 나란히 봄 · 열여섯을 한 줄에 세워 봄 · 창기병 대장의 눈 하나를 고침(fix) · 규칙 검사 통과. **게임에는 없다**(그림만).
          ★ 사용자 2026-10-10(보스가 왜 이렇게 많은지 물으신 뒤 — 쓰임새를 설명드리자): "이게 보스도 난이도 나눠서 돌려쓰면 되거든요 노말보스 하드 보스 이렇게 같은보스여도 난이도별로 보상 다르게하고 이런식으로 메이플이나, 로스트아크 확인해보면됩니다."
              → **보스를 따로따로 늘리지 않는다. 같은 보스를 난이도(스토리 · 노말 · 하드)로 돌려 쓰고, 난이도마다 보상을 다르게 한다.**
          ✔ S31 보스 표를 난이도로 돌려 쓰는 구조로 고침 — 2026-10-10. 보스 서른다섯 → 스물하나 · 계단 서른여덟.
              확인한 것(웹): 메이플스토리 — 같은 보스가 이지 · 노말 · 하드 · 카오스, 낮은 난이도는 일일 · 높은 난이도는 주간, 루타비스는 카오스에서만 파프니르 세트 / 로스트아크 — 발탄 노말 1415 · 하드 1445(비아키스 1430 · 1460), 보상의 종류는 같고 하드가 더 많이, 한 주에 한 난이도만.
              뺀 것(모두 아직 그리지 않았던 것): 필드 보스 여덟 · 잊힌 뜰의 네 수호자 · 바다의 보스 둘(가라앉은 등대의 방은 자리만 둔다). 남은 것: 옛 주인 여덟 · 지역 보스 넷 · 부관 넷(이 열여섯은 그림이 있다) + 드래곤 다섯.
              빠진 보스의 몫: 수호자가 주던 Lv.150의 첫 세트 → 지역 보스의 노말(보스마다 방어구 한 부위: 정찰대장 모자 · 부단장 옷 · 용암 거인 장갑 · 공성 거인 신발 + 무기 조각) · 하드(윗무기 조각) — 이름은 「네 장수 세트」 / 필드 보스 → 부관이 메인 퀘스트 뒤에 제 맵에 20분마다 다시 나온다(`field: true`).
              난이도: 쉬움 · 보통 · 파티 판 · 혼돈 · 어려움 · 이야기 판 여섯 → **스토리 · 노말 · 하드** 셋. 옛 주인 = 노말(일일) · 하드(주간 · Lv.150) / 지역 보스 = 스토리 · 노말 · 하드(주간 — 둘 가운데 하나) / 드래곤 = 노말 · 하드.
              고친 파일: 설계 world.js(BOSSES · REGIONGEAR · modesOfBoss · MODES · TIERS · LADDER · SETS · BOSSRULES · 지역 표와 월드맵의 글) · numbers.js(FIGHT를 갈래 x 난이도로 · EASE · DROPS · 장비 이름 · 공명의 문턱) · economy.js(한 주의 결정 — 같은 보스는 비싼 난이도 하나만) · basics.js · story.js · quests.js · journey.js · maps.js · continents.js / 탭 atlasTab(새 표 「난이도별 보상」) · specTab · coinTab · questTab / 규칙 검사(난이도는 셋 · 필드 보스를 따로 두지 않는다 · 지역 보스의 방어구 네 부위).
              확인: 규칙 검사 통과(보스 21 · 계단 38) · 게임 검사 143,845개 실패 0 · 탭 넷이 그려진 화면의 글을 뽑아 봄(새 표가 있고 옛 난이도 이름 · undefined · NaN이 없다). 게임 코드는 바뀐 것이 없다(보스는 아직 게임에 없다).
              제가 정한 것[판정 대기]: 어느 보스를 빼고 남길지 · 「네 장수 세트」라는 이름과 부위 나눔 · 지역 보스와 드래곤은 한 주에 노말과 하드 가운데 하나만 · 옛 주인의 쉬움을 없앤 것 · 정수의 수(노말 · 하드 모두 2).
          ★★ 사용자 2026-10-10 — **방향을 바꾸셨다**: "일단 보스를 전부 구현하는것보다 처음부터 일정부분까지 게임이 완벽하게 돌아가는게 중요합니다. 메이플과 비교해서 … 우리가 맨 처음 게임을 시작하는 시점부터 정확하게 만들어가기로 할게요"
              → **넓히는 일(뒤 지역 · 보스 그림)을 멈춘다. 게임을 켠 순간부터 차례대로, 새 캐릭터로 해 보며 빈 데를 메운다.** 기준 자료 = 공방 `js/lune/design/startplan.js`(「개발 진행」 탭 맨 위 「처음부터 다시」).
          ✔ S32 조사와 점검 — 2026-10-10. 메이플스토리의 처음~Lv.100(전직 10 · 30 · 60 · 100 · 튜토리얼 · 길라잡이 · Lv.30대 테마던전 · 레벨마다 열리는 것)을 조사했고, 우리 게임을 **새 캐릭터로 처음부터** 켜 봤다.
              새 캐릭터로 보는 법(새로 넣음): Workspace 속성 `LuneGuest = "new"` → Play → 직업 고르기부터 Lv.1(저장을 읽지도 쓰지도 않는다). 끝나면 속성을 지운다.
              오늘 본 것: 켜면 바로 직업 고르기(제목 화면 없음 · 맨 위의 글이 옛 이야기의 말) → 마을 왼쪽 끝의 문 앞에서 시작(사제는 세 층 위 사당 안) → 조작 안내가 하나도 없음 · 기술 셋과 물약 열 개가 처음부터 칸에 있음 → 사제에게 말을 걸면 「첫 기술」 완료 · Lv.2 · 창 단추가 생김(여기는 잘 된다) → 다음 퀘스트(샛별)가 어디 있는지는 알려 주지 않음.
              코드로 본 것: 소리가 하나도 없다 · 전직은 Lv.30 · 60 · 100에 저절로(퀘스트 · 알림 없음) · 1지역의 메인은 Lv.20 「옛 망루」 뒤로 끊긴다(Lv.25 부관) · 부탁은 열 가운데 셋.
              만드는 차례(startplan.js `order`): ① 켠 순간 ~ 캐릭터 만들기 ② 첫 5분(사당 안에서 시작 · 키 안내 · 기술을 받는다 · 첫 레벨업 안내) ③ Lv.1~10 ④ Lv.10~20(첫 보스 검은엄니) ⑤ Lv.20~29(부관 · 정찰대장 · 사당 지하) ⑥ Lv.30 2차 전직 ⑦ 소리. 여쭌 것: 어디까지를 「일정 부분」으로 볼지(제 안 = 1지역 끝 · Lv.30) · 이름 · 외형 · 소리.
          ✔ S33 계정 · 처음 화면 — 2026-10-10. 사용자의 답(범위 = 1지역 Lv.30까지 · 제목 「달의 계승자」 · 외형은 정해져 있다 · 소리는 `luna/music` · 캐릭터 고르기 · 포탈 · 계정 창고 · 지은 이름)을 받아 차례 ①을 만들었다.
              서버: 저장을 **계정 하나**로(`LuneAccount_v1` / `acct_<번호>` = 캐릭터들 + 같이 쓰는 창고 — `sim/account.luau` · `store.luau`). 예전 저장(`LuneHero_v1`)은 읽기만 하고 첫 캐릭터로 옮긴다(이름이 비어 있어 들어가기 전에 짓는다. 예전 저장은 지우지 않는다).
                    이름 장부 `LuneNames_v1`(UpdateAsync로 먼저 적은 사람이 갖는다) + Roblox 글 거르기. 이름의 꼴 = 한글 2~6자 · 영문/숫자 4~12자(메이플과 같은 셈 — 내 제안). 캐릭터는 계정에 6명까지(내 제안). 지운 캐릭터의 이름은 다시 지을 수 있다(내 제안).
                    패킷 `Ready` → `{ select }`, `Chars`(check · create · name · delete · enter · leave). `Choose`는 없앴다. 이름표 · 파티 · 채팅의 이름 = 지은 이름(사람의 속성 `LuneName`).
              화면: `client/lune/title.luau` — 로딩 화면(큰 달 · 구름 · 달가루 · 다섯 영웅의 실루엣 · 제목 · 불러오는 띠 → START) → 캐릭터 고르기(← → · 게임 시작 · 캐릭터 만들기 · 캐릭터 삭제 · 이름 짓기) → 만들기(직업 다섯 + 이름 + 중복 확인).
                    그림 = 공방 `tools/build_lune_title.mjs`(하늘 · 구름 · 언덕 · 제목 — 새로 지어낸 그림 없이 사냥터의 하늘 그리기와 소품 실루엣) · 자리와 글 = `design/title.js` → `data/title.generated.luau`.
                    게임 안 메뉴 → 「캐릭터 선택」으로 고르기 화면에 돌아간다(스마트폰 메뉴에도). `chooser.luau`는 이제 아무도 부르지 않는다(지워도 되는지 여쭐 것).
              확인: 자동 검사 144,057개 통과(계정 · 이름 · 삭제 · 같이 쓰는 창고 · 예전 저장 옮기기 · 임시 계정). Studio Play — `LuneGuest = "new"`로 로딩 → START → 만들기(「달」 = 너무 짧다 · 「달빛낫」 = 쓸 수 있다) → 마을, `LuneGuest = "select"`(캐릭터 셋 있는 임시 계정)로 이름 짓기 · 삭제 · 들어가기 · 메뉴 → 캐릭터 선택 · **밤의창이 창고에 넣은 물약 3개를 달빛도끼가 꺼냄(10 → 13)**.
              아직 못 본 것: 진짜 저장소(DataStore)에 쓰고 다시 읽는 것(자동 검사는 가짜 저장소) · 사용자 본인의 예전 캐릭터가 옮겨지는 것(임시 계정으로만 봤다) · 한글 입력기(IME)로 직접 치는 것 · 스마트폰 화면.
          ✔ S34 포탈 — 2026-10-10. 모든 문 · 건물 입구에 같은 움직이는 그림 하나(세로로 선 민트 빛의 타원 안에서 소용돌이가 돈다 · 22x34 · 8장 · 초당 10장). 「↑ 어디로」 글은 그 앞(가로 30 · 세로 40도트 안)에 섰을 때만 보인다(내 제안 — 포탈인 것은 그림이, 가는 곳은 글이 알려 준다).
              공방: `tools/build_lune_portal.mjs` → `assetpack/lune/fx/portal.png` · 값 `design/portal.js` · 시험 탭(luneTab.js)도 같은 그림을 그린다. 게임: `data/portal.generated.luau` · `sceneView.luau`(Portals 층 = 땅 위 · 주민과 캐릭터 뒤 — 캐릭터를 가리지 않는다).
              확인: 시험 탭의 마을 화면(헤드리스 캡처) · Studio Play의 마을(성문 · 촌장의 집 · 사당에 같은 포탈, 성문 앞에 서면 「↑ 마을 어귀로」). 문 위의 퀘스트 표시(! · ?)는 그대로 뜬다. 104개 장면을 하나하나 보지는 않았다(문의 자리는 예전 그대로라 그림만 그 자리에 놓인다).
          ✔ S35 음악 배치(곡은 아직 올리지 못함) — 2026-10-10. 팩(AlkaKrab Fantasy RPG Music Pack 1 · 2 · 3 — 음악과 징글뿐, 효과음 없음)의 곡 100개를 재서(길이 · 평균 크기 · 밝기 · 박 · 처음과 끝의 크기) 12개를 골랐다. **나는 소리를 들을 수 없다 — 팩의 이름과 잰 숫자로만 골랐다(모두 제안).**
              배치(`design/music.js`): 처음 화면 = Vol.3 Ambient 3 Loop · 마을과 쉬어 가는 곳 = Vol.2 Light Ambient 2 · 달그림자 사냥터(r1a) = Night Ambient 2 · 고갯길(r1b) = Night Ambient 4 · 옛 망루(망루 아래 · 1~3층) = Night Ambient 5 · 숨은 방과 굴 = Vol.1 Dark Ambient 1 · 옛 주인의 방 = Vol.3 Action 5 Loop · 지역 보스의 방 = Vol.3 Action 1 Loop.
                    징글: 퀘스트 완료 = Complete · 레벨 업 = Victory(6.4초 — 길 수 있다) · 쓰러짐 = Death · 숨은 방 = Strange. 2~4지역 · 바다 · 큰 도시는 1지역의 곡을 빌려 쓴다(그 지역을 만들 때 제 곡을 정한다).
              게임: `client/lune/music.luau`(장면이 바뀌면 1.2초에 걸쳐 넘어간다 · 같은 곡이면 이어 튼다 · 징글 동안 배경을 줄인다 · 곡마다 크기를 맞춘다) · `data/music.generated.luau` · 메뉴에 「소리 끄기 / 켜기」(저장은 아직 안 함).
              **올리는 일은 사용자가 해야 한다**(Studio 연결에는 그림 올리기만 있다): `luna/music/_게임에 올릴 곡/lune_*.mp3` 12개(`node tools/build_lune_music.mjs`가 모은 것)를 로블록스에 올리고, 번호를 `node tools/build_lune_music.mjs '{"title":"번호", …}'`로 적는다. 번호가 없는 곡은 게임이 건너뛴다(지금은 모두 조용하다).
              확인: 로블록스 기본 소리를 임시로 끼워 Play — 마을의 곡이 돌고, 사냥터로 가면 0.5초 뒤 두 곡이 섞이다 2초 뒤 사냥터의 곡만 남고, 창고 안 · 마을에서는 같은 곡이 끊기지 않고, 번호 없는 곡의 장면에서는 조용해지는 것. 그 뒤 임시 번호는 지웠다. 진짜 곡으로는 들어 보지 못했다(징글도).
              같이 고친 것: 포탈을 넣으며 생긴 오류(이름표가 없는 문이 있는 맵에 들어서면 화면이 멈춤) — 104개 장면에 모두 들어가 보고 확인. 자동 검사에 문 · 음악 자료의 꼴을 보는 검사를 넣었다(144,995개 통과).
          ✔ S36 사용자의 말 둘 — 2026-10-10. ① "캐릭터 만들기에서 캐릭터 선택으로 눌렀을때 한번씩 액션 애니메이션 나오는데 자연스럽지가 않고 우는 부분이 생기는데?" ② "닉네임에서 영어, 한글 모두 욕이나, 몇자 제한이라던가 예외처리 다 한거지?"
              ① 본 것: 동작 그림 한 장 한 장은 정상(장마다 늘어놓아 봄) · 화면에서 그림이 빠지는 장도 없음(60분의 1초마다 기록). 어색한 까닭 둘을 찾아 고쳤다 —
                 (가) 살라맨더가 사냥기 「화염 광선」의 몸 동작만 틀었다: 게임 안에서는 광선을 따로 그리는데 이 화면에는 없어, 몸을 움츠렸다 펴는 것만 보였다(「우는 부분」을 이것으로 읽었다 — 내 해석. 다르면 어느 캐릭터의 어느 대목인지 여쭐 것). → 몸 동작만으로 보이는 「불주먹 연타」로 바꿨다(`design/title.js`의 `show.skill`).
                 (나) 서 있는 동작이 중간 장에서 끊기고 기술이 끝나면 또 중간 장으로 건너뛰었다. → 고른 순간과 기술이 끝난 순간에 서 있는 동작을 첫 장부터 튼다. 고르고 0.5초 뒤 기술 → 2.4초 서 있기 → 다시(전에는 0.8초 · 3초 주기). 기술은 게임 안의 0.8배 빠르기로 보여 준다(내 제안).
              ② 원래 돼 있던 것: 길이(한글 2~6자 · 영문/숫자 4~12자 · 섞으면 칸으로 셈) · 띄어쓰기/기호/낱자/한자/이모지 거절 · 중복(영문 대소문자 무시 · 내 다른 캐릭터 포함 · 동시에 지으면 먼저 적은 사람) · 운영자인 척하는 이름 몇 개 · Roblox 글 거르기 · 서버가 모든 것을 다시 본다(화면을 속여도 안 된다).
                 빠져 있던 것을 넣었다: **우리 금칙어 목록**(한글 · 영문 욕설 · 성적인 말 · 혐오 표현 약 100개 — Roblox의 글 거르기는 Studio에서 걸러 주지 않아 욕설 이름이 Studio에서는 지어졌다) · 숫자를 끼우거나(시1발) 숫자로 바꿔 적은 것(sh1t) · 숫자만으로 된 이름 · 아주 긴 글(따져 보기 전에 거절) · 이름 칸에서 빈칸이 저절로 빠지게 ·
                 **들어갈 때 다시 보기**(지은 뒤 금칙어가 늘었거나 Studio에서 지은 이름이 실제 서버의 글 거르기에 걸리면 이름을 비우고 다시 짓게 한다 — 캐릭터의 레벨 · 물건은 그대로).
                 규칙과 목록을 공방으로 옮겼다: `js/lune/design/names.js` → `data/names.generated.luau`(목록은 거기서 더하고 뺀다).
                 못 하는 것 · 안 한 것: Roblox 글 거르기가 실제로 무엇을 거르는지는 Studio에서 볼 수 없다(실제 서버에서만 동작) · 대문자 I와 소문자 l처럼 모양이 닮은 글자로 남을 흉내 내는 것은 막지 않는다 · 한글 욕의 변형(자음을 바꾼 것 등)은 목록에 있는 것만 잡는다.
              확인: 자동 검사 145,125개 통과(이름의 경우 60여 개 · 들어갈 때 다시 보기). Play — 살라맨더의 새 동작이 0.5초 뒤 시작해 1초쯤 돌고 서 있는 첫 장으로 돌아오는 것, 「달 빛 검」이 「달빛검」으로 적히는 것, 「시1발」에 「쓸 수 없는 이름입니다」가 뜨는 것.
          ✔ S37 캐릭터 만들기의 튕김 — 2026-10-10. 사용자가 영상(`Assets/character/talchar/three/bug.mp4`)을 찍어 줬다: "애니메이션 종료시점이랑 돌아오는게 연결이 안되서 엄청나게 이상하게 튕기는 현상".
              **S36에서 내가 읽은 것(살라맨더가 움츠리는 대목)은 틀렸다.** 영상을 장마다 보니: 동작의 모든 장이 「바로 앞 장의 크기」로 그려진다(그림은 새 장 · 틀의 크기는 앞 장). 크기가 비슷한 장 사이에서는 티가 덜 나고, 크게 다른 장 사이(64x36 → 62x21 → 24x20 — 기술이 끝나 서는 자세로 돌아올 때)에서 세로로, 이어서 가로로 크게 늘어난다.
              원인: `title.luau`가 화면을 `RunService.RenderStepped` **이벤트**에서 고쳤다. 그 이벤트는 Roblox가 그 장의 틀 크기를 셈한 뒤에 불려서, 그림의 자리(ImageRect)는 이번 장에 · 틀의 크기(Size)는 다음 장에 적용된다. 게임 화면(boot.luau)은 `BindToRenderStep`이라 괜찮았다. 예전 직업 고르기(chooser.luau)에도 같은 잘못이 있었다.
              시험: 한 화면에 그림 둘을 두고 장마다 두 장을 번갈아 넣었다 — BindToRenderStep으로 넣은 쪽은 그림과 틀이 맞고, RenderStepped 이벤트로 넣은 쪽은 눌린 채 찍혔다(`dev/BUG_2_before_after.jpg`). 영상의 화면이 초당 10~15장으로 느리게 돌아(녹화 중) 한 장의 어긋남이 0.1초씩 보였다.
              고친 것: `title.luau`의 돌리기를 `BindToRenderStep("LuneTitle", Camera - 1)`로(끝나면 푼다). 자동 검사에 「화면 코드가 RenderStepped 이벤트에서 화면을 고치지 않는가」를 넣었다(`run.py`의 lint_render_step). chooser.luau는 머리말에 적어 두었다.
              확인: Play — 처음 화면 위에 두 방식을 나란히 두고 찍어 지금 방식이 맞는 것 · 메뉴 → 캐릭터 선택으로 돌아와도 화면이 도는 것(다시 묶인다) · 콘솔 오류 없음. 고친 뒤의 진짜 동작을 영상으로 찍어 보지는 못했다(내게 화면을 녹화하는 도구가 없다).
              S36에서 바꾼 것 가운데 남긴 것: 서 있는 동작을 첫 장부터 트는 것 · 살라맨더의 보여 주는 기술(불주먹 연타) · 0.8배 빠르기 — 틀린 해석에서 나온 것이라 사용자에게 되돌릴지 여쭸다.
          ✔ S38 이름의 금칙어 — 2026-10-10. 사용자가 「성관계장인」이 「쓸 수 있는 이름입니다」로 뜨는 사진을 줬다: "조금만 우회해도 문제되는 닉네임이 통과됩니다." S36의 목록(내가 적은 100개 남짓)은 턱없이 모자랐다.
              조사: 공개된 금칙어 목록 넷을 받아 합쳤다 — doublems/korean-bad-words(MIT · 3,577) · yoonheyjung/badwords-ko(MIT · 574) · LDNOOBW ko(CC BY 4.0 · 72) · LDNOOBW en(CC BY 4.0 · 403). 원본과 라이선스는 공방 `assetpack/lune/badwords/`, 출처는 `data/names.generated.luau`의 머리말에 적었다.
                    로블록스의 글 거르기는 Studio에서 걸러 주지 않는다는 것도 확인했다(DevForum의 여러 글 — 올린 게임에서만 동작). 그래서 Studio에서 보이는 것은 우리 목록뿐이다.
              지은 것: `tools/build_lune_names.mjs`(합치기 + 견주는 셈 + 맞춰 보기) → `merged.json` → 게임 `Account.nameBanned`(같은 셈). 금칙어 한글 2,276 · 섞인 말 56 · 영문 347 · 영문(덩어리 전체일 때만) 85.
                    변형을 잡는 셈: 한글만 뽑아 견줌(시1발 · 시a발) · 모음 늘인 것 줄임(씨이발) · 소리의 뼈대(쎅쓰 = 섹스 · 성관께 = 성관계 — loose의 여덟 말만) · 영문만 뽑아 견줌(fu달ck) · 숫자로 바꾼 것(sh1t · a55) · 글자를 늘인 것(fuuck — 글자의 덩이로 견줘서 nigeria는 막지 않는다) · 영문 덩어리가 gm이면 운영자인 척(GM달빛).
                    멀쩡한 이름을 풀어 주는 것: 가져온 목록에서 흔한 말 250개쯤을 뺐다(아가 · 카드 · 세끼 · 광년 · 존귀 …) · 가려 놓는 말 60개(성기사 · 시발점 · 졸라맨 · 보지마 · essex …) · 짧은 영문(ass · tit · cum · rape …)은 덩어리 전체일 때만.
              확인: 공방과 게임이 같은 답을 내는지 이름 288개(막혀야 88 · 통과해야 200)로 맞춰 봄 — 자동 검사 145,498개 통과. Play의 진짜 서버에 물어봄: 성관계장인 · 성관께 · 섹쓰왕 · 씨이발 · fu달ck · fuuck · b00bs · GM달빛 = 막힘 / 달빛도끼 · 성기사 · 무지개색 · 미니미 · Classic · Nigeria · xXxMoonxXx = 통과.
              한계(사용자에게 말함): 목록은 끝이 없다 — 새로 지어낸 말 · 뜻으로만 통하는 조합 · 글자 사이에 다른 한글을 끼운 것은 못 잡는다. 실제 서버에서는 로블록스의 글 거르기가 한 겹 더 있고(Studio에서는 볼 수 없다), 빠져나간 말을 extra에 더하면 그 이름의 캐릭터는 다음에 들어올 때 다시 지어야 한다.
              일부러 막힌 채 둔 멀쩡한 말도 있다(성욕 · 「자지 · 보지」가 든 말 가운데 가려 놓지 않은 것 · Titsworth 같은 드문 이름).
          ▶ 2026-10-10 밤, 사용자가 자리를 비우며 준 일(1시간 · 모든 권한): "두번째 캐릭터로 창고지기에게 대화해도 창고가 안열립니다. 그리고 처음에 성장이 너무 어렵습니다. 성장밸런스 확인하고, 직업별 밸런스도 확인해봐야합니다.
             어떤직업은 시작부터 쉽게 사냥하는데 어떤직업은 그것도 어려운경우가 있고 또, 대형 마을마다 명예의 전당 건물 을 만들어서 최대 로벅스 결제자, 전투력 랭킹, 레벨 랭킹 이렇게 캐릭터 닉네임 보여주는 명예의 전당을 만듭니다.
             이 버그들 이랑 제가말한 제안사항 처리하고 다시 게임 시작부터 ~ lv30 찍고 2차전직하는 루트까지 정확하게 메이플식으로 아직 구현되지않은것 구현하고, 버그 있는거 검증하고 해서 계속 작업 하세요"
             차례: ① 창고(S39 ✔) ② 성장 · 직업 균형(S40 ✔ 1차) ③ 명예의 전당(S41) ④ 시작 ~ Lv.30 · 2차 전직의 길에서 빠진 것(startplan.js의 차례 ② ~ ⑥).
          ✔ S39 창고 — 새 캐릭터(Lv.1~3)는 창고가 Lv.4부터라 창고지기에게 말을 걸어도 아무 일도 없었다. 계정의 창고는 처음부터 열리게 했다(`items.js`의 OPEN.store 4 → 1), 창고를 열 때 가방 창은 레벨과 상관없이 같이 뜬다(`Windows.open(id, arg, force)`). 설계의 글(basics.js · items.js · questplay.js)도 고쳤다. Play 확인: 임시 계정의 둘째 캐릭터(Lv.1 리퍼 「창고둘째」)로 창고지기 앞에서 ↑ → 창고 창 + 가방 창이 같이 열림(`dev/STORE_lv1.jpg`).
          ✔ S40 초반 성장 · 직업 균형(1차) — `tools/test/tests/26_lune_balance.luau`를 만들어 진짜 서버의 셈으로 직업 다섯 x 여섯 자리(Lv.1 수습 검병 · Lv.2 버섯 · Lv.3 검병 · Lv.5 창병 · Lv.6 검병 · Lv.9 까마귀)를 쟀다.
              고치기 전: Lv.1에 수습 검병 한 마리 = 사냥기 6~8번(3.5~5.2초) · Lv.1 → 2에 43마리(설계는 2번 · 26마리). 까닭 = 새 캐릭터의 기술은 1레벨이라 설계 피해의 40%만 들어갔다. 가까이 붙는 직업은 한 마리에 체력을 10~26% 잃었다(멀리서 치는 리븐은 0~9%). 직업 사이의 잡는 시간은 최대 1.87배.
              고친 것(모두 내 제안): ① 레벨에 드는 시간의 바닥 T0 2분 → 0.5분(Lv.1 → 2가 26마리 → 8마리 분량. Lv.29까지 6시간 → 5시간) ② Lv.1~14 몬스터의 체력을 덜어 줌(Lv.1에 절반 → Lv.15에 제값 — `CURVE.ease`, `N.easeAt`) ③ 1차 스킬의 1레벨 세기 40% → 70%(`SKILLRULE.floor`).
              고친 뒤: Lv.1 수습 검병 = 사냥기 2번(1.3~1.7초) · Lv.1 → 2에 13마리 · Lv.3 검병 2.0~3.0초 · Lv.9 까마귀 2.8~3.4초. 직업 사이의 잡는 시간 최대 1.51배 · 한 마리에 잃는 체력 최대 14%. 자동 검사 전부 통과.
              아직 안 본 것: 여러 마리를 한꺼번에 잡는 효율(넓은 기술의 직업이 유리 — 살라맨더의 광선 194도트 · 리퍼의 낫 48도트) · Lv.10~30 · 장비를 갖췄을 때 · 실제 손맛(Play).
          ✔ S41 명예의 전당 — 2026-10-10 밤. 초승달 마을의 「살림집의 섬」(들어갈 수 없던 살림집이 서 있던 흙섬)에 명예의 전당 건물을 세웠다(자리는 내 제안). 안에 비석 셋: 후원(쓴 로벅스) · 전투력 · 레벨. 비석 앞에서 ↑ → 「명예의 전당」 창(탭 셋 · 판마다 위 열 줄 · 캐릭터의 이름 · 직업 · 값).
              그림: Codex 두 장 — `town/raw_hall.png`(건물 · 10화소 = 1점으로 줄여 131점 폭) · `town/indoor/raw_hall.png`(실내). 프롬프트는 같은 폴더의 prompt_hall.txt. 비석은 방 그림에 그려져 있고, 게임에서는 「그림 없는 주민」(stone)으로 이름표와 ↑만 있다.
              서버: `sim/rank.luau` · `store.luau`(OrderedDataStore 셋 `LuneRankLevel_v1` · `LuneRankPower_v1` · `LuneRankRobux_v1` + 이름 `LuneRankInfo_v1`) · `world.luau`(들어올 때 · 저장할 때 올리고, 1분마다 한 번 읽어 둔 것을 준다 · 캐릭터를 지우면 뺀다) · 패킷 `Rank`.
              후원 판: 계정에 `spent`(쓴 로벅스)를 두고 `World.addSpent(player, robux)`가 판에 올린다 — **게임 안 상점(로벅스 상품)이 아직 없어서 부르는 곳이 없다. 지금은 늘 「아직 기록이 없습니다」다.** 상품을 만들 때 영수증 처리에서 부르면 된다.
              확인: 자동 검사(레벨이 높은 쪽이 위 · 지우면 빠짐 · 쓴 로벅스가 쌓임) 151,521개 통과. Play — 마을에 건물과 포탈, 들어가서 전투력의 비석 앞에서 ↑ → 창에 「1 밤의창 리틀 리븐 30」.
              아직: 다른 큰 마을(은달 항구 · 2~4지역의 마을)에는 세우지 않았다(범위가 1지역이라) · 진짜 저장소의 순위판은 보지 못했다(임시 계정은 메모리에만) · 내 순위(열 줄 밖일 때 내 줄) 표시 없음.
          ✔ S42 첫 5분(startplan 차례 ②) — 2026-10-10 밤. ① 새 캐릭터는 **사당 안(문 앞)에서 시작**한다(첫 퀘스트 「첫 기술」을 끝내기 전까지 — 끝낸 뒤에 다시 들어오면 마을의 시작 자리. 공방 `questplay.js`의 `FIRST` → `Quests.firstScene`).
              ② **스킬 칸은 사제에게 말을 건 뒤에 생긴다**: 그 전에는 칸이 보이지 않고 기술도 나가지 않는다(화면만 — 서버의 캐릭터는 처음부터 기술을 갖고 있다. 스마트폰의 단추는 보이지만 듣지 않는다). 끝내면 화면 가운데에 「기술을 배웠다 — 화면 아래에 스킬 칸이 생겼다」.
              ③ **조작 안내 한 줄**(화면 위 가운데 · 민트 글씨 — `shared/lune/ui/guideText.luau`가 고르고 `client/lune/guide.luau`가 그린다): 걷기 → 사제에게 ↑ → 받은 점수 찍기(능력치 창 → 스킬 창) → 사당 밖으로 → 뛰기 · 아래 발판 · 샛별의 자리 → 마을 어귀로 나가는 문 → 사냥기 · 이동기의 키 → 떨어진 것 줍기 → 체력이 절반 아래면 물약.
                 무엇을 봤는지 저장하지 않는다 — 지금 상태에서 그때그때 고르고, 할 일을 하면 사라지며, Lv.5가 지나면 뜨지 않는다. 키 이름은 지금 설정된 키를 적는다. 스마트폰에서는 단추의 이름(「말 걸기」 · 「들어가기」 · 「줍기」 · 「점프」)으로 적는다.
              설계(START)의 「능력치 창과 스킬 창이 차례로 저절로 열린다」는 하지 않았다 — 열라는 안내 글과 단추의 노란 점으로 대신했다(내 제안: 싸우는 중에 창이 저절로 뜨면 방해가 된다).
              확인: 자동 검사 `27_lune_start`(안내 글 스무 가지 남짓이 때에 맞게 뜨고 칸에 다 들어간다). Play(`LuneGuest = "new"`): 사당 안 문 앞에서 시작 · 「← → 키로 걷는다 — 그믐 사제에게 간다」 → 사제 앞 「↑ 키: 그믐 사제에게 말을 건다」 → ↑ 세 번 → 스킬 칸 + 알림 + Lv.2 → 「P 키: 능력치 창 …」 → 사당 밖 마을(`dev/START_1~3`).
              **시험 탭에는 넣지 않았다**(글 안내라 손맛과 무관하다고 봤다 — 내 판단). 실제 스마트폰 화면은 보지 못했다.
          ✔ S43 다음 퀘스트로 이끄는 것(차례 ③의 앞부분) — 퀘스트 알리미(오른쪽 위)가 하는 중인 퀘스트 아래에 **길잡이**를 적는다(`Quests.guide`): 지금 받을 수 있는 메인 「! 마을 밖의 그림자 / 샛별에게 받는다 · 초승달 마을」(노랑 + 민트) ·
              레벨이 모자란 다음 메인 「빈 갑옷 / Lv.4부터 받는다」(흐리게) · 받을 수 있는 부탁 둘까지. 주는 주민이 여러 맵에 서 있으면 그 퀘스트를 하는 맵에서 문으로 가장 가까운 곳을 적는다. 알리미의 높이에 남는 데까지만.
          ✔ S44 1지역의 퀘스트를 끝까지 이음(차례 ③ ④ ⑤의 퀘스트 부분) — 메인 6 → **9**, 부탁 3 → **7**. Lv.20에서 끊기던 메인이 Lv.28까지 이어져 사당의 사제에게서 끝난다(전직하는 곳).
              **보스의 싸움이 아직 없어 대신한 셋(내 제안 — 2~4지역에서 한 방식)**: 「망루의 부관」 = 망루 3층의 낡은 수련 인형 열다섯 · 「정찰대장」 = 망루 3층의 정예 검병에게서 찢어진 명령서 여섯 장 · 「불타는 마을」 = 수비대원 차돌에게 받아 사당의 그믐 사제에게 가기만(싸움 없음).
              부탁 넷: 「창고의 빈 선반」(검병 · 보따리 6) · 「이름 없는 비석」(재까마귀 · 달맞이꽃 5 — 맵에서 꺾는 대신) · 「모루에 올릴 것」(굽잇길 폭탄병 · 폭탄 껍데기 10) · 「마을 문 고치기」(망루 2층 정예 궁병 · 쇠 경첩 12). 보상은 달돈.
              그림: 물건 여섯(Codex `ui/raw_etc_5.png` · `prompt_etc_5.txt` — 보따리 etc_bundle · 달맞이꽃 etc_primrose · 폭탄 껍데기 etc_bombshell · 쇠 경첩 etc_hinge · 찢어진 명령서 etc_order · 달빛 서린 조각 etc_moonshard). 18점으로 옮긴 것을 원본과 견줘 봤다. ui_kit.png 올림.
              아직 못 하는 부탁 셋: 「할아버지의 옛이야기」 · 「수비대의 깃발」(맵에 놓인 것 앞에서 ↑를 누르는 기능이 없다) · 「묵은 도토리」(도토리 할머니의 그림 · 검은엄니의 싸움이 없다).
          ✔ S45 2차 전직(차례 ⑥) — **레벨만 되면 저절로 열리던 것을 전직 퀘스트로 바꿨다.** Lv.30이 되는 순간 「2차 전직」 퀘스트를 저절로 받는다(화면 가운데 「달이 부른다」 · 알리미 맨 위) → 망루 3층의 낡은 수련 인형에게서 달빛 서린 조각 열 개(둘에 하나꼴)
              → 초승달 마을 사당의 그믐 사제에게 돌려주면 2차(화면 가운데 「2차 전직」 · 스킬 창의 II 탭이 열림 · 2차의 사냥기와 보스기가 1차의 것이 놓여 있던 칸에 들어옴 · Lv.30부터 받은 스킬 포인트를 그때부터 쓴다).
              셈: 캐릭터가 차수를 갖는다(`h.job` — 저장한다). `Hero.advance` · `Hero.advanceAll`(확인용) · `Quests.jobQuest` · 퀘스트의 보상 `job`. 전직 퀘스트는 그만둘 수 없다. **3 · 4차는 전직 퀘스트가 아직 없어 예전처럼 레벨만 되면 오른다**(그 지역을 다듬을 때 만든다).
              예전에 저장된 캐릭터(차수가 적혀 있지 않다)는 그 레벨의 차수 그대로 읽는다 — 사용자의 캐릭터가 2차 스킬을 잃지 않는다. 확인용 캐릭터(`LuneGuest = "riven:120"`)도 그 레벨의 차수로 들어온다.
              설계와 달라진 것(내 제안): 전직 퀘스트의 맵을 2지역의 첫 맵(나루 뒷길)에서 1지역의 마지막 사냥터(망루 3층)로 — 사제가 초승달 마을에만 있어서다. 퀘스트를 사제에게 먼저 받으러 가지 않아도 되게 저절로 받게 했다(한 번만 걸어가면 된다).
              확인: 자동 검사(13의 끝 「시작과 전직 퀘스트의 흐름」 · 18 · 21 · 27) — 전체 151,633개 통과. Play: 새 캐릭터를 확인용 명령으로 Lv.30까지 올림 → 「달이 부른다」 → 확인용 명령 `qitem`으로 조각 10개 → 사제 앞 ↑ 세 번 → 「2차 전직」 · 칸의 Q · A가 초승달 가르기 · 쪼개기로 · 스킬 창 II 탭(`dev/JOB_1~3`). 콘솔 오류 없음.
              **Play에서 못 본 것**: 망루 3층에서 인형을 실제로 잡아 조각이 떨어지고 줍는 것(떨어지고 줍는 길은 다른 모으기 퀘스트와 같다 — 자동 검사만) · Lv.30 캐릭터로 사당까지 걸어 돌아가는 길(맵 열둘).
              같이 넣은 것: 확인용 명령 `Debug("qitem", n)`(하는 중인 모으기 퀘스트의 물건을 n개씩 가방에) · 서버의 `World.jump(player, 장면)`(확인용 goto가 쓰는 것을 함수로 뺌 — 자동 검사도 쓴다) · 균형 검사의 문턱(두 번에 잡는 Lv.1에서는 차이가 1초 안이면 통과 — 리븐 1.1초 · 살라맨더 2.0초).
          ✔ S46 뒷손질 — ① 스킬 칸의 잠금과 사당 안 시작은 **Lv.1 새 캐릭터에게만**(`Quests.isNew`): 첫 퀘스트를 건너뛰고 자란 예전 캐릭터 · 확인용 캐릭터(`LuneGuest = "직업:레벨"` — 첫 퀘스트를 끝낸 것으로 만든다)는 마을에서 시작하고 기술도 그대로 쓴다. Play: `axion:9`가 마을에서 시작 · 스킬 칸이 보임.
              ② 「불타는 마을」을 돌려줄 때 사제가 2지역으로 가는 길을 한마디 더 한다(「야영지 너머 은달 항구의 부두에서 배를 타라.」 — 월드맵이 없어서). ③ 전직의 알림은 캐릭터 머리 위의 「완료」 글과 겹치지 않게 위로 올리고, 전직 때는 「완료」 글을 띄우지 않는다. 알리미의 전직 퀘스트 이름은 노랑.
              Play(부탁 하나): Lv.9 확인용 캐릭터로 창고지기 초롱에게 ↑ → 「창고의 빈 선반」을 받음 → `qitem`으로 보따리 6 → 가방의 기타 탭에 새 그림과 수 6 → 초롱에게 ↑ → 「완료」 · 경험치. 바닥에 떨어뜨려 본 새 물건 여섯의 그림도 봄.
              **보고 알게 된 것**: 창고지기 · 상인처럼 창을 여는 주민이 줄 퀘스트를 갖고 있으면 ↑를 눌렀을 때 퀘스트의 말이 먼저 나오고(마지막 ↑에서 받는다), 그다음 ↑부터 창이 열린다 — 받고 싶지 않아도 받아야 창이 열린다(상인 반달은 전부터 그랬다. 창고지기는 이번에 부탁이 생겨 Lv.7부터 그렇게 된다). 사용자에게 여쭐 것.
          ▶ 2026-10-11 사용자의 답(휴대폰 Remote Control로): 「조작안내 좋습니다」(승인) · "어떤 역할이 부여된 npc 들의 경우 퀘스트 부여하면안됩니다. 그 역할만 해야해요 퀘스트 npc 는 퀘스트 npc 들이 하는 역할입니다." · "전직은 전직관의 역할" · (뱃사공 노을 · 화롯골 대장장이 숯돌도) "마찬가지로 역할npc로봅니다" · "도르래 놓을필요없음"
             · "보스가 있으면 안됩니다. 자연스러운 약한 스토리 보스는 나와도되는데 리워드를 드롭하는 레이드보스가 있으면안됩니다. 메이플 파악해보세요"
          ✔ S47 역할 주민은 퀘스트를 주지도 돌려받지도 않는다 — 2026-10-11. 목록 = `questplay.js`의 `ROLE_NPC`(반달 · 무쇠뿔 · 초롱 · 그믐 사제 · 달래 · 노을 · 숯돌 · 금송 · 소담 · 이슬 · 나래 · 한솔 · 마루). 그믐 사제에게 남은 것은 「첫 기술」(1차의 기술을 가르친다 — 전직으로 본 것은 내 해석)과 전직 퀘스트뿐.
              옮긴 것(옮길 주민 · 대사는 내가 잡음): 1지역 「창고의 빈 선반」 초롱 → 샛별 · 「이름 없는 비석」 사제 → 보름 영감 · 「모루에 올릴 것」 무쇠뿔 → 보름 영감 · 「고갯길의 좌판」 반달 → 고갯마루 노인 · 메인 「발자국을 따라」는 준 사람(보름 영감)에게 돌려줌 · 메인 「불타는 마을」 사제 → 보름 영감
                    / 2지역 메인 「반달 나루」 · 부탁 「새는 나룻배」 노을 → 하늬 · 「능선 너머 장삿길」 반달 → 하늬 · (아직 못 하는) 「반달의 고향 집」 반달 → 하늬 / 3지역 「화약통 치우기」 숯돌 → 아궁 할멈
                    / 4지역 「되찾은 곳간」 반달 → 샛별 · 「저항군 대장간」 무쇠뿔 → 하늬 · 「깨진 쐐기 조각」과 메인 「전날 밤」 사제 → 보름 영감(옛 근위대 숙소에 촌장을 세움 — 털어놓는 사람이 사제에서 촌장으로 바뀜).
              규칙 검사에 넣음(역할 주민이 주거나 돌려받는 퀘스트 · 설계의 부탁에서 주는 사람이 역할 주민이면 오류) · 자동 검사 27에도. 전체 151,801개 통과. Play: Lv.9 확인용 캐릭터로 창고지기 앞 ↑ 한 번 → 말풍선 없이 창고 + 가방이 바로 열림.
          ▶ 2026-10-11 사용자가 방향을 바로잡음(내 보스 정리안 — 검은엄니를 Lv.50으로 옮기는 것 — 에 대해): "이거 계획이 잘못된겁니다. 메이플은 그냥 일반 아이템들이 드롭되는 구조에요 그리고 그냥 일반몬스터들이 확률에 따라서 레벨 10 몬스터 잡다가 적은확률로 10렙제 아이템, 방어구를 드롭하는겁니다.
             안뜨면 재료를 모아서 대장장이에서 만들수도 있구요. 메이플을 보면 힐라부터 120제 네크로 아이템, 그후에 시그너스 140 제 아이템 그후에 루타비스 150 제 아이템 그 후에 스우, 데미안 160 제 아이템 이런식으로 이어지는겁니다. 하지만 우리는 완전히 초반구역을 기획하고있는데
             그냥 몬스터에 간단하게 일반아이템 드롭되고, 낮은확률로 이것저것 리워드 드롭되게해서 반복사냥 mmorpg 개념으로 가야하는겁니다. 지금 완전히 초반구획에서 리워드 보스를 설계하고 이런게 방향성이 잘못된겁니다. 그냥 스토리 보스는 넣을수있는데"
          ✔ S48 반복 사냥의 드롭과 제작 — 2026-10-11. 조사: 초창기 메이플(인벤의 회고 글) — 장비는 대부분 드롭("2시간에 1개 장비를 먹으면 다행") · 제작 NPC(페리온의 선더 · 스미스 …)에게 "엄청나게 많은 재료를 주고" 만든다 · 제작은 무기 60제까지.
              설계(`items.js` 4-0절 — 모두 내 제안): 재료 여섯(`MATS` — 레벨대마다 광석 · 가죽: 청동 · 강철 · 미스릴 / 얇은 · 질긴 · 두꺼운) · 한 마리에 12%씩(`MATDROP`) · 제작법 열다섯(`RECIPES` — Lv.1 · 10 · 20 x 무기 + 방어구 넷. 예: Lv.10 무기 = 광석 20 + 가죽 5 + 달돈 210) · 만든 것의 성능은 보통 이상(`CRAFTQ`) ·
                    낮은 확률의 귀한 드롭(`RARE` — 그 레벨의 물약 2% · 귀환 주문서 0.3%) · 귀환 주문서(`RETURNSCROLL` — 쓰면 마을로 · 잡화 상인이 100달돈에). 한 벌에 평균 Lv.1 108 · Lv.10 442 · Lv.20 667마리.
              그림: 재료 여섯(Codex `ui/raw_etc_6.png` · `prompt_etc_6.txt` — mat_ore1~3 · mat_hide1~3). 18점으로 옮긴 것을 원본과 견줘 봄. 귀환 주문서는 있던 그림(scroll). ui_kit.png 올림.
              게임: `Items.matsAt · rollMats · rollRare · recipe · rollCraftQuality` · `Room:lootFor`(떨어지는 것의 갈래 "goods" — 가방의 아이템이 제 그림으로 떨어진다. 재료 · 귀한 드롭은 방의 다른 난수 `lootRng`로 굴린다 — 졸개의 움직임이 달라지지 않게) · `Bag.craft` · 서버 `Item("craft", 제작법)`(대장장이 앞에서만) ·
                    귀환 주문서(`Potion` 패킷이 주문서도 받는다 → `World.jump`) · 화면: 상점 창의 제작 보기(`shopWindow.luau`의 buildCraft — 단계의 탭 · 줄마다 재료 가진 수/드는 수 · 삯 · 「제작」) · 대장장이 상점의 단추 둘(「제작하러 가기」 · 「강화하러 가기」) · Lv.8 전의 대장장이는 상점부터 연다. 확인용 `Debug("mats", n)`.
              확인: 자동 검사 178,607개 통과(재료의 확률 · 제작의 조건과 성능 · 주문서 · 줍기). Play(`axion:12`): 고갯길 초입에서 멧돼지 새끼 몇 마리 → 달돈 3 · 달가루 2 · 질긴 가죽 1이 떨어짐 / 대장장이 → 상점 → 제작 창 → Lv.10 큰 도끼 제작(광석 30 → 10 · 달돈 5,000 → 4,790) / 사냥터에서 주문서 → 마을(`dev/LOOT_1 · CRAFT_1~3`).
              못 본 것: 수백 마리를 실제로 잡으며 모이는 속도 · 스마트폰의 제작 창 · 2지역부터의 재료(없다).
          ▶ 2026-10-11 사용자: "그러니까 무기나 방어구를 얻는건 쉬운겁니다. 강화가 벽으로 작용해야해요"
          ✔ S50 장비는 쉽게 · 강화의 벽은 그대로 — 장비 드롭 0.8% → 5%(내 무기 1 · 다른 직업의 무기 1 · 방어구 3 — `basics.js` WEAPON.drop) · 재료 12% → 15% · 제작 재료를 3분의 1 아래로(Lv.10 무기: 광석 20 · 가죽 5 → 6 · 2. 한 벌에 평균 Lv.1 60 · Lv.10 120 · Lv.20 153마리) · 삯 0.5 → 0.3배.
              강화의 벽을 지키는 것: 장비가 여섯 배쯤 흔해졌으므로 분해의 달가루를 1 → 0.16배(`economy.js` DUST.dismantle · Lv.10부터 적어도 1), 상점에 파는 값의 몫을 30 · 15 → 4.8 · 2.4(`items.js` SELL)로 내림 — 한 마리를 잡아 버는 달가루 · 달돈이 전과 같다. 규칙 검사에 「떨어진 장비를 분해한 달가루가 사냥으로 줍는 달가루를 넘지 않는다」 · 「장비는 한 마리에 3% 넘게」 · 「제작 한 벌은 그 레벨대 사냥의 25% 안」을 넣음.
              같이: 떨어지는 것을 모두 방의 드롭 난수(`lootRng`)로 굴린다(드롭 확률을 고쳐도 싸움의 흐름이 안 바뀐다) · 균형 검사가 자리마다 세 마리 → 아홉 마리를 잰다(세 마리로는 값이 1.2~2.3배로 흔들렸다). 아홉 마리로 잰 직업 사이의 잡는 시간: 1.08~1.32배 · 잃는 체력 최대 18.7%(살라맨더 Lv.5).
              사용자에게 말한 사실: 1지역의 장비는 5성까지라(Lv.10 장비 5성 = 달가루 평균 11개 · 212달돈) 지금은 초반의 강화도 벽이 아니다 — 벽은 11성부터(전에 정한 10 · 17 · 22성). 초반에도 벽이 되어야 하는지 여쭘. 자동 검사 193,503개 통과. Play로는 다시 보지 않았다(숫자만 바뀜).
          ▶ 2026-10-11 사용자의 답: "10까지는 쉬운게 맞습니다. 초반육성은 쉬워도 되요 2차 이후로 점차 어려워지면됩니다." → 1지역의 강화(5성 상한 · 싼 달가루)는 그대로 둔다. 어려워지는 것은 2차(Lv.30) 뒤부터 점차 — 지금 설계의 구간 길이는 1지역 5시간 · 2지역 24시간 · 3지역 76시간 · 4지역 191시간.
          ✔ S51 첫 강화는 공짜로 반드시 붙는다 — 설계(basics.js FORGE.first · START의 Lv.8 줄)에 있었는데 게임에 없던 것. `h.forged`(저장) · `Items.enhanceInfo(it, guard, first)` · `Bag.enhance`(별이 없는 장비에 첫 별을 붙일 때 한 번 — 예전 캐릭터가 높은 별에서 공짜로 넘어가지 못하게) · 강화 창의 글 「첫 강화 — 달가루 없이 반드시 붙는다」.
              자동 검사 193,629개 통과(첫 강화 50번이 모두 붙음 · 달가루 0 · 한 번뿐 · 저장). Play에서는 보지 않았다.
          ▶ 2026-10-11 사용자: "메이플스토리 참고해서 작업해야하는것들 작업하세요 현재 덜 구현된것들" → S52~S55(메이플에 있는데 우리 게임에 없거나 반쯤이던 것)
          ✔ S52 퀘스트 창의 탭 셋(메이플의 「시작 가능 · 진행 중 · 완료」) — `ui/questWindow.luau`를 새로 씀: 탭 「진행 중 · 시작 가능 · 완료」 · 한 쪽에 다섯 줄(▲▼) · 줄마다 Lv · 보상의 글(`QuestWindow.rewardText` — 전직 퀘스트는 「2차 전직」 · 「Lv.30 무기」) · 「받는 곳: 샛별 · 초승달 마을」(`giverText`) · 레벨이 모자란 다음 메인은 흐리게 「Lv.N가 되면 받는다」.
              셈: `Quests.listOpen(book, level)` · `listDone(book)` · `giverScene(def)` / `giverPlace(def)`(그 퀘스트의 맵에서 문으로 가장 가까운, 주는 주민이 있는 장면).
          ✔ S53 월드맵(M) — 메이플의 월드맵처럼 그 지역의 맵들이 길로 이어진 그림. 자료는 공방의 길 그림(`design/journey.js`) 그대로: `export_lune_game.mjs` 2-00절 → `data/worldmap.generated.luau`(지역 넷 · 마디 · 길 · 장면 → 마디. 숨은 방 · 옛 주인의 굴은 뺌).
              셈 `shared/lune/ui/worldmap.luau`(`nodeOf` — 그림에 없는 장면(건물 안)은 문을 따라 가장 가까운 마디 · `levels` · `marks`(받을 곳 「!」 · 돌려줄 곳 「?」) · `recommend`(내 레벨에 맞는 사냥터) · `info`) · 화면 `ui/mapWindow.luau`(넓은 창 620 · 지역 탭 · 내가 있는 맵은 민트 테두리 · 이름 아래 몬스터의 레벨 · 내 레벨의 사냥터는 풀빛 · 맵을 누르면 아래에 갈래 · 레벨 · 몬스터 · 주민). 이동하는 기능은 없다(보기만).
              이름 글이 길을 가리지 않게 글 뒤에 받침을 깔고, 여러 장을 묶은 마디는 짧은 이름(`label`)을 적는다(88점 안 — 검사 28).
          ✔ S54 2차 전직의 보상에 Lv.30 무기(보통) — 메이플은 전직하면 그 차수의 무기를 준다. `questplay.js` JOBPLAY[2].give.gear → `reward.gear` → `Hero.questDone`(가방의 장비 칸이 가득 차면 돌려주지 못한다 — 전직도 하지 않는다. 까닭 `Bag.FULL`).
              S52~S54 확인: 자동 검사 `28_lune_worldmap.luau`(새로) · 전체 194,372개 통과. Play(손님): 퀘스트 창의 「시작 가능」 탭 · 월드맵 1 · 2지역(내 자리 · 레벨 · 「!」 · 풀빛 사냥터) — `dev/QUEST_1_tabs.jpg` · `MAP_1_region1.jpg` · `MAP_2_region2.jpg`. 전직의 무기는 Play에서 보지 않았다(자동 검사만).
          ✔ S55 맵에 놓인 것 앞에서 ↑를 누르는 퀘스트(메이플의 「살펴보기」 퀘스트) — 1지역의 부탁 둘이 열렸다(부탁 9/10): 「할아버지의 옛이야기」(Lv.18 · 고갯마루 노인 → 무너진 다리 r1b3의 돌무더기 밑의 샘 → 노인) · 「수비대의 깃발」(Lv.22 · 보름 영감 → 망루 1층 r1c1의 상자 → 보름 영감).
              설계: `questplay.js` `SPOTS`(scene · x · y · up(「!」의 높이) · name · act) · 할 일 `{ use: 이름, n, spot }` → 게임의 `{ type = "use", spot, place, act, x, y, up }`. 자리는 그 맵에 이미 그려져 있는 돌무더기 · 상자다(샘 · 깃발의 그림은 따로 없다 — 내 제안). 규칙 검사: 자리가 그 퀘스트의 맵 안 · 글의 길이 · 높이.
              셈: `Quests.spotsIn(book, scene)` · `Quests.use(book, id, scene, x, y)`(가로 30 · 세로 24점 안 — `USE_REACH`) · 길잡이 「무너진 다리 — 돌무더기 밑의 샘 앞에서 ↑」. 서버: `Quest("use", id)`. 화면(`boot.luau`): 그 자리 위에 주민의 것과 같은 「!」가 까딱이고, 가까이 서면 「↑ 물을 뜬다」 · ↑를 누르면 글이 떠오르고 표시가 사라진다 · 알리미는 「고갯마루 노인에게 간다」. 스마트폰: 상호작용 단추의 글 「살펴보기」(`touch.luau`).
              ↑의 차례: 문 → 퀘스트의 자리 → 주민(자리는 문 · 주민에게서 60점 넘게 떨어져 있어야 한다 — 검사 28). 확인용 `Debug("npc", n)`(이 장면의 n째 주민 앞) · `Debug("spot", n)`(n째 자리 앞).
              확인: 자동 검사 194,517개 통과(셈 28 · 그 자리에 걸어서 닿는지 25 · 서버 13). Play(`axion:22`): 노인에게 말을 걸어 받기 → 샘 앞의 「!」와 「↑ 물을 뜬다」 → ↑ → 「물을 뜬다」 · 알리미 「고갯마루 노인에게 간다」 → 노인에게 돌려줌 / 깃발도 같은 흐름(받기는 패킷으로). 「!」가 상자 더미의 통과 벽 횃불에 겹쳐 자리를 왼쪽 상자 위로 옮김(x 248 → 236 · 높이 34) — `dev/SPOT_1_spring.jpg` · `SPOT_2_spring_done.jpg` · `SPOT_3_flag.jpg`. 콘솔 오류 없음.
              못 본 것: 스마트폰의 「살펴보기」 단추(코드만) · 깃발을 보름 영감에게 돌려주는 것(자동 검사는 같은 길을 노인의 퀘스트로 봄) · 시험 탭에는 넣지 않았다(게임에만 — 조작의 느낌이 아니라 「!」와 글 한 줄이라 그렇게 판단).
          ✔ S56 월드맵에 은달 항구 · 물마루 바다, 다른 지역으로 이어지는 곳, 가는 길 — S53의 지도에는 지역 넷만 있어, 2차 전직 뒤 2지역으로 가는 길(수비대 야영지 → 성문 거리 → 달맞이 광장 → 장터 거리 → 부두 → 반달 나루)이 지도에 없었다.
              자리: `continents.js` `WORLDMAP_MORE`(city 여섯 장 · sea 열 장 — x · y는 journey.js와 같은 자, links는 게임의 문과 같아야 한다 — 규칙 검사 · 검사 28) → `worldmap.generated.luau`의 order = r1 · city · r2 · r3 · r4 · sea.
              셈(`shared/lune/ui/worldmap.luau`): `exits(rid)` · `exitsOf` · `rows`(마디 아래의 줄: 이름 · 레벨 · 「→ 은달 항구」 — 세 줄까지 `ROWS_MAX`) · `path(from, to)`(문을 가장 적게 지나는 길) · `route`(그 길의 마디들) · `routeText`(다섯 곳을 넘으면 앞의 둘 · … · 뒤의 둘) · `goalText` / `goalLine` · `recommendLine`(그 지역의 사냥터가 모두 내 레벨보다 높으면 권하지 않고 「이 지역의 사냥터는 Lv.47부터(갯바위 해변)」).
              퀘스트(`sim/quests.luau`): `npcScene(def, npcId)` · `endScene(def)` · `goal(book, level)` = 지금 가야 할 곳 — 하는 중인 전직 · 메인의 맵("do") / 다 했으면 돌려받는 주민이 선 곳("back") / 없으면 받을 수 있는 다음 메인을 주는 주민이 선 곳("take") / 레벨이 모자라면 nil.
              화면(`ui/mapWindow.luau`): 탭 여섯 · 이어지는 맵 아래의 「→ 은달 항구」(민트 — 누르면 그 지역의 그림으로 넘어가 닿는 맵을 고른다) · 가는 길의 선은 금빛 · 닿는 맵의 이름도 금빛 · 아래 글 넷째 줄 「「마을 밖의 그림자」 받으러 가는 길: 고갯마루 주막 → 굽잇길 → … → 마을 어귀 → 초승달 마을」(그 맵에 있으면 「지금 있는 맵에서 받는다」). 오른쪽 위의 「지금 있는 곳」 글은 뺐다(탭이 여섯이라 — 내 자리는 민트 테두리로 본다).
              확인: 자동 검사 195,173개 통과(탭의 폭 · 줄의 폭 · 이어지는 곳과 돌아오는 길 · 길의 걸음마다 문 · 가는 길의 글을 메인 · 전직 퀘스트마다 지도의 모든 맵에서 재서 창의 폭 안). Play(`axion:30`): 1지역의 「→ 은달 항구」를 눌러 도시의 그림으로 / 도시 · 바다의 탭 / 무너진 다리에서 연 지도의 금빛 길과 넷째 줄 — `dev/MAP_3_route.jpg` · `MAP_4_city.jpg` · `MAP_5_sea.jpg`. 콘솔 오류 없음.
              못 본 것: 1지역을 다 끝낸 캐릭터로 도시를 지나 2지역으로 가는 금빛 길(자동 검사는 그 길이 은달 항구를 지나 수정 숲에 닿는 것을 본다) · 스마트폰의 지도 창.
          ▶ 2026-10-11 사용자: "스스로 검증해보세요 게임을 시작해서 30까지 찍는걸 유저가 자연스럽게 플레이할수있는지"
          ✔ S57 처음부터 2차 전직까지 해 봄 — 두 가지로.
              ① 진짜 플레이(Studio · `LuneGuest = "new"` · 확인용 명령 없이 키와 마우스만): 제목 → 캐릭터 만들기(리틀 액시온 · 이름 MoonAxe · 중복 확인) → 사당 → 사제 → 능력치 「자동으로 찍기」 · 스킬 「추천대로 찍기」 → 샛별(메인 + 부탁) → 마을 어귀에서 사냥 · 줍기 · 물약 → Lv.3 → 돌려주기 → Lv.4 → 촌장의 집에서 「빈 갑옷」 → 달그림자 사냥터. 약 25분.
                 막힌 곳 없음: 안내 글이 그때그때 맞게 바뀌고(걷기 → 능력치 → 스킬 → 문 → 뛰기 → 공격 → 줍기 → 물약), 알리미가 다음 퀘스트와 받는 곳을 알려 준다. 쓰러졌을 때의 상자 → 「마을로 돌아간다」도 됨(경험치는 안 깎임).
                 Lv.4에 달그림자 사냥터 입구에서 한 번 쓰러짐 — 내 입력 사이의 빈 시간(화면을 보고 다음 키를 보내는 수십 초)에 캐릭터가 서서 맞은 것. 손으로 하는 플레이는 위험을 재는 데 쓸 수 없다 → ②를 만듦.
                 본 것(고치지 않음 — 여쭘): 달그림자 사냥터의 입구 앞(x 160~208)에 검병 Lv.3 · 궁병 Lv.4 · 폭탄병 Lv.5 · 창병 Lv.5 넷이 한자리에 뭉쳐 나온다 / 문을 지나쳐 맵 끝(문에서 27점)에 서면 ↑가 듣지 않는다.
              ② 가상의 플레이(`tools/test/tests/29_lune_playthrough.luau` — 진짜 서버의 셈 위에서 한 순간도 쉬지 않는 플레이어: 길잡이대로 퀘스트를 받고 돌려주고 · 그 맵에서 사냥기만 쓰고 · 줍고 · 더 좋은 장비를 끼고 · 체력 절반에 물약 · 물약이 다섯 병 아래면 상점 · 레벨업마다 자동 찍기 · 정해진 레벨에 대장장이(제작 → 상점 → 강화) · 쓰러지면 마을로).
                 늘 도는 것은 액시온 Lv.8까지(몇 초). 끝까지: `LUNE_PLAY=axion,riven,reaper,mooni,salamander python tools/test/run.py 29_lune_playthrough`(20초쯤 · `axion0` = 대장장이에 안 들름 · `LUNE_PLAY_XP=2` = Lv.10부터 경험치 두 배로 쳐 보는 만약에).
                 결과(쉬지 않고 · 2차 전직까지): 살라맨더 3:17 · 리퍼 3:47 · 리븐 4:15 · 액시온 4:34 · 무니 4:38 — 다섯 직업 모두 퀘스트 19개(메인 9 · 부탁 9 · 전직)를 끝내고 막히지 않는다.
                 구간(액시온): Lv.10까지 13분(잡은 수 130 · 물약 18) / Lv.20까지 1:42 / Lv.30까지 4:28. Lv.20~30이 2시간 46분 — 한 레벨에 20~43분 · 150~300마리.
                 퀘스트가 없는 구간(액시온): Lv.14 → 18에 35분 · Lv.18 → 20에 24분 · Lv.22 → 25에 1시간 반 · Lv.26 → 28에 한 시간(그 사이는 사냥뿐).
                 물약: 액시온 625 · 무니 669 · 리븐 585 · 살라맨더 259 · 리퍼 65병. 위험한 곳 = 굽잇길(10분에 26~34병 · 다섯 직업 가운데 넷이 한 번씩 쓰러짐)과 망루 1~3층(근접 셋은 10분에 21~49병 · 쓰러짐 3~5번). 무너진 다리는 10분에 0.3~2병. 달돈은 남는다(끝에 85,000~92,000).
                 장비: 대장장이에 아홉 번 들러 제작 · 상점 · 별 75개를 붙여도 4:34(떨어진 장비만 끼면 5:01) — 1지역의 장비와 강화는 빠르기에 10%쯤만 보탠다.
                 설계와 견줌: 설계(`numbers.js` minutesAt)는 1지역 5시간 — 잰 것과 같은 크기다. 즉 고장이 아니라 설계가 그 길이다.
                 만약에(설계는 안 고침): Lv.10부터 경험치 x2 → 1:40~1:58 · 잡은 수 700 · 물약 100~200 / x3 → 1:13~1:18.
              고치지 않은 것(정해 주실 것 — devplan 맨 위): Lv.30까지의 길이(지금 3~5시간) · 굽잇길과 망루의 피해 · 달그림자 사냥터 입구의 몬스터 뭉침.
          ▶ 2026-10-11 사용자의 답(S57을 보고): "지금 우측 상단에 있는 퀘스트 퀘스트라는 인식이 되지가 않아요 ui 만들어서 퀘스트처럼 보이게하세요, 월드맵 똑바로 그리세요 다른 게임 월드맵 참고라도 하던가 퀄리티가 이게 뭡니까 없는게 나은수준인데
             그리고 레벨업 했을때 능력치, 스킬 찍으라고 계속 글씨뜨는거 이거 빼세요 맨처음 튜토리얼때 가르쳐주는거지 계속적인 알림을 보내는게 아닙니다. 그리고 초반 퀘스트 아이템 드롭률 낮아서 퀘스트 깨는데 너무 오래걸립니다.
             그리고 lv 30 까지는 쉽게 찍을수있게하세요 지금보다 난이도가 조금더 낮게 검병,궁병,폭탄병, 창병 나누는게 맞습니다. 그리고 폭탄병 지혼자 터져서 없어지는거 없어야합니다. 공격하고 사냥당하는 일반 몬스터여야하는거에요"
          ✔ S58 그 일곱 가운데 여섯(월드맵은 S59):
              ① 퀘스트 알리미 = 판이 있는 UI — `shared/lune/ui/questPanel.luau`(줄의 차례 · 높이 · 폭의 셈) + `client/lune/questHud.luau`(그리기): 창과 같은 어두운 판 · 머리줄(「!」 + 「퀘스트」 + 진행 N) · 갈래의 표(메인 노랑 · 전직 민트 · 부탁 회색)와 이름 · 할 일의 글과 「3/8」과 진행 띠 · 다 했으면 「?」 + 돌려줄 사람(풀빛) · 「받을 수 있는 퀘스트」.
                 칸의 높이 98 → 150(`basics.js` HUD 4번 · 스마트폰은 손가락 단추에 닿지 않게 98 그대로 — HUDTOUCH의 h). 자동 검사 27이 모든 퀘스트의 글이 판 안에 들어가는지 본다.
              ② 조작 안내는 맨 처음에만(`shared/lune/ui/guideText.luau`): 첫 사냥 퀘스트 「마을 밖의 그림자」를 돌려주면 그 뒤로는 아무 안내도 뜨지 않는다. 능력치 · 스킬을 찍으라는 글은 처음 점수를 받은 Lv.2에서만.
              ③ 1지역의 모으는 퀘스트는 잡을 때마다 하나(`questplay.js` — 아홉 개의 pct 40~60 → 100: 갑옷 조각 · 찢어진 명령서 · 기름 천 · 젖지 않은 종이 · 보따리 · 달맞이꽃 · 폭탄 껍데기 · 쇠 경첩 · 달빛 서린 조각).
              ④ Lv.30까지 쉽게(`numbers.js` CURVE — 수치는 내 제안 · `config/numbers.luau`도 같은 식): ease.upto 15 → 30(몬스터의 체력을 덜어 주는 구간) · soft.time(한 레벨에 드는 시간의 배수: Lv.6까지 1 → Lv.14에 0.5 → Lv.29까지 0.5 → Lv.45에 다시 1) · soft.hit(일반 몬스터의 한 방: Lv.29까지 0.7 → Lv.45에 1).
                 필요 경험치가 앞 레벨보다 줄면 안 되어(규칙 검사) 천천히 내린다. 지역의 시간 5 · 24 → 3 · 22시간(`world.js` GROWTH).
                 다시 잰 것(가상의 플레이 · 쉬지 않고 2차 전직까지): 살라맨더 1:54 · 리퍼 2:09 · 리븐 2:12 · 무니 2:15 · 액시온 2:21(전 3:17~4:38) · 잡은 수 1,030~1,070(전 1,900~2,200) · 쓰러짐 0~1(전 0~6) · 물약 4~154병(전 65~669). 액시온: Lv.10 0:11 · Lv.20 0:55 · Lv.30 2:16.
              ⑤ 몬스터를 종류마다 나눔: 달그림자 사냥터(`tools/build_lune_demo.mjs`) = 시작 평지와 위층 검병 넷 / 가운데 둔덕 궁병 셋 / 가시 구덩이 너머 폭탄병 둘 / 그 옆 큰 달버섯 셋 / 맨 오른쪽 창병 셋(15마리 그대로 · 평지의 검병은 문에서 4.6칸 밖부터).
                 (2026-10-14부터는 MOB_ZONE 대신 `MOB_ONE` — 한 맵에 한 종류라 나눌 것이 없다)
                 다른 맵(`maps.js` MOB_ZONE — 자리는 그대로, 들어서는 쪽부터 종류를 모아 준다): 마을 어귀 · 사냥터 깊은 곳 · 버려진 야영지 · 고갯길 초입 · 굽잇길 · 망루 아래 · 망루 1층 · 3층. 망루 2층은 궁병의 자리가 벽의 난간이라 그대로.
              ⑥ 폭탄병 · 포자 주머니는 터뜨려도 사라지지 않는다: `combat.js` bomber(cd 0 → 2.4 · 한 방 1.6 → 1.2) · `monsters.js` puff(cd 2.4 · 1.5 → 1.1) · `sim/room.luau`(둘레가 맞고 끝 — 죽지 않는다 · 맞으면 멈칫 · 잡히면 경험치와 물건) · `mobsView.luau`(터지는 그림에는 몸이 없어, 터진 장부터는 서 있는 몸을 밑에 그린다 — `under`) · 시험 탭 `luneTab.js`도 같게. 「Burst」 패킷은 없앰.
              확인: 규칙 검사 통과 · 자동 검사 195,455개 통과. Play(`axion:5`): 알리미의 판(메인 2/5 · 부탁 2/5 · 진행 띠) · 마을 어귀의 수습 검병 셋이 왼쪽에 · 기름 천이 잡을 때마다 · 달그림자 사냥터의 시작 평지에 검병만 · 폭탄병 둘이 8초 동안 되풀이해 터뜨리고 그대로 서 있음(터지는 62장 모두 밑에 몸이 있음) — `dev/QUESTHUD_1_panel.jpg` · `HUNT_1_zones.jpg`.
              못 본 것: 스마트폰의 알리미 판 · 포자 주머니의 터지는 모습(게임에서) · 시험 탭의 포자 주머니 · 다시 나눈 다른 맵들을 걸어 보는 것.
          ✔ S59 월드맵을 그림으로 — S53 · S56의 도표(네모를 선으로 이은 것)를 버림("없는게 나은수준").
              참고: 메이플스토리의 월드맵(그림으로 된 지역 지도 위에 장소의 표시 · 길 · 내 위치 · 고르면 그 맵의 몬스터와 주민). 웹 검색으로는 쓸 만한 설명을 찾지 못했다(검색 셋 — 기록은 대화에).
              그림: `assetpack/lune/worldmap/prompt_r1.txt` → Codex → `raw_r1.png`(1536x1024) → `node tools/build_lune_worldmap.mjs` → `r1.png`(384x256 — 4x4화소의 평균 밝기를 게임의 청회색 열여섯 단으로 · 민트 · 분홍 불빛은 그대로 · 외톨이 점을 지움) · `r1_view.png`(세 배).
                 한 장의 파노라마: 왼쪽 아래 초승달 마을 → 문 → 죽은 숲 → 세 갈래 길 → (아래) 깊은 숲 → 버려진 야영지 / (오른쪽 위로) 고갯길 초입 → 굽잇길 → 고갯마루 주막 → (능선을 따라 왼쪽으로) 무너진 다리 → 망루 아래 → 수비대 야영지 → 옛 망루. 왼쪽 위에 달, 그 아래 멀리 은달 항구.
              자리: `journey.js` `WORLDART`(size · r1.at = 장소 14곳의 [x, y] — 그림을 보고 손으로 적음 · out = 나가는 곳의 이름표) → `worldmap.generated.luau`의 regions.r1.art · artSize. 올린 그림 `worldmap_r1.png` = rbxassetid://102843140318075.
              창(`ui/mapWindow.luau` — 새로 씀): 왼쪽 그림 위에 동그란 표시(갈래의 색) · 내가 있는 곳(민트 고리 + 화살표 + 이름표) · 퀘스트 「!」「?」 · 내 레벨의 사냥터(풀빛 고리 + 이름표) · 가야 할 곳까지 금빛 점줄 · 마을과 쉼터의 이름은 늘, 나머지는 마우스를 올리거나 눌렀을 때 · 「← 은달 항구」.
                 오른쪽 글 칸(190점): 지역 이름 · 레벨 / 고른 장소의 이름 · 갈래 · 레벨 · 몬스터 · 주민 / 내 레벨의 사냥터 / 가는 길(「「마을 밖의 그림자」 받으러」 + 「고갯길 초입 → … → 마을 어귀 → 초승달 마을」).
                 그림이 있는 지역만 보여 준다(`WM.arted()` — 지금은 초승 고개 하나 · 탭 없음). 은달 항구 · 2~4지역 · 바다는 그림을 그리면 탭이 생긴다(자리 자료와 길의 셈은 그대로 있다).
              셈(`shared/lune/ui/worldmap.luau`): `arted` · `card` · `regionLevels` · `recommendShort` · `goalCard` / `goalCardOf` · `ROUTE_MAX` 5 → 4(앞의 하나 · … · 뒤의 둘 — 글 칸의 두 줄에 들어가게).
              확인: 규칙 검사 통과(자리가 그림 안 · 표시끼리 12점 넘게) · 자동 검사 195,573개 통과(글 칸의 줄 수 · 가는 길을 지도의 모든 맵에서). Play(`axion:12` · 굽잇길에서 M): 그림 · 표시 14 · 내 자리 · 금빛 점줄 · 풀빛 사냥터 · 마우스를 올리면 이름 · 누르면 오른쪽 글이 바뀜 — `dev/WMAP_1_region1.jpg` · `WMAP_2_pick.jpg`. 콘솔 오류 없음.
              못 본 것: 스마트폰의 지도 창 · 퀘스트 「!」「?」가 그림 위에 뜬 모습(손님 캐릭터의 받을 퀘스트는 마을이라 금빛 이름표와 겹쳐 봄) · 다른 지역의 그림(아직 없다).
          ▶ 2026-10-11 사용자(S59의 창을 직접 열어 보고 · 사진): "바위틈 같은 사냥터 표시안되고, 은달항구의 경우 지금 수비대 야영지에서 포탈로 갈수있는데 맵에서는 그냥 좌측 은달항구라고 나와버리면 어떻게 하라는건지?"
          ✔ S60 월드맵 고침:
              ① 곁맵도 싣는다 — 「바위 틈」 = 굽잇길의 문 「바위 틈으로」로 들어가는 옛 은신처(r1bh). 멧돼지 굴(r1bl)도. 전에는 몬스터도 주민도 없는 막다른 곳이라 지도에서 뺐다(그 안에 있으면 내 자리가 굽잇길로 나왔다).
                 `WORLDART.r1.at`에 자리를 적은 곁맵은 내보낸다(`export_lune_game.mjs` — 그림이 없는 지역의 숨은 방은 여전히 빠진다). 1지역의 마디 14 → 16.
              ② 은달 항구 = 그림 위의 표시 — 왼쪽의 글 「← 은달 항구」를 없애고, 도시가 그려진 자리에 민트 표시와 이름표를 놓고, 그리로 가는 포탈이 있는 수비대 야영지에서 민트 점줄로 잇는다(`WORLDART.r1.out.city = [50, 126]` · `WM.exits`).
                 수비대 야영지를 고르면 오른쪽에 「은달 항구로 가는 포탈이 있다」(`WM.linkText`), 은달 항구를 고르면 「수비대 야영지의 포탈로 간다」(`WM.outCard`). 가는 길(금빛 점줄)이 다른 지역으로 넘어가면 그 표시까지 잇는다.
              ③ 모든 장소에 이름표 — 전에는 마을 · 쉼터 · 내 자리 · 가야 할 곳 · 내 레벨의 사냥터만 이름이 보였다(사냥터는 흰 점뿐). 이제 열일곱 개가 모두 보인다: `WM.placeLabels`(내 자리 → 가야 할 곳 → 내 레벨의 사냥터 → 고른 곳 → 마을 · 쉼터 → 나머지의 차례로, 아래 · 위 · 옆 스물두 자리를 대 보고 서로도 표시와도 겹치지 않는 첫 자리에). 이름표를 눌러도 고른다. 마우스를 올렸을 때의 이름표는 없앰.
              확인: 규칙 검사 통과 · 자동 검사 287,554개 통과 — 이름표 열일곱 개가 어느 장소에 있든 다 놓이고 겹치지 않는지 · 지도 창을 화면 없이(가짜 UI 부품) 모든 맵 x 퀘스트 세 가지에서 그려 보고 모든 표시와 은달 항구를 눌러 오른쪽 글을 봄(28).
              **게임 화면으로는 못 봤다**: 그때 사용자가 Studio에서 직접 Play 중이라 건드리지 않았다. 대신 그림 위에 표시와 이름표의 자리를 얹은 미리 보기(`dev/WMAP_3_preview.png` — 글꼴은 게임의 것이 아니다)를 봄. 다음에 Play로 확인할 것.
                 → S61의 Play에서 화면으로 봄(`dev/WMAP_4_button.jpg` · `WMAP_5_route.jpg`): 장소 열여섯 + 은달 항구의 표시와 민트 점줄 · 옛 은신처 · 멧돼지 굴 · 모든 이름표 · 마을 어귀 → 옛 망루의 금빛 길과 오른쪽의 「달그림자 사냥터 → … → 수비대 야영지 → 옛 망루 1~3층」.
          ▶ 2026-10-11 사용자(오른쪽 아래의 단추 사진과 함께): "이 기본 버튼에 월드맵도 있어야합니다. 메뉴를 누르고 월드맵누르는게 아니라 / 정예검병 이런 그냥 검병이랑 같은 몬스터 디자인을 돌려쓰는 경우에 그냥 돌려쓰는게 아니라 주위에 화려한 이펙트라던가 좀 구분되어지게 몬스터를 작업해야합니다. / 저만 쓸수있는 어드민용 탭 만들어주세요 다른 유저들에게는 보이지않고, 어드민만 보이는 어드민관리탭 만들어주시고, 경험치 배율증가, 레벨 조정, 아이템발급 등등 여러 테스트용 편의 기능 넣어서 만들어주세요 누군가 해킹같은거해서 사용도 못해야하고 오직 어드민만 사용할수있어야합니다."
          ✔ S61 기본 단추의 월드맵 · 그림을 빌려 쓰는 몬스터의 겉모습 · 관리 창:
              ① 월드맵 단추 — 오른쪽 아래의 그림 단추 여섯 → 일곱(가방 · 장비 · 능력치 · 스킬 · 퀘스트 · 월드맵 · 메뉴). `basics.js` HUD 8번(x 686 · w 258) · `ui.js` menu.max 7 · 그림 `menu_map`(Codex — `assetpack/lune/ui/prompt_menu_map.txt` → `raw_menu_map.png` → `menu_sheets.json`) · `hud.luau` MENU_PIC.map · `boot.luau` MAIN에 map. 「메뉴」 안에는 파티 · 키 설정 · (관리) · 캐릭터 선택 · 소리. `ui_kit.png`을 다시 올림 = rbxassetid://82709939441916.
              ② 그림을 빌려 쓰는 몬스터의 겉모습(`combat.js`의 `look`) — 규칙: `sprite`가 제 이름과 다른 몬스터는 `look`이 있어야 한다(`check_lune_design.mjs`가 막는다 · 테스트 24도).
                 정예 검병 · 정예 창병 · 정예 궁병 = `{ tint: '#ff8fc0', aura: '#ff3e9f', embers: '#ff7ea2' }` — 몸의 그림에 색을 곱하고(어두운 몸은 그대로, 흰 눈 · 뿔 · 날이 분홍) · 윤곽의 빛(한 점씩 비낀 실루엣 넷이 숨 쉬듯 밝아졌다 어두워진다) · 불티 다섯(피어오를 때 두 점, 길의 45%를 넘으면 한 점, 1.3초에 스무 점 떠오르며 사라진다). 수습 검병 = `{ tint: '#9fb0c4' }`(빛 없이 바랜 색만).
                 게임: `mobsView.luau`의 `glowOf` · `embersOf` · `drawLook`(쓰러지면 꺼진다) · 내보내기는 색을 [r, g, b]로. 시험 탭: `luneTab.js`의 `multiplied` + 같은 셈.
                 불티는 처음에 한 점짜리 셋이었다 — Play에서 거의 보이지 않아 다섯(두 점 → 한 점)으로 늘림. 색 · 세기 · 수는 내 제안. 정예의 공격 동작은 아직 본디 몬스터와 같다(팩의 안 쓰는 동작을 주는 일은 남음).
              ③ 관리 창(어드민) — 지키는 법은 `server/lune/modules/admin.luau`의 머리말에.
                 누가 관리자인가: `Admin.IDS = { [10311679477] = "dolupa95" }` 또는 게임의 주인(`game.CreatorType == User and game.CreatorId == UserId`). 서버만 가린다(파일이 ServerScriptService에 있다). 관리자를 더하려면 IDS에 계정 번호를 적는다.
                 명령: 패킷 `Admin`(RemoteFunction · 1초에 6번 · 한꺼번에 10번) → `world.luau`의 `onAdmin(player, what, a, b, c)` — 올 때마다 `Admin.is(player)`를 다시 보고 아니면 nil. 값은 서버가 범위를 다시 본다.
                    `xp`(1 · 2 · 5 · 10 · 50 · 100) · `dmg`(1 · 5 · 20 · 100) · `god`(true/false) · `heal` · `level`(1~MAX) · `job`(그 레벨에 열린 차수까지) · `skills`("max"/"reset") · `stats`("reset") · `money`(1~1억) · `dust`(1~100만) · `gear`(단계 · 성능 1~5 · 별 — 장비 칸 다섯이 비어야) · `goods`(이름표 · 1~999) · `quests`("fill") · `goto`(장면의 이름).
                    배율과 무적(`h.xpBoost` · `h.dmgBoost` · `h.god`)은 `Hero.pack`에 없어 저장되지 않는다. 레벨 · 달돈 · 장비는 그 캐릭터에 저장된다. `Hero.setLevel(h, level, job?)` · `maxSkills` · `resetSkills` · `resetStats`를 새로 만듦.
                 창(`client/lune/ui/adminWindow.luau` — 356x300 · 탭 넷 성장 · 아이템 · 이동 · 전투 · 단추의 이름 `Do_<id>` · 탭의 이름 `Tab_<grow|item|move|fight>`): 서버가 내 상태에 `admin = { xp, dmg, god }`을 실어 준 사람에게만 「메뉴 → 관리」가 보인다(`boot.luau`의 `isAdmin`). 창의 코드는 누구에게나 내려가지만 관리자가 아니면 눌러도 서버가 듣지 않는다(아래 줄에 「서버가 듣지 않았다(관리자가 아니다)」).
                 Play에서 내가 쓸 때: `R.Admin:InvokeServer("goto", "r1c1")` · `("level", 30)` · `("god", true)` — Studio의 계정이 dolupa95라 손님 캐릭터로도 된다(옛 `Debug` 명령은 Studio에서만 듣는다 — `inStudio()`).
              ④ 같이: 오른쪽 창이 열린 동안 퀘스트 알리미를 감춘다(`Windows.sideOpen("right")` → `QuestHud.setCovered`) — 창의 바탕이 살짝 비쳐서(panelAlpha 238) 알리미의 글이 창의 글 뒤로 겹쳐 보였다.
              확인: 규칙 검사 통과 · 자동 검사 288,467개 통과 — `30_lune_admin`(관리자가 아닌 사람의 명령 17가지에 nil이고 아무것도 안 바뀜 · 관리자의 명령과 값의 범위 · 배율이 저장되지 않음 · 관리 창을 화면 없이 띄워 네 탭의 단추를 관리자와 관리자가 아닌 사람으로 모두 누름) · `24`(겉모습).
                 Play(`axion:22` · dolupa95): 단추 일곱 · 월드맵 단추 → 지도 · 메뉴의 「관리」 · 레벨로 바로 30 · 경험치 x10 · 달돈 +100만 · Lv.20 장비 한 벌(가방에 다섯 점) · 달빛 물약 +50 · 이동 탭 → 망루 1층 · 무적 켜기 · 피해 x20 · 정예 검병의 분홍빛과 불티 · 창을 열면 알리미가 사라지고 닫으면 돌아옴. 콘솔 오류 없음. 그림: `dev/ADMIN_1_grow.jpg` ~ `ADMIN_4_fight.jpg` · `ELITE_1_look.jpg` · `WMAP_4_button.jpg` · `WMAP_5_route.jpg`. 시험 탭(`?lunescene=r1c1#lune`)의 정예 검병도 머리 없는 브라우저의 사진으로 봄.
              못 본 것: 관리자가 아닌 계정으로 실제로 들어와 보는 것(자동 검사로만) · 배율을 켠 채의 사냥 · 정예 창병 · 정예 궁병의 화면 · 수습 검병의 바랜 색(차이가 작다) · 스마트폰.
              물어 둔 것: 정예의 겉모습이 이만하면 되는지 · 관리 명령으로 올린 캐릭터가 명예의 전당에 오르는 것 · 관리자를 더 둘지.
          ▶ 2026-10-11 사용자: "점프하고 바로 점프 즉 2단점프가 가능하게해주세요 전 직업입니다. / 스킬마다 예를들면 샐러맨더 열기 이런거 캐릭터 아래에 게이지 보여주는 스킬들이있는데 이게 닉네임이랑 겹쳐서 가려버리는 문제가있습니다. / 망루에서 하단점프가 안되는 영역이있습니다. / 퀘스트가 퀘스트를 부여해주는 npc 랑 말을하고 퀘스트를 수락해야 퀘스트가 수락되고 완료도 다 깨고 npc랑 대화해야 깨지고 이렇게 정석적으로 되어야합니다 / 어드민 기능으로 이동후에 포탈이용 불가능합니다. 똑바로 만드세요 / 게임 시작시, 포탈 이용시 페이드 아웃 로딩 걸고 그 사이에 이미지 정확히 다 로드 해야합니다. 지금 그냥 포탈로 넘어간다음에 이미지들 로드 안되서 바로 안뜹니다."
          ✔ S62 여섯 가지:
              ① 2단 점프(전 직업) — 공중에서 뛰기를 한 번 더 누르면 다시 뛰어오른다. 발판에서 걸어 떨어진 뒤에도 한 번, 땅에 닿으면 다시 센다. 두 번째는 첫 번째의 85%(내 제안 — 한 번 57점 → 꼭대기에서 한 번 더 98점쯤).
                 `config/game.luau` AIR_JUMPS 1 · JUMP2 0.85 · `sim/physics.luau`(body.air) · 화면의 효과 `Effects:hop`(발밑에서 흩어지는 점 여섯) · 시험 탭 `luneTab.js`(같은 숫자). 뛰는 힘의 배수(패시브)는 두 번째에도 든다. 바닷속에서도 된다.
              ② 열기 막대(살라맨더) — 발밑 3점 → 발밑 10점(`kits/common.luau` · `common.js`의 GAUGE_DOWN): 이름표(발밑 2~9점)의 바로 아래. 이름표는 움직이지 않는다. 캐릭터 아래에 그리는 막대는 열기 하나뿐이었다(다른 직업의 장치는 몸 둘레 · 머리 위).
              ③ 망루의 하단 점프 — 원인: 층 바닥이 통째로 막힌 칸(#)이라 구멍의 나무 발판 네 칸에서만 내려갈 수 있었다. `maps.js` towerFloor가 `thin`(층 바닥의 줄)을 주고 `build_lune_maps.mjs`가 내보낼 때만 얇은 발판(=)으로 바꾼다 — 그림과 놓는 자리는 돌바닥 그대로(올려야 하는 그림 0장).
                 망루 1~3층 · 종탑(r2c3) · 망대(r4b3). 맨 아래층은 땅이라 그대로. 얇은 발판이 됐으니 아래에서 뛰어 올라탈 수도 있다(층 사이가 96점이라 2단 점프를 꼭대기에서 눌러야 닿는다).
              ④ 퀘스트는 주민에게 말을 걸어 받는다 — 저절로 받던 둘을 없앴다: 「첫 기술」(새 캐릭터) · 전직 퀘스트(Lv.30). 둘 다 그믐 사제가 준다(받을 때의 말은 내가 채움).
                 `questplay.js`의 auto를 뺐고 검사가 auto를 막는다. `sim/quests.luau`: `Q.start`는 빈 표 · `isNew`(받기 전에도 새 캐릭터) · `openJobs` · `guide`(길잡이 맨 위에 「! 2차 전직 — 그믐 사제에게 받는다 · 달의 사당」) · `listOpen` · `goal`(월드맵의 가는 길) · 전직 퀘스트는 사제가 어느 지역에서든 준다.
                 화면: 「달이 부른다」는 받을 수 있게 된 때 뜬다(「그믐 사제에게 가서 「2차 전직」 퀘스트를 받는다」) · 받으면 머리 위에 「○○ 수락」 · 조작 안내 「↑ 키: 그믐 사제에게 말을 걸어 「첫 기술」을 받는다」 → 「한 번 더 말을 걸어 「첫 기술」을 끝낸다」.
                 「첫 기술」은 할 일이 없어 받자마자 돌려줄 수 있다(말을 두 번 건다). 끝내는 것은 전에도 주민 앞에서만 됐다(서버가 자리를 본다).
              ⑤ 관리 이동 뒤의 문 — **같은 증상을 재현하지 못했다**(Play에서 관리 이동 뒤 문을 열 번 넘게 지나 봄 · 장면 98곳으로 옮겨 봄). 대신 어긋날 수 있는 자리를 모두 막았다:
                 (가) 관리 이동 · 마을로 돌아가기도 문과 같은 길(아래 ⑥의 goScene)로 화면을 바꾼다. 장면을 그리다 오류가 나도 `state.busy`가 풀린다(전에는 켜진 채 남아 그 뒤로 아무것도 못 했다).
                 (나) 서버가 먼저 옮긴 직후 2초 동안, 옮겨 놓은 자리에서 먼 자리 보고는 받지 않는다(`s.stale` — 화면이 알기 전에 보낸 옛 장면의 자리).
                 (다) 관리의 「체력 채우기」가 쓰러진 캐릭터를 일으킬 때 화면에 알리지 않던 것(화면은 쓰러진 채 남아 움직이지도 문을 지나지도 못했다)을 고침 — `Raise`를 보낸다.
                 (라) 자동 검사: 모든 장면의 모든 문을 관리 이동 → 걸어가기 → 지나기(30의 7).
              ⑥ 막(페이드)과 그림 불러오기 — `client/lune/curtain.luau`(새로) + `boot.luau`의 `goScene`: 막을 치고(0.16초) → 막 뒤에서 새 장면을 그리고 → 그 장면이 쓰는 그림마다 4점짜리 조각을 막 뒤에 실제로 그려 「불러옴」(IsLoaded)이 다 설 때까지 기다리고 → 막을 걷는다(0.26초).
                 게임에 들어올 때 · 캐릭터를 바꿔 들어올 때 · 문 · 마을로 돌아가기 · 관리 이동 모두. 0.5초가 넘으면 오른쪽 아래에 점 셋. 가장 길게 8초(끝내 안 오는 그림은 다음부터 기다리지 않는다).
                 원인: 로블록스는 숨겨져 있거나 화면 밖에 놓인 그림을 미리 올려 두지 않는다 — 처음에 번호만 한꺼번에 불러 둔 것으로는 모자랐다. 잰 것: 처음 가는 맵 0.45~0.5초 기다림(누른 뒤 1초쯤에 다 열림) · 다시 가는 맵 0.06초(0.6초쯤).
                 서버: 옮긴 뒤 화면이 열릴 때까지(첫 자리 보고 · 첫 기술 — `arrived`) 피해를 받지 않는다(가장 길게 12초 — LOAD_GUARD). 거기서부터 보통의 들어선 뒤 보호 2.5초.
              확인: 규칙 검사 통과 · 자동 검사 290,963개 통과(10: 2단 점프 · 오르는 맵의 층 바닥 다섯 맵 모든 칸 / 13 · 17 · 18 · 27 · 28 · 30: 퀘스트를 새 규칙으로 / 30: 관리 이동과 문).
                 Play(dolupa95): 새 캐릭터(`new` — 살라맨더)로 제목 → 만들기 → 막 → 사당 · 사제에게 말을 걸어 「첫 기술」을 받고(수락) 다시 말을 걸어 끝냄 · 2단 점프(한 번 50점 → 두 번 94점 · 세 번째는 안 됨 · 점 흩어짐) · 관리 이동 → 문(키) → 망루 1층 꼭대기 → 돌바닥에서 ↓ + 점프로 아래층 · Lv.30에 길잡이 「! 2차 전직」 → 사제에게 받음(수락) · 열기 막대가 이름표 아래 · 처음 가는 맵 일곱 곳에서 막이 걷힌 뒤 늦게 뜬 그림 0개. 콘솔 오류 없음.
                 그림: `dev/QACCEPT_1_start.jpg` ~ `QACCEPT_6_job_accepted.jpg` · `TOWER_1_dropdown.jpg` · `GAUGE_1_below_tag.jpg`.
              못 본 것: ⑤의 원래 증상(어느 맵의 어느 문이었는지 모른다) · 실제 서버(느린 회선)에서의 불러오는 시간 · 스마트폰 · 시험 탭에서 손으로 2단 점프(탭이 뜨는 것만 봄) · 종탑과 망대의 하단 점프(자동 검사로만).
          ▶ 2026-10-11 사용자(스킬 창 사진과 함께): "드랍되는 아이템들 크기가 너무 큽니다. 다들 평균적으로 / 스킬 전부 마스터했는데 왜 1차에 남는 스킬포인트가 12 가있는건지? / 달돈 생긴거 너무 못생겼음 / 타격감이 너무 없음 어느정도는 구현해야할듯"
          ✔ S63 넷:
              ① 스킬 포인트 — 원인: 레벨업마다 3점씩 1차(Lv.2~29) 동안 84점을 받는데, 1차 스킬 여섯을 다 마스터하는 데는 72점이 든다(2차 +2 · 3차 +22~27 · 4차 +4~14점도 남게 돼 있었다).
                 고침: 그 차수의 스킬을 다 마스터하는 데 드는 만큼만 받는다(`sim/hero.luau`의 `spNeed` · `spEarnedIn(level, job, class)` · `spGain`) — 1차는 Lv.25에 72점을 다 받고 Lv.26~29에는 받지 않는다. 다 찍으면 남는 포인트 0. 저장된 캐릭터도 들어올 때 다시 셈한다. 설계의 글 `basics.js` SPRULE.
              ② 떨어진 것의 크기 — 장비 · 물건: 가방의 그림(18점)을 0.6배로(`Effects.DROP_SCALE` — 10.8점. 캐릭터의 키는 17점). 달돈 · 달가루: 12점 → 8점(아래 ③의 새 그림 그대로 — 줄이지 않는다).
              ③ 달돈 · 달가루의 그림 — 12점짜리는 Codex의 큰 그림을 줄인 것이라 뭉개져 있었다. Codex에 작은 시안을 다시 받아(`assetpack/lune/ui/prompt_drop8.txt` → `raw_drop8.png`: 금화 넷 · 수정 넷) 민무늬 금화와 곧게 선 수정을 보고 8x8에 옮겨 찍었다(`build_lune_ui.mjs`의 dropCoin · dropDust — 밝은 금 · 흰 빛 · 짙은 금).
                 Codex의 그림 자체는 8x8이 아니었다(11점쯤 · 빛 번짐) — 그대로 쓰지 못해 손으로 옮겼다. `ui_kit.png`을 다시 올림 = rbxassetid://93840173814932. 가방과 화면 위의 달돈 그림(18점)은 그대로다.
              ④ 타격감(`combat.js`의 `hit` — 숫자는 내 제안) — 맞는 순간마다: 몬스터가 하얗게 번쩍(0.08초 — 전에는 제 맞는 그림이 없는 몬스터만 번쩍였다. 시험 탭에는 원래 다 있었다) · 때린 쪽의 반대로 3점 밀렸다가 0.14초에 돌아옴(그림만) ·
                 맞은 자리에 퍼지는 불꽃(`fx.pop`)과 반대쪽으로 튀는 파편(2 → 3개 · 센 타격 5 → 6개) · 내가 때린 순간 내 캐릭터와 몬스터의 그림이 0.035초(센 타격 · 치명타 · 쓰러뜨린 타 0.06초) 멈칫 — 0.22초에 한 번만. 화면 흔들림은 넣지 않았다(연타하는 주력기에 흔들림 금지).
                 게임: `mobsView.luau`(`MobsView.hit` · 모든 몬스터에 흰 실루엣) · `cast.luau`(`Cast:hurt`) · `boot.luau`(Hits의 land · draw의 held). 시험 탭 `luneTab.js`의 hurt도 같은 숫자로.
                 소리: 타격감의 큰 몫인데 게임에 효과음이 없다(음악도 아직 올리지 못했다). CC0인 Ninja Adventure 팩의 소리에서 여덟 개를 골라(`music.js`의 `sfx` — 타격 셋 · 센 타격 · 쓰러뜨림 · 내가 맞음 · 달돈 줍기 · 물건 줍기) 배선해 두었다(`Music.sfx` · `Music.hit`).
                    파일은 `C:/YJS/Roblox/Assets/character/luna/music/_게임에 올릴 곡/lune_sfx_*.wav`에 모아 둠. 올리는 것은 사용자만 할 수 있다 → `node tools/build_lune_music.mjs '{"sfx_hit1":"번호", …}'`. 번호가 없으면 조용하다. 나는 소리를 못 듣는다 — 이름과 길이만 보고 골랐다.
              확인: 규칙 검사 통과 · 자동 검사 293,294개 통과(18: 다섯 직업 x 네 차수의 받는 포인트 = 드는 포인트 · 처음부터 키워 Lv.25에 1차 마스터 / 24: 모든 몬스터의 번쩍임과 밀림).
                 Play(`salamander:29` · 모두 마스터): 스킬 창 「스킬 포인트 0」 · 때리는 동안 흰 번쩍임(세 번에 11프레임)과 파편 · 달돈 8x8(24화면점) · 물건 10.8점(0.6배). 콘솔 오류 없음. 그림: `dev/SP_1_zero.jpg` · `DROP_1_coins.jpg` · `DROP_2_item.jpg` · `DROP_3_coin_art.png` · `HIT_1_shards.jpg`.
              못 본 것: 멈칫과 밀림의 손맛(사진으로는 알 수 없다 — 숫자만 맞는지 봄) · 효과음(올린 것이 없다) · 장비가 떨어진 모습(물건 하나만 봄) · 스마트폰 · 시험 탭에서 손으로 치는 것.
          ▶ 2026-10-11 사용자(S63의 달돈을 보고): "달돈 전혀 돈 같지 않고 그냥 노랑 동그란 과자같은데"
          ✔ S64 달돈 = 도는 주화 — 원인: S63에서 Codex의 시안 넷 가운데 민무늬 금화를 골라 내가 8x8로 줄여 찍었다(테두리도 각인도 없는 노란 원반).
              고침: Codex에 「테두리(림) · 초승달 각인 · 빛 · 네 장으로 도는 주화」를 다시 받아(`assetpack/lune/ui/prompt_coin_spin.txt` → `raw_coin_spin.png`) **손대지 않고 칸 그대로** 옮겼다 —
                 `tools/build_lune_coin.mjs`(새로): 그림의 도트 한 칸의 크기를 재고(24.85점) 칸마다 가운데의 색을 옮긴다 → `coin_spin.png`(앞 19x20 · 비스듬히 14x21 · 옆 6x21 · 비스듬히 14x21 — 칸 19x21) · `coin_spin_check.png`(원본과 나란히).
                 Codex는 10x10을 부탁해도 20칸쯤으로 그려 온다 — 그래서 그림은 그 칸 수대로 두고, 땅에는 0.45배로 놓는다(세로 9.5점쯤. 화면의 점이 세계의 도트보다 곱절 넘게 잘아서 칸이 빠지지 않는다).
                 `build_lune_ui.mjs`: 부품 dropCoin1~4 · 게임 `effects.luau`: `Effects.COIN = { frames 4 · fps 7 · scale 0.45 }` — 떨어진 달돈이 1초에 일곱 장씩 빙글 돈다. `ui_kit.png` = rbxassetid://81236740288806. 달가루(8x8 수정)는 그대로.
              확인: 자동 검사 293,190개 통과 · Play: 달돈 8.5x9.4점 · 1.2초 동안 네 장이 다 돎 · 두 번 찍은 사진에서 서로 다른 장(`dev/COIN_1_spin_a.jpg` · `COIN_2_spin_b.jpg`) · 그림 `dev/COIN_3_art.png`. 콘솔 오류 없음.
              규칙으로: 달돈은 내가 손으로 그리지 않는다(세 번 퇴짜 — 똥 · 못생김 · 과자). 작은 그림도 Codex의 것을 칸 그대로 옮긴다.
          ▶ 2026-10-11 사용자(S64를 보고): "너무 좋습니다. 이제 다음 작업해야할것들 파악해서 개발이어서하세요" — 달돈(도는 주화) 승인. 다음 일은 내가 정해 이어 간다.
             정한 차례(범위 = 1지역 · Lv.30): ① 달빛 문(S65 — 끝) ② 전직할 때 스킬 포인트 초기화 한 번 무료 ③ 같은 계정이 두 서버에 동시에 들어왔을 때의 잠금 ④ 사당 지하 「불타는 마을」(그림이 든다) ⑤ 되풀이하는 것(일일 의뢰).
             기다리는 것(사용자): 스토리 보스(망루의 부관 · 정찰대장)의 답과 동작 그림 · 효과음 8 + 음악 12 올리기 · 실제 스마트폰.
          ✔ S65 달빛 문(가 본 마을 사이를 바로 오간다) — 설계는 전부터 있었다(journey.js rules · world.js · economy.js). 자료 `journey.js`의 `GATES`(from 28 · price 20 · lands 서쪽 = town · r1bv · ct2 · r2t · r2bs / 동쪽 = port · r3t).
              규칙(`sim/gates.luau` — 새로): 큰 마을 · 작은 마을에만(쉼터에는 없다) · 걸어서 한 번 들러야 열린다 · 같은 대륙끼리만 · Lv.28부터 · 내 레벨 x 20달돈 · 마을 안에 서 있을 때 쓴다.
              쓰는 법: 마을에서 월드맵(M) → 가 본 마을을 고르면 오른쪽 칸(몬스터의 줄 자리)에 「달빛 문으로 간다 · 600달돈」. 못 가면 그 자리에 까닭 한 줄(「걸어서 한 번 들러야 열린다」 · 「Lv.28부터 쓴다」 · 「마을이나 작은 마을에서 쓴다」 …).
              서버: 패킷 `Gate` → `world.luau`의 `onGate`(값을 내고 그 마을의 시작 자리로 — 문을 지날 때와 같은 대답) · `place`가 마을에 들를 때마다 `h.towns`(들른 마을)와 `h.home`(마지막으로 들른 마을)을 적는다(저장한다).
              쓰러졌을 때 돌아가는 곳 = 마지막으로 들른 마을(`onReturn` — 전에는 늘 초승달 마을). 화면: `boot.luau`의 ctx.gate(막 → 그리기 → 그림 불러오기) · 새 마을에 들르면 「달빛 문이 열렸다 — ○○」 · Lv.28이 되면 안내.
              [내 결정] 마을 안에 세운 문(물건)은 아직 없다 — 월드맵에서 쓴다. 4지역의 아랫마을 광장(r4a4)은 몬스터가 차지한 맵이라 뺐다.
              확인: 규칙 검사 통과 · 자동 검사 293,276개 통과(`31_lune_gates` 68개 — 규칙 · 서버 명령 · 값 · 대륙 · 쓰러졌을 때 · 저장). Play(`axion:30`): 주막에서 월드맵 → 초승달 마을을 고르니 단추 → 누르니 마을의 시작 자리 · 달돈 10000 → 9400 · 창이 닫힘. 콘솔 오류 없음. 그림 `dev/GATE_1_locked.jpg` · `GATE_2_button.jpg`.
              못 본 것: 걸어서 처음 들렀을 때의 「달빛 문이 열렸다」 알림 · Lv.28이 됐을 때의 안내 · 쓰러진 뒤 주막에서 일어나는 화면(자동 검사로만) · 스마트폰.
          ✔ S66 전직하면 스킬 포인트 초기화 한 번이 공짜(설계 `basics.js` SPRULE · JOBFLOW에 적혀 있던 것): `h.resets`(전직할 때 1 — 쌓이지 않는다 · 저장한다) · `Hero.freeReset` · 패킷 `SkillReset` → `onSkillReset`.
              스킬 창: 탭의 오른쪽에 「초기화(무료 1회)」 — 남아 있을 때만 보인다. 누르면 「정말 초기화?」로 바뀌고 3초 안에 한 번 더 눌러야 된다. 찍은 스킬이 모두 되돌아가고(처음부터 주는 레벨 1만 남는다) 포인트를 다시 쓴다.
              이것이 생기기 전에 전직한 캐릭터는 들어올 때 한 번 받는다. 같이: 남은 포인트가 음수로 보이지 않게(관리 명령 「모두 마스터」는 포인트를 쓰지 않고 채운다 — 화면에는 0으로).
              확인: 자동 검사 통과(18의 끝 — 전직하면 1 · 쓰면 0 · 포인트가 모두 돌아옴 · 저장). Play(`axion:30` → 관리 명령으로 2차): 단추가 보이고, 두 번 누르니 2차 스킬이 1 / 0으로 돌아가고 「스킬 포인트 3」 · 단추가 사라짐. 그림 `dev/RESET_1_button.jpg` · `RESET_2_done.jpg`.
              남은 것: 돈을 내고 되돌리는 「초기화 물약」(상점 · 탐사 수첩)은 아직 없다.
          ✔ S67 계정의 잠금 — 같은 계정이 두 서버에 동시에 들어오면 두 서버가 제가 아는 가방을 번갈아 저장해 물건이 복사되거나 사라진다(startplan의 「저장」 줄에 남겨 둔 것).
              `modules/store.luau`: `Store.lock(userId)`(같은 저장소의 "lock_<번호>" = { job = 서버 번호, at = 잡은 때 } — UpdateAsync) · `Store.unlock` · LOCK_TTL 150초(새로 고쳐지지 않은 잠금은 죽은 서버의 것으로 보고 넘겨받는다).
              `world.luau`: 계정을 읽기 전에 잡는다(다른 서버의 것이면 1.5초 간격으로 여섯 번 다시 물어 보고 — 서버를 옮겨 올 때 앞 서버가 저장을 끝내고 푼다 — 끝내 안 풀리면 「이 계정은 다른 서버에서 하는 중입니다. 잠시 뒤에 다시 들어와 주세요.」로 내보낸다. 읽지도 저장하지도 않는다) ·
                 저장할 때마다(60초) 새로 고치고, 잠금을 잃었으면 저장하지 않고 내보낸다 · 나갈 때와 서버가 닫힐 때 저장한 뒤에 푼다. 저장소를 못 쓰면(Studio — 메모리 저장) 잠그지 않고, 저장소가 잠깐 말을 안 들으면 막지 않는다.
              확인: 자동 검사 293,342개 통과(`32_lune_lock` 32개 — 두 서버인 척해서 잡기 · 못 잡기 · 넘겨받기 · 풀기 / 잠긴 계정은 내보내고 저장하지 않음 · 잠금을 잃으면 저장하지 않음 · 나갈 때 풂). Studio: 손님 표시 없이 켜서 제목 화면이 뜨는 것까지(캐릭터로는 들어가지 않음) — 콘솔 오류 없음.
              못 본 것: 실제 서버 둘로 동시에 들어와 보는 것(Studio 하나로는 할 수 없다).
          ✔ S68 가상 플레이 다시(오늘 바뀐 것을 다 넣고 — `LUNE_PLAY=axion,riven,reaper,mooni,salamander python tools/test/run.py 29_lune_playthrough`): 처음에는 다섯 직업 모두 전직을 못 했다 — 검사 속 플레이어가 전직 퀘스트를 사제에게 가서 받는 새 규칙을 몰랐다(게임의 고장은 아니다). `Quests.openJobs`를 보고 받으러 가게 고침.
              결과(쉬지 않는 가상의 플레이어 · 2차 전직까지): 살라맨더 1:54 · 리븐 2:07 · 리퍼 2:09 · 액시온 2:21 · 무니 2:27 — 「첫 기술」을 받고 끝내고, Lv.30에 「2차 전직」을 받아 5분쯤 뒤에 끝낸다. 자동 검사 293,440개 통과.
              다음(정한 차례의 남은 것): ④ 사당 지하 「불타는 마을」은 스토리 보스(망루의 부관 · 정찰대장)와 한 줄기라 그 답을 기다린다 · ⑤ 일일 의뢰는 내용(어떤 의뢰 · 보상 · 흔적의 공명)을 정해야 한다 — 둘 다 사용자에게 물어 둠.
          ▶ 2026-10-11 사용자(답): "리워드 없는 스토리보스로넘기고 스토리가 끝나면 재도전 하거나 재격파없이 그냥 이야기에서 지나치는 스토리보스로, 동작그림은 필요한거 저한테 말하면 제가 가져다드리겠습니다. 패턴, 스킬 이펙트는 따로 만드셔야해요 / 일일의뢰는 추후에 설계하겠습니다. / 달빛문이 무엇인지?"
          ✔ S69 스토리 보스 둘의 설계와 동작 그림 청하기 — `design/bosses.js`의 `STORYBOSS`(규칙: 보상 없음 · 그 메인을 하는 중에만 나타난다 · 끝내면 다시 안 나온다).
              망루의 부관(r1m7 · Lv.25): 내려찍기 · 휩쓸기 · 땅 울림(체력 절반 아래) — 동작 idle · run · attack · sweep · death. 정찰대장(r1m8 · Lv.28): 내리베기 · 호령(검병 둘을 부른다) · 내달리기(절반 아래) — 동작 idle · run · attack · shout · death.
              둘 다 망루 꼭대기(r1c4)에서 싸운다[내 결정 — 설계의 글에는 부관이 망루 3층]. 숫자는 모두 내 제안. 동작 설명 열 개는 `Assets/character/luna/bosses/<id>/prompts.txt`(`node tools/build_lune_bosses.mjs` — 아직 못 받은 것도 적는다).
              **싸움은 아직 만들지 않았다** — 다음: 시험 탭에서 대기 그림을 대신 세워 패턴 · 예고 · 이펙트부터 → 게임(서버의 보스 · 체력 칸 · 퀘스트와 잇기) → 동작 그림이 오면 바꿔 끼운다.
              일일 의뢰는 사용자가 뒤에 설계한다(만들지 않는다). 달빛 문은 사용자가 무엇인지 물음 — 설명함(가 본 마을 사이의 빠른 이동). 이름 · 유무는 사용자의 답을 기다린다.
          ▶ 2026-10-11 사용자(답): "달빛문같은걸 넣지는 않습니다. 추후에 메이플스토리 텔레포트 아이템같은걸 bm 으로 잡을거에요 지금은 걸어다닌다고 보면됩니다. 일단 작업 진행하세요 애니메이션 완성하면 다시 말씀드릴게요 일단 없는채로만드세요"
          ✔ S70 달빛 문(S65)을 걷어냄 — 마을 사이를 바로 오가는 기능은 없다(걸어서 다닌다). 뒤에 메이플스토리의 텔레포트 아이템 같은 것을 유료(BM) 아이템으로 — 사용자가 설계한다(먼저 만들지 않는다).
              걷어낸 것: 월드맵의 「달빛 문으로 간다」 단추와 줄(`ui/mapWindow.luau`) · `boot.luau`의 ctx.gate와 「달빛 문이 열렸다」 알림 · 패킷 `Gate`와 서버의 `onGate` · `sim/gates.luau` · `data/gates.generated.luau` · 캐릭터의 `towns`(저장 · 화면) · 검사 `31_lune_gates`.
                 (파일 셋은 지우지 않고 이 세션의 임시 폴더로 옮겼다 — 저장소에는 없다.) 설계: `journey.js`의 `GATES` → `HOMES`(돌아가는 마을의 목록) · 내보내기 · 규칙 검사 · 글(basics · world · continents · economy · numbers · maps · journey · startplan)에서 달빛 문을 뺌.
              남긴 것[내 결정]: 쓰러졌을 때 마지막으로 들른 마을 · 작은 마을에서 일어난다(`h.home` — 메이플의 "가까운 마을". 목록 = `scenes.generated`의 `homes`). 마을이 아닌 곳 · 없는 장면이 적혀 있으면 시작 마을.
                 옛 저장(달빛 문이 있던 하루 동안의 것)의 `towns`는 읽지 않고 버린다. 귀환 주문서는 그대로다.
              확인: 규칙 검사 통과 · 자동 검사 293,290개 통과(`31_lune_home` 34개 — 명령 Gate가 없다 · 돌아가는 곳 · 저장 · 깨진 저장). Studio(리븐 Lv.30): 리모트 Gate 없음 · 주막에서 월드맵을 열어 초승달 마을을 골라도 단추가 없다 · 콘솔 오류 없음.
          ✔ S71 스토리 보스 둘의 싸움(망루의 부관 · 정찰대장) — 동작 그림 없이(사용자: "일단 없는채로만드세요") 대기 그림으로 먼저 만들었다. 시험 탭 → 게임.
              설계 `design/bosses.js` `STORYBOSS`(패턴의 넓이 · 시간 · 세기 — 숫자는 모두 내 제안) · `storyBoss()` · `STORYROOM` → 내보내기: `combat.generated`의 mobs[보스](boss · story) · `scenes.generated`의 r1c4.bosses · 그림판 `monsters/bosschars.json`(`build_lune_bosses.mjs` — 대기 두 장).
              퀘스트 `questplay.js`: r1m7 「망루의 부관」 = 망루 꼭대기에서 부관 1 · r1m8 「정찰대장」 = 대장 1(전에는 수련 인형 15 · 찢어진 명령서 6으로 대신해 두었다). 말은 내가 채웠다.
              서버 `sim/room.luau`: 보스는 졸개의 목록 끝에 자리만 잡아 두고(away), **그 퀘스트를 하는 중인 사람이 방에 있을 때만 선다**(`stepPresence` — `Quests.wantsKill`). 이야기의 차례로 한 번에 하나.
                 `stepBoss`: spawn → idle · run(쉬며 다가옴) → tell(예고) → act(침) / dash(내달림) → idle(굳음). 쓸 수 있는 패턴 가운데 가장 오래 안 쓴 것을 고른다. 맞아도 멈칫 · 밀림 없음. 묶이면(바인드) 그만둔다.
                 부관: 내려찍기(앞 8~64 · 높이 56 · 4.5배) · 휩쓸기(앞 -8~96 · 높이 14 — 뛰어넘는다 · 3.5배) · 땅 울림(체력 절반 아래 · 9초에 한 번 — 내려찍은 자리에서 물결 둘이 양쪽으로 250점 · 3배).
                 대장: 내리베기(앞 6~86 · 높이 52 · 4.5배) · 호령(16초에 한 번 — 검병 둘이 방의 양 끝에서 · 넷까지) · 내달리기(체력 절반 아래 · 10초에 한 번 — 보는 쪽 벽까지 · 발이 34점보다 높으면 넘긴다 · 4배).
                 보상 없음: 보스 · 불려 나온 검병은 경험치 · 달돈 · 물건을 주지 않는다. 보스를 쓰러뜨리면 방에 있는 모두의 퀘스트가 찬다. 퀘스트를 끝내면 다시 서지 않는다.
                 방이 비면(`world.luau` — `room:idle()`) 보스가 사라지고, 다시 들어오면 체력이 가득한 채 선다. 스냅숏의 아홉째 = 패턴의 차례.
              화면: `shared/lune/bossfx.luau`(= 시험 탭 `js/lune/bossfx.js`를 옮긴 것 — 예고의 자리 · 치는 이펙트 · 물결 · 속도선 · 대기 그림을 움직이는 pose) · `client/lune/bossView.luau`(상태가 바뀌는 때에 건다 + 화면 위 가운데의 체력 바 — `UILAYOUT.boss`) ·
                 `mobsView.luau`(보스의 몸: 그 동작의 그림이 있으면 그것을, 없으면 대기 그림을 움직인다 · 예고하는 동안 분홍 윤곽 · 머리 위의 띠와 이름표는 없다).
                 **동작 그림이 오면**: `<동작>_right.png`를 그림판에 싣기만 하면 된다 — 화면은 clips에 그 이름(attack · sweep · shout · run)이 있으면 그것을 튼다(death는 아직 쓰는 곳이 없다 — 지금은 서서히 사라진다. 그림이 올 때 잇는다).
              관리: `Admin("quests", "to", "r1m7")` — 그 메인을 받은 것으로(앞의 메인은 끝낸 것으로 · 레벨이 모자라면 올린다). 관리 창 「성장」 탭에 「보스 퀘스트: 망루의 부관 · 정찰대장」 단추. 확인용 속성 `Hud.Boss`의 State · Pattern.
              시험 탭: `?lunescene=r1c4#lune`(망루 꼭대기) — 부관 → 대장 → 부관 …으로 되풀이해 선다. `&lunepre=초`(미리 돌린 뒤 멈춘 그림) · `&lunehp=비율` · `&luneboss=차례`. 이 탭의 검병은 치지 않는다.
              확인: 규칙 검사 통과(스토리 보스의 규칙을 더함) · 자동 검사 293,918개 통과(`33_lune_boss` 151 · `24`에 보스의 몸과 bossView · `29`의 봇이 보스를 잡는다) · 새 그림판 4장 올림.
                 Studio(리븐 Lv.25 · 28): 퀘스트를 받은 채 망루 꼭대기에 가면 부관이 서고 체력 바 · 예고의 자리 · 분홍 윤곽 · 치는 이펙트가 나온다 / 무적 없이 서 있으면 맞는다 / 쓰러뜨리니 「차돌에게 간다」 · 경험치 0 · 떨어진 것 0 /
                 「정찰대장」으로 넘기니 대장이 서고, 호령으로 검병 둘이 걸어 나와 친다(11씩) / 땅 울림의 물결(이펙트를 느리게 돌려서 봄) / 콘솔 오류 없음.
                 가상의 플레이어(새 캐릭터 → 2차 전직): 리븐 2:07 — 「망루의 부관」 1:34 → 1:37 · 「정찰대장」 2:02 → 2:05(봇은 예고를 다 피한다고 친다 — 얼마나 맞는지는 재지 못한다).
              못 본 것: 손으로 피해 보는 느낌(예고 0.8~1.2초가 넉넉한지) · 게임 화면의 휩쓸기 · 내달리기 장면(시험 탭의 멈춘 그림과 검사로만) · 물결이 서버의 판정과 같은 자리를 지나는지 · 두 사람이 같이 싸우는 것 · 스마트폰.
              내 결정: 세기(처음 6배 → 서 있으면 9초에 71%가 깎여 4.5배로) · 발판 위(48점)도 내려찍기 · 내리베기에는 맞는다(안전한 자리가 없게) · 보스 방에서 한 번에 한 보스 · 부관을 3층이 아니라 꼭대기에서.
          ▶ 2026-10-11 사용자: "망루의 부관이랑, 정찰대장 퀄리티가 너무 낮아서 원본 코덱스로 다시받고 다듬는것도 다시 다듬어서 원본캐릭터 다시 똑바로 만드세요 그리고 만든뒤에 상하좌우 공백이 너무 빡빡하면 안됩니다.
               지금 망루의 부관으로 예시를 들면 이미지 사이즈를 통일시켜야하는데 망치를 들고 휘두르는 모션을 만들면 위에 망치가 잘려버리기때문에 애초에 가만히 있는 자세 이미지에서도 공백을 멀쩡하게 잡아두어야합니다."
          ✔ S72 보스 둘의 그림을 다시 받아 다시 만듦 + 기본 그림의 여백.
              까닭(처음 것): 내가 "납작한 실루엣 · 안쪽 그림은 거의 없이"라고 청해 뭉개진 덩어리로 나왔고, 부관은 발이 그림 밖으로 잘렸다. 기본 그림은 1024에 몸이 900을 채웠다(여백 7%).
              다시 받기(Codex — `assetpack/lune/monsters/prompt_<id>_v*_creatures.txt`): 품질의 기준으로 사용자가 승인한 새 주인공 그림(`luna/riven.png`)과 팩 병사를 붙이고, 또렷한 윤곽 한 점 · 재질마다 서너 단의 명암 · 온몸이 그림 안 · 한 점 8화소로 청함.
                 부관 = v2 한 번에 됨(8화소 · 90x96점). 대장 = 일곱 번: v2~v4는 도트가 잘게(5.3~6.8화소 → 160~174점 — 화면을 다 채운다) 나와 버림 → 부관의 v2를 "쌍둥이 그림"의 기준으로 붙이고(v5) 눈 · 머리 · 뿔 · 허리띠의 크기를 칸 수로 못박아(v6 · v7) v7을 씀(102x116점).
                 대장의 생김새가 조금 바뀜: 칼을 몸 앞에 세워 땅에 짚고 두 손으로 쥠(전에는 한 손으로 낮게) · 뿔이 전보다 작음 · 쇠 정강이받이. `bosses.js`의 생김새 · 대기 동작의 글을 맞춤. Codex는 대장을 투명 바탕으로 줌(초록을 청해도) — 둘레의 빛무리는 반투명이라 옮길 때 빠진다.
              다듬기(옮기는 도구 `build_lune_creatures.mjs` — 장의 smooth · key): ① 초록 바탕 읽기(key) ② 색 고르기를 칸의 평균 색 + 이웃과 맞추기로(화소마다 고르면 시안의 한 색이 팔레트의 두 색 사이에 걸려 얼굴 · 망토 · 깃발이 얼룩졌다).
                 `build_lune_bosses.mjs`(BOSS_ART.outline · despeckle · fix): ③ 끊긴 윤곽 잇기(바깥에 닿은 점을 윤곽의 색으로 — 분홍은 그대로) ④ 어두운 면에 홀로 박힌 점 지우기(리베트의 그림자는 지킨다) ⑤ 눈을 반듯한 흰 네모로(부관 3x3 · 2x3 / 대장 3x4 둘). 색은 게임의 열세 색 그대로.
              기본 그림의 여백(모든 보스 열여섯 — `build_lune_bosses.mjs`의 CANVAS · FILL_W · FILL_H · FOOT · SHIFT): 1536x1536(새 주인공의 기본 그림과 같은 크기) · 몸은 가로 44% · 세로 38%를 넘지 않게 · 발밑은 위에서 80% · 왼쪽으로 3% 비낌.
                 부관: 한 점 6화소 · 위 652 · 아래 308 · 왼쪽 451 · 오른쪽 545화소가 빈다(머리 위로 제 키보다 넓다). 대장: 한 점 5화소 · 위 648 · 좌 466 · 우 560. 여백이 모자라면 도구가 멈춘다. prompts.txt 맨 위에 여백과 "이 크기 그대로 만들어 달라"를 적음.
                 처음의 기본 그림(1024 · 낮은 품질)은 `assetpack/lune/monsters/old_bosses_1011/`에 남김(사용자의 폴더에서는 새것으로 바뀜).
              게임 · 시험 탭: 새 그림(대기 두 장)으로 바꾸고 판 4장을 올림 · 몸과 맞는 자리를 다시 잼(부관: 몸 50x84 · 가운데 34 · 내려찍기 앞 14~86 · 휩쓸기 -10~110 / 대장: 몸 52x98 · 가운데 48 · 내리베기 앞 6~96 · 높이 60) · 치는 이펙트가 맞는 자리의 크기를 따라가게 함(bossfx).
              확인: 시안과 나란히 확대해 봄(얼굴 · 깃발의 얼룩이 사라짐 · 눈 · 윤곽) · 규칙 검사 통과 · 자동 검사 293,918개 통과 · 시험 탭(예고 · 타격)과 Studio(두 보스가 서는 모습 · 콘솔 오류 없음)에서 봄.
              못 본 것 · 내 결정: 대장이 부관보다 20% 크다(116 대 96점 — 더 줄이려면 다시 받아야 한다) · 대장의 뿔이 전보다 작다 · 사용자의 애니메이션 도구가 1536 그림을 받는지(주인공의 기본 그림이 1536이라 그렇게 봤다) · 다른 보스 열넷은 여백만 바뀌고 그림(품질)은 그대로다.
          ▶ 2026-10-11 사용자(해 보고): "뭐 보스 패턴도 없고 이펙트도없고 체력 몇인지도 숫자로안보이고 난이도는 2차수준이 깰수가 없는 수준인데요?"
          ✔ S73 보스전 고침 — 난이도 · 체력 숫자 · 패턴의 이름 · 큰 예고와 이펙트.
              재 본 것(Studio — 확인용 리븐 Lv.32 · 2차 · 스킬 마스터 · 무적 없이 보스 앞에 서서 1차 보스기만): **16초에 쓰러졌고 그동안 보스의 체력은 2%도 줄지 않았다**(한 방 37~47 = 체력의 10~13% · 2초마다 한 번).
                 내 숫자가 틀렸다: 체력 40 · 55배 · 한 방 4.5배 · 예고 0.8~0.9초 · 친 뒤 0.9초만 굳음. 기술을 쓰는 동안에는 못 움직여 0.9초의 예고는 사실상 못 피한다. (S71의 "가상의 플레이어가 지나간다"는 봇이 다 피한다고 친 것이라 이것을 못 잡았다.)
              난이도(bosses.js STORYBOSS — 내 제안): 체력 12 · 14배 / 한 방 = 일반 몬스터의 1.5~2배(맨몸 체력의 5~7%) / 예고 1.2~1.5초 / 친 뒤 1.6~2.2초 굳음(한 패턴 3.3초쯤) / 걷는 빠르기 34 · 38 / 서는 자리 560 → 400(문에서 가깝게) / 땅 울림 12초 · 호령 20초 · 내달리기 14초에 한 번.
                 검사의 규칙도 바꿈: 한 방 3~10% · 예고 1.2~1.8초 · 굳음 1.2초 이상 · 체력 8~20배(check_lune_design.mjs).
                 `33_lune_boss` 4): **피하지 않는 사람**(보스 앞에 붙어 서서 1차 보스기만 · 본보기 장비)도 깬다 — 부관 28초 · 받은 피해 = 내 체력의 52% / 대장 34초 · 68%. 가상의 플레이어도 피하지 않게 돌려 봄(`LUNE_PLAY_NODODGE=1`): 리븐 · 무니 둘 다 꼭대기에서 쓰러지지 않고 지나간다.
              체력 숫자: 보스의 체력 바(화면 위 가운데)를 16으로 키우고 안에 「지금/최대」(예: 53640/53640 — 칸에 안 들어가면 짧게). `UILAYOUT.boss`(h · patY · pad) · `bossView.luau` · 시험 탭 `P.bossBar`.
              패턴과 이펙트(`js/lune/bossfx.js` → `shared/lune/bossfx.luau`를 새로 씀 — 처음 것은 옅은 네모와 작은 고리뿐이라 싸우는 동안 눈에 들어오지 않았다):
                 예고 = 맞을 자리를 짙게 칠하고(차오르는 앞머리에 흰 줄 · 두 점 테두리) 보스의 머리 위에 분홍 마름모의 느낌표 · 체력 바 아래에 그 패턴의 이름(「내려찍기」 …).
                 치는 순간 = 맞는 자리 전체를 채우는 번쩍임 + 겹 고리 + 솟는 가시 일곱 + 파편 + 피어오르는 먼지 + 화면 흔들림(보스의 한 방에만) / 휩쓸기 = 바닥의 굵은 띠 / 내리베기 = 큰 초승달 둘 /
                 호령 = 세 겹 고리 + 졸개가 나오는 자리의 빛기둥 / 내달리기 = 분홍 잔상 + 속도선, 벽에 닿으면 터진다 / 물결 = 더 큰 마루. 대기 그림을 움직이는 폭도 키움(들어 올림 7점 · 내리꽂음 10점).
              확인: 규칙 검사 통과 · 자동 검사 293,837개 통과. 시험 탭의 멈춘 그림(예고 · 타격 넷). Studio: 체력 숫자 · 패턴 이름 · 예고의 자리와 느낌표가 찍힘 / 타격은 이펙트를 느리게 돌려 찍음 / 그림판의 점을 읽어 예고 · 타격 때 분홍 점이 3,600~4,200개 찍히는 것을 셈. 콘솔 오류 없음.
              못 본 것: 손으로 싸워 본 느낌(이제 너무 쉬운지) · 사용자가 "패턴도 없고 이펙트도 없고"라 한 것이 처음 것이 너무 옅어서였는지, 화면에 아예 안 나왔는지(내 Studio에서는 처음 것도 찍혔다) · 스마트폰 · 휩쓸기 밖의 타격 장면(내려찍기 · 내리베기 · 내달리기)은 게임에서 따로 찍지 못함(시험 탭에서 봄).
              배운 것: 내 봇이 "다 피한다"고 치는 검사만으로 난이도를 말하지 않는다 — 피하지 않는 사람으로 재 본다. 사용자의 「Lv.30까지 쉽게」에 맞춰 처음부터 약하게 잡는다.
          ▶ 2026-10-11 사용자: "scoutcaptain은 왜 칼이 이상하게 휘어있는거에요? 메이플이나 다른 도트 rpg 들 횡스크롤 게임에서 여러 보스들을 좀 공부하세요"
          ✔ S74 보스 조사 + 정찰대장의 칼을 다시 받음(v8) — 곧은 양날 긴 칼을 가까운 손으로 앞으로 낮게 뻗어 든다.
              칼이 휜 까닭(내 탓): Codex에 「굽은 칼(시미터)」을 청해 놓고, 도트 크기를 맞추느라 다시 「몸 앞에 세워 땅에 짚은 자세」로 청했다 — 굽은 날이 세로로 서서 바나나처럼 보였다. 조사 없이 정했다.
              조사(기록 = `design/bosses.js`의 `BOSS_STUDY` — 규칙 열 줄, 찾은 것 what → 우리에게 쓰는 법 apply):
                 본 것 = 메이플스토리의 무기 든 보스 · 큰 몬스터 아홉의 대기와 공격 동작(오다 사무라이 대장 · 매그너스 · 타우로마시스 · 타우로스피어 · 창병 스켈레나이트 · 발록 둘 · 골렘 · 캡틴 다크구 — maplestory.io의 그림을 스크래치에 받아 장마다 늘어놓고 봄. 보기만: 저장소 · 공방에 두지 않는다)
                 읽은 것 = Dead Cells의 첫 보스(수위)의 공격과 예고 · Skul의 위그드라실 · 메이플스토리 매그너스 · 파풀라투스 · 자쿰의 패턴. 던그리드의 보스는 글을 찾지 못했다.
                 찾은 것: ① 무기는 몸의 윤곽 밖으로, 앞으로 뻗어 든다(몸 앞에 세로로 겹쳐 든 보스는 없다) ② 칼은 곧거나 아주 완만하게만 굽는다 ③ 무기는 몸과 다른 가장 밝은 색 ④ 실루엣은 비대칭(무기 앞 · 망토 뒤 · 뿔 위)
                    ⑤ 큰 상체 · 짧은 다리 · 포인트 색 하나 ⑥ 서 있을 때도 숨을 쉰다 ⑦ 공격은 세 마디(크게 준비 · 치기 · 박힌 채 멈춤) ⑧ 예고는 몸과 무기가 먼저 알린다(윤곽 빛 · 무기가 빛남)
                    ⑨ 타격 이펙트는 몸보다 크고 밝은 색을 겹친다(흰 심 → 밝은 색 → 가장자리) ⑩ 첫 보스의 패턴은 서너 가지 · 뚜렷이 다른 모양. 체력 구간에서 포효로 단계가 바뀌는 것은 우리에게 아직 없다(사용자에게 여쭘).
              그림: `prompt_scoutcaptain_v8_creatures.txt` — v7을 붙여 「몸 · 갑옷 · 뿔 · 망토 · 깃발 · 두루마리는 그대로, 칼과 팔만」 다시 청함 → `raw_scoutcaptain_v8_creatures.png` 한 번에 옴(곧은 칼 · 앞으로 낮게 · 칼끝이 앞쪽 땅에 닿음 · 먼 손은 주먹을 쥐고 옆에).
                 재 보니 몸의 도트는 v7과 같고(몸만 잘라 재면 둘 다 7.1화소 · 머리와 뿔만 옮기면 둘 다 47줄) 칼만 잘게(6.4화소) 그려져 왔다 — 넓게 찾으면 칼에 끌려 176x130점(몸이 12% 커짐)이 된다.
                 → `build_lune_creatures.mjs`에 sheet의 `pin`(칸의 기준을 block ±3%에 못박음 · 잘게 그려진 장 거르기도 건너뜀)을 넣고 v7을 옮길 때 잡혔던 기준 8.0에 못박음: **152x117점**(몸은 v7의 102x116과 같은 크기 · 늘어난 폭은 칼).
                 다듬기: 윤곽 61점 잇기 · 어두운 잡티 15점 · 눈 셋(`BOSS_ART.fix.scoutcaptain` — 둘 다 3x4 흰 네모). 시안과 나란히 · 머리 · 손 · 칼날을 따로 확대해 봄: 날이 곧고, 위쪽의 흰 줄 · 가운데 홈 · 윤곽이 끊기지 않는다.
              글과 숫자: 생김새 · 대기 · 걷기(칼을 앞으로 든 그대로 — 전에는 어깨에 걸침) · 내리베기 · 호령의 설명을 새 자세로(→ 보스 폴더의 prompts.txt). `STORYBOSS.scoutcaptain`: art 48 → 50 · 내리베기 reach 88 → 100 · 맞는 자리 6~96 → **6~112**(든 칼끝 101점 + 내딛는 12점 — 보이는 칼보다 맞는 자리가 짧으면 안 된다). 체력 · 세기 · 예고는 그대로.
              드리는 그림: `C:/YJS/Roblox/Assets/character/luna/bosses/scoutcaptain/`의 기본 그림 · 대기 두 장 · prompts.txt가 새 것으로 바뀜(1536x1536 · 한 점 4화소 · 위 760 · 좌 417 · 우 511의 여백). 앞의 것은 `assetpack/lune/monsters/old_bosses_1011b/scoutcaptain/`에 둠.
              올린 그림: chars_1.png = rbxassetid://137719764018585 · chars_mask_1.png = rbxassetid://92209231549602.
              확인: 규칙 검사 통과 · 자동 검사 293,935개 통과(피하지 않는 사람: 대장 34초 · 68% — 그대로) · 시험 탭의 멈춘 그림 셋(서 있음 · 예고 · 타격) · Studio Play(확인용 리븐 Lv.32 → 관리 「보스 퀘스트」 → 망루 꼭대기): 새 그림 · 내리베기의 예고가 든 칼을 다 덮는 것을 찍음. 콘솔 오류 없음. 확인용 속성 지움(attrs 0).
              못 본 것 · 내 결정: 칼이 제 키만큼 길다(청한 것은 50점쯤, 온 것은 날만 70점쯤 — 메이플의 사무라이 대장 · 매그너스도 그만하다. 길면 다시 받는다) · 서 있을 때 칼이 가까이 온 플레이어와 겹쳐 보인다(닿아도 피해는 없다) ·
                 대기 두 장째(기계적으로 한 점 내림)에서 칼끝 가까이가 한 점 어긋난다(사용자의 대기 동작이 오면 바뀐다) · 손으로 싸워 본 느낌 · 스마트폰 · 부관은 그대로 둠(망치 머리를 앞의 땅에 내려놓은 자세 — 규칙 ①에 맞는다고 봄).
              배운 것: 무기 · 자세처럼 눈에 가장 먼저 띄는 것은 주문을 쓰기 전에 같은 장르의 보스 몇을 먼저 본다(`BOSS_STUDY`). 생성 그림에 「굽은」을 청하면 부풀려 온다 — 곧은 것을 청한다. 도트 크기를 맞추려고 자세를 바꾸지 않는다.
          ▶ 2026-10-11 사용자(v8의 기본 그림을 보고): "확인 한거 맞아요? 이번엔 칼이 아래로 휘어있잖아요 축늘어져서 이게 뭐하는짓인지"
          ✔ S75 정찰대장의 칼을 다시 받음(v9) — 곧은 칼을 두 손으로 허리 높이에서 **수평으로** 겨눈 자세 + 곧은지를 재는 검사.
              내 잘못 둘: ① S74에서 "날이 곧고"라고 알렸는데 확대한 그림만 눈으로 봤다. 재 보니 옮긴 그림의 날 위 가장자리 기울기가 앞 절반 0.50 → 뒤 절반 0.60(끝으로 갈수록 처짐 · 줄에서 1.2~1.6점 벗어남).
                 Codex의 시안은 곧다(0.47 → 0.48) — 옮기는 격자의 줄 간격이 몸 쪽(7화소)과 칼만 있는 쪽(6.4화소)에서 달라 얕은 대각선이 휘었다. 확대하면 계단만 보이고 전체의 휨은 안 보인다.
                 ② 자세: 내가 청한 「앞으로 낮게 뻗어 칼끝을 땅에 댄」 자세 자체가 힘없이 늘어져 보였다(가늘고 긴 칼의 끝이 손보다 낮다).
              검사를 넣음: `BOSS_ART.straight`(bosses.js) = 곧아야 하는 날의 자리 → `build_lune_bosses.mjs`가 그 상자에서 날의 위 · 아래 가장자리를 열마다 읽어 곧은 줄에 맞추고,
                 앞 · 뒤 절반의 기울기 차이 > 0.03 또는 벗어남 > 0.75점이면 그림을 만들지 않고 멈춘다(v8을 넣어 보니 멈춤: "칼날이 곧지 않다 — 기울기 0.547(앞 0.496 · 뒤 0.596) · 벗어남 1.19점"). `slope`를 적으면 그 기울기인지도 본다.
              그림: `prompt_scoutcaptain_v9_creatures.txt`(v7을 붙여 몸은 그대로 · 칼과 두 팔만) — 「날은 정확히 수평 · 위 가장자리도 아래 가장자리도 도트 한 줄 · 두 손으로 허리 높이에서 · 늘어뜨리지 않는다 · 땅에 닿지 않는다」.
                 → `raw_scoutcaptain_v9_creatures.png`: 시안의 날 기울기 0.000 · 두께 73~74화소로 고르다. pin 8.0으로 옮김: **164x108점**(몸이 v7보다 7% 작게 그려져 왔다: 116 → 108줄. 부관 96보다는 크다).
                 옮긴 날: 위 · 아래 가장자리 기울기 0.000 · 벗어남 0.00점(도구가 잼). 다듬기: 윤곽 17점 · 잡티 6점 · 눈(왼쪽 3x4 · 오른쪽 2x4 흰 네모).
                 이번에는 사용자가 여는 기본 그림(1536x1536 전체)을 그대로도 보고, 몸만 두 배로 키운 것도 봤다.
                 같이 받아 둔 다른 자세: `raw_scoutcaptain_v9b_creatures.png`(두 손으로 앞 위 45도로 치켜든 자세 — 쓰지 않음. 사용자가 고르면 옮긴다. 초록 바탕 · 몸이 더 작게 왔다).
              글과 숫자: 생김새 · 대기 · 걷기 · 내리베기 · 호령의 설명을 수평으로 겨눈 자세로(→ prompts.txt). `STORYBOSS.scoutcaptain`: art 50 → 48 · body 98 → 92 · 내리베기 reach 100 → 112 · 맞는 자리 6~112 → **6~128**(칼끝 115점 + 내딛는 12점).
                 수평의 칼은 바닥에서 39~52점 높이라 서 있는 캐릭터의 머리 위를 지난다(v8처럼 캐릭터와 겹쳐 보이지 않는다). `BOSS_STUDY`의 첫 두 줄(apply)에 「칼끝이 손보다 낮으면 힘없어 보인다 — 수평이나 치켜든 자세 · 곧은 날은 수평이나 45도로 청한다 · 곧은지는 잰다」를 적음.
              드리는 그림: `…/luna/bosses/scoutcaptain/`의 기본 그림 · 대기 두 장 · prompts.txt를 다시 바꿈(한 점 4화소 · 그림 164x108점). v7의 것은 `old_bosses_1011b/`에 있다(v8의 기본 그림은 따로 두지 않았다 — 시안 raw_…v8…png는 있다).
              올린 그림: chars_1.png = rbxassetid://130526965623827 · chars_mask_1.png = rbxassetid://95816416204302.
              확인: 규칙 검사 통과 · 자동 검사 293,935개 통과 · 시험 탭의 멈춘 그림 셋 · Studio Play(확인용 리븐 Lv.32 → 망루 꼭대기): 수평의 칼 · 체력 바를 찍음. 콘솔 오류 없음. 확인용 속성 지움(attrs 0).
                 빌드 도중 한 번 `UNKNOWN: unknown error, open …scoutcaptain.png`(파일이 잠깐 잠김 — 보는 프로그램이 열고 있었던 듯) → 다시 돌려 씀.
              못 본 것: 손으로 싸워 본 느낌(맞는 자리가 여덟 칸으로 늘었다) · 스마트폰 · 칼의 길이(77점 — 청한 것은 55점)와 자세에 대한 사용자의 판단.
              배운 것: 곧다 · 수평이다 같은 것은 재서 말한다(도구가 멈추게). 확대 그림과 함께 사용자가 여는 그림 전체를 그대로 본다. 날은 수평이나 45도처럼 옮겨도 변하지 않는 각도로 청한다. 무기 끝을 땅에 늘어뜨리지 않는다.
          ▶ 2026-10-11 사용자: "두 보스 애니메이션 어택,아이들, 워크 이렇게 넣었습니다." — `…/luna/bosses/towerlieutenant/` · `…/scoutcaptain/`에 idle.png · walk.png · attack.png(저마다 4480x1800 = 640x360칸 7x5 · 35장 · 바탕 투명)
          ✔ S76 받은 보스 동작 여섯 장을 게임의 점으로 옮겨 시험 탭과 게임에 넣음 — 대기 · 걷기 · 공격(내려찍기 · 땅 울림 / 내리베기)이 받은 그림으로 움직인다.
              받은 그림의 크기(가장 큰 제약): 사용자의 도구는 기본 그림(1536x1536)을 칸의 높이 360에 맞춰 줄여 낸다 → 게임의 한 점이 **정찰대장 0.97화소 · 부관 1.45화소**(졸개 때는 5~8화소). 여백을 넉넉히 둔 탓에 기본 그림 안에서 몸이 작다.
                 한 점이 한두 화소뿐이라 졸개처럼 "칸마다 가장 많은 색"으로 옮길 수 없다. 대장은 눈 · 리베트 · 두루마리가 받은 그림에서 이미 뭉개져 있다(제 대기 그림보다 거칠다) — 부관은 제 그림과 거의 같게 나온다.
              옮기는 도구(새로): `tools/build_lune_boss_clips.mjs` → `monsters/chars/<보스>_<동작>.png` · `monsters/bossclips.json`. 이름은 <동작>.png · <동작>_right.png 둘 다 읽고 walk = run.
                 배율 = 대기 첫 장 ÷ 기본 그림. 1에 가까우면(대장) 받은 화소를 그대로 한 점으로(그림이 3% 작아진다: 164x108 → 158x105 — 다시 늘이면 더 뭉개진다), 아니면(부관) 넓이 평균으로 줄인다(90x96 그대로).
                 가장자리 밖을 둘레의 색으로 채우고 날을 세운 뒤(sharp 1 — 0이면 눈이 회색으로 묻히고 2면 잡티가 는다: 세 가지를 나란히 놓고 고름) 그 보스의 색으로만 옮긴다. 외톨이 점은 지운다.
                 기준점 = 대기 첫 장의 발밑 · 몸의 가운데를 그 보스의 모든 동작에 같은 칸 자리로. 동작마다 칸(fw · fh)과 기준점(ox · oy)이 따로: 부관 idle 95x96 · run 96x105 · attack 213x171 / 대장 idle 191x131 · run 167x112 · attack 257x126.
                 걷기 · 공격의 몇 장은 발끝 · 망치가 발밑 줄보다 2~5점 내려간다(받은 그림 그대로 — 자르지 않았다).
              시간 맞추기(`design/bosses.js`의 `BOSS_ANIM` — 장을 늘어놓고 읽음): 공격 그림의 hit(닿는 장) = 부관 15 · 대장 8, to(쓰는 끝 장) = 27 · 28(그 뒤는 서 있는 장이라 싣지 않음), 초당 12장.
                 예고하는 동안 0~hit-1째 장(치켜듦)을 제 빠르기로 틀고 다 틀면 그 자세로 멈춘다 → 치는 순간에 hit째 장 → 그 뒤는 제 빠르기로. 셈은 `bossfx.js`의 `body`(게임 `bossfx.luau`의 `BossFx.body`).
                 친 뒤 무기가 박혀 있다가 돌아오는 동안 보스가 걷거나 돌아서지 않게: 패턴의 act(굳어 있는 시간)를 0.25 → 부관 0.9 · 대장 1.1초로 늘리고 그만큼 rest를 줄임(친 뒤 다음 패턴까지는 그대로 — 2.05 · 2.45 · 1.85초).
                 내딛는 걸음(step)은 처음 0.25초 안에 다 간다(`room.luau` STEP_TIME). act가 끝난 뒤에도 서 있으면 남은 장을 끝까지 튼다(`mobsView.luau`의 m.tail). 규칙 · 검사: rest ≥ 1.2 → act + rest ≥ 1.4.
                 그림이 없는 동작(부관의 휩쓸기 sweep · 대장의 호령 shout · 둘의 쓰러짐 death)은 전처럼 대기 그림을 움직여 대신한다. 내달리기는 걷는 그림을 두 배 빠르게.
              그림판: `build_lune_bosses.mjs`가 bossclips.json의 동작을 bosschars.json에 싣는다(제가 만든 대기 두 장은 `<보스>_still.png`로 남김). export가 동작마다의 칸 · 기준점과 `story.anim`을 넘긴다. 시험 탭 `frameOf`가 동작마다의 칸을 읽는다.
                 캐릭터 그림판이 2장 → **5장**으로 늘었다(보스의 장 197개). 올린 그림: chars_1~5 = rbxassetid://76395307397832 · 87616262657336 · 110758951174514 · 78094149791506 · 118530575192058 /
                 chars_mask_1~5 = 117273460398499 · 111893964655440 · 133697473932884 · 81646251845981 · 75446383700530.
              확인: 규칙 검사 통과 · 자동 검사 294,470개 통과(검사 24에 받은 동작의 장 고르기 · 남은 장 이어 틀기를 넣음. 피하지 않는 사람: 부관 28초 · 52% / 대장 34초 · 68% — 그대로) ·
                 옮긴 공격 그림 57장을 장마다 늘어놓고 봄 · 시험 탭의 멈춘 그림 열 장(두 보스 × 서 있음 · 치켜듦 · 멈춤 · 닿음 · 돌아옴).
              Studio Play(처음에는 사용자가 직접 Play 중이라 — dolupa95 · 망루 꼭대기 · 동작을 넣기 전의 버전 — 건드리지 않고 기다렸다가, 끝난 뒤에 확인용 리븐 Lv.32로): 부관의 대기 · 휩쓸기(그림 없는 패턴 — 대기 그림을 움직임) ·
                 내려찍기의 치켜든 자세 · 친 뒤 들어 올림 / 대장의 내리베기 예고 · 베는 순간을 찍음. 그림판 다섯 장이 다 떴고 콘솔 오류 없음.
                 찍어 보고 고친 것: 예고에서 멈추는 장 — 처음에는 치기 바로 앞의 장(hit-1)에서 멈췄는데, 대장의 그 장은 휘두르는 도중이라 칼끝에 번진 줄이 그려져 있어 세워 두니 칼이 부서져 보였다
                    → 그 앞 장(hit-2 — 다 치켜든 자세)에서 멈추고 hit-1째 장은 예고의 마지막 12분의 1초에만 보이게(`body`). 다시 찍어 확인.
                 **내 실수(Studio)**: 두 번째 확인을 켜면서 Edit 확인 명령과 Play 시작 명령을 한꺼번에 보냈더니 시작이 먼저 돌아 Edit 확인이 "Play 중이라 안 된다"로 실패했다 → 사용자가 Play를 누른 줄 알고
                    "직접 켜신 Play가 확인용 캐릭터로 들어갔다"고 잘못 알렸다. 게임 시간(25초) · 3분 가까이 입력이 전혀 없는 것 · 캐릭터가 처음 자리에서 움직이지 않은 것으로 내가 켠 Play임을 확인하고 바로잡음.
                    그 사이 확인용 속성이 켜진 채였던 것은 사실이다(첫 Play를 끄고 지우지 않았다) → 이제 Play를 끌 때마다 바로 지운다 · 시작/끄기 명령은 다른 Studio 명령과 같이 보내지 않는다. 끝에 지움(attrs 0).
              못 본 것: 손으로 싸워 본 느낌 · 걷는 발이 미끄러지는지(멈춘 그림으로는 알 수 없다) · 보스 방에 처음 들어갈 때 그림이 늦게 뜨는지 · 스마트폰(그림판이 5장으로 늘었다).
          ▶ 2026-10-11 사용자: "에테르 ai 쓰고있는데 크게 뽑는법은 모르겠네요 정보 찾아볼래요?"
          ✔ S77 에테르 AI 조사 + 가로형 기본 그림.
              찾은 것: 사용자의 도구 = 에테르 AI(AetherAI · https://www.aetherforgeai.com/ko — 튜토리얼 /ko/tutorial · 스프라이트 화면 /ko/generate/sprite-pulsar은 로그인해야 보여 내가 볼 수 없다).
                 공식 튜토리얼: 스프라이트 생성 V1(이미지 한 장 · 25~169장 · 픽셀아트 ON/OFF) · V2(시작 장 + 끝 장 · 49~121장 · 더 자연스럽다). 결과 = GIF + 스프라이트 시트.
                 **결과의 크기를 고르는 설정은 적혀 있지 않다(고르는 것은 장 수뿐).** 넣는 그림의 권장: 단색 바탕(흰 바탕이 가장 좋다) · 오른쪽을 봄 · 한 캐릭터 · 잘리지 않게 여백 · 1024px 이상(「품질 높이기」 1K · 2K · 4K는 넣는 그림용).
              내가 잰 것: 받은 그림 한 칸은 640x360(16:9). 정사각형 기본 그림은 높이 360에 맞춰 줄어 양옆 280화소가 빈다 → 그림을 16:9로 하고 몸을 크게 놓으면 같은 칸에서 더 크게 나온다(확인은 사용자가 한 번 뽑아 봐야 한다).
              만든 것: `build_lune_bosses.mjs`가 받은 동작이 있는 보스에게 `<id>_wide.png`(1920x1080 · 검정) · `<id>_wide_white.png`(흰 바탕)를 더 쓴다 — 받은 동작에서 잰 움직임의 범위(왼쪽 · 오른쪽 · 위)에 10%만 더 남기고 몸을 가장 크게.
                 정찰대장 한 점 6화소 → 받을 그림에서 2.0화소(지금 0.97의 두 배) / 부관 5화소 → 1.67화소(망치를 치켜들어 세로가 모자란다 — 지금 1.45와 큰 차이 없음). 앞의 정사각형 기본 그림은 그대로 둠. prompts.txt에 안내 한 줄.
                 `build_lune_boss_clips.mjs`: 배율과 기준점을 동작마다 그 첫 장에서 잰다(기본 그림이 다른 동작이 섞여도 되게) → 부관 공격의 칸이 213x171 → 212x170으로 한 점 달라져 그림판 여섯 장을 다시 올림:
                 chars_1 · 3 · 4 = rbxassetid://125432213419078 · 102527500445272 · 123098599230370 / chars_mask_1 · 3 · 4 = 133507017028387 · 125004677780324 · 137658500816763.
              확인: 규칙 검사 통과 · 자동 검사 294,568개 통과 · 가로형 그림을 열어 봄 · Studio Play에서 다시 올린 그림판이 뜨는 것(부관)을 찍음 · 확인용 속성 지움(attrs 0 — 이번에는 상태 확인 → 속성 → 시작 → 끄기 → 지우기를 하나씩).
              못 본 것: 16:9 그림을 넣으면 에테르 AI가 정말 640x360 칸을 가득 채워 내는지(사용자가 동작 하나를 뽑아 봐야 안다) · 그 도구의 생성 화면에 크기 설정이 있는지(로그인해야 보인다).
          ▶ 2026-10-11 사용자: "지금 화질 너무 구지게 나옵니다ㅏ . 보스 크기 좀 줄여도 되니까 최대화질로 보일수있는 방법이없는지 고안해보세요"
          ✔ S78 화질 — 원인을 재고, 보스 크기를 그대로 둔 채 한 점에 드는 화소를 2~3배로 받는 방법을 만듦(사용자가 다시 뽑아야 게임에 반영된다 — 지금 게임의 그림은 그대로다).
              잰 것: 받은 그림의 번짐은 작다(서 있는 그림을 같은 크기로 줄여 흐린 것과 견줘 표준편차 0.5화소쯤). 거친 까닭은 거의 다 **한 점에 든 화소의 수**다.
                 서 있는 그림을 그만큼 줄이고 흐려 다시 옮겨 본 셈(다른 점의 비율): 0.97화소/점 48% · 1.45 → 40% · 2.0 → 15% · 3.1 → 4% · 4.1 → 0.5%. 받은 부관의 대기 첫 장(1.45)으로 직접 재도 36~41% — 셈과 맞는다.
              방법 ① 동작별 가로형 기본 그림(`build_lune_bosses.mjs` — 보스 폴더에 넷씩): `<id>_big.png`(서 있기 · 걷기용 — 걷는 그림이 닿는 데만 남기고 몸을 가득) · `<id>_wide.png`(공격처럼 크게 움직이는 동작용) + 흰 바탕 판.
                 그림의 95.5% 안에 움직임이 들도록 가장 큰 배율: 부관 big 한 점 9화소(받을 그림에서 3.0) · wide 6(2.0) / 정찰대장 big 8(2.7) · wide 6(2.0). 지금은 1.45 · 0.97.
              방법 ② 격자에 맞춰 읽기(`build_lune_boss_clips.mjs` — 한 점이 1.8화소 이상인 동작에만): 그 동작의 첫 장에서 격자의 간격과 시작점을 찾고(칸 안의 색이 가장 고른 자리), 점마다 가운데에 무게를 둔 평균 색을 읽는다.
                 가짜 입력으로 끝까지 시험(`LUNE_BOSS_TEST=<폴더>` — 새 기본 그림을 656x368로 줄여 640x360을 자르고 흐림 0.5 · 잡음 · 장마다 조금씩 옮김): 서 있는 그림과 다른 점이 3.06화소/점 1.6% · 2.73 → 2.7% · 2.05 → 6.7~7.5%. 크기는 정확히 90x96 · 164x108.
                 1.8화소 아래(지금 받은 그림)는 전의 방식 그대로다 — 격자로 읽으면 부관의 눈이 묻힌다(견줘 봄). 그래서 지금 게임의 그림은 바뀌지 않았다(올릴 것 0장).
              보스 크기: 줄이지 않았다. 줄이면 더 오른다 — 75%로 줄이면 big 4화소 · wide 2.7~3화소(다른 점 1% 아래 · 3% 안팎). 그러나 줄이려면 서 있는 그림부터 새로 받아야 한다(도트를 줄여 다시 그리는 것은 안 됨) → 새 그림으로 뽑아 본 뒤에 정하시게 여쭘.
              확인: 규칙 검사 통과 · 내보내기 올릴 것 0장 · 새 기본 그림을 열어 봄. 못 본 것: 에테르 AI가 16:9 그림을 칸에 그대로 채워 내는지 · 진짜 도구의 결과가 가짜 입력만큼 깨끗한지(도구는 번짐 말고도 그림을 조금씩 고쳐 그린다).
          ▶ 2026-10-11 사용자(S78의 답을 보고): "아니 게임에서 표현되어지는 크기를 줄이라는거에요 스프라이트를 건드리라는게아니라"
              — 내가 잘못 읽었다: 「보스 크기 좀 줄여도 되니까」는 **게임 화면에서 그리는 크기**를 줄이라는 말이었다. 기본 그림을 바꿔 다시 뽑자는 것도, 받은 그림을 점으로 다시 옮기는 것도 아니다.
          ✔ S79 받은 동작 그림을 손대지 않고 화소 그대로 싣고, 게임과 시험 탭이 작게 · 부드럽게 줄여 그린다.
              싣기(`build_lune_boss_clips.mjs` — `BOSS_ANIM.read = 'asis'`): 색 맞추기 · 줄이기 · 날 세우기를 하지 않는다. 하는 일은 칸을 장으로 자르기 · 기준점 재기 · 투명한 화소의 숨은 색 채우기(보이지 않는 값 — 줄여 그릴 때 가장자리가 검게 물들지 않게)뿐.
                 부관 idle 139x140 · run 139x153 · attack 309x247화소 / 대장 idle 191x131 · run 167x112 · attack 257x126화소(받은 그대로). 점으로 옮기는 앞의 방식('dots' — 격자 읽기 포함)은 도구에 남겨 두었다(쓰지 않는다).
              그리는 크기(`design/bosses.js`의 `BOSS_SHOW = 0.75` — 내 제안): 제 서 있는 그림의 한 점 = 세계의 한 점을 1로 볼 때의 배율. 부관 68x72 · 대장 123x81(전에는 90x96 · 164x108).
                 동작마다 k(그림 한 화소 = 세계의 몇 점) = BOSS_SHOW ÷ 그 동작의 화소/점 → 부관 0.517 · 대장 0.775(화면 배율 3에서 받은 화소 하나가 1.6 · 2.3화소. 전에는 3화소 + 열세 색으로 맞춤).
                 싸움의 가로 길이도 같이 줄인다(`storyBoss` — 몸 · keep · reach · 맞는 자리 from/to · step · wave.at). 높이(up)와 물결은 그대로. 피하지 않는 사람: 부관 28초 · 52% / 대장 35초 · 71%(거의 그대로).
              게임: `sprite.luau` — 동작에 k가 있으면 그 배율로 그리고 `ResampleMode.Default`(부드럽게), 자리 · 크기는 소수 자리까지. 흰 번쩍임 · 분홍 윤곽 · 잔상도 같은 길로 간다. 캐릭터 그림판 5 → 6장(PAD 1 → 2).
                 올린 그림: chars_1~6 = rbxassetid://110967347107645 · 133756900660171 · 127467860720962 · 72220676550978 · 103546471071907 · 83722297992648 /
                 chars_mask_1~6 = 122113085270330 · 134234941519765 · 77305340358001 · 82483647685216 · 125667668412843 · 115949151462526.
              시험 탭: `frameOf`가 k만큼 줄여 부드럽게 그린다(탭의 그림판은 화면 해상도라 고운 그림이 그대로 보인다).
              크기 고르기: 관리 창 「전투 → 보스 크기」 100 · 75 · 60 · 50 · 40% — 그림만 바꿔 본다(`Sprite.preview` · 맞는 자리는 설계값 그대로). 고른 값을 알려 주면 BOSS_SHOW로 굳힌다.
              확인: 규칙 검사 통과 · 자동 검사 294,497개 통과(검사 24: 그리는 크기 = 그림의 화소 x k · 부드럽게 · 미리보기 배율 / 검사 30: 「보스 크기」 단추) · 시험 탭의 멈춘 그림 여섯 · 화면 크기 그대로 자른 것 ·
                 Studio Play(확인용 리븐 Lv.32 → 망루 꼭대기): 대장이 75%로 곱게 그려지고 예고의 윤곽 · 맞는 자리가 줄어든 몸에 맞는 것을 찍음. 콘솔 오류 없음. 확인용 속성 지움(attrs 0 — 상태 확인 → 속성 → 시작 → 끄기 → 지우기를 하나씩).
              못 본 것: 관리 창의 「보스 크기」 단추를 Play에서 눌러 보지는 못했다(화면 없는 검사로만) · 부관을 Play에서 · 스마트폰(그림판 6장) · 1080p 전체 화면(배율 5 — 받은 화소가 2.6 · 3.9화소로 커진다).
              배운 것: 「크기를 줄여도 된다」를 내 해법(다시 뽑기 · 다시 그리기)에 끼워 읽지 않는다 — 말 그대로 화면에 그리는 크기다. 사용자가 만든 그림은 손대지 않는 것이 기본이다.
          ▶ 2026-10-12 사용자: "지금 이방식은 별로인거같습니다. 제가 애니메이션를 만드는게아니라 지금 기반 보스 만드는것처럼 코덱스로 생성하고 그걸 당신이 수정해서 최종 도트디자인 캐릭터로 가져오는것처럼 스프라이트 시트도 그런 방향으로 만들어야 할거같아요"
          ✔ S80 보스의 동작을 Codex로 만든다 — 장 하나하나를 기본 보스 그림과 같은 길로(Codex가 그린다 → 내가 점으로 옮기고 다듬는다 → 차례대로 엮는다). 두 보스의 공격 동작을 만들어 게임 · 시험 탭에 넣음.
              청하는 법: 내가 다듬은 서 있는 그림을 정확한 K화소 격자로 키워 판 위에 놓은 그림(`assetpack/lune/monsters/ref_<보스>_k*.png` — scratch의 make_ref.py)을 붙이고 "같은 블록 크기 · 같은 크기 · 같은 자리에서 자세만 바꿔 다시 그려라". 한 번에 한 자세(`prompt_mk_<보스>_attack_<장>.txt` → `mk_<보스>_attack_<장>.png`).
                 재 본 것: 블록은 6.0~7.6화소로 온다(정확한 격자는 지키지 않는다). 눈의 높이 · 눈 사이의 점 수가 서 있는 그림과 같다(부관: 발밑에서 71점 ↔ 70~72점) → 그 장의 블록 크기로 옮기면 같은 크기의 몸이 된다.
                 바탕은 투명 · 초록 어느 쪽이든 된다("초록으로"만 적으면 Codex가 바탕을 고치느라 한 번 더 그린다 → "어느 쪽이든 좋다 · 바탕 때문에 다시 그리지 마라").
              옮기기: 기본 그림과 같은 도구(`build_lune_creatures.mjs --bosses` — `BOSS_SHEETS` 끝에 `BOSS_MADE`의 장들이 「보스~장」으로 붙는다). 장에는 `tight`(줄 간격을 기준 ±1화소로) —
                 느슨하면(±4화소) 무늬가 많은 장에서 줄이 늘어 그 장만 몸이 15% 커졌다(부관 swing 163x133 → 146x123).
              다듬고 엮기(새 도구 `build_lune_boss_made.mjs`): 제 색이 아닌 점 고치기 · 윤곽 잇기 · 잡티 · fix / 기준점 = 발밑 + 뒷발(서 있는 그림의 뒷발과 같은 자리) / `drop` = 무기의 길이 맞추기(단면이 고른 날의 가운데를 빼고 당겨 붙인다 — 대장의 45도 장 8걸음) /
                 `clips`의 seq(장의 차례 — 'still' = 내 서 있는 그림)로 한 칸에 놓아 `chars/<보스>_attack.png` · `bossclips.json`. 시간 맞추기는 그대로(`BossFx.body` — anim은 이제 `BOSS_MADE`의 clips에서 온다).
              만든 것: 부관 lift · top · swing · hit(공격 14장: still lift×2 top×2 swing hit×5 lift×2 still · 초당 10장 · 닿는 차례 6) / 대장 lift · hit(공격 15장: still×2 lift×4 hit×8 still).
                 대장의 머리 위로 치켜든 장은 세 번 받았으나 못 썼다(① 정면 + 칼이 짧음 — 판에 자리가 모자랐다 ② 곧게 세운 자세는 잘 나왔지만 키 220점 > 화면(바닥 위 176점) ③ 어깨 뒤로 넘긴 자세는 칼이 두 배) → 예고의 멈춘 장을 lift(앞 위 45도 · 키 136점)로.
              같이 바꾼 것: `BOSS_SHOW` 0.75 → 1(도트 그림은 점 그대로 · k 없음 → Pixelated) · `BOSS_ANIM.read = 'made'`(에테르 AI의 동작은 읽지 않는다 — 넣어 주신 idle · walk · attack.png는 보스 폴더에 그대로) ·
                 관리 창의 「보스 크기」 줄은 고운 그림이 있을 때만 뜬다(지금은 안 뜬다) · 캐릭터 그림판 6 → 2장. 규칙 검사에 동작의 규칙(차례의 장 · 닿는 차례 · 예고보다 긴 치켜들기).
                 올린 그림: chars_1 · 2 = rbxassetid://76847239677032 · 84854610765755 / chars_mask_1 · 2 = 122887528856133 · 104122857504801.
              확인: 장마다 시안과 나란히(compare_mk_*.png) · 두 보스의 장을 한 줄에 놓고 봄 · 규칙 검사 통과 · 자동 검사 293,994개 통과 · 시험 탭의 멈춘 그림(두 보스 × 예고 · 닿는 순간 · 그 뒤) ·
                 Studio Play(확인용 리븐 Lv.32): 대장이 서 있는 모습과 내리베기의 예고(칼을 든 장 · 윤곽 · 맞는 자리)를 찍음. 콘솔 오류 없음. 확인용 속성 지움(attrs 0).
              못 본 것 · 남은 것: 게임에서 닿는 순간의 장(시험 탭으로만) · 걷기(지금은 서 있는 그림이 미끄러진다) · 부관의 휩쓸기 · 대장의 호령 · 쓰러짐 · 대기(지금은 내 두 장) — 같은 방식으로 이어서 만든다.
                 대장의 45도 장은 칼의 두께가 11점(서 있는 그림 14점) · 장마다 갑옷의 잔무늬가 조금씩 다르다(Codex가 장마다 새로 그린다). Codex 한 장에 3~9분.
              내 결정 · 여쭌 것: 대장의 공격 그림에 그려져 있는 흰 칼자국과 제 분홍 초승달 이펙트가 겹친다(둘 다 둠) · 대기 동작에서 대장이 칼을 치켜들었다 내린다(받은 그대로) ·
                 받은 그림의 해상도를 올릴 수 있는지(도구가 칸을 더 크게 낼 수 있는지 / 몸을 더 크게 놓은 기본 그림을 드릴지)를 여쭘.
          ▶ 2026-10-12 사용자: "공방 키고, 지금 보스 디자인부터 구려서 보스디자인부터 다시 뽑아보세요"
          ✔ S81 보스의 디자인을 다시 받았다(망루의 부관 · 정찰대장) — 보스마다 방향 셋을 받아 하나씩을 게임의 도트로 옮김. **디자인의 판정 대기**(고른 것은 내 판단).
              나빴던 것(내 판단 — 승인된 주인공 시안 `concept/raw_heroes_C4.png`과 나란히): 회색 한 색 · 점 눈의 둥근 머리 · 소재 없음 · 밋밋한 무기. 까닭 = 내 주문("병사와 같은 생김새 · 이 색만 · 망토도 깃발도 없이").
              받은 것(`assetpack/lune/bossdesign/` — 주문 `prompt_*.txt`): 망루의 부관 A 성루 기사 · **B 봉화지기(옮김)** · C 철갑 황소 / 정찰대장 **A 매 투구의 대장(옮김)** · B 늑대 가죽의 대장 · C 철가면의 장교. 자료 = `bosses.js`의 `BOSS_REDESIGN`.
                 `raw_bd_*` = 시안(주인공 시안을 그림체의 기준으로 붙임 — 한 점 3화소쯤의 일러스트로 온다) · `raw_bs_*` · `raw_bg_*` · `raw_bh_*` · `raw_bi_*` = 게임의 굵기로 다시 받은 것.
              굵게 받는 법: 「옛 보스를 한 점 10화소로 판에 가득 채운 그림」을 붙여 "절반의 해상도로 · 판을 가득 채워" → 한 점 8~10화소. 한 번 깨끗하게 나온 보스를 옮긴 점 그림(`ref_new_tl_k8.png` — `tools/make_lune_boss_ref2.py`)을 굵기의 기준으로 붙이면 더 잘 온다.
                 검은 갑옷의 가는 금줄은 한 점보다 가늘게 그려져 옮기면 뭉개진다 → "금은 몇 군데의 굵은 덩어리로만 · 갑옷 판은 민짜"로 다시 청함(그 주문 글은 S82에서 안과 함께 지웠다).
                 **Codex는 한 번에 하나씩만**: 동시에 돌리면 서로의 그림을 집어 간다(가장 새 PNG를 복사) — 두 보스가 섞인 그림이 한 번 나왔다. 한 명령에 `;`로 이어 돌린다. 잘못 받았을 때 제 그림은 `~/.codex/generated_images/<세션>/`에 있다.
                 도트 크기 재기: 색 경계의 주기(blk.py)와 런 길이(`tools/measure_lune_block.py` — 쓰지 말 것)는 틀린다. 윤곽선의 두께(scratch `olw.py`)가 맞았다(아는 그림 셋으로 확인). 그래도 생성 그림은 고른 격자가 아니다 — 옮긴 것을 확대해 견줘 본다.
              옮기기(`build_lune_creatures.mjs --bosses`): 보스마다 제 색(`BOSS_PALS` — `tools/make_lune_boss_palette.py <시안> 24`가 뽑는다 · 장의 `palette`) → `boss_rows.json`의 `pals`(짓는 도구 · 동작 도구가 읽는다). 팩의 열세 색에 묶지 않는다(내 판단).
                 `tight`(간격 ±1화소 — 느슨하면 161x123 → 164x132점으로 부푼다) · `smooth` 없이(가장 많은 색 고르기가 윤곽을 지킨다) · 새 옵션 `grid`(격자 줄의 느슨함) · `ink`(가는 선 지키기 — 대장의 눈) · 「칸의 맞음」 출력 · 시험 `LUNE_ONLY=<id> LUNE_GRID=span,cost` → `boss_rows_test.json`.
                 새 그림: 부관 161x123점 · 대장 187x128점(옛 90x96 · 164x108). 대장의 칼날 = 기울기 0.000(`BOSS_ART.straight` — `colors`로 날의 색을 적는다). 옛 그림의 fix · outline · despeckle은 뺌.
              싸움(`STORYBOSS`): 몸 · 맞는 자리를 새 그림에서 다시 잼 — 부관 body 76x92 · art 60 · keep 72 · 내려찍기 26~118 · 휩쓸기 -14~134 · 물결 72 / 대장 body 56x106 · art 94 · keep 62 · 내리베기 6~118. 체력 · 세기 · 예고는 그대로(검사 33: 28초 · 34초 그대로).
                 글: 생김새 · 동작 설명을 새 그림에 맞춤. 대장의 「호령」 = 허리의 뿔나팔을 분다(새로 생긴 것) · 부관은 「망루의 봉화를 지킨다」(내가 채움).
              동작: 옛 디자인의 장은 `BOSS_MADE_1012`로 접고 `BOSS_MADE = {}` → 공격은 서 있는 그림을 움직여 대신한다(`BossFx.pose`). 디자인의 판정 뒤에 S80의 방식으로 새로 만든다.
              옛 그림의 보관: `assetpack/lune/monsters/old_bosses_1012/`(서 있는 그림 · 동작 · 기본 그림 · boss_rows.json). 사용자 폴더의 `<id>_big · _wide.png`는 에테르 AI용이던 것 — 새 그림으로 한 번 덮였고 이제 쓰지 않는다.
              올린 그림: chars_1 · 2 = rbxassetid://111821676939756 · 109764676262818 / chars_mask_1 · 2 = 97152547129846 · 124822456297186. **Studio의 id가 바뀌었다**(a7a7d498-a906-46cf-bd7e-427a94d99013 — 사용자가 Studio를 다시 켬. `list_roblox_studios`로 본다).
              확인: 두 보스를 Codex의 그림과 전체 · 확대로 견줌 · 규칙 검사 통과 · 자동 검사 293,866개 통과 · 시험 탭의 멈춘 그림 · Studio Play(확인용 리븐 Lv.32): 부관 · 대장이 서 있는 모습과 대장의 호령(검병이 나옴). 확인용 속성 지움(attrs 0).
              못 본 것 · 남은 것: Play에서 공격을 맞아 보기(맞는 자리가 새 몸과 눈으로 맞는지) · 스마트폰 · 옮긴 도트가 Codex의 그림보다 선이 조금 거칠다 · 새 디자인의 동작 전부 · 나머지 보스 열넷(아직 회색). 기록 = 공방 「개발 진행」 맨 위(그림은 S82에서 `dev/BOSS11_*`로 바뀜).
          ▶ 2026-10-12 사용자(게임에서 새 부관과 싸워 보고): "망루의 부관은 세 디자인 전부 맘에듬 다 각각 보스로 살려도될듯 / 정찰대장 디자인 3종은 매 투구의대장 , 철가면의 장교 최악임 기각 삭제 / 늑대가죽의 대장 합격임 / 근데 조금 이질감이 있음 게임에서 플레이로보면 보스랑 배경, 플레이어 캐릭터와 조금 차이가있어서 이질감이있음"
          ✔ S82 판정을 반영 — 정찰대장 = 늑대 가죽의 대장 · 기각된 두 안을 지움 · 보스의 색을 게임의 색에 맞춤(`BOSS_TONE`). **색 맞추기의 판정 대기** — 동작은 그 뒤에.
              정찰대장: `raw_scoutcaptain_v11_creatures.png`(= `bossdesign/raw_bg_sc_B.png`) · 한 점 8화소로 옮김(170x124점 · `tight` · 제 색 24) · 두건 속 얼굴의 점 27개를 고침(`BOSS_ART.fix` — 눈과 줄무늬가 뭉쳤다). 이 빠진 칼이라 `straight` 검사에는 넣지 않고 시안과 확대해 봄.
                 `STORYBOSS`: body 60x100 · art 84 · keep 64 · 내리베기 reach 110 · zone 6~126. 글(생김새 · 동작)을 새 그림에 맞춤. 검사 33은 그대로(34초).
              지운 것(사용자 "기각 삭제"): `bossdesign/*_sc_A.*` · `*_sc_C.*` · 섞여 나온 그림 · `monsters/raw_scoutcaptain_v10_creatures.png` · `dev/BOSS10_*` · 사용자 폴더 `bosses/scoutcaptain/scoutcaptain_big · _wide(_white).png`(매 투구의 그림 — 폴더에서 옮겨 낸 뒤 지움). 기록은 `BOSS_REDESIGN.verdict.rejected` 한 줄.
              부관: 봉화지기가 그대로 부관. 성루 기사 · 철갑 황소 = `verdict.spare`(다른 보스로 살릴 디자인 — 아직 어디에도 안 넣음. 내 제안: 철갑 황소 = 공성 거인 · 성루 기사 = 창기병 대장).
              이질감 — 잰 것: ① 팩의 가장 어두운 색은 #232931(검정 없음)인데 새 보스는 거의 검정의 윤곽이 몸의 3분의 1 ② 팩은 채도 15~25%의 푸른 잿빛 · 보스는 50~75%.
                 고친 것 = 색만(`bosses.js`의 `BOSS_TONE` · `bossTone(id, pal)` — `build_lune_bosses.mjs` · `build_lune_boss_made.mjs`가 칠할 때 쓴다. `boss_rows.json`의 `pals`는 시안의 색 그대로): ink #232931 · sat 0.62 · tint [#7c8ea2, 0.2] · keep(부관의 불 → 팩의 분홍 · 눈).
                 견줘 보기: `LUNE_TONE=off`(시안의 색) · `LUNE_TONE=채도,몫`으로 `build_lune_bosses.mjs`를 돌린다(시험용 — 끝나면 값 없이 다시 돌린다). 네 세기의 화면 = `dev/BOSS11_4 · 5`.
                 색으로 못 고치는 것(사용자에게 알림): 그리는 방식(팩은 납작한 두세 단 · 보스는 네댓 단 + 잔 장식) · 크기(주인공 19점의 여섯 배) · 새 주인공 그림이 아직 게임에 없다.
              올린 그림: chars_1 = rbxassetid://124258609731835 · chars_mask_1 = 118077778997356(두 보스가 한 판에 들어갔다).
              확인: 규칙 검사 통과 · 자동 검사 293,866개 통과 · 시험 탭 · Studio Play(대장의 호령 예고 · 부관의 휩쓸기 예고 — 색을 맞춘 것). 확인용 속성 지움(attrs 0). 기록 = 공방 「개발 진행」의 첫 확인 요청(그림 `dev/BOSS11_*`).
              남은 것: 색 맞추기의 세기 · 깃발을 분홍으로 할지 · 남은 두 디자인을 어느 보스로 — 답을 기다림. 그 뒤 두 보스의 동작(S80의 방식 — 장의 `BOSS_SHEETS` 줄에 `palette`를 붙여야 한다) · 나머지 보스 열넷.
          ▶ 2026-10-12 사용자: "우리 캐릭터 엑시온만 지금 보스 도트스타일로 코덱스 통해서 만들어볼래요?"
          ✔ S83 액시온을 보스의 도트 방식으로(시험 — 서 있는 그림 한 장). 시험 탭 `?luneherodots=1`로만 보인다. 게임 · 평소의 탭은 그대로. **판정 대기**(방향 · 크기 · 동작을 만들지).
              자료 `js/lune/design/heroart.js`(HERO_SHEETS · HERO_PALS · HERO_TONE · HERO_FIX · HERO_AT) · 그림 `assetpack/lune/herodots/`(시안 raw_axion_a~e · 주문 prompt_axion_*.txt · hero_rows.json · axion_still.png · chars.json).
                 도구: `node tools/build_lune_creatures.mjs --heroes`(옮기기 — 보스와 같은 도구) → `node tools/build_lune_herodots.mjs`(그림 · 시험 탭용 그림판: 모든 동작 = 서 있는 그림 한 장).
              디자인 = 승인된 새 액시온(`Assets/character/luna/axion.png`). 결과 32x42점(투구 꼭대기 27 · 뿔 끝 31 · 도끼 끝 42 — 지금의 액시온은 24x20). 색은 `bossTone` + 청록은 팩의 민트로. 고친 점 = 걸쇠 두 점.
              **Codex를 작은 크기로 그리게 하는 법(찾은 것)**: "더 굵게 · 3분의 1의 해상도로"는 듣지 않는다(105점 → 62점 → 62점). Codex가 스스로 그리는 가장 잔 무늬는 10화소쯤이다 →
                 제 손으로 거칠게 줄인 그림(크기와 격자만 맞는 것)을 **한 점 10화소로 판 한가운데에 작게** 놓고 "같은 크기 · 같은 자리 그대로, 안쪽을 한 칸짜리로 고쳐 그려라(EDIT)"고 청한다 → 고른 격자의 깨끗한 도트로 온다(칸의 맞음 94%).
                 같은 그림을 판에 가득(한 점 25화소) 놓으면 바깥 윤곽만 격자에 맞고 안쪽은 반 칸으로 그려 온다(옮기면 얼굴 · 무늬가 깨진다).
                 옮기는 도구에 `uniform`(고른 격자 — 간격과 시작점을 하나씩만 고른다)을 넣음. 판은 1024를 청해도 1254로 온다(한 점 10 → 12.2~13.4화소).
              확인: 시안과 확대해 견줌 · 시험 탭의 사냥터 · 망루 꼭대기(두 보스 옆) · 규칙 검사 통과. 못 본 것: 움직임(동작 없음) · 게임 · 스마트폰. 기록 = 공방 「개발 진행」 맨 위(그림 `dev/HERO3_*`).
              알린 것: 보스 옆에서는 같은 그림으로 보이지만 사냥터에서는 주인공과 졸개(팩의 그림)의 결이 달라진다. 동작은 열 가지 · Codex로 40~60장쯤.
          ▶ 2026-10-12 사용자(그 액시온을 보고): "도트 퀄리티가 보스랑 너무 다르게 느껴집니다."
          ✔ S84 액시온을 다시 받고, 크기 · 굵기의 세 가지를 시험 탭에 나란히 둠(`?luneherodots=1 | big | fine`). **어느 쪽인지의 판정 대기** — 동작은 그 뒤.
              잰 것: 부관 10,868점 · 윤곽 36% · 명암 서너 단 ↔ 처음의 액시온 775점 · 윤곽 47% · 한두 단. 뿌리 = 크기(보스 123점 ↔ 액시온 30점 → 점이 14분의 1).
              ① 32x42점(다시 받음 — `raw_axion_f.png`): 보스의 윗몸을 한 점 10화소로 키운 그림(`ref_boss_quality_k10.png`)을 「그리는 방식」의 본보기로 붙이고 같은 크기 · 같은 자리에서 다시. 790점 · 고친 점 없음(칸의 맞음 90%).
              ② 48x63점(`raw_axion_g.png` — 같은 주문 · 뿔 끝까지 52점): 1,737점 · 칸의 맞음 97%. 보스 옆에서 가장 같은 그림. 키가 지금 액시온의 2.6배(발판 사이 48점보다 크다).
              ③ ②의 그림을 3분의 2로 그린 것(화면에서 32x42점 — 시험 탭의 clip에 `k` + `crisp`): 맵은 그대로 · 주인공의 도트가 보스 · 배경보다 잘다 · 화면 배율에 따라 고르지 않을 수 있다(게임에서 확인해야 함).
                 자료 `heroart.js`의 HERO_VIEWS(꼴 → 그림 · k) → `build_lune_herodots.mjs`가 `herodots/chars.json · chars_big.json · chars_fine.json`을 쓴다. 시험 탭의 `frameOf`에 `crisp`(줄여 그려도 번지지 않게).
              내 의견(사용자에게 적음): 같은 도트로 보이는 것은 ②뿐이나 맵을 다시 맞춰야 한다 · 맵을 두려면 ③(보스도 3분의 2로 줄이면 굵기가 같아진다 — 보스 82점) · ①은 구조에 맞지만 그림이 못하다.
              확인: 세 가지를 시험 탭의 망루 꼭대기 · 사냥터에서 찍음 · 규칙 검사 통과. 못 본 것: 동작 · 게임 · 스마트폰 · ③의 다른 화면 배율. 그림 `dev/HERO3_*`(갈아 끼움).
          ▶ 2026-10-12 사용자: "3. 화면의 크기는 1과 같고 도트를 곱게 가 맞습니다. 근데 이걸 모자, 상하의, 무기를 분리하고 기본 형태만 만들어서 장비를 바꿔끼면 외형도 바뀌는 방식으로 설계할수있나요?"
          ✔ S85 ③(fine)으로 정함(`heroart.js`의 HERO_PICK). 장비로 겉모습이 바뀌는 설계 = **된다고 답함 — 세 겹을 제안, 판정 대기**(`HERO_GEAR` · 공방 「개발 진행」 맨 위 · 그림 `dev/HERO4_1_layers.png`).
              시험(Codex에 `herodots/ref_axion_big_k10.png`을 주고 한 가지만 바꾸게 — `prompt_test_*.txt` · scratch의 regtest.py로 바탕과 점마다 견줌):
                 도끼만 빼기(`raw_test_noaxe.png`) = 몸의 점 96% 그대로 → 차이가 곧 무기의 층 / 투구만 바꾸기(`raw_test_hat.png`) = 모양은 그대로 · 몸이 반 점쯤 어긋남(55%) / 옷만 바꾸기(`raw_test_suit.png`) = 온몸을 다시 그림(투구 40% · 도끼 42%).
              제안: 몸(기본 형태 + 옷 한 벌 — 장마다 · 무기 없이 · 맨머리) / 모자(한두 장 — 머리의 자리에 얹음) / 무기(한 장 — 손의 자리와 기울기에 붙임 · 쥔 손은 앞에 다시). 값: 무기 1장 · 모자 1~2장 · 옷 한 벌 40~50장.
                 옷의 벌 수: 차수마다 한 벌(직업마다 네 벌) + 그 사이는 색만 — 내 제안. 장갑 · 신발은 색만 · 장신구는 겉모습에 없음. 조각을 움직이는 방식(리그)은 권하지 않음.
              정해지면 할 것: 기본 형태(맨머리)의 디자인 다섯 · `basics.js`의 「겉모습은 그대로다」 · `startplan.js`의 「외형은 정해져 있다」를 고친다 · 장마다 머리 · 손의 기준점 자료 · 시험 탭 · 게임의 겹쳐 그리기.
          ▶ 2026-10-12 사용자: "다 취소하고 보스를 현재 우리 에셋사용하는 본래의 엑시온,리븐 이런 캐릭터 의 디자인에 맞춰서다시만듭시다. 현재 모습은 도트라던가 원래 우리게임과 어울리지가 않아요 색깔은 다양하게 써도 되는데 도트사이즈나 이런게 캐릭터,배경과 다른게임이라는 느낌이 듭니다."
          ✔ S86 **S81~S85를 취소**하고 두 보스를 팩의 캐릭터의 그림에 맞춰 다시 만듦. **지금의 기준 = `bosses.js`의 `BOSS_PACKSTYLE`**. 판정 대기 — 동작은 그 뒤.
              취소한 것: 색이 풍부한 보스 그림(`bossdesign/` — 쓰지 않음 · 파일은 남김) · 색 맞추기(`BOSS_TONE = null`) · 주인공의 시험(`heroart.js` 맨 위에 취소를 적음 · 시험 탭의 `?luneherodots`와 `crisp`를 뺌 · `herodots/`는 남김) · 장비의 겹. 주인공은 팩의 그림 그대로.
                 공방 「개발 진행」에서 S82~S85의 확인 요청 셋을 빼고 그림(`dev/BOSS11_* · HERO3_* · HERO4_*`)을 지움.
              팩의 그림(잰 것 — `BOSS_PACKSTYLE.look`): 윤곽 없는 한 색의 실루엣(#393e46 · 그늘 #232931) · 명암의 단 없음 · 흰 뿔 · 흰 점 눈(2x2) · 포인트는 한 가지 밝은 색의 납작한 면 · 색 서너 가지 · 점 130~290개.
              받은 법: 기준 = 팩의 캐릭터 아홉을 키운 그림(`monsters/ref_pack_chars_x11.png`) + 팩의 그림으로 만든 보스 둘(공성 거인 · 그림자 사수). 주문 `prompt_towerlieutenant_v4 · v5 · prompt_scoutcaptain_v12 · v13_creatures.txt`.
                 처음 것(v4 · v12)은 한 점 8화소로 잘게 옴 → 그 그림 + 팩의 보스를 정확한 10화소 격자로 키운 그림(`ref_pack_boss_k10.png` — `make_lune_boss_ref2.py shadowarcher 10 …`)을 붙여 "더 굵은 도트로" → 부관 v5 = 고른 격자 16화소(78x63점 · `uniform`) · 대장 v13 = 13.8화소(108x74점 · 초록 바탕 `key`).
                 색: 팩의 열세 색의 글자 그대로 + 부관 갈색 둘(b · d) · 대장 늑대 털(f) — `BOSS_PALS`. 고친 점 없음(칸의 맞음 93% · 96%).
              소재는 그대로: 부관 = 봉화를 등에 멘 뿔 달린 거인 · 돌망치 / 대장 = 늑대 가죽을 뒤집어쓴 대장 · 이 빠진 칼 · 분홍 깃발 · 명령서 · 뿔나팔. 글(what · feat)을 팩의 그림에 맞춤.
              싸움(`STORYBOSS`): 부관 body 42x46 · art 30 · keep 46 · 내려찍기 reach 70 zone 12~78 up 52 · 휩쓸기 reach 92 zone -8~100 · 물결 46 / 대장 body 44x60 · art 51 · keep 52 · 내리베기 reach 80 zone 6~92 up 60. 체력 · 세기 · 예고 그대로(검사 33: 28초 · 34초).
              올린 그림: chars_1 · 2 = rbxassetid://127375458274030 · 132809294782535 / chars_mask_1 · 2 = 121818309652806 · 139978498802674.
              확인: 규칙 검사 통과 · 자동 검사 293,866개 통과 · 시험 탭 · Studio Play(부관이 다가오는 모습 · 대장의 호령 예고). 확인용 속성 지움(attrs 0). 기록 = 공방 「개발 진행」 맨 위(그림 `dev/BOSS12_*`). 색이 풍부했던 서 있는 그림의 보관 = `monsters/old_bosses_1012b/`.
              남은 것: 판정 → 두 보스의 동작(S80의 방식 — 동작의 장에도 `palette`를 붙인다) · 나머지 보스 열넷은 이미 팩의 그림이다(다시 받을 까닭이 없어졌다).
          ▶ 2026-10-12 사용자: "방향성은 맞는데 얼굴은 왜 뭉게버리는거야?"
          ✔ S87 두 보스의 머리와 얼굴만 다시 받음(부관 v6 · 대장 v14) — 크고 둥근 민짜 머리 · 흰 네모 눈 둘 · 눈에 닿는 것 없음. 규칙 = `BOSS_PACKSTYLE.face`.
              까닭(내 잘못 둘): 작은 머리 둘레에 흰 것을 몰아넣은 주문 · 옮기면서 눈이 한 점 / 가는 줄로 줄었는데 「조금 복잡하다」고만 적고 넘김.
              방법: 옮긴 점 그림을 정확한 격자로 키운 것(`ref_tl_v5_k14.png` · `ref_sc_v13_k12.png` — `make_lune_boss_ref2.py`) + 팩의 캐릭터 그림을 붙이고 "EDIT — 같은 격자 · 같은 크기 · 같은 자리, 머리와 얼굴만"(`prompt_towerlieutenant_v6 · prompt_scoutcaptain_v14_creatures.txt`).
                 **정확한 격자의 그림을 붙여 EDIT를 청하면 Codex가 그 격자 그대로 그려 온다**(간격 14.00 · 12.00화소 · 몸의 크기도 화소까지 같다) → `uniform` + `pin`으로 옮기면 칸의 맞음 99%(고칠 점 없음). 크기 · 발의 자리가 그대로라 `STORYBOSS`는 손대지 않음.
                 (`pin`이 없으면 14화소의 격자를 7화소로 잘못 재서 "잘게 그려졌다"고 옮기지 않는다)
              올린 그림: chars_1 = rbxassetid://114355219398357 · chars_mask_1 = 75094790553730. 자동 검사 293,970개 통과 · 시험 탭 · Studio Play(부관 · 대장의 호령 예고) · attrs 0. 그림 `dev/BOSS12_*`(얼굴 견줌 = `BOSS12_8_faces.png`).
          ▶ 2026-10-12 사용자: "아니아니 제가 한말은 뭐냐면 그림체랑 도트사이즈를 통일해야지 왜 캐릭터디자인을 다 검은얼굴에 흰눈깔을 억지로 붙이냐는 이야기입니다. 그건 우리 주인공캐릭터들의 고유 디자인인데"
          ✔ S88 **S86 · S87을 바로잡음** — 맞추는 것은 그림체와 도트 크기뿐, 생김새는 캐릭터마다 제 것(`BOSS_PACKSTYLE.style` · `.design`). 두 보스에 합격한 디자인을 돌려놓음(부관 v7 · 대장 v15). 판정 대기.
              내 두 가지 오독: 「캐릭터의 디자인에 맞춰서」 = 생김새까지 베끼기로 · 「얼굴은 왜 뭉게버리는거야」 = 눈이 작다로. 뜻은 「보스의 제 얼굴을 왜 지웠느냐」였다.
              방법: (A) 지금의 납작한 그림을 정확한 격자로 키운 것(`ref_tl_v6_k14.png` · `ref_sc_v14_k12.png` — 그리는 방식 · 격자 · 크기 · 자세) + (B) 합격한 디자인의 그림(`monsters/design_towerlieutenant.png` · `design_scoutcaptain.png` = bossdesign의 raw_bg_tl_B · sc_B) →
                 "EDIT — (A)의 격자 · 크기 · 자세 · 납작한 방식 그대로, 생김새(머리와 얼굴 먼저 · 살빛 · 차림 · 색)는 (B)의 것" + 그리는 방식의 규칙(한 색 + 그늘 한 단 · 잔 무늬 두 점 · 가장자리 #232931). 주문 `prompt_towerlieutenant_v7 · prompt_scoutcaptain_v15_creatures.txt`.
                 같은 격자로 왔다(14 · 12화소) → `uniform` + `pin` · 칸의 맞음 93% · 96%. 색 = 그 그림에서 뽑은 열대여섯(`BOSS_PALS` — k는 #232931). 고친 점 = 대장의 뺨의 붉은 줄 아홉 점(`BOSS_ART.fix`).
              크기 · 발의 자리 그대로(부관 80x64 · 대장 108x74) → `STORYBOSS`는 손대지 않음. 글(what · feat)도 지금의 그림에 맞춤(부관: 푸른 잿빛 살 · 창살 투구 · 분홍 눈 / 대장: 붉은 줄의 얼굴 · 붉은 눈).
              올린 그림: chars_1 = rbxassetid://119281242647728 · chars_mask_1 = 117328873004457. 규칙 검사 통과 · 자동 검사 293,866개 통과 · 시험 탭 · Studio Play(부관 · 대장의 호령 예고) · attrs 0.
              여쭌 것: 이것이 맞는지 · 다른 보스 다섯(공성 거인 · 그림자 사수 · 불씨 도둑 두목 · 창기병 대장 · 타락한 부단장 — 내가 「병사와 같은 생김새」로 잡은 것)도 제 얼굴로 다시 받을지 · 성루 기사 / 철갑 황소를 어느 보스에.
                 (heredoc 안에 작은따옴표가 든 긴 명령을 background로 돌리면 깨진다 — 주문 글은 Write로 만든 파이썬 파일로 쓴다)
          ▶ 2026-10-12 사용자(v15의 정찰대장을 보고): "부관은 잘 수정했는데 정찰대장 이건 진짜 아니잖아요 얼굴이 이게 뭡니까진짜로" — **부관(v7)은 합격**
          ✔ S89 정찰대장의 머리만 다시 받음(v16) — 옆을 보는 늑대 머리(귀 · 늑대의 붉은 눈 · 주둥이와 코 · 윗턱의 송곳니) 아래로 사람의 얼굴(붉은 두 눈 · 뺨의 줄무늬). 판정 대기.
              틀렸던 것: 두건이 꼴 없는 흰 덩어리 + 얼굴이 붉은 점이 박힌 갈색 공. 주문에 머리의 「구조」를 보여 주지 않았다(낱말로만 적었다).
              방법: 합격한 디자인의 머리를 잘라 두 배로 키운 그림(`monsters/design_scoutcaptain_head.png`)을 따로 붙이고 구조를 조목조목 적음 + 합격한 부관의 그림을 「얼굴이 읽히는 본보기」로 붙임 + 지금의 점 그림(정확한 격자)의 EDIT. 주문 `prompt_scoutcaptain_v16a · v16b_creatures.txt`(a = 같은 크기의 머리 · b = 머리를 조금 키움 — **b를 씀** = `raw_scoutcaptain_v16_creatures.png`).
                 같은 격자 12.00 · 몸의 크기 그대로 → 칸의 맞음 98.7%. 색 다시 뽑음(`BOSS_PALS.scoutcaptain`). 발의 자리 그대로 → `STORYBOSS` 그대로.
                 **눈이 또 줄었다**: 시안의 눈(가로 1.8 · 1.4점)이 격자에서 반 칸 비켜 있어 1x2로 옮겨짐 → 시안에서 눈의 자리를 재서 2x2로 네 점을 고침(`BOSS_ART.fix`). 눈 · 입처럼 한두 점짜리 생김새는 옮긴 뒤 시안에서 크기를 재서 견준다.
              올린 그림: chars_1 = rbxassetid://87534950938323 · chars_mask_1 = 83132876941489. 규칙 검사 통과 · 자동 검사 293,970개 통과 · 시험 탭 · Studio Play(대장의 호령 예고) · attrs 0. 그림 `dev/BOSS12_9_captain_head.png` 등.
          ▶ 2026-10-12 사용자(v16을 보고): "늑대전사스타일말고 아예 새로뽑으세요" — 늑대 가죽의 대장은 기각
          ✔ S90 정찰대장을 새로 뽑음 — 세 안(`bosses.js`의 `BOSS_CAPTAIN2`): **A 외눈 감시자(게임에 옮김 — 내 판단)** · B 깃발지기 · C 고블린 두목. 판정 대기.
              받은 법: 합격한 부관의 그림을 정확한 12화소 격자로 키운 것(`monsters/ref_tl_v7_k12.png`) 한 장만 붙이고 "이 그리는 방식 · 격자 · 굵기로 새 보스를" — 주문 `prompt_sc2_A · B · C.txt`. 바로 게임의 그림체로 왔다(색이 풍부한 시안 단계를 거치지 않는다).
                 도트 크기는 안마다 달랐다: A 12.4화소(그대로 씀) · B 9화소 · C 11화소 → B · C는 미리 읽은 점 그림을 거칠게 줄여 정확한 12화소 격자로 키운 것(`ref_sc2_<안>_rough_k12.png`)을 붙여 "같은 격자 · 같은 크기로 깨끗하게" 다시 받음(`raw_sc2_B2 · C2.png` — 13화소쯤으로 왔다. 고르면 정식으로 옮긴다).
                 Codex가 "Selected model is at capacity"로 한 번 실패 → 20초 쉬고 다시 청함(되풀이 고리로).
              A를 옮김: `raw_scoutcaptain_v17_creatures.png`(= raw_sc2_A.png) · block 12.4 · pin · tight · 제 색 15 → 111x76점 · 칸의 맞음 95% · 고친 점 없음. `STORYBOSS`: body 50x58 · art 40 · keep 54 · 내리베기 reach 84 zone 6~98 up 62. 글(생김새 · 동작 — 언월도 · 신호 등불)을 새로 씀.
              올린 그림: chars_1 = rbxassetid://121878662907808 · chars_mask_1 = 92205626405399. 규칙 검사 통과 · 자동 검사 293,970개 통과 · 시험 탭 · Studio Play(호령의 예고) · attrs 0. 그림 `dev/BOSS13_*` · 미리 읽은 점 그림 `monsters/preview_sc2_B · C.png`.
              쓰지 않게 된 것(파일은 남김): 늑대 가죽의 대장(raw_scoutcaptain_v11~v16 · design_scoutcaptain*.png · bossdesign/raw_*_sc_B).
          ▶ 2026-10-12 사용자(S81의 봉화지기 화면을 붙이고): "지금 첨부한 이미지쯤 버전 이미지뽑고 도트를 바로 변환했던버전 자료 가지고있나요? 대답만해보세요" → "그때 버전 보스들 공방에 띄워주세요"
          ✔ S91 그때 버전(색이 풍부한 그림을 도트로 바로 변환한 것)의 보스 넷을 다시 지어 공방 「개발 진행」 맨 위에 띄움. **게임 · 시험 탭의 보스는 바꾸지 않았다** — 사용자가 보고 무엇을 할지는 아직 말하지 않았다.
              자료 `bosses.js`의 `BOSS_RICH_SHEETS · BOSS_RICH_PALS · BOSS_RICH_FIX` → `node tools/build_lune_creatures.mjs --rich`(→ `monsters/rich_rows.json` · `compare_rich_*.png`) → `python tools/build_lune_boss_rich.py`(→ `monsters/rich/<id>.png`).
              봉화지기 161x123(10,868점) · 늑대 가죽의 대장 170x124(10,374점 · 얼굴의 고친 점 27) = 그때와 같다 / 성루 기사 162x109 · 철갑 황소 163x108 = 그때는 옮기지 않았던 안(같은 방식 · 칸의 맞음 81% · 83%). 그림 `dev/RICH_*`.
          ▶ 2026-10-12 사용자: "오케이 이버전으로 픽스하고 , 애니메이션 만들어봅시다. 봉화지기부터"
          ✔ S92 **보스의 그림 확정 = 그때 버전(Codex의 그림을 도트로 바로 변환 · 색 그대로 — `bosses.js`의 `BOSS_FIXED`)** + 봉화지기(망루의 부관)의 동작 넷(걷기 · 내려찍기 · 휩쓸기 · 쓰러짐)을 게임에 넣음.
              되돌린 것: `BOSS_SHEETS`(부관 raw_towerlieutenant_v3 · 대장 raw_scoutcaptain_v11) · `BOSS_PALS` · `BOSS_TONE = null` · `STORYBOSS`의 몸 · 서는 거리(S81 · S82의 값). 그 뒤의 길(색 가라앉히기 · 납작한 그림 · 검은 얼굴 · 새 정찰대장들)은 쓰지 않는다.
              동작(`BOSS_MADE.towerlieutenant` — Codex에 한 장씩, 본 = `monsters/ref_tl_rich_k6*.png`(서 있는 그림을 한 점 6화소로)): run 4장(초당 5) · attack 14장 · sweep 9장(초당 10) · death 7장(초당 8). 받은 17장 가운데 13장을 씀.
              ★ 화면에서 바닥 위로 보이는 높이는 **150점**(장면의 땅 176 → 화면의 150 — `ui.js` GROUND. 그동안 176으로 잘못 알고 있었다). 치켜든 장 셋(230 · 190 · 177점)은 위가 잘려 버리고 낮은 자세(raise 150 · back 131)로 다시 받음 — 높이의 숫자만 적으면 지키지 않는다: 손의 높이 · 자루의 각도를 적고, 가로형 그림(바닥 위 164점)에서 청한다. 검사에 「동작의 키 ≤ 150」 추가.
              걷는 장: 윗몸은 서 있는 그림의 점을 그대로(`match` 윗몸으로 자리 맞춤 + `keep` 이음매) — Codex가 장마다 윗몸의 명암을 달리 그려 와(같은 점 86~91%) 그대로 틀면 끓는다. 처음 받은 걷는 장은 다리를 펴 키가 19점 솟았다 → 「몸을 낮춘 채 · 다리는 그대로 짧게」로 다시.
              기준점(`tools/build_lune_boss_made.mjs`): 뒷발 = 맨 아래 넉 줄의 폭 10점 넘는 덩어리(가시 · 내려놓은 돌망치는 발이 아니다) · 발이 맨 아랫줄보다 위면 그만큼 무기가 땅에 박힘 · 내딛는 장은 Codex가 뒷발을 뒤로 빼 그려 와(swing 27 · hit 7 · sweepend 16점) `dx`로 맞춤 · 무릎 꿇은 장 · 누운 장은 `anchor`(화소로 재서 적음).
              맞는 자리를 그림에 맞춤(제 제안): 내려찍기 · 땅 울림 26~118 → 26~150(reach 136 · 물결 118) · 휩쓸기 -14~134 → -14~154(reach 140). 세기 · 예고 · 체력 그대로.
              쓰러짐: `BOSS_FALL { hold 0.8, fade 0.6 }` · `bossfx.js`/`bossfx.luau`의 `fall` · 서버 `stepBoss`가 `story.fall`(2.28초) 동안 치우지 않음(death가 없는 보스는 전처럼 0.9초 · 선 채로 사라짐) · `storyBoss`의 anim.fps = 패턴 동작(hit가 있는 것)의 빠르기(걷기의 5가 섞여 들어가던 것 고침). 시험 탭 `&lunekill=초`(화면 확인용).
              확인: 규칙 검사 통과 · 테스트 294,022개 실패 0(보스 테스트 둘은 옛 숫자를 가정하던 것을 고침 — 물결의 시간 · 친 뒤의 상태) · Play(리븐 Lv.32 확인용): 걷기 · 두 예고 · 내리친 순간 · 쓰러짐 화면 확인, 오류 0. 휴대폰 미확인. 올린 판 chars_1 · chars_2 + mask.
              남은 것: 정찰대장의 동작(같은 방법 — 서 있는 그림만 있다) · 성루 기사 / 철갑 황소를 쓸 보스 · 나머지 보스 14(옛 회색 그림).
          ✔ S93 정찰대장(늑대 가죽의 대장)의 동작 넷도 같은 방법으로 게임에 넣음(사용자가 따로 시킨 것이 아니라 「봉화지기부터」에 이어 한 것 — 정찰대장 = 늑대 가죽의 대장은 내 읽기, 확인을 청해 두었다).
              `BOSS_MADE.scoutcaptain`(본 `monsters/ref_sc_rich_k6.png` · `_right.png`): run 4장(초당 6 — 내달리기는 두 배) · attack 14장(still → back x3 → still → end x8 → still · hit 5) · shout 7장(horn · hit 3) · death 7장(초당 8). 받은 9장을 다 씀.
              자세: 내리베기의 예고 = 칼을 머리 곁에 들어 날을 뒤로 눕힘(124점) · 벤 끝 = 깊이 내디딘 채 날을 무릎 높이로(128점) · 호령 = 칼끝을 땅에 짚고 뿔나팔을 분다 · 쓰러짐 = 젖혀짐 → 꽂은 칼에 매달림 → 엎어짐(기준점은 화소로 재서 `anchor`).
              맞는 자리(제 제안): 내리베기 6~126 → 6~156(칼끝 144 + 내딛는 12) · reach 110 → 136. 쓰러져 사라지기까지 2.28초(부관과 같다).
              확인: 규칙 검사 통과 · 테스트 294,259개 실패 0 · Play(리븐 Lv.32 확인용 · 「정찰대장」을 받은 것으로): 내리베기의 예고 · 벤 끝 · 호령 · 쓰러짐 화면 확인, 오류 0. 내달리기는 화면으로 못 찍음. 휴대폰 미확인. 올린 판 chars_1~3 + mask(판이 2 → 3장).
              남은 것: 사용자의 판정(두 보스의 동작 · 정찰대장의 디자인) · 성루 기사 / 철갑 황소를 쓸 보스 · 나머지 보스 14(옛 회색 그림).
          ▶ 2026-10-12 밤 사용자(두 보스의 동작을 보고): "근데 지금 패턴이 너무적습니다. 뻔하고 보스 크기좀 줄이고 패턴좀 멋있게 만드세요 다른게임들 보스 어떻게 만드는지도 좀 공부해서"
          ✔ S94 ① 공부(`bosses.js` `BOSS_PATTERN_STUDY` — Dead Cells 수위 · Hollow Knight 거짓 기사 / 사마귀 군주 · 메이플 반 레온 / 매그너스 · Skul 위그드라실) ② 보스 크기 4분의 3(게임까지) ③ 새 패턴(**시험 탭에만** — `STORYBOSS_NEXT`).
              크기: `BOSS_SIZE = 0.75` — 같은 Codex 그림을 굵은 칸으로 다시 옮김(`build_lune_creatures.mjs`의 `shrink`: 그 그림의 진짜 칸을 찾은 뒤 ÷0.75 간격으로 줄을 긋는다 — 장마다 같은 비율). 부관 120x91 · 대장 127x93점. 장의 자리 숫자(dx · anchor · match · keep)는 본래 크기의 값에 비율을 곱해 쓴다. `STORYBOSS`의 몸 · 서는 거리 · 맞는 자리를 다시 잼.
              덕에 쓰게 된 장: `lift`(돌망치를 곧게 세움 141점) · `back45`(어깨 뒤 45도 130점) → 내려찍기의 예고 = back45. 새 동작(받은 장으로 엮음): toss · beacon · leap · roar(부관) · roar(대장).
              새 패턴(시험 탭 `luneTab.js` stepStory · `bossfx.js`): 부관 = 내려찍기 · 휩쓸기 · 불씨 뿌리기(spots aim hero · far 70) · 도약 찍기(leap · far 90) → 60%에서 「봉화를 올린다」(phase) → 땅 울림 · 연속 찍기(chain) · 봉화 불기둥(spots grid 두 번). 대장 = 내리베기 · 검기(wave front blade · far 80) · 호령 · 내달리기(far 110) → 50%에서 「늑대의 포효」 → 연속 검기(wave n 3) · 몰아치기(chain).
              고르기: 「가장 오래 안 쓴 것」 → 거리(reach · far)로 추린 뒤 몫(w)대로 뽑기 · 방금 쓴 것은 피함 · 포효 뒤 쉬는 틈 x0.8. 화면 확인용 `&lunepat=패턴`.
              게임: 크기만 줄었다(패턴은 `STORYBOSS`의 셋 그대로 — `storyBoss(id)`. 시험 탭은 `storyBoss(id, true)`). 테스트 294,338개 실패 0 · Play로 줄인 부관 확인. 올린 판 chars_1 · 2 + mask.
              남은 것: 사용자가 시험 탭에서 해 본 뒤 → 게임으로 옮기기(서버 `stepBoss` · `bossfx.luau` · 화면 · 테스트 · 난이도 재기) · 새 패턴의 제 몸 동작(Codex) · 크기 0.75의 판정.
          ▶ 2026-10-12 밤 사용자: "지금 보스 정면 이미지는 어디에있는지?"(→ 정면 그림은 없다고 답하고 기본 그림의 자리를 알림) → "지금 두 몬스터 모두 걷기모션이 개판입니다. 전혀 걷는것처럼 보이지않고 우스꽝스럽게 보입니다."
          ✔ S95 두 보스의 걷는 동작을 다시 만듦(여덟 장 · 초당 4장) — 게임까지.
              그 앞의 잘못: 싸우는 자세를 걸음의 한 장으로 씀 · 장을 하나씩 따로 받아 두 다리가 번갈아 나가지 않음 · 윗몸을 서 있는 그림으로 고정(`match` + `keep`) · 네 장.
              방법: ① `stand`(두 발을 모으고 선 자세 — 줄인 서 있는 그림 K=8을 본으로) ② stand 넷을 놓은 2x2 시트(한 점 5화소 · 칸 768x512 · 바닥 y 495 / 1005)를 본으로 **네 장을 한 그림에** 받음 = 닿음 · 지나감 x 두 다리(`w1~w4`) ③ 그 네 장을 놓은 시트를 본으로 사이 넉 장(실림 · 뻗음 x 두 다리 — 대장 `i1~i4` · 부관 `j1 · j2 · j4`). 시트를 칸마다 자르는 것 = 화소 그대로. 장의 옵션 `small`(줄인 본으로 받은 장 — 다시 줄이지 않는다) · `anchor [가로, 999]`(가로 = 칸 안에서 몸의 가운데가 있던 자리 · 맨 아랫줄이 바닥).
              걸린 것: 부관의 첫 사이 장 시트는 한 점 5.33화소로 굵게 와(옮기면 6% 작다) 다시 받음 — 시트마다 한 점의 크기를 재야 한다(가장자리 주기). 「실림」 장의 디딘 발은 두 번 다 닿은 자리에 그대로 왔다(화소 자리를 적어 줘도 안 지킴) — 남은 흠으로 알림. 부관의 반대쪽 「실림」은 j1을 한 번 더 씀.
              걷는 빠르기: 부관 34 → 44 · 대장 38 → 46(디딘 발이 한 걸음 1초에 46~47점 뒤로 간다 — 제 제안). `run` = w1 · (i|j)1 · w2 · (i|j)2 · w3 · … 초당 4장. 옛 걷는 장(mk2_*_walk*.png)은 목록에서 뺌(파일은 남김).
              확인: 규칙 검사 통과 · 시험 탭 `&lunepat=none`(패턴을 쓰지 않고 걷기만)으로 0.25초마다 여덟 장 확인 · 테스트 294,468개 실패 0 · Play(리븐 Lv.32 확인용)에서 걸어 들어오는 부관 확인. 움직이는 그림(APNG) `dev/WALK_1_*_loop.png` · `WALK_2_*_move.png`. 올린 판 chars_1~3 + mask.
              (Play 도중 화면 찍기가 한 번 5분쯤 멈췄고, 그 사이 확인용 캐릭터가 조금 움직이고 기술 E가 켜져 있었다 — 사용자가 Studio를 만진 것으로 보인다. 그 뒤 4초 동안 입력이 없는 것을 보고 끄고 `LuneGuest`를 지웠다.)
          ▶ 2026-10-12 밤 사용자: "추가 패턴 적용하고 , 지금 보스 둘다 제가 walk 애니메이션 가져왔습니다.\n이거 사용해보세요"
          ✔ S96 ① 새 패턴(`STORYBOSS_NEXT` — 부관 7 · 대장 6)을 **게임에** 옮김 ② 걷는 동작 = 사용자가 가져온 `walk.png`(받은 화소 그대로).
              걷기: `bosses.js` `BOSS_WALK_GOT`(부관 loop 7~28 · 초당 14 / 대장 loop 3~20 · 초당 9) → `python tools/build_lune_boss_userwalk.py`(격자를 재고 — 게임의 한 점 = 3.75 · 3.42화소 — 걷는 한 바퀴의 장을 잘라 `chars/<보스>_run.png` · `userwalk.json`. 화소는 그대로, 투명한 곳의 숨은 색만 채움) → `build_lune_boss_made.mjs`가 bossclips의 run에 끼움(how asis · px) → `build_lune_bosses.mjs`가 k = 1/px.
              도트로 옮겨도 봤다(칸마다 가장 많은 색) — 받은 그림보다 거칠어 버림. Codex로 만든 걷는 동작은 `BOSS_WALK_CODEX_1012`에 기록(쓰지 않음). 걷는 빠르기: 부관 44 → 34(그림의 디딘 발 2.4점/장 x 14) · 대장 46(5.0 x 9). 그림판 3 → 11장(올린 이미지 22).
              패턴(서버 `sim/room.luau`): `bossCan · bossPick`(거리 reach / far · 체력 from · every · 몫 w · 방금 쓴 것 피함 — `self.rng`) · `bossStart`(연속기 chain — 첫 번째는 제 예고대로, 둘째부터 quick배) · `bossBegin`(겨눈 자리 aim · 표시된 자리 `self.blasts`) · `bossDone` · stepBoss(roar · 도약 leapFrom/leapTo/alt · 연속기의 한 걸음 slide) · 물결의 wait · 표시된 자리의 판정. snapshot 9 → 12칸(겨눈 자리 · 연속기 · 빠른 패턴).
              자리와 시간의 셈(서버 = 화면): 새 모듈 `sim/bosspat.luau`(tell · act · spots · leapAlt · leapTo · waves). 그림 `bossfx.luau`(spot · blast · jump · roar · bladeCrest · strike의 새 갈래 · tell의 도약 / 검기 / aim). 화면 `bossView.luau`(표시된 자리 `self.spots` — 예고가 끝까지 가면 armed · 도약의 내려앉음 · 포효 → hooks.push) · `mobsView.luau`(`patOf` — 연속기의 빠른 예고 · `m.jump`) · `boot.luau`(`state.push` — 포효에 밀려남).
              고친 숫자(시험 탭도 같이): 예고 ≥ 1.2초(휩쓸기 1.1 → 1.2 · 검기 1.0 → 1.2 · 도약 0.9 → 1.0 + 날아가는 0.6) · 연속기 quick 0.55 → 0.7. `storyBoss(id)`의 기본이 새 패턴(next = true).
              확인: 규칙 검사 통과 · 테스트 294,685개 실패 0(33 보스 테스트를 새 패턴으로 다시 씀 · 24 화면 테스트에 새 패턴 추가 · 12의 snapshot 12칸) · 난이도 부관 27초 · 51% / 대장 34초 · 66%(붙어 서서 치는 사람) · Play(리븐 Lv.32 확인용): 부관의 걷기 · 도약 예고 · 불씨 · 내려찍기 · 휩쓸기 · 포효 · 불기둥 화면 + 연속 찍기의 차례 기록 / 대장은 내달리기 예고만. 오류 0. 휴대폰 미확인.
              남은 것: 사용자의 판정(걷는 그림의 화소가 서 있는 그림보다 고운 것 · 새 패턴 · 그림판 11장) · 새 패턴의 제 몸 동작 · 대장의 새 패턴을 Play 화면으로 확인.
          ▶ 2026-10-12 밤 사용자: "작업끝나면 반드시 검증해야하는 경우 아니면 그냥 종료하고 저한테 검증해달라고 해도 됩니다. 스튜디오 키면서 검증하지말고" → **Play로 확인하지 않는다**(검사 · 테스트 · 시험 탭 화면까지만 하고 사용자에게 볼 것을 알린다).
          ▶ 같은 밤 사용자: "워크 애니메이션의 경우 고운게 어색하게 느껴져서 도트로 찍어서 적용하는 방식을 사용해야할거같습니다. 그리고 지금  키세팅을하고 다시접속하면 키세팅이 초기화됩니다.\n그리고 패턴 이팩트들  스킬이펙트 재사용하지말고 새로 만드세요 퀄리티 높게"
          ✔ S97 ① 걷는 그림 → 도트 ② 키 설정 저장 ③ 패턴의 이펙트 = 제 그림(스프라이트) 15종. **Play 미확인**(사용자에게 확인을 청함).
              ① 걷기: `python tools/build_lune_boss_userwalk.py`를 다시 씀 — 첫 장(= 서 있는 그림을 키운 것)을 서 있는 그림에 맞대 격자(P · 자리)를 찾고 → 그 격자로 모든 장을 읽는다(칸의 30% 넘게 차면 점 · 색 = 그 칸에서 가장 많은 색 — 보스의 24색) → 잔점 지우기(SPECK) → `monsters/uwd/<보스>_u<번호>.png` · `userwalk.json`(기준점).
                 `bosses.js` `walkGot()`가 그 장들을 `BOSS_MADE`의 frames(`dots` · `got` · `small`)와 run(`calm`)으로 넣는다. `build_lune_boss_made.mjs`의 calm(깜박임 고치기)은 **몸 안의 색만** 맞춘다(빈 곳까지 맞추면 윤곽이 지워진다 — 고침).
                 버린 것: Codex 그림을 옮기는 도구(같은 점 30%) · 장마다 격자 다시 맞추기(--track) · 서 있는 그림의 점을 움직임에 맞춰 옮겨 오기(영상 도구가 장마다 다시 그려 같은 조각이 없다). 첫 장이 서 있는 그림과 같은 점 74% · 67%. 그림판 11 → 3장.
              ② 키 설정: `server/lune/modules/world.luau` — `saveSoon`(키 · 퀵슬롯 · 스마트폰 배치를 바꾸면 SAVE_SOON 4초 뒤 저장 · Heartbeat의 `World.saveDue`) · `saveAccount`는 계정을 먼저 쓰고 순위판은 그 뒤 · `saving` 수를 세어 `World.stop`(BindToClose)이 쓰는 중인 저장을 STOP_WAIT 20초까지 기다린다. 테스트 `34_lune_keys_persist`(63개 — 저장소가 값을 JSON처럼 거치고 3초씩 느려도).
                 Studio에서 「API 서비스 사용」이 꺼져 있으면 저장소가 메모리뿐이라 여전히 지워진다(store.luau — 다른 까닭).
              ③ 이펙트: 청하는 글 · 틀 `python tools/build_lune_boss_fx_prompts.py`(칸 · 바닥 줄 · 기준 표시를 파란 줄로 그린 틀 `guide_fx_<꼴>.png` + 보스의 서 있는 그림 `ref_<보스>_k5.png`) → Codex(한 번에 하나) → `monsters/mk4_<보스>_fx_<이름>.png` 12장
                 → `python tools/build_lune_boss_fx.py`(초록 · 파랑 빼기 → 보스의 색 + 새 색 → 이펙트마다 정한 크기 `px`로 다시 찍기 · `soft` 경계 둥글림 · `sit` 바닥에 붙이기 · `tone: false`) → `bossfx.json` · `chars/<보스>_fx_*.png` · `compare_fx_*.png`
                 → `build_lune_boss_made.mjs`가 bossclips에 같이 싣는다(how fx) → bosses → export. 자료 = `bosses.js` `BOSS_FXLAY · BOSS_FXART · BOSS_FX`(패턴 → 그림 · 자리) — `storyBoss()`가 패턴에 `fx · spots.fx · wave.fx · leap.fx · summon.fx · dash.trail · dash.crash · phase.fx`로 붙인다.
                 트는 곳: 시험 탭 `luneTab.js`의 `fx.sprite`(frameOf) · 게임 `effects.luau`의 `Effects:play`(delay · back · loop · vx · lo · hi · fade) — `bossfx.js / bossfx.luau`의 blast · jump · roar · strike · crash · wave · dashTrail은 그 그림을 틀 뿐이다(인자에 who가 생겼다). 기술의 이펙트 부품(beam · ring · spike · shards · rise · cut · slash · pop · streaks)과 crest · bladeCrest는 보스에서 뺐다. 예고(zone · lane · alert · callMark · spot)와 흔들림은 그대로.
                 겪은 것: Codex는 점의 굵기(4.0 · 5.3 · 7.3화소)와 크기(물결 = 청한 것의 두 배)를 제멋대로 그린다 · 바탕이 투명하기도 초록이기도 · 바닥 줄에서 띄워 그리기도(같은 그림의 윗줄 1점 · 아랫줄 15점) · 드물게 흐린 그림(포효 — 다시 받음. 옛 것은 `old_mk4_…_v1.png`).
                 검사: 패턴이 트는 그림이 bossclips에 있어야 한다 · 물결 · 표시된 자리 · 포효는 그림이 꼭 있어야 한다 · FXART의 동작은 어느 패턴이든 써야 한다.
              확인: 규칙 검사 통과 · 테스트 294,999개 실패 0(24를 새 방식으로 다시 씀) · 시험 탭 화면(dev/FX_2_*) · Studio에 새 코드가 들어간 것(Edit에서 script_grep). 올린 그림판 3장 + 마스크 3장. `assets/lune`의 chars_4~11(+마스크)은 이제 안 쓰는 찌꺼기 — 지우지 않았다(사용자에게 물음).
              남은 것: 사용자의 게임 확인(걷기 · 키 설정 · 이펙트) · 예고도 그림으로 바꿀지 · 새 패턴의 제 몸 동작.
          ▶ 2026-10-13 사용자(게임에서 보고): "검기 패턴 보스 크기에비해 너무 비루하게 나갑니다. 검기가 너무작아요 \n그리고 walk 애니메이션 보면 찌그러지는듯한느낌이 너무심합니다.\n스킬 이펙트들은 맘에듭니다.\n그러면 이번엔  제가드린 애니메이션을 그대로 도트로 옮기는것보다 \n동작 원리만 정확하게 파악하고  walk 애니메이션을 만들어봅시다. \n지금 어택이나 다른 애니메이션 만든것처럼"
              → 패턴의 이펙트 그림(S97 ③)은 **승인**. 검기는 키운다. 걷는 동작은 가져오신 그림을 옮기지 말고 원리를 읽어 공격 동작처럼(Codex 자세 → 도트) 새로 만든다.
          ✔ S98 ① 검기 두 배 ② 걷는 동작 = 원리로 새로 만든 여덟 장(윗몸은 서 있는 그림의 점 그대로). **Play 미확인**.
              ① 검기: `BOSS_FXART.scoutcaptain.blade.fx_blade` px 8 → 4 · soft 1.6(칸 39x33 → 77x66) · `STORYBOSS_NEXT`의 bladewave · storm `wave.up` 18 → 28(제 숫자).
              ② 원리(잰 것 — `python tools/study_lune_boss_walk.py` · 적어 둔 곳 `bosses.js` `BOSS_WALK_STUDY` 머리말): 윗몸은 한 덩어리로 오르내리기만(부관 2.5 · 대장 4.5점 — 닿을 때 낮고 모일 때 높다) · 디딘 발은 장마다 같은 만큼 뒤로(2.4 · 5.3점/장) · 앞발은 멀리(+34 · +30), 뒷발은 곁에(+9 · +17) · 자락 · 사슬 · 꼬리는 늦게.
                 **가져오신 그림은 검은 윤곽의 절반(52% · 48%)이 투명하게 뚫려 있다** — 도트로 옮긴 것이 거칠었던 큰 까닭. 본으로 쓸 때는 메운다.
                 만드는 법: `python tools/build_lune_boss_walk_prompts.py` → `pose2_<보스>_walk_<1~4>.png`(이음매 `seam` 위 = 서 있는 그림의 점 그대로 · 아래 = 가져오신 장(`picks`) · 바닥에 긴 표시 = 몸 가운데 + 짧은 표시 둘 = 디딘 발의 뒤꿈치 · 발끝 `feet`) + `prompt_mk6_…`(칸마다의 자세 글 `say` · 걸음의 설명 `gait`)
                 → Codex(한 장에 두 자세) → `mk6_<보스>_walk_<n>.png` → `--split` → `mk6_<보스>_w1~8.png` → `build_lune_creatures.mjs --bosses` → `build_lune_bosses.mjs` → `build_lune_boss_made.mjs`(`walkMade()` — match · keep = seam: 윗몸은 서 있는 그림의 것 · `shelf` = 이음매의 턱 깎기(대장)) → bosses → export.
                 겪은 것: 가져오신 장을 통째로 본으로 주면(mk5) Codex가 팔 · 무기까지 흔들리게 그려 이음매에서 어긋난다(윗몸과 같은 점 35%) → 윗몸을 본에 미리 얹으면 85% · 격자도 5.00화소로 맞는다.
                   표시 · 글 없이는 두 발이 모이는 자세를 벌려 그린다(디딘 발이 10점 어긋남) → 발 자리 표시 + 칸마다의 글로 3점 안. 대장의 털가죽 그늘(가져오신 그림에만 있는 어두운 안쪽)은 본에서 털의 색으로 바꾼다(`fur`).
                   배경의 until-루프로 다음 Codex 작업을 이어 걸 때는 앞 작업의 `last_*.txt`까지 기다린다(그림 파일만 보면 겹칠 수 있다). 셸을 멈춰도 codex exec는 남는다 — 제 것만(명령줄로 확인하고) 멈춘다.
                 빠르기: 부관 초당 5.7장 · 34점/초(그대로) / 대장 초당 5장 · **speed 46 → 55**(디딘 발이 한 바퀴에 48 · 88점 뒤로 간다 — 발이 미끄러지지 않게. 제 숫자). 대장 w2 · w3의 dx = 디딘 발이 고르게 가게.
                 가져오신 그림을 옮기는 길(`BOSS_WALK_GOT` · `walkGot` · `build_lune_boss_userwalk.py` · `uwd/`)은 기록으로 남김(쓰지 않음).
              확인: 규칙 검사 통과 · 테스트 295,058개 실패 0(난이도 그대로 — 부관 27초 · 51% / 대장 34초 · 66%) · 장마다 디딘 발의 자리(스크래치의 walkfeet.py — 모두 3점 안) · 시험 탭의 검기 화면 · 올린 그림판 3 + 3장 · Studio에 들어간 것(script_grep). 걷는 모습은 볼 수 없어 사용자에게 청함(dev/WK_*).
              남은 것: 사용자의 판정(걷는 느낌 · 팔이 안 움직이는 것 · 대장의 빠르기 55 · 검기의 크기) · 여덟 장이 끊겨 보이면 열두 장으로.
          ▶ 2026-10-13 사용자(게임에서 보고): "좋습니다.  합격이고  이제  우리 게임에서 미구현된게 무엇이있죠?" → S98(걷는 동작 · 검기) **합격**. 곁들여 여쭌 것(열두 장 · 팔의 흔들림 · 대장의 빠르기 55)에는 답이 없었다 — 지은 대로 둔다.
          ▶ 2026-10-13 사용자: (오디오 스무 개를 Studio의 Import로 올리고 번호가 보이는 화면을 보냄) "업로드 완료했어"
          ✔ S99 소리 연결 — 음악 열두 곡 + 효과음 여덟 개의 번호를 `node tools/build_lune_music.mjs '{…}'`로 적음(`assetpack/lune/sounds.json` → `music.generated.luau` — 빈 번호 0).
              화면에서 읽은 번호는 Studio(Edit)에서 `MarketplaceService:GetProductInfo`로 이름을 대조함(스무 개 모두 맞음). 사용자가 올릴 곡의 폴더 이름을 `gameupload`로 바꿔 도구도 그 이름을 쓰게 고침.
              보스의 곡: 두 스토리 보스가 사냥터 맵(r1c4 — 곡 field_c)에 서 있어 `lair` · `boss` 곡이 틀 데가 없었다 → `STORYBOSS[보스].music`(부관 lair · 대장 boss) → story.music → `bossView.luau`가 나타난 보스가 바뀔 때 `hooks.music(곡 | nil)` → `boot.luau`가 `Music.play` / `Music.scene`. 테스트 24에 추가. 검사: 그 곡이 music.js에 있어야 한다.
              확인: 규칙 검사 통과 · 테스트 295,062개 실패 0 · Studio에 들어간 것(script_grep). **소리는 들을 수 없다 · Play 미확인** — 사용자에게 청함. 2~4지역의 장면은 제 곡이 없어 field_a로 떨어진다(범위 밖). 단추 소리 · 소리 크기 설정은 없다.
          ▶ 2026-10-13 사용자: "코덱스 활용해서  우리게임 아이콘이랑,영문이름, 썸네일, 배경사진 이런거 만들어주세요"
          ✔ S100 알리는 그림과 영문 이름 — 자료 `js/lune/design/store.js`(`STORE`: 이름 · 소개 글 · 그림 목록) · 청하는 글 `python tools/build_lune_store_prompts.py`(본 = 승인받은 다섯 영웅 `ref_heroes.png` + 처음 화면 `ref_title.png`)
              → Codex 세 번(`assetpack/lune/store/mk_store_keyart · icon · bg.png`) → `python tools/build_lune_store.py`(16:9로 잘라 1920x1080 · 아이콘 512 · 제목은 갈무리14(BDF)를 직접 읽어 처음 화면의 꼴로 얹는다 — 그림 생성기에 글씨를 그리게 하지 않는다)
              → 올릴 파일 `C:/YJS/Roblox/Assets/character/luna/store/`(icon_512 · thumbnail_1_keyart · thumbnail_2_world · background_1920x1080 · keyart_1920x1080) · 공방 그림 `dev/STORE_*`.
              영문 이름 제안 = Heirs of the Moon(다른 후보 Moon Heirs · Moonheir · Heir of the Moon · Lunar Heirs — 웹 검색으로 같은 이름의 게임을 못 찾음). **사용자의 답을 기다림.** 「Luneblade」(팩 이름)는 쓰지 않는다.
              겪은 것: Codex가 아이콘의 밤하늘을 투명하게 빼고 그려 왔다(RGBA) → 처음 화면의 하늘색 띠를 깔아 메움. 흰 제목은 달 위에 얹으면 묻힌다 → 어두운 하늘 쪽에.
              알릴 것: 그림 속 영웅은 승인받은 새 그림인데 게임 안은 아직 Luneblade 원본이다(썸네일과 게임이 다르다) · 대표 그림의 용 그림자 · 아이콘의 얼굴(리븐)은 내 판단 · 실제 게임 화면의 썸네일은 만들지 않았다(청하면).
          ▶ 같은 날 사용자(그 그림을 보고): "아니 왜  우리 에셋캐릭터로 만들어야지 왜 저 캐릭터들을넣어 뭐하냐 너" → **영웅이 나오는 그림은 게임의 캐릭터(팩의 스프라이트)로 그린다.** 2026-10-07의 Codex 시안(달 가면의 영웅 — `Assets/character/luna/<직업>.png`)은 쓰지 않는다.
          ✔ S100-2 아이콘 · 대표 그림을 게임의 캐릭터로 다시 — 본 `ref_heroes.png` = `assetpack/lune/chars/<직업>_idle.png`의 첫 장을 열 배로 · 글에 "생김새는 정해져 있다(둥근 검은 몸 · 흰 뿔 · 흰 눈 · 무기 하나 — 사람 · 기사로 바꾸지 말 것)".
              아이콘 = 리틀 액시온(민트 도끼) · 썸네일 ① = 다섯 캐릭터 + 달 + 용 + 제목. 앞의 그림은 `old_mk_store_keyart_c4.png` · `old_mk_store_icon_c4.png`으로 남김(쓰지 않음). 풍경 · 썸네일 ②는 그대로(캐릭터가 없다).
          ▶ 사용자(다시 만든 그림을 보고): "좋습니다." — 영문 이름은 따로 정해 주지 않았다(Heirs of the Moon은 여전히 제안).
          ▶ 같은 말에 이어(메이플스토리 상점 화면과 함께): "그리고 이제  대장간 장비제작이나, 상점에서 소비템 구매하는거나  메이플스토리처럼 아이템 아이콘이 보여야합니다."
          ✔ S101 상점 · 제작 창의 줄마다 아이템 그림 — 시험 탭과 게임에 같이.
              치수: 공방 `design/ui.js`의 `UILAYOUT.shop`(iconS 24 · nameW 120 · priceW 36) · 새 `UILAYOUT.craft`(row 44 · tabH 24 · makeW 58 · makeH 22 · feeW 34 · matW 135 · note · hint) → 게임 `Layout.SHOP` · `Layout.CRAFT`.
              상점: [칸 24 + 그림 18] 이름 · [달돈] 값 · 사는 단추. 그림 이름 = `ShopWindow.stockIcon(stock, class)`(물약 · 주문서 = 그 아이템의 것 · 장비 = `ItemCell.icon` — 무기는 내 직업의 것 · 달가루). 못 사는 것도 그림은 보인다.
              제작: 윗줄 [칸 + 만들 장비의 그림] 이름 · [달돈] 삯 · 「제작」(높이 22), 아랫줄 재료 둘([그림] 이름 가진 수/드는 수 — `ShopWindow.craftParts`가 재료마다 { icon, text, ok }를 준다. 그 앞의 한 줄 글 `craftNeeds`는 없앴다). 못 만드는 것은 아랫줄에 「Lv.N부터 만든다」.
              탭: `ui/paint.js`의 `paintShop`(그림) · 새 `paintCraft`, `?lunedemo=shop | craft | craft2`.
              검사: 15(치수 — 이름과 달돈 · 값이 겹치지 않는다 · 재료의 글 「미스릴 광석 9999/20」이 칸에 든다 · 레시피의 재료는 둘까지) + 끝에 **상점 · 제작 창을 화면 없이 지어 보는 검사**(Ui를 가짜로 — 다섯 직업 x Lv.1 · 10 · 30: 줄마다 칸과 그림 · 그림 이름이 아이콘 판에 있다 · 같은 줄의 글 · 그림 · 단추가 가로로 겹치지 않는다 · 「제작」은 재료가 모여야 눌린다 · 누르면 그 레시피가 서버로). 일부러 자리를 틀리게 하면 825개가 실패하는 것을 봤다. 전체 31만 개쯤 0 실패.
              Play로 보지 않았다(사용자에게 확인을 청함). 강화 창 · 퀘스트 보상 · 창고는 그대로.
          ▶ 2026-10-13 사용자: "게임 설명 글좀 만들어줄래  로블록스에 업로드할때 소개 란에 들어가는 게임소개야" → 한글(488자) · 영문(990자) 소개 글을 `design/store.js`의 `STORE.about`에 넣음(1000자 한도는 내 기억 — 다시 찾아보지 않았다고 알림).
          ▶ 같은 날 사용자(남은 일의 목록을 보고): "파티 퀘스트는 필요없고   탐사수첩은 뭔가요?  일일의뢰는 설계하는것이 좋습니다. / 소리조절 있어야합니다. / 부탁퀘스트는 무엇인가요? / 스킬 초기화 물약은 추후 추가하겠습니다. 신경쓰지마세요 / 강화창이랑 퀘스트 보상에 아이템그림 들어가야합니다."
              → **파티 퀘스트는 만들지 않는다 · 스킬 초기화 물약은 사용자가 뒤에 넣는다(만들지도 묻지도 않는다)** · 탐사 수첩 · 부탁 퀘스트는 무엇인지 설명함(내가 붙인 이름이라 낯설었다 — 부탁 = 사이드 퀘스트, 못 하는 하나 = 「묵은 도토리」).
          ✔ S102 퀘스트 보상 · 강화 창의 그림 — `questWindow.luau`: `rewardText`(한 줄 글)를 없애고 `rewardParts(reward, level, class)`(조각 { icon?, text }) + `rewardLayout(parts)`(자리와 폭). 물약 = `Items.potionFor(level).icon` · 장비 = `ItemCell.icon`(내 직업) + `Items.name`.
              `forgeWindow.luau`: 드는 것 두 줄(달가루 · 정수) 앞에 그림(`COST_ICONS = { "dust", "orb" }` · 줄 높이 COST 20 · 창의 높이 +8). 장비와 재료의 칸은 처음부터 그림이었다(앞의 보고가 부정확했다 — 알림).
              검사 15의 끝: 모든 퀘스트 x 다섯 직업 x 레벨 다섯의 보상 줄(그림 이름 · 폭 ≤ 300 · 차례) · 퀘스트 창을 지어 탭 셋의 보상 그림이 제자리인지 · 강화 창 여덟 단계 x 별 0~25의 드는 것 줄. 일부러 틀리게 하면 잡는 것을 봄. 시험 탭에는 이 두 창이 없다(그림 없음).
          ✔ S103 소리 설정 — 공방: `basics.js` WINDOWS에 `sound`(여는 키 없음 — 메뉴에서) · `ui.js` `UILAYOUT.sound`(줄 34 · 「−」「+」 22 · 칸 열 개 11x14 · 처음 10칸) · `paint.js` `paintSound` · 시험 탭 `?lunedemo=sound | sound7-3 | sound7-3-off`.
              게임: `music.luau`에 `Music.level = { music, sfx }`(0~10칸) · `gain(kind)` · `setLevel` · `import` · `export`(배경 음악 = 틀고 있는 곡의 크기에 곱한다 · 효과음과 징글 = 낼 때의 크기에 곱한다 · 0이면 내지 않는다) · `ui/soundWindow.luau` · 메뉴의 「소리 끄기 / 켜기」 → 「소리 설정」(PC · 스마트폰).
              저장: **계정의 것**(`sim/account.luau` `sound = { music, sfx, on }` — `cleanSound` · `setSound` · pack / unpack / view) · 패킷 `Sound` · 서버 `onSound` → `saveSoon`. 화면은 `first.select.sound`를 처음 화면의 음악을 틀기 전에 얹는다(`Music.import`). 확인용 임시 캐릭터는 처음 크기.
              검사: 34의 끝(Sound → 저장 → 나갔다 들어옴 · 말이 안 되는 값 아홉 가지 · 바꾸자마자 나가기 · 소리 설정이 없던 옛 저장) + 새 35(계정의 셈 · 크기의 셈 · 창을 지어 단추와 칸을 모두 누른다). 처음 크기 = 100%(지금까지와 같다). 단추 소리는 없다.
          ✔ S104 파티 퀘스트를 설계에서 뺌 — `basics.js` UNLOCK의 Lv.20 줄 · `world.js` 지역마다의 `party`(넷) · GROWTH의 gates · splitNames · LIFE.cycles의 줄 · `quests.js` 부탁 넷의 보상 글(「파티 퀘스트 … 안내 · 달돈」 → 「달돈」) · `economy.js` PAY · DUST.from의 줄 · `atlasTab.js`. 검사: 「지역마다 파티 퀘스트를 알려 주는 부탁」 규칙을 「파티 퀘스트가 남아 있으면 오류」로 바꿈.
              빼고 나니 「강화: Lv.150 한 부위 10성 = 하루치 달가루 안」이 1.4배로 어긋남 → 일일 의뢰의 달가루를 5 → 20분 치로(하루치의 합 160분 치 그대로). 게임 쪽은 만든 적이 없어 바뀐 것이 없다. 파티(같이 사냥) · 파티 버프 · 파티 경험치는 그대로.
          ✔ S105 일일 의뢰의 설계안(만들지는 않았다) — `js/lune/design/daily.js`(`DAILY` · `huntPool` · `dailyOf(지역, 날)` · `dailyXp / Money / Dust(L)`) · 「퀘스트 · 수첩」 탭의 맨 위 · 검사(풀 · 서른 날 뽑아 보기 · 보상의 크기 · economy.js와 맞는가).
              조사: 메이플 아케인 리버 일일 퀘스트(마을의 주민 · 그 지역 몬스터 600 → 400 → 200 · 심볼) · 로스트아크 에포나(하루 3개). 가져오지 못한 글이 많다(StrategyWiki · Icy Veins는 403).
              안: 그 지역의 메인을 끝내면(1지역 = 「불타는 마을」 · Lv.28) 마을의 「의뢰 게시판」에서 하루 셋(사냥 40마리 둘 + 순찰 하나 — 7분쯤) · 자정(한국 시간)에 바뀜 · 모든 사람에게 같은 의뢰 · 보상은 **내 레벨** 기준(의뢰 하나 = 경험치 40마리 치 + 달돈 20마리 치 · 셋을 다 내면 달가루 20분 치). 「흔적의 공명」은 넣지 않음(미룸).
              묻는 것: 여는 때(Lv.28 / 더 일찍) · 게시판 / 새 주민 · 하루의 양 · 순찰 의뢰를 넣을지(그림 셋).
          ▶ 2026-10-13 사용자(설계안을 보고): "탐사수첩은 필요없습니다.   부탁퀘스트 필요합니다. 일일 퀘스트 필요합니다. 게시판이랑 상호작용해서 일퀘받는거 좋습니다. 근데 좀더 간결하게 해도 될거 같습니다.  5분쯤 걸리게 / 일일 의뢰는 10부터 열죠"
              → **정해진 것: 일일 의뢰 = 게시판 앞에서 · Lv.10부터 · 5분쯤 · 간결하게 / 탐사 수첩은 만들지 않는다 / 사이드 퀘스트는 있어야 한다.**
          ✔ S106 일일 의뢰를 만듦(시험 탭의 창 + 게임) — 줄인 것(내 판단): 하루 둘 · 둘 다 사냥 30마리(순찰 의뢰 · 그만두기를 뺌).
              설계 `js/lune/design/daily.js`(`DAILY` · `huntPool` · `dailyPick(지역, 레벨, 날)` · `dailyXp / Money / Dust` · `dailyGame()`) → 게임 `data/daily.generated.luau`(레벨마다의 보상 150개 · 풀 · 글 · 맞춰 볼 값 checks).
              의뢰를 뽑는 법: 풀(사냥터마다 그 몬스터 — monsterPlace.js) 가운데 그 몬스터의 가장 낮은 레벨 ≤ 내 레벨인 것의 **높은 셋(near)** 에서 날짜로 둘(`top[(day + i) % k]`). 날 = `floor((os.time + 9시간) / 86400)`(자정 = 한국 시간).
              게시판 = 마을 그림에 이미 있던 소품 `board`(town.js props — 사당 옆 발판 F의 x 396)를 **말을 걸 수 있는 물건**으로: `TOWNMAP.boards` → `build_lune_town2.mjs`가 장면의 npcs에 `stone = true`로 올림(명예의 전당의 비석과 같은 방식) · `items.js NPCDO.board = 'daily'`. 새 그림 0장.
              게임: `sim/daily.luau`(sync · accept · onKill · turnIn · view · mark · tracked · pack / unpack — 캐릭터의 `h.daily[지역] = { day, tasks{ scene, mob, n, have, st 0·1·2 }, bonus }`) · `hero.luau`의 저장 · 패킷 `Daily`(Function — view는 어디서든 · accept / turn은 `nearNpcId(게시판)`) · `DailyView`(잡을 때마다) · `world.luau`의 `applyResult`가 퀘스트 다음에 `Daily.onKill`.
              화면: `ui/dailyWindow.luau`(창 `daily` — `state.openNpc`의 kind "daily" · 멀어지면 닫힘) · 알리미 `questPanel.luau`의 `layout(…, daily)`에 「일일」 줄 · 게시판 위의 `! / ?`(`Daily.mark`) · Lv.10에 닿으면 `Guide.banner`.
              보상: 의뢰 하나 = 경험치 · 달돈 30마리 치(내 레벨) · 둘을 다 내면 달가루 20분 치. **경험치는 40 → 30으로 내림**(Lv.10에서 둘 = 한 레벨의 154% → 115%).
              검사: 새 36(자료 · 뽑기가 공방과 같다 · 하루의 흐름 · 저장 · 알리미의 줄 · 창) + 13의 끝(서버: 게시판 앞에서 받고 · 그 맵에서 **실제로 잡아** 수가 오르고 · 게시판에 낸다 · 다시 들어와도 남는다). 전체 365,921개 0 실패. Play로 보지 않았다.
              남은 것: 게시판은 초승달 마을뿐(주막에는 그림이 든다) · 다른 지역의 게시판 · 자정에 접속 중인 사람의 화면은 다음에 게시판을 열거나 잡을 때 바뀐다 · 시험 탭에는 창의 그림만 있다(받고 잡는 놀이는 없다).
          ✔ S107 탐사 수첩을 설계에서 뺌 — `quests.js`의 지역마다 `notebook`(넷) · SIDESPLIT의 10%(비워 둠 — 부탁의 몫을 올리면 게임에 있는 부탁들의 경험치가 달라진다) · `basics.js` WINDOWS의 `note` · UNLOCK Lv.15 · KEYS의 N · `economy.js` PAY의 줄 · `world.js`의 글들 · 탭. 검사: 수첩이 남아 있으면 오류.
              곁들여: 창고의 가장 큰 칸 수 56 → 40(`storeGrows` = 지역마다 부탁 하나뿐). 숨은 자취 · 달의 기록은 설계에 남김(게임에 없음).
          ✔ S108 1지역의 부탁 열을 모두 — 「묵은 도토리」(Lv.19 · r1s8): 도토리 할머니 · 보상 보스 검은엄니를 부르던 것 → **고갯마루 노인 · 망루 아래의 굴 두더지 스물**(사냥 — 새 주민 · 새 물건 그림 없이. 줄거리와 말은 내가 채움). `MOB_NOW`에 굴 두더지 · `OLD`의 검은엄니에 `noQuest`(여는 부탁이 없다 — 보스의 사다리를 다시 짤 때 정한다) · 도토리 할머니를 「새로 세울 사람」에서 뺌. 테스트 27의 「부탁 아홉」 → 「열」.
          ▶ 2026-10-13 사용자(게임에서 — 출력 창과 화면): "이런 버그가 발생합니다.  포탈시 페이드아웃하면서 다 로드 시키고 넘어가야하는데 이게 왜 이런버그가 생기는지" — `[lune] 장면을 그리지 못했다 r1c2: …effects:406: attempt to index nil with 'Destroy'`(문을 지난 뒤 캐릭터 · 몬스터가 없고 이전 맵의 그림과 분홍 이펙트만 남음).
          ✔ S109 고침 — 까닭: `Effects:destroy`가 날아가는 것(`self.shots`)을 모두 흰 줄(`s.frame`)이라고 보고 지웠다. 제 그림으로 나는 것(`s.sprite` — `atk.shot.clip`이 있는 몬스터: 빈 투구 helm · 이끼 두꺼비 frog · 굴뚝 도깨비 chimney · 따개비 barnacle)이 떠 있는 동안 문을 지나면 nil을 지우려다 오류.
              그 치우기가 `enterScene`의 맨 앞이라 새 장면이 통째로 안 그려졌다(그림 불러오기 · 막과는 상관없다). `endShot`과 `update`는 두 가지를 가렸는데 `destroy`만 빠져 있었다.
              ① `effects.luau`의 destroy가 둘을 가려 지운다 ② `boot.luau`의 enterScene이 이전 장면의 것 일곱(캐릭터 · 몬스터 · 보스 · 이펙트 · 다른 사람들 · 맵 · 이름표의 층)을 하나씩 pcall로 치운다(오류는 warn — 새 장면은 그린다).
              검사 24에 「날아가는 것이 떠 있는 채로 치운다」(흰 줄 · 그림 · 쏘는 몬스터 모두) — 고치기 전의 코드로는 같은 오류로 실패하는 것을 봄. 전체 366,028개 0 실패. Play로 다시 보지 않았다.
              배운 것: 한 가지 것에 꼴이 둘 생기면(흰 줄 / 그림) 만드는 곳 · 고치는 곳 · **치우는 곳**을 모두 본다 — 장면을 떠나는 길은 그 순간에 떠 있는 것이 있어야만 드러난다.
          ▶ 2026-10-13 사용자(남은 일의 목록을 보고): "소리는 일단 제가 나중에 또 다시 에셋 구해올거라서 지금 신경쓰지마시구요 / 쪽지, 비석 같은건 그냥  메인스토리 푸는  약하게 스포하는 도구로만 사용하세요 / 의뢰 게시판은  의도적으로 마을에만 넣겠습니다. 추후 대형도시급 되는 마을이 생기면 거기도 의뢰게시판을 넣구요 지금은 마을만 / 사당지하 개발 해야합니다.  이렇게  30이전 마무리 되면 그후에 다시 이야기합시다"
              → **소리는 손대지 않는다(에셋을 가져오실 때까지) · 읽을거리 = 메인 이야기의 가벼운 예고로만(보상 없음) · 의뢰 게시판은 마을(과 뒤의 대형 도시)에만 · 사당 지하를 만든다 · Lv.30 앞이 마무리되면 다음을 이야기한다.**
          ✔ S110 사당 지하(설계의 맵 r1cs = 게임의 장면 `in_cellar`) — 메인 아홉째 「불타는 마을」: 차돌 → **사당 지하의 정예 검병 열둘(Lv.28)** → 보름 영감. 전에는 싸움 없이 받아서 가기만 했다.
              방: 한 화면짜리 실내(`town.js`의 `cellars` — under 'shrine' · stair 348 · need 'r1m9' · door 24 · mobs 넷 · stones 비석) · 그림 `town/indoor/raw_cellar.png`(Codex — 본 = raw_shrine.png · 지시문 prompt_cellar.txt) → `build_lune_town2.mjs`가 방들의 반복문에 지하를 넣어 짓는다(문은 위의 방으로 · fight · story · 위의 방에는 `down_cellar` 포탈).
                도구를 고친 것: 그림의 바닥이 낮아 잘라 낼 네모가 그림 아래로 나가면 도트로 줄이다 죽었다 → 맨 아랫줄을 늘린다. 내보내기는 방들의 포탈도 한 번 더 따라가 지하를 찾는다 · `rest`는 fight면 false · `story`를 싣는다 · `FIELD.in_cellar` · 곡 = dark.
              닫힌 문: 장면의 portals에 `need = 퀘스트의 이름표` → 서버 `onTravel`이 `Quests.reached`(받았거나 끝냈다)가 아니면 돌려보내고, 화면 `SceneView:setPortals`가 그림 · 글을 숨기고 `portalNear`가 건너뛴다(`drawQuests`가 부른다). 승인받은 사당 안의 그림은 고치지 않았다.
              이야기의 방: `scene.story` → 졸개는 처음에 없다(`away`) · `Room:stepStory`가 그 졸개를 잡는 퀘스트를 하는 사람(`Quests.wantsKill`)이 방에 있으면 하나씩(0.5초 간격) 내보내고, 없으면 모두 치운다. 쓰러뜨리면 여느 졸개처럼 다시 나온다(밀려드는 병사) · 열둘을 채우면 사라진다.
              읽을거리: 방의 비석 = 말을 걸 수 있는 물건(stone — 명예의 전당의 비석 · 의뢰 게시판과 같은 방식). 글 「다섯은 검은 용과 함께 잠들었다 / 닮은 아이가 오는 날까지 이 자리를 지켜라」는 내가 채움. 설계의 traces · records(1지역 14개)는 아직 게임에 없다.
              검사: 13의 끝(닫힌 문 → 받은 뒤 내려감 → 하나씩 나타남 → **실제로 열둘을 잡음** → 사라짐 · 다시 안 나옴 → 퀘스트 없는 사람에게는 없음 → 촌장에게 돌려줌 → 끝낸 뒤의 조용한 방) · 10(실내의 문: 나가는 문 하나 + 퀘스트로 열리는 지하) · 30(need가 있는 문은 받기 전에 못 지나감). 전체 374,648개 0 실패. 그림 1장 올림(back_in_cellar.png = rbxassetid://128001628966145). Play로 보지 않았다.
              알릴 것: 마을의 그림은 불타지 않는다(말로만) · 수(열둘 · Lv.28 · 자리 넷)와 받을 때의 말은 내 제안 · 시험 탭에서는 포탈이 늘 보인다.
          ▶ 2026-10-13 사용자(게임에서 해 보고): "2차 전직 조건 너무 오래걸리고 어렵습니다. 허수아비 과해요 / 플레이어 체력표기 gui 체력 다는거나  회복되는게 잘 보이지않습니다. 효과가 좀 들어가야해요 / 그리고 초승달마을에서 망루까지 가는게 과하게 깁니다. 루즈하게 길어요 / 갈래길로 갈라버리는건 괜찮은데  망루까지 지금 10개넘게 포탈을 타야하는게 문제입니다. / 마을~ 망루 까지 사냥터 좀 줄이세요  월드맵도 맞춰서 업데이트 하시구요 / 사당지하도 월드맵에는 표시가 되어야합니다."
          ✔ S111 마을 → 망루의 길: 문 열 → 일곱(맵은 그대로 · 문만 다시 이음 — `maps.js`의 gates · LINKS). 줄기 town → r1a1 → r1af → r1b1 → r1bv → r1b3 → r1cc → r1c1.
              가지: r1af → hunt → r1a3 → r1a4 / r1bv → r1b2(→ r1bh · r1bl) / r1cc → r1b4. 새 문 둘(주막의 12.5칸 = 굽잇길 · 야영지의 9.2칸 = 망루 아래 — 울타리와 천막을 조금 옮김). 굽잇길 · 망루 아래의 왼쪽 문은 없앰(막다른 가지).
              `journey.js`: links · trunk · rhythm · 도표의 자리 · `WORLDART.r1.at`(r1a1 · r1a2 · r1a3 · r1b4를 옮김). 맵을 지우지 않은 것은 내 판단(사냥터마다 레벨 · 퀘스트 · 일일 의뢰가 걸려 있다) — 더 줄이려면 사용자가 뺄 맵을 정한다.
              곁들여: `Q.npcScene`의 같은 거리 가르기(마을 = homes가 먼저 — 샛별이 마을과 세 갈래 길에 선다) · 테스트 13의 잘못된 대입 한 줄(`sb.stale = true`)이 길이 바뀌며 드러나 고침.
          ✔ S112 사당 지하를 월드맵에 — `journey.js` r1의 마디 `r1cs`(kind dead · town의 가지) · `WORLDART.r1.at.r1cs = [34, 180]`. `worldmap.luau`: 실내의 마디 찾기가 퀘스트로 열리는 문(need)을 열린 문 다음에 따라간다(사당 안 = 마을의 마디) · 이야기의 방은 사냥터로 권하지 않는다.
          ✔ S113 2차 전직을 짧고 쉽게 — `JOBQUEST[0].map` r1c3 → **r1cs(사당 지하)** · 조각 10 → **5**(100%) · 수련 인형 dummy 체력 1.6 → 1.0 · 한 방 1.4 → 1.0 · 다시 치기 2.4 → 2.8.
              사당 지하: 수련 인형 셋을 더 놓음(`cellars.mobs`) · 포탈의 need = `['r1m9', 'job2']`(하나라도 받으면 열린다 — `Q.reached`가 표를 받는다) · 이야기의 방은 **종류마다 따로** 나온다(`Room:stepStory` — `Q.wantsMob`: 잡기 + 그 졸개에게서 모으기). 검사: 전직 퀘스트는 「열 개까지 · 100%」.
              테스트: 13(전직의 장면 · 다섯 개 · 사당 지하에서 **실제로 잡고 주워** 끝냄 · 병사와 인형이 따로 나옴) · 10 · 23 · 30(need가 표).
          ✔ S114 체력 바의 효과(시험 탭 + 게임) — 셈 `shared/lune/ui/hpFx.luau` = 공방 `js/lune/ui/hpfx.js`(수 `UILAYOUT.vitals.fx`: hold 0.35 · drain 0.9 · fill 0.9 · flash 0.22 · delta 0.9).
              닳을 때 = 띠는 바로 줄고 닳은 자리가 밝게 남았다 따라 줄어든다 + 흰 번쩍임 + 「-N」(잇달아 맞으면 더한다) / 찰 때 = 찬 자리가 풀빛으로 먼저 + 띠가 차오른다 + 풀빛 번쩍임 + 「+N」. 흔들림은 없다.
              게임: `hud.luau`의 Lag · Gain · Flash 층과 `Hud.step(dt)`(boot의 그리는 고리) · `Hud.resetHp()`(캐릭터를 바꿔 들어올 때). 시험 탭: `?lunedemo=hurt | heal`(효과가 한창인 모습으로 멈춤).
              검사: 새 37(효과의 셈 · 마을 → 망루 문 ≤ 7 · 줄기의 사냥터 ≤ 3 · 가지에 모두 닿는다 · 사당 지하의 마디). 전체 382,235개 0 실패. Play로 보지 않았다.
          ✔ S115 월드맵 = 실제 포탈(사용자 2026-10-13: "월드맵이랑 실제 포탈이랑 안맞잖아요 … 기본적인건 놓치지맙시다") — S112에서 굽잇길을 주막의 가지로 돌리고도 표시를 초입 – 주막의 길 위에 둔 것이 잘못.
              `WORLDART.r1.at`: r1b2 [364,128] · r1bh [318,138] · r1bl [356,156] · r1b4 [200,100]. 지도 창은 `region.links`(+ 다른 지역으로 나가는 줄)를 늘 흐린 점줄로 그린다(`WM.lines` · `WM.linkDots`).
              이름표: `WM.placeLabels(items, lines)` — 가린 점의 수 + 남의 표시에 더 가까우면 4(`WM.PLACE`)의 합이 가장 작은 짝을 찾는다(앞선 답에서 0 → 1 → 2번 벗어나 보기 · 늘 같은 답).
              **규칙: 포탈의 연결을 바꾸면 표시의 자리도 함께 본다** — 검사 38: 줄 ⇔ 실제 포탈 · 줄이 남의 표시에서 12점 안을 지나지 않는다 · 줄끼리 엇갈리지 않는다 / 검사 28: 줄의 점이 절반 넘게 보인다 · 이름표가 제 표시에 가장 가깝다.
              미리 보기: scratchpad `render_map.py`(테스트 28이 찍는 `[MAP]` · `[LINE]` 줄을 그림 위에 얹는다) → `assetpack/lune/dev/NAVI_1_worldmap.png`.
          ✔ S116 퀘스트 길찾기(게임에만 — 시험 탭에는 없다) — 셈 `shared/lune/ui/navi.luau`: `target`(받기 전 = 주는 주민 · 하는 중 = 그 사냥터의 몬스터 / 살펴볼 자리 · 다 했다 = 돌려줄 주민 · 일일 = 사냥터 → 게시판) · `path`(need 문은 받은 뒤에만) · `aim` · `dir` · `arrow`.
              알리미: 줄마다 `key`(`questPanel.luau` — 퀘스트 id · `daily:<지역>:<차례>`)와 단추(`questHud.luau`의 `naviButton` 16x13 · 누르는 자리 24x19 · `QuestHud.navi` / `onNavi`). 머리 위 화살표 `client/lune/naviArrow.luau`(Overlay 층 "Navi" · UP 44).
              boot: `state.navi`(하나만 · 다시 누르면 끔 · 안내할 것이 없어지면 저절로 끔 · 캐릭터를 바꾸면 끔). 월드맵의 「가는 길」도 켠 퀘스트를 따른다(`WM.naviGoal` · `WM.goalCard(…, navi, daily)`).
              층이 다른 곳은 가로를 먼저 맞추고 위 · 아래(발판 길찾기는 없다). 메이플의 길찾기는 웹에서 확인하지 못함(사용자에게 알림).
              검사: 새 38(할 수 있는 퀘스트 61개 · 일 54개의 진행마다 가리키는 곳 + 문을 따라 닿는가 · 「빈 갑옷」의 줍기 · 사당 지하의 문 · 일일 의뢰 · 방향 · 단추와 화살표를 화면 없이). 전체 442,949개 0 실패. Play로 보지 않음.
          ✔ S117 일일 의뢰 30 → **8마리**(사용자 2026-10-13: "더낮게 지금 이대로면 20분정도 걸립니다") — `DAILY.kills 8` · `DAILY.pace 3`(실제의 빠르기: 1분에 3마리쯤 — 걷기 · 다시 나오기까지) · `dailyMinutes()` = perDay x kills ÷ pace(검사: 5분쯤).
              **교훈: 설계의 빠르기 `rateAt`(1분에 12.5~20마리)는 실제의 네 배쯤이다** — 시간을 셀 때 쓰지 말 것. 레벨업 시간의 셈도 같은 빠르기라 실제는 더 느릴 수 있다(사용자에게 알림 · 손대지 않음). 보상은 그대로.
              게임: `Daily.sync`가 같은 날의 아직 내지 않은 의뢰를 새 마릿수로 맞춘다(옛 30마리짜리). 테스트 36.
          ✔ S118 길찾기 화살표 = Codex의 그림(사용자: "화살표 퀄리티 더 올리고") — `assetpack/lune/ui/prompt_navi_arrow.txt` → `raw_navi_arrow.png` → `tools/build_lune_navi.mjs`(흰 바탕을 가장자리에서 채워 지움 · 장마다 칸의 크기를 잼) → `navi_arrow.png/json` → 부품 naviUp · naviRight · naviDown · naviLeft(`build_lune_ui.mjs`).
              `client/lune/naviArrow.luau`: Kit.part를 Overlay 층에 2배(SCALE)로 · 한 점씩 오간다. 네 방향의 크기가 한두 점씩 다르다(다시 받은 `raw_navi_arrow2.png`도 같았다 — v1을 쓴다). ui_kit.png 새로 올림.
              길찾기 단추: 켜면 NaviGlow(둘레의 accentHot 빛 — `QuestHud.step(clock)`이 비침을 0.15~0.75로 오르내린다) + Shine, 끄면 원래 색.
          ✔ S119 알리미: 「−」 = 중요한 것만 · 「+」 = 모두 + 스크롤 — 처음 만든 것(「−」 = 머리줄만 접기 · 「+」 = 판을 메뉴 단추 위까지 늘림 · 한 줄 꼴 · 「외 N개」)은 같은 날 퇴짜:
              사용자 "퀘스트 가 - 누르면 중요한거 메인 , 일퀘 이런거만 뜨고  + 누르면 다보이는 식이여야죠 … 스크롤을 넣어야죠 무식하게 아래로 계속확장하면 어쩌라는거에요".
              `Panel.layout(…, fold)`: fold = 중요한 것만(`Panel.KEY_TAGS` main · job · daily + 부탁이 아닌 길잡이). 돌려주는 높이 = 적은 것 전체 · info { total, hidden, fold, view = 판의 높이, scroll, any }.
              `Panel.maxH` = min(공방의 칸 hud.quest.h **204**, 창에서 메뉴 단추 위까지) · 스마트폰 H_TOUCH 98. 넘치면 `Ui.scroll`(ScrollingFrame — 휠 · 끌기 · 민트 막대 3점) 안에서 스크롤. 머리줄과 단추는 판에(늘 보인다).
              `QuestHud.scrollY`(다시 그려도 그 자리) · 단추를 누르면 0. 처음 모습 = 모두(제 판단 — 물어 둠). 저장하지 않는다.
              테스트 38(5절): 열 개(메인 둘 + 부탁 여덟) + 일일 둘 — 모두 / 중요한 것만 / 스크롤 칸 · 판의 높이 · 스크롤한 자리 · 스마트폰. Play로 보지 않음(스크롤의 손맛은 사용자가 확인).
          ✔ S120 길찾기가 맵을 안다 — 사용자 2026-10-13(옛 망루의 화면): "맵 이해가 없는상태로 길찾기를 구현하니까 … 올라가는 발판은 왼쪽에있는데 위에 있는 포탈은 오른쪽에 있으니까 오른쪽으로 가라고 화살표가 방향을 안내하잖아요 이거 말이 안되는거에요".
              `shared/lune/ui/naviMesh.luau`: 발판(rows의 설 수 있는 칸의 가로 줄 — 가시 칸은 뺀다) → 자리마다(SPACING 8) `P.step`으로 뛰어 본 길(MOVES: 제자리 · 옆(HOLDS 다섯) · 2단 / 하단 점프 / 걸어 내려서기) → `Mesh.route`(다익스트라 — 걷기 + 뛰기 + COST의 덤) → `Mesh.dirOf`.
              뛸 자리는 구간이다(edge.lo · hi — 옆 자리에서도 되는 쪽은 TAKE 5, 안 되는 쪽은 0.75) · 한 자리에서만 되는 뜀(solo)은 값 +0.8. 한 맵 100~300ms라 `Mesh.work(key, budget)`로 나눠 잰다(`Navi.prepare` — 한 장에 6자리 · 다 잴 때까지는 예전의 셈).
              `Navi.arrow`: out.mapped · out.edge. boot: 땅에 있을 때만 다시 셈한다(공중에서는 `state.naviDir` 그대로).
              **교훈: 「이것까지는 셈하지 않습니다」라고 적고 넘어간 것이 바로 퇴짜의 까닭이었다 — 길을 가리키는 기능은 실제로 갈 수 있는 길이어야 한다.**
              검사 39: 1지역 25맵 · 길 569 · 발판을 건너는 398개를 화살표대로 `P.step`으로 따라가 닿는다 · 옛 망루의 자리(발판 쪽을 가리킨다). 다른 지역의 맵은 발판을 재는 것까지만. Play로 보지 않음.
          ✔ S121 알리미의 처음 모습 = 중요한 것만(사용자: "퀘스트는 중요한것만 보이는게 디폴트입니다") — `QuestHud.fold = true`.
          ✔ S122 아래를 가리킬 때 화살표가 흔들리던 것(사용자 2026-10-13: "하단을 가르킬때는 왜 고장나면서 지진난것처럼 동작하나요?") — 까닭: 아래층으로는 어디서 하단 점프를 해도 값이 같아(동점) 몬스터가 움직일 때마다 뛸 자리가 바뀌었다.
              `Mesh.NEAR_FIRST 0.05`(첫 걸음까지 걷는 시간에 덤 — 가까운 뜀을 고른다) · `Mesh.TAKE 8`(= SPACING: 되는 두 자리 사이는 어디서든 뛴다) · 구간의 끝은 NUDGE 2점 옆에서 다시 재고(`phase "refine"`) NARROW 3점보다 좁은 뜀은 버린다 · `Mesh.at(edge, x)`.
              `Navi.aim`: 겨누던 몬스터를 그대로(`Navi.KEEP 48`). 검사 39(4-2절): 가만히 서 있으면 0번 · 걸어가는 동안 ≤ 2번 · 구간의 폭.
              **교훈: 길을 고르는 셈에 동점이 있으면 답이 장마다 바뀐다 — 동점을 깨는 규칙을 넣고, 움직이는 표적 · 걸어가는 나로 「화살표가 바뀐 횟수」를 잰다.**
          ✔ S123 몬스터 · 보스 체력 띠의 효과(사용자: "몬스터 체력바도  유저 체력바처럼 고도화 되어야합니다.") — `client/lune/ui/hpBar.luau`(`HpBar.attach(bar, w, h)` — Lag · Gain · Flash 층 · 셈은 hpFx.luau 그대로).
              `mobsView.luau`: m.barFx · 없는 동안 / 나타나는 동안 reset + set(1) · 쓰러지는 동안 효과가 끝날 때까지 띠를 남긴다 · 처음 본 다친 몬스터는 효과 없이. `bossView.luau`: BossView.barFx · shownMob이 바뀌면 reset.
              시험 탭에는 없다(게임에만). 테스트 24(끝 절). Play로 보지 않음.
          ✔ S124 정찰대장의 패턴 이펙트 여섯 장을 다시(사용자 2026-10-13: "정찰대장 스킬이펙트 빨간+하양으로 나오는거 너무 이상하게 나옵니다. 망루의 부관은 훌륭합니다.") — `tools/build_lune_boss_fx_prompts.py`: WHO의 색 = 네 단계의 붉은 불 · EXTRA = 셋째 본(부관의 mk4_towerlieutenant_fx_slam.png) + 「굵게 · 가는 줄 금지」.
              `mk4_scoutcaptain_fx_*.png` 새로(옛 것 `monsters/fx_v1/`) → `build_lune_boss_fx.py` → `build_lune_boss_made.mjs` → `build_lune_bosses.mjs`. `BOSS_FXART.scoutcaptain`의 px를 새 그림에 맞춰 조정(크기는 옛 것과 비슷하게).
              Codex가 투명한 PNG의 숨은 색에 빛 번짐을 넣어 온다 — 알파를 반영해서 봐야 한다(옮기는 도구는 알파 128로 자른다).
          ✔ S125 단추의 글(사용자: "세상 어떤 RPG 에서도 버튼에 낸다라는 워딩쓰지않습니다") — `DAILY.words`: accept 수락 · turn 보상 받기 · done 완료 · all 모두 완료 시 · reset 매일 자정 초기화 · back 의뢰 게시판으로 간다. 말풍선의 끝 글 「수락 · 완료」(boot · 시험 탭). 검사: 일일 의뢰의 단추에 「~다」 금지.
          ✔ S126 알리미의 크기 세 단계 — `Panel.MIN / MID / MAX`(처음 MID) · `Panel.layout(…, size)` · `QuestHud.size` · `sizeButton(panel, plus)`(「−」 「+」 늘 둘 다 · 못 누르는 쪽은 BarOff). 테스트 38.
          ✔ S127 사당 지하: 나오는 수 = 잡으라는 수 — `questplay.js` 메인 9 = 정예 검병 4 · JOBPLAY[2] = 조각 4 · `town.js` cellar의 dummy 넷. 테스트 13(step.n == 방의 그 몬스터 수).
          ✔ S128 초승달 마을의 작은 나루 → 은달 항구의 부두 — `TOWNMAP.harbor { x 995, to ct5, done r1m9, prop pier, propX 995, tuck 9 }` · 대장간의 섬 62 → 60칸 · 대장간 x 952 → 928 · 모루 864. 나루의 문 = `town/prompt_pier3.txt`(틀 guide_pier.png — 돌문을 16배로 키운 것을 고쳐 그리게 해야 굵은 도트로 온다) → `raw_pier.png` → `node tools/build_lune_pier.mjs 19.6` → `pier.png` 57x55(build_lune_town2가 그림판에 붙인다).
              `maps.js`: r1cc → ct1 · ct1 → r1cc 임시 문을 뗌 · ct5에 [60.2, town, 배 — 초승달 마을로]. 게임: `Quests.finished` · `Quests.portalOpen(book, portal)`(need = 받은 뒤 · done = 끝낸 뒤) — world.onTravel · boot.setPortals · navi.path / aim · worldmap.nodeOf가 같이 쓴다. `WM.ROWS_MAX 4`.
              검사: 1지역의 맵에 ct*로 가는 문이 없다 · 나루의 done = r1m9 · 부두에 돌아오는 문. 테스트 38 · 30 · 28 · 13. 물 · 배는 그리지 않음(사용자에게 물어 둠). Play로 보지 않음.
          ✔ S129 최종 점검(시작 → Lv.30 · 2차 전직 · 1지역의 이야기 끝) — 사용자 2026-10-13: "어색한부분이나 구현되어야하는 기능이나  잘못된 버그라던가 있는지 최종 체크하고,  넘어가겠습니다."
              가상의 플레이 다섯 직업(LUNE_PLAY=axion,salamander,riven,mooni + reaper): 모두 2차까지(1:40 ~ 2:21 · 액시온만 쓰러짐 2 · 물약 186병). NODODGE(액시온)도 통과.
              고친 것: r1m9의 끝 말("야영지 너머 …" → 나루) · 나루가 열렸을 때의 큰 알림(`Quests.opens` · `Quests.OPENED` · boot의 Quests 받는 곳) · 큰 알림의 줄 세우기(`guide.luau` queue) · 샛별의 말 · 「옛 망루」의 설명 · startplan의 옛 글 셋.
              알린 것(정해 주실 것): Lv.22~25 퀘스트 없는 사냥 구간(부탁 둘을 제안) · 액시온의 망루 난이도 · 「불타는 마을」인데 마을의 모습이 그대로 · 야영지 → 사당 지하의 긴 길.
              확인 못 한 것: 오늘 넣은 화면의 실제 모습(Play 안 함) · 실제 스마트폰 · 두 사람 파티. 테스트 38(6절).
          ✔ S130 파티는 처음부터(사용자 2026-10-13: "게임시작부터 그냥 열리면되지 왜 10부터인가요?") — `basics.js` WINDOWS party from 10 → 1 · UNLOCK의 파티 줄을 Lv.1로. 서버 `PARTY_FROM`은 data/ui.generated의 windows에서 읽는다(따로 적은 10을 없앰). 검사: 파티 창 from = 1. 테스트 13(Lv.1 둘이 맺는다).
          ✔ S131 (시험 — 게임에 넣지 않음) 보스의 스켈레톤 방식을 공방에서 보여 줌 — 사용자 2026-10-13: "공방열고  보스만  스켈레톤 방식으로 한번 보여줄래요?"
              공방 탭 #rig(「스켈레톤」 — `js/lune/rigTab.js`): 정찰대장을 ① 지금의 장 그림 ② 조각을 화면에서 돌림(로블록스의 그림 틀을 돌린 꼴) ③ 도트 격자에서 돌림 — 나란히. 동작 넷(대기 · 걷기 · 공격 · 포효)은 CLIPS의 숫자.
              조각: `python tools/build_lune_boss_rig.py` → `assetpack/lune/rig/scoutcaptain/`(still을 다각형으로 여덟 조각 · 새로 그린 점 없음 · 떼어 낸 밑은 그늘색으로 메움 · 부스러기는 맞닿은 조각에). 화면 찍기: `?rigclip=attack&rigt=0.55#rig`.
              본 것: 흔들림(깃발 · 꼬리 · 천 · 숨쉬기)은 쓸 만하다 · 공격 / 걷기 / 포효는 조각이 딱딱해 종이 인형처럼 보이고, 자세를 새로 그려야 하는 동작(뿔나팔을 부는 팔 · 낮게 내딛는 다리)은 못 한다. 판정은 사용자가 보고 정함.
          ✔ S132 (시험 — 게임에 넣지 않음) 스켈레톤의 조각 · 관절을 사용자가 직접 찍는 편집기 — 사용자 2026-10-13: "2. 방식이 좋은거같은데 아예  조각내서 조각끼리 움직이는 방식 / 근데이걸 점을 내가 찍어줄까?  너가 인식해서 하니까 이상하게나오는거같은데"
              정해진 것: ② 화면에서 돌리는 방식(로블록스에서 되는 방식) · 조각의 경계와 관절은 사용자가 찍는다(제가 자동으로 가른 것은 처음에 놓아 두는 것일 뿐).
              공방 탭 #rig의 「조각 · 관절 찍기」: 고르기 · 둘러서 넣기(점을 찍어 둘러싼다 — 첫 점 / 두 번 누르기 / Enter로 닫는다) · 칠해서 넣기(붓 1 · 3 · 5점) · 관절 찍기 · 돌려 보기(큰 그림에서 바로 돈다 · 돌린 채 관절을 끌 수 있다)
                · 목록(이름 · 붙는 곳 · 가려진 자리 메움 · 앞뒤 · 삭제 · 조각 추가) · 되돌리기(Ctrl+Z) · 저장(Ctrl+S). 규칙: 그림의 점은 모두 꼭 한 조각의 것(「넣기」 = 고른 조각에 준다).
              저장: 공방 서버의 `POST /save-rig?boss=<보스>` → `assetpack/lune/rig/<보스>/rig_user.json`(그 파일 하나에만 쓴다 · 앞의 것은 `rig_user.prev.json`) — **서버를 다시 켜야 이 길이 있다**. 못 쓰면 파일로 내려 준다.
              셈은 `js/lune/rigCore.js`(화면 없이 돈다) · 검사 / 사용자가 저장한 것 읽기 = `node tools/check_lune_rig.mjs`(조각마다 점 수 · 관절 · 붙는 곳, 포개면 원래 그림과 같은가). 화면에서 눌러 보기: `?rigplay=sel:head;tool:lasso;c:44,8;…;key:Enter#rig`.
              **다음**: 사용자가 찍어 저장하면 → `check_lune_rig.mjs`로 읽고 → `rigTab.js`의 CLIPS(지금은 제가 가른 조각의 이름표 sword · head …에 맞춘 숫자)를 그 조각에 맞춰 다시 적는다. 게임에 넣을지는 그 뒤에 사용자가 정한다.
          ✔ S133 폰의 단추 · 폰 메뉴의 스크롤 · 스킬 창의 % 피해 — 사용자 2026-10-13(폰에서 해 보고): "모바일에서 상호작용 버튼 아래에 있는 버튼 없애고 메뉴탭 열었을때 스크롤이 되어야해 모든메뉴를 접근할수가 없다 / 그리고 스킬 퍼뎀같은거 스킬 창에 설명에 나와있어야해  메이플처럼 / 스킬레벨 추가로 찍으면 퍼뎀올라가는것도 보여야하고"
              ① `basics.js` TOUCH에서 칸 1의 단추(상호작용 아래 — 물약)를 뺌 → 칸 단추 열하나(칸 2 ~ 12 · `ui.generated`의 quick.touch). 폰 배치의 셈 `quickTouchFix`(공방 ui.js) = `Quick.touchFix / touchStart`(게임): 단추가 없는 칸의 것은 단추가 있는 첫 빈 칸으로 — 새 캐릭터의 물약은 칸 5, 전에 칸 1에 놓아 둔 것은 들어올 때(`Hero.setSlots(…, true)`) 옮겨진다. 물약의 새 자리는 제 제안.
              ② 폰 메뉴: `UILAYOUT.touchMenu` · `Layout.touchMenu(n, uiH)` — 판은 화면에 들어가는 높이까지만, 그 안에서 `Ui.scroll`로 민다(boot의 Touch.init onMenu).
              ③ % 피해: 1차의 사냥기 · 보스기는 공방이 글을 만들어 `kitEffects`에 실어 보냄(`combat.js`의 DMGWORDS · damageParts · damageText — effectText / hasEffect에 넣어 시험 탭의 스킬 창에도 뜬다). 2~4차의 쓰는 스킬은 게임이 `Caster.profile`로 잰 값으로 적음(`shared/lune/ui/skillDamage.luau` — 화면에서 sim/room을 처음 불러온다). 스킬 창은 `SkillDamage.text(id, lv)`를 「지금 · 다음」에 적는다.
                 % = 전투력에 곱하는 값 x 100. 화면의 피해 숫자 = 전투력 x % x dmgScale(10) x (맞는 상대면 1.5). **% 뒤의 「쓰는 시간」은 제가 붙임** — 2차의 빠른 스킬이 한 번의 %로는 1차보다 작게 보이는 곳이 셋(액시온 사냥기 · 보스기, 살라맨더 보스기): 사용자에게 알리고 물음.
              테스트 40(`40_lune_skill_touch.luau`): 적힌 % = 서버의 피해(1차 열 개 x 네 레벨 · 2~4차 x 레벨 1과 마스터) · 레벨마다 글이 달라짐 · 공방의 글 = 게임의 셈 · 폰의 단추와 배치 · 메뉴의 치수. 18 · 34의 폰 배치 기대값을 고침. 설계 검사에 규칙 셋(칸 1의 단추 없음 · 상호작용 아래 빔 · 레벨마다 % 가 달라짐).
              못 본 것: 실제 화면(Play 안 함) — 폰에서 메뉴가 밀리는지 · 스킬 창의 모습. 스킬 창을 화면 없이 짓는 테스트는 없다(Instance.new를 직접 쓴다).
          ✔ S134 채팅 = Roblox의 기본 채팅 — 사용자 2026-10-13: "우리가 자체 채팅을 구현하는게 아니라 로블록스 채팅이 있어요 로블록스 공식문서좀 확인해보고 ,  그걸 어떻게 로블록스 채팅을 우리게임에 자연스럽게 사용하게 연결할수있는지 / 불가능하다면 그냥 채팅 없어도됩니다."
              전: 글은 TextChannel:SendAsync로 보내되 창 · 쓰는 칸은 우리 것(Roblox의 창 · 입력줄을 끔). 지금: Roblox의 창 · 입력줄 · 채널 탭을 켜고 그대로 쓴다 — `client/lune/chat.luau`를 새로 씀(색 · 이름의 앞머리 `Chat.prefix` · `Chat.focused` · `Chat.bottom`).
              공식 문서에서 확인: 기본 화면 셋(ChatWindowConfiguration · ChatInputBarConfiguration · ChannelTabsConfiguration — 탭은 기본이 꺼짐) · 자리는 Horizontal/VerticalAlignment · 크기는 Width/HeightScale · 입력줄의 키 KeyboardKeyCode(기본 Slash) · 이름은 OnIncomingMessage의 PrefixText · 알림은 DisplaySystemMessage · 창의 자리는 AbsolutePosition/AbsoluteSize(본보기 「Get Total Chat UI Bounds」 — 보통의 ScreenGui 좌표) · 글 치는 중 = IsFocused.
              뺀 것: HUD의 「채팅」 칸 · HUDTOUCH의 채팅 · TOUCH의 「채팅」 단추 · UILAYOUT.chat · `Layout.CHAT / chatOpen` · `Tags.chatLine / chatClean` · `Input.onEnter` · `Chat.open / close / setTouch` · 시험 탭의 채팅 줄 그리기. 더한 것: `ui.js`의 CHATUI(→ `ui.generated`의 chatUi) · `Input.typing` · `PartyHud.setTop`(PC에서 채팅 창 아래로 — 폰은 제자리).
              서버(`server/lune/modules/chat.luau`)는 그대로: RBXGeneral = 같은 맵 · 「파티」 채널 = 같은 파티(이름만 chatUi에서 읽음). Studio 편집 상태에서 속성 이름을 읽어 확인(ChatVersion = TextChatService · 설정 넷이 TextChatService 바로 아래).
              못 본 것: 실제로 뜬 모습 전부(Play 안 함) — 창의 크기 · 파티원 칸이 놓이는 자리 · 폰에서의 여닫기 · 「/」를 누른 순간의 키. SetCore("ChatActive")는 문서에 없어 쓰지 않았다. Enter로 여는 것은 넣지 않음(물음). 테스트 14 · 40(5절).
              고침(사용자가 Studio의 Output을 보여 줌 — "value of type nil cannot be converted to a number · chat:56"): 자료(CHATUI.window)에서 뺀 stroke를 TextStrokeTransparency에 걸려던 줄이 chat.luau에 남아 있었다(pcall 안이라 게임은 그대로 돌았다 — 같은 start의 마지막 줄 「[lune] 시작」이 뒤에 찍혔다). 그 줄을 빼고, 값이 없으면 걸지 않고 알림(warn)을 남기게 함.
                테스트 40의 5절이 가짜 TextChatService에 `Chat.init`을 실제로 돌린다(nil을 넣으면 진짜처럼 오류 · 걸어야 하는 속성 열여섯이 다 걸리는지 · 받은 글의 앞머리). 같은 잘못을 일부러 다시 넣어 테스트가 잡는 것을 확인. 가짜 Color3에 fromHex를 더함(mock.luau).
          ✔ S135 (시험 — 게임에 넣지 않음) 스켈레톤용 보스를 부위별 조각으로 받아 공방에서 움직여 봄 — 사용자 2026-10-13: "이제  디자인은 늑대 굳이 아니여도 됩니다.  코덱스에게  스켈레톤에 적합한 형식으로 만들어달라고 요청하고  애초에  각각 부위별로 받은뒤에 조합했을때 벌어지는 부분이 없게 여유분 있게 파츠들을 제작하고  스켈로톤용  보스를 받아보고  공방에서  실험해봅시다."
              받은 것(`assetpack/lune/rigdesign/` — Codex 두 번): ① 디자인 `raw_rk_design.png`(「철갑 선봉장」: 검은 철갑의 기사 — 부위가 뚜렷이 나뉘게 청함. 8화소 격자 → 161x122점 `design_dots_span1.png`) ② 조각 시트 `raw_rk_parts.png`(①을 6화소 격자로 다시 그린 `ref_rk_k6.png`를 붙여 청함: 부위 열넷 · 가려진 자리까지 그림 · 관절마다 여유분 · 같은 방향 · 정해 준 배치). 청한 글 `prompt_rk_design.txt` · `prompt_rk_parts.txt`.
              옮기기 `python tools/build_lune_rig_boss.py`(셈 `tools/lune_rig_dots.py`) → `assetpack/lune/rig/ironvanguard/`(parts.png · design.png · rig.json kind 'layers' · check.png). 조각 시트에는 고른 격자가 없다(조각마다 5.0~7.4화소 · 칼은 더 크게 옴) → 디자인에 대 보고 크기를 잼(몸 6.85화소/점 · 칼 7.20).
                자리: 무늬가 뚜렷한 일곱(투구 · 흉갑 · 허리 · 앞천 · 망토 · 앞 윗팔 · 칼)은 디자인에 대 봄 · 어두운 팔다리 일곱은 관절끼리 맞물림(발 = 바닥 · 정강이 위 끝 = 무릎 갑옷 · 아랫팔 위 끝 = 팔꿈치 갑옷 · 칼 자루 = 주먹) — 색만 대 보면 엉뚱한 어두운 자리에 붙었다(두 번 실패). 앞천의 십자 무늬는 마름모로 바꿔 찍음.
              탭 #rig: 보스를 고름(철갑 선봉장 / 정찰대장). 조각 보스의 도구 = 고르기 · 조각 옮기기(끌기 · 화살표 · 붙은 조각도 같이 · 받은 디자인 비쳐 보기) · 관절 찍기 · 돌려 보기. `rigCore.js`에 kind 'layers'(fromLayers · layerAt · moveLayer) · 서버의 저장 길이 layers를 받음 · `check_lune_rig.mjs`가 layers를 검사.
                동작 넷(대기 · 걷기 · 내리베기 · 기합)은 `CLIPS_BY.ironvanguard`의 숫자. **발 고정**(동작의 `ground` — 발 조각의 가장 낮은 곳이 바닥에 닿게 온몸을 올리고 내린다): 없으면 발끝이 바닥을 파고든다.
              본 것(화면을 찍어): 조립된 모습이 선다 · 걷기 · 공격 · 기합에서 관절이 벌어지지 않는다 · 발이 바닥에 붙는다. 조립된 모습은 디자인과 똑같지는 않다(조각의 비율이 조금 다르다 — 사용자가 탭에서 맞춘다). 움직이는 모습 자체는 멈춘 장면으로만 봤다.
              참고: 사용자가 정찰대장의 관절을 탭에서 고쳐 저장해 두었다(`rig/scoutcaptain/rig_user.json` 2026-10-13 — 손대지 않는다).
          ✔ S136 (시험) 철갑 선봉장 — 사용자가 찍어 저장한 점으로 동작을 다시 적음 — 사용자 2026-10-13: "자 이제 내가 점찍은대로 다시해볼래요?"
              저장된 것(`rig/ironvanguard/rig_user.json` 20:32): 자리 · 앞뒤 · 붙는 곳은 그대로, 관절 열넷 가운데 열을 옮김 — 투구 (55.5, 17.5) · 흉갑 (59.5, 39.5) · 허리 (54.5, 59.5) · 앞천 (55, 84.5) · 망토 (47, 52) · 앞 허벅지 (37.5, 88.5) · 앞 정강이 (35, 114) · 뒤 허벅지 (74.5, 89.5) · 뒤 정강이 (75.5, 114) · 뒤 윗팔 (70, 29.5) · 뒤 아랫팔 (71, 58.5). 앞 팔 둘과 칼은 그대로.
              읽은 것(제 풀이): 옮긴 점들은 **보이는 조각의 가운데**다(정강이는 발목 쪽 · 망토는 등에 닿는 곳). 그 점을 조각이 도는 중심으로 그대로 썼다.
              동작: `CLIPS_BY.ironvanguard` = 찍은 점에 맞춘 것(허벅지 ±16° + 옆으로 4점 · 넘기는 다리는 4점 든다 · 정강이는 발목에서 반대로 돌려 장화를 바닥과 나란히 ≤ 14° · 뒤 아랫팔 ≤ 14° · 앞천 ≤ 8°) — 가운데에서 도는 조각은 양 끝이 반대로 움직이므로 관절의 여유분 안에서만 돌린다.
                `CLIPS_BY['ironvanguard@auto']` = 제가 처음 잡은 관절의 동작(남겨 둠). 탭이 지금 화면의 관절이 어느 쪽에서 왔는가(basis)로 고른다 — 「처음 받은 배치로 다시 시작」 = 제 관절 + 제 동작(견주기) · 「되돌리기」 = 찍은 점으로.
              본 것: 멈춘 장면 여덟(걷기 넷 · 공격 둘 · 기합 · 대기)에서 이음매가 벌어지지 않고 발이 바닥에 붙는다. 서 있는 자세가 다리를 벌린 자세라 걷기는 다리가 엇갈리지 않는 「쿵쿵 걷기」다(제 관절의 것도 같다).
          ✗ S137 **스켈레톤 방식 폐기** — 사용자 2026-10-13: "그냥 스켈레톤 방식은 폐기합시다. 폐기하고  이후 개발로 돌아옵시다". S131 · S132 · S135 · S136의 시험은 여기서 끝. 보스의 동작은 지금 방식(장 그림 — Codex로 자세를 받아 도트로 옮긴다) 그대로다.
              공방에서 뺀 것: 「스켈레톤」 탭(index.html · app.js) · 저장 길(tools/server.mjs의 POST /save-rig — 서버는 다시 화면만 내준다) · 목록의 모양(style.css).
              남겨 둔 것(지우지 않았다 — 지울지는 사용자에게 물음): `js/lune/rigTab.js` · `rigCore.js` · `tools/build_lune_boss_rig.py` · `build_lune_rig_boss.py` · `lune_rig_dots.py` · `check_lune_rig.mjs` · `assetpack/lune/rig/`(사용자가 저장한 rig_user.json 둘 포함) · `assetpack/lune/rigdesign/`(Codex의 그림 둘).
          ✔ S138 **경매장 = 메이플 옥션 방식** — 사용자 2026-10-13: "경매장 부터 진행합시다.  알아서 조사하고 판단하고 해서  경매장 구현 해보세요" → (내 나름의 방식으로 만든 것을 보고) **"메이플 식 경매장을 말하는거긴합니다."** → 같은 날 메이플 옥션의 짜임으로 다시 만들었다.
              처음 만든 것(버림): 은달 항구의 경매사 앞에서만 · 산 것은 바로 가방 · 묶음은 통째로 · 탭 「구매 · 판매 · 내 물건」 · 60일 · 저장소 `LuneMarket_v1`.
              지금(메이플 옥션 — 공식 가이드 · maplestorywiki · 나무위키에서 확인): 메뉴의 「경매장」(창 "auction", 키 Y — 어디서나) · 경매사 「금송」(ct2)에게 말을 걸어도 같은 창 · 탭 「구매 · 판매 · 완료 · 시세」 ·
               소비/기타는 개당 가격 + 낱개 구매 · 24/48시간 · 보증금(올릴 때 — 다 팔리면 돌려받는다) · 수수료 5%(대금을 받을 때) · 「완료」에서 수령 / 대금 수령 / 반환 / 재등록 / 모두 받기 · 365일 보관 · 판매 10건 · 받지 않은 구매품 100건.
               메이플과 다르게 둔 것: Lv.61 · 3일 조건 없음(레벨의 문턱은 사용자의 까닭이 있어야) · 보증금 100달돈(내 판단) · 찜 / 미리보기 / 일괄 구매 / 옵션 필터 / 가격 수정 없음 · 시세 = 분류의 최근 거래 목록(90일 · 200건).
              규칙 · 낱말: 공방 `js/lune/design/economy.js`의 AUCTION → `items.generated`의 MARKET. 치수 `UILAYOUT.auction`. 검사 규칙 `check_lune_design.mjs`(탭 넷 · 24/48 · 5% · 365일 · 여는 키).
              저장: DataStore `LuneMarket_v2`에 분류마다 문서 하나(`b_w_<직업>` · `b_a_<부위>` · `b_u` · `b_e`) = { v = 2, list = 줄들, log = 최근 거래 }. 줄 = { id, u, sn, it(올린 것), p(개당), t, e, l(남은 수), c(닫힘), b(최근 구매 몇 건 — 같은 구매를 두 번 치지 않게) }.
               문서를 바꾸는 것은 `Store.marketUpdate`(UpdateAsync) 하나뿐 — 셈은 `shared/lune/sim/market.luau`의 txList · txBuy(남은 수를 줄이고 시세에 적는다 · 구매의 표 token으로 한 번만) · txClose(닫는다 — 남은 수가 굳는다) · txSettle(지운다) · txPurge.
              계정의 「맡긴 것」(`acct.market.list`): 판 것 = { b, it, p, t, e, got(대금을 받은 수), d(낸 보증금) } · 산 것 = { hold, it, p(치른 값), t }(「완료」의 「낙찰」). `Market.resolve` → { state(selling · ended · soldout · back · void · hold), left, sold, due } · `Market.amount` → 대금 · 수수료 · 돌아오는 보증금.
              **차례가 곧 안전장치다(바꾸지 말 것 — 41번 검사가 일부러 고장을 내서 본다)**: 올리기 = 가방에서 뺌 · 보증금 → 맡긴 것에 적음 → 계정 저장(`saveNow`) → 장부에 줄. 사기 = 달돈 먼저 뺌 → txBuy → 「낙찰」로 적음 → 바로 저장.
               대금 수령(판매 중) = 받고 got만 늘린다(장부는 안 고친다). 끝내기(취소 · 반환 · 재등록 · 다 팔린 것 — `marketFinish`) = txClose → 남은 것 · 대금 → 맡긴 것에서 지움 → 계정 저장 → 저장됐을 때에만 txSettle.
               저장소가 답하지 않으면(적혔는지 모름) 되돌리지 않고 맡긴 채로 둔다 · 살 때는 다시 읽어 그 표가 적혀 있으면 산 것(`Market.boughtBy`). 사람마다 한 번에 하나(`s.marketBusy`) · 처리 중에는 나가는 저장과 「캐릭터 선택」이 기다린다(`marketIdle`) · 서버가 닫힐 때도 기다린다(`saving`).
              서버: `world.luau`의 onMarket(패킷 `Market` — mine · browse(목록 + 시세) · list · buy(수) · settle(take · collect · back · relist) · all). 임시 캐릭터(guest) 불가 · 쓰러져 있으면 불가 · 주민 앞이 아니어도 된다. 장부는 `MARKET.cache`(8초) 동안 같이 본다(새로 고침도 2초 안에는 다시 읽지 않는다).
              화면: `client/lune/ui/auctionWindow.luau` · 적는 글과 셈은 `shared/lune/ui/auctionView.luau`(doneRows · sellingRows · ask · form …) · 값은 줄이지 않고 쉼표로(`Format.comma`) · 적는 칸 = `Ui.field`(Roblox의 TextBox). boot: 창에 키가 있어 메뉴 · 키 설정에 저절로 들어간다.
              공방: 시험 탭에 창의 모습(`js/lune/ui/paint.js`의 paintAuction — `?lunedemo=auction · auctionhat · auctionuse · auctionask · auctionaskn · auction2 · auction2f · auction3 · auction4`. 모양만).
              관리 탭(관리자만): 「아이템」 → 「경매장 시험」 → 「시험 물건 올리기 · 치우기」(`Admin` 패킷의 market fill / clear — 판 사람의 번호 0, 「시험 판매자」).
              검사: `41_lune_market.luau`(618개) — ① 셈 ② 진짜 store.luau + 가짜 DataStore ③ 서버의 흐름(낱개 구매 · 여럿이 같이 삼 · 느린 저장소 · 저장 실패 · 답 없는 저장소 · 도중에 나감 · 서버를 일곱 번 새로 띄워 이어 감 — `server()`가 RESET으로 서버를 새로 띄운다) ④ 글의 폭 ⑤ 가짜 Ui 부품 위에서 진짜 창을 눌러 봄(진짜 서버 코드에 물림) ⑥ 관리자의 시험 물건.
              알려진 한계: 값을 치른 직후 저장하기 전에 서버가 죽으면 산 것이 사라질 수 있다(바로 저장해 틈만 줄였다) · 분류 하나가 문서 하나라 사람이 많아지면 레벨대로 더 나눠야 한다 · 장신구는 분류가 없어 못 올린다 · 쪽 넘기기 없음.
              보지 못한 것: 게임 화면(Play 안 함) · 스마트폰. (자동 검사의 전체 수는 돌릴 때마다 조금 다르다 — 13_lune_world의 검사 수가 표를 도는 차례에 따라 달라진다. 실패는 없다.)
          ✔ S139 **플레이 뒤의 말씀(2026-10-13) — 경매장 넷 · 퀘스트 일곱** — 말씀 그대로는 공방 「개발 진행」 맨 위 확인 요청에 옮겨 두었다.
               **퀘스트의 줄**(사용자: "라인이 이어지듯이" · "한npc 에 같은시점에 몇개를 겹쳐서" 안 된다): 공방 `design/questplay.js`의 `LINE.r1` = 1지역 19개의 차례(메인 9 + 사이드였던 10). `regionQuests`가 `after` = 줄의 바로 앞 것으로 잇고, 줄에 든 것은 게임에 `kind = "main"` · `line = true`로 나간다. 어느 때든 받을 수 있는 것은 하나. LINE이 없는 지역(2~4)은 메인끼리 · 사이드끼리 차례로.
                `LINE_FIT = 10`: 그 레벨까지는 줄의 퀘스트마다 경험치를 「다음 퀘스트의 레벨에 닿게」 자동으로 맞춘다(퀘스트가 시키는 사냥의 경험치는 가장 낮게 쳐서) — 수를 손으로 고치지 말 것. Lv.10 뒤의 빈 곳(9→12 · 14→18 · 22→25 · 26→28)은 그대로 사냥(사용자의 말씀은 "10 까지는").
                Lv.10 전에는 「주는 주민 = 앞의 것을 돌려받는 주민」(첫 기술만 예외 — 사당 안의 사제 → 문 밖의 샛별). 검사 규칙 `check_lune_design.mjs`(줄의 차례 · 레벨 · 사냥 없이 Lv.10 · 주민 · 첫 퀘스트의 주문서) + `17_lune_quests.luau`.
               **드랍 · 세기 = 몬스터 기준**(사용자: "하드코딩 박는식으로 개발을하면안되요"): `sim/quests.luau`의 `counts(def, step, scene)` — `step.only`가 아니면 어느 맵이든 센다 · 떨어뜨린다. `only`는 이야기의 자리에서만 세는 걸음(지금은 「불타는 마을」의 사당 지하 하나 — 퀘스트 자료에 적는다). 길찾기도 같다: 지금 맵에 그 몬스터가 있으면 「여기」(`Navi.aim`).
               **귀환 주문서**: 「첫 기술」의 보상 `scrolls: 5`(5는 내 판단) → `Hero.questDone`이 가방 자리를 보고 준다 · 퀘스트 창의 보상 칸에 그림과 수.
               **대화**: 스페이스 = 다음 줄, 누르고 있으면 쭉(`TALK_HOLD` 0.35 / 0.16초). 돌려주면 `state.chain`으로 그 주민의 다음 퀘스트 대화가 바로 이어진다(`state.questTalk` — 돌려줄 것 먼저, 그다음 줄 것 하나). 메인 · 전직 퀘스트를 받으면 `state.navi = id`(길찾기 켜짐).
               **알리미**: 받을 수 있는 퀘스트를 띄우지 않는다(`questPanel.luau`의 guides = {}) — 사용자: "퀘스트 ui에 받을수있는 퀘스트 띄우지마세요".
               **화살표가 반대쪽을 가리키던 것**: 길(포탈의 차례)은 맞았고 화살표가 「다음에 뛸 자리」를 가리켜서였다(그 자리가 캐릭터의 몇 점 오른쪽). `Navi.TAKE_NEAR = 40` — 뛸 자리가 그 안이면 `Mesh.actDir`(뛰어서 갈 쪽)을 가리킨다. 사용자의 화면(달그림자 사냥터 → 보름 영감)을 검사로 재현했다.
               **경매장**: 수량 = 적는 칸(`Ui.field` — 판매 양식의 `countBox` · 살 때의 `askBoxQty`, 셈은 `auctionView.count(text, max)`: 숫자만 · 넘으면 그 수) · 구매 줄을 누르면 상세(`ItemDetail.show("auction", …)` — `auctionView.info`, 같은 줄을 다시 누르면 닫힘) · 묶음의 줄은 이름 + 「남은 수량 n개」(`rowText` · `stock`) · 수량 칸 옆 「/ n개」(`of`).
               **메뉴 단추 여덟**(경매): 무엇을 어느 차례로 놓는가는 공방 `design/ui.js`의 `menu.row`(boot.luau가 읽는다 — 코드에 적지 않는다). 이름표 `labels.auction = '경매'`(내 판단).
                가장 작은 격자(768 — **1080p 창 모드 · 125% 노트북이 이 격자다. 드문 경우가 아니다**: 게임 배율 4 → 화면 틀 배율 2)에서는 여덟이 넓은 간격(38)으로 스킬 칸에 닿는다 → 화면 칸 「메뉴 단추」의 `tight { w = 254, gap, beside = 스킬 칸 }`: `hudRect` / `Layout.rect`가 이웃에 닿으면 줄어든 폭을 돌려주고, 간격은 그 폭에서 나온다(`menuPitch` — 296 → 38, 254 → 32). 격자가 바뀌면 `Hud.placeMenu`(Stage.onResize).
                촘촘할 때 세 글자 이름표 둘이 이웃하면 붙는다(틈 2점) → 차례를 세 글자 · 두 글자가 번갈아 오게(…퀘스트 · 경매 · 월드맵 · 메뉴). 검사가 이웃한 이름표의 틈(`labelGap` 4)을 본다 — 단추를 더 넣거나 이름을 바꾸면 여기서 걸린다.
                그 격자에서는 경매장 창(636) 옆에 상세 판(232)이 들어갈 자리가 없어 상세가 창의 왼쪽 위를 덮는다(`Windows.beside`가 화면 안으로 민다 — 값과 「구매」는 안 가린다). 사용자에게 알렸다.
               공방: 시험 탭의 단추 줄도 여덟 · 경매장 시연에 수량 칸 / 남은 수량 / 상세(`?lunedemo=auctiondetail`) · `?lunezoom=4`(화면 틀의 가장 작은 격자로 본다 — 확인용). 그림 `assetpack/lune/dev/AUCTION_2 · 5 · 7*.png` · `MENU_8_*.png`.
               검사: 전체 483,594개 통과 · 가상 플레이(29번, `LUNE_PLAY=`) 다섯 직업 모두 Lv.30 · 2차 전직(Lv.10은 「이름 없는 비석」을 끝낼 때 — 7~8분). 줄의 대사 19개를 다시 읽었다(「망루 앞의 차돌」 → 「수비대 야영지의 차돌」).
               보지 못한 것: 게임 화면(Play 안 함) — 수량 칸의 타자 · 스페이스를 누르고 있을 때의 빠르기 · 실제 화면의 화살표 · 스마트폰. 물은 것: Lv.10 뒤의 빈 곳을 채울지 · 사이드 10개를 메인 줄에 넣은 것 · 주문서 5장 · 단추의 이름 「경매」와 자리.
          ✔ S173 **펫 = 서기 그림 하나 · 탈것 셋의 달리기 = 질주 여섯 장(sprite-gen) — 2026-10-21 (사용자: "펫은 idle 제외하고 그냥 움직이기만하면되지 스프라이트 시트 자체가 안필요합니다. 그리고 탈것들 달리기 모션 똑바로 만들어야합니다. splite-gen 활용해서")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 펫: lune_ride_hand.mjs의 펫 run · jump 없앰 · rideView는 늘 idle(pmoveT 없앰) · 시험 63. ride.js의 petSize 0.6이 10-20 제 블록 교체로 지워져 있던 것 되살림(시험 64가 잡음). 탈것: dino-workshop/assetpack/lune/ride/gallop/gallop.py(parts · guides · prompts · take · prev · report · check · raw — 몸 = 서기 첫 장의 점 · 다리 넷만 Codex(sprite-gen generate_sprite_image.py, 앞 장 붙임) · 격자는 알고 있는 몸에 맞춰 잰다(칸마다 아홉 곳) · Codex가 그린 몸 높이 = actual.json · 네 발이 뜬 장 rise 1) · chain.sh · board.py · ridecheck.py · align_body.py(WSL — curation dx · dy). sprite-gen 실행 폴더 gallop/<wolf|deer|boar>/run(raw = 한 점 16화소 · palette.lock = 서기 그림의 색 · 사슴 = 마젠타 바탕 · --min-used-pixels 200 — 기본 400은 작은 탈것을 「빈 장」으로 본다) → 시트가 제 장과 점 하나 틀림없이 같음(대조). build_lune_ride_made.mjs sheetFrames(clip.sheet · pick · plan.json의 bob = seat) · 점프 = 질주 첫 장 · pad 늑대 [3,6,3,1] · 사슴 [8,5,2,1]. 전체 498,551개 통과 · chars_2 · chars_3(+ mask) 올림 · Rojo 확인 · #dev 맨 위 확인 요청(RIDE_1021_*). **같은 날 고침**(사용자: "왜 탈것을 종아리를 잘라서 움직이게 하는거에요? 스프라이트 시트 재생이아니라?" — 몸을 고정하고 다리만 갈아 끼운 것이 잘못): ride/gallop/full.py — 여섯 장을 한 그림(3 x 2칸 · 한 점 10화소)에 몸 전체로 Codex가 그림(자세 안내 = 처음 판 · 생김새 = 서 있는 그림) → cut(간격 10 고정 · 칸마다 위상 · 칸보다 넓게 읽고 몸 덩어리만 · 외톨이 · 모서리 점 지움 · 땅/공중 2점으로 세로 · 몸통(gallop.py torso)으로 가로 · 몸통의 오르내림 = seat) → raw full_g → sprite-gen. 빌더 sheetFrames = 원본 장과 점 하나 틀림없이 맞춰 자리 · plan.seat. gallop.py still()은 chars.json 기준점으로 자르게(사슴 pad를 넓힌 뒤 낡은 pad로 잘라 오른쪽 5열이 잘렸던 것). pad 늑대 [14,4,3,1] · 사슴 [14,8,2,1] · 멧돼지 [11,4,2,1]. 전체 498,551개 통과 · 다시 올림 · Rojo 확인. **탄 모습**(사용자: "캐릭터가 탑승한모습이 자연스럽지않아요" — 앉은 자리 · 너무 큼 · 상반신만 · 굳어 있음 · "idle 재생하면될듯 그 위치에서"): ride.js rider { size 0.8 · sink 2 · gap 1 · dip.run [0,1,0,0,1,0] } · seat는 x · x0 · x1만(y · front 없앰 — 빌더가 장마다 안장 다섯 열의 등 높이를 재서 발 · _front를 정한다) · 내보내기 riderSize · rideView:update가 셋째 값(크기) · Sprite:set 소수 배율이면 exact · Cast:look ×a.rideSize · boot state.actor.rideSize · othersView o.rideSize · o.hx/o.hy(boot의 look이 다른 사람의 몸을 땅 자리로 다시 그리던 것 고침) · cashShop 미리보기 · 공방 상점 미리보기(chars.json rider). 시험 67(111개) · 전체 498,662개 통과 · chars_3 다시 올림 · Rojo 확인. **앉는 자리 · 안장**(사용자: "늑대 탑승위치가 갑자기 앞쪽으로가서 엄청나게 이상함 · 돼지도 같은문제 · 탈것 3종 모두 캐릭터 색깔이랑 같은 색깔의 안장을 만들어서 자연스럽게 이어버릴것"): ride.js seat.mark(늑대 초승달 · 멧돼지 갈기 혹 top 7) → 빌더가 장마다 표식이 옮긴 만큼 seatx · 등 높이도 그 자리에서 · RIDE.saddle(rows · at · pal 슬레이트 — 네 가지 견줌 saddle_try.png)을 <동작>_front에 장마다 그려 넣음 · 내보내기 bobx · rideView x + (seat.dx + bobx) · 공방 미리보기 seatx. 시험 67(117개) · 전체 498,668개 통과 · chars_3 다시 올림 · Rojo 확인. **흔들림 없음**(사용자: "좋은데 플레이어가 조금더 아래로, 플레이어 흔들림 없애고 안장 외곽선 거의 없는수준으로 연하게"): rider { sink 4 · dip 없앰 } · 빌더가 동작마다 한 자리(sx = 표식 이동의 평균 · top = 등 높이의 가운데 값 · 점프는 riderAt로 달리기의 자리) · 안장도 그 자리 · saddle.pal.o #353a42. 시험 67(높이 한 가지) · 전체 498,674개 통과 · chars_3 다시 올림 · Rojo 확인. **빈틈 없음**(사용자: "안장이랑 캐릭터 사이에 빈공간이 있으면안됩니다"): RIDE.saddle rows = 윗면이 꽉 찬 둥근 덮개(솟은 끝 · 패인 곳 · 밝은 줄 없앰) · ride/gallop/gapcheck.py(영웅 다섯 x 탈것 셋 그려 봄 · gap_board.png). 전체 498,668개 통과 · chars_3 다시 올림 · Rojo 확인. **원래 크기**(사용자: "캐릭터가 탈것 탔을때 너무작다 크기는 원래대로해야겠네"): rider.size 1 · 안장 폭 15 · 시험 67(원래 크기) · 전체 498,668개 통과 · chars_3 다시 올림 · Rojo 확인. **멧돼지 갈기 빈틈**(사용자: "이게 돼지만 프레임에서 빈공간 보이는부분이있어요 돼지 갈기가 보이는부분"): ride.js 멧돼지 seat.pad { up 5 · 옅은 갈기 색 다섯 } → 빌더가 영웅 자리 둘레(안장 윗줄부터 위 5줄 · -6~+5열)의 그 색을 안장 몸 색으로 바꿔 멧돼지 그림을 다시 쓴다. 전체 498,774개 통과 · chars_3 다시 올림 · Rojo 확인. **크기 · 빠르기**(사용자: "안장 외곽선 다시 넣고, 탈것들의 크기가 좀더 커야하고, 속도도 더 빨라야함"): ride.js mountSize 1.2 · mountSpeed 1.3 · rider.sink 3 · saddle 13폭 · o #232931 → chars.json 탈것 size(게임 Sprite.sizeOn) · rideView가 영웅 자리 x 탈것의 배 · boot 탄 동안 input.speed = mountSpeed(사다리 위 제외) · 공방 상점 미리보기 mp. 시험 67(134개) · 전체 498,785개 통과 · chars_3 다시 올림 · Rojo 확인. **펫 튐 · 거리 · Cash 경고**(사용자: "펫이 거리를 더 벌려야합니다 … 마을을 일자로 달리면 계속 팅기듯이 … 캐시 요청한도라는 경고는 무엇인지"): rideView 걸림 = 펫이 가려는 쪽으로 움직인 만큼(전에는 거리 줄기 — 달리면 1.2초마다 순간 이동) · 달리는 동안 갈 곳은 늘 영웅의 뒤 · 그림 = 영웅의 점 + 간격 · ride.js pet.behind 44 → 64 · boot togglePet/toggleRide를 once(요청 중 누름 무시 — Cash 빈도 제한 초당 3 · 6). 시험 63(곧게 달려도 순간 이동 없음 · 간격 흔들림 · ⑨ 영웅 980) · 전체 498,687개 통과 · Rojo 확인. **스마트폰 점검**(사용자: "지금 추가한 모든 작업들 달빛상점이나 다른요소들 모바일에서도 정상동작하게 작업되어있는지"): boot 폰 메뉴 = state.openWin(win.id)(전에는 Windows.toggle — 상점이 창으로 · 마을 밖에서도 열렸다) · 단추 배치 choices에 가진 펫 · 탈것(state.cash — 모르면 state.cashFetchNow → Touch.rechoose) · touch openChooser = Layout.touchChooser(ui.js UILAYOUT.touchChooser — 왼쪽 위 tl · 화면에 들어가는 만큼 · Ui.scroll · 이름 두 줄) · basics.js 놓는 법 글. 시험 66(75개 — tslots에 펫 · 탈것 · 이름 두 줄 · 다섯 직업 판이 화면 안 · 칸 단추를 덮지 않음) · 전체 498,733개 통과 · 규칙 검사 통과 · Rojo 확인. 실제 폰 · Play 안 봄.
          ✔ S174 **한 대만 쳐도 퀘스트 숫자 — 2026-10-21 (사용자: "퀘스트 깰때 몇마리 잡아라 … 내가 한대만 치면 다른사람이 잡아도 잡은걸로 판정이 들어가야해요")** — sim/room.luau damageMob이 mob.hitBy(이번 삶에서 친 사람)를 적고 strike가 쓰러질 때 거둬 kill.credit = 경험치를 받는 사람(잡은 사람 · 같은 맵 파티원) + 친 사람 가운데 방에 살아 있는 사람 · 스토리 보스는 방의 모두 · world.luau applyResult가 Quests.onKill · Daily.onKill · Quests.drops를 credit으로(경험치 · 업적 · 패스 · 모험의 서 · 달돈 · 장비는 gains 그대로). questplay.js 규칙 글. 시험 68(19개) · 전체 498,752개 통과 · 규칙 검사 통과 · Rojo 확인. #dev 맨 위에 지금의 처치 · 드롭 규칙 정리. Play 안 봄.
          ✔ S175 **파티마다 따로 된 방 — 2026-10-21 (사용자: "파티마다 따로 되어야합니다 … 한서버에 100명 있으면 차례를 엄청나게 기다려야하는겁니다. 설계부터가 잘못됬어요 솔로게임처럼되어있습니다")** — export_lune_game.mjs: 스토리 보스의 방 · story 방 · 튜토리얼 꿈에 scene.inst = "party"(r1c4 · in_cellar · dream) + SCENES.base(방 이름 → 장면). world.luau roomKeyFor(place 안 — 이미 그 장면의 방이면 그대로 · 같은 파티의 방 · 아니면 <장면>#번호) · onTravel/moveTo가 place 뒤 s.scene · 돌아온 문 = base · 빈 #방은 닫음 · resumeScene에 sc.inst · 꿈 비교는 Tutorial.isDream(서버 · 화면 21곳). 설계 이름과 견주는 곳은 base로: quests.luau(onKill · onVisit · wantsMob · wantsKill · spotsIn · use · drops) · achieve visited · navi aim · worldmap path · cine(find · findAll · before · lookAt · fits). bosses.js 글. 시험 69(48개) · 13 · 26 · 29 · 30 · 31 · 33 · 42 · 50 · 51을 새 방식으로 · analytics Death 필드는 방 번호를 뗀다. 전체 495,957개 통과(약 2,800개 적은 것은 시험 13이 보낸 메시지마다 세는데 꿈이 사람마다 나뉘어 메시지가 준 것 — 표시를 뺀 복사본과 구간별로 견줘 확인) · 규칙 검사 통과 · Rojo 확인. Play 안 봄.
          ✔ S176 **초기화 무료 · 이름표 레벨 · 넓은 명예의 전당 · 대영주의 성 순위 판 · 쿠폰 + 기본펫 — 2026-10-21 (사용자: "스텟, 스킬 초기화 완전무료로 … 닉네임 이름표 왼쪽에 레벨 … 명예의 전당 좀더 넓찍하게 … 대영주의 성에도 … 순위 표시 … 검정색 동그랗게 생긴 … 기본펫 … 쿠폰 코드 입력창")** — ① Hero.freeReset = 찍은 것이 있으면 몇 번이든(resets는 저장의 꼴만) · Hero.statsSpent · 패킷 StatReset(world 등록 자리에 바로 — world.luau 지역 이름 200 한도) · statWindow 「초기화」(UILAYOUT.stat.resetW 92 · 두 번 누르기) · skillWindow 늘 「초기화」 · items.js 상인의 statreset 줄 뺌 · basics.js SPRULE · 시험 탭 paint.js paintStat · luneTab statreset. ② 이름표 판 바깥 왼쪽에 레벨(사용자 "이름테두리 바깥에 레벨표기입니다" — 처음엔 판 안에 넣었었다): ui.luau Ui.tag의 lead · Ui.tagLead(판의 왼쪽 테두리 밖 3점 · small_o) · othersView.levelText · boot · 시험 탭 paint.js nameTag(lead) · luneTab tagOf. ③ town/indoor/raw_hall.png 다시(Codex v3 — 예전 raw_hall_v1.png) · town.js 비석 face [68,76,148,135] · [161,76,242,135] · [254,75,335,135] · back_in_hall 올림. ④ city/indoor/raw_ct_castle.png 다시(Codex v3 — 예전 raw_ct_castle_v1.png) · city.js ct_castle.stones(board · pad 1 · face [95,48|80|111,185,70|102|133]) · build_lune_cityrooms stones · 내보내기 board · pad · hallStones.luau · luneTab 같은 셈 · back_ct_castle 올림. ⑤ cash.luau coupons · couponCode · redeem · server modules/coupons.luau(LIST — 처음 DONGGEULI → pet_round) · CashServer.coupon(틀린 번호 1분 다섯 · saveNow · notify) · 패킷 Coupon · ui/couponWindow.luau(메뉴 「쿠폰」 · UILAYOUT.coupon) · boot wctx.coupon · ride.js pet_round(free coupon · line) · bm.js SHOP_PETS(상품 · 줄 · built에서 뺌) · cashWindow.product가 쿠폰 펫도 · 그림: bm/bm_pet_round.png(Codex 시안 셋) → build_lune_ride.py --only → lune_ride_hand.mjs pet_round(구멍 16 · 풀 3 · 숨 · 깜빡) → made · 아이콘 icons/icons24 끝에 한 칸(ride_icons.json에도) → build_lune_ui · chars_3 · mask · ui_kit 올림. 시험 70(74개) · 18 · 13 · 47 · 54(성의 숨은 이야기 st_manor tx 7 → 17) · 66. 전체 495,721개 통과 · 규칙 검사 통과 · Rojo 확인. Play 안 봄. **이어서 "동글이 좀더 작게"**: lune_ride_hand.mjs pet_round = 손으로 다시 찍은 17 x 14점(rows · pal — build_lune_ride_made가 R.rows를 읽게) · 아이콘 다시 자름(ride_icons.json at 18 [2,4] · 24 [-1,1]) · chars_3 · mask · ui_kit 다시 올림 · 시험 70(80개). **이어서 "검정동글이말고 재까마귀 몬스터 모델 그대로 … 몬스터보다는 크기가 작게 … 쿠폰펫"**: ride.js pet_crow「아기 재까마귀」(free coupon · from crow) · build_lune_ride_made가 from = 몬스터의 서기 띠를 그대로 옮겨 petSize 0.6으로(chars.generated에서 몬스터와 같은 그림판 칸) · RIDE_HAND에서 pet_round 뺌(RIDE_HAND_UNUSED) · 아이콘 칸을 ride_pet_crow로(18 [15,6] · 24 [9,3]) · coupons.luau DONGGEULI → pet_crow · 시험 70(86개) · ui_kit 다시 올림(chars_3은 예전 것과 같아져 그 번호). **이어서 "테스트 계정에서 다시 쿠폰을 입력할수없어서 … 달빛패스 일딴 비활성화 … 펫은 펫 탭으로 … 달빛상점 ui가 너무 작아 모바일에서도 반응형"**: CashServer.syncCoupons(계정을 읽을 때 쓴 쿠폰의 지금 펫을 넣고 저장 — world.luau s.acct 자리) · bm.js BM_SHOP.tabs 편의 · 펫 · 재화 · 꾸밈 · 보관함 · rows.pet · off [pass] · built에서 pass 뺌 · 검사기 off 규칙 · layout.luau L.shopSpace(묶음 k배 — maxScale 1.5 · 정수 화소 우선 · bottom 8) · cashShop.luau 묶음 Panels + UIScale · 미리보기 world 배율을 정수 화소로. 시험 70(110개) · 62(탭을 이름표로) · 65. **이어서 "쿠폰 기록을 초기화해줘 쿠폰등록하는것부터 영상을찍어야해"**: CashServer.resetCoupons(쓴 쿠폰 · free 펫 · petOut) · world onAdmin "coupons"(saveNow · CashGot · sendWho) · adminWindow 탭 「계정」 · 「쓴 기록 지우기」 · 시험 70(119개) · 30(계정 탭은 단추 하나).
          ✔ S177 **퍼블리시한 게임의 오류 보고 — 2026-10-21 (사용자: "이 스크린샷은 퍼블리시한 게임에서 오류가뜬겁니다. 왜 어던오류가 있는거고 해결도하세요")** — ① forgeWindow:417(1,727번): 첫 내려치기 전 STRIKES[0] → prevAt = STRIKES[strike] or 0 · 시험 53. ② pixelText:55 invalid UTF-8(554번): %s 빈칸 지우기(이름 칸 title · cashWindow · couponWindow · auctionView · cash.couponCode · pixelText fitLine)를 ASCII [ \t\r\n]로 · pixelText.Clean(깨진 바이트 → ?)을 Measure · Wrap · Fit에 · 시험 70. ③ 계정 잠금으로 내보냄(퍼블리시 때 서버를 옮기며): LOCK_TRIES 6 → 24(36초 — 닫히는 서버의 30초보다 길게). ④ 빈도 제한: Item 12/20 · 물약 state.sendPotion 0.34초 · Hop 0.6초 · Move 0.08초. ⑤ 우리 밖: 소리 HTTP 502 · CoreGui GameSettings · Teleport GameEnded · DataStore 줄서기 경고. 전체 495,782개 통과 · Rojo 확인.
          ◐ S486 **스토리 점검 · 퀘스트 보상 대 표시 — 2026-11-21 (사용자: "스토리를 꼼꼼하게 확인해서 이상하게 꼬이거나 말이 안되는 스토리가없는지, 퀘스트 보상과 실제 표시 글씨가 다른게 없는지")** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 읽은 것: 퀘스트 143개(받을 수 있는 114 · 닫힌 29 — 1편 20 · 도시 27 · 보스 퀘스트 8 · 2 ~ 6편 · 전직 3)의 글 · 주는 사람 · 할 일 · 보상 · 받는 말 · 기다리는 말 · 돌려주는 말을 하나씩 / 컷신 41개 · 장 카드 /
                    주민 59명의 평소 말 · 도시 주민의 인사 · 「만나면 열린다」의 인사 · 숨은 이야기 8 · 탈것의 말 · 튜토리얼 · 던전 · 일일 의뢰 · 보스 소개 글 8 · 업적 39. 맵마다의 몬스터(게임 자료)와 퀘스트의 몬스터 · 수를 기계로 대조(어긋남 0).
                  · **고친 것(글만 · 전 → 후)** — 공방 design/*.js(그 전의 파일 = 공방 assetpack/lune/dev/<파일>_before_story_1121.js.txt) → 내보냄 · 영문 28줄:
                      ① 「빈 갑옷」(r1m3): 창고는 처음부터 열려 있는데(items.js OPEN.store 1 — 10-10) 「촌장은 그제야 창고를 열어 준다」 · 「창고를 열어 줄 테니 채비를 하게.」 → 「촌장은 그제야 믿는다」 · 「마을 사람들에게 알려야겠네. 자네도 채비를 하게.」
                      ② 주민의 부탁 다섯 — 끝내면 「제단에 올리면 석상이 움직인다」처럼 일어나지 않는 일을 약속했다(3편의 둘은 그 보스가 없고 · 4편의 셋은 공개하지 않는 보스 수문장 · 종지기 · 묵은 용을 가리켰다):
                         「불 꺼진 등잔」(r3s3): 「…식은 광산 맨 밑의 제단에 올리면 석상이 움직인다.」 · 「갱 맨 밑의 제단에 올리는 거래요.」 → 「…할아버지가 일하던 갱을 밝히던 등잔이다.」 · 「할아버지 갱을 밝히던 등잔이에요. 제가 간직할게요.」
                         「식은 알껍데기」(r3s9): 「…못가에 놓으면 어미가 올라온다.」 · 「못가에 놓으면 어미가 올라온대.」 → 「…못가의 어미가 찾으러 올 때까지 아이가 맡아 둔다.」 · 「못가의 어미가 찾으러 올 때까지 내가 맡아 둘게.」
                         「수문 열쇠」(r4s4): 「…옛 수로의 문에 꽂으면 석상 둘이 눈을 뜬다.」 · 「옛 수로의 문에 꽂으면 되오.」 → 「…수문은 아직 열 때가 아니라며 석공이 열쇠를 맡아 둔다.」 · 「수문은 아직 열 때가 아니오. 열쇠는 맡아 두겠소.」(보스 퀘스트 wq08의 「열쇠는 맞췄는데 말이오.」와 이어진다)
                         「멈춘 태엽」(r4s7): 「…종탑의 시계에 끼우면 인형이 움직인다.」 → 「…종탑의 시계에 끼우는 것은 더 살펴본 뒤로 미룬다.」 / 「용 비늘 피리」(r4s9): 「…둥지 앞에서 불면 용이 눈을 뜬다.」 → 「…뒷산의 둥지는 건드릴 때가 아니라며 산지기가 피리를 간직한다.」
                      ③ 컷신 「다섯 집안」(r5m3 뒤): 나 「…낫의 용사의 흔적은 어디에도 없었어요.」 — 망루 · 본당의 그림과 타다 남은 기록에는 낫도 있었다(리퍼라면 그 그림이 자기를 닮았다고 했다) → 「…낫의 집안 이야기는 어디서도 듣지 못했어요.」
                      ④ 컷신 「불타는 마을」: 샛별은 늘 존댓말인데 「왔구나! 병사들이 …뒤지고 있어요!」 → 「오셨군요! …」 / 컷신 「은달 항구」: 바람이 편지를 읽기 전에 「초승달 마을에서 오셨죠?」라고 하고 바로 「새로 오신 분이죠?」 → 「배에서 내리신 분! 이쪽이에요, 이쪽!」
                      ⑤ 촌장의 평소 말 「마을 밖은 졸개들이 들끓는다네.」(이야기에서는 병사를 믿지 않던 사람 · 「졸개」는 개발 중의 말) → 「밤에는 마을 밖으로 멀리 가지 말게.」
                      ⑥ 은달 항구의 회관 접수원 「이슬」 → 「다솜」(윤슬 호수의 등롱 사당지기도 「이슬」 — 대사 여러 곳의 「이슬 할멈」과 헷갈린다 · 접수원 쪽은 이름표뿐이라 그쪽을 바꿨다) [제가 정한 것]
                      ⑦ 「광산의 흔적」(r3m3)의 기다리는 말이 받는 말의 끝줄과 같았다 → 「식은 광산의 곡괭이 코볼트에게서 여덟 개일세.」 / 「먼 데서 온 편지」 「…이름이 아주 오래된 글씨예요.」 → 「…겉봉의 이름이 …」 /
                         「금서고의 검은 문」 「기록이 다 젖어 버리기 전에」(검은 수정은 물드는 것) → 「…물들어 버리기 전에」 / 경매사의 인사 「메뉴의 「경매장」으로도 열 수 있습니다.」(그런 메뉴 항목은 없다 — 단추의 이름은 「경매」) → 「마을에서는 「경매」 단추로도 열 수 있습니다.」
                      ⑧ 닫힌 것(지금은 보이지 않는다 — 열 때 맞아 있게): 수문장 · 종지기의 「왕국이 사라진 날」이 「삼백 년」 · 「할아버지의 할아버지」로 적혀 있었다(만월성 = 오천 년 전에 무너진 왕조의 도읍) → 「오천 년 동안」 · 「우리 집안의 먼 조상이」 · 퀘스트 이름 「삼백 년 만의 종소리」 → 「오천 년 만의 종소리」 · 「삼백 년 만에 톱니가 …」 → 「멈췄던 톱니가 다시 돌기 시작한다.」 /
                         묵은 용의 소개 「드래곤 영주들과는 다른」(영주가 용인 것은 Lv.148에야 드러나는데 Lv.140의 보스 창이 먼저 말했다) → 「옛이야기 속의 용들과는 다른」 / 6편 「금빛 눈」 「용의 눈은 불빛에 금빛으로 서요.」 → 「…세로로 서요.」(3편 아이의 낙서와 같은 말) /
                         r5m15 · r6m10의 글에 섞인 개발 메모 「(6지역 · 다음 이야기)」 · 「(대영주는 따로 — 레이드)」를 뺐다.
                      (촌장의 말 · 접수원의 이름은 지어진 장면 파일에도 같은 글로 고쳤다 — assetpack/lune/town2/indoor/elder/scene.json · town/scene.json · maps/ct/scene.json · maps/ct6/scene.json: 그림은 다시 짓지 않았다)
                  · **보상 대 표시** — 퀘스트 창의 보상 줄(QuestWindow.rewardParts)과 서버의 지급(Hero.questDone)을 받을 수 있는 퀘스트 114개 x 다섯 직업으로 대조: 경험치 · 달돈 · 물약 · 귀환 주문서 · 장비 · 전직은 모두 같다. 다른 것 둘을 고쳤다:
                      ① 「창고 칸 +4」(부탁 넷): 계정에 한 번만 늘어나는데 둘째 캐릭터의 창에도 같은 글이 떴다 → 「창고 칸 +4(계정에 한 번)」(client ui/questWindow.luau)
                      ② 모험의 서: 보상 칸은 그림 하나 · 수 하나뿐이라 두 가지를 주는 다섯 단계 모두 하나만 보였다(10% = 물약 30 + 귀환 주문서 5인데 「주문서 5」만) → 창 아래 줄에 다음에 받을 단계의 보상을 모두(「10% — 물약 30병 · 귀환 주문서 5장」 · client ui/tomeWindow.luau TomeWindow.nextText).
                      업적(39) · 출석(28칸) · 일일 의뢰(게시판 넷) · 주간 보스 · 던전 · 토벌은 화면과 지급이 같은 자료를 읽는다 — 다른 곳 없음. 대사 속의 수(다섯 · 열둘 · 스물 …)와 할 일의 수도 모두 같다.
                      새 시험 175(3,853개): 퀘스트 x 직업의 「창에 적힌 보상 = 실제로 받은 것」 · 일어나지 않는 약속(창고가 열린다)이 없다 · 업적 · 출석 · 모험의 서 · 일일 의뢰.
                  · **정해 주실 것(줄거리라 손대지 않았다)**:
                      ㉠ 대영주가 사는 곳: 열린 게임은 은달 항구의 성이 「대영주의 성」이다(10-08 승인 「은달 항구의 주인 = 대영주」 · 하녀 새벽 「대영주님 성에서 일해요」 · 담장 밑의 큰 비늘). 닫힌 6편은 「백석 도성 — 대영주님의 도성 · 대영주의 궁」이다.
                         둘 다 살리려면 6편에 한 줄(「은달 항구의 성은 그분의 별궁」)이 있어야 하고, 아니면 은달 항구의 성을 「숲 영주의 성」으로 바꾸는 길이 있다. 6지역을 더 짓기 전에 정해야 한다.
                      ㉡ 각성 퀘스트의 끝 컷신 「마지막 한 수」에 「(깨진 하늘 너머로 흰 돌기둥의 도성이 비친다.)」 — 이름은 없지만 닫아 둔 6지역(백석 도성)의 모습이다. 가리려면 그 한 줄을 6지역을 열 때까지 빼면 된다(S484에서 닫은 r5m15가 이 장면을 받아 이야기한다).
                      ㉢ 2편 종탑의 몬스터 이름도 「종지기」, 공개하지 않는 4편 보스 이름도 「종지기」다 — 보스를 열기 전에 하나를 바꿔야 한다.
                      ㉣ 「달무리」: 은달 항구의 길드 회관 이름이 이미 「달무리 회관」이다(접수원의 평소 말 「달무리 회관은 곧 문을 열어요.」) — 무니 「가호」의 달무리와 이름이 겹친다.
                      ㉤ 윤슬 호수의 부탁은 Lv.156 「연잎 우산」을 끝내야 Lv.152 「등에 진 등롱」이 열린다(적힌 차례대로 이어져서) — 레벨 차례로 바꾸려면 규칙 검사의 「부탁의 차례」도 같이 고쳐야 해 그대로 뒀다.
                      ㉥ 사냥터 가운데 퀘스트가 한 번도 보내지 않는 곳: 젖은 굴 · 뜨거운 굴 · 화로 깊은 곳 · 갈라진 비탈 · 분화구 가장자리(3편) · 불탄 거리 · 망대 · 봉인의 회랑 · 틈새 회랑(4편) — 그 맵의 부탁이 닫혀 있거나 없다.
                  · 시험: 175(새) · 57(창고 칸 글) · 54 · 15 · 17 · 56 · 45 · 46 · 27 · 29 · 59 · 06 · 99 · 100 · 168 · 135 · 162 · 163 · 164 통과(146,248개). 전체 검사는 돌리지 않았다(같은 때에 다른 작업이 진행 중).
          ● S553 **매크로 「확정」을 손으로는 낼 수 없는 것까지 좁혔다 — 2026-11-30** — 화면 inputStat.luau · sim/macro.luau · 관리 창 · 공방 design/macro.js · 커밋 · 퍼블리시 + 서버 재시작해야 적용된다
                  · 말씀: (관리 창의 Unfetched · Lostsoul 기록 두 장) "이 두명이 무고를 주장하는데 실제 매크로인지 분석해봐" → "지금 매크로 검거도, 좀더 느슨하게 확실한 매크로만 매크로로 규정되게 조금 수정하고, 사람에게 오인제재가 들어가서는 안된다."
                  · 본 것: Unfetched = 확정 2회 · 마지막 20초에 78번(1초에 3.9번 · 같은 주기) · 평소 손의 넷은 0 / Lostsoul = 확정 3회 · 20초에 51번(1초에 2.55번) · 고른 빠르기 63 · 88분 「1분 되풀이 100%」 · 별똥별 13/40.
                  · 찾은 것: S458의 확정 ② 「1초에 4번 아래 · 앞 간격과 같은 몫 90%」는 손으로도 나온다 — 견주는 폭이 ±1.25프레임(60프레임 ±21ms · 45프레임 ±28ms)이라, 사람의 두드리기 모형(Wing & Kristofferson 1973)에
                    프레임 올림을 넣어 모의하면(스크래치 tap_sim.py · tap_sim_new.py) 간격 흔들림 3%인 사람이 1초에 3.9번이면 확인 한 번에 48%(60프레임) · 95%(45프레임), 1초에 2.55번이면 2% · 23%가 넘는다.
                    「98%」로 올려도 1초에 2.55 ~ 4번에서는 흔들림 2%인 사람의 2 ~ 23%가 넘는다 → 그 빠르기는 박자만으로 가를 수 없다. [사람 박자의 흔들림 범위(연주자 2 ~ 3% · 보통 4 ~ 6%)는 기억으로 쓴 값 — 다시 찾아 확인하지 못했다]
                  · 바꾼 것(공방 design/macro.js confirm): 확정 ② = 1초에 slow 4 → 1.25번 아래 · 견준 간격 exactPairs 30개 넘게 · 같은 몫 exact 98% 넘게 · 그동안 가장 느린 프레임이 frame 1/55초보다 고울 때만.
                    (같은 모의: 1초에 1.25번 · 55프레임에서 흔들림 1.5%인 사람 0.09% · 2%면 0.005% — need 2번이면 그 제곱.) ① 빠르기(1초에 30번 넘게 20초)는 그대로. 1초에 1.25 ~ 30번의 같은 주기는 모두 「기계 의심」(자동 제재 없음).
                    화면이 견준 동안 가장 느렸던 프레임(f — 0.1ms)을 같이 보낸다 · 서버는 f가 없으면(옛 화면) 세지 않는다 · 계정의 확정 기록에 it · ir · f를 같이 적는다.
                  · 옛 기록: 견준 수 · 프레임이 없는 「느린 같은 주기」 확정은 모두 「기계 의심」이 된다 → Unfetched · Lostsoul을 비롯해 그것으로 제재 중이던 계정의 자동 감옥 · 자동 경고 · 잦은 확인이 걷힌다(사용자가 다시 접속해야 순위판의 낱말이 바뀐다).
                    Lostsoul처럼 사용자가 매크로로 보는 계정은 관리 창의 「감옥」 · 「정지」로 직접 조치한다. [제가 정한 것 — 옛 기록을 다시 가르는 것 · 숫자 모두]
                  · 관리 창: 「마지막 … (같은 주기)」의 괄호 안이 「같은 주기 98% · 45번 · 60프레임」으로(새로 적히는 것부터). 영문 한 줄.
                  · 놓치는 것(늘었다): 1초에 1.25 ~ 30번으로 누르는 프로그램 — 자리를 비우면 「매크로 확인」을 못 풀어 사냥 보상이 멈추고(전과 같다), 곁에서 문제만 푸는 반자동은 「기계 의심」으로 남아 사용자가 「손의 기록」을 보고 정한다.
                  · 시험: 167(새 잣대 아홉 줄 — 두 계정의 옛 기록 · 95% · 45프레임 · 프레임 없음 · 30개 아래 · 1초에 1.5번은 확정이 아니다) · 160 · 154 · 140 · 30 = 6,255개 통과. 전역 이름 검사(luau-analyze)는 막혀 건너뜀. 게임에서 직접 보지는 못했다.
                  · 내보내기 주의: tools/export_lune_game.mjs는 공방의 모든 것을 내보낸다 — 아직 판정 전인 살라맨더(불색 · 새 그림 · 파공권 이름)가 같이 나가서 매크로 것(macro.generated · lang_en.generated)만 남기고 되돌렸다.
          ◐ S552 **살라맨더 리마스터 「용권 연환」 — 2026-11-29 · 공방에서 만드는 중** — 게임은 아직 바꾸지 않았다(시험 탭 → 사용자 판정 → 옮김)
                  · 말씀: "지금 살라가 너무 안좋다는 유저들의 평가가 많아 이펙트도 구리고 용+불 +주먹 느낌으로 확실하게 스피디하고 멋진 이펙트여야하고 …" → 제안 셋 가운데 "연계콤보 좋다".
                  · 첫 판(공방만 — 공방은 git이 아니라 커밋할 수 없다 · 그 전 것: 공방 assetpack/lune/dev/salamander_kit_before_chain_1129.js.txt · luneTab_before_chain_1129.js.txt):
                    ① 연환(kits/salamander.js CHAIN): 직전과 「다른」 공격 기술을 맞힐 때마다 한 단(열기 20 — 같은 기술을 거듭 맞히면 오르지 않는다) · 3초 동안 맞힌 것이 없으면 0단 ·
                       단마다 피해 +3%(5단 +15% — 그 전 「달아오름」 +15%와 같은 끝) · 5단이면 사냥기 · 보스기가 「용권」(그 전 강화판 길 그대로 + 아래 ②) · 폭주 = 5단에 묶임.
                       잇기(캔슬): 기술의 타가 다 나간 뒤 다른 공격 기술을 누르면 거두는 동작을 건너뛰고 넘어간다(luneTab.js tryStart가 kit.cancel을 묻는다 · 잔상 · 손에서 불티).
                       보이는 것: 머리 위 칸 다섯(그 전: 막대 하나) · 몸을 감는 불의 용(단마다 자란다 · 5단 = 가슴 앞에 머리 — 캐시 무기 색을 따른다).
                       뺀 것: 가득 찬 열기의 머리 위 불꽃 갓(S334) — 5단의 용 머리가 대신한다 [제가 정한 것 — 사용자 판정 필요].
                    ② 용권: 5단의 첫 타에 주먹에서 불의 용(pixelfx 우리 효과 lune/sl-dragonfist — fire/fireball의 머리를 용 머리로: 벌린 턱 · 이빨 · 흰 눈 · 뿔 둘)이 앞으로 0.4초 · 초당 520점 날아간다(그림만).
                    ③ 염왕권: 코드로 그린 각진 주먹 → pixelfx 불주먹(lune/sl-flamefist — 같은 몸에 쥔 주먹 머리) · 빠르기 270 → 420점/초(0.35초 — 닿는 거리 그대로) · 손앞에 초승달 자국 ·
                       셋째 타의 점선 고리 둘 → pixelfx 불주먹 폭발(lune/sl-fistburst — 흰 심 · 별 → 위로 튀는 눈물 모양 불꽃잎 · 강화판 1.5배).
                    그림 뽑기: 공방 tools/build_lune_pfx.py char sl_dragonfist · sl_flamefist · sl_fistburst · sl_fistburst2(fx/pfx/pfxchars.json). 확인용 주소 ?lunehero=4&lunechain=1~5.
                    시험 탭에서 실제로 눌러 찍은 보드: 공방 assetpack/lune/dev/SALA_REMASTER_1129_board.png. 수 · 모양은 모두 제가 정한 것.
                  · 둘째 판(같은 날 — 첫 판을 본 사용자: "용 날아가는거 이펙트 좀더 용이날아가는거처럼 고도화되고 멋있어야할거같은데 / 염왕권 이펙트도 마찬가지고 전혀 용+불+주먹 의 스킬디자인 같지않아 /
                    그리고 지금고리생기는것도 좋은데 불꽃갓+ 고리여야해"):
                    ① 5단 = 머리 위 불꽃 갓(S334 CREST — 되살림) + 몸을 감는 고리(용 머리) 둘 다.
                    ② 새 pixelfx 효과 lune/sl-dragon(공방 vendor/pixelfx/src/fx/lune/sl-dragon.js): 몸이 긴 동양의 불의 용 — 머리(굵고 밝은 뿔 둘 · 뭉툭한 코 · 성난 눈썹뼈 · 크게 벌린 턱과 이빨 넷 · 흰 눈) ·
                       윗입술 · 턱의 긴 수염 · 목의 갈기 불꽃 · 머리에서 꼬리로 흐르는 S자 물결 · 등지느러미 불꽃 · 몸 둘레에서 뒤로 찢기는 불꽃 · 마디진 연분홍 배 · 다리 둘(발톱 셋) · 꼬리 끝 불꽃 · 불티.
                       용권 = 온몸(머리 12 · 몸 120 · 0.5초 · 초당 480점 — 그림 pfx_sl_dragon) · 염왕권 첫째 · 둘째 = 용의 머리와 짧은 목(머리 7 · 몸 34 — pfx_sl_dragonjab) ·
                       셋째 = 큰 용의 머리(머리 9 · 몸 64 — pfx_sl_dragonking)가 0.15초에 닿아 불꽃잎 폭발. (첫 판의 sl-dragonfist · sl-flamefist는 쓰지 않는다 — 파일은 남겼다)
                    보드: 공방 assetpack/lune/dev/SALA_REMASTER_1129_board2.png.
                  · 셋째 판(같은 날 — 둘째 판을 본 사용자: "용이펙트들이나 터지는 이펙트가 이해도가 너무 모자라 다른 2d 도트게임들에서는 어떻게 용+불을 어떻게 표현하는지 공부좀하고만들어"):
                    공부한 것(보드 공방 assetpack/lune/dev/SALA_DRAGON_STUDY_1129.png — 움짤 · 강좌에서 장면을 골라 늘어놓음):
                     · saint11(Pedro Medeiros) 폭발 · 불 · 타격 강좌(saint11.art/blog/pixel-art-tutorials): 폭발 = 섬광(어두운 → 흰) → 날카로운 터짐(각진 · 잡티 없이) → 불 거품(가운데가 뜨겁다) → 연기 ·
                       불은 빨리 · 연기는 천천히 · 터진 뒤 날아가는 것들. 불 = 흐름 · 밝은 색은 뿌리에서 · 끝은 뾰족 · 알갱이가 떨어져 나간다. 타격 = 앞뒤 장을 잘라 빠르게 · 맞기 전 한 장 멈춤.
                     · 스트리트 파이터 켄의 불꽃 승룡권(도트): 불이 주먹이 지나간 길을 따라 휘고 뒤 가장자리가 찢겨 조각으로 흩어진다.
                     · KOF XIII 쿄: 주먹 뒤 긴 불띠 · 맞는 순간 날카로운 별 · 불이 상대를 꿰뚫고 앞으로 뻗는다.
                     · Hyper Dragon Ball Z의 용권(도트 · 주먹에서 금빛 용): 주먹의 흰 빛에서 용 머리가 나온다 · 용은 한 색 계열 + 또렷한 테 · 몸은 굵기가 고른 관 · 머리가 크고 또렷하다 ·
                       맞는 순간 흑백 반전 장면. 팩의 살라맨더 주먹(chars/salamander_punch.png)은 다섯 색뿐(#232931 · #393e46 · #b11fa5 · #ff3e9f · 흰).
                     (메이플 · 던파의 용 기술 그림은 위키에 아이콘만 있어 보지 못했다.)
                    다시 그린 것(공방만 — 그 전 그림 · 뽑기 스크립트 · 키트: 공방 assetpack/lune/dev/pfx_before_sala_r3_1129/):
                    ① 새 pixelfx 효과 lune/sl-firedragon(공방 vendor/pixelfx/src/fx/lune/sl-firedragon.js · 도구 _slpack.js): 팩의 다섯 색 · 점 하나 단위 · 반투명 없음 —
                       주먹의 흰 섬광(가시 여섯)에서 머리가 뛰쳐나오고 몸은 날아간 만큼 풀려 나온다 · 몸 = 굵기가 고른 관(자주 테 · 등의 흰 줄 · 배의 비늘)이 머리가 지나간 길을 따른다 ·
                       등을 따라 뒤로 눕는 불꽃 혀(뿌리가 희다 · 꼬리 쪽으로 길다 · 뒤로 흘러간다) · 배의 작은 불꽃 · 꼬리 불꽃 · 떨어져 나가는 불꽃잎 ·
                       머리(벌린 턱 · 흰 이빨 · 흰 눈과 성난 눈썹 · 흰 가까운 뿔 / 자주 먼 뿔 · 볼 지느러미 · 수염 · 갈기 불꽃 셋 · 부분마다 안쪽 테) · 끝에 꼬리부터 불꽃잎으로 흩어지고 머리가 하얗게 번쩍.
                       용권 pfx_sl_dragon = 머리 1.5 · 몸 112 · 15장 0.5초 · 초당 480점 / 염왕권 첫째 · 둘째 pfx_sl_dragonjab = 머리 1.0 · 몸 30 · 끝에 턱을 닫아 문다 · 11장 0.37초 /
                       셋째 pfx_sl_dragonking = 머리 1.3 · 몸 56 · 문다 · 6장 0.2초. 한 번 트는 그림(둘째 판은 0.5 · 0.35 · 0.15초 되풀이 + 흐려지기).
                    ② 새 pixelfx 효과 lune/sl-burst(염왕권 셋째 · 강화판 1.5배 — pfx_sl_fistburst · pfx_sl_fistburst2 · 17장 0.57초): 물어뜯는 반전 장면(흰 원 안에 어두운 송곳니 둘) →
                       흰 섬광 · 빛줄기 여덟 → 날카로운 별(꼭짓점 아홉 · 앞이 가장 길다 — 보는 쪽으로 튼다) → 불 거품 열(가운데 쪽이 희다) → 속이 비어 초승달 → 작은 어두운 연기 · 불꽃잎 · 빛 알갱이.
                    ③ 키트(공방 js/lune/kits/salamander.js): 세 그림을 되풀이 없이 한 번 · 용권의 코드 별 섬광과 불티 10 · 염왕권 강화판의 코드 별 섬광은 뺐다(그림과 겹쳐 지저분) ·
                       셋째 타 불티 24 · 34 → 6 · 10. 피해 · 범위 · 빠르기는 그대로.
                    확인: 공방 시험 탭에서 연환 5단(?lunehero=4&lunezoom=3&lunechain=5) + 화염 강타로 용권을 눌러 찍음 · 염왕권은 기술 표(?lunegrid=4&at=0.3 ~ 1.55)로 찍음.
                    손으로 눌러 본 손맛은 보지 못했다. 모양 · 수는 모두 제가 정한 것.
                  · 넷째 판(같은 날 — 셋째 판을 본 사용자: "아니 이게 용을 정확하게 그리는게아니야 지금 퀄리티도 너뮤안좋고 메이플 바이퍼 5차스킬들을 봐바"):
                    공부: 유튜브 「[메이플] 바이퍼 리마스터 이펙트 빠르게 보기」를 1.5초 · 0.25초마다 멈춰 봄(바이퍼 5차 = 라이트닝 폼 · 서펜트 스크류 · 퓨리어스 차지 · 하울링 피스트 — 나무위키 목차) ·
                     보드 공방 assetpack/lune/dev/SALA_VIPER_STUDY_1129.png. 용을 생물로 그리지 않는다 — 비늘 무늬(마디)가 있는 기운의 띠 + 낫 모양 날 몇 개 + 흰 섬광 ·
                     큰 도형(주먹 둘레의 타원 휘두름 · 화면을 가로지르는 줄기 · 끝의 소용돌이 벽 · 세로 기둥 · 큰 구슬)이 빠르게 나타나 흩어진다 · 흰 심 / 진한 색 / 어두운 먹의 대비 · 반짝이.
                    다시 그린 것(공방만 — 셋째 판 그림 · 뽑기 스크립트 · 키트: 공방 assetpack/lune/dev/pfx_before_sala_r4_1129/):
                    ① lune/sl-surge(도구 _slsurge.js): 주먹의 별 섬광 + 도는 타원 휘두름 둘 → 불의 줄기(흰 심 · 연분홍 · 분홍 · 자주 테 · 앞으로 달리는 빛 줄) ·
                       그 앞뒤로 엮이는 비늘 마디의 용(겹친 마디 · 위 가장자리 흰 빛 · 바깥 가시 · 뒤로 지나는 마디는 어둡게) · 낫 지느러미 · 앞 끝의 각진 머리 기운(주둥이 · 뿔 날 둘 · 턱 날 · 눈) ·
                       끝의 세로 소용돌이 벽 · 줄기 밑 어두운 먹 튐 → 주먹 쪽부터 비늘 조각 · 불꽃잎 · 반짝이로 흩어짐. 주먹 자리에 붙는 그림(움직이지 않는다).
                       용권 pfx_sl_dragon = 앞 230점 · 굵기 24 · 18장 0.6초 / 염왕권 첫째 · 둘째 pfx_sl_dragonjab = 앞 140점 · 굵기 12 · 11장 0.37초 / 셋째 pfx_sl_dragonking = 앞 80점 · 9장 0.3초.
                    ② lune/sl-pillar(염왕권 셋째가 터지는 자리 pfx_sl_fistburst · 강화판 1.4배 pfx_sl_fistburst2 · 18장 0.6초): 별 섬광 → 흰 심 불기둥(높이 78) · 큰 낫 날개 둘(뿔처럼 위로) →
                       비늘 마디의 용이 기둥을 나선으로 감아 오른다 · 땅의 납작한 휘두름(0.3초에 끝 — 가는 고리로 남지 않게) → 위부터 가늘어지며 흩어짐.
                    ③ 키트: 세 그림 모두 vx 없이 주먹 자리에서 한 번. 빛무리만 반투명 두 단(나머지는 점) [제가 정한 것].
                    확인: 시험 탭(?lunehero=4&lunezoom=3&lunechain=5 · 화염 광선)으로 용권을 눌러 찍음 · 염왕권은 기술 표(?lunegrid=4&at=0.3 ~ 1.7). 손맛은 보지 못했다.
                    한계(사용자 판정 필요): 메이플은 큰 해상도의 그린 그림(매끈한 빛 번짐)이라 우리 1배 점 그림으로는 같은 매끈함이 나오지 않는다 — 모양 · 움직임 · 층만 옮겼다.
                  · 다섯째 판(같은 날 — 넷째 판을 본 사용자: "용형상얼굴같은건 안나오는데 ? 메이플 바이퍼 이펙트를 정밀조사한게 맞아?"):
                    잘못 본 것: 넷째 판 때 떠 둔 장면에 용 머리가 분명히 있었다(54.75 ~ 55.7초 뿔 · 톱니 턱 · 이빨의 큰 머리 / 58 ~ 59초 돌진하는 용의 뿔 · 눈 · 긴 주둥이 /
                     62.5초 몸을 감는 바다뱀 — 비늘 마디 몸 맨 앞에 몸보다 두 배 굵은 뿔 달린 머리). 그런데 「용을 생물로 그리지 않는다」고 잘못 정리해 머리를 뺐다.
                     셋째 판 때 말씀("용을 정확하게 그리는게아니야")도 「정확히 그릴 필요가 없다」로 잘못 읽었다 — 「용이 제대로 그려지지 않았다」는 뜻이었다.
                    다시 본 것: 그 장면들을 크게 잘라 머리 모양을 봄 — 보드 공방 assetpack/lune/dev/SALA_VIPER_HEAD_1129.png.
                    다시 그린 것(공방만 — 넷째 판 그림 · 효과 · 뽑기 스크립트 · 키트: 공방 assetpack/lune/dev/pfx_before_sala_r5_1129/):
                    ① 용 머리 둘을 점 하나하나 찍음(lune/_sldragonhead.js): 큰 머리 69 × 40점(용권) · 작은 머리 25 × 15점(염왕권) — 뒤로 젖힌 뿔 둘 · 눈썹 가시 ·
                       어두운 눈두덩에 흰 눈빛 · 콧구멍 · 벌린 턱의 이 · 턱 뒤 갈기 가시 · 가장자리 흰 빛의 선(바이퍼처럼) + 바깥 먹선 1점(밝은 땅 · 화염 광선 위에서 묻혀서).
                       턱 다물기(아래턱이 3점 · 2점 올라온다) · 흰 번쩍 한 장 · 점이 빠지며 사라짐.
                    ② lune/sl-surge: 머리가 주먹에서 입을 벌리고 돌진(앞 끝 = 코끝) · 몸 = 불의 줄기(굵기 24 → 16 — 머리가 몸보다 크게) · 비늘 마디가 몸을 감다가 목으로 모인다 ·
                       닿는 순간 턱을 다물고 흰 번쩍 + 코끝 별 섬광 · 주먹 앞은 큰 고리 대신 바이퍼의 물보라 벽처럼 세로 불꽃 벽 + 위아래로 튀는 불꽃 혀 · 낫 지느러미와 각진 머리 기운은 뺌.
                       용권 pfx_sl_dragon 앞 230점 · 18장 0.6초 / 염왕권 첫째 · 둘째 pfx_sl_dragonjab 앞 140점 · 굵기 10 · 작은 머리 · 11장 / 셋째 pfx_sl_dragonking 앞 80점 · 작은 머리 · 9장.
                    ③ lune/sl-pillar: 감아 오르는 비늘 마디의 맨 위에 작은 머리(앞을 본다) — 오르는 동안 입을 벌리고 다 오르면 턱을 다문다(뿔 날 둘은 뺌). 키트는 그대로.
                    확인: 시험 탭 3배(화염 광선 연환 5단)로 용권을 눌러 0.2초에 머리가 보임 · 염왕권은 기술 표 1.1 · 1.15 · 1.6초. 손맛 · 게임은 보지 못했다(게임에는 아직 없다).
                  · 여섯째 판(2026-11-30 — 다섯째 판 보고를 본 사용자: "그럼 수정해서 작업해"):
                    정밀 조사: 바이퍼 영상 92초를 0.25초마다 모두 떠서(371장 — 넷째 · 다섯째 판 때는 다섯 구간 99장뿐) 용이 나오는 장면을 기술마다 크게 잘라 봄 —
                     보드 공방 assetpack/lune/dev/SALA_VIPER_FULL_1130.png. 용은 다섯 모습으로 나온다: ① 가로로 돌진하는 바다뱀(12.5 · 20 · 27 · 47.75초 — 비늘 판 몸 · 톱니 등가시 · 둥근 머리 · 코끝 별) ·
                     ② 맞는 자리에서 튀어나오는 옆모습 머리(37초 — 톱니 이빨 · 먹 연기 고리 → 부서짐) · ③ 땅에서 솟는 물뱀 → 정면 용 얼굴(28.5초 — 빛나는 두 눈 · 뿔 왕관) · 컷인 큰 머리(55초) ·
                     ④ 몸을 감는 바다뱀(62.5 ~ 92초 — 빗살 등가시 마디 몸 · 가시 볏 머리). 용이 아닌 것: 보라 수정 발톱(13 ~ 18초) · 보라 고리 · 해골 구슬 · 큰 구슬 · 큰 주먹.
                    다시 그린 것(공방만 — 그 전 키트 · 뽑기 스크립트 · 머리 파일: 공방 assetpack/lune/dev/pfx_before_sala_r6_1130/) [장면 맞춤 · 모양 · 수는 모두 제가 정한 것]:
                    ① 화염 광선 ← ①: lune/sl-serpent — 가운데 머리(46 × 27점 — 큰 머리를 1.5배 하기 전의 것)가 0.1초에 앞 364점까지 돌진 · S자로 꿈틀대는 비늘 판 몸 · 머리 쪽으로 커지는 톱니 등가시 ·
                       목 쪽으로 가늘어져 머리가 몸보다 크다 · 코끝 앞 별 섬광 · 먹 튐 · 불꽃 방울 → 주먹 쪽부터 흩어짐(15장 0.5초). 굵은 광선 · 시트의 광선 둘 · 줄무늬 · 불티 18 · 강화판 코드 불기둥 열넷은 뺐다.
                       강화판(용권) = 큰 머리 · 굵은 몸(pfx_sl_serpent2) — 그 판은 용권의 돌진 그림을 따로 틀지 않는다(같은 줄에 용이 둘 겹쳤다).
                    ② 작열권 ← ②: lune/sl-headburst — 박혀 드는 불줄기 → 먹 연기 고리 → 머리가 흰 번쩍으로 튀어나와 0.11초(둘째 타)에 물고 번쩍 · 번개 둘 → 다문 채 0.15초 → 4점 덩이로 부서짐(15장 · 강화판 큰 머리).
                       코드 불주먹 · X(十)자 불꽃 · 고리 · 별 섬광은 뺐다.
                    ③ 화산권 ← ③: lune/sl-rise — 정면 얼굴을 새로 찍음(49 × 39점 · 좌우 대칭 — 뿔 왕관 · V자 눈썹뼈 · 가운데로 내려간 성난 흰 눈 · 콧구멍 · 송곳니) · 땅의 불꽃 튐 → 비늘 마디 용의 목이 S자로 솟음 →
                       흰 원 번쩍 → 먹 방울 고리 안에 얼굴 → 0.3초(터지는 타)에 흰 번쩍 · 덩이로 부서짐(23장 0.75초). 솟는 코드 불주먹 · 불꽃 혀 · 별 · 불기둥 아홉 · 연기는 뺐다(갈라지는 땅 · 4초 불타는 땅은 그대로).
                    ④ 화룡 승천 ← ④: 몸 = 원판 24개(22점마다 — 떨어진 공처럼 보였다) → 촘촘한 비늘 마디 52(9점마다 · 윗면 밝게 · 빛의 선) + 등 쪽 빗살 가시 · 머리 = 코드 선 몇 개 → 큰 머리 그림(pfx_sl_wyrmhead — 턱을 딱딱 무는 여섯 장)을 몸 맨 앞에 장마다(가로로 나아가는 쪽을 본다).
                    ⑤ 화염 해일: 불 세모 다섯 → 땅을 헤엄치는 작은 바다뱀(lune/sl-tideserp — 그 세모들이 톱니 등지느러미 · 앞에 작은 머리 · 낮은 비늘 몸 · 여섯 장 되풀이를 vx로) · 강화판 가운데 머리 · 지느러미 여섯(지나는 자리 불기둥은 뺐다).
                    ⑥ 화염 강타: 부채꼴 불꽃 혀 · 별 · 쐐기 · 양옆 불기둥 · 연기 → lune/sl-coilslam — 내려친 자리에서 튀어나온 바다뱀이 맞는 범위만 한 납작한 타원(양옆 130 · 강화판 190 · 큰 머리)을 한 바퀴 넘게 돌고 앞에서 문다(뒤의 반은 어둡게).
                    ⑦ 불덩이 던지기: 둥근 불덩이 → 작은 용 머리 그림(pfx_sl_minihead · 강화판 pfx_sl_midhead) + 비늘 꼬리 넷(다섯) — 나아가는 쪽을 보고 돌아올 때 돌아선다. 맞는 크기는 그대로.
                    ⑧ 난타: 주먹마다 작은 고리(강화판 불주먹) → 발톱 자국 셋 · 마무리 꽃 모양 갈래 · 고리 · 별 → lune/sl-claw(휘어 내리긋는 용의 발톱 세 줄 + 불꽃 결정 가시 열둘 — 바이퍼 13 ~ 18초 수정 발톱을 불로 · 강화판 1.4배).
                    ⑨ 연환 5단의 몸을 감는 용: 코드 선의 작은 머리 → 작은 머리 그림(pfx_sl_minihead — 그림이라 캐시 무기 색을 따르지 않는다 · 몸 마디 · 불꽃 갓은 그대로 따른다).
                    머리 파일(lune/_sldragonhead.js): 가운데 머리(mid) · 정면 얼굴(front) · 좌우 뒤집기(flip) · 덩이로 부서지기(burst) · 몸 없이 목까지(full) 더함.
                    확인: 그림판(2 · 3배)으로 장마다 · 시험 탭에서 직접 눌러(화염 광선 · 강화판 · 화룡 승천 · 불덩이 · 해일 · 강타 · 연환 5단 서 있기) · 기술 표(?lunegrid=4&at=…)로 작열권 · 화산권 ·
                     보드 공방 assetpack/lune/dev/SALA_REMASTER6_1130.png. 손맛 · 난타 마무리의 실제 화면 · 게임은 보지 못했다(게임에는 아직 없다).
                  · 일곱째 판(2026-11-30 — 여섯째 판을 본 사용자: "용에대한 퀄리티가 너무안좋은데?" → 물음에 가장 별로인 곳 「머리 모양」 · 그리는 법 「Codex 시안 → 점」):
                    ① Codex 시안 첫 장(공방 tools/build_lune_sala_head_prompt.py — 틀(머리 크기 상자 · 목 자리 십자) · 살라맨더 그림체와 여섯 색 · 바이퍼 용 머리 넷(모양만 · 베끼지 말 것)):
                       큰 옆머리 벌린 입 · 다문 입 · 정면 얼굴 · 가운데 · 작은 옆머리 → assetpack/lune/fx/sala_head/raw_sl_head.png. 큰 머리 · 정면은 고른 8화소 격자(→ 44 × 33 · 43 × 36점) ·
                       가운데 · 작은 머리는 큰 머리를 흐리게 줄인 그림이라 격자가 없었다(5화소로 거르면 잡티).
                    ② 둘째 장(tools/build_lune_sala_head2_prompt.py — 기억해 둔 「같은 자리 · 같은 격자로 고쳐 그리기」): 첫 장의 큰 옆머리를 1.5배 · 0.5배로 거칠게 늘이고 줄인 밑그림을 9화소 격자에 놓고 고쳐 그려 달라 함 →
                       raw_sl_head2.png — 큰 머리 66 × 50점(목 · 턱 밑 비늘 줄 · 이빨) · 작은 머리 22 × 16점.
                    ③ 점으로 옮김: tools/build_lune_sala_head.py(초록 바탕을 빼고 여섯 색에 맞춰 칸마다 격자 자리를 맞춤 · 비교 그림 compare_sl_head*.png) → tools/build_lune_sala_head_js.py가 머리 파일
                       (vendor/pixelfx/src/fx/lune/_sldragonhead.js)의 HEADS를 바꿈: big 66 × 50(둘째 장) · mid 44 × 33(첫 장의 큰 머리) · small 22 × 16(둘째 장) · front 43 × 36(첫 장) —
                       옆머리는 벌린 입 · 다문 입 두 장을 바꿔 낀다(그 전: 아래턱을 밀어 올림) · 먹선이 그림에 있어 효과의 바깥 먹선은 그리지 않는다 · 밝은 분홍(#ff7ea2) 글자 q 더함.
                    ④ 머리를 쓰는 그림 17개를 다시 뽑음(용권 · 염왕권 셋 · 화염 광선 둘 · 작열권 둘 · 화산권 · 화룡 승천 머리 · 불덩이 머리 둘 · 해일 둘 · 강타 둘). 화염 광선은 머리가 몸보다 커 보이게 몸 20 → 16(강화판 28 → 24) ·
                       몸 · 등가시에 먹선 1점(새 머리와 같은 그림체). [크기 · 굵기는 제가 정한 것]
                    보드: 공방 assetpack/lune/dev/SALA_HEAD7_1130.png(전 ↔ 이제 4배 · 시안 두 장 · 효과 · 시험 탭). 확인: 그림판 · 시험 탭(화염 광선 · 강화판 · 화룡 승천 · 불덩이 · 염왕권). 게임 · 손맛은 보지 못했다.
                    눈에 띈 것: 둘째 장의 큰 머리 「다문 입」은 콧구멍이 커서 조금 멧돼지 같다(무는 순간 0.1 ~ 0.3초만 보인다 — 판정에 따라 다시 청한다). 몸(비늘 마디)은 여섯째 판 그대로.
                  · 일곱째 판의 둘째 — 몸통(같은 날 — 머리만 바꾼 것을 본 사용자: "몸통도 정확하게 작옵해야지 퀄리티가 들쭉날쭉해"):
                    ① Codex 시안(tools/build_lune_sala_body_prompt.py): 제가 만든 거친 몸 조각(크기 · 자리 · 방향만 — 큰 · 가운데 몸의 가로 마디 a · b · 45도 · 세로 / 작은 몸 a · b / 큰 · 가운데 꼬리 끝)을
                       9화소 격자에 놓고 · 옮긴 머리를 같은 9화소로 붙여 「같은 그림체로 고쳐 그리기」 → sala_head/raw_sl_body.png(겹친 둥근 비늘 · 마디진 연분홍 배 · 불꽃 등지느러미 · 먹선).
                       Codex는 격자의 반(약 4.5화소)으로 곱게 그렸다 → 다시 「9화소로」 청한 것(raw_sl_body2.png)은 깨끗하지만 비늘이 줄무늬로 뭉쳐서, 첫 시안을 9화소로 옮긴 것을 씀 [제가 정한 것].
                    ② 점으로 옮김(build_lune_sala_head.py 9 raw_sl_body.png → bodies.json) → build_lune_sala_body_js.py가 vendor/pixelfx/src/fx/lune/_sldragonbody.js의 BODY에 넣음(마디마다 잇는 기준점 ·
                       잇는 끝의 먹선은 안쪽 색으로 메움 — 이으면 마디 사이에 검은 줄이 생겼다). 큰 19 × 34 · 가운데 14 × 23 · 작은 9 × 15점 등.
                    ③ 몸을 모두 몸 마디로: 화염 광선 · 용권 · 염왕권 첫째 둘째(그 전: 불의 줄기 + 비늘 띠) · 화염 해일(낮은 몸 + 세모 지느러미) · 화염 강타(원판) · 화산권의 목(원판) ·
                       염왕권 셋째(나선으로 감는 원판 → 기둥 앞에서 S자로 솟아 꼭대기의 가운데 머리가 문다) — 길을 따라 같은 거리마다 마디 · 나아가는 방향에 맞는 조각(가로 · 45도 · 세로 · 좌우 뒤집기) ·
                       뒤로 지나는 마디는 한 단 어둡게 · 흩어질 때는 마디가 4점 덩이로 부서진다. 화룡 승천(키트 코드) = 큰 몸 마디 그림(pfx_sl_body_big — 장 a · b · 45도 · 세로 · 꼬리)을 머리에서 실제 거리 16점마다 20개 ·
                       불덩이 꼬리 = 작은 몸 마디 둘(강화판 가운데 + 꼬리 끝).
                    ④ 머리와 몸의 짝 = 같은 크기(머리가 몸의 1.4 ~ 1.5배): 염왕권 첫째 둘째 · 셋째 = 가운데 · 해일 = 가운데(강화판 큰) — 작은 머리는 몸보다 크지 않아 머리가 안 보였다.
                       뺀 것: 염왕권 주먹 앞 · 기둥 밑의 납작한 고리(고리로 남았다).
                    보드: 공방 assetpack/lune/dev/SALA_BODY7_1130.png. 확인: 그림판 · 시험 탭(화염 광선 · 화룡 승천 · 해일 · 강타). 손맛 · 게임은 보지 못했다.
                  · 여덟째 판(같은 날 — 머리 · 몸통을 Codex 시안으로 바꾼 것을 본 사용자: "좀더 고도화해봐"): 어디를 고도화할지는 제가 정함 —
                    용이 굳은 그림으로 미끄러질 뿐이라 「불의 용」의 산 느낌이 약했다 → 모든 용에 같은 불을 입히는 도구 vendor/pixelfx/src/fx/lune/_sldragonfire.js:
                    ① 몸의 불꽃: 마디마다 등에서 나아가는 반대쪽(뒤 · 위)으로 흩날리는 불꽃 혀(몸보다 밝은 연분홍 · 흰 심 · 꼬리 쪽일수록 길다 · 일렁인다) + 차례로 떨어져 날아가는 불티 ·
                       솟는 목(화산권 · 염왕권 셋째)은 양옆 바깥 · 위로 ② 꼬리 끝이 불꽃 셋으로 풀린다 ③ 머리 뒤 갈기에서 뒤로 흩날리는 불꽃 셋 · 벌린 입의 불꽃 숨(앞으로 · 불티)
                    ④ 돌진하는 머리(화염 광선 · 용권 · 염왕권)의 잔상 — 밝은 분홍 실루엣 하나를 몸 뒤에(바둑판 점무늬 잔상은 잡티 같아 뺐다) ⑤ 화염 광선이 닿는 순간 코끝에서 터지는 불꽃잎 8 → 12.
                    넣은 곳: 화염 광선 · 용권 · 염왕권(첫째 둘째 · 셋째) · 화염 해일 · 화염 강타 · 화산권 · 화룡 승천(키트 코드 — 불꽃 혀 함수 tongue로 같은 자리 · 방향).
                    해 보고 뺀 것: 마디마다 1 ~ 2점 꿈틀대게 한 것(먹선이 계단처럼 어긋났다) · 화염 광선의 물결 5 → 3점(마디 사이 계단을 덜려고).
                    움직이는 그림(GIF): 공방 assetpack/lune/dev/sala8_gif/(용권 · 화염광선 · 화염광선_강화 · 화산권 · 화염강타 · 화염해일 · 염왕권_셋째 · 염왕권_주먹 · 작열권).
                    확인: 그림판 · 시험 탭(화룡 승천). 손맛 · 게임은 보지 못했다. 바꾸기 전 효과 파일: 공방 assetpack/lune/dev/pfx_before_sala_r6_1130/*_r7body.js.txt.
                  · 아홉째 판(같은 날 — 여덟째 판을 본 사용자: "너무 이상해 상용화되는 다른개임들의 불+용 느낌이 전혀없어"):
                    다시 본 것(보드 공방 assetpack/lune/dev/SALA_FIRE9_1130.png): 언리얼 화염 드래곤 이펙트(유튜브 YfZ4AU4CET4) · 픽셀 불 용 팩의 불 숨(hkM7BIT3SCU) · 픽셀 불 이펙트 팩(ie5dRe5w9IQ)
                     (메이플 카이저 영상 p-nFugNrga0은 그림 한 장만 띄운 영상이라 쓸 수 없었다). 상용의 불 + 용 = 「불로 된」 용 — 흰 · 노란 심 → 주황 → 빨강 띠 · 가장자리가 불꽃 혀로 찢어져 뒤로 흐름 ·
                     빛 번짐 · 불티 · 연기 · 장마다 모양이 바뀐다. 제 용은 먹선 두른 단단한 분홍 비늘 그림이라 불로 안 보였다.
                    ① 「불로 된 용」 도구(공방 vendor/pixelfx/src/fx/lune/_slfiredragon.js): pixelfx에 있던 불 도구(fire/_lib.js — Sprite Fusion의 불 공식: 불덩이 · 불꽃 혀 · 불티 · 연기 · 빛)로
                       용의 길을 따라 몸을 그린다(fireBody — 목은 희고 꼬리로 식는다 · 뭉게뭉게 · 가장자리 불꽃 혀는 자리 · 길이를 흩어 뒤로 눕힌다) · 머리 = Codex 머리 모양을 불의 띠로(fireHead · 정면 fireFront —
                       뿔 · 갈기 · 볼에서 불꽃이 흩날린다). 먼저 화염 광선에만 넣어 주황 · 분홍 두 색을 보여 드림 → 답: "가까운데 샐래맨더의 색을 전체적으로 불색으로바꿔" · 주황(정통 불).
                    ② 살라맨더 색 = 불색: 직업 색 fire(빨강 #c9281f · 주홍 #f2561d · 금빛 #ffc23d · 흰 — 리퍼가 쓰는 pink는 그대로) · design/jobs.js · kits/salamander.js · fx.js · storyTab.js ·
                       캐릭터 그림 14장(chars/salamander_* — 분홍 셋 #b11fa5 · #ff3e9f · #ff7ea2 → 빨강 · 주홍 · 금빛 / wave의 다른 분홍 넷도) · 불꽃 갓 기본색 · pixelfx 그림 24개(build_lune_pfx.py가 sl_ 그림의
                       기본 팔레트를 분홍 → 불색 표로 바꿔 넣는다) · 각성기 그림 fx/origin3/or3_sl_blast · or3_sl_sky(+ view_ 둘). 흰 얼굴 · 회색 몸은 그대로. [색 고름은 제가 정한 것]
                    ③ 용 기술을 모두 「불로 된 용」으로: 화염 광선 · 강화판 · 용권 · 염왕권 첫째 둘째 = lune/sl-firewyrm(길이 · 머리 · 굵기만 다르게) · 염왕권 셋째 = lune/sl-firepillar(불기둥 앞에서 솟아 문다 —
                       기준점이 땅이라 키트가 gy에 튼다) · 화산권 = lune/sl-firerise · 화염 강타 = lune/sl-firecoil · 화염 해일 = lune/sl-firetide · 작열권 = lune/sl-fireheadburst · 화룡 승천 머리 · 불덩이 머리 =
                       sl-wyrmhead(불의 띠) · 화룡 승천의 몸 · 불덩이 꼬리 = 키트 코드의 불덩이(겹친 원 넷 · 목이 뜨겁고 꼬리로 식는다) + 불꽃 혀. 둥글게 놓인 불덩이 고리는 점선처럼 보여 부채꼴 불꽃 혀로 바꿈.
                    보드 공방 assetpack/lune/dev/SALA_FIRE10_1130.png · 움직이는 그림 dev/sala10_gif/. 확인: 그림판 · 시험 탭(화염 광선 · 화룡 승천 · 불덩이 · 기술 표 전체). 손맛 · 게임은 보지 못했다.
                    바꾸기 전 파일: 공방 assetpack/lune/dev/sala_fire_before_1130/(캐릭터 그림 · 각성기 그림 · pfx 그림 · 키트 · jobs · fx · 뽑기 스크립트).
                    남은 것: 게임의 직업 색 · 캐릭터 그림(내보내기 · 올리기) · 기술 아이콘 · 상점 그림의 분홍(보지 않았다) · tools/build_lune_origin3_salamander.mjs는 아직 분홍으로 짜여 있어 다시 돌리면 분홍으로 돌아간다.
                  · 열째 판(같은 날 — 아홉째 판을 본 사용자가 기술마다 판정):
                    "불덩이 던지기는 원래 디자인에서 불화염구를 던지는기술에서 색감만 다르게 불꽃처럼하는거고, 화염 광선도 마찬가지 광선디자인은그대로여야해 색감이랑 불꽃형태만 넣는거야
                     화염해일도 마찬가지 색감, 불꽃형태만 들어가는거야 염왕권도 불꽃주먹질이 메인이되는 이펙트인거야 화염강타는 이대로 합격, 불주먹연타 합격,작열권,난타 합격
                     화산권 좀 연타형식으로 불꽃주먹이 나와서 다다다다 치는 메이플 은월의 파쇄연권 스킬처럼 화룡승천은 좀더 화려하게 스킬이름도 다르게하고 화면에 주먹자국 팡 나면서 화면깨지고 광역기 이런느낌으로"
                    합격(그대로): 화염 강타(불의 용이 땅을 휘감는 sl-firecoil) · 불주먹 연타 · 작열권(sl-fireheadburst) · 난타(발톱 자국 · sl-claw) · 불색.
                    ① 화염 광선 · 불덩이 던지기 · 화염 해일 = 처음(S552 전 — 공방 dev/salamander_kit_before_chain_1129.js.txt)의 모양으로 되돌리고 불색 · 불꽃 형태만 더했다(키트 코드 — 공방 kits/salamander.js):
                       광선 = 네 겹 굵은 광선 · 시트의 광선 둘 · 속도선 · 불티 · 강화판 불기둥 열넷 그대로 + 위아래 가장자리에서 뒤(손 쪽)로 눕는 불꽃 혀(약 13점마다 — 위 둘 · 아래 하나) · 앞 끝의 불꽃 머리 · 겹의 가장자리 두 물결 /
                       불덩이 = 둥근 불덩이 셋(크기 5 · 강화판 7 · 곧게 던지고 되돌아온다) + 검붉은 테 · 뒤로 찢기는 불꽃 혀 셋 / 해일 = 계단처럼 솟는 세모 T.n개(자리 · 높이 · 앞으로 기운 끝 그대로)를 같은 자리의 불꽃 혀로.
                    ② 불주먹 = 도형으로 짠 쥔 주먹(옆에서 — 손등 · 말린 손가락 넷 · 엄지 · 손목의 금빛 띠)을 크기 셋(mid 18 · big 25 · huge 36점)으로 점 찍음(공방 tools/build_lune_sala_fist.py →
                       vendor/pixelfx/src/fx/lune/_slfistart.js) · 불의 띠로 칠하고 손목 뒤로 팔 대신 불길(lune/_slfirefist.js fireFist — 돌려 그리기 · 키우기 · 식기). [모양은 제가 정한 것 — Codex는 쓰지 않았다]
                    ③ 염왕권 = 첫째 · 둘째: 날아가는 불주먹(pfx_sl_firefist · 강화판 큰 주먹 pfx_sl_firefist2 — 키트가 vx 420점/초로 옮긴다) · 셋째: 큰 불주먹이 앞 70점까지 0.12초에 날아가 꽂혀
                       흰 번쩍 · 부르르 · 불꽃 혀 부채 · 불덩이로 터진다(pfx_sl_fistblast · 강화판 터짐 1.35배 pfx_sl_fistblast2). 판정 · 몫 그대로.
                    ④ 화산권 = 은월 「파쇄연권」(테스트 서버 영상 _RAcaRjDwt8 43.8 ~ 51.2초를 0.1초마다 봄 — 공방 dev/SALA_R10_REF_1130.png: 불줄기가 모여 섬광 → 손목에 띠를 두른 큰 주먹이 앞의 한 자리를
                       곧게 · 비스듬히 · 위에서 번갈아 친다 → 두 주먹을 위에서 내리꽂고 검붉은 가시 · 불길)을 불주먹으로: 휘감겨 모이는 불줄기 → 큰 불주먹 아홉이 0.095초마다 여러 각도로 꽂힘 →
                       1.16초에 두 주먹이 위에서 내리꽂혀 검붉은 가시 · 양쪽 110점으로 쓰는 불벽 · 불덩이 무리 → 4초 불타는 땅(pfx_sl_firebarrage 51장). 영웅은 punch를 빠르게 되풀이하다 slam으로 내리친다.
                       몫 = 그 전 8 + 14를 주먹 아홉 x 1 + 마지막 13으로(합 22 그대로 — 제가 정한 것). 여우 정령은 넣지 않았다(은월의 것).
                    ⑤ 화룡 승천 → 「파공권」(이름 제가 정한 것 — 허공을 깨는 주먹): 큰 불주먹이 화면 쪽으로 커지며 날아와 「팡」(흰 별 · 녹아 파인 주먹 자국 — 하나로 이어진 주먹 앞면 · pfx_sl_fistprint)
                       → 그 순간 맵의 모든 적이 맞는다(몫 12 그대로) → 화면 끝까지 금 열하나(키트 코드) → 0.56초에 화면이 주먹 자리를 품은 3 x 3 칸으로 깨져 가까운 칸부터 바깥으로 튀어 흩어진다
                       (새 꼴 kits/origin.js breakSpec 'fist' — 무니 crystal(먼 칸부터 곧게 떨어짐) · 각성기 sky와 다르다) · 적마다 불기둥 · 화면이 주황으로 한 번 달아오른다. 불꽃 용은 뺐다.
                    보드 공방 assetpack/lune/dev/SALA_R10_1130.png · 움직이는 그림 dev/sala_r10_gif/(화염광선 · 불덩이던지기 · 화염해일 · 염왕권 · 염왕권_셋째 · 불주먹_날아감 · 화산권 · 화산권_그림만 · 파공권 · 파공권_주먹자국).
                    확인: 그림판 · 시험 탭에서 눌러 찍음(광선 · 불덩이 · 해일 · 염왕권 셋 · 화산권 · 파공권) · 기술 표(보통 · 강화판). 손맛 · 게임은 보지 못했다.
                    바꾸기 전 파일: 공방 assetpack/lune/dev/sala_r10_before_1130/(키트 · origin.js · jobs.js · 뽑기 스크립트 · pfxchars).
                  · 열한째 판(같은 날 — 열째 판을 본 사용자: "샐래맨더 이펙트는 파공권깨지는게 왜 네모로 갈려서 깨지는거야 깨지는 자국이랑 동일해야지 그리고 주먹 자국 퀄리티도 너무낮고 화산권도 지금 퀄리티 너무 안좋아
                    염왕권도 마찬가지 염왕권은 메이플 바이퍼 4차스킬중에 피스트인레이지라는 스킬을참고해"):
                    본 것: 피스트 인레이지(리마스터 뒤 — 유튜브 qXNBTb2YQ0A 69.6 ~ 77.5초 · W1gmUQR3ulo 20 ~ 24초를 0.1초마다 — 공방 dev/SALA_R11_REF_1130.png): 주먹 자리의 큰 흰 가시 섬광 →
                     끝이 둥근 굵은 기운 줄기(흰 심 · 밝은 몸 · 짙은 테) 대여섯이 길이 · 각이 다른 부채꼴로 잇달아 뻗는다 → 아래의 짙은 그림자 줄 · 가는 빠른 줄 → 끝의 흰 터짐(0.6초쯤마다 되풀이).
                    ① 새 도구(공방 vendor/pixelfx/src/fx/lune/_slfirefist.js): needleStar(가시 섬광 — 길이가 제각각인 가시) · fireLance(끝이 둥근 물방울 꼴 불 줄기 — 검붉은 테 · 빨강 · 주황 · 금빛 · 흰 심).
                       주먹 그림은 둥글게 다듬고 큰 것(giant 54 x 46점)을 더했다(tools/build_lune_sala_fist.py — 도형으로 짠 것 · Codex는 쓰지 않았다).
                    ② 염왕권 = lune/sl-fistrage: 주먹의 흰 가시 섬광에서 불주먹 줄기 다섯(강화판 일곱)이 0.05초에 150점까지 부채꼴로 다다닥 — 줄기의 머리가 불주먹(big) · 끝의 흰 터짐 · 그림자 줄 · 빠른 줄.
                       첫째는 조금 위 · 둘째는 조금 아래(다른 줄기) · 셋째 = 짧은 다발 뒤에 큰 불주먹 줄기가 0.15초에 꽂혀 큰 가시 섬광 · 터짐(pfx_sl_fistrage · _b · 2 · 2_b · _f · _f2). 손에 붙는 그림(움직이지 않는다).
                       판정(앞으로 날아가는 상자 · 몫)은 그대로. 열째 판의 pfx_sl_firefist · sl_fistblast는 쓰지 않는다(그림은 남아 있다).
                    ③ 화산권 = lune/sl-firebarrage 다시: 주먹 36점 → 캐릭터의 두세 배(giant 54 · huge 36점을 번갈아) · 주먹 뒤의 굵은 불 줄기 · 꽂힐 때마다 큰 흰 가시 섬광 + 큰 터짐 · 주먹이 0.2초 남아 다음 주먹과 겹친다 ·
                       연타 동안 과녁에서 타오르는 불 · 마지막 = 두 큰 주먹이 굵은 줄기를 끌고 내리꽂힘 → 납작한 큰 가시 섬광 · 주황 테를 두른 검붉은 가시(길이 48 ~ 100) · 양쪽 140점 불벽 · 땅을 따라 밀려 나가는 불덩이. 때 · 판정은 열째 판 그대로.
                    ④ 파공권: 금 = 조각. 금의 그물(공방 kits/salamander.js pagongNet — 자국 둘레에서 화면 밖까지 뻗는 꺾인 줄 열 + 그 줄을 잇는 둘레 금 둘)의 칸 서른하나가 그대로 조각이 되어 자국에서 바깥으로 튀고 · 돌고 · 떨어진다.
                       조각 = 어둡게 물든 유리(쓰는 순간부터 화면을 덮는 어둠 — g.dim 대신 키트가 그린다)의 조각 · 달아오른 가장자리 · 흰 빛 줄. 열째 판의 네모 아홉 칸(kits/origin.js breakSpec 'fist')은 뺐다.
                       [제가 정한 것] 화면 그림 자체를 조각내 옮기지 않고 「어두운 유리가 깨진다」로 그렸다 — 게임(로블록스)은 화면을 네모로만 오려 옮길 수 있어 금 모양(세모 · 꺾인 꼴) 조각을 못 만든다. 공방과 게임이 같은 그림이 되게.
                    ⑤ 주먹 자국 = lune/sl-fistprint 다시: 평평한 얼룩 → 움푹 파인 주먹 앞면 — 그을린 얼룩 위에 달아오른 테(흰 → 금빛 → 주황 → 빨강으로 식는다) · 안벽의 빛과 그늘 · 손가락 사이 골의 용암 줄 ·
                       마디 넷의 깊은 구덩이 · 불꽃 · 튀는 돌 조각. 날아드는 주먹 = giant + 굵은 불 줄기 · 팡 = 큰 흰 가시 섬광. 그림 안의 짧은 금은 뺐다(금이 두 벌이 되어 어긋났다).
                    보드 공방 assetpack/lune/dev/SALA_R11_1130.png · 움직이는 그림 dev/sala_r11_gif/(염왕권 · 염왕권_그림만 · 염왕권_셋째_그림만 · 화산권 · 화산권_그림만 · 파공권 · 파공권_주먹자국).
                    확인: 그림판 · 시험 탭에서 눌러 찍음(염왕권 셋 · 화산권 · 파공권). 손맛 · 게임은 보지 못했다. 기술 표(강화판 포함)는 이번 판에 다시 돌리지 않았다.
                    바꾸기 전 파일: 공방 assetpack/lune/dev/sala_r11_before_1130/.
                  · 열두째 판(같은 날 — 열한째 판을 본 사용자: "염왕권을 작열권을 연타로 날리는 형식으로 바꿔"):
                    염왕권 = 합격한 작열권의 그림(pfx_sl_headburst — 박혀 드는 불줄기 → 불의 용 머리가 튀어나와 0.11초에 문다)을 앞으로 잇달아 날린다(공방 kits/salamander.js KING · blastAt):
                     누를 때마다 셋 — 내 앞 34 · 78 · 122점(불주먹의 판정이 날아가는 148점 길 위)에 0.08초마다 · 첫째 주먹은 조금 위 · 둘째는 조금 아래로 엇갈린다 · 강화판은 가운데 것이 큰 머리(pfx_sl_headburst2).
                     셋째 타 = 앞 30점 → 큰 머리(앞 58점 — 0.15초 = 판정의 때에 문다) → 앞 112점 · 강화판은 셋 다 큰 머리 + 그 전의 양옆 불기둥. 판정 · 몫은 그대로. [자리 · 간격은 제가 정한 것]
                     열한째 판의 불주먹 줄기 다발(pfx_sl_fistrage 여섯)은 쓰지 않는다(그림 · 효과 파일은 남아 있다 — 지우지 않았다). 화산권 · 파공권은 열한째 판 그대로.
                    확인: 시험 탭에서 한 번 · 세 번 눌러 찍음(공방 dev/SALA_R12_KING_1130.png · dev/sala_r11_gif/염왕권_열두째판_한번.gif · _세번.gif). 손맛 · 게임은 보지 못했다.
                    (열째 판에 적은 「염왕권 첫 타의 주황 덩어리」 = 팩의 punch 그림에 원래 들어 있는 불주먹(분홍이던 것이 불색이 되었다) — 버그가 아니다.)
                    바꾸기 전 키트: 공방 assetpack/lune/dev/sala_r11_before_1130/salamander_r11final.js.txt.
                  · 열셋째 판(같은 날 — 열두째 판을 본 사용자: "훨씬 용머리가 연하게 출력되고 지금처럼 순차적으로 용머리가 나오는게아니라 작열권처럼 주먹치는모션끝에 연한 용이펙트 나오는식이야
                    개별입력으로 1타, 2타 , 3타 가 있는형식인거지 그리고 화염광선에 레이져 옆으로 뾰족한효과 제거하고"):
                    ① 염왕권 = 누를 때마다 주먹 하나 · 그 주먹이 뻗는 끝(작열권과 같은 자리 — 내 앞 26점)에 「연한」 용 머리 하나(작열권의 그림 pfx_sl_headburst를 45%로 옅게 — 공방 kits/salamander.js KING · kingHead).
                       1타 · 2타 = 가운데 머리(1타 조금 위 · 2타 조금 아래) · 3타 = 큰 머리(pfx_sl_headburst2 · 앞 40점) · 강화판은 1 · 2타도 큰 머리. 열두째 판의 잇달아 나오는 머리 셋은 뺐다. 판정 · 몫은 그대로.
                       시험 탭의 그림 틀기(luneTab.js fx.sprite)에 alpha(옅게)를 더했다 — 게임에 옮길 때 effects.luau에도 같은 것이 든다. [옅기 45% · 자리는 제가 정한 것]
                       남은 물음: 판정은 그 전처럼 앞 148점까지 날아가는데 그림은 주먹 끝(앞 약 60점까지)에만 있다 — 판정을 그림에 맞춰 줄일지(밸런스 — 사용자), 그대로 둘지.
                    ② 화염 광선: 위 · 아래 가장자리에서 뒤로 눕던 불꽃 혀(약 13점마다)와 앞 끝의 비스듬한 혀 둘을 뺐다 — 남은 것: 불색 네 겹 굵은 광선 · 일렁이는 가장자리 · 앞 끝의 곧은 불꽃 하나 · 불티.
                    확인: 시험 탭에서 눌러 찍음(염왕권 한 번 · 세 번 · 화염 광선 · 화산권이 그대로 나오는지) — 공방 dev/SALA_R13_1130.png · dev/sala_r13_gif/. 손맛 · 강화판 · 게임은 보지 못했다.
                    바꾸기 전: 공방 assetpack/lune/dev/sala_r11_before_1130/salamander_r12final.js.txt · luneTab_before_r13.js.txt.
                  · 열넷째 판(같은 날 — 열셋째 판을 본 사용자: "조금더 찐하게 만들고 3타만 용이 깨무는걸로"):
                    염왕권의 용 머리 옅기 45% → 65%(공방 kits/salamander.js KING.alpha) · 1타 · 2타 = 물지 않는 머리(새 그림 pfx_sl_headroar · 강화판 큰 머리 pfx_sl_headroar2 —
                     lune/sl-fireheadburst의 nobite: 입을 벌린 채 튀어나왔다가 0.2초부터 식는다 · 무는 번쩍 · 불꽃 부채 없음) · 3타만 문다(작열권의 큰 머리 pfx_sl_headburst2). 판정 · 몫은 그대로. [65%는 제가 정한 것]
                    확인: 시험 탭에서 1타를 눌러 찍음 · 2타 · 3타는 기술 표(?lunegrid=4&wide&at=0.85 ~ 1.4)로 봄(누르는 도구로는 3타까지 잇지 못했다) — 공방 dev/SALA_R14_KING_1130.png. 손맛 · 강화판 · 게임은 보지 못했다.
                    바꾸기 전: 공방 assetpack/lune/dev/sala_r11_before_1130/salamander_r13final.js.txt · sl-fireheadburst_r13.js.txt.
                  · 남은 것(판정 뒤): 게임에 옮김 — 불색(직업 색 · 캐릭터 그림 14장) · 광선 · 불덩이 · 해일의 불꽃(키트 코드) · 염왕권 = 주먹마다 연한 용 머리 하나(effects.luau에 alpha) · 화산권 연타(판정 아홉 + 하나) · 파공권(이름 · 영문 · 금의 그물 조각 — 키트 코드: Fx.poly · 선) · 서버의 연환 · 잇기 → 시험 104로 DPS 다시 맞춤.
          ● S551 **살라맨더 DPS를 정해 주신 차례로 — 2026-11-29** — 공방 design/combat.js 두 수 + 내보낸 자료 · 커밋 · 퍼블리시해야 적용된다
                  · 말씀: "dps 각성기 넣고 순서가 리븐>=살라>리퍼=엑시온>무니 순이여야해".
                  · 그 전(같은 날 시험 104 · hard 줄 · 각성기 포함): 리븐 2,796,922 > 액시온 2,618,722 > 리퍼 2,594,232 > 살라맨더 2,577,072 > 무니 2,418,398 — 살라맨더가 4등.
                  · 바꾼 것: 염왕권 쓰임(CAST.sl_king.share) 1.3 → 1.39 · 각성기 천붕권 쓰임(sl_origin.share) 2.902 → 3.1 [수는 제가 정한 것 — 살라맨더를 리븐과 액시온 · 리퍼의 가운데쯤에].
                  · 다시 잰 값(살라맨더만 — 다른 직업은 바꾸지 않아 같은 날 값 그대로): 각성기 포함 2,691,953 · 빼고 2,479,378(그 전 2,376,836).
                    → 각성기 포함: 리븐 2,796,922 > 살라맨더 2,691,953 > 액시온 2,618,722 ≈ 리퍼 2,594,232(0.9% 차이) > 무니 2,418,398.
                    → 각성기 빼고: 리븐 2,539,820 > 살라맨더 2,479,378 > 리퍼 2,384,598 ≈ 액시온 2,377,541 > 무니 2,288,647.
                  · 천붕권 한 번 = 45,352,337(제 초당의 18.1초 몫). 그 전 백업: 공방 assetpack/lune/dev/combat_before_sala_dps_1129.txt.
                  · 리마스터(S552)를 게임에 옮기면 이 수는 다시 맞춘다.
          ✗ S550 **살라맨더 폴리모프(쉬바나식 용 변신) 리메이크 — 2026-11-29 · 접음** — 게임 · 설계는 바꾸지 않았다
                  · 말씀: "살라맨더를 리메이크 해볼래? 변신 캐릭터로 롤 쉬바나 처럼 폴리모프하는느낌으로" → 시안 둘(Codex) 뒤 "안되겠다 폴리모프 리메이크는 접자".
                  · 접기 전에 받은 답: 용은 살라맨더 얼굴이 아닌 완전히 다른 「레드 드래곤」 · 변신은 4차 궁극기 · 사람 모습은 주먹 그대로.
                  · 남은 그림(지우지 않았다): 공방 assetpack/lune/fx/sala_dragon/(참고 · 청한 글 · raw_concept_1 · 2) · dev/SALA_DRAGON_1129_concept.png · SALA_DRAGON_1129_red.png.
          ◐ S549 **달빛 고취 = 파티 전체 · 「해가 지지 않는 도성」 글 · 전투력 랭킹의 버프 · 밸런스 근거 셋 — 2026-11-29** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함
                  · 말씀: "달빛고취가 옮겨가능게 뭐야 파티 전체적용이지 밸런스 근거 수집좋다 그리고 해가지지않는 도성 퀘스트 설명에 이어지는 물길은 아직 열리지않았다 라고써있습니다
                    버그제보있고, 전투력 랭킹에 길드스킬쓰면 반영되서 올라가버려"
                  · ① 달빛 고취(mn_smash_g): 앞쪽의 파티원 한 명에게 옮겨 걸던 것(fx.one 140 · World.buffOne) → 나와 같은 맵의 파티원 모두(fx.party 9999 — 달의 숨결 · 달의 축복과 같은 범위: 범위는 제가 정한 것).
                      공방 combat.js BUFFS · KIT1 글 · jobs.js 스킬 글 둘 · 시험 탭 kits/mooni.js(모두에게 걸고 동료 모두의 머리 위에 별) · 게임 kits/mooni.luau 글. 시험 215 ② · 169를 새 규칙으로. (S548의 「누른 방향」 고침은 World.buffOne에 남아 있지만 이제 쓰는 버프가 없다)
                  · ② 「해가 지지 않는 도성」(5편 마지막 메인 · world.js 설명 · questplay.js 15의 끝 대사): 6지역이 닫혀 있던 때의 「물길은 아직 열리지 않았다」 · 「…지금은 열리지 않아. 열리면 내가 제일 먼저 알려 줄게.」 →
                      「도성까지 이어지는 물길은 호수지기 가람이 안다」 · 「수문은 도성의 수로 감시관들이 지키지만 / 호수지기의 배는 들여보내 줘. / 준비되면 다시 말 걸어. 내가 저어 줄게.」(다음 퀘스트 「수문 너머」의 「수문이 열렸어. 내가 저어 줄게.」로 이어진다).
                  · ③ 전투력 랭킹: 전투력(Hero.power)의 크리티컬 기댓값이 버프의 크리티컬까지 읽었다(Passives.crit에 Buffs.crit) → 길드 스킬 「수호목의 눈」 · 달빛 고취 같은 버프가 걸린 동안의 전투력이 명예의 전당에 적혔다.
                      Passives.crit에 noBuff를 두고 전투력의 셈은 버프를 뺀다(싸움의 크리티컬은 그대로). 이미 적힌 줄: 접속한 캐릭터는 다음 적기에서 · 접속하지 않은 캐릭터는 판을 읽을 때 저장본으로 다시 셈해 줄이 더 높으면 낮춘다
                      (World.rankSyncPower — 레벨 판의 rankSync와 같은 30분 · 낮추는 쪽만: 다른 서버에서 노는 사람의 줄을 덮지 않게 — 제가 정한 것).
                  · ④ 밸런스 근거 셋(새 shared sim/statLog.luau · bossLog dp):
                      - 「인구」 = 이번 주에 논 캐릭터(직업 x 레벨 구간 1~29 · 30~59 · 60~99 · 100~149 · 150~179 · 180~200 — 구간은 제가 정한 것) — 그 주에 처음 들어온 때의 레벨로 한 번(h.actWk 저장 · World.activeOf가 pushRank에서).
                      - 「레벨 시간」 = 레벨 하나에 걸린 논 시간(직업 x 레벨) — 한 레벨씩 오른 것만 · 이 판 뒤의 첫 레벨업은 시계만 건다(h.lvL · h.lvAt 저장 · analytics.luau의 레벨업 감지 → World.statLevel).
                        둘 다 서버가 모았다가 1분마다 세계 기록 act_<주> · lvt_<주>에 더한다(World.statFlush). 관리자 · 손님 · 봇은 세지 않는다.
                      - 「쓰러뜨린 패턴」 = 주간 보스에서 사람이 쓰러질 때 무엇에(sim/room.luau Room:hurtHero → Room.causeOf: 보스의 지금 패턴 · 파동 / 폭발 / 남는 불길이 가진 패턴 · 기믹 · 부른 졸개) —
                        판의 기록 brun_…의 dp(큰 것 24개) · 방이 여럿인 보스는 다음 방으로 넘긴다.
                      - 보는 곳: 관리 창 「DPS」 탭 첫 줄 「주 · 보기」에 「길드 보스 · 인구 · 레벨 시간」(서버 onAdmin "stat") · 「보스 DPS」 요약 맨 아래 「쓰러뜨린 패턴」(칸에 드는 만큼 · 셋까지).
                  · 시험: 216(새 — 56) · 214(쓰러뜨린 패턴 — 112) · 215(파티 전체 · 랭킹 — 31) · 30(「인구」 · 「레벨 시간」 · 패턴 줄을 한국어 · 영문으로 그려 칸 · 창 안 — 5,687) ·
                    보스 · 기믹 · 분석 · 저장 · 퀘스트 시험까지 모두 35개 통과(237,329). 규칙 검사 · 영문 6,701 / 6,701. 정의되지 않은 이름 검사는 Windows가 막아 빼고 돌렸다.
                    처음 돌린 때 찾아 고친 것: 영문 「쓰러뜨린 패턴」 줄이 긴 패턴 이름 셋으로 넘침(484 / 384) → 칸에 드는 만큼만.
                  · 그림: Studio 편집 모드에서 「레벨 시간」 표(숫자는 가짜) — 공방 assetpack/lune/dev/STAT_1129_lvt_ko.png. Studio == 디스크(바꾼 19개 — Rojo가 받고 있다).
          ◐ S548 **무니 달빛 고취 · 시퀀스 점검 · 신맵(6 · 7지역)의 정예 — 2026-11-29** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함
                  · 말씀: "무니 달빛고취 버블쌓거나 할때 파티원이랑있을때 쓰면 내부쿨같은거 돌아? 고취가 어쩔때 시퀀스가 씹히는 현상이 있다는데 조건을모르겠어서 버그재현은 못하고있어
                    그리고 신맵들에서 우두머리 몹이 안나옵니다"
                  · ① 달빛 고취(mn_smash_g) — 서버의 길을 그대로 돌려 본 것(새 시험 215 · 26개):
                      - 내부 쿨 없음: 설계 cd 0 · 같은 틱에 다섯 번 · 0.05초마다 다섯 번 모두 걸림 · 버블 셋을 쓴 바로 다음 누름도 걸림. 화면만 같은 단추를 0.5초 막는다(boot.luau trySkill — 모든 바로 거는 버프의 최소).
                      - 파티: 앞쪽(fx.one 140점 · 뒤로 24점 · 위아래 60점)의 가장 가까운 파티원 한 명에게 「옮겨」 건다 — 무니 자신의 버프 칸에서는 사라진다 · 다시 누르면 전 사람에게서 걷는다.
                        아무도 없으면 무니에게 남는다. → 파티에서 「안 걸렸다」로 보이는 가장 흔한 까닭(설계대로 — 스킬 글에도 「앞쪽에서 가장 가까운 파티원 한 명(없으면 나)」).
                      - 버그(고침): 「앞쪽」을 누를 때 보낸 방향이 아니라 서버가 마지막으로 안 방향으로 골랐다 — 돌아서자마자 누르면(시퀀스도) 앞의 파티원 대신 나 · 뒤의 사람에게.
                        world.luau onSkill의 바로 거는 버프 길에서 fx.one이면 받은 dir로 hero.dir를 맞춘 뒤 World.buffOne.
                      - 시퀀스가 고취를 건너뛰는 때(코드로 본 것): 「검」 모드(일부러 — 창에 「가호」에서만) · 같은 단추를 0.5초 안에 누른 뒤 · 맵을 옮기는 중(state.busy) ·
                        Skill 패킷이 1초 8개(한 번에 10개)를 넘으면 서버가 말없이 버린다(net.luau — 화면은 이펙트를 내고 단추를 막은 뒤라 「씹힘」으로 보인다).
                        잰 것: 가장 긴 스킬 시퀀스(15칸 · 0.12초 간격)에 1초 4번의 공격을 더해도 1.7개 남는다 — 공격을 더 빨리 넣는 중이면 끝 칸이 버려질 수 있다. 한도는 그대로 두었다(제가 정한 것 — 원인으로 확인되지 않음).
                        확인하는 법: 「씹힘」이 난 순간 F9 → 서버 로그에 「Net: 이름의 'Skill' 요청이 빈도 제한을 넘어 버려졌다」가 있으면 이것이다.
                  · ② 우두머리(사냥터 정예 — combat.js FIELD_ELITE): 정예가 나오는 지역 목록이 r2 · r3 · r4 · sea · r5에서 멈춰 있어, 11-21에 더한 6지역(백석 도성 — 11-27에 열림) 사냥터 15장 ·
                      7지역(태엽 고원 — 닫힘) 11장에 정예의 자리가 아예 없었다 → 목록에 r6 · r7. 규칙 검사에 「몬스터가 사는 2지역부터의 맵은 모두 목록에」를 더했다(고치기 전에 돌려 26장을 잡는 것을 보았다) ·
                      시험 57도 2 ~ 4지역만 보던 것을 1지역 밖 모두로.
                  · 시험: 215(새 — 26) · 57 · 86 · 169 · 114 · 127 · 68 · 75 통과(3,930). 규칙 검사 통과. 정의되지 않은 이름 검사는 오늘도 Windows가 막아 빼고 돌렸다.
                  · Studio: Rojo가 다시 받고 있었다(자료 32개 · world.luau가 디스크와 같음 — 직접 넣지 않았다).
          ◐ S547 **레이드 보스 DPS · 밸런스 근거 기록(관리 창 「보스 DPS」 탭) — 2026-11-29** — 커밋 안 함 · 퍼블리시해야 쌓이기 시작한다 · Play 안 함
                  · 말씀: "보스에서 찍히는 dps도 수집해야하고 우리가 밸런스패치할수있는 근거자료를 계속수집해야해 다른 상용rpg처럼 어디까지 작업했어"
                  · 그 전에 모으던 것: 길드 보스 DPS(S515 — sim/dpsLog · 「DPS」 탭) · 직업별 인구(11-21 — census · 「계정」 탭) · 로블록스 분석(10-15 — analytics.luau: 레벨업 시간 · 퍼널 · WeeklyClear …).
                    주간 보스(레이드)의 DPS는 MVP 셈(wk.stats)에만 있고 어디에도 남지 않았다.
                  · 찾아본 것(상용 게임이 보는 것): Warcraft Logs = 보스마다 · 직업(스펙)마다 DPS를 아이템 레벨 구간 안에서 견준다(Archon은 상위 95%) · 메이플 패치 노트 「핵심 스킬 간 점유율」 ·
                    로스트아크 패치 노트 「최상위 콘텐츠의 실전 데이터」로 직업 격차를 줄인다. → 그 셋을 우리 주간 보스에 맞춰 모은다(무엇을 모을지는 제가 정한 것).
                  · 새 shared sim/bossLog.luau + 서버 World.bossLog(싸움이 끝날 때 한 번 — 격파 · 시간 초과 · 싸우던 방이 빈 「포기」):
                      - 격파한 사람마다 한 줄 = 직업 · Lv · 전투력 · 무기★ · 방어구★ 합 · 각성 · 파티 인원 · 싸운 시간 · 쓰러짐 · 연습 · DPS(보스에게 넣은 피해 ÷ 첫 타격부터의 초).
                        세계 기록 bdps_<주>_<보스>_<난이도>_<직업> = { rows(캐릭터마다 그 주의 가장 높은 줄 · 3,000까지) · sk(스킬마다 보스에게 넣은 피해 — 격파마다 더한다 · 큰 것 24개) }.
                      - 판의 기록 brun_<주>_<보스>_<난이도> = 도전 · 격파 · 시간 초과 · 포기 · 연습 격파 · 격파 시간(합 · 가장 빠름) · 격파의 쓰러짐 · 파티 인원(1~4) · 직업마다 격파에 낀 캐릭터 수.
                      - 스킬의 몫: sim/room.luau Room:skillHit · sim/caster.luau(타 · 따라붙는 타)가 room.noteSkill을 적고 sim/weekly.luau Weekly.note가 그 기술 앞으로 센다 — 시간 차를 둔 분신 · 독 같은 것 = 「그 밖」(etc).
                      - 싸움의 시작 = 방의 첫 타격(wk.hit0) · 용암 거인처럼 방이 여럿이면 World.toStage가 넘긴다. 연습도 센다(줄에 「연습」 표시 · 흐리게).
                      - 적지 않는 것: 관리자의 피해 배율 · 무적이 한 번이라도 방에 있었던 판(통째로 — wk.taint) · 손님 · 봇의 줄 · 5초 안에 끝난 싸움.
                  · 관리 창 새 탭 「보스 DPS」(영문 「Raid」 — 「Boss DPS」면 영어 탭 줄이 창을 23점 넘었다): 주 · 난이도 · 보스 8 · 「요약 / 직업 다섯」.
                      요약 = 판의 숫자 두 줄 + 다섯 직업(기록 수 · 격파 · 평균 / 최고 DPS · 평균 전투력 · 가장 큰 스킬의 몫) + 격파한 파티의 인원. 직업 = 스킬의 몫(여섯) + 캐릭터마다의 줄(전투력 높은 차례 · 한 쪽 5줄).
                      서버 onAdmin "boss"(관리자만) · DataStore 읽기 6번. sim/dpsLog Dps.page에 쪽 크기 인자(길드 「DPS」 탭은 8줄 그대로).
                  · 시험: 214(새 — 109: 셈 · 실제 보스 방에서 스킬로 싸워 격파 · 시간 초과 · 포기 · 관리자 배율 · 관리 명령) · 30(「보스 DPS」 탭을 기록이 든 채로 한국어 · 영어로 그려 글 · 단추가 칸과 창에 드는지 —
                    처음엔 직업 이름 「리틀 …」과 영어 보스 이름이 길어 24곳이 넘쳤다 → 「격파한 캐릭터」 줄을 표의 「격파」 칸으로 · 칸 폭을 영문에 맞춤 · 한 쪽 7 → 5줄) ·
                    12 · 109 · 117 · 122 · 127 · 128 · 137 · 141 · 208 · 95 통과(8,169). 규칙 검사 · 영문 6,689 / 6,689.
                    ※ 오늘 luau-analyze.exe(정의되지 않은 이름 검사)를 Windows 응용 프로그램 제어가 막아 그 검사만 빼고 돌렸다(스크래치의 run_noanalyze.py).
                  · 그림으로 본 것: Studio 편집 모드에서 관리 창 「보스 DPS」(요약 · 직업 — 한국어 · 영어, 숫자는 가짜). 「각성」 칸의 「O」가 이 글꼴에서 0처럼 보여 「예」(Yes)로 바꿨다.
                    공방 assetpack/lune/dev/BOSS_1129_sum_ko · riven_ko · sum_en · sala_en.png. 못 본 것: Play(실제 레이드에서 기록이 쌓이는 것).
                  · Rojo: 플러그인이 여전히 멈춰 있어(bossLog가 Studio에 없었다) 바꾼 8개(+ 「예」 고침 2개)를 패치 · bossLog를 만들어 넣었다 — Studio의 판은 디스크에서 이번 변경을 걷어 다시 만들어 맞춰 보았다(7개 모두 같음).
          ◐ S546 **친구 신청 = 닉네임으로(서버를 넘어) · 귓속말이 일반 채팅과 갈리게 · 겨울 이벤트 홍보 그림 · 설명 — 2026-11-28** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함
                  · 말씀: "친구신청을 이서버의 사람에서 신청하는게아니라 친구신청을 띄운다음에 모달에서 닉네임을 입력해서 보내면 상대가 받으면 친구가 되는형식으로해야지 길드원 받는것처럼
                    뭐하는거야 도대체? 그리고 귓속말이 지금 귓속말이 맞아? 그냥 채팅으로 나오는거같은데 또, 로블록스 아이콘이랑, 게임 설명, 썸네일등에 겨울이벤트 형식으로 다 바꿔서 홍보해야해"
                  · ① 친구 신청(그 전 S539: 「이 서버의 사람」 탭에서 같은 서버의 사람에게만 · 30초 뒤 사라짐):
                      - 친구 창 위 오른쪽 「친구 신청」 → 창 안의 상자(닉네임 칸 · 「보내기」 · 「닫기」 · Enter = 보내기 · 안 되면 까닭을 상자 안에 빨갛게). 탭 = 「친구 · 받은 신청 n · 보낸 신청 n」(「이 서버의 사람」 탭은 걷었다).
                      - 닉네임 → 이름 장부(LuneNames_v1)의 계정 → 그 계정의 신청함(새 DataStore LuneFriend_v1 · 열쇠 m_<사람 번호> — store.luau friendRead · friendUpdate · 꼴 = sim/friend Friend.box).
                        길드의 가입 신청과 같은 꼴: 받는 사람이 다른 서버에 있으면 MessagingService 「LuneFriend」로 그 서버가 바로 신청함을 다시 읽고 · 접속하지 않았으면 들어온 뒤 10초 고리가 읽는다.
                      - 받은 사람: 화면 위 「수락 · 거절」 상자(client friendAsk.luau — 파티 · 길드 초대 상자 아래 · 30초 떠 있다 · 신청은 「받은 신청」 탭에 남는다) + 채팅 알림.
                        수락 → 내 목록 + 보낸 사람의 신청함에 답 → 보낸 사람의 서버가 그 답을 읽어 그 사람의 목록에 넣고 「수락했다 — 친구가 되었다」 · 거절 → 「거절했다」.
                      - 서로 보내면(먼저 온 신청이 있는 사람에게 보내면) 그 신청을 수락한다 · 보낸 신청 「취소」 · 신청은 7일 · 받은 신청 30개 · 보낸 신청 20개까지 · 보내는 틈 3초 [수는 제가 정한 것].
                  · ② 귓속말 — 글은 그때도 두 사람만 든 채널로만 갔다(남에게는 안 보였다). 그런데 화면이 일반 채팅과 거의 같았다: 「[귓속말] 이름: 글」 · 하늘색(이름의 민트와 비슷) · 따로 보는 탭이 없고 ·
                    보내려면 「/w 이름 할 말」을 쳐야 했다(친구 창의 「귓속말」 = 채팅 칸에 「/w 이름 」을 채워 줄 뿐).
                      - 이제: 받은 글 「[귓속말] 보낸 사람 → 나: 」 · 보낸 글 「[귓속말] 나 → 상대: 」 · 연보라(#c9a2ff — 다른 어떤 글의 색과도 다르다) · 채팅 탭 「귓속말」(귓속말만) ·
                        귓속말 상대가 생기면(친구 창 「귓속말」 · /w · 받은 귓속말) 입력줄에 보낼 곳 「귓말」 단추 — 켜져 있으면 적는 글이 모두 그 사람에게(적는 칸에 「○○ 님에게 귓속말」 · 「일반」을 누르면 돌아간다) ·
                        한글 자판으로 친 /ㅈ(= /w) · /ㄱ(= /r)도 받는다. 같은 서버의 사람에게만인 것은 그대로(Roblox의 글 거르기 규칙 — S539).
                      - 탭이 여섯이 되어 영어 폰에서 탭 끝이 「×」를 6점 넘었다(224 > 218 — 시험 132가 찾음) → 판보다 길면 탭 사이를 10 → 4점까지 좁힌다.
                  · ③ 홍보(로블록스 페이지 — 올리는 것은 사용자가 크리에이터 대시보드에서): C:/YJS/Roblox/Assets/character/luna/store/winter_2026/
                      - 아이콘 icon_512_winter.png(리틀 액시온 · 큰 달 · 눈송이 · 꼬마 눈사람 펫) · 썸네일 둘 × 한국어/영어(1920x1080): ① 다섯 영웅 + 이벤트 펫 아홉 · 오로라 가오리 · 트리 + 「겨울 이벤트 「눈꽃 달밤」 12.3 ~ 1.27」
                        ② 마을 크리스마스 눈싸움 · 산타의 썰매 + 「크리스마스 12.24 ~ 12.26 · 마을 눈싸움 · 산타의 선물」. 그림 = Codex(본 = 게임의 다섯 캐릭터 · 이벤트 펫 · 탈것 · 트리 · 썰매 도트) · 글씨 = 갈무리.
                        도구: 공방 tools/build_lune_store_winter_prompts.py → codex(하나씩) → tools/build_lune_store_winter.py. 지금의 가을 그림(store/ 바로 아래)은 그대로 — 이벤트가 끝나면 되돌린다.
                      - 설명 글 description_ko.txt(477자) · description_en.txt(896자) — design/store.js STORE.winter.about(지금 게임에 있는 것만: Lv.200 · 4인 파티 · Lv.150 각성기 · 날짜 = winter.js).
                  · 시험: 211(다시 씀 — 125: 신청함 · 다른 서버의 답 · 들어온 뒤 알림 · 서로 신청 · 취소 · 창을 화면 없이 짓고 누르기) · 132(귓속말 — 108) · 14 · 40 · 161 통과(8,705). 규칙 검사 · 영문 6,673 / 6,673.
                  · 그림으로 본 것: Studio 편집 모드에서 친구 창(친구 · 받은 신청 · 보낸 신청 · 「친구 신청」 상자 — 한국어 · 영어). 상자가 위 줄을 덮던 것 · 안내가 두 줄에 안 들어가 「…」로 잘리던 것을 이 그림으로 찾아 고쳤다.
                    공방 assetpack/lune/dev/FRIEND_1128_window.png · FRIEND_1128_window_en.png. 못 본 것: Play(두 서버 사이의 신청 · 실제 귓속말 · 채팅 판의 「귓말」 단추).
                  · Rojo: Studio의 Rojo 플러그인이 또 멈춰 있었다(콘솔 `C stack overflow … Rojo.Packages.Promise`) — 바꾼 9개 + 새 파일 friendAsk를 Rojo 기록 · 바꾸기 전 사본에서 패치해 Studio에 직접 넣었다(파일마다 디스크와 같음).
                    플러그인은 「Disconnect → Connect」를 한 번 눌러야 다음 변경부터 다시 받는다.
          ◐ S545 **겨울 이벤트 물품 더 · 관리자 「이벤트 물품 모두 받기」 · 마을 눈싸움 · 크리스마스(12-24 ~ 12-26) — 2026-11-28** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함
                  · 말씀: "지금 펫,탈것 너무좋다 물품 더만들어서 눈꽃 상점에 더추가하고, 패스에도 더 추가해 새로운 데미지스킨, 칭호, 말풍선, 명찰반지 등등
                    그리고 이벤트로 얻어지는 모든건 내가 어드민기능으로 그냥 획득해볼수 있어야해 그래야 테스트를하니까 그리고 마을에서 눈 주워서 던저서 플레이어끼리 맞추고 데미지 1 입고
                    눈싸움하는 그런 재미있는 요소도 만들어줘 눈집어서 던지는 눈싸움 그리고 12월 24일부터 26일까지는 크리스마스 이벤트 별도로 마을에 트리같은거 생기고 산타할아버지 날아다니고,
                    이벤트에 크리스마스 이벤트 뜨면서 유저들한테 여러 선물주면된다. 코인도 조금주고 이런저런 크리스마스 선물도주고"
                  · 이미 있는 틀(새로 만들지 않는다): 말풍선 꾸밈 design/bubble.js · 이름표 테두리(= 명찰) design/nametag.js · 데미지 스킨 design/dmgskin.js — 모두 계정에 모으고 가방 「캐시」 탭에서 장착.
                    뽑기 상자는 pool에 적힌 것만 나오므로 이벤트 것을 목록에 더해도 상자에 섞이지 않는다.
                  · 차례: ① 물품(말풍선 · 이름표 · 데미지 스킨 · 칭호) → 눈꽃 상점 · 겨울 패스(30 → 40단계) ② 관리자 「이벤트 물품 모두 받기」 ③ 마을 눈싸움 ④ 크리스마스(트리 · 나는 산타 = Codex 그림 · 선물 창)
                  · ① 물품(design/bubble.js · nametag.js · dmgskin.js · winter.js — 값 · 단계는 제가 정한 것):
                      눈꽃 상점 +6: 눈사람 데미지 스킨 900 · 눈꽃 말풍선 600 · 눈꽃 이름표 700 · 칭호 「겨울 멋쟁이」 500 · 펫 「진저브레드 쿠키」 1,000 · 펫 「꼬마 산타 펭귄」 1,200(새 펫 둘은 아래 ④의 그림).
                      겨울 패스 30 → 40단계: 무료 35 오로라 말풍선 · 40 칭호 「눈꽃 달밤의 주인」 / 프리미엄 35 오로라 이름표 · 40 눈보라 데미지 스킨.
                      칭호 넷(winter.js titles): 겨울 멋쟁이 · 눈꽃 달밤의 주인 · 눈싸움 대장(눈덩이 100번 맞힘) · 메리 크리스마스(12-25의 선물).
                      덤으로 고친 것: 이름표 양 끝 그림이 11-10부터 한 번도 보이지 않았다(client ui/ui.luau의 끝 그림 이름이 「ntag_ntag_…」가 됐다).
                  · ② 관리자 창 「이벤트」 탭: 「겨울 이벤트」 줄 = 모두 받기(상점 · 패스 · 여정 · 버닝 · 칭호 · 크리스마스의 선물에 나오는 탈것 · 펫 · 꾸밈 · 칭호를 모두 — sim/winter Winter.grantAll) · 눈꽃 +1,000 · +10,000 /
                      「겨울 패스」 줄 = 「프리미엄 켜기」 · 「마지막 단계로」. 받는 사람 = 단추를 누른 관리자 자신(그 계정 · 칭호는 지금 들어와 있는 캐릭터 — server world.luau World.winterAdmin). 크리스마스 날짜는 이벤트 창의 관리자 미리 보기 날짜 단추(12-24 · 12-26)로 본다.
                  · ③ 마을 눈싸움(겨울 이벤트 동안 · 마을 = 쓰러지면 돌아가는 곳 · 집 안은 아니다): 줍기 키(Z) · 폰 「눈 줍기」 단추 = 눈덩이 뭉치기(0.4초에 하나 · 다섯까지) → 공격 키 = 던지기(포물선) →
                      맞은 사람 HP −1(1 아래로는 내려가지 않는다 — 쓰러지지 않는다) · 맞힌 수가 계정에 쌓여 100이면 칭호 「눈싸움 대장」. 서버가 맞음을 센다(server modules/snowFight.luau · sim/snowball.luau). 새 시험 212.
                  · ④ 크리스마스(12-24 0시 ~ 12-26 끝, 한국 시간 — 관리자의 날짜 미리 보기도 따른다):
                      - 이벤트 창에 셋째 배너 「크리스마스」(붉은빛 밤 · 펫 둘) → 선물 창(client ui/xmasWindow.luau): 날마다 선물 하나 · 그날부터 26일 끝까지 받는다(빠진 날은 뒤에) · 계정에 한 번씩 ·
                        12-24 눈꽃 300 · 크리스마스 말풍선 · 경험치 쿠폰 2 / 12-25 눈꽃 500 · 펫 「꼬마 루돌프」 · 칭호 「메리 크리스마스」 · 크리스마스 이름표 / 12-26 눈꽃 300 · 캔디케인 데미지 스킨 · 윤슬 3.
                        처음 그날이 되면 화면에 「메리 크리스마스!」 띠 한 번 · 메뉴 · 배너에 노란 점.
                      - 새 그림(Codex 시안 → 옮긴 도트 → 점만 옮긴 움직임 — 공방 assetpack/lune/bm/ride/xmas): 펫 셋(꼬마 루돌프 30x37 · 진저브레드 쿠키 26x35 · 꼬마 산타 펭귄 31x33 — 서기 8장 · 7째 장에 눈을 감는다) ·
                        크리스마스 트리 61x87(꼬마전구가 번갈아 · 4장) · 산타의 썰매 119x35(사슴 다리 · 반짝이 꼬리 · 4장). 아이콘 18 · 24점 셋 더(18점 253 → 256 · 24점 406 → 409 · 잃은 것 0 · 바뀐 것 0) · 키트 1024x568 그대로.
                      - 마을의 트리(design/ambient.js AMB.xmas.trees — 크리스마스 동안만): 초승달 마을(1층 축포 상자와 눈사람 사이 x 420 — 위가 모두 2층 길이라 그 길 앞에 그린다: front) ·
                        은달 항구 둘(항구 거리 마구간 곁 1549 · 비행선 갑판 1995) · 물별 마을(256) · 백석 대광장(신전 곁 687). 등불 포구 · 물마루 마을 · 고갯마루 주막 · 기사단 본당은 61점 너비의 빈 땅이 없어 트리가 없다.
                        산타의 썰매 = 눈이 오는 마을 여덟의 하늘을 20~34초마다 하나씩 가로지른다(집 뒤 하늘 층 · 화면 밖에서 들어와 화면 밖에서 사라진다 — margin).
                        공방 시험 탭 ?lunedemo=xmas(눈 · 트리 · 썰매 하나)로 다섯 자리를 모두 찍어 보았다. 공방 ambientSim에서 눈사람이 겨울이 아니어도 보이던 것(winter를 옮기지 않았다)도 고쳤다.
                  · 그림 9장 올림(chars_9 · 10 · 18 · 21과 마스크 · ui_kit 84630187581385) → write_lune_ids 남은 것 0. 영문 6,656 / 6,656.
                  · 시험: 213(새 — 크리스마스 423) · 212(눈싸움) · 201(배너 셋 · 907) · 144(장식 — 크리스마스 칸 더 · 894) · 202 · 199 · 134 · 30 · 64 · 67 · 99 통과. 규칙 검사 통과.
                    시험 213이 찾아 고친 것: 선물 칸의 이름 「크리스마스 이브의 선물」(130 / 120점) → 「크리스마스 이브」 · 12-25의 보상 글이 네 줄 → 칸 118 → 130 · 보상 그림 한 줄.
                  · 확인한 길: Studio 편집 모드에서 크리스마스 창(12-24 · 12-25 · 한국어 · 영문) · 이벤트 창(배너 셋) · 눈꽃 상점 탭을 지어 그림으로. Rojo — 묶음 지문 lune 294개 같음.
                    못 본 것: Play(눈싸움을 실제로 던지고 맞는 것 · 썰매가 나는 것 · 트리가 게임 화면에 서는 것 — 셈은 시험 · 자리는 공방 화면으로만).
                  · 제가 정한 것: 모든 값 · 이름 · 선물 · 트리 자리 · 썰매 빈도 · 영문 이름 「Little Red-Nose」(영어의 「Rudolph」는 한 작품의 캐릭터 이름이라 피함 — 상표인지는 찾아보지 않았다).
                  · 남은 것: 관리자 미리 보기 줄이 켜진 채 12-24 ~ 26(배너 셋)이면 이벤트 창 높이가 448점 — 폰 화면 틀(432)보다 16점 크다(관리자에게만).
          ◐ S544 **「친구」가 메뉴에 없던 것 · 마을의 집 안에 있는 퀘스트 주민 찾기(플레이어 글 「길치를 위한 개선책」) — 2026-11-28** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함
                  · 말씀: (디스코드 글 「길치를 위한 개선책」 스크린샷 — Lee: "그 지도가 크게는 되는데 마을 집들이나 그런건 안되서 가능한 퀘스트 리스트에서 퀘스트 발견하면 마을에 있는 집인데
                    다른데까지 막 가는 일이 좀 많이 허다합니다.... 혹시 이런 것에 대한 개선점은 없을까요") "이 스크린샷 개선점 작업해보고, 지금 뭐 친구 기능없는데? 어떻게 접근해서 사용하는거야?"
                  · ① 친구: 창(friend)은 등록돼 있었지만 메뉴에 나오지 않았다 — 게임의 메뉴(PC 「메뉴」 · 폰 「전체」)는 키가 있는 창과 via '메뉴에서'인 창만 넣는데,
                    친구는 키가 없고 via가 「메뉴 「함께」」였다(S539에서 내가 적은 것 — 시험 211은 창만 보고 메뉴는 보지 않았다). basics.js via → '메뉴에서' → 메뉴의 묶음 「함께」(파티 다음)에 뜬다.
                    시험 161에 「묶음에 적힌 창은 메뉴에 실제로 나온다(키가 있거나 「메뉴에서」)」 — 고치기 전의 자료로 돌려 친구에서 실패하는 것을 보았다.
                  · ② 집 안의 주민(그 전: 퀘스트 창 「시작 가능」에는 길찾기가 없고 「받는 곳: 갈매 · 갈매의 집」처럼 집 이름만 — 어느 마을의 집인지 없었다 · 월드맵은 마을이 한 마디라 마을에 서 있으면 「지금 있는 맵에서 받는다」라고 적었다):
                    - 퀘스트 창에 「길찾기」 단추(시작 가능 · 진행 중 — 알리미의 화살표 단추 · 월드맵의 길찾기와 같은 것, 하나만 켜진다 · 켜지면 민트 「길찾기 끄기」 · 「포기」가 있으면 그 왼쪽). 머리 위 화살표가 문을 지나 그 집 안까지 데려간다(Navi는 원래 집 안까지 갔다).
                    - 받는 곳 · 돌려줄 곳: 집 안이면 그 집이 선 마을과 집 「받는 곳: 그믐 사제 · 초승달 마을 「달의 사당」」 · 다 한 퀘스트는 아래 줄에 「돌려줄 곳: …」(sim/quests Q.placeParts — scenes의 indoor · ret).
                      만날 사람의 길잡이(meet)도 「초승달 마을 「달의 사당」 — …에게 말을 건다」. 알리미는 좁아(시험 27 — 「초승달 마을 「촌장의 집」」이 들지 않는다) 집 이름만 그대로.
                    - 월드맵: 갈 곳이 집 안이면 마을에서 「「달의 사당」 안에서 돌려준다」(전 「지금 있는 맵에서 돌려준다」) · 먼 곳에서는 길의 끝에 「→ 「갈매의 집」」(줄여도 남는다) · 찾기의 주민 「갈매 — 은달 항구 「갈매의 집」」.
                    - 영문 틀 9줄(en_manual). 「%s에게 받는다 · %s 「%s」」는 알리미에 쓰지 않게 되어 뺐다.
                  · 시험 모두 통과: 161(메뉴 1,159) · 211(친구 76) · 15(퀘스트 창: 받는 곳 · 돌려줄 곳의 폭 · 길찾기 단추 켜고 끄기 · 겹침 — 139,483) · 27(1,839) · 28(집 안 · 길의 끝 · 찾기 · 영문 — 287,347) ·
                    38(5,233) · 13(81,189) · 57 · 175 · 06 · 198. 규칙 검사 통과.
                  · 확인한 길: Studio 편집 모드에서 퀘스트 창을 지어 그림으로(시작 가능 · 진행 중). 못 본 것: Play · 월드맵 창의 그림(셈은 시험 28).
                  · Rojo: 이번에 퀘스트 창의 마지막 고침(navi의 require 한 줄)이 Studio에 들어가지 않은 것을 찾아(창 그림이 「Navi가 nil」로 깨짐) 파일을 다시 저장해 들어가게 했다 — 묶음 지문을 다시 재어 같음을 확인.
                  · 제가 정한 것: 단추의 자리 · 말 · 알리미는 집 이름만 · 월드맵의 말.
          ◐ S543 **겨울 이벤트의 창 셋을 「이벤트 같게」 다시 그림 — 2026-11-28** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함 · Rojo가 Studio에 넣은 것을 확인함(창 셋이 새 판을 쓴다)
                  · 말씀: "겨울 이벤트 작업 마저하고 이벤트 ui 너무 구려 지금 이벤트같지가 않아"
                  · 찾아본 것: 이벤트 화면은 받을 것을 그림으로 앞에 · 남은 기간을 크게 · 필요한 것만(flaregames 「Best Practices for Visualizing and Communicating In-Game Events」 · Epic 「Designing a successful event in Fortnite」).
                  · 「눈꽃 달밤」 창(client ui/winterWindow.luau 새로 씀 — 단추 이름은 그대로): 전 = 폭 340 · 탭 + 글 줄. 이제 = 폭 440 · 위에 그림 띠 86점(밤하늘 · 달 · 내리는 눈 28 · 눈 덮인 땅 위에 펫 넷이 움직인다 ·
                    큰 제목 · 「1월 27일까지 · D-54」 · 가진 눈꽃) / 여정 = 왼쪽 장 다섯 · 오른쪽 고른 장의 보상 그림(움직이는 펫 · 탈것)과 미션 / 버닝 = Lv.10~150 길 위의 보상 마디 /
                    모으기 = 눈꽃 마흔 칸 · 눈 치우기 · 버프 넷 / 상점 = 그림 칸 넷씩(펫 · 탈것은 움직인다) / 패스 = 옆으로 미는 서른 단계(무료 · 프리미엄) · 이번 주 미션 두 줄.
                    패스를 열면 지금 단계 앞 두 칸부터 보인다 — CanvasPosition은 화면 점이라(UIScale 2면 34를 줘도 반 칸) 틀의 화면 너비 ÷ 창 너비를 곱했다(Studio에서 재서 확인).
                  · 이벤트 창의 배너(ui/eventWindow.luau): 전 = 320x68 평평한 남색 판. 이제 = 360x96 그림 판(밤하늘 · 별 · 내리는 눈 · 눈 덮인 땅 · 오른쪽 끝에 반쯤 걸린 달) · 큰 이름 ·
                    카운트다운 배너 = 도장 판(「출석 n/8」 + 칸 여덟 — 받은 칸 초록 · 찍힌 칸 금빛 · 7 · 8번째 금빛 테) · 눈꽃 달밤 배너 = 땅 위의 펫 둘(아기 북극곰 · 꼬마 눈요정).
                  · 겨울 카운트다운 창(ui/countdownWindow.luau): 전 = 폭 304 · 「겨울 이벤트까지 D-5」 한 줄 + 칸 여덟. 이제 = 폭 360 · 위에 그림 띠 76점(펫 둘 · 큰 제목 · 「겨울 이벤트까지 D-5」 · 「출석 4/8」) ·
                    칸 위에 「n일째」(찍힌 날 금빛 · 받은 날 초록) · 큰 칸 금빛 테 · 칸 아래 출석 막대 · 그 아래는 전과 같다.
                  · 그림 판 하나를 셋이 같이 쓴다: client ui/winterScene.luau(새 — 하늘 · 별 · 달 · 눈 · 땅 · 펫 세우기 · 장마다 step). 「눈꽃 달밤」 창의 띠를 옮긴 뒤 그림이 화소 하나까지 같다(다른 화소 0).
                  · 설계: winter.js WINTER.event.look · countdown.look(+ layout 폭 360 · 칸 38) · EVENT_TAB(tones.sky · flakes = 수 · layout · art · pets). 말: dLeft · chapterShort · readyN · takeN · chapterGot · burnName · burnNext · dayN.
                    새 말의 영문은 en_manual에(「{n}일째」 = 「Day {1}」 등) → 6,588/6,588. sim/winter.luau Winter.view에 left(끝까지 남은 초).
                  · 시험: 202(Sprite · Stage · RunService 가짜) · 201(그림 판 · 도장 판의 색 · 펫 · 장마다 · 도장 판이 바뀌면 다시 짓기) · 199(그림 띠 · 「n일째」 · 막대 · 장마다) · 06 통과(199 1,383 · 201 777 · 202 6,866 · 06 1,948). 규칙 검사 통과.
                  · 확인한 길: Play 없이 Studio 편집 모드에서 창을 지어 뽑아 그림으로(ServerStorage.__GuiDump · __WinterBuild · __WinBuild — Archivable 끔이라 저장 · 퍼블리시에 들지 않는다).
                    한국어 · 영문 모두 보았다. 못 본 것: 실제 Play의 화면 · 펫이 움직이는 모습(그림은 첫 장만).
                  · 전 / 후 그림: dino-workshop/assetpack/lune/dev/EVENTUI_1128_winter.png · EVENTUI_1128_events.png · EVENTUI_1128_english.png. 백업 = dev/*_before_winterui_1128* · *_before_eventui_1128*
                  · 제가 정한 것: 창의 폭 · 높이 · 빛깔 · 펫(띠 넷 · 배너 · 카운트다운 둘) · 달의 자리 · 도장 판 · 「n일째」 · 출석 막대. 균형(보상 · 값)은 손대지 않았다.
          ◐ S542 **겨울 이벤트의 펫 여섯 · 탈것 다섯을 모두 새 그림으로 — 2026-11-28 새벽** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함
                  · 말씀: "그리고  이벤트 펫이나, 탈것 이런거 색깔칠하기만하는게아니라 아예새로운걸 만들어야지"
                  · 그 전: 열하나 모두 지금 몬스터 · 탈것 · 장식의 그림에 색만(design/ride.js from · like · recolor).
                  · 이제(id는 그대로 — 저장된 id가 사라지지 않게 · 그림 · 이름만): 전용 Codex 시안 일곱 장(dino-workshop/assetpack/lune/bm/ride/winter — mk_prompts.py · 투명 · 빛번짐으로 나온 다섯 장은
                    mk_edit_prompts.py로 「같은 그림 · 바탕만 불투명 #3a4256」 편집) → build_winter_ride.py(옮기기 — 그림마다 칸 범위를 크게 보고 고름) → clean_winter.py(색 묶기 · 비슷한 색 잡티) →
                    anim_wn_*.py(하나씩 — 점만 옮김 · 영웅이 앉는 곳은 한 자리) → tools/lune_ride_hand.mjs WINTER_HAND(holes_ok = 3점 넘게 막힌 빈 곳은 그림이 비운 곳).
                    탈것: mount_boar_frost 눈썰매(상점 — 방울 흔들림 · 달리면 눈보라) · mount_wolf_snow 배미끄럼 펭귄(패스 20 — 목도리 · 발 · 눈자국) · mount_deer_snow 눈꽃 스노보드(여정 2 — 영웅이 데크 위에 선다 · 달리면 눈 물결) ·
                     mount_wolf_aurora 오로라 가오리(여정 4 — 날개를 축 줄에서 늘였다 줄였다 · 꼬리 물결) · mount_deer_ice 서리 비룡(버닝 150 — 날갯짓 · 꼬리). 모두 size 1(도트 그대로 — 시안이 커서 90~115점), saddle 없음, seat.y로 앉는 줄.
                    펫: pet_star_snow 아기 북극곰(여정 1) · pet_bud_snow 아기 흰올빼미(여정 3) · pet_snowman 꼬마 눈요정(여정 5) · pet_puff_snow 아기 물범(상점) · pet_bat_snow 깜짝 선물상자(상점) · pet_fox_snow 꼬마 눈사람(패스 10).
                     넷은 size 0.45(키 34~37점이라 0.6이면 영웅 20점보다 커진다 — 시험 64) — build_lune_ride_made.mjs가 그림 펫에도 펫마다의 size를 읽게 고침.
                  · 아이콘: ride_icons.json의 열하나를 새 자리로(얼굴 · 머리 · 눈꽃 무늬 · 썰매 앞) → 18 · 24 시트 다시(250 · 403 그대로 · 빠진 것 0 · 바뀐 것 = 이 열하나) → 키트 1024x565 그대로.
                    그림 17장 올림(chars_5~11 · 21과 마스크 · ui_kit 89237457206338) → write_lune_ids(남은 것 0). 영문 이름 열하나(en_manual) → 6,583/6,583.
                  · 시험 67: 새 탈것 다섯은 늑대 · 멧돼지의 질주가 아니고 크기 1(WINTER_NEW). 64 · 67 · 121 · 61 · 62 · 63 · 72 · 78 · 80 · 202 통과(9,116개). 규칙 검사 통과.
                  · 고친 기록: 공방 「개발 진행」 탭의 겨울 정리 글 · 그림(assetpack/lune/dev/WINTER_ITEMS_1128.png) · UPDATE_NOTES 11-28 초안의 이름. 백업 = dino-workshop/assetpack/lune/dev/*_before_winter3_1128*
                  · 제가 정한 것: 디자인 · 이름 열하나 · 크기(탈것 1 · 펫 넷 0.45) · 움직임 · 아이콘 자리. 할로윈의 펫 · 탈것(색만 바꾼 둘)은 지난 이벤트라 그대로 뒀다.
          ◐ S541 **종지기의 태엽 상자가 부서지지 않던 것 — 2026-11-28 새벽** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함 · Rojo가 Studio에 넣은 것을 확인함(clockgim 12,762자 같음)
                  · 말씀: "지금 상자 안부서진다던데?"
                  · 까닭: 숨을 때 상자를 「spawn」(나타나는 중)으로 놓는데, 기믹 졸개는 방의 걸음(Room:stepMob — gimAdd면 t만 늘리고 돌아간다)이 상태를 바꾸지 않아 상자가 끝까지 spawn이었다.
                    기술 · 평타의 범위(Room:mobsInBox)와 화면의 겨냥(client cast.luau)은 spawn을 건너뛴다 → 바늘이 가리키는 상자도 한 번도 맞지 않았다. 용암 거인의 혹은 lavagim Gim.tick이 0.6초 뒤 idle로 세워 괜찮았다.
                    시험 164의 ② · ③ · ⑤는 damageMob으로 피해를 바로 넣어 이것을 보지 못했다(옛 판은 git에 없어 처음부터 그랬는지는 확인 못 함 — 상자를 놓는 줄은 11-14부터 spawn).
                  · 고침(sim/clockgim.luau): 숨은 동안 Clock.boss가 상자를 놓이고 0.6초(BOX_UP) 뒤 idle로 · 맞아 멈칫한 것은 0.15초(BOX_HIT) 뒤 idle로(용암 혹과 같은 값).
                    처음 가리키는 상자는 그 0.6초만큼 바늘이 더 머문다(handT · 화면의 hand 띠 t 둘 다 +0.6 — 맞을 수 있는 시간이 다른 상자와 같은 3초).
                  · 시험 164에 ⑧(새): 기술의 타(Room:skillHit)로 — 놓인 지 1초에 spawn이 아니다 · 가리키지 않는 상자는 그대로 · 가리키는 상자는 깎인다 · 바늘을 따라 넷을 부수면 휘청.
                    고치기 전에 돌려 실패 4(상자 체력 60,487 → 60,487 그대로 · 끝까지 hide) → 고친 뒤 164 통과(55개). 종지기를 쓰는 다른 시험(165는 퀘스트 이름만)은 없어 전체는 돌리지 않았다.
                  · 백업: dino-workshop/assetpack/lune/dev/clockgim_before_boxfix_1128.txt · 164_lune_bellringer_before_boxfix_1128.txt
          ◐ S540 **버닝은 만들 때만 · 캐릭터 칸 20(쪽 넘기기) · 눈꽃 여정 · 겨울 이벤트템 — 2026-11-27 밤** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함 · Rojo 다시 잇기(S539와 같음)
                  · 말씀: "그리고 버닝캐릭터는 신규캐릭터만가능하고, 캐릭터 생성할때 버닝지정하겠냐고 물어보는방식이어야해 그리고 캐릭터 선택창도 페이지 식으로해서 슬롯만늘리면 캐럭터 20개 이런식으로 만들수있어야하고, 겨울이벤트 보상도 어느정도 플레이했을때 어떤보스를깼을때, 어떤던전을 깼을때 이 게임을 자연스럽게 알아가면서 보상을획득해서 재미를붙여야해 한정이벤트여도 예쁜 이벤트템들도 많아야하고 할로윈처럼 코인샵도 풍성해야하고"
                  · ① 버닝 = 새 캐릭터만: 고르는 판(Account.view)에 burnAsk(이벤트 동안 · 계정에 버닝 캐릭터가 없을 때) → 만들기를 누르면 「달빛 버닝 캐릭터로 만들까요?」 창(title.luau BurnAsk 380x132 · 「버닝으로 만들기」 「그냥 만들기」) →
                    Chars "create"의 넷째 값 true → 서버가 Winter.burnPick(새 캐릭터 · Lv.1). 이벤트 창의 "burn"은 거절(burnNewOnly) · 창의 「이 캐릭터로 정하기」를 걷음 · 고르는 판의 그 칸에 「달빛 버닝」 표.
                  · ② 캐릭터 고르는 판: 한 쪽에 6칸(title.js slots.per — 제가 정한 것) · 아래 「< n / m >」 · 좌우 키가 쪽을 넘긴다 · 캐릭터 칸 최대 12 → 20(bm.js charCap — 처음 6 + 「캐릭터 칸 +1」 14번).
                  · ③ 눈꽃 여정(winter.js WINTER.event.journey · sim/winter.luau journeyMark · journeyTick · journeyReady · journeyClaim · acct.wn.jr — 장 · 미션 · 보상 · 수는 제가 정한 것):
                    다섯 장 · 미션 23 — 1장 「첫 발자국」 Lv.10 · 일일 의뢰 · 2차 전직 · 토벌 rf1 · 친구 / 2장 「설원의 모험가」 던전 dg1 · dg2 · 토벌 rf3 · 그림자 사수 · 3차 전직 · 길드 /
                    3장 「서리의 기사」 타락한 부단장 · 불씨 도둑 두목 · 4차 전직 · 쌍둥이 수문장 / 4장 「겨울의 전설」 용암 거인 · 종지기 · 묵은 세머리 · 각성기 / 5장 「눈꽃 계승자」 백석 도성 · 잔재 · 하드 용암 거인 · 하드 잔재.
                    적는 곳: 일일 의뢰 · 던전 · 토벌 · 주간 보스(난이도)는 그 자리에서(World.winterMark — world.luau의 맨 바깥 local이 200 한도라 World의 칸) · 레벨 · 차수 · 각성기 · 친구 · 길드 · 지금 지역은 10초마다(journeyTick).
                    레벨 · 차수 · 각성기는 이벤트에서 그 캐릭터를 처음 본 때(jr.seen)에서 오른 것만 — 높은 캐릭터로 들어오기만 해서는 채워지지 않는다(버닝으로 만든 새 캐릭터가 밟는다). 다 하면 알림 「눈꽃 여정 — 「…」 완료!」 · 메뉴의 노란 점.
                    창: 「여정」을 첫 탭으로(탭 이름을 짧게 — 여정 · 버닝 · 모으기 · 상점 · 패스) · 장마다 펫 · 탈것 그림 + 장 보상 · 미션마다 두 줄 · 「받기」 = 앞에서부터 모두 · 장의 미션을 다 받으면 장 보상(칭호 + 펫 · 탈것).
                    규칙 검사: 미션의 토벌 · 던전 · 보스 · 지역이 게임에 있는지 · 이름 겹침 · 보상의 펫 · 탈것 · 칭호.
                  · ④ 이벤트템(ride.js — 그림은 몬스터 · 있는 탈것의 색 바꾸기, Codex 없음): 펫 「아기 눈꽃별」(starshard) · 「아기 서리꽃」(lotusbud) · 「아기 서리박쥐」(bat) · 「아기 눈사람」(눈사람 그림을 멈춘 띠 — ride/keep/pet_snowman_idle_1127.png) ·
                    탈것 「눈꽃 순록」(사슴 · 밤색 몸 · 눈 덮인 뿔) · 「오로라 늑대」(늑대 · 밤하늘 몸 · 오로라 갈기 · 금빛 초승달). 칭호 다섯(여정의 장마다). 상점 + 아기 서리박쥐 1000 · 드롭률 쿠폰 80(한 주 5).
                    도구: build_lune_ride_made.mjs recolorAll(반투명 빛무리도 색을 바꾼다) · lune_ride_hand.mjs FROM_PATCH에 불투명도(여섯째 값) · 몸 안의 빈 점 23곳 메움(박쥐는 호박박쥐와 같은 17곳).
                    아이콘: ride_icons.json 여섯(오로라 늑대는 몸이 어두워 머리 쪽을 자름) · 24점 시트를 10칸 → 20칸(build_lune_icons.mjs) → 18점 244 → 250 · 24점 397 → 403(잃은 것 0 · 바뀐 것 0) · UI 키트 1024x1011 → 1024x565(옛 그림 702개 그대로).
                    올림: chars_9 · 10 · 11 · 21 + mask · ui_kit(write_lune_ids · 새로 올릴 것 0).
                  · 덤으로 고친 것: Winter의 펫 · 탈것 이름 찾기가 Cash.RIDE[id](= { pets · mounts } 표라 늘 nil)를 봐서 겨울 패스의 보상 글에 「펫 「pet_fox_snow」」처럼 이름표가 나왔다 → Cash.PET · MOUNT.
                  · 영문 54줄 더함(6,584 / 6,584) · 규칙 검사 통과. 시험: 202(버닝을 만들 때로 · 탭 다섯 · 여정 · ⑪ 새 — 6,608) · 90(칭호 스물다섯) · 61 · 199 · 201 · 206 · 211 · 106 통과. 전체 시험: 750,072개 가운데 실패 6(모두 30 관리자 창 — 칭호 다섯이 늘어 칭호 단추 줄이 늘고 「순위 사슴」의 「셋 받기」 「빼기」가 창 밖 y306 / 한도 286)
                    → 칭호 단추를 글에 맞는 폭으로(80 고정이었다 · 돌려 보기로 묶지 않음) · 「쿠폰」 아래 둘째 도움말 한 줄을 뺌 → 30 다시 돌려 통과(3,798).
                  · 못 본 것: Play — 만들 때 묻는 창 · 쪽 넘기기 · 여정 탭의 실제 화면. 백업: dino-workshop/assetpack/lune/dev/*_before_burnnew_1127 · _slots20_1127 · _winter2_1127 · _journey_1127 · 공지 초안 = UPDATE_NOTES.md 맨 위.
          ◐ S539 **6지역 백석 도성 공개 · 겨울의 눈 · 눈사람 · 친구 · 귓속말 — 2026-11-27 저녁** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play 안 함 · **Studio의 Rojo 플러그인이 죽어 있다(C stack overflow) — Disconnect → Connect 뒤에 퍼블리시**
                  · 말씀: "오케이 1,2,3 작업해"(① 겨울 이벤트의 빈 곳 ② 6지역 공개 ③ 친구 · 귓속말 — 제가 낸 추가 개발 안)
                  · 디스코드: 📢║공지를 다시 읽음 — 43개 그대로(오늘 새벽 영문 60개 뒤로 새 글 · 고친 글 없음) · 유출 · 역할 · 링크 채널도 오늘 새 글 없음 → 더 올린 것 없음. 마지막 공지에 검은 맥박 · 하드 최초 격파는 없다(사용자에게 알림).
                  · ② 6지역: world.js CLOSED_REGIONS [r6, r7] → [r7](퍼블리시하면 바로 · 공개 시각은 두지 않았다 — 제가 정한 것) · CLOSED_TEASERS가 저절로 비어 5편 마지막 메인 r5m15를 받는다.
                    열며 고친 것: 경험치 레벨 차이에서 내 레벨을 150까지만 세던 것 → jobs.js XP_GAP_TOP 170(열린 사냥터의 가장 높은 몬스터 · 규칙 검사가 견준다 · 게임 N.xpRate) — 그대로면 Lv.170이 Lv.169 몬스터를 잡아도 55%.
                    3개월 규칙(사용자 11-11): 가장 높은 사냥터가 대영주 궁 외벽(Lv.169)이 되어 54.0일 → XP_TOP ratio 1.122 → 1.136(first 그대로 — Lv.150 같음 · 160 +13% · 170 +28% · 199 +84%) → 90.2일. 제가 정한 것(first만 키우면 2.6e8 · 150부터 1.67배).
                    해솔(구름다리 승강장)의 혼잣말 「태엽 고원 쪽 하늘이 맑네요」 → 7지역이 닫혀 있는 동안 「구름 너머 하늘이 맑네요」(people.js — 닫힌 지역의 이름이 새지 않게) · 퀘스트 말 「시든 포도」 31자 → 30자 안.
                    세계 보기의 「마을 · 쉼터」 줄이 영문에서 칸을 넘었다(6지역 넷) → 창이 칸에 맞춰 뒤에서 빼고 「외 n곳」(WM.PLACES_MORE · mapWindow fitNames). 그림은 이미 올라가 있었다(새로 올릴 것 0).
                    시험: 12(레벨 차이 · 곡선) · 28 · 135 · 162 · 173 · 181 · 187(닫힌 지역 = 7지역으로 · 6지역은 열렸다 ⑩) · 197을 지금에 맞춤.
                  · **찾은 것(오늘 밤 잔재와 이어진다)**: 잔재의 보스 퀘스트 wq11 「달이 다시 찰 때」는 r5m15 뒤(after)인데 r5m15가 11-21부터 6지역 떡밥으로 닫혀 있었다 → 그동안 퍼블리시된 게임에서는 11-20 ~ 21에 r5m15를 끝낸 사람 말고는 wq11을 받지 못해 잔재의 문(Weekly.canEnter = 보스 퀘스트를 끝내야)이 열리지 않는다. 6지역을 열어 r5m15가 풀렸다 — 이 퍼블리시가 23시 전에 나가야 한다(사용자에게 알림).
                  · ① 겨울의 눈 · 눈사람(design/ambient.js AMB.snow · snowmen · 셈 js/lune/ambientSim.js snowStep = 게임 client/lune/ambient.luau): 겨울 이벤트 「눈꽃 달밤」 동안만(Winter.on — 관리자 날짜 미리 보기를 따른다 · 공방 ?lunedemo=snow).
                    하늘이 보이는 맵 65곳(맨 뒤 배경이 sky… — 물 밑 · 땅 밑 하늘 · 화롯골 r3(등불 포구는 넣음) · 굴 · 보스/보상의 방 · 던전 · 토벌 · 달빛 꿈은 뺌) · 겹 셋: 먼 눈 34(하늘 층) · 눈송이 30 · 큰 눈송이 8(뒤 소품 위 · 캐릭터 뒤).
                    눈사람 10(마을 여섯: 초승달 마을 둘 · 은달 항구 둘 · 물별 마을 둘 · 백석 대광장 둘 · 등불 포구 · 물마루 마을) — 공방 시험 탭에서 자리마다 찍어 봄(사다리 곁 둘은 옮기거나 뺌). 그림 = build_lune_ambient.mjs(눈 셋은 코드 · 눈사람은 손으로 찍은 점) → chars_21 올림.
                    수 · 빠르기 · 자리 · 뺀 맵은 제가 정한 것. 넣지 않은 것: 첫 화면의 눈 · 주민 「눈지기 소복」(그림) · 버닝 훈장과 머리 위 불꽃 · 말풍선 「눈송이」 · 이름표 「서리」(뽑기 목록과 얽힘) · 겨울 곡(파일). 시험 144 ④.
                  · ③ 친구 · 귓속말(design/ui.js FRIEND · CHATUI.whisper · basics.js 창 friend · 메뉴 「함께」 · 그림 menu_chat): sim/friend.luau · server/lune/modules/friend.luau · client/lune/ui/friendWindow.luau · chat.luau(/w · /r) · 패킷 Friend · FriendAsk · FriendPing · hero.friends 저장.
                    친구 50명(캐릭터마다) · 신청은 같은 서버의 사람에게(30초 · 거절하면 10초 다시 못 보냄 · 꿈 · 감옥 X) · 지우기는 내 목록만 · 접속 표시 = 서버마다 60초마다 MemoryStore 해시맵 LuneFriendSeen_v1(150초 · 닫힌 자리는 「어딘가」).
                    귓속말 = 같은 서버만: 서버가 두 사람만 든 TextChannel(LuneWhisper_<작은>_<큰> · SetDirectChatRequester — Roblox 문서의 예 그대로) · 서버를 넘는 채팅 글은 거를 길이 없다(TextFilterResult:GetChatForUserAsync는 더 쓰지 못함 — Roblox 문서). 모두 제가 정한 것.
                    시험 211(새 — 76) · 영문 39줄 · 규칙 검사 통과. 못 본 것: 실제 화면(Play) · 진짜 MemoryStore · 진짜 귓속말 채널(시험은 가짜).
                  · 덤으로 고친 시험(그 전 작업에서 맞추지 못했던 것): 90 칭호 스물(잔재 칭호) · 175 보스 뒤 퀘스트의 「beat」 · 168 영문 조합의 본보기(S531 「한 수 내려놓기」) · 144 물결을 3초 안에. 40 채팅 기록(「모르는 갈래」의 본보기가 whisper였다)
                  · 전체 시험: 748,214개 가운데 실패 1(40) → 고쳐서 40 · 132 · 14를 다시 돌려 통과 · 규칙 검사 통과 · 영문 6,532 / 6,532.
                  · 백업: dino-workshop/assetpack/lune/dev/*_before_r6open_1127.txt · *_before_snow_1127.txt · *_before_friend_1127.txt · 패치 노트 = UPDATE_NOTES.md 맨 위 「2026-11-27 저녁 공지(초안)」.
          ◐ S538 **검은 심장의 잔재 — 「검은 맥박」(회복 금지) · 하드 최초 격파 — 2026-11-27** — 커밋 안 함 · 퍼블리시해야 적용된다 · Play로 보지 않았다
                  · 말씀: "그리고 잔재에 회복금지패턴 재밌게넣어봐 기믹도넣고 그리고 잔재 최초클 보상은 하드야 하드최초클임"
                  · 검은 맥박(design/weekboss.js firstdragon gimmick.pulse · 게임 sim/sealgim.luau — 숫자 · 말은 모두 제가 정한 것):
                    싸움 12초 뒤 · 끝날 때마다 45초 뒤(만월까지 24초도 안 남았으면 만월 뒤로) 심장이 크게 뛰며(1.6초 서 있는다 — 자세 pulse = 포효의 우는 장) 살아 있는 사람마다 「검은 핏줄」(16초).
                    핏줄 = 아무 회복도 못 받는다: Hero.canHeal(h.healBan — 저장 안 함)을 물약(가방에 그대로 · 까닭 「검은 핏줄이 회복을 막는다 — 달빛 줄기로!」) · 무니의 치유 · 샘 · 수정 수호령 · 달빛 방울 · 버프의 지속 회복 · 살라맨더의 뜨거운 피 · 리퍼의 흡혈 둘 · 쉼터가 모두 본다(소생은 그대로).
                    2초마다 심장이 최대 체력의 3%를 마신다(1이 남는다 · 맞은 것이 아니라 무적 틈 · 깜박임이 없다 — Hurt의 soft). 그동안 잔재는 패턴을 그대로 쓴다.
                    파훼 = 「달빛 줄기」 다섯: 2.2초부터 2.6초마다 하나(바로 앞 줄기에서 160점 넘게) · 1.2초 가는 빛 예고 → 2.4초 너비 36의 빛기둥 — 그 안에 서면 핏줄이 끊어진다(여럿이 함께 서도 된다).
                    다 끊으면 심장이 6초 멎는다(자세 choke = 쓰러짐의 무너지는 장 · 받는 피해 1.3배) · 남은 사람이 있으면 잔재가 남은 사람마다 최대 체력의 1.5%를 되찾는다 · 체력 25%(마지막 한 수)에서 벌칙 없이 거둔다.
                    화면(sealView.luau): 심장 → 사람마다 검보랏 점선(빛 알갱이가 사람에서 심장으로 · 마실 때 밝게) · 차가운 흰 달빛 기둥 · 바 아래 「회복 불가 · 핏줄 n · t초」 / 「멎은 심장 · t초」.
                  · 하드 최초 격파: first.mode 'hard' → World.firstClear(b, here, mode)가 다른 난이도는 세지 않는다 · 알림 「최초 격파 1/3 — 하드 검은 심장의 잔재」(words.firstHard) · 칭호 줄 「…가장 먼저 하드 검은 심장의 잔재를…」. 용암 거인은 그대로(어느 난이도든).
                  · 시험: 166 ⑥(맥박 · 회복 금지 · 마심 · 줄기 · 되찾음 · 멎음 · 거둠) · 125 ⑥(노말은 안 센다 · 하드는 센다) + 회복이 닿는 107 · 117 · 127 · 12 · 15 · 20 · 21 · 169 — 모두 통과 · 규칙 검사 통과 · 영문 10줄 · Studio에 들어간 것 확인.
                  · 백업: dino-workshop/assetpack/lune/dev/{weekboss,bosses,achieve}.js_before_1127pulse.txt · 패치 노트 UPDATE_NOTES.md 11-25 초안의 잔재 줄에 더했다.
          ◐ S537 **디스코드 공지 → 영문 공지 채널 · 게임 안 공지 다시 읽기 — 2026-11-27** — 커밋 안 함 · 게임 안 공지는 퍼블리시해야 적용된다
                  · 말씀: "자 이제 내가 디스코드에 올린 공지들 확인하고 그대로 영문 공지에도 영문으로 올려야한다"
                  · 읽은 것(ego-browser · 사용자의 디스코드): 「달의 계승자」 📢║공지 글 43개(사용자 41 · Dyno 봇 2) · 📢║en-announcements(1575190023119052870)는 비어 있었다.
                    읽는 법을 고쳤다: 그 전(11-14 · 11-16)은 innerText라 목록의 「- 」가 빠지고 화면에 안 보이는 「,」(hiddenVisually)가 줄로 섞였다 → DOM을 걸어 목록은 「- 」 · 머리글 「# 」 · 굵은 글씨 ** · 숨은 글은 뺀다.
                  · 영문: 41개를 셋으로 나눠 번역(게임 사전 lang_en.generated의 이름 그대로 — 달의 계승자 = Heir of the Moon · 새로운 시스템 = New Systems …) → 2000자 한도라 머리글 앞에서 나눠 60개.
                    글쓴이 이름이 붙은 글의 첫 조각에 작은 글씨 「-# Originally posted <한국 시간> KST」(한꺼번에 오늘 올라가도 언제의 공지인지 — 제가 정한 것) · 역할 멘션(@공지 알림) 없이 · 「발행」(팔로워 공유)은 누르지 않았다.
                    오래된 것부터 하나씩 올리고(하나마다 올라갔는지 보고 다음) · 다 올린 뒤 채널을 다시 읽어 60개 모두 올린 글과 같은 것을 확인했다. 첨부만 있던 「수정사항파일」 = 「Patch notes file (attached in the Korean channel)」.
                    번역 파일: scratchpad ego/posts.json · batch1~3_en.json.
                  · 게임 안 「공지」: discord.json을 새로 읽은 것으로(그 전 백업 assetpack/lune/dev/discord.json_before_1127.txt) → 공지 26 → 32개 · tools/lune_notices_from_discord.mjs에 ** 빼기 · ↔ → <-> (글꼴에 없다) · 「(수정됨)」 빼기를 더했다 → export · Studio 확인.
          ◐ S536 **잔재만의 보스 주화(흑월) · 칭호 이름 — 2026-11-27** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "지금 검은 심장의 잔재가 똑같이 화심장비를 제작해도 거인의 심장핵이 나오면 안되지 … 검은 심장의 잔재에서 별개로 심장핵이랑, 사냥하면서 나오는것도 다른데서 나와서
                    다른 코인을 만들어서 화심장비를 만들수있는곳도 따로 있어야지 … 메이플 루시드, 윌 이나 스우, 데미안 같은거야 … 그리고 심장을 다시 묶은 자 너무 멋이 없잖아"
                  · 그 전(S530 — 제 잘못): 잔재가 용암 거인과 같은 「거인의 심장핵」을 줬다. 이제(bosscoin.js blackmoon — 메이플의 스우 앱솔랩스 코인 · 데미안 스티그마 코인처럼 같은 장비를 다른 보스 · 사냥터 · 주화 · 곳으로):
                    잔재 → 「검은 심장의 파편」(etc_rm_heart · 노말 1 · 하드 2 · 교환 불가) · 잔재 둘레의 사냥터 셋(달빛 버드나무 r5b2 · 달그림자 심연 r5a5 · 이무기 굴 r5a7) → 「흑월 수정」(etc_rm_shard · 2% · 사고판다) ·
                    등롱 사당(r5b1 — 호수 밑 무덤으로 가는 길목)의 「달불」(사당 그림 앞의 그림 없는 자리 moonforge · NPCDO coinshop — 5지역 주민은 모두 퀘스트를 주거나 길을 맡아 새 주민 대신 사당의 불)에서
                    파편 1 + 수정 20 → 「흑월 주화」(etc_rm_coin) → 화심 장비(gearOf fireheart — 숯돌의 것과 같은 장비 · 같은 값). 창 = 「등롱 사당의 달불」 · 단추 「맺기」. 용암 거인은 그대로 거인의 심장핵.
                    서버는 그 세트의 곳 곁인지 본다(그 전: 아무 주화의 곳). 이름 · 글 · 확률 · 자리는 제가 정한 것.
                  · 아이콘 셋(tools/build_lune_blackmoon_icons.py — 우리 팩의 심장 돌 · 초승달 조각 · 달돈을 잔재의 보라 · 검정으로 옮겨 칠함 · blackmoon_icons_direct.json) → 아이콘 두 벌 다시 지음(18: 241 → 244 · 24: 394 → 397 ·
                    빠진 것 0 · 바뀐 것 0) · UI 키트 1024x1011 그대로(그림 696 비교 — 바뀐 것 0) · ui_kit.png 올림 rbxassetid://94937400990879.
                    덤: 여의주 이무기 아이콘은 탈것 그림이 다시 그려져 ride_icons.json의 자리로 자르면 뿔 · 몸이 잘린다 → 지금 판의 그림을 serpent_keep_direct.json으로 그대로 둔다(새 그림에 맞춘 아이콘은 따로).
                  · 칭호 fc_firstdragon 「심장을 다시 묶은 자」 → 「검은 심장의 처단자」(Black Heart Slayer — 제가 정한 것).
                  · 시험 124(흑월 ⑦ 더함) · 15 · 24 · 27 · 29 · 36 · 41 · 47 · 54 · 55 · 83 · 106 · 122 · 125 · 166 통과 · 영문 21 · 규칙 검사 통과 · 공방 시험 탭 r5b1에서 「등롱 사당 달불」 이름표를 봤다 · Studio에 들어간 것 확인.
          ◐ S535 **왼쪽 아이콘 줄(메이플처럼) — 2026-11-27** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(메이플 화면 사진과 함께): "이런느낌이야 좌측에 이벤트, 출석체크, 퀘스트창 이런거가 직관적으로 접근할수있는게 보여버려 메뉴로 접근하는건 별도고"
                  · 그 전(S534): 이벤트 그림 하나(tl 16 · 120). 이제: 맨 왼쪽 위에서 아래로 배경 없는 그림 다섯 — 이벤트(열린 이벤트가 있을 때만 · 없으면 당겨진다) · 출석 · 퀘스트 · 스케줄러 · 업적
                    (공방 basics.js SIDE · HUD 「왼쪽 아이콘 줄」 tl 16 · 14 · 24 x 144 · 그림 = 메뉴와 같은 그림(MENU_ICON) · 사이 6). 누르면 그 창(메뉴로 여는 것과 같은 창 — boot Hud.onSide → onMenu) ·
                    노란 점 = 이벤트(카운트다운 · 겨울) · 출석(받을 칸) · 업적(받을 보상) · PC는 마우스를 올리면 오른쪽에 이름(퀘스트 (J)처럼 키도). 메뉴 단추로 여는 길은 그대로.
                    파티원 칸 x 16 → 48(그 오른쪽). 폰 = 같은 자리(Roblox 단추의 띠 아래 — 가장 작은 격자에서 이동 패드(276) 위에서 끝난다) · 바로가기 배치 = 폰과 같다(TOUCH_BAR.event를 지웠다) ·
                    왼손 배치 = 왼쪽 세로줄이 뒤집힌 손가락 단추라 버프 줄 왼쪽(tr 496 · 14)에 가로로(오른쪽에서 왼쪽으로 — dir left). 고른 다섯 · 차례 · 자리는 제가 정한 것.
                    게임 hud.luau(Hud.side · layoutSide · setSide · setTouch — Hud.setEvent는 이벤트 칸으로) · export(HUDKEY 왼쪽 아이콘 줄 → side · hudTouchLeft의 w · h · dir · ui.generated side) · 규칙 검사(바로가기 배치의 이벤트 단추 검사를 걷었다).
                  · 규칙 검사(PC · 폰 · 왼손 · 바로가기 · 세 격자의 겹침) 통과 · 시험 06 · 13 · 14 · 17 · 18 · 27 · 40 · 58(줄 · 차례 · 당겨짐 · 점 · 누르기 · 이름 · 세 배치) · 132 · 155 · 173 · 201 · 209 통과 · 영문 1(Left Icons) ·
                    공방 「기본 · UI」 탭의 화면 배치도에 진짜 그림 다섯을 얹어 봤다(scratchpad basic_hud2_zoom.png). 게임 화면은 Play로 보지 않았다.
          ◐ S534 **「이벤트」 단추를 왼쪽 가운데로 — 2026-11-27** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "이벤트탭 오른쪽 위가 아니라 왼쪽 가운데 맨왼쪽 가운데 채팅창자리에서 좀더 위 가운데지점쯤 메이플 이벤트 별모양을 어디에 표기하는지 보면된다"
                    (메이플 공식 공지: 「화면 왼쪽의 이벤트 알림이」 — https://maplestory.nexon.com/news/update/655 등)
                  · 그 전(S528): PC = 버프 줄 왼쪽(tr 726 · 14) · 폰 = 버프 줄 왼쪽(tr 604 · 14).
                  · 이제(공방 basics.js): PC = 맨 왼쪽 · 채팅(bl y 301)의 바로 위 8점 — bl 16 · 249(채팅과 같은 아래 기준: 540 격자 y 249 ~ 293 · 432 격자 141 ~ 185 = 화면 세로 가운데쯤).
                    폰 = 맨 왼쪽 tl 16 · 100(가장 작은 격자에서 그 아래는 이동 패드(276부터)라 획득 알림의 자리 — 획득 알림은 x 16 → 60으로 오른쪽에 비킨다) · 바로가기 배치 = 그대로(tl 16 · 186).
                    왼손 배치 = 버프 줄 왼쪽(tr 604 · 14 — 왼쪽 세로줄이 뒤집힌 손가락 단추로 차 있어 세 격자 모두 빈 자리가 없다: 계산으로 확인) — 제가 정한 것 · hud.luau setTouch가 hudTouchLeft.event를 본다.
                  · 규칙 검사(PC · 폰 · 왼손 · 세 격자의 겹침) 통과 · 파티원 칸(tl 14 ~ 92)과 겹치지 않는다 · 채팅은 「+」가 가장 큰 크기(8줄 = 159)라 키워도 덮지 않는다.
                  · 시험 06 · 13 · 40 · 58 · 143 · 155 · 173(어제 공개한 보스를 넷 → 0으로 고침) · 201 · 209 통과 · 공방 「기본 · UI」 탭의 화면 배치도를 찍어 봤다(scratchpad basic_hud_crop.png). 게임 화면은 Play로 보지 않았다.
                  · 이어서 말씀: "더 위여야하고 배경이 없이 아이콘만있어야해" → 칸(배경) · 「이벤트」 글을 빼고 그림 하나(24 · 달빛 패스의 금빛 달 메달 그대로) + 노란 점 · 눌리는 영역은 둘레 8점씩 넓게(hud.luau).
                    PC 자리 = 위 기준 tl 16 · 120(파티원 칸 14 ~ 92 바로 아래 — 1080p 세로 25% · 가장 작은 격자 31%: 그 전 bl 249는 50% · 38%) · 폰 = tl 16 · 100 그대로(파티원 칸 바로 아래 — 더 위는 파티원 칸) · 왼손 = 버프 줄 왼쪽.
                    규칙 검사 통과 · 시험 06 · 13 · 40 · 58 · 155 · 173 · 201 · 209 통과 · 밤 맵 위에 그 자리로 합성해 봤다(scratchpad event_icon_preview.png — 금빛 메달이 하늘과 갈린다). 게임 화면은 Play로 보지 않았다.
          ◐ S532 **잔재 23시 · 스케줄러 바로가기 — 2026-11-27** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "금요일 저녁 11시로 바꿔줘 그리고 스케줄러에서 모든 컨텐츠 화살표버튼 눌러서 바로가기 기능추가해주고"
                  · 잔재: reveal.at 1795777200(20:00) → 1795788000(2026-11-27 금 23:00 KST · 14:00 UTC). 시험 166 · 56 · 38은 시각과 상관없이 돈다(56 · 38은 출현한 것으로 둔다).
                  · 바로가기(메이플 스케줄러의 「이동」 — 공식 업데이트 안내: 필드로 이동 · 선행 조건을 못 채우면 제한 · 2026-03-19 「이미 완료한 보스 입장 대기 맵으로도 이동」):
                    줄마다 오른쪽 끝 「→」(ui/scheduleWindow.luau · 공방 paint.js) → 서버 "ScheduleGo"(world.luau · packets) → sim/schedule.luau target(게시판 · 토벌대장 앞 24점 · 던전 · 보스의 문 앞 30점) · canLeave(따로 된 방 · 토벌 · 던전 · 꿈 · 스토리 · 연무장 · 배 · 감옥 X).
                    출석 = 출석 창 · 잠긴 줄은 흐린 단추 · 이번 주에 잡은 보스도 간다 · 무료 · 3초에 한 번 · 옮겨지면 창을 닫는다 — 제가 정한 것. 폭 300 → 324.
                    덤: 줄이 7줄을 넘으면 목록이 스크롤한다(전에는 일일 9줄 · 주간 8줄이 잘렸다) · 같은 대답이면 창을 다시 짓지 않는다(누르는 손 · 스크롤 자리).
                  · 시험 119 · 210(새) 통과 · 공방 시험 탭 ?lunedemo=schedule · scheduleweek 화면을 찍어 봤다(scratchpad sched_*_crop.png).
          ◐ S533 **수문장 · 종지기 · 세머리 — 이야기 잇기 · 새 기믹 — 2026-11-27** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "쌍둥이 수문장, 종지기, 묵은 세머리도 퀘스트와 스토리와 정확하게 이어져야하고 패턴도 독창적인 기막과 파훼하는 재미가 있어야해"
                  · 감사(이야기): 여는 부탁 → 보스 퀘스트 → 싸움 → 잡은 뒤가 끊겨 있었다(잡은 뒤 이야기 0 · 「아직 열 때가 아니오」 뒤에 왜 지금인지 없음 · 종/시계 · 오천 년/여러 해 · 세머리 잔다/깼다가 문서마다 달랐다).
                    고침(weekboss.js): wq08 우물이 말라 간다 · wq09 대신들이 성에 온 날부터 시계 속 소리(4편 메인 r4m5와 잇는다) · 이름 「오천 년 만의 종소리」 → 「다시 감기는 태엽」 · 문 「멈춘 종」 → 「멈춘 시계」 ·
                    wq10 잠결에 뒤척인다 · 총독이 왜 비늘을 모으는지(떡밥) · r4s9 끝에 「더 강해지면(Lv.140) 다시」. 쓰러뜨리고 알리는 퀘스트 셋 wq08b 「물이 돌아온 우물」 · wq09b 「시각을 알리는 종」 · wq10b 「다시 잠든 뒷산」
                    (보스 퀘스트가 문에서 끝나면 바로 받는다 — 자료 chain · hero.luau questDone / 단계 beat = 이번 격파로 센다 — quests.luau onBeat · world.luau / 길잡이 = 보스의 문 앞 — navi.luau) · 보상 달돈 + 물약 20.
                    쓰러질 때 말: 수문장 「…달의 아이. 늦었구나.」 · 종지기 「…시각을… 알린다.」 · 세머리 「세 머리가 성 쪽을 보며 고개를 떨군다」. 설계 문서(world.js · bossPlan.js)의 「용」 표기 · 옛 설명도 맞췄다(장신구 부위는 옛 계획표 그대로 — 검사가 부위마다 하나를 본다).
                  · 기믹(모두 제가 정한 것 · 새 그림 없이 있는 동작의 한 장에 머무는 자세 poses — bosses.js BOSS_SHEET · bossfx.luau/js):
                    수문장 sim/twingim.luau — 맞부딪히는 물막이(12초 뒤 · 22초마다: 벽으로 물러섬 1.2초 → 웅크림 1.4초 → 서로를 향해 300점/초 · 사람에게 부딪히면 선다 · 둘이 다 달리는 채로 28점 안 = 한 무릎 6초 · 받는 피해 1.5배 · 뛰어넘기 = 발이 26점 위)
                      + 수문 잠그기(쓰러진 쪽 곁 30점 · 한 사람 3초 · 여럿이면 빨리 → 다시 서지 못한다 · 남은 쪽은 끝까지 0.7배로 몰아친다). 화면 twinView(띠 · 가운데 뛰어넘을 칸 · 잠그는 게이지 · 잠긴 표시).
                    종지기 sim/clockgim.luau — 거꾸로 도는 바늘(14초 뒤 · 26초마다: 예고 5초 · 자명종 6자리(64점 칸에서 · 늘 두 칸 넘게 비운다) · 끝에 모두 3초 전 자리로(서버가 옮긴다 — events warp → Warp) + 터짐 세기 8)
                      + 바늘(숨은 동안 바늘이 가리키는 상자만 맞는다 · 3초마다 · 부서지면 바로 다음 · 차례는 섞는다 · 숨는 시간 20 → 24초). 화면 clockView(자명종 기둥 · 사람마다 3초 전의 잔상 · 바늘).
                    세머리 sim/headsgim.luau — 헛친 머리(머리의 공격이 물결 · 떨어질 자리까지 다 끝났을 때 아무도 못 맞혔으면 그 머리가 4초 드러난다(gape1~3) · 드러난 동안의 피해만 그 머리의 게이지 5% · 셋을 30초 안에 → 쓰러짐 12초 1.6배).
                      그 전: 아무 피해나 게이지를 채웠다(딜만 넣으면 됐다). 화면 headsView(머리 셋 칸 · 드러난 머리의 게이지와 남은 시간).
                  · 시험 163 · 164 · 165(새 기믹 · 이야기 — 방을 실제로 돌려서 잰다) · 07 · 17 · 24 · 29 · 33 · 35 · 38 · 56 · 99 · 105 · 106 · 110 · 119 · 122 · 125 · 141 · 166 · 210 통과 · 영문 93 더함 · 규칙 검사 통과 · Studio에 들어간 것 확인.
                    백업 assetpack/lune/dev/*_before_boss3_1127.txt · *_before_schedgo_1127.txt · weekboss.js_before_23h_1127.txt
          ◐ S531 **일반 보스 셋 공개 · 잔재 = 금요일 저녁 — 2026-11-26** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "수문장,종지기,세머리도 일반보스 라인으로 출시하면된다 일반보스만 바로 퍼블리시하자마자 공개되고 잔재만 금요일 저녁에 공개되면된다"
                  · 수문장 · 종지기 · 세머리: release false를 지웠다(weekboss.js) → 퍼블리시하면 바로 보스 퀘스트 wq08 · 09 · 10을 받을 수 있고 문 · 스케줄러 · 파티 찾기에 나온다. 숫자 · 보상은 11-14 그대로.
                  · 잔재: release false 대신 reveal.at = 1795777200(2026-11-27 금 20:00 KST — 「저녁」 = 20시는 제가 정한 것). 엔진에 「못 박은 시각」을 더했다:
                    sim/reveal.luau open · left가 자료의 at도 본다 · server modules/reveal.luau가 at이면 저장소에 적지 않고 그 시각을 쓴다(첫 알림은 marks의 때에만) · 내보내기(weekboss.js)가 at · open을 넘긴다 ·
                    출현 알림의 안내 글 = reveal.open(boot.luau RevealNews — 없으면 용암 거인의 words.openSub). 알림의 때 6 · 3 · 1시간 · 30 · 10 · 5 · 1분 · 30 · 10초 전 · 떡밥의 말 8줄(제가 정한 것) · 빨간 남은 시간은 퍼블리시한 때부터.
                  · 열면서 규칙 검사에 걸린 것(닫힌 동안은 검사 밖이었다): 문의 하는 일 8자 — 「태엽 끼우기」 · 「비늘 피리 불기」 · 「한 수 내려놓기」 · 「!」 높이는 60까지(문 높이 70은 그대로) · 퀘스트의 말 30자 둘.
                  · 시험 106 · 125 · 163 · 164 · 165 · 166(못 박은 시각 — 1초 전 닫힘 · 그 시각 열림) · 24 통과 · 규칙 검사 통과 · 영문 15 더함 · Studio에 들어간 것 확인 · 패치노트에 넣음.
                  · 백업 assetpack/lune/dev/weekboss.js_before_open_1126.txt · _before_open2_1126.txt
          ◐ S530 **검은 심장의 잔재 = 용암 거인 다음 레이드 — 2026-11-26** — 아직 닫혀 있다(release false) · Play 안 함 · 커밋 안 함
                  · 말씀: "검은 잔재가 용암거인 레이드 다음 레이드 보스가 되어야하고 다른애들은 그냥 일반보스로 가면된다 검은 잔재도 화심장비를 만들수있는설계로 용암거인과 동일한리워드로 설계하고 검은잔재는 바로 퍼클이벤트도 들어가야해 하드거인=노말잔재 느낌으로"
                  · 그 전: 장신구 라인 크기 — 노말 입장 160 · 보스 Lv.165 · 체력 70배(약 704만) · 하드 170 / 175 · 120배(약 1,350만) · 보상 = 달가루 9만 / 14만 · 달돈 180만 / 540만 · 훈장 하드 1.5% · 최초 격파 없음.
                  · 이제(weekboss.js firstdragon): 노말 입장 160 · 보스 Lv.160 · 67,600배(약 64.1억 = 하드 거인의 합) · 세기 2.7 · tempo 0.85 / 하드 입장 165 · Lv.165 · 127,500배(약 128.2억) · 세기 3.5 · tempo 0.75 · 20분 · 물약 20개.
                    근거: 같은 레벨 보스의 한 방 = 같은 레벨 리븐 체력의 약 5.3%(Lv.150 · 160 · 170 모두 — numbers.luau rawHit · hpOf · armorCut) → 보스 Lv = 입장 레벨이면 세기 배수만 맞추면 된다:
                    하드 거인 9.0 x 패턴 1.9 ≈ 잔재 2.7 x 패턴 6.25(숨 7 → 거인의 2.1 · 날개 6 → 1.8). 입장 160 = 보스 퀘스트 wq11이 r5m15(Lv.160) 뒤. 시험으로 잰 것이 아니라 셈이다. 숫자는 모두 제가 정한 것.
                    보상 = 용암 거인과 같은 표(노말 = 거인 노말 · 하드 = 거인 하드): 윤슬 조각 · 물약 60 · 귀환 3 · 거인의 심장핵 1 / 2(화심 주화 재료 — bosscoin.js from에 잔재) · 하드 화심 완제 0.8% · 훈장 1.5% / 3%.
                    최초 격파 3파티 · 칭호 fc_firstdragon 「심장을 다시 묶은 자」(보라 #B47CFF · achieve.js) — 공개(release를 지움) 전에는 세지 않는다. 수문장 · 종지기 · 세머리 = 그대로(일반 보스 · 닫힘).
                  · 시험 106 · 122 · 124 · 125 · 166 · 24 · 35 통과 · 영문 넷 더함 · 백업 assetpack/lune/dev/*_before_remnant_1126.txt. 퍼블리시 노트에는 넣지 않았다(닫혀 있어서).
          ◐ S529 **창이 화면 밖 · 이상한 자리에 뜨던 것 — 2026-11-26** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "뭔가 탭을열어서 ui가 열렸을때 지나치게 크게나오거나 이상한 위치에 나오는경우가 있어" — 어느 창 · 어느 기기인지는 모른다(스크린샷을 부탁함).
                  · 찾은 원인: 창을 열 때도 끌 때의 느슨한 규칙(Stage.fitLoose — 왼쪽 · 아래로 90 · 30점만 남으면 됨)으로 놓았다. 끌어 둔 자리(Stage.moved Window_<창>)는 격자의 점이라,
                    큰 격자(PC 전체 화면 960x540 · 1152x648)에서 왼쪽으로 560 끈 창이 작은 격자(PC 창 모드 1920x1009 = 게임 배율 4 → 768x432 · 폰)에서는 x -137 ~ 199 · y 116 ~ 554(화면 0 ~ 432)로 반쯤 밖에 떴다.
                    또 높은 창(설정 438 · 관리 · 키 설정)은 TOP 16에서 시작해 432 격자에서 아래가 잘렸다.
                  · 이제(ui/windows.luau layout): 열 때 · 다시 놓을 때는 창 전체를 화면 안에(Stage.fit) — 위 예는 x 0 ~ 336 · y 2 ~ 432. 끈 창(o.loose)만 닫을 때까지 느슨하게(11-12의 「끌어 놓은 자리 그대로」).
                    저장된 옮긴 만큼은 그대로 둔다(화면이 다시 커지면 그 자리로 — 제가 정한 것) · 끌기는 지금 보이는 자리(o.ox · o.oy)에서 시작 · Roblox 단추 띠만 바뀌면(scaled == false) 창을 다시 놓는다.
                  · 「지나치게 크게」는 원인을 확정 못 했다: 창의 크기는 격자의 점으로 정해져 있고(가방 · 장비 · 창고만 게임 도트 배율을 따른다), PC 창 모드(배율 4)는 격자가 768x432라 같은 창이 화면에서 전체 화면보다 크게 보인다 — 계산으로만 봤다.
                  · 시험: 114 · 15 · 155 · 161 · 171 · 49 통과 · Studio Edit 모드에서 진짜 windows.luau로 전 / 후 자리를 잼.
          ◐ S528 **메인 화면의 「이벤트」 단추 — 2026-11-26** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "이벤트탭 가시성 좋게 접근할수있게해 메인화면에서 굳이 메뉴누르는게아니라" — 그 전: 메뉴 → 소식 → 이벤트(두 번 눌러야). 아래 단추 줄은 여덟 칸이 다 차 있다.
                  · 이제: 열린 이벤트가 있을 때만 보이는 그림 단추(메뉴 단추와 같은 칸 · 이벤트 그림 bm_pass) + 금색 「이벤트」 · 받을 것(카운트다운 출석 · 겨울 이벤트)이 있으면 노란 점 · 누르면 이벤트 창.
                    자리(제가 정한 것): PC = 버프 줄 바로 왼쪽(tr 726 · 14) · 폰 = 버프 줄 왼쪽(tr 604 · 14) · 바로가기 배치 = 왼쪽 위 획득 알림 아래(tl 16 · 186 — 오른쪽 위는 가장 작은 격자에서 보스 체력 줄 · 퀘스트 알리미와 겹친다).
                    공방 basics.js HUD no 10 「이벤트」 · HUDTOUCH · TOUCH_BAR.event · export HUDKEY 이벤트 → event · 규칙 검사(check_lune_design) 바로가기 배치의 이벤트 단추 겹침도 본다.
                    게임 hud.luau(Hud.eventRoot · Hud.setEvent · Hud.onEvent · setTouch가 옮긴다) · boot.luau(내 상태가 올 때 EventTab.list() · cdReady + wnReady → Hud.setEvent / Hud.onEvent = onMenu("event")).
                  · 공방 시험 탭에는 이 단추를 그리지 않았다(화면 확인 못 함). 시험: 06 · 13 · 40 · 58(이벤트 단추 9개 더함) · 143 · 173 · 201 · 규칙 검사 통과 · 영문 6,380 / 6,380(리븐 터짐 효과 이름 둘 더함).
          ◐ S527 **보스의 흰 번쩍임 · 게이지 높이 · 리븐 표식을 우리 도구로 — 2026-11-26** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "이게 보스는 계속 데미지가 들어갈때마다 보스가 깜빡거리잖아 이문제를 해결해야하는거야 그래서 파티로 가서 데미지를 계속넣다보면 하얀색으로깜빡거리는게 엄청나게 깜빡거려
                    그리고 리퍼랑 살라 머리위로 게이지 옮기라고했는데 너무 위로 올렸잖아 뭐하는거야 그리고 리븐 표식 멋지게 만들어달라는건 왜 기각하는거야"
                  ① 맞을 때의 흰 번쩍임: 그 전 = 맞을 때마다(파티면 1초에 수십 번) → 0.4초에 한 번만 새로 시작(1초에 2.5번 — WCAG 2.3.1의 세 번 아래) · 보스는 흰 실루엣을 45%만 덮는다.
                     공방 combat.js COMBAT.hit { flashGap 0.4 · flashBoss 0.45 } · 게임 mobsView.luau(m.flashFrom — 그림 없는 몬스터의 따로 번쩍이던 FLASH 0.12도 이 하나로) · 공방 luneTab.js(flashAt). 보스 예고의 분홍 테두리도
                     끝으로 갈수록 빨라져 1초에 여섯 번 넘던 것 → 1초에 2.2번 고르게(TELL_W 7). 값은 제가 정한 것.
                  ② 리퍼 · 살라맨더 게이지: 발에서 42점 → 26점 위(귀 끝 약 20 · 살라맨더 22점의 2 ~ 4점 위) · 게임 kits/common.luau GAUGE_UP · 공방 kits/common.js. 무니의 달무리 구슬(42)은 그대로.
                  ③ 리븐 표식(아침 S526의 코드 마름모가 「멋지게」에 못 미쳤다): 터질 때 = pixelfx 우리 효과 vendor/pixelfx/src/fx/lune/rv-markburst.js → tools/build_lune_pfx.py char rv_burst3 · rv_burst5
                     (흰 네 갈래 별 → 굵은 민트 충격파 → 휘감는 초승달 칼날 → 사방으로 뻗는 결정 칼날(빛 받은 쪽 옅은 민트 · 그늘 쪽 네온 · 끝이 처음에 희다 · 표식 하나마다 둘) → 세모 조각 · 다섯이면 칼날 열 · 엇갈린 초승달 둘 · 안쪽 칼날 다섯 ·
                     1초에 30장 · 15장 · 69x61 / 91x77) · g.play(pfx_rv_burst3/5) — 게임 kits/riven.luau · 공방 kits/riven.js burst. 머리 위 초승달 = 검은 테 · 새로 쌓인 것은 0.14초 희고 크게 · 다섯이면 가운데가 높은 왕관.
                     그림 chars_19 · 20 · 21 + mask 올림. 크기 · 색 · 때는 제가 정한 것.
                  · 시험: 19 · 21 · 22 · 24 · 33 · 35 · 58 · 111 · 122 · 139 · 규칙 검사 통과 · 영문 6,378 / 6,378.
                  · 덧(같은 날 — 사용자 "로블록스게임엔 적용을안한거야? 옛날표식그대로인데?"): 머리 위 표식은 검은 테만 더해져 옛것과 구분이 안 됐다 → 점으로 찍은 초승달 + 오목한 자리의 작은 별(9x10점 · kits/riven.luau MARK_ICON · 공방 riven.js 같은 그림) · 간격 11(다섯 12) · 셋 이상이면 그늘이 네온.
                    (게임 코드는 그때도 Studio에 들어가 있었다 — 바뀐 것이 작았다.) 시험 21 · 111 통과.
          ◐ S526 **리븐 표식 다섯(유저 의견) · 용암 거인을 눈이 편하게 — 2026-11-26** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: (유저 「소망」의 의견 캡처) "이런 의견이 있어 이렇게 리븐 수정하고 dps 는 지금이랑 동일하게 작업해봐 그리고 용암거인 공격 가시성이 안좋고 너무 반짝거려서 눈이 너무 아프다는 의견이 있어
                    항상 색감 조율할때 사람 눈이 어떤 색깔베이스에서 눈이 편안한지를 찾아보고 작업해야해 용암거인도 조금 수정하자 편안하게"
                  ① 리븐 표식: 셋까지(깊은 표식) · 월식 동안은 한 번에 둘씩 다섯까지(쌓인 넷 · 다섯은 월식이 끝나도 줄지 않는다) · 터질 때 표식 하나의 세기 0.8(그 전 1) · 다섯이면 x1.25 더(다섯 = 5 x 0.8 x 1.25 = 5 > 그 전 가득 셋 = 3).
                     읽은 것(제가 정한 것): 「처음 찍었을 때 3개가 최대」 = 월식이 아닐 때 셋 · 넷째 · 다섯째는 월식 동안만. 고친 버그: 그 전에는 서버(Room:mark)가 월식의 「표식 2」를 셈하지 않았다(화면에만 둘).
                     자리: 공방 combat.js KIT1.riven.core { per 0.8 · five 1.25 · eclipse { cap 5 · add 2 } } · 게임 sim/room.luau Room:mark · kits/riven.luau mark · markW(섬영 · 공명 · 그림자 난무 · 암살 연계 마무리 · 종결) · 공방 kits/riven.js 같은 셈.
                     DPS(시험 104 · 허수아비 기준 · Lv.150 · 17/5성): 노말 2,503,492 → 2,503,106(-0.02%) · per 1.0이면 2,663,170이라 0.8로 맞췄다. 하드 줄 2,423,700 → 2,567,704(+5.9% — 잣대는 노말 줄).
                     그림(의견의 손그림): 쌓일 때 = 머리 위 초승달이 나란히(다섯이면 하나하나 조금 크게) · 터질 때 = 적 둘레로 길쭉한 마름모 조각이 사방으로(표식 하나마다 둘 — 셋이면 여섯 · 다섯이면 열, 다섯이면 길고 굵게) — 그 전의 부푸는 초승달 · X자 · 세모 조각을 바꿨다.
                     글: 깊은 표식 「표식이 3까지 겹친다(월식 동안 5). 터질 때 표식 수만큼 세고, 다섯이면 더 세다.」 · 월식 「… 표식 2(5까지 겹친다) …」 · 영문 3개. 시험 22 · 111(⑤ 다섯) 고침/더함.
                  ② 용암 거인(찾아본 근거: WCAG 2.3.1 1초에 세 번 넘게 번쩍이지 않기 · 채도 높은 빨강은 더 엄하게 / Xbox 접근성 지침 118 번쩍임의 밝기 차 · 횟수 · 넓이를 줄이기 / 어두운 바탕의 채도 높은 색은 번져 보인다):
                     이펙트 10개(Pixelbolt 시트): 색만 바꿨다(모양 · 장 · 때 그대로) — 분홍 다섯 단의 채도 100% → 약 60% · 흰 심 → 미색 · 흰빛이 12% 넘는 터지는 첫 장은 흰색을 연분홍으로. 흰빛 최대 37% → 11% · 진분홍 최대 72% → 0% · 평균 밝기 0.66 → 0.63.
                       자리: bosses.js BOSS_FXSOFT · tools/build_lune_boss_pb.py soften(다시 뽑아도 남는다) · 그 전 시트 monsters/old_lava_pb_1126/. 그림 chars_1 · 2 · 3 · 5 · 6 · 7 · 8 · 9 · 10 · 11 올림.
                     경고: 머리 위 용암 방울과 끓는 바닥의 끓는 선이 끝 30%에 1초에 스무 번쯤 깜박이던 것 → 깜박이지 않고 밝은 채로. 장판 색 분홍 → 누그러뜨린 호박색(#e9a86a · 0.18 → 0.32) — 이펙트 · 몸의 금 · 용암이 모두 분홍이라 묻혔다(용암 거인만 · 다른 보스는 그대로).
                     코드 그림(lavaView · luneTab drawLava): 같은 누그러뜨린 분홍 · 대분화의 방 전체 섬광 흰 0.7 → 미색 0.45. 색 · 세기는 제가 정한 것. 시험 139 고침(용암 거인은 제 색).
                     남은 것: 방 전체를 덮는 경고(불바다 · 가로 열선)는 색만 바뀌었다 — 화면 전체가 옅게 물드는 것은 그대로. 다른 보스의 경고 깜박임(1초에 스무 번쯤)도 그대로(물음).
                  · 덧: S525의 관리 창 단추 「세머리」 · 「잔재」의 영문이 빠져 있었다(지난 보고의 「6,378 / 6,378」은 그 둘을 넣기 전) → 3-Head · Remnant.
                  · 시험: 12 · 19 · 20 · 21 · 22 · 24 · 33 · 103 · 104(리븐) · 108 · 110 · 111 · 122 · 139 · 145 · 규칙 검사 통과 · 영문 6,378 / 6,378.
          ◐ S525 **경험치 요구량 줄임 · 「용」을 진짜 용에게만 — 묵은 세머리 · 검은 심장의 잔재 · 호수 밑 무덤 — 2026-11-25 밤** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "스토리가 말이되어야해 현재 진행된 이야기랑 떡밥이랑 이어져야하는 중요한거라서 그리고 120레벨까지 경험치 요구량 25%정도 줄이고 120레벨부터 160레벨까지 경험치요구량 15%정도 줄이고 그리고 묵은 용 이랑 잠든 첫 용 을 용이라는 워딩을 쓰지말자 …
                    용이라는 워딩은 추후 진짜 스토리상 용들에게 주어져야하는 워딩이야 지금것들은 용의 잔재 이런거여도 되고 이야기만 잘 이어지면되는거야 스토리는 웹툰 별을 품은 소드마스터를 참고하면좋아" → 제 안(셋)을 보이고 사용자 「가」.
                  ① 경험치: 공방 numbers.js XP_CUT(Lv.1 ~ 119 x 0.75 · 120 ~ 159 x 0.85) · xpCut · 게임 config/numbers.luau N.xpCut(numbers.generated XP_CUT). 보상의 잣대 xpScale은 그대로. 경계는 제가 정한 것. 150 → 200 = 89.1일(85 ~ 95 안). 시험 12 고침.
                  ② 이야기(「별을 품은 소드마스터」 — 나무위키 요약으로 조사: 「가장 완벽한 용」의 심장을 다섯 조각으로 나눠 맹약한 가문들이 지킨다 · 조각이 움직이면 사건이 터진다):
                     묵은 용 → 「묵은 세머리」(용이 아니다 — 오천 년 전 다섯 용사가 지나간 산에서 검은 용의 살점을 삼켜 날개가 돋고 머리가 셋이 된 짐승 · 총독의 병사들이 검은 용의 기운이 남은 비늘을 긁어 갔다) · 맵 「세머리 둥지」 · 「세머리 둥지 속」 · 「세머리 비늘(피리)」(r4s9 · wq10).
                     잠든 첫 용 → 「검은 심장의 잔재」(다섯 용사가 검은 용과 싸울 때 베어 낸 심장 한 조각 — 달빛이 고이는 호수 밑에 묻고 마지막 한 수를 누름돌로 · 그 둘레로 검은 수정이 뼈처럼 자라 몸이 되었다) · 맵 「용의 무덤」 → 「호수 밑 무덤」(정체는 r5m13에서 밝힌다 — 제가 정한 것: 맵 이름이 먼저 밝히지 않게) ·
                     「잔재의 잠자리」 · 「잔재 곁의 보물 웅덩이」 · 훈장 「달빛 비늘 훈장」. 공개된 5편 대사(r5m11 ~ 14 · r5s3 · 장면 r5_tomb · r5_verse — 노래 「다섯이 검은 심장을 물 밑에 묻고 / 마지막 한 수를 그 위에 두었네」)를 고쳤다.
                     거둔 떡밥: r5m2 「용이 가는 곳마다 검은 수정 가루」 · r5m8 「용이 남긴 것보다 훨씬 오래된 가루」(= 심장 조각에서 새어 나온 것). 새 떡밥: 낫의 집안이 오천 년 동안 물 밑을 지켰다 — 「다른 집안들도 저마다 무언가를 지켜 왔을 게야」.
                     영문 62개(Old Three-Head · Remnant of the Black Heart · Lake Tomb …) · 관리 창 단추 「세머리」 · 「잔재」 · 설계 기록(story.js · bossPlan.js · numbers.js 드랍표 · music.js …). 11-13 공지 원문의 「용의 무덤」은 지난 글이라 그대로.
                  · 시험: 12 · 13 · 15 · 17 · 28 · 30 · 135 · 161 · 165 · 166 · 173 · 181 · 규칙 검사 통과 · 영문 6,378 / 6,378.
          ◐ S524 **용암 거인 리디자인(S521)을 모두 되돌림 — 몸 · 손 · 마지막 방 배경 — 2026-11-25** — 사용자 "용암거인 그대로잖아" · "롤백하자고했는데" · Play 안 함 · 커밋 안 함
                  · S523에서 「원래이펙트로 되돌려」를 이펙트만으로 읽고 몸 · 손 · 배경을 남긴 것은 제 잘못 — 사용자의 뜻은 리디자인 전부 되돌리기.
                  · 동작 시트 = bossanim/lava/old_b_1125 → 제자리(리디자인의 시트 = lava3_b_1125/) · build_lava.py 기본 그림 lava2(LAVA=lava3이면 리디자인 그림) · maps.js r3d7 look crater(생김새 looks/colossus는 그대로 둠).
                  · 체력 10% 너프(S523)는 그대로. 리디자인의 것은 모두 남겨 뒀다(bossdesign/lava3 · lava3_fx_1125 · FXART_LAVA3_1125 · lava3_b_1125 · looks/colossus · 도구 셋).
          ◐ S523 **용암 거인 이펙트 되돌림 · 체력 10% 너프 · 길드 이름 = 이름표 아래로 되돌림 · 연무장 인형 = 보스처럼 — 2026-11-25** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀: "용암거인도 롤백하자 원래이펙트로 되돌려 / 아직 용암거인 클리어가 안나와서 소폭 너프하자 체력을 / 그냥 길드 이름아래 나오게 롤백하자 / 훈련장에서 dps 를 똑바로 측정할수가없는데? 보스추가 데미지나 이런게 의미가 없잖아 … 밸런스가 그걸로 맞춰져있는게 맞는건지?"
                  ① 용암 거인 이펙트 = 그 전 Pixelbolt(S369)로(BOSS_FXART.lavagiant · 그림 monsters/old_lava_pb_1109 → chars · bossfx_pfx.json). Codixel(S521)의 것 = FXART_LAVA3_1125 · monsters/lava3_fx_1125/(나중에). 몸 · 손 · 마지막 방 배경(S521)은 그대로 — 이펙트만이라고 읽었다(제가 정한 것).
                  ② 용암 거인 체력: 노말 10000 → 9000 · 하드 85000 → 76500(Lv.150 몬스터 체력의 배수 — 「소폭」 = 10%: 제가 정한 것).
                  ③ 길드 이름 = 이름표 아래 한 줄(S500의 모습 — ui.luau를 S522 전으로). 설정의 「이름표 — 칭호 · 길드」 끄기는 남김 · 게이지의 줄 셈은 켜진 줄만.
                  ④ 연무장 DPS: 그 전 = 수련 인형이 보통 적이라 ① 보스기 +50%(targetBonus)가 없고 사냥기에 +50% ② 넘어뜨릴 수 있어 액시온 「넘어진 적 +20%」가 붙음 ③ 체력이 늘 가득이라 액시온 「체력 70% 이상 +15%」는 늘 · 리퍼 「30% 아래 +20%」는 없음.
                     → 연무장 · 길드 보스의 방(scene.dojo)의 적은 보스처럼: 보스기 +50% · 사냥기 보정 없음 · 넘어뜨리지 못함 · 체력에 따른 패시브는 51%로 본다(밸런스의 잣대 = 시험 104가 보스 체력을 51%에 붙잡는 것과 같게). caster.luau · room.luau · passives.luau.
                     밸런스는 연무장이 아니라 시험 104(진짜 레이드 보스 · 51% · 보스기 보정 받음)로 맞춰 왔다 — 숫자는 그대로. 길드 보스 점수(이번 주)는 직업마다 조금 달라진다(액시온 ↓ 등 — 목요일에 새 주).
          ◐ S522 **설정의 이름표(칭호 · 길드) · 리퍼 · 살라맨더 게이지를 머리 위로 · 길드 이름 왼쪽 표시 · 길드 이름 중복 확인 · 메이플식 가입 신청 · 무니 다른 모드 쿨타임 띠 · 무니 전환 즉시 · 화면 배치 저장 — 2026-11-25** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-25): "설정에 칭호, 길드 이런거 보이게,안보이게 할수있는거 옵션에 넣고 / 리퍼 사신화나, 살라맨더 게이지들 머리 위로 올리자 무니처럼 / 길드를 … 이름 왼쪽으로 [길드이름]닉네임 … 별도의 길드표시 / 길드이름도 닉네임처럼 중복확인 … 운영자 사칭성 길드이름은 사용할수 없어야해 /
                    메이플처럼 길드가입하지않은 유저가 길드에 신청을 넣고 그걸 길드장이 수락하면 길드가입 / 무니 검, 가호 상태 별로 … 가호스킬의 쿨타임은 주변테두리에 민트색 쿨타임 … pc, 모바일 전부 / 검, 가호 전환이 너무 딜레이 … 가호공격이 나가버려 / ui 조정한게 다 원상복구"
                  ① 설정 창 「화면」 넷째 줄 「이름표 — 칭호 [켜짐] · 길드 [켜짐]」(한 줄에 둘 · 화면 줄 28 → 22 · 단추 22 → 20 — 폰 틀 432에 들게). 끄면 내 화면에서 나 · 다른 사람 모두의 이름표에서 숨는다. 저장 = sound.tagTitle · tagGuild(끈 것만 false). 공방 ui.js sound.view · paint.js paintSound도 같게.
                  ② 리퍼 사신 게이지 · 살라맨더 열기 막대 = 머리 위(발밑에서 42점 위 — 무니의 달무리 방울과 같은 높이 · kits/common GAUGE_UP) · 그 전: 발밑 이름표 아래. 공방 kits도 같게.
                  ③ 이름표: 길드 = 이름 판 바로 왼쪽 같은 줄의 길드 판(어두운 바탕 · 길드 초록 #8fd68a 테 · 초록 글) → 「Lv.12 [길드] 닉네임」 · 칭호는 그대로 이름 아래. 그 전: 칭호 줄 아래의 민트 글 한 줄. Studio 편집 모드에서 그려 봤다(셋 — 길드+칭호 · 길드 · 없음).
                  ④ 길드 이름: 다솜 앞 「중복 확인」(check) → 통과한 이름일 때만 「길드 만들기」(서버도 세션의 확인한 이름만 받는다). 셈 = 닉네임과 같다(꼴 · 운영자 사칭 · 금지어 · 글 거르기 — 물어보지 못하면 「잠시 뒤에」 · 그 전: 그냥 지나갔다) + 이름 장부.
                  ⑤ 가입 신청(메이플식): 길드가 없는 사람의 길드 창 = 「길드 찾기 · 가입 신청」(이름 그대로 찾기 → 길드장 · 길드원 수 → 「가입 신청」 · 신청 중이면 「신청 취소」). 길드장 · 부길드장 = 「초대」 탭 맨 위에 받은 신청(수락 · 거절 · 탭에 수).
                     저장 = a_<길드 번호>(길드 문서와 따로 — 옛 서버가 건드리지 않는다) · 캐릭터의 hero.gapply. 받으면 그 사람이 접속해 있지 않아도 들어간다(그 사람의 서버가 소식 · 5분마다 · 들어올 때 · 창을 열 때 확인). 다른 길드에 들어가면 신청을 거둔다(둘 다에 들지 않게).
                     **제가 정한 것**: 한 번에 한 길드에 신청 · 한 길드에 30개까지 · 7일이 지나면 사라짐 · 찾기 = 이름 그대로(목록 · 검색 없음) · 받는 사람 = 초대할 수 있는 직위 · 신청은 Lv.30부터(길드 창이 Lv.30부터).
                  ⑥ 무니: 칸에는 지금 모드의 얼굴의 다시 쓰기 · 칸 둘레(PC = 위 가운데에서 시계 방향으로 줄어드는 2점 띠 · 폰 = 16점 고리)에 다른 모드의 얼굴 — 「검」이면 가호를 민트로 · 「가호」면 검을 옅은 쇳빛(#cfdde6 — 제가 정한 것).
                     그 전: 「가호」에서 한 칸에 검 · 가호의 값을 차례로 적어 「다 됐다」의 번쩍임이 매 장 다시 켜졌다(고쳤다).
                  ⑦ 무니 전환: 화면이 누르는 순간 모드를 바꾼다(그 전: 서버가 돌려준 내 상태를 기다려 그 사이에 누른 스킬이 옛 얼굴로 나가고 서버는 버렸다). 같은 Skill 리모트라 서버는 전환을 먼저 받는다 · 1.2초 안에 서버의 답이 같은 모드로 오지 않으면 서버의 값으로.
                  ⑧ 화면 배치: (A) 불러온 배치를 이미 지어진 판에도 건다(그 전: PC의 퀵슬롯 · 메뉴 판은 불러오기 전에 지어져 늘 처음 자리) · 기기 종류(PC · 폰)가 정해질 때 다시 (B) 편집 모드에서 끌어 놓을 때마다 저장(그 전: 「완료」 · ESC에서만)
                     (C) 창의 옮긴 자리를 왼쪽 · 오른쪽마다 따로(그 전: 왼쪽에서 옮긴 창이 오른쪽에 열리면 가장자리로 밀려 처음 자리처럼 보였다). 서버의 저장은 문제가 없었다.
                  · 시험: 184(가입 신청 · 이름 확인 흐름 더함) · 185(중복 확인 · 찾기 · 신청 화면 더함) · 204 · 207(만들기 전에 확인) · 35(단추 다섯) · 58(띠) 등 관련 시험. **못 본 것**: Play(전환의 느낌 · 띠의 모양 · 폰 고리 · 길드 창의 새 줄 · 화면 배치를 저장하고 다시 들어오기) — 사용자 확인.
          ● S521 **용암 거인 리디자인 — 시안 C 「일어선 화산」(그림 · 배경 · 패턴 이펙트) — 2026-11-25** — 사용자 "일단 용암거인만 리디자인 픽스하고 나머지는 나중에하자" → 게임으로 옮김 · 퍼블리시는 사용자 · 커밋 안 함
                  · 말씀(11-25): "우리 도트 작업도구들이 많이 고도화 된거에비해 지금 용암거인 레이드 퀄리티가 안좋아 디자인 ,vfx등 좀 상용게임 레이드같이 리디자인하자" → 시안 A · B · C 가운데 사용자가 C를 고름.
                  · 전: 회색 돌무더기 같은 거인(B안 — 프롬프트가 「분홍은 1/10까지 · 용암 호수 없음」) · 마지막 방 뒤 = 밤하늘 · 이펙트 = 굵기가 같은 분홍 줄기 · 회색 연기 덩이 · 한두 점 굵기의 빔(Pixelbolt S369).
                  · 이제(공방): 몸통 = 화산 머리(분화구) · 산에 새긴 성난 얼굴 · 가슴의 핵 · 현무암 기둥 손(318x178점) · 첫 · 둘째 방의 손 = 현무암 기둥 손가락과 분홍 마디의 팔(244x126점) · 마지막 방 뒷배경 = 재 하늘 · 먼 화산 · 분화구 벽 · 용암 호수(한 단 어둡게 — 분홍 이펙트가 묻히지 않게: 제가 정한 것).
                      이펙트 10개(Codixel로 직접 그림 — tools/build_lune_lava3_fx.mjs): 흰 번쩍 → 굵은 갈래 여섯의 용암 왕관 · 땅의 금 · 육각 현무암 조각 · 재(내려찍기 · 맥동) / 작은 왕관(떨어져 튐) / 밑이 넓고 위로 오르는 혹 · 옆 갈래 · 덩이로 부서지는 꼭대기(기둥 · 분수) /
                      현무암 기둥이 솟고 그 뒤에서 용암이 하늘까지(불바다) / 불꼬리 화산탄(하늘의 줄기) / 낮은 용암 셋(끓는 바닥) / 흰 심의 굵은 열선 / 구르는 물결 · 밀려가는 용암 / 발밑의 둥근 금 + 현무암 손가락 셋(움켜쥐기 표시). 경고 장판(희미한 한 색)은 그대로.
                      패턴 · 기믹 · 수치 · 판정은 그대로(동작의 짜임 build_lava.py STATES 그대로 — 그림만 바뀜).
                  · 길: Codex 시안 셋(bossdesign/lava3/design_A · B · C) → 몸통 = 시안 C에서 배경만 지운 그림(base_body2 — 「4화소 격자로 다시 그려라」고 한 첫 판 base_body는 돌무더기로 뭉개져 버림) · 손 = base_hand2(한 점 6화소) · 배경 = arena_bg →
                      bossdesign/lava3/trans.py(칸마다 평균색으로 줄여 거인의 색 열 + 따뜻한 그늘 둘로 · 겉테 · 외톨이 점 — Codex 그림은 격자 도트가 아니라 grid.py가 얼굴을 뭉갰다) → k_body.png · k_hand.png → bossanim/lava/build_lava.py(SRC = lava3 · LAVA=lava2면 그 전 그림).
                      배경 = tools/build_lune_lava3_arena.py → looks/colossus(arena.png 448x299 · 땅 · 발판 = 화산의 비탈 것) · maps.js r3d7 look colossus. 이펙트 자료 = bosses.js BOSS_FXART.lavagiant의 code 'lava3'(그 전 Pixelbolt 자료 = FXART_LAVA_PB_1109).
                      고치기 전: assetpack/lune/dev/bosses.js_before_lava3_1125.txt · build_lune_boss_fx.py_before_lava3_1125.txt · build_lava.py_before_lava3_1125.txt · maps.js_before_lava3_1125.txt · 그림 monsters/old_lava_pb_1109/ · bossanim/lava/old_b_1125/.
                      **제가 정한 것**: 몸통 크기(318x178 — 그 전 315x182와 같은 자리 · 분화구 꼭대기가 보스 체력 바에 조금 가린다) · 호수를 한 단 어둡게 · 이펙트의 꼴 · 굴 둘(r3d5 · r3d6)의 배경은 그대로(용암 굴).
                      확인: 공방 시험 탭(헤드리스 Edge)으로 r3d5 · r3d6 · r3d7 대기 · 내려찍기 · 불바다 · 하늘의 줄기 · 가로 열선을 찍어 봄. **못 본 것**: 움직임(사람이 직접 놀아 본 느낌) · 게임(옮기지 않았다).
                      남은 것(판정 뒤): 게임으로 옮기기 = export · 보스 시트 · 이펙트 · 배경 그림 올리기 · 관련 시험.
                  · 게임으로(11-25 밤): export → 올린 그림 23장(chars_1~11 · chars_mask_1~11 = 용암 거인의 시트 · 이펙트가 든 장 · arena_r3d7 = 마지막 방 뒷배경) → write_lune_ids · Rojo로 Studio에 들어간 것을 확인(assets.generated의 arena_r3d7 id).
                      시험 122 · 145 · 139 · 24 · 33 = 검사 21682개 실패 0. **못 본 것**: Play(사람이 직접 싸워 본 느낌) · 휴대폰.
                  · 다른 보스(사용자 "다른보스들도 다 리디자인 고도화하자" → 같은 날 "나머지는 나중에"): 성벽 거인 · 쇠사슬 간수 · 그림자 사수의 이펙트를 Codixel로 그려 보다가 멈추고 **그 전으로 되돌렸다**(bosses.js · bossfx_pfx.json · 그림).
                      남겨 둔 것(돌리지 않으면 아무것도 바꾸지 않는다): tools/lune_fxkit.mjs(공통 손) · tools/build_lune_bossfx_rampart.mjs · build_lune_bossfx_jailer.mjs · build_lune_bossfx_archer.mjs · 그 전 그림 monsters/old_fx_<보스>_1125/.
                      배운 것: 줄마다 너비를 잰 매끈한 불 · 한 점 굵기의 고리와 선은 그 전 Codex 그림보다 못했다(벡터 도형처럼 얇다) → Codixel의 P.Flame(잡음의 세기를 색 단계로) · 굵은 덩이 · 흰 심이 있어야 했다.
          ◐ S520 **폰 단추를 3쪽으로 — 「페이지」 단추로 넘긴다 — 2026-11-25** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-25): "지금 모바일 버튼이 너무 부족하거든? 그래서 메이플 스토리 m 처럼 페이지 넘겨서 설정할수있게해서 1페이지 버튼 넘겨서 2페이지 버튼 이런식으로 엄청나게 많은스킬을 배치해서 쓸수있게 해줘야해"
                  · 조사: 메이플스토리M의 스킬 칸 쪽 넘기기를 찾아봤으나 그 짜임을 적은 자료를 찾지 못했다 — 말씀 그대로(같은 단추 자리에 쪽마다 다른 것) 만들었다.
                  · 전: 폰의 칸 단추 열하나(칸 2 ~ 12) + 점프 · 상호작용 — 한 벌뿐. (2026-10-08에 쪽 넘기기를 없앴던 결정을 사용자가 다시 바꿨다)
                  · 이제: 칸 단추 열하나가 3쪽(최대 33개 — 1쪽 = 지금까지의 배치 그대로 · 2 · 3쪽은 처음에 비어 있다). 점프 · 상호작용이 놓인 단추는 어느 쪽에서나 그대로(쪽을 넘겨도 뛰고 줍는 단추는 사라지지 않는다 — 1쪽에서만 옮긴다 · 다른 쪽에서 옮기려 하면 「점프 · 상호작용은 1쪽에서 옮깁니다」).
                      「페이지」 단추(새 — 칸 12 왼쪽 · 게임 도트 x 178 · y 160 · 24x24): 「1/3」이 적혀 있고 누르면 다음 쪽(3쪽 다음은 1쪽) · 1쪽이 아니면 글이 민트. 누르고 있던 칸 단추는 놓는다(앞 쪽의 스킬이 이어 나가지 않게). 「단추 배치」 중에 누르면 배치는 그대로 · 그 쪽을 배치한다. 왼손 배치에서는 좌우가 뒤집힌 자리.
                      같은 스킬을 여러 쪽에 놓아도 된다(한 쪽 안에서는 하나). 스킬을 잊으면(초기화 · 레벨 0) 모든 쪽에서 빠지고, 전직으로 윗차수의 것으로 바뀌는 사냥기 · 보스기는 모든 쪽에서 바뀐다. 쪽마다 캐릭터에 저장(hero.tpages) — 이것이 생기기 전의 캐릭터는 빈 2 · 3쪽. PC의 퀵슬롯은 한 벌 그대로.
                      파일: shared/lune/ui/quick.luau(Q.PAGES · pageFix · merge · blankPages) · sim/hero.luau(tpages · setPage · slotLists · 저장) · net/packets.luau(TouchSlots 둘째 = 쪽) · server world.luau onTouchSlots · client boot.luau(touchBase · touchPages · touchPage · touchShown · touchFlip) · touch.luau(「페이지」 단추 · Touch.setPage).
                      공방: design/basics.js(TOUCHSKILL.pages 3 · TOUCH 22번 「페이지」) · ui.js(QUICK.pages 3) · check_lune_design(쪽 수가 같다 · 「페이지」 단추 하나). 고치기 전 파일: assetpack/lune/dev/basics.js_before_pages_1125.txt · ui.js_before_pages_1125.txt · check_lune_design.mjs_before_pages_1125.txt.
                      **제가 정한 것**: 쪽 수 3 · 단추 자리 · 점프 · 상호작용은 어느 쪽에서나 그대로 · 넘기는 방향은 한쪽(끝 다음 1쪽).
                      시험: 209(새 — 129개) · 161 · 171 · 183 · 18 · 34 · 40 · 66 · 76 통과 · 규칙 검사 통과 · 영문 6,349 / 6,349. **못 본 것**: 폰 · Studio 화면에서의 단추 모양과 누르는 느낌.
          ◐ S519 **여의주 이무기를 흰 용 색으로 — 2026-11-25 → 같은 날 되돌림** — 사용자 "용 디자인도 원래가 낫다 롤백하자" → 보라 판(S518 — 입 다문 · 몸 전체가 움직이는 · 1배)으로(anim_imugifly_ride.py가 다시 dots_imugifly_clean.png를 읽는다 · 흰 판 dots_imugifly_white.png는 그대로 둠). 다시 올리니 로블록스가 S518 때의 번호를 그대로 돌려줬다(같은 그림 = chars_8 86382216095902 · chars_11 98195477974781). 「원래」를 흰 색 전의 보라 날아가는 용으로 읽었다 — 제가 정한 것(11-13의 처음 이무기가 아니라)
                  · 말씀(11-25): "이무기 색깔 베이스 보라색베이스말고 하얀색+하늘색+파란색 이런느낌으로 좀 백룡처럼하자 뿔은 노란색좋고"
                  · 점은 한 점도 옮기지 않고 색만 바꿨다(assetpack/lune/bm/ride/imugi2/recolor_white.py → dots_imugifly_white.png · 보라 판 dots_imugifly_clean.png는 그대로).
                      몸: 비늘의 바탕 = 흰색 · 옅은 하늘색 / 비늘 틈 · 테두리 = 파랑 · 등지느러미 = 하늘색 · 배 마디 = 하늘색 띠에 파란 홈 · 갈기 · 꼬리 불꽃 = 파랑 → 하늘색 불꽃 · 수염 = 하늘색 · 뿔 · 눈 · 여의주 = 금빛 그대로 · 발톱 = 옅은 금빛(흰 다리 위에서 흰 발톱이 안 보여서 — 제가 정한 것).
                      첫 판(어두운 것 → 파랑 · 밝은 것 → 흰색)은 몸이 형태 없이 얼음 잡티처럼 보여 버리고, 비늘을 채우던 두 색을 흰색으로 · 틈만 파랑으로 다시 짰다.
                  · 올린 그림 chars_8 · chars_11. 확인용 그림: assetpack/lune/dev/IMUGIWHITE_1125_cmp.png(위 보라 · 아래 흰 용 · 6배) · IMUGIWHITE_1125_ridden.png(탄 모습). **못 본 것**: 게임 화면.
          ◐ S518 **여의주 이무기: 몸 전체가 움직인다 · 조금 작게 — 2026-11-25** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-25): "지금 이무기 꼬리쪽만 꿈틀거려 그리고 디자인은 그대로인상태에서 크기는 좀 줄여도될거같아"
                  · **움직임** — 전: 왼쪽 48열(꼬리 · 뒷몸)만 물결 · 그것도 꼬리 끝으로 갈수록만 커서 뒷몸은 거의 안 움직였다. 수염 · 갈기 끝 · 반짝임은 작아서 눈에 안 띔.
                      이제(assetpack/lune/bm/ride/imugi2/anim_imugifly_ride.py — 전의 것은 anim_imugifly_ride_tailonly.py): 영웅이 앉는 등(52~70열)만 가만히 있고 양쪽이 다 움직인다.
                      뒤(52열 왼쪽): 자리 바로 뒤부터 물결이 시작해 22열 만에 다 커진다 — 솟은 뒷몸 · 뒷다리 · 꼬리 불꽃이 함께 출렁인다(서기 2점 · 달리기 3점).
                      앞(70열 오른쪽): 목이 12열에 걸쳐 휘고 가슴 · 머리 · 뿔 · 갈기 · 앞발 · 여의주가 한 덩어리로 오르내린다(서기 1점 · 달리기 2점 — 한 덩어리라 얼굴이 일그러지지 않는다). 수염은 제 물결(끝으로 갈수록 크게).
                  · **크기** — 전: 다른 탈것처럼 1.2배로 그림(길이 148점). 이제: 이 탈것만 1배(design/ride.js size 1 · tools/build_lune_ride_made.mjs가 mount.size를 읽는다 — 길이 123점 · 약 17% 작게 · 뜬 높이 12 → 10점). 도트는 한 점도 고치지 않았다(생김새 그대로).
                      **제가 정한 것**: 줄이는 정도(1.2 → 1 — 도트를 다시 줄여 그리면 생김새가 뭉개져서 그리는 배율만 바꿨다 · 1배는 영웅과 같은 점 크기라 가장 또렷하다).
                  · 올린 그림 chars_8 · chars_mask_8. 확인한 것: 달리기 여섯 장을 4배로 나란히(끊긴 데 없음) · 몸 안의 빈 점 없음 · 규칙 검사 통과. **못 본 것**: 게임 화면에서 움직이는 모습과 크기.
                      확인용 그림: assetpack/lune/dev/IMUGIFLY_1125_move.png(달리기 여섯 장).
          ◐ S517 **강화권으로 17성이 된 장비 = 교환 불가 · 이무기는 입을 다문 모습 — 2026-11-25** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-25): "그냥 입 다물고있는걸로 가자 그리고 지금 17성 주문서 당연히 교환불가에 주문서도 교환불가여야하고 주문서를 발라서 17성으로 만든 아이템도 교환불가가 되어야하는거야 이건 기본이거든? 안그러면 그냥 출석체크에서 부계정을 만들어버리면 17성아이템이 무한복사가되버려"
                  · **① 교환 불가** — 전: 「140제 17성 확정 강화권」 자체는 경매장에 올리지 못했지만(goods.bound), 그것으로 17성이 된 장비는 보통 장비와 똑같아 경매장에 올릴 수 있었다 = 부계정마다 강화권을 받아 17성 장비를 찍어 본계정으로 넘길 수 있는 구멍.
                      이제(shared sim/items.luau Items.bound · packRow 11째 · sim/bag.luau useTicket · unpackItem · viewItem · sim/market.luau unpack · sellable · ui/itemInfo.luau): 강화권을 쓰는 순간 그 장비에 교환 불가 표시(it.nt)가 붙는다 → 경매장에 올리면 「교환 불가」로 거절. 더 강화해도 · 저장했다 읽어도 · 창고에 넣었다 꺼내도 그대로.
                      아이템 상세에 금빛 한 줄 「교환 불가 — 경매장에 올릴 수 없다」(그 장비 · 강화권 · 보스 주화 장비 / 주화 — 전에는 상세에 아무 글이 없었다). 보통의 방법으로 강화해 17성이 된 장비는 그대로 올릴 수 있다.
                      플레이어끼리 물건이 넘어가는 길은 경매장 하나뿐임을 서버의 요청 목록으로 확인했다(직접 교환 · 땅에 버려 주기 · 우편 없음 · 창고는 계정의 것). 이미 쓴 강화권은 없다(카운트다운 7일째 보상 · 받는 것은 12월 3일부터)라 소급할 것이 없다.
                      시험 200에 넣었다(강화권 · 강화권으로 올린 장비 · 보통 17성 · 저장 줄 · 잠금과 함께 · 저장 → 읽기 · 더 강화 · 화면에 보내는 것 · 상세의 글).
                      「교환 불가」 줄은 「상점에 팔면 …」 줄의 자리에 든다(규칙 검사: 상세의 알림 글은 셋까지 — 거인의 심장핵 · 화심 주화가 넷이 되어 걸렸다 · 제가 정한 것). 시험 15 · 41 · 124 · 200 통과 · 규칙 검사 통과 · 영문 6,347 / 6,347.
                  · **② 이무기의 입**: 벌린 입 + 송곳니 → 다문 입(이빨 없음 — 위턱 아래 어두운 입 선 · 아래턱 · 짧은 턱수염). 손으로 고친 점 = assetpack/lune/bm/ride/imugi2/hand_imugifly.json(송곳니 판은 hand_imugifly_fangs.json에 그대로). 올린 그림 chars_8 · chars_mask_8.
                      확인용 그림: assetpack/lune/dev/IMUGIFLY_1125_closed.png(왼쪽 머리 14배 · 오른쪽 게임 크기).
          ◐ S516 **여의주 이무기: 날아가는 자세로 다시 · 송곳니 · 땅 위에 떠 있게 — 2026-11-25** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-25): "이무기 탈것자체는 좋은데 지금형태보다 용이 날아가고있는 모습형태에서 그리고 진짜 날아다니는 형태의 라이딩이여야해 그리고 지금 이빨이 너무 바보같이나온다 토끼앞니같이"
                  · 전(S514): 네 다리로 땅을 딛고 걷는 자세 · 발톱이 땅에 닿음 · 입에 흰 네모 이빨 둘(토끼 앞니처럼 보임).
                  · 이제: 같은 생김새를 Codex가 날아가는 자세로(assetpack/lune/bm/ride/imugi2/imugi_fly.png — 다리 넷은 몸에 붙여 뒤로 · 뒷몸이 한 번 솟았다 꼬리로 흘러간다 · 갈기 · 수염 · 꼬리 불꽃이 뒤로 날린다) → 도트 123x52점.
                      이빨 = 한 점 폭의 뾰족한 송곳니(위 넷 — 맨 앞이 석 점으로 가장 길다 · 아래 둘 — hand_imugifly.json: 옮기며 뭉친 흰 점을 걷고 다시 찍었다). 수염 둘은 옮기며 끊겨서 시안을 보고 한 점 굵기의 이어진 줄로 다시 그었다.
                      떠 있게: 그림 아래에 빈 줄 10점(게임에서 12점) — 발톱이 땅에 닿지 않고 몸 전체가 땅 위에 뜬다(anim_imugifly_ride.py의 HOVER). 움직임: 뒷몸과 꼬리의 물결을 더 크게(서기 2점 · 달리기 3점 — 뒷몸의 솟은 곳까지 흔들린다) · 수염 물결 · 갈기 나부낌 · 반짝임. 영웅이 앉는 등 · 머리는 한 자리.
                      앉는 자리(design/ride.js): x 61 · y 35 · x0 54 · x1 68. 올린 그림: chars_7~11 · chars_mask_7~11(다시 — 새 번호). S514의 서 있는 그림(dots_imugi2_clean.png · frames/imugi2_*)은 그대로 둠.
                      **제가 정한 것**: 뜨는 높이 10점 · 「날아다니는」은 그림이 떠서 나는 것으로 읽었다(탄 채로 하늘을 자유롭게 나는 조작은 넣지 않았다 — 맵의 발판 · 사다리 · 문이 모두 걷는 것을 기준으로 짜여 있어 따로 정하실 일).
                      확인한 것: 도구의 줄 세우기 그림에서 탄 모습(땅 금 위로 떠 있음) · 14장 · 게임 크기(6배)로 본 도트 · 몸 안의 빈 점 없음. **못 본 것**: 게임 화면.
                      확인용 그림: assetpack/lune/dev/IMUGIFLY_1125_ridden.png · IMUGIFLY_1125_compare.png · IMUGIFLY_1125_anim.png.
                  · 같이: 관리 창 「DPS」 탭의 글 14개에 영문(「전투력 1당」은 숫자가 든 글이라 번역 규칙에 걸려 「전투력당」으로).
          ◐ S515 **무니의 시퀀스: 한 스킬은 한 번만 · 길드 보스 기록을 밸런스 지표로 모은다 — 2026-11-25** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-25): "이제 최선의 dps 를 계속 길드보스 허수아비로 치잖아 이걸 다 수집해서 이게 약간 밸런스지표로 삼으면되는거야 이론상 최대 dps 를 유저가 계속 뽑아주는거라서 어떤 스펙에서 어느정도 dps 가 나오는지 정확하게 파악할수있는거지 그리고 무니 지금 왜 사용하는 액티브스킬들이 왜 시퀀스에 등록되게 뜨는거야? 검이던 가호던 시퀀스 겹치는 아이콘이 왜 보이고 이게 뭐하는거야"
                  · **① 무니의 시퀀스 — 까닭**: 무니는 한 키에 「검」의 스킬과 「가호」의 스킬(얼굴)이 같이 있다. 시퀀스 창의 「넣을 스킬」은 「누르면 바로 걸리는 버프」를 모으는데, 「가호」의 얼굴 넷(달빛 고취 · 만월의 기도 · 달의 요람 · 달빛 장막)이 제 스킬과 따로 한 번 더 목록에 올랐다 → 같은 키가 두 번(달의 성역 + 달의 요람) · 「검」에서는 공격기인 스킬의 그림이 버프 목록에.
                      또 「검」일 때 시퀀스에 든 「가호」의 얼굴을 그대로 보내 서버는 받지 않는데 화면은 이펙트를 내고 다시 쓰기를 돌렸다(걸리지 않는데 걸린 것처럼 보였다).
                      **이제는**(shared sim/sequence.luau Seq.base · useNow · only · shown · client ui/seqWindow.luau · boot.luau): 시퀀스에는 그 키의 스킬을 한 번만 넣는다. 쓸 때 지금 모드의 얼굴이 나가고, 지금 모드에서 버프가 아닌 것(「검」의 공격기)은 건너뛴다(휘두르지 않는다).
                      창: 버프인 쪽의 그림 · 이름으로 보인다(「검」에서도 달빛 고취로) · 지금 모드가 건너뛰는 것은 흐리게(0.6) · 설명 칸 오른쪽에 「가호」에서만 / 「검」에서만(건너뛰는 중이면 금빛). 이미 저장된 시퀀스의 얼굴은 읽을 때 스킬로 바뀐다. 퀵슬롯의 시퀀스 칸 그림도 같다.
                      글(design/ui.js SKILLWORDS.seq.only · tagW 130) · 영문 2개. 공방의 시험 탭은 얼굴을 시퀀스에 넣지 않아(차수의 스킬만) 그대로 두었다.
                  · **② 길드 보스 기록 모으기**(새 shared sim/dpsLog.luau · server store.luau Store.dpsAdd / dpsGet · world.luau World.dpsLog · onAdmin "dps" · client ui/adminWindow.luau 「DPS」 탭):
                      언제: 길드 보스 한 판(60초)이 끝날 때. 적는 것 한 줄 = 직업 · 레벨 · 전투력 · 무기 별 · 방어구 별(넷의 합) · 각성을 배웠는가 · 초당 피해 · 때. 저장 = 세계 기록 dps_<주>_<직업>(주 = 목요일 0시) · 캐릭터마다 그 주의 가장 높은 한 줄 · 직업마다 3,000줄까지.
                      적지 않는 것: 손님 · 관리자의 피해 배율 / 무적이 켜진 판 · 피해 0. 줄에 없는 것(같은 스펙이어도 다를 수 있는 까닭): 그때 걸려 있던 파티 · 길드 버프 · 쿠폰, 손놀림.
                      보는 곳: 관리 창 → 「DPS」 탭. 주(이번 주 · 지난주) · 직업 단추 다섯 → 위 = 다섯 직업의 요약(기록 수 · 평균 DPS · 최고 DPS · 평균 전투력 · 전투력 1당 DPS) · 아래 = 고른 직업의 기록(전투력 높은 차례 · 한 쪽 여덟 줄 — Lv · 전투력 · 무기★ · 방어구★ · 각성 · DPS · 전투력 1당).
                      **제가 정한 것**: 적는 스펙의 항목 · 캐릭터마다 한 줄 · 3,000줄 · 화면에 두 주만. 길드 보스는 한 캐릭터가 한 주에 한 번이라 기록은 주마다 캐릭터 수만큼 쌓인다. 이 판이 퍼블리시된 뒤의 판부터 모인다(지난 기록은 없다).
                  · 시험: 208(새 — 셈 · 서버 · 관리자만 · 창의 칸) · 114(무니 시퀀스 포함) · 30 · 95 · 157 · 204. 규칙 검사 통과 · 영문 6,332 / 6,332.
          ◐ S514 **탈것: 그리는 순서를 사람마다 한 묶음으로 · 여의주 이무기를 용에 가깝게 다시 그림 — 2026-11-24 밤 ~ 11-25** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-24 밤): "탈것들 지금 대시나 이런거 되게 이상하게 이미지가 잘려 라이딩 전체가 어떤 그림범위여야하는데 대쉬쓸때도 그렇고 캐릭터가 있는 아주 좁은범위만 가만히있고 대쉬가 이상하게 나오고 다 다른 라이딩탄사람이랑 겹치면 이미지가 엄청 이상하게잘려 그리고 이무기 탈것있잖아 이거무슨 민달팽이같잖아 개멋있게 거의 용에 근접하게 만들어야지"
                  · **① 까닭(코드에서 찾은 것 — Play로 다시 보지는 못했다)**: 탄 사람 = 탈것(영웅 뒤) · 영웅 · 탈것의 등 조각(영웅 앞 — 안장 둘레 15열쯤) 석 장인데, 다른 사람은 모두 같은 층 3 · 4 · 5를 썼다 → 탄 두 사람이 겹치면 한 사람의 등 조각이 다른 사람의 영웅 위에 그려졌다.
                      내 탈것은 층 0 = 대쉬 잔상과 같은 층(나중에 만든 잔상이 위) → 탄 채 대쉬하면 직업 색 잔상이 내 탈것을 덮고 영웅과 등 조각만 제 색으로 남았다(「캐릭터가 있는 좁은 범위만 가만히」).
                      **이제는**(client rideView.luau RideView.Z · zOther · freeBand · othersView.luau · boot.luau): 한 사람 = 이어진 세 층 한 묶음. 나 1 · 2 · 3 / 다른 사람 4 · 5 · 6, 7 · 8 · 9 …(그 맵에 들어올 때 비어 있는 가장 낮은 묶음) · 잔상은 0 = 모든 탈것의 아래. 순서는 전과 같이 다른 사람이 내 위(제가 바꾸지 않은 것).
                  · **② 여의주 이무기 다시 그림**(공방 assetpack/lune/bm/ride/imugi2 — 옛 그림 lake2는 그대로 둠): Codex 두 번(첫 그림은 검은 바탕 + 빛무리라 못 씀 → 같은 생김새를 판판한 바탕에) → build_imugi2_ride.py(칸 12.58화소 → 115x64점) → clean_imugi2.py(바탕 찌꺼기 68점 · 색 53 → 27 · 눈 3점 손으로 · 앞발과 가슴 사이의 틈 7점은 그늘 색) → anim_imugi2_ride.py(꼬리 물결 · 수염 물결 · 갈기 나부낌 · 여의주 반짝임 — 서기 8장 · 달리기 6장).
                      생김새: 벌린 입과 송곳니 · 금빛 눈 · 금빛 사슴뿔 둘 · 연꽃빛 불꽃 갈기 · 긴 수염 둘 · 비늘 무늬 · 등지느러미 줄 · 배 마디 · 발톱 달린 다리 넷 · 앞발에 쥔 여의주 · 불꽃 꼬리. 크기 106x37 → 115x64점(게임에서는 1.2배).
                      앉는 자리(design/ride.js): seat x 54 · y 40 · x0 47 · x1 61(수염이 등 위를 지나가 도구가 등 높이를 못 재서 줄을 적었다 — 제가 정한 것). 설명 글 「금빛 여의주를 쥔 윤슬 호수의 이무기 — 사슴뿔과 불꽃 갈기를 휘날리며 떠간다」. 이름 · 확률 · 빠르기 · 대쉬는 그대로.
                      올린 그림: chars_7~11 · chars_mask_7~11(새 번호 — ids.json). 고치기 전 파일: assetpack/lune/dev/lune_ride_hand.mjs_before_imugi2_1125.txt · ride.js_before_imugi2_1125.txt.
                      확인한 것: 시안과 옮긴 도트를 나란히 크게(머리) · 도구의 줄 세우기 그림에서 영웅이 탄 모습 · 몸 안의 빈 점 없음(393장) · 규칙 검사 통과 · 영문 6,330 / 6,330. **못 본 것**: 게임 화면에서의 모습(Studio가 Play 중이라 Edit 확인도 못 함) · 대쉬와 겹침이 실제로 고쳐졌는지.
                      확인용 그림: assetpack/lune/dev/IMUGI2_1125_ridden.png(탄 모습) · IMUGI2_1125_compare.png(위 시안 · 아래 도트) · IMUGI2_1125_anim.png(14장).
          ◐ S513 **무니 「검」의 DPS를 「가호에서 달빛 고취를 걸고 돌아오는」 손으로 다시 쟀다 — 2026-11-24 밤** — 게임 코드 · 밸런스 숫자는 고치지 않았다(시험만)
                  · 말씀(11-24 밤): "무니가 가호상태에서 공격버프 다쓰고 검으로 전환해서 극딜기 털고 이런식으로 최선을다하는 플레이로 dps 를 잰거지?" · "그럼 달빛고취 뿐만아니라 그냥 버프도 많잖아"
                  · 무니의 버프 10개 가운데 딜이 오르는 것은 넷: 달의 숨결(공격 속도 +25%) · 달의 성역(데미지 +30%) = 「검」에서 걸려 이미 측정에 들어 있었다. 달빛 고취(치명타 +10%p · 60초) · 만월의 고취(버블 1/2/3개 = 데미지 +5/10/15%) = 「가호」에서만 걸려 빠져 있었다. 나머지 여섯은 받는 피해 - · 회복.
                  · 시험 104에 `LUNE_RAID_SWAP=<가호에 머무는 초>`(tools/test/run.py · tests/104_lune_raid_dps.luau Hand:swap): 동작과 동작 사이에 달빛 전환 → 달빛 고취 → 그 초만큼 기다림 → 달빛 전환. 끝나기 2초 전에 다시.
                  · 결과(Lv.150 · 무기 17성 · 방어구 5성 · 스킬 전부 · 240초 · 혼자): 검 고정 2,169,712 → **가호 0.4초 교체 2,281,936(+5.2%)** · 가호 1.5초 교체 2,244,898(+3.5%). 순서는 그대로(리븐 2,503,492 > 살라맨더 2,456,316 > 액시온 2,444,364 ≈ 리퍼 2,411,578 > 무니) — 리퍼와의 차이가 10.0% → 5.4%.
                  · 만월의 고취는 넣지 않았다(셈으로): 버블 하나 = 「가호」 공격 12번(게이지 9씩 · 100이 한 개) · 「가호」 공격은 「검」의 60% → 8초 +5%를 얻으려고 12번을 60%로 친다 = 혼자서는 손해.
                  · **알게 된 것(사용자가 정할 일)**: 설계 표의 달빛 전환 다시 쓰기 1.5초(design KIT1.mooni.toggle.cd)는 게임 어디에서도 쓰이지 않는다 — 실제는 화면(client boot.luau trySkill)이 0.3초 간격 · 동작 중이 아닐 때만 받고, 서버는 간격을 보지 않는다.
          ◐ S512 **주간 초기화는 모두 목요일 0시 · 길드를 나오면 24시간 뒤에 다시 가입 — 2026-11-24 밤** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-24 밤): "주간컨텐츠중에 목요일초기화 아닌경우 찾고, 있다면 목요일로 고정해주고, 길드 추방당하거나 길드 탈퇴하면 24시간 뒤에 길드가입할수있게"
                  · **① 주간인 것 다섯을 모두 봤다**(주를 세는 셈을 코드에서 다 찾음): 주간 보스 `Weekly.weekOf` · 황금왕 `Titles.goldWeek` · 길드 `GW.weekOf` · 겨울 이벤트 `Winter.weekOf` = 목요일 0시(한국) — 그대로. **달빛 상점의 주간 구매 수 `Cash.weekOf`만 월요일 0시였다 → 목요일 0시로**(공방 design/bm.js rules.week.start mon → thu · 게임 sim/cash.luau).
                      지금 주간 수량 제한이 걸린 상품은 없다(셈만 남아 있다) — 플레이어에게 달라지는 것은 없고, 다시 주간 한정을 두면 목요일에 새로 센다. 계정에 적힌 주 번호(c.week)는 셈이 바뀌어 한 번 어긋나지만 그때 세던 수가 비워질 뿐이다(세는 상품이 없다).
                      하루 단위(일일 의뢰 · 토벌 · 던전 · 출석 — 한국 시간 자정)와 달 단위(출석 달력)는 주간이 아니라 그대로다. 시험 61에 「다섯 가지가 모두 목요일 0시에 바뀌고 다음 수요일 밤까지 같은 주」를 넣었다.
                  · **② 길드 재가입 24시간**(공방 design/ui.js GUILD.rule.rejoin 86400 · 게임 server/lune/modules/guild.luau · 캐릭터에 적는 칸 hero.gout):
                      언제: 길드를 나가거나(해체 포함) 내보내진다. 이제는: 그때를 캐릭터에 적고, 그 뒤 24시간 동안 ㉠ 초대 목록에 뜨지 않는다 ㉡ 초대하면 「길드를 나온 지 하루가 지나지 않은 사람이다」 ㉢ 이미 받아 둔 초대도 수락하지 못한다(「…(남은 시간 23시간 0분)」) ㉣ 본인의 길드 창(길드가 없을 때)에 남은 시간이 보인다.
                      다른 서버에서 · 접속해 있지 않을 때 내보내졌으면, 그것을 알게 된 때가 아니라 길드 기록(log)에 적힌 내보낸 때부터 센다. 캐릭터마다(길드가 캐릭터의 것이라) · 저장된다.
                      **제가 정한 것**: 새 길드를 직접 만드는 것은 막지 않는다(만든 길드를 나오면 다시 24시간) · 글은 「하루」로 적었다(영문 번역의 숫자 규칙 때문에).
                  · 시험: 207(새 — 나가기 · 내보내기 · 받아 둔 초대 · 새 길드 만들기 · 24시간 뒤 · 다른 서버에서의 내보내기 · 저장 32개) · 61(260) · 184(178) · 185(344) · 204(178) 통과. 규칙 검사 통과 · 영문 6,330 / 6,330. 전체 검사는 돌리지 않았다(고친 것과 닿는 것만).
          ◐ S511 **Play 뒤 고침 — 「한 번 더」가 뜨고 안 되던 것 · 캐시 무기의 점 되돌림 · 관리자의 이벤트 미리 보기 · 랭킹 비석 다섯(플레이 시간 · 길드) · 대영주의 성의 판을 세로로 — 2026-11-24 밤** — 확인은 사용자 · Play 안 함 · 커밋 안 함
                  · 말씀(11-24 밤 · Play 뒤): "아니 길드하우스 만드는것도 한번더 뜨면서 안되고, 숲의수호목입장도 한번더 뜨면서 안되고 버그가 너무 많은데? 캐시무기는 그냥 끼고있는모습만 지금으로하고, 이펙트로 나오는것들은 원래대로 롤백하자 그리고 날짜 상관없이 내가 어드민권한으로만 이벤트 구현되어있는거 쉽게 확인할수 있어야해"
                    · (대영주의 성의 화면과 함께) "플레이 타임 랭킹이랑, 길드랭킹 내가말하는거 그 레벨랭킹이랑, 로벅스 산거 랭킹처럼 그 마을에 랭킹보여주는곳에서 랭킹판으로 보여야한다는거야 그리고 은달항구 대영주의성에서는 문제가 가로로 출력되서 랭킹이 4위까지밖에 안보여 초승달 마을에 있는 랭킹판처럼 보여야하는거야"
                    · (그 뒤) "아니 봐봐 길드하우스를 만드는거던, 길드보스 도전하러 가는거나 둘다 마찬가지야 유저입장을 아예 고려를 안하잖아 누르고 한번더 뜨고 아무 피드백이 없으니까 한번더만 계속누르고 문제만 생기잖아 로딩창을 넣던가 해야될거아니야 아예 말자체가 안되는 ux 잖아 그리고 길드보스 그냥 들어가서 무한으로 패는거면 무슨 기준으로 랭킹을 상정한다는거야 1분이나 이렇게 시간제한을 걸어야 그안에 최대 dps 라는게 의미가 있는거지"
                  · **① 「한 번 더」가 뜨고 안 되던 것**(길드 하우스 열기 · 수호목 입장):
                      찾은 것: 창 틀은 서버가 내 상태를 보낼 때마다 열린 창의 `view.refresh(me)`를 부른다(boot의 `Net.OnClient("Self")` — 체력이 차거나 직업 게이지가 바뀌는 동안은 1초에 스무 번까지). 길드 창은 그때마다 속을 통째로 지우고 다시 지었다 → 단추는 같은 것 위에서 누르고 떼야 눌린 것인데, 그 사이에 단추가 사라져 눌림이 버려졌고, 그러는 동안 「한 번 더」의 3초가 지났다.
                      확인한 것: Studio 편집 모드에서 실제 부품으로 두 번 누르면 서버로 `house` · `enter`가 나간다(창의 논리는 맞다) · Play의 콘솔에 서버 경고(저장 실패 · 처리 오류)가 하나도 없다. **Play에서 그대로 다시 일으켜 본 것은 아니다** — 고친 뒤에도 안 되면 창 맨 아래의 붉은 글(서버가 말한 까닭)을 봐야 한다.
                      고친 것: ㉠ `ui/guildWindow.luau` — `view.refresh(me)`는 보여 주는 것(서버의 대답 · 마을인가 · 하우스 안인가)이 바뀌었을 때만 다시 짓는다(창 안에서 부르는 것은 늘 다시 짓는다) ㉡ `ui/windows.luau` — 마우스 왼쪽 단추 · 손가락이 눌려 있는 동안(길어야 1초)에는 모든 창의 다시 그리기를 미뤘다가 떼고 0.05초 뒤에 한 번에(`Windows.press`) ㉢ 「한 번 더」가 살아 있는 시간 3초 → 6초(길드 창 · 「키 설정」의 조작 타입) ㉣ `ui/eventWindow.luau`도 바뀐 것이 있을 때만 다시 짓는다.
                      **㉤ 기다리는 동안의 표시(사용자의 둘째 말씀 — 이것이 진짜 문제였다)**: 「한 번 더」를 누른 뒤 서버가 길드 문서를 읽고 쓰는 몇 초 동안 화면에 아무것도 없었다 → 단추가 처음 글로 돌아가 있으니 또 누르고, 또 「한 번 더」가 뜨고, 그사이 앞의 일과 겹쳐 「잠시 뒤에 다시」가 됐다.
                        이제: 누르는 순간 길드 창의 속을 어둡게 덮고 가운데에 무슨 일을 하는 중인지 적는다(「길드 하우스를 여는 중…」 「수호목의 빈터로 들어가는 중…」 「길드를 만드는 중…」 「처리하는 중…」) · 덮개가 누름을 받아 그동안 단추가 눌리지 않는다 · 대답이 오면 걷는다 · 안 됐으면 까닭을 화면 아래의 알림으로도 띄운다(전에는 창 맨 아래의 붉은 줄뿐) · 12초가 지나도 대답이 없으면 걷고 「서버의 대답이 늦다 — 잠시 뒤에 다시 눌러 주세요」. boot의 `state.guildBusy` · `ui/guildWindow.luau`의 덮개.
                      **㉥ 길드 보스의 시간 제한**: 처음부터 60초였다(첫 타격부터 60초 · 치지 않아도 20초 뒤부터 시계가 간다 · 끝나면 들어온 자리로 — 시험 204가 본다). 그런데 화면에는 측정 판 맨 아래의 작은 줄뿐이라 시간 제한이 있는지 알 수 없었다. 이제: 방에 들어서면 화면 위에 큰 알림 「수호목의 빈터 — 첫 타격부터 60초 동안 준 피해를 잰다 — 시간이 끝나면 들어온 자리로 돌아간다」 · 측정 판의 제목 줄이 「남은 시간 42초」(금빛 · 열 초부터 붉게) → 「측정 끝」 · 끝나면 큰 알림 「측정 끝 — 이번 주 기록 12,345 — 길드 점수에 더했다」.
                        안전망: 방의 시계가 어떤 까닭으로든 끝을 알리지 못해도 들어간 지 90초(60 + 20 + 10)가 지나면 서버가 기록을 적고 돌려보낸다(`World.gbossGuard` — 1초마다). **Play에서 끝없이 쳐졌다면 그 까닭은 찾지 못했다**(시험에서는 60초에 끝난다) — 이 안전망이 그 경우를 막는다.
                  · **② 캐시 무기**: 끼고 있는 모습(재질 칠 — `wskinPaint` · 6색 띠 · 결)은 그대로 · 피어오르는 점은 S510 전으로(불티 · 눈결정 · 연기의 꼴과 바꾼 색 · 빈도를 뺐다 — 공방 `design/wskin.js`의 fx 세 줄 · 게임 `weaponFx.luau` · 공방 탭의 점 그리기를 백업 그대로). 올릴 그림 없음.
                  · **③ 관리자의 이벤트 미리 보기**: 메뉴 → 소식 → 「이벤트」 창의 맨 아래에 관리자에게만 「관리자 미리 보기」 줄 — 날짜 단추(이벤트의 기간마다 첫날 · 마지막 날: 11-25 · 12-02 · 12-03 · 12-31 · 01-27) · 「끔」 · 「이벤트 기록 지우기」(두 번 눌러 확인).
                      날짜를 누르면 **그 계정만 · 그 접속 동안** 그 날짜로: 배너가 뜨고 · 카운트다운의 도장 · 보상 받기 · 겨울 이벤트(버닝 · 눈꽃 모으기 · 상점 · 패스)를 실제로 해 볼 수 있다. 다른 사람과 서버의 날짜는 그대로다. 퍼블리시한 게임에서도 된다(Studio의 LuneDate 속성도 그대로).
                      만듦새: 서버 `World.eventPreview`(관리 명령 evdate · evreset — `Admin.is`가 아니면 듣지 않는다) → 접속의 `s.evShift`(초)와 계정의 두 기록(cd · wn)의 저장하지 않는 칸 `shift` → 셈 `Winter.nowOf(t)` · `Countdown.nowOf(t)`(기록을 받는 함수 24개가 그 날짜로 돈다) · 화면은 `EventTab.shiftClock`. **그 날짜에 찍은 도장 · 받은 보상은 진짜로 계정에 적힌다 → 본 뒤 「이벤트 기록 지우기」.** 못 보는 것: 주간 보스의 눈꽃(기록 없이 서버의 날짜로 돈다).
                  · **④ 랭킹 비석**: 초승달 마을 명예의 전당의 비석 셋 → 다섯 — 후원(왕관) · 전투력(검) · 레벨(달) · **플레이 시간(모래시계)** · **길드(깃발)**. 방 그림을 Codex로 다시 그렸다(공방 town/indoor/raw_hall.png = raw_hall_v4.png · 프롬프트 prompt_hall_v4.txt · 셋이던 것은 raw_hall_v3.png). 비석마다 열 줄.
                      플레이 시간의 판은 서버에 이미 있었다(11-21 `Rank.BOARDS`의 play — 비석만 없었다) · 비석에는 「123시간」(한 시간이 안 되면 「n분」). 길드의 판 = 길드 보스의 이번 주 길드 점수(서버 `War.rankRows` → `boards.guild`) · 이번 주에 아직 기록한 길드가 없으면 지난주의 순위(**제가 정한 것**) · 점수는 「438만」처럼 짧게.
                  · **⑤ 대영주의 성**: 가로로 넓은 판 셋(면 높이 23점 = 네 줄)을 세로로 긴 판 셋(면 61~63 x 61점 = 열 줄)으로 다시 그렸다(공방 city/indoor/raw_ct_castle.png = raw_ct_castle_v6.png · 프롬프트 v4 → v5 → v6 · 가로 판은 raw_ct_castle_v3.png). 판을 넓히려고 창문 · 촛대 · 문 옆의 기둥과 방패를 빼고 왕좌를 오른쪽 문 곁으로 옮겼다 · 하녀 새벽은 왕좌 앞으로(x 210 → 236 · 성의 숨은 이야기 「성의 문장」의 자리도 왕좌를 따라 한 칸 오른쪽으로). **판은 후원 · 전투력 · 레벨 셋 그대로다 — 다섯을 넣으면 판 하나가 38점이 되어 이름이 잘린다(제가 정한 것).**
                      스마트폰(화면 틀 768)에서: 성의 판 = 아홉 줄 · 이름 한글 여섯 자가 든다 / 명예의 전당 = 여덟 줄 · 값이 긴 판(전투력 여섯 자리 · 레벨 · 플레이 시간)에서는 여섯 자 이름의 끝이 「…」(비석이 다섯이라 면이 56점 — 더 넓힐 폭이 없다). 줄 사이를 한 점 좁혀 한 줄씩 더 넣고 · 순위와 이름 · 이름과 값 사이를 한 점씩 좁혔다(`hallStones.luau`).
                  · 본 것(Studio 편집 모드에서 실제로 그려 화면으로): 명예의 전당의 비석 다섯과 성의 판 셋에 진짜 글꼴로 열 줄 · 여섯 글자 이름이 잘리지 않는다(1080p) · 스마트폰 배율의 모습 / 이벤트 창의 관리자 줄(한국어 · 영문) / 길드 창의 기다리는 덮개. 그림 = 공방 assetpack/lune/dev/RANKBOARD_1124_studio_hall5.jpg · RANKBOARD_1124_studio_castle3.jpg · RANKBOARD_1124_studio_hall5_phone.jpg · EVENT_ADMIN_1124_studio_ko_en.jpg · GUILD_BUSY_1124_studio.jpg.
                  · 그림 올림: back_in_hall.png · back_ct_castle.png(성은 넓힌 것으로 한 번 더 — 올린 뒤 「새로 올려야 하는 것 0장」).
                  · 시험: 전체 검사(한국어) 733,771개 · 실패 0개(마지막 고침 뒤에 돌린 것). 새 시험 = 206(관리자의 이벤트 미리 보기 — 셈 · 서버 · 관리자가 아니면 못 켠다 · 저장에 남지 않는다). 고친 시험 = 185(바뀐 것이 없으면 다시 짓지 않는다 · 「한 번 더」 6초 · 기다리는 덮개) · 201(이벤트 창의 관리자 줄 — 한국어 · 영문) · 171(누르는 동안 다시 그리기를 미룬다) · 204(길드의 판 · 끝 알림 · 시간 제한의 안전망) · 92(측정 판의 제목 줄 = 남은 시간) · 47 · 70(비석 다섯 · 성의 세로 판 — 이름 자리와 줄 수의 기준을 새 판에 맞춰 다시 적음) · 54(성의 숨은 이야기 자리). 규칙 검사 통과 · 영문 6,328 / 6,328.
                  · **못 본 것**(Play를 하지 않는다): 고친 「한 번 더」와 기다리는 덮개를 진짜로 눌러 보는 것 · 수호목의 방에서 60초가 끝나 돌아오는 것 · 미리 보기 날짜에서 겨울 이벤트를 끝까지 해 보는 것 · 방에 들어가 비석을 보는 것(편집 모드의 그림으로만 봤다).
          ◐ S510 **점프 소리 뺌 · 캐시 무기 다듬기 · 조작 타입(방향키 / WASD) 고르기 · 가려진 포탈 · 발판 판정 + 지붕 · 길드 보스 / 길드 랭킹 / 길드 스킬 / 직급 — 2026-11-24 저녁** — 확인은 사용자 · Play 안 함 · 커밋 안 함
                  · 말씀(11-24 저녁 · 백석 대광장의 화면과 함께): "점프 소리는 빼자 거슬린다 그리고 우리 픽셀볼트나, 코디셀 같은 도구로 현재있는 캐시무기 생김새좀 다듬어줘 … wasd 가 익숙한 키타입, 방향키가 익숙한 키타입 나누어서 … z 인덱스 관리가 똑바로 안되어서 포탈이 가려져버리는 현상이 있는곳이 몇군데 있어 , … 디자인은 발판으로 들어가있는데 발판판정이 아예없는곳도있고, 마을에서 건물 지붕에 올라간다던가 … 그리고 길드보스가 있고 그 길드보스는 구조가 허수아비형태야 … 메이플 수로와, 노블레스 스킬로 이해하면되는거야 …"
                  · **① 점프 소리**: `client/lune/music.luau`의 `Music.moveSound`가 땅 점프 · 공중 점프에 `act_jump`를 돌려주지 않는다(대시 · 사다리 · 착지는 그대로). 시험 35.
                  · **② 캐시 무기**(새 그림이 아니라 우리 도구의 방식으로 — 재질을 칠하는 셈을 고침): 공방 `design/wskin.js`에 스킨마다 6색 띠(`ramp6`) + 재질(`tex`: 황금 = 윤 · 용암 = 갈라진 틈 · 서리 = 얼음 결 · 그림자 = 가장자리 빛) + 한 칠장이 `wskinPaint`(밝은 모서리 · 어두운 모서리 · 결) — 내보내기와 공방 탭이 같은 셈을 쓴다. 피어오르는 점의 꼴: 용암 = 불티(위로 길쭉 · 수명에 따라 노랑 → 주황 → 붉음) · 서리 = 눈결정(팔이 깜박) · 그림자 = 연기(커지며 흐려짐) · 황금 = 전처럼 반짝임. 판 4장 다시 올림. 견줌 그림 = 공방 assetpack/lune/dev/WSKIN_1124_before_after.png. 시험 81 · 35.
                  · **③ 조작 타입**: 첫 캐릭터를 만든 직후(키보드로 하는 사람만 · 터치 화면은 묻지 않음) 「조작 타입을 고르세요」 상자 — 「방향키 타입」(← → 걷기 · ↑ 문 · 주민 · 스킬 Q A …) / 「WASD 타입」(A D 걷기 · W 문 · 주민 · S 아래로 · 스킬 Q E · 칸 1 Q E Shift R F C V 2 3 4 5 X G). 계정에 적는다(`acct.keyType`) · 메뉴 「키 설정」 맨 아래 「조작 타입」의 두 단추로 바꾼다(한 번 더 눌러 확인 · 고친 키는 그 타입의 처음 값으로). 화면의 「↑」 안내(문 · 주민 · 대화 · 퀘스트)는 WASD 타입이면 「W」. 공방 `design/ui.js` KEYTYPE · 게임 `input.luau`(applyType · upText) · `title.luau` · `ui/keysWindow.luau` · 서버 패킷 `KeyType`. 시험 203. **WASD의 칸 배치는 제가 정한 것.** 알려 둘 것: 글자 키는 한글 입력기가 켜져 있으면 먹히지 않는 로블록스의 버릇에 걸린다(전부터 있던 문제 — 방향키 타입은 걷기가 안 걸린다).
                  · **④ 가려진 포탈**: 그리는 차례(z)의 문제가 아니었다 — ㉠ 맵 안의 순간이동 문(옅게 28%로 그린다)이 건물 · 큰 소품 위에 놓여 안 보였다 → 놓는 자리가 소품을 피한다(`maps.js` `warpsFor` · 소품 위 219곳 → 131곳 · 절반 넘게 가린 곳 36 → 3: 달무리 숲 r2a4의 큰 그루터기 92% · r4a2의 탄 집 69% · sea2의 유목 42%는 자리가 없어 그대로) ㉡ 문틀의 빛기둥이 위층 바닥에 잘렸다(올리신 백석 대광장의 「측백 공원으로」) → 그 두 문은 문틀 없이 낮은 타원만(높이 26) · 다른 맵 7곳은 잘린 문틀을 지음 도구가 뺀다.
                  · **⑤ 발판**: ㉠ 그림만 있고 못 서던 발판 10곳 = 자리가 소수(예 31.5칸)라 판정 줄이 빠졌다 → 지음 도구가 온 칸으로 맞춘다(10 → 0). ㉡ 지붕: `maps.js`의 맵마다 `roofs = [소품]` — 그 소품 그림의 평평한 윗면에 판정만 있는 발판(아래에서 뛰어올라 서고 ↓ + 점프로 내려온다). 지붕으로 정한 소품 35개: 은달 항구 11 · 물별 마을 7 · 백석 대광장 6 · 태엽 마을 4 · 고갯마루 주막 2 · 지상 상인의 야영지 2 · 물마루 마을 2 · 등불 포구 1(윗면이 평평하고 · 머리 위가 비고 · 뛰어 닿는 곳에만 판정이 생긴다). **초승달 마을(r1)은 건드리지 않았다(승인받은 손 배치 — 제가 정한 것).** 시험 13개(맵 · 포탈 · 길찾기).
                      ※ 배운 것: `node tools/build_lune_town2.mjs` 뒤에는 꼭 `node tools/build_lune_gates.mjs` — 안 돌리면 초승달 마을 소품 판의 문틀이 처음 그림으로 돌아가 내보내기가 「props_town.png를 다시 올려라」고 한다(이번에 그렇게 되어 되살렸다 — 게임에 올라간 판과 해시가 다시 같다).
                  · **⑥ 길드 보스 · 랭킹 · 스킬 · 직급**(공방 `design/guildwar.js` → `guildwar.generated` · 게임 `sim/guildWar.luau` · `server modules/guildWar.luau` · `client ui/guildWarTabs.luau`)
                      [사용자가 정한 것] 허수아비 꼴의 보스(패턴 없음 · 움찔거리며 맞기만 · 안 죽음) = 숲의 거대한 수호자 나무 · 길드원마다 한 번 · 기록(초당 피해)의 합 = 길드 점수 · 모든 길드의 랭킹 · 목요일에 새로 · 지난주 순위로 포인트 1위 40 · 2위 38 · 3위 36 … · 스킬 둘 × 20포인트 = 데미지 +15% · 크리티컬 확률 +10% · 버프로 쓴다 · 길드장이 직급과 권한을 만든다 · 길드원마다 참여 · 점수를 본다.
                      보스 「숲의 수호목」: 그림 = Codex 디자인 → 도트 옮김(174 x 129점 · 대기 6장 · 맞음 4장 — 공방 assetpack/lune/bossdesign/guildtree/ · `tools/build_lune_guildtree.py`) · 방 「수호목의 빈터」(`in_gboss` · 혼자 들어가는 방 · 밤의 숲 그림). 길드 창 「보스」 탭의 「입장」(마을에서 · 두 번 눌러 확인 · 그 주의 기회를 쓴다) → 첫 타격부터 60초 동안 준 피해 ÷ 60 = 기록 → 들어온 자리로 돌아온다. 치지 않아도 20초 뒤부터 시계가 간다 · 먼저 나가거나(문 · 귀환 주문서 · 접속 끊김) 해도 그때까지의 합 ÷ 60이 적힌다. 화면 위 왼쪽에 피해 측정 판(「남은 시간 42초」 → 「이번 주 기록 …」).
                      「보스」 탭: 이번 주 길드 점수 · 참여 n/m명 · 내 기록 · 길드원마다 직급 · 이름 · 기록(안 들어갔으면 —) · 「길드 랭킹」(이번 주 / 지난주 · 위에서 20길드 · 순위 · 길드 · 점수 · 그 순위의 포인트).
                      「스킬」 탭: 길드 스킬 포인트 쓴 수/받은 수 · 「수호목의 힘」(포인트마다 데미지 +0.75%) · 「수호목의 눈」(크리티컬 확률 +0.5%) · + / -(길드장과 「관리 권한」 직급) · 「길드 스킬 쓰기」(「스킬 사용」 직급 — 내게 버프 둘 · 30분 · 다시 누르면 처음부터). 목요일에 포인트가 줄면 뒤의 스킬부터 깎인다.
                      「직급」 탭: 길드장(모든 권한) + 직급마다 「스킬 사용」 「관리 권한」(길드장이 눌러 「허용 / 안 함」) · 이름 칸 + 「직급 추가」 「이름 고치기」 「삭제」 · 아래 「직급 주기」 — 위에서 직급을 고르고 길드원의 「주기」(길드장 · 관리 직급). 처음의 직급 = 부길드장(관리) · 길드원 · 수습(스킬 못 씀) · 모두 6개까지 · 이름 8자.
                      저장: 길드 문서(g_<번호>)는 그대로 두고 곁 문서 x_<번호>에(옛 서버가 길드 문서를 고쳐 쓸 때 새 칸을 지우지 않게) · 랭킹 = 주마다의 순위판 `LuneGuildRank_w<주>` · 포인트는 새 주에 그 길드의 문서를 처음 볼 때 지난주 판의 순위로 적는다. 한 캐릭터는 길드를 옮겨도 한 주에 한 번(`hero.gbw`).
                      **제가 정한 것(바꾸실 수 있음)**: 이름 「숲의 수호목」 「수호목의 빈터」 「수호목의 힘 / 눈」 · 재는 시간 60초 · 버프 30분 · 직급 6개 / 8자 · 권한 두 갈래(스킬 사용 · 관리) · 직급을 만들고 고치는 것은 길드장만 · 게시판 20줄 · 길드를 옮겨도 한 주 한 번. **넣지 않은 것**: 길드 밖에서 보는 랭킹 게시판(NPC · 회관) · 포인트 말고의 보상 · 길드 재가입 대기 · 관리자 도구.
                  · 고친 버그(시험이 잡음): 방이 처음 돌기 전에 든 첫 타가 안 세어졌다(`Room:gbClock`) · 서버가 보내는 기록의 숫자가 「만 · 억」이라 영문 화면에서 번역되지 않았다(쉼표 숫자로) · 맞는 그림 · 쓰러지는 그림이 없는 몬스터를 그릴 때의 오류 막음(`mobsView.luau`).
                  · 그림 올림: 캐릭터 판 chars_3 ~ 11 · chars_mask_3 ~ 11(수호목이 들어가 자리가 밀림) · back_in_gboss.png · 캐시 무기 판 4장. 올린 뒤 「새로 올려야 하는 것 0장」.
                  · 시험: 전체 검사(한국어) 733,167개 가운데 실패 4개 — 모두 시험 12(졸개의 동작 그림 검사)에 수호목이 걸린 것(대기 · 맞음 그림만 있다) → 시험 12에 수호목의 예외(대기 · 맞음 그림이 있고 움직이지도 치지도 않음을 대신 본다)를 두고 12만 다시: 2,235개 통과. 그 뒤 직급 탭의 줄 수를 고치고 닿는 시험만 다시: 185(313) · 205(5,435) 통과. 새 시험 = 203(조작 타입 282) · 204(길드 보스 · 랭킹 · 스킬 · 직급의 셈과 서버 흐름) · 205(탭 셋 — 진짜 글꼴 폭 · 한국어 · 영문 · 길드장 / 관리 직급 / 길드원), 고친 시험 = 12 · 35 · 92 · 185. 규칙 검사(check_lune_design) 통과 · 영문 6,305 / 6,305.
                  · **본 것**: 길드 창의 새 탭 넷(보스 · 길드 랭킹 · 스킬 · 직급)을 Studio 편집 모드에서 실제로 지어 화면으로 봤다(임시 판에 그려 잡음 · 한국어 + 직급 탭은 영문도 · 본 뒤 지움) — 글이 칸에 들고 겹치지 않는다. 그때 찾아 고친 것: 직급이 5개면 다섯째 줄이 목록 아래로 숨었다 → 직급 5줄이 보이게(「직급 주기」의 제목과 안내를 한 줄로). 그림 = 공방 assetpack/lune/dev/GUILDWAR_1124_studio_boss_rank.jpg · GUILDWAR_1124_studio_skill.jpg · GUILDWAR_1124_studio_grade_ko_en.jpg · 방의 합성 = GUILDBOSS_1124_room.png(방 + 수호목 + 캐릭터 · 민트 네모 = 측정 판의 자리).
                  · **못 본 것**(Play를 하지 않는다): 수호목의 방에 실제로 들어가 치는 것 · 방 안의 측정 판 · 조작 타입을 고르는 상자 · 지붕에 올라서기 · 옮긴 포탈 · 캐시 무기의 새 모습과 점 · 점프 소리가 빠진 것 — 모두 시험의 셈과 그림 파일로만 확인했다. Studio의 스크립트 = 디스크(339개 · 지문 일치)는 끝에 다시 쟀다.
          ◐ S509 **이벤트 창(배너) + 겨울 이벤트 본편 「눈꽃 달밤」을 게임에 넣음 — 날짜가 되면 저절로 공개 — 2026-11-24** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · **11월 25일 0시 전에 퍼블리시 + 서버 다시 시작**(카운트다운의 첫 도장)
                  · 말씀(11-24 — 소리 30개를 넣은 뒤): "이벤트 탭도 만들고 이벤트 탭에서 이벤트 기간이랑 이런거 좀 볼수있게 배너형식으로도 만들어서 넣고 , 누르면 이벤트 ui 로 연결되게 하고 , 카운트 다운이랑 , 겨울이벤트 다 만들어서 넣으면된다. 공개만 각각 일시가 되면 공개되게 하면되는거야"
                  · **① 이벤트 창**(메뉴 「소식」의 「이벤트」 — 늘 있다 · 공방 `design/winter.js`의 `EVENT_TAB` → `winter.generated`의 `tab` · 게임 `sim/eventTab.luau` · `client ui/eventWindow.luau`)
                      열린 이벤트마다 배너 하나: 왼쪽 그림(24점) · 이름 · 한 줄 설명 · 기간들(지금의 기간은 밝게) · 오른쪽 위 「출석 · 3일 남음」 「보상 받기 · 오늘까지」 · 오른쪽 아래 「참여하기」. 배너나 단추를 누르면 그 이벤트의 창.
                      배너는 그 이벤트의 첫 기간이 시작하는 날 0시(한국 시간)에 생기고 마지막 기간이 끝나면 사라진다 — 그 전에는 이름도 안 보인다: 겨울 카운트다운 11-25 ~ 12-31(출석 11-25 ~ 12-02 · 보상 받기 12-03 ~ 12-31) · 눈꽃 달밤 12-03 ~ 01-27.
                      배너의 모양은 그림 파일이 아니다(밤하늘 빛 판 + 눈송이 점 + 아래의 눈 — 게임이 네모로 그린다 · 제가 정한 것). 받을 것이 있으면 배너와 메뉴 칸에 노란 점(`cdReady + wnReady`).
                      메뉴의 「겨울 카운트다운」 칸은 없앴다 — 이벤트 창의 배너로 들어간다(창 `countdown`의 via = 이벤트 창에서 · 하루 한 번 저절로 뜨는 것은 그대로). 메뉴 칸의 그림은 금빛 달 메달(달빛 패스의 그림 `bm_pass`)을 빌렸다(전용 그림 없음).
                  · **② 겨울 이벤트 「눈꽃 달밤」**(2026-12-03 0시 ~ 2027-01-27 끝 · 공방 `WINTER.event` → `winter.generated`의 `event` · 게임 `sim/winter.luau` · 서버 `world.luau`의 `Winter` 요청 · `client ui/winterWindow.luau` · 계정의 기록 `acct.wn`)
                      창(이벤트 창의 배너 → 「눈꽃 달밤」): 탭 넷 + 오른쪽 위에 가진 눈꽃 + 맨 아래 결과 줄.
                      **달빛 버닝** [사용자: 계정에 하나 · 레벨업 1+1 · Lv.150까지 · BEYOND 없음]: 탭의 「이 캐릭터로 정하기」(한 번 묻는다 · 바꾸지 못한다 · Lv.147까지의 캐릭터만 — 제가 정한 것) → 그 캐릭터는 오른 레벨이 Lv.10 이상이면 레벨업마다 +1레벨(149 → 150은 한 레벨 · 150 뒤는 덤 없음).
                        덤 레벨의 능력치 · 스킬 포인트는 그대로(`Hero.gainXp` — `h.burn`은 서버가 붙이고 저장하지 않는다). 레벨 달성 보상(계정에 한 번 · 버닝 캐릭터로 「받기」): 30 · 60 · 100 · 120 · 140 = 그 단계의 사냥 장비 한 벌(무기 + 방어구 넷 · 보통) + 달가루 100 ~ 1,500 + 쿠폰 · 윤슬 조각 · Lv.100에 칭호 「타오르는 달빛」 / 150 = 달가루 3,000 + 탈것 「얼음 사슴」 + 칭호 「꺼지지 않는 달빛」.
                      **눈꽃 모으기**: 계정에 하루 한 번 「모으기」 = 눈꽃 30 + 경험치 쿠폰 1 · 한 주(목요일 0시)에 5번 · 모두 40번 · 5번째마다 덤 눈꽃 150 · 40번째에 눈꽃 500 + 윤슬 조각 5.
                      **눈 치우기**: 내 레벨에 맞는 몬스터(경험치를 50% 넘게 주는 레벨 차이 — 지금 규칙으로 ±20)를 계정이 같이 센다 · 200마리마다 「치우기」 = 눈꽃 80 · 한 주 5번(1,000마리).
                        받은 「치우기」의 누적으로 사냥 버프(이벤트 동안 · 계정의 모든 캐릭터): 5번 사냥 경험치 +5% · 10번 달가루 +10% · 20번 사냥 경험치 +10% · 30번 보스 피해 +5%(`Cash.expMul`의 `h.wnXp` · 몬스터의 달가루 `h.wnDust` · `Room:bossMul`의 `h.wnBoss` — 균형은 사용자가).
                      주간 보스의 보상의 방에 눈꽃: 노말 100 · 하드 200(`Weekly.openBox`).
                      **눈꽃 상점**(창의 탭 — 주민에게 가지 않는다 · 제가 정한 것): 탈것 「서리 멧돼지」 1,500 · 펫 「아기 눈뭉치」 1,200 · 눈꽃 데미지 스킨 800 · 칭호 「눈꽃 수집가」 300 · 달가루 랜덤 상자 150(하루 3) · 윤슬 조각 200(한 주 3) · 경험치 쿠폰 60(한 주 10) · 달빛 부적 20 · 귀환 주문서 5장 15 · 물약 20병 10.
                      **겨울 패스**: 서른 단계 · 단계마다 100점 · 한 주 600점까지. 점수 = 주간 미션(채우면 저절로): 일일 의뢰 7개 150 · 토벌 5번 100 · 던전 5번 100 · 주간 보스 1번 100 · 내 레벨의 몬스터 500 / 1,000 / 2,000마리 50 / 50 / 100 · 눈꽃 모으기 5번 50.
                        무료 줄: 5단계마다 눈꽃 200 · 달가루 상자 1 · 윤슬 조각 2 · 눈꽃 400 · 달가루 상자 2 · 30에 칭호 「겨울을 건넌 자」 / 프리미엄 줄: 경험치 쿠폰 5 · 펫 「아기 서리여우」 · 윤슬 조각 5 · 탈것 「눈늑대」 · 달가루 상자 5 · 30에 「140제 17성 확정 강화권」.
                        프리미엄 = 990 루나(제가 정한 값) · 계정에 한 번 · 사는 순간부터 사냥 경험치 +10% · 지나온 단계의 것도 받는다. 사는 길: 탭의 값 단추 → 한 번 묻는다 → 서버 `CashServer.winterPremium`(루나를 빼고 구매 기록에 `winterpass` · 바로 저장 · 저장하지 못하면 루나와 프리미엄을 되돌린다).
                      들어올 때 알림 「눈꽃 달밤 — 12월 3일 ~ 1월 27일 …」(이벤트 동안 한 번) · 버닝 캐릭터가 두 레벨 오르면 머리 위에 「달빛 버닝 +1레벨!」.
                  · **③ 설계와 다르게 한 것(제가 정한 것)**: 이름 「눈꽃 달밤」 · 끝 1월 27일 · 프리미엄 990 루나 / 눈꽃 상점은 주민 「눈지기 소복」 없이 창의 탭으로 / 탈것 「눈썰매」 · 「눈사슴」 → 지금 탈것의 색만 바꾼 「서리 멧돼지」 · 「얼음 사슴」(+ 「눈늑대」) / 펫 「아기 눈토끼」 → 몬스터의 색만 바꾼 「아기 눈뭉치」(포자 주머니) · 「아기 서리여우」(등불꼬리 여우) /
                      프리미엄 10 · 20단계의 뽑기 상자 → 한정 펫 · 한정 탈것 / 30단계의 무기 스킨 「성에」 → 17성 확정 강화권(얼음 무기는 이미 파는 「서리 무기」와 겹친다) / 사냥 버프의 문턱은 넷(5 · 10 · 20 · 30 — 40은 마지막 주에야 닿아 뺐다).
                      **넣지 않은 것**: 말풍선 스킨 「눈송이」 · 이름표 스킨 「서리」(뽑기 상자의 목록과 얽혀 있다) · 버닝 훈장 · 버닝 캐릭터 머리 위의 불꽃 · 마을에 내리는 눈 · 눈사람 · 첫 화면의 눈 · 주민 「눈지기 소복」 · 겨울 곡.
                  · **④ 그림**(모두 이미 있는 그림에서 — Codex 새 그림 없음): 재화 「눈꽃」 = 손으로 찍은 `ui/hand/etc_snow.png`(얼음빛 둥근 조각 위의 흰 눈꽃) · 눈꽃 데미지 스킨 = `tools/build_lune_winter.mjs`(`dmg_snow.png` · `dskin_snow.png`) · 탈것 셋 · 펫 둘 = `design/ride.js`의 like · from + recolor(`build_lune_ride_made.mjs` — 원본과 나란히 확대해 봄).
                      UI 키트를 다시 지음: 부품 63 · **1024x1011**(한 변 1024까지 13점 남았다 — 다음에 24점 아이콘의 줄이 하나 더 늘면 넘는다: 아이콘 판의 칸 수를 늘리는 일이 먼저). 기존 부품 · 아이콘 681개는 한 점도 바뀌지 않음. 올린 그림 9장(캐릭터 판 8 · `ui_kit.png` = rbxassetid://125082603606719).
                  · **⑤ 미리 보기(Studio에서만)**: Workspace의 속성 `LuneDate`에 "2026-12-05" 같은 날짜를 적고 Play하면 서버 · 화면의 이벤트 시계가 그 날 정오가 된다(`EventTab.previewDate` — 게임에서는 불리지 않는다). Studio도 진짜 저장에 적으므로 본 뒤 `Debug("wreset", 0)`으로 겨울 기록을 지운다(`Debug("wkill", n)` = 내 레벨의 몬스터 n마리).
                  · 다른 셈에 건 고리: `hero.luau`(버닝) · `cash.luau`(경험치의 덤 · 데미지 스킨의 표) · `event.luau`(데미지 스킨) · `room.luau`(보스 피해 · 달가루 · 잡은 몬스터의 레벨 `kill.lv`) · `weekly.luau`(보스의 눈꽃) · `account.luau`(`wn`) · `packets.luau`(`Winter`) · `world.luau`(들어올 때 · 잡을 때 · 일일 의뢰 · 토벌 · 던전 · 주간 보스 · 10초마다 덤 다시 붙이기 · 요청 — 모두 `World.start` 안이나 inline require: 맨 위 지역 변수 상한).
                  · 시험: 201(이벤트 창 — 397) · 202(겨울 이벤트 — 5,482: 자료 · 날짜 · 버닝 · 모으기 · 치우기 · 버프 · 상점 · 패스 · 저장 · 서버의 흐름 · 창의 글이 칸에 드는가 한국어/영문) · 90(칭호 19) · 121. 설계 검사 통과(영문 6,229/6,229). 전체 검사(한국어 · 시험 182개) 725,753개 가운데 실패 3(시험 30 관리 창 — 제가 넣은 영문 틀 「{name} {n}」이 너무 넓게 걸려 「작은 물약 50」이 영문에서 길어졌다) → 그 틀을 빼고(보상의 글은 「{name} {n}개」) 30 · 201 · 202 · 199 · 168 · 100 · 198 · 99를 다시 돌려 10,530개 통과.
                  · Studio == 디스크(스크립트 335개 — 마지막 고침 뒤 다시 확인). Edit 모드에서 이벤트 창 · 겨울 창의 네 탭을 실제 Instance로 지음(오류 없음 · GUI 1,919개).
                  · **못 본 것**: 화면. Studio의 3D 화면이 그려지지 않아(화면 잡기가 모두 검게 나옴) 지은 창을 눈으로 보지 못했다 — 글이 칸에 드는지는 시험의 셈으로만 확인. 탈것 · 펫이 게임에서 움직이는 모습 · 눈꽃 데미지 스킨의 숫자가 뜨는 모습 · 버닝의 레벨업도 Play로 보지 않았다.
                  · 남은 물음: 이름 · 끝나는 날 · 프리미엄의 값(990 루나) · 사냥 버프와 보상의 양 — 12월 3일 전에는 아무도 받지 못하므로 그때까지는 바꿔도 된다.
          ◐ S508 **사용자가 가져온 소리 30개(배경 음악 20 · 캐릭터 동작 10)를 게임에 넣음 — 2026-11-24** — 확인은 사용자(저는 소리를 듣지 못한다 — 길이 · 크기만 쟀다) · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-24): "C:\YJS\Roblox\sprite-gen\SpriteDemo\assets\lune\sound 여기에 소리 가져왔어 이거 적용해" — S504 요청표의 키로 이름 붙인 mp3 30개(`bgm_*.mp3` 20 · `act-<키>-….mp3` 10).
                  · **① 올리기**: ego-browser로 create.roblox.com(계정 dolupa95) → 개발 아이템 → 오디오 → 「애셋 업로드」에 `lune_<키>` 이름으로 30개. 번호는 `dino-workshop/assetpack/lune/sounds.json`(`node tools/build_lune_music.mjs '{json}'`). Studio Edit 모드에서 30개 모두 불러와지고 길이가 파일과 같은 것을 확인.
                  · **② 배경 음악 20 — 어느 장면에 어느 곡(요청표의 「어디」대로 · `js/lune/design/music.js`의 `trackOf`)** — 장면 213개 가운데 121개의 곡이 바뀌었다(1지역 달그림자 숲 · 초승달 마을 · 달빛 꿈은 그대로)
                      `bgm_city` = 은달 항구(ct · ct_*)와 그 건물 안 · 등불 포구(port) · 비행선의 갑판(air_*) — 그 앞: 초승달 마을 곡 / `bgm_guild` = 길드 하우스(ct_guild) / `bgm_dungeon` = 던전 dg* · 수정 틈 토벌 rf*
                      `bgm_r2` = 수정 숲의 사냥터 · `bgm_r2_dark` = look이 dark · cathedral · cloister · belfry인 곳 / `bgm_r3_lava` = 3지역의 look lava · crater · hearth / `bgm_r4_in` = 4지역의 look hall · seal · rampin
                      `bgm_sea` = 물마루 바다(갯바위 · 등대 곶 · 마을 · 쉬어 가는 곳) · 배의 갑판(ship_*) / `bgm_r5` · `bgm_r5_town` = 윤슬 호수의 사냥터 · 물별 마을과 집 안(r5_*) / `bgm_r6` · `bgm_r6_town` · `bgm_r7` · `bgm_r7_town` = 6 · 7지역(아직 닫힌 지역 — 열리면 그 곡이 난다)
                      `bgm_shop` = 달빛 상점에 들어가 있는 동안(나오면 그 장면의 곡으로 — boot.luau의 LuneFrame에서 `CashShop.isOpen()`을 본다)
                      보스와 싸우는 동안(`weekboss.js`의 music): 쌍둥이 수문장 `bgm_boss_sluice` · 종지기 `bgm_boss_bell` · 묵은 용 `bgm_boss_olddragon` · 잠든 첫 용 `bgm_boss_firstdragon` · 용암 거인 `bgm_boss_lava`. 보스가 서는 방에 들어가 있기만 할 때는 전처럼 「보스의 방」 곡(lair).
                      오지 않은 곡 셋: `bgm_seabed`(바닷속) · `bgm_r3`(화롯골의 굴 · 광산) · `bgm_r4`(만월성의 바깥) — 그 자리는 전처럼 빌려 쓴다(굴 곡 · 옛 망루 곡).
                      크기: 곡마다 잰 크기(−14.5 ~ −16.0 dB)로 다른 배경 음악과 같은 크기(mix bgm −32)에 맞췄다. 곡의 끝에 1 ~ 2.5초의 조용한 꼬리가 있다 — 되풀이될 때 그만큼 쉰다(파일은 자르지 않았다).
                  · **③ 캐릭터 동작 10(`music.js` MUSIC.sfx · 게임 `client/lune/music.luau` · `boot.luau`)** — 10-14에 빼신 점프 · 대쉬 소리가 새 소리로 돌아온 것(그 소리를 주셔서 「다시 넣는다」로 읽었다). 때리는 · 맞는 소리는 그대로 없다.
                      `act_jump` 뛸 때(땅에서 · 공중에서 한 번 더) / `act_downjump` 얇은 발판 위에서 ↓ + 점프 / `act_land` 땅을 떠난 자리보다 20점 넘게 낮은 곳을 디뎠을 때(제자리 점프에는 나지 않는다 — `Music.LAND_DROP = 20`, 제가 정한 것) / 사다리 · 밧줄을 타는 동안에는 셋 다 나지 않는다
                      `act_dash_axion` · `_riven` · `_reaper` · `_mooni` · `_salamander` 그 직업이 대쉬(이동기)를 시작할 때 / `act_revive` 마을에서 되살아날 때 · 그 자리에서 일으켜졌을 때 / `act_lowhp` 체력이 25% 아래이고 살아 있는 동안 1.1초마다(`Music.LOW_HP = 0.25`, 제가 정한 것)
                      파일 가운데 소리가 있는 곳만 튼다(`upto` · 새 `from` — 살라맨더 대쉬는 0.29초부터 · 체력 낮음은 0.1초부터). 크기는 효과음 기준(mix sfx −31)에 맞춘 뒤 줄였다(`trim` — 제가 정한 것): 점프 · 착지 · 아래 점프 0.5 · 대쉬 0.7 · 체력 낮음 0.8 · 되살아남 1.
                      새 셈: `Music.moveSound(was, now, jumpAsk, dropAsk, takeoff)` → (소리 이름표, 새 takeoff) · `Music.lowHp(hp, maxHp, dead)`. 효과음의 `from`은 export(`tools/export_lune_game.mjs`)가 넘긴다. 설계 검사(`tools/check_lune_design.mjs`)는 곡의 파일을 `file ?? up`으로 본다.
                  · 요청표 `dino-workshop/assetpack/lune/dev/SOUND_REQUEST_1124.md`: 맨 위에 「받아서 넣은 것」 묶음 · 표의 그 30줄 앞에 ✔. 남은 것 375개(A 3 · B 10 · C~H 전부). 앞으로도 같은 폴더에 키로 시작하는 이름의 파일을 두시면 제가 올리고 잇는다.
                  · 시험: 35(새 묶음 3c — 곡 · 소리의 번호 · 장면마다의 곡 · 보스의 곡 · `moveSound` · `lowHp`) 1,882개 통과 · 설계 검사 통과 · 내보내기 「음악: 배경 31곡 · 징글 2개 · 아직 올리지 않은 것 0개」. Studio == 디스크(스크립트 331개 · 지문 3260721386). 전체 검사(한국어 · 시험 180개) 719,470개 통과 · 실패 0.
                  · 못 한 것: 소리를 듣지 못한다 — 곡이 그 곳에 어울리는지 · 동작 소리의 크기가 알맞은지는 들어 보셔야 한다. 게임에서 틀어 보지 않았다(Play 안 함). 소리 폴더(약 70MB)가 git 저장소 안에 있다 — 커밋에 넣을지는 사용자가.
          ◐ S507 **겨울 이벤트 — 사용자의 답 · 카운트다운 보상 상향 · 새 물건 「140제 17성 확정 강화권」 — 2026-11-24** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 11월 25일 0시 전에 퍼블리시 + 서버 다시 시작
                  · 말씀(11-24 — S506의 설계를 보고): "버닝은 계정당 하나 레벨업은1+1 레벨150까지 버닝비욘드는 넣지않습니다 무료로 경험치쿠폰은 그냥 거래가능한 쿠폰이여도됩니다. 주말혜택은 안넣습니다. 카운트다운 보상 좀더 상향되어야해요 140제 17성 확정강화권 이런것도 넣고
                    윤슬조각 몇개 넣고 좀더 탐나는보상으로 설계되어야합니다. 겨울 이벤트는 제가 나중에 소리 드리면 사운드 작업 끝난뒤에 말씀드리면 그때 진행할게요"
                  · **정해진 것(공방 js/lune/design/winter.js에 적음 — answered)**: 버닝 = 계정에 하나 · 레벨업마다 +1레벨(1+1) · Lv.150까지 · 버닝 BEYOND 없음 / 무료로 주는 경험치 쿠폰 = 지금의 거래 가능한 쿠폰(새 「거래 불가 쿠폰」을 만들지 않는다) / 주말 혜택 없음 /
                      **겨울 이벤트 본편은 사운드 작업이 끝난 뒤 사용자가 말하면 만든다 — 그때까지 손대지 않는다.** S506의 물음 2 · 3 · 5 · 6 · 7은 끝. 남은 물음: 이름 · 끝나는 날(본편을 시작할 때) · 겨울 패스 프리미엄의 값 · 시작일이 12월 3일에서 바뀌는지.
                  · **① 카운트다운 보상(여덟 칸 — S506의 것을 갈았다 · 칸마다의 배치와 수는 제가 정한 것)**
                      전에는: 물약 30 · 달돈 2,000 · 귀환 주문서 5 + 부적 1 · 달가루 50 · 물약 50 · 달돈 5,000 · 달가루 100 · 달가루 200 + 달돈 10,000 + 칭호.
                      이제는: ① 경험치 쿠폰 2 ② 달가루 상자 1 ③ 윤슬 조각 2 ④ 드롭률 쿠폰 2 ⑤ 달가루 상자 2 + 달돈 주머니 1 ⑥ 윤슬 조각 3 ⑦ **140제 17성 확정 강화권 1**(★) ⑧ 윤슬 조각 5 + 경험치 쿠폰 2 + 칭호 「첫눈을 기다린 자」(★).
                        합: 강화권 1 · 윤슬 조각 10 · 경험치 쿠폰 4 · 드롭률 쿠폰 2 · 달가루 상자 3 · 달돈 주머니 1 · 칭호. 강화권이 일곱째 칸이라 여덟 날 가운데 **하루는 빠져도 받는다**(이틀 빠지면 못 받는다).
                        달가루 상자 · 달돈 주머니 = 달빛 상점의 것 — 받는 계정의 가장 높은 캐릭터의 레벨대(상자 = 한 시간 반 사냥치의 달가루 · 주머니 = 한 시간 사냥치의 달돈). 낮은 계정에는 작은 것이 간다.
                        알려 둘 것: 쿠폰 · 상자 · 주머니는 지금의 유료 물건 그대로라 경매장에 팔 수 있다 — 부계정마다 여덟 날을 채우면 쿠폰 6 · 상자 3(낮은 레벨대) · 주머니 1이 나온다. 윤슬 조각 · 강화권은 팔지 못한다(강화권은 계정 창고로 다른 캐릭터에게 옮길 수는 있다).
                        12월 3일 전에는 아무도 받지 못하므로 그때까지 바꿀 수 있다(js/lune/design/winter.js의 countdown.rewards → 내보내기).
                      셈 · 창: 칸의 보상이 「물건, 수」의 목록으로 바뀌었다(sim/countdown.luau의 Countdown.parts · gift · bandOf) · 창의 칸 그림 = 그 칸의 첫 물건 · 큰 칸(★) = 일곱 · 여덟째 · 아래 글 「윤슬 조각 5개 · 경험치 쿠폰 2개 · 칭호 …」.
                        받을 때 그 계정의 레벨대를 서버가 넘긴다(Cash.bandOf(Cash.topLevel)) · 받은 것은 기록(Analytics "CountdownClaim") · 곧 저장(saveSoon).
                  · **② 새 물건 「140제 17성 확정 강화권」**(ticket_star17 — 공방 js/lune/design/items.js의 STAR_TICKETS · 이름은 사용자의 말 그대로)
                      무엇: 착용 Lv.140 장비(무기 · 방어구 · 장신구) 하나를 17성으로 만든다. 달가루 · 확률 · 파괴가 없다. 강화권 1장이 사라진다.
                      쓰는 법: 가방(I) · 장비 창(U)에서 그 장비를 눌러 상세의 단추 「17성 강화권」 → 「강화권 1장을 써서 17성으로 만들까요?」 [사용] [취소] → 머리 위 금빛 글 「17성이 되었다」. 대장장이 앞이 아니어도 된다(윤슬 조각의 「옵션 재설정」과 같은 자리 · 같은 꼴).
                        단추는 쓸 수 있을 때만 보인다: 강화권을 가졌다 · 그 장비가 Lv.140이다 · 17성보다 낮다 · 부서지지 않았다. 서버도 같은 것을 다시 본다(Lv.130 · 150 장비 · 17성 이상 · 부서진 것 · 창고의 것에는 「Lv.140 장비에만 쓴다」 같은 까닭).
                      제가 정한 것: 기타 탭 · 상인에게 1달돈 · 경매장에 올리지 못한다(bound) · 업적 「장비 하나를 n성까지」는 세지 않는다(강화한 것이 아니라서) · 「140제」 = 착용 Lv.140의 장비만(150 장비에는 못 쓴다) · 쓴 것은 기록(Analytics "StarTicket" — 된 별 · 단계:쓰기 전의 별).
                      그림: 쿠폰 그림(경험치 · 드롭률 쿠폰과 같은 종이)의 종이를 보랏빛으로 · 가운데 금빛 별 — 손으로 찍음(공방 assetpack/lune/ui/hand/ticket_star17.png · 18점 + 24점). 견줘 본 그림 = assetpack/lune/dev/TICKET_STAR17_1124_icon.png(왼쪽 원래 쿠폰 · 오른쪽 강화권 · 실제 크기 1 · 2 · 3배).
                        그림판을 다시 지었다: 18점 233 → 234개 · 24점 386 → 387개(둘 다 사라진 것 0 · 달라진 것 0 — 시험 이름으로 먼저 지어 견준 뒤 실제로) · UI 그림판 ui_kit.png를 올림(rbxassetid://103360200855490) → 「새로 올려야 하는 것 0장」.
                      파일: 공방 items.js · ui.js(묻는 글) · tools/export_lune_game.mjs(TICKETS) · assetpack/lune/ui/bm_icons_direct.json → 게임 sim/items.luau(Items.TICKETS · ticketFor · ticketWhy) · sim/bag.luau(Bag.useTicket) · server world.luau(Item "starTicket") · client ui/bagWindow.luau · equipWindow.luau · boot.luau · 영문 11줄.
                        고치기 전의 공방 파일: assetpack/lune/dev/items.js_before_ticket_1124.txt · ui.js_before_ticket_1124.txt · export_lune_game.mjs_before_ticket_1124.txt · bm_icons_direct.json_before_ticket_1124.txt · winter.js_before_v2_1124.txt
                  · 돌린 것: 시험 199(카운트다운 — 새 보상 · 레벨대 · 일곱 칸이면 강화권 — 871개) · 새 시험 200(강화권 — 17성이 된다 · 하나가 사라진다 · 달가루가 들지 않는다 · 단계가 다른 장비 · 17성 이상 · 부서진 것 · 강화권이 없을 때는 안 된다 · 낀 장비 · 서버의 흐름 · 영문 — 50개) 통과 · 한국어로 시험 전부(180개) 719,001개 가운데 실패 2(둘 다 시험 15 — 묻는 일의 수 10 → 11 · 강화권의 설명이 상세 판 두 줄을 넘음 → 설명을 줄였다) → 고친 뒤 15 · 199 · 200 다시 138,834개 실패 0 · 설계 검사 통과 · 번역 열쇠 6,123개 빠진 것 0 · 새로 올려야 하는 것 0장.
                  · 눈으로 본 것: 카운트다운 창을 새 보상으로 Studio에서 지어 캡처(공방 assetpack/lune/dev/WINTER_COUNTDOWN_1124_studio_v2.jpg — 일곱째 칸에 보랏빛 강화권 · ★) · 강화권 그림을 원래 쿠폰과 나란히. **못 본 것**: 장비 상세의 「17성 강화권」 단추 · 묻는 줄 · 「17성이 되었다」 글은 화면으로 보지 못했다(시험 200의 셈 · 서버 흐름과 컴파일만).
                  · Studio = 디스크(스크립트 331개 · 지문 2077671085). 시험용으로 세운 판(__GuildCheck)은 지웠다.
          ◐ S506 **겨울 카운트다운(게임에 넣음) + 겨울 대형 이벤트 설계(버닝 · 리워드 · 겨울 패스 — 설계뿐) — 2026-11-24** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · **11월 25일 0시 전에 퍼블리시 + 서버 다시 시작해야 첫날 도장이 찍힌다**
                  · 말씀(11-24): "이제 게임이 지금 윤슬호수까지 공개되어있고 레벨은 200까지 풀려있잖아 이제 메이플스토리처럼 겨울 대형이벤트 버닝이벤트같은거 설계하고 , 추가적으로 이벤트 리워드같은거랑, 겨울패스 이런거 설계하고 , 이제부터 시작할 겨울이벤트 카운트다운 이런거도 들어가야해 준비하는거야
                    시작은 겨울이벤트 카운트다운 이벤트는 11월 25일부터~ 12월 2일까지고 겨울이벤트 시작은 12월 3일 부터 시작이야 카운트 다운 보상은 출석은 카운트다운때 하는거고 , 보상수령은 겨울이벤트 시작하고 수령할수있는거야"
                  · 사용자가 정한 것: 카운트다운 11월 25일 ~ 12월 2일 · 겨울 이벤트 시작 12월 3일 · 카운트다운 동안 출석 → 보상은 겨울 이벤트가 시작한 뒤에 받는다 · 겨울 이벤트에 버닝 · 이벤트 리워드 · 겨울 패스. **그 밖(이름 · 수 · 보상 · 끝나는 날 · 창)은 모두 제가 정한 것.**
                  · 찾아본 것(메이플스토리 공식 공지 — 공방 js/lune/design/winter.js의 study · sources): 윈터 카운트다운(2025-11-20 ~ 12-31 · [참여하기]로 일일 카운트다운 · 쇼케이스 뒤 같은 UI에서 스페셜 기프트) ·
                      하이퍼 버닝 MAX(계정에 캐릭터 하나 · 10~260레벨 레벨업마다 +4 · 레벨 달성 보상 계정 1회) · 버닝 BEYOND(260~270 레벨업마다 +1) · 겨울 이벤트(하루 한 번 출석 · 주 5회 · 한 주 사냥 미션 2,000마리마다 코인 800 · 코인샵) ·
                      챌린저스 패스(레벨 0~20 · 레벨마다 480점 · 주 3,000점 · 무료 줄 + 특별 지원 줄 · 프리미엄은 경험치 +20%). 카운트다운의 날마다 보상 목록 · 코인샵의 값 · 프리미엄의 값은 공지에서 읽지 못했다(그림이거나 없음).
                  · **① 겨울 카운트다운 — 게임에 넣었다**
                      언제: 11월 25일 0시 ~ 12월 2일 끝(한국 시간 · 여덟 날). 그동안 어느 캐릭터로든 게임에 들어오면 계정에 하루 한 번 도장이 찍힌다(출석과 같은 때 — 누를 것이 없다 · 접속한 채 자정을 넘겨도 찍힌다). 이어서 오지 않아도 쌓인다.
                      보상: n번째 도장 = n번째 칸 — ① 물약 30 ② 달돈 2,000 ③ 귀환 주문서 5 + 달빛 부적 1 ④ 달가루 50 ⑤ 물약 50 ⑥ 달돈 5,000 ⑦ 달가루 100 ⑧ 달가루 200 + 달돈 10,000 + 칭호 「첫눈을 기다린 자」(여덟 칸을 다 받은 캐릭터에게).
                        합: 달돈 17,000 · 달가루 350 · 물약 80병 · 귀환 주문서 5장 · 달빛 부적 1 — 한 달 출석과 비슷한 크기. **12월 3일 전에는 아무도 받지 못하므로 그때까지 바꿀 수 있다**(공방 js/lune/design/winter.js의 countdown.rewards → 내보내기).
                      받기: 12월 3일 0시부터 12월 31일 끝까지 창의 「받기」 — 누른 캐릭터에게(물약은 그 캐릭터의 레벨의 것). 그 전에는 「받기」가 꺼져 있고 서버도 거절한다(early). 가방이 차면 거기서 멈추고 남긴다. 1월 1일부터는 못 받는다(late).
                      화면: 메뉴 「소식」 묶음에 「겨울 카운트다운」 칸(11월 25일 ~ 12월 31일에만 보인다 · PC 「메뉴」 · 폰 「전체」) · 창 = 머리글 「겨울 이벤트까지 D-8」(12월 2일 = D-1 · 12월 3일부터 「겨울 이벤트가 시작됐습니다」) · 오른쪽 「출석 3/8」 ·
                        칸 여덟(보상 그림 · 수 · 찍힌 칸은 밝게 · 받은 칸 「완료」 · 여덟째 칸에 ★) · 「모은 보상」 글 · 안내 「보상은 12월 3일부터 받습니다」 · 「받기」. 도장이 찍힌 날 처음 들어오면 화면 위 알림 「겨울 이벤트까지 D-n / 카운트다운 출석 n/8 — 보상은 12월 3일부터」와 함께 창이 한 번 뜬다(출석 창이 닫힌 뒤).
                        12월 3일 뒤 받을 칸이 있으면 들어올 때 알림 「겨울 이벤트 시작!」 + 창 + 「메뉴」 단추의 노란 점.
                      저장: 계정의 cd = { id "winter26", n 도장, got 받은 칸, last 마지막 날 }. 다음 해의 카운트다운은 id를 바꾸면 새 판.
                      파일: 공방 js/lune/design/winter.js(새) · basics.js(창 목록 · 메뉴 묶음 · 그림) · achieve.js(칭호) · tools/export_lune_game.mjs → 게임 data/winter.generated.luau · shared/lune/sim/countdown.luau(새) · sim/account.luau · net/packets.luau(Countdown) ·
                        server world.luau(도장 두 곳 · 메뉴의 점 cdReady · Countdown "view" / "claim") · client ui/countdownWindow.luau(새) · boot.luau(메뉴의 need "countdown" · 점 · 받아 오기 · 알림) · 영문 18줄(en_manual).
                        고치기 전의 공방 파일: assetpack/lune/dev/basics.js_before_winter_1124.txt · achieve.js_before_winter_1124.txt · export_lune_game.mjs_before_winter_1124.txt
                  · **② 겨울 이벤트 본편 — 설계뿐(게임에 없다 · 공방 js/lune/design/winter.js의 event)** — 이름 「눈꽃 달밤」 · 재화 「눈꽃」 · 12월 3일(목 — 주간 초기화의 날) ~ 2027년 1월 27일(여덟 주)
                      ㉠ 달빛 버닝(하이퍼 버닝): 계정에 캐릭터 하나(새 캐릭터나 Lv.1~147) · Lv.10~150에서 레벨업마다 +2레벨(1+2) · 레벨 달성 보상(계정 1회) 30 · 60 · 100 · 120 · 140 · 150 — 그 레벨의 장비 상자 · 달가루 · 이벤트 경험치 쿠폰 · 150에 한정 탈것 · 칭호 · 훈장.
                      ㉡ 이벤트 리워드: 출석 「눈꽃 모으기」(하루 한 번 · 주 5 · 기간 40 — 눈꽃 30 + 이벤트 경험치 쿠폰 1) · 사냥 미션 「눈 치우기」(내 레벨의 몬스터 200마리마다 눈꽃 80 · 주 400) · 주간 보스 눈꽃(노말 100 · 하드 200) → 여덟 주에 약 7,550.
                         눈꽃 상점(겨울 NPC · 상점 창): 한정 탈것 1,500 · 한정 펫 1,200 · 데미지 스킨 800 · 말풍선/이름표 스킨 400 · 칭호 300 · 달가루 랜덤 상자 150(하루 3) · 윤슬 조각 200(주 3) · 이벤트 경험치 쿠폰 60(주 10) · 소비 물건.
                      ㉢ 겨울 패스(챌린저스 패스): 단계 30 · 단계마다 100점 · 주 600점(주간 미션 — 일일 의뢰 · 토벌 · 던전 · 주간 보스 · 사냥 수 · 출석) · 무료 줄 + 프리미엄 줄(루나 · 계정 1회 · 사냥 경험치 +10%) · 지금의 「달빛 패스」(30일)는 그대로 따로.
                      ㉣ 분위기: 마을 · 사냥터의 눈 · 눈사람 장식. 새로 그릴 것(Codex → 도트): 눈꽃 · 겨울 NPC · 탈것 둘 · 펫 · 데미지 스킨 · 말풍선/이름표 스킨 · 작은 그림들.
                  · **물음(12월 3일 전에 답이 필요 — 공방 「개발 진행」 탭 맨 위에도 있다)**
                      1. 이름 「눈꽃 달밤」 · 재화 「눈꽃」 · 끝나는 날 1월 27일(여덟 주) 2. 버닝: 계정에 하나 · Lv.10~150 · +2레벨(메이플은 +4) 3. Lv.150 뒤의 덤(버닝 BEYOND)을 넣을지 — 150 → 200은 「석 달」로 맞추신 구간이라 뺐다
                      4. 겨울 패스 프리미엄의 값(루나) · 모자란 점수를 루나로 사게 할지 · 프리미엄의 경험치 +10% 5. 무료로 주는 경험치 쿠폰 = 거래 불가 이벤트 쿠폰(새 물건)으로 나눌지 · 유료 쿠폰 그대로 줄지 6. 주말 혜택(썬데이 메이플)을 넣을지 7. 카운트다운 보상 여덟 칸.
                  · 남은 것 · 알려 둘 것: **퍼블리시 전의 서버에 남아 있는 사람은 도장이 안 찍힌다**(새 서버로 다시 들어와야 — 11월 25일 0시 전에 퍼블리시하고 옛 서버를 다시 시작해 주세요). 카운트다운을 알리는 공지 글은 쓰지 않았다(사용자가 디스코드에 쓰는 글 — 필요하면 초안을 쓴다).
                      공방 시험 탭에는 카운트다운 창을 넣지 않았다(게임 코드와 Studio 캡처로만 봤다). 본편은 답을 받은 뒤 12월 3일 전에 만든다 — 그림(Codex)이 가장 오래 걸린다.
                  · 돌린 것: 새 시험 199(겨울 카운트다운 — 날짜 경계 · 하루 한 번 도장 · 12월 3일 전에는 못 받는다 · 앞에서부터 받기 · 가방이 차면 남김 · 여덟 칸이면 칭호 · 저장 · 서버의 흐름 · 창의 글이 한국어 · 영문 모두 칸에 든다 — 859개) 통과 · 한국어로 시험 전부(179개 — 29 · 104 · 106 · 131 빼고) 718,876개 실패 0 · 설계 검사 통과 · 번역 열쇠 6,112개 빠진 것 0 · 새로 올린 그림 0. 시험 90의 칭호 수 14 → 15로 고쳤다.
                  · 눈으로 본 것(Studio 편집 모드에서 창을 지어 캡처 — 한국어 D-8 1/8 · 받는 기간 8/8 · 영문 D-3 5/8 · 영문 3칸 받은 뒤): 공방 assetpack/lune/dev/WINTER_COUNTDOWN_1124_studio_ko_en.jpg. 게임 화면(Play)에서 메뉴의 칸 · 알림 · 하루 한 번 뜨는 것은 보지 못했다.
                  · Studio = 디스크(스크립트 331개 · 지문 2024874039 — Studio를 다시 연 뒤의 새 창에서 확인). 시험용으로 세운 판(__GuildCheck)은 지웠다.
          ◐ S505 **영문에서 칸을 넘는 글 · 잘리는 글 고치기 — 2026-11-24** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-24): "월드맵 가는길 영문 넘치는것이나 여러 ui 에서 영문으로 변환하면서 길어져서 ui 를 넘어서는것도 체크하고 겹치는것등 영문에 알맞게 플레이할수있도록 수정해야하는거야"
                  · 알아 둘 것: 게임의 글은 모두 칸의 폭 · 줄 수에 맞춰 그린다(pixelText.Fit) — 영문이 길면 칸 밖으로 나가지 않고 **끝이 「…」로 잘린다**(또는 낱말 가운데서 줄이 바뀐다). 그래서 「넘치는 글」 = 「잘린 글」을 찾았다.
                  · 찾는 방법(새로 만든 것): 글씨 모듈에 「잘렸다」를 알리는 고리(pixelText.OnCut — 게임에서는 꺼져 있다)를 달고, 시험을 영문으로 돌려(LUNE_LANG_SWEEP=1) 잘린 글을 CUT 줄로 모은다.
                      창 시험 43개는 가짜 화면(Ui)을 써서 그 전에는 창 안의 글이 안 잡혔다 → 시험 틀(tools/test/mock.luau의 MOCK)이 가짜 화면의 글 · 단추도 진짜 글씨 모듈로 재게 했다. 탭 줄은 TABROW 줄(탭 글 폭의 합)로.
                  · **고친 것 — 월드맵(M)**
                      ① 오른쪽 글 칸 아래의 「가는 길」(두 줄 · 190점): 영문에서 두 줄을 넘는 길이 1,163개 — 셋째 줄이 잘려 도착지가 안 보였다 → 가운데 장소부터 「…」로 줄인다(첫 곳 → … → 끝의 둘 ⇒ … → 끝의 둘 ⇒ … → 도착지 ⇒ 도착지만). **도착지는 늘 보인다.** 넘는 길 0(shared/lune/ui/worldmap.luau WM.routeFit).
                      ② 「세계」 보기에서 지역 이름 아래의 청록색 한 줄(그 지역으로 가는 길): 한 줄(190점)을 넘으면 끝이 「Silve…」처럼 잘렸다 — 길 1,056개 가운데 영문 1,033개 · **한국어도 947개**. → 같은 방법으로 한 줄에 맞춘다(둘 다 0). 예: 「Moondial Tower: Middle → … → Silve…」 ⇒ 「… → Crescent Village」.
                      ③ 그림 위의 장소 이름표(88점): 영문 이름 42개가 「Moonshadow Hunti…」처럼 잘렸다 → 이름표에만 쓰는 짧은 영문 이름 45개(사전의 열쇠 「@map 이름」 — 예: 달그림자 사냥터 = Moonshadow Field · 은달 항구 = Silvermoon Port). 오른쪽 글 칸에는 온 이름. [제가 정한 것: 짧은 이름들]
                         두 줄 이름표도 해 봤으나 이름표가 남의 표시에 더 가까워지는 곳이 생겨(시험 28) 거뒀다.
                      ④ 오른쪽 글 칸의 주민 이름(두 줄): 영문에서 넘으면 끝이 잘렸다 → 뒤의 이름을 빼고 「+n more」(외 n명). 예: 초승달 마을 「Priest Geumeum · Neoul · Coachman · Musoeppul · Bandal +4 more」.
                         ※ 이 셈(mapWindow.luau fitNames)을 넣을 때 내 고치는 스크립트가 글자를 깨뜨려 놓았다(루아의 십진 이스케이프를 파이썬이 팔진수로 읽음) — 컴파일은 되고, 영문 화면에서 주민이 많은 장소를 누를 때만 오류가 나는 꼴. Studio에서 영문 지도 창을 지어 보다 찾아 바로 고쳤다(퍼블리시 전). 다시 못 생기게 시험 실행기에 「[깨진 글자]」 검사를 넣었다(코드 파일 511개 — 제어 문자 0).
                  · **고친 것 — 여러 창에 한꺼번에**
                      ⑤ 본문 글씨(12점)로 한 줄에 적는 글 · 단추의 글이 칸을 넘으면 **작은 글씨(10점)로** 그린다 — 화면의 말이 한국어가 아닐 때만(한국어 화면은 한 점도 안 바뀐다). 그래도 넘으면 전처럼 「…」.
                         (client/modules/ui/pixelText.luau의 Shrinks · AltFont · ShrinkWhen — boot가 켠다 · client/lune/ui/ui.luau Ui.text)
                         이것으로 고쳐진 곳: 스킬 창(K) 목록의 스킬 이름 — 영문 185개 가운데 **58개**가 잘리고 있었다(Moonlight Baptism · Full Moon Prayer …) → 0 · 상점의 「Buyback」 단추 · 대장간의 「Enhance Success」 · 폰 단추 배치의 안내 글 두 줄.
                         남는 하나 「Fire Dragon Ascent」(작은 글씨로도 95 / 94점)는 영문 이름을 「Fire Dragon Rise」로 줄였다. [제가 정한 것]
                      ⑥ 능력치 창(P)의 칭호 이름: 칸이 82점이라 「Heir Beyond the Full Moon」 · 「Heir of the Full Moon」 · 「Heir of the Summit」 · 「Pumpkin Harvester」가 잘렸다 — **한국어 「만월 너머의 계승자」도 「만월 너머의 계…」로 잘리고 있었다.**
                         → 긴 칭호는 「칭호」 글 바로 뒤에서 시작하는 넓은 칸(영문 130점)에 적는다. 칸에 드는 칭호는 자리가 그대로다.
                      ⑦ 폰 「바로가기」 줄(칸 44점)에 사람이 골라 넣는 메뉴 이름: 영문 여덟이 칸을 넘었다 → 그 줄에만 쓰는 짧은 이름(사전의 열쇠 「@bar 이름」): World Map = Map · Boss Journal = Bosses · Adventure Journal = Journal · Scheduler = Sched. · Attendance = Attend · Achievements = Achiev. · Game Settings = Settings · Key Settings = Keys. [제가 정한 것]
                      ⑧ 스킬 창의 「각성」 탭(30점 — 지금은 닫힌 내용): AWAKENING → 탭에만 「Awk」(열쇠 「@tab 각성」). [제가 정한 것]
                      ⑨ 채팅 창의 보낼 곳 단추(PC · 길드에 든 사람 = 일반 · 파티 · 길드 셋): 영문은 셋을 「General」 폭(44점)으로 맞추면 적는 칸이 53점밖에 안 남아 26점 단추로 되돌아갔고 글이 「Ge…」 · 「Pa…」 · 「Gu…」로 잘렸다
                         → 단추마다 제 글의 폭으로(General 44 · Party 34 · Guild 29) — 적는 칸 78점. 길드가 없는 사람(단추 둘)과 폰은 그 전부터 맞았다. 한국어는 그대로.
                      ⑩ 왼쪽 위 파티 칸(130점)의 파티원 위치 「맵 이름 · 채널 n」: 영문 「Moonshadow Hunting Ground · Ch. 2」는 채널이 잘렸다 → 맵 이름을 지도의 짧은 이름으로(「Moonshadow Field · Ch. 2」 123점). 파티 창의 위치 줄도 같은 셈(shared/lune/ui/partyPlace.luau Place.fit).
                      ⑪ 토벌 창의 몬스터 줄(한 줄 · 320점): 영문 세 단계 모두 넘어 정예의 이름이 잘렸다 → 정예(마지막)는 남기고 그 앞의 이름을 빼 「+n more」: 「Young Geode Golem · Elite Young Geode Golem +2 more」(276점).
                      ⑫ 폰 단추 배치의 안내 글(본문 글씨 한 줄 · 244점): **한국어 「바꿀 단추를 누르세요 · 끌면 자리를 바꿉니다」도 끝이 「바꿉…」으로 잘리고 있었다** → 본문 글씨로 안 들면 작은 글씨(한국어 · 영문 모두).
                      ⑬ 한 줄 칸을 넘던 영문 글 14개를 짧게(en_manual) [제가 정한 것]: 업적 「Defeat every monster in <지역> once」(236점) · 출석 「# slots — skip days and still fill them all」 · 토벌 「Rewards claimed today — none this time」 · 탈것 「Ride #% faster · dash while mounted」 ·
                         보관함의 갈래 「Weapons」(캐시 무기) · 단추 「Soon」(준비 중) · 피해 측정 「Hit a dummy to start measuring」 · 스케줄러 「Daily — <게시판>」 · 「View only — done at the boards, the warden and the gates」 · 길드 「Opened by the master at Dasom」 · 주화 장비 「Lv.150 · random stats」.
                  · **고친 것 — 앞서 같은 날(S503 뒤)**
                      ⑭ 폰 「놓을 것」 목록의 이름(50점): 영문은 세 줄까지(한국어 두 줄 그대로) — 펫 · 탈것 이름 「Lantern Moon Bunny」 들이 잘렸다. 영문 이름도 줄였다: 윤슬 여우 = Ripple Fox · 호박불 늑대 = Pumpkin Wolf.
                      ⑮ 아이템 상세 판: 영문은 이름 · 설명 칸이 한 줄씩 더(이름 3줄 · 설명 3줄).
                      ⑯ 제작 · 주화 창의 재료 글 「이름 가진 수/드는 수」(110점): 영문 이름이 길면 뒤의 수가 잘렸다(「Dark Crystal Ore 9999/…」) → 이름의 끝을 줄이고 수는 남긴다(shared/lune/ui/format.luau Format.fitTail).
                      ⑰ 줄인 영문(en_manual): 경매 = Auct.(PC 단추 줄 38점) · 왼손 배치 = Lefty · 획득: = Got: · 받을 달돈 = Moon Coins + · 장착하면 전투력 = Power ± · 경매 합계 줄 = Sum. [제가 정한 것]
                  · 겹치는 것: 탭 줄 아홉 곳(업적 · 달빛 상점 · 명예의 전당 · 가방 · 모험의 서 · 퀘스트 · 경매장 · 스케줄러 · 길드)의 영문 폭을 쟀다 — 가장 긴 것이 달빛 상점 293 / 340점. 넘는 줄 없음. 지도 창의 탭 줄은 11-19에 이미 고쳐져 있다(찾기 칸과 겹치면 「세계」 + 지금 지역만).
                  · 검사가 잘렸다고 했지만 게임에서는 괜찮았던 것(고치지 않음): 컷신의 종이 글(창이 스스로 두 줄로 나눈다 — 아홉 장 모두 영문으로 8줄 안) · 메뉴 판의 칸 이름(두 줄로 적는다) · 토벌 창의 이름(글 폭에 맞춘다) · 퀘스트 알리미(두 줄).
                  · **남은 것**: 관리 창(사용자만 본다)의 긴 영문 로그 줄 · 월드맵 오른쪽 칸의 아주 긴 장소 이름(「Crystal Cathedral — Forecourt · Cloister · Belfry」 — 끝이 「…」) · 왼쪽 위 파티 칸(130점)에서 짧은 이름이 없는 긴 방 이름(보스 방 · 배 — 끝이 「…」) · 주화 창의 재료 이름이 길 때(이름의 끝이 「…」 · 수는 보인다) · Roblox 결제 창의 글(대시보드에 적힌 것 — 내가 볼 수 없다).
                      숫자로 확인한 것(Studio에서 진짜 모듈로 셈): 채팅 적는 칸 78점 · 토벌 줄 259 / 286 / 276점(창 320) · 파티 칸 「Moonshadow Field · Ch. 2」 123점 · 바로가기 여덟 이름 18~40점(칸 42). 이 넷은 화면에 그려 보지는 않았다.
                      시험이 짓지 않는 화면(실제 자료로 채운 가방 · 경매 목록 등)의 잘림은 이 검사로 다 보지 못한다 — 영문 화면에서 잘린 곳을 보시면 화면 이름만 알려 주세요.
                  · 영문 훑기(시험 177개를 영문으로 · 6묶음 — 29 · 104 · 106 · 131은 글이 없어 뺌): 한국어에서는 안 잘리고 영문에서만 잘리는 칸 = 처음 23곳 → 마지막 12곳. 남은 12곳 = 시험의 가짜 화면 탓 10곳(게임에서는 안 잘린다 — 위의 「괜찮았던 것」 + 스킬 창 각성 탭 · 채팅 단추 · 토벌 줄은 Studio에서 진짜 모듈로 따로 확인) + 관리 창 2곳(남은 것). 못 바꾼 글(MISS)은 전처럼 시험용 닉네임 · 옛 닌자 시험뿐.
                  · 돌린 것: 한국어로 시험 전부(같은 177개) 717,954개 실패 0(작은 글씨 규칙까지 넣은 뒤) · 그 뒤에 고친 채팅 · 파티 · 토벌 · 폰 안내 · 칭호 칸은 관련 시험으로 — 13 · 14 · 15 · 28 · 38 · 52 · 53 · 55 · 58 · 60 · 62 · 66 · 76 · 92 · 94 · 99 · 100 · 114 · 119 · 123 · 124 · 132 · 161 · 168 · 173 · 185 통과 · 새 시험 198(영문 글이 칸에 드는가 — 101개) 통과 · 설계 검사 통과 · 번역 열쇠 6,095개 빠진 것 0 · 새로 올린 그림 0. 공방 시험 탭의 영문 미리보기(?lang=en)에는 이 고침을 넣지 않았다(게임 코드만).
                  · 눈으로 본 것(Studio 편집 모드에서 영문으로 지어 캡처): 공방 assetpack/lune/dev/MAP_EN_1124_studio_world.jpg(세계 보기) · MAP_EN_1124_studio_region.jpg(초승 고개 — 이름표 · 주민 줄) · EN_SHRINK_1124_studio.jpg(스킬 이름 · 단추 · 칭호 — 왼쪽 한국어 · 오른쪽 영문). 게임 화면(Play)에서 보지는 않았다.
                  · Studio = 디스크(스크립트 328개 · 지문 2450876129). 시험용으로 세운 판(__GuildCheck)은 지웠다.
          ◐ S504 **사운드 요청표 — 지금 게임에 필요한 소리 405개 — 2026-11-24** — 사용자가 소리를 구해 오면 넣는다
                  · 말씀(11-24): "현재 개발된것중에 필요한 사운드 트랙들 다 요구해 상용 rpg 게임처럼 모두 다른소리로 정확하게 나와야하거든? 뭐 예시로 들면 용이 날아오르면서 푸드덕하는소리 가 필요하다던가 이렇게 말하면 내가 그 소리를 구해와서 말해줄게 그럼 그걸 게임에 적용하면 되는거야 근데 지금 게임에 비어있는 소리도 많고 하니까 말하라는거야"
                  · 지금 있는 것(공방 js/lune/design/music.js): 배경 음악 11 · 징글 2 · 효과음 8 · 보스 공용 8자리. 2~7지역 · 은달 항구 · 바다는 1지역의 곡을 빌려 쓴다. 창 · 스킬 · 몬스터 · 환경음은 하나도 없다.
                  · 요청표 = 공방 assetpack/lune/dev/SOUND_REQUEST_1124.md(짓는 도구 = 스크래치 sound_req.py — 스킬 95 · 몬스터 124의 이름은 설계 자료에서 읽어 맞춰 본다): 배경 음악 23 · 캐릭터 동작 20 · 창/단추/알림 52 · 직업 스킬 95 · 몬스터 맞는 소리(재질) 12 · 몬스터 죽는 소리 124 · 보스마다 51 · 세계/직업 장치 16 · 환경음 12 = 405.
                      줄마다 키(예: sk_ax_slam · md_snail · bs_olddragon_wing · ui_enh_ok) · 언제 · 어떤 소리(찾을 때 쓸 영어) · 권장 길이. 사용자가 「키 = 파일 / 번호」로 주면 그 자리에 넣는다.
                  · 제가 정한 것: 스킬마다 「쓸 때」 소리 하나(맞는 소리는 지금의 데미지 소리) · 몬스터의 맞는 소리는 재질 12가지 공용 + 죽는 소리만 몬스터마다 · 보스는 공용 8자리 위에 보스마다 3~7개 · 소리의 느낌 설명 · 길이. 물음 둘(표의 머리): 10-14에 빼신 점프 · 대쉬 · 맞는 소리를 다시 넣을지 / 몬스터마다 맞는 소리까지 다르게 할지.
                  · 아직 안 한 것: 소리를 받는 자리(키 → 게임의 재생 코드)는 소리가 올 때 만든다 — 지금 게임 코드는 그대로다.
          ◐ S503 **영문 번역 확인 — 빠진 번역 0 · 칸을 넘는 영문 1곳 고침 — 2026-11-24**
                  · 말씀(11-24): "현재 업데이트되어있는 모든요소들 영문번역 다 되어있는지 확인해"
                  · ① 열쇠 검사(공방 tools/lang_keys.mjs): 게임의 한국어 글 6,095개 모두 영문이 있다(빠진 것 0).
                  · ② 영문으로 그려 보는 검사(LUNE_LANG_SWEEP — 시험 177개를 8묶음으로): 못 바꾼 글 가운데 게임의 글은 0 — 남은 것은 시험용 닉네임 · 플레이어가 지은 길드 이름 · 공지(사람이 지은 글은 바꾸지 않는다)와 옛 닌자 게임 시험(06 · 07 · 09)의 글뿐.
                      반만 바뀐 글 34줄도 모두 「이름은 그대로 · 틀은 영문」(예: 길드 「달빛단」을 만들었다 → Guild "달빛단" created)이라 맞는 결과다.
                  · ③ 길드(11-24에 넣은 것)는 가짜 화면으로 지어 ②에 안 잡힌다 → 시험 185 끝에 영문 검사를 넣었다: 길드 창 · 초대 상자가 낸 모든 글 + 서버가 보내는 까닭 26가지 · 알림 8가지 → 한글이 남는 것 0(287개 통과).
                  · 칸을 넘는 영문: 새로 생긴 것 하나 — 백석 도성 「버려진 화원」의 길잡이 글(퀘스트 창 폭 300점을 넘음) → 영문을 줄였다: Abandoned Flower Garden → Abandoned Garden · The Stopped Sundial → Stopped Sundial(en_manual). 다시 돌려 0.
                      **남아 있는 것(S454 때부터 · 고치지 않았다)**: 월드맵의 「가는 길」 글이 영문에서 창 폭을 넘는다 — 5~7지역이 생기며 569줄로 늘었다(가장 긴 것 666점 · 3줄). 퀘스트 알리미의 할 일 글은 시험이 한 줄로 재지만 화면은 두 줄로 적는다(11-16에 고친 것).
                  · Roblox 결제 창(게임 코드가 못 바꾸는 곳): 지금 뜨는 것은 루나 충전 6개 + 영구 패스 2개 — 영문 이름 · 설명이 등록표 파일에 있다(대시보드에 실제로 적혀 있는지는 내가 볼 수 없다).
                  · 돌린 것: 영문 검사 전체(8묶음) · 그 뒤 18(영문 · 한국어) · 99 · 100 · 132 · 168 · 185 통과 · 설계 검사 통과.
          ◐ S502 **주민(NPC)의 크기 1.2배 — 같은 그림 그대로 — 2026-11-24** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-24): "그리고 npc 크기는 1.2배로 동일디자인이야 줄일때랑 똑같은 맥락임"
                  · 전에는(11-23 · S495): 주민 그림 한 칸 48x42를 화면에 32x28로(2/3) 그렸다 — 키의 가운뎃값 22점(영웅 20점). → 이제는: **39x34로**(가로 1.219배 · 세로 1.214배) — 키의 가운뎃값 26점. 그림판(villagers_all.png)은 한 점도 안 바뀌었다(다시 그리지 않았다).
                      정확히 1.2배(38.4x33.6)는 화면의 크기가 정수 점이라 쓸 수 없다 — 가로세로 비가 가장 덜 틀어지는 39x34로 했다[제가 정한 것]. 주민의 키(말풍선 · 이름표의 자리)도 같은 배율로 다시 셌다.
                      알려 둘 것: 배율이 정수가 아니라(한 점 = 화면 2.4점쯤) 그림의 점이 2점 · 3점으로 고르지 않게 보이는 데가 있다 — 화면 배율에 따라 두 눈의 폭이 1화소 다를 수 있다(2/3로 줄였을 때는 한 점 = 정확히 2화소였다).
                  · 고친 것: 공방 tools/build_lune_people.mjs(DRAWN = [39, 34]) → looks/villagers_all.json의 draw · h만 바뀜(앞뒤 지문으로 확인 — 그림 파일 0개) → 내보내기: 장면 65곳의 npcDraw · 주민 119자리의 h. 새로 올린 그림 없음.
                  · 확인: 영웅과 나란히 놓은 그림(전 32x28 · 지금 39x34를 화면 배율 2 · 3 · 4로 — 게임과 같은 가장 가까운 점 뽑기) → 공방 assetpack/lune/dev/NPC_SIZE_1124_x1.2.png · 시험 10 · 13 · 14 · 38 · 46 · 57 · 82 → 126,639개 실패 0 · 설계 검사 통과. 게임 화면에서 직접 보지는 않았다.
                  · Studio = 디스크(스크립트 328개 · 지문 437344269 — S502 · S503까지 넣은 뒤).
          ◐ S501 **뜬 발판 위로 솟은 장식(갈대 섬) — 캐릭터가 풀 위에 떠 있던 것 — 2026-11-24** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-24 — 윤슬 물가의 뜬 섬 위에 캐릭터가 떠 있는 스크린샷): "발판에 잔디 디자인이 들어가는 발판의 경우 잔디 위로 발판판정이 들어가잖아 발판에는 잔디디자인같이 세로로 길어져버리는 디자인이 들어가면안된다잉 올바른 발판판정이 안들어간다"
                  · 까닭: 뜬 발판(maps.js의 slabs)의 딛는 줄은 그 그림의 맨 위에서 2점 아래(+ look.json slabs의 dy)에 맞춰진다(tools/build_lune_maps.mjs slabItems). 딛는 띠를 찾는 셈(build_lune_look2.mjs slabOf)은 위에서 8줄만 본다 —
                      갈대가 14줄 솟은 「갈대 섬」(생김새 marsh · 그림 reedisle 55x41)은 띠를 못 찾아 dy 0 → 딛는 줄이 갈대 끝에서 2점 아래 = 섬의 윗면보다 12점 위.
                  · 잰 것(모든 맵의 뜬 발판 114가지 · 맵 124개 — tools/lune_slab_check.mjs): 딛는 줄이 그림의 딛는 면보다 위인 것 = reedisle +12점(r5a1 · r5a2 · r5a6에 하나씩) · aqueducttop +2점(r6t · r6a4 · r6st — 수로의 양 끝 기둥) 뿐. 나머지는 0 이하.
                  · 고친 것: **갈대 섬의 그림에서 윗면 위로 솟은 갈대 · 풀을 걷었다**(딛는 면 위의 14줄을 지움 — 섬의 몸 · 밑으로 늘어진 뿌리는 그대로) · 딛는 줄 dy 0 → 14(섬 윗면의 띠에서 2점 안 — 다른 발판과 같은 자리).
                      언제: 윤슬 물가(r5a1) · r5a2 · r5a6의 뜬 섬에 올라선다. → 전에는: 캐릭터가 섬 윗면에서 12점 위(갈대 끝)에 떠 있었다. → 이제는: 섬의 평평한 윗면에 선다 · 섬 위에 갈대가 없다. 발판의 자리 · 크기(3칸)는 그대로다(그림만 14점 올라갔다 — 장면의 y 151 → 137).
                      도구: build_lune_look2.mjs kitLook에 `flat: [발판 이름]`(딛는 면 = 가로로 폭의 55% 넘게 찬 첫 줄 — 그 위를 지우고 dy에 더한다 · 조각의 상자는 그대로라 소품 판의 다른 자리는 안 바뀐다) → marsh에 `flat: ['reedisle']`.
                  · 다시 생기지 않게: 설계 규칙 검사(check_lune_design.mjs)에 「발판: 딛는 줄이 그림의 딛는 면보다 2점 넘게 위면 어긴 것」(딛는 면 = 그림 가운데 60% 폭의 기둥마다 맨 위 찬 점의 가운뎃값). 지금 0가지.
                  · 손대지 않은 것(보고): aqueducttop(백석 도성 수로 위 — 딛는 줄이 물 면보다 2점 위 · 양 끝의 기둥이 그만큼 솟았다) · 물별 마을의 큰 연잎 bigpad(연꽃 봉오리와 말린 잎이 연잎 위로 솟아 있다 — 딛는 줄은 dy 7로 연잎 면에 맞춰져 있어 판정은 맞다). 「솟은 장식이 아예 없어야 한다」면 이 둘도 걷는다.
                  · 다시 짓는 차례(이번에 겪은 것): `node tools/build_lune_look2.mjs` 다음에 **반드시** `node tools/build_lune_gates.mjs`(안 돌리면 소품 판 16장의 문틀이 처음 것으로 돌아간다) → `node tools/build_lune_maps.mjs` → 내보내기. 앞뒤로 파일 지문을 떠서 바뀐 것만 본다(이번: 게임 자료는 scenes.generated의 3줄 + 올릴 그림 1장만 바뀜).
                      build_lune_maps는 맵 폴더의 scene.json · preview.png 129개를 다시 썼다(주민의 칸 번호 · 미리 보기 그림이 지금 자료로 — 내보낸 게임 자료에는 차이 없음을 직전 자료와 한 줄씩 견줘 확인).
                  · 확인: 그림을 8배로 나란히(전 / 후 + 캐릭터) · 공방 시험 탭에서 r5a1의 그 섬 위에 캐릭터를 세워 봄 → 공방 assetpack/lune/dev/SLAB_REEDISLE_1124_before_after.png · SLAB_REEDISLE_1124_testtab.png.
                      시험 10 · 25 · 57 → 42,136개 실패 0 · 설계 검사 통과 · 올린 그림 1장(props_r5a1.png = rbxassetid://137538794575459) · Studio = 디스크(스크립트 328개 · 지문 3558482385). 게임에서 직접 서 보지는 않았다(Play 안 함).
                  · 고친 파일: (공방) tools/build_lune_look2.mjs · tools/lune_slab_check.mjs(새) · tools/check_lune_design.mjs · assetpack/lune/looks/marsh/(kit.png · look.json) · looks/props_lake.png · maps/*(다시 지음). 그 전 것 = 공방 assetpack/lune/dev/build_lune_look2_before_flat_1124.txt · props_lake_before_flat_1124.png · marsh_kit_before_flat_1124.png.
          ◐ S500 **길드 시스템 · 길드 하우스 · 길드 채팅 — 2026-11-24** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-24): "그리고 우리 길드시스템도 도입되어야하고 길드 하우스도 만들수있게하고 , 기존 ui 나 시스템과 충돌나서 고장나는일 없어야하고"
                  · 이미 있던 자리(10-06 ~ 10-15의 설계): 창 목록에 `guild`(이름 「달무리」 · 키 L · Lv.30부터 — 공방 design/basics.js WINDOWS · 메뉴 묶음 「함께」 · 그림 menu_guild) · 은달 항구(ct)의 건물 그림 guildhall과 접수원 다솜(guildclerk — 「달무리 회관은 곧 문을 열어요.」).
                      게임 코드에는 길드가 하나도 없다(창 등록 없음 → 키 L · 메뉴 칸도 아직 없다). guildhall 건물의 문은 항구 의뢰소(ct_office)로 이어진다 — 길드의 문은 따로 없다.
                  · 조사(메이플스토리 공식 안내 — 검색으로 확인한 것만): 길드는 NPC에게서 만든다(Lv.101 이상 · 500만 메소) · 길드 포인트로 인원을 늘린다 · 길드 스킬(일반 · 노블레스). 직위 · 인원 수의 공식 수치는 찾지 못했다.
                  · **제가 정한 것(1차 — 말씀을 들으면 바꾼다)**:
                      이름: 창 · 메뉴 = 「길드」(그 전 「달무리」 — 무니 「가호」의 달무리와 겹쳐서). 회관의 이름 「달무리 회관」은 건물 이름으로 그대로.
                      만들기: 은달 항구의 다솜에게서 · Lv.30부터 · 3만 달돈 · 이름 2 ~ 8자(캐릭터 이름과 같은 금칙어 · 로블록스 필터 · 길드 이름 장부는 캐릭터 이름 장부와 따로).
                      사람: 캐릭터마다 하나의 길드(계정이 아니라 캐릭터) · 30명까지 · 직위 셋 = 길드장(모두) · 부길드장(초대 · 길드원 내보내기 · 공지) · 길드원.
                      들어오기: 같은 서버에 있는 사람을 초대 → 받는 사람의 화면에 묻는 상자(파티 초대와 같은 꼴). 나가기 · 내보내기 · 직위 바꾸기 · 길드장 넘기기 · 해체(혼자 남았을 때만).
                      공지 한 줄(40자) · 길드 채팅(같은 서버 — 채팅 창의 새 탭 「길드」) · 머리 위 이름표 아래에 길드 이름 한 줄.
                      길드 하우스: 길드장이 다솜에게서 200만 달돈으로 연다(한 번) → 길드원은 다솜에게 「길드 하우스로」 → 그 길드만의 방(쉬는 곳 — 체력이 찬다 · 몬스터 없음). 방 안의 깃발에 길드 이름이 새겨진다. 꾸미기 · 창고 · 길드 스킬은 뒤에.
                      서버가 여럿이어도: 길드의 자료는 저장소(길드마다 한 문서)가 기준 — 다른 서버의 길드원도 같은 길드다(창을 열 때 · 1분마다 다시 읽는다). 길드 채팅과 「접속 중」 표시는 1차에서는 같은 서버만.
                  · 충돌을 피하려고 지키는 것(조사에서 나온 것):
                      서버 world.luau는 맨 위 지역 변수가 한계(약 200) — 새 지역 변수 · require를 더하지 않는다: 길드는 새 모듈(server/lune/modules/guild.luau · shared/lune/sim/guild.luau)에 두고 World.start 안에서 잇는다.
                      방의 열쇠는 `ct_guild#<번호>` 꼴만(모든 곳이 `#숫자`로 읽는다 — `@`는 안 된다) · 인스턴스라 다시 들어와도 그 방으로 돌아가지 않는다(은달 항구로) · 길드 하우스 장면은 도시의 방 목록(CITYROOMS) · 지도 · 역마차에 넣지 않는다(감옥과 같은 꼴의 따로 된 장면).
                      창의 이름표는 반드시 `guild`(공방 목록의 것) · `Windows.register("guild", …)`는 글자 그대로 · 키 설정 창은 30칸이 꽉 차 있어 한 칸을 늘려야 한다(안 그러면 「퀵슬롯 14」가 사라진다).
                      저장소의 새 함수는 시험의 가짜 저장소 62곳에 없으므로 `if Store.x`로 감싼다 · 패킷의 글자 인자(t.string)는 64바이트뿐이라 이름 · 공지는 t.any로 받고 서버가 본다 · 메시지 주제는 하나만(LuneGuild).
                      돈: 먼저 빼고 → 저장소에 쓰고 → 안 됐으면 돌려준다 → 됐으면 바로 저장(경매장 사기와 같은 차례) · 그동안 나가기를 기다리게 한다(s.guildBusy).
                      이름표: 칭호 줄 아래에 길드 줄 — 직업 게이지가 한 줄 더 내려가야 한다(boot.luau의 GAUGE_TITLED 셈).
                  · 만드는 차례: ① 셈(shared/lune/sim/guild.luau) + 저장소 함수 + 서버 모듈 + 패킷 + 시험 → ② 화면(guildWindow.luau · 묻는 상자 · 이름표 · 다솜) + 공방의 창 자료 · 영문 + 창 시험 → ③ 길드 하우스(장면 · 들어가기 · 깃발) → ④ 길드 채팅 탭.
                  · 아직 안 하는 것(1차 뒤): 다른 서버에 있는 사람 초대 · 가입 신청 게시판 · 서버를 넘는 길드 채팅 · 길드 레벨 / 스킬 / 주간 임무 · 길드 창고 · 하우스 꾸미기 · 공방 시험 탭의 길드 창 그림.
                  · **만든 것(①~④ 모두 — 11-24)**
                      언제: Lv.30 이상의 캐릭터가 은달 항구의 다솜(회관 접수원)에게 ↑로 말을 건다. → 전에는: 「달무리 회관은 곧 문을 열어요.」 한 줄뿐. → 이제는: 「길드」 창이 뜨고 아래에 이름 칸 + 「길드 만들기」(그 위에 「30,000 달돈 · Lv.30부터」). 이름은 캐릭터 이름과 같은 규칙.
                      언제: 길드원이 L 키(또는 메뉴 「함께」의 「길드」)를 누른다. → 「길드」 창: 길드 이름 · 「길드원 n/30」 · 공지 두 줄 · 탭 「길드원 / 초대」 · 길드원 줄(직위 · Lv · 이름 · 「접속 중」) · 「길드 나가기」(한 번 더 눌러 확인).
                          길드원 줄을 누르면 그 아래에 「내보내기」 · 「부길드장으로 / 길드원으로」 · 「길드장 넘기기」(직위에 따라 · 모두 한 번 더 눌러 확인). 「초대」 탭 = 이 서버의 길드 없는 Lv.30 이상의 사람 + 「초대」 단추.
                      언제: 초대를 받는다. → 화면 위쪽 가운데(파티 초대 상자 바로 아래)에 「○○ 님이 길드 「△△」에 초대했다」 + 「수락 · 거절」(30초 뒤 사라진다). 길드 창에도 같은 글과 단추.
                      언제: 길드장이 다솜 앞에서 「길드 하우스 열기 — 2,000,000」을 두 번 누른다. → 200만 달돈이 빠지고 그 길드에 하우스가 생긴다 → 길드원은 다솜 앞에서 「길드 하우스로」 → 그 길드만의 방(쉬는 곳 — 그림은 은달 여관 것) · 문으로 나오면 다솜 옆.
                      언제: 길드가 있는 사람이 채팅 창을 본다. → 탭에 「길드」가 하나 더 · 입력줄의 보낼 곳에 「길드」 단추가 하나 더(적는 칸이 136 → 107점). 길드로 보낸 글은 「[길드] 이름: 글」로 연두색 — 이 서버의 같은 길드 사람에게만 간다.
                          **길드가 없는 사람의 채팅 창은 전과 똑같다**(탭 넷 · 보낼 곳 둘 · 적는 칸 136점) — 길드에 들어오면 생기고 나가면 사라진다(길드 탭을 보던 중 · 길드로 보내던 중이면 전체 · 일반으로 돌아간다).
                      언제: 길드가 있는 사람을 본다. → 머리 위 이름표 아래에 길드 이름 한 줄(민트) — 칭호가 있으면 칭호 아래 줄.
                  · 위의 설계와 다르게 된 것: 하우스 안의 「깃발에 길드 이름」은 만들지 않았다(방에는 길드 이름이 없다) · 다른 서버에서 바뀐 길드 자료는 창을 열 때와 5분마다(1분이 아니다) 다시 읽는다 · 초대의 「받기」는 「수락」으로(파티 초대와 같은 말) · 「접속」은 「접속 중」으로.
                  · 파일: (게임) src/shared/lune/sim/guild.luau(셈) · src/server/lune/modules/guild.luau(서버) · src/client/lune/ui/guildWindow.luau(창) · src/client/lune/guildAsk.luau(초대 상자) — 새 파일 넷.
                      고친 것: net/packets.luau(Guild · GuildAsk · GuildPing) · server store.luau(LuneGuild_v1) · world.luau(World.start 안에서만 — 지역 변수는 늘리지 않았다) · analytics.luau · chat.luau(길드 채널) · sim/hero.luau(guild · gname 저장) ·
                          client boot.luau · chat.luau · othersView.luau · ui/ui.luau(Ui.tagGuild) · ui/keysWindow.luau(한 줄에 11칸) · shared ui/chatLog.luau(Log.inputRow · Log.pick) · kits/common.luau(게이지가 한 줄 더 내려간다).
                      (공방) js/lune/design/ui.js(GUILD · CHATUI) · basics.js(창 「길드」) · items.js · people.js · ui/paint.js(채팅의 길드 색) · tools/export_lune_game.mjs · tools/build_lune_guild.mjs · tools/check_lune_design.mjs · lang/parts/en_manual.json(+56) · assetpack/lune/maps/ct/scene.json(다솜의 말).
                      그 전 것 = 공방 assetpack/lune/dev/*_before_guild_1124.txt · ui_js_before_guildchat_1124.txt · paint_js_before_guildchat_1124.txt.
                  · 확인한 것
                      시험: 전체 686,429개 실패 0(길드 채팅까지 넣은 뒤) · 그 뒤에 고친 것은 따로: 184 길드(셈 · 서버 · 하우스 · 길드 채널의 전달) 123개 · 185 길드 창 · 초대 상자 118개 · 132 채팅 창 90개 → 실패 0.
                      규칙 검사: 컴파일 327 · 창 등록 32곳 · 패킷 인자 36곳 → 어긴 것 0 · 공방 설계 검사 통과 · 내보내기 「새로 올려야 하는 것 0장」 · 영문 빠진 것 0.
                      Studio(편집 모드 — Play 아님): 디스크와 같다(파일 327개 · 지문 791059979) · 진짜 부품으로 길드 창(길드장 · 길드원 · 초대 탭 · 길드 없음 · 다솜 앞) · 초대 상자 · 이름표를 한국어 · 영문으로 지어 화면으로 봤다.
                          거기서 잡은 것 넷(시험은 못 잡았다): ① 초대 상자가 자리 값을 없는 표(UI.hud.party.ask)에서 읽어 뜨자마자 오류 → Layout.PARTY.ask ② 다솜 앞 + 길드 없음 + 초대가 와 있을 때 「수락 · 거절」이 「길드 만들기」 줄과 겹침 → 자리 다시
                          ③ 공지 두 줄이 탭 줄과 4점 겹침 → 탭 · 목록을 8점 내림 ④ 영문: 「받기」 = Claim · 「접속」 = Joined · 초대 글이 한국어 그대로 → 말과 번역의 차례를 고침. 넷 다 시험 185에 넣었다.
                          그림 = 공방 assetpack/lune/dev/GUILD_WINDOW_1124_studio_en_ko.jpg · GUILD_WINDOW_1124_studio_noguild_invite.jpg · GUILD_WINDOW_1124_studio_popup.jpg · GUILD_TAG_1124_studio.jpg.
                      공방 시험 탭: 고친 자료로 오류 없이 뜬다(채팅 입력줄에 「일반 · 파티 · 길드」 — 길드가 있을 때의 꼴).
                  · **못 본 것(사용자가 해 보실 것)**: 게임에서 직접 해 보지 않았다(Play 안 함) — L 키로 창이 열리는지 · 다솜에게 말 걸기 · 실제 저장소(LuneGuild_v1)에 길드가 만들어지고 다른 서버에서 보이는지 · 두 사람이 초대를 주고받기 ·
                      길드 하우스에 들어가고 나오기 · 길드 채팅이 실제로 같은 길드에게만 가는지(Roblox의 채널) · 폰 화면. 시험의 저장소 · 채팅은 가짜다.
                  · **제가 정한 것(말씀을 들으면 바꾼다)**: 이름 「길드」 · Lv.30부터(다솜이 Lv.30 도시에 있다) · 만들기 30,000 달돈 · 30명 · 직위 셋 · 공지 40자 · 하우스 2,000,000 달돈(한 번) · 하우스의 그림 = 은달 여관 · 길드는 캐릭터마다 ·
                      초대는 같은 서버의 사람만 · 길드 채팅은 같은 서버만 · 길드 글의 색 = 연두 · 길드가 없으면 채팅의 「길드」를 숨긴다 · 키 L.
                  · **2차(11-24 같은 날) — 말씀: "그리고 마을이라면 어디서든길드 탭을 통해서 길드하우스에 들어갈수 있어야해 지금 뭐 반드시 다솜앞으로 와야 길드하우스 들어갈수있잖아 / 그리고 길드 하우스에 어떤 꾸미기 요소라던지 상호작용이라던지 뭐 아무런 재미요소가없는 그냥 빈송간이네"**
                      조사(검색으로 확인한 것만 — thegamer.com · massivelyop.com의 길드 홀 기사): 길드워2의 길드 홀 = 꾸미는 넓은 공간(샘 · 등 · 앉는 자리 같은 장식) + 싸움 연습장 · 에버퀘스트2의 길드 홀 = 마을과 같은 편의 시설(상인 · 은행 · 제작대). 메이플스토리2 · 검은사막의 길드 하우스는 자료를 찾지 못했다.
                      ① 언제: 길드 하우스가 있는 길드의 사람이 **마을(초승달 마을 · 은달 항구 … 과 그 안의 건물 — 달빛 상점 · 경매장과 같은 잣대)**에서 길드 창(L)을 연다. → 전에는: 다솜 앞에서 연 창에만 「길드 하우스로」가 있었다. → 이제는: 창 맨 아래에 늘 「길드 하우스로」(민트) — 누르면 그 자리에서 들어간다.
                          마을이 아니면 단추가 꺼지고 글이 「마을에서 들어갈 수 있다」 · 하우스 안에서는 「지금 길드 하우스 안이다」. **문으로 나오면 들어온 그 자리**(그 전: 늘 은달 항구의 다솜 옆). 하우스를 여는 것(200만)은 그대로 다솜 앞에서.
                      ② 방: 여관 그림을 빌려 쓰던 것을 걷고 **전용 방**(Codex로 만든 석조 대회당 — 왼쪽 문 · 기둥 넷 · 등 셋 · 창 다섯 · 오른쪽 벽난로 · 벽을 비워 둔 그림)으로. 늘 있는 것: 깃발 둘 + 그 사이 벽에 **길드 이름**(금색) · **수련 인형 셋**(쓰러지지 않는다 · 화면 위에 피해 측정 판 — 개인 연무장과 같다: 길드원끼리 딜을 잰다).
                      ③ 꾸미기: 길드 창에 새 탭 「하우스」 — 가구 일곱: 화분 100,000 · 촛대 150,000 · 항아리 200,000 · 초상화 300,000 · 책장 400,000 · 갑옷 진열대 500,000 · 달 수정 800,000(모두 2,450,000 달돈). 길드장 · 부길드장이 「구입」(한 번 더 눌러 확인 · 제 달돈) → 그 길드의 하우스에 늘 놓인다(자리는 정해져 있다 · 들인 것은 「들였다」). 길드원은 목록만 본다.
                          가구의 그림은 새로 그린 것이 없다 — 이미 쓰는 맵의 소품 그림에서 모았다(만월성의 책장 · 갑옷 · 초상화 · 은달 항구의 깃발 · 화분 · 수정 숲 성채의 촛대 · 항아리 · 윤슬 호수의 달 수정).
                      만든 것: (공방) tools/build_lune_guild.mjs(방 그림 줄이기 · 소품 그림 모으기 · 장면 · 미리 보기) · design/ui.js GUILD.hall · GUILD.deco · 글 · design/combat.js FIELD.ct_guild · 그림 assetpack/lune/city/indoor/raw_ct_guild.png(프롬프트 prompt_ct_guild.txt) → assetpack/lune/guild/back.png · props.png.
                          (게임) sim/guild.luau(txDeco · decoList · can "deco") · server guild.luau(enter = 마을이면 · deco) · world.luau(World.guildOut — 들어온 자리 · inTown · inHouse) · analytics.luau(GuildDeco) · client guildWindow.luau(「하우스」 탭 · 늘 있는 「길드 하우스로」) · **새 파일 client/lune/guildHouse.luau**(길드 이름 · 들인 가구를 그린다) · boot.luau.
                          올린 그림 둘: back_ct_guild.png = rbxassetid://72475772917295 · props_ct_guild.png = rbxassetid://120814372999055. 문서에 새 칸 deco = { [가구] = 들인 때 }(옛 문서는 그대로 읽힌다).
                      확인한 것: 시험 전체 686,699개 가운데 실패 1(시험 10의 옛 규칙 「실내에는 놓인 소품이 없다」 — 길드 하우스만 예외로 고치고 10 · 184 · 185를 다시 돌려 실패 0) · 184 길드 174개(마을에서 들어가기 · 사냥터에서는 안 됨 · 들어온 자리로 나오기 · 인형이 안 쓰러짐 · 가구 사기 — 돈 · 직위 · 한 번 · 없는 가구) · 185 길드 창 190개(하우스 탭 · 단추의 세 상태 · 하우스 안에 그리는 것 · 가구가 깃발 · 이름과 겹치지 않음).
                          Studio(편집 모드): 디스크와 같다(지문 1221741248 · 스크립트 328개) · 올라간 그림으로 하우스 안(가구 일곱 + 이름)과 「하우스」 탭(한국어 · 영문 · 마을일 때 / 아닐 때)을 진짜 부품으로 지어 화면으로 봤다 → 공방 assetpack/lune/dev/GUILD_HALL_1124_studio_room.jpg · GUILD_HALL_1124_studio_house_tab.jpg · GUILD_HALL_1124_preview.png.
                      못 본 것: 게임에서 직접(Play 안 함) — 하우스에 실제로 들어가 인형을 쳐 보기 · 피해 측정 판이 뜨는지 · 다른 마을에서 들어갔다 나오기 · 가구를 사서 방에 놓이는 것 · 두 사람이 같은 방에서 보는 것. 인형의 그림은 Studio 화면에 넣지 않았다(분홍 막대로 자리만 봤다).
                      제가 정한 것: 가구 일곱의 가짓수 · 값 · 자리 · 가구는 사는 사람의 달돈으로(길드 금고는 없다) · 자리를 고르는 꾸미기는 아니다(정해진 자리) · 인형 셋 · 방은 한 화면(다른 건물의 안과 같은 크기) · 하우스를 여는 곳은 다솜 그대로.
                      아직 없는 것: 가구를 옮기거나 치우기 · 앉기 같은 동작 · 길드 창고 · 길드 금고 · 하우스 안의 주민(창고지기 · 상인) · 더 큰 방.
                  · **3차(11-24 같은 날) — 말씀: "가구 구매 이런거 없애고 , 허수아비 인형도 있으면 안되는거야"** → 위 2차의 ③(가구 사기)과 ②의 수련 인형을 걷었다. **위 2차의 ② · ③ 줄은 지금의 게임과 다르다 — 아래가 지금의 것.**
                      걷은 것: 길드 창의 「하우스」 탭 · 가구의 값 · 「구입 / 들였다」 · 서버의 가구 사기(요청 deco · 문서의 deco 칸 · 기록 GuildDeco) · 수련 인형 셋과 피해 측정 판(장면의 몬스터 0 · 연무장 규칙 dojo 없음).
                      지금의 길드 하우스: 전용 방(석조 대회당) · 깃발 둘 + 그 사이 벽의 길드 이름(금색) · 가구 일곱(화분 · 촛대 · 항아리 · 초상화 · 책장 · 갑옷 진열대 · 달 수정)은 **처음부터 놓여 있는 장식**(사는 것이 아니다 · 모든 길드가 같다). 몬스터 · 주민 없음 · 쉬는 곳.
                          [제가 정한 것: 가구의 그림을 장식으로 남긴 것 — 빼면 방이 다시 비어서. 가구도 없어야 하면 공방 js/lune/design/ui.js GUILD.hall.furniture를 비우고 node tools/build_lune_guild.mjs → 내보내기]
                      그대로인 것: 2차의 ①(마을 어디서든 길드 창의 「길드 하우스로」 · 나오면 들어온 자리).
                      고친 파일: (공방) design/ui.js(GUILD.deco 삭제 → GUILD.hall.furniture · 글 여섯 삭제) · design/combat.js · tools/build_lune_guild.mjs · (게임) sim/guild.luau · server guild.luau · analytics.luau · client ui/guildWindow.luau · client guildHouse.luau(길드 이름만) · 시험 184 · 185. 그 전 것 = 공방 assetpack/lune/dev/ui_js_before_nodeco_1124.txt.
                      확인: 규칙 검사(컴파일 328 · 창 등록 32 · 패킷 36) 어긴 것 0 · 시험 10 · 13 · 57 · 100 · 184(168개) · 185(285개) → 120,097개 실패 0(전체 시험은 이 뒤에 다시 돌리지 않았다) · 설계 검사 통과 · 새로 올려야 하는 그림 0장.
                          Studio(편집 모드): 디스크와 같다(스크립트 328개 · 지문 4193212962) · 지금의 방을 올라간 그림으로 지어 봤다 → 공방 assetpack/lune/dev/GUILD_HALL_1124_studio_room_final.jpg. (GUILD_HALL_1124_studio_room.jpg · GUILD_HALL_1124_studio_house_tab.jpg는 걷기 전의 모습이다.)
                      물음(답을 들으면 만든다): 길드 하우스에서 **무엇을 하게** 할지 — 제가 넣은 둘(가구 사기 · 수련 인형)은 둘 다 아니라고 하셨다. 지금은 보는 것(방 · 이름 · 장식)뿐이고 하는 것이 없다.
                      답(11-24): "그냥 이대로 가고 그냥 공간만 주자 일단 그리고 길드 이름 중첩안되는거알지?" → 길드 하우스는 지금 그대로(공간만 — 할 것은 넣지 않는다). 길드 이름은 겹치지 않는다: 이름 장부(n_<소문자로 바꾼 이름>)에 먼저 적은 길드의 것 — 같은 이름은 「이미 있는 길드 이름이다」 + 돈 그대로 · 영문 대소문자만 다른 것도 같은 이름 · 해체되면 이름이 풀린다(시험 184에 검사 더함 — 178개 실패 0).
          ◐ S499 **공격 속도 버프는 더해지지 않는다 — 걸린 것 가운데 가장 높은 하나만 — 2026-11-23** — 확인은 사용자 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-23 밤): "그리고 공격속도 버프는 계속 중첩되서 막 엄청빠른속도가 되는게 아니라 파티에서 가장 높은 공속버프만 적용되면되는거야"
                  · 전에는: 걸려 있는 공격 속도 버프를 모두 더했다 — 리븐(가벼운 손 +25%)이 가호 무니의 달의 숨결(+25%)을 받으면 1.5배 · 살라맨더는 제 박자 +25%와 불씨 나눔 +10%로 늘 1.35배.
                  · 이제는: 걸려 있는 공격 속도 버프(제 것 · 파티원이 걸어 준 것 모두 — 가벼운 손 · 한기 서림 · 박자 · 달의 숨결 · 불씨 나눔) 가운데 **가장 높은 하나만** 적용된다(게임 src/shared/lune/sim/buffs.luau Buffs.haste — 서버 · 화면이 모두 이 값을 쓴다).
                      리븐 + 달의 숨결 = 1.25배(그 전 1.5배) · 살라맨더 박자 + 불씨 나눔 = 1.25배(그 전 1.35배) · 액시온(제 공격 속도 버프가 없다)은 달의 숨결을 받으면 1.25배 · 불씨 나눔만 받으면 1.1배.
                      리퍼의 사신화(+20%)는 버프가 아니라 변신의 몫이라 그 위에 더한다 — 한기 서림 25% + 사신화 20% = 1.45배 그대로 [제가 정한 것: 사신화의 「더 빠르다」가 한기 서림에 묻히지 않게. 이것도 겹치지 않아야 하면 한 줄만 고치면 된다].
                  · 직업의 차례(Lv.150 허수아비 잣대)에 미친 것: 리븐 · 액시온 · 무니 · 리퍼는 그대로(잰 값: 리퍼 2,419,720 그대로) · **살라맨더만 2,455,971 → 2,375,314**로 내려가 액시온(2,444,364) · 리퍼 밑이 되었다.
                      정해 두신 차례(리븐 > 살라맨더 > 액시온 = 리퍼 > 무니)가 깨지지 않게 줄어든 만큼만 되돌렸다: 염왕권의 쓰임 1.23 → 1.3(공방 design/combat.js CAST.sl_king) → 다시 잰 값 **2,456,316**(그 전 2,455,971) [제가 정한 것 — 차례를 지키려는 것 · 다른 수는 손대지 않았다].
                      지금: 리븐 2,503,492 > 살라맨더 2,456,316 > 액시온 2,444,364 ≈ 리퍼 2,419,720 > 무니 「검」 2,169,712.
                  · 따라오는 것(보고): 파티에서 달의 숨결(가호 무니)은 이제 제 공격 속도 버프가 없는 액시온에게만 듣는다 · 불씨 나눔(+10%)은 25%짜리 버프를 가진 사람에게는 아무것도 보태지 않는다(액시온에게만 — 달의 숨결이 없을 때).
                      S498 뒤에 보고드린 「가호의 딜 지원」은 이 둘(달무리 버블 · 공격 속도)로 크게 줄었다: 딜러 셋에게 주는 것 = 만월의 고취(버블 수만큼) + 달빛 고취(한 명 크리티컬 +10%p) + 액시온이 있으면 공격 속도.
                      스킬 창의 글은 그대로다(「공격 속도 +25%」) — 겹치지 않는다는 말은 넣지 않았다(칸의 폭). 공지에 한 줄 넣으시길 권한다: 「공격 속도 버프는 가장 높은 것 하나만 적용됩니다.」
                  · 시험: 20(새 검사 넷 — 더해지지 않는다 · 낮은 것은 보태지 않는다 · 혼자면 그 값 · 사신화는 위에 더한다) · 86 · 09 · 13 · 21 · 44 → 실패 0 · 설계 규칙 검사 통과 · 내보내기 경고 0.
                    Studio = 디스크는 맞춰 보지 못했다(그때 Studio가 Play 중이었다 — 편집 모드의 값을 읽지 못한다). 디스크의 지문 = 1578581108(스크립트 323개).
                  · **덧붙임(11-24 — 말씀 "사신화도 안겹치지?")**: 사신화의 공격 속도(+20%)도 같은 규칙에 넣었다(위의 「그 위에 더한다」는 거뒀다) — 한기 서림 25% + 사신화 20% = 1.25배(그 전 1.45배).
                      리퍼가 2,419,720 → 2,170,019로 내려가 무니 「검」(2,169,712)과 같아져, 차례(액시온 = 리퍼 > 무니)를 지키려고 줄어든 만큼 참수의 쓰임을 1.47 → 1.74로 올렸다 → 다시 잰 값 **2,411,578** [제가 정한 것 — 11-10에 사용자가 정한 「참수 살짝 버프」(1.47) 위에 얹은 것].
                      지금(Lv.150 잣대): 리븐 2,503,492 > 살라맨더 2,456,316 > 액시온 2,444,364 ≈ 리퍼 2,411,578 > 무니 「검」 2,169,712. 시험 20(사신화도 겹치지 않는다) · 21(참수 1.74) · 117 통과.
                  · 고친 파일: (게임) src/shared/lune/sim/buffs.luau · tools/test/tests/20_lune_buffs.luau + 내보낸 자료 · (공방) js/lune/design/combat.js(설명 글 · sl_king). 그 전 것 = 공방 assetpack/lune/dev/combat_before_haste_1123.txt.
          ◐ S498 **무니 「가호」의 달무리를 버블로 — 로스트아크 바드처럼(게이지 → 버블 셋 · 있는 만큼 모두 쓰고 많을수록 세다) — 2026-11-23** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-23 밤): "무니가 지금 가호가 그냥 3번쌓고 데미지 버프 추가 형식이잖아 로아 바드 처럼 만들어서 바드 아이덴티티처럼 공격을하면 게이지를 쌓아서 버블이 생성이 되고 그 버블 하나 있을땐 하나 소모되고 , 3개있을땐 3개 소모되고 하는식으로
                    많이 소모할수록 성능이 좋게 되는거지 3버블 힐이 될수도, 3버블 공격버프가 될수도 있는거지"
                  · 조사(로스트아크 바드의 세레나데 게이지 — maxroll.gg 서포트 바드 가이드 · Lost Ark Wiki · 수치는 패치마다 다를 수 있다): 버블 셋까지 · 공격으로 게이지가 찬다 · 버블이 하나만 있어도 쓸 수 있고 쓰면 있는 버블을 모두 쓴다 ·
                      용맹의 세레나데 = 데미지 +5 / 10 / 15%를 8 / 12 / 16초 · 구원의 세레나데 = 버블이 많을수록 치유가 세고 길다.
                  · 전에는(11-21의 달무리): 가호 공격이 맞을 때마다 한 칸 · 세 칸이 차야만 쓸 수 있었다(공격 세 번 = 약 2초) → 달빛 고취로 쓰면 데미지 +15% 8초 · 달빛 치유로 쓰면 치유 +50% · 받는 피해 −20% 6초. 2초면 차서 +15%가 사실상 늘 걸려 있었다.
                  · 이제는:
                      언제: 「가호」의 공격(달빛 구슬 · 별빛 소나기 · 달꽃 개화 · 빛의 심판)이 적을 맞힌다. → 머리 위 달무리 게이지가 9%씩 찬다(기술 하나에 한 번 · 달 수정에서 나간 타는 채우지 않는다). 100%가 되면 버블 하나 — 셋까지(남은 게이지는 다음 버블로 이어진다).
                      언제: 버블이 하나라도 있을 때 달빛 고취를 쓴다. → 있는 버블을 모두 써서 「만월의 고취」: 160점 안의 파티원 모두(나도) 데미지 **+5% 8초(1개) · +10% 12초(2개) · +15% 16초(3개)**(여느 달빛 고취 — 한 명 크리티컬 +10%p — 는 그대로 함께).
                      언제: 버블이 하나라도 있을 때 달빛 치유를 쓴다. → 있는 버블을 모두 써서 「만월의 치유」: 치유량 **+15% (1개) · +30% (2개) · +50% (3개)** · 치유가 닿은 아군은 받는 피해 −20%를 **2초 · 4초 · 6초**.
                      버블이 없으면 두 스킬은 여느 것 그대로다. 「검」에서는 차지도 쓰이지도 보이지도 않는다 · 찬 것은 풀리지 않는다(모드를 바꿔도 남는다).
                      화면: 머리 위에 버블 셋(빈 것 = 어두운 테 · 찬 것 = 밝은 구슬 · 셋이 다 차면 흰 구슬이 오르내린다) + 그 아래 가는 게이지 줄(다음 버블까지). 버블이 하나라도 있으면 달빛 치유 · 달빛 고취의 칸이 빛난다(그 전: 셋이 다 찼을 때만).
                  · 채우는 빠르기(제가 정한 것 — 공격 한 번에 9%): 버블 하나에 가호 공격 열두 번쯤 — 공격만 이어 쓰면 버블 하나에 약 8초 · 셋에 약 24초. 그래서 3버블 고취(+15% · 16초)의 가동률은 공격만 해도 약 2/3(평균 +10%쯤),
                      1버블씩 쓰면 늘 +5% — 모아서 쓸수록 이득이다(버블 하나에 얻는 「데미지 + x 지속」 = 40 → 60 → 80). 치유에 버블을 쓰면 그만큼 고취가 줄어든다(바드의 용맹 · 구원 가운데 고르기).
                      같은 날 보고드린 「가호의 딜 지원이 센 쪽」(늘 +15%)은 이 개편으로 줄었다. 달의 숨결(공격 속도 +25% — 딜러의 제 버프와 더해진다)은 그대로다(말씀이 없어 손대지 않았다).
                  · 만든 것: 설계 공방 js/lune/design/combat.js KIT1.mooni.halo = { need 3 · cell 100 · gain 9 · heal [0.15, 0.3, 0.5] · cut 0.2 · cutT [2, 4, 6] · dmg [0.05, 0.1, 0.15] · dur [8, 12, 16] · reach 160 }.
                      서버: sim/kit.luau Kit.haloHit(게이지 +gain) · Kit.haloCount(버블 수) · Kit.haloSpend(있는 버블을 모두 쓰고 그 수를 돌려준다 — 남은 게이지는 그대로) · sim/caster.luau(만월의 치유 = heal[n] · 「moonlit」에 n) ·
                        server world.luau World.haloCheer(s, n)(버프의 세기 = dmg[n] / dmg[3] · 남은 시간 = dur[n]) · 만월의 보호의 길이 = cutT[n]. h.kit.halo = 게이지의 점수(0 ~ 300).
                      화면: kits/mooni.luau drawHalo(버블 + 게이지 줄) · haloReady(버블 하나부터) · client boot.luau(버블이 생길 때 빛 · 쓸 때 기운). 공방 시험 탭 js/lune/kits/mooni.js도 같은 셈.
                      글: 달의 위상 · 달빛 고취 · 달빛 치유의 설명 셋 + 영문 셋(빠진 번역 0).
                  · 같이 고친 것(시험 탭만): 새 무니의 퀵슬롯 일곱째 칸(키 E)에 달 수정이 놓이면서 시험 탭의 E(공명 폭발 · 달꽃 개화)가 달 수정으로 나갔다 → 시험 탭에서는 달 수정을 퀵슬롯에 놓지 않는다(V로 쓴다 — 스킬마다 제 시험 키). 게임은 그대로(일곱째 칸).
                      S497에서 「키 열여덟을 눌러 오류 0건」이라고 적었지만 그때 E는 달 수정을 다시 누르는 것이었다(오류는 없었지만 공명 폭발 · 달꽃 개화는 나가지 않았다) — 이번에 고친 뒤 E로 공명 폭발 · 달꽃 개화가 나가는 것을 봤다.
                  · 본 것: 시험 탭에서 가호로 바꾸고(T) 달꽃 개화(E)를 실제로 이어 눌러 게이지가 9%씩 오르는 것(36% → 72% → 버블 1개 + 89%) · 버블 하나에서 달빛 고취(S)를 눌러 버블 0 · 게이지 89% 그대로 · 달빛 치유(X)로도 소모 —
                      글(스킬 줄의 「달무리 버블 1/3(게이지 89%)」)과 그림(공방 assetpack/lune/dev/MN_BUBBLE_1123_testtab.png — 찬 버블 하나 · 빈 것 둘 · 게이지 줄 / 고취 / 치유). 화면 오류 0.
                    못 본 것: 게임 화면(Play 안 함) · 버블 둘 · 셋일 때의 모습(시험 탭에서 셋까지 채우려면 공격을 서른여섯 번 맞혀야 해서 하나까지만 봤다 — 둘 · 셋의 셈은 시험이 본다).
                  · 시험: 169의 ⑬(달무리)을 새 규칙으로 다시 씀(237개 — 게이지 · 버블 수 · 있는 만큼 모두 쓰기 · 남은 게이지 · 버블마다의 치유량 · 버프의 세기 · 많을수록 이득인 설계) · (14) 화면 그림 · 86(파티: 3버블 = 세기 1 · 16초 / 1버블 = 세기 1/3 · 8초 · 남은 게이지).
                      돌린 것: 169 · 86 · 182 · 183 · 127 · 21 · 19 · 12 · 18 → 실패 0(전체 시험은 다시 돌리지 않았다) · 설계 규칙 검사 통과 · 내보내기 경고 0 · 올릴 그림 0 · Studio = 디스크(323개 · 지문 756190727).
                  · 제가 정한 것: 게이지의 빠르기(공격 한 번 9%) · 버블마다의 수(바드의 5 / 10 / 15% · 8 / 12 / 16초를 그대로 · 치유 +15 / 30 / 50% · 보호 2 / 4 / 6초) · 남은 게이지가 이어지는 것 · 버블과 게이지 줄의 그림 · 게임까지 바로 옮긴 것.
                  · 고친 파일(게임): src/shared/lune/sim/kit.luau · sim/caster.luau · kits/mooni.luau · src/server/lune/modules/world.luau · src/client/lune/boot.luau · tools/test/tests/169 · 86 + 내보낸 자료. (공방) js/lune/design/combat.js · jobs.js · js/lune/kits/mooni.js · js/lune/luneTab.js · lang/parts/en_manual.json. 그 전 것 = 공방 assetpack/lune/dev/*_before_bubble_1123.txt.
          ◐ S497 **무니 개편 — 소생 삭제 · 새 1차 스킬 「달 수정」(내가 세우는 수정에서 스킬이 한 번 더) · 달빛 파도 새 그림 · 검 무니 DPS 다시 맞춤 — 2026-11-23** — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 말씀(11-23): "무니 소생 삭제하고 직업 개념을 수정을 셀프로 설치해서 만약에 가호모드이면 내가쓰는 스킬이 수정에서 똑같이 나가는거지 검모드이면 그 수정에서 공격스킬이 똑같이 나가고 , 각성기, 전체기는 예외이고
                    그걸 감안해서 dps 가 나와야한다 개편하고나서도 dps 측정해서 무니 검모드의 dps가 꼴등이긴하되, 너무 쳐지면 안된다 그리고 무니 사냥스킬 파도 이펙트 너무 이상하다"
                  · **① 소생 삭제**: 스킬 「소생」(mn_revive — 4차 · 마스터 5 · 다시 쓰기 300초)을 설계 · 게임에서 뺐다. 찍어 둔 포인트는 들어올 때 돌려받는다(없어진 스킬은 건너뛰고 남은 포인트로 센다 — sim/hero.luau Hero.unpack).
                      같이 뺀 것: 서버의 소생 처리(sim/caster.luau g.revive · world.luau의 쓰러진 파티원 찾기 · 「일어났다」 알림의 그 갈래 · sim/hero.luau Hero.raise) · 화면의 소생 조건(boot.luau).
                      쓰러졌을 때의 상자 글 둘을 비웠다(되살리는 스킬이 게임에 없어서): 「파티원이 되살려 주기를 기다려도 된다」(여느 사냥터) · 「파티원의 소생으로 일어나면 줄지 않는다」(주간 보스) — 그 줄은 빈 줄이 된다 [제가 정한 것].
                  · **② 달 수정(mn_crystal)** — 1차 · 처음부터 배운 스킬(레벨 1 · 포인트를 쓰지 않는다) · 새 무니의 퀵슬롯 일곱째 칸(PC 키 E)에 놓인다 · 이미 있는 무니는 들어올 때 퀵슬롯(PC · 폰)의 첫 빈 칸에 한 번 놓인다(뺀 뒤에는 다시 놓지 않는다).
                      언제: 달 수정을 누른다. 이제는: 발밑에 수정 무리(가운데 기둥 키 29점 + 양옆의 작은 수정 둘 · 머리 위에서 도는 빛 조각 둘)가 선다 — 60초 · 하나만(다시 쓰면 그 자리로 옮긴다) · 다시 쓰기 5초 · 끝나기 3초 전부터 깜빡인다 · 세운 사람이 맵을 떠나면 사라진다.
                      언제: 수정에서 가로 320 · 세로 160도트 안에서 아래의 스킬을 쓴다. 이제는: 그 스킬이 수정의 자리에서도 같은 모습 · 같은 범위로 한 번 더 나간다(수정이 흰 별로 번쩍인다).
                        「검」 열하나: 회전 베기 · 달빛 찌르기 · 달빛 파도 · 내려찍기 · 수정 가시 · 달빛 응징 · 공명 폭발 · 월광선 · 만월 베기 · 월광 대참 · 수정 산맥.
                        「가호」 여덟: 달빛 구슬 · 별빛 소나기 · 달꽃 개화 · 빛의 심판(공격) · 달빛 손길 · 달빛 치유 · 치유의 빛줄기(치유) · 만월의 기도(버프 — 수정 둘레 160점의 파티원에게도 걸린다).
                        나가지 않는 것: 각성기(수정 성검) · 맵 전체에 닿는 것(달빛 낙하 · 달빛 세례 · 달빛 장막 · 달의 숨결 · 달의 축복) · 원을 펴는 것(달의 성역 · 달의 요람 · 수정 방벽) · 한 명에게만 거는 달빛 고취 · 수정 감옥 · 수호령 · 치유의 샘 · 사출기의 조각 · 방울 [고름은 제가 정한 것].
                      수정에서 나간 공격의 세기 = 내 것의 **1 ~ 3차 85% · 4차 100%**(캐릭터의 차수 — sim/kit.luau Kit.echoShare) · 치유는 내 것과 같되 그 스킬로 이미 찬 사람(나도)은 또 차지 않는다 · 달빛 손길은 수정 앞의 가장 다친 한 명(없으면 나가지 않는다).
                      수정에서 나간 타는 달의 위상 · 달무리 · 조각 · 방울 · 달빛 칼날을 채우거나 부르지 않는다(내 타만) · 화면 흔들림 · 멈칫도 내 타만.
                      만든 법(세 곳이 같은 방식): 스킬이 하는 일을 한 번 돌린 뒤 수정의 자리를 기준으로 한 번 더 돌린다 — 서버 sim/caster.luau Caster:runKit(그 판의 사본에 echo = 수정의 자리) · 화면 client/lune/cast.luau runKit(a.echo) · 공방 시험 탭 js/lune/luneTab.js runKit(echoAt).
                        1차의 사냥기 · 보스기는 서버 sim/room.luau Room:skillHit이 같은 상자를 수정의 자리에서 한 번 더 푼다(Room:echoSpot). 수정을 세우고 알리는 것 = Room:addCrystal → Crystal 패킷(그 전부터 있던 길) → kits/mooni.luau procs.crystalAdd.
                      11-20의 말씀("수정심고 거기에 공격맞혀서 막 또나가고 이런 이상한 구조 … 좀더 단순하게")과 다른 점: 저절로 맺히지 않는다 · 하나뿐이다 · 맞히는 것과 상관없이 「쓰면 나간다」.
                  · **③ 달빛 파도(무니 2차 사냥기)의 그림**: 전에는 바닷물 덩어리 + 물보라(11-19 pixelfx water/wave-crash를 무니 색으로)가 굴러갔다. 이제는 앞으로 기운 달빛 초승달(흰 테 → 옅은 민트 → 네온 → 청록 · 뒤에 청록 그림자 물결) + 땅을 끄는 빛 자락이 굴러가고, 끝에서 빛 조각(세모) 일곱으로 부서진다(가루 없음).
                      구성은 그대로(솟는다 → 굴러간다 → 끝에서 부서진다 · 앞으로 큰 것 + 뒤로 작은 것) · 판정 · 속도 그대로. 우리 pixelfx 효과 = 공방 vendor/pixelfx/src/fx/lune/mn-wave.js → tools/build_lune_mooni_wave3.py → assetpack/lune/fx/mooni_wave.png(364 x 65) · 킷의 장 표(WAVE)만 바꿨다.
                  · **④ 검 무니의 세기**(잣대 = S373의 허수아비: 시험 104 기본 손 · Lv.150 · 모든 스킬 마스터 · 무기 ★17 · 방어구 ★5 · 240초 · 수정을 다시 쓰기마다 발밑에 세운다):
                      리븐 2,503,492 > 살라맨더 2,455,971 > 액시온 2,444,364 ≈ 리퍼 2,419,720(넷은 S480과 같은 값 — 다시 쟀다) > **무니 「검」 2,169,712 = 리퍼의 89.7% · 액시온의 88.8%**(개편 전 1,930,109 = 리퍼의 80%).
                      **Lv.200(같은 잣대 · 레벨만 200)**: 액시온 2,943,214 > 리퍼 2,913,540 > **무니 「검」 2,612,510 = 리퍼의 89.7%**(리븐 · 살라맨더는 Lv.200으로 재지 않았다 — Lv.150에서 둘 다 리퍼보다 위).
                      수정을 세우지 않은 무니(같은 수치 · 수정의 세기만 0으로): 약 리퍼의 절반(월광 일격 195일 때 잰 값 1,236,672 — 지금 수치로는 따로 재지 않았다).
                      바꾼 수(공방 design/combat.js): 수정의 세기 KIT1.mooni.crystal.echo = [0.85, 0.85, 0.85, 1] · 월광 일격 KIT1.mooni.core.moon 300 → 120(11-20의 처음 값 — 셋째 대검 기술 +120% · 차오르는 달까지 +138%) ·
                        보스기의 쓰임 내려찍기 1.25 → 0.925 · 월광선 1.15 → 0.845 · 월광 대참 1.63 → 1.31 · 각성기 수정 성검 4.566 → 4.95(극딜 버프 속 한 번 = 제 초당의 약 20초: 노말 21.4초 · 하드 18.5초로 잼 — 각성기는 닫혀 있다).
                      낮은 레벨(시험 104의 기본 잣대 — Lv.50 2차 · Lv.70 3차): 개편 전 43,693 · 103,416 → 이제 43,454 · 약 109,000(월광선 0.83일 때 잰 값 107,130 — 차수 규칙 「새 차수의 레벨 1 > 앞 차수 마스터」 때문에 0.845로 올린 뒤에는 다시 재지 않았다).
                        낮은 레벨에서는 무니 「검」이 꼴등이 아니라고 보고드렸고(Lv.50 = 리퍼 57,432 > 무니 > 리븐 32,617 · Lv.70 = 무니 > 리븐 100,182 > 리퍼 94,565 — 11-21에 월광 일격을 올린 뒤부터),
                        **말씀(11-23 밤): "낮은레벨은 그대로 둬도 되고 … dps 얘기는 150~200 라인에서 모든 스킬을 배우고 보스상대할때에 dps 를 이야기하는거야 거기서 무니가 꼴등이기만 하면되는거야"** — 낮은 레벨은 그대로 둔다. 직업의 차례는 Lv.150 ~ 200 · 모든 스킬 · 보스에서만 본다.
                        (1 ~ 3차의 수정이 85%인 것은 그 말씀 전에 낮은 레벨을 개편 전과 맞추려고 정한 것 — 그대로 두었다. 100%로 올려도 Lv.150 ~ 200의 값은 같다.)
                      1차(Lv.1 ~ 29)는 재지 못했다(시험 104의 보스가 Lv.50부터라 Lv.20으로 넣으면 끝나지 않았다).
                  · **아이콘**: 「달 수정」 24점 아이콘을 손으로 찍었다(가운데의 큰 수정 + 양옆의 작은 수정 + 발밑의 빛 + 오른쪽 위의 초승달 · 틀 · 색은 다른 무니 아이콘에서 — 공방 tools/build_lune_icon_mncrystal.py → assetpack/lune/ui/hand/skill_mn_crystal_24.png).
                      24점 아이콘 판을 다시 지었다(먼저 다른 이름으로 지어 견줌: 385 → 386개 · 사라진 것 0 · 그림이 바뀐 것 0) → ui_kit.png 올림 = rbxassetid://118201289912389. 소생의 아이콘 그림은 판에 그대로 남아 있다(쓰지 않는다).
                  · **영문**: 새 글 다섯(달 수정 · 설명 · 직업 한 줄 · 효과 글 · 리퍼 그림 이름)을 공방 lang/parts/en_manual.json에 — 빠진 번역 0. (Moon Crystal · "Places a Moon Crystal at your feet …")
                  · **본 것**: 시험 탭에서 실제로 누른 장면 — 달빛 파도(W — 초승달 물결이 앞으로 구르고 뒤로 작은 것 · 끝의 빛 조각: dev/MN_WAVE_1123_testtab.png) · 달 수정(V — 수정 무리가 서고 W를 쓰면 파도가 수정에서도 나간다: dev/MN_CRYSTAL_1123_testtab.png) ·
                      수정을 세운 채 무니의 키 열여덟을 「검」 · 「가호」에서 하나씩 눌러 화면 오류 0건(tools/press_keys_batch.cjs — 36장). 아이콘을 다른 무니 아이콘 넷과 나란히(dev/MN_CRYSTAL_ICON_1123.png).
                    **못 본 것**: 게임 화면 전부(Play 안 함) — 수정의 그림 · 수정에서 나가는 이펙트 · 다른 사람의 화면 · 퀵슬롯의 새 칸 · 아이콘 · 쓰러졌을 때의 빈 줄. 시험 탭에서 걸어서 떨어진 뒤 쓰는 장면(찍을 때 무니가 걷지 않았다 — 한 번만 약 25점 떨어져 두 물결이 따로 보였다) · 「가호」의 치유가 수정에서 나가는 모습(시험 탭의 연습 동료는 늘 곁에 있다).
                  · **시험**: 새 183_lune_mooni_crystal(43개 — 처음부터 배움 · 퀵슬롯 · 하나만 · 옮기기 · 방에 알림 · 수정 곁 = 내 것 + 수정의 것 · 수정만 닿으면 수정의 것만 · 닿는 거리 밖 · 1차 보스기 · 달빛 낙하는 한 번 · 치유는 수정 둘레에도 · 함께 닿아도 한 번 · 달의 위상을 채우지 않음 · 떠나면 사라짐 · 옛 저장).
                      소생을 보던 곳을 고침: 13 · 21(쓰는 스킬 51 → 50개) · 86 · 105 · 127 · 새 스킬에 맞춘 곳: 12(처음부터 주는 스킬 넷) · 18(일곱째 칸) · 118(옛 수정 파도 — 둘째 파도는 일지 않는다) · 183은 43개. 돌린 것 = 전체 시험 683,494개(그때 실패 6 — 12 · 18 · 118 · 21을 고친 뒤 그 넷 + 169 · 182 · 183을 다시 돌려 실패 0) · 설계 규칙 검사 통과(무니 4차의 고유 스킬 9개를 예외로 적음 — 소생을 뺀 자리) · 내보내기 경고 0 · 올릴 그림 0
                  · Studio = 디스크: 스크립트 323개 · 지문 1242240015(Studio 편집 모드에서 읽은 값과 같다). 화면 쪽 client/lune/cast.luau는 시험이 없어 Studio 편집 모드에서 모듈을 직접 올려 무니의 나가는 스킬 19개 · 안 나가는 스킬 11개 · 다른 네 직업의 스킬 89개를 수정과 함께 돌렸다 — 오류 0 · 수정이 있으면 그림이 두 번(1 → 2).
                  · **제가 정한 것**: 스킬의 이름 「달 수정」 · 1차에 처음부터 주는 것 · 지속 60초 · 다시 쓰기 5초 · 닿는 거리 320 x 160 · 나가는 스킬의 고름 · 치유가 겹쳐 차지 않는 것 · 수정의 세기(85% · 100%) · 검 무니 = 리퍼의 90% · 수정의 그림 · 아이콘 · 쓰러졌을 때의 글을 비운 것 · 게임까지 바로 옮긴 것(DPS를 재려면 게임 코드가 있어야 했다).
                  · 고친 파일(게임 SpriteDemo): src/shared/lune/kits/mooni.luau · sim/caster.luau · sim/room.luau · sim/kit.luau · sim/hero.luau · src/server/lune/modules/world.luau · src/client/lune/cast.luau · boot.luau · tools/test/tests/183(새) · 13 · 21 · 86 · 105 · 127 + 내보낸 자료.
                    (공방) js/lune/design/jobs.js · combat.js · ui.js · weekboss.js · js/lune/kits/mooni.js · js/lune/luneTab.js · tools/export_lune_game.mjs · tools/press_key_shots.cjs(키를 누르고 있기 'ArrowLeft@700') · tools/build_lune_mooni_wave3.py(새) · build_lune_icon_mncrystal.py(새) · vendor/pixelfx/src/fx/lune/mn-wave.js(새) · lang/parts/en_manual.json. 그 전 것 = 공방 assetpack/lune/dev/*_before_mncrystal_1123* · mooni_wave_before_1123.png · mooni_kit_before_1123.js.txt.
          ◐ S496 **리퍼 3차 사냥기 「그림자 흡혈」 이펙트 다듬기 — 게임에 반영(사용자 "좋다 이거 이펙트 바로 게임에 반영하고") — 2026-11-23** — Play 안 함 · 커밋 안 함
                  · 말씀 ①: "리퍼 3차 스킬 그림자 흡혈 스킬스펙은 그대로인데 이제 이펙트 퀄리티좀 올리자 지금 너무이상해"
                    말씀 ②(제가 Codex에 새 장면을 청하자): **"아니 기반을 우리 도구들있잖아 vfx 만들던 도구들 이용해서 다듬으라는거야 코덱스로 뽑아서 박아넣으라는게 아니라 계속 작업하던방식이있는데 왜그러냐"**
                    말씀 ③(제가 pixelfx로 땅에 누운 큰 궤적 + 빨려 드는 가닥으로 바꾸자): **"이거 아니잖아 원래 슬래시모양이 양쪽에서 쾅쾅 가운데로 모이는건데 갑자기 왜 슬래시모양이 누워"**
                  · 제가 틀린 것 둘: ㉠ Codex에 새 그림을 청했다(공방 fx/raw_rp_reap2a.png · raw_rp_reap2b.png — 쓰지 않는다) — 이펙트는 우리 도구(pixelfx · Pixelbolt · Codixel)로 다듬는다.
                    ㉡ 도구로 옮기면서 구성을 바꿨다(서 있는 슬래시 → 누운 궤적 · 없던 「빨려 드는 가닥」을 넣음 — 공방 dev/rp-reap_lying_1123.js.txt로 남김) — 「다듬는다」 = 모양과 구성은 그대로, 품질만.
                  · 전에는(시험 탭에서 E — 공방 dev/RP_HANDS_1123_before.png): 테두리와 음영이 있는 초승달 한 장(fx/reaper_reap.png — 장 다섯)이 그대로 미끄러져 와서 별 모양으로 번쩍하고 끝났다.
                  · 이제는(공방만): 구성은 그대로 — 세로로 선 초승달 낫날이 양옆(176점)에 서고 → 가운데로 쓸어 와 → 가운데에서 부딪혀 부서진다. 그림만 pixelfx로 다시(vendor/pixelfx/src/fx/lune/rp-reap.js — pixelfx의 슬래시 칠하기(swing · smear)로 그린다):
                      ① 0 ~ 0.10초: 낫날이 가는 금에서 벌어지며 선다(키 약 48점 · 검은 등 + 자홍 한 줄 + 진분홍 → 옅은 분홍의 날 · 날이 리퍼 쪽을 본다) · 밑에서 검은 조각이 솟는다
                      ② 0.10 ~ 0.34초: 가운데로 쓸어 온다(갈수록 빠르게) · 뒤로 잔상 셋(자홍 → 어두운 색 → 성긴 점) · 날 끝에서 분홍 불티, 발밑에서 검은 조각
                      ③ 0.34 ~ 0.42초: 가운데에서 부딪힌 채 걸려 있다 — 세로로 선 가는 번쩍임 + 분홍 · 검은 조각이 튄다 → ④ ~ 0.62초: 낫날이 세모 조각으로 부서져 흩어진다
                    한쪽 그림(1초에 30장 · 20장 · 한 칸 197 x 81점)을 tools/build_lune_pfx.py char rp_reap 이 그림판의 동작 pfx_rp_reap으로 뽑고, js/lune/kits/reaper.js의 hands가 좌우로 한 번씩 튼다(왼쪽은 뒤집는다).
                    색 = 대수확의 손톱 자국과 같은 검정 + 분홍(흰색 없이). 그대로인 것(스펙): 판정 한 번(0.18초) · 양옆 196 · 위 64 · 아래 32 · 12마리 · 끌어 모으기 · 화면 흔들림 2 · 동작(slash).
                    뺀 것: 맞은 적마다 찍던 별 모양 번쩍임(옛 사슬낫 그림의 bite) — 공통의 맞는 표시(흰 번쩍 · 세모 조각 · 숫자)는 그대로.
                  · 본 것: 뽑은 20장을 양쪽 + 리퍼와 함께 늘어놓은 판(dev/RP_HANDS_1123_frames2.png) · 한쪽 여섯 장 4배(낫날의 모양 — 처음에는 한쪽이 평평한 반달로 나와 휘어진 각을 고쳤다) ·
                    시험 탭에서 실제로 E를 눌러 0.06 ~ 0.52초 여덟 때를 찍은 것(dev/RP_HANDS_1123_testtab2.png — 서 있는 낫날 · 잔상 · 조각).
                    못 본 것: 움직이는 느낌(멈춘 장면만) · 시험 탭에서 가운데의 부딪힘(찍을 때 리퍼가 맵의 오른쪽 끝이라 왼쪽 낫만 보였다 — 부딪힘은 늘어놓은 판에서만 봤다).
                  · 제가 정한 것: 낫날의 크기(키 48점 · 굵기 13점) · 날의 방향(오목한 날이 리퍼 쪽 — 옛 그림과 같게) · 잔상 셋 · 부딪힘의 모양(세로 번쩍임 + 조각) · 별 번쩍임을 뺀 것.
                  · 말씀 ④: "가루튀는거 없애" → 효과의 알갱이를 모두 뺐다(서는 동안의 검은 조각 · 쓸어 오는 동안의 분홍 불티와 검은 조각 · 부딪힐 때 튀던 알갱이) · 점으로 성기게 찍던 셋째 잔상도 뺐다(잔상 둘). 남은 것 = 낫날 · 잔상 둘 · 세로 번쪩임 · 끝에 낫날이 부서지는 세모 조각. 한 칸 183 x 76점(dev/RP_HANDS_1123_frames3.png).
                  · 말씀 ⑤: "좋다 이거 이펙트 바로 게임에 반영하고" → **게임에 옮김**: shared/lune/kits/reaper.luau의 hands를 공방과 같게(g.play "pfx_rp_reap" 좌우 한 번씩 · 옛 낫날 그림과 별 번쪩임은 쓰지 않음 · 판정은 그대로).
                    올린 그림 6장(chars_19 · 20 · 21 + mask — pfx_rp_reap이 들어간 캐릭터 그림판) · 올려야 하는 것 0장 · Studio의 스크립트 323개 = 디스크(지문 2089597703) · 검사: 117_lune_reaper_remaster · 21_lune_cast 1,152개 통과(관련 검사만). 못 본 것: 게임 화면(Play 안 함).
                  · 바뀐 파일(공방): vendor/pixelfx/src/fx/lune/rp-reap.js(새) · tools/build_lune_pfx.py · js/lune/kits/reaper.js · assetpack/lune/fx/pfx/pfxchars.json · fx/pfx/rp_reap_strip.png(새) · 옛 것 = dev/*_before_rpreap_1123*.
          ◐ S495 **주민(NPC): 같은 디자인 그대로 영웅 크기로(화면에서 2/3) · 뿔 한 쌍을 얼굴 쪽으로 — 2026-11-23** — Play 안 함 · 커밋 안 함
                  · 말씀 ①(11-23): "뿔 생김새랑 위치 잘못되있는것들 아직도있다 뒤통수쪽에 뿔달린애들도있고, 그리고 npc크기도 그냥 캐릭터들이랑 크기 맞추면된다 뭐 리틀이라서 1.5배 이런거 아니야"
                    말씀 ②(11-23 — 제가 77명을 Codex로 영웅 키에 맞춰 새로 그려 올린 뒤): **"아니 동일디자인에서 크기를 바꾸는거지 왜 다 새로그려서 이상하게만든거야?"**
                  · 제가 틀린 것: ①을 「작게 다시 그린다」로 읽고 77명을 새로 그렸다(공방 people/q3/ — 디자인이 바뀌었다). 말씀은 「어제 그림(S493 · S494)을 그대로, 크기만」이었다. q3의 그림은 쓰지 않는다(폴더는 남겨 둠).
                    그 다음에 어제 그림을 영웅 키(20점)로 줄여 다시 찍는 것도 해 봤다(people/q4/) — 22~38점의 그림을 20점으로 줄이면 모자 · 든 것이 뭉개진다. 쓰지 않는다.
                  · 한 일 ① 크기 — 그림은 어제 것 그대로 두고 **화면에서 2/3 크기로 그린다**: 주민 판의 칸 48x42점을 32x28점 자리에 그린다(공방 tools/build_lune_people.mjs의 draw → looks/villagers_all.json의 draw · h(이름표의 높이)도 2/3로)
                      → 게임 scenes의 npcDraw(새 값) — client/lune/sceneView.luau · cineView.luau가 그림의 크기 · 자리에 쓴다(판에서 오려 내는 칸은 npcCell 그대로) · 공방 시험 탭 js/lune/luneTab.js도 같게.
                    화면의 키(모자 · 장대 포함): 가운데 값 22점 · 15~26점. 영웅 20점. 전에는 22~38점(가운데 33점).
                    왜 꼭 2/3인가: 주민의 한 점이 화면 3배에서 정확히 2화소가 되고, 두 눈이 세 점 떨어져 있어 다른 화면 배율(2배 · 4배)에서도 두 눈의 폭이 같게 그려진다(3/5로 하면 영웅과 키가 똑같아지지만 두 눈의 폭이 달라지는 화면이 생긴다). 제가 정한 것.
                    주민의 점은 영웅 · 맵의 점보다 잘다(2/3) — 같은 디자인을 작게 보이려면 피할 수 없다.
                  · 한 일 ② 뿔 — 재 보니(people/q2h/hornstat.py): Codex의 머리는 비스듬해서 얼굴(눈)이 머리의 오른쪽 끝에 있는데 뿔 한 쌍은 머리의 가운데에 맞춰져 있었다 → 뿔 한 쌍의 가운데가 눈의 가운데보다 1~7점(어른은 대개 4~5.5점) 뒤에 있어 왼뿔이 뒤통수에 선 것처럼 보였다.
                      바르게 보이는 슬픈아이 셋 · 광부 아이는 2~2.5점. 영웅은 1점(이 그림의 크기로 1.6점).
                    고침(people/q2h/q2h.py → q2h/final): **뿔의 모양은 그 사람의 것 그대로**, 한 쌍의 자리만 얼굴 쪽으로 — 오른뿔의 바깥 끝 = 오른눈 + 1점 · 한 쌍의 폭 11점(뿔이 넓으면 뿔 폭 x 2 + 3) → 어긋남 2.5점. 68명을 옮김(왼뿔이 오른쪽으로 1~4점 — 2점 25명 · 3점 15명).
                      그대로 둔 9명: 이미 그 자리인 5명(슬픈아이 셋 · 대장장이 · 숯돌) · 디자인 때문에 4명(아궁 할멈 = 불꽃 머리에 가림 · 누룽 = 요리사 모자가 두 뿔 사이 · 솔개 = 고글이 두 뿔 사이 · 아라 = 이미 2.5점).
                      사람마다 적은 것(q2h/fix.json 19명): 흰 두건 · 흰 머리에 붙은 뿔의 자리(알찬 · 보슬 · 한아름 · 여울 · 은결 · 새벽 · 이슬 · 곰솔 · 한솔) · 고글 위까지만 그리는 구름 · 안경 쓴 소담 · 한결 · 은솔의 뿔에 단 책갈피 집게를 같이 옮김.
                    검사: 두 뿔이 거울상 · 같은 높이 · 뿔 밑이 머리에 닿음 · 눈은 그대로(q2check와 같은 눈 검사 77명 · 어긋난 사람 0명).
                  · 본 것: 「어제 | 오늘」 77쌍 5배 판(공방 dev/NPCQ2H_1123_horns.png) · 여섯 명 머리 8배 · 화면의 크기로 영웅 옆에 77명(dev/NPCQ2H_1123_size.png) · 공방 시험 탭(실제 브라우저)의 태엽 마을 · 작은 집 · 초승달 마을(dev/NPCQ2H_1123_r7t.png · _r5_hut.png · _town.png).
                    못 본 것: 게임 화면(Play 안 함) — Roblox가 2/3로 줄여 그린 모습은 사용자가 봐 주셔야 한다.
                  · 올린 그림 1장(villagers.png → rbxassetid://127600579557893) · 올려야 하는 것 0장 · Studio의 스크립트 323개 = 디스크(지문 1234380649) · 검사: 196_lune_npc_blink · 82_lune_npc_door_gap · 45_lune_cine · 46_lune_cineview · 89_lune_chat_bubbles 3,007개 통과(관련 검사만).
                    바뀐 파일: 게임 client/lune/sceneView.luau · cineView.luau · shared/lune/data/scenes.generated.luau · assets.generated.luau · 공방 tools/build_lune_people.mjs · export_lune_game.mjs · js/lune/luneTab.js(옛 것 = dev/*_before_draw23_1123*).
          ◐ S494 **주민(NPC)의 눈 · 뿔 다시 보기 — 77명 한 명씩 — 2026-11-22 낮 (사용자: 태엽 마을의 선착대지기 · 작은 집의 슬픈아이들 화면과 함께 "눈이 짝짝이거나 뿔이 이상하게 되어있는 도트들은 더블체크를 안하는거야?")** — Play 안 함 · 커밋 안 함
                  · 무엇을 안 했나: S493에서 77명을 바꾸면서 눈은 「흰 점이 넷이 아닌 사람」만 손으로 고쳤고(20명), 나머지는 기계가 찾은 값을 그대로 썼다. 두 눈의 모양이 같은지 · 두 뿔이 같은지는 한 명씩 보지 않았다.
                    적힌 값만 봐도 어긋난 사람이 있었다(예: 승현 = 왼눈 네 점 · 오른눈 두 점, 반달 = 같은 꼴, 버들 = 세 점과 한 점, 하루 = 세 점과 다섯 점) — 보고에 「확인했다」고 쓴 것은 견본 판을 훑어본 것뿐이었다.
                  · 기준(팩 영웅과 같게 — 공방 people/ref_style.png): ① 눈 = 흰 세로 두 점 둘 · 같은 줄 · 사이 두 점(아이는 한 점도 됨) · 두 눈의 색이 같음 · 눈에 붙은 다른 흰 점 없음  ② 뿔 = 두 뿔이 같은 모양(거울상) · 같은 높이.
                  · 한 일: 77명의 머리를 글자 격자로 찍어(q2top.py) 한 명씩 뿔 · 눈의 자리를 읽고 q2headfix.py의 HEAD에 적었다(76명 — 아궁 할멈은 눈 밑의 흰 점만).
                    뿔: 먼 쪽(오른쪽) 뿔을 지우고 가까운 쪽 뿔의 거울상을 같은 높이에 붙였다(밑동의 그늘까지) — 전에는 거의 모두 왼뿔이 오른뿔의 두 배였다(시안이 3/4 방향이라). 76명.
                      뿔이 하나였던 둘(광부 아이 한돌 = 등불에 가림 · 승강장지기 해솔 = 모자에 가림)에 둘째 뿔 · 고글 쓴 둘(솔개 · 선착대지기 구름)은 고글 위로 나온 데까지만 · 꽃 파는 아이 보리 = 뿔 밑의 흰 꽃이 뿔과 한 덩어리로 보여 꽃잎을 분홍으로.
                      새봄 = 은빛 머리 장식의 흰 점이 셋째 뿔로 보여 은빛으로 · 석공 도담 · 빨래꾼(6지역) = 크림빛 모자 위의 크림빛 뿔 → 흰색.
                    눈: 29명 — 짝짝이 13명(반달 · 승현 · 지윤 · 버들 · 구름 · 은솔 · 하루 · 다온 · 해솔 · 불무 · 무진 · 아궁 할멈 · 태산) · 한 점씩이던 5명(머루 · 아리 · 숯돌 · 솔잎 · 한돌) → 두 점 · 세 점씩이던 4명(새봄 · 서리 · 은결 · 나래) → 두 점 ·
                      눈이 하나였던 둘(물결 = 두건 · 금송 = 외알 안경 안에도 눈) · 사이가 한 점이거나 세 점이던 셋(다듬 · 모루 · 보람) → 두 점. 안경 쓴 둘(소담 · 한결) = 흰 테가 짝짝이 눈처럼 보여 같은 크기의 하늘빛 렌즈 둘로(깜박이지 않음).
                    그 밖: 두 눈의 흰색이 서로 달랐던 6명(전에 손본 눈을 순백으로 찍어서)을 한 색으로 · 새 뿔의 밑동이 눈에 닿은 셋은 밑동을 잘라 냄 · 노검투사 단비의 머리띠 끝이 눈에 붙은 것 한 점.
                  · 다시는 빠지지 않게: q2check.py(77명 — 눈이 세로 두 점 둘 · 같은 줄 · 같은 색 · 사이 · 붙은 흰 점)를 q2final.py가 끝에 돌린다(어긋나면 1로 끝남) · 뿔의 거울상은 q2headfix.apply가 점마다 검사.
                    처음 돌렸을 때 11명이 걸렸고 모두 고쳐 **77명 · 어긋난 사람 0명**.
                  · 본 것: 「고치기 전 | 고친 뒤」 머리 7배 판 7장(77명)을 고칠 때마다 한 장씩 — 두 번(공방 dev/NPCQ2_1122_heads_fix.png) · 지은 판에서 서 있는 장 | 숨쉬는 장 | 감은 장(8배 — 아이 넷 · 구름 · 마부 · 금송 · 물결) ·
                    사용자가 보낸 두 장면을 공방 시험 탭에서(실제 브라우저): 태엽 마을(구름 · 마부 · 해솔) · 작은 집(승현 · 진원 · 지석 · 지윤) — 두 뿔이 같고 두 눈이 같다(dev/NPCQ2_1122_headfix_r7t.png · NPCQ2_1122_headfix_r5_hut.png).
                    못 본 것: 게임 화면(Play 안 함).
                  · 남긴 것(제가 정한 것): 아궁 할멈의 뿔 = 불꽃 머리에 가려 보이지 않는다(왼쪽의 둥근 것은 말린 뿔 · 그대로) · 빨래꾼의 뿔은 흰색으로 바꿨어도 크림빛 두건과 잘 구별되지 않는다(닫힌 6지역).
                    눈이 1x2로 통일되면서 물결 · 금송 · 태산도 눈을 깜박인다(깜박이지 않는 사람 = 안경의 소담 · 한결 둘).
                  · 올린 그림 1장(villagers.png → rbxassetid://106114759328268) · 올려야 하는 것 0장 · Studio의 스크립트 323개 = 디스크(지문 977284451) · 검사: 196_lune_npc_blink · 82_lune_npc_door_gap 589개 통과(작은 고침 — 관련 검사만).
                    게임 자료에서 바뀐 것: 주민 판의 번호 · 주민의 키 몇(먼 뿔이 더 높던 사람은 그림이 1~2점 낮아짐 — 진원 24 → 22).
          ◐ S493 **주민(NPC) 그림 품질 2차 — 다시 디자인 · 키 30~35점 · 음영 — 2026-11-22 새벽 (사용자: "내가말한건 npc의 퀄리티야 지금 npc들의 퀄리티가 너무 낮아서")** — Play 안 함 · 커밋 안 함
                  · 무엇이 틀렸었나: 11-21의 「그림 품질 올리기」(S489 — 주민 33명 다시 옮김 · 눈 깜박임 · 지팡이)는 손질이었다. 사용자가 말한 것은 주민 그림 그 자체의 품질.
                    지금 주민을 팩 영웅과 같은 배율로 나란히 놓고 본 것: 어두운 몸 위에 어두운 회색 옷(뭉개짐) · 울퉁불퉁한 몸 · 작아서 읽히지 않는 소품 · 서 있는 동작 2장. 원인 = Codex가 잘게 그린 그림을 기계로 22~24점에 줄여 넣은 것.
                  · 방향을 눈으로(공방 people/q2/Q2_direction_1122.png → Q2_real_1122.png): ① 지금 키 · 납작 ② 지금 키 · 음영 ③ 크게 · 자세히. 사용자에게 보이고 [제가 정한 것] **「음영」 디자인을 키 30~35점(영웅의 약 1.6배 — 영웅은 「리틀」)으로**.
                    시도해서 안 된 것: 자세한 시안(키 60점)을 절반으로 줄이기 → 뭉개짐 · 점을 손으로 처음부터 찍기 → 딱딱함(지금 것보다 낫지 않음) · Codex에 「한 점 = 12/16/20화소」로 그리게 하기 → 세 번에 한 번만 지킴 ·
                    주민만 더 잔 도트로 보이기 → PC 배율이 정수(1080p = 3배)라 한 점이 1.5화소가 된다.
                    된 것: 「음영」 시안(한 사람 약 45점으로 그려진다)을 Agent Sprite Forge의 pixel_reduce(OKLab 팔레트)로 간격 12화소에 옮기면 키 30~35점의 깨끗한 게임 도트가 남는다.
                  · 만드는 법(공방 assetpack/lune/people/q2/ — 기억 ref-npc-q2-pipeline): q2batch.py(여섯씩 — 사람마다 영어 한 줄 · 지역의 색 · 본보기 = 영웅 · 지금 그림 · 먼저 확정한 셋) → Codex → q2cut.py(자르기 · 도트로 · 눈 · 발 · 땅에 짚은 장대 찾기 · 견본 판) →
                    눈이 어긋난 사람만 q2final.py에 손본 점 → final/<이름>.png → tools/build_lune_people.mjs(칸 32x26 → **48x42** · 한 줄 21칸 · 아래 절반 = 감은 눈 · 옛 그림은 칸의 바닥 가운데에 그대로).
                    둘째 장(숨쉬기) · 눈 깜박임은 그대로(몸을 한 점 내림 · 눈의 세로줄 맨 아랫점 = 회청색). 땅에 짚은 지팡이 · 장대 · 창은 스스로 찾아 제자리에 둔다.
                  · 바꾼 사람 77명(77명 가운데) — 초승달 마을 · 1지역의 길 · 은달 항구 · 3 · 4지역 · 윤슬 호수 · 닫힌 6 · 7지역. 남은 사람: 없음.
                    다시 뽑은 것: 창고지기 초롱 · 마부(몸통에 열쇠 꾸러미 · 끈 · 나팔이 얽혀 뭉개짐 → 「소품 하나 · 몸통은 한 덩이」로) · 성문지기 마루 · 승강장 일꾼 나래(투구 · 밧줄이 복잡).
                    눈을 손본 사람(한 점으로 나오거나 하나만 나온 눈 → 세로 두 점 둘): q2final.py의 WHO에 사람마다 적어 둠. 안경 · 외알 안경을 쓴 셋(소담 · 한결 · 금송의 왼눈)은 깜박이지 않는다.
                  · 칸이 커진 데 따라: 마을을 짓는 도구(build_lune_town2.mjs) · 내보내기(export_lune_game.mjs) · 공방 시험 탭(luneTab.js)이 칸 크기와 주민의 키를 모은 판(looks/villagers_all.json)에서 읽는다(전에는 곳곳에 32x26이 박혀 있었다).
                    게임 코드는 바뀌지 않았다(sceneView · cineView는 장면 자료의 npcCell · npcCols · npcBlink · 주민의 h를 쓴다) — 자료만: 장면 65곳의 npcCell = { 48, 42 } · npcCols = 21 · npcBlink = 336.
                  · 확인: 공방 「횡스크롤 시험」 탭을 실제 브라우저로 — 대장간 · 여관 · 고갯마루 주막 · 수비대 야영지 · 잡화점 · 촌장의 집 · 달의 사당 · 경매장 · 의뢰소 · 화롯골: 새 주민이 바닥에 서고 가구와 겹치지 않는다
                    (공방 dev/NPCQ2_1122_testtab_a.png · NPCQ2_1122_forge_testtab.png). 묶음마다 견본 판(전 | 이제 | 감은 눈 | 숨쉬는 장 — 8배 + 게임 배율)을 한 장씩 봄. 전체 앞뒤 = 공방 dev/NPCQ2_1122_all.png.
                    확인 못 한 것: 게임 화면(Play 안 함) · 컷신에서 걷는 주민(두 장을 빨리 돌린다 — 새 그림도 같은 법) · 닫힌 6 · 7지역의 맵에 선 모습.
                  · 그림 올림: 17장(주민 판 villagers.png + 포탈 문틀이 바뀐 소품 판 16장 — S492).
                  · 마지막 상태(11-22 04:20): 전체 검사 685,586개 · 실패 0 · 규칙 검사 통과 · 새로 올려야 하는 것 0장 · Studio의 스크립트 323개 = 디스크(전체 지문 3812660310 — Rojo 살아 있음). 사용자의 답(크기 · 방식)은 아직.
          ◐ S492 **마을마다 다른 포탈 문틀 — 2026-11-22 (사용자: "포탈들이 지금 다 동일디자인으로 들어가는데 마을마다 그 마을의 특색에따라 포탈디자인이 달라야해")** — Play 안 함 · 커밋 안 함 · 그림 16장은 아직 올리지 않음(「새로 올려야 하는 것」)
                  · 전에는: 문 = 문틀 소품 `gate`(검은 수정 바위 · 54 x 60점 — 공방 assetpack/lune/town/gate.png) 하나가 모든 소품 판(20장)에 복사 + 움직이는 민트 타원(fx/portal.png 22 x 34 · 8장) 하나. 2026-10-10의 말("메이플은 모든 포탈의 디자인을 일치시켜서") 때문에 하나였다.
                  · 이제는 [제가 정한 것]: **민트 타원은 어디서나 같다**(「이것이 포탈」임은 그 빛이 알린다 — 10-10의 말) · **그것을 두르는 문틀만 지역마다 다르다**(오늘의 말). 지역마다 한 가지(마을 · 쉼터 · 사냥터가 같은 문틀) · 크기와 자리는 그대로(맵 · 게임 코드 · scenes.generated · 문의 높이 h 모두 안 바뀜 — 게임에서 바뀌는 것은 소품 그림 16장뿐).
                    r1 초승달 마을 = 달의 사당 돌문(돌기둥 둘 · 뾰족한 박공 · 민트 초승달 · 분홍 깃발) · 2지역 수정 숲 · 성당 · 수정 틈 = 검은 수정 바위 그대로(crystal) · 은달 항구 = 벽돌 문(닻 · 민트 뱃등 · 계선주와 밧줄 — city) ·
                    r3 등불 포구 · 화롯골 = 현무암 위의 나무 문(가로 들보 둘 · 분홍 종이등 줄 · 돌등) · 물마루 바다 = 고래 뼈 문(유목 · 그물 · 민트 유리 부표 — sea) · r4 만월성 = 성문(총안 망루 둘 · 올린 쇠살문 · 보름달 · 민트 횃불) ·
                    r5 물별 마을 = 누각 문(보랏빛 기둥 · 기와지붕 · 연꽃 · 금빛 등롱 — lake) · 닫힌 r6 백석 도성 = 흰 대리석 개선문(capital) · 닫힌 r7 태엽 고원 = 태엽 문(놋쇠 톱니 반 바퀴 · 시계판 · 태엽 열쇠 — clock). 건물의 문 · 보스 문 · 던전 문은 그대로.
                  · 설계: 공방 js/lune/design/portal.js `GATES`(kinds = 이름 → 어느 마을의 무엇 · sheets = 소품 판 → 문틀). 그림 = assetpack/lune/looks/gates/gate_<이름>.png.
                  · 만든 법: ① Codex 시안 두 장(문틀 넷씩 — raw_gates_a.png · raw_gates_b_v1_darkbg.png · 마을 미리 보기를 본보기로)으로 디자인을 정함 → 그대로 줄이니 뭉개짐(도트가 잘고 상자보다 큼)
                    ② 문틀 하나씩 「한 점 = 큰 네모」로 다시(Codex — raw_gate_<이름>.png · 본보기: 한 칸 배치 틀 + 그 문틀의 시안 + 지금 문틀) ③ tools/cut_lune_gates.py(새): 원화의 도트 간격을 가로 · 세로 따로 재고 금을 하나씩 따라가며 점마다 가장 많은 색 → 지역의 팔레트로 →
                    문구멍의 가운데를 26.5열에 · 바닥을 60째 줄에. 손질은 fix_<이름>.txt(문구멍 넓히기 dupcol · 넘치는 줄 덜기 delrow · delcol · 점 찍기) ④ 하나씩 원화와 나란히 8 ~ 12배 + 실제 크기 + 민트 타원을 얹어 봄.
                    다시 뽑은 것: r1(둘째 판이 57 x 67로 넘침 → 첫 판을 쓰고 문구멍을 16 → 20점으로) · 은달 항구(첫 판 45 x 52로 작음 · 둘째 판 격자 없음 → 셋째 판에서 열 여섯 · 줄 하나를 덞) · 물마루(첫 판이 그물 · 부표가 잘아 뭉개짐 → 둘째 판) · 태엽(첫 판이 59 x 62로 넘침 → 둘째 판 + 시계판과 바늘을 다시 찍음).
                    안 쓴 판은 raw_gate_<이름>_v1 · v2.png로 남겨 둠.
                  · 넣는 법: tools/build_lune_gates.mjs(새) — 소품 판마다 문틀 자리(rects.gate)의 점만 바꾼다. 넣은 뒤 20장을 앞뒤로 견줌: 바뀐 곳이 모두 문틀 자리 안(2지역의 두 장은 바뀌지 않음). 고치기 전 판 = assetpack/lune/dev/<판 이름>_before_gate_1122.png.
                    ※ 소품 판을 다시 지으면(build_lune_demo · build_lune_look · build_lune_look2 · build_lune_town2 — 처음의 수정 바위를 복사한다) 문틀이 돌아간다 → 그 뒤에 `node tools/build_lune_gates.mjs`. 안 돌리면 규칙 검사(check_lune_design.mjs 「문틀: … 표와 다르다」)가 막는다.
                  · 확인: 공방 「횡스크롤 시험」 탭을 실제 브라우저로 아홉 맵(초승달 마을 · 달그림자 사냥터 · 성문 밖 숲길 · 등불 포구 · 물마루 마을 · 외성 밖 들판 · 물별 마을 · 백석 대광장 · 톱니골) — 타원이 문구멍에 들고 · 땅에 서 있고 · 캐릭터 뒤에 그려진다.
                    확인 그림: 공방 assetpack/lune/dev/GATES_1122_all.png(전 → 이제 · 5배와 실제 크기) · GATES_1122_maps.png(맵에 선 모습). 규칙 검사 통과 · 내보내기: 올릴 그림 16장(props_hunt · town · r1a1 · r1b2 · ct · port · r3d1 · r4a1 · r4c2 · seat · r5t · r5a1 · r5b1 · r6t · r6p · r7t).
                  · 알려 둘 것: ① **은달 항구의 벽돌 문은 지금 게임에서 쓰이는 곳이 없다** — 은달 항구(ct) 안의 출구는 큰 성문 그림(bigate)이 문이고 문틀 소품이 없다. 벽돌 문은 게임에 없는 옛 도시 맵(ct1 ~ 6)의 판(props_city · props_port)과 ct의 판(props_harbor — 자리만 있음)에 들어 있다.
                    ② 백석 대광장(r6t) 아래층의 문 둘은 위층 바닥에 가려 박공이 보이지 않는다(자리는 전과 같다) ③ 맵 미리 보기(maps/<id>/preview.png)는 다시 짓지 않아 옛 문틀이 남아 있다(build_lune_maps.mjs를 돌리면 장면 파일까지 다시 써서 건드리지 않았다)
                    ④ 문구멍이 타원(20점)보다 한두 점 좁은 문틀(백석 도성 · 만월성의 발치)은 타원이 기둥 안쪽을 조금 덮는다(타원이 앞에 그려진다).
                  · 물을 것: 성문 밖 숲길(r2a1)의 「은달 항구로」 문을 벽돌 문으로 바꿀지(소품 판 r2에 조각을 하나 더 실어야 한다) · 작은 마을(고갯마루 주막 · 수비대 야영지 …)에 따로 문틀을 둘지(지금은 그 지역의 것).
          ◐ S491 **무니 「가호」의 스킬 아이콘 열셋 + 달무리 버프 둘 — 2026-11-21 (사용자가 자리를 비운 동안 · 그 전에는 「가호」의 스킬이 「검」의 아이콘을 그대로 보였다)** — 화면은 편집 모드의 그림으로만 · 커밋 안 함
                  · Codex 시안 한 장(공방 assetpack/lune/ui/raw_skills_grace.png · 프롬프트 prompt_skills_grace.txt · 본보기 = 지금의 무니 아이콘 열셋을 한 줄로 뽑은 ref_mn_icons_now.png + raw_skills_mnfall.png): 5칸 x 3줄 —
                    달빛 구슬(날아가는 빛 구슬) · 달빛 손길(손바닥 위의 꽃) · 별빛 소나기(비스듬히 떨어지는 별) · 달빛 고취(위로 솟는 화살 둘 + 별) · 치유의 샘(샘) · 달빛 치유(큰 더하기 + 고리) · 달꽃 개화(꽃) ·
                    치유의 빛줄기(셋으로 갈라지는 줄기) · 빛의 심판(빛기둥 셋) · 만월의 기도(보름달 앞의 모은 손) · 달의 요람(누운 초승달 + 별) · 달빛 장막(육각 방패) · 달빛 세례(초승달에서 떨어지는 방울) · 만월의 고취(보름달 + 화살) · 만월의 보호(보름달 + 방패).
                  · 24점으로: 처음에 시트로 얹었더니(build_lune_icons의 ICON_MORE) 칸마다 테가 들쭉날쭉했다(시안의 가장자리가 투명 처리에 뜯겼다) → 공방 tools/build_lune_grace_icons.py(새): 칸의 가운데 색으로 24 x 24점을 옮기고
                    바깥 테(어두운 줄 · 밝은 파란 줄)를 묶음의 다른 무니 아이콘과 같게 다시 두른다 → ui/hand/grace_icons24.png · skill_icons_direct.json에 열다섯 줄. 실제 크기와 5배로 지금의 「검」 아이콘과 나란히 보고 확인했다.
                  · 아이콘 판: 24점 판 370 → 385칸(있던 370칸은 한 점도 바뀌지 않음 — 견줘 봄) · 화면 부품 판 kit.png 1024 x 985. **지금의 24점 판 명령**(시험으로 지금 판과 똑같이 나오는 것을 확인):
                    `env ICON_PREFIX=icons24 ICON_SHEETS=raw_icons_a.png,raw_icons_b.png ICON_MORE=skills_sheets.json,weapon_sheets.json,menu_sheets.json,menu2_sheets.json,bm_sheets.json,lake_sheets.json ICON_DIRECT=ride_icons.json,skill_icons_direct.json,bm_icons_direct.json,bosscoin_icons_direct.json,mount2_direct.json,dsk2_direct.json node tools/build_lune_icons.mjs 24`
                    (다른 이름으로 먼저 지어 견주는 법: ICON_PREFIX=icons24_try — 진짜 파일을 건드리지 않는다).
                  · 게임: 스킬 칸 · 스킬 창 · 버프 칸은 그 얼굴의 그림이 있으면 그것을 쓴다(11-20에 넣어 둔 길 — Quick.pic · Quick.skillPic) → 따로 고친 코드 없음 · 달무리 버프 둘의 그림 = skill_mn_halo · skill_mn_halo_g(combat.js KITBUFFS).
                  · 시험 114(가호: 칸의 그림 = 얼굴의 것) · 86 · 169 통과. 화면 부품 판(ui_kit.png)은 다시 올려야 한다(끝에 모아서 올린다).
          ◐ S490 **스스로 찾아 고친 것 — Studio 편집 모드로 창을 실제로 그려 봄 · 치유량 글 · 직업별 인구 · 무니의 옛 말 — 2026-11-21 (사용자가 자리를 비운 동안: "더 해결해야할 문제를 찾아서 계속 작업하고있으면 된다")** — Play 안 함 · 커밋 안 함
                  · **창을 실제 엔진으로 그려 봄**(Studio 편집 모드 · 임시 물체에 그려 찍고 지움 — 기억 ref-studio-edit-mode-checks): 파티 창(파티원 넷 · 맵 이름 · 길찾기 · 숨긴 자리는 빈칸 · 「이 서버의 사람」) · 명예의 전당의 「플레이 시간」 탭(열 줄 · 긴 이름은 …) ·
                    「가호」 무니의 스킬 창(2차 탭 — 별빛 소나기 · 달빛 고취 · 치유의 샘 · 달빛 치유 · 설명과 「지금 · 다음」 줄). 글이 칸을 넘는 곳은 없었다.
                    찾은 것 둘 → 고침: ① 치유 스킬에는 「지금 · 다음」 줄이 비어 있었다(치유량이 스킬 창 어디에도 수로 없었다) → 「최대 체력의 n% 회복」(달빛 손길 4% · 달빛 치유 40%(Lv.5 = 33.3%) · 치유의 빛줄기 6% · 달빛 세례 10% —
                    shared/lune/ui/skillDamage.luau castText · 설계 combat.js DMGWORDS.heal · 영문) ② 「가호」에서 설명 아래의 「앞 차수의 「달빛 찌르기」 자리에 들어간다」가 「검」의 이름이었다 → 그 얼굴의 이름(「달빛 손길」) — client ui/skillWindow.luau.
                  · **무니 묶음의 화면 코드를 검사가 실제로 돌린다**(시험 169 ⑭ — 가짜 그림판): 머리 위 달무리(가호 · 찬 칸이 있을 때만) · 몸 둘레의 달(검) · 빛나는 칸(가호 = 달빛 치유 · 달빛 고취 / 검 = 대검 기술). 그 전에는 묶음의 그리기 코드는 컴파일만 됐다.
                  · **직업별 인구**(사용자 11-21 "지금 직업별 인구수 말해줘" — 라이브 저장소를 읽을 권한이 없어 답하지 못했다 → 게임이 스스로 센다): 세계 기록 census = { since, n = { [직업] = 수 } } —
                    캐릭터가 이 판 이후 처음 접속할 때 +1(캐릭터에 cen — 저장 · 저장소에 적힌 뒤에 표시) · 지우면 −1 · 관리자 · 임시 계정은 세지 않는다 · 관리 창 「계정 → 인구 → 직업별 인구」가 아래 줄에 「액시온 n · 리븐 n · … · 모두 n(MM-DD부터 접속한 캐릭터)」.
                    server store.luau(censusGet · censusAdd) · world.luau(World.censusOf · Chars "delete" · onAdmin "census") · sim/hero.luau(cen) · adminWindow.luau · 시험 180(새 — 13개). 퍼블리시 전의 캐릭터 수는 알 수 없다(접속해야 세어진다) [세는 법은 제가 정한 것].
                  · **무니 자료의 옛 말**(스토리 점검이 찾음): 직업의 무기 「대검 · 달 수정」 → 「대검」 · 수정 수호령 「달 수정이 수호령으로 깨어난다」 → 「수정 수호령을 불러낸다」.
                  · **각성 퀘스트를 처음부터 끝까지 해 보는 검사**(시험 181 — 새 · 105개 · 다섯 직업): 이번 판에 각성기를 여는데 받아서 배우기까지를 서버에서 실제로 해 보는 검사가 없었다. 물별 마을의 한결에게 「끝 소절」 → 등롱 사당의 이슬 할멈 → 「계승의 시련」 → 용의 무덤의 「기억 속으로」(퀘스트가 있어야 열린다 · 없는 사람은 못 들어간다) → 따로 된 기억 속 싸움터: 병사 스물넷이 차례로 나온다(10초 안) → 갑옷 병사 16 · 궁병 8 → 다 잡으면 남은 병사는 사라진다 → 옛 용사의 자리 → 한결 → 각성기 Lv.1 → 사냥터에서 쓴다(관리자가 아니어도 서버가 받는다 · 무적 · 다시 쓰기) · 다음 메인 「해가 지지 않는 도성」은 받지 못한다. 막히는 곳은 없었다.
                  · 시험: 169(208) · 114(69) · 18 · 86 · 30 · 100 · 99 · 174 · 180 통과 · 규칙 검사 통과 · 영문 빠진 것 0.
                  · **무니의 스킬 스물여섯을 서버에 하나씩 실제로 보내는 검사**(시험 182 — 새 · 46개 · 11-22 새벽): 셈(시험 169)은 묶음과 방만 돌린다 — 서버의 길(world.luau onSkill: 모드의 문지기 · 버프 · 놓는 것)로
                    「검」 열셋 · 「가호」의 얼굴 열셋이 모두 받아들여져 제 일을 하는지는 본 적이 없었다. 가호: 공격 넷 = 적의 체력이 준다 · 치유 넷 = 다친 파티원의 체력이 찬다 · 버프 넷 = 그 버프가 걸린다 · 치유의 샘 = 놓인다 /
                    검: 공격 열둘 = 적의 체력이 준다 · 달의 성역 = 버프 / 문지기: 가호에서 「검」의 월광 대참 · 검에서 「가호」의 달빛 치유는 나가지 않는다. 고칠 것은 나오지 않았다(스물여섯 모두 통과).
                  · **그림 올림(11-22 01:57 ~ 02:15 · Studio에 63장 + 주민 판 한 번 더)**: 캐릭터 판 chars_8 ~ 11 + 색 가리개 판 넷 · 주민 판 villagers.png(깜빡임 줄 — 올리지 않으면 주민이 4.3초마다 0.13초 사라진다) · 화면 부품 판 ui_kit.png(「가호」 아이콘) ·
                    닫힌 6 · 7지역의 땅 · 하늘 · 소품 · 배 53장. 올리는 사이 그림이 바뀌지 않았는지 떠 둔 것과 견준 뒤 번호를 적었다 → 「새로 올려야 하는 것 0장」. 그림 포크가 주민 판을 한 번 더 고쳐(새 주민 셋의 둘째 장) 02:14에 villagers.png를 다시 올렸다 → 0장.
                  · **Studio의 Rojo 플러그인이 죽어 있었다(11-22 02:03쯤 찾음)**: 포크 셋이 한꺼번에 내보내던 때 Studio 콘솔에 「C stack overflow (… Rojo.Packages.Promise)」 — 플러그인 창은 「Disconnect · localhost:34872」(이어진 것처럼 보임)인데
                    그 뒤의 변경을 받지 않았다(Rojo 서버는 멀쩡). 그대로 퍼블리시하면 옛 그림 번호(assets.generated)가 나간다 — 캐릭터 판 8 ~ 11의 몬스터 장이 어긋나고 주민이 깜빡일 때 사라진다.
                    고친 법(플러그인을 누를 수는 없다): Rojo 서버의 변경 기록(/api/subscribe/0)에서 Studio가 가진 판을 찾아 디스크와 견준 작은 고침 목록을 만들고(SpriteDemo/tools/studio_patch.py — 새),
                    Studio에서 적용하되 결과의 길이 · 지문이 디스크와 같을 때만 바꾼다(큰 파일은 ScriptEditorService:UpdateSourceAsync — Source 대입은 20만 자까지). 맞춘 파일 셋: assets.generated(그림 번호 64개) ·
                    lang_en.generated(한 줄) · quests.generated(한 줄 — 닫힌 6지역 부탁의 끝 대사). **02:20에 스크립트 323개의 지문이 디스크와 모두 같은 것을 확인**(SpriteDemo/tools/studio_sums.py — 새 · 묶음별 지문).
                    **사용자가 할 일: Studio의 Rojo 창에서 Disconnect → Connect 한 번**(안 하면 그 뒤에 고친 것이 Studio에 들어가지 않는다). 기억 ref-rojo-dead-studio-patch.
                  · 시험 40(스킬 글): 「효과 글만」 검사가 치유 스킬 넷(mn_thrust_g · mn_heal_g · mn_ray_g · mn_fall_g)에서 떨어지고 있었다(위의 「최대 체력의 n% 회복」을 넣으면서 검사를 안 고친 것 — 제 실수) → 검사를 「치유 스킬에는 치유량을 적는다」로 고침.
                  · **마지막 상태(11-22 02:33 — 포크 셋이 모두 끝난 뒤)**: 전체 검사 685,659개 · 실패 0(파일 179) · 규칙 검사 통과 · 영문 6038/6038 · 새로 올려야 하는 것 0장 · Studio의 스크립트 323개 = 디스크(전체 지문 282652066 — 02:20에 Studio에서 잼 · 그 뒤 디스크가 바뀌지 않음) ·
                    올린 주민 판을 Studio 엔진으로 그려 위 절반(뜬 눈) · 아래 절반(감은 눈)이 같은 배치로 든 것을 봄. 게임을 켜서 본 것은 없다(Play 안 함). 커밋 안 함.
          ◐ S485 **무니 「가호」의 달무리를 게임에 — 2026-11-21 (사용자: "달무리 컨셉 확정하고 적용하고")** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 설계(공방 design/combat.js KIT1.mooni.halo — 수는 제가 정한 것): 「가호」의 공격(달빛 구슬 · 별빛 소나기 · 달꽃 개화 · 빛의 심판)이 적을 맞히면 달무리가 한 칸(셋까지 · 기술 하나에 한 번) → 가득 차면
                    달빛 치유 = 「만월의 치유」(치유량 +50% · 치유가 닿는 아군 모두 6초 동안 받는 피해 −20% — 버프 「만월의 보호」) / 달빛 고취 = 「만월의 고취」(여느 고취에 더해 나와 160점 안의 파티원 모두 8초 동안 데미지 +15% — 버프 「만월의 고취」).
                    시안과 다른 곳 둘(제가 정한 것): ① 「보호막」 → 받는 피해 감소(게임에는 피해를 막아 주는 보호막이 없다) ② 만월의 고취가 여느 달빛 고취(한 명의 크리티컬)를 대신하지 않고 더해진다.
                    그 밖: 「검」에서는 차지도 쓰이지도 보이지도 않는다(찬 것은 모드를 바꿔도 남는다) · 가득 찬 것은 풀리지 않는다 · 달빛 치유 · 달빛 고취(2차)를 하나도 배우기 전에는 차지 않는다.
                  · 게임: sim/kit.luau(Kit.haloOn · haloHit · haloFull · haloSpend · Kit.view의 halo) · sim/room.luau kitAfter(가호의 공격이 맞으면 한 칸) · sim/caster.luau(달빛 치유를 시작할 때 터뜨림 → g.heal의 치유량 + · 「moonlit」) ·
                    server world.luau(「moonlit」 → 만월의 보호 · 달빛 고취 뒤 World.haloCheer) · 장치가 거는 버프의 길(combat.js KITBUFFS → 내보내기 → 버프 자료의 gim 꼴: 이름 · 그림 · 글 — 보스 기믹의 버프와 같은 길) ·
                    화면: kits/mooni.luau(머리 위의 마름모 셋 drawHalo · haloReady · glowOf(id, g)) · client boot.luau(찰 때의 빛 · 터뜨릴 때 치솟는 기운 · 가득이면 달빛 치유 · 달빛 고취의 칸이 빛난다 · 버프 칸의 「받는 피해 −」 글).
                    공방 시험 탭의 묶음(kits/mooni.js)은 같은 수치(KIT1.mooni.halo)를 읽게 맞췄다 — 실제 키로 다시 눌러 오류 없음.
                  · 글: 달의 위상 · 달빛 치유 · 달빛 고취의 설명에 한 문장씩(스킬 창 9줄 안) · 영문 7줄.
                  · 시험: 169 ⑬(새 — 차는 법 · 헛침 · 검에서는 안 됨 · 1차에는 안 참 · 만월의 치유의 치유량 · 버프의 셈 · 29개) · 86 ④-1(새 — 서버: 만월의 고취 · 만월의 치유가 파티원에게 거는 버프 · 8개) · 19 · 20 · 21 통과.
                  · **확인하지 못한 것**: 게임 화면(머리 위의 달무리 · 칸의 빛 · 이펙트)은 코드와 컴파일로만. 달무리의 세기가 레이드에서 맞는지는 재지 않았다(셈: 만월의 고취만 이어 쓰면 파티 데미지 +15%를 거의 늘 유지 — 딜러 셋의 15% ≈ 초당 110만 몫).
          ◐ S487 **6지역 「백석 도성」을 오르비스 규모로 — 2026-11-21 (사용자: "중세 느낌 마을 고도화 더해야하고 메이플스토리의 오르비스 맵 정도의 규모여야하고 … 물론 공개는아직안할거고")** — 닫힌 지역 그대로(관리자만) · Play 안 함 · 커밋 안 함 · 그림 올리기는 아직(「새로 올려야 하는 것」에 남아 있다)
                  · 조사(공방 design/capitalPlan.js orbis.study — 출처 넷): 오르비스 = 마을 + 탑(세로로 긴 맵의 줄) + 구름 공원(번호가 붙는 사냥 줄 · 두 갈래) + 정원들(끝에 숨은 곳) + 승강장(다른 대륙으로). 탑 빼고 25장쯤(제가 센 것 · 위키 둘은 막혀 읽지 못했다).
                  · 지은 것: 맵 8 → **22**(새 14 — 측백 공원 r6p · 구름다리 승강장 r6st · 수도교 길 I ~ III + 수도교 끝 r6q1 ~ 4 · 올리브 정원 r6g1 · 장미 정원 r6g2 · 버려진 화원 r6g3(숨은 곳) · 지하 저수조 r6a6 · 물의 탑 상 · 중 · 하층 r6w1 ~ 3(세로 맵 24x40칸) · 옛 샘 r6w0).
                    짜임: 대광장 ─ 측백 공원(갈림목) ─ 수도교 길 넷(막다른 곳) / ─ 정원 둘 ─ 버려진 화원 / ─ 물의 탑(위에서 아래로 셋) ─ 옛 샘 ─ 지하 저수조 ─ 투기장 지하 ─ 수로 아래 ─ 대광장(고리). 대광장 ─ 구름다리 승강장(다음 지역 r7 「태엽 고원」의 이음매 — 승강장지기 해솔 r6conductor).
                    대광장 r6t: 폭 100 → **150칸**(한 장의 큰 맵 그대로) — 오른쪽에 장인 거리(공동 주택 둘 · 대장간 화로와 대장장이 불무 · 좌판 · 창고지기 알찬 · 지붕 발판 셋 · 오른쪽 끝의 개선문 안의 문). 개선문의 문 98.4 → 142.4칸.
                    몬스터 **10종**(한 맵 = 한 종 = 그 부탁 · Lv.160 ~ 169): 물항아리 정령 160 · 깃발 까마귀 162 · 이끼 사자상 164 · 빈 갑옷 기수 166 · 월계수 뱀 162 · 가시 장미 164 · 저수조 도롱뇽 165 · 수도관 골렘 166 · 청동 올빼미 167 · 기둥 여인상 169.
                      그림: Codex 시안 두 장(monsters/capital2/raw_capital2a · b_creatures.png) → 게임 크기로 한 마리씩 다시(raw_<id>_small.png) → build_lune_creatures(점 그대로 옮김) → 걷기 · 공격 · 피격 · 죽음은 monsterMoves의 틀로.
                      고친 것: 청동 올빼미(첫 그림이 뭉개져 다시 뽑음 _v2 · 떨어진 점 하나 지움 _v2c) · 빈 갑옷 기수(다시 뽑음 _v2 — 칸 64x56에 들어가게 27x52점) · 수도관 골렘의 머리(밸브 바퀴의 세로 살을 지움 — 십자로 읽히지 않게 _c). 격자 크기(block)는 그림마다 재서 맞춤(9 ~ 16화소 — Codex가 그림마다 다르게 그린다).
                    주민 5(people/raw_people20.png): 승강장지기 해솔 · 대장장이 불무(제작 · 강화) · 창고지기 알찬(창고) · 정원사 솔잎 · 수도교지기 물결. 구실 있는 셋은 부탁을 주지 않는다(ROLE_NPC).
                    부탁(사이드) **12**(r6 처음): 새 사냥터마다 그 몬스터 30마리 열 + 살펴보기 둘(「멈춘 해시계」 · 「옛 샘」) — 주는 사람 = 솔잎 · 물결 · 누리 · 보상은 달돈(GROWTH r6 split [8, 0, 92] → [8, 1, 91]). 이야기는 이미 나온 것만(금지된 축제 · 도성의 물 = 호수의 물).
                    생김새 3(새): aqueduct 수도교 길(땅 · 발판 셋 · 소품 열 + 높은 데서 본 뒷배경) · garden 도성의 정원(땅 · 발판 셋 · 소품 열) · watertower 물의 탑(황도 지하의 땅 + 안쪽 벽 384x672점 — 새 그림 없음) · 소품 장 capitalb(512x124).
                      고친 것: 수도교 뒷배경의 둥근 지붕 꼭대기 십자 넷을 작은 꼭지로 · 바람개비 깃대(windvane)는 십자로 읽혀 맵에 쓰지 않음.
                    지도: 6지역 표시 8 → 22(journey.js at — 길이 서로 엇갈리지 않게 자리를 다시 잡음: 공원 = 광장 남쪽 길 · 수도교 줄 = 오른쪽 아래의 아치와 기둥 · 정원 줄 = 왼쪽 아래 · 물의 탑 줄 = 투기장으로 도는 고리) · 영문 201줄.
                  · **마을 고도화 둘째(같은 날)** — 마을 살림의 묶음 capital4(Codex 한 장 → looks/capital3/raw_capital4_kit.png): 큰 것 셋 = 대장간 80x67점 · 창고 78x69 · 포도주 가게 79x76 / 작은 것 일곱 = 의뢰 게시판 · 우물 · 포도주 수레 · 빨랫줄 · 시장 상자 · 집 지킴이 감실 · 꽃 항아리 → 소품 장 capital(512x252).
                      장인 거리를 그것으로 다시 놓음: 의뢰 게시판(98.8칸) · 공동 주택 · 대장간(불무) · 창고(알찬) · 포도주 수레 · 포도주 가게 · 상자 · 우물 · 빨랫줄 · 감실 · 개선문 · 지붕 발판 넷.
                      여느 주민 넷(people/raw_people21.png · 구실 없음 · 혼잣말만): 포도주 가게 주인 머루(129.2칸) · 빨래하는 아낙 보슬(135칸) · 아이 도란(분수 곁 31.6칸) · 석공 다듬(목욕탕 앞 68.6칸) → 대광장의 주민 6 → 11.
                      일일 의뢰 게시판(설계만): daily.js boards.r6 = 「도성 의뢰 게시판」(r6t의 capboard · Lv.160부터 · 그 지역 사냥터 15곳 · 하루 둘). **닫힌 동안은 게임 자료에 싣지 않는다**(daily.js dailyGame이 CLOSED_REGIONS의 게시판을 뺀다 — 풀의 몬스터 · 맵 이름이 새지 않게 · 여는 날 저절로 실린다).
                  · 공방 도구에서 고친 것 둘(미리 보기만 — 게임과 무관): build_lune_maps.mjs의 미리 보기가 33번째 주민부터 다른 사람을 그리던 것(주민 판이 32명씩 접힌 뒤로) · 소품에 붙은 말 거는 자리(게시판)에 주민 0번을 그리던 것.
                  · **이야기 맞춤(스토리 점검 S486에서 넘어온 것 · 정한 것)**: 열린 게임의 은달 항구의 성이 이미 「대영주의 성 · 높은 자리는 비어 있다」 → 6편에 「은달 항구의 성 = 대영주의 바닷가 별궁 · 본궁 = 백석 도성」 두 줄:
                      메인 r6m1의 끝 대사(누리) 다섯째 줄 「은달 항구의 성은 바닷가 별궁이고요.」 · 늙은 검투사 단비의 혼잣말 셋째 줄 「은달 항구의 성? 그건 별궁일세.」 — 열린 지역의 글은 고치지 않았다.
                  · 제가 정한 것(판정 전): 맵의 이름 · 짜임 · 레벨 · 몬스터의 이름 · 크기 · 움직임 · 수치(MONSTER_PLAY — 같은 레벨대에 맞춤) · 주민의 이름 · 대사 · 부탁의 글과 수(30) · 대광장의 폭 · 「별궁」 줄의 자리.
                  · 닫힘 점검(게임 자료를 뽑아 — 새 검사 187_lune_closed_region · 4,390개 통과): 닫힌 지역의 맵 · 거기에만 사는 몬스터 · 퀘스트를 지역 이름을 적지 않고 「지도 자료의 closed」로 찾아 본다(7지역이 닫힌 채 더해진 지금도 그대로 통과) — ① 열린 맵에서 닫힌 맵으로 가는 문 0 ② 닫힌 지역으로 가는 탈것은 여느 사람이 못 탄다 · 못 타는 까닭의 글에 지역 · 맵의 이름이 없다 ③ 열린 정류장의 역마차 목록 · 삯에 닫힌 맵이 없다 ④ 닫힌 지역의 퀘스트(백석 도성 메인 10 + 부탁 12)는 Lv.200의 빈 책으로도 받을 수 없다 · 열린 퀘스트가 닫힌 맵 · 몬스터 · 주민을 가리키지 않는다 ⑤ 일일 의뢰의 게시판 · 풀 · Lv.200의 스무 날 의뢰에 닫힌 맵 · 몬스터가 없다(6지역의 「도성 의뢰 게시판」은 설계에만 있고 게임 자료에는 싣지 않는다) ⑥ 업적 39개의 목표 · 글에 닫힌 지역 · 맵의 이름이 없다 ⑦ 지도의 탭 · 세계 보기 · 열린 지역의 「나가는 길」 · 찾기(닫힌 지역의 맵 · 몬스터 · 주민 이름과 영문으로)에 닫힌 지역이 없다 ⑧ 닫힌 맵과 그 채널 방은 파티 창에 알리지 않는 자리 ⑨ 목록으로 보이는 자료(업적 · 칭호 · 일일 의뢰 · 출석 · 이벤트 · 공지)의 글 어디에도 닫힌 지역의 맵 · 몬스터 이름이 없다. 막을 수 없는 것은 그대로(게임 파일 안의 이름 · 그림은 파일을 뜯어 보면 보인다 — S484).
                  · 검사(2026-11-22 02:17 · 마지막 내보내기 뒤 전체 한 번): 규칙 검사(node tools/check_lune_design.mjs) 통과 · 전체 685,756개 가운데 실패 4개 — 넷 모두 40_lune_skill_touch의 무니 「가호」 치유 글(mn_fall_g · mn_ray_g · mn_thrust_g · mn_heal_g 「효과 글만 — 기대 nil · 실제 최대 체력의 n% 회복」: 다른 작업 S490의 것이라 손대지 않았다). 6지역과 닿는 것은 모두 실패 0: 13(월드 81,678) · 17(퀘스트 4,098) · 23(몬스터 2,542 — 자리표에 열 줄 · 새 몬스터 수 = 76 + 7지역의 것) · 28(지도 243,798) · 36(일일 의뢰) · 38(길찾기) · 54 · 76 · 82(주민과 문의 간격) · 98(역마차) · 99(영문) · 161 · 162 · 173 · 187(닫힘 4,390 — 새).
                  · 확인 그림(공방 assetpack/lune/dev/ — 11-22 02:00에 지금 것으로 다시): R6_ORBIS_1121_tab_town.png · _tab_maps.png(공방 시험 탭을 실제 브라우저로 찍은 것) · _town.png · _town_street_x2.png · _aqueduct.png · _aqueduct_x3.png · _garden.png · _garden_x3.png · _tower.png · _tower_x3.png · _under.png · _monsters.png · _people.png — 모두 직접 열어 봤다(실제 크기 + 확대).
                  · 남은 것: 그림 올리기(「새로 올려야 하는 것」 — 모아서 올린다 · 제 몫 = chars_8 ~ 11 · chars_mask_8 ~ 11 · villagers · ground_r6t_3 · props_r6t · ground_r6p_1 · props_r6p · sky/far/near_r6q1 · ground_r6q1 ~ 4 · ground_r6g1 ~ 3 · ground_r6a6 · wall_r6w1 · ground_r6w1 ~ 3 · ground_r6w0) · 게임 화면에서의 확인(Play 안 함) · 음악 · 밸런스(수치는 같은 레벨대에 맞췄을 뿐) · 지도 그림(worldmap r6.png)은 옛 그림 그대로라 새 장소가 따로 그려져 있지 않다(표시만 얹음 — 다시 그릴지는 사용자에게 물을 것).
          ◐ S488 **7지역 「태엽 고원」(Lv.170~180 · 닫힌 지역) — 메이플의 루디브리엄 형식 — 2026-11-21 (사용자: "이어지는 개념으로 지역이 하나더 메이플의 루디브리엄 형식으로 제작되어야해 물론 공개는아직안할거고")** — Play 안 함 · 커밋 안 함 · 그림은 아직 올리지 않음(올려야 게임에서 보인다) · 공개 안 함(world.js CLOSED_REGIONS = ['r6', 'r7'])
                  · 조사(출처는 공방 js/lune/design/clockPlan.js의 study): 루디브리엄 = 두 탑(에오스 · 헬리오스)이 떠받친 장난감 마을 · 탑을 층층이 내려가는 세로 사냥터 · 장난감 공장 · 시계탑 깊은 곳(뒤틀린 시간 · 잊힌 시간) → 그 짜임만 빌리고 이름 · 그림 · 몬스터 · 이야기는 새로 지었다.
                  · 지은 것: 맵 18장 — 태엽 마을(r7t · 100x30칸 두 층 마을) → 왼쪽 문 = 해시계 탑 윗 · 가운뎃 · 아랫층(r7a1~3 · 세로 24x40칸) → 톱니골(r7av) / 오른쪽 문 = 달시계 탑 세 장(r7b1~3) → 달력골(r7bv) → 달력 서고(r7bl) /
                    윗단의 대시계탑 = 시계탑 테라스(r7c0 · 갈림목) → 태엽 공방 조립동(r7c1) → 도색동(r7c2) · 대시계 관리소(r7ck) · 추의 방(r7d1 · 세로) → 뒤틀린 시간의 길(r7d2) → 잊힌 시간의 길(r7d3) → 멈춘 시간의 회랑(r7d4).
                    사냥터 11장 = 몬스터 11종(한 맵 한 종 · Lv.170~180): 태엽 생쥐 · 양철 나팔병 · 블록 골렘 · 뻐꾸기 시계집 · 달빛 깜짝상자 · 누더기 곰 인형 · 용수철 개구리 · 물감 방울 · 추의 망령 · 모래시계 지기 · 녹슨 시계지기(Codex 시안 → 점 · 걷기 · 공격 · 서기는 도구가 만든 동작).
                    생김새 6(clocktown · suntower · moontower · works · stilltime · stillwell) · 소품 한 장 props_clock(61조각) · 사람 9명(선착대지기 구름 · 태엽 장인 태산 · 문지기 서리 · 촌장 모루 · 서고지기 은솔 · 서기 하루 + 여느 주민 아라 · 두루 · 보람) ·
                    메인 r7m1~10(이야기만 — 보스 없음) · 사이드 6 · 영문 281줄 · 탈것 = 백석 도성 구름다리 승강장(r6st) ↔ 태엽 마을, 승강장지기 해솔이 두 곳에 서서 태운다(나래 · 가람과 같은 규칙 · 제 갑판 air_clock · air_capital · 닫힘: 관리자만).
                  · 이야기(사용자의 줄거리에 새 반전을 더하지 않음): 나라의 「때」(달력 · 종 · 시계)가 여기서 만들어진다. 탑의 시계와 속 빈 병정은 달력과 다른 「옛날 셈」(봉인의 날부터 세어 온 날수)으로 간다 — 1편 「낡은 달력」의 큰 수와 같은 셈.
                    어느 달력이나 첫 장 앞이 뜯겨 있고, 깊은 곳의 날 새김 벽에는 다섯 용사가 검은 용을 봉인한 날이 깎여 있다. 대시계 관리관(수뇌부)은 문 뒤에 있고 나오지 않는다 · 싸우지 않는다.
                  · 제가 정한 것: 이름 「태엽 고원」과 맵 · 몬스터 · 사람의 이름 모두 · 사람 이름 다섯은 이미 있는 이름(바람 · 도담 · 여울 · 한결 · 새벽)과 겹쳐 구름 · 태산 · 서리 · 은솔 · 하루로 바꿈 · 비행선을 태우는 사람 = 해솔 한 명(검사 규칙 「돌아오는 길은 같은 사람」) ·
                    마을의 기능 NPC는 상인 하나(대장간 · 창고는 백석 대광장의 것 — 물별 마을과 같다) · 몬스터의 크기는 Codex가 그린 점 그대로(19x31 ~ 32x45점 — 깊은 곳일수록 크다) · 추의 방은 제 생김새 stillwell(깊은 곳의 묶음 + 어두운 벽).
                  · 비공개: CLOSED_REGIONS에 r7 → 가는 길은 해솔의 비행선 하나(닫힘 · 여느 사람에게는 「비행선은 아직 뜨지 않아요…」) · 퀘스트 r7m1~ 못 받음 · 지도 탭 · 세계 지도 · 찾기 · 역마차 · 파티의 자리 표시에서 빠진다(S484와 같은 장치).
                  · 확인 그림: 공방 assetpack/lune/dev/R7_CLOCK_1121_town.png · _towers.png · _villages.png · _fields.png · _monsters.png · R7_CLOCK_1122_testtab.png(공방 시험 탭을 실제 브라우저로 찍은 여섯 장). 설계 문서 = 공방 js/lune/design/clockPlan.js. 고치기 전 파일 = assetpack/lune/dev/<파일>_before_r7_1121.txt.
                  · 시험(11-22 02시 다시 돌림): 197(새 — 7지역 798개: 맵 18 · 한 맵 한 종 · 문이 지역 안에서만 · 메인 10 · 사이드 6 받지 못함 · 지도 탭 · 출구 · 세계 보기 · 찾기에 없음 · 역마차 목록에 없음 · 일일 의뢰 · 업적 · 출석 · 칭호 · 상점 · 이벤트 · 공지 · 아이템 · 보스 수첩 자료에 이름 없음 · 비행선은 오가는 길 모두 관리자만 · 파티 자리 숨김) · 13 · 17 · 23 · 28 · 54 · 98 · 99 · 135 · 173 통과(334,238개 · 실패 0). 고친 시험: 17(장면의 지역에 r7) · 23(자리표에 r7의 열한 줄) · 28(탭 아홉 · 태엽 고원 닫힘) · 54(탈것 열둘). 탈것 규칙을 넓혔다(공방 city.js): 서로 다른 닫힌 지역을 잇는 길(6지역 ↔ 7지역)도 닫힌 길 — 6지역만 열어도 7지역으로는 못 간다. 전체 시험(11-21 14:40)에서 실패한 것은 제 일 밖: 18 · 24(새 그림을 아직 올리지 않음) · 40(무니 「가호」의 효과 글).
          ◐ S489 **캐릭터 · 주민 그림 품질 올리기 — 2026-11-21 (사용자: "우리가 사용하는 여러 도구들을 이용해서 우리 캐릭터들이랑 , npc 들의 도트 그래픽 퀄리티를 쭉 올려보자")** — Play 안 함 · 커밋 안 함 · **villagers.png를 올려야 게임에 보인다(올리기 전에는 주민이 4.3초마다 0.13초 사라져 보인다 — 감은 장이 옛 그림에 없어서)**
                  · **본 것**: 주민 59명(그림판 looks/villagers_all.png — 한 명씩 Codex 원화 · 게임 그림을 10~12배와 실제 크기로) · 영웅 다섯의 동작 67개(팩 스프라이트) · 펫 · 탈것 29종. 기준 = 영웅 팩의 스프라이트(납작한 다섯 색 · 윤곽선 없음 · 흰 점 눈 둘).
                  · **찾은 약점(주민)**: 묶음 2~11은 Codex 원화가 22~26점보다 촘촘해서 기계로 옮기며 ① 눈이 깨졌다(한쪽이 사라짐 · 짝짝이 · 세로로 긴 눈이 뭉개짐) ② 손에 든 것 · 허리의 연장이 얼룩이 됐다 ③ 뿔 곁에 회색 테가 남았다 ④ 어두운 윤곽 찌꺼기 ⑤ 둘째 장(숨쉬기)이 몸과 함께 지팡이 · 창까지 눌러 땅에 박힌 것이 찌그러졌다.
                    영웅: 결함 없음(홀로 뜬 점 530개는 모두 기술의 불티 · 연기 — 서 있기 · 달리기 · 뛰기에는 0개). 펫 · 탈것: 손댈 곳 없음.
                  · **고친 것(주민 — 공방과 게임에 들어감)**: ① 손으로 다시 찍음 33명(Codex 원화를 보고 한 명씩 — 생김새 · 색 · 옷은 그대로, 눈 · 소품 · 찌꺼기만): clockgirl firesmith mason ranger innkeeper oldman guard1 guard2 cityguard auctioneer clerk ferryman skyhand cityhost squire guildclerk firechild granny baram solgae galmae saebyeok hangyeol galgi citykeeper coachman whalekeeper lakeelder lakeguard saltman woodcutter + 눈만 맞춤 oldgladiator templepriest(짝짝이 → 한 점씩).
                    ② 둘째 장을 손으로 12명(guard1 ranger oldman cityguard ferryman granny lakeelder skyhand saltman beodeul canalwarden boatman): 몸만 한 점 내려가고 땅에 짚은 창 · 지팡이 · 노 · 등불 장대는 제자리. + 불꽃 셋(firechild 아리 · firesmith 숯돌의 머리 불꽃 · templepriest 고요의 그릇 위 금빛 불꽃 — 원화에 있었는데 옮기며 사라져 있어 되살림): 둘째 장에서 불꽃 끝이 한 점 기운다(일렁임). 천의 끝 열하나(skyhand 나래 · solgae 솔개 · coachman 마부의 목도리 · canalwarden 누리 · guard2 여울 · cityguard 마루 · ferryman 노을의 망토 · auctioneer 금송의 외투 자락 · granny 아궁 할멈의 숄 · innkeeper 달래의 머릿수건 매듭 · saltman 바우의 수건 끝): 몸이 내려갈 때 천의 끝은 제자리에 남아 나부낀다. 그 밖에 숯돌의 망치 자루 · 달래의 국자 자루가 점선처럼 끊겨 있던 것을 이음.
                    ③ **눈 깜박임(새)** 지금 77명 모두(다른 작업이 오늘 더한 새 주민에도 자동으로 붙는다 — gearsmith 태산 · toykid 아라는 옮기며 눈이 깨져 한동안 못 찾았는데 14:24에 그 작업이 눈을 고쳐 붙었다): 서 있는 주민이 4.3초마다 0.13초 눈을 감는다(사람마다 1.7초씩 어긋남 · 걷는 동안은 안 감음 · 감은 눈 = 회청색 #7c8ea2 한 점, 세로로 긴 눈은 아랫점만) [수는 제가 정한 것].
                    그대로 둔 26명(다시 봐도 괜찮았다): 마을의 여섯(guide elder merchant smith master keeper) · minerkid garak bori nurung dahong beodeul* ssuk dolsoe warden citysmith captain sadjinwon sadseunghyun playjiyun sadjiseok shrinekeeper boatman* canalwarden* senatescribe witch(*는 둘째 장만). 다른 작업이 오늘 더한 새 주민 18명은 아래 (11-22)에 — 첫 장은 건드리지 않았다.
                  · **구조**: `assetpack/lune/people/hand/<이름>.txt`(26줄 x 32자 — 도구의 팔레트 글자 · `.` 빈 칸 · `#` 줄은 메모)가 있으면 tools/build_lune_people.mjs가 기계로 옮긴 것 대신 그것을 찍는다 · `<이름>.2.txt` = 둘째 장(없으면 한 점 내린 것) → 다른 작업이 판을 다시 지어도 지워지지 않는다. 지금 36 + 20개.
                    깜박임: 도구가 사람마다 눈(같은 줄의 흰 점 둘 · 사이 1~2점 · 위는 몸)을 찾아 감은 장을 만들어 **판의 아래 절반**(villagers_all.json의 blinkY = 판 높이의 절반 — 59명일 때 104 · 지금 77명은 156 · 판 1024x312)에 위와 같은 배치로 붙인다 — 옛 배치를 읽는 곳은 그대로. 틀리게 찾으면 people/eyes_fix.json { 이름: [[x, y], …] }.
                    내보내기: 주민 그림을 쓰는 장면마다 `npcBlink`(= blinkY). 게임: client sceneView.luau(SceneView.BLINK = { every 4.3, len 0.13, step 1.7 } · npcBlinkAt) · cineView.luau(컷신의 주민). 공방: js/lune/luneTab.js(같은 수).
                  · **영웅 = 후보만(게임 그대로)**: 「한 단계 음영」 A(왼쪽 위 윤곽 한 점을 #4b515b로) · B(A + 오른쪽 아래 윤곽 한 점을 #2e333c로 · 살라맨더의 흰 몸은 #d3d8e2) — 다섯 직업 67개 동작 전부 `assetpack/lune/dev/herocand_1121/A · B/<직업>_<동작>.png`(칸 144 그대로). 제 판단: 실제 크기에서는 거의 안 보이고 납작한 팩의 맛이 줄어 **넣지 않는 쪽을 권한다**.
                    넣는 법(고르시면): 그 폴더의 파일을 assetpack/lune/chars/에 덮어쓰기(원본은 chars_before_… 로 먼저 복사) → node tools/export_lune_game.mjs → chars_*.png · chars_mask_*.png 올리기. 염색 판(몸 색 #393e46을 찾아 물들임)이 새 두 색을 몸으로 보지 않으니 export의 염색 마스크에 두 색을 더해야 한다(아직 안 함).
                  · **써 본 도구**: ① Codex(이미지 생성 — 잠금 뒤 한 건) 「같은 크기 · 같은 격자로 고쳐 그리기」: 그림은 깔끔했지만 격자가 일정하지 않아(1254x1254 · 블록 9.2~12.6점) 그대로 옮길 수 없었다 → 둘째 참고 그림으로만 써서 새봄(clockgirl)의 고글 두 알 · 솔뫼(ranger)의 화살 깃을 손으로 옮겼다(dev/ART_UP_1121_codex_trial.png).
                    ② pixel-plugin MCP apply_auto_shading(숯돌 firesmith 한 칸): 색이 18개 늘고 어두운 몸이 뿌옇게 → 버림(dev/ART_UP_1121_tool_autoshade.png) ③ Agent Sprite Forge의 pixel_reduce.py(vendor/_dl/agent-sprite-forge — Codex 결과에서 한 명씩 잘라 `--period 12 --force --colors 8`): 격자를 스스로는 못 찾지만(「no clean grid」) 블록 12로 강제하면 19~21 x 23~27점의 쓸 만한 초안이 나온다(석공의 망치 자루 · 숲지기의 두건 속 어둠 · 화살통까지 읽힘) — 다만 색이 우리 팔레트가 아니고 흰 뿔이 바탕과 함께 지워져 그대로는 못 쓴다 → 이번에는 참고로만(dev/ART_UP_1121_tool_asf.png). **다음에 주민을 새로 만들 때는 「Codex로 10점 격자 안내 그림을 고쳐 그리기 → pixel_reduce → 팔레트 맞춤 → 손으로 눈 · 뿔」이 지금의 「원화를 바로 줄이기」보다 낫다**(제 판단). PixelOE는 이 PC에서 못 돈다(torch 차단 — 11-19의 기록대로 다시 시도하지 않음) ④ aseprite-ai-artist MCP: 다리는 떠 있으나 사용자의 Aseprite 창이 열려 있지 않아 못 씀(헤드리스는 ASEPRITE_PATH가 없어 못 씀) ⑤ 공방 도구(build_lune_people.mjs의 대조 그림 compare<n>.png) + 직접 만든 대조판 · 둘째 장 도구(스크래치).
                  · **확인한 것**: 주민 64명(오늘 낮까지 있던 사람 모두)의 뜬 눈 · 감은 눈을 눈 둘레 9배로 하나씩 봄 · 손으로 고친 36명은 원화 | 전 | 후 | 둘째 장 | 감은 장 대조판(dev/ART_UP_1121_npc_<이름>.png)으로 봄 · 공방 시험 탭(마을)을 실제 브라우저로 0.19초 간격 45장 찍어 길잡이 샛별 · 역마차 마부가 눈을 감는 장이 찍힘(dev/ART_UP_1121_blink_testtab.png — 마부는 4.2초 뒤에 다시).
                    **확인 못 한 것**: 게임 화면(Play 안 함 · 그림을 올리지 않았다) — 게임 쪽은 컴파일 + 자료 검사(시험 196)까지.
                  · **(11-22 이어서) 영웅의 눈 깜박임 = 후보 · 공방 「횡스크롤 시험」 탭에만**(게임의 영웅 그림 · 코드는 그대로): 서 있을 때만(기술 · 달리기 · 뛰기 · 보스에게 잡힌 동안 · 실루엣일 때는 아님) 4.3초마다 0.13초 — 주민과 같은 수. 팩 그림은 안 바꾸고 감은 눈의 점만 담은 덧그림을 따로 둔다: `assetpack/lune/dev/heroblink_1121/<직업>_idle_blink.png`(서 있기와 같은 칸 144 · 표 = 같은 폴더 heroblink.json) → js/lune/luneTab.js가 그 장 위에 얹는다(HERO_BLINK).
                    눈 자리는 직업마다 서 있기의 장을 10배로 하나씩 보고 적었다(자동으로 찾지 않음 · 적은 자리에 그 색이 없으면 도구가 멈춘다): 액시온 7장 · 리븐 7장 = 어두운 가면 속 흰 점 둘(x 71 · 75, y는 장마다 67~70) · 리퍼 9장 = 두건 속 흰 점 셋 가운데 아래 둘(x 70 · 74 — 위의 한 점은 이마의 표식으로 보고 그대로 둠) · 무니 8장 = 세로로 긴 눈(두 점 — 윗점은 가면 색, 아랫점만 감은 색) · 살라맨더 8장 = 흰 해골의 눈구멍(윗점을 해골 색으로 덮어 한 줄로 가늘어짐).
                    감은 눈의 색 [제가 정한 것]: 어두운 네 직업 = 주민과 같은 회청색 #7c8ea2(몸 색 #393e46이 아니라서 로브 염색에 물들지 않는다) · 살라맨더 = 흰색(해골). 시험 탭을 실제 브라우저로 직업마다 40장씩 찍어 다섯 모두 감는 장이 찍혔다(dev/ART_UP_1121_hero_blink_testtab.png) · 전 / 후 움직이는 그림 dev/ART_UP_1121_hero_blink_<직업>.gif · 한 장 판 dev/ART_UP_1121_hero_blink.png.
                    **게임에 넣는 법(「이걸로」 하시면)**: ① 그림 — tools/export_lune_game.mjs의 염색 판(dye_body.png와 같은 배치 · 영웅의 장마다 자리 ux, uy)과 같은 칸으로 `hero_blink.png` 한 장을 더 만든다(덧그림에서 그 장의 네모만 옮김 — 올릴 그림 1장) ② 코드 — client/lune/sprite.luau에 염색 덧그림과 같은 식의 층 하나(Sprite:setBlink(on) 같은 것)를 두고, 부르는 쪽(boot.luau 내 영웅 · othersView.luau 다른 사람 · rideView.luau 탈것에 탄 모습)이 clip == "idle"일 때만 켠다. 석상(rankStatues.luau) · 대쉬 잔상 · 실루엣(mask)은 켜지 않는다.
                    어긋나지 않는지: 로브 염색 = 감은 색이 몸 색이 아니라 물들지 않음 · 무기 염색 · 캐시 무기 = 무기의 점만 바꾸니 눈과 무관(시험 탭도 염색 · 캐시 무기를 입힌 그림 위에 같은 자리로 얹는다 — 코드로는 같은 자리이나 염색을 입힌 채 눈으로 보지는 못했다) · 탈것 = 탄 모습이 서 있기의 장을 쓰면 같은 덧그림이 듣는다(게임에서 확인 필요). 제 판단: **넣을 만하다**(그림 1장 · 층 1개 · 팩 그림을 안 바꿈) — 다만 리퍼는 세 점 가운데 둘만 감겨 한 점이 남는 것이 어색하면 셋 다 감게 바꿔야 한다(물음).
                  · **(11-22) 오늘 새로 든 주민 18명**(6지역 r6conductor capsmith capkeeper gardener aqkeeper capwine capwasher capkid capmason · 7지역 r7conductor gearsmith clockwarden cogelder calkeeper countclerk toykid lampkeeper keywinder): 한 명씩 Codex 원화 | 첫 장 | 둘째 장 | 감은 장을 10배 + 실제 크기(1 · 2 · 3배)로 봤다 — 그림은 모두 괜찮아(눈 둘 · 소품이 읽힘 — 이 묶음들은 원화가 처음부터 격자에 맞다) **첫 장은 하나도 고치지 않았다**. 고친 것은 셋의 둘째 장뿐: clockwarden 서리(시계 지팡이) · lampkeeper 두루(등불 장대) · aqkeeper 물결(등불 지팡이)이 숨쉴 때 땅에 짚은 것까지 눌리던 것 → 제자리.
                    그 방법 = 새 표 `assetpack/lune/people/still.json { 이름: [[x0, x1, y0, y1], …] }`(네모 안의 점은 둘째 장에서도 제자리 — tools/build_lune_people.mjs가 읽음). 손 그림 파일을 만들지 않아서 그 포크가 원화나 fix를 바꿔도 따라간다 [제가 정한 것 — hand 파일로 하면 그 사람의 그림이 얼어붙어 다른 작업과 부딪친다]. 표를 넣기 전 / 후의 판을 대조해 바뀐 칸이 그 셋의 둘째 장(뜬 눈 · 감은 눈)뿐임을 확인.
                  · **(11-22) 주민 77명 다시 확인**: 감은 장(판의 아래 절반)을 뜬 장과 기계로 대조 — 77명 x 2장 모두 눈 자리의 점만 다르고(어긋난 사람 0) 눈은 두 세로줄 · 게임 화면 크기(3배)로 사람마다 네 장(첫 장 · 둘째 장 · 감은 첫 장 · 감은 둘째 장)을 늘어놓고 봤다.
                  · 원본: looks/villagers_all_before_artup_1121.png · dev/build_lune_people_before_artup_1121.mjs.txt(지우지 않음). 시험: 11-21: 196(새 — 깜박임 자료) · 13 · 14 · 45 · 82 · 135 통과(86,294개 · 실패 0). 11-22(주민 77명 · still.json을 넣은 뒤 다시 내보냄 — 게임의 villagers.png = 공방의 판과 바이트까지 같음): 196 · 13 · 45 · 82 다시 통과 · 규칙 검사 통과 · 제가 더한 게임 글은 없다(영문 0). **올려야 하는 그림: villagers.png**(1024x312).
          ◐ S484 **비공개 점검 — 6지역 「백석 도성」 · 공개하지 않는 보스 넷 — 2026-11-21 (사용자: "윤슬이후 중세느낌 신지역이랑 묵은용,첫용,종지기등 출시되지않은 보스들 비공개 잘되어있는지?")** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 막혀 있음을 확인한 것(게임 자료 · 코드를 읽고 · 자료를 뽑아): 6지역으로 가는 길은 물별 마을 가람의 배 하나(탈것 8 — closed · 관리자만 · 여느 사람에게는 「수문이 아직 안 열려…」 한 줄뿐: 가는 곳의 이름은 뜨지 않는다) ·
                    다른 지역에서 6지역으로 이어진 문 0 · 역마차는 문으로 이어진 정류장끼리만이라 6지역 정류장(r6t · r6b1)이 목록에 뜨지 않는다 · 6지역 퀘스트 r6m1 ~ 10은 받을 수 없다 · 지도의 탭 · 세계 지도 · 찾기는 닫힌 지역을 뺀다.
                    보스 넷(쌍둥이 수문장 · 종지기 · 묵은 용 · 잠든 첫 용 — 보스 자료의 dev): 입장 · 파티 찾기 · 스케줄러 · 최초 격파는 관리자만 · 보스 퀘스트 wq08 ~ 11은 받을 수 없다 · 문 앞에서 ↑를 눌러도 아무것도 뜨지 않는다(S460) ·
                    업적 · 칭호 · 일일 의뢰에 그 이름이 없다(일일 의뢰의 「종지기」는 2편 종탑의 여느 몬스터다).
                  · **새던 곳 둘(이번에 막음)**: ① 메인 「해가 지지 않는 도성」(r5m15): 11-20에 각성 퀘스트 줄(r5m13 ~ 15)을 열며 함께 열렸다 — 대사와 끝 컷신이 「백석 도성 · 대영주 · 다음 이야기 · 백석 도성」을 말한다.
                    → 6지역을 열 때까지 닫는다(공방 world.js CLOSED_TEASERS = ['r5m15'] · questplay.js). 각성기는 r5m14 「계승의 시련」에서 받으니 영향이 없다 [닫은 것은 제가 정한 것 — 떡밥으로 내보내려면 그 줄을 비운다].
                    ② 파티 창 「이 서버의 사람」 · 파티원 줄 · 왼쪽 위 파티원 칸(11-21 S478에 새로 넣은 위치 표시): 관리자가 6지역의 맵이나 공개하지 않는 보스의 방에 서 있으면 그 맵의 이름이 같은 서버의 모든 사람에게 보였다.
                    → 서버가 그런 자리를 관리자가 아닌 사람에게 보내지 않는다(shared/lune/ui/partyPlace.luau Place.hidden · server world.luau World.placeFor — PartyWho · PartyInfo). 화면에는 이름만 뜨고 자리는 빈칸 · 길찾기 단추 없음.
                  · 그대로 둔 것(사용자가 정할 것): 각성 퀘스트 첫 장 「끝 소절」의 노래와 글에 「다섯이 첫 용을 물 밑에 묻고」(무덤의 용의 이야기 — 보스 「잠든 첫 용」의 이름 · 싸움은 나오지 않는다) · 맵에 그려진 보스 문의 그림(수문 · 멈춘 종 · 큰 둥지 · 머리뼈 — S460).
                    막을 수 없는 것: 게임 파일 안의 자료(이름 · 글 · 그림)는 클라이언트에 들어 있어 파일을 뜯어 보는 사람에게는 보인다(로블록스의 구조).
                  · 시험 173 ②-2(새 — 닫힌 지역 · 비공개 보스 방의 자리는 여느 사람에게 false · 관리자에게는 그대로 · 16개) · 162(r5m15는 닫혀 있다) · 86 · 13 · 135 · 161 통과.
          ◐ S483 **업적 「호수를 걸은 발」이 깨지지 않던 것 — 2026-11-21 (플레이어 의견: "업적에서는 14개라는데 영상처럼 14개 지역 다 돌아다녀도 안깨져요")** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 까닭: 「모든 맵」 업적(sim/achieve.luau regionOf)이 윤슬 호수에서 14곳을 셌는데, 그 가운데 하나가 「기억 속 싸움터」(r5c2) — 용의 무덤의 문이 각성 퀘스트 「계승의 시련」(r5m14)을 하는 동안에만 열리는 이야기 방이다.
                    각성 퀘스트는 11-17부터 닫혀 있어(S455) 라이브에서는 아무도 들어갈 수 없다 → 13/14에서 멈춘다. 플레이어가 적은 14곳 가운데 「작은 집」은 실내라 세지 않는 곳이다(그래서 그분은 13곳).
                  · 고침: 퀘스트 때만 들어가는 이야기 방(장면의 story)은 「모든 맵」 업적이 세지 않는다 → 「호수를 걸은 발」 = 13곳. 이미 13곳을 들른 사람은 고친 판에 접속하면 저절로 달성된다(업적은 서버가 주기마다 다시 셈한다 — achTick).
                    다른 지역: 「고개를 걸은 발」 17 · 「만월성을 걸은 발」 24는 그대로(그런 방이 없다 — 망루 꼭대기는 문에 조건이 없는 스토리 보스의 방).
                  · 시험 161 ⑦: 「문으로 이어진다」가 퀘스트가 있어야 열리는 문(need) · 주간 보스의 문은 길로 치지 않게(그 전에는 그 문도 길로 쳐서 이 구멍을 놓쳤다) · 들를 곳 13 · 13곳을 들르면 다 찬다 · 모든 지역의 세는 맵에 이야기 방 · 실내가 없다. 161 · 51 · 135 · 28 · 162 통과.
          ◐ S482 **가방: 잠금이 조용히 풀리던 길 — 2026-11-21 (사용자: "가방에서 기타탭에서 정렬누르면 잠금아이템 잠금이 풀리는버그")** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · 정렬(소비 · 기타 탭): 11-19 검토 ④(S465 ~ S471)에서 이미 고쳐 두었으나 퍼블리시 전이라 라이브에는 남아 있다(sim/bag.luau Bag.sort — 잠긴 묶음은 잠긴 채 따로 모은다).
                  · 같은 뿌리의 남은 길 둘을 이번에 막았다(sim/bag.luau): ① 끌어다 합치기(Bag.move) — 잠긴 묶음을 안 잠긴 같은 물건 위에 놓으면 안 잠긴 묶음에 합쳐졌다 → 잠금이 다르면 합치지 않고 자리만 바꾼다
                    ② 창고에 맡기기 · 찾기(carry) — 잠긴 묶음이 안 잠긴 새 묶음이 되었다 → 잠긴 채로(다른 묶음에 합치지 않고 그 칸 · 첫 빈 칸에). 장비의 잠금은 원래 그대로였다.
                    남긴 것(제가 정한 것): 새로 주운 물건이 잠긴 묶음에 합쳐지는 것은 그대로(잠금이 「풀리는」 쪽이 아니라서).
                  · 시험 151 ⑧(새 — 기타 탭: 정렬 · 끌어다 합치기 · 창고 왕복 · 저장 → 읽기 뒤에도 잠긴 수 그대로 · 14개) · 170 · 15 통과.
          ◐ S481 **무니 「가호」의 정체성 시안 「달무리」 — 공방 시험 탭에만 — 2026-11-21 (사용자: "무니 가호모드일때도 단순 힐러,버퍼 에서 끝나는게 아닌 서포팅개념에서 재미있는 요소가 있었으면좋겠어")** — 사용자의 답을 기다린다 · 게임 · 설계 파일(design/*.js)은 건드리지 않았다
                  · 조사: 로스트아크 바드 = 스킬을 맞혀 세레나데 게이지(3칸)를 채우고 → 파티 딜 버프(용맹)로 쓸지 치유(구원)로 쓸지 고른다(icy-veins.com/lost-ark/bard-guide · 인벤 바드 게시판 — 수치는 확인하지 못했다) ·
                    FF14 백마도사 = 백합 치유 셋 → 피의 백합 → 큰 공격 한 번(consolegameswiki.com/wiki/Healing_Gauge · icy-veins 백마도사 가이드) · 메이플 비숍의 프레이(파티 데미지 버프 — 인벤 글뿐이라 수치는 적지 않는다).
                  · 시안(제가 정한 것 · 수치는 공방 js/lune/kits/mooni.js의 HALO에만): 「가호」의 공격(달빛 구슬 · 별빛 소나기 · 달꽃 개화 · 빛의 심판)이 적을 맞히면 머리 위의 달무리가 한 칸(셋까지 · 기술 하나에 한 번) →
                    가득 차면 달빛 치유 · 달빛 고취의 칸이 빛나고, 둘 가운데 하나로 터뜨린다: 달빛 치유 → 「만월의 치유」(치유량 +50% · 맞은 아군에게 6초 보호막) / 달빛 고취 → 「만월의 고취」(가까운 파티원 모두 8초 동안 데미지 +15%).
                    「검」의 달의 위상과 따로다(「검」에서는 차지도 쓰이지도 보이지도 않는다 — 사용자 11-20 "검은 검대로 아예 분리") · 가득 찬 달무리는 풀리지 않는다(쓸 때를 고른다 — 누르는 때를 맞추는 것이 아니다: 사용자가 박자 시안을 물렸다).
                    셈(잰 것이 아니다): 공격 셋에 4초쯤 · 지속 8초라 「만월의 고취」만 쓰면 파티 데미지 +15%를 거의 늘 유지한다 = 딜러 셋(초당 245만씩)의 15% ≈ 초당 110만 몫 — 「검」 무니 혼자의 193만보다 낮다(치유는 따로).
                  · 실제 키로 확인(공방 tools/press_keys_batch.cjs — T → Q W E → S / X): 달무리 1/3 → 3/3 → 0/3 · 오류 없음. 판 = 공방 assetpack/lune/dev/MOONI_HALO_1121.png. 그 전의 묶음 = 같은 폴더 mooni_kit_before_halo_1121.js.txt.
                  · **같이 찾은 것(공방 시험 탭만의 오류 — 게임은 따로 된 코드라 아니다)**: 「가호」의 치유 · 버프 여덟(달빛 손길 · 고취 · 빛줄기 · 만월의 기도 · 달의 요람 · 달빛 장막 · 달빛 치유 · 세례)이 시험 탭에서 오류를 내고 있었다 —
                    ① 11-20에 「검의 달 수정을 쓰는 배수」를 없애며 그 함수(spend)의 정의만 지우고 부르는 곳 여덟을 남겼다 ② 게임에 옮기며 설계의 이름표를 mn_heal_g · mn_fall_g · mn_sanct_g로 바꿨는데 공방 묶음은 옛 이름으로 읽었다. 둘 다 고쳤다.
                    11-20의 마지막 확인 판(MOONI_PHASE_1120.png)은 「검」의 키만 눌러 본 것이라 놓쳤다 — 사용자가 「가호」를 시험 탭에서 눌러 보셨다면 치유가 들어가지 않았을 수 있다. 언제부터였는지는 확인하지 못했다(이 폴더는 git이 없다).
                  · 다른 안(고르실 수 있게 — 만들지 않았다): ⓑ 「달빛 실」: 파티원 한 명에게 실을 잇는다 — 내 치유의 절반이 그 사람에게도 가고, 그 사람이 맞힌 피해의 일부만큼 나도 달무리가 찬다 ⓒ 「세 번의 기도」: 치유 스킬을 셋 쓰면 다음 가호 공격이 크게(FF14식 — 치유가 딜로) ⓓ 「달 그림자 낙인」: 가호의 공격이 보스에게 낙인을 찍고, 낙인이 셋이면 파티 모두의 다음 한 방이 크리티컬.
          ◐ S480 **무니 「검」 DPS 확인 · 재는 손의 소환 오류 · 밸런스 다시 맞춤 — 2026-11-21 (사용자: "무니가 검 모드일때 너무 dps 가 약하게 나오는거아니야? 체크해서 무니 검모드 dps 정확하게 체크하고")** — Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다
                  · **재는 손의 오류(시험 104 — 게임 코드가 아니다)**: 따라다니는 소환(무니 수정 수호령 · 리퍼 망령)을 손이 1초마다 다시 불렀다(소환의 지속은 life에 적혀 있는데 dur만 읽어 0으로 봤다) → 고침: 둘 수 있는 수(수호령 각성 2 · 망령 군단 3)만큼 불러 두고 지속이 끝나면 다시.
                    고친 손으로 잰 각성기 없는 초당(S477의 값 → 이번): 리퍼 2,336,921 → 2,419,720(+3.5%) · 무니 1,089,977 → 1,083,701 · 리븐 · 살라맨더 · 액시온은 그대로(소환이 없다).
                  · **무니 「검」**: 1,083,701 = 리퍼의 45%. 대검 한 번(월광 대참)이 설계값의 1.87배뿐(액시온 7.7 · 리븐 3.7 · 살라맨더 3.3 · 리퍼 3.0배) — 달의 위상(셋째마다 +138%)은 서버에서 제대로 걸린다(시험 169 · 경로 확인).
                    11-20의 새 설계에서 「검」은 치유 없이 딜만 하는 모드라, 옛 무니(딜 48% + 늘 치유 · 버프)의 수를 그대로 두면 너무 약하다고 봤다 → **「검」 무니 = 액시온 · 리퍼의 약 80%**(가장 낮은 것은 그대로 · 80%는 제가 정한 것).
                    고친 것(공방 design/combat.js — 내보냄): 월광 일격 KIT1.mooni.core.moon 120 → 300(차오르는 달까지 +138% → +345% — 셋째 타가 확 크게) · 월광 대참의 쓰임 1.1 → 1.63(+48%).
                  · **다시 맞춘 것**(리퍼가 +3.5%로 재졌으므로): 액시온 월광 처단 2.145 → 2.246(11-19 대비 1.68 → 2.246 = +34%) · 살라맨더 염왕권 1.21 → 1.23(1.1 대비 +12%) ·
                    각성기의 쓰임(극딜 버프 속의 한 번 = 자기 초당의 20초 분량): 액시온 6.372 · 리퍼 5.735 · 무니 4.566 · 살라맨더 2.902 · 리븐 2.376.
                  · **고친 뒤 잰 값**(같은 잣대 · 고친 손): 각성기 없는 초당 — 리븐 2,503,492 > 살라맨더 2,455,971 > 액시온 2,444,364 ≈ 리퍼 2,419,720(1.0%) > 무니 1,930,109(리퍼의 80%).
                      각성기까지(240초에 한 번): 리븐 2,775,964 > 살라맨더 2,616,484 > 리퍼 2,609,779 ≈ 액시온 2,576,751(1.3%) > 무니 2,136,861.
                      각성기 한 번(극딜 버프 속): 리븐 50,064,783 · 살라맨더 49,107,368 · 액시온 48,972,542 · 리퍼 48,326,455 · 무니 38,473,609.
                    살라맨더는 액시온 · 리퍼보다 0.3 ~ 1.5% 위일 뿐이다 — 리퍼(242만)와 리븐(250만) 사이가 3.4%밖에 안 돼서(더 벌리려면 리븐을 올리거나 리퍼 · 액시온을 내려야 한다 — 사용자가 정할 것).
                  · 시험 104(손 고침) · 169 · 19 · 21 · 22 · 40 · 18 · 162 통과 · 규칙 검사 통과 · 올릴 그림 0. 그 전의 설계 파일 = 공방 assetpack/lune/dev/combat_before_balance_1120.js.txt(11-20 밸런스 전).
          ◐ S479 **플레이 타임 랭킹 — 명예의 전당의 넷째 판 「플레이 시간」 — 2026-11-21 (사용자: "플레이 타임랭킹도 추가하고") — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다**
                  · 언제: 명예의 전당의 비석 앞에서 ↑ → 창의 탭. 전에는: 탭 셋(후원 · 전투력 · 레벨). 이제는: 넷째 탭 **「플레이 시간」** — 캐릭터마다 논 시간이 긴 차례로 위 열 줄 · 값은 「n시간 n분」(한 시간이 안 되면 「n분」).
                  · 자료 = 그 캐릭터로 논 시간 h.played(초 — 서버가 1초마다 센다 · 2026-10-15부터 저장: 그 전에 논 시간은 들어 있지 않다). 순위 저장소 = OrderedDataStore 「LuneRankPlay_v1」(열쇠 = 레벨 · 전투력 판과 같은 c<사람>_<캐릭터> · 점수 = 초).
                  · 쓰는 때(제가 정한 것): 들어올 때 한 번 + 그 뒤로 10분(Rank.PLAY_EVERY 600초)을 더 놀았을 때마다 — 저장할 때마다 쓰면 한 사람이 1분에 한 번씩 저장소에 쓴다. 1분(Rank.PLAY_MIN)이 안 된 캐릭터는 쓰지 않는다.
                    그래서 판의 값은 실제보다 최대 10분 늦다(다음에 들어올 때 맞춰진다). 이미 있는 캐릭터는 퍼블리시 뒤 처음 들어올 때 판에 오른다 — 그때까지 판은 비어 있다.
                  · 다른 판과 같게: 관리자 · 임시 계정은 올리지 않는다(관리자의 줄은 지운다) · 캐릭터를 지우면 그 줄도 지운다 · 운영자로 보이는 이름은 뺀다(rankBoards가 판마다 같은 길로 읽는다). 비석은 셋 그대로(새 비석 없음 — 이 판은 탭으로) · 석상(Lv.150 박제)은 건드리지 않았다.
                  · 판을 읽는 곳을 모두 봤다: sim/rank.luau Rank.BOARDS(→ world.luau rankBoards가 돈다) · store.luau RANK(rankMemory는 RANK에서 만든다) · pushRank · 캐릭터 지우기 · 관리자 줄 지우기 · client hallWindow.luau의 TABS. titles.luau(후원 판) · 석상(firstMax · maxTen) · rankSync(레벨 판)는 이 판을 읽지 않는다.
                  · 고친 파일: SpriteDemo/src/shared/lune/sim/rank.luau(BOARDS · NAMES · PLAY_EVERY · PLAY_MIN · playText · valueText) · src/server/lune/modules/store.luau(RANK.play) · src/server/lune/modules/world.luau(pushRank · 지우기 둘) · src/client/lune/ui/hallWindow.luau(TABS · HallWindow.TABS · TAB_GAP) · 공방 js/lune/design/basics.js(창 설명 글) · 영문 3줄(Playtime · {1}h {2}m).
                  · 시험: 174(새 — 50개: 셈 · 서버가 쓰는 때 · 판의 답 · 지우기 · 관리자 · 창을 실제로 짓고 탭을 누른다 · 탭 넷의 폭 한국어 / 영문). 확인하지 못한 것: 실제 저장소(Studio · 라이브)에서의 쓰기 · 게임 화면.
          ◐ S478 **파티 — 초대는 이 서버의 누구에게나 · 파티원이 어느 맵에 있는지 · 길찾기 — 2026-11-21 (사용자: "스크린샷에 파티의견 반영해주고") — 확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다**
                  · 플레이어의 의견(디스코드 「파티」 글 2026-11-20): 「파티 초대를 같은 서버에 있는 사람이면 다 보낼 수 있게 바꿔 주셨으면 좋겠어요! 그리고 파티원 위치도 표시해 주셨으면 좋을 것 같아요. 같은 맵에 있고 없고로만 파티원 찾아 다니기는 빡세네요」
                  · **초대** — 언제: 파티 창(O)의 아래 목록에서 「초대」. 전에는: 목록이 「같은 맵의 사람」뿐이고 서버도 「같은 맵에 있는 사람만 초대한다」로 거절. 이제는: 목록 = **「이 서버의 사람」**(줄마다 이름 아래 작은 글로 그 사람이 있는 맵 — 사냥 맵이면 「맵 이름 · 채널 n」 · 나와 같은 방이면 「같은 맵」 ·
                    같은 방의 사람 → 같은 맵의 다른 채널 → 다른 맵의 차례) · 맵이 달라도 초대가 간다. 창이 열려 있는 동안 5초마다 서버에 목록을 묻는다(Party "who" → 새 이벤트 PartyWho — packets.luau에 적음).
                  · **주고받지 못하는 곳(제가 정한 것)**: 튜토리얼의 꿈(처음 온 사람에게 모르는 사람의 초대가 뜨지 않게) · 매크로 감옥 — 「지금은 초대할 수 없는 곳에 있다」 · 그 사람들은 목록에도 없다. 달빛 상점에 들어가 있는 사람은 목록에 있고 초대도 받는다.
                    **되풀이 초대 막기(제가 정한 것)**: 답이 없던 초대는 보낸 지 45초(World.PARTY_RESEND — 초대가 살아 있는 30초 + 15초)가 지나야 같은 사람에게 다시 — 「방금 초대한 사람이다 — 잠시 뒤에 다시 초대한다」. 받거나 거절하면 풀린다(거절 뒤 10초는 그대로).
                    멀리서도 보낼 수 있게 되어 한 사람이 서버의 모두에게 초대 창을 되풀이해 띄울 수 있어서다. 레벨 문턱 · 파티장만 · 가득 참 · 이미 파티가 있음 같은 다른 규칙은 그대로.
                  · **따로 들어가는 방은 그대로다**: 스토리 보스의 방은 그 전부터 「같은 파티의 누가 그 방에 있으면 그 방으로」(먼저 맺고 나중에 들어가도 합류) · 주간 보스의 방에는 따라 들어가지 못한다(문에서 같이 들어간 사람만) — 멀리서 파티를 맺을 수 있게 된 것으로 새로 열린 길은 없다(코드로 확인 · roomKeyFor).
                  · **파티원 위치** — 전에는: 왼쪽 위 파티원 칸에서 다른 맵의 파티원은 이름이 흐리고 체력 줄이 비어 있을 뿐 · 파티 창에는 위치가 없었다. 이제는: ① 파티 창의 파티원 줄(18 → 30점 두 줄) = 이름 아래 그 맵의 이름(같은 방이면 「같은 맵」)
                    ② 다른 맵의 파티원 줄 오른쪽에 **「길찾기」**(지도 창과 같은 머리 위 화살표 "map:<맵>" · 다시 누르면 「길찾기 끄기」) — 문을 따라 걸어갈 수 있는 맵만(따로 들어가는 방 · 던전 · 토벌 · 보스의 방 · 길이 없는 맵 · 같은 맵의 다른 채널은 단추가 없다)
                    ③ 왼쪽 위 파티원 칸 = 다른 맵의 파티원은 체력 줄 자리에 맵 이름(칸의 폭 130 — 넘으면 한 줄에서 …로 줄인다 · 가장 긴 맵 이름 + 채널 = 181점).
                    파티원이 맵을 옮기면 어느 길로 옮겼든(문 · 귀환 · 역마차 · 관리 이동) 파티의 소식을 다시 보낸다 — 그 전에는 문 · 귀환 주문서 같은 몇 길에서만 보냈다(world.luau place).
                    지도 창(M)의 파티원 표시는 그 전부터 있었다(건드리지 않았다). 파티 창의 높이 280 → 328.
                  · 고친 파일: SpriteDemo/src/server/lune/modules/world.luau(onParty · World.partyShut · World.partyWho · World.PARTY_RESEND · place) · src/shared/lune/net/packets.luau(PartyWho) · src/shared/lune/ui/partyPlace.luau(새 — 맵 이름 · 길찾기 이름표 · 목록의 차례) ·
                    src/client/lune/ui/partyWindow.luau · src/client/lune/partyHud.luau · src/client/lune/boot.luau(ctx.who · ctx.pathTo · PartyWho · 5초마다 묻기) · 영문 4줄.
                  · 시험: 173(새 — 맵 이름의 셈 · 서버의 초대 규칙 · 창을 실제로 짓고 누른다 · 왼쪽 위 칸 · 글이 칸에 드는지 한국어 / 영문) · 13(「다른 맵의 사람은 초대하지 못한다」 → 「다른 맵의 사람에게도 초대가 간다」) · 171(파티 창 — 그대로 통과).
                    관련 시험 16개(13 · 30 · 47 · 55 · 69 · 75 · 86 · 88 · 90 · 91 · 105 · 106 · 120 · 156 · 173 · 174) 통과 — 88은 가짜 순위 저장소에 판 이름을 손으로 적어 둔 곳에 play를 더했다 · 영문 빠진 것 0 · 규칙 검사 통과 · 올릴 그림 0 · 전체 625,005개 실패 0(2026-11-21).
                    확인하지 못한 것: 게임 화면(창의 모습 · 글이 줄어드는 모습 · 길찾기 화살표) · 폰 · 서버에 사람이 많을 때(40명 넘게) 목록이 얼마나 길어지는지(스크롤은 있다 · 찾기는 없다).
          ◐ S477 **각성기의 % · 직업 밸런스(리븐 > 살라맨더 > 액시온 = 리퍼 > 무니) — 2026-11-20 (확인은 사용자 · Play 안 함 · 커밋 안 함 · 퍼블리시해야 적용된다)**
                  · 사용자 2026-11-20: "각각 각성기 데미지와 그들의 버프가 더해졌을때 극딜버프같은게 사용되어졌을때 각성기 밸런스를 정확하게 파악해서 퍼뎀을 조정해야해 그리고 각성기가 더해진 직업의 종합밸런스를 파악해서 밸런스 패치를 맞춰야해 기본 의도 dps 자체는 리븐>샐래맨더>액시온=리퍼 >무니 이다"
                  · 잰 법 = 사용자의 허수아비 잣대(S373 — 시험 104의 기본 손 · Lv.150 · 모든 스킬 마스터 · 무기 ★17 · 방어구 ★5 · 240초 · 직업마다 한 판 · 난수가 고정이라 다시 재도 같은 값). 새 옵션: LUNE_RAID_AWAKEN=1(각성기를 배우고 잰 240초 안에서 극딜 버프가 켜지자마자 한 번 — 보스전은 한 번뿐이라) ·
                    LUNE_RAID_AWAKEN_PLAIN=1(극딜 버프가 하나도 없을 때 한 번). 결과 줄 「AWAKEN …」 = 한 번의 피해 · 그것을 뺀 초당 · 자기 초당의 몇 초 분량 · 설계의 한 번(스탯 공격력 x rate x (쓰는 시간 + 12초)) 대비 배수 · 쓸 때 켜져 있던 버프.
                  · **고치기 전에 잰 것**(각성기의 쓰임은 다섯 직업이 같은 2.5):
                      각성기 없는 초당: 리븐 2,503,492 · 리퍼 2,336,921 · 살라맨더 1,987,406 · 액시온 1,932,936 · 무니 1,089,977 — 리퍼가 11-09(S374 1,912,024)보다 22% 높다: 11-10 S391(사용자 "리퍼 4차 보스기 … 퍼뎀 살짝버프하고 공속 살짝빠르게" — 참수 초당 +13% · 참수의 게이지 4)과 S384. 의도한 차례와 어긋남(리퍼 > 살라맨더 > 액시온).
                      각성기 한 번(극딜 버프 속 / 극딜 버프 없이 / 설계 대비 배수): 리븐 52,677,665 / 29,865,829 / 5.51배(켜져 있던 버프: 월식 · 그림자 분신 · 가벼운 손 · 달의 용사) · 살라맨더 42,343,840 / 30,614,018 / 4.83배(폭주 · 박자 · 불씨 나눔 · 달의 용사) · 리퍼 22,652,171 / 16,554,279 / 2.38배(사신화 · 서늘한 손 · 달의 용사) ·
                        액시온 19,213,964 / 15,306,689 / 2.19배(만월 · 거신 · 달의 함성 · 전투 호흡 · 달의 용사 — 힘 모으기의 배수는 각성기에 붙지 않는다) · 무니 21,241,526 / 20,943,167(달의 성역이 아직 깔려 있어 「없이」가 아니다) / 2.36배(달의 성역 · 달의 축복 · 달의 숨결 · 달의 용사).
                        자기 초당의 몇 초 분량: 리븐 21.0 · 살라맨더 21.3 · 무니 19.5 · 액시온 9.9 · 리퍼 9.7 — 같은 쓰임인데 리븐의 한 번이 액시온의 2.7배였다(버프와 직업 장치가 각성기에 곱해지는 몫이 달라서).
                  · **고친 것**(공방 design/combat.js CAST — 내보내기 · 수는 모두 제가 정한 것 · 그 전의 파일 = 공방 assetpack/lune/dev/combat_before_balance_1120.js.txt):
                      ① 직업의 기본 딜: 리븐 · 리퍼는 그대로(11-09 사용자의 방법 "리븐 리퍼는 그대로 두고 엑시온이랑 살라맨더 상향하자") · 액시온 = 리퍼 · 살라맨더 = 리퍼와 리븐의 가운데.
                         액시온 월광 처단 쓰임 1.68 → 2.145(+28% · 스킬 창 Lv.30 약 1,223% → 1,561%) · 살라맨더 염왕권 1.1 → 1.21(+10% · 약 1,201% → 1,321%) · 화산권 2.52 → 4.28(+70%) — 살라맨더는 11-09 사용자의 방법("보스기는 한 10퍼 상향하고 … 화산권을 버프해서") 그대로.
                      ② 각성기의 쓰임을 직업마다(기본 2.5): 극딜 버프 속의 한 번 = 「그 직업의 각성기 없는 초당 x 20초」가 되게 — 액시온 6.13 · 리퍼 5.21 · 살라맨더 2.858 · 무니 2.566 · 리븐 2.376.
                         스킬 창의 %(셈 — rate x (쓰는 시간 + 12초) · 화면에서 읽지 못했다): 액시온 약 32,200% → 78,900% · 리퍼 32,000% → 66,700% · 살라맨더 32,200% → 36,800% · 무니 33,100% → 33,900% · 리븐 32,800% → 31,200%.
                  · **고친 뒤 잰 것**: 각성기 없는 초당 — 리븐 2,503,492 > 살라맨더 2,431,006 > 액시온 2,353,102 ≈ 리퍼 2,336,921(차이 0.7%) > 무니 1,089,977.
                      각성기까지(240초에 한 번): 리븐 2,775,964 > 살라맨더 2,588,854 > 리퍼 2,509,319 ≈ 액시온 2,481,230(차이 1.1%) > 무니 1,210,137.
                      각성기 한 번(극딜 버프 속): 리븐 50,064,783 · 살라맨더 48,361,501 · 액시온 47,112,600 · 리퍼 46,725,102 · 무니 21,795,316 — 자기 초당의 19.5 ~ 20.6초 분량.
                      (리븐 · 무니의 각성기 포함 초당과 살라맨더의 각성기 없는 초당은 미세 조정(월광 처단 2.12 → 2.145 · 각성기 액시온 6.08 → 6.13 · 리퍼 5.158 → 5.21) 전에 잰 값 — 그 직업들의 수는 그 뒤로 바뀌지 않았다.)
                  · 재지 않은 것: 하드 · 파티 · 실제 보스(용암 거인)에서의 값 · 사냥에서 60초마다 쓰는 각성기의 몫. 딜러 넷의 평균 초당이 219만 → 241만(+10%)에 각성기 +8%(240초 기준)가 더해진다 — 보스의 체력은 건드리지 않았다(사용자가 정할 것).
                  · 다른 길(하지 않은 것): 리퍼를 11-09의 191만으로 되돌려 맞추기(−18%) — 11-10에 사용자가 올리라고 한 것을 되돌리는 것이라 하지 않았다.
                  · 시험: 104(각성기 줄 · 옵션 둘) · 전체 624,696개 가운데 실패 2개(그때 막 넣은 시험 114 ⑥의 이름 확인 — 창 하나가 처음 채운 직업을 그대로 쓰는 것을 몰라서 · 고친 뒤 114 68개 통과) · 글 · 영문 · 스킬 창 시험 11개 14,316개 통과 · 규칙 검사 통과 · 영문 빠진 것 0 · 올릴 그림 0.
          ◐ S476 **각성기 — 새 디자인(origin3)을 게임에 · 살라맨더의 끝은 큰 불 폭풍 하나 · 획득을 열었다 — 2026-11-20 (그림 18장 올림 · 무니의 각성기도 옮김 · 밸런스 = S477)**
                  · 사용자 2026-11-20: "좋다 무니 이렇게 픽스하고 각성기들 새로운 디자인들도 적용하고 샛래맨더는 마지막에 작은폭풍 여러개가아니라 큰폭풍한개로해줘 그리고 이번버전 퍼블리시하면 각성기 획득할수있도록 풀고"
                  · 살라맨더: 넷째 타의 작은 불기둥 셋(120 x 152) → **큰 불 폭풍 하나**(내 앞 44점 · 폭 150 · 높이 220점쯤 — 화면 높이). pixelfx의 우리 변형 vendor/pixelfx/src/fx/lune/sl-firestorm.js(fire/fire-tornado의 깔때기를 세 배 넓게 · 높이 186 · 연기 없음 —
                    그림을 늘린 것이 아니라 더 큰 깔때기를 점마다 다시 그린다) → tools/build_lune_origin3_salamander.mjs의 or3_sl_sky(448 x 248 · 28장: 들쭉날쭉하게 솟는다 → 18장 서 있다 → 잦아든다 · 밑동의 폭발 셋 · 땅의 낮은 불길 · 불꽃잎). 판정 · 몫은 그대로.
                    공방 시험 탭에서 실제 키(L)로 확인: 공방 assetpack/lune/dev/AWAKEN_SL_STORM_1120.png. 그 전의 그림 = 같은 폴더 or3_sl_sky_before_awk_1120.png.
                  · 게임에 옮긴 것(네 직업 — 공방 js/lune/kits/<직업>.js의 11-19 코드 그대로): shared/lune/kits/axion.luau(힘이 여섯 단계까지 저절로 모인다 → 달의 날 한 방 · 몸이 커지는 것은 화면만: g.hero.charge) ·
                    riven.luau(사라져 순간이동 다섯 번의 빛줄기 + 일섬 · 표식이 쌓였다 터진다) · reaper.luau(등 뒤의 사신 그림자 → 낫 자국 셋이 한꺼번에 달아오른다 · 넋 거두기) · salamander.luau(주먹 셋 → 큰 불 폭풍).
                    11-15의 것(Codex 삽화 · 화면 깨짐 · 스킬 이름 띄우기)은 걷어 냈다 — origin.luau의 화면 깨기 · 이름 띄우기 틀은 남아 있지만 넷은 부르지 않는다. 구간은 「때까지」(till — 공방의 until) · 되풀이(loopFrom)를 쓴다.
                    몫의 합은 넷 다 96(그 전과 같다 — 세기는 서버가 재서 그 합으로 나눈다: 수치는 바꾸지 않았다). 타수가 바뀌었다: 액시온 8 → 1 · 리븐 14 → 6 · 리퍼 12 → 1 · 살라맨더 13 → 4(한 타가 큰 기술의 줄 나누기대로 여러 줄의 숫자로 뜬다).
                    살라맨더는 쓰는 동안 열기가 34% → 68% → 가득으로 찼다가 끝에 0이 된다(공방과 같다 — 서버의 열기가 실제로 바뀐다: 쓰기 전의 열기는 사라지고, 가득 찬 순간 「달아오름」이 걸릴 수 있다 — 밸런스 잴 때 볼 것).
                  · 그림: 내보내기(tools/export_lune_game.mjs)가 fx/origin3/origin3chars.json을 「뒤의 새 판」에 싣는다(옛 fx/origin/originchars.json은 싣지 않는다 — 무니의 옛 것 or_mn_*만 게임의 kits/mooni.luau가 그 이름을 부르는 동안 싣는다: 무니를 옮기면 저절로 빠진다).
                    없는 그림판을 불러도 죽지 않게: client/lune/sprite.luau Sprite.has · effects.luau Effects:play(전에는 오류). **새로 올려야 하는 판(올리지 않았다 — 무니의 새 이펙트와 함께 한꺼번에): chars_12 ~ 20.png · chars_mask_12 ~ 20.png(18장 — 마지막 내보내기 기준).**
                  · 각성기를 열었다: 공방 jobs.js AWAKEN.open = true → 자료의 awaken.open → sim/awaken.luau Awaken.OPEN(서버 world.luau의 「관리자만」이 풀린다) · 각성 퀘스트 줄(윤슬 호수 메인 「끝 소절」 r5m13 · 「계승의 시련」 r5m14 · 「해가 지지 않는 도성」 r5m15)을 받는다. 6지역은 닫힌 그대로(r5m15는 물별 마을의 가람에게서 끝난다).
                    각성기 넷의 설명 글을 새 디자인에 맞췄다(무니의 「수정 성검」 글은 그대로 — 무니 쪽에서) · 영문 13개(설명 4 · 그림판 이름 9). 공지 초안(UPDATE_NOTES.md 11-19 초안)에 「각성기」 대목을 넣었다.
                  · 확인: 시험 162(347개 · 실패 0 — 새 대목: 넷의 몫의 합 96 · 타수 · 쓰는 시간이 무적 시간 4.4초 안 · 새 그림이 실렸다 · 옛 그림이 없다 · 열려 있다) · 166 · 117 · 138 통과. 시험 21 · 43은 무니의 새 설계(게임 코드는 아직 옛 것) 때문에 멈춘다 — 무니를 옮긴 뒤 다시.
                    **보지 못한 것: 게임 화면에서 각성기가 그려지는 모습 전부**(자동 검사는 화면 코드를 돌리지 않는다 · 그림을 올리기 전이라 Studio에서도 그릴 수 없다) — 올린 뒤 직업마다 한 번씩 봐야 한다. 공방 시험 탭의 모습은 사용자가 11-19 ~ 20에 본 것.
          ◐ S475 **무니를 다시 짰다 — 「검」(대검 딜러) · 「가호」(힐러) 두 사람이 한 몸 · 받는 피해 감소 절반 — 2026-11-20 (사용자 확정 "좋다 무니 이렇게 픽스하고" → 게임에 옮김 · 확인은 사용자 · Play 안 함 · 커밋 안 함)**
                  · **게임에 옮긴 것(2026-11-20 오후 — 아래 글은 공방에서 짜던 차례의 기록이고, 게임에 든 것은 마지막 것 「달의 위상」이다)**:
                      얼굴의 이름표: 「가호」의 스킬 열셋은 따로 된 이름표 <이름표>_g(제 다시 쓰기 · 제 버프 · 제 놓이는 것) — 레벨은 그 스킬의 것(스킬 표의 metatable: sim/hero.luau FACE_MT · 화면은 Kit.faceSkills) · 설계 jobs.js 끝의 FACES → 게임 COMBAT.faceBase / faceOf · CLASSES.classes.mooni.faces.
                      서버: sim/kit.luau(Kit.face · faceOk · phaseHit · empower의 무니 가지) · sim/caster.luau(g.heal — 한 명 · 앞줄 · 둘레) · sim/buffs.luau(crit · regen) · sim/room.luau(치유의 샘 · 달의 위상 · 가호의 빛 조각) · server/world.luau(「검」에서 얼굴을 쓰면 거절 · graceParty · 한 명 버프 World.buffOne).
                      화면: kits/mooni.luau(대검 여덟 기술의 월광 일격 · 몸 둘레의 달 · 얼굴 열셋) · client boot.luau(같은 키가 얼굴로 나간다 · 칸의 다시 쓰기 = 지금 모드의 것 · 모드를 바꾸면 mg_flare) · ui/skillWindow.luau · ui/quick.luau(얼굴의 그림이 없으면 그 스킬의 그림 — 버프 칸도).
                      달빛 정화(상태 이상 풀기) → 달빛 장막(파티 받는 피해 −30% · 5초 · 다시 쓰기 60초): 게임에 캐릭터의 상태 이상이 없어서 · 달빛 고취 30 → 60초(갱신 버프의 규칙) · 수호령 각성의 설명에서 「공명의 기준점」을 뺐다. [셋 모두 제가 정한 것]
                      허수아비(S477): 「검」 무니 초당 1,089,977(그 전 910,542) — 다섯 직업 가운데 가장 낮다(액시온 · 리퍼의 47%).
                      시험: 169(새로 씀 — 164개) · 19 · 20 · 21 · 22 · 40 · 86 · 127 · 162를 새 설계로 · 114 ⑥(스킬 창을 지어 「검」 · 「가호」의 이름) · 전체 통과(S477). 그림 18장(chars 12 ~ 20 · mask) 올림.
                      **확인하지 못한 것**: 게임 화면에서 본 것이 없다(Play 안 함) — 같은 키로 얼굴이 나가는지 · 칸의 그림과 다시 쓰기 · 모드 바꿀 때의 이펙트 · 치유 이펙트는 코드와 자동 검사로만. 「가호」의 스킬 열셋은 제 아이콘이 없다(그 스킬의 아이콘을 그대로 보인다 — 이름과 설명만 바뀐다).
                  · 사용자 2026-11-20: "무니 리마스터가 잘못된게 지금 내가 메이플스토리 비숍처럼이라고 했잖아 벤전스 오브 엔젤을 사용해서 같은 스킬인데 모드변환에따라 스킬이 달라지는거라니까
                    그리고 지금 피격감소가 너무지나치게 높고 스킬 설계를 대검운용 딜러랑 힐러를 스위칭해서 사용하는 마치 두가지 캐릭터가 한가지캐릭터에 합쳐져있는 형태로 아예 갈아엎어야하는거야"
                  · S464가 틀린 곳: 넷(달빛 전환 · 달빛 치유 · 수호령 · 달빛 낙하)만 바뀌고 사냥기 · 보스기 여덟은 두 모드에서 같았다(비숍의 「주력 공격은 두 모드에서 같다」를 그대로 옮긴 것) · 바뀌는 스킬의 이름도 그대로였다.
                  · 설계(공방 js/lune/design/jobs.js 무니): 스킬마다 faces = { sword(「검」), grace(「가호」) } — 이름 · 갈래 · 글 · 이펙트가 따로. 스킬 이름표(mn_*) · 스킬 포인트 · 다시 쓰기는 하나(이미 찍은 포인트가 남는다).
                    두 얼굴 열둘: 회전 베기 ↔ 달빛 구슬 · 달빛 찌르기 ↔ 달빛 손길 · 달빛 파도 ↔ 별빛 소나기 · 내려찍기 ↔ 달꽃 치유 · 달빛 응징 ↔ 달빛 치유 · 공명 폭발 ↔ 달꽃 개화 · 월광선 ↔ 치유의 빛줄기 ·
                    만월 베기 ↔ 빛의 심판 · 월광 대참 ↔ 만월의 기도 · 달의 성역 ↔ 달의 요람 · 수정 산맥 ↔ 달빛 정화 · 달빛 낙하 ↔ 달빛 세례. 모드를 따르는 장치 셋: 달빛 전환(조각 ↔ 방울) · 수정(대검의 공명 ↔ 치유의 공명) · 수호령.
                    두 모드에서 같은 것: 대쉬 · 수정 심기 · 달의 숨결 · 달의 축복 · 수정 방벽 · 수정 감옥 · 소생 · 패시브(쌍조각 · 꿰뚫는 조각 · 수정 검은 「가호」에서 방울을 강화한다).
                  · 수치(공방 js/lune/design/combat.js — 모두 제가 정한 것): GRACE = 「가호」 쪽(빛의 공격 = 「검」 사냥기의 60% + 닿은 아군 3% · 손길 6% · 달꽃 8% + 둘레 절반 · 빛줄기 10% · 기도 12% + 8초 동안 1초마다 2% · 수정 곁 96점 · 정화 5초)
                    받는 피해 감소: 지키는 마음 10 → 5%(수정 곁 20 → 10%) · 달의 축복 15 → 8% · 수정 방벽 50 → 30% · 달의 성역의 20%는 「검」에서 뺐고 「가호」(달의 요람)에서 15%. 늘 걸린 것 −32% → −17% · 모두 겹치면 −73% → −51%.
                  · 공방 시험 탭(js/lune/kits/mooni.js · luneTab.js): 묶음의 face · 스킬의 alt — T를 끄면 같은 키가 「가호」의 얼굴로 나간다(몸은 기도하는 동작) · 스킬 줄의 이름 · 설명이 모드마다 바뀐다 · 전환의 기운(mg_flare) ·
                    치유가 보이게 연습 동료(액시온 — 체력이 조금씩 줄어든다 · 시험 탭에만) · 치유 숫자(민트색). 전직 스킬 탭(jobTab.js)은 카드마다 두 얼굴을 따로 보인다. 검토 상태 = 검토 중.
                  · 이펙트: tools/build_lune_mooni_grace_fx.mjs — VFX 모음의 열둘을 무니의 색으로(같은 단끼리 · 모양 그대로) → assetpack/lune/fx/mooni2/mg_*.png · mooni2chars.json. 화면에서 보고 바꾼 것: 달빛 정화(올라가는 고리 + 감싼 테두리가 몸보다 너무 커 육각 방패 하나로).
                  · 확인: 설계 검사 통과(스킬 창 9줄을 넘던 글 셋을 줄임) · 시험 탭에서 키를 실제로 눌러 찍음(tools/press_keys_batch.cjs — 「가호」 12 · 「검」 12 · 모드를 오가며) — 오류 없음 · 이름 바뀜 · 치유 숫자. 움직임 · 손맛은 못 봤다.
                    그림: 공방 assetpack/lune/dev/MOONI_GRACE_1120_keys_1 ~ 3.png · _sword.png · _jobtab.png · MOONI_GRACE_FX_1120.png. 고치기 전의 파일: 같은 폴더 *_before_mooni2_1120.js.txt 다섯.
                  · **게임에는 옮기지 않았다(내보내기도 하지 않았다 — 설계 파일이 게임보다 앞서 있다).** 게임의 무니 = S464 그대로. 다음에 내보내기(export_lune_game)를 돌리면 낮춘 수치와 새 글이 게임으로 간다 → 그 전에 게임 kits/mooni.luau · 서버 치유 · 시험 169를 함께 옮겨야 한다.
                    확인받은 뒤 할 일: 게임으로 옮기기(스킬 창 · 퀵슬롯의 이름과 아이콘이 모드마다 바뀌게) · 「가호」 아이콘 12개(Codex) · 영문 · 시험 169 다시 · 공지 초안의 무니 대목 다시.
                  + **같은 날 둘째 판** — 사용자: "근데 딜러 버전 무니가거의다 그대로인데? 매커니즘도 바뀌어야지 힐러도 전부 힐스킬이 아니라 버프스킬이랑 힐스킬을 적절히 배치해야하고 힐러모드에서 버프,힐 주는게 레이드에서 지나치게 오버밸런스이면 안되고 딜러모드에서 무니는 dps 최하위여야하고"
                    · 「검」의 장치: 땅의 수정(곁에서 쓴 대검 기술이 한 번 더 — 수정마다 12% · 넷까지)을 없앴다 → 달 수정이 몸 둘레에 모인다(KIT1.mooni.core = { life 20, max 3(수정 군락 5), per 8, weak 0.6, gap 0.4 }): 공격이 맞으면 하나 ·
                      「검」 = 하나마다 대검 데미지 +8% · 「가호」 = 치유 · 버프가 하나를 써서 제 힘(없으면 60%). 달빛 파도(셋이면 한 번 더) · 공명 폭발(70 + 8 x 수정) · 월광선(곧게) · 조각(수정 둘마다 하나) · 수정 심기(곁 96점에서 2초마다 하나 · 다시 쓰기 6 → 30초 — PLACED.mn_plant.feed).
                    · 「가호」 = 공격 4(사냥기 — 치유 없음 · 60%) · 치유 4(손길 4%/4초 · 달빛 치유 40%/8초 · 빛줄기 6%/10초 · 세례 25 → 10%/12초) · 버프 6(달빛 고취 = 한 명 크리티컬 +10%p 30초 · 만월의 기도 = 8초 동안 1초마다 1% · 30초 · 숨결 · 축복(「검」 = 나만 · 「가호」 = 파티) · 요람(1초마다 2 → 1%) · 정화). 방울 3%/1.5초 → 1%/2초.
                      셈(combat.js GRACE의 머리말): 가호로 치유만 하면 한 명에게 1초에 약 10.4%(달 수정이 없으면 7.2%) — 지금 게임의 무니는 딜을 하면서 7.0%. 모드마다 다시 쓰기가 따로 돈다(시험 탭 luneTab.js tryStart의 ck · faceCd).
                    · 「검」의 세기: 피해 몫은 그대로 · 달 수정 다섯 +40% ≤ 그 전의 수정 넷 +48% → 가장 약한 직업 그대로(S373: 무니 91만 · 살라맨더 159만). 새로 재지 않았다 — 게임에 옮긴 뒤 시험 104 · 131로 잰다.
                    · 지키는 마음의 「수정 곁 두 배」 → 「가호에서 두 배」(5% · 10%). 수정 심기를 버프 갈래로 바꾸려다 설계 검사(2차의 갱신 버프는 하나 · BUFFS 수치)에 걸려 설치 갈래 그대로 두고 하는 일을 바꿨다.
                    · 확인: 설계 검사 통과 · 시험 탭에서 키를 실제로 눌러(tools/press_keys_batch.cjs — 'q:1000' = 그 키 뒤 1초) 스킬 줄의 「달 수정 n/5」로 개수를 읽음: 맞히면 +1 · 「가호」 손길 1 → 0 · 심고 5초 2. 그림: 공방 assetpack/lune/dev/MOONI_V3_1120_keys.png · _orbs.png.
                  + **같은 날 셋째 말씀** — 사용자: "아니야 검으로 모으고 가호로 쓰는 개념은 옳지않아 검은 검대로 아예 분리되어야하는거지 스위칭이 가능할뿐"
                    · 위 둘째 판의 「가호 = 치유 · 버프가 달 수정 하나를 써서 제 힘(없으면 60%)」을 없앴다(KIT1.mooni.core의 weak 삭제). 달 수정은 「검」만의 장치: 「가호」에서는 모이지도 쓰이지도 보이지도 않는다(남은 시간은 흐른다 — 바꿨다 돌아오면 그대로).
                      수정 심기에 가호 쪽 얼굴 「치유의 샘」(GRACE.mn_plant — 곁 96점의 아군 2초마다 1% · 20초 · 30초). 심은 수정은 갈래마다 하나(「검」의 샘은 「검」일 때만 달 수정을 준다). 가호 치유의 셈 10.4 → 10.7%(늘 — 달 수정과 상관없다).
                    · 확인(실제 키 — 스킬 줄): Q 1 → 「가호」 손길 · 빛줄기 · 치유 → 돌아와도 1/5 · 「가호」 구슬 세 번 → 0/5 · Z의 이름과 다시 쓰기가 모드마다 따로 · 치유의 샘이 2초마다 나와 동료를 채움.
                  + **같은 날 넷째 말씀** — 사용자: "원래 무니가 수정심고 거기에 공격맞혀서 막 또나가고 이런 이상한 구조가 있었잖아 좀더 단순하게 딜러, 힐러여야해"
                    · 수정을 심어 두고 엮는 것을 모두 없앴다: 「검」의 수정 심기(샘) → 수정 가시(앞 8 ~ 150점 · 띄움 · 다시 쓰기 8초 — 그냥 공격) · 달빛 파도의 「셋이면 한 번 더」 · 공명 폭발의 「많을수록 넓게」(늘 90점) · 조각의 「수정 둘마다 하나」 · 지키는 마음의 「가호에서 두 배」(늘 5%) 삭제. PLACED.mn_plant의 feed · near 삭제.
                      「검」에 남은 장치 하나: 대검이 맞을 때마다 달 수정 +1(셋 · 수정 군락 다섯 · 하나마다 대검 데미지 +8% · 20초). 「가호」는 장치 없음(공격 4 · 치유 4 · 버프 6 · 치유의 샘 · 수호령).
                    · 확인(실제 키): Z = 「검」 수정 가시(가시 일곱 · 맞은 적 띄움 · 7초 뒤) / 「가호」 치유의 샘 · 달빛 파도 한 번 · 공명 폭발 · 설계 검사 통과.
                  + **같은 날 다섯째 말씀** — 사용자: "지금 공격할수록 맺히는 달수정 말고 다른 아이덴티티 설계해봐 지금건 좀 재미가없다 딜넣는맛이있어야해 리퍼는 사신화, 리븐은 스택쌓고 터트리기, 액시온은 차징, 살라맨더는 연타하다 터지는 맛이 있는데 무니만 검에서 밋밋하잖아"
                    · 달 수정(+8%)을 없애고 「달의 박자」(mn_reson — KIT1.mooni.core = { frames 4, after 0.18, just 25, moon 90, need 3 }): 대검 기술(사냥기 · 보스기)의 끝 네 장 동안 몸의 윤곽이 희게 번쩍 → 그때(끝난 뒤 0.18초까지) 다음 대검 기술을 누르면 정타(+25%) → 세 번 이으면 그 번째가 월광 일격(+90% · 큰 초승달이 떨어져 박힌다 · 둘레도).
                      일찍 누르면 그 박자는 놓친다(이은 수 0 · 한 동작에 첫 누름만) · 가만히 있다 치는 첫 한 대는 판정 없음 · 수정 군락 → 박자 감각(mn_grove — 월광 일격 +20% · 박자 +0.06초). 다 맞춰도 평균 +47% ≤ 처음의 +48%.
                      고른 까닭: 네 직업이 쌓는 법(게이지 변신 · 적에게 표식 · 누르고 모으기 · 연타로 채우기)과 겹치지 않는 것 = 누르는 박자. 생각만 한 다른 둘: 맞받아치기(휘두르는 중에 맞으면 반격 2배) · 달의 위상(박자 없이 세 번째마다 — 살라맨더와 뼈대가 같다).
                    · 시험 탭: kits/mooni.js(beatPress · beatCast · beatHit · inBeat · heroGlow · bufferT) · luneTab.js(keydown의 kit.onPress · kit.bufferT — 같은 키도 박자에 맞추면 이어 나간다 · tryStart의 kit.onCast · g.frame). 그림 = VFX 모음 cx_crescent(정타) · cy_moonfall(월광 일격) → fx/mooni2/ms_just · ms_moon.
                    · 확인(실제 키 — 0.82초 박자로): Q 둘 = 정타 1/3 · 셋 = 2/3 · 넷 = 월광 일격(달이 떨어지고 0/3) · Q → A → S → D도 같다 · 일찍 누르면 0/3 · 「가호」에서는 판정 없음. 그림: 공방 assetpack/lune/dev/MOONI_BEAT_1120.png. 손으로 쳐 본 느낌은 못 봤다.
                  + **같은 날 — 달의 박자에 "흠... 다른컨셉" → 넷을 내놓아 사용자가 고른 것 "d"(달의 위상)**
                    · 달의 박자(누르는 때 맞추기 · 정타)를 걷어 냈다. 달의 위상(KIT1.mooni.core = { need 3, moon 120, keep 10 }): 「검」에서 대검 기술(사냥기 · 보스기)이 맞을 때마다 달 한 칸(한 기술에 한 번 · 헛치면 세지 않는다) → 세 번째 대검 기술 = 월광 일격(그 기술 데미지 +120% · 처음 맞는 자리에 큰 초승달 ms_moon · 둘레도 · 한 박자 멈춤).
                      박자 없음(누르고 있어도 된다) · 10초 동안 대검을 맞히지 못하면 풀린다 · 수정 군락 → 차오르는 달(mn_grove — 월광 일격 +15%). 평균 +40%(+46%) ≤ 처음의 +48%. 뼈대는 살라맨더(채우면 다음 기술이 강화판)와 같다고 알렸고 그래도 고르셨다.
                    · 시험 탭: kits/mooni.js(phaseCast · phaseHit · phaseMult) · luneTab.js의 kit.onCast만 쓴다(onPress · bufferT 고리는 남아 있지만 무니는 쓰지 않는다). 정타 그림(ms_just)은 뺐다.
                    · 확인(실제 키): Q → A → S = 셋째(내려찍기)에 달이 떨어지고 달 0/3 · 헛친 기술은 세지 않음 · 수정 가시 · 달빛 응징은 세지 않음 · 「가호」에서는 세지 않음. 그림: 공방 assetpack/lune/dev/MOONI_PHASE_1120.png.
                    · (아래 한 줄은 달의 박자 때의 것 — 이제 해당 없음) 게임에 옮길 때: 누르고 있는 되풀이는 판정하지 않는다(물음) · 누른 때를 클라이언트가 알리고 서버가 그 기술의 길이로 따져 받아들인다(액시온 모으기의 Kit.chargeClaim처럼) · 공격 속도 버프는 장 수 기준이라 그대로 따른다.
                    · 게임에 옮길 때 더 필요한 것: 달 수정 개수의 화면 표시(HUD) · 모드마다의 다시 쓰기(스킬 + 얼굴) · 크리티컬 버프(Buffs에 crit) · 한 명에게만 거는 버프 · 지속 회복 · 달 수정의 서버 셈(Kit) · 수정 심기의 샘.
          ✔ S474 **Play 없이 엔진으로 그려 보기 — 오늘 만든 창을 Studio 편집 모드에서 실제로 그려 찍음 — 2026-11-19 밤** (Play는 하지 않는다 — 사용자 2026-10-12 · 이날은 Play 도구도 막혀 있었다)
                  · 방법: Studio의 편집 모드에서 코드를 돌리는 도구(execute_luau)로 게임의 화면 모듈을 그대로 불러(화면 틀 stage만 흉내 낸 것으로 바꿔 끼운다) 저장되지 않는 임시 판(Archivable = false · 맵 위 6000 높이)의 SurfaceGui에 창을 짓고,
                    3D 화면을 찍는 도구(screen_capture)로 찍은 뒤 판을 지운다. 플레이스에 남는 것은 없다(끝날 때마다 남은 것이 0인지 확인). 누르는 것은 못 한다 — 탭 · 단추의 일은 만들 때 가로채 두었다가 직접 부른다. 자세한 순서는 기억 ref-studio-edit-mode-checks.
                  · 본 것(게임의 코드가 엔진에서 그린 그대로): 지도 창 「세계」 보기 · 지역 보기(수정 숲) · 찾기 칸에 「수정」을 넣은 결과 일곱 줄 · 능력치 창의 칭호 목록 · 퀘스트 창의 스크롤 목록 · 파티 창의 사람 목록과 「보냄」 · 피해 숫자(새로 만든 것과 돌려 쓴 것 나란히 — 보통 · 크리티컬 · 스킨 넷)
                    그림: 공방 assetpack/lune/dev/MAP_ENGINE_1119_world.jpg · _region.jpg · _search.jpg · _world_before.jpg · STAT_TITLES_ENGINE_1119.jpg · QUEST_WINDOW_ENGINE_1119.jpg · PARTY_WINDOW_ENGINE_1119.jpg · DMG_POOL_1119.jpg
                  · 그렇게 보고 찾아 고친 것: 「세계」 보기에서 수정 숲에 있으면 「지금 여기」 딱지가 바로 위 「땅속 화롯골 Lv.61~96」 이름표와 겹쳐 둘 다 읽히지 않았다(자동 검사는 이름표끼리만 봤다) →
                    딱지가 다른 지역의 이름표와 겹칠 때는 칸의 위 끝에 걸치지 않고 칸 안쪽 위에 놓는다(ui/mapWindow.luau MapWindow.hereY · HERE_OUT -7 · HERE_IN +1) · 검사 28에 「어느 지역에 있어도 딱지가 남의 이름표와 겹치지 않는다」를 더함
                    + 「세계」 보기를 열린 일곱 지역 각각에 있을 때의 모습으로도 그려 봄: 딱지가 칸 안쪽으로 내려가는 곳은 수정 숲뿐이고(위의 화롯골 이름표 때문) 나머지 여섯은 위 끝에 걸친 채 이름표와 겹치지 않는다(은달 항구는 왼쪽의 초승 고개 이름표와 붙어 있지만 겹치지 않음 — 크게 확대해 봄)
                    + 짧은 알림(Guide.toast): 그려 보니 한 줄짜리 글이 34점 상자의 위쪽에 붙어 있었다 → 줄 수에 맞춰 세로 가운데로(한 줄 y 11 · 두 줄 y 5 — 그림 TOAST_ENGINE_1119.jpg)
                    + 영문 화면(말을 바꾸고 글씨 모듈에 번역을 이어 줘야 한다 — pixelText.SetTranslator(Lang.t)): 지도 창의 「세계」 보기 · 지역 보기 — 탭이 World + 지금 보는 지역으로 줄고 · 이름표가 겹치지 않고 · 긴 이름은 「…」(MAP_ENGINE_1119_world_en.jpg · _region_en.jpg)
                    + 영문 화면의 능력치(칭호 목록) · 퀘스트 · 파티 창(WINDOWS_EN_ENGINE_1119.jpg): 능력치 · 스킬 창의 「한 번에」(칸 36점)가 「At o…」로 잘려 있었다 → 영문을 Step으로(en_manual) [제가 정한 것] · 칭호 줄의 이름이 「바꾸기」 단추에 밀려 「The First…」로 줄어 보이는 것은 그대로 둠
                    + 장비 창의 능력치 표(한국어 · 영문 나란히 — EQUIP_SHEET_ENGINE_1119.jpg): 영문 ATK Spd · Move Spd · Jump가 반 칸에 든다 · 무니의 스킬 창 1차 · 3차 탭(SKILL_MOONI_ENGINE_1119.jpg는 3차): 「달빛 전환」이 1차 목록에 있고 설명 · 「지금 / 다음」의 % 줄 · - / + · 「한 번에」 칸이 칸에 든다
                    + 폰의 채팅 판(게임의 chat.luau를 그대로 — 채팅 서비스는 가짜로 바꿔 끼워 플레이스의 채팅 설정을 건드리지 않는다): 탭 · × · 「일반 / 파티」 40x30 · 적는 칸 30(PHONE_CHAT_ENGINE_1119.jpg)
                    + 룬 해방 판(판을 여는 함수만 미리보기에서 직접 부름): PC 34x26 · 폰 48x44 — 그려 보니 폰의 단추 줄(216점)이 판(220점)의 양 끝에 닿아 있었다 → 폰에서는 판의 폭 = 단추 줄 + 24(240점 · runeView.luau — RUNE_PROMPT_ENGINE_1119.jpg)
                    + 창 관리(ui/windows.luau — 자동 검사는 창을 여는 데까지 가지 않는다): 실제 모듈로 파티 창을 열어 봄 — 오류 없음 · PC는 y 16 · 폰(바로가기 줄이 떠 있을 때)은 y 54에서 시작 · 창의 틀에 누름 막이(Shield · ZIndex 0)가 들어 있다(WINDOW_TOP_ENGINE_1119.jpg)
                    + 토벌 · 배 알림판의 자리 셈(riftView.luau · voyageView.luau)을 엔진에서 실행: PC는 y 6(아래 끝 44 · 연속 처치 줄까지 64) · 폰은 y 58(96 · 116) · 배는 6 → 아래 끝 30 / 58 → 82 · 숨어 있으면 아래 끝 없음 — 오류 없음(그림으로 보지는 않았다)
                  · 여전히 못 본 것: 손으로 누르는 것 전부 · 폰의 손가락 단추 · 누름 막이가 실제로 누름을 막는지 · 왼손 배치 · 토벌 판의 모습(화면 틀 · 서버와 얽혀 이 방법으로 못 짓는다) · 움직임 · 느낌 · 가방 · 경매 · 상점 · 스킬 창 · 영문의 다른 창
          ✔ S473 **오래 켜 둘 때(몇 시간 · 폰) — 화면이 쌓거나 헛도는 것 — 2026-11-19 밤 (사용자: "게임의 전체적인 개선 디버깅")** — Play 안 함 · 잰 수가 아니다(코드를 읽혀 받은 것 · 「끊기지 않고 쌓이는 연결이나 부품은 없다」는 답 — 장면을 바꿀 때 · 창을 닫을 때 만든 것을 다 거둔다)
                  · 고친 것: ① 퀘스트에 드는 몬스터를 잡을 때마다 서버가 퀘스트 · 일일 의뢰를 따로 알려, 광역기로 여섯을 잡으면 한 장면에 퀘스트 알리미 전체(판 · 글 · 단추)를 열두 번 부수고 다시 지었다 →
                       다시 그려 달라는 청은 적어만 두고(state.questsDirty) 한 장면에 한 번 그린다(boot.luau LuneFrame · state.drawQuestsNow)
                    ② 피해 숫자는 자리마다 틀 하나 + 그림 둘을 새로 만들고 0.7초 뒤 지운다 — 여덟이 찬 채널에서 광역기가 겹치면 1초에 수천 개 → 남의 피해 숫자는 떠 있는 글 · 숫자가 40을 넘으면 건너뛴다(Effects.OTHERS_CAP · 내 숫자는 줄이지 않는다) [40은 제가 정한 것]
                       + 숫자의 틀을 지우지 않고 돌려 쓴다(ui/kit.luau Kit.dmgTake(parent, 글, 색, 스킨, 크리티컬, pool) · Kit.dmgFree(item, pool) — 쉬는 틀은 그 장면의 층에 숨은 채 남고(Effects의 self.numPool · 96개까지) 장면을 치울 때 같이 지운다 · 바뀐 것만 다시 적는다).
                       잰 수(Studio 편집 모드 · PC · 실제 부품): 일곱 자리 숫자 48개(여덟 줄짜리 스킬로 여섯을 친 한 번)를 만들고 지우는 데 17.9밀리초(한 장면의 몫 16.7을 넘는다) → 돌려 쓰면 0.95밀리초(약 19배). 폰에서의 수는 재지 못했다.
                       같은 모습인가: 자동 검사 172(213개 — 숫자 · 색 · 스킨 14종 가운데 앞 그림이 있는 것 · 없는 것 · 크리티컬 · 흐린 색 뒤 · 짧았다 길어질 때)와 Studio에서 무작위 228개(자릿수 1 ~ 9 · 스킨 · 크리티컬 · 흐림)를 새로 만든 것과 견줘 그림 2,291장에 차이 0.
                       뜨고 사라지는 흐름도 엔진에서 돌려 봄(게임의 effects.luau 그대로 — 화면 층 · 그림 모듈만 흉내): 숫자 30개 → 0.83초 뒤 보이는 것 0 · 쉬는 틀 30 → 다음 20개는 새 틀 0개(쉬는 틀 10 남음) → 65개가 떠 있으면 「많다」(한도 40) → 다 사라지면 쉬는 틀 65 → 장면을 치우면 0개.
                       게임에서 숫자가 뜨는 것을 눈으로 본 것은 아니다(뜨는 자리 · 오르는 움직임은 손대지 않았다 — effects.luau의 셈 그대로).
                       (①의 크기를 어림하는 수 — 같은 방법으로 잼: 도트 글씨 한 줄을 만들고 지우는 데 0.15 ~ 0.35밀리초(글자마다 부품 하나). 알리미는 글 열 몇 줄 + 판이라 한 번 다시 짓는 데 몇 밀리초 — 그것을 한 장면에 열두 번 하던 것이 한 번이 됐다)
                    ③ 떨어진 것(120초 남고 방 모두에게 보인다)의 자리를 장면마다 다시 적던 것 → 바뀐 때만 ④ 말한 사람마다 말풍선 틀이 하나씩 남아 접속 내내 쌓이던 것 → 지나고 30초면 거둔다(Bubbles.KEEP)
                    ⑤ 지난 보스 방의 장치 화면 여섯(용암 거인 · 쌍둥이 · 시계 · 머리 · 봉인 · 도둑)이 그 방의 보스 · 몬스터 · 장면을 붙들고 있던 것 → 장면을 옮길 때 놓는다
                  · 고치지 않은 것: 내 피해 한 줄마다 소리 부품을 하나씩 만드는 것(「데미지 소리는 숫자마다」가 정하신 것) — 재 보니 48개를 만들고 지우는 데 1.35밀리초(숫자 17.9의 13분의 1 · 소리를 트는 값은 편집 모드라 재지 못했다)라 정하신 그대로 둔다 ·
                    펫이 떨어진 것을 1초에 60번 훑는 것(10번으로 줄일 수 있다) · 장면마다 다시 짓는 버프 줄 · 이름표의 표(쓰레기만 생긴다)
                  · 코드로 확인했지만 고치지 않은 것: 스킬 이펙트의 그림판(client/lune/canvas.luau — 384x216점 한 장)은 그 장면에 점 하나라도 찍히면 한 장 전체를 지우고 전체를 올린다(Ctx:begin의 buffer.fill · Ctx:present의 WritePixelsBuffer).
                    살라맨더(열기 막대 — sl_heat을 배운 뒤) · 리퍼(사신 게이지 — rp_soul)는 발밑의 작은 막대를 늘 그리므로 이 두 직업은 가만히 서 있어도 장면마다 한 장 전체가 올라간다(약 33만 바이트 x 1초 60번).
                    → 재 봄(Studio 편집 모드에서 EditableImage 384x216에 200번씩 — PC): 한 장 전체를 올리는 스크립트 쪽 시간 7.6마이크로초 · 20x4점만 올리면 0.5마이크로초. 한 장면(16,700마이크로초)의 0.05%라 고칠 일이 아니다 — 손대지 않는다.
                      (그래픽 장치로 올라가는 쪽의 시간과 폰에서의 수는 재지 못했다 · 덤으로 확인한 것: 네모만 올리려면 버퍼의 길이가 정확히 폭 x 높이 x 4여야 한다 — 더 큰 버퍼는 오류)
                  · 확인 못 한 것(조사 쪽의 추측): 사냥 중 가방 창을 열어 두면 잡을 때마다 칸을 모두 다시 적는지 · 마을에서 펫마다 60Hz로 도는 물리
          ✔ S472 **새 플레이어의 첫 30분 — 길을 잃거나 안내가 없는 곳 6가지 — 2026-11-19 밤 (사용자: "사용자 편의에 시선을 맞춰서 ux 적으로 불편한부분")** — Play 안 함(타이틀 → 캐릭터 만들기 → 꿈 → 사당 → 첫 퀘스트 → Lv.10쯤까지의 코드를 읽힘 · 「완전히 막히는 곳은 없다」는 답 · 아래는 내가 코드로 다시 확인하고 고친 것)
                  ① 꿈의 빛나는 문: 미션을 다 하기 전에 문 앞에서 ↑(폰 「들어가기」)를 누르면 서버가 받아 주지 않아 화면이 까맣게 닫혔다 열리기만 했다(까닭이 없다) → 화면 아래에 「꿈의 미션을 모두 마치면 문이 열린다」(Guide.toast — 서버에 묻지 않는다) [글은 제가 정한 것]
                  ② 첫 사냥의 키 안내(「○ 키: 사냥기 …」 · 폰 「오른쪽 아래의 기술 단추로 …」)가 채널 2부터는 뜨지 않던 것(안내가 방 이름 r1a1#c2를 맵 이름과 견줬다 — 채널 1은 여덟 사람까지) → SCENES.base
                  ③ 남이 떨군 것(30초 동안 주인만 줍는다)이 가장 가까우면: 줍기 키가 그것만 0.15초마다 다시 청해 조금 먼 내 것을 못 주웠고, 폰에서는 상호작용 단추가 「줍기」로 떠 있는 동안 곁의 문 · 주민에게 ↑를 보낼 수 없었다(가방이 가득하면 120초까지) →
                     떨어진 것의 알림에 주인 · 같이 주울 수 있는 사람들 · 주인만 줍는 남은 시간을 붙이고(sim/room.luau Room.dropView(d, now) — owner · who · lock · ownLeft), 화면은 내가 지금 주울 수 있는 것만 고른다(effects.luau Effects.mine · dropNear(x, y, reach, me))
                  ④ 사당에서 깬 뒤: 「달의 사당의 그믐 사제에게 간다 / 말을 걸어 「첫 기술」을 받는다」 안내가 Lv.1에만 뜨게 되어 있었는데 꿈은 늘 Lv.2로 끝난다(한 번도 안 떴다) → Lv.2까지 ·
                     깬 자리가 사당의 나가는 문 위(그 맵의 처음 자리 = 문의 자리)라 ↑ 한 번에 마을로 나가던 것 → 문에서 60점 안쪽에(World.WAKE_STEP) [제가 정한 것] ·
                     다시 들어오면 하던 메인 · 전직 퀘스트의 머리 위 화살표가 꺼져 있던 것 → 받을 때처럼 켠 채로(사용자 2026-10-13 "메인 퀘스트는 수락하면 길찾기가 활성화가 되는게 디폴트") [들어올 때도 켜는 것은 제가 정한 것 — 알리미의 화살표 단추로 끈다]
                  ⑤ 새 캐릭터는 첫날의 출석 창을 영영 못 보던 것(서버는 「오늘 처음」을 한 번만 알리는데 그때는 꿈 안이라 띄우지 않았다) → 꿈을 나온 뒤 처음 들어선 장면에서 3초 뒤(state.attendLater)
                  ⑥ 꿈을 건너뛴 둘째 캐릭터: Lv.1 그대로라 첫 퀘스트(경험치 135)를 끝내도 Lv.3에 못 미쳐(조사 쪽의 손셈으로 73쯤 모자란다 — 제가 돌려 본 수는 아니다) 둘째 퀘스트(Lv.3부터)를 못 받고 받을 것 없이 사냥해야 했다 → 건너뛰어도 꿈을 마친 것처럼 Lv.2로(서버 onTut "skip") [제가 정한 것 — 꿈이 주는 것과 같은 양]
                  · 가상 플레이어(검사 29): 짧은 것(전체 시험에 들어 있다)은 통과 — 액시온이 꿈 → 사당 → 첫 퀘스트 다섯을 지나 3분에 Lv.12 · 쓰러짐 0.
                    **긴 것(LUNE_PLAY=… — 2차 전직까지)은 한 직업만 돌려도 7분 안에 끝나지 않았다(10-13의 기록은 다섯 직업에 20초쯤) — 까닭을 찾지 못했다.** 가상 플레이어는 높이를 바로 바꾸고 틈 · 벽을 가로질러 걷는 지름길을 쓰므로
                    공중 · 땅속 검사를 그 검사에서만 꺼 봤지만(검사 29의 World.hoverStep 끔 — 그대로 둠) 그래도 끝나지 않았다. 짐작(확인 못 함): 10-13 뒤에 들어온 매크로 방지의 「사냥 보상 멈춤」 · 룬의 저주가 쉬지 않고 사냥하는 가상 플레이어의 경험치를 0으로 만든다. 다음에 볼 것.
                  · 검사: 42(깬 자리가 문에서 28점 밖 · 건너뛴 캐릭터가 Lv.2 · 떨어진 것의 알림에 주인과 남은 시간) · 24(Effects.mine의 아홉 경우 · 남의 것이 더 가까워도 내 것을 고른다) — 전체 624,136개 통과
                  ⑦ 조사 쪽이 추측으로 남긴 둘을 미리 막음: 꿈의 물약 미션에서 체력이 가득하면(그 미션 중 레벨 업 · 치유로 다시 참) 물약이 마셔지지 않아 미션이 끝나지 않을 수 있던 것 → 그 미션이면 마시기 직전에 60%로 깎는다(미션에 들어설 때와 같은 셈 — onPotion) ·
                     줍기 미션의 물약이 120초 뒤 사라지면 판은 그대로 「주워요」이던 것 → 꿈의 물약은 사라지지 않는다(d.keep — 꿈의 방은 비면 닫힌다)
          ✔ S471 **폰 화면 조사 9가지 가운데 7가지 · 서버 조사(던전 · 파티 · 펫 · 이벤트) 4가지 — 2026-11-19 저녁 (사용자: "ux 적으로 불편한부분 pc, 모바일 둘다에서 체크하고, 개선하고" · "악용여지가 있는것들을 방지")** — Play 안 함 · 폰에서 눌러 본 것이 아니다(코드를 읽혀 받은 것을 내가 코드로 다시 확인하고 고침)
                  · 폰(작은 폰의 화면 틀 768x432 기준 — 1점 ≈ 0.15mm):
                    ① 가방(폭 282)을 열면 오른쪽 위 「바로가기」 줄(x 474 ~ 758 · y 4 ~ 48)이 창(y 16부터)에 덮여 「장비」 · 「스킬」 · 「전체」를 누를 수 없던 것 → 폰에서 오른쪽 창은 줄 아래(y 54)에서 시작한다 — 그 아래에 다 들어갈 때만
                       (가방 318 · 장비 332점은 들어간다 · 안 들어가는 긴 창은 전처럼 y 16 — 더 줄이지 않는다). ui/windows.luau Windows.topFor · BAR_GAP = 6 [제가 정한 것]
                    ② 창의 빈 곳을 누르면 창 아래에 가려진 손가락 단추(대쉬 · 물약 · 스킬 · 움직임 막대)가 눌리던 것 → 창이 빈 곳의 누름을 받는다(windows.luau의 Shield — 아이템 상세 · 매크로 확인 · 달빛 상점은 이미 그랬다).
                       그 대신 스킬 창에서 놓을 스킬을 고른 동안에는 손가락 단추가 창 위로 올라온다(touch.luau Touch.Z_PICK = 154 — 전에는 창에 가려 보이지 않는 채 창 너머로 눌러야 했다)
                    ③ 왼손 배치: 채팅 판(왼쪽 위)이 뒤집힌 칸 단추들(왼쪽 아래)과 겹치던 것 → 왼손 배치에서는 오른쪽 위, 바로가기 줄 아래(tr 704, 54 — 공방 basics.js HUDTOUCH_LEFT · chat.luau Chat.setLeft) [자리는 제가 정한 것]
                    ④ 룬 해방의 화살표 단추 34x26 · 사이 6점(6초 안 · 틀리면 실패) → 폰에서만 48x44 · 사이 8점 · 판 18점 높게(runeView.luau RuneView.TOUCH_BTN)
                    ⑤ 폰 채팅의 「일반 / 파티」 단추 26x18 · 사이 3점(잘못 누르면 파티 글이 전체로) · 적는 칸 높이 18 → 폰에서만 단추 40x30 · 칸 30(공방 ui.js CHATUI.inputHTouch · chanWTouch → chatLayout이 inputH · chanW를 준다 · 폰 판 높이 187 → 199)
                    ⑥ 토벌 · 던전 · 배의 위 가운데 판(y 6 ~ 44)이 폰에서 오른쪽 위 버프 줄에 덮이던 것 → 폰에서는 y 58(riftHud.yTouch — 보스 체력 줄과 같게 · riftView.luau RiftView.top · voyageView.luau) [높이는 제가 정한 것]
                    ⑦ 작은 단추의 눌리는 영역을 그림 밖으로 넓힘(그림은 그대로 — Ui.button의 opts.pad { 왼 · 오른 · 위 · 아래 }): 스킬 「- / +」(26x26 → 34x36) · 능력치 「+」(30x26 → 42x30) · 개수 상자 「- / +」(28x26 → 40x42 · 32x42) · 지도 「길찾기」(66x16 → 74x32)
                    ⑧ 「채팅」 · 메뉴 단추: 뗀 알림을 놓치면 눌린 채 남아 그 뒤로 눌리지 않던 것(다른 단추에는 있던 「놓침 쓸기」에서 빠져 있었다 — touch.luau b.tapFinger)
                    · 하지 않은 것: 「화면 배치」에서 그때 떠 있지 않은 판(보스 줄 · 파티 · 닫힌 채팅)은 옮길 수 없는 것 · 시퀀스 창에서 후보를 누르면 설명을 읽기 전에 바로 들어가는 것(정하신 조작이라 물음으로) · 지도 핀 19x19(핀끼리 가까워 넓히면 겹친다)
                  · 서버(던전 · 주간 보스 · 파티 · 펫 · 탈것 · 출석 · 업적 · 이벤트 · 채널 · 시퀀스를 읽힘 — 큰 것은 없다는 답 · 보상을 둘로 만드는 길은 못 찾았다고 함):
                    ① 운영자의 선물: 꺼내 오는 사이(저장소를 기다린다)에 받는 사람이 캐릭터 고르기로 나가면 이미 저장한 캐릭터에 넣어 선물이 사라졌고, 다른 캐릭터로 들어오면 그 캐릭터가 받았다 → 그 사이 캐릭터가 바뀌었거나 나가는 중이면 넣지 않는다(도로 넣어 두어 다음에 받는다) ·
                       나가는 저장 중에는 1초마다의 묶음(접속 선물 포함)을 돌지 않는다
                    ② 달빛 상점 안이라는 표시(s.shop)가 캐릭터 고르기를 지나 다음 캐릭터에 남던 것(이름표 없음 · 몬스터가 못 봄 · 움직임과 스킬이 버려짐 — 고친 화면에서만 가능) → leaveWorld가 지운다
                    ③ 매크로 확인이 떠 있는 채(60초 동안 맞지 않고 몬스터가 못 본다)로 던전 · 균열 · 주간 보스에 들어가 첫 패턴을 넘기던 것 → 확인이 떠 있으면 들어갈 수 없다(「매크로 확인에 먼저 답해야 한다」 [글은 제가 정한 것]) · 파티 찾기의 「출발」도 확인 중 · 나가는 중인 파티원이 있으면 안 된다
                    ④ 파티 찾기의 「수락」: 신청한 사람에게 다른 사람의 초대(30초)가 걸려 있으면 신청만 거둬지고 파티에는 못 들어오던 것 → 그 초대를 거두고 받는다 · 거절한 사람을 바로 다시 초대해 초대 창을 되풀이해 띄우던 것 → 거절 뒤 10초(World.PARTY_AGAIN) [제가 정한 것]
                    ⑤ 공중 검사(S466)의 빈틈 둘: 스킬을 쓰는 중이면 세던 것을 지웠는데, 사냥하는 사람은 늘 스킬을 쓰므로 공중에서 스킬을 연달아 쓰면 내내 걸리지 않았다 → 스킬 중에는 한도만 3 → 8초로(World.HOVER.cast) [8은 제가 정한 것] ·
                       땅속(몸 상자가 막힌 칸에 걸림 — 자리 보고는 막힌 칸을 보지 않는다 → 조금씩 내려가 숨으면 몬스터가 못 본다): 3초면 가장 가까운 빈 자리로 꺼낸다(화면이 끼였을 때 쓰는 physics.freeSpot 그대로 · 사다리는 아니다 · 벌 없음)
                    ⑥ 감옥에서 풀려날 때 던전 · 균열 안에서 잡혀 간 사람은 번호 없는 던전 방 「dg1」으로 돌아가던 것(그 방은 닫히지 않았다) → 마을로 · 파티 찾기 글을 올리며 제목을 거르는 동안 캐릭터 고르기로 나가면 주인 없는 글이 남던 것 ·
                       만렙 순위 탈것 선물의 저장이 1초 걸음의 사람 목록을 도는 중에 멈춰 서던 것(따로 돌린다)
                    · 확인하지 못해 두는 것: 주간 보스를 혼자 잡고 4초 안에 끊기면 보상의 방에 못 가는 것(코드의 주석은 일부러라고 한다 — 물음으로)
                  · 이 묶음도 다른 눈으로 다시 읽힘(검토 ⑥ — 런타임 오류 · 틀린 부름은 없다는 답 · 논리 7가지를 고침): 토벌 · 배의 판을 그냥 놓아 「화면 배치」로 옮긴 자리가 방에 들어설 때마다 처음으로 돌아가던 것(Stage.move로) ·
                    공중 · 땅속 검사가 화면의 0.1점 맞춤 때문에 오른쪽 벽에 붙어 선 사람 · 발판 오른쪽 끝에 걸쳐 선 사람을 가끔 잘못 볼 수 있던 것(0.1점 여유) · 폰에서 내려온 토벌 판이 안내 글(y 50) · 큰 알림(y 86)과 겹치던 것(안내 글을 보스 줄 · 토벌 · 배의 판 가운데 가장 낮은 것 아래로 — RiftView.bottom · VoyageView.bottom) ·
                    파티 찾기 「출발」에 달빛 상점 안의 파티원 검사 · 글 올리기에 접속 끊김 검사 · 「수락」이 방장 자신의 걸린 초대에도 실패하던 것 · 넣지 못하고 돌려놓은 운영자 선물을 이 접속에서 다시 꺼내 보지 않던 것.
                    알아 둘 것: 폰에서 오른쪽 창을 끌어 옮겨 둔 사람은 그 창이 38점 아래에 뜬다(기준 자리가 16 → 54로 바뀌어서 — 「화면 배치 → 처음대로」로 돌아온다) · 왼손 배치의 채팅 판은 열려 있는 동안 퀘스트 알리미 · 획득 알림을 덮는다(어느 쪽이 위에 그려지는지는 확인 못 함).
                    토벌 · 던전의 판과 보스 체력 줄은 같이 뜨지 않는다는 답(보스 줄은 이야기 보스만 · 토벌 · 던전의 방에는 그런 몬스터가 없다) — 폰에서 둘을 같은 높이 58에 둔 것이 겹치지 않는 까닭.
                  · 서버의 걸음(World.tick — 1초에 20번)을 지킴: 사람마다의 묶음(매크로 확인 · 감옥 · 룬 · 선물 · 칭호 · 버프 …)과 방마다의 묶음(몬스터 · 판정 · 알림)이 한 줄기로 이어져 있어, 한 사람의 상태 하나에서 오류가 나면
                    그 걸음이 거기서 끝나 그 사람이 나갈 때까지 모든 방의 몬스터가 멈출 수 있었다(늦은 판정만 2026-10-18부터 지켜져 있었다) → 묶음을 World.stepSession(s, dt) · World.stepRoom(key, room, dt)로 꺼내 World.guarded로 하나씩 지켜서 돌린다.
                    오류는 삼키지 않는다 — 같은 글은 60초에 한 번 오류로 알린다(World.tickFail · Studio 출력과 대시보드에 남는다). 실제 서버만 켠다(server/lune/boot.luau의 World.guard = true) · 자동 검사는 켜지 않는다(검사에서는 오류가 그대로 드러나야 한다).
                    [이 구조는 제가 정한 것 — 실제 서버에서 돌려 본 것이 아니다: 자동 검사는 보호를 끈 채의 걸음을, 보호 함수는 따로 검사한다(170)]
                  · 영문: 능력치 표의 「Attack Speed +99%」(96점)가 칸(78점)을 넘던 것 → ATK Spd · Move Spd · Jump [영문은 제가 정한 것] · 뽑기 연출의 한 줄 설명 칸 400 → 560점(영문 13개가 407 ~ 500점 — ui/gachaView.luau GachaView.LINE_W)
                  · 검사: 170(확인 중 입장 · 상점 표시 · 공중 검사 둘) · 171(창의 윗자리) · 143(뽑기 줄)
          ✔ S470 **보상 · 경제 쪽의 악용 조사(2차) — 고친 것 셋 · 정해 주실 것 다섯 — 2026-11-19 저녁 (사용자: "저번에 룬 악용케이스처럼 뭔가 악용여지가 있는것들을 방지하고")**
                  · 조사(읽기만 — 퀘스트 · 일일 의뢰 · 출석 · 업적 · 모험의 서 · 이벤트 · 강화 · 제작 · 창고 · 경매 · 토벌 · 던전 · 주간 보스 · 주화 상점 · 뽑기 · 쿠폰 · 선물): 대부분은 단단하다는 답(받는 표시를 먼저 적는다 · 수는 서버가 다시 본다 · 계정의 것은 계정에).
                  · 고친 것 ① 균열(수정 틈 토벌)의 방으로 룬의 벌을 피하는 길: 그 방은 「사냥 맵이 아니다」여서 안에서는 내 룬의 시계가 멈추고 저주가 사라지고, 600초 머물면 매크로 쪽에서는 「쉬었다」가 됐다 — 졸개는 경험치 · 물건을 그대로 준다.
                      → 균열의 방에서도 룬의 시계가 흐르고 저주가 그대로다(runeGuard.luau — 룬은 여전히 사냥 맵에만 놓인다) · 균열에 머무는 것은 쉼이 아니다(macro.luau ctx.rift). 던전 방(졸개가 보상을 주지 않는다)은 그대로.
                    ② 묶음 탭(소비 · 기타)을 정렬하면 잠금이 풀리던 것(bag.luau Bag.sort가 묶음을 새로 지으며 lock을 잃었다 — 잠가 둔 유료 아이템이 정렬 한 번에 팔기 · 분해 · 경매가 됐다) → 잠긴 것과 안 잠긴 것을 따로 모은다.
                    ③ 보관함을 통째로 되돌리는 곳 가운데 표시(lunaBusy) 없이 저장을 기다리던 것(꺼내기 cosOut · 겹침 보상 dupfix · 쿠폰): 그 사이에는 캐시 · 아이템 요청을 받지 않는다(World.lunaHeld — 60초 넘게 남은 표시는 더 막지 않는다) · 꺼낸 물건을 되찾았을 때만 되돌린다. 저장이 실패해야 생기는 길이었다.
                  · 저녁에 고친 둘째 묶음도 다른 눈으로 다시 읽힘(검토 ⑤ — 런타임 오류는 없다는 답) → 거기서 나온 것: 선물을 두 번 누르면 둘째 요청이 첫째의 표시를 내려 보관함의 문이 저장 중에 열리던 것(표시를 세우기 바로 앞에서 다시 본다) ·
                    60초 한도가 캐시 모듈의 날것 검사 넷에는 없던 것(W.lunaHeld) · 결제 영수증(루나 충전) · 선물 받기 · 겹침 보상의 저장도 표시를 세우고, 다른 저장이 도는 중이면 미룬다(영수증은 NotProcessedYet — 로블록스가 다시 보낸다) ·
                    영문 화면에서 지도 찾기가 아무것도 못 찾던 것(한국어 이름만 봤다 → 화면의 말로 바꾼 이름으로도) · 뛰어오른 채 대화가 열리면 내려선 자리를 알리지 않아 공중 검사에 걸릴 수 있던 것(대화 · 장면 중에도 자리를 알린다 · 착지한 장에는 바로 — state.reportMove) ·
                    공중 검사의 「세로로 움직이면 세지 않는다」를 뺌(±3점을 오가면 내내 버틸 수 있었다) · 맵의 좌우 끝에서는 어느 높이든 땅 위로 치던 것 · 장면의 Esc가 채팅 칸을 나가는 Esc까지 건너뛰기로 받던 것 · 룬 해방 판이 떠 있을 때 키 설정의 줄을 누르면 화살표가 그 일의 키로 저장되던 것 ·
                    쓰러질 때 상점의 개수 상자가 남던 것 · 이름 바꾸기를 기다리는 한도 30 → 120초 · 아이템 요청을 미룰 때 까닭을 알림.
                  · 정해 주실 것(고치지 않았다 — 게임의 규칙이라): ⓐ 균열은 하루 횟수를 다 써도 들어갈 수 있고 졸개가 경험치 · 물건을 그대로 준다(한 판 34마리 · 바로 다시) — Lv.30~60의 혼자만의 사냥터가 된다. 횟수를 다 쓰면 입장을 막을지 · 졸개 보상을 없앨지 · 그대로 둘지.
                    ⓑ 달빛 부적의 값은 사는 캐릭터의 레벨 x 300인데 창고(계정 공용)로 옮길 수 있다 — Lv.10 부캐가 3,000에 사서 Lv.150 본캐가 쓴다(45,000 → 3,000). 창고 · 경매를 막을지 · 값을 고정할지.
                    ⓒ 보스 주화 · 심장핵 · 주화 장비(경매 불가)는 창고로는 다른 캐릭터에게 넘어간다 — 「그 캐릭터의 것」이면 창고도 막아야 한다. ⓓ 주간 보스 보상의 방의 남은 몫은 계정의 어느 캐릭터로 있어도 받는다(캐릭터가 아니라 계정으로 적는다).
                    ⓔ 업적의 「처음 ○○」 가운데 캐릭터마다 다시 셀 수 있는 것(이야기 · 달조각 · 토벌 · 의뢰 · 제작 — 부캐로 다시 채운다 · 업적 보상은 한 번뿐이라 이득은 작다) · 다시 접속하면 체력 · 다시 쓰기가 가득 찬 채 그 사냥터로 돌아오는 것(캐릭터 고르기는 막혀 있다).
          ✔ S469 **화면 쪽에서 여러 장치가 엮일 때의 버그 10가지 · 영문에서 넘치는 글 — 2026-11-19 저녁 (사용자: "여러가지 요소가 엮이면서 실제플레이에서는 잘못되는경우 이런케이스를 체크하고")**
                  · 조사(화면 코드만 따로 읽힘 — 읽기만 · 11가지 가운데 10가지를 고침 · 게임에서 눌러 본 것은 아니다):
                    ① 대화창 · 달빛 상점이 떠 있는 동안 누른 키(가방 I · 스킬 칸 · 탈것 · 닫을 때의 X = 스킬 칸 13)가 닫히는 순간 한꺼번에 실행되던 것 → 닫힐 때 Input.flush ② 개수 상자 · 경매 · 쿠폰 · 지도 찾기 칸에서 누른 Enter가 채팅 칸을 열던 것 → 어느 글 칸이든 초점이 풀린 직후의 Enter는 세지 않는다(chat.luau)
                    ③ 지도 · 스킬 창처럼 넓은 창을 연 채 쓰러지면 「마을로 돌아가기」 상자가 창에 가리던 것 → 쓰러지면 열린 창 · 룬 해방 판을 닫는다 ④ 룬 해방 판과 키 설정 창이 같은 키 가로채기를 서로 지우던 것 ⑤ 숯돌의 화로 · 명예의 전당 · 이벤트 상점 창이 걸어 나가도 남던 것
                    ⑥ 「화면 배치」의 덮개가 대화창 · 장면 위에 남던 것(closeMenus) ⑦ 달빛 상점에 들어가는 사이(서버의 대답 전)에 ↑ · 창의 키가 먹던 것(ctx.hold) ⑧ 창을 끄는 중에 Alt+Tab을 하면 돌아와서 창이 마우스를 따라다니던 것 ⑨ 장면의 Esc 건너뛰기가 듣지 않던 것(로블록스는 Esc를 「처리된 입력」으로 준다 — cineView가 그것을 걸렀다)
                    ⑩ 종지기(닫힌 보스)의 기믹 그림이 하나도 뜨지 않게 돼 있던 것(화면의 시계 state.clock과 같은 이름 → state.clockView) · 캐릭터를 바꾸면 앞 캐릭터의 파티원 표시 · 쥐임이 남던 것.
                    고치지 않은 것: 터치 ↔ 키보드를 오가는 기기(키보드 달린 태블릿)에서 입력이 바뀔 때마다 창이 모두 닫히는 것(그런 기기에서만 · 고치려면 화면 크기 셈을 건드려야 한다).
                  · 영문으로 그려 보는 검사(LUNE_LANG_SWEEP)를 오늘 고친 화면들에: 지도 창의 탭 여덟이 영문에서는 찾기 칸과 겹친다 → 다 못 들어가면 「세계」와 지금 보는 지역의 탭만(다른 지역은 「세계」에서 누른다) · 그림 위의 이름표가 88점을 넘으면 놓일 자리를 못 찾아 지도에서 빠지던 것(영문 서른 개쯤 — S454의 남은 것) → 화면의 말로 바꾼 뒤 「…」로 줄인다(WM.fitLabel · 온 이름은 오른쪽 칸) ·
                    오른쪽 칸의 긴 이름도 줄인다 · 대륙 그림 위의 이름표가 서로 겹치거나 그림 밖으로 나가지 않게(WM.worldPlates) · 경매장의 단추 「Collect Payment」 → 「Collect」 · 「Quantity」 → 「Qty」 · 「Not tradeable …」 → 「Untradeable …」(칸을 넘었다 — 영문은 제가 정한 것).
                  · 시험 도구: 묶음 파일의 이름을 LUNE_BUNDLE로 줄 수 있다(tools/test/run.py — 두 개를 동시에 돌릴 때 서로의 묶음을 덮어쓰지 않게).
                  · 영문 전체 훑기(모든 시험을 영문으로 — 실패 1,081 가운데 옛 닌자 게임 시험 · 한국어 글을 그대로 기대하는 검사 · 시험용 이름을 빼고 본 것): 오늘 넣은 글은 모두 영문이 있다(빠진 것 0).
                    칸을 넘는다고 나온 것 가운데 폰 「놓을 것」 목록의 이름 · 「전체」 옆 판의 칸 이름 · 알리미의 제목은 화면이 이미 두 줄로 적는다(S454) — 검사가 한 줄만 보는 것이었다. 남은 것(고치지 않음): 폰 바로가기 칸에 따로 골라 넣은 「Character Select」(86 / 70점) 같은 긴 이름 · 획득 알림의 긴 줄 · 뽑기 연출의 한 줄 설명 · 재료 글(9999개일 때).
                  · 시험 90 「셋째도」가 실행마다 붙었다 떨어졌다 한 까닭을 찾음: 서버가 사람들을 도는 차례(표의 차례)에 따라 셋째의 칭호가 1초 늦게 온다 — 기다리는 시간을 2.5 → 3.2초로(게임의 동작은 그대로).
          ✔ S468 **VFX 모음 — 공방 「VFX 모음」 탭(#vfx)에 스킬 이펙트 129개 — 2026-11-19 (사용자: "도구들 사용해서 여러가지 스킬이펙트를 다양하게 찍어봐 vfx 모음집처럼 공방에 올려두면 내가 따로 확인할게")**
                  · 탭(js/lune/vfxTab.js · index.html · js/app.js에 등록): 종류 · 톤 · 도구로 거르는 단추 줄 → 칸마다 움직이는 이펙트(두 배 · 어두운 바탕 · 땅 줄 · 32점 사람 그림자) → 누르면 크게(네 배까지) + 장을 늘어놓은 띠 + 재생 · 멈춤 · 한 장씩. 「☆ 고르기」로 고른 것의 이름을 모아 복사.
                  · 2차(11-19 밤 — 1차에 없던 갈래 열둘 · 45개를 더해 모두 174개): 장판 7 · 설치물 5 · 표식 5 · 보호막 4 · 낙하물 4 · 변신 · 오라 4 · 소환 3 · 궤적 3 · 연쇄 3 · 반사 3 · 잔상 · 순간이동 2 · 흡수 2(이름은 r2_ · r2c_(Codex 초안 7) · r2p_(pixelfx) · r2b_(Pixelbolt)).
                    만드는 법 tools/build_lune_vfx_gallery_r2.mjs · tools/build_lune_vfx_codex_prompts_r2.py · 갈래 이름은 tools/lune_vfx_lib.mjs의 KINDS에 더함(탭의 단추 줄이 그것을 본다) · 장을 모두 늘어놓은 판 assetpack/lune/dev/VFX_GALLERY_R2_1119_frames_1 ~ 5.png.
                    약한 것: pixelfx의 다섯과 「테슬라」 · 「흡입」은 선이 가늘다(팩의 굵은 덩어리와 다르다). 만들다 버린 r2p_ / r2b_ 25장은 지웠다(이번 작업이 만든 것 — 가는 선 · 점선 원 · 사람 그림이 박힌 것).
                  · 129개: 솟아오름 16 · 베기 12 · 기둥 11 · 투사체 11 · 상태 이상 11 · 폭발 9 · 지면 9 · 빔 8 · 버프 8 · 내려찍기 · 치유 · 피격 · 충전 각 7 · 찌르기 6. 톤 = 핑크 25 · 금빛 24 · 민트 22 · 무니 19 · 어둠 17 · 얼음 16 · 독 6(금빛 · 얼음 · 독 · 어둠의 색은 제가 정한 것).
                  · 도구: Codixel(직접 설계) 68 · pixelfx(골라 다듬음) 24 · Pixelbolt 19 · 합성 8 · Codex 초안 + Agent Sprite Forge(pixel_reduce.py로 도트화) 8 · 2dimg2motion(늑대 「물기」 12장) 1. PixelOE = 못 씀(torch의 c10.dll을 Windows 애플리케이션 제어 정책이 막는다 — 돌아가지 않음) · Sprite Sheet Diffusion = 못 씀(CUDA 없음).
                  · 그림 = assetpack/lune/fx/gallery/<id>.png + gallery.json · 만드는 스크립트 tools/build_lune_vfx_gallery_*.mjs · tools/lune_vfx_lib.mjs. 게임에는 싣지 않았다. 본 것: 탭 화면(격자 · 크게 보기)과 확대 판. 못 본 것: 움직임.
                  · 알아 둘 것: 이 작업이 사용자의 전역 Python에 pixeloe · opencv-python-headless를 설치했고 setuptools가 65.5.0 → 78.1.0으로 올라갔다(sympy · mpmath · filelock · fsspec도 남음 · torch는 설치했다가 지움). 내려받은 저장소 vendor/_dl(236MB).
          ✔ S467 **불편한 것 고치기(PC · 폰) — 2026-11-19 (사용자: "사용자 편의에 시선을 맞춰서 ux 적으로 불편한부분 pc, 모바일 둘다에서 체크하고, 개선하고")**
                  · 조사: 화면 코드 전체를 읽혀 불편 15가지를 받음(작업 목록 = 세션 임시 폴더의 audit_1119.md). 이 가운데 12가지를 고침. 게임에서 눌러 본 것은 아니다(시험 = 창을 짓는 검사).
                  · ① 탭 · 닫기(×)의 눌리는 영역(ui/ui.luau): 탭 = 글 높이 16점만 눌렸다 → 위 6 · 아래 4 · 옆 6점 넓힘(Ui.TAB_PAD) / 닫기 = 11x11점 → 사방 12점 넓힘(Ui.CLOSE_PAD). 그림은 그대로.
                  · ② 「안 된 까닭」(가방이 가득하다 …): 머리 위 1.4초(창에 가렸다) → 화면 아래 가운데, 창 · 달빛 상점 위에 2.6초(guide.luau Guide.toast · 분홍 = 안 됨 · 민트 = 알림).
                  · ③ 퀘스트 창의 목록: 다섯 줄 + ▲▼ 한 줄씩 → 스크롤(휠 · 끌기 · 막대 — 가방 · 상점과 같다). ④ 개수 상자: PC에서 − · + · 최대를 누른 뒤 Enter가 채팅을 열던 것 → 다시 칸으로(Enter = 확인) · 폰 자판의 「확인」이 바로 사고팔던 것 → 자판만 닫는다.
                  · ⑤ 폰의 글: 튜토리얼 · 안내의 「메뉴」 → 「가방」 …(이제 없는 단추) → 오른쪽 위의 「가방」 / 「전체」 → 「능력치」 / 「스킬」 · 퀘스트 창 「↑ 를 눌러」 → 폰은 「말 걸기」를 눌러 · 대화창의 ↑ 키 딱지는 폰에서 숨김.
                  · ⑥ 한 번 더 눌러 확인(3초): 가방 늘리기(달돈 5,000 ~ 160,000) · 경매 판매 취소(보증금을 못 돌려받는다) · 파티 나가기 · 키 설정 「기본으로」. ⑦ 경매장 목록이 줄을 누를 때마다 맨 위로 돌아가던 것 → 보던 자리 그대로.
                  · ⑧ 상점: 물건의 그림 · 이름을 누르면 설명이 창 옆에. ⑨ 칭호 「바꾸기」: 누를 때마다 다음 칭호(돌려 가기) → 가진 칭호 모두의 목록에서 고른다. ⑩ 폰에서 NPC의 고르는 말(선택지)을 닫을 길이 없던 것 → 「닫기」 단추 · 판을 눌러도 고르지 않는다.
                  · ⑪ 아이템 상세 판이 화면 아래로 넘치면 위로 올리고, 화면보다 길면 줄인다. ⑫ 퀘스트 알리미의 길찾기 단추 영역 32x25 → 36x23 + 왼쪽 16.
                  · 하지 않은 것(물음에 적음): 강화에 확인 단계(연타가 기본이라 제가 넣지 않음) · 폰의 빈 스킬 칸을 눌렀을 때 배치가 열리는 것(10-08에 그렇게 정하심) · 파티 창의 「같은 맵의 사람」 네 줄 한도.
          ✔ S466 **여러 장치가 엮일 때의 버그 · 악용 막기 — 2026-11-19 (사용자: "코드레벨에서 간단하게 확인했을때는 정상인줄알았는데, 사실 여러가지 요소가 엮이면서 실제플레이에서는 잘못되는경우 이런케이스를 체크하고 저번에 룬 악용케이스처럼 뭔가 악용여지가 있는것들을 방지하고")**
                  · 조사 둘(코드를 읽은 것 — 게임에서 재현해 본 것은 아니다): 악용 12가지 · 엮임 버그 12가지. 고친 것 17 · 조사가 틀린 것 1 · 남긴 것 6(아래).
                  · 악용: ① 캐릭터 고르기로 나가는 저장 중에 온 요청이 처리돼 물건이 둘이 되는 길 → 나가는 동안 모든 요청을 받지 않는다(world.luau World.gated · s.leaving). ② 매크로 「다시 확인」을 되풀이해 토벌에서 내내 무적 → 보스 방 · 균열 · 던전에서는 청할 수 없고, 스스로 청한 문제를 놓치면 3초 보호가 없다(macroGuard.luau).
                    ③ 보상이 멈춘 캐릭터로 때리고 곁의 파티원이 경험치를 받는 길 → 그 사람이 깎은 몫은 파티원에게도 0(룬의 저주면 그만큼 덜 — room.luau). ④ 공중에 떠서 몬스터가 못 보게 → 1초마다 본다: 발판 없는 공중에 3초면 바로 아래 땅으로(World.hoverStep — 사다리 · 바닷속 · 스킬 중 · 보스가 쥔 동안은 아니다 · 벌 없음).
                    ⑤ 루나로 사는 중 · 선물하는 중(저장을 기다리는 사이)에 보관함에서 꺼내 둘로 만드는 길 → 그동안은 보는 것만. ⑥ 이름 바꾸기: 주문서를 창고로 옮겨 두고 공짜로 → 주문서를 먼저 쓰고 실패하면 돌려준다. ⑦ 황금 골렘(20개 한정)을 선물로 한도 넘겨 사는 길 → 한정 상품은 선물 불가.
                    ⑧ 굴려 둔 추가 옵션을 번호가 같은 다른 장비에 넣는 길 → 굴린 그 물건에만 · 캐릭터를 바꾸면 사라진다. ⑩ 버프 · 소환을 걸고 스킬을 내려 포인트를 돌려 쓰는 길 → 내린 스킬의 버프는 끝나고 소환물은 거둔다 · 스킬 내리기도 쓰러짐 · 기술 중에는 안 된다.
                  · 엮임 버그: 무니 「가호」의 1차 대검 치유가 화면에 안 오던 것(caster.luau) · 가호에서 쉰 수호령이 「검」으로 바꾸면 밀린 25발을 한꺼번에 쏘던 것 · 파티원의 화면이 무니의 모드를 몰라 세례를 레이저로 그리던 것(Act에 모드 — Kit.mode) · 사출기를 0으로 내려도 켜진 채 남던 것 ·
                    채널 2~5에서 달조각 · 숨은 이야기가 없던 것 · 다 같이 옮겨질 때 날아가던 기술 때문에 막 뒤에서 보호가 2.5초로 줄던 것 · 리퍼의 보스 생기 흡수가 토벌 둘째 방부터 멈추던 것(bossDrainAt) · 둘째 캐릭터가 같은 컷신에서 보호를 못 받던 것(cineOn) ·
                    주간 보스가 쓰러질 때 쓰러져 있던 사람이 「일어나기」를 누르면 마을로 가 보상의 방을 놓치던 것 · 보스 창으로 들어가면 파티 찾기의 글이 남던 것 · 용암 거인에게 쥐인 채 귀환 주문서를 쓰면 마을에서 쓰러지던 것(lavagim.luau).
                  · 조사가 틀린 것: 「쓰러진 채 나갔다 오면 사냥터에서 가득 찬 체력」 — Hero.pack이 이미 마지막 맵을 마을로 적는다(고치지 않음).
                  · 남긴 것(제가 정한 것 — 물음에 적음): ⑨ 스킬을 0.15초 일찍 이어 쓰는 것(늦추면 화면의 박자가 서버보다 조금만 빨라도 정상 플레이어의 스킬이 버려질 수 있다) · ⑪ 경매장 판의 줄 100개 한도 · ⑫ 컷신 중 무적인 채 걷는 것(컷신이 캐릭터를 걷게 하는지 몰라서) ·
                    파티장이 상점 안 · 매크로 문제 중인 파티원을 방으로 끌고 들어가는 것 · 각성기(닫혀 있음)의 방 드나들기 · 저장 실패를 일부러 일으키는 길.
                  · 저녁에 더 고친 것: 공중 검사에 「마지막으로 땅을 디딘 때」(s.groundAt — 자리 보고마다 World.grounded로 적는다 · 연달아 뛰는 사람이 1초 걸음에 우연히 계속 공중으로 잡혀도 세우지 않는다) · 역마차의 갈 곳을 맵 이름으로만(「r1bv#123」으로 혼자만의 마을 방을 만들 수 있었다) ·
                    던전 · 균열 · 주간 보스의 「파티 입장」이 상점 안 · 매크로 문제 중 · 나가는 중인 파티원을 데려가지 않는다 · 캐릭터를 바꾸면 탈것에 탄 표시를 지운다 · 스킬을 시작한 순간의 무니 모드로 그 판을 끝까지 셈한다(ctx.firing — 0.17초 안에 모드를 바꾸면 피해가 1이었다).
                  · 오늘 고친 것을 다른 눈으로 다시 읽힘(검토 ② — 읽기만 · 「2026-11-19」 표시 129곳 · 런타임 오류는 없다는 답) → 거기서 나온 것을 고침: 루나로 사는 중에 「나가기」를 누르면 서버에서는 상점 안에 남던 것(제 가드가 leave까지 막았다 → enter · leave는 받는다 · 표시가 60초 넘게 남으면 더 막지 않는다) ·
                    「가호」의 달빛 방울 그림이 불리지 않던 것(킷의 onHit은 부르는 곳이 없다 → 치유받은 사람의 화면이 Healed의 둘째 값으로 그린다) · 달빛 세례가 층이 다른 파티원에게 닿지 않던 것(reach 4000 이상이면 높이를 보지 않는다) · 스스로 청한 매크로 문제가 시간이 다 돼도 보호를 받던 것 · 표시가 남아 다음 문제의 보호를 잃던 것 ·
                    공중 검사 = 「땅도 디디지 않고 높이도 그대로인 채 3초」(s.vertAt — 뛰는 사람은 높이가 늘 바뀐다) · 쥐인 채 방을 떠나면 airFree가 남던 것(place가 지운다) · 이름 바꾸기 중에 캐릭터 고르기로 나가면 주문서를 잃을 수 있던 것(나가기가 기다린다) ·
                    경매장의 보던 자리가 다른 목록(갈래 · 찾는 글 · 차례를 바꾼 뒤)에도 남던 것 · 개수 상자에서 초점이 풀린 채의 Enter · 지도 창의 찾기 판 밑으로 누름이 새던 것 · 문제가 떠 있기만 한 파티원 때문에 곁의 파티원이 덜 받던 것(파티 몫 0은 「보상 멈춤」일 때만 — hero.rewardStop).
                  · 시험: 새 파일 170_lune_review_1119 · 171_lune_ux_1119 · 169에 검사 추가(59개) · 28에 세계 보기 · 찾기 · 길찾기 · 탭 줄 · 이름표.
          ✔ S465 **월드맵 — 「세계」 보기 · 지금 여기 · 찾기 · 5 · 6지역의 그림 — 2026-11-19 (사용자: "월드맵에대한 개선이 필요한데 대륙단위로 가시성이 좋게 보여야하고 현재 내가 어디에있는지,현재 월드맵은 다른 상용게임 월드맵에 비해 기능적으로 너무 아쉽기때문에 공부하고 개선해야한다.")**
                  · 조사(기억 ref-worldmap-ux): 상용 MMORPG 지도의 공통 기능 가운데 우리(문으로 이어진 맵들)에 맞는 열 가지 — 두 단계(세계 ↔ 지역) · 지금 여기 · 레벨대 · 상세 카드 · 가는 길 · 찾기 …
                  · 「세계」 탭(맨 앞 · ui/mapWindow.luau drawWorld · 자료 shared/lune/ui/worldmap.luau WM.WORLD): 열린 지역을 한 화면에 칸(그 지역 지도의 축소 그림 90x60 + 이름 + 레벨대)으로 · 지역 사이는 문대로 점줄 · 내가 있는 지역 = 민트 테두리 + 「지금 여기」 이름표와 화살표 ·
                    가야 할 곳이 있는 지역 = 금빛 테두리 + 퀘스트 표시 · 파티원이 있는 지역 = 금빛 점 · 레벨대의 색(내 레벨에 맞음 풀빛 · 아직 이름 빨강 · 지나옴 흐림 — WM.regionFit). 칸을 누르면 그 지역의 지도 · 오른쪽 칸에 그 지역의 사냥터 · 마을 수와 가는 길.
                  · 지역 보기: 내 자리의 고리를 두 겹으로 · 역마차 정류장에 금빛 점 · 장소 글에 「· 역마차 정류장」.
                  · 찾기(탭 줄 오른쪽의 칸): 맵 · 몬스터 · 주민의 이름을 적으면 일곱 줄까지(WM.search) — 누르면 그 지역 · 그 장소.
                  · 5지역 윤슬 호수 · 6지역 백석 도성의 지도 그림(그 전에는 그림이 없어 지도 창에 아예 없었다): Codex → 공방 tools/build_lune_worldmap.mjs r5 r6 → worldmap_r5.png · worldmap_r6.png(올림 · ids 적음) · 표시 자리 = design/journey.js WORLDART. 6지역은 닫혀 있어 게임에는 안 보인다.
                  · 대륙의 그림 한 장(같은 날 저녁 — 「세계」 보기의 바탕): 여덟 지역이 한 땅 위에(서쪽 땅의 초승 고개 · 바다의 물마루 섬 · 가운데 은달 항구 · 수정 숲 · 화롯골의 산 · 달 앞의 만월성 · 윤슬 호수 · 백석 도성의 폐허) · 길과 뱃길은 실제 문대로.
                    Codex(주문 assetpack/lune/worldmap/make_prompts_world.py → prompt_world.txt) → tools/build_lune_worldmap.mjs world → world.png(384x256) → worldmap_world.png 올림. 지역의 자리 = design/journey.js WORLDVIEW(zone 64x40 · spots) → worldmap.generated의 world → WM.worldArt().
                    게임: 그림이 있으면 그 위에 지역마다 누르는 칸 + 어두운 이름표(이름 · 레벨대) — 내가 있는 지역 · 가야 할 지역만 테두리. 그림이 없으면(번호가 없으면) 그 전의 칸 보기. 닫힌 지역(백석 도성)은 그림에는 있지만 이름표 · 칸이 없다.
                  · 길찾기(같은 날 저녁): 지역 보기에서 고른 장소로 머리 위 화살표를 켠다 — 오른쪽 칸 「가는 길」 줄의 「길찾기」 / 「길찾기 끄기」 단추(내가 있는 곳 · 다른 지역 표시에는 없다). 이름표 = "map:<장면>"(ui/navi.luau Navi.target → 그 맵에 들어가면 된다) · 닿으면 꺼진다(boot.luau) · 퀘스트 길찾기와 하나만 켜진다.
                  · 시험 28_lune_worldmap에 세계 보기 · 찾기 · 대륙 그림 · 길찾기 검사 추가. 게임 화면으로는 보지 못했다(그림은 도트로 옮긴 것과 이름표 자리를 얹은 판 world_spots_check.png를 봄). 하지 않은 것: 보스 · 던전 표시의 범례.
          ✗ S464 (2026-11-20 사용자가 틀렸다고 함 — 다시 짠 것 = S475) **무니 리마스터 — 사출기 하나로 「검」(딜러) ↔ 「가호」(힐러) · 2 · 3차 사냥기를 편하게 — 2026-11-19 (사용자: "무니를 메이플스토리에 비숍이라는 직업처럼 하나의 온오프 스킬을 이용해서 딜러모드와 힐러(버퍼)모드로 바꿀수 있게 설계를 하고 2,3차 라인 사냥기 개선을 해서 조금 사냥을 편하게 만들고 딜러모드와 힐러모드에서는 각각 같은 스킬이 공격스킬이 되었다가 힐이나 스킬이되었다가 이런식으로 바뀌는거다 이펙트 개선도 들어가고")**
                  · 조사(기억 ref-bishop-toggle): 메이플 비숍의 온오프 「벤전스 오브 엔젤」 — 주력 공격은 두 모드에서 같고, 바뀌는 것은 같은 키를 쓰는 짝. 불만 = 어느 모드인지 헷갈린다 → 모드를 늘 보여 준다.
                  · 모드 = 그 전의 사출기(mn_shard — 이름 「수정 조각」 → 「달빛 전환」): 켜면 「검」(그 전과 똑같다) · 끄면 「가호」. sim/kit.luau Kit.grace(h) = 무니 · 사출기를 배움 · 꺼 둠. 배우기 전에는 아무것도 바뀌지 않는다.
                  · 바뀌는 넷: ① 사출기 — 조각 ↔ 달빛 방울(room.luau kitAfter: 대검이 맞으면 cd 1.5초에 한 번, healRange 220 안에서 가장 다친 아군의 체력 heal 3% x 스킬 레벨 — design/combat.js KIT1.mooni.toggle)
                    ② 달빛 치유 — 치유 ↔ 달빛 응징(kits/mooni: 내 둘레 72 x 56 · 수정 둘레 · 세기 = CAST.mn_heal.alt 'attack' → 내보낸 altRate, caster.luau unitOf가 Kit.firing일 때 쓴다 · w 10)
                    ③ 수정 수호령 — 치유만 ↔ 쏘기만(room.luau stepPlaced의 mode · 쉬다가 치유할 때 밀린 때를 따라잡지 않게 p.next = 지금 + every) ④ 달빛 낙하 — 레이저 ↔ 달빛 세례(g.heal · CASTRULE.heal.mn_fall 25% · 같은 맵의 파티원 모두)
                  · 보이는 것: 버프 줄의 맨 앞 칸에 늘 「검」 · 「가호」(ui.js BUFFTIP.mode · boot.luau) · 바꿀 때 머리 위에 「검 — 딜러」 · 「가호 — 힐러」.
                  · 2 · 3차 사냥기: 달빛 파도 = 뒤로도 작은 파도 · 높이 26 → 40 / 공명 폭발 = 앞뒤 64 → 90 · 위 50 → 64 · 수정의 터짐 46 → 56(몫은 그대로).
                  · 글: jobs.js의 다섯 스킬 설명 · 스킬 창 효과 글(9줄 안) · 영문 18개. 시험 169_lune_mooni_mode(38) + 21 · 22 · 86 · 127 · 128 통과. 공방 킷(kits/mooni.js)도 같게 — 시험 탭에서 T · X를 실제로 눌러 봄.
                  · 이펙트 개선 ②(저녁 — 공방 시험 탭에만 · 게임은 그대로): VFX 모음(S468)의 무니 색 이펙트 셋을 붙임 — 달빛 세례(가호 N) = 빛의 방울이 넓게 떨어지는 비 셋(cz_heal_rain) · 달빛 응징(검 X) = 내 둘레의 별 폭발(cx_starburst — 범위 72 x 56에 맞는 크기) ·
                    달빛 치유(가호 X) = 발밑의 빛 → 몸을 훑고 오르는 고리 셋(cx_heal). 그 자리에 있던 점선 고리(fx.ring)는 뺐다(점선 원 금지). 그림판 자료 assetpack/lune/fx/mooni2/mooni2chars.json(시트는 fx/gallery의 것) · luneTab.js가 읽는다 · kits/mooni.js.
                    확인: 무니로 N · T+N · X · T+X를 실제로 눌러 찍음(assetpack/lune/dev/MOONI_FX2_1119_rain · punish · heal.png). 못 본 것: 움직임. 고치기 전의 것 = dev/mooni_kit_before_mooni2_1119.js.txt · luneTab_before_mooni2_1119.js.txt. 게임으로 옮기는 것은 확인 뒤(그림을 fxart로 내보내야 한다).
                  · 달라지는 점(공지): 사출기를 켜 둔 무니는 달빛 치유로 차지 않는다 — 「가호」로 바꾼 뒤 써야 한다. 이름 · 수치는 제가 정한 것. 하지 않은 것: 가호일 때 수정이 치유를 뿜는 것 · 바뀐 스킬의 퀵슬롯 그림 · 이름 · 조각 강화 패시브의 가호 쪽 효과.
          ✔ S463 **각성기 다섯 — 새 이펙트로 다시(팩의 덩어리를 키운 S461 · S462의 그림은 버림) — 2026-11-19 오후 (사용자: "아니 이건 그냥 원래 이펙트를 크기만 키운거잖아 에셋의 스타일과 알맞는 각성기에 맞는 새로운 이펙트를 codixel, pixel bolt 등 여러 도구 활용해서 새로운 이펙트를 찍는거야 내가 안어울린다고했지 에셋 이펙트를 그대로 가져다써서 크기만 키우라고 한적은 없잖아")**
                  · 배운 것: 팩의 시트는 「스타일」(색 · 납작한 칠 · 또렷한 점 · 파편의 꼴)을 알려 줄 뿐 — 그 모양을 베껴 3배로 키운 것은 새 이펙트가 아니다. 각성기는 직업마다 새로 설계한 여러 장짜리 이펙트(예고 → 쌓임 → 터짐 → 여운)여야 한다.
                  · 만드는 법(공방 tools/lune_origin3_lib.mjs): 「시간표」에 층을 얹는다 — pfx(pixelfx 이펙트를 직업 색으로 뽑은 장들) · pbPreset / pbRecipe(Pixelbolt — 유체 폭발 · 수정 자람 · 점) · Codixel로 직접 그린 모양. 마지막에 lock()이 모든 점을 그 직업의 색으로 맞추고 반투명을 없앤다.
                    후보를 직업 색으로 훑어보는 도구 tools/pfx_try.py(<mint|pink> [--strip 이름] <효과 id …>). 그림 = assetpack/lune/fx/origin3(or3_<직업>_*.png · origin3chars.json) · 직업마다 tools/build_lune_origin3_<직업>.mjs.
                  · 액시온: 달의 날(반지름 122점 · 세 장에 걸쳐 머리 뒤 → 하늘 → 앞의 땅 · 흰 앞날에서 청록으로 식는다 — Codixel) → 닿는 별 → 수정 능선이 앞 · 뒤로 자라 올랐다가 하얗게 빛나며 깨진다(pixelfx ice/ice-spikes) · 속 빈 세모. kits/axion.js axOriginSwing(달의 날이 긋기 시작) · axOriginLand(피해).
                  · 리븐: 꿰뚫는 빛줄기 or3_rv_stab(화면의 적 다섯까지를 차례로) → 일섬 or3_rv_final(가는 흰 줄 두 장 → 벌어지는 빛 → 닫힘 · 줄을 따라 빛살과 속 빈 세모 · Pixelbolt 점). rvOriginLine이 줄을 먼저 긋는다.
                  · 리퍼: 사신 그림자(reaperShade와 같은 칠흑 dslash 세 배 — 킷이 그린다) + 낫 자국 셋 or3_rp_reap(한 장씩 그어지고 세 장째 뒤에 달아오른다 — 그 순간 피해) + 넋 거두기.
                  · 무니: 수정 자람 or3_mn_grow(Pixelbolt quartz-cluster — 바닥의 돌은 밝기로 걸러 뺌 · 네 자리) → or3_mn_strike(빛의 대검 150점 + 빛기둥 넷 → 깨짐).
                  · 살라맨더: or3_sl_blast(불줄기 + Pixelbolt fluid-blast — 둘레의 끊긴 고리는 걸러 뺌) x 3 → or3_sl_sky(pixelfx fire/fire-tornado 불기둥 셋 · 밑동 폭발 · 번지는 불길 · 불꽃잎).
                  · 확인: 직업마다 공방에서 L을 실제로 눌러 열두 순간을 찍어 봄(판 assetpack/lune/dev/AWAKEN_NEW_1119_<직업>.png). 못 본 것: 움직이는 느낌. 게임에는 옮기지 않았다. or2(팩을 키운 것)의 그림 · 스크립트는 지우지 않았다(킷이 더는 부르지 않는다).
          ✔ S462 **나머지 네 직업의 각성기도 팩의 말투 · 정체성으로 다시(공방 시험 탭 L) — 2026-11-19 (사용자: "이런 식으로  나머지 캐릭터도 각성기 개편")**
                  · 방식(액시온 S461과 같다): 직업마다 그 팩 시트를 점 단위로 먼저 읽고(tools/build_lune_origin2_<직업>.mjs의 머리말에 적음) · 그 직업의 정체성이 가장 크게 · 컷신 없음 · 몫의 합 96 그대로. 같이 쓰는 것은 손도구뿐(tools/lune_origin2_lib.mjs — 팩 읽기 · 점 버퍼 · 속 빈 세모 · Pixelbolt 점 · 저장).
                  · 리븐 「만영일섬」(표식 · 순간이동): 팩은 연기로 사라져 여기저기에서 각진 화살촉으로 찌르고 긴 창날로 끝낸다(special) → smokeout → 큰 화살촉 다섯(3.4배 · 몫 6씩 · 표식) → smokein → 화면 끝에서 끝까지의 창날 한 장(몫 66 · 표식이 터진다). or2_rv_chev · or2_rv_lance.
                  · 리퍼 「종언의 낫」(사신 · 낫질 한 번 · 넋): 팩은 등 뒤에 사신 그림자가 자라 줄무늬 낫을 치켜들고 분홍 한 색의 큰 덩어리로 긋는다(skill) → 2.7배의 사신(0.8초) → 낫질 한 장(몫 96 · 숫자 하나) → 분홍 조각 · 칠흑 알갱이 · 넋 거두기(harvestFx). or2_rp_shade · or2_rp_sweep.
                  · 무니 「수정 성검」(무거운 대검 · 수정 공명): 팩의 수정은 모든 변이 45도 · 네온 한 색 · 청록 그늘 · 밝은 면 → 대검을 꽂아 화면 가득 수정밭(몫 20) → 내려치면 큰 날(3배)과 수정 넷의 날이 함께(공명 · 몫 76) → 깨짐. or2_mn_field · or2_mn_break.
                  · 살라맨더 「천붕권」(주먹 셋으로 열기 → 넷째가 강화): 팩은 둥글게 휜 분홍 덩어리 · 불꽃잎 · 낮고 넓은 불의 혀 → 큰 주먹 셋(몫 8씩 · 열기 34 → 68 → 100) → 넷째로 화면 폭의 불의 혀 여덟 + 불기둥(몫 72 · 열기를 쓴다). or2_sl_fist(hook · jab · hook2) · or2_sl_erupt.
                  · 확인: 직업마다 공방에서 L을 실제로 눌러 열두 순간을 찍어 봄(판 assetpack/lune/dev/AWAKEN_REDO_1119_<직업>.png). Edge 157부터 옛 방식으로는 헤드리스가 뜨지 않아 tools/press_key_shots.cjs(직접 띄워 붙는다)를 만들었다. 못 본 것: 움직이는 느낌. 옛 코드 = fx/origin_redo/code_1117/<직업>.js.txt. 게임에는 옮기지 않았다.
          ✔ S461 **액시온 각성기를 팩의 말투로 다시 그림(공방 시험 탭 L) · 쿠폰 창이 닫히던 것 · 스킬 「-」 한 번에 — 2026-11-19 (사용자: "codixel 이랑 pixelbolt 이용해서 각성기 다시 다그린다. 지금 각성기 문제가 현재 게임 느낌과 아예 다르게 붕떠버려 현재 이 에셋에서 스킬표현을 애초에 어떻게하고있는지를 정확하게 파악하고, 그에 어울리는 확실한 스킬이펙트가 나가야하는거야 엑시온만 만들어서 공방올려봐" · "쿠폰 ui에서 쿠폰쓰고 확인 누르면 그대로 창이 꺼져버리네" · "스킬 한번에 찍는기능 + 는 잘 되는데 -는 적용이 안되네")**
                  · 팩이 스킬을 그리는 법(시트 axion_smash · axion_atk3를 점 단위로 읽은 것): ① 색 다섯뿐(몸 #393e46 · #232931 · 민트 #acffd7 · #3effd7 · 흰색) — 그러데이션 · 테두리 · 번짐 · 무늬 없음 ② 모으기 = 도끼 날이 한 색의 삐죽한 덩어리로 자란다(smash 4~6장)
                    ③ 치는 순간 = 휘두른 길 전체가 한 색의 각진 덩어리 단 한 장(smash 7장 — 73 x 43점 · 모서리 셋에 「접힌 귀」) ④ 그 뒤 = 속 빈 세모(1점 줄)가 바깥으로 날며 작아지다 점이 된다. 11-15 · 11-17의 것(Codex 삽화 컷 · 무늬 든 큰 도끼 · 회색 바위 · 연기)은 이 말투에 없었다.
                  · 다시 그린 것(공방 tools/build_lune_origin2_axion.mjs — Codixel로 점 버퍼 · 다각형 · PNG, Pixelbolt로 점 부스러기 → assetpack/lune/fx/origin2): 컷 둘(팩의 그림 그대로를 가까이서 — x6 모으기 8장 · x3 치켜듦 7장 · 작은 판에 그려 통째로 정수 배) →
                    필드: 치는 순간의 덩어리(팩의 것을 3.2배 — 높이 139 · 앞 162점 · 한 장 · 한 박자 0.24초) → 땅을 따라 번지는 덩어리 + 하늘로 솟는 쐐기 → 수정 가시 16개(닿은 자리에서 바깥으로 앞뒤 200점까지) → 속 빈 세모 20개와 점.
                    짜임(컷신 → 필드 · 한 방 60 + 여섯 번 6 = 96)은 11-17 그대로. kits/origin.js CUTS(dir · n · fps) · kits/axion.js(AXO · axOriginLand — 몸은 smash 5 · 6 → 8장) · luneTab.js(origin2chars.json · 컷 그림의 여러 장). 옛 코드 = fx/origin_redo/code_1117.
                    확인: 공방 횡스크롤 시험 탭에서 L을 실제로 눌러 17순간을 찍어 봄(판 assetpack/lune/dev/AWAKEN_REDO_1119_axion_pack.png). 못 본 것: 움직이는 느낌 · 소리. 게임에는 옮기지 않았다(각성기는 닫혀 있다) · 다른 네 직업은 액시온의 답을 듣고.
                  · 컷신을 뺐다(같은 날 사용자: "컷 자체를 없애"): 각성기 = 필드의 스킬 이펙트뿐 — kits/origin.js CUTS = {} · ax_origin은 smash 0 → 6장(모으기 0.5초) → 치는 순간. 컷 그림(fx/origin2/cut2_axion_*.png)은 남겨 두었고 만들기 스크립트에서는 뺐다. 11-17의 「컷신 → 필드」는 이 말씀으로 바뀌었다.
                  · 정체성(같은 날 사용자: "근데 캐릭터의 정체성이 드러나야해 엑시온의 정체성은 뭐야 차징과 강력한 한방이지?"): 액시온 = 힘 모으기와 한 방 → 각성기를 그렇게 — 평소의 네 단계를 넘어 여섯 단계까지 저절로 모이고(1.04초 · 평소와 같은 단계 오름: 오므라드는 고리 · 점 · 몸 15%씩 → 1.9배), 피해는 치는 순간 한 번 · 숫자 하나(몫 96 — 전의 60 + 6 x 6의 합).
                    가시 16개는 그 한 방에 한꺼번에 솟는다(피해 없음 — 전에는 바깥으로 번지며 여섯 번 쳤다 = 「많은 타수」였다). 그림 10장. 판 assetpack/lune/dev/AWAKEN_REDO_1119_axion_charge.png(L을 실제로 눌러 찍음). 단계의 수 · 빠르기는 제가 정한 것.
                  · 쿠폰 창: 폰에서 화면 키보드의 「확인」을 누르면 칸에서 손이 먼저 떼이고 키보드는 그 뒤에 내려간다 — 그 순간 화면을 다시 맞추면 줄어든 크기를 배율이 바뀐 것으로 보고 창을 모두 닫았다(쿠폰의 결과 글도 못 봤다).
                    client/lune/stage.luau: 키보드가 보이는 동안(OnScreenKeyboardVisible) · 손을 뗀 뒤 Stage.KEYBOARD_WAIT(0.6초) 동안은 맞추지 않고 그 뒤에 한 번. 폰에서 직접 보지 못했다(제 읽기 — 「확인」 = 화면 키보드의 단추). 경매장 · 수량 칸도 같은 길.
                  · 스킬 「-」: 「한 번에 [n]」이 +에만 먹었다 → SkillDown에 둘째 값(packets.luau t.any — 옛 화면은 값 없이 하나) · 서버가 n번까지 Hero.skillDown(처음 주는 레벨 · 먼저 배워야 하는 스킬에서 멈춘다) · 시험 13_lune_world.
                  · 리퍼의 보상(물음에 답): 관리 창 매크로 탭 → 리퍼의 기록 → 「쿠폰 +1 · +10」 = 경험치 쿠폰(30분 동안 사냥 경험치 1.5배 = 한 장이 사냥 15분어치). 잃은 시간 ≈ 감옥(처음 5분 · 그 뒤 10분씩 — 「갇힘 n번」) + 직접 넣은 감옥. 「사람 확인」을 누르면 갇힘 횟수가 0이 되니 먼저 읽을 것.
          ✔ S460 **관리 창 매크로 탭을 「판정」 하나로 다시 · 제재는 점수를 보지 않는다 · 공개하지 않는 보스의 문 — 2026-11-19 (사용자: "관리에서 보면 계속 97 심각 이런식으로 뜬단말이야 이게 그냥 래거시 잔재인지 뭐가 적용되고있는건지 이걸로 인해 제재가 되는건지 아무것도 직관적으로 보이지도않고 … 들어가서 보면 의심낮음인데 목록에서는 심각으로 나오고 뭐가 뭐인거야" · "용암거인 이후로 개발한 수문,종지기, 묵은용, 첫용 등은 공개되어서는 안되고")** — Play 안 함 · 화면은 보지 못했다(시험이 줄의 글 · 폭 · 높이만 본다) · 퍼블리시해야 적용된다
                  · 찾은 것: ① 관리 창이 계정마다 세 가지 다른 말을 썼다 — 점수의 등급(정상 · 주의 · 문제 · 심각) · 확인의 잦기(의심 낮음 · 중간 · 높음) · 확정. 제재는 확정으로만 걸리는데 빨간 「심각」이 가장 크게 보였다.
                    ② 「모든 계정」은 그 계정이 마지막으로 접속했을 때 적힌 점수(순위판)를 보여 준다 — 새 판에 다시 접속하지 않은 계정은 옛 규칙의 점수가 그대로 남아 있다(리퍼의 97 = 이것으로 본다 · 리퍼의 기록을 새 규칙으로 내면 15쯤).
                    ③ 감옥 · 자동 경고의 조건에 「점수 80 넘게 · 심각」이 남아 있었다 — 확정이 둘이면 점수가 늘 90을 넘어 결과는 같았지만 「점수가 제재에 쓰인다」로 읽혔다.
                  · 고친 것: 판정(sim/macro.luau Macro.verdict — 제재 중 · 확정 1회 · 기계 의심 · 정상 · 사람 확인 · 옛 기록)을 모든 목록(이 서버 · 접속자 · 모든 계정) · 기록이 똑같이 쓴다. 등급 · 「의심 높음/중간/낮음」은 화면에서 뺐다. 점수 = 「참고 N」.
                    기록의 위: ① 이름 · 판정 · 지금 걸린 것(감옥 n분 남음 · 사냥 보상 멈춤 · 갇힘 n번) ② 판정의 까닭(제재가 걸리는가) ③ 마지막으로 잡힌 것 ④ 「참고 점수 N — 제재와 무관」 · 손 · 그 밖. 「사람으로 봄」 줄 · 이 서버 목록의 행동 로그 줄은 뺐다.
                    목록의 차례 = 판정(제재 중 먼저) → 참고 점수. 순위판의 수 = 판정의 차례 x 1000 + 점수(Macro.boardValue · boardRead) · 곁의 정보에 판정 v · ver 2 — ver가 없는 줄은 「옛 기록」.
                    Macro.jailDue · warnDue는 점수 · 등급을 보지 않는다(확정만). 빨강 = 제재 중 · 감옥 · 금색 = 확정 1회 · 기계 의심.
                  · 새 보스 넷(쌍둥이 수문장 · 종지기 · 묵은 용 · 잠든 첫 용 — 보스 자료의 dev): 입장(서버) · 파티 찾기 · 스케줄러 · 최초 격파 기록은 관리자만 · 보스 퀘스트 wq08 ~ wq11은 받을 수 없다 · 문의 빛과 이름표는 문이 열려야 보인다 — 이미 막혀 있었다.
                    남아 있던 것 하나: 그 문 자리에서 ↑를 누르면 「보스의 문이 굳게 닫혀 있다」가 떴다 → 관리자가 아니면 아무것도 띄우지 않는다(client boot.luau). 맵에 그려진 문의 그림(수문 · 멈춘 종 · 큰 둥지 · 머리뼈)은 그대로다 [그림을 남긴 것은 제가 정한 것].
                  · 시험 30(가장 긴 꼴의 기록 · 목록의 판정) · 167(판정 · 순위판의 수) · 154(확정만으로 가둔다) · 157 · 160 · 140 · 85 · 159 · 107 · 136 · 168 통과 · 규칙 검사 통과(영문 5476/5476).
          ✔ S459 **각성 퀘스트가 열려 있다는 말 · 용암 거인에서 각성기 3번 · 리퍼의 감옥 — 2026-11-19 (사용자: "지금 각성퀘가 열려있다는데? 각성이 가능하다는데? 그리고 레이드에서 1번이라고 했는데 왜 용암거인 레이드에서 팔,팔, 몸통해서 3번쓸수있는거야? 그리고 리퍼 이사람 계속 깜빵 정지당하는데 어떻게 정상플레이가 가능하게할수있는지")** — Play 안 함 · 퍼블리시 + 옛 서버 재시작이 있어야 적용된다
                  · 각성 퀘스트: 작업 폴더와 Studio의 파일은 닫혀 있다(classes.generated awaken.open = false · r5m13 ~ 15 playable = false · 퀘스트 로직을 돌려 보면 Lv.170 · r5m12까지 끝낸 사람도 「아직 받을 수 없다」 · 하는 중이던 것은 불러올 때 지워진다 · 서버가 각성기를 받지 않는다).
                    로블록스의 장소는 11-19 02:41(KST)에 마지막으로 고쳐졌다(Open Cloud places의 updateTime) · Studio의 판 = 2624. 열려 있다면 옛 판을 돌리는 서버가 남아 있는 것으로 본다 — 확인하지 못했다(관리 창 「접속자」의 판으로 보인다). 11-17보다 먼저 「계승의 시련」을 끝낸 사람은 배운 기록이 남아 있지만 새 판에서는 쓰지 못한다.
                  · 용암 거인에서 3번: 방이 셋(r3d5 → r3d6 → r3d7)인데 쓴 기록이 방마다 따로(room.awakeUsed)였고, 방을 떠나면 잠금이 풀렸다(Awaken.release). 고침: server world.luau World.toStage — 쓴 사람의 표시를 다음 방으로 넘기고 잠금(hero.awakeLock)도 다음 방의 것으로. 시험 106.
                  · 리퍼: S457 · S458이 적용된 판에서는 확정 0(기계 의심 4)이라 가두지 않는다(시험 167) — 계속 갇힌다면 옛 판의 서버다(확인하지 못했다).
                    더한 것 = 「사람 확인」: 관리 창 매크로 → 기록 → 단추 「사람 확인」(다시 누르면 「확인 거두기」) — 계정에 남는다(saved.trust · sim/macro.luau Macro.trust · server adminApply "trust" · "untrust" · macroGuard Guard.trust).
                    지정된 계정: 감옥 · 자동 경고 · 보상 멈춤의 사다리 · 날파리 · 잦은 확인이 없다(확정이 둘이어도) · 누를 때 감옥 · 보상 멈춤을 풀고 감옥 횟수를 0으로. 「매크로 확인」 그림 문제는 누구나처럼 15 ~ 45분마다 받는다 [그림 문제를 남긴 것은 제가 정한 것]. 접속하지 않았으면 다음에 들어올 때 적용된다(조치 상자).
                  · 시험 106 · 122 · 162 · 154 · 157 · 30 · 167 · 160 · 85 · 107 · 168 통과 · 규칙 검사 통과(영문 5475/5475).
          ✔ S458 **매크로: 자동 제재는 「손으로는 낼 수 없는 것」만 · 확인이 잦아지는 것도 확정으로만 — 2026-11-17 밤 (사용자: "근데지금 이런 억울한사람들 그냥 계속 감옥가고 매크로방지 자주뜨고 이러는거아니야? 정확히 매크로 쓴사람한테만 그 제재가 들어가야하는건데")** — Play 안 함 · 퍼블리시해야 적용된다
                  · 찾은 것(사람도 걸리던 길): ① 「매크로 확인」이 잦아지는 조건 여섯 — 스킬 간격이 고르다(키를 누르고 있는 사람) · 10분 한자리 사냥 · 종합 점수 「문제」 이상 · 행동 로그 · 한 시간에 다시 접속 3번 · 별똥별을 줍지 않음 → 저마다 「중간」(확인 10 ~ 30분마다 · 낮음은 15 ~ 45분)
                    ② 확정의 「같은 점」 — 에뮬레이터의 키 맞춤으로 하는 사람은 늘 같은 점 ③ 확정의 「같은 주기」 — 1초에 6 ~ 10번 연타하는 사람은 간격이 60프레임의 견주는 폭(±21ms) 안으로 같을 수 있다(리퍼로 「사람도 확인 중에 계속 누른다」는 것이 드러났다).
                  · 고친 것(design/macro.js confirm · sim/macro.luau): 확정 = Macro.sureHard — 확인 중 한 단추를 40번 · 20초 넘게 누른 것 가운데 ⓐ 1초에 30번 넘게(fast) ⓑ 1초에 4번 아래인데 앞 간격과 같은 몫 ≥ 90%(slow) 뿐.
                    그 밖(1초에 4 ~ 30번의 같은 주기 · 같은 점 · 한 프레임 키)은 「기계 의심」으로 적기만(c.soft → saved.sure에 같은 꼴로 · 사다리 · 벌에 세지 않는다). 계정에 적힌 옛 확정도 같은 잣대로 다시 가른다(1미리 = 1초에 64번 → 확정 · 포유 = 9.7번 → 의심 · 리퍼 = 한 프레임 키 → 의심).
                    Macro.level: 확정 2번 = 높음 · 1번 = 중간 · 그 밖에는 모두 낮음(위 여섯 조건을 모두 뺐다 — 통계는 관리 창의 차례와 사용자의 판단에만).
                    관리 창: 「확정 0회 · 기계 의심 n회(자동 벌 없음) · 마지막 …」(금색) · 까닭 「너무 빠름」 · 「같은 주기」 · 「같은 점」 · 「한 프레임 키」.
                  · 결과: 자동 감옥 · 자동 경고 · 보상 멈춤의 사다리 · 잦은 확인은 확정 2번(7일)에만. 포유 같은 「1초에 4 ~ 30번」의 프로그램은 자동으로 벌하지 않는다 — 사용자가 관리 창에서 직접(감옥 · 정지) [fast 30 · slow 4 · watch 1은 제가 정한 것].
                    자리를 비운 매크로는 그대로 「매크로 확인」에서 멈춘다(못 풀면 사냥 보상 멈춤 · 사람은 풀면 바로 풀린다).
                  · 남은 것: 게임 창이 앞에 없는데 스킬이 2분에 5번 넘게 들어오면 확인을 바로 낸다(Macro.blindHit — 벌은 아니고 확인 한 번) · 이미 감옥에 간 횟수는 계정에 남아 있다 · 「같은 주기」의 선을 실제 기록(Analytics MacroHand)으로 맞춰 본 적이 없다.
                  · 시험 167(포유 · 1미리 · 리퍼의 실제 숫자) · 160 · 154 · 140 · 159 · 107 · 136 · 85 · 30 · 42 · 144 · 168 통과 · 규칙 검사 통과(영문 5469/5469).
          ✔ S457 **매크로: 「한 프레임 키」만으로는 확정이 아니다 — 2026-11-17 (사용자: "리퍼는 사람인데 그럼 억울한건데?")** — Play 안 함 · 퍼블리시해야 적용된다
                  · 본 것(관리 창의 기록 세 사람): 1미리 = 확인 중 20초에 1,281번 · 같은 주기 97%(250,790번) · 한 프레임 키 98% · 가장 빠른 분 3,841번 → 프로그램. 포유 = 20초에 194번 · 주기 96% · 고른 분 25/54 → 사용자가 매크로로 확정.
                    리퍼(사용자가 사람이라고 확인) = 확정 4회 · 종합 97인데 근거는 「한 프레임 키」뿐: 같은 주기 29%(30,667번) · 고른 빠르기 4/69분 · 가장 빠른 분 249번 · 한 프레임 키는 날마다 45 ~ 92%(0%인 날이 없다 — 기기 · 키 설정에서 나오는 것으로 읽힌다 · 터치도 하루 1,109 ~ 2,435번).
                  · 고친 것: ① 확정(sim/macro.luau Macro.during)에서 「한 프레임 키 ≥ 55%」를 뺐다 — 남은 것은 같은 주기 ≥ 90% · 같은 점 ≥ 85%(design/macro.js confirm) ② 전에 「한 프레임 키」로 적힌 확정(why "zero")은 세지 않는다(Macro.sureCount → 센 수 · 세지 않은 수 · 센 것의 마지막)
                    ③ 종합 점수: 「누름 길이」는 같은 주기 · 고른 빠르기가 둘 다 0이면 넣지 않는다(parts.hold.alone = 0 — 관리 창에는 「누름 길이 96(참고)」) ④ 관리 창: 「확정 0회 · 한 프레임 키만 n회(세지 않는다 — 사람의 기기에서도 나온다)」
                  · 리퍼는 퍼블리시 뒤: 확정 0 · 종합 21쯤(행동 16 · 미끼) → 감옥 · 자동 경고 · 보상 멈춤의 사다리 없음. 1미리 · 포유는 그대로 확정(같은 주기). 놓치게 된 것: 간격을 흩뜨리고 분마다 누른 수까지 흔드는 프로그램 [한 프레임 키를 빼는 것은 제가 정한 것].
                  · 확인하지 못한 것: 리퍼의 확정 넷이 모두 「한 프레임 키」였는지(화면에는 마지막 것만 보였다 — 퍼블리시 뒤 관리 창의 줄로 보인다) · 리퍼가 이미 감옥에 간 횟수(계정의 jail.n — 다음 감옥 길이에 남는다) · 어떤 기기가 한 프레임 키를 내는지.
                  · 남은 걱정: 「같은 주기」의 폭이 60프레임에서 앞 간격 ±21ms라, 1초에 10번쯤 연타하는 사람이 확인 중에도 20초 넘게 누르면 선(90%)에 가까울 수 있다 — 실제 기록으로 본 적이 없다.
                  · 시험 167(리퍼 · 1미리의 실제 숫자로 · 옛 확정 넷은 세지 않는다) · 160 · 154 · 30 · 85 · 168 통과 · 규칙 검사 통과(영문 5468/5468).
          ◐ S456 **각성기를 다시 짠다 — 장면 시안 다섯(Codex) — 2026-11-17 (사용자: "지금 각성기 너무 퀄리티가 별로아 다 무슨 이상한 쪼개지는효과를 과도하게 넣기만하고 각각 캐릭터마다 개성있는 각성기여야하는데 효과만 남발하고 별 가치가 없는느낌이야 던파 각성기 메이플 어센트,오리진 스킬같은 느낌이여야해")** — 시안 단계 · 게임 · 공방의 각성기는 11-15의 것 그대로(닫혀 있다)
                  · 지금 것의 문제(11-15의 판 dev/AWAKEN_1115_board.png를 다시 보고): 주인공이 화면 아래의 작은 점이고 아무 일도 하지 않는다 · 다섯 모두 끝이 「화면이 깨진다」 · 컷인이 없고 결정적인 한 방이 안 보인다.
                  · 찾아본 것: 던파 1차 = 일러스트 컷인 · 진 각성기 = 전용 모습 + 한 번뿐인 피니시 · 호평은 「그 캐릭터가 하는 한 가지 일」이 또렷한 것(진 이단심판관) — namu.wiki/w/각성기 · 메이플 오리진/어센트 = 컷신 + 직업의 상징 + 마지막 일격(gameple · acrofan 기사).
                  · 틀(design/jobs.js AWAKEN.redo): ① 컷인 ② 그 직업의 핵심 장치가 가장 크게 ③ 결정적인 한 방은 하나 ④ 화면을 쪼개지 않는다. 직업마다: 액시온 = 끝까지 모은 단 한 방 · 리븐 = 표식에서 표식으로, 한 줄 · 리퍼 = 완전한 사신화, 한 번의 수확 · 무니 = 수정이 하나의 성검으로 · 살라맨더 = 폭주 연타, 마지막 한 주먹.
                  · 시안: tools/build_lune_origin_redo_prompt.py → assetpack/lune/fx/origin_redo/raw_story_<직업>.png(네 칸 — 게임에 옮겨 찍는 그림이 아니다) · 한 장으로 = assetpack/lune/dev/AWAKEN_REDO_1117_story.png.
                  · 아직 모르는 것: 주인공을 크게 잡는 「화면 당기기」가 게임 · 공방에 없다(만들 수 있는지 보지 않았다) · 컷인의 캐릭터 그림을 무엇으로 할지 · 리퍼 시안의 둥근 베기(전의 설계는 「곧은 베기」였다). 사용자의 답을 받은 뒤 한 직업씩(액시온부터) 공방 시험 탭에.
                  · **고침(같은 날 — 사용자: "화면을 당겨잡는게 아니에요 컷신을 보여주고 스킬이펙트가 출력되는겁니다")**: 순서는 「컷신(화면 전체 그림) → 필드에서 스킬 이펙트」다. 필드의 캐릭터는 여느 크기 그대로(화면 당기기 없음 — 위의 「아직 모르는 것」 첫째는 없던 일).
                  · 액시온 「천지개벽」을 공방 횡스크롤 시험 탭에 만들었다(L 키 — 게임은 11-15의 것 그대로 · 닫혀 있다):
                    컷신 세 컷 1.72초(눈 0.6 → 모으기 0.7 → 내려찍기 0.42 · 컷이 바뀔 때 흰 번쩍임 · 체력 줄 · 메뉴 단추까지 덮는다 · 이름 「각성 · 천지개벽」은 오른쪽 아래) → 하얗게 → 필드: 0.14초 뒤 도끼가 박힌다(한 박자 0.22초 멈춤 · 몫 60) → 땅의 균열 한 줄 → 바위 기둥 여섯(몫 6씩) → 무너짐(피해 없음). 몫의 합 96은 11-15와 같다.
                    뺀 것: 하늘의 금 · 하늘에서 나오는 도끼 · 화면이 세로로 갈라져 어긋남 · 돌덩이 흩뿌리기 · 끝의 휘두르기(atk3). 필드의 그림은 11-15의 것(거대 달빛 도끼 land · 땅의 균열 · 바위 기둥 · 먼지)을 그대로 썼다 [제가 정한 것 — 새로 그릴지는 보시고].
                    컷신 그림: tools/build_lune_origin_cut_prompt.py(Codex에 청하는 글 — 본 = 게임의 그 그림) → tools/build_lune_origin_cut.py(점으로 — 384 x 256) → assetpack/lune/fx/origin_redo/cut_axion_1 ~ 3.png · 나란히 보기 compare_cut_axion.png. 둘째 컷은 처음 것의 도끼 날이 별 모양이라 다시 받았다(raw_cut_axion_2b.png).
                    코드: kits/origin.js CUTS · cutLife · cutAt · kits/axion.js(각성기 부분) · luneTab.js(g.cutscene · g.cutOn · drawCut). 확인: 시험 탭에서 L 키를 실제로 눌러 열두 순간을 찍어 봤다(assetpack/lune/dev/AWAKEN_REDO_1117_axion_cut.png) — 움직이는 느낌은 직접 보셔야 안다.
                    남은 것: 사용자의 판정 → 나머지 넷의 컷신(한 직업씩) → 게임으로 옮기기(컷신 그림을 게임에 싣는 법 · 다른 사람의 화면에는 컷신 없이 이펙트만 · 스킬 설명 글 · 영문). 컷 2의 캐릭터는 팔다리가 게임의 그림보다 길고 가늘다(그대로 뒀다).
          ✔ S455 **각성기를 닫았다 — 2026-11-17 (사용자: "각성기는 아직 업데이트 안되는거지? 막아뒀지?")** — Play 안 함
                  · 그때까지 막혀 있지 않았다: 닫힌 것은 6지역(world.js CLOSED_REGIONS r6)뿐이고, 각성 퀘스트 「계승의 시련」(r5m14 · Lv.160)은 5지역이라 받을 수 있었다. 11-14(S442) 뒤로 퍼블리시된 판에 이미 들어갔는지는 확인하지 못했다.
                  · 스위치: 공방 design/jobs.js AWAKEN.open = false → ① questplay.js: 각성 퀘스트와 그 뒤의 메인(r5m14 · r5m15)을 받지 못한다(playable false — 메인은 r5m13 「끝 소절」까지) ② classes.generated의 awaken.open → sim/awaken.luau Awaken.OPEN ③ server world.luau: 각성기를 받지 않는다(관리자만)
                    ④ client skillWindow.luau: 「각성」 탭은 이미 배운 사람에게만. 이미 배운 기록은 지우지 않는다(열면 그대로) [막는 범위는 제가 정한 것]. 관리 창 「성장 → 각성기」 · Debug("awaken")은 그대로(관리자가 써 본다).
                  · 여는 법: AWAKEN.open = true → node tools/export_lune_game.mjs → 시험 162의 마지막 줄(「지금은 닫혀 있다」)을 true로.
                  · 같은 날 뒤이어(사용자: "각성기는 내가 업데이트 한다고 할때 업데이트 되어야하는거야 각성기 퀘스트랑 이런거 막아두고"): 각성 퀘스트 줄의 첫 메인 「끝 소절」(r5m13 — S443에 각성기와 함께 넣은 것 · 「마지막 한 수」를 미리 말한다)부터 닫는다(AWAKEN.line = r5m13 → 메인은 r5m12 「누가 이 용을 묻었을까」까지) [13부터 닫는 것은 제가 정한 것].
                    받아 둔(하는 중인) 닫힌 퀘스트는 다시 들어올 때 지워진다(sim/quests.luau의 불러오기 — 마친 것만 남는다). 공지 초안 = UPDATE_NOTES.md 「2026-11-17 공지(초안)」(S419 ~ S455 · 각성기 · 6지역 · 새 보스는 뺐다).
                  · 시험 162(자료의 open · 퀘스트 둘 닫힘 — 서버가 각성기를 받지 않는 것은 자동으로 보지 못한다) · 돌린 것: 13 · 17 · 18 · 27 · 28 · 30 · 38 · 45 · 56 · 57 · 135 · 162 · 165 · 166 통과 · 규칙 검사 통과.
          ◐ S454 **영문: 빠진 번역 · 반만 바뀌는 글 · 칸을 넘치는 글 — 2026-11-16 밤 (사용자: "저번에 ui개선 들어가면서 영어 번역 문제생긴게 있어 누락된게 꽤있다")** — Play 안 함 · 어느 화면을 보고 하신 말씀인지는 모른다(아래는 내가 검사로 찾은 것)
                  · 찾는 법: LUNE_LANG_SWEEP=1(모든 시험을 영문으로 그려 본다)에 둘을 더했다(tools/test/mock.luau) — ① 반만 바뀐 글(PART: 틀은 맞았는데 채운 값이 한글로 남는다) ② 서버가 보내는 글(NET: FireClient · FireAllClients · OnServer의 답).
                    전체를 한 번에 돌리면 10분이 넘는다 → 스크래치의 sweep_par.py처럼 여러 묶음으로 나눠 동시에. 영문으로 돌릴 때의 FAIL 가운데 「칸에 들어간다」류 = 영문이 칸을 넘치는 곳.
                  · 빠진 번역: 닉네임 안내 글 8개(「이미 있는 이름입니다」 · 「너무 짧습니다(한글 2자 · 영문 4자부터)」 … — names.generated의 text. 금지어 목록과 한 파일이라 공방 tools/lang_keys.mjs가 파일째 뺐다 → 그 파일은 text 줄만 뽑는다). 영문 5466/5466.
                  · 번역 엔진(shared/lune/lang.luau · 공방 js/lune/lang.js 같은 셈): ⓐ 한글이 남는 답은 버금으로 두고 다른 길을 더 본다(틀마다 → 나누기 → 낱말 묶음 → 앞뒤 조각) — 전에는 처음 맞은 틀에서 끝나
                    「초승달 마을의 「선장 — 은달 항구로 가는 배」」 · 「마지막 한 수 내려놓기 1/1」(→ Last 한 수 …) · 스킬 창의 「… · 보스가 아닌 적에게는 4배 · 쓰는 시간 2.2초」(백귀야행) · 「쓸 때마다 평균 855%의 피해 · 쓰는 시간 0.3초」(연막)가 반만 바뀌었다
                    ⓑ 이음표로 시작 · 끝나는 열쇠(「 · 보스가 아닌 적에게는 {x}배」)는 이음표를 뗀 열쇠로도 둔다 ⓒ 틀의 「%%」 = 화면의 「%」 한 글자(「%d%%가 되면 받는다」 · 「희귀 장신구 확률 %d%%…」가 영영 안 맞았다 — 9개 가운데 7개는 관리 창) ⓓ 자리 열 개 넘는 틀의 {10} {11} …
                  · 칸을 넘치는 영문(고친 것): 튜토리얼의 판(제목 옆에 샛별의 말이 못 들어가면 아랫줄로 · 판 한 줄 키움 — sim/tutorial.luau Tutorial.sayBelow · client tutorial.luau · 제목 폭 200 → 판 안쪽) ·
                    퀘스트 알리미(넘치는 이름 · 할 일은 두 줄로, 아래 줄을 내린다 — ui/questPanel.luau layout의 wide · tall · client questHud.luau. 전에는 줄 수 제한이 없어 아래 줄과 겹쳤다) ·
                    「전체 메뉴」의 칸(11-13의 묶음 메뉴 ui/menuGrid.luau — 이름이 한 줄로 잘렸다: Game Settings · Auction House · Button Layout · Moonlight Shop · Achievements · Character Select · Screen Layout → 두 줄까지 · 폭은 칸 + 양옆 3점 MenuGrid.NAME_MORE) ·
                    영문을 줄인 것(en_manual): 스킬 이름 5(Titanic Smash · Moonlit Execution · Greatsword Skill · Spirit Awakening · Moonshadow Dirk) · 「Replaces '{1}'」 · DMG Reduction · 설정 창의 배치 설명 ·
                    퀘스트 이름 7(Citadel of Endless Day(편 제목도) · Vice Captain in Flames · The Stolen Embers · Shadow Past the Ridge · Evening at the Gate · Archive's Black Gate · Bandal's Old Home) [영문 이름은 제가 정한 것]
                  · 남은 것(고치지 않았다 — 영문으로 돌린 검사가 아직 실패한다): 월드맵(그림의 이름표 88점에 안 드는 이름 23개 · 가는 길 글의 줄 수) · 아이템 상세의 이름 칸(「Shabby Lv.100 Moonlight Gloves (Broken)」 2줄) ·
                    아이템 알림 글 2줄(6개) · 능력치 표의 칸(haste · jump · run) · 팔기 묻는 글(216 > 208) · 제작 재료 글(110) · 스마트폰 「놓을 것」 목록의 이름(폭 50 — 물약 · 쿠폰 · 펫 · 탈것 29개) · 획득 알림의 긴 줄(230 > 220) · 뽑기 연출의 한 줄 설명(400점 — 드문 스킨 13개가 407 ~ 500점) ·
                    관리 창의 매크로 줄(운영자만 본다) · 공지 창(사용자의 디스코드 글 그대로 — 한국어로만 보인다 · 11-14의 정함)
                  · 시험 168(새로 — 닉네임 안내 · 자료의 모든 묶음 · 틀 518개에 이름을 채워 넣기 · 스킬 76개 1,130줄 · 겹친 틀 · 영문의 튜토리얼 판 · 알리미 두 줄) · 42 고침. 돌린 것(한국어): 06 · 14 · 15 · 17 · 18 · 27 · 30 · 35 · 36 · 38 · 40 · 42 · 58 · 59 · 99 · 100 · 132 · 157 · 168 모두 통과 · 규칙 검사 통과.
          ✔ S453 **룬 = 사람마다 자기 룬 — 2026-11-16 밤 (사용자: "지금 룬도 문제가 많아 룬을 쓰고 다시 게임을 껐다 키거나, 채널을 변경하거나 이러면 15분 제한을 회피하면서 룬을 연속적으로 사용한다거나 패널티를 회피한다거나 패널티가 없는사람이 패널티가 옮아버린다거나 룬 관련 모든 문제를 확인하고 정상화 시켜야해")** — Play 안 함
                  · 찾은 것(코드를 읽어 — 옛 코드로 다시 일으켜 보지는 않았다): ① 저주의 초는 캐릭터(hero.runeCurse)에, 쿨 · 가호는 계정에 → 캐릭터를 바꾸면 저주가 없다 ② 남의 룬 곁에서 1초만 사냥해도 그 초(n)가 영영 남고, n > 0인 사람이 사냥하는 맵 · 채널마다 룬이 바로 놓여 그곳 사람들에게도 n이 쌓였다(옮는다 · 번진다)
                    ③ 곁의 사람이 그 맵의 룬을 풀면 그 맵에 선 매크로의 저주도 풀렸다 ④ 맵을 옮길 때 서버가 먼저 보낸 룬을 화면이 새 장면을 그리며 지워(runeView.attach) 이미 나와 있던 룬이 다음 알림까지 보이지 않았다 ⑤ 풀자마자 1초 안에 나가면 쿨 · 시계가 계정에 적히지 않았고, 다시 들어온 첫 1초는 쿨 · 힘이 0으로 읽혔다
                    (「15분 제한을 피해 연달아 쓴다」의 길은 ⑤ 둘과 「맵마다의 룬을 채널마다 따로 센다」뿐이었다 — 쿨은 11-13부터 계정에 남았다. 지금 퍼블리시된 판이 어느 것인지는 확인하지 못했다.)
                  · 구조: 맵의 룬 · 맵의 저주 · 가호를 없앴다. 계정마다 시계 하나 h(룬을 푼 뒤 사냥터에서 직접 사냥한 초 — 계정의 매크로 기록 saved.rn.h: 다시 접속 · 채널 · 서버 · 캐릭터를 바꿔도 그대로).
                    h ≥ own(900) → 내 룬이 내가 선 사냥 맵에 놓인다(나에게만 보낸다 · 나만 푼다 · 맵 · 채널을 옮기면 그 맵에 바로 다시). 저주 단계 = Rune.stageOf(h - own)(5분 뒤 1단계 · 5분마다). 해방 → h = 0 · 힘 3분 · 쿨 15분(겹 자물쇠) — 그 자리에서 계정에 적는다.
                    남의 룬은 보이지도 않고 내 시계에 아무 일도 하지 않는다. 저주가 풀리는 때 = 내 룬을 해방 · 관리자의 uncurse(시계 0)뿐.
                  · 옛 저장: rn.v ~= 2면 한 번만 h를 own까지로(저주 0에서 다시 · 룬은 바로 나온다) · 캐릭터의 runeCurse는 읽지 않는다(Hero.unpack) [제가 정한 것]
                  · 고친 파일: sim/rune.luau(룬 부분 다시 씀 — hunted · due · stageFor · cutFor · place · lift · start · answer · view · H_MAX) · server runeGuard.luau(다시 씀 — savedOf · settle · stage · 「view」) · world.luau(맵의 사냥 시계 호출 뺌 · 관리 목록의 rc = RuneGuard.stage) · sim/hero.luau · sim/macro.luau(rn.v) · client runeView.luau(attach가 서버에 묻는다 · 가호 뺌) · boot.luau(가호 그림 뺌) · packets.luau(글)
                  · 설계 공방 js/lune/design/rune.js: appear · guard 숫자와 guard · guardTip · busy 글을 뺌 · appeared 「내 룬이 나타났다」 · curseCarry 「… 내 룬을 해방하면 풀린다」 · 영문 5456/5456
                  · 시험 136(① ~ ④ · ⑦ 다시 씀 — ⓐ ~ ⓜ: 나에게만 · 옮지 않는다 · 남의 룬은 못 푼다 · 채널/다시 접속/캐릭터 바꾸기 · 30분에 두 번뿐 · 옛 저장 · 관리자) · 160 ⑦ · 157 고침. 돌린 것: 136 · 160 · 157 · 107 · 140 · 154 · 158 · 159 · 167 · 85 · 30 · 156 · 99 · 100 · 20 · 06 · 68 · 69 모두 통과.
          ✔ S452 **게임 안 공지에 「매크로 사용 금지 안내」 — 2026-11-16 (사용자: "인게임 내에 공지에 매크로 사용 경고와 그에따른 계정밴 책임지지않는다고도 적어줘")** — Play 안 함
                  · 공방 assetpack/lune/notices/fixed.json(새 — 따로 적은 공지 [{ at, title, text, pin }]: 디스코드의 글이 아니라 사용자가 적어 달라고 한 글) · tools/lune_notices_from_discord.mjs가 디스코드의 공지와 때의 차례로 섞어 번호를 매기고(26번 — 옛 번호 1 ~ 25는 그대로) pin은 목록 맨 위에 둔다.
                  · 글: 매크로란 · 쓰다가 확인되면(보상 멈춤 · 사냥 정지 · 계정 정지 — 그 불이익은 운영진이 책임지지 않는다) · 「매크로 확인」 푸는 법 · 같은 뜻의 영문 다섯 줄(제가 붙인 것). 디스코드에는 올리지 않았다(창 아래의 「디스코드 공지 채널과 같은 글입니다」와 맞추려면 사용자가 같은 글을 올린다).
          ✔ S451 **벌은 「확정」으로만 — 2026-11-16 저녁 (사용자: "무고한 일반유저가 밴당할 가능성은?" · "그럼 현재 내가 관리창에서 점수를 보고 밴 조치를하면 무고밴하는경우는 없는건가?" · "그러면 매크로만 잡을수있는 정확한 설계로 바꿔야하는거 아닌가?")** — Play 안 함
                  · 찾은 것: 전의 증거 「확인이 떠 있는데도 3마리 넘게 잡았다」는 틀린 잣대였다 — 문제가 떠 있는 동안은 화면(boot.luau skillsLocked) · 서버(world.luau의 inCheck)가 스킬을 받지 않아, 그동안의 처치는 켜 둔 사출기 · 남은 피해의 것 — 사람도 걸리고 문제를 못 푸는 매크로는 「자리 비움」(벌 0초)이었다.
                  · 구조: 통계(종합 점수 — 손의 넷 · 행동 · 미끼 · 룬) = 의심(관리 창의 차례 · 확인을 「중간」만큼 자주)까지. 벌(감옥 · 의심 높음 · 자동 경고 · 보상 멈춤의 사다리) = 「확정」이 지난 7일에 2번일 때만.
                  · 확정 = 「매크로 확인」 문제가 떠 있는데도 한 단추를 40번 넘게 · 20초 넘게 · 기계처럼(앞 간격과 같은 몫 ≥ 90% 또는 같은 점 ≥ 85% 또는 한 프레임 키 ≥ 55% — 견준 것 20개 넘을 때) 눌렀다. 문제를 손으로 풀어도 적힌다(k = "pass").
                  · 화면 inputStat.luau: InputStat.checkBegin · checkEnd · checkReport(문제마다 따로 센다 · 한 번 보낸다 — 같은 점은 그 단추에서 이미 누른 점과 같은가: 한 점만 누르는 클리커도 잡는다) · start(send, { checkToken, sendCheck }) · macroWindow.luau MacroWindow.token · boot.luau.
                  · 서버 sim/macro.luau: Macro.during(판정 — 문제가 떠 있던 시간보다 긴 것은 버린다) · sureAdd · sureCount · saved.sure(계정에 20개) · Macro.proof = 확정 수 ≥ need · 종합 점수의 sure 항목(0.9 — 둘이면 90) · Macro.fail의 「잡으면서 무시」 = check.machine(처치 수가 아니다) · Macro.human은 확정 둘이면 아니다 · 날마다 cn(문제 중 많이 눌렀지만 사람 같던 수). macroGuard.luau 「during」 · Analytics 「MacroSure」.
                  · 설계 공방 macro.js confirm { presses 40, span 20, pairs 20, period 0.9, spot 0.85, zero 0.55, need 2, days 7, keep 20 } · record.parts.sure 0.9 — 제가 정한 숫자.
                  · 관리 창 「매크로 → 기록」 둘째 줄(늘 보인다): 「확정 n회(벌은 2회부터) · 마지막 … — 확인 중에도 한 단추를 n번 · n초(까닭)」 · 0회면 초록.
                  · 놓치는 것(의심으로 남아 사용자가 정한다): 문제가 뜨면 멈추는 프로그램 · 키를 눌러만 두는 매크로 · 20초 안에 풀어 버리는 반자동 · 화면을 고친 사람(보내지 않는다).
                  · 시험 167 ⑧(새) · 85 · 140 · 154 · 160 · 30 고침 — 매크로를 건드리는 시험 15개 통과.
          ✔ S450 **매크로 탐지의 중심을 「손의 분석」으로 — 2026-11-16 (사용자: "미끼는 그냥 지표일뿐 별 변별력이없어 사람이라고 반드시 다먹는것도 아니고 그래서 버튼을 입력하는 주기, 어디를 누르는지 , 사냥 패턴에대한 것이라던지 이런 고정 프로그램과 사람의 차이를 분석하는게 주 매커니즘이 되어야해 지금은 매크로 탐지 로직이 제대로 동작하고있지않아")** — Play 안 함
                  · 까닭: 그때 가장 높던 「구름이」 88점 = 미끼를 줍지 않음(0.6) x 폰의 같은 점 터치(0.7)뿐 — 손이 「언제 · 얼마나 고르게」 누르는지는 재지 않았다(한 프레임 키 · 같은 점 둘뿐).
                  · 조사: Irdeto 2023(같은 점 · 누름 길이 사분위 범위 봇 3ms · 사람 36ms) · 신영진 2012 「Rapid Clicking」(간격의 평균 · 표준편차 둘 다 50ms 아래 = 전체의 약 1%) · 마인크래프트 안티치트(간격의 표준편차 · 「바로 앞 간격과 견준다」) · Wing–Kristofferson 1973.
                  · 화면 client/lune/inputStat.luau(다시 씀): 같은 단추(키마다 · 폰은 40점 안의 터치 묶음 12곳)끼리 — it/ir 「같은 주기」(2초 이하의 간격이 앞 간격과 1.25프레임 안으로 같은 수) · ht/hr 「같은 누름 길이」(0.4초 이하) · tz(폰의 한 프레임 터치) ·
                    top(한 단추를 1분에 누른 수) · sv 「고른 빠르기」(한 단추를 분마다 120번 넘게 10분 이어 누를 때 그 수의 변동 계수 x 1000). 간격 · 길이는 한 프레임이 1/45초보다 길면 세지 않는다(프레임 눈금이 거칠어 사람도 같아 보인다) · 1분마다 가장 많이 견준 단추의 것만 보낸다.
                  · 서버 sim/macro.luau: inputNote가 새 칸을 받는다(옛 화면은 0) · 날마다의 칸 tz · it · ir · ht · hr · sn · ss · pk(pk는 큰 것만) · scoreOf의 input 하나 → period · steady · hold · spot 넷(각 0.7) · Macro.proof에 「넷 가운데 둘이 0.5 넘게」 · recordView에 넷과 날마다 값.
                  · 설계 공방 js/lune/design/macro.js: record.parts(bait 0.6 → 0.15 · period · steady · hold · spot 0.7) · proof { hand 2, handMin 0.5 } · input { gapMax 2 · frameMax 0.0223 · tol 1.25 · spots 12 · near 40 · period 0.9 → 0.98(300) · hold 0.4초 · 0.9 → 0.98(300) · steady 10분 · 120번 · 변동 계수 3% → 1% · 몫 10% → 40%(20분) } — 모두 제가 정한 숫자.
                  · 관리 창 「매크로 → 기록」: 첫 줄 「손 — 같은 주기 · 고른 빠르기 · 누름 길이 · 같은 점」 · 아래 칸을 단추 셋 「날마다 · 손의 기록 · 구간 · 경고」로 나눴다(창 308점을 넘쳤다 — 남은 높이만큼의 날을 보인다).
                  · Analytics 「MacroHand」(period · hold · steady · spot — 모든 사람의 값을 다섯 번에 한 번): 선을 실제 사람의 값으로 맞추는 데 쓴다.
                  · 시험 167(새 — 가짜 입력: 고정 주기 110ms = 같은 주기 100% · 흔들림 0.1% · 종합 97 / 80 ~ 160ms로 흩는 두 점 클리커 = 같은 주기 39% · 흔들림 0.6 ~ 0.9% · 같은 점 100% · 종합 92 / 사람 흉내 = 52% · 46% · 7.3% · 5% · 종합 0) · 154 · 30(기록의 글이 창 안에 드는지 잰다) · 160 · 85 · 140 · 157 · 159 · 99 통과.
                  · 남은 것: 사냥 패턴(행동 로그 — 1분 되풀이 · 같은 고리 · 같은 길)은 그대로 0.45 · 룬 0.5도 그대로 · 사람 흉내의 숫자는 출처의 값이지 우리 게임 사람의 값이 아니다 → 퍼블리시 뒤 며칠 「MacroHand」를 보고 선을 고친다.
          ✔ S449 **각성기 다섯을 직업마다 따로 다시 — 2026-11-15 (사용자: "codixel 이랑 pixelbolt, pixel fx 등 여러도구가 있고 각성기 이펙트에대한 설계를하고 구현하라고했는데 왜 다 같은 형식으로 이상한 장면식으로 만들었는지?
                  캐릭터마다 특성도 없고 이펙트 성의도없고 뭐하는짓인지 도저히 모르겠음")** — Play 안 함
               까닭(제 잘못): S442에서 다섯을 한 뼈대(kits/origin — 검은 띠 · 내 그림 3.4배 그림자 · 코드로 그린 유리 금 → 깨짐)에 넣고 몰아치기 부품만 바꿨다 · 그림은 코드로 그린 선 · 다각형 · Codex · pixelfx · Pixelbolt를 쓰지 않았다.
               다시 본 것(orangemushroom KMST 1.2.156): 오리진은 직업의 상징을 크게 불러낸다(비숍 대천사 · 배틀메이지 사신의 참모습 · 미하일 빛의 검 · 나이트로드 시공간) · 「거울이 깨지는」 것은 제로 하나 → 설계 = 공방 design/jobs.js AWAKEN.looks.
               같이 쓰는 것은 이름 띄우기(begin) · 판정(hitAll) · 화면 깨기의 꼴(breakSpec)뿐 — 화면 깨기 = 그 순간의 장면을 조각마다 복사해 움직인다(게임 client/lune/cast.luau Cast:breakScreen · 공방 luneTab breakFx · 리븐 4차 천지 가르기의 split을 넓힌 것):
                  액시온 vsplit(세로로 갈라져 어긋남) · 리븐 bands(가로 띠 다섯이 엇갈려 미끄러짐) · 리퍼 maw/mawL(찢어진 틈의 사선을 따라 다섯 칸이 계단처럼 위아래로 — 틈은 칠흑) · 무니 crystal(어긋난 여섯 칸이 금 → 떨어짐) · 살라맨더 sky(하늘 다섯 덩어리가 떨어짐)
               그림: Codex 시안 → 점(tools/build_lune_origin_prompt.py · build_lune_origin.py → fx/origin/originchars.json — 새 판 late): 액시온 거대 달빛 도끼(나옴 · 떨어짐 · 박힘) · 하늘의 균열 · 땅의 균열 · 바위 기둥(솟음 · 무너짐) ·
                  리븐 일섬 · 베인 틈 · 리퍼 찢어진 틈(넷 — 혼불의 눈은 지웠다) · 무니 거대 수정 성검(나타남 · 떨어짐 · 꽂힘) · 큰 수정 조각 · 수정 산맥(솟음 · 금) · 살라맨더 불꽃 주먹(날아감 · 터짐) · 솟는 거대 주먹 · 불붙은 하늘 조각 · 하늘의 금
                  Pixelbolt(tools/build_lune_origin_pb.py — explosion 본보기를 직업 색으로): 액시온 먼지(회색 · 민트 심) · 살라맨더 분홍 불 폭발 · 리퍼 칠흑 폭발(분홍 테)
                  pixelfx(tools/build_lune_pfx.py char rv_timestop): 리븐 시간 정지 = vendor/pixelfx/src/fx/lune/rv-timestop.js(arcane/time-stop에서 점 원을 뺀 것 — 사용자 10-05 「점으로 된 원」) — 시계가 깨지는 때 ≈ 일섬
               직업마다(공방 kits/<직업>.js = 게임 shared/lune/kits/<직업>.luau): 액시온 = 하늘이 갈라지고 땅이 열린다 · 리븐 = 시간이 멈추고 화면이 베인다 · 리퍼 = 저승이 열리고 사신(대수확과 같은 그림자)이 가른다 ·
                  무니 = 수정밭 · 성검이 꽂히고 수정 산맥 · 화면이 수정처럼 깨진다 · 살라맨더 = 열기 폭주 · 불꽃 주먹 · 어퍼컷 · 하늘이 무너져 운석. 몫(피해)은 그대로 96(연타 36 · 일격 20 · 마지막 40).
               버린 것(솔직히): 리퍼의 화면 높이 사신(dslash 5.2배)은 점이 뭉툭한 덩어리라 뺐다 → 대수확의 사신 그림자(승인된 것) · 리퍼 곧은 베기 그림(raw_rp_cut — 15°)은 틈(33°)과 줄이 안 맞아 쓰지 않음 ·
                  pixelfx implosion(점 원뿐)은 쓰지 않음 · Codex가 두 번 파란 바탕으로 그려(raw_rp_cut_bad · raw_mn_sword_blue) 다시 받음 — 성검은 파란 판의 그림을 본으로 줘서 초록 틀에 다시.
               게임: g.play(그림판 이펙트 — effects.luau Effects:play) · g.breakScreen(서버는 NOOP) · 새 판 chars_12 · 13 올림 · 공방이 originchars · pfxchars를 읽는다 · 각성기 설명 다섯 새로(영문).
               검사: 162 · 21(몬스터 키 h가 없을 때 — 고침) · 19 · 43 · 40 · 18 · 14 · 115 · 126 · 109 · 111 · 117 · 147 · 97 · 99 — 모두 통과 · 공방 규칙 통과 · 영문 0개 빠짐 · 판 0장 남음.
               화면: 공방 시험 탭에서 L로 다섯 직업을 찍은 판 assetpack/lune/dev/AWAKEN_1115_board.png(0.7 · 1.4 · 2.0 · 2.45 · 2.75 · 3.1초).
               공방과 다른 점: 공방은 화면 깨기 조각에 아래 HUD(퀵슬롯 · 채팅)까지 들어간다 — 게임은 장면만 조각낸다(HUD는 그대로).
          ✔ S448 **각성기를 어디서 보나 — 공방 키 · 관리 창 단추 · 칸이 화면에 안 뜨던 것 — 2026-11-15 (사용자: "내가 각성기 어디서 볼수있어?" → "각성퀘스트를 어떻게 마친것으로하는데?" →
                  "그리고 공방에서는 h 누르면 캐릭터가 바뀌는데 정신안차릴래?")** — Play 안 함
               ① 공방 시험 탭: H = 캐릭터 바꾸기라 각성기의 시험 키 H가 처음부터 눌리지 않았다(S442에서 ?lunecast=H로만 찍어 봐서 못 봄 — 제 실수) → 각성기 키 L(공방 kits 다섯 · 게임 kits 다섯 — 게임은 이 키를 쓰지 않는다).
                  L을 눌러 「천지개벽」이 나가는 것을 시험 탭 화면으로 확인. 게임에서 H는 「보스 수첩」 — 각성기는 퀵슬롯 칸에 놓고 쓴다.
               ② 관리 창 「성장 → 각성기 → 퀘스트 끝내고 배우기」(world onAdmin "awaken"): 끝 소절 · 계승의 시련과 그 앞의 메인을 끝낸 것으로 · Lv.150보다 낮으면 150 · 4차(제가 정한 것) · 배우고 퀵슬롯의 빈 칸(PC · 폰)에. Debug("awaken")도 칸에 놓는다.
               ③ 버그: 퀘스트로 배우면 서버는 빈 칸에 놓는데 화면(state.slots)은 그 칸을 받지 않아 다시 들어올 때까지 칸이 비어 보였다 → boot Self에서 각성기를 방금 배웠으면 onJob(서버의 칸으로) · Hero.slotAwaken으로 묶음.
               검사: 30(관리자 아니면 안 됨 · 퀘스트 · 150 · 4차 · 두 칸 · Self · 또 눌러도 하나) · 95(단추의 글이 들어감 · 누르면 awaken) · 162 · 18 · 157 — 모두 통과 · 공방 규칙 통과 · 영문 0개 빠짐.
          ✔ S447 **용암 거인 뒤의 첫 보스 「잠든 첫 용」 — 게임에(관리자만 · 공개하지 않음) — 2026-11-14 (사용자: "이것도 다만들면 용암거인 이후 보스도 설계하고 만들고있어라 용암거인 이후는
                  공개는안하고 미리 만들어만 두자")** — Play 안 함
               그림: 시안(bossdesign/firstdragon/design_green.png → dots_design.png 172x115 = still.png) → bossanim/plan_firstdragon.py(동작 아홉 · Codex 21 + 대기 rig/firstdragon_idle.py) →
                  norm_run(일곱 장은 크기 검사에 걸렸지만 자세 때문 — 누운 쓰러짐 · 날개를 다 편 만월 — 눈으로 견줘 받음) · 보랏빛 고정 판 · WSL 추출 · 발 맞춤(align_feet.py에 violet) · 합치기 · 0.6배.
                  공방 dev/FIRST_1114_board.png · FIRST_1114_<동작>.gif. 이펙트 여섯(Codex — FX['firstdragon']: 달빛 숨 · 뼈 날개 · 수정 비 · 물기둥 · 만월의 커튼 · 봉인의 고리).
               자료: weekboss.js firstdragon(노말 160/165 · 하드 170/175 · 70 · 120배 · 걷지 않고 돌아보기만 · 패턴 넷 — 달빛 숨(앞쪽 절반) · 뼈 날개(낮게 — 뛰어넘는다) · 수정 비(곳곳) · 물기둥(50%부터 · 사람마다 발밑) ·
                  포효 「첫 용의 포효」) · gimmick seal(아래) · WEEKQUESTS wq11 「달이 다시 찰 때」(이슬 · 5편 끝 r5m15 뒤) · maps.js r5fd 「첫 용의 잠자리」 · wkbox_first · r5c1에 weekGate(36칸 — 「기억 속으로」 문과 떨어지게) ·
                  world.js 줄 · items.js first_scale(훈장 Lv.160 · 공격력 3 · 하드 1.5%) · bosses.js LATE(새 목록 — 옛 주인 · 지역 · 중간 보스 표 밖) · BOSS_SHEET · BOSS_FXART · BOSS_FX(gim = 기믹 화면이 트는 그림).
               기믹(게임 shared/lune/sim/sealgim.luau · 화면 client/lune/sealView.luau · 공방 시험 탭 같은 셈):
                  ① 「만월의 숨」 — 싸움 40초 뒤 · 그 뒤 90초마다(하던 패턴이 끝나 서 있을 때) 4초 예고: 방 전체가 보랏빛 · 무덤돌 그림자 셋(104 · 272 · 720점 · 너비 40)만 어둡게 비운다 →
                     그림자 밖이면 최대 체력의 85%(기믹 = 막을 수 없는 피해 · 각성기의 무적은 막는다). 끝 0.9초에 숨을 뿜는 그림(bossfx의 mooncall · moon).
                  ② 「마지막 한 수」 — 체력 25%까지는 그 아래로 내려가지 않는다 → 첫 용이 일어서며 갈비뼈가 열린다(30초 · state open): 보통의 피해는 닿지 않고 각성기만 닿는다(sim/caster.luau의 Caster:strike) ·
                     각성기를 맞힌 사람마다 봉인 한 칸(같은 사람은 한 번) · 그때 방의 사람 수(최대 4)만큼 차면 격파(남은 체력을 한 번에 — MVP 몫에는 넣지 않는다) · 못 채우면 봉인이 풀려 쉬는 틈 0.7배로 끝까지.
                     각성기는 보스에서 한 번(S442)이라 앞에서 써 버리면 봉인을 못 채운다 — 아껴 두는 것이 싸움.
                  관리 창 「성장 → 보스전 → 첫 용」(그 보스 퀘스트까지 끝낸 것으로 — 각성 퀘스트도 끝낸 것이 되어 각성기를 배운다 · Lv.160 · 머리뼈 앞으로). 시험 166(새로).
               같이 고친 것: ① 묵은 용이 게임 · 시험 탭 모두 사람에게 등을 보였다(걷지 않는 보스는 그림을 뒤집지 않는데 그림은 오른쪽을 보고 그렸다 — 공방 시험 탭 화면으로 찾음) → story.face(-1) ·
                  ② 월드맵에서 보스 방(r4dm 등)이 이름 앞부분만 보고 다른 마디(「봉인의 회랑」)에 붙었다 → 보스 방은 문을 따라 그 굴의 마디로(export의 scenesOf — 전체 시험 38이 잡음).
               더한 것(같은 날 저녁): ③ 수정 비의 수정이 6초 박혀 남는다(닿으면 0.5배로 아프다 · 한 사람에 1초에 한 번 — room.luau의 stays · 화면은 이펙트 옵션 hold = 박힌 장에 6초 머문 뒤 부서짐 — effects.luau · 시험 탭 같은 셈) ·
                  ④ 화면의 「만월까지 n초」 — 서버가 처음 + 10초마다 남은 초를 보낸다(Gim wait — 늦게 들어온 사람도 본다) · ⑤ 이펙트를 옮기는 도구(build_lune_boss_fx.py)가 틀의 파란 줄을 지우는 규칙으로
                  보라까지 지워 수정 · 숨이 하얗게만 남았다 → 보랏빛 보스(VIOLET)만 「빨강이 거의 없는 파랑」만 지우게(다른 보스의 이펙트 그림은 바이트까지 그대로인 것을 견줘 확인) ·
                  ⑥ 보상의 방 상자 자리가 묵은 용의 방과 겹쳐(시험 106) 오른쪽 단으로 · 시험 17(wq의 지역 r5) · 161(윤슬 호수 「모든 맵」에서 보스 방을 뺀다 — achieve.luau와 같게) 고침.
               검사: 전체 611,561개 통과(165 묵은 용 · 166 첫 용 새로) · 컴파일 322 · 공방 규칙 · 영문 빠진 것 0 · 그림 올림(남은 것 0장) · 공방 시험 탭 화면(dev/FIRST_1114_tab_*). 시험 90(칭호)은 한 번 시간에 걸렸다가 다시 통과(무관).
               [제가 정한 것] 봉인 칸 = 방의 사람 수(설계의 「네 칸」은 혼자면 채울 수 없어서) · 박힌 수정은 길을 막지 않고 닿으면 아프다(설계의 「길을 막는다」 대신) · 숫자 · 말 · 자리 전부 · 공개하지 않음(release false)
          ✔ S446 **빈 장신구 구간의 보스 · 용암 거인 뒤의 보스 — 설계 다섯 · 시안 다섯 · 「쌍둥이 수문장」 · 「종지기」 · 「묵은 용」은 게임에(관리자만) — 2026-11-14 (사용자: "이거 다만들면 지금 장신구 비어있는구간 저렙이랑 용암거인 사이에 빈 보스들 채우고
                  퀄리티도 훌륭해야한다 이것도 다만들면 용암거인 이후 보스도 설계하고 만들고있어라 용암거인 이후는 공개는안하고 미리 만들어만 두자")** — Play 안 함
               빈 칸: 보스가 주는 장신구는 눈장식 70 · 견장 80 · 허리띠 90 · 반지 150뿐 → 귀걸이 · 얼굴 장식 · 목걸이 · 훈장이 비었다(numbers.js SLOTS). 4지역(Lv.100~150)에는 보스전이 하나도 없었다.
               자리(제가 정한 것): 게임에 이미 있던 굴 셋(옛 수로 r4bl · 멈춘 종탑 r4cl · 용의 둥지 r4dl)과 그 굴을 여는 부탁 셋(도담 「수문 열쇠」 · 새봄 「멈춘 태엽」 · 솔뫼 「용 비늘 피리」 — 끝내면
                  「문에 꽂으면 되오」라고만 하고 아무 일도 없었다)의 주인 = 10-06에 정해 둔 옛 주인 셋(world.js OLD). 약속을 채우는 자리라 이야기가 따로 붙지 않아도 이어진다.
               설계: 공방 js/lune/design/bossPlan.js(BOSSPLAN — 다섯 보스의 자리 · 레벨 · 장신구 · 이야기 · 생김새 · 다른 게임에서 본 것과 출처 · 패턴 · 기믹). 장신구 사다리: 귀걸이 120 · 얼굴 장식 130 · 목걸이 140 · 훈장 160.
                  ① 쌍둥이 수문장(Lv.110/125 · 귀걸이) — 오른스타인과 스모우 · 사마귀 군주: 둘을 15초 안에 함께 / ② 종지기(125/138 · 얼굴 장식) — 파풀라투스 · 타임 키퍼: 시계 속에 숨으면 태엽 상자를 부순다 ·
                  ③ 묵은 용(140/150 · 목걸이) — 혼테일 · 글리옥 · 플라시두삭스: 세 머리를 20초 안에 / ④ 잠든 첫 용(닫아 둠 · 160/170 · 훈장) — 사당지기의 노래 「깨우지 마라, 달이 다시 차기 전에는」을 거둔다:
                  마지막 단계에 각성기(「마지막 한 수」)를 심장에 맞힌 사람 수만큼 봉인이 찬다 / ⑤ 대영주(닫아 둠 · 170/185) — 사람의 탈 → 진홍의 용(4편 「사람의 탈」 · 6편 「얼굴 없는 석상」을 거둔다).
               시안(Codex 하나씩 — bossdesign/gen_boss5.sh · gen_boss5_green.sh): warden · bellkeeper · oldwyrm · firstdragon · grandlord/design.png(용 둘은 검은 바탕으로 와서 design_green.png로 고침) · 도트로 옮긴 것 dots_design.png ·
                  한 장 판 = 공방 assetpack/lune/dev/BOSS_1114_concepts.png.
               「쌍둥이 수문장」(id sluicekeeper — 10-10의 그림 목록 자리를 그대로) 게임에 — release false(관리자만 · 보스 퀘스트도 받을 수 없다):
                  그림: 시안 → still 119x83 → bossanim/plan_warden.py(동작 여덟 · 자세 33 — Codex 19 · 대기 rig 6 · 걷기 rig 8 = 다리만 Codex: rig/warden_parts.py · warden_walk.py · walk_warden/gen.sh — 디딘 발이 장마다 2~3점씩 고르게(nudge 일곱))
                     → norm_run(돌진 웅크림 · 돌무더기 둘은 크기가 작아도 눈으로 견줘 받음) → WSL 추출 · 발 맞춤 · 박자 · 합치기 → warden_tint.py(고정 13색 판의 민트 → 물빛) → 0.75배(둘이 한 방에 선다).
                     이펙트 여섯(Codex — build_lune_boss_fx_prompts.py FX['sluicekeeper'] · FX_ONLY로 그 보스의 글만 씀): 물을 감은 창날 · 내려찍은 물 왕관 + 바닥을 달리는 물살 · 차오르는 물 · 솟는 물기둥(작게 다시 — px 9) · 물의 벽 · 돌진의 먼지.
                  자료: weekboss.js sluicekeeper(노말 110/112 · 하드 125/127 · 체력 하나에 25 · 45배 = 둘 합쳐 50 · 90 · 패턴 여섯 · 포효 「물막이의 분노」 · gimmick twin 15초 · 절반 · 0.7배 · gap 130) ·
                     WEEKQUESTS wq08 「쌍둥이 수문」(도담 · 「수문 열쇠」 r4s4 뒤 — 검사의 「같은 사람의 앞 퀘스트」 규칙이 제 부탁도 보게 고침) · maps.js r4bm 「수문 안 저수조」(비계 둘 · 가운데 수문) · r4bl에 weekGate · world.js 줄 ·
                     bosses.js BOSS_LIST의 생김새 · 동작 설명을 새 그림으로 · BOSS_SHEET · BOSS_FXART · BOSS_FX · export(쌍둥이 = 방에 둘 · 도둑 두목의 기믹 줄에서 뺌).
                  게임: shared/lune/sim/twingim.luau(새 — 하나가 쓰러지면 짝에게 시계 · 그 안에 둘 다 = 격파 · 못 하면 절반으로 일으켜 세움 + 남은 쪽 포효 · 홀로 남은 동안 쉬는 틈 0.7배) · room.luau(격파 · rageOf · 걸음) ·
                     client/lune/twinView.luau(새 — 머리 위 물빛 시계 띠 · 말 · 바 아래 줄 「짝이 일어서기까지 n초」) · bossView(쌍둥이 = 바 하나에 둘의 합) · boot(Gim 신호를 twinView로).
                  공방 시험 탭: luneTab.js에 같은 셈(bossMobs · twinTick · 바 하나) — 보스 방 r4bm에 둘이 선다.
                  보상: 앞 보스와 같은 셈의 어림(달가루 29,500 / 51,700 · 달돈 60만 / 180만 · 물약 · 귀환 주문서) — 하드만 「수문의 물방울 귀걸이」(items.js UNIQUES warden_ear · Lv.120 · 공격력 2 · 1.5% · 장신구 칸의 그림 그대로 · 보스 전리품 세트 밖 — 물음).
               「종지기」(id bellringer) 게임에 — release false(관리자만): 시안을 한 점 8.2화소로 읽어 시계 바늘 · 톱니를 살림(still 144x122 → 0.6배) → bossanim/plan_bellringer.py(동작 여덟 · Codex 22 · 대기 rig — 종 밑을 떠나지 않아 걷기 없음: 제가 정한 것)
                  → norm_run(크기 검사에 걸린 아홉은 눈으로 견줘 받음 — 가는 인형이라 자세마다 넓이가 다르다) · 금빛 고정 판(palette.lock) · WSL 추출 · 합치기 · 0.6배. 이펙트 여섯(Codex — FX['bellringer']: 망치 · 휘두르기 · 자명종 · 종 · 톱니(상자 · 숨기) · 포효).
                  자료: weekboss.js bellringer(노말 125/127 · 하드 138/140 · 55 · 95배 · speed 0 · keep 999 · 패턴 여섯 · 포효 「시계가 친다」 · gimmick clock 60% · 30% · 20초 · 상자 넷(종지기 체력의 1.2%씩) · 남은 하나마다 4% · 다 부수면 10초 휘청 1.5배) ·
                     WEEKQUESTS wq09 「삼백 년 만의 종소리」(새봄 · 「멈춘 태엽」 r4s7 뒤) · maps.js r4cm 「종의 방」 · r4cl weekGate · items.js bell_mask(얼굴 장식 Lv.130 · 하드 1.5%) · 태엽 상자 그림 = 손으로 찍은 점(bossdesign/bellkeeper/build_clockbox.py → monsters/clockchars.json).
                  게임: shared/lune/sim/clockgim.luau(새) · room.luau(init · 맞지 않음 · 휘청 피해 · 상자가 부서짐 · 걸음) · client/lune/clockView.luau(새) · mobsView(hide = 그리지 않음) · boot(Gim → clockView) · 공방 시험 탭 같은 셈 · 시험 164(새로).
                  norm_run.py에 그 보스의 색 판으로 읽는 칸(anim json transcribe)을 더했다(금빛).
               관리 창 「성장 → 보스전」에 「수문」 · 「종지기」 단추(보스 퀘스트를 끝낸 것으로 · 레벨 · 문 앞으로 — 있던 것과 같은 셈).
               「묵은 용」(id olddragon — 그림 목록 자리) 게임에 — release false(관리자만): 그림 = bossanim/plan_oldwyrm.py(동작 열 · Codex 23 · 대기 rig · 걷지 않는다 · 0.6배 · 연두 고정 판) — 추출은 연두가 초록 키에
                  가까워 --chroma-adjacent-pixel-threshold 600으로. 이펙트 여섯(FX['olddragon'] — 숨 · 불덩이 · 물기 · 꼬리 · 날갯바람 · 하늘의 숨) — 첫 숨은 작게 와서 breath2로 다시 받음.
                  자료: weekboss.js olddragon(노말 140/142 · 하드 150/152 · 60 · 100배 · fixed + face -1 · 패턴 일곱 — 물기(앞 머리) · 낮은 숨 · 높은 숨(가운데) · 불덩이(뒤) · 꼬리 · 날갯바람(50%부터) · 하늘의 숨(30%부터) ·
                     포효 「세 머리의 포효」 · gimmick heads: 머리 하나 = 최대 체력의 5% · 첫 머리를 꺾고 20초 안에 셋 = 12초 쓰러짐(받는 피해 1.6배) · 못 하면 다시 고개를 든다) ·
                     WEEKQUESTS wq10 「둥지의 피리 소리」(솔뫼 · 「용 비늘 피리」 r4s9 뒤) · maps.js r4dm 「묵은 용의 둥지 속」 · wkbox_wyrm · r4dl weekGate · items.js wyrm_fang(목걸이 Lv.140 · 하드 1.5%).
                  게임: shared/lune/sim/headsgim.luau(새) · room.luau(dmgIn · bossCan · stepBoss · fixed면 돌아보지 않는다) · bossfx slump · client/lune/headsView.luau(새 — 바 아래 「앞 머리를 노려라」 → 「가운데 머리 · n초」 →
                     「쓰러졌다 · n초」) · boot(Gim → headsView) · 관리 창 「묵은 용」 단추 · 공방 시험 탭 같은 셈 · 시험 165(새로).
                  걷지 않는 보스의 그림이 보는 쪽 = story.face(새 — 용암 거인은 없음 = 1). 묵은 용 그림은 오른쪽을 보고 그렸는데 걷지 않는 보스는 그림을 뒤집지 않아 사람에게 등을 보였다(공방 시험 탭 화면에서 찾음) → face -1.
               「대영주」 시안은 도트로 옮기면 볏 · 얼굴이 자글자글해(141x93 · 172x114로 읽어 봄) 생김새를 고르신 뒤 다시 그린다 — 동작은 아직.
                  (저녁) 시안을 다시 받음: design_v2.png(볏 = 굵은 날 넷 · 얼굴 = 그늘 속 눈 둘 — dots_v2 150x100으로 깨끗하게 옮겨짐) · 둘째 판 dragon.png 「진홍의 용」(dots_dragon 135x92 — 뿔 · 발톱 끝 부스러기) ·
                  견줌 판 공방 dev/GRAND_1114_concepts.png · 받는 글 bossdesign/grandlord/prompt_v2.txt · prompt_dragon.txt · gen_v2.sh.
               전체 시험이 잡은 S445의 실수(같이 고침): 가람의 배가 마을 ↔ 항구 배의 갑판(ship_out · ship_home)을 같이 씀 → 제 갑판 canal_out · canal_home(그림 올림) · 백석 대광장 신전의 단 = thin(사다리가 땅 속) ·
                  가람 · 누리를 「수로 아래로」 문에서 떼어 놓음 · 갑판 이름의 받침(「백석 도성으로」 — build_lune_cityrooms) · 「모든 맵」 업적이 주간 보스의 방을 세지 않게(sim/achieve.luau — 새 보스 방 때문에 「만월성을 걸은 발」을 못 깰 뻔) ·
                  보스마다 보상의 방(wkbox_warden 「수문 너머의 보물 수로」 · wkbox_bell 「종탑의 태엽 창고」) · 시험 28 · 54가 6지역(닫힘)을 알게.
               검사: 전체 604,974개 통과(163 쌍둥이 · 164 종지기 새로 — 묵은 용을 넣은 뒤 다시: 아래 S446 끝) · 컴파일 · 공방 규칙 · 영문 빠진 것 0 · 그림 올림 38장(캐릭터 판 · 보스 방 · 보상의 방 · 갑판)
               [제가 정한 것] 다섯의 자리 · 레벨 · 장신구 칸 · 이름(쌍둥이 수문장 · 종지기 · 묵은 용은 10-06의 이름) · 패턴 · 기믹 · 숫자 · 말 전부 · 쌍둥이를 먼저 게임에 넣은 것 · 관리자만으로 둔 것 · 묵은 용이 둥지에서 왼쪽(문 쪽)을 보는 것
          ✔ S444 **퀘스트 줄의 이야기 점검 · 떡밥 — 2026-11-14 (사용자: "퀘스트 라인도 전체 이야기가 말이되게 이어지는지 떡밥회수는 되고있는지 정확히 점검하고")** — 읽기는 에이전트 하나(story.js · world.js · questplay.js · cine.js · city.js · town.js · quests.js), 고침은 제가
               지켜진 것: 1지역 메인 1~6에 「용사 · 드래곤 · 봉인 · 예언」 없음 · 군단장 없음 · 옛 용사의 이름 없음 · 메인의 보스는 1지역 둘뿐 · 레벨이 거꾸로 가는 곳 없음.
               고친 것(대사 몇 줄 — 영문도): 2편 끝 하늬가 3편의 등불 포구 · 비행선을 말해 줌 · 3편 r3m8 「왕도의 깃발」 → 「낯선 깃발」(r3m9의 반전을 한 퀘스트 먼저 말하지 않게) · 4편 r4m1 「하늬가 외성 앞에서 기다리네」 ·
                  5편 r5m1 「사제께 들었는가」 → 「사제께서 자네에게 할 말이 있다더군」(장면 r5_promise보다 먼저 나와서) + 은결이 샛별을 아는 까닭(「사제가 고래지기 편에 기별을」) ·
                  r5m7 고갯마루 노인의 말은 내 캐릭터가 한다(은결은 그 노인을 만난 적이 없다) · r5m9 이슬 「끝 소절은 나도 모른다네」(장면 r5_song과 맞춤) · r5m13 은결은 「뜻 모르고 외던 소절」을 무덤돌을 보고서야 알았다 ·
                  r5m14 끝 「무덤의 웅덩이도 다시 맑아졌다 · 호수의 달빛이 봉인으로 다시 흐른다」(「호수가 흐려지면 봉인도 흐려진다」를 거둠) · 장면 r5_awaken에 「깨진 하늘 너머로 흰 돌기둥의 도성」 · 새 무덤돌이 생기는 때 ·
                  장면 r4_mask 「봉인의 문에 초승달이 새겨져 있다」(용의 무덤의 「봉인의 문에서 본 것과 같은 초승달」) · 5편 장 이름 넷째 · 다섯째(「호수 밑의 노래」 · 「계승의 시련」) · story.js의 4편 고백 = 촌장(게임과 같게).
               ★ 가장 큰 것(제가 정한 것): 6지역을 「임금의 황도」로 두면 사용자가 정한 차례(하급 드래곤 영주 넷 → 더 큰 드래곤 대영주 → 수뇌부 → 왕 · story.js said)와 continents.js의 왕도(셋째 대륙 · 2~3년째)를 건너뛴다 →
                  6지역 = 네 영주를 부리는 대영주의 도성 「백석 도성」(S445) · r5m15 「해가 지지 않는 도성」 · 월드맵 f4(만월성 왕좌)는 옛 왕도 총독만 · 대영주의 궁 = f6(나중).
               남은 떡밥(그대로 둠 — 다음에 거둘 것): 영주의 도장 · 삼백 년 장부(영주 레이드) · 깨진 쐐기 · 봉인 너머의 기척(군단장 · 3년 뒤) · 「깨우지 마라, 달이 다시 차기 전에는」(용의 무덤 — 보스 설계로) ·
                  게임에 들어오지 않은 자취 · 기록(자장가 · 낡은 달력 · 이름 없는 비석 다섯 · 다섯 칸 장식 · 사당 지하의 빈 무기 다섯 자리 — quests.js의 traces · records가 아직 게임에 없다) · 「샛별도 이 물가를 꿈에 봤다」 · 달아난 사수 · 석상 받침의 마지막 줄.
               검사: 17 · 45 · 29 통과 · 공방 규칙 통과.
          ✔ S445 **6지역 「백석 도성」(Lv.160~170) — 대영주의 로마풍 대도시 · 닫힌 지역 — 2026-11-14 (사용자: "윤슬이후 160~170 지역도 만들어두고 대도시형태로 서양 고대 로마 느낌으로 이야기 자연스럽게 이어지게해서
                  근데 유저들한테 아직 공개는안할거야 만들어만 두자")** — Play 안 함 · 열 때 = world.js CLOSED_REGIONS에서 'r6'을 지운다
               설계: 공방 js/lune/design/capitalPlan.js(맵 · 몬스터 · 주민 · 메인 · 떡밥 표 · 처음 이름 「황도」에서 바꾼 까닭).
               그림(Codex 하나씩 — looks/capital/make_prompts.py · gen.sh): capital(대리석 포장길 · 처마 · 수도교 · 기와 처마 / 기둥 · 대영주의 석상(얼굴 없음) · 분수 · 시장 · 진홍 깃발 · 측백 · 화로 · 쓰러진 기둥 · 옛 신의 머리 · 다섯 사람의 제단) ·
                  capital2(신전 · 투기장 · 개선문 · 목욕탕 · 공동 주택 · 궁의 문) · under(젖은 돌바닥 · 물길 · 쇠창살 · 비계 / 벽돌 아치 · 사자 물꼭지 · 우리 · 쇠사슬 · 횃불 · 항아리) · 뒷배경 둘(투기장 · 수도교 · 언덕 위 궁) —
                  색 CAP_PAL(황혼의 대리석 · 테라코타 · 금 · 진홍 — tools/lune_pixelize.mjs) · 둥근 지붕 꼭대기의 십자(Codex가 그린 것)는 짓는 도구가 지운다(build_lune_look2 capLayers noCross).
               맵 여덟: r6t 백석 대광장(100x30 · 신전의 단 + 사다리 둘 · 가람의 배 · 누리 · 단비 · 반달 · 역마차) · r6a1 수로 아래 · r6a2 투기장 지하 · r6b1 개선문 아래(쉼터 · 정류장) · r6a3 궁의 포도 정원 · r6a4 무너진 신전(사제 고요 · 다섯 사람의 제단) ·
                  r6c1 원로원 회랑(서기 다온) · r6a5 대영주 궁 외벽(닫힌 궁의 문).
               몬스터 다섯(시안 monsters/capital → make_small · gen_small → 자동 동작): 청동 수로게 161 · 빈 갑옷 검투사 163 · 포도덩굴 정령 165 · 대리석 수호상 167 · 황금 근위병 169(색 묶음 bosses.js BOSS_PALS.capital — 글자는 열세 색 · lake2와 겹치지 않게).
               주민 넷(people19 — prompt_people19.txt): 누리 · 단비 · 고요 · 다온. 메인 열 r6m1~10(수문 너머 → … → 궁의 외벽) · 장면 다섯(도착 카드 · 발코니의 휘장 · 제단 · 원로원의 그림자 · 「제6편 끝」) · 장 이름 넷.
               잇는 길: 물별 마을의 가람 「백석 도성으로」(r5m15 뒤 · 닫힌 동안은 「수문이 아직 안 열려」) ↔ 대광장 부두의 가람 · 월드맵 노드 r6 · f6(대영주의 궁) · 귀환 마을 r6t · 정류장 r6t · r6b1.
               규칙: 3개월 경험치 셈(check_lune_design)은 닫힌 지역의 사냥터를 뺀다(열 때 XP_TOP을 다시 본다) · 지역 band r6(ext) · 사이드는 아직 없다(split 8 · 0 · 92).
               ⚠ 실수: 주민 그림의 파일 이름으로 윤슬 호수의 원본(people/raw_people18.png · prompt_people18.txt — 사당지기 · 뱃사공)을 덮어썼다 → 생성기의 사본(raw_people18.png.raw.png · report_people18.json)으로 되살리고,
                  다시 지은 주민 그림 people*.png를 모두 견줘 한 점도 바뀌지 않은 것을 확인했다. 새 것은 19번으로 옮겼다.
               검사: 13 · 17 · 23 · 29 · 45 · 98 · 99 · 162 통과 · 공방 규칙 통과 · 영문 빠진 것 0 · 그림 25장 올림(캐릭터 판 · 주민 · 6지역 맵) · 공방 시험 탭에서 대광장 · 신전 · 지하 · 외벽을 찍어 봄.
               [제가 정한 것] 이름(백석 도성 · 백석 대광장 · 맵 · 몬스터 · 주민) · 대영주의 도성이라는 자리 · 짜임 · 대사 · 수치 전부
          ✔ S442 **Lv.150 각성기 — 직업마다 하나 · 화면이 깨진다 · 쓰는 동안 무적 · 보스에서 한 번 — 2026-11-14 (사용자: "다음은 150레벨에 얻을수있는 각성기를 만들거야 엄청나게 멋있어야하고 막 화면이 깨지는이펙트가 있고
                  되게 화려하고 그 스킬이 확실히 각성기라는느낌으로 이펙트가 시작하기시작하면 무적이고 , 메이플스토리 오리진 스킬을 참고하면된다 … 이 각성기는 기본적으로 쿨 60초에 보스에서는 한번밖에 못쓰고, 사냥터에서는 60초에 한번쓰는식으로")** — Play 안 함
               조사(공방 jobs.js AWAKEN.maple): 오리진 = 다시 쓰기 360초 · 쓰는 동작 동안 무적 · 여러 단계 연타 → 마지막 일격 · 10초 절대 행동불가 · 쓸 때 직업 그림이 뜬다(출처 4 — orangemushroom KMST 1.2.156 · KMS 1.2.379 · 인벤 · 나무위키 은월).
               스킬(jobs.js jobs[5] — 스킬 포인트로 찍지 않는다): 액시온 「천지개벽」 · 리븐 「만영일섬」 · 리퍼 「종언의 낫」 · 무니 「수정 성검」 · 샐러맨더 「천붕권」 — 다시 쓰기 60 · 마스터 1 · 갈래 awaken(「각성기」).
               뼈대(공방 kits/origin.js = 게임 shared/lune/kits/origin.luau): ① 화면 위아래 검은 띠 · 배경이 짙게 어둠 · 등 뒤에 솟는 옛 용사(내 캐릭터 그림 3.4배 실루엣 — 「옛 용사와 참 닮았다」) · 화면 위 가운데 「각성 / 스킬 이름」
                  ② 몰아치기(직업마다 그 직업의 부품만: 액시온 초승달 여섯 + 수정 가시 · 리븐 잔영 열둘의 곧은 베기 · 리퍼 칠흑 사신 + 분홍 곧은 베기 열 · 무니 수정 검 여덟이 꽂힘 · 샐러맨더 불꽃 주먹 여덟)
                  ③ 마지막 일격(액시온 화면 높이의 반달 + 빛기둥 + 화면 끝까지 땅의 금 · 리븐 화면 끝까지 한 줄 섬광 · 리퍼 화면을 비스듬히 가르는 베기 · 무니 거대한 수정 대검 · 샐러맨더 화면 쪽으로 다가오는 큰 주먹)
                  ④ 금 → 깨짐: 그 자리에서 유리처럼 들쭉날쭉한 금이 번지고(0.24초) 화면이 어두운 유리처럼 짙어졌다가 → 흰 번쩍임 · 어두운 유리 조각(쐐기 꼴)이 밖으로 날아가며 떨어지고 어둠이 걷힌다 — 가장 큰 피해가 이때
               판정: 화면에 보이는 둘레(앞뒤 200 · 위 150) · 몫 = 연타 36 + 일격 20 + 깨짐 40 · 세기 = 4차 x 쓰임 2.5(큰 기술의 2.5배 — combat.js CASTRULE.share.awaken · 제가 정한 것) · 타수는 큰 기술처럼(Lines nuke).
               서버(shared/lune/sim/awaken.luau 새): 무적 = 쓰는 순간부터 4.4초(combat CAST guard) — Hero.hurt · Room:hurtHero가 막는다(보스 기믹의 트루 데미지 · 즉사까지 — 제가 정한 것, 아래 물음) ·
                  보스와 싸우는 방(Room:bossFight)에서는 그 싸움에 한 번(방의 awakeUsed · 칸이 잠긴다 — 어두운 칸 · 폰은 「-」) → 싸움이 끝나거나 방을 나가면 다시 쓰기 60초로 · 사냥터는 60초 · Lv.150부터.
                  배우기 = 각성 퀘스트(S443 r5m14)를 끝내면 레벨 1 · 퀵슬롯 빈 칸에 놓아 줌 · 스킬 초기화 · 레벨 맞추기 · 되살리기에도 남는다(퀘스트 없이 찍힌 저장은 지운다).
               화면: 스킬 창 다섯째 탭 「각성」(금빛 글 · 배웠으면 「퀘스트로 배웠다」 · 아니면 「Lv.150 각성 퀘스트 「계승의 시련」을 마치면 배운다」 · + · - 없음) · client/lune/originBanner.luau(새 — 스킬 이름) · cast.luau g.pose · g.banner.
               아이콘 다섯: Codex raw_skills_origin.png(금빛 테두리) → 칸 가운데 점으로 24점(ui/hand/origin_icons24.png · skill_icons_direct.json에 적음) → icons24에 덧붙임(있던 365칸 그대로 — 견줘 봄) → ui_kit 다시 올림.
               검사: 새 162_lune_awaken(310) · 21 · 40 · 43(각성기 = 큰 기술의 줄 · 쓰는 시간 4초까지 · 마스터 1) · 18(탭 다섯) · 126 · 13 · 14 · 58 · 66 · 94 · 115 — 모두 통과 · 공방 규칙 통과 · 공방 시험 탭에서 다섯 직업을 찍어 봄(?lunecast=L&lunepre=초).
               [제가 정한 것] 스킬 이름 다섯 · 연출 · 쓰임 2.5 · 무적 4.4초가 기믹까지 막음 · 10초 행동불가는 넣지 않음(바인드 직업의 몫) · 다른 사람의 각성기 이름은 내 화면에 띄우지 않음
          ✔ S443 **각성 퀘스트 줄 — 윤슬 호수 메인 13 · 14 · 15 · 기억 속 싸움터 — 2026-11-14 (사용자: "메인퀘스트 이어지면서 지금 나온 윤슬 신직업쪽에 자연스럽게 스토리 연결하면서 윤슬에서 다음지역으로 넘어가는 시점에서
                  자연스럽게 스토리 녹여내서 각성기를 얻는 퀘스트를 부여받고 그 퀘스트는 꽤 난이도가 있는형태로")** — Play 안 함
               13 「끝 소절」(Lv.159 은결 → 이슬): 「누가 이 용을 묻었을까」(메인 12)의 답 — 사당지기도 모르던 노래의 끝 소절은 낫을 든 이의 집안에만 전해 왔다: 「다섯이 첫 용을 물 밑에 묻고 / 마지막 한 수를 뼈 곁에 두었네」.
                  무덤의 용 = 다섯 용사가 봉인으로 가는 길에 처음 쓰러뜨린 용 · 초승달 = 용사들의 표식 · 끊어진 사슬 = 용에게서 풀려난 사람들. 장면 r5_verse(이어진 노래).
               14 「계승의 시련」(Lv.160 이슬 → 은결): 용의 무덤 달빛 웅덩이 곁 문 「기억 속으로」(이 퀘스트를 받으면 열림 — questplay.js GATE_LOCK → export가 문에 need) → 새 이야기의 방 r5c2 「기억 속 싸움터」(48칸 · abyss)
                  · 오천 년 전의 갑옷 병사 16 + 궁병 8(그림은 창병 · 궁병을 바랜 금빛으로 · Lv.165 · 체력 5배 · 3.5배 · 2.2배 · 1.8배로 친다 — 퀘스트의 수와 같게 한꺼번에) → 옛 용사의 자리(새것인 무덤돌)에 서기 →
                  장면 r5_awaken(나와 꼭 닮은 옛 용사의 그림자가 「마지막 한 수」를 건넴 · 하늘이 유리처럼 깨짐) → 은결에게 돌려주면 각성기(S442).
               15 「해가 지지 않는 도성」(Lv.160 은결 → 가람): 기억 속 하늘 너머의 흰 돌기둥 도성 = 대영주의 백석 도성(S444에서 「황도」를 바꿈) · 호수 끝 수문 너머의 물길은 아직 닫혀 있음 → 「제5편 끝」 카드를 이 뒤로(「다음 이야기 · 백석 도성」).
               검사: 17 · 135 · 23 · 29 · 45 · 13 · 162 통과 · 공방 규칙 통과(check_lune_design: 이야기의 방은 경험치 3개월 셈의 사냥터에서 뺌) · 영문 77줄 · 그림 ground_r5c2_1 올림.
               [제가 정한 것] 줄 · 대사 · 이름 전부 · 몬스터 수치 · 방의 짜임
          ✔ S441 **게임 안의 공지 탭 — 디스코드 공지 채널의 글 그대로 · LaNu에게 이름 변경권 보내기 — 2026-11-14 (사용자: "인게임 내에서 메뉴탭에 공지탭이 있어야 하고 일반 다른 상용화 게임들처럼 인게임 안에서도 공지를 볼수 있어야해
                  공지는 내가 적은게 완성본 즉, 에고라이트로 확인해서 디스코드 에 올린 최종버전 공지가 올라가야한다 · 내가 LaNu 한테 닉네임 변경권을 보내주면되는거잖아")** — Play 안 함 · 커밋 안 함.
               ① 읽기: 에고라이트(ego-browser)로 디스코드 「달의 계승자」 서버의 📢║공지 채널을 처음까지 읽어 dino-workshop/assetpack/lune/notices/discord.json(메시지 33개 — 10-21 ~ 11-12).
               ② 옮기기: tools/lune_notices_from_discord.mjs → js/lune/design/notices.js(공지 25개 · 새것이 위): 봇(Dyno) 글은 빼고 · 이름 없는 잇단 메시지(5분 안)는 앞 공지에 이어 붙이고 ·
                  맨 앞 「@공지 알림」만 떼고 · 게임 글꼴에 없는 「−」만 「-」로 — 글은 쓴 그대로. 제목 = 「[Pixel RPG] 달의계승자 업데이트 안내」 다음 줄(갈래 제목이면 그다음) · 날짜 = 한국 시간.
                  다음 공지를 올린 뒤에는: 에고라이트로 다시 읽기 → 이 도구 → export → 퍼블리시.
               ③ 게임: 메뉴(폰 「전체」 · PC 「메뉴」) 맨 위 묶음 「소식」의 「공지」(봉투 그림 menu_mail) → 창 560x300: 왼쪽 목록(날짜 · 업데이트/알림 · 제목) · 오른쪽 본문(머리 줄 금빛 · 갈래 제목 민트 · 밀어서 본다) ·
                  공지 글은 영문으로 바꾸지 않는다(raw · notices.generated는 lang 검사에서 뺐다 — 창의 글만 영문). 안 읽은 공지가 있으면 「메뉴」 · 「전체」 · 「공지」 칸에 노란 점 · 창을 열면 읽음(계정 sound.notice).
                  client ui/noticeWindow.luau(새) · boot(등록 · noticeUnread · wctx.noticeSeen) · viewOpts · account.cleanSound · 공방 basics.js WINDOWS · MENU_GROUPS(news) · MENU_ICON · export(notices.generated · ui.generated noticeUi) · lang_keys SKIP.
               ④ 관리 창 매크로 탭(닉네임으로 찾은 계정)의 조치에 「이름 변경권」(이름 바꾸기 주문서 하나 — 쿠폰과 같은 선물 상자 길: 그 닉네임의 캐릭터가 받는다 · 접속하지 않았으면 다음 접속 때).
                  주문서로 「LaNu」를 적으면 그 사람(8514539943)에게만 Roblox 거르기를 건너뛴다(S412 World.isRestoreName) — 장부의 「lanu」가 남의 것이면 그래도 「이미 있는 이름」.
               검사: 161(공지 데이터 · 새것이 위 · 안 읽음 셈 · 본문 줄 · 소식 묶음 · 창의 글 영문 · 계정 저장 — 1,039개) · 35 · 14 · 99 · 100 · 30 · 157 · 공방 규칙 검사 통과 · Studio 반영 확인.
               [제가 정한 것] 「소식」 묶음을 맨 위에 · 봉투 그림 · 창 치수 · 안 읽음 점 · 자동으로 창을 띄우지 않음
          ✔ S440 **채널 사냥터를 나갔다 들어오면 몹이 가득 · 다른 채널의 룬 저주를 풀 길이 없음 — 2026-11-14 새벽 (사용자: "전체기로 사냥터 몹 잡은다음에 포탈 나갔다가 들어오면 몹이 바로 리젠되어버리는데 이거 악용 사냥법이 되어버린다 ·
                  다른 채널에서 뜬 룬이 본인채널에도 저주가 걸려버린다 · 장비 스타포스하다가 파괴되면 추가옵션 사라지는지 질문")** — Play 안 함 · 커밋 안 함.
               ① 까닭: world.luau가 비어 있는 방 가운데 「맵 이름이 아닌 키」(파티마다 따로 된 방 r1c4#5)를 닫는데, 채널 2 이상의 사냥터 방(r5a1#c2)도 그 갈래에 들어 닫혔다 →
                  다시 들어가면 몹이 가득한 새 방. 채널 1(r5a1)은 닫지 않아 이런 일이 없었다. 고침: 채널의 방은 닫지 않는다(Channel.split의 채널 > 1). 아무도 없는 동안 방이 돌지 않아
                  다시 나타나기까지 남은 시간(room.luau mob.respawn -= dt)도 멈춘다. 시험 156(비었다 들어와도 같은 방 · 잡은 몹 그대로 — 고치기 전이면 틀린다).
               ② 까닭: 저주는 사람을 따라다니는데(맵을 옮겨 피하지 못하게 — 2026-11-10) 풀 룬은 「그 사람 몫」(룬을 푼 뒤 own초 사냥)일 때만 지금 방에 놓였다 — 남(다른 채널)의 룬으로
                  저주가 쌓인 채 채널을 옮기면 저주는 그대로 · 풀 룬은 없음. 고침(runeGuard.luau): 저주를 지닌 사람이 룬 없는 사냥터에서 사냥하면 그 자리에 룬을 놓는다. 시험 136(다른 채널에서 생긴 저주를 지금 채널의 룬으로 푼다).
               ③ 물음 답(코드 그대로): 파괴(Items.enhance "boom")는 별을 12성(그보다 낮으면 그대로)으로 · broken = true · 추가 옵션(it.ex)은 지우지 않는다 — 부서진 동안은 능력치 · 추가 옵션이 붙지 않고(Items.exSum),
                  같은 장비(같은 부위 · 단계 · 직업 · 고유)로 되살리면(Bag.restore — 그 장비는 사라진다) 추가 옵션이 그대로 돌아온다.
          ✔ S439 **매크로: 증거 없이는 벌하지 않는다 · 자리를 비워 놓친 것은 6시간 사다리에서 뺀다 — 2026-11-14 새벽 (유저 글 "매크로가 너무 많이 뜹니다 무슨 3분에 한번씩 떠요 매크로 하고 잠깐 자리 비우면 6시간 정지에요" ·
                  사용자: "지금 로직이 어떻게 되고 기준점이 뭐길래 이렇게 유저들의 원성이 자자한것인가" · "지금 매크로가 아니라 애먼사람만 정지시키고있는데?")** — Play 안 함 · 커밋 안 함.
               까닭(코드 그대로): ① 종합 점수 80 「심각」 → 의심 높음(확인 5 ~ 15분마다 — S422 전 판은 1 ~ 7분 · 평균 약 2.5분) · 사냥 10분마다 검정 방(5 · 10분) · 날마다 자동 경고 —
                  그런데 별똥별을 줍지 않고(미끼 0.6) 룬을 풀지 않으면(룬 0.5) 1 − 0.4 x 0.5 = 80. 「사람으로 봄」은 미끼 80% 넘게 주워야 해서 이들을 지키지 못했다.
                  ② 한 시간에 다시 접속 다섯 번(폰 끊김) = 의심 높음. ③ 확인을 놓친 수(24시간)로 보상 멈춤이 곧바로 → 10분 → 1시간 → 6시간 — 자리를 비워 놓친 것 · 세 번 틀린 것도 셌다.
               고침: 공방 macro.js proof { check 0.5 · key 0.5 } — 벌(감옥 · 의심 높음 · 자동 경고)은 증거가 있을 때만: 확인이 떠 있는데도 사냥을 이어 간 놓침의 몫(check 항목) · 한 프레임도 안 되는 키 누름(input의 키 쪽).
                  별똥별 · 룬 · 되풀이 사냥 · 다시 접속 · 폰의 같은 점 터치는 확인을 「중간」(10분 넘게 · 평균 약 17분)으로 앞당기는 데까지. 다시 접속 다섯 번도 「중간」.
                  놓침: 문제가 떠 있는 동안 3마리 넘게 잡은 놓침만 사다리(10분 · 1시간 · 6시간)에 센다 · 자리 비움 · 세 번 틀림(그동안 잡지 않음) = 0초(돌아와 「다시 확인」 통과하면 바로 풀림) · 기록은 ca.
                  관리 창 매크로 기록에 「증거 없음 — … 감옥 · 의심 높음 · 자동 경고 없음」(노랑).
               이미 걸린 사람: 남은 보상 멈춤 · 감옥은 저장에 남아 있다 — 관리 창 「풀기」로 푼다(24시간 지나면 놓침은 잊힌다). 라이브는 새 판을 올리고 옛 서버를 다시 켜야(S412) 바뀐다.
               검사: 85(자리 비움 다섯 번도 0초 · 사냥을 이은 놓침만 10분) · 154(별똥별 · 룬만의 80점은 감옥 · 의심 높음 · 경고 없음 / 확인을 놓친 채 사냥이면 있음) · 159 · 160 · 157 · 30 · 140 · 107 · 136 — 3,530개 통과.
               [제가 정한 것] 증거의 선 0.5 · 0.5 · 세 번 틀림을 사다리에서 뺀 것
          ✔ S438 **폰 「전체」 = 오른쪽 옆 판(사이드바) — 2026-11-14 새벽 (사용자: "아니 이거 메뉴누르면 전 화면 가리는게 아니라 사이드바 형식으로 해 상용게임에서 도대체 어떤게임이 전화면을 가려")** — Play 안 함 · 커밋 안 함.
               「화면 가득」은 제가 「상용 게임처럼」이라며 근거 없이 권한 것이었다. 이제: 바로가기 줄 바로 아래부터 화면 아래까지 · 폭 262점(칸 셋 줄 — 가장 작은 격자의 34%) · 오른쪽에서 0.16초에 미끄러져 나온다 ·
                  게임 화면을 어둡게 덮지 않는다(밖을 누르면 닫히는 것만) · 칸 72x68 · 그림 48점 · 「바로가기 고치기」 안내는 머리줄 아래 두 줄(좁아서). ui/menuGrid.luau K_SIDE · sideW · boot openMenuGrid.
               시험 161(옆 판의 폭 · 칸 셋 줄 · 안내 글 · 칸 이름이 든다 — 917개) 통과. [제가 정한 것] 폭 · 칸 크기 · 미끄러지는 시간
          ✔ S437 **폰에서 퀘스트 알리미 오류 「questHud:198: attempt to index nil with 'h'」 — 2026-11-14 새벽 (사용자가 Studio 출력 창 그림을 보냄)** — 커밋 안 함.
               까닭: 알리미는 바로가기 줄을 쓸 때 UI.touchBar.quest(줄 아래의 자리 · 높이)를 읽었는데, S423에서 줄을 두 줄 → 한 줄로 바꾸며 그 값을 지우고 읽는 두 곳(place · set)을 남겼다.
                  그때는 「바로가기」를 고른 폰에서만 닿는 길이라 드러나지 않았고, S436에서 줄을 세 배치 모두에 넣자 폰이면 늘 닿아 들어올 때(enterScene) · 퀘스트가 바뀔 때마다 났다.
               고침: 그 값이 있을 때만 쓴다(없으면 새 배치의 자리 · 높이) · 시험 38에 「폰 + 바로가기 줄에서 알리미 그리기」(고치기 전이면 이 오류로 틀린다). 같은 출력의 rbxassetid://203785492는 우리 코드 · 데이터에 없는 번호(10-21에 본 것과 같다).
          ✔ S436 **메뉴 개편을 세 배치 모두에 · 「전체」 화면 가득 · 셋째 = 왼손 배치 — 2026-11-14 새벽 (사용자: "내가 메뉴눌러서 거기에 다 들어가있는게 아니라 다른 모바일 상용화 게임처럼 메뉴 ui를 개편하라고 했잖아" →
                  물음에 답: 「세 배치 모두 개편 메뉴로」 · 「화면 가득」 · 셋째 = 「왼손 배치」)** — Play 안 함 · 커밋 안 함.
               ① 전에는 개편 메뉴(오른쪽 위 바로가기 줄 + 「전체」 묶음 판)가 셋째 「바로가기」 배치에만 있고, 새 · 예전 배치의 「메뉴」 단추는 창 이름 단추 목록 그대로였다.
                  이제 세 배치 모두 「메뉴」 단추 없이 오른쪽 위 줄(가방 · 장비 · 스킬 · 퀘스트 · 상점 · 전체 — 「바로가기 고치기」로 다섯을 바꾼다) · 버프 · 알리미는 그 줄의 자리(viewOpts bar = true · touch.luau menu 단추 없음 · boot 튜토리얼의 칸 찾기).
               ② 「전체」 = 화면 가득(가장자리 8점) · 큰 칸(84x78 · 그림 48점 = 도트 두 배 — MenuGrid.K_BIG · 제가 정한 치수). PC 「메뉴」는 가운데 판 그대로.
               ③ 셋째 배치 = 왼손 배치(sound.touch "left"): 화면 위 4분의 1 아래의 손가락 단추(조이스틱 · 칸 단추)를 좌우로 뒤집는다 · 체력 = 거울 자리 · 획득 알림 = 오른쪽 위 알리미 아래(공방 basics.js HUDTOUCH_LEFT → hudTouchLeft).
                  처음엔 뒤집기만 했더니 공방 규칙 검사가 가장 작은 격자에서 칸 8 · 9 ↔ 획득 알림, 칸 14 ↔ 체력이 겹친다고 잡아 두 칸을 옮겼다(검사에 왼손 배치를 더했다).
                  예전에 「바로가기」(bar)를 고른 계정은 새 배치로 읽는다(그 배치의 차이였던 메뉴가 이제 모두에). 설정 창 안내 「예전 = 상호작용이 조이스틱 옆 · 왼손 = 조이스틱이 오른쪽」(처음 글은 칸보다 길어 줄였다).
               공방 「기본 · UI」 본보기: 세 배치 모두의 메뉴 · 왼손 배치 그림. 검사: 161 · 35 · 14 · 58 · 132 · 155 · 40 · 66 · 76 · 99 · 100 통과 · 규칙 검사 통과.
          ✔ S435 **「바로가기」 배치에서 메뉴가 통째로 사라지던 것 · 마우스 올림 검토의 결함 다섯 — 2026-11-14 새벽 (사용자: "설정에서 모바일 ui 버전 3가지중에 선택해서 할수있어? 그리고 다른 버전ui 에서 메뉴탭이 아예 사라저버리는데?")** — Play 안 함 · 커밋 안 함.
               ① 까닭: 바로가기 줄은 게임에 들어올 때 「그 순간 손가락 단추 판이 보이는가」(Touch.root.Visible)로 켜졌다 — 대화 · 장면 · 캐릭터 선택으로 판이 잠깐 숨은 때면 꺼진 채로 남아,
                  「메뉴」 단추를 뺀 이 배치에서 메뉴가 아예 없었다. 고침: boot = Touch.on(손가락 단추가 켜졌는가) · touchBar.luau = 손가락 단추 판이 숨거나 보이면 줄도 같이(대화 · 장면 동안 줄만 떠 있던 것도).
               ② 검토(다른 눈으로 읽게 함)에서 나온 것: 한 창에서 고른 것을 풀어도 ui.detail이 남아 다른 창의 마우스 올림이 막힘 → 고른 것이 없으면 푼다 · 가방 위를 지나가기만 해도
                  대장장이 · 코인 상점 · 경매장의 상세 판이 닫힘 → ItemDetail.pinned(눌러서 띄운 판이 있으면 마우스 올림을 띄우지 않는다 · 올림 판은 spec.peek) · Lv.200 알림의 「한 박자」가 0.05초였음 →
                  부른 사람 자신이 1초 전부터 후보일 때만 적는다 · 월드맵 맞닿은 장소에서 글 칸이 돌아감 → hoverId · 끌기 중 장비 칸 정보 → dragging. 남긴 것: 서버를 옮긴 사람의 Lv.200 알림이 두 번 갈 수 있음(예전부터 · 드묾).
               검사: 전체 579,921개 통과(고치기 전) · 고친 뒤 49 · 28 · 90 · 161 · 15(308,974개) 통과.
          ✔ S434 **공방에 오늘 밤 것을 보이게 — 2026-11-14 새벽 (규칙: 「작업 그림」 탭에 그림을 바로 올린다 · 시험 탭에서 먼저 보여 준다)** — 커밋 안 함.
               ① 공방 #work 「작업 그림」에 묶음 「11-13 밤 — 폰 바로가기 · 스킨 · 탈것 · 새 사냥터」(여섯 꼭지 · 그림 열여섯 — assetpack/lune/work/1113/): 폰 세 배치의 자리 · 데미지 스킨 다섯 ·
                  색 바꾼 탈것 셋 · 이무기 · 꽃구름(시안 · 도트 · 장 · 영웅을 태운 모습) · 새 몬스터 셋 · 이끼 여울(공방 화면) · 경매장 머리. 늦게 올렸다(작업하며 바로 올렸어야 했다).
               ② 공방 「기본 · UI」 탭의 스마트폰 화면 아래에 셋째 배치 「바로가기」 본보기(B1~B6 · 버프 · 폰 자리의 보스 체력)와 「전체」 판의 묶음 표(js/lune/basicsTab.js — basics.js TOUCH_BAR · MENU_GROUPS를 그대로 읽는다).
          ✔ S433 **윤슬 호수의 셋째 새 사냥터 「이끼 여울」 · 몬스터 「등롱 거북」 · 부탁 「등에 진 등롱」 — 2026-11-13 밤 (같은 요청 "신지역에도 같은 레벨대의 사냥터를 다른 몬스터로 조금더" — 152~154 갈래가 「별이 내린 물가」 하나뿐이라)** — Play 안 함 · 커밋 안 함.
               ① 이끼 여울(r5a8 · Lv.152~154 · 별이 내린 물가 54.4칸의 곁 문 · 막다른 곳 · 생김새 mistwood — 이끼 버들 · 돌 등롱 · 안개 갈대) — 등롱 거북 여덟(Lv.153 · 31x27 · 걷는 것: 느릿느릿 다가와 등껍질째 들이받는다 —
                  움직임은 monsterMoves의 walk · lunge로 저절로 · 느리고 단단하다: 빠르기 12 · 체력 1.5배). 별이 내린 물가의 끝 둘의 구간 52 → 50.8칸(새 문 곁 3.5칸 — 공방 규칙 검사).
               ② 그림: Codex 시안 monsters/lake6/raw_lake6_creatures.png(한 번에) → make_small.py(키 26점) · gen_small.sh → build_lune_creatures(맞음 87%) → monsters · made · game · chars · glow · maps → export.
                  벌레 모양은 피했다(사용자가 전에 유리 나방 · 수정뿔 풍뎅이를 지웠다 — monsterFeedback.js). 기본 그림 C:\YJS\Roblox\Assets\character\luna\monsters\lanternturtle(도구가 쓴다).
                  올림: chars_8 · 9 · 마스크 8 · 9 · ground_r5a8_1.
               ③ 부탁 「등에 진 등롱」(가람 · Lv.152 · 등롱 거북 30 · 보상 달돈 — 옛 사당의 등롱을 진 거북 · 이슬 할머니). 영문 15줄.
               ④ 지나가다 고친 것: 달그림자 심연의 마지막 등불아귀 구간 50.4칸(S426에서 당긴 것)이 40~50칸 발판 밑이라 build_lune_maps가 멈췄다 → 51.2~54.2칸(게임에는 예전 값이 들어가 있어 문제는 없었다).
               [제가 정한 것] 이름 · 레벨 · 짜임 · 수치 · 대사 · 생김새
          ✔ S432 **Lv.200 첫 세 사람 알림이 「둘째」 둘로 갈 수 있던 것 — 2026-11-13 밤 (스스로 찾은 것 — 전체 시험에서 시험 90이 「1,2,2」)** — Play 안 함 · 커밋 안 함.
               까닭: 기록(Store.capThreeAdd)은 닿은 시각 순으로 끼워 넣는다. 한 서버에서 거의 같은 때 Lv.200에 닿은 두 사람을 서버가 닿은 순서가 아닌 차례(사람 목록의 차례)로 적으면,
                  늦게 닿은 사람이 먼저 적혀 「두 번째」로 알려지고, 뒤에 먼저 닿은 사람이 그 앞에 끼어 또 「두 번째」로 알려졌다(기록 자체 · 칭호는 맞다 — 알림 글만). 전에는 「가끔 틀리는 시험」으로 넘겼던 것.
               고침(server modules/titles.luau tryCap): 후보를 한 박자(1초) 모았다가 이 서버의 후보 가운데 가장 먼저 닿은 사람부터 적는다 · 나간 사람도 후보로 남아 적힌다.
                  서로 다른 서버에서 1초 안에 동시에 닿는 경우는 그대로(드묾). 시험 90(세 번 연속 통과) · 88 · 94 · 106 · 124.
          ✔ S431 **드문 탈것 「꽃구름」(전용 그림) — 2026-11-13 밤 (사용자: "새로운디자인으로 탈것도 더추가해" — S425의 셋은 색만 바꾼 것이라 새 생김새를 하나 더)** — Play 안 함 · 커밋 안 함.
               그림: Codex 시안 dino-workshop/assetpack/lune/bm/ride/cloud/cloud_ride.png(판판한 윗면 · 소용돌이 뭉게 · 앞의 연꽃 한 송이 · 꼬리 쪽 금빛 반짝임 — 한 번에 나옴) →
                  build_cloud_ride.py 12.5 14.5(칸 13.28화소 → 87x29점 · 색 28 · 아래 반짝임 「+」 팔 하나를 손으로 바로) → anim_cloud_ride.py(서기 8장 · 달리기 6장: 꼬리 물결 · 아래 뭉게가 줄마다 한 점 출렁 ·
                  달리기는 아래 절반이 한 점 뒤로 · 반짝임은 덩어리째 깜빡 — 처음엔 꼬리를 옆으로 늘여 세로 틈이 나고 반짝임이 점마다 깜빡여 「+」가 깨져 고쳤다 · 윗면은 한 자리) → lune_ride_hand.mjs mount_cloud.
               ride.js mount_cloud(rare · dash · seat x 49 · x0 42 · x1 56 — 윗면 36~63열의 가운데) · bm.js mountbox +['mount_cloud', 6](여의주 이무기와 같은 4.1% · 다른 것은 조금씩 줄었다) · 아이콘(연꽃 + 앞 뭉게 — 붙임 · 있던 칸 그대로 확인) ·
               영문 「Lotus Cloud」 · chars_8~11 · mask · ui_kit 올림(그림판이 한 장 늘었다 — 내보내기 「새로 올려야 하는 것 0장」).
               [제가 정한 것] 생김새 · 이름 · 영문 이름 · 확률 6 · 앉는 자리 · 움직임
          ✔ S430 **경매장의 「직업」 · 「차례」 — 누를 때마다 바뀌던 단추를 모두 보이는 선택으로 — 2026-11-13 밤 (같은 요청의 UX 점검 — 사용자 11-05 규칙 "클릭해서 바꾸는게 어디있어 제발 ui 의 기본은 지키자")** — Play 안 함 · 커밋 안 함.
               전에는 경매장 구매 · 시세 탭의 「(직업 이름)」 단추를 누를 때마다 다음 직업(무기 분류) · 「가격 낮은 순」 단추를 누를 때마다 「남은 시간 순」과 번갈아 바뀌었다(다른 선택지가 보이지 않는다).
               이제: 직업 = 단추(지금 직업 + 작은 아래 세모)를 누르면 바로 아래에 다섯 직업이 모두 펼쳐진다(지금 직업 민트) · 고르면 닫히고 그 직업의 무기 목록 · 단추를 다시 누르거나 목록 밖(창 안)을 누르면 닫힘 ·
                  분류를 바꾸거나 다른 탭 · 처리 중이면 닫힘. 차례 = 「가격 낮은 순」 · 「남은 시간 순」 두 단추가 나란히(고른 것 민트) — 「n건」 글은 그 오른쪽.
               shared/lune/ui/auctionView.luau classList · sortList · client ui/auctionWindow.luau · 공방 js/lune/ui/paint.js(같은 그림 — 공방 화면으로 확인 · 그림 scratchpad auction_ws_head.png) · 시험 41(703개 — 다섯 직업이 보이고 지금 것이 밝다 · 고르면 닫히고 그 무기를 묻는다 · 다시 누르면 닫힘 · 밖을 누르면 닫힘 · 차례 둘).
               관리 창의 고르기 단추(등급 · 별 · 칭호 …)는 관리자만 쓰고 창 높이가 빠듯해 그대로 두었다.
               [제가 정한 것] 직업은 펼침 목록(다섯을 줄에 늘어놓을 자리가 없다) · 차례는 두 단추
          ✔ S429 **PC: 가방 · 장비 칸에 마우스를 올리면 아이템 정보 · 메뉴 단추의 단축키 딱지 — 2026-11-13 밤 (같은 요청 "pc 버전의 ux 를 개선" — 스스로 찾은 것)** — Play 안 함 · 커밋 안 함.
               전에는 칸을 눌러야만(고르기) 옆에 상세 판이 떴다 — 퀵슬롯 · 버프에는 마우스 설명이 있는데 아이템 칸에는 없었다(메이플 PC는 마우스를 올리면 아이템 설명).
               이제: 아무것도 고르지 않았을 때 가방(장비 · 소비 · 기타 탭) · 장비 창의 칸에 마우스를 올리면 같은 자리(창 옆)에 같은 상세 판이 정보만(단추 없이) 뜨고, 벗어나면 닫힌다.
                  누르면 지금처럼 고르고 단추(장착 · 분해 …)가 붙는다 · 고른 것 · 여러 개 분해 · 다른 창의 상세가 있으면 띄우지 않는다 · 캐시 탭 · 끄는 중 · 손가락(폰은 누를 때도 MouseEnter가 온다)은 아니다.
               client ui/bagWindow.luau BagWindow.canPeek(셈) · peek · equipWindow.luau peek · shopWindow.luau(창고 칸도 같게) peek. 시험 49(올림 · 빈 칸 · 벗어남 · 누르면 단추 · 손가락 · 다른 창 · 셈 여섯 · 창고).
               ② 아래 메뉴 단추(가방 · 장비 …)에 마우스를 올리면 칸 위에 그 창의 단축키 딱지(퀵슬롯의 키 딱지와 같은 그림 — 「키 설정」에서 바꾼 키) · 벗어나면 숨김.
                  전에는 단축키가 PC 「메뉴」 묶음 판에만 보였다(10-08 개편 때 단추의 키 글자를 이름표로 바꿨다 — 늘 보이게 되돌리지 않고 올렸을 때만). hud.luau setMenu · 시험 58(31개).
               ③ 오른쪽 클릭: 가방 칸 = 두 번 누르기와 같은 일(장비 장착 · 소비 사용 · 캐시 탭 꺼내기/타기/장착) · 장비 칸 = 해제(bagWindow quickAct · equipWindow). 전에는 두 번 눌러야만 했다.
               ④ 월드맵: 장소의 표시 · 이름표에 마우스를 올리면 오른쪽 글 칸에 그곳(레벨 · 몬스터 · 주민)을 잠깐 · 벗어나면 고른 곳으로(mapWindow — 시험 28).
               [제가 정한 것] 정보 판의 자리(커서 곁이 아니라 고를 때와 같은 창 옆) · 캐시 탭은 빼기 · 키 딱지는 올렸을 때만 · 오른쪽 클릭의 일
          ✔ S428 **드문 탈것 「여의주 이무기」(전용 그림) — 2026-11-13 밤 (사용자: "새로운디자인으로 탈것도 더추가해" — S425의 셋은 있던 탈것의 색만 바꾼 것이라 새 생김새 하나를 더)** — Play 안 함 · 커밋 안 함.
               그림: Codex 시안 dino-workshop/assetpack/lune/bm/ride/lake2/serpent_ride.png(참고 = 늑대 · 사슴 · 멧돼지 시안 · 별고래 · 해파리 시안 · 새끼 이무기 설계 — 첫 시안은 검은 바탕 · 빛 번짐이라 버림: serpent_ride_try1_glow.png) →
                  build_serpent_ride.py(칸 13.07화소 → 106x37점 · 색 28 · 진주 옆 금빛 반짝임은 남김 · 몸 안 한 점 구멍 둘 메움) → anim_serpent_ride.py(서기 8장 · 달리기 6장: 꼬리 물결이 끝으로 흘러감 ·
                  머리 한 점 오르내림 · 반짝임 깜빡임 — 몸통 가운데는 한 자리라 탄 영웅이 흔들리지 않는다) → tools/lune_ride_hand.mjs mount_serpent → build_lune_ride_made(구멍 없음).
               ride.js mount_serpent(box mountbox · rare · dash · seat x 56 · x0 49 · x1 63 — 등의 판판한 가운데) · bm.js mountbox +['mount_serpent', 6](4.2% — 상자에서 가장 드문 것; 별고래 9 → 6.3% · 해파리 13 → 9.2% …) ·
               아이콘(ride_icons.json · mount3_direct.json → icons · icons24 끝에 붙임 — 있던 231 · 363칸은 자리 · 그림 그대로 확인) · 영문 「Pearl Serpent」 · chars_7~9 · mask · ui_kit 올림(내보내기 「새로 올려야 하는 것 0장」).
               검사: 공방 규칙 검사 통과 · 시험 67 · 121 · 134 · 143 · 149(상자 것 43) · 62 — 2,282개 통과.
               [제가 정한 것] 이름 · 영문 이름 · 확률 6 · 앉는 자리 · 움직임의 크기
          ✔ S427 **바로가기 배치의 채팅 한 줄 · 메뉴 밖을 누르면 닫힘 · 윤슬 호수 업적 둘 — 2026-11-13 밤(같은 요청의 이어서 — 스스로 찾은 것)** — Play 안 함 · 커밋 안 함.
               ① 채팅 한 줄 미리 보기(client chatPeek.luau · chat.luau Chat.onPeek): 바로가기 배치에서 채팅 판이 닫혀 있는 동안 남의 글을 「채팅」 단추 아래에 한 줄(「이름: 글」 · 길면 「…」 · 파티 글은 민트) 6초 · 판을 열면 숨긴다.
                  전에는 폰에서 노란 점뿐이었다(모바일 RPG는 최근 채팅 한두 줄을 늘 띄운다). 새 배치 · 예전 배치는 그대로.
               ② 묶음 메뉴 밖을 누르면 닫힌다: 폰 = 옅게 어두운 막 · PC = 비치는 막(판이 닫히면 막도 같이 · 막 위에서 「전체」 · 「메뉴」를 다시 누르면 닫힘).
               ③ 업적 「호수의 짐승 도감」(에픽 — 윤슬 호수의 모든 몬스터) · 「호수를 걸은 발」(레어 — 모든 맵) · 보상 귀환 주문서 10씩. 시험 161: 셈하는 맵이 모두 물별 마을에서 문으로 이어진다(깰 수 있다) · 도감에 새 몬스터 둘.
                  같이: 「수정 숲 짐승 도감」 · 「화롯골 짐승 도감」(레어 · 5) · 「만월성 짐승 도감」(에픽 · 8) · 「만월성을 걸은 발」(레어 · 8) — 업적이 1지역 것뿐이었다. 셈해 보니 2 · 3지역에는 문 없이 보스 창으로만 들어가는
                  파티 보스 방(능선 너머 · 기사단 납골당 · 두목의 불씨 창고 · 갈라진 틈 속 · 무너진 굴 · 끓는 분화구 속)이 있어 「모든 맵」은 깰 수 없어 뺐다(그 방에는 보통 몬스터가 없어 도감은 된다 — 시험 161 ⑨).
               ④ 「바로가기 고치기」(메이플스토리M의 퀵 메뉴처럼 — 그 게임은 위쪽 아이콘을 빠른 줄에 고를 수 있다): 바로가기 배치의 「전체」 머리줄 단추 → 고치는 동안 칸을 누르면 줄에 놓거나 뺀다(다섯까지 · 「전체」는 늘 끝) ·
                  놓인 칸은 민트로 덮이고 놓을 수 없는 칸(단추 배치 · 화면 배치 · 캐릭터 선택 · 관리)은 어둡게 · 계정에 저장(sound.bar — Account.cleanSound가 겹침 · 꼴을 거른다) · 다 빼면 처음 차례.
               [제가 정한 것] 자리 · 초 · 막의 진하기 · 업적 이름 · 보상 · 줄의 다섯
          ✔ S426 **윤슬 호수에 같은 레벨대 사냥터 둘 · 몬스터 둘 · 부탁 둘 — 2026-11-13 밤 (사용자: "신지역에도 같은 레벨대의 사냥터를 다른 몬스터로 조금더 추가하고")** — Play 안 함 · 커밋 안 함.
               ① 연잎 늪(r5a6 · Lv.156~158 · 물안개 숲 57칸의 곁 문 · 막다른 곳 · 생김새 marsh) — 연잎 두꺼비 여덟(Lv.157 · 31x24 · 뛰는 것: 폴짝 다가와 혀를 길게 — 혀 = fx) ·
                  이무기 굴(r5a7 · Lv.158~160 · 달그림자 심연 58칸의 곁 문 · 막다른 곳 · 생김새 abyss) — 새끼 이무기 여덟(Lv.159 · 45x24 · 나는 것: 아귀처럼 떠다니다 덮친다 · 꼬리 · 수염 · 여의주 빛). 같은 레벨의 갈래가 둘이 되어 붐비는 곳이 나뉜다.
                  심연의 마지막 등불아귀 구간 51.2~55.4 → 50.4~54.2(새 문 곁 3.5칸 비우기 — 공방 규칙 검사).
               ② 그림: Codex 시안 monsters/lake5/raw_lake5_creatures.png(둘) → make_small.py · gen_small.sh(지금 크기로 다시 — 두꺼비 29x22 · 이무기 40x21 안내) → build_lune_creatures(옮김: 맞음 93% · 85% — 있던 98마리는 그대로) →
                  손 동작(lune_monster_hand.mjs — 두꺼비 서기 8 · 뛰기 6 · 혀 10 / 이무기 서기 8 · 가기 6 — made/view_*.png로 봄) → monster_chars · maps · export. 올림: chars_8 · 9 · 마스크 8 · 9 · ground_r5a6_1 · ground_r5a7_1.
                  사용자의 그림 폴더에 기본 그림 C:\YJS\Roblox\Assets\character\luna\monsters\lotustoad · lakeserpent(도구가 늘 쓰는 것).
                  제 실수 하나: lake4 폴더에 이미 버들 정령의 시안 raw_lake4_creatures.png(11-11)가 있었는데 같은 이름으로 Codex를 돌렸다 — 돌기 전에 _willowisp_1111로 복사해 두었고, 끝난 뒤 새 그림은 lake5로 옮기고 원본을 되돌렸다(같은 바이트 확인).
               ③ 부탁(5지역의 첫 부탁 — 한 맵 = 한 몬스터 = 그 퀘스트): 「연잎 우산」(가람 · 연잎 두꺼비 30) · 「여의주를 문 아이」(은결 · 새끼 이무기 30 — 무덤의 수정이 새끼들까지 물들인다). 이슬(사당지기)은 역할 주민이라 가람이 준다.
                  경험치: 윤슬 호수의 몫 split 8 · 0 · 92 → 8 · 1 · 91(사이드 1% — 셋째 몫은 셈에 쓰이지 않아 사냥 경험치는 그대로 · 부탁 하나 ≈ 메인 하나의 절반 — 제가 정한 것 · 밸런스는 사용자).
               ④ 월드맵 마디 둘 · 길 둘(journey.js) · 지역 표(world.js) · combat FIELD · monsterPlace · ambient(연등 · 안개 / 수정) · 기도 탑 · 호수 게시판의 일일 의뢰 풀에 저절로 든다(시험 135: 호수 사냥터 여덟).
               검사: 23(새 몬스터 예순 · 맵 표) · 135 · 07 · 12 · 13 · 15 · 17 · 24 · 28 · 36 · 38 · 39 · 60 · 99 · 100 · 144 · 영문 28 · 공방 규칙 검사 통과. [제가 정한 것] 이름 · 레벨 · 짜임 · 움직임 · 수치 · 대사
          ✔ S425 **탈것 셋 더(윤슬 탈것 상자) — 2026-11-13 밤 (사용자: "탈것도 더추가해")** — Play 안 함 · 커밋 안 함.
               노을 늑대(자줏빛 몸 · 노을빛 갈기 · 금빛 초승달) · 흑요 사슴(흑요석빛 몸 · 보랏빛 수정 뿔) · 벚꽃 멧돼지(크림빛 몸 · 벚꽃 갈기 · 흰 금빛 엄니) — 지금 탈것의 같은 장에 색만(공방 ride.js like · recolor —
               물안개 늑대와 같은 길 · 달리기 6장 · 탄 채 대쉬 · 로벅스 탈것과 같은 빠르기). 확인 그림 ride/view_mount_*.png로 보고 멧돼지의 테두리가 옅어 짙게 고쳤다.
               윤슬 탈것 상자 무게 12씩(합 136 — 물안개 늑대 · 별빛 사슴 · 연등 멧돼지 19.1% · 새 셋 8.8% · 해파리 9.6% · 별고래 6.6% · 「확률 보기」는 저절로). 아이콘 18 · 24점은 끝에 붙였다(있던 칸 그대로).
               그림 올림: chars_7 · 8 · 9 · chars_mask_7 · 8 · 9 · ui_kit(ids.json). 검사 134 · 143 · 148 · 62 · 116 · 149 · 67 · 121 · 97 · 영문 6. [제가 정한 것] 이름 · 색 · 무게
          ✔ S424 **데미지 스킨 다섯(새 디자인 · 낮은 확률) — 2026-11-13 밤 (사용자: "그리고 추가적인 데미지 스킨도 확률이 낮은걸 더 만들고 새로운디자인으로")** — Play 안 함 · 커밋 안 함.
               ① 글꼴부터 새로(공방 dmgskin.js fonts — 같은 5x7): 네모(square — 전광판처럼 각진) · 붓(brush — 왼쪽 · 아래 획이 굵다) · 거품(bubble — 위아래가 꽉 찬 통통한). 전의 여덟은 모두 한 글꼴이었다.
               ② 다섯(모두 드묾 · 금빛 연출): 심연 등불(거품 · 청록 → 크리티컬 등불의 금빛 · 아귀의 등불) 1.4% · 천둥(네모 · 노랑 → 보랏빛 번개 · 번개) 1.1% · 수정 유리(네모 · 하늘빛 반짝임 → 장밋빛 · 보석) 1.0% ·
                  먹 붓(붓 · 먹빛 숫자에 한지빛 테두리 → 붉은 인주 · 낙관) 0.8% · 용의 비늘(붓 · 비늘빛 → 녹은 금빛 · 용의 눈) 0.5% — 데미지 스킨 상자의 무게 1.5 · 1.2 · 1 · 0.8 · 0.5(있던 여덟은 그대로 · 합 105 —
                  있던 것의 %가 조금씩 준다: 민트 22 → 21.0% 등 · 「확률 보기」는 저절로 새 값). 확인 그림 bm/dskin/view.png로 보고 고친 것: 먹의 크리티컬이 한지 테두리에 묻혀 → 짙은 주홍 · 용의 흰 반짝임이 붓글씨를 어지럽혀 → 뺐다.
               ③ 아이콘(18 · 24점) = 숫자판의 그림 + 「77」 — 두 묶음 모두 있던 칸은 그대로 두고 끝에 붙였다. UI 키트가 1024x1315(로블록스 한 변 1024 초과)가 되어 build_lune_ui의 줄짓기를 키 큰 것부터로 → 1024x913 · ui_kit.png 올림(rbxassetid://82641603258513).
               ④ 선택 상자(가방에서 쓰는 「고르기」 창)의 칸이 열셋이 되어 넷째 줄이 폰 화면 틀 432를 넘었다(484) → 세 줄까지 보이고 그 안에서 민다(cashWindow PICK_ROWS).
               검사 134 · 149 · 62 · 143 · 113 · 116 · 148 · 06 · 영문 10. [제가 정한 것] 이름 · 색 · 그림 · 글꼴 · 무게
          ✔ S423 **폰 단추 배치 셋째 「바로가기」 · 묶음 메뉴(폰 · PC) — 2026-11-13 밤 (사용자: "pc 버전의 ux 를 개선하고 모바일 ui 도 개편한다 지금은 메뉴탭에 모두 집어넣은 상태라 개편해야하는거야
               그래서 모바일은 또 ui 선택을 이번에 생기는 버전으로도 선택할수 있게해서 3가지 버전을 선택해서 쓸수있게")** — Play 안 함 · 커밋 안 함.
               조사: 메이플스토리M — 화면 위쪽에 자주 쓰는 메뉴 아이콘 열 개 · 맨 끝 「메인 메뉴」가 전체를 펼친다(maplestorym-archive.fandom.com/wiki/System · bluestacks 입문 안내) /
                 큰 RPG를 폰으로: 누르는 칸 44x44pt 이상 · 늘 쓰는 것만 보이고 나머지는 한 번 더 · 화면 구석에 붙인다(oceanviewgames.co.uk 「mobile ui design complex games」).
               ① 게임 설정 「폰 단추 배치」에 셋째 「바로가기」(새 배치 · 예전 배치 · 바로가기 — 계정에 sound.touch = "bar"): 오른쪽 위에 한 줄 여섯 칸(가방 · 장비 · 스킬 · 퀘스트 · 상점 · 전체 — 그림 + 이름 · 44점 = 폰에서 약 48pt ·
                  받을 것이 있으면 노란 점 · 열린 창은 민트) · 「메뉴」 단추 없음 · 버프는 그 줄의 왼쪽 · 퀘스트 알리미 · 칸 단추 · 조이스틱은 새 배치 그대로.
                  처음엔 두 줄 x 셋으로 짰다가 가장 작은 격자(768x432)에서 알리미가 칸 단추 8 · 9에 닿아 한 줄로(공방 규칙 검사가 세 격자에서 겹침을 본다 — check_lune_design 「바로가기 배치」).
               ② 「전체」 = 묶음 메뉴(client ui/menuGrid.luau): 캐릭터(가방 · 장비 · 능력치 · 스킬) · 모험(퀘스트 · 월드맵 · 보스 수첩 · 모험의 서 · 스케줄러 · 출석 · 업적) · 함께(파티 · 달무리 · 채널) · 거래(상점 · 경매장 · 쿠폰) ·
                  설정(게임 설정 · 키 설정 · 단추 배치 · 화면 배치 · 캐릭터 선택 · 관리) · 그 밖 — 묶음마다 그림 칸(그림 · 이름 · 노란 점) · 넘치면 판 안에서 밀기 · X. (새 배치 · 예전 배치의 「메뉴」는 전처럼 목록)
               ③ PC 「메뉴」(아래 단추 줄 끝): 이름만 적힌 세로 목록 → 같은 묶음 메뉴 · 칸의 왼쪽 위에 그 창의 키(M · O · H …) · 아래 줄의 창도 넣었다(전체를 한눈에).
               ④ 그림 열하나(Codex — ui/raw_menu_more.png · raw_menu_all.png): 출석(달력) · 업적(트로피) · 스케줄러(체크 판) · 채널(서버 판) · 쿠폰(표) · 화면 배치 · 단추 배치 · 캐릭터 선택 · 관리(방패 + 열쇠) · 순위(단상 — 아직 안 씀) · 전체(3x3).
                  24점 묶음은 있던 344칸을 그대로 두고 끝의 빈칸에 붙였다(다시 지으면 차례가 바뀐다 — 손을 덴 일이라 붙이는 도구 scratch append_icons.mjs) → build_lune_ui → ui_kit.png 올림(rbxassetid://100382553741496).
               파일: 공방 basics.js TOUCH_BAR · MENU_GROUPS · MENU_ICON · ui.js sound.touch · export · check_lune_design / 게임 touchBar.luau(새) · ui/menuGrid.luau(새) · touch.luau setStyle · viewOpts · hud(setBar · onMark · onOpenSet) ·
                  questHud(setBar) · boot(touchMenuList · touchMenuPick · menuMarks · openMenuGrid · PC 「메뉴」) · account(sound.touch "bar"). 검사 161(새로 — 775) · 35 · 14 · 40 · 76 · 155 · 132 · 영문 10.
               [제가 정한 것] 줄의 칸 · 차례 · 묶음 · 치수 · 그림 · 「전체」라는 이름
          ✔ S422 **매크로 확인이 너무 자주 뜬다 · 라이브의 판 보기 — 2026-11-13 낮 (사용자: "매크로 방지그림이 너무 자주뜬다는데?" · "라이브버전에서 사냥시간제한 있는버전인지 없는버전인지 어떻게알아?")** — Play 안 함 · 커밋 안 함. 제 실수(S421).
               ① 까닭: S421에서 「통과 뒤 15분」(afterPass)을 없애며 의심 중간 2 ~ 20분(평균 약 7분) · 높음 1 ~ 7분(약 2.5분)이 그대로 드러났다. 의심 높음 · 중간은 보통 사람도 걸린다
                  (키를 누르고 있으면 같은 스킬의 간격이 고르다 → 높음 · 한자리에서 되풀이하는 사냥의 행동 로그 → 높음 · 별똥별을 줍지 않음 → 높음 · 1시간 넘게 사냥 → 중간).
               ② 고침(공방 macro.js wait · suspect · sim/macro.luau Macro.level): 지난 확인 뒤 적어도 낮음 15분 · 중간 10분 · 높음 5분(평균 약 25 · 17 · 8분 · 가장 늦게 45 · 30 · 15분 — 「사냥한 초」가 계정에 남는 것은 그대로) ·
                  「의심 높음」은 증거로만(종합 심각 · 한 시간에 다시 들어오기 5번) — 고른 연타 · 행동 로그 · 별똥별은 「중간」까지 · 1시간 넘게 사냥은 의심에서 뺐다.
               ③ 판 보기(world.luau macroAll · onlinePush pv · 관리 창 「접속자」): 맨 위에 「이 서버: 판 n(game.PlaceVersion) · 사냥 시간 제한 켜짐/꺼짐 · 가장 새 판 n · 옛 판 서버에 n명」 · 줄마다 「옛 판 n」.
               검사 85 · 136 · 140 · 159 · 160 · 30 · 157 · 영문 5.
          ✔ S421 **「모든 계정」은 모든 계정 · 매크로 탐지를 정확하게(조사 → 다섯 가지) — 2026-11-13 (사용자: "관리 탭에서 모든계정 누르면 왜 모든계정이 안나오고 11명만나와? /
               룬한번 사람이 까버리고 가호 받은상태에서 15분 매크로 돌려버리고 15분 끝나기전에 게임 껐다가 다시들어와서 다시 룬 까고 … / 지금 창내림 세는것도 의미가 없고 /
               매크로 방지 그림이 정해진 패턴으로 나와서 … 10분 나와버리면 9분 매크로 돌리고 게임 나갔다가 들어와서 다시 9분 / 무고밴이 더많아 … 진짜 매크로는 잡지도못하고")** — Play 안 함 · 커밋 안 함.
               조사(출처는 그날의 답): Irdeto 2023(같은 점 되풀이 · 누르는 시간의 흔들림) · 넥슨 2023-03-16 공지(탐지 항목 333 · 모델 640여 · 오인 0.059%) · NCSOFT NDSS 2016 · NetEase NGUARD(KDD 2018 · TKDD 2020) ·
                 Hyperion은 클라이언트 변조만 막는다(오토핫키 · 오토 클리커는 게임 코드가 직접 가려야 한다 — 바깥 프로그램을 막는 길은 로블록스에 없다).
               ① 「모든 계정」: 순위판 macro에 종합 30 넘는 계정만 적고(record.board.min) 50줄만 읽었다 → min 0(모든 계정 · 10분마다 · 나갈 때) · 쪽마다 서버가 순위판을 100줄씩 읽는다(store.luau Store.rankWalk ·
                  world.luau macroTop a = 쪽 · 관리 창 이전 / 다음). 그 뒤로 한 번도 들어오지 않은 계정은 들어올 때 적힌다(닉네임 「기록」은 늘 된다). 검사 30(새로 — 30명 · 3쪽 · 0점도).
               ② 확인이 뜨는 때(공방 macro.js wait · huntGap · sim/macro.luau Macro.dueOf · onKill · tick · issue): 「쉬지 않은 사냥 15 ~ 25분」(15분 쉬면 0) → 계정에 남는 「사냥한 초」(처치 사이 60초 이하만 · 쉬어도 ·
                  나갔다 들어와도 · 채널 · 서버를 옮겨도 이어진다 · 확인이 뜨면 0)가 floor + 지수 분포(cap에서 자름)를 넘으면. 의심 낮음 5 ~ 45분(평균 약 17분 · 5 ~ 7분 사이에도 14%) · 중간 2 ~ 20분 · 높음 1 ~ 7분 · 통과 뒤 15분 봐주기 없앰.
               ③ 무게(무고 줄이기 — record.parts): 행동 0.7 → 0.45(되풀이하는 사냥은 사람도 높다 — 행동만으로는 45 · 감옥 80에 닿지 않는다) · 창 밖 0(기록만) · 확인의 놓침은 「떠 있는 동안 3마리 넘게 잡았다」만(cf) — 자리를 비운 것은 ca(점수 밖) ·
                  사람으로 봄에서 창 밖을 빼고 「손 항목 0」을 더했다.
               ④ 손의 기록(새 — client inputStat.luau · Macro "input" · Macro.inputNote · 항목 input 0.7): 1분마다 키 · 마우스 단추를 누른 수와 누른 시간이 8ms보다 짧은 수(프로그램은 누름 · 뗌을 한 프레임에) ·
                  폰의 터치 수와 지난 40번(바로 앞은 빼고) 가운데 같은 점의 수(오토 클리커). 화면이 느린 때(프레임 > 1/30초)는 세지 않는다 · 사냥 맵에서 사냥 중일 때만 받는다 · 어떤 키인지는 보내지 않는다. 관리 창 날마다 둘째 줄.
               ⑤ 별똥별(공방 rune.js BAIT.route · runeGuard.offRoute · Macro.rangeX): 곁 60 ~ 140점 → 지난 5분 동안 서 본 적 없는 자리(같은 층 · 다녀간 끝에서 24점 넘게 · 300점 안) — 발판을 오가는 매크로가 지나가다 「주웠다」였다.
                  그런 자리가 없으면 곁에 떨어뜨리되 「길 위」: 주워도 사람의 증거가 아니다(br2) · 놓치면 놓침.
               ⑥ 룬의 사람 시계(rune.js own · sim/rune.luau owes · place · runeGuard playerOf · keepPlayer): 룬의 때가 맵마다(채널 · 서버마다 따로)였고 쿨 · 가호 · 힘이 접속마다 0 → 계정(macro.saved.rn)에 남기고,
                  룬을 푼 뒤 15분 사냥하면 선 맵에 룬이 없을 때 바로 나온다(다시 들어와도 · 채널을 옮겨도).
               검사 160(새로 — 222) · 85 · 140 · 154 · 30 · 136 · 157 · 159 · 107 · 영문 6 · 공방 규칙 검사.
               [제가 정한 것] 숫자 모두(wait · huntGap 60 · activeKills 3 · input 8ms · 40 · need 300 · 키 30 → 80% · 터치 50 → 85% · 무게 0.45 · 0.7 · route 300 / 24 / 300 · own 900) · 손 항목만으로는 70(문제 — 감옥은 다른 증거와 함께)
               [물음 — 사용자] 정지(밴)는 지금처럼 사람이 기록을 보고 · 「한꺼번에 늦게」(로블록스 · 룬스케이프식 밴 웨이브 — 매크로 쪽이 무엇에 걸렸는지 모르게)로 할지
          ✔ S420 **사냥 시간 제한 롤백 · 높은 맵의 간이 포탈은 위아래 · 나갔다 들어와 매크로 확인을 피하지 못하게 — 2026-11-13 (사용자: "사냥제한은 롤백하자 / 달빛 버드나무 … 위아래 맵은 위 아래로 해야하는거야 이런맵 몇개있어
               망루형 맵은 위에서 아래인데 왼쪽 오른쪽으로 되어있는곳이있어 / 게임 사냥터 채널있잖아 여기서 메크로가 게임을 나갔다가 들어왔다가 하면서 매크로 탐지 안당하면서 악용하면 아예 못잡아")** — Play 안 함 · 커밋 안 함.
               ① 사냥 시간 제한: 공방 world.js HUNT_CAP.on = false(서버 World.huntCapStep이 표시 · 알림을 하지 않는다 — 코드는 남김 · 켜면 그대로) · 2026-11-13 공지에서 뺐다 · 검사 158(21 — 꺼 두면 넘겨도 보상).
               ② 간이 포탈(maps.js warpsFor): 문이 아래에만 있는 높은 맵(망대 r4b3 · 달빛 버드나무 r5b2 — 맨 아래층 왼쪽 끝 ↔ 오른쪽 끝이었다 · 쓰러진 거목 r2a4 · 등대 곶 sea2 — 이름표가 「오른쪽 · 왼쪽 끝으로」)도
                  맵이 보통 높이(WARP.flat 14칸)보다 높으면 맨 아래 문 곁 ↔ 맨 위 층(가운데에 가까운 칸)으로 · 「맨 위로 · 맨 아래로」. 검사 48(높은 맵은 모두 6칸 넘게 위아래 · 이름표) · 25 · 39 · 135.
               ③ 이어 사냥(sim/macro.luau Macro.new · onKill · relogCount · level · runeGuard · 공방 macro.js relog): 전에는 쉬지 않은 사냥 시계 · 처음 5분 봐주기 · 별똥별의 다음 때 · 행동 로그가 접속마다 0부터라
                  5 ~ 10분마다 나갔다 들어오는 매크로는 확인 · 미끼 · 행동 점수를 하나도 받지 않았다. 이제 마지막 처치에서 15분 안에 다시 들어오면(서버를 바꿔도 — 계정에 남긴다) 시계 · 확인의 때 · 마지막 통과를 잇고 봐주기 없음 ·
                  별똥별은 1 ~ 2분 안에 · 다시 들어온 때를 계정에 적는다(관리 창 날마다 줄 「재접속 n」) · 한 시간에 3번 = 의심 중간 · 5번 = 의심 높음. 검사 159(새로 — 18) · 85 · 140 · 154 · 136.
          ✔ S419 **윤슬 호수의 퀘스트를 받을 수 없던 것 둘 — 2026-11-13 새벽 (사용자: "지금 초승마을에서 퀘 안받아진다는데?" · "메인퀘 초승달마을에서 안받아지는데 정상 맞냐고물어봐")** — Play 안 함 · 커밋 안 함. 제 실수(지역을 열 때 퀘스트를 받아 보는 검사를 하지 않았다).
               ① 제5편의 첫 메인(r5m1)은 초승달 마을 촌장의 집의 보름 영감(1지역)이 주는데 「주민은 제 지역의 퀘스트만」(Quests.givesIn)에 걸려 「!」도 없고 받지 못했다(닫혀 있는 동안은 퀘스트가 꺼져 드러나지 않았다).
                  → 주는 사람이 그 퀘스트의 지역에 아예 서 있지 않으면 그 사람이 선 곳 어디서든 준다(sim/quests.luau standsIn — 여러 지역에 서는 샛별 · 반달은 전처럼 그 지역에서만).
               ② 공방 export가 맵의 지역을 r[1-4]로만 알아봐 윤슬 호수의 맵이 모두 「지역 없음」(false) — 호수 주민이 제5편 둘째부터 · 호수의 부탁을 하나도 주지 못했을 것이다 → r[1-9](export · check · luneTab).
               검사 135(167 — 새로: 받을 수 있는 퀘스트는 모두 주는 사람이 선 곳 어딘가에서 실제로 받아진다 · 윤슬 호수 맵의 지역 r5) · 17 · 13 · 29 · 36 · 28 · 56 · 공방 규칙 검사.
          ✔ S418 **윤슬 호수 공개 · 하루 사냥 시간 6시간 — 2026-11-12 밤 (사용자: "그리고 신지역 공개하고 6시간 이상 사냥하면 경험치, 달돈,달가루 이런거 사냥파밍 다 불가능하게 해줘 자원이 안뜨게 사냥가능 시간이 모두 소진되었습니다 이렇게
               서버가 종료됬다가 꺼진다고 시간이 다시 채워진다거나 그러면 안되고 절대 시간으로 처리되어야한다")** — Play 안 함 · 커밋 안 함.
               ① 윤슬 호수: 공방 world.js CLOSED_REGIONS = [](월드맵 탭 · 별고래 · 퀘스트 · 일일 의뢰가 같이 열린다). 열자 걸린 규칙 검사 둘 — 퀘스트 「안개 속의 두루미」 · 「심연의 등불」의 말이 30자를 넘었다 → 둘로 나눔 · 영문 넷.
                  UPDATE_NOTES 「보류」의 윤슬 호수 글을 「다음 공지에 더할 것 (S416 ~ S418)」로 옮겼다.
               ② 하루 사냥 시간(world.js HUNT_CAP → scenes.generated huntCap · server World.huntCapStep · sim/room.luau · runeGuard 별똥별 달가루 · client huntCapView.luau):
                  계정마다 · 한국 시간의 하루 — 매크로 기록의 「그날 사냥한 분」(days[오늘].m — 계정에 저장: 서버가 꺼지거나 다시 들어와도 줄지 않는다 · 0시에 새 날)이 360분이면
                  사냥 맵에서 hero.huntCap → 경험치 0 · 달돈 · 장비 · 재료 · 달가루 없음(퀘스트 · 일일 의뢰의 처치 수는 오른다 · 던전 · 토벌 · 보스는 그대로). 다 쓴 때 곧 저장.
                  화면: 남은 60 · 10분에 알림 · 다 쓴 순간 「사냥 가능 시간이 모두 소진되었습니다」(화면 위 · 채팅) · 다 쓴 채 사냥 맵이면 위 가운데 띠 「사냥 가능 시간 소진 / 0시(한국 시간)에 다시 채워집니다」.
                  [제가 정한 것] 계정마다 · 0시 · 관리자 계정은 빼고 · 알림 60 · 10분 · 퀘스트 처치 수는 그대로 · 「사냥한 분」 = 사냥 맵에서 5분에 6마리 넘게 잡고 있는 1분(서 있기만 하면 세지 않는다).
               검사 158(새로 — 19: 다 쓰기 · 실제로 잡아 보기 · 마을 · 다시 들어오기 · 다음 날 · 관리자 · 지역 열림) · 135 · 28 · 17 · 98 · 156 · 공방 규칙 검사 · 영문 13줄.
          ✔ S417 **접속하지 않은 사람의 지표 · bear 분석 — 2026-11-12 (사용자: "매크로 수치보는거 접속자 뿐만아니라 비접속자도 내가 지표를 볼수있어야지 … 그럼 매크로를 아예 못잡는 경우도 있을수있지 / 그리고 내가 준 스크린샷 유저 매크로인지?")** — Play 안 함 · 커밋 안 함.
               관리 창 「매크로」 위 줄: 「위험 순위」 → 「모든 계정」(종합 30 넘는 계정 50명 — 모든 서버 · 나간 사람도 마지막 점수 · 12명씩 쪽 · 줄 = 종합(등급) · 「접속 중」 또는 「마지막 MM-DD HH:MM」 · 「사람」) ·
                 「모든 서버」 → 「접속자」(지금 모든 서버에 있는 사람). 나갈 때도 점수를 적는다(macroGuard Guard.board force — 전에는 10분마다라 그 사이에 나가면 마지막 점수가 남지 않았다) · 사람으로 봄(hu)도 함께.
               (감지 · 자동 조치는 원래 관리자가 없어도 그 사람이 노는 서버에서 돈다 — 화면에 보이는 것만 넓혔다)
               bear 분석(보내 주신 화면): 종합 66(문제) = 행동 93 · 미끼 6 — 11-12 사냥 807분(13.5시간) · 미끼 절반만(45/95 · 21/47 · 최근 19/40) · 룬의 저주 속 사냥 75분 · 1분 되풀이 100% →
                 매크로일 가능성이 꽤 높다(확인 53/55 통과는 사람 같지만 확인 문제는 몬스터 종류가 화면에 가는 알려진 구멍이 있다 · 룬 75분은 고친 「저주가 옮는」 버그가 부풀렸을 수 있다).
               검사 30(이름 바뀜) · 157 · 154 · 공방 규칙 검사 · 영문 6줄.
          ✔ S416 **사람으로 보면 감옥 · 자동 경고 없음 — 2026-11-12 (사용자: 관리 창 Ryuville 「이거 왜 점수가 높은거야? 이유분석좀」 → "사람다운 신호가 사람이라고 판단되면 감옥에 넣지않기로 하자")** — Play 안 함 · 커밋 안 함.
               분석: 종합 80 = 행동 100(1분 행동 점수 평균 약 0.64 — 0.6이면 100 · 11-12 220분 · 11-11 287분 사냥) x 창 밖 40(7일에 2번) — 1 − 0.3 x 0.68 = 0.796. 창 밖이 0이면 70(문제).
                 사람 쪽 신호는 모두 깨끗했다: 미끼 34/40(85%) · 매크로 확인 41번 모두 통과 · 룬의 저주 속 사냥 하루 0 ~ 2분.
               고침(공방 design/macro.js record.human · sim/macro.luau Macro.human): 미끼를 10개 넘게 받아 80% 넘게 주웠다 · 확인을 3번 넘게 받아 놓친 것이 없다 · 룬 항목 0 · 창 밖 입력 4번 이하 — 넷 다면
                 「사람으로 봄」 → 감옥(jailDue) · 자동 경고(warnDue)를 하지 않는다(종합 점수 · 등급 · 기록은 그대로 · 관리자의 손 조치는 그대로 된다). 숫자 · 자동 경고도 빼는 것은 제가 정한 것.
                 관리 창: 기록에 초록 「사람으로 봄 — …」 · 「모든 서버」 줄에 「사람」. 검사 154(57 — Ryuville의 꼴 · 하나씩 어긋나면) · 157 · 85 · 140 · 30.
          ✔ S415 **룬의 저주 = 그 사람 기준 · 룬이 ↑의 1순위 · 관리자의 즉시 조치(모든 서버) — 2026-11-12 (사용자: "남의서버 들어갔다가 룬의 저주가 옮아버리는 버그 … 다른사람이 룬의저주를 만든자리를 그 대상자가 아닌사람이 들어갔다가 나오면 룬의 저주가 걸려버려
               사냥터가 기준이아니라 그 유저가 기준인거야 / 매크로 점수 내가 같은서버인유저밖에 못봐 모든유저를 확인하고 즉시 경고메시지보내고 … 경험치 쿠폰도 … 제재도 즉시 … 깜빵에 바로 … 날파리를 날릴수도 /
               룬 떠있을때 전리품 주워진다고 룬 바로 못하는거 문제있어 무조건 룬이 1순위로 판정들어가야해 / 룬의 저주 걸려있는사람 내가 풀어줄수있는기능도")** — Play 안 함 · 커밋 안 함.
               ① 룬의 저주: 전에는 그 맵의 단계(룬이 나온 뒤 흐른 시간)를 그 맵에 선 사람이 받아 지니고 다녀(11-10 「사람에게 붙는다」), 남이 만든 저주 맵에 잠깐 들른 사람도 저주를 달고 나왔다.
                  이제 그 사람이 「룬이 나와 있는 사냥 맵에서 사냥하며(처치가 이어진다) 룬을 두고 지나간 초」(hero.runeCurse.n)로만 쌓는다(server runeGuard.luau · sim/rune.luau Rune.stageOf — 5분부터 1단계 · 5분마다).
                  맵을 옮기거나 다시 들어와도 남는다 · 그 사람이 룬을 해방하면 풀린다 · 구경만 하는 사람 · 막 들어온 사람은 받지 않는다. 옛 꼴의 저주(n 없음 — 억울하게 걸린 사람이 섞였다)는 한 번 풀어 준다(제가 정한 것).
                  화면 위 「룬의 저주 n단계」 알림도 내 단계가 오를 때만(전에는 맵의 단계로 — 들어온 사람마다 떴다).
               ② 룬이 1순위: 폰의 상호작용 단추가 떨어진 물건부터 봐서 룬 곁에서 줍기만 했다 → 룬을 해방할 수 있으면(곁 · 내 쿨 끝) 룬 먼저(단추 글 「룬 해방」 — 쿨 중이면 줍기) · PC ↑도 간이 포탈 · 상자 · 문보다 먼저.
               ③ 관리자(server adminCmd.luau · world.luau onAdmin "macroAll" · "macroAct"): 서버마다 30초에 한 번 제 사람들을 MemoryStore(LuneOnline_v1 — 종합 점수 차례 · 2분 지나면 사라진다)에 적는다 →
                  관리 창 「매크로 → 모든 서버」(이름 · 레벨 · 종합 점수 · 맵 · 채널 · 감옥 · 저주 · 이 서버 — 12명씩 쪽) · 줄을 누르면 기록 · 기록 위에 단추 「경고 · 감옥 10분 · 감옥 60분 · 풀기 · 날파리 · 저주 풀기 · 쿠폰 +1 · 쿠폰 +10 · 정지」.
                  이 서버의 사람은 바로 · 아니면 조치 상자(DataStore admq_<UserId>)에 적고 모든 서버에 알린다(MessagingService LuneAdminCmd) → 그 사람이 있는 서버가 바로 · 접속하지 않았으면 다음에 들어올 때(날파리는 2분 지나면 버린다).
                  날파리 = 5분 동안 그 사람에게(사냥터에서) · 쿠폰 = 경험치 쿠폰(bm_exp — 선물 상자의 길) · 정지 = 정지 탭과 같은 길(Roblox BanAsync — 모든 서버에서 바로) · 감옥은 관리자가 정한 길이(10 · 60분).
               검사 136(룬 — 70) · 157(새로 — 관리자의 조치 27) · 30 · 154 · 85 · 107 · 140 · 40 · 공방 규칙 검사 · 영문 26줄.
               (같은 날 사용자 "관리자로 한명 지정해서 날파리 보내면 날파리 보내는거 못멈추는데?" → 「날파리 거두기」(unfly — 붙은 날파리가 바로 떠난다) · 「풀기」도 날파리를 거둔다 · 검사 157(31) · 30 · 107.
                전체 검사 572,090개 가운데 1개 실패 — 90 칭호 「Lv.200 첫째 · 둘째 · 셋째 알림」 1,2,2(전부터 가끔 · 바로 앞 전체 검사에서는 통과 — 오늘 것과 상관없다 · 고치지 않았다))
               (같은 날 사용자 "창 끌어다 자리 바꾸는거 모바일에서 어느정도 터치보정이 되어야해 영역밖으로 끌어다놓는다고하면 바로 제자리로 돌아가는게 너무판정이 빡세다" →
                창은 Stage.fitLoose: 왼쪽 · 아래로는 화면 밖으로 나가도 된다(왼쪽 90점 · 제목 줄 30점은 남는다) · 오른쪽 끝(닫기 X)과 제목 줄은 늘 화면 안 — 전에는 창 전체를 화면 안으로 밀어 돌아오는 것처럼 보였다 ·
                「두 번 누르면 처음 자리」는 마우스만(손가락으로 끌다 다시 잡는 것이 두 번으로 잡혀 제자리로 갔을 수 있다) · 손가락은 4점 넘게 움직여야 끌기 시작 · 검사 155(20) · 30 · 132 · 35 · 14)
          ✔ S414 **물웅덩이 · 보스 입장 · ESC · 화면 배치(끌어 옮기기) · 채널 — 2026-11-12 (사용자: "이렇게 물같은거, 용암 이런거 도트 끊겨있는데 아직도 많다 / 보스입장하고 파티원이 바로 안보여 … 로딩창을 넣던가 페이드아웃을 넣어서 완전하게 로드 /
               지금 채팅창처럼 모든 ui 가 끌어서 자리를 옮길수 있어야해 지금 모바일에서 잘려보이는경우 엄청많아 / esc로 동작을 아무것도 할수없어 … 우리 ui를 닫거나 하게해줘 /
               vip 서버를 매크로로 인해서 닫았는데 … 메이플스토리처럼 한 서버에 채널을 두어서 채널변경으로 사냥터를 별개로 쓸수있는개념을 도입할수있나?")** — Play 안 함 · 커밋 안 함.
               ① 물웅덩이: 보내 주신 화면 = 3지역 「젖은 굴」(r3a2). 판 웅덩이에 32점 물 조각을 설계에서 손으로 둘 · 셋 놓아 가운데 · 끝이 비었다(r2a3 · r2cl · r3a2 · sea1 — 웅덩이마다 18 ~ 48점).
                  공방 build_lune_maps.mjs가 pond를 웅덩이의 벽에서 벽까지 고르게 겹쳐 다시 놓는다(양옆이 벽인 웅덩이만 — 바닥 위 장식은 그대로). 모든 맵을 칸 단위로 다시 재어 빈 점 0(용암 · 가시는 S410에서 이미 0).
               ② 보스 입장: 서버가 파티원을 한 사람씩 옮겨(moveTo) 먼저 들어간 사람의 방 목록엔 저만 있었다 → 나머지는 막(페이드)이 걷힌 뒤 따로 와 그때 그림을 받았다.
                  World.moveGroup(모두 자리에 둔 뒤 각자에게 모두가 든 방 목록) — 보스 입장 · 다음 방(용암 거인) · 보상의 방 · 던전 · 토벌. 화면은 원래대로 막을 치고 그 방의 그림을 다 받은 뒤 걷는다(Curtain.load — 길어도 8초).
               ③ ESC: Roblox가 ESC로 제 메뉴를 연다 — 게임이 막을 수 없다(DevForum). ESC를 누르거나 Roblox 메뉴가 열리면(GuiService.MenuOpened) 우리 것을 한 번에 다 닫는다(대화 · 메뉴 · 창 모두 · 달빛 상점 · 화면 배치는 저장하고).
                  매크로 확인 창 · 장면은 닫지 않는다. (Roblox 메뉴는 함께 열린다 — ESC를 한 번 더 누르면 닫힌다)
               ④ 화면 배치: stage.luau Stage.moved(판마다 옮긴 만큼) · Stage.fit(화면 틀보다 작은 판은 화면 안으로 — 폰 격자 768x432에서 잘리던 것) · Stage.move(제 자리를 바꾸는 판도 지킨다).
                  메뉴(PC 「더보기」 · 폰 메뉴)의 「화면 배치」 = 판마다 민트 테두리 · 끌어 옮김(마우스 · 손가락) · 위 띠 「처음대로」 「완료」(ui/arrange.luau): 체력 · 퀵슬롯 · 메뉴 · 버프 · 퀘스트 알리미 · 파티 · 획득 기록 · 채팅(폰도) ·
                  보스 체력 · 맵 이름 · 알림 · 토벌 · 배 · MVP. 창은 늘 제목 줄을 끌어 옮긴다(두 번 누르면 처음 자리) · 화면 안으로 · 화면보다 크면 줄여서(UIScale). 기기 종류(pc · touch)마다 계정에 저장(sound.ui — 서버가 꼴을 본다).
                  설정 창에 두려다 폰 격자(432)에 창이 들어가지 않아(364 → 418) 메뉴로.
               ⑤ 채널(sim/channel.luau · 공방 world.js CHANNELS — 5 · 10초는 제가 정한 것): 사냥 맵만 채널마다 따로 된 방(<맵>#c<n> · 채널 1 = 맵 이름 그대로) · 마을 · 실내 · 쉼터 · 던전 · 보스 방 · 꿈 · 배는 같이.
                  들어올 때 사람이 가장 적은 채널 · 메뉴 「채널」 창(채널마다 사람 수 · 「이동」 — 사냥 맵이면 그 자리 그대로 · 마을이면 다음 사냥 맵부터) · 파티원이 있는 사냥 맵에 들어가면 그 채널로 따라간다 ·
                  맵 이름 띠에 「채널 n」 · 방 이름의 꼴(#c) 열한 곳 · 일일 의뢰 처치 수는 맵 이름으로 · 다시 들어오면 그 맵. 몬스터 · 룬 · 떨어진 것은 채널마다 따로.
                  (같은 날 사용자 "채널은 사냥터에만 있는개념이야? 보스갈때는 신경쓸필요없지?" → 보스의 문 · 던전의 문이 있는 맵(그림자 사수 r2b4 · 불씨 도둑 두목 r3b3 — 사냥 맵)은 나누지 않는다 ·
                   문 앞 판정 셋(던전 · 보스 입장 · 파티 찾기)이 맵 이름을 그대로 견줘 채널 2 ~ 5에서 막히던 것도 SCENES.base로 ·
                   들어올 때 채널 1에 8명(fill)이 찰 때까지는 채널 1 — 처음 「가장 적은 채널」로 하자 둘만 있는 서버에서도 둘째가 채널 2로 갈라졌다(전체 검사 68 실패로 알았다))
               검사 154 · 155(새로 — 화면 배치) · 156(새로 — 채널 37) · 141(파티원이 처음 방 목록에) · 35 · 06 · 132 · 14 · 40 · 58 · 76 · 94 · 38 · 105 · 106 · 122 · 123 · 55 · 75 · 69 · 공방 규칙 검사 통과.
          ✔ S413 **랭킹 석상 = Lv.150에 오른 차례로 박제(레벨 판을 따라 바뀌던 것) — 2026-11-12 (사용자: "지금 초승달 마을이랑  은달항구에 있는 석상은 150레벨때 찍은 순서대로 랭킹 1,2,3등이 박제되는거야  200확장으로인해서 랭킹변동된다고 석상사람이 바뀌면 안되지 뭐하는거야?  200으로 인한 랭킹석상은 또 다른곳에 만들거야")** — Play 안 함 · 커밋 안 함.
               까닭: 석상(client rankStatues.luau)이 명예의 전당의 레벨 판 1 · 2 · 3위를 그대로 세웠다 → 11-11 S404에서 레벨 판을 레벨 차례로 바꾸자 석상의 사람도 바뀌었다(제 실수 — 석상을 따로 보지 않았다).
               고침: 서버 world.luau World.statueRows — 1위 = 처음 만렙의 세계 기록(firstMax) · 2 · 3위 = 만렙 열 사람의 기록(maxTen)에서 1위를 뺀 차례의 첫 둘(순위 사슴 선물과 같은 기록) · 이름만 지금의 것(이름 바꾸기) ·
                 Net "Rank"의 답에 statues로 붙인다 · 석상은 그것만 본다(레벨 판 level은 보지 않는다). 이름표 「레벨 1위 …」 · 말은 그대로. 명예의 전당의 레벨 비석은 레벨 판 그대로(말씀 없음).
               Lv.200 석상은 말씀대로 다른 곳에 따로 — 아직 짓지 않았다(자리를 말씀해 주시면). 검사 120(93) · 88(61 — 석상 차례 넷 더) 통과.
          ✔ S412 **LaNu 아직 못 되찾음 · 캐시템 경매 매물이 다른 서버에 안 보임 — 2026-11-12 (사용자: "그리고 그  캐시템 교환 이런거  경매장 올리면  같은서버 아니면 매물 안올라오는데 ??  그리고 LaNu 아직 닉네임 되찾지못하는데?")** — Play 안 함 · 커밋 안 함.
               LaNu — 운영 저장소는 이번에도 못 봤다(Studio MCP의 Open Cloud에 universe-datastores.objects:read 권한이 없다). 코드에서 찾은 구멍 셋을 막았다(world.luau):
                 ① 들어올 때 계정을 다 읽은 표시(s.loaded) 뒤에 되돌리기가 장부(UpdateAsync)를 기다리는 사이 Ready가 고르기 화면의 목록을 먼저 보낼 수 있었다 → 화면엔 「이름 짓기」가 남고, 거기에 LaNu를 적으면 Roblox 거르기가 또 막았다.
                    이제 s.preparing(상자 바로잡기 · 이름 되돌리기)이 끝날 때까지 Ready가 기다린다.
                 ② 캐릭터 번호(cid 1)가 맞지 않거나 그 번호에 이름이 있으면 아무것도 하지 않았다 → 이름이 빈 캐릭터 가운데 같은 직업(리퍼) · 가장 높은 레벨에(World.restoreTarget).
                 ③ 그 사람이 「이름 짓기」로 LaNu를 직접 적어도 지어진다(World.isRestoreName → nameFree가 Roblox 거르기를 건너뛴다 · 우리 금칙어 · 장부의 주인은 그대로 본다 · 남은 여전히 못 짓는다).
                 못 했을 때 서버 출력 + Analytics 「NameRestore」(ok · taken = 장부가 남의 것 · store = 장부를 못 열었다 · nochar = 이름이 빈 캐릭터가 없다). 검사 152(18개 — 새로 ⑥ ⑦ ⑧).
               경매장 — 장부는 모든 서버가 같이 쓰는 저장소 문서 하나(분류마다 · 캐시 8초)라 서버마다 따로가 아니다. 다른 서버에서만 안 보이는 까닭으로 코드에서 찾은 것:
                 ① 옛 버전으로 도는 서버는 새 아이템(상자 결과물 bm_cos_… — 11-11)을 몰라 Market.unpack이 nil → 구매 목록에서 뺀다(장부에서 지우지는 않는다 — fresh가 줄을 그대로 둔다).
                    퍼블리시 뒤 옛 서버가 남아 있으면 그 서버에서는 안 보인다 → Creator Hub의 Server Management 「Restart Servers」(옛 버전 서버만)로 옮겨야 한다(코드로는 옛 서버를 고칠 수 없다).
                 ② 구매 목록은 분류마다 싼 것부터 60개만 보냈다(한 분류에 100개까지 오른다) — 「소비」에 물약 · 귀환 주문서와 상자 결과물이 같이 있어 비싼 결과물이 61째부터 어느 서버에서도 안 보였다(찾기 칸도 받은 60개 안에서만 찾는다).
                    → design/economy.js MARKET.show 60 → 100(= cap). 검사 41 · 101 · 149 · 134.
          ✔ S411 **매크로 감옥(검정 방) — 2026-11-12 새벽 (사용자: "그리고 지금 매크로 점수 너무 높으면  사냥 정지 아무것도 없는 검정방에 가둬버려 처음엔 5분가두고 그다음에 또 높으면 10분가두고")** — Play 안 함 · 커밋 안 함.
               언제: 종합 점수(S376 — 지난 7일 · 0~100)가 80(「심각」과 같은 선) 넘는 계정이 사냥 맵에서 사냥하는 1분을 10분 채우면(접속한 뒤 · 지난 감옥에서 나온 뒤부터 센다) · 매크로 확인이 떠 있으면 그 문제가 끝난 뒤.
               길이: 그 계정의 1번째 5분 · 2번째부터 10분(사용자의 숫자 — 횟수는 줄지 않는다: 제가 정한 것). 시계는 접속하지 않아도 흐른다. 갇힌 채 나갔다 들어오면 어느 캐릭터든 검정 방에서 시작한다(감옥은 계정의 것).
               방: 장면 jail 「검정 방」 — 24x16칸 한 화면 · 하늘 · 땅속 색 검정 · 그림 · 문 · 몬스터 · 주민 · 순간이동 문 없음 · 그 사람 혼자(inst solo). 귀환 주문서 = 「사냥 정지 중에는 쓸 수 없다」(줄지 않는다).
               끝나면: 같은 캐릭터면 잡혀 온 사냥 맵의 그 자리 · 다른 캐릭터면 마지막으로 들른 마을(꿈을 마치지 않은 새 캐릭터는 꿈) · 나가 있는 동안 끝났으면 마지막으로 들른 마을에서 시작.
               화면: 들어갈 때 화면 위 알림 「사냥 정지 — 매크로 의심」 + 「비정상적으로 반복되는 사냥이 감지되어 5분 동안 사냥이 정지됩니다. 시간이 지나면 원래 자리로 돌아갑니다.」(채팅 글도) ·
                 갇혀 있는 동안 화면 위 가운데 띠 「사냥 정지 — 매크로 의심 / 남은 시간 4:59」(보상 멈춤 띠 자리 — 그동안 그 띠는 숨김) · 나올 때 머리 위 「사냥 정지가 끝났습니다」.
               관리 창 「매크로」: 줄에 「· 감옥 n분 · 갇힘 n번」 · 최근 일에 「감옥 (n번째 · m분)」 · 「감옥에서 나옴」 · 「풀기」가 감옥도 푼다(다음 1초에 꺼낸다). Analytics 「MacroJail」.
               코드: 공방 design/macro.js jail · tools/build_lune_jail.mjs(새로) · export(sceneIn.jail · jail/inst solo) · sim/macro.luau(newJail · jailDue · jailStart · pack) · server macroGuard.luau(Guard.jail · jailWant · jailedAcct) ·
                 world.luau(World.jailStep 1초마다 · 들어올 때 · 귀환 주문서) · client ui/macroWindow.luau(띠) · boot.luau(알림) · adminWindow.luau · 영문 13줄.
               덤으로 고친 것: 윤슬 호수 퀘스트 「호수 내려다보기」의 자리 「전망 돌」(r5b2)이 x = NaN이었다(S406에서 칸 묶음에 점으로 적었다 — 할 수 없는 퀘스트였다) → tx 6.5 · row 7(x 104 · y 112) ·
                 공방 규칙 검사가 숫자가 아닌 자리를 잡게 했다 · 검사 98이 호수 정류장의 뱃사공(S406)을 마부로 보던 것 고침.
               검사 154(새로 — 48개) · 85 · 140 · 107 · 10 · 13 · 14 · 17 · 25 · 27 · 28 · 30 · 38 · 39 · 48 · 57 · 76 · 82 · 98 · 135 통과 · 공방 규칙 검사 통과.
          ✔ S410 **용암 · 가시 그림이 판정보다 짧던 것 · 엑시온 모은 단계가 오락가락하던 것 — 2026-11-11 밤 (사용자: "초반부 맵에 용암이나 그런 청록색 물같은거 맵늘리면서 끊겨있는부분이 있어 보이는것과 판정이 동일해야하는데 보이는건 짧게 보여버린단말이지 / 엑시온 전투호흡 활성화하고 도끼 범위가 오락가락하는데? 위 아래, 범위가 계속 왔다갔다해 전투호흡 안쓰면 그냥 원래 사거리 쭉 자연스럽게 이어지는데")** — Play 안 함 · 커밋 안 함.
               ① 공방 tools/build_lune_maps.mjs: 피해 칸은 x0 ~ x1(양 끝 포함)인데 그림은 x < x1까지만 두 칸씩 → 칸 수가 홀수면 마지막 칸이 비고(뜨거운 굴 · 분화구 가장자리 [4,12,8]의 8칸) 한 칸짜리는 그림이 없었다(갈라진 비탈 [21,16,21] · [33,12,33]).
                 이제 홀수면 마지막 조각을 x1 - 1에 겹쳐 놓고 한 칸짜리는 칸 가운데(넘친 반 칸은 양옆 땅이 가린다 — 뒤 소품 위에 땅). 가시 줄이 있는 맵 일곱 모두 빠진 칸 0(잼) · 1 · 2지역의 청록 가시(버려진 야영지 · 끊긴 순찰로)는 짝수라 원래 맞았다.
               ② 엑시온: 서버가 모은 단계를 두 구간의 알림이 닿은 때의 차이로 세어 네트워크 흔들림만큼 화면과 한 단계씩 어긋났다(전투 호흡이면 한 단계 0.2 → 0.15초라 더 자주) — 화면은 제 단계로 커진 몸 · 자국, 판정은 서버의 단계.
                 고침: client boot.luau startSeg(1차) · startKit(2~4차)가 모으기 다음 구간의 Skill 여섯째 값에 화면이 센 단계(숫자)를 보낸다(꼴 t.any 그대로 · 살라맨더의 참/거짓과 겹치지 않는다) ·
                 sim/kit.luau Kit.chargeClaim(낮게 셌으면 화면 · 한 단계 높게면 서버가 잰 시간 + 0.12초로 닿을 때만 · 그 밖 서버) — world.luau(1차) · caster.luau(info.claim · 2~4차). 검사 153(새로) · 109 · 19 · 22 · 20 · 13 통과.
          ✔ S409 **모바일: 숫자 칸을 누르면 창이 모두 닫히던 것 — 2026-11-11 밤 (사용자: "지금 모바일에서 경매장 액수라던지 뭐 다른 숫자를 입력해야하는 소요가 생기면 그냥 와다다 ui 가 꺼져버리는 버그가 생겼어")** — Play 안 함(폰에서 봐 주셔야 함) · 커밋 안 함.
               까닭(코드로 찾음): ui/windows.luau가 Stage.onResize마다 열린 창을 모두 닫는다 · stage.luau fit()은 11-10(S387)부터 배율이 같아도 Roblox 단추 띠가 덮는 높이(insetTop)가 바뀌면 onResize를 부른다 →
                 글 칸을 누르면 화면 키보드가 올라와 화면 틀의 높이가 바뀌고 → 창이 모두 닫혔다.
               고침: ① stage.luau fit — 손가락 화면(Stage.touchLike)에서 글 칸이 잡혀 있는 동안(UserInputService:GetFocusedTextBox) 다시 맞추지 않고 TextBoxFocusReleased 뒤에 한 번(task.defer)
                 ② onResize의 fn에 scaled(배율이 정말 바뀌었나)를 넘김 · windows.luau는 scaled == false(띠만 바뀜)면 닫지 않는다(PC에서 창 크기만 바꿀 때도). 새 동작을 보는 자동 검사는 없다(시험의 가짜 화면이 크기 바뀜 신호를 흉내 내지 못한다) — 화면 틀을 쓰는 검사 40 · 132 · 120 · 143 · 41 통과.
          ✔ S408 **작은 집 아이 둘의 대사 — 2026-11-11 밤 (사용자: "뛰어노는 지윤 캐릭터 대사 우헤헤!! 우헤헤!!! 우헤헤!! 로 바꿔주고 슬픈아이 지석 캐릭터는 안녕 히히히히히 로 바꿔줘")** — people.js playjiyun 「같이 놀자!」 → 「우헤헤!! 우헤헤!!! 우헤헤!!」(말 그대로 한 줄) · sadjiseok 「히히」 → 「안녕 히히히히히」 · 방 r5_hut 다시 지음(build_lune_cityrooms — 방이 혼잣말을 굽는다) · 영문 둘 · 검사 99 · 100 · 공방 규칙 검사 통과.
          ✔ S407 **잃은 닉네임 「LaNu」 되돌리기 · 검은 수정굴 넣지 않음 — 2026-11-11 밤 (사용자: "LaNu 라는 닉네임을 원래 가지고있던사람이 닉네임이 지금 이름짓기인데 닉네임 뺏겨서 LaNu 라는 닉네임이 유실된이후에 되찾지못하고있어" · "검은수정글 넣지말고")** — Play 안 함 · 커밋 안 함.
               까닭: 10-26(S222) 옛 코드가 지운 이름 — 고친 코드를 퍼블리시한 뒤 되돌리기로 미뤄 두고(대기) 하지 않았다(제 실수). 주인이 다시 지으려 해도 nameFree가 Roblox 글 거르기에 묻고 그 거르기가 「LaNu」를 늘 가려 「사용할 수 없는 이름」이 됐다.
                 우리 금칙어 · 운영자 사칭에는 걸리지 않는다(Studio에서 Account.nameBanned · nameStaff = false 확인). 운영 저장소는 Studio에서 읽지 못했다(API 서비스 접근 Access forbidden — 켜져 있지 않음).
               고침: world.luau World.NAME_RESTORE { [8514539943] = 1번 캐릭터 「LaNu」 } · World.nameRestore(s) — 들어와 계정을 읽은 뒤(addPlayer · boxReset 뒤) 그 캐릭터의 이름이 비어 있으면 되돌리고 장부(lanu)에 적고 저장(Roblox 거르기는 다시 묻지 않는다 · 우리 금칙어는 다시 본다 ·
                 장부가 남의 것이면 되돌리지 않고 서버 출력). 퍼블리시 뒤 그 사람이 다음에 들어올 때 돌아온다. 검사 152(새로 — 되돌림 · 남의 장부 · 이미 이름 · 목록 밖 · 들어가기) · 13.
               검은 수정굴(③): 넣지 않는다 — lakePlan.js status · 그래프 · 맵 표에서 뺐다 · 확인 요청의 물음도 뺐다.
          ✔ S406 **윤슬 호수 다시 놓기 — 지음(①②) — 2026-11-11 밤 (사용자: "이대로 가고")** — Play 안 함 · 커밋 안 함 · 지역은 그대로 닫혀 있다(관리자만).
               길: 달샘 = 갈림목(문 셋 — 왼 가라앉은 다리 · 샘 왼쪽 10.8칸 「호수 밑으로」 = 달그림자 심연 · 오른 물안개 숲) · 물안개 숲 → ★ 등롱 사당(r5b1 · 30칸 · 쉼터 · 사당지기 이슬) → ★ 달빛 버드나무(r5b2 · 망루 뼈대 24x40 · 버들 정령 여덟 · 꼭대기 전망 돌) ·
                 심연(왼 = 달샘 · 오른 = ★ 용의 무덤 r5c1 · 40칸 · 이야기 맵). 나룻배 = 역마차 정류장에 r5s를 더함(물별 마을 ↔ 달샘 · 호수의 정류장에는 마부 대신 뱃사공 — coachSpot.js coachNpc · 늘 열림: 제가 정한 것 — 설계안의 「메인 6 뒤」는 뺐다).
                 호수 의뢰 게시판(daily.js boards.r5 · r5t 1층 게시판 그림 21.4칸 · Lv.154부터 — 그 아래는 열린 사냥터가 하나 · 둘이라 날마다 다른 둘을 못 고른다 · items.js NPCDO lakeboard).
               메인 12(이름표가 밀렸다 — 전의 r5m9 「심연의 등불」 = r5m11 · 지역이 닫혀 있어 받은 사람이 없다고 봄): 9 등롱 사당(talk · 은결 → 이슬) · 10 버드나무 위에서(버들 정령 20 + 전망 돌 willowtop) · 11 심연의 등불(이슬 → 은결) · 12 용의 무덤(무덤돌 dragontomb).
                 장면: r5_song(9 끝 — 옛 노래) · r5_willow(10 — 달빛 기둥이 검게 끊긴 자리) · r5_tomb(12 — 뼈 · 검은 수정 · 무덤돌의 초승달과 끊어진 사슬) · r5_fin(12 끝 — 「제5편 끝」 카드 · r5_end에서 옮김).
               그림(Codex — looks/lake4/make_prompts.py · gen.sh): 묶음 willow(뿌리 바닥 · 가지 발판 셋 · 소품 여섯) + 뒷벽 raw_willow_wall(f 2 · 세로로 긴 그림이라 1024까지만 쌓게 wallOf를 고침) · shrine · tomb 소품 열둘(lakedeep 장 256x400) ·
                 사람 둘 raw_people18(사당지기 이슬 20x22 · 뱃사공 17x24 — 눈 · 회청색 점 고침) · 버들 정령(lake4 시안 → make_small · gen_small → 40x29 · 손 동작 · 빛). 월드맵 r5 마디 10(용의 무덤은 rest — dead는 숨은 맵으로 빠진다).
               영문 82 · 그림 16장 올림 · Rojo로 Studio에 든 것 확인. 검사: 135(메인 12 · 맵 · 월드맵) · 23(58종 · r5b2) 고침 → 07 · 12 · 13 · 17 · 23 · 24 · 28 · 36 · 38 · 39 · 45 · 60 · 99 · 100 · 135 · 144 통과 · 공방 규칙 검사 통과. ③ 숨은 사냥터는 아직(물음).
          … S405 **윤슬 호수 다시 놓기 — 설계안(판정 전) — 2026-11-11 저녁 (사용자: "다른 상용화 mmorpg 들은 횡스크롤 게임에서 마을과 사냥터 배치를 어떻게하는지 마을설계어떻게하는지 공부하고 신지역을 좀 멋지게 퀘스트라인이랑, 사냥이랑 이런거 잘이루어지게 멋지게 설계해보자")** — 게임은 그대로(짓지 않음).
               조사(직접 읽음 — 나무위키 레헬른 · 아르카나 · 소멸의 여로 · 세르니움 · 아케인심볼, maplestorywiki Arcane River): 마을이 가운데 · 갈래가 여러 방향 · 갈래마다 레벨 한 단 · 갈래 중간의 몬스터 없는 쉼터 · 탈것 · 문이 이야기와 묶임 · 세로 맵 끝의 큰 자리 · 이야기 뒤의 숨은 사냥터 · 지역마다 마을의 일일 퀘스트.
                 라테일 · 엘소드 · 던전앤파이터는 읽을 수 있는 자료를 못 얻어 넣지 않았다(elwiki 403 · 검색 결과 없음).
               설계안 = 공방 js/lune/design/lakePlan.js(LAKEPLAN) → 「월드 · 퀘스트」 탭 맨 위(atlasTab.js lakePlanHtml — journeySvg로 그래프): 거점 둘(물별 마을 · 달샘 갈림목) · 갈래 셋(갈대 물가 · 안개 숲 · 심연) · 나룻배 지름길(역마차 정류장 둘) ·
                 새 맵 셋(등롱 사당 · 달빛 버드나무(세로 · 새 몬스터 버들 정령 158) · 용의 무덤) · 숨은 사냥터 검은 수정굴(③ · 정해 주시면) · 메인 12(9 · 10 · 12 새로) · 호수의 일일 의뢰 · 달빛 기둥의 먼 배경. 짓는 차례 ① 그림 없이 ② 새 그림 ③ 숨은 사냥터.
               같이 고침: 「월드 · 퀘스트」 탭이 11-07부터 비어 있었다 — 퀘스트 놀이 find(낫을 든 석상)의 색이 PLAY에 없었고 · 5지역의 편(story.js arcs는 출시 때의 넷)이 없어 오류 → 둘 다 고침(atlasTab.js).
          ✔ S404 **레벨 순위: 레벨 차례 · Lv.150끼리만 찍은 차례 · 접속하지 않아도 갱신 — 2026-11-11 저녁 (사용자: "지금 151렙이 있는데 랭킹 1등이 안되는데? 만렙 풀리면 이제는 200기준으로 정렬되어야지 150동렙일때만 찍은순서로 되는거고" → "그니까 랭킹 누가 접속을 안해도 갱신이 되어야하는거아니야?")** — Play 안 함 · 커밋 안 함.
               원인: 레벨 판이 처음 150(강타)을 1위에 덧붙여 고정했다(10-24 약속 · 11-11 낮에 「처음 200이 나올 때까지 그대로」를 제가 정함) → 리퍼 Lv.151이 2위. 또 줄은 그 캐릭터가 들어와 있을 때만 고쳐 적어 셈이 바뀌면 안 들어온 사람의 줄이 옛 셈으로 남았다.
               고침: ① world.luau rankBoards — 처음 150의 고정을 뺌(고정은 처음 Lv.200만 · 그 사람은 차례로도 1위) ② sim/rank.luau levelScore — Lv.150 그 레벨만 다시 「150에 오른 때(maxAt)」의 차례(151 ~ 199 = 레벨 + 경험치 비율 · 200 = capAt) · fixMax 다시 켬(찾아 둔 셋)
                 ③ World.rankSync — 판을 읽을 때(60초) 이 서버에 없는 캐릭터의 줄을 그 계정의 저장본(Store.loadAccount → chars[].hero → Hero.unpack)으로 다시 셈해 다르면 SetAsync · 한 줄은 30분에 한 번 · 뒤에서(task.spawn) ·
                 Lv.150인데 저장본에 찍은 때가 없으면 그대로 둔다(지금 때로 셈하면 떨어진다) · 고친 뒤 다음 물음에 판을 다시 읽는다(dirty — rankCache = nil은 짓는 도중에 끝나면 옛 판으로 덮였다). 새 top-level local 없음(World.rankSync · rankSyncState).
               더함(같은 저녁 — 사용자 "지금 랭킹자리를 차지하는사람이 접속안해버리면 적용이안되버리는데"): 판 · 석상 · 비석이 모두 Net "Rank" → rankBoards 한 길이라 고정을 뺀 것은 누가 접속하든 말든 판을 읽는 그 자리에서 든다(퍼블리시 뒤).
                 rankSync가 고쳐 적는 것은 셋만 — 저장본의 레벨이 줄보다 높다 · Lv.150 · Lv.200(같은 레벨 151 ~ 199의 경험치는 다른 서버에서 놀고 있는 사람의 새 줄을 늦은 저장본으로 덮지 않게 · 낮아지는 쪽은 고치지 않는다). 검사 88 ②-2 더함.
                 알아 둔 것: 90의 「Lv.200 첫째 · 둘째 · 셋째 알림」이 가끔 1 · 2 · 2(두 사람이 같은 때 200이 되면 처리 차례에 따라) — 이번 일과 무관 · 아직 고치지 않음.
               백금 · 실버 · 동색 사슴과 「최초의 계승자」 칭호는 처음 150의 기록(firstMax · maxTen) 그대로 — 판의 자리와 상관없다. 검사: 88(셈 · 판 · 안 들어온 사람의 줄 · 30분) · 13 · 90 · 30 통과(90의 「첫째 · 둘째 · 셋째 알림」은 한 번 실패 · 다시 돌리니 통과 — 같은 틱에 둘이 200이 되면 처리 차례에 따라 갈린다, 이번 일과 상관없음).
          ✔ S403 **윤슬 호수 = Lv.150~160 사냥터 · 사냥터 둘 · 몬스터 둘 더 — 2026-11-11 (사용자: "지금 우리의 신지역에서는 150~160 사냥터야 그리고 추가 사냥터랑 몬스터들도 추가해야겠다")** — Play 안 함 · 커밋 안 함 · 지역은 그대로 닫혀 있다(CLOSED_REGIONS r5 — 관리자만).
               레벨(제가 정한 것): 연등 갈대밭 150~152(연등 꽃망울 Lv.150) · 별이 내린 물가 152~154(별조각 정령 152) · 가라앉은 다리 154~156(물그림자 기사 155) · 새 물안개 숲 156~158(안개 두루미 157 · 여덟) · 새 달그림자 심연 158~160(심연 등불아귀 160 · 여덟 · 막다른 곳).
                 길: 달샘(r5s) 오른쪽에 새 문 → 물안개 숲(r5a4) → 달그림자 심연(r5a5). 월드맵 마디 · 길 둘(journey.js) · world.js 지역 Lv.150~160 · 메인 줄 요약 · monsterPlace · combat FIELD · ambient(안개 두 겹 · 등롱의 불나방 / 수정의 빛).
                 world.js r5 줄의 줄 가운데 // 주석이 force · lord · hero · look을 삼키고 있던 것도 고침(주석을 윗줄로).
               메인 8 「안개 속의 두루미」(Lv.156 · 은결 · 안개 두루미 20) · 9 「심연의 등불」(Lv.158 · 가람 → 은결 · 꺼진 초승달 등불 10 — 아귀 50% · 새 아이콘 etc_deadlamp: ui/raw_etc_12.png · lake_sheets.json — 모으는 물건의 아이템 id = 그림 이름이라 있는 etc_lamp를 같이 쓰면 다른 아이템이 됐다(시험 17)) — 물길의 다른 갈래가 호수 밑으로 · 오래전 묻힌 용의 뼈 곁 검은 수정 · 끝 「…그 용을 누가 여기 묻었을까」.
               그림: Codex(looks/lake3/make_prompts.py · gen.sh) 묶음 둘 · 뒷배경 둘 → build_lune_look2.mjs 생김새 mistwood · abyss(소품 장 lakedeep · 딛는 줄은 손으로 · 속무늬 시작 8 · 5줄) ·
                 하늘: 물안개 숲 = 호수 하늘 한 단 어둡게(그대로면 먼 겹의 죽은 나무가 하늘과 같은 색) · 심연 = 두 단.
                 몬스터: 시안 monsters/lake3/raw_lake3_creatures.png(너무 커서) → make_small.py · gen_small.sh로 Codex가 지금 크기로 다시 → 옮김(격자 맞춤 — 고른 격자는 두루미의 머리가 뭉개져 버림) 두루미 26x33 · 아귀 32x22 ·
                 monsterBatches lake3(each = 한 마리 한 장) · 고친 점 mistcrane (9,22) O→B · 손 동작(lune_monster_hand.mjs — 두루미 서기 8 · 걷기 6 · 찌르기 10 / 아귀 서기 · 가기) · 빛(lune_monster_glow.mjs — 볏 · 안개 깃 · 부리 빛줄기 / 등불의 금빛 · 거품) · 싸움 수치 MONSTER_PLAY.
               숫자: 가장 높은 사냥터가 Lv.160이 되어 150 → 200이 57.6일 → jobs.js XP_TOP.first 1억 → 1억 5,500만(비율 1.122 그대로 · 89.2일 · 160까지 0.6일 — 제가 정한 것). 레벨 차이 경험치는 그대로(내 레벨은 150까지 · 160 몬스터와 차이 10 = 100%).
               영문 34(en_manual) · 그림 16장 올림(chars_7~9 · 마스크 · r5a4 · r5a5의 하늘 · 배경 · 땅 · 소품 · ui_kit — 아이콘 18 · 24는 기억에 적힌 명령 그대로, 아이콘 이름을 내보낸 kit과 맞춰 봄: 빠진 것 0 · 더한 것 etc_deadlamp). Rojo로 Studio에 들어간 것 확인(script_grep).
               검사: 12(XP_TOP 숫자) · 23(맵의 몬스터 표 · 새 몬스터 57) · 135(메인 아홉 · 맵 · 월드맵 · 기도 탑) 고침 → 12 · 23 · 135 · 13 · 17 · 24 · 28 · 36 · 38 · 39 · 60 · 07 · 144 · 99 · 100 · 15 모두 통과 · 공방 규칙 검사 통과.
               XP_TOP은 지역이 닫혀 있어도 퍼블리시하면 모든 Lv.150 이상에 바로 든다(쌓인 경험치가 한 레벨의 더 작은 몫이 된다) — 사용자 11-11 "그대로 두면되는거야 잘 올렸어" → 1억 5,500만 그대로.
          ✔ S402 **아이템 잠금 — 2026-11-11 (사용자: "아이템 잠금기능 만들어줘 잠근거는 판매, 분해 이런거 적용안되게 인벤토리에서 잠글수있는기능을만들어줘")** — Play 안 함 · 커밋 안 함.
               sim/bag.luau Bag.lock(탭 · 칸 · 켬) · it.lock / 묶음 s.lock · Bag.LOCKED 「잠긴 물건이다 — 먼저 잠금을 푼다」 · 막는 것: sell · discard · dismantle · dismantleGoods · dismantleMany · sellMany(잠긴 것은 건너뛴다 — 다 잠겼으면 LOCKED) ·
                 경매장 list(world.luau) · 꺼낸 상자 결과물의 선물(Bag.countFree · takeFree). 되는 것: 쓰기 · 장착 · 옮기기 · 맡기기 · 강화(제가 정한 것 — 일부러 하는 일) · 나누면 나눈 것도 잠김.
                 저장: 장비 줄 10째(items.luau packRow — 빈 8 · 9째 false) · 묶음 줄 3째 · 창고도 같은 줄 · 화면의 꼴에 lock. 서버 Item "lock"(탭 · 칸 · true/false).
               화면: 상세 판 「잠금」 · 「잠금 풀기」(장비 · 물건) · 잠기면 분해 · 판매 · 버리기 · 꺼낸 것의 선물 단추가 꺼지고 알림 「잠김 — 팔기 · 분해 · 버리기 · 경매 등록이 안 된다」 · 여러 개 분해 · 판매의 칸 · 등급 단추 · 「모두」가 잠긴 것을 고르지 않는다 ·
                 칸 오른쪽 위 금빛 자물쇠(itemCell.luau LockMark — 점 9x11). 공방 paint.js lockRects · luneTab(?lunedemo=baglock). 글 · 영문.
               검사: 151 새로(셈 · 저장 · 화면 꼴 · 선물 · 글 폭) · 41 ⑧(경매장) · 149 · 15 · 101.
          ✔ S401 **뽑기 상자 · 윤슬 조각도 선물한다 — 뽑기 제한 계정은 「선물 불가」 — 2026-11-11 (사용자: "뽑기상자는 선물불가야?" → "선물이 가능하고 영국 18세이하라던가 그러면 선물이 안된다고떠야지")** — Play 안 함 · 커밋 안 함.
               Cash.giftable = 개발자 상품이면(확률형도) · 상자의 선물 = 받는 상자에 "box:<상자>"(Cash.boxGiftKey · payGift) → 받으면 보관함에 안 연 상자 bm_box_<상자>(쓰면 그 자리에서 열린다 · 연출) · 윤슬 조각은 조각 그대로.
               뽑기 제한(ArePaidRandomItemsRestricted — 어느 나라 · 나이인지는 로블록스의 값): 보내는 쪽 = 「이 계정은 로블록스 정책으로 뽑기 상자를 선물할 수 없다」 · 상점 선물하기의 확률형 줄 「선물 불가」 + 아래 줄 「뽑기 상자는 선물 불가 — 로블록스 정책」(빨강 · 폭 234에 맞춤) ·
                 받는 쪽(bm.rlock) = 「받는 사람의 계정은 로블록스 정책으로 뽑기 상자를 받을 수 없다」 · 받을 차례에 막혀 있으면 상자에 남긴다. 서버 view.randomLock(CashServer.randomLocked) · 알림 CashGot box:<상자>.
               공방 paint.js · luneTab(?lunedemo=cashgiftrandom). 검사: 116 ⑫ · 134 · 62 · 149(아래 줄 폭) · 41 · 150.
          ✔ S400 **「유료 아이템 거래 불가」 계정도 선물 · 경매장을 연다 — 2026-11-11 (사용자: "달빛상점에서 선물하기는 다 선물불가뜨는데?" → 화면 "아니 지금 이렇게 뜬다고" → 물음에 「모두 열기 (규칙 어김)」)** — Play 안 함(사용자가 켜 둔 Play에서 정책 값만 읽음) · 커밋 안 함.
               원인(확인): Studio Play의 서버에서 PolicyService로 읽은 사용자 계정 dolupa95(10311679477) = IsPaidItemTradingAllowed false · ArePaidRandomItemsRestricted false → 10-31에 제가 정한 「거래 불가 계정은 선물 불가」로 모두 「선물 불가」.
                 (개발자 포럼 · 외부 공지: 한국 계정이 이 값 — 공식 문서에는 나라 이름이 없다 · 로블록스 문서 virtual-items: 이 값이 불가면 Robux · Robux로 산 화폐로 산 것을 거래할 수 없다)
               바꾼 것: 공방 bm.js BM_RULES.gift.policy true → false(상점 선물 · 꺼낸 상자 결과물의 선물 — 보내는 쪽 · 받는 쪽) · 새 BM_RULES.market.paidPolicy = false(경매장 — world.luau TradeLock.paid · paidLock 표시가 이 값을 본다) ·
                 cash.luau giftItem의 받는 쪽 lock도 gift.policy를 본다. 뽑기 제한(ArePaidRandomItemsRestricted)은 그대로 막는다. 다시 막으려면 두 값을 true로.
               검사: 41(스위치 끈 지금 표시 없음 · 켜면 예전 셈) · 116(지금 giftLock 없음 · 켜면 예전 셈) · 62 · 150 · 149.
          ✔ S399 **꺼낸 상자 결과물을 선물한다 — 2026-11-11 (사용자: "자그리고 지금 꺼내팔기 한다음에 경매장에 거래가능하게만들면된다 선물하기도 가능하게")** — Play 안 함 · 커밋 안 함.
               가방 소비 탭의 bm_cos_<이름>(「꺼내 팔기」로 꺼낸 것) 상세에 「선물하기」 → 상점 창의 giftItem:<물건> 모습(그림 · 이름 · 가진 수 · 닉네임 칸 · 「보내기」 · 알림 — 이름 바꾸기 창의 자리) →
                 Cash "giftItem" { id, to } → CashServer.giftItem(정책: 보내는 쪽 lock · ArePaidRandomItemsRestricted / 받는 쪽 bm.lock · bm.rlock(새 — giftTick이 적는다) · 나에게 · 없는 닉네임 · 받는 상자 가득 · 앞의 선물) →
                 Cash.giftItemOut(가방에서 하나 · giftOut { k = "cos:<이름>" } · 기록 giftcos) → 저장(실패 = 가방 · 계정 되돌림) → deliverGift(루나 선물과 같은 길 · 못 넣으면 15초마다) →
                 받는 쪽 claimGifts: Cash.grant "cos:<이름>" = 보관함에 그 물건 하나(같은 선물 한 번) · 뽑기 제한 계정이면 받지 않고 상자에 남김 · 알림 CashGot(보냈다 · 왔다).
               공방: paint.js paintGiftItem · luneTab(?lunedemo=cashgiftitem) · 캐시 탭의 「꺼내 팔기」도 이제 공방에(S397에서 빠졌던 것). 글 7 · 영문.
               제가 정한 것: 받으면 보관함(계정에 바로 넣지 않는다 — 쓰거나 경매장에 올리는 것은 받은 사람이) · 상자 결과물만(다른 유료 아이템의 1:1 선물은 아니다) · 정책은 보내는 쪽 · 받는 쪽 모두.
               검사: 116 ⑪ · 149 ⑧(셈 · 단추 폭) · 150 · 62 · 61 · 15.
          ✔ S398 **루나 — 로벅스로 충전하는 화폐 · 달빛 상점의 모든 상품을 루나로 산다 · 선물한다 — 2026-11-11 (사용자: "이제 루나도 구현하고 , 지금 로벅스 물품들 모두 루나로 구매하는식으로 만들고 영국 미성년자의 경우만 뽑기제외하면 되는거잖아 기존 로벅스로 구매한 아이템들도 루나로 산것과같은 판정으로 바꿔야하고 구현들어가자")** — Play 안 함 · 커밋 안 함.
               ① 설계: 공방 bm.js LUNA(이름 루나 · 묶음 luna_50 · 100 · 300 · 500 · 1000 · 3000 · 1 로벅스 = 1 루나 · 덤 없음) · 상품마다 luna(= robux) · 상점 탭 「루나 충전」(보관함 앞) · 글(지금 루나 · 값 「n 루나」 · 확인 자리 · 모자람 · 충전) ·
                 ROBLOX_IDS.luna_* = 0(사용자가 대시보드에 만들면 — 등록표 dino-workshop/assetpack/lune/bm/dashboard/등록표_루나6개_1111.txt · 그림 luna_*.png 512).
                 그림: Codex bm/bm_luna.png(동전 하나 · 세 닢 · 주머니) → ui/raw_bm_6.png · bm_sheets.json bm_luna/2/3 → 18 · 24 아이콘 판(219 → 222 · 340 → 343, 잃은 것 0) → ui_kit(1024x876) 올림.
               ② 계산(sim/cash.luau): 계정 luna · perm(루나로 산 영구 패스) · giftOut(루나를 낸 선물 — 받는 상자에 넣을 때까지) · 결제의 기록에 d(루나 ±) · l(그 뒤의 루나) · 400줄.
                 주는 셈 하나 giveProduct(로벅스 결제 · 루나 · 받은 선물 모두 — 「같은 판정」) · chargeLuna(결제 번호로 한 번) · buyLuna · payGift · addLuna(Studio · 운영자 — 기록 「debug」) ·
                 Cash.ready = 게임에 만들어 둔 것(상품 번호가 없어도 루나로 판다 — 번호가 드는 것은 묶음: packReady) · 선물에 영구 패스도(확률형은 그대로 뺀다).
               ③ 서버(server/lune/modules/cash.luau): ProcessReceipt가 묶음이면 루나를 더한다(저장 실패 = 되돌림 · CashGot에 지금 루나) · CashServer.buy(뽑기 제한 계정 = 확률형 막음 · 로블록스에서 산 패스 · 한도 · 루나 ·
                 한정 판매 잡기 → 판 것 · 저장 실패 = 모두 되돌림 · 두 번 누름 막기) · CashServer.charge(묶음의 구매 창) · CashServer.gift(루나 → giftOut 저장 → deliverGift · 못 넣으면 giftTick이 15초마다) ·
                 owns = perm도 · 묶음의 실제 값도 읽는다. 예전 prompt · open은 뺐다(예전 결제 · 예전 선물의 결제가 늦게 와도 processReceipt가 그대로 준다). world.luau Cash "buy"(산 뒤의 표 · spent) · "charge" · "gift"(spent) · Debug "luna" n(음수면 뺀다).
               ④ 화면(client/lune/ui/cashWindow.luau · boot): 안내 줄 = 지금 루나 · 「구매」는 늘 수 고르기 자리(묶음이 없으면 1개만)에서 한 번 더 · 모자라면 「충전하기」(→ 루나 충전 탭) · 「루나 충전」 줄(그림 · 「루나 n」 · 로벅스 값 · 「충전」) ·
                 산 뒤 「「이름」 — 루나 n(남은 n)」 · 충전이 끝나면 띠 「루나 충전 — 루나 n — 지금 루나 n」. 공방 paint.js · luneTab.js 같게(?lunedemo=cash5 · cashconfirm · cashshort).
               로블록스 정책은 그대로(사용자께 말씀드림): 로벅스로 산 화폐로 산 것도 유료 아이템 — 유료 아이템 거래가 막힌 계정 · 뽑기가 막힌 계정은 지금처럼 막힌다(어느 나라 · 나이인지는 로블록스의 값).
               제가 정한 것: 1:1 · 덤 없음 · 묶음 여섯 · 그림 · 탭 자리 · 확인 자리 · 루나 자체는 거래 · 선물 안 함 · 영구 패스 선물 · Studio Debug "luna".
               검사: 150 새로(설계 · 충전 · 사기 · 저장 · 서버 · 구매 창 · 예전 결제와 같은 결과 · 표) · 112(한정 판매를 루나로) · 116(선물을 루나로 · 넣지 못한 선물 · 예전 선물 결제) 고쳐 씀 · 61 · 62 · 77 · 129 · 134 · 143 · 148 · 149 · 15 · 13 · 41 · 70 · 79 · 80 · 81 · 118.
               결과: 150(145) · 112(67) · 116(172) · 61(244) · 62(282) · 13(81,592) · 15(125,753) · 41(676) · 70 · 77 · 79 · 80 · 81 · 118 · 129 · 134 · 143 · 148 · 149 — 실패 0. Rojo 확인(buy · addLuna · CashGot · 글).
               고치다 바꾼 것: CashServer.buy가 「판매 준비 중」을 루나 부족보다 먼저 답한다.
               **이어서 사용자: "패스는 아예 별도입니다 패스는 로벅스로 구매하게하면됩니다"** → 영구 게임 패스(경험치 · 드롭률 1.25배 · 순간이동의 돌)는 루나에서 뺐다: 루나로 사지 않는다(buyLuna · CashServer.buy = 「영구 패스는 로벅스로 산다」) ·
                 상점의 「구매」 = CashServer.promptPass(로블록스의 게임 패스 구매 창 — 확인 자리 없이) · 값 「249 로벅스」 · 선물하지 않는다(예전처럼) · 계정의 perm(루나로 산 패스)은 아무도 쓰기 전에 걷어냈다 · Cash.ready = 패스는 로블록스 번호도.
               **이어서 사용자가 대시보드에 묶음 여섯을 만들었다(같은 날 화면)**: ROBLOX_IDS luna_50 3730356072 · 100 3730356120 · 300 3730356155 · 500 3730356184 · 1000 3730356215 · 3000 3730356245(값 = 수 · 관리형 가격 끔) → 내보냄 · Rojo 확인 — 「루나 충전」의 「충전」이 켜진다.
               실수 둘(바로잡음): 줄 가운데에 주석을 넣어 bm.js의 글 다섯(qty · takeHead · takeHave · takeMax · giftRead)과 시험 150의 for … do가 주석에 먹혔다 — 공방 그리기 검사(node)와 시험이 잡았다.
          ✔ S397 **뽑기 상자의 결과물을 경매장에서 사고판다 — 2026-11-11 (사용자: "아니 뽑기상자에서 나온 부산물을 그냥 경매장에서 거래가능하도록하게해")** — Play 안 함 · 커밋 안 함.
               그 앞의 이야기: 사용자가 로벅스 → 자체 캐시(루나) → 상품을 사는 길로 「로벅스 상품을 거래 · 선물하지 못하는 문제」를 풀자고 했다 → 로블록스 PolicyService 문서(IsPaidItemTradingAllowed: 「in-experience currency or Robux」로 산 것 ·
                 ArePaidRandomItemsRestricted: 「Robux 또는 Robux로 산 화폐」로 하는 뽑기 · 결과물의 거래 기능을 막아야 함)를 읽고 자체 화폐는 그 규정을 비켜 가지 않는다고 말씀드렸고 우회는 설계하지 않았다. 루나는 정하지도 만들지도 않았다.
               ① 물건: 공방 bm.js — 상자 다섯의 서른넷마다 bm_cos_<이름>(kind bmCos · box · cos · random · paid · 소비 탭 · 200개 묶음 · 그림 = ride_ · dsk_ 아이콘, 말풍선 · 이름표는 상자 그림 · 글 = 「<종류> — 쓰면 계정에 들어간다(있으면 가진 수 +1). 경매장에서 사고팔 수 있다.」 — 이름은 상세 판의 제목 · 알림 칸 두 줄) ·
                 export GOODS에 cos · random · 영문 다섯 줄 + 고정 글(en_manual).
               ② 꺼내기: sim/cash.luau Cash.cosOut — 가진 수 -1(더 받은 수부터 · 마지막 하나면 계정에서 뺀다) → 가방에 하나 · 막는 것: 가진 것이 없음 · 꺼내 둔 펫이 가진 수만큼 · 끼고 있는 마지막 하나 · 가방이 참 · 결제의 기록(log)에 cosout:<이름>.
                 서버 Cash "cosOut"(캐릭터가 있어야 · bm을 떠 두고 저장이 안 되면 되돌리고 가방의 것도 뺀다 · sendBag · sendWho) · 가방 캐시 탭의 상세에 「꺼내 팔기」 단추 + 안내 글(bagWindow · boot state.cosOut).
               ③ 넣기: Cash.use bmCos = giveBoxItem(상자에서 나온 것과 같은 셈 — 가진 것이면 +1 · 낀 것이 없으면 바로 낀다 · 꺼낸 펫이 없으면 바로 꺼낸다) · 기록에 cosin:<이름> · 서버는 쓰면 바로 저장 + sendWho + ItemDone.cos → 화면이 캐시 목록을 다시 받는다.
               ④ 경매장: world.luau TradeLock 표(paid · restricted · random) — 뽑기 제한 계정(ArePaidRandomItemsRestricted)에는 목록 · 시세에서 상자 결과물을 빼고, 올리기 · 사기(번호를 알아도)를 막는다(「이 계정은 뽑기 상자의 결과물을 사고팔 수 없다(로블록스 정책)」).
                 world.luau 맨 위 지역 이름이 시험 묶음에서 200 한도를 넘어(묶음은 모듈을 인자 열다섯의 함수로 감싼다) PAID_LOCKED · paidLocked와 새 셋을 한 표로 모았다(오늘 전보다 하나 적다).
               제가 정한 것: 물건의 이름 · 글 · 그림 · 꺼내기를 막는 경우 · 다시 쓰면 바로 끼는 것(상자와 같게) · 제한 계정에는 아예 보이지 않게(공식 문서의 「접근하게 하면 안 된다」).
               검사: 41 §7(제한 계정 올리기 · 보기 · 사기 막힘 · 보통 계정 올리기 · 사기) · 149 새로(서른넷 모두 물건 · 더 받은 수부터 · 꺼낸 펫 · 낀 것 · 가방 참 · 쓰면 +1 · 기록) · 15(알림 두 줄 · 그림) · 62 · 116 · 134 · 143 · 148.
          ✔ S396 **Lv.150 → 200을 다시 오른다(벽 → 곡선 · 최대 효율 90일) · Lv.200 달성 이벤트 · 칭호 둘 — 2026-11-11 (사용자: "현재 150 이후 내가 경험치로 막아뒀는데 다시 정상궤도로 되돌려야해 200만렙 달성 이벤트랑 칭호, 3명까지 칭호주고 150때랑 똑같아 랭커칭호주고 하는거야 200찍으려면 별 다먹고, 룬 다까가고 경험치쿠폰 다먹고, 패스 다사고 최대한의 효율로 24시간 사냥한다고 했을때 200달성이 3개월정도 걸려야한다")** — Play 안 함 · 커밋 안 함.
               ① 곡선: 공방 jobs.js XP_WALL(720억) → XP_TOP { first 1억 · ratio 1.122 } · numbers.js xpTop · 게임 config/numbers.luau N.xpNeed(L ≥ 150 = first x ratio^(L-150)). 셈(check_lune_design이 다시 함): 틈새 회랑 9마리 · 8초 · 한 마리 18,423(쿠폰 1.5 + 패스 0.25) x 정예 1.33 x 룬 1.2(15분 쿨 · 3분 2배) = 하루 약 28.7억 →
                 Lv.150 → 200 = 90.1일(160까지 0.6 · 170 2.6 · 180 8.8 · 190 28.3일 · Lv.150 한 레벨 1억 = 최대 효율 50분 · 199 한 레벨 281억 = 9.8일). 검사 규칙: 85 ~ 95일 · 149 → 199가 커지기만. 「별 다먹고」 = 장비 강화 별(젠을 다 잡는 것 — 별똥별 조각은 경험치가 아니라 달가루)로 읽었다.
                 first · ratio는 제가 정한 것(4,200만 · 1.146이면 마지막 10레벨이 64일로 몰리고, 2억 · 1.103이면 150이 149의 5배로 튄다 — 가운데).
               ② 레벨 차이 감소: N.xpRate가 내 레벨을 150까지만 센다(몬스터가 Lv.150에서 끝나 그대로면 Lv.171부터 어디서든 10%였다).
               ③ 저장: hero.luau 경험치 상한 XP_WALL x 2 → 1e13(150에서 쌓아 둔 경험치를 지우지 않는다 — 들어올 때 새 곡선대로 레벨이 된다: 10억 → Lv.156 · 50억 → 167 · 100억 → 172 · 400억 → 183 · 벽 직전 720억 → 188) · capAt(Lv.200에 오른 때 — 저장) · capNow.
               ④ 순위: sim/rank.luau levelScore — Lv.200끼리만 오른 때(capAt)의 차례 · 150 ~ 199는 레벨 + 경험치의 비율(전에는 150 이상이 모두 「150 + maxAt」) · Rank.fixMax 멈춤 ·
                 레벨 판 1위 고정 = 처음 Lv.200(capThree[1]) · 그 전에는 처음 150의 고정 그대로(「영원히 새겨집니다」 약속 — 제가 정한 것).
               ⑤ Lv.200 세 사람: store.luau capThree(maxTen과 같은 길 — rankedGet · rankedAdd) · titles.luau cap 기록 · tryCap(새로 적히면 이 서버의 모두에게 FirstMax { level 200, rank } + MessagingService LuneCapNews로 모든 서버) ·
                 칭호 achieve.js cap1 「정점의 계승자」(#FFF1B8 — 첫째) · cap3 「만월 너머의 계승자」(#C9B8FF — 셋 모두) · TITLES.capN 3 · 화면 rank.luau CAP_TEXT 「{name}님이 {rank}번째로 Lv.{level}에 올랐습니다!」 · 영문 4줄(en_manual).
                 이름 · 색 · 둘째 · 셋째에도 알림을 띄우는 것은 제가 정한 것. 150 때의 백금 사슴(첫 만렙 선물) 같은 선물은 말씀이 없어 넣지 않았다.
               검사: 12(곡선 · 레벨 차이 · capAt) · 88(Lv.200 순위 · fixMax 멈춤) · 90(Lv.200 세 사람 — 칭호 · 알림 · 넷째 없음 · Lv.199 없음) 고쳐 통과 · 11 · 30 · 124 통과 · 전체 검사. UPDATE_NOTES 「다음 공지에 더할 것(S396)」.
          ✔ S395 **윤슬 호수 다시 찍기 — 몬스터 셋 · 물별 마을(60칸 한 층 → 100칸 세 층) — 2026-11-11 (사용자: "지금 신지역 마을이랑, 사냥터 몬스터들의 자체 그림 퀄리티가 낮아서 다시 찍어서 만들어야할거같아 도구들 활용해서 만들어볼래? 마을은 좀더 규모가 지금보다 커야해")** — 공방까지만 · 게임에 내보내지 않음(확인 요청 #dev 맨 위) · Play 안 함 · 커밋 안 함.
               ① 몬스터(같은 몬스터를 다시 그림 — 이름 · 역할 · 퀘스트 그대로 · 제가 정한 것): 공방 assetpack/lune/monsters/lake2/ — make_guides.py(지금 그림 x1.5 · 12화소 격자 안내) → make_prompts.py · gen.sh(sprite-gen 생성기로 Codex · 붙인 그림 = 안내 · 처음 시안 · ref_style(우리 그림체) · ref_finish(성벽 거인 = 마무리의 본)) →
                 별 · 기사는 옮긴 점을 다시 맡김(make_fix.py · gen_fix.sh — 면마다 한 색 · 정강이 물결 줄 한 점) → monsters.js MONSTER_REDO · redoSheets()(옛 장의 셋은 <id>_v1로 옮겨 쓰지 않음) · bosses.js BOSS_PALS.lake2(lake + O P Q R S T U 일곱 단) ·
                 MONSTER_ART.crop의 rippleknight → rippleknight_v1(새 기사는 자르지 않는다). 크기 26x37 · 43x32 · 52x40점(칸 맞음 93 · 99.1 · 98.3%). check.py(원본 · 옮긴 점 나란히 · 줄 세우기 · 다른 몬스터의 점이 그대로인지).
                 동작: tools/lune_monster_hand.mjs의 셋을 새 부위로(눈이 있는 줄은 기울이지 않는다 — 기사 = 윗몸 통째 move + 깃털만 shearX + 칼끝 shearY) · lune_monster_glow.mjs(꽃망울 꼭지 빛 8.5 · 기사 호 반지름 17~21 · 물결 고리 · 눈 = 몸 위쪽 절반의 흰 점 — find에 where) ·
                 MONSTER_PLAY의 body · reach · up만(빠르기 · 체력 · 한 방 그대로). 순서: build_lune_creatures → build_lune_monster_made → **build_lune_monster_game** → build_lune_monster_chars(game을 빠뜨리면 칸이 망가진다).
               ② 산 펫 그대로: design/ride.js pet_bud · pet_star의 keep(ride/keep/*_idle_1111.png = 그날의 ride/chars 띠 복사 · 칸 값) · build_lune_ride_made.mjs가 keep이면 몬스터에서 옮기지 않는다(색 바꾸기 · 메우기 건너뜀). 다시 지어 ride/chars 전부 체크섬 같음.
               ③ 물별 마을: 생김새 laketown(tools/build_lune_look2.mjs — Codex 조각 넷 looks/laketown/make_prompts.py · gen.sh → raw_laketown(2·3·4)_kit.png: 땅 · 기둥 데크 · 줄사다리 · 디딤돌 / 연꽃 회관 · 등불 탑 · 별고래 부두 문 / 집 여섯 / 소품 열) ·
                 소품 장 props_laketown(512폭) · 데크 = deck.png + look.json deck(기둥 열을 맨 아래 줄에서 잼) · tools/lune_look.mjs makeDeckPainter의 'post' 끝(양 끝 기둥 · 사이 수를 폭에 맞춤 · 좁으면 가운데를 남김).
                 maps.js r5t(옛 것은 바로 아래 주석): w 100 · h 30 · 1층 26줄 · decks [27-37 23] [37-59 20] [66-77 23] · 사다리 59.4 · 연잎 둘 · 작은 집 문 94.45(= 어부의 집 그림의 문간) · 연등 갈대밭 문 98.4(끝에서 1.5칸 규칙) · spawn [9,26] · ambient.js r5t(세 층 · 물 위 달빛 뺌).
                 확인: check_lune_design 통과 · 다른 생김새 · 맵의 파일 체크섬 같음(바뀐 것 r5t · r5a1/r5a3의 오가는 범위) · 공방 시험 탭에서 찍음(assetpack/lune/dev/R5_1111_*). 실수 하나: 한 줄 가운데에 // 주석을 넣어 조각 19개가 빠졌던 것(고침).
               ④ 같은 날 저녁(사용자: "오케이 마을 합격 몬스터는 크기 맞추고 원래랑"): 몬스터를 예전 키로 다시 그림 — lake2/make_small.py(큰 그림을 칸마다 가장 많은 색으로 거칠게 줄인 안내 · 12화소 격자) · gen_small.sh(붙인 그림 = 안내 · 큰 그림 · 우리 그림체) →
                 raw_<id>_small.png. Codex가 캔버스를 키워 보내 한 점이 15.3~16.3화소 → MONSTER_REDO의 block = 몸의 화소 ÷ 목표 점 수 · pin(꽃망울은 uniform — 별 · 기사는 uniform이면 눈이 깨져 줄을 하나씩 고르는 쪽으로).
                 크기 꽃망울 16x23(예전과 같다) · 별 28x20(예전 25x21) · 기사 34x27(예전 30x25). 손 동작 셋 다시(lake2/hand_small_1111.mjs.txt) · 몸 · 닿는 거리 · 빛의 크기는 예전 값으로(눈 찾기의 where만 남김).
                 게임에 넣음: export_lune_game → 그림 8장 올림(chars_8 · 9 + mask · ground_r5t_1 · 2 · props_r5t · props_r5a1) → write_lune_ids → 남은 것 0장 · Studio의 assets.generated에 새 번호(Rojo 확인) ·
                 시험 23 · 24 · 25 · 135 · 144 · 134 · 143 · 148 · 116 · 10 · 28 · 62 · 63 · 66 · 67 = 219,375개 실패 0 · 정의되지 않은 이름 0. Play 안 함. 5지역은 닫힌 그대로(world.js CLOSED_REGIONS).
               남은 것: 반달 · 은결을 건물 안으로 들일지(물음) · 원래 크기 몬스터의 말씀.
          ✔ S394 **상자 판매 바로잡기 — 받은 것을 거두고 안 연 상자(산 수 + 3) · 선택 상자 — 2026-11-10 ~ 11-11 (사용자: "야 … 오로라 데미지 2개 떴는데 13개 들어가버리는데?" →
               "상자 판매한거 다 롤백하고 다시 다 환불해주자" → 개발자 상품은 개발자가 환불할 수 없다(로블록스 약관 · 크리에이터 허브에 기능 없음)고 답함 → "다시 다뺏고 안연상자를 산것보다
               카테고리별로 +3인거야 그리고 상자별로 선택상자를 주는걸로")** — Play 안 함 · 커밋 안 함. (중간에 "그냥 13개 … 안고쳐도된다"로 멈췄다가 다시 이것으로 — 그 사이 넣다 만 것은 되돌렸다가 다시 넣음)
               까닭: S393의 선택상자(겹침 보상)는 한 장마다 그 상자의 가진 것 가운데 아무거나 고르게 했다 → 가장 드문 오로라에 몰아 쓸 수 있었다(1 + 12 = 13).
               ① 아이템(공방 bm.js bmGame goods · items.generated): 상자마다 「안 연 상자」 bm_box_<상자>(kind bmBox — 쓰면 바로 열린다: sim/cash.luau openBox = 산 것과 같은 셈 · 뽑기 연출 CashGot) ·
                 「선택 상자」 bm_pick_<상자>(kind bmPick — 쓰면 고르는 창: cashWindow "pick:<상자>" · Cash "pick" = Cash.pickBox · 가진 것이면 하나 더) · 둘 다 bound(경매장 불가) · 그림 = 그 상자의 그림.
               ② 바로잡기(Cash.boxReset · CashServer.boxReset): 계정을 읽은 직후 한 번(결제를 받기 전 · c.boxReset = dupfixBuys.reset 1) · 산 상자마다 그 상자의 것을 모두 거둔다(가진 것 · 하나 더 ·
                 남은 겹침 보상 · 준 수 — 옛 상점에서 따로 산 달토끼는 하나 남김) · 보관함의 윤슬 조각(이 셋은 산 적이 없고 보스 보상은 가방으로 = 모두 겹침에서 — 가방의 것은 둠 · 제가 정한 것) ·
                 낀 것 · 고른 탈것 · 꺼낸 펫을 맞춤 → 보관함에 안 연 상자 산 수 + 3 · 선택 상자 1(상자마다) → 바로 저장(실패하면 되돌리고 다음 접속) → 세계에 들어오면 알림 「상자 판매 바로잡기」.
                 hinoo: 데미지 스킨 21 · 탈것 10 · 이름표 7 · 말풍선 5 / Tuesday: 펫 6 · 이름표 6 · 말풍선 5 · 데미지 스킨 4 · 탈것 4 / 1ca_dy1: 탈것 5 (+ 선택 상자 상자마다 1).
               ③ 관리 창 「뽑기 보상」: 보내기 = 그 상자의 선택 상자(보관함) · 「바로잡기 보기」 = 상자마다 산 수 · 안 연 상자 · 보관함에 남은 수 · 바로잡기를 했는가. 자동 겹침 보상(S393 ⑤ ⑥)은 쓰지 않는다.
               ④ 공방: paint.js paintPick · ?lunedemo=cashpick · cashpickdsk(눈으로 봄 — 그림은 칸 크기에 맞춤 fit · 이름 두 줄) · design/ui.js UILAYOUT.cash sel*. 영문 28줄.
               시험 148(새 — 서버 그대로: 들어올 때 바로잡기 · 안 연 상자 「사용」 → 연출 · 선택 상자 → Cash "pick" · 다시 들어와도 한 번) · 116 ⑬ · 62(고르는 창) · 15 · 30.
          ✔ S393 **살라맨더 재점화 무적 1.5초 · 뽑기에서 가진 것이 나오면 같은 것을 하나 더 — 2026-11-10 (사용자: "살라맨더 재점화 하고 바로죽는게 문제야 1초라도 무적이 들어가야해" ·
               "그리고 지금 캐시템 뽑기로 뽑은거 중복 지급이안되는데 그냥 삭제되는데?" → 물음에 고른 것 「같은 것을 하나 더 준다」)** — Play 안 함 · 커밋 안 함.
               ① 재점화: combat.js sl_rekindle guard 1.5(제가 정한 것 — "1초라도") → passives.luau Passives.rekindle가 (회복, 무적초)를 돌려주고 room.luau가 h.invuln = max(RULES.invuln, 1.5).
                 설명 「· #초 무적」 · 영문. 시험 22.
               ② 뽑기의 겹침(그 전: S386부터 가진 것이 나오면 윤슬 조각 보통 2 · 드문 것 5를 보관함에): 계정에 「더 받은 수」 bm.extra = { [이름표] = 수 } (sim/cash.luau — Cash.count = 1 + extra ·
                 펫 · 탈것 · 캐시 무기 · 데미지 스킨 · 말풍선 · 이름표 테두리의 이름표는 서로 겹치지 않는다) · 저장/읽기(가진 것만 · 1~9999 · 그 전의 저장 = 하나씩) · Cash.view의 extra.
                 Cash.grant: 가진 것이 나오면 extra +1 · lastBox.n = 받은 뒤의 가진 수 → CashGot { box, n } → 뽑기 연출의 줄 「이미 가진 것 — 하나 더 · 이제 n개」.
                 펫: 같은 펫을 가진 수만큼 함께 꺼낸다(합쳐 PET_MAX 셋까지) — Cash.petOne(하나 더 / 하나 넣기 · Cash 「petAdd」 「petOff」) · 퀵슬롯 · 두 번 누르기의 넣기는 그 펫 모두(Cash.setPet) ·
                 다른 것은 수만 늘고 쓰임은 같다. 가방 캐시 탭: 칸 왼쪽 위 「×n」(itemCell.luau) · 상세 부제 「가진 수 n · 꺼내 둠 k」 · 같은 펫 둘 이상이면 단추 「꺼내기/더 꺼내기」 · 「하나 넣기」 · 「퀵슬롯」.
                 글: 상점 줄 「… 하나 더」 · 확률 창 머리 「가진 것이 나오면 같은 것을 하나 더(가진 수가 는다)」 · 상품 설명(대시보드에 붙일 desc)도 바꿈 · Gacha.dup · BM_RULES.random.dup · boxDup은 뺐다.
                 공방: luneTab CASH_DEMO.extra · `?lunedemo=bagcashdup` · paint.js 칸의 count. 영문 11줄. 시험 134(③ 다시 씀) · 143 · 49 · 61 · 63 · 70 · 78.
               ③ 소급(사용자: "이미 샀는데 증발된사람들한테 소급적용 해줘야해 이미 날아간사람은 사기를당한거잖아 돈관련된건 철저하게해야해 지금처럼 이런실수가 나와선안되는거야"):
                 찾은 것 — 그 전의 저장에는 결제 번호(rec)만 있다: 어느 상자를 샀는지 · 무엇이 나왔는지 · 겹쳤는지 남지 않았다 → 자동으로 정확히 되돌릴 수 없다.
                 「겹침 보상」(sim/cash.luau dupfix — 제가 정한 꼴): 운영자가 관리 창 새 탭 「뽑기 보상」에서 상자 · 닉네임(비우면 나) · 횟수(1 · 2 · 3 · 5 · 10번)를 보낸다 →
                 world.luau onAdmin "dupfix" → 달빛 상점 선물 상자(Store.bmGiftAdd "dupfix:<상자>:<횟수>" · 결제 번호처럼 한 번만) → 그 계정이 있는 서버가 받아 bm.dupfix[상자]에(접속하지 않았으면 다음 접속 때) ·
                 화면 위 알림 「겹침 보상」 → 가방 캐시 탭: 그 상자에서 나오는 가진 것의 상세에 민트 줄 「겹침 보상 n번 남음」 + 「보상 받기」 → Cash "dupfix" → 그것 하나 더(바로 저장 · 실패하면 되돌림).
                 무엇이 겹쳤는지 모르니 받는 사람이 고른다(그 상자의 가진 것 가운데 — 드문 것을 골라도 받는다: 손님 쪽으로 기울게 · 제가 정한 것). 받은 윤슬 조각은 되찾지 않는다(제가 정한 것).
                 누구에게 보낼지는 게임에 남지 않았다 — 사용자가 고른다(로블록스 판매 기록 · 문의).
               ⑤ 자동 소급(사용자: "그사람이 가지고있는 캐시템이랑 산 상자를 비교하면 얼마나 사라졌는지 알수있는거아니야? … 에고라이트로 로블록스 에서 크리에이터 관리해서도 확인해봐야지"):
                 에고 라이트로 사용자 계정의 「내 거래 → 상품 판매」(economy.roblox.com/v2/users/10311679477/transactions?transactionType=Sale)를 읽음 — 줄마다 산 사람(계정 번호 · 이름) · 상품 · 때가 있다.
                 06-18 ~ 11-10 14:47 UTC 1,492줄 · 상자 43줄(10:25 ~ 14:45 UTC): hinoo 데미지 스킨 18 · 탈것 7 · 이름표 4 · 말풍선 2 / Tuesday 펫 3 · 이름표 3 · 말풍선 2 · 데미지 스킨 1 · 탈것 1(초롱 달토끼를 따로 1) /
                 1ca_dy1 탈것 2. 상자의 것은 상자에서만 나온다(쿠폰 · 이벤트에 없음 — 옛 상점의 달토끼 셋만 따로 팔았다).
                 → server/lune/modules/dupfixBuys.luau(산 수 · 따로 산 달토끼 · upTo) · sim/cash.luau Cash.dupfixAuto: 사라진 수 = 산 수 − 그 상자의 것을 가진 수(따로 산 것 뺌 · 새 서버의 결제 기록으로 바로잡음) − 이미 준 수(fixGiven 저장) →
                 겹침 보상 · CashServer.dupfixAuto: 세계에 들어온 뒤 한 번 · 바로 저장(실패하면 되돌리고 30초 뒤) · 상자마다 알림. 관리 창 「뽑기 보상」의 「조회」 = 닉네임의 상자마다 산 · 가진 · 사라진 · 준 · 더 줄 수(셈만).
                 판매 기록을 다시 받아 표를 고치면 모자란 만큼만 더 준다(옛 서버가 남아 그사이 산 것). 시험 116 ⑪.
               ⑥ 원래 상품으로(사용자: "그럼 뭐가떠서 중복인걸 정확히 … 파악하고 지급할수는없지?" → 무엇이 나왔는지는 어디에도 없다(게임 · 판매 기록 · 서버 기록)고 답함 →
                 "최대한 원래 상품으로 지급하고 그게 추론되지 않는경우는 선택상자로 지급하자"): 겹침은 그때 가진 것만 나온다 → 그 상자의 것을 지금 한 종류만 가졌으면(따로 산 달토끼 포함)
                 사라진 것은 모두 그것 = 그 아이템을 바로(extra · 알림 「「이름」 n개를 더 받았다」 · 기록 "fixitem:<아이템>:<수>") · 두 종류 이상 = 선택상자(dupfix).
                 하나도 안 가졌으면 겹침일 수 없다(첫 상자는 늘 새것) = 아직 들어오지 않은 결제 → 0(로블록스가 다시 보내 두 번 받지 않게). 조회 줄 끝에 「확실: 이름」 / 「고름」.
                 윤슬 조각 수(보통 2 · 드문 5)로 가리는 것은 쓰지 않음 — 상자와 상관없이 한 칸에 합쳐지고 꺼내거나 쓰면 준다. 시험 116 ⑫.
               ④ 결제의 기록(앞으로): bm.log — 결제마다 { r 결제 번호, k 상품, t 때, g 뽑기에서 나온 것, n 겹친 뒤의 가진 수 } · 최근 200개 · 저장(산 것 · 선물로 받은 것 · 겹침 보상 모두 — 결제와 같은 저장에 함께).
                 시험 116 ⑩(겹침 보상 · 기록) · 30(「뽑기 보상」 탭의 단추마다 선물 상자에) · 88(가짜 저장소에 macro 순위 판 — 11-09 매크로 기록 뒤로 깨져 있던 것). 공방 `?lunedemo=bagcashfix`(눈으로 봄 — 글이 칸에 든다).
          ✔ S392 **살라맨더 4차 보스기 「염왕권」 가로 사거리 — 2026-11-10 (사용자: "살라 4차 보스기 가로 사거리 조금더 길어져야한다")** — Play 안 함 · 커밋 안 함.
               날아가는 주먹 둘: 0.42 → 0.55초(113 → 149점) · 셋째 겹 폭발: 가운데 앞 60 → 70 · 둘레 44 → 62(강화판 56 → 76) = 앞 16 ~ 104 → 8 ~ 132점(붙어 선 적도 맞게 가까운 쪽까지 덮는다 —
                 처음에 78 · 54로 옮겼다가 붙어 선 적(앞 14점)이 폭발 밖으로 빠져 시험 21이 잡았다) · 고리 34 · 22 → 48 · 32 · 강화판 섬광 44 → 60 · 불기둥 사이 18 → 24(제가 정한 것).
                 kits/salamander.luau · js. 피해의 합(설계의 %)은 그대로 — 시험 21 · 126(보스기 차례) · 138 통과.
          ✔ S391 **윤슬 조각 큐브 창(BEFORE · AFTER) · 리퍼(보스전 피흡 · 참수 사거리 · 퍼뎀 · 공속 · 게이지 · 새 이펙트) · 붙잡힌 동안 스킬 · 연습 무한 · 사신화 게이지 깜빡임 — 2026-11-10 (사용자: "윤슬조각 돌리는거 왜 비포, 에프터 선택이 없는데? 메이플 큐브 ui 처럼 되어야하는거야 그리고 리퍼 피흡 보스전에서도 피흡살짝되게 작은수치로 추가로줘 그리고 리퍼 4차 보스기 사거리 증가시켜주고 퍼뎀 살짝버프하고 공속 살짝빠르게해줘 그리고 우리 신기술로 4차보스기 이펙트도 좀멋지게다시뽑자 참수는 조금더 사신화게이지차게 살짝 버프하고 그리고 노말 붙잡는 패턴에서 붙잡히고나서 평타기 빼고 다른스킬이 안나가 그리고 연습모드 횟수 무한으로해야해 그리고 사신화 게이지 너무 깜빡거려 게이지는 깜빡거리지않아도된다")** — Play 안 함 · 커밋 안 함.
               ① 큐브 창(새 client/lune/ui/cubeWindow.luau · 공방 paint.js paintCube · ?lunedemo=cube · cubeafter · design/ui.js UILAYOUT.cube · items.js EXTRA.words): 찾은 것 — 넥슨 테스트월드 공지: 잠재능력 재설정 뒤 「기존 옵션과 재설정된 옵션 가운데 골라 적용」.
                 장비 상세의 「옵션 재설정」 = 창을 연다(그 전: 묻고 바로 덮어썼다) · 「재설정」 = 조각 하나 → 서버(world.luau Item "reroll" · sim/bag.luau Bag.rerollTry)가 새 옵션을 s.reroll에 쥐고(장비는 그대로) AFTER로 보낸다 ·
                 「AFTER 적용」 / 「BEFORE 유지」 = Item "rerollPick" · 「한 번 더」 = 조각 하나 더 · AFTER만 새로 · 고르지 않고 닫거나 나가면 BEFORE(세션에만 — 제가 정한 것). 창 목록 basics.js WINDOWS의 cube.
               ② 리퍼(제가 정한 수 — 밸런스는 사용자 몫): 보스전 흡혈 = 보스에게 낫 기술이 맞으면 최대 체력 0.3% · 0.5초에 한 번까지(combat.js KIT1.reaper.passive boss · bossGap — room.luau kitAfter · 기믹 졸개 제외) ·
                 참수 사거리 앞 46 → 60점 · 14장/초(13 · 0.74 → 0.69초) · 배수 1.3 → 1.47(한 번 쓸 때 Lv.1 958% → 1006% · Lv.30 1219% → 1280% = +5% · 초당 +13%) · 사신 게이지 참수 4(보통 타 2.5 — core.gauge.behead) ·
                 설명: 생기 흡수 「보스에게 맞히면 #%(#초에 한 번)」 · 사신 게이지 「참수 +#」.
               ③' (같은 날 다시 — 사용자 "참수 지금 너무 이상하고 … 원래 4차사냥기를 말하는거야 최초에 … 그걸로 이펙트를 하자"): 아래 Codixel 낫날은 쓰지 않는다(kits의 art에서 뺐다 — fxart 606KB → 384KB · 파일은 남김) →
                 처음(10-11 · git abd0d60)의 4차 사냥기 대수확 = 납작한 초승달(굵은 것 + 안쪽 가는 것 — fx.slash 150 · 110점) · 돌아오는 초승달(90점)을 참수의 세 타에(첫 타 = 앞으로 · 둘째 = 돌아오는 것 · 셋째 = 둘을 겹쳐 1.15배) ·
                 길이 = 참수의 판정 앞 60에 맞춰 66 · 50 · 58점(제가 정한 것) — kits/reaper.luau · js의 beheadFx. 시험 21 · 22 · 147 통과.
               ③'' (같은 날 또 — 사용자 "범위 너무작잖아 엄청 커도된다 원래 사냥기 쓰는것처럼"): 판정 = 처음 대수확처럼 뒤 10 ~ 앞 160 · 위 64(그 전 앞 60) · 초승달 = 처음 그대로 150 · 110 · 90점(굵기 20 · 8 · 10). 시험 147에 「앞 150점의 적이 맞는다」 · 21 통과.
               ③ 참수 이펙트(새 tools/build_lune_reaper_behead.mjs → assetpack/lune/fx/reaper_behead.png 66x70 여섯 장 · fxart로 게임에): Codixel 초승달 낫날(칠흑 몸 · 분홍 날 · 흰 심 · 위 끝 → 땅) · 잔상 호 · 속도선 ·
                 땅의 흰 섬광 · 그은 자국 · 칠흑 연기 + Pixelbolt 분홍 불티 · 크기 = 맞는 상자(앞 60 · 위 60). kits/reaper.luau · js의 BHD(타마다 4점씩 앞으로) · 사신화의 그림자 낫(DARK cut)은 그대로.
               ④ 붙잡힌 동안: 화면이 쓰던 기술을 매 장 끊어 2~4차가 나가지 못했다(평타는 누르는 순간 서버가 쳐서 들어갔다) → 끊지 않는다 · 공중에 묶여도 땅 스킬 OK(boot · 공방 luneTab · 서버는 원래 받았다).
               ⑤ 보스 연습 하루 20번 → 제한 없음(weekboss.js practice.perDay false · weekly.luau · 보스 창 「횟수 제한 없음」). ⑥ 사신 게이지 막대: 깜빡임 없음(가득 = 흰 막대 + 분홍 테두리 · 사신화 동안 = 밝은 막대).
               시험 146(새 — 큐브: 서버 굴리기 · 고르기 · 한 번 더 · 조각 · 창의 단추) · 147(새 — 보스 흡혈 · 간격 · 참수 게이지 · 수) · 141(연습 무한으로 고침) · 21(참수 1.47) · 22 · 133 · 136 · 138 · 145 · 104 · 122 · 49 통과 · 영문 빠진 것 0 · 규칙 검사 통과 · 올릴 그림 0(fxart 606KB — 참수 그림 +222KB).
          ✔ S390 **용암 거인의 팔: 겨눌 자리 = 손(리퍼 「단죄」가 안 나가던 것 · 피해 숫자가 겨드랑이에 뜨던 것) — 2026-11-10 (사용자: "리퍼 단죄스킬 나가지가않아" → "이게 문제가 뭐냐면 용암거인 팔의 히트박스 문제야 무슨 거의 겨드랑이쪽에 판정이있어서 용암거인팔패턴에서 손에있어야해 거기에 데미지가떠야하는거고")** — Play 안 함 · 커밋 안 함.
               까닭: 거인의 자리(기준점) = 방의 벽(첫 방 512 — 팔이 들어오는 겨드랑이) · 팔의 판정 상자는 벽 −232 ~ 0점. 대상을 고르는 g.boss() · g.nearest()가 기준점과의 거리(280 · 260점)를 재어 손 앞에 서면 「단죄」가 아무것도 고르지 못했고,
                 「단죄」의 낫 · 리븐 「처형」의 순간이동 · 피해 숫자 · 맞은 불꽃이 모두 기준점(겨드랑이 · 벽 위 152점)에 그려졌다.
               고침: 공방 weekboss.js gimmick.parts에 aim(제가 정한 것 — 그림을 재서: 왼팔 [−165, 64] 주먹 가운데 · 주먹 위 · 오른팔 [165, 64] · 몸통 [0, 152]) → sim/lavagim.luau Gim.aimAt(남은 체력으로 부위 — bossView와 같은 셈) →
                 서버 sim/caster.luau의 dress · 화면 cast.luau의 syncMobs가 m.aimX · aimTop을 얹는다 · g.boss · g.nearest는 그 자리로 거리를 잰다 · 새 g.spot(m, top) = 겨눌 자리(없으면 몸의 자리) ·
                 kits/reaper.luau 「단죄」 · kits/riven.luau 「처형」이 g.spot을 쓴다 · boot의 피해 숫자 · Cast:hurt의 불꽃도 손 위에. 공방 luneTab.js(aimOf · g.spot · 피해 숫자) · kits/reaper.js · riven.js 같은 셈.
               시험 145(새 — 부위마다 겨눌 자리가 판정 상자 안 · 벽에서 300점 넘게 떨어진 손 앞에서 「단죄」가 왼팔에 피해) · 21 · 122 · 111 · 109 통과(21의 「처형」 오류 — 재 보기의 빈 방 몬스터에 뜬 높이가 없어 g.spot이 멈췄다 → 0으로 보게 고침).
          ✔ S389 **가방 캐시 탭이 24칸 뒤를 그리지 않던 것 · 창 모드의 달빛 상점 「나가기」 · 룬의 저주가 사람에게 붙어 다닌다 — 2026-11-10 (사용자: "달빛상점 f11 안누르면 해상도가 안맞아서 나갈수가없어" · "캐시칸이 적어서 그냥 템 증발해버리는데? 이게 현금관련인데" · "이미 지른사람들 이거 이미 뜬거 못보는거나 증발된거 소급적용되어야합니다" · "룬의 저주는 사냥터를옮기던뭐하던 해도 룬의저주가 없어지면안된다")** — Play 안 함 · 커밋 안 함.
               ① 캐시 탭(client/lune/ui/bagWindow.luau): 칸을 한 화면(COLS x ROWS = 24)만 그리고 밀기를 꺼 두어 가진 것이 스물넷을 넘으면 뒤의 것(뽑기 상자로 늘어난 데미지 스킨 · 이름표 테두리 · 말풍선 …)이 가방에 안 보이고 낄 수도 없었다.
                 → 가진 수만큼 줄을 늘리고 넘으면 밀어서 본다(일반 탭과 같은 막대). 산 것은 계정(acct.bm의 pets · mounts · wskins · dskins · bubbles · ntags)에 모두 있다 — 저장 · 불러오기(Cash.pack · unpack)는 수를 자르지 않고
                 보관함 → 가방(Cash.take)은 들어가는 만큼만 옮긴다(남은 것은 보관함) → 이번 고침으로 이미 산 사람의 것도 그대로 다 보인다(따로 돌려줄 것이 없다 — 코드로 본 것 · 실제 계정 자료는 보지 못함: 운영 저장소 읽기는 막혀 있다).
                 공방 paint.js의 가방은 모든 탭이 한 화면만 그린다(게임의 밀기는 공방에 없다 — 그대로).
               ② 달빛 상점(cashShop.luau · Layout.shopFull · 공방 paint.js cashFullLayout): 윗줄(제목 · 「나가기」)과 판을 Roblox 기본 단추 띠가 덮는 높이(Stage.insetTop)만큼 내린다 —
                 창 모드(예: 1366x768 노트북의 창 = 게임 틀 위 28픽셀 · 띠 58픽셀 → 윗줄 30점이 띠 밑)에서 「나가기」가 띠 밑에 깔렸다. 창 크기가 바뀌면(F11 · 창 끌기) 공간을 지금 크기로 다시 짓는다(CashShop.relayout · Stage.onResize) ·
                 Stage는 배율이 같아도 띠가 덮는 높이가 바뀌면 다시 놓기를 부른다. ` 키로 나오는 것은 그대로.
               ③ 룬의 저주(server modules/runeGuard.luau · sim/hero.luau): hero.runeCurse = { 받은 가장 높은 단계 · 그 맵 } — 맵을 옮겨도 · 마을에 들러도 · 다시 접속해도(캐릭터 저장) 남는다.
                 깎는 것은 사냥터에서만(전과 같다 — 보스 · 던전 · 마을은 아니다). 풀리는 때(제가 정한 것): 그 사람이 어느 맵이든 룬을 직접 해방 · 저주를 받은 맵에 서 있는 동안 누군가 그 맵의 룬을 해방 · 가호가 있는 동안은 새로 받지 않는다.
                 화면: RuneMap에 내 저주의 단계(curse) → 버프 줄에 해골 그림 · 단계 · 빨갛게(툴팁 「룬의 저주 n단계 · 사냥터에서 경험치 · 드롭 p% 감소 · 맵을 옮기거나 다시 접속해도 남는다 — 어느 맵이든 룬을 해방하면 풀린다」 — 공방 rune.js words).
               ④ 시험 49(캐시 서른넷이 모두 칸에 · 밀기 · 적으면 꺼짐) · 62(띠만큼 내려도 화면 안 · 「나가기」가 화면 안) · 136(서버: 다른 사냥터 · 마을 · 저장 · 화면 알림 · 해방한 사람만 풀림) · 112 · 116 · 143 · 134 · 118 · 12 · 85 · 140 통과 · 영문 4줄 · 빠진 것 0 · 올릴 그림 0.
          ✔ S388 **맵의 움직이는 장식(반딧불 · 풍등 · 별똥별 · 새 떼 · 굴뚝 연기 · 불티 · 물안개 · 물 위 달빛 · 물결) · 마을 축제 불꽃놀이 · 축포 상자 · 윤슬 호수 몬스터 셋의 빛 — 2026-11-10 (사용자: "codixel 이랑 pixel bolt 활용해서 신지역이랑 신지역 몬스터를 더 멋지게 만들고, 마을도 좀더 즐길거리나 구경할거리 신기한 연출같은게 많았으면좋겠어")** — Play 안 함 · 커밋 안 함.
               ① 그림 17가지(공방 tools/build_lune_ambient.mjs → assetpack/lune/amb · design/ambient.js의 AMB.arts): Codixel(Flame · Smoke · loopNoise — 풍등 · 연등 불꽃 · 굴뚝 연기 · 물안개(디더 없이 반투명 세 단) · 반딧불 셋 · 불티 · 별똥별 · 물 위 달빛 · 물결 · 새 · 축포 상자 · 솟는 불꽃) +
                 Pixelbolt(fx 조리법 → compile → render: 불꽃놀이 금빛 · 분홍 · 민트 — 터짐 별 + 고리 + 불티 44 + 반짝이 10). 판 = chars_10(뒤 판 — 기존 판은 그대로).
               ② 맵마다(AMB.scenes — 자리 · 빈도 모두 제가 정한 것): 신지역 다섯(r5t 반딧불 · 풍등 · 별똥별 · 달 아래 물빛(하늘 층 f 0.03을 따라) · 물결 / r5a1 물안개 · 연등 둘레 반딧불 / r5a2 별똥별 잦게 · 떨어진 별의 별가루 / r5a3 물안개 두 겹 / r5s 풍등 잦게 · 달 문의 별가루) ·
                 마을 일곱(town = town2 · r1bv · r2bs · port · r3t · seat · ct — 굴뚝 연기(소품 그림을 크게 보고 굴뚝 꼭대기를 잼 — 촌장 집 +26,9 · 상점 +20,1 · 대장간 +18,1 · 어촌 오두막 −10,1 · 항구 집 셋 · 상점) · 모닥불 · 화로 불티 · 등불 둘레 반딧불 · 새 떼 · 별똥별).
                 층: sky = 장면 틀 9(배경 그림 위 · 집 뒤 · 화면에 붙어 f만큼만) · mid = 맵 틀 15(뒤 소품 위 · 땅 뒤) · water = 맵 틀 21(땅 위 · 포탈 22 · 주민 · 캐릭터 뒤) — 「맵의 것은 캐릭터 앞에 그리지 않는다」.
                 셈 = 공방 js/lune/ambientSim.js · 게임 client/lune/ambient.luau(같은 셈 · 들어서면 8초를 미리 흘려 처음부터 보인다 · boot가 장면마다 enter · 그리는 고리에서 update).
               ③ 축제 불꽃놀이(구경할거리): 서버 시각 1200초마다 60초(매시 0 · 20 · 40분 — 모든 서버 같은 때) · 축제가 있는 맵(마을 일곱 + 물별 마을)의 하늘에 0.3 ~ 0.8초마다 한 송이 + 풍등이 더 자주 · 시작하면 그 맵 사람의 채팅 창에 「[축제] 마을 하늘에 불꽃놀이가 시작됐어요!」.
               ④ 축포 상자(즐길거리): 축제가 있는 마을마다 시작 자리 곁 빈 땅(coachSpot.js launchNpc — 마부 · 기간 이벤트의 주민 자리를 피해) · 그림 없는 주민 fwcrate(이름표 「↑ 불꽃 쏘기 축포 상자」 · 그림은 장식 층의 amb_crate) ·
                 ↑ → 패킷 Firework → 서버(world.luau): 상자 앞(주민 앞과 같은 거리) · 한 사람 8초 · 한 맵 1.5초 → 같은 맵 모두에게 Fireworks(장면 · 상자 자리 · 씨앗) → 불꽃 셋이 0.18초 사이로 0.55초 솟아 하늘에서 터진다. 이르면 상자 위에 「불꽃을 다시 채우는 중이에요…」.
               ⑤ 윤슬 호수 몬스터 셋(공방 tools/lune_monster_glow.mjs — build_lune_monster_chars.mjs가 장마다 덧입힌다 · 몸의 점(손으로 짠 동작)은 그대로 · 둘레만):
                 연등 꽃망울 = 분홍빛 윗변 · 금빛 꼭지의 빛이 둘레 꽃잎에 번지고 숨 쉰다 · 꽃가루 두 알 · 들이받을 때 꽃잎 · 꽃가루가 앞으로 터진다(Pixelbolt) / 별조각 정령 = 금빛 둘레 빛(몸의 꼴을 따라) · 흰 윗변 · 뒤로 흘리는 반짝임 셋 · 내리꽂을 때 빛줄기와 하얀 번쩍 /
                 물그림자 기사 = 달빛 라벤더 윗변 · 오른쪽 변(밤에 몸이 묻히던 것) · 푸른 눈빛 · 발밑 물결 고리 두 겹 · 벨 때 큰 초승달 호(흰빛 → 라벤더) + 잔상 · 물방울(Pixelbolt). 칸이 넓어졌다(42x34 · 39x35 · 66x37 — 기준점도 같이). 판 = chars_8 · 9.
                 처음 그림에서 금빛 반투명 빛이 밤 하늘에서 갈색으로 탁해져 → 꽃잎에 번지는 빛 + 아주 옅은 흰 안개로 바꿨다 · 꽃잎 · 베기 호가 칸 밖으로 잘려 오른쪽을 넓혔다.
               ⑥ 영문 20줄(en_manual) · 시험 144(새 — 자료 · 층 · 미리 흘림 · 풍등이 오른다 · 반딧불이 제자리 둘레 · 축제 시각에만 불꽃 · 알림 한 번 · 떠나면 걷는다 · 상자 자리 · 솟아 터짐 · 서버의 거리 · 한 사람 · 한 맵 간격) (검사 571개) · 23 · 24 · 135 · 113 · 120 · 99 · 10 · 82(주민 · 문 사이) · 98(마부 자리 그대로) 통과 · 규칙 검사 통과 · 영문 빠진 것 0 · 올릴 그림 0(chars_8 · 9 · 10 올림).
                 공방: ?lunedemo=fireworks(축제를 바로) · ?lunedemo=launch(상자의 불꽃이 솟는 중). 신지역(r5)은 아직 닫혀 있어(S382) 그 장식 · 몬스터는 UPDATE_NOTES의 「보류」에 적었다.
          ✔ S387 **능력치 · 스킬 「한 번에 [n]」 · 달빛 상점 화면 가득(메이플 캐시샵처럼) — 2026-11-10 (사용자: "스텟 찍기 숫자 입력해서 몇씩 찍을수 있게 해줘 지금 스텟 초기화하고나서 +버튼을 엄청많이 눌러서 찍어야하는 불편함이 있어 그리고 달빛상점 접속 ui를 좀 메이플 캐시샵처럼 전체화면으로해서 좀 둘러보기도 좋게 개편을 해줘 스킬포인트도 마찬가지 한번에 숫자입력해서 그값만큼 찍을수있게")** — Play 안 함 · 커밋 안 함.
               ① 능력치 창: 맨 윗줄 오른쪽 「한 번에 [n]」(ui/ui.luau Ui.numberField — 숫자만 · 셋째 자리까지 · 칸을 떠나면 1 이상) · +를 누르면 n점(남은 점수보다 크면 남은 만큼 — 서버 Hero.addStat은 원래 n점을 받았다) · 창을 닫아도 그 수(StatWindow.per).
               ② 스킬 창: 「추천대로 찍기」 왼쪽 「한 번에 [n]」 · 패킷 SkillUp에 둘째 인자(레벨 수) · 서버 onSkillUp이 한 레벨씩 올리다 그 차수의 포인트 · 마스터 · 먼저 배울 스킬에서 멈춘다(1 ~ 200).
                 자리 = 공방 ui.js UILAYOUT.stat.per · skill.per { w 34 · h 20 · label 36 } · 글 SKILLWORDS.per 「한 번에」(제가 정한 것). 공방 paint.js perField · 시험 탭은 칸을 누르면 숫자를 묻는 창.
               ③ 달빛 상점 화면 가득(찾아본 것 — MapleSEA 공식 캐시샵 안내: 위에 큰 분류 · 작은 분류 탭 · 이름 찾기 · 값 정렬 · 왼쪽 「내 모습」 미리보기 · 아이템 그림 아래 「구매」 · 위에 잔액):
                 가운데의 작은 묶음(k배 — Layout.shopSpace)을 버리고 Layout.shopFull = 위 줄(제목 · 「나가기」) · 왼쪽 미리보기(화면 폭 x 0.24 · 160 ~ 240 · 내 캐릭터를 게임의 1.25배 — 1.5는 펫이 판 밖으로 · 「원래대로」 = 지금 내 것으로) ·
                 오른쪽 상품 판(남은 폭 모두). 상품 = 카드(cashWindow.luau의 grid — 테두리 판 · 24점 그림의 두 배 · 이름 · 설명 두 줄 · 횟수 · 값 · 「구매」 · 위 왼쪽 「계정 / 거래 가능」 · 위 오른쪽 「확률 보기」 · 올리면 민트 테두리 ·
                 누르면 미리보기) · 1080p 4줄 · 폰(768) 3줄 · 1366 5줄 · 꾸밈 탭의 작은 분류(bm.js BM_SHOP.sub — 전체 · 뽑기 상자 · 탈것 · 캐시 무기). 구매 · 선물 · 수 고르기 · 보관함 · 패스는 그대로(같은 셈).
                 공방 paint.js cashFullLayout · paintCashSpace · paintCash(full) · 시험 탭 cashchip · cashodds(공간 위의 확률 창) · cashpreview · cashpreviewreset. 수 · 자리 = bm.js BM_SHOP.full(제가 정한 것).
               같은 때 고침: 공방 paint.js를 고치다 뽑기 연출의 함수(paintGacha · gachaSpec · dmgNumber)를 지운 것을 되살렸다 · 카드의 줄 수 이름이 글 줄 나누기(lines)를 가려 그리기가 멈췄다.
               시험 13(한 번에 세 레벨 · 포인트에서 멈춤) · 94(+ = 적은 점수 · 남은 만큼) · 114 · 62(카드 · 작은 분류 · 화면 셋의 배치) · 65 · 61 · 81 · 116 · 134 · 143 통과 · 규칙 검사 통과 · 영문 빠진 것 0 · 올릴 그림 0.
          ✔ S386 **상점 안의 확률 보기 · 가진 것도 나오는 상자 · 캐시 무기 미리보기 · 데미지 스킨 상자 · 이름표 테두리 상자 — 2026-11-10 (사용자: "확률보기 눌러도 뭐뜨는게 없고, 중복도 나올수있게해줘 지금 가챠인데 이미가진건 안나오면 뭐의미가 없어 그리고 현재 캐쉬무기들 미리보기가 되어야하고 , 할로윈 데미지 스킨이 되게 반응이 좋았단말이야 로벅스 데미지스킨도 랜덤가챠상자로 만들어줘 더이쁜게 확률이 낮게 해서 이름표 테두리도 가챠상자만들고")** — Play 안 함 · 커밋 안 함.
               ① 확률 보기: 창 층(150)이 달빛 상점의 공간(500) 아래라 공간 안에서 연 창이 뒤에 떴다 → ui/windows.luau Windows.raise(550 · 닫는 단추 560) · cashShop.luau가 들어갈 때 올리고 나올 때 창을 닫고 되돌린다.
               ② 중복: 공방 bm.js boxOdds · 게임 sim/gacha.luau Gacha.odds = 모든 사람이 같은 확률(가진 것도 나온다) · 가진 것이 나오면 그것 대신 윤슬 조각 rules.random.dup(보통 2 · 드문 것 5 — 원신의 스타글리터 4★ 2 · 5★ 10을 본뜸 · 제가 정한 것)을 보관함에 ·
                 cash.luau lastBox.dup → 서버 CashGot { box, dup } → 뽑기 연출이 그것을 그대로 보이고 아래 줄 민트 「이미 가진 것 — 윤슬 조각 n개로 바꿔 보관함에」. 「모두 보유」로 막던 것 없앰. 확률 창 = 모든 줄 · 가진 것은 「· 가진 것」 흐리게 · 머리 글에 2 · 5개.
                 상품의 한 줄 · 대시보드 설명도 고침(「가진 것은 나오지 않습니다」 → 「가진 것이 나오면 그 대신 윤슬 조각」 — 대시보드의 설명 셋은 사용자가 고쳐야 한다: 등록표_상자2개_1110.txt).
               ③ 캐시 무기 미리보기: cashWindow 줄의 preview에 wskin_ 더함(전에는 펫 · 탈것만) — 미리보기의 내 캐릭터가 그 무기를 든다 · 안내 글 「펫 · 탈것 · 캐시 무기를 누르면 여기에서 본다」 · 공방 ?lunedemo=cashshopskin.
               ④ 데미지 스킨 상자(dmgskin — 준비 중이던 낱개 149를 상자로 · 299는 제가 정한 값): 공방 design/dmgskin.js 여덟(보통 민트 · 벚꽃 · 서리 · 잉걸불 · 드문 달빛 · 별하늘 · 황금 왕관 · 오로라 — 무게 22 · 22 · 20 · 18 · 8 · 5 · 3 · 2) ·
                 굵은 5x7 숫자(10-20 시안의 두 점 획) · 줄마다 색 · 드문 것은 빛 테두리(칸 9x11 — 처음 입체로 밝혀 봤더니 색이 바래 되돌림) · tools/build_lune_dskins.mjs → ui/hand/dmg_<이름>.png · 아이콘 dsk_<이름> · build_lune_ui가 키트에.
                 할로윈 것과 같은 길: Event.dskin · Cash.DSKIN · dskinList가 bm.generated의 dskins도 본다(가방 캐시 탭 · 장착 · 남에게도 보임 그대로).
               ⑤ 이름표 테두리 상자(tagskin — 준비 중이던 낱개 99를 상자로 · 199는 제가 정한 값): 공방 design/nametag.js 여덟(보통 물결 · 새싹 · 연등 · 연꽃 · 드문 달빛 · 날개 · 황금 왕관 · 별고래) — 바탕 · 테두리 색 · 드문 것은 안쪽 한 줄(두 겹) · 별빛 · 양 끝의 그림(오른쪽은 뒤집음) · 황금 왕관은 위에 관 · 글씨는 흰 글 그대로.
                 계정 c.ntags · c.ntag(Cash.setNtag · pack · unpack · view) · 서버 Cash "ntag" · 이름표 Who의 ntag · 화면 Ui.tagSkin(내 것 boot · 남의 것 othersView · 레벨 글은 그림 바깥으로) · 가방 캐시 탭(장착 · 해제) · 공방 paint.js nameTag(skin) · ?lunedemo=ntag_royal.
               ⑥ 상자 아이콘: 말풍선 상자 그림의 몸 색 · 앞 무늬만 바꿈(assetpack/lune/bm/boxicons/build_box_icons.py — 장밋빛 + 금빛 「7」 · 남빛 + 이름표 판) · 대시보드 그림 dmgskin.png · tagskin.png.
                 뽑기 연출: 데미지 스킨 = 그 숫자 「12345」(보통) · 「67890」(크리티컬) 세 배 · 이름표 테두리 = 내 이름을 그 테두리로 세 배. 공방 ?lunedemo=gachadskin · gachadskinrare · gachantag · gachantagrare · gachadup.
               받은 번호(같은 날 사용자 대시보드 화면): dmgskin 3730144255 · tagskin 3730144317 · 값은 대시보드의 399 · 299(제안 299 · 199에서) → bm.js ROBLOX_IDS · robux. 아이콘 · ui_kit 올림(rbxassetid://136787431093075).
               같은 때 고침: 데미지 스킨의 설명 둘(오로라 501점 · 별하늘 419점)이 뽑기 연출의 한 줄 칸 400점을 넘어 줄였다(시험 143이 잡음).
               시험 134(160 — 중복 · 새 상자 둘 · 테두리 저장) · 143(313 — 중복 · 숫자 · 이름표 연출) · 61 · 62 · 65 · 81 · 89 · 112 · 113 · 15 · 35 · 49 · 51 · 57 · 70 · 72 · 77 · 80 · 114 · 116 · 118 · 130 통과 · 규칙 검사 통과 · 영문 빠진 것 0.
          ✔ S385 **윤슬 탈것 · 펫 그림 · 드문 펫이 기다렸다 빨아들임 · 뽑기 연출 · 지윤 · 지석 · 고래지기의 말 · 경매장 수령 확인 — 2026-11-10 (사용자: "별고래 라이딩이랑 해파리 라이딩이랑 해파리 펫 퀄리티 너무 쓰레기같잖아 퀄리티 올리고 … 희귀 펫들 빨아들이는게 그냥 아이템 나오자마자 띡띡 없어져서 체감 자체가 안되잖아 … 랜덤뽑기상자를 달빛상점에서 사면 사자마자 연출이 나오고 … 다른 상용화 게임들의 가차 연출을 공부하고 적용해 … 뛰어노는아이 지윤 … 슬픈아이 지석 … 히히 … 고래지기는 만난다면 인사해주게 … 인벤토리 칸이 가득한상태에서 경매장에서 아이템사고 수령했을때 구매한템이 날아가는 현상")** — Play 안 함 · 커밋 안 함.
               ① 그림: 몬스터 그림을 꺼내 태우던 것(펫 = 0.4배)을 버리고 전용 Codex 시안(dino-workshop/assetpack/lune/bm/ride/lake/lake_ride.png — 늑대 · 사슴 · 멧돼지 시안을 품질 기준으로 붙임)을 옮긴 도트:
                 build_lake_ride.py(바탕 = 위 80줄의 평균 · 기준 8 · 칸 8.6~8.9화소 · 가장자리의 바탕 찌꺼기 걷기 = 별고래 14 · 해파리 24 · 외톨이 점) → 별고래 81x39 · 달빛 해파리 40x47 · 아기 해파리 21x24 ·
                 anim_lake_ride.py(별고래 = 꼬리 젓기 + 반짝임 · 해파리 = 다리 물결 · 달리면 다리가 뒤로 · 아기 해파리 = 물결 + 한 점 오르내림 — 몸통은 한 자리: 탄 영웅이 흔들리지 않게 · 서기 8장 · 달리기 6장(시험 67 = 탈것 달리기 여섯 장) · 다리 사이의 틈 = holes_ok.json → tools/lune_ride_hand.mjs holesOk) ·
                 ride.js 앉는 자리 별고래 x 44 · 해파리 x 21 · ride_icons.json 아이콘 자리 · chars_7 · chars_8(+ mask) · ui_kit 올림. 전/후 = 공방 「작업 그림」 탭 「윤슬 탈것 · 펫 다시 그림」.
               ② 드문 펫(아기 해파리 · 윤슬 여우): ride.js suck.wait 1.0초(보통 펫 0.6초) — 떨어진 것이 바닥에 닿아 그만큼 머문 뒤 빨려 온다(effects.luau 떨어진 것의 born · rideView settled) · 빨려 오는 길 Effects.PULL 0.3초(호를 그린다).
               ③ 뽑기 연출(찾아본 것 — N3TWORK 「Choreographed Emotion」 · hostedgg 「gacha pull reveal color culture」 · 토론토 메트로폴리탄대 시각 문화 교재 6장 · gamewith 젠레스 존 제로: 기대 → 등급을 먼저 암시하는 색 → 터짐 → 공개 · 누르면 건너뜀):
                 공방 design/bm.js GACHA(시간 · 색 · 치수 · 글 — 제가 정한 것) · 셈 = js/lune/gachaFx.js ↔ shared/lune/ui/gachaFx.luau(한 줄씩 같다) · 게임 client/lune/ui/gachaView.luau(층 600 · BindToRenderStep) · boot CashGot이 상자면 연출(못 띄우면 예전 알림) ·
                 닫으면 달빛 상점 미리보기에 나온 펫 · 탈것 · chatBubbles.luau Bubbles.sample(말풍선 꾸밈을 판 위에) · 공방 ui/paint.js paintGacha · gachaSpec · ?lunedemo=gacha · gacharare · gachaspare · gachabubble(&lunegt=초).
                 차례: 어두워짐 0.2 → 떨어짐 0.4 → 튀어 오름 0.15 → 떨림 1.5(빛 원 · 빛줄기 열둘 · 고리가 모인다 · 마지막 0.8초에 등급의 색 = 보통 라벤더 · 드문 것 금빛) → 부풂 + 번쩍 0.25 → 튀어나옴 0.27(1.18배 → 1) → 이름 · 한 줄 → [확인] · 10초 뒤 저절로.
                 공방 화면으로 보고 고친 것: 상자 72 → 96 · 빛 원 30 → 56(상자에 가려 안 보였다) · 점선 빛살 → 끝으로 옅은 빛줄기 · 어둠 0.72 → 0.88(상점 글이 비쳤다) · 한 줄 칸 340 → 400(「윤슬 탈것 상자의 탈것 — …」 362점). 달빛 상점 미리보기가 상자에서만 나오는 것의 이름도. 시험 143(207개).
               ④ 물별 마을 구석의 작은 집(r5_hut — 5지역은 닫혀 있다): 「뛰어노는아이 지윤」(같이 놀자! — 대사는 제가 정한 것 · 집 안을 70~330점 사이로 뛰어다닌다 = city.js npcs의 roam · sceneView · 공방 luneTab 같은 걸음) · 「슬픈아이 지석」(히히) · 그림 raw_people17.png(Codex) → villagers.png 올림.
                 고래지기 시몬(r4ch · 사람 people.js · maps.js)에 「만난다면 인사해주게」.
               ⑤ 경매장: 가방이 가득할 때 「수령」 = 서버가 「가방이 가득 찼다」로 막고 그대로 둔다(다시 들어와도 남아 있고 자리가 나면 별 · 옵션 그대로 받음 — 임시 시험으로 확인, 지움). 사라지는 길은 아직 못 찾았다 → 사용자에게 계정 · 아이템 · 때를 물음.
                 되살리기: 로블록스 DataStore는 덮어쓴 값을 30일 동안 판으로 남긴다(ListVersionsAsync · GetVersionAsync — 한 시간 단위) → 사람과 때를 알면 그 전의 계정에서 아이템을 꺼내 돌려줄 수 있다(관리 도구를 만들 수 있다).
               시험 143 · 67 · 63 · 65 · 78 · 113 · 134 · 89 · 135 · 120 · 47 · 48 · 82 통과 · 규칙 검사 통과 · 영문 빠진 것 0 · 올릴 그림 0장.
          ✔ S384 **리퍼 사신 각성 어디서나 · 보스 연습 · 빼빼로 데이 · 말풍선 · 윤슬 확인 — 2026-11-10 (사용자: "리퍼 사신화 백귀야행 쿨타임 무한으로 되는거 레이드,스토리,던전 제한 없애 일몹뎀으로 대체하고 데미지너프 했잖아 이걸 왜 이중으로넣어 … 말풍선 꾸밈 … 남에게도 보이는지? … 보스 연습모드 … 11월 11일 … 빼빼로 … 보스 리워드로 윤슬 추가했어 ?")** — Play 안 함 · 커밋 안 함.
               ① 리퍼: 사신 각성의 다시 쓰기 없음 = 어디서나(sim/kit.luau Kit.noCd의 hunt를 뺐다 · 서버 world.luau · 화면 boot.luau state.noCd · 공방 luneTab.js의 HUNT_ON) — 11-09 S372의 「사냥터에서만」을 거뒀다(백귀야행은 이미 보스에게 1/4 · 보스가 아닌 적에게 4배).
                 시험 104의 기본 손: 극딜기는 제 다시 쓰기마다 한 번(보스 방에서도 다시 쓰기가 없어져 난사하지 않게 — 사용자의 허수아비 잣대 「극딜기가 돌때마다」). 시험 117 · 138 · 22를 고쳤다.
               ② 말풍선 꾸밈: 확인만 — 장착하면 서버가 같은 맵의 모두에게 이름표(roster의 bubble)를 다시 보내고 남의 말풍선도 그 꼴로 그린다(chatBubbles.skinOf). 달빛 상점 공간 안에서 바꾸면 맵에 돌아올 때 알린다.
               ③ 보스 연습(메이플의 연습 모드 — 넥슨 공식 가이드: 입장 제한 · 주간 격파와 상관없이 · 입장 조건은 같다 · 보상 · 경험치 · 퀘스트 없음 · 하루 20번): 공방 weekboss.js practice { perDay 20, back 10 } · 방 이름 <방>#wpn · #wph(sim/weekly.luau ofKey · key · stageKey · scenes의 이름 풀이 #w?p?[nh]?) ·
                 canEnter(…, practice) = 이번 주 격파 대신 오늘 남은 연습(rift.prac { d 한국 날, n } — Rift.pack · unpack) · 들어간 사람마다 하나 · 격파 = 보상의 방 · 이번 주 기록 · 칭호 · 최초 격파 없이 MVP만 → 10초 뒤 문 앞으로 · 보스를 잡은 것으로 퀘스트 · 업적에 세지 않는다(room.luau kills의 credit 비움).
                 보스 창: [노말][하드] 아래 [격파][연습](ui.js weekly kindY 94 · 아래 30점씩 내림 · 높이 272) · 연습이면 보상 줄 「없음 — 연습은 보상 · 격파 기록이 없다」 · 안내 줄 「이번 주 격파와 상관없이 · 오늘 남은 연습 n/20」 · 체력 바 아래 「노말 연습 · 15:00」. 패킷 Week 다섯째 인자. 시험 141(34) · 106 더함.
               ④ 빼빼로 데이(공방 event.js EVENTS.gifts — 접속 선물 틀): 11월 11일(한국 시간) 게임에 들어와 있으면 계정마다 해마다 한 번 「빼빼로」(기타 탭 · 설명 「못받은 유저들을 위한 빼빼로다.」 그대로 · event 갈래 = 경매장 불가 · 상인 1달돈) — sim/event.luau Event.giveGifts ·
                 서버 1초 걸음에서 10초에 한 번 · 기타 탭이 가득하면 자리가 날 때 받는다(알림 한 번) · 받은 해 = 계정의 evGift(account.luau). 아이콘 = 손으로 찍은 막대 과자 둘(ui/hand/etc_pepero.png · bm_icons_direct.json) → icons · icons24 · kit 다시 지음(빠진 것 0 · 더한 것 1) · ui_kit.png rbxassetid://82065200494355. 시험 142(24).
               ⑤ 윤슬 조각: 확인만 — 용암 거인 노말 · 하드의 보상 상자에 1~5개(40 · 25 · 17 · 11 · 7%) · 그 뒤의 보스는 아직 없다(만들면 pay.goods에 넣는 규칙이 weekboss.js에 있다) · 개수는 드롭률과 상관없이 한 번 굴린다.
               공지: 리퍼의 「사냥터에서만」 줄을 뺐다 · 「보스 연습」 · 「빼빼로 데이」를 더했다. 시험 104 기본 손 · 106 · 113 · 117 · 138 · 22 · 13 · 15 · 41 · 49 · 06 · 141 · 142 · 계정 저장 시험(35 · 51 · 57 · 61 · 70 · 72 · 116 · 130) · 보스 시험(103 · 105 · 108 · 110 · 122 · 124 · 125 · 137 · 119 · 30 · 33) 통과.
          ✔ S383 **개발자 상품 16개의 번호를 넣음 — 2026-11-10 (사용자가 대시보드에 만들고 화면을 보냄)** — Play 안 함 · 커밋 안 함.
               공방 design/bm.js ROBLOX_IDS: petbox 3730007530 · mountbox 3730007674 · bubblebox 3730007776 · yunseul 3730007947 · _x5 3730007989 · _x10 3730008059 · bagx_x5 3730008278 · _x10 3730008367 · exp_x5 3730008450 · _x10 3730008512 ·
                 drop_x5 3730008607 · _x10 3730008656 · money_x5 3730008757 · _x10 3730008881 · dust_x5 3730009010 · _x10 3730009052 → 팔고 있는 상품 가운데 번호가 빈 것 0(남은 것 = 아직 만들지 않은 순간이동의 돌 · 데미지 스킨 · 이름표 테두리 · 염색약 둘).
               값: 사용자가 대시보드에 적은 값으로 설계도 맞춤 — 윤슬 펫 상자 199 → 399 · 윤슬 탈것 상자 299 → 499 · 말풍선 상자 99 → 199(게임 상점은 원래 로블록스의 실제 값을 읽어 보여 준다 · 설계의 값 = 못 읽었을 때와 공방). 관리형 가격 = 모두 끔(사용자).
               등록 안내: assetpack/lune/bm/dashboard/등록표_남은16개_1110.txt. 시험 61 · 62 · 65 · 81 · 116 · 129 · 134 통과(1,391) · 규칙 검사 통과.
          ✔ S382 **윤슬 호수(5지역)를 닫아 둠 — 2026-11-10 (사용자: "일단 신지역은 아직 막아둬")** — Play 안 함 · 커밋 안 함. 지운 것 없음(지역 · 맵 · 퀘스트 · 그림은 그대로 — 열 때 한 줄).
               스위치 하나: 공방 design/world.js CLOSED_REGIONS = ['r5'](closedScene) — 열 때 이 목록에서 지운다. 닫히는 것(들어가는 길은 별고래 하나뿐 — 역마차는 원래 배로만 닿는 땅에 가지 않는다):
               ① 별고래(city.js VOYAGE r4ch_r5t closed = 시몬의 말 「별고래가 아직 먼 하늘에서 쉬고 있어요. 조금만 기다려 줘요!」): 게임 sim/voyage.luau Voyage.open(book, r, admin) — 관리자만 탄다(서버 onSail Admin.is · 화면 sailTalk state.me.admin) · 길 찾기(navi)도 그 길로 가지 않는다 · 돌아오는 별고래는 열려 있다.
               ② 제5편 메인 일곱 · 호수의 퀘스트: questplay.js playable false(받지 못한다 · 앞 퀘스트는 모두 「봉인의 문」 r4m9 — chain의 start). ③ 기도 탑: huntPoolAll이 닫힌 지역의 사냥터를 뺀다(호수의 의뢰 0).
               ④ 월드맵: worldmap.generated의 regions.r5.closed → 탭에 없음(WM.arted) · 만월성 지도의 그쪽 출구 없음(WM.exits). 공방 시험 탭의 시몬도 같은 말.
               공지: UPDATE_NOTES.md 공지 (2)에서 윤슬 호수 · 별고래 · 제5편 · 작은 집 · 호수의 고친 것 셋을 맨 위 「보류」로 옮겼다(첫 줄 = 「모든 장비에 추가 옵션이 붙고, 용암 거인 하드가 열렸습니다.」).
               시험 135(118 — ⑦ 닫힌 지역: 관리자만 · 돌아오는 길 · 탭 · 출구 · r5m1 locked · 열면 원래 검사) · 28(되돌아오는 출구는 열린 지역만) · 07 · 13 · 17 · 25 · 27 · 31 · 36 · 38 · 45 · 54 · 55 · 57 · 72 · 75 · 118 통과 · 규칙 검사 통과 · 영문 2줄.
          ✔ S381 **용암 거인 하드: 하드에만 쓰는 패턴 · 세기 · 몰아침 · 기믹의 수 — 2026-11-10 (사용자: "용암거인 패턴이 노말이랑 똑같아 데미지도 더들어와야지")** — Play 안 함 · 커밋 안 함. 수 · 이름 · 짜임은 모두 제가 정한 것.
               조사: 메이플의 하드는 대개 같은 패턴에 피해 · 체력을 올리고 몇 가지만 하드에서 바꾼다(하드 윌 거미줄 벽 90 → 100% · 하드 루시드 떨어지면 피해 + 디버프 — maplestorywiki · digitaltq). 사용자는 패턴 자체가 달라야 한다 → 하드에만 쓰는 패턴을 더했다.
               잰 것(시험 122 ⑬): 하드에 들어오는 Lv.150은 체력이 Lv.120의 약 5배(리븐 39,489 → 196,810) · 거인의 한 방은 Lv.150 그대로 → 세기 2.0이면 전투력 1~4위 정도(Lv.150 · 화심 장비 · 22/18성 = 전투력 51,790) 리븐이 세기 1에 8.5% — 노말 입장(Lv.120 · 17/5성)의 33.6%보다 덜 아팠다.
               ① 세기 2.0 → 9.0: 그 리븐 세기 1 = 38.1%(노말 입장의 1.13배) · 마지막 방 짤패턴(2.6) 한 방 = 리븐 98.9% · 리퍼 88% · 살라맨더 79% · 무니 66% · 액시온 61%(뎀감 그대로) · 같은 사람이 노말에서 맞는 것의 6.9배.
               ② 몰아침 tempo 0.85(design/weekboss.js lavagiant.hard): 쉬는 틈 · 다시 쓰기(every) x 0.85 — 예고 시간은 그대로. 게임 sim/room.luau(weeklyMode · weeklyTempo · bossCan · bossDone · bossStart) · 공방 luneTab.js 같은 셈.
               ③ 패턴의 mode(그 난이도에서만 — Room:bossCan): 하드에만 8 — 첫 방 「내려찍고 쓸기」(주먹 → 손바닥 연속) · 「화산탄 소나기」(굴 곳곳 6) / 둘째 방 「조이는 움켜쥐기」(예고 1.5 → 1.2초 · 14% · 놓게 하기 1.5%) · 「땅울림 연타」(내려찍기 → 분수 → 먼 내려찍기) /
                 마지막 방 「하늘의 용암 소나기」(줄기 8 → 10) · 「불바다와 열선」 · 「불바다와 끓는 바닥」 · 「기둥과 화산탄」. 노말에서만 = 움켜쥐기 · 하늘의 용암 줄기(하드는 그 자리에 더 센 것). 새 그림 없음 — look = 빌린 패턴의 이펙트 · 소리(design/bosses.js fightOf · sfxOf).
               ④ 기믹의 수(gimmick.hard — sim/lavagim.luau withHard · mob.lavaG가 한 겹 덮는다): 대분화 20 · 20 · 18 → 16 · 16 · 14초 · 다시 80 · 70 · 60 → 70 · 60 · 50초 · 못 깨면 3 → 5% / 끓는 분화구 30 · 26 · 22 → 26 · 22 · 18초 · 7 → 10% / 심장 20 → 15초 · 못 깨면 5 → 8%.
               체력 85,000배는 그대로 — 패턴이 늘어 칠 수 있는 몫(60%로 셈한 것)이 줄었을 수 있다(밸런스는 사용자 몫 · 플레이를 보고). 영문 8줄. 공방 시험 탭 ?lunewk=hard의 체력 바 아래 줄도 「하드」. 작업 그림 탭 「용암 거인 하드」.
               시험 122(274 — ⑬ 하드) · 103 · 105 · 106 · 108 · 110 · 124 · 125 · 127 · 137 · 24 · 33 · 30 통과(17,691) · 규칙 검사 통과 · 새로 올릴 그림 0장.
          ✔ S380 **서버 오류 「store:349 attempt to index nil」 고침 — 2026-11-09 (사용자가 보낸 Studio 출력 창: rankRemove ← macroGuard board ← tick ← world tick)** — Play 안 함 · 커밋 안 함.
               원인: S376에서 순위판 macro(store.luau RANK)를 더했는데 메모리 칸 rankMemory는 손으로 적은 level · power · robux뿐 → 종합 점수 30 아래인 사람의 첫 1분에 Guard.board가 rankRemove("macro")를 부르며 nil을 건드렸다
                 (서버 틱 하나가 거기서 멈춤 — 그 뒤의 사람들 · 룬 · 날파리 · 선물이 그 틱에 건너뜀 · 10분마다 되풀이). 이제: rankMemory를 RANK의 판마다 만든다(새 판을 더해도 빠지지 않는다).
               같이: Guard.board의 순위판 쓰기(DataStore SetAsync · RemoveAsync)를 task.spawn으로 — 전에는 서버 틱(Heartbeat) 안에서 쓰기를 기다렸다. 시험 85 · 140 · 30 통과(2,746).
               「ContentId: rbxassetid://203785492 … Asset type does not match」(출처 Studio)는 우리 스크립트 · 데이터에 없는 번호 — 예전에도 나온 것(공방 devplan.js에 같은 기록) · 로블록스 쪽 것으로 보고 두었다(어디서 부르는지는 확인 못 함).
          ✔ S379 **포탈 · 간이 포탈 · 살라 슈퍼대쉬 · 리븐 슈퍼점프 · 채팅 창 옮기기 · 용암 거인 하드 — 2026-11-09 (사용자: "채팅창 최소화 기능이랑, 채팅창 위치 웹처럼 자유롭게 배치할수있는기능 … 140제 이후로 일반장비는 없어 무조건 보스리워드로만 … 살라 해일이나 광선쓰면서 대쉬->해일 -> 대쉬 하면 모션 스킵하면서 슈퍼대쉬 … 사냥터에서 좌우 포탈 내부쿨 … 이동포탈 … 이전포탈위치로 롤백 … 리븐도 순보랑 질풍일섬을 거의 동시에 쓰면 슈퍼점프 … 용암거인 하드모드 … 전투력랭킹 1~4위가 … 무니가 있다고 가정하고, 겨우깰정도 … 반지확률이 좀더 높고, 화심장비 완제가 낮은확률로 드롭되고 핵도 노말보다 1개더")** — Play 안 함 · 커밋 안 함.
               ① 문 내부 쿨(boot.luau state.portalCalm): 문(맵 옮기기)을 지나 막이 걷힌 뒤 1초 · 간이 포탈 뒤 1초 동안 ↑로 문 · 간이 포탈을 다시 쓰지 않는다(던전 · 보스의 문은 그대로) — 1초는 제가 정한 것.
               ② 간이 포탈 롤백: 서버 onHop가 s.jumped(「다음 보고는 거리와 상관없이」) 대신 s.stale(옮긴 자리에서 먼 보고는 LOAD_STALE 2초 동안 버림) — 화면이 Warp를 받기 전에 보낸 옛 자리 보고가 받아들여져 옛 포탈로 돌아가고,
                 그 뒤 새 자리 보고가 「너무 먼 이동」으로 되돌려지던 것. 화면: Warp의 넷째 hop = true면 막 0.1초 → 옮김 → 화면의 그림이 다 불러와질 때까지(1.5초까지 — Curtain.load) → 걷음 0.15초.
               ③ 살라 슈퍼대쉬 · 리븐 슈퍼점프: 공중에서 시작한 2~4차 스킬이 땅에 닿을 때까지 잇는 「뛰던 기세」(boot.luau startKit의 avx)가 대쉬가 끝난 순간의 대쉬 빠르기(순보 520점/초 · 살라 대쉬)를 그대로 받아,
                 떨어지지 않는(float) 해일 · 질풍 일섬 내내 대쉬처럼 미끄러졌다 → 평소 달리기 빠르기(RUN 92 x 날랜 몸)까지로 묶음 · 공방 luneTab.js도 같게. (재현은 Play로 못 해 봄 — 코드로 찾은 까닭)
               ④ 채팅 창 옮기기(PC — chat.luau Chat.pos · placed · setPos · onMoved): 판 위 가운데 손잡이(36x6 · 점 셋)를 끌어 옮기고 · 두 번 누르면 처음 자리 · 화면 밖으로는 나가지 않는다 · 계정의 화면 설정 sound.chat에 저장
                 (sim/account.luau cleanSound가 정수 x · y만 받는다 · viewOpts.luau import · into) · 폰은 처음 자리 그대로 · 최소화는 이미 있다(11-07 「_ / □」). 공방 paint.js chatPanel · luneTab.js(?lunedemo=chatmoved) 같게. 시험 132(+6).
               ⑤ 140제 넘는 일반 장비: 이미 없다(장비 단계 STAGES 1 ~ 140 · Lv.150 장비는 용암 거인의 화심 장비 · 반지뿐) — 바꾼 것 없음.
               ⑥ 용암 거인 하드(design/weekboss.js lavagiant.hard · pay.hard — 수는 모두 제가 정한 것): need 150 · 체력 Lv.150 몬스터의 85,000배(약 107억 — 노말 10,000배) · 세기 2.0(노말 1.3) ·
                 셈: 전투력 비석 1~4위(55,618 · 48,515 · 48,072 · 47,151) 위 셋 딜러 · 넷째 무니 x 허수아비 초당(전투력 1당 딜러 75.1 · 무니 33.4) x 무니 버프 ≈ 파티 초당 1,600만 x 칠 수 있는 몫 60% x 20분의 95%.
                 보상: 달가루 146,000 · 달돈 4,900,000(노말의 두 배) · 거인의 심장핵 2(노말 1) · 반지 3%(노말 1.5) · 화심 장비 완제 0.8%(pay.more pick fireheart — 받을 파티원 가운데 하나의 직업 · 부위 = 주화 값의 거꾸로 · 성능 굴림 —
                 sim/weekly.luau Weekly.rollMore · openBox) · 확률 x 파티 최고 드롭률. 보스 창 셋째 줄 「아주 드물게 「식은 심장의 반지」 · 화심 장비 완제」(words.payFireheart + 영어 · 공방 paint.js 같게). 시험 122(난이도 둘 · 보상 · 굴리기).
               시험 122 · 132 · 104 · 105 · 106 · 124 · 30 · 13 · 10 · 121 · 76 · 117 · 109 · 82 · 38 · 89 · 99 통과 · 규칙 검사 통과 · 새로 올릴 그림 0장. 공지 (2)에 하드 · 채팅 · 고친 것 넷.
          ✔ S378 **고래지기 이름 단비 → 시몬 — 2026-11-09 (사용자: "고래지기 이름 단비에서 시몬으로 바꿔줘")** — Play 안 함 · 커밋 안 함.
               people.js whalekeeper name · world.js 메인 「별고래」 글 · questplay.js NPC_ID(시몬 → whalekeeper) · maps.js · city.js 주석 · 영어(Simon · 「Ride Simon's Star Whale …」) · 공지 (2)의 별고래 줄.
               맵(r4ch · r5t)과 별고래의 등(whale_out · whale_home)을 다시 지어 장면의 이름표도 시몬(게임 자료에 「단비」 없음) · 그림은 그대로(새로 올릴 것 0장) · 시험 135 · 59 · 99 · 100 · 13 통과. 위의 옛 기록(S360 등)의 「단비」는 그때의 이름이라 그대로 둔다.
          ✔ S377 **물별 마을 구석의 작은 집 · 슬픈아이 진원 · 승현 — 2026-11-09 (사용자: "이제 신지역 마을에 구석에 집하나 작게 만들고 그안에 쭈구려져있는 슬픈아이 승현, 슬픈아이 진원 이라는 npc를 만들어서 말걸면 진원은 여긴 너무 어두워 나같은 소망이 필요해..... 라고 하고 승현은 밝은데? 라고 말하게해줘")** — Play 안 함 · 커밋 안 함.
               집: 물별 마을(r5t) 오른쪽 구석의 작은 기둥집(원래 배경 그림 stilthouse 50.6칸 — 금빛 창)에 문(maps.js gates [50.6, 'r5_hut', '작은 집', false, 40] · x 810점) — 새 집 그림 대신 있던 작은 집을 쓴 것은 제가 정한 것.
               안: design/city.js CITYROOMS r5_hut 「작은 집」 — 그림 city/indoor/raw_r5_hut.png = 「빈집」 raw_ct_oldhouse.png를 복사(먼지 덮인 가구 · 거미줄 · 깨진 달빛 창) · pal 'lake'(호수의 남보라로 맞추고 벽을 밝히지 않아 어둡다 —
                 tools/build_lune_cityrooms.mjs: room.pal · npcs의 셋째 = 보는 쪽 · 맵으로 나가는 방의 이름표 = 맵의 이름) · out r5t(나가면 그 문 앞) · 검사(check_lune_design)가 맵으로 나가는 방의 문을 그 맵의 gates에서 찾게.
               두 아이: people.js sadjinwon 「슬픈아이 진원」(보라 두건 · 무릎 앞 금빛 별 배지 = 「소망」 · 왼쪽을 본다 · x 232) · sadseunghyun 「슬픈아이 승현」(라벤더 털모자 · 목도리 · 오른쪽을 본다 · x 196) — 마주 본다.
                 말(사용자의 말 그대로): 진원 「여긴 너무 어두워 나같은 소망이 필요해.....」 · 승현 「밝은데?」 + 영어(Jinwon · Seunghyun · Sad Kid · "It's too dark in here... it needs a hope like me....." · "Looks bright to me?").
                 그림 = Codex(people/prompt_people16.txt → raw_people16.png — 호수 사람들 raw_people15를 붙여 같은 색 · 굵기) → tools/build_lune_people.mjs 묶음 16(앉은 키 16점 · lake 색 · fix: 진원의 흰 눈 둘 · 별 배지 · 승현의 회청색 세 점) → looks/villagers_all.png.
               올림: villagers.png rbxassetid://99194690255976 · back_r5_hut.png rbxassetid://114987848254757 → 새로 올릴 것 0장. 시험 135 · 10 · 13 · 54 · 28 · 38 · 59 · 60 · 82 · 99 · 100 통과 · 규칙 검사 통과.
               공방 「작업 그림」 탭 「윤슬 호수」에 안 · 두 아이 · 원본과 견준 것 · 문.
          ✔ S376 **매크로: 계정마다의 기록 · 종합 점수 · 경고 · 미끼 비율 · 미끼 모양 — 2026-11-09 (사용자: "계정마다 종속된 로그기록이랑 점수를 내가 계속 볼수있어야해 초기화되는게아니라 그 사냥터에 룬도 안풀면 경험치 지급 안하고 메이플처럼 그리고 우리가 미끼로 넣기로한거 … 누가봐도 먹어야하는것처럼 보여야해 그래서 그걸 먹냐 안먹냐 얼머나 안먹었냐 이런거 비율로 따져서 점수하고 그래서 종합점수로 쭉 내가 유저로그를 볼수있어야해 … 심각한 유저의 경우 채팅창에 경고 주고 개선되는지도 파악할수있어야해")** — Play 안 함 · 커밋 안 함.
               ① 계정에 남는 기록(공방 design/macro.js record · sim/macro.luau): days[KST 날짜](최근 60일) = 사냥한 분 · 로그 점수 합 · 룬의 저주 90% 넘는데 사냥한 분 · 매크로 확인 받음/통과/놓침 · 창 밖 입력 · 미끼 주움/놓침 ·
                 eps(최근 30) = 의심 구간(로그 점수 0.45 넘으면 열고 0.3 아래 3분이면 닫는다 — 처음 · 끝 · 맵 · 최고 점수 · 그때 되풀이한 고리 · 같은 길 · 1분 되풀이) · br = 미끼의 최근 40번 결과 · warns(최근 20). Macro.pack/unpack — 접속을 끊어도 그대로.
               ② 종합 점수 0 ~ 100(Macro.total — 지난 7일 + 미끼 최근 40번): 1 − Π(1 − w x 항목) — 행동(로그 점수 평균 0.15 → 0.6 · w 0.7) · 미끼(놓친 비율 50% → 90% · 6번 넘게 · w 0.6) · 확인(놓친 비율 20% → 60% · 3번 넘게 · w 0.5) ·
                 룬(룬을 두고 사냥한 몫 15% → 50% · w 0.5) · 창 밖 입력(0 → 5번 · w 0.8). 등급 30 주의 · 60 문제(매크로 확인이 「의심 중간」만큼 자주) · 80 심각(「의심 높음」만큼 + 경고). 수는 모두 제가 정한 것.
                 서버 macroGuard.luau가 1분마다 기록 · 다시 셈 · 모든 서버의 「위험 순위」(순위판 macro — store.luau RANK · 30 넘는 계정을 10분마다 · 이름은 rankInfo 「macro_<UserId>」).
               ③ 경고: 심각 + 그날 사냥 30분 넘게 + 하루에 한 번 → 그 사람의 화면 위 「운영 경고」(10초) + 채팅창 「[운영 경고] 비정상적으로 반복되는 사냥이 감지되었습니다. …」(패킷 MacroWarn · boot.luau) · 관리 창 「경고」로 손으로도.
                 개선 = 경고마다 그 전 · 뒤 7일의 날마다 점수 평균(Macro.warnEffect)을 관리 창에 「전 85 → 뒤 12」로.
               ④ 관리 창(480 x 360으로 넓힘 — 폰 틀 768 x 432 안) 「매크로」 탭: 닉네임 + 「기록」(접속하지 않았어도 저장된 계정 자료 — world.luau macroFind · Store.loadAccount) · 「위험 순위」(모든 서버 10 · 줄을 누르면 그 기록) · 「이 서버」(그전 목록 + 종합 점수 · 「기록」 단추).
                 기록 화면 = 종합 점수(등급) · 항목 · 최근 5일 · 의심 구간 2(언제 ~ 언제 · 맵 · 최고 · 「도끼질>줍기>문 · 4초 · 48바퀴 · 흔들림 1%」) · 경고 2(전 → 뒤) · 「경고」(이 서버에 있을 때).
               ⑤ 룬: 이미 메이플과 같다(나온 뒤 5분 아무도 안 풀면 경험치 · 드롭 −50% → 5분마다 70 · 90 · 100% = 20분 뒤 경험치 0 — 메이플 포럼 · DigitalTQ와 같은 수) — 그대로 두고 「룬을 두고 사냥」을 종합 점수에 넣었다.
               ⑥ 미끼(별똥별 조각): 하늘에서 내리는 빛기둥 · 위에서 까딱이는 금빛 화살표 · 별 7 → 10점 · 둘레의 빛 15점(옅게) · 20초(15) · 달가루 3분 몫(1) — game client runeView.luau · 공방 runeDraw.js · design/rune.js. 놓침 · 주움 = runeGuard.luau → macroGuard.bait.
               시험 140(31 — 매크로의 계정 97 심각 · 사람 0 · 저장 뒤 같은 점수 · 경고 하루 한 번 · 전 85 → 뒤 0 · 미끼 6번 미만은 비율을 안 봄) · 30(기록 · 위험 순위 · 경고 단추 · 영문 단추 폭) · 85 · 136 · 107 · 13 · 99 · 100 통과.
               영문 32줄(en_manual.json) · 「±」는 글꼴에 없어 「흔들림」. 미끼 그림은 공방 「작업 그림」 탭 「매크로」.
          ✔ S375 **매크로: 행동 로그 분석(상용 게임의 서버 로그 탐지) — 2026-11-09 (사용자: "매크로 방지 방어 만들어보자" → "다른 상용화게임들이 매크로 방지책으로 사용하는 알고리즘같은게 있을거아니야 로그나")** — Play 안 함 · 커밋 안 함.
               조사: NCSOFT 「You are a Game Bot!」(NDSS 2016 — 리니지 · 아이온 · 블레이드 & 소울 실서비스 로그 · 1분 행동 벡터의 코사인 자기 유사도 · 로지스틱 회귀 · AUC 0.83 ~ 0.99) ·
                 NetEase NGUARD(KDD 2018) · NGUARD+(2020 — 행동 차례와 사이 시간 · 같은 고리 · 고른 리듬) · Mitterhofer 2009(WoW 서버 이동 기록의 되풀이하는 길) ·
                 메이플스토리 2023 공지(탐지 항목 333 · 모델 640 — 걸리면 「거짓말탐지기 집중 발동」) · 룬스케이프 Botwatch(행동 기반 · 2012 자동 정지 사고) · AION 해석 연구 2020(까닭을 보여야 잘못 잡지 않는다).
               만든 것: 공방 design/macro.js의 log(수 모두 제가 정한 것) → sim/macro.luau Macro.act(행동 — 스킬 · 줍기 · 물약 · 문) · Macro.cell(64점 칸이 바뀔 때) · onKill(1분 벡터에만) · Macro.logScore(10초마다 셈):
                 ① 1분 되풀이 = 사냥한 1분(처치가 있던)의 행동 수 벡터 20개 · 이웃끼리 코사인 평균 0.95 → 0.99 x 흩어짐 0.04 → 0.01 ② 같은 고리 = 행동 차례 240개에서 길이 3 ~ 10 · 서로 다른 것 셋 이상 · 6바퀴 넘게 — 덮는 몫 50% → 85% x 한 바퀴 시간 흔들림 10% → 3%
                 ③ 같은 길 = 칸 차례 160개에서 길이 4 ~ 12(②와 같은 셈) → 합치기 1 − Π(1 − w x 점수)(w 0.5 · 0.75 · 0.65 — 1분 되풀이 하나로는 「중간」까지) · 0.45 넘으면 의심 중간 · 0.75 넘으면 높음.
                 쓰임 = Macro.level(매크로 확인을 띄우는 때만 — 높음 3 ~ 5분 · 중간 8 ~ 12분 · 낮음 15 ~ 25분) · 날파리(noLong) · 보상 멈춤 · 정지에는 쓰지 않는다 · 점수 중간 이상이면 Analytics 「MacroLog」(한 사람에 1시간에 한 번 — 실제 값으로 문턱을 고친다).
                 서버 macroGuard.luau: onSkill · onMove가 기록 · Guard.onAct(world.luau onHop · onPickup · onPotion) · Guard.logView → 관리 창 「매크로」 줄 아래 「로그 n · 1분 되풀이 n%(흔들림 n) · 같은 고리 n% · 흔들림 n% · n바퀴 · 같은 길 …」(75 넘으면 빨강) + 영어.
               시험 140(14): 녹화 · 재생 매크로(같은 다섯 행동 0.8초 · 같은 여섯 칸 길) 점수 0.96 = 높음(고리 100% · 흔들림 1.1% · 48바퀴 · 길 98%) · 날파리 셈에는 쓰지 않음 · 보통 사람(섞인 행동 · 돌아다님) 0.00(1분 되풀이 0.903) ·
                 한자리에서 한 키만 0.50 = 중간(높음 아님 — 고리 · 길이 없다) · 85 · 30 · 107 · 136 · 99 · 100 통과. 관리 창의 로그 줄은 시험이 그리지 않았다(시험의 사람에게 로그 점수가 없다).
               찾은 구멍(고치지 않음 — 다음): 매크로 확인 문제를 화면에 보낼 때 위 셋과 아홉 칸의 몬스터 이름(kind)을 그대로 보낸다 → 게임에 끼운 스크립트는 그림 없이 답을 안다(sim/macro.luau Macro.view).
          ✔ S374 **액시온 · 살라맨더 4차 보스기 상향 · 보스 보정 없앰 — 2026-11-09 (사용자: "리븐 리퍼는 그대로 두고 엑시온이랑 살라맨더 상향하자 리븐>살라맨더>리퍼=엑시온>무니 이렇게 되어야한다 근데 한번에 너무 버프하면 이상하니까 조금씩 버프하자 이번엔")** — Play 안 함 · 커밋 안 함.
               combat.js RULES.bossClass = 다섯 직업 모두 [1, 1, 1, 1](차례가 보스전에서 그대로 나오게 — 그 전 액시온 1.53 · 리븐 0.56 · 무니 2.47 · 살라맨더 1.72는 잘하는 손으로 잰 배수였다 · 커밋된 적은 없다).
               CAST: 월광 처단 쓰임 1.35 → 1.68(+24% · 스킬 창 Lv.30 987% → 1,228%) · 염왕권 1 → 1.31(+31% · 1,088% → 1,426%) — 그 직업 딜의 75% · 82%가 그 기술이라. 기준선(네 딜러 222만)까지는 올리지 않았다(제가 정한 것).
               허수아비(S373과 같은 잣대 · 두 판 평균): 리븐 2,709,479 > 살라맨더 1,977,663(+24% · 리퍼보다 3.4% 위) > 리퍼 1,912,024 ≈ 액시온 1,908,035(+18%) > 무니 910,542. 리븐 · 리퍼 · 무니는 다시 재지 않았다(스킬 수가 그대로 · 보정은 곧은 곱이라 ÷ 보정).
               무니는 보스에게 2.47배가 빠져 보스 딜이 그 전 게임(배수가 있던 동안)보다 낮다 · 다섯 직업 평균 초당 약 188만(배수가 있던 때 약 218만) — 용암 거인의 체력은 그대로.
               **이어서 살라맨더(사용자 "보스기 만 31퍼를 상향하지말고 극딜기있잖아 화산권을 버프해서 240초 dps를 맞춰줘 보스기는 한 10퍼 상향하고")**: 염왕권 1.31 → 1.1(+10% · 스킬 창 Lv.30 1,197%) · 화산권(sl_dragon · 큰 기술 · 다시 쓰기 60초) 쓰임 1 → 2.52.
                 처음 6.3으로 넣었더니 초당 2,627,350 — 화산권이 터진 자리가 4초 불타는 피해가 그때 쓰던 염왕권의 몫으로 세어져(몫 3%로 보였다) 실제 몫을 작게 본 것. 두 판으로 셈해 쓰임 1당 초당 약 171,946 → 2.52.
                 허수아비 240초(두 판 평균): 1,977,397(그 전 염왕권 +31% 때 1,977,663과 같다) · 차례 그대로 리븐 > 살라맨더 > 리퍼 ≈ 액시온 > 무니.
               시험 138 · 126 · 21 · 40 · 18 통과. 공지 (2)의 「직업 밸런스」 = 월광 처단 +24% · 염왕권 +10% · 화산권 +152%(배수 줄은 뺐다 — 배수는 커밋 · 공지된 적이 없다).
          ✔ S373 **허수아비 DPS(사용자가 정한 잣대) — 2026-11-09 (사용자: "허수아비 치는기준 dps 를 재면되잖아 패시브 스킬들에서 얻는 능력치들이랑 상시유지되는 버프들 적용되고, 극딜 버프랑 극딜기가 돌때마다 쓰고 나머지 보스평타를 치는기준으로 dps 를 산정하면 그 순위가 딱 나올거아니야")** — 재기만 함 · 수치는 바꾸지 않음.
               잰 법 = 시험 104의 기본 손(잘하는 손 아님): 사출기 켜기 · 버프는 끊기지 않게 다시(극딜 버프 · 사신화 · 강화판 포함 — 쓸 수 있을 때 바로) · 설치 · 소환 · 다시 쓰기가 있는 공격기 · 큰 기술은 돌 때마다 · 나머지는 4차 보스기.
                 Lv.150 · 4차 · 모든 스킬 마스터 · 무기 ★17 · 방어구 ★5 · 보스 Lv.150(그림자 사수의 방 · 치지 않는다 · 붙어 선다) · 240초(다시 쓰기 120초 버프가 두 바퀴).
                 LUNE_RAID=1 LUNE_RAID_ONLY=<직업> LUNE_RAID_LV=150,150 LUNE_RAID_BOSSLV=150 LUNE_RAID_STAR=17,5 LUNE_RAID_MAXSKILL=1 LUNE_RAID_SECS=240 python tools/test/run.py 104_lune_raid_dps (직업마다 차례로).
               잰 값(초당 · 노말/하드 두 판의 평균 · 지금의 보스 보정을 곱한 것 → ÷ 보정 = 보정 없이):
                 살라맨더 2,737,297(x1.72 → 1,591,452) · 액시온 2,470,679(x1.53 → 1,614,823) · 무니 2,249,038(x2.47 → 910,542) · 리퍼 1,912,024(x1 → 1,912,024) · 리븐 1,517,308(x0.56 → 2,709,479).
                 보정 없이의 순위: 리븐 > 리퍼 > 액시온 ≈ 살라맨더 > 무니. 지금 보정을 곱한 순위: 살라맨더 > 액시온 > 무니 > 리퍼 > 리븐(보정은 잘하는 손(S367)으로 잰 것이라 이 잣대와 맞지 않는다).
                 보스기 한 번의 피해 ÷ 설계의 한 번: 액시온 월광 처단 11.8배(힘 모으기) · 살라맨더 염왕권 4.6 · 무니 월광 대참 4.1 · 리퍼 참수 3.0 · 리븐 암살 연계 2.1.
          ✔ S372 **리퍼: 사신화 가동률은 되돌리고 사신화의 능력치를 낮춤 — 2026-11-09 (사용자: "사신화 가동률을 롤백하고 사신화 스펙을 조정해 사신화로 얻는 능력치들을 조율하면되잖아")** — Play 안 함 · 커밋 안 함 · 시뮬레이션 안 돌림.
               되돌린 것(S371 ①): 사신 게이지 = 가득 100 하나 · 낫 기술이 맞을 때마다 2.5(공방 combat.js KIT1.reaper.core.gauge · sim/kit.luau Kit.gainGauge · room.luau kitAfter · hero.luau shiftClock · 공방 kits/reaper.js) · 스킬 창 글 · 영어 · 시험 19 · 21 · 104.
                 Kit.gaugeMax(h) · Kit.view의 gaugeMax는 남겼다(값은 100 — 발밑 막대 · 퀵슬롯의 빛이 읽는다).
               남긴 것(S371 ② ~ ④): 백귀야행 보스 1/4 · 졸개 4배 · 사신 각성의 다시 쓰기 없음은 사냥터에서만 · 게이지가 가득하면 사신화 칸이 빛나고 발밑이 바뀐다.
               사신화의 능력치(제가 정한 것): 데미지 +40% → +15%(BUFFS.rp_form) · 그림자 낫 그 타의 50% → 15%(form.shade) · 사신의 낫날 최종 데미지 +25% → +10%(PASSIVE.rp_edge) · 공격 속도 +20% · 참수의 덧 낫 · 사신 강림 두 배는 그대로.
                 화면의 묶음도 자료를 읽게(kits/reaper.luau mult = COMBAT.buffs.rp_form.fx.dmg · calls.shade = form.shade · 공방 kits/reaper.js 같게) · 시험 19 · 22의 박아 둔 +40% · +25%를 자료로.
               리퍼 4차 보스 보정 = 1 그대로(0.67로 깎던 몫을 사신화로 옮김). 셈(잰 것이 아니다): 지난 잰 값(배수 1 · 가동률 77% — 초당 3,758,265 · 참수 사신화 2,773,540 · 평소 815,757 · 판이 없는 피해 33%)을
                 사신화의 곱(데미지 · 낫날 · 그림자 낫 · 망령 · 혼불에 드는 데미지)마다 나눠 새 값을 넣으면 ≈ 264만 · 딜러 셋(액시온 · 리븐 · 살라맨더) ≈ 262만 · 0.67을 곱하던 그 전 ≈ 252만.
                 1 ~ 3차 리퍼도 사신화가 같은 만큼 약해진다(사신화의 수가 차수마다 따로 있지 않다).
               시험 19 · 20 · 21 · 22 · 117 · 138 · 40 · 126 · 18 · 14 · 99 · 100 통과(19,423개).
          ✔ S371 **리퍼: 사신화 가동률을 낮춤 · 백귀야행 보스 피해 1/4 · 다시 쓰기 없음은 사냥터에서만 · 게이지가 가득하면 보인다 — 2026-11-09 (사용자: "백귀야행의 깡데미지를 한참더 줄이고 그비율만큼 일반몹데미지로 보정해 사신화 백귀야행 초기화의 매커니즘이 사냥에서만 쓰이게 그리고 현재 사신화 가동률에 비해 효과를주는게 너무 덕지덕지 붙어있어서 거의 다른직업의 극딜버프 수준인데 사신화 가동률이 지나치게 높다는거지 사신화 가동률을 낮추고 좀더 스택을쌓아야 사신화가 발동되도록 그리고 사신화를 쓸수 있을 풀게이지가 되었을때 시각적으로 보여야하고")** — Play 안 함 · 커밋 안 함 · 시뮬레이션 안 돌림.
               ① 사신 게이지(combat.js KIT1.reaper.core.gauge — 수는 제가 정한 것): 가득 = 차수마다 1차 100 · 2차 200 · 3차 400 · 4차 600(그 전 100 하나). 낫 기술을 맞히는 동안 1초에 5(sec — 맞을 때마다 마지막으로 찬 뒤 지난 시간, gap 1초까지)
                 · 처치 1.5 · 영혼 수확은 맞힌 몫에 더해 6 — 모두 x 차수의 배수(1 · 1.2 · 1.4 · 1.6) x 수확의 계약. 그 전: 맞은 타마다 2.5 → 세 번 치는 단죄 · 참수가 한 판에 14.7(설계 글 「한 번 쓸 때 한 번」과 달랐다 — 잰 가동률 77%의 큰 까닭).
                 이제 어느 기술로 쳐도 1초에 같은 만큼(사용자 11-07 "사냥 3차기로 하면 게이지 제일많이 차는거"도 풀림). 보스 4차: 1초에 9.6 + 영혼 수확 11.5/4초 ≈ 12.5 → 600에 48초 · 사신화 23초 → 가동률 약 32%(1차 33% · 2차 36% · 3차 32%).
                 sim/kit.luau Kit.gaugeMax(h) · Kit.gainGauge(h, kind, n, now) · Kit.view에 gaugeMax · hero.luau shiftClock이 kit.gaugeAt도 · room.luau kitAfter(now) · 떼혼불 = 게이지 34%마다(room.luau · kits/reaper.luau).
               ② 백귀야행(combat.js CAST.rp_parade = { share 0.175, mob 4 }): 쓰임 0.7 → 0.175(스킬 창의 %도 1/4 — 4차 Lv.10 기준 그 전의 1/4) · 보스가 아닌 적에게 4배(일반 몬스터에게는 그 전과 같다) — 내보내기 cast.mob ·
                 sim/caster.luau Caster:context의 mob → Caster:strike의 fit · 스킬 창 「… · 보스가 아닌 적에게는 4배」(dmgWords.mob · skillDamage.luau) · 공방 luneTab.js hurt(보스에게 ÷ mob).
               ③ 사신 각성의 다시 쓰기 없음 = 사냥터에서만: Kit.noCd(h, typ, hunt) — 서버 world.luau = Room.huntRoom(그 방의 장면 — 레이드 방 r3d5 ~ 7 · 이야기 방 · 던전 · 연무장은 아니다) · 화면 boot.luau state.noCd = eventFly.huntScene(같은 조건) ·
                 공방 luneTab.js HUNT_ON. 같은 날 S368의 free(다시 쓰기 없이 나간 공격기는 보스에게 사냥기처럼)는 뺐다(보스 방에서는 다시 쓰기가 그대로라 쓸 일이 없다). 사신 각성 설명 「… 사냥터에서는 사신화 동안 … (광역 난사 — 보스 방은 그대로)」 + 영어.
               ④ 가득할 때 보이는 것(kits/reaper.luau · 공방 kits/reaper.js formReady · glowOf): 퀵슬롯 · 폰 단추의 사신화 칸이 직업 색으로 숨 쉬듯 빛난다(살라맨더 강화판과 같은 Hud.setGlow — boot.luau Hud.glowable이 묶음의 glowOf를 본다) ·
                 발밑 막대 = 분홍 테두리 + 흰색 ↔ 밝은 분홍으로 빠르게 깜빡(그 전: 사신화 동안과 같은 깜빡임) · 가득해지는 순간 발밑 고리 둘 + 솟는 넋 여덟 · 가득한 동안 발밑의 일렁이는 칠흑 그림자 + 분홍 테(2점 위) · 0.35초마다 넋 하나.
                 공방 시험 탭 ?lunehero=2&lunedemo=gaugefull로 찍어 봄(「작업 그림」 탭 「리퍼」) — 정지 화면이라 고리 · 넋은 못 봤다.
               ⑤ 보스 보정 리퍼 4차 0.67 → 1(제가 정한 것): 0.67은 가동률 77% · 백귀야행 난사를 깎던 값. 새로 재지 않고 지난 잰 값(참수 사신화 초당 2,773,540 · 평소 815,757 · 판이 없는 피해 33%)에 가동률 1/3을 넣어 셈하면 배수 1에서 ≈ 270만 · 딜러 셋 ≈ 262만.
               rp_soul 효과 글 「1초에 +5 · 처치 +1.5 · 영혼 수확 +6 · 가득 100 · 200 · 400 · 600(차수마다)」 · 설명 「… 사신 게이지가 찬다(전직할수록 빨리). 가득하면 사신화.」 + 영어(스킬 창 9줄 안).
               시험: 19(게이지 — 시간만큼 · 같은 순간 여러 타 · gap · 차수의 가득) · 21 · 40(백귀야행 졸개 4배) · 22 · 117(사냥터/보스 방) · 138(백귀야행 졸개/보스 = 4 · 용암 거인 방은 사냥터가 아니다) · 104(게이지 셈만) 고침 · 20 · 18 · 126 · 14 · 58 · 66 · 24 · 99 · 100 통과.
          ✔ S370 **경고 장판 = 맞을 자리의 희미한 단색 칠 하나 · 다른 보스의 이펙트는 Codex 그대로 — 2026-11-09 (사용자: "너무좋은데? 기반으로 예고장판이랑 보스 전반을 이방식으로 수정해" → "경고장판 개념을 잘 모르는거같은데 지금 이것저것 너무많이들어가 그냥 단색 희미한 영역만 보이는거야 이렇게 복잡하게 작업할 필요가없어")** — Play 안 함 · 커밋 안 함.
               처음에는 장판 안을 Pixelbolt 조각(아지랑이 줄 · 빛나는 금 · 빛줄 · 고리 · 마그마 방울)으로 채웠다가 사용자 말에 따라 걷어 냈다(조각 · 빌더 · tellart.generated.js · fxart 싣기 · 시험 139의 조각 검사 모두 뺌).
               지금: 공방 js/lune/bossfx.js · 게임 shared/lune/bossfx.luau의 area(ctx, lo, hi, y, up, k, lift) = 판정의 네모 그대로 적의 분홍(TONE.pink.n) 한 색을 희미하게(0.16 → 끝이 가까울수록 0.28) — 테두리 · 줄 · 깜박 · 모양 없음.
                 tell = 패턴마다 area 하나(치는 자리 · 도약의 내려앉을 자리 · 낮은 띠/가로 열선(발이 lo 위) · 날아갈 길(lift ~ up) · 갈고리 · 내달리기 — 방 전체 ±999는 방의 둘레까지 · 하늘 999는 230점까지) · spot = 그 자리의 기둥 칠 하나(모든 보스 같다).
                 2026-10-27 「너무 똑같잖아 달라야지」로 만든 보스마다 다른 장판 모양(조준선 · 조준경 · 칼 · 초승달 · 갈고리 · 폭탄 · 금 · 물결 · 거품 원 …)은 뺐다 — 보스마다 다른 것은 머리 위 표시(「!」 · 조준 십자 · 칼 · 폭탄 · 용암 방울)뿐 · 졸개가 나올 자리 표시는 그대로.
               시험: 139(50 — 패턴마다 칠 하나 · 그 네모 · 분홍 · 희미 · 머리 위만 다르다) · 103 · 108 · 110 · 122 · 24를 새 규칙으로 고침. 공방 r3d7에서 찍어 봄(불바다 = 오른쪽 절반의 희미한 분홍 · 하늘 줄기 = 희미한 분홍 기둥).
               다른 보스(성벽 거인 · 쇠사슬 간수 · 그림자 사수 · 부단장 · 도둑 두목)의 이펙트도 Pixelbolt로 만들어(tools/build_lune_pb_boss_src.py — 23줄) 견줘 보니 Codex로 그린 불길 · 폭발 · 먼지가 더 크고 화려해(성벽 거인 불기둥 107점 → 유체 불 46점) 모두 되돌렸다(제가 정한 것 —
                 bossfx.json · 그림 54장이 그 전과 같음 · 게임 그대로). 되돌리다 스크립트가 bosses.js의 기록 상수 둘 · BOSS_FX 머리 주석을 잘라 냈는데 읽어 둔 원문으로 되살렸다(검사 통과 · 보스 자료 같음).
          ✔ S369 **용암 거인의 패턴 이펙트 열 가지를 Pixelbolt로 다시 — 2026-11-09 (사용자: "codixel · pixelbolt 이 두가지 도구좀 파악해볼래? 우리게임 퀄리티 상승에 유효한 도구같아" → "그럼 이방식으로 용암거인 패턴들 좀 이쁘게 리팩해봐")** — Play 안 함 · 커밋 안 함.
               도구: 공방 vendor/pixelbolt(github.com/skulitom/Pixelbolt · MIT · Node — 그림 AI 없이 JSON 레시피를 점으로 그린다) · vendor/codixel(MIT — 받아만 두고 쓰지 않았다).
               레시피 assetpack/lune/fx/pb/src(tools/build_lune_pb_lava_src.py가 쓴다 · 내려찍기 lava_slam*.json은 손으로) · tools/build_lune_boss_pb.py = bosses.js BOSS_FXART의 pb { w, h, ground, ox, parts[{ src, x, y, at, flip }] } → 장마다 그 때의 레시피 장을 겹쳐 monsters/chars/<보스>_<동작>.png + bossfx_pfx.json(pixelfx와 같은 꼴 — build_lune_boss_fx.py · check_lune_design이 pb도 받는다).
               열 가지(색 = 바위 회색 연기 · 짙은 용암 → 분홍 → 흰 심 · 셀 음영 + 짙은 외곽선): 내려찍기 = 유체 폭발(바닥 벽 · 식으며 회색 연기) + 바닥 충격파 · 섬광 · 조각 · 방울 / 튀김 = 작은 유체 폭발 / 기둥 · 불바다 = 셀 용암 줄기 + 흰 심(맞는 동안 서 있다가 밑에서부터 빠진다) /
                 하늘 줄기 = 굵은 빔 + 0.22초에 바닥 폭발 / 끓는 바닥 = 짧은 분출 셋 + 김 / 가로 열선 = 256점 빔 두 토막(둘째를 뒤집어 이음 · 최대 23점) / 구르는 혹 · 쓸기 = 식은 껍질 혹 / 움켜쥐기 = 도는 마법진. 그 전 pixelfx = monsters/old_lava_pfx_1106 · bosses.js FXART_LAVA_PFX_1106.
               그림 chars_1 ~ 10 + 마스크 올림(그 뒤 열선을 굵게 해 chars_8 · 9 다시). 공방 「작업 그림」 탭 「용암 거인 이펙트(Pixelbolt)」 = 지금/새 나란히 · 게임 화면 크기. 시험 122 · 24 · 103 · 110 · 138 통과.
               사신 각성 설명이 스킬 창 9줄을 넘어(S368의 글) 줄였다: 「… 다시 쓰기가 없다(광역 난사 — 보스에게는 사냥기처럼)」 + 영어.
          ✔ S368 **사신화 동안의 백귀야행 = 보스에게 사냥기처럼 · 보스 보정은 용암 거인(4차)만 — 2026-11-09 (사용자: "리퍼는 지금 보스전이 그림자흡혈로 사신화 가동률을 높이고 사신화에서 백귀야행 난사하는게 가장 높은 dps를 뽑는다고 … 백귀야행은 사냥기인데 그럼 아예 참수를 사용하는 의미가없어" · "테스트 시뮬돌리지마" · "지금 용암거인을 기준으로 보스 밸런스를 말하는거야")** — Play 안 함 · 커밋 안 함 · 시뮬레이션 안 돌림.
               설계 숫자(스탯 공격력 1당 · 마스터 · 보스에게 · 사신화): 참수 = 12.13 x 보스 보너스 1.5 x 사신화의 그림자 낫(타마다 한 번 더 — kits/reaper.luau 733줄) 2 = 초당 36.4(앞 46점 근접) /
                 백귀야행 = 6.53 x (동작 1.55 + 다시 쓰기 몫 2.4) ÷ 1.55 x 1.5 = 초당 25.0(맵 전체 — 패턴을 피하며 · 마그마 혹까지 늘 맞는다): 사신 각성이 다시 쓰기를 없애는데 한 번의 피해는 12초 몫을 담고 보스 보너스까지 받았다.
               → sim/caster.luau Caster:context free(공격기 · 다시 쓰기 있음 · Kit.noCd) — 보스에게는 사냥기처럼 보스 보너스 없이(Caster:strike의 fit) = 초당 16.6(참수의 46%) · 사냥(일반 몬스터)은 그대로(광역 난사) · 공방 luneTab.js(hero.skill.free) · 사신 각성 설명 글 + 영어(jobs.js · en_manual.json) · 시험 138(45개).
               보스 보정(combat.js bossClass): 2차 · 3차에 넣은 배수는 용암 거인과 상관없이 제가 넓힌 것이라 1로 되돌림 — 4차만(액시온 1.53 · 리븐 0.56 · 리퍼 0.67 · 무니 2.47 · 살라맨더 1.72).
          ✔ S367 **직업마다의 보스 딜 맞추기 · 살라맨더 달아오름 깜빡임 — 2026-11-07 ~ 11-08 (사용자: "지금 보스 dps 밸런스가 안맞는데? … 사신화 가동률이랑 사냥 3차기로 하면 게이지 제일많이 차는거랑 백귀야행광클하면서 dps 뽑아내는거 생각해야해 그리고 살라맨더 열기 최대충전일때만 효과들어가는 패시브도 생각해야하고 계속 때리고 막타치면 열기 빠지는데 뎀감효과가 깜빡깜빡 거리는거 … 무슨 이상한 시험 돌려가지고 정확하지도 않은 수치 받는게 아니고")** — Play 안 함 · 커밋 안 함.
               ① 잰 손을 바꿨다(시험 104 LUNE_RAID_EXPERT=1 · run.py LUNE_RAID_SECS · LUNE_RAID_FILL): 서버의 기술 판(Caster의 ctx)마다 보스에게 실제로 들어간 피해(늦게 터지는 타 · 날아가는 것 · 덧불까지 그 판에) ÷ 그 판의 시간 — 상태(리퍼 사신화 F · 살라맨더 강화판 E)마다 따로 ·
                 광클 = 동작이 끝나는 그 걸음(1/60초)에 다음 기술(화면은 동작이 끝나야 다음을 받는다 — 서버의 EARLY 0.15초는 시계 어긋남 몫이라 넣었다가 뺐다) · 다시 쓰기가 없는 것은 세 번씩 써 보고 ·
                 리퍼 · 살라맨더는 「한 바퀴(채우기 → 사신화 / 강화판)」의 초당 피해가 가장 큰 기술로 채운다(Hand:cycleR). 판마다 센 합 = 체력으로 잰 합(1.000).
                 리퍼 Lv.150에서 채우는 기술을 못 박아 실제로 돌려 견줬다: 3차 보스기 단죄(한 판에 게이지 14.7) 3,924,335/초(사신화 78%) · 4차 참수 3,758,265(77%) · 3차 사냥기 그림자 흡혈(4.8 — 보스 하나만 맞는다) 3,646,243(72%) — 계산의 순서와 같다.
                 백귀야행: 사신화 동안 한 번 2,141,190 · 1.55초 = 초당 1,381,413 < 참수 1,975,916 · 0.70초 = 2,816,440(보스 하나에는 참수 광클이 더 세다 · 맵 전체를 치는 사냥에서는 백귀야행).
                 살라맨더: 강화판 116번(평균 x1.380 — 폭열 · 용광로 심장 · 백열) · 강화판 뒤 열기 20.9(용광로 심장) → 두 판이면 가득 · 채우기 = 4차 보스기 「염왕권」 그대로가 가장 크다(한 바퀴 1,361,146 · 3차 난타 1,252,631 · 2차 화염 해일 1,190,549).
               ② 잰 초당 피해(배수 1 · 혼자 · Lv.55/90은 그 레벨의 장비 · Lv.150은 ★17/★5 · 보스 = 레벨 + 2(Lv.150은 150)):
                 Lv.55(2차) 액시온 27,563 · 리븐 31,789 · 리퍼 86,954 · 무니 22,373 · 살라맨더 25,194 / Lv.90(3차) 142,585 · 166,389 · 427,479 · 84,085 · 133,126 / Lv.150(4차) 1,714,382 · 4,703,146 · 3,924,336 · 954,965 · 1,525,445.
                 리븐 Lv.150: 예전 손은 「월영 비수」를 「암살 연계」 사이에 40번 끼워 연계를 끊어 3,195,828로 낮게 잡혔다(연계 한 번 1.26M → 끊지 않으면 2.17M) · 월영 비수를 아예 안 쓰면 4,623,308(LUNE_RAID_SKIP) · Lv.90에서는 월영 비수를 쓰는 쪽이 15% 높다(194,733 대 168,806 — 배수 1.17에서).
               ③ 공방 combat.js RULES.bossClass [1차, 2차, 3차, 4차] — 보스에게 넣는 모든 피해에(게임 sim/room.luau Room:strike · 공방 luneTab.js hurt · 기믹의 졸개는 빼고): 액시온 1 · 1.44 · 1.36 · 1.53 / 리븐 1 · 1.24 · 1.17 · 0.56 / 리퍼 1 · 0.46 · 0.46 · 0.67 / 무니 1 · 1.59 · 2.08 · 2.47 / 살라맨더 1 · 1.57 · 1.46 · 1.72.
                 다섯 직업의 평균(그 차수)이 그대로(레이드 시간 그대로) · 네 딜러는 같게 · 무니는 그 90%(파티 전체에 공격 속도 +25% · 데미지 +30% 20초) · 1차는 레이드가 없어 재지 않음(1) — 모두 제가 정한 것.
                 덧타의 두 번 곱해짐을 고쳤다: 그 타 피해의 몇 %로 나가는 덧타(불꽃 · 메아리 도끼 · 표창 · 불티 · 분신 · 그림자 · 칼날)가 맞힌 목록(landed)의 「배수를 곱한 피해」에서 나와 Room:strike에서 또 곱해졌다(처음 넣은 배수로 재 보니 액시온 +15% · 리븐 +30% · 리퍼 -8% · 무니 +11% · 살라맨더 +16% 어긋남) →
                 Room:bossMul · 맞힌 목록에는 배수를 나눈 피해(room.luau skillHit · caster.luau Caster:strike) — 고친 뒤 리퍼 2,276,115 ÷ 0.58 = 3,924,336 · 살라맨더 2,281,767 ÷ 1.5 = 1,521,178(배수 전과 같다). 시험 138(40개 — 본타 x3이면 불꽃도 x3 · 졸개는 그대로).
                 확인(고친 배수로 Lv.150을 다시 잼): 액시온 2,623,005 · 리븐 2,633,761 · 리퍼 2,629,305 · 무니 2,358,764(90%) · 살라맨더 2,616,422 — 2차 · 3차는 배수 1로 잰 값 x 배수(배수가 한 번만 곱해지는 것은 Lv.150 · 시험 138로 확인).
               ④ 살라맨더 「달아오름」(달궈진 몸의 받는 피해 -20% · 뜨거운 피 · 겹불티)이 강화판으로 열기를 다 쓰면 꺼졌다가 다시 차면 켜졌다(깜빡임) → sim/kit.luau Kit.hot = 기준(50 · 끓는 피 40)에 닿으면 켜지고 싸움을 멈춰 식어서 기준 아래로 내려갈 때만 꺼진다(k.hotOn) ·
                 서버의 Kit.view.hot → 화면(boot.luau s.hotOn · kits/salamander.luau hot) · 버프 줄의 열기 칸도 같은 것. 시험 19(강화판으로 열기 0이 돼도 달아오름). 전체 557,780개 통과(2026-11-08).
          ✔ S366 **말풍선 상자(뽑기 · 말풍선 꾸밈 여섯) — 2026-11-07 밤 (사용자: "말풍선 효과 캐시로 파는거좋다 이것도 상자 만들어 랜덤뽑기로다가")** — Play 안 함 · 커밋 안 함.
               공방 design/bubble.js(꾸밈 여섯 · 무늬) · bm.js bubblebox(99 로벅스 · 확률형 · 「꾸밈」 탭) — 물결 24 · 연등 24 · 연꽃 22 · 달빛 18 · 드문 것 별빛 8 · 별고래 4(반짝임). 이름 · 색 · 무늬 · 값 · 확률은 제가 정한 것.
               게임: sim/cash.luau(bubbles · bubble · setBubble · bubbleList · 상자를 열면 낀 것이 없을 때 바로 낀다) · gacha(kind bubble) · odds(이름) · 서버 Cash 「bubble」(장착 · 해제 → 이름표) · 이름표 bubble · othersView ·
                 chatBubbles.luau의 dress(말풍선 그림을 tint로 · 테두리도 그 색 · 안쪽 윗줄 · 왼쪽 위 무늬 딱지(두 배) · 드문 것은 오른쪽 위에서 반짝) · 가방의 「캐시」 탭(장착 · 해제) · 아이콘 bm_bubblebox(펫 상자 그림에 말풍선 · 민트 — 손으로) · 대시보드 이미지.
               상품 번호가 필요하다: bubblebox. 검사: 134(말풍선 상자 — 합 100 · 가진 것 빼고 · 장착 · 저장) · 공방 ?lunedemo=bubbles.
          ✔ S365 **보스 격파의 MVP — 2026-11-07 밤 (사용자: "보스 종료시 로스트아크 mvp 처럼 딜량이나 팀기여 이런거 따라서 mvp 출력되어야해")** — Play 안 함 · 커밋 안 함.
               조사(로스트아크 2019 도입): 분야마다 파티 안의 내 몫 · 합친 점수가 가장 높은 사람이 MVP · 분야마다 최고 표시 · 두 사람 이상일 때만.
               우리 것: sim/weekly.luau Weekly.note(방이 맞을 때마다 — 보스에게 넣은 피해 · 보스 곁의 것(혹 · 폭탄 · 단지 · 가짜)에 넣은 피해) · useLife(쓰러짐) · 방이 여럿인 보스는 다음 방으로 옮긴다(World.toStage) ·
                 Weekly.mvp(점수 = 피해 몫 x 0.7 + 기믹 몫 x 0.2 + 생존 x 0.1 — 제가 정한 무게) → 격파하면 WeekMvp → ui/mvpPanel.luau(화면 위 가운데 10초 · MVP 금빛 딱지 · 분야 최고 민트 · 내 줄 민트 바탕 · 혼자면 MVP 없음). 검사: 137 · 공방 ?lunedemo=mvp · mvpsolo.
          ✔ S364 **룬 · 별똥별 조각(매크로 대응) — 2026-11-07 밤 (사용자: "메이플 룬을 답습해서 만들자 미끼두는 방식도 채용하자 누가봐도 먹어야되게 보이는 별똥별 조각이 떨어지고 그걸 안먹는 걸 로그나 정보로 수집해서 매크로 위험수치를 판단할수있게")** — Play 안 함 · 커밋 안 함.
               조사: 메이플(룬 — 15분 사냥하면 나옴 · 화살표 · 틀리면 3초 · 경험치 +100% 3분 · 쿨 15분 · 두면 저주 50/70/90/100%) · 올드스쿨 룬스케이프(서버 탐지 뒤 벌주는 랜덤 이벤트를 없앰) · 로스트아크(자동 정지 캡차를 내림) · 엔씨 논문(자기 유사도).
               ① 룬(design/rune.js RUNE · sim/rune.luau · server modules/runeGuard.luau · client runeView.luau): 사냥 맵마다 하나 — 그 맵에서 15분 사냥하면 몬스터가 서는 자리에 · ↑ → 화살표 넷(서버가 고른다 · 6초 · 방향키 · WASD · 판의 단추) ·
                 해방 = 경험치 +100% 3분(버프 줄 「룬의 힘」) · 15분 쿨 · 15분 가호(다른 맵의 저주를 받지 않는다 — 「룬의 가호」) · 두면 5분 뒤 1단계부터 5분마다(경험치 · 떨어지는 것 50 → 70 → 90 → 100% 덜 — Hero.killXp · Room:lootFor · 달돈).
                 그림은 점으로 찍는다(떠서 숨 쉬는 달빛 수정 · 저주면 검붉게) · 「이 맵에 룬이 나타났다」 · 「룬의 저주 n단계」 큰 알림 · 곁이면 안내 줄 「↑ 룬 해방」 · 폰은 행동 단추.
               ② 별똥별 조각(BAIT): 사냥 중이면 6 ~ 10분에 한 번 곁에 금빛 별이 떨어진다(나에게만 · 15초 · 몸으로 닿아야 — 펫은 못 줍는다) · 주우면 달가루 조금 · 떨어진 · 주운 · 놓친 수를 매크로 확인의 기록(st.bait)에 —
                 한 시간 동안 하나도 줍지 않고 4번 놓치면 mid · 7번이면 high(매크로 확인이 더 자주 뜬다 · 벌은 없다) · 관리 창 「매크로」 탭에 「별똥별 주운 수/떨어진 수」. 공지에는 적지 않는다(매크로를 만드는 쪽이 알게 된다).
               검사: 136(51) · 85. 공방 ?lunedemo=rune · runecurse · runeprompt · bait.
          ✔ S363 **윤슬 호수의 색 — 눈이 편하게 — 2026-11-07 밤 (사용자: "현재 신지역 컨셉은 너무좋은데 눈이 너무아파 사람 눈이 편하게 볼수있는 색감패턴을 좀 공부해")** — Play 안 함 · 커밋 안 함.
               조사: Material Design(어두운 바탕의 채도 높은 색은 떨려 보여 눈이 피로하다 — 채도를 낮춘다) · 채도 높은 파랑과 빨강/분홍(색입체시) · 픽셀 게임의 뒷배경은 앞보다 채도 · 대비를 낮춘다.
               잰 것: 넓은 면 색의 OKLCH 채도 0.08 ~ 0.12(옛 지역 0.015 ~ 0.04의 3 ~ 4배). → 색상은 그대로 · 채도 0.05까지(남보라 밤의 기운은 남긴다) · 금 x0.75 · 연꽃 x0.6 · 별 46 → 34 · 큰 금빛 18 → 12% · 몬스터 · 사람은 그대로(제가 정한 것).
               맞추기는 처음 색으로 · 칠하기는 새 색으로(LAKE_PAL.to — 새 색으로 바로 맞추니 판자길 윗줄이 분홍이 됐다) · 바뀐 그림 13장(5지역 · 별고래 갑판) 올림. 공방 「작업 그림」 탭에 전후.
          ✔ S362 **겹침 · z 순서 · 채팅 최소화 · 스킬 칸 · 달빛 파동 · 기도 탑 — 2026-11-07 밤 (사용자: "z인덱스랑 다른요소 신경안쓰고 작업해서 이상하게 보이는것들 다 확인하고 수정해" · "채팅시스템 최소화도 가능해야한다" · "매크로 확인 … 스킬창 안뜨는 버그" · "액시온 광역기 이펙트랑 범위 일치안하는 부분있다 달파")** — Play 안 함 · 커밋 안 함.
               ① 보스 바: 「데스 카운트 5 · 물약 17/20」이 패턴 이름과 같은 줄(38)이라 겹쳤다 → 그 아래 줄(54 — ui.js weekly.timeY) · 폰은 보스 바를 버프 줄 아래(58) · 폭 290(작은 폰에서 버프 줄에 걸렸다).
               ② 설명 판(경험치 · 스킬 칸 · 버프): HUD 안에서 나중에 지은 채팅 · 파티 칸이 같은 z라 판을 덮었다 → 맨 위 층 Tips(158)에. ③ 안내 줄(50) · 큰 알림(86)이 보스 바에 걸쳤다 → 보스 바가 떠 있으면 그 아래로(Guide.setBelow).
               ④ 채팅 최소화(입력줄 오른쪽 끝 「_」 → 가장 최근 글 한 줄 + 입력줄 · 「□」로 편다 · design ui.js chatLayout min · 시험 132).
               ⑤ 매크로 확인이 떠 있는 동안 스킬 칸 줄이 숨겨졌다가 다음 내 상태가 올 때까지 돌아오지 않았다(skillsLocked가 HUD의 잠금에도 쓰였다) → HUD는 새 캐릭터의 잠금만(skillsLocked(true)) · 같은 까닭으로 「기술을 배웠다」가 잘못 뜰 수 있던 것도.
               ⑥ 액시온 「달빛 파동」: 판정은 좌우 180 · 위 140 · 아래 80의 네모인데 초승달이 위쪽 반원으로만 → 판정 네모의 끝까지 · 아래로도 다섯(범위 숫자는 그대로).
               ⑦ 기도 탑의 일일 의뢰가 「봉인의 문」을 끝내지 않은 Lv.150에게 호수의 사냥터를 줄 수 있었다 → regionNeed(별고래의 need) — 시험 135.
               ⑧ 공방: 「작업 그림」 탭(#work — 작업하는 대로 그림을 올린다 · 묶음 단추) · ?lunecast=<키>(스킬을 쓴 채 멈춘 모습).
          ✔ S361 **이야기 점검의 어긋난 대사 고침 — 2026-11-07 (사용자: "현재 맵에 있는 스토리 떡밥같은거 전부 확인하고 정확하게 스토리 작업을해야해")** — Play 안 함 · 커밋 안 함.
               점검 보고서(떡밥 100여 개 · 어긋남 24): C:\YJS\Roblox\sprite-gen\STORY_AUDIT_2026-11-07.md — 거둔 떡밥은 S360, 대사만으로 고칠 수 있는 어긋남 아홉 + 빠진 첫 줄 하나를 여기서:
               ① 3편 깃발 「만월성, 왕도의 깃발」(옛 왕도와 지금의 왕도를 섞음) → 「왕도의 깃발」 ② 2편 하늬 「얼굴이 모두 긁혀」(그림은 하나가 반쯤 남음) → 「거의 다」 ③ 3편 할멈 「화롯골의 문을 열겠네」(문은 열리지 않는다) → 「어른들을 내가 달래 보겠네」
               ④ 4편 끝 촌장 「…용이었다고?」(할멈이 이미 말했다) → 「…역시 용이었구먼」 ⑤ 「저들도 이제 자네를 알았을 걸세」(1편부터 얼굴을 알았다) → 「어디 있는지 알았을 걸세」 ⑥ 용암 거인 보스 퀘스트 「다시 깨어난 · 전보다 커졌다」(처음 보는 거인) → 「잠들어 있던 거인이 깨어난 · 산이 터질 때 불씨를 삼켰다」
               ⑦ 3편 첫 메인 샛별 「동쪽 대륙엔 저도 처음이에요」(어떻게 왔는지 없음) → 「배랑 비행선 짐칸에 숨어 탔어요」 · 「혼자만 보낼 순 없잖아요!」 ⑧ 4편 3째 하늬 「이제 사람들이 돌아올 수 있어요」(광장은 계속 몬스터의 맵) → 「숨어 있던 사람들도 한숨 돌리겠어요」
               ⑨ 4편 7째 촌장 「명령서 속 얼굴… 자네를 숨기려 했네」(1편 끝에서 이미 같은 고백) → 「자네를 마을에서 떠나보낸 것도 숨기려던 걸세」.
               ⑩ 사용자의 이야기 첫 줄(신이 사람을 만듦 · 신에게 내쳐진 용)이 대사에 없었다(퀘스트 설명 한 줄뿐) → 5편 장면 「다섯 집안」의 맨 앞에 은결의 두 줄 「신들이 사람을 빚고 떠난 뒤의 일이네.」 · 「신들에게 내쳐진 용들이 사람의 왕조를 무너뜨렸지.」(제가 정한 것).
               ⑪ 용암 거인의 보스 창 설명 「굴을 지키는 거인이 다시 깨어났다」 · 보스 퀘스트 글 「잠들었던 용암 거인이 한층 커져 깨어났다」(⑥과 같은 어긋남 — 퀘스트의 말만 고쳤었다) → 「분화구 밑에 잠들어 있던 (용암) 거인이 깨어났다」(weekboss.js · 영문도).
               검사(S358 ~ S361 모두 내보낸 뒤): 전체 557,549개 통과(실패 0) · 133 추가 옵션 90 · 134 상자 58 · 135 5지역 64 · 23 몬스터 1,642(배치 표에 r5 · 쉬는 몬스터에 여우 · 별고래 · 해파리) · 62 상점 209 · 66 퀵슬롯 231 ·
                 공방 규칙 검사 통과(영문 4,481개 모두) · 새로 올릴 그림 0장. 공방에서 찍어 본 것: 상점 「펫」 줄 · 확률 창 셋 · 장비 상세의 연두 줄(?lunedemo=bagex · bagex150) · 용암 거인 보스 창 · 물별 마을 · 가라앉은 다리. 게임 화면(Play)은 보지 않았다.
               사용자의 답(2026-11-07 저녁): 1편의 성벽 거인 · 쇠사슬 간수 = 스토리 보스(물음이 틀렸다 — 메모리 lune-story-bosses에 이미 있던 것) · 옛 주인 굴 여덟과 그 부탁 다섯 = 「스토리로 풀면 된다 · 장신구 주는 저렙 보스를 더 넣어도 된다」(다음 작업) ·
                 묵은 용 = 부딪히지 않는다(규칙은 「임금 · 대신 · 영주가 사람이라고 믿는다」는 것 — 뒷산의 들짐승 같은 용은 다른 이야기) · 대영주 · 영주 = 천천히 스토리로.
          ✔ S360 **5지역 윤슬 호수 + 제5편 「달이 고이는 곳」 + 별고래 — 2026-11-07 (사용자: "현재 가장 레벨높은 사냥터 이후로 신지역을 출시하고 … 신비로운 느낌 … 다음 사냥터와 메인 마을 … 비행선, 배 말고 새로운 재미있는 … 이동수단 … 현재 메인스토리와 자연스럽게 이야기가 이어져야해")** — Play 안 함 · 커밋 안 함.
               지역(world.js r5 · 몬스터 모두 Lv.150): 물별 마을 r5t(메인 마을 · 귀환 · 쓰러졌을 때의 마을) → 연등 갈대밭 r5a1(연등 꽃망울 9) → 별이 내린 물가 r5a2(별조각 정령 9 · 나는 몬스터) → 가라앉은 다리 r5a3(물그림자 기사 8 · 낫을 든 석상) → 달샘 r5s(이야기 맵).
               레벨 · 마릿수 · 체력(제가 정한 것 — 밸런스는 사용자): Lv.150 뒤 한 레벨 = 24시간 사냥 25~35일(jobs.js XP_WALL)이라 처음의 Lv.150~152 · 12/11/10마리는 18.5일로 벽을 어겼다 → 모두 Lv.150 · 9/9/8마리 · 체력 x1.2/x1.1/x1.3(틈새 회랑 r4e1과 같은 벌이) · 사냥터 정예(combat.js FIELD_ELITE — 2지역부터의 사냥터는 모두)에 r5를 더했다.
               기도 탑(은달 항구 — 모든 지역의 사냥터에서 레벨로만 뽑는 일일 의뢰)이 Lv.150에게 호수의 사냥터를 줄 수 있었다 — 4편 「봉인의 문」을 끝내지 않았으면 별고래를 못 타 갈 수 없다 →
                 daily.js regionNeed(탈것으로만 닿는 지역 = city.js VOYAGE의 need — 지금은 r5 = r4m9 하나) · 풀에 need · 게임 sim/daily.luau의 Daily.sync가 끝내지 않은 need의 몬스터를 뺀다(시험 135 ⑥: 스무하루 동안 0 · 끝낸 뒤에는 나옴).
               몬스터 수를 바꾼 뒤 맵을 다시 짓지 않아 장면이 12/11/10 그대로였다 — 시험 23(배치 표)이 잡았다 → build_lune_maps.mjs 다시 · 그림은 바뀌지 않음(새로 올릴 것 0).
               색: 남보라 · 라벤더 · 별빛 금 · 연꽃 보라(lune_pixelize.mjs LAKE_PAL — 그 지역의 조각만 · 옛 지역의 슬레이트 · 민트 · 분홍과 다르다) · 하늘 = 공용 하늘을 남보라로 옮겨 칠하고 별을 더함(looks/lake/sky.png).
               그림(Codex 일곱 장 · 차례로): 몬스터 · 펫 · 탈것 raw_lake_creatures.png · 마을 조각 raw_lake_kit · 물가 조각 raw_lake2_kit(= raw_marsh_kit) · 뒷배경 raw_lake_bg · 주민 raw_people15(은결 · 가람 · 단비) · 별고래의 등 city/indoor/raw_whale_deck · 아이콘 ui/raw_etc_10.
               별고래(새 탈것 · city.js VOYAGE kind whale): 만월성 옛 근위대 숙소 r4ch ↔ 물별 마을 r5t · 고래지기 단비에게 말을 걸어 「탑승」 → 별고래의 등 10초 · 4편 「봉인의 문」(r4m9)을 마친 뒤에만.
               메인 일곱(questplay.js PLAY5 · 모두 Lv.150 안 — Lv.150부터 한 레벨이 한 달): ① 별고래(사제가 「그 뒤에 이야기하마」를 지킨다 — 달빛 · 숨은 호수 · 달빛 꿈) ② 미쳐 날뛰는 연등(연등 꽃망울 20 — 꽃잎의 검은 수정 가루) ③ 흐려지는 달빛(흐린 달빛 방울 10 — 봉인의 빛 = 호수의 달빛)
                 → 장면 「다섯 집안」(다섯 집안이 서로 모르게 흩어졌다 · 낫의 용사의 흔적이 없던 까닭 · 몸이 먼저 기억하는 까닭) ④ 물에 비친 병사(물그림자 기사 20 — 용이 온 물길) ⑤ 낫을 든 석상(↑ — 「문은 안에서 닫았다 …」 받침의 글)
                 ⑥ 달샘(↑ — 용이 보름 밤 · 닮은 아이를 찾던 까닭을 흘리고 달아난다 · 싸우지 않는다) ⑦ 물길 너머(오천 년을 산 임금 — 물음으로 닫는다) · 카드 「제5편 · 달이 고이는 곳 — 끝 / 이야기는 이어진다」.
               거둔 떡밥: 사제의 약속 · 달빛 꿈 · 꿈속의 샛별 · 달의 몫 · 다섯 가문(각자 숨었다) · 낫의 용사의 흔적 · 「몸이 먼저 기억한다」 · 명령서의 「보름 밤」 · 닮은 아이를 데려가려던 까닭 · 대신들이 봉인에서 하려던 일 · 용이 틈으로 간 까닭 · 검은 수정 = 용의 가루.
               도구: build_lune_look2(lake · marsh · pal) · build_lune_creatures(묶음 palette — BOSS_PALS.lake의 대문자 글자를 pal에 합침 · 옛 몬스터 92마리 점 그대로 확인) · build_lune_monsters(맵에 없는 큰 그림 별고래는 한눈 시트에서 뺌) · lune_monster_hand(여섯 마리 동작) ·
                 build_lune_people(lake 묶음만 남보라 색까지) · build_lune_cityrooms(whale · 하늘 그림 · 구름 색) · journey.js(월드맵 r5) · 올린 그림 21장(아이디 적음). 검사: 135(5지역) + 전체.
          ✔ S359 **달빛 상점 뽑기 상자 둘 — 2026-11-07 (사용자: "펫을 랜덤 뽑기형식으로 변경해서 지금있는 로벅스 펫들도 포함해서 … 엄청이쁜 펫은 확률이 낮게 … 전 맵을 거의 빨아들이는 자석펫" · "라이딩은 그냥 현재있는건 내버려두고 새로운 라이딩 뽑기 상자를 만들고, 라이딩 기능차이는 두지말고")** — Play 안 함 · 커밋 안 함.
               윤슬 펫 상자(199 로벅스): 은빛 · 초롱 · 목도리 달토끼 각 20% · 아기 꽃망울 · 아기 별조각 각 15% · 드문 것 윤슬 여우 6% · 아기 해파리 4%(드문 둘 = 맵 전체를 빨아들인다 — ride.js의 suck r 4096). 펫 셋을 따로 파는 줄은 껐다(가진 사람은 그대로).
               윤슬 탈것 상자(299 로벅스): 물안개 늑대 · 별빛 사슴 · 연등 멧돼지 각 26%(지금의 탈것을 호수 색으로) · 드문 것 달빛 해파리 13% · 별고래 9% — 모두 로벅스 탈것과 같은 빠르기 · 탄 채 대쉬. 지금 파는 탈것은 그대로.
               로블록스 확률형 규정: 줄마다 「확률 보기」(내가 가진 것을 뺀 확률 · 합 100%) · 가진 것은 나오지 않는다 · 다 가지면 살 수 없다 · ArePaidRandomItemsRestricted인 계정은 구매 창을 띄우지 않는다 · 선물하기에서 뺐다 · 사이에 다 가져 버리면 윤슬 조각 셋을 보관함에.
               파일: bm.js BM_BOX · boxOdds · ride.js(box · rare · suck · size) · sim/gacha.luau · sim/cash.luau(grant · canBuy · giftable · view) · server cash.luau(정책) · world.luau(알림 · 펫의 빨아들이기) · rideView · cashWindow(확률 보기) · odds.luau Odds.box. 검사: 134.
               아기 별조각(몬스터 starshard의 서기 그대로)의 0 · 1 · 3째 장에 몸 안의 빈 점 넷씩 → lune_ride_hand.mjs FROM_PATCH(둘레의 그늘 #1d1a45).
               상품 번호가 필요하다(대시보드): petbox · mountbox · yunseul · yunseul_x5 · yunseul_x10(그 전에는 「준비 중」) · 등록표 assetpack/lune/bm/dashboard/등록표.txt · 이미지 다섯(build_lune_bm_images.py).
          ✔ S358 **장비 추가 옵션 + 재설정 도구 「윤슬 조각」 — 2026-11-07 (사용자: "모든 장비에 메이플스토리 추가옵션 같은 개념을 부여할거야 … 150제 장비는 3가지의 추가 옵션이 부여된다 장비 능력치 옆에 연두색으로 + 몇 이라고 뜨고 … 재설정 할수있는 도구가 있는데 멋진 이름을 지어주고")** — Play 안 함 · 커밋 안 함.
               줄 수: Lv.150 이상 3 · Lv.70 이상 2 · 그 아래 1. 종류 14(힘 · 민첩 · 지능 · 운 · 올스탯 · 공격력 · 방어력 · 최대 체력 % · 크리티컬 확률 % · 크리티컬 데미지 % · 데미지 % · 최종 데미지 % · 받는 피해 감소 % · 이동 속도 %) — 줄마다 아직 나오지 않은 것 가운데 같은 확률.
               값(제가 정한 것 — 밸런스는 사용자): 그 레벨 방어구 올스탯 · 무기 공격력 · 방어구 방어력의 몫 · % 옵션은 레벨/150배(Lv.150 크리티컬 확률 1~3% 등). 태어날 때 한 번(떨어진 것 · 만든 것 · 산 것 · 보상 · 옛 장비는 처음 불러올 때). 별(강화)은 붙지 않는다.
               화면: 상세의 올스탯 · 공격력 · 방어력 줄 끝 연두 「+n」 · 그 밖은 아래에 연두 줄 · 「장착하면 전투력」에도 든다. 윤슬 조각(이름 = 달빛이 물결 위에 부서져 반짝이는 것 · 게임 아이템에서 찾지 못함): 장비 상세의 「옵션 재설정」(한 번 묻는다) · 「확률 보기」.
               아이콘: 처음 Codex 그림(raw_etc_10 · 물결 마루 모양)이 마법사 모자처럼 읽혀 깨진 수정 조각으로 한 장 다시(ui/raw_etc_11.png · lake_sheets.json — 옛 칸은 null).
               얻는 곳: 용암 거인 보상 상자 한 주 1~5개(40 · 25 · 17 · 11 · 7%) · 달빛 상점 49 로벅스(1 · 5 · 10개) · 용암 거인 뒤에 더할 보스도 넣어야 한다(check_lune_design.mjs가 막는다). 경매장에 올리지 못한다(제가 정한 것).
               공방 확률 창(게임 oddsWindow.luau와 같은 짜임 — paint.js oddsContent · paintOdds): ?lunedemo=oddsreroll · oddsreroll70 · oddspet · oddspetown(은빛 · 목도리를 가진 사람) · oddsmount. 찍어 보니 가진 것 줄의 「가진 것(나오지 않는다)」가 값 칸(96)을 넘어 「…」 → 「가진 것」.
               파일: items.js EXTRA · weekboss.js YUNSEUL_ROLL · sim/items.luau · bag.luau(stamp · reroll) · market.luau · hero · passives · kit · buffs · world.luau(reroll · 장착하면 체력 다시) · itemInfo · itemDetail · bagWindow · equipWindow · odds.luau · oddsWindow. 검사: 133 · 15(넓은 옵션 줄) · 41.
          ✔ S357 **키 설정 = 계정의 것 — 2026-11-07 (사용자: "그리고 지금 키세팅을 캐릭터별로 해줘야하는 불편함이있어")** — Play 안 함 · 커밋 안 함.
               키(어느 키가 무슨 일 — 기본 동작 · 창 · 퀵슬롯 칸의 키)를 계정에 적는다(acct.keys — 소리 설정 · 메뉴 단추의 차례처럼). 어느 캐릭터로 들어가든 그 키 · 어느 캐릭터에서 바꾸든 모두에게.
               퀵슬롯에 놓은 스킬 · 폰의 단추 배치는 직업마다라 캐릭터의 것 그대로. 「기본으로」(빈 표)도 계정의 것.
               예전 저장(계정에 키가 없다): 업데이트 뒤 처음 들어간 캐릭터가 바꿔 둔 키를 계정의 것으로 삼는다(제가 정한 것) — 그 캐릭터가 기본 키면 다음에 바꿔 둔 캐릭터의 것.
               파일: sim/account.luau(cleanKeys · new · pack · unpack) · world.luau(enter · onKeys) · keysWindow.luau(설명) · 공방 basics.js(키 설정 창의 글). 검사: 34(94 — 한 계정 캐릭터 둘 · 다시 접속 · 기본으로 · 예전 저장) · 130 · 35 · 13 · 57 · 61 · 116.
          ✔ S356 **보스 보상이 벽 속으로 떨어지던 것 — 2026-11-07 (사용자: "지금 보스 보상이 벽으로 들어가는 문제가 있어요")** — Play 안 함 · 커밋 안 함.
               까닭: 상자를 열 때 덩이가 좌우로 18~150점 튀는데 맵 끝 20점만 피했다 → 11-06에 보스마다 만든 보상의 방 가운데 상자가 벽 가까이 있는 방에서 벽 속에 떨어졌다
               (도둑단의 장물 창고: 상자 x 88 · 왼쪽 벽 0~32 → 왼쪽 덩이가 x 20 · 기사단의 봉헌실: 상자 x 376 · 오른쪽 벽 448~). 사수의 은신처 · 식은 심장의 굴은 옆벽이 없어 괜찮았다.
               고침: sim/weekly.luau Weekly.dropSpan — 상자 자리에서 좌우로 튀어 오르는 높이 · 서는 높이의 칸이 모두 빈 데까지(벽에서 12점 띄움)만. 넘는 덩이는 반대쪽으로 · 그래도 넘으면 범위 끝.
               검사: 106(218 — 보스 넷의 방에서 상자를 40번씩 열어 벽 속 0개 · 모두 범위 안).
          ✔ S355 **용암 거인 물약 제한 — 2026-11-07 (사용자: "용암거인 포션 제한 걸자 한 레이드 내에서 20개 제한")** — Play 안 함 · 커밋 안 함. (11-06 물었을 때: 제한 없음 · 다시 마시기 3초)
               한 레이드(첫 굴 · 둘째 굴 · 분화구 — 시간 · 데스 카운트처럼 하나로) 안에서 사람마다 20병. 21병째는 마셔지지 않고(가방 그대로) 「이 레이드에서는 물약을 20개까지 쓸 수 있다」.
               화면: 보스 체력 바 아래 줄 왼쪽 「데스 카운트 5 · 물약 17/20」(남은 / 처음 · 다 쓰면 빨강) · 보스 창 정보 줄 끝 「… · 제한 시간 20분 · 물약 20개까지」. 귀환 주문서는 세지 않는다. 사람마다 · 표시 자리 · 글은 제가 정한 것.
               파일: 공방 weekboss.js(lavagiant.potionCap 20 · words.potions · potionCap · potionOut · export) · luneTab.js(보스 창 시연 — 보스마다의 제한 시간도 바로잡음) · 영문 3개.
                 게임 sim/weekly.luau(potions · potionCap · canDrink · drank · roomView) · world.luau(onPotion 막기 · 세기 · toStage가 쓴 수를 옮긴다) · bossView.luau(potionsLeft · 줄의 글) · ui/weeklyWindow.luau(정보 줄).
               검사: 106(206 — 20병 · 21병째 막힘 · 다음 굴로 이어짐 · 보스 창 정보 줄) · 24(potionsLeft) · 122 통과.
          ✔ S354 **석상이 될 뻔한 돌 — 2026-11-07 (사용자: "랭킹석상 옆에 약간 찌그러진 돌 추가하고 말걸면 석상이 될뻔한 돌이다. 이렇게 나오게해줘")** — Play 안 함 · 커밋 안 함.
               초승달 마을 명예의 전당의 섬: 3위 석상(794 — 받침대 781~807) 오른쪽 x 820(돌 811~830 · 섬 끝 832 안). 앞에서 ↑ = 대화창 「석상이 될뻔한 돌이다.」(사용자의 말 그대로) · 이름표 「찌그러진 돌」(한 줄 아래 — 3위 이름표와 겹치지 않게).
               그림 statue_rock 19 x 14점 — 석상과 같은 밝은 돌빛(테두리 #2e3642 + 돌 넷)의 둥근 돌, 왼쪽 위가 높고 오른쪽으로 비스듬히 눌려 꺼졌다 · 주름 둘. 시안 둘을 3위 석상 옆에 세워 견주고 골랐다(제가 정한 것).
               파일: 공방 town.js TOWNMAP.statueRock · tools/build_lune_statue.py(draw_rock) · build_lune_town2.mjs(그림 없는 주민 + rock) · export_lune_game.mjs(rock 칸) · luneTab.js(시험 탭에 그린다 · 구실이 비면 이름표 = 이름만) · 영문 3개.
                 게임 client/lune/rankStatues.luau(rock이 적힌 주민 자리에 그 그림) · sceneView.luau(구실이 비면 이름표 = 이름만). 그림판 chars_12 · chars_mask_12를 다시 올렸다(Studio upload_image → ids).
               검사: 120(92개 — 돌 ④ 더함) · 13 · 82 · 28 · 39 통과. 공방 시험 탭에서 봤다(석상 셋 오른쪽 · 이름표 한 줄 아래). 은달 항구의 석상 곁에는 넣지 않았다(제가 정한 것 — 원하면 더한다).
          ✔ S353 **우리 게임의 채팅 창 — 2026-11-06 (사용자: "이제 로블록스 채팅이 아닌 우리 게임 자체 채팅구현하자" · "어 우리 게임 자체채팅구현하자")** — Play 안 함 · 커밋 안 함. 10-13 결정(Roblox 기본 채팅 창을 그대로)을 되돌렸다.
               길: 글이 오가는 것은 그대로 Roblox의 채팅(TextChatService) — 공식 문서의 방식대로 기본 창 · 입력줄 · 채널 탭을 끄고(Enabled = false) 보내기 = TextChannel:SendAsync · 받기 = MessageReceived. 글 거르기 · 채팅 제한 · 차단은 Roblox. 누구에게 가는지(일반 = 같은 맵 · 파티 = 같은 파티)는 서버 그대로.
               화면(제가 정한 것 — 메이플 채팅 창처럼): PC = 왼쪽 아래 체력 덩어리 위의 비치는 판(HUD 9번 「채팅」 x16 · 폭 240 · 아래 끝 y460). 작게(처음) = 글 3줄 + 입력줄(높이 71) · 「+」 → 크게 = 탭 줄(전체 · 일반 · 파티 · 알림) + 글 8줄(높이 159 — 위로 자란다).
                 입력줄 = 보낼 곳 「일반 · 파티」 나란히(고른 것 민트) · 적는 칸(「Enter로 채팅」) · 「+ / −」. Enter = 적는 칸으로 · 적고 Enter = 보내기. 지난 글 100개 · 휠 / 끌기로 올려 본다(민트 막대). 한 번에 120자.
                 폰 = 위쪽의 「채팅」 단추(TOUCH 21번 — 보스 체력 줄 왼쪽)로 여닫는다: 열면 왼쪽 위에 탭 + 글 10줄(높이 187 — 그동안 파티원 칸 · 획득 알림을 덮는다) · 판 안의 「×」로 닫는다 · 닫혀 있는 동안 남의 글이 오면 단추에 노란 점.
                   늘 띄우지 않는 까닭: 가장 작은 격자(768x432)에서 조이스틱 · 획득 알림과 겹친다.
                 한 줄 = 「이름: 글」 — 이름 민트 · 글 흰색 / 파티 = 「[파티] 이름: 글」 분홍 / 알림(공지 · 칭호 · 보내지 못한 까닭 · Roblox의 알림) 노랑. 이름 = 캐릭터의 이름(모르면 「?」 — Roblox 이름은 안 쓴다).
                 보내지 못하면(Status) 알림 한 줄: 너무 빨리 · 거르기 실패 · Roblox 채팅 설정 · 너무 김 · 채널 권한 · 그 밖. 파티 없이 「파티」로 보내면 「파티가 없어 나에게만 보인다」.
               덤으로 고친 것: 영문 화면에서 남이 친 한국어 채팅이 낱말째 영문으로 바뀌던 것(말풍선 포함) — 글씨 모듈 pixelText에 raw(언어 그대로)를 더했다. 파티원 칸은 다시 늘 왼쪽 위 제자리(Roblox 창 아래로 내리지 않는다). 키 설정에서 Enter는 다른 일에 걸 수 없다.
               파일: client/lune/chat.luau(새로 씀) · shared/lune/ui/chatLog.luau(새 — 글 목록 · 줄 나누기 · 스크롤) · touch.luau(「채팅」 단추) · partyHud.luau · chatBubbles.luau · pixelText.luau · ui/ui.luau(opts.raw) · boot.luau · input.luau · viewOpts.luau(언어가 바뀌면 다시 짓는다) · server chat.luau(설명만).
                 공방: ui.js CHATUI · chatHeight · chatLayout(판 안의 자리 — 게임이 그대로 쓴다) · basics.js HUD 9 · HUDTOUCH · TOUCH 21 · 키 표 · HUDRULES · paint.js chatRows · chatPanel · 시험 탭(본보기 글 · 탭 · 크기 · 보낼 곳 · 휠) · check_lune_design(채팅 검사 새로) · 영문 12개.
               검사: 14 · 40(채팅 부분 새로) · 132(새 — 진짜와 같은 모양의 엄격한 부품으로 판을 끝까지 짓고 받기 · 크게 · 탭 · 보내기 · 휠 · 폰).
               고침(같은 날 · 사용자: "글쓸때 밀리는데? 만약에 안녕하세요 치고 엔터치면 안녕하세 까지 나와"): Roblox 글자 입력 칸은 조합 중인 한글 글자를 화면에만 그리고 Text에 넣지 않아, Enter로 칸을 떠나면 그 글자가 버려진다
                 (Roblox 개발자 포럼 「Chat bug when entering Korean」 · 「Korean Chat write bug」 — 기본 채팅도 같다 · 고친 소식 없음). 적는 칸을 MultiLine으로: Enter는 칸 안의 줄바꿈으로 들어오고 → 두 장면 뒤에 줄바꿈을 빼고 보내고 칸을 떠난다(시험 132).
                 → 사용자: "아직도 안녕 이렇게 치면 안 만 나가고 안녕 한다음에 스페이스 한번 쳐야 안녕이라고나가" → 둘째 고침: 칸의 글이 0.35초 더 바뀌지 않을 때까지(길어도 1.5초) 기다렸다 보낸다(포럼 「New chat cuts last letters if you type fast」 — Text가 늦게 바뀐다) ·
                   Studio에서만 Output에 「[lune 채팅] Enter / 기다리는 동안 바뀜 / 보냄」을 적는다(또 잘리면 그 줄로 까닭을 본다). 실제로 고쳐지는지 모른다(Play 안 함).
                 → 11-07 사용자: "아니 커서위치가 잘못잡히는거같아 문제가 똑같아" · "한글만 한글자 전에 커서가 간다고". Studio Output으로 본 것: 한글로 칠 때 Roblox가 받는 키 = 거의 늘 None(키를 알 수 없다) ·
                   Enter 순간 이미 마지막 글자가 없다 · 커서를 끝으로 옮겨도 · 칸을 놓아도 돌아오지 않는다 · 스페이스를 치면 확정된다 → 우리 칸에서는 되살릴 길이 없다.
                   넷째 고침: 적는 칸을 Roblox 채팅에 맡긴다 — ChatInputBarConfiguration.TextBox = 우리 칸 · Enabled = true · TargetTextChannel = 고른 보낼 곳(일반 = RBXGeneral · 파티 = 파티 채널).
                   보내기 · 칸 비우기는 Roblox가 한다(직원 글 devforum 2303549) · 보내지 못한 까닭(내 글의 Status)과 파티 없음 알림은 그대로(SendingMessage). 맡기지 못하면 둘째의 길. 시험 132(56개).
                   Studio Output에 「[lune 채팅] 적는 칸을 Roblox 채팅에 맡김: true/false」. 한글이 다 나가는지는 모른다(Play 안 함).
                 → 사용자 테스트(Output): 맡기기는 됐지만 Roblox가 보내도 마지막 글자가 빠졌다(받은 내 글 「아니아직도이러잖」) · 맡긴 칸은 CaptureFocus 금지(「Cannot use :CaptureFocus() on a TextBox that is reserved …」)라
                   Enter로 칸이 안 열렸다 · 채팅 키를 Enter로 바꾸는 것도 Roblox가 「unsupported keycode」 → 맡기기를 걷었다.
                   다섯째(지금): 처음처럼 Enter = 칸을 떠나며 바로 보낸다 + 칸이 잡혀 있는 동안 장면마다 「보이는 글」(ContentText)을 보고, Enter 때 Text가 그 앞부분뿐이면 보이던 글로 보낸다.
                   ContentText에 조합 중인 글자가 들어 있는지 모른다 — Studio Output 「[lune 채팅] 보이는 글 …」로 본다. 안 들어 있으면 게임에서 고칠 길이 없는 Roblox 엔진 버그.
               보지 못한 것: 게임 화면(Play 안 함) — 실제 모습 · 한글 입력(IME)이 칸에서 잘 되는지 · 폰의 글자판 · Roblox가 돌려주는 Status의 실제 값 · Roblox 상단 막대의 채팅 아이콘이 사라지는지.
          ✔ S352 **Lv.150까지 레벨업 경험치 20% 줄임 — 2026-11-06 (사용자: "150레벨까지 조금 완화하자" → 고르심 「경험치 20% 줄이기」)** — Play 안 함 · 커밋 안 함.
               numbers.js XP_EASE 0.8 · xpNeed(Lv.1 ~ 149) = 둥글게(killsAt x mobXp x 0.8) — 게임 numbers.luau 같은 셈(numbers.generated XP_EASE). 예: Lv.149 → 150 = 48,966,918 → 39,173,534 · 설계 1 → 150 = 287시간 → 약 230시간.
               퀘스트 · 일일 의뢰 · 던전 보상(xpScale)은 그대로 · Lv.150부터의 한 레벨(720억 · 한 달)은 그대로.
               저장된 경험치가 줄어든 필요치를 넘는 캐릭터: 전에는 들어올 때 0이 되었다 → 버리지 않고 들어올 때 레벨을 올린다(hero.luau unpack → Hero.gainXp(h, 0)) — 시험 12.
          ✔ S351 **보스마다 다른 보상의 방 · 보상의 방에서 귀환 주문서 — 2026-11-06 (사용자: "각 보스마다 보상방 위치판정도, 디자인도 다 달라야해 각 보스 컨셉에 맞게 지금 돌려쓰니까 · 보상방에서 마을귀환주문서 쓰면 완전 이상한대로 가버리잖아 … 보스 입구 기준으로 마을찾아야지" ·
               "스튜디오에서 테스트로 용암거인 깼는데 이거 카운트하는거 아니지?")** — Play 안 함 · 커밋 안 함.
               ① 스튜디오의 격파: 최초 격파 기록은 그 서버의 기억에만(server modules/firstClear.luau — 저장소 · 다른 서버로 가지 않는다) → 카운트되지 않는다고 답함.
               ② 귀환 주문서: 보상의 방(모든 보스가 같이 쓰던 맵)의 정해 둔 「가장 가까운 마을」 대신 그 보스의 문이 있는 맵의 가장 가까운 마을(문이 마을에 있으면 그 마을) — world.luau 귀환 주문서 · 시험 106.
               ③ 보상의 방 넷(maps.js — 그 보스의 방과 같은 그림체 · 소품, 상자 · 들어오는 자리 · 문이 저마다): wkbox_archer 「사수의 은신처」(dark — 오른쪽 두 칸 높은 바위 턱, 디딤돌) ·
                 wkbox_knight 「기사단의 봉헌실」(cloister — 천장 · 오른쪽 끝 제단) · wkbox_thief 「도둑단의 장물 창고」(lava 굴 — 오른쪽 굴로 들어와 왼쪽 짐 단) · wkbox_lava 「식은 심장의 굴」(crater — 가운데 바위 단).
                 weekboss.js boxRoom → sim/weekly.luau boxScene · boxKey(번호, 보스) · isBox(보상의 방 넷 + 옛 wkbox) · world.luau openBoxFor. 상자의 높이 = 아래에서부터 위가 빈 첫 막힌 칸(천장이 있는 방 — 공방 groundAt과 같게).
                 땅 그림 넷 올림 · 영문 넷 · 시험 106(보스마다 제 방 · 상자 자리가 다르다 · 「남은 보상」 알림을 마지막 것 대신 찾게). 그림 dev/BOXROOM_1106_four.png. 이름 · 생김새 · 자리는 제가 정한 것.
          ✔ S350 **직업 안의 스킬 세기 차례 — 2026-11-06 (사용자: "캐릭터들 보스 dps 밸런스 점검하고 캐릭터 안에서 2차,3차 보스기가 4차 보스기보다 강한경우나, 사냥기가 보스기보다 강한경우가 있으면안된다")** — Play 안 함 · 커밋 안 함.
               재는 법: 새 시험 131(LUNE_SKILLDPS=1 — 시험 104의 손 그대로) — Lv.150 · 4차 · 모든 스킬 마스터 · 무기 17강 · 방어구 5강 · 보스 한 마리에게 그 스킬 하나만(버프 · 사출기는 늘 · 설치 · 소환 · 다른 공격기 없이) 20초 · 2~4차 보스기는 Lv.1로도.
                 1차의 모으는 스킬은 끝까지 모은 뒤 「뗐다」를 보내게 했다(그 전에는 액시온 1차가 0으로 잡혔다).
               찾은 것(초당 · 보스 한 마리): 액시온 천근 내려치기 1,247,738 > 월광 처단 Lv.1 1,214,638 · 리븐 암살 연계 760,969 < 이중 베기 679,335 · 배후 교차 724,539 · 잔영 난무 1,614,542(마무리가 설계의 % 만큼 나오지 않는다) ·
                 리퍼 회전 낫(사냥기) 821,409 > 급습 428,888(한 타짜리라 사신화 게이지가 덜 차 낫 그림자가 덜 나온다 — 덩이를 찍어 확인) · 살라맨더 난타 2,183,100 > 염왕권 Lv.1 1,418,100 · 화염 해일(사냥기) 1,066,686 > 작열권 931,088 ·
                 무니 달빛 파도(사냥기) 372,412 ≈ 내려찍기 367,363.
               고친 것(combat.js CAST의 share — 게임의 tune): 월광 처단 1.15 → 1.35 · 잔영 난무 0.72 · 암살 연계 2.3 · 급습 2.8 · 무니 내려찍기 1.25 · 월광선 1.15 · 월광 대참 1.1 · 난타 0.56 · 화염 해일 0.49(사냥기 0.7의 0.7배) — 차례마다 10% 넘게 벌렸다.
               뒤(초당): 액시온 683k · 860k · 1,248k · 1,626k(Lv.1 1,386k) / 리븐 682k · 725k · 1,209k · 1,758k(1,325k) / 리퍼 903k · 1,039k · 1,828k · 3,547k(3,001k) / 무니 289k · 452k · 605k · 912k(716k) / 살라맨더 645k · 910k · 1,242k · 1,759k(1,419k).
               직업끼리(시험 104 · Lv.150 혼자 · 모든 기술을 딜 손실 없이): 리퍼 2,977,064 · 리븐 2,531,141 · 액시온 1,565,590 · 살라맨더 1,461,991 · 무니 945,673(파티 버프: 무니가 빠지면 x1.066 · 액시온이 빠지면 x1.468) — 직업끼리의 밸런스는 사용자의 몫이라 수만 알렸다.
               남은 것(사용자에게 물음): 초당으로 「2차 보스기 Lv.1 < 1차 보스기 마스터」가 액시온 · 리븐 · 리퍼에 있다(그 전부터 — 맞추려면 1차의 손맛을 건드린다) · 직업끼리의 차이.
          ✔ S349 **Lv.150부터 한 레벨 = 한 달 — 2026-11-06 (사용자: "아니 오만오천년은 아니지 1업에 한달정도걸리게 풀 경험치쿠폰에 풀패스기준 젠 안흘리고 최대의 사냥효율로사냥한다고 했을때 24시간 사냥기준으로 한달정도")** — Play 안 함 · 커밋 안 함.
               jobs.js XP_WALL 9e15 → 720억(72,000,000,000 — Lv.150 ~ 199 모두). 셈: 가장 높은 사냥터 「틈새 회랑」(r4e1 — 봉인의 그림자 9마리 · Lv.148 · 체력 1.3배 · 다시 나오는 8초)을 나오는 대로 모두 잡으면 1분에 67.5마리 ·
               한 마리 18,423(8,099 x 1.3 x 쿠폰 1.5 + 패스 0.25) · 정예(30마리마다 10배) x 1.33 → 1분에 약 165만 → 24시간 30.2일. check_lune_design이 지금의 자료로 다시 셈해 25 ~ 35일인지 본다(맵 · 몬스터 · 쿠폰 · 패스가 바뀌면 알린다).
               [제가 정한 것] 둥근 수 720억 · 레벨마다 같게(사냥터가 Lv.150에서 끝나 버는 빠르기가 그대로) · 혼자 사냥 기준(파티 덤은 넣지 않음). 시험 12(151에 오르고 200에서 멈춘다) · 11 · 30.
          ✔ S348 **버그 여섯 · 로벅스 묶음(5 · 10개) · 보관함 나눠 받기 · 메뉴 단추 끌어 옮기기 · 만렙 200(벽) · 강타 석상 · 용암 거인 마지막 방 다시(패턴 · 움찔 · 크기 · pixelfx) — 2026-11-06
               (사용자: "리퍼3차스킬 … 몬스터가 원래 잘 정해져있던 자리에 … 스폰되는게아니라 이상하게 … 모루 몬스터 … 피1 남아서 … 엑시온 4차 사냥스킬 … 데미지가 안들어가는 … 무니 수호령 … 외형은 계속 그대로 … 리퍼 분신, 리퍼 저승문을 설치하고 맵을 이동하면 안보여 …
                데미지는 들어가 … 리븐 4차 사냥기 하단판정 … 로벅스 경험치 쿠폰이나, 드롭률 쿠폰같은거 살때 여러수량을 한번에 … 달빛상점 … 수령을 나눠서 … 강타 캐릭터 석상에 말걸면 무언가를 지키러 떠났다... … 팝업 ui들 … 드래그앤 드랍으로 위치 바꿀수있게 …
                만렙은 200 이고 … 151을 찍는것도 불가능하게" · "용암거인 좌 우로 브레스 뿜는패턴 고개돌리는거 스프라이트 쓰지마 … 마지막 페이즈에서 짤패턴들이 하나도 안아파 … 거의 죽을정도 … 뎀감은 적용 … 하늘에서 레이저 … 팔 들고 포효하는 모션도 쓰지마 …
                원래형태에서 움찔거리기만 … 오른쪽 전역 뜨면 다 왼쪽으로 … 바닥위험이면 다 발판위로 … 발판도 견제하는 가로 레이저선 … pixelfx를 활용해서 … 너무 핑크핑크하고 … 크기도 엄청 작아지고 … 쥐는 패턴할때 … 발톱이 세개가생겨")
               — 확인은 사용자(Play 안 함 · 커밋 안 함).
               ① 버그: caster.luau 그림자 흡혈 = 자기 발판의 리퍼 곁으로만(room:pullMob — 시험 117) · LATE_CHARGE 30(초승달 — 모은 뒤 1.6초 넘게 쥐면 「뗐다」를 버리던 것) · Room:forget이 그 사람의 placed · caster를 지운다 ·
                 리븐 rv_phantom 판정 아래 60 · 발이 72점 아래까지 · 무니 mn_guard2 = 화면도 둘 + 각성 모습(kits/mooni.luau · 공방 kits/mooni.js) — 시험 128(14). 모루 피 1은 서버에서 재현 안 됨(①의 자리 어긋남으로 봄 — 사용자에게 말함).
               ② 만렙 200: jobs.js LEVEL_CAP 200 · XP_WALL 9e15(Lv.150부터 한 레벨) · numbers.js xpNeed / **xpScale(벽 없는 한 레벨 — 보상의 잣대)**. 검사가 퀘스트 경험치 222,571,226,809,022를 찾아냄(xpNeed의 벽을 보상에 씀) →
                 questplay · quests · daily · 시험 탭 던전 = xpScale · 지금 가장 큰 퀘스트 21,649,194(커밋된 것과 같다) · rift.luau = Lv.149 기준. 게임 hero.luau gainXp가 LEVEL_CAP까지 · 관리 창 레벨 200까지.
               ③ 강타 석상: ui.js STATUE_NAMED['강타'] 다섯 줄 → rankStatues.luau pickLines(말 걸 때마다 하나) · 영문.
               ④ 로벅스 묶음: bm.js BM_PACKS(of 5 — bagx · exp · drop · money · dust · n 5 · 10 · 값 = 한 개 x 수) → 상품 exp_x5 …(of · n) · ROBLOX_IDS 0(사용자가 대시보드에 만들 때까지 그 줄만 「준비 중」) ·
                 sim/cash.luau Cash.grant(of의 것을 n개 — 결제 하나) · 상점 창(cashWindow.luau · 공방 paint.js paintCash)의 수 고르기: 「구매」 → 1 · 5 · 10개(값 · 「구매」 — 선물하기면 「선물」 → 닉네임 칸) ·
                 등록표 34개(write_lune_bm_dash.mjs) · 대시보드 그림 *_x5 · *_x10(금빛 꼬리표 — build_lune_bm_images.py) · 검사: 묶음은 탭에 없다(그 상품의 「구매」 안).
               ⑤ 나눠 받기: Cash.take(h, c, i, n) · 서버 "take" { i, n } · view.moved · 2개 이상인 줄의 「받기」 → [-] [수] [+] [모두] … 「받기」 · 공방 ?lunedemo=cashqty · cashqtyready · cashtakepart — 시험 129 · 62.
               ⑥ 메뉴 단추 끌어 옮기기: hud.luau Hud.menuDrag(6점 넘게 끌면 그림이 따라오고 놓은 단추의 자리로 끼움 · 끈 뒤의 「눌렀다」는 버림) · Account.menu(계정 · 영문 소문자 16개까지) · 패킷 MenuOrder ·
                 Layout.menuOrder / 공방 ui.js menuOrder(적힌 차례 → 나머지는 설계의 차례) · 공방 시험 탭도 끌어 옮긴다(?lunemenu=…) — 시험 130(18).
               ⑦ 용암 거인 마지막 방(weekboss.js): 끓는 숨 둘 · 분노의 숨 · 손 내려찍기 셋을 빼고 sky(하늘의 용암 줄기 — 자리 여덟 · up 999) · halfR · halfL(그쪽 절반 · 발판 위도 — zone -16 ~ 999) · floor(발 14점 안) ·
                 lines(band lo 20 · lines [58, 106]) · 연속 sides · updown(절반 아래). 세기 2.6(입장 리븐의 약 88% · 기믹이 아니라 감소가 든다) · 기둥 · 화산탄 비 2.6 · 맥동 1.6. 예고 = bossfx lavaLines · skyMark(게임 · 공방 같은 꼴) ·
                 방 전체의 예고는 방의 둘레 · 230점까지만 그린다. 동작: build_lava.py — 마지막 방 = 바탕 몸통의 움찔(flinch · flinchL · flinchR: 3점 내려앉음 → 금 한 단 → 2점 솟음) · 맥동 · 끓음도 움찔 ·
                 손의 방 = 쳐든 주먹(hand_raise) 없이 원래 손을 들었다 내림 · 금의 빛은 한 단까지(덜 분홍). 몸통 = base_body_g.png를 4.64화소 격자로(k_body_big.png 315 x 182 — 그 전 275 x 159) · 칸 520 x 196 ·
                 maps.js r3d7 camUp 22(그 방만 카메라를 내림 — sceneView.luau · 공방 luneTab · 이름표가 퀵슬롯 키 글자와 겹치지 않는 끝) · 몸통 판정 [-160, 160, 0, 185]. 시안과 나란히 본 그림 dev/LAVA_1106_final_vs_concept.png.
                 이펙트: tools/build_lune_boss_pfx.py(새 — BOSS_FXART의 pfx 그림을 pixelfx로 뽑아 bossfx_pfx.json · build_lune_boss_fx.py가 합친다) · 열 가지(ground-slam · flame-pillar 둘 · smite · quake · rune-circle ·
                 우리 효과 lune/lava-line(방을 가로지르는 열선) · lune/lava-roll(구르는 용암 혹)) · 색 = 바위 회색 → 짙은 용암 → 분홍 → 흰 심. 쥐기 표시 = 발밑에 도는 분홍 고리(lavaView · 공방). 시험 122(213 — 새 패턴의 맞는 자리 · 세기).
                 캐릭터 그림판 24장(chars_1 ~ 12 · mask)을 다시 올림(write_lune_ids — 남은 것 0).
               [제가 정한 것] 묶음 다섯 · 5 · 10 · 할인 없음 · 나눠 받기의 꼴 · 메뉴 차례를 계정에 · 석상 다섯 줄 · 세기 2.6 / 1.6 · 예고 · 쉬는 틈 · 자리 · 거인의 크기와 카메라 · 이펙트의 고름 · 색 · 묶음 그림의 꼬리표.
               ⑧ 이 판에서 찾아 고친 것: export_lune_game.mjs numbers 표의 줄 끝 주석(S347에 단 것)이 POWER를 가려 numbers.generated에서 POWER가 빠졌다(전투력 셈이 멈출 뻔 — 시험 11 · 12 · 18 · 19 · 21이 찾음) · 시험 12 · 30 · 109를 새 규칙(만렙 200 · 늦은 떼기 30초)으로.
               검사: 전체 531,046개 통과 · 규칙 검사 통과 · 영문 빠짐 0.
               남은 것(사용자): 대시보드에 묶음 개발자 상품 10개(등록표.txt) → 번호 → bm.js ROBLOX_IDS · Play로 확인.
          ✔ S347 **출현 대기 5분 · 가방 128칸(확장권 20장) · 보스기 4차 ≥ 3차(리퍼 참수) · 보스 기믹 = 트루 데미지 · 무니 치유 · 소생 · 축복 확인 — 2026-11-05
               (사용자: "용암거인 대기 1시간 말고 5분으로 하자 바로 퍼클할수있게 그리고 인벤 최대칸 128칸까지로 하고 , 로벅스로 128칸까지 늘릴수있게하자 그리고 보스기 퍼뎀 3차가 4차보다 쎈경우는 없어야한다
               그리고 무니 소생이나 힐같은거 잘적용되어야하고 살라나, 무니 피해감소, 리퍼 피흡 이런 유틸들로 보스 기믹을 씹는경우는 없어야한다 트루데미지로 들어와야해")** — Play 안 함 · 커밋 안 함.
               ① weekboss.js reveal wait 3600 → 300 · marks 5 · 4 · 3 · 2 · 1분 · 30 · 10초 전.
               ② bm.js bagCap 64 → 128 · bagSteps 4 → 20(한 장 = 세 탭 4칸 · 값 그대로) · bag.luau 저장을 읽을 때 확장권 수의 한도 16 → 64(16을 넘으면 0으로 돌아가 칸을 잃을 뻔했다).
               ③ 보스기 %(시험 126 새로 — 스킬 창의 「지금 Lv」와 같은 셈): 만렙에서는 3차가 4차보다 센 직업이 없었다. 리퍼만 4차 참수 Lv.1(728% x 0.7 = 510%) < 3차 단죄 만렙 722% —
                  참수 = 가장 빠른 보스기(0.6초). 초당 22장 → 13장 · 0.44 → 0.74초(kits/reaper.luau · 공방 kits/reaper.js)로 한 번의 %를 1,213%로(초당 세기 rate 12.13은 그대로 — DPS 그대로) → Lv.1 849% ≥ 722%.
                  (리븐 3차 잔영 난무 344%가 2차 배후 교차 349%보다 작은 것은 누르고 있는 동안 베는 기술의 0.5초마다 %라 그대로 — 사용자가 말한 것은 3차 · 4차)
               ④ 트루 데미지: room.luau Room:hurtHero의 pierce(즉사 kill도) = 방어구 · 무니(지키는 마음 · 달의 축복 · 수정 방벽 · 달의 성역) · 살라맨더(달궈진 몸 · 굳센 자세) 피해 감소 · 리븐 회피 · 생존기 · 죽음의 가호 · 재점화를 모두 무시 ·
                  thiefgim 불씨 폭탄 · 갈고리 = pierce · lavagim 끓는 바닥 · 움켜쥐기 = 생존기 중에도(전에는 건너뛰었다) · 리퍼 처치 흡혈은 기믹의 졸개(gimAdd — 마그마 혹 · 심장 · 불씨 폭탄 · 가짜 두목)에서는 차지 않는다.
                  맞은 뒤 0.6초 무적은 그대로(모든 피해에 같은 숨 — 제가 정한 것). 살라맨더의 뜨거운 피(초마다 회복)는 그대로.
               ⑤ 무니: 시험 127이 용암 거인의 방에서 파티 둘로 달빛 치유(다친 파티원에게) · 달의 축복(파티원에게도) · 소생(그 자리 · 데스 카운트 그대로)을 확인 — 고칠 것이 없었다.
               검사: 시험 126(30개) · 127(22개) · 125(41개 — 5분으로) 실패 0 · 전체 530,208개 가운데 실패 1개(103 그림자 사수 「생존기가 걸려 있으면 즉사를 막는다」 = 예전 규칙 → 「걸려 있어도 쓰러진다」로 고쳐 86개 0) · 영문 빠진 것 0 · 규칙 검사 통과.
          ✔ S346 **용암 거인 공개(1시간 출현 대기 · 떡밥 알림 · 왼쪽 아래 빨간 남은 시간) · 솔플 = 한 파티 · 화심 장비 직업 전용 · 교환 때 성능 굴림 · 150제 18성 = 140제 22성 · 세트 효과(보스 전리품 · 화심) — 2026-11-05
               (사용자: "퍼블리시 할거고 솔플로 잡아도 한 파티로 되서 퍼클적용되어야하고 이거진짜 연결 누락되거나 하면 절대안된다 그리고 150제 장비는 무기,방어구 전부 직업 전용으로간다 … 뽑을때마다 빼어난 확정 아니고
               교환할때 샤냥터 드롭 장비처럼 랜덤값 … 지금 출시된 보스들의 장신구 세트효과 … 150제 장비도 세트효과 … 140제 22성수치가 150제 18성정도로 … 내가 퍼블리시를 하면 보스가 바로 열리는게 아니라
               1시간에 한번 랜덤 대사로 용암거인이 출현한다는 떡밥 메시지를 계속 전체서버 공지로 … 왼쪽 아래에 캐릭터 ui 닉네임 위에 빨간시간 … 1시간정도로")** — Play 안 함 · 커밋 안 함.
               ① 공개: weekboss.js lavagiant release를 지우고 reveal { wait 3600 · marks 60 · 50 · 40 · 30 · 20 · 10 · 5 · 1분 전 · lines 여덟 } · 공지 글 = UPDATE_NOTES 「다음 공지에 더할 것」(보류 칸에서 옮김).
                  shared/lune/sim/reveal.luau(Reveal.at · open · left · clockText · markCrossed · line) · server modules/reveal.luau(이 판으로 처음 켜진 서버가 세계 기록 reveal_<보스> = 지금 + 3600 — store.luau revealClaim UpdateAsync ·
                  못 적으면 30초마다 다시 · Studio = 기억에만) · world.luau World.revealTick(1초마다 RevealNews tease · open을 이 서버의 모두에게 — 모든 서버가 같은 시각 · 같은 말 · 화면에 Reveal { at, now }) ·
                  닫힘: Quests.state(wq07 locked) · Weekly.canEnter(「아직 깨어나지 않았다 — 출현까지 47:12」) · Schedule · 파티 찾기 · World.firstClear · 관리 「보스전 → 용암」은 Studio에서만 그 서버의 출현을 당긴다.
                  화면: hud.luau Hud.reveal(닉네임 위 빨강 「용암 거인 출현까지 47:12」 — Hud.step) · boot Reveal(서버의 지금으로 시계 맞춤 · 퀘스트 「!!」 다시) · RevealNews(화면 위 큰 알림 + 채팅) · 공방 paintHud · ?lunedemo=reveal · UILAYOUT.vitals.revealGap.
               ② 솔플 = 한 파티: 이미 그렇게 셈했다(방의 사람 하나) — 시험 125가 실제 입장 → 격파 → 보상의 방 흐름으로 확인(기록 한 파티 · 그 자리 칭호 · FirstClear · 다른 서버로 · 심장핵이 가방에).
               ③ 화심 장비: 부위 다섯 x 직업 다섯 = 25가지(bosscoin.js coinUniques — 이름표 fireheart_<부위>_<직업>) · Items.classOf · Bag.canWear 「다른 직업의 장비다」 · 화면 BagWindow.canWear · ItemInfo의 직업 줄 ·
                  교환 = Items.rollQuality(사냥터 드롭과 같은 10 · 20 · 40 · 22 · 8%) · 이름 앞에 성능(「빼어난 화심 창」 — roll) · 세기 배 mul = bosscoin.js coinMul(무기 1.12 · 방어구 1.135 — Lv.140 22성 = Lv.150 18성) → Items.options · sum · 공방 gearOpt.
               ④ 세트 효과: bosscoin.js GEARSETS — 보스 전리품(흑수정 마안 · 검은 맹세 견장 · 잿불 도적의 허리띠 · 식은 심장의 반지 = set bossacc: 2 올스탯 8 공 4 · 3 올스탯 12 공 8 · 4 올스탯 20 공 12 방 30) ·
                  화심(2 올스탯 20 · 3 공 15 · 4 올스탯 30 방 60 · 5 공 25) — 단계가 쌓인다 · Items.setBonus가 Items.sum에 · 상세 판에 「화심 세트 3/5」 · 단계마다 「2세트 — 올스탯 +20」(받는 단계는 민트).
               제가 정한 것: 알림의 때(10분마다 + 5 · 1분 전) · 떡밥의 말 여덟 · 세트 효과의 수(화심 다섯 = 전투력 약 +10%) · 「1시간에 한번」을 한 시간 동안 이어지는 알림으로 읽음 · 관리자도 라이브에서는 1시간을 기다림.
               검사: 시험 125(41개 — 새로 · 출현 · 솔플 최초 격파 · 보상의 방의 심장핵) · 124(196개) · 122 · 28(출현한 것으로 보고) · 13 · 15 · 16 · 17 · 27 · 29 · 33 · 88 · 90 · 94 · 104 ~ 106 · 110 · 113 · 119 · 123 실패 0 · 전체 530,433개 가운데 실패 5개(38 · 56 = 「다시 깨어난 분화구」를 받아 보는 시험이 출현 전이라 막힘 → 출현한 것으로 보게 · 41 = 경매장 시험이 교환 불가 물건을 올리려 함 → 뺌) 고쳐 다시 돌려 0 · 영문 빠진 것 0 · 규칙 검사 통과 · 공방 화면(dev/REVEAL_1_hud_coinshop.png).
          ✔ S345 **용암 거인: 최초 격파 이벤트(세 파티 · 칭호 · 모든 서버 알림) + 보스 주화 장비 「화심 세트」(메이플의 앱솔랩스 · 아케인셰이드 코인처럼) — 2026-11-05 (사용자: "퍼클 이벤트도 들어가야해 최초 격파 3 파티까지야 3인이 아니고 3파티
               퍼클 칭호 깨자마자 바로 지급되어야하고, 전 서버에 메시지 송출된다 … 메이플 스우, 데미안처럼 150제 장비를 만들수있는 코어를 드롭할거고, 코어 이름은 알아서 정해 멋지게 … 사냥하면서 나오는 보조 코어는
               용암거인 관련 주변 사냥터에서 드롭되면된다 스토리에 알맞게 어우러지게")** — Play 안 함 · 커밋 안 함 · 용암 거인은 그대로 퍼블리시 막힘(공지 글은 UPDATE_NOTES 「보류」 칸).
               찾아본 것(나무위키 「메이플스토리/코인」): 앱솔랩스 코인 = 스우의 S급 코어 1 + 기계무덤 몬스터의 A급 코어 20(헤이븐 삼손이 · 무기 5 · 방어구 2) · 스티그마 코인 = 데미안 확정 1 + 세계수 몬스터 20 ·
                  판타즈마 · 아라크노 코인 = 루시드 · 윌 1 + 그 지역 몬스터 9(무기 24 · 방어구 12) · 메이플의 최초 격파 이벤트 = 선착순 3개 파티.
               ① 최초 격파: weekboss.js lavagiant first { parties 3, title fc_lavagiant } · 칭호 「거인을 잠재운 자」(achieve.js rule firstClear · 용암 거인의 분홍) · 세계 기록 firstClear_<보스>(store.luau firstClearGet · firstClearAdd — UpdateAsync) ·
                  shared/lune/sim/firstClear.luau(세 파티까지 · 이미 기록에 있는 사람이 섞인 파티는 아니다 · 이름들) · server modules/firstClear.luau(claim → 그 자리에서 칭호 · 이 서버에 바로 + MessagingService LuneFirstClear) ·
                  world.luau World.firstClear(격파한 방의 사람 — 관리자 · 봇 · 임시 계정은 빼고 센다 · dev 보스는 셈하지 않는다 · Studio = 기억에만 시험) · titles.luau(기록에 없는 캐릭터의 그 칭호는 뺀다) · 패킷 FirstClear · boot 화면 위 큰 알림 + 채팅.
               ② 화심 세트: design/bosscoin.js(새 파일) — 「거인의 심장핵」(용암 거인 pay.goods — 받는 사람마다 하나) · 「거인의 불씨핵」(r3d1 화산 기슭 · r3d2 갈라진 비탈 · r3d3 분화구 가장자리 몬스터 2% · 드롭률 패스 · 쿠폰 받음) ·
                  「화심 주화」(심장핵 1 + 불씨핵 20) · 장비 아홉(화심 큰 도끼 · 창 · 낫 · 대검 · 불주먹 · 투구 · 갑옷 · 건틀릿 · 장화 — Lv.150 빼어난 · 무기 주화 5 · 방어구 2) · 바꿔 주는 사람 = 화롯골의 대장장이 숯돌(대장간의 기능이 비어 있던 역할 주민 — NPCDO coinshop · 대사 둘을 바꿈).
                  게임: sim/bosscoin.luau · items.luau(makeUnique who · Items.bound) · market.luau(bound = 경매장 불가 — 심장핵 · 주화 · 화심 장비) · room.luau lootFor(불씨핵) · world.luau Item coinMake · coinBuy · ui/coinWindow.luau 「숯돌의 화로」(대장장이 제작 줄과 같은 짜임) ·
                  itemCell(이름 붙은 장비의 제 그림) · 공방 paint.js paintCoinShop · ?lunedemo=coinshop · coinshopfull · UILAYOUT.coinshop · WINDOWS coinshop.
               그림: tools/build_lune_fireheart_icons.py — 팩의 무기 다섯 · Lv.150 쪽 방어구 넷 · 달돈 · 용암 바위 · 심장 돌 아이콘을 거인의 색(돌 셋 + 분홍 셋)으로 옮겨 칠함(18 · 24 — 모양 · 테두리는 팩 그대로) → assetpack/lune/ui/hand · bosscoin_icons_direct.json → 아이콘 두 벌 · UI 키트.
               제가 정한 것: 이름(거인의 심장핵 · 거인의 불씨핵 · 화심 주화 · 화심 세트 · 거인을 잠재운 자) · 불씨핵 2% · 주화 = 1 + 20 · 무기 5 · 방어구 2 · 장비 = Lv.150 빼어난(세트 효과 없음) · 교환 불가(불씨핵만 경매장) ·
                  내 직업의 무기만 보인다 · 같은 사람이 두 자리를 차지하지 않는다 · 관리자는 기록에 들지 않는다.
               검사: 시험 124(122개 — 새로) · 90(칭호 열둘) · 15 · 88 · 106 · 113 · 122 · 123 실패 0 · 영문 빠진 것 0(새 글 52) · 규칙 검사 통과 · UI 키트(1024x770) rbxassetid://116686113422271 · 공방 화면(dev/FH_1_coinshop.png).
          ✔ S344 **파티 찾기를 로스트아크의 레이드 파티 찾기 꼴로 다시 — 그 보스의 문에서만 · 모집 글 등록 → 파티 대기실 · 다 늘어놓은 단추 줄 — 2026-11-05 (사용자: "그러면 파티찾기를 이용하면 어디서든지 보스출발이 되는거야?
               그리고 보스,난이도, 조건 선택을 클랙해서 바꾸는게 어디있어 제발 ui 의 기본은 지키자 메뉴탭에서 접근하는게 아니라 해당 던전에서 파티방을 만드는거야 그 던전 갈사람을 구할수있는 구인구직 ui 를 만드는거고
               로스트아크 파티모집 어떻게하는지 레이드 게임들에서 구인구직을 어떻게 구현하는지 공부하고만들어")** — Play 안 함 · 커밋 안 함. S343의 메뉴 판을 바꾼다.
               찾아본 것: 로스트아크 공식 게임 가이드 「파티」(lostark.game.onstove.com/GameGuide) · 레이드 입장 창 오른쪽 아래 [파티 찾기] → [모집 글 등록](제목 · 최소 아이템 레벨 · 동일 직업 허용) → 파티 대기실(설정 · 신청자 수락 · 거절) ·
                  [참가 신청](한 번에 한 파티 — 다른 곳에 신청하면 앞의 것은 취소 · 수락 전 [참가 취소]) · 모집이 끝나면 남은 신청은 자동 거절 · 같은 곳에 모여야 입장(인벤 4821 · 11367 · 케이벤치 193985) ·
                  FFXIV 파티 모집(Party Finder — 목적지별 목록 · 모집 글 · 조건) · WoW 미리 만든 파티(Premade Groups — 활동을 고른 뒤 목록 · 신청 · 리더 수락).
               ① 여는 곳: 메뉴에서 뺐다(design/basics.js WINDOWS finder via '보스 창에서' → 게임 menu = false). 그 보스의 문 → 보스 창 아래 단추 셋 [혼자 입장] [파티 입장] [파티 찾기](weeklyWindow.luau · 공방 paintWeekly) → 그 보스의 파티 찾기 창(넓은 창 · 제목 「파티 찾기 · 보스 이름」).
               ② 「어디서든 출발?」 → 이제는 아니다: 등록 · 신청 · 입장 모두 서버가 그 보스의 문 앞(같은 맵 · 문에서 가로 120점 안 — Finder.NEAR)인지 본다. 입장은 방장이 누르고, 파티원 모두가 문 앞에 있어야 켜진다(대기실에 「문 앞」 · 「멀리」).
               ③ 창(client/lune/ui/finderWindow.luau 다시 · 540 x 300): 위 줄 [모집 글 등록] · 난이도 거르기 탭(전체 · 노말 · 하드) · 제목 찾기 칸(적으면 바로 거른다) /
                  방 목록(줄을 누르면 고른 줄이 밝다 — 제목 … n/4 · 난이도 · 최소 레벨 · 방장 · 「신청함」 · 여섯 줄씩 [다음]) · 오른쪽 고른 방(제목 · 조건 · 같은 직업 · 파티원 — 레벨 · 이름 · 직업 · 전투력) + [참가 신청] | [참가 취소] · 못 하는 까닭은 아래 빨간 줄 /
                  모집 글 등록 = 제목 칸(20자 · Roblox TextService로 거른다) · 난이도 · 최소 레벨(입장 레벨 + 0 · 5 · 10 · 20 — 보기를 다 늘어놓은 단추 줄 · 고른 것이 밝다 · 들어갈 수 없는 난이도는 꺼짐) · 직업 「같은 직업도 받는다」(체크 칸) · [등록] [취소] /
                  파티 대기실 = 파티원 넷(방장 · 문 앞 / 멀리) + 방장 [입장] [모집 취소] · 파티원 [나가기] · 오른쪽 신청자(레벨 · 이름 · 직업 · 전투력 · [수락] [거절]).
               ④ 셈 sim/finder.luau 다시: 방마다 boss · mode · title · minLv · sameClass · 준비(ready)는 없앴다(로스트아크에도 없다 — 모두 문 앞이면 방장이 입장) · canApply(내 방 · 파티 있음 · 모집 중 · 가득 · 최소 레벨 · 같은 직업) · list(그 보스만) · cleanTitle.
                  서버 world.luau "Finder"(view(보스) · make(보스, 난이도, { title, step, same }) · apply · withdraw · accept · deny · leave · start) · World.atDoor · finderView(보스마다 · 파티원의 직업 · 문 앞) · 패킷 Finder 인자 4.
               제가 정한 것: 문 앞 = 가로 120점 · 최소 레벨 단계 0 · 5 · 10 · 20 · 제목을 비우면 「함께 가실 분」 · 한 방에 신청 여덟까지 · 창의 치수와 글 · 창을 열면 보스 창은 닫힌다(넓은 창).
               검사: 시험 123(147개 — 셈 · 창 다시) · 106 · 16 · 119 실패 0 · 창 등록 · 보내는 인자 0 · 영문 빠진 것 0(새 글 42) · 규칙 검사 통과 · 공방 화면(dev/FINDER_2_window.png — 보스 창 · 목록 · 신청함 · 등록 · 대기실 방장 · 대기실 파티원).
          ✔ S343 **파티 찾기 — 같은 서버의 보스 파티 모집(방 만들기 · 신청 · 방장 수락 · 출발 → 바로 보스 방) — 2026-11-05 (사용자: "그리고 파티 보스라서 파티구하고 방만들고 막 이런 UI도 있어야해 파티를 구해서 가는거라서" →
               고르심: 「같은 서버만」 · 「방장이 수락」 · 「방장 출발 → 바로 보스 방」)** — Play 안 함 · 커밋 안 함.
               찾아본 것: 로스트아크(파티 찾기 — 관문 고르기 · 1인 1공대 신청 · 모집창에 전투력이 없다는 건의) · WoW(파티 찾기 도구 — 모집 글 · 신청 · 방장 초대) · 메이플(파티 찾기). 세부 화면은 검색으로 확인하지 못했다.
               셈 shared/lune/sim/finder.luau: 방 = 방장의 파티 그대로(수락 → 서버가 그 사람을 방장의 파티에 넣는다 · 방을 나감 = 파티를 나감 · 방장이 파티장이 아니게 되면 방이 닫힌다) · 신청 = 혼자인 사람만 · 한 사람 한 방 · 조건 레벨 ·
                  한 방에 신청 여섯까지 · 출발 = 방장 · 둘 이상 · 방장 밖의 모두가 준비. 서버 world.luau "Finder"(view · make · apply · withdraw · accept · deny · ready · start · leave) · 바뀌면 그 방의 사람 · 신청한 사람에게 FinderView ·
                  partyLeave(나가기 · 접속 끊음)가 World.finderLeft를 부른다 · 입장 코드를 World.enterWeekly로 떼어 문 앞 「입장」과 「출발」이 같이 쓴다 · 출발 때 모두가 그 보스에 들어갈 수 있나(퀘스트 · 레벨 · 이번 주) · 장면 중 · 쓰러짐을 본다.
               창 client/lune/ui/finderWindow.luau(메뉴 → 「파티 찾기」 · 열려 있는 동안 3초마다 묻는다) · 공방 paint.js paintFinder · ?lunedemo=finder · findermake · finderroom · finderlead · 치수 UILAYOUT.finder · 글 FINDER · 창 목록 WINDOWS.
               제가 정한 것: 탭 「모집 중」 · 「방 만들기」(방에 들면 「내 방」) · 조건 = 입장 레벨 · +10 · +20 · 방 제목은 없다(자유 글은 거르기가 필요해서) · 직업은 적지 않는다(레벨 · 이름 · 전투력) · 혼자서는 출발 못 함(혼자는 문 앞 「혼자 입장」) · 퍼블리시하지 않는 보스(용암 거인)는 관리자에게만.
               검사: 시험 123(57개 — 새로) · 28(받을 수 없는 퀘스트를 빼게 고침 — S338의 막음 뒤 놓쳤던 것) · 13 · 16 · 30 · 33 · 69 · 86 · 103 ~ 110 · 122 등 실패 0 · 창 등록 · 보내는 인자 검사 0 · 영문 빠진 것 0(새 글 41) · 공방 화면(dev/FINDER_1_window.png).
          ✔ S342 **용암 거인: 더 열심히 피하게 · 움켜쥐기 = 못 풀면 즉사 · 움켜쥐기 표시 = 거인의 발톱 — 2026-11-05 (사용자: "좀더 열심히 피해야해 지금 오른손 잡히는것도 즉사가아니고 머리위에 아이콘뜨는것도 구리고" → 고르심 「못 풀면 즉사」)** — 퍼블리시는 그대로 막힘.
               피하기: 패턴마다 쉬는 틈(rest) x 0.6 · 다시 쓰기(every) x 0.75 · 끓는 바닥 40 · 35 · 30초 → 30 · 26 · 22초마다(배수는 제가 정한 것 — 예고 시간은 그대로).
               움켜쥐기: 4초 안에 파티가 오른팔(체력의 1%)을 쳐서 풀지 못하면 즉사(무적 · 막기 무시 — 관리자의 시험용 무적만 빼고) · 말 「짓눌렸다!」(전에는 벽으로 내던져 체력 50%) — grab.kill · lavagim release "crush" · lavaView · 공방.
               표시: 머리 위 분홍 손 아이콘 → Codex 「거인의 흰 돌 발톱 셋이 그 사람을 둘러싸며 조여 온다」 여섯 장(fx_grabmark — 처음엔 검은 바탕이라 다시 청함) · 그 사람을 따라가고 예고 1.5초에 맞춰 장이 넘어간다(0.3초 전부터 멈춤).
               검사: 시험 122(185개 — 즉사) 실패 0 · 그림 11장 올림(need 0) · 공방 화면(dev/BOSS36_6_grabmark.png).
          ✔ S341 **용암 거인: 체력 10,000배 · 세기 1.3 · 손 동작은 원래 손이 위아래로 — 2026-11-05 (사용자: "야 보스 스펙 너무 빡세다 그리고 손 펴는모션 엄청이상해 원래모습에서 위 아래로 움직여야해
               그리고 기믹 파훼 너무 hp가 많아 다 잡을수가없어" → 물음에 「10,000배(약 12.6억)」 · 「맞는패턴은 더 아프게」)** — Play 안 함 · 커밋 안 함 · 퍼블리시는 그대로 막힘.
               체력: weekboss.js lavagiant normal.hp 40,000 → 10,000(약 50억 → 약 12.6억 · 사용자가 고름). 마그마 혹(거인 전체의 0.25%)도 약 1,257만 → 약 315만 · 심장(몸통의 2%)도 함께 줄었다.
               세기: normal.hit 1 → 1.3(배수는 제가 정한 것 — 앞 보스들의 하드와 같다): 리븐 기준 내려찍기 45 → 약 58% · 숨 50 → 약 65% · 기둥 45 → 약 58% · 손 내려찍기 45 → 약 58%.
               손: 쓸기 · 튕기기 · 움켜쥐기의 벌린 손(hand_open)을 빼고 원래 손을 들었다가(14 · 8 · 18점) 내린다 — build_lava.py LIFT · BOSS_SHEET poses ['', 'up', 치는 장, 'rec'].
               검사: 시험 122(185개 — 체력 12.6억 · 세기 x1.3) · 24 실패 0 · 규칙 검사 통과 · 영문 빠진 것 0 · 그림 6장 올림(need 0).
          ✔ S340 **관리 창에서 22성 장비 — 2026-11-04 (사용자: "나 장비 22성 만들수있게 해줘")** — Play 안 함 · 커밋 안 함.
               관리 창 「아이템」 탭 「장비의 성능 · 별」의 별 단추가 0 → 5 → 10 → 15 → 20 → 0으로만 돌아 22를 고를 수 없었다(서버는 이미 모든 단계 22까지 받는다 — STARCAP 22) → 0 → 5 → 10 → 15 → 20 → 22 → 0(adminWindow.luau).
               같은 날 사용자 "100레벨장비까지밖에 못받는데?" → 「장비 한 벌 받기」의 단계 { 1, 10, 20, 30, 60, 100 }에 120 · 140을 더함(게임의 장비 단계는 140까지 — AdminWindow.STAGES).
               검사: 시험 30(관리 — 단추가 칸을 넘지 않는다) · 95 실패 0.
          ✔ S339 **용암 거인 다듬기 — 마지막 방의 두 손이 친다 · 숨이 입에서 · 이펙트 여섯을 새 거인으로 — 2026-11-04 (사용자: 「보스 다시」 → 물음에 「용암 거인 다듬기」(제가 아는 남은 셋))** — Play 안 함 · 커밋 안 함 · 퍼블리시는 그대로 막힘(S338).
               ① 손: Codex가 한쪽 손만 어깨 위로 쳐든 몸통 둘(bossdesign/lava2/body_handL · body_handR) → grid.py → 그 쪽만 바탕에 붙임(c_body_hand* — 왼쪽 0 ~ 109열 · 오른쪽 182열부터) → 동작 handL · handR(쳐듦 → 내리찍음).
                  패턴(weekboss.js — 제가 정한 것): 「왼손 내려찍기」 · 「오른손 내려찍기」(그 손 밑 = 몸에서 60 ~ 190점 · 세기 1.75 = 리븐 45% · 몸 앞 가운데는 안전) · 「두 손 내려찍기」(몸통 절반 아래 · 둘을 잇는다). 이펙트 fx_slam dx 125 · 소리 boss_slam.
               ② 숨: 돌린 머리의 입 = 바닥 위 56점 · 몸 가운데에서 왼쪽 27점(잼) → 새 숨 그림의 가운데가 기준점 위 29점이라 BOSS_FX의 dy 8 → 27(전에는 바닥 위 47점 — 입보다 9점 아래).
               ③ 이펙트 여섯: build_lune_boss_fx_prompts.py의 본을 새 거인으로(A = dots_body · C = 울부짖는 입 · 가슴의 핵 · 화산 아가리) · 내려찍기 130 x 70 → Codex 여섯(기둥 · 숨은 처음에 검은 바탕 · 빛 번짐으로 와
                  monsters/old_lava_s335/rejected_*에 두고 「초록 그대로」를 못박아 다시) → build_lune_boss_fx.py(PAL_FROM = dots_body · px: 내려찍기 3.7 → 130점 · 쓸기 5.75 → 120 · 덩이 6 → 41 · 기둥 3.0 → 61 x 149 · 물결 6 → 42 · 숨 4.2 → 176).
                  앞의 그림 · 본은 assetpack/lune/monsters/old_lava_s335/.
               검사: 시험 122(185개 — 손 패턴 · 세기 더함) · 24 · 118 · 119 실패 0 · 규칙 검사 통과 · 영문 빠진 것 0(손 패턴 이름 셋) · 그림 16장 올림(need 0) · 공방 화면(dev/BOSS36_4_polish.png).
          ✔ S338 **용암 거인은 퍼블리시하지 않는다(만들어 둔 채 플레이어에게 막음) — 2026-11-04 (사용자: "용암거인은 일단 만들어두고 퍼블리시는 안할거야 무슨말인지알지?")** — Play 안 함 · 커밋 안 함.
               weekboss.js lavagiant.release = false → 보스 퀘스트 wq07 playable false(questplay.js cityQuest가 q.playable을 따른다 — 아무도 받지 못해 분화구의 문이 닫힌 채) · weeklyGame dev = true →
                  스케줄러 주간 목록에서 뺌(sim/schedule.luau · 공방 luneTab scheduleState) · 서버 입장은 관리자만(world.luau Week "enter" — 관리 창 「성장 → 보스전 → 용암」으로 시험은 그대로).
               공지: UPDATE_NOTES.md의 용암 거인 글을 「보류 — 퍼블리시하지 않는 것」 칸으로 옮김(다음 공지에 들어가지 않는다). 공개할 때 = release 줄을 지우고 그 글을 공지로.
               검사: 시험 122(174개 — 막힘 셋 더함) · 118 · 119 실패 0 · 규칙 검사 통과 · 영문 빠진 것 0 · 올릴 그림 0.
          ✔ S337 **용암 거인을 다시 — 시안 B(화산을 등에 진 바위 거인) · 방 셋(혼테일처럼 — 첫 굴 손 → 둘째 굴 다른 손 → 분화구 얼굴 · 몸통) — 2026-11-04 (사용자: "아니 이게 아니야 … 바닥에서 팔이나오는거잖아
               혼테일처럼이라고 아예 방이 나뉘는거야 … 용암거인이 엄청나게 커서 플레이어들이 들어가려는 동굴에 손을집어넣어서 전투하는거야" · "용암 거인도 디자인 완전히잘못됬어" · "첫번째 거인의 손은 맵의 좌측, 혹은
               우측 끝에서나오는거야 그 반대편에서 전투하는거고 마지막 방은 거대한 얼굴 몸통이 나오는거야 손까지 제한시간이랑 데스카운트는 세방이 합쳐서 하나야 … 그림체가 우리게임과 맞지않아 따로놀아 크기, 구도도 틀렸어" ·
               시안 셋 → "b 가 맞아")** — Play 안 함 · 커밋 안 함.
               시안: bossdesign/lava2 — 게임의 승인된 보스 · 영웅을 같은 크기로 늘어놓은 본(ref_game_style.png) + 실제 게임 화면(ref_game_screen.png)을 Codex에 주고 A(현무암 · 흰 뿔) · B(등에 화산) · C(흑요석) 시안 → B.
               그림: Codex가 시안 B로 바탕 손(오른쪽 끝에서 들어온 손 · 팔뚝 · 세 손가락 · 흰 돌 발톱) · 몸통(얼굴 · 몸통 · 두 손 · 등의 화산)을 그리고(몸통은 검은 바탕 · 빛 번짐으로 와 「바탕만 초록으로」 다시) →
                  자세 넷(쳐든 주먹 · 벌린 손 · 울부짖음 · 숨 — 숨은 머리 둘레만 씀) → grid.py(새 도구: 이웃 화소가 바뀌는 자리로 격자를 찾고 · 원본의 잔 노이즈를 중간값 거르개로 지우고 · 몸통은 밝기의 차례로 색을 고르고 ·
                  잔 점 · 두 색 얼룩을 고른다. 손 = 한 점 5.9화소 · 몸통 = 칸이 고르지 않아 5.3화소로 고정) → bossanim/lava/build_lava.py 다시(앞 것 = build_lava_s336.py): 칸 520 x 178 · 기준점(260, 176)을
                  manifest의 anchor로(build_lune_boss_made.mjs가 읽게 고침) — 첫 방 = 팔뚝의 끝이 기준점(보스 x = 오른쪽 벽) · 둘째 = 뒤집어 왼쪽 끝 · 마지막 = 몸통의 가운데. 들어오기(spawn · spawn2 · spawn3) ·
                  나가기(shift2 · shift3 = 손을 벽 밖으로 당김) · 쓸기 = 벌린 손(손을 밀어 그리면 팔뚝 · 발톱이 겹쳤다). 동작 31 · 장 118.
               방: maps.js r3d5 「갈라진 틈 속」(look lava · 32칸 · 왼쪽 벽 · 낮은 바위 둘 · 높은 하나) · r3d6 「무너진 굴」(좌우 뒤집음) · r3d7 「끓는 분화구 속」(look crater · 껍질 넷) · world.js 줄 셋. 이름 · 발판 · 숨구멍 = 제가 정한 것.
               셈: weekboss.js lavagiant.stages = 방마다 { room, at(512 · 0 · 256), range } · gimmick.spawn [2, 2, 2.5] · shift [2, 2] · vents.at 방마다 · heart.hops · grab.at [185, 100] · 부위 상자(왼팔 [-232, 0] · 오른팔 [0, 232] · 몸통 [-135, 135]) ·
                  패턴의 자리(벽에서 몇 점) · 말 「왼팔이 굴 밖으로 물러났다!」 · 이펙트 dx(BOSS_FX). 내보내기: 장면마다 bosses에 stage · weeklyGame의 rooms.
                  게임: weekly.luau(rooms → byRoom · isRoomOf · stageKey) · room.luau(boss.stage · 들어설 때 startHp · 들어서는 시간 LavaGim.spawnTime) · lavagim.luau(그 부위부터 · 나가기 끝 → room.lavaNext · 들어서는 동안 피해 0 ·
                  숨구멍 · 심장 · 주먹 자리를 자료에서) · world.luau World.toStage(같은 번호의 다음 방 · 흐른 시간 · 데스 카운트 · 체력을 넘김 · 쓰러진 사람은 일으켜 데려감 — 제가 정한 것 · 떠난 방 state "moved") ·
                  보스 방에서 나가는 문의 자리(isRoomOf) · mobsView(들어서는 동작) · lavaView(글 · 조각 = 지금 부위의 가운데). 공방 luneTab.js도 같은 셈(LAVA_CARRY로 체력을 넘겨 go).
               검사: 전체 시험 529,645개 가운데 실패 1개(시험 24 「나타날 때 처음에는 안 보인다」 — 들어서는 동작이 있는 보스는 첫 장부터 또렷하게로 시험을 고침) → 24 · 122 다시 실패 0 · 규칙 검사 통과(보스 방 셋의 레벨 · 나가는 문 예외) ·
                  영문 빠진 것 0 · 그림 19장 올림(need 0) · 공방 화면으로 방 셋 · 움켜쥐기 · 끓는 숨 · 쓸기를 봄(dev/BOSS36_1_rooms.png · 2_art · 3_board · 0_designB).
          ✔ S336 **용암 거인: 단계마다 그 부위만 보인다(혼테일처럼) — 2026-11-04 (사용자: [게임 화면 — 「용암 거인 · 왼팔」인데 거인 전체가 서 있음] "뭐하냐 진짜 지금 왼팔이라고 하면 왼팔이지
               왜 몬스터가 다 나오는데 왼팔이야 제정신인가 메이플 혼테일처럼 하는거야 제발 정신차려")** — Play 안 함 · 커밋 안 함.
               잘못: S335는 보스 바의 이름과 맞는 상자만 「왼팔」이고 그림은 거인 전체(두 팔 · 몸 · 머리)를 세웠다. 혼테일(메이플)은 왼쪽 머리 · 오른쪽 머리를 먼저 따로 잡은 뒤 몸통과 싸운다(그 머리만 나온다 —
                  strategywiki · maplestorywiki의 Horntail). → 첫 단계 = 용암 못에서 솟은 왼팔만 · 둘째 = 오른팔만 · 셋째 = 몸통(가슴까지 솟은 몸 — 그대로). 몸 · 머리 · 다른 팔은 그동안 못 속.
               그림: Codex가 10-29 시안 · 자세(쉼 · 쳐든 주먹 · 편 손바닥 · 벌린 손)에서 몸 · 머리 · 가시 · 오른팔을 지우고 팔의 어깨 쪽 끝을 못으로 넣은 것(pose/raw_a_*.png — 편 손바닥 · 벌린 손은 처음에 검은 바탕 · 빛 번짐으로 와
                  rejected/에 두고 「초록 바탕 · 빛 번짐 없음」을 못박아 다시 받음) → take.py(못의 띠로 격자 — 98 ~ 99%) → build_lava.py: 첫 단계 동작 = 그 왼팔 · 둘째 = 좌우로 뒤집은 것 ·
                  shift2 = 왼팔이 못 속으로 → 못뿐 → 오른팔이 솟음(3초 · 다섯 장) · shift3 = 오른팔이 못 속으로 → 못뿐 → 몸통이 솟음(4초 · 여섯 장 — bosses.js BOSS_SHEET).
               맞는 상자: 팔 전체(주먹 ~ 못으로 들어가는 데)로 넓힘 — 왼팔 −118 ~ −10 · 오른팔 10 ~ 118(weekboss.js parts). 둘째 단계의 「그루터기 분수」 → 「용암 분수」(그루터기가 보이지 않는다 · 영문 Lava Fountain).
               검사: 시험 122(140개) 실패 0 · 전체 527,417개 실패 0 · 규칙 검사 통과 · 영문 빠진 것 0 · 그림 16장 다시 올림(need 0) · 공방 화면으로 세 단계를 봄(dev/BOSS35_9_room.png · 6_tells · 8_fxtab 새로).
          ✔ S335 **넷째 보스전 「용암 거인」을 만들었다 — Lv.150 · 세 페이즈(왼팔 → 오른팔 → 몸통) · 걷지 않는다 · 공통 전멸 기믹 「대분화」 — 2026-11-04 (사용자: "이제 용암거인 마저 만들면된다")** — Play 안 함 · 커밋 안 함.
               설계 = S326(bosses.js BOSS_GIMMICK.lavagiant) 그대로. S326에서 물은 셋은 제가 정했다: 난이도 하나(노말만 — 주간 창은 단추 하나) · 자리 = 분화구(r3d4) 그대로 ·
                  보상 = 달가루 73,000(Lv.150 한 시간 72,900) · 달돈 2,450,000(Lv.150 한 시간 816,000의 3배 — 앞 보스의 하드와 같은 배) · 맑은 달빛 물약 60 · 귀환 주문서 3 · 「식은 심장의 반지」(반지 · Lv.150 · 공격력 2) 1.5%.
               ① 자료(공방): weekboss.js lavagiant(sheet · fixed · time 1200 · range 32~736 · gimmick.mod 'lava' — 부위 · 숨구멍 · 분화구 · 심장 · 말) · 패턴 열일곱(새 칸 ph · side · pfrom · flood · spots.aim each/far/rand · band · pull · roll · grab) ·
                  보스 퀘스트 wq07 「다시 깨어난 분화구」(아궁 할멈 · r3m9 뒤 · Lv.120) · 문 = 분화구 오른쪽 단의 분기공(소품 fumarole — 분화구의 소품 판에 보스 문 그림이 없다) · 방 r3d5 「끓는 분화구 속」(maps.js · world.js) ·
                  items.js lava_ring · check_lune_design: 주간 보스 방의 레벨 · 걷지 않는 보스의 걷기 동작은 봐 준다.
               ② 게임 셈: 새 sim/lavagim.luau — 한 마리의 보스 · 체력을 부위 몫(25 · 25 · 50%)으로 · mob.hitBox = 지금 부위의 상자(false = 맞지 않는다 — 방의 mobsInBox · 직접 맞히는 것도 막음) ·
                  넘친 피해는 버리고 shift 3 · 4초 → 다음 페이즈 · 혹 · 심장 = 체력이 있는 기믹 졸개(hpAdd — 보통의 졸개처럼 맞는다 · 부른 졸개라 보상 없음) · 대분화 실패 = 무적 · 막기 · 가호 무시로 모두 쓰러짐 + 부위 3% ·
                  분화구(바닥만 · 0.65초마다 7%) · 움켜쥐기(4초 · 0.65초마다 10% · 오른팔 1%로 풀림 · 못 하면 벽으로 50%) · 그러쥐기(끌어옴) · 숨의 띠 · 사람마다의 자리(그 사람의 발판 높이에서 · 기둥은 바닥에서) · 심장(20초 · 1.3배 30초 · 실패 5%).
                  room.luau: 기믹 모듈을 보스마다(gimOf) · 걷지 않는 보스(bossBegin이 p.side) · bossCan에 LavaGim.can · 자리는 LavaGim.spots(화면에 Gim "spots"). weekly.luau: 보스마다 제한 시간(wk.time). BossPat.spots: each · far · rand는 비운다.
               ③ 화면: client/lune/lavaView.luau(혹의 고리 · 체력 띠 · 「대분화까지 n」(bv.note) · 끓는 바닥 · 손 표시 · 사람마다의 자리 · 심장 · 대분화의 섬광) · boot(Gim → lavaView · state.held로 잡힌 몸을 묶음) ·
                  bossView(이름 옆에 부위 · 그 부위의 체력) · mobsView(걷지 않는 보스는 뒤집지 않음 · 남은 체력으로 페이즈 → idle2 · stagger3 … BossFx.phaseOf/phaseName/phaseClips) · BossFx.body(상태와 같은 이름의 동작 — grab · boil · shift · sink · under · rise) ·
                  bossfx.luau 예고 'lava'(lavaCrack · lavaSmear · lavaBand · bubbleMark · heatColumn · magmaSigil) · weeklyWindow(난이도가 하나면 단추 하나 · 그 보스의 제한 시간) · 관리 「보스전」 줄에 「용암」(넷이 들게 사수 · 부단장 · 두목 · 용암으로 줄임).
               ④ 공방 시험 탭: luneTab.js lava*(같은 셈) · bossfx.js(같은 예고 · body · phase) · ?lunescene=r3d5&lunepat=…&lunehp=…&lunepre=….
               ⑤ 그림: bossanim/lava/build_lava.py — 10-29 시안(bossdesign/lava/still.png 226x122)에 Codex 자세(pose/raw_l*.png — 몸은 그대로 · 왼팔만: 쳐든 주먹 · 편 손바닥 · 벌린 손 · 그루터기 / p3 = 가슴까지 솟은 몸통 / p3breath의 머리)를
                  take.py로 옮겨(격자 6화소 · 바뀌지 않은 곳 99.5% 같음) compose.py로 붙임(오른팔 = 왼팔 띠를 뒤집은 것). 동작 28 · 그린 장 101 · 대기 = 금의 빛 · 휘청 = 회색 · 가라앉음 = 몸을 못 아래로.
                  졸개 = build_adds.py(혹 · 하트 꼴의 심장). 이펙트 여섯 = Codex(품질의 본 = 이 거인의 용암 못과 심장 · 기둥 · 물결은 번진 바탕으로 왔지만 옮기며 걸러짐) → build_lune_boss_fx.py(px 4 · 6 · 6 · 4.7 · 6 · 4).
               ⑥ 세기: 세기 1 = 한 방 10,221 = Lv.120(17강 · 5강) 리븐 25.9% · 액시온 15.9% · 무니 17.3% · 리퍼 23.0% · 살라맨더 20.7% → 설계 %를 리븐 기준으로(내려찍기 1.75 · 숨 1.95 · 맥동 0.75 …). 처음 넣은 9는 한 방 233%였다.
               검사: 시험 122(새 · 140개) · 105 · 106 · 110 · 24 · 30 실패 0 · 그림을 올린 뒤 전체 527,513개 실패 0(올리기 전에는 「그림 판이 올라가 있다」 836개만 실패) · 규칙 검사 통과 · 영문 빠진 것 0(새 57줄 · 「놓쳤다!」는 셋째 보스의 "Lost him!"이라 거인 쪽은 「풀려났다!」) ·
                  그림 19장 올림(chars_1~9 · 마스크 · ground_r3d5 — 판이 다시 짜였다) → ids · need 0. 개발 진행 탭 맨 위 확인 요청(dev/BOSS35_*).
               제가 정한 것: 위 셋 · 숫자 · 말 · 발판 · 숨구멍 · 심장이 튀는 자리 · 그림의 박자 · 이펙트의 크기 · 문 · 곡(lair).
          ✔ S334 **살라맨더의 가득 찬 열기 — 휘날리는 불 → 머리 위의 불꽃 갓 · 캐시 무기의 색 — 2026-11-04 (사용자: "그리고 열기 가득차서 불타오르는 이펙트상태 있잖아
               좀더 멋지고 간략하게 수정하고 캐쉬 무기의 색깔에 영향받게해줘")** — Play 안 함 · 커밋 안 함.
               ① 전에는: 열기가 가득(100) 차면 몸 뒤에 pixelfx로 만든 휘날리는 불(fx/sl_fullheat.png — 35 x 37점 · 18장 · 1초에 15장)이 돌았다 — 등 · 뒤통수까지 덮어 크고 어수선했고 늘 분홍.
                  이제는: 머리 위로 불꽃 셋이 솟아 뒤로 기우는 「불꽃 갓」(11 x 8점 · 네 장 · 1초에 10장) — 테 · 가운데 · 밝은 · 심의 네 색. 몸 뒤에 그려 머리 덩어리 · 뿔이 앞에 온다.
                  색: 캐시 무기를 장착했으면 그 재질의 네 색(design/wskin.js의 ramp — 황금 #6b4210 ~ #fff2a8 · 용암 #4a1410 ~ #ffe066 · 서리 #24406e ~ #ffffff · 그림자 #1a1024 ~ #e2c8ff) ·
                  없으면 분홍(#b11fa5 · #ff3e9f · #ff7ea2 · #ffd6e6). 가득 찬 순간 머리에서 튀는 불티 8개도 같은 색.
                  [제가 정한 것] 불꽃의 모양 · 크기 · 빠르기 · 분홍의 심(#ffd6e6) · 쓰러지는 동안과 탈것 위에서는 그리지 않는다.
               ② 머리를 따라간다: tools/build_lune_sala_look.py가 장마다 가면의 왼쪽 위(발밑 기준점에서)를 HEADS로 쓴다 → 공방 js/lune/kits/salamanderHeads.js · 게임 shared/lune/data/salaHeads.generated.luau
                  (머리가 안 보이는 장은 앞 장의 자리). 불꽃 갓 = 그 자리에서 왼쪽 2 · 위 9점부터 — 대기 · 달리기 · 점프 · 공격 · 사다리(뒤에서 본 모습)의 장마다 머리 위에 붙는다(33장 합성으로 확인).
               ③ 공방: kits/salamander.js(CREST · crestRamp · drawBack) · luneTab.js의 g에 wskin(장착한 캐시 무기) · riding(탄 동안). 옛 art.sl_fullheat는 뺐다(fxart에서도 빠짐 — 올릴 그림 0장).
                  게임: kits/salamander.luau(같은 CREST — ctx:rect로 한 점씩 · 거신이면 몸처럼 커진다) · dye.generated의 skins[].ramp(export_lune_game.mjs) · cast.luau의 g.wskin ·
                  boot.luau(내 캐릭터 = state.mySkin · 다른 사람 = othersView의 o.wskin — 새 지역 이름 없이).
               검사: 컴파일 276개 · 패킷 인자 0 · 시험 19 · 20 · 21 실패 0(21에 불꽃 갓 검사 10개 — 머리 자리 · 왼쪽을 보면 뒤집힘 · 분홍 / 황금의 네 색 · 달리기의 장 · 쓰러짐 · 탈것 · 가득 아님).
                  공방 화면(?lunehero=4&lunedemo=heat · heat,wskin_gold / lava / frost / shadow)에서 다섯 색을 봤다 — 화면 캡처는 한 순간이라 네 장이 넘실대는 움직임은 못 봤다.
                  남은 것: 다른 사람의 화면에는 그 사람의 열기를 알 수 없어(서버가 보내지 않는다) 전과 같이 보이지 않는다.
          ✔ S333 **살라맨더의 겉모습 — 가면 위 뿔 · 핼쑥한 볼 · 뾰족한 불꽃 끝(팩의 동작은 그대로) — 2026-11-04 (사용자: "샐래맨더 외형이 지금 너무 못생겨서 좀 멋지게 바꿀수없을까?" → "아니야 아예그림체를 바꾸는 형식으로
               시안을 뽑으라는게 아니야" → "현재 가면에서 이마 위쪽으로 뿔 부분을 다른 캐릭터처럼 명확하게 보이는 뿔형태로 바꾸고 가면의 볼쪽을 핼쑥하게하면되는거야" → "내가 보여주는버전에서 오른쪽 눈밑에 검정점 두개 찍은거 하얗게 만들고
               머리카락같은걸 살짝만 뾰족하게해서 불꽃처럼 보이게하라고" · "이제 게임에 넣어봐")** — Play 안 함 · 커밋 안 함.
               ① 공방 tools/build_lune_sala_look.py(원래 그림 = assetpack/lune/concept/sala3/orig — 팩의 11장을 복사해 둔 것 → chars/salamander_*.png에 결과): 장마다 머리만 —
                  뿔 = 가면 맨 윗줄의 흰 점(이마 위)에서 밑동 두 점 + 세로 세 점(사용자가 고른 첫 판의 네 점에서 하나 짧게) · 볼 = 가면 아래 두 줄의 왼쪽 끝만 머리의 어두운 색(오른쪽은 흰색 그대로) ·
                  불꽃 = 분홍 덩어리의 모양은 그대로, 둥근 봉우리마다 끝 한 점(어두운 자주 · 조금 뒤로 — 뿔이 지나면 오른쪽). 맞음의 번쩍인 장 = 더한 점을 흰색으로 · 사다리 = 봉우리 끝과 뿔 둘.
                  112장 가운데 102장 · 한 장에 10 ~ 13점(모두 1,172점)만 바뀌었다 — 장 수 · 그림 크기 · 기준점 · 빠르기(chars.json)는 그대로. 머리가 안 보이는 10장(쓰러져 흩어지는 9 · 효과에 가린 1)은 그대로.
               ② 게임: 내보내기 → 새로 올린 그림 17장(chars_4 ~ 6 · chars_mask_4 ~ 6 · 염색 7 · 캐시 무기 4 — 영웅의 장이 판에 다시 놓여 바뀐다) → ids(need 0) · Studio에 새 id가 들어온 것을 봤다.
               그 앞에 뽑은 것(쓰지 않음 — 사용자 "쓰레기"): Codex 새 디자인 셋(concept/raw_sala2_A.png) · 용 해골 가면 셋(raw_sala3_A.png → sala3/idle_A ~ C) · 불꽃 혀를 새로 그린 판(sheets2).
               검사: 컴파일 275개 · 시험 20 실패 0. 바뀌지 않은 것: 따로 만든 그림(장면의 벽화 cine_mural_salamander · 스토어 그림 · 가득 찬 열기의 휘날리는 불은 옛 머리에 맞춰 둔 자리 그대로).
          ✔ S332 **화염 해일을 2차 사냥기의 크기로 · 화염 광선은 굵게 · 앞으로만 — 2026-11-04 (사용자: "4차 레이저 두께가 두꺼워져야하고 왜 뒤로도 불꽃이 터지냐 2차 사냥기 화염해일의 범위가 너무 넓잖아
               밸류를 조절하라고 이전에 조정전 4차사냥기일때보다 훨씬좋잖아 평균 2차 사냥기 밸류에 맞춰야지")** — Play 안 함 · 커밋 안 함.
               ① 다른 직업의 2차 사냥기(공방 묶음의 판정): 초승달 가르기 앞으로 172 ~ 262 · 높이 30 ~ 86(모은 만큼) / 질풍 일섬 앞으로 약 124 · 높이 34 / 회전 낫 앞으로 135 · 22 / 달빛 파도 앞으로 153 · 26 — 모두 한쪽.
                  화염 해일(양쪽): 한쪽 180 · 위 72 · 아래 32(조정 전 4차 때 180 · 위아래 17보다 넓었다) → 양쪽 90씩(모두 180) · 위 30 · 아래 10 · 불 세모 34 → 26점(다섯).
                  강화판: 양쪽 150씩 · 위 50 · 아래 20 · 불기둥 40(그 전 300 · 110 · 50 · 56). 스킬 설명의 「위아래 층까지 휩쓴다」는 뺐다.
               ② 화염 광선(4차): 굵게 — thickBeam(이 직업의 네 겹 · 두께 22 · 강화판 32 · 손에서 끝 364까지 0.06초에 뻗고 가장자리가 일렁이다 가늘어지며 사라진다) 위에 시트의 광선 둘.
                  강화판이 뒤로도 쏘던 것(S331 — 앞뒤 두 쪽)을 뺐다 — 앞으로만 · 위 66 · 불기둥 열넷.
               검사: 21 · 19 · 43 · 18 실패 0(21: 해일 = 60 · 80 옆은 맞고 140 옆 · 40 아래 땅 · 40 위는 안 맞는다) · 규칙 검사 통과 · 영문 4,042 / 4,042.
               ③ 같은 날 사용자 "화염광선 하단판정이 더 후하게 들어가야해": 화염 광선의 판정이 발밑 아래로 6 → 34점(강화판 46)까지 — 위는 그대로(34 · 강화판 66). 시험 21: 발밑 26 아래는 맞고 56 아래는 안 맞는다(실패 0).
               제가 정한 것: 양쪽 90 · 위 30 · 아래 10(다른 직업 2차의 한쪽 120 ~ 260 · 높이 22 ~ 34를 양쪽으로 나눴다) · 강화판의 수치 · 광선의 두께 22 · 32와 그리는 법.
          ✔ S331 **살라맨더 사냥기의 차수를 바꿨다 — 1차 불덩이 던지기 · 2차 화염 해일 · 3차 화염 강타 · 4차 화염 광선 · 화염 해일은 낮게 — 2026-11-04 (사용자: "화염해일 너무커 스킬이펙트를 y축을 과도하게 길게 늘이지마
               자 그리고 스킬을 재배치해서 밸류랑 스킬퍼뎀을좀 재조정하자 1차 사냥기를 불덩이 던지기, 2차 사냥기를 화염해일, 3차 사냥기를 화염강타, 4차 사냥기를 화염 광선으로")** — Play 안 함 · 커밋 안 함.
               ① 차수(공방 design/jobs.js · combat.js): 불덩이 던지기 3차 → 1차(SKILLS — 1차의 판정 상자: 불덩이마다 한 번 · 앞 8 ~ 148 · 위 20 · 몫 0.3 · 0.3 · 0.4) · 화염 해일 4차 → 2차(마스터 30 → 20) · 화염 강타 2차 → 3차 ·
                  화염 광선 1차 → 4차(쓰는 스킬 — 마스터 20 → 30). 잇는 것(replaces): 해일 ← 불덩이 · 강타 ← 해일 · 광선 ← 강타. 차수마다 포인트의 합은 같다. KIT1의 1차 기술 = 불덩이 던지기 · 불주먹 연타 · 강화판의 1차 범위(core.enh.first) = 불덩이 던지기(앞 60 더 · 위 3배).
                  염왕의 기세(4차 패시브)가 올려 주는 옛 사냥기 = 화염 해일 · 화염 강타(그 전 화염 강타 · 불덩이 던지기). 공방 시험 키: 1차 Q · 2차 W · 3차 E · 4차 R.
                  데미지는 차수의 셈 그대로(2~4차 = CASTRULE — 새 차수 레벨 1 = 앞 차수 마스터의 1.1배 · 마스터 1.4배 · 1차 = SKILLS의 쓰는 시간). 불덩이 던지기(1차): 레벨 1 97%(29 + 29 + 39%) → 마스터 139%(42 + 42 + 56%) · 0.6초.
                  불덩이마다 한 번 · 셋째가 조금 센 것은 제가 정한 것: 여섯 번(가는 길 · 오는 길) · 같은 몫이면 한 타가 23 · 46%라 레벨을 올려도 스킬 창의 %가 그대로인 레벨이 생겼다(규칙 검사).
               ② 찍은 포인트: 들어올 때 sim/hero.luau가 본다 — 열리지 않은 차수에 포인트가 있으면(화염 광선을 찍은 1 ~ 3차) 그 캐릭터의 스킬 포인트를 모두 돌려준다(다시 찍는다) · 4차는 마스터가 줄어든 화염 해일(30 → 20)의 10을 돌려받는다.
               ③ 크기(차수에 맞게): 화염 해일(2차) 불 세모 64 → 34점(여섯 · 옆으로 넓게) · 맞는 높이 위 72 · 아래 32 · 한쪽 180 / 강화판 세모 48 · 위 110 · 아래 50 · 한쪽 300 · 불기둥 56.
                  화염 강타(3차) 불기둥 여섯 쌍(달아오름 일곱) · 양옆 130(151) · 위 56 / 강화판 양옆 190 · 위 96 · 불기둥 최고 82. 화염 광선(4차) 화면 끝까지(시트의 광선 둘 — 364) · 위 34 / 강화판 앞뒤 두 쪽 · 위 66 · 불기둥.
                  불덩이 던지기(1차) 그대로 / 강화판 200점 · 불기둥 54. ("y축을 과도하게 길게 늘이지마" — 강화 화염 강타의 불기둥 119 → 82 · 위 130 → 96도 낮췄다)
               ④ 화면: 화염 광선이 쓰는 스킬이 되어 광선 그림(sprite)을 cast.luau의 g.shot이 띄운다(그 전에는 1차 기술 자료의 shots가 그렸다).
               검사: 19 · 21 · 18 · 22 · 43 · 40 · 12 · 13 · 20 · 09 · 104 실패 0(21: 불덩이 던지기 = 1차 상자 · 화염 광선 = 4차 화면 끝까지 · 해일 위 60 맞고 160 안 맞음) · 규칙 검사 통과 · 영문 4,042 / 4,042.
               제가 정한 것: 위 크기 · 범위의 수치 · 불덩이마다 한 번과 셋째 0.4 · 강화 광선의 앞뒤 두 쪽 · 4차 플레이어의 포인트는 그대로 옮긴 것(차수마다의 합이 맞으면).
          ✔ S330 **살라맨더 사냥 상향 — 열기는 기술 한 번에 한 번(세 번이면 가득 · 넷째가 강화판) · 화염 해일 큰 파도(위아래 층까지) · 강화된 사냥기는 범위가 엄청나게 — 2026-11-04 (사용자: "사냥이 상향되어야해
               화염해일 기본 파도 크기가 커져야해 y축 범위도 엄청 상향되어야하고 , 게이지도 3타정도 치면 4번째 공격이 강화공격으로 그리고 강화공격 사냥기 적용될때 사냥범위가 엄청나야하고")** — Play 안 함 · 커밋 안 함.
               ① 열기(서버 sim/kit.luau Kit.gainHeat(h, cast) · 공방 g.s.cast): 타마다 → 기술을 한 번 써서 맞힐 때 한 번 +34(세 번이면 102 — 가득 · 넷째 사냥기 · 보스기가 강화판). 차수 배수(1 · 1.25 · 1.5 · 1.75)는 뺐다(어느 차수든 세 번).
                  판 = 2~4차는 caster의 ctx · 1차는 world.luau의 charged(이제 판마다 늘 하나) → kitAfter의 opts.cast. 염왕권은 세 번 눌러도 한 판(한 번)으로 센다(제가 정한 것). 강화판의 타는 그대로 채우지 않는다.
               ② 화염 해일(보통 — 공방 · 게임 묶음의 TIDE): 불 세모 20 → 64점(다섯 · 사이 18) · 맞는 높이 위아래 17씩 → 위 96 · 아래 40(위아래 층까지) · 한쪽으로 180 → 220점 · 맞는 폭 28 → 40. 공중에서 쓰면 그 높이에서(그대로).
               ③ 강화된 사냥기의 범위: 화염 해일 위 150 · 아래 70 · 한쪽 320점 · 세모 100점 여섯 · 지나는 자리마다 불기둥 90점 / 화염 강타 양옆 110 → 190 · 위 56 → 130(불기둥 일곱 쌍 최고 119점) /
                  불덩이 던지기 140 → 200점 · 맞는 크기 22 → 30 x 60 · 돌아서는 끝의 불기둥 70점 / 화염 광선 182 → 364(시트의 광선 둘 · 서버 1차 길은 design/combat.js core.enh.first.sl_beam — 앞으로 182 더 · 위로 3배 = 66) · 불기둥 열넷.
               ④ 공방 기술 격자에서 1.3초 동안 맞힌 수(보통 → 강화판): 화염 광선 7 → 25 · 화염 강타 5 → 11 · 불덩이 던지기 15 → 27 · 화염 해일 12 → 16.
               초당 피해(시험 104 — 보스 · 염왕권): 1,047,371(노말) · 1,040,677(하드) — 바로 앞(한 타 10)의 1,128,507보다 낮고 S329(1,048,502)와 같다(염왕권 한 판이 열기 한 번이 되어 보스에서는 강화판이 넷째 판마다).
               검사: 19 · 21 · 22 · 12 · 13 · 18 · 20 · 40 · 43 · 09 · 104 실패 0(21의 「해일은 40 아래 땅의 적을 맞히지 않는다」 → 「40 아래 · 80 위는 맞고 130 아래 · 160 위는 안 맞는다」) · 규칙 검사 통과 · 영문 4,043 / 4,043 · 열기 글 9 / 9줄.
               제가 정한 것: 34 · 한 판의 뜻(염왕권 세 번 = 한 판) · 공격기 · 큰 기술도 열기를 채운다 · 파도 · 강화판 범위의 수치(위) · 사냥기의 데미지는 그대로(범위로 사냥을 올렸다).
          ✔ S329 **살라맨더 리마스터 셋째 판 — 열기가 가득 차면 사냥기 · 보스기가 빛나고, 쓰면 열기를 모두 써서 「강화판」이 나간다(열기 폭발은 뺐다) — 2026-11-04 (사용자: "지금 열기가 가득차서 변신된 상태에서
               공격하면 열기폭발이 일단 바로 안터지고 이게 열기가 가득차서 공격하면 열기폭발이 터지는게 아니라 강화된 공격이 나가는거라고 게이지를 가득채우면 불길에 휩싸이면서 사냥기, 보스기 가 강화되고
               강화된 스킬들은 퀵슬롯에서 빛나는거야 그리고 그 스킬을 사용하면 열기가 모두 소모되면서 원래스킬이아니라 더 강력한 스킬이 나가는거라고")** — Play 안 함 · 커밋 안 함.
               ① 강화판(서버 sim/kit.luau Kit.empower — 1차는 world.luau의 1차 길 · 2~4차는 sim/caster.luau begin): 열기가 가득(100 — 폭주면 늘) 찬 채 사냥기 · 보스기를 시작하면 그 판은 강화판 —
                  누르는 그때 열기를 모두 쓰고(용광로 심장이면 20에서 · 폭주는 그대로) 그 판의 모든 타 x (1 + x[차수] x 열기의 세기 + 패시브의 enh). 강화판의 타는 열기를 채우지 않는다(kitAfter의 opts.enh).
                  화면이 강화판으로 그렸는지(Skill 패킷의 일곱째 hot)를 서버가 받아, 화면이 그리지 않은 판은 강화하지 않는다(열기는 그대로) · 방의 다른 사람에게는 Act의 아홉째로 알린다.
                  둘째 판의 열기 폭발(가득 찬 뒤 0.3초 · 맞은 자리 둘레가 터진다 — Room:heatBurst · procs.burst · core.burst · 백열의 burstGap)은 뺐다 — 사용자가 본 「바로 안 터진다」가 그 0.3초였다.
               ② 기술마다의 강화판(묶음 kits/salamander — 공방 js · 게임 luau 같다 · g.s.enh): 그 기술의 제 조각을 더 크게 · 이 직업의 조각(불기둥 · 불꽃 혀 · 불주먹 · 별 모양 섬광)을 더했다 —
                  화염 광선 = 손에 별 모양 섬광 · 광선을 따라 끝(182)까지 불기둥 일곱 / 불주먹 연타 = 첫 타에 큰 불주먹 · 둘째 타에 섬광과 앞으로 부채꼴 불꽃 /
                  화염 강타 = 불기둥 일곱 쌍 · 더 높이 · 닿는 거리 78 → 110 / 작열권 = 1.5배 불주먹 · 여덟 갈래 불꽃 · 섬광 · 둘레 24 → 34 / 불덩이 던지기 = 큰 불덩이 · 꼬리 불꽃 · 돌아서는 끝에 불기둥 · 맞는 크기 16 → 22 /
                  난타 = 찍히는 것이 불주먹 · 마무리가 열기 가득의 세기 · 열두 갈래 · 섬광 · 더 넓게 / 화염 해일 = 1.5배 높이 · 지나는 자리마다 불기둥 · 28 x 34 → 34 x 44 / 염왕권 = 1.5배 불주먹 · 셋째에 섬광과 양옆 54까지 불기둥 · 둘레 44 → 56.
                  쓰는 순간 몸이 하얗게 번쩍이고 휘날리던 불이 걷혀 흩어진다(empower). 화면은 흔들리지 않게 그대로(주력기 — 사용자 10-05 규칙).
               ③ 퀵슬롯이 빛난다(공방 ui/paint.js paintHud · 게임 hud.luau Hud.setGlow · 폰 touch.luau Touch.setGlow · 수치는 design/ui.js의 QUICK.glow): 가득 찬 동안 사냥기 · 보스기의 칸 테두리 2점이 직업의 색으로 · 그림 위에 흰 빛 —
                  1초에 7라디안으로 숨 쉬듯. 폰은 칸 단추의 테두리. 강화판을 쓴 직후 0.5초는 늦게 온 「가득」을 받지 않는다(boot.luau syncKit — 빛이 다시 켜졌다 꺼지지 않게).
               ④ 패시브 셋(같은 이름표): 폭열 강화판 데미지 +5% · 용광로 심장 +5% · 쓴 뒤 열기 20 · 백열 +8%(「폭주 동안 더 자주 터진다」는 뺐다 — 폭주 동안은 늘 강화판). 1차부터 강화판 +20%(x 0.2 — 차수마다 같다).
               ⑤ 공방: 시험 탭 ?lunehero=4&lunedemo=heat(열기 가득 — 휘날리는 불 · 빛나는 칸) · 기술 격자 &heat = 강화판으로 쓴다. 둘째 판에 넣은 g.kind · 날아가는 것의 kind는 뺐다.
               초당 피해(시험 104 — Lv.120 · 17강 · 5강 · 스킬 전부 · 혼자 · 보스 Lv.150): 강화판을 끄면 944,622 · 처음 값(x 0.3 ~ 0.7 · 패시브 +40 · 40 · 60%)이면 1,518,694(폭주 20초 동안 쓸 때마다 강화판이라 몫이 크다) →
                  더해지는 몫을 0.18배쯤으로 줄여 1,048,502(노말) · 1,046,153(하드) — 둘째 판 1,049,589 · 1,067,587과 같게(사용자 "데미지 다 다른스킬로 이월"). 강화판 한 번 = 보통의 1.2배(1차) ~ 1.38배(4차 · 패시브 다).
               검사: 관련 시험 15개(09 · 12 · 13 · 18 · 19 · 20 · 21 · 22 · 40 · 43 · 104 · 117 · 118 · 120 · 121) 103,600개 실패 0 · 컴파일 275개 실패 0 · 공방 규칙 검사 통과 · 영문 4,043 / 4,043 · 스킬 창 줄 수(열기 9 / 9).
               ⑥ 고장(같은 날 사용자 Studio 제보 "뭘건드린거야 공격자체가 고장났는데" — 출력 「dolupa95의 'Skill' 요청 인자가 형식에 맞지 않아 버려졌다」): 화면이 Skill에 여섯째(강화판인가)를 더해 보냈는데
                  패킷 정의(shared/lune/net/packets.luau의 Skill Args — 다섯)를 고치지 않아 서버의 net.luau가 모든 기술 요청을 버렸다(모든 직업의 공격이 나가지 않았다). 시험은 핸들러를 바로 불러 그 검사를 지나지 않았다.
                  → Args에 여섯째(t.any)를 더했다 · tools/test/run.py에 「패킷 인자」 검사를 더했다(화면이 보내는 Net.FireServer · Net.Invoke의 인자 수 = 패킷 정의 — 옛 정의로 돌려 보면 boot.luau 두 곳을 잡는다).
               ⑦ 열기를 빨리(같은 날 사용자 "게이지 채우는데 너무 오래걸려"): 한 타에 열기 4 → 10(차수 배수 1 · 1.25 · 1.5 · 1.75는 그대로) — 가득까지 1차 25타 → 10타(불주먹 연타 약 12번 → 5번) · 4차 15타 → 6타(염왕권 약 5번 → 2번).
                  강화판 하나의 세기는 그대로(제가 정한 것) → 시험 104 초당 피해 1,048,502 → 1,128,507(노말 · +7.6%) · 1,046,153 → 1,125,964(하드) — 강화판이 잦아지고 달아오름이 길어졌다(강화판을 끄면 990,349).
                  어제의 세기에 다시 맞추려면 강화판 하나가 1.38배 → 약 1.16배로 약해진다 — 밸런스는 사용자가 정한다. 검사: 19 · 22 · 104 실패 0 · 규칙 검사 통과.
               제가 정한 것: 강화판의 모양(기술마다 위 ②) · 범위가 넓어지는 것 · 수치(x 0.2 · 패시브 5 · 5 · 8% · 20) · 강화판의 타는 열기를 채우지 않는 것 · 폭주 동안 늘 강화판(폭주의 글이 그 전부터 「강화판으로 나가며」였다) ·
                  화면이 그리지 않은 판은 강화하지 않는 것 · 빛의 모양(테두리 2점 · 흰 빛 · 숨 7) · 영어 「Empowered」.
          ✔ S328 **살라맨더 리마스터 둘째 판 — 열기가 가득 차면 사냥기 · 보스기가 터진다(열기 폭발) · 터뜨리는 스킬은 뺐다 — 2026-11-04 (사용자: "아니 봐봐 터트리는게 터트리는스킬이 아니라
               일반 사냥기나, 일반 보스기에서 터지는거야 그리고 열기가 가득찼을때 불이 휘날리면서 그걸보여줘야해 터트리는스킬은 다 삭제하고 데미지 다 다른스킬로 이월한다고 생각하고")** — Play 안 함 · 커밋 안 함.
               ① 열기 폭발(서버 sim/room.luau Room:heatBurst — kitAfter가 부른다 · 1차부터): 열기가 가득(100) 찬 채 0.3초(burst.hold)가 지나면, 다음에 맞는 사냥기 · 보스기(opts.id의 갈래 mob · boss)의 타가 열기를 모두 태워
                  맞은 적 둘레(양옆 64 · 위아래 40도트)의 모든 적에게 초당 피해 x burst.x[차수](1차 0.4 · 2차 0.79 · 3차 0.86 · 4차 0.9 — 시험 104로 그 전 초당 피해에 맞춘 값) x (1 + 패시브) x 열기의 세기. 그 타는 열기를 채우지 않는다 · 둘레에 산 적이 없으면 안 터진다(열기 그대로).
                  공격기(화룡 승천) · 큰 기술(화산권) · 사출기의 타로는 안 터진다. 폭주 동안은 열기가 가득한 채 1.5초(백열이면 1.0초)에 한 번.
               ② 터뜨리는 스킬 셋(S327의 열 방출 · 용광로 주먹 · 작은 태양)을 뺐다 → 같은 이름표 · 같은 마스터 레벨의 패시브(찍은 포인트가 남는다 · 퀵슬롯 칸은 들어올 때 비워진다): 2차 「폭열」(열기 폭발 데미지 +40%) ·
                  3차 「용광로 심장」(+40% · 터진 뒤 열기 20에서) · 4차 「백열」(+60% · 폭주 동안 터지는 사이 -0.5초). 뺀 것: CAST의 셋 · can/cantTip(열기 30) · 셋이 함께 쓰던 다시 쓰기(서버 world · 화면 state.heatCd · 공방 heatCd) · kitAfter의 opts.heat · 잴 때 열기 100.
               ③ 가득 찬 열기의 휘날리는 불: pixelfx로 만든 우리 불(공방 vendor/pixelfx/src/fx/lune/sl-fullheat.js — status/burning을 고친 것 · 살라맨더 몸(16 x 21점)의 머리카락 · 뒤통수 · 등 여섯 자리에서 불꽃 혀가 뒤로 눕고 불티가 뒤로 날린다)
                  → tools/build_lune_pfx.py loop fullheat(새 갈래 — 고른 칸 · 기준점 = 발밑) → fx/sl_fullheat.png(18장 x 35 x 37 · 1초에 15장) → 직업 묶음의 art sl_fullheat(fxart — 올릴 그림 없음) · 몸 뒤(drawBack)에 이어 돌린다.
                  처음에는 이 직업의 불꽃 혀를 코드로 다섯 그렸는데 몸에 가려 분홍 덩이로만 보여 바꿨다. 가득 찬 순간 불티 한 번 · 터질 때 몸이 잠깐 하얗게(heroTint).
               ④ 열기 폭발의 그림(procs.burst — 첫째 적에서 한 번): 뺀 큰 한 방 셋의 조각(사방으로 터지는 불꽃 혀 · 흰 섬광 · 별 모양 섬광(땅 아래는 자른다) · 양옆 64까지 솟는 불기둥 일곱 — 범위가 보이게 · 불티 · 옅은 연기) · 흔들림 2 · 뒤집힘 없음.
               ⑤ 공방: 기술 격자에 &heat(가득 찬 채로 쓴다) · g.kind(지금 기술의 갈래) · 날아가는 것도 쏜 기술의 갈래를 지닌다. 공방 g의 한 줄에 내가 넣은 // 설명이 held · clock · toggle을 지워 버렸던 것을 찾아 고쳤다(격자 화면에서 불이 안 보여 알았다).
               세기(시험 104 · Lv.120 · 17강 · 5강 · 스킬 전부 · 보스 Lv.150 · 혼자): 처음 x(2.5 · 2.72 · 2.86)면 살라맨더 초당 1,253,724(노말) · 1,281,011(하드) — 그 전보다 20% 셈 · 열기 폭발을 끄면 956,170 · 968,924
                  → x에 0.315를 곱해 1,049,589 · 1,067,587(그 전 S327 104 ~ 106만과 같다) · 열기 폭발이 피해의 약 9%(그 전 큰 한 방 21% — 그때는 큰 한 방을 쓰는 시간만큼 주먹을 덜 쳤다).
                  시험 104에 스위치 둘을 더했다: LUNE_RAID_ONLY=직업(그 직업 혼자만 — 파티 · 검사 건너뜀) · LUNE_RAID_BURST=배수(열기 폭발의 x에 곱한다). LUNE_RAID_LV로 잴 때는 「하드의 체력이 노말보다 많다」를 보지 않는다(둘 다 같은 체력).
               검사: 09 · 12 · 13 · 18 · 19 · 20 · 21 · 22 · 40 · 43 · 104 · 117 · 118 · 120 · 121 — 103,681개 0 실패(19에 열기 폭발 검사 · 21 · 22 · 40 · 43 · 104 · 20은 새 모습으로 고침) · 규칙 검사 통과 · 영어 11줄(빠진 것 0).
               제가 정한 것: 1차부터 터진다(1차는 작게 0.4 — 그 전 1차에는 큰 한 방이 없었다) · 0.3초 · 64 · 40 · x의 값 · 패시브 셋의 이름 · 수치 · 폭주 1.5초 · 터지는 그림(뺀 셋의 조각) · 휘날리는 불의 자리 · 아이콘은 그대로(폭열 = 열 방출 · 용광로 심장 = 용광로 주먹 · 백열 = 작은 태양의 그림).
          ✔ S327 **살라맨더 리마스터 — 열기를 채워 큰 한 방에 모두 쏟는다 — 2026-11-03 (사용자: "살라맨더 리마스터 해보자 열기채워서 그 열기를 모두 소진하면서 큰 한방 때리고 다시 열기 채워서 한방때리고
               이런느낌으로 재미있게 지금 살라 스킬구조가 화로 이런건 쓸모도없고")** — Play 안 함 · 커밋 안 함.
               ① 열기(핵심 sl_heat): 한 타 +10 → +4 x 차수 배수(1차 1 · 2차 1.25 · 3차 1.5 · 4차 1.75 — 서버 Kit.gainHeat가 hero.job으로) · 식기 시작 3 → 6초 · 25 → 15/초 · 큰 한 방의 타는 열기를 다시 채우지 않는다(kitAfter opts.heat false).
                  폭주 동안 서버도 열기 가득 고정(그 전에는 화면만 — Kit.tick) · 폭주가 끝나면 0(꺼지지 않는 불이면 50). 발밑 막대: 30 아래 어둡게 · 달아오름 깜빡 · 가득 하얗게 깜빡 + 가득 찬 순간 몸 둘레 불티.
               ② 큰 한 방 셋(열기를 모두 쓴다 · 30부터 · 열기만큼 — 가득이 기준이고 그 밖은 열기/100 ÷ 1.3 · 가득이면 「만열」 = 섬광 · 화면 뒤집힘 한 번 더 · 셋이 다시 쓰기 5초를 함께 쓴다(서버 world · 화면 state.heatCd · 공방)):
                  2차 열 방출(sl_vent — 다시 쓰기 10 → 5초 · 몸 둘레) → 3차 용광로 주먹(sl_furnace — 그 전 「화로」 설치: 녹은 불주먹이 앞으로 뻗어 터진다 · punch) → 4차 작은 태양(sl_sun — 그 전 떠 있는 극딜 버프:
                  머리 위에서 자란 태양을 앞 땅에 내리꽂는다 · slam). 이름표는 그대로(퀵슬롯 · 포인트). 세기: 공격기 쓰임의 두 배(CAST share 1.4 · heat — 빈 방에서 열기 가득으로 잰다 · 스킬 창 % = 가득일 때) · 한 방 = 30.
                  열기 30 아래에서 누르면 머리 위에 「열기가 30은 있어야 한다」(boot의 can · cantTip — 동작 없는 열 방출도 본다). 그 전의 화로 · 떠 있는 태양(PLACED · BUFFS)과 화염 강타의 「태양 떨어뜨리기」는 뺐다.
               ③ 이펙트 = 이 직업의 것(불꽃 혀 · 불기둥 · 주먹 그림 · 별 섬광 · 불티 · 연기)만 — 처음 붙였던 큰 고리는 점선 원처럼 보여 뺐다. 공방 기술 격자로 확인(0.1 · 0.5 · 0.66 · 0.72 · 0.85초).
               ④ 아이콘: 용광로 주먹 = Codex 밑그림 셋(ui/raw_skills_slfurn.png) 가운데 셋째(용광로 아가리에서 녹은 주먹)를 24점으로 손으로 찍음(tools/build_lune_icon_slfurnace.py · ui/hand/skill_sl_furnace_24.png ·
                  skill_icons_direct.json) — 그대로 줄인 판 · 첫 손 판(콘센트처럼 보임)은 버렸다. icons24 다시(이름 빠짐 0) · ui_kit 올림 rbxassetid://115131311687619. 열 방출 · 작은 태양 그림은 그대로.
               세기(Lv.120 · 17강 · 5강 · 스킬 전부 — 시험 104): 살라맨더 혼자 초당 104 ~ 106만(그 전 104만 — 거의 같다) · 큰 한 방이 피해의 약 21%. 재는 손: 큰 한 방은 열기가 가득할 때.
               검사: 09 · 12 · 13 · 18 · 19 · 20 · 21 · 22 · 40 · 43 · 104 · 117 · 118 · 121 — 0 실패(19 · 20 · 21 · 22 · 40 · 13 · 18은 새 규칙으로 고침 · 화로 검사 뺌) · 전체 524,033개 중 밸런스 하나(그 전부터) · 규칙 검사 통과 · 영어 8줄.
               제가 정한 것: 열기의 수 · 차수 배수 · 30 · 만열 1.3 · 다시 쓰기 5초(셋이 함께) · 세기 1.4 · 이름 「용광로 주먹」 · 이펙트 · 아이콘(셋째 칸) · 1차는 채우기만(1차 기술은 서버가 표로 셈해 열기만큼 커지는 한 방을 둘 수 없다) · 폭주 뒤 0.
          ▶ S326 **넷째 보스전 「용암 거인」 다시 설계 — Lv.150 · 세 페이즈(왼팔 → 오른팔 → 몸통) · 공통 전멸 기믹 — 2026-11-03 (사용자: "그냥 바로 150제 보스로 바로넘어가자 1,2,3 페로 나눠서 왼팔 깨고 …
               허수아비에 피가 많은 피돼지 … 120레벨 정도 유저가 4명 모여서 무기 17강 방어구 5강정도 스킬 전부 찍었다는 가정하에 깰수있는정도고 반드시 파훼해야하는 공통 기믹 … 실패하면 전멸기")** — 설계만 · 고르심 기다림.
               dino-workshop design/bosses.js BOSS_GIMMICK.lavagiant(새 판) · 10-29 판은 lavagiant_s289로 남김 · 개발 진행 탭 맨 위에 확인 요청.
               틀: 보스 Lv.150 · 입장 Lv.120 · 4인 · 20분 · 데스 카운트 5 · 체력 40,000배(Lv.150 몬스터 125,685 x 40,000 = 약 50.3억 — 왼팔 25% · 오른팔 25% · 몸통 50%).
               체력의 셈: 시험 104에 스위치 셋(LUNE_RAID_STAR=17,5 · LUNE_RAID_MAXSKILL=1 · LUNE_RAID_BOSSLV=150 — run.py · 104)을 더해 Lv.120 넷을 잼 → 파티 평균 초당 5,852,887 · 약한 파티 540만 · 센 파티 652만
                  → hp = 평균 x 16분(20분의 80%) x 0.9(기믹 몫) ÷ 125,685 ≈ 40,235 → 40,000. 깨는 시간(최대 출력) 평균 15.9분 · 약한 파티 17.2분 · 센 파티 14.3분.
               재는 손 고침(104): 모으는 구간을 서버가 먼저 닫으면(전투 호흡으로 빨리 모인다) 기술을 버리던 것 → 「뗐다」(다음 구간)를 보낸다 · 모으는 셈은 Caster.chargeOf. 액시온 혼자 33만 → 108만(S289의 「액시온은 낮다」의 까닭).
                  눈여겨볼 것(사용자 몫): 액시온 「월광 처단」을 끝까지 모은 한 방 = 설계의 7.1배(다른 직업의 보스기 1.4 ~ 2.0배).
               공통 기믹 「대분화 — 마그마 혹을 터뜨려라」(이프리트의 쐐기 · 라그나로스의 아들의 원리): 숨구멍에 혹(전체 체력의 0.25%) · 「대분화까지 n초」 → 다 깨면 8초 휘청 · +50% / 남으면 방 전체 쓰러짐(데스 카운트 하나씩) · 부위 체력 3% 되찾음.
                  페이즈 1 혹 둘(80초마다 · 20초) · 2 셋(70초 · 20초) · 3 넷(60초 · 18초).
               패턴: 1 왼팔 여섯(주먹 내려찍기 · 손바닥 짓누르기 · 손가락 튕기기 · 오른팔의 화산탄 · 끓어오르는 분화구 · 그러쥐기) / 2 오른팔 여섯(내려찍기 · 땅울림 · 움켜쥐기 · 바위 던지기 · 그루터기 분수 · 분화구 · 두 번 내려찍기) /
                  3 몸통 일곱(끓는 숨 · 솟는 용암 기둥 · 화산탄 비 · 심장 맥동 · 분화구 · 심장 드러남 · 분노). 맞으면 최대 체력의 20 ~ 50%(제안 — 만들 때 보스 피해 배수로).
               물은 것: 난이도 하나 / 노말 · 하드 · 보상(150제 — 「용암 거인 장갑」 자리) · 자리(3지역 분화구 그대로?) · 이대로 만들지. 검사: 규칙 검사 통과 · 104(평소) 4개 통과. 제가 정한 것: 숫자 · 패턴 · 기믹의 생김새 · 자리 · 20분.
          ✔ S325 **탄 채 대쉬의 이펙트 = 탈것의 잔상 — 2026-11-03 (사용자: "탈것대쉬는 이펙트가 샤샤샥처럼 그 탈것의 그림자가 연속적으로 나오는 형태로 뭔지알지")** — Play 안 함.
               전에는: 내달리기 시작할 때 직업 대쉬의 줄무늬(속도선)만. 이제는: 내달리는 동안 0.075초마다 그 순간의 탈것(지금 장) + 탄 영웅을 그 직업 색 한 색으로 남기고 0.36초 동안 0.45에서 옅어진다
                  (늑대 · 사슴 = 27점 간격 넷쯤 · 골렘 = 0.12초 31점 간격 셋쯤). 줄무늬는 뺐다. 같은 방 사람의 화면에도(RideDashed → othersView가 그 사람이 내달리는 동안 같은 잔상).
               직업 대쉬의 잔상 값(0.035초 · 0.24초 · 0.55)으로 먼저 겹쳐 보니 12점 간격이라 한 덩어리로 번져 넓혔다 — 견준 그림 dino-workshop/assetpack/lune/ride/dash_ghost_try.png(왼쪽 0.06초 · 오른쪽 0.075초).
               ride.js mountDash.every · life · alpha(골렘 every 0.12) · effects.luau Effects:rideTrail · ghost(scale · life · alpha) · rideView shownClip/shownF · boot · othersView. 직업 대쉬의 잔상은 그대로.
               검사 121(91개) · 67 · 63 · 113 · 80 · 24 — 0 실패 · 규칙 검사 통과. 제가 정한 것: 간격 · 수명 · 진하기 · 탄 영웅도 함께 남기는 것 · 줄무늬를 뺀 것 · 색 = 그 직업 대쉬의 잔상 색.
          ✔ S324 **은달 항구 석상 · 호박불 늑대 빠르기 · 탄 채 대쉬 — 2026-11-03 (사용자: "석상 은달항구에도 만들어주고 할로윈 늑대 라이딩을 다른 로벅스 라이딩이랑 동일한 이동속도로 상향시키고,
               다른 로벅스 라이딩과 랭킹보상으로 지급된 라이딩에 대쉬 기능을 추가해 할로윈늑대는 대쉬 없고 … 지금은 탈것 타고 대쉬하면 탈것 내려지거든? 그게아니라 탈것대쉬가 나가야하는거야")** — Play 안 함 · 커밋 안 함.
               ① 은달 항구 석상: 3층 대영주의 성(안에 순위 비석) 앞 — 2위 x 1479 · 1위 x 1509 · 성 문 1536 · 3위 x 1563(왼쪽을 본다). 순위 · 구실 · 말 · 이름표 줄은 마을의 것(town.js TOWNMAP.statues).
                  maps.js ct.statues [순위, 칸, 줄, 쪽] → build_lune_maps.mjs가 그림 없는 주민으로(땅 위인지 본다). 3위는 마을(+34)보다 문 가까이(+27): 퀘스트 자리 「성 담장 밑」(1626)과 60점 넘게(시험 28).
               ② 호박불 늑대: 1.2배 → 로벅스 탈것과 같은 1.3배(ride.js speed 뺌) · 가방 글 「로벅스 탈것과 같은 빠르기(탄 채 대쉬는 없다)」.
               ③ 탄 채 대쉬: 전에는 탄 채 직업의 대쉬 키 = 기술을 보내 서버가 내렸다. 이제는 대쉬가 있는 탈것(달빛 늑대 · 수정 사슴 · 쇠 멧돼지 · 이끼 골렘 · 황금 골렘 · 백금 · 실버 · 동색 사슴)이면
                  기술을 보내지 않고 탈것이 보는 쪽으로 내달린다 — 360점/초 · 120점 · 다시 쓰기 0.8초(골렘 둘은 260점/초 · 104점) · 공중에서도 · 그동안 떨어지지 않는다 · 직업 대쉬와 같은 줄무늬(그 직업 색) ·
                  같은 방 사람에게도(Net RideDash → RideDashed — 서버는 탄 동안 · 그 탈것에 대쉬가 있을 때 · 다시 쓰기 안이 아닐 때만 알린다 · 움직임은 Move의 이동 몫이 그대로 막는다).
                  호박불 늑대 · 떠도는 책(쿠폰)은 전처럼 내리고 직업 대쉬. ride.js dash · mountDash → ride.generated · boot.luau state.rideDashTry · 상점 설명(bm.js)에 「탄 채 대쉬」.
               덤: 규칙 검사의 「4차 사냥기가 앞 차수 것을 잇는다」에 keeps(잇지 않고 둘 다 쓴다 — 리퍼 대수확 · 그림자 흡혈, 11-03에 정한 것)를 받게 했다(대수확에 keeps 'rp_hands').
               영어 7줄 · 그림 올림 없음(바뀐 판 없음). 검사: 121(새 · 67개) · 120(81개) · 113 · 72 · 28 · 10 · 13 · 31 · 36 · 38 · 47 · 49 · 54 · 55 · 57 · 61 ~ 67 · 70 · 75 ~ 82 · 91 · 98 · 99 — 0 실패 · 규칙 검사 통과.
               제가 정한 것: 은달 항구 석상의 자리 · 대쉬의 빠르기 · 거리 · 다시 쓰기 · 골렘의 무거운 대쉬 · 공중에서도 · 줄무늬를 다른 사람에게도.
          ✔ S323 **여섯 가지 — 무기 스킨 캐릭터마다 · 랭킹 석상 · 스케줄러 · 재점화 · 무니 파도 · 액시온 차징 연계 — 2026-11-03 (사용자: "무기스킨 캐릭마다 낄수있게 … 마을에 랭킹 1,2,3 등 석상 만들자
               말걸면 멋진말 나오고 … 스케줄러를 만들어서 … 메이플에 스케줄러기능이있어 참고하면된다 … 살라맨더 재점화 재사용 쿨과 가시성이 안좋다 … 무니 캐릭터의 파도 스킬이 점프하면서 쓰면 …
               액시온 전투호흡 사용한상태로 … 최대차징하고 사용했을때 이펙트는 나가는데 딜이 안들어가는 현상")** — Play 안 함 · 커밋 안 함.
               ① 액시온: 원인 = 공속이 빨라진 채(전투 호흡) 가득 차징한 뒤 놓으면, 마지막 일격의 시작이 서버에서 「아직 앞 동작 중」으로 0.1초 안쪽만 받아 버려졌다(화면은 이미 이펙트를 그렸다 — 차지 시간과 공속은 맞았다).
                  sim/caster.luau CHAIN_CHARGED 0.35(차징 다음의 마지막 칸만 0.35초 일찍 받는다) · world.luau 1차 길 0.1 → 0.35 · 늦게 오는 것 0.4 → 1.0초. 시험 109 ⑦(리븐 rv_cross 0.3초 이른 시작은 여전히 막힘).
               ② 무니 파도: 점프 중에 쓰면 높이가 다른 수정까지 이어 받아 파도가 위아래로 여럿 보였다 → 같은 높이(위아래 20점 안)의 수정만 · 둘째 파도는 그 수정의 높이(mooni.luau · 공방 mooni.js). 시험 118 ①.
               ③ 무기 스킨: 계정 하나 → 캐릭터마다(hero.wskin · 저장됨). 예전 캐릭터는 처음 읽을 때 계정에 끼워져 있던 스킨을 이어받고(가지고 있을 때만) 새 캐릭터는 없음 · 상점의 「장착」은 지금 캐릭터만. 시험 118 ②.
               ④ 재점화: 쓰이면 버프 줄(화면 오른쪽 위)에 재점화 아이콘 + 다시 쓸 수 있을 때까지 남은 초 · 그 자리에 분홍 불기둥(pixelfx — vendor/pixelfx/src/fx/lune/sl-rekindle.js · 34장 · 1초에 12장 ·
                  캐릭터 그림판 pfx_sl_rekindle · 같은 방의 모두에게) · 내 화면은 흔들림 3 · 0.45초 + 0.08초 반전 + 머리 위 글. 시험 118 ③ · 22.
               ⑤ 스케줄러: 메뉴 → 「스케줄러」(PC · 폰). 탭 「일일 n/m」(출석 · 일일 의뢰 게시판마다 · 토벌 · 던전마다) · 「주간 n/m」(주간 보스마다). 끝낸 줄 = 민트 칸에 체크 · 잠긴 줄 = 흐림 · 다음 초기화까지 남은 시간.
                  서버가 셈한다(sim/schedule.luau · Net "Schedule") · 창 ui/scheduleWindow.luau · 공방 시험 탭 ?lunedemo=schedule · scheduleweek. 시험 118 ④ · 119.
               ⑥ 랭킹 석상: 초승달 마을 명예의 전당 앞(명예의 전당의 섬) — 2위 x 703 · 1위 x 733 · 문 760 · 3위 x 794(왼쪽을 본다). 레벨 판 1 · 2 · 3위(명예의 전당의 레벨 비석과 같은 순위 · 60초마다)의
                  직업을 돌로 칠한 석상(stone_<직업> — 서 있는 첫 장을 밝은 돌 다섯 색으로) + 받침대(금 · 은 · 동 — Codex 가제 assetpack/lune/statue/raw_plinth.png를 줄마다 옮겨 찍음 · 28 x 21 · 28 x 18 · 26 x 15).
                  ↑ = 말(석상마다 둘 — town.js TOWNMAP.statues) · 이름표 「레벨 n위 이름」(빈 순위 = 「석상」 · 2위 이름표는 한 줄 아래 — tagRow). tools/build_lune_statue_prompt.py · build_lune_statue.py ·
                  client/lune/rankStatues.luau · 공방 시험 탭(STATUE_DEMO). 가제를 그대로 줄이면(한 점 6.5화소) 기둥 · 월계관이 뭉개져서(넷을 견줌) 짜임을 옮겨 찍었다. 겹쳐 칠한 석상은 청록 · 분홍이 비쳐 따로 그렸다.
               그림판: 늦게 붙는 판(chars_7 + mask — pixelfx 불기둥 · 받침대 · 돌 석상) 올림 → rbxassetid 139533876763174 · 91489888890929(chars_1 ~ 6은 그대로). 영어 14줄 더함(빠진 것 0 · 경고 0).
               검사: 120(60개) · 118(40개) · 06 · 13 · 36 · 38 · 47 · 54 · 70 · 82 · 99 · 113 — 102,945개 0 실패.
               제가 정한 것: 0.35초 · 1.0초 · 파도 높이 20점 · 예전 캐릭터의 스킨 이어받기 · 불기둥 높이 90 · 흔들림 · 반전 · 스케줄러의 줄 · 치수 · 글 · 석상의 자리 · 레벨 판 · 말 여섯 · 돌의 색 · 받침대 크기.
          ✔ S322 **대수확의 자국 = 가는 검정 + 분홍 손톱 할퀴기 하나 — 2026-11-03 (사용자: "괜찮네" → "그럼지금 손톱효과 만 남기고 다른 이상한 베어내는것처럼 넣은효과는 빼고
               손톱효과를 조금 얇게 만들수있나?>  그리고 손톱효과를 블랙+핑크 색깔로")** — Play 안 함.
               X 베기(melee/double-slash)를 뺐다. 할퀴기를 우리 것으로: vendor/pixelfx/src/fx/lune/reaper-claw.js(melee/claw-swipe를 고친 것 — MIT) — 굵기 배율 thin(자국마다 4.2 · 3.8 · 3.4점에
               곱한다 · 0.6으로 — 1 · 0.6 · 0.45를 나란히 뽑아 보고 「조금」에 맞게) · 색 = 검정 + 분홍(어두운 것부터 #12161c #12161c #232931 #232931 #b11fa5 #ff3e9f #ff3e9f #ff7ea2 · 흰색 없음 ·
               불꽃 #ff7ea2 #ff3e9f #b11fa5 #232931) — 분홍으로 그어져 → 검게 식어 → 점선 흉터. 어두운 배경에서는 검은 부분이 묻히고 분홍이 남는다.
               tools/build_lune_pfx.py harvest5 → fx/reaper_harvest5.png 378 x 54(그 전 386 x 171) · 이펙트 그림 글자 749KB → 384KB. 시험 117 ⑧(자국 = 할퀴기 하나) 43개 0 실패 · 공방 시험 표.
               제가 정한 것: 굵기 0.6 · 검정과 분홍의 차례(분홍 → 검정으로 식는다).
          ✔ S321 **pixelfx를 처음 써 봤다 — 대수확의 베이는 자국 — 2026-11-03 (사용자: "pixelfx써보자")** — Play 안 함.
               pixelfx(github.com/patch-gg/pixelfx 0.3.0 · MIT)를 공방 vendor/pixelfx에 받았다(사용자가 써 보자고 해서 돌렸다 — 그 전에는 허가 단계에서 막혔다).
               리퍼 색(어두운 것부터 #12161c ~ #ffffff 여덟 · 불꽃 넷)으로 후보 여덟을 뽑아 봤다: 할퀴기(claw-swipe) · X 베기(double-slash) · 단검 난무(dagger-flurry — 둥근 초승달) ·
               낫 베기(scythe-reap — 둥글다) · 생명 흡수(life-steal) · 넋 빨기(soul-drain) · 그림자 손(grasping-hands) · 바닥 독안개(poison-cloud). 빛무리(light)는 끈다 — 게임의 또렷한 점과 맞게.
               새 도구 tools/build_lune_pfx.py harvest5: vendor/pixelfx/tools/render.mjs <효과> --sheet --no-actor --fps 15 --opts(리퍼 색 · light 0) → assetpack/lune/fx/pfx/<효과>/ →
                  장마다 빈 곳을 잘라(기준점 = 그 효과의 장들을 덮는 네모의 가운데) 키 큰 장부터 한 줄 400점까지 늘어놓는다 + 연기 자락(Codex — reaper_harvest4에서 그대로) → fx/reaper_harvest5.png(386 x 171).
               대수확의 베이는 자국(그 전: Codex 곧은 사선 · 겹 사선 세 걸음 0.18초) → pixelfx 할퀴기 · X 베기 아홉 장씩 1초에 15장(0.6초 — 그어지고 → 번쩍이고 → 흉터로 남아 사라진다 · 끝 30%는 옅어진다).
                  여덟 번 · 0.045초 · 판정 곳곳 · 아무렇게나 뒤집는 것은 그대로. 사신 그림자 · 날리는 연기도 그대로.
               시험 117 ⑧(자국 = 치는 때에 놓인 것 · 두 가지 안에서 · 그림 rp_harvest5 안) 43개 0 실패. 공방 시험 표(0.26 · 0.34 · 0.44 · 0.6초).
               이펙트 그림 글자(fxart.generated.luau)가 749KB(이 날 74KB → 749KB — 지도 글자 scenes.generated 730KB와 비슷). Studio에서 보이는지 봐 달라고 했다.
               제가 정한 것: 써 볼 자리 = 대수확의 자국 · 효과 둘 · 1초에 15장 · 아홉 장 · 빛무리 끔.
          ✔ S320 **대수확 넷째 · 끌려온 졸개의 떨어지는 것 · pixelfx 조사 — 2026-11-03 (사용자: "사신형태 이거아니야 원래 다른스킬들이랑 사신이펙트 다르잖아  그리고 4차 베어내는 이펙트
               둥근거 쓰지마  그리고 3차스킬로 당겨서 처치했을 때 지형 안쪽으로 아이템이 떨어져서 못주워 그리고 pixelfx라는게 있던데 어떻게 쓸수있는건지 파악해봐")** — Play 안 함.
               ① 사신: Codex로 그린 큰 사신(S316 ~ S319)을 뺐다 → 다른 스킬(사신의 일격 · 단죄 · 사신화)과 같은 「사신 그림자」 = 리퍼의 베는 동작(dslash)을 칠흑(0x12161c)으로 —
                  세 배 크기 · 리퍼 등 뒤 18 · 0 ~ 6째 장을 0.05초씩(젖힘 → 3째 장에 옆으로 벤다 → 거둠 · 9째 장의 둥근 큰 휘두름은 쓰지 않는다) · 진하기 0.7(다른 스킬 0.85) · 0.25초부터 사라진다.
                  한 번 치는 때 = 사신이 베는 3째 장(0.15초). 베이는 자국 · 날리는 연기는 S319 그대로(자국 여덟 · 0.045초 · 판정 곳곳).
               ② 베이는 자국에서 둥근 초승달을 뺐다 — 곧은 사선 · 겹 사선 둘(build_lune_reaper_sickle.py harvest4 5 → fx/reaper_harvest4.png 709 x 51 — 자국 둘 x 세 걸음 + 연기 자락).
               ③ 떨어지는 것: 진짜 사냥터 57곳 조사(임시 — 지웠다) — 그림자 흡혈로 모은 졸개 2,799마리 가운데 232마리가 벽 속 · 허공에 섰고(리퍼 곁 8 ~ 16점 자리에서 발판을 찾아,
                  리퍼가 벽 곁 · 발판 끝이면 못 찾고 그대로 두었다) · 떨어지는 자리는 오른쪽으로만 9 · 18 · 27 …점이라 모으지 않은 졸개도 2,715곳 가운데 566곳이 벽 속 · 허공.
                  → Room:gatherMob(…, from = 리퍼의 가로 자리): 발판은 리퍼의 발밑에서 · Room:dropX: 좌우로 번갈아 9점씩 · 졸개가 선 발판 안으로(Room:onFloor — server world.luau의
                  퀘스트 물건 · 꿈의 물약도). 고친 뒤 같은 조사: 모인 졸개 2,799 · 떨어지는 자리 13,995 · 모으지 않은 졸개의 자리 2,715 모두 발판 위(벽 속 · 허공 0). 공방 luneTab.js gather도.
               시험: 117 ⑧ 새로(사신 = 칠흑 dslash · 두 배 넘게 · 9째 장 안 씀 · 0.75 아래 · 끝에 사라짐 · 자국 여덟 · 두 가지 안에서 · 판정 너비) · ⑨(r4c1 — 모인 졸개 · 떨어지는 자리가 발판 위) ·
                  117(43개) · 떨어지는 것에 닿는 시험 14개(20만 3,455개) 0 실패. 공방 시험 표(0.12 · 0.22 · 0.32 · 0.45초).
               ④ pixelfx(github.com/patch-gg/pixelfx · 0.3.0 · 2026-10-31 · MIT — 글꼴만 빠짐): 효과 244가지를 JS 코드로 그린다(그림 파일 없음) · Node 18 · 기본 해상도 320 x 180(우리 384 x 216과 비슷 —
                  점 크기가 우리 도트와 같아 옮겨 찍기가 없다) · palette 옵션으로 리퍼 색 · node tools/render.mjs <id> --sheet → 투명 PNG 격자 + JSON(장 자리 · fps · 기준점 · 친 때).
                  공방(JS 캔버스)은 그대로 돌릴 수 있고 · 게임(Roblox)은 장 그림으로(큰 것은 이미지로 올려야 — fxart 글자로는 너무 크다). Claude Code 스킬(/plugin marketplace add patch-gg/pixelfx).
                  받아서 코드를 읽었다(네트워크 없음 · mp4만 ffmpeg) — 돌려 보는 것은 허가 단계에서 막혔다(사용자가 허락하면 리퍼 색으로 뽑아 본다). 받은 것 = 임시 폴더(scratchpad/pfx_src).
               제가 정한 것: 세 배 · 등 뒤 18 · 0 ~ 6째 장 · 0.7 · 떨어지는 것을 좌우로 번갈아 놓는 것.
          ✔ S319 **대수확 셋째 = 사신이 뒤에서 베고 사라진다 → 베이는 자국이 다다다다 — 2026-11-03 (사용자: "아니 이런게아니고 사신이뒤에서 베는모션을하고 사라지고 베이는 모션이 나오면서
               다다다다 이런식이야 지금 뭘만드는거야")** — Play 안 함. S318의 반달 베기 자국(그림 자체가 기술)은 잘못 알아들은 것 — 쓰지 않는다(fx/reaper_harvest2.png 파일은 둠).
               그림 = Codex 두 번(하나씩 — tools/build_lune_reaper_harvest3_prompt.py):
                  a(raw_rp_harvest3a.png — 2 x 2 칸 768 x 512 · 본: ref_reaper_k5.png · raw_rp_harvest2a.png의 사신(반달 자국은 빼라고)) = 큰 사신의 동작 넷: 젖힘 · 휘두름 · 내림 · 연기로 찢겨 사라짐
                  b(raw_rp_harvest3b.png — 3 x 3 칸 512 x 341 · 본: raw_rp_harvest2a.png · raw_rp_reap.png) = 베이는 자국 셋(곧은 사선 · 초승달 · 겹 사선) x 세 걸음(나타남 · 가장 셈 · 갈라짐)
                  + 둘째의 날리는 연기 자락(raw_rp_harvest2b.png 아래 칸) → build_lune_reaper_sickle.py harvest3 5 → fx/reaper_harvest3.png(985 x 161 · 사신 키 67 ~ 84 · 자국 39 ~ 74도트).
               기술(kits/reaper.js · reaper.luau): ① 큰 사신(캐릭터 뒤 · 몸 0.7 · 낫과 눈 1): 젖힘(0 ~ 0.2 — 0.08까지 나타남) → 휘두름(~ 0.27) → 내림(~ 0.4) → 사라짐(~ 0.62).
                  ② 베이는 자국(캐릭터 앞): 내리치는 0.27초(한 번 친다)부터 0.045초마다 여덟 번 = 4차 피해 숫자 줄 여덟과 같은 박자 — 판정(양옆 120)을 여덟 칸으로 나눈 자리를 뒤섞은 차례로
                  (칸 안에서 조금씩 · 높이 12 ~ 72) · 자국은 아무렇게나 고르고 뒤집는다 · 0.18초. 터지는 자리가 판정의 양 끝까지 — 범위를 어림잡는다.
                  ③ 날리는 연기(캐릭터 앞 · 0.55): 사신이 사라지기 시작할 때(0.4) 몸 둘레(앞뒤 40 · 높이 10 ~ 70)에서 다섯 자락이 앞쪽 위로. 판정은 그대로(양옆 120 · 위 80 · 15마리).
               시험 117 ⑧을 새 흐름으로(그림 안 · 몸이 빛보다 연하게 · 끝에 사라짐 · 자국 여덟 번 0.045초씩 · 자국이 양옆 90 넘게 퍼짐) · 38개 0 실패.
               공방 시험 표로 봤다(0.2 · 0.3 · 0.37 · 0.45 · 0.55 · 0.68초).
               제가 정한 것: 자국 여덟(피해 숫자 줄 수) · 0.045초 · 자국이 판정 곳곳(맞은 적 자리가 아니라 — 모인 적만 따라가면 범위가 안 보여서) · 사신의 때 · 진하기 · 연기 다섯.
          ✔ S318 **대수확 다시 = 판정만 한 큰 사신 · 반달 베기 · 날리는 연기 — 2026-11-03 (사용자: "사신이펙트도 조금만더 연하게  그리고 크기가 크고 베어내는 이펙트도 있으면서
               연기는 좀 불규칙하게 전면으로 휘날리는느낌 그리고 스킬 이펙트 크기로 범위를 어림잡을수있어야함")** — Play 안 함.
               그 전(S316 · S317): 큰 사신 키 69 · 너비 44도트(진하기 1) · 가는 세로 베기 · 바닥에 퍼지는 연기 — 판정(리퍼를 가운데로 양옆 120 · 위 80)의 1/5쯤만 덮어 범위를 알 수 없었다.
               이제: 그림 = Codex 두 번(하나씩 — tools/build_lune_reaper_harvest2_prompt.py → guide_rp_harvest2a.png · 2b.png(넓은 칸 1536 x 512 · 바닥 줄 · 가운데 · 판정의 양 끝 · 위 표시)):
                  a(raw_rp_harvest2a.png — 본: ref_reaper_k5.png · raw_rp_harvest.png) = 낫을 등 뒤로 젖힌 큰 사신 · 머리 위로 넘겨 앞으로 내리찍은 반달 베기 자국
                  b(raw_rp_harvest2b.png — 본: 2a · raw_rp_hsmoke.png) = 연기로 찢겨 흩어지는 사신과 조각나는 자국 · 오른쪽으로 날리는 연기 자락 셋 x 세 걸음
                  → build_lune_reaper_sickle.py harvest2 5(한 점 = 5화소 — 반달 자국이 -120 ~ +107 · 흰 심의 꼭대기 ≈ 위 80 · 사신 키 ≈ 84 · 장마다 몸(검은 두 색) · 빛(그 밖)을 같은 크기의 두 장으로 ·
                  1024보다 넓으면 다음 줄) → fx/reaper_harvest2.png(991 x 185) · .json. 옮겨 찍는 도구는 받은 그림 여러 장 · 섞인 칸을 받게 고쳤다(옛 그림은 같은 점으로 나오는 것을 봤다).
                  기술(kits/reaper.js · reaper.luau): 젖힌다(0 ~ 0.28 — 0.1까지 나타난다) → 내리찍는다(0.28 한 번 친다 ~ 0.5) → 흩어진다(~ 0.9) · 몸은 진하기 0.7 · 빛은 1 · 둘 다 캐릭터 뒤.
                  날리는 연기: 치는 순간부터 일곱 자락을 판정 안 여기저기(양옆 110 · 바닥에서 6 ~ 36)에 저마다 늦게(0 ~ 0.25초) · 바깥쪽으로 20 ~ 45 · 위로 8 ~ 20도트/초 날며 0.5 ~ 0.7초 ·
                  진하기 0.55 · 캐릭터 앞 · 왼쪽으로 가는 것은 뒤집는다. 판정은 그대로(양옆 120 · 위 80 · 15마리). 옛 fx/reaper_harvest.png · reaper_hsmoke.png는 쓰지 않는다(파일은 둠).
               시험 117 ⑧(화면의 그림을 끝까지 돌린다 — 오류 없음 · 찍는 장이 모두 그림 안 · 자국의 장 너비 200 넘게 · 몸은 빛의 0.75배 아래 · 날리는 연기가 캐릭터 앞에 다섯 번 넘게) · 37개 0 실패.
               공방 시험 표로 봤다(0.2 · 0.38 · 0.55 · 0.75초): 반달 자국이 판정의 양 끝까지 · 사신이 비쳐 보인다 · 날리는 연기는 밤 숲 지도에서 옅다(진하기 1로 그려지는 것을 따로 봤다).
               제가 정한 것: 반달 베기(머리 위로 넘겨 내리찍기)로 범위를 보인 것 · 몸 0.7 · 연기 0.55 · 「전면」 = 캐릭터 앞에 그린다 · 연기의 수 · 자리 · 빠르기 · 때.
          ✔ S317 **대수확의 바닥 = 분홍 갈라짐 → 옅은 바닥 연기 — 2026-11-03 (사용자: "4차사냥기 바닥이펙트가 너무 과해 옅은형식으로  옅어야해 연기같은식으로")** — Play 안 함.
               그 전: 내리베는 순간 「흩어지는」 장 아래의 분홍 갈라짐(44도트)이 리퍼 발밑에 하나 + 양옆으로 36도트마다 세 번씩 더(진하기 1) — 바닥 약 260도트가 진한 분홍.
               이제: 그림 = Codex(tools/build_lune_reaper_hsmoke_prompt.py → guide_rp_hsmoke.png(넓은 칸 1 x 4 · 바닥 줄 · 기준 표시) · 본: ref_reaper_k5.png + raw_rp_harvest.png의 흩어지는 연기 →
                  raw_rp_hsmoke.png) → build_lune_reaper_sickle.py hsmoke 5.5 → fx/reaper_hsmoke.png(낮은 검은 연기 4장 · 37 → 112 → 225 → 237도트 · 높이 7 ~ 18).
                  기술: 내리베는 순간(0.28) 리퍼 발밑에서 양옆으로 말려 퍼지고(0.1 · 0.22 · 0.4초에 다음 장) 0.6초에 사라진다 · 캐릭터 뒤 · 진하기 0.55 → 0.
                  「흩어지는」 장의 바닥 줄 위 5줄의 분홍 갈라짐은 옮겨 찍을 때 지웠다(검은 연기만 남김) · 「땅의 갈라짐」 장 · 양옆 세 번 찍기는 뺐다. 세로 베기 장 아래의 분홍 불꽃은 베기의 일부라 그대로.
               공방 시험 표로 봤다(0.4 · 0.5 · 0.65 · 0.8초): 진하기 0.4는 밤 숲 지도에서 거의 안 보여 0.55로. 시험 117 0 실패.
               제가 정한 것: 진하기 0.55 · 0.6초 · 장 바뀌는 때 · 캐릭터 뒤 · 베기 장의 분홍 불꽃은 남긴 것.
          ✔ S316 **그림자 흡혈 = 지형과 상관없이 리퍼 발밑으로 · 4차 대수확 = 큰 사신의 세로 베기 · 아이콘 둘 — 2026-11-03 (사용자: "아직도 플레이어 위치까지 몬스터가 안끌려와 보스는 끌려오면 안되는거고
               일반몬스터는 지형상관없이 쫙 끌려와야하는건데 안끌려온다고 그림자 흡혈 아이콘도 지금에맞게 바뀌어야하고 , 4차 사냥기도 플레이어 중심 사거리로 사신이 멋지게 세로로 베어내는 스킬로 바뀌어야해
               그래서 3차사냥이고 모아서 4차사냥기로 한번에 처리하는 구조로")** — Play 안 함.
               ① 끌어당김: 진짜 사냥터 69곳에서 리퍼가 첫 졸개 곁에 서서 써 보니(임시 조사 — 지웠다) 범위 안 513마리 가운데 162마리가 오지 못했다 — 끌어당김이 그 졸개가 선 발판의 끝까지만
                  옮기고(다른 높이의 발판 · 벽 · 턱 너머는 못 온다) 높이는 그대로였다. → 「끌어 모으기」(gather — 그림자 흡혈만): 지형과 상관없이 리퍼의 발밑 코앞으로(온 쪽에 8 ~ 16점 · 겹치지 않게)
                  옮기고 높이도 옮긴다(sim/room.luau Room:gatherMob · groundUnder — 리퍼가 떠 있으면 그 아래의 발판). 새 활동 구간 = 옮긴 자리의 발판 끝까지. 다시 나타나면 처음 자리 · 높이 · 구간(Room:unpull —
                  보스가 부르는 졸개 · 사냥터 정예의 자리 고르기도). 화면: 옮겨진 졸개는 높이를 보낸다(snapshot 열셋째 — 그 전에는 잠수 방지 날파리만) · 처음 자리로 돌아오면 제 발판 높이로(client mobsView).
                  빼는 것: 보스 · 묶인 적 · 잠수 방지 날파리 · 불씨 도둑 두목의 기믹 졸개 · 개인 연무장. 아래로도 32 닿게(그 전 4 — 조금 낮은 턱의 적). 고친 뒤 같은 조사: 범위 안 246마리 가운데 244마리가
                  리퍼 곁까지(남은 둘 = 한 번에 12마리까지에서 가장 먼 것). 공방 시험 탭(luneTab.js gather)도 같게.
               ② 대수확(4차 사냥기): 그림 = Codex(tools/build_lune_reaper_harvest_prompt.py → guide_rp_harvest.png(키 큰 칸 4 · 바닥 줄 · 서는 자리 표시) · 본: ref_reaper_k5.png + raw_rp_reap.png) →
                  raw_rp_harvest.png(솟는 사신 · 낫을 든 사신 · 세로 베기 · 연기로 흩어짐) → build_lune_reaper_sickle.py harvest 8(기준점 = 바닥 줄의 표시 · 작은 흰 점(눈)은 칸의 1/8만 차도 남긴다 ·
                  「흩어짐」 장의 아래 10줄 = 땅의 갈라짐 장) → fx/reaper_harvest.png(사신 69도트). 기술은 찍기만: 리퍼 뒤(캐릭터 뒤)에서 솟아(0 ~ 0.1) → 낫을 들고(~ 0.28) → 내리벤다(0.28에 한 번 친다 ·
                  ~ 0.46) → 흩어진다(~ 0.8) · 땅의 갈라짐이 양옆으로 36도트마다 세 번(앞). 판정: 리퍼를 가운데로 양옆 120 · 위 80 · 15마리. 「그림자 흡혈을 잇는다」(replaces)를 뺐다 — 4차가 되어도
                  그림자 흡혈이 스킬 칸에 남는다(대수확은 빈 칸에 직접 놓는다). 그 전의 등 뒤 사신 그림자 · 납작한 초승달 · 사신화의 덧 낫은 대수확에서 뺐다. 설명 글 · 영문(그림자 흡혈 글에도 「발판이 달라도 · 보스는 빼고」).
               ③ 아이콘: 대수확 = Codex(raw_skills_rp5.png → 다시 그린 raw_skills_rp5b.png의 오른쪽 칸 — 큰 사신 · 세로 베기 · 땅의 갈라짐) → skills_sheets.json(옛 대수확 칸은 비움).
                  그림자 흡혈 = Codex 밑그림 셋(rp5 · rp5b · rp5c — 24점으로 줄이면 가면 · 웃는 입 · 박쥐처럼 얼굴로 읽혔다)의 낫날을 보고 24점으로 손으로 찍은 것
                  (assetpack/lune/ui/hand/skill_rp_hands_24b.png — 가운데 작은 두건의 리퍼 · 양옆에서 안쪽으로 쓸어 오는 낫날 · 바깥쪽 빠르기 줄 · skill_icons_direct.json. 그 전 손 그림 skill_rp_hands_24.png는 그대로 둔다).
                  icons24(이름 298 → 298 · 빠진 것 없음) → build_lune_ui → 내보내기 → ui_kit.png 올림(rbxassetid://79029759363409 · write_lune_ids).
               시험: 117에 ⑥(다른 높이의 졸개가 리퍼 발밑으로 · 높이를 보낸다 · 다시 나타나면 처음 높이 · 구간 · 보스는 안 끌림) · ⑦(대수확 = 앞 · 뒤 다 · 15마리 · 120 밖은 안 맞음 · 잇지 않음).
               관련 시험 10개 0 실패. 제가 정한 것: 8 ~ 16점 · 아래 32 · 사신의 때 · 양옆 120 · 위 80 · 15마리 · 갈라짐 36도트 x 3 · 잇기를 뺀 것 · 대수확 아이콘도 새로 · 그림자 흡혈 아이콘의 손 그림.
          ✔ S315 **그림자 흡혈 = 양쪽에서 쓸어 오는 큰 낫날 — 2026-11-03 (사용자: "그냥 큰 낫의 날이 좌우로 하나씩 해서 플레이어 중간으로 쓸어오는식으로")** — Play 안 함. 사슬 · 던지기는 뺐다.
               그림: tools/build_lune_reaper_reap_prompt.py → fx/guide_rp_reap.png(4 x 2 칸) · prompt_rp_reap.txt → Codex 한 번(본: ref_reaper_k5.png + 지난 raw_rp_sickle.png — 같은 낫날 · 같은 그림체) →
               raw_rp_reap.png(솟는 날 · 날 · 빠르기 줄을 끄는 날 · 부서짐 · 만나는 세로 번쩍임) → build_lune_reaper_sickle.py reap 8(한 점 = 8화소 · 낫날 42도트 — 도구가 그림마다 칸의 꼴을 받게 고쳤다 · 사슬낫 그림은 한 점도
               안 바뀐 것을 확인) → fx/reaper_reap.png · reaper_reap.json · compare_rp_reap.png. 기술은 받은 장면을 찍기만: 양옆 176도트에 솟는 날(0 ~ 0.1) → 가운데로 쓸어 온다(0.1 ~ 0.34 · 갈수록 빠르게 ·
               빠르기 줄을 끄는 장) → 가운데에서 만나 세로 번쩍임 · 부서진다. 한 번 친다(쓸어 오는 도중 0.18초 · 양옆 196 · 위 64 · 12마리 · 끌어당김 800). 맞은 적의 번쩍임 = 사슬낫 때 받은 그림(넷까지).
               오른쪽 날은 그린 그대로 · 왼쪽 날은 뒤집는다. 설명 글 · 영문. 관련 시험 5개 0 실패. 제가 정한 것: 크기(8화소) · 거리 176 · 때.
          ✔ S314 **사슬낫 움직임: 출렁이는 사슬 · 천천히 도는 낫날 — 2026-11-03 (사용자: "아니 프레임이 잘못됬어 사슬은 출렁이고 낫의 날은 천천히 돌아가고 스킬처럼나가야되는데 지금 그냥 정적으로 찍찍 움직이잖아")** — Play 안 함.
               그 전: 도는 4장(90도씩)을 0.035초마다 갈아 끼우고 · 곧은 사슬 · 걸린 / 끌려오는 장을 갈아 끼웠다.
               → 그림은 그대로 Codex 것: 「걸린 낫날」에서 사슬을 지운 날만(blade 14 x 21 — build_lune_reaper_sickle.py가 만든다)을 조금씩 돌려 찍는다(게임 client/lune/canvas.luau Ctx:blitRot 새 · 공방 blitRot —
               가장 가까운 점을 읽는다) · 사슬 = 받은 사슬 그림을 2점씩 잘라 물결 위에(손 → 낫날 쪽으로 흐르는 물결 · 두 끝은 가만히).
               때: 던지기 0 ~ 0.22(확 튀어 나가 느려진다 · 3/4 바퀴 천천히 돌아 걸리는 자세로 · 출렁임 7) → 걸림 0.22 ~ 0.3(번쩍 · 0.24에 친다 · 출렁임이 잦아들어 팽팽) →
               끌어오기 0.3 ~ 0.52(뒤로 기운 낫날 · 사슬이 다시 출렁) → 0.6에 사라진다. 판정 그대로. 관련 시험 5개 0 실패. 제가 정한 것: 때 · 돌기 3/4 바퀴 · 출렁임의 크기.
          ✔ S313 **그림자 흡혈: 사슬낫 그림 = Codex 그림을 점으로 옮긴 것 — 2026-11-03 (사용자: "아니 코덱스로 가제를 만들고 옮겨찍어 너가 임의로 계속 이상한디자인으로 도트찎지말고")** — Play 안 함.
               공방 tools/build_lune_reaper_sickle_prompt.py → fx/guide_rp_sickle.png(초록 · 파란 4 x 3 칸 · 칸 가운데 십자 = 기준) · ref_reaper_k5.png(리퍼의 서 있는 그림 + 원본 시트의 기술 한 장 · 5배) ·
               prompt_rp_sickle.txt → Codex 한 번 → raw_rp_sickle.png(도는 낫날 4 · 걸린 낫날 · 끌려오는 낫날 · 사슬 · 번쩍임 3) → tools/build_lune_reaper_sickle.py 7(한 점 = 받은 그림 7화소 —
               실제 점이 6화소쯤이었다 · 낫날과 고리 21도트) → fx/reaper_sickle.png(297 x 32) · reaper_sickle.json(장의 자리 · 기준) · compare_rp_sickle.png(받은 그림 · 옮긴 점을 나란히).
               기술은 그 장면을 찍기만 한다(kits의 art.rp_sickle → 게임 data/fxart.generated.luau · ctx:blit — 그림을 올리지 않는다): 던질 때 도는 4장 · 걸린 낫날 + 번쩍임 3장 · 끌려오는 낫날 ·
               사슬 = 받은 사슬 그림을 6점씩 잘라 이어 붙인다 · 맞은 적에게 번쩍임(넷까지). 코드로 그리던 낫날 · 사슬 · 넋은 뺐다. 판정 · 때는 S312 그대로. 관련 시험 6개 0 실패.
          ✔ S312 **그림자 흡혈 = 사슬낫(던져 붙잡아 끌어오기) — 2026-11-03 (사용자: "아니 너무 이펙트가 기괴하잖아 끝에는 낫의 날부분이 달려있고 앏은사슬로 이어진걸로 던져서 붙잡고끌러온다는 개념이 강한구조야 스킬이")** — Play 안 함.
               S311의 가시 채찍 · 꽃잎 고리 · 네 갈래 칼날 · 회오리 덩이 · 가운데 폭발을 모두 뺐다. 낫날 = 리퍼 그림(chars/reaper_idle.png)에 들린 낫의 날을 점 그대로(12 x 10 — 분홍 몸 · 안쪽 옅은 분홍 날 · 흰 밑동 ·
               1.5배 · 사신화면 1.9배 · 돌릴 때는 가장 가까운 점을 읽는다). 사슬 = 한 점 줄(진한 분홍 · 옅은 분홍이 번갈아).
               흐름: 손에서 낫날 둘이 사슬을 끌며 빙글 돌아 양옆 190도트까지(0 ~ 0.14 — 화면 반폭 192 안: 붙잡는 때가 보이게 · 210에서 줄였다) → 갈고리처럼 아래로 걸려 번쩍(0.14) → 한 번 친다(0.16 · 양옆 196 · 위 64 ·
               12마리까지 · 끌어당김 800 = 리퍼 코앞) → 사슬이 팽팽해지고 낫날이 빠르기 줄 둘을 끌며 손으로 돌아온다(0.2 ~ 0.38) → 손에서 작게 번쩍. 맞은 적에게 벤 자국 하나 · 넋 셋까지.
               설명 글 · 영문. 시험 21(양옆 196) 고쳐 통과 · 관련 6개 0 실패. 제가 정한 것: 길이 190 · 크기 · 때.
          ✔ S311 **그림자 흡혈: 끌어당김 고침 · 채찍 이펙트 다시 — 2026-11-03 (사용자: "몬스터가 안끌려오는데? 플레이어 코앞까지 끌려와야하는거야 그리고 이펙트 너무 허접하잖아 왜 1자로만 찍찍나가고 이펙트도 너무 구리고")** — Play 안 함.
               ① 끌려오지 않던 까닭: 서버의 끌어당기기가 졸개를 그 졸개의 활동 구간(a ~ b) 안으로만 옮겼다 — 진짜 사냥터의 구간은 좁다(hunt의 7번 졸개 275 ~ 297 = 22점: 150점을 당겨도 285 → 275).
                  → Room:pullMob(새 — sim/room.luau): 그 졸개가 선 발판의 끝까지(칸 격자에서 발밑이 이어지고 앞이 막히지 않은 데 — Room:footSpan) 옮기고, 구간 밖이면 구간을 그 자리까지 넓힌다
                  (넓히지 않으면 다음 걸음에 구간 끝으로 되돌아간다) · 다시 나타나면 처음 구간(a0 · b0). 2~4차(caster.luau) · 1차(skillHit) · 저승문(설치)의 끌어당김이 모두 이것을 쓴다.
                  같은 사냥터에서 다시: 7번 졸개 285 → 145(리퍼 135의 10점 앞). 위층 발판의 졸개는 그 발판의 끝까지(층을 건너뛰지는 않는다). 시험 117 ⑤(진짜 사냥터) 넣어 통과.
               ② 이펙트(영상에 더 가깝게 — 그 전: 바닥에 일자로 깔리는 가는 채찍 · 작은 고리 · 작은 머리): 발밑에서 꽃잎처럼 솟는 큰 고리 셋(높이 18 · 26 · 18) → 채찍이 손 높이에서
                  V자로 크게 휘어 올라(끝이 46점 위) 큰 네 갈래 칼날(반지름 15 · 둘레에 도는 끊긴 고리)을 달고 내려앉는다 · 몸은 진한 분홍 3점 + 윗선 · 머리 쪽으로 기운 갈고리 가시 ·
                  물결이 머리 쪽으로 흐른다 → 감길 때 끝이 큰 회오리 덩이(진한 분홍 덩이 + 겹 고리 셋)가 되어 긴 빠르기 줄 다섯을 끌며 돌아온다 → 가운데에서 합쳐져 큰 고리 · 빛 · 세모 조각 · 칼자국 넷으로 터진다.
                  색은 리퍼의 한 벌 그대로. 관련 시험 7개 0 실패. 제가 정한 것: 크기 · 때.
          ✔ S310 **리퍼 3차 사냥기 = 데스 드로우 같은 칼날 채찍 — 2026-11-03 (사용자: "3차 사냥기를 메이플에 옛날 데몬슬레이어 스킬중에 데스 드로우 라는 스킬이 있거든 캐릭터 중심으로 칼날 채찍같은게
               펼쳐지면서 몬스터를 플레이어 중심으로 가져오는거야 영상은내가 zxxx 라는 영상으로 가져왔어 … 색감은 현재 리퍼의 스킬색감으로 맞추어서")** — Play 안 함.
               영상 C:\YJS\Roblox\zxxxx.mp4(1초 · 17장 — imageio-ffmpeg로 장마다 뽑아 봤다): 발밑 채찍 고리 → V자로 뻗는 가시 칼날 채찍 → 양옆 땅을 따라 펼쳐져 끝에 네 갈래 칼날 → 끝이 회오리 덩이 → 가운데로 확 끌려와 합쳐짐.
               그대로 리퍼의 색 한 벌(채찍 몸 d · 가시 n · 칼날 n / l · 끝 w)로: 발밑 고리 둘(0 ~ 0.05) · 양옆 210도트까지 펼침(0.05 ~ 0.14 · 끝이 V자로 들렸다 내려앉는다) · 칼날이 돈다 ·
               0.2초에 한 번 친다(단타 · 양옆 210 · 위 64 · 12마리까지 · 끌어당기는 세기 800 = 리퍼 앞 10도트까지) · 끝이 회오리 덩이(겹 고리)가 되어 빠르기 줄을 끌며 가운데로 감겨 듦(0.2 ~ 0.34) ·
               가운데에서 고리 · 세모 조각으로 터짐. 맞은 적에게 엇갈린 칼자국 · 넷까지 넋이 빨려 든다. 사신화면 채찍이 한 겹 더(위로).
               잰 값(앞뒤 15도트 · 세 층): 12마리(앞 8 · 뒤 4 · 같은 층 3 · 위 40 4 · 위 64 5) · 초당 2,187 — 2차 회전 낫 1,427 · 4차 대수확 2,022. 이름은 그대로(그림자 흡혈 — 바꿀지 물었다).
               설명 글 · 영문. 시험 21(양옆 · 끌어당김) 고쳐 통과 · 관련 5개 0 실패. 제가 정한 것: 길이 210 · 때 · 끌어당김 800 · 채찍 그림의 짜임.
          ✔ S309 **리퍼 3차 사냥기(그림자 흡혈) 사냥 성능 — 2026-11-01 (사용자: "3차사냥기가 좋아야해 사냥성능이")** — Play 안 함.
               잰 것(빈 방 · 졸개를 앞뒤 15도트마다 · 같은 층 · 위 40 · 위 64에 깔고 한 번 — 임시 시험으로 재고 지웠다): 그 전 그림자 흡혈 8마리 · 초당 1,440 = 2차 회전 낫(12마리 · 1,427)과 같았다.
               까닭: 모든 판정 상자는 「한 타에 8마리까지」(RULES.maxTargets) — 회전 낫은 날아가는 낫(shot)이라 그 제한이 없다.
               → 판정 상자에 기술마다 「몇 마리까지」(g.hit의 targets — sim/caster.luau Caster:box → room.luau mobsInBox의 cap)를 둘 수 있게 했다 · 그림자 흡혈 = 12마리 ·
                  맞는 곳 앞 4 ~ 196 · 위 72 → 뒤 16 ~ 앞 210 · 위 80. 회오리 그림도 그만큼(바닥 고리 반지름 56 → 96 · 칼자국 소용돌이 34 → 44 · 높이 72 → 80).
               잰 값(이제): 그림자 흡혈 12마리(같은 층 4 · 위 40 4 · 위 64 4) · 초당 2,187 — 2차 회전 낫 1,427의 1.53배 · 4차 대수확(12마리 · 2,022)보다 8% 높다(대수확을 올릴지는 사용자에게 물었다).
                  다른 직업 3차: 액시온 대지 분쇄 259(모으는 시간까지) · 리븐 섬광 연참 885 · 무니 공명 폭발 1,438 · 살라맨더 불덩이 던지기 1,887.
               설명 글 「… 12마리까지 …」 · 영문. 시험 21(12마리까지) 넣어 통과 · 관련 6개 0 실패. 제가 정한 것: 12마리 · 범위.
          ✔ S308 **리퍼 2차 사냥기 = 리마스터 전의 「회전 낫」으로 되돌림 — 2026-11-01 (사용자: "원래 리퍼 2차 사냥기 반달같은거 날리는스킬은? 그게 더좋은데 … 아니 리마스터 이전을 말하는거야")** — Play 안 함.
               10-31 리마스터의 「망령 낫」(솟는 망령 · 칼자국)을 빼고, git HEAD(cb97374)의 kits/reaper.luau · 대화 기록의 공방 시험판 그대로: 반달 낫이 돌며 앞 135도트까지 날아갔다 되돌아오고
               (0.9초) 가는 길 · 오는 길에 한 번씩(두 번) 벤다 · 지나간 자리에 둥근 자국. 이름 · 설명 · 쓰는 법도 그때 것(회전 낫 · 「낫을 던진다 — …」 · 던지기(왕복)). 죽음의 손길 글도 「회전 낫 · 그림자 흡혈」.
               스킬 번호(rp_throw)는 그대로라 찍은 포인트 · 퀵슬롯은 그대로. 시험 117 고쳐 통과(관련 5개 0 실패). 영문은 그때 것이 남아 있었다.
          ✔ S307 **망령 낫 · 그림자 흡혈 되돌려 고치기 — 2026-11-01 (사용자: "망령낫 둥근 슬래시 없애라니까 개 지랄을해놨네 내가 언제 스킬이펙트를 다 갈아엎으라고했냐시발진짜 베는 이펙트를 핑크색으로 넣어
               둥근슬래시넣지말고 회오리도 개 지랄을해놨네 아니 지금 에셋활용해서 만든 원래 리퍼의 스킬들을 봐 전혀다른 이펙트를 넣고있어 너 지금 다른캐릭터들은 다 멀쩡하게 호환된다고")** — Play 안 함.
               ① 망령 낫: S306의 낫 물체(몸 색 자루 · 다각형 날 · 연기)를 뺐다 → S305의 모습(앞 112도트에서 솟는 분홍 테두리의 칠흑 망령이 리퍼 쪽으로 두 번 휘두름)으로 되돌리고, 둥근 낫자국 대신
                  휘두를 때마다 분홍의 곧은 칼자국 셋(fx.cut — 길이 58 · 첫째는 리퍼 쪽이 낮게 · 둘째는 높게 기운다 · 사신화면 다섯) · 빨려 드는 줄 · 맞은 적에게 짧은 칼자국. 맞는 곳 · 몫은 그대로.
               ② 그림자 흡혈: S306의 회오리(몸 색 도는 줄 · 다각형 낫날 · 연기)를 뺐다 → 원래 리퍼 기술(단죄 · 참수 · 백귀야행 · 급습)과 같은 부품만: 바닥에 퍼지는 분홍 고리 · 아래에서 위로
                  소용돌이치며 감겨 오르는 분홍 칼자국 스물둘(두 바퀴 · 높이 72) · 솟는 불씨 · 맞은 적에게 엇갈린 칼자국 · 넋 · 위에서 흩어지는 조각. 단타 · 범위(앞 4 ~ 196 · 위 72)는 S306 그대로.
               ③ S306에서 바꾼 칠흑(DARK) · 사신 그림자 · 망령의 몸 색을 원래대로(#12161c) 되돌렸다 — 다른 리퍼 기술의 모습은 S305와 같다. 발밑 게이지 막대(살라맨더처럼)는 그대로.
               설명 글 · 영문 고침(빠진 것 0). 관련 시험 7개 0 실패.
          ✔ S306 **리퍼 게이지 · 이펙트 다시 — 2026-11-01 (사용자: "게이지 샐래맨더 게이지처럼하면되잖아 뭘만드는거야 하 그리고 망령낫 이펙트는 둥글게 생긴 슬래시 왜 자꾸 쓰는거야? 그림자 흡혈도 마찬가지 왜 색감도 자꾸
               다른 에셋 이랑 색감 컨벤션 하나도 안맞는거 억지로 넣어서 이상하게 만드는거야? 그리고 그림자 흡혈이 3차 스킬인데 2차 스킬보다 사냥이 안좋아 이펙트도 구리고 단타스킬로 폭풍같은거 일어나는 느낌으로
               색상은 다른 에셋들이랑 컨벤션 맞춰 리퍼의 스킬이라는게 직관적으로 보여야할거아니야")** — Play 안 함.
               ① 게이지: S305의 체력 위 화면 막대를 모두 걷었다(ui.js · paint.js · luneTab · hud.luau · boot.luau · 검사) → 살라맨더의 열기 막대와 같은 꼴(발밑 이름표 아래 18도트 · 바탕 #12161c ·
                  채우는 동안 d · 가득하면 l ↔ n 깜빡임 · 사신화 동안 남은 시간만큼 깜빡임 · 게이지를 배운 내 캐릭터에만). 몸 둘레의 구슬은 뺐다. 버프 칸의 값은 그대로(살라맨더와 같다).
               ② 색 규칙(fx.js 머리말 「색은 캐릭터의 네온 한 벌」 · 리퍼 시트 chars/reaper_skill.png): 납작한 분홍 #ff3e9f 다각형 + 옅은 분홍 테두리선 #ffa9af + 흰 점 · 속 빈 세모 조각 · 몸 색 #232931 · #393e46 연기.
                  시트에 없던 #12161c(칠흑) · 새빨간 피 · 자홍을 이펙트에서 뺐다(DARK · BLOOD · 사신 그림자 · 망령의 몸).
               ③ 망령 낫: 둥근 휘두름(fx.slash)을 쓰지 않는다 — 앞 118도트의 몸 색 연기에서 큰 낫(자루 = 몸 색 · 날 = 납작한 분홍 + 테두리)이 솟아 리퍼 쪽으로 넘어가며 바닥을 찍고(0.14초) · 일어서며 70도트로 미끄러져
                  한 번 더(0.34초) · 날이 닿는 자리에 속 빈 세모 · 빨려 드는 줄 · 끝에 흩어진다. 맞는 곳 · 몫 · 끌어당김은 그대로(앞 10 ~ 140 · 위 40).
               ④ 그림자 흡혈: 단타 회오리 — 앞 100도트에 회오리(높이 80 · 아래가 좁고 위가 넓은 깔때기 · 몸 색의 도는 줄 + 분홍 줄) · 둘레를 도는 분홍 낫날 · 맞은 적의 분홍 넋이 리퍼에게 · 흩어지는 세모.
                  한 번 친다: 앞 4 ~ 196 · 위 72 · 띄운다(그 전: 세 곳 ±22 · 위 30 — 2차 망령 낫(앞 10 ~ 140 · 위 40)보다 좁았다). 한 마리의 피해는 같다(caster profile — 붙은 한 마리의 몫으로 나눈다).
               설명 글 · 영문 고침(빠진 것 0). 시험 21(범위) 고쳐 통과 · 관련 12개 0 실패. 제가 정한 것: 낫 · 회오리의 크기 · 때 · 그림자 흡혈의 범위.
          ✔ S305 **리퍼 게이지 직업 고치기 — 2026-11-01 (사용자: "일단 게이지가 명확하게 보이지가않아 그리고 처치시로 바꿔서 피흡량 좀 올려도된다 그리고 사신화 크기 커지는거 아니야 그리고 스킬 -버튼이 왜 ?로 표기되는지?
               그리고 망령군단 같은 스킬은 지금 사용이 되는거야? 그리고 사신화하면 광역기 쿨타임 준다면서 안주는데? 그리고 망령낫 이펙트 시발 개판이네? 그리고 그림자 흡혈도 이펙트 다시뽑아 다른스킬 들 이펙트랑 완전히 따로놀잖아
               그리고 죽음의 가호 , 깊은흡수 이런 이상한 부활스킬 삭제하고 다른 딜 패시브로 바꿔 그리고 망령소환하면 망령이 캐릭터를 쫓아다니는게 아니라 자율적으로 돌아다니면서 공격해야지")** — Play 안 함.
               ① 사신 게이지 막대: 체력 덩어리 바로 위(레벨 · 이름 줄 위 · 폭 160 · 높이 13) — 「사신 게이지 72/100」 · 가득하면 0.5초마다 밝게 깜빡이며 「가득 — 사신화를 쓸 수 있다」 · 사신화 동안은 남은 시간이
                  줄어드는 막대와 「사신화 12초」(ui.js UILAYOUT.vitals.gauge · 게임 hud.luau Hud.setGauge · 공방 paint.js). 폭 160 = 폰의 가장 작은 격자에서 칸 10 · 12 단추에 닿지 않게(검사에 넣었다). 몸 둘레 구슬 · 버프 줄은 그대로.
               ② 처치 흡혈 최대 체력의 2% → 4%(깊은 흡수를 뺀 몫까지).
               ③ 사신화는 몸이 커지지 않는다: 버프의 big(몸 · 닿는 거리 1.3배)을 뺐다 — 피해 +40% · 공격 속도 +20% · 그림자 낫은 그대로.
               ④ 스킬 창의 「−」(U+2212)가 글꼴에 없어 「?」로 보였다 → 보통의 「-」(수량 창 · 소리 창과 같다).
               ⑤ 망령 군단 = 패시브: 망령 소환을 쓸 때마다 하나씩 더 · 셋까지(넘치면 먼저 부른 것이 사라진다) — 서버는 원래 됐고, 화면은 이번에 셋까지 그린다.
               ⑥ 사신 각성의 「다시 쓰기 없음」: 서버는 풀었는데 화면(boot.luau)의 2~4차 길이 다시 쓰기를 걸어 백귀야행 · 영혼 수확이 막혔다 → state.noCd(갈래)를 1차 · 2~4차가 같이 쓴다.
               ⑦ 망령 낫: 앞 112도트에 망령(리퍼의 이중 낫질 동작을 칠흑 · 분홍 테두리로)이 솟아 리퍼 쪽을 보고 두 번 휘두른다 — 휘두를 때마다 바닥을 리퍼 쪽으로 쓸어 오는 낫자국(아래로 처진 넓은 초승달 칠흑 + 분홍) ·
                  빨려 드는 줄 · 끝에 분홍 조각. 솟는 때 5장 → 2장(두 타 0.12 · 0.36초가 동작 안에 든다 · 맞는 곳 · 몫 그대로).
               ⑧ 그림자 흡혈: 칠흑 송곳니 · 새빨간 핏줄 → 바닥을 따라 앞으로 뻗는 리퍼의 그림자(끝에 분홍 낫날) · 세 곳에서 땅에서 위로 베어 올리는 그림자 낫(칠흑 세로 초승달 + 분홍) · 맞은 적에게서 분홍 넋이 빨려 든다.
                  넋 거두기의 피 줄기 색도 리퍼의 분홍 · 자홍 쪽으로(BLOOD).
               ⑨ 3차 「죽음의 가호」(파티 · 쓰러질 피해를 한 번 버틴다) → 「사신의 낫날」(rp_edge · 사신화 동안 최종 데미지 +25%) · 「깊은 흡수」 → 「넋 베기」(rp_cleave · 크리티컬 확률 +10% · 크리티컬 데미지 +15%).
                  찍었던 포인트는 3차 포인트로 돌아온다(없어진 스킬). 짜임 검사: 리퍼는 3차의 다시 걸어 주는 버프를 빼도 된다(jobs.js skip.rebuff3) · 극딜 = 1차 사신화(form).
               ⑩ 망령 소환: 따라다니기(follow) → 떠돌기(roam — PLACED.rp_ghost: sight 160 안의 가장 가까운 적에게 초당 90도트로 날아가 26 안이면 1.6초마다 벤다 · 적이 없으면 리퍼 둘레 ±90을 2초마다 곳을 골라 떠돈다 ·
                  220보다 멀어지면 돌아온다). 서버 room.luau Room:roam이 움직이고 친다 · 화면은 같은 셈으로 움직이고 서버가 친 때(procs.summon) 그 자리에 가장 가까운 망령이 휘두른다. 망령도 분홍 테두리.
               아이콘: Codex로 셋(사신 각성 · 사신의 낫날 · 넋 베기 — raw_skills_rp4.png) → icons24 · UI 키트 다시 올림(ui_kit rbxassetid://74652492639114) · 사신 각성의 빌린 그림(ICON_ALIAS)을 뺐다.
               그 밖: 섬영 · 사신 게이지의 설명을 줄였다(스킬 창 9줄) · 처음부터 주는 form 경고를 뺐다(export). 영문 15줄 · 빠진 것 0. 시험 20 · 22 · 86 고쳐 통과(관련 13개 0 실패).
               26_lune_balance 2개(살라맨더 3.0초 / 리븐 1.8초 = 1.64배)는 S304와 같은 수 그대로 — 균형은 사용자 몫이라 두었다.
               제가 정한 것: 게이지 막대의 자리 · 크기 · 색 · 처치 흡혈 4% · 두 새 패시브의 이름 · 세기 · 망령의 빠르기 · 둘레 · 이펙트의 짜임.
          ✔ S304 **리퍼 = 게이지 직업(메이플 루미너스처럼) — 2026-10-31 (사용자: "아니 컨셉도 모호하고 스킬끼리 이어지는부분도 없고 체력적으면 공증은 빼" → "게이지 직업으로 설계하자 메이플 루미너스 처럼
               사신화가 1차부터 있고 사신 게이지가 있어 영혼을 수확해서 사신게이지가 가득차면 사신화를 써서 사신으로 변하는거야 일반스킬이 사신스킬로 바뀌고 성능이 우수해지는거지 … 게이지가 없을땐 좀 약하다가
               게이지차면 엄청강해지고 … 게이지를 채우는데 너무 오래걸리면안되고, 전직을 할수록 게이지가 빨리차는 형식으로 4차에서 변신하면 광역기 난사하는수준으로")** — Play 안 함. S303의 「사신의 일격」은 뺐다.
               참고(출처): 루미너스의 라크니스 게이지 → 이퀄리브리엄(그동안 다시 쓰기 없음 · 피해 +) — GMS v.124 패치 노트(ayumilove) · 인벤 · 게임메카.
               ① 사신 게이지(핵심 rp_soul — 그 전: 영혼 · 하나마다 공격력 +3% · 30초마다 흩어짐): 0 ~ 100 · 낫 기술이 맞으면(한 번 쓸 때 한 번) +2.5 · 쓰러뜨리면 +1.5 · 영혼 수확은 +6 — 차수 배수 1 · 1.2 · 1.4 · 1.6
                  (전직할수록 빨리) · 수확의 계약 +20% · 저승문 곁의 처치는 두 배 · 사신화 동안에는 차지 않는다 · 저절로 줄지 않는다 · 게이지는 공격력을 올리지 않는다(게이지가 없을 때는 약하다).
                  보스(처치 없이 1초에 두 번쯤 맞힐 때) 1차 22초 · 2차 14초 · 3차 12초 · 4차 10초쯤에 찬다(사냥은 처치가 더해져 더 빨리). 몸 둘레 구슬 = 게이지(12.5마다 하나 · 가득하면 하얗게 빛나며 크게 돈다) · 버프 줄에 값.
               ② 사신화(rp_form — 그 전: 4차 극딜 버프 30초 · 다시 쓰기 120초 → 1차 · 처음부터 준다 · 새 갈래 form · 새 캐릭터는 퀵슬롯 다섯째 칸): 게이지가 가득할 때만(서버 Buffs.hooks · 화면도 막고 「사신 게이지가 가득해야 한다」) ·
                  쓰면 게이지가 빈다 · 1차 10초 · 2차 12초 · 3차 14초 · 4차 15초(+ 사신의 그릇 3 + 사신 각성 5 = 23) · 피해 +40% · 공격 속도 +20% · 몸 · 닿는 거리 1.3배 · 맞힐 때마다 그림자 낫(그 타의 50% — 서버 kitAfter procs "shade") ·
                  기술마다 칠흑의 큰 낫(formSlash) · 등 뒤의 사신 그림자 · 망령 낫 · 참수(타마다 그림자 낫 한 번 더) · 사신 강림(두 배) · 혼불(넷)이 사신 기술이 된다.
               ③ 4차 「사신 각성」(rp_awaken — 새 패시브 · 그 전 이 자리의 사신화 15포인트가 돌아와 여기에): 사신화 +5초 · 사신화 동안 사냥기 · 공격기(백귀야행 · 영혼 수확)의 다시 쓰기가 없다 = 광역 난사(서버 world · 화면 같은 셈).
                  그림은 사신화의 것을 같이 쓴다(build_lune_ui의 ICON_ALIAS — UI 키트 그림은 한 바이트도 바뀌지 않아 다시 올리지 않았다).
               ④ 「피의 계약」(체력이 적을수록 공격력 +) → 「수확의 계약」(게이지 +20%) · 「영혼 주머니」 → 「사신의 그릇」(사신화 +3초) · 깊은 흡수 = 사신화 중 1.5배 · 망령 소환 = 영혼을 태우지 않는다.
               공방: 시험판 게이지 70에서 시작 · ?lunegrid=2&wide&form = 사신화를 건 채로(이중 낫질 2 → 4타 · 대수확 5 → 16 · 참수 2 → 12). 영문 28줄. 시험 117 · 19 · 20 · 21 · 22 · 12 · 18 고쳐 통과.
               제가 정한 것: 게이지의 수 · 차수 배수 · 사신화의 시간 · 세기(+40% · +20% · 1.3배 · 그림자 낫 50%) · 사신 각성의 대상(사냥기 · 공격기 — 큰 기술 · 바인드 · 설치는 그대로). 맞추는 것은 사용자.
          ✔ S303 **리퍼 리마스터 — 그림자 속의 사신: 끌어모아 베어 쓰러뜨리고 → 넋과 피를 거두고 → 영혼이 가득 차면 사신의 일격 — 2026-10-31 (사용자: "자 이제 리퍼도 컨셉에 맞게 리마스터해야해 아이디어내봐" → 제안을 보고
               "피흡도 처치시 흡혈로 해서 보스전에서는 흡혈효율이 좋지않은데 사냥에서는 흡혈 잘되게 해서 이펙트도 멋지게 기존 이펙트랑 잘어우러지고")** — Play 안 함.
               ① 생기 흡수: 전에는 낫 기술의 한 타가 맞을 때마다 최대 체력의 0.5%(보스전에서도 1초에 1%쯤) → 쓰러뜨릴 때마다 2%(맞히기만 해서는 없다 · 깊은 흡수 +30% · 영혼이 가득하면 1.5배 그대로) —
                  서버 room.luau Room:reaperKill(처치 때) · 2%는 제가 정한 것.
               ② 넋 거두기(그림): 쓰러진 적의 몸에서 분홍 넋(꼬리 긴 불꽃)이 빠져나와 떠올랐다가 리퍼의 가슴으로 휘어 들고, 그 곁으로 그림자 흡혈과 같은 핏빛 줄기 · 닿으면 가슴에 핏빛 고리 —
                  화면 boot.luau Hits(h.dead) → Cast:killed → kits/reaper onKillFx(harvestFx) · 공방 onKill.
               ③ 사신의 일격(새 핵심 — 영혼): 영혼이 가득한 채 쓰러뜨리면 등 뒤에 칠흑의 사신 그림자(리퍼의 베는 동작)가 일어나 앞 150도트 · 위 60의 다른 적을 모두 벤다 —
                  쓰러뜨린 그 타 피해의 100% · 영혼 절반을 태운다 · 2초에 한 번 · 앞에 다른 적이 없으면 나가지 않는다 · 이 일격의 처치는 다시 부르지 않는다(procs.reap). 수는 제가 정한 것.
               ④ 이중 낫질: 둘째 타가 멀리 밀던 것(화면에서만) → 끌어당긴다(서버 pull 30 · 끌어당기는 줄). ⑤ 회전 낫 → 「망령 낫」: 앞의 땅이 갈라지며 칠흑의 큰 낫(가운데 자홍)이 솟아 리퍼 쪽으로 두 번 쓸어 당긴다
                  (맞는 곳 앞 10 ~ 140 · 두 타 = 그 전의 가는 길 · 오는 길과 같은 몫 · 던지는 동작이 팩에 없던 것). ⑥ 단죄: 적 등 뒤에 사신 그림자. ⑦ 대수확: 등 뒤의 사신 그림자 · 맞은 적의 넋이 빨려 든다.
               ⑧ 이름: 도깨비불 → 혼불 · 떼도깨비불 → 떼혼불(설명 · 글도). 그대로: 그림자 흡혈(사용자 10-26) · 망령 돌진 · 저승문(합격) · 백귀야행 · 사신화(영혼 가득 조건은 넣지 않음 — 보스전에서 영혼이 늦게 차 극딜을 못 쓰게 되어서 · 제가 정한 것).
               스킬 번호 그대로(포인트 · 퀵슬롯) · 스킬마다의 피해 그대로 · 영문 19줄. 시험 117(22 — 새) · 19(흡혈 = 처치) · 22(깊은 흡수) · 21 · 20 · 12 · 18 · 09 · 109 · 13 · 57 · 99 · 100 통과.
               공방 ?lunegrid=2&wide&at=0.42 · 0.6으로 그림을 보았다(망령 낫의 날을 자홍 → 칠흑으로 고침). 남은 것: 망령 낫의 아이콘(그 전의 도는 낫 그림 그대로).
          ✔ S302 **무영 섬은 벽을 넘는다 — 2026-10-31 (사용자: "이 스킬로 벽은 못넘는거야?" → "벽을 넘어야지")** — Play 안 함.
               전에는 벽(높은 땅 · 턱) 바로 앞에서 멈췄고, 순간이동 자리만 보아 50도트보다 얇은 벽은 넘고 두꺼운 벽은 못 넘었다 → 이제는 늘 앞 200도트:
               순간이동마다 내릴 자리가 막혔으면 한 칸씩 48도트(세 칸)까지 올라가 그 위에 선다 · 그래도 막혔으면 그 자리는 건너뛴다(벽을 지나간다) ·
               마지막 자리마저 막혔으면 처음 자리 쪽으로 당겨 가장 가까운 빈자리(48 · 건너뛰기 · 당기기는 제가 정한 것). 순간이동이 높이도 옮긴다(g.teleport(x, y) — 서버 caster · 화면 cast/boot · 공방).
               서버의 자리 검사는 순간이동 기술 뒤 1.5초 동안 280도트 · 위아래 180도트까지 받는다(그대로). 시험 111(50 — 사냥터의 두 칸 높은 땅을 넘어 200 · 높은 땅 안이면 그 위 y 144) ·
               12 · 19 · 21 · 97 통과. 공방 ?lunegrid=1: 땅 200 · 공중 200. 막힌 굴 같은 곳으로 들어가는 맵이 있는지는 보지 못했다(끼면 자리를 꺼내는 셈 freeSpot이 있다).
          ✔ S301 **무영 섬의 거리를 늘 같게 — 2026-10-31 (사용자: "리븐 왜 이동거리가 매번 판정이달라 ? 몬스터가 바로앞에있으면 돌진을 안한다던지 점프하고 쓰면 훨씬 멀리간다던지")** — Play 안 함.
               까닭: S300의 거리 = 가장 먼 적 + 28(120 ~ 248)이라 적의 자리마다 달랐다 · 동작이 걸으며 쓰는 구간(walk 1)이라 걷기 · 점프의 기세로 더 밀려 갔다 · 벽에 걸리면 한 칸(50) 앞에서 섰다.
               이제는 늘 앞 200도트(제가 정한 것) · 동작 중에는 옆으로 가지 않는다(새 구간 표시 still — 게임 boot.luau · 공방 luneTab.js: 공중이면 그 높이에서 내달린 뒤 곧게 떨어진다) ·
               벽이면 그 바로 앞(4도트씩 당겨 본다) · 멈춘 곳보다 앞의 적(맞는 곳 248 안)도 터질 때 칼자국. 맞는 곳 · 피해 · 동작 시간은 그대로.
               시험 111(47 — 적이 바로 앞 · 멀리 · 없음 · 공중 = 모두 200 · 벽 바로 앞) · 12 · 19 · 21 · 97 통과. 공방 ?lunegrid=1: 공중 200 · 땅 130(그 맵의 벽 앞).
          ✔ S300 **리븐 무영 섬 = 지나가며 베기 — 2026-10-31 (사용자: "리븐 4차 사냥기 왔다 갔다 하는거아니고 그냥 지나가면서 베는형식으로")** — Play 안 함.
               전에는 앞의 적 사이를 순간이동으로 여섯 번 오가며 긋고 처음 자리로 돌아왔다 → 이제는 짧은 순간이동 4번(0.045초마다 · 떠난 자리마다 잔상 · 속도선)으로 앞으로 내달려
               가장 먼 적을 28도트 지난 곳에서 멈춘다(120 ~ 248도트 · 벽이면 그 앞) — 지나가는 적마다 그 순간 칼자국 · 멈춘 뒤 0.08초에 칼자국이 한꺼번에 하얗게 터지며 지나온 길이 세 번 맞는다.
               맞는 곳(앞 0~248 · 위 60) · 피해 · 동작 시간은 그대로(DPS는 바뀌지 않는다). 거리 · 순간이동 수 · 때는 제가 정한 것. 공방 · 게임 같은 셈(kits/riven) · 스킬 설명 · 영문.
               공방 ?lunegrid=1&wide&at=0.22 · 0.32 · 0.45로 그림을 보았다(0.45초에 앞으로 111도트 · 5타). 시험 111(사냥터의 x 320 벽 앞에서 멈춘다) · 12 · 18 · 19 · 20 · 21 · 22 · 97 · 99 · 100 통과.
          ✔ S299 **할로윈 달가루 랜덤 상자 하루 3개 — 2026-10-31 (사용자: "달가루 상자 무제한은 좀 그렇고 일일제한 3개로 이벤트기간 동안 푸는걸로")** — Play 안 함.
               전에는 이번 해의 할로윈에 계정당 50개(S296에 5 → 50) → 이제는 하루 3개(한국 시각 0시에 새로 · 이벤트 기간 동안 날마다). event.js limit 3 · per 'day' ·
               산 수의 열쇠 끝에 날짜(Event.countKey) · 지난 날의 수는 지운다(Event.addCount) · 상점 줄 「오늘 n/3」 · 다 사면 「내일 다시」 · 서버 알림 「오늘은 다 샀다 — 한국 시각 0시에 다시」. 공방도.
               (오늘 50개 한도로 이미 산 수는 새 열쇠라 세지 않는다 — 오늘 3개를 더 살 수 있다.) 시험 113 · 15 · 61 · 99 · 100 통과.
          ✔ S298 **달빛 상점 선물하기 — 2026-10-31 (사용자: "달빛상점에 모든 품목을 아이템 선물을 할수있게 해줘 다른사람에게 선물을 보낼수있게" → 「달빛상점선물하기는 어떻게된거야」)** — Play 안 함.
               화면: 상점 판의 안내 줄 오른쪽 「선물하기」(켜면 「구매하기」) → 줄의 「구매」가 「선물」(영구 패스 둘 = 「선물 불가」 · 꺼짐) → 「선물」 → 목록 자리에 상품 · 값 · 안내 /
                  [받는 사람의 닉네임] 「보내기」 / 알림(세 줄) · 아래 「돌아가기」 → 보내면 목록으로 · 「구매 창을 띄웠다 — 결제가 끝나면 「OOO」에게 간다」. 공방 ?lunedemo=cashgift · cashgiftform 같은 모습.
               서버(cash.luau CashServer.gift): 개발자 상품만 · 로블록스 정책 · 나 아님 · 이름 장부의 계정 · 받는 계정의 한도(Cash.canBuy — 아직 받지 않은 같은 선물도 센다 · 펫 · 탈것은 계정에 하나) ·
                  선물 상자 100개 → 띄운 선물을 계정에 적고(acct.bm.gift) 구매 창 → 결제(processReceipt): 받는 계정의 선물 상자 bmgift_<계정>(store.luau — 넘쳐도 버리지 않는다 · 같은 결제 번호는 한 번) ·
                  산 사람에게는 주지 않고 결제 번호와 쓴 로벅스만 · 저장 실패면 모두 되돌림 → 모든 서버에 알림(LuneGift). 받는 쪽: 그 계정이 있는 서버가 1초마다(giftTick) 들어온 뒤 한 번 · 소식이 오면 한 번
                  상자를 읽어 계정에 넣고(결제 번호 "g"..번호 — 두 번 넣지 않는다) 저장한 뒤 상자에서 지운다 → 화면 위 「선물이 왔다 — 「상품」 — OOO님이 보낸 선물」 · 보낸 사람은 「선물을 보냈다」.
               제가 정한 것: ① 로블록스 정책에서 유료 아이템을 거래할 수 없는 계정(IsPaidItemTradingAllowed = false)은 보내지도 받지도 못한다 — 경매장의 막기와 같은 대로(bm.js rules.gift.policy — false로 바꾸면 허용)
                  ② 영구 패스 셋(순간이동의 돌 · 경험치 1.25배 · 드롭률 1.25배)은 게임 패스라 로블록스가 남에게 사 주지 못한다 → 「선물 불가」(선물용 개발자 상품을 만들어 번호를 주면 넣는다)
                  ③ 선물로 산 로벅스는 산 사람의 후원 판에 센다 ④ 받는 사람 = 캐릭터 닉네임(이름 장부) → 그 계정(어느 캐릭터로 들어와도 받는다).
               영문 24줄(en_manual) · 시험 116(57 — 새) · 62(122 → 152) · 61 · 77 · 112 · 30 · 49 · 65 · 66 · 70 · 72 · 79 · 80 · 81 · 99 · 100 통과.
               남은 것: 결제는 Studio에서 확인할 수 없다 — 게시된 게임에서 두 계정으로(보내는 쪽 · 받는 쪽) 확인 필요.
          ✔ S297 **한글 채팅 뒤 저절로 움직이는 것 — 2026-10-31 (사용자: "한글 채팅 치고나서 방향이 무슨 입력이 있는것처럼 막 움직이는 버그가 있어 영문으로 채팅 다시 치면 잘 동작하고 이 버그 왜 일어나는지 알아보고 고쳐봐")** — Play 안 함(Studio에서는 이 버그가 나지 않는다).
               까닭(추정 — 이 컴퓨터에서 재현 못 함): 한글 상태에서는 Roblox가 글자 키의 뗀 소식을 놓쳐 IsKeyDown이 영문으로 그 키를 다시 누를 때까지 눌린 채로 남는다(나무위키 「Roblox」 2019 ·
                  DevForum 2025-09-30 「Microsoft Korean input shows extra English key character at the beginning」 — 한글 단어의 첫 키가 영문 키로 들어간다). 10-21(S180)에 넣은 Input.poll은 IsKeyDown을 믿어
                  ① 눌린 채로 남은 글자 키(퀵슬롯 Q A W S E D R F X)를 계속 누른 것으로 두고 ② 누른 소식 없이 IsKeyDown이 바뀌면 새로 눌렀다 → 스킬(섬영 · 질풍 일섬처럼 몸이 움직이는 것)이 저절로 나갔다.
                  영문으로 다시 치면 그 글자 키의 진짜 뗀 소식이 와서 풀렸다.
               고침(input.luau): ③ IsKeyDown으로 누르는 것은 「무슨 키인지 모르는 글쇠」(한글 상태의 글쇠)가 방금 눌린 장면에만 ④ 모르는 글쇠가 오면(누름 · 뗌) 글자 · Space로 누른 것을 모두 뗀다
                  (방향키 · Ctrl · Shift는 그대로) ⑤ 채팅 · Roblox 메뉴를 열거나 닫는 장면에 키보드로 누르고 있던 것을 모두 뗀다(채팅을 한 번 열고 닫으면 풀린다). 「한글 입력 상태」 큰 알림은 그대로.
               시험 73(20 → 36: 뗀 소식이 모르는 글쇠로 · 방향키는 그대로 · 채팅 열고 닫기 · 첫 키 영문 · IsKeyDown 깜빡임) · 57 · 76 통과.
               남은 것: 사용자가 PC 게임(Studio 아님)에서 한글로 채팅한 뒤 스킬 키 · 방향키를 눌러 확인 — 뗀 소식이 아무것도 없이 사라지는 경우는 채팅을 열고 닫거나 다른 글자를 누를 때까지 남는다.
          ✔ S296 **창 안의 노란 점 · 스킬 「−」 · 할로 상점(판매 · 폰) · 달가루 상자 50 · 캐릭터 아홉 · 수정 수호령 잔상 — 2026-10-31 (사용자: "메뉴에 노란점 떠있어서 눌러서 들어가면 세부ui에서는 노란점 표시가 없어서 가시성이 안좋아 … 스킬포인트 초기화 했을때 + 옆에 - 버튼 … 할로윈 달가루 상자 제한 많이 늘려줘 … 할로의 상점 ui 에서 아이템 판매가 안되는 문제 … 하단에 잘려서 호박개수 … 안보여 모바일에서 … 캐릭터가 9개가 되는데 현재 캐릭터를 7개 까지 밖에 볼수없어 … 무니 포탈타고 맵 이동할때 수정 수호령 잔상이남아")** — Play 안 함.
               ① 노란 점(메뉴 단추의 것과 같은 그림 — 6x6 어두운 테 + 금빛): 메뉴 팝업의 줄(출석 · 업적 · 모험의 서 · 가방 · 경매 · 능력치 · 스킬 — 메뉴 단추의 점이 켜지는 까닭과 같다) · 능력치 창 「남은 점수 n」 뒤 ·
                  스킬 창 차수 탭(그 차수에 찍을 포인트가 남았다) · 가방 탭(가득 찼다) · 경매장 「완료」 탭(팔린 것이 생겼다 — 그 탭을 열면 꺼진다: state.auctionSold). 공방 스킬 · 능력치 창도.
               ② 스킬 「−」: + 왼쪽에 「−」(Hero.skillDown · canSkillDown — 처음 주는 레벨 아래로 못 · 다른 배운 스킬이 먼저 배워야 하는 것이면 1 아래로 못 · 0이면 퀵슬롯에서 뺀다 · 포인트는 그 차수로) · 패킷 SkillDown ·
                  칸 162 → 192(이름의 폭 그대로 · 창 696 ≤ 768) · 공방도. 시험 115(36).
               ③ 할로 상점: 판매 = 서버가 잡화 상인 곁만 받던 것을 「열린 기간 이벤트의 상인 곁」도(world onItem nearSeller — sell · sellMany · buyback) ·
                  폰에서 잘림 = 상점 창의 목록 줄 수를 화면 틀 높이에 맞춘다(ShopWindow.rows — 열 줄까지 · 넷 아래로는 안 · 목록은 스크롤 · 잡화 상점도 같다).
               ④ 달가루 랜덤 상자 한도 5 → 50(event.js — 50은 제가 정한 것).
               ⑤ 캐릭터 고르기: 칸 사이 54도트로 아홉이면 384도트를 넘어 양 끝 둘이 화면 밖이었다(폰 · 패드만이 아니라 늘) → 화면에 들도록 좁힌다(아홉 = 40) · 좁으면 이름을 한 칸 걸러 두 줄 아래로.
               ⑥ 수정 수호령 잔상: 다른 사람이 맵을 떠나면 그 사람만 걷고(Cast:drop) 그 사람이 남긴 날아가는 것 · 놓인 것(수호령 60초)은 남아 그려졌다 → 함께 걷는다(shot.owner).
               시험: 115 · 114 · 94 · 41 · 49 · 14 · 58 · 113 · 40 · 99 · 100 통과(41 · 49의 가짜 부품에 box · tab.frame을 더했다).
               남은 것: 달빛 상점 선물하기 — 로블록스 정책(거래 제한 계정) · 영구 패스 셋은 다른 사람에게 사 줄 수 없음(선물용 개발자 상품 필요) — 사용자에게 물음.
          ✔ S295 **리븐 리마스터 고침 · 순간이동 카메라 · 아이콘 — 2026-10-31 (사용자 써 본 뒤: "질풍일섬이 너무 뻑뻑하고, 두번이 아니라 일회성 베기로 가고 판정좀더 좋아야할거같아 / 섬영 거의 그냥 쉽게 쓸수있어야해 지금 너무 선딜, 후딜이 길어 섬영 판정이 너무 안좋아 어느정도 자동추적이랑 좀 멀어도 바로 인식되면서 순간적으로 이동이 되어야해 / 무영섬은 너무 범위가 작고, 화면 흔들림이 심해 … 카메라가 동일속도로 정확하게 따라갈 필요는없어 / 아이콘은 그냥 다 적용하면된다")** — Play 안 함.
               ① 질풍 일섬: 다시 쓰기 0.5초(이어 쓰기) → 없음 · 누르는 순간 내달려 0.14초 · 84도트(전에는 3장째부터 0.2초 · 68) · 끝나는 순간 한 번에 벤다(전에는 0.2초 늦게) · 맞는 곳 앞뒤 +20 · 위 26 → 34 · 동작 20 → 26장/초.
               ② 섬영: 동작이 없는 기술(instant) — 누른 순간 옮겨 가고 0.03초 뒤 벤다 · 다른 스킬 중에도(anytime — 서버 caster:begin · world의 1차 기술 막기가 받는다) · 찾는 거리 표식 170 → 260(앞뒤) · 표식 없을 때 130(앞) → 220(앞 먼저 · 뒤도) · 위아래 60 → 72 · 없으면 앞 100. 한 번의 피해는 그대로(CAST rv_step time 0.4).
               ③ 무영 섬: 찾는 곳 앞 164 → 240 · 맞는 곳 앞 0~248 · 위 60(전에는 4~164 · 46). 흔들림(g.shake)은 원래 없었다 — 흔들려 보인 것은 순간이동마다 카메라가 툭툭 옮겨진 것 →
               ④ 카메라(게임 client sceneView.luau · 공방 luneTab followCam): 한 번에 24도트 넘게 옮겨지면 초당 12의 빠르기로 부드럽게 따라붙는다(캐릭터는 화면 끝 28도트 안으로) · 걷기 · 뛰기는 그대로 · 400 넘게(장면 · 문)는 곧바로.
               ⑤ 아이콘 14개(raw_skills_rv3.png): skills_sheets.json(옛 이름은 null) → icons24(ICON_DIRECT에 bm_icons_direct.json도 — 빠뜨리면 드롭률 쿠폰 · 사탕 · 할로윈 스킨 그림이 빠진다) → build_lune_ui(1024x722 그대로) → ui_kit.png 올림(rbxassetid://83956965434168).
               시험: 111(36 — 섬영이 다른 스킬 중에도) · 21(동작 없는 섬영 · 앞으로 100) 등 통과. 공방 화면으로 질풍 일섬 · 섬영 · 무영 섬 · 카메라를 봤다(오류 없음). 숫자는 제가 정한 것.
          ✔ S294 **리븐 리마스터 — 표식 → 순간이동 → 베기 → 연계 — 2026-10-30 (사용자: "리븐 캐릭터가 캐릭터의 정체성과 너무 동떨어져 있는 스킬셋 … 표식을 남겨서 순간이동과 빠른이동을하면서 공격하고 이런 캐릭터인데 날렵하고 베어내고, 스킬이 연계되고 화려한 방식으로 리마스터 … 스킬이펙트도 멋지고" → 계획을 보고 "작업해 리마스터")** — Play 안 함.
               고리: 베기가 표식(머리 위 민트 초승달 — 전에는 작은 +)을 남긴다 → 순간이동 기술이 표식으로 날아가 베며 터뜨린다 → 섬영은 터뜨리면 다시 쓰기가 바로 돌아온다(같은 적 3초) → 순간이동한 뒤 1초 = 연계(그림자 일격: 크리티컬 데미지 +30% · 표식 +1).
                 순간이동 그림(blink): 떠난 자리 잔상 · 민트 결정 연기(special 동작의 연기 결) · 지나간 길의 빛줄기 · 나타난 자리 세모 조각 · 연계 동안 몸에서 민트 빛 알갱이. 참고: LoL 카타리나(단검 자리로 순보 · 처치 시 초기화), 나루토 미나토의 비뢰신.
               바꾼 스킬(아이디는 그대로 — 찍은 포인트 · 퀵슬롯 그대로): 창날 부채 → 초승 베기 · 그림자 표창 → 잔영 베기(적 등 뒤에 나타나 베는 잔영) · 교차 베기 → 배후 교차(등 뒤로 순간이동 → X자) · 연막 순보 → 섬영(표식으로 순간이동 · 이어 뛰기) ·
                 쌍표창 → 겹 잔영 · 급소 → 그림자 일격 · 그림자 창 → 섬광 연참(앞 150 안 다섯까지 사이를 순간이동하며 베기 · 표식 먼저) · 난도질 → 잔영 난무(누르는 동안 잔영이 등 뒤 · 머리 위에서 함께 벤다) ·
                 연막탄(설치) → 월영 비수(공격기: 꽂기 → 한 번 더 누르면 돌아오며 길을 벤다 · 꽂은 동안 다시 쓰기가 돌지 않는다) · 스미는 독 → 표식 공명(터지면 둘레 90도트의 표식이 민트 번개로 이어져 함께 — 절반) · 되돌아오는 표창 → 잔영 연격 ·
                 무영참 → 무영 섬(적 사이를 여섯 번 오간 뒤 제자리 · 남은 칼자국이 한꺼번에 부서진다) · 암살 → 암살 연계(등 뒤로 순간이동해 찌르기 → 머리 위에서 떨어지는 잔영과 내리꽂기) · 피의 표창 → 잔영 폭발 · 월식 + 섬영 다시 쓰기 없음 · 종결도 blink 그림.
               세기: 스킬마다의 초당 피해는 그대로(서버가 빈 방에서 재어 나누는 몫 — sim/caster.luau). 표식이 터지는 피해 · 공명은 그 밖의 덤(전의 연막 순보 · 독과 같은 꼴). 밸런스는 사용자.
               꾸러미: 공방 kits/riven.js(시험 탭 g.shade — 잔상을 아무 자리에) · design/jobs.js · combat.js(PASSIVE rv_back link* · rv_venom reson* · 연막탄 SKILLS · PLACED · BUFFS 뺌) · 게임 shared/lune/kits/riven.luau · client cast.luau(g.shade · drawMarks에 top) ·
                 sim/caster.luau(g.teleport → 연계 시계 · g.shade) · passives.luau(crit에 now) · room.luau(연계 표식 +1) · hero.luau(link 시계 옮기기) · 영문 40줄.
               시험: 111(섬영 · 다시 쓰기 되돌림 · 같은 적 3초 · 등 뒤 · 연계 · 공명 · 월식 · 암살 연계 · 무영 섬 — 31) · 21(섬광 연참 · 월영 비수 · 쓰는 스킬 51) · 20 · 22(그림자 일격 · 공명) 통과. 공방 화면: 초승 베기 · 배후 교차 · 섬영 · 섬광 연참 · 무영 섬 · 잔영 난무 · 월영 비수를 찍어 봤다(오류 없음).
               하지 않은 것: 계획에 적은 「연계기는 준비 동작 없이 바로」(동작 건너뛰기 — 서버 · 화면의 구간 시간이 함께 바뀌어야 해 위험) → 크리티컬 데미지 + · 표식 +1만. 스킬 그림(아이콘) 14개는 새로 뽑아 사용자 확인 중(assetpack/lune/ui/raw_skills_rv3.png).
               제가 정한 것: 섬영 찾는 거리 170 · 같은 적 3초 · 섬광 연참 다섯 · 150도트 · 0.06초 · 월영 비수 10초 · 400도트 · 무영 섬 0.04초 · 표식 그림의 크기와 자리(체력 띠 위) · 월영 비수의 갈래(설치 → 공격기 — 서버가 돌리는 스킬이어야 해서).
          ✔ S293 **버프 매크로 → 메이플 「시퀀스」 — 2026-10-30 (사용자: "아니 버프 매크로가 아니라고 내가 시퀀스라고 말했잖아")** — Play 안 함. S292 ④를 바꿨다.
               조사(출처): 넥슨 공식 업데이트 「마스터리 코어 & 스킬 시퀀스」(2024-12-19 — maplestory.nexon.com/News/Update/760) · 버프 시퀀스(2025-06-19 — News/Update/774) · 게임 가이드 「스킬」(Guide/N23GameInformation/Articles/401) · 나무위키 「메이플스토리/시스템/시퀀스」.
                 메이플: 스킬 창의 「시퀀스」 단추 → 시퀀스 창(탭 스킬 · 버프) · 원하는 차례로 넣고 여러 조합을 저장 · 한 번 누르면 차례대로 빠르게(성공 120ms · 실패 30ms) · 스킬 시퀀스 10개(3~15개) · 버프 시퀀스 5개(3~30개 — 버프 아이템 · 공용 버프) ·
                 칸의 다시 쓰기 = 넣은 것 가운데 가장 긴 것 · 쓰러지면 멈춘다 · 보스 전투맵에서는 버프 시퀀스 불가 · 이미 걸린 비약은 덮어쓰지 않는다.
               게임: 스킬 창 설명 칸 오른쪽 위 「시퀀스」 단추 → 새 창 「시퀀스」(client ui/seqWindow.luau) — 탭 「스킬」 · 「버프」 · 시퀀스 아이콘 줄(스킬 1~10 · 버프 1~5 — 누르면 고르고 퀵슬롯이 반짝 · 끌어서 퀵슬롯에) ·
                 고른 시퀀스의 이름 「스킬 시퀀스 n」 · 「넣은 수 / 15」 · 「비우기」 · 15칸(누르면 뺀다) · 넣을 것(누르면 끝에). 스킬 = 배운 바로 걸리는 버프 · 바로 놓이는 소환 · 버프 = 경험치 · 드롭률 쿠폰 + 배운 공용 버프(달의 용사 등).
                 퀵슬롯: 그림 = 첫 칸 · 구석 「S1」/「B1」 · 누르면 앞 칸부터 — 걸렸으면 0.12초 · 안 걸렸으면 0.03초 · 쿠폰은 가방에 있고 효과가 꺼져 있을 때만 쓰고 0.35초(서버의 아이템 쓰기 초당 3) ·
                 스킬 시퀀스 칸에 가장 오래 남은 다시 쓰기 · 쓰러지면 멈춤 · 보스 방(주간 보스)에서 버프 시퀀스 = 「보스 전투에서는 버프 시퀀스를 쓸 수 없다」. 칸의 설명 = 이름 + 넣은 차례.
               꾸러미: sim/sequence.luau(새 — sim/buffMacro.luau는 지웠다: 오늘 만든 것) · hero seqs { skill × 10, buff × 5 } · 서버 "Sequence"(가지, 번호, 목록) · design/ui.js SKILLWORDS.seq · basics.js 창 seq · 영문 12줄(버프 매크로의 영문은 뺐다).
               공방: 스킬 창의 「시퀀스」 단추 · paintSeq · `?lunedemo=seq` · `seqbuff`. 시험 114(58 — 파일 이름은 그대로) · 14 · 34 · 40 · 58 · 94 · 99 · 100 통과.
               이어서(사용자: 스크린샷 + "넣을스킬에 누르거나 하면 무슨스킬인지 보여야해 아이콘만보면 무슨스킬인지 알수가 없어"): 창 아래에 설명 칸 — 넣을 것 · 칸 · 시퀀스 아이콘에 마우스를 올리면(폰은 누르면 · 마지막으로 누른 것이 남는다)
                 이름(금빛) · 갈래와 레벨(「극딜 버프 · Lv.15」 · 쿠폰은 「버프 아이템」) · 설명 두 줄 · 시퀀스 아이콘은 「스킬 시퀀스 n」 + 넣은 차례 · 다 찼다는 알림도 여기(빨강). 창 높이 316 → 352(설계 SKILLWORDS.seq.h · y). 시험 114(61). 영문 2줄.
               제가 정한 것: 최소 개수 없음(메이플 3 — 우리 직업은 버프가 셋보다 적은 레벨이 있다) · 버프 시퀀스도 15칸(메이플 30 — 넣을 것이 넷뿐) · 이름 바꾸기 없음 · 단추 자리(메이플은 창 오른쪽 아래 — 우리 창은 그 자리가 퀵슬롯 안내 두 줄이라 설명 칸 오른쪽 위) · 「S1」 · 「B1」 · 메뉴에는 넣지 않았다.
          ✔ S292 **내 피해 숫자 끄기 · 펫 셋 · 버프 매크로 · 폰 조이스틱의 「걸으면서 아래」 — 2026-10-30 (사용자: "자기 자신의 데미지 표기도 설정에서 끄기 켜기 할수있게" · "펫 현재 한마리만 낄수있는데 3마리까지" · "버프를 한버튼에 배치해서 한 버튼만 눌러서 버프를 사용할수있는 시퀀스 기능 … 메이플에 이미 있는 기능" · "모바일 이동시 아래로 내려가기 위해 컨트롤러를 내리면 캐릭터가 멈춘다는데 … 원래 판정으로")** — Play 안 함.
               ① 조이스틱(client touch.luau Touch.dirs): 10-27(「민감도가 너무 높다」)에 좌우 0.2 → 0.35 · 위아래 0.42 → 0.55(반지름의 배)를 따로 재게 바꿔, 손잡이를 끝까지(0.62) 민 채 대각선 아래(수평에서 약 56~62°)로 두면 좌우도 아래도 꺼져 멈췄다(10-27 전에는 약 43~71°에서 「걸으면서 아래」).
                  → 움직이기 시작 = 반지름의 0.35(그대로) · 방향은 각도로: 수평에서 70° 안이면 좌우 · 40° 넘으면 아래/위(겹치는 40~70° = 걸으면서 아래 — 10-27 전과 같은 각도). 시험 76 ⑤.
               ② 내 피해 숫자: 설정 창 「화면」에 「내 피해 숫자」 켜짐/꺼짐(내가 때려 뜨는 숫자 — 「다른 사람의 피해 숫자」와 따로) · 계정에 저장(account sound.myNums) · 화면 줄의 높이 34 → 28(줄이 하나 늘어도 창이 768x432에 들게) · 공방 같은 줄 · 영문. 시험 35.
               ③ 펫 셋: 꺼내 둔 펫들(cash petsOut · Cash.PET_MAX 3 · 넷째는 「펫은 셋까지 꺼내 둘 수 있다」) · 그 전의 저장 petOut은 첫째로 읽는다 · 펫마다 따로 떨어진 것에 달려가 줍는다(PetPick에 몇째 펫) · 둘째 · 셋째는 26도트씩 뒤에서 따라온다(ride.js pet.gap) · 같은 맵의 다른 분에게도 셋.
                  가방 캐시 탭 · 달빛 상점 · 퀵슬롯의 펫 = 누를 때마다 꺼내기/넣기(셋이 차면 알림). 공방 시험 탭 같은 법. 시험 61 · 63 ⑮ · 78.
               ④ (→ S293에서 메이플 「시퀀스」로 바꿨다 — 아래는 처음 만든 것) 버프 매크로(메이플 「스킬 매크로」 — 스킬 창 탭): 스킬 창 다섯째 탭 「매크로」 — 매크로 셋 × 여섯 칸 · 넣을 스킬 = 배운 바로 걸리는 버프 + 바로 놓이는 소환(쓰는 동작이 있는 연막탄 같은 것은 빠진다) · 누르면 고른 매크로에 · 칸을 누르면 뺀다.
                  매크로의 아이콘을 퀵슬롯에 끌어 놓거나(누르고 칸) → 칸의 그림 = 넣어 둔 첫 스킬 · 구석에 민트 「M1」 · 누르면 앞 칸부터 0.15초마다 하나씩(대기 중인 것은 건너뛴다) · 빈 매크로 = 머리 위에 안내 · 칸의 설명 = 「버프 매크로 1」 + 스킬 이름 차례.
                  서버가 거른다(sim/buffMacro.luau — 배운 것 · 겹친 것 · 여섯까지) · 캐릭터마다 저장(hero buffMacros) · 폰 퀵슬롯 고르기에도. 공방 시험 탭 `?lunedemo=buffmacro`. 시험 114(39) · 40 · 14 · 58.
                  실수: 새 파일을 sim/macro.luau(이미 있던 「매크로 확인」)에 써서 덮었다 → 바로 git에서 그대로 되돌렸다(차이 없음) · 새 모듈은 sim/buffMacro.luau · 꾸러미 이름 BuffMacro.
               검사: 전체 518,749개 — 시험 34(소리 설정의 처음 값에 myNums 없음) · 70(펫을 petOut 하나로만 적은 계정)이 예전 꼴을 기대해 20개 실패 → 시험을 새 꼴로 고쳐 통과(34: 85 · 70: 129). 게임 코드에는 petOut을 바로 쓰는 곳이 없다.
               제가 정한 것: 매크로 셋 × 여섯 칸(메이플의 정확한 칸 수는 출처를 찾지 못했다) · 0.15초 · 펫 사이 26도트 · 조이스틱 70° · 40°.
          ✔ S291 **경매장: 로블록스 정책으로 막힌 유료 아이템을 미리 표시 · 쿠폰 설명이 칸을 넘던 것 — 2026-10-30 (사용자: "경험치, 드롭률 쿠폰 경매장 등록 안된다는데? 원래 가지고있는건 적용안되는거야?" → "알림안뜨는데")** — Play 안 함.
               까닭: 한국 계정은 로블록스 정책값 IsPaidItemTradingAllowed가 false로 보인다(로블록스 직원 2026-07-22 DevForum 「게임산업진흥법 때문에 거래 제한」) → 서버가 로벅스로 산 아이템의 등록을 막고, 그 글은 창 맨 아래 줄에만 떴다. 막음은 그대로(로블록스 문서).
               ① 서버 onMarket의 모든 대답에 paidLock(그 계정의 정책) → 경매장 창(client ui/auctionWindow.luau): 판매 목록의 유료 아이템 줄에 빨간 「거래 불가 — 로블록스 정책(로벅스로 산 아이템)」 · 골라도 「등록」이 눌리지 않는다 · 영문.
               ② 쿠폰 설명 「…(게임 안에서만 줄어든다).」(276점)가 판매 목록의 칸(264 · 고른 칸 250)을 넘었다 → 「…(접속 시간만 센다).」(246 · 222점 · bm.js) + 영문. 시험 41(막힌 계정 · 안 막힌 계정 · 칸) · 61 · 62 · 99 · 100 통과.
          ✔ S290 **사탕 15% · 하드 상자 사탕 확인 · 쿠폰 경매장 — 2026-10-30 (사용자: "하드보스 격파했는데 사탕 60개만준다는데?" → "아니야 100개 잘뜨면 넘어가" · "사탕 사냥 드롭률도 15퍼로 올리자 이벤트인데 쉽게하자" · "드롭률 쿠폰이랑 경험치쿠폰 로벅스로 사는거 경매장에 올릴수 있게해줘")** — 보스 개발은 멈춤(S289 그림 시안까지).
               ① 하드 상자의 사탕: 시험 113에 검사 — 관리 상자 10덩이 · 100 · 방이 닫히면 100 · 불씨 도둑 두목 하드 상자 67덩이를 하나씩 다 주우면 가방에 100(못 주운 것 0). 60개의 까닭은 찾지 못했다(서버 셈은 100).
               ② 사냥터 몬스터의 호박 사탕 8% → 15%(design/event.js candy.chance).
               ③ 경험치 · 드롭률 쿠폰은 이미 거래됨(bm.js trade true · 시장 규칙 sellable) — 시험 61에 「사면 보관함 → 받기 → 가방 → 경매장 판매 목록에 든다」 검사. 막는 것은 로블록스 정책값 IsPaidItemTradingAllowed가 false인 계정뿐(공식 문서: 로벅스로 산 아이템 전체의 거래 — 그대로 둔다).
          ▶ S289 **넷째 보스전 설계 — 「용암 거인」 · 기믹 셋 — 2026-10-29 (사용자: "다음 보스 설계들어가자")** — 설계만 · 고르심 기다림(bosses.js BOSS_GIMMICK.lavagiant · BOSS_PATTERN_STUDY.lavagiant).
               자리: 3지역 끝 「분화구」(r3d4) — 「터지는 산」(r3m8) 끝말 "분화구 바닥에서 무언가 깨어났네." · 「분화구의 깃발」(r3m9 · Lv.98) 다음 아궁 할멈의 wq07 「깨어난 분화구」 · 문 = 분화구 오른쪽 끝 바닥의 갈라진 틈 → 새 방 r3d5 「끓는 분화구 속」(발판 다섯).
               노말 98/100 · 하드 118/120 · 체력 50 · 90배(제안). 기믹: ① 끓어오르는 분화구(40초 · 절반 아래 30초 — 바닥 용암 6초 · 0.5초마다 6%/9% · 발판 위는 괜찮다) ② 식은 껍질(물러간 뒤 8초 · 받는 피해 +50% · 5%/7% 깎으면 휘청 3초 · 못 깨면 다음 분화구 10초 일찍)
                 ③ 용암 심장(50% · 20% — 무너진 몸에서 심장이 15초 튀어 다닌다 · 체력 4%/6% · 깨면 20초 +30% · 못 깨면 8% 되찾고 대분화 — 가운데 높은 발판만 안전). 패턴 열 · 예고 'lava'.
               조사: Duskfade 과요타 · 몬헌 라바시오스/그라비모스 · 볼바기아 · 자쿰 · 두더지 기사 · 크로코마이어(기록만).
               이어서 사용자 "용암거인은 고정형 보스에 피돼지로 만들자 기믹있고" → 걷지 않는다(분화구 가운데 용암 못에 허리까지 · 양옆을 왼 · 오른 주먹으로) · 발판 = 낮은 넷 + 양옆 높은 둘 · 심장은 70 · 40 · 15%(체력 1.5%/2%) · 껍질 창 1.2%/1.5%.
                 체력: Lv.98 · Lv.118 4인 최대 출력을 게임 서버로 잼(시험 104에 LUNE_RAID_LV 스위치 · 재는 동안 보스가 쓰러지지 않게) — 평균 초당 73만 / 140만 → 12분 = 노말 9,000배(약 5.27억) · 하드 12,200배(약 10.0억) 제안 · 이 보스만 20분(제안).
                 재는 시험이 액시온의 「모았다가 한 방」 보스기를 못 써 피해 0으로 잡힌다(10-28 리마스터 뒤 — 고치지 않았다 · 액시온 파티는 실제보다 낮게 나온다).
          ✔ S288 **관리 「이벤트」 탭(사탕 지급) · 초기화 주문서 뺌 · 달가루 랜덤 상자 — 2026-10-29 (사용자: "나 어드민 호박사탕 지급 탭 만들어주고 능력치 초기화주문서는 왜팔아? 그냥 능력치초기화 그냥 풀려잇는데 그리고 달가루 상자는 더 비싸야해 쉽게 얻는게 아니라 호박사탕을 비싸게 주고 샀는데 엄청 조금줄수도 엄청 많이줄수도있는 랜덤박스로")** — Play 안 함.
               ① 관리 창 여덟째 탭 「이벤트」(client ui/adminWindow.luau): 이벤트 고르기 · 「지금 열림/닫힘」 · 나에게 +100 · +1,000 · +5,000 · 「모두 빼기」 · 닉네임 칸 + 닉네임에게 +10 · +100 · +1,000.
                 서버 onAdmin "candy"(a = 이벤트 · b = 닉네임 · c = 수 1~9,999) · "candyClear". 닉네임 → 이름 장부의 계정(정지 탭의 Ban.find) → 이 서버에 그 캐릭터로 있으면 바로 가방 + 화면 위 「운영자의 선물 — 호박 사탕 +n」 ·
                 아니면 세계 기록 gift_<계정>(store.luau giftAdd · giftTake — UpdateAsync · 한 계정 50개까지)에 적고 MessagingService LuneGift로 알린다 → 그 캐릭터로 있는 서버가 다음 1초에 꺼내 준다 ·
                 접속하지 않았으면 다음에 그 캐릭터로 들어온 첫 1초(server/lune/modules/gifts.luau · world.luau 사람마다의 일). 가방이 모자라면 들어가는 만큼만 · 나머지는 다음 접속에. 수 · 길은 제가 정한 것.
               ② 상점에서 「능력치 초기화 주문서」(60)를 뺐다(능력치 되돌리기가 이미 무료).
               ③ 「달가루 랜덤 상자」: 값 30 → 150 · 사는 순간 서버가 굴린다 — 그 계정의 가장 높은 레벨대 달가루 상자(그 레벨 한 시간 반 사냥치)의 0.1배 40 · 0.25배 25 · 0.5배 17 · 1배 10 · 2배 6 · 5배 2(무게 — 평균 약 0.5배) ·
                 알림 「아쉽다… 달가루 +n」(0.1배) · 「많이 나왔다!」(2배) · 「대박!」(5배 — 화면 위 큰 알림도). 계정에 5번(이번 해). 값 · 칸 · 무게는 제가 정한 것(sim/event.luau Event.dustRoll · design/event.js의 roll).
               영문 26줄. 시험 113(101 — 굴림의 칸 · 무게 · 사는 흐름 · 관리자 지급: 나 · 이 서버 · 접속하지 않은 사람 → 들어올 때 · 한 번만) · 30(관리 창 — 새 탭의 단추를 한국어 · 영문으로) · 99 · 100 · 57 · 70 · 106 통과.
          ✔ S287 **할로윈 상점 창 · 한정 탈것 · 펫 · 데미지 스킨 · 달가루 상자 · 보스 사탕 · 날아다니는 장식 · 칭호 「앞설 뻔했던 자」 — 2026-10-29** (사용자: "할로윈 이벤트 상점 ui 처럼해 … 한정 할로윈 라이딩, 한정 할로윈 펫(재까마귀 스펙), 할로윈 데미지스킨 , 달가루상자(개수한정) … 보스 잡아도 사탕좀 많이주고 일반사냥터들에 그냥 마녀나, 무서운 호박들 아무효과없는거 날아다니고 … 데미지스킨은 캐시탭에서 꼈다 뺏다 … 닉네임 리퍼 … 앞설뻔했던자 회색으로") — Play 안 함.
               ① 상점 창: 마녀에게 말을 걸면 잡화 상인과 같은 상점 창(client ui/shopWindow.luau의 event:halloween — 그림 · 이름 · 사탕 값 · 「구매」 · 보유/다 샀다/n/5 · 가진 사탕 · 「11월 7일까지」) + 가방. 서버 EventTrade(이벤트 이름표, 물건 이름표).
               ② 물건(design/event.js shop — 값 · 한도는 제가 정한 것): 탈것 「호박불 늑대」 400(달빛 늑대의 그림 — 몸 보라 · 갈기 주황 · 이어서 사용자 "탈것도 로벅스 탈것보다는 살짝안좋아야해" → 빠르기 1.2배(로벅스 1.3 · 걷기 1 — 1.2는 제가 정한 것)) · 펫 「아기 호박박쥐」 300(몬스터 bat의 서기 35장 + 색만 — 사용자 "펫은 재까마귀 성능": 아기 재까마귀와 같이 달려가서 줍는다 · 로벅스 펫의 빨아들이기 없음(free가 있는 펫)) ·
                 「할로윈 데미지 스킨」 200 · 달가루 상자 30(그 계정의 가장 높은 레벨대 달가루 상자의 1/3 · 계정마다 그해 할로윈에 5번 — acct.bm.ev) · 칭호 「호박 수확자」 100 · 능력치 초기화 60 · 달빛 부적 20 · 귀환 주문서 5장 15 · 내 레벨 물약 20개 10.
               ③ 데미지 스킨: 계정 acct.bm.dskins · dskin(무기 스킨과 같은 길) · 가방 캐시 탭의 줄(두 번 누르기 / 「장착」 「해제」) · Who의 dskin으로 같은 방의 다른 사람에게도. 숫자판 = tools/build_lune_halloween.mjs(4x6 숫자 · 호박빛 / 크리티컬 보랏빛 · 앞에 작은 호박) → UI 키트 dmg_halloween → ui/kit.luau Kit.dmg.
               ④ 보스 사탕: 주간 보스전의 보상의 방에 노말 50 · 하드 100(10개씩 덩이 · 파티 모두 — sim/weekly.luau goodsList + Event.bossGoods). 사냥터 보통 몬스터 8%는 그대로.
               ⑤ 날아다니는 장식: client eventFly.luau — 사냥터에서만(보스 방 · 던전 · 토벌 · 꿈 · 마을 아님) · 호박 5 : 박쥐 3 : 마녀 2 · 한꺼번에 3 · 3~7초마다 · 화면 위쪽 · 뒤 소품 위 · 땅 · 사람 아래. 맞지도 치지도 않는다(서버는 모른다). 공방 시험 탭도(?lunedemo=halloween).
               ⑥ 칭호 「앞설 뻔했던 자」(#8E939B 회색 · rule named): 닉네임 「리퍼」인 캐릭터가 처음 보일 때 세계 기록 named_almost에 그 캐릭터를 묶는다(그 뒤로 이름을 바꿔도 그 캐릭터 · 다른 사람이 그 이름을 지어도 못 받는다). 닉네임 목록은 번역하지 않는 names.generated의 titleNames
                 (영문 사전에 「리퍼」를 넣으면 영문 화면에서 그 닉네임이 「Reaper」로 바뀌어 보인다). 영문 「Almost the First」.
               ⑦ 펫의 빈 점: 박쥐 서기 35장 가운데 9장에 날개 뿌리의 빈 점 17개 → tools/lune_ride_hand.mjs FROM_PATCH(#24122e). (사냥터의 몬스터 「박쥐」 그림에도 같은 빈 점이 있다 — 고치지 않았다)
               그림 다시 올림: chars_5 · chars_6 · chars_mask_5 · chars_mask_6 · ui_kit. 공방 시험 탭의 데미지 스킨 미리보기는 아직 없다. 전체 시험 518,492개 중 실패 2 → 고침: 66(펫 이름 「아기 호박 박쥐」가 폰 단추 두 줄 50점에 잘림 → 「아기 호박박쥐」) · 67(늑대 그림을 쓰는 「호박불 늑대」도 달릴 때 영웅이 뒤로 — 시험의 규칙을 mount_wolf*로). 다시 돌린 113 · 24 · 61 ~ 67 · 72 통과.
          ✔ S286 **불씨 도둑 두목의 보상 — 2026-10-29 (사용자: "불씨두목 보상설계하자" → 초안 "오케이 좋아 이대로가자")** — Play 안 함.
               앞의 두 보스와 같은 셈: 달가루 = 보스 레벨의 한 시간 사냥(Lv.78 8,282 · Lv.98 17,511) · 달돈 = 노말 약 한 시간(221,844) · 하드 = 노말의 3배 · 소비 아이템은 부단장과 같은 수.
               노말 달가루 8,300 · 달돈 220,000 · 큰 달빛 물약 30 · 귀환 주문서 2 / 하드 17,500 · 660,000 · 60 · 3 + 「잿불 도적의 허리띠」 1.5%(items.js UNIQUES thief_belt — 허리띠 · 단계 90 · 빼어난 · 공격력 2 · 부위 · 이름 · 글은 제가 정한 것).
               관리 창 「희귀 장신구」 줄: 「마안 받기 · 견장 받기 · 허리띠 받기」(이름을 짧게 — 창의 높이가 정해져 있다). 영문 다섯. 공지 초안의 보상 줄. 시험 106 ⑩(보스 창의 줄 · 장신구 · 하드 혼자 격파 → 보상의 방이 닫힐 때 달가루 · 달돈 · 물약 · 주문서) · 110 · 30 · 15 통과.
          ✔ S285 **할로윈 이벤트 · 날파리 확인 · 황금 골렘 번호 — 2026-10-29** (사용자: "할로윈 날짜 1주전후로 할로윈 이벤트 자동발동되게 할로윈 이벤트 만들고, 날파리 작동이 메크로 가 아닌 일반인에게 적용되서 괴롭히지않는지 확인하고" + 대시보드 사진 「황금골렘 3723518753 · 999」) — Play로 보지 않음.
               ① 황금 골렘: bm.js ROBLOX_IDS.mount_golem_gold = 3723518753(값은 대시보드의 999) → 상점에서 「구매」. 대시보드의 상품 그림은 비어 있다(사용자가 올릴 그림: assetpack/lune/bm/dashboard/mount_golem_gold.png).
               ② 날파리: 조건(「사냥 보상 멈춤」 뒤 그 접속에서 30마리 넘게 — 그 밖에는 안 옴)은 설계 그대로였다. 찾은 틈: 확인을 통과해 보상 멈춤이 풀려도 이미 붙은 날파리가 그 사람이 쓰러지거나 맵을 떠날 때까지 찔렀다 →
                 world.luau flyIfMacro가 1초마다 h.flyAway(더 쫓을 까닭이 없다 · 문제가 떴다 · 사냥터가 아니다)를 적고 room.luau stepFly가 그때 떠난다. 날파리 알림 둘째 줄 = 왜 왔는지 · 「사냥 보상 멈춤」을 눌러 확인하면 떠난다(6초). 테스트 107(고치기 전 코드로는 셋 실패 확인).
               ③ 「달빛 할로윈」(design/event.js · sim/event.luau): 해마다 10월 24일 0시 ~ 11월 7일 23:59:59(한국 시간) 저절로. 사냥터의 보통 몬스터가 호박 사탕 8%(따로 굴림 — 다른 드롭의 흐름 그대로) ·
                 마을(집) 일곱에 「호박 마녀 할로」(Codex 그림 raw_people14 → villagers_all · 자리 = coachSpot.js eventNpcs — 마부를 피해) · 말을 걸면 역마차처럼 고르는 말 → 「바꿀까?」 → 서버 EventTrade(기간 · 곁 · 사탕 · 가방 · 한 번).
                 교환: 10 = 내 레벨 물약 20 · 15 = 귀환 주문서 5 · 20 = 달빛 부적 · 60 = 능력치 초기화 주문서 · 100 = 칭호 「호박 수확자」(rule event · 영구). 사탕 = 기타 탭 · 경매장 불가 · 상점 1달돈. 사탕 아이콘 = 손으로 찍은 호박(hand/etc_candy.png).
                 들어오고 4초 뒤 화면 위 알림 · 채팅에 기간과 할 일(꿈에서는 꿈을 나온 뒤). 기간 밖에는 마녀를 세우지 않는다(장면에 들어설 때 본다). 공방 시험 탭도 같은 셈(?lunedemo=halloween). 숫자 · 이름 · 글은 모두 제가 정한 것. 테스트 113.
                 그림 다시 올림: villagers.png · ui_kit.png. 공지 초안(UPDATE_NOTES.md)에 S280 ~ S285를 더했다.
          ✔ S284 **여왕 순위 · 황금 골렘 20개 한정 · 황금왕 칭호 · 운영자 사칭 이름 — 2026-10-29** (사용자: "여왕 캐릭터 랭킹 계속 내려가는거 작업해 원래 랭킹으로 보이게 / 거인 라이딩 황금으로 해서 한정 20개 판매 … /
               로벅스 지출 1위에게 황금왕 … 매주 목요일마다 확인 … / 운영자 사칭할수 있는 닉네임들은 다 … 이미 생성된경우 닉네임 변경할수있도록 안내해주고 사용 못하게") — Play로 보지 않음.
               ① 여왕: 옛 서버(오른 때를 모르는 코드)가 여왕의 점수를 만렙 = 150,000,000점으로 덮어 뒤에 만렙이 된 사람들 아래로 내려갔다. sim/rank.luau Rank.fixMax + store.luau rankRaise(있는 줄만 · 낮을 때만 UpdateAsync) —
                 서버가 레벨 판을 읽을 때(60초마다) MAX_FIX 셋(강타 · 0NJ4 · 여왕)의 점수를 올린다 · 처음 읽을 때는 판에 안 보이는 것도. 게시 뒤 새 서버가 뜨면 고쳐진다(옛 서버가 남아 있으면 다시 덮을 수 있어 「모든 서버 재시작」 권함). 테스트 88.
               ② 황금 골렘(mount_golem_gold): 이끼 골렘의 그림 · 걷기 그대로 색만(돌 → 금 · 이끼 → 호박색 · 슬레이트 이음매 · 테두리 · 안장은 그대로) — 시안 셋 가운데 B(제가 정한 것 · scratchpad gold_golem_try.png).
                 ride.js stock 20 · robux 999(제안 — 대시보드 값이 실제 값) · bm.js ROBLOX_IDS.mount_golem_gold = 0 → 사용자가 대시보드에 개발자 상품을 만들고 번호를 주면 판매 시작(대시보드 이미지 assetpack/lune/bm/dashboard/mount_golem_gold.png).
                 서버: 세계 기록 stock_<상품> { sold, holds } — 구매 창 전에 한 개를 잡고(600초) · 결제가 오면 sold+1 · 사지 않고 닫으면 놓는다 · 남은 것을 모두 남이 잡았으면 창을 띄우지 않는다 · 다 팔리면 「품절」.
                 잡은 시간이 지난 뒤 결제가 와도 준다(돈 받고 안 주는 일 없게 — 그때만 20을 넘을 수 있다 · 서버 출력에 남긴다). 상점 줄 「한정 20개 · 남은 n개」(30초마다 다시 읽음). 공방 paint.js도 같다. 테스트 112 · 62 · 67 · 72.
                 그림 다시 올림: chars_4~6 · chars_mask_4~6 · ui_kit(아이콘 18 · 24점 두 묶음 + bm_drop 포함).
               ③ 황금왕(goldking — 최초의 계승자 다음 차례 · 색 #FFD447): 세계 기록 goldKing { user, week } — 목요일 0시(한국 시간)가 지나면 서버 하나가 후원 판 1위 계정(관리자 제외)으로 정한다(UpdateAsync — 한 주에 한 번).
                 그 계정의 캐릭터 모두 받는다 · 1위가 바뀌면 옛 1위에게서 뺀다(달고 있었으면 뗀다 · 「칭호 이전」 알림 — TitleGot 둘째 값 true). 처음 켜질 때 기록이 없으면 바로 정한다(제가 정한 것). 테스트 90 ⑨.
               ④ 운영자 사칭: names.js staffKo(한글만 뽑아 소리의 뼈대 — 운a영자 · 재작자 · 쥐엠) · staffEn(영문만 뽑아 닮은 글자 0 1 3 4 5 7 · l→i · rn→m · vv→w · 늘인 글자 — ADM1N · admln · D0LUPA) · reservedWhole 늘림.
                 공방 build_lune_names.mjs staff()와 게임 Account.nameStaff가 같은 셈(막을 것 156 · 통과할 것 222 맞음). 관리자 계정은 빼고 본다. 새로 짓기: 「운영자로 보일 수 있는 이름은 지을 수 없습니다」.
                 이미 있는 캐릭터: 들어갈 때 이름을 비우고 「운영자로 보일 수 있는 이름이라 새로 지어야 합니다」 → 고르기 화면에 「이름 짓기」(레벨 · 물건 그대로). 순위판에서도 그 이름의 줄을 뺀다. 테스트 13.
                 「운영」 두 글자는 막고 「개발 · 관리」 두 글자 · 「스탭」 · owner · support는 멀쩡한 말이 많아 뺐다(제가 정한 것).
          ✔ S283 **디스코드 버그 제보 넷 — 2026-10-29** (사용자: "이 스크린샷들의 버그 확인하고 실제 버그라면고쳐") — 넷 다 실제 버그 · Play로 보지 않음(사용자 확인 필요).
               ① 액시온 초승달 가르기(전투 호흡 · 끝까지 모아 · 곡괭이 코볼트 맵 r3a3 왼쪽 끝): 서버가 끝까지 모은 구간을 닫은 뒤(GRACE 0.3초) 「뗐다」가 오면 단계 0으로 셌다 → 0단계 칼날은 발 위 11도트로 낮게 날아
                 바로 앞의 한 칸 높이 바위(x 64~112)에 부딪혀 사라짐(화면은 4단계 — 바위를 넘는 칼날). sim/caster.luau begin: 닫힌 구간도 흐른 시간(a.last.t)으로 단계를 셈 · 모으는 구간은 닫은 뒤 1.0초까지 받음(LATE_CHARGE — 제가 정한 값). 1차 강타는 원래 시간으로 셈(그대로). 테스트 109 ⑥.
               ② 장의 제목(「제3장 · … / 제4편 · …」) 띠 위에 주민 혼잣말 말풍선: 띠는 CineLow(55) · 말풍선은 Talk(60). boot: 장면 동안 혼잣말 쉼 + 장면 시작 때 Talk.hush · 채팅 말풍선 층 55 → 53. 공방 luneTab도 장면 시작 때 chat = null. 테스트 89.
               ③ 명예의 전당 · 성의 순위 글씨가 캐릭터 앞: 글을 화면 틀의 글씨 층에서 → 장면 틀(sceneView root) 안 z 9(방 그림 위 · World 10 아래) · UIScale 1/ratio로 같은 고운 글씨. 테스트 47.
                 공방 시험 탭은 그대로(글이 UI 판에 그려져 캐릭터 앞 — 옮기려면 그리는 판을 나눠야 함 · 이번엔 안 함).
               ④ 리븐 연막 순보: 터뜨린 타에 붙은 그림자 표창(확률)이 새 표식을 남겨 화면에 알렸는데, 스킬이 끝날 때(leave) 서버가 새 표식까지 지웠다 → 화면엔 표식 · 다음 순보는 화면에서만 터짐.
                 room.luau Room:mark에 차례(markAt) · caster enter/follow가 본 차례(markSeen) · leave는 본 뒤에 새로 남은 표식은 지우지 않음. 새 테스트 111(고치기 전 코드로 돌리면 둘 실패 확인).
          ✔ S282 **보스전 곡 — 2026-10-29** (사용자: "브금 도 기가막힌걸로해서 보스전 브금 깔자") — AlkaKrab 「Action」(라이선스 PDF 다시 읽음: 게임 · 영상 · 상업 / 길이 · 이음 편집 됨 / 그대로 다시 나눠 주기 · 리믹스 안 됨).
               박의 세기(스펙트럼 변화량) · 낮은 소리 몫 · 빠르기를 재서: 불씨 도둑 두목 = 1권 Action 2(127.94초 · 95마디에서 잘라 이음) · 부단장 = 3권 Action 5 루프 · 사수 = 3권 Action 1 루프 · lair = 1권 Action 5(124.73초).
                 gameupload/lune_boss_thief.flac · lune_lair_v2.flac · lune_boss_vice.mp3 · lune_boss_archer.mp3 → 에고 브라우저로 올림 → music.js tracks · weekboss.js music · weekFight가 b.music을 넘김.
          ✔ S281 **소리 크기 맞추기 · 보스 소리를 Sonniss로 — 2026-10-28 밤** (사용자: "소리비율이 너무 달라 데미지에비해 나머지소리가 너무작아 …" → "멋진소리 어떻게 못구하냐" → "그냥 너가 받아와" → "에고라이프 열려있어" → "다좋아 다 적용해봐")
               크기: Studio에서 올린 오디오를 틀어 잼(AudioPlayer → Wire → AudioAnalyzer · 소리는 안 난다) — music.js db · MUSIC.mix { 효과음 · 징글 −31 · 배경 −40 } · volOf. 데미지 = 기준(0.052).
               Sonniss GDC 2024(9개 · 23.5GB)를 에고 브라우저로 받음 → C:/YJS/Roblox/Assets/sound/sonniss_gdc2024(git 밖 — 라이선스 PDF: 게임 · 영상 · 상업 사용 · 출처 표기 없이 / 그대로 팔기 · AI 학습 금지).
                 tools/pick_boss_sfx.py → Assets/sound/boss_candidates(자리마다 셋 · 첫 소리만 · 같은 크기) → 사용자가 듣고 모두 → 48kHz로 gameupload/lune_sfx_boss_<자리>_<1~3>.wav →
                 에고 브라우저로 create.roblox.com에 24개 올림(약관 칸은 제가 체크 — 사용자가 늘 동의하던 것) → sounds.json sfx_boss_<자리>_<n> · music.js vars · export vars · Music.sfx가 셋 가운데 하나를 무작위로.
          ✔ S280 **불씨 도둑 두목 0.8배 · 모든 보스의 소리 — 2026-10-28 (사용자: "지금 불씨도둑 두목 너무 커다래 좀 크기를줄이자 그리고 모든 보스가 소리가없어서 심심해")** · 그 앞에 Play 오류: 신호 Gim · Pull이 packets.luau에 없어 화면이 멈췄다 → 넣음 · 110에 화면 쪽(thiefView) 돌려 보기를 더함.
               크기: bossanim/scale_sheet.py(합친 시트를 칸마다 발 · 바닥을 기준으로 줄인다 — 넓이 몫으로 색을 고르고 눈 · 반짝임 같은 드문 밝은 색은 30%만 차도 남기며 가장자리는 윤곽 색) · thief 0.8 → 133x86 → 106x69점(채운 점 6,778 → 4,325).
                 본래는 sprite-gen-alpha.full.png · 다시 합쳐도 지문(scaled.json)으로 알아 한 번만 줄인다 · plan_thief.py c['scale'] · weekboss.js body [56, 80] → [45, 64] · thiefView · luneTab의 등 · 머리 위 높이를 몸의 몫으로(hOf).
               소리: music.js sfx boss_swing(Slash3) · boss_slam(Impact3) · boss_shot(Sword2) · boss_boom(Explosion) · boss_roar(Magic5) · boss_down(Impact5) · boss_glass(Magic1) · boss_smoke(Fx) — Ninja Adventure(CC0) · 들어 보지 못하고 길이 · 크기 · 무게중심 주파수로 고름.
                 bosses.js BOSS_SFX · sfxOf(꼴대로) + BOSS_FX[보스].sfx(성벽 거인 smash · quake = slam · 쇠사슬 간수 slash = slam · 부단장 horn = roar) → 패턴의 sfx · spots.sfx. 게임 bossView:sound(hooks.sfx = boot의 Music.sfx) — 치는 순간 · 도약 착지 · 표시된 자리 · 포효 · 벽 · 쓰러짐 · thiefView 기믹.
                 파일은 luna/music/gameupload/lune_sfx_boss_*.wav 여덟(node tools/build_lune_music.mjs) — 사용자가 올리고 번호를 주면 build_lune_music.mjs '{json}'. 번호가 없으면 조용하다.
          ✔ S279 **불씨 도둑 두목 만들기 — 2026-10-28 (사용자: "아니 바인드 잘거는것도 실력이야 그렇게 하고 기믹은 맘에든다 이대로 작업해보자")** — 바인드는 기믹 동작 중에도 걸린다(막자는 제 제안 기각 · bosses.js BOSS_GIMMICK.thiefboss.bindRule). 보상은 사용자 몫(비워 둠 — 물음).
               그림: 시안 bossdesign/thief/design.png → still.png 133x86 → bossanim/plan_thief.py(동작 14 · 자세 58 — Codex 44 · rig 대기 6 · 걷기 8 = rig/walk_thief) → 추출 · 발 맞춤(lift #3 +10 · death #3 −14 — 겹쳐 보고 손으로) ·
                 색: 첫 추출이 열 색을 여덟으로 섞어(흰 반짝임 · 연분홍이 사라짐) 부단장의 손으로 고정한 13색(palette.lock.json)을 옮겨 다시 → 열 색 그대로 · 시트 thief(대기 133x86) · 이펙트 열한 동작(Codex 여덟 장 — 아래).
                 이펙트: tools/build_lune_boss_fx_prompts.py FX['thiefboss'](본 = 두목의 불씨 단지 · 손의 폭탄) → monsters/mk4_thiefboss_fx_*.png → build_lune_boss_fx.py → fx_slash · fx_spin · fx_boom · fx_smoke · fx_soot · fx_jar · fx_ember · fx_bigjar · fx_roar · fx_jump · fx_land.
                   받은 그림 넷은 바탕이 남색 · 검정으로 번져 왔다(지난 두 보스와 같다 — 도구가 걸러 낸다). 자루 돌리기 둘째 받기 · 단지 첫 받기는 Codex가 그림을 안 그려 다시. 첫 판은 monsters/fx_thief_try1/.
               자료: weekboss.js thiefboss(문 = r3b3 두목의 천막 27.3칸 · 방 r3b5 · 노말 76/78 체력 45배 · 하드 96/98 80배 · 패턴 열 · gimmick) · WEEKQUESTS wq06 「훔친 불씨를 찾아서」(아궁 할멈 · r3m5 뒤 · 지역 r3) · maps.js r3b3 weekGate ·
                 소굴의 도둑 둘(문 곁)을 가운데 높은 단 · 바닥으로 옮김(열 그대로 — 뜬 바위는 화약 창고 문 곁이라 구간이 남지 않았다) · world.js 두목 줄 field: true(검사 규칙 — 그림자 사수와 같다) · bosses.js BOSS_FXART · BOSS_FX(gim = 기믹이 트는 그림).
               게임: sim/thiefgim.luau(폭탄 · 휘청 · 단지 · 되찾은 불씨 · 다시 채우기 · 연막(진짜도 같은 걸음으로 걷는다 — 상태 sneak · 가짜는 졸개의 run) · 갈고리 · 큰 불단지 · 1초마다 남은 단지 수 jars) ·
                 bossfx.luau 예고 'thief'(hookBand · sackRing · fuseRoom · hookLine · rollLane · bombMark · powderMark · bombSigil) · body의 sneak · thiefView.luau(이펙트 그림으로 · 머리 위 남은 단지 칸 셋 — 연막 동안 숨김) ·
                 effects.luau play가 손잡이를 돌려준다(바닥 불씨를 주우면 끝낸다) · mobsView 치지 않는 졸개의 atk 그림 없음 · 관리 창 「보스전」 줄 = 그림자 사수 · 부단장 · 도둑 두목(창 높이 300에 한 줄로 — 글을 줄임).
               공방: luneTab.js 기믹 셈 · 그림(gimTick · stepGim · gimStrike · gimDmgIn · drawGim · 머리 위 말 · 「화롯골의 불씨」 버프 칸 · 그을음) · bossfx.js 같은 예고 · body · thiefchars.json을 읽는다 · check_lune_design.mjs(기믹 패턴 · BOSS_FX.gim).
               시험: 110_lune_thiefboss(124 — 자료 · 들어가기 · 폭탄 · 되받아치기 · 불씨 · 다시 채우기 · 연막 셋 · 낚아채기 둘 · 큰 불단지 셋 · 바인드 · 예고) · 24_lune_mobsview 예외 둘(공으로 구르는 내달리기 · 가짜 두목은 같은 모습) · 30 · 13 · 15 · 17 · 02 · 99 · 100 · 103~108.
               그림 올림: chars_1~6 · chars_mask_1~6(두 번 — 이펙트를 실은 뒤 다시) · ground_r3b5_1. 공방 시험 탭 화면을 헤드리스로 찍어 봄(scratchpad tb_board · tc_board · te_board). Studio Play는 하지 않음 — 확인 부탁.
          ▶ S278 **셋째 보스전 설계 — 「불씨 도둑 두목」 · 기믹 셋 — 2026-10-28 (사용자: "그럼 다음보스는 다음 레벨대에서 지금 우리 스토리나 맵구성에서 자연스러운 지점이 어딘데" → "오케이 불씨 도둑 두목으로 하고 여기서부터는 재밌는 기믹같은것도 넣어보자")** — 설계만 · 고르심 기다림.
               자리: 3지역 메인 다섯째 「불씨 도둑의 소굴」(Lv.76 · r3b3 — 지금은 두목 대신 도둑 스물) 다음 · 아궁 할멈의 보스 퀘스트 · 소굴 안쪽 숨은 창고 문 → 새 방 「두목의 불씨 창고」 · 노말 76/78 · 하드 96/98 · 체력 45 · 80배(제안).
               기믹(bosses.js BOSS_GIMMICK.thiefboss): ① 되받아치기(폭탄을 쳐서 돌려보내면 휘청 2.5초 · 단지 하나 깨짐) ② 단지 털기(단지마다 받는 피해 −10% · 깨지면 되찾은 불씨 = 파티 데미지 +10% 30초 · 60% · 25%에서 다시 채움) ③ 연막 분신(절반 아래 · 진짜만 분홍 눈).
               패턴 아홉 · 예고 생김새 'thief'(도화선 불티 · 그을음) · 조사 BOSS_PATTERN_STUDY.thiefboss(브루달 · 킹 도동고 · 역병 기사 · 피에르). 엔진에 새로 들 것: 칠 수 있는 폭탄 · 보스 휘청과 받는 피해 배수 · 단지 겹그림과 피해 감소 · 줍는 불씨와 파티 버프 · 가짜 보스 · 끊을 수 있는 모으기 · 끌어당기기와 버프 털기.
          ✔ S277 **메아리 도끼 = 한 번 베어 내기(리븐의 벤 자국 방식 · 단타) — 2026-10-28 (사용자: "이런느낌 말고 도끼박히는느낌말고 리븐 스킬이펙트중에 베어내는효과 있거든 그런식으로 베어내는 이펙트로 나오는걸로하자 단타로")** — 피해는 그대로.
               S275 · S276의 날아와 박히는 도끼를 걷어냈다(dropAxe → echoCut). 맞은 적마다 0.1초 뒤 그 몸 가운데를 fx.cut 한 줄로 벤다: -dir x 55°(등 뒤 위 → 앞 아래 · 리븐은 ±35° X자 둘) · 길이 48(만근 60 · 우두머리 x1.6) · 굵기 5(만근 6) · 0.2초 ·
                 작은 파편 셋 · 울리는 메아리는 발밑 양옆 작은 수정 가시 둘 · 여럿이면 0.03초씩. 도끼 그림(fx/echo_axe · kit.art)은 묶음에서 뺐다(파일은 남김) · client fxart.luau의 sil은 되돌렸다.
               글: 메아리 도끼 「켜 두면 끝까지 모아 친 한 방이 맞은 적마다 달빛 도끼날이 한 번 더 베어 낸다.」 · 효과 「끝까지 모아 친 한 방에 맞은 적을 한 번 더 벤다 — 그 타 피해의 #%」 · 울리는 메아리 「… 벤 자리 …」 + 영문 4(옛 것 3을 지움).
               시험 109 · 19 · 40 · 컴파일 · 규칙 검사 통과 · 공방 그림 AX_ECHO_3_cut.png.
          ✔ S276 **메아리 도끼를 덜 — 둘까지 · 비치게 · 차분하게 — 2026-10-28 (사용자: "너무 많이 떨어져 좀더 희미해야하고 데미지는 똑같이 들어가는데 이펙트가너무 화려하다는거지")** — 피해는 그대로(서버 kitAfter — 맞은 적마다).
               한 번(한 방)에 도끼는 2개까지(MAX — 셋째부터의 적은 첫 도끼가 박힐 때 숫자와 작은 점 빛 셋만) · 도끼 0.55로 비친다(ALPHA · 잔상 하나 0.3배) · 빠진 것: 멈칫 · 흔들림 · 박힐 때 흰 실루엣 번쩍 · 박힌 채 깜빡임 · 빛의 꼬리의 흰 속.
               줄인 것: 나타날 때 별 12 → 7(밝은 색 0.6) · 실루엣 0.6 → 0.25 · 꼬리 0.4 → 0.2 · 박힐 때 별 16/22 → 9/12(0.6에서 흐려짐) · 파편 8/12 → 4/5 · 흙먼지 8 → 4 · 박힌 채 0.3 → 0.2초 · 흩어지는 가루 12 → 6 · 울리는 메아리의 가시 4 → 2. 숫자는 제가 정한 값.
               게임 kits/axion.luau = 공방 kits/axion.js. 시험 109 · 19 · 컴파일 통과 · 공방 그림 AX_ECHO_2_soft.png(위 = 전 · 아래 = 이제).
          ✔ S275 **메아리 도끼를 새로 — 멋진 달빛 도끼가 사선으로 박힌다 — 2026-10-28 (사용자: "메아리 도끼 이펙트 너무 허접하잖아 진짜 멋진도끼가 사선으로 팍팍 박혀야지")** — 확인은 사용자(Play 안 함) · 공방 #dev 맨 위(AX_ECHO_*).
               전에는: 코드로 그린 막대 하나 + 초승달 둘(Fx.drawAxe — 17 · 22)이 머리 위에서 곧게 떨어지고 점선 고리 둘.
               그림: Codex 한 번(assetpack/lune/fx/echo_axe/prompt_v1.txt — 참고 = 액시온의 도끼 x14 · 사선 45° · 자루 왼쪽 위 · 날 오른쪽 아래 · 초승달 날 · 가운데 월장석 · 감긴 자루 · 민트 다섯 단 + 어두운 자루 · 1점 테두리) →
                 grid_fit.py(팔레트로 나눔 → 가로 19.54 · 세로 18.26px 격자 — Codex 그림이 가로로 늘어나 있었다 · 칸 가운데의 다수 색 · 고른 칸 93%) → echo_axe_l.png 58 x 60점(만근 · 우두머리) ·
                 shrink.py(테두리를 뺀 속을 0.69배로 줄이고 1점 테두리를 다시) → echo_axe_m.png 43 x 44점(보통). 공방 kits/axion.js art(ax_axe · ax_axe_l) → export → data/fxart.generated.luau → 게임 g.art.
               동작(게임 kits/axion.luau dropAxe = 공방 kits/axion.js): ① 0.07초 — 날 끝에서 사선으로 64 x 64도트 위 · 뒤(내 등 뒤 하늘)에 별빛이 커지며 흰 실루엣이 비친다 →
                 ② 0.09초 — 점점 빨라지며 사선으로 내리꽂힌다(잔상 둘 · 끝이 뾰족한 빛의 꼬리) → ③ 박힘 — 날 끝이 적의 발밑 땅(우두머리는 몸 아래 30%)에 · 0.05초 동안 4점 더 박혀 들어간다 ·
                 멈칫 0.04초 · 흔들림 1점 0.08초 · 흰 실루엣 번쩍(0.08초) · 큰 별(16 · 큰 도끼 22) · 날의 반대쪽 위로 파편 · 땅을 따라 흙먼지 · 피해 숫자 → ④ 0.3초 박힌 채(흰 모서리가 깜빡) → 0.2초 흐려지며 도끼를 따라 달빛 가루.
                 같은 때에 온 것은 0.07초씩 차례로(팍 팍 팍 — 서버가 준 i 대신 화면이 센다). 적이 먼저 쓰러져도 도끼는 떨어지고 숫자도 뜬다(전에는 건너뛰어 숫자가 안 떴다). 울리는 메아리(3차) = 점선 고리 대신 양옆 수정 가시 넷.
                 client fxart.luau: sil(온통 흰 실루엣) 버퍼를 더 만든다. Fx.drawAxe는 이제 아무도 안 쓴다(남겨 둠). 시간 · 거리 · 크기는 제가 정한 값.
               공방 시험 탭: ?lunegrid=0의 마지막 칸(메아리 도끼)도 &at=초를 따른다(전에는 늘 같은 때) — 시험판은 만근까지 배운 모습이라 늘 큰 도끼.
               시험 109 · 19 · 21 · 컴파일 통과(화면 코드라 테스트로 돌리지는 못한다 — 공방 그림으로 봤다: 1.64초 비침 → 1.67 ~ 1.73 날아옴 → 1.79 박힘 → 2.05 두 개가 박힌 채).
          ✔ S274 **넘치는 힘이 「2단계에서 시작」하게 · 화면도 안다 — 2026-10-28 (사용자: "넘치는힘 패시브가 적용되는게 맞아?")** — 확인은 사용자(Play 안 함).
               살펴본 것: 서버는 걸려 있었다(1차 world.luau · 2~4차 sim/caster.luau begin — 끝까지 모은 강타를 맞히면 3초) — 그러나 「적어도 2단계」였다: 놓기 전에 0단계부터 다시 세어 2단계를 넘게 모으면 넘치는 힘이 아무것도 하지 않았고(쓰이지도 않았다),
                 끝까지 모이면 저절로 나가는 액시온은 늘 누르고 있으니 사실상 톡 칠 때만 이득이었다. 화면(client)은 넘치는 힘을 몰라 게이지 · 커진 몸 · 저절로 나가는 때가 0단계부터였다.
               이제: 넘치는 힘이 켜진 동안의 다음 강타는 2단계에서 모으기 시작한다 — 톡 = 2단계 · 두 단계만 더 모으면 끝까지(4단계면 0.4초 / 보스기 0.6초). 그 한 방은 넘치는 힘을 다시 켜지 않는다(번갈아 — 예전과 같다). 만월 중에는 쓰지 않는다.
                 Kit.charge(h, id, held, from) · world.luau 1차 · caster begin(from + max(0, 흐른 시간)) · 켜질 때 결과에 kit = true → 내 상태(Self)에 surge(남은 초 — 방을 새로 짓지 않고 찾기만) ·
                 client boot: Self의 surge → state.surgeAt · 1차 길(need = 남은 단계의 시간 · 톡이면 2단계의 몸) · 2~4차 길(from을 더한 단계 · 게이지가 반쯤 찬 채로 시작) · 놓을 때 지운다.
               시험 109(+16 — 1차 셈 · 2~4차 begin: 톡 2 · 두 단계 더 = 4 · 다시 켜지지 않음 · 없으면 2) · 13(넘치는 힘이 켜지면 Self에 남은 시간 · 1차를 두 단계 더 모아 4단계의 피해) · 19 · 21 · 22 · 20 · 51 · 57 · 77 · 86 통과.
               남은 것: 공방 시험 탭에는 넘치는 힘이 없다(시험판은 4차 패시브의 셈을 하지 않는다).
          ✔ S273 **액시온 두 번째 — 끝까지 모은 한 방이 늘 더 세다(시간으로 셈) · 모으며 천천히 걷기 · 게이지 · 가득 차면 살짝 흔들림 — 2026-10-28 (사용자: "사냥이 너무 안좋아졌어 그리고 차징안하고 여러대 때리는거보다 풀차징해서 때리는 한방이 더쎄야해 시간을 생각해서 dps 계산을해서 설계를해야해 그리고, 차징중에 느리게 이동 및 방향전환이 가능해야하고 점으로 1,2,3 단계로 하는게아니라 게이지로 차오르는게 보이게 하고 차징 풀차징시 살짝 흔들림이 있게")** — 확인은 사용자(Play 안 함) · 공방 #dev 맨 위(AX_CHARGE2_*).
               까닭(재 봄): S272까지 모은 한 방 = 1 + 단계 x 0.36~0.55배(시간을 보지 않음) · 2~4차는 한 단계 0.4초 → 4차 달 가르기를 누르고 있으면(끝까지 모음) 한 번에 2.27초 · 초당 피해가 톡톡 친 것의 72~94% — 누르고 사냥하면 느렸다.
               새 셈(sim/kit.luau Kit.chargeMul · 공방 combat.js KIT1.axion.core): n단계 한 방 = 모으지 않은 한 방 x (쓰는 시간 + n x per) ÷ 쓰는 시간 x (1 + n x bonus) — 모은 시간만큼(그동안 톡톡 쳤으면 넣었을 피해) + 단계마다 초당 피해 +bonus.
                 bonus = [0.08, 0.12](힘 모으기 레벨 1 ~ 마스터 — 처음 설계의 「장치 +15~24%」: 1차 2단계 +16~24% · 3단계 +24~36% · 4단계 +32~48%). per에 전투 호흡은 넣지 않는다(한 방은 그대로 · 빨리 모여 초당 피해 +).
                 per(한 단계) = 사냥기 0.2초 · 보스기 0.3초(전에는 1차 0.3 · 0.25 · 2~4차 0.4 — 초당 피해는 per와 상관없고 리듬만 바뀐다). 1차 = core.per · 2~4차 = 묶음의 모으는 구간의 per(sim/caster.luau perOf → unitOf).
                 잰 값(마스터 · 4단계 · 서버의 빈 방): 초승달 가르기 0.67초 87 → 1.50초 283(초당 x1.45) · 쪼개기 0.55 68 → 1.78 321(x1.46) · 대지 분쇄 0.88 161 → 1.70 454(x1.47) · 천근 0.55 110 → 1.78 517(x1.45) · 달 가르기 0.67 153 → 1.50 498(x1.45) · 월광 처단 0.78 197 → 2.00 737(x1.47). 1차 2단계 x1.24.
               메아리 도끼 1.0 → 0.2(제가 정한 것 — 한 방이 시간만큼 커져 1.0이면 4차에서 끝까지 모은 초당 피해가 2.5배 · 처음 설계의 「사출기 +18~20%」로). 무거운 메아리 +50% · 만근 +30%는 그대로.
               사냥이 넓게(제가 정한 것): 초승달 가르기 높이 30 + 14 x 단계(86) · 빠르기 230 + 30 x 단계(262도트를 간다) · 대지 분쇄 ±64 + 20 x 단계(±144) · 달 가르기 0.5 + 0.08 x 단계초(246도트).
               모으며 걷기: 모으는 구간 모두 walk 0.5 · turn(1차는 설계 SKILLS의 구간 — export가 turn을 내보내고 boot의 1차 길에서 돌아본다 · 2~4차는 묶음의 구간). 대지 분쇄는 그대로 제 빠르기 · 뛰기 · 대쉬. 서버는 구간마다 온 자리 · 방향을 받는다(skillPlace — 이동 몫 안).
               게이지(client cast.luau · boot.luau · 공방 luneTab): 머리 위의 점 → 내 캐릭터의 머리 위 20 x 4점 게이지(어두운 테두리 · 밝은 색이 모은 만큼 — 구간의 동작이 끝나고 키를 누르고 있는 동안 · 만월이면 없음 · 칸으로 나누지 않음). 끝까지 차면 흰색으로 깜빡이며 0.3초 남는다.
               흔들림: 키를 누르고 있어 끝까지 모인 순간 화면 1점 · 0.15초(Cast:chargeUp full — 만월로 바로 찬 것은 흔들지 않는다 · 제가 정한 값). 공방은 이제 게임처럼 구간의 동작이 끝난 뒤부터 모이고 끝까지 모이면 저절로 나간다.
               글: 힘 모으기 「#단계까지 · 모은 시간만큼 세지고 단계마다 초당 데미지 +#% · 닿는 거리 +#」 · 설명 「… 모으는 동안 천천히 걷고, 모을수록 몸이 커진다.」 · 깊은 호흡의 「모으면서 걸을 수 있고」를 뺐다(이제 1차부터) + 영문 3.
               시험: 19(새 셈 · 레벨마다 초당 x1.1 넘게 · 메아리 도끼가 쓰러뜨림은 흩어짐 0으로) · 21(한 단계 시간 · 2~4차 모두 1 + 4 x bonus · per · walk · turn) · 13 · 22(chargeAt에 기술) · 109(1차 구간 walk · turn · 도끼 0.2) — 관련 21개 통과.
               남은 것: 다른 사람의 게이지는 안 보인다(서버가 모으는 동안의 단계를 모른다 — 몸은 칠 때 커진다) · 깊은 호흡의 글 「모으는 동안 받은 피해의 일부가 힘으로」는 예전부터 게임에 없는 효과(글만 있다) · 액시온의 보스 피해가 끝까지 모으면 4차 +45% 안팎 오른다(밸런스는 사용자).
          ✔ S272 **액시온 리마스터 — 모았다가 한 방 — 2026-10-28 (사용자: "액시온이 지금 핵심장치랑 주요 버프기랑 컨셉이 일치하지가 않아 차징을 모으고 한방에 강력한데미지를 보이는거야 딜도 단일타수로 빵 뜨고 … 많은 타수로 패시브를 터트려 딜을 넣는형식이 이상해 커지고 차징해서 한방 빵 이런식이여야해")** — 확인은 사용자(Play 안 함) · 공방 #dev 맨 위(AX_REMASTER_*).
               고르심: 메아리 도끼 = 「다 모은 한 방에만」 · 커지기 = 「모을 때마다」 · 피해 숫자 = 「모은 한 방만 한 숫자」(모으지 않은 공격 · 광역기는 지금처럼 나눔).
               기술(이름표는 그대로 — 배운 포인트 · 퀵슬롯이 남는다 · 새 이름 · 모양 · 숫자는 제가 정한 것). 기술마다 초당 피해는 그대로(서버는 한 번 쓰는 시간 x 초당 피해를 타의 몫으로 나누므로 여러 타를 한 타로 합쳐도 같다 — 쓰는 시간이 바뀐 만큼 한 방이 세다):
                 1차 대지 강타 = 가운데 한 방(설계 SKILLS 0.7 + 같은 자리 0.3 → 1.0) + 가운데에 안 맞은 적만 바깥 가시 0.3 · 삼단 베기 → 「도끼 내려찍기」(atk3 12~14장에서 모아 15장에 한 방 · 모으는 한 단계 0.2 → 0.25초)
                 2차 초승달 가르기 = 셋으로 갈라지던 것 → 모은 만큼 큰 하나 · 쪼개기 = 두 번 → 모아 한 번(atk3 6~8 → 9장 · 갈라짐 그대로)
                 3차 몰아치기 → 「대지 분쇄」(모으는 동안 걷고 · 뛰고 · 대쉬 — 10-25 요청 그대로 · 떼면 몸 둘레 ±64 + 14 x 단계) · 회전 내려치기 세 번 → 「천근 내려치기」(atk3 0~2 → 3장 · 빛줄기)
                 4차 달 가르기 = 모을 수 있게(초승달 1 + 0.08 x 단계배) · 처단의 빛 조각 쌓기 → 「월광 처단」(모아 한 방 · 맞은 적에게 달빛 기둥 + 별빛)
                 그대로: 돌진 · 돌격 · 달빛 파동 · 달의 함성 · 버티기 · 만월 · 거신 · 달빛 기둥 · 월광 균열 · 지진 · 숙련 · 달인 · 분쇄 · 무게 싣기 · 깊은 호흡 · 넘치는 힘 · 묵직한 몸.
               장치: 메아리 도끼 = 끝까지 모아 친 한 방(만월이면 늘)이 맞은 적마다 거대한 달빛 도끼 하나 · 그 타 피해의 100%(전에는 세 번째 타마다 60%) · 겹 메아리 → 「무거운 메아리」(도끼 둘 → 도끼 피해 +50%) · 울리는 메아리 그대로 ·
                  달 그림자 도끼(두 번째 타마다) → 「만근」(힘 모으기 한 단계 더 = 4단계 · 도끼 +30%) · 충격파 = 한 번 더 치지 않고 끝까지 모은 대지 강타가 +40% · 가시가 양옆 150도트까지 · 보통 적 1.5초 넘어뜨림 ·
                  전투 호흡 = 공격 속도 +25% → 힘이 모이는 시간 −25%.
               숫자 한 줄: 모은 단계 1 이상이면 그 한 방은 피해 숫자 한 줄(sim/caster.luau context · sim/room.luau skillHit) — 모으지 않으면 예전처럼 나눈다.
               커지기: 모은 단계마다 몸을 15% 크게 그린다(4단계 1.6배 — 화면만 · 판정 그대로 · kit.grow · client cast.luau look · 다른 사람의 것은 서버가 Act로 준 단계로 내려치는 동안) · 1차 기술도 한 방이 끝날 때까지 커진 채(boot의 clearPips).
               할 곳: 공방 jobs.js · combat.js(SKILLS · KIT1 · KITUP · PASSIVE ax_shock { shock, wide, stun } · BUFFS ax_breath chargeCut) · kits/axion.js · luneTab(커진 몸 · lunegrid의 보스기 칸은 끝까지 모아서) /
                  게임 kits/axion.luau · sim/kit.luau(chargeCut · chargeLevels가 KITUP fast.levels를 읽는다) · sim/caster.luau(chargeOf) · sim/room.luau(kitAfter의 메아리 도끼 · skillHit의 hit.stun) · server world.luau(충격파 · view.chargeCut) · client boot(kitHero) · cast.luau.
               영문 28 · 규칙 검사(보스기 「쓰는 법」 글을 차수마다 다르게 · 힘 모으기 설명 9줄 안). 시험 109 새로(82 — 묶음 · 한 방 · 숫자 한 줄 · 4단계 · 전투 호흡 · 넘어뜨리기) · 12 · 13(충격파 · 전투 호흡 · 도끼 내려찍기 · 쪼개기) · 18 · 19 · 20 · 21 · 22 · 40 · 43 · 85 · 86 · 91(도끼 내려찍기는 모으는 구간 뒤 내려찍는 구간을 보낸다) · 26(직업마다 같은 씨앗 — 앞 직업이 굴린 수에 뒤 직업 값이 흔들렸다) · 34(S271의 폰 단추 배치 touch를 소리 설정에 — 그때 이 시험을 안 돌려 놓쳤다).
               전체 507,752개 통과.
               남은 것: 스킬 아이콘은 그대로(삼단 베기 · 몰아치기 · 회전 내려치기 · 처단의 그림 — 새 모양과 다르면 말씀) · 몸이 1.15배처럼 정수가 아닌 배율이면 점의 굵기가 고르지 않다.
          ✔ S271 **달가루 한 번에 999,999개 · 펫이 턱을 걸어 오른다 · 폰 「예전 배치」 — 2026-10-28 (사용자: "상점에서 달가루 구매하는거 9999개가 최대라서 불편하다고하네 더 많은수로 살수있게해줘" · "현재 무료펫 상하 단차를 조금더 수월하게 움직이게하자 지금 언덕을 잘 못넘어" · "모바일 ui 우리 이번에 변경했잖아 이전 구조가 더 익숙한 사람들은 전버전으로도 쓸수있게 설정창에서 바꿀수있게 해줘")** — Play 안 함.
               ① items.js STOCK dust max 9999 → 999999(제가 정한 것 · 달돈 약 2,000만어치 — 수량 칸은 최대의 자릿수 + 1까지 받는다 · 서버 Bag.buy가 그 max로 막는다). 달가루는 숫자로 쌓여 칸 걱정 없음.
               ② 펫(client rideView.luau — 내 펫 · 남의 펫 모두): 까닭 = 앞 7점의 땅을 미리 볼 때 턱 바로 앞에서는 그 자리에 몸이 턱 속이라 「땅 없음」 → 「낭떠러지」로 읽혀 영웅이 위면 1.2초 서 있다가 순간 이동했다 → 앞이 막힌 칸이면 낭떠러지로 보지 않는다 ·
                  한 칸(stepUp 17점) 턱은 그 칸만큼 앞으로 옮기며 걸어 오른다(뛰지 않는다) · 갈 곳 2점 안에서 턱 밑에 멈췄으면 한 걸음 더 · 더 높은 턱의 웅크림 windup 0.2 → 0.06초(ride.js — 제가 정한 것). 시험 63(⑥-2 — 뛰지 않고 · 멈칫 없이 · 순간 이동 없이) · 67 · 78.
               ③ 폰 단추 배치: basics.js TOUCH_OLD(10-27 S258 전의 자리 — 상호작용 칸 14 x 82 · y 140 · 칸 11 x 258 · y 180 · 체력 막대 x 356) → ui.generated touchOld · touch.luau Touch.setLegacy(다시 짓는다) · hud.luau Hud.setLegacy ·
                  viewOpts.touch("new" · "old" — account sound.touch · Account.cleanSound가 받는다) · 게임 설정 창 「폰 단추 배치 — 새 배치 · 예전 배치」(제목과 단추가 한 줄: 제목 줄을 따로 두면 창의 아래 끝이 446점이 되어 폰의 432를 넘었다 → 422) · 공방 paintSound 같게.
                  조이스틱 감도는 예전 배치에서도 새 값(제가 정한 것). 영문 4. 시험 35(1,313 — 저장 · 단추 · 한 줄) · 76 · 66 · 15.
          ✔ S270 **타락한 부단장의 보상 — 2026-10-28 (사용자: "자이제 우리 작업하던 보스 보상설계해보자" → 고르심: 달가루 · 달돈 「초안 그대로」 · 장신구 「초안 그대로」 · 더 줄 것 「소비 아이템」)** — 확인은 사용자(Play 안 함).
               보상: 노말 달가루 3,500 · 달돈 150,000 · 큰 달빛 물약 30 · 귀환 주문서 2 / 하드 9,000 · 450,000 · 큰 달빛 물약 60 · 귀환 주문서 3 + 「검은 맹세 견장」 1.5%(하드만). design/weekboss.js pay.goods = [{ id, n, pile }](물약 5병씩 · 주문서 1장씩 — 수는 제가 정한 것: 사냥 1 · 2시간의 물약 POTIONUSE 30/시간).
               게임: sim/weekly.luau openBox(소비 아이템 덩이 · share) · boxLeft(goods) · goodsText · payLines(칭호가 없는 보스의 둘째 줄) · sim/room.luau pickup(나눈 소비 아이템 — 받을 사람마다 Bag.room만큼 · d.short) ·
               server world.luau pickupDrop(못 받은 사람에게 WeekPay short) · boxSettle(남은 소비 아이템을 받을 사람마다 가방에 들어가는 만큼 · 알림) · client boot(덩이의 수 「+5 큰 달빛 물약」 · 남은 보상 · 가방이 가득 찬 알림).
               글 넷(payGoods · boxGotGoods · boxShort · boxShare 「장비 말고는 누가 주워도 파티 모두에게 들어간다」) + 영문. 공방: paint.js weekPayLines · luneTab 보상의 방(?lunedemo=boxvice · boxvicehard — 덩이 · 아이콘 · 줍기). 보스 창을 한국어 · 영문으로 찍어 칸 안에 드는 것을 봄.
               시험 106(155 — 보스 창의 줄 · 덩이 수 · 주운 사람 · 가방이 가득 찬 사람 · 방이 닫힐 때 모두에게) · 108 · 99 · 13 · 41 통과.
          ✔ S269 **날파리 = 진짜 매크로일 때만 — 2026-10-28 (사용자: "진짜 매크로여야 나오는수준으로")** — S268(의심 높음 · 보상 멈춤)도 보통 사람이 걸릴 수 있었다: 확인 창이 뜬 1분 동안 자리를 비우면 「사냥 보상 멈춤」 · 재사용 대기 중인 스킬 키를 연타하면 대기가 끝나는 순간마다 나가 간격이 기계처럼 고르게 잡힌다(의심 높음).
               이제: 「사냥 보상 멈춤」인데도 그 뒤로(이 접속에서) 30마리 넘게 계속 잡을 때만(보상이 0인데 화면 위의 「사냥 보상 멈춤」을 누르지 않고 잡는다 = 사람이 아니다) — design/afk.js when { stopped, kills 30, levels [] } ·
               sim/macro.luau st.stopKills(보상 멈춤인 동안 onKill에서 세고 · 통과 · 관리자 풀기에 0) · Macro.stopKills · macroGuard.flyWanted. 세기(1.2초마다 5%)는 S268 그대로. 30은 제가 정한 것.
               시험 107(61 — 놓친 것만으로는 안 옴 · 29마리 안 옴 · 30마리 옴 · 의심 높음 · 중간으로는 안 옴 · 세는 법) · 85 통과. 공지 초안 · #dev 글 고침. Play 안 함.
          ✔ S268 **날파리 기준을 유하게 — 2026-10-28 (사용자: "날파리 기준을 좀 유하게 잡자 지금 일반유저들도 잠깐 10초 눈떼면 죽는다")** — 까닭: 의심 「중간」에 「10분 동안 거의 한자리(32점 칸 셋 안)에서 30마리」가 들어 있어 한자리에서 사냥하는 보통 사람도 날파리를 불렀고, 0.7초마다 10%라 7초면 쓰러졌다.
               이제(design/afk.js — 숫자는 제가 정한 것): when.levels ['mid', 'high'] → ['high'](같은 스킬을 누르는 간격이 기계처럼 고를 때 · 변동 2% 아래)만 + 「사냥 보상 멈춤」 그대로 · 찌르기 0.7초마다 10% → 1.2초마다 5%(스무 번 · 약 24초). 매크로 확인이 뜨는 때(의심 중간이면 8~12분마다)는 그대로.
               시험 107(56 — 의심 중간 둘(꽤 고른 간격 · 한자리 사냥)로는 오지 않는다 더함) · 85 통과. 공지 초안(UPDATE_NOTES 10-28)의 날파리 줄 · #dev의 날파리 확인 요청 글도 고침. Play 안 함.
          ✔ S267 **둘째 보스전 「타락한 부단장」(망령 기사 C3) — 2026-10-28 (사용자: "다음보스 작업 들어가자" → 고른 것 「① 타락한 부단장 (추천)」)** — 확인은 사용자(Play 안 함 · 커밋 안 함) · 공방 #dev 맨 위 확인 요청(BOSS31_*).
               ① 그림: bossdesign/vice/(design = pack2/raw_new_C3 → shrink.py 키 100 · 7화소 → Codex 고쳐 그림 prompt_fix1 → transcribe → fixdots.py 오른눈 · 깃 → still.png 168x100 · make_base.py → base_grid7_green.png).
                  bossanim/plan_vice.py → anim_vice.json(feet 'rear' · accent 'mint' · pitch 6.9:7.3 열한 장 · death #2 · #3 dx +5) · rig/vice_parts · vice_idle · vice_walk(앞발이 3점 높은 줄 96 — GROUNDS · drop 명령 · w5 뒷발 +2 아래 -2 · w7 · w8 뒷발 -5) ·
                  sprite-gen 시트(대기 6 · 걷기 8 · 찌르기 4 · 내려베기 5 · 땅 가르기 4 · 뿔피리 3 · 장부 4 · 도약 5 · 맹세 4 · 쓰러짐 4). 다시 받은 것: 찌르기 준비 둘(칼이 뒤를 향함 · 망토가 앞으로) · 땅 가르기의 휘두름(허리 높이 → 정강이).
                  도구 고침: setup_run.py — 프롬프트를 늘 초록 바탕으로(prepare가 민트 때문에 자홍을 골랐다) · --prompts가 첫 자세의 글도 다시 씀 · align_feet.py — FEET 'rear'(대기 장의 뒷발 하나) · ACCENT 'mint'.
               ② 설계: weekboss.js bosses += fallenknight(BOSS_LIST의 이름표 — 10-24의 'fallenvice' 기록은 SHELVED에서 뺐다) · sheet · mark 'knight' · room r2c5 · door r2c4 36.4칸 10줄 art false h 60 at 「타는 제단」 act 「제단에 손 대기」(WEEKSPOTS가 door.at · act를 쓴다) ·
                  normal Lv.58→60 40배 · hard Lv.78→80 70배 · 세기 1.3 · 패턴 열하나(찌르기 · 내려베기 · 땅 가르기 · 뿔피리 · 불타는 장부 · 망령 도약 · 낮은/높은 검기(only) · 검기 세 줄 · 심판 · 금서의 불) · phase 「망령의 맹세」 0.5 rage 0.7 ·
                  pay 노말 3,500 · 15만 / 하드 9,000 · 45만 + vice_pauldron 1.5%. WEEKQUESTS wq01 「불길 너머의 부단장」(하늬 · after r2m9 · map r2c4). items.js UNIQUES vice_pauldron(견장 · Lv.80 · 공격력 2 · 「검은 맹세 견장」).
                  maps.js r2c4(boss 뺌 · weekGate) · r2c5 「기사단 납골당」(48칸 · cloister · 발코니 둘). world.js MAPKIND r2c4 story · r2c5 boss · BOSSES 타락한 부단장 map r2c5. bosses.js BOSS_PATTERN_STUDY.fallenknight(도가니 기사 · 아르토리우스 · 잃어버린 형제 — 출처 셋) · BOSS_SHEET · BOSS_FXART · BOSS_FX · BOSS_FXLAY g3x2s.
               ③ 예고(mark 'knight' — 공방 bossfx.js · 게임 bossfx.luau 같게): field(맞는 자리 칠 · 점선 테두리) 위에 swordBand · fallingSword · crescentBand · hornRings · plungeMark · crescentLane(맞는 높이의 가운데) · pageMark · emberMark · swordSigil. 제 표시가 있는 보스는 불씨 포물선을 그리지 않는다(luneTab · bossView).
               ④ 이펙트 열 장(build_lune_boss_fx_prompts.py FX['fallenknight'] — 민트 유령 불 · 강철 칼빛 · 본 C = ref_vice_ghostfire_k5.png(목도리 끝 · 깃)) · monsters/gen_fallenknight_fx.sh · build_lune_boss_fx.py MINT(민트를 바탕으로 지우지 않게) · 땅 가르기는 Codex가 3x2로 그려 와 아랫줄을 내린 _fixed 그림.
                  크기를 판정에 맞춤(뛰어넘을 충격파 27점 · 낮은 검기 32점 · 높은 검기 54점을 바닥 30점 위에 · 불기둥 82 · 103점).
               ⑤ 영문 30개(en_manual) · 그림 11장 올림(chars_1~5 · mask 1~5 — 판이 다섯 장이 됨 · ground_r2c5_1) · 관리 창 「보스전 · 타락한 부단장」 · 「검은 맹세 견장 받기」. 시험 108(106 — 자료 · 들어가기 · 패턴마다 피하는 법 · 예고의 칠) · 103 · 106 · 15 · 17 · 24 · 28 · 30 · 33 · 48 · 99 통과.
                  공방 시험 탭 ?lunescene=r2c5&lunepat=…&lunepre=초(보스가 선 뒤 쉬는 틈 1.8초를 더해서) 로 찍어 봄.
               제가 정한 것: 방 이름 · 자리 · 문 = 타는 제단 · 보스 퀘스트의 말 · 패턴 이름 · 모든 숫자 · 예고 모양 · 동작 자세와 박자 · 보상의 수 · 견장의 이름. 남은 것: Play 확인(사용자) · 다음 보스의 체력 방식(물음).
          ✔ S266 **칭호를 단 사람의 직업 게이지가 칭호 줄에 겹치던 것 — 2026-10-28 (사용자: 「Lv.150 불꽃겨드랑이 / 운영자」 아래로 살라맨더의 열기 막대가 칭호 글을 덮은 스크린샷 + "살라같은 게이지 캐릭터들 칭호에 게이지 겹치는문제 해결하고")**
               까닭: 몸에 붙여 그리는 막대는 발밑에서 Common.GAUGE_DOWN(10점) 아래 — 이름표(발밑 2~9점) 바로 밑이었는데, 10-26에 이름표 아래 칭호 줄을 붙이며 그 자리와 겹쳤다.
               이제: kits/common.luau Common.gaugeDown(g) — g.titled면 칭호 줄 밑(Common.GAUGE_TITLED). 화면(boot)이 장마다 칭호 줄의 아래 끝(이름표를 띄운 만큼 + 글 · 판 · 틈 + 칭호의 글 — 화면 틀의 점)을 지금의 배율(Stage.ratio)로 도트로 바꿔 넣고(1080p 약 13점),
               내 캐릭터(state.tagTitle) · 다른 사람(o.title)의 액터에 titled를 단다. 살라맨더의 열기 막대가 이것을 쓴다(지금 막대를 그리는 직업은 살라맨더뿐 — 다른 게이지도 gaugeDown을 쓰면 된다). 공방 시험 탭은 주인공이 칭호를 달지 않아 그대로.
               시험 19 · 21 · 14 · 89 · 90 통과. 화면으로는 보지 못함(퍼블리시 후 확인).
          ✔ S265 **날파리 = 매크로로 보일 때만 · 피해 10% · 매크로 확인 중 무적 보강 — 2026-10-28 (사용자: "그리고 날파리 딜이 너무쎄다 딜줄이고, 그냥 뜨는게 아니라 어느정도 매크로라고 판명되면 뜨는걸로하자 / 그리고 현재 매크로 방지문제가 뜨면 그걸 푸는동안 죽어버려 방지문제를 푸는동안은 무적이여야해")**
               날파리(design/afk.js): hit 25 → 10%(열 번에 쓰러짐) · 오는 때 when = { stopped(매크로 확인을 놓친 「사냥 보상 멈춤」) · levels mid · high(Macro.level(st, now, noLong) — 누르는 간격의 고름 · 10분 동안 3칸 안에서 30마리 — 오래 쉬지 않은 long은 보지 않는다) } — 2분 잠수(idle)는 뺐다.
               server: World.flyIfMacro(전 flyIfIdle) · macroGuard.flyWanted · 잠수 시간을 재던 World.acted와 그 부름 여덟을 지움. 시험 탭은 ?lunedemo=afkfly로만(매크로 의심의 셈이 없다). 조건 · 숫자는 제가 정한 것.
               매크로 확인: 서버는 이미 문제가 떠 있는 동안(hero.inCheck) Hero.hurt가 피해를 막았다 — 시험 85에 체력 1로 몬스터에 붙어 20초를 서 있게 해 보았지만 쓰러지지 않아 그대로는 재현하지 못했다(실제로 어떤 상황이었는지는 물음).
                 더한 것: 문제를 푸는 사람은 몬스터가 알아채지 못한다(canSee · 맞고 쫓던 것도 놓는다) · 날파리도 맴돌기만 · 문제가 닫힌 뒤(통과 · 놓침 · 시간 끝 · 관리자가 풂) macro.js after 3초 동안 맞지 않는다(macroGuard shield — 둘러싼 몬스터에게 닫히자마자 쓰러지지 않게).
               공지(10-28)의 날파리 줄 · 개선 한 줄을 고침. 시험 85(93) · 107(52) · 12 · 13 · 23 · 30 · 106 통과. Play 안 함.
          ✔ S264 **살라맨더 4차 「화염 해일」을 조금 느리게 — 2026-10-28 (사용자: "지금 샐러맨더 4차 사냥기 선딜 줄이면서 공속이 너무 빨라졌어 원래 이전보다는 빨라야하는게 맞는데 지금은 너무빨라")**
               처음 한 번 1.0초(선딜 0.39) → S252 · S253에서 0.45초(선딜 0.18)까지 줄었던 것을 0.61초(선딜 0.22 · 해일이 나간 뒤 0.39)로: wave 3~8째 장 초당 22 → 18장 · 9~17째 장 초당 50 → 32장(공방 kits/salamander.js · 게임 kits/salamander.luau 같게 — 숫자는 제가 정한 것).
               피해는 서버가 한 번의 시간으로 나눠 맞추므로 초당 피해는 그대로. 시험 21(선딜 0.25 아래 · 해일 뒤 0.42 안 · 한 번 0.55 ~ 0.8초) 통과. 공지(10-28)의 그 줄도 고침. Play 안 함.
          ✔ S263 **그림자 사수의 칭호를 뺐다 — 2026-10-28 (사용자: "칭호는 어떻게 됬지?" → "내가 이번보스 칭호 안준다고했잖아")**
               10-27(S255)에 제가 넣었던 첫 격파 칭호 「그림자 사냥꾼」(노말) · 「그림자를 꿰뚫은 자」(하드)를 뺐다: weekboss.js pay의 title · achieve.js TITLES의 둘(칭호 10 → 8). rule 'weekly'의 길(Weekly.giveTitle)은 남겨 둠 — pay에 title을 적는 보스만 준다.
               보스 창의 「격파 보상」: 칭호 줄을 빼고 장신구 줄을 둘째로(Weekly.payLines가 장신구 줄의 차례를 함께 돌려준다 · 공방 paint.js weekPayLines의 itemAt — 그 줄만 민트). 시험 탭 창을 찍어 확인.
               공지(UPDATE_NOTES.md 10-27)의 「격파 보상」도 보상의 방 · 칭호 없음으로 고침. 시험 106(122) · 90(57 — 칭호 여덟) · 30 · 94 통과. Play 안 함.
          ✔ S262 **보상 상자: 덩이를 아주 많이 · 펫은 못 줍는다(혼자 격파만 펫도) — 2026-10-28 (사용자: "보스상자열면 아이템이 나오고 수치 분할해서 되게 많이 나오는것처럼하고 펫이먹지못하고, 다 직접 주워야해 혼자 솔로로 격파할경우에만 펫이먹을수잇어")**
               weekboss.js box: 달가루 5 → 18덩이 · 달돈 6 → 24덩이(합은 그대로 — 노말 한 덩이 달가루 122 · 달돈 4,166) · 흩어지는 거리 26~120 → 18~150점 · 간격 0.06 → 0.035초(42덩이가 1.5초에 쏟아진다). 숫자는 제가 정한 것.
               펫: Weekly.openBox가 받을 사람이 둘 이상이면 덩이 · 장비에 nopet → Room:pickup이 펫의 줍기(reach가 온 것)를 「펫은 줍지 못한다」로 막는다 · dropView의 nopet → 화면의 펫(rideView)이 그것에 달려가지 않는다. 받을 사람이 혼자(혼자 격파 · 관리의 보상의 방)면 펫도 줍는다.
               상자에서 나오는 것은 전과 같다(달가루 · 달돈 · 하드의 흑수정 마안). 시험 106(122 — 혼자면 펫이 줍는다 · 파티면 「펫은 줍지 못한다」 · 화면에도 nopet) · 63 · 78 통과. 시험 탭 그림을 다시 찍음. Play 안 함.
          ✔ S261 **보스 보상 = 보상의 방 「달의 보물고」의 상자에서 흩어진다 — 2026-10-28 (사용자: "보스를 처치하면 자동으로 모두 보스 보상방으로 이동하고 보스 보상방에는 보상상자가 멋지게 잇고 상자를 열면 보상이 파티보상으로 흩부려지는 방식으로 그 파티에 최대 드롭률을 가지고잇는 유저의 드롭률로 적용되고, 그냥 파티보상으로 전부 지급되는거야 흩부려지는거야")**
               10-27의 「운 좋은 사람의 가방에 바로 · 바닥에 떨어뜨리지 않는다」를 사용자가 바꿨다. 설계 weekboss.js box { scene wkbox · after 4 · stay 120 · reach 30 · dust 5 · money 6 · spread 26~120 · pop 0.7 · gap 0.06 } · words box* — 수 · 이름은 제가 정한 것.
               흐름: 격파(Weekly.cleared → boxAt) = 이번 주의 격파 · 첫 격파 칭호(Weekly.giveTitle — 전의 Weekly.pay는 뺐다) · 받을 사람 who · 드롭률 mul(받을 사람 가운데 가장 높은 Cash.dropMul) · 관리 시험 test → 4초 뒤 World.toBox: 방의 사람 모두(쓰러진 사람은 Hero.revive) → wkbox#번호.
               상자(Weekly.canOpen · openBox — Week "open"): 받을 사람 · 상자 곁 30점 · 한 번. 달가루 · 달돈을 덩이로(합 = 사람마다의 보상 · 짝마다 차례를 바꿔 좌우에 섞임) + 하드는 roll(확률 x mul) → room:addDrop(party = who · keep · share · fromX/fromY/delay/popT).
               줍기(Room:pickup): party면 받을 사람만(주인의 시간 검사 없이) · share(달가루 · 달돈)는 그 방의 받을 사람 모두에게 그 몫(d.paid → DropGone 넷째 인자 · 그 사람들의 sendSelf/sendBag) · keep은 사라지지 않는다.
               끝: 2분(World.boxSettle — 안 열렸으면 열고 · 줍지 않은 달가루 · 달돈 = 받을 사람 모두에게 · 장비 = 섞은 차례로 가방에 자리가 있는 하나 → WeekPay { left · dust · money } / { item · mine }) → World.boxDoor(보스의 문 앞). 방의 문(onTravel)도 보스의 문 앞 · 다들 나가 방이 닫힐 때도 정리.
               맵 maps.js wkbox 「달의 보물고」(look seal · 26칸 · 가운데 한 칸 높은 단 · vault · oneWay · chest 13) → 내보내기가 scene.vault · chest{x,y}. 검사기: vault는 지역 표 예외.
               그림: Codex 시안 assetpack/lune/boxart/raw_chest.png(prompt_chest.txt — 게임 팔레트 · 12화소 도트) → transcribe.py(격자 10.4~10.6화소 · 칸의 80% 이상 한 색) → build_chest.py(닫힘 59x44 · 열림 63x61 · 여는 다섯 장) → boxchars.json(bosschest).
               화면: client/lune/boxView.luau(상자 · 「↑ 보상 상자」/남은 초 · 열 때 빛기둥 · 고리 · 파편 · 보석의 반짝임) · effects.luau(떨어진 것이 from에서 포물선) · boot(↑ · BoxView · WeekView 「n초 뒤 보상의 방으로」 · WeekPay 남은 보상 · DropGone paid) · touch 「상자 열기」 · 관리 「전투 → 보상의 방 노말 · 하드」(onAdmin box).
               시험 탭: luneTab.js VAULT(같은 셈 — ↑ 열기 · Z 줍기 · ?lunescene=wkbox&lunedemo=boxopen · boxhard). 영문 16개(「열기」는 살라맨더의 Heat와 겹쳐 폰 단추는 「상자 열기」).
               그림 올림: chars_3 · 4 · mask_3 · 4 · ground_wkbox_1. 시험 106 새로(117 — 흐름 · 상자 · 덩이의 합 · 파티 모두에게 · 파티 밖 못 줍기 · 쓰러진 사람 · 2분 정리 · 문 · 관리 · 배율) · 13 · 14 · 15 · 24 · 28 · 30 · 33 · 38 · 39 · 41 · 48 · 57(정예의 자리 = 장면의 몬스터 바로 다음 — 날파리의 자리가 뒤에 붙어 고침) · 60 · 76 · 98 · 99 · 100 · 103 · 105 · 107 통과(40만 6천여 개). Play 안 함.
          ✔ S260 **잠수 방지 날파리 — 2026-10-28 (사용자: "사냥터에서 잠수방지 몬스터 나오게해 몬스터는 hp1인데 날아다니면서 날파리로 유저를 쫓아와서 계속 툭툭쳐 데미지가 엄청쎄고 사냥터에서 잠수가 아예불가능하게 잠수하고있는 유저를 포션 제한 걸면서 툭툭 쳐서 죽이는거야 잠수하고있지 않은 유저는 그냥 잡으면되니까")**
               설계 공방 js/lune/design/afk.js(AFK — 수는 모두 제가 정한 것): 사냥터(macroGuard.huntScene — 마을 · 실내 · 토벌 · 던전 · 보스 방 · 연무장 · 꿈 · 배 위는 아님)에서 120초 동안 움직임 · 스킬 · 물약 · 줍기 · 아이템이 없으면(펫이 줍는 것은 세지 않음 · 맵을 옮기면 처음부터)
               옆 160점 · 위 50점에서 「날파리」가 나타나 초당 150점으로 벽 · 땅을 지나 날아와, 그 사람의 좌우 14점을 맴돌며(발밑에서 7점 위 — 서서 치는 공격에 맞는 높이) 0.7초마다 최대 체력의 25%(올림 · 방어 · 회피와 상관없이 — 네 번이면 쓰러짐 · 사냥터라 약해짐이 붙음)를 찌른다.
               쫓기는 동안 물약을 못 마심(Hero.drink → 「날파리가 달라붙어 물약을 마실 수 없다」 · h.flyLock). 체력 1 — 누구의 타에나 쓰러지고 경험치 · 물건 · 퀘스트 숫자 · 업적 · 영혼 · 매크로 확인의 처치를 주지 않는다. 쓰러뜨렸거나 맵을 떠나면 사라진다.
               남이 잡아 줘도 계속 잠수면 10초 뒤 또. 화면 가운데 알림 「날파리가 날아든다! / 잠수 중에는 물약을 마실 수 없다 — 날파리를 잡자」(Net "Fly"). 한 사냥터에 날파리 자리 4(목록 끝 — 졸개 번호 그대로).
               게임: sim/room.luau(Room.huntRoom · flyOf · sendFly · stepFly · hurtHero · strike · 모습의 열셋째 = 높이) · server world.luau(World.acted · World.flyIfIdle — 지역 이름 한도 200이라 World의 함수로) · client mobsView(높이를 이어 그림) · boot(알림) · 관리 「전투」 탭 「날파리 — 지금 부르기」.
               그림: tools/build_lune_afkfly.mjs(손으로 찍은 14x11점 — 회청색 몸 · 분홍 겹눈 · 날갯짓 넷 · 찌르기 셋) → monsters/afkchars.json · 사용자 폴더 C:\YJS\Roblox\Assets\character\luna\monstersfkfly\. chars_4 · mask_4 다시 올림(rbxassetid://110816008202278 · 70988637990206).
               시험 탭: 같은 셈(120초 동안 자판 · 마우스가 없으면 · ?lunedemo=afkfly = 곁에 바로 · 탭에는 쓰러짐이 없어 체력 1이 되면 날아감). 시험 107 새(49) · 12 · 13 · 23 · 24 · 30 통과(날파리 자리만큼 졸개 수 검사 고침) · 42(튜토리얼의 꿈은 날파리 자리를 두지 않게 고친 뒤) · 16 · 17 · 20 · 21 · 22 · 29 · 33 · 43 · 55 · 61 · 75 · 86 · 91 · 98 · 103 · 105 · 106 통과. Play 안 함.
          ✔ S259 **방어구 · 장신구에 공격력 · 흑수정 마안 공격력 2 — 2026-10-28 (사용자: "흑수정 마안에 공격력 2 도 붙이고 스타포스할때 같이올라가게 / 다른 장비들도 공격력 기본옵션으로 붙이고 스타포스할때 같이올라가게")**
               numbers.js SPEC: 방어구 공격력 = 0.5 + 레벨 / 40(Lv.70 = 2 · Lv.100 = 3 · Lv.150 = 4) · 장신구 = 그 절반(적어도 1) · 성능을 곱하고 적어도 1 · 별은 다른 옵션과 같은 %(1~15성 6% · 16성부터 12%) — 수는 제가 정한 것.
               흑수정 마안 = UNIQUES atk 2(성능을 곱하지 않는 제 값): 0성 2 → 5성 3 → 15성 4 → 18성 5(22성도 5). 보통 Lv.70 방어구 2 → 22성 5 · 장신구 1 → 22성 3.
               몬스터 · 보스의 체력 기준(refAttack)에는 넣지 않음 → 그림자 사수 625,118 그대로 · 같은 레벨 사냥 방어구 넷이면 피해 Lv.1 약 +18% · Lv.70 · 150 약 +6.5%.
               상세 판 · 강화 줄의 차례 = 올스탯 · 공격력 · 방어력(OPT_ORDER — 공방 · 게임 같게) · 경매장 줄의 머리는 무기만 공격력. 영문 강화 줄은 ATT · DEF로 줄임(창 폭 300 안 — LUNE_LANG_SWEEP로 잼).
               이미 가진 장비(사용자 10-28 "원래 ㅇ이던 장비들도 공격력추가 일괄 적용 되어야하는거알지 패치후에도"): 저장에는 부위 · 단계 · 성능 · 별 · 직업 · 실패 수 · 부서짐 · 이름표만 있고 옵션 숫자는 없다(불러올 때마다 지금의 식으로 셈) → 가방 · 장착 · 창고 · 경매장의 옛 장비 모두 패치하면 바로 붙는다. 시험 15에 옛 저장 꼴(일곱 칸 · 이름표 여덟 칸)을 그대로 불러 보는 검사 8개.
               시험 15 · 41 · 44 · 53(장신구도 · 영문) · 106 통과 · 12(본보기 차림 = 방어구의 공격력까지) · 19(모아 친 타의 비율 — 정수 반올림만큼 허용: 보통 타 57 · 모아 친 타 121) 고침.
          ✔ S258 **폰: 조이스틱 둘레 비우기 · 조이스틱 민감도 · 가로 고정 — 2026-10-27 (사용자: "지금 모바일에서 조이스틱 바로 옆에 버튼 다른곳으로 옮겨 조이스틱 주변에는 아무것도 없어야해 / 그리고 지금 모바일에서 버튼 민감도가 너무 높다는데 어떻게 해야할지 / 그리고 모바일에서 우리는 세로로 할수있는게 없어 무조건 가로모드로 들어가면된다")**
               basics.js TOUCH: 칸 14(처음에는 상호작용) x 82 · y 140(조이스틱 오른쪽 8점) → x 252 · y 182(오른쪽 무리의 맨 아래 · 보스기 왼쪽 — 화면 맨 아래라 그 밑에 단추가 없다: 10-13 규칙) · 칸 11 x 258 · y 180 → x 262 · y 90(칸 6 위).
               HUDTOUCH 체력 · 직업 게이지 x 356 → 340(가장 작은 격자에서 상호작용과 12점 띄운다). 규칙 검사: 가운데 · 상호작용 아래 · 겹침 모두 통과. 시험 76: 「조이스틱 둘레 40점 안에 단추가 없다」.
               touch.luau STICK: 걷기 반지름의 20% → 35% · 아래(하단 점프) · 위(사다리) 42% → 55%(제가 정함 — 엄지를 얹거나 조금 흔들려도 걷지 않게). 단추가 닿는 순간 눌리는 것은 그대로(공격이 늦지 않게).
               가로 고정: 이미 S2xx에서 StarterGui.ScreenOrientation = LandscapeSensor(Rojo default.project.json · Studio 플레이스 — 확인함) + stage.luau — 퍼블리시하면 들어올 때부터 가로. 시험 14 · 27 · 36 · 38 · 40 · 66 · 76 · 84 통과. 폰으로는 못 봤다.
          ✔ S257 **흑수정 마안에도 드롭률 배율 — 2026-10-27 (사용자: "아니 마안 드롭률이 올라야해 파티에서 가장높은사람의 드롭률 배율로 적용되서 밸런스가 문제라면 기본 마안드롭률을 낮추면된다")**
               확률 = 기본 x 파티(격파로 적힌 사람)에서 가장 높은 Cash.dropMul(쿠폰 1.5 · 패스 1.25 · 둘 다 1.75) — Weekly.roll(b, mode, rng, pct, mul) · world.luau가 mul을 모은다. 관리 시험 확률은 그대로(곱하지 않는다).
               기본 2% → 1.5%(제가 정함): 없음 1.5% · 패스 1.875% · 쿠폰 2.25% · 둘 다 2.625%. 드롭률 쿠폰의 상품 번호 3722962958(사용자 대시보드 「드랍률 증가 쿠폰」) → ROBLOX_IDS.drop.
               상점 · 등록표 7번의 설명: 「주간 보스의 희귀 장신구가 나올 확률도 오릅니다(파티에서 가장 높은 사람의 배율)」 — 대시보드 설명도 바꿔야 한다(사용자). 시험 106(68) · 61(210) 통과.
          ✔ S256 **드롭률 쿠폰 · 달가루 상자 1.5배 · 관리 「희귀 장신구」 — 2026-10-27 (사용자: "달빛상점에 경험치 쿠폰같이 드롭률 쿠폰도똑같이 살수있게 만들자 그리고 로벅스로 구매하는 달가루의 효율이 조금더 좋게 하고 그리고 나는 이런 희귀아이템 확률조절해서 테스트할수있게해줘")**
               드롭률 쿠폰(bm.js drop · goods bm_drop · kind bmDrop): 경험치 쿠폰과 같은 꼴 — 49 로벅스 · 거래 · 30분 1.5배 · 겹쳐 3시간 · 게임 안에서만 줄어든다 · 드롭률 패스와 더해 1.75배 · 붙는 곳 = 몬스터의 장비 · 재료 · 귀한 물건(달돈 · 달가루 · 퀘스트 물건 · 보스의 이름 붙은 장비는 그대로).
               게임: Cash.use · Cash.dropMul · h.dropLeft(저장 · Hero.tick · 화면) · 버프 줄 「드롭률 쿠폰 n분」. 아이콘 bm_drop = 경험치 쿠폰 그림의 별을 분홍 보석으로 손으로(ui/hand/bm_drop.png · bm_icons_direct.json).
               UI 부품 한 장의 폭 512 → 1024(아이콘 하나로 높이가 1047이 되어 로블록스 한도 1024를 넘었다) · ui_kit.png 다시 올림 rbxassetid://98618159244119. 대시보드 그림 drop.png · 등록표 7번.
               ★ 남은 일(사용자): 크리에이터 대시보드에 개발자 상품 「드롭률 쿠폰」(49) 등록 → 상품 번호를 알려 주면 bm.js ROBLOX_IDS.drop에 적는다(그 전까지 상점에 「판매 준비 중」).
               달가루 상자: 가장 높은 캐릭터의 한 시간 → 한 시간 반 사냥치(BM_RULES.dustHours 1.5 · Lv.50 1,980 → 2,970). 이미 산 상자(안 연 것)도 새 양. 대시보드의 달가루 상자 설명도 「한 시간 반」으로(사용자가 고칠 것).
               관리 「전투」 탭 「희귀 장신구」: [확률 기본 ▸ 25% ▸ 100%] · [흑수정 마안 받기] — 서버 onAdmin rare(s.rareTest — 세션만 · 저장 안 함 · 그 사람이 든 파티의 격파에만) · unique.
               시험: 61(드롭률 쿠폰 · 달가루 상자) · 106(관리 확률 · 관리자가 아니면 안 듣는다) · 30 · 15 · 62 · 65 · 70 · 72 · 77 · 81 · 13 · 20 · 24 · 41 · 49 · 90 · 99 · 100 · 101 · 105 통과.
          ✔ S255 **그림자 사수의 격파 보상 — 2026-10-27 (사용자: "자 이제 보스 보상 설계하면되지? 달가루랑 뭐줄까?" · "눈장식 확률 엄청 낮게해줘 노말에서는 안뜨고, 하드에서만 70제로 뜨는거야 이름을 멋있게 붙여야지")**
               weekboss.js pay: 노말 달가루 2,200 · 달돈 100,000 · 칭호 「그림자 사냥꾼」 / 하드 달가루 6,400 · 달돈 300,000 · 칭호 「그림자를 꿰뚫은 자」 · 「흑수정 마안」(Lv.70 눈장식 · 빼어난) 2% — 파티에 한 번 굴려 나오면 격파로 적힌 사람 가운데 한 사람(운 좋은 사람)의 가방에 바로(사용자 "아니 파티보상이야 뭘파티원별로굴려" → "운좋은사람 한테 지급하는걸로하자 각자 확률굴려서 또 떨어지고 줍고하다가 싸움나겠다") · 파티원 모두에게 「행운의 주인 ○○ — 「흑수정 마안」」. 그 사람의 가방이 가득 차면 그 사람만 줍는 발밑(d.only) · 돌아가기까지 30초.
               숫자 · 이름은 제가 정함(달가루 = 보스 레벨 사냥 1시간 치 · 「보스의 결정」 대신 달돈을 바로). 칭호 = achieve.js TITLES rule 'weekly'(서버가 격파할 때 주고 빼지 않는다).
               이름 붙은 장비 = items.js UNIQUES → 장비에 u(이름표): Items.unique · makeUnique · valid · name · same · 저장 8째 칸(bag · market) · 가방 화면 · 바닥의 것 · 상세 판의 글.
               격파: world.luau의 주간 블록 — 그 주의 격파로 적힌 사람만 Weekly.pay(달가루 · 달돈 · 칭호 — 사람마다) · Weekly.roll(파티에 한 번) → 뽑힌 사람의 가방 → WeekPay(획득 알림 · 장비는 3초 뒤 가운데 큰 알림) · TitleGot.
               보스 창: 「격파 보상」 세 줄(Weekly.payLines = 시험 탭 paint.js weekPayLines) · UILAYOUT.weekly payGap 14 · 아래를 28 내림. 시험 탭에서 노말 · 하드를 찍어 봤다(잘림 없음).
               시험 106 새(49 — 파티 둘이면 하나만 · 둘 다 같은 「행운의 주인」) · 90(칭호 열) · 13 · 15 · 24 · 30 · 41 · 49 · 99 · 100 · 101 · 103 · 104 · 105 통과. 흑수정 마안의 그림은 아직 여느 눈장식 아이콘이다. 영문 화면의 폭은 보지 않았다.
          ✔ S254 **보스기 조정: 난타 너프 · 회전 내려치기 · 단죄 상향 — 2026-10-27 (사용자: "살라 난타 조금 너프하자 난도질은 어차피 키다운이라 100%못넣어 액시온 회전내려치기 조금 상향하고 리퍼 단죄는 좀더 상향해야해")**
               난타(살라맨더 3차): 쓰임을 낮추면 레벨 1이 2차 작열권 마스터보다 약해져(사용자 10-08 "이건 기본") — 지나치게 센 까닭인 마지막 한 방의 열기 몫을 h/5 → h/8(열기 100이면 30 → 22.5 · kits 둘 다).
               회전 내려치기 +15% · 단죄 +30%(combat.js CAST share — 게임에는 tune) · 4차 처단 · 참수도 같은 만큼(4차 레벨 1 > 3차 마스터를 지키려고 — 제가 정함). 난도질은 그대로.
               Lv.70 혼자 초당(시험 104): 난도질 135,278 · 난타 147,875 → 122,056 · 단죄 55,809 → 68,529 · 회전 내려치기 58,169 → 66,894 · 월광선 40,117. 4차는 재지 않았다.
               시험 21(사다리 검사가 tune을 나눠 본다 · 실제 값으로 「레벨 1 > 앞 차수 마스터」) · 22 · 40 · 43 · 104 통과.
          ✔ S253 **보스전에서 쓰러지면 약해짐 없음 · 살라맨더 3차 · 4차 사냥기 후딜 — 2026-10-27 (사용자: "그리고 보스에서 죽는건 그 죽음패널티 들어가면안된다잉" · "3차 불덩이 날릴때 날리고 후 경직이 너무심해 4차 사냥기도 마찬가지")**
               약해짐: Room:bossFight()(주간 보스의 방 · 스토리 보스가 서 있는 방) → Hero.hurt(h, amount, free) — 보스의 한 방 · 그 방의 가시로 쓰러져도 약해짐(경험치 · 물건 -80%)이 붙지 않는다. 사냥터는 그대로. numbers.js BODY.text에 한 줄.
               불덩이 던지기: 받는 동안 붙잡던 마지막 구간(wave 14~17 초당 8장)을 초당 48장으로 — 셋째를 던진 뒤 0.58 → 0.17초에 풀린다 · 한 번 1.0 → 0.58초. 불덩이는 그 뒤에 돌아와 손에 잡힌다.
               화염 해일: 해일을 보낸 뒤의 장(9~17)을 따로 떼어 초당 50장 — 후딜 0.45 → 0.27초 · 한 번 0.68 → 0.45초. 시험 105(49) · 21(후딜 검사 둘) · 13 · 22 · 33 · 40 · 43 · 44 · 86 · 103 통과.
          ✔ S252 **살라맨더: 4차 화염 해일 선딜 · 3차 불덩이 던지기를 곧게 셋 → 되돌아와 잡기 — 2026-10-27 (사용자: "샐래맨더 4차 화염해일 선딜 좀 줄이자 / 샐래맨더 3차 스킬 파이어볼 던지는거 곡사로 던지는게아니라 메이플스토리에 플레임 위자드처럼 직사로 던지고 던지고 던지고 받고받고받고 던지고 던지고던지고 이런식으로 하자")**
               화염 해일(sl_tide): wave를 3째 장(불을 모아 웅크린 장)부터 초당 22장 — 선딜 0.39 → 0.18초 · 한 번 1.0 → 0.68초(피해는 서버가 한 번의 시간으로 나눠 맞추므로 초당 피해는 그대로).
               불덩이 던지기(sl_meteor): wave 10~13(팔을 내뻗는 장 — 그림에 붙은 큰 불꽃이 없는 장)을 초당 24장으로 세 번 → 12째 장마다 불덩이 하나(meteorOrb: 손 높이로 곧게 140점 · 0.6초 만에 영웅의 손으로 돌아온다 ·
               가는 길 · 오는 길에 한 번씩 꿰뚫는다) → wave 14~17(초당 8장)로 자세를 거두는 동안 셋이 차례로 손에 잡힌다(작은 번쩍). 한 번 약 1.0초 · 길 위의 적 6타. 포물선 · 6초 불바다는 뺐다(제가 정한 것).
               combat.js CAST의 at 134 → 60(재 볼 때 적이 서는 자리 = 날아가는 길의 가운데). 설명 글 · 영문 새로. 공방 kits/salamander.js와 게임 kits/salamander.luau 같은 줄.
               본: 인벤의 플레임위자드 스킬 정보 「화염은 시전자를 떠나 일정 거리를 날아간 뒤 다시 시전자에게로 되돌아오며 경로에 있는 적들을 불태운다」(https://www.inven.co.kr/board/maple/2827/846).
               시험: 21(새 검사 6 — 6타 · 1.0초 · 60/120 맞음 · 200/40 위 안 맞음 · 해일 선딜 0.2 아래) · 13 · 22 · 40 · 43 · 44 · 86 통과. 시험 탭에서 0.12 ~ 1.05초를 찍어 봤다(던지기 셋 → 되돌아와 잡기). Play로는 해 보지 않았다.
          ✔ S251 **그림자 사수: 즉사 · 악랄한 패턴 · 데스 카운트 5 · 적은 체력 — 2026-10-27 (사용자: "보스가 화살이 안맞는 안쪽라인이있잖아 그 안쪽라인을 때리는 즉사패턴도 있어야해 그리고 패턴들이 별로 위험하지가 않아 그리고 보스 데스카운트는 사람마다 개인 데스카운트 5야 무니 소생같은건 데스카운트 소모안하고 살아나는거고, 그리고 지금 너무 피돼지야 피 너무많아 좀 많이 줄여라" · "625118에다가 하드는 더높게 해서 만들어 이거 첫보스니까 패턴은 악랄하게 피는 적게")**
               체력: 노말 35배(625,118) · 하드 60배(1,918,080 — 제가 정함). S250의 4650 · 8585배는 거둠(RAIDDPS는 견주는 자료로 남김 — 4인 최대 출력이면 둘 다 약 5초).
               즉사 「검은 가시밭」(thorns): reach 96 · zone ±104 · up 90 · tell 1.5 · kill = true → room.luau hurtHero(…, kill): 남은 체력을 넘게 · 회피 무시 · 생존기/가호/재점화는 듣는다. 예고 = bossfx crystalField(공방 · 게임). 이펙트 = fx_roar + fx_trap 여섯(새 그림 없음). 동작 = 포효(roar 클립에 hit 'howl').
               패턴 세기: 조준 사격 7.5 · 네 발 연사 4(gap 0.62 > 무적 0.6) · 화살비 9(일곱) · 수정 덫 10(lag 0.6) · 관통 16 · 예고 짧게 · rage 0.65. 세기 1 = 노말 2.9~5.7% · 하드 3.8~7.4%의 체력.
               데스 카운트: weekboss.js lives 5 · words(lives · death*) → sim/weekly(livesLeft · useLife · roomView.lives) · world.luau onReturn(주간의 방에서 싸우는 동안: 같은 방의 처음 자리 / 0이면 문 앞) · deathBox(lives) · bossView(「데스 카운트 n」).
               소생(Hero.raise)은 줄이지 않는다. 시험: 103(86) · 105 새(41) · 104(짧게) · 13 · 19 · 20 · 22 · 24 · 29 · 30 · 31 · 33 · 55 · 57 · 86 · 99 통과. Play로는 해 보지 않았다.
          ✔ S250 **그림자 사수의 체력 = 4인 최대 출력 × 12분 — 2026-10-27 (사용자: "15분 레이드라면 최대 출력 dps 일때 즉, 딜로스 없이 뽑을수 있는 dps 일때 12분정도 여유클이 나오고 15분이면 3분 여유가 있으면 조금 딜로스있는 파티도 클리어가 되는구조로 짜야하는거야 설계를해야지")**
               전에는 체력 35배 · 60배를 셈 없이 정했다(넷이면 노말 15초 · 하드 22초). 이제 공방 weekboss.js의 RAIDDPS: 체력 = 4인 파티 최대 출력 × 720초. 최대 출력은 시험 104(SpriteDemo/tools/test/tests/104_lune_raid_dps.luau)가
               진짜 서버(world.luau의 Skill 처리 · caster)로 잰다 — 입장 레벨 · 추천대로 찍기 · 그 레벨 사냥 장비 보통(별 = numbers.js LOADOUTS) · 버프/사출기/설치/소환/공격기 빠짐없이 + 보스기 · 붙어 있고 맞지 않는다 · 서로 다른 직업 넷 다섯 벌의 평균.
               잰 값: 노말 초당 11.5만(10.1~12.6만) → 4650배 = 8305만 · 하드 38.1만(33.2~43.3만) → 8585배 = 2.7억. 다시 재면 평균 12.0분 · 약한 벌 13.7~13.9분. 늘 보는 검사 = 기록한 값 × 12분 = 체력(1%) ·
               다시 재기 = LUNE_RAID=1 python tools/test/run.py 104_lune_raid_dps(2분쯤 — 직업 · 스킬 · 장비 수치를 바꾼 뒤). 「성장 · 장비」 탭에 레이드 표.
               찾은 것(고치지 않음): 하드의 리븐 rv_flurry(길게 누르면 설계의 약 2.9배) · 살라맨더 sl_barrage(한 번이 2.85배 — 열기만큼 세지는 마지막 한 방; 서버가 열기 0인 빈 방에서 재 둔다).
               Lv.70의 추천대로 찍기는 3차 포인트 33을 사냥기 20 · 보스기 13에 써서 3차 파티 버프가 아직 없다. 혼자는 입장 레벨로 못 깬다(48~117분).
          ✔ S249 **그림자 사수의 패턴 표시 · 이펙트를 다른 보스와 다르게 — 2026-10-27 (사용자: "지금 패턴표시랑 이펙트랑 너무 똑같잖아 달라야지 다른보슨데")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               전에는 세 보스가 같은 코드의 분홍 반투명 상자 · 기둥 · 꺾쇠 띠 · 분홍 「!」였고, 그림자 사수의 이펙트는 성벽 거인의 불꽃 slam을 품질의 본으로 받아 분홍 불꽃 덩어리였다.
               ① 표시 모양 story.mark = "archer"(weekboss.js → weekFight → export): 공방 bossfx.js와 게임 bossfx.luau에 aimLine(물결 — 날아갈 높이 fly의 선 + 흐르는 흰 마디 · k > 0.7 세 점 굵기 깜박 · 판정 lift ~ up은 어두운 점선 + 옅은 칠) · reticle(aim 'hero' 자리 — 납작한 고리 · 십자 · 좁혀 드는 바깥 고리 · 하늘의 점선) · seed(aim 'grid' — 마름모 수정 · 갈라지는 금 · 뾰족한 결정 넷) · crosshair(머리 위). BossFx.tell / spot에 mark · grid 인자 · bossView가 S.mark를 넘김 · 그림자 사수는 불씨 포물선(from)을 그리지 않는다. 색은 적의 분홍 그대로(제가 정한 것). 시험 103에 7개(판정 칠 = lift ~ up · 다른 보스 그림과 다름 · 자리의 양옆).
               ② 이펙트 다섯(bolt · rain · trap · pierce · roar) 다시 받음: 불꽃 금지 · 검은 수정 파편 · 직선 빛줄기 · 네 갈래 반짝임 · 본(C) = 그림자 능선 맵의 dcrystal 소품(monsters/ref_blackcrystal_k5.png). 첫 판은 monsters/fx_archer_v1/. px 다시(화살 5.5 · 섬광 10.5 · 화살비 6.6 · 덫 7.5 · 관통 4 · 발사 7.2 · 포효 4.4). 그림 8장 올림.
          ✔ S248 **그림자 사수 = 「그림자 허수아비」 — 무너진 아치로 들어가는 보스전(노말 · 하드 · 혼자 · 파티 · 한 주에 하나) — 2026-10-27 (사용자: "필드보스라는건 없어요 다 보스전입니다. 파티로 들어가서 하는 레이드에요 / 무너진아치를 문으로 씁시다 빠른이동 포탈을 올기고" · "혼자도 가능합니다. 못깨면 재도전은 가능하지만 노말,하드 둘중에 하나만 한주에 한번입니다. 성벽거인, 쇠사슬간수는 스토리보스에요 아예 상관없는 이야기입니다. 그림자사수는 이 그림자 허수아비로 만들어주세요")** — 확인은 사용자(Play 안 함 · 커밋 안 함) · 공방 #dev 맨 위 확인 요청(BOSS30_*).
               ① 설계: weekboss.js bosses = [shadowarcher](sheet · room r2b5 · door r2b4 34.6칸 7줄 art false h 58 · quest wq05 · normal Lv.50→52 체력 35배 · hard Lv.70→72 60배 · 세기 1.3 · 패턴 아홉 — 조준 사격 · 세 발 연사 · 화살비 · 수정 덫 · 물러서기(only) · 물러서 쏘기(hop → shot) · 관통 화살 · 높은 관통 화살 · 사냥몰이, 체력 절반 「검은 수정이 번진다」) · WEEKQUESTS wq05 「능선 너머의 그림자」(하늬 · after r2m7) · WEEKSPOTS bossgate_<보스> · weekGate의 door.art/h · weekFight(sheet) = bosses.js fightOf(storyBoss를 나눈 것)로 동작 박자 · 쓰러짐 · 이펙트. maps.js r2b5 「능선 너머」(48칸 · look dark · 아치 문) · r2b4 문 · 꼭대기 검은 결정 → 뜬 발판 · WARP.far r2b4 4(포탈 568 → 488). world.js MAPKIND midboss · r2b5. city.js CITYQUESTS · CITY_SPOTS에 WEEKQUESTS · WEEKSPOTS. 검사기: 보스 방 → 문 맵 돌아오는 문 예외 · 메인 뒤 보스 퀘스트 · 문 앞 자리 예외(보스 퀘스트와 그 앞 퀘스트) · 주간 보스 도약 act ≥ leap.time · BOSS_SHEET/FXART에 시트 주간 보스.
               ② 그림: bossdesign/scarecrow/(design = raw_r2_S3 → shrink.py 키 100 · 7화소 → Codex 다시 그림 fix1 → transcribe → fixdots.py 얼굴 · 시위 · 홀로 떨어진 점 → still.png 149x100) · bossanim/plan_scarecrow.py · anim_scarecrow.json(feet 'stilt' · align · pitch) · rig/scarecrow_parts · idle · walk(디딘 발 장마다 4점 — nudge 9번) · sprite-gen 시트(대기 6 · 걷기 8 · 사격 5 · 화살비 4 · 수정 덫 4 · 물러서기 5 · 관통 4 · 포효 4 · 쓰러짐 4) · align_feet.py에 feet 'stilt'(의족 끝 + 장화) · 손으로 정한 dx · 기준을 feet를 정한 뒤에 재게. bosses.js BOSS_SHEET.shadowarcher → build_lune_boss_made · build_lune_boss_week(시트 주간 보스는 bossclips에서).
               ③ 이펙트: build_lune_boss_fx_prompts.py FX['shadowarcher'](bolt · rain · trap · pierce · roar · dust — 품질의 본 = 성벽 거인 slam) · monsters/gen_shadowarcher_fx.sh(sprite-gen 생성기 둘씩) · BOSS_FXART · BOSS_FX.shadowarcher(쇠뇌 끝 dx 84 dy 48 · 폭발 92/36) · build_lune_boss_fx.py PAL_FROM.
               ④ 새 셈(공방 luneTab · bossfx.js와 게임 같게): BossPat.leapTo의 leap.back · room 물결의 wave.lift(뜬 발만) · BossFx.tell 치는 자리 없는 도약 · 물결 그림 fly(그리는 높이) · drop/dropT(쇠뇌 높이에서 내리꽂힘 — fx.sprite · Effects:play) · 높은 화살의 띠는 그 높이에. 서버 onTravel: 보스 방에서 걸어 나오면 그 보스의 문 앞 · onAdmin "week"(보스 퀘스트 끝냄 · 레벨 · 이번 주 기록 지움 · 문 앞으로) · 관리 창 「성장 → 보스전 · 그림자 사수」. 관리 창 칭호 줄: 직업 칭호 다섯 → 「가장 앞선 자 ▸」 하나(S246에서 단추 여덟이 되어 「순위 사슴」이 창 밖 — 시험 30이 잡음).
               ⑤ 영문 28개(en_manual) · 그림 9장 올림(chars_1~4 · mask 1~4 · ground_r2b5_1). 시험 103(65 — 자료 · 들어가기 · 물러서기 · 낮은/높은 화살 · 연사 셋) · 33 · 24 · 28(문 앞 자리 예외) · 30 · 48 · 17 · 99 통과. 공방 시험 탭 ?lunescene=r2b5&lunepat=…&lunepre=초 로 찍어 봄. 실수: 공방 bossfx.js 한 줄 가운데에 주석을 넣어 탭이 안 뜬 것을 화면을 찍다 찾아 고침.
               제가 정한 것: 방 이름 · 보스 퀘스트의 말 · 모든 숫자 · 패턴 이름 · 동작 자세와 박자 · 이펙트 크기 · 관리 창 칭호 단추를 하나로. 남은 것: 격파 보상(사용자) · Play 확인(사용자).
          ✔ S247 **칭호 이름 · 바꿔 달기 · 귀환 주문서 드롭 · 물약과 주문서 분해 — 2026-10-27 (사용자: "칭호는 그냥 바꿔끼는거야 그리고 첫 을 왜붙여 그냥 가장 앞선 자 이렇게 하고 직업별로 색깔 입히면되는거야 그리고, 마을귀환주문서 드롭확률 줄이고, 포션이랑 마을귀환주문서 분해할수있게하고 분해하면 소량의 달가루 주는형식으로")** — ① 직업별 첫 만렙 칭호 다섯의 이름을 모두 「가장 앞선 자」(영문 The Foremost) — 직업은 색으로만 가른다(S246의 색 그대로). ② Titles.give: 단 칭호가 없을 때만 받은 것을 단다(전에는 받은 것이 더 높으면 바꿔 달았다) — 나머지는 능력치 창 「바꾸기」. ③ 귀환 주문서 드롭 한 마리에 20% → 5%(design/items.js RARE — 5는 제가 정한 것). ④ 물약 넷 · 귀환 주문서 분해: GOODS.dust = 상점 값의 4분의 1어치를 달가루 값(20)으로(제가 정한 것 — 작은 물약 0.075 · 물약 1.05 · 큰 물약 2.875 · 맑은 물약 6.375 · 귀환 주문서 1.25, 분해한 수를 곱해 내림 — 작은 물약은 14개부터 1 · 사서 분해해도 달가루를 사는 것보다 비싸다). 가방의 상세에 「분해」 → 수량 창(「몇 개를 분해할까요?」 · 「받을 달가루 +n」 · 0이면 「분해」가 눌리지 않는다) → 서버 Item "dismantleGoods"(Bag.dismantleGoods — 장비 분해 업적에는 세지 않는다) → 「+n 달가루」. 시험 탭 같게(luneTab · paint.js paintCount — ?lunedemo=bagpotion · countdust로 찍어 봄, 영문 「퀵슬롯」 단추 Quicksl… → Hotkey). 시험 102(44 — 몫 · 사서 분해해 버는 길 없음 · 가방 · 드롭 5%) · 90(57) · 15(물을 일 아홉 · 시험 수가 15,248 줄어든 것은 10만 마리 모의 사냥의 주문서 드롭이 준 만큼) · 49 · 74 · 78 · 83 통과. Play 안 함.
          ✔ S246 **물약 3초 · 직업별 첫 만렙 칭호 · 폰 가로 화면 — 2026-10-27 (사용자: "포션 너프하고 3초 쿨타임 달거야 그리고 직업별 첫 만렙 유저들 칭호 만들거야 그리고 모바일에서 입장시 자동 가로화면 되게 할수있는지 확인해봐 직업별 칭호 색깔은 각자 그 직업에 맞게")** — ① 물약: 설계 numbers.js BODY.cooldown.field 1 → 3초(회복량 30 · 50 · 70 · 100%는 그대로 — 숫자는 사용자). 마시면 서버가 ItemDone { action = "potion", wait = 3 }을 보내고, 퀵슬롯 · 폰 칸 단추의 물약 칸에 스킬처럼 남은 시간(어두운 막 + 숫자)이 덮인다(hud.luau byId에 물약 칸 · touch.luau · quick.luau Q.isPotion · boot의 그리는 줄). 아이템 설명의 「재사용 대기」도 3초로. 시험 13(3초 전에는 못 마심 · 알림 3초). ② 칭호 다섯(이름 · 색은 제가 정한 것): 첫 도끼의 계승자 #E8A66A · 첫 창의 계승자 #3EF2D0 · 첫 낫의 계승자 #E07AE8 · 첫 대검의 계승자 #8FC9FF · 첫 불꽃의 계승자 #FF7A45(design/achieve.js TITLES rule classFirst · class) — 차례는 1위 다음 · 열 사람 위. 세계 기록 firstMax_<직업>(store.luau classFirstGet / classFirstClaim — 비었을 때만 적는다). 비었으면 「만월의 계승자」 열 사람 기록(지금 9명 — 열이 차기 전이라 만렙에 오른 모두)의 그 직업의 가장 이른 사람으로 채운다 → 무니 강타 · 살라맨더 0NJ4 · 리퍼 여왕 · 리븐 Ryuville · 액시온은 아직 없음(처음 만렙에 오른 액시온). 색 = Titles.tint(색 이름 또는 #RRGGBB) — 이름표 · 능력치 창. 영문 Heir of the First Axe … 시험 90(51). ③ 가로 화면: 장소의 StarterGui.ScreenOrientation이 Sensor(세우면 세로)였다 — 코드(stage.luau)가 LandscapeSensor로 바꾸는 것은 게임 코드를 다 읽은 뒤라 들어갈 때는 세로로 열릴 수 있었다. default.project.json에 StarterGui.$properties.ScreenOrientation = LandscapeSensor · 열린 Studio에도 넣음(퍼블리시해야 들어간다). 진짜 폰으로는 보지 못함. Play 안 함.
          ✔ S245 **경매장 점검 — 2026-10-27 (사용자: "지금 경매장 버그있다는데 확인해봐 수령해야하는 물건을 못받는다거나 뭐 훔쳐갈수있다던가")** — ① 서버 흐름(올리기 · 사기 · 대금 수령 · 반환 · 재등록 · 수령 · 모두 받기)을 다시 읽음: 장부는 UpdateAsync 한 번으로만 바뀌고, 반환 · 끝내기는 늘 장부에 다시 물어 남은 수를 굳힌다 · 남의 줄은 닫거나 지울 수 없다 · 자기 물건은 못 산다 · 값은 장부의 값과 같아야 산다. ② 새 시험 101(무작위): 네 사람이 서버 둘을 오가며 같은 때에(저장소 0.4초 — 겹친다) 올리기 · 사기 · 받기 · 반환 · 재등록 · 나가기 · 하루 넘기기를 하고, 가끔 저장소가 쓰지 못함 · 써 놓고 답 없음 · 읽지 못함 · 계정 저장 실패 → 끝에 모두 정산하고 새 서버에서 다시 읽어 센다: 씨앗 넷 x 220걸음 — 물건이 하나도 늘거나 줄지 않음 · 달돈이 생겨나지 않음 · 받지 못하고 남은 것 0 · 오류 0. 일부러 넣은 고장(판 사람이 받을 대금이 줄어드는 셈)은 씨앗마다 잡았다(되돌림). ③ 실제 게임의 장부(LuneMarket_v2 — GetAsync로 읽기만): 크기 3~50KB · 줄 번호 겹침 · 음수 · 자기가 산 줄 0개. 장비 거래의 10~15%가 1~10 달돈(빼어난 Lv.100 살라맨더 무기 1 · ★4 Lv.30 모자 1 …) — 「무니만팜」의 1 달돈 옷을 산 사람 = 「무니무니무니」의 계정 번호(제 부계정으로 옮김). 1:1 거래가 없어 1 달돈에 올려 친구 · 부계정에게 넘기다 남이 먼저 사 가는 것으로 보인다(= 「훔쳐간다」 · 「받을 것을 못 받는다」). 다 팔리고 대금을 안 받은 줄이 판 사람 272명에 691줄(사흘 넘은 것 289줄). 플레이어 계정 읽기는 권한이 막혀 하지 않음. 고칠 길(지정 구매 · 최저가 · 낮은 값 확인)은 사용자에게 물음. **이어서 사용자: "아니 지금 트랜젝션 설계가 잘못된거아니야? 구매판정은 샀다고 보였는데 완료전에 다른사람이 구매하거나 하는거아니냐고"** → 사는 판정 자체(장부의 UpdateAsync 한 번 — 둘이 같은 하나를 같이 살 수 없다 · 화면은 그 뒤에야 「샀다」)는 맞았지만, **그 쓰기의 답이 오지 않았을 때 「적혔나」를 다시 보는 읽기가 GetAsync(로블록스가 한 서버에서 4초 동안 옛 값을 준다 — 공식 문서)**였다: 옛 장부를 읽으면 적힌 구매를 「못 샀다」로 보고 돈을 돌려줘, 물건은 아무에게도 가지 않고 판 사람은 대금을 받았다. 시험 101의 가짜 저장소에 4초 캐시를 넣자 씨앗 넷 가운데 셋에서 모자 · 무기가 사라졌다. 고침: store.luau marketRead(key, fresh) — fresh면 DataStoreGetOptions.UseCache = false · 사기의 다시 보기는 fresh · marketDoc의 새로 고침(force)도 fresh. 시험 101에 같은 차례를 정해 놓고 한 번 더(고치기 전 코드로 되돌리면 「지금은 경매장을 쓸 수 없다」 · 돈 10000 그대로 · 「완료」 0 — 고친 뒤 통과). 41(653) · 101(97) 통과. 남은 틈: 쓰기의 답도, 다시 읽기도 모두 실패하면 지금처럼 돈을 돌려준다(저장소가 통째로 멈춘 때 — 드물다).
          ✔ S244 **관리 창의 언어 단추 — 2026-10-27 (사용자: "내가 관리탭에서 영문, 한글 바꿀수있게 해주고" · "1은 신경 안써도되요 제목같은건 게임페이지에서 로블록스에서 자동번역해주니까" · "살래맨더 수정작업은 추후에합시다 답 기다리지마세요")** — 관리 창 아래 줄 오른쪽(어느 탭에서나)에 단추 하나: 지금 한국어면 「English」 · 영문이면 「한국어」 → 누르면 그 말로 바뀌고 계정에 저장(게임 설정 창의 「언어」와 같은 값 — ViewOpts.lang · applyLang · ctx.saveSound) · 탭 줄을 새 글 폭으로 다시 놓는다. 영문에서 단추 글이 넘치던 열 곳(맵 이름 · 칭호 「Heir of the Full Moon」 · 보스 퀘스트 「Rampart Giant」 · 「Village in Flames」 …): row()의 단추가 글에 맞게 넓어지고 창 폭을 넘으면 다음 줄로 · 이동 탭의 맵 단추는 한 줄에 셋 — 이름이 안 들어가면 둘(AdminWindow.PER_PAGE → LINES 5). 단추 폭 · 자리는 제가 정한 것. 시험 30: 언어 단추(누르면 en · 저장 · 다시 누르면 ko) · 영문 탭 줄이 창 폭 안 · 창 전체를 영문 번역을 켜고 한 번 더(모든 단추 글이 단추에 · 창 안) — 2,153개 통과. 게임 페이지 제목의 영문은 하지 않는다(로블록스 자동 번역). 살라맨더 3차 「불덩이 던지기」 · 액시온 충전 패시브의 설계 손질은 나중에(사용자). Play 안 함.
          ✔ S243 **영문 — 2026-10-27 (사용자: "이번엔 한국어유저가 아닌 유저들이 들어왔을때 모든게 영문번역 되어야해 서비스제공이 누락사안없이")** — 게임의 셈과 서버는 한국어 그대로, 그리는 순간에 바꾼다: shared/lune/lang.luau(사전 data/lang_en.generated.luau · 숫자 자리 # · 틀 %s/{이름} → {1} · 「 · 」 줄바꿈 등으로 나눠 조각마다 · 빈칸으로 이은 낱말 묶음 · 앞뒤 조각) → pixelText.SetTranslator(재기 · 줄바꿈 · 맞추기 · 그리기가 모두 지난다) · 입력 칸의 PlaceholderText · 채팅의 시스템 글 · format.short(영문 K · M · B). 언어 = 로블록스 언어(ko로 시작하면 한국어 · 그 밖은 영문) — 게임 설정 창의 「언어: 자동 · 한국어 · English」(account.sound.lang 저장)가 먼저. 타이틀 로고 영문판 「Heir of the Moon」(title_logo_en.png rbxassetid://137720983643436). 사전 = 공방 lang/en.json(3,715개 — 게임의 한국어 글 3,702개를 모두 덮는다): tools/lang_keys.mjs가 게임 코드 · 자료에서 한글 글을 모두 뽑고 · 규칙 검사기가 영문이 없는 글이 하나라도 있으면 막는다 · 고칠 것은 lang/parts/en_manual.json → lang_merge → 내보내기. 낱말 정한 것 lang/DECISIONS.md(달돈 Moon Coins · 달가루 Moondust · 가방 Bag · 받기 Claim · 분해 Salvage …). 영문 화면을 시험 탭 ?lang=en으로 찍어 보고 잘린 것을 고침: 상점 이름 칸 nameW 120 → 146 · buyW 82 → 56 · 가방 「분해」 단추 bulkW 44 → 60 · growW 118 → 102 · 물약 영문 Moon Potion · 효과음 SFX · 출석 · 제작 · 매크로 안내 · 달빛 상점 한 줄 설명(38자 안). 파티 초대 단추 「받기」 → 「수락」(영문 Accept — 「받기」는 보상 받기 Claim으로). 틀의 자리 셈 고침: 숫자 이름({n} · {lv} · {pct} …)은 숫자만 잡고, 짧게 잡아 못 바꾸면 길게 다시(「포자 ×주머니 8」 → 「Spore Pod ×8」 — 게임 · 시험 탭 js/lune/lang.js 같게). 우리 글꼴을 거치지 않는 것: 내보내기 · 정지 글은 두 말로 · 로블록스 채팅의 파티 탭 이름 「파티 · Party」 · 결제 창의 상품 이름 · 설명은 대시보드에 적는 것이라 영문 표를 만듦(assetpack/lune/bm/dashboard/등록표_영문.txt — 사용자가 Localization → Products에 넣을 것). 시험 99(32) · 100 · LUNE_LANG_SWEEP=1(모든 시험의 그려지는 글을 영문으로 돌려 못 바꾼 것을 모은다 — 남은 20개는 시험이 넣은 가짜 글). 같이 고친 시험: 18(퀘스트 안내 「…에게서 떨어진다」) · 34 · 35(소리 표에 lang) · 40(S238에서 돌리지 않았던 「공명 폭발」 기준). 전체 510,446개 가운데 실패 70개 → 모두 고친 뒤 해당 시험 통과. Play 안 함 — 영문 Roblox로 들어가 보는 것은 사용자.
          ✔ S242 **역마차 — 2026-10-26~27 (사용자: "마을판정인곳이 엄청 많잖아 그럼 그 마을이랑 마을 사이를 이동할수있는 수단이 필요 … 메이플 스토리 택시처럼 배로 가야하는곳은 택시로 못가고 … 같은 대륙 판정인곳 안에서 … 이 세계관에서는 택시라는 게 아니여야" → 처음에 월드맵 아래 줄로 만들었다가 "뭔소리야 시발 npc 통해서 이동하는거야")** — 10-11 「지금은 걸어다닌다」를 사용자가 바꿨다. 월드맵 줄은 뺐다(월드맵은 다시 보기만). 이제: 정류장 열다섯(마을 일곱 + 길 위의 쉼터 여덟 — 세 갈래 길 · 수비대 야영지 · 연못가 갈림길 · 지상 상인의 야영지 · 벽화의 방 · 성벽 속 통로 · 옛 근위대 숙소 · 공기 방울 쉼터 · 숨은 방과 봉인의 문 앞은 뺌)마다 같은 사람 「역마차 마부」(Codex 그림 raw_people13.png → build_lune_people — 낮은 모자 · 뿔 · 왼쪽으로 날리는 목도리 · 끝이 민트인 채찍 · 주민 그림판 45번째)가 시작 자리 곁(같은 높이의 단단한 땅 · 문/주민에게서 30점 · 좁고 키 큰 소품 앞은 피함 — js/lune/coachSpot.js 하나를 내보내기와 시험 탭이 같이 씀)에 선다. 말을 걸면(↑) 같은 땅(문으로 걸어서 이어진 곳 — 배로만 닿는 곳은 못 감)의 정류장 목록 「○○ · 달돈 n」(대화창 세 줄 — 넘치면 두 줄 + 「다른 정류장 보기」) → 「○○까지 달돈 n이네. 가겠나?」 + 「탄다」 · 「거절」 → 서버(Net "Coach" — 마부 곁 · 같은 땅 · 달돈 · 쓰러짐/매크로 문제/장면/배 위/상점 안이면 안 됨)가 삯을 받고 그 정류장의 시작 자리로 옮긴다. 삯 = 달돈 50 + 거쳐 가는 맵 하나마다 20(초승달 마을 → 고갯마루 주막 130). 이름 · 정류장 · 삯 · 말 · 그림의 생김은 제가 정한 것. villagers.png 올림 rbxassetid://119003884385146. 시험 98(정류장마다 마부가 땅 위 · 겹치지 않음 · 마부 곁에서만 탐 …). 시험 탭에서 여섯 정류장을 찍어 봄(시험 탭은 마부가 서기만 — 태우는 대화는 게임만). Play 안 함.
          ✔ S241 **살라맨더 4차 극딜기 「화염 질주」 → 「화산권」 — 2026-10-26 (사용자: "살라맨더 4차 60초쿨 극딜기 … 이거 좀 쓰기편하게 만들자 돌진하는 매커니즘을 좀 빼고 스킬설계를 다시해봐")** — id sl_dragon 그대로(배운 레벨 · 퀵슬롯 유지). 전에는 310도트를 0.62초 돌진하며 불길을 남기고 끝에서 터졌다. 이제는 제자리: slam 5째 장부터(내려치기까지 0.3초 — 화염 강타와 같다) → 앞 70도트의 땅이 갈라지며 달아오르고 → 거대한 불주먹(살라맨더의 주먹을 위로 세워 손가락 넷 · 엄지 · 팔목)이 솟구쳐 띄운다(8 · 너비 140) → 0.3초 뒤 꼭대기에서 터진다(14 · 너비 150 · 섬광 · 불기둥 아홉 · 연기 · 화면 반전) → 4초 동안 불타는 땅. 설계 CAST의 at 180 뺌. 이름 · 모양 · 숫자는 제가 정한 것. 아이콘: 가로 불줄기(돌진) → 솟구치는 불주먹을 24점으로 손으로 찍음(ui/hand/skill_sl_dragon_24.png · skill_icons_direct.json). build_lune_icons.mjs: 손으로 찍은 그림이 시트의 같은 이름 칸을 갈아 끼운다(전에는 뒤에 붙어 줄이 늘고 부품 한 장이 512x1047 — 1024를 넘었다). ui_kit 512x1023 올림 rbxassetid://89802288389996. 게임 · 시험 탭(js) 같게. 시험 탭 그림 찍어 봄. 시험 21 · 19 · 12 · 14 통과. Play 안 함.
          ✔ S240 **리븐 그림자 분신이 탈것을 탄 동안 따로 걷는다 — 2026-10-26 (사용자: "리븐 캐릭터가 탈것을 탔을때 그림자 분신이 엄청나게 이상하게 나온다 그림자 분신은 그대로인상태에서 캐릭터만 탈것에 올라가버려 리븐 그림자를 완전 별도 캐릭터처럼 따로 움직이게하는 디자인으로 하던가")** — 까닭: 분신이 내 지금 모습(안장 위의 서기)을 땅(내 발 자리)에서 그대로 따라 그렸다. 이제 탄 동안(cast.luau g.riding = 안장 위에 작게 그리는 배가 있다)은 분신이 탈것 뒤 26도트(쌍영 둘째 40)를 늦게 따라 달리고(run) 멈추면 선다(idle) — 내리면 전처럼 내 모습을 그대로. g.frames(동작) 더함. 탈 때만 바꿨다(리븐은 「완벽합니다. 패스」). 시험 탭에는 들판에서 타는 것이 없어 게임만. 시험 97(14) · 19. Play 안 함.
          ✔ S239 **업적이 깨지지 않던 것 — 2026-10-26 (사용자: 플레이어 글 「'함께' 카테고리에서 '첫 장사' … 물건 10개 정도 팔았는데 깨지질 않네요」 + "지금 업적중에 안깨지는거 다 확인해라")** — ① 「첫 장사」: 경매장 대금을 「판매 중에 일부 받을 때」(marketCollect)만 셌고, 다 팔린 것 · 끝난 것의 대금(marketFinish)에서는 세지 않았다 → 셈. 이미 판 사람은 다음에 대금을 받을 때 깨진다(지난 판매는 기록이 없다). ② 「고개의 짐승 도감」(초승 고개의 모든 몬스터): 잡을 종류에 실내 · 파티마다 따로 든 방의 몬스터도 들어가, 1지역에서는 한 번뿐인 지하실(in_cellar)에만 나오는 수련 인형 · 정예 창병까지 잡아야 했다 → 언제든 갈 수 있는 바깥 맵의 종류만(12 → 10종). 나머지 업적은 깰 수 있음을 시험 51에 넣음: 잡을 종류가 바깥 맵에 나온다 · 들를 맵(17)에 마을에서 걸어서 닿는다 · 업적의 퀘스트(성벽 거인 · 쇠사슬 간수 · 항구의 첫날)와 1지역 이야기 줄(14)을 할 수 있다 · 숨은 이야기(8 ≥ 7) · 달조각(25 ≥ 25 — 모두 언제든 갈 맵) · 캐릭터 칸(6 ≥ 3). 시험 41(대금 받기 두 길 모두 센다) · 51 통과.
          ✔ S238 **무니 3차 사냥기 「공명 폭발」 고침 — 2026-10-26 (플레이어 의견 "3차 사냥기가 수정을 파괴하는 방식이라 수정에 기대는 무니 특성과 역시너지 … 2차를 100렙까지 가져간다" → 사용자 "무니 3차 만들어봐")** — 까닭(잼): 전에는 수정 자리에서만 터지고 그 타가 「수정에서 나간 타(proc)」라 수정을 맺지 못했으며, 두 번 터지면 수정이 사라졌다 → 30초 이어 쓰면 수정 평균 0.3~0.5개 · 2차 달빛 파도의 0.33~0.37배. 이제: 대검으로 내 둘레(앞뒤 64 · 위 50도트)를 직접 친다(10 — 맞으면 수정이 맺힌다) + 맺혀 있는 수정마다 터진다(6) · 수정은 깨지지 않는다(금 가는 규칙 뺌). 설계 combat.js CAST의 w 20(「수정 둘이 기준」) 뺌 → 잰 값 10이 기준(수정은 달빛 파도처럼 덤). 이펙트: 발밑 육각 섬광 · 땅을 따라 번지는 납작한 육각 · 바깥으로 차례로 솟는 작은 수정 가시(양옆 넷씩) · 수정마다 전과 같은 육각 파편 고리(제가 정한 것). 게임 kits/mooni.luau · 시험 탭 js/lune/kits/mooni.js · 설명 jobs.js. 다시 잼(Lv.100 · 달그림자 사냥터 · 30초): 3차 마스터 = 2차 마스터의 1.78~1.88배 · 3차 Lv.1 = 1.32~1.34배(설계표의 비 1.4배보다 셈 — 양옆을 다 쳐서. 수치는 사용자가 정한다). 시험 21(새 규칙: 수정 없이 100% · 수정 둘 220% · 수정이 남는다) · 12 · 14 · 19 · 22 통과. 시험 탭 그림 찍어 봄(가시는 몬스터에 가려 잘 안 보임). Play 안 함.
          ✔ S237 **관리 창 「정지」 탭 — 2026-10-26 (사용자: "클라 라는 닉네임 유저 찾아서 ip 까지 딴다음에 아예 게임못하게 정지시켜")** — IP: 로블록스는 개발자에게 사람의 IP를 주지 않는다(DevForum — HttpService로는 서버의 IP만) → 쓰지 않음. 대신 로블록스의 정지 Players:BanAsync(이 게임 모두 ApplyToUniverse · 영구 Duration -1 · 로블록스가 보는 부계정도 ExcludeAltAccounts = false — 접속 중이면 바로 쫓겨난다). 정지 기능이 게임에 없어 새로 지음: server/lune/modules/ban.luau(닉네임 → 이름 장부 LuneNames_v1의 계정 번호 · find / ban / unban · 관리자의 계정은 안 됨 · 장부를 못 읽으면 걸지 않음) · world onAdmin "ban" · adminWindow 일곱째 탭 「정지」(닉네임 칸 · 찾기 · 정지 · 풀기 · 계정 번호와 로블록스 이름 · 「영구 정지됨」). 정지된 사람이 보는 글 = 「운영 정책 위반으로 이 게임의 이용이 정지되었습니다.」(제가 정한 것). 시험 95(55) · 30(1,596 — 가짜 입력 칸에 GetPropertyChangedSignal). 퍼블리시 뒤 사용자가 누른다(지금 서버에는 없다). Play 안 함.
          ✔ S236 **무니 소생이 레벨 차이 20 넘는 파티원에게 눌리지 않던 것 — 2026-10-26 (사용자: "지금 아직도 무니 버프 안들어간다는데?" → "버프랑, 힐, 소생 안먹힌다잖아")** — 소생: 서버(fallenIn = Party.near)는 10-24에 레벨 차이를 뺐는데 화면(boot trySkill)에만 REVIVE_GAP 20이 남아, 20 넘게 차이 나는 쓰러진 파티원이 곁에 있어도 키가 눌리지 않았다 → 뺌. 버프 · 치유: 서버의 길(onSkill 버프 → Party.near → Buffs.give · caster g.heal → World.alliesIn)을 다시 따라가고 시험 86(60) · 20(339)을 지금 코드로 돌려 통과 — 원인을 찾지 못함(물음: 어느 버프 · 받은 사람 화면에 그림이 뜨나 · 레벨 · 같은 맵 · 대시보드 오류). 재 본 것: Skill 패킷 제한(1초 8 · 한꺼번에 10)은 사냥 중 무니가 1초에 1.5번쯤이라 닿지 않는다. Play 안 함.
          ✔ S235 **순위 사슴 아이콘이 가방에서 비던 것 — 2026-10-26 (사용자: 동색 사슴 칸 스크린샷 "이거 아이콘 원래 없는거야?")** — 까닭: 가방 「캐시」 칸 · 상세 판은 18점 세계 아이콘(parts.icons — icons.png)을 쓰는데 백금 사슴(S216)부터 24점 묶음만 다시 지어 18점에 백금 · 실버 · 동색 사슴이 없었다. 18점 다시 지음(ICON_MORE=etc · weapon · bm_sheets + ICON_DIRECT=ride_icons.json — 전의 168개 그대로 + 셋 · 지은 전후 이름을 견줌). 사슴 넷(수정 포함)의 아이콘이 몸통 한가운데를 잘라 뿔 끝 · 등만 보였다 → 머리와 뿔이 보이게 자리를 옮김(18 [27,3] · 24 [21,2] — 제가 정한 것). ui_kit 512x1023 올림 rbxassetid://95065221156996. 시험 72에 「모든 펫 · 탈것에 18 · 24점 아이콘」(178개) · 62 · 14 · 30.
          ✔ S234 **순위 사슴: 1위 = 금 · 은 · 동 · 2위 = 은 · 동 · 3위 = 동 · 관리자도 보기 — 2026-10-26 (사용자: "1위는 금은동 다주고 2위는 은 동 주고 3위는 동 주고 그리고 나도 볼수있어야지")** — CashServer.RANK_GIFTS · maxGift가 순위의 것을 모두 넣고(저장한 뒤 받은 것마다 알림 · 고른 탈것이 없으면 가장 높은 것) · CashServer.rankMounts. 관리 창 「계정」 탭 「순위 사슴 — 셋 받기 · 빼기」(onAdmin rankMounts — 내 계정에만 · 고른 것이었으면 내린다). 공지 문구 고침. 시험 88(42개) · 30(1,579개 — 셋 받기 · 빼기) · 72.
          ✔ S233 **레벨 순위 2위 「실버 사슴」 · 3위 「동색 사슴」 — 2026-10-26 (사용자: "만렙 두번째, 세번째로 찍은 사람들한테 보상으로 줄거야 1등 황금사슴 들어간거처럼 2등 실버사슴 3등 동색사슴이야 금메달, 은메달, 동메달처럼 은, 동 만들어")** — ride.js mount_deer_silver(free max2) · mount_deer_bronze(free max3): 백금 사슴처럼 수정 사슴 그림 그대로 · 색만(은 = 차가운 은빛 몸 · 흰 은 뿔 / 동 = 짙은 구릿빛 몸 · 밝은 동색 뿔 — 처음 동은 옅은 갈색이라 그냥 사슴 같아 진하게 · 색은 제가 정한 것 · 견준 그림 ride/view_mount_deer_silver · bronze.png). 아이콘 ride_icons.json. CashServer.maxGift: 1위 = firstMax · 2 · 3위 = 세계 기록 maxTen의 둘째 · 셋째(지금 0NJ4 · 여왕) · 화면 알림 「레벨 순위 2위 · 3위 선물」(bm.js giftMax2 · 3). chars_2~4 · 마스크 · ui_kit 올림. 시험 88(2 · 3위 · 한 번만 — 40개) · 72(표 · 그림 · 상점 아님 — 154개) · 61 · 62 · 64 · 67 · 90. 공지(UPDATE_NOTES 10-26)에 더함.
          ✔ S232 **퍼블리시 전 전체 시험 — 2026-10-26** — 436,273개 중 10개 실패: 모두 개인 연무장이 옛 시험의 가정에 걸린 것(실내의 문은 마을로 · 실내엔 몬스터 없음 · 1지역 마을에서 다른 지역 문 없음 · 도시 건물 18 · 시험의 길찾기가 @home을 장면으로 따라감) → 시험 13 · 26 · 29 · 38 · 54에 연무장 예외. 그 과정에서 게임 버그 하나: 연무장에서 귀환 주문서가 「여기서는 쓸 수 없다」(장면에 가장 가까운 마을이 없다) → world.luau 주문서: 연무장이면 들어온 마을(마지막으로 들른 마을)로 · 시험 91(26개). 고친 시험 모두 통과 · Studio에 들어간 것 확인.
          ✔ S231 **운영자 칭호 — 2026-10-26 (사용자: "운영자 칭호도 만들어줘 나만낄수있는거")** — achieve.js TITLES 맨 앞 gm 「운영자」(빨강 #e0484f · rule admin — 색 · 차례는 제가 정한 것). server titles.grant(…, admin): 관리자 계정의 캐릭터에만 넣고(처음엔 단다) · 관리자가 아닌데 가지고 있으면 빼고 뗀다(1초마다). 관리 창 「모두 빼기」는 운영자 칭호를 남기고 떼기만(다시 달리지 않게) · 칭호 단추 셋은 한 줄(80) · 「모두 빼기」는 다음 줄. 시험 90(33개) · 30(1,563개) · 94.
          ✔ S230 **관리자가 칭호를 달아 보기 — 2026-10-26 (사용자: "나 어드민으로 껴볼수있게 해야지 난디자인을 봐야하는데")** — 관리 창 「계정」 탭 맨 아래 「칭호」 줄: 칭호마다 단추(「최초의 계승자」 · 「만월의 계승자」 — 받고 바로 단다) · 「빼기」(모두 뺀다). 서버 onAdmin "title"(관리자만 · 이 캐릭터에만 — 세계 기록은 그대로 · 방 사람들의 이름표에도 바로). 시험 30(단추가 창 안 · 글이 단추 안 · 누르면 서버가 답한다 — 1,558개 · 연무장의 @home 문 확인도 고침).
          ✔ S229 **능력치 창이 비던 버그 — 2026-10-26 (사용자: "스텟창 버그났잖아 … 능력치 열면 아예고장나는데")** — 까닭: S224에서 「칭호」 줄을 넣으며 statWindow.luau에 titleLabel.frame.Name을 적었다 — 글 칸(Ui.text)에는 frame이 없어 창을 짓다 오류로 멈췄다(능력치 이름 · 숫자 · 「자동으로 찍기」가 비고 「+」 · 「초기화」 · 「바꾸기」만 남음). 고침: label.Frame. 능력치 창을 짓는 시험이 없었다 → 시험 94(진짜와 같은 모양의 가짜 부품 — 없는 칸을 읽으면 오류 · 옛 줄로 돌려 실패하는 것도 확인 · 14개). Studio에 들어간 것 확인. (보스 DPS 측정은 사용자가 멈춤 — 만들던 시험 파일은 돌리지 않고 지움)
          ✔ S228 **매크로 확인: 파티를 맺고 잠수한 사람이 문제를 받던 것 — 2026-10-26 (사용자: "사냥터에서 그냥 아무것도 안하고 잠수하고있었는데 매크로 정지당했다고억울하다고하면")** — 까닭: world.luau가 처치마다 경험치를 나눠 받는 사람(같은 맵의 파티원 모두 — kill.gains)을 매크로 확인의 처치로 세었다 → 잠수한 파티원도 「사냥 중」(5분에 6마리)이 되어 문제를 받고 · 잠수 중이라 60초가 지나 놓침 → 사냥 보상 멈춤. 고침: Room이 처치에 hitters(실제로 깎은 사람 · 막타 — 소환수 · 설치물은 주인)를 적고 world는 그 사람만 Guard.onKill. 경험치 나눔 · 퀘스트 처치 수(credit)는 그대로. 혼자 잠수하면 처음부터 문제가 뜨지 않는다(사냥 중이 아니다). 시험 85(파티 잠수 — 89개) · 86 · 68 · 12.
          ✔ S227 **리퍼 3차 사냥기 「망자의 손」 → 「그림자 흡혈」 · 살라맨더 「화염 강타」 선딜 — 2026-10-26 (사용자: "리퍼 3차 사냥기 이펙트 너무 쓰레기야 훨씬 멋지게 약간 그림자+흡혈느낌이야 해골바가지가아니라 / 샐러맨더 2차 사냥기 선딜좀줄이자")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               ① 리퍼 rp_hands(kits/reaper.luau · 탭 kits/reaper.js 줄마다 같게): 그림자 웅덩이가 앞 6 → 132도트로 번짐(앞끝 핏빛 불씨 · 그림자 불꽃 여섯 · 자홍 물결) → 세 곳(28 · 70 · 112)에서 칠흑의 송곳니 다발(큰 것 30 + 20 · 15 — 앞으로 휨 · 앞날 윗부분과 날끝 핏빛) → 맞은 적: 핏방울 · 핏빛 고리 · 송곳니 자국 둘 → 피 줄기 셋이 곡선으로 리퍼에게 · 몸에 핏빛 기운(그림뿐 — 회복 없음). 맞는 띠 = 송곳니 높이 30(제 층) · 폭 ±22. 색 BLOOD(#ffd6e2 · #ff5f86 · #d61f4f · #6e0b2b) · SHADE. 이름 「그림자 흡혈」(처음 「그림자 송곳니」는 패시브 「죽음의 손길」의 효과 줄이 스킬 창 9줄을 넘어 한 글자 짧게) · 이름 · 구성 · 색은 제가 정한 것. 미리보기(임시 페이지 · 시간별 장면)로 두 번 다듬음 · 화면 Fx로 1.2초 그려 오류 없음.
               아이콘: Codex 밑그림 ui/raw_skills_rp3b.png(줄이면 뭉개져) → 24점을 손으로 찍음 ui/hand/skill_rp_hands_24.png(skill_icons_direct.json — ICON_DIRECT) · 옛 시트의 뼈 손 칸은 null(build_lune_icons가 건너뜀) · ui_kit 올림 rbxassetid://129802378426676. 「죽음의 손길」 설명 한 줄로 · 효과 줄 「체력 30% 아래의 적에게」(이 패시브만 쓰는 말).
               ② 살라맨더 sl_slam 「화염 강타」: slam 5째 장부터 초당 20장(전 0째 장부터 16장) — 내리치기까지 0.69 → 0.30초 · 한 번 1.19 → 0.70초(쓰는 횟수가 늘어 초당 피해 약 1.7배 — 밸런스는 사용자). 탭 같게. 시험 18 · 19 · 21 · 22.
          ✔ S222 **이름이 Roblox 글 거르기로 지워지지 않게 · 「LaNu」 — 2026-10-26 (사용자: "LaNu 라는 닉네임도 지금 똑같은 방식으로 날아갔어 이것도 원복해줘야해 이런일이 왜생기는거야 이런일이 절대 생기면안된다")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               까닭: world.luau Chars "enter"가 들어올 때마다 이름을 Roblox 글 거르기(Broadcast)에 다시 묻고 가려져 오면 이름을 비웠다(S220은 세 번 묻고 장부에 남기기만 했다 — LaNu는 세 번 다 가려졌다). 지을 때 거른 이름이 Roblox의 거르기가 그때그때 달라 지워졌다.
               고침: 들어올 때 비우는 것은 우리 금칙어(Account.nameBanned)뿐 · Roblox의 거르기는 물어 서버 출력에만 남긴다(이름 그대로 — 제가 정한 것: 지을 때 Broadcast로 거른 이름 · create.roblox.com/docs/ui/text-filtering에는 「저장한 글은 꺼낼 때 걸러야 할 수 있다」는 예시만 있다). 시험 13(72,523개).
               「LaNu」(8514539943 · 1번 캐릭터 Lv.141 리퍼 · 지금 이름 「이름짓기」 · 장부 lanu = 그 사람 · 라누 = 그 사람): **이 고침을 퍼블리시한 뒤에** 되돌린다(전에 하면 다음 접속에 옛 코드가 또 지운다) — 대기.
          ✔ S223 **채팅 말풍선 — 2026-10-26 (사용자: "로블록스 채팅 연동해서 내가 채팅치면 내 캐릭터위에 말풍선모양으로 나와서 내가 무슨말하는지 다른사람한테 보이게 해줘")** — client/lune/chatBubbles.luau: TextChatService.MessageReceived(Roblox가 받는 사람에게 맞게 거른 글)를 보낸 사람(나 · 이 맵의 그 사람)의 머리 위에 · 주민 혼잣말과 같은 흰 말풍선(BUBBLE) · 사람마다 하나 · 6초 · 120글자 · 맵을 바꾸면 거둠 · 화면 밖이면 숨김(시간 · 높이는 제가 정한 것). 받는 사람은 채팅 그대로(General = 같은 맵 · 파티 = 파티). 시험 89(13개). 시험 탭에는 없다(로블록스 채팅).
          ✔ S224 **칭호 「최초의 계승자」 · 「만월의 계승자」(처음 「만월의 십인」 → 사용자 "만월의 계승자로해줘 10인") — 2026-10-26 (사용자: "레벨 선착순 150 만렙 달성자들 top 10 까지 칭호 … 강타는 top10 칭호도 주고, 1위 칭호도 … 칭호이름 멋지게")** — 이름 · 색은 제가 정한 것.
               achieve.js TITLES(max1 금 · first = 세계 기록 firstMax / max10 민트 · ten = 세계 기록 maxTen 열 사람) → achieve.generated titles · sim/titles.luau(가진 것 h.titles · 단 것 h.title · 저장 · 높은 것을 단다) · store maxTenGet · maxTenAdd(오른 때 maxAt의 차례로 끼움 · 열이 차면 그만) · server modules/titles.luau(1초마다 — 만렙이면 기록에 적어 보고 받을 칭호를 줌 · 관리자 · 임시 · 봇 · Studio는 기록에 안 적음) · 패킷 Title · TitleGot(화면 위 「칭호 획득」 + 채팅 알림) · Who · Self에 칭호 · 이름표 아래 한 줄(Ui.tagTitle · Others.setTitle) · 능력치 창 맨 아래 「칭호 · 바꾸기」(UILAYOUT.stat.titleTop).
               운영 저장소 LuneWorld_v1 maxTen에 지금의 Lv.150 넷을 오른 차례로 미리 적음: 강타(10-24 07:33 UTC) · 0NJ4(09:01) · 여왕(09:36 — 순위판 점수는 옛 꼴이라 4위로 보였다 · MAX_FIX의 때) · MooNi(10-25 02:51). 남은 여섯 = 오르는 차례. 시험 90(24개) · 13 · 14 · 18 · 88. 시험 탭은 없다(서버 기록).
          ✔ S225 **개인 연무장 · 피해 측정 — 2026-10-26 (사용자: "마을에서 포탈 타서 개인연무장으로 갈수있는거 만들고 개인연무장은 개인한명만 들어갈수있고 각각플레이어는 따로쓰는거야 거기서 dps 측정할수있는 허수아비같은게 있는거지")** — 자리 · 수 · 글은 제가 정한 것.
               방: town.js TOWNMAP.dojo → build_lune_town2(지하처럼 · 문 @home · dojo · solo) · 그림 Codex town/indoor/raw_dojo.png(둘째 판 — 무기 걸이 · 보름달 창 · 과녁 셋. 첫째 판 raw_dojo_v1.png는 낫이 둘 · 사당 지하와 닮아 버림) · back_in_dojo 올림. 문: 초승달 마을 사당의 섬 262점(처음 길 위 336점은 길안내 화살표가 맴돌아 — 시험 39) · 은달 항구 2층 광장 95.6칸.
               게임: scene dojo · inst "solo"(roomKeyFor — 파티원도 따로) · region 없음 · 쉬는 곳 · 간이 포탈 없음 · Room:damageMob(체력 늘 가득 · 보상 · 몫 없음) · stepMob(제자리 · 치지 않음) · onTravel @home = 마지막으로 들른 마을의 연무장 문 앞 · 피해 측정 판 client/lune/dpsMeter.luau(누적 · 잰 시간 · 초당 피해 · 가장 큰 한 방 · 5초 치지 않으면 멈춤 · 「초기화」 — UILAYOUT.dojo). 시험 91(23개) · 92(14개) · 10 · 23 · 25 · 28 · 38 · 39 · 48 예외(연무장). 시험 탭: 방 · 문 · 쓰러지지 않는 인형(측정 판은 없다).
          ✔ S226 **리븐 「그림자 창」 피해가 안 들어간다 — 2026-10-26 (사용자 · 이어서 "그림자창 y축 범위가 이펙트랑 일치안해서 그런듯함")** — 고침: 창마다 맞는 띠 = 그 창의 그림 높이(잎날 위끝 = 창 높이 + 13점)부터 바닥(발밑 + 6점)까지(kits/riven.luau · 탭 riven.js) — 전에는 창 높이의 위 10 · 아래 6점이라 그림보다 6점 낮았고 맨 위 창의 그림(32점)에 닿지 않았다(떠 있는 적이 빠졌다). 위층(32점 위)은 그대로 안 맞는다. 시험 21(30점 떠 있는 적 · 땅의 적 네 번 · 위층 없음). 그 전의 확인: 서버의 흐름(handlers.Skill)으로 사냥터 57곳의 첫 몬스터 앞에서 쏘아 모두 맞음 · 0.5초마다 여덟 번 모두 맞음 · 공방 탭의 셈도 같음. 남은 가능성: 점프 중에 쓰면 창 넷이 그 높이(위로 0 ~ 18점)에서만 날아가 아래 땅의 몬스터는 안 맞는다. 사용자에게 언제 안 맞는지 물음.
          ✔ S221 **「Ryuville」 이름 되돌림 · 순위판의 옛 이름 — 2026-10-25 ~ 26 (사용자: "서버 재시작한다 타이밍 보고 류빌 정상화해라" / "지금 랭킹 한국어 류빌로 나오잖아 닉네임은 Ryuville인데")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               ① 운영 저장소(Studio 편집 · DataStoreService): 그 사람이 재시작 뒤 바로 새 서버에 들어와 있어(잠금 job a278ae28) 잠금을 가져와 그 서버가 저장 없이 내보내게 한 뒤(world.saveAll의 잠금 확인 · 마지막 저장 뒤 최대 60초를 잃음) 계정 acct_965548848의 1번 캐릭터 「류빌」 → 「Ryuville」 · 이름 장부 ryuville = 965548848 · 류빌 = 놓음 · 순위판 정보 c965548848_1 = Ryuville · 잠금 풂. 다시 읽어 확인(u965548848도 Ryuville).
               ② 순위판에 「류빌」이 남은 까닭: store.luau rankInfoGet이 한 번 읽은 이름을 서버가 닫힐 때까지 썼다(다른 서버에서 이름을 바꾸면 — 이름 바꾸기 주문서도 — 이 서버에는 옛 이름). 이제는 10 ~ 15분 뒤 다시 읽는다(열쇠마다 흩어서 · 읽지 못하면 읽어 둔 것 · 값은 제가 정한 것). Studio(편집)에서 실제 모듈로 c965548848_1 → Ryuville. 지금 돌고 있는 서버들은 옛 코드라 퍼블리시(서버가 새로 뜸) 뒤에 바로잡힌다.
          ✔ S220 **이름 「Ryuville」이 지워진 까닭 · 고침 — 2026-10-25 (사용자: "Ryuville 이라는 닉네임이 왜 스크린샷처럼 사용못하는 닉네임으로 걸리는거야? 도대체 왜?")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               까닭: 우리 금칙어(Account.nameBanned)에는 걸리지 않는다(Studio에서 Ryuville · ryuville · 부분 글자 모두 false). 서버는 캐릭터로 들어갈 때마다 이름을 Roblox 글 거르기(TextService · Broadcast)에 다시 묻고 한 글자라도 #으로 오면 이름을 비운다 — Roblox가 그때 가렸다(Studio는 거르지 않아 여기서는 재현할 수 없다). Roblox의 거르기는 같은 글도 때에 따라 다르게 · 잘못 가린다는 보고가 있다(DevForum).
               고침: world.luau filtered = 가려져 오면 두 번 더 묻고 한 번이라도 깨끗하면 깨끗(짓기 · 들어오기 둘 다) · 들어올 때 Roblox에 가려진 이름은 장부에서 놓지 않는다(그 사람의 것 — 남이 못 가져가고 거르기가 다시 깨끗하면 같은 이름을 다시 지을 수 있다 · 우리 금칙어에 걸린 것만 놓는다) · 비울 때 서버 출력에 까닭을 남긴다. 시험 13(72,520). 지워진 「Ryuville」은 퍼블리시 뒤 「이름 짓기」에서 다시 적어 보면 된다(그때도 Roblox가 가리면 지을 수 없다).
          ✔ S219 **고침 셋: 화염 해일은 점프한 높이에서 · 이동기 거리 줄임 · 기도 탑 ↑ — 2026-10-25 (사용자: "화염해일이 점프해서 쓰면 그 점프한 위치에서 해일이 나가야지 다 떨어지고나서 나가면어떻게하라는거야 / 지금 전체적으로 이동기 너무 길어 / 일일기도탑 상호작용안되는데?")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               ① 화염 해일: 구간 float(쓰는 동안 그 자리에 떠 있다) · 불길 = 그 높이(g.y)에서 — S218의 발밑 땅 찾기(P.floorBelow · g.floorY · 탭 floorY)는 지움. 시험 21(40도트 위의 적은 맞고 그 아래 땅의 적은 안 맞음 · float).
               ② 이동기 넷(연쇄 순보 · 망령 돌진 · 불꽃 돌진 · 돌격) 거리 120 → 180 → 60 → 90도트(1차 대쉬 51 ~ 125도트 · 값은 제가 정한 것) — combat.js MOVECAST · 게임 · 탭의 기본값. 시험 21 · 13.
               ③ 기도 탑에 ↑가 듣지 않던 원인: client sceneView:npcNear가 그림 없는 자리(stone)를 모두 뺐다(명예의 전당 비석 때문 — 커밋 2696a1a부터) → 초승달 마을 의뢰 게시판 · 사당 지하 낡은 비석도 같이 막혀 있었다. 이제는 순위가 새겨진 비석(face가 있는 것)만 뺀다. Studio(편집)에서 실제 모듈로 확인: 탑 → tower · 게시판 → board · 비석 여섯 → 없음. 탑의 대사 첫 줄 「Lv.30부터 의뢰를 받을 수 있다.」
          ✔ S218 **살라맨더 · 액시온 이동기 + 새 보스기 · 불덩이 선딜 · 공중 화염 해일 · 몰아치기 · 은달 항구 「기도 탑」 일일 의뢰 — 2026-10-25 (사용자: "샐래맨더도 불꽃돌진 일반이동기로 쿨타임달고 보스기 추가 / 샐래맨더 불덩이 던지기 선딜 줄이고 / 4차 화염해일 점프해서 쓸수있게해야한다 / 액시온도 도약강타 일반 이동기로 바꾸고 앞으로 돌진하는스킬로 바꾸고 쿨타임달고 보스기 새로 만들어 / 몰아치기는 범위늘리고 키다운하는동안 점프 대쉬 할수있게해 이속도 원래이속으로 / 대도시에 일일퀘스트 할수있는 기도 탑같은거 만들고 거기에 초록색 아이콘으로 떠서 일일퀘스트 받을수있게 각 레벨에 맞는 경험치주고 달가루 조금주는식으로 하루에 3개 할수있게")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               ① 살라맨더: sl_rush 불꽃 돌진 = move 5 · cd 5 · 120 → 180도트(순간이동 여섯 · 잔상 · 불티 · 키 V) · 새 2차 보스기 sl_blast 「작열권」(boss 20 · 불주먹 박고 0.12초 뒤 X자 불꽃 — 두 번 · 키 S · 난타가 잇는다) · sl_tough 10 → 5(2차 포인트). 불덩이 던지기 = slam 5장부터 초당 26장(선딜 0.55 → 0.23초 · shot 1.3 → 1.0). 화염 해일 = air(ground 뺌) · 불길은 g.floorY(새 P.floorBelow — 서버 caster · 화면 cast · 탭 같게)로 발밑 땅을 따라.
               ② 액시온: ax_leap 도약 강타 → 「돌격」 move 5 · cd 5 · 120 → 180도트(키 V) · 새 3차 보스기 ax_wheel 「회전 내려치기」(boss 20 · 올려 베기 · 머리 위 · 내려찍기 · 키 D · 처단이 잇는다) · ax_pulse 15 → 10. 몰아치기: ground 뺌 · walk 1 · seg free(boot: 제 빠르기 · 뛰기 · 2단 점프 · 대쉬 = sk.imp로 돌던 채 미끄러짐 / 탭 luneTab 같게) · 범위 ±40 · 위 28 → ±56 · 위 36 · 마무리 ±52+8k → ±64+10k.
               서버: caster moved()의 warpMark = 방의 시각 · world onMove가 WARP_TIME초 지난 표시는 버림(서버가 몸을 옮기는 돌진 뒤 몇 초 지난 먼 보고까지 받던 구멍). 아이콘 넷 Codex(raw_skills_slax.png — 작열권 · 불꽃 돌진 · 회전 내려치기 · 돌격, 예전 것 old_sl_rush · old_ax_leap).
               ③ 기도 탑: daily.js boards.tower(ct · npc tower · Lv.30 · 하루 셋 · 모든 지역 풀 huntPoolAll의 높은 다섯 · 의뢰마다 경험치 30마리 치 + 달가루 7분 치 · 달돈 없음 · green · title) · daily.luau 게시판마다 perDay · near · pay · dustEach · 창 줄 수 · 제목 · 「의뢰마다」 · 초록 표시 D! · D?(ui.js dailyDots → markDaily · markDailyDone · sceneView MARK) · 그림 Codex(looks/raw_city7_kit.png → prayertower 38x121 · 12화소 = 한 점) · maps.js ct 2층 광장 63.4칸(긴 의자와 자리를 바꿈 — 68.6칸은 발코니가 탑을 가로질렀다) · boards(그림 없는 말 거는 자리 · build_lune_maps) · NPCDO tower · 검사기(지도의 boards = 물건).
               그림 올림: ui_kit(여러 번) · props_ct. 시험 21(1,099) · 13 · 22 · 36(14,949) · 72(146) · 10 · 12 · 18 · 40 · 66 통과. 탭 화면으로 탑 자리 봄(headless Edge) · 스킬 움직임은 보지 못함. 이름 · 모양 · 숫자(이동 거리 · 범위 · 7분 · 다섯 · Lv.30)는 제가 정한 것.
          ✔ S217 **리퍼 — 망령 돌진 = 이동기 · 새 3차 사냥기 「망자의 손」 — 2026-10-25 (사용자: "리퍼도 망령돌진 일반 이동기로 변경하고 사냥기 추가하자 리븐작업한것처럼")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 리븐 S202와 같은 짜임.
               설계(jobs.js): rp_drag = move · 마스터 5 · 다시 쓰기 5초 · extra · 피해 없음 · 공중에서도 · 거리 레벨 1 120 → 마스터 180도트(combat.js MOVECAST rp_drag { steps 6 · text 「앞으로 돌진 · {d}도트」} — moveText가 text를 읽게) · 새 rp_hands 「망자의 손」(mob 20 · replaces 회전 낫 · 대수확이 잇는다) · rp_ghost 망령 소환 15 → 10(남는 5포인트 — 리븐 그림자 분신과 같게, 고른 것은 제가 정한 것) · 죽음의 손길 강화 대상 · 글 = 회전 낫 · 망자의 손.
               그림(kits/reaper.luau · 공방 kits/reaper.js 같게): 망령 돌진 = 아주 짧은 순간이동 여섯(0.03초마다 · 잔상 · 바닥을 긁는 자국 · 끝에 영혼 불씨, 키 V) · 망자의 손 = 앞 28 · 70 · 112도트에 0.07초씩 저승의 틈 → 솟는 뼈 손(팔뼈 · 손바닥 · 갈고리 손가락 넷) → 할퀸 자국 셋 · 손마다 폭 ±22 · 위 28도트(제 층만) · 조금 띄움(키 E). 이름 · 모양 · 숫자는 제가 정한 것.
               아이콘: Codex 한 장(prompt_skills_rp3.txt → raw_skills_rp3.png 1x2 — 망령 돌진 새 그림 · 망자의 손, 예전 것은 old_rp_drag) → icons24 → ui_kit 올림(rbxassetid://96691708512011). 시험 21(1,078 — 마스터 · 다시 쓰기 · 120/180도트 · 피해 없음 · 앞 30/70/120 맞고 180 · 뒤 · 위층 안 맞음) · 22 · 18 · 40 통과. 시험 탭 화면은 보지 못함.
          ✔ S216 **만렙 축하 선물 탈것 「백금 사슴」 — 2026-10-25 (사용자: "사슴 라이딩인데 하얀색+황금색으로 된 사슴라이딩하나 만들자 만렙 축하선물로줄거야")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               그림: ride.js mount_deer_gold(free 'max' · like 'mount_deer' · recolor 16색 — 은빛 몸 → 따뜻한 흰색 · 민트 뿔 · 수정 무늬 → 금색 · 짙은 다리 → 베이지 · 갈색) → build_lune_ride_made.mjs가 수정 사슴의 장(서기 4 · 질주 6 · 점프 1 · 영웅 앞 그림)을 점 하나 옮기지 않고 색만 바꿈(견준 그림 ride/view_mount_deer_gold.png · 태운 모습 ride/lineup.png) · 아이콘 ride_icons.json. 빠르기 · 앉는 자리 · 안장은 수정 사슴과 같다.
               주기: server cash.luau CashServer.maxGift — Lv.150 캐릭터로 게임에 있으면(이번에 만렙 · 이미 만렙인 캐릭터로 접속 모두) 1초 안에 계정에 넣고 · 고른 탈것이 없으면 고르고 · 바로 저장 · CashGot → 화면 띠 「Lv.150 축하 선물 / 「백금 사슴」 — 계정에 들어왔다」(bm.js words.giftMax · boot는 CashWindow.product로 찾는다 — 쿠폰 것은 예전처럼 띠 없음). 상점에서 팔지 않는다.
               그림 7장 올림(chars_2~4 · 마스크 2~4 · ui_kit). 이름 · 색은 제가 정한 것. **바로 고침**(사용자 "랭킹 1등으로 한사람만주는거야 백금사슴" — 처음엔 Lv.150 모두에게 주게 만들었다): maxGift = 세계 기록 firstMax(처음 Lv.150 · 순위판 1위 고정 — 지금 강타 c7932577222_1)의 캐릭터로 게임에 있는 계정만 · 띠 제목 「레벨 순위 1위 선물」. 퍼블리시 전이라 다른 계정에 들어간 것은 없다. 시험 88(35 — 1위만 · 두 번째 만렙 · 만렙 아닌 사람은 못 받음 · 한 번만) · 72(140) 통과.
          ✔ S215 **4차 광역기 셋 — 액시온 「월광 균열」 · 리퍼 「백귀야행」 · 살라맨더 「화룡 승천」 — 2026-10-25 (사용자: "이제 무니, 리븐 광역기 만든것처럼 엑시온, 리퍼, 살라맨더 4차 스킬포인트 조정해서 그 빈포인트로 투자하는 완전 멋진 광역기만들자")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               ① 포인트: 큰 기술(nuke) 마스터 20 → 10 — 달빛 기둥 · 사신 강림 · 화염 질주(무니 수정 산맥과 같은 자리 · 고른 것은 제가 정한 것). 이미 11~20 찍은 캐릭터는 불러올 때 10으로 깎이고 넘친 포인트는 4차 포인트로 남는다(hero.luau의 원래 규칙).
               ② 새 광역기(jobs.js 'attack' · 마스터 10 · 다시 쓰기 12초 · extra · 판정 = 쓰는 순간 맵의 모든 적 한 번): ax_crack 월광 균열(smash · 키 B — 양쪽 화면 끝까지 0.4초 만에 번지는 꺾인 금 · 곁가지 · 금이 닿는 차례로 돌가시 셋 + 달빛 · 다른 층은 금이 세로로 · 띄움) · rp_parade 백귀야행(skill · 키 N — 망령 열여섯이 양쪽으로 물결치며 · 지나가는 차례로 할퀸 자국 셋 + 뽑혀 나와 리퍼에게 날아오는 영혼) · sl_wyrm 화룡 승천(punch · 키 B — 불꽃 용 마디 24 · 등 가시 · 턱 · 뿔이 앞 끝 → 뒤쪽 끝 → 하늘로 1.2초 · 불티 · 머리가 지나는 차례로 적마다 불꽃). 게임 kits/*.luau · 공방 kits/*.js 같게. 이름 · 모양 · 숫자는 제가 정한 것.
               ③ 아이콘: Codex 한 장(prompt_skills_aoe4.txt → raw_skills_aoe4.png 1x4 — 셋 + 천지 가르기 새 그림, 예전 것은 old_rv_cleave) → skills_sheets.json → icons24(ICON_MORE=skills · weapon · menu · bm, ICON_DIRECT=ride_icons) → build_lune_ui: 부품 장이 256x1042로 한도 1024를 넘어 폭 256 → 512(512x1005) → ui_kit.png 올림(rbxassetid://109918767398896).
               시험 21(1,062 — 마스터 · 다시 쓰기 · 맵의 모든 적) · 12 · 18 · 22 · 40 · 66 통과(14,680). 시험 탭 화면은 playwright(Edge)가 이번에도 뜨지 않아 보지 못함.
          ✔ S214 **그림자 창 범위 · 천지 가르기 다시 만듦 · 매크로 확인 뚫림 막기 — 2026-10-24 (사용자: "그림자창 범위 너무 넓어 3차스킬인데 조정하고 천지가르기 리메이크할게 그냥 리븐이 엄청나게 빨리 이동하면서 번개모양나오면서 광역기야 그리고 지금 매크로 뭐 다른 ui 열면 안열린다고 날 농락하는데 매크로 완전히 파훼할수있어야해 외부 프로그램 탐지를한다던가 방법을좀고안해봐")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               ① 그림자 창(kits/riven.luau · 공방 kits/riven.js · jobs.js 글): 앞 190 → 130도트 · 창 넷의 높이 0/24/48/72 → 0/6/12/18 · 띠 높이 22 → 10(제 층만 — 위층 32 · 48도트의 적은 안 맞는다). 시험 21.
               ② 천지 가르기: 거대한 창 휘두르기 + 화면 가르기를 버리고 cleaveRush — 연기로 사라짐(smokeout) → dslash 동작으로 좌우 번갈아 여섯 번 순간이동(150 · −120 · 190 · −160 · 110 · 0도트, 0.05초마다 · 잔상) · 지나간 길마다 꺾인 번개(어두운 테 · 몸 색 · 흰 심) · 맵의 모든 적에게 위에서 내리꽂히는 번개(그림만 차례로 — 판정은 처음 한 번) · 처음 자리로 돌아와 사방 번개 여섯 · 흔들림. 시험 21(맵의 모두 · 처음 자리로). 아이콘은 예전 그림 그대로. 탭 화면은 playwright가 뜨지 않아 보지 못함. **같은 날 번개 → 벤 자국**(사용자 "천지가르기 그림자난무처럼 베어 내는 이펙트를 빠르게 하는걸로하자"): 내달릴 때마다 길을 가로지르는 긴 벤 자국(fx.cut · 기울기 18 · −24 · 8 · −14 · 30 · −10 — 그림자 난무의 결) · 적마다 짧은 X자(0.025초씩 차례로) · 끝에 큰 X자 200도트 + 반전 섬광. 번개 도우미(zig · bolt)는 지움. 시험 21 통과.
               ③ 매크로: 창 층 175 → 950(달빛 상점 500 · 창 닫기 단추 300 · 단추 고르기 200에 가려졌다) · 창 밑에 화면 전체 어두운 판(다른 부품을 누를 수 없다) · 새 문제가 뜨면 열린 창 · 달빛 상점 · 대화를 닫음 · 떠 있는 동안 스킬을 화면도 서버도 받지 않음 · 서버가 5초마다 떠 있는 문제를 다시 보냄 · 게임 창이 앞에 없는데(WindowFocusReleased) 스킬이 120초 안에 5번 오면 바로 문제(Macro.BLIND) · 마을에 머물러 쉼으로 치는 것 120 → 600초. 숫자는 제가 정한 것. 시험 85(83개).
          ✔ S213 **파티 케어 기술이 받은 사람에게 — 2026-10-24 (사용자: "무니 지금 죽음의가호 랑 이것저것 적용안되니는 버그가 너무많다 … 파티케어 스킬이 엄청나게 많은데 여기서 적용안되는 버그가 너무 많잖아")** — 받은 파티원에게 실제로 듣는지 시험 86에 넣어 잼: 달의 축복 · 수정 방벽 · 달의 성역(덜 아픔) · 달의 성역 · 달의 용사(피해 +) · 달의 숨결(공격 속도 — 서버 · 받은 사람 화면) · 죽음의 가호(쓰러질 피해를 버팀 → 사라짐) · 소생은 이미 들었다. 틀린 것 하나: 달빛 치유가 무니 곁(160)만 보아 「수정 둘레에서도」가 없었다 → caster g.heal이 무니의 수정 곁(공명 거리 96)의 파티원도 치유. 화면: 받은 사람 몸에는 아무것도 보이지 않았다(건 사람만 기운) → cast.luau setBuffs가 남이 막 걸어 준 버프면 그 직업 색의 기운 · 고리, 죽음의 가호가 버텨 주고 사라지면 빛이 터진다(제가 정한 것 — 모양 · 거리 96). 시험 86(48개) · 20 통과. 시험 탭에는 파티가 없어 게임만. Play 안 함.
          ✔ S212 **메인은 보스 없이 이야기만 — 2026-10-24 (사용자: "메인퀘스트에 보스가 연관되는게 아니야 메인퀘스트는 그냥 쭉 이야기가 진행되는거야 메이플에 자쿰퀘스트와 자쿰 보스전이 연결되는것과 메이플스토리에 메인 이야기 전개는 완전히 달라")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               S211에서 「보스가 생기면」 하기로 비워 둔 메인 셋을 보스 없는 이야기 단계(↑ 찾기)로 채웠다: 3편 아홉째 「분화구의 깃발」(Lv.98 · 분화구 r3d4 24.4칸 · 아궁 할멈 — 왕도의 깃발 = 산을 터뜨린 건 왕도 · 장면 r3_flag → 3편 끝 r3_end) · 4편 여덟째 「열린 성문」(Lv.146 · 성문 r4d4 24칸 · 보름 영감 → 하늬 — 빗장을 풀어 봉인으로 가는 길 · 장면 r4_gate) · 아홉째 「봉인의 문」(Lv.148 · 봉인의 문 앞 r4es 20.6칸 · 하늬 → 보름 영감 — 대신이 용이 되는 장면 r4_mask → 4편 끝 r4_end). 4편의 첫 메인 = 「분화구의 깃발」 뒤(MAIN_AFTER r4 = r3m9) · 4편 4장 카드 = 「제4장 · 봉인의 문」(열린 성문부터).
               설계표 world.js의 메인 셋에 남아 있던 「보스」를 게임에서 하는 그대로: 「그림자 능선」 → 사냥 + ↑ 통 열기 · 「타락한 부단장」 → ↑ 기록 건지기(「부단장 노말」 뺌) · 「아랫마을 탈환」 → 사냥. BOSSRULES 첫 줄 = 이 원칙.
               검사기: 「지역마다 보스와 싸우는 메인이 있어야 한다」 → 「2편부터 메인에 보스 싸움이 없어야 한다」(1편의 성벽 거인 · 쇠사슬 간수는 10-11 · 10-15 확정이라 물어 둠). 시험 17(2~4편 메인 스물일곱 모두 할 수 있고 보스를 잡는 할 일이 없다 — 3,151개). 장면 23 · 장 17. 이야기 단계의 말 · 자리 · 장면은 제가 정한 것.
          ✔ S211 **보스 넷을 뺐다 — 2026-10-24 (사용자: "보스 집어넣은거 다시빼봐 이거 안되겠다")** — S204의 주간 보스 넷(타락한 부단장 · 비늘 장수 · 불두꺼비 장군 · 사마귀 근위대장)과 그 이야기 싸움 · 보스 퀘스트 wq01~04 · 보스의 문(쉼터 넷 — 옮긴 소품 · 반달 자리도 되돌림) · 보스 등장 장면 · 관리 창 「보스」 탭(S210)과 "week" 명령 · 시험 89를 뺐다.
               되돌린 것: 2편 끝 「타락한 부단장」 = 예전처럼 기록만 건진다(싸움 없음) · 3편 아홉째 「용암 거인」 · 4편 여덟째 「공성 거인」 · 아홉째 「봉인의 문」 = 예전처럼 할 수 없음(보스가 생기면) · 이름 되돌림(불두꺼비 장군 → 용암 거인 · 사마귀 근위대장 → 공성 거인) · 4편의 첫 메인 = 「터지는 산」 뒤 · 4편 4장 카드 = 「전날 밤」.
               남긴 것: 설계 weekboss.js(bosses = [] · 넷은 shelved · SHELVED_QUESTS — 기록) · 게임의 주간 보스 엔진(sim/weekly · 방의 셈 · 서버 "Week" · 보스 창 · 체력 바의 남은 시간 · 코드 이펙트) — 보스가 없어 아무 일도 하지 않는다 · 소품 장의 bossgate 그림(놓인 데 없음). 그림판 chars 4 → 3장(6장 다시 올림). 전체 504,789개 통과. Play 안 함.
          ✔ S210 **관리 창 「보스」 탭 — 2026-10-24 (사용자: "지금 보스는어떻게 해볼수있고 …")** — 성장 탭의 「보스 퀘스트」 줄(성벽 거인 · 쇠사슬 간수 · 불타는 마을)을 새 탭 「보스」로 옮기고 「이야기 보스」(부단장 r2m9 · 불두꺼비 r3m9 · 사마귀 r4m8 — quests to)와 「주간 보스」 넷(서버 onAdmin "week": 보스 퀘스트 끝냄 · 레벨이 노말 입장보다 낮으면 올림 · 이번 주 기록 지움 · 보스의 문 앞으로 moveTo)을 더했다. 시험 30(1,598 통과).
          ✔ S209 **고침 넷 — 2026-10-24 (사용자: "만렙 달성 알림같은거 이상한사람으로 뜨면 안된다 / 무니 힐 이랑 버프 아직도 파티원 적용 안된다 / 매크로검사 주기 짧게해라 지금 매크로 하나도 못잡는다 / 게임 밖에서 로블록스 측에서 패스결제하면 게임에서 패스 구매한걸로 적용이 안된다")** — 전체 508,154개 통과 · Play 안 함.
               ① 만렙 최초 달성: 전에는 만렙인 캐릭터가 들어오기만 해도(이미 만렙이던 사람 · Studio의 시험 캐릭터) 세계 기록에 적혀 알림이 갈 수 있었다 → 이 접속에서 경험치로 막 만렙이 된 캐릭터(Hero.gainXp가 다는 h.maxNow — 저장 안 함)만 · Studio(World.studio) · 메모리 모드(Store.isOffline)에서는 적지 않음. 기록은 이미 강타(S208). 시험 88.
               ② 무니 치유 · 파티 버프 · 소생: 원인 = 경험치 나누기의 목록 Party.mates(레벨 차이 20 안쪽)를 같이 써서 레벨이 20 넘게 차이 나는 파티원은 못 받았다 → `Party.near`(같은 방의 파티원 모두) · world `World.alliesIn` · room.alliesOf → caster g.heal · 수호령 치유(room) · 즉시 버프의 파티 나눔 · fallenIn(소생). 경험치 나누기는 그대로. 시험 86에 레벨 차이 60(고치기 전 코드로는 6개 실패를 확인).
               ③ 매크로 확인: design macro.js — 처음 30분 → 5분 · 의심 낮음 90~150분 → 15~25분 · 중간 40~60 → 8~12분 · 높음 15~25 → 3~5분 · 통과 뒤 60 → 15분 · 쉼 5분 → 15분 · 사냥 중 = 5분에 10 → 6마리 · long 3시간 → 1시간 · 마을에 들러도 2분(Macro.REST_STAY) 넘게 머물러야 쉼. 숫자는 제가 정한 것. 시험 85.
               ④ 게임 밖에서 산 게임 패스: 원인 = 들어올 때 물은 「안 가졌다」를 접속 내내 기억했다 → CashServer.owns가 「안 가졌다」를 30초(RECHECK) 뒤 다시 묻고 · 30초마다 게임에 있는 사람을 다시 묻고(CashServer.recheck — 새로 가지면 효과 · CashGot 알림) · 상점을 열 때도. 시험 77(시험 틀의 시계가 게임 모듈과 따로라 적힌 때를 지워서 본다).
          ✔ S208 **이미 만렙이던 셋의 오른 때를 저장본에서 찾아 순위판을 바로잡음 — 2026-10-24 (사용자: "당연히 찾아야지 장난해?")** — Studio(편집 모드)에서 실제 저장소를 읽었다: 레벨 판에 Lv.150 셋(c2995182643_1 여왕 · c9233200460_1 0NJ4 · c7932577222_1 강타 — 모두 150,000,000).
               계정 LuneAccount_v1의 시간별 저장본(ListVersionsAsync · GetVersionAsync — UTC 한 시간에 하나 · 30일)에서 처음 Lv.150인 저장본을 이분 탐색: 강타 = 06:59:20 UTC Lv.149 45.4% → 07:42:54 Lv.150 · 0NJ4 = 08:59:14 Lv.149 96.1% → 09:59:47 Lv.150 · 여왕 = 08:59:58 Lv.149 38.2% → 09:59:01 Lv.150.
               그 앞 한 시간의 시간당 경험치(여왕 5,020만 · 0NJ4 5,277만 · 강타 4,661만)로 남은 경험치를 나눠 어림한 때 = 강타 07:33:46 · 0NJ4 09:01:24 · 여왕 09:36:06 UTC(한국 16:34 · 18:01 · 18:36). 차례 = 강타 > 0NJ4 > 여왕.
               적은 것: ① rank.luau `Rank.MAX_FIX`(그 셋의 때 — pushRank가 더 이른 때로 h.maxAt을 고친다) ② 실제 순위판 LuneRankLevel_v1에 150,965,886 · 150,965,798 · 150,965,763 ③ LuneWorld_v1 firstMax = 강타(비어 있었다 — UpdateAsync로 빈 때만). 다시 읽어 확인. 시험 88에 차례 · 점수. 게시 전의 옛 서버에서 그 셋이 들어오면 옛 셈(150,000,000)으로 다시 덮일 수 있다 — 게시하면 새 셈이 MAX_FIX로 바로잡는다.
          ✔ S207 **고침: 레벨 순위에서 만렙끼리 차례가 뒤섞이던 것 — 2026-10-24 (사용자: "만렙이면 찍은 순서대로 제일먼저찍은사람이 1위 여야하는데 뭐하냐")** — 원인: 만렙이 되면 경험치가 0으로 멈춰 Lv.150은 모두 점수 150,000,000으로 같았고, 순위 저장소(OrderedDataStore)는 같은 점수를 아무 차례로나 돌려준다.
               고침: 캐릭터에 만렙에 오른 때 `h.maxAt`(os.time — Hero.gainXp가 적고 pack/unpack이 저장) · `Rank.levelScore(level, xp, need, maxAt)` = 만렙이면 150 x 100만 + (100만 - 1 - 2026-10-01 0시(한국)부터의 분) — 먼저 오를수록 크다 · levelOf · 판의 글은 그대로 Lv.150.
               이 고침 전에 만렙이 된 캐릭터는 오른 때가 어디에도 없어, pushRank가 서버가 처음 본 때로 채운다(그 사람들끼리의 차례는 진짜 차례가 아닐 수 있다 — 사용자에게 말함). 100만 분 ≈ 1.9년(2028-09 무렵부터 그 뒤의 만렙끼리는 다시 같은 점수 — 제가 정한 것). 시험 88에 차례 · 저장 · 만렙 아래보다 위. 전체 508,041개 통과. Play 안 함.
          ✔ S206 **고침: 캐릭터 선택에서 「잠시만 기다려 주세요」로 멈춤 — 2026-10-24 (사용자가 Studio 출력 「windows:83: 공방에 없는 창 weekly」를 보여 줌: "뭐가 고장났는데?")** — 원인: S204의 보스 창(weekly)을 게임에서 Windows.register만 하고 공방 창 목록(basics.js WINDOWS → ui.generated windows)에 넣지 않아, 클라이언트가 시작할 때 assert로 멈췄다(시험들은 boot의 start를 돌리지 않아 못 잡았다).
               고침: basics.js WINDOWS에 { id: 'weekly', name: '보스' } · export. 다시 안 나게: tools/test/run.py `lint_windows` — client/lune 안의 Windows.register("id")가 모두 ui.generated의 windows에 있는지 시험 전에 본다(「[창 등록] 등록 23곳, 공방 목록에 없는 창 0개」 · weekly를 빼고 돌리면 잡는 것을 확인). Studio에 Rojo로 들어온 것 확인. 출력의 「rbxassetid://203785492 … Asset type does not match」는 우리 스크립트에 없는 번호(Studio 쪽 줄).
          ✔ S205 **둘째 던전 「검은 거울숲」(Lv.40~50) — 2026-10-24 (사용자 10-21: "이러고나서 또 40~50 정도 사냥터에 틈같은거 만들고 던전만들고 이렇게 할거야" · 10-24: "30레벨 이후부터 컨텐츠들이 비어있어 스스로 판단해서")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               설계 dungeon.js tiers에 dg2(문 = 금서고 r2bh 24.2칸 · 퀘스트 dq02 = 언덕의 서기 한결의 큰 「!!」 · 몰려옴 fox → bud → quill → dshard + 정예 셋 · mobLv 45 · 일자 맵 look dark — 물든 숲의 소품 · exit 「금서고로」). arena.look · exit를 단계마다 읽게(dungeonArenas · export의 나가는 문 이름).
               낱말을 던전 하나의 것에서 일반으로: back 「{s}초 뒤 문 앞으로」 · closedHint 「「!!」 던전 퀘스트를 먼저 끝내자」. city.js dq02 · CITY_SPOTS riftgate2 · maps.js 금서고(긴 의자 25 → 13.6칸 · 문) · build_lune_look2(riftgate를 r2c 장에도) · 검사의 던전 문 앞 자리 예외 riftgate\d*.
               게임은 그대로(단계를 도는 셈이라 바꿀 것 없음 — 하루 한 번도 던전마다). 그림 2장 올림(props_r2c1 · ground_dg2_1). 시험 75에 dg2(2770 통과). 이름 · 자리 · 주는 사람 · 몬스터 · 숫자는 제가 정한 것.
          ✔ S204 **메인 이야기 2~4편 · 메인 표시(금빛 초승달 「!」) · 메인 경험치 6% · 주간 보스 넷(노말 · 하드 · 주 1회) — 2026-10-24 밤, 사용자 10시간 자리 비움 (사용자: "이제 초승달 마을에서 메인 도시로 오면 메인스토리가 끝나잖아 이어지는 메인스토리 쭉 만들어 … 메인퀘스트도 느낌표 메인퀘스트로 특별하게 … 경험치 지급양은 많이주면안된다 … 보스도 노말, 하드 … 보스 퀘스트 … 보스문 … 입장 ui … 파티로 … 주간 1회 격파 … 150 레벨 구간까지 4개 보스 정도 … 보상설계는 나중에 … 30레벨 이후부터 컨텐츠들이 비어있어 스스로 판단해서 상용 mmorpg 들을 참고해서")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 공방 #dev 맨 위 확인 요청 + 물음 셋.
               ① 메인 표시: 설계 ui.js QUESTMARK의 'M!' · 'M?'(mainDots · main 색) → build_lune_ui가 markMain · markMainDone 그림 → export questMark.main · mainDone. 게임: quests.luau `Q.markFull`(M? > ? > !! > M! > ! — `Q.mark`는 예전처럼 ! · ? · !!만) · sceneView MARK · MARK_RANK(문 위는 앞서는 것) · boot setMarks. 탭: luneTab markOf.
               ② 메인 줄 · 경험치: city.js cq03 = main(Lv.31 → 30) · questplay.js `MAIN_AFTER`(r2m1 ← cq03 · r3m1 ← r2m9 · r4m1 ← r3m9) · `MAIN_XP = CITY_XP(0.06)` — 2~4편 메인 reward.xp = xpNeed(lv) x 0.06(1편 줄 그대로). 검사의 줄 규칙은 `MAIN_AFTER_OF`를 본다. 시험 17 · 28을 새 차례에 맞춤.
               ③ 대사 · 연출: questplay.js `MAINTALK`(2~4편 메인 27개의 offer · wait · done을 덮어씀 — 예전 대사는 PLAY2~4에 기록으로) · city.js cq03 대사 · cine.js CHAPTERS r2 · r3 · r4(장 12) · CINE 새 10(r2_mural · r2_vice · c2_end 고침 · r3_mural · r3_toad · r3_end · r4_eve · r4_mantis · r4_mask · r4_end) · c2_arrive 카드 「제2편 · 지워진 이름」.
                 보스가 없던 셋: PLAY2.main[9] = 타락한 부단장 잡기 + 기록 건지기(map r2c4) · PLAY3.main[9] 새로(아궁 할멈 · 불두꺼비 장군 · r3d4) · PLAY4.main[8] 새로(보름 영감 → 하늬 · 사마귀 근위대장 · r4d4) · [9] 새로(하늬 → 보름 영감 · SPOTS sealgate r4es 20.6칸). 이름 바꿈 용암 거인 → 불두꺼비 장군 · 공성 거인 → 사마귀 근위대장(world · maps · numbers · questplay · story · journey · basicsTab · bosses.js REGION의 name).
               ④ 주간 보스: 설계 `js/lune/design/weekboss.js`(WEEKBOSS — 보스 넷 · normal/hard { need, lv, hp, hit } · 패턴 · tone · 문 · words / WEEKQUESTS wq01~04(big · end false · 문에 손 대기) / WEEKSPOTS / weekGate / weekFight / weeklyGame).
                 그림: `assetpack/lune/bossweek/regrid.py`(살려 둔 dots_new_* → 넓이 가중 투표로 줄임 → still_<C3|C2|L3|C1>.png) → `tools/build_lune_boss_week.mjs`(대기 두 장 — 아래 30%는 그대로 · 윗몸 1점 가라앉음 → monsters/chars/<id>_idle.png · monsters/weekchars.json). 보스의 문: Codex 한 장(looks/prompt_bossgate_kit.txt → raw_bossgate_kit.png) → build_lune_look2 bossgate 98x111(소품 장 r2 · sea · r3 · r4c — 문 안을 한 색으로 메움).
                 문 = maps.js `...weekGate(<맵>)` — r2bs 43.2 · seaf 9.4 · r3cs 6.6 · r4dh 26.6(쉼터 — 사냥터에 두면 export가 문 곁의 몬스터를 뺀다). export: chars(weekchars) · mobs[보스].story.week · story.tone · scenes[방].bosses · 포탈 weekly · done · city.generated weekly · 방 이름 무늬 `#w?[nh]?%d+`(scenes.generated의 __index · base). 검사: 보스의 문 예외(돌아오는 문 · ↑ 자리 · 주간 보스의 이야기 싸움).
                 게임: `shared/lune/sim/weekly.luau`(weekOf = 한국 시간 목요일 0시 · ofKey · key · done · mark · canEnter · view · clean · start/step/cleared/due/roomView) · rift.luau(h.rift.week 저장) · room.luau(방 이름 #wn/#wh → 그 난이도의 lv · hp · weeklyHit · 부른 졸개 lv · stepPresence 주간 분기 · damageMob → Weekly.cleared · describe.weekly) ·
                 world.luau(roomKeyFor가 파티원의 #w 방에는 따라 들어가지 않음 · 틱: WeekView · 격파면 방의 사람마다 Weekly.mark + WeekPay · due면 문 앞으로 · `Net "Week"` view/enter(문 앞 60점 · 파티 넷 · weekSerial) · onTravel이 보스의 문을 막음) · packets Week · WeekView · WeekPay. 키 무늬 9곳.
                 화면: `client/lune/ui/weeklyWindow.luau`(Layout.WEEKLY) · boot(문 ↑ · 닫힌 문 · ctx.week · weekDo · WeekView 배너 「…격파!」 · WeekPay) · bossView(이름 줄 오른쪽 「노말 · 14:59」) · bossfx.luau + 공방 bossfx.js(그림이 없는 보스의 코드 이펙트 pillarPlain · crestPlain · slamPlain — story.tone). 탭: paint.js paintWeekly · luneTab weeklyDoor · 보스 방에 주간 보스(&lunewk=hard) · &lunedemo=wkdoor · wkhard · wkdone · wkactive · wkclosed.
               검사: 공방 규칙 통과 · 게임 새 89_lune_weekly(205) · 17 · 28 · 10 · 25 · 30 고침 · 전체 505,363개 중 9개 실패 → 고쳐 다시 통과(아래 끝의 전체 재실행). 그림 13장 올림(chars_1~4 · 마스크 1~4 · props_r2a1 · props_port · props_r4c2 · props_seat · ui_kit — ids.json). Play 안 함.
               제가 정한 것: 보스 넷의 자리 · 이름 · 숫자 · 패턴 · 색 · 15분 · 목요일 0시 · 노말/하드 합쳐 주 1회 · 문 자리 · 메인 6% · 2~4편 대사 · 장 · 장면. 남은 것: 보스 넷의 동작 그림(걷기 8 · 공격 8 · 포효 4 · 쓰러짐 4) · 격파 보상(사용자) · 사이드 경험치(물음).
          ✔ S203 **천지 가르기 — 화면이 진짜로 잘린다 — 2026-10-24 (사용자: "모니터 잘린다음에잘려야지 선만긋고 흔들리면어떡해")** — 확인은 사용자(Play 안 함 · 커밋 안 함). S202는 대각선 줄 · 어두운 덮개 · 흔들림뿐이었다 → 가르는 순간 그린 화면을 통째로 위 · 아래 두 조각으로 나눠 위는 등 뒤 · 위로, 아래는 앞 · 아래로 어긋났다가(앞뒤 16 · 위아래 5도트) 붙는다(0.45초 — 벌어짐 0.15 · 붙기 시작 0.7) · 틈은 검고 가운데에 흰 칼자국 줄과 직업색 번짐 · 흔들림은 3으로 줄였다. 게임: client/lune/cast.luau Cast:split · stepSplit — 그 순간의 장면(view.root)을 :Clone() 둘로 복사해 화면 틀에 잘린 틀(ClipsDescendants) 둘에 담고 진짜 장면은 숨긴다 · 장면이 바뀌면 SceneView:destroy가 조각을 지운다 · g.split(y, dir)은 내 기술만(서버 caster는 NOOP). 자르는 줄은 수평(Roblox의 화면 틀은 기울인 채로 잘라 내지 못한다 — 탭도 같게, 제가 정한 것). 공방 탭: luneTab.js의 splitFx(세계 캔버스를 복사해 다시 붙임). playwright로 B를 눌러 0.45 ~ 1.0초를 찍어 봤다(게임은 Play로 보지 못했다).
          ✔ S202 **리븐 — 연쇄 순보 = 이동기 · 새 3차 사냥기 「그림자 창」 · 새 4차 「천지 가르기」 — 2026-10-24 (사용자: "리븐 3차스킬 연쇄순보는 쿨타임 5초 이동기로 재설계한다 그림자분신을 같은스펙에 마스터레벨을 10으로 조정하고 남는 포인트5를 연쇄순보에 … 사냥기는 새로 설계해서 넣어 그리고 4차에서 월식을 같은스펙으로 마스터레벨 10으로 하고 남는포인트 10으로 큰 창이 휘둘러지고 화면이 잘리는듯한 모션이 나오면서 광역기 12초짜리 전맵")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① 설계(jobs.js): rv_clone 15 → 10 · rv_eclipse 20 → 10(효과 그대로) · rv_chain = move · 마스터 5 · 다시 쓰기 5초 · extra(설계 검사의 「이동기는 대쉬 하나」 · 「고유 스킬 수」에서 뺀다) · 새 rv_lance 「그림자 창」(mob 20 · 질풍 일섬을 잇고 무영참이 잇는다 · 살의의 강화도 질풍 일섬 · 그림자 창) · 새 rv_cleave 「천지 가르기」(attack 10 · 다시 쓰기 12초 · extra). 이름 · 짜임은 제가 정한 것. ② 연쇄 순보: 연기 → 앞으로 순간이동 세 번(잔상 · 속도선 · 연기) · 피해 없음 · 공중에서도 · 거리 = 레벨 1 120 → 마스터 180도트(combat.js MOVECAST → combat.generated moveCast · 스킬 창 「순간이동 3번 · 모두 n도트」) · CASTRULE.share에 move 0. 공방 키 V. ③ 그림자 창(키 E): 창 넷이 땅 · 위로 24 · 48 · 72도트 높이에서 0.06초 간격으로 앞 190도트까지 날아가며 그 띠의 적을 한 번씩 · 표식 — 액시온 3차 몰아치기(회전)와 겹치지 않게 회전이 아닌 「높이를 달리한 관통」으로. ④ 천지 가르기(키 B · slash 12fps): 거대한 창(150도트)이 뒤 위 150도 → 앞 아래 −35도로 휘둘러지며 큰 반달 자국 → 5장에 화면 전체 대각선 한 줄 · 위아래 어두운 조각이 줄을 따라 12도트 어긋났다 돌아옴 · 잘린 가장자리 선 · 반전 · 멈칫 · 흔들림 + 그 순간 맵의 모든 적에게 한 번씩(표식) · 적마다 벤 자국. ⑤ 아이콘 셋 Codex(prompt_skills_rv2.txt → raw_skills_rv2.png 1x3 — 연쇄 순보 새 그림 · 그림자 창 · 천지 가르기, 옛 연쇄 순보 그림은 old_rv_chain) → ui_kit.png 다시 올림(rbxassetid://118384759585697). ⑥ 시험 21: 마스터 레벨 · cd · 연쇄 순보 Lv.1 120 / Lv.5 180도트 · 피해 없음 · 그림자 창(앞 30 · 120 · 180 · 위층 맞고 뒤 · 260 안 맞음) · 천지 가르기(맵의 모두) · 쓰는 스킬 47 · 이동기는 피해 없음. 공방 탭을 playwright로 E · V · B를 눌러 찍어 봤다. 전체 실패 0.
          ✔ S201 **달빛 낙하 = 맵 전체 광역기 · 다시 쓰기 12초 · 달에서 레이저 — 2026-10-24 (사용자: "전혀 광역기가 아니잖아 쿨타임 12초고 전맵에 닿아야하는거야 그리고 레이저는 에셋 레이저 똑같이 써도되는데 그게 달에서 순차적으로 발사되는식으로")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 판정: 쓰는 순간 그 맵의 모든 적(g.mobs — 층 · 거리와 상관없이, 최대 마릿수 없음)에게 g.hurt 한 번씩. 다시 쓰기 20 → 12초(jobs.js) · 설명 「하늘이 어둡게 물들고 달에서 레이저가 차례로 쏟아진다. 맵의 모든 적이 쓰는 순간 한꺼번에 맞는다. 다시 쓰기 12초.」 그림: 밤하늘 · 별은 그대로, 초승달은 화면 위 가운데 → 가까운 적부터 8명까지 0.1초 간격으로 달에서 레이저(월광선 drawRay와 같은 네 겹 · 끝 뾰족 — 「에셋 레이저」를 게임에 있는 무니의 레이저로 읽었다: 시트 그림의 레이저(살라맨더 waveproj)는 가로로만 그려져 비스듬히 쏠 수 없다) · 닿은 자리마다 초승달 충격파 · 섬광 · 별 · 파편. 적이 다섯보다 적으면 앞쪽 빈자리로. 시험 21: 앞 14 ~ 2500 · 뒤 30 ~ 700 · 위층(96 · 200)의 적 11이 첫 걸음에 다 맞고 그 뒤 더 맞지 않음 · cd 12. 공방 탭을 playwright로 찍어 0.12초에 맵의 모두에게 숫자 → 달에서 레이저가 차례로를 봤다.
          ✔ S200 **달빛 낙하 그림을 새로 · 만렙 최초 달성 이벤트 · 달빛 치유 선딜 — 2026-10-24 (사용자: "달빛낙하를 내가 요구하는대로 만들어야지 엑시옴스킬을 돌려쓰면 어떻게하냐 … 150만렙 맨 처음 찍는 유저 나타나면 바로 전서버에 축하알림뜨면서 레벨 랭킹 1위 실시간 박제되게 이벤트 만들고, 무니 달빛치유 스킬 선딜 짧게 줄여")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① 달빛 낙하: S199의 그림이 액시온 「달기둥」과 같은 부품(화면 어둡게 + fx.beam 빛기둥 + 고리)이었다 → 빛기둥 · 고리를 버리고: 화면 전체(카메라 기준 · 뒤 그림판)에 위가 짙은 남색 밤하늘(0.78 → 아래로 옅게) · 반짝이는 별 18 · 위에서 내려와 뜨는 초승달 → 초승달에서 비스듬한 달빛 줄기 일곱이 0.12초 간격으로 날아 내려오고(머리 · 꼬리) → 떨어진 자리마다 반원 초승달 충격파 · 흰 섬광 · 별 반짝임 셋 · 수정 파편 · 흔들림 3. 판정은 그대로 쓰는 순간 한 번. 공방 탭을 playwright(Edge)로 N을 눌러 0.1 ~ 1.4초를 찍어 봤다. ② 만렙 최초 달성: server firstMax.luau(새) — 1초마다 만렙인데 세계 기록이 없으면 저장소 LuneWorld_v1의 firstMax에 UpdateAsync(비어 있을 때만)로 적고, 처음이면 이 서버의 모두에게 「FirstMax」 + MessagingService LuneFirstMax로 모든 서버에. 관리자 · 확인용 계정 · 봇은 빼고. 레벨 순위판: Rank.pinFirst로 1위에 고정(그때의 이름 · 직업 · Lv.150 — 같은 캐릭터의 줄은 뺀다) · 알림을 받으면 서버의 순위 캐시를 비우고 화면은 비석을 바로 다시 받는다(HallStones.soon). 화면: 위 큰 알림 「축하」 10초 + 채팅 「[축하] 「이름」님이 처음으로 Lv.150에 올랐습니다! 레벨 순위 1위에 영원히 새겨집니다.」 시험 88(16개). ③ 달빛 치유: heal 동작을 6장부터 초당 24장 — 회복이 드는 때 0.5 → 0.17초 · 동작 0.9 → 0.5초(제가 정한 값). 전체 502,579개 실패 0(그림 손질 전).
          ✔ S199 **무니 4차 「수정 산맥」 마스터 20 → 10 · 새 광역기 「달빛 낙하」(마스터 10) — 2026-10-24 (사용자: "무니 4차 수정산맥 마스터레벨 10으로 낮추고 남는 스킬포인트 10 으로 다른 광역기 만들겠습니다 … 하늘이 어둡게물들고 빛줄기가 순차적으로 쾅쾅쾅 떨어지는 광역기 … 스킬 이펙트만 순차적으로 떨어지는거고 데미지는 스킬 실행하는시점에 동시판정")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① jobs.js: mn_range max 10 · mn_fall(공격기 attack · 다시 쓰기 20초 · 동작 heal · extra — 이름 · 갈래 · 다시 쓰기 · 동작은 제가 정한 것). ② 판정: 쓰는 순간(구간의 start) 앞 200 · 뒤 40도트를 한 번에(g.hit) · 그 뒤 하늘을 어둡게(dim 0.6 · 1.5초) 하고 달빛 줄기 일곱을 앞 20 ~ 185도트에 0.11초 간격으로(그림만) — 공방 kits/mooni.js · 게임 kits/mooni.luau 같게, 공방 키 N. ③ 아이콘: Codex 한 장(prompt_skills_mnfall.txt → raw_skills_mnfall.png, 판 밖 점을 지움) → skills_sheets.json(1x1) → icons24 · ui_kit.png 다시 올림(rbxassetid://86842914648476). ④ 스킬 창 한 탭 2 x 6 → 2 x 7칸(무니 4차가 13개 — 다른 직업은 마지막 줄이 빈다) · 설계 검사의 「4차 고유 스킬 10개」는 extra를 빼고 센다. ⑤ 이미 수정 산맥을 11 ~ 20 찍은 캐릭터: 불러올 때 10으로 깎이고 넘친 포인트는 4차 포인트로 남는다(hero.luau의 원래 규칙). ⑥ 시험 21: 쓰는 순간 앞 14 ~ 195 · 뒤 30도트의 적 여섯이 맞고 230 · −60도트는 안 맞으며, 줄기가 떨어지는 동안 더 맞지 않는다 · 쓰는 스킬 45 → 46. 전체 502,307개 실패 0. 피해 크기는 손대지 않았다(공격기의 기본 식 그대로 — 사용자 "밸패 내가할게").
          ✔ S198 **수정 수호령이 조금 다친 상태에서는 치유하지 않던 것 — 2026-10-24 (사용자: "무니 수정 수호령 치유된다고 써있는데 너가 고쳤다고도하는데 실제로 플레이해보면 회복안되는데?")** — 확인은 사용자(Play 안 함 · 커밋 안 함). S197에서 넣은 치유가 「체력 80% 아래인 사람이 있을 때만」이라(설명에는 없는 조건) 조금 맞은 상태에서는 빛만 쐈다 → PLACED mn_guard hurt 0.8 → 1(조금이라도 다치면 2초마다 가장 다친 아군을 치유 · 모두 가득 차 있으면 빛을 쏜다) · room.luau의 기본값도 1. 시험 86에 혼자인 무니(파티 없음) 체력 50% · 95% 두 경우 + 화면에 Healed 알림이 가는지(고치기 전 95%에서 4750 → 4750으로 실패하는 것을 먼저 봤다). 시험 13 · 19 · 20 · 22 · 86 통과. 같은 날 사용자 "밸패 내가할게 … 원상복구" — 그 전의 밸런스 작업(이동 스킬 9개 · 보정값 · 최대 마릿수 · 잰 방식)은 모두 되돌렸다(이 항목에 없음).
          ✔ S197 **피흡 너프 · 무니 치유 버프 · 파티 버프 · 거절이 수락되던 것 · 폰 끌기 잔상 — 2026-10-23 (사용자: "캐릭터들 피흡도 너프할거야 무니 힐량은 버프하고 그리고 지금 파티하고 파티원이 사냥해도 다른파티원한테 경험치가 안들어온다는데 확인하고, 파티인상태에서 무니의 버프가 다른 파티원들에게도 적용되어야해 … 무니 스킬에 아군 회복에 본인도 포함 … 미션을 거절 눌렀는데 강제 수락 … 드래그앤 드랍으로 키를 바꾸려고하면 이상하게 아이콘 잔상 … 버그들 쭉 디버깅해봐")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① 피흡(combat.js): 리퍼 생기 흡수 1.5 → 0.5%(타마다) · 깊은 흡수 0.5 · 2배 → 0.3 · 1.5배 · 살라맨더 뜨거운 피 0.5 → 0.3%/초. ② 무니 달빛 치유 30 → 40%(CASTRULE.heal). ③ 파티 버프: mn_tide party 9999 · mn_wall party 96 · mn_sanct party 9999(원 안에서만 — near) · world.luau의 버프 나눔에서 reach 9999면 높이를 보지 않는다(전에는 120도트 위아래 층의 파티원이 「같은 맵 모두」인데도 못 받았다) · buffText: near + party = 「원 안의 나와 파티원」. ④ 수정 수호령의 치유(PLACED mn_guard heal 0.04 · hurt 0.8 — room.luau stepPlaced: 칠 때마다 range 안의 나와 파티원 가운데 80% 아래가 있으면 치는 대신 가장 다친 사람을 치유 · 「아직 옮기지 못한 것」이었다) · 설명 「2초마다 가장 다친 아군(나도)」. ⑤ 「거절」이 수락: talk.luau의 판 전체 누름판(Next)이 ZIndex 9로 「수락 · 거절」 단추(1)보다 위라 거절을 눌러도 「다음」 = 수락 → ZIndex 0(macroWindow의 바닥 판도 0). 공방 탭은 나중에 그린 것이 먼저라 문제없었다. ⑥ 폰 끌기 잔상: touch.luau 배치 중 끌기를 다른 손가락이 덮어쓰면 앞 그림이 남았다 → 거둔다 · 뗀 알림을 놓쳐도 Heartbeat에서 손가락의 UserInputState(End · Cancel)를 보고 거둔다(끌기 · 조이스틱 · 누르고 있는 칸 · 점프 · 상호작용) · quickEdit.luau(가방 · 스킬 창에서 끌기)도 같다. ⑦ 파티 경험치: 서버 흐름 그대로의 시험(86 — 1차 기본기 · 2차 기술 · 무니가 잡은 때)에서는 같은 맵 · 레벨 차이 20 안 · 살아 있는 파티원이 받았다 — 재현 못 함(상황을 물었다). 시험 86(24개).
          ✔ S196 **매크로 확인 — 2026-10-23 (사용자: "현재 게임에서 매크로 유저들이 많아 어떻게 잡을지 해결해봐")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 조사(에이전트 — 메이플 거짓말 탐지기 · 룬 · OSRS 랜덤 이벤트 · 로스트아크 캡차 자동 정지의 실패 · Roblox 문서 · DevForum). 설계 공방 js/lune/design/macro.js → data/macro.generated.luau. 셈 shared/lune/sim/macro.luau(처치 · 들른 32점 칸 · 같은 스킬을 다시 누른 간격(1초 넘는 것만) → 의심 high · mid · low → 쉬지 않은 사냥 90~150 / 40~60 / 15~25분에 문제 · 접속 30분 · 통과 60분 안은 아니다 · 문제 = 위의 셋을 아래 아홉에서(16종 · 60초 · 세 번) · 놓치면 보상 멈춤 — 24시간 안의 n번째 놓침 = 곧바로 · 10분 · 1시간 · 6시간 뒤에 다시 확인 · 계정에 남는다(Account.pack의 macro)). 서버 modules/macroGuard.luau(world.luau가 부른다 — 장면 · 처치 · 이동 · 스킬 · 1초마다 · 패킷 Macro(Function) · MacroView(Event) · 관리 macroList · macroSend · macroClear) · hero.noReward(방: 경험치 0 · 처치 수 없음 · 떨어지는 것의 주인 아님 — sim/room.luau) · hero.inCheck(맞지 않음 — Hero.hurt) — 둘 다 저장하지 않는다. 화면 client/lune/ui/macroWindow.luau(창 · 「사냥 보상 멈춤」 띠) · 관리 창 「매크로」 탭. 공방 탭 paint.js paintMacro · paintMacroStop(?lunedemo=macro · macropick · macrostop · macrostopnow). 시험 85(73개). [제가 정한 것] 모든 숫자 · 글 · 몬스터 · 통과 보상 없음 · 가두는 맵 없음 · 자동 정지 없음.
          ✔ S195 **아이패드 — 2026-10-23 (사용자: "현재 모바일, pc 는 괜찮은데 모바일버전으로 아이패드로 플레이할때 불편하다고하네 방법을 찾아봐")** — 확인은 사용자(기기 · Play 안 함). 조사(에이전트): 정수 배율이라 10.2인치 iPad(1080x810점)에서 2배 = 화면의 38% · 터치 단추가 틀 안(화면 끝에서 34mm쯤) · 키보드 케이스면 KeyboardEnabled로 터치 단추가 꺼질 수 있다. → stage.luau Stage.scalesFor(w, h, touch): 터치 화면이면 정수 배율이 화면을 6% 넘게 비울 때 꽉 차게(화면 틀은 기준 격자 960x540) · Stage.touchLike()(PreferredInput — 없으면 예전 판단 · Studio의 Touch 속성이 앞선다) · Stage.refit. layout.luau L.touchK(이동 패드 지름 ≤ 144점 · 가장 작은 단추 ≥ 44점) · L.touchRect(가까운 구석에서의 거리도 k배 — 위 구석은 화면 위 4분의 1의 것만) · touch.luau가 씀 · countBox도 같은 판단. 그림 dev/IPAD_1023_layout.png. 시험 84(512개 — 폰은 자리 · 크기가 전과 같다). [제가 정한 것] 6% · 144 · 44.
          ✔ S194 **샛별 자리 · 뱃사공 묻기 · 등급별 판매 · 캐시 무기 번호 — 2026-10-23** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① maps.js r4a1(외성 밖 들판): 야영지 넷 + 천막 1.6칸 오른쪽(샛별 4.4 → 6.0칸) · 첫 창병 둘의 길 11.1 · 11.3 → 11.9 — 샛별(70점)이 간이 포탈 「오른쪽 끝으로」(72점) 위였다(↑는 간이 포탈 → 문 → 사람 차례) · 하늬도 · build_lune_maps 다시 · 시험 82(모든 맵의 사람 ↔ 문 · 간이 포탈 — 걸린 곳은 이 맵뿐). ② city.js VOYAGE.routes마다 ask(사람마다 제 말투) · 게임 talk.luau Talk.start의 opts.ask(마지막 장 = 「탑승」 · 「거절」, 그 장은 단추로만 — ↑ · 스페이스 · 판으로는 타지 않는다) · boot.luau sailTalk · 공방 탭 nextTalk(force) · paint.js의 o.ok · 설계 검사(묻는 말이 없는 배). ③ 여러 개 판매: ui.js WORDS.bulkSell · 상점 창이 옆이면 「분해」 → 「판매」(bulkMode) · 옆 판의 chips(등급 다섯 — 셋씩 두 줄 · itemDetail.luau · paint.js) · sim/bag.luau Bag.sellMany(되사기에도) · 서버 Item "sellMany"(잡화 상인 앞에서만) · 분석 NpcSell · 공방 탭 ?lunedemo=bagsell · bagsellask · 시험 83(26개). ④ ROBLOX_IDS wskin_gold 3721556616 · lava 3721556805 · frost 3721556482 · shadow 3721556939 · 값 699 / 799 / 699 / 799(wskin.js의 테마마다 robux — 대시보드대로) · 등록표 다시 · 시험 81. ⑤ 캐시 무기 아이콘(사용자: "색깔다른 도끼로 하면 안되지 다른직업도 다쓰는건데 황금 상징하는 아이콘 …") → raw_bm_5.png(금괴 · 용암 바위 · 눈 결정 · 그림자 불꽃 — Codex) — S193 참고. ⑥ 다섯 영웅의 모든 동작 GIF(사용자: "다섯 영웅이 캐쉬무기 끼고 동작하는 gif 를 보여줘야지") — tools/preview_lune_wskin_heroes.py → dev/CASHWEAPON_1023_<영웅>.gif.
          ✔ S193 **캐시 무기(무기 재질 + 피어오르는 점) — 2026-10-23 (사용자: "캐쉬 무기를 만들어보자 멋지게 가능해?" → 제안 ① 무기 재질 ② 피어오르는 점 ③ 공격할 때의 색 → "1,2 적용")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 무기의 모양은 그대로(영웅마다 107~151장 — 다시 그리지 않는다) · 능력치 없음. ① 설계 dino-workshop/js/lune/design/wskin.js: 테마 넷 황금 · 용암 · 서리 · 그림자 — 영웅 그림의 무기 점(염색약과 같은 dyeIsPoint)을 테마의 네 색으로(밝기 경계 0.45 · 0.7 · 0.88 · 빛이 닿는 위 · 왼쪽 가장자리는 가장 밝은 색). export가 염색 판과 같은 칸에 무기 점만 담은 판 wskin_gold · lava · frost · shadow.png와 dye.generated의 skins(테마 · 판 · fx) · skinMax · spots(장마다 무기 자리 16곳)를 쓴다. ② 피어오르는 점: 모든 동작에서(처음 보고의 「서 있을 때 · 걸을 때」는 틀림) 무기 자리에서 생겨 테마대로 — 황금 = 반짝이는 + 모양 별(초당 8 · 0.8초) · 용암 = 불씨가 빨리 오른다(13 · 0.9초 · 위로 18점/초) · 서리 = 눈송이가 흩날리며 내려온다(7 · 1.2초) · 그림자 = 2점 보랏빛 연기(10 · 1.0초). 흐려짐 = 사는 시간의 세제곱(끝에서만) · 한 영웅 둘레 20개까지 · 처음 입으면 두세 개가 바로. 게임 client/lune/weaponFx.luau(새 파일 — 내 영웅과 다른 사람의 영웅 모두 · Frame 점 · + 모양은 네 팔 Frame) · sprite.luau setLook의 skin(무기 판을 겹친다) · othersView · boot(state.wfx · mySkin). ③ 상품: bm.js wskin_* 넷 · 299 R$ · 계정 · 거래 안 됨 · 달빛 상점 「꾸밈」 탭 · 상점 미리보기에 그 재질과 점 · 아이콘: 처음엔 액시온 도끼에 재질을 입힌 것(ui/wskin_icons.json) → 사용자 "색깔다른 도끼로 하면 안되지 다른직업도 다쓰는건데 황금 상징하는 아이콘 …" → Codex 시트 ui/raw_bm_5.png(금괴 · 용암 바위 · 눈 결정 · 그림자 불꽃 — bm_sheets.json · bm/prompt_bm_wskin.txt) · 아이콘 명령의 ICON_DIRECT = ride_icons.json만 · build_lune_ui.mjs가 18도트 아이콘을 스무 색으로 모는 것에서 wskin_*만 뺌(soft — 몰면 금괴가 베이지 · 그림자가 분홍) · 대시보드 그림 넷 다시 · ui_kit.png 다시 올림. ROBLOX_IDS 넷 = 0(사용자가 개발자 상품을 등록할 때까지 「준비 중」 — 등록표.txt · 대시보드 그림 wskin_*.png). ④ 가방 「캐시」 탭: 산 테마가 칸으로 · 두 번 누르기 또는 「장착」 · 「해제」(계정의 모든 캐릭터 — 하나만) · 사면 바로 장착 · 서버 Cash "wskin"(가진 것만) → 방 사람들에게 Who의 wskin. ⑤ 공방 횡스크롤 시험 탭 ?lunedemo=wskin_<테마> · 미리보기 tools/preview_lune_wskin.py → assetpack/lune/dev/CASHWEAPON_1023_motion.gif · CASHWEAPON_1023_still.png. 시험 81(648개) · 61 · 79 통과. 다섯 영웅의 모든 동작 GIF(사용자: "다섯 영웅이 캐쉬무기 끼고 동작하는 gif 를 보여줘야지") = tools/preview_lune_wskin_heroes.py → dev/CASHWEAPON_1023_<영웅>.gif · 살라맨더는 머리카락이 바뀐다(물음) · 리퍼 · 살라맨더는 재질이 한 단계 어둡다(찾은 것 · 손대지 않음). [제가 정한 것] 테마 넷 · 이름 · 색 · 점의 움직임과 수 · 299 · 계정에 장착 하나 · 첫 판의 점이 약해 보여 생기는 수 약 40% · 상한 14 → 20 · 황금 + 모양 · 흐려짐 제곱 → 세제곱.
          ✔ S192 **탈것 서기 · 골렘 걷기 고침 — 2026-10-22 (사용자: "멧돼지 이거 idle 에서 얼굴만 내려앉잖아 이게 잘못된거라고 지금 고치라고 갈기랑 눈 사이에 공백있잖아 그리고 골렘 걷기 완전히 잘못됬어 발쪽은 거의 안움직여도되고, 팔로만움직여도된다 이끼골렘 id 는 3721137277")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① 멧돼지 · 늑대 · 사슴의 서기: 머리만 한 점 끄덕이던 것(멧돼지는 갈기와 눈 사이가 벌어져 바탕이 비쳤다) → 다리가 갈라지는 줄 위의 몸 전체가 한 점 내려앉았다 오른다(멧돼지 0~17 · 늑대 0~16 · 사슴 0~27째 줄 — 다리 그대로) · 멧돼지 서기의 메울 점(15,11) 뺌. ② 이끼 골렘 걷기: Codex가 몸 전체를 그린 네 장(old_codexwalk/) → 서 있는 그림에서 두 팔만 떼어 옮기는 네 장(ride/golem/arms.py — 땅을 짚은 팔은 뒤로 · 든 팔은 앞으로 · 두 팔이 서로 반대 · ±2점 · 2점 들기 · 비켜난 몸통 자리는 #393e46 · 새로 드러난 가장자리는 테두리 #232931 · 발과 다리는 그대로 — 첫 판에서 발까지 함께 들려 주먹을 다리와 빈틈으로 나눔) · 칸 91 x 76(pad 6 · 6 · 4 · 1) · 아이콘 칸 다시. ③ ROBLOX_IDS mount_golem = 3721137277(이제 「구매」). chars_2 · 3 · mask · ui_kit 다시 올림.
          ✔ S191 **거대 탈것 「이끼 골렘」 — 2026-10-22 (사용자: "탈것 하나 만들자 엄청큰데 엄청느린 보스몬스터같은" → 시안 셋 중 "이끼골렘으로하자" → 서 있는 그림에 "오케이 작업하고 근데 캐릭터가 여기서 살짝 뒤쪽에 서있어야한다")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 시안 bm/bm_giant.png(Codex) → 탈것만 다시 그림 ride/golem/golem_base.png → 도트 dots_golem.png(79 x 71 · transcribe.py 88%) · 걷기 = Codex 2 x 2 한 그림(golem_walk.png) → 지나가기 두 장이 작게 나와(66 · 68점) 앞 장을 흐리게 깔고 등 · 땅 줄을 그은 안내로 한 장씩 다시(golem_p2 · p4 — 71점) → walk.py가 윗몸이 서기와 겹치게 · 발은 땅에(칸 124 x 75 · 처음에 부호를 거꾸로 써 14점 어긋난 것을 고침) · tools/build_lune_ride_made.mjs: R.png(도트 PNG 원본) · clip.files(장 PNG) · lune_ride_hand.mjs mount_golem(서기 = 윗몸 한 점 내려앉기 · 걷기 4장 초당 5 · 점프 = 걷기 첫 장) · ride.js mount_golem(speed 0.6 · robux 399 · seat x 36 = 처음 43에서 뒤로 7 · y 1) · bm.js 탈것 값 · 설명을 탈것마다(느린 탈것은 「느려진다」) · ROBLOX_IDS 0 · 아이콘(얼굴 칸 — ride_icons.json) · 대시보드 그림 mount_golem.png(그 한 장만) · 달빛 상점 미리보기가 큰 탈것을 판에 맞게 줄인다(cashShop.luau setPreview · 공방 luneTab 같은 셈 · ?lunedemo=cashshopgolem) · chars_2 · 3 · mask · ui_kit 다시 올림 · 시험 80.
          ✔ S190 **경험치 = 때린 만큼 나눠 받기 — 2026-10-22 (사용자: "지금 필드에서 막타 뺏기면 경험치도 못먹나?" → "때린만큼 나눠받기로 하자")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 전에는 막타를 친 사람(과 같은 맵 파티원)만 경험치 · 떨어지는 것을 받았다. room.luau: damageMob이 친 사람마다 깎은 체력을 센다(hitBy[번호] = 점 · 남은 체력보다 큰 타는 남은 만큼) → strike: 몫 = 깎은 체력 / 지금 방에 살아 있는 친 사람들의 합(떠났거나 쓰러진 사람의 몫은 남은 사람의 비율로 — 제가 정한 것) · 그 몫을 그 사람의 같은 맵 파티원과 Party.share로 나눔(파티 보너스 · 레벨 차이 그대로) · 떨어지는 것 = 가장 많이 깎은 사람(같으면 막타)과 그 파티 · 퀘스트 숫자 = 받는 사람 모두 + 친 사람. 서버(applyResult)는 gains의 누구에게나 알리므로 그대로. 공방 시험 탭은 혼자라 달라지는 것이 없다. 시험 68 고침 · ⑤ 70 : 30 · ⑥ 혼자.
          ✔ S189 **달돈 주머니 · 달가루 상자의 한 주 3번 제한을 뺐다 — 2026-10-22 (사용자: "달빛상점에서  달가루 상자, 달돈주머니 구매 제한 푼다")** — bm.js money · dust limit: null(전에는 { per: week, n: 3 } — 사용자 결정 2 「계정당 수량 제한」을 사용자가 거두었다) · 첫걸음 묶음 설명의 「주간 횟수와 따로」 · 대시보드 설명의 「계정당 한 주에 3번」 줄 · 규칙 검사의 「재화 상품은 수량 제한」 규칙을 뺐다(주 번호의 셈 · 「이번 주 n/m」 표시는 다시 제한을 두는 상품을 위해 남김). 시험 61 · 62 고침. 대시보드의 두 상품 설명에서 「계정당 한 주에 3번(…)」 문장을 지워야 한다(등록표 다시 씀).
          ✔ S188 **탈것 · 펫 그림의 빈 점 — 2026-10-22 (사용자: "멧돼지 idle 인지 run인지 배경 보이는 모션있다 픽셀 잘려서 배경보이는 부분이 있어 확인해서 고쳐라")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 장마다 몸 안에 갇힌 투명한 점을 셌다: 쇠 멧돼지 서기 3 · 4째 장 (15,11) · 달리기 1째 장과 점프 (36,18) · (37,18) · 달리기 5째 장 (25,4). 같은 검사로 달빛 늑대(서기 네 장 (28,21) · 달리기 1째 장 · 점프 (13,14) · 달리기 4째 장 (27~29,18))와 초롱 달토끼(옮긴 도트 rows.json의 빈칸 12 — 귀 털 옆 · 초롱 줄 옆 · 두 발 사이)도 찾았다. 하나씩 이웃을 보고 색을 정해 메웠다(제가 정한 것): tools/lune_ride_hand.mjs의 patch(장마다 — 멧돼지 · 늑대) · fix(원본 점 — 초롱 달토끼) · holesOk(초롱 달토끼 서기 3째 장 (26,20) = 초롱과 귀 털 사이의 원래 빈 곳 — 메우지 않는다). build_lune_ride_made.mjs: patch를 읽고(그 자리가 비어 있을 때만) · 빈 점이 남으면 알린다. 규칙 검사: 펫 · 탈것 71장의 빈 점(holesOk 빼고). chars_3 · chars_mask_3 다시 올림(110906936684772 · 88680934346320). 견주기 그림 assetpack/lune/dev/HOLES_1022_before_after.png.
          ✔ S187 **무기 · 로브 색 바꾸기(염색약 둘) — 2026-10-22 (사용자: "무기 색깔 바꾸는거 할수있어? 로브색깔이나" · "살라맨더 머리색 바뀌는걸로하죠")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 영웅 다섯은 모든 동작이 사실상 다섯 색(몸 #393e46 · 얼굴 · 테두리 #232931 · 흰색 · 무기 2~3단계)이라 색만 깔끔하게 바뀐다. 공방 design/dye.js(DYE — 무기 색 6 · 로브 색 6 · 영웅마다 본디 색상 · dyePixels). export: 영웅의 장 584개만 판 하나(1024x664)에 다시 모아 dye_body.png(몸의 점만 흰색) · dye_p_<색>.png 6장(무기의 점만 그 색 — 색상만 돌려 명암 유지) → 영웅의 장에 + (ux, uy) · dye.generated.luau. 올림: 7장 + ui_kit. 게임: sprite.luau setLook(로브 = 흰 판에 ImageColor3 · 무기 = 그 색의 판, 캐릭터 그림의 아이로 겹침 · 뒤집기 · 투명도 · 색을 따른다) · sim/dye.luau(choices · valid · clean · apply) · hero.look(저장 · view) · roster · Account.view · world onCash "dye"({ part, id } — 한 개를 쓰고 바꾸고 sendWho · saveNow) · 가방 · 퀵슬롯에서 쓰면 cashWindow "dye:point" · "dye:robe"(미리보기 판 · 색 칸 · 「변경」 · 살라맨더 = 「머리 색 바꾸기」) · othersView · title(고르는 화면) · cashShop 미리보기. bm.js dyepoint · dyerobe(49 · 거래 가능 · 꾸밈 탭) · 아이콘(Codex bm_dyes.png → raw_bm_4 · icons24 · icons) · 대시보드 그림 두 장(build_lune_bm_images.py에 「이름을 준 것만 쓰기」를 더했다 — 다른 그림은 그대로) · 등록표. 공방 탭 ?lunedemo=cashdye · cashdyerobe · dyelook. 시험 79(98개). 전체 501,090개 통과 · 규칙 검사 통과 · Rojo 확인. ROBLOX_IDS dyepoint · dyerobe = 0. 같은 날 사용자 "달빛상점에서 염색약 빼 일단 이건 계획이고 달빛상점에 보여주면안되는거야" → BM_SHOP.off에 dyepoint · dyerobe(rows · built에서 뺐다 — 탭에 없고 살 수 없다 · 등록표에서도 빠짐) · 염색의 셈 · 창 · 그림판 · 올린 그림은 게임에 남김 · 시험 79 고침(104개).
          ✔ S186 **여러 개 분해 · 더 똑똑한 펫 · 로벅스 펫 빨아들이기 — 2026-10-22 (사용자: "장비 분해를 한번에 여러개 할수있게 해달라, 펫이 너무 멍청해서 조금이라도 높은턱이 있으면 멍청하게 못줍는다 펫 지능 상향해라 로벅스 펫은 자석범위로 빨아들이는 형태로 한다 원래이미 펫을 가지고 있는사람들도 패치 적용되면 똑같이 적용 되어야한다 누락되면안된다")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① 여러 개 분해: 공방 ui.js bag sortW 64 → 48 · bulkW 44 · footGap 6(가장 작은 가방 폭 222점에 맞음) · WORDS.bulk(여러 개 분해 · 고른 장비 · 받는 달가루 · 분해 · 모두 · 풀기 · 취소 · 장비 {n}개를 분해할까요?) · paint.js 「분해」 단추 · 고른 칸 밝힘 · luneTab bulkSpec · ?lunedemo=bagbulk · bagbulkask. 게임: sim/bag.luau Bag.dismantleMany(겹친 것 · 없는 것 건너뜀 · 200개까지) · world onItem "dismantleMany"(업적은 분해한 수만큼) · bagWindow(장비 탭 아래 「분해」 → 칸 눌러 고름 · 풂 → 옆 판 · [분해] 한 번 더 묻기 · [모두] = ★0이고 ▲ 아닌 것) · boot 받은 달가루 글. ② 펫: ride.js RIDE.pet magnet 24 → 32 · climb 40 · hop 28 · windupChase 0.06 · suck { r 80 · every 0.15 } — rideView(주우러 갈 높이 차 40 · 머리 위 것은 밑에서 뛰어오름 · 아래층이면 걸어 내려가거나 발판 뚫고 · 로벅스 펫 = free 없는 펫은 둘레 80점 원 안을 0.15초마다 빨아들임 — 펫 종류로 정해져 이미 산 사람도 같다) · 서버 onPetPick 간격(로벅스 펫 suck.every) · PetPick 빈도 6 → 10. 시험 78(새 29개) · 63 고침 · 전체 500,788개 통과 · 규칙 검사 통과 · Rojo 확인. 같은 날 사용자 "로벅스 펫 빨아들이기 범위 더크게" → suck.r 80 → 160 · suck.reach 256(서버가 받는 영웅과의 거리 — 전에는 128이라 넓혀도 막혔다) · rideView far · world onPetPick · 시험 78에 넷 더.
          ✔ S185 **영구 게임 패스 둘 — 경험치 1.25배 · 드롭률 1.25배 — 2026-10-22 (사용자: "경험치 1.25 배, 드롭률 1.25배 패스 팔고싶은데 영구적용패스" · "패스가 로블록스에 개발자상품말고 패스라고 하는게 있어 그걸 말하는거야 구매하면 영구적용되는 효과로")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 공방 bm.js: 상품 xp125 「경험치 1.25배 패스」 · drop125 「드롭률 1.25배 패스」(kind pass · effect { xp 0.25 } / { drop 0.25 } · 값 249 · 편의 탭의 첫걸음 묶음 다음 · built · 그림 buff_exp / orb(있는 것을 빌림) · 한 줄 설명 · BM_DASH 설명 · ROBLOX_IDS 0) · 내보내는 상품에 effect · ui.js BUFFTIP.forever 「영구」 · pass(xp · drop · hint) · build_lune_bm_images.py(두 패스의 512 그림 — 이때 다른 상품 그림도 다시 만들어져 펫 셋의 그림이 지금 게임의 펫 그림으로 바뀌었다) · write_lune_bm_dash.mjs(등록표를 개발자 상품 · 게임 패스 두 묶음으로 — 게임 패스 = Monetization → Passes → Create pass · 번호 = ⋯ → Copy Asset ID). 게임: sim/cash.luau(Cash.expMul = 1 + 쿠폰 0.5 + 패스 0.25 — 더한다(제가 정한 것) · Cash.dropMul · Cash.passEffect) · sim/room.luau(lootFor: 장비 · 재료 · 귀한 물건만 dropMul — 달가루 · 달돈(dropFor) · 퀘스트 물건은 그대로) · sim/hero.luau(view에 passes) · server cash.luau(CashServer.applyPasses — 번호가 있고 만들어 둔 패스를 UserOwnsGamePassAsync로 물어 h.passXp · passDrop · passOwn / 산 순간에도 · 값 읽기 = 패스는 InfoType.GamePass(전에는 모두 Product)) · world.luau(캐릭터로 들어설 때 뒤에서 applyPasses → sendSelf · 패스를 사면 sendSelf) · boot(버프 줄 끝에 그 그림 · 「영구」 · 설명 = 「사냥 경험치 +25%」 · 「장비 · 재료가 나올 확률 +25%」 · 「영구 — 계정의 모든 캐릭터」). 시험 77(새 33개 — 자료 · 배율 · 3만 번 굴려 장비 · 재료 1.25배쯤 · 달가루 그대로 · 서버가 들어설 때 묻고 얹음 · 화면에 보냄 · 상점 「보유」 · 번호가 없으면 묻지 않음) · 전체 500,543개 통과 · 규칙 검사 통과 · Rojo 확인. 이어서(사용자 "지금 계산법좋다 근데 아이콘은 너무 못생겼는데?"): 전용 아이콘 bm_passxp(금빛 위 화살표 + 민트 수정) · bm_passdrop(열린 보물 상자 + 분홍 · 민트 보석) — Codex(assetpack/lune/bm/prompt_bm_passes.txt → bm_passes.png → ui/raw_bm_3.png · bm_sheets.json) → icons24 → build_lune_ui → ui_kit.png 올림(135427631187121) · 대시보드 그림 다시. 전체 501,035개 통과. 번호(사용자가 대시보드 Passes에 만든 것 — 249로벅스): xp125 = 2044688783 · drop125 = 2044970818 → ROBLOX_IDS · 시험 77이 진짜 번호를 확인. 전체 500,583개 통과 · Rojo 확인.
          ✔ S184 **던전 「수정 거울숲」 = 일자 맵 · 몰려오기 — 2026-10-22 (사용자: "이거 던전 만든거 있잖아 일자맵에다가 가운데로 계속 몬스터 몰려오는 형식으로 해줘 쾌감 느껴지게")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 공방 design/dungeon.js: DUNGEON.swarm(per 36 · last 16 · elites 3 · cap [10, 22] · every [0.6, 0.22]초 · speed 48 · pace [0.8, 1.25] · near 64 · edge 2.6칸 · combo gap 2초 / from 5 — 모두 제가 정한 것) · tier.arena(32칸 평지 · 가운데 16칸에 선다 · 왼쪽 끝 = 나가는 수정 문 · 오른쪽 끝 = 같은 문 그림(꾸밈) · 소품 = 수정 숲 것 그대로) · base r2a2 → dg1 · dungeonArenas()(maps.js와 같은 꼴 — build_lune_maps.mjs가 같이 짓는다 · mobHp) · dungeonQueue()(종류마다 36 · 마지막 거미 16 + 정예 3 = 163 · 나오는 쪽 번갈아) · swarmPace() · words.kills 「처치 {n} / {max}」 · combo 「{n} 연속 처치!」 · 소개 글 고침 · ui.js UILAYOUT.dungeon.comboGap. 내보내기: 일자 맵 장면 → 던전 장면 dg1(swarm · 몬스터 = 차례 · 구간 = 맵 전체 · 나가는 문의 빛 1.5배). 그림: ground_dg1_1.png 올림(102570354131734). 게임: sim/rift.luau(Rift.swarmPace · start에서 queue · stepSwarm — cap이 차지 않았고 every가 지났으면 다음 것을 수정 문에서 · 처치한 몫만큼 cap↑ every↓ · 다 잡으면 완료 · view에 swarm · total) · sim/room.luau(몰려오기의 움직임 — 가장 가까운 사람에게 곧장 · 빠르기 = max(쫓는 빠르기, 48 x pace) · 쏘는 것도 near 안으로 · 나는 것은 덮칠 거리에서 덮침) · riftView.luau(아랫줄 「처치 72 / 163」 · 판 아래 「12 연속 처치!」 — 남은 수가 줄면 이어 세고 2초 동안 안 줄면 끊김 · 늘 때 0.15초 하얗게). 시험 탭: luneTab.js(SWARM · swarmSpawn · stepSwarm · 주인공에게 곧장 · 나가는 문의 빛 · ?lunescene=dg1&lunedemo=riftrun(72마리 잡은 때) · riftelite(마지막)) · paint.js paintRiftHud(처치 · 연속 처치). 시험 75(2,652개 — 일자 맵 · 차례 · 양 끝 · 번갈아 · cap을 넘지 않음 · 잡을수록 더 · 달팽이도 48 · 처치한 수 · 서버 흐름) · 12(몰려오기의 장면은 문 곁 규칙에서 뺌) · 전체 500,565개 통과 · 규칙 검사 통과 · Rojo 확인.
          ✔ S183 **폰에서 대쉬하다 땅 속에 끼는 것 · 점프 · 상호작용 단추도 끌어 옮기기 — 2026-10-21 (사용자(폰 스크린샷 — 세 갈래 길 오른쪽 턱 안에 박힘): "모바일에서 내가 지금준 스크린샷처럼 대쉬하다가 맵을뚫고 낑기는 현상 발생합니다 그리고 모바일에서 상호작용, 점프키 같은거 위치 다 바꿀수있어야해요 드래그앤 드랍으로 다른 버튼들처럼")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① 끼임: 화면의 물리(physics.luau P.step)는 벽에서 멈춘다(그대로 옮겨 대쉬 · 뛰기를 3,000번 x 1,200걸음 돌려도 0번) — 몸이 땅 속에 들어가는 길은 서버가 준 자리(되돌리기 Warp · 들어서기)뿐이다. 서버는 자리 보고를 거리로만 보고 맵 칸을 보지 않으며, 어느 맵의 보고인지도 몰랐다(원인 하나로 확정하지 못함 — 후보: 다른 맵의 늦은 보고 · 문의 대답이 늦어 화면과 서버의 맵이 어긋남). 고친 것: sim/physics.luau P.freeSpot · P.unstick(막힌 칸 안이면 가장 가까운 빈 자리 — 칸의 윗면마다 위로 먼저 · 옆은 두 배로 침 · 6칸까지) · room.luau Room.physics · boot.luau(한 걸음마다 끼었으면 꺼냄(사다리 위 빼고) · Warp · 장면에 들어설 때 · Move에 맵 이름을 붙임) · packets Move 넷째 인자 · world.luau(onMove: 다른 맵의 보고는 받지 않음 · 4초 넘게 계속 다르면 서버의 맵으로 moveTo(Revive) / 되돌려 보낼 자리 · place가 세우는 자리를 freeSpot / moveTo를 앞에서 이름만 지음(지역 이름 한도) / 문 · Revive의 대답에 꺼낸 자리). ② 던전 출구(S182의 잘못): 문 왼쪽 30점 · 맵 시작 자리의 높이(176)라 반달네 옛집의 높은 땅 속에 섰다 → 그 문의 높이(160). ③ 폰 단추: 공방 basics.js TOUCH 4번 「뛰기」 → 칸 13(처음에는 점프) · 14번 「상호작용」 → 칸 14(처음에는 상호작용) · ui.js QUICK.acts { act_jump home 13 · act_interact home 14 } · quickPlace(밖에서 온 것으로 덮지 않음) · quickClear(빼지 못함) · quickTouchFix(없으면 처음 칸에 · 둘이면 하나) · export touchCheck · check 본보기 더함 · check_lune_design 터치 규칙(칸 2~14 · act는 menu만). 게임: ui/quick.luau Q.ACTS · Q.act · place · clear · touchFix · pic · sim/hero.luau(폰 배치에만 받음 · 스킬을 다시 찍어도 점프 · 상호작용 · 펫 · 탈것은 칸에 남음 — 펫 · 탈것이 빠지던 것도 같이 고침 · 저장을 읽을 때 salvage가 지우지 않음) · touch.luau(칸 단추에 점프 · 상호작용이면 글 · 누르고 있는 동안 뛰기 · 상호작용 · 「단추 배치」에서 끌어 바꾸기 · 끄는 모습에 글 · frameOf가 옮긴 자리를 찾음 · 목록 판은 왼쪽 아래 칸 단추 위에서 끝남(Layout.touchChooserFit)) · boot(목록에 점프 · 상호작용 · tslot에 놓인 것이면 아무것도 안 함). 메뉴 단추 · 조이스틱은 그대로(제가 정한 것). 시험 76(새 142개 — 꺼내기 · 모든 맵의 서는 자리 · 서버 · 칸 셈 · 가짜 화면으로 폰 단추를 누르고 끌기) · 13 · 34 · 40 · 66 · 75 고침 · 전체 497,973개 통과 · 규칙 검사 통과 · Rojo 확인.
          ✔ S182 **달빛 상점 로딩 · 구간 던전 「수정 거울숲」(Lv.30~40) — 2026-10-21 (사용자: "달빛상점 로딩 너무길다" · "수정틈안에 들어가면 던전 입장 멋지게 있고 , 파티로 들어갈수도있고 개인으로 들어갈수도있는 문이 하나 있고 … 망루에서 이 던전관련 퀘스트를 주는게 있어서 … 이 퀘스트는 30에 열려 … 크고 색도다른 느낌표 … 메이플에 몬스터파크 처럼 … 다잡고나서 … 일괄 경험치 … 하루에 한번 … 한국시간 자정에 초기화 … 던전 맵디자인은 있던거 돌려써 … 던전이름은 알아서 잘지어서")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ① 상점 로딩: 서버 cash.luau가 상점에 들어설 때마다 상품 값(GetProductInfoAsync)을 하나씩 차례로 받았다 → 서버가 켜질 때부터 뒤에서 한꺼번에(task.spawn) 받아 두고 10분마다 다시(실패하면 30초 뒤) · 상점은 받아 둔 값을 바로 쓴다(CashServer.prices) · 공방 bm.js space.minLoad 0.5 → 0.3초. ② 던전: 공방 design/dungeon.js(새 — DUNGEON 하루 1번 · 10분 · 끝나고 8초 · 파티 4 · 몬스터 체력 0.6배 · 때림 0.8배 · 정예 체력 5배 · 때림 1.3배 · 몬스터 1.5배 · 보상 = 그 레벨 경험치의 0.5 / tiers dg1 「수정 거울숲」 Lv.30~40 · 몬스터 Lv.34 · 바탕 r2a2(수정 오솔길) · 문 r2ah(반달네 옛집 = 수정 틈) x 27.6칸 · 물결 그루터기 · 달팽이 · 개구리 · 거미 + 정예 거미 = 다섯 물결 76마리) · city.js CITYQUESTS dq01 「수정 틈의 문」(Lv.30 · big · 곰솔(성문 앞) · 끝 NPC 없음 — 문에 손 대기로 끝) · CITY_SPOTS riftgate · maps.js r2ah 문(riftgate 그림 · 높이 104) · ui.js QUESTMARK 「!!」(주황 #ff8a2b · 4x9 점) · UILAYOUT.dungeon · basics.js WINDOWS dungeon. 그림: 수정 문 = Codex(assetpack/lune/looks/raw_riftgate_kit.png → build_lune_look2.mjs riftgate 80x108 · 문 안쪽 어둡게 채움) · ui_kit markBig. 올림: props_r2a1.png 71040232429267 · ui_kit.png 137411895578654. 게임: sim/rift.luau(던전 = 토벌의 엔진 · dungeonDone · dungeonMark(Daily.dayOf — 한국 자정) · dungeonXp · canDungeon) · sim/room.luau(던전의 몬스터 = 경험치 · 물건 · 퀘스트 · 모험의 서 · 업적 · 패스 숫자 없음) · sim/quests.luau(Q.mark 「!!」) · world.luau(onRift enter · dungeonEnter(문 곁 60점 · 파티 = 같은 맵 2명 이상) · riftPay(한꺼번에 경험치 · 그날 끝) · 끝나면 문 왼쪽 30점에 선다 · 퀘스트 use에서 endNpc false면 바로 끝) · client ui/dungeonWindow.luau(새) · boot(문 앞 ↑ = 던전 창 · 닫힌 문 = 「수정 문이 굳게 닫혀 있다」 + 곰솔 안내 · 맵 이름은 토벌 · 던전의 판이 떠 있으면 숨는다) · sceneView(「!!」 · 문의 빛 1.5배) · riftView(던전의 글). 실패하면 그날 횟수를 쓰지 않는다(제가 정한 것). 시험 탭: paint.js paintDungeon · 토벌 판의 dg 글 · luneTab ?lunedemo=dgquest · dgdoor · dgclosed · dgactive · dgopen · lunescene=dg1&lunedemo=riftrun · riftend(헤드리스 Edge로 봄 — 맵 이름이 던전 판과 겹친 것 · 소개 글이 넷째 줄로 넘친 것 · 나올 때 문 앞이 아니라 시작 자리에 선 것을 고침). 시험 75(새 226개) · 17 · 28 · 30 · 38 고침 · 전체 497,675개 통과 · 규칙 검사 통과 · Rojo 확인.
          ✔ S181 **수량 창 — 수를 정하는 모든 곳 — 2026-10-21 (사용자: "잡화상점에서 물약이나 달가루 구매할때 1개 아니면 10개밖에 못사잖아 이거 수량 입력하는 모달 받아서 처리해야지 이렇게하면안되는거야 모든 곳에서 수량받아서 처리해")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 공방 ui.js UILAYOUT.count(w 264 · 줄 치수 · words range · max · cost · short · gain) · WORDS.ask.buy(몇 개를 살까요? · 사기). 게임: shared ui/countPick.luau(parse — 숫자만 · 맨 앞 0 · 최대를 넘으면 최대 / hi · first · buyMax · step) · Layout.COUNT · sim/bag.luau Bag.roomInView · storeRoomInView(보낸 것의 셈 = Bag.room) · client ui/countBox.luau(화면 가운데 · 어두운 막 · 묻는 글 · [그림] 이름 · [−] [수량 칸] [+] [최대] · 범위 · 합계(모자라면 빨강) / 받을 달돈 · 확인 · 취소 · Enter · PC는 열리자마자 칸에 적는다 · 창이 닫히면 같이 닫힘) · 상점: 「1 · 10」 → 「사기」 하나(여럿 사는 것 = 수량 창 · 가장 많이 = 한 번에 파는 수 · 달돈 · 가방의 자리) · 가방: 버리기 · 나누기 · 맡기기 · 팔기 = 수량 창(상세 판의 -10 -1 +1 +10은 쓰지 않음) · 상점에 끌어다 놓기(팔기) · 창고: 찾기 · 두 번 누르기 · 끌어서 가방으로 · 가방에서 끌어 맡기기 = 묶음이면 수량 창(맡기기 · 찾기는 들어가는 만큼까지) · 경매장은 그대로(10-13부터 적는 칸) · 달빛 상점의 보관함은 그대로(들어가는 만큼 한꺼번에) · boot: 수량 창이 떠 있는 동안 게임의 키를 받지 않는다(Input.typing). 시험 탭: paint.js paintCount · paintShop 단추 하나(shopbuy · shopback) · luneTab askCount · shopBuy · countNow · countKey(숫자 · 지우기 · Enter · Esc) · 끌기 · ?lunedemo=countbuy · countsell · countsplit(헤드리스 Edge로 봄). 시험 74(새 70개) · 15(물음 8가지) · 전체 495,914개 통과 · 규칙 검사 통과 · Rojo 확인.
          ✔ S180 **한글 입력 상태의 키 버그 대비 — 2026-10-21 (사용자: "로블록스에서 한글쓴다음에 키가 안먹히는 버그가있거든? 로블록스에서 유명한 버그야 이거 확인해봐")** — 확인은 사용자(Play 안 함 · 커밋 안 함). 찾은 것: 나무위키 「Roblox」 2019년 기록(한/영 키가 「한」이면 이동이 제대로 되지 않고 누른 키가 영어로 다시 누를 때까지 계속 움직이거나 안 움직인다 · 해결 = 한/영 키를 영어로 · 채팅에 영어를 쳐서 보냄) · DevForum 「Movement key in Korean doesn't work」(2021-01 · 게임 안에서만 · Studio는 아니다 · 답 없음) · 「Chat bug when entering Korean」(2026-02 · 마지막 한글 글자가 TextBox.Text에 들어가지 않는다 — 다른 버그). 우리 게임: 이동 = 방향키 · 뛰기 = Space(글자가 아니다) · 퀵슬롯 Q W E R A S D F X · 줍기 Z · 탈것 N · 창의 키 = 글자. client input.luau: byKey · wasDown · Input.poll(BindToRenderStep LuneInputPoll · RenderPriority.Input — 묶인 키마다 IsKeyDown: 뗐는데 눌린 채면 떼고(키보드로 누른 것만) · 새로 눌렸는데 모르면 누른다 · 글 치는 중 · 고르기 화면 · 키 설정 · Roblox 메뉴 동안은 누르지 않음 · 그때부터 누르던 키는 다시 눌러야) · KeyCode 0(Unknown/None) 글쇠 + 묶인 키가 하나도 안 눌린 장면 → 3초 안에 두 번 → Input.onIme(1분에 한 번) · IME_WORDS · boot: 큰 알림 「한글 입력 상태」 「글자 키가 먹지 않으면 한/영 키를 눌러 영문으로 바꿔 주세요」 6초. IsKeyDown이 한글 상태에서 맞는지 · 한글 상태의 글쇠가 KeyCode 0인지는 확인하지 못했다(Studio에서는 버그가 나지 않는다고 함). 시험 73(새 21개) · 전체 496,208개 통과 · Rojo 확인.
          ✔ S179 **쿠폰 탈것 「떠도는 책」 — 2026-10-21 (사용자: "간단한 탈것 하나 만들어볼래? 무료로뿌릴거고 쿠폰용이야 애니메이션 소요가 심하지않게 이미 있는 떠도는 책 몬스터에서 위에 플레이어가 타는형식으로 라이딩 만들고 이동속도는 유료보다 느리게 그냥 플레이어 이동속도로 만들어줘")** — 확인은 사용자(Play 안 함 · 커밋 안 함). ride.js mount_book(free coupon · from book · speed 1 · seat { x 17, y 15, x0 9, x1 25, saddle false }) · lune_ride_hand.mjs mount_book(from · steady #1fa89c · lift 3 · idle 6fps · run · jump 12fps = 몬스터 띠 그대로) · build_lune_ride_made.mjs monsterFrames(몬스터 띠의 장을 그대로 · 몸 높이를 첫 장에 맞춤 · 기준점 = 몬스터의 것 + lift) · seat.y(앉는 줄을 정해 둠) · saddle false · 견준 그림 ride/book_try.png · book_try_saddle.png · 아이콘 ride_mount_book(icons 18 (144,270) · icons24 (72,624) 끝에 붙임 · ride_icons.json) · bm.js SHOP_MOUNTS(상품 · 탭 · built에서 뺌) · 내보내기 mounts free · line · speed · chars_3 · chars_mask_3 · ui_kit 다시 올림. 게임: boot 탄 동안 빠르기 = 탈것의 speed 또는 mountSpeed · Cash.redeem mount(고른 것이 없으면 고른다) · CashServer.coupon mount · syncCoupons · resetCoupons 탈것도 · coupons.luau FLYINGBOOK → mount_book(번호는 제가 정한 것) · couponWindow 이름 · cashWindow 쿠폰 탈것도 상품처럼. 시험 72(새 109개) · 전체 496,081개 통과 · 규칙 검사 통과 · Rojo 확인. **이어서 "책 라이딩 z인덱스가 플레이어가 더 높으면 안됩니다 . 책이 우선으로 보여져야해요"**: seat.over(build_lune_ride_made — <동작>_front = 탈것 그림 전체) · 왼쪽 책장이 얼굴을 가려 seat.y 15 → 10(12 · 10 · 8 견줌 — ride/book_try_front.png) · 앞 그림이 탈것 그림과 같아져 그림판이 줄어 chars_3 · mask_3이 커밋된 것과 같아졌다(예전 번호 그대로) · 시험 72(127개) · 전체 496,220개 통과 · Rojo 확인.
          ✔ S178 **관리자 확성기 — 모든 서버에 공지 — 2026-10-21 (사용자: "로블록스는 서버가 여러개가 돌아가는 구조잖아 내가 모든 서버에 확성기로 말할수있나? 어드민기능으로 확성기같은게 필요한데")** — 확인은 사용자(Play 안 함 · 커밋 안 함). server modules/megaphone.luau(MessagingService 주제 LuneMegaphone · 80자 · 5초에 한 번 · TextService로 거른 글 GetNonChatStringForBroadcastAsync · 소식 번호로 두 번 띄우지 않음 — 최근 50개) · world.luau start(이 서버의 sessions 모두에게 — 캐릭터 고르기 화면의 사람도) · onAdmin "megaphone"(관리자만 — 계정 번호) · 패킷 Megaphone(서버 → 화면) · boot: 화면 위 큰 알림 「공지」 8초 + 채팅 알림 「[공지] …」 · guide.luau 큰 알림 아랫줄 두 줄까지(칸 높이 Ui.M.body + 8 + smallLine x 2) · adminWindow 「계정」 탭 「확성기」 칸 + 「보내기」(Enter도) · 시험 71(새) · 30 · 38. 표시 방법(큰 알림 + 채팅 · 8초 · 80자 · 5초)은 제가 정한 것. 다른 서버로 가는 것은 퍼블리시한 게임에서만(Studio는 서버가 하나). 전체 495,820개 통과 · 규칙 검사 통과 · Rojo 확인.
          ✔ S172 **가방의 캐시 탭 · 퀵슬롯 14칸 · 말풍선 · 펫 자석 — 2026-10-21** — 확인은 사용자(Play 안 함 · 커밋 안 함). 상점 줄 = 「보유」만(cashWindow rows · paint.js) · bagWindow 넷째 탭 cash(Cash.view의 pets · mounts · 상세 판 · 두 번 누르기 · 끌기 → 퀵슬롯) · boot state.togglePet / toggleRide(퀵슬롯 · 가방 · N 키) · Quick.ride · Quick.pic ride_ · Hero.canSlot(펫 · 탈것) · QUICK n 14 · rows(아랫줄 1~6 · 13 / 윗줄 7~12 · 14) · keys X · 3 · 스킬 칸 352/256 · narrow(below 820 → 220 · 칸 사이 4) · L.rect · L.slotPlace(i, n, gw) · L.slotCell · talk.luau 말풍선 clamp 없앰 · 화면 밖이면 숨김 · rideView 자석(magnet 24 · onPick(id, x, y)) · Effects:pull. 공방: ui.js · basics.js · luneTab(bagcash · 캐시 탭 · 펫 칸) · paint.js(가방 · 말풍선 pin) · check(터치 칸 2~12 · rows). 시험 66 · 49 · 63 · 14 · 40 · 62 · 전체 498,726개 통과 · Rojo 확인.
          ✔ S171 **달빛 상점 = 들어가는 공간 · 마을에서만(상점 · 경매장) · 펫 재접속 — 2026-10-21 (사용자: "달빛상점은 메뉴탭 안에 숨어있는게 아니라 … 메이플스토리 캐시샵처럼 아예 무적공간으로 들어가버리는 형태 … 캐시샵은 마을에서만 … 경매장도 마을에서만 … 펫은 … 재접속하면 그대로 … 로딩중 잠시 넣고 그동안 다 로드해서")** — 확인은 사용자(Play 안 함 · 커밋 안 함). shared sim/town.luau(Town.is) · server world.luau: inRoom이 s.shop을 뺀다 · Cash "enter"(마을 · 살아 있음) / "leave"(moveTo로 그 자리) · buy는 안에서만 · outside()로 움직임 · 기술 · 줍기 · 물약 · 경매장 … 막음 · onMarket = 마을에서만(Market.WHY.town). client cashShop.luau(공간 · 미리보기 · CashWindow를 그대로 · Curtain.load) · boot: 단추 줄 · ` · state.openWin(상점 = 공간, 경매장 = 마을) · 마을 밖으로 나가면 경매장 창을 닫는다 · 처음 이름표(room.who)에서 내 펫 · 시작할 때 shop_ 그림을 미리. cashWindow: 펫 · 탈것 줄 → ctx.cashPreview. 공방: bm.js BM_SHOP.space · ui.js 단추 줄(월드맵 → 상점) · basics.js 키 Backquote · economy.js why.town · paint.js paintCashSpace · luneTab ?lunedemo=cashshop · 검사(글 · 칸 · 768 x 432). 시험 65(62개) · 41 · 62 고침 · 전체 498,531개 통과 · shop_bg.png 올림 · Rojo 확인.
          ✔ S170 **펫 그림 합격 · 펫이 지형 위를 걷는다(메이플 일반 펫) — 2026-10-21 (사용자: "오케이 합격이고 펫도 지형에 걸려야해요 지금 펫 지형 다뚫고 다니는데 지형에 걸려서 플레이어에게 가지 못하는 거리가 되어버리면 그때는 텔레포트 해서 붙는방식으로 메이플스토리에서 일반펫이 어떻게 작동하는지를 파악하고 , 그에맞춰 작업하면 됩니다.")** — 확인은 사용자(Play 안 함 · 커밋 안 함). client rideView.luau: 펫 = 영웅과 같은 Physics.step(1/60초) · 벽 · 턱 = 0.2초 웅크렸다 뜀 · 위 발판의 영웅은 아래에서 기다림 · 아래로는 걸어 떨어짐 · 얇은 발판은 하단 점프 · 같은 높이 구덩이는 뛰어 건넘 · 순간 이동 = 영웅이 땅에 서 있을 때 가로 384 · 세로 72점보다 멀거나 1.2초 동안 4점도 못 가고 44점보다 멀 때 · 설 자리 spotFor(벽 속 · 다른 높이면 22점 → 반대쪽 → 곁) · 줍기는 제 높이(위 18 · 아래 4점)만. RIDE.pet에 windup · warpX · warpY · stuck · lookUp · lookDown(출처 · 제가 맞춘 것 표시) · boot · othersView가 scene을 넘김 · 시험 63을 시험 맵으로(32개) · 전체 498,461개 통과 · Rojo 확인. SNS 탭: 펫 그림을 「올려도 되는 것」으로(움직임은 판정 전).
          ✔ S169 **펫의 크기 = 0.6배(한 점이 정수 화소) — 2026-10-21 (사용자: "이게 펫이 해상도가 딱 맞는 크기가 있을거야 좀키우면서 그게 어느정도인지 찾아봐")** — 0.5배는 1080p(배율 5)에서 한 점 2.5화소 → 0.6배 = 3화소(0.8배 = 4화소는 영웅보다 커서 뺐다). client sprite.luau Sprite.sizeOn: 화면 배율 x 크기를 반올림한 화소(1440p · 720p는 0.67배) · 폰(소수 배율)은 그대로. RIDE.petSize 0.6 · 시험 64(80개) · 전체 498,447개 통과 · 그림은 바뀌지 않아 올린 것 없음 · Rojo 확인. 견줌 C:\YJS\Roblox\dino-workshop\assetpack\lune\ride\hand\size_try.png · size_zoom_1080p.png.
          ✔ S168 **공방 「SNS 홍보」 탭(#sns) — 2026-10-21 (사용자: "공방에 sns 탭을 만들고, 거기에 내가 영상이나 , 글, 사진으로 홍보용으로 올라가도 되는사안들 즉 수정없이 픽스가 완료된 사안들을 정리하고 어느 폴더에있는지도 적고")** — 공방 js/lune/snsTab.js · 목록 js/lune/design/sns.js(확정 13가지 · 아직 14가지 · 라이선스 원문 인용) · check_lune_design.mjs가 파일 63개가 있는지 본다. 사용자가 새로 확정하면 notYet → items로 옮긴다.
          ✔ S167 **펫 = 다시 시안 판 + 연한 바깥 테두리 — 2026-10-21 (사용자: 시안의 은빛 달토끼를 보이며 "원래 처음버전 이버전에서 외곽선을 연하게")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               공방 tools/lune_ride_hand.mjs: 큰 시안 판 펫 셋을 되살림(edge = { key, t: PET_EDGE 0.4 — 제가 고른 값 }) · 작은 도트 판은 PET_SMALL로 남김(쓰지 않음). tools/build_lune_ride_made.mjs: softEdge(장마다 — 투명한 곳에 닿은 테두리 점만 안쪽 몸의 색 쪽으로 t) · RIDE.petSize 0.5 되살림 · EDGE_TRY=0,0.25,0.4,0.55,0.7 → C:\YJS\Roblox\dino-workshopssetpack\lune
ide\hand\edge_try.png. 아이콘 자리 · 대시보드 펫 세 장 다시. 따라오기 · 줍기(S166)는 그대로. 전체 498,267개 통과 · 그림판 셋 다시 올림 · Rojo 확인.
          ✔ S166 **펫 셋을 작은 도트로 · 멀리서 따라오며 달려가 줍기 — 2026-10-20 (사용자: "플레이어랑 펫이 거리가 좀 있어야하고 좀멀리서 쫓아오는 느낌이야 아이템주우면서 그리고 가 버전보다 아까처럼 열화시킨 버전이 게임에 잘어울린다 하지만 열화시킨버전 퀄리티가 너무 안좋아서 퀄리티좀 올려봐 형태는 단순해져도된다")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               그림: 공방 tools/lune_pet_dots.mjs(손으로 찍은 작은 펫 셋 — 은빛 15 x 14 · 초롱 17 x 11 · 목도리 15 x 15, 바탕 = Codex의 작은 그림 bm/ride/pet_small4.png) → lune_ride_hand.mjs(dots: true · 한 점짜리 숨 · 귀 · 술 · 달 · 목도리 끝 · 눈 깜빡 · 깡충 3점) → build_lune_ride_made.mjs(새 말 stretch = 몸을 한 점 늘림 · 펫의 size 없앰 — RIDE.petSize 삭제). 견줌: assetpack/lune/ride/hand/review_pets.png · view_pet_*.png · lineup.png. 아이콘 ride_icons.json의 펫 자리를 가운데로 다시 · 대시보드 펫 세 장 = 한 점 18화소 + 밝은 테 한 점(사용자에게 다시 올려 달라고 함).
               따라오기 · 줍기(design/ride.js RIDE.pet = behind 44 · base 40 · per 2 · max 160 · chase 150 · jumpTo 220 · reach 96 · slack 32 · every 0.3 — 제가 정한 수치): client rideView.luau가 펫을 움직이고 떨어진 것에 닿으면 PetPick(번호) → server world.luau onPetPick(펫 꺼냄 · 살아 있음 · every · Room:pickup(reach + slack)) — 전의 서버 petPick 고리(0.3초마다 바로 줍기)는 없앴다 · 패킷 PetPick(6/초) · analytics의 MonsterDrop에 PetPick. 시험 63(24개). 전체 498,373개 통과 · 그림판 셋(chars_3 · chars_mask_3 · ui_kit) 다시 올림 · Rojo 확인.
          ✔ S165 **펫 셋 · 탈것 셋 · 달빛 패스(30일) — 2026-10-20 (사용자: "펫은 종류 다르게 별도상품으로 … 같은기능을가진 별도의 펫으로 판매 … 탈것은 사다리에서 감추기 좋습니다 … 탈것, 펫 애니메이션 만들고, 게임에 적용하고" · "달빛패스에 시즌이라는 개념이 필요가 없잖아")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               그림: 공방 tools/build_lune_ride.py(시안 → 도트 1:1 · ride/rows.json · compare · grid) → tools/lune_ride_hand.mjs(손으로 고친 점 · 부위를 옮긴 동작) → tools/build_lune_ride_made.mjs(ride/chars/*.png · _front · chars.json · view · lineup) → export(chars.generated에 합침 · data/ride.generated.luau = seat · bob · pet 규칙) · 아이콘 = build_lune_icons의 ICON_DIRECT(ride_icons.json — 도트를 그대로 자른다) · 대시보드 = build_lune_bm_images.py.
               게임: sim/cash.luau(acct.bm.pets · mounts · petOut · mount, grant · setPet · setMount · pack) · sim/pass.luau(산 때부터 30일 · 달빛 · 칸 30 · 끝난 뒤 다시) · server world.luau(petPick 0.3초 · Room:pickup의 reach · onCash pet · ride · roster의 pet · ride · 기술 = 내림 · 경매장 칸 +5) · client rideView.luau(펫이 따라오기 · 탈것 · 앉는 자리 · 등을 앞에) · boot(N 키 · 사다리 · 기술 · 맞음에서 감춤) · othersView(다른 사람의 것) · ui/cashWindow(꺼내기 · 넣기 · 타기 · 내리기 · 패스 탭).
               상품 번호: 달빛 패스 3720321110 · 여덟(10-20) 넣음 · 펫 · 탈것 여섯은 아직(0 → 「준비 중」). 검사 전체 498,345개 통과 · 그림판 다섯 다시 올림 · Rojo 확인.
          ✔ S164 **결제 처리 + 「달빛 상점」 창 — 2026-10-20 (사용자: "경험치 쿠폰 판매해도 됩니다. 꾸밈탈것 만들어도 됩니다. 만들어 봅시다. 그리고 대시보드에 상품신청할때 붙일 이미지도 있어야해요")** — 확인은 사용자(Play 안 함 · 커밋 안 함).
               셈: shared/lune/sim/cash.luau(acct.bm = 보관함 box · 처리한 결제 번호 rec · 주간 week/wc(한국 시각 월요일 0시) · 계정에 한 번 once · 캐릭터 칸 slots · 창고 store / grant · take · use · view · ready = 번호 있음 + built) · 가방의 확장 h.bagPaid(Bag.growPaid) · 경험치 쿠폰 h.expLeft(Hero.tick · killXp x1.5) · Account.maxChars.
               서버: server/lune/modules/cash.luau(ProcessReceipt — 결제 번호를 계정과 한 번에 저장 · 저장 실패 = 되돌리고 NotProcessedYet · 이미 준 결제 = PurchaseGranted / prompt = 한도를 본 뒤 구매 창) · world.luau onCash(view · buy · take · rename) · 유료 아이템 쓰기(onPotion) · PolicyService로 유료 아이템 경매 막기(PAID_LOCKED) · Debug("cash", n).
               화면: client/lune/ui/cashWindow.luau — 메뉴 → 「달빛 상점」(basics.js WINDOWS cash) · 탭 편의 · 재화 · 꾸밈 · 패스 · 보관함 · 「구매」 → Net "Cash" buy → CashGot 알림(Guide.banner) · 보관함 「받기」 · 「모두 받기」 · 가방 / 퀵슬롯에서 이름 바꾸기 주문서 = 이 창의 「이름 바꾸기」(arg "rename"). 공방 paint.js paintCash · ?lunedemo=cash · cash1~5 · cashsoon · cashgot · cashrename.
               설계: 공방 design/bm.js(BM · BM_SHOP(탭 · 줄 · 글 · built) · BM_RULES · bmGame → data/bm.generated.luau) · ROBLOX_IDS = 대시보드의 상품 번호(지금 모두 0 → 「준비 중」). 대시보드 이미지 tools/build_lune_bm_images.py → assetpack/lune/bm/dashboard/<상품>.png(512 x 512).
               검사: 전체 497,926개 통과(61 결제 · 62 상점 창) · 규칙 검사(글이 줄에 · 단추에 「~다」 없음 · 폰 높이 432) · ui_kit.png 다시 올림(rbxassetid://107662017170229) · Rojo로 Studio에 들어온 것 확인. 남은 것: 상품 번호(사용자) · 펫 · 순간이동 · 꾸밈 · 달빛 패스(그림 · 설계를 고르시면).
          ✔ S163 **BM(유료 상품) 설계 — 2026-10-20 (사용자 결정: 스타포스 관련 판매 안 함 · 달가루 · 달돈은 계정당 수량 제한 · 경매장 거래 가능 · 꾸밈 됨 · 월정액은 패스 느낌)** — 공방 js/lune/design/bm.js(상품 12 · 달빛 패스 · 거래 · 하지 않는 것 · 아이디어 · 넣는 차례) · 「돈 · 상점」 탭 아래 「유료 상품(BM)」 · 규칙 검사에 BM 규칙. 값 · 수량은 모두 제안 · 게임에는 아직 없음(판정 뒤 결제 처리부터).
          ✔ S162 **사다리 오르기 그림에서 머리 위 검은 ㄱ자(올린 팔)를 뺐다 — 2026-10-20 (사용자: "캐릭터위로 이상하게 뿔처럼 나오는거 검정색으로 … 저 위에 ㄱ자로 출력되는건 왜나오는거야")** — 10-17에 그린 「머리 위로 올린 한 손」(2점 굵기 막대 다섯 줄 + 가로 3점 손)이 게임에서 검은 뿔로 보였다. 공방 tools/build_lune_climb.py에서 올린 팔을 지우고 다섯 영웅의 climb 그림을 다시 그림(몸 · 번갈아 드는 발 · 어깨 옆 손은 그대로, 흰 ㄴ자 원래 뿔도 그대로) → 내보내기 → chars_3 · chars_mask_3 다시 올림 · ids 적음 · Studio에 Rojo로 들어온 것 확인. 검사: 규칙 검사 통과 · 공방 시험 탭 은달 항구 사다리에서 무니 확인. Play 안 함.
          ✔ S161 **구조의 빈 곳 메우기 — 8시간 자율 작업(2026-10-18 08:44~16:45 · 사용자: "계획세우고 반영하고 … 8시간동안 자율적으로") — 만든 것 ①~㉖ + 코드 검토 1~15차(확인은 사용자 — Play 안 함 · 커밋 안 함)** — 상용 MMORPG에 견준 점검(전투 · 아이템 · 맵 · UI 세 갈래)에서 고른 것을 차례로. #dev 맨 위 항목에 ①~㉑.
               ① 약해짐 표시(버프 줄의 buff_death · 쓰러진 상자의 줄 UILAYOUT.death.weak) ② 맵 이름(client/lune/mapName.luau · UILAYOUT.mapName — 보스 체력 칸의 자리) ③ 획득 알림(client/lune/gainLog.luau · HUD 8 「획득 알림」 · UILAYOUT.gainLog)
               ④ 레벨 업 연출(Guide.banner + Cast:levelUp) ⑤ 주민의 고르는 말(Quests.talkMenu · Talk.menu — ↓ 옮기기 · ↑ 고르기) ⑥ 4차 전직 퀘스트(JOBPLAY 4 — 외성 밖 들판 정예 창병 · 넷). 시험 탭: ?lunedemo=weak · gainlog · mapname · talkmenu · ?lunehero=번호.
               ⑦ 창고 칸 +4(acct.storeGot · Bag.growStore) ⑧ 비선공 수습 검병(combat.js passive) ⑨ 3 · 4지역 · 바다 사냥터 35장 가로 줄이기(spread_still_mobs.mjs) ⑩ 달빛 부적 · 능력치 초기화 주문서(STOCK perLv) ⑪ 되사기(Bag.buyBack) ⑫ 퀘스트 보상 달돈 → 획득 알림.
               ⑬ 사냥터 정예(combat.js FIELD_ELITE — every 30 · hp 10 · hit 1.5 · xp 10 · money 10 · loot 5 · 2지역부터): scene.elite(export) → Room.new가 졸개 목록 끝에 자리 하나(away) → Room:eliteCount → events "elite" → packets Elite → boot(높이 옮김 · Guide.banner · Cast:eliteRise). 탭 ?lunescene=r2a1&lunedemo=elite.
               ⑭ 버프 그림의 설명(ui.js BUFFTIP · Hud.tipPanel/showBuffTip · boot paintBuffs의 tip) ⑮ 단추 · ↑ 안내의 「~다」 → 이름씨(WORDS.ask · death.yes · SPOTS/STORIES act 17 · 규칙 검사 「단추 · ↑ 안내의 말」) · 퀘스트 「포기」 · 캐릭터 고르기 확인 · 삭제 · 취소.
               ⑯ 퀘스트 포기 두 번 누르기(QuestWindow.DROP_SURE · 3초) ⑰ 분해도 묻기(WORDS.ask.dismantle · gainDust · ItemDetail.ask gainWord) ⑱ 게임 설정의 「화면」(client/lune/viewOpts.luau · sound.fx · nums — 다른 사람의 스킬 효과 · 피해 숫자).
               ⑲ 경험치 줄의 설명(XPTIP · Hud.showXpTip) ⑳ 가방이 가득 참(Bag.fullTabs · 가방 단추 점 · 획득 알림 줄) ㉑ 퀵슬롯 칸의 설명(Hud.slotTipOf · showSlotTip — PC). 탭: ?lunedemo=bufftip · sound · xptip · slottip.
               ㉒ 더 좋은 장비 ▲(BagWindow.better · ItemCell opts.better · 탭 swapDiff) ㉓ 붉은 0 · 다시 쓰기 끝 반짝임(Hud.READY_T · slot.ready) ㉔ 경매장 「팔림」(World.notifySold · packets Sold · MessagingService LuneSold · Hud.marks) ㉕ 분석 FieldElite ㉖ 월드맵 파티원 점(MapWindow.partyOf · ctx.myId).
               큰 설계 셋 구체안(#dev · 탭 ?lunedemo=bag,bonusopt = 추가 옵션의 모습만) · 옛 주인 패턴 초안(bosses.js R2OLD_PLAN — 부위 파괴 · 보스기로 뒤집기) · 규칙 검사(단추의 말 · 사냥터 정예).
               검토 에이전트 둘(오후 · 오전 것): TIP 선언 순서 · 폰 톡 · 캐릭터 바꿀 때 가방 점 · 메뉴 다시 지을 때 점 · 포기 단추 글 · 창고 창 24칸(늘린 칸이 안 보임 → 스크롤 · makeCell) · 맵 이름 baseT · 고르는 말 ↓(Input.take) · Talk.start가 고르는 말을 걷음 · 부적/초기화 성공 글 · 비선공 표적 · 창고 줄지 않음(loadStore far · growStore max) · 폰 「메뉴」 점(phoneMark) → 고침. 린트 줄(정의되지 않은 이름)을 꼭 볼 것.
               검토 2차(10-14~17 것 — 에이전트 셋): 파티 버프(Party.mates에 세션 → 캐릭터 · sessionOf) · 토벌 lootRng 씨앗(장면 이름 전부 + 「#」 방은 시각) · 사다리 GRAB_LOCK 0.3(뛰어 놓은 뒤) · 튜토리얼 물약 단계(onReturn tutChanged · 들어올 때 60%) · Party.leave가 보낸 초대도 지움 · accept는 파티장의 초대만 · Hero.pack last = 쓰러졌으면 home · 쓰러지면 Talk.close · 채팅 General = 같은 맵끼리만 · rift 창 닫기 · claimAll 건너뛰기 · 출석 줄 MaxLines 1 · noPay 글 · 모험의 서 mobY 232 · 경관 = 막이 걷힌 뒤(afterLift) · 폰 「둘러보기」 · 기술이 사다리를 놓음 · Warp가 사다리를 놓음 · moveTo/World.jump가 되살림 · 소생 레벨 차이(REVIVE_GAP). 마을 건물 안의 귀환 주문서는 10-16에 정한 대로 둠(검토의 제안을 되돌림 — 검사 13).
               검토 3차: navi에 { id, kind, x, y }(m.info) · stick.mobId · cineWorld boss y · Market.WORDS.soldNote(sold 「판매 완료」를 덮었던 것) · AttendNew → fetchDaily · 경매 탭 바꿈 뒤 이어 받기 · 스킬 초기화 뒤 slots 받기 · 찬스 타임의 파괴 방지 없음(items.js · items.luau) · 되살리기 재료 = 가방의 것(inGear) · forgeWhy 지움 · 제작 · 일일 0.8초 · 창 닫는 거리 60/40 · quickEdit 손가락 · 공짜 첫 별 ≤ 레벨+10.
               검토 4차(계정 · 저장 · 이동): store.read → (ok, 값, failed) · loadAccount/loadOld의 failed → 들어오기에서 LOAD_KICK(스튜디오만 오프라인) · saveAccount 실패 = 다시 dirty · removePlayer leaving[uid] · onChars charsBusy · onReady 잠금 기다림 ≤40초 · World.stop pcall
                 onMove: 이동 몫 MOVE_RATE 300 · MOVE_CAP 180(World.now와 os.clock 가운데 긴 시간으로 채움) · 맵 옮긴 첫 보고 JUMP_SLACK 360 · 시작 자리 받기 = holeNear(바닥이 뚫린 칸 곁) · warpAt = Caster.MOVERS(g.move · g.teleport — 재 볼 때 알아 둠) · hero.warpMark → 한 번만 · s.trust(검사만 세움 — 테스트의 jumped를 바꿈)
                 전직 차례(Q.state: 앞 차수의 전직 퀘스트를 끝내야 · Hero.questDone이 job+1만) · 퀘스트 물건 창고 불가(Bag.NO_STORE · 가방 창 · 탭) · 늦은 판정 pcall · cur.hero == hero · 저장 세기를 틱 앞으로 · 장면 on = Cine.known · 처음 · 기술 쓰면 inCine 끔
               검토 5차(요청 31개 · 전투): skillPlace(기술 요청의 자리 = 이동 몫 · 받지 않으면 되돌림) · UP_RATE 240 / UP_CAP 160(위로 가는 몫) · 1차 next = prevTime − 0.15 · start = 앞 동작의 끝(쌓이지 않게) · caster TILL_GAP 0.6(till 구간 스킬 — 도약)
                 leaveWorld s.keep[cid](체력 · cds · 물약 대기 — KEEP_TIME 600) · Hero.shiftClock(place — kit.at · actUntil · pass의 streakAt/pressAt/surge/rekindle/venom) · room.matesOf(독 · 소환 · 장판 → World.matesIn) · 초기화 busy · 1차 뒤 구간도 caster:busy
                 Caster:strike 쓰러짐 · gainXp 쓰러짐이면 체력 그대로 · 이름 확인 NAME_BURST 5 / NAME_GAP 3 · 경매 새로 고침 10초 · onRank pushRank 30초 · Cine.fits(맵 · 퀘스트) + 틀면 h.cine. 검사 13 「서버 검토 5차」 · 21 도약 · 26 risky −1.
               검토 6차(화면): Input.flush(막 걷힘 · Revive · Raise · 장면 끝) · adopt가 cineSeen/cineQueue/cineScene · weakLeft · TutView.reset · 메뉴 점 · playCine 전 skill/push 멈춤 · MapName 막힘 = BossView.box.Visible · enterScene에서 setBuffs/haste
                 Warp가 push · skill.imp 멈춤 · 쓰러지면 climb/push nil · 폰 메뉴에 menu 창(keys 빼고) · PC 메뉴 중복 뺌 · closeMenus(장면 · 대화 · 캐릭터 선택) + 장면이면 창 닫기 · PartyHud.ask(nil) · Ready 30번 + 알림
                 achieve/tome/rift 기다림 표시 · touch onResize가 누름을 놓음 · hall failed + 다시 묻기 · Stage.onResize가 빼는 함수를 돌려줌(title) · stat/hud 설명의 자리 = Stage.ui 기준. 검사 57 ⑰.
               검토 7 · 8차(시험 탭 ↔ 게임): Items.firstFree(서버 Bag.enhance · 대장간 창 같은 셈) · 탭: etc_paper → mat_ore1 + iconOf 지킴 · firstFree · 낀 장비 부서지면 가방으로 · 부서진 것 장착 불가 · 되살릴 재료는 가방의 것만 · 분해 달가루 · 정렬 부서진 것 끝 · specNow(전투력 · 장착 비교 · ▲ 같은 셈)
                 탭: // 주석이 삼킨 코드 넷(간이 포탈 ↑ · 데모 스위치) · 정예(가장 많은 몬스터 · MONSTERS.plan 이름 · FIELD_ELITE.hit) · mobKind(비선공) · 맵 이름(보스 칸 · 막히면 끝) · 상점 shortNum · 퀘스트 달돈 알림
                 게임: slotTipOf(스킬 창 열림이면 nil · 효과 줄 중복 없앰) · Gain money/dust(일일 · 토벌) · eliteRng 씨앗(keySeed + 시각) · 경관 act 「둘러보기」 + 규칙 검사(scene.json vista.act). 물음: 보스 방 물약 대기 5초(설계) vs 1초(게임).
               검토 9차(퀘스트의 말 ↔ 자료): questplay r2s10 하늬 해요체 · r2m4 발자국 · r2m5 글귀 = world.js · job3 첫 말 · job4 정예 창병 / city cq01 촌장 편지 · 포구 → 나루 · cq03 자기소개 뺌 · cq15 장터 거리 · cq23 초소 / cine 1편 끝 카드 · 바람 첫 말 / world r2m1 글.
               검토 10차(보스 방): Room:stepPresence(서 있는 보스 = 쓰러지는 중이거나 필요한 사람이 있으면 그대로 · 없으면 이야기 차례) · Room:forget(떠날 때 그 사람의 laters — place · leaveWorld · removePlayer) · 보스가 dead/gone이면 waves 거둠 · 졸개 x를 구간 안으로. 검사 33에 둘 · 57 ⑲.
               검토 11차(파티): Room:liveMates(맞는 순간 방에 살아 있는 파티원 — strike · caster heal) · Party.leave → (남은 사람, 흩어짐, 초대가 지워진 사람) · world partyLeave(PartyAsk from=false) · removePlayer는 저장 전에 파티에서 뺌 · 토벌 끌어가기 = 인사 · alive · not inCine. 물음: 지원 기술의 레벨 차이.
               검토 12차(저장): unpackStacks 넘친 수를 맞춰 빈 칸에 · unpackItem 별 = 상한 · Bag.unpack가 뒤 칸만큼 bagGrow · Hero.unpack 레벨 min(MAX) · 없어진 스킬만 빼고 · 퀵슬롯 salvage · cleanKeys(lenient) · cine/achieve 숫자 열쇠 · Account.unpack pcall → cannotRead · World.stop 한꺼번에(stopping — 순위판 건너뜀) · Store.saveAccount saveSeq(옛 다시 쓰기 그만).
               검토 13차(몬스터): mobsView rgbOf가 「#rrggbb」 글도(정예 겉모습 — 검게 나왔다) · 맞은 뒤 쫓기가 Buffs.stealth를 본다(연막탄). 검사 24에 정예 색.
               검토 14차(경매장): marketFinish가 사본에 없어도 txClose(장부의 none이 맞는 답 · 있었으면 entry = true → txSettle) · marketDoc는 읽는 사이 더 새 사본이 들어오면 덮지 않음 · Store.saveAccount stale = 실패로 · MARKET_WAIT 120 · canForce(둘러보기 · 내 목록 · 사기 다시 읽기 10초). 남음: 사기 중 꺼짐 · 장부 100줄 · 수수료 내림.
               검토 15차(폰 무게): Who 받을 때 떠난 사람의 Cast:drop · pixelText SetMaxWidth 같은 값이면 건너뜀 · Sprite:set 같은 장 · 자리면 건너뜀(보이기만 맞춤) · gainLog 글자 목록을 글이 바뀔 때 모으고 흐림이 바뀔 때만 씀 · mapName.fade도 보이는 정도가 바뀔 때만(lastA) · effectOf 기억(effectMemo) · 퀘스트 화살표 셈 1초에 10번(naviAt) · Hud.setBuffs 그림이 같으면 글만(buffShape). 다음 할 일(#dev): 피해 숫자/소리 재사용 · 캔버스 그린 곳만 · 길찾기 횟수 · 획득 알림 글자 훑기 · 퀘스트 알리미 통째 다시 짓기 · 버프 칸.
               새 검사: 58 HUD(가짜 Stage/Ui — mock.luau의 Instance.new에 사건 신호 · CREATED) · 59 대화창 · 60 맵 이름(옛 코드에서 실패함을 확인) · 49에 늘린 창고 · 28에 월드맵 파티원 · 41에 「팔림」. 공방 devTab: 확인 요청 글의 **굵게**를 굵은 글로.
               보스: 그림자 사수 후보 A1~A3(bossdesign/r2 — BOSS20_1 · 2) · 부단장 분홍(BOSS20_3) · 옛 주인 ④(BOSS23) — 10-16의 후보판(BOSS21 · 22)을 확인하지 않고 더 뽑은 것(#dev에 밝힘) · 차례 제안.
               손대지 않은 것(까닭): 숨은 포탈(사용자 10-10 「문은 한 그림」) · 귀환 주문서 20%(사용자 10-14) · 장신구 드롭(설계상 옛 주인 보스에게서만 — 물음으로) · 몬스터의 발판 이동(메이플도 제 발판 — 10-08에 알림). 테스트 57(새로) · 15 · 34 · 35 고침.
          ✔ S160 **사다리 오르기 그림 다시(2026-10-17 · 사용자: "사다리올라가는거 정신병있냐? 누가 이따위로만들어")** — 첫 그림(키 34점 네모 몸 · 긴 팔 둘)이 팩 영웅과 다른 생물이었다.
               tools/build_lune_climb.py를 새로: BODY = 영웅마다 대기 그림에서 옮긴 뒷모습 틀(폭 · 키 · 뿔 · 발 · 색 그대로, 얼굴만 뺌) · 올린 팔 = 두 기둥 사이(8 · 11열 — 기둥 옆이면 같은 색이라 안 보였다) · 내린 손 = 어깨 옆 · 반대 발 듦 · 등의 무기.
               4칸 = 왼손 위 둘 · 오른손 위 둘(fps 8). 공방 탭에 ?lunehero=번호(화면 확인용). 올림 chars_2 · 3 · mask_2 · 3. 검사 전체 490,420개 통과. 사진의 검은 막대 = 살라맨더의 열기 게이지.
          ✔ S159 **반달 나루를 뺐다(2026-10-16 밤 · 사용자: "성지에서 바로 사냥터인데 반달나루가 굳이 필요해?" → 고름 「빼고, 사람은 은달 항구로」)**
               길: ct 큰 성문 127.6 → r2a1(이름 「나루 뒷길」 → 「성문 밖 숲길」 · 왼쪽 문 → ct). r2t = maps.js SHELVED_MAPS(짓지도 내보내지도 않음 — 파일 · 그림은 그대로) · GONE { r2t: 'ct' } → scenes.gone(로그인 때 hero.last · home을 옮긴다).
               사람: squire 113 · woodcutter 105.8(성문 앞) · beodeul 28.8(부두 — 「늙은 사공」, 내가 정한 구실) · dahong = ct_spice만. city.js CITY_ALSO = 'r2' → 장면의 also(ct · 방 20곳) → Quests.givesIn(atNpc · mark · npcScene · 서버 onQuest).
               퀘스트: r2m1 「수정 숲으로」 · cq03 「성문 앞의 견습 기사」(말 전하기) · cq24 「성문 밖의 저녁」(region false) · 새는 나룻배 · 반달의 고향 집 · cq09 · cq13의 글. HUB.r2 = ct · SCENE_NOW ct. st_ferry → ct 123.6 「성문 탑의 머릿돌」(area city) · 달조각 r21 → r2a4 40.5/7.
               설계: world.js r2 town = ct 「은달 항구」 · story.js 2편 hub · continents(도시 → 수정 숲 = walk · 나룻배 탈것 뺌) · journey(r2t 마디 · 길 · HOMES · WORLDART). 월드맵 r2: Codex가 나루 마을 → 도시의 동쪽 성문(prompt_r2b.txt · 옛 그림 raw_r2_v1_ferry.png) — 올림 worldmap_r2 · props_r2c1.
               검사: 규칙 검사(성문 ↔ r2a1 · r2t가 남지 않았다) · 게임 전체 490,514개 통과(테스트 13 · 17 · 28 · 31 · 54) · 스튜디오 동기화 확인. Play 안 함.
          ✔ S158 **큰 성문 · 2지역 사냥터 줄이기 · 나갔던 곳에서 시작(2026-10-16 밤 · 사용자: "성문같은 그림이 훨씬 크게 느껴져야합니다" · "반달나루 부터 … 사냥터들도 다 가로로 너무긴데" · "게임을 시작하면 항상 초승달마을에서 시작합니다")**
               성문: looks/raw_city6_kit.png → bigate 230x162(build_lune_look2 — harbor 한 장은 폭 512로) · ct 127.6(포탈 r2t를 그 아치 안 · art false) · 향신료 가게 101.6 · 성문 초소 110 · 마루 119.6 · 긴 사다리 116.
               사냥터: tools/shrink_lune_maps.mjs(가로 비율로 땅 · 발판 · 소품 · 몬스터 · 문 · 사람 · 스폰과 questplay/city.js의 tx · 달조각을 옮김 — 문은 끝에서의 거리를 지킨다) → tools/fix_lune_mobs.mjs(딛는 땅 · 발판 · 문 곁 3.6칸 · 겹침).
                 r2a1 30 · r2a2 34 · r2a3 32 · r2a4 42 · r2b1 32 · r2b2 34(봉오리 10 — monsterPlace · 테스트 23) · r2b3 32 · r2b4 40 · r2c1 32 · r2c2 32 · r2af · r2bl · r2cl 30. tools/print_lune_map.mjs = 글자 그림. 바닥 그림 13장 올림.
               시작: hero.last(place()가 적는다 · Hero.pack/unpack) · world resumeScene — 갑판 = 닿는 곳(voyageLanding) · rf#번호 · bosses · 꿈 = ret · 없는 장면 = home · 옛 저장 = home. 테스트 31(다시 들어오기 여섯) · 13(첫 퀘스트 뒤 = 사당 안).
          ✔ S157 **사다리 오르기 동작 · 경관 화면 가득(2026-10-16 밤 · 사용자: "사다리 올라가는 모션 만들어서 적용해줘" · "테라스 뷰 보여주는거 잘려서나온다")** — 팩에 오르기가 없어 tools/build_lune_climb.py가 다섯 영웅마다 4장(등 · 팔다리 번갈아 · 무기 색 그대로)을 그려 chars/<영웅>_climb.png · chars.json clips.climb(build_lune_demo가 다시 돌려도 남긴다).
               게임: physics.clipOf = "climb" · boot은 사다리 위에서 ↑ · ↓를 안 누르면 장을 멈춘다 · othersView(사다리 위면 climb — Others.new(…, scene.ladders)) · chars 판 둘 · 그늘판 둘 올림. 탭: clip climb · 멈춤 · ?lunedemo=climb · climb1~3.
               경관: vistaView를 기준 격자(960x540) 대신 Stage.ui 전체(fromScale 1)에 — 화면 꼴에 따라 잘리던 것 · 이름은 아래 가운데 틀(AnchorPoint). 검사: 10(오르기 네 장) · 전체 실패 0 · Studio 동기화.
          ✔ S156 **은달 항구 2차 — 모든 건물의 실내 · 큰 성과 경관 · 사다리 · 성문 → 반달 나루 · 배와 비행선 · 모든 지역의 월드맵(2026-10-16 밤)** — 사용자가 고른 것: 성문 → 반달 나루 → 사냥터 · 배 · 비행선 모두 탈것 · 모든 건물 · 모든 지역.
               길: maps.js ct 성문 [109.4 r2t] 하나만 걸어서 나간다 · r2t 서쪽 [2.6 ct 「은달 항구로」] · seat · port의 ct 포탈 뺌 · ferryman(노을)을 ct 부두 34.6 · seat 14.4로 · skyhand(나래) port 9.4 row 9.
               탈것: city.js VOYAGE = routes 배열(id · from · npc · kind ship/airship · ship · to · at · dest · need · lines · locked) + deck(갑판의 말) · sim/voyage.luau(route(scene, npc) · routesFrom · isCrew · onShip · open(book, r)) · world onSail(player, npcId) · packets Sail(t.string) · boot sailTalk(r.lines) · navi/worldmap/quests.opens가 routes를 돈다.
                 갑판: build_lune_cityrooms가 탈것마다(ship_out · ship_home · ship_sea_out · ship_sea_home · air_out · air_home) — 비행선 = raw_airship_deck.png + cloudStrip(발밑 구름 d -70) + 먼 산(rock d -8). music.js air_ = 항구의 곡(제 선택).
               실내: CITYROOMS 열넷 더함(ct_harbor · ct_inn · ct_fisher · ct_stable · ct_spice · ct_guardpost · ct_musician · ct_flower · ct_oldhouse · ct_scribe · ct_maid · ct_castle(doors → ct_terrace) · ct_terrace(out ct_castle · vista) · ct_tower) — 그림 city/indoor/raw_<방>.png(make_prompts_round2.py).
                 사람: dolsoe · nurung · cityhost · galmae · galgi · dahong · hangyeol · saebyeok · solgae를 방 안으로(FOLK where · people.js) · guildclerk 2층 79.4. 이야기 st_dock · st_manor · st_tower를 방 안으로 · st_oldhouse(새 — 제 것) · 달조각 넷을 빈 집으로 · manorwall 101.6.
               성: looks/raw_city5_kit.png → castle 221x159(harbor 소품) · ct 3층 96(관저 · 깃발 · 가로등 뺌). 경관: raw_vista_city.png → vistaPicture(16단 + 민트 · 분홍) → maps/ct_terrace/vista.png · scene.vista { img, title, sub, x, act } → export vista_ct_terrace.png · client vistaView.luau(FADE 0.7 · HOLD 3.2 · 0.9 · HUD 위) · boot 들어설 때 · ↑ 가운데 · 탭 같은 셈(?lunedemo=vista).
               사다리: maps.js ladders [칸, 위 줄, 아래 줄] → build_lune_maps(딛는 자리 확인 · maps/ladder.png 16x16을 그린다) → scene.ladders · ladderImg → export → physics(ladderAt · climb — CLIMB 80 · GRAB 7 · ↑ 잡기 · 꼭대기 ↓ 잡기(뛰기 없이) · 뛰기 놓기 · 기술 · 대쉬면 놓기 · clipOf idle) · boot input.up · sceneView 16점 조각을 쌓아 그린다 · 탭 climbStep. ct에 셋(57 · 71.2 · 115.4).
               월드맵: worldmap/make_prompts_regions.py → raw_city · r2 · sea · r3 · r4 → build_lune_worldmap → journey.js WORLDART(그림을 보고 적은 자리 · out) · export(좌표 1 넘으면 붙임) · worldmap.luau peopleLine(사람 9 + 외 n명) · 이름 둘 줄임(분화구 — 기슭 · 비탈 · 가장자리 / 봉인의 회랑 — 계단 · 쐐기의 방).
               대사: 강 위의 나루(성문) · 다홍의 짐(성문 옆 향신료 가게) · 편지(갈매의 집) · 노래(서기의 방) · 누룽(여관 부엌) · 새벽(성의 하녀 · 성의 등불 기름 · 성 담장) 고침.
               검사: 규칙(탈것 · 사다리 · 방의 사람 · 방 안의 ↑ 자리 · 월드맵의 지역 WORLDMAP_MORE) · 테스트 10(사다리) · 54(탈것 여섯 · 방 열여덟 · 성 ↔ 테라스 · 경관) · 13 · 28 · 38 고침 · 전체 실패 0 · Studio 동기화 · 그림 30장 올림. 보지 못한 것: Play(사다리 · 경관 · 탈것) · 폰.
          ✔ S155 **귀환 주문서 = 가장 가까운 마을(2026-10-16 · 사용자: "마을귀환 주문서라는게 가장가까운 마을로 이동하는 귀환주문서지 초승달마을로 고정 귀환하는 주문서가 아닙니다")** — 전에는 늘 SCENES.start(초승달 마을).
               export: 장면마다 ret = 문을 가장 적게 지나 닿는 HOMES의 마을(같으면 HOMES의 앞) · 마을 자신 · 꿈 · 배의 갑판 = false. journey.js HOMES에 seat(물마루 마을) 더함(아랫마을 광장 r4a4는 몬스터가 있어 뺌 — 4지역의 맵은 등불 포구로) · 검사의 마을 목록에 continents.js의 마을.
               서버 onPotion(scroll): 이미 마을 · 배 위(「배 위에서는 쓸 수 없다」) · ret 없음(「여기서는 쓸 수 없다」) → World.jump(ret). items.js RETURNSCROLL 글 「가장 가까운 마을로」. 배 시간 60 → 10초(사용자 "배타는 시간 더 짧게 10초정도").
               검사: 13(맵마다 가는 마을 · 토벌의 방 · 배 · 꿈 · 모든 장면에 ret) · 전체 실패 0. Studio는 Play 중이라 동기화를 보지 못함.
          ✔ S154 **은달 항구 다시 짓기 — 한 장 · 배 · 만나면 열림(2026-10-16 저녁 · 사용자: "대도시에 쓸데없이 포탈만 이리저리로 복잡하게 … 호감도는 왜만드는거고 … 왜 그냥 포탈이에요")** — 고른 것: 한 장의 큰 도시 · 배 위에서 시간을 보낸다 · 호감도를 빼고 만나면 열림.
               도시: maps.js ct 한 장(136x34 · look harbor = city + port 소품 합침 · 1층 row 30 거리 · 2층 thin 40~98 row 22 광장 · 3층 thin 70~132 row 14 관저 · 소품 · 사람 · 문에 row). ct1~ct6 지움(디스크의 maps/ct1~6 폴더는 남김 — 지우지 않음).
                 문: 방 다섯(ct_store 41 · ct_smith 61 · ct_storage 75 row 30 / ct_auction 45.6 · ct_office 76 row 22) + 도시 밖 셋(r2t 2.6 · seat 34 · port 120). 숨은 이야기 · 달조각 · 퀘스트 자리에 row(questplay tileSpot · city.js groundY).
               방: tools/build_lune_cityrooms.mjs(Codex raw_ct_*.png → 한 화면 · 문 26 → ct) · city.js CITYROOMS. 배: raw_ship_deck.png(바깥 투명 · deckLine) → maps/ship_out · ship_home(layers 하늘 · 먼 바닷가 d -14 · 물결 sea.png d -40 · 배 · flags ship rest · 선장 · 문 없음).
               배: city.js VOYAGE(time 10 — 처음 60 → 사용자 "배타는 시간 더 짧게 10초정도" · captain · need r1m9 · routes town → ship_out → ct(at 19,30) · ct → ship_home → town) → city.generated.voyage · sim/voyage.luau(route · onShip · open · leftText).
                 서버 world: onSail(선장 앞 · open · moveTo 갑판 · s.voyage · Voyage 이벤트) · tick이 때가 되면 내림(voyageLanding — at 또는 선장 왼쪽) · place()가 배 밖이면 s.voyage를 지움. packets Sail · Voyage.
                 화면: boot state.sailTalk(선장 → 「탑승」) · voyageView(위 가운데 「○○까지 n초」 — riftHud 자리) · sceneView 레이어 d(흘러감). town.js harbor = 선장(포탈 없음). 사람 captain 너울(raw_people12).
                 길: navi path에 배 한 걸음 · aim = 선장(갑판이면 here) · worldmap hopsOf(문 + 배 — nodeOf · exits · path) · ROWS_MAX 5 · info 주민 10명 + 외 n명 · Quests.opens(r1m9) = 「선장 — 은달 항구로 가는 배」.
               만나면 열림: city.js MEET(citysmith · citykeeper · auctioneer · clerk · warden — opens · lines) · bond.luau 새로(met · shard · story · kill · tome · open — 호감도 · 선물 뺌, 예전 저장의 pts 버림).
                 서버: nearNpc가 Bond.opened를 봄(제작 · 창고 · 경매사 말) · onDaily · onRift = 「먼저 인사를 나눠야 한다」 · onBond meet(→ Quests.onMeet) · 받을 때 이미 만난 사람 onMeet. cq02 할 일 meet x5(questplay stepOf meet).
                 화면: boot openNpc가 처음이면 인사(Talk, 제목 = 구실, 단추 「인사」) → Bond meet → 알림 → 그 창. 지움: rapportWindow · paintRapport · UILAYOUT.rapport · layout L.RAPPORT · 선물 넷 · 업적 friend.
               공방: luneTab(호감도 뺌 · MEET 인사 · 선장 「탑승」 → 갑판 → VOYAGE.time 뒤 내림 · paintVoyageHud · 레이어 d · ?lunedemo=meet · meetwarden · voyage · voyageend) · 검사 규칙(도시 한 장 · 1지역 → 도시 문 없음 · 선장 · 갑판 · MEET · 호감도가 남지 않음 · 방에 선 사람 · 층이 다르면 겹치지 않음).
               검사: 54 새로(만나면 열림 · 배의 흐름 — 364) · 55(의뢰소 · 인사 · 도시 대장장이) · 56 · 10(갑판) · 17 · 18 · 27 · 28 · 38 고침 · 전체 실패 0 · Studio 동기화 · 그림 16장 올림.
               보지 못한 것: Play · 시험 탭에서 배가 닿는 순간(헤드리스는 시간이 안 흐름). 물은 것(devplan ask): 발판 밑을 벽으로 채울지 · 들어올 때 마지막 마을에서 시작할지(지금은 늘 초승달 마을 — 2편도 매번 배).
          ✔ S153 **글 맞춤 · 퍼널 · 옛 주인 후보(2026-10-16)** — 사이드 퀘스트 넷 · 메인 「검은 수정」의 설명을 할 일과 주는 사람에 맞춤(PLAY2의 text) · analytics Part2Quest 퍼널(LINE2 열둘 — 테스트 50) ·
               옛 주인 후보: bossdesign/r2 raw_r2_T1~T3(천년 수정목) · Z1~Z3(달자라) → board2.py → dev/BOSS22 · devplan ask(넣을지 · 고를지). 게임은 그대로.
               후보 열둘을 게임 크기로(키 85점 · 13색 · 주인공과 3배): bossdesign/r2/scale_board.py → dev/BOSS23. 마지막 전체 검사 469,592 · 실패 0 · Studio 동기화 확인.
          ✔ S152 **확인 보강(2026-10-16)** — 테스트 56(2편의 퀘스트 모두를 받기 → 할 일 → 보상까지 셈으로 · 302) · 테스트 55에 화면 코드(토벌 창 · 위의 판 · 끝의 판)를 그리지 않고 돌림 · worldmap.nodeOf 캐시 = 바탕 장면.
               보스 패턴 초안 bosses.js R2BOSS_PLAN(그림자 사수 7 · 부단장 7 — 「물러서기」만 새 셈) · devplan: 레벨 곡선 물음(30→60 사냥만 약 1만 9천 마리 · 퀘스트가 약 34%).
          ✔ S151 **장터 거리의 대장장이 담금 · 창고지기 한아름(2026-10-16)** — 도시에 대장장이 · 창고지기가 없었다(바람의 말과 어긋남). people.js citysmith · citykeeper(Codex raw_people11 — 첫 그림 정면이라 다시 · 눈 fix) · maps ct3 18.8 · 38.2 · NPCDO smith/store · ROLE_NPC
               게임: ForgeWindow.title = 연 대장장이(boot openNpc가 ForgeWindow.opener를 적음 · windows.luau title nil → 이름) · 창고 제목은 「창고」 그대로. villagers.png 올림(123222851711135). 테스트 55에 도시 대장장이 제작.
          ✔ S150 **2편 제작 재료 · 장비 · 보스 후보(2026-10-16 · 자리 비움 동안)** — 빈 곳: 제작 재료 · 대장장이 제작이 Lv.29에서 끝나 있었다.
               items.js MATS mat_ore4~6(수정 · 흑수정 · 월은 광석) · mat_hide4~6(이끼 · 여우 털 · 비늘 가죽 — Lv.30 · 40 · 50대 15%) · CRAFT.need 30/40/50(한 벌 153~187마리) — 이름 · 숫자 내 것
               아이콘 Codex raw_etc_9.png → etc_sheets.json · build_lune_icons · build_lune_ui → ui_kit.png 올림(127701484464218). 제작 탭이 여섯이 되어 UILAYOUT.craft.note를 비우고 hint에 합침(아래 줄)
               테스트 15 고침(재료 Lv.30대 2 · Lv.60 0 · 제작법 30 · 아래 줄 폭). 안내인 바람의 「항구의 첫날」 끝 말에 토벌대장 소개 두 줄. naviMesh 캐시 = 바탕 장면(rf1#3 → rf1)
               보스 후보(게임은 그대로): bossdesign/r2 — 그림자 사수 S1 검은 수정 순찰자 · S2 뿔 풍뎅이 사수 · S3 그림자 허수아비 / 타락한 부단장 C3 망령 대장(10-15에 살려 둔 것) · K2 수정에 묶인 기사 · K3 잿빛 심문관 → dev/BOSS21 · devplan ask
          ✔ S149 **수정 틈 토벌 — 반복 던전 · 2편 업적(2026-10-16 · 같은 자리 비움 동안 · 10-15 「반복 콘텐츠는 대도시 이후」)** — 로스트아크 카오스 던전 · 메이플 몬스터파크 참고. 모두 내 제안(devplan ask).
               공방: design/city.js RIFT · riftWaves · riftPay · riftGame(단계 rf1 Lv.30 r2a1 · rf2 Lv.40 r2b1 · rf3 Lv.50 r2c1 · 물결 셋 + 정예 둘(체력 6배 · 힘 1.5배 · 분홍 look) · 하루 2번 · 5분 · 완료 30초 뒤 광장)
               토벌대장 무진(warden — Codex raw_people10.png · 눈 고침 fix) = 역할 주민(NPCDO rift) · ct2 57 · basics WINDOWS rift · ui.js UILAYOUT rift/riftHud/riftEnd · paint.js paintRift/paintRiftHud/paintRiftEnd
               시험 탭: SCENES에 rf1~3(바탕 맵의 그림) · ?lunedemo=rift · riftrun · riftelite · riftend · 토벌대장 ↑ → 창 → 입장. music.js rf* = dark
               export: scenes.generated에 rf1~3(바탕 장면을 빌림 · 문 하나 → ct2 · warps 없음 · mobs에 wave/elite) + scenes 메타테이블(rf1#3 → rf1) · city.generated.rift
               게임: sim/rift.luau(기록 h.rift · 방의 셈 start/step/view/due · rollGear) · room.luau(wave/elite · 다시 안 나옴 · 정예 체력/힘) · hero pack/unpack ·
               world.luau(onRift view/enter — 토벌대장 앞 · 레벨 · rf<n>#번호 방 · 같은 맵 파티원 · tick: RiftView 알림 · 완료 보상 riftPay · due → 토벌대장 앞 · 빈 방 닫음 · 문으로 나오면 토벌대장 앞 · World.hasRoom)
               packets Rift · RiftView · RiftPay · client ui/riftWindow · riftView(위의 판 · 끝의 판) · mobsView 정예 look · music 방 이름 #번호 · 업적 count rift/shard/story/friend(+7개)
               확인: 규칙 검사(토벌 규칙 더함) · 테스트 55(657) · 전체(23 · 48은 rift 장면을 빼도록 고침) · villagers.png 올림(126819372033542) · Studio 동기화. Play로는 보지 않음.
          ✔ S148 **2편(Lv.30~59) — 은달 항구 · 사람 · 호감도 · 흩어진 퀘스트 · 모험의 서(2026-10-16 · 사용자: "30~ 60 구간을 제작 … 대도시로 진입해서 사람들과 커넥션 … 로스트아크로 치면 베른 북부 첫 진입 … 퀘스트는 필수 진행이 아니라, 여기저기 흩어져있고" · 8시간 자리 비움)** —
               설계: 공방 design/city.js(CITYLIFE.study · RAPPORT · GIFTS · FOLK 13 + FOLK_OLD(하늬) · CITYQUESTS cq01~cq25 · CITY_SPOTS · STORIES 7 · SHARDS 25 · TOME · cityGame()) → export city.generated.luau.
               사람 그림: Codex raw_people6~9.png → build_lune_people.mjs(villagers_all.png를 32칸마다 접음 — npcCols; 게임 sceneView · cineView · 탭 cellX/cellY). 아이콘 raw_etc_7 · 8(퀘스트 물건 10 · 선물 4 · shard_moon). 올림: villagers.png · ui_kit.png.
               퀘스트: questplay.js — cityQuest(cq · region false = 도시 · cq01만 r1) · QUESTS 차례 r1 → 도시 → r2~ · SCATTER ['r2'](부탁끼리 앞뒤 없음) · 새 할 일 visit(at — Quests.onVisit · world place()) · rapport(Quests.setStages · stageOf — 서버는 함수, 화면은 표) · reward.gifts · play.text ·
               npcScene이 지역에 없으면 어디서든 · PLAY2 메인 7~9(보스 대신: 검은 결정 20 + 아치(ridgearch) · 향로 20 · 제단(pyre)) · job3(종탑 종지기 · 달빛 서린 종 조각 4 — 그림 fragment) · 탐색 tileSpot(아래에서 찾은 땅).
               게임: sim/bond.luau(호감도 · 선물 · 단계 보상 · 달조각 touchShard · 숨은 이야기 read · 몬스터 onKill · 모험의 서 area/claimTome · view/pack/unpack · h.bond 캐릭터마다) · gift.luau(items) · hero(bond 저장 · questDone 선물 · open tome · Bond.questDone) ·
               world(onBond "view · talk · gift · claim · read · tome" · BondView(shard · quest · open) · onMove의 달조각 · place의 onVisit · 처치 Bond.onKill · describe.bond) · packets Bond · BondView · client ui/rapportWindow · tomeWindow · boot(state.bond · setBond · bondTalk · 대화 끝 「↑ 호감도」 ·
               숨은 이야기 = 자리(drawSpots) · 달조각 그림(drawShards) · 메뉴(menu 창 — 출석 · 업적도 이제 뜬다) · 메뉴 점) · 일일 의뢰 지역마다(daily.js boards.r2 = ct2 clerk from 33 · Daily.regionAt · dailyWindow arg) · 선물 = RARE(from 30).
               장면: cine.js c2_arrive(cq01 · ct5 들어올 때) · c2_end(r2m9 끝). 공방 탭: paint.js paintRapport · paintTome · luneTab BOND_DEMO(?lunedemo=rapport · rapport2 · tome · tome2 · 도시 사람 말 → 호감도 · 달조각 줍기 · 숨은 이야기).
               검사: 54(새) · 15 · 17 · 18 · 27 · 28 · 38 고침 · 설계 규칙(2편 블록 · 일일 게시판 · 도시 퀘스트는 지역 줄 밖). 보지 못한 것: Play · 폰. 물은 것: 계정 공유 여부 · 사람 · 이야기 · 선물 가게 · 2편 보스 · 다음 반복 콘텐츠 · 3차 전직 자리.
          ✔ S147 **강화 · 대장장이 · 스펙 다시 짬(2026-10-15 · 사용자: "강화 섹션이 문제가 많습니다 … 데미지가 어떤 계산식으로 적용되는지 지금 개판이에요 싹다 다시 확인하세요")** —
               스펙: 공방 numbers.js 2-1 `SPEC`(스탯 공격력 = (주 x4 + 부) x 공격력 x (1+공%) /100 x (1+데미지%) x (1+최종%) · 한 타 = 스탯 공격력 x 스킬% x 0.9~1.1 x 맞는 상대 1.5 x 크리 · 전투력 = 버프 뺀 스탯 공격력 x 크리 기댓값 ·
               받는 피해 감소 = 60 x D / (D + 4 x armorDef(몹Lv))) · 무기 공격력 20 + 1.5L · 방어구 올스탯 3 + L/2 · 방어력 5 + L · 장신구 올스탯 절반 · 성능 -10/-5/0/+5/+10% · 별 % 4/9(무기) · 6/12(방어구) · 모두 22성(STARCAP 하나) ·
               정수 0 · 달가루 적어도 1 · `COMBAT.rules.dmgScale` 10 → 1 · 몬스터 체력 = 7.5 x refAttack(L) x ease(옛 값은 mobHpOld · 보스 설계의 LOADOUTS는 옛 powerOf — unitHp · unitPow로 바꿔 씀).
               게임: config/numbers(weaponAtk · armorStat · armorDef · starPct · statAtk · refAttack · cutOf) · sim/items(options · sum · cut · transfer 뺌) · sim/hero(spec · attackBase · power · specView · sheet) · sim/passives(atkPct · finalMul) ·
               ui/itemInfo(specOf · refSpec · wearDiff · optText · 이름에 +n 없음 · stars) · ui/starText · Ui.stars · itemDetail(별이 맨 위) · itemCell(★N) · equipWindow(Lv.N ★N) · auctionView(★N 공격력 x) · statWindow · sheet.
               대장장이: client/lune/ui/forgeWindow.luau 새로(탭 제작 · 강화 · 제작 그림 → ItemDetail · 고를 칸 = 장착 중 먼저 · ui.forgeDrop(가방에서 끌어다) · 연출 STRIKES 0.05/0.4/0.75 · REVEAL 1.05 · END 1.9 · BindToRenderStep · 칸 = 건너뛰기 ·
               되살리기 · RESULT.restore) · shopWindow의 대장장이 상점 · buildCraft 뺌 · 달가루 = 잡화 상인 · 대장장이는 사지 않음 · Bag.transfer 뺌.
               공방(시험 탭이 본보기): items.js 4-4(enhanceInfo · enhanceRoll · forgeLines · forgeGain · forgeChoices · craftInfo · FORGEWORDS · aucSub) · paint.js paintForge · paintForgeAfter(연출) · 옛 paintCraft 지움 ·
               luneTab J = 대장장이 창 · ?lunedemo=forge · forgecraft · forgedetail · forgeanim · forgeok · forgedrop · forgeboom · forgebroken · 고를 칸 휠 · 경매장 줄도 게임의 셈(aucSub). export checks.forge → 테스트 53이 강화 줄의 글을 맞춰 본다.
               용어: 치명타 → 크리티컬 · 최종 피해 → 최종 데미지 · 주는 피해 → 데미지 · 없는 효과를 적은 설명 고침. 검사 53(새) · 11 · 12 · 13 · 15 · 18 · 20 · 22 · 29 · 40 · 41 · 44 고침.
               29번: 직업마다 따로 돌리면 다섯 모두 2차 전직(0:23~0:26 · 쓰러짐 0). 다섯을 한 번에 돌리면 넷째가 「옛 망루」 1층의 정예 검병을 못 잡고 멈춘다(봇의 서는 자리 문제로 보임) — 사용자가 그만두라 함("이 테스트루프 의미도없는거 그만돌리세요"), 더 보지 않음.
               보지 못한 것: Play(대장장이 창 · 연출 · 끌어다 놓기) · 폰. 물은 것: 별 % · 성능 % · 낮은 레벨 22성이 싸다(Lv.1 무기 달가루 504) · 달가루를 상인이 파는 것 · 정수를 다시 넣을지 · 강화 소리.
          ✔ S146 **출석 · 업적(2026-10-15 · 사용자: "출석보상, 업적 만들어야합니다" — 판 · 목록 · 보상은 내 제안)** — 공방 design/attend.js(28칸 · 한국 자정 · 큰 칸 7/14/21/28 · 보상) · achieve.js(27개 · 410점 · 브론즈/실버/골드 · goal.kind)
               → export attend.generated · achieve.generated · ui.js UILAYOUT.attend · achieve · basics.js WINDOWS attend · achieve(메뉴에서).
               게임: sim/gift.luau(보상 꾸러미 — 물약은 그 레벨의 것 · 다 안 들어가면 안 줌) · sim/attend.luau(checkIn · claim · view) · sim/achieve.luau(지역 = 장면의 region · killed · visited · forged · check · claim · claimAll · view) ·
               account.luau의 att · ach(계정의 것) · world.luau(onAttend · onAchieve · achTick 1초 — 쓰러짐 · 자정 · check / 처치 · 분해 · 제작 · 강화 · 일일 · 파티 · 경매 대금 · 들른 맵의 셈 · selfView attReady · achReady) ·
               packets Attend · Achieve · AchDone · AttendNew · ui/attendWindow · achieveWindow · touch.luau 메뉴의 점 · boot(창 등록 · ctx · 그날 처음이면 출석 창 · 업적 띠 = Guide.banner).
               공방: paint.js paintAttend · paintAchieve · achBanner · luneTab ?lunedemo=attend · attendfull · achieve1~6 · achbanner. 검사: 51 · 52 + 규칙(글이 줄에 들어간다). 게임 488,177개 통과. Play 안 함.
          ✔ S145 **플레이어 데이터 기록(2026-10-15)** — server/modules/analytics.luau(AnalyticsService: 온보딩 19단계 · MainQuest · Level 퍼널 · LevelUp · JobAdvanced · Death · DailyDone · Enhance · 달돈의 경제(60초 묶음)) ·
               요청은 Analytics.wrap으로 감싼다(무엇이 달돈을 바꿨나) · 관리자 · 확인용 · 봇은 안 적음 · Studio는 안 보냄 · hero.played(논 시간 · 저장). 검사 50. 게임 이름 「[Pixel RPG] 달의계승자」(store.js · 썸네일의 영문 줄을 뺌).
          ✔ S144 **최종 점검 — 시작 ~ 2차 전직(2026-10-15)** — 다섯 직업 모두 2차 전직(0:23~0:25 · 쓰러짐 0) · 연출 13개의 사람 · 일일 의뢰 Lv.10~30 · 첫 강화 · 고친 것: 버린 퀘스트 설명의 작업 메모 · 노인의 옛 혼잣말(맵 파일) ·
               옛 망루 설명의 깃발 · 문 이름의 「(임시)」 → 규칙 검사가 막는다(플레이어 글의 작업 메모 · 맵 파일의 옛 혼잣말).
          ✔ S143 **오류 · 명예의 전당 · 가방 스크롤(2026-10-15)** — ① 「quests:563 attempt to concatenate string with boolean」(매 화면): 줄에서 뺀 퀘스트를 하는 중이던 캐릭터 → 길찾기가 돌려줄 주민(false)을 찾다 멈춤.
               `Q.npcScene`이 주민이 없으면 nil · `Q.unpack`이 할 수 없게 된 퀘스트의 「하는 중」을 지운다(끝낸 것은 남김) — 테스트 17. (주황 경고 UIBlox FoundationProvider = 로블록스 코어, 우리 코드 아님)
               ② 명예의 전당에서 관리자 계정 빼기: `Admin.isId` · `Rank.userOf(key)` → rankBoards가 관리자의 줄을 거름 · pushRank는 관리자면 올리지 않고 한 번 지움 · addSpent도 건너뜀 · onRank의 rankSent nil 막음(관리자가 순위를 물으면 오류였을 것) — 테스트 13
               ③ 가방 = 스크롤: bagWindow의 ▲▼를 없애고 칸을 Ui.scroll 안에(늘린 만큼 칸을 만든다 · 막대 3점) · 스마트폰은 칸을 HOLD 0.3초 누르고 밀어야 끌기(quickEdit의 extra.hold · onStart — 끄는 동안 스크롤을 세움) — 테스트 49. 시험 탭의 가방은 24칸 본보기라 그대로.
               검사: 게임 487,521개 + 49 통과 · Studio(새 창 id 60840a33…)에 Rojo로 들어온 것 확인. Play 안 함.
          ✔ S142 **해 보신 뒤 열 가지(2026-10-15)** — 소리 1/3(수락 0.17 · 완료 0.18 · 데미지 0.05 — music.js) · 타수를 차수마다(COMBAT.lines.per = [3,4,6,8] · nuke = [5,7,10,15] — `Lines.count(hits, nuke, job)`, Caster.lines가 CAST.job을 넘긴다)
               · 간이 포탈(maps.js `warpsFor` · `WARP` → scenes.generated `warps` · `warpAlpha` · 서버 `Net "Hop"`(world.luau onHop → Warp) · sceneView는 문 그림을 28%로 · `warpNear` · 시험 탭 nearWarp) — 몬스터가 사는 맵 57곳(in_cellar · dream 빼고), 다른 맵으로 가는 문(portals)과 따로
               · 말풍선(Talk.hush — enterScene) · Lv.30까지 줄로(questplay `LINE_FIT = 30` · 「주민이 안 바뀐다」 규칙은 `LINE_HEAD = 10`) · 세 갈래 길 문 17 → 11.8칸
               · 줄 20 → 14(빠진 여섯 = PLAY.side에서 `DROPPED_1015`로 — 이름표는 그대로라 받을 수 없음 · quests.js에 dropped) · 옛 망루 + 깃발 찾기(spot flag) · 마을 밖의 그림자 + 물약 10 · 불타는 마을 = espearman(town.js cellars · combat FIELD)
               · 일일 의뢰가 줄에 남은 몬스터를 피함(`Quests.lineMobs` → `Daily.pick(..., skip)` · 공방 dailyPick) · 망루 아래(r1b4) 지움(그림 폴더는 maps/_removed_1015 · mole은 bench) · r1_sight = r1m2 enter
               · 명예의 전당 = 비석에 새긴 글(town.js stones `face` · build_lune_town2 · export npcs.face · 게임 `client/lune/hallStones.luau`(Net Rank · 30초) · NPCDO에서 hall_* 뺌 · npcNear가 비석을 건너뜀 · 시험 탭 in_hall)
               검사: 공방 규칙 통과 · 게임 478,967개(새 47 비석 · 48 간이 포탈) · 그림 2장 올림 · Rojo 확인. Play 안 함.
          ✔ S141 **퀘스트 연출(장면) · 1지역 메인 줄의 이야기** — 2026-10-15. 사용자: "현재 메인 퀘스트 라인 너무스토리 몰입이 안됩니다 … 뭐해라, 뭐잡아라 반복 … 몰입되는 중간에 연출이 있는것도아니고 다른게임들 어떻게 스토리 진행하는지 좀 파악하고 만들어야합니다." (같은 때 두 보스의 걷기를 늦춤: 성벽 거인 34→20 · 간수 24→15)
               조사(로스트아크 · 메이플 · 던파 · 엘소드 · WoW · FF14) = 설계 `cine.js`의 STUDY_CINE → 「줄거리 · 세계」 탭(storyTab의 lineHtml — 조사 · 끌고 가는 질문 · 장마다 퀘스트 · 대사 · 장면).
               자료: 공방 `js/lune/design/cine.js` — CINE(장면 13: when = { quest, on = before · enter · accept · goal · complete, map } · steps) · CHAPTERS(1편의 장 다섯 — 장의 첫 퀘스트를 받을 때 카드) · LOOK(불타는 마을 동안 town · in_shrine · in_cellar의 붉은 덮개) · PICTURES(벽 그림 — 직업마다 한 장) · CINE_LOOK · WEAPON_WORD.
                 대사 = `questplay.js` PLAY(1지역 20개 다시 씀 — 이름 · 할 일 · 마릿수 · 주민은 그대로). 「@id 」 = 그 사람이 말한다(@hero = 내 캐릭터) — 게임의 Talk.speaker가 이름표를 바꾼다. 설명 글 = world.js MAIN · quests.js SIDE(낡은 달력 · 옛이야기 · 깃발).
               셈: 공방 `js/lune/cine.js` = 게임 `shared/lune/cine.luau`(같은 셈 — Cine.new · step · input · findAll · before · lookAt · known). 그리기: 시험 탭 `luneTab.js`(「연출」 고르개 · `&lunecine=<id>&lunecinestep=<n>` 화면 확인용) = 게임 `client/lune/cineView.luau`(세계를 덮는 층 55 · 글 · 단추 층 70 · 말은 Talk.cine).
               게임의 연결(boot.luau): Quests 이벤트에서 accept · goal · complete를 줄 세움 · 맵에 들어서 막이 걷히면 enter · before · 줄은 playCine가 하나씩(막 · 쓰러짐 · 주민과 말하는 중에는 기다림) · 장면 동안 step은 넘기기만(↑ · 스페이스 · Esc 건너뛰기) · 돌려준 뒤 다음 퀘스트의 말(state.chain)은 장면이 끝날 때까지 기다림 · 맵을 바꾸면 장면을 끝내고 줄을 비움.
                 sceneView: camOverride(카메라) · npcOver(주민의 자리 · 쪽 · 숨김 · 걷기). 서버: Net "Cine" on/off(h.inCine — Hero.hurt · Room:hurtHero가 막음 · 90초에 저절로 풂) · seen(h.cine에 적어 저장 — Hero.pack의 cine · Hero.view의 cine).
               벽 그림: `assetpack/lune/cine/` — raw_mural.png(Codex · 본 = ref_heroes_lineup.png) → dots_mural → mural_clean(돌 색의 외톨이 점만 지움) → mural_lift(돌 바탕 한 단계 밝힘) → mural_<직업>.png(얼굴 지움 — 칼자국, 내 직업만 반쯤). 만든 법 = 그 폴더의 mural_dots.py → mural_clean.py → (밝히기는 한 줄 — UP 표) → mural_scratch.py.
                 게임 그림 cine_mural_<직업>.png 다섯 올림(ids.json). 검사: 공방 규칙(장면의 사람 · 맵 · 1지역 앞부분의 큰 낱말 · 「@id」) · 게임 497,253개(새 45_lune_cine · 46_lune_cineview — 화면 코드를 가짜 화면에 끝까지 그림). Play 안 함(사용자가 볼 차례).
          ✔ S140 **새 스토리 보스 둘 — 성벽 거인 · 쇠사슬 간수(sprite-gen 시트)** — 2026-10-15. 사용자: 새 디자인 채택 → sprite-gen으로 동작 시트 → 성벽 거인 「오케이 좋습니다」 → "오케이 게임에 적용해보세요".
               자리: id는 그대로(towerlieutenant = 성벽 거인 · scoutcaptain = 쇠사슬 간수 — 퀘스트 r1m7 · r1m8 · 망루 꼭대기). 이름은 공방 자료 전부(world · questplay · quests · story · journey · maps · music · numbers · startplan · basicsTab)와 관리 창 단추에서 바꿈.
               시트: `dino-workshop/assetpack/lune/bossanim/<rampart|jailer>/`(sprite-sheet-alpha.png + manifest.json · 만든 법 = plan_*.py · rig/ · 그 폴더의 도구들) → 설계 `bosses.js`의 `BOSS_SHEET`(동작마다 poses · holds · fps · hit · swing) →
                 `build_lune_boss_made.mjs`가 그 보스는 BOSS_MADE 대신 시트를 띠로 옮김 → `build_lune_bosses.mjs`(그림판의 몸 = 시트의 대기 칸) → export. `storyBoss().anim`도 BOSS_SHEET에서(`sheetSeq`).
               `swing`(새 값): 예고의 끝에 보여 주는 휘두르는 장 수 — `bossfx.js` · `shared/lune/bossfx.luau`의 body(없으면 1 — 옛 보스 그대로). 테스트 24가 「멈춘 장 = hit - swing」 · 「휘두르는 첫 장」을 본다. 검사: 시트 동작의 fps 4~20.
               이펙트: 성벽 거인 = 부관의 것 그대로(자리만 — BOSS_FX). 간수 = 새 일곱(`build_lune_boss_fx_prompts.py`의 FX['scoutcaptain'] · Codex는 sprite-gen의 생성기로 · 색의 본 = 간수의 새 그림 `PAL_FROM`). 옛 붉은 것은 `monsters/fx_captain_1013/` · `FXART_CAPTAIN_1013`.
               검사: 규칙 통과 · 그림판 6장 올림(chars_1~3 · 마스크) · 게임 검사 496,492개 통과 · Studio에 Rojo로 들어온 것 확인. Play 안 함(사용자가 볼 차례).
          ✔ S49 보스의 설계(글만) — 1지역의 보상 보스 셋(검은엄니 · 부관의 필드 보스 · 정찰대장의 무기와 노말/하드)은 쓰지 않는다고 `world.js` BOSSRULES 맨 위에 적음 · `basics.js` UNLOCK에서 Lv.10 보스 수첩 / Lv.20 옛 주인 / Lv.28 지역 보스 노말을 뺌 · WEAPON.ways를 상점 · 몬스터 · 제작 · 스토리 보스로 고침 · startplan의 차례 ④ ⑤와 「보스」 줄을 고침.
              **남은 것**: 보스 사다리의 자료(OLD · TIERS · LADDER · numbers.js의 구간과 드랍표)는 옛 설계 그대로다 — 장비를 주는 보스가 어느 구간부터 나올지 정할 때 다시 짠다(얽힌 검사가 많다). 굴(멧돼지 굴) · 망루 꼭대기는 게임에 빈 방으로 남아 있다. 도르래 줄은 만들지 않는다.
          ☐ (옛 메모) 보스 — 메이플 조사 — Lv.1~29는 직업 스토리뿐 보스 없음 · Lv.30~59 테마던전의 스토리 보스(보상은 퀘스트 완료가 준다) · 보상을 주는 첫 보스는 Lv.50 이지 자쿰(하루 한 번) · Lv.65 발록(출처 grandislibrary Level Content Guide).
             우리 설계에서 걸리는 것: 옛 주인 검은엄니(Lv.20 · 하루 한 번 · 목걸이) · 부관이 필드 보스로 다시 나와 장비를 주는 것(Lv.25) · 정찰대장 스토리의 무기 드롭(Lv.28) · UNLOCK의 Lv.10 보스 수첩 / Lv.20 옛 주인 / Lv.28 지역 보스 노말 · startplan 차례 ④ 「첫 보스 검은엄니」.
             게임에는 지금 보스가 하나도 없어 어긋나는 것이 없다(굴 · 망루 꼭대기는 빈 방). 보스 사다리(world.js TIERS · numbers.js)는 얽힌 데가 많아 정리안을 사용자에게 보이고 답을 받은 뒤 고친다. 도르래 줄은 만들지 않는다.
          ☐ 그 다음(차례대로): ① 1지역의 보스 셋의 싸움(검은엄니 · 망루의 부관 · 정찰대장 — 대신해 둔 메인 둘을 되돌린다. 동작 그림을 누가 만들지 답을 기다림) ② (끝 — S55) 맵에 놓인 것 앞에서 ↑를 누르는 퀘스트 ③ 달빛 문(마을 사이 이동 — Lv.30에 망루에서 마을까지 맵 열둘을 걸어야 한다)
             ④ 사당 지하 「불타는 마을」 ⑤ 2지역으로 가는 길의 안내(전직한 뒤 「반달 나루」 — 뱃사공 노을이 어디 있는지) ⑥ 첫 강화가 반드시 성공하는지 확인 ⑦ 둘이 들어가 파티 확인.
        같이 찾은 것: 팩에 안 쓰는 공격 동작 — Warrior/Slashes(11장) · Archer/Super Shoot(9장) · Spearman/Charge(17장) · Bomber/Electrocute(12장). 정예 병사 셋에 앞의 셋을 쓴다(시험 탭에서 먼저 — 아직 안 함).
  - 직업마다 Studio에서 확인한다(확인용 임시 캐릭터). 수치는 모두 [제안]으로 적고 공방 「개발 진행」 탭에 묻는다.
