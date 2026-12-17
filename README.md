# Kit «flujo Claude–DeepSeek» 1.0.2

Lleva a cualquier proyecto la forma de trabajar del curso de agentes de IA: **DeepSeek implementa,
Claude revisa, tú fusionas**, y los dos asistentes se pasan el contexto por git, sin que copies y
pegues nada. Las revisiones tienen final: como máximo tres vueltas y después decides tú.

## Qué hay dentro

| Ruta | Para qué |
|---|---|
| `instalar.sh` | Copia el flujo a un repositorio. Idempotente; no sobrescribe sin preguntar |
| `plantilla/` | Lo que se instala (ver la tabla siguiente) |
| `prompts/` | Textos para pegar: instrucciones del proyecto de Claude, primer mensaje a DeepSeek y plantilla de encargo |
| `skill/SKILL.md` | Skill de Claude para que «monta el flujo Claude–DeepSeek» lo haga todo |
| `pruebas/probar_kit.sh` | Prueba el kit de punta a punta en repositorios temporales |

Lo que acaba en tu repositorio:

| Fichero | Qué es | ¿Lo editas? |
|---|---|---|
| `CONSTITUTION.md` | Reglas (Art. 1–7 del flujo + los tuyos desde el 8) y registro de cambios (§8) | Sí: §1 y tus artículos |
| `AGENTS.md`, `CLAUDE.md` | Protocolo que leen los asistentes, con «sigue» y «revisa» | No hace falta |
| `ESTADO_AGENTES.md` | El traspaso: lo reescribe cada asistente al terminar | Lo escriben ellos |
| `docs/REVISION.md` | Lista de comprobación, qué bloquea y plantilla del informe | Sí: apartado G |
| `docs/revisiones/` | Un informe por rama revisada | Lo escriben ellos |
| `docs/TRASPASO.md` | Cómo funciona el traspaso | No |
| `scripts/verificar.sh` | Todas las comprobaciones; tiene que acabar en «VERIFICACIÓN OK» | Sí: `PASOS` |
| `scripts/traspaso.sh` | Estado, bloqueos de rama y contador de vueltas de revisión | No |
| `scripts/hooks/` | Verificación antes de fusionar, nada de commits sueltos en `main`, aviso de trailer | No |
| `.claude/`, `.opencode/` | Hooks y comandos `/sigue` y `/revisa` para Claude Code y OpenCode | No |

## 1. Arrancar un proyecto (una vez, 10 minutos)

En la terminal de WSL:

```bash
# Una sola vez: descomprime el kit donde quieras tenerlo
unzip /mnt/c/Users/<tu-usuario>/Downloads/flujo-claude-deepseek-1.0.2.zip -d ~/kits

# En el proyecto (nuevo o existente)
cd ~/proyectos/mi-proyecto
git init -b main                     # solo si aún no es un repositorio
~/kits/flujo-claude-deepseek/instalar.sh --nombre "Mi proyecto" .
```

Después:

1. **Rellena el §1 de `CONSTITUTION.md`**: qué es el proyecto y qué no se hace. Si tienes reglas
   propias (estilo, dependencias, idioma de la interfaz…), añádelas como Art. 8 y siguientes, y su
   comprobación en el apartado G de `docs/REVISION.md`.
2. **Pon tus pruebas en `PASOS`** al principio de `scripts/verificar.sh` (si lo dejas vacío,
   detecta pytest, `npm test`, cargo, go, maven y gradle). Ejecútalo: tiene que acabar en
   «VERIFICACIÓN OK».
3. **Primer commit** (en `main`, porque lo haces tú):
   `git add -A && git commit -m "Instala el flujo Claude–DeepSeek"`
4. **Hooks:** `scripts/instalar_hooks.sh` (una vez en cada copia del repositorio).
5. **Súbelo a GitHub** como repositorio privado y haz `git push -u origin main`.
6. **Claude:** añade el repositorio al proyecto de Claude y pega en sus instrucciones el texto de
   `prompts/instrucciones_proyecto_claude.md`.
7. **DeepSeek:** en Harness web (u OpenCode), pega la primera vez `prompts/arranque_deepseek.md`.

Si el repositorio ya tenía `AGENTS.md`, `CLAUDE.md` u otro fichero del flujo, el instalador te
pregunta qué hacer con cada uno (dejar el tuyo, sustituirlo guardando copia `.antes-flujo`, o
guardar el del kit como `.flujo-nuevo` para comparar). Un `CLAUDE.md` propio se conserva: solo se
le añade `@AGENTS.md` en la primera línea. La constitución, el estado y `verificar.sh` nunca se
pisan. `--simular` enseña lo que haría sin escribir nada.

## 2. El día a día

```
 Tú: encargo (prompts/encargo_tarea.md) ──► DeepSeek implementa en deepseek/<tarea>, push
                                                   │
 Tú a Claude: «revisa» ◄───────────────────────────┘
      │
      ├─ APTO ──────► tú fusionas (apartado 3) ─► siguiente encargo
      │
      └─ CAMBIOS ───► tú a DeepSeek: «sigue» ─► corrige solo lo pedido, push ─► «revisa» …
                       (como máximo 3 vueltas; después decides tú)
```

