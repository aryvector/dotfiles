pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.core

// True over a fullscreen window, a game or a shared screen, when nothing of ours may appear. hypr/init.lua decides.
Singleton {
    id: root
    readonly property bool on: told && !own.running
    property bool told: false
    // A picture we take of the screen ourselves counts as a share until half a second later.
    function ownShare(takes = 0) { own.interval = 700 + takes; own.restart() }
    Timer { id: own }
    property var popout: null      // the one the owner has opened from the bar
    onPopoutChanged: if (popout) sheet = ""
    property string sheet: ""      // "config" or "dashboard" while the owner has it open
    property string sheetScreen: ""
    readonly property bool looking: sheet !== "" || beside !== ""   // the services with numbers run for it

    // The launcher shows the settings next to it, on its screen and only once it stands there itself: its first frame must not
    // wait for them. A theme that has them inside its launcher leaves this alone.
    property string beside: ""     // the name of that screen
    property var guest: null       // the window of those settings: a click in it must not end the focus grab of the launcher
    Connections { target: Command; function onOpenChanged() { root.beside = ""; if (Command.open && !root.on) later.restart(); else later.stop() } }
    Timer { id: later; interval: 60; onTriggered: root.beside = Hyprland.focusedMonitor?.name ?? "" }

    function toggle(name) {
        if (on || sheet === name || Themes.next) return sheet = "";
        if (popout) popout.visible = false;
        sheetScreen = Hyprland.focusedMonitor?.name ?? "";
        sheet = name;
    }
    // A screenshot is a shared screen too, for a moment. That does not close what is in the picture.
    onOnChanged: if (on) long.restart(); else long.stop()
    Timer { id: long; interval: 300; onTriggered: root.sheet = "" }

    // Another theme brings its own sheets: an open one would be there twice.
    Connections { target: Themes; function onBegun() { if (Themes.next.theme !== Themes.now.theme) root.sheet = "" } }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            if (event.data.startsWith("aryshell busy ")) root.told = event.data.endsWith("1");
            else if (event.data === "aryshell config" || event.data === "aryshell dashboard") root.toggle(event.data.slice(9));
        }
    }
}
