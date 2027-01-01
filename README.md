<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/cover-dark.webp"><img src="pics/cover-light.webp" alt="aryshell: fifteen desktops for Hyprland, one shell" width="838"></picture></p>

<p>
<a href="#install"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-install-dark.webp"><img src="pics/word-install-light.webp" alt="Install: ./install.sh" width="838"></picture></a>
<a href="#party"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-party-dark.webp"><img src="pics/word-party-light.webp" alt="Party: fifteen members" width="838"></picture></a>
<a href="#equip"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-equip-dark.webp"><img src="pics/word-equip-light.webp" alt="Equip: mix the parts" width="838"></picture></a>
<a href="#keys"><picture><source media="(prefers-color-scheme: dark)" srcset="pics/word-keys-dark.webp"><img src="pics/word-keys-light.webp" alt="Keys: the move list" width="838"></picture></a>
</p>

**aryshell** is fifteen complete desktops for Hyprland, in one Quickshell shell. Each one brings its own bar, window switcher, launcher, dashboard,
lock screen, icons, cursors, clock, terminal greeting and colours for your programs, in dark and in light.
Pick one like a party member. Then give it the cursor of another.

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

<details>
<summary>My whole computer, not only the themes</summary>

[mine/](mine) holds the rest of my setup: the packages I installed, the extensions of my editor, my settings for Hyprland, fish, kitty and others, and which theme, wallpaper and cursor I use. After a fresh install of CachyOS:

```sh
mine/restore.sh --dry-run   # shows the packages and files
mine/restore.sh             # one yes, then it does it, and runs install.sh too
```

It is made for my hardware (an AMD graphics card, one 2560×1440 monitor), so read the list before you use it on yours. Logins, keys and documents are not in it. `mine/save.sh` writes the state of the computer into the folder again.

</details>

<a name="party"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-party-dark.webp"><img src="pics/head-party-light.webp" alt="Party: fifteen members, each a whole desktop" width="838"></picture></p>

Press <kbd>Super</kbd> + <kbd>&#96;</kbd> (the key left of 1) to pick a member, or name one: `aryshell theme torn`. `aryshell light` and `aryshell dark` change its look.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-menu-dark.webp"><img src="pics/member-menu-light.webp" alt="01 main menu: the menu of a stylish rpg" width="838"></picture></p>

**01 main menu** メニュー · `aryshell theme menu`<br>
Your computer is the main menu of a game: five huge words, and your windows are a party.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-manga-dark.webp"><img src="pics/member-manga-light.webp" alt="02 manga page: a room drawn in ink and one spot colour" width="838"></picture></p>

**02 manga page** 漫画 · `aryshell theme manga`<br>
One panel fills the screen: her room, with the time bent along the wall behind her and the day on panels around her.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-index-dark.webp"><img src="pics/member-index-light.webp" alt="03 index_: your site as a desktop" width="838"></picture></p>

**03 index_** 索引 · `aryshell theme index`<br>
The desktop is one more page of the site: a breadcrumb, dashed rows, and the day as a sentence.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-obi-dark.webp"><img src="pics/member-obi-light.webp" alt="04 obi: a printed book, one paper band" width="838"></picture></p>

**04 obi** 帯 · `aryshell theme obi`<br>
Ink, paper and one chartreuse band. It carries the blurbs while the page is empty and folds to a strip when you work.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-sticker-dark.webp"><img src="pics/member-sticker-light.webp" alt="05 sticker shell: peel it off, she is underneath" width="838"></picture></p>

**05 sticker shell** シール · `aryshell theme sticker`<br>
The desktop is a sheet of vinyl with the day printed on it, half peeled off, and she looks out from under it. Every window has a row of stickers on top, and every app is a sticker too.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-deck-dark.webp"><img src="pics/member-deck-light.webp" alt="06 command deck: a 1990s mecha control room" width="838"></picture></p>

**06 command deck** 司令室 · `aryshell theme deck`<br>
Everything is a readout. One bracket marks the thing that has the lock, and only what is inside it is in colour.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-inari-dark.webp"><img src="pics/member-inari-light.webp" alt="07 Inari: one stroke of her blade, the city of the game under it" width="838"></picture></p>

**07 Inari** 稲 · `aryshell theme inari`<br>
One stroke of her blade goes across the screen: above it the picture and the hour, below it the city of the game. The window you work in has her ears and a row of shrine gates on top, and the bar is low so that the windows get the room.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-mix-dark.webp"><img src="pics/member-mix-light.webp" alt="08 koma: a dating sim on an old computer" width="838"></picture></p>

