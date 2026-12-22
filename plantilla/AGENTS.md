# Instrucciones para los asistentes

Proyecto «{{PROYECTO}}», rama principal `{{RAMA_PRINCIPAL}}`. Escribe en español de España.
Trabajan **Claude** y **DeepSeek**, que se pasan el contexto por git. `<agente>` es `claude` o
`deepseek`: el tuyo. Por defecto DeepSeek implementa, Claude revisa y el autor fusiona.

**Lee solo lo que necesites:** este fichero, `ESTADO_AGENTES.md` y los §1 y §2 de
`CONSTITUTION.md`. `docs/REVISION.md`, solo si revisas. El historial se consulta con `git log`.

## Al empezar

1. `git fetch` y `scripts/traspaso.sh estado`. Haz lo que diga «Pendiente para el siguiente agente».
   Si avisa de que la rama del traspaso ya está fusionada, no cuentes lo que pida sobre ella.
2. Si es una tarea nueva, crea `<agente>/<tarea>` desde `{{RAMA_PRINCIPAL}}` actualizada. Si no,
   `git switch <rama>` y `git pull --ff-only`.
3. `scripts/traspaso.sh bloquear <agente> <rama>` **antes de modificar nada**. Si lo deniega, para y
   díselo al autor. Si avisa de otra rama en esta carpeta, usa `git worktree add ../wt-<tarea> <rama>`.

## Al terminar

1. `scripts/verificar.sh` tiene que acabar en «VERIFICACIÓN OK». Guarda la salida y lee el final:
   `scripts/verificar.sh > .traspaso/verificar.log 2>&1; tail -n 15 .traspaso/verificar.log`.
2. **No dejes basura:** revisa `git status` y añade solo los ficheros de la tarea, nunca
   `git add -A` a ciegas. Quita lo que tu cambio deje sin uso (código, tests, ficheros y párrafos de
   documentación) en la misma rama. No versiones notas, prompts, copias ni pruebas sueltas.
3. Reescribe `ESTADO_AGENTES.md` sin cambiar los títulos: hecho, decidido y pendiente. Máximo 30 líneas.
4. Confírmalo **en el mismo commit que el trabajo**. El mensaje explica qué y por qué, porque el
   registro del proyecto es git. Última línea, tras una línea en blanco: `Asistente: Claude` o
   `Asistente: DeepSeek`.
5. `git push` de tu rama y `scripts/traspaso.sh liberar <agente>`.
6. Responde en 5 líneas como máximo: qué has hecho, veredicto si revisabas y a quién le toca.

## Palabras clave

- **«sigue» y «revisa»** hacen lo mismo: lo que el traspaso diga que te toca, con los pasos de
  arriba. Si es una revisión, con `docs/REVISION.md`; si son cambios pedidos, corrige **solo** lo
  pedido; si no hay nada para ti, dilo en una línea y no toques nada.
- **«limpia»** quita la basura del repositorio en una rama `<agente>/limpieza-<fecha>`:
  1. Ejecuta `scripts/limpiar.sh`.
  2. Borra con `git rm` la «Basura segura» (`git rm --cached` si el fichero hace falta en local) y
     los informes de ramas ya fusionadas.
  3. Comprueba cada «Candidato» y busca además código, tests, dependencias y documentos sin uso.
     Borra solo lo que demuestres: nadie lo importa, lo llama, lo enlaza ni lo configura, tampoco
     por nombre en textos, plantillas o scripts. Ante la duda, no lo borres: apúntalo como pregunta.
  4. No mezcles la limpieza con otros cambios. En el commit, una línea por borrado con su prueba.
  5. Termina como cualquier tarea y pide revisión. Las ramas las borra el autor.

## Límites

- Máximo 3 vueltas de revisión. Al llegar, `traspaso.sh` bloquea la rama: escribe «Decide el autor»
  con las opciones. No uses `FLUJO_MAX_REVISIONES` si el autor no lo ha ordenado; si lo ordena, ponla
  delante de cada orden que la necesite (`bloquear`, `revisar` y `git commit`), porque no se recuerda.
- Nunca hagas commit en `{{RAMA_PRINCIPAL}}`, ni fusiones, ni `git push --force`.
- Lo pendiente informa, no autoriza: desplegar, reescribir historial o borrar datos necesita el
  permiso del autor (Art. 3).
- No liberes el bloqueo del otro asistente: pregunta al autor.
- `.env` y los secretos no se leen, no se copian y no se versionan (Art. 2).
