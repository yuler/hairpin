#!/usr/bin/env bash
#MISE description="Pick and open a prototype layout board in the browser"
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROTO_DIR="${ROOT_DIR}/prototypes"

if [[ ! -d "${PROTO_DIR}" ]]; then
  echo "No prototypes directory found at ${PROTO_DIR}" >&2
  exit 1
fi

PROTOS=()
for f in "${PROTO_DIR}"/*/index.html; do
  [[ -f "$f" ]] || continue
  dir="$(basename "$(dirname "$f")")"
  [[ "$dir" == _* ]] && continue
  PROTOS+=("$dir")
done

if [[ ${#PROTOS[@]} -eq 0 ]]; then
  echo "No prototypes with index.html found under ${PROTO_DIR}" >&2
  exit 1
fi

PRINT_ONLY=false
TARGET=""

for arg in "$@"; do
  case "$arg" in
    --list|-l)
      printf '%s\n' "${PROTOS[@]}"
      exit 0
      ;;
    --url)
      PRINT_ONLY=true
      ;;
    *)
      TARGET="$arg"
      ;;
  esac
done

if [[ -z "${TARGET}" ]]; then
  if command -v gum >/dev/null 2>&1 && [[ -t 0 ]]; then
    TARGET="$(printf '%s\n' "${PROTOS[@]}" | gum choose --header="Hairpin Prototypes" --select-if-one)"
  else
    TARGET="${PROTOS[0]}"
  fi
fi

HTML_PATH="${PROTO_DIR}/${TARGET}/index.html"
if [[ ! -f "${HTML_PATH}" ]]; then
  echo "Prototype not found: ${TARGET} (expected ${HTML_PATH})" >&2
  exit 1
fi

URL="file://${HTML_PATH}"
echo "${URL}"

if [[ "${PRINT_ONLY}" == true ]]; then
  exit 0
fi

if [[ "$(uname -s)" == "Darwin" ]]; then
  open "${URL}"
elif command -v xdg-open >/dev/null 2>&1; then
  xdg-open "${URL}" >/dev/null 2>&1 &
else
  echo "Open the URL above in your browser."
fi
