# START-UP: Protocolo para agentes

Protocolo de **configuración** (setup): se ejecuta una vez por proyecto para proponer `AGENTS.md`, `CLAUDE.md` y skills. No es el contrato de ejecución por tarea, que vive en [`docs/programmatic-workflow.md`](docs/programmatic-workflow.md).

## Objetivo

Base profesional y GENÉRICA que se adapta al contexto real después del análisis del repo. Criterio anti-ruido: solo reglas de alto valor, cero redundancia.

## Reglas de trabajo

1. **Idioma del equipo** en la documentación (confirmarlo en FASE 2). Comandos, rutas, identificadores y mensajes de error van siempre literales.
2. **"Simple, no fácil"**: evitar atajos frágiles.
3. **No inventar**: derivar reglas del código y la estructura existentes.
4. **No romper**: mantener el comportamiento actual.
5. **Reflejar realidad**: documentación = código real.
6. **Validador obligatorio**: linter o análisis para CUALQUIER lenguaje.
7. **AGENTS.md minimalista**: específico y verificable, sin duplicar README ni docs.
8. **Anti-sobre-instrucción**: cada regla debe reducir decisiones, no abrirlas.
9. **Todo lo generado es una propuesta**: una persona lo revisa y lo aprueba antes de commitear.

## Principio anti-ruido

**Evidencia**: en un estudio controlado con agentes de código (Gloaguen et al., «Evaluating AGENTS.md», arXiv:2602.11988, v3, 2026; repositorios Python), los archivos de contexto no mejoraron de forma significativa la resolución de tareas y aumentaron el costo de inferencia en más de un 20 %; los resúmenes del repositorio no ayudaron y los archivos generados por LLM resultaron redundantes con la documentación existente. Por eso `AGENTS.md` incluye solo lo que el agente no puede inferir del código ni encontrar en el `README.md`.

Posición del framework: `AGENTS.md` es un canal barato para restricciones no inferibles y límites de seguridad, no un multiplicador de resultados. Debe ser mínimo, curado por personas y medido; no se promete mejora de desempeño.

| Por defecto NO agregar | SÍ agregar |
| --- | --- |
| Overview largo si es inferible del repo | Restricciones de alto impacto: seguridad, contratos, compatibilidad |
| Comandos o políticas ya documentadas | Comandos exactos de build, test y lint |
| Procesos completos (referenciar la fuente canónica) | Validación proporcional al alcance del cambio |

**Excepción**: si el repo tiene documentación pobre, ampliar `AGENTS.md` solo con lo mínimo para setup y tests.

## FASE 0: Preflight de repositorio (OBLIGATORIO)

Antes de cualquier lectura, escritura o mutación, aplica [`docs/repository-targeting.md`](docs/repository-targeting.md) y clasifica el trabajo (framework reusable o aplicación). Ante un destino ambiguo, **detente y pregunta**.

## FASE 1: Selección de workflow y descubrimiento de skills

Selecciona la skill por `name` y `description`, carga su `SKILL.md` y confirma si la tarea requiere el [flujo programático](docs/programmatic-workflow.md) (siete etapas, dentro de cada tarea; no es una fase de este protocolo). La skill [`Skills/programmatic-workflow/SKILL.md`](Skills/programmatic-workflow/SKILL.md) lo aplica de forma reusable. Formato abierto vs. reglas propias de este framework: [`docs/agent-skills-guide.md`](docs/agent-skills-guide.md).

### Controlador y adaptadores deterministas

La skill no es una enciclopedia: es un controlador que obliga a seguir un procedimiento verificable. Reglas desde el inicio de cada tarea:

1. **RETRIEVE antes de GENERATE**: busca documentación, código, configuración, schemas y comandos reales cuando la tarea dependa de ellos.
2. **VALIDATE antes de entregar**: ejecuta el lint, parser, schema, typecheck, test o validador que el proyecto realmente provea.
3. **REPAIR solo con evidencia**: corrige el error estructurado observado, registra el intento `n/N` (recomendado `N = 3`) y no reintentes indefinidamente.
4. **VERIFY de forma independiente**: revisa requisitos, diff, paths y criterios de aceptación sin confiar solo en la marca del LLM o de `validate`.
5. **No inventes**: si no existe `search_docs`, `validate` o `verify`, decláralo como `blocked` o limitación del proyecto.

