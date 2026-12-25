import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.core
import qs.services
import qs.switchers

ShellRoot {
    settings.watchFiles: false

    // For every theme. Text names the family; the loaders only have to exist.
    FontLoader { source: "themes/menu/fonts/JetBrainsMono.ttf" }
    FontLoader { source: "themes/menu/fonts/JetBrainsMono-Bold.ttf" }

    // The programs outside the shell follow the switcher too.
    readonly property string choice: JSON.stringify([Themes.now.theme, Themes.now.look, Themes.now.mix])
    onChoiceChanged: follow()
    // Beside another shell, light and dark are the business of that one.
    function follow() { if (Mode.full) Quickshell.execDetached(["python3", Quickshell.shellPath("../tools/apps.py"), "apps", "follow"]) }
    // bin/aryshell told them of a theme before it was there. Later than Choice, which writes the old one back first.
    Connections { target: Themes; function onFailed() { follow() } }

    IpcHandler {
        target: "shell"
        function ready(): bool { return !Themes.lost }
        // The theme on the screen; while it changes, nothing.
        function theme(): string { return Themes.busy ? "" : Themes.now.theme }
        function prompt(): bool { return Mode.full && Auth.registered }
        // For tools/check-extras.py, not on a real desktop.
        function extras(): string {
            if (Quickshell.env("ARYSHELL_BENCH") !== "1") return "";
            return JSON.stringify({ film: [Film.on, Film.time], words: [Lyrics.before, Lyrics.line, Lyrics.next], net: [Net.kind, Net.online, Net.bows], shown: Notifs.shown.map(note => note.title), kept: Notifs.all.length });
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
        }
    }
    Variants {
        model: Mode.full ? Quickshell.screens : []

        PanelWindow {
            id: top
            required property var modelData
            readonly property real unit: modelData.height / 1440
            readonly property var shape: Object.assign({ edge: "top", size: 56 }, Themes.of(bar.theme || "menu").bar)
            screen: modelData
            anchors { left: shape.edge !== "right"; right: shape.edge !== "left"; top: shape.edge !== "bottom"; bottom: shape.edge !== "top" }
            implicitWidth: shape.size * unit
            implicitHeight: shape.size * unit
            exclusiveZone: Math.round((shape.zone ?? shape.size) * unit)
            color: "transparent"
            WlrLayershell.namespace: "aryshell-bar"

            Item {
                width: top.width / top.unit; height: top.height / top.unit
                scale: top.unit; transformOrigin: Item.TopLeft
                Part { id: bar; anchors.fill: parent; name: "Bar"; props: ({ bar: top }); hold: true }
            }
            Part { name: "Sheets"; props: ({ bar: top }) }
        }
    }
}
