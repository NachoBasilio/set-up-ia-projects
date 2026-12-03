#!/usr/bin/env bash
# Validador de skills (contrato C2 + C1). Solo lee archivos; nunca modifica nada.

set -euo pipefail

ROOT_DIR="${VALIDATE_SKILLS_ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
TODAY="${VALIDATE_TODAY:-$(date +%F)}"
SEP=$'\037'

MODE="target"
SPEC_ONLY=0
DRY_RUN=0
SKILLS_DIRS=()

errors=0
warnings=0

usage() {
  cat <<'USAGE'
Uso: ./scripts/validate-skills.sh [--mode target|framework] [--spec-only] [--dry-run] [--skills-dir DIR]...

Opciones:
  --mode target      (por defecto) exige AGENTS.md y valida las skills de
                     Skills/, .agents/skills/ y .claude/skills/ (las que existan).
  --mode framework   ademas exige README.md, START-UP.md, MIGRACION.md,
                     docs/repository-targeting.md y docs/programmatic-workflow.md.
  --spec-only        solo valida la especificacion Agent Skills; desactiva el
                     perfil del framework (metadata obligatoria, claves retiradas).
  --dry-run          informativo: reporta todo y termina siempre con exit 0.
  --skills-dir DIR   valida solo las skills bajo DIR (repetible; relativo a la raiz).
  -h, --help         muestra esta ayuda.

Variable de entorno:
  VALIDATE_TODAY=YYYY-MM-DD   reemplaza la fecha de hoy (pruebas).

Codigos de salida: 0 sin errores (o --dry-run), 1 errores de validacion, 2 uso incorrecto.
El validador nunca modifica archivos.
USAGE
}

log_info() {
  printf '[INFO] %s\n' "$1"
}

log_warn() {
  warnings=$((warnings + 1))
  printf '[WARN] %s\n' "$1"
}

log_error() {
  errors=$((errors + 1))
  printf '[ERROR] %s\n' "$1"
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --mode)
        if [[ $# -lt 2 ]]; then
          printf 'Falta valor para --mode\n' >&2
          usage >&2
          exit 2
        fi
        MODE="$2"
        shift 2
        ;;
      --spec-only)
        SPEC_ONLY=1
        shift
        ;;
      --dry-run)
        DRY_RUN=1
        shift
        ;;
      --skills-dir)
        if [[ $# -lt 2 ]]; then
          printf 'Falta valor para --skills-dir\n' >&2
          usage >&2
          exit 2
        fi
        SKILLS_DIRS+=("$2")
        shift 2
        ;;
      -h | --help)
        usage
        exit 0
        ;;
      *)
        printf 'Argumento desconocido: %s\n' "$1" >&2
        usage >&2
        exit 2
        ;;
    esac
  done

  if [[ "$MODE" != "target" && "$MODE" != "framework" ]]; then
    printf 'Valor invalido para --mode: %s (usar target|framework)\n' "$MODE" >&2
    usage >&2
    exit 2
  fi
}

extract_frontmatter() {
  local file="$1"
  awk '
    NR == 1 {
      if ($0 != "---") {
        invalid_start = 1
        exit 2
      }
      in_frontmatter = 1
      next
    }

    in_frontmatter {
      if ($0 == "---") {
        found_end = 1
        exit 0
      }
      print
      next
    }

    END {
      if (!invalid_start && !found_end) {
        exit 3
      }
    }
  ' "$file"
}

