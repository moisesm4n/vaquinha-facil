"""Gera o ícone do app (Design 4.0) a partir de uma única geometria.

Saídas: drawables do ícone adaptativo, PNG de 512 px para a Play Store e,
com um caminho como argumento, uma folha de prévia. Precisa do Pillow:
python3 tool/icone/gerar_icone.py [previa.png]
"""

from pathlib import Path

from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parents[2]
RES = RAIZ / "android/app/src/main/res"
AZUL = "#1F4FA3"
BRANCO = "#FFFFFF"
TRACO = 4.5  # largura do traço, em dp do quadro de 108 dp
ESCALA = 0.86  # encolhe o desenho em volta do centro, com folga dentro da máscara
K = 0.5523  # aproximação de quarto de elipse por curva cúbica


def elipse(cx, cy, rx, ry):
    """Elipse fechada em curvas cúbicas (o VectorDrawable também lê A, o Pillow não)."""
    kx, ky = rx * K, ry * K
    return (
        f"M{cx - rx},{cy} "
        f"C{cx - rx},{cy - ky} {cx - kx},{cy - ry} {cx},{cy - ry} "
        f"C{cx + kx},{cy - ry} {cx + rx},{cy - ky} {cx + rx},{cy} "
        f"C{cx + rx},{cy + ky} {cx + kx},{cy + ry} {cx},{cy + ry} "
        f"C{cx - kx},{cy + ry} {cx - rx},{cy + ky} {cx - rx},{cy} Z"
    )


# Quadro de 108 dp; tudo fica no círculo de 66 dp (raio 33) em volta de 54,54.
TRACOS = [
    # Cabeça: testa arredondada que desce até o focinho.
    "M38,60 C35,48 36,36 44,31 C50,28 58,28 64,31 C72,36 73,48 70,60",
    # Chifres curtos, para não confundir com outro bicho.
    "M44,32 C39,31 36,28 36,23",
    "M64,32 C69,31 72,28 72,23",
    # Orelhas, deitadas para os lados.
    "M38,41 C33,36 26,36 25,41 C28,46 34,46 38,45",
    "M70,41 C75,36 82,36 83,41 C80,46 74,46 70,45",
    # Focinho.
    elipse(54, 68, 18, 11),
    # Mancha da testa em forma de check: "pago".
    "M47,39 L52,44 L61,35",
]
PREENCHIDOS = [
    elipse(46, 51, 3, 3),  # olhos
    elipse(62, 51, 3, 3),
    elipse(48, 68, 2.5, 3),  # narinas
    elipse(60, 68, 2.5, 3),
]


def _pontos(caminho):
    """Lista de polilinhas (pontos, fechada) de um caminho com M, L, C e Z."""
    partes, atual, fechado = [], [], False
    fichas = caminho.replace(",", " ").split()
    i, comando = 0, None
    while i < len(fichas):
        f = fichas[i]
        if f[0].isalpha():
            comando, f = f[0], f[1:]
            if comando == "Z":
                fechado = True
                i += 1
                continue
            if f:
                fichas[i] = f
            else:
                i += 1
                continue
        if comando == "M":
            if atual:
                partes.append((atual, fechado))
            atual, fechado = [(float(fichas[i]), float(fichas[i + 1]))], False
            i += 2
            comando = "L"
        elif comando == "L":
            atual.append((float(fichas[i]), float(fichas[i + 1])))
            i += 2
        elif comando == "C":
            p0 = atual[-1]
            p1, p2, p3 = [
                (float(fichas[i + j]), float(fichas[i + j + 1])) for j in (0, 2, 4)
            ]
            for n in range(1, 25):
                t = n / 24
                u = 1 - t
                atual.append(
                    tuple(
                        u**3 * a + 3 * u * u * t * b + 3 * u * t * t * c + t**3 * d
                        for a, b, c, d in zip(p0, p1, p2, p3)
                    )
                )
            i += 6
    if atual:
        partes.append((atual, fechado))
    return partes


