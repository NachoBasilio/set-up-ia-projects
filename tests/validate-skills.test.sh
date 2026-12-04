#!/usr/bin/env bash

# shellcheck disable=SC2016  # los backticks literales en fixtures markdown son intencionales
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
VALIDATOR_SCRIPT="${VALIDATOR_SCRIPT:-$(cd "$SCRIPT_DIR/.." && pwd)/scripts/validate-skills.sh}"

TESTS_RUN=0
TESTS_FAILED=0
REPO=""
OUT=""

assert_contains() {
  local file="$1"
  local expected="$2"
  if ! grep -Fq -- "$expected" "$file"; then
    printf '[FAIL] No se encontro texto esperado: %s\n' "$expected"
    TESTS_FAILED=$((TESTS_FAILED + 1))
  fi
}

assert_not_contains() {
  local file="$1"
  local expected="$2"
  if grep -Fq -- "$expected" "$file"; then
    printf '[FAIL] Se encontro texto inesperado: %s\n' "$expected"
    TESTS_FAILED=$((TESTS_FAILED + 1))
  fi
}

assert_status() {
  local actual="$1"
  local expected="$2"
  if [[ "$actual" -ne "$expected" ]]; then
    printf '[FAIL] Status esperado=%s actual=%s\n' "$expected" "$actual"
    TESTS_FAILED=$((TESTS_FAILED + 1))
  fi
}

# Frontmatter canonico C1. Uso: valid_skill NOMBRE [TIPO] [SCOPE] [DESCRIPCION]
valid_skill() {
  local name="$1" type="${2:-encoded_preference}" scope="${3:-root}"
  local desc="${4:-Hace algo concreto. Usar cuando el usuario pida algo concreto. No usar para otros casos.}"
  cat <<SKILL
---
name: $name
description: $desc
license: Apache-2.0
metadata:
  author: qa
  version: "1.0.0"
  owner: core
  skill_type: $type
  scope: "$scope"
  risk_level: low
  review_by: "2030-01-01"
---

# $name
SKILL
}

add_evals() {
  mkdir -p "$1/evals"
  printf '{"evals": []}\n' > "$1/evals/evals.json"
}

create_base_repo() {
  local repo_dir="$1"

  mkdir -p "$repo_dir/Skills/skill-uno" "$repo_dir/Skills/skill-dos"
  printf '# AGENTS\n' > "$repo_dir/AGENTS.md"
  printf '# README\n\ncapability_uplift\nencoded_preference\n' > "$repo_dir/README.md"
  printf '# START-UP\n' > "$repo_dir/START-UP.md"
  printf '# MIGRACION\n' > "$repo_dir/MIGRACION.md"
  mkdir -p "$repo_dir/docs"
  printf '# targeting\n' > "$repo_dir/docs/repository-targeting.md"
  printf '# workflow\n' > "$repo_dir/docs/programmatic-workflow.md"

  valid_skill skill-uno encoded_preference > "$repo_dir/Skills/skill-uno/SKILL.md"
  valid_skill skill-dos capability_uplift > "$repo_dir/Skills/skill-dos/SKILL.md"
  add_evals "$repo_dir/Skills/skill-uno"
  add_evals "$repo_dir/Skills/skill-dos"
}

begin_test() {
  TESTS_RUN=$((TESTS_RUN + 1))
  REPO="$(mktemp -d)"
  OUT="$REPO/out.log"
  create_base_repo "$REPO"
}

end_test() {
  rm -rf "$REPO"
}

run_validator() {
  set +e
  VALIDATE_SKILLS_ROOT_DIR="$REPO" "$VALIDATOR_SCRIPT" "$@" > "$OUT" 2>&1
  local status=$?
  set -e
  printf '%s' "$status"
}

# ---------------------------------------------------------------- comportamiento existente

test_happy_path() {
  begin_test
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'Resumen: 0 error(es), 0 warning(s)'
  end_test
}

test_missing_frontmatter_start_delimiter() {
  begin_test
  printf 'name: skill-uno\ndescription: sin delimitador inicial\n---\n' > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'falta frontmatter YAML inicial (debe empezar con ---)'
  end_test
}

test_missing_frontmatter_closing_delimiter() {
  begin_test
  printf -- '---\nname: skill-uno\ndescription: sin cierre\nmetadata:\n  author: qa\n' > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'frontmatter YAML corrupto o sin cierre ---'
  end_test
}

