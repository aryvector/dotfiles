import QtQuick

// Titles and numbers. The font's own line is 1.448 em high; the negative padding trims it to 1 em.
Text {
    required property var s
    color: s.fg
    textFormat: Text.PlainText
    font { family: s.display; pixelSize: 26 }
    topPadding: -0.224 * font.pixelSize
    bottomPadding: topPadding
}
