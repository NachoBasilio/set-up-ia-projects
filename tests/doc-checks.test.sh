#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
REFS_SCRIPT="$REPO_ROOT/scripts/check-doc-refs.sh"
DUP_SCRIPT="$REPO_ROOT/scripts/check-duplication.sh"
HOOK_SCRIPT="$REPO_ROOT/scripts/hooks/pre-commit"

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

assert_not_contains() {
  if grep -Fq -- "$2" "$1"; then fail "Se encontro texto inesperado: $2"; fi
}

new_scratch() {
  local dir
  dir="$(mktemp -d)"
  SCRATCH_DIRS+=("$dir")
  printf '%s' "$dir"
}

# run_script <script> <out> [args...]  -> imprime el status
run_script() {
  local script="$1" out="$2" status=0
  shift 2
  "$script" "$@" > "$out" 2>&1 || status=$?
  printf '%s' "$status"
}

# ---------- check-doc-refs ----------

test_refs_broken_relative_link_fails() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  printf 'Ver [guia](docs/no-existe.md).\n' > "$root/README.md"
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 1
  assert_contains "$out" 'docs/no-existe.md'
  assert_contains "$out" 'README.md'
}

test_refs_good_link_passes() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  mkdir -p "$root/docs"
  printf '# doc\n' > "$root/docs/guia.md"
  printf 'Ver [guia](docs/guia.md#seccion) y [con titulo](docs/guia.md "t").\n' > "$root/README.md"
  printf 'Volver a [inicio](../README.md).\n' > "$root/docs/otra.md"
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_refs_ignores_urls_mailto_and_anchors() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  cat > "$root/README.md" <<'MD'
[web](https://example.com/x) [http](http://example.com/y)
[mail](mailto:alguien@example.com) [ancla](#seccion)
MD
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_refs_missing_inline_code_path_fails() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  # shellcheck disable=SC2016  # backticks literales de Markdown
  printf 'Ejecutar `scripts/fantasma.sh --flag` antes.\n' > "$root/README.md"
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 1
  assert_contains "$out" 'scripts/fantasma.sh'
}

test_refs_existing_inline_code_path_passes() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  mkdir -p "$root/scripts" "$root/docs"
  printf '#!/bin/sh\n' > "$root/scripts/real.sh"
  # shellcheck disable=SC2016  # backticks literales de Markdown
  printf 'Ejecutar `scripts/real.sh --flag`, revisar `docs/` y `docs`.\n' > "$root/README.md"
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_refs_ignores_placeholder_paths() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  cat > "$root/README.md" <<'MD'
`Skills/<nombre>/SKILL.md` `docs/*.md` `tests/{a,b}.sh` `templates/…` `scripts/...`
MD
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_refs_ignores_fenced_code_blocks_and_other_prefixes() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  cat > "$root/README.md" <<'MD'
```bash
`scripts/ejemplo-en-bloque.sh` [x](docs/en-bloque.md)
```

Mencion de `src/otra/ruta.ts` fuera de los prefijos controlados.
MD
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_refs_skips_odd_and_node_modules() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  mkdir -p "$root/odd" "$root/node_modules/x"
  printf '[roto](nada.md)\n' > "$root/odd/nota.md"
  printf '[roto](nada.md)\n' > "$root/node_modules/x/README.md"
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_refs_uses_tracked_files_in_git_repo() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  git -C "$root" init -q
  printf '[roto](nada.md)\n' > "$root/sin-rastrear.md"
  printf '# ok\n' > "$root/rastreado.md"
  git -C "$root" add rastreado.md
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
  git -C "$root" add sin-rastrear.md
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 1
}

test_refs_checks_tracked_non_ascii_names() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  git -C "$root" init -q
  printf '[roto](nada.md)\n' > "$root/guía.md"
  git -C "$root" add guía.md
  status="$(run_script "$REFS_SCRIPT" "$out" "$root")"
  assert_status "$status" 1
  assert_contains "$out" 'guía.md:1'
}

test_refs_help_and_usage() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  status="$(run_script "$REFS_SCRIPT" "$out" --help)"
  assert_status "$status" 0
  assert_contains "$out" 'Uso:'
  status="$(run_script "$REFS_SCRIPT" "$out" "$root/no-existe")"
  assert_status "$status" 1
}

# ---------- check-duplication ----------

write_block() {
  printf 'primera linea del bloque\nsegunda linea del bloque\ntercera linea del bloque\ncuarta linea del bloque\n'
}

test_dup_block_across_two_files_fails() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  { printf '# A\n\n'; write_block; } > "$root/a.md"
  { printf '# B\n\ntexto distinto\n\n'; write_block; } > "$root/b.md"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 1
  assert_contains "$out" 'a.md'
  assert_contains "$out" 'b.md'
}

test_dup_block_within_one_file_passes() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  { write_block; printf 'intermedio\n'; write_block; } > "$root/a.md"
  printf 'otro contenido\n' > "$root/b.md"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_dup_trivial_lines_ignored() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  # shellcheck disable=SC2016  # backticks literales de Markdown
  local trivial='---\n| --- | --- |\n```\n---\n|---|---|\n```\n'
  { printf "# A\n"; printf '%b' "$trivial"; } > "$root/a.md"
  { printf "# B\n"; printf '%b' "$trivial"; } > "$root/b.md"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_dup_blank_lines_and_spacing_are_normalized() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  write_block > "$root/a.md"
  write_block | sed 's/^/   /; s/$/  /' | awk '{print; print ""}' > "$root/b.md"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 1
}

