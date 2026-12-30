# Studio 없이 게임 로직을 돌려 보는 테스트 실행기.
#   python tools/test/run.py            (SpriteDemo 폴더에서)
# 하는 일: src/shared · src/server 의 .luau 모듈을 전부 한 파일로 묶고(모듈마다 함수로 감쌈), 로블록스 환경을 흉내 낸
#  가짜 환경(tools/test/mock.luau: game · script · require · Vector2 · Random · task(가짜 시계) …) 위에서
#  tools/test/tests/*.luau 를 차례로 실행한다. 실행은 tools/luau/luau.exe(공식 Luau).
# 클라이언트 화면 모듈(src/client)은 GUI가 필요해서 묶지 않는다 — 컴파일 검사(luau-compile)만 한다.
# 빠르게(2026-12-12 S734 — 사용자 "개발효율화도 해봐"): 시험이 여럿이면 프로그램 여러 개로 나눠 함께 돌린다.
#   python tools/test/run.py -j 1       예전처럼 하나로 · -j 4 넷으로(안 적으면 시험 수와 코어 수로 정한다 — LUNE_JOBS=4도 같다)
#   나눈 묶음 파일과 시험마다 걸린 초(다음 번에 고르게 나누는 데 쓴다)는 임시 폴더의 lune_test/에 둔다.
import sys; sys.dont_write_bytecode = True  # (lint_tables의 __pycache__를 만들지 않는다)
import bisect, os, subprocess, glob, json, re, tempfile, time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, '..', '..'))
SRC = os.path.join(ROOT, 'src')
LUAU = os.path.join(ROOT, 'tools', 'luau', 'luau.exe')
COMPILE = os.path.join(ROOT, 'tools', 'luau', 'luau-compile.exe')
OUT = os.path.join(HERE, os.environ.get('LUNE_BUNDLE', '_bundle.luau'))  # LUNE_BUNDLE=_bundle2.luau: a second run at the same time writes its own bundle (2026-11-19)
NL = chr(10)

# client/modules/ui(도트 글씨 — 폭 재기 · 줄바꿈)는 화면 없이도 돌릴 수 있어 같이 묶는다
MOUNTS = [('shared', 'ReplicatedStorage/shared'), ('server', 'ServerScriptService/server'), ('client/modules/ui', 'Client/ui'), ('client/lune', 'Client/lune')]
PARAMS = 'script, game, require, task, os, typeof, Vector2, Random, Color3, UDim2, Enum, Instance, warn, print, workspace, tick'

CORES = os.cpu_count() or 4
TMP = os.path.join(tempfile.gettempdir(), 'lune_test')
TIMES = os.path.join(TMP, 'times.json')  # { 시험 이름: 지난번에 걸린 초 }

def each(fn, items):
    """파일마다 부르는 일을 여러 개 함께 한다(차례는 그대로)."""
    with ThreadPoolExecutor(max(2, CORES - 2)) as ex:
        return list(ex.map(fn, items))

def compile_all():
    files = glob.glob(os.path.join(SRC, '**', '*.luau'), recursive=True)
    def one(f):
        r = subprocess.run([COMPILE, '--null', f], capture_output=True, text=True, encoding='utf-8', errors='replace')
        out = r.stdout + r.stderr
        return None if ('Compiled' in out and 'Error' not in out and r.returncode == 0) else out.strip()  # 문법 오류가 있어도 'Compiled 0 KLOC'이 찍힌다
    bad = 0
    for f, err in zip(files, each(one, files)):
        if err is not None:
            bad += 1; print('  컴파일 실패', os.path.relpath(f, SRC), err)
    print(f'[컴파일] {len(files)}개 파일, 실패 {bad}개')
    return bad

def wanted():
    """명령줄에 적은 시험 이름들(없으면 빈 목록 = 모두)"""
    args, names, skip = sys.argv[1:], [], False
    for a in args:
        if skip:
            skip = False
        elif a == '-j':
            skip = True
        elif not a.startswith('-'):
            names.append(a)
    return names

LINES = {}  # { 묶음 파일: [(그 파일이 시작하는 줄, 원래 파일), …] } — 오류의 줄 번호를 원래 파일로 되돌린다(2026-12-12 S734)

def real_place(text, out):
    """글 속의 「…/bundle_1_0.luau:208882」를 「server/lune/modules/world.luau:512」로 바꾼다"""
    rows = LINES.get(out, [])
    starts = [r[0] for r in rows]
    def one(m):
        n = int(m.group(1))
        k = bisect.bisect_right(starts, n) - 1
        return f'{rows[k][1]}:{n - rows[k][0] + 1}' if k >= 0 else m.group(0)
    return re.sub(r'[^\s\["]*' + re.escape(os.path.basename(out)) + r':(\d+)', one, text)

