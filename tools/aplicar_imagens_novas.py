#!/usr/bin/env python3
"""Aplica as 6 imagens novas do Weverton (30/12/2026) separando elementos:
Elias (img6) quadros por estado, retrato/logo, Arcebispo (img1) estatua da
arena, efeitos (img6), cenario Cemiterio (img2) elemento distante.
Transparencia real por flood-fill do fundo escuro, base/pivo normalizados,
paleta estilizada comum. Nada de imagem inteira colada."""
import os
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageOps
from scipy import ndimage

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTES = os.path.expanduser("~/workspace/user/files")
IMG = {
    1: "4828_1_yzoq.png",
    2: "a_wide_detailed_pixel_art_hand_painted_2d_gothi_2_9ca8.png",
    3: "a_highly_detailed_dark_gothic_pixel_art_game_asse_3_cwvw.png",
    4: "a_composite_promotional_screenshot_montage_in_a_da_4_bcla.png",
    5: "a_dark_gothic_pixel_art_sprite_sheet_poster_in_the_5_ch8g.png",
    6: "a_widescreen_dark_gothic_pixel_art_character_shee_6_jelv.png",
}

def abrir(n):
    return Image.open(os.path.join(FONTES, IMG[n])).convert("RGBA")

def remover_fundo_escuro(im, limiar=42):
    arr = np.asarray(im).astype(np.int16)
    lum = arr[:, :, :3].max(axis=2)
    azulado = (arr[:, :, 2] > arr[:, :, 0] + 16) & (lum < 95)
    escuro = (lum < limiar) | azulado
    rot, n = ndimage.label(escuro)
    bordas = set(np.unique(np.concatenate([rot[0], rot[-1], rot[:, 0], rot[:, -1]]))) - {0}
    fundo = np.isin(rot, list(bordas))
    saida = np.asarray(im).copy()
    saida[fundo, 3] = 0
    # maior componente restante
    mask = saida[:, :, 3] > 40
    rot2, n2 = ndimage.label(mask)
    if n2 > 1:
        tam = ndimage.sum(mask, rot2, range(1, n2 + 1))
        manter = rot2 == (1 + int(np.argmax(tam)))
        # manter tambem componentes proximos (efeitos/arcos)
        perto = ndimage.binary_dilation(manter, iterations=18)
        saida[~(manter | (mask & perto)), 3] = 0
    return Image.fromarray(saida, "RGBA")

def estilizar(im, cores=80):
    alpha = im.getchannel("A")
    rgb = im.convert("RGB")
    quant = rgb.quantize(colors=cores, method=Image.MEDIANCUT).convert("RGB")
    quant = ImageOps.posterize(quant, 5)
    saida = Image.blend(rgb, quant, 0.75).convert("RGBA")
    saida.putalpha(alpha)
    return saida

def normalizar(im, altura_alvo=270, tela=(700, 380), base_y=373):
    bbox = im.getchannel("A").getbbox()
    rec = im.crop(bbox)
    escala = altura_alvo / rec.height
    rec = rec.resize((max(1, int(rec.width * escala)), altura_alvo), Image.LANCZOS)
    arr = np.asarray(rec)[:, :, 3].astype(np.float32)
    h = rec.height
    faixa = arr[int(h * 0.45):]
    ys, xs = np.mgrid[0:faixa.shape[0], 0:faixa.shape[1]]
    cx = float((xs * faixa).sum() / max(1.0, faixa.sum()))
    tela_im = Image.new("RGBA", tela, (0, 0, 0, 0))
    tela_im.paste(rec, (tela[0] // 2 - int(cx), base_y - rec.height), rec)
    return estilizar(tela_im)

def salvar(im, rel):
    caminho = os.path.join(RAIZ, "assets", rel)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    im.save(caminho)
    print("gerado", rel, im.size)

def ciclo(im_base, amp=6.0):
    arr = np.asarray(im_base).astype(np.float32)
    h, w = arr.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    quadros = []
    for k in range(4):
        fase = 2 * np.pi * k / 4.0
        dx = amp * np.sin(fase + (ys / h) * 1.9) * (ys / h) ** 2
        pernas = np.clip((ys / h - 0.70) / 0.30, 0, 1)
        dx += amp * 0.9 * np.sin(fase) * pernas
        dy = -2.0 * abs(np.sin(fase)) * (ys / h)
        saida = np.zeros_like(arr)
        for c in range(4):
            saida[:, :, c] = ndimage.map_coordinates(arr[:, :, c], [ys - dy, xs - dx], order=1, mode="constant")
        quadros.append(Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8), "RGBA"))
    return quadros

