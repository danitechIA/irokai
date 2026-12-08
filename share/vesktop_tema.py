#!/usr/bin/env python3
"""Tema de Discord (Vesktop) sin lag al cambiar de colores.

El tema que genera Noctalia importa un CSS remoto (@import https://…). Cada vez
que el archivo del tema cambia, Vesktop lo recarga entero y vuelve a descargarlo:
eso es el tirón de unos segundos. Aquí lo partimos en dos:

  · themes/noctalia.theme.css → el tema con cada color sustituido por var(--irk-N).
    Solo se reescribe si cambia la ESTRUCTURA (casi nunca), así no se recarga.
  · quickCss.css → un bloque :root { --irk-N: #color } que Vesktop aplica en vivo.

Ahora: tema fijo (con los @import guardados en local) + colores en quickCss con fundido (@property).

Uso: vesktop_tema.py <css generado por noctalia> <carpeta vesktop>
"""
import os
import re
import sys

COLOR = re.compile(r"#[0-9a-fA-F]{3,8}\b|rgba?\(\s*[\d.%\s,/]+\)")
INI, FIN = "/* irokai-colores:inicio (generado, no editar) */", "/* irokai-colores:fin */"


def escribir_si_cambia(ruta, texto):
    try:
        if open(ruta, encoding="utf-8").read() == texto:
            return False
    except FileNotFoundError:
        pass
    # Se escribe SOBRE el mismo archivo (no con renombrado): Vesktop vigila el archivo
    # original y, si se sustituye por otro, deja de enterarse de los cambios.
    with open(ruta, "w", encoding="utf-8") as f:
        f.write(texto)
    return True


IMPORT = re.compile(r"@import\s+url\(['\"]?(https?://[^'\")]+)['\"]?\)\s*;")


def incrustar_imports(css, cache):
    """Descarga UNA vez los @import remotos y los mete dentro del tema: al recargarse
    el tema ya no hay que ir a internet (eso era el retraso de varios segundos)."""
    import hashlib
    import urllib.request

    def bajar(m):
        url = m.group(1)
        f = os.path.join(cache, "import-" + hashlib.md5(url.encode()).hexdigest()[:12] + ".css")
        if not os.path.exists(f):
            try:
                with urllib.request.urlopen(url, timeout=15) as r:
                    open(f, "wb").write(r.read())
            except Exception:
                return m.group(0)          # sin internet: se deja el @import tal cual
        return "/* " + url + " (copia local) */\n" + open(f, encoding="utf-8", errors="replace").read()

    return IMPORT.sub(bajar, css)


def main(origen, vesktop):
    css = open(origen, encoding="utf-8").read()
    colores = []

    def sustituir(m):
        colores.append(m.group(0))
        return f"var(--irk-{len(colores) - 1})"

    estatico = COLOR.sub(sustituir, css)
    temas = os.path.join(vesktop, "themes")
    os.makedirs(temas, exist_ok=True)
    estatico = incrustar_imports(estatico, os.path.dirname(os.path.abspath(origen)))
    # @import que quedaran (fuentes de Google, etc.): fuera de lugar ya no cuentan y obligarían a ir a internet
    estatico = re.sub(r"(?m)^\s*@import\s+url\([^)]*\)\s*;\s*$", "", estatico)
    escribir_si_cambia(os.path.join(temas, "noctalia.theme.css"), estatico)

    # Colores por quickCss: Vesktop lo actualiza en vivo SIN quitar los estilos (con un tema
    # aparte, recargaba todos los temas y se veía un «pantallazo»). Las variables se registran
    # con @property para que el cambio de color se haga con un fundido suave.
    dur = os.environ.get("IROKAI_DISCORD_FUNDIDO", "0.3s")
    props = "".join(f"@property --irk-{i} {{ syntax: '<color>'; inherits: true; initial-value: transparent; }}\n"
                    for i in range(len(colores)))
    trans = ", ".join(f"--irk-{i} {dur} ease" for i in range(len(colores)))
    bloque = (INI + "\n" + props + ":root {\n  transition: " + trans + ";\n"
              + "".join(f"  --irk-{i}: {c};\n" for i, c in enumerate(colores)) + "}\n" + FIN)
    qpath = os.path.join(vesktop, "settings", "quickCss.css")
    try:
        q = open(qpath, encoding="utf-8").read()
    except FileNotFoundError:
        q = ""
    if INI in q and FIN in q:
        q = q[:q.index(INI)] + bloque + q[q.index(FIN) + len(FIN):]
    else:
        q = (q.rstrip() + "\n\n" if q.strip() else "") + bloque + "\n"
    escribir_si_cambia(qpath, q)

    # solo el tema fijo; el de colores de la versión anterior sobra
    try:
        os.remove(os.path.join(temas, "irokai-colores.theme.css"))
    except FileNotFoundError:
        pass
    import json
    sp = os.path.join(vesktop, "settings", "settings.json")
    try:
        d = json.load(open(sp, encoding="utf-8"))
        if d.get("enabledThemes") != ["noctalia.theme.css"] or not d.get("useQuickCss"):
            d["enabledThemes"] = ["noctalia.theme.css"]
            d["useQuickCss"] = True
            json.dump(d, open(sp, "w", encoding="utf-8"), indent=4)
    except Exception:
        pass


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