def bundle(only=None, out=None):
    """only = 넣을 시험 이름들(안 주면 명령줄의 것) · out = 적을 파일(안 주면 OUT)"""
    parts = [open(os.path.join(HERE, 'mock.luau'), encoding='utf-8').read()]
    rows = [(1, 'tools/test/mock.luau')]  # (이 파일의 첫 줄이 묶음의 몇째 줄인가, 이름)
    upto = [0, 0]  # 줄을 센 조각의 수, 거기까지의 줄 수
    def add(head, src, name):
        upto[1] += sum(p.count(NL) + 1 for p in parts[upto[0]:])
        upto[0] = len(parts)
        rows.append((upto[1] + 2, name))  # 머리(한 줄)의 다음 줄부터
        parts.append(head + NL + src + NL + 'end' + (')' if head.startswith('runTest') else ''))
    # LUNE_PLAY=axion,salamander: tests/29_lune_playthrough.luau that plays to the 2nd job with those classes (unset = its short check only)
    play = os.environ.get('LUNE_PLAY', '')  # a trailing 0 ("axion0") = never visits the smith
    parts.append('PLAY_FULL = ' + ('"' + ''.join(c for c in play if c.isalnum() or c == ',') + '"' if play else 'nil'))
    # LUNE_PLAY_XP=2: a what-if for that playthrough - experience from Lv.10 on is multiplied (same as dividing the experience a level needs)
    try:
        parts.append('PLAY_XP = %g' % float(os.environ.get('LUNE_PLAY_XP', '1')))
    except ValueError:
        parts.append('PLAY_XP = 1')
    # LUNE_PLAY150=axion,riven: tests/221_lune_play150.luau - a virtual BURNING character played from creation to LUNE_PLAY150_TO (default 150) through every region (unset = that test only checks its setup)
    #   LUNE_PLAY150_XP=10: experience multiplier for that run (shortens the grind so the run fits in minutes; flow, not pacing, is what it checks) · LUNE_PLAY150_SECS=420: wall-clock budget per class
    p150 = os.environ.get('LUNE_PLAY150', '')
    parts.append('PLAY150 = ' + ('"' + ''.join(c for c in p150 if c.isalnum() or c == ',') + '"' if p150 else 'nil'))
    parts.append('PLAY150_TO = %d' % int(os.environ.get('LUNE_PLAY150_TO', '150')))
    parts.append('PLAY150_XP = %g' % float(os.environ.get('LUNE_PLAY150_XP', '10')))
    parts.append('PLAY150_SECS = %g' % float(os.environ.get('LUNE_PLAY150_SECS', '420')))
    parts.append('PLAY150_LOG = %s' % ('true' if os.environ.get('LUNE_PLAY150_LOG') else 'false'))
    parts.append('PLAY150_DEBUG = %s' % ('true' if os.environ.get('LUNE_PLAY150_DEBUG') else 'false'))
    # LUNE_NAVI_MAPS=r10,r11: tests/39_lune_navimesh.luau runs its "follows only the arrow" player over every map of those regions (a region id matches r10t, r10a1 ... but not r100; "all" = every map) instead of its fixed 7 maps (2026-12-11 S721)
    nm = os.environ.get('LUNE_NAVI_MAPS', '')
    parts.append('NAVI_MAPS = ' + ('"' + ''.join(c for c in nm if c.isalnum() or c in ',_') + '"' if nm else 'nil'))
    # LUNE_PLAY_NODODGE=1: the virtual player does NOT dodge story-boss attacks (it stands and hits) - measures whether the bosses can be beaten without dodging
    parts.append('PLAY_NODODGE = %s' % ('true' if os.environ.get('LUNE_PLAY_NODODGE') else 'false'))
    # LUNE_RAID=1: tests/104_lune_raid_dps.luau measures the 4-player max DPS against the weekly boss for real (about 2 minutes); unset = it only checks the recorded numbers against the boss HP
    parts.append('RAID_FULL = %s' % ('true' if os.environ.get('LUNE_RAID') else 'false'))
    # LUNE_RAID_LV=98,118: measure at these entry levels (normal,hard) instead of the weekly boss's own — sizing a new boss's HP (2026-10-29 용암 거인)
    rl = os.environ.get('LUNE_RAID_LV', '')
    parts.append('RAID_LV = %s' % (('{ normal = %d, hard = %d }' % tuple(int(x) for x in rl.split(',')[:2])) if rl else 'nil'))
    # LUNE_RAID_STAR=17,5: weapon/armor stars for the measured heroes (instead of RAIDDPS.gear) · LUNE_RAID_MAXSKILL=1: every skill of the hero's jobs at its max ·
    #   LUNE_RAID_BOSSLV=150: the boss level while measuring (instead of entry + 2) — sizing the Lv.150 lava giant (2026-11-03)
    rs = os.environ.get('LUNE_RAID_STAR', '')
    parts.append('RAID_STAR = %s' % (('{ weapon = %d, armor = %d }' % tuple(int(x) for x in rs.split(',')[:2])) if rs else 'nil'))
    parts.append('RAID_MAXSKILL = %s' % ('true' if os.environ.get('LUNE_RAID_MAXSKILL') else 'false'))
    # LUNE_RAID_AWAKEN=1: the hero has learned the awakening and uses it ONCE inside the measured window, while a burst buff is on (2026-11-20 awakening balance)
    parts.append('RAID_AWAKEN = %s' % ('true' if os.environ.get('LUNE_RAID_AWAKEN') else 'false'))
    # LUNE_RAID_AWAKEN_PLAIN=1 (with LUNE_RAID_AWAKEN=1): use it when NO burst buff is on instead (the awakening without burst buffs)
    parts.append('RAID_AWAKEN_PLAIN = %s' % ('true' if os.environ.get('LUNE_RAID_AWAKEN_PLAIN') else 'false'))
    parts.append('RAID_BOSSLV = %s' % (str(int(os.environ['LUNE_RAID_BOSSLV'])) if os.environ.get('LUNE_RAID_BOSSLV') else 'nil'))
    # LUNE_RAID_ONLY=salamander: only that class, alone (no parties, no checks) · LUNE_RAID_ENH=0.5: the salamander empowered skill's x times this (0 = off) — tuning one class quickly (2026-11-04)
    parts.append('RAID_ONLY = %s' % (('"%s"' % os.environ['LUNE_RAID_ONLY']) if os.environ.get('LUNE_RAID_ONLY') else 'nil'))
    parts.append('RAID_ENH = %s' % (repr(float(os.environ['LUNE_RAID_ENH'])) if os.environ.get('LUNE_RAID_ENH') else 'nil'))
    # LUNE_RAID_EXPERT=1: a skilled hand — per skill/state measured damage per second, reaper gauge→form→no-cd spam, salamander heat build→empowered (2026-11-07) · LUNE_RAID_SECS=180: measuring seconds
    parts.append('RAID_EXPERT = %s' % ('true' if os.environ.get('LUNE_RAID_EXPERT') else 'false'))
    parts.append('RAID_SECS = %s' % (str(int(os.environ['LUNE_RAID_SECS'])) if os.environ.get('LUNE_RAID_SECS') else 'nil'))
    # LUNE_RAID_SWAP=0.4: mooni's best play - between two actions switch to the healer mode, cast the crit buff (mn_smash_g), stay this many seconds, switch back; again 2 s before the buff ends (2026-11-24)
    parts.append('RAID_SWAP = %s' % (repr(float(os.environ['LUNE_RAID_SWAP'])) if os.environ.get('LUNE_RAID_SWAP') else 'nil'))
    # LUNE_RAID_STEP=0.2: riven presses Flash Shadow (rv_step) whenever the server says it is ready, at most once per this many seconds, even during other skills (anytime) - cooldown resets on a surviving poisoned enemy and in Eclipse are used like a player mashing the key; the gap = key press + server round trip (2026-12-18, the user: "섬영난타")
    parts.append('RAID_STEP = %s' % (repr(float(os.environ['LUNE_RAID_STEP'])) if os.environ.get('LUNE_RAID_STEP') else 'nil'))
    # LUNE_RAID_STEPMODE=any (default: anytime except while the awakening runs) | all (also during the awakening) | ecl (only while Eclipse is on) | out (only while it is off) | none (standard hand, only the per-skill [NOTE] tally)
    parts.append('RAID_STEPMODE = "%s"' % os.environ.get('LUNE_RAID_STEPMODE', 'any'))
    # LUNE_RAID_KILLSTEP=1: riven plays Assassination Chain as 1st part -> Flash Shadow (cuts the 1st part's tail) -> 2nd part, and in Eclipse also Flash Shadow after the 2nd part (S803)
    # S804q: the riven standard hand is now this (Flash Shadow has no cooldown and is meant as the cancel) - LUNE_RAID_NOKILLSTEP=1 = the old hand
    parts.append('RAID_KILLSTEP = %s' % ('nil' if os.environ.get('LUNE_RAID_NOKILLSTEP') else 'true'))
    parts.append('RAID_RATE = %s' % (repr(os.environ['LUNE_RAID_RATE']) if os.environ.get('LUNE_RAID_RATE') else 'nil'))
    parts.append('RAID_NOKILLCUT = %s' % ('true' if os.environ.get('LUNE_RAID_NOKILLCUT') else 'nil'))
    # LUNE_RAID_FILL=rp_behead: pin the expert hand's gauge/heat filler (no-cooldown skill) to compare cycles by real runs (2026-11-07)
    # LUNE_RAID_SKIP=rv_smoke,..: the expert hand never uses these (A/B a skill whose side effects the per-cast count cannot see — 2026-11-08)
    parts.append('RAID_SKIP = %s' % (('{ %s }' % ', '.join('["%s"] = true' % x for x in os.environ['LUNE_RAID_SKIP'].split(',') if x)) if os.environ.get('LUNE_RAID_SKIP') else 'nil'))
    # LUNE_RAID_FSPAM=rp_parade: in reaper form the expert hand spams this (60 s nukes still go first when ready) — the players' cycle (2026-11-09)
    parts.append('RAID_FSPAM = %s' % (('"%s"' % os.environ['LUNE_RAID_FSPAM']) if os.environ.get('LUNE_RAID_FSPAM') else 'nil'))
    # LUNE_RAID_NOCUT=1: the salamander hand does not cancel recoveries (measures the cancel's share - 2026-11-30)
    parts.append('RAID_NOCUT = %s' % ('true' if os.environ.get('LUNE_RAID_NOCUT') else 'nil'))
    # LUNE_RAID_MOONQ=mn_burst: mooni's default hand fills the moon with this quick skill and spends the full moon on the boss skill only (ordering test, 2026-12-01)
    parts.append('RAID_MOONQ = %s' % (('"%s"' % os.environ['LUNE_RAID_MOONQ']) if os.environ.get('LUNE_RAID_MOONQ') else 'nil'))
    parts.append('RAID_DIR1 = %s' % ('true' if os.environ.get('LUNE_RAID_DIR1') else 'nil'))  # the hand sends facing 1 on every segment (the behaviour before 2026-12-01)
    parts.append('RAID_FULLWAIT = %s' % ('true' if os.environ.get('LUNE_RAID_FULLWAIT') else 'nil'))  # the hand always waits the whole charge time, even under full moon / surge (the behaviour before 2026-12-04)
    parts.append('RAID_FILL = %s' % (('"%s"' % os.environ['LUNE_RAID_FILL']) if os.environ.get('LUNE_RAID_FILL') else 'nil'))
    # LUNE_RAID_TL=1: count from the first second the boss can be hit (no warm-up) and print the DPS of the first 10/20/30/60/120 s + per 10 s (burst windows, 2026-12-12)
    parts.append('RAID_TL = %s' % ('true' if os.environ.get('LUNE_RAID_TL') else 'nil'))
    # LUNE_RAID_SHARE=1 (with LUNE_RAID_ONLY): print each skill's share of the boss damage, by the skill that dealt the hit (room.noteSkill - the boss log's names) - the rune power table (2026-12-16 S792)
    parts.append('RAID_SHARE = %s' % ('true' if os.environ.get('LUNE_RAID_SHARE') else 'nil'))
    # LUNE_RAID_MOON=1 (or a list tide,crit,sanct,halo): the measured hero gets a master mooni's party buffs, as World gives them to party members (2026-12-12 party balance)
    mo = os.environ.get('LUNE_RAID_MOON', '')
    mo = 'tide,crit,sanct,halo' if mo == '1' else mo
    parts.append('RAID_MOON = %s' % (('{ %s }' % ', '.join('["%s"] = true' % x for x in mo.split(',') if x)) if mo else 'nil'))
    # LUNE_RAID_ECRIT=1: every hit takes the crit expectation instead of a roll (short windows do not swing with luck, 2026-12-12)
    parts.append('RAID_ECRIT = %s' % ('true' if os.environ.get('LUNE_RAID_ECRIT') else 'nil'))
    # LUNE_RAID_GEM=10 (or 10,-rp_hour): the measured hero wears runes of that level on the skills with the highest share of its job (up to the slot count), minus the listed skills (2026-12-22 S833 Reaper's Hour rune)
    # LUNE_RAID_BIND=1: the hand also casts the bind skill (Crystal Prison / Underworld Chains) on cooldown — it deals a hit since 2026-12-22 S837; the default hand (the DPS standard) still leaves it out
    parts.append('RAID_BIND = %s' % ('true' if os.environ.get('LUNE_RAID_BIND') else 'false'))
    rg = [x for x in os.environ.get('LUNE_RAID_GEM', '').split(',') if x]
    parts.append('RAID_GEM = %s' % (('{ lv = %d, skip = { %s } }' % (int(rg[0]), ', '.join('["%s"] = true' % x[1:] for x in rg[1:] if x.startswith('-')))) if rg else 'nil'))
    # LUNE_RAID_MODE=hard: measure only that mode (the standard is the hard line)
    parts.append('RAID_MODE = %s' % (('"%s"' % os.environ['LUNE_RAID_MODE']) if os.environ.get('LUNE_RAID_MODE') else 'nil'))
    # LUNE_SKILLDPS=1: tests/131_lune_skill_dps.luau measures every 사냥기 · 보스기 alone on a boss (Lv.150 · all skills master) — the within-class order checks (2026-11-06)
    parts.append('SKILL_DPS = %s' % ('true' if os.environ.get('LUNE_SKILLDPS') else 'false'))
    # LUNE_LANG_SWEEP=1: every dot-font text is translated to English while the tests run; finish() lists what could not be translated (mock.luau)
    parts.append('LANG_SWEEP = %s; SWEEP_MISSING = {}; SWEEP_TEST = ""' % ('true' if os.environ.get('LUNE_LANG_SWEEP') else 'false'))
    #   LUNE_LANG_SWEEP=es / th / ja / zh (2026-12-06 S663 · ja S664 · zh S918): the dot-font texts are read in Spanish / Thai / Japanese instead (cuts are listed the same way; words that language lacks show in English)
    sl = os.environ.get('LUNE_LANG_SWEEP', '')
    parts.append('SWEEP_LANG = "%s"' % (sl if sl in ('es', 'th', 'ja', 'zh') else 'en'))
    # LUNE_CUT_SWEEP=1 (2026-11-24): record every text the dot-font module cuts (… / a word broken mid-way) without translating - the Korean baseline for the English sweep
    parts.append('CUT_SWEEP = %s; SWEEP_CUT = {}' % ('true' if os.environ.get('LUNE_CUT_SWEEP') else 'false'))
    # LUNE_BAD_SWEEP=1 (2026-12-11 S722): collect texts drawn on screen and values the server sends that look like errors (nil · nan · inf · leftover %d / {slot} / # · table: · error text); finish() prints BAD lines (mock.luau)
    parts.append('BAD_SWEEP = %s' % ('true' if os.environ.get('LUNE_BAD_SWEEP') else 'false'))
    # LUNE_FUZZ=<calls>[:<seed>[:deep]]: test 273 sends that many random requests to the server (short and fixed seed without it - 2026-12-12 S734)
    fz = os.environ.get('LUNE_FUZZ', '').split(':')
    parts.append('FUZZ_N = %s; FUZZ_SEED = %s' % (str(int(fz[0])) if fz[0] else 'nil', str(int(fz[1])) if len(fz) > 1 else 'nil'))
    parts.append('FUZZ_DEEP = %s' % ('true' if len(fz) > 2 else 'nil'))  # :deep at the end lists how often each request succeeded
    count = 0
    for folder, mount in MOUNTS:
        base = os.path.join(SRC, folder)
        for f in sorted(glob.glob(os.path.join(base, '**', '*.luau'), recursive=True)):
            rel = os.path.relpath(f, base).replace(os.sep, '/')
            name = rel[:-len('.luau')]
            if name.endswith('.server') or name.endswith('.client'):
                continue  # 스크립트(모듈이 아님)는 묶지 않는다
            add(f'MODULES[{mount + "/" + name!r}] = function({PARAMS})', open(f, encoding='utf-8').read(), f'{folder}/{rel}')
            count += 1
    tests = sorted(glob.glob(os.path.join(HERE, 'tests', '*.luau')))
    only = wanted() if only is None else only
    picked = [(os.path.basename(t)[:-5], open(t, encoding='utf-8').read()) for t in tests if not only or os.path.basename(t)[:-5] in only]
    # LUNE_SCREEN=<calls>[:<seed>[:<class>]]: test 275 plays the real client + server with that many random inputs (2026-12-12 S735)
    sc = os.environ.get('LUNE_SCREEN', '').split(':')
    parts.append('SCREEN_N = %s; SCREEN_SEED = %s; SCREEN_WHO = %s' % (str(int(sc[0])) if sc[0] else 'nil', str(int(sc[1])) if len(sc) > 1 and sc[1] else 'nil', '"%s"' % ''.join(c for c in sc[2] if c.isalnum()) if len(sc) > 2 else 'nil'))
    # LUNE_SWEEP=field|touch|rift|boss|santa: test 285 walks every map / dungeon / boss room with real controls and measures odd movement (part 1-8 = the first number of LUNE_SCREEN, 2026-12-13 S743)
    sw = os.environ.get('LUNE_SWEEP', '')
    parts.append('SWEEP_MODE = %s' % (('"%s"' % sw) if sw in ('field', 'touch', 'rift', 'boss', 'santa') else 'nil'))
    # LUNE_BOT=<quest|hunt|tour|content>:<game seconds>[:<level>[:<region or scene>]]: test 286 lets the debug AI (client/lune/debugBot.luau) play that long in one mode (2026-12-13 S744)
    #  level = every character starts at that level (quests below level-4 done) · region (r5) = start where the first open quest of that region is given · scene key = start there · 5th 'hard' = weekly bosses on hard (content)
    #  content + a content id in the 4th field (weekly boss id · dungeon/rift tier id · daily_<region>) = only that one (S746 — one gimmick at a time)
    bot = os.environ.get('LUNE_BOT', '').split(':')
    bot_lv = int(bot[2]) if len(bot) > 2 and bot[2].isdigit() else None
    bot_at = ''.join(c for c in bot[3] if c.isalnum() or c == '_') if len(bot) > 3 else ''
    bot_hard = 'true' if len(bot) > 4 and bot[4] == 'hard' else 'false'
    bot_trace = os.environ.get('LUNE_BOT_TRACE', '')  # seconds between trace lines (what the AI is doing, where)
    bot_trace = bot_trace if bot_trace.isdigit() else 'nil'
    # LUNE_BOT_HP=<fraction>: story/weekly boss HP x fraction in that run only (S746 — the AI's random gear is far below a party; reach the later gimmicks)
    try:
        bot_hp = '%g' % float(os.environ.get('LUNE_BOT_HP', ''))
    except ValueError:
        bot_hp = 'nil'
    parts.append('BOT_RUN = %s' % (('{ mode = "%s", secs = %d, level = %s, at = %s, hard = %s, trace = %s, hp = %s }' % (bot[0], int(bot[1]) if len(bot) > 1 and bot[1].isdigit() else 600, str(bot_lv) if bot_lv else 'nil', ('"%s"' % bot_at) if bot_at else 'nil', bot_hard, bot_trace, bot_hp)) if bot[0] in ('quest', 'hunt', 'tour', 'content') else 'nil'))
    if any('SCREEN_RIG' in src or 'SCREEN_GAME' in src for _, src in picked):  # the fake Roblox screen (official API list + instances) - only for the tests that use it
        for extra in ('roblox_api', 'screen_rig', 'screen_game'):
            add('do', open(os.path.join(HERE, extra + '.luau'), encoding='utf-8').read(), f'tools/test/{extra}.luau')
    for tname, src in picked:
        add(f'runTest({tname!r}, function()', src, f'tests/{tname}.luau')
    parts.append('finish()' + NL + 'print("[BUNDLE END]")')  # (이 줄이 나와야 끝까지 돈 것이다 — run_tests가 본다)
    open(out or OUT, 'w', encoding='utf-8', newline=NL).write(NL.join(parts))
    LINES[out or OUT] = rows
    return count, len(tests)

