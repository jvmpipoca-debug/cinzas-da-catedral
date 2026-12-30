#!/usr/bin/env python3
"""Separa as duas artes autorizadas (13/12/2026) em recursos do Godot.

Imagem 01: cena oficial do Cemiterio (fa/faadcb46...jpg)
Imagem 02: prancha de recursos (f8/f830ff5f...jpg)
Metodo: recorte por celulas/regioes + remocao do fundo escuro conectado as
bordas (flood-fill por limiar), feather de alpha, upscale Lanczos + realce.
Elementos de cena (panorama/catedral) sao recortados em camadas com mascara
suave nas bordas e recompostos; a imagem inteira nunca vira fundo.
"""
import os
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw
from scipy import ndimage

RAIZ = os.path.dirname(os.path.abspath(__file__))
IMG1 = os.path.expanduser("~/workspace/user/media_library/image/fa/faadcb46b995c3b1ea51ef9819356171228f0f5b4ba03f2e9d092b492f1d0b8f.jpg")
IMG2 = os.path.expanduser("~/workspace/user/media_library/image/f8/f830ff5f0e374d018479d2da81f89ef0a178f1d3df19161c13c5c1f8d57f758a.jpg")
IMG3 = os.path.expanduser("~/workspace/user/media_library/image/56/56166dd199f99104d2a9db343b4f7b3dacb0857d350ab8218c4e23b436ce6e9f.jpg")
IMG4 = os.path.expanduser("~/workspace/user/media_library/image/ae/aeff04b227835b6904ad704a3952cb5b7a5746540fb0e445db0ac82a99b6251b.jpg")
IMG5 = os.path.expanduser("~/workspace/user/media_library/image/73/73f7040c145900e187077819e3b3a0fac9f3a82b57649a2d69d890f021a3cb94.jpg")
IMG6 = os.path.expanduser("~/workspace/user/media_library/image/70/70eda16abcebc2fb862c5c54d94d173f03a6751a17c735ddc5502dc081ddf6cd.jpg")
im1 = Image.open(IMG1).convert("RGB")
im2 = Image.open(IMG2).convert("RGB")
im3 = Image.open(IMG3).convert("RGB")
im4 = Image.open(IMG4).convert("RGB")
im5 = Image.open(IMG5).convert("RGB")
im6 = Image.open(IMG6).convert("RGB")
registro = []

def salvar(img, rel, origem, metodo):
    caminho = os.path.join(RAIZ, rel)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    img.save(caminho)
    registro.append((rel, img.size, origem, metodo))
    print(rel, img.size)

def realce(img, cor=1.06, contraste=1.05, nitidez=1.35):
    img = ImageEnhance.Color(img).enhance(cor)
    img = ImageEnhance.Contrast(img).enhance(contraste)
    return img.filter(ImageFilter.UnsharpMask(radius=2, percent=int(nitidez * 100), threshold=2))

def remover_fundo(crop, limiar=30, feather=1.2):
    """Transparencia real: apaga so o fundo escuro conectado as bordas."""
    a = np.asarray(crop).astype(int)
    lum = a.max(axis=2)
    escuro = lum <= limiar
    lab, _ = ndimage.label(escuro)
    bordas = set(np.unique(np.concatenate([lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]]))) - {0}
    fundo = np.isin(lab, list(bordas))
    alpha = np.where(fundo, 0, 255).astype(np.uint8)
    # pixels de transicao (halo escuro junto ao fundo) semi-transparentes
    perto = ndimage.binary_dilation(fundo, iterations=1) & ~fundo
    alpha[perto & (lum < 55)] = 110
    out = crop.convert("RGBA")
    out.putalpha(Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(feather)))
    return out

def sprite(im, caixa, rel, origem, altura_alvo=None, limiar=30, trim=True, maior=False):
    crop = remover_fundo(im.crop(caixa), limiar=limiar)
    if maior:
        a = np.asarray(crop.getchannel("A")) > 24
        lab, n = ndimage.label(a)
        if n > 1:
            tamanhos = ndimage.sum(a, lab, range(1, n + 1))
            manter = lab == (int(np.argmax(tamanhos)) + 1)
            manter = ndimage.binary_dilation(manter, iterations=2)
            alpha = np.where(manter, np.asarray(crop.getchannel("A")), 0).astype(np.uint8)
            crop.putalpha(Image.fromarray(alpha))
    if trim:
        bbox = crop.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
        if bbox:
            crop = crop.crop(bbox)
    if altura_alvo and crop.height != altura_alvo:
        escala = altura_alvo / crop.height
        crop = crop.resize((max(1, round(crop.width * escala)), altura_alvo), Image.LANCZOS)
    salvar(realce(crop), rel, origem, "recortado + fundo removido (flood-fill)")
    return crop

