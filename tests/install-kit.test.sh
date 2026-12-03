#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
INSTALLER_SOURCE="$REPO_ROOT/scripts/install-kit.sh"

TESTS_RUN=0
TESTS_FAILED=0
SCRATCH_DIRS=()

fail() {
  printf '[FAIL] %s\n' "$1"
  TESTS_FAILED=$((TESTS_FAILED + 1))
}

assert_status() {
  [[ "$1" -eq "$2" ]] || fail "Status esperado=$2 actual=$1"
}

assert_contains() {
  grep -Fq -- "$2" "$1" || fail "No se encontro texto esperado: $2"
}

assert_exists() {
  [[ -e "$1" ]] || fail "Deberia existir: $1"
}

assert_missing() {
  [[ ! -e "$1" ]] || fail "No deberia existir: $1"
}

new_scratch() {
  local dir
  dir="$(mktemp -d)"
  SCRATCH_DIRS+=("$dir")
  printf '%s' "$dir"
}

# Construye un kit minimo con la estructura de distribucion.
create_kit() {
  local kit="$1"
  mkdir -p "$kit/scripts/adapters" "$kit/scripts/hooks" "$kit/docs" \
    "$kit/templates/workflows" "$kit/Skills/core-a/assets" \
    "$kit/Skills/core-b" "$kit/Skills/examples/react/ejemplo-uno" \
    "$kit/tests" "$kit/odd"
  cp "$INSTALLER_SOURCE" "$kit/scripts/install-kit.sh"
  chmod +x "$kit/scripts/install-kit.sh"
  printf '#!/usr/bin/env bash\n' > "$kit/scripts/adapters/lib.sh"
  printf '#!/usr/bin/env bash\n' > "$kit/scripts/hooks/pre-commit"
  printf '# start\n' > "$kit/START-UP.md"
  printf '# migracion\n' > "$kit/MIGRACION.md"
  printf '# doc\n' > "$kit/docs/guia.md"
  printf '# plantilla\n' > "$kit/templates/AGENTS.md"
  printf 'name: agents-docs\n' > "$kit/templates/workflows/agents-docs.yml"
  printf -- '---\nname: core-a\n---\n' > "$kit/Skills/core-a/SKILL.md"
  printf 'plantilla\n' > "$kit/Skills/core-a/assets/t.md"
  printf -- '---\nname: core-b\n---\n' > "$kit/Skills/core-b/SKILL.md"
  printf -- '---\nname: ejemplo-uno\n---\n' > "$kit/Skills/examples/react/ejemplo-uno/SKILL.md"
  printf '# redirect plano\n' > "$kit/Skills/core-a.md"
  printf '# framework agents\n' > "$kit/AGENTS.md"
  printf '# framework readme\n' > "$kit/README.md"
  printf '# framework claude\n' > "$kit/CLAUDE.md"
  printf 'x\n' > "$kit/tests/t.test.sh"
  printf '# odd\n' > "$kit/odd/nota.md"
}

run_installer() {
  local kit="$1" out="$2"
  shift 2
  local status=0
  "$kit/scripts/install-kit.sh" "$@" > "$out" 2>&1 || status=$?
  printf '%s' "$status"
}

test_copies_kit_files_and_skills_in_both_paths_by_default() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target"

  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0

  assert_exists "$target/START-UP.md"
  assert_exists "$target/MIGRACION.md"
  assert_exists "$target/docs/guia.md"
  assert_exists "$target/templates/AGENTS.md"
  assert_exists "$target/scripts/install-kit.sh"
  assert_exists "$target/scripts/adapters/lib.sh"
  assert_exists "$target/scripts/hooks/pre-commit"
  assert_exists "$target/Skills/core-a/SKILL.md"
  assert_exists "$target/Skills/examples/react/ejemplo-uno/SKILL.md"
  assert_exists "$target/.github/workflows/agents-docs.yml"

  # Sin flags: ambas rutas de descubrimiento, con el directorio completo.
  assert_exists "$target/.agents/skills/core-a/SKILL.md"
  assert_exists "$target/.agents/skills/core-a/assets/t.md"
  assert_exists "$target/.agents/skills/core-b/SKILL.md"
  assert_exists "$target/.claude/skills/core-a/SKILL.md"
  assert_exists "$target/.claude/skills/core-b/SKILL.md"
  assert_contains "$out" 'Resumen:'
}

