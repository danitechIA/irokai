"""Panel de música: elegir reproductor funciona aunque otro esté sonando, y los tiempos se leen bien."""
import json, re, shutil, subprocess, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell"
M = (R / "servicios/Musica.qml").read_text()
P = (R / "modulos/musica/MusicaPanel.qml").read_text()


class Musica(unittest.TestCase):
    def test_el_elegido_manda(self):
        actual = M[M.index("property var actual: {"):M.index("Instantiator")]
        self.assertLess(actual.index("elegido"), actual.index("isPlaying"))
        self.assertIn("Musica.elegir(modelData)", P); self.assertNotIn("Musica.ultimo =", P)

    def test_sin_bucle(self):
        # «actual» depende de «ultimo»: cambiarlo al cambiar «actual» era un bucle
        self.assertNotIn("ultimo", re.search(r"onActualChanged:.*", M).group(0))

    def test_solo_lo_que_ha_sonado(self):
        self.assertIn("!p.isPlaying) return", M)

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_tiempo(self):
        f = re.search(r"function tiempo\(s\) \{.*?\) \}", M, re.S).group(0)
        r = subprocess.run(["node", "-e", f + ";console.log(JSON.stringify([0, 65, 3600, 4512, -3, NaN].map(tiempo)))"], capture_output=True, text=True)
        self.assertEqual(json.loads(r.stdout), ["0:00", "1:05", "1:00:00", "1:15:12", "0:00", "0:00"])

    @unittest.skipIf(shutil.which("node") is None, "sin node")
    def test_videos_mudos_de_una_web(self):
        """Un vídeo sin sonido que decora una página salía como música sonando, con la barra moviéndose todo el día."""
        js = (R / "servicios/Sonido.js").read_text().replace(".pragma library", "") + """;
            const web = [["org.mpris.MediaPlayer2.plasma-browser-integration", "Google Chrome"], ["org.mpris.MediaPlayer2.firefox.instance_1_2"], ["chrome"], ["zen-bin", "Zen"]].map(navegador)
            const app = [["org.mpris.MediaPlayer2.spotify", "Spotify"], ["mpv"], ["Citizen"], ["cider"]].map(navegador)
            console.log(JSON.stringify([web, app, [
                cuenta(true, true, true, false, false, "x"), cuenta(true, true, true, true, false, ""), cuenta(true, true, false, false, true, ""),
                cuenta(true, true, false, false, false, ""), cuenta(true, true, false, false, false, "Grupo"), cuenta(true, false, true, false, false, ""), cuenta(false, true, true, false, false, "")]]))"""
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True)
        self.assertEqual(json.loads(r.stdout), [[True] * 4, [False] * 4, [False, True, True, False, True, True, True]])
        self.assertNotIn("Mpris.players.values\n", M)

    def test_directo_y_repetir(self):
        self.assertIn('panel.directo ? Idioma.t("En directo")', P)
        self.assertIn("MprisLoopState.Track", P)       # repetir una canción tiene su propio icono


if __name__ == "__main__":
    unittest.main()