Contratos de los adaptadores: [`docs/deterministic-adapters.md`](docs/deterministic-adapters.md). Medir si la skill mejora resultados: [`docs/evals-and-telemetry.md`](docs/evals-and-telemetry.md).

## FASE 2: Análisis obligatorio

### Preguntas iniciales (OBLIGATORIO)

Confirmar con el usuario:

- **Tipo**: web, API, mobile, desktop, librería, monorepo.
- **Arquitectura**: capas, hexagonal, clean, modular, feature-first.
- **Agentes del equipo** (Claude Code, Codex, Gemini CLI, Copilot, OpenCode, otros): decide los archivos de la FASE 3 y las rutas de skills de la FASE 4.
- **Idioma del equipo** para la documentación.

Si algo no está claro: proponer una hipótesis basada en el repo, marcarla como **"suposición a validar"** y NO cerrar AGENTS/skills sin validación.

### Análisis del repo

- Detectar stack, framework y estructura.
- Revisar configuración real (`package.json`, lint, build) y documentación existente.
- Analizar convenciones de commits (`git log`) e identificar patrones críticos.

**Salida mínima**: mapa de carpetas clave, reglas verificables, lista de skills necesarias.

## FASE 3: Diseño de AGENTS.md

Los borradores parten de [`templates/AGENTS.md`](templates/AGENTS.md) y [`templates/CLAUDE.md`](templates/CLAUDE.md). Son **propuestas que una persona aprueba**: los archivos escritos por desarrolladores superan a los generados por LLM en el estudio citado arriba.

### Estructura

- `AGENTS.md` raíz con reglas globales; `AGENTS.md` por áreas (`src/`, `components/`) si corresponde.
- **Precedencia**: guía más cercana al código manda. Esto describe bien a Copilot y Cursor, pero Codex concatena los archivos de la raíz al directorio de trabajo: verificarlo en FASE 5.
- Si existen `AGENTS.md`, `CLAUDE.md` o skills en el destino, **proponer un diff; nunca sobrescribir**.
- Sin tabla de skills ni "auto-invocación": los clientes ya inyectan el catálogo. Como máximo, una línea que apunte a la carpeta de skills, solo para agentes sin soporte nativo.

### Presupuestos (advertencias, no dogma)

| Archivo | Orientativo | Límite técnico |
| --- | --- | --- |
| `AGENTS.md` / `CLAUDE.md` | ~200 líneas, pocas secciones y reglas, una línea de criterio verificable (Definition of done) | Codex deja de añadir archivos al superar 32 KiB (`project_doc_max_bytes`) |

Ningún estudio valida estos umbrales: el validador solo advierte.

### Interoperabilidad entre agentes

| Agente | Qué crear | Notas |
| --- | --- | --- |
| Todos | `AGENTS.md` (fuente única) | Nunca poner imports `@` dentro de `AGENTS.md`: Codex y Copilot los leerían como texto literal. |
| Claude Code | `CLAUDE.md` con `@AGENTS.md` en la primera línea y debajo solo diferencias propias de Claude | Ver abajo por qué import. |
| Gemini CLI | `context.fileName` apuntando a `AGENTS.md` | No duplicar un `GEMINI.md`. Pendiente de verificar si aplica al producto que usa el equipo (aviso de Antigravity CLI). |
| Copilot | `.github/copilot-instructions.md` solo si el equipo usa superficies que no leen `AGENTS.md` (chat de GitHub.com, Visual Studio, JetBrains, Eclipse, Xcode) | Probar cómo trata `@AGENTS.md` un `CLAUDE.md` en la raíz. |

