#!/usr/bin/env bash
#
# Detecta bloques de N lineas consecutivas (normalizadas) repetidos en dos
# archivos .md distintos. Mide el DoD "ningun bloque de N o mas lineas
# identicas entre archivos".

set -euo pipefail

usage() {
  cat <<'USAGE'
Uso: ./scripts/check-duplication.sh [--min-lines N] [RAIZ]

Informa de todo bloque de N lineas consecutivas que aparece en dos archivos
.md distintos (por defecto N=4). Normaliza recortando espacios, descartando
lineas en blanco y lineas triviales (solo ---, separadores de tabla, marcas
de bloque de codigo) y omite el frontmatter YAML inicial. Excluye LICENSE,
odd/, node_modules/ y Skills/examples/ (skills autocontenidas). La repeticion dentro de un mismo archivo no cuenta.

Codigos de salida: 0 sin duplicados, 1 con duplicados o error de uso.
USAGE
}

MIN_LINES=4
ROOT=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --min-lines)
      [[ $# -ge 2 ]] || { printf '[ERROR] --min-lines requiere un valor.\n' >&2; usage >&2; exit 1; }
      MIN_LINES="$2"; shift
      ;;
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

if ! [[ "$MIN_LINES" =~ ^[0-9]+$ ]] || [[ "$MIN_LINES" -lt 1 ]]; then
  printf '[ERROR] --min-lines debe ser un entero >= 1: %s\n' "$MIN_LINES" >&2
  exit 1
fi

ROOT="${ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
if [[ ! -d "$ROOT" ]]; then
  printf '[ERROR] La raiz no existe: %s\n' "$ROOT" >&2
  exit 1
fi
ROOT="$(cd "$ROOT" && pwd)"

list_markdown_files() {
  local top
  if top="$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)" && [[ "$(cd "$top" && pwd -P)" == "$(cd "$ROOT" && pwd -P)" ]]; then
    git -c core.quotePath=false -C "$ROOT" ls-files -- '*.md' | grep -Ev '^(odd/|Skills/examples/|LICENSE$)' || true
  else
    (cd "$ROOT" && find . \( -name .git -o -name node_modules -o -name odd -o -path ./Skills/examples \) -prune -o -type f -name '*.md' -print | sed 's|^\./||') | LC_ALL=C sort
  fi
}

main() {
  local files=() file
  while IFS= read -r file; do
    [[ -n "$file" && -f "$ROOT/$file" ]] && files+=("$file")
  done < <(list_markdown_files)

  if [[ "${#files[@]}" -lt 2 ]]; then
    printf 'Resumen: 0 bloques duplicados de %d o mas lineas\n' "$MIN_LINES"
    exit 0
  fi

  local result
  result="$(cd "$ROOT" && awk -v n="$MIN_LINES" '
    function flush(   i, k, j, parts, m, key, prev, pf, pi) {
      for (i = 1; i + n - 1 <= cnt; i++) {
        key = ""
        for (k = 0; k < n; k++) key = key SUBSEP norm[i + k]
        if (key in seen) {
          m = split(seen[key], parts, "\001")
          for (j = 1; j <= m; j++) {
            if (parts[j] == "") continue
            split(parts[j], prev, "\t")
            pf = prev[1]; pi = prev[2]
            if (pf == curfile) continue
            if (((pf SUBSEP curfile SUBSEP (pi - 1) SUBSEP (i - 1)) in hit)) {
              hit[pf SUBSEP curfile SUBSEP pi SUBSEP i] = 1
              continue
            }
            hit[pf SUBSEP curfile SUBSEP pi SUBSEP i] = 1
            printf "[DUP] %s:%d y %s:%d -> \"%s\"\n", pf, pline[pf SUBSEP pi], curfile, ln[i], norm[i]
            dups++
          }
        }
      }
      for (i = 1; i + n - 1 <= cnt; i++) {
        key = ""
        for (k = 0; k < n; k++) key = key SUBSEP norm[i + k]
        seen[key] = seen[key] "\001" curfile "\t" i
      }
      for (i = 1; i <= cnt; i++) pline[curfile SUBSEP i] = ln[i]
      pfile_name[curfile] = curfile
    }
    FNR == 1 {
      if (curfile != "") flush()
      curfile = FILENAME; cnt = 0; fm = 0; started = 0
    }
    {
      line = $0
      gsub(/\r/, "", line)
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", line)
      if (FNR == 1 && line == "---") { fm = 1; next }
      if (fm) { if (line == "---") fm = 0; next }
      if (line == "") next
      if (line ~ /^(```|~~~)/) next
      if (line ~ /^-{3,}$/) next
      if (line ~ /^\|?[[:space:]:|-]+\|?$/ && line ~ /-/) next
      cnt++; norm[cnt] = line; ln[cnt] = FNR
    }
    END {
      if (curfile != "") flush()
      printf "%d\n", dups + 0
    }
  ' "${files[@]}")"

  local count
  count="$(printf '%s\n' "$result" | tail -n 1)"
  printf '%s\n' "$result" | sed '$d'
  if [[ "$count" -gt 0 ]]; then
    printf 'Resumen: %d bloque(s) duplicado(s) de %d o mas lineas entre archivos\n' "$count" "$MIN_LINES"
    exit 1
  fi
  printf 'Resumen: 0 bloques duplicados de %d o mas lineas\n' "$MIN_LINES"
}

main
