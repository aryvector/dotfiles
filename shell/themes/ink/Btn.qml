import QtQuick

Rectangle {
    id: root
    required property var k
    property alias text: label.text
    property bool on: false        // the one that matters most
    property bool enabled: true
    signal clicked
    readonly property bool full: enabled && (press.containsMouse || on)
    implicitWidth: label.implicitWidth + 28
    implicitHeight: 34
    color: full ? k.c.fg : "transparent"
    border { width: 2; color: enabled ? k.c.fg : k.c.line }
    Mono { id: label; k: root.k; anchors.centerIn: parent; width: Math.min(implicitWidth, root.width - 12); color: root.full ? root.k.c.bg : root.enabled ? root.k.c.fg : root.k.c.muted }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: if (root.enabled) root.clicked() }
}
