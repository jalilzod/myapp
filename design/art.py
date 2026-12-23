"""Draws all Hanora artwork: python design/art.py  (needs cairosvg). Output: app/assets/art"""
import math, os, random, cairosvg
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'app', 'assets', 'art')
os.makedirs(OUT, exist_ok=True)
RED, RED2, GOLD, GOLD2, CREAM, NIGHT, BLUE, TEAL = '#F0503A', '#D23A2A', '#FFC24B', '#F09A1F', '#FFF4DF', '#182250', '#2747C7', '#1FA58C'

def save(name, svg, w, h, vb=None, scale=1):
    s = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{vb or f"0 0 {w} {h}"}">{svg}</svg>'
    cairosvg.svg2png(bytestring=s.encode(), write_to=f'{OUT}/{name}.png', output_width=int(w * scale), output_height=int(h * scale))

def c(x, y, r, f, extra=''): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" {extra}/>'
def e(x, y, rx, ry, f, extra=''): return f'<ellipse cx="{x}" cy="{y}" rx="{rx}" ry="{ry}" fill="{f}" {extra}/>'
def p(d, f='none', st=None, w=0, extra=''):
    return f'<path d="{d}" fill="{f}"' + (f' stroke="{st}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"' if st else '') + f' {extra}/>'

def fluff(cx, cy, rx, ry, n, r, col, start=0):
    return ''.join(c(round(cx + rx * math.cos(start + 2 * math.pi * i / n), 1), round(cy + ry * math.sin(start + 2 * math.pi * i / n), 1), r, col) for i in range(n))

def head(mood):
    s = fluff(200, 170, 118, 106, 15, 31, GOLD2, .1) + fluff(200, 168, 110, 98, 15, 30, GOLD)
    # ears with white fluff
    for m in (1, -1):
        g = f'<g transform="translate({200} 0) scale({m} 1)">'
        g += p('M78 84 C104 40 150 44 146 92 C142 118 112 122 92 114Z', RED2) + p('M96 88 C110 66 132 66 130 92 C126 108 110 108 102 104Z', CREAM) + '</g>'
        s += g
    s += e(200, 172, 104, 94, RED)
    s += p('M104 150 C112 96 160 78 200 78 C240 78 288 96 296 150 C270 118 232 110 200 110 C168 110 130 118 104 150Z', '#FF6B4F')
    # horn with pom-pom, forehead mirror
    s += p('M184 88 C186 62 194 52 200 40 C206 52 214 62 216 88Z', TEAL) + c(200, 36, 17, CREAM) + c(195, 31, 6, '#fff')
    s += c(200, 112, 15, GOLD2) + c(200, 111, 11, '#FFE6A8') + c(196, 107, 3.5, '#fff')
    # muzzle
    s += e(200, 214, 66, 44, CREAM)
    s += e(133, 206, 15, 10, '#FF9C86') + e(267, 206, 15, 10, '#FF9C86')
    # eyes
    def brow(d): return p(d, 'none', CREAM, 13)
    if mood == 'joy':
        s += p('M136 172 Q157 144 178 172', 'none', NIGHT, 10) + p('M222 172 Q243 144 264 172', 'none', NIGHT, 10)
        s += brow('M132 132 Q152 116 174 126') + brow('M226 126 Q248 116 268 132')
    elif mood == 'sleep':
        s += p('M136 164 Q157 184 178 164', 'none', NIGHT, 9) + p('M222 164 Q243 184 264 164', 'none', NIGHT, 9)
        s += brow('M134 138 Q152 130 174 136') + brow('M226 136 Q248 130 266 138')
    else:
        look = {'hi': 0, 'oops': 0, 'read': 0}[mood]; dy = {'hi': 0, 'oops': -3, 'read': 9}[mood]
        for x in (157, 243):
            s += e(x, 164, 27, 29, '#fff') + c(x + look, 166 + dy, 17, NIGHT) + c(x + look + 6, 159 + dy, 6, '#fff') + c(x + look - 6, 173 + dy, 3, '#fff')
        if mood == 'oops': s += brow('M128 134 Q150 116 176 114') + brow('M224 114 Q250 116 272 134')
        elif mood == 'read': s += brow('M130 126 Q152 124 176 132') + brow('M224 132 Q248 124 270 126')
        else: s += brow('M130 126 Q152 106 176 118') + brow('M224 118 Q248 106 270 126')
    # nose and mouth
    s += p('M182 192 Q200 180 218 192 Q214 208 200 210 Q186 208 182 192Z', NIGHT) + e(193, 193, 5, 3, '#6F79A8')
    if mood == 'joy': s += p('M168 218 Q200 226 232 218 Q228 256 200 256 Q172 256 168 218Z', '#8E1F1B') + p('M182 244 Q200 232 218 244 Q210 256 200 256 Q190 256 182 244Z', '#FF8E7C')
    elif mood == 'oops': s += p('M184 236 Q192 226 200 236 Q208 246 216 236', 'none', NIGHT, 6)
    elif mood == 'sleep': s += e(200, 232, 9, 7, '#8E1F1B')
    else: s += p('M200 210 V220 M174 222 Q186 236 200 222 Q214 236 226 222', 'none', NIGHT, 6)
    if mood in ('hi', 'joy'): s += p('M180 226 l5 10 l5 -8Z' if mood == 'hi' else 'M176 220 l7 11 l7 -9Z', '#fff') + p('M220 226 l-5 10 l-5 -8Z' if mood == 'hi' else 'M224 220 l-7 11 l-7 -9Z', '#fff')
    return s

