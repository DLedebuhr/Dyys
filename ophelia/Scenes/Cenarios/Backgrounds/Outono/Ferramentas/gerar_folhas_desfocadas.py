#!/usr/bin/env python3
"""Gera as folhas desfocadas do fundo de Outono (3 folhas de sprites, uma por camada de profundidade).

Cada folha de sprites tem 8 colunas (as 8 silhuetas das folhas do jogo) em células de 160 x 160 px. As folhas são
BRANCAS/CINZA-CLARAS (com nervuras em cinza): o jogo as pinta com as cores da paleta (modulação), então a nervura e
a metade sombreada continuam aparecendo mais escuras que o resto. A desfocagem usa alfa pré-multiplicado
(sem bordas escuras).

Uso:  python3 gerar_folhas_desfocadas.py [pasta_de_saida]      (precisa de Pillow e numpy)
Para mudar a desfocagem, edite SIGMAS (em pixels da textura; no jogo ela é escalada pelo tamanho da folha).
"""
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CELULA = 160
SUPER = 4
COMPRIMENTO = 88.0  # comprimento da folha dentro da célula (a folha ocupa ~55% da célula)
SIGMAS = {"Longe": 5.0, "Meio": 1.8, "Perto": 5.5}


def bordo(lobulos, vale):
    pontos = []
    for i in range(72):
        a = math.tau * i / 72
        forte = abs(math.cos(lobulos * 0.5 * a)) ** 0.75
        dente = 1.0 + (0.07 if i % 2 == 0 else -0.04)
        r = 0.5 * (vale + (1 - vale) * forte) * dente
        pontos.append((math.cos(a) * r, math.sin(a) * r))
    return pontos


def alongada(meia, expoente, serra=0.0, dentes=0.0, onda=0.0, ondas=0.0):
    cima, baixo = [], []
    for i in range(29):
        t = i / 28
        largura = meia * max(math.sin(math.pi * t ** expoente), 0.0) ** 0.9
        fator = 1.0
        if serra > 0:
            fator += serra * (1.0 if (t * dentes) % 1.0 < 0.5 else -0.4)
        if onda > 0:
            fator += onda * math.sin(t * math.tau * ondas)
        cima.append((-0.5 + t, -largura * fator))
        baixo.append((-0.5 + t, largura * fator))
    return cima + baixo[-2:0:-1]


FORMAS = [
    bordo(5.0, 0.46),
    alongada(0.25, 0.8, 0.10, 16.0),
    alongada(0.27, 0.8, 0.0, 0.0, 0.2, 3.5),
    alongada(0.31, 0.65),
    alongada(0.22, 0.85),
    alongada(0.18, 0.9, 0.12, 12.0),
    alongada(0.25, 0.75),
    bordo(7.0, 0.5),
]


def inicio_talo(i):
    return -0.2 if i in (0, 7) else -0.5


def desenhar_folha(indice):
    n = CELULA * SUPER
    img = Image.new("L", (n, n), 0)
    mascara = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(img)
    dm = ImageDraw.Draw(mascara)
    escala = COMPRIMENTO * SUPER
    c = n / 2

    def p(x, y):
        return (c + x * escala, c + y * escala)

    contorno = [p(x, y) for x, y in FORMAS[indice]]
    inicio = inicio_talo(indice)
    dm.polygon(contorno, fill=255)
    # talo
    dm.line([p(inicio, 0), p(-0.68, 0.04)], fill=255, width=int(0.05 * escala))
    d.line([p(inicio, 0), p(-0.68, 0.04)], fill=150, width=int(0.05 * escala))
    # corpo claro e metade inferior sombreada
    d.polygon(contorno, fill=255)
    sombra = Image.new("L", (n, n), 0)
    ImageDraw.Draw(sombra).rectangle([0, c, n, n], fill=255)
    cinza = Image.new("L", (n, n), 214)
    img.paste(cinza, mask=Image.composite(mascara, Image.new("L", (n, n), 0), sombra))
    # nervuras
    largura = max(2, int(0.03 * escala))
    d.line([p(inicio, 0), p(0.4, 0)], fill=140, width=int(0.045 * escala))
    if indice in (0, 7):
        for ang in (-0.9, -0.45, 0.45, 0.9):
            fim = (inicio + math.cos(ang) * 0.4, math.sin(ang) * 0.4)
            d.line([p(inicio, 0), p(*fim)], fill=140, width=largura)
    else:
        for lado in (-1, 1):
            for x in (-0.25, -0.02, 0.2):
                d.line([p(x, 0), p(x + 0.14, lado * 0.15)], fill=140, width=largura)
    rgba = Image.merge("RGBA", (img, img, img, mascara))
    return rgba.resize((CELULA, CELULA), Image.LANCZOS)


def desfocar(imagem, sigma):
    a = np.asarray(imagem).astype(np.float32) / 255.0
    alfa = a[..., 3]
    pre = a[..., :3] * alfa[..., None]
    canais = [np.asarray(Image.fromarray((pre[..., k] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(sigma))).astype(np.float32) / 255.0 for k in range(3)]
    alfa_b = np.asarray(Image.fromarray((alfa * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(sigma))).astype(np.float32) / 255.0
    rgb = np.stack(canais, axis=-1) / np.maximum(alfa_b[..., None], 1e-4)
    saida = np.concatenate([np.clip(rgb, 0, 1), alfa_b[..., None]], axis=-1)
    return Image.fromarray((saida * 255 + 0.5).astype(np.uint8), "RGBA")


def main():
    destino = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "Recursos" / "Folhas"
    destino.mkdir(parents=True, exist_ok=True)
    celulas = [desenhar_folha(i) for i in range(len(FORMAS))]
    for nome, sigma in SIGMAS.items():
        folha = Image.new("RGBA", (CELULA * len(FORMAS), CELULA), (0, 0, 0, 0))
        for i, celula in enumerate(celulas):
            folha.paste(desfocar(celula, sigma), (i * CELULA, 0))
        caminho = destino / f"FolhasDesfocadas_{nome}.png"
        folha.save(caminho)
        print("gerado", caminho)


if __name__ == "__main__":
    main()
