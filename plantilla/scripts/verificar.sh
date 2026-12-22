#!/usr/bin/env bash
# Verificación completa del proyecto (Art. 1 de CONSTITUTION.md).
#
# La usan los asistentes antes de pedir revisión, el revisor en la rama y el hook
# pre-merge-commit antes de cada fusión. Ejecuta los pasos en orden, para en el primero que falle
# y sale con 0 solo si pasan todos, imprimiendo «VERIFICACIÓN OK».
#
# ─── QUÉ TIENES QUE TOCAR ─────────────────────────────────────────────────────────────────────────
# Pon en PASOS las órdenes de tu proyecto, una por línea, con el formato «descripción|orden».
# Si dejas PASOS vacío, el script intenta detectar las pruebas habituales (pytest, npm test,
# cargo test, go test, mvn/gradle) y avisa si no encuentra ninguna.
# ──────────────────────────────────────────────────────────────────────────────────────────────────
PASOS=(
    # "pruebas|python -m pytest -q"
    # "estilo|python -m ruff check ."
    # "pruebas web|npm test --silent"
)

set -euo pipefail

RAIZ="$(git rev-parse --show-toplevel 2>/dev/null)" || {
    echo "VERIFICACIÓN FALLIDA: esto no es un repositorio git" >&2
    exit 1
}
cd "$RAIZ"
inicio=$SECONDS

detectar() {
    if [[ -f pyproject.toml || -f pytest.ini || -f setup.cfg || -d tests ]] && compgen -G "tests/test_*.py" >/dev/null; then
        local py=python3
        [[ -x .venv/bin/python ]] && py=.venv/bin/python
        PASOS+=("pytest|$py -m pytest -q")
    fi
    if [[ -f package.json ]] && grep -q '"test"[[:space:]]*:' package.json; then
        PASOS+=("npm test|npm test --silent")
    fi
    [[ -f Cargo.toml ]] && PASOS+=("cargo test|cargo test --quiet")
    [[ -f go.mod ]] && PASOS+=("go test|go test ./...")
    [[ -f pom.xml ]] && PASOS+=("maven|mvn -q test")
    if [[ -x gradlew ]]; then PASOS+=("gradle|./gradlew test -q"); fi
    return 0
}

[[ ${#PASOS[@]} -gt 0 ]] || detectar

n=0
total=$(( ${#PASOS[@]} + 3 ))
paso() {
    n=$((n + 1))
    printf '\n[%d/%d] %s\n' "$n" "$total" "$1"
}
fallo() {
    printf '\nVERIFICACIÓN FALLIDA en «%s»\n' "$1" >&2
    exit 1
}

for p in "${PASOS[@]}"; do
    desc="${p%%|*}"
    orden="${p#*|}"
    paso "$desc: $orden"
    bash -c "$orden" || fallo "$desc"
done

# Comprobaciones del flujo, comunes a todos los proyectos.
paso "secretos fuera de git (Art. 2)"
versionados="$(git ls-files | grep -E '(^|/)\.env(\..+)?$' | grep -v '\.env\.example$' || true)"
if [[ -n "$versionados" ]]; then
    echo "$versionados"
    fallo "hay ficheros .env versionados"
fi
echo "Ningún .env versionado."

paso "sin basura versionada (IDE, sistema, copias, cachés, ignorados)"
patron='(^|/)(\.idea|\.vscode|\.fleet|__pycache__|\.pytest_cache|\.ruff_cache|node_modules|\.venv)/|\.code-workspace$|(^|/)(\.DS_Store|Thumbs\.db)$|:Zone\.Identifier$|\.(antes-flujo|flujo-nuevo|orig|rej|bak|swp|pyc|pyo)$'
sobrantes="$({ git ls-files -ci --exclude-standard; git ls-files | grep -E "$patron" || true; } | sort -u)"
if [[ -n "$sobrantes" ]]; then
    echo "$sobrantes"
    fallo "hay basura versionada (git rm --cached <ruta>, o quítala de .gitignore si es a propósito)"
fi
echo "Ninguno."

paso "traspaso intacto (Art. 5.8)"
for titulo in "Última actualización" "Pendiente para el siguiente agente" "Revisión pendiente"; do
    grep -qxF "## $titulo" ESTADO_AGENTES.md 2>/dev/null || fallo "falta «## $titulo» en ESTADO_AGENTES.md"
done
echo "ESTADO_AGENTES.md con sus títulos."

if [[ ${#PASOS[@]} -eq 0 ]]; then
    printf '\naviso: no hay pruebas configuradas. Edita PASOS al principio de scripts/verificar.sh.\n' >&2
fi
printf '\nVERIFICACIÓN OK (%d s)\n' "$((SECONDS - inicio))"
