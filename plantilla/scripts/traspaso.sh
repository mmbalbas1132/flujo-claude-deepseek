#!/usr/bin/env bash
# Traspaso de contexto entre los asistentes del proyecto (Art. 5 de CONSTITUTION.md).
# Kit «flujo Claude–DeepSeek», versión 1.0.2.
#
#   scripts/traspaso.sh                              # igual que «estado»
#   scripts/traspaso.sh estado                       # resumen para quien empieza
#   scripts/traspaso.sh bloquear <claude|deepseek> <rama>
#   scripts/traspaso.sh liberar  <claude|deepseek>
#   scripts/traspaso.sh quien                        # bloqueos activos
#   scripts/traspaso.sh revisiones [rama]            # vueltas de revisión de una rama (Art. 6)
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
    error "uso: traspaso.sh [estado | bloquear <claude|deepseek> <rama> | liberar <claude|deepseek> | quien | revisiones [rama]]"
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

# El traspaso más reciente puede estar confirmado en la rama del otro asistente:
# se busca en todas las ramas locales y en las de origin, no solo en la actual. Las de
# origin se ven según el último «git fetch»: este script no se conecta a la red.
traspaso() {
    local ultimo="" commit ref texto origen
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
        origen="$origen (commit ${commit:0:7}; completo: git show ${commit:0:7}:$FICHERO)"
    fi
    echo "Origen: $origen"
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
}

# Cuenta las vueltas del informe docs/revisiones/<rama-con-guiones>.md: la primera
# revisión y cada sección «## Revisión N». Avisa al llegar al máximo (Art. 6).
revisiones() {
    local rama="${1:-$(git branch --show-current)}" informe n veredicto
    [[ -n "$rama" ]] || { echo "(HEAD separada)"; return; }
    informe="docs/revisiones/${rama//\//-}.md"
    if [[ ! -f "$informe" ]]; then
        echo "Sin informe de revisión ($informe)."
        return
    fi
    n="$(grep -cE '^## Revisión [0-9]+' "$informe" || true)"
    n=$((n + 1))
    veredicto="$(grep -E '^\*\*Veredicto:|^- \*\*Veredicto:\*\*' "$informe" | tail -1 | sed 's/^[-* ]*//; s/\*//g')"
    echo "- Informe: $informe"
    echo "- Vueltas: $n de $MAX_REVISIONES"
    echo "- Último veredicto: ${veredicto:-(no encontrado)}"
    if (( n >= MAX_REVISIONES )) && ! grep -qiE 'veredicto:[^A-Za-z]*APTO' <<< "$veredicto"; then
        echo "LÍMITE: ya van $n vueltas sin APTO. No se abre otra: decide el autor (Art. 6.4)."
    fi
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
    *) uso ;;
esac
