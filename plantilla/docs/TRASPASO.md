# Traspaso entre Claude y DeepSeek

El protocolo está en [`AGENTS.md`](../AGENTS.md). Aquí, qué hace cada pieza y sus límites.

| Pieza | Qué hace | ¿En git? |
|---|---|---|
| `ESTADO_AGENTES.md` | Lo que el asistente anterior deja dicho: hecho, decidido y pendiente | Sí |
| `scripts/traspaso.sh` | `estado`, `bloquear`, `liberar`, `quien`, `revisiones` y `revisar <rama>` | Sí |
| `scripts/limpiar.sh` | Ramas fusionadas, basura versionada y candidatos a borrar | Sí |
| `.traspaso/` | Último resumen, diff de la revisión y salida de la verificación | No |
| `<repo>/.git/traspaso/` | Bloqueos, comunes a todos los worktrees | No |
| `scripts/hooks/` | Verificación al fusionar, nada de commits en la principal, límite de vueltas y trailer | Sí |
| `.claude/`, `.opencode/` | Resumen al abrir sesión y comandos `/sigue`, `/revisa` y `/limpia` | Sí |

## Límites

- **Vueltas:** se cuentan por los títulos «Revisión N» del informe y por los commits
  «Revisión: <rama>», y vale la cifra mayor. Al llegar al máximo sin APTO, `bloquear` y `revisar` se
  niegan, y el hook `commit-msg` rechaza otro informe (si están instalados los hooks).
- **El bloqueo solo protege en la misma máquina.** Entre máquinas lo que evita pisarse es el turno.
- **`traspaso.sh` no se conecta a la red:** haz antes `git fetch`. `limpiar.sh` tampoco, salvo con
  `--remotas`, que ya lo hace por su cuenta.
- Si una sesión se cierra sin liberar, el autor ejecuta `scripts/traspaso.sh liberar <agente>`.
- Si dos ramas cambian `ESTADO_AGENTES.md`, conserva la versión más reciente. Con conflictos el hook
  de verificación no se ejecuta: lanza `scripts/verificar.sh` antes del `git commit`.
