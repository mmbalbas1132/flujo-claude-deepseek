#!/usr/bin/env bash
# Traspaso de contexto entre los asistentes del proyecto (Art. 5 de CONSTITUTION.md).
# Kit «flujo Claude–DeepSeek», versión 1.1.2.
#
#   scripts/traspaso.sh                              # igual que «estado»
#   scripts/traspaso.sh estado                       # resumen para quien empieza
#   scripts/traspaso.sh bloquear <claude|deepseek> <rama>
#   scripts/traspaso.sh liberar  <claude|deepseek>
#   scripts/traspaso.sh quien                        # bloqueos activos
#   scripts/traspaso.sh revisiones [rama]            # vueltas de revisión de una rama (Art. 6)
#   scripts/traspaso.sh vueltas [rama]               # número de la vuelta que se está confirmando
#                                                    # (lo usa el hook commit-msg)
#   scripts/traspaso.sh revisar <rama>               # prepara la revisión: resumen y diff a leer
#
# «estado» imprime el resumen y lo guarda en .traspaso/ultimo.md (ignorado por git).
# Los bloqueos se guardan en la carpeta .git común a todos los worktrees
# (<repo>/.git/traspaso/): en .traspaso/ cada worktree vería solo los suyos.
#
# Este script solo lee del repositorio: nunca hace commit, push ni cambia de rama.
# Sale con 0 si todo va bien, 1 si deniega el bloqueo y 2 si se usa mal.

set -euo pipefail

# Dentro de un hook de git, GIT_DIR y compañía apuntan a otro repositorio.
# shellcheck disable=SC2046
unset $(git rev-parse --local-env-vars)
export GIT_OPTIONAL_LOCKS=0   # no estorbar al git del otro asistente

# El repositorio es el de este script, se llame desde donde se llame.
cd "$(dirname "${BASH_SOURCE[0]}")/.."
RAIZ="$(git rev-parse --show-toplevel)"
cd "$RAIZ"
BLOQUEOS="$(git rev-parse --path-format=absolute --git-common-dir)/traspaso"
FICHERO="ESTADO_AGENTES.md"
# Máximo de vueltas de revisión antes de que decida el autor (Art. 6).
MAX_REVISIONES="${FLUJO_MAX_REVISIONES:-3}"