def lint_ui_names():
    """클라이언트 코드가 글자로 적은 UI 부품 이름(아이콘 · 버튼 색 · 게이지 색 · 부품)이 UI 키트에 실제로 있는지 본다.
    없는 이름은 실행 중에야 터지므로(pixelUI.Part의 assert) 여기서 미리 잡는다."""
    import re
    kit = open(os.path.join(SRC, 'shared', 'data', 'uiKit.generated.luau'), encoding='utf-8').read()
    names = set(re.findall(r'^		(\w+) = \{ x = ', kit, re.M))
    icons = open(os.path.join(SRC, 'shared', 'data', 'itemIcons.generated.luau'), encoding='utf-8').read()
    names |= set(re.findall(r'^		(\w+) = \{ x = ', icons, re.M))
    rules = [
        (r'Icon = "(\w+)"', 'icon_%s'), (r'UI\.Icon\([^,()]+,\s*"(\w+)"', 'icon_%s'), (r'Image = "(\w+)"', '%s'),
        (r'[Cc]olor = "(\w+)"', 'button_%s'), (r'UI\.Bar\([^()]*"(\w+)"\)', 'bar_fill_%s'),
        (r'UI\.Part\([^,()]+,\s*"(\w+)"\s*[,)]', '%s'), (r'RectOffset\("(\w+)"\)', '%s'), (r'(?:then|else) "(tab_\w+|slot\w*)"', '%s'),
    ]
    bad = 0
    for f in glob.glob(os.path.join(SRC, 'client', '**', '*.luau'), recursive=True):
        rel = os.path.relpath(f, SRC).replace(os.sep, '/')
        for n, line in enumerate(open(f, encoding='utf-8').read().split(NL), 1):
            if line.strip().startswith('--') or 'lint: optional' in line:
                continue
            for pattern, fmt in rules:
                for m in re.finditer(pattern, line):
                    name = fmt % m.group(1)
                    if name not in names:
                        bad += 1; print(f'  UI 부품 없음 {name} ({rel}:{n})')
    print(f'[UI 부품 이름] 키트 부품 {len(names)}개, 없는 이름 {bad}개')
    return bad

