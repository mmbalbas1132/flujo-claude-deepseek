# Constitución del proyecto «{{PROYECTO}}»

> Documento rector. Recoge **qué es** el proyecto, **las reglas que no se rompen** y **todo lo que
> se ha cambiado**. Un cambio no está terminado hasta que figura en el §8 (Registro de cambios).

**Versión del documento:** 1.0 · **Última actualización:** {{FECHA}}
**Rama principal:** `{{RAMA_PRINCIPAL}}`

---

## 1. Propósito

> **Rellénalo al instalar el flujo.** Qué es el proyecto, para quién, qué se considera «terminado» y
> qué no se hace. Cinco a diez líneas bastan.

---

## 2. Principios (artículos)

Estas reglas gobiernan cualquier cambio. Si un cambio necesita romper una, primero se modifica este
documento (§7). Los artículos 1 a 7 son del flujo de trabajo; los propios del proyecto empiezan en
el 8.

**Art. 1. La verificación manda.** `scripts/verificar.sh` reúne todas las comprobaciones
automáticas del proyecto y debe acabar en «VERIFICACIÓN OK» antes de pedir revisión y antes de
fusionar. Todo cambio de comportamiento lleva su prueba. Una prueba que se quita o se debilita se
justifica en el §8.

**Art. 2. Secretos fuera de git.** `.env` y cualquier fichero con claves, tokens o contraseñas
nunca entran en git ni se leen o copian; existe `.env.example` sin valores. El código y los
mensajes nunca imprimen una clave.

**Art. 3. Confirmar antes de lo irreversible.** No se borra, renombra en masa, despliega, publica
ni reescribe historial sin la confirmación expresa del autor, anotada en el §8.

**Art. 4. Un cambio, una rama, un registro.** Cada tarea en su rama, verificación completa antes
de fusionar y una entrada en el §8.

**Art. 5. Dos asistentes, nunca en la misma rama a la vez.** En el proyecto trabajan dos
asistentes de IA, Claude y DeepSeek, sobre el mismo repositorio:
1. **Una rama solo la toca un asistente a la vez.** Cada uno trabaja en ramas con su prefijo:
   `claude/<tarea>` y `deepseek/<tarea>`. Nadie hace commits en la rama del otro ni en
   `{{RAMA_PRINCIPAL}}`. La única excepción es el commit del informe de revisión (Art. 5.6).
2. **Antes de empezar:** `git status` limpio, confirmar la rama y crear la nueva desde
   `{{RAMA_PRINCIPAL}}` actualizada.
3. **Las fusiones las hace el autor**, de una en una, con la verificación en verde y veredicto
   **APTO**. Si `{{RAMA_PRINCIPAL}}` ha cambiado, se integra en la rama y se repite la verificación.
4. **Al terminar, cada asistente anota su trabajo en el §8** dentro de su rama, con el campo
   **Autor**. Si dos entradas chocan al fusionar, se conservan las dos, ordenadas por fecha.
5. Si los dos necesitan el mismo fichero, se trabaja en serie, nunca a la vez.
6. **Revisión cruzada antes de fusionar.** Claude revisa las ramas `deepseek/…` y DeepSeek las
   `claude/…`, con `docs/REVISION.md`. El informe queda en `docs/revisiones/<rama-con-guiones>.md`.
7. **Trailer de asistente.** Cada commit de un asistente termina con `Asistente: Claude` o
   `Asistente: DeepSeek`, separado del cuerpo por una línea en blanco, porque la identidad git es
   la del autor en ambos casos. Un commit con el trailer mal puesto no se reescribe: se anota.
8. **Traspaso por el repositorio.** Ningún asistente empieza sin leer `scripts/traspaso.sh estado`
   ni termina sin actualizar `ESTADO_AGENTES.md` en el mismo commit que su trabajo. Antes de
   modificar una rama la bloquea con `scripts/traspaso.sh bloquear` y al acabar la libera. El
   protocolo está en `AGENTS.md`.
9. **Reparto por defecto:** DeepSeek implementa y Claude revisa. El autor puede invertirlo en
   cualquier tarea diciéndolo en el encargo.

**Art. 6. Revisiones con final.** La revisión sirve para fusionar algo correcto, no algo perfecto:
1. **Solo bloquea lo grave:** la verificación falla, la tarea no está hecha, algo se rompe, hay un
   riesgo de seguridad o de pérdida de datos, o se incumple un principio. Todo lo demás es
   observación (⚠) y no impide el APTO.
