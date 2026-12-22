#!/usr/bin/env python3
"""Discord (Vesktop) theme without lag when colours change.

The generated theme imports a remote CSS (@import https://…). Every time the theme file changes, Vesktop reloads
it completely and downloads it again: that's the few-second hitch. So it's split in two:

  · themes/noctalia.theme.css → the theme with every colour replaced by var(--irk-N).
    Only rewritten when its STRUCTURE changes (almost never), so it isn't reloaded.
  · quickCss.css → a :root { --irk-N: #colour } block that Vesktop applies live.

Result: a fixed theme (with its @imports stored locally) + colours in quickCss with a crossfade (@property).

Usage: vesktop_tema.py <generated css> <vesktop folder>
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
    # Written IN PLACE (not via rename): Vesktop watches the original file and, if it's replaced
    # by another one, stops noticing changes.
    with open(ruta, "w", encoding="utf-8") as f:
        f.write(texto)
    return True


IMPORT = re.compile(r"@import\s+url\(['\"]?(https?://[^'\")]+)['\"]?\)\s*;")


def incrustar_imports(css, cache):
    """Downloads the remote @imports ONCE and inlines them into the theme, so a reload no longer needs
    the network (that was the several-second delay)."""
    import hashlib
    import urllib.request

    def bajar(m):
        url = m.group(1)
        f = os.path.join(cache, "import-" + hashlib.md5(url.encode()).hexdigest()[:12] + ".css")
        if not os.path.exists(f) or not os.path.getsize(f):
            try:
                with urllib.request.urlopen(url, timeout=15) as r:
                    datos = r.read()       # (read first: a cut connection left an empty file, and it was never downloaded again)
                if not datos: return m.group(0)
                with open(f + ".tmp", "wb") as s: s.write(datos)
                os.replace(f + ".tmp", f)
            except Exception:
                return m.group(0)          # offline: leave the @import as it is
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
    # leftover @imports (Google fonts, etc.): out of place they don't apply and would force a network trip
    estatico = re.sub(r"(?m)^\s*@import\s+url\([^)]*\)\s*;\s*$", "", estatico)
    escribir_si_cambia(os.path.join(temas, "noctalia.theme.css"), estatico)

    # Colours through quickCss: Vesktop updates it live WITHOUT dropping the styles (with a separate theme
    # it reloaded every theme and the window flashed). The variables are registered with @property
    # so a colour change is a smooth crossfade.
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

    # only the fixed theme; the previous version's colours theme is no longer needed
    try:
        os.remove(os.path.join(temas, "irokai-colores.theme.css"))
    except FileNotFoundError:
        pass
    import json
    sp = os.path.join(vesktop, "settings", "settings.json")
    try:
        d = json.load(open(sp, encoding="utf-8"))
        temas_on = d.get("enabledThemes") or []
        # the first time ours replaces whatever was on; after that, the ones the user adds next to it are left alone
        quiero = [x for x in temas_on if x != "irokai-colores.theme.css"] if "noctalia.theme.css" in temas_on else ["noctalia.theme.css"]
        if temas_on != quiero or not d.get("useQuickCss"):
            d["enabledThemes"] = quiero
            d["useQuickCss"] = True
            json.dump(d, open(sp, "w", encoding="utf-8"), indent=4)
    except Exception:
        pass


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
