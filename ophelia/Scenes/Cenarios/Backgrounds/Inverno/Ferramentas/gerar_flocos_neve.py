#!/usr/bin/env python3
"""Gera os atlas de flocos de neve (9 colunas x 1 linha, células 128x128) a partir do SVG enviado (3x3 flocos).
Saída em ../Recursos/Neve/: FlocosNeve_Longe.png, _Meio.png, _Perto.png (branco com alfa; o jogo pinta com modulate).
Uso: python3 gerar_flocos_neve.py   (precisa de Pillow, numpy e matplotlib)
Para mudar o desfoque ou o tamanho do floco na célula, edite VARIANTES (sigma em pixels; fracao = parte da célula ocupada)."""
import os
import re

import matplotlib
import numpy as np
from PIL import Image, ImageFilter

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
from matplotlib.patches import PathPatch  # noqa: E402
from matplotlib.path import Path  # noqa: E402

AQUI = os.path.dirname(os.path.abspath(__file__))
SVG = os.path.join(AQUI, "..", "Recursos", "Neve", "FlocosNeve.svg")
SAIDA = os.path.join(AQUI, "..", "Recursos", "Neve")
CELULA = 128
SUPER = 4
K = 0.1 * 1.3333333
# Recorte de cada floco no SVG (x, y, largura, altura), em pixels do SVG de 1600x1600.
REGIOES = [(180, 166, 332, 377), (631, 159, 343, 390), (1083, 154, 350, 401),
           (182, 622, 330, 376), (636, 646, 331, 338), (1094, 623, 328, 375),
           (167, 1086, 360, 360), (647, 1089, 311, 355), (1104, 1089, 311, 353)]
# nome: (sigma do desfoque em px da célula, fração da célula ocupada pelo floco)
VARIANTES = {"Longe": (0.7, 0.62), "Meio": (0.0, 0.72), "Perto": (2.6, 0.50)}


def tokens(d):
    return re.findall(r"[A-Za-z]|-?\d*\.?\d+(?:e-?\d+)?", d)


def caminho(d):
    """Converte o atributo d do SVG em vértices e códigos do matplotlib (coordenadas já em pixels do SVG)."""
    t = tokens(d)
    i = 0
    cmd = None
    cur = (0.0, 0.0)
    ini = (0.0, 0.0)
    vs, cs = [], []

    def num():
        nonlocal i
        v = float(t[i])
        i += 1
        return v

    def px(x, y):
        return (x * K, 1600 - y * K)

    while i < len(t):
        if re.match(r"[A-Za-z]", t[i]):
            cmd = t[i]
            i += 1
        rel = cmd.islower()
        c = cmd.upper()
        if c == "Z":
            vs.append(px(*ini))
            cs.append(Path.CLOSEPOLY)
            cur = ini
            continue
        if c == "M":
            x, y = num(), num()
            if rel:
                x += cur[0]
                y += cur[1]
            vs.append(px(x, y))
            cs.append(Path.MOVETO)
            cur = (x, y)
            ini = cur
            cmd = "l" if rel else "L"
        elif c == "L":
            x, y = num(), num()
            if rel:
                x += cur[0]
                y += cur[1]
            vs.append(px(x, y))
            cs.append(Path.LINETO)
            cur = (x, y)
        elif c == "H":
            x = num()
            x = x + cur[0] if rel else x
            cur = (x, cur[1])
            vs.append(px(*cur))
            cs.append(Path.LINETO)
        elif c == "V":
            y = num()
            y = y + cur[1] if rel else y
            cur = (cur[0], y)
            vs.append(px(*cur))
            cs.append(Path.LINETO)
        elif c == "C":
            v = [num() for _ in range(6)]
            if rel:
                v = [v[0] + cur[0], v[1] + cur[1], v[2] + cur[0], v[3] + cur[1], v[4] + cur[0], v[5] + cur[1]]
            for a in range(3):
                vs.append(px(v[a * 2], v[a * 2 + 1]))
                cs.append(Path.CURVE4)
            cur = (v[4], v[5])
        else:
            raise ValueError("comando SVG não suportado: " + cmd)
    return vs, cs


def desenhar_celula(vertices, codigos, cx, cy, lado):
    """Desenha um floco branco sobre preto em alta resolução e devolve o canal de luminância reduzido."""
    fig = plt.figure(figsize=(1, 1), dpi=CELULA * SUPER, facecolor="black")
    ax = fig.add_axes([0, 0, 1, 1])
    ax.axis("off")
    ax.set_facecolor("black")
    ax.set_xlim(cx - lado / 2, cx + lado / 2)
    ax.set_ylim(cy + lado / 2, cy - lado / 2)
    if vertices:
        ax.add_patch(PathPatch(Path(vertices, codigos), facecolor="white", edgecolor="none", antialiased=True))
    fig.canvas.draw()
    luminancia = np.asarray(fig.canvas.buffer_rgba())[:, :, 0]
    plt.close(fig)
    return Image.fromarray(luminancia).resize((CELULA, CELULA), Image.LANCZOS)


def main():
    s = open(SVG, encoding="utf-8").read()
    achados = re.findall(r'<path\s+id="path\d+"\s+style="[^"]*"\s+d="([^"]*)"', s, flags=re.S)
    grupos = [([], []) for _ in REGIOES]
    for d in achados:
        vs, cs = caminho(d)
        xs = [p[0] for p in vs]
        ys = [p[1] for p in vs]
        cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
        for k, (x, y, w, h) in enumerate(REGIOES):
            if x <= cx <= x + w and y <= cy <= y + h:
                grupos[k][0].extend(vs)
                grupos[k][1].extend(cs)
                break
    for nome, (sigma, fracao) in VARIANTES.items():
        atlas = Image.new("RGBA", (CELULA * len(REGIOES), CELULA), (255, 255, 255, 0))
        for k, (x, y, w, h) in enumerate(REGIOES):
            lado = max(w, h) / fracao
            cinza = desenhar_celula(grupos[k][0], grupos[k][1], x + w / 2, y + h / 2, lado)
            if sigma > 0:
                cinza = cinza.filter(ImageFilter.GaussianBlur(sigma))
            celula = Image.new("RGBA", (CELULA, CELULA), (255, 255, 255, 0))
            celula.putalpha(cinza)
            atlas.paste(celula, (k * CELULA, 0))
        destino = os.path.join(SAIDA, "FlocosNeve_%s.png" % nome)
        atlas.save(destino)
        print("gerado", destino)


if __name__ == "__main__":
    main()
