"""Turns content/csca/*.txt into app/assets/content/csca.json: five practice papers in the
form of the CSCA (China Scholastic Competency Assessment). All questions are our own.

python3 tools/build_csca.py

#rule            a part; its rule is rule_<rule> in ui.txt
$ a|b|c          answers shared by the questions below       = B   the right one of them
%% text          a text shared by the questions below
? 中文 // English      the question (only Chinese in the two Chinese papers)
- right|wrong|wrong|wrong      the choices, the right one first (they are mixed here)
> text           a short way to the answer, shown after the exam
x^{2}  H_{2}O    raised and lowered signs
"""
import json, random, sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
#        file, minutes, questions, both languages
PAPERS = {101: ('math', 60, 48, True), 102: ('physics', 60, 48, True), 103: ('chemistry', 60, 48, True),
          104: ('humanities', 90, 80, False), 105: ('science', 90, 80, False)}


def read(level):
    name, minutes, count, both = PAPERS[level]
    rnd = random.Random(level)
    qs, banks, groups = [], [], []
    ex = {'l': level, 'n': 1, 'b': banks, 'g': groups, 's': [{'k': 'read', 'm': minutes, 'q': qs}]}
    part, bank, group, cur, order = 'csca_choice', None, None, None, []

    def show(text):
        zh, _, en = text.strip().partition(' // ')
        if text.count('{') != text.count('}'): die('open bracket')
        return {'x': zh.strip(), **({'e': (en or zh).strip()} if both else {})}

    def die(why): sys.exit(f'{name}.txt line {n}: {why}: {line}')

    def mixed(text):
        o = [x.strip() for x in text.split('|')]
        if len(set(o)) != len(o) or '' in o: die('two equal choices')
        order = list(range(len(o)))
        if set(o) == set('甲乙丙丁'): order.sort(key=lambda i: '甲乙丙丁'.index(o[i]))
        else: rnd.shuffle(order)
        return o, order

    for n, line in enumerate((ROOT / f'content/csca/{name}.txt').read_text('utf8').split('\n'), 1):
        line = line.strip()
        if not line: continue
        if line[0] == '#': part, bank, group = line[1:], None, None
        elif line[0] == '$':
            o, order = mixed(line[1:]); banks.append([show(o[i]) for i in order]); bank, group = len(banks) - 1, None
        elif line[:2] == '%%': groups.append({'t': show(line[2:])}); group, bank = len(groups) - 1, None
        elif line[0] == '?':
            cur = {'r': part, 'p': show(line[1:])}
            if part == 'csca_context':  # the number of the question is the number of the gap
                if cur.pop('p')['x'] != f'（{len(qs) + 1}）': die('wrong gap')
        elif line[0] == '-':
            o, mix = mixed(line[1:])
            if len(o) != 4: die('not four choices')
            cur.update(o=[show(o[i]) for i in mix], c=mix.index(0))
            if group is not None: cur['g'] = group
            qs.append(cur)
        elif line[0] == '=': cur.update(b=bank, c=order.index('ABCDE'.index(line[1:].strip()))); qs.append(cur)
        elif line[0] == '>': qs[-1]['h'] = show(line[1:])
        else: die('unknown line')
    if len(qs) != count: sys.exit(f'{name}: {len(qs)} questions, the exam has {count}')
    print(name, count, sorted(Counter(q['c'] for q in qs).items()))
    return ex


if __name__ == '__main__':
    out = [read(l) for l in PAPERS]
    (ROOT / 'app/assets/content/csca.json').write_text(json.dumps(out, ensure_ascii=False, separators=(',', ':')), 'utf8')
