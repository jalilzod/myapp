"""Turns the text files in content/ into the app's JSON and the Supabase seed.

    pip install pypinyin jieba
    python tools/build_content.py

Adding words: add lines to content/words3.txt (same format) and run this again.
Adding a language: add its column to every line, plus an @code|Name line in ui.txt.
It stops with the file and line when a translation is missing.
"""
import glob, json, logging, os, re, sys
import jieba
from pypinyin import Style, load_phrases_dict, pinyin
jieba.setLogLevel(logging.ERROR)
for w in '雷军 后羿 嫦娥 屈原 王羲之 张骞 小米粥 广交会 过桥米线 月牙泉 比亚迪 杨利伟 董明珠 王传福 马化腾 任正非 张艺谋 章子怡 刘亦菲 二维码 支付宝 宇航员 航天员 南郭先生 叶公 赵括 小笼包 元宵节 国民党 灯谜 春城 石林 越国 苏东坡 杜甫 神仙姐姐 粽子 青花瓷 微信 淘宝 羊圈 牡丹花 兵马俑 龙门石窟 指南针 卧虎藏龙 红高粱 改革开放 世贸组织 经济特区 更羸 祖逖 刘琨 孙康 车胤 匡衡 江淹 曹刿 养由基 邹忌 陈尧咨 宗悫 嵇绍 常建 赵嘏 庾信 季布 子期 刘禅 热干面 鼓浪屿 摩天轮'.split(): jieba.add_word(w, 10**7)
for w in '天下 就算 大又圆 人不知 找水 没学 画画 船去 人死 本书 人民币 不高 中国人民 大多 过去 去学 个人 上卖 地说 牛马 日本军队 说明 上学习 鹏飞 火把 回天 是从 书写 头牛 穷孩子 穷学生 三层楼 两句诗 一百步 结了婚 往后走 往前走 往北走 受过伤 小石头 天津人 盖房子 一百次 小口 鸡叫 走错'.split(): jieba.del_word(w)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SRC, OUT = f'{ROOT}/content', f'{ROOT}/app/assets/content'
LANGS = [l[1:].split('|')[0] for l in open(f'{SRC}/ui.txt', encoding='utf8') if l[0] == '@']
PUNCT = '，。？！；：'
# Names and set phrases in the stories that must stay in one piece.
NAMES = set('成都 青出于蓝 射中 射下 什么样 身上 检票口 老骨头 大官 田里 岛上 上海交通大学 西安交通大学 山东大学 中山大学 北京语言大学 天文学 联合国 山东 服务员 地铁站 火车站 成绩单 工作人员 手机卡 袁隆平 毛泽东 长江 紫金山 唐人街 天眼 互联网 世博会 机器人 水稻 浦东 贵州 中国城 人们 有的 雷军 太空 人民 大海 大奖 大树 中亚 国外 看书 多大 上海 十字 本事 三国 三天 第一 大事 老大 看见 大夫 下雨 小笼包 长城 春节 中秋节 元宵节 端午节 京剧 故宫 小米 马云 马化腾 长安 南京 北斗 天宫 青花瓷 南郭先生 重庆 上海 北京 天安门 共产党 国民党 嫦娥四号 西湖 嫦娥 后羿 屈原 张骞 诸葛亮 孔子 老子 孙子 唐朝 宋朝 清朝 明朝 秦朝 汉朝 商朝 甲骨文 兵马俑 丝绸之路 太极拳 红楼梦'.split())
# Readings that depend on the word before, checked by eye.
STORY_PY = {k: v.split() for k, v in {
    '还': 'hái', '骨头': 'gǔ tou', '老骨头': 'lǎo gǔ tou', '胡同': 'hú tòng', '划着': 'huá zhe', '划': 'huá', ('不', '着'): 'zháo', ('苗', '长'): 'zhǎng', ('自己', '种'): 'zhòng', ('研究', '种'): 'zhòng',
    ('一起', '种'): 'zhòng', ('可以', '种'): 'zhòng', ('高兴', '地'): 'de', ('一个', '地'): 'de', ('个', '地'): 'de', ('跳下来', '得'): 'dé', ('国外', '得'): 'dé', ('时候', '得'): 'dé',
}.items()}
PROPER = {'义乌', '清明节', '元宵节', '长城', '故宫', '外滩', '广交会', '西湖', '龙井', '阳朔', '苏州', '昆明', '少林寺', '天津', '鼓浪屿', '武汉', '郑国人', '孟母', '夸父', '后羿', '班超', '微信', '中国', '北京', '汉语', '中文', '小明', '王', '塔吉克斯坦', '上海'}

