#!/usr/bin/env bash
# Reproduce this Neovim + PowerShell development environment on a Debian/Kali
# box. Idempotent: safe to re-run to pick up new versions.
#
#   git clone https://github.com/Tecttano/vim-dojo.git ~/.config/nvim
#   ~/.config/nvim/bootstrap.sh

set -euo pipefail

PWSH_VERSION="${PWSH_VERSION:-7.6.7}"
PSES_VERSION="${PSES_VERSION:-4.7.0}"
PSES_DIR="$HOME/.local/share/powershell-editor-services"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

say() { printf '\n\033[1;36m==>\033[0m %s\n' "$*"; }

need_sudo() {
    if [ "$(id -u)" -eq 0 ]; then SUDO=""; else SUDO="sudo"; fi
}
need_sudo

# ---------------------------------------------------------------------------
say "APT packages (neovim, tree-sitter CLI, search tools, build toolchain)"
# nvim >= 0.12 is required by nvim-treesitter's main branch.
# tree-sitter-cli must come from apt, NOT npm (upstream requirement).
$SUDO apt-get update -qq
$SUDO apt-get install -y \
    neovim tree-sitter-cli ripgrep fd-find fzf \
    git curl wget unzip build-essential

nvim_version="$(nvim --version | head -1 | grep -oP 'v\K[0-9]+\.[0-9]+')"
if [ "$(printf '%s\n0.12\n' "$nvim_version" | sort -V | head -1)" != "0.12" ]; then
    echo "WARNING: nvim $nvim_version < 0.12; nvim-treesitter 'main' needs 0.12+." >&2
    echo "         Either upgrade nvim or switch to branch = 'master' in" >&2
    echo "         lua/plugins/treesitter.lua." >&2
fi

# ---------------------------------------------------------------------------
if command -v pwsh >/dev/null 2>&1 && pwsh --version | grep -q "$PWSH_VERSION"; then
    say "PowerShell $PWSH_VERSION already installed"
else
    say "PowerShell $PWSH_VERSION"
    # The Microsoft apt repo has no Kali suite, so install from the tarball.
    curl -fsSL -o "$WORK/powershell.tar.gz" \
        "https://github.com/PowerShell/PowerShell/releases/download/v${PWSH_VERSION}/powershell-${PWSH_VERSION}-linux-x64.tar.gz"
    $SUDO mkdir -p /opt/microsoft/powershell/7
    $SUDO tar -xzf "$WORK/powershell.tar.gz" -C /opt/microsoft/powershell/7
    $SUDO chmod +x /opt/microsoft/powershell/7/pwsh
    $SUDO ln -sf /opt/microsoft/powershell/7/pwsh /usr/local/bin/pwsh
fi
pwsh --version

# ---------------------------------------------------------------------------
if [ -f "$PSES_DIR/PowerShellEditorServices/Start-EditorServices.ps1" ] \
   && [ -f "$PSES_DIR/.version" ] \
   && grep -qx "$PSES_VERSION" "$PSES_DIR/.version"; then
    say "PowerShellEditorServices $PSES_VERSION already installed"
else
    say "PowerShellEditorServices $PSES_VERSION"
    curl -fsSL -o "$WORK/PSES.zip" \
        "https://github.com/PowerShell/PowerShellEditorServices/releases/download/v${PSES_VERSION}/PowerShellEditorServices.zip"
    rm -rf "$PSES_DIR"
    mkdir -p "$PSES_DIR"
    unzip -oq "$WORK/PSES.zip" -d "$PSES_DIR"
    printf '%s\n' "$PSES_VERSION" > "$PSES_DIR/.version"
fi

# ---------------------------------------------------------------------------
say "PowerShell modules (Pester, PSScriptAnalyzer, platyPS)"
pwsh -NoProfile -Command '
$ErrorActionPreference = "Stop"
Set-PSRepository -Name PSGallery -InstallationPolicy Trusted -ErrorAction SilentlyContinue
foreach ($m in @("Pester", "PSScriptAnalyzer", "platyPS")) {
    if (Get-Module -ListAvailable -Name $m) {
        Write-Host "  $m already present"
    } else {
        Write-Host "  installing $m"
        Install-Module -Name $m -Scope CurrentUser -Force -AllowClobber -SkipPublisherCheck
    }
}
Get-Module -ListAvailable Pester, PSScriptAnalyzer, platyPS |
    Select-Object Name, Version | Format-Table -AutoSize
'

# ---------------------------------------------------------------------------
say "Syncing Neovim plugins"
nvim --headless "+Lazy! restore" +qa 2>&1 | tail -3 || \
    nvim --headless "+Lazy! sync" +qa 2>&1 | tail -3

# The tree-sitter CLI writes build locks here but does not create the
# directory itself; without it, grammars that need a `tree-sitter build` fail
# with "No such file or directory (.../lock/<lang>-<hash>.lock)".
mkdir -p "$HOME/.cache/tree-sitter/lock"

say "Compiling tree-sitter parsers (gcc; may take a few minutes)"
nvim --headless -c 'lua
local ts = require("nvim-treesitter")
ts.install({
  "powershell", "lua", "vim", "vimdoc", "query", "bash", "json", "yaml",
  "toml", "xml", "markdown", "markdown_inline", "c", "c_sharp", "diff",
  "git_rebase", "gitcommit", "regex",
}):wait(900000)
print("parsers installed")
' +qa 2>&1 | tail -3

# ---------------------------------------------------------------------------
say "Verifying"
printf 'function Get-Thing {\n    $unused = 1\n}\n' > "$WORK/verify.ps1"
nvim --headless "$WORK/verify.ps1" -c 'lua
local attached = vim.wait(90000, function()
  return #vim.lsp.get_clients({ bufnr = 0 }) > 0
end, 500)
print("PSES attached: " .. tostring(attached))
vim.wait(45000, function() return #vim.diagnostic.get(0) > 0 end, 500)
print("diagnostics received: " .. #vim.diagnostic.get(0))
print("treesitter parser: " .. tostring((pcall(vim.treesitter.get_parser, 0, "powershell"))))
' +qa

say "Done. Open a .ps1 file and press ,p for a pwsh REPL, or <leader>? for keymaps."
