"""Source text of the whole `irokai` CLI for tests that check code patterns.

bin/irokai is the entry point (globals, module loader and command dispatch); every function lives in lib/irokai/*.sh,
loaded in file-name order. Tests that used to read bin/irokai read this joined text instead, in the same order bash
sees it, so a pattern is found wherever the function lives."""
from pathlib import Path

REPO = Path(__file__).resolve().parents[3]
CLI_FILES = [REPO / "bin/irokai"] + sorted((REPO / "lib/irokai").glob("[0-9]*.sh"))


def cli(raiz=REPO):
    """The joined text of bin/irokai and lib/irokai/*.sh under `raiz` (the repo by default)."""
    raiz = Path(raiz)
    files = [raiz / "bin/irokai"] + sorted((raiz / "lib/irokai").glob("[0-9]*.sh"))
    return "\n".join(f.read_text(encoding="utf-8") for f in files)


def cli_shell(raiz=REPO):
    """Shell expression that prints the same joined text (for `sed -n ... <(...)` inside bash snippets)."""
    return f'cat "{raiz}/bin/irokai" "{raiz}"/lib/irokai/[0-9]*.sh'