test_body_metadata_does_not_bypass_frontmatter_validation() {
  begin_test
  valid_skill skill-uno | grep -v 'skill_type:' > "$REPO/Skills/skill-uno/SKILL.md"
  printf '\nskill_type: encoded_preference\n' >> "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'falta metadata.skill_type'
  end_test
}

test_excluded_directories_are_not_scanned() {
  begin_test
  mkdir -p "$REPO/node_modules/pkg" "$REPO/.git/hooks" "$REPO/dist/docs"
  printf 'skills/rompe-si-se-escanea\n' > "$REPO/node_modules/pkg/README.md"
  printf 'skills/rompe-si-se-escanea\n' > "$REPO/.git/hooks/README.md"
  printf 'skills/rompe-si-se-escanea\n' > "$REPO/dist/docs/README.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'contiene referencia en minuscula a skills/'
  end_test
}

test_dry_run_reports_errors_but_exits_zero() {
  begin_test
  valid_skill skill-uno | grep -v 'skill_type:' > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --dry-run)"
  assert_status "$status" 0
  assert_contains "$OUT" 'falta metadata.skill_type'
  assert_contains "$OUT" 'error(es)'
  assert_contains "$OUT" 'Dry-run: ejecucion informativa, exit 0 aunque haya errores'
  assert_not_contains "$OUT" 'sin cambios'
  end_test
}

test_normal_mode_still_blocks_on_errors() {
  begin_test
  valid_skill skill-uno | grep -v 'skill_type:' > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'falta metadata.skill_type'
  assert_not_contains "$OUT" 'Dry-run'
  end_test
}

test_invalid_name_format() {
  begin_test
  valid_skill Skill_Uno_Invalido > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'name '\''Skill_Uno_Invalido'\'' invalido'
  end_test
}

test_oversized_description() {
  begin_test
  valid_skill skill-uno encoded_preference root "$(printf 'a%.0s' $(seq 1 1030))" > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'excede 1024 caracteres'
  end_test
}

test_valid_name_and_boundary_description_pass() {
  begin_test
  mv "$REPO/Skills/skill-uno" "$REPO/Skills/skill-uno-v2"
  valid_skill skill-uno-v2 encoded_preference root "$(printf 'a%.0s' $(seq 1 1024))" > "$REPO/Skills/skill-uno-v2/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'invalido'
  assert_not_contains "$OUT" 'excede 1024 caracteres'
  end_test
}

# ---------------------------------------------------------------- C2 / C1 nuevos

# Probe 2: comentario YAML en linea en una linea de valor.
test_inline_comment_on_value_is_ignored() {
  begin_test
  sed -i 's/^  skill_type: .*/  skill_type: capability_uplift # capability_uplift|encoded_preference/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'skill_type invalido'
  end_test
}

# Probe 3: archivo que antes pasaba con exit 0 y debe fallar.
test_probe3_invalid_file_fails() {
  begin_test
  mkdir -p "$REPO/Skills/dir-distinto"
  cat > "$REPO/Skills/dir-distinto/SKILL.md" <<'SKILL'
---
name: -other--name-
description: algo
license: whatever
scope:
auto_invoke:
allowed_tools:
risk_level: banana
review_by: "not-a-date"
---
SKILL
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" "name '-other--name-' invalido"
  assert_contains "$OUT" "clave top-level 'risk_level' no permitida"
  assert_contains "$OUT" "clave top-level 'scope' no permitida"
  assert_contains "$OUT" "falta metadata.skill_type"
  end_test
}

test_name_must_match_directory() {
  begin_test
  valid_skill otro-nombre > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" "name 'otro-nombre' no coincide con el directorio padre 'skill-uno'"
  end_test
}

test_name_rejects_edge_and_double_hyphens() {
  begin_test
  mkdir -p "$REPO/Skills/-x" "$REPO/Skills/a--b"
  valid_skill -x > "$REPO/Skills/-x/SKILL.md"
  valid_skill a--b > "$REPO/Skills/a--b/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" "name '-x' invalido"
  assert_contains "$OUT" "name 'a--b' invalido"
  end_test
}