def main():
    img6 = abrir(6)  # 1672x941 grade Elias
    # celulas da grade (x0, largura, linhas y)
    caixas = {
        "parado": (592, 92, 722, 228), "respiracao": (732, 92, 862, 228),
        "caminhada": (892, 92, 1022, 228), "corrida": (1112, 92, 1242, 228),
        "salto": (1312, 92, 1462, 228), "queda": (1482, 92, 1662, 228),
        "ataque_espada": (582, 262, 762, 392), "ataque_chicote": (772, 262, 992, 392),
        "ataque_especial": (1002, 262, 1222, 392), "esquiva": (1262, 262, 1402, 392),
        "bloqueio": (1402, 262, 1532, 392), "dano": (1542, 262, 1662, 392),
        "recuperacao": (582, 432, 762, 552), "morte": (772, 432, 992, 552),
        "poder": (1002, 432, 1222, 552), "combo": (1232, 432, 1462, 552),
        "finalizacao": (1472, 432, 1662, 552),
    }
    quadros = {}
    for nome, caixa in caixas.items():
        cel = img6.crop(caixa)
        limpo = remover_fundo_escuro(cel, 40)
        altura = 240 if nome in ("ataque_espada", "combo", "finalizacao", "morte", "recuperacao") else 270
        norm = normalizar(limpo, altura)
        quadros[nome] = norm
        salvar(norm, f"limpo/elias_novo_{nome}.png")
    for base_nome, prefixo in [("caminhada", "andar"), ("corrida", "correr")]:
        for k, q in enumerate(ciclo(quadros[base_nome]), 1):
            salvar(q, f"limpo/elias_novo_{prefixo}_{k}.png")
    # retrato HUD (busto lua vermelha) e logo titulo
    retrato = img6.crop((8, 8, 300, 330)).resize((300, 330))
    salvar(estilizar(retrato, 64), "portraits/elias_retrato_novo.png")
    img1 = abrir(1)
    logo = img1.crop((300, 20, 760, 250))
    salvar(estilizar(logo, 64), "interface/titulo_logo_novo.png")
    # Arcebispo Sombrio (img1) como estatua monumental da arena
    arc = img1.crop((300, 545, 620, 845))
    arc = remover_fundo_escuro(arc, 34)
    salvar(normalizar(arc, 520, (600, 620), 613), "harmonizado/arcebispo_estatua.png")
    # inimigos img1: esqueleto/bruxa/lobisomem/cavaleiro/demonio (poses unicas)
    inim = [("esqueleto_novo", 890), ("bruxa_nova", 1010), ("lobisomem_novo", 1130),
            ("cavaleiro_novo", 1260), ("demonio_novo", 1380)]
    for nome, x in inim:
        cel = img1.crop((x, 330, x + 130, 520))
        salvar(normalizar(remover_fundo_escuro(cel, 38), 270, (560, 380), 373),
               f"limpo/{nome}.png")
    # efeitos img6: aura/magia/luz
    efeitos = [("aura_nova", 14, 716), ("magia_nova", 196, 716), ("luz_nova", 288, 716)]
    for nome, x, y in efeitos:
        cel = img6.crop((x, y, x + 86, y + 86)).resize((220, 220))
        salvar(estilizar(cel, 48), f"effects/{nome}.png")
    # cenario img2: faixa catedral/lua como elemento distante estilizado
    img2 = abrir(2)
    faixa = img2.crop((0, 0, img2.width, 420)).resize((2048, 515))
    arr = np.asarray(estilizar(faixa, 48)).astype(np.float32)
    rampa = np.ones(arr.shape[0], dtype=np.float32)
    rampa[-160:] = np.linspace(1, 0, 160)
    arr[:, :, 3] *= rampa[:, None] * 0.85
    salvar(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"),
           "harmonizado/catedral_img2.png")

if __name__ == "__main__":
    main()
