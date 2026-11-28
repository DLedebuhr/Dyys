#!/usr/bin/env python3
"""Converte os SVGs de nuvens (Frame_*.svg) no bloco MODELOS de FundoHoloNuvemModelos.gd.

Uso:  pip install svgpathtools shapely
      python3 converter_svg_nuvens.py Frame_86.svg Frame_87.svg ... > novos_modelos.txt

Regras do SVG: cada <path> é uma camada, na ordem de desenho. fill="#C9E4F4" vira capa 0 (FUNDO); qualquer outra
cor (ex.: white) vira capa 1 (FRENTE). Cada subcaminho vira um polígono. Cole o resultado dentro de MODELOS.
"""
import sys
from svgpathtools import parse_path
from shapely.geometry import Polygon
from xml.etree import ElementTree as ET

def converter(arquivo, nome):
    root = ET.parse(arquivo).getroot()
    ns = '{http://www.w3.org/2000/svg}'
    camadas, todos = [], []
    for el in root.iter(ns + 'path'):
        capa = 0 if (el.get('fill') or '').lower().startswith('#c9e4f4') else 1
        polys = []
        for sp in parse_path(el.get('d')).continuous_subpaths():
            pts = []
            for seg in sp:
                n = max(2, int(seg.length() / 4))
                pts += [(seg.point(k / n).real, seg.point(k / n).imag) for k in range(n)]
            pg = Polygon(pts).simplify(0.7, preserve_topology=True)
            if pg.is_valid and pg.area >= 20:
                c = list(pg.exterior.coords)[:-1]
                polys.append(c)
                todos += c
        camadas.append((capa, polys))
    xs, ys = [p[0] for p in todos], [p[1] for p in todos]
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    print('\t{')
    print(f'\t\t"nome": "{nome}",')
    print(f'\t\t"largura": {max(xs) - min(xs):.1f},')
    print(f'\t\t"altura": {max(ys) - min(ys):.1f},')
    print('\t\t"camadas": [')
    for capa, polys in camadas:
        if polys:
            print('\t\t\t{"capa": %d, "poligonos": [' % capa)
            for pg in polys:
                print('\t\t\t\t[' + ','.join(f'{x - cx:.1f},{y - cy:.1f}' for x, y in pg) + '],')
            print('\t\t\t]},')
    print('\t\t],')
    print('\t},')

if __name__ == '__main__':
    for i, arq in enumerate(sys.argv[1:], 1):
        converter(arq, f'Nuvem {i}')
