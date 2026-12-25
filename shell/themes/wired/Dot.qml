import QtQuick

// The pixel letters: the clock, the prompts, the key caps and Japanese. Only in steps of 16, where the dots of the font
// are whole pixels.
Text {
    required property var t
    textFormat: Text.PlainText
    elide: Text.ElideRight
    renderType: Text.NativeRendering
    font { family: t.fonts.display; pixelSize: 16; hintingPreference: Font.PreferNoHinting }
}
