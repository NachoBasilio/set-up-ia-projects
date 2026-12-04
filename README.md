# Start-up con IA que no sea un desastre

Framework para que agentes trabajen en tu proyecto sin romper todo. La IA entiende tu contexto antes de proponer cambios, valida que funciona, y no te genera código que "anda" pero es imposible de mantener.

## Quickstart (5 minutos)

Antes de elegir setup o skill, aplica el [preflight de repositorio](docs/repository-targeting.md). Para tareas con generación o cambios, sigue el [flujo programático](docs/programmatic-workflow.md).

1. Desde este repo: `./scripts/install-kit.sh [--agents] [--claude] <destino>`. Copia el kit, instala las skills en `.agents/skills/` y/o `.claude/skills/` (sin flags, ambas) y el CI de destino. **Nunca sobrescribe**: lo que ya existe se informa como conflicto.
2. En el destino: `./scripts/validate-skills.sh --dry-run` (informativo, siempre sale con 0).
3. Usa tu agente con: *"Usa START-UP.md como protocolo, analiza el repo y propón AGENTS.md, CLAUDE.md y skills para este contexto"*. Lo que genere es una propuesta que una persona aprueba.

Ver [QUICKSTART.md](QUICKSTART.md) para detalles.

## Estructura del framework

- **[START-UP.md](START-UP.md)** → Protocolo por fases para configurar cualquier proyecto (incluye taxonomía de skills y dónde instalarlas)
- **[QUICKSTART.md](QUICKSTART.md)** → Instalación y validación en 5 minutos
- **[AGENTS.md](AGENTS.md)** → Reglas mínimas y verificables para agentes (anti-ruido); `CLAUDE.md` solo lo importa
- **[templates/](templates/)** → `AGENTS.md` y `CLAUDE.md` para el proyecto destino, y el CI que instala el kit
- **Skills/<nombre>/SKILL.md** → Skills del kit; frontmatter en [`Skills/skill-creator/assets/SKILL-template.md`](Skills/skill-creator/assets/SKILL-template.md)
  - `Skills/examples/react-vite-ts/` → ejemplos para React + Vite + TypeScript (`scope: "example"`, para adaptar, no copiar)
- **[MIGRACION.md](MIGRACION.md)** → Plan de migración y mantenimiento
- **[docs/](docs/)** → [repository-targeting](docs/repository-targeting.md) (preflight), [programmatic-workflow](docs/programmatic-workflow.md) (siete etapas), [agent-skills-guide](docs/agent-skills-guide.md), [deterministic-adapters](docs/deterministic-adapters.md), [evals-and-telemetry](docs/evals-and-telemetry.md)
- **scripts/** → `install-kit.sh` (instalador), `validate-skills.sh` (metadata de skills; distinto de la etapa VALIDATE por tarea), `check-doc-refs.sh` (enlaces y rutas), `check-duplication.sh` (bloques repetidos), `hooks/` (pre-commit) y `adapters/` (implementaciones de referencia de los adaptadores)
- **[.github/CODEOWNERS](.github/CODEOWNERS)** y **[LICENSE](LICENSE)** → Propiedad de los archivos de agente y licencia Apache-2.0

## Regla fundamental

No importa tu stack (React, Go, Python, lo que sea):

- **Linter configurado** y ejecutándose automáticamente
- **Validación antes de commit**: `git config core.hooksPath scripts/hooks` activa el hook `pre-commit` del repo
- **Tests que realmente validen algo**

Sin esto, cualquier IA genera código que "funciona" en su máquina pero explota en producción.

## Filosofía

Framework genérico a propósito. No te dice "usa React + TypeScript + Tailwind" porque la IA debe adaptarse a TU stack, TU arquitectura, TU forma de trabajar.

He visto demasiados proyectos donde el agente propone "mejores prácticas" que no tienen nada que ver con lo que ya funciona. Este approach **fuerza a la IA a entender primero, proponer después**.

## Créditos

Creado por **Ignacio Nicolas Basilio Buracco (Ignadev)** basado en años de QA Automation y conceptos de [Gentleman Programming](https://www.youtube.com/@gentlemanprogramming).

- Web: [ignadev.com](https://ignadev.com/)
- GitHub: [@NachoBasilio](https://github.com/NachoBasilio)

---

*Si esto te sirvió, mandá un PR. Si algo no funciona, abrí un issue.*
