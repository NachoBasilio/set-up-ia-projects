# AGENTS.md

Guía mínima para agentes que trabajen en este repo. Evita ruido: define solo reglas operativas no obvias.

## Fuente de verdad (orden de precedencia)

1. Solicitud explícita del usuario.
2. Este `AGENTS.md`.
3. [`docs/repository-targeting.md`](docs/repository-targeting.md), [`docs/programmatic-workflow.md`](docs/programmatic-workflow.md) y [`docs/deterministic-adapters.md`](docs/deterministic-adapters.md) (gates antes de leer, cambiar o entregar).
4. `README.md` y `QUICKSTART.md` (visión y uso).
5. `START-UP.md`, `MIGRACION.md`, el resto de `docs/*.md` y `Skills/*/SKILL.md` (proceso detallado).

Si dos fuentes se contradicen, gana la de mayor precedencia.

## Reglas obligatorias

1. **Preflight**: antes de leer o modificar un repositorio, aplicar [`docs/repository-targeting.md`](docs/repository-targeting.md); detenerse ante cualquier destino ambiguo.
2. **Flujo**: para generación o cambios, seguir [`docs/programmatic-workflow.md`](docs/programmatic-workflow.md) con [`Skills/programmatic-workflow/SKILL.md`](Skills/programmatic-workflow/SKILL.md); no entregar sin validación y verificación.
3. **No inventar comandos**: usar solo los disponibles en el repo o declararlos "pendientes de definir".
4. **Una fuente por regla**: referenciar la fuente canónica (tabla abajo) o recordarla en una línea con enlace; no reescribirla.
5. **Cambios auditables y coherentes**: explicar qué se hizo, por qué y en qué archivo; la documentación refleja el estado real del repo.

## Fuentes canónicas

| Regla | Fuente |
| --- | --- |
| Preflight de repositorio | [`docs/repository-targeting.md`](docs/repository-targeting.md) |
| Cadena de siete etapas | [`docs/programmatic-workflow.md`](docs/programmatic-workflow.md) |
| Frontmatter de skills | [`Skills/skill-creator/assets/SKILL-template.md`](Skills/skill-creator/assets/SKILL-template.md) |
| Taxonomía de skills y rutas de instalación | [`START-UP.md`](START-UP.md) (FASE 4) |

## Cambios de documentación

1. Leer `README.md` y `START-UP.md` para detectar reglas ya existentes.
2. Aplicar el preflight (regla 1).
3. Cambiar solo lo necesario y eliminar redundancias en lugar de sumar texto.
4. Cerrar con un resumen corto de cambios por archivo y checks ejecutados.

## Definition of done

- `./scripts/check-duplication.sh` sin hallazgos: ningún bloque de 4 o más líneas idénticas entre archivos Markdown.
- `./scripts/check-doc-refs.sh` y `./scripts/validate-skills.sh --mode framework` terminan con código `0`.
- Este archivo se mantiene bajo ~200 líneas.

## Compatibilidad legacy

`Skills/*.md` planos solo como redirect temporal con `Retiro: 2027-03-31`; toda skill nueva usa `Skills/<nombre>/SKILL.md`.
