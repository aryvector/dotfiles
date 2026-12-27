import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// The theme switcher on the screen, and the change it makes. Each face has its own: Lids, Train or Dots, which lie over
// the windows for less than a second and take no key and no click. They call `end` when they are done.
// Over a fullscreen window, a game or a shared screen, without motion and for a small change it is a cut.
Scope {
    id: root
    readonly property bool full: Themes.now.motion === "full"
    property bool on: false          // the change is on the screen
    property string face
    property string from             // the name of the theme that goes
    property var screen: null

    function begin() {
        const cut = Switch.cut || Busy.on || Themes.now.motion === "none" || !Switch.open && Themes.next.theme === Themes.now.theme;
        Switch.cut = false;
        if (cut) return;
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        from = Themes.json(Themes.now.theme).name;
        face = Switch.face;
        Themes.covered = false;
        Themes.playing = true;
        // Train and Dots begin with a picture of the desktop, so the switcher makes way first.
        if (face === "gaze" || !Switch.open) return on = true;
        Switch.close();
        leaving.start();
    }
    function end() { leaving.stop(); Themes.covered = true; Themes.playing = on = false }
    Timer { id: leaving; interval: 200; onTriggered: root.on = true }
    Connections {
        target: Hyprland
        enabled: leaving.running
        function onRawEvent(event) { if (event.name === "closelayer" && event.data === "aryshell-switcher") { leaving.stop(); root.on = true } }
    }
    Connections {
        target: Themes
        function onBegun() { root.begin() }
        function onShown() { Switch.close(); if (root.on) layer.item.play?.look() }
        function onFailed() { Switch.leaving = false; if (root.on) layer.item.play?.open(); else root.end() }
    }

    LazyLoader {
        id: layer
        active: root.on
        PanelWindow {
            id: pane
            readonly property real unit: (root.screen?.height ?? 1440) / 1440
            readonly property alias play: lay.item
            screen: root.screen
            anchors { left: true; right: true; top: true; bottom: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "aryshell-change"
            mask: Region {}
            Loader {
                id: lay
                width: pane.width / pane.unit; height: 1440
                scale: pane.unit; transformOrigin: Item.TopLeft
                Component.onCompleted: {
                    setSource(({ gaze: "Lids.qml", loop: "Train.qml" })[root.face] ?? "Dots.qml", { change: root });
                    if (status !== Loader.Ready) Qt.callLater(root.end);      // then it is a cut
                }
            }
        }
    }

    LazyLoader {
        active: root.on || Switch.open
        Scope {
            FontLoader { source: "fonts/Gelasio.ttf" }
            FontLoader { source: "fonts/Gelasio-Italic.ttf" }
            FontLoader { source: "fonts/Oswald.ttf" }
            FontLoader { source: "fonts/Caprasimo-Regular.ttf" }
            FontLoader { source: "../themes/menu/fonts/Anton-Regular.ttf" }
        }
    }

    LazyLoader { active: Switch.open; source: Qt.resolvedUrl("Face.qml") }
}
