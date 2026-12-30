#!/usr/bin/env python3
"""Separa as imagens geradas (menu/efeitos/fases/fundo) em elementos reais
do jogo: fundo em camadas parallax, efeitos individuais, miniaturas das
regioes, arte do menu. Nunca imagem inteira colada."""
import os
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageOps

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
G = os.path.expanduser("~/workspace/imagine_media")
MENU = "media-generation-criar-a-tela-de-menu-principal-0-2582aebe-91c7-4bcf-8915-51b2b4182967.webp"
EFEITOS = "media-generation-criar-uma-prancha-de-efeitos-d-0-7b853856-f5af-4975-aa3c-c17ca81fbfda.webp"
FASES = "media-generation-criar-uma-prancha-das-fases-do-0-a0ddd10f-eb74-4c37-a3c3-ef190444fae9.webp"
FUNDO = "media-generation-criar-o-plano-de-fundo-jog-vel-0-904f8434-3b93-4981-88e8-fc92037be77d.webp"

def abrir(nome):
    return Image.open(os.path.join(G, nome)).convert("RGBA")

def estilizar(im, cores=56, forca=0.88):
    alpha = im.getchannel("A")
    rgb = im.convert("RGB").filter(ImageFilter.GaussianBlur(0.7))
    quant = ImageOps.posterize(rgb.quantize(colors=cores, method=Image.MEDIANCUT).convert("RGB"), 5)
    quant = ImageEnhance.Contrast(ImageEnhance.Color(quant).enhance(1.08)).enhance(1.06)
    saida = Image.blend(rgb, quant, forca).convert("RGBA")
    saida.putalpha(alpha)
    return saida

def grade(im, brilho, sat):
    alpha = im.getchannel("A")
    rgb = ImageEnhance.Color(im.convert("RGB")).enhance(sat)
    rgb = ImageEnhance.Brightness(rgb).enhance(brilho)
    saida = rgb.convert("RGBA"); saida.putalpha(alpha)
    return saida

def espelhar(im):
    tela = Image.new("RGBA", (im.width * 2, im.height), (0, 0, 0, 0))
    tela.paste(im, (0, 0)); tela.paste(im.transpose(Image.FLIP_LEFT_RIGHT), (im.width, 0))
    return tela

def fade_topo(im, altura):
    arr = np.asarray(im).astype(np.float32)
    rampa = np.ones(arr.shape[0], dtype=np.float32)
    rampa[:altura] = np.linspace(0, 1, altura)
    arr[:, :, 3] *= rampa[:, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

def salvar(im, rel):
    caminho = os.path.join(RAIZ, "assets", rel)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    im.save(caminho); print("gerado", rel, im.size)

def main():
    # --- fundo Cemiterio novo em camadas ---
    fonte = abrir(FUNDO)  # 2000x1120
    ceu = fonte.crop((0, 0, 2000, 700)).resize((2048, 1152)).filter(ImageFilter.GaussianBlur(3))
    salvar(espelhar(estilizar(grade(ceu, 0.52, 0.5), 26)), "harmonizado/ceu_novo_harm.png")
    cat = fonte.crop((1050, 60, 1950, 760))
    arr = np.asarray(estilizar(grade(cat, 0.6, 0.52), 32)).astype(np.float32)
    for eixo, n, f in [(1, arr.shape[1], 0.18), (0, arr.shape[0], 0.1)]:
        rampa = np.ones(n, dtype=np.float32)
        m = int(n * f)
        rampa[:m] = np.linspace(0, 1, m); rampa[-m:] = np.linspace(1, 0, m)
        arr[:, :, 3] *= rampa[None, :] if eixo == 1 else rampa[:, None]
    tela = Image.new("RGBA", (2048, 1152), (0, 0, 0, 0))
    cat_im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
    tela.paste(cat_im, (700, 40), cat_im)
    salvar(espelhar(tela), "harmonizado/catedral_nova_harm.png")
    meio = fade_topo(estilizar(grade(fonte.crop((0, 480, 2000, 960)), 0.82, 0.7), 56), 150)
    tela = Image.new("RGBA", (2048, 1152), (0, 0, 0, 0))
    tela.paste(meio, (0, 1152 - meio.height), meio)
    salvar(espelhar(tela), "harmonizado/meio_novo_harm.png")
    pedra = fonte.crop((250, 900, 1750, 1120)).resize((480, 300))
    salvar(espelhar(estilizar(grade(pedra, 0.85, 0.72), 40)), "harmonizado/chao_harm.png")
    plat = fonte.crop((250, 900, 1750, 1030)).resize((960, 96))
    salvar(estilizar(grade(plat, 0.9, 0.74), 40), "harmonizado/plataforma_harm.png")
    anjo = fonte.crop((600, 380, 900, 960))
    salvar(fade_topo(estilizar(grade(anjo, 0.9, 0.76), 56), 60), "harmonizado/anjo_focal_harm.png")

    # --- menu: arte separada (Elias/lua + logo) p/ interface real ---
    menu = abrir(MENU)
    salvar(estilizar(menu.crop((0, 0, 760, 1120)), 64), "interface/menu_elias.png")
    salvar(estilizar(menu.crop((700, 60, 1450, 430)), 64), "interface/menu_logo.png")
    salvar(estilizar(grade(menu.crop((1200, 0, 2000, 1120)), 0.55, 0.6), 48), "interface/menu_fundo.png")

    # --- efeitos: 12 celulas individuais ---
    ef = abrir(EFEITOS)
    nomes = ["corte_espada", "chicote_sagrado", "magia_roxa", "luz_dourada",
             "sangue", "aura_sombria", "explosao", "invocacao",
             "teletransporte", "gelo", "poco_verde", "transformacao"]
    for i, nome in enumerate(nomes):
        col, lin = i % 4, i // 4
        x0, y0 = 30 + col * 492, 130 + lin * 325
        cel = ef.crop((x0, y0, x0 + 462, y0 + 270)).resize((360, 210))
        salvar(estilizar(cel, 64), f"effects/efeito_{nome}.png")

    # --- fases: 8 miniaturas das regioes ---
    fa = abrir(FASES)
    regioes = ["ruinas_catedral", "claustro_sombrio", "torre_profana", "cemiterio_real",
               "catacumbas", "biblioteca_proibida", "abismo_infernal", "salao_carmesim"]
    for i, nome in enumerate(regioes):
        col, lin = i % 4, i // 4
        x0, y0 = 16 + col * 496, 250 + lin * 432
        cel = fa.crop((x0, y0, x0 + 466, y0 + 372)).resize((420, 335))
        salvar(estilizar(cel, 56), f"interface/regiao_{nome}.png")

if __name__ == "__main__":
    main()
