#!/bin/bash

# ==============================================================================
# macOS Development Environment Setup Script
# ==============================================================================
# This script automates the installation and configuration of development tools
# and environment settings for a new macOS system.
# ==============================================================================

set -e # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
DIM='\033[2m'
NC='\033[0m' # No Color

# Configuration flags (0 = no, 1 = yes)
SKIP_HOMEBREW=0
SKIP_APPS=0
SKIP_SHELL=0
SKIP_GIT_COMPLETION=0
SKIP_MACOS=0
INTERACTIVE=1

# Git identity offered as the prompt default when nothing is configured yet
DEFAULT_GIT_NAME="Vladimir Sorokin"
DEFAULT_GIT_EMAIL="v.sorokin@hey.com"

# ==============================================================================
# Helper Functions
# ==============================================================================

print_step() {
  echo -e "\n${BLUE}==>${NC} ${GREEN}$1${NC}"
}

print_info() {
  echo -e "${BLUE}ℹ${NC} $1"
}

print_warning() {
  echo -e "${YELLOW}⚠${NC} $1"
}

print_error() {
  echo -e "${RED}✗${NC} $1"
}

print_success() {
  echo -e "${GREEN}✓${NC} $1"
}

# Returns 0 when prompting is possible. Anything piped (curl | bash) or
# --non-interactive takes documented defaults instead of blocking on read.
can_prompt() {
  [ $INTERACTIVE -eq 1 ] && [ -t 0 ]
}

# Reads a single keypress and echoes a name for it: up, down, enter, space or
# the literal character.
read_key() {
  local k rest
  IFS= read -rsn1 k 2>/dev/null || return 1
  case $k in
  '' | $'\r') printf 'enter' ;;
  ' ') printf 'space' ;;
  $'\e')
    # bash 3.2 (stock on macOS) rejects a fractional read -t, so a lone Esc
    # cannot be told apart by timing. Arrows send ESC [ A in one burst, so
    # just take the two bytes; Esc is not bound to anything as a result.
    IFS= read -rsn2 rest 2>/dev/null
    case $rest in
    '[A') printf 'up' ;;
    '[B') printf 'down' ;;
    *) printf 'other' ;;
    esac
    ;;
  *) printf '%s' "$k" ;;
  esac
}

# Single-keypress confirm. Enter takes the default.
ask_yes_no() {
  local question="$1"
  local default="${2:-y}"
  local prompt key

  if ! can_prompt; then
    [ "$default" = "y" ]
    return $?
  fi

  if [ "$default" = "y" ]; then
    prompt="[Y/n]"
  else
    prompt="[y/N]"
  fi

  while true; do
    printf "${BLUE}?${NC} %s ${DIM}%s${NC} " "$question" "$prompt"
    key=$(read_key)
    case $key in
    y | Y)
      printf "${GREEN}yes${NC}\n"
      return 0
      ;;
    n | N)
      printf "no\n"
      return 1
      ;;
    enter)
      if [ "$default" = "y" ]; then
        printf "${GREEN}yes${NC}\n"
        return 0
      fi
      printf "no\n"
      return 1
      ;;
    *) printf "\n" ;;
    esac
  done
}

# Prompts for a value and echoes it. read -p writes the prompt to stderr, so the
# result stays clean for command substitution.
ask_value() {
  local question="$1"
  local default="$2"
  local answer

  if ! can_prompt; then
    echo "$default"
    return
  fi

  read -rp "$question [$default]: " answer
  echo "${answer:-$default}"
}