def mascara_suave(img, esquerda=60, direita=60, topo=0, base=80):
    """Alpha com fade nas bordas p/ camadas de cenario recortadas da cena."""
    w, h = img.size
    alpha = np.full((h, w), 255, dtype=np.float32)
    if esquerda: alpha[:, :esquerda] *= np.linspace(0, 1, esquerda)
    if direita: alpha[:, w-direita:] *= np.linspace(1, 0, direita)
    if topo: alpha[:topo, :] *= np.linspace(0, 1, topo)[:, None]
    if base: alpha[h-base:, :] *= np.linspace(1, 0, base)[:, None]
    out = img.convert("RGBA")
    out.putalpha(Image.fromarray(alpha.astype(np.uint8)))
    return out

# ---------- ELIAS (imagem 02, folha de animacoes) ----------
# Grade interpretada: linha1 = ciclo de marcha, linha2 = espada, linha3 = chicote/esquiva/morte
E = "assets/characters/elias/"
sprite(im2, (0, 392, 212, 666), E + "elias_idle_1.png", "img02 Elias grande", 330)
linha1 = [(210, 272), (272, 334), (334, 390), (390, 446), (446, 508), (508, 570), (570, 632), (632, 694), (694, 790)]
for i, (x0, x1) in enumerate(linha1, 1):
    sprite(im2, (x0, 402, x1, 488), f"{E}elias_marcha_{i}.png", "img02 linha1", 320, maior=True)
linha2 = [(205, 275), (275, 340), (340, 405), (405, 512), (505, 618), (600, 722)]
for i, (x0, x1) in enumerate(linha2, 1):
    sprite(im2, (x0, 486, x1, 570), f"{E}elias_ataque_{i}.png", "img02 linha2", 320, maior=True)
linha3 = [(210, 280), (280, 345), (345, 410), (410, 508), (505, 600), (585, 695), (685, 800)]
for i, (x0, x1) in enumerate(linha3, 1):
    sprite(im2, (x0, 568, x1, 666), f"{E}elias_chicote_{i}.png", "img02 linha3", 320, maior=True)
# derivados documentados a partir de quadros reais
for nome, src in [("elias_idle_2", "elias_marcha_1"), ("elias_idle_3", "elias_marcha_2"),
                  ("elias_idle_4", "elias_marcha_3"), ("elias_guard", "elias_ataque_1"),
                  ("elias_crouch", "elias_ataque_1"), ("elias_land", "elias_ataque_2"),
                  ("elias_hurt", "elias_chicote_6"), ("elias_dodge", "elias_chicote_5"),
                  ("elias_magic", "elias_ataque_6"), ("elias_fall", "elias_marcha_9"),
                  ("elias_jump", "elias_marcha_8"), ("elias_dead", "elias_chicote_7")]:
    img = Image.open(os.path.join(RAIZ, E + src + ".png"))
    salvar(img, E + nome + ".png", f"derivado de {src}", "derivado documentado de quadro real")

# ---------- INIMIGOS / CHEFE / NPCs (imagem 02) ----------
EN = "assets/enemies/"
sprite(im2, (862, 412, 968, 542), EN + "esqueleto_1.png", "img02 esqueleto escudo", 320, maior=True)
sprite(im2, (950, 558, 1028, 666), EN + "esqueleto_2.png", "img02 esqueleto menor", 300, maior=True)
sprite(im2, (1140, 392, 1258, 542), EN + "zumbi_1.png", "img02 cavaleiro blindado", 340, maior=True)
sprite(im2, (808, 532, 952, 666), EN + "zumbi_2.png", "img02 cavaleiro caido", 320, maior=True)
sprite(im2, (1022, 542, 1150, 666), EN + "zumbi_3.png", "img02 blindado 2", 320, maior=True)
sprite(im2, (966, 408, 1056, 542), EN + "bruxa_1.png", "img02 bruxa da vela", 320, maior=True)
sprite(im2, (1242, 498, 1382, 666), EN + "bruxa_2.png", "img02 dama branca", 340, maior=True)
sprite(im2, (1250, 418, 1382, 502), EN + "lobo_1.png", "img02 lobo", 210, maior=True)
sprite(im2, (1142, 544, 1252, 666), EN + "gargula_1.png", "img02 gargula", 300, maior=True)
sprite(im2, (805, 405, 868, 542), EN + "npc_guardiao.png", "img02 figura velada", 360, maior=True)
sprite(im2, (1052, 395, 1146, 542), EN + "npc_padre.png", "img02 cultista do cajado", 360, maior=True)
sprite(im2, (1378, 372, 1600, 666), "assets/bosses/rei_1.png", "img02 chefe manto vermelho", 560, limiar=52, maior=True)

