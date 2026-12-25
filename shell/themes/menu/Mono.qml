import QtQuick

// Text to read. On something that leans, `up` stands it upright again.
Slant {
    id: root
    required property var t
    property alias text: words.text
    property alias color: words.color
    property alias font: words.font
    property alias elide: words.elide
    property alias align: words.horizontalAlignment
    property alias lines: words.maximumLineCount
    property alias wrap: words.wrapMode
    property bool up: false
    lean: up ? -0.2126 : 0
    implicitWidth: words.implicitWidth
    implicitHeight: words.implicitHeight
    Text {
        id: words
        width: root.width
        textFormat: Text.PlainText
        color: root.t.dark.fg
        font { family: root.t.fonts.mono; pixelSize: 14 }
    }
}