# Arrow-key multi-select. Echoes the chosen items space-separated.
# Usage: ask_multi "Header" "name:1" "name:0" ...  where :1 means preselected.
# Rendering goes to stderr so the result can be captured with $(...).
ask_multi() {
  local header="$1"
  shift
  local items=() marks=() i cur=0 key n box out

  for i in "$@"; do
    items+=("${i%:*}")
    marks+=("${i##*:}")
  done
  n=${#items[@]}

  if ! can_prompt; then
    for ((i = 0; i < n; i++)); do
      [ "${marks[$i]}" = "1" ] && out="$out ${items[$i]}"
    done
    printf '%s' "${out# }"
    return
  fi

  # The list must never be taller than the window, otherwise it scrolls and the
  # cuu1 redraw below starts overwriting the wrong rows. Show a moving window.
  local rows vis top=0 picked
  rows=$(tput lines 2>/dev/null) || rows=24
  vis=$((rows - 4))
  [ $vis -lt 3 ] && vis=3
  [ $vis -gt $n ] && vis=$n

  printf "${BLUE}?${NC} %s\n" "$header" >&2
  printf "${DIM}  arrows - move, space - toggle, a - all, enter - confirm, q - skip${NC}\n" >&2
  tput civis >&2

  while true; do
    # Keep the cursor inside the window
    [ $cur -lt $top ] && top=$cur
    [ $cur -ge $((top + vis)) ] && top=$((cur - vis + 1))

    for ((i = top; i < top + vis; i++)); do
      if [ "${marks[$i]}" = "1" ]; then box="${GREEN}[x]${NC}"; else box="[ ]"; fi
      if [ $i -eq $cur ]; then
        printf "  ${GREEN}>${NC} %b %s\n" "$box" "${items[$i]}" >&2
      else
        printf "    %b %s\n" "$box" "${items[$i]}" >&2
      fi
    done

    picked=0
    for ((i = 0; i < n; i++)); do
      [ "${marks[$i]}" = "1" ] && picked=$((picked + 1))
    done
    printf "${DIM}  %d-%d of %d, %d selected${NC}\n" \
      $((top + 1)) $((top + vis)) "$n" "$picked" >&2

    key=$(read_key)
    case $key in
    up) [ $cur -gt 0 ] && cur=$((cur - 1)) ;;
    down) [ $cur -lt $((n - 1)) ] && cur=$((cur + 1)) ;;
    space)
      if [ "${marks[$cur]}" = "1" ]; then marks[$cur]=0; else marks[$cur]=1; fi
      ;;
    a | A) for ((i = 0; i < n; i++)); do marks[$i]=1; done ;;
    enter) break ;;
    q | Q)
      tput cnorm >&2
      return 1
      ;;
    esac

    # Redraw in place: vis item rows plus the counter row
    for ((i = 0; i <= vis; i++)); do
      tput cuu1 >&2
      tput el >&2
    done
  done

  tput cnorm >&2
  for ((i = 0; i < n; i++)); do
    [ "${marks[$i]}" = "1" ] && out="$out ${items[$i]}"
  done
  printf '%s' "${out# }"
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

# ==============================================================================
# Installation Functions
# ==============================================================================

install_xcode_clt() {
  print_step "Checking Xcode Command Line Tools"

  if xcode-select -p >/dev/null 2>&1; then
    print_success "Command Line Tools already installed"
    return
  fi

  # The Homebrew installer is supposed to handle this, but on a clean system
  # it did not, so install explicitly before anything needs a compiler or git
  print_info "Installing Command Line Tools, confirm the system dialog..."
  xcode-select --install >/dev/null 2>&1 || true

  # The installer runs as a separate GUI process; wait for it to finish
  until xcode-select -p >/dev/null 2>&1; do
    sleep 5
  done

  print_success "Command Line Tools installed"
}

install_homebrew() {
  if [ $SKIP_HOMEBREW -eq 1 ]; then
    print_info "Skipping Homebrew installation"
    return
  fi

  print_step "Installing Homebrew"

  if command_exists brew; then
    print_success "Homebrew already installed"
    return
  fi

  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  # Add Homebrew to PATH for Apple Silicon Macs
  if [[ $(uname -m) == 'arm64' ]]; then
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >>~/.zprofile
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi

  print_success "Homebrew installed"
}

