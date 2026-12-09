"""Native Windows ARM64 acceptance for the installed dependency closure."""

import importlib
import struct
import sys
import sysconfig
from pathlib import Path

import pytest

pytestmark = pytest.mark.skipif(
    sys.platform != "win32" or sysconfig.get_platform() != "win-arm64",
    reason="Requires native Windows ARM64 Python and installed ARM64 dependencies",
)


def assert_arm64_image(path: Path) -> None:
    with path.open("rb") as stream:
        assert stream.read(2) == b"MZ", path
        stream.seek(0x3C)
        offset = struct.unpack("<I", stream.read(4))[0]
        stream.seek(offset)
        assert stream.read(4) == b"PE\0\0", path
        assert struct.unpack("<H", stream.read(2))[0] == 0xAA64, path


def test_python_is_native_arm64() -> None:
    assert_arm64_image(Path(sys.executable))


@pytest.mark.parametrize(
    "package", ["numpy", "scipy", "numba", "llvmlite", "soxr", "PySide6", "wasmtime"]
)
def test_runtime_dependencies_contain_native_arm64_binaries(package: str) -> None:
    module = importlib.import_module(package)
    assert module.__file__ is not None
    root = Path(module.__file__).parent
    binaries = [
        path for path in root.rglob("*") if path.suffix.lower() in {".pyd", ".dll"}
    ]
    assert binaries, f"No native binaries found in {root}"
    for path in binaries:
        # Qt 6.11.2 includes an unused ARM32 C++/CX companion. None of its Qt
        # DLLs or Python extensions imports it; native Qt does not load it.
        if package == "PySide6" and path.name == "vccorlib140.dll":
            continue
        assert_arm64_image(path)
