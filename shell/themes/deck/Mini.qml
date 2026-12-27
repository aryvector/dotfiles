import QtQuick
import QtQuick.Shapes
import Quickshell.Hyprland
import qs.services
import "map.js" as Map

// The tactical map, small: every workspace with its windows where they stand. The one you are in is lit, and in it the window in use.
Row {
    id: root
    required property var k
    property int current: Windows.current
    property var front: null
    property var pointed: null       // the window under the pointer: the bar says its name
    property int level: 0            // 0 to 3: how much the others have to give way
    readonly property var sizes: [56, 40, 26, 26]
    // How wide it gets at a level.
    function need(n) { return Marks.sum(root, "bare") + Math.max(0, Windows.teams.length - 1) * sizes[n] + 66 }
    signal enter(var team)
    signal offer(var w, var item)

    Repeater {
        model: Windows.teams
        MouseArea {
            id: cell
            required property var modelData
            required property int index
            readonly property bool here: index === root.current
            readonly property real bare: number.implicitWidth + 16
            readonly property color ink: here ? root.k.c.acc : modelData.windows.length ? root.k.c.line : root.k.c.edge
            width: bare + screen.width; height: root.height
            onClicked: root.enter(modelData)

            Mono {
                id: number
                k: root.k
                y: 13
                text: cell.modelData.mark
                color: cell.here ? root.k.c.accText : root.k.c.muted
                font { pixelSize: 15; bold: true }
            }
            Item {
                id: screen
                x: number.implicitWidth + 6; y: 13
                width: cell.here ? 66 : root.sizes[root.level]; height: 36
                Shape {      // two corners are cut
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: cell.here ? root.k.c.acc : root.k.c.edge; strokeWidth: 1
                        fillColor: cell.here ? root.k.c.acc : cell.modelData.windows.length ? root.k.c.line : "transparent"
                        PathPolyline { path: [Qt.point(7, .5), Qt.point(screen.width - .5, .5), Qt.point(screen.width - .5, 28.5), Qt.point(screen.width - 7.5, 35.5), Qt.point(.5, 35.5), Qt.point(.5, 7), Qt.point(7, .5)] }
                    }
                }
                Repeater {
                    model: cell.modelData.windows
                    Rectangle {
                        id: win
                        required property var modelData
                        readonly property var at: Map.place(modelData)
                        readonly property bool floats: modelData.lastIpcObject.floating ?? false
                        readonly property bool lit: modelData === root.front
                        readonly property real room: screen.width - 6
                        visible: at
                        x: at ? Math.round(3 + at[0] * room) + 1 : 0
                        y: at ? Math.round(3 + at[1] * 30) + 1 : 0
                        z: floats ? 1 : 0
                        width: at ? Math.max(4, Math.round(at[2] * room) - 2) : 0
                        height: at ? Math.max(4, Math.round(at[3] * 30) - 2) : 0
                        color: near.containsMouse ? root.k.c.fg : cell.here ? root.k.c.bg : root.k.c.muted
                        border { width: floats ? 1 : 0; color: cell.here ? root.k.c.acc : root.k.c.line }
                        Rectangle { visible: win.lit; anchors { fill: parent; margins: Math.min(4, parent.width / 4, parent.height / 4) } color: root.k.c.acc }
                        MouseArea {
                            id: near
                            anchors { fill: parent; margins: -1 }
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onContainsMouseChanged: if (containsMouse) root.pointed = win.modelData; else if (root.pointed === win.modelData) root.pointed = null
                            Component.onDestruction: if (root.pointed === win.modelData) root.pointed = null
                            onClicked: event => event.button === Qt.MiddleButton ? Windows.close(win.modelData) : event.button === Qt.RightButton ? root.offer(win.modelData, win) : Windows.go(win.modelData)
                        }
                    }
                }
            }
        }
    }
}
