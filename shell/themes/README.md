# A theme is a folder here

`menu` is the finished example. A folder with `"status": "coming"` in its `theme.json` is a place kept free: it shows in the
theme switcher and cannot be chosen. Take the line out when the theme can be used. No other file has to change.

## What it holds

| File | What it is | Gets, besides `t` |
|---|---|---|
| `theme.json` | everything about the theme that is not QML, see below | |
| `Desktop.qml` | `PanelWindow` on the bottom layer, one per screen: wallpaper and widgets | `modelData`, the screen |
| `Bar.qml` | an `Item`. `shell.qml` owns its window, so windows stay where they are when themes change | `bar`, that window |
| `WindowSwitcher.qml` | `PanelWindow`, Super+Tab. Follows the events in `hypr/init.lua` | |
| `Notices.qml` `Osd.qml` `Prompt.qml` | `PanelWindow`: notifications, volume, password | |
| `Launcher.qml` | `PanelWindow`, Super+Space. Draws what `services/Command.qml` finds | |
| `Sheets.qml` | a `Scope`, one per screen: config (Super+X), the dashboard (Super+Shift+X) and the sliders at the edges, see below | `bar`, the window of the bar |
| `Lock.qml` | an `Item` that only draws. `shell/lock.qml`, a process of its own, owns the window, the keys and the password. `shell/greeter.qml` shows the same file as the login screen, with `login: true`: say "log in" and not "locked" then, and leave out the keys f1 to f3 and everything about a session. No `qs.core` and no `qs.services` in there, no input, no program started | the `required` properties at the top of `menu/Lock.qml`, all of them |
| `Clock.qml` | an `Item` with `implicitWidth` and `implicitHeight`, `transformOrigin: Item.TopLeft`. The desktop shows it with `Part { name: "Clock"; fit: true; x; y; width; height }`, so a mix can put another one there | |
| `icons/<emblem>.svg`, `<emblem>-on.svg` | the names in `services/Apps.qml`. Always read from `t.icons`, never from `"icons/"` | |
| `preview/<part>.png` | how your part looks in the mix, 528 wide. `window` needs one. `cursor` is made by `tools/cursor-preview.py <id>` (needs pillow). Icons, clock and the logo of `fetch/` are drawn live | |
| `hypr.lua`, with `"hypr": true` | borders, gaps, shadow: one `hl.config({...})` | |

A file that is missing comes from `menu`. Start with `theme.json` and `Desktop.qml` and add the rest one by one.
Every root needs `required property var t`: the parsed `theme.json` of the theme the part belongs to, plus `t.dir` and
`t.icons`. Colours and fonts come from `t` only, because in a mix your part stands beside another theme's.
A part may have `property bool ready`: the change waits for it, up to 3 seconds, for a picture that still loads.

## Sheets: config and dashboard

`Sheets.qml` draws nothing itself. It makes each screen while it is open and lets it go after that:

    Scope {
        id: root
        required property var t
        required property var bar
        readonly property bool mine: Busy.sheetScreen === bar.screen?.name
        LazyLoader { active: root.mine && Busy.sheet === "config"; Panel { t: root.t; bar: root.bar } }
        LazyLoader { active: root.mine && Busy.sheet === "dashboard"; Dashboard { t: root.t; bar: root.bar } }
    }

- **Beside the launcher** the same `Panel` stands as a guest: `active: root.mine && Busy.sheet === "config" || Busy.beside === bar.screen?.name`, and in the
  panel `readonly property bool guest: Busy.sheet !== "config"`. A guest takes no keyboard and no focus grab, its `mask` is its column alone, and Esc or a click
  elsewhere is the business of the launcher. It says who it is (`Busy.guest = root`, null when it goes), and the focus grab of the launcher has it in `windows`. Switches and sliders work there; what needs a field to type in or opens a card calls `Busy.toggle("config")` first.
- `Panel` and `Dashboard` are `PanelWindow`s of your folder, named as you like. To draw only one of them yourself, write
  `import "../menu" as Menu` and use `Menu.Dashboard { t: Themes.of("menu"); bar: root.bar }` for the other. `EdgeSlider` the same way, or leave it out.
