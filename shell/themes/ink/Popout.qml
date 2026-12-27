import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What a word in the bar opens: a sheet of paper under it, day and night. Esc, a click elsewhere or the word again closes it.
PanelWindow {
    id: root
    required property var k
    required property var bar          // the bar's window
    property real middle: 0            // where the word is, in units
    property real wide: 320
    property string title
    property string side
    signal pressed(var event)         // a key that is not Esc
    default property alias content: hold.data
    readonly property var day: Object.assign({}, k, { c: Object.assign({}, k.dark, k.light) })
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
    margins { top: 44 * unit; left: Math.max(0, Math.min(room - wide - 16, middle - wide / 2)) * unit }
    implicitWidth: wide * unit
    implicitHeight: Math.min(hold.childrenRect.height + 72, 1440 - 48 - 60) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Rectangle {
        width: root.wide
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.day.c.bg
        border { width: 2; color: root.day.c.fg }
        Rectangle { width: parent.width; height: 4; color: root.day.c.deep }
        Mono { k: root.day; x: 22; y: 20; width: Math.min(implicitWidth, side.x - x - 12); text: root.title; color: root.day.c.muted; font.pixelSize: 14 }
        Mono { id: side; k: root.day; anchors { right: parent.right; rightMargin: 22 } y: 20; text: root.side; color: root.day.c.muted; font.pixelSize: 14 }
        focus: true
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) root.visible = false; else root.pressed(event) }
        Item { id: hold; x: 22; y: 50; width: parent.width - 44; height: parent.height - 72 }
    }
}
