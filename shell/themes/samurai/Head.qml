import QtQuick

// The head of a group: two strokes and its name, a word at the right that may be clicked, and a dashed seam over it.
Item {
    id: root
    required property var s
    property string text
    property string note
    property bool link: false
    property bool seam: true
    signal clicked
    implicitHeight: 40
    Row {
        visible: root.seam
        clip: true
        width: parent.width
        spacing: 7
        Repeater { model: Math.ceil(root.width / 18); Rectangle { width: 11; height: 2; color: root.s.hair } }
    }
    Mono { s: root.s; y: 12; color: root.s.accText; font.bold: true; text: "// " + root.text }
    Mono {
        s: root.s; anchors.right: parent.right; y: 13
        color: root.link ? at.containsMouse ? root.s.fg : root.s.gold : root.s.muted
        font { pixelSize: 15; bold: root.link }
        text: root.note
        MouseArea { id: at; enabled: root.link; anchors { fill: parent; margins: -10 } hoverEnabled: true; onClicked: root.clicked() }
    }
}
