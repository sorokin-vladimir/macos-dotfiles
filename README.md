# macos-dotfiles

**English** | [Русский](README.ru.md)

Personal macOS development environment configuration.

## Quick start

### Step 0: SSH key

Do this **before** anything else: the repository is cloned over SSH, so a
working key has to exist before the script does. The script never creates a
key - it only checks that one is there.

```bash
# Create a key
ssh-keygen -t ed25519 -C "your@email"

# Add it to the agent; Keychain supplies the passphrase
ssh-add --apple-use-keychain ~/.ssh/id_ed25519

# Copy the public key, then add it at github.com/settings/keys
pbcopy < ~/.ssh/id_ed25519.pub
```

No need to start your own `ssh-agent`: macOS already runs one through launchd.

Check that GitHub accepts the key:

```bash
ssh -T git@github.com
```

### Step 1: Clone and run

```bash
git clone git@github.com:sorokin-vladimir/macos-dotfiles.git ~/Documents/macos-dotfiles
cd ~/Documents/macos-dotfiles

./scripts/setup.sh
```

The script installs Homebrew and the tooling, configures the shell and git,
checks SSH, and copies the config files into place.

📖 Full walkthrough: **[docs/SETUP.md](docs/SETUP.md)**

## Contents

- [🐚 Shell Configuration](#-shell-configuration) - zsh with oh-my-zsh
- [🖥️ Terminal](#%EF%B8%8F-terminal) - Ghostty and Terminal.app
- [📝 Editors](#-editors) - Neovim
- [🔧 Scripts](#-scripts) - Automation and maintenance
- [📚 Documentation](#-documentation) - Detailed guides
- [🎹 Miscellaneous](#-miscellaneous) - Everything else

> Note: the per-component READMEs linked below are still in Russian. The two
> entry points - this file and [docs/SETUP.md](docs/SETUP.md) - are bilingual.

---

## 🐚 Shell Configuration

**Directory:** [`shell/`](shell/)

- **[.zshrc](.zshrc)** (repo root) - the main zsh config
- **[sorokin.zsh-theme](shell/sorokin.zsh-theme)** - custom theme with git indicators

**Highlights:**
- mise, thefuck, zsh-autosuggestions, zsh-syntax-highlighting
- Git aliases: `glg`, `gl`, `submodule`
- Navigation: `cic` (iCloud), `y` (yazi, cds into the directory you exit from)
- Utilities: `ter`/`tre` (translate), `n` (neovim), `lg` (lazygit), `bupd` (update brew)

📖 More: **[shell/README.md](shell/README.md)** (in Russian)

---

## 🖥️ Terminal

**Directory:** [`terminal/`](terminal/)

### Ghostty (primary)
- TokyoNight theme (Moon/Day)
- Font: MonaspiceNe Nerd Font Mono, Light
- Vim-style navigation: `cmd+shift+hjkl`
- Quick terminal: `cmd+g`

### Terminal.app (legacy)
- Old theme, kept for compatibility

📖 More: **[terminal/README.md](terminal/README.md)** (in Russian)

---


## 📝 Editors

### Neovim + LazyVim

**Directory:** [`nvim/`](nvim/)

```
nvim/
├── config/           # Keymaps and options
│   ├── keymaps.lua
│   └── options.lua
├── plugins/          # Plugin configuration
│   ├── cmp.lua
│   ├── colorscheme.lua
│   ├── lint.lua
│   ├── surround.lua
│   └── which-key.lua
└── lazyvim.json      # Enabled LazyVim extras
```

**Key bindings:**
- `jj`/`kk` - leave insert mode
- `<leader>dl` - console.log
- `<leader>cP` - show the file path
- `Shift+H`/`Shift+L` - move between buffers

📖 More: **[nvim/README.md](nvim/README.md)** (in Russian)

---

## 🔧 Scripts

**Directory:** [`scripts/`](scripts/)

### setup.sh
The main environment bootstrap script.

```bash
./scripts/setup.sh                    # Full install
./scripts/setup.sh --non-interactive  # No prompts, takes the defaults
./scripts/setup.sh --skip-apps        # Skip applications
./scripts/setup.sh --skip-macos       # Skip keyboard layouts and system shortcuts
```

Prompts take a single keypress, and the GUI application list is an arrow-key
picker: `space` toggles, `a` selects all, `enter` confirms, `q` skips.

### Homebrew maintenance

**Manual update:**
```bash
./scripts/brew_upgrade_logged.sh
```

**Automatic update (launchd):**
```bash
./scripts/brew_upgrade_cron.sh                    # Dry run
./scripts/install_homebrew_autoupdate.sh          # Install (recommended)
```

It then runs daily at 11:09 and notifies about:
- How many updates are available
- Problems reported by `brew doctor`
- Whether the run succeeded

📖 More: **[scripts/README.md](scripts/README.md)** | **[docs/HOMEBREW_AUTOUPDATE.md](docs/HOMEBREW_AUTOUPDATE.md)** (in Russian)

---

## 📚 Documentation

**Directory:** [`docs/`](docs/)

- **[SETUP.md](docs/SETUP.md)** - full installation walkthrough
- **[HOMEBREW_AUTOUPDATE.md](docs/HOMEBREW_AUTOUPDATE.md)** - auto-update setup (in Russian)

---

## 🎹 Miscellaneous

**Directory:** [`misc/`](misc/)

- KBD67 MKII RGB V3 keyboard layout (VIA)

📖 More: **[misc/README.md](misc/README.md)** (in Russian)

---

## Installing the pieces by hand

### Xcode Command Line Tools

```bash
xcode-select --install
```

### Homebrew

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

### Packages

**CLI tools:**
```bash
brew install mise thefuck gnupg git tlrc translate-shell neovim \
  zsh-autosuggestions zsh-syntax-highlighting fd sk ripgrep eza procs \
  lazygit lazysql ec gitlogue curl yazi ffmpeg sevenzip poppler \
  ast-grep bat btop dua-cli gping tokei \
  gh git-cliff gitleaks glow leaf-markdown-viewer golangci-lint goreleaser \
  actionlint unar pnpm lla tele colima docker docker-compose docker-buildx \
  docker-credential-helper uv

# Third-party taps: trust first, then tap. Since Homebrew 6 `brew tap` loads
# every formula to validate the tap and fails on untrusted ones
brew trust --tap sorokin-vladimir/tap
brew tap sorokin-vladimir/tap
brew install tele-beta downprint bulkhead vicus

# The aven tap has a formula and a cask with the same name
brew trust --tap raine/aven
brew tap raine/aven
brew install --formula raine/aven/aven

# weathr is not in homebrew-core
brew trust --tap veirt/veirt
brew tap veirt/veirt
brew install weathr

# lsoff is not in homebrew-core
brew trust --tap yutat23/tap
brew tap yutat23/tap
brew install lsoff

# Rustyard lives in its own tap
brew trust --tap rustyardorg/tap
brew tap rustyardorg/tap
brew install --cask rustyardorg/tap/rustyard
```

Some of these need a word of explanation:

- **curl** is keg-only in Homebrew, because macOS ships its own. `.zshrc` puts
  `/opt/homebrew/opt/curl/bin` ahead on PATH, otherwise the brew build would sit
  unused. It brings OpenSSL instead of LibreSSL, plus HTTP/3, brotli and zstd.
- **git** needs no such entry: the formula is not keg-only and
  `/opt/homebrew/bin` already comes first, so it shadows the older Apple git
  that ships with the Xcode Command Line Tools.
- **colima** is only the container runtime, so the `docker` client, the compose
  and buildx plugins and the Keychain credential helper are installed next to
  it. `setup.sh` also links the plugins into `~/.docker/cli-plugins`, otherwise
  `docker compose` does not find them. Start it with `colima start`.
- **leaf-markdown-viewer** installs the `leaf` command: Markdown in the terminal
  with syntax highlighting, LaTeX, a TOC that tracks the active section, live
  reload, fuzzy file search and 5 themes.
- **rustyard** finds Rust alternatives and can point old command names at them
  with `rustyard replace <app>` (undo: `rustyard restore <app>`). `.zshrc`
  already does this with plain aliases for `ls` (`eza`), `ps` (`procs`), `fzf`
  (`sk`) and `ncdu` (`dua i`).

**GUI apps:**
```bash
# Tap for Claude Usage Tracker
brew trust --tap hamed-elfayome/claude-usage
brew tap hamed-elfayome/claude-usage
brew install --cask anki claude firefox \
  zen hey-desktop keepassxc logseq simplenote spotify \
  telegram vlc ghostty asyar \
  bruno dbeaver-community neohtop \
  ladybird ungoogled-chromium zed claude-usage-tracker
```

**Rarely used:**
```bash
brew install --cask discord transmission tunnelblick zoom
```

**GUI alternative for disk usage** (not installed by the script; `dua i` from
`dua-cli` covers this from the CLI):
```bash
brew install --cask grandperspective
```

**Typing practice** (not installed by the script - install it when you want it):
```bash
# Turns the source of the current repository into typing challenges
brew install gittype
```

### Claude Code CLI

```bash
# Native install - what setup.sh does
curl -fsSL https://claude.ai/install.sh | bash
claude auth login
```

A `claude-code` cask exists too, but the script uses the native install: it
self-updates and lands in `~/.local/bin/claude`.

### Oh My Zsh

```bash
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
```

### Fonts ⚠️ REQUIRED

```bash
# Nerd-patched Monaspace. This is what Ghostty is configured for:
# font-family = "MonaspiceNe Nerd Font Mono"
# font-style = Light
brew install --cask font-monaspice-nerd-font
```

Mind the spelling: the cask is `font-monaspice-nerd-font`, with an `i`. The
reason is licensing - `Monaspace` is a Reserved Font Name under the SIL OFL, so
Nerd Fonts may not ship a patched build under that name. Plain `font-monaspace`
will not do: it has none of the glyphs the zsh theme draws.

Verify the icons render: `./shell/check-nerd-fonts.sh`

Font upstream: [github.com/githubnext/monaspace](https://github.com/githubnext/monaspace)

### Git

```bash
# Force-push alias
git config --global alias.please 'push --force-with-lease'

# Git completion
mkdir -p ~/.zsh && cd ~/.zsh
curl -o git-completion.bash https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.bash
curl -o _git https://raw.githubusercontent.com/git/git/master/contrib/completion/git-completion.zsh
rm ~/.zcompdump  # After the first run
```

### Mise

```bash
mise use -g node@24
mise use -g go@latest
```

### Keyboard layouts and shortcuts

`setup.sh` does this in its keyboard step. By hand, in System Settings > Keyboard:

- Input Sources: ABC and Russian - PC (comma and period sit next to the right
  Shift, not on Shift+6 / Shift+7)
- Keyboard Shortcuts > Input Sources: previous input source on `Cmd+Space`
- Keyboard Shortcuts > Spotlight: turn off, it owns `Cmd+Space` by default

### Window tiling shortcuts

A separate question in `setup.sh`. By hand, in Keyboard Shortcuts > Windows: halves
on `Cmd+Opt+arrows`, Fill on `Cmd+Opt+F`, Center on `Cmd+Opt+C`.

### Asyar

`setup.sh` turns off the Spotlight shortcuts, sets the launch hotkey to
`Ctrl+Space` and copies [`asyar/scripts/`](asyar/scripts/) to `~/asyar-scripts`.
The script folder and per-command shortcuts are added in Asyar itself, see
[docs/SETUP.md](docs/SETUP.md#11-asyar).

### Neovim + LazyVim

`setup.sh` installs the starter itself when `~/.config/nvim/init.lua` is
missing. By hand:

```bash
git clone https://github.com/LazyVim/starter ~/.config/nvim
rm -rf ~/.config/nvim/.git
# Add to ~/.config/nvim/init.vim: set relativenumber
nvim  # Start it and let the plugins install
:LazyHealth  # Check the health
```

### Ollama (optional)

```bash
brew install ollama
ollama pull codellama:13b
ollama pull deepseek-coder:6.7b
ollama pull llama2:7b
ollama pull mistral
```

GUI clients (not installed by the script, both are manual):
[mindMac](https://mindmac.app/) or [Msty](https://msty.app/)

---

## Repository layout

```
macos-dotfiles/
├── .zshrc                    # Main shell config
├── README.md                 # This file
├── README.ru.md              # Overview (Russian)
├── LICENSE                   # MIT
├── asyar/scripts/            # Asyar launcher scripts
├── docs/                     # 📚 Documentation
│   ├── SETUP.md              # Installation (English)
│   ├── SETUP.ru.md           # Installation (Russian)
│   └── HOMEBREW_AUTOUPDATE.md
├── shell/                    # 🐚 Shell configs
│   └── sorokin.zsh-theme
├── yazi/                     # Yazi config
├── terminal/                 # 🖥️ Terminals
│   ├── config (Ghostty)
│   └── sorokin.terminal-theme.terminal
├── nvim/                     # 📝 Neovim
│   ├── config/
│   └── plugins/
├── scripts/                  # 🔧 Scripts
│   ├── setup.sh
│   ├── brew_upgrade_logged.sh
│   ├── brew_upgrade_cron.sh
│   └── com.user.homebrew-autoupdate.plist
└── misc/                     # 🎹 Everything else
    └── kbd67mkiirgbv3.layout.json
```

---

## After installing

```bash
# Restart the terminal, or
source ~/.zshrc

# Check the install
brew --version
mise --version
nvim --version
git --version
node --version

# Check the aliases
alias | grep -E "(glg|gl|ter|tre)"

# Check Neovim
nvim
:LazyHealth
```

---

## Links

- [Homebrew](https://brew.sh/)
- [Oh My Zsh](https://ohmyz.sh/)
- [LazyVim](https://www.lazyvim.org/)
- [Ghostty Terminal](https://ghostty.org/)
- [Monaspace Font](https://github.com/githubnext/monaspace)
- [mise (runtime manager)](https://mise.jdx.dev/)

---

## License

MIT - see [LICENSE](LICENSE).

This is a personal configuration: take it apart and lift what is useful, but
expect the defaults to be tuned for one specific machine and one person's taste.
