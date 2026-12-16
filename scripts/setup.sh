#!/usr/bin/env bash
#MISE description="Interactively install selected mise tools and project dependencies"
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OS_NAME="$(uname -s)"

SETUP_WEBSITE=false
SETUP_IOS=false
SKIP_SWIFT=false
EXPLICIT_SELECTION=false

usage() {
  cat <<'EOF'
Usage: ./scripts/setup.sh [OPTIONS]

Install selected mise tools and project dependencies without pulling unused toolchains.

Options:
  --website      Install website tools (bun) and dependencies (website/)
  --ios          Install iOS / watchOS tools (macOS: xcodegen, asc; Linux: optional swift)
  --all          Select both website and iOS / watchOS
  --skip-swift   Skip downloading the Linux Swift toolchain (>1 GB)
  -h, --help     Show this help message
EOF
}

for arg in "$@"; do
  case "$arg" in
    --website)
      SETUP_WEBSITE=true
      EXPLICIT_SELECTION=true
      ;;
    --ios)
      SETUP_IOS=true
      EXPLICIT_SELECTION=true
      ;;
    --all)
      SETUP_WEBSITE=true
      SETUP_IOS=true
      EXPLICIT_SELECTION=true
      ;;
    --skip-swift)
      SKIP_SWIFT=true
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $arg" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if ! command -v mise >/dev/null 2>&1; then
  echo "Error: 'mise' is not installed." >&2
  echo "Install it first: https://mise.jdx.dev/getting-started.html" >&2
  exit 1
fi

# Trust root mise.toml without auto-installing all tools (avoids pulling Swift on Linux).
MISE_AUTO_INSTALL=0 mise trust -y "${ROOT_DIR}/mise.toml" >/dev/null 2>&1 || true

# Ensure gum is available for interactive prompts.
if ! command -v gum >/dev/null 2>&1; then
  echo "Installing gum via mise..."
  MISE_AUTO_INSTALL=0 mise install gum
  eval "$(MISE_AUTO_INSTALL=0 mise env -s bash 2>/dev/null || true)"
fi

HAS_GUM=false
if command -v gum >/dev/null 2>&1 && [[ -t 0 && -t 1 ]]; then
  HAS_GUM=true
fi

info() {
  if [[ "${HAS_GUM}" == true ]]; then
    gum style --foreground 39 "• $*"
  else
    echo "• $*"
  fi
}

success() {
  if [[ "${HAS_GUM}" == true ]]; then
    gum style --foreground 42 "✓ $*"
  else
    echo "✓ $*"
  fi
}

warn() {
  if [[ "${HAS_GUM}" == true ]]; then
    gum style --foreground 214 "! $*"
  else
    echo "! $*"
  fi
}

run_step() {
  local title="$1"
  shift
  if [[ "${HAS_GUM}" == true ]]; then
    gum spin --spinner dot --title "${title}" -- "$@"
  else
    info "${title}"
    "$@"
  fi
}

if [[ "${HAS_GUM}" == true ]]; then
  gum style --border rounded --border-foreground 39 --padding "0 2" --margin "1 0" \
    "Hairpin Setup" \
    "Select modules to install mise tools & dependencies"
fi

# Interactive module selection when no explicit flags were passed.
if [[ "${EXPLICIT_SELECTION}" == false ]]; then
  if [[ "${HAS_GUM}" == true ]]; then
    SELECTED="$(
      printf '%s\n' \
        "website  (Bun + React/Vite dependencies)" \
        "ios      (Swift / XcodeGen / App Store Connect CLI)" |
        gum choose --no-limit --selected="website  (Bun + React/Vite dependencies)" \
          --header="Use Space to toggle, Enter to confirm:"
    )"
    if [[ -z "${SELECTED}" ]]; then
      warn "Nothing selected. Exiting."
      exit 0
    fi
    while IFS= read -r line; do
      case "${line}" in
        website*) SETUP_WEBSITE=true ;;
        ios*) SETUP_IOS=true ;;
      esac
    done <<< "${SELECTED}"
  else
    SETUP_WEBSITE=true
  fi
fi

# Install gum into mise if not already managed.
run_step "Ensuring gum is installed via mise" env MISE_AUTO_INSTALL=0 mise install gum

SWIFT_SKIPPED=false

if [[ "${SETUP_WEBSITE}" == true ]]; then
  info "Setting up Website (website/)..."
  run_step "Installing bun via mise" env MISE_AUTO_INSTALL=0 mise install bun
  run_step "Installing website dependencies (bun install)" \
    env MISE_AUTO_INSTALL=0 mise exec bun -- bash -c "cd '${ROOT_DIR}/website' && bun install"
  success "Website ready (run: mise run website:dev)"
fi

if [[ "${SETUP_IOS}" == true ]]; then
  info "Setting up iOS / watchOS (ios/)..."
  if [[ "${OS_NAME}" == "Darwin" ]]; then
    run_step "Installing xcodegen and asc via mise" \
      env MISE_AUTO_INSTALL=0 mise install xcodegen "github:rorkai/App-Store-Connect-CLI"
    if [[ -n "${APPLE_TEAM_ID:-}" || -f "${ROOT_DIR}/.env" ]]; then
      run_step "Generating Xcode project (ios/Hairpin.xcodeproj)" "${ROOT_DIR}/scripts/ios-project.sh"
    else
      warn "Skipping ios:project (set APPLE_TEAM_ID in .env to generate ios/Hairpin.xcodeproj)."
    fi
    success "iOS / watchOS tools ready"
  else
    if [[ "${SKIP_SWIFT}" == true ]]; then
      SWIFT_SKIPPED=true
      warn "Skipping Linux Swift toolchain (--skip-swift)."
    elif [[ "${HAS_GUM}" == true ]]; then
      if gum confirm --default=false "Download Linux Swift toolchain (>1 GB) for HairpinKit unit tests?"; then
        run_step "Installing swift via mise" env MISE_AUTO_INSTALL=0 mise install swift
        success "Linux Swift toolchain ready (run: mise run ios:test)"
      else
        SWIFT_SKIPPED=true
        warn "Skipped Linux Swift toolchain."
      fi
    else
      SWIFT_SKIPPED=true
      warn "Non-interactive Linux session: skipping >1 GB Swift download (pass 'mise install swift' manually if needed)."
    fi
  fi
elif [[ "${OS_NAME}" == "Linux" ]]; then
  SWIFT_SKIPPED=true
fi

# Help Linux users avoid accidental Swift auto-downloads during future `mise run` calls.
if [[ "${OS_NAME}" == "Linux" && "${SWIFT_SKIPPED}" == true ]]; then
  LOCAL_MISE="${ROOT_DIR}/mise.local.toml"
  if [[ ! -f "${LOCAL_MISE}" ]] || ! grep -q 'disable_tools' "${LOCAL_MISE}" 2>/dev/null; then
    echo ""
    warn "Tip: root mise.toml declares 'swift' on Linux. To prevent mise from auto-downloading it:"
    echo "  Create ${LOCAL_MISE} (gitignored) with:"
    echo "    [settings]"
    echo "    disable_tools = [\"swift\"]"
    if [[ "${HAS_GUM}" == true ]]; then
      if gum confirm --default=true "Write this to mise.local.toml now?"; then
        cat >> "${LOCAL_MISE}" <<'EOF'

[settings]
disable_tools = ["swift"]
EOF
        success "Created mise.local.toml (swift disabled locally)."
      fi
    fi
  fi
fi

echo ""
success "Setup complete!"
