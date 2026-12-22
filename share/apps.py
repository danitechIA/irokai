#!/usr/bin/env python3
"""Installed apps for choosing the one Super+W opens: [{id, n}, …] as JSON, browsers first."""
import json, os, re, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fichas

apps = [(b[:-8], fichas.texto(d, "Name", b[:-8]), "WebBrowser" in d.get("Categories", "").split(";"))
        for b, (_, d) in fichas.instaladas().items() if not fichas.si(d, "NoDisplay")]
# only ids that "_ajuste" accepts
print(json.dumps([{"id": i, "n": n} for i, n, web in sorted(apps, key=lambda a: (not a[2], a[1].lower()))
                  if re.fullmatch(r"[A-Za-z0-9._+@-]+", i)], ensure_ascii=False))
