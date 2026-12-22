#!/usr/bin/env bash
# 色界 Irokai · language of the terminal texts (installer, uninstaller and helpers). Only defines functions.
# The scripts are written in Spanish; share/idiomas/terminal-en.tsv maps each text to its translation (Spanish<TAB>English).
# t "guardada en {}" "$COPIA" → each {} takes the next argument. A text that isn't in the table comes out as it is.
# No Python or jq here: on a bare system the installer speaks before either of them is there.
idioma_codigo() { # es | en: the desktop's own setting first, then the system's language (same rule as shell/nucleo/Idioma.qml)
    local f="${XDG_CONFIG_HOME:-$HOME/.config}/irokai/shell.json" l
    if [ -r "$f" ] && [[ "$(<"$f")" =~ \"idioma\"[[:space:]]*:[[:space:]]*\"(es|en)\" ]]; then echo "${BASH_REMATCH[1]}"; return; fi
    l="${LC_ALL:-${LC_MESSAGES:-${LANG:-}}}"
    if [[ "$l" =~ ^(es|ca|gl|eu|ast|C|POSIX|)([_.@-]|$) ]]; then echo es; else echo en; fi
}
_aqui="${BASH_SOURCE[0]%"${BASH_SOURCE[0]##*/}"}"
declare -gA TRAD=()
IDIOMA="$(idioma_codigo)"
if [ "$IDIOMA" = en ]; then
    while IFS=$'\t' read -r _es _en; do [ -z "$_es" ] || [ -z "$_en" ] || TRAD["$_es"]="$_en"; done < "${_aqui:-./}idiomas/terminal-en.tsv"
    unset _es _en
fi
t() {
    [ -n "${1:-}" ] || return 0
    local resto="${TRAD["$1"]:-}" sale=""
    if [ -z "$resto" ]; then
        if [ "$IDIOMA" = en ] && [ $# -eq 1 ]; then t_hecha "$1"; return 0; fi
        resto="$1"
    fi
    shift
    while [ $# -gt 0 ] && [[ "$resto" == *"{}"* ]]; do sale+="${resto%%"{}"*}$1"; resto="${resto#*"{}"}"; shift; done
    printf '%s' "$sale$resto"
}
t_hecha() { # a text with its data already inside: "Queda un 15 %" finds "Queda un {} %" and keeps the 15
    local s="$1" k mejor="" r trozo datos=() d
    case "$s" in "Uso: "*|"uso: "*) printf 'Usage: %s' "${s#*: }"; return 0 ;; esac
    for k in "${!TRAD[@]}"; do      # the entry with the most fixed text wins ("Modo normal" over "Modo {}")
        [[ "$k" == *"{}"* ]] && [ ${#k} -gt ${#mejor} ] && [[ "$s" == "${k%%"{}"*}"* && "$s" == *"${k##*"{}"}" ]] || continue
        r="${s#"${k%%"{}"*}"}"; d=(); trozo="${k#*"{}"}"
        while :; do
            if [[ "$trozo" == *"{}"* ]]; then
                local fijo="${trozo%%"{}"*}"
                [[ "$r" == *"$fijo"* ]] || continue 2
                d+=("${r%%"$fijo"*}"); r="${r#*"$fijo"}"; trozo="${trozo#*"{}"}"
            else
                [ -z "$trozo" ] || { [[ "$r" == *"$trozo" ]] || continue 2; r="${r%"$trozo"}"; }
                d+=("$r"); break
            fi
        done
        mejor="$k"; datos=("${d[@]}")
    done
    for k in "${!datos[@]}"; do r="${datos[k]}"; [ -z "$r" ] || datos[k]="${TRAD["$r"]:-$r}"; done     # "Modo juego" → "Game mode"
    if [ -n "$mejor" ]; then t "$mejor" "${datos[@]}"; else printf '%s' "$s"; fi
}
