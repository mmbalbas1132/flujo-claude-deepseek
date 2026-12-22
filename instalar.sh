#!/usr/bin/env bash
# Instala el flujo Claude–DeepSeek en un repositorio git.
#
#   ./instalar.sh [opciones] <carpeta-del-repositorio>
#
# Opciones:
#   --nombre "Mi proyecto"   nombre que aparece en la constitución (por defecto, el de la carpeta)
#   --rama main              rama principal (por defecto: origin/HEAD, o main/master si existe)
#   --conflictos MODO        qué hacer si un fichero del flujo ya existe y es distinto:
#                              preguntar    (por defecto en una terminal)
#                              saltar       (por defecto sin terminal: lo deja como está)
#                              nuevo        (deja el tuyo y guarda el del kit como <fichero>.flujo-nuevo)
#                              sobrescribir (guarda el tuyo como <fichero>.antes-flujo y pone el del kit)
#   --simular                dice lo que haría sin escribir nada
#   -h, --ayuda              esta ayuda
#
# Es idempotente: ejecutarlo dos veces no cambia nada la segunda. Nunca sobrescribe sin
# preguntar (salvo con --conflictos sobrescribir, y aun así guarda una copia), nunca hace commit
# ni push y nunca toca .env. Los documentos del proyecto (constitución, estado, verificar.sh) solo
# se crean si no existen: una vez instalados son tuyos.

set -euo pipefail

KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLANTILLA="$KIT/plantilla"
VERSION="1.1.1"

# Ficheros que se crean solo si faltan: a partir de ahí los edita el proyecto.
DEL_PROYECTO=(
    CONSTITUTION.md
    ESTADO_AGENTES.md
    scripts/verificar.sh
    docs/revisiones/README.md
)

NOMBRE=""
RAMA=""
MODO=""
SIMULAR=0
DESTINO=""

ayuda() { sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; }
error() { printf 'instalar: %s\n' "$1" >&2; exit "${2:-1}"; }

while [[ $# -gt 0 ]]; do
    case "$1" in
        --nombre) [[ $# -ge 2 ]] || error "falta el valor de --nombre" 2; NOMBRE="$2"; shift 2 ;;
        --rama) [[ $# -ge 2 ]] || error "falta el valor de --rama" 2; RAMA="$2"; shift 2 ;;
        --conflictos) [[ $# -ge 2 ]] || error "falta el valor de --conflictos" 2; MODO="$2"; shift 2 ;;
        --simular) SIMULAR=1; shift ;;
        -h | --ayuda) ayuda; exit 0 ;;
        -*) error "opción desconocida: $1 (usa --ayuda)" 2 ;;
        *) [[ -z "$DESTINO" ]] || error "solo se admite una carpeta" 2; DESTINO="$1"; shift ;;
    esac
done

[[ -n "$DESTINO" ]] || { ayuda; exit 2; }
[[ -d "$DESTINO" ]] || error "no existe la carpeta «$DESTINO»"
[[ -d "$PLANTILLA" ]] || error "no encuentro la plantilla en $PLANTILLA"

# Hay terminal si /dev/tty se puede abrir de verdad (en un contenedor puede existir sin serlo).
TTY=0
if { : < /dev/tty; } 2>/dev/null; then TTY=1; fi
if [[ -z "$MODO" ]]; then
    if [[ $TTY == 1 ]]; then MODO=preguntar; else MODO=saltar; fi
fi
case "$MODO" in
    preguntar | saltar | nuevo | sobrescribir) ;;
    *) error "modo de conflictos no válido: «$MODO»" 2 ;;
esac
[[ "$MODO" != preguntar || $TTY == 1 ]] || error "--conflictos preguntar necesita una terminal" 2

DESTINO="$(git -C "$DESTINO" rev-parse --show-toplevel 2>/dev/null)" ||
    error "«$DESTINO» no es un repositorio git. Créalo antes con: git init -b main"
cd "$DESTINO"

