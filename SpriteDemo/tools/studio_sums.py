import os, sys
SRC = 'C:/YJS/Roblox/sprite-gen/SpriteDemo/src'
ROOT = {'shared': 'ReplicatedStorage.shared', 'server': 'ServerScriptService.server', 'client': 'StarterPlayer.StarterPlayerScripts.client'}
rows = []
for top, base in ROOT.items():
    for d, _, files in os.walk(os.path.join(SRC, top)):
        rel = os.path.relpath(d, os.path.join(SRC, top)).replace(os.sep, '/')
        parts = [] if rel == '.' else rel.split('/')
        for f in files:
            if not (f.endswith('.luau') or f.endswith('.lua')):
                continue
            name = f.rsplit('.', 1)[0]
            for suf in ('.server', '.client'):
                if name.endswith(suf):
                    name = name[:-len(suf)]
            path = '.'.join([base] + parts + ([] if name == 'init' else [name]))
            b = open(os.path.join(d, f), 'rb').read()
            s = 0; n = 0
            for c in b:
                if c != 13:
                    s = (s * 31 + c) % 4294967296; n += 1
            rows.append((path, n, s))
rows.sort(key=lambda r: r[0].encode())
groups = {}
for path, n, s in rows:
    g = '.'.join(path.split('.')[:4])
    d, k = groups.get(g, (0, 0))
    d = (d * 131 + n) % 4294967296
    d = (d * 131 + s) % 4294967296
    groups[g] = (d, k + 1)
D=0
for path,n,s2 in rows:
    D=(D*131+n)%4294967296; D=(D*131+s2)%4294967296
print('TOTAL', len(rows), 'digest', D, rows[0][0], rows[-1][0])
if len(sys.argv) > 1:
    for path, n, s in rows:
        if path.startswith(sys.argv[1]):
            print('%s|%d|%d' % (path, n, s))
if len(sys.argv) > 1 and sys.argv[1] == '--groups':
    # Luau 쪽에 넣을 표: 묶음(경로의 앞 네 마디) → 지문
    print('{ ' + ', '.join('["%s"] = %d' % (g, d) for g, (d, k) in sorted(groups.items())) + ' }')
