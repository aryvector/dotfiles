import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What a part of the band opens: a leaf above it. Esc, a click elsewhere or the same part again closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar          // the bar's window
    property real lift: 42             // the height of what it stands on
    property bool below: false         // it opens under the part instead: the title of a window
    property real middle: 0            // where the part is, in units
    property real down: 0              // `below`: where it begins at the top
    property real wide: 340
    property var keys: null            // a function that takes a key: true when it was for it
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
        middle = item.mapToItem(null, item.width / 2, 0).x / unit;
        down = item.mapToItem(null, 0, item.height).y / unit;
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: below; bottom: !below; left: true }
    margins { top: Math.min((screen?.height ?? 1440) / unit - inside.childrenRect.height - 50, down) * unit; bottom: (lift + 12) * unit; left: Math.max(20, Math.min(room - wide - 20, middle - wide / 2)) * unit }
    implicitWidth: wide * unit
    implicitHeight: Math.min(inside.childrenRect.height + 4, 1440 - lift - 32) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Rectangle {
        width: root.wide
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        color: root.c.card
        border { width: 2; color: root.c.rule }
        focus: true
        Keys.onEscapePressed: Switches.ask ? Switches.answer(false) : root.visible = false
        Keys.onPressed: event => root.keys?.(event)
        Item { id: inside; x: 2; y: 2; width: parent.width - 4 }
    }
}
