import QtQuick

// The card's lettering. The font's own line is 1.5 em high; the negative padding trims it to 1 em.
Text {
    property var t
    textFormat: Text.PlainText
    elide: Text.ElideRight
    font.family: t.fonts.display
    topPadding: -0.2525 * font.pixelSize
    bottomPadding: topPadding
    renderTypeQuality: font.pixelSize > 60 ? Text.VeryHighRenderTypeQuality : Text.DefaultRenderTypeQuality
}
