import QtQuick

// A round button on a line of hers: "menu", "next", "skip", or a sign of signs.js.
Item {
    id: root
    property string what
    property var c: null
    property bool paper: true
    property alias hovered: over.containsMouse
    signal clicked
    width: 52; height: 52
    Art { name: "round-" + (["menu", "next", "skip"].includes(root.what) ? root.what : "none"); paper: root.paper; y: over.pressed ? 2 : over.containsMouse ? -2 : 0 }
    Sign { visible: !["menu", "next", "skip"].includes(root.what); x: 26 - width / 2; y: 26 - height / 2 + (over.pressed ? 2 : over.containsMouse ? -2 : 0); name: visible ? root.what : ""; ink: root.c?.litFg ?? "black" }
    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: root.clicked() }
}
