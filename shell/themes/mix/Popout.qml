import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: a panel above the bar at that item. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var c
    required property var bar          // the bar's window
    property real middle: 0            // where the item is, in units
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
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; left: true }
    margins { bottom: 74 * unit; left: Math.max(12, Math.min(room - wide - 26, middle - wide / 2)) * unit }
    implicitWidth: (wide + 14) * unit
    implicitHeight: Math.min((inside.childrenRect.height + 18) * unit, (screen?.height ?? 1440) - 74 * unit)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 14
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: root.visible = false
        Keys.onPressed: event => root.keys?.(event)

        Rectangle { x: 14; y: 14; width: root.wide; height: parent.height - 14; color: root.c.acc }
        Rectangle { width: root.wide; height: parent.height - 14; color: root.c.bg; border { width: 2; color: root.c.fg } }
        Item { id: inside; x: 2; y: 2; width: root.wide - 4 }
    }
}
