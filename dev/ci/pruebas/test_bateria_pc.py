"""Portátil: aviso de batería baja al 20, 10 y 5 % (urgente), una vez por umbral; se rearma al enchufar el cargador."""
import json, shutil, subprocess, unittest
from pathlib import Path

AQUI = Path(__file__).resolve().parent


@unittest.skipUnless(shutil.which("node"), "sin node")
class BateriaPc(unittest.TestCase):
    def test_umbrales(self):
        r = json.loads(subprocess.run(["node", str(AQUI / "bateria_pc.js")], capture_output=True, text=True, check=True).stdout)
        self.assertEqual(r["pasos"], [[], [20, False], [], [10, False], [], [4, True], [], [], [18, False]])
        self.assertIn("quedan 1 h 15 min aprox.", r["t"])
        # monitor del sistema: carga, tiempo y salud
        self.assertEqual(r["res"], ["100 % · cargada · salud 72 % (dura menos que nueva)", "43 % · quedan 3 h 10 min",
                                    "20 % · llena en 40 min · salud 55 % (muy gastada: piensa en cambiarla)"])

        self.assertEqual(r["horas"], ["50 % · quedan 4 h", "50 % · quedan 2 h", "50 % · quedan 25 min"])      # ni «4 h 0 min» ni «1 h 60 min»

    def test_duracion_en_un_solo_sitio(self):
        for f in (AQUI.parents[2] / "shell").rglob("*.qml"):
            if f.name != "Idioma.qml": self.assertNotRegex(f.read_text(encoding="utf-8"), r'" h " : ""\)', f.name)

    def test_monitor(self):
        m = (AQUI.parents[2] / "shell/modulos/sistema/Monitor.qml").read_text(encoding="utf-8")
        self.assertIn('import "../../servicios/BateriaPc.js" as BP', m)
        self.assertIn("UPower.devices.values.find(x => x.isLaptopBattery && x.healthSupported)", m)
        self.assertIn("salud: parent.bat ? parent.bat.healthPercentage : -1", m)

    def test_barra_clic_derecho(self):
        b = (AQUI.parents[2] / "shell/modulos/barra/Barra.qml").read_text(encoding="utf-8")
        self.assertIn('MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: Paneles.abrir("sistema") }', b)
        self.assertIn("implicitWidth: filaBat.implicitWidth", b)          # (no dentro del Row: lo colocaría como un icono más)

    def test_barras_dicen_que_es_la_bateria(self):
        for b in ("Linea", "Mono"):          # un «76» suelto no decía de qué era, ni que quedaba poca
            t = (AQUI.parents[2] / f"shell/modulos/barra/Barra{b}.qml").read_text(encoding="utf-8")
            self.assertIn('Signos.cargando ? "bolt" : Signos.bateria', t); self.assertIn("Signos.bateriaBaja", t); self.assertIn("Signos.volumen(", t)

    def test_todas_las_barras_avisan(self):
        for p in (AQUI.parents[2] / "shell/modulos/barra").glob("Barra*.qml"):
            t = p.read_text(encoding="utf-8")
            if p.name not in ("BarraBase.qml", "Barra.qml"): self.assertIn("Signos.bateriaBaja", t, p.name)      # (Barra.qml lo mira por su cuenta)

    def test_modos_sin_hueco_fuera_de_hyprland(self):
        t = (AQUI.parents[2] / "shell/modulos/rapidos/Rapidos.qml").read_text(encoding="utf-8")
        self.assertIn("Layout.columnSpan: !Escena.hyprland && modos.n % 2 ? 2 : 1", t)

    def test_servicio(self):
        s = (AQUI.parents[2] / "shell/nucleo/Rendimiento.qml").read_text(encoding="utf-8")
        self.assertIn('import "../servicios/BateriaPc.js" as BP', s)
        self.assertIn("UPower.displayDevice.isLaptopBattery && UPower.displayDevice.isPresent", s)

        # el aviso de batería baja enciende el modo ahorro, salvo que ya esté puesto
        self.assertIn('enModoAhorro ? "" : Idioma.t("Modo ahorro")', s)
        i = (AQUI.parents[2] / "shell/servicios/Irokai.qml").read_text(encoding="utf-8")
        self.assertIn("function onPideAhorro()", i); self.assertIn('Rendimiento.enModoAhorro = modo === "ahorro"', i)


if __name__ == "__main__":
    unittest.main()
