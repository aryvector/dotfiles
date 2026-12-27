import QtQuick

// A line that can be chosen: a round mark with a tick in it, the name, and a fact at its end.
Item {
    id: root
    required property var t
    required property var c
    property string text
    property string note
    property string sign
    property bool on: false
    property bool mark: true       // false: it does something, and is no choice
    property bool can: true
    signal clicked
    width: parent?.width ?? 0
    height: 48
    Rectangle { visible: over.containsMouse; anchors { fill: parent; leftMargin: -14; rightMargin: -14; topMargin: 2; bottomMargin: 2 } radius: 22; color: root.c.raised }
    Rectangle {
        visible: root.mark
        anchors.verticalCenter: parent.verticalCenter
        width: 26; height: 26; radius: 10
        color: root.on ? root.c.acc : root.c.field
        border { width: 3.5; color: root.c.line }
        Sign { visible: root.on; anchors.centerIn: parent; size: 18; weight: 4; name: "check"; color: root.c.onAcc }
    }
    Sign { visible: root.sign; anchors.verticalCenter: parent.verticalCenter; size: 26; name: root.sign; color: root.c.fg }
    Txt { id: name; t: root.t; anchors { left: parent.left; leftMargin: root.mark || root.sign ? 42 : 2; right: fact.left; rightMargin: 14; verticalCenter: parent.verticalCenter } text: root.text; color: root.can ? root.c.fg : root.c.muted; font { pixelSize: 21; weight: root.on ? Font.DemiBold : Font.Medium } }
    Txt { id: fact; t: root.t; anchors { right: parent.right; verticalCenter: parent.verticalCenter } width: Math.min(implicitWidth, Math.max(root.width * 0.45, root.width - name.anchors.leftMargin - 14 - name.implicitWidth)); text: root.note; color: root.c.muted; font.pixelSize: 19 }
    MouseArea { id: over; anchors.fill: parent; enabled: root.can; hoverEnabled: true; onClicked: root.clicked() }
}
