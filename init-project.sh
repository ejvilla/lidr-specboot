#!/usr/bin/env bash
# ==============================================================================
# LIDR Specboot — Modern Java 25 Project Initializer (Bash / Git Bash / WSL / Unix)
# ==============================================================================
# Place this script at the root of the lidr-specboot2 repository and invoke it
# by path from any target project directory (or pass the target path as $1).
#
# Usage:
#   cd /path/to/your-java-project
#   /path/to/lidr-specboot2/init-project.sh
#
#   # Or specify target directory explicitly:
#   /path/to/lidr-specboot2/init-project.sh /path/to/your-java-project
# ==============================================================================

set -euo pipefail

SCRIPT_SOURCE="${BASH_SOURCE[0]}"
while [ -L "$SCRIPT_SOURCE" ]; do
  SCRIPT_DIR="$(cd -P "$(dirname "$SCRIPT_SOURCE")" >/dev/null 2>&1 && pwd)"
  SCRIPT_SOURCE="$(readlink "$SCRIPT_SOURCE")"
  [[ "$SCRIPT_SOURCE" != /* ]] && SCRIPT_SOURCE="$SCRIPT_DIR/$SCRIPT_SOURCE"
done
SPECBOOT_ROOT="$(cd -P "$(dirname "$SCRIPT_SOURCE")" >/dev/null 2>&1 && pwd)"
INIT_JS="$SPECBOOT_ROOT/packages/specboot/bin/init.js"

if [ ! -f "$INIT_JS" ]; then
  echo "Error: Specboot installer not found at '$INIT_JS'." >&2
  echo "Ensure init-project.sh is placed in the lidr-specboot2 root directory." >&2
  exit 1
fi

TARGET_DIR="${1:-$(pwd)}"

is_onedrive_path() {
  case "$1" in
    *OneDrive*|*onedrive*) return 0 ;;
    *) return 1 ;;
  esac
}

is_git_bash_windows() {
  case "$(uname -s 2>/dev/null || echo "")" in
    MINGW*|MSYS*|CYGWIN*) return 0 ;;
    *) return 1 ;;
  esac
}

# Interactive configuration state
MODE="greenfield"           # greenfield | legacy
RUN_OPENSPEC="true"
USE_COPY_MODE="false"
COPY_BASE_POM="true"
GEN_MVN_WRAPPER="true"
UPDATE_GITIGNORE="true"
INSTALL_MERMAID_CLI="true"
RUN_VERIFY="false"

if is_onedrive_path "$TARGET_DIR"; then
  USE_COPY_MODE="true"
fi

bool_label() {
  if [ "$1" = "true" ]; then echo "Yes"; else echo "No"; fi
}

toggle_bool() {
  if [ "$1" = "true" ]; then echo "false"; else echo "true"; fi
}

add_gitignore_entries() {
  local project_root="$1"
  shift
  local gitignore="$project_root/.gitignore"
  local added=()

  touch "$gitignore"
  for entry in "$@"; do
    if ! grep -Fxq "$entry" "$gitignore" 2>/dev/null; then
      added+=("$entry")
    fi
  done

  if [ "${#added[@]}" -gt 0 ]; then
    {
      echo ""
      echo "# Specboot / Confluence export & local mirrors"
      for entry in "${added[@]}"; do
        echo "$entry"
      done
    } >> "$gitignore"
    echo "  [+] Updated .gitignore with: ${added[*]}"
  else
    echo "  [=] .gitignore already contains all required entries."
  fi
}

show_menu() {
  clear 2>/dev/null || true
  local mode_label="Greenfield Java 25 LTS (Hexagonal Architecture)"
  if [ "$MODE" = "legacy" ]; then
    mode_label="Legacy Java Migration (--legacy + openspec/config.yaml)"
  fi

  local sync_label="Symlinks / Junctions (standard)"
  if [ "$USE_COPY_MODE" = "true" ]; then
    sync_label="CopyMode (OneDrive-safe)"
  fi

  local onedrive_tag=""
  if is_onedrive_path "$TARGET_DIR"; then
    onedrive_tag="  [OneDrive detected]"
  fi

  echo "=================================================================="
  echo "   LIDR Specboot — Modern Java 25 Project Initializer (Bash)"
  echo "=================================================================="
  echo "  Specboot Root : $SPECBOOT_ROOT"
  echo "  Target Project: $TARGET_DIR$onedrive_tag"
  echo "------------------------------------------------------------------"
  echo "  Configuration Options (type number to toggle/edit):"
  echo ""
  echo "    [1] Target Directory    : $TARGET_DIR"
  echo "    [2] Project Mode        : $mode_label"
  echo "    [3] Run openspec init   : $(bool_label "$RUN_OPENSPEC")"
  echo "    [4] Agent Sync Mode     : $sync_label"
  echo "    [5] Copy base pom.xml   : $(bool_label "$COPY_BASE_POM") (only if pom.xml does not exist)"
  echo "    [6] Generate ./mvnw     : $(bool_label "$GEN_MVN_WRAPPER") (mvn wrapper:wrapper)"
  echo "    [7] Update .gitignore   : $(bool_label "$UPDATE_GITIGNORE") (dist/ + copy-mode mirrors)"
  echo "    [8] Initial Maven Check : $(bool_label "$RUN_VERIFY") (spotless + test-compile + test)"
  echo "    [9] Install mermaid-cli : $(bool_label "$INSTALL_MERMAID_CLI") (npm install -g @mermaid-js/mermaid-cli if missing)"
  echo ""
  echo "------------------------------------------------------------------"
  echo "  Quick Presets & Actions:"
  echo "    [G] Preset: Greenfield Java 25 (recommended)"
  echo "    [L] Preset: Legacy Java Migration (recommended)"
  echo "    [R] Run Initialization"
  echo "    [Q] Quit"
  echo "=================================================================="
}

run_initialization() {
  echo ""
  echo "Starting Specboot initialization..."

  if ! command -v node >/dev/null 2>&1; then
    echo "Error: Node.js is required to run Specboot (init.js) and OpenSpec. Install Node.js 20.19+." >&2
    exit 1
  fi

  if [ ! -d "$TARGET_DIR" ]; then
    read -r -p "Target directory '$TARGET_DIR' does not exist. Create it? (Y/n): " create_ans
    if [[ "$create_ans" =~ ^[Nn]$ ]]; then
      echo "Aborted by user."
      return 0
    fi
    mkdir -p "$TARGET_DIR"
  fi

  TARGET_DIR="$(cd "$TARGET_DIR" && pwd)"
  cd "$TARGET_DIR"

  # Step 1: Optional openspec init
  if [ "$RUN_OPENSPEC" = "true" ]; then
    echo ""
    echo "[Step 1] Checking OpenSpec..."
    if ! command -v openspec >/dev/null 2>&1; then
      echo "  [!] OpenSpec CLI not found in PATH. Install with: npm install -g @fission-ai/openspec@latest"
    elif [ -d "$TARGET_DIR/openspec" ]; then
      echo "  [=] openspec/ directory already exists. Skipping openspec init."
    else
      openspec init
    fi
  fi

  # Step 2: Run packages/specboot/bin/init.js
  echo ""
  echo "[Step 2] Running Specboot CLI installer..."
  if [ "$MODE" = "legacy" ]; then
    node "$INIT_JS" "$TARGET_DIR" --legacy
  else
    node "$INIT_JS" "$TARGET_DIR"
  fi

  # Step 3: Synchronize agents/skills (if Windows Git Bash -> invoke sync-agents.ps1; otherwise ensure mirror copies if CopyMode)
  echo ""
  echo "[Step 3] Synchronizing multi-agent configuration..."
  if is_git_bash_windows && [ -f "$TARGET_DIR/ai-specs/scripts/sync-agents.ps1" ]; then
    local ps_cmd="powershell"
    command -v pwsh >/dev/null 2>&1 && ps_cmd="pwsh"
    local ps_args=(-ExecutionPolicy Bypass -File "$TARGET_DIR/ai-specs/scripts/sync-agents.ps1")
    [ "$USE_COPY_MODE" = "true" ] && ps_args+=(-CopyMode)
    [ "$MODE" = "legacy" ] && ps_args+=(-LegacyMigration)
    "$ps_cmd" "${ps_args[@]}"
  elif [ "$USE_COPY_MODE" = "true" ] && [ -d "$TARGET_DIR/ai-specs/skills" ]; then
    for mirror in ".agent/skills" ".claude/skills" ".cursor/skills"; do
      mkdir -p "$TARGET_DIR/$mirror"
      for skill_dir in "$TARGET_DIR/ai-specs/skills"/*; do
        [ -d "$skill_dir" ] || continue
        local skill_name
        skill_name="$(basename "$skill_dir")"
        rm -rf "$TARGET_DIR/$mirror/$skill_name"
        cp -R "$skill_dir" "$TARGET_DIR/$mirror/$skill_name"
      done
    done
    echo "  [+] Copied canonical skills into .agent/skills, .claude/skills, and .cursor/skills (CopyMode)."
  else
    echo "  [=] Symlinks already created by init.js."
  fi

  # Step 4: Optional base pom.xml
  if [ "$COPY_BASE_POM" = "true" ]; then
    echo ""
    echo "[Step 4] Checking Maven pom.xml..."
    if [ -f "$TARGET_DIR/pom.xml" ]; then
      echo "  [=] pom.xml already exists. Leaving untouched."
    elif [ -f "$TARGET_DIR/docs/templates/pom.xml" ]; then
      cp "$TARGET_DIR/docs/templates/pom.xml" "$TARGET_DIR/pom.xml"
      echo "  [+] Copied baseline Java 25 pom.xml to project root."
    else
      echo "  [!] Template pom.xml not found at docs/templates/pom.xml."
    fi
  fi

  # Step 5: Optional Maven Wrapper
  if [ "$GEN_MVN_WRAPPER" = "true" ]; then
    echo ""
    echo "[Step 5] Checking Maven Wrapper (./mvnw)..."
    if [ -f "$TARGET_DIR/mvnw" ]; then
      echo "  [=] ./mvnw already exists. Skipping."
    elif [ ! -f "$TARGET_DIR/pom.xml" ]; then
      echo "  [!] No pom.xml found in '$TARGET_DIR'. Skipping mvn wrapper:wrapper."
    elif ! command -v mvn >/dev/null 2>&1; then
      echo "  [!] Apache Maven ('mvn') not found in PATH. Install Maven or generate wrapper manually."
    else
      mvn wrapper:wrapper
      chmod +x "$TARGET_DIR/mvnw" 2>/dev/null || true
    fi
  fi

  # Step 6: Optional .gitignore update
  if [ "$UPDATE_GITIGNORE" = "true" ]; then
    echo ""
    echo "[Step 6] Updating .gitignore..."
    if [ "$USE_COPY_MODE" = "true" ]; then
      add_gitignore_entries "$TARGET_DIR" "dist/" ".agent/skills/" ".claude/skills/" ".cursor/skills/"
    else
      add_gitignore_entries "$TARGET_DIR" "dist/"
    fi
  fi

  # Step 7: Optional mermaid-cli installation (for SVG diagram rendering in /export-confluence)
  if [ "$INSTALL_MERMAID_CLI" = "true" ]; then
    echo ""
    echo "[Step 7] Checking mermaid-cli (mmdc for SVG diagrams)..."
    if command -v mmdc >/dev/null 2>&1; then
      echo "  [=] mermaid-cli (mmdc) is already installed. Skipping."
    elif ! command -v npm >/dev/null 2>&1; then
      echo "  [!] npm not found in PATH. Cannot install @mermaid-js/mermaid-cli automatically."
    else
      echo "  [~] Installing @mermaid-js/mermaid-cli globally..."
      if npm install -g @mermaid-js/mermaid-cli; then
        echo "  [+] Installed @mermaid-js/mermaid-cli globally (mmdc ready for SVG export)."
      else
        echo "  [!] Failed to install @mermaid-js/mermaid-cli. Install manually later with: npm install -g @mermaid-js/mermaid-cli"
      fi
    fi
  fi

  # Step 8: Optional initial Maven check
  if [ "$RUN_VERIFY" = "true" ]; then
    echo ""
    echo "[Step 8] Running initial Maven verification..."
    if [ -x "$TARGET_DIR/mvnw" ]; then
      "$TARGET_DIR/mvnw" spotless:apply test-compile
      "$TARGET_DIR/mvnw" test
    elif command -v mvn >/dev/null 2>&1 && [ -f "$TARGET_DIR/pom.xml" ]; then
      mvn spotless:apply test-compile
      mvn test
    else
      echo "  [!] Skipping verification: neither ./mvnw nor mvn with pom.xml is available."
    fi
  fi

  echo ""
  echo "=================================================================="
  echo "  Initialization completed for: $TARGET_DIR"
  echo "=================================================================="
  if [ "$MODE" = "legacy" ]; then
    echo "  Next step (Legacy Migration):"
    echo "    Open this repo in Antigravity or GitHub Copilot and run the"
    echo "    'setup-legacy-migration' skill to customize openspec/config.yaml."
  else
    echo "  Next step (Greenfield Java 25):"
    echo "    1. Customize groupId/artifactId in pom.xml (uncomment Spring Boot 4.2+ if needed)."
    echo "    2. Start your first feature with /enrich-us -> /ff -> /apply."
  fi
  echo "    3. Export docs for manual Confluence upload anytime with /export-confluence."
  echo ""
}

# Interactive Menu Loop
while true; do
  show_menu
  read -r -p "Select an option: " choice
  choice="$(echo "$choice" | tr '[:lower:]' '[:upper:]' | xargs)"

  case "$choice" in
    1)
      read -r -p "Enter target project path (leave blank to keep current): " new_path
      if [ -n "$new_path" ]; then
        TARGET_DIR="$new_path"
        if is_onedrive_path "$TARGET_DIR"; then
          USE_COPY_MODE="true"
        fi
      fi
      ;;
    2)
      if [ "$MODE" = "greenfield" ]; then
        MODE="legacy"
        COPY_BASE_POM="false"
      else
        MODE="greenfield"
        COPY_BASE_POM="true"
      fi
      ;;
    3) RUN_OPENSPEC="$(toggle_bool "$RUN_OPENSPEC")" ;;
    4) USE_COPY_MODE="$(toggle_bool "$USE_COPY_MODE")" ;;
    5) COPY_BASE_POM="$(toggle_bool "$COPY_BASE_POM")" ;;
    6) GEN_MVN_WRAPPER="$(toggle_bool "$GEN_MVN_WRAPPER")" ;;
    7) UPDATE_GITIGNORE="$(toggle_bool "$UPDATE_GITIGNORE")" ;;
    8) RUN_VERIFY="$(toggle_bool "$RUN_VERIFY")" ;;
    9) INSTALL_MERMAID_CLI="$(toggle_bool "$INSTALL_MERMAID_CLI")" ;;
    G)
      MODE="greenfield"
      RUN_OPENSPEC="true"
      if is_onedrive_path "$TARGET_DIR"; then USE_COPY_MODE="true"; else USE_COPY_MODE="false"; fi
      COPY_BASE_POM="true"
      GEN_MVN_WRAPPER="true"
      UPDATE_GITIGNORE="true"
      INSTALL_MERMAID_CLI="true"
      RUN_VERIFY="false"
      ;;
    L)
      MODE="legacy"
      RUN_OPENSPEC="true"
      if is_onedrive_path "$TARGET_DIR"; then USE_COPY_MODE="true"; else USE_COPY_MODE="false"; fi
      COPY_BASE_POM="false"
      GEN_MVN_WRAPPER="true"
      UPDATE_GITIGNORE="true"
      INSTALL_MERMAID_CLI="true"
      RUN_VERIFY="false"
      ;;
    R)
      run_initialization
      break
      ;;
    Q)
      echo "Exiting without changes."
      exit 0
      ;;
    *)
      echo "Invalid option '$choice'. Press Enter to continue..."
      read -r
      ;;
  esac
done
