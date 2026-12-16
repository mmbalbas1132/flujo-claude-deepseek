# Revisión de ramas

> Aplica los **Art. 5 y 6** de `CONSTITUTION.md`: Claude revisa las ramas `deepseek/…` y DeepSeek
> las `claude/…`. El autor fusiona en `{{RAMA_PRINCIPAL}}` solo las ramas con veredicto **APTO**.

## 1. Flujo

1. **El autor de la rama termina.** La deja con `scripts/verificar.sh` en verde, su entrada en el
   §8 y `ESTADO_AGENTES.md` pidiendo la revisión; hace push y deja de tocarla. A partir de aquí la
   rama es del revisor.
2. **El revisor revisa** con la lista del §2 y escribe su informe en
   `docs/revisiones/<rama-con-guiones>.md` (por ejemplo, `deepseek/login` →
   `docs/revisiones/deepseek-login.md`). Lo confirma **en esa misma rama**, en un único commit
   `Revisión: <rama> — APTO | CAMBIOS`, que también actualiza `ESTADO_AGENTES.md`. No toca ningún
   otro fichero.
3. **Si el veredicto es CAMBIOS:** la rama vuelve a su autor, que corrige **solo lo pedido** y añade
   al final del informe una sección «Respuesta» con lo hecho (o, si discrepa, su argumento en un
   párrafo). Después, el revisor añade «Revisión 2» al mismo informe, y así hasta la 3 como máximo.
4. **Si es APTO:** el autor fusiona. El hook vuelve a ejecutar `scripts/verificar.sh`.

**Si el revisor no tiene acceso al repositorio**, el autor le pasa la salida de:
```bash
git log --oneline {{RAMA_PRINCIPAL}}..<rama>
git diff --stat {{RAMA_PRINCIPAL}}...<rama>
git diff {{RAMA_PRINCIPAL}}...<rama>
git switch <rama> && scripts/verificar.sh; git switch {{RAMA_PRINCIPAL}}
```
En ese caso, el autor guarda el informe en la rama.

## 2. Lista de comprobación

Cada punto se marca **✔ cumple**, **✘ no cumple (bloqueante)**, **⚠ observación (no bloquea)** o
**— no aplica**. Un ✘ tiene que encajar en la definición de bloqueante del §3; si no, es ⚠.

### A. Alcance y forma
- [ ] La rama hace lo que dice su tarea y nada más: sin cambios ajenos ni reformateos en masa.
- [ ] Commits pequeños, con mensaje claro en español y el trailer `Asistente: …` bien puesto.
- [ ] Sin ficheros sobrantes: entornos virtuales, cachés, compilados, ficheros del IDE (`.idea/`,
  `.vscode/`…) ni prompts o notas sueltas. Si los hay, es ✘: ensucian la rama principal al fusionar.

### B. Verificación (Art. 1)
- [ ] `scripts/verificar.sh` termina en «VERIFICACIÓN OK» **en la rama** (el revisor lo ejecuta).
- [ ] El número de pruebas no baja respecto a `{{RAMA_PRINCIPAL}}`; si baja, está justificado.
- [ ] Los cambios de comportamiento tienen su prueba.

### C. Seguridad (Art. 2)
- [ ] Sin secretos, tokens ni rutas personales en el diff; `.env` no versionado.
- [ ] Entradas externas validadas; sin inyecciones ni permisos de más.

### D. Operaciones irreversibles (Art. 3)
- [ ] Sin borrados, despliegues ni reescritura de historial sin confirmación anotada en el §8.

### E. Registro (Art. 4 y 5)
- [ ] Entrada en el §8 con **Autor**, qué, por qué, ficheros y verificación con cifras reales.
- [ ] `ESTADO_AGENTES.md` al día; §3 y §6 de la constitución, si cambió el estado o una fase.

### F. Calidad
- [ ] El código se entiende y los comentarios explican el porqué.
- [ ] Sin código muerto, trazas de depuración ni `TODO` nuevos sin explicar.
- [ ] Los errores se explican con su causa.

### G. Propios del proyecto
<!-- Añade aquí las comprobaciones de los artículos 8 y siguientes de la constitución. -->
- [ ] …

## 3. Veredicto

