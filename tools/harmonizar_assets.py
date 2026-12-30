#!/usr/bin/env python3
"""Harmonizacao de arte (correcao frames/tremedeira/piscando):
- Sprites limpos: remove componentes desconectados (restos de fundo colados),
  erode o alpha 1px (franja branca do recorte) e mede pivo (centro do corpo
  inferior + linha dos pes) -> scripts/systems/pivos.gd.
- Fundo quieto: camadas dessaturadas/escurecidas/borradas com fade nas bordas
  (sem costura retangular, sem luas duplicadas competindo).
- Props retangulares: vinheta de alpha nas bordas + grade azulada comum.
Originais preservados; saidas em assets/harmonizado/ e assets/limpo/.
"""
import os
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageOps
from scipy import ndimage

RAIZ = os.path.join(os.path.dirname(__file__), "..")
A = os.path.join(RAIZ, "assets")


def salvar(im, rel):
    caminho = os.path.join(A, rel)
    os.makedirs(os.path.dirname(caminho), exist_ok=True)
    im.save(caminho)
    print("gerado", rel, im.size)
    return caminho


def grade(im, brilho=0.8, saturacao=0.7, tinta=(0.92, 0.96, 1.08)):
    im = im.convert("RGBA")
    rgb = ImageEnhance.Color(im.convert("RGB")).enhance(saturacao)
    rgb = ImageEnhance.Brightness(rgb).enhance(brilho)
    arr = np.asarray(rgb).astype(np.float32)
    arr *= np.array(tinta, dtype=np.float32)
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB").convert("RGBA")
    out.putalpha(im.split()[3])
    return out


def fade_bordas(im, fx=0.16, fy=0.10):
    arr = np.asarray(im.convert("RGBA")).astype(np.float32)
    h, w = arr.shape[:2]
    def rampa(n, f):
        r = np.ones(n, dtype=np.float32)
        m = max(1, int(n * f))
        r[:m] = np.linspace(0, 1, m)
        r[-m:] = np.linspace(1, 0, m)
        return r
    arr[:, :, 3] *= np.outer(rampa(h, fy), rampa(w, fx))
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def limpar_sprite(rel_entrada):
    im = Image.open(os.path.join(A, rel_entrada)).convert("RGBA")
    arr = np.asarray(im).copy()
    alpha = arr[:, :, 3]
    mascara = alpha > 40
    rotulos, n = ndimage.label(mascara)
    if n > 1:
        tamanhos = ndimage.sum(mascara, rotulos, range(1, n + 1))
        maior = int(np.argmax(tamanhos)) + 1
        manter = np.zeros_like(mascara)
        for i, t in enumerate(tamanhos, start=1):
            if i == maior or t >= 0.08 * tamanhos[maior - 1]:
                manter |= rotulos == i
        arr[~manter, 3] = 0
    a = arr[:, :, 3]
    erodido = ndimage.minimum_filter(a, size=3)
    arr[:, :, 3] = np.minimum(a, np.maximum(erodido, (a > 200) * 200))
    return Image.fromarray(arr, "RGBA")


def centroide_x(im):
    """Centroide x da metade inferior do corpo (pivo real, sem clamp)."""
    a = np.asarray(im)[:, :, 3].astype(np.float32)
    h, w = a.shape
    ys = np.where(a.max(axis=1) > 40)[0]
    topo, base = ys.min(), ys.max() + 1
    inferior = a[int(topo + 0.55 * (base - topo)):base, :]
    xs = np.arange(w, dtype=np.float32)
    return float((inferior.sum(axis=0) * xs).sum() / max(inferior.sum(), 1.0))


def normalizar(im, tela_tam, base_y, altura_alvo=None):
    """Coloca o sprite em canvas uniforme: base do bbox NA linha do chao
    (base_y) e centroide do corpo no centro do canvas. Sem clamp de pivo:
    o canvas e largo o bastante p/ o deslocamento real de cada quadro."""
    caixa = im.split()[3].getbbox()
    recorte = im.crop(caixa)
    cx = centroide_x(im) - caixa[0]  # centroide dentro do recorte
    escala = 1.0
    if altura_alvo:
        escala = altura_alvo / recorte.height
        recorte = recorte.resize((max(1, int(recorte.width * escala)),
                                  int(altura_alvo)), Image.LANCZOS)
        cx *= escala
    tela = Image.new("RGBA", tela_tam, (0, 0, 0, 0))
    x = int(round(tela_tam[0] / 2.0 - cx))
    y = int(round(base_y - recorte.height))
    tela.paste(recorte, (x, y), recorte)
    oy = -(base_y - tela_tam[1] / 2.0)
    return tela, oy