def cub(mood):
    s = ''
    s += p('M286 330 C340 330 352 290 330 262', 'none', RED2, 20) + fluff(330, 254, 13, 13, 6, 13, GOLD) + c(330, 254, 12, GOLD)   # tail
    s += p('M128 372 C112 300 140 254 200 254 C260 254 288 300 272 372Z', RED)
    s += e(200, 330, 44, 48, CREAM)
    s += e(150, 372, 36, 20, RED2) + e(250, 372, 36, 20, RED2)
    for x in (138, 150, 162, 238, 250, 262): s += e(x, 380, 5, 6, CREAM)
    arm = lambda d: p(d, 'none', RED, 34) 
    paw = lambda x, y: c(x, y, 21, RED2) + e(x, y + 2, 9, 7, CREAM)
    if mood == 'joy': s += arm('M140 300 Q92 300 58 268') + arm('M260 300 Q308 300 342 268')
    elif mood == 'hi': s += arm('M260 300 Q308 300 342 262') + arm('M140 296 Q126 322 138 344') + paw(139, 346)
    elif mood == 'oops': s += arm('M140 296 Q124 322 150 338') + arm('M260 296 Q276 322 250 338') + paw(154, 340) + paw(246, 340)
    elif mood == 'read': pass
    else: s += arm('M140 296 Q126 322 146 344') + arm('M260 296 Q274 322 254 344') + paw(150, 348) + paw(250, 348)
    s += head(mood)
    if mood == 'joy': s += paw(48, 256) + paw(352, 256)
    if mood == 'hi': s += paw(354, 246)
    # scarf with bell
    if mood != 'read':
        s += p('M140 262 Q200 300 260 262 L254 282 Q200 316 146 282Z', TEAL) + c(200, 300, 14, GOLD) + p('M190 301 H210 M200 303 V311', 'none', '#9A5B08', 4)
    else:
        s += p('M104 296 Q152 278 200 300 Q248 278 296 296 V372 Q248 354 200 376 Q152 354 104 372Z', BLUE) + p('M116 290 Q158 276 200 296 V364 Q158 346 116 360Z', '#fff') + p('M284 290 Q242 276 200 296 V364 Q242 346 284 360Z', '#EAF0FF')
        s += p('M134 306 Q160 300 182 308 M134 324 Q160 318 182 326 M218 308 Q240 300 266 306 M218 326 Q240 318 266 324', 'none', '#9FB2EE', 5)
        s += c(104, 332, 18, RED2) + c(296, 332, 18, RED2)
    if mood == 'joy':
        for x, y, r, f in ((50, 120, 9, GOLD), (354, 110, 11, TEAL), (26, 190, 6, BLUE), (376, 180, 7, RED), (90, 46, 7, TEAL), (318, 40, 8, GOLD)): s += p(f'M{x} {y-r*1.6} Q{x} {y} {x+r*1.6} {y} Q{x} {y} {x} {y+r*1.6} Q{x} {y} {x-r*1.6} {y} Q{x} {y} {x} {y-r*1.6}Z', f)
    if mood == 'oops': s += p('M312 96 C324 116 330 124 326 134 A14 14 0 0 1 300 130 C300 120 308 112 312 96Z', '#7FC4F5')
    if mood == 'sleep': s += p('M316 70 h26 l-26 28 h26', 'none', '#8FA3E8', 8) + p('M352 34 h17 l-17 19 h17', 'none', '#8FA3E8', 6)
    return s