# La rama principal: la de origin/HEAD si existe; si no, main o master.
rama_principal() {
    local r
    r="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
    r="${r#origin/}"
    case "$r" in claude/* | deepseek/*) r="" ;; esac   # nunca es una rama de asistente
    if [[ -n "$r" ]]; then echo "$r"; return; fi
    if git show-ref --verify --quiet refs/heads/master && ! git show-ref --verify --quiet refs/heads/main; then
        echo master
    else
        echo main
    fi
}
PRINCIPAL="$(rama_principal)"

error() { printf 'traspaso: %s\n' "$1" >&2; }

uso() {
    error "uso: traspaso.sh [estado | bloquear <claude|deepseek> <rama> | liberar <claude|deepseek> | quien | revisiones [rama] | vueltas [rama] | revisar <rama>]"
    exit 2
}

comprobar_agente() {
    case "${1:-}" in
        claude | deepseek) ;;
        *) error "agente desconocido: «${1:-}» (claude o deepseek)"; exit 2 ;;
    esac
}

# Recorta la entrada a N líneas sin cortar la tubería (head daría SIGPIPE).
limitar() {
    awk -v n="$1" 'NR <= n { print } END { if (NR > n) printf "… y %d líneas más\n", NR - n }'
}

# Lee el bloqueo de un agente en las variables b_rama, b_desde y b_carpeta.
leer_bloqueo() {
    [[ -f "$BLOQUEOS/$1" ]] || return 1
    IFS=$'\t' read -r b_rama b_desde b_carpeta < "$BLOQUEOS/$1"
}

quien() {
    local agente hay=0 b_rama b_desde b_carpeta
    for agente in claude deepseek; do
        if leer_bloqueo "$agente"; then
            printf -- '- %s: `%s` desde %s (en %s)\n' "$agente" "$b_rama" "$b_desde" "$b_carpeta"
            hay=1
        fi
    done
    [[ $hay == 1 ]] || echo "Sin bloqueos."
}

# Evita que los dos agentes comprueben y bloqueen en el mismo instante.
exclusiva() {
    mkdir -p "$BLOQUEOS"
    command -v flock >/dev/null 2>&1 || return 0
    exec 9> "$BLOQUEOS/.mutex"
    flock -w 5 9 || { error "otro traspaso está en marcha; repite la orden"; exit 1; }
}

bloquear() {
    [[ $# == 2 ]] || uso
    comprobar_agente "$1"
    local agente="$1" rama="${2#refs/heads/}" otro=claude tmp b_rama b_desde b_carpeta
    [[ "$agente" == claude ]] && otro=deepseek
    git check-ref-format "refs/heads/$rama" || { error "nombre de rama no válido: «$rama»"; exit 2; }
    if [[ "$rama" == "$PRINCIPAL" ]]; then
        error "denegado: en $PRINCIPAL no trabaja ningún asistente (Art. 5). Crea $agente/<tarea>."
        exit 1
    fi
    contar_vueltas "$rama"
    if limite_agotado; then
        error "denegado: «$rama» lleva $v_n vueltas sin APTO (máximo $MAX_REVISIONES). Decide el autor (Art. 6.4)."
        error "Solo si el autor lo ordena: FLUJO_MAX_REVISIONES=$((v_n + 1)) scripts/traspaso.sh bloquear $agente $rama"
        exit 1
    fi
    exclusiva
    if leer_bloqueo "$otro"; then
        if [[ "$b_rama" == "$rama" ]]; then
            error "denegado: $otro tiene «$rama» desde $b_desde. Espera a que la libere."
            exit 1
        fi
        error "aviso: $otro trabaja en «$b_rama» ($b_carpeta)."
        error "Si es esta misma carpeta, usa otra: git worktree add ../wt-<tarea> <rama>"
    fi
    if leer_bloqueo "$agente" && [[ "$b_rama" != "$rama" ]]; then
        error "aviso: $agente deja de tener «$b_rama»; solo hay un bloqueo por agente."
    fi
    tmp="$(mktemp "$BLOQUEOS/.tmp.XXXXXX")"
    printf '%s\t%s\t%s\n' "$rama" "$(date '+%Y-%m-%d %H:%M')" "$RAIZ" > "$tmp"
    mv -f "$tmp" "$BLOQUEOS/$agente"
    echo "Bloqueada «$rama» para $agente."
}

liberar() {
    [[ $# == 1 ]] || uso
    comprobar_agente "$1"
    local b_rama b_desde b_carpeta
    exclusiva
    if leer_bloqueo "$1"; then
        rm -f "$BLOQUEOS/$1"
        echo "Liberada «$b_rama» ($1)."
    else
        echo "$1 no tenía ningún bloqueo."
    fi
}

# Una sección «## …» del fichero de traspaso (entrada estándar), sin el título.
seccion() {
    awk -v t="## $1" '/^## / { dentro = ($0 == t); next } dentro' | sed '/^[[:space:]]*$/d' | limitar 25
}

# La fusión que llevó un commit a la rama principal: «hash asunto». Nada si aún no está en ella o si
# se hizo directamente allí.
fusion_de() {
    local ref c
    for ref in "refs/heads/$PRINCIPAL" "refs/remotes/origin/$PRINCIPAL"; do
        git merge-base --is-ancestor "$1" "$ref" 2>/dev/null || continue
        while read -r c; do
            git merge-base --is-ancestor "$1" "$c" || continue
            if ! git merge-base --is-ancestor "$1" "$c^1"; then git log -1 --format='%h %s' "$c"; fi
            return 0
        done < <(git rev-list --first-parent --reverse "$1..$ref")
        return 0
    done
}

# El traspaso más reciente puede estar confirmado en la rama del otro asistente:
# se busca en todas las ramas locales y en las de origin, no solo en la actual. Las de
# origin se ven según el último «git fetch»: este script no se conecta a la red.
traspaso() {
    local ultimo="" commit ref texto origen fusion=""
    if [[ -n "$(git status --porcelain -- "$FICHERO")" && -f "$FICHERO" ]]; then
        texto="$(< "$FICHERO")"
        origen="esta carpeta, con cambios sin confirmar"
    else
        ultimo="$(git log -1 --source --format='%H%x09%S' HEAD --branches --remotes=origin -- "$FICHERO" 2>/dev/null || true)"
        if [[ -z "$ultimo" ]]; then
            echo "(no hay $FICHERO en ninguna rama local ni de origin)"
            return
        fi
        IFS=$'\t' read -r commit ref <<< "$ultimo"
        texto="$(git show "$commit:$FICHERO" 2>/dev/null || true)"
        if git merge-base --is-ancestor "$commit" HEAD; then
            origen="la rama actual"
        else
            origen="\`${ref#refs/heads/}\`, más reciente que el de la rama actual"
        fi
        fusion="$(fusion_de "$commit")"
        origen="$origen (commit ${commit:0:7}; completo: git show ${commit:0:7}:$FICHERO)"
    fi
    echo "Origen: $origen"
    if [[ -n "$fusion" ]]; then
        echo "OJO: la rama de este traspaso ya está fusionada en $PRINCIPAL ($fusion)."
        echo "Si abajo se pide revisarla, corregirla o fusionarla, ya está hecho. El resto sigue pendiente."
    fi
    local nombre
    for nombre in "Última actualización" "Pendiente para el siguiente agente" "Revisión pendiente"; do
        printf '\n### %s\n\n' "$nombre"
        seccion "$nombre" <<< "$texto"
    done
}

resumen() {
    local rama base="" ref agente b_rama b_desde b_carpeta
    rama="$(git branch --show-current)"
    echo "# Estado para el traspaso"
    echo
    echo "- Fecha: $(date '+%Y-%m-%d %H:%M')"
    echo "- Carpeta: $RAIZ"
    echo "- Rama: ${rama:-(HEAD separada)}"
    echo "- HEAD: $(git log -1 --format='%h %s' 2>/dev/null || echo '(sin commits)')"
    printf '\n## Bloqueos\n\n'
    quien
    for agente in claude deepseek; do
        if [[ -n "$rama" ]] && leer_bloqueo "$agente" && [[ "$b_rama" == "$rama" ]]; then
            echo "ATENCIÓN: la rama actual la tiene $agente. Si no eres tú, no la toques."
        fi
    done
    printf '\n## Traspaso (%s)\n\n' "$FICHERO"
    traspaso
    printf '\n## Cambios sin confirmar\n\n'
    local cambios
    cambios="$(git -c core.quotepath=false status --short | limitar 30)"
    echo "${cambios:-Ninguno.}"
    printf '\n## Revisión de la rama\n\n'
    if [[ -n "$rama" ]]; then revisiones "$rama"; else echo "(HEAD separada)"; fi
    printf '\n## Diferencias con %s\n\n' "$PRINCIPAL"
    for ref in "refs/heads/$PRINCIPAL" "refs/remotes/origin/$PRINCIPAL"; do
        if base="$(git merge-base "$ref" HEAD 2>/dev/null)"; then break; fi
    done
    if [[ -n "$base" ]]; then
        cambios="$(git -c core.quotepath=false diff --stat=100 "$base" | limitar 30)"
        echo "${cambios:-Ninguna.}"
    else
        echo "(no hay $PRINCIPAL con el que comparar)"
    fi
    printf '\n## Últimos 5 commits\n\n'
    git log -5 --format='%h %ad %s' --date=format:'%d/%m %H:%M' 2>/dev/null || echo "(sin commits)"
    printf '\n## Worktrees\n\n'
    git worktree list
    local basura
    basura="$([[ -x scripts/limpiar.sh ]] && scripts/limpiar.sh --resumen 2>/dev/null || true)"
    if [[ -n "$basura" ]]; then printf '\n## Limpieza\n\n%s\n' "$basura"; fi
}

# La copia más avanzada de una rama: la de origin si contiene a la local; si no, la local.
ref_de() {
    local l="refs/heads/$1" o="refs/remotes/origin/$1" hay_l=0 hay_o=0
    git show-ref --verify --quiet "$l" && hay_l=1
    git show-ref --verify --quiet "$o" && hay_o=1
    if [[ $hay_o == 1 ]] && { [[ $hay_l == 0 ]] || git merge-base --is-ancestor "$l" "$o"; }; then
        echo "$o"
    elif [[ $hay_l == 1 ]]; then
        echo "$l"
    else
        return 1
    fi
}

# Commits de revisión de una rama que aún no están en la principal: «hash asunto», el último primero.
commits_revision() {  # commits_revision <rama> <ref>
    local r excluir=()
    for r in "refs/heads/$PRINCIPAL" "refs/remotes/origin/$PRINCIPAL"; do
        if git show-ref --verify --quiet "$r"; then excluir+=("$r"); fi
    done
    git log --format='%H %s' "$2" --not "${excluir[@]}" | awk -v rama="$1" '
        $2 ~ /^Revisión/ { i = index($0, ": "); split(substr($0, i + 2), p, " "); if (i && p[1] == rama) print }'
}

# Deja en v_n las vueltas de revisión, en v_veredicto el último veredicto, en v_informe la ruta del
# informe y en v_ultima el último commit de revisión. Cuenta por dos vías y se queda con la mayor:
# los títulos «Revisión N» del informe (con cualquier número de #) y los commits «Revisión: <rama>».
contar_vueltas() {
    local rama="$1" ref="" texto="" titulos commits
    v_n=0 v_commits=0 v_veredicto="" v_ultima="" v_ref="" v_informe="docs/revisiones/${rama//\//-}.md"
    ref="$(ref_de "$rama" || true)"
    v_ref="$ref"
    if [[ "$rama" == "$(git branch --show-current)" && -f "$v_informe" ]] &&
        { [[ -z "$ref" ]] || [[ -n "$(git status --porcelain -- "$v_informe")" ]]; }; then
        texto="$(< "$v_informe")"
    elif [[ -n "$ref" ]]; then
        texto="$(git show "$ref:$v_informe" 2>/dev/null || true)"
    fi
    v_veredicto="$(tr -d '*' <<< "$texto" | sed -nE 's/^[-[:space:]]*(Veredicto: *.*)$/\1/p' | tail -1)"
    titulos="$(sed -nE 's/^#{1,4} +Revisión +([0-9]+).*/\1/p' <<< "$texto" | sort -n | tail -1)"
    if [[ -n "$titulos" ]]; then v_n="$titulos"; elif [[ -n "$v_veredicto" ]]; then v_n=1; fi
    if [[ -n "$ref" ]]; then
        commits="$(commits_revision "$rama" "$ref")"
        if [[ -n "$commits" ]]; then
            v_commits="$(wc -l <<< "$commits")"
            if (( v_commits > v_n )); then v_n="$v_commits"; fi
            v_ultima="$(sed -n '1s/ .*//p' <<< "$commits")"
            if [[ -z "$v_veredicto" ]]; then v_veredicto="Veredicto: $(sed -n '1s/.*— *//p' <<< "$commits")"; fi
        fi
    fi
}

