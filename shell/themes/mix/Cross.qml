import QtQuick

// The x that takes something away.
Rectangle {
    id: root
    required property var t
    required property var c
    signal clicked
    width: 30; height: 30
    color: over.containsMouse ? c.acc : "transparent"
    Mono { t: root.t; anchors.centerIn: parent; text: "×"; color: over.containsMouse ? root.t.dark.onAcc : root.c.fg; font { pixelSize: 22; bold: true } }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