# Readings the automatic tool gets wrong, or where a spoken form is taught.
fix = {l.split('|')[0]: l.strip().split('|')[1].split() for l in open(f'{SRC}/pinyin_fixes.txt', encoding='utf8') if '|' in l}
# Readings of HSK 7-9 words, as in the official list. For the word itself, not for the stories.
own = {l.split('|')[0]: l.strip().split('|')[1].split() for l in open(f'{SRC}/pinyin_words7.txt', encoding='utf8') if '|' in l}
load_phrases_dict({k: [[s] for s in v] for k, v in fix.items() if len(k) == len(v) and len(k) > 1})

def die(path, n, why): sys.exit(f'{os.path.basename(path)} line {n}: {why}')

def fields(path, n, line, head):
    p = line.split('|')
    if len(p) != head + len(LANGS) or not all(x.strip() for x in p):
        die(path, n, f'needs {head} fields + {len(LANGS)} translations: {line}')
    return p[:head], dict(zip(LANGS, p[head:]))

def syllables(text):
    out = []
    for run in re.findall('[\u4e00-\u9fff]+', text):
        out += [x[0] for x in pinyin(run, style=Style.TONE, neutral_tone_with_five=False)]
    return out

def erhua(text, py):
    """dian + er -> dianr, only where the er belongs to the word before."""
    if '儿' in text and not re.search('儿子|女儿', text) and py[-1] in ('ér', 'er', 'r'):
        return py[:-2] + [py[-2] + 'r']
    return py

def word_py(w): return fix.get(w) or erhua(w, syllables(w))

def sentence(zh, t, path, n):
    toks = []
    for k in zh.split():
        if k in PUNCT and toks: toks[-1] += k
        else: toks.append(k)
    while toks[-1][-1] in '？！。': toks[-1] = toks[-1][:-1]
    end = '？' if t['en'].endswith('?') else '！' if t['en'].endswith('!') else '。'
    toks[-1] += end
    clean = [k.strip(PUNCT) for k in toks]
    full = syllables(''.join(clean)); py, i = [], 0
    for j, k in enumerate(clean):
        cnt = len(k); part = full[i:i + cnt]; i += cnt
        part = fix.get(k) or own.get(k) or erhua(k, part)
        if k == '过' and py and clean[j - 1] != '不': part = ['guo']       # after a verb it is the light particle
        if k == '着' and py: part = ['zhe']
        if k in ('一', '不'): part = [{'一': 'yī', '不': 'bù'}[k]]  # dictionary tone, as in textbooks
        if k == '地' and clean[j + 1:j + 2] != ['上']: part = ['de']  # adverb + 地 + verb
        if k == '长' and clean[j + 1:j + 2] == ['得']: part = ['zhǎng']  # to grow, to look
        word = part[0] + ''.join(("'" if x[0] in 'aāáǎàeēéěèoōóǒò' else '') + x for x in part[1:])
        if len(k) == 4 and k not in PROPER and '儿' not in k: word = ' '.join(part)  # a chengyu is easier to read syllable by syllable
        py.append(word.capitalize() if not py or k in PROPER else word)
    return {'zh': toks, 'py': ' '.join(py), 't': t}

SMALL = set('很不一二两三四五六七八九十几每这那有人再最太更只也都就还要会想用来去看多大里上下了着过的得到们中')

def parts(k, known):
    """Cuts a longer word only when every piece is a word the app teaches."""
    if len(k) == 2 and k[0] not in SMALL and k[1] not in SMALL: return None
    if not k: return []
    for n in range(len(k) - 1 if k not in known else len(k), 0, -1):
        if k[:n] in known:
            if n == len(k): return [k]
            rest = [k[n:]] if k[n:] in known else parts(k[n:], known) if len(k) - n > 1 else None
            if rest: return [k[:n]] + rest
    return None

