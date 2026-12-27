import QtQuick

// A gauge of cells. The last lit cell is never half: any value above nothing lights one.
Item {
    id: root
    required property var k
    property int cells: 20
    property real value: 0         // 0 to 1
    property real pitch: 12
    property color ink: k.c.acc
    property bool leans: false
    readonly property int lit: value > 0 ? Math.max(1, Math.min(cells, Math.round(value * cells))) : 0
    implicitWidth: cells * pitch - 3
    implicitHeight: 14
    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, root.leans ? -0.32 : 0, 0, root.leans ? 0.16 * root.height : 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
    Repeater {
        model: root.cells
        Rectangle {
            required property int index
            x: index * root.pitch
            width: root.pitch - 3
            height: root.height
            antialiasing: root.leans
            color: index < root.lit ? root.ink : root.k.c.track
        }
    }
}
