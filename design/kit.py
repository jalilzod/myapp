"""People, animals, buildings and weather for the story pictures."""
import math, random
from art import c, e, p, hills, cloud, pagoda, lantern, RED, RED2, GOLD, GOLD2, CREAM, NIGHT, BLUE, TEAL
SKIN, INK = '#F6CFA6', '#1B1D33'
def R(x, y, w, h, f, rx=0, x2=''): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{rx}" fill="{f}" {x2}/>'
def G(x, y, k, s, flip=False, rot=0, o=1): return f'<g transform="translate({x} {y}) rotate({rot}) scale({-k if flip else k} {k})" opacity="{o}">{s}</g>'
def L(d, st, w, x2=''): return p(d, 'none', st, w, x2)
def poly(pts, f): return p('M' + 'L'.join(f'{a} {b}' for a, b in pts) + 'Z', f)

def sky(a, b, glow=None, gx=500, gy=180, gr=420):
    s = f'<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient>'
    if glow: s += f'<radialGradient id="gl"><stop offset="0" stop-color="{glow}" stop-opacity=".85"/><stop offset="1" stop-color="{glow}" stop-opacity="0"/></radialGradient>'
    return s + '</defs>' + R(0, 0, 1000, 600, 'url(#g)') + (c(gx, gy, gr, 'url(#gl)') if glow else '')
def stars(seed=1, n=50, h=360): r = random.Random(seed); return ''.join(c(r.randint(0, 1000), r.randint(0, h), r.choice((1.5, 2.2, 3.2)), '#fff', f'opacity="{r.uniform(.35,.95):.2f}"') for _ in range(n))
def moon(x, y, r, f='#FFEFC2'): return c(x, y, r * 1.35, f, 'opacity=".14"') + c(x, y, r * 1.16, f, 'opacity=".2"') + c(x, y, r, f) + c(x - r * .3, y - r * .2, r * .16, '#E9D49A', 'opacity=".5"') + c(x + r * .28, y + r * .3, r * .22, '#E9D49A', 'opacity=".45"') + c(x + r * .3, y - r * .4, r * .1, '#E9D49A', 'opacity=".5"')
def H(seed, base, amp, f): return hills(seed, base, amp, f, 1000, 600)
def mist(y, f='#fff', o=.35): return ''.join(e(x, y + d, 260, 16, f, f'opacity="{o}"') for x, d in ((120, 0), (430, 14), (760, -4), (980, 12)))
def ground(y, f): return p(f'M0 {y} C250 {y-26} 420 {y+18} 640 {y-6} S900 {y-20} 1000 {y+6} V600 H0Z', f)
def sea(y, a, b='#fff', o=.25): return R(0, y, 1000, 600 - y, a) + ''.join(L(f'M{x} {yy} q18 -12 36 0 t36 0', b, 4, f'opacity="{o}"') for yy in range(y + 24, 600, 36) for x in range((yy * 7) % 110 - 60, 1000, 150))
def rain(n=60, f='#fff', o=.4): r = random.Random(5); return ''.join(L(f'M{x} {y} l-9 30', f, 3, f'opacity="{o}"') for x, y in ((r.randint(0, 1010), r.randint(0, 560)) for _ in range(n)))
def snow(n=70, seed=2): r = random.Random(seed); return ''.join(c(r.randint(0, 1000), r.randint(0, 580), r.choice((3, 4, 6)), '#fff', 'opacity=".85"') for _ in range(n))
def petals(n, f, seed=3): r = random.Random(seed); return ''.join(p('M0 0 C8 -10 22 -8 24 2 C16 12 4 10 0 0Z', f, extra=f'opacity=".9" transform="translate({r.randint(0,1000)} {r.randint(20,460)}) rotate({r.randint(0,360)}) scale({r.uniform(.6,1.2):.2f})"') for _ in range(n))
def branch(f='#4A2C2A', bl='#FF9DB5', flip=False):
    s = L('M-20 60 C90 40 170 90 300 60 M90 52 C130 20 170 14 200 -10 M190 74 C220 110 250 120 290 120', f, 13)
    for x, y in ((60, 48), (120, 34), (165, 14), (200, -8), (150, 70), (215, 80), (250, 66), (298, 58), (255, 116), (292, 120)):
        s += ''.join(c(round(x + 11 * math.cos(a * 1.257), 1), round(y + 11 * math.sin(a * 1.257), 1), 9, bl) for a in range(5)) + c(x, y, 6, '#FFF1C9')
    return G(1000 if flip else 0, 40, 1.05, s, flip)
