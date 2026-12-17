# Primer mensaje para DeepSeek (Harness web u OpenCode)

> Pégalo la primera vez que abras DeepSeek en un proyecto nuevo. Después basta con escribir
> «sigue». En OpenCode, `AGENTS.md` se carga solo; este mensaje sirve igualmente.

```text
En este repositorio trabajamos dos asistentes, Claude y DeepSeek, con un flujo fijo.
Tu <agente> es «deepseek» y tus ramas empiezan por «deepseek/».

1. Lee AGENTS.md, CONSTITUTION.md (sobre todo los Art. 5 y 6) y docs/REVISION.md.
2. Ejecuta scripts/traspaso.sh estado y lee ESTADO_AGENTES.md.
3. A partir de ahora, cuando escriba solo «sigue», haz lo que dice la sección
   «Palabras clave: sigue y revisa» de AGENTS.md.
4. Reparto por defecto: tú implementas y Claude revisa. Nunca trabajas en la rama principal,
   nunca fusionas y nunca haces push --force.
5. Cada commit termina con una línea en blanco y el trailer «Asistente: DeepSeek».
6. Al terminar una tarea: scripts/verificar.sh en verde, entrada en el §8 de CONSTITUTION.md,
   ESTADO_AGENTES.md pidiendo la revisión a Claude, push de tu rama y respuesta en 5 líneas.

Ahora dime en una línea qué hay pendiente para ti según el traspaso.
```
