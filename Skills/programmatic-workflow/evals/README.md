# Evals de programmatic-workflow

Evals mínimos de la skill, en el formato de [agentskills.io](https://agentskills.io/skill-creation/evaluating-skills).

- `evals.json`: casos de salida (`prompt`, `expected_output`, `assertions`).
- `eval_queries.json`: consultas de activación (`should_trigger` verdadero o falso; las negativas son casos cercanos).

## Cómo ejecutarlos

Este repositorio no incluye un runner de evals: no hay un comando para ejecutarlos automáticamente. El proceso es manual o con la herramienta que el equipo elija:

1. Para cada caso de `evals.json`, ejecutar el `prompt` dos veces en contextos limpios: con la skill instalada y sin ella (o con la versión anterior).
2. Repetir cada ejecución 3 veces y calificar cada `assertions` como PASS o FAIL con evidencia concreta.
3. Para `eval_queries.json`, lanzar cada consulta 3 veces con la skill instalada y calcular la tasa de activación; umbral sugerido de 0,5 (activa si la tasa es >= 0,5).
4. Comparar la tasa de acierto con y sin la skill antes de aceptarla; descartar las aserciones que pasan siempre en ambas configuraciones.
