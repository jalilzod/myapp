"""Every text the app can say, with its pinyin. Writes voice/list.json for the recording step."""
import json, re, sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
C = root / 'app/assets/content'
words = json.loads((C / 'words.json').read_text('utf8'))
grammar = json.loads((C / 'grammar.json').read_text('utf8'))
china = json.loads((C / 'china.json').read_text('utf8'))
KEEP = re.compile(r'[^\u3400-\u9fffA-Za-z0-9]')


def key(s):
    return KEEP.sub('', s)


out = {}


def add(kind, text, py=''):
    k = ('s:' if kind == 'story' else '') + key(text)
    if key(text) and k not in out:
        out[k] = {'k': k, 'kind': kind, 'text': text, 'py': py if isinstance(py, str) else ' '.join(py)}


for w in words['words']:
    add('word', w['id'], w['py'])
for a in china:
    add('title', a['zh'], a['py'])
for a in china:
    for s in a.get('z') or []:
        for t in s:
            if t[1]:
                add('token', t[0], t[1])
# Characters alone, for the writing practice.
read = {}
for w in words['words']:
    ch = [c for c in w['id'] if '\u3400' <= c <= '\u9fff']
    if len(ch) == len(w['py']):
        for c, p in zip(ch, w['py']):
            read.setdefault(c, {}).setdefault(p, 0)
            read[c][p] += 1
for c, ps in read.items():
    add('char', c, max(ps, key=ps.get))
for u in words['units']:
    for s in u['s']:
        add('sentence', ''.join(s['zh']), s['py'])
for g in grammar:
    for s in g['s']:
        add('sentence', ''.join(s['zh']), s['py'])
    if g.get('x'):
        add('sentence', g['x'][1])
for a in china:
    if a.get('x'):
        add('sentence', ''.join(a['x']['zh']), a['x']['py'])
    for s in (a.get('g') or {}).get('s', []):
        add('sentence', ''.join(s['zh']), s['py'])
names = (root / 'app/lib/names.dart').read_text('utf8')
for z, p in re.findall(r"\('([\u4e00-\u9fff]+)', '([^']+)'\)", names):
    add('name', z, p.lower())
for z, p in re.findall(r'^([\u4e00-\u9fff]{2})\|([^|]+)\|', names, re.M):
    add('name', z, p)
learn = (root / 'app/lib/screens/learn.dart').read_text('utf8')
for t in re.findall(r"'([^']+)'", re.search(r'_greetings = \[(.*?)\]', learn, re.S)[1]):
    add('sentence', t)
for a in china:
    for s in a.get('z') or []:
        add('story', ''.join(t[3] + t[0] + t[2] for t in s), ' '.join(t[1] for t in s if t[1]))

if __name__ == '__main__':
    (root / 'voice').mkdir(exist_ok=True)
    (root / 'voice/list.json').write_text(json.dumps(list(out.values()), ensure_ascii=False, indent=0), 'utf8')
    from collections import Counter
    n, c = Counter(), Counter()
    for v in out.values():
        n[v['kind']] += 1
        c[v['kind']] += len(key(v['text']))
    print({k: (n[k], c[k]) for k in n}, sum(c.values()))