# ---------- EFEITOS / ICONES (imagem 02) ----------
EF = "assets/effects/"
sprite(im2, (688, 486, 800, 570), EF + "slash.png", "img02 arco de espada", 300, limiar=26)
sprite(im2, (688, 584, 800, 666), EF + "slash_vermelho.png", "img02 arco vermelho", 260, limiar=26)
sprite(im2, (1362, 668, 1426, 758), EF + "cruz_dourada.png", "img02 cruz dourada", 180)
sprite(im2, (1426, 668, 1486, 758), EF + "cruz_violeta.png", "img02 cruz violeta", 180)
sprite(im2, (1480, 690, 1545, 770), EF + "magia_violeta.png", "img02 magia violeta", 170, limiar=22)
sprite(im2, (1428, 756, 1490, 818), EF + "magia_vermelha.png", "img02 magia vermelha", 170, limiar=22)
sprite(im2, (1360, 756, 1426, 820), EF + "magia_rosa.png", "img02 magia rosa", 170, limiar=22)
sprite(im2, (1290, 820, 1362, 892), EF + "portal_violeta.png", "img02 portal", 180, limiar=22)
sprite(im2, (1420, 812, 1500, 892), EF + "explosao_carmesim.png", "img02 explosao", 190, limiar=22)
sprite(im2, (1496, 796, 1600, 892), EF + "fumaca.png", "img02 fumaca", 220, limiar=22)

# ---------- INTERFACE / RETRATO (imagem 02 + 01) ----------
UI = "assets/interface/"
sprite(im2, (2, 666, 205, 800), "assets/portraits/elias_retrato.png", "img02 retrato moldura", 300, limiar=18, trim=False)
sprite(im1, (8, 6, 202, 212), "assets/portraits/elias_retrato_cena.png", "img01 retrato HUD", 300, limiar=18, trim=False)
sprite(im2, (252, 732, 300, 788), UI + "frasco.png", "img02 frasco", 110)
sprite(im2, (202, 732, 252, 788), UI + "selo_icone.png", "img02 selo", 110)
for i, (x0, x1) in enumerate([(28, 118), (118, 205), (205, 300), (300, 398)], 1):
    sprite(im2, (x0, 796, x1, 894), f"{UI}habilidade_{i}.png", "img02 icone habilidade", 150)
sprite(im1, (1308, 718, 1412, 824), UI + "slot_espada.png", "img01 slot Z", 130, limiar=18)
sprite(im1, (1410, 718, 1502, 824), UI + "slot_chicote.png", "img01 slot X", 130, limiar=18)
sprite(im1, (1500, 718, 1600, 824), UI + "slot_magia.png", "img01 slot C", 130, limiar=18)

# ---------- TILESET / PROPS (imagem 02) ----------
TS = "assets/tilesets/"
sprite(im2, (448, 666, 578, 892), TS + "arco_portal.png", "img02 arco tileset", 520)
sprite(im2, (398, 718, 450, 892), TS + "lamparina_poste.png", "img02 lamparina", 380)
sprite(im2, (578, 666, 682, 892), TS + "braseiro_altar.png", "img02 braseiro", 460)
sprite(im2, (680, 666, 762, 892), TS + "estatua_nicho.png", "img02 estatua nicho", 480)
sprite(im2, (760, 666, 905, 800), TS + "grades.png", "img02 grades", 260)
sprite(im2, (900, 742, 1005, 892), TS + "mausoleu_1.png", "img02 mausoleu", 340)
sprite(im2, (1000, 720, 1122, 892), TS + "mausoleu_2.png", "img02 mausoleu maior", 380)
ENV = "assets/environments/cemetery/"
sprite(im2, (1120, 666, 1162, 818), ENV + "estandarte_1.png", "img02 estandarte", 430)
sprite(im2, (1160, 666, 1202, 818), ENV + "estandarte_2.png", "img02 estandarte 2", 430)
sprite(im2, (1200, 666, 1300, 824), ENV + "arvore_morta.png", "img02 arvore", 460)
sprite(im2, (1298, 666, 1366, 824), ENV + "anjo_estatua.png", "img02 anjo", 460)
sprite(im2, (1120, 812, 1170, 892), ENV + "lanterna_chao.png", "img02 lanterna", 190)
sprite(im2, (1184, 786, 1252, 892), ENV + "lamparina_chao.png", "img02 lamparina chao", 240)
sprite(im2, (1288, 820, 1360, 892), ENV + "portal_violeta_chao.png", "img02 portal chao", 180, limiar=22)

