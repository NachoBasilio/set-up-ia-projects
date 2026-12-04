---
name: skill-sync
description: >-
  Audita y sincroniza la metadata de las skills para mantener la coherencia
  entre Skills/*/SKILL.md, AGENTS.md y START-UP.md. Usar cuando se creó o
  modificó una skill, al sincronizar o validar skills, al actualizar las
  referencias a skills en AGENTS.md o al migrar skills legacy. No usar para
  redactar el contenido de una skill nueva (ver skill-creator).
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

# skill-sync

## Cuándo usar

- Después de crear o modificar cualquier skill.
- Cuando AGENTS/README/START-UP quedan desalineados con Skills.
- Antes de cerrar una migración legacy a formato moderno.

## Validaciones obligatorias

1. Estructura: `Skills/<nombre>/SKILL.md`, con `name` igual al nombre del directorio.
2. Metadata mínima (perfil del framework de la plantilla canónica [`../skill-creator/assets/SKILL-template.md`](../skill-creator/assets/SKILL-template.md)): `name`, `description`, `license` y, en `metadata`, `author`, `version`, `owner`, `skill_type`, `scope`, `risk_level`, `review_by`. `sunset_at` es opcional.
3. Valores de `metadata` como cadenas: `scope` es una cadena con tokens separados por espacio (por ejemplo `"root"`); no usar listas ni mapas.
4. Claves retiradas: `auto_invoke` (sus señales van en `description`) y `allowed_tools` (no usar; `allowed-tools` de primer nivel solo si hace falta preaprobación).
5. Taxonomía: `metadata.skill_type` debe ser `capability_uplift` o `encoded_preference`.
6. Ciclo de vida: `review_by` con fecha `YYYY-MM-DD` futura; `sunset_at` recomendado en `capability_uplift`.
7. Casing correcto: usar `Skills/` (no una carpeta `skills/` en minúscula en la raíz).
8. Referencias vivas: AGENTS/README/START-UP apuntan a rutas existentes.
9. Compatibilidad: archivos legacy `Skills/*.md` solo como redirect, con la línea `Retiro: YYYY-MM-DD`.

## Reglas críticas

- No inventar scripts: si no existe automatización, dejarlo como pendiente explícito.
- No generar ni prometer tablas autogeneradas en `AGENTS.md`; las referencias a skills se mantienen a mano y se revisan con el validador.
- Priorizar cambios auditables y pequeños.
- Evitar ruido: actualizar solo secciones afectadas.

## Checklist rápido

- [ ] Todas las skills activas están en formato moderno.
- [ ] Las referencias legacy no son fuente de verdad.
- [ ] Toda skill declara `skill_type` válido y `review_by` futuro.
- [ ] No quedan `auto_invoke` ni `allowed_tools` en la metadata.
- [ ] No hay rutas con `skills/` en minúscula en la raíz.
- [ ] AGENTS y README reflejan la estructura real.

## Comandos

Opciones del validador: `--mode target|framework`, `--spec-only` (solo la especificación Agent Skills, sin el perfil del framework) y `--dry-run` (informativo: siempre termina con código 0).

```bash
./scripts/validate-skills.sh --dry-run
./scripts/validate-skills.sh
./scripts/validate-skills.sh --spec-only
```
