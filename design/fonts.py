"""Cuts the open fonts down to the characters Hanora uses. Run after adding new words.
Needs fonttools and the three source fonts next to this file (links in README)."""
import glob, os, sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
H = os.path.dirname(os.path.abspath(__file__)); SRC = sys.argv[1] if len(sys.argv) > 1 else H; OUT = f'{H}/../app/assets/fonts'
text = ''.join(open(f, encoding='utf8').read() for f in glob.glob(f'{H}/../content/**/*.txt', recursive=True) + glob.glob(f'{H}/../app/lib/**/*.dart', recursive=True))
han = {c for c in text if '\u4e00' <= c <= '\u9fff' or c == '〇'} | set('，。？！；：、“”《》＿（）　★—…·ΔΦΩαβγθλμνπρσω′⇌∈√∝∞∣∩∪⊥')
def cut(font, chars, out):
    o = subset.Options(); o.layout_features = ['*']; o.name_IDs = ['*']; s = subset.Subsetter(o); s.populate(unicodes=[ord(c) for c in chars]); s.subset(font); font.save(out); print(os.path.basename(out), os.path.getsize(out) // 1024, 'KB')
latin = {chr(i) for r in ((32, 0x250), (0x2B0, 0x300), (0x300, 0x370), (0x400, 0x530), (0x1E00, 0x1F00), (0x2000, 0x2070), (0x20A0, 0x20C0), (0x2100, 0x2300)) for i in range(*r)}
for w in (500, 700, 900):
    f = instancer.instantiateVariableFont(TTFont(f'{SRC}/t_onest.ttf'), {'wght': w}); cut(f, latin, f'{OUT}/Onest-{w}.ttf')
k = TTFont(f'{SRC}/wenkai.ttf')
for r in k['name'].names:  # the licence asks for a different name on a changed font
    if r.nameID in (1, 3, 4, 6, 16, 17, 18, 21): r.string = 'HanoraKai' if r.nameID == 6 else 'Hanora Kai'
cut(k, han, f'{OUT}/WenKai.ttf'); cut(TTFont(f'{SRC}/mashan.ttf'), han, f'{OUT}/MaShan.ttf')