def sprite_cena(im, caixa, rel, origem, altura_alvo):
    crop = im.crop(caixa)
    escala = altura_alvo / crop.height
    crop = crop.resize((round(crop.width * escala), altura_alvo), Image.LANCZOS)
    fx, fy = int(crop.width * 0.16), int(crop.height * 0.10)
    crop = mascara_suave(crop, fx, fx, fy, int(crop.height * 0.06))
    salvar(realce(crop), rel, origem, "recorte de cena com fade nas bordas (fundo nao separavel)")

# ---------- ELEMENTOS DA CENA OFICIAL (imagem 01) ----------
sprite_cena(im1, (408, 188, 592, 682), ENV + "anjo_monumental.png", "img01 anjo", 760)
sprite_cena(im1, (1420, 298, 1600, 760), ENV + "cruz_braseiro.png", "img01 cruz braseiro", 620)
sprite_cena(im1, (0, 170, 392, 690), ENV + "arco_ruina.png", "img01 arco esquerda", 720)
# lua recortada em circulo com halo
lua = im1.crop((728, 8, 962, 262)).convert("RGBA")
m = Image.new("L", lua.size, 0)
ImageDraw.Draw(m).ellipse([6, 4, lua.width - 6, lua.height - 4], fill=255)
lua.putalpha(m.filter(ImageFilter.GaussianBlur(3)))
salvar(realce(lua.resize((420, 478), Image.LANCZOS)), "assets/backgrounds/lua.png", "img01 lua", "recorte circular")

# ---------- CAMADAS DE FUNDO (recompostas, nao a imagem inteira) ----------
BG = "assets/backgrounds/"
# ceu: faixa superior do panorama, espelhada p/ tiling sem emenda, escurecida
ceu = im2.crop((0, 0, 1600, 300)).resize((1920, 620), Image.LANCZOS)
ceu = ImageEnhance.Brightness(ceu).enhance(0.82)
tela = Image.new("RGB", (3840, 1080), (16, 16, 34))
tela.paste(ceu, (0, 0)); tela.paste(ceu.transpose(Image.FLIP_LEFT_RIGHT), (1920, 0))
grad = Image.linear_gradient("L").resize((1, 460)).point(lambda v: int(v * 0.92))
tela.paste(Image.new("RGB", (3840, 460), (20, 18, 40)), (0, 620), grad.resize((3840, 460)))
salvar(realce(tela, cor=1.02), BG + "ceu_lua_artes.png", "img02 panorama faixa superior", "recomposto espelhado")
# catedral distante: recorte central da img01 com fade, sobre tela transparente
cat = mascara_suave(im1.crop((780, 0, 1320, 640)).resize((1500, 1600), Image.LANCZOS), 320, 320, 0, 320)
tela = Image.new("RGBA", (3840, 1080), (0, 0, 0, 0))
tela.alpha_composite(cat, (1170, -430))
cat2 = mascara_suave(im2.crop((430, 0, 920, 330)).resize((1225, 825), Image.LANCZOS), 150, 150, 0, 200)
tela.alpha_composite(cat2, (120, 120))
tela.alpha_composite(cat2.transpose(Image.FLIP_LEFT_RIGHT), (2620, 120))
salvar(realce(tela), BG + "catedral_artes.png", "img01 catedral + img02 catedral", "recortes com fade recompostos")
# plano medio: cerca/anjo a esquerda e arco a direita do panorama
tela = Image.new("RGBA", (3840, 1080), (0, 0, 0, 0))
esq = mascara_suave(im2.crop((0, 40, 480, 372)).resize((1440, 996), Image.LANCZOS), 0, 420, 160, 160)
dir_ = mascara_suave(im2.crop((1060, 0, 1600, 372)).resize((1620, 1116), Image.LANCZOS), 420, 0, 120, 160)
tela.alpha_composite(esq, (0, 90)); tela.alpha_composite(dir_, (2220, 40))
meio = mascara_suave(im2.crop((480, 180, 1080, 372)).resize((1500, 480), Image.LANCZOS), 220, 220, 120, 80)
tela.alpha_composite(meio, (1170, 560))
salvar(realce(tela), BG + "plano_medio_artes.png", "img02 panorama laterais/centro", "recortes com fade recompostos")
# chao: faixa da ponte da img01 (trechos sem personagens), espelhada
faixa = Image.new("RGB", (960, 300), (24, 22, 36))
trecho = im1.crop((820, 782, 1320, 862)).resize((960, 224), Image.LANCZOS)
faixa.paste(trecho, (0, 0))
faixa.paste(trecho.transpose(Image.FLIP_TOP_BOTTOM).filter(ImageFilter.GaussianBlur(2)), (0, 224))
salvar(realce(faixa), BG + "chao_artes.png", "img01 ponte trecho livre (sem HUD/personagens)", "recorte + reflexo reconstruido")
# primeiro plano: silhuetas escuras de grades/cruzes nas bordas inferiores
tela = Image.new("RGBA", (3840, 1080), (0, 0, 0, 0))
grade = mascara_suave(im2.crop((0, 120, 300, 372)).resize((900, 756), Image.LANCZOS), 0, 260, 200, 0)
grade = ImageEnhance.Brightness(grade).enhance(0.45)
tela.alpha_composite(grade, (-160, 420))
tela.alpha_composite(grade.transpose(Image.FLIP_LEFT_RIGHT), (3100, 420))
salvar(tela, BG + "primeiro_plano_artes.png", "img02 grades laterais", "recorte escurecido com fade")


