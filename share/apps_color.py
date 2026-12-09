#!/usr/bin/env python3
"""Automatic matching apps: enables the community colour template of every INSTALLED app that has one, and removes it
when the app is uninstalled. Run by the installer, the migrations and irokai-apps.path (whenever an app is installed
or removed), so apps installed later change colour too.
Usage: apps_color.py activar <config.toml>   → syncs (keeps templates the user added) and prints the newly themed
                                              apps · atomic write
     apps_color.py extras [config.toml]    → installed apps that need a manual step (one per line: app|what to do)
Only installed apps: many templates don't check whether their app exists and would run on every wallpaper change
anyway (from ~45 ms to ~900 ms, with failing scripts and folders for apps that aren't there).
Reviewed one by one: they only write their app's theme and, at most, send it a reload signal. Left out: the ones
that need sudo or installing something (EXTRAS), the ones that change Neovim's config, the ones for other desktops
or icons, and the ones Irokai handles separately (Discord and Spotify are optional, behind a warning; VS Code goes
through "irokai vscode")."""
import os, re, shutil, sys

# template → how to tell the app is installed: programs (any one is enough) or "flatpak:<id>"
import os as _os, sys as _sys; _sys.path.insert(0, _os.path.dirname(_os.path.abspath(__file__)))
from escritura import escribir as escribir_atomico
AUTO = {
    "claude-code": ["claude"], "codex": ["codex"], "opencode": ["opencode"], "pi-agent": ["pi"],
    "bat": ["bat"], "fzf": ["fzf"], "glow": ["glow"], "herdr": ["herdr"], "konsole": ["konsole"], "lsd": ["lsd"],
    "oh-my-posh": ["oh-my-posh"], "rio": ["rio"], "superfile": ["spf", "superfile"], "tmux": ["tmux"],
    "tuios": ["tuios"], "yazi": ["yazi"], "zellij": ["zellij"], "lazygit": ["lazygit"], "micro": ["micro"],
    "obsidian": ["obsidian", "flatpak:md.obsidian.Obsidian"], "zed": ["zeditor", "zed", "flatpak:dev.zed.Zed"],
    "libreoffice": ["libreoffice+zip", "soffice+zip"], "gimp": ["gimp", "flatpak:org.gimp.GIMP"],
    "inkscape": ["inkscape", "flatpak:org.inkscape.Inkscape"], "blender": ["blender", "flatpak:org.blender.Blender"],
    "darktable": ["darktable", "flatpak:org.darktable.Darktable"], "musescore": ["mscore", "musescore"],
    "brave": ["brave", "brave-browser"], "zen-browser": ["zen-browser", "zen"], "qutebrowser": ["qutebrowser"],
    "telegram": ["telegram-desktop", "Telegram", "flatpak:org.telegram.desktop"], "halloy": ["halloy"],
    "nchat": ["nchat"], "senpai": ["senpai"], "feishin": ["feishin"], "pear-desktop": ["youtube-music", "pear-desktop"],
    "supersonic": ["supersonic", "flatpak:io.github.dweymouth.supersonic"], "tauon": ["tauon"],
    "ytm-player": ["ytm-player"], "sonora": ["sonora", "flatpak:io.github.nolight132.sonora"],
    "heroiclauncher": ["heroic", "flatpak:com.heroicgameslauncher.hgl"],
    "prismlauncher": ["prismlauncher", "flatpak:org.prismlauncher.PrismLauncher"],
    "fuzzel": ["fuzzel"], "rofi": ["rofi"], "vicinae": ["vicinae"], "walker": ["walker"],
    "obs": ["obs", "flatpak:com.obsproject.Studio"], "thunderbird": ["thunderbird", "flatpak:org.mozilla.Thunderbird"],
    "mailspring": ["mailspring"], "zathura": ["zathura"], "sioyek": ["sioyek"], "siyuan": ["siyuan"],
    "speedcrunch": ["speedcrunch"],
}
# apps that need a manual step: (template, programs that give it away, what to do)
EXTRAS = [
    ("chromium-based", ("google-chrome-stable", "chromium", "vivaldi-stable", "microsoft-edge-stable"),
     "Chrome/Chromium: necesita permiso de administrador una vez (una política del navegador)"),
    ("pywalfox", ("firefox", "librewolf", "floorp"),
     "Firefox: instala la extensión Pywalfox (addons.mozilla.org) y el paquete «python-pywalfox»"),
    ("steam", ("steam",), "Steam: necesita la skin «Material-Theme» (con Millennium)"),
]
FLATPAK = ["/var/lib/flatpak/app", os.path.expanduser("~/.local/share/flatpak/app")]


def instalada(formas):
    for f in formas:
        if f.startswith("flatpak:"):
            if any(os.path.isdir(os.path.join(d, f[8:])) for d in FLATPAK):
                return True
        elif all(shutil.which(x) for x in f.split("+")):
            return True
    return False


def activar(p):
    s = open(p, encoding="utf-8").read()
    m = re.search(r"(?m)^(\s*)community_ids\s*=\s*\[(.*?)\]", s, re.S)
    antes = re.findall(r'"([^"]+)"', m.group(2)) if m else []
    hay = {a for a, formas in AUTO.items() if instalada(formas)}
    # the user's own (outside AUTO) stay; AUTO ones only if the app is installed
    ids = [a for a in antes if a not in AUTO or a in hay] + [a for a in AUTO if a in hay and a not in antes]
    nuevas = [a for a in ids if a not in antes]
    if ids == antes and (not ids or re.search(r"(?m)^\s*enable_community_templates\s*=\s*true", s)):
        return []
    lista = ", ".join(f'"{a}"' for a in ids)
    if m:
        s = s[:m.start()] + f"{m.group(1)}community_ids = [ {lista} ]" + s[m.end():]
    else:
        bloque = f"    enable_community_templates = true\n    community_ids = [ {lista} ]\n"
        if re.search(r"(?m)^\s*\[theme\.templates\]\s*$", s):
            s = re.sub(r"(?m)^(\s*\[theme\.templates\]\s*\n)", lambda x: x.group(1) + bloque, s, count=1)
        else:
            s = s.rstrip("\n") + "\n\n    [theme.templates]\n" + bloque
    if ids and not re.search(r"(?m)^\s*enable_community_templates\s*=\s*true", s):
        s = re.sub(r"(?m)^\s*enable_community_templates\s*=\s*\w+\s*\n", "", s)
        s = re.sub(r"(?m)^(\s*)community_ids", r"\1enable_community_templates = true\n\1community_ids", s, count=1)
    escribir_atomico(p, s)   # atomic: Noctalia watches this file
    return nuevas


def extras(config=None):
    ids = []
    if config and os.path.exists(config):
        m = re.search(r"community_ids\s*=\s*\[(.*?)\]", open(config, encoding="utf-8").read(), re.S)
        ids = re.findall(r'"([^"]+)"', m.group(1)) if m else []
    for plantilla, programas, texto in EXTRAS:
        if plantilla not in ids and any(shutil.which(x) for x in programas):
            print(f"{plantilla}|{texto}")


if __name__ == "__main__":
    orden = sys.argv[1] if len(sys.argv) > 1 else ""
    if orden == "activar" and len(sys.argv) > 2:
        print(" ".join(activar(sys.argv[2])))
    elif orden == "extras":
        extras(sys.argv[2] if len(sys.argv) > 2 else None)
    else:
        sys.exit(__doc__)
