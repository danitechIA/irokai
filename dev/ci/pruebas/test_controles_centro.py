"""Controles y rejilla del Centro: lista desplegable con más de 4 opciones, bloques por sección, cabecera fija, iconos sin fuente."""
import json, os, re, shutil, subprocess, unittest
REPO = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
leer = lambda *p: open(os.path.join(REPO, "shell", *p), encoding="utf-8").read()


class Controles(unittest.TestCase):
    def test_mas_de_cuatro_es_lista(self):
        q = leer("componentes", "Opciones.qml")
        self.assertIn("lista: opciones.length > 4", q)
        self.assertIn("Popup", q)
        self.assertNotIn("raiz.idx + 1", q)          # nada de ir de una en una

    def test_grupos_de_la_barra_lateral(self):
        q = leer("modulos", "centro", "CentroPanel.qml")
        ini = q.index("readonly property var pestanas"); trozo = q[ini:q.index("onAbriendo", ini)]
        grupos = re.findall(r'\["(\w+)", "[^"]+", [^\[\]]*?, Idioma\.t\("(\w+)"\)\]', trozo)
        self.assertEqual([g[1] for g in grupos], ["Aspecto", "Sistema", "Escritorios"])
        self.assertEqual(len(re.findall(r'\["\w+", "', trozo)), 14)   # no se pierde ninguna pestaña

    def test_restablecer_guarda_su_hueco_antes_del_control(self):
        q = leer("modulos", "centro", "Fila.qml")
        self.assertIn("visible: !!raiz.f.clave; implicitWidth: 30", q)
        self.assertLess(q.index("Ajustes.restablecer(raiz.f.clave)"), q.index('raiz.f.tipo === "interruptor"; visible'))

    @unittest.skipUnless(shutil.which("node"), "hace falta node")
    def test_luna_e_iconos(self):
        js = "".join(l for n in ("Luna.js", "IconosMaterial.js") for l in leer("nucleo", n).splitlines(True) if not l.startswith(".pragma"))
        js += """;console.log(JSON.stringify({llena: nombre2(new Date(2026,11,24)), nueva: nombre2(new Date(2026,11,9)),
            ubic: alReves("location_on"), nada: alReves("no_existe"), refresco: alReves("refresh")}))"""
        js = js.replace("function nombre(f)", "function nombreLuna(f)") + "\nfunction nombre2(d) { return nombreLuna(fase(d)) }"
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, timeout=20)
        self.assertEqual(r.returncode, 0, r.stderr)
        d = json.loads(r.stdout)
        self.assertEqual((d["llena"], d["nueva"]), ("Luna llena", "Luna nueva"))
        self.assertEqual(d["nada"], "•")
        for k in ("ubic", "refresco"):
            self.assertEqual(len(d[k]), len(d[k].encode("utf-16-le")) // 2 if ord(d[k][0]) < 0x10000 else 1)
            self.assertFalse(d[k].isascii())


if __name__ == "__main__":
    unittest.main()