install_homebrew_packages() {
  if [ $SKIP_APPS -eq 1 ]; then
    print_info "Skipping Homebrew packages installation"
    return
  fi

  print_step "Installing Homebrew packages"

  brew update

  # Install CLI tools
  print_info "Installing CLI tools..."
  # git shadows the older Apple one because .zshrc already puts
  # /opt/homebrew/bin first. curl is keg-only and needs its own PATH entry,
  # which .zshrc also adds.
  # colima only provides the container runtime; the docker client, its plugins
  # and the Keychain credential helper are separate formulas.
  brew install mise thefuck gnupg git tlrc translate-shell neovim \
    zsh-autosuggestions zsh-syntax-highlighting fd sk ripgrep eza procs \
    lazygit lazysql ec gitlogue curl yazi ffmpeg sevenzip poppler \
    ast-grep bat btop dua-cli gping tokei \
    gh git-cliff gitleaks glow leaf-markdown-viewer golangci-lint goreleaser \
    actionlint unar pnpm lla tele colima docker docker-compose docker-buildx \
    docker-credential-helper uv

  # The docker CLI only looks for plugins in its own directories, not in the
  # Homebrew prefix. Links make `docker compose` and `docker buildx` work
  # without editing ~/.docker/config.json.
  print_info "Linking Docker CLI plugins..."
  local plugin
  mkdir -p "$HOME/.docker/cli-plugins"
  for plugin in docker-compose docker-buildx; do
    ln -sfn "$(brew --prefix)/lib/docker/cli-plugins/$plugin" \
      "$HOME/.docker/cli-plugins/$plugin"
  done

  # Since Homebrew 6 third-party taps must be trusted before anything loads
  # them, and `brew tap` loads every formula right after cloning to validate
  # the tap. Trusting afterwards is too late: the tap fails with
  # "invalid syntax in tap!". So trust first, then tap.

  # tele-beta, downprint, bulkhead and vicus live in the custom tap (stable
  # tele comes from homebrew-core)
  brew trust --tap sorokin-vladimir/tap
  brew tap sorokin-vladimir/tap
  brew install tele-beta downprint bulkhead vicus

  # The aven tap has both a formula and a cask under the same name, so ask for
  # the formula explicitly
  brew trust --tap raine/aven
  brew tap raine/aven
  brew install --formula raine/aven/aven

  # weathr lives in its own tap, not in homebrew-core
  brew trust --tap veirt/veirt
  brew tap veirt/veirt
  brew install weathr

  # lsoff lives in its own tap, not in homebrew-core
  brew trust --tap yutat23/tap
  brew tap yutat23/tap
  brew install lsoff

  # Rustyard finds Rust alternatives and can point old command names at them
  brew trust --tap rustyardorg/tap
  brew tap rustyardorg/tap
  brew install --cask rustyardorg/tap/rustyard

  echo ""
  # Install Claude Code CLI (terminal-based AI coding assistant)
  if ask_yes_no "Install Claude Code CLI (native install)?"; then
    print_info "Installing Claude Code CLI..."
    curl -fsSL https://claude.ai/install.sh | bash
    print_success "Claude Code CLI installed to ~/.local/bin/claude"
    print_info "Run 'claude auth login' to authenticate"
  fi

  echo ""
  # Install fonts (required for terminal theme)
  if ask_yes_no "Install Nerd Fonts (required for custom zsh theme)?"; then
    print_info "Installing Nerd Fonts..."
    brew install --cask font-monaspice-nerd-font
    print_success "Monaspace Nerd Font installed"
    print_info "Ghostty config uses it: font-family = \"MonaspiceNe Nerd Font Mono\", font-style = Light"
  fi

  echo ""
  # Casks are picked individually; the ":1"/":0" suffix is the default state,
  # which is also what --non-interactive installs.
  # The || true matters: q returns 1 from ask_multi and set -e would kill
  # the whole script on the assignment
  local casks
  casks=$(ask_multi "Select GUI applications to install:" \
    "ghostty:1" "claude:1" "asyar:1" "zed:1" \
    "keepassxc:1" "hey-desktop:1" "spotify:1" "telegram:1" "vlc:1" \
    "firefox:1" "zen:1" "ungoogled-chromium:1" "ladybird:1" \
    "dbeaver-community:1" "bruno:1" \
    "logseq:1" "simplenote:1" "anki:1" \
    "neohtop:1" "claude-usage-tracker:1" \
    "discord:0" "transmission:0" "tunnelblick:0" "zoom:0") || true

  if [ -n "$casks" ]; then
    print_info "Installing GUI applications..."
    # The tracker lives in a third-party tap; only tap when it was picked
    case " $casks " in
    *" claude-usage-tracker "*)
      # Trust before tapping, see the note above the formula taps
      brew trust --tap hamed-elfayome/claude-usage
      brew tap hamed-elfayome/claude-usage
      ;;
    esac
    # Word splitting is intentional: $casks is a space-separated cask list
    brew install --cask $casks
  else
    print_info "No GUI applications selected"
  fi

  print_success "Homebrew packages installed"
}

