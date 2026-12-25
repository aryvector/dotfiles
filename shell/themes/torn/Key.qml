import QtQuick

// A key, or with `button` something to press.
Rectangle {
    id: root
    property var t
    property string text
    property color ink
    property color ground: "transparent"
    property color back: "#000000"          // its letters when it is lit
    property int size: 24
    property int pad: 8
    property bool on: false
    property bool button: false
    signal clicked
    readonly property bool lit: on || button && press.containsMouse
    width: Math.max(height, label.implicitWidth + 2 * pad)
    height: size + 8
    color: lit ? ink : ground
    border { width: 2; color: ink }
    Dot { id: label; t: root.t; x: (parent.width - width) / 2; height: parent.height - 2; text: root.text; font.pixelSize: root.size; color: root.lit ? root.back : root.ink }
    MouseArea { id: press; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; onClicked: root.clicked() }
}