test_metadata_enums_and_dates() {
  begin_test
  sed -i 's/^  risk_level: .*/  risk_level: banana/; s/^  review_by: .*/  review_by: "not-a-date"/; s/^  skill_type: .*/  skill_type: otro/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'risk_level invalido (banana)'
  assert_contains "$OUT" 'skill_type invalido (otro)'
  assert_contains "$OUT" 'metadata.review_by invalido (not-a-date)'
  end_test
}

test_sunset_at_optional_but_validated() {
  begin_test
  sed -i 's/^  review_by: .*/&\n  sunset_at: "2031-13-40x"/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'metadata.sunset_at invalido'
  sed -i 's/sunset_at: .*/sunset_at: "2031-01-01"/' "$REPO/Skills/skill-uno/SKILL.md"
  status="$(run_validator)"
  assert_status "$status" 0
  end_test
}

# Probe 4: skill minima valida segun la spec.
test_probe4_minimal_spec_skill() {
  begin_test
  cat > "$REPO/Skills/skill-uno/SKILL.md" <<'SKILL'
---
name: skill-uno
description: Skill minima.
allowed-tools: Read Bash
---
SKILL
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 0
  assert_contains "$OUT" 'declara allowed-tools; requiere revision humana'

  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'falta metadata.author'
  assert_contains "$OUT" 'falta metadata.risk_level'
  assert_not_contains "$OUT" 'falta license'
  assert_not_contains "$OUT" 'falta name'
  assert_not_contains "$OUT" 'falta description'
  end_test
}

test_spec_only_still_checks_spec_layer() {
  begin_test
  printf -- '---\nname: skill-uno\ndescription: ok\ncustom: x\n---\n' > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" "clave top-level 'custom' no permitida"
  end_test
}

test_compatibility_length_limit() {
  begin_test
  printf -- '---\nname: skill-uno\ndescription: ok\ncompatibility: %s\n---\n' "$(printf 'c%.0s' $(seq 1 501))" > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" 'compatibility excede 500 caracteres'
  end_test
}

test_block_scalars_and_quotes_parse() {
  begin_test
  cat > "$REPO/Skills/skill-uno/SKILL.md" <<'SKILL'
---
name: "skill-uno"
description: >-
  Hace algo concreto en varias lineas.
  Usar cuando pase algo.

  No usar para otra cosa.
license: 'Apache-2.0'
metadata:
  author: "qa # no es comentario"
  version: '1.0.0'
  owner: core
  skill_type: encoded_preference
  scope: "root"
  risk_level: low
  review_by: "2030-01-01"
  notes: |
    texto literal
    en bloque
---
SKILL
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'Resumen: 0 error(es), 0 warning(s)'

  printf -- '---\nname: skill-uno\ndescription: |\n  texto\n  literal\n---\n' > "$REPO/Skills/skill-uno/SKILL.md"
  status="$(run_validator --spec-only)"
  assert_status "$status" 0
  end_test
}

test_empty_description_block_fails() {
  begin_test
  printf -- '---\nname: skill-uno\ndescription: >-\nlicense: x\n---\n' > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" 'description vacia'
  end_test
}

test_metadata_list_value_is_error() {
  begin_test
  sed -i 's/^  scope: .*/  scope:\n    - root/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" 'metadata.scope debe ser una cadena'
  end_test
}

test_metadata_compact_list_is_error() {
  begin_test
  sed -i 's/^  owner: core/  owner:\n  - core/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" 'metadata.owner debe ser una cadena'
  end_test
}

test_metadata_map_and_flow_list_are_errors() {
  begin_test
  sed -i 's/^  scope: .*/  scope: [root, other]\n  extra:\n    k: v/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --spec-only)"
  assert_status "$status" 1
  assert_contains "$OUT" 'metadata.scope debe ser una cadena'
  assert_contains "$OUT" 'metadata.extra debe ser una cadena'
  end_test
}

test_retired_keys_are_errors_with_hint() {
  begin_test
  sed -i 's/^  owner: core/&\n  auto_invoke: "run uno"\n  allowed_tools: "Read"/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'metadata.auto_invoke esta retirado'
  assert_contains "$OUT" 'metadata.allowed_tools esta retirado'
  assert_contains "$OUT" 'allowed-tools'

  status="$(run_validator --spec-only)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'esta retirado'
  end_test
}

test_unknown_extra_metadata_key_is_allowed() {
  begin_test
  sed -i 's/^  owner: core/&\n  custom_key: "valor"/' "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  end_test
}