**08 koma** コマ · `aryshell theme mix`<br>
koma, one scene. Your desktop is a dating sim on an old computer: she waits in the picture, reads you the weather and your messages, and what you open is a gift.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-wired-dark.webp"><img src="pics/member-wired-light.webp" alt="09 wired: a lonely late-night computer" width="838"></picture></p>

**09 wired** ワイヤード · `aryshell theme wired`<br>
A lonely late-night computer. The bar is a power line: every workspace is a pole, and your windows hang on the wire.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-closedown-dark.webp"><img src="pics/member-closedown-light.webp" alt="10 closedown: the station has gone off the air" width="838"></picture></p>

**10 closedown** 放送終了 · `aryshell theme closedown`<br>
A test card after the last programme. Every block is a widget, and in the straight frame in the middle someone is still there. Every window wears a strip of the test card.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-torn-dark.webp"><img src="pics/member-torn-light.webp" alt="11 torn: a cursed tape on pause" width="838"></picture></p>

**11 torn** 裂け目 · `aryshell theme torn`<br>
A face on a paused tape, ripped into bands. Where one was, the desktop says what it knows. She stays where she is.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-samurai-dark.webp"><img src="pics/member-samurai-light.webp" alt="12 samurai: the hour in slabs, and a sword that cuts it" width="838"></picture></p>

**12 samurai** 侍 · `aryshell theme samurai`<br>
She stands in front of the time. The flame beside her knows how hard the machine works, and the sword leaves its scabbard as far as it is loud.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-flood-dark.webp"><img src="pics/member-flood-light.webp" alt="13 flood: one colour, and something stands in front of it" width="838"></picture></p>

**13 flood** 怪 · `aryshell theme flood`<br>
One colour floods the screen, and something black stands in front of it. The wallpaper says which colour. The window you work in burns and looks at you.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-jam-dark.webp"><img src="pics/member-jam-light.webp" alt="14 jam: breakfast, and rabbits live on the table" width="838"></picture></p>

**14 jam** いちごジャム · `aryshell theme jam`<br>
A breakfast table seen from above. The time is written in jam on the toast, chocolate runs down from the bar, and a slider fills with jam.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/member-coldboot-dark.webp"><img src="pics/member-coldboot-light.webp" alt="15 cold boot: an old desktop, frozen over" width="838"></picture></p>

**15 cold boot** 雪 · `aryshell theme coldboot`<br>
An old desktop after a night of frost. Snow lies on the windows, icicles hang from the bar, and the moon in the picture is the clock.

Every member comes with 11 to 27 wallpapers made to fit it, 253 in all. `aryshell wallpaper` shows them; your own pictures work too.

> **None of the art is mine.** The wallpapers and the characters in them belong to the people who made them, in the screenshots here too. The MIT licence of this repo does not cover them.
> [The list, with sources where I know them](wallpapers/others/README.md). Is one of them yours? Open an issue and I will name you or take it out, as you wish.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-stage-dark.webp"><img src="pics/head-stage-light.webp" alt="Stage select: six theme switchers" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/stages-dark.webp"><img src="pics/stages-light.webp" alt="The six theme switchers: gaze, loop line, on air, line-up, try it on and hand of cards" width="838"></picture></p>

Six theme switchers show the fifteen desktops: **gaze**, **loop line**, **on air**, **line-up**, **try it on** and **hand of cards**. The arrows go the way the themes lie on the screen: <kbd>←</kbd> <kbd>→</kbd> theme and <kbd>↑</kbd> <kbd>↓</kbd> wallpaper, in gaze the other way round. The other keys are the same in all of them: <kbd>C</kbd> cursor, <kbd>L</kbd> light or dark, <kbd>M</kbd> mix, <kbd>T</kbd> which themes to go through. <kbd>Enter</kbd> puts it on. <kbd>Tab</kbd> shows the next switcher, <kbd>P</kbd> keeps the one that is shown.

<table>
<tr><td><kbd>Super</kbd> + <kbd>&#96;</kbd></td><td>theme switcher</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>&#96;</kbd></td><td>next theme</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>&#96;</kbd></td><td>any other theme</td></tr>
</table>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-pause-dark.webp"><img src="pics/head-pause-light.webp" alt="Pause: the lock screens" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/locks-dark.webp"><img src="pics/locks-light.webp" alt="The lock screens of the fifteen themes" width="838"></picture></p>

Every member has its own lock screen. <kbd>Super</kbd> + <kbd>L</kbd> or `aryshell lock` locks.

<a name="equip"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-equip-dark.webp"><img src="pics/head-equip-light.webp" alt="Equip: mix the parts of the members" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/equip-dark.webp"><img src="pics/equip-light.webp" alt="The equipment of main menu: icons from sticker shell, clock from index_, cursor from torn, fetch from closedown" width="838"></picture></p>

