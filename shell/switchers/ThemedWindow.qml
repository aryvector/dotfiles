import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core

// A window over the whole screen in the colours, the fonts and the corners of the theme that is on: "settings" in the
// theme.json. Sizes are in 1/1440 of the screen height.
PanelWindow {
    id: root
    readonly property var t: Themes.of(Themes.now.theme)
    readonly property var c: Object.assign({}, t.dark, Look.light ? t.light : {})
    readonly property var s: Object.assign({ edge: "fg", line: 2, radius: 0, head: "plain", on: ["fg", "bg"], big: "display", words: "mono", size: 46 }, t.settings)
    function colour(name) { return !name ? "transparent" : name[0] === "#" ? name : c[name] }
    readonly property color accent: c.accText ?? c.acc
    readonly property color hair: Qt.alpha(c.fg, 0.16)      // some themes draw `line` in full ink
    readonly property color fill: colour(s.on[0])
    readonly property color inFill: colour(s.on[1])
    readonly property real corner: s.radius ? Math.max(6, s.radius - 6) : 0
    readonly property real unit: screen.height / 1440

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { left: true; right: true; top: true; bottom: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    Component.onCompleted: Themes.loadFonts(t.id)
    onTChanged: Themes.loadFonts(t.id)
}
