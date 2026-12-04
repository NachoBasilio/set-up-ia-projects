# AGENTS.md

> PROPUESTA: borrador que una persona del equipo revisa, recorta y aprueba antes de commitear. Reemplaza cada instrucción entre `<…>` con contenido verificado en el repo, o elimina su sección: no dejes encabezados vacíos. Borra también este bloque.
> Solo lo que el agente no puede inferir del código ni encontrar en el `README.md`: sin resumen del repositorio, sin reglas que un linter ya aplica. Idioma del equipo; comandos, rutas e identificadores literales. Sin imports `@` en este archivo.

## Comandos

<Comandos exactos de build, test y lint, uno por línea, tal como los ejecuta el CI. Solo los comprobados; si falta uno, escribe "pendiente de definir".>

## Arquitectura y límites

<Carpetas con su responsabilidad y las dependencias prohibidas entre ellas, con rutas (ej.: `src/domain/` no importa de `src/infra/`). Solo límites que el código no deja evidentes.>

## Convenciones no estándar

<Reglas que se apartan del estándar del lenguaje o framework y que ninguna herramienta hace cumplir.>

## Validación

<Qué comprobar antes de entregar, proporcional al alcance del cambio (ej.: cambio en `docs/` → lint de docs; cambio en un módulo → sus tests). No exigir toda la batería para cualquier cambio.>

## Seguridad

<Restricciones: secretos, producción/billing/deploy (modo manual + checklist), rutas que no se tocan, herramientas que requieren aprobación.>

## Documentación y código

Cuando la documentación del repositorio y el código existente no coincidan, seguir las convenciones del código existente y, en la respuesta final, señalar cada inconsistencia encontrada entre la documentación y el código.

<Si hay una migración intencional, añade la excepción: "El código nuevo usa X aunque el existente use Y". Si no la hay, borra esta línea.>
