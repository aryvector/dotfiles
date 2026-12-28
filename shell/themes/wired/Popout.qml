import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: a panel that hangs from the bar at that item. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var c
    required property var bar          // the bar's window
    property bool below: false         // the item is above it: the title of a window
    property real middle: 0            // where the item is, in units
    property real down: 0              // `below`: where it begins at the top
    property real wide: 320
    readonly property int drop: 16   // how far below the bar it begins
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
    margins { top: (below ? Math.min((screen?.height ?? 1440) / unit - inside.childrenRect.height - 14 - drop, down) : 48) * unit; left: Math.max(12, Math.min(room - wide - 24, middle - wide / 2)) * unit }
    implicitWidth: (wide + 12) * unit
    implicitHeight: Math.min((inside.childrenRect.height + 14 + drop) * unit, (screen?.height ?? 1440) - 48 * unit)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 12
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: root.visible = false
        Keys.onPressed: event => root.keys?.(event)

        // The line it hangs on.
        Rectangle { x: hook - 1; width: 2; height: root.drop; color: root.c.tone; readonly property real hook: Math.max(12, Math.min(root.wide - 12, root.middle - root.margins.left / root.unit)) }
        Rectangle { x: 12; y: root.drop + 12; width: root.wide; height: parent.height - y; color: root.c.dim }
        Rectangle { y: root.drop; width: root.wide; height: parent.height - y - 12; color: root.c.bg; border { width: 2; color: root.c.tone } }
        Item { id: inside; x: 2; y: root.drop + 2; width: root.wide - 4 }
    }
}