A member has six parts: window, icons, clock, sounds, cursor and fetch. Take any part from another member. `own` gives it back.

```
aryshell mix cursor torn
aryshell mix cursor samurai:katana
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
| 02 | `manga` | overview | stickers | round the room | balloon tail | one panel |
| 03 | `index` | hop letters | one line | old style | underscore | a page |
| 04 | `obi` | contents | seals | the title | paper | colophon |
| 05 | `sticker` | the label sheet | stickers | the print | slaps | the photo |
| 06 | `deck` | tactical map | insignia | readout | sight | readout |
| 07 | `inari` | the cut sheet | cut signs | the hour in two | cut | the mask |
| 08 | `mix` | the house with nine windows | pixel plates | bubble digits | heart arrow | a heart |
| 09 | `wired` | the whole wire | nodes | pixel clock | pixel arrow | node |
| 10 | `closedown` | the lamp | negatives | either side | register | test card |
| 11 | `torn` | between her eyes | two rows slid | burnt in | sixteen cells | three bands |
| 12 | `samurai` | the row | lacquer | four slabs | ear and paw | the flame |
| 13 | `flood` | the burning tile | cut paper | the light behind | ringed eye | something in the light |
| 14 | `jam` | the whole table | breakfast | written in jam | strawberry | rabbit in the jar |
| 15 | `coldboot` | the desktops as small screens | thick icons | the moon | ice arrow | a snow crystal |

</details>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-weapons-dark.webp"><img src="pics/head-weapons-light.webp" alt="Weapons: the cursors" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/weapons-dark.webp"><img src="pics/weapons-light.webp" alt="The 85 cursors of the fifteen themes: the arrow and hand each one starts with, and the others under it" width="838"></picture></p>

85 cursors: one for every member, and two to eight more for each. Each is a whole set: arrow, hand, text, wait, resize and the rest. They start at 28 pixels; the settings change the size of each one. <kbd>C</kbd> in the theme switcher goes through those of a member, and `aryshell mix cursor samurai:katana` takes one by name.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-emblems-dark.webp"><img src="pics/head-emblems-light.webp" alt="Emblems: the icons" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/emblems-dark.webp"><img src="pics/emblems-light.webp" alt="The icons of the fifteen themes" width="838"></picture></p>

Every member draws the icons of your programs its own way.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/editors-dark.webp"><img src="pics/editors-light.webp" alt="Code in the look of samurai, flood, jam and torn" width="838"></picture></p>

`aryshell apps on` dresses your programs too: terminal, files, and the editor. Code from the Arch package `code` gets the whole look, with tabs, side bar and letters. VSCodium and Visual Studio Code get the colours.

<p><img src="pics/newtab.webp" alt="The new tab page of Brave in the fifteen themes: wallpaper, clock, date and a search line" width="838"></p>

<a name="newtab"></a>
**A new tab in Brave** can follow too, with the wallpaper, the clock and a search line in the look of the theme. Open tabs change with it. Load the page once by hand:

1. Run `aryshell apps on`.
2. Open `brave://extensions` and turn on "Developer mode" at the top right.
3. Press "Load unpacked" and choose the folder `~/.local/share/aryshell/newtab`. Ctrl+H shows hidden folders.

The page asks for one permission, to search with your own search engine, and sends nothing by itself.

<a name="strips"></a>
**The strip above a window** is drawn by its theme too: a katana in samurai, dripping jam in jam, test bars in closedown. The title stands on the left. Move the mouse to the right end of the strip and three buttons appear: float, maximise, close.

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/strips-dark.webp"><img src="pics/strips-light.webp" alt="The strips of all fifteen themes: on the left above a window in the layout, on the right above a floating one" width="838"></picture></p>

