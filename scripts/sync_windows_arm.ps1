# Prepare the native Windows ARM64 development environment from PowerShell 5.1+.
$ErrorActionPreference = 'Stop'

if ($env:PROCESSOR_ARCHITECTURE -ne 'ARM64') {
    throw 'Run this script from native ARM64 PowerShell on Windows on Arm.'
}
if (-not (Get-Command uv -ErrorAction SilentlyContinue)) {
    throw 'Install UV before preparing the environment.'
}

$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
if (-not (Test-Path -LiteralPath $vswhere)) {
    throw 'Install Visual Studio C++ Build Tools with ARM64 tools, CMake and a Windows SDK. See docs/windows-arm.md.'
}
$installation = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.ARM64 -property installationPath
if (-not $installation) {
    throw 'Install the Visual Studio ARM64 C++ tools. See docs/windows-arm.md.'
}
$developerCommand = Join-Path $installation 'Common7\Tools\VsDevCmd.bat'
$developerEnvironment = & $env:ComSpec /d /c "call `"$developerCommand`" -arch=arm64 -host_arch=arm64 >nul && set"
if ($LASTEXITCODE -ne 0) {
    throw 'Could not initialize the native ARM64 compiler environment.'
}
foreach ($line in $developerEnvironment) {
    if ($line -match '^([^=]+)=(.*)$') {
        [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process')
    }
}
# Rustup adds this directory for future shells; include it in this shell too.
$cargoBin = Join-Path $env:USERPROFILE '.cargo\bin'
if (Test-Path -LiteralPath $cargoBin) {
    $env:PATH = "$cargoBin;$env:PATH"
}
if (-not (Get-Command rustc -ErrorAction SilentlyContinue)) {
    throw 'Install native ARM64 Rust to build Rumdl. See docs/windows-arm.md.'
}
$rustVersion = & rustc -vV
if ($LASTEXITCODE -ne 0 -or $rustVersion -notcontains 'host: aarch64-pc-windows-msvc') {
    throw 'Rust must use the native aarch64-pc-windows-msvc host toolchain.'
}

Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    & uv sync --locked --managed-python --python cpython-3.12-windows-aarch64 --no-build-package numba --no-build-package llvmlite
    if ($LASTEXITCODE -ne 0) { throw 'Native ARM64 dependency installation failed.' }
    & uv run --no-sync python -m scripts.prepare_typing
    if ($LASTEXITCODE -ne 0) { throw 'Development typing preparation failed.' }
} finally {
    Pop-Location
}
