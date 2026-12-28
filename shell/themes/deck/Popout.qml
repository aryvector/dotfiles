import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: a readout under the bar at that item. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var k
    required property var bar          // the bar's window
    property bool below: false         // the item is above it: the name of a window
    property real middle: 0            // where the item is, in units
    property real down: 56             // and where this begins
    property real wide: 340
    property string title
    property var keys                  // what else the keys do
    default property alias content: hold.data
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)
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
        if (below) down = Math.min(item.mapToItem(null, 0, item.height).y / unit, ((screen?.height ?? 1440) - implicitHeight) / unit);
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins { top: down * unit; left: Math.max(0, Math.min(room - wide - 24, middle - wide / 2)) * unit }
    implicitWidth: wide * unit
    implicitHeight: Math.min(hold.childrenRect.height + 78, (screen?.height ?? 1440) / unit - 72 - 60) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Frame {
        width: root.wide
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        k: root.k
        color: root.k.c.bg
        border.color: root.k.c.edge
        title: root.title
        focus: true
        Keys.onEscapePressed: root.visible = false
        Keys.onPressed: event => root.keys?.(event)
        Item { id: hold; width: parent.width }
    }
}
