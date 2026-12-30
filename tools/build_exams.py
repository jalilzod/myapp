"""Turns content/exams/hsk1.txt (test 1), hsk1_2.txt (test 2) … into app/assets/content/exams.json.

python3 tools/build_exams.py          (after tools/build_content.py)

!listen 12          a section and its minutes: listen, read or write
#pic3               a part; its rule is rule_pic3 in ui.txt
$ a|b|c             answers shared by the questions below, A, B, C …  ($$ = long texts)
%% text             a text shared by the questions below
~~ A text           something heard, shared by the questions below. A = woman, B = man
~A text  ~Q text    heard in one question; Q = the question after it
? text  ★ text      what the question shows
- right|wrong|…     the choices, the right one first (they are mixed here); @x = picture
= C                 the right one of the shared answers (they are mixed too)
: 走                a character to write     > text   an example for a free text
"""
import json, random, re, sys
from pathlib import Path
sys.argv = sys.argv[:1]
sys.path.insert(0, str(Path(__file__).parent))
import importlib.util
spec = importlib.util.spec_from_file_location('bc', Path(__file__).parent / 'build_content.py')
src = (Path(__file__).parent / 'build_content.py').read_text('utf8').rsplit('\nmain()', 1)[0]
bc = {'__file__': str(Path(__file__).parent / 'build_content.py'), '__name__': 'bc'}
exec(compile(src, 'build_content.py', 'exec'), bc)

ROOT = Path(__file__).resolve().parent.parent
WORDS = {w['id']: w for w in json.loads((ROOT / 'app/assets/content/words.json').read_text('utf8'))['words'] if w['l'] < 7}
KNOWN = set(WORDS)
bc['NAMES'].update({'李月', '王明'})
import jieba
jieba.add_word('李月', 10**7)
CAPITAL = {'李月': 'Lǐ Yuè', '王明': 'Wáng Míng', '北京': 'Běi jīng', '中国': 'Zhōng guó', '汉语': 'Hàn yǔ', '上边': 'shàng bian'}


def pieces(text):
    """[word, pinyin, sign after, sign before] for the pages that show pinyin."""
    out = []
    for part in re.split(r'(（[^）]*）)', text):
        if not part: continue
        if part[0] == '（': out.append([part, '', '', '']); continue
        lead = re.match('^[，。！？、；]+', part)
        if lead:
            out[-1][2] += lead[0]; part = part[lead.end():]
        for line in re.findall('[^。！？]+[。！？]*', part):
            whole = line if line[-1] in '。！？' else line + '。'
            got = [t for s in bc['story'](whole, KNOWN) for t in s]
            if whole != line and got: got[-1][2] = got[-1][2][:-1]
            out += got
    for t in out: t[1] = CAPITAL.get(t[0], t[1])
    return out


def file(level, paper):
    return ROOT / f'content/exams/hsk{level}{"" if paper == 1 else f"_{paper}"}.txt'


def lines(text):
    """One recording for every sentence. The app plays them one after another."""
    return re.findall('[^。！？]+[。！？]*[”]?', text)


