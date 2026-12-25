import QtQuick

// What you scan.
Text {
    required property var s
    color: s.fg
    textFormat: Text.PlainText
    elide: Text.ElideRight
    maximumLineCount: 1
    font { family: s.mono; pixelSize: 16 }
}
