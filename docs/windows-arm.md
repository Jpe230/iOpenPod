# Native Windows on Arm development

Use native ARM64 PowerShell, UV and Python 3.12. The application does not require
x64 emulation. The locked Windows ARM64 numerical stack uses Numba 0.68.1 and
llvmlite 0.50.0 wheels; the older locked Numba stack has no compatible wheels.

## Prerequisites

Install UV, then install Visual Studio 2026 Build Tools with:

- C++ ARM64/ARM64EC build tools (`Microsoft.VisualStudio.Component.VC.Tools.ARM64`).
- A Windows SDK.
- C++ CMake tools for Windows.

Install Rust through its native ARM64 Rustup installer. `rustc -vV` must report
`host: aarch64-pc-windows-msvc`. Restart PowerShell after installing the tools.

With WinGet, these commands use the installers' standard installation locations:

```powershell
winget install --id Microsoft.VisualStudio.BuildTools --exact --silent --accept-package-agreements --accept-source-agreements --override '--wait --quiet --norestart --add Microsoft.VisualStudio.Workload.VCTools --add Microsoft.VisualStudio.Component.VC.Tools.ARM64 --add Microsoft.VisualStudio.Component.VC.CMake.Project --add Microsoft.VisualStudio.Component.Windows11SDK.26100'
winget install --id Rustlang.Rustup --exact --architecture arm64 --silent --accept-package-agreements --accept-source-agreements --override '-y --profile minimal --default-host aarch64-pc-windows-msvc --default-toolchain stable'
```

SoXR 1.1.0, used by librosa for audio resampling, and Rumdl 0.2.58, used for
Markdown checks, do not publish Windows ARM64 wheels. UV builds these locked
source distributions with C++ and Rust respectively. The first setup therefore
takes longer and needs these build tools; installing CMake alone does not fix
the original llvmlite failure.

## Setup and launch

From the repository root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/sync_windows_arm.ps1
uv run -m iOpenPod
```

The setup script selects native Python explicitly, initializes the native ARM64
compiler environment, syncs the lock and prepares development typing. UV replaces
an incompatible `.venv` if one exists. Numba and llvmlite must install from wheels.
The shared `.python-version` remains `3.12` so other platforms retain their existing
Python selection. Subsequent UV commands reuse the native environment.

Use the script again after dependency changes that require rebuilding native
extensions. Ordinary `uv sync --locked` also works from a native ARM64 Visual
Studio developer shell with Rust available.

Verify the interpreter and installed runtime binaries with:

```powershell
uv run python -c "import platform, sysconfig; print(platform.machine(), sysconfig.get_platform())"
uv run pytest tests/test_windows_arm.py
uv run python main.py --smoke-test --smoke-test-report .scratch/windows-arm-smoke.txt
```

The interpreter must report `ARM64 win-arm64`. The binary tests inspect Python
and the numerical, Qt and WebAssembly libraries' PE headers. Run the full
development checks in the README as well; native binary checks alone do not
establish correct application behavior.

Startup selects Numba's generic AArch64 CPU target on Windows ARM64. LLVM's
automatic Host CPU model aborts during librosa compilation on the tested Host;
the generic target passes the application runtime smoke check and still emits
native ARM64 code. An explicitly configured `NUMBA_CPU_NAME` takes precedence.
Direct numerical experiments outside the application launcher should set
`$env:NUMBA_CPU_NAME = 'generic'` before importing Numba or librosa.

Qt 6.11.2's ARM64 wheel includes an unused ARM32 `vccorlib140.dll`. Inspection
found no Qt-library or Python-extension import of it; it is excluded from the
runtime binary acceptance scan. The Qt libraries and bindings used by iOpenPod
are ARM64.

The optional managed Phase instrument-analysis runtime still rejects native
Windows ARM64; acoustic Phase analysis remains available. This setup does not
establish Microsoft Store packaging, optional GPU support or physical iPod
workflow qualification on ARM64.

Settings > Media Tools installs native FFmpeg and FFprobe from
`BtbN.FFmpeg.GPL.9.0` with an explicit ARM64 architecture. Chromaprint currently
has no native Windows ARM64 release package. Automatic setup leaves it uninstalled
and explains how to configure a native `fpcalc` build; fingerprinting needs that
tool. Neither setup path selects an emulated x64 media tool on ARM64.

The fork's ARM64 workflow builds a portable executable on a native Windows ARM64
runner. ARM64 builds trust the fork's dedicated signed feed and use the SoundFile
wheel's ARM64 library. To publish a release, push an `arm64-v<version>` tag that
matches the version in `pyproject.toml`. The workflow publishes only the ARM64
archive and signs its metadata on the fork's `arm64-update-feed` branch. Upstream's bundled
libusb package currently has no ARM64 Windows wheel, so libusb-based DFU
operations are unavailable in this build.
