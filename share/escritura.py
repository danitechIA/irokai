"""Shared atomic write: Noctalia watches settings.toml and config.toml and can save an almost empty state if it reads
them half-written. Writes to a UNIQUE temp file in the same folder and swaps it in at once (a fixed temp name
let two processes running together empty each other's file)."""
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
