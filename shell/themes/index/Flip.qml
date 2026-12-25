import QtQuick
import qs.services

// One switch of services/Switches.qml: its name, and what it does right now. The arrow at its end, or a right click, opens what is behind it.
Rectangle {
    id: root
    required property var s
    required property var one
    property bool opens: false
    signal more
    height: 44
    color: over.containsMouse ? Qt.alpha(s.acc, 0.12) : "transparent"
    border { width: 1; color: one.on ? s.acc : s.muted }
    Mono { id: name; x: 14; anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.one.on ? root.s.accText : root.s.fg; font.pixelSize: 15; text: root.one.label }
    Mono {
        anchors { left: name.right; leftMargin: 14; right: parent.right; rightMargin: root.opens ? 44 : 14; verticalCenter: parent.verticalCenter }
        horizontalAlignment: Text.AlignRight
        s: root.s
        color: root.one.on ? root.s.accText : over.containsMouse ? root.s.fg : root.s.muted
        font.pixelSize: 15
        text: Switches.pressed === root.one ? "…" : root.one.detail
    }
    MouseArea {
        id: over
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : Switches.press(root.one.name)
    }
    Rectangle {
        visible: root.opens
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 1 }
        width: 36
        color: mark.containsMouse ? root.s.acc : "transparent"
        Mono { anchors.centerIn: parent; s: root.s; color: mark.containsMouse ? root.s.onSlab : root.one.on ? root.s.accText : root.s.muted; text: "→" }
        MouseArea { id: mark; anchors.fill: parent; hoverEnabled: true; onClicked: root.more() }
    }
}
