import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: a window under the bar at that item. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var c
    required property var bar          // the bar's window
    property bool below: false         // the item is above it: the title of a window
    property real middle: 0            // where the item is, in units
    property real down: 0              // `below`: where it begins at the top
    property real wide: 320
    default property alias content: inside.data
    property var keys: null            // what a key does besides Esc: a function that gets the event
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)      // as the bar
    readonly property real room: (screen?.width ?? 2560) / unit

    onVisibleChanged: {
        if (visible) {
            if (Busy.popout) Busy.popout.visible = false;
            Busy.popout = root;
        } else if (Busy.popout === root) Busy.popout = null;
    }
    function toggle(item) {
        if (visible) return visible = false;
        middle = item.mapToItem(null, item.width / 2, 0).x / unit;
        down = item.mapToItem(null, 0, item.height).y / unit;
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins { top: (below ? Math.min((screen?.height ?? 1440) / unit - inside.childrenRect.height - 52, down - 24) : 24) * unit; left: Math.max(12, Math.min(room - wide - 12, middle - wide / 2)) * unit - 24 * unit }
    implicitWidth: (wide + 48) * unit
    implicitHeight: Math.min((inside.childrenRect.height + 52) * unit, (screen?.height ?? 1440) - 30 * unit)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 48
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: root.visible = false
        Keys.onPressed: event => root.keys?.(event)

        Rectangle { x: 24; y: 24; width: root.wide; height: parent.height - 48; color: root.c.bg; border { width: 2; color: root.c.acc } Glow { z: -1; lit: true } }
        Item { id: inside; x: 26; y: 26; width: root.wide - 4 }
    }
}
