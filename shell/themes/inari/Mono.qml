import QtQuick

// The letters of a terminal: code, paths, columns of numbers.
Text {
    required property var t
    property int size: 24
    property bool bold: false
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: t.fonts.mono; pixelSize: size; weight: bold ? Font.Bold : Font.Medium }
}