es_apto() { grep -qE '^Veredicto: *APTO' <<< "$v_veredicto"; }
limite_agotado() { (( v_n >= MAX_REVISIONES )) && ! es_apto; }

# La vuelta a la que corresponde un informe a punto de confirmarse: la que digan sus títulos o, si
# es mayor, la siguiente a las ya confirmadas.
vueltas() {
    local rama="${1:-$(git branch --show-current)}"
    contar_vueltas "$rama"
    if (( v_commits + 1 > v_n )); then v_n=$((v_commits + 1)); fi
    echo "$v_n"
}

revisiones() {
    local rama="${1:-$(git branch --show-current)}"
    [[ -n "$rama" ]] || { echo "(HEAD separada)"; return; }
    contar_vueltas "$rama"
    if (( v_n == 0 )); then
        echo "Sin informe de revisión ($v_informe)."
        return
    fi
    echo "- Informe: $v_informe"
    echo "- Vueltas: $v_n de $MAX_REVISIONES"
    echo "- Último veredicto: ${v_veredicto:-(no encontrado)}"
    if limite_agotado; then
        echo "LÍMITE: ya van $v_n vueltas sin APTO. No se abre otra: decide el autor (Art. 6.4)."
    elif es_apto && [[ -n "$v_ultima" && -n "$(git log -1 --format=%h "$v_ultima..$v_ref")" ]]; then
        echo "OJO: hay commits posteriores al APTO. Ese veredicto no los cubre."
    fi
}

