import QtQuick

Rectangle {
    id: root
    required property var k
    property alias text: label.text
    property alias size: label.font.pixelSize
    property bool on: false        // the one that matters most
    property bool warn: false
    property bool enabled: true
    signal clicked
    readonly property color hot: warn ? k.c.warn : k.c.acc
    readonly property bool over: press.containsMouse && enabled
    implicitWidth: label.implicitWidth + 26
    implicitHeight: 32
    color: over ? hot : "transparent"
    border { width: 1; color: !enabled ? k.c.line : on || over ? hot : k.c.muted }
    Mono {
        id: label
        k: root.k
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 12)
        color: !root.enabled ? root.k.c.muted : root.over ? (root.warn ? root.k.c.onWarn : root.k.c.onAcc) : !root.on ? root.k.c.fg : root.warn ? root.k.c.warn : root.k.c.accText
        font.pixelSize: 14
    }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: if (root.enabled) root.clicked() }
}