def cloud(x, y, k, f, o=1):
    """The curled cloud from porcelain and temple roofs."""
    return f'<g transform="translate({x} {y}) scale({k})" opacity="{o}">' + p('M0 40 H150 C172 40 172 12 150 12 C146 -10 114 -12 104 4 C92 -26 44 -24 42 8 C16 2 4 40 0 40Z', f) + p('M60 12 C62 -2 82 -2 82 10 C82 20 68 20 70 12 M118 18 C120 8 134 10 133 18', 'none', '#ffffff', 4, 'opacity=".55"') + '</g>'

def hills(seed, base, amp, f, w=1200, h=800):
    r = random.Random(seed); pts = [(x, base - amp * abs(math.sin(x / (150 + 40 * r.random()) + seed)) * (.55 + .45 * r.random())) for x in range(-60, w + 200, 110)]
    d = f'M{pts[0][0]} {h}L{pts[0][0]} {pts[0][1]:.0f}'
    for a, b in zip(pts, pts[1:]): mx = (a[0] + b[0]) / 2; d += f'C{mx} {a[1]:.0f} {mx} {b[1]:.0f} {b[0]} {b[1]:.0f}'
    return p(d + f'L{w+200} {h}Z', f)

def pagoda(x, y, k, body, roof, win):
    s = f'<g transform="translate({x} {y}) scale({k})">'
    for i in range(4):
        w = 92 - i * 16; top = -i * 62
        s += f'<rect x="{-w/2}" y="{top-44}" width="{w}" height="46" fill="{body}"/>' + f'<rect x="{-9}" y="{top-34}" width="18" height="36" rx="9" fill="{win}"/>'
        s += p(f'M{-w/2-34} {top-34} Q{-w/2-12} {top-46} {-w/2+6} {top-66} H{w/2-6} Q{w/2+12} {top-46} {w/2+34} {top-34} Q{w/2+16} {top-36} {w/2} {top-40} H{-w/2} Q{-w/2-16} {top-36} {-w/2-34} {top-34}Z', roof)
    return s + p('M0 -330 V-252', 'none', roof, 8) + c(0, -300, 9, roof) + '</g>'

def lantern(x, y, k=1, f=RED):
    return f'<g transform="translate({x} {y}) scale({k})">' + p('M0 -90 V-44', 'none', GOLD2, 4) + f'<rect x="-22" y="-48" width="44" height="12" rx="4" fill="{GOLD}"/>' + e(0, 0, 54, 42, f) + e(0, 0, 32, 42, 'none', 'stroke="#fff" stroke-opacity=".25" stroke-width="4"') + p('M0 -42 V42', 'none', '#fff', 4, 'opacity=".25"') + f'<rect x="-22" y="36" width="44" height="12" rx="4" fill="{GOLD}"/>' + p('M-10 48 V78 M0 48 V88 M10 48 V78', 'none', GOLD2, 5) + '</g>'

def landscape(dark, tower=True):
    if dark:
        sky, sun, h = ('#0B1233', '#1B2A6B'), '#FFE3A1', ('#1D2C6E', '#17245C', '#121C4A', '#0D1539'); cl = '#31418F'
        pg = ('#26357D', '#0F1840', GOLD)
    else:
        sky, sun, h = ('#BFD6FF', '#F1F6FF'), '#FF7A5C', ('#A9C3F7', '#7C9FEE', '#4E75DE', '#2F55CC'); cl = '#ffffff'
        pg = ('#EAF1FF', '#1C3AA8', '#1C3AA8')
    s = f'<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{sky[0]}"/><stop offset="1" stop-color="{sky[1]}"/></linearGradient></defs><rect width="1200" height="800" fill="url(#g)"/>'
    if dark:
        r = random.Random(3); s += ''.join(c(r.randint(0, 1200), r.randint(0, 420), r.choice((2, 3, 4)), '#fff', f'opacity="{r.uniform(.3,.9):.2f}"') for _ in range(60))
    s += p('M850 150 A104 104 0 1 0 984 292 A92 92 0 0 1 850 150Z', sun) if dark else c(890, 250, 92, sun)
    s += cloud(90, 190, 1.35, cl, .85) + cloud(700, 330, 1.1, cl, .8) + cloud(985, 120, .9, cl, .7)
    s += hills(2, 560, 210, h[0]) + hills(5, 620, 190, h[1]) + (pagoda(250, 600, 1.0, *pg) if tower else '') + hills(8, 700, 150, h[2]) + hills(11, 790, 110, h[3])
    s += lantern(1080, 90, 1.0) + lantern(985, 60, .7)
    return s