def pine(x, y, k=1, f='#1F6B4F', t='#5A3A28'): return G(x, y, k, L('M0 0 C-10 -60 18 -100 4 -170', t, 18) + ''.join(e(a, b, w, 24, f) + e(a - 8, b - 9, w * .7, 13, '#fff', 'opacity=".1"') for a, b, w in ((-46, -92, 62), (50, -124, 66), (0, -176, 74))))
def tree(x, y, k=1, f='#5FAE57', t='#6B4630'): return G(x, y, k, p('M-12 0 Q-6 -60 -10 -110 H10 Q6 -60 14 0Z', t) + c(-38, -130, 46, f) + c(36, -138, 50, f) + c(0, -176, 54, f) + c(-18, -190, 22, '#fff', 'opacity=".14"'))
def willow(x, y, k=1, f='#7DBB5A'): return G(x, y, k, L('M0 0 C-14 -80 20 -130 -10 -220', '#6B4630', 20) + ''.join(L(f'M{-8+a*.2} -216 C{a*.8} {-250} {a} {-200} {a+(8 if a>0 else -8)} {-70 - abs(a)*.25}', f, 9) for a in range(-130, 140, 26)))
def bamboo(x, k=1, f='#6DB34F'): return ''.join(G(x + dx, 0, k, L(f'M0 620 L{t} -20', col, w) + ''.join(L(f'M{t*(1-y/620)-w/2-2} {y} h{w+4}', '#3B7A35', 4) for y in range(70, 600, 105)) + ''.join(p('M0 0 C30 -16 74 -10 96 12 C62 20 24 18 0 0Z', '#4E9A3C', extra=f'transform="translate({t*.6} {y}) rotate({a}) scale(.8)"') for y, a in ((110, 20), (118, 160), (300, 35), (330, 200)))) for dx, t, w, col in ((0, 16, 24, f), (56, -12, 18, '#8CCB62')))
def grass(y, f, seed=1, n=40): r = random.Random(seed); return ''.join(p(f'M{x} {y+8} q-6 -26 -14 -34 q14 6 18 34 q2 -30 14 -40 q-2 22 -6 40Z', f) for x in (r.randint(0, 1000) for _ in range(n)))
def flower(x, y, r, f, core=GOLD): return ''.join(e(0, -r * .62, r * .42, r * .6, f, f'transform="translate({x} {y}) rotate({a*60})"') for a in range(6)) + c(x, y, r * .34, core)
def peony(x, y, k, f='#E8487F'): return G(x, y, k, ''.join(c(round(40 * math.cos(a), 1), round(34 * math.sin(a), 1), 30, f) for a in [i * .785 for i in range(8)]) + ''.join(c(round(20 * math.cos(a), 1), round(18 * math.sin(a), 1), 22, '#F779A4') for a in [i * 1.05 for i in range(6)]) + c(0, 0, 14, GOLD) + p('M50 30 q50 -4 70 34 q-50 10 -70 -34Z M-50 30 q-50 -4 -70 34 q50 10 70 -34Z', '#3F8B4E'))

