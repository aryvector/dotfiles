import QtQuick

// The running text of the card.
Text {
    property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    font { family: t.fonts.mono; pixelSize: 16; features: ({ calt: 0 }) }
}
