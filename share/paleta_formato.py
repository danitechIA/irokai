"""Palettes in the two formats used around Irokai → always the Material 3 one the templates expect.

- M3 (paleta_m3.py / "noctalia theme -o"): {"primary": …, "terminal_background": …} (sometimes inside "dark"/"light").
- Noctalia (themes and custom palettes, IrokaiFija/IrokaiViva): {"mPrimary": …, "terminal": {"background": …, "normal": {"black": …}}}.

With the Noctalia format the templates couldn't find their keys and were filled with #ff00ff, turning the terminal
entirely magenta. This translates it, and `falta()` reports missing keys so a broken theme is never written.
"""
import re

_NOCT = {"mPrimary": "primary", "mOnPrimary": "on_primary", "mSecondary": "secondary", "mOnSecondary": "on_secondary",
         "mTertiary": "tertiary", "mOnTertiary": "on_tertiary", "mError": "error", "mOnError": "on_error",
         "mSurface": "surface", "mOnSurface": "on_surface", "mSurfaceVariant": "surface_variant",
         "mOnSurfaceVariant": "on_surface_variant", "mOutline": "outline", "mShadow": "shadow"}
_TERM = {"foreground": "terminal_foreground", "background": "terminal_background", "cursor": "terminal_cursor",
         "cursorText": "terminal_cursor_text", "selectionFg": "terminal_selection_fg", "selectionBg": "terminal_selection_bg"}


def normalizar(pal, lado="dark"):
    if not isinstance(pal, dict):
        return {}
    if isinstance(pal.get(lado), dict):
        pal = pal[lado]
    if not any(k.startswith("m") and k[1:2].isupper() for k in pal):
        return dict(pal)
    r = {v: pal[k] for k, v in _NOCT.items() if isinstance(pal.get(k), str)}
    t = pal.get("terminal") if isinstance(pal.get("terminal"), dict) else {}
    for k, v in _TERM.items():
        if isinstance(t.get(k), str):
            r[v] = t[k]
    for grupo in ("normal", "bright"):
        for nombre, h in (t.get(grupo) or {}).items():
            if isinstance(h, str):
                r[f"terminal_{grupo}_{nombre}"] = h
    # reasonable equivalents for M3 keys the Noctalia palette lacks
    s, sv, p = r.get("surface"), r.get("surface_variant"), r.get("primary")
    for k, v in (("background", s), ("on_background", r.get("on_surface")), ("surface_container", sv), ("surface_container_low", s),
                 ("surface_container_high", sv), ("surface_container_highest", sv), ("surface_container_lowest", s),
                 ("surface_dim", s), ("surface_bright", sv), ("outline_variant", r.get("outline")), ("source_color", p),
                 ("primary_container", sv), ("on_primary_container", p), ("secondary_container", sv),
                 ("on_secondary_container", r.get("secondary")), ("tertiary_container", sv), ("on_tertiary_container", r.get("tertiary")),
                 ("error_container", sv), ("on_error_container", r.get("error")), ("inverse_surface", r.get("on_surface")),
                 ("inverse_on_surface", s), ("inverse_primary", p), ("scrim", r.get("shadow")), ("surface_tint", p)):
        if v and k not in r:
            r[k] = v
    return r


_MARCA = re.compile(r"\{\{\s*colors\.([a-z0-9_]+)\.")


def falta(texto, pal):
    """Template keys the palette doesn't have."""
    return sorted({m.group(1) for m in _MARCA.finditer(texto) if m.group(1) not in pal})
