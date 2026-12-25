import QtQuick

// `k` is the theme with the colours of the look that is on in `k.c`.
Text {
    required property var k
    color: k.c.fg
    textFormat: Text.PlainText
    elide: Text.ElideRight
    maximumLineCount: 1
    font { family: k.fonts.mono; pixelSize: 15 }
}