- `Busy` opens and closes them. In yours: `Busy.sheet = ""` on Esc, a `HyprlandFocusGrab` with your window and `bar` that does the same,
  and namespaces that begin with `aryshell-`. From your bar call `Busy.toggle("config")` and `Busy.toggle("dashboard")`. A change of theme closes them.
- Config must have: every switch of `Switches.here` (`label`, `on`, `detail`; a press is `Switches.press(name)`), `Switches.said` (what the last press did),
  the question `Switches.ask` with its answers `Switches.answer(true)` and `answer(false)`, `Switches.profiles`, and lock, sleep, log out, restart and shut down
  through `Switches.lock()` and `Switches.question("suspend")`, `"logout"`, `"reboot"`, `"poweroff"`. The question also stands in the lists under the bar.
- **A dashboard has a `Board`** (`services/Board.qml`): the parts, the keys and what each does are the same in every theme, the theme only draws them.
  `Board { id: board; onLeave: root.leave() }` and `readonly property var desk: board` in a `FocusScope` with `focus: true; Keys.onPressed: event => board.key(event)`, a `BoardField { board: root.desk; what: "new" }` for each of
  `"new"`, `"day"` and `"edit"`, a `BoardText` for the note. A click calls the same functions as a key: `board.pick(date)`, `board.edit(task)`, `board.goTo("p")`.
  Show which part has the keys (`board.part`), its line (`board.at`), the question (`board.asks` with `Busiest.hard`, and `Switches.ask`) with the answer that is
  chosen (`board.sure`), and `board.keys` while `board.help`. `tools/check-board.py` checks the shared part.
- **The VPN and the power always ask.** Never call `Vpn.disconnect()` or start `systemctl` yourself, and keep "yes" away from the place that was clicked.
- Sound is `Audio`, brightness `Brightness` (while `note` is not empty show that text instead of the number), the timer `Pomodoro`, updates `Updates`; see "What the parts can use".
- Nothing may move under the pointer: the list of programs that play keeps its height while config is open.

## theme.json

- `id` (the folder), `order`, `name`, `kanji`, `line` (a few words) and `say` (a sentence) for the switcher
- also for the switcher, all optional: `changes` (what the theme brings), `prints` and `hangs` (what it does with a wallpaper and where that hangs), `face`: how the switcher looks and changes away from this theme, `gaze` (also when it is missing), `loop`, `onair`, `lineup`, `tryon` or `cards`. `mid`: the column of 2560 where the face is, for the switchers that show a desktop upright; a picture with its face elsewhere has a `mid` of its own in `pictures`
- `dark` and `light`: colours. `light` only names what differs
- `night`: optional, only for a theme whose login screen stays dark in light too: the colours of its row of keys there, what differs from `dark` (`{}` for nothing)
- `floods`: only for a theme whose colours follow its wallpaper: `"<name>": { "dark": {…}, "light": {…}, "words": { "pale": {…}, "ink": {…} } }`. In `pictures` each file says its `flood` and which `words` read on it. `t.dark` and `t.light` are then those of the picture that hangs, and `t.hung.dark` / `t.hung.light` say its `file` and the rest of its entry (`shell/flood.js`).
- `settings`: how the settings window looks while this theme is on. Colours are names from `dark` and `light`, or `#rrggbb`. All optional: `on` ([fill, text] of what is chosen),
  `edge` and `line` (the border and its width), `radius`, `cast` ([x, y, colour], the hard block behind it), `head` (`plate`, `tab`, `rule`, `line`, `wedge`, `rip`, `bracket`, `band`, or none)
  with `mark` and `onMark` for its colour, `big` (the font of the title: `display`), `size`, `bold`, `words` (the font of the text: `mono`), `names`, `nameSize`, `caps` and `lean` for the pages at the left, `slip` (a colour that shows under the chosen one)
