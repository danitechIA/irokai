"""Una canción sin carátula (o con una que no carga) enseña la nota musical, no un cuadro gris vacío."""
import re, unittest
from pathlib import Path

R = Path(__file__).resolve().parents[3] / "shell/modulos"
NOTA = re.compile(r'"music_note"|"art_track"|󰝚')


class CaratulaVacia(unittest.TestCase):
    def test_con_nota(self):
        # LetrasPanel la usa desenfocada de fondo y sin ella pone el fondo de pantalla
        malos = [p.name for p in R.rglob("*.qml") if p.name != "LetrasPanel.qml"
                 and "trackArtUrl" in (t := p.read_text(encoding="utf-8")) and not NOTA.search(t)]
        self.assertEqual(malos, [])


if __name__ == "__main__": unittest.main()
