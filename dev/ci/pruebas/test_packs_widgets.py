"""Probar varios packs de widgets seguidos y deshacer devuelve los widgets de la persona, no el pack anterior."""
import json, pathlib, re, subprocess, unittest
R = pathlib.Path(__file__).resolve().parents[3]


class Packs(unittest.TestCase):
    def test_deshacer_devuelve_los_tuyos(self):
        q = (R / "shell/servicios/Widgets_.qml").read_text()
        f = lambda n: re.search(r"    (function %s\(.*?)(?=\n    [a-zA-Z/])" % n, q, re.S).group(1)
        js = ("let lista = [{uid: 'a', tipo: 'reloj'}], antesPack = null, delPack = '', n = 0;"
              "const fijar = () => {}, guardar = l => { lista = l }, colocarPedido = () => {}, nuevoUid = () => 'n' + n++, conservar = l => l;"
              + "\n".join(f(x) for x in ("uids", "ponerPack", "deshacerPack")) +
              "\nconst v = () => lista.map(w => w.tipo).join();"
              "ponerPack([{tipo: 'luna'}]); ponerPack([{tipo: 'disco'}]); const p = v(); deshacerPack(); const uno = v();"
              "ponerPack([{tipo: 'luna'}]); lista = lista.concat([{uid: 'z', tipo: 'notas'}]); ponerPack([{tipo: 'disco'}]); deshacerPack();"
              "console.log(JSON.stringify([p, uno, v()]))")
        # after adding one of your own to a pack, that set is yours: undo comes back to it
        self.assertEqual(json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout), ["disco", "reloj", "luna,notas"])


class TusDatos(unittest.TestCase):
    """Cada cambio de escritorio o de pack daba archivos nuevos a las notas, tareas y hábitos: parecían borrados (22/12/2026)."""
    def js(self, codigo):
        c = (R / "shell/modulos/widgets/Catalogo.js").read_text().replace(".pragma library", "")
        r = subprocess.run(["node", "-e", c + ";console.log(JSON.stringify(" + codigo + "))"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 0, r.stderr)
        return json.loads(r.stdout)

    def test_te_siguen(self):
        r = self.js("""(() => {
            const u = r => r.lista.map(w => w.uid || "-").join(), n = { tipo: "notas" }, t = { tipo: "tareas" }
            const a = conservar([n, t], [{ tipo: "notas", uid: "n1" }, { tipo: "notas", uid: "n2" }, { tipo: "reloj", uid: "r" }], {})
            const sin = conservar([], [{ tipo: "notas", uid: "n1" }], {}), vuelta = conservar([n, n], [], sin.guardados)
            const fija = conservar([{ tipo: "notas", uid: "n1", borde: "arriba" }, n], [{ tipo: "notas", uid: "n1" }, { tipo: "notas", uid: "n2" }], null)
            return [u(a), u(vuelta), u(fija), conservar([n], [], { notas: "x", tareas: [3, null] }).guardados] })()""")
        self.assertEqual(r, ["n1,-", "n1,-", "n1,n2", {"notas": [], "tareas": [], "habitos": [], "tuyo": {}}])

    def test_lo_que_escribiste_en_sus_opciones(self):
        r = self.js("""(() => {
            const a = conservar([{ tipo: "cuenta", x: .1 }, { tipo: "cuenta", x: .9 }, { tipo: "saludo", nombre: "Otra" }],
                                [{ tipo: "cuenta", uid: "c", titulo: "Viaje", fecha: "2027-05-01", tono: "rojo" }, { tipo: "saludo", uid: "s", nombre: "Ana" }], {})
            const b = conservar([{ tipo: "saludo" }], [], a.guardados), c = conservar([{ tipo: "saludo" }], [{ tipo: "saludo", uid: "s" }], b.guardados)
            const d = conservar([{ tipo: "saludo" }], [{ tipo: "saludo" }], a.guardados)       // (de otra persona: sin id y sin nombre)
            return [a.lista, b.lista, c.lista, d.lista] })()""")
        self.assertEqual(r[0], [{"titulo": "Viaje", "fecha": "2027-05-01", "tipo": "cuenta", "x": .1}, {"tipo": "cuenta", "x": .9}, {"tipo": "saludo", "nombre": "Otra"}])
        self.assertEqual(r[1:], [[{"nombre": "Ana", "tipo": "saludo"}], [{"tipo": "saludo"}], [{"nombre": "Ana", "tipo": "saludo"}]])

    def test_sin_id_tambien_se_guardan(self):
        """Los widgets pedían su id en Component.onCompleted, cuando «datos» aún no había llegado: sin id no guardaban nada."""
        r = self.js("""uidsQueFaltan([{ tipo: "notas" }, { tipo: "reloj" }, { tipo: "tareas", uid: "t" }, { tipo: "habitos" }, { tipo: "notas", uid: "nota5" }, { tipo: "notas" }, { tipo: "luna" }])""")
        self.assertEqual(r, {"0": "nota0", "1": "reloj1", "3": "habitos3", "5": "nota5-2"})
        for f in (R / "shell/modulos/widgets").glob("*W.qml"):
            self.assertNotRegex(f.read_text(), r"Component\.onCompleted:[^\n]*datos", f.name)

    def test_al_compartir_no_va_lo_escrito(self):
        """Cada opción de texto nueva del catálogo tiene que decidirse: o se quita al compartir o es parte del dibujo."""
        import sys
        sys.path.insert(0, str(R / "share"))
        import perfil_escritorio as P
        textos = self.js('Object.keys(tipos).flatMap(t => opciones(t).filter(o => o[1] === "texto").map(o => [t, o[0]]))')
        quedan = []
        for t, k in textos:
            w = P.compartible({"widgets": [{"tipo": t, k: "algo mío"}]})["widgets"][0]
            if k in w: quedan.append((t, k))
        self.assertGreater(len(textos), 12); self.assertEqual(quedan, [("poema", "texto"), ("poema", "sello")])

    def test_las_opciones_existen(self):
        self.assertEqual(self.js("Object.keys(personales).flatMap(t => personales[t].filter(k => !opciones(t).some(o => o[0] === k)))"), [])

    def test_se_usa_en_los_dos_sitios(self):
        self.assertIn("Widgets_.conservar(l)", (R / "shell/servicios/Perfiles.qml").read_text())
        q = (R / "shell/servicios/Widgets_.qml").read_text()
        self.assertIn("conservar(quedan.concat(widgets))", q)
        self.assertIn("olvidar(l[i])", q)          # one you removed yourself doesn't come back


class Carrusel(unittest.TestCase):
    def test_abre_centrado(self):
        """Al reabrir el selector salía otro fondo en el centro, con el nombre del bueno (22/12/2026)."""
        q = (R / "shell/modulos/fondos/Selector.qml").read_text()
        self.assertRegex(re.search(r"    function situar\(\) \{.*?\n    \}", q, re.S).group(0), r"Qt\.callLater\(centrar\)")
        self.assertIn("carrusel.positionViewAtIndex(idx, PathView.Center)", q)


if __name__ == "__main__":
    unittest.main()
