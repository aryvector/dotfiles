import QtQuick

Text {
    required property var t
    textFormat: Text.PlainText
    maximumLineCount: 1
    elide: Text.ElideRight
    font { family: t.fonts.text; pixelSize: 22; weight: Font.DemiBold }
}
