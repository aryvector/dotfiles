import QtQuick

// A name in her writing, no wider than `most`.
Text {
    required property var t
    property int size: 44
    property color ink
    property real most: 100000
    width: Math.min(implicitWidth, most)
    textFormat: Text.PlainText
    elide: Text.ElideRight
    color: ink
    font { family: t.fonts.display; pixelSize: size }
}