# ---- one scene per China section, 1000 x 600
def scene(bg, inner): return f'<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{bg[0]}"/><stop offset="1" stop-color="{bg[1]}"/></linearGradient></defs><rect width="1000" height="600" fill="url(#g)"/>' + inner
def wave(y, f, o): return ''.join(p(f'M{x-70} {y+70} A70 70 0 0 1 {x+70} {y+70}Z', f, '#fff', 0, f'opacity="{o}"') + ''.join(p(f'M{x-r} {y+70} A{r} {r} 0 0 1 {x+r} {y+70}', 'none', '#fff', 4, 'opacity=".28"') for r in (24, 42, 58)) for x in range(0, 1100, 140))
def scenes():
    d = {}
    d['culture'] = scene(('#C92A2A', '#F0643C'), ''.join(lantern(x, y, k, '#FF8A5C') for x, y, k in ((140, 150, 1.5), (330, 90, 1.0), (700, 100, 1.1), (880, 170, 1.7))) + cloud(330, 440, 1.6, '#FFB38A', .5) + cloud(40, 470, 1.2, '#FFB38A', .4) + cloud(720, 490, 1.4, '#FFB38A', .4))
    b = ''; r = random.Random(4); x = 0
    while x < 1000:
        w = r.randint(50, 95); h = r.randint(130, 340); b += f'<rect x="{x}" y="{600-h}" width="{w}" height="{h}" rx="6" fill="#1D3AA6"/>' + ''.join(f'<rect x="{x+12+16*i}" y="{600-h+18+26*j}" width="8" height="13" fill="#FFD27A" opacity="{r.choice((.15,.9,.9))}"/>' for i in range((w - 20) // 16) for j in range((h - 30) // 26)); x += w + 8
    d['city'] = scene(('#3B62E8', '#8FB1FF'), c(780, 170, 80, '#FFE3A1') + pagoda(500, 470, 1.15, '#E9F0FF', '#16308F', '#F0503A') + b + cloud(110, 140, 1.2, '#fff', .5))
    d['chengyu'] = scene(('#0F7F70', '#3CC0A0'), wave(470, '#0B6A5E', .8) + wave(530, '#0A5A51', .9) + p('M180 330 C260 200 360 420 460 300 C560 190 640 400 760 280 C800 240 830 230 850 250', 'none', '#FFD27A', 40) + p('M180 330 C260 200 360 420 460 300 C560 190 640 400 760 280', 'none', '#F09A1F', 40, 'stroke-dasharray="2 46"') + c(858, 246, 36, '#FFD27A') + c(868, 236, 7, NIGHT) + p('M892 252 l34 4 m0 0 l12 -8 m-12 8 l12 8', 'none', RED, 6) + ''.join(p(f'M{x} {y} l-10 40 m10 -40 l14 38', 'none', '#FFD27A', 10) for x, y in ((330, 368), (640, 340))))
    bam = ''.join(p(f'M{x} 620 L{x+t} -20', 'none', f, w) + ''.join(p(f'M{x+t*(1-y/620)-w/2-3} {y} h{w+6}', 'none', '#2E6B2F', 5) for y in range(60, 600, 110)) for x, t, w, f in ((120, 30, 30, '#6DB34F'), (210, -20, 22, '#8CCB62'), (820, 30, 34, '#6DB34F'), (910, -10, 22, '#8CCB62')))
    leaf = ''.join(p('M0 0 C30 -16 74 -10 96 12 C62 20 24 18 0 0Z', '#4E9A3C', extra=f'transform="translate({x} {y}) rotate({a})"') for x, y, a in ((140, 170, 20), (140, 175, 60), (200, 300, 160), (830, 200, 150), (835, 205, 195), (905, 330, 10), (150, 420, 30)))
    d['saying'] = scene(('#2F7D4F', '#A6D77F'), c(500, 260, 170, '#fff', 'opacity=".18"') + bam + leaf)
    d['people'] = scene(('#6A3FB5', '#C07BE0'), hills(3, 520, 170, '#8C58CF', 1000, 600) + hills(7, 590, 130, '#5B34A3', 1000, 600) + c(740, 170, 90, '#FFE3A1') + ''.join(f'<rect x="{150+i*30}" y="{210}" width="25" height="200" rx="4" fill="{"#E9C48A" if i%2 else "#F4D8A8"}"/>' for i in range(8)) + p('M150 260 H390 M150 360 H390', 'none', '#A3672B', 7))
    wall = ''
    for ox, oy, f in ((0, 40, '#C98A4B'), (0, 130, '#A8672F')):
        pts = [(x, 330 + oy + 70 * math.sin(x / 150 + oy)) for x in range(-20, 1060, 40)]
        wall += p('M' + 'L'.join(f'{x} {y:.0f}' for x, y in pts) + 'L1060 640L-20 640Z', f) + ''.join(f'<rect x="{x}" y="{y-18:.0f}" width="22" height="22" fill="{f}"/>' for x, y in pts)
        for i in (6, 18): x, y = pts[i]; wall += f'<rect x="{x-45}" y="{y-90:.0f}" width="90" height="110" fill="{f}"/>' + ''.join(f'<rect x="{x-45+k*26}" y="{y-108:.0f}" width="16" height="20" fill="{f}"/>' for k in range(4)) + ''.join(f'<rect x="{x-24+k*32}" y="{y-60:.0f}" width="16" height="26" rx="8" fill="#5E3514"/>' for k in range(2))
    d['history'] = scene(('#E8803A', '#FFD08A'), c(760, 150, 84, '#FFF0C8') + hills(4, 420, 160, '#E09A57', 1000, 600) + wall)
    d['tech'] = scene(('#0F2A7A', '#1FA5C9'), ''.join(c(random.Random(i).randint(0, 1000), random.Random(i + 99).randint(0, 260), 3, '#fff', 'opacity=".7"') for i in range(40)) + p('M-20 470 H1020', 'none', '#0B1C55', 26) + ''.join(p(f'M{x} 480 V620', 'none', '#0B1C55', 26) for x in range(80, 1000, 210)) + p('M-20 330 H640 C760 330 850 390 900 440 Q908 456 880 456 H-20Z', '#F4F8FF') + p('M-20 412 H870 L900 440 Q908 456 880 456 H-20Z', RED) + p('M690 344 C752 352 800 380 826 402 H700 Q684 402 684 388Z', '#17318E') + ''.join(f'<rect x="{x}" y="352" width="60" height="38" rx="10" fill="#17318E"/>' for x in range(20, 640, 84)) + f'<g transform="translate(720 130) rotate(-18)"><rect x="-26" y="-34" width="52" height="68" rx="8" fill="{GOLD}"/><rect x="-140" y="-22" width="100" height="44" fill="#7FB3FF"/><rect x="40" y="-22" width="100" height="44" fill="#7FB3FF"/></g>')
    d['star'] = scene(('#7A1F6E', '#F0508A'), p('M120 -20 L340 620 H60Z', '#fff', extra='opacity=".16"') + p('M880 -20 L660 620 H960Z', '#fff', extra='opacity=".16"') + ''.join(p('M0 -44 L13 -14 L45 -12 L20 9 L28 41 L0 23 L-28 41 L-20 9 L-45 -12 L-13 -14Z', GOLD, extra=f'transform="translate({x} {y}) scale({k}) rotate({a})"') for x, y, k, a in ((190, 150, 1.4, -10), (820, 140, 1.7, 12), (120, 420, .8, 8), (880, 430, .9, -14), (330, 90, .7, 20), (670, 70, .8, 0))) + e(500, 590, 420, 60, '#4F1048', 'opacity=".6"'))
    d['business'] = scene(('#B26B00', '#FFC24B'), f'<rect x="150" y="120" width="700" height="360" rx="26" fill="none" stroke="#6B3A00" stroke-width="26"/>' + p('M150 230 H850', 'none', '#6B3A00', 18) + ''.join(p(f'M{x} 130 V470', 'none', '#6B3A00', 8) for x in range(220, 830, 93)) + ''.join(e(x, y, 36, 19, RED) for i, x in enumerate(range(220, 830, 93)) for y in ((192 if i % 2 else 158),) + tuple(((446, 408, 370) if i % 3 else (446, 408, 290)))))
    return d

if __name__ == '__main__':
    for m in ('hi', 'joy', 'oops', 'sleep', 'read'): save('cub_' + m, cub(m), 400, 400, scale=1.5)
    save('land_light', landscape(False), 1200, 800); save('land_dark', landscape(True), 1200, 800)
    for k, v in scenes().items(): save('s_' + k, v, 1000, 600, scale=.9)
    # The app icon and the store banner are in icon.py
