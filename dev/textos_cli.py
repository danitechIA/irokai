#!/usr/bin/env python3
"""The texts the command line shows as notices (aviso), errors (die) and answers (hecho, di, L, bien, ojo, mal), questions (si_o_no) and menus, with {} where a variable goes.
Usage: dev/textos_cli.py faltan     (the ones without a translation in share/idiomas/terminal-en.tsv)"""
import glob, os, re, sys

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLA = os.path.join(RAIZ, "share/idiomas/terminal-en.tsv")


def cadena(t, i):
    """Reads the double-quoted bash string that opens at t[i]; returns (text with {} for each variable, position after it)."""
    r, i = "", i + 1
    while t[i] != '"':
        if t[i] == "\\": r += t[i + 1] if t[i + 1] in '"$`\\' else t[i:i + 2]; i += 2
        elif t[i] == "$" and t[i + 1] in "({":
            abre, cierra, n, i = t[i + 1], ")" if t[i + 1] == "(" else "}", 1, i + 2
            while n:
                if t[i] == "\\": i += 1
                elif t[i] == '"' and abre == "(": i = cadena(t, i)[1] - 1
                elif t[i] == abre: n += 1
                elif t[i] == cierra: n -= 1
                i += 1
            r += "{}"
        elif t[i] == "$" and re.match(r"[\w@*#?]", t[i + 1]):
            i += 1 + len(re.match(r"\w+|.", t[i + 1:]).group(0)); r += "{}"
        else: r += t[i]; i += 1
    return re.sub(r"(\{\})+", "{}", r), i + 1


def textos():
    r = {}
    for f in sorted(glob.glob(os.path.join(RAIZ, "lib/irokai/*.sh"))) + [os.path.join(RAIZ, "bin/irokai"), os.path.join(RAIZ, "bin/pantallas")]:
        t = open(f, encoding="utf-8").read()
        for m in re.finditer(r'(?<![\w-])(aviso|die|hecho|L|di|bien|ojo|mal|si_o_no|fila|menu|elegir) (?=")', t):
            if t.rfind("\n", 0, m.start()) < t.rfind("#", 0, m.start()) and re.match(r"\s*#", t[t.rfind("\n", 0, m.start()) + 1:]): continue
            k, i = cadena(t, m.end())
            if m.group(1) == "di": k, i = cadena(t, i + 1)      # its first argument is what goes before the text
            r.setdefault(k, os.path.basename(f))
            j = re.compile(r'(?:\\\n| )+(?=")').match(t, i)
            if m.group(1) in ("aviso", "ojo", "mal") and j:
                k, i = cadena(t, j.end()); r.setdefault(k, os.path.basename(f))
            for k in re.findall(r'echo "([^"$]+)"', t[m.end():i]): r.setdefault(k, os.path.basename(f))     # "$([ … ] && echo "one" || echo "other")"
        # the options of a menu: «cat <<EOF | menu "title"» and «printf '%s\\n' "one" "two" | menu "title"» (a value in [brackets] may follow)
        for m in re.finditer(r'<<EOF \| menu "[^"]*"\n(.*?)\nEOF', t, re.S):
            for l in m.group(1).split("\n"): r.setdefault(cadena('"' + l + '"', 0)[0], os.path.basename(f))
        for m in re.finditer(r"printf '%s\\n' ([^|\n]*) \| menu ", t):
            for k in re.findall(r'"([^"$]+)"', m.group(1)): r.setdefault(k, os.path.basename(f))
    return {k: f for k, f in r.items() if re.search("[a-záéíóúñ]{2}", k.replace("{}", "")) and not re.fullmatch(r"(irokai|sudo|pkill) [\w.&=/ -]+", k)}     # (a bare command is the same in every language)


def tabla():
    with open(TABLA, encoding="utf-8") as f: return dict(l.rstrip("\n").split("\t") for l in f if l.strip())


if __name__ == "__main__":
    if sys.argv[1:] != ["faltan"]: sys.exit(__doc__)
    ya = tabla()
    print("\n".join(k.replace("\n", "\\n") for k in textos() if k not in ya))
