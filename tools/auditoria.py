#!/usr/bin/env python3
"""Auditoria estática do projeto (Master 08 Fase A/D): estrutura, scripts,
duplicações, referências quebradas, acoplamento e gargalos prováveis.
Uso: python3 tools/auditoria.py [--json]  (exit 1 se referência quebrada)"""
import hashlib, json, re, sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP = {".godot", ".git"}

def files(exts=None):
    for p in sorted(ROOT.rglob("*")):
        if any(part in SKIP for part in p.parts) or not p.is_file():
            continue
        if exts is None or p.suffix in exts:
            yield p

def main() -> int:
    scripts = list(files({".gd"}))
    scenes = list(files({".tscn", ".tres"}))
    pngs = list(files({".png"}))
    script_info, refs, coupling = [], set(), []
    for s in scripts:
        text = s.read_text(encoding="utf-8", errors="ignore")
        refs.update(re.findall(r'res://[^"\')\s]+', text))
        coupling.append({"arquivo": str(s.relative_to(ROOT)),
                         "get_parent": text.count("get_parent()"),
                         "load": len(re.findall(r"\bload\(", text)),
                         "todo_fixme": len(re.findall(r"TODO|FIXME|XXX", text)),
                         "funcoes": len(re.findall(r"^func ", text, re.M))})
        script_info.append({"arquivo": str(s.relative_to(ROOT)),
                            "linhas": text.count("\n") + 1})
    for s in scenes:
        refs.update(re.findall(r'res://[^"\')\s]+', s.read_text(errors="ignore")))
    broken = sorted(r for r in refs if "%" not in r and not (ROOT / r[6:]).exists())  # %d = padrao formatado
    hashes = defaultdict(list)
    for p in files():
        if p.suffix in {".png", ".wav", ".ogg"}:
            hashes[hashlib.sha256(p.read_bytes()).hexdigest()].append(str(p.relative_to(ROOT)))
    duplicates = [v for v in hashes.values() if len(v) > 1]
    report = {
        "arquivos_total": sum(1 for _ in files()),
        "scripts_gd": script_info,
        "linhas_gd_total": sum(s["linhas"] for s in script_info),
        "cenas_recursos": len(scenes), "pngs": len(pngs),
        "referencias_res": len(refs), "referencias_quebradas": broken,
        "duplicados_conteudo": duplicates, "acoplamento": coupling,
        "maior_script": max(script_info, key=lambda s: s["linhas"], default=None),
    }
    if "--json" in sys.argv:
        print(json.dumps(report, ensure_ascii=False, indent=1))
    else:
        print(f"arquivos={report['arquivos_total']} gd={len(scripts)} "
              f"({report['linhas_gd_total']} linhas) cenas={len(scenes)} png={len(pngs)}")
        print(f"refs res://={len(refs)} quebradas={len(broken)} {broken}")
        print(f"grupos duplicados={len(duplicates)} maior_script={report['maior_script']}")
        for c in coupling:
            print(c)
    return 1 if broken else 0

if __name__ == "__main__":
    raise SystemExit(main())
