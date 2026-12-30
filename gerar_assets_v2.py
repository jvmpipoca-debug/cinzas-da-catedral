#!/usr/bin/env python3
"""Evolucao artistica: repinta camadas do Cemiterio com textura/volume.
Tecnica: ruido de valor em multiplas escalas + fiadas de pedra com sombreamento
por bloco + speckle/rachaduras/musgo + gradientes de luz + vinheta.
Arte original procedural, identidade lua/osso/ambar, vinho em acentos."""
import os, random, math
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance, ImageChops

ROOT = os.path.expanduser('~/workspace/cinzas_nextgen/projeto/assets')
W, H = 3840, 1080

def lerp(a, b, t): return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))
def grad(w, h, top, bot):
    im = Image.new('RGB', (w, h)); d = ImageDraw.Draw(im)
    for y in range(h): d.line([(0, y), (w, y)], fill=lerp(top, bot, y / h))
    return im

def ruido(w, h, seed, escalas=(8, 24, 64, 160)):
    """Ruido de valor fractal em tons de cinza (0..255)."""
    rnd = random.Random(seed)
    acc = Image.new('L', (w, h), 128)
    peso_total = 0
    for i, e in enumerate(escalas):
        gw, gh = max(2, w // e), max(2, h // e)
        g = Image.new('L', (gw, gh))
        g.putdata([rnd.randint(0, 255) for _ in range(gw * gh)])
        g = g.resize((w, h), Image.BICUBIC)
        peso = 1.0 / (i + 1)
        acc = Image.blend(acc, g, peso / (peso_total + peso) if peso_total else 1.0)
        peso_total += peso
    return acc

def texturizar(im, seed=1, forca=0.34, contraste=1.0):
    """Aplica ruido fractal como modulacao de valor (pintura, nao vetor)."""
    if im.mode != 'RGBA': im = im.convert('RGBA')
    n = ruido(im.width, im.height, seed)
    n = ImageEnhance.Contrast(n).enhance(contraste)
    # mistura: cor * (1-forca + forca*n/128)
    rgb = im.convert('RGB')
    fator = n.point(lambda v: int(255 * (1 - forca + forca * v / 128.0)))
    rgb = ImageChops.multiply(rgb, Image.merge('RGB', (fator, fator, fator)))
    out = rgb.convert('RGBA'); out.putalpha(im.split()[3])
    return out

def speckle(im, seed, qtd, cores, area=None, tam=(1, 3)):
    rnd = random.Random(seed); d = ImageDraw.Draw(im, 'RGBA')
    x0, y0, x1, y1 = area or (0, 0, im.width, im.height)
    for _ in range(qtd):
        x, y = rnd.randint(x0, x1), rnd.randint(y0, y1)
        s = rnd.randint(*tam)
        d.ellipse([x, y, x + s, y + s], fill=rnd.choice(cores))
    return im

def glow(im, cx, cy, r, color, alpha=110):
    ov = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(ov)
    for i in range(r, 0, -8):
        d.ellipse([cx - i, cy - i, cx + i, cy + i], fill=color + (int(alpha * (1 - i / r)),))
    im.alpha_composite(ov.filter(ImageFilter.GaussianBlur(22)))

def pedra(im, box, base, dark, light, rows=8, seed=1, bw=64):
    """Fiadas de cantaria: cada bloco com tom proprio, bisel de luz, sombra
    inferior, speckle, rachadura ocasional e musgo na base."""
    rnd = random.Random(seed); d = ImageDraw.Draw(im, 'RGBA')
    x0, y0, x1, y1 = box; rh = (y1 - y0) / rows
    for r in range(rows):
        yy = y0 + r * rh; off = (r % 2) * (bw // 2)
        for x in range(int(x0) - bw, int(x1) + bw, bw):
            bx = x + off
            tom = rnd.random()
            c = lerp(base, dark, tom * 0.75)
            if rnd.random() < 0.12: c = lerp(c, (86, 78, 92), 0.5)  # bloco trocado
            d.rectangle([bx + 2, yy + 2, bx + bw - 2, yy + rh - 2], fill=c + (255,))
            d.line([(bx + 3, yy + 3), (bx + bw - 3, yy + 3)], fill=light + (150,), width=3)
            d.line([(bx + 3, yy + 3), (bx + 3, yy + rh - 3)], fill=light + (90,), width=2)
            d.line([(bx + 3, yy + rh - 3), (bx + bw - 3, yy + rh - 3)], fill=dark + (220,), width=3)
            d.line([(bx + bw - 3, yy + 3), (bx + bw - 3, yy + rh - 3)], fill=dark + (180,), width=2)
            for _ in range(14):
                px, py = rnd.randint(bx + 4, bx + bw - 5), rnd.randint(int(yy) + 4, int(yy + rh) - 5)
                d.point((px, py), fill=(dark if rnd.random() < 0.6 else light) + (140,))
            if rnd.random() < 0.16:  # rachadura
                cx, cy = bx + rnd.randint(4, max(5, bw - 4)), yy + 4
                for _ in range(4):
                    nx, ny = cx + rnd.randint(-9, 9), cy + rh / 4
                    d.line([(cx, cy), (nx, ny)], fill=dark + (210,), width=2); cx, cy = nx, ny
            if r >= rows - 2 and rnd.random() < 0.5:  # musgo
                for _ in range(8):
                    mx, my = rnd.randint(bx + 3, bx + bw - 12), rnd.randint(int(yy + rh * 0.5), int(yy + rh) - 6)
                    d.ellipse([mx, my, mx + rnd.randint(6, 16), my + 5], fill=(46, 78, 54, 130))

def vitral(d, x, y, w, h, cor_a, cor_b, frame):
    """Janela ogival com tracararia: vidros coloridos com variacao por celula."""
    rnd = random.Random(int(x + y))
    d.polygon([(x - w//2, y), (x - w//2, y - h + w//2), (x, y - h), (x + w//2, y - h + w//2), (x + w//2, y)],
              fill=cor_b, outline=frame, width=5)
    cols, rows = 3, 6
    for i in range(cols):
        for j in range(rows):
            cx = x - w//2 + (i + 0.5) * w / cols
            cy = y - (j + 0.5) * h / rows
            if cy < y - h + w * 0.75 and abs(cx - x) > w * 0.22: continue
            c = lerp(cor_a, cor_b, rnd.random())
            d.rectangle([cx - w/cols/2 + 2, cy - h/rows/2 + 2, cx + w/cols/2 - 2, cy + h/rows/2 - 2], fill=c + (255,))
    d.line([(x, y - h + 4), (x, y)], fill=frame, width=4)
    for j in range(1, rows):
        yy = y - j * h / rows
        d.line([(x - w//2 + 3, yy), (x + w//2 - 3, yy)], fill=frame, width=3)
    d.ellipse([x - w*0.2, y - h*0.86, x + w*0.2, y - h*0.86 + w*0.4], outline=frame, width=4)

def pinaculo(d, x, y, w, h, col, rim):
    d.polygon([(x - w//2, y), (x, y - h), (x + w//2, y)], fill=col)
    d.line([(x, y - h), (x + w//2, y)], fill=rim, width=3)
    for i in range(1, 5):  # crockets
        t = i / 5
        d.line([(x + w//2 * t, y - h + h * t), (x + w//2 * t + 12, y - h + h * t - 14)], fill=rim, width=3)
        d.line([(x - w//2 * t, y - h + h * t), (x - w//2 * t - 12, y - h + h * t - 14)], fill=col, width=3)
    d.line([(x, y - h), (x, y - h - 30)], fill=rim, width=4)
    d.line([(x - 11, y - h - 20), (x + 11, y - h - 20)], fill=rim, width=4)

def torre(im, x, y, w, h, col, dark, light, win_a, win_b, seed):
    d = ImageDraw.Draw(im, 'RGBA')
    pedra(im, (x - w//2, y - h, x + w//2, y), col, dark, light, rows=max(6, h // 64), seed=seed, bw=56)
    d = ImageDraw.Draw(im, 'RGBA')
    # sombra lateral esquerda / rim frio direito
    sombra = Image.new('RGBA', im.size, (0, 0, 0, 0)); sd = ImageDraw.Draw(sombra)
    sd.rectangle([x - w//2, y - h, x - w//6, y], fill=(8, 8, 22, 110))
    im.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(16)))
    d = ImageDraw.Draw(im, 'RGBA')
    d.line([(x + w//2 - 2, y - h), (x + w//2 - 2, y)], fill=light + (230,), width=4)
    pinaculo(d, x, y - h, w + 26, int(h * 0.34), lerp(col, dark, 0.35) + (255,), light + (255,))
    for i in range(3):
        wy = y - h + 70 + i * (h // 4)
        vitral(d, x, wy + 60, 44, 120, win_a, win_b, dark + (255,))

# ============ CEU / LUA ============
sky = grad(W, H, (24, 26, 58), (84, 54, 102)).convert('RGBA')
sky = texturizar(sky, seed=3, forca=0.22)
d = ImageDraw.Draw(sky, 'RGBA'); rnd = random.Random(7)
for _ in range(900):
    x, y = rnd.randint(0, W), rnd.randint(0, 640); s = rnd.choice([1, 1, 2, 2, 3])
    d.ellipse([x, y, x + s, y + s], fill=(232, 234, 255, rnd.randint(60, 225)))
glow(sky, 900, 240, 340, (186, 198, 242), 95)
d = ImageDraw.Draw(sky, 'RGBA')
lua = Image.new('RGBA', (260, 260), (0, 0, 0, 0)); ld = ImageDraw.Draw(lua)
ld.ellipse([10, 10, 250, 250], fill=(228, 230, 240, 255))
for _ in range(70):
    x, y = rnd.randint(30, 230), rnd.randint(30, 230); r = rnd.randint(4, 30)
    if (x - 130) ** 2 + (y - 130) ** 2 < 112 ** 2:
        ld.ellipse([x - r, y - r, x + r, y + r], fill=(200, 202, 220, 255))
lua = texturizar(lua, seed=9, forca=0.3)
# terminador: sombra suave no limbo inferior direito
term = Image.new('RGBA', (260, 260), (0, 0, 0, 0)); td = ImageDraw.Draw(term)
td.ellipse([70, 60, 300, 290], fill=(70, 72, 110, 90))
lua.alpha_composite(term.filter(ImageFilter.GaussianBlur(26)))
sky.alpha_composite(lua, (770, 110))
nuv = Image.new('RGBA', (W, H), (0, 0, 0, 0)); nd = ImageDraw.Draw(nuv)
for i in range(30):
    cx, cy = rnd.randint(0, W), rnd.randint(50, 460)
    for j in range(8):
        rx, ry = rnd.randint(80, 200), rnd.randint(10, 26)
        nd.ellipse([cx - rx + j * 46, cy - ry, cx + rx + j * 46, cy + ry], fill=(46, 42, 88, 56))
sky.alpha_composite(nuv.filter(ImageFilter.GaussianBlur(11)))
# faixa de nevoa luminosa no horizonte (silhuetas leem contra ela)
faixa = Image.new('RGBA', (W, H), (0, 0, 0, 0)); fd = ImageDraw.Draw(faixa)
fd.rectangle([0, 700, W, 1010], fill=(150, 152, 196, 52))
sky.alpha_composite(faixa.filter(ImageFilter.GaussianBlur(60)))
sky.save(f'{ROOT}/backgrounds/ceu_lua.png')

# ============ CATEDRAL DISTANTE (texturizada) ============
far = Image.new('RGBA', (W, H), (0, 0, 0, 0))
COL = (44, 42, 74); DARK = (18, 17, 36); LIGHT = (128, 132, 182)
WIN_A = (255, 186, 96); WIN_B = (146, 96, 60); WIN2_A = (168, 186, 255); WIN2_B = (80, 96, 170)
base = 980
for cx, s, seed in [(1500, 1.0, 21), (3050, 0.72, 22), (420, 0.55, 23)]:
    pedra(far, (cx - 330*s, base - 430*s, cx + 330*s, base), COL, DARK, LIGHT, rows=8, seed=seed, bw=int(64*s) or 32)
    d = ImageDraw.Draw(far, 'RGBA')
    torre(far, cx - 300*s, base, int(112*s), int(620*s), COL, DARK, LIGHT, WIN2_A, WIN2_B, seed + 1)
    torre(far, cx + 300*s, base, int(112*s), int(620*s), COL, DARK, LIGHT, WIN2_A, WIN2_B, seed + 2)
    torre(far, cx, base, int(176*s), int(760*s), lerp(COL, LIGHT, 0.12), DARK, LIGHT, WIN_A, WIN_B, seed + 3)
    d = ImageDraw.Draw(far, 'RGBA')
    pinaculo(d, cx - 165*s, base - 430*s, int(92*s), int(215*s), lerp(COL, DARK, 0.3) + (255,), LIGHT + (255,))
    pinaculo(d, cx + 165*s, base - 430*s, int(92*s), int(215*s), lerp(COL, DARK, 0.3) + (255,), LIGHT + (255,))
    for sx in (-1, 1):  # contrafortes + arcos botantes com volume
        for i in range(3):
            bx = cx + sx * (196 + i * 64) * s
            pedra(far, (bx - 17*s, base - 335*s, bx + 17*s, base), COL, DARK, LIGHT, rows=6, seed=seed + i, bw=int(34*s) or 20)
            d = ImageDraw.Draw(far, 'RGBA')
            pts = [(bx, base - 330*s), (bx - sx*40*s, base - 420*s), (cx + sx*150*s, base - 478*s)]
            d.line(pts, fill=lerp(COL, LIGHT, 0.18) + (255,), width=max(3, int(15*s)))
            d.line([(p[0], p[1] - 5*s) for p in pts], fill=LIGHT + (200,), width=2)
    # rosacea com tracararia e vidros
    rx, ry, rr = cx, base - 525*s, 88*s
    glow(far, int(rx), int(ry), int(165*s), (255, 172, 92), 78)
    d = ImageDraw.Draw(far, 'RGBA'); rnd2 = random.Random(seed)
    d.ellipse([rx - rr, ry - rr, rx + rr, ry + rr], fill=(64, 40, 80, 255), outline=LIGHT + (255,), width=6)
    for a in range(12):
        ang = a * math.pi / 6
        px, py = rx + rr * 0.63 * math.cos(ang), ry + rr * 0.63 * math.sin(ang)
        c = lerp(WIN_A, WIN_B, rnd2.random()) if a % 2 else lerp(WIN2_A, WIN2_B, rnd2.random())
        d.ellipse([px - 15*s, py - 15*s, px + 15*s, py + 15*s], fill=c + (255,), outline=DARK + (255,), width=2)
        d.line([(rx, ry), (rx + rr * math.cos(ang), ry + rr * math.sin(ang))], fill=LIGHT + (255,), width=3)
    d.ellipse([rx - 21*s, ry - 21*s, rx + 21*s, ry + 21*s], fill=WIN_A + (255,), outline=DARK + (255,), width=2)
    d.ellipse([rx - rr*0.82, ry - rr*0.82, rx + rr*0.82, ry + rr*0.82], outline=LIGHT + (220,), width=3)
    for i in range(-2, 3):
        if i == 0: continue
        vitral(d, cx + i * 122*s, base - 56*s, int(58*s), int(215*s), WIN_A, WIN_B, DARK + (255,))
    vitral(d, cx, base, int(116*s), int(248*s), (255, 204, 122), WIN_B, DARK + (255,))
# colina com cruzes e lapides distantes
d = ImageDraw.Draw(far, 'RGBA')
for x in range(0, W, 110):
    hgt = 56 + ((x * 37) % 74)
    d.rectangle([x, base - hgt, x + 112, base + 100], fill=(30, 30, 58, 255))
    if x % 330 == 0:
        d.line([(x + 55, base - hgt - 56), (x + 55, base - hgt)], fill=(24, 24, 48, 255), width=8)
        d.line([(x + 36, base - hgt - 40), (x + 74, base - hgt - 40)], fill=(24, 24, 48, 255), width=8)
far = texturizar(far, seed=31, forca=0.3)
far.save(f'{ROOT}/backgrounds/catedral_distante.png')

# ============ PLANO MEDIO ============
mid = Image.new('RGBA', (W, H), (0, 0, 0, 0))
STONE = (72, 70, 96); DARK = (24, 22, 40); LIGHT = (156, 158, 190)

def mausoleu(im, cx, base, w, h, seed):
    pedra(im, (cx - w//2, base - h, cx + w//2, base), STONE, DARK, LIGHT, rows=8, seed=seed)
    d = ImageDraw.Draw(im, 'RGBA')
    # frontao com telhas
    d.polygon([(cx - w//2 - 30, base - h), (cx, base - h - 128), (cx + w//2 + 30, base - h)],
              fill=(56, 54, 84, 255), outline=LIGHT + (255,), width=3)
    rnd = random.Random(seed)
    for i in range(9):
        t = i / 8
        d.line([(cx - w//2 - 30 + (w + 60) * t / 2, base - h - 128 * t), (cx - w//2 + (w) * t / 2, base - h)], fill=DARK + (160,), width=2)
        d.line([(cx + w//2 + 30 - (w + 60) * t / 2, base - h - 128 * t), (cx + w//2 - (w) * t / 2, base - h)], fill=LIGHT + (120,), width=2)
    d.line([(cx, base - h - 128), (cx, base - h - 180)], fill=LIGHT + (255,), width=6)
    d.line([(cx - 20, base - h - 160), (cx + 20, base - h - 160)], fill=LIGHT + (255,), width=6)
    for sx in (-1, 1):  # colunas com capitel e caneluras + urnas
        x = cx + sx * (w//2 - 38)
        d.rectangle([x - 17, base - h + 20, x + 17, base], fill=(76, 74, 102, 255), outline=DARK + (255,), width=2)
        for k in range(-1, 2):
            d.line([(x + k * 9, base - h + 26), (x + k * 9, base - 8)], fill=DARK + (150,), width=2)
        d.rectangle([x - 25, base - h + 2, x + 25, base - h + 24], fill=(108, 106, 138, 255), outline=DARK + (255,), width=2)
        ux = cx + sx * (w//2 + 6)
        d.polygon([(ux - 20, base - 96), (ux + 20, base - 96), (ux + 12, base - 30), (ux - 12, base - 30)], fill=(96, 94, 124, 255), outline=DARK + (255,))
        d.ellipse([ux - 22, base - 112, ux + 22, base - 88], fill=(118, 116, 148, 255))
    glow(im, cx, base - 96, 150, (255, 174, 92), 86)
    d = ImageDraw.Draw(im, 'RGBA')
    vitral(d, cx, base, 118, 262, (255, 194, 104), (150, 96, 54), (28, 26, 46, 255))
    d.rectangle([cx - 48, base - 62, cx + 48, base], fill=(22, 18, 32, 255))
    for i in range(5):
        d.line([(cx - 48 + i * 24, base - 62), (cx - 48 + i * 24, base)], fill=(128, 124, 150, 255), width=3)
    # hera subindo pelas paredes
    rnd = random.Random(seed + 7)
    for sx in (-1, 1):
        x = cx + sx * (w//2 - 70)
        for i in range(46):
            y = base - i * (h / 52) + rnd.randint(-8, 8)
            xx = x + rnd.randint(-26, 26) + sx * i * 0.6
            r = rnd.randint(5, 13)
            d.ellipse([xx - r, y - r // 2, xx + r, y + r // 2], fill=rnd.choice([(40, 72, 48, 200), (52, 88, 56, 190), (34, 60, 44, 210)]))

def anjo(im, cx, base, s=1.0):
    pedra(im, (cx - 96*s, base - 156*s, cx + 96*s, base), (104, 102, 128), DARK, LIGHT, rows=4, seed=9, bw=int(64*s))
    d = ImageDraw.Draw(im, 'RGBA')
    d.rectangle([cx - 118*s, base - 178*s, cx + 118*s, base - 146*s], fill=(122, 120, 150, 255), outline=DARK + (255,), width=3)
    d.line([(cx - 118*s, base - 176*s), (cx + 118*s, base - 176*s)], fill=(220, 224, 244, 255), width=3)
    corpo = (126, 126, 156); sombra_c = (70, 70, 100); rim = (226, 230, 250)
    for sx in (-1, 1):  # asas: camadas de penas com escamas
        for camada in range(3):
            pts = [(cx + sx * 22*s, base - (250 + camada * 60)*s)]
            for i in range(13):
                t = i / 12
                pts.append((cx + sx * (38 + (238 - camada * 44) * math.sin(t * 2.15)) * s,
                            base - (338 + camada * 46 + 252 * t - 92 * t * t) * s))
            pts.append((cx + sx * 28*s, base - (478 - camada * 30)*s))
            cor = lerp(sombra_c, corpo, camada * 0.32)
            d.polygon(pts, fill=cor + (255,), outline=DARK + (255,))
            for i in range(9):  # penas
                t = i / 8
                ex = cx + sx * (58 + (205 - camada * 40) * math.sin(t * 2.15)) * s
                ey = base - (352 + camada * 46 + 238 * t - 88 * t * t) * s
                d.line([(cx + sx * 30*s, base - (428 - camada * 24)*s), (ex, ey)], fill=DARK + (165,), width=3)
                d.arc([ex - 16*s, ey - 10*s, ex + 16*s, ey + 16*s], 0, 180, fill=rim + (120,), width=2)
    # manto com dobras sombreadas (volume)
    d.polygon([(cx - 56*s, base - 164*s), (cx - 36*s, base - 438*s), (cx + 36*s, base - 438*s), (cx + 62*s, base - 164*s)],
              fill=corpo + (255,), outline=DARK + (255,))
    for i in range(7):
        x = cx + (-42 + i * 14) * s
        d.line([(x, base - 408*s), (x + 9*s, base - 178*s)], fill=sombra_c + (255,), width=5)
        d.line([(x + 5*s, base - 408*s), (x + 13*s, base - 178*s)], fill=rim + (110,), width=2)
    # faixa diagonal do manto
    d.line([(cx - 34*s, base - 400*s), (cx + 44*s, base - 268*s)], fill=sombra_c + (255,), width=int(16*s))
    d.line([(cx - 34*s, base - 412*s), (cx + 44*s, base - 280*s)], fill=rim + (140,), width=3)
    d.ellipse([cx - 28*s, base - 502*s, cx + 28*s, base - 436*s], fill=corpo + (255,), outline=DARK + (255,))
    d.arc([cx - 32*s, base - 512*s, cx + 32*s, base - 438*s], 180, 360, fill=sombra_c + (255,), width=int(10*s))
    d.line([(cx + 14*s, base - 472*s), (cx + 14*s, base - 452*s)], fill=sombra_c + (255,), width=3)  # rosto velado
    d.line([(cx + 32*s, base - 396*s), (cx + 90*s, base - 304*s)], fill=corpo + (255,), width=int(18*s))
    d.line([(cx + 90*s, base - 304*s), (cx + 90*s, base - 152*s)], fill=rim + (255,), width=7)  # espada invertida
    d.line([(cx + 64*s, base - 296*s), (cx + 116*s, base - 296*s)], fill=(216, 190, 130, 255), width=7)
    d.polygon([(cx + 90*s, base - 138*s), (cx + 81*s, base - 170*s), (cx + 99*s, base - 170*s)], fill=rim + (255,))

def estatua_encapuzada(im, cx, base, s=1.0):
    pedra(im, (cx - 70*s, base - 90*s, cx + 70*s, base), (98, 96, 122), DARK, LIGHT, rows=3, seed=int(cx), bw=int(56*s))
    d = ImageDraw.Draw(im, 'RGBA')
    manto = (88, 86, 116); som = (52, 50, 78); rim = (206, 210, 234)
    d.polygon([(cx - 58*s, base - 84*s), (cx - 40*s, base - 330*s), (cx + 40*s, base - 330*s), (cx + 62*s, base - 84*s)],
              fill=manto + (255,), outline=DARK + (255,))
    for i in range(6):
        x = cx + (-38 + i * 15) * s
        d.line([(x, base - 310*s), (x + 7*s, base - 96*s)], fill=som + (255,), width=5)
    d.ellipse([cx - 34*s, base - 404*s, cx + 34*s, base - 322*s], fill=manto + (255,), outline=DARK + (255,))
    d.ellipse([cx - 22*s, base - 390*s, cx + 22*s, base - 330*s], fill=(16, 14, 28, 255))  # capuz vazio
    d.line([(cx + 40*s, base - 330*s), (cx + 60*s, base - 90*s)], fill=rim + (160,), width=3)
    d.line([(cx, base - 300*s), (cx, base - 180*s)], fill=(216, 190, 130, 255), width=5)  # cruz dourada
    d.line([(cx - 22*s, base - 268*s), (cx + 22*s, base - 268*s)], fill=(216, 190, 130, 255), width=5)

def arvore_morta(im, x, base, h, seed):
    rnd = random.Random(seed); d = ImageDraw.Draw(im, 'RGBA')
    col = (28, 23, 38, 255); rim = (110, 104, 138, 170)
    def galho(x, y, ang, comp, larg, prof):
        if prof == 0 or comp < 16: return
        x2, y2 = x + comp * math.cos(ang), y - comp * math.sin(ang)
        d.line([(x, y), (x2, y2)], fill=col, width=max(1, int(larg)))
        d.line([(x + 2, y), (x2 + 2, y2)], fill=rim, width=1)
        galho(x2, y2, ang + rnd.uniform(0.22, 0.58), comp * 0.73, larg * 0.65, prof - 1)
        galho(x2, y2, ang - rnd.uniform(0.22, 0.58), comp * 0.73, larg * 0.65, prof - 1)
        if prof == 2 and rnd.random() < 0.4:  # corvo pousado
            corvo(d, x2, y2 - 12, rnd.choice([-1, 1]), 0.8)
    d.polygon([(x - 30, base), (x - 11, base - h * 0.46), (x + 12, base - h * 0.46), (x + 34, base)], fill=col)
    for i in range(5):  # raizes
        d.line([(x, base - 6), (x + (i - 2) * 34, base + 4)], fill=col, width=7)
    galho(x, base - h * 0.44, math.pi / 2, h * 0.35, 16, 6)

def corvo(d, x, y, dir=1, s=1.0):
    col = (14, 13, 24, 255); rim = (120, 124, 170, 200)
    d.ellipse([x - 22*s, y - 13*s, x + 20*s, y + 11*s], fill=col)
    d.ellipse([x + dir * 14*s - 10*s, y - 24*s, x + dir * 14*s + 10*s, y - 6*s], fill=col)
    d.polygon([(x + dir * 22*s, y - 18*s), (x + dir * 40*s, y - 13*s), (x + dir * 22*s, y - 9*s)], fill=(40, 36, 30, 255))
    d.polygon([(x - dir * 18*s, y), (x - dir * 46*s, y + 16*s), (x - dir * 14*s, y + 12*s)], fill=col)  # cauda
    d.arc([x - 16*s, y - 14*s, x + 16*s, y + 10*s], 200, 340, fill=rim, width=2)  # asa
    d.ellipse([x + dir * 16*s - 2, y - 19*s, x + dir * 16*s + 2, y - 15*s], fill=(255, 190, 90, 255))

def grade(im, x0, x1, base):
    d = ImageDraw.Draw(im, 'RGBA'); col = (18, 18, 30, 255); rim = (120, 122, 156, 190)
    d.line([(x0, base - 96), (x1, base - 96)], fill=col, width=7)
    d.line([(x0, base - 94), (x1, base - 94)], fill=rim, width=2)
    d.line([(x0, base - 32), (x1, base - 32)], fill=col, width=6)
    for x in range(x0, x1, 34):
        d.line([(x, base), (x, base - 122)], fill=col, width=5)
        d.line([(x + 2, base), (x + 2, base - 120)], fill=rim, width=1)
        d.polygon([(x - 7, base - 122), (x, base - 148), (x + 7, base - 122)], fill=col)
        d.ellipse([x - 5, base - 70, x + 5, base - 60], outline=col, width=3)
    for x in range(x0, x1, 340):
        pedra(im, (x - 26, base - 178, x + 26, base), STONE, DARK, LIGHT, rows=5, seed=x, bw=52)
        d = ImageDraw.Draw(im, 'RGBA')
        d.polygon([(x - 34, base - 178), (x, base - 224), (x + 34, base - 178)], fill=(70, 68, 96, 255), outline=LIGHT + (255,), width=2)
        d.ellipse([x - 9, base - 248, x + 9, base - 222], fill=(110, 108, 140, 255))  # urna no pilar

def lapide(im, x, base, s, seed):
    rnd = random.Random(seed)
    pedra(im, (x - 44*s, base - 120*s, x + 44*s, base), (112, 110, 136), DARK, LIGHT, rows=4, seed=seed, bw=int(58*s))
    d = ImageDraw.Draw(im, 'RGBA')
    d.arc([x - 44*s, base - 164*s, x + 44*s, base - 76*s], 180, 360, fill=(112, 110, 136, 255), width=int(44*s))
    d.line([(x, base - 202*s), (x, base - 142*s)], fill=LIGHT + (255,), width=6)
    d.line([(x - 18*s, base - 184*s), (x + 18*s, base - 184*s)], fill=LIGHT + (255,), width=6)
    for i in range(4):  # inscricoes desgastadas
        wdt = rnd.randint(int(30*s), int(62*s))
        d.line([(x - wdt // 2, base - (98 - i * 20)*s), (x + wdt // 2, base - (98 - i * 20)*s)], fill=DARK + (190,), width=3)
    for _ in range(10):  # musgo
        mx, my = x + rnd.randint(int(-40*s), int(30*s)), base - rnd.randint(2, int(40*s))
        d.ellipse([mx, my, mx + rnd.randint(6, 16), my + 5], fill=(46, 78, 54, 140))

mausoleu(mid, 620, 980, 440, 368, 3)
anjo(mid, 1420, 980, 1.08)
mausoleu(mid, 2350, 980, 510, 418, 5)
anjo(mid, 3350, 980, 0.88)
estatua_encapuzada(mid, 1780, 980, 0.95)
estatua_encapuzada(mid, 2980, 980, 0.8)
arvore_morta(mid, 1050, 980, 580, 11); arvore_morta(mid, 2050, 980, 660, 12)
arvore_morta(mid, 2880, 980, 540, 13); arvore_morta(mid, 120, 980, 620, 14)
grade(mid, 0, 400, 980); grade(mid, 900, 1220, 980); grade(mid, 1620, 1960, 980)
grade(mid, 2640, 2900, 980); grade(mid, 3560, 3840, 980)
for i, x in enumerate(range(200, 3800, 235)):
    if i % 3: lapide(mid, x + ((i * 53) % 70), 980, 0.82 + ((i * 29) % 40) / 100, i)
d = ImageDraw.Draw(mid, 'RGBA')
for (x, y, dir) in [(760, 300, 1), (830, 262, 1), (2620, 210, -1), (2700, 248, -1), (3560, 330, 1)]:
    corvo(d, x, y, dir, 0.9)  # corvos em voo (silhueta)
mid = texturizar(mid, seed=41, forca=0.3)
mid.save(f'{ROOT}/backgrounds/plano_medio.png')

# ============ CHAO ============
g = Image.new('RGBA', (960, 300), (0, 0, 0, 0))
pedra(g, (0, 44, 960, 300), (74, 72, 100), DARK, LIGHT, rows=5, seed=21, bw=120)
d = ImageDraw.Draw(g, 'RGBA')
for x in range(0, 960, 120):  # lajes do piso com bisel e desgaste
    tom = random.Random(x).random()
    c = lerp((92, 90, 120), (64, 62, 88), tom)
    d.rectangle([x + 2, 2, x + 118, 46], fill=c + (255,), outline=DARK + (255,), width=3)
    d.line([(x + 4, 5), (x + 116, 5)], fill=(214, 216, 238, 255), width=3)
    d.line([(x + 4, 43), (x + 116, 43)], fill=DARK + (230,), width=3)
g = texturizar(g, seed=51, forca=0.32)
speckle(g, 52, 700, [(30, 28, 48, 150), (170, 172, 200, 120), (52, 84, 58, 130)], area=(0, 0, 959, 120))
g.save(f'{ROOT}/backgrounds/chao.png')

# ============ PRIMEIRO PLANO (pilares/cortinas da arena) ============
fg = Image.new('RGBA', (W, H), (0, 0, 0, 0))
for x in (30, 3810):
    pedra(fg, (x - 60, 300, x + 60, 1080), (40, 38, 62), (10, 10, 22), (110, 112, 152), rows=12, seed=x, bw=120)
d = ImageDraw.Draw(fg, 'RGBA'); col = (12, 11, 24, 240)
for x in range(0, W, 520):  # cruzes e lapides proximas desfocadas
    d.rectangle([x, 1024, x + 300, 1080], fill=col)
    d.line([(x + 150, 1024), (x + 150, 936)], fill=col, width=12)
    d.line([(x + 116, 968), (x + 184, 968)], fill=col, width=12)
fg = texturizar(fg, seed=61, forca=0.3)
fg = fg.filter(ImageFilter.GaussianBlur(2))
fg.save(f'{ROOT}/backgrounds/primeiro_plano.png')

# ============ PROPS novos: corvo, vela, estandarte ============
im = Image.new('RGBA', (160, 110), (0, 0, 0, 0)); d = ImageDraw.Draw(im, 'RGBA')
corvo(d, 80, 62, 1, 1.5)
im.save(f'{ROOT}/props/corvo.png')

im = Image.new('RGBA', (90, 190), (0, 0, 0, 0)); d = ImageDraw.Draw(im, 'RGBA')
glow(im, 45, 42, 66, (255, 184, 96), 120); d = ImageDraw.Draw(im, 'RGBA')
d.rectangle([30, 66, 60, 186], fill=(236, 230, 214, 255), outline=(150, 140, 120, 255), width=2)
for i in range(4):
    x = 32 + i * 8
    d.line([(x, 70), (x, 120 + i * 14)], fill=(214, 206, 188, 255), width=4)  # cera escorrendo
d.ellipse([36, 26, 54, 68], fill=(255, 214, 130, 255))
d.ellipse([41, 38, 49, 62], fill=(255, 246, 220, 255))
im.save(f'{ROOT}/props/vela.png')

im = Image.new('RGBA', (200, 420), (0, 0, 0, 0)); d = ImageDraw.Draw(im, 'RGBA')
d.rectangle([0, 0, 200, 14], fill=(52, 44, 34, 255))
for i in range(10):  # tecido vinho com dobras
    x = i * 20
    tom = 0.55 + 0.45 * abs(math.sin(i * 1.35))
    c = lerp((64, 16, 26), (128, 34, 48), tom)
    d.rectangle([x, 14, x + 20, 380 - abs(i - 4.5) * 14], fill=c + (255,))
d.polygon([(0, 380), (100, 316), (200, 380), (200, 330), (100, 262), (0, 330)], fill=(84, 22, 34, 255))
d.line([(100, 90), (100, 240)], fill=(216, 190, 130, 255), width=9)  # cruz dourada bordada
d.line([(58, 140), (142, 140)], fill=(216, 190, 130, 255), width=9)
im = texturizar(im, seed=71, forca=0.26)
im.save(f'{ROOT}/props/estandarte.png')

# altar/lamparina/porta/bau: textura sobre os existentes
for nome, seed in [('altar.png', 81), ('lamparina.png', 82), ('porta_cripta.png', 83), ('bau.png', 84)]:
    p = f'{ROOT}/props/{nome}'
    im = Image.open(p).convert('RGBA')
    im = texturizar(im, seed=seed, forca=0.24)
    im = ImageEnhance.Color(im).enhance(1.08)
    im.save(p)

# sprites: realce moldado (saturacao/contraste/unsharp) sem trocar poses
import glob
for p in glob.glob(f'{ROOT}/sprites/*.png'):
    im = Image.open(p).convert('RGBA')
    rgb = ImageEnhance.Color(im.convert('RGB')).enhance(1.1)
    rgb = ImageEnhance.Contrast(rgb).enhance(1.06)
    out = rgb.convert('RGBA'); out.putalpha(im.split()[3])
    out = out.filter(ImageFilter.UnsharpMask(radius=2, percent=60, threshold=2))
    out.save(p)
print('OK v2')
