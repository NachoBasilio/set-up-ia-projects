---
name: skill-creator
description: >-
  Crea skills nuevas en el formato moderno de este repositorio, con
  frontmatter válido y enfoque anti-ruido. Usar cuando se pida crear una skill,
  una skill nueva, migrar una skill legacy, estandarizar la estructura
  Skills/<nombre>/SKILL.md o usar el skill template. No usar para tareas
  one-off, para editar el contenido de una skill existente ni cuando ya existe
  una skill equivalente.
license: Apache-2.0
metadata:
  author: ignadev
  version: "3.0.0"
  owner: repo-maintainers
  skill_type: encoded_preference
  scope: "root"
  risk_level: medium
  review_by: "2027-06-30"
---

# skill-creator

## Cuándo usar

- Crear una skill reutilizable para el proyecto.
- Migrar `Skills/*.md` a `Skills/<nombre>/SKILL.md`.
- Estandarizar metadata y estructura para la activación automática.

## Cuándo NO usar

- Tareas one-off o triviales.
- Casos donde ya existe una skill equivalente.

## Contrato de salida obligatorio

1. Carpeta `Skills/<skill-name>/`.
2. Archivo `Skills/<skill-name>/SKILL.md` con frontmatter completo.
3. Recursos opcionales (`assets/`, `references/`, `scripts/`) solo si aportan valor real.
4. Actualización de referencias en `README.md`, `AGENTS.md` o `START-UP.md` cuando aplique.
5. Explicación breve en español para usuarios nuevos: qué resuelve la skill y por qué su tipo importa.
6. Para skills no `example`, un `evals/evals.json` mínimo (formato y procedimiento en `docs/evals-and-telemetry.md`; ejemplo real en `evals/evals.json` de esta skill).

## Frontmatter obligatorio

Usar la plantilla canónica [`assets/SKILL-template.md`](assets/SKILL-template.md). Es la única fuente del frontmatter, de los valores permitidos de `metadata` y de la fórmula de `description`; no se duplica aquí.

Restricciones de `name`/`description` y presupuesto de tokens del cuerpo: ver `START-UP.md` (FASE 4, diseño de skills).

## Tipos de skill (obligatorio)

- `capability_uplift`: agrega capacidad técnica temporal; puede caducar cuando el modelo mejora.
- `encoded_preference`: fija preferencias estables de equipo/producto; no caduca por mejoras del modelo.

Regla dura:

- Si `skill_type` es `capability_uplift`, exigir `review_by` y recomendar `sunset_at`.
- Si `skill_type` es `encoded_preference`, `review_by` sigue siendo obligatorio en el perfil del framework; se renueva cuando cambia la preferencia del negocio o del equipo.

## Reglas críticas

- Descripción concreta: prohibido "helps with coding" o similares.
- Mínimo contexto útil: no meter narrativa larga sin reglas accionables.
- Si hay riesgo alto (deploy/prod/billing), exigir modo manual y checklist.
- Mantener compatibilidad legacy sin duplicar contenido funcional.

## Checklist rápido

- [ ] No existe skill equivalente activa.
- [ ] El nombre sigue naming consistente (kebab-case) y coincide con el directorio.
- [ ] Frontmatter completo y válido según la plantilla.
- [ ] `skill_type` definido correctamente.
- [ ] La `description` sigue la fórmula (qué hace; «Usar cuando…»; «No usar para…»).
- [ ] La skill no contradice `START-UP.md`.
- [ ] Se actualizaron referencias del repo.
- [ ] Hay evals mínimos si la skill no es de ejemplo.

## Recursos

- Template base: [`assets/SKILL-template.md`](assets/SKILL-template.md)
