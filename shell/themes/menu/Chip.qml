import QtQuick

// A key on a leaning label, or two with a | between them, with upright words after it. As a button the label can be clicked.
Row {
    id: root
    required property var t
    property int size: 16
    property string key
    property string label
    property color fill: t.now.fg
    property bool button: false
    property real most: 100000           // how wide a label may get
    readonly property real wish: natural.advanceWidth + 18
    TextMetrics { id: natural; text: root.key; font { family: root.t.fonts.mono; pixelSize: root.size; bold: true } }
    signal clicked
    spacing: size < 16 ? 7 : 12

    Row {
        spacing: 2
        Repeater {
            model: root.key.split("|")
            Slant {
                id: one
                required property string modelData
                width: Math.min(text.implicitWidth + 18, root.most)
                height: 24
                Rectangle { anchors.fill: parent; antialiasing: true; color: press.containsMouse ? root.t.now.acc : root.fill }
                Slant {
                    lean: -parent.lean
                    anchors.fill: parent
                    Text {
                        id: text
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, one.width - 18)
                        elide: Text.ElideRight
                        text: one.modelData
                        textFormat: Text.PlainText
                        color: press.containsMouse || Qt.colorEqual(root.fill, root.t.now.acc) ? root.t.now.black : root.t.now.bg
                        font { family: root.t.fonts.mono; pixelSize: root.size; bold: true }
                    }
                }
                MouseArea { id: press; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; onClicked: root.clicked() }
            }
        }
    }
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: root.label
        textFormat: Text.PlainText
        color: root.t.now.muted
        font { family: root.t.fonts.mono; pixelSize: root.size }
    }
}
