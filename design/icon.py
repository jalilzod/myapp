"""App icon: python design/icon.py   Output: app/assets/icon, store/play_icon_512.png"""
import io, math, os
import cairosvg
from PIL import Image
H = os.path.dirname(os.path.abspath(__file__)); OUT = f'{H}/../app/assets/icon'; os.makedirs(OUT, exist_ok=True)
def c(x, y, r, f, x2=''): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" {x2}/>'
def e(x, y, a, b, f, x2=''): return f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}" fill="{f}" {x2}/>'
def p(d, f='none', st=None, w=0, x2=''): return f'<path d="{d}" fill="{f}"' + (f' stroke="{st}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"' if st else '') + f' {x2}/>'
def rad(i, stops, cx=.5, cy=.5, r=.5): return f'<radialGradient id="{i}" cx="{cx}" cy="{cy}" r="{r}">' + ''.join(f'<stop offset="{o}" stop-color="{f}" stop-opacity="{a}"/>' for o, f, a in stops) + '</radialGradient>'
def lin(i, stops, x2=0, y2=1): return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}">' + ''.join(f'<stop offset="{o}" stop-color="{f}" stop-opacity="{a}"/>' for o, f, a in stops) + '</linearGradient>'
DEFS = '<defs>' + rad('bg', [(0, '#5B8BFF', 1), (.55, '#2A4FE0', 1), (1, '#10207E', 1)], .5, .44, .72) + rad('halo', [(0, '#FFE9A8', .95), (.45, '#FFC24B', .5), (1, '#FFC24B', 0)]) \
    + lin('gold', [(0, '#FFE27A', 1), (.55, '#FFB72E', 1), (1, '#F0861A', 1)]) + lin('gold2', [(0, '#FFC043', 1), (1, '#DB6410', 1)]) \
    + rad('red', [(0, '#FF7A58', 1), (.5, '#F2452F', 1), (1, '#C2201C', 1)], .42, .3, .8) + lin('ear', [(0, '#E8392A', 1), (1, '#A81818', 1)]) \
    + rad('cream', [(0, '#FFFFFF', 1), (.6, '#FFF3DC', 1), (1, '#F3D3A6', 1)], .45, .3, .75) + rad('eye', [(0, '#3B4FB8', 1), (.55, '#18225A', 1), (1, '#0A0F33', 1)], .5, .75, .7) \
    + lin('teal', [(0, '#5FF0CB', 1), (1, '#0F9C86', 1)]) + rad('mirror', [(0, '#FFFFFF', 1), (.5, '#FFE9A0', 1), (1, '#F2A21F', 1)], .35, .3, .8) \
    + rad('shade', [(.6, '#5A0B14', 0), (1, '#5A0B14', .55)]) + lin('cl', [(0, '#FFFFFF', 1), (1, '#BFD2FF', 1)]) + lin('cl2', [(0, '#A9C1FF', 1), (1, '#5F84F2', 1)]) + '</defs>'

def tuft(a, r0, r1, w, f, bend=.16):
    """One curled flame of the mane, from r0 to r1 at angle a."""
    q = lambda r, t: (round(r * math.sin(t), 1), round(-r * math.cos(t), 1))
    l, m, t, b = q(r0, a - w), q((r0 + r1) / 2, a - w * 1.05), q(r1, a + bend), q(r0, a + w)
    n = q((r0 + r1) / 2, a + w * .95)
    return p(f'M{l[0]} {l[1]} Q{m[0]} {m[1]} {t[0]} {t[1]} Q{n[0]} {n[1]} {b[0]} {b[1]}Z', f)
