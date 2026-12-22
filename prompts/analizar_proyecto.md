# Analizar un proyecto que ya existe

> Para mejorarlo o refactorizarlo. DeepSeek lee el código, que es lo caro; Claude solo contrasta el
> resultado. No cambia código. Instala antes el flujo y ten `verificar.sh` en marcha.

## 1. A DeepSeek

```text
Tarea nueva: analizar el proyecto. Rama: deepseek/analisis. No cambies código.

Objetivo del autor: <qué quiero mejorar o qué me preocupa>.

1. Mide: ficheros más grandes, los que más cambian (git log --since="6 months ago" --name-only), qué
   cubren las pruebas y cuánto tarda scripts/verificar.sh. Ejecuta también scripts/limpiar.sh.
2. Lee el código, empezando por lo grande que cambia a menudo, y arranca la aplicación para usar los
   recorridos principales.
3. Escribe docs/ANALISIS.md, máximo 150 líneas:
   - Mapa: módulos y qué hace cada uno, en 15 líneas.
   - Problemas: tabla con gravedad, fichero:línea, qué pasa y prueba de que pasa. Solo los que puedas
     demostrar; máximo 20.
   - Basura: lo que sobra, con la prueba de que nadie lo usa.
   - Tareas: máximo 10, en orden, cada una de una rama y con su «Hecho cuando». Antes de refactorizar
     algo sin pruebas, la tarea anterior es cubrir su comportamiento actual.
Termina pidiendo revisión a Claude.
```

## 2. A Claude, en una sesión nueva

```text
Revisa la rama deepseek/analisis. Lee solo docs/ANALISIS.md y comprueba en el código los 5 problemas
más graves; no analices el proyecto de nuevo. Es ✘ un problema que no se sostiene o una tarea sin
«Hecho cuando» comprobable. Dime qué tres tareas harías primero y por qué.
```

Después encarga las tareas de una en una con `encargo_tarea.md`. Cuando estén hechas o descartadas,
`docs/ANALISIS.md` se borra.
