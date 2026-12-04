# Ejemplos: React + Vite + TypeScript

Skills anonimizadas y generalizadas, destiladas de proyectos productivos reales (React + Vite + TypeScript, arquitectura `core/features/app`). Úsalas como punto de partida cuando la FASE 4 de `START-UP.md` (diseño de skills) parte de un análisis (FASE 2) que detecta un proyecto frontend con este stack.

`metadata.scope: "example"` las marca como plantillas, no como skills activas de este repo (`scope: "root"`).

Nunca las instales tal cual en `.agents/skills/` ni en `.claude/skills/`: esos directorios son los que los agentes descubren, y estos ejemplos deben adaptarse primero al proyecto real. El instalador del kit solo instala las skills núcleo, no `Skills/examples/**`.

## Contenido

- `react-component/` — estructura de componentes, capas y mobile-first.
- `zustand-store/` — cuando usar Zustand y contrato de acciones async.
- `naming/` — convenciones de nombres en TypeScript/React.
- `error-handling/` — separación de errores locales vs globales.
- `testing/` — Vitest + Testing Library, queries semánticas y async.

## Como usarlas

1. Copia la carpeta de la skill relevante a `.agents/skills/<nombre>/` del proyecto objetivo (y a `.claude/skills/<nombre>/` si se usa Claude Code; ambas copias deben quedar idénticas) y cambia `scope` a `"root"` una vez adaptada.
2. Ajusta rutas, nombres de dominio y convenciones al proyecto real (no copiar verbatim).
3. Corre `./scripts/validate-skills.sh` para confirmar que el frontmatter sigue siendo válido después de adaptarla; las skills no `example` deben incluir además `evals/evals.json`.
