# pi-nvim

My Neovim config, set up for Raspberry Pi and other Debian-based systems.

How to set up this Neovim config on a new machine, especially a Raspberry Pi or another
Debian-based system.

## Why there's an install script

Some plugins in this config (`mason-lspconfig.nvim`, `nvim-lspconfig`) need **Neovim 0.11 or
newer**. Debian and Raspberry Pi OS often ship an older version through `apt` (Debian 13
"trixie" has 0.10.4). The old version starts with errors like:

```
attempt to call field 'enable' (a nil value)
```

`install-nvim.sh` installs the latest official Neovim release from GitHub instead.

## Requirements

- A **64-bit** OS (`uname -m` shows `aarch64` or `x86_64`). Neovim has no official build for
  32-bit Raspberry Pi OS (`armv7l`/`armv6l`).
- `git`, `curl`, `tar`, `python3`, plus `sha256sum` (from coreutils, already installed). Install
  any that are missing:

  ```bash
  sudo apt install git curl tar python3
  ```

- Optional but recommended:
  - `ripgrep` is needed for Telescope's live grep (`<leader>fg`): `sudo apt install ripgrep`
  - A [Nerd Font](https://www.nerdfonts.com/) in your terminal, so the file explorer and
    status line show icons instead of boxes.

## Setup steps

1. **Clone the config**

   ```bash
   git clone https://github.com/leafy-sys/pi-nvim.git ~/.config/nvim
   ```

2. **Install Neovim**

   ```bash
   ~/.config/nvim/install-nvim.sh
   ```

   This puts Neovim in `~/.local/opt/nvim-linux-<arch>`, links it to `~/.local/bin/nvim`, and
   adds `~/.local/bin` to the start of your `PATH` in `~/.bashrc`. It doesn't need `sudo`.

3. **Reload your shell** (or open a new terminal)

   ```bash
   source ~/.bashrc
   ```

   Check that you're on the new version:

   ```bash
   nvim --version | head -1
   ```

4. **Start Neovim**

   ```bash
   nvim
   ```

   On first launch, [lazy.nvim](https://github.com/folke/lazy.nvim) installs itself and all the
   plugins, and Mason installs the Lua language server (`lua_ls`). Give it a minute, then
   restart Neovim.

## Upgrading Neovim

Run the script again. It does nothing if you already have the latest version:

```bash
~/.config/nvim/install-nvim.sh
```

To install a specific release instead of the latest:

```bash
~/.config/nvim/install-nvim.sh v0.12.7
```

## Troubleshooting

- **A warning that says "Neovim X is too old for this config"**: you're running the `apt`
  version. Run the install script, then `source ~/.bashrc`.
- **`nvim` still runs the old version after installing**: your shell remembers the old path.
  Run `hash -r`, or open a new terminal. `command -v nvim` should print
  `~/.local/bin/nvim`.
- **Removing the old Debian package** (optional):

  ```bash
  sudo apt remove neovim
  ```

- **Plugin problems**: run `:Lazy` to see plugin status, and `:checkhealth` for a full report.

## Uninstalling the GitHub version

```bash
rm -rf ~/.local/opt/nvim-linux-* ~/.local/bin/nvim
```

Then delete the "Prefer user-installed binaries" lines from `~/.bashrc`.