install_ohmyzsh() {
  if [ $SKIP_SHELL -eq 1 ]; then
    print_info "Skipping Oh My Zsh installation"
    return
  fi

  print_step "Installing Oh My Zsh"

  if [ -d "$HOME/.oh-my-zsh" ]; then
    print_success "Oh My Zsh already installed"
    return
  fi

  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

  print_success "Oh My Zsh installed"
}

copy_config_files() {
  print_step "Copying configuration files"

  local script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  local repo_root="$(cd "$script_dir/.." && pwd)"

  # Backup existing .zshrc if it exists
  if [ -f "$HOME/.zshrc" ]; then
    print_warning "Backing up existing .zshrc to .zshrc.backup"
    cp "$HOME/.zshrc" "$HOME/.zshrc.backup"
  fi

  # Copy .zshrc (from root)
  print_info "Copying .zshrc..."
  cp "$repo_root/.zshrc" "$HOME/.zshrc"

  # Copy custom theme (from shell/)
  print_info "Copying custom zsh theme..."
  mkdir -p "$HOME/.oh-my-zsh/custom/themes"
  cp "$repo_root/shell/sorokin.zsh-theme" "$HOME/.oh-my-zsh/custom/themes/"

  # Copy Ghostty config (from terminal/). Look for the app itself: the cask does
  # not link a ghostty command, it is only in PATH inside Ghostty's own shell
  if [ -d "/Applications/Ghostty.app" ] || [ -d "$HOME/Applications/Ghostty.app" ] ||
    command_exists ghostty; then
    print_info "Copying Ghostty config..."
    local ghostty_config_dir="$HOME/Library/Application Support/com.mitchellh.ghostty"
    local ghostty_config="$ghostty_config_dir/config.ghostty"
    mkdir -p "$ghostty_config_dir"
    if [ -f "$ghostty_config" ]; then
      print_warning "Backing up existing Ghostty config to config.ghostty.backup"
      cp "$ghostty_config" "$ghostty_config.backup"
    fi
    cp "$repo_root/terminal/config" "$ghostty_config"
  else
    print_warning "Ghostty not found, skipping its config"
  fi

  # Copy Yazi config (from yazi/)
  print_info "Copying Yazi config..."
  local yazi_config="$HOME/.config/yazi/yazi.toml"
  mkdir -p "$HOME/.config/yazi"
  if [ -f "$yazi_config" ] && ! cmp -s "$repo_root/yazi/yazi.toml" "$yazi_config"; then
    print_warning "Backing up existing Yazi config to yazi.toml.backup"
    cp "$yazi_config" "$yazi_config.backup"
  fi
  cp "$repo_root/yazi/yazi.toml" "$yazi_config"

  # Copy Neovim configs (from nvim/config/ and nvim/plugins/)
  if ask_yes_no "Copy Neovim configuration files?"; then
    # The repo only holds overrides; init.lua and lua/config/lazy.lua, which
    # bootstrap lazy.nvim and LazyVim, come from the starter
    if [ ! -f "$HOME/.config/nvim/init.lua" ]; then
      print_info "Installing LazyVim starter..."
      local starter
      starter="$(mktemp -d)"
      git clone -q --depth 1 https://github.com/LazyVim/starter "$starter"
      rm -rf "$starter/.git"
      mkdir -p "$HOME/.config/nvim"
      # --ignore-existing keeps files an earlier partial run already copied.
      # Not cp -n: newer macOS makes it exit 1 on skipped files, tripping set -e
      rsync -a --ignore-existing "$starter/" "$HOME/.config/nvim/"
      rm -rf "$starter"
    fi

    print_info "Copying Neovim configs..."
    mkdir -p "$HOME/.config/nvim/lua/config"
    cp "$repo_root/nvim/config/"*.lua "$HOME/.config/nvim/lua/config/"

    mkdir -p "$HOME/.config/nvim/lua/plugins"
    cp "$repo_root/nvim/plugins/"*.lua "$HOME/.config/nvim/lua/plugins/"

    cp "$repo_root/nvim/lazyvim.json" "$HOME/.config/nvim/lazyvim.json"
  fi

  print_success "Configuration files copied"
}