- `fonts`: `mono`, `display`, and `files` to load. JetBrains Mono is always loaded
- `bar`: `edge` (top, bottom, left, right), `size`, and `zone` when it reserves less than it draws, in 1/1440 of the screen height. `high`: how much of the screen it takes, when that is not what it is drawn at: the bar is scaled to it, words and all
- `parts`: what others may borrow, each with a name and a few words: `window`, `icons`, `clock`, `sounds`, `cursor`, `fetch`
- `cursors`: more cursors than the one in `parts`, `"katana": ["its name", "a few words"]`. The files stand in `cursor-katana/` (`tools/cursor-cut.py` makes them from four drawings), its picture is `preview/cursor-katana.png`, and the mix calls it `samurai:katana`
- `widgets`: names the owner can switch off. Ask `Look.shows("music")`
- `picture`: the wallpaper to start with. `pictures`: for a file name, `eye`: where the eyes are in it, 0 to 1
  Samurai also takes figures that are cut out (`at`, `face` and `low`, see its Desktop.qml): they stand in front of the time, on `pieces/<name>.jpg`.
- `eye` and `cut`: the height of the eyes on your desktop and the left edge of the band the switcher cuts out there, in 1/1440
- `apps`, `cursor`, `fetch`: see `tools/render.py`

## Shared

- `qs.services`: windows, sound, music, network, notifications, weather and so on. A theme draws them and starts no program itself.
- A picture of a window: `WindowView`, never a `ScreencopyView` with `live`. Hyprland 0.57 ends the shell when a window closes in the moment its picture is asked for, so ask rarely: `every: 33` for the chosen window, `400` for the others, `0` for a still.
- Workspaces: `Windows.enter(team)` goes to one, `Windows.front` is the window in front, and `Windows.idOf(workspace)` is what `team.id` compares with.
  Hyprland gives every named and special workspace the same `id`, so never compare or address one by that. `Apps.title(w)` is the title, empty when it only repeats the name of the app.
- The switcher lets the mouse drag a window to another workspace, `Windows.send(w, team.to)`, and to a new one, `Windows.send(w, Windows.fresh)`.
- The bar is made of signs. `Marks` (services) knows what is to be told: for each of `Marks.names`, and `bell` and `settings`, if it is there at all, which
  sign, a number at most, and one word. `BarMark { what; from: Qt.resolvedUrl("signs/"); tip }` draws it and does the clicks and the wheel; `opens(list)`
  asks for the list of the theme: networks, vpn, devices, profiles or notes. The theme gives the ink, the font and a ground as a child with `z: -1`.
  `BarTray` is the tray, `BarRun` the line that follows the song, `BarWord` the word under the pointer. The signs are SVG files of 24 x 24 in `signs/`, and
  the same with `-ink` for a pale ground. `Marks.sum(row, "bare")` adds up what the things in a row need, to find out what has to give way.
- The bar shows `NetMark { ink: ... }`, how the machine is connected (`square: true` for a pixel face, `Net.words` in words), and while `Film.on` a red
  dot with `Film.time`; a click on that is `Film.toggle()`. It may take the place of something else, but nothing may jump or be cut off.
- The words of the song: `Lyrics.line` with `before` and `next`, on the desktop and the dashboard, only while `Lyrics.here`. `line` is empty while only the music
  plays. They come from a stranger: plain text, cut to one or two lines. A new line may slide or fade in once, less than half a second; nothing runs in between.
- `qs.core`: `Look.light`, `Look.motion` (full, less, none), `Look.shows(widget)`, `Look.picture(id)` (a file url or ""). `Themes` and `Choice` belong to the switcher.
- Pictures by other artists stand in `wallpapers/others/<id>/`, apart from the theme, and `install.sh` copies them to `~/.local/share/aryshell/<id>/` for those who want them. Without one the theme must still look whole.
  The switcher takes its own still of your desktop once it has been on; until then it shows `preview.jpg` from that folder, and `previews/<name>.jpg` for any other of its pictures.

## What the parts can use

All of these are in `qs.services`. What other programs say (titles, names, words of a song) is already cleaned; show it with `textFormat: Text.PlainText`.

### Windows: windows and workspaces

- `go(w)`: to a window, from the switcher, a dock, a map, everywhere. It gets the keys and comes in front of the floating ones, also when your screen closes in
  that moment. Never send `hl.dsp.focus` for a window yourself. A tiled one stays below the floating ones: Hyprland always draws them in that order.
- `called(team)`: what a workspace is called, "2 work", "7" for one without a word, "music" for a named one. `called(team, true)`: the short form, "2".
  Both take a number too, also of a workspace that does not exist yet: `called(3)`.