def read(level, paper=1):
    path = file(level, paper)
    rnd = random.Random(level * 7 + 100 * (paper - 1))
    ex = {'l': level, 'n': paper, 'b': [], 'g': [], 's': []}
    part, bank, group, cur, last = '', None, None, None, ''
    order = []
    def die(why): sys.exit(f'{path.name} line {n}: {why}: {line}')
    def q():
        nonlocal cur
        if cur is None: cur = {'r': part}
        return cur
    def show(text): return {'x': text, **({'y': pieces(text)} if level <= 2 and '@' not in text else {})}
    def close():
        nonlocal cur
        if bank is not None and 'c' in cur and 'o' not in cur: cur['b'] = bank
        if group is not None: cur['g'] = group
        ex['s'][-1]['q'].append(cur); cur = None
    for n, line in enumerate(path.read_text('utf8').split('\n'), 1):
        line = line.strip().replace('\\n', '\n')
        if not line: last = ''; continue
        if line[0] == '!':
            k, m = line[1:].split(); ex['s'].append({'k': k, 'm': int(m), 'q': []}); bank = group = None
        elif line[0] == '#': part = line[1:]; bank = group = None
        elif line[0] == '$':
            o = [x.strip() for x in line.lstrip('$').strip().split('|')]; order = list(range(len(o)))
            rnd.shuffle(order)  # so the answers don't follow the order in the file
            ex['b'].append([show(o[i]) for i in order]); bank = len(ex['b']) - 1; group = None
        elif line[:2] == '%%': ex['g'].append({'t': show(line[2:].strip())}); group = len(ex['g']) - 1
        elif line[:2] == '~~':
            if last != '~~': ex['g'].append({'a': []}); group = len(ex['g']) - 1
            ex['g'][group]['a'].append([line[3], lines(line[5:].strip())])
        elif line[0] == '~': q().setdefault('a', []).append([line[1], lines(line[3:].strip())])
        elif line[0] == '?':
            text, _, pics = line[1:].strip().partition(' @')
            q()['p'] = show(text)
            if pics: cur['i'] = [x.strip().lstrip('@') for x in ('@' + pics).split('|')]
        elif line[0] == '★':
            q()['p2'] = show(line[1:].strip()); cur['p2']['x'] = '★ ' + cur['p2']['x']
            if 'y' in cur['p2']: cur['p2']['y'].insert(0, ['★', '', '', ''])
        elif line[0] == '-':
            o = [x.strip() for x in line[1:].split('|')]
            if len(set(o)) != len(o): die('two equal choices')
            right = o[0]; rnd.shuffle(o); q()['o'] = [show(x) for x in o]; cur['c'] = o.index(right); close()
        elif line[0] == '=': q()['c'] = order.index('ABCDEFGH'.index(line[1:].strip())); close()
        elif line[0] == ':': q()['w'] = line[1:].strip(); close()
        elif line[0] == '>': q()['m'] = line[1:].strip(); close()
        else: die('unknown line')
        # An essay part carries the number of characters: "#write_essay 80"
        if line[0] == '#' and ' ' in line: part, lim = line[1:].split(); ex.setdefault('_', {})[part] = int(lim)
        last = line[:2]
    for s in ex['s']:
        for x in s['q']:
            if x['r'] in ex.get('_', {}): x['n'] = ex['_'][x['r']]
    ex.pop('_', None)
    return ex


def texts(ex):
    for b in ex['b']:
        for x in b: yield x['x']
    for g in ex['g']:
        if 't' in g: yield g['t']['x']
        for a in g.get('a', []): yield ''.join(a[1])
    for s in ex['s']:
        for x in s['q']:
            for a in x.get('a', []): yield ''.join(a[1])
            for k in ('p', 'p2'):
                if k in x: yield x[k]['x']
            for o in x.get('o', []): yield o['x']
            if 'm' in x: yield x['m']


def report(ex):
    """Words that are above the level of the exam."""
    import jieba
    from collections import Counter
    c = Counter()
    for t in texts(ex):
        if t[0] == '@': continue
        for w in jieba.cut(re.sub('[^\u4e00-\u9fff]+', ' ', t), HMM=False):
            if not w.strip(): continue
            for k in ([w] if w in KNOWN else bc['parts'](w, KNOWN) or [w]):
                if k not in KNOWN: c[k + '?'] += 1
                elif WORDS[k]['l'] > ex['l']: c[f'{k}{WORDS[k]["l"]}'] += 1
    return ' '.join(f'{k}×{v}' if v > 1 else k for k, v in c.most_common())


if __name__ == '__main__':
    exams = [read(l, p) for l in range(1, 7) for p in range(1, 10) if file(l, p).exists()]
    want = {1: (20, 20), 2: (25, 25, 10), 3: (30, 30, 10), 4: (32, 32, 6), 5: (35, 35, 2), 6: (40, 40, 2)}
    for e in exams:
        got = tuple(len(s['q']) for s in e['s'])
        if got != want[e['l']]: sys.exit(f'HSK {e["l"]}: {got} questions, the exam has {want[e["l"]]}')
        from collections import Counter
        print(e['l'], e['n'], got, dict(sorted(Counter(x['c'] for s in e['s'] for x in s['q'] if 'o' in x).items())), report(e))
    (ROOT / 'app/assets/content/exams.json').write_text(json.dumps(exams, ensure_ascii=False, separators=(',', ':')), 'utf8')
