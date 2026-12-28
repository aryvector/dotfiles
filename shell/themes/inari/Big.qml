import QtQuick

// Her writing, for a name, a heading or a number. From 26 up, never for a sentence.
Text {
    required property var t
    property int size: 38
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: t.fonts.display; pixelSize: size }
}