- The icon of a window in a bar or dock: a click is `go(w)`, a middle click `close(w)`, a right click shows `choices(w)`: [{ name, run }], "close", "float or
  tile", "keep on top", "to 2 work", "to a new workspace". You draw the list and close it.

      MouseArea {
          acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
          onClicked: event => event.button === Qt.LeftButton ? Windows.go(w) : event.button === Qt.MiddleButton ? Windows.close(w) : root.ask(Windows.choices(w))
      }

### Command: the launcher

- `pick(event, first, shown)`: Alt+1 to Alt+9 take a row, on a French keyboard too. `first` is the number of the first row on the screen, `shown` how many
  there are. The first line of the key handler. The sign beside a row is `index + 1`, whatever the row is:

      if (Command.pick(event, root.first, root.shown)) return;

- `tabs` ends with "actions": wifi, screenshot, timer, sleep and so on. They are in "all" too, like the shortcuts.
- An entry with `stay` leaves the launcher open (brightness). `id: "web"` is the last row of "all" and searches the web; `id: "sum"` and `id: "timer"` may stand first in "all".
- Signs in front: "=" a sum, ">" a command, ":" an emoji, "+" a task for the to-do list. All come as rows; `about` says which it is.

### Binds: the shortcuts

- `list`: [{ `group`, `keys`, `what` }], one group after the other in the order of `groups` ("windows", "workspaces", "shell", "sound and screen", "programs",
  "other"), for example { group: "windows", keys: "super + q", what: "close the window" }. Call `refresh()` when your list opens.
- `app`: the emblem of the program that Super and a letter goes to: `Binds.list.find(bind => bind.app === "brave")?.keys`.
- In the launcher the rows of the tab "keys" have the same `group`: draw it as a heading where it changes.

      Repeater { model: Binds.list; Row { required property var modelData; Text { text: modelData.keys } Text { text: modelData.what } } }

### Settings: time, date, the settings window and the town

- **Time and date**: `Settings`. The owner chooses 12 or 24 hours, 25 dec or dec 25, monday or sunday, so no part writes `Qt.formatTime` or `"ddd d MMM"` itself.
  `Settings.time(date)` is `19:05` or `7:05 pm`. For a clock in pieces: `Settings.hour(date)` (`19` or `7`), `Qt.formatTime(date, "mm")`, `Settings.half(date)` (empty or `pm`: leave room for it).
  `Settings.date(date, "ddd d MMM")` is `Fri 25 Dec` or `Fri Dec 25`; write the format with the day before the month, small letters are yours to make.
  A calendar: `Settings.weekdays` are the heads of its columns, `Settings.column(date)` says in which of them a date stands, so the first cell is `new Date(year, month, 1 - Settings.column(first))`.

      Mono { text: Settings.date(clock.date, "ddd d MMM").toLowerCase() + " · " + Settings.time(clock.date) }

  `Lock.qml` has no services: `import "../../services/when.js" as When`, then `When.time(clock.date, t.twelve)`, `When.date(clock.date, "ddd d MMM", t.monthFirst)`, `When.hour(clock.date, t.twelve)`.
- **The settings window**: `Settings.show()`, or on a page `Settings.show("weather")`: general, weather, programs, notifications, timer, theme, shortcuts, about. Config has a button for it. It closes config and the launcher itself.
- **Drawing on a screenshot** (`switchers/Draw.qml`) stands in the same frame and takes its colours from the same `settings`: nothing to build.
- **The town of the weather**: `Town { t: root.t; width: 420 }` in the dashboard, beside the weather. It shows the town, or "set a town" without one, and turns into the field and its list on a click.
  The list lies over what is below it (`up: true`: above it), so nothing may clip it, and the item it stands in comes after its neighbours or has a higher `z`. The weather opens it too: `Town { id: town; ... }` and `TapHandler { onTapped: town.open = true }`.
  `size`, `ink`, `faint`, `ground`, `accent` and `family` can be set. Never write "aryshell weather <town>" for the owner to type.
  Behind it: `Weather.town` (its name, empty without one), `Weather.find(text)`, `Weather.matches` (`{ name, where, region, country }`), `Weather.choose(match)`, `Weather.off()`, `Weather.searching`, `Weather.trouble`.
