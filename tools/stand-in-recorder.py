#!/usr/bin/python3
"""gpu-screen-recorder for the test session of nest.sh: no picture, no sound, but it runs until SIGINT and writes its file."""
import signal, sys, time
from pathlib import Path
signal.signal(signal.SIGINT, lambda *_: (Path(sys.argv[sys.argv.index('-o') + 1]).write_text(' '.join(sys.argv[1:])), sys.exit()))
while True: time.sleep(1)
