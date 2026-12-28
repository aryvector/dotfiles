import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

// What an item of the two panels opens. With a `title` it is a window with snow on it, without one a menu that hangs on the panel.
// Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var c
    required property var bar          // the window of the panel
    property bool above: false         // that is the lower one
    property bool below: false         // the item is above it: the title of a window
    property string title
    property real middle: 0            // where the item is, in units
    property real from: -1             // where a menu begins at the left; -1: under the middle of the item
    property real down: 0              // `below`: where it begins at the top
    property real wide: 320
    default property alias content: inside.data
    property var keys: null            // what a key does besides Esc: a function that gets the event
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)      // as the bar
    readonly property real room: (screen?.width ?? 2560) / unit
    readonly property real high: inside.childrenRect.height + (title ? 60 : 20)
    readonly property int air: title ? 26 : 0         // between the panel and a window

    onVisibleChanged: {
        if (visible) {
            if (Busy.popout) Busy.popout.visible = false;
            Busy.popout = root;
        } else if (Busy.popout === root) Busy.popout = null;
    }
    function toggle(item, flush = false) {
        if (visible) return visible = false;
        middle = item.mapToItem(null, item.width / 2, 0).x / unit;
        from = flush ? item.mapToItem(null, 0, 0).x / unit : -1;
        down = item.mapToItem(null, 0, item.height).y / unit;
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: !above; bottom: above; left: true }
    margins { top: (below ? Math.min((screen?.height ?? 1440) / unit - high - 12, down) : 46) * unit; bottom: 48 * unit; left: Math.max(4, Math.min(room - wide - 16, from >= 0 ? from : middle - wide / 2)) * unit }
    implicitWidth: (wide + 12) * unit
    implicitHeight: Math.min((high + 2 * air + 12) * unit, (screen?.height ?? 1440) - 96 * unit)
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        id: page
        width: root.wide + 12
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: root.visible = false
        Keys.onPressed: event => root.keys?.(event)

        Win {
            visible: !!root.title
            t: root.t; c: root.c
            y: root.air
            width: root.wide; height: Math.min(root.high, page.height - root.air - 12)
            title: root.title
            active: true
            buttons: [["close", () => root.visible = false]]
        }
        Rectangle {
            visible: !root.title
            y: root.above ? page.height - height : 0
            width: root.wide; height: root.high
            color: root.c.bg
            Shade { visible: !root.above }
            Rectangle { anchors { fill: parent; margins: 4 } color: "transparent"; border { width: 4; color: root.c.rim } }
            Rectangle { anchors { fill: parent; margins: 2 } color: "transparent"; border { width: 2; color: root.c.rimHi } }
            Rectangle { anchors.fill: parent; color: "transparent"; border { width: 2; color: root.c.edge } }
        }
        Item { id: inside; x: 10; y: root.title ? root.air + 50 : root.above ? page.height - root.high + 10 : 10; width: root.wide - 20 }
    }
}