# ---------- IMAGEM 03: PACOTE DE MOLDES (delta, deduplicado) ----------
# Prioridade 1: tileset modular (pecas individuais, sem moldura/legenda)
sprite(im3, (18, 272, 182, 332), TS + "piso_modular.png", "img03 piso", 220)
sprite(im3, (18, 334, 182, 414), TS + "parede_modular.png", "img03 parede", 300)
sprite(im3, (182, 416, 302, 502), TS + "escadaria_modular.png", "img03 escadaria", 340)
sprite(im3, (302, 272, 472, 424), TS + "arco_duplo.png", "img03 arcos", 520)
sprite(im3, (472, 330, 562, 502), TS + "portao_grades.png", "img03 portao", 520)
sprite(im3, (562, 416, 642, 502), TS + "tumulo_modular.png", "img03 tumulo", 300)
sprite(im3, (642, 378, 702, 502), TS + "cruz_tumulo.png", "img03 cruz tumulo", 380)
sprite(im3, (702, 398, 782, 502), TS + "mausoleu_mini.png", "img03 mausoleu mini", 340)
# plataforma modular: faixa do padrao de plataformas, espelhada p/ encaixe
faixa = im3.crop((1302, 922, 1532, 982)).resize((480, 150), Image.LANCZOS)
plat = Image.new("RGBA", (960, 150), (0, 0, 0, 0))
plat.alpha_composite(remover_fundo(faixa, limiar=26), (0, 0))
plat.alpha_composite(remover_fundo(faixa, limiar=26).transpose(Image.FLIP_LEFT_RIGHT), (480, 0))
salvar(realce(plat), TS + "plataforma_modular.png", "img03 padrao de plataformas", "faixa espelhada p/ encaixe")
# Prioridade 2: camadas de cenario (silhuetas p/ parallax)
tela = Image.new("RGBA", (3840, 1080), (0, 0, 0, 0))
for i, (y0, y1, alvo_y, brilho) in enumerate([(302, 366, 300, 0.75), (368, 434, 470, 0.88), (436, 500, 640, 1.0)]):
    faixa = im3.crop((792, y0, 1242, y1)).resize((1920, 300), Image.LANCZOS)
    faixa = ImageEnhance.Brightness(faixa).enhance(brilho)
    faixa = mascara_suave(faixa, 0, 0, 90, 60)
    tela.alpha_composite(faixa, (0, alvo_y))
    tela.alpha_composite(faixa.transpose(Image.FLIP_LEFT_RIGHT), (1920, alvo_y))
