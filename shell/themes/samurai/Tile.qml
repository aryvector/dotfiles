import QtQuick
import qs.services

// A switch of services/Switches.qml: red when it is on, the vpn in the colour of the sea.
Lean {
    id: root
    required property var s
    required property var one
    property bool opens: false       // there is a list behind it: the end of it opens that
    signal more
    property var act: () => Switches.press(one.name)
    readonly property bool on: one.on
    readonly property bool sea: one.name === "vpn"
    readonly property string sign: ({ ethernet: "cable", bluetooth: "bt", quiet: "dnd", night: "moon", light: "sun" })[one.name] ?? one.name
    readonly property color words: on ? sea ? "#031f1f" : s.onRed : s.fg
    implicitHeight: 70
    by: 16
    fill: on ? sea ? "#2bdcd2" : s.acc : over.containsMouse ? s.over : s.row
    tail: on ? sea ? "#1d8f8c" : "#c92a14" : "transparent"
    ink: "#080607"
    Lean { visible: root.on; x: root.by * 0.94; width: parent.width - x; height: 4; by: 1; fill: "#59ffffff" }
    Lean { visible: !root.on; anchors { fill: parent; margins: 6 } by: root.by * 0.83; edge: root.s.hair }
    Sign { x: 26; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; name: root.sign; ink: root.on ? root.words : root.s.sub }
    Mono { x: 68; y: parent.height / 2 - 23; width: parent.width - x - (root.opens ? 46 : 24); s: root.s; color: root.words; font.bold: true; text: root.one.label }
    Mono { x: 66; y: parent.height / 2 + 1; width: parent.width - x - (root.opens ? 48 : 26); s: root.s; color: root.on ? root.sea ? "#07302f" : root.s.onRed2 : root.s.muted; font.pixelSize: 14; text: root.one.detail }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.act() }
    Sign {
        visible: root.opens
        x: parent.width - 38; anchors.verticalCenter: parent.verticalCenter
        width: 16; height: 16; name: "play"; ink: behind.containsMouse ? root.on ? "#fdfcf8" : root.s.accText : root.words
        MouseArea { id: behind; anchors { fill: parent; margins: -18; leftMargin: -14 } hoverEnabled: true; onClicked: root.more() }
    }
}