def lion():
    """Head of Xiao Shi around (0,0), about 640 wide."""
    s = ''.join(tuft(i * math.tau / 18 + .17, 190, 326, .25, 'url(#gold2)') for i in range(18)) + ''.join(tuft(i * math.tau / 18, 180, 300, .25, 'url(#gold)') for i in range(18)) + c(0, 6, 226, 'url(#gold)')
    for m in (1, -1):
        s += f'<g transform="scale({m} 1)">' + p('M118 -158 C150 -262 262 -262 262 -150 C258 -92 206 -76 164 -92Z', 'url(#ear)') + p('M152 -146 C172 -212 232 -212 232 -148 C226 -112 188 -106 172 -114Z', 'url(#cream)') + '</g>'
    s += e(0, 14, 206, 190, 'url(#red)') + e(0, 14, 206, 190, 'url(#shade)')
    s += p('M-190 -34 C-176 -132 -92 -172 0 -172 C92 -172 176 -132 190 -34 C140 -96 72 -112 0 -112 C-72 -112 -140 -96 -190 -34Z', '#FF9A6E', x2='opacity=".85"')
    s += p('M-150 -92 C-116 -142 -64 -158 -20 -160', 'none', '#fff', 12, 'opacity=".55"')
    s += p('M-34 -146 C-32 -206 -14 -236 0 -268 C14 -236 32 -206 34 -146 Q0 -128 -34 -146Z', 'url(#teal)') + p('M-14 -168 C-12 -204 -6 -222 0 -238', 'none', '#fff', 7, 'opacity=".6"') + c(0, -278, 35, 'url(#cream)') + c(-11, -290, 10, '#fff')
    s += c(0, -104, 35, '#C96A10') + c(0, -107, 31, 'url(#mirror)')
    s += e(0, 100, 138, 92, 'url(#cream)')
    s += e(-150, 84, 32, 21, '#FF8F7A', 'opacity=".9"') + e(150, 84, 32, 21, '#FF8F7A', 'opacity=".9"')
    for x in (-88, 88):
        s += e(x, 2, 62, 68, '#8E1712', 'opacity=".35"') + e(x, -2, 58, 64, '#fff') + c(x * .96, 6, 45, 'url(#eye)') + c(x * .96 + 17, -14, 16, '#fff') + c(x * .96 - 16, 25, 8, '#fff', 'opacity=".9"') + p(f'M{x*.96-28} 28 Q{x*.96} 48 {x*.96+28} 28', 'none', '#7F9BFF', 6, 'opacity=".6"')
    s += p('M-150 -76 Q-96 -124 -46 -86', 'none', '#FFF6E2', 27) + p('M150 -76 Q96 -124 46 -86', 'none', '#FFF6E2', 27)
    s += p('M-80 118 Q0 138 80 118 Q74 206 0 208 Q-74 206 -80 118Z', '#7E1414') + p('M-46 178 Q0 142 46 178 Q26 206 0 206 Q-26 206 -46 178Z', '#FF7E72') + p('M-58 122 L-42 152 L-24 128Z M58 122 L42 152 L24 128Z', '#fff')
    s += p('M-42 60 Q0 32 42 60 Q34 100 0 104 Q-34 100 -42 60Z', '#141B47') + e(-15, 61, 13, 7, '#8FA0E8')
    s += p('M0 104 V120', 'none', '#141B47', 9)
    return s
def cloud(x, y, k, f, line='#8FABF7'):
    return f'<g transform="translate({x} {y}) scale({k})">' + p('M-40 150 H440 C500 150 500 74 440 74 C430 6 330 -6 302 40 C270 -44 128 -40 116 58 C50 36 -6 70 -40 150Z', f) + p('M168 70 C172 20 236 20 236 60 C236 92 190 92 196 64 M352 88 C356 50 404 54 402 84 C400 106 370 104 374 86 M62 118 C66 88 102 92 100 114', 'none', line, 12, 'opacity=".75"') + '</g>'
