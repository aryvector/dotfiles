import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What an island opens: a card below it, or above the dock. Esc, a click elsewhere or the same place again closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar          // the bar's window
    property real middle: 0            // where the place is, in units
    property real wide: 320
    property var keys                  // what else the keys do
    property var over: null            // the window of the dock, when it opens above that one
    default property alias content: inside.data
    readonly property var c: Look.light ? Object.assign({}, t.dark, t.light) : t.dark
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
        middle = (item.mapToItem(null, item.width / 2, 0).x + (over ? (screen.width - over.width) / 2 : 0)) / unit;
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: !over; bottom: !!over; left: true }
    margins { top: 88 * unit; bottom: 122 * unit; left: Math.max(24, Math.min(room - wide - 32, middle - wide / 2)) * unit }
    implicitWidth: (wide + 8) * unit
    implicitHeight: (Math.min(inside.childrenRect.height + 6, 1300) + 8) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide
        height: root.height / root.unit - 8
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: Switches.ask ? Switches.answer(false) : root.visible = false
        Keys.onPressed: event => root.keys?.(event)
        Rectangle { x: 8; y: 8; width: parent.width; height: parent.height; radius: 18; color: root.t.dark.blue }
        Rectangle { anchors.fill: parent; radius: 18; color: root.c.card; border { width: 3; color: root.c.edge } }
        Item { id: inside; x: 3; y: 3; width: parent.width - 6 }
    }
}