def lint_windows():
    """「달의 계승자」의 화면 코드가 등록하는 창(Windows.register("id", …))이 공방의 창 목록(ui.generated.luau의 windows — 공방 design/basics.js의 WINDOWS)에 모두 있는지 본다.
    없으면 게임이 시작할 때 windows.luau의 assert(「공방에 없는 창」)로 멈춘다 — 2026-10-24 보스 창(weekly)을 목록에 빠뜨려 캐릭터 선택에서 「잠시만 기다려 주세요」로 멈췄다."""
    import re
    ui = open(os.path.join(SRC, 'shared', 'lune', 'data', 'ui.generated.luau'), encoding='utf-8').read()
    have = set(re.findall(r'\{ id = "(\w+)", name = "[^"]*", key = ', ui))
    bad, n = 0, 0
    for f in glob.glob(os.path.join(SRC, 'client', 'lune', '**', '*.luau'), recursive=True):
        for k, line in enumerate(open(f, encoding='utf-8').read().split(NL), 1):
            for m in re.finditer(r'Windows\.register\("(\w+)"', line):
                n += 1
                if m.group(1) not in have:
                    bad += 1; print(f'  공방 창 목록에 없는 창 {m.group(1)} ({os.path.relpath(f, SRC)}:{k}) — 공방 design/basics.js의 WINDOWS에 넣을 것')
    print(f'[창 등록] 등록 {n}곳, 공방 목록에 없는 창 {bad}개')
    return bad