# Parser de frontmatter con anidamiento. Emite registros separados por \037:
#   ambito  clave  valor  tipo
# ambito T = clave de nivel superior, M = hijo de metadata.
# tipo: scalar | list | map | invalid. Entiende comillas, comentarios en linea,
# escalares en bloque (>, >-, |, |-) y listas/mapas anidados.
parse_frontmatter() {
  printf '%s\n' "$1" | awk '
    BEGIN { SEP = "\037"; q1 = "\047"; q2 = "\042"; pk = ""; inblock = 0; inmeta = 0; metaind = 0 }
    function trim(s) { gsub(/^[ \t]+|[ \t]+$/, "", s); return s }
    function clean(v,   rest, i, c) {
      v = trim(v)
      c = substr(v, 1, 1)
      if (c == q2 || c == q1) {
        rest = substr(v, 2)
        i = index(rest, c)
        if (i > 0) return substr(rest, 1, i - 1)
        return rest
      }
      if (v ~ /^#/) return ""
      sub(/[ \t]+#.*$/, "", v)
      return v
    }
    function kind_of(v) {
      v = trim(v)
      if (v ~ /^\[/) return "list"
      if (v ~ /^\{/) return "map"
      return "scalar"
    }
    function flush() {
      if (pk == "") return
      print pscope SEP pk SEP pval SEP pkind
      pk = ""
    }
    function start(scope, key, rawval,   v) {
      flush()
      pscope = scope; pk = key; pkind = "scalar"; pval = ""
      v = trim(rawval)
      if (v ~ /^[>|]/) { pindent = curindent; inblock = 1; return }
      if (v == "" || v ~ /^#/) return
      pval = clean(v)
      pkind = kind_of(v)
    }
    function start_kv(scope, text,   i) {
      i = index(text, ":")
      if (i == 0) {
        start(scope, text, "")
        pkind = "invalid"
        return
      }
      start(scope, trim(substr(text, 1, i - 1)), substr(text, i + 1))
    }
    {
      line = $0
      sub(/\r$/, "", line)
      if (inblock) {
        if (line ~ /^[ \t]*$/) next
        match(line, /^ */)
        if (RLENGTH > pindent) {
          t = trim(line)
          pval = (pval == "" ? t : pval " " t)
          next
        }
        inblock = 0
      }
      if (line ~ /^[ \t]*(#.*)?$/) next
      match(line, /^ */)
      ind = RLENGTH
      text = trim(line)
      curindent = ind
      if (ind == 0) {
        if (text ~ /^- /) { start("T", "(item)", ""); pkind = "list"; next }
        start_kv("T", text)
        inmeta = (pk == "metadata")
        metaind = 0
        next
      }
      if (inmeta) {
        if (text ~ /^- /) {
          if (pscope == "M" && (ind > metaind || pval == "")) pkind = "list"
          else if (pscope == "T") pkind = "list"
          next
        }
        if (metaind == 0) metaind = ind
        if (ind == metaind) { start_kv("M", text); next }
        if (pscope == "M" && pk != "") pkind = "map"
        next
      }
      if (pk != "" && pscope == "T" && pval == "") {
        if (text ~ /^- /) pkind = "list"
        else pkind = "map"
      }
    }
    END { flush() }
  '
}

rec_field() {
  # rec_field RECORDS SCOPE KEY FIELD(3=valor,4=tipo); exit 1 si no existe
  printf '%s\n' "$1" | awk -F"$SEP" -v s="$2" -v k="$3" -v f="$4" '
    $1 == s && $2 == k { print $f; found = 1; exit }
    END { exit !found }
  '
}

rec_keys() {
  printf '%s\n' "$1" | awk -F"$SEP" -v s="$2" '$1 == s { print $2 }'
}

is_valid_date() {
  local value="$1" month day
  [[ "$value" =~ ^([0-9]{4})-([0-9]{2})-([0-9]{2})$ ]] || return 1
  month=$((10#${BASH_REMATCH[2]}))
  day=$((10#${BASH_REMATCH[3]}))
  ((month >= 1 && month <= 12 && day >= 1 && day <= 31))
}

check_name() {
  local file="$1" name_value="$2" dir_name
  if [[ ! "$name_value" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ || "${#name_value}" -gt 64 ]]; then
    log_error "$file: name '$name_value' invalido, debe cumplir ^[a-z0-9]+(-[a-z0-9]+)*\$ y 64 caracteres como maximo (spec oficial Agent Skills)"
    return
  fi
  dir_name="$(basename "$(dirname "$file")")"
  if [[ "$name_value" != "$dir_name" ]]; then
    log_error "$file: name '$name_value' no coincide con el directorio padre '$dir_name'"
  fi
}

check_description() {
  local file="$1" desc_value="$2"
  if [[ -z "$desc_value" ]]; then
    log_error "$file: description vacia"
  elif [[ "${#desc_value}" -gt 1024 ]]; then
    log_error "$file: description excede 1024 caracteres (spec oficial Agent Skills)"
  fi
}

check_enum() {
  local file="$1" key="$2" value="$3"
  shift 3
  local allowed
  for allowed in "$@"; do
    [[ "$value" == "$allowed" ]] && return 0
  done
  log_error "$file: $key invalido ($value), valores permitidos: $*"
}

check_date_key() {
  local file="$1" key="$2" value="$3"
  if ! is_valid_date "$value"; then
    log_error "$file: metadata.$key invalido ($value), formato esperado YYYY-MM-DD"
    return 1
  fi
}

check_spec_layer() {
  local file="$1" records="$2" key kind value
  local allowed_top=" name description license compatibility metadata allowed-tools "

  while IFS= read -r key; do
    [[ -z "$key" ]] && continue
    kind="$(rec_field "$records" T "$key" 4)"
    if [[ "$kind" == "invalid" ]]; then
      log_error "$file: linea de frontmatter invalida: $key"
    elif [[ "$allowed_top" != *" $key "* ]]; then
      log_error "$file: clave top-level '$key' no permitida por la spec Agent Skills (permitidas:${allowed_top}); mover claves propias bajo metadata"
    fi
  done < <(rec_keys "$records" T)

  if value="$(rec_field "$records" T name 3)"; then
    check_name "$file" "$value"
  else
    log_error "$file: falta name"
  fi

  if value="$(rec_field "$records" T description 3)"; then
    check_description "$file" "$value"
  else
    log_error "$file: falta description"
  fi

  if value="$(rec_field "$records" T compatibility 3)" && [[ "${#value}" -gt 500 ]]; then
    log_error "$file: compatibility excede 500 caracteres (spec oficial Agent Skills)"
  fi

  if kind="$(rec_field "$records" T metadata 4)" && [[ "$kind" == "list" ]]; then
    log_error "$file: metadata debe ser un mapa de clave a cadena, no una lista"
  fi

  while IFS= read -r key; do
    [[ -z "$key" ]] && continue
    kind="$(rec_field "$records" M "$key" 4)"
    if [[ "$kind" == "list" || "$kind" == "map" ]]; then
      log_error "$file: metadata.$key debe ser una cadena (spec Agent Skills: metadata es mapa de cadena a cadena; no usar listas ni mapas)"
    elif [[ "$kind" == "invalid" ]]; then
      log_error "$file: linea invalida dentro de metadata: $key"
    fi
  done < <(rec_keys "$records" M)
}

meta_scalar() {
  # meta_scalar RECORDS KEY -> valor si existe y es escalar
  local kind
  kind="$(rec_field "$1" M "$2" 4)" || return 1
  [[ "$kind" == "scalar" ]] || return 1
  rec_field "$1" M "$2" 3
}

check_framework_profile() {
  local file="$1" records="$2" key value

  for key in auto_invoke allowed_tools; do
    if rec_field "$records" M "$key" 4 > /dev/null; then
      case "$key" in
        auto_invoke) log_error "$file: metadata.auto_invoke esta retirado; mover las senales de activacion a description («Usar cuando…»)" ;;
        allowed_tools) log_error "$file: metadata.allowed_tools esta retirado; usar el campo top-level allowed-tools (cadena separada por espacios)" ;;
      esac
    fi
  done

  for key in author version owner; do
    if rec_field "$records" M "$key" 4 > /dev/null; then
      meta_scalar "$records" "$key" > /dev/null || continue
      [[ -n "$(meta_scalar "$records" "$key")" ]] || log_error "$file: metadata.$key vacio"
    else
      log_error "$file: falta metadata.$key"
    fi
  done

  if rec_field "$records" M skill_type 4 > /dev/null; then
    if value="$(meta_scalar "$records" skill_type)"; then
      check_enum "$file" skill_type "$value" capability_uplift encoded_preference
    fi
  else
    log_error "$file: falta metadata.skill_type"
  fi

  if rec_field "$records" M risk_level 4 > /dev/null; then
    if value="$(meta_scalar "$records" risk_level)"; then
      check_enum "$file" risk_level "$value" low medium high
    fi
  else
    log_error "$file: falta metadata.risk_level"
  fi

  if rec_field "$records" M scope 4 > /dev/null; then
    if value="$(meta_scalar "$records" scope)" && [[ -z "${value//[[:space:]]/}" ]]; then
      log_error "$file: metadata.scope vacio (cadena de tokens separados por espacio, p. ej. \"root\")"
    fi
  else
    log_error "$file: falta metadata.scope"
  fi

  if rec_field "$records" M review_by 4 > /dev/null; then
    if value="$(meta_scalar "$records" review_by)"; then
      if check_date_key "$file" review_by "$value" && [[ "$value" < "$TODAY" ]]; then
        log_warn "$file: metadata.review_by ($value) ya paso; revisar la skill"
      fi
    fi
  else
    log_error "$file: falta metadata.review_by"
  fi

  if rec_field "$records" M sunset_at 4 > /dev/null; then
    if value="$(meta_scalar "$records" sunset_at)"; then
      check_date_key "$file" sunset_at "$value" || true
    fi
  fi
}

check_skill_warnings() {
  local file="$1" records="$2" skill_dir lines chars hit value token has_example
  skill_dir="$(dirname "$file")"

  lines="$(wc -l < "$file")"
  chars="$(wc -m < "$file")"
  if [[ "$lines" -gt 500 || "$chars" -gt 20000 ]]; then
    log_warn "$file: SKILL.md excede el presupuesto recomendado (>500 lineas o >20000 caracteres): $lines lineas, $chars caracteres; mover detalle a references/"
  fi

  if rec_field "$records" T allowed-tools 4 > /dev/null; then
    log_warn "$file: declara allowed-tools; requiere revision humana"
  fi
  if [[ -d "$skill_dir/scripts" ]]; then
    log_warn "$file: la skill incluye scripts/; requiere revision humana"
  fi
  hit="$(grep -rIlE '(^|[^[:alnum:]_-])(curl|wget)([^[:alnum:]_-]|$)' "$skill_dir" 2> /dev/null | head -n 1 || true)"
  if [[ -n "$hit" ]]; then
    log_warn "$file: usa curl/wget en $hit; requiere revision humana"
  fi
  hit="$(grep -rIlE '^!`' "$skill_dir" 2> /dev/null | head -n 1 || true)"
  if [[ -n "$hit" ]]; then
    log_warn "$file: contiene lineas que empiezan con !\` en $hit (ejecucion de comandos); requiere revision humana"
  fi

  if [[ "$SPEC_ONLY" -eq 0 ]] && value="$(meta_scalar "$records" scope)"; then
    has_example=0
    for token in $value; do
      [[ "$token" == "example" ]] && has_example=1
    done
    if [[ "$has_example" -eq 0 && ! -f "$skill_dir/evals/evals.json" ]]; then
      log_warn "$file: skill no-example sin evals/evals.json"
    fi
  fi
}

check_skill_file() {
  local file="$1" frontmatter status records
  log_info "Validando $file"

  status=0
  frontmatter="$(extract_frontmatter "$file")" || status=$?
  if [[ "$status" -ne 0 ]]; then
    if [[ "$status" -eq 2 ]]; then
      log_error "$file: falta frontmatter YAML inicial (debe empezar con ---)"
    else
      log_error "$file: frontmatter YAML corrupto o sin cierre ---"
    fi
    return
  fi

  records="$(parse_frontmatter "$frontmatter")"
  check_spec_layer "$file" "$records"
  if [[ "$SPEC_ONLY" -eq 0 ]]; then
    check_framework_profile "$file" "$records"
  fi
  check_skill_warnings "$file" "$records"
}

resolve_skills_roots() {
  local dir
  if [[ ${#SKILLS_DIRS[@]} -gt 0 ]]; then
    for dir in "${SKILLS_DIRS[@]}"; do
      if [[ "$dir" = /* ]]; then
        printf '%s\n' "$dir"
      else
        printf '%s\n' "$ROOT_DIR/$dir"
      fi
    done
    return
  fi
  for dir in Skills .agents/skills .claude/skills; do
    [[ -d "$ROOT_DIR/$dir" ]] && printf '%s\n' "$ROOT_DIR/$dir"
  done
  return 0
}

check_modern_skills() {
  local roots root files="" found
  roots="$(resolve_skills_roots)"

  if [[ ${#SKILLS_DIRS[@]} -gt 0 ]]; then
    while IFS= read -r root; do
      [[ -d "$root" ]] || log_error "No existe el directorio de skills: $root"
    done <<< "$roots"
  fi

  while IFS= read -r root; do
    [[ -z "$root" || ! -d "$root" ]] && continue
    # mindepth 2 (sin maxdepth) cubre <raiz>/<nombre>/SKILL.md y skills anidadas
    # de ejemplo, p. ej. Skills/examples/<stack>/<nombre>/SKILL.md
    found="$(find "$root" -mindepth 2 -type f -name 'SKILL.md' | sort)"
    [[ -n "$found" ]] && files="${files:+$files$'\n'}$found"
  done <<< "$roots"

  if [[ -z "$files" ]]; then
    log_error "No se encontraron skills (SKILL.md) en los directorios de skills"
    return
  fi

  while IFS= read -r file; do
    check_skill_file "$file"
  done <<< "$files"
}

check_synced_copies() {
  [[ ${#SKILLS_DIRS[@]} -eq 0 ]] || return 0
  local agents="$ROOT_DIR/.agents/skills" claude="$ROOT_DIR/.claude/skills" dir name
  [[ -d "$agents" && -d "$claude" ]] || return 0
  for dir in "$agents"/*/; do
    [[ -d "$dir" ]] || continue
    name="$(basename "$dir")"
    [[ -d "$claude/$name" ]] || continue
    if ! diff -rq "$agents/$name" "$claude/$name" > /dev/null 2>&1; then
      log_error ".agents/skills/$name y .claude/skills/$name: copias desincronizadas; reinstalar o sincronizar ambas"
    fi
  done
}

check_legacy_redirects() {
  local legacy_files file retiro
  if [[ ! -d "$ROOT_DIR/Skills" || ${#SKILLS_DIRS[@]} -gt 0 ]]; then
    return
  fi
  legacy_files="$(find "$ROOT_DIR/Skills" -mindepth 1 -maxdepth 1 -type f -name '*.md' | sort)"

  if [[ -z "$legacy_files" ]]; then
    log_info "No hay archivos legacy Skills/*.md"
    return
  fi

  while IFS= read -r file; do
    if ! grep -q 'Legacy redirect' "$file"; then
      log_error "$file: archivo legacy sin marcador de redirect"
    fi
    if ! grep -q 'Fuente de verdad actual' "$file"; then
      log_error "$file: archivo legacy sin referencia a fuente de verdad"
    fi
    retiro="$(sed -nE 's/^Retiro:[[:space:]]*([0-9]{4}-[0-9]{2}-[0-9]{2})[[:space:]]*$/\1/p' "$file" | head -n 1)"
    if [[ -z "$retiro" ]] || ! is_valid_date "$retiro"; then
      log_error "$file: archivo legacy sin linea 'Retiro: YYYY-MM-DD' valida"
    elif [[ "$TODAY" > "$retiro" ]]; then
      log_error "$file: archivo legacy vencido (Retiro: $retiro); eliminarlo"
    else
      log_warn "$file: archivo legacy vigente hasta $retiro; planificar su eliminacion"
    fi
  done <<< "$legacy_files"
}

list_markdown_docs() {
  local top real_root
  real_root="$(cd "$ROOT_DIR" && pwd -P)"
  top="$(git -C "$ROOT_DIR" rev-parse --show-toplevel 2> /dev/null || true)"
  if [[ -n "$top" && "$(cd "$top" && pwd -P)" == "$real_root" ]]; then
    local rel
    while IFS= read -r rel; do
      [[ -f "$ROOT_DIR/$rel" ]] && printf '%s\n' "$ROOT_DIR/$rel"
    done < <(git -c core.quotePath=false -C "$ROOT_DIR" ls-files '*.md')
    return 0
  fi
  find "$ROOT_DIR" \
    \( -type d \( -name .git -o -name node_modules -o -name vendor -o -name dist -o -name build \) -prune \) -o \
    \( -type f -name '*.md' -print \) | sort
}

check_lowercase_skills_paths() {
  local file matches line
  # Solo una carpeta raiz skills/ (inicio de linea, espacio, comilla, backtick,
  # parentesis, corchete, < o =); nunca .agents/skills/, .claude/skills/ ni URLs.
  local pattern='(^|[[:space:]`"'"'"'(<=]|\[)(\./)?skills/'

  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    matches="$(grep -nE "$pattern" "$file" || true)"
    [[ -z "$matches" ]] && continue

    while IFS= read -r line; do
      [[ -z "$line" ]] && continue
      if [[ "$line" == *"no \`skills/\`"* ]] || [[ "$line" == *"minuscula"* ]] || [[ "$line" == *"minúscula"* ]]; then
        continue
      fi
      log_error "$file: contiene referencia en minuscula a skills/ -> $line"
    done <<< "$matches"
  done <<< "$(list_markdown_docs)"
}

check_context_file_sizes() {
  local file base lines bytes
  while IFS= read -r file; do
    [[ -z "$file" ]] && continue
    base="$(basename "$file")"
    [[ "$base" == "AGENTS.md" || "$base" == "CLAUDE.md" ]] || continue
    lines="$(wc -l < "$file")"
    bytes="$(wc -c < "$file")"
    if [[ "$lines" -gt 200 || "$bytes" -gt 32768 ]]; then
      log_warn "$file: excede el presupuesto recomendado (>200 lineas o >32768 bytes): $lines lineas, $bytes bytes"
    fi
  done <<< "$(list_markdown_docs)"
}

check_core_docs() {
  local required=("$ROOT_DIR/AGENTS.md")
  if [[ "$MODE" == "framework" ]]; then
    required+=(
      "$ROOT_DIR/README.md"
      "$ROOT_DIR/START-UP.md"
      "$ROOT_DIR/MIGRACION.md"
      "$ROOT_DIR/docs/repository-targeting.md"
      "$ROOT_DIR/docs/programmatic-workflow.md"
    )
  fi

  local file
  for file in "${required[@]}"; do
    if [[ ! -f "$file" ]]; then
      log_error "Falta archivo requerido: $file"
    fi
  done

  if [[ "$MODE" == "framework" && -f "$ROOT_DIR/README.md" ]]; then
    grep -q 'capability_uplift' "$ROOT_DIR/README.md" || log_warn "README.md no menciona capability_uplift"
    grep -q 'encoded_preference' "$ROOT_DIR/README.md" || log_warn "README.md no menciona encoded_preference"
  fi
}

main() {
  parse_args "$@"

  log_info "Validando skills en $ROOT_DIR (modo $MODE$([[ "$SPEC_ONLY" -eq 1 ]] && printf ', solo spec'))"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    log_info "Modo dry-run activo (informativo: el exit code es 0 aunque haya errores)"
  fi

  check_core_docs
  check_modern_skills
  check_synced_copies
  check_legacy_redirects
  check_lowercase_skills_paths
  check_context_file_sizes

  printf '\n'
  printf 'Resumen: %s error(es), %s warning(s)\n' "$errors" "$warnings"

  if [[ "$DRY_RUN" -eq 1 ]]; then
    log_info "Dry-run: ejecucion informativa, exit 0 aunque haya errores"
    exit 0
  fi

  if [[ "$errors" -gt 0 ]]; then
    exit 1
  fi

  exit 0
}

main "$@"