2. **Las observaciones no se arrastran:** el revisor las lista; pasan a «Pendiente» de
   `ESTADO_AGENTES.md` para la rama siguiente o el autor las descarta. No reabren la rama revisada.
3. **Cada vuelta se limita a lo pedido.** En la Revisión 2 y siguientes el revisor comprueba solo
   los cambios pedidos en la vuelta anterior y los fallos graves nuevos que estos hayan introducido.
   El autor de la rama corrige lo pedido y nada más.
4. **Máximo tres vueltas.** Si tras la Revisión 3 sigue en CAMBIOS, no hay Revisión 4: el revisor
   escribe en `ESTADO_AGENTES.md` «Decide el autor» con las opciones (fusionar con lo pendiente
   anotado, encargar una corrección concreta o descartar la rama). El autor puede subir el límite
   con `FLUJO_MAX_REVISIONES` o diciéndolo en el encargo.
5. **Si los asistentes discrepan**, cada uno deja su argumento en el informe en un párrafo y decide
   el autor. No se discute en bucle.

**Art. 7. Idioma.** Documentación, mensajes de commit, informes y textos para el usuario en español
de España. Los identificadores de código siguen las convenciones de su lenguaje.

<!-- Art. 8 y siguientes: principios propios del proyecto (estilo, dependencias, rendimiento…). -->

---

## 3. Estado actual ({{FECHA}})

- Flujo Claude–DeepSeek instalado. Sin tareas en curso.

---

## 4. Estructura del repositorio

| Ruta | Qué es |
|---|---|
| `CONSTITUTION.md` | Este documento |
| `AGENTS.md`, `CLAUDE.md` | Protocolo para los asistentes |
| `ESTADO_AGENTES.md` | Traspaso entre asistentes (se reescribe en cada turno) |
| `docs/REVISION.md` | Cómo se revisa una rama |
| `docs/revisiones/` | Informes de revisión, uno por rama |
| `docs/TRASPASO.md` | Cómo funciona el traspaso |
| `scripts/verificar.sh` | Verificación completa (Art. 1) |
| `scripts/traspaso.sh` | Estado, bloqueos y vueltas de revisión |
| `scripts/hooks/` | Hooks de git (verificación al fusionar, aviso de trailer) |

---

## 5. Cómo se trabaja

```bash
scripts/instalar_hooks.sh   # una vez por copia: hooks de git + merge.ff=false
scripts/traspaso.sh estado  # qué hay en curso y pendiente (Art. 5.8)
git switch {{RAMA_PRINCIPAL}} && git pull && git switch -c <claude-o-deepseek>/<tarea>
# … cambios …
scripts/verificar.sh        # imprime VERIFICACIÓN OK
# revisión cruzada: el otro asistente revisa la rama con docs/REVISION.md (Art. 5.6 y 6)
# fusión: solo el autor, de una en una, con veredicto APTO
git switch {{RAMA_PRINCIPAL}} && git merge --no-ff origin/<rama> && git push origin {{RAMA_PRINCIPAL}}
```

**Definición de «hecho»:** verificación en verde, pruebas del cambio, entrada en el §8 y
`ESTADO_AGENTES.md` al día.

---

## 6. Hoja de ruta

| Fase | Contenido | Estado |
|---|---|---|
| F0 | Rellenar §1 y `scripts/verificar.sh` | Pendiente |

---

## 7. Cómo se modifica esta constitución

- **§3, §6 y §8** se actualizan en cada cambio, sin más trámite.
- **§2 (Principios)** solo cambia por decisión explícita del autor. Se anota en el §8 con la
  etiqueta `[PRINCIPIO]` y el motivo.
- Al final de cada entrada del §8 se sube la versión del documento: cambio menor `1.x`, cambio de
  principios `x.0`.

**Plantilla de entrada:**

```markdown
### AAAA-MM-DD · <título corto> · rama `<rama>`
- **Autor:** Claude | DeepSeek | autor
- **Qué:** …
- **Por qué:** …
- **Ficheros:** …
- **Verificación:** <salida resumida de scripts/verificar.sh, con cifras reales>
- **Pendiente:** …
```

---

## 8. Registro de cambios

> Lo más reciente, arriba.

### {{FECHA}} · Instalación del flujo Claude–DeepSeek (v1.0)
- **Autor:** autor, con el kit `flujo-claude-deepseek` 1.0.2.
- **Qué:** constitución, protocolo de asistentes, revisión cruzada con límite de vueltas, traspaso
  por el repositorio y hooks de git.
- **Pendiente:** rellenar el §1 y los pasos de `scripts/verificar.sh`.
