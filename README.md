# Kit «flujo Claude–DeepSeek» 1.1.2

Lleva a cualquier proyecto una forma de trabajar fija: **DeepSeek implementa, Claude revisa, tú
fusionas**. Los dos asistentes se pasan el contexto por git, sin que copies y pegues nada. Las
revisiones tienen final, y el repositorio no acumula basura.

Tres palabras bastan en el día a día: **«sigue»** a DeepSeek, **«revisa»** a Claude y, de vez en
cuando, **«limpia»** a DeepSeek.

## Qué hay dentro

| Ruta | Para qué |
|---|---|
| `instalar.sh` | Copia el flujo a un repositorio. Idempotente; no sobrescribe sin preguntar |
| `plantilla/` | Lo que se instala (tabla siguiente) |
| `prompts/` | Textos para pegar: arranque, encargo de una tarea y análisis de un proyecto existente |
| `skill/SKILL.md` | Skill de Claude para que «monta el flujo Claude–DeepSeek» lo haga todo |
| `pruebas/probar_kit.sh` | Prueba el kit de punta a punta en repositorios temporales |

| En tu repositorio | Qué es | ¿Lo editas? |
|---|---|---|
| `CONSTITUTION.md` | Qué es el proyecto y las reglas (Art. 1–7 del flujo; los tuyos, desde el 8) | Sí: §1 y tus artículos |
| `AGENTS.md`, `CLAUDE.md` | Protocolo de los asistentes y palabras clave | No hace falta |
| `ESTADO_AGENTES.md` | El traspaso: lo reescribe cada asistente al terminar | Lo escriben ellos |
| `docs/REVISION.md` | Cómo se revisa, qué bloquea y plantilla del informe | Sí: punto G |
| `scripts/verificar.sh` | Todas las comprobaciones; acaba en «VERIFICACIÓN OK» | Sí: `PASOS` |
| `scripts/traspaso.sh` | Estado, bloqueos, vueltas y preparación de la revisión | No |
| `scripts/limpiar.sh` | Qué sobra: ramas fusionadas, basura y candidatos a borrar | No |
| `scripts/hooks/`, `.claude/`, `.opencode/` | Hooks de git y comandos `/sigue`, `/revisa` y `/limpia` | No |

## 1. Arrancar un proyecto (una vez)

```bash
cd ~/proyectos/mi-proyecto
git init -b main                     # solo si aún no es un repositorio
~/proyectos/flujo-claude-deepseek/instalar.sh --nombre "Mi proyecto" .
```

1. Rellena el §1 de `CONSTITUTION.md` y añade tus reglas como Art. 8 y siguientes.
2. Pon tus pruebas en `PASOS`, al principio de `scripts/verificar.sh`, y ejecútalo.
3. `git add -A && git commit -m "Instala el flujo Claude–DeepSeek"`
4. `scripts/instalar_hooks.sh` (una vez en cada copia del repositorio) y `git push`.
5. Pega a DeepSeek `prompts/arranque_deepseek.md`. Claude Code lee `CLAUDE.md` solo; si usas Claude en
   la web, pega `prompts/instrucciones_proyecto_claude.md` en las instrucciones del proyecto.

Si ya había ficheros con esos nombres, el instalador pregunta qué hacer con cada uno. La
constitución, el estado y `verificar.sh` nunca se pisan. `--simular` enseña lo que haría.

**Proyecto que ya existe:** después de instalar, usa `prompts/analizar_proyecto.md`. DeepSeek lee el
código y propone tareas ordenadas; Claude solo contrasta las conclusiones.

## 2. El día a día

```
 encargo ──► DeepSeek implementa y sube ──► «revisa» a Claude ─┬─ APTO ────► fusionas tú
                      ▲                                        │
                      └────────── «sigue» a DeepSeek ◄─────────┴─ CAMBIOS (máximo 3 vueltas)
```

- **Encargos:** con `prompts/encargo_tarea.md`. Lo que más vueltas ahorra es un «Hecho cuando»
  concreto. Si cambia una pantalla, exige una prueba en navegador.
- **Un asistente cada vez:** espera a que el primero haya subido su trabajo.
- **Para invertir los papeles,** dilo en el encargo: «esta la haces tú y la revisa DeepSeek».

### Gastar menos tokens de Claude

1. **Sesión nueva para cada «revisa»** (`/clear` en Claude Code). Es lo que más ahorra: en una sesión
   larga, cada paso relee toda la conversación.
