import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What a place in the bar opens: a label below it. Esc, a click elsewhere or the same place again closes it.
PanelWindow {
    id: root
    required property var t
    required property var bar          // the bar's window
    property real middle: 0            // where the place is, in units
    property real wide: 360
    property string title
    property var keys                  // what else the keys do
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
        visible = true;
    }

    visible: false
    screen: bar?.screen ?? null
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    anchors { top: true; left: true }
    margins { top: 56 * unit; left: (Math.max(24, Math.min(room - wide - 24, middle - wide / 2)) - 24) * unit }
    implicitWidth: (wide + 48) * unit          // the shadow of the label is in there too
    implicitHeight: (Math.min(inside.childrenRect.height + 94, 1300) + 42) * unit
    mask: Region { x: Math.round(24 * root.unit); width: Math.round(root.wide * root.unit); height: Math.round(card.height * root.unit) }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 48
        height: root.height / root.unit
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: Switches.ask ? Switches.answer(false) : root.visible = false
        Keys.onPressed: event => root.keys?.(event)
        Label {
            id: card
            x: 24
            width: root.wide; height: parent.height - 42
            t: root.t; c: root.c
            title: root.title
            Item { id: inside; x: 10; y: 76; width: parent.width - 20 }
        }
    }
}