def story(zh, known):
    """Chinese text -> sentences -> [word, pinyin, sign after, sign before]."""
    out = []
    for line in re.findall('[^。！？]+[。！？]+[”]?', zh):
        toks = []
        for k in jieba.cut(line, HMM=False):
            if re.fullmatch('[\u4e00-\u9fff]+', k):
                # Prefer the words the app teaches: 英语老师 -> 英语 + 老师. Names stay whole.
                toks += [[w, '', '', ''] for w in ([k] if k in known or k in NAMES else parts(k, known) or [k])]
            elif k in '“《': toks.append(['', '', '', k])
            elif re.match('[\\w%.]', k): toks.append([k, '', '', ''])
            elif toks: toks[-1][2] += k
        fused = []
        for t in toks:  # an opening quote belongs to the word after it
            if fused and not fused[-1][0]: t[3] = fused.pop()[3] + t[3]
            fused.append(t)
        for t in fused:
            if t[0] == '〇': t[1] = 'líng'
        han = [t for t in fused if re.match('[\u4e00-\u9fff]', t[0])]
        full, i, prev = syllables(''.join(t[0] for t in han)), 0, None
        for t in han:
            n = len(t[0]); part = full[i:i + n]; i += n
            part = fix.get(t[0]) or (word_py(t[0]) if n > 1 and t[0] in known else word_py(t[0]) if t[0] in known and t[0] not in '只个地得种着' else erhua(t[0], part))
            if t[0] in ('一', '不'): part = [{'一': 'yī', '不': 'bù'}[t[0]]]
            t[1] = ' '.join(STORY_PY.get((prev, t[0])) or STORY_PY.get(t[0]) or part); prev = t[0]
        for a, b in zip(han, han[1:] + [['', '']]):
            if a[0] == '还' and b[0][:1] == '给': a[1] = 'huán'      # to give back
            if a[0] == '量' and b[0][:1] == '了': a[1] = 'liáng'     # to measure
            if a[0] == '倒' and b[0][:1] == '下': a[1] = 'dǎo'       # to fall
            if b[0] == '地' and a[0] in ('认真', '好好', '慢慢', '高高兴兴', '努力', '安静'): b[1] = 'de'
        out.append(fused)
    return out

def stories(china, known):
    """Joins stories.txt with the short texts: longer text, a fact and the Chinese version."""
    code = {l[0].upper(): l for l in LANGS}; by_id = {b['h'][1]: b for b in china}; cur = None
    for path in sorted(glob.glob(f'{SRC}/stories*.txt')):
        for n, line in enumerate(open(path, encoding='utf8'), 1):
            line = line.strip()
            if not line: continue
            if line[0] == '@' and '|' in line:
                h, t = fields(path, n, line[1:], 3)
                if h[1] in by_id: die(path, n, f'{h[1]} is there twice')
                cur = by_id[h[1]] = {'h': h, 't': t, 'b': {}, 's': []}
                last = max((i for i, b in enumerate(china) if b['h'][0] == h[0]), default=len(china) - 1)
                china.insert(last + 1, cur)
            elif line[0] == '@': cur = by_id.get(line[1:]) or die(path, n, f'no story {line[1:]}')
            elif line[:2] == 'X:': (zh,), t = fields(path, n, line[2:], 1); cur['x'] = sentence(zh, t, path, n)
            elif line[:2] == 'Z:': cur['z'] = story(line[2:].strip(), known)
            elif line[1] == ':' and line[0] in code:
                l = code[line[0]]; cur['b'][l] = '\n\n'.join(x.strip() for x in ([cur['b'][l]] if l in cur['b'] else []) + line[2:].split('//'))
            elif line[1] == ':' and line[0].upper() in code: cur.setdefault('f', {})[code[line[0].upper()]] = line[2:].strip()
            else: die(path, n, 'unknown line')
    for b in china:
        if not b.get('z') or set(b['b']) != set(LANGS) or 'f' in b and set(b['f']) != set(LANGS): sys.exit(f'stories: {b["h"]} is not complete')
        if len({x.count('\n\n') for x in b['b'].values()}) != 1: sys.exit(f'stories: {b["h"]} has different paragraphs per language')
    return china

def cities(china):
    """Adds see, eat, getting around, study and two phrases to every city."""
    by_id, cur = {b['h'][1]: b for b in china}, None
    for path in (f'{SRC}/cities.txt', f'{SRC}/guides.txt'):
        for n, line in enumerate(open(path, encoding='utf8'), 1):
            line = line.strip()
            if not line: continue
            if line[0] == '@': cur = (by_id.get(line[1:]) or die(path, n, f'no story {line[1:]}')).setdefault('g', {'s': []})
            elif line[0] == '>': (zh,), t = fields(path, n, line[1:], 1); cur['s'].append(sentence(zh, t, path, n))
            else: (k,), t = fields(path, n, line, 1); cur[k] = t
    for i, b in by_id.items():
        if b['h'][0] == 'city' and set(b.get('g', {})) != {'s', 'see', 'eat', 'go', 'study'}: sys.exit(f'cities.txt: {i} is not complete')
    return china