def lint_packets():
    """「달의 계승자」의 화면 코드가 서버에 보내는 것(Net.FireServer · Net.Invoke("이름", …))의 인자 수가 패킷 정의(shared/lune/net/packets.luau의 Args)와 맞는지 본다.
    서버의 net.luau는 정의보다 많은 인자 · 모자란 인자(t.any가 아닌 자리)를 「형식에 맞지 않아 버려졌다」로 조용히 버린다 — 2026-11-04 Skill에 여섯째(살라맨더의 강화판)를 더하고
    정의를 고치지 않아 모든 기술이 버려졌다(사용자 "공격자체가 고장났는데"). 시험은 핸들러를 바로 불러 그 검사를 지나지 않았다."""
    import re
    def args_of(text, i):  # text[i] == '(' 또는 '{' — 맨 바깥의 쉼표로 나눈 조각들과 끝난 자리
        close = {'(': ')', '{': '}', '[': ']'}
        stack, parts, cur, j = [text[i]], [], '', i + 1
        while j < len(text) and stack:
            c = text[j]
            if c in (chr(34), chr(39), chr(96)):  # 따옴표 " ' ` 안은 건너뛴다
                k = j + 1
                while k < len(text) and text[k] != c:
                    k += 2 if text[k] == chr(92) else 1
                cur += text[j:k + 1]; j = k + 1; continue
            if text.startswith('--', j):
                k = text.find(NL, j); j = len(text) if k < 0 else k; continue
            if c in close:
                stack.append(c)
            elif c in ')}]':
                stack.pop()
                if not stack:
                    break
            elif c == ',' and len(stack) == 1:
                parts.append(cur.strip()); cur = ''; j += 1; continue
            cur += c; j += 1
        if cur.strip():
            parts.append(cur.strip())
        return parts, j
    src = open(os.path.join(SRC, 'shared', 'lune', 'net', 'packets.luau'), encoding='utf-8').read()
    defs = {}
    for m in re.finditer(r'^	(\w+) = \{', src, re.M):
        body, _ = args_of(src, m.end() - 1)
        for part in body:
            if part.startswith('Args = {'):
                defs[m.group(1)] = args_of(part, part.index('{'))[0]
    bad, n = 0, 0
    for f in glob.glob(os.path.join(SRC, 'client', 'lune', '**', '*.luau'), recursive=True):
        text = open(f, encoding='utf-8').read()
        for m in re.finditer(r'Net\.(FireServer|Invoke)\(\s*"(\w+)"', text):
            name = m.group(2)
            if name not in defs:
                continue
            parts, _ = args_of(text, text.index('(', m.start()))
            got, want = parts[1:], defs[name]
            n += 1
            line = text.count(NL, 0, m.start()) + 1
            if got and got[-1] == '...':
                continue
            if len(got) > len(want) or any(a != 't.any' for a in want[len(got):]):
                bad += 1; print(f'  인자 수가 패킷 정의와 다르다 {name}: 보냄 {len(got)} · 정의 {len(want)} ({os.path.relpath(f, SRC)}:{line}) — shared/lune/net/packets.luau의 Args를 고칠 것')
    print(f'[패킷 인자] 보내는 곳 {n}곳, 정의와 다른 곳 {bad}개')
    return bad