setup_git() {
  print_step "Setting up Git"

  local current_name current_email name email
  current_name="$(git config --global user.name 2>/dev/null || true)"
  current_email="$(git config --global user.email 2>/dev/null || true)"

  if [ -n "$current_name" ] && [ -n "$current_email" ]; then
    print_info "Current: $current_name <$current_email>"
  fi

  # Keep whatever is already configured; fall back to the repo owner's identity
  # only on a machine where Git has never been set up
  name="${current_name:-$DEFAULT_GIT_NAME}"
  email="${current_email:-$DEFAULT_GIT_EMAIL}"

  if [ $INTERACTIVE -eq 1 ]; then
    print_info "Press Enter to keep the default"
    name="$(ask_value "Git user name" "$name")"
    email="$(ask_value "Git user email" "$email")"
  elif [ -z "$current_name" ] || [ -z "$current_email" ]; then
    print_warning "Non-interactive mode: falling back to $name <$email>"
    print_warning "Run without --non-interactive, or fix it with: git config --global user.email you@example.com"
  fi

  git config --global user.name "$name"
  git config --global user.email "$email"
  print_success "Git user configured: $name <$email>"

  # Set up git editor
  print_info "Setting up nvim as default Git editor..."
  git config --global core.editor "nvim"

  # Set up git alias for force push
  print_info "Setting up git alias 'please' for force-with-lease..."
  git config --global alias.please 'push --force-with-lease'

  print_success "Git configured"
}

# Turns signing on only when a usable secret key is present: with gpgsign set and
# no key, every commit would fail.
setup_git_signing() {
  print_step "Setting up commit signing"

  if ! command_exists gpg; then
    print_warning "gpg not found, skipping"
    return
  fi

  local email key keys count
  email="$(git config --global user.email 2>/dev/null || true)"
  key="$(git config --global user.signingkey 2>/dev/null || true)"

  if [ -n "$key" ]; then
    # An already configured key wins, as long as it is in the keyring
    if ! gpg --list-secret-keys "$key" >/dev/null 2>&1; then
      print_warning "Signing key $key is not in the keyring, restore it: docs/SETUP.md, GPG section"
      return
    fi
  else
    # Colon format: field 2 is validity (r revoked, e expired), an uppercase S in
    # field 12 means the key can sign, the next fpr record is its fingerprint
    keys="$(gpg --list-secret-keys --with-colons "<$email>" 2>/dev/null |
      awk -F: '$1 == "sec" { ok = ($2 !~ /[re]/ && $12 ~ /S/) }
               $1 == "fpr" && ok { print $10; ok = 0 }' || true)"
    if [ -z "$keys" ]; then
      print_warning "No GPG key for $email, signing stays off"
      print_info "Restore the key (docs/SETUP.md, GPG section) and run this script again"
      return
    fi
    key="${keys%%$'\n'*}"
    count="$(printf '%s\n' "$keys" | wc -l | tr -d ' ')"
    if [ "$count" -gt 1 ]; then
      print_info "Several keys match $email:"
      printf '%s\n' "$keys" | sed 's/^/  /'
      key="$(ask_value "Signing key" "$key")"
    fi
  fi

  if ! ask_yes_no "Sign all commits and tags with GPG key $key?"; then
    return
  fi

  git config --global user.signingkey "$key"
  git config --global commit.gpgsign true
  git config --global tag.gpgsign true
  print_success "Commits and tags will be signed with $key"
}

install_git_completion() {
  if [ $SKIP_GIT_COMPLETION -eq 1 ]; then
    print_info "Skipping Git completion installation"
    return
  fi

  print_step "Installing Git completion"

  mkdir -p "$HOME/.zsh"
  cd "$HOME/.zsh"

  curl -o git-completion.bash https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash
  curl -o _git https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.zsh

  # Remove old completion cache
  rm -f "$HOME/.zcompdump"

  print_success "Git completion installed"
}

setup_mise() {
  print_step "Setting up mise"

  if ! command_exists mise; then
    print_error "mise not found. Please install it first."
    return 1
  fi

  # Install Node.js
  if ask_yes_no "Install Node.js 24 via mise?"; then
    print_info "Installing Node.js 24..."
    mise use -g node@24
    print_success "Node.js 24 installed"
  fi

  echo ""
  # Install Go
  if ask_yes_no "Install Go via mise?"; then
    print_info "Installing Go..."
    mise use -g go@latest
    print_success "Go installed"
  fi

  print_success "mise configured"
}