# Probe 5: referencias legitimas a rutas con skills/.
test_probe5_agent_skill_paths_are_not_flagged() {
  begin_test
  cat > "$REPO/CONTRIBUTING.md" <<'DOC'
Instalar en `.claude/skills/` o `.agents/skills/`.
Tambien .github/skills/ .gemini/skills/ .opencode/skills/ .cursor/skills/ .codex/skills/
Ver https://github.com/anthropics/skills/tree/main y [skills](https://example.com/skills/x).
Y `Skills/skill-uno/SKILL.md`.
DOC
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'minuscula'
  end_test
}

test_lowercase_root_skills_folder_is_detected() {
  begin_test
  printf 'Ver `skills/skill-uno/SKILL.md`.\n' > "$REPO/a.md"
  printf 'Abrir ./skills/otra\n' > "$REPO/b.md"
  printf 'skills/al-inicio\n' > "$REPO/c.md"
  printf 'La ruta `skills/` en minuscula no existe.\n' > "$REPO/d.md"
  printf 'Evitar `skills/` en minúscula.\n' > "$REPO/e.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'a.md: contiene referencia en minuscula a skills/'
  assert_contains "$OUT" 'b.md: contiene referencia en minuscula a skills/'
  assert_contains "$OUT" 'c.md: contiene referencia en minuscula a skills/'
  assert_not_contains "$OUT" 'd.md: contiene referencia'
  assert_not_contains "$OUT" 'e.md: contiene referencia'
  end_test
}

test_desynced_agents_claude_copies_are_error() {
  begin_test
  mkdir -p "$REPO/.agents/skills/skill-tres" "$REPO/.claude/skills/skill-tres"
  valid_skill skill-tres > "$REPO/.agents/skills/skill-tres/SKILL.md"
  valid_skill skill-tres > "$REPO/.claude/skills/skill-tres/SKILL.md"
  add_evals "$REPO/.agents/skills/skill-tres"
  add_evals "$REPO/.claude/skills/skill-tres"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'desincronizadas'

  printf '\nextra\n' >> "$REPO/.claude/skills/skill-tres/SKILL.md"
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'skill-tres'
  assert_contains "$OUT" 'copias desincronizadas'
  end_test
}

test_default_scan_includes_agents_and_claude_dirs() {
  begin_test
  mkdir -p "$REPO/.claude/skills/skill-cuatro"
  valid_skill nombre-malo > "$REPO/.claude/skills/skill-cuatro/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" '.claude/skills/skill-cuatro/SKILL.md'
  end_test
}

test_skills_dir_limits_scan() {
  begin_test
  mkdir -p "$REPO/otras/skill-x"
  valid_skill skill-x > "$REPO/otras/skill-x/SKILL.md"
  valid_skill nombre-malo > "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator --skills-dir otras)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'nombre-malo'
  assert_contains "$OUT" 'otras/skill-x/SKILL.md'

  status="$(run_validator --skills-dir no-existe)"
  assert_status "$status" 1
  assert_contains "$OUT" 'No existe el directorio de skills'
  end_test
}

test_framework_mode_requires_extra_docs_target_does_not() {
  begin_test
  rm "$REPO/MIGRACION.md" "$REPO/docs/repository-targeting.md"
  local status
  status="$(run_validator --mode framework)"
  assert_status "$status" 1
  assert_contains "$OUT" 'Falta archivo requerido: '"$REPO"'/MIGRACION.md'
  assert_contains "$OUT" 'docs/repository-targeting.md'

  status="$(run_validator --mode target)"
  assert_status "$status" 0
  status="$(run_validator)"
  assert_status "$status" 0
  end_test
}

test_target_mode_requires_agents_md() {
  begin_test
  rm "$REPO/AGENTS.md" "$REPO/README.md" "$REPO/START-UP.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'AGENTS.md'
  assert_not_contains "$OUT" 'README.md'
  end_test
}

test_framework_mode_readme_warnings() {
  begin_test
  printf '# README\n' > "$REPO/README.md"
  local status
  status="$(run_validator --mode framework)"
  assert_status "$status" 0
  assert_contains "$OUT" 'README.md no menciona capability_uplift'
  end_test
}

