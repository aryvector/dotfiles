import QtQuick

// Japanese from top to bottom, one sign under the other.
Text {
    required property var k
    property string words
    property real pitch: font.pixelSize * 1.055
    text: [...words].join("\n")
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    lineHeight: pitch
    lineHeightMode: Text.FixedHeight
    color: k.c.fg
    font { family: k.fonts.display; pixelSize: 92 }
}
