import QtQuick

// The letters of the opening titles, for a word or a number. From 24 up, never for a sentence.
Text {
    required property var t
    property int size: 34
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: t.fonts.display; pixelSize: size }
}
