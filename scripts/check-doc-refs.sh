#!/usr/bin/env bash
#
# Comprueba las referencias de los .md del proyecto:
#   (a) los enlaces relativos apuntan a archivos o carpetas que existen;
#   (b) las rutas entre backticks que empiezan por scripts/, docs/, Skills/,
#       templates/ o tests/ (sin marcadores de posicion) existen.
# Ignora enlaces http(s), mailto, anclas puras, bloques de codigo delimitados,
# odd/ y node_modules/.

set -euo pipefail

usage() {
  cat <<'USAGE'
Uso: ./scripts/check-doc-refs.sh [RAIZ]

Verifica enlaces relativos y rutas entre backticks en los archivos .md.
RAIZ es la raiz del proyecto (por defecto, el directorio padre de scripts/).
Usa los .md rastreados por git si RAIZ es la raiz de un repositorio; si no,
busca con find (sin .git, node_modules ni odd).

Codigos de salida: 0 sin referencias rotas, 1 con referencias rotas o error de uso.
USAGE
}

ROOT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    -*) printf '[ERROR] Opcion desconocida: %s\n' "$1" >&2; usage >&2; exit 1 ;;
    *)
      if [[ -n "$ROOT" ]]; then
        printf '[ERROR] Solo se admite una RAIZ.\n' >&2; usage >&2; exit 1
      fi
      ROOT="$1"
      ;;
  esac
  shift
done

ROOT="${ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ ! -d "$ROOT" ]]; then
  printf '[ERROR] La raiz no existe: %s\n' "$ROOT" >&2
  exit 1
fi
ROOT="$(cd "$ROOT" && pwd)"

list_markdown_files() {
  local top
  if top="$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)" && [[ "$(cd "$top" && pwd -P)" == "$(cd "$ROOT" && pwd -P)" ]]; then
    git -c core.quotePath=false -C "$ROOT" ls-files -- '*.md' | grep -v '^odd/' || true
  else
    (cd "$ROOT" && find . \( -name .git -o -name node_modules -o -name odd \) -prune -o -type f -name '*.md' -print | sed 's|^\./||') | LC_ALL=C sort
  fi
}

# Extrae, sin bloques de codigo delimitados, "link<TAB>destino" y "code<TAB>span".
extract_refs() {
  awk '
    /^[[:space:]]*(```|~~~)/ { in_fence = !in_fence; next }
    in_fence { next }
    {
      line = $0
      rest = line
      while (match(rest, /\]\([^)]*\)/)) {
        target = substr(rest, RSTART + 2, RLENGTH - 3)
        printf "link\t%d\t%s\n", NR, target
        rest = substr(rest, RSTART + RLENGTH)
      }
      rest = line
      while (match(rest, /`[^`]+`/)) {
        span = substr(rest, RSTART + 1, RLENGTH - 2)
        printf "code\t%d\t%s\n", NR, span
        rest = substr(rest, RSTART + RLENGTH)
      }
    }
  ' "$1"
}

broken=0
checked=0

report() {
  printf '[ERROR] %s:%s: %s\n' "$1" "$2" "$3"
  broken=$((broken + 1))
}

check_link() {
  local file="$1" lineno="$2" target="$3" path base
  target="${target#"${target%%[![:space:]]*}"}"
  target="${target%% \"*}"
  target="${target%% \'*}"
  target="${target#<}"; target="${target%>}"
  case "$target" in
    ''|'#'*|http://*|https://*|mailto:*|tel:*|//*) return 0 ;;
    [a-zA-Z]*:*) return 0 ;;
  esac
  path="${target%%#*}"
  path="${path%%\?*}"
  [[ -n "$path" ]] || return 0
  path="${path//%20/ }"
  checked=$((checked + 1))
  if [[ "$path" == /* ]]; then
    base="$ROOT$path"
  else
    base="$ROOT/$(dirname "$file")/$path"
  fi
  [[ -e "$base" ]] || report "$file" "$lineno" "enlace roto -> $target"
}

check_code_path() {
  local file="$1" lineno="$2" span="$3" token
  token="${span%%[[:space:]]*}"
  token="${token#./}"
  case "$token" in
    scripts/*|docs/*|Skills/*|templates/*|tests/*) ;;
    *) return 0 ;;
  esac
  case "$token" in
    *'<'*|*'>'*|*'*'*|*'{'*|*'…'*|*...*) return 0 ;;
  esac
  token="${token%%#*}"
  token="${token%%[,;:.\)]}"
  [[ -n "$token" ]] || return 0
  checked=$((checked + 1))
  [[ -e "$ROOT/$token" ]] || report "$file" "$lineno" "ruta inexistente -> $token"
}

main() {
  local file kind lineno value
  while IFS= read -r file; do
    [[ -n "$file" && -f "$ROOT/$file" ]] || continue
    while IFS=$'\t' read -r kind lineno value; do
      case "$kind" in
        link) check_link "$file" "$lineno" "$value" ;;
        code) check_code_path "$file" "$lineno" "$value" ;;
      esac
    done < <(extract_refs "$ROOT/$file")
  done < <(list_markdown_files)

  if [[ "$broken" -gt 0 ]]; then
    printf 'Resumen: %d referencia(s) rota(s) de %d comprobada(s)\n' "$broken" "$checked"
    exit 1
  fi
  printf 'Resumen: 0 referencias rotas (%d comprobadas)\n' "$checked"
}

main
