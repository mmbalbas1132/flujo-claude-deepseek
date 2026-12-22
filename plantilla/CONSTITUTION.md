# Constitución del proyecto «{{PROYECTO}}»

> Qué es el proyecto y las reglas que no se rompen. El registro de cambios es `git log`.

**Rama principal:** `{{RAMA_PRINCIPAL}}` · **Instalada:** {{FECHA}}

## 1. Propósito

> **Rellénalo al instalar el flujo.** Qué es el proyecto, para quién, qué se considera «terminado» y
> qué no se hace. Cinco a diez líneas bastan.

## 2. Principios (artículos)

Los artículos 1 a 7 son del flujo; los propios del proyecto empiezan en el 8. Si un cambio necesita
romper uno, primero se modifica este documento (§3).

**Art. 1. La verificación manda.** `scripts/verificar.sh` debe acabar en «VERIFICACIÓN OK» antes de
pedir revisión y antes de fusionar. Todo cambio de comportamiento lleva su prueba; si cambia algo
que una persona usa en una pantalla, la prueba lo usa de verdad (en web, con un navegador). Una
prueba que se quita o se debilita se justifica en el commit.

**Art. 2. Secretos fuera de git.** `.env` y cualquier fichero con claves no entran en git ni se leen
o copian; existe `.env.example` sin valores. El código y los mensajes nunca imprimen una clave.

**Art. 3. Confirmar antes de lo irreversible.** No se despliega, publica, borran datos ni reescribe
historial sin la confirmación expresa del autor. Quitar ficheros en una rama con la palabra «limpia»
está permitido: git los conserva y el autor lo confirma al fusionar.

**Art. 4. Un cambio, una rama, sin basura.** Cada tarea va en su rama. La rama no añade ficheros
ajenos a la tarea y se lleva lo que ella misma deja sin uso.

**Art. 5. Dos asistentes, nunca en la misma rama a la vez.**
1. Cada uno trabaja en ramas con su prefijo: `claude/<tarea>` y `deepseek/<tarea>`. Nadie hace
   commits en la rama del otro ni en `{{RAMA_PRINCIPAL}}`, salvo el informe de revisión (5.6).
2. La rama nueva sale de `{{RAMA_PRINCIPAL}}` actualizada, con `git status` limpio.
3. **Fusiona el autor**, de una en una, con la verificación en verde y veredicto **APTO**. Si
   `{{RAMA_PRINCIPAL}}` ha cambiado, se integra en la rama y se repite la verificación.
4. El registro es git: el mensaje del commit dice qué y por qué. No se llevan diarios en documentos.
5. Si los dos necesitan el mismo fichero, se trabaja en serie.
6. Cada asistente revisa las ramas del otro con `docs/REVISION.md`. El informe queda en
   `docs/revisiones/` y se borra en la siguiente limpieza, ya fusionada la rama.
7. Cada commit de un asistente termina con `Asistente: Claude` o `Asistente: DeepSeek`, tras una
   línea en blanco.
8. Se empieza con `scripts/traspaso.sh estado` y se termina actualizando `ESTADO_AGENTES.md`. La rama
   se bloquea antes de modificarla y se libera al acabar (`AGENTS.md`).
9. Por defecto DeepSeek implementa y Claude revisa. El autor puede invertirlo en el encargo.

**Art. 6. Revisiones con final.** Se busca algo correcto, no perfecto:
1. **Solo bloquea lo grave:** la verificación falla, la tarea no está hecha, algo se rompe, hay
   riesgo de seguridad o de pérdida de datos, o se incumple un principio. Lo demás es observación.
2. Las observaciones no reabren la rama: pasan a «Pendiente» o el autor las descarta.
3. Desde la Revisión 2 se comprueba solo lo pedido y los fallos graves nuevos. El autor de la rama
   corrige lo pedido y nada más.
4. **Máximo tres vueltas.** Después decide el autor: fusionar con lo pendiente anotado, encargar una
   corrección concreta o descartar. Solo él puede subir el límite (`FLUJO_MAX_REVISIONES`).
5. Si los asistentes discrepan, cada uno deja un párrafo en el informe y decide el autor.

**Art. 7. Idioma.** Documentación, commits, informes y textos para el usuario en español de España.
Los identificadores de código siguen las convenciones de su lenguaje.

<!-- Art. 8 y siguientes: principios propios del proyecto (estilo, dependencias, rendimiento…). -->

## 3. Cómo se modifica

El §2 solo cambia por decisión expresa del autor, en un commit cuyo asunto empieza por `[PRINCIPIO]`
y explica el motivo.
