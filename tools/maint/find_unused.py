"""Liệt kê asset không được tham chiếu (đường dẫn res://, uid, hay mẫu load động %s/+). In: unused list."""
import os, re, sys, json
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
TXT = ('.gd', '.tscn', '.tres', '.gdshader', '.gdshaderinc', '.godot', '.cfg', '.js', '.html', '.json', '.md')
SKIP_DIRS = {'.git', '.godot', 'archive', 'addons'}
texts = []
for dp, dn, fn in os.walk('.'):
    dn[:] = [d for d in dn if d not in SKIP_DIRS and not (dp == '.' and d == 'docs' and False)]
    for f in fn:
        if f.endswith(TXT):
            try:
                texts.append(open(os.path.join(dp, f), encoding='utf-8', errors='ignore').read())
            except Exception:
                pass
blob = '\n'.join(texts)
# mẫu động
pats = []
for m in re.findall(r'"(res://[^"]*)"', blob):
    if '%' in m:
        pats.append(re.compile('^' + re.escape(m).replace('%s', '.*').replace('%d', r'\d+').replace(r'%03d', r'\d+') + '$'))
for m in re.findall(r'"(res://[^"]*)" *\+', blob):
    pats.append(re.compile('^' + re.escape(m) + '.*$'))
unused = []
for dp, dn, fn in os.walk('assets'):
    for f in fn:
        if f.endswith(('.import', '.uid')):
            continue
        p = os.path.join(dp, f).replace(os.sep, '/')
        res = 'res://' + p
        if res in blob:
            continue
        uid = None
        for side in (p + '.import', p + '.uid'):
            if os.path.exists(side):
                mm = re.search(r'uid://[a-z0-9]+', open(side, encoding='utf-8', errors='ignore').read())
                if mm: uid = mm.group(0)
        if uid and uid in blob:
            continue
        if any(r.match(res) for r in pats):
            continue
        # showcase dùng đường dẫn tương đối
        if p in blob:
            continue
        unused.append(p)
unused.sort()
json.dump(unused, open(sys.argv[1] if len(sys.argv) > 1 else 'unused.json', 'w'), indent=0)
from collections import Counter
c = Counter(os.path.dirname(u) for u in unused)
for d, n in sorted(c.items()):
    print(n, d)
print('TOTAL', len(unused))