setup_ssh() {
  print_step "Checking SSH"

  if [ -f "$HOME/.ssh/id_rsa" ] || [ -f "$HOME/.ssh/id_ed25519" ]; then
    print_success "SSH key found"
    return
  fi

  # Key generation used to live here, but cloning this repo over SSH already
  # requires a working key, so this branch is only reached when the repo
  # arrived some other way. It cannot be automated regardless: ssh-keygen
  # prompts for path and passphrase, and the public key still has to be
  # registered with GitHub by hand.
  print_warning "No SSH key found. Create one manually:"
  echo "  ssh-keygen -t ed25519 -C \"your@email\""
  echo "  ssh-add --apple-use-keychain ~/.ssh/id_ed25519"
  echo "  pbcopy < ~/.ssh/id_ed25519.pub   # then add it at github.com/settings/keys"
}

# Builds a plist dict for a symbolic hotkey: key code, virtual key, modifiers
hotkey_plist() {
  local enabled="$1" char="$2" keycode="$3" modifiers="$4"
  printf '<dict><key>enabled</key><%s/><key>value</key><dict>' "$enabled"
  printf '<key>type</key><string>standard</string><key>parameters</key><array>'
  printf '<integer>%s</integer><integer>%s</integer><integer>%s</integer>' "$char" "$keycode" "$modifiers"
  printf '</array></dict></dict>'
}

# Applies symbolic hotkey changes without logging out
apply_hotkeys() {
  /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u 2>/dev/null || true
}

# Symbolic hotkey IDs: 64 Spotlight search, 65 Finder search window.
# Space is char 32 / key code 49. Modifiers: Ctrl 262144, Cmd+Opt 1572864.
disable_spotlight_hotkeys() {
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add \
    64 "$(hotkey_plist false 32 49 262144)" \
    65 "$(hotkey_plist false 32 49 1572864)"
}

setup_macos_keyboard() {
  if [ $SKIP_MACOS -eq 1 ]; then
    print_info "Skipping macOS keyboard settings"
    return
  fi

  print_step "Configuring keyboard layouts and shortcuts"

  if ! ask_yes_no "Set ABC + Russian - PC layouts and Cmd+Space for switching (Spotlight off)?"; then
    return
  fi

  # Russian - PC (RussianWin) keeps comma and period on the key next to right
  # Shift, instead of Shift+6 / Shift+7 as in the Mac Russian layout
  print_info "Setting input sources: ABC, Russian - PC..."
  defaults write com.apple.HIToolbox AppleEnabledInputSources -array \
    '<dict><key>InputSourceKind</key><string>Keyboard Layout</string><key>KeyboardLayout ID</key><integer>252</integer><key>KeyboardLayout Name</key><string>ABC</string></dict>' \
    '<dict><key>InputSourceKind</key><string>Keyboard Layout</string><key>KeyboardLayout ID</key><integer>19458</integer><key>KeyboardLayout Name</key><string>RussianWin</string></dict>' \
    '<dict><key>Bundle ID</key><string>com.apple.CharacterPaletteIM</string><key>InputSourceKind</key><string>Non Keyboard Input Method</string></dict>' \
    '<dict><key>Bundle ID</key><string>com.apple.PressAndHold</string><key>InputSourceKind</key><string>Non Keyboard Input Method</string></dict>'

  # Symbolic hotkey IDs: 60 previous input source, 61 next input source.
  # Modifiers: Cmd 1048576, Ctrl+Opt 786432. Spotlight owns Cmd+Space by
  # default, so it has to go off here as well.
  print_info "Setting shortcuts: Cmd+Space switches layouts, Spotlight disabled..."
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add \
    60 "$(hotkey_plist true 32 49 1048576)" \
    61 "$(hotkey_plist true 32 49 786432)"
  disable_spotlight_hotkeys
  apply_hotkeys

  print_success "Keyboard configured"
  print_warning "Input source changes fully apply after logging out and back in"
}

