import QtQuick

// Text to read. base: where its line stands, end and mid: where it ends or has its middle, as in a drawing.
Text {
    property var s
    property real base: 0
    property real end: 0
    property real mid: 0
    y: base ? base - baselineOffset : 0
    x: end ? end - width : mid ? mid - width / 2 : 0
    textFormat: Text.PlainText
    elide: Text.ElideRight
    color: s.fg
    font { family: s.mono; pixelSize: 16 }
}
