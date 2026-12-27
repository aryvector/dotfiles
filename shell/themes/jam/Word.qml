import QtQuick

// The text of this theme.
Text {
    required property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    font { family: t.fonts.text; pixelSize: 20; weight: Font.Medium }
}
