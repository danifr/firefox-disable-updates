#!/usr/bin/env bash
#
# disable-updates.sh
# Disables Firefox automatic updates on macOS and Linux.
#
# macOS: uses `defaults write` to set enterprise policies
#        (per https://github.com/mozilla/policy-templates/blob/master/mac/README.md)
# Linux: places policies.json in Firefox's distribution directory
#
# Usage:
#   ./disable-updates.sh          # Install policy (disable updates)
#   ./disable-updates.sh --revert # Remove policy (re-enable updates)
#

set -euo pipefail

POLICY_CONTENT='{
  "policies": {
    "ManualAppUpdateOnly": true,
    "AppAutoUpdate": false
  }
}'

# --- Detect OS ---

detect_os() {
  OS="$(uname -s)"
  case "$OS" in
    Darwin) DISTRO="macOS" ;;
    Linux)  DISTRO="Linux" ;;
    *)
      echo "Error: Unsupported OS '$OS'. Use disable-updates.ps1 for Windows."
      exit 1
      ;;
  esac
}

# --- macOS: Install via defaults write ---

install_macos() {
  echo "Using macOS defaults system (official Mozilla method)."
  echo "  Ref: https://github.com/mozilla/policy-templates/blob/master/mac/README.md"
  echo ""

  # Check if already configured
  local current
  current=$(defaults read /Library/Preferences/org.mozilla.firefox ManualAppUpdateOnly 2>/dev/null || echo "")
  if [ "$current" = "1" ]; then
    echo "  Updates already configured (manual-only mode)."
    echo ""
    echo "---"
    echo "Firefox background updates are already disabled."
    echo "Verify at: about:policies"
    return 0
  fi

  echo "  Enabling enterprise policies..."
  sudo defaults write /Library/Preferences/org.mozilla.firefox EnterprisePoliciesEnabled -bool true

  echo "  Setting ManualAppUpdateOnly = true..."
  sudo defaults write /Library/Preferences/org.mozilla.firefox ManualAppUpdateOnly -bool true

  echo "  Setting AppAutoUpdate = false..."
  sudo defaults write /Library/Preferences/org.mozilla.firefox AppAutoUpdate -bool false

  echo ""
  echo "  Done."
  echo ""
  echo "---"
  echo "Firefox background updates and notifications are now disabled."
  echo "You can still update manually via Help > About Firefox."
  echo "Restart Firefox for the change to take effect."
  echo "Verify at: about:policies"
}

# --- macOS: Revert ---

revert_macos() {
  echo "Removing Firefox policy preferences..."
  echo ""

  sudo defaults delete /Library/Preferences/org.mozilla.firefox EnterprisePoliciesEnabled 2>/dev/null && echo "  Removed EnterprisePoliciesEnabled" || true
  sudo defaults delete /Library/Preferences/org.mozilla.firefox ManualAppUpdateOnly 2>/dev/null && echo "  Removed ManualAppUpdateOnly" || true
  sudo defaults delete /Library/Preferences/org.mozilla.firefox DisableAppUpdate 2>/dev/null && echo "  Removed DisableAppUpdate" || true
  sudo defaults delete /Library/Preferences/org.mozilla.firefox AppAutoUpdate 2>/dev/null && echo "  Removed AppAutoUpdate" || true

  echo ""
  echo "Done. Firefox updates are re-enabled."
  echo "Restart Firefox for the change to take effect."
}

# --- Linux: Detect installation paths ---

detect_linux_paths() {
  CANDIDATES=()

  # Standard install
  [ -d "/usr/lib/firefox" ] && CANDIDATES+=("/usr/lib/firefox/distribution")
  [ -d "/usr/lib64/firefox" ] && CANDIDATES+=("/usr/lib64/firefox/distribution")

  # Debian/Ubuntu alternate
  [ -d "/etc/firefox" ] && CANDIDATES+=("/etc/firefox/policies")

  # Snap
  if command -v snap &>/dev/null && snap list firefox &>/dev/null 2>&1; then
    CANDIDATES+=("/etc/firefox/policies")
  fi

  # Flatpak
  local flatpak_dir="/var/lib/flatpak/app/org.mozilla.firefox/current/active/files/lib/firefox/distribution"
  [ -d "/var/lib/flatpak/app/org.mozilla.firefox" ] && CANDIDATES+=("$flatpak_dir")

  # Fallback if nothing detected
  if [ ${#CANDIDATES[@]} -eq 0 ]; then
    CANDIDATES=("/usr/lib/firefox/distribution" "/etc/firefox/policies")
  fi
}

# --- Linux: Install policies.json ---

install_linux() {
  detect_linux_paths

  local installed=false

  for dir in "${CANDIDATES[@]}"; do
    local target="$dir/policies.json"

    echo "Target: $target"

    if [ -f "$target" ]; then
      if grep -q "DisableAppUpdate" "$target"; then
        echo "  Updates already disabled at this location."
        installed=true
        continue
      else
        echo "  Existing policy found. Backing up to: ${target}.bak"
        sudo cp "$target" "${target}.bak"
      fi
    fi

    echo "  Creating directory (if needed)..."
    sudo mkdir -p "$dir"

    echo "  Writing policies.json..."
    echo "$POLICY_CONTENT" | sudo tee "$target" > /dev/null

    echo "  Done."
    installed=true
    echo ""
    break
  done

  if [ "$installed" = true ]; then
    echo "---"
    echo "Firefox background updates and notifications are now disabled."
    echo "You can still update manually via Help > About Firefox."
    echo "Restart Firefox for the change to take effect."
    echo "Verify at: about:policies"
  else
    echo "Error: Could not find a valid Firefox installation path."
    exit 1
  fi
}

# --- Linux: Revert ---

revert_linux() {
  detect_linux_paths

  echo "Looking for installed policies to remove..."
  echo ""

  local found=false

  for dir in "${CANDIDATES[@]}"; do
    local target="$dir/policies.json"

    if [ -f "$target" ] && grep -q "DisableAppUpdate" "$target"; then
      echo "Removing: $target"
      sudo rm "$target"
      found=true

      if [ -f "${target}.bak" ]; then
        echo "Restoring backup: ${target}.bak"
        sudo mv "${target}.bak" "$target"
      fi
    fi
  done

  if [ "$found" = true ]; then
    echo ""
    echo "Done. Firefox updates are re-enabled."
    echo "Restart Firefox for the change to take effect."
  else
    echo "No update-disabling policy found. Updates are already enabled."
  fi
}

# --- Main ---

detect_os
echo "Detected OS: $DISTRO"
echo ""

case "${1:-}" in
  --revert|--undo)
    case "$DISTRO" in
      macOS) revert_macos ;;
      Linux) revert_linux ;;
    esac
    ;;
  --help|-h)
    echo "Usage: $0 [--revert]"
    echo ""
    echo "  (no args)   Disable Firefox automatic updates"
    echo "  --revert    Re-enable Firefox automatic updates"
    ;;
  *)
    case "$DISTRO" in
      macOS) install_macos ;;
      Linux) install_linux ;;
    esac
    ;;
esac
