import QtQuick

Text {
    required property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    font { family: t.fonts.mono; pixelSize: 18; features: { "calt": 0 } }   // no joined "//"
}
