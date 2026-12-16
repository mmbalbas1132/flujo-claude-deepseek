// Mantiene al día .traspaso/ultimo.md al crear una sesión y al acabar cada respuesta.
// Es la API V1 de plugins (OpenCode 1.x); la V2 no carga este formato. No mete nada en
// el contexto del modelo: de eso se encarga AGENTS.md, que pide ejecutar el script.
export const Traspaso = async ({ $, worktree }) => ({
  event: async ({ event }) => {
    if (event.type !== "session.created" && event.type !== "session.idle") return;
    try {
      await $`${worktree}/scripts/traspaso.sh estado`.quiet().nothrow();
    } catch {
      // El traspaso nunca debe interrumpir la sesión.
    }
  },
});
