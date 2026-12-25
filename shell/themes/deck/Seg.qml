import QtQuick

// A gauge of cells. The last lit cell is never half: any value above nothing lights one.
Item {
    id: root
    required property var k
    property int cells: 20
    property real value: 0         // 0 to 1
    property real pitch: 12
    property color ink: k.c.acc
    readonly property int lit: value > 0 ? Math.max(1, Math.min(cells, Math.round(value * cells))) : 0
    implicitWidth: cells * pitch - 3
    implicitHeight: 14
    Repeater {
        model: root.cells
        Rectangle {
            required property int index
            x: index * root.pitch
            width: root.pitch - 3
            height: root.height
            color: index < root.lit ? root.ink : root.k.c.track
        }
    }
}