- **Solo dos palabras.** Escribe «revisa» a Claude y «sigue» a DeepSeek. Cada uno hace `git fetch`,
  lee `ESTADO_AGENTES.md` y el último informe, y hace lo que le toque. Si no le toca nada, lo dice
  en una línea. Para saber a quién le toca, mira «Pendiente para el siguiente agente» en
  `ESTADO_AGENTES.md` o ejecuta `scripts/traspaso.sh estado`.
- **Encargos:** usa `prompts/encargo_tarea.md`. Lo que más ahorra vueltas es un «Hecho cuando»
  concreto y un «Fuera de alcance».
- **Para invertir los papeles** (que Claude implemente), dilo en el encargo: «esta la haces tú en
  `claude/<tarea>` y la revisa DeepSeek».
- **Un asistente cada vez.** No le encargues nada al segundo hasta que el primero haya hecho push y
  contestado. El bloqueo de `traspaso.sh` solo protege si los dos trabajan en la misma máquina.

### Por qué las revisiones no son infinitas (Art. 6)

1. **Solo bloquea lo grave:** verificación en rojo, tarea sin hacer, algo roto, seguridad o pérdida
   de datos, o un principio incumplido. El resto son observaciones y no impiden el APTO.
2. **Las observaciones no reabren la rama:** pasan a «Pendiente» para la siguiente o las descartas.
3. **Cada vuelta, solo lo pedido:** en la Revisión 2 y 3 el revisor comprueba lo que pidió y los
   fallos graves nuevos, nada más; el autor corrige lo pedido y nada más.
4. **Máximo tres vueltas.** `scripts/traspaso.sh revisiones` las cuenta y avisa al llegar al
   límite. Entonces el revisor escribe «Decide el autor» con las opciones: fusionar con lo pendiente
   anotado, encargar una corrección concreta o descartar la rama. Puedes cambiar el límite con
   `FLUJO_MAX_REVISIONES=4` o diciéndolo en el encargo.
5. **Si discrepan**, cada uno deja un párrafo en el informe y decides tú.

## 3. Cómo fusionar

Cuando el informe dice **APTO**, Claude te da los comandos. Son siempre estos, desde WSL:

```bash
git fetch origin
git switch main && git status --short   # tiene que salir vacío; si no, ver abajo
git pull --ff-only
git merge --no-ff origin/deepseek/<tarea> -m "Fusiona deepseek/<tarea>: <resumen>"
git push origin main
```

- **`main` limpio antes de fusionar.** Si `git status` muestra ficheros sin confirmar (típico:
  `.idea/` de PyCharm o un prompt de prueba), la fusión choca con ellos. Si no los necesitas,
  muévelos fuera; si son del IDE, ya están en `.gitignore` desde la versión 1.0.1 del kit.
- El hook ejecuta `scripts/verificar.sh` antes de confirmar la fusión: si falla, no se fusiona.
- **Si hay conflictos**, el hook no se ejecuta al resolverlos. En `ESTADO_AGENTES.md` quédate con
  la versión más reciente; en el §8 de la constitución, conserva las dos entradas. Después:
  `scripts/verificar.sh && git commit`.
- Se fusiona `origin/<rama>` porque tu copia local de la rama puede ir por detrás.
- Para un commit tuyo directo en `main` (por ejemplo, un ajuste de la constitución):
  `FLUJO_PERMITIR_PRINCIPAL=1 git commit …`.

## 4. Con la skill de Claude

Si guardas la skill de `skill/SKILL.md`, en cualquier proyecto de Claude con el repositorio
conectado basta con decir **«monta el flujo Claude–DeepSeek»**: Claude busca el kit, lo instala en
una rama `claude/instalar-flujo`, rellena lo que pueda deducir del repositorio, ejecuta la
verificación, abre un PR para que lo fusiones y te da los dos prompts.

## 5. Mantenimiento

- **Historial del kit:**
  - **1.0.2:** `traspaso.sh estado` también busca el traspaso en las ramas de `origin`. Antes, si cada
    asistente trabajaba en su propio clon, «revisa» podía no ver una rama recién subida y contestar
    que no había nada pendiente. Además, `prompts/arranque_deepseek.md` cierra su bloque de código.
  - **1.0.1:** añade al `.gitignore` los ficheros del IDE y del sistema (`.idea/`, `.vscode/`,
    `Zone.Identifier`…) y pide a los asistentes no versionar prompts ni notas sueltas.

- **Actualizar el kit en un proyecto:** vuelve a ejecutar `instalar.sh` en una terminal. Lo que ya
  está igual no se toca; para cada fichero que cambie te pregunta. De la 1.0.1 a la 1.0.2 cambian
  `scripts/traspaso.sh`, `AGENTS.md` y `docs/TRASPASO.md`.
- **Comprobar el kit:** `pruebas/probar_kit.sh` debe acabar en «KIT OK».
- **Un bloqueo abandonado** (una sesión que se cerró sin liberar): `scripts/traspaso.sh quien` y,
  si estás seguro, `scripts/traspaso.sh liberar <agente>`. Los asistentes no liberan el del otro.
- **Windows:** trabaja desde WSL o Git Bash; los hooks y los scripts necesitan bash.