test_legacy_flat_file_retiro_dates() {
  begin_test
  printf '# Legacy redirect: skill-uno\n\nFuente de verdad actual:\n\n- `Skills/skill-uno/SKILL.md`\n\nRetiro: 2027-03-31\n' > "$REPO/Skills/skill-uno.md"
  local status
  status="$(VALIDATE_TODAY=2027-03-31 run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'archivo legacy vigente hasta 2027-03-31'

  status="$(VALIDATE_TODAY=2027-04-01 run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'archivo legacy vencido (Retiro: 2027-03-31)'
  end_test
}

test_legacy_flat_file_requires_markers_and_retiro() {
  begin_test
  printf '# Legacy redirect: skill-uno\n\nFuente de verdad actual:\n' > "$REPO/Skills/skill-uno.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" "sin linea 'Retiro: YYYY-MM-DD' valida"

  printf '# nada\n' > "$REPO/Skills/skill-uno.md"
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'archivo legacy sin marcador de redirect'
  assert_contains "$OUT" 'archivo legacy sin referencia a fuente de verdad'
  end_test
}

test_review_by_in_past_warns_and_uses_validate_today() {
  begin_test
  local status
  status="$(VALIDATE_TODAY=2030-01-02 run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'metadata.review_by (2030-01-01) ya paso'

  status="$(VALIDATE_TODAY=2030-01-01 run_validator)"
  assert_status "$status" 0
  assert_not_contains "$OUT" 'ya paso'
  end_test
}

test_skill_size_warning() {
  begin_test
  seq 1 520 >> "$REPO/Skills/skill-uno/SKILL.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'SKILL.md excede el presupuesto recomendado'
  assert_contains "$OUT" 'Resumen: 0 error(es), 1 warning(s)'

  valid_skill skill-uno > "$REPO/Skills/skill-uno/SKILL.md"
  printf '%s\n' "$(printf 'x%.0s' $(seq 1 20100))" >> "$REPO/Skills/skill-uno/SKILL.md"
  status="$(run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'SKILL.md excede el presupuesto recomendado'
  end_test
}

test_context_file_size_warning() {
  begin_test
  seq 1 250 >> "$REPO/AGENTS.md"
  printf '%s\n' "$(printf 'x%.0s' $(seq 1 33000))" > "$REPO/CLAUDE.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'AGENTS.md: excede el presupuesto recomendado'
  assert_contains "$OUT" 'CLAUDE.md: excede el presupuesto recomendado'
  end_test
}

test_human_review_flag_warnings() {
  begin_test
  local dir="$REPO/Skills/skill-uno"
  mkdir -p "$dir/scripts"
  printf 'echo hola\n' > "$dir/scripts/run.sh"
  printf '\nUsa curl para descargar.\n' >> "$dir/SKILL.md"
  printf '!`git status`\n' > "$dir/extra.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'la skill incluye scripts/; requiere revision humana'
  assert_contains "$OUT" 'usa curl/wget en'
  assert_contains "$OUT" 'lineas que empiezan con !`'
  end_test
}

test_missing_evals_warning_only_for_non_example_scope() {
  begin_test
  rm -r "$REPO/Skills/skill-uno/evals"
  valid_skill skill-dos capability_uplift example > "$REPO/Skills/skill-dos/SKILL.md"
  rm -r "$REPO/Skills/skill-dos/evals"
  local status
  status="$(run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" 'Skills/skill-uno/SKILL.md: skill no-example sin evals/evals.json'
  assert_not_contains "$OUT" 'Skills/skill-dos/SKILL.md: skill no-example'
  end_test
}

test_warnings_do_not_change_exit_code() {
  begin_test
  rm -r "$REPO/Skills/skill-uno/evals"
  local status
  status="$(VALIDATE_TODAY=2031-01-01 run_validator)"
  assert_status "$status" 0
  assert_contains "$OUT" '3 warning(s)'
  end_test
}

test_git_worktree_uses_tracked_files_only() {
  begin_test
  printf 'skills/trackeado\n' > "$REPO/tracked.md"
  printf 'skills/sin-trackear\n' > "$REPO/untracked.md"
  git -C "$REPO" init -q
  git -C "$REPO" add AGENTS.md Skills tracked.md
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'tracked.md: contiene referencia en minuscula'
  assert_not_contains "$OUT" 'untracked.md'
  end_test
}

