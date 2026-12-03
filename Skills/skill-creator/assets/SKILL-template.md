---
name: <skill-name>
description: >-
  <Qué hace, en tercera persona>. Usar cuando <señales y palabras clave
  concretas>. No usar para <casos cercanos>.
license: Apache-2.0
metadata:
  author: <equipo-o-org>
  version: "1.0.0"
  owner: <responsable>
  skill_type: capability_uplift
  scope: "root"
  risk_level: low
  review_by: "YYYY-MM-DD"
  sunset_at: "YYYY-MM-DD"
---

<!--
Plantilla canónica de SKILL.md (única fuente; el resto de la documentación enlaza aquí).
Valores permitidos de `metadata` (todos cadenas; sin listas ni mapas):
- skill_type: `capability_uplift` (capacidad técnica temporal; `sunset_at` recomendado) o `encoded_preference` (preferencia estable de equipo).
- risk_level: `low`, `medium` o `high`.
- scope: tokens separados por espacio, p. ej. `"root"` o `"example"`.
- review_by / sunset_at: fecha `YYYY-MM-DD` futura; `review_by` es obligatoria en toda skill y `sunset_at` es opcional (quitar la línea si no aplica).
- Retiradas: `auto_invoke` (usar `description`) y `allowed_tools` (usar `allowed-tools` de primer nivel solo si hace falta preaprobación).
Fórmula de `description` (<= 1024 caracteres): frase 1 = qué hace (tercera persona); frase 2 = «Usar cuando…» con señales concretas; frase 3 opcional = «No usar para…».
Restricciones de `name` y presupuesto del cuerpo: ver START-UP.md (FASE 4).
Elimina este comentario al crear la skill.
-->

# <skill-name>

## Controlador

Aplicar `docs/programmatic-workflow.md` y el preflight de `docs/repository-targeting.md`
antes de leer o modificar el repositorio.

1. **DISCOVER:** resolver repositorio, alcance y skill aplicable.
2. **RETRIEVE:** ejecutar `scripts/adapters/search_docs.sh` o el adaptador real declarado por el proyecto antes de generar cuando la tarea dependa de contexto externo o del proyecto. Si no existe adaptador, declarar el bloqueo.
3. **PLAN:** separar hechos, supuestos verificables, cambios y aceptación.
4. **GENERATE:** adaptar al stack real; no inventar APIs, schemas, comandos ni archivos.
5. **VALIDATE:** ejecutar `scripts/adapters/validate.sh` o el adaptador real declarado por el proyecto antes de mostrar o entregar el resultado.
6. **REPAIR:** corregir solo errores observables, con un máximo de 3 intentos salvo que el proyecto defina otro `N`.
7. **VERIFY:** ejecutar `scripts/adapters/verify.sh` o el adaptador real declarado por el proyecto de forma final e independiente y revisar evidencia.

## Cuando usar

- <caso 1>
- <caso 2>

## Explicación para usuarios nuevos

Esta skill es de tipo `<capability_uplift|encoded_preference>`.
Explica brevemente por que ese tipo aplica y si debe caducar o mantenerse.

## Cuando NO usar

- <caso fuera de alcance>

## Reglas criticas

- <regla 1>
- <regla 2>

## Checklist rápido

- [ ] <control 1>
- [ ] <control 2>

## Comandos

```bash
# Reemplaza este bloque por comandos reales y verificables del repo objetivo.
# Ejemplo minimo:
# ./scripts/validate-skills.sh --dry-run
# ./scripts/validate-skills.sh
```
