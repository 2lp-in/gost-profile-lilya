#!/usr/bin/env python3
"""
Gera o card social (Open Graph) do perfil Lilya no modelo novo da Banca
(GOST §9.3, lumen/banca `docs/dev/modelo-de-banner.md`, ticket #39):

- 1200x630 px, fundo temático do projeto (flor lilás sobre roxo profundo);
- só nome + tagline curta impressos: "lilya — o perfil operacional da norma";
- sem badges de linguagem/licença/categoria, sem URLs impressas, sem
  rodapé com meta/licença/autoria, sem dados que envelhecem (versões).

O ficheiro canónico em `site/assets/og_preview.png` é byte a byte o banner
da Banca (`https://banca.2lp.in/assets/banners/lilya-banner.png`,
sha256 12f24e8608cfbabc378bead63a4741b0c9da446084a8d7c4e46dbc94f10a7552).
Este gerador reproduz a mesma cena/modelo localmente, para regeneração
sem rede; o gerador antigo (grade universal, badge, URL e rodapé
impressos) foi aposentado por violar o modelo, como na Banca.
"""

import os
from PIL import Image, ImageDraw, ImageFont

WIDTH, HEIGHT = 1200, 630
NAME = "lilya"
TAGLINE = "— o perfil operacional da norma"


def _font(bold, size):
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold
        else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf" if bold
        else "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
    ]
    path = next((f for f in candidates if os.path.exists(f)), None)
    return ImageFont.truetype(path, size) if path else ImageFont.load_default()


def create_og_image(output_path="site/assets/og_preview.png"):
    # Fundo temático: gradiente vertical roxo profundo.
    base = Image.new("RGB", (WIDTH, HEIGHT), (43, 27, 74))
    draw = ImageDraw.Draw(base)
    for y in range(HEIGHT):
        t = y / HEIGHT
        draw.line([(0, y), (WIDTH, y)], fill=(
            int(35 + 25 * t), int(20 + 18 * t), int(64 + 30 * t)))

    # Cena temática: flor lilás (pétalas, miolo amarelo, caule verde),
    # dentro da zona segura central.
    cx, cy, r = WIDTH // 2, 190, 52
    petal = (206, 171, 246)
    for dx, dy in [(0, -62), (58, -30), (58, 34), (0, 66), (-58, 34), (-58, -30)]:
        draw.ellipse([cx + dx - 62, cy + dy - 40, cx + dx + 62, cy + dy + 40],
                     fill=petal)
    draw.rectangle([cx - 4, cy + 20, cx + 4, cy + 128], fill=(110, 199, 140))
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(253, 203, 110))

    # Só nome + tagline curta (modelo da Banca).
    f_name = _font(True, 118)
    f_tag = _font(False, 40)
    box = draw.textbbox((0, 0), NAME, font=f_name)
    x = (WIDTH - (box[2] - box[0])) // 2
    draw.text((x + 5, 363), NAME, font=f_name, fill=(178, 148, 230))
    draw.text((x, 358), NAME, font=f_name, fill=(255, 255, 255))
    box = draw.textbbox((0, 0), TAGLINE, font=f_tag)
    draw.text(((WIDTH - (box[2] - box[0])) // 2, 508), TAGLINE,
              font=f_tag, fill=(240, 235, 250))

    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    base.save(output_path, format="PNG", optimize=True)
    size_kb = os.path.getsize(output_path) / 1024
    print(f"Card OG Lilya (modelo Banca) gerado: {output_path} "
          f"({WIDTH}x{HEIGHT}, {size_kb:.1f} KB)")


if __name__ == "__main__":
    create_og_image()