# ---- people: feet at (0,0), about 230 high
def man(x, y, k=1, robe=BLUE, trim='#fff', hair='bun', beard=None, arm='down', flip=False, face='smile', extra=''):
    s = e(0, 2, 62, 9, '#000', 'opacity=".16"') + p('M-30 -138 Q-56 -60 -58 0 H58 Q56 -60 30 -138Z', robe) + p('M-8 -138 L10 -78 L4 0 H18 L24 -80 L10 -138Z', trim, extra='opacity=".85"') + R(-43, -84, 86, 13, trim)
    sl = {'down': 'M-28 -132 Q-66 -100 -60 -52 L-34 -50 L-22 -100Z M28 -132 Q66 -100 60 -52 L34 -50 L22 -100Z', 'up': 'M-28 -132 Q-76 -146 -92 -196 L-68 -204 Q-50 -168 -20 -160Z M28 -132 Q76 -146 92 -196 L68 -204 Q50 -168 20 -160Z',
          'front': 'M-26 -132 Q-54 -98 -34 -72 L30 -78 L28 -98 L-14 -102Z M28 -132 Q70 -118 96 -112 L92 -86 Q50 -86 20 -104Z', 'point': 'M-28 -132 Q-66 -100 -60 -52 L-34 -50 L-22 -100Z M26 -134 Q70 -140 108 -152 L112 -126 Q66 -100 22 -108Z', 'back': 'M-28 -132 Q-60 -108 -40 -76 L-20 -84Z M28 -132 Q60 -108 40 -76 L20 -84Z'}[arm]
    s += p(sl, robe, '#000', 0) + p(sl, '#fff', extra='opacity=".1"')
    s += ''.join(c(a, b, 10, SKIN) for a, b in {'down': ((-47, -46), (47, -46)), 'up': ((-82, -206), (82, -206)), 'front': ((98, -100), (30, -88)), 'point': ((-47, -46), (114, -140)), 'back': ()}[arm])
    s += R(-11, -154, 22, 22, SKIN) + c(0, -182, 38, SKIN)
    if hair in ('bun', 'crown', 'lady'): s += p('M-40 -180 C-44 -240 44 -240 40 -180 C28 -204 -20 -206 -40 -180Z', INK) + (c(0, -230, 15, INK) if hair != 'lady' else c(-20, -230, 16, INK) + c(20, -230, 16, INK) + p('M-40 -186 Q-52 -150 -40 -128 L-30 -140 Q-36 -160 -34 -186Z M40 -186 Q52 -150 40 -128 L30 -140 Q36 -160 34 -186Z', INK) + flower(28, -214, 12, '#FF7FA0'))
    if hair == 'crown': s += R(-34, -246, 68, 14, GOLD, 3) + ''.join(L(f'M{a} -232 v24', GOLD, 4) + c(a, -206, 5, RED) for a in (-26, 26)) + R(-14, -238, 28, 26, GOLD2, 4)
    if hair == 'official': s += p('M-40 -188 C-40 -236 40 -236 40 -188Z', INK) + R(-26, -240, 52, 26, INK, 8) + R(-92, -210, 60, 11, INK, 5) + R(32, -210, 60, 11, INK, 5)
    if hair == 'straw': s += poly([(-66, -192), (0, -244), (66, -192)], '#E3B45C') + p('M-66 -192 Q0 -176 66 -192', '#C9943F') + L('M-30 -214 L-40 -190 M0 -240 V-184 M30 -214 L40 -190', '#C9943F', 3)
    if hair == 'helmet': s += p('M-42 -174 C-46 -238 46 -238 42 -174 L30 -186 H-30Z', '#5B6786') + R(-4, -256, 8, 28, GOLD) + p('M0 -256 q30 4 34 26 q-20 -8 -34 -4Z', RED)
    if hair == 'cap': s += p('M-40 -190 C-40 -234 40 -234 40 -190Z', robe) + p('M20 -196 q34 0 38 10 q-22 4 -44 0Z', robe)
    if hair == 'short': s += p('M-40 -182 C-46 -236 46 -236 40 -182 C30 -206 -26 -204 -40 -182Z', INK)
    if face != 'none':
        s += c(-13, -178, 4.6, INK) + c(15, -178, 4.6, INK) + c(-24, -166, 7, '#F2907A', 'opacity=".5"') + c(26, -166, 7, '#F2907A', 'opacity=".5"')
        s += {'smile': L('M-8 -162 Q1 -153 10 -162', '#A34A3A', 3.4), 'oh': e(1, -159, 6, 8, '#8A3528'), 'sad': L('M-8 -156 Q1 -164 10 -156', '#A34A3A', 3.4)}[face]
    if beard: s += p('M-20 -160 Q-16 -154 -4 -156 Q1 -152 6 -156 Q18 -154 22 -160 Q22 -120 1 -92 Q-20 -120 -20 -160Z', beard) + ({'smile': L('M-6 -157 Q1 -152 8 -157', '#A34A3A', 3)}.get(face, ''))
    return G(x, y, k, s + extra, flip)

