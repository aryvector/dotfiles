import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: an ink panel under it, with the flat block behind. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var s
    required property var bar          // the bar's window
    property bool below: false         // the item is above it: the name of a window
    property real middle: 0            // where the item is, in units
    property real down: 62             // and where this begins
    property real wide: 340
    property string title
    signal key(var event)
    default property alias content: inside.data
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property real room: (screen?.width ?? 2560) / unit

    onVisibleChanged: {
        if (visible) {
            if (Busy.popout) Busy.popout.visible = false;
            Busy.popout = root;
        } else if (Busy.popout === root) Busy.popout = null;
    }
    function toggle(item) {
        if (visible) return visible = false;
        middle = item.mapToItem(null, item.width / 2, 0).x / unit + (below ? wide / 2 : 0);
        if (below) down = Math.min(item.mapToItem(null, 0, item.height).y / unit, 1440 - implicitHeight / unit);
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins { top: down * unit; left: Math.max(20, Math.min(room - wide - 40, middle - wide / 2)) * unit }
    implicitWidth: (wide + 16) * unit
    implicitHeight: Math.min(frame.height + 16, 1440 - 90) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 16
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) root.visible = false; else root.key(event) }

        Rectangle { x: 16; y: 16; width: root.wide; height: frame.height; color: root.s.acc }
        Rectangle {
            id: frame
            width: root.wide
            height: inside.childrenRect.height + 58
            color: root.s.bg
            border { width: 5; color: root.s.fg }
            Tag { s: root.s; spot: true; text: root.title; most: root.wide }
            Item { id: inside; x: 5; y: 46; width: root.wide - 10 }
        }
    }
}
