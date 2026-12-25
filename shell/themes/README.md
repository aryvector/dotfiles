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
| `Lock.qml` | an `Item` that only draws. `shell/lock.qml`, a process of its own, owns the window, the keys and the password. No `qs.core` and no `qs.services` in there, no input, no program started | the `required` properties at the top of `menu/Lock.qml`, all of them |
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
  the question `Switches.ask` with its answers `Switches.answer(true)` and `answer(false)`, `Switches.profiles`, and lock, suspend, reboot and power off
  through `Switches.lock()` and `Switches.question("suspend")`, `"reboot"`, `"poweroff"`. The question also stands in the lists under the bar.
- **The VPN and the power always ask.** Never call `Vpn.disconnect()` or start `systemctl` yourself, and keep "yes" away from the place that was clicked.
- Sound is `Audio`, brightness `Brightness` (while `note` is not empty show that text instead of the number), the timer `Pomodoro`, updates `Updates`.
- Nothing may move under the pointer: the list of programs that play keeps its height while config is open.

## theme.json

- `id` (the folder), `order`, `name`, `kanji`, `line` (a few words) and `say` (a sentence) for the switcher
- also for the switcher, all optional: `changes` (what the theme brings), `prints` and `hangs` (what it does with a wallpaper and where that hangs), `face`: how the switcher looks and changes away from this theme, `gaze` (also when it is missing), `loop` or `onair`
- `dark` and `light`: colours. `light` only names what differs
- `fonts`: `mono`, `display`, and `files` to load. JetBrains Mono is always loaded
- `bar`: `edge` (top, bottom, left, right), `size`, and `zone` when it reserves less than it draws, in 1/1440 of the screen height
- `parts`: what others may borrow, each with a name and a few words: `window`, `icons`, `clock`, `sounds`, `cursor`, `fetch`
- `widgets`: names the owner can switch off. Ask `Look.shows("music")`
- `picture`: the wallpaper to start with. `pictures`: for a file name, `eye`: where the eyes are in it, 0 to 1
- `eye` and `cut`: the height of the eyes on your desktop and the left edge of the band the switcher cuts out there, in 1/1440
- `apps`, `cursor`, `fetch`: see `tools/render.py`

## Shared

- `qs.services`: windows, sound, music, network, notifications, weather and so on. A theme draws them and starts no program itself.
- A picture of a window: `WindowView`, never a `ScreencopyView` with `live`. Hyprland 0.57 ends the shell when a window closes in the moment its picture is asked for, so ask rarely: `every: 33` for the chosen window, `400` for the others, `0` for a still.
- Workspaces: `Windows.enter(team)` goes to one, `Windows.front` is the window in front, and `Windows.idOf(workspace)` is what `team.id` compares with.
  Hyprland gives every named and special workspace the same `id`, so never compare or address one by that. `Apps.title(w)` is the title, empty when it only repeats the name of the app.
- The switcher lets the mouse drag a window to another workspace, `Windows.send(w, team.to)`, and to a new one, `Windows.send(w, Windows.fresh)`.
- The bar shows `NetMark { ink: ... }`, how the machine is connected (`square: true` for a pixel face, `Net.words` in words), and while `Film.on` a red
  dot with `Film.time`; a click on that is `Film.toggle()`. It may take the place of something else, but nothing may jump or be cut off.
- The words of the song: `Lyrics.line` with `before` and `next`, on the desktop and the dashboard, only while `Lyrics.here`. `line` is empty while only the music
  plays. They come from a stranger: plain text, cut to one or two lines. A new line may slide or fade in once, less than half a second; nothing runs in between.
- `qs.core`: `Look.light`, `Look.motion` (full, less, none), `Look.shows(widget)`, `Look.picture(id)` (a file url or ""). `Themes` and `Choice` belong to the switcher.
- Pictures by other artists stand in `wallpapers/others/<id>/`, apart from the theme, and `install.sh` copies them to `~/.local/share/aryshell/<id>/` for those who want them. Without one the theme must still look whole.
  The switcher takes its own still of your desktop once it has been on; until then it shows `preview.jpg` from that folder, or a plain band.

## Never

1. Cover, move, resize or tint a window, or take a key, the focus or a click it did not ask for.
2. Move by itself while a window is on the screen. `Windows.bare` names the screens that are empty.
3. Show anything while `Busy.on`: a fullscreen window, a game, a shared screen.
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