**Bloqueante (✘)** es solo esto (Art. 6.1): la verificación falla; la tarea no está hecha o hace
otra cosa; algo que funcionaba se rompe; hay un riesgo de seguridad o de pérdida de datos; o se
incumple un principio de la constitución. Estilo, nombres, mejoras posibles, documentación
mejorable o pruebas adicionales «convenientes» son **observaciones (⚠)**.

- **APTO:** ningún ✘. Las ⚠ se listan y pasan a «Pendiente» de `ESTADO_AGENTES.md`.
- **CAMBIOS:** al menos un ✘. Cada cambio se describe con fichero, línea o fragmento, qué falla y
  qué se espera, de forma que se pueda comprobar en la vuelta siguiente.

**Vueltas (Art. 6.3 y 6.4).** En la Revisión 2 y siguientes solo se comprueban los cambios pedidos
y los fallos graves nuevos que estos hayan introducido. `scripts/traspaso.sh revisiones <rama>`
cuenta las vueltas. Si tras la Revisión 3 sigue habiendo ✘, no se pide otra: el informe termina con
«Decide el autor» y las opciones.

Plantilla del informe (`docs/revisiones/<rama-con-guiones>.md`):

```markdown
# Revisión de `<rama>`
- **Revisor:** Claude | DeepSeek
- **Fecha:** AAAA-MM-DD
- **Commit revisado:** <hash corto de la punta de la rama>
- **Veredicto:** APTO | CAMBIOS

## Verificación ejecutada
<salida resumida de scripts/verificar.sh, con cifras>

## Cambios necesarios (bloqueantes)
1. `<fichero>:<línea>` — <qué falla> → <qué se espera>.

## Observaciones (no bloquean)
- …

## Lista de comprobación
A ✔ · B ✔ · C — · D — · E ✔ · F ⚠ (ver observación 1) · G ✔

## Respuesta (autor de la rama)
- 1: <qué se ha hecho, commit>.

## Revisión 2 (Claude | DeepSeek)
Commit revisado: `<hash>`.
**Veredicto: APTO | CAMBIOS**
- ✔ 1: <comprobado cómo>.
```

## 4. Prompt estándar de revisión

Para cuando el asistente revisor no tiene el repositorio con `AGENTS.md` cargado. Sustituye
`<RAMA>` y `<TAREA>` y pégalo.

```text
Eres el revisor de la rama <RAMA> del proyecto «{{PROYECTO}}». La tarea de la rama era: <TAREA>.

Reglas:
- Lee primero CONSTITUTION.md (sobre todo los Art. 5 y 6), AGENTS.md y docs/REVISION.md.
- Sigue el protocolo de AGENTS.md: estado y bloquear al empezar, liberar al terminar.
- NO modifiques código ni ningún otro fichero de la rama. Solo puedes crear o ampliar el informe
  docs/revisiones/<rama con "/" cambiada por "-">.md y actualizar ESTADO_AGENTES.md, en un único
  commit en <RAMA> con el mensaje «Revisión: <RAMA> — APTO» o «Revisión: <RAMA> — CAMBIOS».
- Solo es bloqueante lo que dice el §3 de REVISION.md; lo demás, observación.
- Si el informe ya existe, es una vuelta nueva: comprueba solo lo pedido en la anterior y los fallos
  graves nuevos. Ejecuta scripts/traspaso.sh revisiones <RAMA>; si es la 3.ª vuelta y sigue habiendo
  bloqueantes, termina con «Decide el autor» y las opciones, sin pedir otra vuelta.
- No fusiones nada ni hagas push --force.

Pasos:
1. git log --oneline {{RAMA_PRINCIPAL}}..<RAMA>; git diff --stat {{RAMA_PRINCIPAL}}...<RAMA>; lee el diff.
2. git switch <RAMA> && scripts/verificar.sh. Anota las cifras reales.
3. Recorre la lista del §2 y marca cada punto ✔, ✘, ⚠ o —, comprobándolo en el código.
4. Emite el veredicto según el §3 y escribe el informe con la plantilla.
5. Actualiza ESTADO_AGENTES.md con lo que toca después, haz el commit y el push.
6. Respóndeme en 5 líneas como máximo: veredicto, bloqueantes, vuelta N de 3 y ruta del informe.
```