def desenhar(tamanho, origem=0.0, lado=108.0, fundo=AZUL, cor=BRANCO):
    """Recorte [origem, origem+lado] do quadro de 108 dp em [tamanho] px."""
    s = 8  # superamostragem para bordas suaves
    escala = tamanho * s / lado
    img = Image.new("RGBA", (tamanho * s, tamanho * s), fundo or (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def px(p):
        x, y = (54 + (c - 54) * ESCALA for c in p)
        return ((x - origem) * escala, (y - origem) * escala)

    r = TRACO * ESCALA * escala / 2
    for caminho in TRACOS:
        for pontos, fechado in _pontos(caminho):
            pts = [px(p) for p in pontos] + ([px(pontos[0])] if fechado else [])
            d.line(pts, fill=cor, width=round(2 * r), joint="curve")
            for x, y in pts:  # pontas e junções arredondadas
                d.ellipse((x - r, y - r, x + r, y + r), fill=cor)
    for caminho in PREENCHIDOS:
        for pontos, _ in _pontos(caminho):
            d.polygon([px(p) for p in pontos], fill=cor)
    return img.resize((tamanho, tamanho), Image.LANCZOS)


def _vetor(cor):
    linhas = [
        '<?xml version="1.0" encoding="utf-8"?>',
        "<!-- Gerado por tool/icone/gerar_icone.py: edite o script, não este arquivo. -->",
        '<vector xmlns:android="http://schemas.android.com/apk/res/android"',
        '    android:width="108dp"',
        '    android:height="108dp"',
        '    android:viewportWidth="108"',
        '    android:viewportHeight="108">',
        f'    <group android:pivotX="54" android:pivotY="54" android:scaleX="{ESCALA}"',
        f'            android:scaleY="{ESCALA}">',
    ]
    for caminho in TRACOS:
        linhas += [
            "        <path",
            f'            android:pathData="{caminho}"',
            f'            android:strokeColor="{cor}"',
            f'            android:strokeWidth="{TRACO}"',
            '            android:strokeLineCap="round"',
            '            android:strokeLineJoin="round" />',
        ]
    for caminho in PREENCHIDOS:
        linhas += [
            "        <path",
            f'            android:pathData="{caminho}"',
            f'            android:fillColor="{cor}" />',
        ]
    return "\n".join(linhas + ["    </group>", "</vector>", ""])


def gerar_android():
    (RES / "drawable/ic_launcher_foreground.xml").write_text(_vetor(BRANCO))
    # O Android 13+ pinta a camada monocromática com a cor do tema.
    (RES / "drawable/ic_launcher_monochrome.xml").write_text(_vetor("#000000"))
    anydpi = RES / "mipmap-anydpi-v26"
    anydpi.mkdir(exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@color/ic_launcher_background" />\n'
        '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n'
        '    <monochrome android:drawable="@drawable/ic_launcher_monochrome" />\n'
        "</adaptive-icon>\n"
    )
    (RES / "values/ic_launcher_background.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        "<resources>\n"
        f'    <color name="ic_launcher_background">{AZUL}</color>\n'
        "</resources>\n"
    )


def _mascara(img, forma):
    lado = img.size[0]
    s = 4
    m = Image.new("L", (lado * s, lado * s), 0)
    d = ImageDraw.Draw(m)
    if forma == "círculo":
        d.ellipse((0, 0, lado * s - 1, lado * s - 1), fill=255)
    else:
        d.rounded_rectangle((0, 0, lado * s - 1, lado * s - 1), radius=lado * s * 0.3, fill=255)
    m = m.resize((lado, lado), Image.LANCZOS)
    saida = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    saida.paste(img, (0, 0), m)
    return saida


def gerar_previa(destino):
    """Folha com máscaras redonda e arredondada, tamanhos reais e monocromático."""
    folha = Image.new("RGBA", (920, 300), "#F7F8FB")
    visivel = dict(origem=18, lado=72)  # o launcher mostra os 72 dp do centro
    x = 20
    for forma in ("círculo", "quadrado"):
        folha.alpha_composite(_mascara(desenhar(192, **visivel), forma), (x, 20))
        x += 212
    for t in (96, 72, 48):
        folha.alpha_composite(_mascara(desenhar(t, **visivel), "círculo"), (x, 20))
        x += t + 20
    mono = desenhar(192, fundo="#DDE3EA", cor="#2A3A55", **visivel)
    folha.alpha_composite(_mascara(mono, "círculo"), (x, 20))
    # Quadro inteiro com a zona segura de 66 dp, para conferir margens.
    cheio = desenhar(72, fundo=AZUL)
    d = ImageDraw.Draw(cheio)
    c, r = 36, 66 / 108 * 72 / 2
    d.ellipse((c - r, c - r, c + r, c + r), outline="#FFB95C")
    folha.alpha_composite(cheio, (20, 224))
    folha.convert("RGB").save(destino)


if __name__ == "__main__":
    import sys

    gerar_android()
    loja = RAIZ / "android/play"
    loja.mkdir(exist_ok=True)
    desenhar(512, origem=18, lado=72).convert("RGB").save(loja / "icone-512.png")
    if len(sys.argv) > 1:
        gerar_previa(sys.argv[1])
