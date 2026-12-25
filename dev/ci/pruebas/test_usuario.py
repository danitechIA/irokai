"""Sección Usuario en Ajustes: pestaña, foto del usuario, recorte y traducciones."""
import json, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3]


class Usuario(unittest.TestCase):
    def test_pestana_y_ajustes(self):
        panel = (R / "shell/modulos/centro/CentroPanel.qml").read_text(encoding="utf-8")
        self.assertIn('["usuario",', panel)
        self.assertIn("ElegirAvatar", panel)
        esquema = (R / "shell/nucleo/Esquema.js").read_text(encoding="utf-8")
        self.assertIn('k: "usuarioNombre"', esquema)
        self.assertIn('k: "usuarioFotoBarra"', esquema)

    def test_componentes_de_foto(self):
        irokai = (R / "shell/servicios/Irokai.qml").read_text(encoding="utf-8")
        for s in ("rutaCara", "caraUrl", "inicial", "function refrescarCara()"):
            self.assertIn(s, irokai)
        qmldir = (R / "shell/componentes/qmldir").read_text(encoding="utf-8")
        self.assertIn("Avatar 1.0 Avatar.qml", qmldir)
        self.assertTrue((R / "shell/componentes/Avatar.qml").is_file())
        elegir = (R / "shell/modulos/imagenes/ElegirAvatar.qml").read_text(encoding="utf-8")
        self.assertIn("Tarjeta {", elegir)
        recorte = (R / "shell/modulos/imagenes/RecorteAvatar.qml").read_text(encoding="utf-8")
        self.assertIn("grabToImage(", recorte)
        for ext in ("magick", "ffmpeg", "convert"):
            self.assertNotIn(ext, recorte)

    def test_traducciones_en(self):
        en = json.loads((R / "share/idiomas/en.json").read_text(encoding="utf-8"))
        for k in ("Usuario", "TU FOTO", "BARRA LATERAL", "Elegir foto", "Quitar foto", "Foto en la barra lateral", "Nombre en la barra lateral"):
            self.assertIn(k, en)


if __name__ == "__main__":
    unittest.main()