if [[ -z "$RAMA" ]]; then
    RAMA="$(git symbolic-ref --quiet --short refs/remotes/origin/HEAD 2>/dev/null || true)"
    RAMA="${RAMA#origin/}"
    # Una rama de asistente nunca es la principal (pasa en clones de una copia local).
    case "$RAMA" in claude/* | deepseek/*) RAMA="" ;; esac
fi
if [[ -z "$RAMA" ]]; then
    if git show-ref --verify --quiet refs/heads/master && ! git show-ref --verify --quiet refs/heads/main; then
        RAMA=master
    else
        RAMA=main
    fi
fi
git check-ref-format "refs/heads/$RAMA" || error "nombre de rama no válido: «$RAMA»" 2
# Sin --nombre, se reutiliza el de una instalación anterior (para que repetir no cambie nada).
if [[ -z "$NOMBRE" && -f CONSTITUTION.md ]]; then
    NOMBRE="$(sed -n '1s/^# Constitución del proyecto «\(.*\)»$/\1/p' CONSTITUTION.md)"
fi
[[ -n "$NOMBRE" ]] || NOMBRE="$(basename "$DESTINO")"
FECHA="$(date '+%Y-%m-%d')"

creados=() iguales=() conservados=() sustituidos=() nuevos=() saltados=()

# Contenido de un fichero de la plantilla con los marcadores sustituidos.
rellenar() {
    local texto
    texto="$(< "$1")"
    texto="${texto//\{\{PROYECTO\}\}/$NOMBRE}"
    texto="${texto//\{\{RAMA_PRINCIPAL\}\}/$RAMA}"
    texto="${texto//\{\{FECHA\}\}/$FECHA}"
    printf '%s\n' "$texto"
}

escribir() {  # escribir <origen-plantilla> <destino> <contenido>
    [[ $SIMULAR == 1 ]] && return 0
    mkdir -p "$(dirname "$2")"
    printf '%s' "$3" > "$2"
    if [[ -x "$1" ]]; then chmod +x "$2"; fi
}

es_del_proyecto() {
    local f
    for f in "${DEL_PROYECTO[@]}"; do [[ "$1" == "$f" ]] && return 0; done
    return 1
}

decidir() {  # decidir <ruta> <contenido-nuevo>  → imprime s | n | c
    local respuesta
    case "$MODO" in
        saltar) echo n; return ;;
        nuevo) echo c; return ;;
        sobrescribir) echo s; return ;;
    esac
    while true; do
        printf '\n«%s» ya existe y es distinto del kit.\n' "$1" > /dev/tty
        printf '  [n] dejar el tuyo  [s] sustituir (guarda copia .antes-flujo)  [c] guardar el del kit como .flujo-nuevo  [d] ver diferencias\n  ¿Qué hago? [n] ' > /dev/tty
        read -r respuesta < /dev/tty || respuesta=n
        case "${respuesta:-n}" in
            n | N) echo n; return ;;
            s | S) echo s; return ;;
            c | C) echo c; return ;;
            d | D) diff -u "$1" <(printf '%s' "$2") > /dev/tty || true ;;
        esac
    done
}

instalar_fichero() {
    local origen="$1" rel="$2" contenido
    contenido="$(rellenar "$origen")"$'\n'
    if [[ ! -e "$rel" ]]; then
        escribir "$origen" "$rel" "$contenido"
        creados+=("$rel")
        return
    fi
    if [[ "$(< "$rel")"$'\n' == "$contenido" ]]; then
        iguales+=("$rel")
        if [[ $SIMULAR == 0 && -x "$origen" && ! -x "$rel" ]]; then chmod +x "$rel"; fi
        return
    fi
    if es_del_proyecto "$rel"; then
        conservados+=("$rel")
        return
    fi
    if [[ "$rel" == CLAUDE.md ]]; then
        instalar_claude_md "$contenido"
        return
    fi
    case "$(decidir "$rel" "$contenido")" in
        s)
            if [[ $SIMULAR == 0 ]]; then cp -p "$rel" "$rel.antes-flujo"; fi
            escribir "$origen" "$rel" "$contenido"
            sustituidos+=("$rel (copia en $rel.antes-flujo)")
            ;;
        c)
            escribir "$origen" "$rel.flujo-nuevo" "$contenido"
            nuevos+=("$rel.flujo-nuevo")
            ;;
        *) saltados+=("$rel") ;;
    esac
}

# Un CLAUDE.md propio se respeta: solo hace falta que importe AGENTS.md.
instalar_claude_md() {
    if grep -qxF '@AGENTS.md' CLAUDE.md; then
        conservados+=("CLAUDE.md (ya importa AGENTS.md)")
        return
    fi
    local r=s
    case "$MODO" in
        saltar) r=n ;;
        nuevo) r=c ;;
        preguntar)
            printf '\nTu CLAUDE.md no importa AGENTS.md. ¿Añado «@AGENTS.md» al principio? [S/n] ' > /dev/tty
            read -r r < /dev/tty || r=n
            r="${r:-s}"
            ;;
    esac
    case "$r" in
        s | S)
            if [[ $SIMULAR == 0 ]]; then
                cp -p CLAUDE.md CLAUDE.md.antes-flujo
                { printf '@AGENTS.md\n\n'; cat CLAUDE.md.antes-flujo; } > CLAUDE.md
            fi
            sustituidos+=("CLAUDE.md (añadido @AGENTS.md; copia en CLAUDE.md.antes-flujo)")
            ;;
        c | C)
            escribir "$PLANTILLA/CLAUDE.md" CLAUDE.md.flujo-nuevo "$1"
            nuevos+=("CLAUDE.md.flujo-nuevo")
            ;;
        *) saltados+=("CLAUDE.md (añade tú «@AGENTS.md» en la primera línea)") ;;
    esac
}

# .gitignore: se añaden solo las líneas que falten.
instalar_gitignore() {
    local linea faltan=()
    while IFS= read -r linea; do
        [[ -z "$linea" || "$linea" == \#* ]] && continue
        if [[ ! -f .gitignore ]] || ! grep -qxF -- "$linea" .gitignore; then faltan+=("$linea"); fi
    done < "$PLANTILLA/gitignore.flujo"
    if [[ ${#faltan[@]} -eq 0 ]]; then
        iguales+=(".gitignore")
        return
    fi
    if [[ $SIMULAR == 0 ]]; then
        {
            if [[ -s .gitignore && -n "$(tail -c1 .gitignore)" ]]; then echo; fi
            if [[ -s .gitignore ]]; then echo; fi
            echo "# Flujo Claude–DeepSeek: traspaso local, secretos (Art. 2), copias del instalador y ficheros del IDE/sistema"
            printf '%s\n' "${faltan[@]}"
        } >> .gitignore
    fi
    creados+=(".gitignore (+${#faltan[@]} líneas: ${faltan[*]})")
}

printf 'Kit flujo Claude–DeepSeek %s → %s\n' "$VERSION" "$DESTINO"
printf 'Proyecto: «%s» · rama principal: %s · conflictos: %s%s\n' "$NOMBRE" "$RAMA" "$MODO" \
    "$([[ $SIMULAR == 1 ]] && echo ' · SIMULACIÓN, no se escribe nada')"

while IFS= read -r -d '' origen; do
    rel="${origen#"$PLANTILLA"/}"
    [[ "$rel" == gitignore.flujo ]] && continue
    instalar_fichero "$origen" "$rel"
done < <(find "$PLANTILLA" -type f -print0 | sort -z)
instalar_gitignore

listar() {  # listar <título> <elementos…>
    local titulo="$1"; shift
    [[ $# -gt 0 ]] || return 0
    printf '\n%s (%d):\n' "$titulo" "$#"
    printf '  - %s\n' "$@"
}
listar "Creados" "${creados[@]}"
listar "Ya estaban iguales" "${iguales[@]}"
listar "Tuyos, no se tocan" "${conservados[@]}"
listar "Sustituidos" "${sustituidos[@]}"
listar "Del kit, para comparar a mano" "${nuevos[@]}"
listar "Distintos y sin tocar" "${saltados[@]}"

if [[ $SIMULAR == 1 ]]; then
    printf '\nSimulación terminada: no se ha escrito nada.\n'
    exit 0
fi

cat <<EOF

Siguientes pasos (no se ha hecho ningún commit):
  1. Rellena el §1 de CONSTITUTION.md y los PASOS de scripts/verificar.sh.
  2. scripts/verificar.sh                     # tiene que acabar en VERIFICACIÓN OK
  3. git add -A && git commit -m "Instala el flujo Claude–DeepSeek"
     (si la rama ya tiene los hooks: FLUJO_PERMITIR_PRINCIPAL=1 git commit …)
  4. scripts/instalar_hooks.sh                # una vez por copia del repositorio
  5. git push, y pega a cada asistente su prompt de $KIT/prompts/
EOF
