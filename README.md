<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/cover-dark.webp"><img src="pics/cover-light.webp" alt="aryshell: eleven desktops for Hyprland, one shell" width="838"></picture></p>

<p>
<a href="#watch"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-watch-dark.webp"><img src="pics/word-watch-light.webp" alt="Watch: the video" width="838"></picture></a>
<a href="#install"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-install-dark.webp"><img src="pics/word-install-light.webp" alt="Install: ./install.sh" width="838"></picture></a>
<a href="#party"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-party-dark.webp"><img src="pics/word-party-light.webp" alt="Party: eleven members" width="838"></picture></a>
<a href="#equip"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-equip-dark.webp"><img src="pics/word-equip-light.webp" alt="Equip: mix the parts" width="838"></picture></a>
<a href="#keys"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-keys-dark.webp"><img src="pics/word-keys-light.webp" alt="Keys: the move list" width="838"></picture></a>
</p>

**aryshell** is eleven complete desktops for Hyprland, in one Quickshell shell. Each one brings its own bar, window switcher, launcher, dashboard,
lock screen, icons, cursors, clock, terminal greeting and colours for your programs, in dark and in light.
Pick one like a party member. Then give it the cursor of another.

<a name="watch"></a>

https://github.com/user-attachments/assets/98c56a9a-c364-47bc-9885-90826876030e

<a name="install"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-install-dark.webp"><img src="pics/head-install-light.webp" alt="Install" width="838"></picture></p>

```
git clone https://github.com/aryvector/dotfiles
cd dotfiles
./install.sh --dry-run
./install.sh
```

The installer asks which themes you want, a town for the weather, whether to look up song lyrics, and whether to use the included pictures or your own.
Then it lists every package, every file and every line it will touch, and waits for one yes. `--dry-run` stops after the list.

- **Arch and systems based on it:** it does everything. The password is only for pacman, which also updates your system.
- **Other systems:** it sets up the files and lists what you still have to install.
- **Your own Hyprland config** stays. It gets one marked block; every file that is replaced is backed up first.
- **Changed your mind?** `./install.sh --uninstall` puts your old files back. The packages stay; it prints the command that removes them.

<details>
<summary>Without questions</summary>

```
./install.sh --yes --themes menu,torn --weather "Oslo" --lyrics no --wallpapers all --switch-on no
```

`./install.sh --help` explains each one.

</details>

<details>
<summary>Login screen</summary>

`./install.sh --login` makes the login screen after a restart look like the lock screen of the theme that was on last, dark or light. It is a step of its own: it needs your password, lists what it will do and waits for a yes. You see it after the next restart.

