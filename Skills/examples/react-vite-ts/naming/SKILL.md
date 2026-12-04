---
name: naming
description: >-
  Define las convenciones para nombrar variables, funciones, tipos y helpers
  en TypeScript/React. Usar cuando se nombren variables, funciones o tipos, o
  al escribir o revisar código nuevo.
license: Apache-2.0
metadata:
  author: ignadev
  version: "1.1.0"
  owner: repo-maintainers
  skill_type: encoded_preference
  scope: "example"
  risk_level: low
  review_by: "2027-06-30"
---

# naming

## Activation Contract

Usar al escribir, modificar o revisar código TypeScript/React. Aplica a variables, parámetros, funciones, tipos, interfaces, stores, handlers y helpers.

No usar para copy visible al usuario; eso vive en `copy.ts` o en la skill especifica del flujo.

## Hard Rules

1. **Prohibidas variables de una sola letra**: no usar `p`, `e`, `i`, `x`, `r`, `s`, `d` ni similares.
2. **Excepción minima**: se permite una sola letra unicamente en callbacks matemáticos triviales o indices ultra-locales donde el significado sea universal y no afecte legibilidad. Si hay duda, NO es excepción.
3. **Nombres por concepto, no por tipo técnico**: preferir `item`, `category`, `response`, `validationError` antes que `obj`, `data`, `value` cuando el dominio es conocido.
4. **Handlers describen intención**: `handleSubmit`, `handleDeleteItem`, `goToEdit`, no `handleClick` si hay mas de una acción posible.
5. **Booleans con pregunta clara**: `isLoading`, `hasError`, `canSubmit`, `shouldRetry`.
6. **Colecciones en plural**: `items`, `categories`, `fieldErrors`; elemento iterado con nombre completo: `item`, `category`, `fieldError`.
7. **Sin abreviaturas crípticas**: no `cfg`, `res`, `err`, `tmp`, salvo APIs externas ya nombradas asi y con scope mínimo.

## Decision Gates

| Caso | Nombre correcto |
| --- | --- |
| `.map(x => ...)` | `.map(item => ...)` |
| `catch (e)` | `catch (error)` |
| `const res = await fetch(...)` | `const response = await fetch(...)` |
| `const d = validate(...)` | `const validation = validate(...)` |
| `items.map(i => ...)` con dominio conocido | `items.map(item => ...)` |

## Execution Steps

1. Antes de editar, identificar el concepto de dominio detrás de cada dato.
2. Nombrar primero por intención; recién después optimizar longitud si sigue siendo claro.
3. Al revisar código, buscar callbacks y `catch` con variables de una letra.
4. Reemplazar nombres genéricos cuando el archivo ya revela el dominio.
5. Si un nombre largo se repite demasiado, extraer helper con nombre claro en vez de abreviar.

## Output Contract

Al cerrar una tarea de código, reportar si se ajustaron nombres relevantes o si no aplicaba. Si se deja una excepción de una letra, justificarla explícitamente.

## References

- `AGENTS.md` del proyecto objetivo — filosofía de código sin magia y decisiones con por que técnico.
- `Skills/examples/react-vite-ts/README.md` — origen y alcance de estos ejemplos.