setup_window_hotkeys() {
  if [ $SKIP_MACOS -eq 1 ]; then
    print_info "Skipping window tiling shortcuts"
    return
  fi

  print_step "Configuring window tiling shortcuts"

  if ! ask_yes_no "Set window tiling shortcuts (Cmd+Opt with arrows, F to fill, C to center)?"; then
    return
  fi

  # Symbolic hotkey IDs: 237 fill, 238 center, 239 return to previous size,
  # 240-243 left, right, top and bottom half. Cmd+Opt is 1572864; arrow keys
  # also carry the Fn flag (8388608), hence 9961472. 239 keeps the system
  # default, Fn+Ctrl+R (8650752). Char 65535 means the key has no character.
  defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add \
    237 "$(hotkey_plist true 102 3 1572864)" \
    238 "$(hotkey_plist true 99 8 1572864)" \
    239 "$(hotkey_plist true 114 15 8650752)" \
    240 "$(hotkey_plist true 65535 123 9961472)" \
    241 "$(hotkey_plist true 65535 124 9961472)" \
    242 "$(hotkey_plist true 65535 126 9961472)" \
    243 "$(hotkey_plist true 65535 125 9961472)"
  apply_hotkeys

  print_success "Window tiling shortcuts configured"
}

# Writes the launch hotkey into Asyar's settings.dat, which is plain JSON.
# Asyar fills in every missing key with its default, so on a new machine a file
# with nothing but the hotkey is enough. Its own backup import is GUI-only.
set_asyar_hotkey() {
  local dir="$HOME/Library/Application Support/org.asyar"
  local file="$dir/settings.dat"
  local modifier="Control" key="Space"
  local json="{\"modifier\":\"$modifier\",\"key\":\"$key\"}"

  if [ -f "$file" ] &&
    [ "$(plutil -extract settings.shortcut.modifier raw -o - "$file" 2>/dev/null)" = "$modifier" ] &&
    [ "$(plutil -extract settings.shortcut.key raw -o - "$file" 2>/dev/null)" = "$key" ]; then
    print_success "Asyar already opens with Ctrl+Space"
    return
  fi

  # A running Asyar keeps settings in memory and would overwrite the file
  if pgrep -x asyar >/dev/null 2>&1; then
    print_warning "Asyar is running: quit it and re-run, or set Ctrl+Space in its settings"
    return
  fi

  if [ -f "$file" ]; then
    cp "$file" "$file.backup"
    if ! plutil -replace settings.shortcut -json "$json" "$file" >/dev/null; then
      cp "$file.backup" "$file"
      print_warning "Could not update Asyar settings, set Ctrl+Space by hand"
      return
    fi
  else
    mkdir -p "$dir"
    printf '{"settings":{"shortcut":%s}}\n' "$json" >"$file"
  fi
  print_success "Asyar opens with Ctrl+Space"
}

