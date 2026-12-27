import QtQuick

// The pixel face. It is sharp at 22 and at no other small size, so everything small is 22.
Text {
    required property var t
    textFormat: Text.PlainText
    elide: Text.ElideRight
    renderType: Text.NativeRendering
    font { family: t.fonts.mono; pixelSize: 22; hintingPreference: Font.PreferNoHinting }
}
