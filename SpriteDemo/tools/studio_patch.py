# -*- coding: utf-8 -*-
# Studio의 Rojo 플러그인이 죽어(C stack overflow) 변경을 받지 못할 때: 디스크와 다른 스크립트를 execute_luau 로 맞추는 Luau 코드를 만든다.
#   python studio_patch.py [--fresh] <Studio 경로> <Studio의 길이 n> <Studio의 지문 s> [<경로> <n> <s> ...]
#   하는 일: Rojo 서버의 변경 기록(/api/subscribe/0 — 서버가 뜬 뒤의 모든 변경과 그때의 Source)에서 Studio가 지금 가진 판(길이 · 지문이 같은 것)을 찾는다
#           → 그 판과 디스크의 지금 파일을 조각(쉼표나 줄바꿈으로 끝나는 토막) 단위로 견줘 「몇째 조각부터 몇 개를 지우고 이 글을 넣는다」 목록을 만든다
#           → Luau: Source 를 같은 조각으로 나눠 목록을 아래에서 위로 적용 → 길이 · 지문이 디스크와 같을 때만 Source 를 바꾼다(다르면 아무것도 바꾸지 않고 알린다).
#   출력: <scratchpad>/studio_patch_<n>.luau (한 파일에 하나) — 그 내용을 execute_luau 에 넣는다.
import sys, os, json, difflib, urllib.request, io, re
import tempfile
SP = (os.environ.get('LUNE_PATCH_OUT') or tempfile.gettempdir()).replace('\\', '/').rstrip('/') + '/'  # 고침 파일 · Rojo 기록을 두는 곳(LUNE_PATCH_OUT 로 바꾼다)
SRC = 'C:/YJS/Roblox/sprite-gen/SpriteDemo/src'
ROOT = {'ReplicatedStorage.shared': 'shared', 'ServerScriptService.server': 'server', 'StarterPlayer.StarterPlayerScripts.client': 'client'}
PIECE = re.compile(r'[^,\n]*[,\n]?')
def pieces(t):
    return [x for x in PIECE.findall(t) if x]
def sums(b):
    s = 0; n = 0
    for c in b:
        if c != 13:
            s = (s * 31 + c) % 4294967296; n += 1
    return n, s
def disk_file(path):
    for base, top in ROOT.items():
        if path == base or path.startswith(base + '.'):
            parts = path[len(base) + 1:].split('.') if len(path) > len(base) else []
            def find(d, rest):  # 이름에 점이 든 모듈(…generated)이 있어 긴 이름부터 맞춰 본다
                if not rest:
                    for f in ('init.luau', 'init.server.luau', 'init.client.luau'):
                        if os.path.isfile(os.path.join(d, f)): return os.path.join(d, f)
                    return None
                for k in range(len(rest), 0, -1):
                    name = '.'.join(rest[:k])
                    if k == len(rest):
                        for suf in ('.luau', '.server.luau', '.client.luau', '.lua'):
                            p = os.path.join(d, name + suf)
                            if os.path.isfile(p): return p
                    p = os.path.join(d, name)
                    if os.path.isdir(p):
                        r = find(p, rest[k:])
                        if r: return r
                return None
            return find(os.path.join(SRC, top), parts)
    return None
