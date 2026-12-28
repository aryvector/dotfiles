import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: a framed list with a strip, above the bar at that item. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var c
    property bool light: false
    required property var bar          // the bar's window
    property bool under: false         // the item is above it: the caption of a window
    property real middle: 0            // where the item is, in units
    property real down: 0              // `under`: and where this begins
    property real wide: 320
    property string mark: "≡"
    property string name
    default property alias content: inside.data
    signal pressed(var event)          // a key that is not Esc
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
        middle = item.mapToItem(null, item.width / 2, 0).x / unit + (under ? wide / 2 : 0);
        if (under) down = Math.min(item.mapToItem(null, 0, item.height).y, root.screen.height - implicitHeight) / unit;
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: under; bottom: !under; left: true }
    margins { top: down * unit; bottom: bar?.exclusiveZone ?? 36 * unit; left: Math.max(0, Math.min(room - wide - 24, middle - wide / 2)) * unit }
    implicitWidth: (wide + 24) * unit
    implicitHeight: Math.min(inside.childrenRect.height + 66, 1440 - 50) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 24
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) root.visible = false; else root.pressed(event) }

        Rectangle { x: 12; y: 12; width: root.wide; height: parent.height - 20; color: root.c.lifted }
        Rectangle { width: root.wide; height: parent.height - 20; color: root.c.slab }
        Rectangle { x: 3; y: 35; width: root.wide - 6; height: parent.height - 58; color: root.c.card; clip: true; Item { id: inside; width: parent.width; height: parent.height } }
        Strip { t: root.t; c: root.c; light: root.light; width: root.wide; on: true; mark: root.mark; name: root.name }
    }
}
