import QtQuick

Text {
    required property var k
    color: k.c.accText
    font { family: "Noto Sans CJK JP"; weight: Font.Medium; pixelSize: 15; letterSpacing: 0.6 }
}
