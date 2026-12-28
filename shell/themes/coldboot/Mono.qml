import QtQuick

// The pixel face. One pixel of it is two of the screen at 32, so it is sharp at 16, 32, 48, 64 … and at nothing between.
// `bold` draws it twice, one pixel apart, as the old desktops did.
Text {
    id: root
    required property var t
    property bool bold: false
    property int size: 32
    topPadding: -Math.round(size / 4)      // the font keeps room above its letters, which would push them down
    textFormat: Text.PlainText
    elide: Text.ElideRight
    renderType: Text.NativeRendering
    font { family: t.fonts.mono; pixelSize: size; hintingPreference: Font.PreferNoHinting; features: ({ liga: 0 }) }      // its "fi" is one narrow sign
    Loader {
        active: root.bold
        x: Math.max(1, Math.round(root.size / 16))
        sourceComponent: Text {
            width: root.width; height: root.height
            text: root.text; color: root.color; font: root.font; textFormat: root.textFormat; elide: root.elide; wrapMode: root.wrapMode
            horizontalAlignment: root.horizontalAlignment; verticalAlignment: root.verticalAlignment
            lineHeight: root.lineHeight; lineHeightMode: root.lineHeightMode; maximumLineCount: root.maximumLineCount
            renderType: root.renderType; topPadding: root.topPadding
        }
    }
}
