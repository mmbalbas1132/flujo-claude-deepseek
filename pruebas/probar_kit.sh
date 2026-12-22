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
[[ "$(scripts/traspaso.sh revisiones)" != *OJO* ]] && bien "APTO recién dado: sin aviso" || mal "avisa de commits que no hay"
git switch -qc deepseek/titulos main
inf=docs/revisiones/deepseek-titulos.md
printf '# Informe\n\n# Revisión 1 de `x`\n- **Veredicto:** CAMBIOS NECESARIOS\n\n## Bloqueantes de la Revisión 1\n\n# Revisión 2 de `x`\n- **Veredicto: CAMBIOS** (1)\n' > "$inf"
contiene "$(scripts/traspaso.sh revisiones)" "Vueltas: 2 de 3" "cuenta los títulos con un solo #"
rm "$inf"
for i in 1 2 3; do
    echo "$i" > a.txt; git add a.txt; git commit -qm $'Trabajo\n\nAsistente: DeepSeek'
    printf '# Revisión de `x`\n- **Veredicto:** CAMBIOS\n%s\n' "$i" > "$inf"; git add "$inf"
    git commit -qm $'Revisión: deepseek/titulos — CAMBIOS\n\nAsistente: Claude' 2> "$TMP/e.log" || { cat "$TMP/e.log"; mal "rechaza la vuelta $i"; }
done
contiene "$(scripts/traspaso.sh revisiones)" "LÍMITE: ya van 3 vueltas" "cuenta por commits aunque el informe no lleve números"
scripts/traspaso.sh bloquear claude deepseek/titulos 2> /dev/null && mal "bloquea pasado el límite" || bien "deniega la rama al revisor pasado el límite"
scripts/traspaso.sh bloquear deepseek deepseek/titulos 2> /dev/null && mal "bloquea pasado el límite" || bien "y también a su autor"
scripts/traspaso.sh revisar deepseek/titulos > /dev/null 2>&1 && mal "prepara una 4.ª vuelta" || bien "no prepara una 4.ª vuelta"
echo 4 >> "$inf"; git add "$inf"
git commit -qm $'Revisión: deepseek/titulos — CAMBIOS\n\nAsistente: Claude' 2> /dev/null && mal "el hook acepta la 4.ª vuelta" || bien "el hook rechaza el informe de la 4.ª vuelta"
FLUJO_MAX_REVISIONES=4 scripts/traspaso.sh bloquear claude deepseek/titulos > /dev/null && bien "el autor puede permitir una más" || mal "no deja ampliar"
scripts/traspaso.sh liberar claude > /dev/null
git reset -q --hard
git switch -qc 'deepseek/a+b.[c' main 2> /dev/null || git switch -qc 'deepseek/a+b.c' main
rara="$(git branch --show-current)"
for i in 1 2 3 4; do
    echo "$i" > a.txt; git add a.txt
    if git commit -qm "Revisión: $rara — CAMBIOS"$'\n\nAsistente: Claude' 2> /dev/null; then hechas=$i; fi
done
[[ $hechas == 3 ]] && bien "el hook cuenta bien con símbolos en el nombre de la rama" || mal "con «$rara» el hook acepta $hechas vueltas"
git reset -q --hard

echo "6b. Preparar la revisión"
git switch -qc deepseek/diff main
echo uno > uno.txt; echo '{}' > package-lock.json; git add .; git commit -qm $'Uno\n\nAsistente: DeepSeek'
salida="$(scripts/traspaso.sh revisar deepseek/diff)"
contiene "$salida" "Revisión 1 de 3" "revisar: vuelta 1"
grep -q '^+uno' .traspaso/revision.diff && ! grep -q 'package-lock' .traspaso/revision.diff && bien "diff con el código y sin ficheros de bloqueo" || mal "diff incorrecto"
contiene "$salida" "por ser ficheros de bloqueo: package-lock.json" "avisa de lo que deja fuera"
[[ "$salida" != *"Informes borrados"* && "$salida" != *"OJO: el diff"* ]] && bien "sin avisos si el diff trae código" || mal "avisa de más al revisar"
printf '# Revisión de `x`\n- **Veredicto:** CAMBIOS\n' > docs/revisiones/deepseek-diff.md; git add .; git commit -qm $'Revisión: deepseek/diff — CAMBIOS\n\nAsistente: Claude'
echo dos > dos.txt; git add .; git commit -qm $'Dos\n\nAsistente: DeepSeek'
contiene "$(scripts/traspaso.sh revisar deepseek/diff)" "Revisión 2 de 3" "revisar: vuelta 2"
grep -q '^+dos' .traspaso/revision.diff && ! grep -q '^+uno' .traspaso/revision.diff && bien "la vuelta 2 solo trae lo nuevo" || mal "la vuelta 2 repite"
sed -i 's/CAMBIOS/APTO/' docs/revisiones/deepseek-diff.md; git commit -qam $'Revisión: deepseek/diff — APTO\n\nAsistente: Claude'
echo tres > tres.txt; git add .; git commit -qm $'Colado\n\nAsistente: DeepSeek'
contiene "$(scripts/traspaso.sh revisiones)" "OJO: hay commits posteriores al APTO" "avisa de lo añadido tras el APTO"

echo "7. Fusión con el hook de verificación"
git switch -q main
git merge -q --no-edit deepseek/tarea > /dev/null 2>&1 && bien "fusiona con verificar.sh en verde" || mal "la fusión falla"
git switch -qc claude/rompe
sed -i 's|^PASOS=(|PASOS=(\n    "falla a propósito\|false"|' scripts/verificar.sh
git commit -qam $'Rompe\n\nAsistente: Claude'
git switch -q main
git merge -q --no-edit claude/rompe > /dev/null 2>&1 && mal "fusiona con la verificación en rojo" || bien "bloquea la fusión si verificar.sh falla"
git merge --abort 2>/dev/null || true

