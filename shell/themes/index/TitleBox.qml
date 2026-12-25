import QtQuick

// Lettering from top to bottom in a black box, as on the plate of a book.
Rectangle {
    id: root
    required property var s
    property string text
    property int size: 64
    width: size + 30; height: letters.height + size * 0.8
    color: s.tile
    border { width: 1; color: s.paper }
    Column {
        id: letters
        anchors.centerIn: parent
        spacing: root.size * 0.14
        Repeater {
            model: [...root.text]
            Text { required property string modelData; width: root.size; height: root.size; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: root.s.paper; font { family: root.s.kanji; pixelSize: root.size; bold: true } text: modelData }
        }
    }
}
