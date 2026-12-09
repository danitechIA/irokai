"""JSON settings of the user's apps (VS Code, Vesktop): read without breaking anything and save atomically.
If the file has comments (/* */ or //) or isn't valid JSON, it is NOT rewritten: json.dumps would delete its comments
for good. Exits with code 3 and a clear message."""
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
    """Reads, applies cambio(d) and saves. Returns whatever cambio returns. Exits with 3 if the file can't be touched."""
    try:
        d = leer(p)
    except NoSeToca as e:
        print(f"  ! {e}. Haz el cambio a mano o quita los comentarios y repite.", file=sys.stderr)
        sys.exit(3)
    r = cambio(d)
    guardar(p, d)
    return r