- It uses [greetd](https://sr.ht/~kennylevinsen/greetd/). If that is there, it gets another screen to start. If you have no login screen, it is installed and switched on. If you use another one, such as SDDM or GDM, nothing is touched and it says what to do.
- <kbd>F1</kbd> sleep, <kbd>F2</kbd> restart, <kbd>F3</kbd> shut down, <kbd>F4</kbd> another user, <kbd>F5</kbd> another session. They can be clicked too.
- **When something in it breaks**, a text login comes instead, after half a minute at most.
- **The way back:** `./install.sh --login-off`. If the screen stays black: <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>F2</kbd>, log in, `sudo /usr/share/aryshell-login/off`, `sudo reboot`.
- **After an update of this folder** run `./install.sh --login` again. What runs before the login is a copy that only root can change, so it does not follow by itself. `aryshell doctor` says when it is out of date.
- Another user of the computer who wants their own theme there runs `./install.sh --login` too.

</details>

<a name="party"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-party-dark.webp"><img src="pics/head-party-light.webp" alt="Party: eleven members, each a whole desktop" width="838"></picture></p>

Press <kbd>Super</kbd> + <kbd>&#96;</kbd> (the key left of 1) to pick a member, or name one: `aryshell theme torn`. `aryshell light` and `aryshell dark` change its look.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-menu-dark.webp"><img src="pics/member-menu-light.webp" alt="01 main menu: the menu of a stylish rpg" width="838"></picture></p>

**01 main menu** メニュー · `aryshell theme menu`<br>
Your computer is the main menu of a game: five huge words, and your windows are a party.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-manga-dark.webp"><img src="pics/member-manga-light.webp" alt="02 manga page: ink panels on a printed page" width="838"></picture></p>

**02 manga page** 漫画 · `aryshell theme manga`<br>
The desktop is one page of a magazine, printed in black and one spot colour.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-index-dark.webp"><img src="pics/member-index-light.webp" alt="03 index_: your site as a desktop" width="838"></picture></p>

**03 index_** 索引 · `aryshell theme index`<br>
The desktop is one more page of the site: a breadcrumb, dashed rows, and the day as a sentence.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-obi-dark.webp"><img src="pics/member-obi-light.webp" alt="04 obi: a printed book, one paper band" width="838"></picture></p>

**04 obi** 帯 · `aryshell theme obi`<br>
Ink, paper and one chartreuse band. It carries the blurbs while the page is empty and folds to a strip when you work.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-sticker-dark.webp"><img src="pics/member-sticker-light.webp" alt="05 sticker shell: ink, tape, stickers, a mascot" width="838"></picture></p>

**05 sticker shell** シール · `aryshell theme sticker`<br>
A cutting mat full of stickers. Every app is one, notes are paper under tape, and blink's face shows how the machine is doing.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-deck-dark.webp"><img src="pics/member-deck-light.webp" alt="06 command deck: a 1990s mecha control room" width="838"></picture></p>

**06 command deck** 司令室 · `aryshell theme deck`<br>
Everything is a readout. One bracket marks the thing that has the lock, and only what is inside it is in colour.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-ink-dark.webp"><img src="pics/member-ink-light.webp" alt="07 ink: her hair in ink, full of eyes" width="838"></picture></p>

**07 ink** 墨 · `aryshell theme ink`<br>
The empty desktop is her hair, and it has eyes in it. The moment a window opens there is a bar and a thin line, and nothing else.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-mix-dark.webp"><img src="pics/member-mix-light.webp" alt="08 koma: a manga page on a paused tape" width="838"></picture></p>

**08 koma** コマ · `aryshell theme mix`<br>
koma, one frame. A manga page was recorded on tape and is held on pause: two fields at once, the second one red.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-wired-dark.webp"><img src="pics/member-wired-light.webp" alt="09 wired: a lonely late-night computer" width="838"></picture></p>

**09 wired** ワイヤード · `aryshell theme wired`<br>
A lonely late-night computer. The bar is a power line: every workspace is a pole, and your windows hang on the wire.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-closedown-dark.webp"><img src="pics/member-closedown-light.webp" alt="10 closedown: the station has gone off the air" width="838"></picture></p>

**10 closedown** 放送終了 · `aryshell theme closedown`<br>
A test card after the last programme. Every block is a widget, one eye is pressed to the lens, every window wears a strip of grey.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-torn-dark.webp"><img src="pics/member-torn-light.webp" alt="11 torn: a cursed tape on pause" width="838"></picture></p>

**11 torn** 裂け目 · `aryshell theme torn`<br>
A face on a paused tape, ripped into bands. Where one was, the desktop says what it knows. She stays where she is.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-stage-dark.webp"><img src="pics/head-stage-light.webp" alt="Stage select: three theme switchers" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/stages-dark.webp"><img src="pics/stages-light.webp" alt="The three theme switchers: gaze, loop line and on air" width="838"></picture></p>

Three theme switchers show the eleven desktops in three ways: **gaze**, **loop line** and **on air**. <kbd>Tab</kbd> changes between them, <kbd>P</kbd> keeps the one that is shown.

<table>
<tr><td><kbd>Super</kbd> + <kbd>&#96;</kbd></td><td>theme switcher</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>&#96;</kbd></td><td>next theme</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>&#96;</kbd></td><td>any other theme</td></tr>
</table>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-pause-dark.webp"><img src="pics/head-pause-light.webp" alt="Pause: the lock screens" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/locks-dark.webp"><img src="pics/locks-light.webp" alt="The lock screens of the eleven themes" width="838"></picture></p>

Every member has its own lock screen. <kbd>Super</kbd> + <kbd>L</kbd> or `aryshell lock` locks.

<a name="equip"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-equip-dark.webp"><img src="pics/head-equip-light.webp" alt="Equip: mix the parts of the members" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/equip-dark.webp"><img src="pics/equip-light.webp" alt="The equipment of main menu: icons from sticker shell, clock from index_, cursor from torn, fetch from closedown" width="838"></picture></p>

A member has six parts: window, icons, clock, sounds, cursor and fetch. Take any part from another member. `own` gives it back.

```
aryshell mix cursor torn
aryshell mix icons sticker
aryshell mix clock index
aryshell mix fetch closedown
aryshell mix cursor own
```

<details>
<summary>What every member calls its parts</summary>

| | Member | Window | Icons | Clock | Cursor | Fetch |
|--:|---|---|---|---|---|---|
| 01 | `menu` | party | tiles | the big one | selector | status |
| 02 | `manga` | overview | stickers | impact | balloon tail | one panel |
| 03 | `index` | hop letters | one line | old style | outline | a page |
| 04 | `obi` | contents | seals | the title | paper | colophon |
| 05 | `sticker` | the fan | stickers | the tag | cut-outs | blink |
| 06 | `deck` | tactical map | insignia | readout | sight | readout |
| 07 | `ink` | the parting | brush | written time | pen | nine eyes |
| 08 | `mix` | koma okuri | koma | tape counter | two fields | held on pause |
| 09 | `wired` | the whole wire | nodes | pixel clock | pixel arrow | node |
| 10 | `closedown` | the lamp | negatives | either side | register | test card |
| 11 | `torn` | between her eyes | two rows slid | burnt in | sixteen cells | three bands |

</details>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-weapons-dark.webp"><img src="pics/head-weapons-light.webp" alt="Weapons: the cursors" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/weapons-dark.webp"><img src="pics/weapons-light.webp" alt="The cursors of the eleven themes: arrow and hand" width="838"></picture></p>

Eleven cursor sets, one for each member. Every shape of a set is drawn: arrow, hand, text, wait, resize and the rest.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-emblems-dark.webp"><img src="pics/head-emblems-light.webp" alt="Emblems: the icons" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/emblems-dark.webp"><img src="pics/emblems-light.webp" alt="The icons of the eleven themes" width="838"></picture></p>

Every member draws the icons of your programs its own way. `aryshell apps on` also gives terminal, editor and files the colours of the member.

<a name="keys"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-keys-dark.webp"><img src="pics/head-keys-light.webp" alt="Keys: the move list" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/moves-dark.webp"><img src="pics/moves-light.webp" alt="The move list: Super + Tab window switcher, Super + Space launcher, Super + X config, Super + Shift + X dashboard, Super + the key left of 1 theme switcher, Super + L lock" width="838"></picture></p>

Super is the Windows key.

<table>
<tr><th>Keys</th><th>What happens</th></tr>
<tr><td><kbd>Super</kbd> + <kbd>Tab</kbd></td><td>window switcher: hold, pick, release</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Space</kbd></td><td>launcher: apps, windows, files, games, sums, settings</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>V</kbd></td><td>clipboard</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>X</kbd></td><td>config: sound, switches, calendar, focus, updates, power</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>X</kbd></td><td>dashboard: overview, media, performance, workspaces</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>,</kbd></td><td>settings: clock, weather, programs, notifications, timer, theme, shortcuts</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>A</kbd></td><td>notifications</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>L</kbd></td><td>lock the screen</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>A</kbd></td><td>stay awake</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>R</kbd></td><td>record the screen</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>T</kbd></td><td>copy the words in a part of the screen</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>1</kbd> to <kbd>9</kbd></td><td>take the window along to that workspace</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>N</kbd></td><td>take the window along to a new workspace</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>B</kbd></td><td>sticker shell: hide or show the bar at the bottom</td></tr>
<tr><td>scroll on the bar</td><td>the next workspace, or the one before; on the sound sign: louder, quieter</td></tr>
<tr><td><kbd>Alt</kbd> + <kbd>1</kbd> to <kbd>9</kbd></td><td>in the launcher: take that result</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>Backspace</kbd></td><td>back to the shell from before</td></tr>
</table>

Super and a letter goes to one app: it starts it, jumps to it, or goes back to the window before.

<p><kbd>B</kbd> browser · <kbd>T</kbd> terminal · <kbd>E</kbd> files · <kbd>C</kbd> code · <kbd>N</kbd> notes · <kbd>G</kbd> Steam · <kbd>H</kbd> Heroic · <kbd>R</kbd> Blender · <kbd>O</kbd> OBS · <kbd>M</kbd> mpv · <kbd>K</kbd> Bitwarden</p>

<details>
<summary>While Super + Tab is held</summary>

<p><kbd>J</kbd> <kbd>K</kbd> <kbd>L</kbd> <kbd>M</kbd> <kbd>U</kbd> <kbd>I</kbd> <kbd>O</kbd> <kbd>P</kbd> pick a window · <kbd>Tab</kbd> the next one · <kbd>Up</kbd> <kbd>Down</kbd> another workspace · <kbd>1</kbd> to <kbd>9</kbd> go to a workspace · <kbd>Escape</kbd> stay</p>

</details>

<details>
<summary>Every command</summary>

| Command | What it does |
|---|---|
| `aryshell settings` | open the settings window |
| `aryshell theme` | open the theme switcher |
| `aryshell theme <name>` | go to a theme; `theme next` and `theme list` work too |
| `aryshell light`, `aryshell dark` | the look of the desktop |
| `aryshell wallpaper` | the pictures of the theme that is on |
| `aryshell mix <part> <theme>` | take the window, icons, clock, sounds, cursor or fetch from another theme; `own` gives it back |
| `aryshell apps on`, `apps off` | terminal, editor, files and the other programs follow the theme, or are as before |
| `aryshell lock` | lock the screen |
| `aryshell awake on\|off\|toggle` | no sleep, no lock and no dark screen until switched off |
| `aryshell screenshot` | a picture of a part of the screen, or all of it with a click: in the clipboard and in `Pictures/screenshots` |
| `aryshell record` | film a part of the screen; the same again stops it |
| `aryshell text` | copy the words in a part of the screen, Japanese too |
| `aryshell weather <town>` | the weather on the desktop |
| `aryshell lyrics on\|off` | the words of the song that plays |
| `aryshell shell on\|beside\|off` | the whole shell, only the window keys, or the desktop from before |
| `aryshell doctor` | what is missing |

</details>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-system-dark.webp"><img src="pics/head-system-light.webp" alt="System: what it needs" width="838"></picture></p>

- Hyprland 0.55 or newer with a Lua config (made with 0.57.2), and Quickshell 0.3.
- On Arch, `install.sh` gets the rest. [The list](packages/arch.txt) says what each package is for.
- `aryshell doctor` lists what is missing.
- The weather comes from [Open-Meteo](https://open-meteo.com) once you name a town. Song lyrics come from [lrclib.net](https://lrclib.net), which is sent the title and the artist. Both are off until you turn them on.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-credits-dark.webp"><img src="pics/head-credits-light.webp" alt="Credits" width="838"></picture></p>

- Fonts, all under the SIL Open Font License: Anton, Dela Gothic One, Gelasio, DotGothic16, Zen Antique, JetBrains Mono, IBM Plex Mono.
- The characters in the pictures belong to their artists, not to me, and MIT does not cover them. [The list, with sources where I know them](wallpapers/others/README.md).
- Code: MIT.
- The AwesomeWM setup that used to be here is on the branch [old-setup](https://github.com/aryvector/dotfiles/tree/old-setup).
