#!/usr/bin/env bash
# Limpieza del repositorio. Sin opciones solo enseña lo que sobra; no borra nada.
#
#   scripts/limpiar.sh                       # lista ramas ya fusionadas, basura y candidatos
#   scripts/limpiar.sh --resumen             # una línea, solo si se ha acumulado (la usa «estado»)
#   scripts/limpiar.sh --borrar              # borra las ramas locales de la lista, tras preguntar
#   scripts/limpiar.sh --borrar --remotas    # también las de origin
#
# Solo toca ramas claude/* y deepseek/* cuyos commits ya están todos en la rama principal, y solo
# con la confirmación del autor en una terminal: un asistente no puede confirmar por él (Art. 3).
# Los ficheros nunca los borra: los lista para la palabra «limpia» (AGENTS.md), que los quita en
# una rama que se revisa y fusiona como cualquier otra.

set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

BORRAR=0 REMOTAS=0 RESUMEN=0
for a in "$@"; do
    case "$a" in
        --borrar) BORRAR=1 ;;
        --remotas) REMOTAS=1 ;;
        --resumen) RESUMEN=1 ;;
        -h | --ayuda) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "limpiar: opción desconocida: $a (usa --ayuda)" >&2; exit 2 ;;
    esac
done

if [[ $REMOTAS == 1 ]]; then git fetch --quiet --prune origin; fi

principal="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
principal="${principal#origin/}"
case "$principal" in claude/* | deepseek/*) principal="" ;; esac
if [[ -z "$principal" ]]; then
    principal=main
    if git show-ref --verify --quiet refs/heads/master && ! git show-ref --verify --quiet refs/heads/main; then
        principal=master
    fi
fi
# Con remoto manda origin: algo fusionado solo en local todavía no está a salvo.
ref="refs/remotes/origin/$principal"
git show-ref --verify --quiet "$ref" || ref="refs/heads/$principal"

bloqueos="$(git rev-parse --path-format=absolute --git-common-dir)/traspaso"
en_uso="$(git worktree list --porcelain | sed -n 's|^branch refs/heads/||p')"
for f in "$bloqueos/claude" "$bloqueos/deepseek"; do
    if [[ -f "$f" ]]; then en_uso+=$'\n'"$(cut -f1 "$f")"; fi
done

locales=() remotas=()
while read -r rama; do
    [[ -n "$rama" ]] || continue
    if ! grep -qxF -- "$rama" <<< "$en_uso"; then locales+=("$rama"); fi
done < <(git for-each-ref --merged "$ref" --format='%(refname:lstrip=2)' refs/heads/claude refs/heads/deepseek)
while read -r rama hash; do
    [[ -n "$rama" ]] || continue
    if ! grep -qxF -- "$rama" <<< "$en_uso"; then remotas+=("$rama $hash"); fi
done < <(git for-each-ref --merged "$ref" --format='%(refname:lstrip=3) %(objectname)' \
    refs/remotes/origin/claude refs/remotes/origin/deepseek)

contar() { if [[ -n "$1" ]]; then wc -l <<< "$1"; else echo 0; fi; }
bloque() {  # bloque <título> <lista>
    [[ -n "$2" ]] || return 0
    printf '\n%s (%d):\n' "$1" "$(contar "$2")"
    awk 'NR <= 40 { print "  - " $0 } END { if (NR > 40) printf "  … y %d más\n", NR - 40 }' <<< "$2"
}
export GIT_OPTIONAL_LOCKS=0
g() { git -c core.quotepath=false "$@"; }

# 1. Basura segura: versionada pese a estar en .gitignore, o de un tipo que nunca se versiona.
PATRON='\.(antes-flujo|flujo-nuevo|orig|rej|bak|tmp|swp|pyc|pyo)$|~$|:Zone\.Identifier$|(^|/)(\.idea|\.vscode|__pycache__|\.pytest_cache|\.ruff_cache|node_modules|\.venv)/|(^|/)(\.DS_Store|Thumbs\.db)$'
segura="$({ g ls-files -ci --exclude-standard; g ls-files | grep -E "$PATRON" || true; } | sort -u)"
# 2. Informes de revisión de ramas ya fusionadas.
informes="$(g ls-files -- docs/revisiones/ | grep -v '/README\.md$' || true)"
if [[ -n "$informes" ]]; then
    informes="$(comm -12 <(sort <<< "$informes") <(g ls-tree -r --name-only "$ref" -- docs/revisiones/ | sort))"
fi

if [[ $RESUMEN == 1 ]]; then
    if (( ${#locales[@]} + ${#remotas[@]} >= 10 || $(contar "$informes") >= 10 )) || [[ -n "$segura" ]]; then
        echo "Limpieza pendiente: ${#locales[@]} ramas locales y ${#remotas[@]} de origin ya fusionadas, $(contar "$segura") ficheros basura, $(contar "$informes") informes cerrados. Detalle: scripts/limpiar.sh"
    fi
    exit 0
fi

echo "# Limpieza"
bloque "Ramas locales ya fusionadas en ${ref#refs/*/}" "$(printf '%s\n' "${locales[@]}")"
bloque "Ramas de origin ya fusionadas" "$(printf '%s\n' "${remotas[@]% *}")"
bloque "Basura segura: no debería estar versionada" "$segura"
bloque "Informes de ramas ya fusionadas (siguen en el historial de git)" "$informes"