def _espelhar(im):
    """Tile ping-pong: imagem + espelho = repeticao sem costura visivel."""
    espelho = im.transpose(Image.FLIP_LEFT_RIGHT)
    tela = Image.new("RGBA", (im.width * 2, im.height), (0, 0, 0, 0))
    tela.paste(im, (0, 0))
    tela.paste(espelho, (im.width, 0))
    return tela


def _fade_topo(im, altura_fade):
    arr = np.asarray(im.convert("RGBA")).astype(np.float32)
    rampa = np.ones(arr.shape[0], dtype=np.float32)
    rampa[:altura_fade] = np.linspace(0, 1, altura_fade)
    arr[:, :, 3] *= rampa[:, None]
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")


def gerar_fundo_novo():
    """Separa a arte nova do Cemiterio em camadas parallax reais:
    ceu/lua, catedral distante, meio-termo (mausoleus/cerca/arvores),
    anjo focal, primeiro plano e pedra do chao/plataformas.
    Cada camada e elemento/recorte tratado, nunca a imagem inteira esticada."""
    fonte = Image.open(os.path.join(A, "fontes/fundo_melhorado.webp")).convert("RGBA")
    W, H = fonte.size  # 2048x1152
    # ceu/lua: faixa superior, borrada e escura (fundo quieto)
    ceu = fonte.crop((0, 0, W, 720)).resize((2048, 1152))
    ceu = ceu.filter(ImageFilter.GaussianBlur(3))
    salvar(_espelhar(estilizar(grade(ceu, 0.62, 0.6), 40)), "harmonizado/ceu_novo_harm.png")
    # catedral distante: elemento recortado com vinheta, em canvas largo
    cat = fonte.crop((260, 10, 1080, 780))
    cat = fade_bordas(estilizar(grade(cat, 0.74, 0.62), 48), fx=0.20, fy=0.10)
    tela = Image.new("RGBA", (2048, 1152), (0, 0, 0, 0))
    tela.paste(cat, (180, 30), cat)
    salvar(_espelhar(tela), "harmonizado/catedral_nova_harm.png")
    # meio-termo: faixa de mausoleus/cerca/arvores com fade no topo
    meio = fonte.crop((0, 500, W, 990))
    meio = _fade_topo(estilizar(grade(meio, 0.8, 0.68), 56), 150)
    tela = Image.new("RGBA", (2048, 1152), (0, 0, 0, 0))
    tela.paste(meio, (0, 1152 - meio.height), meio)
    salvar(_espelhar(tela), "harmonizado/meio_novo_harm.png")
    # anjo focal separado (elemento do mundo, nao camada)
    anjo = fonte.crop((1430, 380, 1820, 970))
    salvar(fade_bordas(estilizar(grade(anjo, 0.88, 0.75), 56), fx=0.16, fy=0.08),
           "harmonizado/anjo_focal_harm.png")
    # mausoleu focal separado
    maus = fonte.crop((90, 420, 400, 920))
    salvar(fade_bordas(estilizar(grade(maus, 0.86, 0.72), 56), fx=0.16, fy=0.08),
           "harmonizado/mausoleu_focal_harm.png")
    # primeiro plano discreto: cantos escuros inferiores
    fg = Image.new("RGBA", (2048, 1152), (0, 0, 0, 0))
    esq = _fade_topo(grade(fonte.crop((0, 760, 420, H)), 0.55, 0.5), 160)
    dir_ = _fade_topo(grade(fonte.crop((W - 420, 760, W, H)), 0.55, 0.5), 160)
    fg.paste(esq, (0, 1152 - esq.height), esq)
    fg.paste(dir_, (2048 - 420, 1152 - dir_.height), dir_)
    salvar(_espelhar(fg), "harmonizado/primeiro_plano_novo_harm.png")
    # pedra do chao/plataformas da mesma arte (integracao de material)
    pedra = fonte.crop((300, 930, 1748, H)).resize((480, 300))
    salvar(_espelhar(estilizar(grade(pedra, 0.82, 0.7), 40)), "harmonizado/chao_harm.png")
    plat = fonte.crop((300, 930, 1748, 1060)).resize((960, 96))
    salvar(estilizar(grade(plat, 0.88, 0.72), 40), "harmonizado/plataforma_harm.png")


