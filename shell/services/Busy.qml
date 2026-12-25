pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core

// True over a fullscreen window, a game or a shared screen, when nothing of ours may appear. hypr/init.lua decides.
Singleton {
    id: root
    readonly property bool on: told > 0 && !own.running
    readonly property bool shared: told === 2 && !own.running     // others see the screen: not even the volume
    property int told: -1         // nothing yet
    // An answer that comes before we listen is lost, so ask until there is one.
    Timer { property int asked: 0; interval: 250; repeat: true; triggeredOnStart: true; running: root.told < 0 && asked < 40; onTriggered: { asked++; Hyprland.dispatch("function() if aryshell_busy then aryshell_busy() end end") } }
    // Hyprland draws a fullscreen window over the top layer. What may show there all the same stands on this one.
    readonly property int layer: on ? WlrLayer.Overlay : WlrLayer.Top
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

    property string part: ""       // what of the sheet is wanted: Busy.toggle("config", "updates") opens config at the updates
    function toggle(name, what = "") {
        if (on) Themes.say(`${name} stays closed ${shared ? "while the screen is shared" : "over a fullscreen window"}`, 1);
        if (on || sheet === name || Themes.next) return sheet = "";
        if (popout) popout.visible = false;
        sheetScreen = Hyprland.focusedMonitor?.name ?? "";
        part = what;
        sheet = name;
    }
    // A screenshot is a shared screen too, for a moment. That does not close what is in the picture.
    onOnChanged: if (on) long.restart(); else long.stop()
    Timer { id: long; interval: 300; onTriggered: { root.sheet = ""; if (root.popout) root.popout.visible = false } }

    // Another theme brings its own sheets: an open one would be there twice.
    Connections { target: Themes; function onBegun() { if (Themes.next.theme !== Themes.now.theme) root.sheet = "" } }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name !== "custom") return;
            if (event.data.startsWith("aryshell busy ")) root.told = Number(event.data.slice(14));
            else if (event.data === "aryshell config" || event.data === "aryshell dashboard") root.toggle(event.data.slice(9));
        }
    }
}
