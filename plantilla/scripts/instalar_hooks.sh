#!/usr/bin/env bash
# Instala en esta copia del repositorio los hooks versionados en scripts/hooks/.
#
# `core.hooksPath` no viaja con el repositorio: hay que ejecutar este script una vez en cada clon
# (y cada vez que se añada un hook nuevo). Además fija merge.ff = false: toda fusión crea un commit
# y pasa por el hook pre-merge-commit, que ejecuta la verificación completa.

set -euo pipefail

cd "$(git rev-parse --show-toplevel)"
chmod +x scripts/hooks/* scripts/*.sh
git config core.hooksPath scripts/hooks
git config merge.ff false

echo "Hooks instalados: core.hooksPath = scripts/hooks, merge.ff = false"
echo "En Windows, haz las fusiones desde WSL o Git Bash: los hooks necesitan bash."