def estilizar(im, cores=56, forca=0.88):
    """Direcao do Weverton: recuar do realismo -> arte estilizada de jogo 2D.
    Paleta limitada (quantizacao), faixas de luz/sombra chapadas (posterizar),
    microdetalhe/textura fotografica reduzidos (blur leve pre-quantizacao),
    silhueta reforcada. Mantem alpha intacto."""
    rgba = im.convert("RGBA")
    alpha = rgba.getchannel("A")
    rgb = rgba.convert("RGB").filter(ImageFilter.GaussianBlur(0.7))
    quant = rgb.quantize(colors=cores, method=Image.MEDIANCUT).convert("RGB")
    quant = ImageOps.posterize(quant, 5)
    quant = ImageEnhance.Color(quant).enhance(1.08)
    quant = ImageEnhance.Contrast(quant).enhance(1.06)
    saida = Image.blend(rgb, quant, forca).convert("RGBA")
    saida.putalpha(alpha)
    return saida


def solidificar(im):
    """Preenche buracos/franjas internos do recorte (chefe solido, alpha=1
    no corpo) com a cor do pixel vizinho mais proximo."""
    arr = np.asarray(im).copy()
    mascara = arr[:, :, 3] > 40
    preenchido = ndimage.binary_fill_holes(mascara)
    buracos = preenchido & ~mascara
    # so buracos pequenos/medios (vaos legitimos entre bracos ficam)
    rotulos, n = ndimage.label(buracos)
    if n:
        tamanhos = ndimage.sum(buracos, rotulos, range(1, n + 1))
        manter = np.zeros_like(buracos)
        for i, t in enumerate(tamanhos, start=1):
            if t < 0.02 * mascara.sum():
                manter |= rotulos == i
        buracos = manter
    if buracos.any():
        _, indices = ndimage.distance_transform_edt(
            buracos, return_distances=True, return_indices=True)
        vizinho = arr[tuple(indices)]
        arr[buracos] = vizinho[buracos]
        arr[buracos, 3] = 255
    # corpo opaco: alpha interno fraco vira solido
    interno = ndimage.binary_erosion(preenchido, iterations=3)
    arr[interno, 3] = 255
    # curva de alpha: corpo solido, so a borda de 1-2px faz transicao
    arr[:, :, 3] = np.clip((arr[:, :, 3].astype(np.float32) - 25) * 2.4, 0, 255)
    out = Image.fromarray(arr, "RGBA")
    return grade(out, 1.14, 1.18, tinta=(1.05, 1.0, 0.98))


def ciclo_andar(im_base_normalizada, amplitude=7.0):
    """Deriva 4 quadros de locomoção por deformação interna consistente:
    manto/roupa com atraso (deslocamento horizontal crescente p/ baixo),
    pernas em contrafase e squash de peso ancorado na base.
    Nao e deslocar/balancar a imagem parada: cada quadro tem pixels novos
    com partes do corpo em posicoes relativas diferentes. Declarado como
    derivacao dos assets existentes (sem ciclo desenhado original)."""
    arr = np.asarray(im_base_normalizada).astype(np.float32)
    h, w = arr.shape[:2]
    ys, xs = np.mgrid[0:h, 0:w].astype(np.float32)
    quadros = []
    for k in range(4):
        fase = 2 * np.pi * k / 4.0
        prof = (ys / h) ** 2
        dx = amplitude * np.sin(fase + (ys / h) * 1.9) * prof
        pernas = np.clip((ys / h - 0.70) / 0.30, 0, 1)
        dx += amplitude * 0.9 * np.sin(fase) * pernas
        dy = -2.2 * abs(np.sin(fase)) * (ys / h)  # peso do passo
        mapa_x = xs - dx
        mapa_y = ys - dy
        saida = np.zeros_like(arr)
        for c in range(4):
            saida[:, :, c] = ndimage.map_coordinates(
                arr[:, :, c], [mapa_y, mapa_x], order=1, mode="constant")
        quadros.append(Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8), "RGBA"))
    return quadros


