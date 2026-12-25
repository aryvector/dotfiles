import QtQuick

// "// sound" on the left, what it is about right now on the right. Clicked, when there is something to open.
Item {
    id: root
    required property var t
    property string text
    property string note
    property bool opens: false
    signal clicked
    width: parent?.width ?? 0
    height: 46
    Mono {
        t: root.t
        anchors { left: parent.left; bottom: parent.bottom; bottomMargin: 10 }
        text: "// " + root.text
        color: root.t.now.muted
        font.letterSpacing: 1.1
    }
    Mono {
        t: root.t
        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 10 }
        width: Math.min(implicitWidth, root.width - 180)
        elide: Text.ElideRight
        text: root.note + (root.opens ? " ›" : "")
        color: over.containsMouse ? root.t.now.fg : root.t.now.accText
        MouseArea { id: over; anchors { fill: parent; margins: -8 } enabled: root.opens; hoverEnabled: true; onClicked: root.clicked() }
    }
}
