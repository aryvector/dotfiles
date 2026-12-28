import QtQuick

// The "// label" in the corner of a panel.
Rectangle {
    id: root
    required property var s
    property string text
    property bool spot: false
    property real most: 9999
    width: Math.min(most, label.implicitWidth + 24)
    height: 28
    color: spot ? s.acc : s.fg
    Mono {
        id: label
        s: root.s
        x: 12; width: parent.width - 24
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        text: "// " + root.text
        color: root.spot ? root.s.black : root.s.bg
        font { pixelSize: 16; bold: true; letterSpacing: 0.96 }
    }
}