test_never_installs_examples_or_flat_files_in_discovery_paths() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target"

  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0

  assert_missing "$target/.agents/skills/examples"
  assert_missing "$target/.claude/skills/examples"
  assert_missing "$target/.agents/skills/ejemplo-uno"
  assert_missing "$target/.claude/skills/ejemplo-uno"
  assert_missing "$target/.agents/skills/core-a.md"
  assert_missing "$target/.claude/skills/core-a.md"
  if find "$target/.agents" "$target/.claude" -name '*.md' -not -name SKILL.md -not -path '*/assets/*' | grep -q .; then
    fail "Hay archivos planos instalados en rutas de descubrimiento"
  fi
}

test_never_copies_framework_files() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target"

  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0

  assert_missing "$target/AGENTS.md"
  assert_missing "$target/README.md"
  assert_missing "$target/CLAUDE.md"
  assert_missing "$target/tests"
  assert_missing "$target/odd"
}

test_agents_flag_only() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target"

  status="$(run_installer "$kit" "$out" --agents "$target")"
  assert_status "$status" 0
  assert_exists "$target/.agents/skills/core-a/SKILL.md"
  assert_missing "$target/.claude"
}

test_claude_flag_only() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target"

  status="$(run_installer "$kit" "$out" --claude "$target")"
  assert_status "$status" 0
  assert_exists "$target/.claude/skills/core-a/SKILL.md"
  assert_missing "$target/.agents"
}

test_never_overwrites_and_reports_conflicts() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target/docs"
  printf 'contenido propio\n' > "$target/docs/guia.md"

  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0

  if [[ "$(cat "$target/docs/guia.md")" != 'contenido propio' ]]; then
    fail "Se sobrescribio un archivo existente"
  fi
  assert_contains "$out" "conflicto: $target/docs/guia.md (existe; no se sobrescribe) — revisar con: diff -u $kit/docs/guia.md $target/docs/guia.md"
  assert_contains "$out" '1 conflicto(s)'
  # El resto se instala igual.
  assert_exists "$target/START-UP.md"
}

test_rerun_is_idempotent_without_conflicts() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target"

  run_installer "$kit" "$out" "$target" > /dev/null
  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0
  assert_contains "$out" '0 conflicto(s)'
}

test_dry_run_writes_nothing() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"; mkdir -p "$target"

  status="$(run_installer "$kit" "$out" --dry-run "$target")"
  assert_status "$status" 0
  if [[ -n "$(find "$target" -mindepth 1 | head -n 1)" ]]; then
    fail "--dry-run escribio archivos"
  fi
  assert_contains "$out" 'dry-run'
}

test_usage_errors_exit_one() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit out status
  base="$(new_scratch)"; kit="$base/kit"; out="$base/out.log"
  create_kit "$kit"

  status="$(run_installer "$kit" "$out")"
  assert_status "$status" 1
  assert_contains "$out" 'Uso:'

  status="$(run_installer "$kit" "$out" --nope "$base")"
  assert_status "$status" 1

  status="$(run_installer "$kit" "$out" "$base/no-existe")"
  assert_status "$status" 1

  status="$(run_installer "$kit" "$out" --help)"
  assert_status "$status" 0
  assert_contains "$out" 'Uso:'
}

# Un symlink al propio kit no debe esquivar la guarda de destino.
test_symlink_to_kit_is_rejected() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit out status
  base="$(new_scratch)"; kit="$base/kit"; out="$base/out.log"
  create_kit "$kit"
  ln -s "$kit" "$base/enlace-al-kit"

  status="$(run_installer "$kit" "$out" "$base/enlace-al-kit")"
  assert_status "$status" 1
  assert_missing "$kit/.agents"
  assert_missing "$kit/.claude"
  assert_missing "$kit/.github"
}

