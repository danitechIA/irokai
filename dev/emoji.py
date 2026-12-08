#!/usr/bin/env python3
"""Genera shell/datos/emoji.json (modo emoji del lanzador) con los nombres y palabras en español de Unicode CLDR.
Datos: Unicode emoji-test.txt + CLDR annotations (es), licencia Unicode v3 (ver LEGAL.md).
Banderas de países: los nombres en español salen de iso-codes (/usr/share/iso-codes; CLDR las tiene en «annotationsDerived»).
Uso: dev/emoji.py <emoji-test.txt> <annotations-es.json>
     dev/emoji.py --solo-banderas      (rehace solo las banderas del emoji.json que ya hay)"""
import gettext, json, re, sys
from pathlib import Path

DESTINO = Path(__file__).resolve().parent.parent.joinpath("shell/datos/emoji.json")


def banderas():
    paises = json.load(open("/usr/share/iso-codes/json/iso_3166-1.json", encoding="utf-8"))["3166-1"]
    es = gettext.translation("iso_3166-1", localedir="/usr/share/locale", languages=["es"], fallback=True).gettext
    r = []
    for p in paises:
        e = "".join(chr(0x1F1E6 + ord(c) - ord("A")) for c in p["alpha_2"])
        nombre = es(p.get("common_name") or p["name"])
        r.append([e, "bandera: " + nombre, "bandera país " + p["alpha_2"].lower()])
    return sorted(r, key=lambda x: x[1])


# palabras de chat que CLDR no trae (se añaden a las del emoji)
EXTRA = {"😂": "jaja jajaja lol xd", "🤣": "jaja jajaja lol xd", "😆": "xd jaja", "👍": "ok vale like bien", "❤️": "amor love te quiero",
         "🔥": "top fuego", "😭": "llorar", "🙏": "gracias porfa por favor", "👀": "mirar ojos", "💀": "muerto me muero", "🥲": "sonrisa triste"}


def con_extra(lista):
    for x in lista:
        w = EXTRA.get(x[0])
        if w and w not in x[2]: x[2] = (x[2] + " " + w).strip()
    return lista


if sys.argv[1:] == ["--solo-banderas"]:
    salida = [x for x in json.loads(DESTINO.read_text(encoding="utf-8")) if not x[1].startswith("bandera: ")] + banderas()
    salida = con_extra(salida)
    DESTINO.write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(len(salida), "emojis"); sys.exit()

test, anot = sys.argv[1], json.load(open(sys.argv[2], encoding="utf-8"))["annotations"]["annotations"]
TONOS = {chr(c) for c in range(0x1F3FB, 0x1F400)}
salida, grupo = [], ""
for l in open(test, encoding="utf-8"):
    if l.startswith("# group:"):
        grupo = l.split(":", 1)[1].strip()
    m = re.match(r"^[0-9A-F ]+;\s*fully-qualified\s*#\s*(\S+)", l)
    if not m or grupo == "Component":
        continue
    e = m.group(1)
    if any(c in TONOS for c in e):           # sin las variantes de tono de piel (salen en el selector como «👍»)
        continue
    a = anot.get(e) or anot.get(e.replace("️", ""))
    if not a:
        continue
    nombre = (a.get("tts") or [""])[0]
    palabras = " ".join(w for w in a.get("default", []) if w != nombre)
    salida.append([e, nombre, palabras])
salida = con_extra(salida + banderas())
DESTINO.write_text(json.dumps(salida, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
print(len(salida), "emojis")
