import QtQuick

// The wide heavy letters: titles, times and numbers.
Text {
    required property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    font { family: t.fonts.display; pixelSize: 30; weight: Font.Black; }
    // Closer than the font sets them. As a binding this would be a loop: the size is part of the font too.
    property real tight: 0.03
    function close() { font.letterSpacing = -tight * font.pixelSize }
    onFontChanged: close()
    Component.onCompleted: close()
}
