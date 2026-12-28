import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.core
import qs.services

// What an item of the bar opens. With a `title` it is a window that burns, without one a menu: a sheet of paper.
// Esc, a click elsewhere or the item again closes it.
PanelWindow {
    id: root
    required property var t
    required property var c
    required property var bar          // the window of the item
    property bool below: false         // the item is above it: the title of a window
    property string title
    property real middle: 0            // where the item is, in units
    property real from: -1             // where a menu begins at the left; -1: over the middle of the item
    property real down: 0              // `below`: where it begins at the top
    property real wide: 320
    default property alias content: inside.data
    property var keys: null            // what a key does besides Esc: a function that gets the event
    readonly property real unit: Math.min((screen?.height ?? 1440) / 1440, (screen?.width ?? 2560) / 2000)      // as the bar
    readonly property real room: (screen?.width ?? 2560) / unit
    readonly property real most: (screen?.height ?? 1440) / unit - 64 - 2 * air
    readonly property real high: Math.min(most, inside.childrenRect.height + (title ? 60 + 8 + 24 : 20))
    readonly property int air: title ? 40 : 14         // flames and light reach out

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
    anchors { top: below; bottom: !below; left: true }
    margins {
        top: Math.max(0, Math.min((screen?.height ?? 1440) / unit - high - 2 * air, down - air)) * unit
        bottom: 64 * unit
        left: Math.max(0, Math.min(room - wide - 2 * air, (from >= 0 ? from : middle - wide / 2) - air)) * unit
    }
    implicitWidth: (wide + 2 * air) * unit
    implicitHeight: (high + 2 * air) * unit
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "aryshell-popout"

    HyprlandFocusGrab { active: root.visible; windows: [root, root.bar]; onCleared: root.visible = false }

    Item {
        width: root.wide + 2 * root.air
        height: root.high + 2 * root.air
        visible: root.visible      // see Cut.qml
        scale: root.unit
        transformOrigin: Item.TopLeft
        focus: true
        Keys.onEscapePressed: root.visible = false
        Keys.onPressed: event => root.keys?.(event)

        MouseArea { anchors.fill: parent; onClicked: root.visible = false }      // the air is elsewhere too
        Win {
            visible: !!root.title
            t: root.t; c: root.c
            x: root.air; y: root.air
            width: root.wide; height: root.high
            title: root.title
            active: root.visible
            lively: Look.motion === "full" && !Busy.on
            buttons: [["close", () => root.visible = false]]
            MouseArea { anchors.fill: parent }
        }
        Item {
            visible: !root.title
            x: root.air; y: root.air
            width: root.wide; height: root.high
            Sheet { anchors.fill: parent; keep: true; seed: 6; fill: root.c.bg; ink: root.c.rim; thick: 5 }
            Grain { anchors { fill: parent; margins: 3 } much: root.c.steps ? 0.16 : 0.3 }
            MouseArea { anchors.fill: parent }
        }
        Item {
            x: root.air; y: root.air + (root.title ? 60 : 0)
            width: root.wide; height: root.high - (root.title ? 68 : 0)
            clip: true
            Item { id: inside; x: root.title ? 28 : 10; y: root.title ? 12 : 10; width: root.wide - 2 * x }
        }
    }
}
