import QtQuick

// What somebody says: balloons and captions.
Text {
    required property var s
    color: s.fg
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: s.serif; pixelSize: 28 }
}
