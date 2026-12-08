"""Ajustes JSON de las apps del usuario (VS Code, Vesktop): leer sin romper nada y guardar de forma atómica.
Si el archivo tiene comentarios (/* */ o //) o no es JSON válido, NO se reescribe: json.dumps borraría sus comentarios
para siempre, y antes se escribía «Listo» aunque hubiese fallado. Se sale con código 3 y un mensaje claro."""
import json, os, re, sys
from escritura import escribir


class NoSeToca(Exception):
    pass


def leer(p):
    if not os.path.exists(p):
        return {}
    t = open(p, encoding="utf-8").read()
    if re.search(r'^\s*//|/\*|[,{\[]\s*//', t, flags=re.M):
        raise NoSeToca(f"{p} tiene comentarios: Irokai no lo reescribe para no borrarlos")
    try:
        d = json.loads(re.sub(r',(\s*[}\]])', r'\1', t) or "{}")
    except ValueError as e:
        raise NoSeToca(f"{p} no es un JSON válido ({e}): Irokai no lo toca")
    if not isinstance(d, dict):
        raise NoSeToca(f"{p} no tiene la forma esperada: Irokai no lo toca")
    return d


def guardar(p, d):
    escribir(p, json.dumps(d, indent=4, ensure_ascii=False) + "\n")


def editar(p, cambio):
    """Lee, aplica cambio(d) y guarda. Devuelve lo que devuelva cambio. Sale con 3 si el archivo no se puede tocar."""
    try:
        d = leer(p)
    except NoSeToca as e:
        print(f"  ! {e}. Haz el cambio a mano o quita los comentarios y repite.", file=sys.stderr)
        sys.exit(3)
    r = cambio(d)
    guardar(p, d)
    return r
