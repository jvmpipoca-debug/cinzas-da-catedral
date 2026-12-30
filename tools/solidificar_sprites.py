#!/usr/bin/env python3
"""Solidifica sprites de personagens: remove veu semi-transparente residual
da extracao (alpha mole = borrado/mole em cena), curva de alpha firme,
contraste/nitidez leves. Originais preservados no backup_pre_mobilidade.zip."""
from PIL import Image, ImageEnhance, ImageFilter
import glob, os
alvos = (glob.glob('assets/characters/elias/elias_*.png') +
         glob.glob('assets/enemies/*.png') + glob.glob('assets/bosses/*.png'))
for caminho in alvos:
    if 'spritesheet' in caminho:
        continue
    im = Image.open(caminho).convert('RGBA')
    r, g, b, a = im.split()
    a = a.point(lambda v: 0 if v < 72 else min(255, int((v - 72) * 255 / 140)))
    im = Image.merge('RGBA', (r, g, b, a))
    rgb = ImageEnhance.Contrast(im.convert('RGB')).enhance(1.07)
    rgb = ImageEnhance.Color(rgb).enhance(1.05).filter(ImageFilter.UnsharpMask(2, 68, 2))
    rgb.putalpha(a)
    rgb.save(caminho)
    print('solidificado', caminho)
