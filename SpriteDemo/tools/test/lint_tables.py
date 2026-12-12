# 코드를 낱말(토큰)로 잘라 읽는 검사 둘(2026-12-12 S734 — 둘 다 실제 게임에서 난 버그의 꼴이다. run.py가 부른다).
#  ① 한 표에 같은 이름표가 두 번: 뒤의 것이 앞의 것을 조용히 덮는다(컴파일은 된다)
#  ② 「local a, b = if … then 여러 값 else …」: if 식은 값을 하나만 준다 → b가 늘 nil이다(2026-11-06부터 구매 보관함 「받기」가 이 꼴로 오류를 냈다)
import re

TOKEN = re.compile(r'''
    (?P<long>(?:--)?\[(?P<eq>=*)\[.*?\](?P=eq)\])
  | (?P<comment>--[^\n]*)
  | (?P<str>"(?:\\.|[^"\\\n])*"|'(?:\\.|[^'\\\n])*'|`(?:\\.|[^`\\])*`)
  | (?P<num>0[xX][0-9a-fA-F_]+|0[bB][01_]+|\d[\d_]*(?:\.(?!\.)[\d_]*)?(?:[eE][+-]?\d+)?|\.\d[\d_]*(?:[eE][+-]?\d+)?)
  | (?P<name>[A-Za-z_]\w*)
  | (?P<op>\.\.\.|\.\.=|\.\.|//=|[+\-*/%^]=|==|~=|<=|>=|->|::|//|[^\s\w])
''', re.X | re.S)

KEYWORDS = set('and break do else elseif end false for function if in local nil not or repeat return then true until while'.split())
# if 앞에 이것이 있으면 식이다(값 자리). then · else 뒤는 감싼 if를 따른다
VALUE_BEFORE = set('= ( , { [ return and or not .. + - * / // % ^ < > <= >= == ~= += -= *= /= //= %= ^= ..= # ;'.split()) - {';'}

def tokens(text):
    out, line, at = [], 1, 0
    for m in TOKEN.finditer(text):
        line += text.count('\n', at, m.start()); at = m.start()
        if m.lastgroup == 'comment' or (m.group('long') and m.group('long').startswith('--')):
            continue
        kind = 'str' if m.group('long') else m.lastgroup
        if m.group('long'): kind = 'str'
        out.append((kind, m.group(0), line))
    return out

def scan(text):
    """[(줄, 글), …]"""
    toks = tokens(text)
    bad = []
    stack = []          # ['table', {이름표: 줄}, 새 칸인가] · ['(',] · ['func'] · ['do'] · ['repeat'] · ['if문'] · ['if식']
    after_else = []     # else 다음 낱말을 읽고 나면 닫을 if식
    loops = 0
    for i, (kind, v, line) in enumerate(toks):
        prev = toks[i - 1][1] if i else ''
        nxt = toks[i + 1][1] if i + 1 < len(toks) else ''
        top = stack[-1] if stack else None
        # ① 표의 새 칸
        if top and top[0] == 'table' and top[2]:
            top[2] = False
            key = None
            if kind == 'name' and v not in KEYWORDS and nxt == '=':
                key = v
            elif v == '[' and i + 3 < len(toks) and toks[i + 2][1] == ']' and toks[i + 3][1] == '=' and toks[i + 1][0] in ('str', 'num'):
                key = toks[i + 1][1]
                key = key[1:-1] if toks[i + 1][0] == 'str' else '#' + key
            if key is not None:
                if key in top[1]:
                    bad.append((line, f'한 표에 같은 이름표가 두 번 — {key} (앞은 {top[1][key]}째 줄): 뒤의 것이 앞의 것을 덮는다'))
                top[1][key] = line
        close = after_else.pop() if after_else else False  # 이 낱말이 if식의 else 바로 다음이다
        if kind == 'op':
            if v == '{': stack.append(['table', {}, True])
            elif v in '([' and len(v) == 1: stack.append([v])
            elif v == '}' or v == ')' or v == ']':
                while stack and stack[-1][0] not in ('table', '(', '['):
                    stack.pop()
                if stack: stack.pop()
            elif v in (',', ';') and top and top[0] == 'table':
                top[2] = True
        elif kind == 'name' and v in KEYWORDS:
            if v == 'function': stack.append(['func'])
            elif v == 'do': stack.append(['do'])
            elif v == 'repeat': stack.append(['repeat'])
            elif v == 'until':
                while stack and stack[-1][0] != 'repeat': stack.pop()
                if stack: stack.pop()
            elif v == 'if':
                if prev in ('then', 'else') and not close:
                    outer = next((s[0] for s in reversed(stack) if s[0] in ('if문', 'if식', 'func', 'do', 'repeat')), 'if문')
                    expr = outer == 'if식'
                else:
                    expr = close or prev in VALUE_BEFORE
                if close:  # else 다음의 if식: 바깥 if식은 여기서 끝난 것으로 본다
                    k = max(j for j, s in enumerate(stack) if s[0] == 'if식'); del stack[k]
                    close = False
                stack.append(['if식' if expr else 'if문'])
                # ② 값이 여럿인 자리에 if식 하나
                if prev == '=':
                    j, names = i - 2, 0
                    while j >= 0 and toks[j][0] == 'name' and toks[j][1] not in KEYWORDS:
                        names += 1
                        if j >= 1 and toks[j - 1][1] == ',': j -= 2
                        else: break
                    if names >= 2 and not (stack[:-1] and stack[-2][0] == 'table'):
                        depth, commas, k = 0, 0, i
                        while k + 1 < len(toks):
                            k += 1
                            t, tv, tl = toks[k]
                            if depth == 0 and tl > toks[k - 1][2] and tv not in ('then', 'else', 'elseif', 'and', 'or', ')', '}', ']', ':', '.', '..', '+', '-', '*', '/') and toks[k - 1][1] not in ('then', 'else', ',', 'and', 'or', '=', '(', '{', '..', '+', '-', '*', '/'):
                                break
                            if tv in ('(', '{', '[') or tv == 'function': depth += 1
                            elif tv in (')', '}', ']') or (tv == 'end' and depth > 0): depth -= 1
                            elif tv == ',' and depth == 0: commas += 1
                            if depth < 0: break
                        if commas + 1 < names:
                            bad.append((line, f'이름은 {names}개인데 if 식은 값을 하나만 준다 — 나머지는 늘 nil이다'))
            elif v == 'else':
                if stack and stack[-1][0] == 'if식':
                    after_else.append(True)
                    continue
            elif v == 'end':
                while stack and stack[-1][0] not in ('func', 'do', 'if문'): stack.pop()
                if stack: stack.pop()
        if close:  # if식의 else 값이 시작됐다 → 그 if식은 닫는다(값이 괄호 · 표 · 함수면 그 아래에 있는 것을 지운다)
            for j in range(len(stack) - 1, -1, -1):
                if stack[j][0] == 'if식':
                    del stack[j]; break
    return bad
