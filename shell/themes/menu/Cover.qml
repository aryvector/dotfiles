import QtQuick

// The picture of a song, upright behind its leaning frame. Without one: a record.
Rectangle {
    id: root
    required property var t
    property url source
    color: t.now.card
    antialiasing: true
    clip: true
    Slant {
        lean: -0.2126
        anchors.centerIn: parent
        width: parent.width + 0.2126 * parent.height; height: parent.height
        Image { id: picture; anchors.fill: parent; source: root.source; sourceSize: Qt.size(1024, 1024); fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Repeater {
            model: picture.status === Image.Ready ? [] : [[0.86, root.t.now.deep], [0.62, root.t.now.black], [0.34, root.t.now.acc], [0.08, root.t.now.black]]
            Rectangle { required property var modelData; anchors.centerIn: parent; width: root.width * modelData[0]; height: width; radius: width / 2; antialiasing: true; color: modelData[1] }
        }
    }
    Rectangle { anchors.fill: parent; antialiasing: true; color: "transparent"; border { width: 4; color: root.t.now.fg } }
}
