import QtQuick

// Her handwriting, cut into pixels. Each size is a font of its own: 14, 18, 24, 32, 46 and 82, twice as large on the screen.
Text {
    property int size: 18
    textFormat: Text.PlainText
    elide: Text.ElideRight
    renderType: Text.NativeRendering
    font { family: "Koma Hand " + size; pixelSize: 2 * size; capitalization: Font.AllUppercase; hintingPreference: Font.PreferNoHinting }
}
