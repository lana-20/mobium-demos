"""Run a command on a Windows computer's signed-in desktop, from an SSH session.

    python desk.py mobium mcp --device windows

A program started over SSH runs outside every desktop: it can see no window
and move no pointer. This starts the command on the desktop of the user who is
signed in, as a scheduled task, and carries its input, output and exit code
over a named pipe. The task is removed when the command ends, and the command
ends when its input does.
"""
import os
import secrets
import subprocess
import sys
import threading
from multiprocessing.connection import Client, Listener

ME = os.path.abspath(__file__)


def serve(pipe, key, argv):
    """On the desktop: run the command, its streams on the pipe."""
    with Client(pipe, authkey=bytes.fromhex(key)) as conn:
        p = subprocess.Popen(argv, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                             creationflags=subprocess.CREATE_NO_WINDOW, cwd=os.path.dirname(ME))

        def feed():
            try:
                while data := conn.recv_bytes():
                    p.stdin.write(data)
                    p.stdin.flush()
            except (EOFError, OSError):
                pass
            p.stdin.close()

        threading.Thread(target=feed, daemon=True).start()
        lock = threading.Lock()

        def out(kind, stream):
            while data := os.read(stream.fileno(), 65536):
                with lock:
                    conn.send_bytes(kind + data)

        errors = threading.Thread(target=out, args=(b"e", p.stderr))
        errors.start()
        out(b"o", p.stdout)
        errors.join()
        conn.send_bytes(b"x" + str(p.wait()).encode())


def powershell(script):
    subprocess.run(["powershell", "-NoProfile", "-NonInteractive", "-Command", script], check=True,
                   stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL)


def run(argv):
    name = f"mobium-desk-{secrets.token_hex(4)}"
    key, pipe = secrets.token_hex(16), rf"\\.\pipe\{name}"
    args = subprocess.list2cmdline([ME, "--serve", pipe, key, *argv]).replace("'", "''")
    python = os.path.join(os.path.dirname(sys.executable), "pythonw.exe").replace("'", "''")
    with Listener(pipe, authkey=bytes.fromhex(key)) as listener:
        powershell(
            f"$a = New-ScheduledTaskAction -Execute '{python}' -Argument '{args}';"
            "$p = New-ScheduledTaskPrincipal -UserId \"$env:COMPUTERNAME\\$env:USERNAME\" -LogonType Interactive -RunLevel Limited;"
            "$s = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit 0;"
            f"Register-ScheduledTask -TaskName {name} -Action $a -Principal $p -Settings $s | Out-Null;"
            f"Start-ScheduledTask -TaskName {name}")
        try:
            conn = listener.accept()

            def feed():
                while data := os.read(0, 65536):
                    conn.send_bytes(data)
                conn.send_bytes(b"")

            threading.Thread(target=feed, daemon=True).start()
            while True:
                data = conn.recv_bytes()
                if data[:1] == b"x":
                    return int(data[1:])
                os.write(1 if data[:1] == b"o" else 2, data[1:])
        except EOFError:
            return 1
        finally:
            powershell(f"Unregister-ScheduledTask -TaskName {name} -Confirm:$false")


if sys.argv[1:2] == ["--serve"]:
    serve(sys.argv[2], sys.argv[3], sys.argv[4:])
elif len(sys.argv) < 2:
    sys.exit(__doc__)
else:
    code = run(sys.argv[1:])
    sys.stdout.flush()
    os._exit(code)
