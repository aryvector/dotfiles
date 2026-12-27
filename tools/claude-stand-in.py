#!/usr/bin/env python3
"""A stand-in for Claude Code: it connects to the editor as the real one does and writes down what it is told. Lines typed into it:
propose <file> <old> <new>: shows a change as a comparison and says the answer. write <file> <text>: changes a file itself. bye: ends."""
import base64, json, os, select, socket, struct, sys, tty
from pathlib import Path

port = int(os.environ['CLAUDE_CODE_SSE_PORT'])
token = json.loads((Path.home() / f'.claude/ide/{port}.lock').read_text())['authToken']
s = socket.create_connection(('127.0.0.1', port))
s.sendall(f'GET / HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {base64.b64encode(os.urandom(16)).decode()}\r\nSec-WebSocket-Version: 13\r\nSec-WebSocket-Protocol: mcp\r\nx-claude-code-ide-authorization: {token}\r\n\r\n'.encode())
data = b''
while b'\r\n\r\n' not in data: data += s.recv(4096)
data = data.split(b'\r\n\r\n', 1)[1]
def tell(**what):
    text, mask = json.dumps({'jsonrpc': '2.0', **what}).encode(), os.urandom(4)
    n = len(text)
    s.sendall(bytes([0x81]) + (bytes([0x80 | n]) if n < 126 else bytes([0xFE]) + struct.pack('>H', n)) + mask + bytes(c ^ mask[i % 4] for i, c in enumerate(text)))
def told():
    global data
    while len(data) >= 2:
        n, at = data[1] & 127, 2
        if n == 126: n, at = struct.unpack('>H', data[2:4])[0], 4
        if len(data) < at + n: return
        text, data = data[at:at + n], data[at + n:]
        yield json.loads(text)
def say(text): print(text, end='\r\n', flush=True)
def call(n, name, **what): tell(id=n, method='tools/call', params={'name': name, 'arguments': what})

tell(id=1, method='initialize', params={'protocolVersion': '2024-11-05', 'capabilities': {}, 'clientInfo': {'name': 'stand-in', 'version': '1'}})
tell(method='notifications/initialized'); tell(method='ide_connected', params={'pid': os.getpid()})
if sys.stdin.isatty(): tty.setraw(0)
say('stand-in for Claude ' + ' '.join(sys.argv[1:]))
line, last, waits = '', None, None
while True:
    for ready in select.select([0, s], [], [])[0]:
        if ready == 0:
            for c in os.read(0, 4096).decode():
                if c != '\r': line += c; print(c.replace('\n', '\r\n'), end='', flush=True); continue
                say(''); word, *rest = line.split() or ['']; line = ''
                if word == 'propose':
                    path = Path.cwd() / rest[0]; text = path.read_text() if path.exists() else ''
                    waits = (path, f'✻ [{path.name}]'); call(2, 'openDiff', old_file_path=str(path), new_file_path=str(path), new_file_contents=text.replace(*rest[1:]) if text else rest[1] + '\n', tab_name=waits[1])
                elif word == 'write': Path(rest[0]).write_text(' '.join(rest[1:]) + '\n')
                elif word == 'bye': sys.exit()
        else:
            new = s.recv(65536)
            if not new: say('the editor is gone'); sys.exit()
            data += new
            for m in told():
                if m.get('method') == 'selection_changed':
                    p = m['params']; now = f"sees {Path(p['filePath']).name}: {p['text'][:30]!r}"
                    if now != last: say(now); last = now
                elif m.get('method') == 'at_mentioned': p = m['params']; print(f"@{Path(p['filePath']).name}" + (f"#{p['lineStart'] + 1}-{p['lineEnd'] + 1} " if p.get('lineStart') is not None else ' '), end='', flush=True)
                elif m.get('id') == 2:
                    answer = [c['text'] for c in m.get('result', {}).get('content', [])] or [str(m.get('error'))]
                    if answer[0] == 'FILE_SAVED': waits[0].write_text(answer[1])
                    say('answer ' + answer[0]); call(3, 'close_tab', tab_name=waits[1])