# 3. Candidatos: hay que comprobarlos antes de borrar; aparecer aquí no significa que sobren.
if [[ $BORRAR == 0 ]]; then
    limpios="$(g ls-files -s | awk -F'\t' '{ split($1, a, " "); if (a[1] != "120000" && a[1] != "160000") print a[2] "\t" $2 }')"
    vacio="$(git hash-object -t blob /dev/null)"
    bloque "Candidatos: copias exactas entre sí" "$(awk -F'\t' -v v="$vacio" '
        $1 != v { n[$1]++; f[$1] = f[$1] (f[$1] ? " = " : "") $2 } END { for (h in n) if (n[h] > 1) print f[h] }' <<< "$limpios" | sort)"
    bloque "Candidatos: más de 1 MB" "$(g ls-files -z | xargs -0 -r du -k -- 2>/dev/null | awk -F'\t' '$1 > 1024 { print $2 " (" int($1 / 1024) " MB)" }' | sort)"
    # Documentos cuyo nombre no menciona ningún otro fichero, sin contar los que se leen por su cuenta.
    sueltos=""
    while IFS= read -r doc; do
        [[ -n "$doc" ]] || continue
        if ! g grep -qF -e "$(basename "$doc")" -- . ":(exclude,literal)$doc" ':(exclude)docs/revisiones'; then
            sueltos+="$doc (último cambio: $(git log -1 --format=%as -- "$doc"))"$'\n'
        fi
    done < <(g ls-files -- '*.md' '*.txt' | grep -vE '(^|/)(README|LEEME|LICENSE|CHANGELOG|CONTRIBUTING|AGENTS|CLAUDE|CONSTITUTION|ESTADO_AGENTES|requirements[^/]*)\.(md|txt)$|^docs/revisiones/|^\.(claude|opencode|github)/' || true)
    bloque "Candidatos: documentos que nadie menciona" "${sueltos%$'\n'}"
fi

if [[ $BORRAR == 0 ]]; then
    echo
    echo "No se ha borrado nada."
    echo "  Ramas: el autor ejecuta scripts/limpiar.sh --borrar [--remotas]"
    echo "  Ficheros: el autor escribe «limpia» a DeepSeek, que los quita en una rama revisable"
    exit 0
fi
[[ $REMOTAS == 1 ]] || remotas=()
total=$(( ${#locales[@]} + ${#remotas[@]} ))
if [[ $total == 0 ]]; then echo; echo "No hay ramas que borrar."; exit 0; fi
if [[ ! -t 0 ]]; then
    echo "limpiar: el borrado lo confirma el autor en una terminal. No se ha borrado nada." >&2
    exit 1
fi
echo
read -r -p "¿Borrar ${#locales[@]} ramas locales y ${#remotas[@]} de origin? [s/N] " respuesta || respuesta=n
case "$respuesta" in s | S | si | sí | Sí) ;; *) echo "No se ha borrado nada."; exit 0 ;; esac

fallos=0
# -D no pierde nada: se acaba de comprobar que sus commits están en la principal.
for r in "${locales[@]}"; do git branch -D -- "$r" || fallos=1; done
# Con lease, si alguien ha subido algo a la rama desde el fetch, no se borra.
for r in "${remotas[@]}"; do
    git push --no-verify "--force-with-lease=refs/heads/${r% *}:${r#* }" origin ":refs/heads/${r% *}" || fallos=1
done
exit "$fallos"