- The weather itself: `Weather.hours` (the next six: { `at`, `warm`, `code`, `name` }) and `Weather.days` (the next five: the same with `date` and `cold`), both [] without an answer.
- `Weather.text` ends in a time, which can be `7:05 pm`: take it apart with `(sunrise|sunset) (.+)$`.
- A program in a terminal: `Settings.terminal` is the command of the one the owner chose.

### Notifs: notifications

- `now`: what stands on the screen at this moment, at most three. Critical ones first, then as they came. Nothing else has to be asked: over a film or
  a game only critical ones are in it, and nothing on a shared screen, in a recording (critical ones come right after) and while the password prompt, a list under the bar, config or
  the dashboard is open. The others wait for a place. `hidden`: go at once, without an animation.
- Time is yours: a timer of `note.time` ms for each one in `now` that is not `critical`, not while the mouse is on it, then `Notifs.leave(note)`.
- `WlrLayershell.layer: Busy.layer` in `Notices.qml` and `Osd.qml`, or a fullscreen window covers them.
- A note: `title`, `body`, `app` (name of the program), `who` (the same for an `Emblem`: `app: note.who`), `picture` (a url or ""), `when` ("18:20", "yesterday 18:20",
  "Mon 18:20", "3 Dec 18:20", as the owner writes times and dates), `at`, `critical`, `read`, `answers` (a click has something to open), `actions` ([{ id, text }], for buttons).
- `note.click()`: opens it. It stays in the list, a critical one also on the screen. `note.drop()`: the x, takes it out. `note.run(action.id)`: a button.
- The list: `groups`, newest first, one per program and day: { `first` (a new day begins, draw `day` above it), `day` ("today", "yesterday", "Monday", "3 December"),
  `app`, `who`, `notes`, `key` }. `all` is the same without groups. `unread`, `readAll()`, `clear()`, `quiet`, `toggleQuiet()`.
- By keyboard: `chosen` is the note the keys are at (mark it, keep it in view), `Keys.onPressed: event => Notifs.key(event)` does up, down, Enter (click) and Delete (x).

      Image { visible: note.picture; source: note.picture; sourceSize.width: 96; asynchronous: true; cache: false }      // always with sourceSize and without cache

Pictures are never written to disk. The lock screen gets the number of unread ones and nothing else.

### Audio: the volume display

- `shows`: whether the display may come. False while the screen is shared or recorded, true over a film. `stay`: how long, in ms (shorter over a film). `Busy.on`: make it small.
- `onChanged(ofMicrophone)` says when. `volume` (0 to 100), `muted`, `deaf` (the microphone), `step(2)`, `mute()`, `wheel(event)` for a sound sign.
- `listener`: the name of a program that hears the microphone, or "". The mark `rec` shows it; a bar without marks draws a dot of its own.
- Louder unmutes, whoever does it. A slider only sets `Audio.speaker.audio.volume`.

      Connections { target: Audio; function onChanged(ofMicrophone) { if (!Audio.shows) return; stay.restart() } }
      Timer { id: stay; interval: Audio.stay }
      visible: stay.running && Audio.shows

### Todo: the to-do list

- `tasks`: ALL open tasks, the next one too, as they stand in the file. `next`: the one whose time comes next, or null. `rest`: all open ones but `next`; whoever
  draws only `rest` has to draw `next` as well.
- `all`: for a list to work with. Open ones by time, then those without a time, then what is done. `done`: only the words of what is done.
- A task: `what`, `time` ("09:30" or ""), `when` (a Date or null), `done`, `text` (what to put in a field to change it). `Todo.late(task)`: its time is over.
- `add(text)`, `change(task, text)`, `tick(task)`, `untick(task)`, `remove(task)`. False: nothing was changed, because there were no words or the file is
  different by now; the list shows what is there. Take the tasks fresh from `all`, a kept one may be old.
- Text begins with the day and the time, if it has any: "tomorrow 9:30 dentist", "fri train", "18:00 call", "sun 7pm film", "2026-12-31 rent". `Todo.read(text)` gives
  { `what`, `day`, `time` } without writing: show it while somebody types.