2. Claude no explora: `traspaso.sh revisar` le prepara el resumen y el diff. En las vueltas 2 y 3,
   solo lo que ha cambiado.
3. Los asistentes ya no leen un registro que crece: el historial es `git log`.
4. Las pruebas en navegador que escribe DeepSeek encuentran fallos antes de que Claude los pague.

### Por qué no hay bucles

- Solo bloquea lo grave (Art. 6). El resto son observaciones y no reabren la rama.
- Al llegar a 3 vueltas sin APTO, `traspaso.sh` deniega el bloqueo de la rama y el hook rechaza otro
  informe. Decides tú. Para permitir una más: «haz una vuelta más, con `FLUJO_MAX_REVISIONES=4`».

## 3. Cómo fusionar

```bash
git fetch origin
git switch main && git status --short   # tiene que salir vacío
git pull --ff-only
scripts/traspaso.sh revisiones deepseek/<tarea>   # APTO y sin commits posteriores
git merge --no-ff origin/deepseek/<tarea> -m "Fusiona deepseek/<tarea>: <resumen>"
git push origin main
```

El hook ejecuta `scripts/verificar.sh` antes de confirmar. Si hay conflictos no se ejecuta: resuélvelos
y lanza `scripts/verificar.sh && git commit`. Para un commit tuyo directo en `main`:
`FLUJO_PERMITIR_PRINCIPAL=1 git commit …`.

## 4. Mantener el repositorio limpio

1. **Que no entre:** `verificar.sh` falla si hay cachés, copias, ficheros del IDE o ignorados
   versionados. Cada tarea quita lo que deja sin uso, y la revisión lo comprueba.
2. **Que se note:** `traspaso.sh estado` avisa si hay basura o se acumulan 10 ramas o informes.
3. **Que salga:**
   - **Ficheros:** escribe **«limpia»** a DeepSeek. Los quita en una rama, con la prueba de que nadie
     los usa; Claude comprueba los de más riesgo y tú fusionas. Todo sigue en el historial.
   - **Ramas:** `scripts/limpiar.sh` enseña la lista y `scripts/limpiar.sh --borrar --remotas` borra
     las ya fusionadas, también en GitHub, después de preguntarte. Un asistente no puede confirmarlo.

## 5. Actualizar desde la 1.0

Vuelve a ejecutar `instalar.sh` y acepta los ficheros nuevos. Si habías tocado el punto G de
`docs/REVISION.md`, cópialo a la versión nueva. Tu constitución y tu `verificar.sh` no se tocan, así
que falta un paso. Encárgaselo a DeepSeek:

```text
Tarea nueva: pasar al flujo 1.1. Rama: deepseek/flujo-1.1.
Compara CONSTITUTION.md y scripts/verificar.sh con las versiones de
~/proyectos/flujo-claude-deepseek/plantilla/. En la constitución: quita el registro de cambios, que
queda en git, y los apartados de estado y estructura; adapta los artículos del flujo; conserva
sin cambios el propósito y los artículos propios del proyecto. Si el registro contiene decisiones
que siguen vigentes, pásalas a docs/DECISIONES.md, una línea cada una. En verificar.sh, añade la
comprobación de basura y conserva los pasos del proyecto. Actualiza las referencias a artículos.
```

Es un cambio de principios: revísalo tú antes de fusionar. Después, «limpia».

## 6. Mantenimiento

- `pruebas/probar_kit.sh` debe acabar en «KIT OK».
- **Bloqueo abandonado:** `scripts/traspaso.sh quien` y `scripts/traspaso.sh liberar <agente>`.
- **Windows:** trabaja desde WSL o Git Bash.

**Historial**
- **1.1.2:** `traspaso.sh revisar` lista los informes borrados y avisa si el diff queda vacío.
- **1.1.1:** `traspaso.sh estado` avisa si la rama del traspaso ya está fusionada.
- **1.1.0:** contador de vueltas fiable y límite que bloquea; `traspaso.sh revisar`; documentos más
  cortos y sin registro de cambios; `limpiar.sh` y la palabra «limpia»; análisis de proyectos
  existentes; pruebas en navegador cuando cambia una pantalla.
- **1.0.2:** `traspaso.sh estado` busca el traspaso también en las ramas de `origin`.
- **1.0.1:** ficheros del IDE y del sistema fuera de git.

## Licencia

[MIT](LICENSE): puedes usarlo, modificarlo y compartirlo si conservas el aviso de autoría.