**Por qué import y no symlink ni prosa**: Claude Code lee `AGENTS.md` de forma nativa solo si no existe `CLAUDE.md`, `.claude/CLAUDE.md` ni `CLAUDE.local.md` (versión desde la que aplica: pendiente de verificar en tu versión). Un `@AGENTS.md` funciona siempre. El symlink falla porque Edit y Write no escriben a través de enlaces y, en Windows, Git puede materializarlo como un archivo de texto de una línea. Un `CLAUDE.md` que pide "lee AGENTS.md" en prosa solo funciona si el modelo decide abrirlo.

### Anti-redundancia checklist

- [ ] Cada regla aporta información que no está en README, docs ni skills.
- [ ] Sin secciones narrativas sin decisión operativa ni encabezados vacíos.
- [ ] Sin listas extensas de herramientas sin condición de uso.
- [ ] Precedencia definida para resolver contradicciones.
- [ ] Incluye la frase de precedencia del código sobre la documentación obsoleta (ya está en la plantilla).

## FASE 4: Diseño de skills

### Estructura y plantilla

- Una carpeta por skill: `<nombre>/SKILL.md` (principal) y, opcionales, `assets/`, `references/`, `scripts/`, `evals/`.
- **Frontmatter, fórmula de `description` y campos obligatorios**: [`Skills/skill-creator/assets/SKILL-template.md`](Skills/skill-creator/assets/SKILL-template.md) es la única plantilla. `scripts/validate-skills.sh` aplica la especificación Agent Skills como errores y el perfil del framework por defecto (`--spec-only` desactiva el perfil).
- Presupuesto de tamaño (advertencia): cuerpo de `SKILL.md` bajo ~500 líneas o ~5000 tokens; lo demás va a `references/`, `scripts/` o `assets/`.
- Las skills que genera un agente son **propuestas**: una persona las cura y se miden con evals antes de aceptarlas (ver Calidad).

### Dónde instalar las skills en el proyecto destino

`Skills/` es la carpeta de distribución del kit. Ningún cliente la descubre por defecto; hay que instalarlas en rutas que sí escanean (documentación de cada cliente a 2 de diciembre de 2026):

| Cliente | Rutas de proyecto |
| --- | --- |
| Claude Code | `.claude/skills/` (no documenta `.agents/skills/`) |
| Codex | `.agents/skills/` |
| Copilot | `.github/skills`, `.claude/skills`, `.agents/skills` |
| Gemini CLI | `.gemini/skills/`, `.agents/skills/` |
| OpenCode | `.opencode/skills`, `.claude/skills`, `.agents/skills` |
| Cursor / Grok Build | `.agents/skills/`, `.cursor/skills/`, `.claude/skills/` (pendiente de verificar en tu versión) |

- **Ninguna ruta única cubre a todos.** Por defecto: `.agents/skills/` como fuente y `.claude/skills/` como copia; `./scripts/install-kit.sh` instala ambas (`--agents` o `--claude` limita a una). Si el equipo solo usa clientes que leen `.claude/skills/`, basta esa.
- Se conserva el nombre de directorio (`name` debe coincidir con él). Una copia desincronizada la reporta el validador ("copias desincronizadas").
- Riesgo abierto: Copilot, OpenCode y Cursor escanean ambas rutas y no está documentado cómo resuelven duplicados; probarlo antes de adoptar la doble ruta.
- `Skills/examples/` queda fuera de las rutas de descubrimiento: son puntos de partida (`scope: "example"`) que se adaptan, no se copian verbatim. Para React + Vite + TypeScript, partir de `Skills/examples/react-vite-ts/`.

### Taxonomía (fuente canónica de este repo)

| Tipo | Contenido | Ciclo de vida |
| --- | --- | --- |
| `capability_uplift` | Capacidades técnicas temporales | `review_by` obligatorio; `sunset_at` recomendado; se retira cuando el modelo base pasa los evals sin la skill |
| `encoded_preference` | Preferencias estables de equipo o producto | No caduca por mejora de modelo; cambia solo si cambia la decisión de negocio |

### Reglas de seguridad

