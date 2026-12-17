#!/usr/bin/env bash
# Prueba el kit de punta a punta en repositorios temporales. No toca nada fuera de /tmp.
#   pruebas/probar_kit.sh        → «KIT OK» y sale con 0, o dice qué falla.

set -euo pipefail
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
export GIT_AUTHOR_NAME=Prueba GIT_AUTHOR_EMAIL=prueba@example.com
export GIT_COMMITTER_NAME=Prueba GIT_COMMITTER_EMAIL=prueba@example.com
export GIT_CONFIG_GLOBAL=/dev/null

ok=0
bien() { ok=$((ok + 1)); printf '  ✔ %s\n' "$1"; }
mal() { printf '  ✘ %s\n' "$1" >&2; exit 1; }
contiene() { grep -qF -- "$2" <<< "$1" || mal "$3 (no aparece «$2»)"; bien "$3"; }

nuevo_repo() {
    rm -rf "${TMP:?}/$1"; mkdir -p "$TMP/$1"
    git -C "$TMP/$1" init -q -b main
    echo "$TMP/$1"
}

echo "1. Instalación en un repositorio vacío"
R="$(nuevo_repo vacio)"
salida="$("$KIT/instalar.sh" --nombre "Proyecto de prueba" "$R" < /dev/null)"
contiene "$salida" "Creados (" "crea los ficheros"
[[ -x "$R/scripts/traspaso.sh" && -x "$R/scripts/hooks/pre-commit" ]] && bien "scripts ejecutables" || mal "scripts sin +x"
grep -q 'Proyecto de prueba' "$R/CONSTITUTION.md" && bien "sustituye el nombre" || mal "sin nombre"
! grep -rqF '{{' "$R" --exclude-dir=.git && bien "no quedan marcadores {{…}}" || mal "quedan marcadores"
[[ -z "$(find "$R" -name '*.flujo-nuevo' -o -name '*.antes-flujo')" ]] && bien "sin copias sobrantes" || mal "copias sobrantes"

echo "2. Idempotencia"
salida="$("$KIT/instalar.sh" "$R" < /dev/null)"
[[ "$salida" != *"Creados ("* && "$salida" != *"Sustituidos"* && "$salida" != *"sin tocar"* ]] \
    && bien "la segunda ejecución no cambia nada" || mal "la segunda ejecución cambia cosas: $salida"
antes="$(cat "$R/.gitignore")"; "$KIT/instalar.sh" "$R" > /dev/null < /dev/null
[[ "$antes" == "$(cat "$R/.gitignore")" ]] && bien ".gitignore sin líneas repetidas" || mal ".gitignore crece"

echo "3. Verificación y primer commit"
(cd "$R" && scripts/verificar.sh > "$TMP/v.log" 2>&1) && bien "verificar.sh en verde" || { cat "$TMP/v.log"; mal "verificar.sh falla"; }
contiene "$(cat "$TMP/v.log")" "no hay pruebas configuradas" "avisa si no hay pruebas"
git -C "$R" add -A && git -C "$R" commit -qm "Instala el flujo" && bien "primer commit en main antes de los hooks"
(cd "$R" && scripts/instalar_hooks.sh > /dev/null) && bien "instalar_hooks.sh"

mkdir -p "$R/.idea" && echo x > "$R/.idea/workspace.xml"
[[ -z "$(git -C "$R" status --porcelain -- .idea)" ]] && bien ".idea/ queda ignorado" || mal ".idea/ aparece en git status"
git -C "$R" switch -qc claude/ide && git -C "$R" add -f .idea/workspace.xml && git -C "$R" commit -qm $'IDE\n\nAsistente: Claude'
(cd "$R" && scripts/verificar.sh > /dev/null 2>&1) && mal "verificar.sh acepta .idea/ versionado" || bien "verificar.sh rechaza .idea/ versionado"
git -C "$R" switch -q main && git -C "$R" branch -qD claude/ide

