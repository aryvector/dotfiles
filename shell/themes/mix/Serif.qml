import QtQuick

// What is read: titles, tasks, songs.
Text {
    required property var t
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font { family: t.fonts.serif; pixelSize: 20 }
}
