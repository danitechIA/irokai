#!/usr/bin/env python3
"""greetd de mentira para probar la pantalla de inicio de sesión de Irokai sin tocar el inicio de sesión de verdad.
Habla el mismo protocolo (JSON con la longitud delante, por un socket Unix: GREETD_SOCK).
La contraseña «irokai» entra; cualquier otra falla. Apunta cada mensaje en <registro> (una línea JSON por mensaje).
Uso: dev/greetd-falso.py <socket> <registro>"""
import json, os, socket, struct, sys

ruta, registro = sys.argv[1], sys.argv[2]
if os.path.exists(ruta):
    os.unlink(ruta)
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.bind(ruta); s.listen(4)

def leer(c):
    cab = c.recv(4)
    if len(cab) < 4:
        return None
    n = struct.unpack("=I", cab)[0]
    datos = b""
    while len(datos) < n:
        datos += c.recv(n - len(datos))
    return json.loads(datos)

def mandar(c, obj):
    b = json.dumps(obj).encode()
    c.sendall(struct.pack("=I", len(b)) + b)

while True:
    c, _ = s.accept()
    while True:
        m = leer(c)
        if m is None:
            break
        with open(registro, "a") as f:
            f.write(json.dumps(m) + "\n")
        t = m.get("type")
        if t == "create_session":
            mandar(c, {"type": "auth_message", "auth_message_type": "secret", "auth_message": "Password: "})
        elif t == "post_auth_message_response":
            if m.get("response") == "irokai":
                mandar(c, {"type": "success"})
            else:
                mandar(c, {"type": "error", "error_type": "auth_error", "description": "contraseña mala"})
        elif t in ("start_session", "cancel_session"):
            mandar(c, {"type": "success"})
        else:
            mandar(c, {"type": "error", "error_type": "error", "description": "no sé qué es " + str(t)})
    c.close()
