#!/usr/bin/env python3
"""Irokai Store client (talks to the Store server). Network and files only; installing is done by "irokai perfil importar"
(share/perfil_escritorio.py: a fixed list of files and keys, nothing executable).

  tienda_cliente.py lista <server> [order] [search]          → JSON {presets: […]} (with "captura": local cached path)
  tienda_cliente.py bajar <server> <id> <destination.irokai>
  tienda_cliente.py subir <server> <licence> <package.irokai> <screenshot.jpg> <name> [description] [tags,comma] [author]
  tienda_cliente.py megusta|denunciar <server> <licence> <id> [reason]
<licence>: the ~/.config/irokai/licencia file (CLAVE=… and INSTANCIA=…).
"""
import base64, json, os, re, sys, urllib.error, urllib.parse, urllib.request
from pathlib import Path

CACHE = Path(os.environ.get("XDG_CACHE_HOME", Path.home() / ".cache")) / "irokai" / "tienda"
ID = re.compile(r"^[a-z0-9]{6,16}$")
UA = {"User-Agent": "Irokai-tienda/1"}


MAX_RESPUESTA = 32 * 1024 * 1024   # a profile with its wallpaper: ~27 MB at most


def instalacion():
    """The random install id (also used by the active-users counter): one count / one like per computer.
    (Irokai 3 has no licence file, so the old "instancia" was empty for everyone: they all looked like the same computer.)"""
    try:
        i = (Path.home() / ".local/state/irokai/.id-instalacion").read_text().strip()
        return i if re.fullmatch(r"[0-9a-f]{32}", i) else ""
    except OSError:
        return ""


def _pedir(url, datos=None, t=20):
    cab = dict(UA)
    if instalacion(): cab["X-Irokai-Id"] = instalacion()
    cuerpo = None
    if datos is not None:
        cuerpo = json.dumps(datos).encode(); cab["Content-Type"] = "application/json"
    try:
        with urllib.request.urlopen(urllib.request.Request(url, data=cuerpo, headers=cab), timeout=t) as r:
            datos = r.read(MAX_RESPUESTA + 1)   # capped
            if len(datos) > MAX_RESPUESTA:
                return 0, json.dumps({"error": "La respuesta de la tienda es demasiado grande"}).encode()
            return r.status, datos
    except urllib.error.HTTPError as e:
        return e.code, e.read(64 * 1024)
    except (urllib.error.URLError, TimeoutError, OSError) as e:
        return 0, json.dumps({"error": f"Sin conexión con la tienda ({e.__class__.__name__})"}).encode()


def licencia(ruta):
    d = {}
    try:
        for l in Path(ruta).read_text().splitlines():
            m = re.match(r'^(CLAVE|INSTANCIA)="?([^"]*)"?$', l.strip())
            if m: d[m.group(1)] = m.group(2)
    except OSError:
        pass
    return d.get("CLAVE", ""), d.get("INSTANCIA", "")


def lista(servidor, orden="tendencia", q=""):
    s, b = _pedir(f"{servidor.rstrip('/')}/tienda/lista?" + urllib.parse.urlencode({"orden": orden, "q": q}))
    try:
        d = json.loads(b or b"{}")
    except ValueError:
        d = {}
    if s in (404, 503):
        return {"presets": [], "error": "La tienda aún no está abierta"}
    if s != 200:
        return {"presets": [], "error": d.get("error", f"La tienda no responde ({s})")}
    CACHE.mkdir(parents=True, exist_ok=True)
    pres = []
    for p in d.get("presets", [])[:100]:
        if not isinstance(p, dict) or not ID.match(str(p.get("id", ""))): continue
        cap = CACHE / f"{p['id']}.jpg"
        if not cap.exists():                                   # screenshots are stored once (they don't change)
            cs, cb = _pedir(f"{servidor.rstrip('/')}/tienda/captura/{p['id']}")
            if cs == 200 and cb[:3] in (b"\xff\xd8\xff", b"\x89PN"): cap.write_bytes(cb)
        p["captura"] = str(cap) if cap.exists() else ""
        pres.append(p)
    return {"presets": pres}


def bajar(servidor, pid, destino, prueba=False):
    if not ID.match(pid): return "id no válido"
    s, b = _pedir(f"{servidor.rstrip('/')}/tienda/paquete/{pid}" + ("?prueba=1" if prueba else ""), t=40)
    if s != 200 or b[:2] != b"\x1f\x8b": return "No se pudo bajar (¿lo han retirado?)"
    Path(destino).write_bytes(b)
    return ""


def instancia(ruta):
    """Random anonymous id of this computer for the Store (created once; says nothing about you)."""
    f = Path(ruta)
    try:
        v = f.read_text().strip()
        if re.fullmatch(r"[0-9a-f-]{16,64}", v): return v
    except OSError:
        pass
    import uuid
    v = str(uuid.uuid4()); f.parent.mkdir(parents=True, exist_ok=True); f.write_text(v + "\n")
    return v


def subir(servidor, idfile, paquete, captura, nombre, descripcion="", etiquetas="", autor=""):
    inst = instancia(idfile)
    p, c = Path(paquete).read_bytes(), Path(captura).read_bytes()
    if len(p) > 1500 * 1024: return {"error": "El escritorio pesa demasiado (máx. 1,5 MB: sube sin el fondo)"}
    if len(c) > 600 * 1024: return {"error": "La captura pesa demasiado"}
    datos = {"instancia": inst, "nombre": nombre, "descripcion": descripcion, "autor": autor,
             "etiquetas": [e.strip() for e in etiquetas.split(",") if e.strip()],
             "paquete": base64.b64encode(p).decode(), "captura": base64.b64encode(c).decode()}
    s, b = _pedir(f"{servidor.rstrip('/')}/tienda/subir", datos, t=60)
    try: return json.loads(b or b"{}")
    except ValueError: return {"error": f"La tienda no responde ({s})"}


def main(a):
    if len(a) < 2: sys.exit(__doc__)
    orden, srv = a[0], a[1]
    if orden == "lista":
        print(json.dumps(lista(srv, a[2] if len(a) > 2 else "tendencia", a[3] if len(a) > 3 else ""), ensure_ascii=False))
    elif orden == "bajar":   # bajar <id> <destination> [--prueba]  (--prueba: not counted as a download)
        e = bajar(srv, a[2], a[3], "--prueba" in a[4:]); 
        if e: sys.exit(e)
    elif orden == "subir":
        r = subir(srv, *a[2:9])
        print(json.dumps(r, ensure_ascii=False))
        if r.get("error"): sys.exit(1)
    elif orden == "contar":  # contar <id>: you kept the one you were trying, so now it counts
        if not ID.match(a[2]): sys.exit("id no válido")
        s, _ = _pedir(f"{srv.rstrip('/')}/tienda/descarga/{a[2]}", {})
        if s != 200: sys.exit(1)
    elif orden in ("megusta", "denunciar"):
        clave, inst = licencia(a[2])
        s, b = _pedir(f"{srv.rstrip('/')}/tienda/{orden}", {"id": a[3], "instancia": instalacion() or inst or "anon", "motivo": a[4] if len(a) > 4 else ""})
        print(b.decode(errors="replace"))
        if s != 200: sys.exit(1)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv[1:])
