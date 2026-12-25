import QtQuick

// Gelasio. Its own line is 1.27 em high; the negative padding trims it to 1 em, as the design counts.
Text {
    required property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    font.family: t.fonts.display
    topPadding: -0.135 * font.pixelSize
    bottomPadding: topPadding
}