- Prod/billing/deploy: modo manual + checklist.
- `allowed-tools` solo el mínimo necesario y con revisión humana.
- No ejecutar scripts no versionados.
- El validador marca para revisión humana (advertencias): `allowed-tools`, carpeta `scripts/` dentro de una skill, `curl`/`wget` y líneas de inyección de comandos de Claude Code (las que empiezan con un signo de exclamación y un backtick). Recomendado: un `.github/CODEOWNERS` que exija revisión humana sobre `AGENTS.md`, `CLAUDE.md` y las carpetas de skills.

### Calidad

- Casos: happy path, edge, negativo. Métricas: pass rate, tiempo, tokens.
- Skills propias (no `example`): `evals/evals.json`; el validador advierte si falta. Método con línea base sin la skill: [`docs/evals-and-telemetry.md`](docs/evals-and-telemetry.md).
- Re-evaluar en cambios de versión mayor del modelo.

### Skills de referencia

- **skill-creator** ([`Skills/skill-creator/SKILL.md`](Skills/skill-creator/SKILL.md)): crea skills reusables con estructura estándar; evita las triviales o one-off.
- **skill-sync** ([`Skills/skill-sync/SKILL.md`](Skills/skill-sync/SKILL.md)): audita y sincroniza metadata y coherencia entre docs después de crear o modificar skills.

### Compatibilidad legacy

- `Skills/*.md` planos solo como redirect temporal, con una línea `Retiro: YYYY-MM-DD` (hoy `2027-03-31`).
- Si existen ambas versiones, la carpeta `<nombre>/SKILL.md` es la fuente de verdad.
- Las rutas de descubrimiento estándar (`.agents/skills/`, `.claude/skills/`) son válidas; el validador solo penaliza una carpeta `skills/` en minúscula en la raíz.

## FASE 5: Verificación

1. Ejecutar `./scripts/adapters/verify.sh` (metadata de skills + links relativos).
2. Ejecutar `./scripts/check-doc-refs.sh`: enlaces relativos y rutas entre backticks que no existen.
3. El chequeo semántico "código real vs reglas" es juicio humano: listar las discrepancias y preguntar al usuario antes de cambiar reglas.
4. **Qué cargó cada agente** (la combinación de archivos anidados difiere entre implementaciones):

| Agente | Comprobación |
| --- | --- |
| Claude Code | `/memory` (archivos cargados); `/context` (ventana); `/context all` y `/doctor prompt-audit`: pendiente de verificar en tu versión |
| Codex | `codex --ask-for-approval never "Summarize the current instructions."` |
| Gemini CLI | `/memory show` |
| Copilot, OpenCode, Cursor / Grok Build | Sin comando documentado en las notas: preguntar al agente qué instrucciones tiene activas (pendiente de verificar en tu versión) |

## FASE 6: Validación técnica

**Mínimo obligatorio**: lint (ruff, golangci-lint, eslint, flake8, etc.) y typecheck/build según el stack.

**Regla dura**: antes de commitear, correr los validadores del stack activo. Si no existe linter, detenerse y preguntar al usuario: proponer el estándar del stack detectado (ESLint para TS/JS, ruff para Python, golangci-lint para Go) y no instalarlo ni configurarlo sin confirmación explícita.

Validación del setup: `./scripts/validate-skills.sh` (modo `target` por defecto). Hook opcional: `git config core.hooksPath scripts/hooks` activa `scripts/hooks/pre-commit`. El instalador copia el CI de [`templates/workflows/agents-docs.yml`](templates/workflows/agents-docs.yml).

## Entrega esperada

- Propuesta de `AGENTS.md` (desde `templates/AGENTS.md`), por capas y sin contradicciones, en el idioma del equipo.
- Propuesta de `CLAUDE.md` (desde `templates/CLAUDE.md`) y, si aplica, `context.fileName` de Gemini o instrucciones de Copilot.
- Skills adaptadas al proyecto, en las rutas de la FASE 4, como diff cuando ya existan.
- Checklist operativo y resumen: qué, por qué, dónde.