LUA_HEAD = r'''local function resolve(p)
	local segs = string.split(p, ".")
	local cur = game:GetService(segs[1])
	local i = 2
	while i <= #segs do
		local got = nil
		for k = #segs, i, -1 do
			local ch = cur:FindFirstChild(table.concat(segs, ".", i, k))
			if ch then got = ch; i = k + 1; break end
		end
		if not got then return nil end
		cur = got
	end
	return cur
end
local function sums(src)
	local s, n = 0, 0
	for i = 1, #src do
		local c = string.byte(src, i)
		if c ~= 13 then s = (s * 31 + c) % 4294967296; n += 1 end
	end
	return n, s
end
local function pieces(text)
	local t = {}
	for piece in text:gmatch("[^,\n]*[,\n]?") do
		if piece ~= "" then table.insert(t, piece) end
	end
	return t
end
local inst = resolve(path)
if not inst then return "NOINST " .. path end
local src = inst.Source:gsub("\r", "")
local n0, s0 = sums(src)
if n0 == NEW_N and s0 == NEW_S then return "ALREADY " .. path end
if n0 ~= OLD_N or s0 ~= OLD_S then return ("OTHERVERSION %s %d %d"):format(path, n0, s0) end
local lines = pieces(src)
'''
LUA_TAIL = r'''for i = #ops, 1, -1 do
	local at, d, text = ops[i][1], ops[i][2], ops[i][3]
	for _ = 1, d do table.remove(lines, at + 1) end
	if text then
		local ins = pieces(text)
		for j = #ins, 1, -1 do table.insert(lines, at + 1, ins[j]) end
	end
end
local out = table.concat(lines)
local n1, s1 = sums(out)
if n1 ~= NEW_N or s1 ~= NEW_S then return ("MISMATCH %s %d %d"):format(path, n1, s1) end
game:GetService("ScriptEditorService"):UpdateSourceAsync(inst, function() return out end)
local n2, s2 = sums(inst.Source)
return ("PATCHED %s %d %d ops=%d"):format(path, n2, s2, #ops)
'''
if __name__ == '__main__':
    LOG = SP + 'rojo_sub0.json'
    if not os.path.exists(LOG) or '--fresh' in sys.argv:
        urllib.request.urlretrieve('http://127.0.0.1:34872/api/subscribe/0', LOG)
    msgs = json.loads(open(LOG, 'rb').read().decode('utf-8'))['messages']
    versions = {}  # (n, s) → text
    def take(src):
        if isinstance(src, dict) and isinstance(src.get('String'), str):
            t = src['String'].replace('\r', '')
            versions[sums(t.encode('utf-8'))] = t
    for m in msgs:
        for u in m.get('updated', []):
            take((u.get('changedProperties') or {}).get('Source'))
        if isinstance(m.get('added'), dict):
            for a in m['added'].values():
                take((a.get('Properties') or {}).get('Source'))
    # 따로 떠 둔 Studio의 판(<scratchpad>/studio_ver/*.txt)도 본다
    VD = SP + 'studio_ver/'
    if os.path.isdir(VD):
        for f in os.listdir(VD):
            t = open(VD + f, 'rb').read().decode('utf-8').replace('\r', '')
            versions[sums(t.encode('utf-8'))] = t
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    k = 0
    for i in range(0, len(args), 3):
        path, n, s = args[i], int(args[i + 1]), int(args[i + 2])
        f = disk_file(path)
        if not f:
            print('NOFILE', path); continue
        new = open(f, 'rb').read().decode('utf-8').replace('\r', '')
        nn, ns = sums(new.encode('utf-8'))
        if (nn, ns) == (n, s):
            print('SAME', path); continue
        old = versions.get((n, s))
        if old is None:
            print('NOVERSION', path); continue
        A, B = pieces(old), pieces(new)
        assert ''.join(A) == old and ''.join(B) == new
        ops = []
        for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, A, B, autojunk=False).get_opcodes():
            if tag != 'equal':
                ops.append((i1, i2 - i1, ''.join(B[j1:j2])))
        T = list(A)
        for (at, d, ins) in reversed(ops):
            T[at:at + d] = pieces(ins)
        assert ''.join(T) == new
        body = '\n'.join(ins for (_, _, ins) in ops)
        lvl = 1
        while (']' + '=' * lvl + ']') in body or any(ins.endswith(']' + '=' * j) for (_, _, ins) in ops for j in range(0, lvl + 1)):
            lvl += 1
        eq = '=' * lvl
        lua = ['local path = %s' % json.dumps(path), LUA_HEAD.replace('NEW_N', str(nn)).replace('NEW_S', str(ns)).replace('OLD_N', str(n)).replace('OLD_S', str(s)), 'local ops = {']
        for (at, d, ins) in ops:
            if ins:
                # 긴 문자열 글자틀은 맨 앞의 줄바꿈 하나를 버린다 → 늘 하나 넣어 둔다
                lua.append('\t{ %d, %d, [%s[\n%s]%s] },' % (at, d, eq, ins, eq))
            else:
                lua.append('\t{ %d, %d },' % (at, d))
        lua.append('}')
        lua.append(LUA_TAIL.replace('NEW_N', str(nn)).replace('NEW_S', str(ns)))
        k += 1
        tag = (sys.argv[sys.argv.index('--tag') + 1] if '--tag' in sys.argv else '')
        out = SP + 'studio_patch_%s%d.luau' % (tag, k)
        io.open(out, 'w', encoding='utf-8', newline='\n').write('\n'.join(lua))
        print('OK', path, 'ops', len(ops), 'bytes', os.path.getsize(out), '->', out)
