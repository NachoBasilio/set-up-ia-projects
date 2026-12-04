# Quickstart (5 minutos)

Instala el kit en un proyecto, deja que tu agente proponga `AGENTS.md` y skills, y valida. Validación local + CI, sin lock-in.

## 0. Preflight (OBLIGATORIO)

Antes de copiar o leer nada, aplica [`docs/repository-targeting.md`](docs/repository-targeting.md). Si el destino es ambiguo, detente y pregunta. Tipo de proyecto y arquitectura se confirman en la FASE 2 de [`START-UP.md`](START-UP.md).

## 1. Instalar el kit

Desde la raíz de este repo:

```bash
./scripts/install-kit.sh --dry-run <destino>   # ver qué haría
./scripts/install-kit.sh [--agents] [--claude] <destino>
```

| Resultado en `<destino>` | Detalle |
| --- | --- |
| `START-UP.md`, `MIGRACION.md`, `docs/`, `templates/`, `scripts/`, `Skills/` | Kit de distribución |
| `.agents/skills/` y/o `.claude/skills/` | Skills núcleo; `--agents` / `--claude` eligen una ruta, sin flags van ambas ([cuál conviene](START-UP.md), FASE 4) |
| `.github/workflows/agents-docs.yml` | CI de destino, desde `templates/workflows/agents-docs.yml` |

- **Nunca sobrescribe.** Cada archivo existente se informa como `conflicto: <ruta> (existe; no se sobrescribe) — revisar con: diff -u <origen> <destino>`. Tampoco escribe a través de un archivo o de un enlace que apunte fuera del destino: lo informa como conflicto. Sale con `0` aunque haya conflictos; `1` es error de uso, destino inexistente o destino dentro del propio kit.
- **No crea `AGENTS.md` ni `CLAUDE.md`**: los propone el agente en el paso 2.

## 2. Configurar agente

Abre tu agente sobre el proyecto destino con este prompt:

```text
Usa START-UP.md como protocolo. Analiza este repo y propón AGENTS.md y CLAUDE.md
a partir de templates/, más las skills que hagan falta.
Si ya existen AGENTS.md, CLAUDE.md o skills, propón un diff; no sobrescribas.
Solo lo que no se infiere del código. No inventar comandos.

Contexto del proyecto: [web app, API REST, etc.]
Arquitectura: [capas, hexagonal, etc.]
Agentes del equipo: [Claude Code, Codex, Gemini CLI, Copilot, etc.]
```

Todo lo generado es una **propuesta**: una persona lo revisa y lo aprueba antes de commitear.

## 3. Validar

```bash
./scripts/validate-skills.sh --dry-run   # informativo: reporta todo y SIEMPRE sale con 0
./scripts/validate-skills.sh             # 0 = sin errores, 1 = hay errores
./scripts/check-doc-refs.sh              # enlaces relativos y rutas entre backticks
git config core.hooksPath scripts/hooks # opcional: activa scripts/hooks/pre-commit
```

- Modo `target` por defecto (exige `AGENTS.md`); en este repo se usa `--mode framework`.
- El validador revisa `AGENTS.md` y skills, **no enlaces**: de eso se ocupa `check-doc-refs.sh`.
- Las advertencias (tamaño, `review_by` vencido, revisión humana) nunca hacen fallar.
- La etapa `VALIDATE` por tarea es otra cosa: [`docs/programmatic-workflow.md`](docs/programmatic-workflow.md).

## 4. Iterar hasta que funcione

1. Leer los errores del script.
2. Corregir `AGENTS.md` o `<skill>/SKILL.md` según la [plantilla de frontmatter](Skills/skill-creator/assets/SKILL-template.md).
3. Re-validar.

**Errores comunes**: falta metadata requerida, claves retiradas (`auto_invoke`, `allowed_tools`), `name` distinto del directorio, copias desincronizadas entre `.agents/skills/` y `.claude/skills/`. Tipos de skill y ciclo de vida: [`START-UP.md`](START-UP.md) (FASE 4).

## Referencias

- [README.md](README.md): visión general y filosofía.
- [START-UP.md](START-UP.md): protocolo completo por fases.
- [MIGRACION.md](MIGRACION.md): plan de migración y mantenimiento.
- [docs/agent-skills-guide.md](docs/agent-skills-guide.md): formato Agent Skills y arquitectura operativa.
- [docs/deterministic-adapters.md](docs/deterministic-adapters.md): contratos de adaptadores (`scripts/adapters/` son las implementaciones de referencia).
- [docs/evals-and-telemetry.md](docs/evals-and-telemetry.md): medir si una skill mejora resultados.
