#!/usr/bin/env python3
"""The strip above a tiled window and the mouse, in every theme: a click on the title leaves the pointer where it is, a menu of a
program that lies over the strip gets its clicks (over the title and over the buttons), also one that keeps no hold of the mouse, as
in Chromium, and the buttons work at once after a click that opened no menu. nest.sh up, then this. With names as arguments: only these themes. About ten seconds for each."""
import sys, time

if sys.argv[1:2] == ['window']:      # two buttons, each opens a menu above itself that reaches out of the window; the right button: one without a hold
    import gi; gi.require_version('Gtk', '4.0')
    gi.require_version('Gdk', '4.0')
    from gi.repository import Gdk, Gtk
    SMALL = '* { font: 12px sans-serif; min-height: 0; margin: 0; padding: 0; border-width: 0; box-shadow: none; } button { min-height: 26px; min-width: 60px; }'
    def start(app):
        # The same size in every theme, or a menu that finds no room above goes below.
        css = Gtk.CssProvider(); css.load_from_string(SMALL); Gtk.StyleContext.add_provider_for_display(Gdk.Display.get_default(), css, 900)
        window = Gtk.ApplicationWindow(application=app, title='a window with a rather long name ' * 3); both = Gtk.CenterBox(valign=Gtk.Align.START, margin_top=54); window.set_child(both)
        def opener(put):
            button = Gtk.Button(label='open', margin_start=60, margin_end=8); put(button)
            menu = Gtk.Popover(position=Gtk.PositionType.TOP, has_arrow=False); menu.set_parent(button); box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL); menu.set_child(box)
            for n in range(3):
                item = Gtk.Button(label=f'item {n}'); box.append(item)
                item.connect('clicked', lambda _, n=n: (print('item', n, flush=True), menu.popdown()))
            def open(hold): menu.set_autohide(hold); menu.popup()
            button.connect('clicked', lambda _: open(True)); right = Gtk.GestureClick(button=3); right.connect('pressed', lambda *_: open(False)); button.add_controller(right)
        opener(both.set_start_widget); opener(both.set_end_widget); window.present()
    app = Gtk.Application(application_id='aryshell.strips'); app.connect('activate', start); sys.exit(app.run([]))

import subprocess
import nestlib
from nestlib import check, hypr, inside, keys, nest, shells, tools
themes = sys.argv[1:] or sorted(p.parent.name for p in (tools.parent / 'shell/themes').glob('*/theme.json') if '"coming"' not in p.read_text())
log = nest / 'strips.log'
def ours(): return [w for w in hypr('clients') if w['class'] == 'aryshell.strips']
def opened():
    subprocess.Popen([tools / 'nest.sh', 'in', 'setsid', 'python3', __file__, 'window'], stdout=log.open('w'), stderr=subprocess.DEVNULL)
    for _ in range(60):
        time.sleep(.1)
        if ours(): time.sleep(.6); return ours()[0]
    sys.exit('the window did not open')
def pointer(): return tuple(int(n) for n in inside('hyprctl', 'cursorpos').split(','))
def said():
    text = log.read_text(); log.open('w').close(); return text.strip('\0\n')

for theme in themes:
    inside(tools / '../bin/aryshell', 'theme', theme); time.sleep(2.5); pid = shells()
    window = opened(); (x, y), (w, h) = window['at'], window['size']
    moved = []
    for right in (90, 200, 400):
        keys(f'at:{x + right},{y - 14}', 'wait:120', 'click', 'wait:150')
        at = pointer()
        if max(abs(at[0] - x - right), abs(at[1] - y + 14)) > 2: moved.append((right, at))
    check(f'{theme}: a click on the title leaves the pointer there', moved, [])
    for name, at, click in ('title', x + 85, 'click'), ('buttons', x + w - 35, 'click'), ('title, without a hold,', x + 85, 'click:right'), ('buttons, without a hold,', x + w - 35, 'click:right'):
        got = []
        for _ in range(2):
            keys(f'at:{at},{y + 67}', 'wait:150', click, 'wait:400', f'at:{at},{y + 20}', 'wait:120', f'at:{at},{y - 13}', 'wait:150', 'click', 'wait:350'); got.append(said())
        check(f'{theme}: the item of a menu over the {name} is chosen', got, ['item 0'] * 2)
    # A click that opens nothing, then straight to the last button of the strip.
    if ours():
        for at in (18, 30, 45, 60, 75):
            keys(f'at:{x + w - 300},{y + 400}', 'click', 'wait:60', f'at:{x + w - at},{y - 16}', 'wait:130', 'click', 'wait:450')
            now = ours()
            if not now: break
            if now[0]['floating'] or now[0]['fullscreen'] or now[0]['at'] != [x, y]: break
        check(f'{theme}: a button of the strip works right after a click in the window', not now or bool(now[0]['floating'] or now[0]['fullscreen'] or now[0]['at'] != [x, y]), True)
        for left in now: inside('hyprctl', 'dispatch', f'hl.dsp.window.close({{ window = "address:{left["address"]}" }})')
    time.sleep(.6)
    check(f'{theme}: the shell is the same one', shells(), pid)
print(f'\n{nestlib.failed} failed' if nestlib.failed else '\nall right')
sys.exit(bool(nestlib.failed))