def lint_render_step():
    """「달의 계승자」의 화면 코드(src/client/lune)는 화면을 RunService.RenderStepped 이벤트(PreRender 포함)에서 고치면 안 된다 — RunService:BindToRenderStep으로 고친다.
    그 이벤트는 Roblox가 그 장의 틀 크기를 셈한 뒤에 불려서, 그림의 자리(ImageRect)는 이번 장에 · 틀의 크기(Size)는 다음 장에 적용된다.
    그러면 동작의 장이 바뀔 때마다 한 장씩 그림이 앞 장의 크기로 늘어나 그려진다(2026-10-10 캐릭터 만들기 화면 — 사용자의 영상 bug.mp4).
    chooser.luau는 쓰지 않는 예전 화면이라 뺀다(머리말에 적어 두었다)."""
    import re
    bad = 0; n = 0
    base = os.path.join(SRC, 'client', 'lune')
    for f in glob.glob(os.path.join(base, '**', '*.luau'), recursive=True):
        if os.path.basename(f) == 'chooser.luau':
            continue
        n += 1
        for k, line in enumerate(open(f, encoding='utf-8').read().split(NL), 1):
            code = line.split('--')[0]
            if re.search(r'\.(RenderStepped|PreRender)\s*:\s*(Connect|Once|Wait)', code):
                bad += 1; print(f'  RenderStepped 이벤트에서 화면을 고친다 ({os.path.relpath(f, SRC)}:{k}) — BindToRenderStep을 쓸 것')
    print(f'[화면을 고치는 때] 파일 {n}개, RenderStepped 이벤트를 쓰는 곳 {bad}개')
    return bad

