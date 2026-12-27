import QtQuick

// A key, or with `button` something to press.
Rectangle {
    id: root
    property var t
    property string text
    property color ink
    property color ground: "transparent"
    property int size: 18
    property bool on: false
    property bool button: false
    signal clicked
    readonly property bool lit: on || button && press.containsMouse
    implicitWidth: label.implicitWidth + size
    width: implicitWidth
    height: Math.round(1.55 * size)
    color: lit ? ink : ground
    border { width: 2; color: ink }
    Mono { id: label; t: root.t; anchors.centerIn: parent; width: Math.min(implicitWidth, root.width - 10); text: root.text; font { pixelSize: root.size; bold: true } color: root.lit ? (root.ink.hslLightness > 0.5 ? "#0a0a08" : "#f1f4e4") : root.ink }
    MouseArea { id: press; anchors.fill: parent; enabled: root.button; hoverEnabled: enabled; onClicked: root.clicked() }
}
