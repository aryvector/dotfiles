import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a bar item opens: a frame under the bar at that item. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar          // the bar's window
    property real middle: 0            // where the item is, in units
    property real wide: 320
    property string title
    property bool framed: true
    signal key(var event)
    default property alias content: inside.data
    readonly property var c: t.now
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
    anchors { top: true; left: true }
    margins { top: 45 * unit; left: Math.max(0, Math.min(room - wide - 50, middle - wide / 2 - 30)) * unit }
    implicitWidth: (wide + 50) * unit
    implicitHeight: Math.min(inside.childrenRect.height + 90, 1440 - 45) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 50
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) root.visible = false; else root.key(event) }

        Rectangle { visible: root.framed; x: 14; y: 40; width: root.wide; height: inside.childrenRect.height + 36; color: root.c.deep }
        Rectangle { visible: root.framed; x: 26; y: 28; width: root.wide; height: inside.childrenRect.height + 36; color: root.c.bg; border { width: 3; color: root.c.fg } }
        Item { id: inside; x: root.framed ? 29 : 26; y: root.framed ? 52 : 28; width: root.wide - (root.framed ? 6 : 0) }
        Label { visible: root.title; x: 40; y: 8; t: root.t; text: root.title }
    }
}
