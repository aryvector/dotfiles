import QtQuick
import Quickshell.Hyprland

// What stands round the windows, in the gaps and never on them: a ruler along each edge that is lit as far as the
// focused window reaches, and a bracket on it. Every other tiled window has small grey corners. It changes only when
// a window does.
Item {
    id: root
    required property var k
    required property var monitor
    readonly property real unit: Math.min(height / 1440, width / 2000)
    readonly property var windows: Hyprland.toplevels.values.filter(w => w.workspace && w.workspace === monitor?.activeWorkspace && w.lastIpcObject.at)
    readonly property var front: Hyprland.activeToplevel && windows.includes(Hyprland.activeToplevel) ? Hyprland.activeToplevel : null
    readonly property var lit: front ? box(front) : null

    function box(w) {
        const o = w.lastIpcObject;
        return Qt.rect(o.at[0] - monitor.x, o.at[1] - monitor.y, o.size[0], o.size[1]);
    }

    // Rulers: one tick in 32 units, along all four edges of the room between the bars.
    readonly property rect room: Qt.rect(0, 64 * unit, width, height - 108 * unit)
    Repeater {
        model: [true, false]
        Repeater {
            id: ruler
            required property bool modelData
            readonly property real span: modelData ? root.room.width : root.room.height
            model: span > 0 && root.unit > 0 ? 2 * Math.floor(span / (32 * root.unit)) : 0
            Rectangle {
                required property int index
                readonly property bool far: index % 2
                readonly property int n: index >> 1
                readonly property real at: (ruler.span % (32 * root.unit)) / 2 + (n + 0.5) * 32 * root.unit
                readonly property bool reached: root.lit && (ruler.modelData ? at >= root.lit.x && at <= root.lit.x + root.lit.width : at + root.room.y >= root.lit.y && at + root.room.y <= root.lit.y + root.lit.height)
                readonly property real deep: (n % 4 ? 4 : 7) * root.unit
                x: ruler.modelData ? at : far ? root.width - deep : 0
                y: ruler.modelData ? far ? root.room.y + root.room.height - deep : root.room.y : root.room.y + at
                width: ruler.modelData ? 2 : deep
                height: ruler.modelData ? deep : 2
                color: reached ? root.k.c.acc : root.k.c.muted
                opacity: reached ? 1 : 0.6
            }
        }
    }
    Repeater {
        model: root.windows.filter(w => !w.lastIpcObject.floating && !w.lastIpcObject.fullscreen)
        Bracket {
            required property var modelData
            readonly property bool on: modelData === root.front
            readonly property rect at: root.box(modelData)
            readonly property real out: on ? 8 : 6
            x: at.x - out; y: at.y - out
            z: on ? 1 : 0
            width: at.width + 2 * out; height: at.height + 2 * out
            ink: on ? root.k.c.acc : root.k.c.edge
            arm: on ? 56 : 24
            thick: on ? 4 : 2
        }
    }
}
