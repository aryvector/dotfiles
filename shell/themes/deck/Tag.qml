import QtQuick

// A small label: filled, or only an outline.
Rectangle {
    id: root
    required property var k
    property alias text: words.text
    property string japanese
    property bool hollow: false
    property bool warn: false
    readonly property color ink: hollow ? k.c.muted : warn ? k.c.onWarn : k.c.onAcc
    implicitWidth: row.width + 16
    implicitHeight: 22
    color: hollow ? "transparent" : warn ? k.c.warn : k.c.acc
    border { width: hollow ? 1 : 0; color: k.c.muted }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Jp { visible: text; k: root.k; text: root.japanese; color: root.ink; font.pixelSize: 14; anchors.verticalCenter: parent.verticalCenter }
        Mono { id: words; visible: text; k: root.k; color: root.ink; anchors.verticalCenter: parent.verticalCenter; font { pixelSize: 14; bold: true; letterSpacing: 0.84 } }
    }
}