- A task whose time comes sends a notification by itself, one with only a day at nine in the morning.

      TextInput { onAccepted: if (Todo.add(text)) clear() }
      Repeater { model: Todo.all; MouseArea { required property var modelData; onClicked: modelData.done ? Todo.untick(modelData) : Todo.tick(modelData) } }

### Pomodoro: focus and timer

- `running`, `begun` (it runs or was stopped on the way), `time` ("24:59"), `left` and `total` in seconds, `name` ("focus", "break" or "timer"), `about` ("then a break of 5 min"),
  `today` (how many are done). `toggle()`, `reset()`.
- `count("10 min")` starts a plain timer, also "90 s" or "1h30"; false when it is no time. A focus that ran waits and stands there again afterwards. `read(text)`: the same as seconds.
- `work` and `rest` are the lengths in seconds, `setLengths(25, 5)` sets them in minutes.

### Battery

- `here` is false on a computer without one: show nothing at all. `level` (percent), `charging`, `plugged`, `full`, `low` (10 % or less), `left` ("2:10" or ""), `words` ("2:10 left", "1:05 until full", "full").
- The warning is a critical notification that comes by itself, once per discharge.

      Mono { visible: Battery.here; text: Battery.level + "%"; color: Battery.low ? c.acc : c.fg }

### Media: the song

- `here`: a bar shows the song. It stays for ten minutes after a pause; draw it dimmed while `playing` is false.
- `title`, `artist`, `album`, `cover` (a url or "", never from the internet), `time`, `toggle()`, `next()`, `previous()`, `canNext`, `canPrevious`, `player` for the rest.
- The lock screen has no services: it gets `player` (`trackTitle`, `trackArtist`, `isPlaying`), which stays when it is paused. The keys are F4 for pause and F5 for the next one;
  write them next to the song.

      MouseArea { visible: Media.here; opacity: Media.playing ? 1 : 0.5; onClicked: Media.toggle() }

### Clipboard

- `items`: the pinned ones first, then the newest. An item has either `text` or `picture` (a url), and `pinned`. `copy(item)`, `pin(item)` (pins it or lets it go), `remove(item)`, `forget()` (all but the pinned).
- `rule`: one line to show there: locking empties it, pins stay. Pins are written to disk, everything else is in memory only.
- In the launcher each row of `Command.clips` has its item as `clip`.

      Image { visible: item.picture; source: item.picture; sourceSize.height: 160; asynchronous: true; cache: false }

### Sounds

- Off until the owner wants them: `on`, `set(true)`. Notifications, the end of a timer and the volume play by themselves.
- A theme brings its own with `"sounds"` in `parts` and `sounds/notice.wav`, `critical.wav`, `timer.wav`, `tick.wav` in its folder, short and quiet. What is missing comes from
  `shell/sounds`, which `tools/make-sounds.py` makes.

### Busy

- `on`: a fullscreen window, a game or a shared screen. `shared`: only the last. `layer`: see Notifs. A list under the bar that has set `Busy.popout` is closed when
  that lasts longer than a screenshot; do not close it yourself.
- `toggle("config", "updates")`: what of the sheet is wanted. Your sheet reads `part` when it is made and goes there.

## Never

1. Cover, move, resize or tint a window, or take a key, the focus or a click it did not ask for.
2. Move by itself while a window is on the screen. `Windows.bare` names the screens that are empty.
3. Show anything while `Busy.on`: a fullscreen window, a game, a shared screen. Two things may, and their services know when: `Notifs.now` and `Audio.shows`.
4. Poll or animate while nobody sees it. Idle is at most 1 % of one core and 300 MB.
5. Touch `shell.qml` or another theme.

## Test

    export NEST=nestmine                    # your own session, never the real desktop
    tools/nest.sh up
    tools/nest.sh in bin/aryshell theme <id>
    tools/nest.sh shot /tmp/a.png
    tools/nest.sh in qs -c aryshell log     # errors with file and line
    tools/nest.sh down
    tools/check-themes.py /tmp/themes       # switching itself, about 9 minutes, starts its own session

A theme with an error does not come on; the one before stays and a message names the file and line. A changed file is read at
the next start of the shell: `tools/nest.sh in bin/aryshell shell on`.
