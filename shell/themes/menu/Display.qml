import QtQuick

// Anton in capitals. The font's own line is 1.5 em high; the negative padding trims it to 1 em.
Text {
    required property var t
    textFormat: Text.PlainText
    font { family: t.fonts.display; capitalization: Font.AllUppercase }
    topPadding: -0.2525 * font.pixelSize
    bottomPadding: topPadding
}
