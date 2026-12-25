import QtQuick
import qs.services

// One switch of services/Switches.qml. The mark at its end, or a right click, opens what is behind it.
Item {
    id: root
    required property var t
    required property var c
    required property var one
    property bool opens: false
    signal more
    readonly property string name: ({ ethernet: "network", wifi: "wi-fi", quiet: "do not disturb", night: "night light", awake: "stay awake" })[one.name] ?? one.label
    readonly property bool waits: Switches.pressed === one
    height: 46

    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : Switches.press(root.one.name)
    }
    Toggle { id: knob; x: 3; anchors.verticalCenter: parent.verticalCenter; c: root.c; on: root.one.on; opacity: root.waits ? 0.5 : 1 }
    Mono { t: root.t; x: 76; y: 3; width: parent.width - x - (root.opens ? 34 : 4); text: root.name; color: root.c.fg; font { pixelSize: 15; bold: true; underline: over.containsMouse } }
    Mono { t: root.t; x: 76; y: 23; width: parent.width - x - (root.opens ? 34 : 4); text: root.waits ? "one moment…" : root.one.detail; color: root.c.muted; font.pixelSize: 14 }
    Rectangle {
        visible: root.opens
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: 28; height: 28; radius: 14
        color: mark.containsMouse ? root.t.dark.acc : root.c.card
        border { width: 3; color: mark.containsMouse ? root.c.ink : root.c.line }
        Mono { t: root.t; anchors.centerIn: parent; text: "›"; color: mark.containsMouse ? root.c.ink : root.c.fg; font { pixelSize: 17; bold: true } }
        MouseArea { id: mark; anchors { fill: parent; margins: -4 } hoverEnabled: true; onClicked: root.more() }
    }
}
