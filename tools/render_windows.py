"""Run Godot's rendering test on an isolated, non-interactive Windows desktop."""
import ctypes as c
from ctypes import wintypes as w
from pathlib import Path
import subprocess
import sys
import uuid


class Startup(c.Structure):
    _fields_ = [('size', w.DWORD), ('reserved', w.LPWSTR), ('desktop', w.LPWSTR),
                ('title', w.LPWSTR), ('dimensions', w.DWORD * 7), ('flags', w.DWORD),
                ('show', w.WORD), ('length', w.WORD), ('data', w.LPVOID),
                ('stdin', w.HANDLE), ('stdout', w.HANDLE), ('stderr', w.HANDLE)]


class Process(c.Structure):
    _fields_ = [('process', w.HANDLE), ('thread', w.HANDLE),
                ('pid', w.DWORD), ('tid', w.DWORD)]


def render(engine, soak):
    user = c.WinDLL('user32', use_last_error=True)
    kernel = c.WinDLL('kernel32', use_last_error=True)
    user.CreateDesktopW.restype = w.HANDLE
    name = 'SoloKartQA_' + uuid.uuid4().hex
    desk = user.CreateDesktopW(name, None, None, 0, 0x01FF, None)
    if not desk:
        raise c.WinError(c.get_last_error())
    try:
        root = Path(__file__).resolve().parents[1]
        log_path = root / (".godot/render.log" if soak else ".godot/render-preview.log")
        args = [str(engine), '--path', str(root), '--audio-driver', 'Dummy',
                '--disable-vsync', '--max-fps', '120', '--script', 'tests/render.gd',
                '--log-file', str(log_path)]
        if soak:
            args += ['--', '--soak']
        si = Startup(size=c.sizeof(Startup), desktop=name, flags=1, show=0)
        pi = Process()
        cmd = c.create_unicode_buffer(subprocess.list2cmdline(args))
        if not kernel.CreateProcessW(str(engine), cmd, None, None, False, 0x08004000,
                                     None, str(root), c.byref(si), c.byref(pi)):
            raise c.WinError(c.get_last_error())
        handle = w.HANDLE(pi.process)
        kernel.CloseHandle(w.HANDLE(pi.thread))
        try:
            if kernel.WaitForSingleObject(handle, 1900000 if soak else 60000):
                kernel.TerminateProcess(handle, 1)
                kernel.WaitForSingleObject(handle, 5000)
                raise TimeoutError('Render test timed out')
            code = w.DWORD()
            if not kernel.GetExitCodeProcess(handle, c.byref(code)):
                raise c.WinError(c.get_last_error())
            log = log_path.read_text(encoding='utf8')
            print(log[-1400:])
            if code.value or 'RENDER PASS' not in log or 'ERROR:' in log:
                raise RuntimeError(f'Godot exit {code.value:#x}, check {log_path}')
        finally:
            kernel.CloseHandle(handle)
    finally:
        user.CloseDesktop(w.HANDLE(desk))


if __name__ == '__main__':
    render(Path(sys.argv[1]).resolve(strict=True), '--soak' in sys.argv[2:])
