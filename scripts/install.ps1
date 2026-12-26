# UNTESTED: written from the docs, nobody has run it on Windows yet. Read it before you run it.
#
# Gets a native Windows machine ready, in the spirit of scripts/install.sh: the programs winget has,
# Neovim's config folder pointing at this clone, the pre-commit checks, and every plugin at the
# version lazy-lock.json pins. A config that already exists is left alone.
#   powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
$configHome = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { $env:LOCALAPPDATA }
$config = Join-Path $configHome 'nvim'

function Test-Program([string]$Name) {
    return [bool](Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue)
}

# program on PATH = winget id, each one a package in microsoft/winget-pkgs
$packages = [ordered]@{
    'nvim'        = 'Neovim.Neovim'
    'git'         = 'Git.Git'
    'rg'          = 'BurntSushi.ripgrep.MSVC'
    'fd'          = 'sharkdp.fd'
    'node'        = 'OpenJS.NodeJS.LTS'
    'tree-sitter' = 'tree-sitter.tree-sitter-cli'
    'gh'          = 'GitHub.cli'
    'lazygit'     = 'JesseDuffield.lazygit'
    'chafa'       = 'hpjansson.Chafa'
    'magick'      = 'ImageMagick.ImageMagick.Q16'
    'ffmpeg'      = 'Gyan.FFmpeg'
}

$hasWinget = Test-Program 'winget'
foreach ($program in $packages.Keys) {
    if (Test-Program $program) { continue }
    $id = $packages[$program]
    if (-not $hasWinget) {
        Write-Host "Missing $program, winget would install it as $id"
        continue
    }
    Write-Host "Installing $id"
    winget install --id $id --exact --source winget --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "winget could not install $id, going on without $program"
    }
}
Write-Host 'Install these by hand if you want them: a Nerd Font, a C compiler for the treesitter'
Write-Host 'parsers, and rsvg-convert (librsvg) for :Snapshot'

# what winget just installed is not on this session's PATH yet
$machinePath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$env:Path = "$env:Path;$machinePath;$userPath"

$existing = Get-Item -LiteralPath $config -Force -ErrorAction SilentlyContinue
if (-not $existing) {
    New-Item -ItemType Directory -Path $configHome -Force | Out-Null
    # a junction needs neither admin rights nor developer mode, a symbolic link does
    New-Item -ItemType Junction -Path $config -Target $repo | Out-Null
    Write-Host "Linked $config to $repo"
}
elseif ($existing.FullName -ne $repo -and @($existing.Target) -notcontains $repo) {
    Write-Host "$config already exists and is not this clone, leaving it alone"
}

if ((Test-Program 'git') -and (Test-Path -LiteralPath (Join-Path $repo '.git'))) {
    git -C $repo config core.hooksPath .githooks
    Write-Host 'Turned on the pre-commit checks'
}

if (-not (Test-Program 'nvim')) {
    Write-Warning 'nvim is not on PATH yet, open a new terminal and run this again'
    exit 1
}

Write-Host 'Installing plugins at their locked versions'
nvim --headless '+Lazy! restore' +qa
Write-Host 'Done. Open nvim and run :checkhealth yggdrasil to see what is left'
