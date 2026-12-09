# ADR-0293: Prepare native Windows ARM development

- Status: Accepted
- Date: 2026-11-20
- Amends: ADR-0225's exclusion of native Windows ARM64 application builds

## Context

Native ARM64 UV selects ARM64 Python 3.12 on Windows. The existing lock selects
Numba 0.67.0 and llvmlite 0.49.0, whose locked artifacts lack Windows ARM64 wheels.
Setup then attempts an LLVM source build and fails before application startup.
The user requires native execution without x64 emulation.

## Decision

Use Numba 0.68.1 and its llvmlite 0.50.0 dependency on native Windows ARM64.
Declare platform-specific requirements and preserve the existing Numba release
lines on other platforms, including the Intel macOS compatibility constraint.
No numerical algorithm or application behavior is intentionally changed.

Set `NUMBA_CPU_NAME=generic` at application startup on native Windows ARM64,
unless the user explicitly overrides it. LLVM's detected Host CPU scheduling
model aborts during librosa JIT compilation on the tested Host; the generic
AArch64 target passes the runtime smoke check and still produces native ARM64
code. Apply the same runtime initialization to tests before collection.

Whenever selects its pure-Python wheel on this platform. Its typing overlay must
retain the primary license and copy third-party notices only when the installed
wheel supplies them, preserving the license bytes.

Build the locked SoXR and Rumdl source distributions with standard installations
of native ARM64 Visual Studio C++ tools, the Windows SDK, CMake and Rust. Keep UV
as the Python and dependency manager. Do not replace SoXR's resampling algorithm
or omit Rumdl from development checks to avoid compilation.

Provide a PowerShell setup script that selects ARM64 Python explicitly and uses
the native ARM64 compiler and Rust host. Require wheels for Numba and llvmlite
instead of silently compiling LLVM. Keep the shared Python 3.12 version pin.
Add native acceptance checks for the actual installed runtime binary machine
types, alongside existing audio, database and GUI tests.

On Windows ARM64, Media Tools selects the native `BtbN.FFmpeg.GPL.9.0` package
with an explicit ARM64 installer architecture. The existing Gyan FFmpeg and
AcoustID Chromaprint packages have no native ARM64 installers. Do not offer
emulated Chromaprint installation there; explain the missing native package and
retain the existing path override for a user-provided native `fpcalc` build.

## Consequences

Native setup requires C++ and Rust development tools and compiles two packages
on first installation. Numba uses a newer release line only on Windows ARM64;
its numerical behavior must be covered by the existing analysis tests.

ADR-0225's optional managed Phase instrument-analysis installer remains
unsupported on native Windows ARM64. Acoustic analysis remains available.
This decision does not qualify Store packaging, optional GPU inference, or
physical iPod operations on ARM64.