# Prepara una revisión sin que el revisor tenga que explorar: imprime el resumen y deja en
# .traspaso/revision.diff lo que hay que leer. En la vuelta 1, la rama entera; después, solo lo
# cambiado desde la última revisión (Art. 6.3).
revisar() {
    [[ $# == 1 ]] || uso
    local rama="$1" base desde principal otros borrados diff=.traspaso/revision.diff
    local fuera=(':(exclude,glob)**/*.lock' ':(exclude,glob)**/package-lock.json' ':(exclude,glob)**/pnpm-lock.yaml'
        ':(exclude)docs/revisiones' ":(exclude)$FICHERO")
    contar_vueltas "$rama"
    [[ -n "$v_ref" ]] || { error "no existe la rama «$rama» (¿falta git fetch?)"; exit 1; }
    if limite_agotado; then
        error "«$rama» lleva $v_n vueltas sin APTO: no se revisa más. Decide el autor (Art. 6.4)."
        exit 1
    fi
    principal="refs/remotes/origin/$PRINCIPAL"
    git show-ref --verify --quiet "$principal" || principal="refs/heads/$PRINCIPAL"
    base="$(git merge-base "$principal" "$v_ref")" || { error "«$rama» no parte de $PRINCIPAL"; exit 1; }
    desde="${v_ultima:-$base}"
    mkdir -p .traspaso
    git diff "$desde" "$v_ref" -- . "${fuera[@]}" > "$diff"
    echo "# Revisión $((v_n + 1)) de $MAX_REVISIONES · $rama"
    echo
    echo "- Commit que se revisa: $(git log -1 --format='%h %s' "$v_ref")"
    if [[ -n "$v_ultima" ]]; then
        echo "- Alcance: solo lo cambiado desde la revisión anterior (${desde:0:7}) y los bloqueantes de $v_informe"
        if [[ -n "$(git rev-list --merges "$desde..$v_ref")" ]]; then
            echo "- OJO: se ha integrado otra rama desde entonces; el diff incluye también esos cambios"
        fi
    else
        echo "- Alcance: la rama entera, desde ${desde:0:7}"
    fi
    echo "- Diff a leer: $diff ($(wc -l < "$diff") líneas, $(( ($(wc -c < "$diff") + 1023) / 1024 )) KB)"
    otros="$(git -c core.quotepath=false diff --name-only "$desde" "$v_ref" -- '*.lock' '*package-lock.json' '*pnpm-lock.yaml')"
    if [[ -n "$otros" ]]; then echo "- Fuera del diff, por ser ficheros de bloqueo: ${otros//$'\n'/, }"; fi
    borrados="$(git -c core.quotepath=false diff --no-renames --diff-filter=D --name-only "$desde" "$v_ref" -- docs/revisiones)"
    if [[ -n "$borrados" ]]; then echo "- Informes borrados, fuera del diff: ${borrados//$'\n'/, }"; fi
    if [[ ! -s "$diff" ]]; then
        echo "- OJO: el diff está vacío. Lo que haya cambiado se ve con: git diff ${desde:0:7} $(git rev-parse --short "$v_ref")"
    fi
    printf '\n## Commits\n\n'
    git log --format='%h %s' "$desde..$v_ref" | limitar 30
    printf '\n## Ficheros\n\n'
    git -c core.quotepath=false diff --stat=100 "$desde" "$v_ref" -- . "${fuera[@]}" | limitar 60
}

estado() {
    [[ $# == 0 ]] || uso
    local texto tmp
    texto="$(resumen)"
    printf '%s\n' "$texto"
    # La copia es una comodidad: si no se puede escribir, el resumen ya ha salido.
    if mkdir -p .traspaso 2>/dev/null && tmp="$(mktemp .traspaso/.tmp.XXXXXX 2>/dev/null)"; then
        printf '%s\n' "$texto" > "$tmp"
        mv -f "$tmp" .traspaso/ultimo.md
    else
        error "aviso: no se ha podido escribir .traspaso/ultimo.md"
    fi
}

orden="${1:-estado}"
[[ $# == 0 ]] || shift
case "$orden" in
    estado) estado "$@" ;;
    bloquear) bloquear "$@" ;;
    liberar) liberar "$@" ;;
    quien) [[ $# == 0 ]] || uso; quien ;;
    revisiones) [[ $# -le 1 ]] || uso; revisiones "$@" ;;
    vueltas) [[ $# -le 1 ]] || uso; vueltas "$@" ;;
    revisar) revisar "$@" ;;
    *) uso ;;
esac