def lint_control_chars():
    """코드 파일(src · 시험)에 제어 문자가 없어야 한다(2026-11-24): 고치는 스크립트가 루아의 십진 이스케이프("\\236\\153\\184")를 팔진수로 읽어
    지도 창(mapWindow.luau)에 깨진 바이트를 적었다 — 컴파일은 되고, 영문 화면에서 그 줄이 돌 때만 「malformed pattern」으로 터졌다.
    탭 · 줄바꿈 말고의 제어 문자(0x00~0x1F · 0x7F~0x9F)와 깨진 UTF-8을 찾는다."""
    import re
    CONTROL = re.compile('[' + chr(0) + '-' + chr(8) + chr(11) + chr(12) + chr(14) + '-' + chr(31) + chr(127) + '-' + chr(159) + ']')
    bad = 0; n = 0
    roots = [os.path.join(SRC, '**', '*.luau'), os.path.join(HERE, 'tests', '*.luau'), os.path.join(HERE, 'mock.luau')]
    for pat in roots:
        for f in glob.glob(pat, recursive=True):
            n += 1
            try:
                s = open(f, encoding='utf-8', newline='').read()
            except UnicodeDecodeError as e:
                bad += 1; print(f'  깨진 UTF-8 ({os.path.relpath(f, ROOT)}): {e}')
                continue
            m = CONTROL.search(s)
            if m:
                bad += 1; print(f'  제어 문자 U+{ord(m.group(0)):04X} ({os.path.relpath(f, ROOT)}:{s.count(NL, 0, m.start()) + 1})')
    print(f'[깨진 글자] 파일 {n}개, 제어 문자가 든 파일 {bad}개')
    return bad

def lint_tables():
    """한 표에 같은 이름표 두 번 · 값이 여럿인 자리에 if 식 하나(lint_tables.py — 2026-12-12 S734)"""
    import lint_tables as L
    files = glob.glob(os.path.join(SRC, '**', '*.luau'), recursive=True)
    bad = 0
    for f, found in zip(files, each(lambda f: L.scan(open(f, encoding='utf-8').read()), files)):
        for line, text in found:
            bad += 1; print(f'  {text} ({os.path.relpath(f, SRC)}:{line})')
    print(f'[표 · if 식] 파일 {len(files)}개, 잘못된 곳 {bad}개')
    return bad

# Luau가 처음부터 아는 이름들 + Roblox가 주는 이름들(이 밖의 전역을 쓰면 「정의되지 않은 이름」)
KNOWN_GLOBALS = set('''
    _G _VERSION assert error getmetatable ipairs loadstring newproxy next pairs pcall print rawequal rawget rawlen rawset require select setmetatable
    tonumber tostring type typeof unpack xpcall bit32 buffer coroutine debug math os string table utf8 vector gcinfo
    script game workspace Enum Instance task UDim2 UDim Color3 Vector2 Vector3 Random warn tick CFrame TweenInfo Rect NumberSequence NumberSequenceKeypoint
    ColorSequence ColorSequenceKeypoint NumberRange Font shared time wait spawn delay Content DateTime Ray Region3 PhysicalProperties OverlapParams RaycastParams
'''.split())

def lint_globals():
    """새 게임(lune) 코드에서 정의되지 않은 이름을 쓰는 곳을 찾는다.
    아래쪽에서 정의한 지역 변수를 위쪽 함수가 쓰면 Luau는 그것을 전역(nil)으로 본다 — 컴파일은 되고 실행 중에야 터지므로 여기서 잡는다.
    (2026-12-12 S734: luau-analyze는 world.luau 하나의 타입을 셈하는 데 222초를 썼다 → 컴파일러가 적은 명령 목록(luau-compile --text)에서
     전역을 읽는 줄(GETGLOBAL · SETGLOBAL · GETIMPORT)을 본다 — 같은 것을 0.2초에 찾는다.)"""
    files = [f for d in ('shared', 'server', 'client') for f in glob.glob(os.path.join(SRC, d, 'lune', '**', '*.luau'), recursive=True) if not f.endswith('.generated.luau')]
    op = re.compile(r"^(?:L\d+: )?(?:GETIMPORT|GETGLOBAL|SETGLOBAL) .*\['?([A-Za-z_]\w*)") # (L12: = 뛰어 오는 자리의 꼬리표 — 2026-12-14 S748 전에는 이 줄들을 건너뛰었다)
    at = re.compile(r'^\s*(\d+): ')
    def one(f):
        r = subprocess.run([COMPILE, '--text', '-O0', f], capture_output=True, text=True, encoding='utf-8', errors='replace')
        found, line, n = [], 0, 0
        for row in r.stdout.split(NL):
            m = at.match(row)
            if m:
                line = int(m.group(1)); continue
            m = op.match(row)
            if m:
                n += 1
                if m.group(1) not in KNOWN_GLOBALS and (m.group(1), line) not in found:
                    found.append((m.group(1), line))
        return n, found
    bad, reads = 0, 0
    for f, (n, found) in zip(files, each(one, files)):
        reads += n
        for name, line in found:
            bad += 1; print(f'  정의되지 않은 이름 {name} — {os.path.relpath(f, SRC)}:{line}')
    if files and reads == 0:
        bad += 1; print('  명령 목록에서 전역을 하나도 읽지 못했다 — luau-compile --text의 모양이 바뀌었는지 볼 것')
    print(f'[전역 이름] 파일 {len(files)}개, 정의되지 않은 이름 {bad}개')
    return bad

