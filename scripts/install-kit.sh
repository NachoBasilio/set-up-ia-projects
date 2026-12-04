#!/usr/bin/env bash
#
# Instala el kit en un proyecto destino sin sobrescribir nada.
# Contrato: README.md / START-UP.md (instalacion) y C3 del plan de trabajo.

set -euo pipefail

SRC_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"

DRY_RUN=0
WANT_AGENTS=0
WANT_CLAUDE=0
TARGET=""

copied=0
conflicts=0
unchanged=0

usage() {
  cat <<'USAGE'
Uso: ./scripts/install-kit.sh [--dry-run] [--agents] [--claude] DIRECTORIO_DESTINO

Copia el kit al proyecto destino y no sobrescribe archivos existentes.
Tampoco escribe a traves de un archivo o de un enlace que apunte fuera del
destino: lo informa como conflicto. El destino no puede estar dentro del kit.

Opciones:
  --dry-run   Muestra lo que haria sin escribir nada.
  --agents    Instala las skills en DESTINO/.agents/skills/<nombre>/.
  --claude    Instala las skills en DESTINO/.claude/skills/<nombre>/.
              Sin --agents ni --claude se instalan en ambas rutas.
  -h, --help  Muestra esta ayuda.

Copia: START-UP.md, MIGRACION.md, docs/, templates/, scripts/ y Skills/, mas
templates/workflows/agents-docs.yml en .github/workflows/. No copia AGENTS.md,
README.md, CLAUDE.md, tests/ ni odd/, y no crea AGENTS.md ni CLAUDE.md.

Codigos de salida: 0 correcto (incluso con conflictos), 1 error de uso.
USAGE
}

die_usage() {
  printf '[ERROR] %s\n' "$1" >&2
  usage >&2
  exit 1
}

# parent_is_safe <destino>: la carpeta existente mas cercana debe ser un
# directorio que resuelva dentro de TARGET (sin archivos ni enlaces hacia fuera).
parent_is_safe() {
  local dir real
  dir="$(dirname "$1")"
  while [[ ! -e "$dir" && ! -L "$dir" ]]; do
    dir="$(dirname "$dir")"
  done
  [[ -d "$dir" ]] || return 1
  real="$(cd "$dir" && pwd -P)"
  [[ "$real" == "$TARGET" || "$real" == "$TARGET"/* ]]
}

# install_file <origen> <destino>
install_file() {
  local src="$1" dest="$2"
  if ! parent_is_safe "$dest"; then
    printf 'conflicto: %s (una carpeta de la ruta es un archivo o apunta fuera del destino; no se escribe)\n' "$dest"
    conflicts=$((conflicts + 1))
    return 0
  fi
  if [[ -e "$dest" || -L "$dest" ]]; then
    if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
      unchanged=$((unchanged + 1))
      return 0
    fi
    printf 'conflicto: %s (existe; no se sobrescribe) — revisar con: diff -u %s %s\n' "$dest" "$src" "$dest"
    conflicts=$((conflicts + 1))
    return 0
  fi
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf 'copiaria: %s\n' "$dest"
  else
    mkdir -p "$(dirname "$dest")"
    cp -p "$src" "$dest"
  fi
  copied=$((copied + 1))
}

# install_tree <directorio origen> <directorio destino>
install_tree() {
  local src_root="$1" dest_root="$2" file
  while IFS= read -r file; do
    install_file "$file" "$dest_root/${file#"$src_root"/}"
  done < <(find "$src_root" -type f | LC_ALL=C sort)
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --dry-run) DRY_RUN=1 ;;
      --agents) WANT_AGENTS=1 ;;
      --claude) WANT_CLAUDE=1 ;;
      -h|--help) usage; exit 0 ;;
      -*) die_usage "Opcion desconocida: $1" ;;
      *)
        [[ -z "$TARGET" ]] || die_usage "Solo se admite un directorio destino."
        TARGET="$1"
        ;;
    esac
    shift
  done

  [[ -n "$TARGET" ]] || die_usage "Falta el directorio destino."
  [[ -d "$TARGET" ]] || die_usage "El directorio destino no existe: $TARGET"
  TARGET="$(cd "$TARGET" && pwd -P)"
  [[ "$TARGET" != "$SRC_DIR" ]] || die_usage "El destino no puede ser el propio kit."
  [[ "$TARGET" != "$SRC_DIR"/* ]] || die_usage "El destino no puede estar dentro del propio kit."

  if [[ "$WANT_AGENTS" -eq 0 && "$WANT_CLAUDE" -eq 0 ]]; then
    WANT_AGENTS=1
    WANT_CLAUDE=1
  fi
}

main() {
  parse_args "$@"

  local item skill_dir name
  for item in START-UP.md MIGRACION.md; do
    [[ -f "$SRC_DIR/$item" ]] && install_file "$SRC_DIR/$item" "$TARGET/$item"
  done
  for item in docs templates scripts Skills; do
    [[ -d "$SRC_DIR/$item" ]] && install_tree "$SRC_DIR/$item" "$TARGET/$item"
  done

  if [[ -f "$SRC_DIR/templates/workflows/agents-docs.yml" ]]; then
    install_file "$SRC_DIR/templates/workflows/agents-docs.yml" "$TARGET/.github/workflows/agents-docs.yml"
  fi

  # Skills nucleo: Skills/<nombre>/ con SKILL.md; sin examples/ ni archivos planos.
  if [[ -d "$SRC_DIR/Skills" ]]; then
    for skill_dir in "$SRC_DIR"/Skills/*/; do
      skill_dir="${skill_dir%/}"
      name="$(basename "$skill_dir")"
      [[ "$name" != "examples" && -f "$skill_dir/SKILL.md" ]] || continue
      if [[ "$WANT_AGENTS" -eq 1 ]]; then
        install_tree "$skill_dir" "$TARGET/.agents/skills/$name"
      fi
      if [[ "$WANT_CLAUDE" -eq 1 ]]; then
        install_tree "$skill_dir" "$TARGET/.claude/skills/$name"
      fi
    done
  fi

  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf 'Modo dry-run: no se escribio ningun archivo.\n'
  fi
  printf 'Resumen: %d archivo(s) copiado(s), %d conflicto(s), %d sin cambios (iguales).\n' \
    "$copied" "$conflicts" "$unchanged"
  printf 'Siguiente paso: crear AGENTS.md a partir de templates/AGENTS.md (START-UP.md, FASE 3) y revisarlo con una persona.\n'
}

main "$@"
