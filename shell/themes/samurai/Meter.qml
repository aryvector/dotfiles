import QtQuick

// A name, its value in words and twenty cuts.
Item {
    id: root
    required property var s
    property string name
    property string says
    property real value: 0
    property color ink: s.sea
    property color words: s.fg
    property color quiet: s.sub
    property color off: s.off
    implicitHeight: 38
    Mono { s: root.s; color: root.quiet; font.bold: true; text: root.name }
    Mono { anchors.right: parent.right; s: root.s; color: root.words; font.bold: true; text: root.says }
    Row {
        y: 24
        Repeater {
            model: 20
            Item {
                required property int index
                width: root.width / 20; height: 12
                Rectangle {
                    x: 1; width: parent.width - 5; height: 12
                    antialiasing: true
                    color: parent.index < Math.round(root.value * 20) ? root.ink : root.off
                    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -4 / 12, 0, 4, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
                }
            }
        }
    }
}
