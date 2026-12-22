"""Source text of a QML file for tests that check code patterns, with Idioma.t("Texto") read as plain "Texto".

The interface texts are wrapped for translation (dev/idioma.py envolver). Tests look for the code around them, so they
read the file through here and don't change when a text gets (or loses) its wrapper."""
import re
from pathlib import Path


def leer(ruta):
    return re.sub(r'Idioma\.t\(("(?:[^"\\]|\\.)*")\)', r"\1", Path(ruta).read_text(encoding="utf-8"))
