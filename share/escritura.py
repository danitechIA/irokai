"""Escritura atómica común: Noctalia vigila settings.toml y config.toml y puede guardar un estado casi vacío si los
lee a medias. Se escribe en un temporal ÚNICO de la misma carpeta y se sustituye de una vez. Antes cada script usaba el
mismo nombre fijo («.irokai-tmp»): dos procesos a la vez podían vaciarse el temporal el uno al otro."""
import os, tempfile


def escribir(p, texto):
    d = os.path.dirname(os.path.abspath(p))
    os.makedirs(d, exist_ok=True)
    fd, t = tempfile.mkstemp(dir=d, prefix="." + os.path.basename(p) + ".irokai-")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(texto)
            f.flush(); os.fsync(f.fileno())
        try: os.chmod(t, os.stat(p).st_mode & 0o777)
        except FileNotFoundError: os.chmod(t, 0o644)
        os.replace(t, p)
    except BaseException:
        try: os.unlink(t)
        except OSError: pass
        raise