setup_asyar() {
  print_step "Configuring Asyar"

  if [ ! -d "/Applications/asyar.app" ] && [ ! -d "$HOME/Applications/asyar.app" ]; then
    print_info "Asyar not found, skipping"
    return
  fi

  if ! ask_yes_no "Use Asyar instead of Spotlight (Ctrl+Space, Spotlight shortcuts off)?"; then
    return
  fi

  if [ $SKIP_MACOS -eq 1 ]; then
    print_info "Leaving Spotlight shortcuts alone (--skip-macos)"
  else
    disable_spotlight_hotkeys
    apply_hotkeys
  fi

  set_asyar_hotkey

  # Existing scripts stay as they are. No .backup copies here: Asyar would list
  # an executable backup as one more command.
  local repo_root script target
  repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  mkdir -p "$HOME/asyar-scripts"
  for script in "$repo_root"/asyar/scripts/*.sh; do
    target="$HOME/asyar-scripts/$(basename "$script")"
    [ -e "$target" ] || cp "$script" "$target"
  done
  print_success "Asyar scripts are in ~/asyar-scripts"
}

# Prints one aligned "name version" line. A missing or broken tool is reported
# instead of tripping set -e at the very end of the setup.
print_version() {
  local name="$1" out
  shift
  if out="$("$@" 2>/dev/null)" && [ -n "$out" ]; then
    printf "  ${GREEN}✓${NC} %-6s %s\n" "$name" "${out%%$'\n'*}"
  else
    printf "  ${YELLOW}⚠${NC} %-6s not found\n" "$name"
  fi
}

# ==============================================================================
# Main Setup Flow
# ==============================================================================

main() {
  echo -e "${GREEN}"
  echo "╔════════════════════════════════════════════════════════════╗"
  echo "║                                                            ║"
  echo "║    macOS Development Environment Setup Script              ║"
  echo "║                                                            ║"
  echo "╚════════════════════════════════════════════════════════════╝"
  echo -e "${NC}"

  # Check if running on macOS
  if [[ "$OSTYPE" != "darwin"* ]]; then
    print_error "This script is designed for macOS only"
    exit 1
  fi

  print_info "This script will set up your development environment"
  print_info "You can skip steps or run non-interactively with flags"
  echo ""

  if [ $INTERACTIVE -eq 1 ]; then
    if ! ask_yes_no "Continue with installation?"; then
      print_info "Installation cancelled"
      exit 0
    fi
  fi

  # Run installation steps
  install_xcode_clt
  install_homebrew
  install_homebrew_packages
  install_ohmyzsh
  copy_config_files
  setup_git
  setup_git_signing
  install_git_completion
  setup_mise
  setup_ssh
  setup_macos_keyboard
  setup_window_hotkeys
  setup_asyar

  # Final steps
  print_step "Setup Complete!"
  echo ""
  print_success "Your development environment has been configured"
  echo ""
  print_warning "Important next steps:"
  echo "  1. Restart your terminal or run: source ~/.zshrc"
  # Raw UTF-8 bytes of U+E0A0, U+F09B, U+F07C: bash 3.2 has no \u escapes
  local icons='\356\202\240  \357\202\233  \357\201\274\n'
  printf '  2. Nerd Font icons: %b' "$icons"
  echo "     To check another terminal, run this there:"
  printf "       printf '%s'\n" "$icons"
  echo "     Expected: git branch, GitHub logo, open folder. Boxes mean this terminal"
  echo "     does not use a Nerd Font; check again in Ghostty"
  echo "  3. If signing is off, restore the GPG key (docs/SETUP.md, GPG section) and"
  echo "     run this script again"
  echo "  4. If installed Claude Code CLI, authenticate: claude auth login"
  echo ""
  print_warning "Asyar setup (if installed):"
  echo "  1. Open Asyar with Ctrl+Space and finish its onboarding"
  echo "  2. Settings > Built-in Features > Scripts > Add Directory: ~/asyar-scripts"
  echo "  3. Find Toggle Dark Mode, press Cmd+K > Assign Shortcut: Cmd+Opt+T"
  echo ""
  print_info "Old command names open Rust programs in new terminals (see ~/.zshrc):"
  echo "  ls -> eza, ps -> procs, fzf -> sk, ncdu -> dua i"
  echo ""
  print_info "Additional manual steps (optional):"
  echo "  • If theme icons don't work, check Ghostty font config"
  echo "  • Claude Code CLI includes auto-updates by default"
  echo "  • See docs/SETUP.md for detailed post-installation instructions"
  echo ""
  print_info "Installed versions:"
  print_version brew brew --version
  print_version mise mise --version
  print_version nvim nvim --version
  # mise is not activated in this shell, so node is not on PATH yet
  print_version node mise exec -- node --version
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
  case $1 in
  --skip-homebrew)
    SKIP_HOMEBREW=1
    shift
    ;;
  --skip-apps)
    SKIP_APPS=1
    shift
    ;;
  --skip-shell)
    SKIP_SHELL=1
    shift
    ;;
  --skip-git-completion)
    SKIP_GIT_COMPLETION=1
    shift
    ;;
  --skip-macos)
    SKIP_MACOS=1
    shift
    ;;
  --non-interactive)
    INTERACTIVE=0
    shift
    ;;
  -h | --help)
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --skip-homebrew          Skip Homebrew installation"
    echo "  --skip-apps              Skip application installation"
    echo "  --skip-shell             Skip shell setup (Oh My Zsh)"
    echo "  --skip-git-completion    Skip Git completion setup"
    echo "  --skip-macos             Skip keyboard layouts and system shortcuts"
    echo "  --non-interactive        Run without prompts (use defaults)"
    echo "  -h, --help               Show this help message"
    exit 0
    ;;
  *)
    print_error "Unknown option: $1"
    echo "Use --help for usage information"
    exit 1
    ;;
  esac
done

# Run main setup
main
