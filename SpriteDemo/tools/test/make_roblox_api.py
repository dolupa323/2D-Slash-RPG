# 로블록스의 공식 API 목록(Full-API-Dump.json)에서 화면 코드가 쓰는 종류만 뽑아 tools/test/roblox_api.luau를 짓는다(2026-12-12 S735 — 시험 275: 화면 전체를 돌려 보는 틀).
#   python -I tools/test/make_roblox_api.py <dump.json>
#   목록을 받는 곳: https://clientsettingscdn.roblox.com/v2/client-version/WindowsStudio64 의 clientVersionUpload → https://setup.rbxcdn.com/<그것>-Full-API-Dump.json
import json, os, re, sys, glob

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.normpath(os.path.join(HERE, '..', '..', 'src'))
CLASSES = ['Frame', 'TextButton', 'TextLabel', 'TextBox', 'ImageLabel', 'ImageButton', 'ScrollingFrame', 'CanvasGroup', 'ViewportFrame', 'ScreenGui', 'UIScale', 'UIStroke', 'UIGradient', 'UICorner', 'UIPadding',
           'UIListLayout', 'UIGridLayout', 'UIAspectRatioConstraint', 'Sound', 'SoundGroup', 'Folder', 'Player', 'PlayerGui', 'Camera', 'InputObject', 'RemoteEvent', 'RemoteFunction', 'Workspace',
           'TextChannel', 'TextChatMessage', 'TextSource', 'TextChatMessageProperties', 'Tween', 'EditableImage',
           'UserInputService', 'RunService', 'Players', 'GuiService', 'ContentProvider', 'TextChatService', 'LocalizationService', 'TweenService', 'StarterGui', 'SoundService', 'AssetService', 'MarketplaceService', 'DataStoreGetOptions', 'DataStoreSetOptions', 'DataStoreOptions', 'DataStoreIncrementOptions',
           'ReplicatedStorage', 'HapticService', 'SocialService', 'PolicyService', 'ChatWindowConfiguration', 'ChatInputBarConfiguration', 'BubbleChatConfiguration', 'ChannelTabsConfiguration']

d = json.load(open(sys.argv[1], encoding='utf-8'))
by = {c['Name']: c for c in d['Classes']}
used = set()
for f in glob.glob(os.path.join(SRC, '**', '*.luau'), recursive=True):
    used |= set(re.findall(r'\bEnum\.([A-Za-z]+)', open(f, encoding='utf-8').read()))

def chain(name):
    out = []
    while name in by:
        out.append(name)
        name = by[name]['Superclass']
    return out

rows, enums = [], set(used)
for name in CLASSES:
    if name not in by:
        print('없는 종류', name); continue
    props, methods, events = {}, set(), set()
    for c in reversed(chain(name)):
        for m in by[c]['Members']:
            kind, tags = m['MemberType'], [t for t in m.get('Tags', []) if isinstance(t, str)]
            sec = m.get('Security')
            if kind == 'Property':
                rd = sec['Read'] if isinstance(sec, dict) else sec
                wr = sec['Write'] if isinstance(sec, dict) else sec
                if rd not in ('None', 'PluginSecurity') and m['Name'] != 'RobloxLocked':
                    continue
                t = m['ValueType']
                ty = ('enum:' + t['Name']) if t['Category'] == 'Enum' else ('inst:' + t['Name']) if t['Category'] == 'Class' else t['Name']
                if t['Category'] == 'Enum':
                    enums.add(t['Name'])
                if 'ReadOnly' in tags or wr != 'None':
                    ty = '!' + ty
                props[m['Name']] = (ty, m.get('Default'))
            elif kind == 'Function':
                if sec == 'None': methods.add(m['Name'])
            elif kind == 'Event':
                if sec == 'None': events.add(m['Name'])
    def val(ty, dv):
        t = ty.lstrip('!')
        if dv is None or not isinstance(dv, str) or dv.startswith('__api_dump'):
            return None
        if t == 'bool': return dv.lower()
        if t in ('int', 'int64', 'float', 'double') and re.match(r'^-?[\d.]+(e[+-]?\d+)?$', dv): return dv
        if t in ('string', 'ContentId', 'Content'): return json.dumps(dv) if dv.isascii() and '\n' not in dv else None
        if t.startswith('enum:'): return json.dumps(dv)
        return None
    p = []
    for k in sorted(props):
        ty, dv = props[k]
        v = val(ty, dv)
        p.append('["%s"] = { "%s"%s }' % (k, ty, ', ' + v if v is not None else ''))
    rows.append('\t\t%s = {\n\t\t\tis = { %s },\n\t\t\tcan = %s,\n\t\t\tp = { %s },\n\t\t\tm = { %s },\n\t\t\te = { %s },\n\t\t},' % (
        name, ', '.join('%s = true' % c for c in chain(name)), 'false' if 'NotCreatable' in by[name].get('Tags', []) else 'true',
        ', '.join(p), ', '.join('["%s"] = true' % x for x in sorted(methods)), ', '.join('["%s"] = true' % x for x in sorted(events))))
en = []
for e in d['Enums']:
    if e['Name'] in enums:
        en.append('\t\t%s = { %s },' % (e['Name'], ', '.join('["%s"] = %d' % (n, i['Value']) for i in e['Items'] for n in [i['Name']] + i.get('LegacyNames', []))))
miss = used - {e['Name'] for e in d['Enums']}
if miss: print('목록에 없는 Enum:', miss)
out = os.path.join(HERE, 'roblox_api.luau')
open(out, 'w', encoding='utf-8', newline='\n').write(
    '-- tools/test/make_roblox_api.py가 로블록스의 공식 API 목록에서 지은 것(고치지 않는다). p = 속성 { 꼴("!" = 읽기만), 처음 값 } · m = 부르는 것 · e = 사건 · is = 물려받은 종류\n'
    'ROBLOX_API = {\n\tclasses = {\n' + '\n'.join(rows) + '\n\t},\n\tenums = {\n' + '\n'.join(en) + '\n\t},\n}\n')
print(out, os.path.getsize(out))
