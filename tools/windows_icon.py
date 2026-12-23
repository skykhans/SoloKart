"""Brand the official Godot 4.7.2 Windows template before Godot embeds the PCK."""
import ctypes as c
from pathlib import Path
import re
import shutil
import struct
import sys
import tempfile

kernel = c.WinDLL('kernel32', use_last_error=True)
for func in ('BeginUpdateResourceW', 'LoadLibraryExW', 'FindResourceW', 'LoadResource', 'LockResource'):
    getattr(kernel, func).restype = c.c_void_p


def version_info(version):
    # VS_VERSIONINFO uses DWORD-aligned blocks and UTF-16 code units for text lengths.
    def wide(text):
        return (text + '\0').encode('utf-16le')

    def block(key, value=b'', children=()):
        text = isinstance(value, str)
        if text:
            value = wide(value)
        data = bytearray(6) + wide(key)
        for part in (value, *children):
            data.extend(bytes(-len(data) % 4))
            data.extend(part)
        struct.pack_into('<3H', data, 0, len(data), len(value) // (2 if text else 1), int(text or not value))
        return data

    major, minor, patch = map(int, version.split('.'))
    numbers = (major << 16 | minor, patch << 16)
    fixed = struct.pack('<13I', 0xFEEF04BD, 0x10000, *numbers, *numbers, 0x3F, 0, 0x40004, 1, 0, 0, 0)
    strings = block('040904B0', children=[
        block('FileDescription', 'SoloKart'), block('ProductName', 'SoloKart'),
        block('FileVersion', version), block('ProductVersion', version),
        block('OriginalFilename', 'SoloKart.exe'),
    ])
    translation = block('Translation', struct.pack('<HH', 1033, 1200))
    return bytes(block('VS_VERSION_INFO', fixed, [
        block('StringFileInfo', children=[strings]), block('VarFileInfo', children=[translation]),
    ]))


def resources():
    project = Path('project.godot').read_text(encoding='utf8')
    version = re.search(r'^config/version="(.+)"', project, re.M)[1]
    yield 16, 1, version_info(version)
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
                raise ValueError(f'Invalid Windows resource {kind}/{name}')
            block = c.c_void_p(kernel.LoadResource(module, res))
            address = kernel.LockResource(block)
            if not address or c.string_at(address, len(data)) != data:
                raise ValueError(f'Resource mismatch {kind}/{name}')
        print(f'ICON AND VERSION PASS {path}')
    finally:
        kernel.FreeLibrary(module)


if __name__ == '__main__':
    verify(sys.argv[1] if len(sys.argv) > 1 else brand())
