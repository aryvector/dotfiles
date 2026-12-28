import QtQuick

// What is read: names, sentences, numbers in a line. 22 or more for what is read, never below 18.
Text {
    required property var t
    property int size: 26
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: t.fonts.text; pixelSize: size; weight: Font.Medium; features: ({ tnum: 1 }) }
}
