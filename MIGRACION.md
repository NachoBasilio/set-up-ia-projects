# Migración: AGENTS + Skills

Plan para mantener este repo a la vanguardia sin convertirlo en un museo.

## Objetivo

Migrar y mantener `AGENTS.md` y las skills alineados con:

- Formato moderno de skills (especificación Agent Skills + perfil del framework).
- Taxonomía `capability_uplift` vs `encoded_preference`: definición en [`START-UP.md`](START-UP.md) (FASE 4).
- Principio anti-ruido: incluir solo lo que el agente no puede inferir; cada línea añade costo.

## Estado objetivo

- `AGENTS.md`: breve, verificable, sin duplicación y aprobado por una persona.
- Skills: una carpeta `<nombre>/SKILL.md` con la metadata de la [plantilla](Skills/skill-creator/assets/SKILL-template.md), instalada en las rutas que descubren los agentes (tabla en [`START-UP.md`](START-UP.md), FASE 4).

## Principios

1. **Minimalismo operativo**: menos texto, más reglas accionables.
2. **Compatibilidad sin deuda**: legacy solo como puente temporal con fecha de retiro.
3. **Evidencia antes de reglas**: no inventar políticas sin base.
4. **Evolución controlada**: registrar los cambios en el historial de git y definir retiro.

## Plan ejecutable

### 1. Inventario (15 min)

```bash
find Skills/ .agents/skills/ .claude/skills/ -name "*.md" 2>/dev/null | sort
./scripts/validate-skills.sh --dry-run
```

**Output**: tabla con skill, ruta, tipo, estado (moderna/legacy) y riesgo.

### 2. Normalización de estructura (30 min)

- Convertir cada skill a `<nombre>/SKILL.md`.
- Instalar en `.agents/skills/` y/o `.claude/skills/` con `./scripts/install-kit.sh` (no sobrescribe; revisa los conflictos con `diff -u`).
- Mantener `Skills/*.md` planos solo como redirect con `Retiro: YYYY-MM-DD`.

**Target**: cero skills activas en formato legacy.

### 3. Metadata (20 min)

Completar según la [plantilla canónica de frontmatter](Skills/skill-creator/assets/SKILL-template.md). Todos los valores de `metadata` son cadenas. Comando: `./scripts/validate-skills.sh`.

### 4. Alineación documental (10 min)

- `AGENTS.md` como fuente de verdad del proyecto; `CLAUDE.md` solo importa `@AGENTS.md`.
- `README.md` actualizado; `START-UP.md` como protocolo de configuración.
- `./scripts/check-doc-refs.sh` y `./scripts/check-duplication.sh` sin hallazgos.

**Target**: sin contradicciones entre docs.

### 5. Retiro de legacy

- Fecha de corte de los redirects `Skills/*.md`: **2027-03-31** (línea `Retiro:` en cada archivo; el validador avisa antes y falla después).
- Breaking change en release notes.
- Eliminar los redirects al vencer la ventana.

**Target**: solo formato moderno.

## Mantenimiento

**Cadencia**: mensual para `capability_uplift`; ad-hoc ante un cambio fuerte de modelo.

**Criterio de obsolescencia** (basado en evals, no en nombres de modelo): si el modelo base pasa los evals de la skill sin ella, la skill ya no es necesaria. Método: [`docs/evals-and-telemetry.md`](docs/evals-and-telemetry.md).

**Clasificación por revisión**:

- `keep`: sigue aportando valor.
- `refine`: requiere ajuste.
- `sunset`: retirar por obsolescencia.

## Comandos útiles

**Validación**: `./scripts/validate-skills.sh` valida metadata de skills (no enlaces); distinto de la etapa VALIDATE por tarea del flujo programático. Flags y códigos de salida: `./scripts/validate-skills.sh --help`.

**Inventario rápido**:

```bash
grep -rl "capability_uplift" Skills/ .agents/skills/ .claude/skills/ 2>/dev/null
grep -rL "review_by" Skills/ .agents/skills/ .claude/skills/ --include=SKILL.md 2>/dev/null
```

## Checklist de migración

- [ ] No hay skills nuevas en `Skills/*.md`.
- [ ] Toda skill declara `skill_type`, `owner` y `review_by`.
- [ ] Copias en `.agents/skills/` y `.claude/skills/` idénticas.
- [ ] `AGENTS.md` no duplica contenido.
- [ ] `CLAUDE.md` empieza con `@AGENTS.md`.
- [ ] `./scripts/validate-skills.sh` y `./scripts/check-doc-refs.sh` terminan con `0`.

## Definition of done

- Estructura moderna aplicada.
- Taxonomía auditable.
- Legacy encapsulado o retirado.
- Documentación consistente y sin ruido.