# ---- animals: feet at (0,0), looking right
def beast(x, y, k, col, kind, flip=False, col2=None):
    d = col2 or col; s = e(0, 2, 100, 10, '#000', 'opacity=".15"')
    if kind == 'horse':
        s += L('M-86 -112 Q-126 -90 -112 -34', d, 18) + ''.join(p(f'M{a} -80 L{a+4} 0 H{a+20} L{a+26} -80Z', c2) for a, c2 in ((-70, d), (40, d), (-52, col), (58, col))) + e(0, -104, 92, 42, col) + p('M52 -120 Q82 -176 100 -208 L136 -190 Q120 -130 90 -84Z', col) + p('M96 -212 Q130 -224 168 -178 Q170 -160 152 -160 L112 -180Z', col) + p('M104 -210 L104 -236 L120 -214Z', col) + p('M100 -214 Q62 -190 52 -122 L68 -128 Q78 -180 108 -204Z', d) + c(130, -194, 5, INK)
    if kind == 'cow':
        s += L('M-98 -120 Q-124 -90 -114 -50', d, 7) + ''.join(R(a, -62, 24, 62, c2, 6) for a, c2 in ((-78, d), (42, d), (-54, col), (64, col))) + p('M-104 -118 Q-100 -152 -40 -148 H60 Q100 -146 102 -104 Q96 -50 20 -50 H-50 Q-104 -52 -104 -118Z', col) + p('M84 -148 Q136 -166 160 -118 Q164 -84 136 -84 Q100 -90 84 -120Z', col) + e(148, -98, 20, 16, '#F3C9B0') + c(142, -98, 3, INK) + c(154, -98, 3, INK) + L('M104 -156 Q96 -186 116 -192 M130 -156 Q142 -184 126 -196', '#EFE3C8', 9) + p('M92 -146 Q66 -150 64 -132 Q84 -126 98 -136Z', d) + c(126, -126, 5, INK)
        if col2: s += e(-40, -116, 30, 20, d) + e(26, -100, 24, 16, d)
    if kind == 'sheep':
        s += ''.join(R(a, -44, 13, 44, '#4B4152', 5) for a in (-46, -24, 22, 42)) + ''.join(c(a, b, 32, '#FFF9EC') for a, b in ((-50, -72), (-22, -92), (14, -94), (44, -74), (12, -58), (-24, -56))) + e(76, -92, 23, 28, '#4B4152') + e(56, -104, 14, 7, '#4B4152') + c(82, -98, 4.5, '#fff') + c(83, -98, 2.4, INK) + c(62, -118, 16, '#FFF9EC') + c(78, -122, 14, '#FFF9EC')
    if kind in ('tiger', 'fox', 'cat'):
        fx = kind == 'fox'
        s += (p('M-72 -80 Q-160 -110 -176 -40 Q-140 -20 -72 -52Z', col) + p('M-176 -40 Q-172 -74 -150 -84 Q-146 -50 -150 -30Z', '#FFF6E6') if fx else L('M-86 -88 Q-150 -100 -146 -160', col, 17) + L('M-128 -110 l12 -10 M-140 -132 l14 -6', INK, 7))
        s += ''.join(R(a, -56, 24, 56, c2, 10) for a, c2 in ((-74, d), (34, d), (-52, col), (54, col))) + p('M-94 -86 Q-88 -128 -20 -124 H50 Q88 -116 84 -76 Q70 -40 0 -44 H-56 Q-94 -48 -94 -86Z', col)
        if kind == 'tiger': s += ''.join(p(f'M{a} -123 q10 26 0 46 q-14 -20 -12 -46Z', INK) for a in (-58, -26, 6, 38))
        s += p('M50 -166 L46 -200 L78 -184Z M118 -184 L148 -200 L146 -166Z', col) + c(98, -146, 48, col) + p('M58 -128 Q98 -92 138 -128 Q124 -96 98 -96 Q72 -96 58 -128Z', '#FFF6E6') + c(80, -150, 6, INK) + c(116, -150, 6, INK) + p('M90 -134 H106 L98 -124Z', INK) + L('M98 -124 Q88 -112 80 -118 M98 -124 Q108 -112 116 -118', INK, 3.5)
        if kind == 'tiger': s += L('M86 -186 H110 M90 -174 H106 M98 -190 V-166', INK, 6) + L('M54 -146 h12 M56 -132 h12 M130 -146 h12 M128 -132 h12', INK, 5)
    if kind == 'camel':
        s += ''.join(p(f'M{a} -84 L{a+4} 0 H{a+18} L{a+24} -84Z', c2) for a, c2 in ((-70, d), (40, d), (-50, col), (58, col))) + p('M-96 -110 Q-90 -140 -66 -142 Q-52 -196 -28 -146 Q-4 -138 6 -146 Q26 -200 46 -142 Q82 -140 84 -104 Q80 -70 0 -70 Q-94 -70 -96 -110Z', col) + p('M66 -118 Q108 -96 112 -188 L136 -184 Q142 -72 76 -82Z', col) + p('M106 -206 Q150 -222 172 -186 Q168 -170 134 -174 L112 -178Z', col) + p('M112 -204 l-4 -18 l16 12Z', col) + c(138, -196, 4.5, INK) + R(-34, -156, 48, 66, RED, 8) + R(-34, -136, 48, 9, GOLD) + R(-34, -112, 48, 9, GOLD)
    if kind == 'rabbit':
        s += c(-46, -36, 15, '#fff') + e(-6, -38, 46, 36, col) + e(36, -14, 24, 12, col) + e(-26, -8, 30, 11, col) + c(40, -72, 27, col) + e(28, -122, 10, 34, col, 'transform="rotate(-10 28 -122)"') + e(48, -122, 10, 34, col, 'transform="rotate(8 48 -122)"') + e(28, -120, 5, 24, '#FFB8B8', 'transform="rotate(-10 28 -122)"') + e(48, -120, 5, 24, '#FFB8B8', 'transform="rotate(8 48 -122)"') + c(48, -76, 4.5, INK) + c(65, -68, 4, '#F2907A')
    if kind == 'monkey':
        s += L('M-30 -30 Q-90 -20 -82 -84 Q-76 -108 -58 -94', col, 11) + e(0, -52, 40, 48, col) + e(4, -46, 24, 32, '#F3D2A8') + L('M-30 -70 Q-66 -96 -54 -138 M32 -70 Q70 -92 60 -138', col, 15) + e(-24, -6, 26, 10, col) + e(26, -6, 26, 10, col) + c(-36, -122, 12, col) + c(40, -122, 12, col) + c(2, -122, 36, col) + p('M-22 -126 Q-20 -148 2 -136 Q24 -148 26 -126 Q28 -94 2 -94 Q-24 -94 -22 -126Z', '#F3D2A8') + c(-9, -124, 4.5, INK) + c(13, -124, 4.5, INK) + e(2, -104, 9, 6, '#A34A3A')
    return G(x, y, k, s, flip)