def jobs_for(count):
    """몇으로 나눌까: -j 4 · -j4 · LUNE_JOBS=4 · 안 적으면 시험 8개마다 하나(코어 - 4 · 많아야 8 — 하나가 메모리 0.3 ~ 1GB를 쓴다)"""
    n = os.environ.get('LUNE_JOBS')
    for k, a in enumerate(sys.argv[1:], 1):
        if a == '-j' and k + 1 < len(sys.argv):
            n = sys.argv[k + 1]
        elif re.fullmatch(r'-j\d+', a):
            n = a[2:]
    if n:
        return max(1, min(int(n), count))
    return max(1, min(8, CORES - 4, -(-count // 8)))

def run_tests(names, jobs):
    """시험을 jobs개로 나눠 함께 돌린다. 지난번에 오래 걸린 것부터 가장 덜 찬 묶음에 넣는다. 돌려주는 것 = 실패 수"""
    os.makedirs(TMP, exist_ok=True)
    try:
        took = json.load(open(TIMES, encoding='utf-8'))
    except (OSError, ValueError):
        took = {}
    piles = [[0.0, []] for _ in range(jobs)]
    for t in sorted(names, key=lambda t: -took.get(t, 2.0)):
        p = min(piles, key=lambda p: p[0])
        p[0] += took.get(t, 2.0); p[1].append(t)
    def one(k):
        out = os.path.join(TMP, f'bundle_{os.getpid()}_{k}.luau')
        bundle(sorted(piles[k][1]), out)
        r = subprocess.run([LUAU, out], capture_output=True, text=True, encoding='utf-8', errors='replace')
        os.remove(out)
        r.stdout, r.stderr = real_place(r.stdout, out), real_place(r.stderr, out)
        return r
    t0 = time.time()
    with ThreadPoolExecutor(jobs) as ex:
        runs = list(ex.map(one, range(jobs)))
    blocks, tail, total, failed, broke, now = {}, [], 0, 0, 0, {}
    for k, r in enumerate(runs):
        hold, ended, sums = [], False, (0, 0)
        for line in r.stdout.rstrip().split(NL):
            m = re.match(r'^\[TIME\] (.+) ([\d.]+)$', line)
            if m:
                if m.group(1) in names:
                    now[m.group(1)] = float(m.group(2))
                continue
            m = re.match(r'^== 전체 검사 (\d+)개, 실패 (\d+)개 ==$', line)
            if m:  # (시험 244 · 264 ~ 267은 제 끝에서도 이 줄을 적는다 — 그때까지의 합이므로 마지막 것만 센다)
                sums = (int(m.group(1)), int(m.group(2))); continue
            if line == '[BUNDLE END]':
                ended = True; continue
            m = re.match(r'^\[(\w+)\] 검사 \d+개, 실패 \d+개$', line)
            hold.append(line)
            if m and m.group(1) in names:
                blocks[m.group(1)] = hold; hold = []
        total += sums[0]; failed += sums[1]
        tail += hold
        if r.stderr.strip():
            tail.append(r.stderr.rstrip())
        if not ended or r.returncode != 0:
            broke += 1
            tail.append(f'  FAIL 묶음 {k + 1}이 끝까지 돌지 못했다(끝낸 시험 {sum(t in blocks for t in piles[k][1])}/{len(piles[k][1])}): ' + ' '.join(t for t in sorted(piles[k][1]) if t not in blocks))
    for t in sorted(blocks):
        print(NL.join(blocks[t]))
    if tail:
        print(NL.join(tail))
    took.update(now)
    json.dump(took, open(TIMES, 'w', encoding='utf-8'), ensure_ascii=False)
    slow = sorted(now.items(), key=lambda x: -x[1])[:5]
    print(f'[나눠 돌림] 묶음 {jobs}개 · {time.time() - t0:.0f}초(하나로 돌리면 {sum(now.values()):.0f}초쯤) · 오래 걸린 시험 ' + ' · '.join(f'{t} {v:.0f}초' for t, v in slow))
    print(f'== 전체 검사 {total}개, 실패 {failed + broke}개 ==')
    return failed + broke

if __name__ == '__main__':
    sys.stdout.reconfigure(encoding='utf-8')
    bad = compile_all()
    bad += lint_ui_names()
    bad += lint_globals()
    bad += lint_control_chars()
    bad += lint_tables()
    bad += lint_render_step()
    bad += lint_windows()
    bad += lint_packets()
    every = sorted(os.path.basename(t)[:-5] for t in glob.glob(os.path.join(HERE, 'tests', '*.luau')))
    names = wanted()
    for t in names:
        if t not in every:  # (2026-12-12 S734: 이름을 잘못 적으면 「검사 0개, 실패 0개」로 끝나 다 된 것처럼 보였다)
            bad += 1; print(f'  그런 시험이 없다: {t}' + ''.join(f' · {x}' for x in every if x[:4] == t[:4]))
    names = [t for t in every if not names or t in names]
    print(f'[묶음] 시험 {len(names)}개(모두 {len(every)}개)')
    bad += run_tests(names, jobs_for(len(names))) if names else 0
    sys.exit(1 if bad else 0)