def words():
    units, ws = [], []
    for path in sorted(glob.glob(f'{SRC}/words*.txt')):
        for n, line in enumerate(open(path, encoding='utf8'), 1):
            line = line.strip()
            if not line: continue
            if line[0] == '#':
                (i, l, zh), t = fields(path, n, line[1:], 3)
                units.append({'id': i, 'l': int(l), 'zh': zh, 't': t, 's': []})
            elif line[0] == '>':
                (zh,), t = fields(path, n, line[1:], 1); units[-1]['s'].append(sentence(zh, t, path, n))
            else:
                (w,), t = fields(path, n, line, 1)
                if any(x['id'] == w for x in ws): die(path, n, f'{w} is there twice')
                ws.append({'id': w, 'py': own.get(w) or word_py(w), 'u': units[-1]['id'], 'l': units[-1]['l'], 't': t})
    # more sentences for topics that already exist
    path, by_id, cur = f'{SRC}/sentences.txt', {u['id']: u for u in units}, None
    for n, line in enumerate(open(path, encoding='utf8'), 1):
        line = line.strip()
        if not line: continue
        if line[0] == '#':
            cur = by_id.get(line[1:]) or die(path, n, f'no topic {line[1:]}')
        else:
            (zh,), t = fields(path, n, line[1:], 1); cur['s'].append(sentence(zh, t, path, n))
    return {'units': units, 'words': ws}

def blocks(name, head):
    path, out = f'{SRC}/{name}.txt', []
    code = {l[0].upper(): l for l in LANGS}
    for n, line in enumerate(open(path, encoding='utf8'), 1):
        line = line.strip()
        if not line: continue
        if line[0] == '@':
            h, t = fields(path, n, line[1:], head); out.append({'h': h, 't': t, 'b': {}, 's': []})
        elif line[0] == '>':
            (zh,), t = fields(path, n, line[1:], 1); out[-1]['s'].append(sentence(zh, t, path, n))
        elif line[0] == '!': out[-1]['x'] = line[1:].split('|')  # a typical mistake | the right way
        elif line[1] == ':' and line[0] in code: out[-1]['b'][code[line[0]]] = line[2:].strip()
        else: die(path, n, 'unknown line')
    for b in out:
        if set(b['b']) != set(LANGS): sys.exit(f'{name}.txt: {b["h"]} lacks a language')
    return out

def ui():
    langs, st = {}, {}
    path = f'{SRC}/ui.txt'
    for n, line in enumerate(open(path, encoding='utf8'), 1):
        line = line.strip()
        if not line: continue
        if line[0] == '@': k, v = line[1:].split('|'); langs[k] = v
        else: (k,), t = fields(path, n, line, 1); st[k] = t
    return {'languages': langs, 'strings': st}

def main():
    os.makedirs(OUT, exist_ok=True)
    taught = words()
    packs = {
        'words': taught,
        'grammar': [{'id': b['h'][0], 'l': int(b['h'][1]), 'p': b['h'][2], 't': b['t'], 'b': b['b'], 's': b['s'], **({'x': b['x']} if 'x' in b else {})} for b in blocks('grammar', 3)],
        'china': [{'sec': b['h'][0], 'id': b['h'][1], 'zh': b['h'][2], 'py': ' '.join(fix[b['h'][2] + '@china'] if b['h'][2] + '@china' in fix else word_py(b['h'][2]) if '，' not in b['h'][2] else syllables(b['h'][2])), 't': b['t'], 'b': b['b'], 'z': b['z'], **{k: b[k] for k in 'fxg' if k in b}} for b in cities(stories(blocks('china', 3), {w['id'] for w in taught['words'] if w['l'] < 7}))],
        'ui': ui(),
    }
    for k, v in packs.items():
        json.dump(v, open(f'{OUT}/{k}.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':'))
    # The database needs only the list of real words, to reject fake ones. The app
    # already contains version 1 of everything; push updates with a higher version.
    packs['word_ids'] = [w['id'] for w in packs['words']['words']]
    version = next((int(a) for a in sys.argv[1:] if a.isdigit()), 1)
    with open(f'{ROOT}/supabase/seed.sql', 'w', encoding='utf8') as f:
        f.write('-- Made by tools/build_content.py. Safe to run again.\n')
        for k, v in packs.items():
            f.write(f"insert into public.content_packs (name, version, data) values ('{k}', {version}, $json${json.dumps(v, ensure_ascii=False, separators=(',', ':'))}$json$::jsonb)\n  on conflict (name) do update set version = excluded.version, data = excluded.data, updated_at = now();\n")
    s = packs['words']
    print(len(s['words']), 'words,', len(s['units']), 'topics,', sum(len(u['s']) for u in s['units']), 'sentences,', len(packs['grammar']), 'grammar points,', len(packs['china']), 'China articles,', len(packs['ui']['strings']), 'interface texts, languages:', ', '.join(LANGS))
main()