test_target_inside_kit_is_rejected() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit out status
  base="$(new_scratch)"; kit="$base/kit"; out="$base/out.log"
  create_kit "$kit"
  mkdir -p "$kit/sub"

  status="$(run_installer "$kit" "$out" "$kit/sub")"
  assert_status "$status" 1
  assert_contains "$out" 'dentro del propio kit'
  assert_missing "$kit/sub/docs"
}

test_file_in_place_of_kit_dir_is_a_conflict() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"
  mkdir -p "$target"
  printf 'no es carpeta\n' > "$target/docs"

  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0
  assert_contains "$out" "conflicto: $target/docs/guia.md"
  assert_contains "$out" '1 conflicto(s)'
  assert_exists "$target/templates/AGENTS.md"
  assert_exists "$target/.agents/skills/core-a/SKILL.md"
  [[ "$(cat "$target/docs")" == 'no es carpeta' ]] || fail 'El archivo docs del destino cambio'
}

test_symlinked_dir_outside_target_is_a_conflict() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target outside out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; outside="$base/fuera"; out="$base/out.log"
  create_kit "$kit"
  mkdir -p "$target" "$outside"
  ln -s "$outside" "$target/docs"

  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0
  assert_contains "$out" "conflicto: $target/docs/guia.md"
  assert_missing "$outside/guia.md"
}

test_symlink_inside_target_is_still_followed() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base kit target out status
  base="$(new_scratch)"; kit="$base/kit"; target="$base/target"; out="$base/out.log"
  create_kit "$kit"
  mkdir -p "$target/.agents/skills" "$target/.claude"
  ln -s ../.agents/skills "$target/.claude/skills"

  status="$(run_installer "$kit" "$out" "$target")"
  assert_status "$status" 0
  assert_contains "$out" '0 conflicto(s)'
  assert_exists "$target/.agents/skills/core-a/SKILL.md"
}

# Regresion de la sonda 1 de la auditoria: el destino instalado debe validar.
test_end_to_end_target_validates() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base target out status
  base="$(new_scratch)"; target="$base/target"; out="$base/out.log"
  mkdir -p "$target"

  "$REPO_ROOT/scripts/install-kit.sh" "$target" > "$base/install.log" 2>&1 || fail "La instalacion real fallo"
  printf '# AGENTS\n\nProyecto de prueba.\n' > "$target/AGENTS.md"

  status=0
  (cd "$target" && ./scripts/validate-skills.sh --mode target) > "$out" 2>&1 || status=$?
  if [[ "$status" -ne 0 ]]; then
    fail "validate-skills.sh --mode target fallo en el destino (ver $out)"
    sed 's/^/    /' "$out"
  fi

  status=0
  (cd "$target" && ./scripts/check-doc-refs.sh) > "$out" 2>&1 || status=$?
  if [[ "$status" -ne 0 ]]; then
    fail "check-doc-refs.sh fallo en el destino (ver $out)"
    sed 's/^/    /' "$out"
  fi
}

main() {
  test_copies_kit_files_and_skills_in_both_paths_by_default
  test_never_installs_examples_or_flat_files_in_discovery_paths
  test_never_copies_framework_files
  test_agents_flag_only
  test_claude_flag_only
  test_never_overwrites_and_reports_conflicts
  test_rerun_is_idempotent_without_conflicts
  test_dry_run_writes_nothing
  test_usage_errors_exit_one
  test_symlink_to_kit_is_rejected
  test_target_inside_kit_is_rejected
  test_file_in_place_of_kit_dir_is_a_conflict
  test_symlinked_dir_outside_target_is_a_conflict
  test_symlink_inside_target_is_still_followed
  test_end_to_end_target_validates

  rm -rf "${SCRATCH_DIRS[@]}"

  if [[ "$TESTS_FAILED" -gt 0 ]]; then
    printf '\nResultado: %s test(s), %s fallo(s)\n' "$TESTS_RUN" "$TESTS_FAILED"
    exit 1
  fi
  printf 'Resultado: %s test(s), 0 fallo(s)\n' "$TESTS_RUN"
}

main "$@"
