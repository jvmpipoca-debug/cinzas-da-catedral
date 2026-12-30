"""Imagem 07 (fundo quadriculado): remove o quadriculado (claro, baixa saturacao,
conectado as bordas) gerando transparencia real. Amplia a biblioteca, nao substitui."""
import os
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter
from scipy import ndimage
RAIZ = os.path.dirname(os.path.abspath(__file__))
IMG7 = os.path.expanduser("~/workspace/user/media_library/image/47/47005bd802c0e86cbd5fbbb305c69b56661ee1e04d0832f1117c4ccd710922cb.jpg")
im = Image.open(IMG7).convert("RGB")
print("img07", im.size)

def remover_quadriculado(crop):
    a = np.asarray(crop).astype(int)
    claro = (a.min(axis=2) > 140) & ((a.max(axis=2) - a.min(axis=2)) < 42)
    rotulos, n = ndimage.label(claro)
    bordas = set(np.unique(np.concatenate([rotulos[0], rotulos[-1], rotulos[:, 0], rotulos[:, -1]]))) - {0}
    fundo = np.isin(rotulos, list(bordas)) if bordas else np.zeros(claro.shape, bool)
    alpha = np.where(fundo, 0, 255).astype(np.uint8)
    alpha = np.asarray(Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(0.7)))
    out = crop.convert("RGBA"); out.putalpha(Image.fromarray(alpha)); return out

def sprite(caixa, rel, altura):
    crop = remover_quadriculado(im.crop(caixa))
    bbox = crop.getchannel("A").getbbox()
    if bbox: crop = crop.crop(bbox)
    escala = altura / crop.height
    crop = crop.resize((max(1, round(crop.width * escala)), altura), Image.LANCZOS)
    crop = ImageEnhance.Color(crop).enhance(1.06)
    crop = ImageEnhance.Contrast(crop).enhance(1.04)
    caminho = os.path.join(RAIZ, rel); os.makedirs(os.path.dirname(caminho), exist_ok=True)
    crop.save(caminho); print(rel, crop.size)

W, H = im.size
sx, sy = W / 1600.0, H / 900.0
def C(x0, y0, x1, y1): return (round(x0*sx), round(y0*sy), round(x1*sx), round(y1*sy))
sprite(C(1448, 688, 1492, 756), "assets/props/trono.png", 300)
sprite(C(1492, 688, 1532, 756), "assets/props/barril.png", 240)
sprite(C(1448, 838, 1496, 892), "assets/props/bau_img07.png", 220)
sprite(C(932, 612, 992, 700), "assets/effects/portal_oval.png", 280)
sprite(C(1180, 612, 1420, 652), "assets/effects/sangue_chao.png", 120)
sprite(C(1438, 408, 1596, 612), "assets/bosses/rei_img07.png", 560)
sprite(C(1212, 462, 1332, 540), "assets/enemies/demonio_img07.png", 300)
sprite(C(8, 738, 172, 892), "assets/portraits/elias_retrato_img07.png", 340)
sprite(C(1352, 742, 1402, 838), "assets/environments/cemetery/estandarte_img07.png", 380)
print("img07 ok")
