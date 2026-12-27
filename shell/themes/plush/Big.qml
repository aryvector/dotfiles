import QtQuick

// The fat round letters: titles, times and numbers.
Text {
    required property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    font { family: t.fonts.display; pixelSize: 30 }
}
