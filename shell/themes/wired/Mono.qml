import QtQuick

// What is scanned: labels, numbers, keys.
Text {
    required property var t
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: t.fonts.mono; pixelSize: 16; features: ({ calt: 0 }) }   // no joined "//"
}
