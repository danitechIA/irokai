"""Where the picker's thumbnail of each wallpaper lives, relative to ~/.cache/irokai/miniaturas.

"a.jpg" → "a.jpg"; any other type keeps its whole name, "a.png" → "a.png.jpg": otherwise a.png and a.jpg in the same folder
shared one thumbnail and the picker showed one of them twice. Until 3.1 every type was "a.jpg": «antigua» finds those."""
import os

EXT = (".jpg", ".jpeg", ".png", ".webp")


def nombre(rel):
    return rel if rel.endswith(".jpg") else rel + ".jpg"


def antigua(orig, rel):
    """The old name, if it can only be this wallpaper's (no other image with the same name beside it); "" if not."""
    raiz = os.path.splitext(rel)[0]
    try: hermanas = [f for f in os.listdir(os.path.dirname(os.path.join(orig, rel))) if os.path.splitext(f)[0] == os.path.basename(raiz) and f.lower().endswith(EXT)]
    except OSError: return ""
    return raiz + ".jpg" if len(hermanas) == 1 and not rel.endswith(".jpg") else ""
