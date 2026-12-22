# Revisión de ramas

> Aplica los **Art. 5 y 6** de `CONSTITUTION.md`. Cada revisión, en una **sesión nueva**: arrastrar
> una conversación larga cuesta más que la propia revisión.

## 1. Pasos

1. `git fetch`, `git switch <rama>`, `git pull --ff-only` y
   `scripts/traspaso.sh bloquear <agente> <rama>`. Si lo deniega por el límite de vueltas, para.
2. `scripts/traspaso.sh revisar <rama>` da el resumen y deja en `.traspaso/revision.diff` lo que hay
   que leer: la rama entera en la 1.ª vuelta y solo lo cambiado en las siguientes. Léelo completo.
   Abre otros ficheros solo para resolver una duda concreta.
3. `scripts/verificar.sh > .traspaso/verificar.log 2>&1; tail -n 15 .traspaso/verificar.log`.
4. **Usa lo que ha cambiado**, no solo lo leas: en web, con el navegador (entrar, hacer la acción,
   recargar y un caso de error); en una API o una orden, ejecutándola. Leyendo el diff no se ven los
   fallos de funcionamiento. En las vueltas 2 y 3, solo lo corregido.
5. Escribe el informe (§4) y actualiza `ESTADO_AGENTES.md`, en un único commit en esa rama:
   `Revisión: <rama> — APTO` o `Revisión: <rama> — CAMBIOS`. No toques otro fichero.
6. `git push`, `scripts/traspaso.sh liberar <agente>` y respuesta en 5 líneas. Si es APTO, incluye
   las observaciones y los comandos de fusión.

Si es CAMBIOS, el autor de la rama corrige **solo lo pedido** y añade «Respuesta» al informe.

## 2. Qué se comprueba

Marca cada punto **✔**, **✘** (bloqueante), **⚠** (observación) o **—** (no aplica).

- **A. Alcance y basura.** Hace lo que pide la tarea y nada más. Sin ficheros sobrantes (IDE, cachés,
  copias, notas, prompts) ni código, tests o documentos que el cambio deje sin uso: es ✘ si los añade
  esta rama y ⚠ si ya estaban.
- **B. Verificación.** En verde en la rama, no baja el número de pruebas sin justificar y el cambio
  tiene su prueba. Si cambia una pantalla y no hay prueba que la use de verdad, es ✘.
- **C. Seguridad.** Sin secretos ni rutas personales; entradas externas validadas; permisos justos.
- **D. Irreversible.** Sin despliegues, borrados de datos ni reescritura de historial sin permiso.
- **E. Traspaso.** Mensajes de commit que explican qué y por qué, trailer y `ESTADO_AGENTES.md` al día.
- **F. Calidad.** Se entiende; sin trazas de depuración ni `TODO` sin explicar; errores con su causa.
- **G. Propios del proyecto.** <!-- Comprobaciones de los artículos 8 y siguientes. -->

**Rama de limpieza:** elige los borrados de más riesgo y busca tú sus usos (`git grep` del nombre,
también en plantillas, configuración y scripts). Un borrado sin prueba es ✘.

## 3. Veredicto

**Bloqueante** es solo lo del Art. 6.1. Estilo, nombres, mejoras o pruebas «convenientes» son
observaciones.

- **APTO:** ningún ✘. Las ⚠ pasan a «Pendiente» de `ESTADO_AGENTES.md`.
- **CAMBIOS:** cada ✘ con fichero y línea, qué falla y qué se espera, para poder comprobarlo después.
- **3.ª vuelta con ✘:** termina con «Decide el autor» y las opciones. No hay cuarta.

## 4. Informe

En `docs/revisiones/<rama con "/" cambiada por "-">.md`. **Máximo 40 líneas por vuelta**: sin copiar
la salida de las pruebas ni explicar lo que está bien.

```markdown
# Revisión de `<rama>`
- **Revisor:** Claude | DeepSeek · **Commit revisado:** <hash corto>
- **Veredicto:** APTO | CAMBIOS
- **Verificación:** <última línea y cifras> · **Usado:** <qué se ha probado a mano>

## Cambios necesarios (bloqueantes)
1. `<fichero>:<línea>` — <qué falla> → <qué se espera>.

## Observaciones (no bloquean)
- …

A ✔ · B ✔ · C — · D — · E ✔ · F ⚠ · G ✔

## Respuesta (autor de la rama)
- 1: <qué se ha hecho, commit>.

## Revisión 2 (Claude | DeepSeek)
- **Commit revisado:** <hash corto>
- **Veredicto:** APTO | CAMBIOS
- ✔ 1: <comprobado cómo>.
```