Windows in the layout have their strip at once. Floating windows need the Hyprland plugin [hyprbars](https://github.com/hyprwm/hyprland-plugins). `install.sh` does not install it. These two commands build it on your computer:

```
hyprpm update
hyprpm add https://github.com/hyprwm/hyprland-plugins
```

Then log out and in again. aryshell loads the plugin by itself at the login, never into a session that is already running.

- **After an update of Hyprland** run `hyprpm update` and log in again. A plugin built for another version is not loaded, and floating windows have no strip until then.
- `aryshell strips off` takes the strips of floating windows away, `aryshell strips on` brings them back.

`aryshell edit` opens a second editor beside them, to try out: Neovim in a terminal window, made to work like Code. You type at once, Shift and the arrows select, Ctrl+S saves, Ctrl+P finds a file, the right button has a menu. In Dolphin it stands under the right button of a file or folder, as "Open in Neovim". It follows the theme while it is open. A Neovim setup of your own is not touched.

<details>
<summary>What it needs, what it fetches, what it cannot do</summary>

- Neovim 0.13, kitty and git. `ripgrep` for the search in all files, and a C compiler (`gcc`) for the colours of most languages.
- It has these without an extension:

  | | |
  |---|---|
  | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>H</kbd> | replace in all files, with a look at each line before |
  | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>G</kbd> | Git: stage, compare, commit. It never pushes |
  | <kbd>F9</kbd>, <kbd>F5</kbd>, <kbd>F10</kbd>, <kbd>F11</kbd> | debug C, C++ and Python: breakpoint, start, step over, step into |
  | <kbd>F7</kbd>, <kbd>Ctrl</kbd>+<kbd>F5</kbd> | build a CMake project, run it. A single C, C++ or Python file runs too |
  | <kbd>Ctrl</kbd>+<kbd>Shift</kbd>+<kbd>B</kbd> | the build task in `.vscode/tasks.json`, as in Code |
  | <kbd>Ctrl</kbd>+<kbd>Esc</kbd>, <kbd>Alt</kbd>+<kbd>K</kbd> | Claude Code beside the file, send it the selected lines |
  | <kbd>Ctrl</kbd>+<kbd>Alt</kbd>+<kbd>T</kbd> | all TODO and FIXME |
  | <kbd>Ctrl</kbd>+<kbd>Alt</kbd>+<kbd>K</kbd>, <kbd>L</kbd>, <kbd>J</kbd> | bookmark, the next one, the one before |
  | <kbd>Alt</kbd>+<kbd>A</kbd> | align the selected lines at their signs |
  | <kbd>Ctrl</kbd>+<kbd>Alt</kbd>+<kbd>D</kbd> | a comment for Doxygen above the function |
  | <kbd>Ctrl</kbd>+<kbd>.</kbd> | repair an error or a misspelled word. The spelling is checked in English |

- The first start fetches five plugins from GitHub, each at a fixed commit: [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua) for the list of files (GPL-3.0), [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim) for the marks of Git (MIT), [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter), of which it uses the rules for colours (Apache-2.0), [nvim-dap](https://github.com/mfussenegger/nvim-dap) for debugging (GPL-3.0), and [claudecode.nvim](https://github.com/coder/claudecode.nvim) for Claude Code (MIT). The first file of a language fetches its grammar. [The list with all commits](apps/nvim/lua/ary/plugins.lua).
- Errors, suggestions from the code, "go to definition" and "rename" come from a language server. It uses the ones you have. In the Arch repositories: `pyright`, `ruff`, `typescript-language-server`, `bash-language-server`, `lua-language-server`, `gopls`, `taplo-cli`, `yaml-language-server`, `marksman`, `clang`, `rust-analyzer`. `glslang` finds errors in shaders, `prettier` formats web files.
- Debugging needs the extensions CodeLLDB (C, C++) and Python Debugger, installed in VSCodium or Code. It finds them there. It also uses Ruff, Prettier and the language server for Python from there when the system has none.
- Not there: extensions of Code, the small map of the code, tabs you can drag, debuggers for other languages.
- To have it for every `nvim`, also the one Git opens, and with the same memory (first move away what you have in these three places):
  ```sh
  ln -s "$PWD/apps/nvim" ~/.config/nvim     # in the folder of aryshell
  mkdir -p ~/.local/{share,state}/aryshell/code
  ln -s aryshell/code ~/.local/share/nvim; ln -s aryshell/code ~/.local/state/nvim
  ```
- Its keys stand in [keys.lua](apps/nvim/lua/ary/keys.lua). Ctrl+Shift+P lists the commands.

</details>

<a name="keys"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/head-keys-dark.webp"><img src="pics/head-keys-light.webp" alt="Keys: the move list" width="838"></picture></p>

<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/moves-dark.webp"><img src="pics/moves-light.webp" alt="The move list: Super + Tab window switcher, Super + Space launcher, Super + X config, Super + Shift + X dashboard, Super + the key left of 1 theme switcher, Super + L lock" width="838"></picture></p>

Super is the Windows key.

<table>
<tr><th>Keys</th><th>What happens</th></tr>
<tr><td><kbd>Super</kbd> + <kbd>Tab</kbd></td><td>window switcher: hold, pick, release</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Space</kbd></td><td>launcher: apps, windows, files, games, sums, settings, and <a href="#launcher">more</a></td></tr>
<tr><td><kbd>Super</kbd> + <kbd>V</kbd></td><td>clipboard</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>.</kbd></td><td>emoji: type a word, <kbd>Enter</kbd> copies the sign</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>X</kbd></td><td>config: sound, switches, calendar, focus, updates, power</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>X</kbd></td><td>dashboard: overview, media, performance, workspaces</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>,</kbd></td><td>settings: clock, weather, programs, notifications, timer, theme, shortcuts</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>A</kbd></td><td>notifications</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>L</kbd></td><td>lock the screen</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>A</kbd></td><td>stay awake</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>R</kbd></td><td>record the screen</td></tr>
<tr><td><kbd>Print</kbd> or <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>S</kbd></td><td>screenshot: a small bar asks for an area, a window or the screen; "draw on it" in the notification adds arrows, boxes, pen lines or a black block</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Print</kbd></td><td>screenshot of the whole screen</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>T</kbd></td><td>copy the words in a part of the screen, or what a QR code says</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>P</kbd></td><td>copy the colour of a point of the screen</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>P</kbd></td><td>keep the window on top, on every workspace; the same again lets it go</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>1</kbd> to <kbd>9</kbd></td><td>take the window along to that workspace</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>N</kbd></td><td>take the window along to a new workspace</td></tr>
<tr><td>scroll on the bar</td><td>up: the next workspace, down: the one before, round and round; on the sound sign: louder, quieter</td></tr>
<tr><td><kbd>Alt</kbd> + <kbd>1</kbd> to <kbd>9</kbd></td><td>in the launcher: take that result</td></tr>
<tr><td><kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>Backspace</kbd></td><td>back to the shell from before</td></tr>
</table>

A sign in the bar shows when a program hears your microphone.

<a name="launcher"></a>
<p><picture><source media="(prefers-color-scheme: dark)" srcset="pics/tricks-dark.webp"><img src="pics/tricks-light.webp" alt="Four launchers: an emoji by its name, 5 miles in km, a timer of 10 minutes, and a task for tomorrow" width="838"></picture></p>

Type one of these into the launcher, then <kbd>Enter</kbd>:

| You type | You get |
|---|---|
| `:heart` | every emoji with that name, ready to copy |
| `5 miles in km` | 8.04672 km; sums work the same way |
| `10 min`, `1h30` | a timer that starts at once |
| `+ tomorrow 9:30 dentist` | a task on your to-do list |

The list can also be shared with [pawday](https://github.com/aryvector/pawday), a planner you host yourself: `aryshell pawday` connects it, and a tick on the phone is a tick on the desktop.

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
| `aryshell strips on\|off` | the drawn strips above floating windows; they need the [plugin hyprbars](#strips) |
| `aryshell edit [path]` | an editor that works like Code, in a terminal; `file:42` or `+42 file` opens it at that line |
| `aryshell lock` | lock the screen |
| `aryshell awake on\|off\|toggle` | no sleep, no lock and no dark screen until switched off |
| `aryshell screenshot`, or `screenshot all` | a picture of an area, a window or the screen, or at once all of it: in the clipboard and in `Pictures/screenshots`. "Draw on it" in the notification opens a window with arrow, box, pen, a black block to hide things, and cut |
| `aryshell record` | film a part of the screen; the same again stops it |
| `aryshell text` | copy the words in a part of the screen, Japanese too, or what a QR code in it holds |
| `aryshell colour` | click a point of the screen: its colour, as `#1f1f28`, is in the clipboard |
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

- Fonts, all under the SIL Open Font License: Anton, Caprasimo, Chakra Petch, Dela Gothic One, DotGothic16, Gelasio, IBM Plex Mono, JetBrains Mono, Kiwi Maru, Londrina Solid, M PLUS 1 Code, Maple Mono, Oswald, Potta One, Protest Revolution, Reggae One, Rubik, Unbounded, Yuji Boku, Yusei Magic, Zen Kaku Gothic New.
- Fonts under other terms: Departure Mono (MIT). Koma Hand is Short Stack (SIL Open Font License) cut into pixels.
- The idea for koma: the [Miku Dating Sim GRUB theme](https://github.com/Thang1191/Miku-Dating-Sim-GRUB-Theme). None of its drawings are in here.
- The names of the emoji: [gemoji](https://github.com/github/gemoji) by GitHub, MIT.
- Wallpapers and characters: not mine, they belong to the people who made them. [The list, with sources where I know them](wallpapers/others/README.md).
- Code: MIT.
- The AwesomeWM setup that used to be here is on the branch [old-setup](https://github.com/aryvector/dotfiles/tree/old-setup).
