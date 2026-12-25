import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: a plate of tape above the bar at that item. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var c
    property bool light: false
    required property var bar          // the bar's window
    property real middle: 0            // where the item is, in units
    property real wide: 360
    property string name
    property string note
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
        middle = item.mapToItem(null, item.width / 2, 0).x / unit;
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { bottom: true; left: true }
    margins { bottom: (bar?.exclusiveZone ?? 56 * unit) + 10 * unit; left: Math.max(16, Math.min(room - wide - 32, middle - wide / 2)) * unit }
    implicitWidth: (wide + 16) * unit
    implicitHeight: Math.min(inside.childrenRect.height + 76, 1440 - 90) * unit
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
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) root.visible = false; else root.pressed(event) }

        Rectangle { x: 13; y: 13; width: root.wide; height: parent.height - 13; color: root.light ? root.c.hot : "#000000" }
        Rectangle { width: root.wide + 3; height: parent.height - 10; color: root.c.plate }
        Slab { t: root.t; c: root.c; x: 3; y: 47; width: root.wide - 3; height: parent.height - 60; clip: true; Item { id: inside; width: parent.width; height: parent.height } }
        Dot { t: root.t; x: 16; height: 47; width: parent.width - 60; text: root.name; color: root.c.onPlate; font.pixelSize: 32 }
        Dot { t: root.t; anchors { right: parent.right; rightMargin: 28 } height: 47; text: root.note; color: root.c.onPlateSub }
    }
}
