import QtQuick
import Quickshell.Hyprland
import qs.services
import "map.js" as Map

// The tactical map, small: every workspace with its windows where they stand. The focused window is the filled cell.
Row {
    id: root
    required property var k
    property int current: Windows.current
    property var front: null
    property var pointed: null       // the window under the pointer: the bar says its name
    signal enter(var team)
    signal offer(var w, var item)
    spacing: 14

    Repeater {
        model: Windows.teams
        MouseArea {
            id: cell
            required property var modelData
            required property int index
            readonly property bool here: index === root.current
            width: number.implicitWidth + 86
            height: 46
            anchors.verticalCenter: parent.verticalCenter
            onClicked: root.enter(modelData)

            Mono {
                id: number
                k: root.k
                text: cell.modelData.mark
                color: cell.here ? root.k.c.accText : root.k.c.muted
                font { pixelSize: 14; bold: cell.here }
            }
            Rectangle {
                id: screen
                x: number.implicitWidth + 6
                width: 80
                height: 46
                color: root.k.c.card
                border { width: 1; color: cell.here ? root.k.c.acc : root.k.c.line }
                Repeater {
                    model: cell.modelData.windows
                    Rectangle {
                        id: win
                        required property var modelData
                        readonly property var at: Map.place(modelData)
                        readonly property bool floats: modelData.lastIpcObject.floating ?? false
                        visible: at
                        x: at ? Math.round(2 + at[0] * 76) + 1 : 0
                        y: at ? Math.round(2 + at[1] * 42) + 1 : 0
                        z: floats ? 1 : 0
                        width: at ? Math.max(5, Math.round(at[2] * 76) - 2) : 0
                        height: at ? Math.max(5, Math.round(at[3] * 42) - 2) : 0
                        color: modelData === root.front ? root.k.c.acc : floats ? root.k.c.track : root.k.c.bg
                        border { width: near.containsMouse ? 2 : 1; color: near.containsMouse || modelData === root.front ? root.k.c.acc : floats ? root.k.c.fg : root.k.c.muted }
                        MouseArea {
                            id: near
                            anchors { fill: parent; margins: -1 }
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onContainsMouseChanged: if (containsMouse) root.pointed = win.modelData; else if (root.pointed === win.modelData) root.pointed = null
                            Component.onDestruction: if (root.pointed === win.modelData) root.pointed = null
                            onClicked: event => event.button === Qt.MiddleButton ? Windows.close(win.modelData) : event.button === Qt.RightButton ? root.offer(win.modelData, win) : Windows.go(win.modelData)
                        }
                        // The dark drawing on the filled cell.
                        Emblem {
                            Binding on light { when: win.modelData === root.front; value: true }
                            visible: width >= 10
                            k: root.k; w: win.modelData; bare: true
                            anchors.centerIn: parent
                            width: Math.min(24, win.width - 4, win.height - 4); height: width
                        }
                    }
                }
            }
        }
    }
}