test_git_worktree_checks_tracked_non_ascii_names() {
  begin_test
  printf 'skills/con-tilde\n' > "$REPO/guía.md"
  git -C "$REPO" init -q
  git -C "$REPO" add AGENTS.md Skills guía.md
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" 'guía.md: contiene referencia en minuscula'
  end_test
}

test_atl_directory_is_no_longer_special() {
  begin_test
  mkdir -p "$REPO/.atl"
  printf 'skills/en-atl\n' > "$REPO/.atl/notas.md"
  local status
  status="$(run_validator)"
  assert_status "$status" 1
  assert_contains "$OUT" '.atl/notas.md: contiene referencia en minuscula'
  end_test
}

test_usage_errors_and_help() {
  begin_test
  local status
  status="$(run_validator --nope)"
  assert_status "$status" 2
  assert_contains "$OUT" 'Argumento desconocido: --nope'
  status="$(run_validator --mode raro)"
  assert_status "$status" 2
  status="$(run_validator --mode)"
  assert_status "$status" 2
  status="$(run_validator --help)"
  assert_status "$status" 0
  assert_contains "$OUT" '--spec-only'
  assert_contains "$OUT" '--skills-dir'
  assert_contains "$OUT" 'nunca modifica archivos'
  end_test
}

test_validator_does_not_modify_files() {
  begin_test
  valid_skill skill-uno | grep -v 'skill_type:' > "$REPO/Skills/skill-uno/SKILL.md"
  local before after
  before="$(find "$REPO" -type f ! -name out.log -exec cksum {} + | sort)"
  run_validator > /dev/null
  after="$(find "$REPO" -type f ! -name out.log -exec cksum {} + | sort)"
  if [[ "$before" != "$after" ]]; then
    printf '[FAIL] El validador modifico archivos\n'
    TESTS_FAILED=$((TESTS_FAILED + 1))
  fi
  end_test
}

main() {
  test_happy_path
  test_missing_frontmatter_start_delimiter
  test_missing_frontmatter_closing_delimiter
  test_body_metadata_does_not_bypass_frontmatter_validation
  test_excluded_directories_are_not_scanned
  test_dry_run_reports_errors_but_exits_zero
  test_normal_mode_still_blocks_on_errors
  test_invalid_name_format
  test_oversized_description
  test_valid_name_and_boundary_description_pass
  test_inline_comment_on_value_is_ignored
  test_probe3_invalid_file_fails
  test_name_must_match_directory
  test_name_rejects_edge_and_double_hyphens
  test_metadata_enums_and_dates
  test_sunset_at_optional_but_validated
  test_probe4_minimal_spec_skill
  test_spec_only_still_checks_spec_layer
  test_compatibility_length_limit
  test_block_scalars_and_quotes_parse
  test_empty_description_block_fails
  test_metadata_list_value_is_error
  test_metadata_compact_list_is_error
  test_metadata_map_and_flow_list_are_errors
  test_retired_keys_are_errors_with_hint
  test_unknown_extra_metadata_key_is_allowed
  test_probe5_agent_skill_paths_are_not_flagged
  test_lowercase_root_skills_folder_is_detected
  test_desynced_agents_claude_copies_are_error
  test_default_scan_includes_agents_and_claude_dirs
  test_skills_dir_limits_scan
  test_framework_mode_requires_extra_docs_target_does_not
  test_target_mode_requires_agents_md
  test_framework_mode_readme_warnings
  test_legacy_flat_file_retiro_dates
  test_legacy_flat_file_requires_markers_and_retiro
  test_review_by_in_past_warns_and_uses_validate_today
  test_skill_size_warning
  test_context_file_size_warning
  test_human_review_flag_warnings
  test_missing_evals_warning_only_for_non_example_scope
  test_warnings_do_not_change_exit_code
  test_git_worktree_uses_tracked_files_only
  test_git_worktree_checks_tracked_non_ascii_names
  test_atl_directory_is_no_longer_special
  test_usage_errors_and_help
  test_validator_does_not_modify_files

  if [[ "$TESTS_FAILED" -gt 0 ]]; then
    printf '\nResultado: %s test(s), %s fallo(s)\n' "$TESTS_RUN" "$TESTS_FAILED"
    exit 1
  fi

  printf 'Resultado: %s test(s), 0 fallo(s)\n' "$TESTS_RUN"
}

main "$@"