echo "7b. Traspaso de una rama ya fusionada"
git switch -qc deepseek/turno
sed -i 's/^## Pendiente para el siguiente agente$/&\n\n- **Autor:** fusionar deepseek\/turno./' ESTADO_AGENTES.md
git commit -qam $'Turno\n\nAsistente: DeepSeek'
[[ "$(scripts/traspaso.sh estado)" != *"ya está fusionada"* ]] && bien "sin fusionar, no avisa" || mal "avisa antes de fusionar"
git switch -q main
echo m > m.txt; git add m.txt; FLUJO_PERMITIR_PRINCIPAL=1 git commit -qm "Otro cambio en main"
git merge -q --no-edit deepseek/turno > /dev/null 2>&1
echo n > n.txt; git add n.txt; FLUJO_PERMITIR_PRINCIPAL=1 git commit -qm "Y otro después"
contiene "$(scripts/traspaso.sh estado)" "ya está fusionada en main ($(git log -1 --merges --format=%h)" "avisa y dice en qué fusión"
git branch -qD deepseek/turno
contiene "$(scripts/traspaso.sh estado)" "ya está fusionada" "avisa aunque la rama se haya borrado"
sed -i '/fusionar deepseek.turno/d' ESTADO_AGENTES.md; FLUJO_PERMITIR_PRINCIPAL=1 git commit -qam "Estado al día en main"
[[ "$(scripts/traspaso.sh estado)" != *"ya está fusionada"* ]] && bien "si el traspaso se escribe en main, no avisa" || mal "avisa de más"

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

echo "12. Limpieza"
R3="$(nuevo_repo limpieza)"
"$KIT/instalar.sh" "$R3" > /dev/null < /dev/null; cd "$R3"
seq 50 > a.dat; cp a.dat b.dat; echo hola > docs/suelto.md; echo x > docs/citado.md; echo 'docs/citado.md' > notas.py
git add -A; git commit -qm "Inicio"
git init -q --bare "$TMP/l.git"; git remote add origin "$TMP/l.git"
git switch -qc deepseek/hecha; echo 1 > h; printf 'x\n' > docs/revisiones/deepseek-hecha.md; git add -A; git commit -qm h
git switch -q main; git merge -q --no-ff --no-edit deepseek/hecha
git switch -qc deepseek/viva; echo 2 > v; git add v; git commit -qm v; git switch -q main
git branch deepseek/en-uso; scripts/traspaso.sh bloquear deepseek deepseek/en-uso > /dev/null
git push -q origin --all
salida="$(scripts/limpiar.sh)"
contiene "$salida" "- deepseek/hecha" "lista la rama fusionada"
[[ "$salida" != *deepseek/viva* && "$salida" != *deepseek/en-uso* ]] && bien "no lista la rama viva ni la bloqueada" || mal "lista ramas en uso"
contiene "$salida" "- docs/revisiones/deepseek-hecha.md" "lista el informe cerrado"
git switch -qc deepseek/limpieza main; git rm -q docs/revisiones/deepseek-hecha.md; git commit -qm limpia
informes="$(scripts/traspaso.sh revisar deepseek/limpieza)"
contiene "$informes" "Informes borrados, fuera del diff: docs/revisiones/deepseek-hecha.md" "revisar lista los informes borrados"
contiene "$informes" "OJO: el diff está vacío" "revisar avisa del diff vacío"
git switch -q main; git branch -qD deepseek/limpieza
contiene "$salida" "- a.dat = b.dat" "encuentra copias exactas"
contiene "$salida" "- docs/suelto.md" "encuentra documentos que nadie menciona"
[[ "$salida" != *"docs/citado.md ("* ]] && bien "no propone los mencionados" || mal "propone un documento citado"
[[ -z "$(scripts/limpiar.sh --resumen)" ]] && bien "sin acumulación, no avisa" || mal "avisa de más"
echo x > viejo.orig; git add -f viejo.orig
contiene "$(scripts/limpiar.sh)" "- viejo.orig" "encuentra basura versionada"
contiene "$(scripts/traspaso.sh estado)" "Limpieza pendiente" "estado avisa de la basura"
scripts/verificar.sh > /dev/null 2>&1 && mal "verificar.sh acepta basura" || bien "verificar.sh rechaza la basura"
git rm -qf --cached viejo.orig; rm viejo.orig
scripts/limpiar.sh --borrar < /dev/null > /dev/null 2>&1 && mal "borra sin terminal" || bien "sin terminal no borra"
git show-ref -q --verify refs/heads/deepseek/hecha && bien "la rama sigue ahí" || mal "ha borrado la rama"
if command -v script > /dev/null; then
    printf 'n\n' | script -qec "scripts/limpiar.sh --borrar --remotas" /dev/null > /dev/null || true
    git show-ref -q --verify refs/heads/deepseek/hecha && bien "si contestas que no, no borra" || mal "borra con un no"
    printf 's\n' | script -qec "scripts/limpiar.sh --borrar --remotas" /dev/null > "$TMP/l.log" || { cat "$TMP/l.log"; mal "falla al borrar"; }
    [[ -z "$(git ls-remote origin refs/heads/deepseek/hecha)" ]] && ! git show-ref -q --verify refs/heads/deepseek/hecha && bien "borra la fusionada, local y remota" || { cat "$TMP/l.log"; mal "no la borra"; }
    [[ -n "$(git ls-remote origin refs/heads/deepseek/viva)" ]] && git show-ref -q --verify refs/heads/deepseek/viva && bien "conserva la rama viva" || mal "borra la rama viva"
fi

printf '\nKIT OK (%d comprobaciones)\n' "$ok"
