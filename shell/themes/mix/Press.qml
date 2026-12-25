import QtQuick

// A button as wide as its place.
Rectangle {
    id: root
    required property var t
    required property var c
    property string text
    property bool on: false
    property bool tight: false
    property bool calm: false       // one of a row at the foot: a thin frame, and paper when it is the one
    signal clicked
    width: words.implicitWidth + 32
    height: 40
    color: on ? calm ? c.fg : c.acc : over.containsMouse ? c.fg : c.bg
    border { width: on ? 0 : 1; color: calm ? c.line : c.muted }
    Mono { id: words; t: root.t; anchors.centerIn: parent; text: root.text; color: root.on ? root.calm ? root.c.bg : root.t.dark.onAcc : over.containsMouse ? root.c.bg : root.c.fg; font { pixelSize: root.calm && !root.tight ? 16 : 14; bold: !root.calm || root.on } }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
