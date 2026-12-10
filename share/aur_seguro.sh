#!/bin/bash
# aur_seguro.sh PAQUETE... → prints (one per line) only the packages that are safe to install from the AUR:
# listed in aur-de-confianza.txt AND still maintained by the listed person. Others go to stderr with the reason.
# Fails closed: without network or with an unexpected answer, nothing is approved.
lista="$(dirname "$(readlink -f "$0")")/aur-de-confianza.txt"
[ $# -gt 0 ] || exit 0
q=""; for p in "$@"; do q="$q&arg[]=$p"; done
json="$(curl -fsS --max-time 15 "https://aur.archlinux.org/rpc/v5/info?${q#&}")" || { echo "AUR no responde: no se instala nada de AUR" >&2; exit 1; }
python3 -I - "$lista" "$json" "$@" <<'PY'
import json, sys
lista, datos, pedidos = sys.argv[1], sys.argv[2], sys.argv[3:]
fiables = {}
for linea in open(lista, encoding="utf-8"):
    linea = linea.split("#", 1)[0].split()
    if len(linea) == 2: fiables[linea[0]] = linea[1]
try: actual = {r["Name"]: r.get("Maintainer") for r in json.loads(datos)["results"]}
except Exception: sys.exit("respuesta rara de AUR: no se instala nada de AUR")
for p in pedidos:
    if p not in fiables: print(f"{p}: no está en la lista de AUR de confianza, no se instala", file=sys.stderr)
    elif p not in actual: print(f"{p}: ya no existe en AUR, no se instala", file=sys.stderr)
    elif actual[p] != fiables[p]: print(f"{p}: ha cambiado de mantenedor ({actual[p]}), no se instala por seguridad", file=sys.stderr)
    else: print(p)
PY
