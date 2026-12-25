import QtQuick

// Gelasio is for what is read: a note on paper, a notification.
Text {
    required property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    font { family: t.fonts.display; pixelSize: 20 }
}
