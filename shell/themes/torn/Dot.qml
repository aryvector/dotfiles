import QtQuick

// What is burnt into the tape: letters of 16 by 16 dots, with a hard shadow where they lie on the wound. The theme writes
// its own words in lower case; a title, a link or a copied text stays as it is.
Text {
    id: root
    property var t
    property real cast: 0                   // how far the shadow slid, 0 for none
    property color cut: "#000000"
    textFormat: Text.PlainText
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    font { family: t.fonts.display; pixelSize: 24 }
    renderType: font.pixelSize >= 40 ? Text.CurveRendering : Text.QtRendering
    Loader {
        z: -1
        active: root.cast > 0
        x: root.cast; y: root.cast
        width: root.width; height: root.height
        sourceComponent: Text {
            text: root.text; color: root.cut; font: root.font; textFormat: root.textFormat; elide: root.elide; renderType: root.renderType
            horizontalAlignment: root.horizontalAlignment; verticalAlignment: root.verticalAlignment
            wrapMode: root.wrapMode; maximumLineCount: root.maximumLineCount
            fontSizeMode: root.fontSizeMode; minimumPixelSize: root.minimumPixelSize
            lineHeight: root.lineHeight; lineHeightMode: root.lineHeightMode
            leftPadding: root.leftPadding; topPadding: root.topPadding; bottomPadding: root.bottomPadding
        }
    }
}