def frog(x, y, k=1, flip=False): return G(x, y, k, e(0, -30, 56, 34, '#5DB546') + e(6, -20, 38, 20, '#D9F0A8') + e(-46, -12, 28, 12, '#4A9B37') + e(46, -8, 24, 9, '#4A9B37') + c(-20, -66, 19, '#5DB546') + c(22, -66, 19, '#5DB546') + c(-20, -68, 12, '#fff') + c(22, -68, 12, '#fff') + c(-17, -68, 6, INK) + c(25, -68, 6, INK) + L('M-24 -40 Q0 -24 28 -40', '#2E6B22', 4), flip)
def turtle(x, y, k=1, flip=False): return G(x, y, k, e(-46, -8, 20, 10, '#7FA05A') + e(48, -8, 20, 10, '#7FA05A') + p('M70 -34 Q110 -70 132 -46 Q134 -22 100 -20 L66 -14Z', '#8DB163') + c(118, -48, 4, INK) + p('M-84 -14 Q-70 -92 0 -92 Q70 -92 84 -14Z', '#4F7F4A') + L('M-40 -16 L-24 -60 L24 -60 L40 -16 M-24 -60 L-16 -90 M24 -60 L16 -90', '#8FBF6E', 6) + R(-88, -20, 176, 12, '#C9D98F', 6), flip)
def fish(x, y, k=1, f=RED, flip=False, rot=0): return G(x, y, k, p('M-60 0 L-104 -32 Q-92 0 -104 32Z', f) + p('M-66 0 Q0 -58 66 0 Q0 58 -66 0Z', f) + p('M-10 -32 Q14 -62 36 -20Z', f) + ''.join(L(f'M{a} -16 Q{a+12} 0 {a} 16', '#fff', 4, 'opacity=".5"') for a in (-34, -14, 6)) + c(40, -8, 6, '#fff') + c(41, -8, 3, INK), flip, rot)
def bird(x, y, k=1, f='#fff', flip=False): return G(x, y, k, p('M-50 -14 Q-24 -34 0 0 Q24 -34 50 -14 Q22 -18 0 14 Q-22 -18 -50 -14Z', f), flip)
def panda(x, y, k=1): return G(x, y, k, e(0, -62, 74, 66, '#fff') + e(-50, -18, 36, 26, INK) + e(50, -18, 36, 26, INK) + p('M-68 -84 Q-90 -40 -40 -40 L-26 -70Z M68 -84 Q90 -40 40 -40 L26 -70Z', INK) + c(-44, -190, 21, INK) + c(44, -190, 21, INK) + c(0, -146, 62, '#fff') + e(-24, -148, 16, 20, INK, 'transform="rotate(24 -24 -148)"') + e(24, -148, 16, 20, INK, 'transform="rotate(-24 24 -148)"') + c(-22, -150, 6, '#fff') + c(22, -150, 6, '#fff') + e(0, -126, 10, 7, INK) + L('M-10 -114 Q0 -106 10 -114', INK, 4) + L('M-70 -36 L70 -96', '#6DB34F', 11) + p('M50 -90 q30 -30 56 -18 q-22 24 -56 18Z', '#4E9A3C'))
def dragon(x, y, k=1, f=GOLD, f2=GOLD2, flip=False):
    path = 'M-330 60 C-260 -90 -170 130 -70 10 C20 -100 110 90 210 -40 C240 -76 270 -84 300 -70'
    s = L(path, f2, 58) + L(path, f, 44) + L(path, f2, 40, 'stroke-dasharray="1 34" opacity=".8"') + p('M-330 60 Q-390 60 -400 20 Q-372 34 -356 14 Q-350 34 -322 38Z', RED)
    s += ''.join(L(f'M{a} {b} q-16 28 -4 56 m0 0 l-16 10 m16 -10 l4 18 m-4 -18 l18 8', f2, 11) for a, b in ((-190, 44), (-20, 0), (120, 14))) + p('M270 -118 Q340 -132 372 -86 L420 -80 Q428 -58 396 -50 L350 -36 Q290 -20 268 -56Z', f) + L('M300 -112 Q290 -160 326 -172 M322 -112 Q330 -150 362 -148', f2, 11) + c(348, -92, 10, '#fff') + c(351, -91, 5, INK) + L('M410 -76 Q450 -100 470 -76 M404 -56 Q440 -30 466 -44', RED, 6) + p('M266 -112 Q226 -128 214 -96 Q236 -98 244 -78 Q222 -76 222 -50 Q250 -62 274 -44Z', RED)
    return G(x, y, k, s, flip)
