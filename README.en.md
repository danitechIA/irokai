# 色界 Irokai

[Español](README.md) · **English**

[![色界 Irokai users](https://img.shields.io/badge/dynamic/json?url=https%3A%2F%2Firokai-descargas.irokai-descargas.workers.dev%2Fusuarios&query=%24.activos&label=%E8%89%B2%E7%95%8C%20Irokai%20users&color=B3261E&style=for-the-badge&cacheSeconds=3600)](https://discord.gg/xhvK4FKjq3)
[![Join the Discord](https://img.shields.io/badge/Discord-Join%20the%20community-5865F2?logo=discord&logoColor=white&style=for-the-badge)](https://discord.gg/xhvK4FKjq3)
[![Beta](https://img.shields.io/badge/status-beta-orange?style=for-the-badge)](#)
[![GPL-3.0](https://img.shields.io/badge/license-GPL--3.0-blue?style=for-the-badge)](LICENSE)

**Your Linux desktop, dressed to match every wallpaper.**
Irokai is a complete glass-style desktop for Hyprland, built on Quickshell. Pick a wallpaper and everything follows: bar, dock, panels, widgets, borders, animations, terminal, VS Code and 50+ apps.

> [!WARNING]
> Irokai 3 is in **beta**. The installer backs up your configuration first, and `uninstall.sh` puts it back.
>
> The desktop is in English and Spanish (it follows your system's language). So do the installer, the notices and `irokai ayuda` (the command names stay in Spanish). The guide is **in Spanish only** for now.

## What you get

- **22 aesthetics** (13 of our own and 9 classic themes) and a unique palette for every wallpaper.
- **Its own shell**: bar, dock, launcher, notifications, control centre, quick settings, overview, lock screen and movable widgets.
- **48 original wallpapers** (44 stills and 4 animated), made for Irokai.
- **Profiles** that save the whole desktop, and a **Store** to try other people's for 30 seconds before keeping them.
- **Tools**: screen recording, screenshots with an editor, copy text from the screen, colour picker, system monitor.
- **Free software**: GPL-3.0, no account, no ads.

## Where it runs

| Distribution | Status |
|---|---|
| **CachyOS** (Hyprland edition) | ✅ Recommended: where it is tested the most |
| **Arch Linux**, **EndeavourOS** and other Arch-based distros | ✅ Works: Arch is fully tested before every release |
| **Fedora 44**, **Debian** testing/sid, **openSUSE Tumbleweed** | 🧪 Experimental (on openSUSE, Quickshell comes from a third-party repository: the installer asks first) |
| **Void Linux** | 🧪 Experimental, checked with sway only |
| **Any other** (Gentoo, NixOS, Alpine…) | ❔ Untested: you install the programs, the installer lists what is missing before touching anything |
| **Ubuntu**, **Linux Mint** and Debian 13 | ❌ Not yet: their repositories don't have Quickshell |

| Compositor | Status |
|---|---|
| **Hyprland** 0.55 or later, with Lua configuration | ✅ Everything works |
| **sway** | 🧪 Experimental |
| **niri** | 🧪 Experimental; windows can't be minimised |
| **labwc** | 🧪 Experimental; Irokai can't move windows to another workspace |
| **Wayfire** | 🧪 Experimental |
| **KDE Plasma**, **COSMIC** | ❔ Untested |
| **GNOME**, **river** and X11 desktops | ❌ Doesn't work |

Combinations tested end to end in virtual machines (login, shortcuts, panels, notifications, screenshots and lock screen):

| | Hyprland | sway | labwc | niri | Wayfire |
|---|:---:|:---:|:---:|:---:|:---:|
| **Fedora 44** | not packaged | ✔ | ✔ | ✔ | ✔ |
| **Debian testing** | ✔ | ✔ | ✔ | not packaged | not packaged |
| **openSUSE Tumbleweed** | ✔ | ✔ | ✔ | ✔ ¹ | ✔ |

¹ Since Irokai 3.2.

"Experimental" means it still has to be tried on real computers: if you use it, tell us how it goes. Outside Hyprland you get the bar, dock, panels, widgets and wallpapers (`irokai compositor`); choosing and arranging displays works on sway and niri; modes and window animations are Hyprland only.

## Install

```bash
git clone https://github.com/danitechIA/irokai.git ~/.local/share/irokai/programa
~/.local/share/irokai/programa/install.sh
```

Uninstall with `~/.local/share/irokai/programa/uninstall.sh`. It restores your previous desktop and keeps your wallpapers.

## First keys

| Shortcut | |
|---|---|
| `Super+M` | Irokai Centre: everything in one place |
| `Super+N` / hold it | Next wallpaper / wallpaper carousel |
| `Super+Space` | App launcher |
| `Super+Y` | Choose an aesthetic |
| `Super+Shift+E` | Move the widgets |
| `Super+H` | All shortcuts |

## Privacy

Irokai counts active users with a random number that does not identify you, once a day. Turn it off with `irokai privacidad off`.

Bugs and ideas: open an issue (English is fine) or join the [Discord](https://discord.gg/xhvK4FKjq3).
