import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What an item of the bar or the taskbar opens: a window of the shell beside it. Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var s
    required property var bar          // the window of the bar
    property bool below: false         // it stands on the taskbar
    property bool under: false         // the item is above it: the name of a window
    property real middle: 0            // where the item is, in units
    property real down: 42             // and where this begins
    property real wide: 340
    property alias crumbs: frame.crumbs
    property alias note: frame.note
    default property alias content: inside.data
    readonly property real unit: (screen?.height ?? 1440) / 1440
    readonly property real room: (screen?.width ?? 2560) / unit

    signal key(var event)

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
    anchors { top: !below; bottom: below; left: true }
    margins { top: down * unit; bottom: 45 * unit; left: Math.max(14, Math.min(room - wide - 34, middle - wide / 2 - 10)) * unit }
    implicitWidth: (wide + 20) * unit
    implicitHeight: Math.min(frame.height + 20, 1440 - 118) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 20
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onPressed: event => { if (event.key === Qt.Key_Escape) root.visible = false; else root.key(event) }
        Frame {
            id: frame
            x: 10; y: 10
            width: root.wide
            height: inside.childrenRect.height + 42
            s: root.s
            closes: true
            onClosed: root.visible = false
            Item { id: inside; width: parent.width }
        }
    }
}
