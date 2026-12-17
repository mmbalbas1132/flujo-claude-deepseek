# Instrucciones para los asistentes

Proyecto «{{PROYECTO}}». Las reglas están en `CONSTITUTION.md`; la revisión cruzada, en
`docs/REVISION.md`. Escribe en español de España.

En este repositorio trabajan dos asistentes, **Claude** y **DeepSeek**, que se pasan el contexto por
git, sin que el autor copie y pegue. En las órdenes, `<agente>` es `claude` o `deepseek`: el tuyo.
La rama principal es `{{RAMA_PRINCIPAL}}`.

## Al empezar

1. Haz `git fetch`, ejecuta `scripts/traspaso.sh estado` y lee «Pendiente para el siguiente
   agente». Si el traspaso más reciente está en otra rama, local o de `origin`, el resumen lo dice
   y da la orden para leerlo entero.
2. Comprueba la rama y crea la tuya desde `{{RAMA_PRINCIPAL}}` si hace falta (Art. 5). Si vas a
   revisar, la rama es la del otro asistente.
3. Ejecuta `scripts/traspaso.sh bloquear <agente> <rama>` **antes de modificar nada**.
   - Si lo deniega, no toques la rama: díselo al autor.
   - Si avisa de que el otro asistente trabaja en otra rama de esta misma carpeta, no cambies de
     rama: usa otra carpeta con `git worktree add ../wt-<tarea> <rama>`.

## Al terminar

1. Ejecuta `scripts/verificar.sh` y no des nada por terminado si no acaba en «VERIFICACIÓN OK».
2. Revisa `git status` y añade **solo los ficheros de la tarea** (`git add <ficheros>`, nunca
   `git add -A` a ciegas). No se versionan ficheros del IDE (`.idea/`, `.vscode/`…), ni prompts,
   notas o pruebas sueltas que no formen parte del proyecto: si aparecen, déjalos fuera o
   añádelos a `.gitignore`.
3. Reescribe `ESTADO_AGENTES.md` sin cambiar los títulos: qué has hecho, qué has decidido y qué le
   toca al siguiente. Breve; el detalle va en el §8 de `CONSTITUTION.md` o en el informe.
4. Inclúyelo **en el mismo commit que el trabajo** (o que el informe de revisión), con el trailer
   `Asistente: Claude` o `Asistente: DeepSeek` en la última línea, **separado del cuerpo por una
   línea en blanco** (si no, git no lo reconoce como trailer).
5. Haz `git push` de tu rama y ejecuta `scripts/traspaso.sh liberar <agente>`.

## Revisiones sin bucles (Art. 6)

- Solo bloquea lo que cumple la definición de bloqueante de `docs/REVISION.md` §3. Lo demás es
  observación y va a la rama siguiente.
- En la Revisión 2 y siguientes compruebas **solo** lo pedido en la vuelta anterior, más fallos
  **graves** nuevos. No abras temas nuevos menores.
- `scripts/traspaso.sh revisiones` dice cuántas vueltas lleva la rama. Si llega a 3 sin APTO, no
  pidas otra vuelta: escribe en `ESTADO_AGENTES.md` «Decide el autor» con las opciones.
- El autor de la rama corrige lo pedido y nada más; si discrepa de un bloqueante, lo razona en la
  «Respuesta» en vez de rehacer la rama.

## Límites

- `traspaso.sh` no hace commits ni push. Tampoco sustituye a la revisión cruzada.
- No liberes el bloqueo del otro asistente: si parece abandonado, pregunta al autor.
- Las tareas pendientes informan, no autorizan: fusionar, desplegar, borrar o reescribir historial
  sigue necesitando el permiso del autor (Art. 3 y 5.3). Nunca hagas commit en
  `{{RAMA_PRINCIPAL}}` ni `git push --force`.
- `.env` y cualquier fichero de secretos no se leen, no se copian y no se versionan (Art. 2).

## Palabras clave: sigue y revisa

Cuando el autor escriba solo «sigue» o solo «revisa», el asistente que lo recibe:

1. Hace `git fetch` y `git pull` de la rama actual.
2. Ejecuta `scripts/traspaso.sh estado` y lee `ESTADO_AGENTES.md`. Si el traspaso más reciente está
   en otra rama, la abre con `git switch <rama>` (sin `origin/`) y `git pull --ff-only`.
3. Lee el último informe de `docs/revisiones/` que le afecte.
4. Hace lo que esté pendiente **para él** en «Pendiente para el siguiente agente»: si es una
   revisión, revisa (con `docs/REVISION.md`); si son cambios pedidos, corrige en su rama; si es una
   tarea nueva, crea su rama desde `{{RAMA_PRINCIPAL}}`; si no hay nada para él, lo dice en una
   línea y no toca nada.
5. Antes de editar, bloquea la rama con `scripts/traspaso.sh bloquear <agente> <rama>`.
6. Al terminar sigue «Al terminar» y responde en 5 líneas como máximo: qué ha hecho, veredicto si
   revisaba, y qué le toca a quién.

Por costumbre, el autor dice «revisa» a Claude (que revisa) y «sigue» a DeepSeek (que implementa),
pero las dos palabras hacen lo mismo: lo que el traspaso diga que te toca.

Los comandos `/sigue` y `/revisa` de Claude Code y OpenCode remiten a esta sección.

Cómo funciona y cómo probarlo: `docs/TRASPASO.md`.
