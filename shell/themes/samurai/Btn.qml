import QtQuick

// A leaning button. Red when it is the one that counts.
Lean {
    id: root
    required property var s
    property string text
    property string sign
    property bool on: false
    property bool onRed: false       // it stands on something red
    property color ink: on ? onRed ? "#fdfcf8" : s.onRed : onRed ? s.onRed : s.fg
    signal clicked
    readonly property bool held: over.containsMouse      // the pointer is on it
    implicitWidth: (text ? label.implicitWidth : 0) + (sign ? 18 : 0) + (text && sign ? 9 : 0) + 40
    implicitHeight: 38
    by: 10
    fill: onRed ? on ? s.onRed : over.containsMouse ? "#40190402" : "transparent" : on ? over.containsMouse ? "#ff6d57" : s.acc : over.containsMouse ? s.over : s.row
    edge: onRed ? s.onRed : on ? "#080607" : s.hair
    line: onRed || on ? 2.4 : 1.6
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 9
        Sign { visible: !!root.sign; width: 18; height: 18; anchors.verticalCenter: parent.verticalCenter; name: root.sign; ink: root.ink }
        Mono { id: label; visible: !!root.text; width: Math.max(1, Math.min(implicitWidth, root.width - (root.sign ? 67 : 40))); anchors.verticalCenter: parent.verticalCenter; s: root.s; color: root.ink; font.bold: true; text: root.text }
    }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