def rays(n=20, r=900): return ''.join(p('M0 0 L{:.0f} {:.0f} L{:.0f} {:.0f}Z'.format(r * math.sin(a), -r * math.cos(a), r * math.sin(a + math.pi / n), -r * math.cos(a + math.pi / n)), '#fff', x2='opacity=".075"') for a in [i * math.tau / n for i in range(n)])
def back(cy=512, halo=1): return '<rect width="1024" height="1024" fill="url(#bg)"/>' + f'<g transform="translate(512 {cy})">' + rays() + c(0, 0, 470 * halo, 'url(#halo)') + '</g>'
def svg(inner): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">{DEFS}{inner}</svg>'
def png(inner, size=1024): return Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg(inner).encode(), output_width=size, output_height=size)))
def at(x, y, k, s): return f'<g transform="translate({x} {y}) scale({k})">{s}</g>'
clouds = cloud(-90, 860, .95, 'url(#cl2)', '#C9D8FF') + cloud(560, 846, 1.05, 'url(#cl2)', '#C9D8FF') + cloud(-140, 922, 1.1, 'url(#cl)') + cloud(330, 936, 1.05, 'url(#cl)') + cloud(770, 916, 1.0, 'url(#cl)')
FULL = back(500) + at(512, 496, 1.38, lion()) + clouds
if __name__ == '__main__':
    full = png(FULL); full.convert('RGB').resize((512, 512), Image.LANCZOS).save(f'{H}/../app/assets/art/icon.png')
    word = '<text x="{}" y="{}" font-family="{}" font-weight="{}" font-size="{}" fill="{}">{}</text>'
    art = '<rect width="1024" height="1024" fill="url(#bg)"/><g transform="translate(735 262)">' + rays() + c(0, 0, 330, 'url(#halo)') + '</g>' + cloud(-120, 400, .8, 'url(#cl2)', '#C9D8FF') + cloud(620, 392, .9, 'url(#cl2)', '#C9D8FF') + at(735, 262, .66, lion()) + cloud(-60, 440, .75, 'url(#cl)') + cloud(330, 452, .8, 'url(#cl)') + cloud(740, 436, .85, 'url(#cl)') \
        + word.format(74, 246, 'Onest', 900, 124, '#fff', 'Hanora') + word.format(80, 318, 'LXGW WenKai Medium', 500, 58, '#FFD978', '学汉语')
    Image.open(io.BytesIO(cairosvg.svg2png(bytestring=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 500">{DEFS}{art}</svg>'.encode(), output_width=1024, output_height=500))).convert('RGB').save(f'{H}/../store/play_feature_1024x500.png')
    full.convert('RGB').save(f'{OUT}/icon.png'); full.convert('RGBA').resize((512, 512), Image.LANCZOS).save(f'{H}/../store/play_icon_512.png')
    front = png(at(512, 530, 1.0, lion())); front.save(f'{OUT}/front.png')      # Android layer: the phone cuts its own shape
    png(back(530, .9)).convert('RGB').save(f'{OUT}/back.png')
    png(at(512, 530, 1.25, lion())).save(f'{OUT}/dark.png')                       # iOS dark: Apple adds the background
    g = png(at(512, 530, 1.25, lion())).convert('LA').convert('RGBA'); b = Image.new('RGBA', g.size, 'black'); b.alpha_composite(g); b.convert('L').convert('RGB').save(f'{OUT}/tinted.png')
    # One-colour icon: the face is cut out of the mane
    from PIL import ImageDraw
    a = front.split()[3]; d = ImageDraw.Draw(a); q = lambda x, y: (512 + x, 530 + y)
    for x in (-88, 88): d.ellipse([*q(x - 50, -56), *q(x + 50, 54)], fill=0); d.ellipse([*q(x - 22, -16), *q(x + 22, 28)], fill=255)
    d.pieslice([*q(-84, 40), *q(84, 208)], 0, 180, fill=0); d.ellipse([*q(-36, 54), *q(36, 104)], fill=0); d.arc([*q(-212, -182), *q(212, 212)], 0, 360, fill=0, width=13)
    m = Image.new('RGBA', a.size, 'white'); m.putalpha(a); m.save(f'{OUT}/mono.png')
