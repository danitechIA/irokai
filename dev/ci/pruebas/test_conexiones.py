"""Red, Bluetooth y sonido desde cualquier forma de ajustes rápidos (22/12/2026).
Los botones abrían Centro → «red», «bluetooth» o «sonido», pestañas que no existen (caían en Inicio), y con las formas isla,
lateral y tarjetas no había dónde elegir otra Wi-Fi: ahora se abre el panel «conexiones»."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

S = Path(__file__).resolve().parents[3] / "shell"
leer = lambda f: (S / f).read_text(encoding="utf-8")


class Conexiones(unittest.TestCase):
    def test_ningun_boton_a_una_pestana_que_no_existe(self):
        c = leer("modulos/centro/CentroPanel.qml")
        ids = set(re.findall(r'\["([a-z]+)", "[^"]+", (?:Idioma|"Widgets")', c)) | {"bienvenida", "salida", "editor", "esteticas", "estetica", "pantallas", "diagnostico"}
        self.assertIn("arranque", ids); self.assertIn("barra", ids)
        malos = [(f.name, p) for f in S.rglob("*.qml") for p in re.findall(r'Paneles\.(?:abrir|alternar)\("centro", *"([a-z]+)"\)', f.read_text(encoding="utf-8")) if p not in ids]
        self.assertEqual(malos, [])

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_destino(self):
        p = leer("nucleo/Paneles.qml")
        f = re.search(r"function destino\(n, arg\) \{.*\}", p).group(0)
        js = ('const vistasRapidos = ["wifi", "bluetooth", "sonido"]; const Ajustes = { a: {} };' + f +
              'const r = []; for (const c of ["panel", "isla", undefined]) { Ajustes.a.rapidosCara = c; r.push(destino("rapidos", "wifi"), destino("rapidos", ""), destino("centro", "wifi")) }'
              'console.log(JSON.stringify(r))')
        r = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r, ["rapidos", "rapidos", "centro", "conexiones", "rapidos", "centro", "rapidos", "rapidos", "centro"])
        self.assertEqual(p.count("n = destino(n, arg)"), 2)       # abrir y alternar
        self.assertIn('Cargador { nombre: "conexiones"', leer("shell.qml"))

    def test_conectar_dice_si_falla(self):
        r = leer("servicios/Red.qml")
        self.assertRegex(r, r"if \(c !== 0\) \{\s+raiz\.fallo = s")
        self.assertIn('conocidas.indexOf(ssid) >= 0 ? ["nmcli", "-w", "40", "connection", "up", "id", ssid]', r)      # sin volver a pedir la clave
        v = leer("modulos/rapidos/VistaConexion.qml")
        self.assertIn("campo.forceActiveFocus()", v)              # se escribe sin tener que hacer clic
        self.assertIn('Keys.onEscapePressed: (e) => { raiz.pideClave = ""', v)

    def test_bluetooth_nuevo_se_empareja(self):
        # un aparato nuevo solo recibía connect(): no pasaba nada y no se decía nada (22/12/2026)
        b = leer("servicios/Bluetooth.qml"); v = leer("modulos/rapidos/VistaConexion.qml")
        self.assertIn("if (d.paired) d.connect(); else d.pair()", b)
        self.assertIn("d.trusted = true", b)
        self.assertIn("interval: 30000; onTriggered: raiz.acabar(false)", b)       # nunca se queda «Emparejando…» para siempre
        self.assertIn("onPulsado: Bluetooth.conectar(modelData)", v)
        self.assertNotIn("modelData.connect()", v)
        for t in ("Emparejando…", "No se pudo: ponlo en modo emparejamiento", "a.name.localeCompare(b.name)"): self.assertIn(t, v)

    def test_wifi_todas_las_redes_y_olvidar(self):
        # solo se veían 8: con muchos vecinos, la tuya no salía
        r = leer("servicios/Red.qml"); v = leer("modulos/rapidos/VistaConexion.qml")
        self.assertIn("(mia(b) - mia(a)) || (b.senal - a.senal)", r)
        self.assertIn('["nmcli", "connection", "delete", "id", ssid]', r)
        self.assertIn("raiz.todas ? 24 : 8", v)
        self.assertIn("if (raiz.seguro) raiz.olvidado(); raiz.seguro = !raiz.seguro", leer("componentes/FilaLista.qml"))      # pregunta antes

    def test_una_clave_mala_no_deja_la_red_guardada(self):
        r = leer("servicios/Red.qml")          # NetworkManager la guarda igual, y el siguiente clic repetía la clave mala sin preguntar
        self.assertIn("estrena = conocidas.indexOf(ssid) < 0", r)
        self.assertIn('if (raiz.estrena) { sobra.command = ["nmcli", "connection", "delete", "id", s]', r)      # (solo lo que creó este intento)

    def test_el_boton_dice_la_bateria_del_aparato(self):
        self.assertIn('d.batteryAvailable ? " · " + Math.round(d.battery * 100) + " %"', leer("servicios/Bluetooth.qml"))
        for f in ("Rapidos", "RapidosTarjetas"): self.assertIn("Bluetooth.conectado ? Bluetooth.nombres", leer(f"modulos/rapidos/{f}.qml"))

    def test_red_por_cable_no_apaga_el_wifi(self):
        self.assertIn('if (tipo === "cable" || !hayTarjeta) Paneles.abrir("rapidos", "wifi"); else alternarWifi()', leer("servicios/Red.qml"))
        for f in (S / "modulos/rapidos").glob("Rapidos*.qml"):
            self.assertNotIn("Red.alternarWifi()", f.read_text(encoding="utf-8"), f.name)
            self.assertIn("Red.pulsar()", f.read_text(encoding="utf-8"), f.name)

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_botones_en_filas_llenas(self):
        src = leer("modulos/rapidos/Repartir.js").replace(".pragma library", "")
        js = src + "console.log(JSON.stringify([0,1,4,5,6,7,8,9,15].map(n => filas([...Array(n).keys()], 4).map(f => f.length))))"
        r = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r, [[], [1], [4], [3, 2], [3, 3], [4, 3], [4, 4], [3, 3, 3], [4, 4, 4, 3]])

    def test_modo_juego_real_en_todas(self):
        self.assertIn("readonly property string modo:", leer("servicios/Irokai.qml"))
        for f in ("Rapidos", "RapidosIsla", "RapidosLateral"):
            self.assertIn('Irokai.modo === "juego"', leer(f"modulos/rapidos/{f}.qml"), f)

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_icono_de_aviso_que_falta(self):
        # «image://icon/x» llegaba como imagen y, si el tema no lo tenía, se veía un ajedrez magenta
        a = leer("modulos/notificaciones/Aviso.qml")
        tema = re.search(r"property var temaIcono: (/.*?/) ", a).group(1)
        im = re.search(r"property string imagen: (\{.*?return.*?\})", a).group(1); fu = re.search(r"property string fuenteIcono: (\{.*?\n.*?\})\n", a).group(1)
        js = (f"const temaIcono = {tema}, viva = false, Irokai = {{ icono: (x, g) => x === 'falta' || !x ? 'GEN' : 'ok:' + x }}; let n, icono;"
              f"const imagen = () => {fu and im}, fuente = () => {fu}; const r = [];"
              "for (const [i, c] of [['image://icon/falta', ''], ['image://icon/kitty', ''], ['image://qsimage/1', 'kitty'], ['http://x/y.png', ''], ['', 'file:///a.png']]) { n = { imagen: i }; icono = c; r.push([imagen(), fuente()]) }"
              "console.log(JSON.stringify(r))")
        r = json.loads(subprocess.run(["node", "-e", js], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r, [["", "GEN"], ["", "ok:kitty"], ["image://qsimage/1", "ok:kitty"], ["", "GEN"], ["", "file:///a.png"]])

    def test_no_molestar_a_mano_quita_la_hora(self):
        # encenderlo a mano con un «hasta las 18:00» viejo guardado lo apagaba solo
        for f in S.rglob("modulos/**/*.qml"):
            for l in f.read_text(encoding="utf-8").splitlines():
                if re.search(r"Ajustes\.a\.noMolestar = (v|!Ajustes)", l): self.assertIn("noMolestarFin = 0", l, f.name)


if __name__ == "__main__":
    unittest.main()
