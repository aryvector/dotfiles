import QtQuick

// The typeface of the time, of titles and of what you read.
Text {
    required property var k
    color: k.c.fg
    textFormat: Text.PlainText
    font { family: k.fonts.display; pixelSize: 20 }
}
