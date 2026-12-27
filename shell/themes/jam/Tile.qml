import QtQuick
import qs.services
import "words.js" as Words

// One switch of services/Switches.qml as a line: jam in the hole means on. The mark at its end, or a right click, opens what is behind it.
Item {
    id: root
    required property var t
    required property var c
    required property var one
    property bool opens: false
    signal more
    readonly property var says: Words.switches[one.name] ?? ["gear", one.label]
    readonly property bool waits: Switches.pressed === one
    height: 60
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; onClicked: event => event.button === Qt.RightButton && root.opens ? root.more() : Switches.press(root.one.name) }
    Hole { y: 4; width: 62; height: 52; t: root.t; c: root.c; on: root.one.on; sign: root.says[0]; opacity: root.waits ? .5 : 1 }
    Word { t: root.t; x: 78; y: 6; width: parent.width - x; text: root.says[1]; color: root.c.fg; font { pixelSize: 20; underline: over.containsMouse } }
    Word { t: root.t; x: 78; y: 32; width: parent.width - x; text: root.waits ? "one moment…" : root.one.detail; color: root.c.muted; font.pixelSize: 16 }
}
