import QtQuick

// What you read.
Text {
    required property var s
    color: s.fg
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: s.serif; pixelSize: 21 }
}
