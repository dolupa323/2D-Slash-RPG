# -*- coding: utf-8 -*-
# studio_patch.py의 빠른 판(2026-12-21 S822): Rojo 기록(/api/subscribe/0)을 못 받을 때(연결이 끊긴다) · 큰 파일에서 difflib가 10분 넘게 걸릴 때 쓴다.
#   python studio_patch_fast.py <고침 폴더> <이미 만든 고침 수(다음 번호 - 1)> <Studio 경로> <Studio의 길이 n> <Studio의 지문 s> [...]
#   Studio가 가진 판은 <고침 폴더>/studio_ver/*.txt 에서 찾는다 — 보통 git에서 꺼낸다: git show <Studio가 가진 커밋>:SpriteDemo/src/<파일> > studio_ver/<아무 이름>.txt
#   차이는 git diff(조각 하나 = 한 줄)로 셈한다. 출력은 studio_patch.py와 같은 studio_patch_<k>.luau.
#   글에 폭 0 공백(일본어 · 태국어 번역)이 있으면 execute_luau에 옮겨 적기 전에 \u{200B} 꼴로 바꿔 적는다(안 보여서 빠뜨린다 — 지문 검사가 막아 주기는 한다).
import sys, os, io, json, re, subprocess
sys.path.insert(0, 'C:/YJS/Roblox/sprite-gen/SpriteDemo/tools')
import studio_patch as P
OUT = sys.argv[1].rstrip('/') + '/'
VD = OUT + 'studio_ver/'
versions = {}
for f in os.listdir(VD):
    t = open(VD + f, 'rb').read().decode('utf-8').replace('\r', '')
    versions[P.sums(t.encode('utf-8'))] = t
k = int(sys.argv[2])
args = sys.argv[3:]
for i in range(0, len(args), 3):
    path, n, s = args[i], int(args[i + 1]), int(args[i + 2])
    f = P.disk_file(path)
    new = open(f, 'rb').read().decode('utf-8').replace('\r', '')
    nn, ns = P.sums(new.encode('utf-8'))
    old = versions.get((n, s))
    if old is None:
        print('NOVERSION', path); continue
    A, B = P.pieces(old), P.pieces(new)
    assert ''.join(A) == old and ''.join(B) == new
    fa, fb = OUT + '_a.txt', OUT + '_b.txt'
    io.open(fa, 'w', encoding='utf-8', newline='\n').write(''.join(json.dumps(x, ensure_ascii=True) + '\n' for x in A))
    io.open(fb, 'w', encoding='utf-8', newline='\n').write(''.join(json.dumps(x, ensure_ascii=True) + '\n' for x in B))
    r = subprocess.run(['git', '-c', 'core.autocrlf=false', 'diff', '--no-index', '--no-color', '-U0', '--minimal', fa, fb], capture_output=True)
    ops = []
    for m in re.finditer(rb'^@@ -(\d+)(?:,(\d+))? \+(\d+)(?:,(\d+))? @@', r.stdout, re.M):
        i1 = int(m.group(1)); c = int(m.group(2)) if m.group(2) is not None else 1
        j1 = int(m.group(3)); d = int(m.group(4)) if m.group(4) is not None else 1
        at = i1 - 1 if c > 0 else i1
        jb = j1 - 1 if d > 0 else j1
        ops.append((at, c, ''.join(B[jb:jb + d])))
    T = list(A)
    for (at, d, ins) in reversed(ops):
        T[at:at + d] = P.pieces(ins)
    assert ''.join(T) == new, path
    body = '\n'.join(ins for (_, _, ins) in ops)
    lvl = 1
    while (']' + '=' * lvl + ']') in body or any(ins.endswith(']' + '=' * j) for (_, _, ins) in ops for j in range(0, lvl + 1)):
        lvl += 1
    eq = '=' * lvl
    lua = ['local path = %s' % json.dumps(path), P.LUA_HEAD.replace('NEW_N', str(nn)).replace('NEW_S', str(ns)).replace('OLD_N', str(n)).replace('OLD_S', str(s)), 'local ops = {']
    for (at, d, ins) in ops:
        if ins:
            lua.append('\t{ %d, %d, [%s[\n%s]%s] },' % (at, d, eq, ins, eq))
        else:
            lua.append('\t{ %d, %d },' % (at, d))
    lua.append('}')
    lua.append(P.LUA_TAIL.replace('NEW_N', str(nn)).replace('NEW_S', str(ns)))
    k += 1
    out = OUT + 'studio_patch_%d.luau' % k
    io.open(out, 'w', encoding='utf-8', newline='\n').write('\n'.join(lua))
    print('OK', path, 'ops', len(ops), 'bytes', os.path.getsize(out), '->', 'studio_patch_%d.luau' % k)
