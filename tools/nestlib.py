"""What the check scripts share. They talk to the test session of nest.sh and to nothing else."""
import json, os, subprocess, sys, time
from pathlib import Path

tools = Path(__file__).parent
nest = Path(os.environ['XDG_RUNTIME_DIR'], os.environ.get('NEST', 'nest'))
failed = 0

def inside(*cmd): return subprocess.run([tools / 'nest.sh', 'in', *cmd], capture_output=True, text=True).stdout.strip()
def hypr(what): return json.loads(inside('hyprctl', what, '-j') or '{}')
def active(): return hypr('activewindow').get('class')
def order(): return [w['class'] for w in sorted(hypr('clients'), key=lambda w: w['focusHistoryID'])]
def shells():
    """The shells of the test session, never the real one. Those of other sessions may end while we look."""
    def ours(p):
        try: return f'XDG_RUNTIME_DIR={nest}\0'.encode() in Path(f'/proc/{p}/environ').read_bytes()
        except OSError: return False
    return [int(p) for p in subprocess.run(['pgrep', '-f', '^qs -c aryshell'], capture_output=True, text=True).stdout.split() if ours(p)]
def submap(): return inside('hyprctl', 'repl', 'hl.get_current_submap()')
def keys(*steps):
    """Send the steps, wait until everything has settled, return {step: ms when it was sent}."""
    out = subprocess.run([sys.executable, tools / 'keys.py', *steps, 'wait:500'], capture_output=True, text=True)
    if out.returncode: sys.exit(out.stderr)
    return {line.split(' ', 1)[1]: float(line.split()[0]) for line in out.stdout.splitlines()}
def check(name, got, want):
    global failed
    ok = got == want
    failed += not ok
    print('ok  ' if ok else 'FAIL', name, '' if ok else f': got {got!r}, want {want!r}', flush=True)
def focus(cls): inside('hyprctl', 'dispatch', f'hl.dsp.focus({{ window = "class:^({cls})$" }})'); time.sleep(.6)