echo "4. Hooks"
echo x > "$R/x.txt"; git -C "$R" add x.txt
git -C "$R" commit -qm "directo en main" 2> "$TMP/e.log" && mal "permite commits en main" || bien "deniega commits sueltos en main"
FLUJO_PERMITIR_PRINCIPAL=1 git -C "$R" commit -qm "a propósito" && bien "FLUJO_PERMITIR_PRINCIPAL=1 lo permite"
git -C "$R" switch -qc deepseek/tarea
echo y > "$R/y.txt"; git -C "$R" add y.txt
git -C "$R" commit -qm $'Tarea\nAsistente: DeepSeek' 2> "$TMP/e.log"
contiene "$(cat "$TMP/e.log")" "aviso: el commit no lleva" "avisa del trailer pegado al cuerpo"
echo z > "$R/z.txt"; git -C "$R" add z.txt
git -C "$R" commit -qm $'Tarea 2\n\nAsistente: DeepSeek' 2> "$TMP/e.log"
[[ ! -s "$TMP/e.log" ]] && bien "no avisa con el trailer bien puesto" || mal "aviso de más: $(cat "$TMP/e.log")"

echo "5. Traspaso y bloqueos"
cd "$R"
scripts/traspaso.sh bloquear deepseek deepseek/tarea > /dev/null && bien "bloquea"
scripts/traspaso.sh bloquear claude deepseek/tarea 2> /dev/null && mal "permite el doble bloqueo" || bien "deniega la rama del otro"
scripts/traspaso.sh bloquear claude main 2> /dev/null && mal "permite bloquear main" || bien "deniega la rama principal"
contiene "$(scripts/traspaso.sh estado)" "Pendiente para el siguiente agente" "estado lee ESTADO_AGENTES.md"
contiene "$(scripts/traspaso.sh revisiones)" "Sin informe de revisión" "sin informe"
scripts/traspaso.sh liberar deepseek > /dev/null && bien "libera"

echo "6. Límite de vueltas de revisión"
inf=docs/revisiones/deepseek-tarea.md
printf '# Revisión de `deepseek/tarea`\n- **Veredicto:** CAMBIOS\n' > "$inf"
contiene "$(scripts/traspaso.sh revisiones)" "Vueltas: 1 de 3" "cuenta la primera vuelta"
printf '\n## Respuesta\n- hecho\n\n## Revisión 2 (Claude)\n**Veredicto: CAMBIOS**\n\n## Revisión 3 (Claude)\n**Veredicto: CAMBIOS**\n' >> "$inf"
contiene "$(scripts/traspaso.sh revisiones)" "LÍMITE: ya van 3 vueltas" "avisa al llegar a 3 sin APTO"
sed -i 's/^\*\*Veredicto: CAMBIOS\*\*$/**Veredicto: APTO.**/' "$inf"
salida="$(scripts/traspaso.sh revisiones)"
[[ "$salida" != *LÍMITE* ]] && bien "no avisa si la última vuelta es APTO" || mal "avisa con APTO"
contiene "$(FLUJO_MAX_REVISIONES=4 scripts/traspaso.sh revisiones)" "de 4" "FLUJO_MAX_REVISIONES cambia el máximo"
git add -A && git commit -qm $'Revisión: deepseek/tarea — APTO\n\nAsistente: Claude'

echo "7. Fusión con el hook de verificación"
git switch -q main
git merge -q --no-edit deepseek/tarea > /dev/null 2>&1 && bien "fusiona con verificar.sh en verde" || mal "la fusión falla"
git switch -qc claude/rompe
sed -i 's|^PASOS=(|PASOS=(\n    "falla a propósito\|false"|' scripts/verificar.sh
git commit -qam $'Rompe\n\nAsistente: Claude'
git switch -q main
git merge -q --no-edit claude/rompe > /dev/null 2>&1 && mal "fusiona con la verificación en rojo" || bien "bloquea la fusión si verificar.sh falla"
git merge --abort 2>/dev/null || true

