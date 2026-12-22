#!/usr/bin/env python3
"""Interface text, for translating it. Usage: dev/idioma.py faltan | envolver
faltan     every visible Spanish string that share/idiomas/en.json doesn't have (JSON list)
envolver   in the QML files, "Texto" → Idioma.t("Texto") for each string the dictionary has
Data tables (Esquema.js, Catalogo.js, Looks.js…) aren't wrapped: whoever draws them calls Idioma.t."""
import json, re, sys
from pathlib import Path

R = Path(__file__).resolve().parents[1]
SHELL, DIC = R / "shell", R / "share/idiomas/en.json"
FUERA = {"prueba-ajustes.qml", "PruebaUI.qml", "emoji.json", "Idioma.qml"}
AL_DIBUJAR = {"KanjiW.qml"}   # tables inside a QML file, translated where they're drawn: never wrapped
# a comment, a regex-free string or a template: walked in order, so a // inside a string isn't taken for a comment
TROZO = re.compile(r'//[^\n]*|/\*.*?\*/|`(?:[^`\\]|\\.)*`|\'(?:[^\'\\\n]|\\.)*\'|"((?:[^"\\\n]|\\.)*)"', re.S)
HUMANA = re.compile(r"[A-ZÁÉÍÓÚÑ¿¡«][a-záéíóúñ]+|[a-záéíóúñ]{2,} [a-záéíóúñ(«]{1,}|[A-ZÁÉÍÓÚÑ]{4,}|[áéíóúñ]")
ORDEN = re.compile(r"(execDetached|enTerminal|ejecutar|orden|command|irokai|exec)\b[^;\n]*$")


def cadenas(t):
    for m in TROZO.finditer(t):
        if m.group(1) is not None: yield m


def visible(t, m):
    s = m.group(1)
    if not HUMANA.search(s) or re.search(r"^(\.\.?/|/|~|https?:|file:|image:|#|--)|\.(qml|js|png|svg|py|sh|json)$|\$[1-9(@{\\]|\bexec\b|printf|; (do|then|done|fi|else|exit|echo|rm|sleep|cp|mv|\[|printf|command)\b|;;|&&", s): return False
    linea = t[t.rfind("\n", 0, m.start()) + 1:m.start()]; tras = t[m.end():m.end() + 6]
    if re.search(r"(===?|!==?|\bcase|indexOf\(|startsWith\(|endsWith\(|\bimport|target:|id:|family:|split\(|join\(|console\.\w+\()\s*$", linea): return False
    if re.match(r"\s*(===?|!==?)", tras): return False
    if re.match(r"\s*:", tras) and not re.search(r"\?[^:]*$", linea): return False      # an object key, not a ternary
    if re.search(r"console\.\w+\(|\bcommand:|WlrLayershell|Quickshell\.env|font\.family|namespace", linea): return False
    o = ORDEN.search(linea)
    if o and linea[o.start():].count("[") > linea[o.start():].count("]"): return False   # an argument of a command
    return True


def dentro(t, i):
    """Is position i already inside an Idioma.t(…)?"""
    linea = t[t.rfind("\n", 0, i) + 1:i]; j = linea.rfind("Idioma.t(")
    return j >= 0 and linea[j:].count("(") > linea[j:].count(")")


def archivos(*ext): return sorted(p for p in SHELL.rglob("*") if p.suffix in ext and p.name not in FUERA)


def main():
    dic = json.loads(DIC.read_text(encoding="utf-8")) if DIC.exists() else {}
    if sys.argv[1:] == ["faltan"]:
        vistas = {}
        for p in archivos(".qml", ".js"):
            t = p.read_text(encoding="utf-8")
            for m in cadenas(t):
                if visible(t, m):
                    s = json.loads('"' + re.sub(r"\\(?![\"\\/bfnrtu])", "", m.group(1)) + '"')
                    if s not in dic: vistas.setdefault(s, p.name)
        print(json.dumps(vistas, ensure_ascii=False, indent=0))
    elif sys.argv[1:] == ["envolver"]:
        n = 0
        for p in archivos(".qml"):
            t = p.read_text(encoding="utf-8"); out, i = [], 0
            if p.name in AL_DIBUJAR or not re.search(r'import "[./]*nucleo"', t): continue
            for m in cadenas(t):
                s = json.loads('"' + re.sub(r"\\(?![\"\\/bfnrtu])", "", m.group(1)) + '"')
                if s in dic and visible(t, m) and not dentro(t, m.start()):
                    out += [t[i:m.start()], "Idioma.t(", m.group(0), ")"]; i = m.end(); n += 1
            if out: p.write_text("".join(out) + t[i:], encoding="utf-8")
        print(n, "cadenas envueltas")
    else: sys.exit(__doc__)


if __name__ == "__main__": main()