salvar(realce(tela), BG + "camada_silhuetas.png", "img03 camadas de cenario", "3 faixas espelhadas recompostas")
# elementos extras
sprite(im3, (1252, 298, 1322, 402), ENV + "anjo_extra.png", "img03 anjo extra", 400)
sprite(im3, (1322, 298, 1372, 402), ENV + "estatua_extra.png", "img03 estatua", 400)
sprite(im3, (1252, 402, 1332, 502), ENV + "vitral.png", "img03 vitral", 420)
sprite(im3, (1412, 402, 1532, 502), ENV + "arvore_extra.png", "img03 arvore", 420)
sprite(im3, (1462, 298, 1532, 402), ENV + "cruz_extra.png", "img03 cruz", 400)
# Prioridade 4: chefes novos (reserva p/ regioes futuras, catalogados)
sprite(im3, (1318, 512, 1482, 732), "assets/bosses/fera_1.png", "img03 fera/dragao", 560, maior=True)
sprite(im3, (1398, 638, 1536, 762), "assets/bosses/dama_1.png", "img03 dama", 460, maior=True)
sprite(im3, (1228, 512, 1362, 762), "assets/bosses/rei_alt.png", "img03 rei variante", 560, limiar=44, maior=True)
# Prioridade 5: efeitos/interface/menus/icones/mapa
sprite(im3, (428, 788, 502, 858), EF + "fogo_moldes.png", "img03 fogo", 220, limiar=22)
sprite(im3, (18, 878, 182, 972), EF + "fumaca_moldes.png", "img03 fumaca", 260, limiar=22)
sprite(im3, (178, 788, 262, 862), EF + "magia_moldes.png", "img03 magia", 220, limiar=22)
sprite(im3, (0, 528, 162, 652), "assets/portraits/elias_retrato_moldes.png", "img03 retrato Elias", 360, trim=False)
sprite(im3, (542, 772, 662, 892), "assets/portraits/elias_retrato_hud.png", "img03 retrato HUD", 300, trim=False)
sprite(im3, (38, 18, 382, 192), UI + "titulo_logo.png", "img03 logo titulo", 340, limiar=24)
sprite(im3, (952, 758, 1012, 988), UI + "menu_banner.png", "img03 banner menu", 560)
sprite(im3, (1158, 782, 1198, 822), UI + "icone_pocao_azul.png", "img03 icone pocao", 120)
sprite(im3, (1228, 848, 1268, 888), UI + "icone_chave.png", "img03 icone chave", 120)
sprite(im3, (1158, 918, 1202, 962), UI + "icone_espada.png", "img03 icone espada", 120)
mapa = im3.crop((1298, 768, 1532, 902)).resize((702, 402), Image.LANCZOS)
salvar(realce(mapa.convert("RGBA")), UI + "mapa_molde.png", "img03 molde de mapa", "recorte (sem legenda)")
# spritesheets organizadas a partir dos quadros individuais
def folha(nomes, rel, colunas, altura=320):
    imgs = [Image.open(os.path.join(RAIZ, n)) for n in nomes]
    largura = max(i.width for i in imgs)
    linhas = (len(imgs) + colunas - 1) // colunas
    sheet = Image.new("RGBA", (largura * colunas, altura * linhas), (0, 0, 0, 0))
    for idx, img in enumerate(imgs):
        sheet.alpha_composite(img, ((idx % colunas) * largura, (idx // colunas) * altura + altura - img.height))
    salvar(sheet, rel, "quadros individuais img02/img03", "spritesheet grade padronizada, pivo nos pes")
folha([E + f"elias_marcha_{i}.png" for i in range(1, 10)] +
      [E + f"elias_ataque_{i}.png" for i in range(1, 7)] +
      [E + f"elias_chicote_{i}.png" for i in range(1, 8)],
      "assets/characters/elias/elias_spritesheet.png", 8)
folha([EN + n for n in ["esqueleto_1.png", "esqueleto_2.png", "zumbi_1.png", "zumbi_2.png",
      "zumbi_3.png", "bruxa_1.png", "bruxa_2.png", "gargula_1.png"]],
      "assets/enemies/inimigos_spritesheet.png", 4, altura=340)
folha([TS + n for n in ["piso_modular.png", "parede_modular.png", "escadaria_modular.png",
      "tumulo_modular.png", "cruz_tumulo.png", "mausoleu_mini.png", "arco_portal.png", "mausoleu_2.png"]],
      "assets/tilesets/tileset_cemiterio.png", 4, altura=520)


# ---------- IMAGEM 04: EXPANSAO DA BIBLIOTECA (nao substitui anteriores) ----------
sprite(im4, (972, 12, 1062, 122), "assets/tilesets/architecture/arco_expansao.png", "img04 arco", 420)
sprite(im4, (1108, 128, 1242, 256), "assets/tilesets/architecture/grades_expansao.png", "img04 grades", 300)
sprite(im4, (1244, 128, 1332, 256), ENV + "anjo_ajoelhado.png", "img04 anjo ajoelhado", 420)
sprite(im4, (1358, 12, 1462, 256), ENV + "anjo_expansao.png", "img04 anjo grande", 640)
sprite(im4, (1284, 12, 1360, 122), ENV + "estandartes_expansao.png", "img04 estandartes", 360)
sprite(im4, (1148, 268, 1242, 432), ENV + "arvore_expansao_1.png", "img04 arvore", 480)
sprite(im4, (1242, 268, 1332, 432), ENV + "arvore_expansao_2.png", "img04 arvore 2", 480)
sprite(im4, (1148, 430, 1332, 512), ENV + "lapides_expansao.png", "img04 lapides", 260)
sprite(im4, (1428, 378, 1532, 512), ENV + "cruz_dourada_grande.png", "img04 cruz dourada", 460)
sprite(im4, (1258, 538, 1362, 622), EN + "demonio_alado.png", "img04 demonio alado", 320, maior=True)
sprite(im4, (1238, 618, 1362, 722), EN + "fera_sombria.png", "img04 fera sombria", 300, maior=True)
sprite(im4, (1048, 678, 1162, 762), EN + "lobo_expansao.png", "img04 lobo", 220, maior=True)
sprite(im4, (172, 898, 232, 1012), "assets/props/candelabro.png", "img04 candelabro", 360)
sprite(im4, (328, 898, 392, 1012), "assets/props/lamparina_grande.png", "img04 lamparina", 360)
sprite(im4, (1068, 912, 1182, 1012), "assets/props/bau_expansao.png", "img04 bau", 260)
sprite(im4, (758, 912, 922, 1012), "assets/props/pilha_ossos.png", "img04 pilha de ossos", 260)
sprite(im4, (618, 898, 702, 962), "assets/props/entulho.png", "img04 entulho", 200)
sprite(im4, (928, 898, 1072, 992), "assets/tilesets/platforms/plataforma_pedra.png", "img04 plataforma pedra", 280)
sprite(im4, (1184, 898, 1232, 1012), "assets/props/lapide_alta.png", "img04 lapide alta", 340)
sprite(im4, (1358, 912, 1402, 956), UI + "icone_gema.png", "img04 gema", 120)
sprite(im4, (1318, 952, 1362, 998), UI + "icone_chave_dourada.png", "img04 chave dourada", 120)
sprite(im4, (1398, 898, 1442, 942), UI + "icone_coracao.png", "img04 coracao", 120)
sprite(im4, (418, 778, 502, 852), EF + "portal_expansao.png", "img04 portal", 220, limiar=22)
mapa4 = im4.crop((1368, 768, 1532, 882)).resize((656, 456), Image.LANCZOS)
salvar(realce(mapa4.convert("RGBA")), UI + "minimapa_moldura.png", "img04 minimapa", "recorte")
# nuvens/nevoa parallax (faixas espelhadas)
tela = Image.new("RGBA", (3840, 1080), (0, 0, 0, 0))
for (y0, y1, alvo, brilho) in [(8, 112, 40, 0.9), (214, 256, 700, 0.8)]:
    faixa = im4.crop((648, y0, 972, y1)).resize((1920, 300), Image.LANCZOS)
    faixa = mascara_suave(ImageEnhance.Brightness(faixa).enhance(brilho), 0, 0, 80, 80)
    tela.alpha_composite(faixa, (0, alvo)); tela.alpha_composite(faixa.transpose(Image.FLIP_LEFT_RIGHT), (1920, alvo))
salvar(realce(tela), "assets/backgrounds/parallax/nuvens_nevoa.png", "img04 nuvens/nevoa", "faixas espelhadas")


# ---------- IMAGEM 05: ELIAS/ANIMACOES/COMBATE (amplia, nao substitui) ----------
sprite(im5, (638, 8, 792, 162), "assets/portraits/elias_retrato_emoldurado.png", "img05 retrato emoldurado", 340, trim=False)
for i in range(6):
    x0 = 796 + (i % 3) * 60; y0 = 8 + (i // 3) * 78
    sprite(im5, (x0, y0, x0 + 58, y0 + 76), f"assets/portraits/elias_expressao_{i+1}.png", "img05 expressao", 180, trim=False)
# quadros adicionais do Elias (fileiras da prancha) p/ biblioteca de animacao
for i, x0 in enumerate([8, 72, 136, 200, 264, 328, 392, 456]):
    sprite(im5, (x0, 8, x0 + 62, 92), f"{E}elias05_idle_{i+1}.png", "img05 fileira1", 320, maior=True)
for i, x0 in enumerate([8, 92, 176, 260, 344, 428]):
    sprite(im5, (x0, 176, x0 + 82, 262), f"{E}elias05_ataque_{i+1}.png", "img05 fileira ataque", 320, maior=True)
sprite(im5, (458, 88, 622, 172), EF + "rastro_corte.png", "img05 rastro espada", 240, limiar=22)
sprite(im5, (1118, 658, 1202, 742), EF + "impacto_faiscas.png", "img05 impacto", 200, limiar=22)
sprite(im5, (1138, 428, 1242, 542), EF + "magia_violeta_grande.png", "img05 magia violeta", 260, limiar=22)
sprite(im5, (828, 338, 1012, 622), "assets/bosses/rei_img05.png", "img05 chefe manto vermelho", 560, limiar=40, maior=True)
sprite(im5, (1008, 378, 1112, 622), "assets/bosses/dama_branco.png", "img05 dama de branco", 520, maior=True)
sprite(im5, (768, 168, 852, 302), UI + "emblema_escudo.png", "img05 emblema", 300)
sprite(im5, (1208, 168, 1262, 222), UI + "icone_chave_img05.png", "img05 chave", 120)


# ---------- IMAGEM 06: EXPANSAO + SPRITESHEETS TECNICAS ELIAS ----------
sprite(im6, (1018, 168, 1132, 262), "assets/props/jaula.png", "img06 jaula", 340)
sprite(im6, (1232, 18, 1302, 262), ENV + "encapuzado.png", "img06 encapuzado", 520)
sprite(im6, (1304, 18, 1352, 120), "assets/props/lamparina_parede.png", "img06 lamparina parede", 260)
sprite(im6, (178, 642, 262, 732), EF + "pentagrama_vermelho.png", "img06 pentagrama", 240, limiar=22)
sprite(im6, (346, 642, 430, 732), EF + "pentagrama_violeta.png", "img06 pentagrama violeta", 240, limiar=22)
sprite(im6, (984, 758, 1092, 892), UI + "menu_pt.png", "img06 menu PT", 420, trim=False)
sprite(im6, (8, 758, 172, 892), "assets/portraits/elias_retrato_img06.png", "img06 retrato HUD", 340, trim=False)
def folha_tecnica(nomes, rel, colunas):
    CW, CH = 560, 360
    linhas = (len(nomes) + colunas - 1) // colunas
    sheet = Image.new("RGBA", (CW * colunas, CH * linhas), (0, 0, 0, 0))
    for i, n in enumerate(nomes):
        img = Image.open(os.path.join(RAIZ, n))
        sheet.alpha_composite(img, ((i % colunas) * CW + (CW - img.width) // 2, (i // colunas) * CH + CH - img.height))
    salvar(sheet, rel, "quadros individuais img02/05", "spritesheet tecnica celula 560x360 pivo pes/base")
folha_tecnica([E + f"elias_marcha_{i}.png" for i in range(1, 10)], E + "elias_marcha_spritesheet.png", 5)
folha_tecnica([E + f"elias_ataque_{i}.png" for i in range(1, 7)], E + "elias_ataque_spritesheet.png", 3)
folha_tecnica([E + f"elias_chicote_{i}.png" for i in range(1, 8)], E + "elias_chicote_spritesheet.png", 4)
folha_tecnica([E + "elias_idle_1.png", E + "elias_jump.png", E + "elias_fall.png", E + "elias_land.png",
               E + "elias_guard.png", E + "elias_dodge.png", E + "elias_hurt.png", E + "elias_dead.png", E + "elias_magic.png"],
              E + "elias_estados_spritesheet.png", 5)

with open(os.path.join(RAIZ, "assets", "ARTES_AUTORIZADAS.md"), "w", encoding="utf-8") as f:
    f.write("# Artes autorizadas — origem de cada recurso\n\n")
    f.write("Autorizacao expressa do responsavel (13/12/2026) para recortar/adaptar/integrar\n")
    f.write("a Imagem 01 (cena oficial), a Imagem 02 (prancha) e a Imagem 03 (pacote de moldes).\n")
    f.write("Gerado por `gerar_artes_autorizadas.py`. Pivos: pes na base do sprite\n")
    f.write("(offset -altura/2 no codigo); hitboxes separadas do visual.\n\n")
    f.write("| Arquivo | Tamanho | Origem | Metodo |\n|---|---|---|---|\n")
    for rel, tam, origem, metodo in registro:
        f.write(f"| {rel} | {tam[0]}x{tam[1]} | {origem} | {metodo} |\n")
print("total", len(registro))
