import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import qs.switchers

ShellRoot {
    id: root
    settings.watchFiles: false

    // For every theme. Text names the family; the loaders only have to exist.
    FontLoader { source: "themes/menu/fonts/JetBrainsMono.ttf" }
    FontLoader { source: "themes/menu/fonts/JetBrainsMono-Bold.ttf" }

    // The programs outside the shell follow the switcher too.
    readonly property string choice: JSON.stringify([Themes.now.theme, Themes.now.look, Themes.now.mix])
    onChoiceChanged: follow()
    readonly property string pointers: JSON.stringify(Choice.data.pointers)
    onPointersChanged: if (Mode.full) Quickshell.execDetached(["python3", Quickshell.shellPath("../tools/apps.py"), "apps", "pointer"])
    // The new tab page of Brave shows the picture that hangs, also the next one of a round.
    readonly property string hung: JSON.stringify(Themes.now.wallpaper)
    onHungChanged: if (Mode.full) Quickshell.execDetached(["python3", Quickshell.shellPath("../tools/apps.py"), "apps", "newtab"])
    // Beside another shell, light and dark are the business of that one.
    function follow() { if (Mode.full) Quickshell.execDetached(["python3", Quickshell.shellPath("../tools/apps.py"), "apps", "follow"]) }
    // bin/aryshell told them of a theme before it was there. Later than Choice, which writes the old one back first.
    Connections { target: Themes; function onFailed() { follow() } }

    readonly property var services: ({ Notifs, Todo, Clipboard, Pomodoro, Media, Sounds })
    readonly property var lists: ({ Notifs: Notifs.all, Todo: Todo.all, Clipboard: Clipboard.items })
    property string drawing: ""     // the screenshot that is drawn on
    IpcHandler {
        target: "draw"
        function open(file: string): bool { if (!Mode.full || root.drawing) return false; root.drawing = file; return true }
    }
    // bin/aryshell asks what to take a picture of. boxes: "x y w h/x y w h", the front window first. The way of choosing stays until the shell ends.
    property var snipping: null
    property string snipKind: "area"
    IpcHandler {
        target: "snip"
        function open(boxes: string, file: string): bool { if (!Mode.full || root.snipping) return false; root.snipping = { boxes: boxes.split("/").filter(b => b).map(b => { const [x, y, w, h] = b.split(" ").map(Number); return { x, y, w, h } }), file }; return true }
    }
    IpcHandler {
        target: "shell"
        function ready(): bool { return !Themes.lost }
        // The theme on the screen; while it changes, nothing.
        function theme(): string { return Themes.busy ? "" : Themes.now.theme }
        function prompt(): bool { return Mode.full && Auth.registered }
        // For tools/check-extras.py, not on a real desktop.
        function extras(): string {
            if (Quickshell.env("ARYSHELL_BENCH") !== "1") return "";
            return JSON.stringify({ film: [Film.on, Film.time], words: [Lyrics.before, Lyrics.line, Lyrics.next], net: [Net.kind, Net.online, Net.bows], shown: Notifs.shown.map(note => note.title), kept: Notifs.all.length,
                now: Notifs.now.map(note => note.title), focus: [Pomodoro.name, Pomodoro.time, Pomodoro.running], battery: [Battery.here, Battery.level, Battery.words], song: [Media.title, Media.playing, Media.here], volume: [Audio.shows, Audio.volume, Audio.muted] });
        }
        // The same way: `entries` reads a list of a service, `ask` calls a function of it with the words between "|". "#2" is the
        // entry number 2 of what a theme would draw.
        function entries(service: string): string {
            if (Quickshell.env("ARYSHELL_BENCH") !== "1") return "";
            return JSON.stringify(service === "groups" ? Notifs.groups.map(g => [g.first, g.day, g.app, g.notes.map(note => note.title)])
                : service === "Notifs" ? Notifs.all.map(({ title, app, who, picture, when, read, critical, answers, actions }) => ({ title, app, who, picture, when, read, critical, answers, actions, chosen: Notifs.chosen?.title === title }))
                : root.lists[service].map(({ what, day, time, when, done, text, picture, pinned }) => ({ what, day, time, when, done, text, picture, pinned })));
        }
        function ask(service: string, name: string, words: string): string {
            if (Quickshell.env("ARYSHELL_BENCH") !== "1") return "";
            const said = words.split("|").filter(word => word).map(word => /^#\d+$/.test(word) ? root.lists[service][word.slice(1)] : /^-?\d+$/.test(word) ? Number(word) : word);
            return JSON.stringify(name === "click" || name === "drop" ? said[0][name]() : root.services[service][name](...said)) ?? "";
        }
        // Numbers only: what a notification says is nobody else's business.
        function notices(): string {
            return JSON.stringify(Mode.full ? { kept: Notifs.all.length, shown: Notifs.shown.length, unread: Notifs.unread, quiet: Notifs.quiet, busy: Busy.on } : {});
        }
    }

    // The table of parts: core/Part.qml finds each in the folder of the theme that is on. themes/README.md says what they get.
    Part { name: "WindowSwitcher" }
    Binding { target: Idle; property: "full"; value: Mode.full }
    Variants {
        model: Mode.full ? Quickshell.screens : []
        Part { required property var modelData; name: "Desktop"; props: ({ modelData }); hold: true }
    }
    Variants { model: Mode.full ? Quickshell.screens : []; ReachWindow {} }

    // One thing at a time: Super+Tab closes whatever is open, or that would keep the keyboard.
    Connections {
        target: Mode.full ? Hyprland : null
        function onRawEvent(event) {
            if (event.name !== "custom" || event.data !== "aryshell open") return;
            Busy.sheet = "";
            if (Busy.popout) Busy.popout.visible = false;
            Command.done();
            Switch.close();
        }
    }

    // What only one shell can have.
    LazyLoader {
        active: Mode.full
        Scope {
            Part { name: "Notices" }
            Part { name: "Osd" }
            Part { name: "Prompt" }
            Part { name: "Launcher" }
            Part { name: "Said" }
            Change {}
            LazyLoader { active: Look.motion !== "none" && Themes.now.mix[Themes.now.theme]?.cursor === "samurai:katana"; source: "themes/samurai/Slash.qml" }
            LazyLoader { active: Settings.open; source: "switchers/SettingsWindow.qml" }
            Connections { target: Shots; function onDraw(path) { if (!root.drawing) root.drawing = path } }
            LazyLoader { active: root.drawing !== ""; Draw { file: root.drawing; onFinished: root.drawing = "" } }
            LazyLoader { active: root.snipping !== null; Snip { boxes: root.snipping?.boxes ?? []; file: root.snipping?.file ?? ""; Component.onCompleted: kind = root.snipKind; onKindChanged: root.snipKind = kind; onFinished: root.snipping = null } }
            // They tell something by themselves, also when no theme asks them.
            QtObject { readonly property var awake: [Todo, Battery, Sounds, Clipboard, News] }
        }
    }
    Variants {
        model: Mode.full ? Quickshell.screens : []

        PanelWindow {
            id: top
            required property var modelData
            readonly property var shape: Object.assign({ edge: "top", size: 56 }, Themes.of(bar.theme || "menu").bar)
            readonly property real rest: shape.zone ?? shape.size
            // A screen that stands upright is narrow. `high` is what a theme gives of the screen for its bar: it is drawn at `size` and scaled.
            readonly property real unit: Math.min(modelData.height / 1440, modelData.width / 2000) * (shape.high ?? rest) / rest
            screen: modelData
            anchors { left: shape.edge !== "right"; right: shape.edge !== "left"; top: shape.edge !== "bottom"; bottom: shape.edge !== "top" }
            implicitWidth: shape.size * unit
            implicitHeight: shape.size * unit
            exclusiveZone: Math.round(rest * unit)
            color: "transparent"
            WlrLayershell.namespace: "aryshell-bar"

            Item {
                width: top.width / top.unit; height: top.height / top.unit
                scale: top.unit; transformOrigin: Item.TopLeft
                // The wheel anywhere on the bar goes through the workspaces of this screen, up to the next one; a sound sign keeps it for itself.
                MouseArea {
                    property int turned: 0      // a touchpad sends many small steps
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: event => {
                        turned += event.angleDelta.y;
                        if (Math.abs(turned) < 120) return;
                        Hyprland.dispatch(`function() require("aryshell.go").turn(${turned > 0 ? 1 : -1}) end`);
                        turned = 0;
                    }
                }
                Part { id: bar; anchors.fill: parent; name: "Bar"; props: ({ bar: top }); hold: true }
            }
            Part { name: "Sheets"; props: ({ bar: top }) }
        }
    }
}
