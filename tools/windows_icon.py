"""Brand the official Godot 4.7.2 Windows template before Godot embeds the PCK."""
import ctypes as c
from pathlib import Path
import shutil
import struct
import sys
import tempfile

kernel = c.WinDLL('kernel32', use_last_error=True)
for func in ('BeginUpdateResourceW', 'LoadLibraryExW', 'FindResourceW', 'LoadResource', 'LockResource'):
    getattr(kernel, func).restype = c.c_void_p


def resources():
    ico = Path('assets/branding/icon.ico').read_bytes()
    group = bytearray(ico[:6])
    for i in range(struct.unpack_from('<H', ico, 4)[0]):
        entry = 6 + i * 16
        length, offset = struct.unpack_from('<II', ico, entry + 8)
        group.extend(ico[entry:entry + 12] + struct.pack('<H', i + 1))
        yield 3, i + 1, ico[offset:offset + length]
    yield 14, 'GODOT_ICON', bytes(group)


def brand():
    target = '.godot/solokart_template.exe'
    with tempfile.TemporaryDirectory(dir='.godot') as folder:
        copy = str(Path(folder) / 'template.exe')
        shutil.copyfile('.godot/windows_release_x86_64.exe', copy)
        update(copy)
        Path(copy).replace(target)
    return target


def update(target):
    handle = c.c_void_p(kernel.BeginUpdateResourceW(target, False))
    if not handle:
        raise c.WinError(c.get_last_error())
    try:
        for kind, name, data in resources():
            if not kernel.UpdateResourceW(handle, kind, name, 1033, data, len(data)):
                raise c.WinError(c.get_last_error())
    except BaseException:
        kernel.EndUpdateResourceW(handle, True)
        raise
    if not kernel.EndUpdateResourceW(handle, False):
        raise c.WinError(c.get_last_error())


def verify(path):
    module = c.c_void_p(kernel.LoadLibraryExW(str(Path(path).resolve()), None, 2))
    if not module:
        raise c.WinError(c.get_last_error())
    try:
        for kind, name, data in resources():
            res = c.c_void_p(kernel.FindResourceW(module, name, kind))
            if not res or kernel.SizeofResource(module, res) != len(data):
                raise ValueError(f'Invalid icon resource {name}')
            block = c.c_void_p(kernel.LoadResource(module, res))
            address = kernel.LockResource(block)
            if not address or c.string_at(address, len(data)) != data:
                raise ValueError(f'Icon mismatch {name}')
        print(f'ICON PASS {path}')
    finally:
        kernel.FreeLibrary(module)


if __name__ == '__main__':
    verify(sys.argv[1] if len(sys.argv) > 1 else brand())