def snake(x, y, k=1, f='#57A85A', feet=False): return G(x, y, k, L('M-200 30 C-150 -60 -90 90 -20 10 C40 -60 90 70 160 -10', f, 34) + L('M-200 30 C-150 -60 -90 90 -20 10 C40 -60 90 70 160 -10', '#fff', 6, 'stroke-dasharray="2 26" opacity=".6"') + e(176, -22, 32, 22, f, 'transform="rotate(-25 176 -22)"') + c(184, -32, 5, INK) + L('M204 -34 l26 -10 m0 0 l12 -10 m-12 10 l14 4', RED, 5) + (''.join(L(f'M{a} {b} l-6 34 l-14 6 m14 -6 l12 8', '#E3862D', 9) for a, b in ((-130, 40), (-40, 32), (40, 0), (110, 34))) if feet else ''))

# ---- things and buildings
def house(x, y, k=1, wall='#F4E3C6', roof='#3C4A78', door='#8A3B2A'): return G(x, y, k, R(-90, -90, 180, 90, wall) + p('M-124 -80 Q-90 -96 -64 -146 H64 Q90 -96 124 -80 Q90 -88 0 -88 Q-90 -88 -124 -80Z', roof) + ''.join(L(f'M{a} -140 L{a*1.35} -92', '#fff', 3, 'opacity=".22"') for a in range(-50, 60, 20)) + R(-22, -62, 44, 62, door, 4) + R(-74, -64, 36, 30, '#FFD98A', 4) + R(38, -64, 36, 30, '#FFD98A', 4))
def palace(x, y, k=1, wall='#C4392B', roof='#F2A92B', base='#F3EBDD'):
    s = poly([(-300, 0), (-280, -34), (280, -34), (300, 0)], base) + poly([(-270, -34), (-252, -62), (252, -62), (270, -34)], base) + R(-230, -160, 460, 98, wall) + ''.join(R(a, -160, 14, 98, '#8E2219') for a in range(-224, 230, 63)) + ''.join(R(a, -140, 34, 78, '#E9C46A', 3) + L(f'M{a+17} -140 v78', '#8E2219', 3) for a in range(-200, 170, 63))
    r = lambda w, t, h: p(f'M{-w-46} {t+8} Q{-w} {t-6} {-w+34} {t-h} H{w-34} Q{w} {t-6} {w+46} {t+8} Q{w} {t-2} 0 {t-2} Q{-w} {t-2} {-w-46} {t+8}Z', roof)
    return G(x, y, k, s + r(236, -156, 56) + R(-170, -240, 340, 34, wall) + r(176, -236, 60) + R(-120, -302, 240, 9, '#C77F12'))
