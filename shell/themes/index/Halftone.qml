import QtQuick

// Columns of dots that grow with a value: the sound, or how loud it is set.
Row {
    id: root
    required property color ink
    property var levels: []          // from 0 to 1, one for each column
    property int columns: 24
    property int rows: 6
    property real grid: 15
    height: rows * grid
    Repeater {
        model: root.columns
        Item {
            id: column
            required property int index
            readonly property real level: root.levels[index] ?? 0
            width: root.grid; height: root.height
            Repeater {
                model: root.rows
                Rectangle {
                    required property int index
                    readonly property real step: (root.rows - index) / root.rows
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (index + 0.5) * root.grid - height / 2
                    width: root.grid * (column.level >= step ? 0.84 : column.level >= step - 0.25 && column.level > 0.02 ? 0.48 : 0.18)
                    height: width
                    radius: width / 2
                    antialiasing: true
                    color: root.ink
                }
            }
        }
    }
}