test_dup_min_lines_is_honored() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  write_block > "$root/a.md"
  write_block > "$root/b.md"
  status="$(run_script "$DUP_SCRIPT" "$out" --min-lines 5 "$root")"
  assert_status "$status" 0
  status="$(run_script "$DUP_SCRIPT" "$out" --min-lines 4 "$root")"
  assert_status "$status" 1
  status="$(run_script "$DUP_SCRIPT" "$out" --min-lines 2 "$root")"
  assert_status "$status" 1
}

test_dup_default_threshold_is_four() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  printf 'linea uno distinta\nlinea dos distinta\nlinea tres distinta\n' > "$root/a.md"
  cp "$root/a.md" "$root/b.md"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_dup_excludes_odd_license_and_frontmatter() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  mkdir -p "$root/odd"
  write_block > "$root/a.md"
  write_block > "$root/odd/b.md"
  write_block > "$root/LICENSE"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 0

  # El frontmatter YAML repetido entre skills es plantilla, no duplicacion.
  local fm='---\nname: x\nauthor: equipo\nowner: equipo\nversion: "1.0.0"\n---\n'
  { printf '%b' "$fm"; printf 'cuerpo uno\n'; } > "$root/c.md"
  { printf '%b' "$fm"; printf 'cuerpo dos\n'; } > "$root/d.md"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_dup_excludes_self_contained_examples() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  # Las skills de ejemplo se cargan solas: repetir codigo entre ellas es intencional.
  mkdir -p "$root/Skills/examples/demo/uno" "$root/Skills/examples/demo/dos"
  write_block > "$root/Skills/examples/demo/uno/SKILL.md"
  write_block > "$root/Skills/examples/demo/dos/SKILL.md"
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 0
}

test_dup_checks_tracked_non_ascii_names() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  git -C "$root" init -q
  printf 'uno\ndos\ntres\ncuatro\n' > "$root/sección.md"
  printf 'uno\ndos\ntres\ncuatro\n' > "$root/b.md"
  git -C "$root" add sección.md b.md
  status="$(run_script "$DUP_SCRIPT" "$out" "$root")"
  assert_status "$status" 1
  assert_contains "$out" 'sección.md'
}

test_dup_usage_errors() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local root out status
  root="$(new_scratch)"; out="$root/out.log"
  status="$(run_script "$DUP_SCRIPT" "$out" --help)"
  assert_status "$status" 0
  assert_contains "$out" 'Uso:'
  status="$(run_script "$DUP_SCRIPT" "$out" --min-lines abc "$root")"
  assert_status "$status" 1
  status="$(run_script "$DUP_SCRIPT" "$out" --min-lines 0 "$root")"
  assert_status "$status" 1
}

# ---------- hook pre-commit ----------

make_hook_repo() {
  local repo="$1" validate_status="$2" refs_status="$3"
  mkdir -p "$repo/scripts"
  git -C "$repo" init -q
  printf '#!/usr/bin/env bash\necho "validate: $*"\nexit %s\n' "$validate_status" > "$repo/scripts/validate-skills.sh"
  printf '#!/usr/bin/env bash\necho "refs"\nexit %s\n' "$refs_status" > "$repo/scripts/check-doc-refs.sh"
  chmod +x "$repo/scripts/validate-skills.sh" "$repo/scripts/check-doc-refs.sh"
}

test_hook_runs_both_checks_and_propagates_failure() {
  TESTS_RUN=$((TESTS_RUN + 1))
  local base repo out status
  base="$(new_scratch)"; repo="$base/repo"; out="$base/out.log"

  make_hook_repo "$repo" 0 0
  status=0
  (cd "$repo" && "$HOOK_SCRIPT") > "$out" 2>&1 || status=$?
  assert_status "$status" 0
  assert_contains "$out" 'validate: --mode target'
  assert_contains "$out" 'refs'

  status=0
  (cd "$repo" && SETUP_IA_VALIDATE_MODE=framework "$HOOK_SCRIPT") > "$out" 2>&1 || status=$?
  assert_contains "$out" 'validate: --mode framework'

  make_hook_repo "$repo" 1 0
  status=0
  (cd "$repo" && "$HOOK_SCRIPT") > "$out" 2>&1 || status=$?
  assert_status "$status" 1

  make_hook_repo "$repo" 0 1
  status=0
  (cd "$repo" && "$HOOK_SCRIPT") > "$out" 2>&1 || status=$?
  assert_status "$status" 1
  assert_not_contains "$out" 'validate: --mode framework'
}

main() {
  test_refs_broken_relative_link_fails
  test_refs_good_link_passes
  test_refs_ignores_urls_mailto_and_anchors
  test_refs_missing_inline_code_path_fails
  test_refs_existing_inline_code_path_passes
  test_refs_ignores_placeholder_paths
  test_refs_ignores_fenced_code_blocks_and_other_prefixes
  test_refs_skips_odd_and_node_modules
  test_refs_uses_tracked_files_in_git_repo
  test_refs_checks_tracked_non_ascii_names
  test_refs_help_and_usage
  test_dup_block_across_two_files_fails
  test_dup_block_within_one_file_passes
  test_dup_trivial_lines_ignored
  test_dup_blank_lines_and_spacing_are_normalized
  test_dup_min_lines_is_honored
  test_dup_default_threshold_is_four
  test_dup_excludes_odd_license_and_frontmatter
  test_dup_excludes_self_contained_examples
  test_dup_checks_tracked_non_ascii_names
  test_dup_usage_errors
  test_hook_runs_both_checks_and_propagates_failure

  rm -rf "${SCRATCH_DIRS[@]}"

  if [[ "$TESTS_FAILED" -gt 0 ]]; then
    printf '\nResultado: %s test(s), %s fallo(s)\n' "$TESTS_RUN" "$TESTS_FAILED"
    exit 1
  fi
  printf 'Resultado: %s test(s), 0 fallo(s)\n' "$TESTS_RUN"
}

main "$@"
