"""Installed apps' .desktop files: where they live and how to read them. One place for everyone who needs it
(default apps, startup, the Super+W app), so Flatpak, /usr/local or Nix apps are never missing from just one of the lists."""
import os

HOME = os.path.expanduser("~")


def carpetas():
    """Where the .desktop files are, in XDG order: the first folder wins (the user can override a system app)."""
    datos = [os.environ.get("XDG_DATA_HOME") or os.path.join(HOME, ".local/share")]
    datos += [d for d in (os.environ.get("XDG_DATA_DIRS") or "/usr/local/share:/usr/share").split(":") if d]
    datos += [os.path.join(HOME, ".local/share/flatpak/exports/share"), "/var/lib/flatpak/exports/share"]
    return [os.path.join(d, "applications") for d in dict.fromkeys(d.rstrip("/") or "/" for d in datos)]


def idiomas():
    """Suffixes to try for a translated name, like the spec says: pt_BR.UTF-8 → ["pt_BR", "pt"]."""
    l = (os.environ.get("LC_ALL") or os.environ.get("LC_MESSAGES") or os.environ.get("LANG") or "es").split(".")[0].split("@")[0]
    return list(dict.fromkeys([l, l.split("_")[0]]))


def leer(p):
    """The [Desktop Entry] section as a dictionary; {} if it can't be read."""
    d, dentro = {}, False
    try:
        with open(p, encoding="utf-8", errors="ignore") as f:
            for l in f:
                if l.startswith("["):
                    if dentro: break
                    dentro = l.strip() == "[Desktop Entry]"
                elif dentro and "=" in l and not l.startswith("#"):
                    k, v = l.rstrip("\n").split("=", 1); d.setdefault(k.strip(), v.strip())
    except OSError:
        pass
    return d


def texto(d, clave, si_no=""):
    return next((d[f"{clave}[{i}]"] for i in idiomas() if d.get(f"{clave}[{i}]")), "") or d.get(clave) or si_no


def si(d, clave):
    return d.get(clave, "").lower() == "true"


def instaladas():
    """{file.desktop: (path, section)} of every app that can be opened, hidden helpers included (NoDisplay)."""
    r = {}
    for c in carpetas():
        try: nombres = sorted(os.listdir(c))
        except OSError: continue
        for b in nombres:
            if b.endswith(".desktop") and b not in r: r[b] = (os.path.join(c, b), leer(os.path.join(c, b)))
    return {b: (p, d) for b, (p, d) in r.items() if d.get("Type") == "Application" and (d.get("Exec") or si(d, "DBusActivatable")) and not si(d, "Hidden")}
