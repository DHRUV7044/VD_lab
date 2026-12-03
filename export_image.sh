#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_SCRIPT="$SCRIPT_DIR/export_image.il"

LIB=""
CELL=""
VIEW="all"
OUT=""
WIDTH="1920"
HEIGHT="0"
SCALE=""
PRESET="dark"
FORMAT="png"
FILTER=""
HIDE_GRID="t"
HIDE_AXES="t"

usage() {
  cat <<'EOF'
Usage: ./export_image.sh -l <library> [options]

Headless Cadence Virtuoso 6.1.8 schematic/symbol image exporter using export_image.il.

Options:
  -l, --lib <name>       Virtuoso library name (required)
  -c, --cell <name>      Cell name (if omitted, exports all cells in the library)
  -v, --view <view>      View to export: schematic, symbol, layout, all, or
                         comma-separated list like "schematic,symbol" (default: all)
  -o, --out <path>       Output file (for single cell+view) or output directory
                         (default: ./images)
  -w, --width <px>       Image width in pixels (default: 1920; 0 = auto)
  -H, --height <px>      Image height in pixels (default: 0 = preserve aspect)
  -s, --scale <factor>   Scale factor (overrides --width/--height if set)
  -p, --preset <name>    Color preset: dark | white | bicolor | mono | transparent
                         (default: dark)
  -f, --format <ext>     Image format: png | jpg | bmp | ppm (default: png)
      --filter <regex>   Regex filter on cell names when exporting a whole library
      --show-grid        Keep grid dots visible in exported image
      --show-axes        Keep origin axes visible in exported image
  -h, --help             Show this help message

Examples:
  ./export_image.sh -l standard_logic_components -c inverter -v schematic -o inv.png
  ./export_image.sh -l standard_logic_components -c nand2 -v symbol -p bicolor -o nand2_sym.png
  ./export_image.sh -l standard_logic_components -c nand2 -o ./images
  ./export_image.sh -l lab10_decoder_static -p white -o ./lab10/image
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -l|--lib)      LIB="$2"; shift 2 ;;
    -c|--cell)     CELL="$2"; shift 2 ;;
    -v|--view)     VIEW="$2"; shift 2 ;;
    -o|--out)      OUT="$2"; shift 2 ;;
    -w|--width)    WIDTH="$2"; shift 2 ;;
    -H|--height)   HEIGHT="$2"; shift 2 ;;
    -s|--scale)    SCALE="$2"; shift 2 ;;
    -p|--preset)   PRESET="$2"; shift 2 ;;
    -f|--format)   FORMAT="$2"; shift 2 ;;
    --filter)      FILTER="$2"; shift 2 ;;
    --show-grid)   HIDE_GRID="nil"; shift ;;
    --show-axes)   HIDE_AXES="nil"; shift ;;
    -h|--help)     usage; exit 0 ;;
    *)             echo "Unknown option: $1" >&2; usage; exit 1 ;;
  esac
done

if [[ -z "$LIB" ]]; then
  echo "Error: --lib is required." >&2
  usage
  exit 1
fi

if [[ ! -f "$SKILL_SCRIPT" ]]; then
  echo "Error: SKILL script not found at $SKILL_SCRIPT" >&2
  exit 1
fi

skill_escape() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  printf '"%s"' "$s"
}

# Build SKILL view list
if [[ "$VIEW" == "all" ]]; then
  VIEW_LIST="'(\"schematic\" \"symbol\")"
  SINGLE_VIEW=""
else
  IFS=',' read -ra VIEWS_ARR <<< "$VIEW"
  if [[ ${#VIEWS_ARR[@]} -eq 1 ]]; then
    SINGLE_VIEW="${VIEWS_ARR[0]}"
    VIEW_LIST="list($(skill_escape "$SINGLE_VIEW"))"
  else
    SINGLE_VIEW=""
    VIEW_LIST="list("
    for v in "${VIEWS_ARR[@]}"; do
      VIEW_LIST+="$(skill_escape "$v") "
    done
    VIEW_LIST+=")"
  fi
fi

SCALE_ARG="nil"
if [[ -n "$SCALE" ]]; then
  SCALE_ARG="$SCALE"
fi

FILTER_ARG="nil"
if [[ -n "$FILTER" ]]; then
  FILTER_ARG="$(skill_escape "$FILTER")"
fi

TMP_IL="$(mktemp /tmp/vd_export_XXXXXX.il)"
TMP_LOG="$(mktemp /tmp/vd_export_XXXXXX.log)"
trap 'rm -f "$TMP_IL" "$TMP_LOG"' EXIT

{
  echo "load($(skill_escape "$SKILL_SCRIPT"))"
  if [[ -n "$CELL" && -n "$SINGLE_VIEW" ]]; then
    if [[ -n "$OUT" && "$OUT" != */ && "$OUT" == *.* ]]; then
      OUT_ARG="?outputFile $(skill_escape "$OUT")"
    else
      OUT_DIR="${OUT:-./images}"
      OUT_ARG="?outputDir $(skill_escape "$OUT_DIR")"
    fi
    cat <<EOF
res = vdExportCellView($(skill_escape "$LIB") $(skill_escape "$CELL")
  ?viewName $(skill_escape "$SINGLE_VIEW")
  $OUT_ARG
  ?format $(skill_escape "$FORMAT")
  ?width $WIDTH
  ?height $HEIGHT
  ?scaleFactor $SCALE_ARG
  ?preset $(skill_escape "$PRESET")
  ?hideGrid $HIDE_GRID
  ?hideAxes $HIDE_AXES
)
unless(res exit(1))
exit(0)
EOF
  elif [[ -n "$CELL" ]]; then
    OUT_DIR="${OUT:-./images}"
    cat <<EOF
res = vdExportCell($(skill_escape "$LIB") $(skill_escape "$CELL")
  ?views $VIEW_LIST
  ?outputDir $(skill_escape "$OUT_DIR")
  ?format $(skill_escape "$FORMAT")
  ?width $WIDTH
  ?height $HEIGHT
  ?scaleFactor $SCALE_ARG
  ?preset $(skill_escape "$PRESET")
  ?hideGrid $HIDE_GRID
  ?hideAxes $HIDE_AXES
)
unless(res exit(1))
exit(0)
EOF
  else
    OUT_DIR="${OUT:-./images}"
    cat <<EOF
res = vdExportLibrary($(skill_escape "$LIB")
  ?views $VIEW_LIST
  ?outputDir $(skill_escape "$OUT_DIR")
  ?cellFilter $FILTER_ARG
  ?format $(skill_escape "$FORMAT")
  ?width $WIDTH
  ?height $HEIGHT
  ?scaleFactor $SCALE_ARG
  ?preset $(skill_escape "$PRESET")
  ?hideGrid $HIDE_GRID
  ?hideAxes $HIDE_AXES
)
exit(0)
EOF
  fi
} > "$TMP_IL"

rc=0
if command -v xvfb-run >/dev/null 2>&1; then
  xvfb-run -a -s "-screen 0 1920x1080x24" virtuoso -replay "$TMP_IL" -log "$TMP_LOG" >/dev/null || rc=$?
else
  virtuoso -replay "$TMP_IL" -log "$TMP_LOG" >/dev/null || rc=$?
fi

grep -E "Saved to|Exported |INFO:|WARNING.*vdExport|\*Error\*|ERROR" "$TMP_LOG" || true
exit "$rc"
