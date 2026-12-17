---
name: montar-flujo-dos-asistentes
description: Instala en un repositorio el flujo de trabajo Claude–DeepSeek (ramas por asistente, revisión cruzada con máximo 3 vueltas, traspaso por git, «sigue»/«revisa»). Úsala cuando digan «monta el flujo Claude–DeepSeek».
---

# Montar el flujo Claude–DeepSeek

El flujo: DeepSeek implementa en `deepseek/<tarea>`, Claude revisa, el autor fusiona. Los asistentes
se pasan el contexto con `ESTADO_AGENTES.md` y `scripts/traspaso.sh`; las revisiones tienen como
máximo 3 vueltas (Art. 6 de la constitución del kit). Todo lo hace el kit `flujo-claude-deepseek`.
Escribe en español de España.

## 1. Conseguir el kit

Busca, en este orden, y usa el primero que exista:
1. Un repositorio plantilla `flujo-claude-deepseek` del usuario en GitHub (`gh api search/repositories`
   con `user:<login>`). Si está, clónalo en una carpeta temporal.
2. En los archivos del proyecto: `/mnt/project-files/flujo/flujo-claude-deepseek/` o el zip
   `flujo-claude-deepseek-*.zip` (descomprímelo en una carpeta temporal nueva).
3. Si no aparece, pide al usuario que suba el zip del kit y para.

Comprueba el kit con `pruebas/probar_kit.sh` (debe acabar en «KIT OK») antes de usarlo.

## 2. Instalar en el repositorio

1. Confirma con el usuario el repositorio de destino si hay más de uno.
2. Crea la rama `claude/instalar-flujo` desde la rama principal actualizada. Nunca trabajes en la
   principal.
3. Ejecuta `<kit>/instalar.sh --nombre "<nombre del proyecto>" --conflictos nuevo <repo>`.
   Sin terminal, «nuevo» deja los ficheros del usuario y guarda los del kit como `*.flujo-nuevo`.
4. Para cada `*.flujo-nuevo`: compara con el original y fusiona a mano lo del flujo **sin perder lo
   del usuario** (en `AGENTS.md`, añade las secciones del kit después de las suyas). Borra los
   `*.flujo-nuevo` al terminar. Si una mezcla no es obvia, pregunta.
5. Rellena lo que puedas deducir del repositorio, marcándolo como propuesta:
   - §1 de `CONSTITUTION.md` (a partir del README), §3 y §6.
   - `PASOS` de `scripts/verificar.sh` con las pruebas y el linter que use el proyecto.
   - Artículos propios (8+) y el apartado G de `docs/REVISION.md` solo si el repositorio ya tiene
     reglas escritas (CONTRIBUTING, guía de estilo).
6. Ejecuta `scripts/verificar.sh` hasta que acabe en «VERIFICACIÓN OK». Si las pruebas del proyecto
   ya fallaban antes, no las toques: díselo al usuario y deja el paso comentado.
7. Rellena `ESTADO_AGENTES.md`: hecho, decisiones y «Pendiente para el siguiente agente» (autor:
   revisar §1 y fusionar; DeepSeek: nada hasta la fusión).
8. Commit con el trailer separado por una línea en blanco:
   `Instala el flujo Claude–DeepSeek` + línea en blanco + `Asistente: Claude`. Push y PR a la rama
   principal. No fusiones: lo hace el usuario.

## 3. Entregar

Responde en pocas líneas:
- Enlace al PR y qué has deducido (para que lo revise).
- Después de fusionar: `scripts/instalar_hooks.sh` en su copia local (los hooks no viajan con git).
- El texto de `prompts/instrucciones_proyecto_claude.md` para las instrucciones del proyecto de
  Claude y el de `prompts/arranque_deepseek.md` para DeepSeek, con el repositorio ya sustituido.
- Desde entonces: «sigue» a DeepSeek, «revisa» a Claude, y la guía del kit (`README.md`).

## Reglas

- No sobrescribas ningún fichero del usuario sin preguntar; no toques `.env`.
- No hagas commits en la rama principal, ni fusiones, ni `push --force`.
- Si el repositorio ya tiene el flujo (existe `scripts/traspaso.sh`), ejecuta el instalador con
  `--simular` y ofrece solo actualizar lo que cambie. La versión instalada está en la cabecera de
  `scripts/traspaso.sh`.

## Versiones del kit

- **1.0.2:** `scripts/traspaso.sh estado` busca el traspaso también en las ramas de `origin`, no solo
  en las locales. Hace falta cuando cada asistente trabaja en su propio clon (por ejemplo, los dos
  desde la web): antes, «revisa» podía contestar que no había nada pendiente con la rama ya subida.
  El script no se conecta a la red, así que `git fetch` va siempre antes. Para actualizar desde la
  1.0.1, cambia `scripts/traspaso.sh`, `AGENTS.md` y `docs/TRASPASO.md`.
- **1.0.1:** ficheros del IDE y del sistema fuera de git.
