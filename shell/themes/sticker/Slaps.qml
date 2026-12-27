import QtQuick

// What stands for the letters of a password: a sticker for each, up to `most`. No qs.services in here, the lock screen has none.
Row {
    id: root
    required property var t
    property int count: 0
    property int most: 8
    property real size: 78
    property color ink
    property bool caret: true
    spacing: 8
    Repeater {
        model: Math.min(root.count, root.most)
        Image {
            required property int index
            width: root.size; height: width
            rotation: [-7, 5, -3, 8, -5, 4, -8, 6][index % 8]
            source: root.t.dir + ["icons/code", "icons/steam", "icons/brave", "stick/film", "stick/games", "stick/mail", "stick/music", "stick/heart"][index % 8] + ".svg"
            sourceSize: Qt.size(width, height)
        }
    }
    Rectangle { visible: root.caret; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 0.66 * root.size; color: root.ink }
}