def main():
    gerar_fundo_novo()
    # ---- fundo quieto (camadas antigas mantidas como reserva) ----
    ceu = Image.open(os.path.join(A, "backgrounds/ceu_lua_artes.png")).convert("RGBA")
    ceu = ceu.filter(ImageFilter.GaussianBlur(18))
    ceu = grade(ceu, 0.55, 0.55)
    salvar(_espelhar(ceu), "harmonizado/ceu_harm.png")

    cat = Image.open(os.path.join(A, "backgrounds/catedral_artes.png")).convert("RGBA")
    cat = cat.filter(ImageFilter.GaussianBlur(1.6))
    salvar(_espelhar(grade(cat, 0.72, 0.62)), "harmonizado/catedral_harm.png")

    sil = Image.open(os.path.join(A, "backgrounds/camada_silhuetas.png")).convert("RGBA")
    sil = sil.filter(ImageFilter.GaussianBlur(2.5))
    salvar(_espelhar(grade(sil, 0.6, 0.5)), "harmonizado/silhuetas_harm.png")

    # chao/plataforma vem da arte nova (gerar_fundo_novo)

    fg = Image.open(os.path.join(A, "backgrounds/primeiro_plano_artes.png")).convert("RGBA")
    salvar(_espelhar(grade(fg, 0.6, 0.55)), "harmonizado/primeiro_plano_harm.png")

    # ---- props retangulares: vinheta + grade comum ----
    props = [
        ("backgrounds/cemiterio_android/anjo_novo.png", "harmonizado/anjo_novo_harm.png"),
        ("backgrounds/cemiterio_android/mausoleu_novo.png", "harmonizado/mausoleu_novo_harm.png"),
        ("backgrounds/cemiterio_android/arvore_nova.png", "harmonizado/arvore_nova_harm.png"),
        ("environments/cemetery/anjo_monumental.png", "harmonizado/anjo_monumental_harm.png"),
        ("environments/cemetery/arco_ruina.png", "harmonizado/arco_ruina_harm.png"),
        ("environments/cemetery/cruz_braseiro.png", "harmonizado/cruz_braseiro_harm.png"),
        ("environments/cemetery/arvore_morta.png", "harmonizado/arvore_morta_harm.png"),
        ("environments/cemetery/estandarte_1.png", "harmonizado/estandarte_harm.png"),
        ("tilesets/mausoleu_1.png", "harmonizado/mausoleu_1_harm.png"),
        ("tilesets/arco_portal.png", "harmonizado/arco_portal_harm.png"),
        ("props/bau.png", "harmonizado/bau_harm.png"),
        ("props/lapide_alta.png", "harmonizado/lapide_harm.png"),
    ]
    for entrada, saida in props:
        im = Image.open(os.path.join(A, entrada)).convert("RGBA")
        # alpha fantasma (~50% no retangulo inteiro) vira fundo de verdade
        arr = np.asarray(im).astype(np.float32)
        a = arr[:, :, 3] / 255.0
        arr[:, :, 3] = np.clip((a - 0.42) / 0.58, 0, 1) * 255
        im = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")
        salvar(fade_bordas(grade(im, 0.8, 0.68), fx=0.18, fy=0.12), saida)

    # altar/lamparina: recorta a coluna central (fragmento de tileset repetido)
    altar = Image.open(os.path.join(A, "tilesets/braseiro_altar.png")).convert("RGBA")
    w, h = altar.size
    salvar(fade_bordas(grade(altar.crop((int(w * 0.30), 0, int(w * 0.72), h)), 0.9, 0.8),
                       fx=0.22, fy=0.06), "harmonizado/braseiro_altar_harm.png")
    lamp = Image.open(os.path.join(A, "tilesets/lamparina_poste.png")).convert("RGBA")
    w, h = lamp.size
    salvar(fade_bordas(grade(lamp.crop((int(w * 0.18), 0, int(w * 0.85), h)), 0.9, 0.8),
                       fx=0.22, fy=0.06), "harmonizado/lamparina_harm.png")

    # ---- sprites limpos normalizados + pivos ----
    # Canvas uniforme por grupo; base do bbox na linha do chao e centroide
    # do corpo no centro: trocar de quadro nao afunda, nao flutua, nao salta.
    pivos = {}
    elias = ([f"elias_idle_{i}" for i in range(2, 5)]
             + [f"elias_marcha_{i}" for i in range(1, 9)]
             + [f"elias_ataque_{i}" for i in range(2, 6)]
             + [f"elias_chicote_{i}" for i in range(1, 5)]
             + ["elias_jump", "elias_fall", "elias_land", "elias_dodge",
                "elias_hurt", "elias_dead", "elias_magic", "elias_crouch",
                "elias_guard"])
    for nome in elias:
        im = limpar_sprite(f"characters/elias/{nome}.png")
        # marcha/idle: mesma altura de conteudo (cabeca nao pula entre quadros)
        alvo = 270.0 if ("marcha" in nome or "idle" in nome) else None
        tela, oy = normalizar(im, (700, 380), 373, alvo)
        salvar(tela, f"limpo/{nome}.png")
        pivos[f"{nome}.png"] = (0.0, oy)
    # inimigos: pose de ataque na mesma altura da pose base do mesmo tipo
    pares = [
        ("lobo", "enemies/lobo_1.png", None, (560, 280), 273),
        ("esqueleto", "enemies/esqueleto_1.png", "enemies/esqueleto_2.png", (560, 380), 373),
        ("zumbi", "enemies/zumbi_3.png", "enemies/zumbi_2.png", (560, 380), 373),
        ("bruxa", "enemies/bruxa_1.png", "enemies/bruxa_2.png", (560, 380), 373),
        ("gargula", "enemies/gargula_1.png", None, (560, 380), 373),
        ("rei", "bosses/rei_1.png", "bosses/rei_img05.png", (600, 620), 613),
    ]
    for tipo, base, ataque, tela_tam, base_y in pares:
        im = limpar_sprite(base)
        altura_base = im.split()[3].getbbox()[3] - im.split()[3].getbbox()[1]
        tela, oy = normalizar(im, tela_tam, base_y)
        if tipo == "rei":
            tela = solidificar(tela)
        nome_base = "rei_1.png" if tipo == "rei" else f"{tipo}_1.png" if tipo != "zumbi" else "zumbi_3.png"
        salvar(tela, f"limpo/{nome_base}")
        pivos[nome_base] = (0.0, oy)
        if ataque:
            im2 = limpar_sprite(ataque)
            tela2, oy2 = normalizar(im2, tela_tam, base_y, float(altura_base))
            if tipo == "rei":
                tela2 = solidificar(tela2)
            nome_at = "rei_ataque.png" if tipo == "rei" else f"{tipo}_2.png"
            salvar(tela2, f"limpo/{nome_at}")
            pivos[nome_at] = (0.0, oy2)
    # ciclos de locomocao derivados (4 quadros por tipo, incl. chefe)
    for tipo, nome_base in [("lobo", "lobo_1.png"), ("esqueleto", "esqueleto_1.png"),
                            ("zumbi", "zumbi_3.png"), ("bruxa", "bruxa_1.png"),
                            ("gargula", "gargula_1.png"), ("rei", "rei_1.png")]:
        base_im = Image.open(os.path.join(A, "limpo", nome_base)).convert("RGBA")
        amp = 9.0 if tipo == "rei" else 7.0
        for k, quadro in enumerate(ciclo_andar(base_im, amp), start=1):
            if tipo == "rei":
                quadro = solidificar(quadro)
            nome_q = f"{tipo}_andar_{k}.png"
            salvar(quadro, f"limpo/{nome_q}")
            pivos[nome_q] = pivos[nome_base]
    for entrada, saida in [("enemies/npc_padre.png", "limpo/npc_padre.png"),
                           ("enemies/npc_guardiao.png", "limpo/npc_guardiao.png")]:
        tela, oy = normalizar(limpar_sprite(entrada), (400, 420), 413)
        salvar(tela, saida)
        pivos[os.path.basename(saida)] = (0.0, oy)

    linhas = [
        "class_name Pivos",
        "extends RefCounted",
        "## Sprites normalizados (tools/harmonizar_assets.py): canvas uniforme",
        "## por grupo, base do bbox na linha do chao, centroide do corpo no",
        "## centro (pivo x = 0, sem clamp). Vector2(0, offset.y dos pes).",
        "const PIVOS := {",
    ]
    for nome in sorted(pivos):
        cx, oy = pivos[nome]
        linhas.append(f'\t"{nome}": Vector2({cx:.1f}, {oy:.1f}),')
    linhas += [
        "}",
        "",
        "static func aplicar(sprite: Sprite2D, caminho: String, facing: int) -> void:",
        "\tvar nome := caminho.get_file()",
        "\tvar p: Vector2 = PIVOS.get(nome, Vector2(0, -sprite.texture.get_height() / 2.0))",
        "\tsprite.offset = Vector2(-float(facing) * p.x, p.y)",
        "\tsprite.flip_h = facing < 0",
        "",
    ]
    destino = os.path.join(RAIZ, "scripts/systems/pivos.gd")
    with open(destino, "w") as f:
        f.write("\n".join(linhas))
    print("gerado scripts/systems/pivos.gd", len(pivos), "pivos")


if __name__ == "__main__":
    main()
