# Plantilla para encargar una tarea

> Rellena y pégala a DeepSeek. Cuanto más concreto el «Hecho cuando», menos vueltas de revisión.

```text
Tarea nueva: <título corto>. Rama: deepseek/<tarea>.

Qué quiero: <3–6 líneas>.
Fuera de alcance: <lo que NO hay que tocar>.
Hecho cuando:
- <criterio comprobable 1>
- <criterio comprobable 2>
- scripts/verificar.sh en verde, con pruebas nuevas para lo que cambie.
- [Si cambia una pantalla] Una prueba en navegador real: entrar, hacer la acción, recargar y
  comprobar que se conserva, más un caso de error.
- No queda código, tests ni documentos que este cambio deje sin uso.

Sigue AGENTS.md y termina pidiendo revisión a Claude.
```