def gate(x, y, k=1, stone='#8E96AE'): return G(x, y, k, R(-230, -130, 460, 130, stone) + ''.join(R(a, -148, 26, 20, stone) for a in range(-230, 220, 44)) + ''.join(L(f'M-230 {b} H230', '#fff', 2, 'opacity=".2"') for b in range(-110, 0, 22)) + p('M-46 0 V-60 Q-46 -104 0 -104 Q46 -104 46 -60 V0Z', '#33384F') + G(0, -130, .52, palace(0, 0, 1, '#A8382C', '#4F5B7C', '#C9CEDD')))
def tower(x, y, w, h, f, win='#FFE09A', seed=0, top=''): r = random.Random(seed + w + h); return R(x, y - h, w, h, f, 5) + ''.join(R(a, b, 8, 11, win, 1, f'opacity="{r.choice((.2,.85,.85))}"') for a in range(x + 10, x + w - 12, 17) for b in range(y - h + 16, y - 10, 24)) + top
def skyline(y, f, seed=1, lo=70, hi=230, win='#FFE09A'):
    r = random.Random(seed); x, s = -10, ''
    while x < 1000: w = r.randint(48, 92); s += tower(x, y, w, r.randint(lo, hi), f, win, seed); x += w + 6
    return s
def boat(x, y, k=1, f='#7A4A2B', sail=None, flip=False): return G(x, y, k, p('M-130 -30 Q0 10 130 -34 Q104 26 60 30 H-66 Q-108 26 -130 -30Z', f) + L('M-122 -20 Q0 16 122 -24', '#fff', 4, 'opacity=".3"') + (L('M0 -10 V-200', '#5A3A28', 9) + p('M6 -196 Q96 -150 84 -34 L6 -30Z', sail) + ''.join(L(f'M6 {b} L{70+(b+196)*.12} {b+6}', '#5A3A28', 3, 'opacity=".5"') for b in range(-160, -40, 32)) if sail else ''), flip)
def train(x, y, k=1, f='#F7FAFF', st=RED): return G(x, y, k, p('M-620 -84 H40 C150 -84 220 -40 262 0 Q268 14 244 14 H-620Z', f) + p('M-620 -14 H240 L262 0 Q268 14 244 14 H-620Z', st) + p('M84 -72 C140 -64 184 -40 204 -24 H94 Q80 -24 80 -38Z', '#17318E') + ''.join(R(a, -66, 56, 34, '#17318E', 9) for a in range(-600, 60, 78)))
def cup(x, y, k=1, f='#fff', tea='#B9762B'): return G(x, y, k, e(0, 4, 112, 18, '#000', 'opacity=".14"') + p('M-90 -92 Q-84 0 -36 0 H36 Q84 0 90 -92Z', f) + e(0, -92, 90, 24, f) + e(0, -90, 78, 18, tea) + L('M-66 -48 Q-34 -64 0 -48 T66 -48', BLUE, 6))
def steam(x, y, k=1, f='#fff'): return G(x, y, k, ''.join(L(f'M{a} 0 q-22 -26 0 -52 t0 -52', f, 9, 'opacity=".55"') for a in (-34, 0, 34)))
def jar(x, y, k=1, f='#F8FBFF', st=BLUE): return G(x, y, k, e(0, 4, 74, 12, '#000', 'opacity=".15"') + p('M-26 -220 H26 L22 -184 Q92 -150 78 -70 Q66 -20 44 0 H-44 Q-66 -20 -78 -70 Q-92 -150 -22 -184Z', f) + L('M-25 -200 H25 M-62 -146 Q0 -124 62 -146 M-50 -22 Q0 -8 50 -22', st, 6) + L('M-54 -80 q18 -34 44 -14 q-16 22 0 34 M10 -96 q34 -14 42 18 q-26 -2 -30 20', st, 6) + flower(0, -88, 24, st, '#F8FBFF'))
def scroll(x, y, k=1, t=''): return G(x, y, k, R(-210, -100, 420, 200, '#FBF0D6') + R(-226, -116, 26, 232, '#8A4B2A', 10) + R(200, -116, 26, 232, '#8A4B2A', 10) + t)
def slips(x, y, k=1, n=9): return G(x, y, k, ''.join(R(a * 32 - n * 16, -100, 27, 200, '#F4D8A8' if a % 2 else '#E9C48A', 4) + ''.join(L(f'M{a*32-n*16+13} {b} v10', '#7A4A20', 5) for b in range(-70, 80, 26)) for a in range(n)) + L(f'M{-n*16} -52 H{n*16-5} M{-n*16} 54 H{n*16-5}', '#A3472B', 6))
def brush(x, y, k=1, rot=30): return G(x, y, k, R(-9, -210, 18, 160, '#B9762B', 8) + R(-12, -58, 24, 20, INK, 4) + p('M-13 -38 Q-20 6 0 44 Q20 6 13 -38Z', '#3A3A52'), rot=rot)
def zither(x, y, k=1): return G(x, y, k, p('M-190 -24 Q0 -44 190 -24 L200 14 Q0 -2 -200 14Z', '#7A3A22') + ''.join(L(f'M-176 {b} Q0 {b-16} 176 {b}', '#FFE9B8', 2.4) for b in (-18, -12, -6, 0)) + ''.join(c(a, -27 + abs(a) * .03, 4, GOLD) for a in range(-150, 170, 30)) + R(-150, 6, 12, 40, '#5A2A18') + R(140, 6, 12, 40, '#5A2A18'))
def flag(x, y, k=1, f=RED): return G(x, y, k, L('M0 0 V-200', '#5A3A28', 8) + p('M4 -198 Q50 -222 90 -196 T160 -200 V-120 Q120 -100 84 -120 T4 -118Z', f))
def note(x, y, k=1, f='#fff'): return G(x, y, k, e(-20, 0, 18, 13, f, 'transform="rotate(-20 -20 0)"') + e(50, -10, 18, 13, f, 'transform="rotate(-20 50 -10)"') + L('M-4 -4 V-84 L66 -96 V-14', f, 8) + L('M-4 -76 L66 -88', f, 14))
def star5(x, y, k=1, f=GOLD): return p('M0 -44 L13 -14 L45 -12 L20 9 L28 41 L0 23 L-28 41 L-20 9 L-45 -12 L-13 -14Z', f, extra=f'transform="translate({x} {y}) scale({k})"')
def phone(x, y, k=1, inner='', rot=0): return G(x, y, k, R(-74, -140, 148, 280, INK, 24) + R(-64, -126, 128, 252, '#F4F8FF', 14) + inner, rot=rot)
def qr(x, y, k=1, f=INK, seed=7): r = random.Random(seed); eye = lambda a, b: R(a, b, 28, 28, f, 4) + R(a + 5, b + 5, 18, 18, '#fff', 2) + R(a + 9, b + 9, 10, 10, f); return G(x, y, k, ''.join(R(-44 + 8 * i, -44 + 8 * j, 8, 8, f) for i in range(11) for j in range(11) if r.random() < .5 and not (i < 4 and j < 4 or i > 6 and j < 4 or i < 4 and j > 6)) + eye(-44, -44) + eye(16, -44) + eye(-44, 16))
def car(x, y, k=1, f=RED): return G(x, y, k, e(0, 2, 170, 12, '#000', 'opacity=".2"') + p('M-170 -30 Q-176 -72 -116 -80 Q-70 -130 0 -130 Q66 -130 104 -82 Q168 -76 170 -34 Q170 -20 150 -20 H-150 Q-170 -20 -170 -30Z', f) + p('M-92 -82 Q-60 -116 -8 -116 V-82Z M6 -116 Q56 -114 84 -82 H6Z', '#CFE6FF') + ''.join(c(a, -20, 30, INK) + c(a, -20, 14, '#C9D2E8') for a in (-98, 100)) + R(148, -62, 20, 12, '#FFF3B8', 5))
def sat(x, y, k=1, rot=-18): return G(x, y, k, R(-26, -34, 52, 68, GOLD, 8) + ''.join(R(a, -22, 100, 44, '#7FB3FF', 3) + L(f'M{a+33} -22 v44 M{a+66} -22 v44 M{a} 0 h100', '#2747C7', 3) for a in (-140, 40)) + L('M-40 0 H40', '#C9D2E8', 6) + L('M0 34 v16', '#C9D2E8', 6) + p('M-22 48 Q0 74 22 48Z', '#fff'), rot=rot)
def furnace(x, y, k=1): return G(x, y, k, poly([(-60, 0), (-40, -150), (40, -150), (60, 0)], '#8A3B2A') + ''.join(L(f'M-58 {b} H58', '#5E2418', 3) for b in range(-130, 0, 26)) + p('M-22 0 V-36 Q0 -62 22 -36 V0Z', '#FFB347') + p('M-30 -150 Q-44 -200 -8 -226 Q-10 -196 14 -210 Q42 -190 30 -150Z', '#FF7A3C') + p('M-14 -150 Q-20 -180 4 -194 Q20 -174 14 -150Z', '#FFE08A'))
def crowd(y, f, n=16, seed=1, k=1): r = random.Random(seed); return ''.join(G(int(i * 1000 / n + r.randint(0, 30)), y + r.randint(-8, 8), k, c(0, -58, 20, f) + p('M-32 0 Q-32 -40 0 -40 Q32 -40 32 0Z', f)) for i in range(n + 1))