echo "8. Traspaso entre dos clones (la rama solo está en origin)"
git clone -q --bare "$R" "$TMP/origen.git"
git clone -q "$TMP/origen.git" "$TMP/clon-deepseek"
git clone -q "$TMP/origen.git" "$TMP/clon-claude"
cd "$TMP/clon-deepseek"
git switch -qc deepseek/remota
sed -i 's/^## Pendiente para el siguiente agente$/&\n\n- **Claude:** revisar la rama remota./' ESTADO_AGENTES.md
GIT_COMMITTER_DATE="$(date -d '+1 minute' '+%s %z')" git commit -qam $'Tarea remota\n\nAsistente: DeepSeek'
git push -q origin deepseek/remota 2> /dev/null
cd "$TMP/clon-claude"
git fetch -q
salida="$(scripts/traspaso.sh estado)"
contiene "$salida" "revisar la rama remota" "tras git fetch, estado lee el traspaso de origin"
contiene "$salida" 'origin/deepseek/remota' "estado dice en qué rama está"
git switch -q deepseek/remota 2> /dev/null && bien "git switch abre la rama remota" || mal "no se puede abrir la rama remota"
contiene "$(scripts/traspaso.sh estado)" "Origen: la rama actual" "una vez abierta, es la rama actual"

echo "9. Repositorio con ficheros propios"
R2="$(nuevo_repo propio)"
cd "$R2"
printf 'Mis reglas\n' > CLAUDE.md
printf 'Mi protocolo\n' > AGENTS.md
printf '# Mi constitución\n' > CONSTITUTION.md
printf 'node_modules/\n' > .gitignore
salida="$("$KIT/instalar.sh" --conflictos saltar "$R2")"
[[ "$(cat AGENTS.md)" == "Mi protocolo" && "$(cat CLAUDE.md)" == "Mis reglas" ]] && bien "saltar: no toca AGENTS.md ni CLAUDE.md" || mal "saltar sobrescribe"
[[ "$(cat CONSTITUTION.md)" == "# Mi constitución" ]] && bien "la constitución propia no se toca" || mal "pisa la constitución"
grep -qx '.traspaso/' .gitignore && grep -qx 'node_modules/' .gitignore && bien ".gitignore: añade sin quitar" || mal ".gitignore mal"
grep -qx '.idea/' .gitignore && grep -qx '.vscode/' .gitignore && bien ".gitignore: ignora .idea/ y .vscode/" || mal "falta .idea/ o .vscode/"
"$KIT/instalar.sh" --conflictos nuevo "$R2" > /dev/null
[[ -f AGENTS.md.flujo-nuevo && "$(cat AGENTS.md)" == "Mi protocolo" ]] && bien "nuevo: guarda AGENTS.md.flujo-nuevo" || mal "nuevo falla"
"$KIT/instalar.sh" --conflictos sobrescribir "$R2" > /dev/null
[[ "$(cat AGENTS.md.antes-flujo)" == "Mi protocolo" ]] && grep -q 'Palabras clave' AGENTS.md && bien "sobrescribir: copia .antes-flujo" || mal "sobrescribir falla"
[[ "$(head -1 CLAUDE.md)" == "@AGENTS.md" ]] && grep -qx 'Mis reglas' CLAUDE.md && bien "CLAUDE.md propio: añade @AGENTS.md y conserva el resto" || mal "CLAUDE.md mal"
"$KIT/instalar.sh" --simular "$R2" > /dev/null && bien "--simular no falla"

echo "10. Errores de uso"
"$KIT/instalar.sh" "$TMP" > /dev/null 2>&1 && mal "acepta una carpeta sin git" || bien "rechaza una carpeta sin git"
"$KIT/instalar.sh" --conflictos raro "$R2" > /dev/null 2>&1 && mal "acepta un modo raro" || bien "rechaza un modo no válido"

echo "11. Prompts"
for p in "$KIT"/prompts/*.md; do
    (( $(grep -c '^```' "$p") % 2 == 0 )) || mal "bloque de código sin cerrar en ${p##*/}"
done
bien "los bloques de código se cierran"

printf '\nKIT OK (%d comprobaciones)\n' "$ok"
