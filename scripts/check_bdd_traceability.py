#!/usr/bin/env python3
"""Verifica la trazabilidad de requisitos BDD en docs/requisitos/."""
import glob
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FEATURES = sorted(glob.glob(str(ROOT / "docs/requisitos/**/*.feature"), recursive=True))

errors = []
seen_reqs = {}

for path in FEATURES:
    rel = Path(path).relative_to(ROOT)
    text = Path(path).read_text(encoding="utf-8")
    lines = text.splitlines()

    if not lines or lines[0].strip() != "# language: es":
        errors.append(f"{rel}: falta '# language: es' en la primera línea")

    if not re.search(r"^# Issue: #\d+\s*$", text, re.MULTILINE):
        errors.append(f"{rel}: falta '# Issue: #<num>' enlazado a GitHub")

    req_match = re.search(r"^(@REQ-\d+)\b", text, re.MULTILINE)
    if not req_match:
        errors.append(f"{rel}: falta etiqueta @REQ-NNN")
    else:
        req = req_match.group(1)
        if req in seen_reqs:
            errors.append(f"{rel}: etiqueta duplicada {req} (ya usada en {seen_reqs[req]})")
        seen_reqs[req] = str(rel)

    if not re.search(r"@(e2e|dominio)\b", text):
        errors.append(f"{rel}: falta etiqueta @e2e o @dominio")

    if not re.search(r"@milestone-M\d+\b", text):
        errors.append(f"{rel}: falta etiqueta @milestone-MX")

    if not re.search(r"^\s*(Escenario|Esquema del escenario):", text, re.MULTILINE):
        errors.append(f"{rel}: no contiene ningún escenario")

if errors:
    print("Errores de trazabilidad BDD:")
    for e in errors:
        print(f"  - {e}")
    sys.exit(1)

print(f"Trazabilidad BDD OK: {len(FEATURES)} archivos .feature verificados ({len(seen_reqs)} requisitos únicos).")
