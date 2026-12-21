#!/usr/bin/env bash
# Usage: ./install.sh [--dry-run] [layer[,layer]]
#   ./install.sh                 base, plus any previously saved layers
#   ./install.sh work            base + work, remembered for next time
#   ./install.sh --dry-run work  preview only
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

# Everything runs from main so bash reads the whole script before starting,
# which matters when it is piped from curl.
main() {
  local dry_run="" layers="" arg
  for arg in "$@"; do
    case "$arg" in
      -n|--dry-run) dry_run=1 ;;
      -h|--help) echo "Usage: ./install.sh [--dry-run] [layer[,layer]]"; exit 0 ;;
      -*) die "unknown option: $arg" ;;
      *) [ -z "$layers" ] || die "separate layers with commas: work,personal"
         layers="$arg" ;;
    esac
  done

  [ "$(uname -s)" = Darwin ] && [ "$(uname -m)" = arm64 ] || die "this setup targets Apple Silicon Macs"
  if ! xcode-select -p >/dev/null 2>&1; then
    [ -n "$dry_run" ] || xcode-select --install || true
    die "Apple's Command Line Tools are required. Install them, then run this again."
  fi

  # When piped from curl there is no checkout yet: clone, then run from there.
  local src="${BASH_SOURCE[0]:-}" repo=""
  [ -z "$src" ] || repo="$(cd "$(dirname "$src")" && pwd)"
  if [ -z "$repo" ] || [ ! -f "$repo/config.toml" ]; then
    repo="${DOTFILES_DIR:-$HOME/Workspace/dotfiles}"
    [ -d "$repo/.git" ] || git clone https://github.com/gpoliko/dotfiles.git "$repo"
    exec "$repo/install.sh" "$@"
  fi

  local layer
  for layer in ${layers//,/ }; do
    [ -f "$repo/config.$layer.toml" ] || die "no such layer: config.$layer.toml"
  done

  export PATH="$HOME/.local/bin:$PATH"
  local mise="mise"
  if ! command -v mise >/dev/null; then
    if [ -n "$dry_run" ]; then
      # Preview with a temporary copy of mise, removed afterwards.
      preview_tmp="$(mktemp -d)"
      trap 'rm -rf "$preview_tmp"' EXIT
      mise="$preview_tmp/mise"
      curl -fsSL https://mise.run | MISE_INSTALL_PATH="$mise" MISE_INSTALL_HELP=0 sh
      export MISE_DATA_DIR="$preview_tmp/data" MISE_CACHE_DIR="$preview_tmp/cache" MISE_STATE_DIR="$preview_tmp/state"
    else
      curl -fsSL https://mise.run | MISE_INSTALL_HELP=0 sh
    fi
  fi

  [ -z "$layers" ] || export MISE_ENV="$layers"

  # mise will not replace real files with links, so the real run moves these aside.
  local shell_files=".zshenv .zprofile .zshrc" file backup

  if [ -n "$dry_run" ]; then
    for file in $shell_files; do
      if [ -e "$HOME/$file" ] && [ ! -L "$HOME/$file" ]; then
        echo "would back up ~/$file before linking the new one"
      fi
    done
    # --force-dotfiles only stops the preview halting on those files; a dry run changes nothing.
    MISE_CONFIG_DIR="$repo" "$mise" bootstrap --dry-run --force-dotfiles
    exit 0
  fi

  # Creating /opt/homebrew needs your password, which needs a terminal to ask in.
  if [ ! -d /opt/homebrew ] && [ ! -t 1 ] && ! sudo -n true 2>/dev/null; then
    die "the first install must run in a terminal window, so it can ask for your password"
  fi

  # Link this repo as mise's global config.
  local link="$HOME/.config/mise"
  mkdir -p "$HOME/.config"
  if [ -L "$link" ]; then
    [ "$(cd "$link" 2>/dev/null && pwd -P)" = "$(cd "$repo" && pwd -P)" ] \
      || die "$link already points to $(readlink "$link")"
  elif [ -e "$link" ]; then
    die "$link already exists. Move it aside, then run this again."
  else
    ln -s "$repo" "$link"
  fi

  for file in $shell_files; do
    if [ -e "$HOME/$file" ] && [ ! -L "$HOME/$file" ]; then
      backup="$HOME/$file.backup.$(date +%Y%m%d%H%M%S)"
      mv "$HOME/$file" "$backup"
      echo "Backed up ~/$file to $backup"
    fi
  done

  cd "$HOME"
  if [ -n "$layers" ]; then
    mise bootstrap --save-env
  else
    mise bootstrap
  fi

  # bat (and delta) only see the Tokyo Night theme after bat rebuilds its cache.
  mise exec -- bat cache --build >/dev/null || echo "Could not build bat's theme cache; bat and delta will use their default colours."

  setup_ssh "$repo"

  echo "Done. Open a new terminal. Start containers with: colima start"
}

# Make sure there is an SSH key and a GitHub entry in ~/.ssh/config.
# Existing keys and existing GitHub entries are left alone.
setup_ssh() {
  local repo="$1" key="" pub created=""
  for pub in "$HOME"/.ssh/id_*.pub; do
    if [ -e "$pub" ]; then key="${pub%.pub}"; break; fi
  done

  if [ -z "$key" ]; then
    if [ ! -t 1 ]; then
      echo "No SSH key found. Run ./install.sh from a terminal to create one."
      return 0
    fi
    key="$HOME/.ssh/id_ed25519"
    mkdir -p "$HOME/.ssh" && chmod 700 "$HOME/.ssh"
    echo "Creating an SSH key. Choose a passphrase when asked."
    ssh-keygen -t ed25519 -f "$key" -C "$(id -un)@$(scutil --get LocalHostName)"
    created=1
  fi

  if ! grep -qE '^Host[[:space:]].*github\.com' "$HOME/.ssh/config" 2>/dev/null; then
    printf '\nHost github.com\n  AddKeysToAgent yes\n  IgnoreUnknown UseKeychain\n  UseKeychain yes\n  IdentityFile %s\n' \
      "~/.ssh/$(basename "$key")" >> "$HOME/.ssh/config"
    chmod 600 "$HOME/.ssh/config"
  fi

  if [ -n "$created" ]; then
    ssh-add --apple-use-keychain "$key" || true
    pbcopy < "$key.pub" || true
    echo
    echo "New SSH key created. The public key is on your clipboard."
    echo "Add it to GitHub: https://github.com/settings/ssh/new"
    if git -C "$repo" remote get-url origin 2>/dev/null | grep -q '^https://'; then
      echo "Then, to push changes from this Mac:"
      echo "  git -C $repo remote set-url origin git@github.com:gpoliko/dotfiles.git"
    fi
    echo
  fi
}

main "$@"
