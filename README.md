# Dotfiles

macOS (Apple Silicon) setup using [mise](https://mise.jdx.dev). No Nix or Homebrew needed.

## New Mac

```bash
curl -fsSL https://raw.githubusercontent.com/gpoliko/dotfiles/main/install.sh | bash
```

This works while the repo is public. It clones to `~/Workspace/dotfiles`, installs mise,
then installs tools and apps and links the dotfiles. It also creates an SSH key if the
Mac has none, and copies the public key so you can add it to GitHub.

## Everyday use

```bash
./install.sh --dry-run        # preview, installs nothing
./install.sh                  # base setup
./install.sh work             # base + work, remembered for next time
./install.sh work,personal    # combine layers
```

- `config.toml`: base tools, apps and dotfile links
- `config.<layer>.toml`: only what a layer adds or changes
- `config/`: the dotfiles, linked into place, so edits apply immediately
- `config.local.toml`: this machine only, not in git

To go back to base only, delete `miserc.local.toml`. Apps already installed stay installed.

The theme is Tokyo Night (night), using the theme files from
[folke/tokyonight.nvim](https://github.com/folke/tokyonight.nvim) (Apache 2.0).

Containers use Colima: run `colima start`, then `docker` and `docker-compose` as usual.
