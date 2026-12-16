# Plantilla para encargar una tarea

> Rellena y pégala al asistente que implementa (normalmente DeepSeek). Cuanto más concreto el
> «Hecho cuando», menos vueltas de revisión.

```text
Tarea nueva: <título corto>.
Rama: deepseek/<tarea> desde la rama principal actualizada.

Qué quiero: <descripción en 3–6 líneas>.
Fuera de alcance: <lo que NO hay que tocar>.
Hecho cuando:
- <criterio comprobable 1>
- <criterio comprobable 2>
- scripts/verificar.sh en verde, con pruebas nuevas para lo que cambie.

Sigue AGENTS.md: bloquear al empezar; al terminar, §8, ESTADO_AGENTES.md pidiendo revisión a
Claude, push y liberar. Respóndeme en 5 líneas.
```
