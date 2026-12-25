import QtQuick

// The name on top of a plate: Anton on chartreuse, with the Japanese word beside it.
Slant {
    id: root
    required property var t
    property string text
    property string japanese
    width: Math.min(row.implicitWidth + 32, 400)
    height: 40
    Rectangle { anchors.fill: parent; antialiasing: true; color: root.t.now.acc }
    Row {
        id: row
        x: 16; y: 4
        spacing: 8
        Display {
            t: root.t
            width: Math.min(implicitWidth, 280)
            elide: Text.ElideRight
            textFormat: Text.PlainText
            text: root.text
            color: root.t.now.black
            font.pixelSize: 32
        }
        Text {
            y: 4
            text: root.japanese
            color: root.t.now.black
            font { family: "Noto Sans CJK JP"; weight: Font.Black; pixelSize: 20 }
        }
    }
}
