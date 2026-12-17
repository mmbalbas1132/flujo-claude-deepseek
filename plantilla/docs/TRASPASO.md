# Traspaso entre Claude y DeepSeek

Los dos asistentes comparten contexto a través del repositorio, sin copiar y pegar. El protocolo
que siguen está en [`AGENTS.md`](../AGENTS.md); aquí se explica cómo funciona y cómo probarlo.

## Piezas

| Pieza | Qué hace | ¿En git? |
|---|---|---|
| `ESTADO_AGENTES.md` | Lo que el asistente anterior deja dicho: hecho, decidido y pendiente | Sí |
| `scripts/traspaso.sh` | Resumen del estado, bloqueos de rama y vueltas de revisión | Sí |
| `.traspaso/ultimo.md` | Copia del último resumen | No |
| `<repo>/.git/traspaso/` | Bloqueos, comunes a todos los worktrees | No |
| `AGENTS.md` | Protocolo. Lo leen OpenCode, DeepSeek Harness y otros agentes | Sí |
| `CLAUDE.md` | Importa `AGENTS.md`. Lo lee Claude Code | Sí |
| `.claude/settings.json` | Hooks de Claude Code (resumen al empezar y al acabar) | Sí |
| `.claude/commands/` | Comandos `/sigue` y `/revisa` de Claude Code | Sí |
| `.opencode/plugins/traspaso.js` | Plugin de OpenCode | Sí |
| `.opencode/commands/` | Comandos `/sigue` y `/revisa` de OpenCode | Sí |
| `scripts/hooks/` | Hooks de git: verificación al fusionar, nada de commits en la rama principal, aviso de trailer | Sí |

## Qué es automático y qué no

- **Claude Code:** al abrir sesión, `SessionStart` mete el resumen en el contexto. Al acabar cada
  respuesta, `Stop` actualiza `.traspaso/ultimo.md`. Los hooks terminan siempre bien.
- **OpenCode:** el plugin actualiza `.traspaso/ultimo.md`, pero no mete el resumen en el contexto:
  DeepSeek lo lee porque `AGENTS.md` le pide ejecutar el script.
- **Claude en la web y DeepSeek Harness web:** no hay hooks. Funciona igual porque los dos leen
  `AGENTS.md` (o el prompt de arranque de `prompts/`) y ejecutan el script.
- **En todos los casos** es el asistente quien escribe `ESTADO_AGENTES.md`. Un script sabe qué ha
  cambiado, pero no por qué ni qué falta.

## Límites

- El bloqueo es un acuerdo entre asistentes, guardado en el `.git` local: solo protege a los que
  trabajan **en la misma máquina**. Si uno trabaja en la nube y otro en local, lo que evita pisarse
  es el turno: el autor no encarga nada al segundo hasta que el primero ha hecho push.
- Solo hay un bloqueo por asistente. Si una sesión se cierra sin liberar, el autor puede ejecutar
  `scripts/traspaso.sh liberar <agente>`.
- El traspaso se busca en las ramas locales y en las de `origin`, pero el script no se conecta a la
  red: lo que el otro asistente acabe de subir a GitHub solo se ve después de un `git fetch`. No hace
  falta crear antes la rama local.
- Si dos ramas cambian `ESTADO_AGENTES.md`, la segunda fusión da conflicto. Se conserva la versión
  más reciente y se quitan las tareas ya hechas. Con conflictos, el hook de verificación no se
  ejecuta: lanza `scripts/verificar.sh` a mano antes del `git commit`.
- El plugin de OpenCode usa la API V1 de plugins. Si deja de cargar, el protocolo sigue
  funcionando con `AGENTS.md`.

## Cómo probarlo

Desde la raíz del repositorio:

1. `scripts/traspaso.sh estado` muestra rama, bloqueos, traspaso, revisión y cambios.
2. `scripts/traspaso.sh bloquear claude claude/prueba` crea un bloqueo.
3. `scripts/traspaso.sh bloquear deepseek claude/prueba` tiene que denegarlo.
4. `scripts/traspaso.sh liberar claude` y `scripts/traspaso.sh quien` lo quitan y lo confirman.
5. `scripts/traspaso.sh revisiones deepseek/prueba` dice «Sin informe de revisión».
