# shellcheck shell=bash
# 色界 Irokai CLI module: The fzf picker with image preview used by terminal menus.
# Sourced by bin/irokai (in file-name order, which is the original order: some modules set variables at load time).
# Uses the globals set up in bin/irokai: IROKAI_HOME, SHARE, CFG, USERCFG, STATE, CACHE, CONF and the settings in irokai.conf.

# ─────────────────────────── fzf picker with preview ───────────────────────────
elegir() { # elegir <title> [preview-cmd]  (reads options from stdin)
    tiene fzf || die "Falta fzf"
    # without a terminal (from a keybind, a script…) fzf fails with "inappropriate ioctl for device"
    { : >/dev/tty; } 2>/dev/null || die "Esto es un menú: ábrelo desde una terminal (o usa el Centro Irokai: Super+M)"
    local prev=()
    [ -n "$2" ] && prev=(--preview "$2" --preview-window "right,60%,border-left")
    fzf --ansi --reverse --height=100% --border=rounded --prompt="  $(L "$1") › " \
        --color="border:red,prompt:red,pointer:red,hl:yellow,hl+:yellow" "${prev[@]}"
}
menu() { # menu <title>: elegir for fixed options. They are read in the user's language; what comes back is the original line
    [ "$IDIOMA" != es ] || { elegir "$1"; return; }
    local o v=() l r i; mapfile -t o
    for l in "${o[@]}"; do v+=("$(L "$l")"); done
    r="$(printf '%s\n' "${v[@]}" | elegir "$1")" || return
    for i in "${!v[@]}"; do [ "${v[i]}" = "$r" ] && { printf '%s\n' "${o[i]}"; return; }; done
}
preview_img() { # called from inside fzf
    local f="$1"
    if [ -n "$KITTY_WINDOW_ID" ]; then
        kitty +kitten icat --clear --transfer-mode=memory --unicode-placeholder --stdin=no \
            --place="${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES}@0x0" "$f" 2>/dev/null
    elif tiene chafa; then
        chafa -s "${FZF_PREVIEW_COLUMNS}x${FZF_PREVIEW_LINES}" "$f"
    else
        echo "$(basename "$f")"; file -b "$f"
    fi
}
